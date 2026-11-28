#!/usr/bin/env bash
# GUI Task Killer for Linux desktops (Zorin OS / GNOME / GTK3 with Zenity fallback).
# Lists running user apps and processes, and always asks for confirmation before killing.

set -u

usage() {
    cat <<'EOF'
Usage: kill-task.sh [OPTIONS]

Launch a GUI to inspect and kill running application tasks with confirmation.

Options:
  --all       Start in "All Processes" view instead of grouped "Apps" view
  --zenity    Use the lightweight Zenity dialog interface instead of GTK3
  -h, --help  Show this help message and exit
EOF
}

START_ALL=0
FORCE_ZENITY=0

for arg in "$@"; do
    case "$arg" in
        --all)
            START_ALL=1
            ;;
        --zenity)
            FORCE_ZENITY=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" ]]; then
    echo "Error: No graphical display detected (DISPLAY and WAYLAND_DISPLAY are unset)." >&2
    exit 1
fi

run_zenity_fallback() {
    if ! command -v zenity >/dev/null 2>&1; then
        echo "Error: Neither Python GTK3 (python3-gi) nor zenity is available." >&2
        exit 1
    fi

    while true; do
        mapfile -t rows < <(
            ps -u "$(id -u)" -o pid=,pcpu=,rss=,args= --sort=-rss | awk -v self="$$" '
            {
                pid = $1
                if (pid == self) next
                cpu = $2 "%"
                rss_mb = sprintf("%.1f MB", $3 / 1024.0)
                $1 = ""; $2 = ""; $3 = ""
                sub(/^[ \t]+/, "", $0)
                cmd = ($0 != "") ? $0 : "unknown"
                split(cmd, parts, " ")
                n = split(parts[1], path_parts, "/")
                name = path_parts[n]
                if (name == "") name = parts[1]
                if (length(cmd) > 90) cmd = substr(cmd, 1, 87) "..."
                print "FALSE"
                print pid
                print name
                print cpu
                print rss_mb
                print cmd
            }'
        )

        if [[ ${#rows[@]} -eq 0 ]]; then
            zenity --info --title="Task Killer" --text="No user processes found."
            exit 0
        fi

        selection=$(
            zenity --list \
                --checklist \
                --title="Task Killer" \
                --text="Check one or more tasks to kill (sorted by memory):" \
                --column="Select" \
                --column="PID" \
                --column="Task" \
                --column="CPU" \
                --column="Memory" \
                --column="Command" \
                --print-column=2 \
                --separator="|" \
                --extra-button="Refresh" \
                --ok-label="Kill Selected..." \
                --cancel-label="Close" \
                --width=880 \
                --height=540 \
                "${rows[@]}" 2>/dev/null
        )
        rc=$?

        if [[ "$selection" == "Refresh" ]]; then
            continue
        fi

        if [[ $rc -ne 0 || -z "$selection" ]]; then
            exit 0
        fi

        IFS='|' read -r -a pids <<< "$selection"
        summary=""
        for p in "${pids[@]}"; do
            pname=$(ps -p "$p" -o comm= 2>/dev/null || echo "unknown")
            summary="${summary}  • ${pname} (PID ${p})\n"
        done

        answer=$(
            zenity --question \
                --no-markup \
                --default-cancel \
                --title="Confirm Kill" \
                --text="Do you want to kill the selected task(s)?\n\n${summary}" \
                --ok-label="Kill (SIGTERM)" \
                --extra-button="Force Kill (SIGKILL)" \
                --cancel-label="Cancel" \
                --width=440 2>/dev/null
        )
        q_rc=$?

        sig=""
        if [[ $q_rc -eq 0 ]]; then
            sig="TERM"
        elif [[ "$answer" == "Force Kill (SIGKILL)" ]]; then
            sig="KILL"
        else
            continue
        fi

        errors=""
        for p in "${pids[@]}"; do
            if kill -0 "$p" 2>/dev/null; then
                if ! err=$(kill "-${sig}" "$p" 2>&1); then
                    errors="${errors}PID ${p}: ${err}\n"
                fi
            fi
        done

        if [[ -n "$errors" ]]; then
            zenity --error --no-markup --title="Kill Failed" --text="Could not kill some tasks:\n\n${errors}"
        else
            sleep 0.25
        fi
    done
}

if [[ "$FORCE_ZENITY" -eq 0 ]] && command -v python3 >/dev/null 2>&1 && \
   python3 -c "import gi; gi.require_version('Gtk', '3.0'); from gi.repository import Gtk" >/dev/null 2>&1; then
    export TASK_KILLER_START_ALL="$START_ALL"
    exec python3 - "$@" <<'PYEOF'
import os
import re
import signal
import subprocess
from dataclasses import dataclass
from typing import Dict, List, Optional, Sequence, Set, Tuple

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GdkPixbuf, Gio, GLib, Gtk, Pango

# Generic interpreters/wrappers that should not override app name matching by executable.
GENERIC_EXECUTABLES = {
    "sh", "bash", "dash", "zsh", "fish", "env", "python", "python3", "python2",
    "perl", "ruby", "node", "nodejs", "java", "gjs", "flatpak", "bwrap",
    "xdg-open", "gio", "pkexec", "sudo",
}

# Core session/system processes where killing can terminate the desktop session or audio.
CRITICAL_NAMES = {
    "systemd", "(sd-pam)", "gnome-shell", "gnome-session-binary",
    "gnome-session-ctl", "gdm-wayland-session", "gdm-x-session",
    "dbus-daemon", "dbus-broker", "pipewire", "pipewire-pulse",
    "wireplumber", "xwayland", "mutter-x11-frames", "gnome-keyring-daemon",
}

# Low-level session plumbing hidden in the default "Apps" view (still visible in "All Processes").
INFRA_NAMES = CRITICAL_NAMES | {
    "at-spi-bus-launcher", "at-spi2-registryd", "dconf-service",
    "evolution-addressbook-factory", "evolution-calendar-factory",
    "evolution-source-registry", "flatpak-portal", "flatpak-session-helper",
    "gcr-ssh-agent", "gnome-shell-calendar-server", "goa-daemon",
    "goa-identity-service", "ibus-daemon", "ibus-dconf", "ibus-engine-simple",
    "ibus-portal", "ibus-x11", "p11-kit-remote", "p11-kit-server",
    "ssh-agent", "tracker-miner-fs-3", "xdg-dbus-proxy",
    "xdg-desktop-portal", "xdg-desktop-portal-gnome",
    "xdg-desktop-portal-gtk", "xdg-document-portal", "xdg-permission-store",
    "bwrap",
}

INFRA_PREFIXES = (
    "gvfs",
    "gsd-",
    "xdg-desktop-portal",
    "at-spi",
)

INTERACTIVE_SHELLS = {"bash", "zsh", "fish", "sh", "dash"}


@dataclass
class ProcessInfo:
    pid: int
    ppid: int
    cpu: float
    rss_kb: int
    name: str
    cmd: str
    app_id: Optional[str]
    display_name: str
    icon_name: str
    is_critical: bool
    is_infra: bool
    is_ancestor: bool


@dataclass
class TaskRow:
    key: str
    name: str
    subtitle: str
    main_pid: int
    pids: Tuple[int, ...]
    root_pids: Tuple[int, ...]
    cpu: float
    rss_kb: int
    cmd: str
    icon_name: str
    is_critical: bool
    is_ancestor: bool


def systemd_unescape(text: str) -> str:
    """Decode systemd cgroup \\xHH escapes (e.g. \\x2d -> -)."""
    return re.sub(r"\\x([0-9a-fA-F]{2})", lambda m: chr(int(m.group(1), 16)), text)


def parse_cgroup_app(cgroup_text: str) -> Optional[str]:
    """Extract a normalized app identifier from a systemd cgroup path, if present."""
    if not cgroup_text:
        return None
    last = cgroup_text.splitlines()[0].strip().rsplit("/", 1)[-1]
    if not last.endswith(".scope"):
        return None

    stem = last[:-6]  # strip .scope
    for prefix in ("app-flatpak-", "app-gnome-", "app-"):
        if stem.startswith(prefix):
            body = re.sub(r"-\d+$", "", stem[len(prefix):])
            return systemd_unescape(body)

    if stem.startswith("snap."):
        parts = stem.split(".")
        if len(parts) >= 2:
            return parts[1]

    return None


def format_memory(rss_kb: int) -> str:
    """Format memory size in KB/MB/GB."""
    if rss_kb < 1024:
        return f"{rss_kb} KB"
    mb = rss_kb / 1024.0
    if mb < 1024:
        return f"{mb:.1f} MB"
    return f"{mb / 1024.0:.2f} GB"


def _read_proc_text(path: str) -> str:
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        return fh.read().strip()


def _read_proc_cmdline(pid: int) -> List[str]:
    with open(f"/proc/{pid}/cmdline", "rb") as fh:
        raw = fh.read()
    if not raw:
        return []
    parts = [p.decode("utf-8", errors="replace") for p in raw.split(b"\x00") if p]
    return parts


class DesktopIndex:
    """Maps app IDs and executable names to friendly display names and theme icons."""

    def __init__(self) -> None:
        self.by_id: Dict[str, Gio.AppInfo] = {}
        self.by_exec: Dict[str, Gio.AppInfo] = {}
        self.icon_theme = Gtk.IconTheme.get_default()
        self._pixbuf_cache: Dict[Tuple[str, int], Optional[GdkPixbuf.Pixbuf]] = {}

        for app in Gio.DesktopAppInfo.get_all():
            aid = app.get_id() or ""
            base_id = aid[:-8] if aid.endswith(".desktop") else aid
            if base_id:
                self.by_id[base_id.lower()] = app
            exe = app.get_executable()
            if exe:
                exe_base = os.path.basename(exe).lower()
                if exe_base and exe_base not in GENERIC_EXECUTABLES:
                    self.by_exec.setdefault(exe_base, app)

    def resolve(self, app_id: Optional[str], proc_name: str) -> Tuple[str, str]:
        app: Optional[Gio.AppInfo] = None
        if app_id:
            app = self.by_id.get(app_id.lower()) or self.by_exec.get(app_id.lower())
        if app is None:
            app = self.by_exec.get(proc_name.lower()) or self.by_id.get(proc_name.lower())

        display_name = app.get_display_name() if app else (app_id or proc_name)
        icon_name = "application-x-executable"

        if app and app.get_icon():
            cand = app.get_icon().to_string()
            if cand and self._icon_exists(cand):
                icon_name = cand

        if icon_name == "application-x-executable":
            for cand in (app_id, proc_name, proc_name.lower()):
                if cand and self._icon_exists(cand):
                    icon_name = cand
                    break

        if icon_name == "application-x-executable" and proc_name.lower() in INTERACTIVE_SHELLS:
            if self._icon_exists("utilities-terminal"):
                icon_name = "utilities-terminal"

        return display_name, icon_name

    def _icon_exists(self, icon_name: str) -> bool:
        if os.path.isabs(icon_name):
            return os.path.isfile(icon_name)
        return self.icon_theme.has_icon(icon_name)

    def get_pixbuf(self, icon_name: str, size: int = 20) -> Optional[GdkPixbuf.Pixbuf]:
        key = (icon_name, size)
        if key in self._pixbuf_cache:
            return self._pixbuf_cache[key]

        pixbuf: Optional[GdkPixbuf.Pixbuf] = None
        try:
            if os.path.isabs(icon_name) and os.path.isfile(icon_name):
                pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(icon_name, size, size, True)
            else:
                pixbuf = self.icon_theme.load_icon(icon_name, size, Gtk.IconLookupFlags.FORCE_SIZE)
        except Exception:
            try:
                pixbuf = self.icon_theme.load_icon("application-x-executable", size, Gtk.IconLookupFlags.FORCE_SIZE)
            except Exception:
                pixbuf = None

        self._pixbuf_cache[key] = pixbuf
        return pixbuf


def collect_processes(desktop_index: DesktopIndex) -> List[ProcessInfo]:
    """Collect running processes owned by the current user via ps + /proc."""
    uid = os.getuid()
    self_pid = os.getpid()

    try:
        ps_out = subprocess.check_output(
            ["ps", "-u", str(uid), "-o", "pid=,ppid=,pcpu=,rss="],
            text=True,
        )
    except Exception:
        return []

    raw_rows: List[Tuple[int, int, float, int]] = []
    ppid_map: Dict[int, int] = {}
    for line in ps_out.splitlines():
        parts = line.split()
        if len(parts) != 4:
            continue
        try:
            pid = int(parts[0])
            ppid = int(parts[1])
            cpu = float(parts[2])
            rss_kb = int(parts[3])
        except ValueError:
            continue
        ppid_map[pid] = ppid
        raw_rows.append((pid, ppid, cpu, rss_kb))

    ancestors: Set[int] = set()
    cur = ppid_map.get(self_pid, 0)
    while cur > 1 and cur not in ancestors:
        ancestors.add(cur)
        cur = ppid_map.get(cur, 0)

    procs: List[ProcessInfo] = []
    for pid, ppid, cpu, rss_kb in raw_rows:
        if pid == self_pid:
            continue
        try:
            comm = _read_proc_text(f"/proc/{pid}/comm")
            cmdline = _read_proc_cmdline(pid)
            cgroup = _read_proc_text(f"/proc/{pid}/cgroup")
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            continue

        cmd_str = " ".join(cmdline) if cmdline else f"[{comm}]"
        exe_base = os.path.basename(cmdline[0]) if cmdline else comm
        if exe_base.startswith("-"):
            exe_base = exe_base.lstrip("-") or comm

        proc_name = exe_base or comm
        if proc_name.lower() in GENERIC_EXECUTABLES and len(cmdline) >= 2:
            # Find the first non-flag script/module argument for readable task naming.
            for arg in cmdline[1:]:
                if not arg.startswith("-") and ("/" in arg or arg.endswith((".py", ".js", ".sh", ".mjs"))):
                    proc_name = os.path.basename(arg)
                    break

        app_id = parse_cgroup_app(cgroup)
        display_name, icon_name = desktop_index.resolve(app_id, proc_name)

        lower_comm = comm.lower()
        lower_exe = exe_base.lower()
        is_ancestor = pid in ancestors
        is_critical = (
            is_ancestor
            or lower_comm in CRITICAL_NAMES
            or lower_exe in CRITICAL_NAMES
        )

        is_gnome_shell_gjs = (
            lower_exe == "gjs"
            and ("gnome-shell" in cmd_str or "extensions/" in cmd_str)
        )
        is_bare_shell = (
            lower_exe in INTERACTIVE_SHELLS
            and (len(cmdline) <= 1 or all(a.startswith("-") for a in cmdline[1:]))
        )
        is_infra = (
            is_critical
            or is_gnome_shell_gjs
            or is_bare_shell
            or lower_comm in INFRA_NAMES
            or lower_exe in INFRA_NAMES
            or lower_comm.startswith(INFRA_PREFIXES)
            or lower_exe.startswith(INFRA_PREFIXES)
        )

        # Hide background systemd scopes that are explicitly gnome-session plumbing.
        if app_id and (app_id.startswith("org.gnome.SettingsDaemon") or app_id.startswith("at-spi")):
            is_infra = True

        procs.append(
            ProcessInfo(
                pid=pid,
                ppid=ppid,
                cpu=cpu,
                rss_kb=rss_kb,
                name=proc_name,
                cmd=cmd_str,
                app_id=app_id,
                display_name=display_name,
                icon_name=icon_name,
                is_critical=is_critical,
                is_infra=is_infra,
                is_ancestor=is_ancestor,
            )
        )

    return procs


def build_task_rows(procs: Sequence[ProcessInfo], grouped: bool) -> List[TaskRow]:
    """Convert raw process info into either grouped application rows or individual rows."""
    if not grouped:
        return [
            TaskRow(
                key=f"pid:{p.pid}",
                name=p.display_name if p.display_name != p.name else p.name,
                subtitle="",
                main_pid=p.pid,
                pids=(p.pid,),
                root_pids=(p.pid,),
                cpu=p.cpu,
                rss_kb=p.rss_kb,
                cmd=p.cmd,
                icon_name=p.icon_name,
                is_critical=p.is_critical,
                is_ancestor=p.is_ancestor,
            )
            for p in procs
        ]

    groups: Dict[str, List[ProcessInfo]] = {}
    for p in procs:
        if p.is_infra:
            continue
        if p.app_id:
            gkey = f"app:{p.app_id.lower()}"
        else:
            gkey = f"proc:{p.name.lower()}"
        groups.setdefault(gkey, []).append(p)

    rows: List[TaskRow] = []
    for gkey, members in groups.items():
        pid_set = {m.pid for m in members}
        roots = [m for m in members if m.ppid not in pid_set]
        if not roots:
            roots = members
        lead = max(roots, key=lambda m: m.rss_kb)
        count = len(members)
        rows.append(
            TaskRow(
                key=gkey,
                name=lead.display_name,
                subtitle=f"{count} processes" if count > 1 else "",
                main_pid=lead.pid,
                pids=tuple(m.pid for m in members),
                root_pids=tuple(r.pid for r in roots),
                cpu=sum(m.cpu for m in members),
                rss_kb=sum(m.rss_kb for m in members),
                cmd=lead.cmd,
                icon_name=lead.icon_name,
                is_critical=any(m.is_critical for m in members),
                is_ancestor=any(m.is_ancestor for m in members),
            )
        )
    return rows


class TaskKillerWindow(Gtk.Window):
    COL_CHECKED = 0
    COL_KEY = 1
    COL_ICON = 2
    COL_LABEL_MARKUP = 3
    COL_NAME_SORT = 4
    COL_PID = 5
    COL_CPU_TEXT = 6
    COL_CPU_VAL = 7
    COL_MEM_TEXT = 8
    COL_MEM_VAL = 9
    COL_CMD = 10

    RESP_SIGTERM = 10
    RESP_SIGKILL = 20

    def __init__(self, start_all: bool = False) -> None:
        super().__init__(title="Task Killer")
        self.set_default_size(960, 580)
        self.set_position(Gtk.WindowPosition.CENTER)

        self.desktop_index = DesktopIndex()
        for win_icon in ("utilities-system-monitor", "system-run", "application-x-executable"):
            if self.desktop_index.icon_theme.has_icon(win_icon):
                self.set_icon_name(win_icon)
                break

        self.grouped_mode = not start_all
        self.auto_refresh = True
        self.dialog_open = False
        self._closing = False
        self._updating_header_cb = False
        self.rows_by_key: Dict[str, TaskRow] = {}
        self.checked_keys: Set[str] = set()

        self.connect("destroy", self._on_destroy)
        self._build_ui()
        self._apply_css()
        self.refresh_tasks()
        GLib.timeout_add_seconds(3, self._on_auto_refresh_tick)

    def _on_destroy(self, *_args: object) -> None:
        self._closing = True

    def _apply_css(self) -> None:
        css = b"""
        .task-status-ok { color: #2ec27e; }
        .task-status-warn { color: #e5a50a; }
        """
        provider = Gtk.CssProvider()
        provider.load_from_data(css)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(),
            provider,
            Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
        )

    def _build_ui(self) -> None:
        self.header = Gtk.HeaderBar(title="Task Killer")
        self.header.set_show_close_button(True)
        self.set_titlebar(self.header)

        # View switcher: Apps (Grouped) vs All Processes
        mode_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        mode_box.get_style_context().add_class("linked")

        self.btn_apps = Gtk.RadioButton.new_with_label(None, "Apps")
        self.btn_apps.set_mode(False)
        self.btn_apps.set_tooltip_text("Show running apps grouped cleanly")

        self.btn_all = Gtk.RadioButton.new_with_label_from_widget(self.btn_apps, "All Processes")
        self.btn_all.set_mode(False)
        self.btn_all.set_tooltip_text("Show every individual user process")

        if self.grouped_mode:
            self.btn_apps.set_active(True)
        else:
            self.btn_all.set_active(True)

        self.btn_apps.connect("toggled", self._on_mode_toggled)
        mode_box.pack_start(self.btn_apps, False, False, 0)
        mode_box.pack_start(self.btn_all, False, False, 0)
        self.header.pack_start(mode_box)

        # Header right controls: Auto-refresh & Refresh
        refresh_btn = Gtk.Button.new_from_icon_name("view-refresh-symbolic", Gtk.IconSize.BUTTON)
        refresh_btn.set_tooltip_text("Refresh task list (F5)")
        refresh_btn.connect("clicked", lambda *_: self.refresh_tasks())
        self.header.pack_end(refresh_btn)

        self.auto_btn = Gtk.ToggleButton(label="Auto")
        self.auto_btn.set_active(True)
        self.auto_btn.set_tooltip_text("Auto-refresh every 3 seconds")
        self.auto_btn.connect("toggled", self._on_auto_toggled)
        self.header.pack_end(self.auto_btn)

        # Main vertical layout
        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(vbox)

        # Search bar
        search_bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        search_bar.set_border_width(8)
        self.search_entry = Gtk.SearchEntry()
        self.search_entry.set_placeholder_text("Search by task name, PID, or command (Ctrl+F)...")
        self.search_entry.connect("changed", self._on_search_changed)
        search_bar.pack_start(self.search_entry, True, True, 0)
        vbox.pack_start(search_bar, False, False, 0)

        # Model chain: ListStore -> TreeModelFilter -> TreeModelSort
        self.store = Gtk.ListStore(
            bool,              # COL_CHECKED
            str,               # COL_KEY
            GdkPixbuf.Pixbuf,  # COL_ICON
            str,               # COL_LABEL_MARKUP
            str,               # COL_NAME_SORT
            int,               # COL_PID
            str,               # COL_CPU_TEXT
            float,             # COL_CPU_VAL
            str,               # COL_MEM_TEXT
            int,               # COL_MEM_VAL
            str,               # COL_CMD
        )
        self.filter_model = self.store.filter_new()
        self.filter_model.set_visible_func(self._filter_visible_func)
        self.sort_model = Gtk.TreeModelSort(model=self.filter_model)
        self.sort_model.set_sort_column_id(self.COL_MEM_VAL, Gtk.SortType.DESCENDING)

        self.tree = Gtk.TreeView(model=self.sort_model)
        self.tree.set_headers_visible(True)
        self.tree.set_enable_search(False)
        self.tree.set_has_tooltip(True)
        self.tree.connect("query-tooltip", self._on_query_tooltip)
        self.tree.connect("row-activated", self._on_row_activated)

        selection = self.tree.get_selection()
        selection.set_mode(Gtk.SelectionMode.MULTIPLE)
        selection.connect("changed", self._on_selection_changed)

        # Columns
        toggle_renderer = Gtk.CellRendererToggle()
        toggle_renderer.set_property("activatable", True)
        toggle_renderer.connect("toggled", self._on_row_toggled)

        col_select = Gtk.TreeViewColumn()
        col_select.set_sizing(Gtk.TreeViewColumnSizing.FIXED)
        col_select.set_fixed_width(44)
        col_select.pack_start(toggle_renderer, True)
        col_select.add_attribute(toggle_renderer, "active", self.COL_CHECKED)
        self.select_all_cb = Gtk.CheckButton()
        self.select_all_cb.set_tooltip_text("Select / Deselect all visible tasks (Ctrl+A)")
        self.select_all_cb.connect("toggled", self._on_select_all_cb_toggled)
        self.select_all_cb.show()
        col_select.set_widget(self.select_all_cb)
        col_select.set_clickable(True)
        col_select.connect("clicked", self._on_select_all_header_clicked)
        self.tree.append_column(col_select)

        col_task = Gtk.TreeViewColumn("Task / App")
        col_task.set_expand(True)
        col_task.set_resizable(True)
        col_task.set_min_width(220)
        col_task.set_sort_column_id(self.COL_NAME_SORT)

        pix_renderer = Gtk.CellRendererPixbuf()
        pix_renderer.set_padding(4, 2)
        col_task.pack_start(pix_renderer, False)
        col_task.add_attribute(pix_renderer, "pixbuf", self.COL_ICON)

        text_renderer = Gtk.CellRendererText()
        text_renderer.set_property("ellipsize", Pango.EllipsizeMode.END)
        col_task.pack_start(text_renderer, True)
        col_task.add_attribute(text_renderer, "markup", self.COL_LABEL_MARKUP)
        self.tree.append_column(col_task)

        col_pid = self._make_text_column("PID", self.COL_PID, self.COL_PID, align=1.0, width=85)
        self.tree.append_column(col_pid)

        col_cpu = self._make_text_column("CPU", self.COL_CPU_TEXT, self.COL_CPU_VAL, align=1.0, width=85)
        self.tree.append_column(col_cpu)

        col_mem = self._make_text_column("Memory", self.COL_MEM_TEXT, self.COL_MEM_VAL, align=1.0, width=105)
        self.tree.append_column(col_mem)

        col_cmd = self._make_text_column("Command", self.COL_CMD, self.COL_CMD, align=0.0, width=260, ellipsize=True)
        col_cmd.set_expand(True)
        self.tree.append_column(col_cmd)

        self.scrolled = Gtk.ScrolledWindow()
        self.scrolled.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC)
        self.scrolled.add(self.tree)
        vbox.pack_start(self.scrolled, True, True, 0)

        # Bottom action bar
        action_bar = Gtk.ActionBar()

        sel_btns = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        sel_btns.get_style_context().add_class("linked")
        self.select_all_btn = Gtk.Button(label="Select All")
        self.select_all_btn.set_tooltip_text("Check all visible tasks (Ctrl+A)")
        self.select_all_btn.connect("clicked", lambda *_: self.set_all_visible_checked(True))

        self.clear_sel_btn = Gtk.Button(label="Clear")
        self.clear_sel_btn.set_tooltip_text("Uncheck all tasks")
        self.clear_sel_btn.set_sensitive(False)
        self.clear_sel_btn.connect("clicked", lambda *_: self.set_all_visible_checked(False, clear_all=True))

        sel_btns.pack_start(self.select_all_btn, False, False, 0)
        sel_btns.pack_start(self.clear_sel_btn, False, False, 0)
        action_bar.pack_start(sel_btns)

        self.status_label = Gtk.Label(label="Check tasks or click a row to kill")
        self.status_label.set_ellipsize(Pango.EllipsizeMode.END)
        self.status_label.set_xalign(0.0)
        action_bar.pack_start(self.status_label)

        self.kill_btn = Gtk.Button(label="Kill Task...")
        self.kill_btn.get_style_context().add_class("destructive-action")
        self.kill_btn.set_sensitive(False)
        self.kill_btn.connect("clicked", lambda *_: self.confirm_and_kill_selected())
        action_bar.pack_end(self.kill_btn)

        vbox.pack_end(action_bar, False, False, 0)

        self.connect("key-press-event", self._on_key_press)

    def _make_text_column(
        self,
        title: str,
        text_col: int,
        sort_col: int,
        align: float = 0.0,
        width: int = 100,
        ellipsize: bool = False,
    ) -> Gtk.TreeViewColumn:
        renderer = Gtk.CellRendererText()
        renderer.set_property("xalign", align)
        if ellipsize:
            renderer.set_property("ellipsize", Pango.EllipsizeMode.END)
        col = Gtk.TreeViewColumn(title, renderer, text=text_col)
        col.set_sort_column_id(sort_col)
        col.set_resizable(True)
        col.set_min_width(width)
        col.set_alignment(align)
        return col

    def _on_key_press(self, _widget: Gtk.Widget, event: Gdk.EventKey) -> bool:
        ctrl = bool(event.state & Gdk.ModifierType.CONTROL_MASK)
        if ctrl and event.keyval in (Gdk.KEY_f, Gdk.KEY_F):
            self.search_entry.grab_focus()
            return True
        if ctrl and event.keyval in (Gdk.KEY_a, Gdk.KEY_A) and not self.search_entry.has_focus():
            self.set_all_visible_checked(True)
            return True
        if event.keyval == Gdk.KEY_F5 or (ctrl and event.keyval in (Gdk.KEY_r, Gdk.KEY_R)):
            self.refresh_tasks()
            return True
        if event.keyval == Gdk.KEY_space and self.tree.has_focus():
            self._toggle_highlighted_checkboxes()
            return True
        if event.keyval == Gdk.KEY_Delete and self.tree.has_focus():
            if self.kill_btn.get_sensitive():
                self.confirm_and_kill_selected()
            return True
        if event.keyval == Gdk.KEY_Escape and self.search_entry.get_text():
            self.search_entry.set_text("")
            return True
        return False

    def _on_mode_toggled(self, _btn: Gtk.RadioButton) -> None:
        new_grouped = self.btn_apps.get_active()
        if new_grouped != self.grouped_mode:
            self.grouped_mode = new_grouped
            self.refresh_tasks()

    def _on_auto_toggled(self, btn: Gtk.ToggleButton) -> None:
        self.auto_refresh = btn.get_active()

    def _on_auto_refresh_tick(self) -> bool:
        if self._closing:
            return False
        if self.auto_refresh and not self.dialog_open:
            self.refresh_tasks()
        return True

    def _on_search_changed(self, _entry: Gtk.SearchEntry) -> None:
        self.filter_model.refilter()
        self._update_subtitle()
        self._update_action_state()

    def _on_select_all_header_clicked(self, _col: Gtk.TreeViewColumn) -> None:
        if self._updating_header_cb:
            return
        all_checked = self._are_all_visible_checked()
        self.set_all_visible_checked(not all_checked)

    def _on_select_all_cb_toggled(self, cb: Gtk.CheckButton) -> None:
        if self._updating_header_cb:
            return
        self.set_all_visible_checked(cb.get_active())

    def _are_all_visible_checked(self) -> bool:
        visible_count = 0
        treeiter = self.filter_model.get_iter_first()
        while treeiter is not None:
            visible_count += 1
            if not self.filter_model.get_value(treeiter, self.COL_CHECKED):
                return False
            treeiter = self.filter_model.iter_next(treeiter)
        return visible_count > 0

    def set_all_visible_checked(self, checked: bool, clear_all: bool = False) -> None:
        if clear_all:
            self.checked_keys.clear()
            treeiter = self.store.get_iter_first()
            while treeiter is not None:
                self.store.set_value(treeiter, self.COL_CHECKED, False)
                treeiter = self.store.iter_next(treeiter)
        else:
            visible_keys: Set[str] = set()
            treeiter = self.filter_model.get_iter_first()
            while treeiter is not None:
                visible_keys.add(self.filter_model.get_value(treeiter, self.COL_KEY))
                treeiter = self.filter_model.iter_next(treeiter)

            treeiter = self.store.get_iter_first()
            while treeiter is not None:
                key = self.store.get_value(treeiter, self.COL_KEY)
                if key in visible_keys:
                    self.store.set_value(treeiter, self.COL_CHECKED, checked)
                    if checked:
                        self.checked_keys.add(key)
                    else:
                        self.checked_keys.discard(key)
                treeiter = self.store.iter_next(treeiter)
        self._update_action_state()

    def _toggle_row_by_key(self, key: str, checked: Optional[bool] = None) -> None:
        treeiter = self.store.get_iter_first()
        while treeiter is not None:
            if self.store.get_value(treeiter, self.COL_KEY) == key:
                new_val = (not self.store.get_value(treeiter, self.COL_CHECKED)) if checked is None else checked
                self.store.set_value(treeiter, self.COL_CHECKED, new_val)
                if new_val:
                    self.checked_keys.add(key)
                else:
                    self.checked_keys.discard(key)
                break
            treeiter = self.store.iter_next(treeiter)
        self._update_action_state()

    def _on_row_toggled(self, _renderer: Gtk.CellRendererToggle, sort_path_str: str) -> None:
        sort_iter = self.sort_model.get_iter_from_string(sort_path_str)
        if sort_iter is None:
            return
        key = self.sort_model.get_value(sort_iter, self.COL_KEY)
        self._toggle_row_by_key(key)

    def _toggle_highlighted_checkboxes(self) -> None:
        highlighted = self._get_highlighted_rows()
        if not highlighted:
            return
        target_state = any(r.key not in self.checked_keys for r in highlighted)
        for r in highlighted:
            self._toggle_row_by_key(r.key, checked=target_state)

    def _filter_visible_func(self, model: Gtk.TreeModel, treeiter: Gtk.TreeIter, _data: object) -> bool:
        query = self.search_entry.get_text().strip().lower()
        if not query:
            return True
        name = (model.get_value(treeiter, self.COL_NAME_SORT) or "").lower()
        pid = str(model.get_value(treeiter, self.COL_PID))
        cmd = (model.get_value(treeiter, self.COL_CMD) or "").lower()
        return query in name or query in pid or query in cmd

    def _on_query_tooltip(
        self,
        tree: Gtk.TreeView,
        x: int,
        y: int,
        keyboard_mode: bool,
        tooltip: Gtk.Tooltip,
    ) -> bool:
        ok, _x, _y, model, path, _iter = tree.get_tooltip_context(x, y, keyboard_mode)
        if not ok:
            return False
        key = model.get_value(model.get_iter(path), self.COL_KEY)
        row = self.rows_by_key.get(key)
        if not row:
            return False
        pid_note = f"{row.main_pid} ({len(row.pids)} procs)" if len(row.pids) > 1 else str(row.main_pid)
        tooltip.set_text(
            f"{row.name}\nPID: {pid_note}  |  CPU: {row.cpu:.1f}%  |  Memory: {format_memory(row.rss_kb)}\n{row.cmd}"
        )
        return True

    def _on_row_activated(self, _tree: Gtk.TreeView, path: Gtk.TreePath, _col: Gtk.TreeViewColumn) -> None:
        if self.checked_keys:
            key = self.sort_model.get_value(self.sort_model.get_iter(path), self.COL_KEY)
            self._toggle_row_by_key(key)
            return
        self.confirm_and_kill_selected()

    def _get_highlighted_rows(self) -> List[TaskRow]:
        model, paths = self.tree.get_selection().get_selected_rows()
        selected: List[TaskRow] = []
        for path in paths:
            key = model.get_value(model.get_iter(path), self.COL_KEY)
            row = self.rows_by_key.get(key)
            if row:
                selected.append(row)
        return selected

    def _get_selected_rows(self) -> List[TaskRow]:
        if self.checked_keys:
            checked_rows: List[TaskRow] = []
            treeiter = self.sort_model.get_iter_first()
            while treeiter is not None:
                key = self.sort_model.get_value(treeiter, self.COL_KEY)
                if key in self.checked_keys and key in self.rows_by_key:
                    checked_rows.append(self.rows_by_key[key])
                treeiter = self.sort_model.iter_next(treeiter)
            if checked_rows:
                return checked_rows
        return self._get_highlighted_rows()

    def _on_selection_changed(self, _sel: Gtk.TreeSelection) -> None:
        self._update_action_state()

    def _update_action_state(self) -> None:
        checked_count = sum(1 for k in self.checked_keys if k in self.rows_by_key)
        self.clear_sel_btn.set_sensitive(checked_count > 0)

        self._updating_header_cb = True
        try:
            self.select_all_cb.set_active(self._are_all_visible_checked())
        finally:
            self._updating_header_cb = False

        targets = self._get_selected_rows()
        self.kill_btn.set_sensitive(len(targets) > 0)
        self.kill_btn.set_label(
            f"Kill {len(targets)} Tasks..." if len(targets) > 1 else "Kill Task..."
        )

        if not targets:
            self.status_label.set_text("Check boxes to select multiple tasks, or click a row")
            return

        if checked_count > 0:
            total_rss = sum(r.rss_kb for r in targets)
            total_pids = sum(len(r.pids) for r in targets)
            noun = "task" if len(targets) == 1 else "tasks"
            self.status_label.set_text(
                f"Checked: {len(targets)} {noun} ({total_pids} processes · {format_memory(total_rss)})"
            )
        elif len(targets) == 1:
            r = targets[0]
            proc_txt = f" · {len(r.pids)} processes" if len(r.pids) > 1 else ""
            self.status_label.set_text(
                f"Selected: {r.name} (PID {r.main_pid}{proc_txt} · {format_memory(r.rss_kb)})"
            )
        else:
            total_rss = sum(r.rss_kb for r in targets)
            total_pids = sum(len(r.pids) for r in targets)
            self.status_label.set_text(
                f"Selected: {len(targets)} tasks ({total_pids} processes · {format_memory(total_rss)})"
            )

    def _update_subtitle(self) -> None:
        visible_count = self.filter_model.iter_n_children(None)
        total_count = len(self.rows_by_key)
        noun = "apps" if self.grouped_mode else "processes"
        if visible_count == total_count:
            self.header.set_subtitle(f"{total_count} running {noun}")
        else:
            self.header.set_subtitle(f"{visible_count} of {total_count} {noun}")

    def refresh_tasks(self) -> None:
        highlighted_keys = {r.key for r in self._get_highlighted_rows()}
        vadj = self.scrolled.get_vadjustment()
        scroll_pos = vadj.get_value() if vadj else 0.0

        procs = collect_processes(self.desktop_index)
        rows = build_task_rows(procs, grouped=self.grouped_mode)
        self.rows_by_key = {r.key: r for r in rows}
        self.checked_keys = {k for k in self.checked_keys if k in self.rows_by_key}

        self.store.clear()
        for r in rows:
            esc_name = GLib.markup_escape_text(r.name)
            if r.subtitle:
                esc_sub = GLib.markup_escape_text(r.subtitle)
                markup = f"<b>{esc_name}</b> <span size='small' alpha='65%'>({esc_sub})</span>"
            elif r.is_critical:
                markup = f"{esc_name} <span size='small' foreground='#e5a50a'>[system]</span>"
            else:
                markup = f"<b>{esc_name}</b>" if self.grouped_mode else esc_name

            pixbuf = self.desktop_index.get_pixbuf(r.icon_name, 20)
            self.store.append([
                r.key in self.checked_keys,
                r.key,
                pixbuf,
                markup,
                r.name.lower(),
                r.main_pid,
                f"{r.cpu:.1f}%",
                r.cpu,
                format_memory(r.rss_kb),
                r.rss_kb,
                r.cmd,
            ])

        self._update_subtitle()

        if highlighted_keys:
            sel = self.tree.get_selection()
            treeiter = self.sort_model.get_iter_first()
            while treeiter is not None:
                if self.sort_model.get_value(treeiter, self.COL_KEY) in highlighted_keys:
                    sel.select_iter(treeiter)
                treeiter = self.sort_model.iter_next(treeiter)

        self._update_action_state()
        if vadj and scroll_pos > 0:
            GLib.idle_add(lambda: (vadj.set_value(scroll_pos), False)[1])

    def _run_modal_dialog(self, dialog: Gtk.Dialog) -> int:
        self.dialog_open = True
        try:
            return dialog.run()
        finally:
            dialog.destroy()
            self.dialog_open = False

    @staticmethod
    def _format_target_names(targets: Sequence[TaskRow]) -> str:
        names = ", ".join(r.name for r in targets[:3])
        if len(targets) > 3:
            names += f" (+{len(targets) - 3} more)"
        return names

    @staticmethod
    def _send_signal_to_pids(
        pid_labels: Sequence[Tuple[int, str]],
        sig: int,
    ) -> Tuple[List[int], List[str]]:
        sent: List[int] = []
        errors: List[str] = []
        for pid, label in pid_labels:
            try:
                os.kill(pid, sig)
                sent.append(pid)
            except ProcessLookupError:
                pass
            except PermissionError:
                errors.append(f"{label} (PID {pid}): Permission denied")
            except OSError as exc:
                errors.append(f"{label} (PID {pid}): {exc.strerror}")
        return sent, errors

    def confirm_and_kill_selected(self) -> None:
        selected = self._get_selected_rows()
        if not selected:
            return

        if len(selected) == 1:
            question = f'Do you want to kill "{selected[0].name}"?'
        else:
            question = f"Do you want to kill these {len(selected)} tasks?"

        detail_lines = []
        for r in selected[:8]:
            if len(r.pids) > 1:
                pid_info = f"PID {r.main_pid} + {len(r.pids) - 1} child processes"
            else:
                pid_info = f"PID {r.main_pid}"
            detail_lines.append(
                f"• {r.name} ({pid_info}) — {format_memory(r.rss_kb)}, CPU {r.cpu:.1f}%"
            )
        if len(selected) > 8:
            detail_lines.append(f"...and {len(selected) - 8} more")

        warn_lines = []
        if any(r.is_ancestor for r in selected):
            warn_lines.append(
                "Warning: This task is an ancestor of Task Killer (killing it may close your terminal or this window)."
            )
        elif any(r.is_critical for r in selected):
            warn_lines.append(
                "Warning: This is a core desktop/session process. Killing it could log you out or disrupt audio/desktop."
            )

        secondary_parts = ["\n".join(detail_lines)]
        if warn_lines:
            secondary_parts.append("\n".join(warn_lines))

        dialog = Gtk.MessageDialog(
            transient_for=self,
            modal=True,
            message_type=Gtk.MessageType.WARNING if warn_lines else Gtk.MessageType.QUESTION,
            buttons=Gtk.ButtonsType.NONE,
            text=question,
        )
        dialog.format_secondary_text("\n\n".join(secondary_parts))

        cancel_btn = dialog.add_button("Cancel", Gtk.ResponseType.CANCEL)
        dialog.add_button("Kill (SIGTERM)", self.RESP_SIGTERM)
        force_btn = dialog.add_button("Force Kill (SIGKILL)", self.RESP_SIGKILL)
        force_btn.get_style_context().add_class("destructive-action")

        dialog.set_default_response(Gtk.ResponseType.CANCEL)
        cancel_btn.grab_focus()

        response = self._run_modal_dialog(dialog)
        if response == self.RESP_SIGTERM:
            self._execute_kill(selected, signal.SIGTERM)
        elif response == self.RESP_SIGKILL:
            self._execute_kill(selected, signal.SIGKILL)

    def _execute_kill(self, targets: Sequence[TaskRow], sig: int) -> None:
        pid_labels: List[Tuple[int, str]] = []
        all_target_pids: List[int] = []
        for r in targets:
            pids_to_signal = r.root_pids if sig == signal.SIGTERM else r.pids
            all_target_pids.extend(r.pids)
            for pid in pids_to_signal:
                pid_labels.append((pid, r.name))

        sent_pids, errors = self._send_signal_to_pids(pid_labels, sig)
        if errors:
            self._show_error("Could not kill some tasks", "\n".join(errors))

        sig_name = "SIGTERM" if sig == signal.SIGTERM else "SIGKILL"
        if sent_pids:
            self.status_label.set_text(f"Sent {sig_name} to {self._format_target_names(targets)}")

        GLib.timeout_add(300, lambda: (self.refresh_tasks(), False)[1])

        if sig == signal.SIGTERM and all_target_pids and not errors:
            GLib.timeout_add(
                1300,
                lambda: (self._check_survivors(targets, all_target_pids), False)[1],
            )

    def _is_pid_alive(self, pid: int) -> bool:
        try:
            with open(f"/proc/{pid}/stat", "r", encoding="utf-8", errors="replace") as fh:
                stat_text = fh.read()
            rparen = stat_text.rfind(")")
            if rparen != -1:
                state = stat_text[rparen + 2 : rparen + 3]
                if state == "Z":
                    return False
            return True
        except (FileNotFoundError, ProcessLookupError, PermissionError):
            return False

    def _check_survivors(self, targets: Sequence[TaskRow], pids: Sequence[int]) -> None:
        if self._closing:
            return
        alive = [pid for pid in pids if self._is_pid_alive(pid)]
        if not alive:
            self.refresh_tasks()
            return

        names = self._format_target_names(targets)
        dialog = Gtk.MessageDialog(
            transient_for=self,
            modal=True,
            message_type=Gtk.MessageType.WARNING,
            buttons=Gtk.ButtonsType.NONE,
            text=f"{names} is still running.",
        )
        dialog.format_secondary_text(
            f"{len(alive)} process(es) did not exit after SIGTERM.\nDo you want to Force Kill (SIGKILL)?"
        )
        keep_btn = dialog.add_button("Keep Running", Gtk.ResponseType.CANCEL)
        force_btn = dialog.add_button("Force Kill (SIGKILL)", self.RESP_SIGKILL)
        force_btn.get_style_context().add_class("destructive-action")
        dialog.set_default_response(Gtk.ResponseType.CANCEL)
        keep_btn.grab_focus()

        if self._run_modal_dialog(dialog) == self.RESP_SIGKILL:
            _, errors = self._send_signal_to_pids([(pid, "Process") for pid in alive], signal.SIGKILL)
            if errors:
                self._show_error("Force Kill Failed", "\n".join(errors))
            GLib.timeout_add(250, lambda: (self.refresh_tasks(), False)[1])

    def _show_error(self, title: str, message: str) -> None:
        dialog = Gtk.MessageDialog(
            transient_for=self,
            modal=True,
            message_type=Gtk.MessageType.ERROR,
            buttons=Gtk.ButtonsType.OK,
            text=title,
        )
        dialog.format_secondary_text(message)
        self._run_modal_dialog(dialog)


def main() -> None:
    GLib.set_prgname("kill-task")
    GLib.set_application_name("Task Killer")
    start_all = os.environ.get("TASK_KILLER_START_ALL") == "1"
    win = TaskKillerWindow(start_all=start_all)
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
PYEOF
fi

run_zenity_fallback
