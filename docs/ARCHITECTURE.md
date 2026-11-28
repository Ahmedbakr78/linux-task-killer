# Architecture Deep Dive

This document describes the internal architecture of [kill-task.sh](../kill-task.sh), including its launcher dispatch, process discovery engine, systemd cgroup grouping, GTK 3 model pipeline, and safety mechanisms.

---

## 1. High-Level Runtime Architecture

`kill-task.sh` is structured as a single executable Bash entrypoint containing:
1. CLI argument parser (`--all`, `--zenity`, `-h`/`--help`) and display check (`DISPLAY` / `WAYLAND_DISPLAY`).
2. `run_zenity_fallback()` — a pure Bash + `ps` + `awk` + `zenity --list --checklist` UI loop.
3. An embedded Python 3 GTK 3 application (`exec python3 - "$@" <<'PYEOF' ... PYEOF`) used whenever `python3` and `gi` (`Gtk 3.0`) are present and `--zenity` is not specified.

Using `exec python3` replaces the parent shell process directly (`os.getpid()` equals the launched PID), avoiding an idle wrapper shell process.

```mermaid
classDiagram
    class ProcessInfo {
        +int pid
        +int ppid
        +float cpu
        +int rss_kb
        +str name
        +str cmd
        +str? app_id
        +str display_name
        +str icon_name
        +bool is_critical
        +bool is_infra
        +bool is_ancestor
    }

    class TaskRow {
        +str key
        +str name
        +str subtitle
        +int main_pid
        +tuple~int~ pids
        +tuple~int~ root_pids
        +float cpu
        +int rss_kb
        +str cmd
        +str icon_name
        +bool is_critical
        +bool is_ancestor
    }

    class DesktopIndex {
        +dict by_id
        +dict by_exec
        +Gtk.IconTheme icon_theme
        -dict _pixbuf_cache
        +resolve(app_id, proc_name) tuple
        +get_pixbuf(icon_name, size) GdkPixbuf
    }

    class TaskKillerWindow {
        +bool grouped_mode
        +bool auto_refresh
        +bool dialog_open
        +dict rows_by_key
        +set checked_keys
        +refresh_tasks()
        +set_all_visible_checked(checked, clear_all)
        +confirm_and_kill_selected()
        -_execute_kill(targets, sig)
        -_check_survivors(targets, pids)
    }

    DesktopIndex --> ProcessInfo : resolves display_name & icon_name
    ProcessInfo --> TaskRow : grouped or 1-to-1 via build_task_rows()
    TaskKillerWindow --> DesktopIndex : caches icons
    TaskKillerWindow --> TaskRow : stores in rows_by_key
```

---

## 2. Process Discovery & Safe `ps` Parsing

### Why Numeric-Only `ps` + `/proc`?

Linux `comm` values frequently contain spaces (e.g., `Web Content`, `Isolated Web Co`), and `ps` string columns can truncate or break whitespace-based splitting. To eliminate parsing ambiguity:

1. `collect_processes()` runs:
   ```text
   ps -u <uid> -o pid=,ppid=,pcpu=,rss=
   ```
   Every column returned is strictly numeric (`int`, `int`, `float`, `int`).
2. For each PID (excluding `self_pid`), the collector reads `/proc/<pid>/comm`, null-delimited `/proc/<pid>/cmdline`, and `/proc/<pid>/cgroup` directly in Python.
3. Processes that exit mid-scan raise `FileNotFoundError`, `ProcessLookupError`, or `PermissionError` and are skipped cleanly.

### Script Name Resolution

When an executable is a generic runtime (`GENERIC_EXECUTABLES`: `sh`, `bash`, `python3`, `node`, `java`, `gjs`, `flatpak`, `bwrap`, etc.), `collect_processes()` inspects `cmdline[1:]` for the first non-flag argument containing `/` or ending in `.py`, `.js`, `.sh`, or `.mjs` so separate scripts (for example `worker.py` vs `server.py`) get distinct, readable names instead of collapsing under `python3`.

---

## 3. Systemd Cgroup v2 App Grouping

On modern Linux desktops (such as Zorin OS 18.1 / Ubuntu 24.04 with systemd user sessions), GUI applications run inside `app.slice` cgroup scopes. `parse_cgroup_app()` inspects the last path component of line 1 of `/proc/<pid>/cgroup`:

| Scope Format | Parsed `app_id` | Example |
| :--- | :--- | :--- |
| `app-flatpak-<id>-<num>.scope` | `<id>` (unescaped) | `app-flatpak-ca.andyholmes.Valent-986597901.scope` → `ca.andyholmes.Valent` |
| `app-gnome-<id>-<num>.scope` | `<id>` (unescaped) | `app-gnome-org.gnome.Software-2850.scope` → `org.gnome.Software` |
| `app-<id>-<num>.scope` | `<id>` (unescaped) | `app-antigravity-5286.scope` → `antigravity` |
| `snap.<app>.<unit>.scope` | `<app>` | `snap.firefox.firefox-1234.scope` → `firefox` |

Systemd escapes characters like `-` as `\x2d` in unit names; `systemd_unescape()` decodes `\xHH` sequences before matching against `Gio.DesktopAppInfo` entries.

```mermaid
flowchart TD
    CGroup["/proc/pid/cgroup line 1"] --> ScopeCheck{"Ends with .scope?"}
    ScopeCheck -- "No" --> Fallback["Fallback to proc:<name.lower()>"]
    ScopeCheck -- "Yes" --> PrefixMatch{"Match scope prefix"}
    PrefixMatch -- "app-flatpak-*" --> Strip["Strip prefix & trailing -digits"]
    PrefixMatch -- "app-gnome-*" --> Strip
    PrefixMatch -- "app-*" --> Strip
    PrefixMatch -- "snap.*" --> SnapPart["Extract second dot segment"]
    PrefixMatch -- "Other .scope" --> Fallback
    Strip --> Decode["systemd_unescape() -> app_id"]
    SnapPart --> GroupKey["Group key = app:<app_id.lower()>"]
    Decode --> GroupKey
```

### Selecting `root_pids` and `main_pid`

Inside `build_task_rows(..., grouped=True)`:
- `pid_set` collects all member PIDs of a group.
- `roots` are members whose `ppid` is **not** inside `pid_set` (i.e., top-level entry processes of the app).
- `lead` is the root process with the highest `rss_kb` (used for `main_pid` and representative `cmd`).
- `root_pids` is stored alongside `pids` so graceful `SIGTERM` signals top-level process(es) first, while `SIGKILL` terminates every PID in the group.

---

## 4. GTK 3 Model Chain & Stamp-Safe Multi-Selection

`TaskKillerWindow` chains three GTK models:

1. `self.store` (`Gtk.ListStore` — 11 columns: `COL_CHECKED`, `COL_KEY`, `COL_ICON`, `COL_LABEL_MARKUP`, `COL_NAME_SORT`, `COL_PID`, `COL_CPU_TEXT`, `COL_CPU_VAL`, `COL_MEM_TEXT`, `COL_MEM_VAL`, `COL_CMD`)
2. `self.filter_model` (`Gtk.TreeModelFilter` driven by `_filter_visible_func`)
3. `self.sort_model` (`Gtk.TreeModelSort` driving `Gtk.TreeView`)

### Preventing `TreeModelFilter` Stamp Invalidation

In GTK 3, calling `ListStore.set_value()` emits `row-changed`, causing a wrapping `Gtk.TreeModelFilter` to update its internal stamp and invalidate active `TreeModelFilter` iterators. Calling `filter_model.iter_next()` inside a mutation loop triggers `gtk_tree_model_filter_iter_next` assertions and stops early.

To avoid this completely, `set_all_visible_checked()` performs a **two-phase pass**:
1. **Read-only pass** on `self.filter_model` to collect `visible_keys: Set[str]`.
2. **Mutation pass** on `self.store` (whose iterators remain valid across `set_value`) for keys in `visible_keys`.

### State Preservation Across Refreshes

Every 3 seconds (`GLib.timeout_add_seconds(3, ...)`), `refresh_tasks()`:
- Skips execution if `self.dialog_open` or `self._closing` is `True`.
- Preserves vertical scroll offset (`vadjustment`) via `GLib.idle_add`.
- Preserves highlighted rows (`highlighted_keys`) and checked rows (`self.checked_keys`), automatically pruning keys for processes that have exited.

---

## 5. Zenity Fallback Pipeline

When `--zenity` is passed or `python3-gi` is absent, `run_zenity_fallback()` executes an interactive Bash loop:
1. Gathers user processes with `ps -u "$(id -u)" -o pid=,pcpu=,rss=,args= --sort=-rss`.
2. Formats 6-field records (`FALSE`, `PID`, `Name`, `CPU%`, `Memory`, truncated `Command`) in `awk` (immune to spaces in `comm`).
3. Renders `zenity --list --checklist --print-column=2 --separator="|"` with a `Refresh` extra button.
4. Prompts with `zenity --question --no-markup --default-cancel` offering **Kill (`SIGTERM`)**, **Force Kill (`SIGKILL`)**, and **Cancel**.
5. Checks `kill -0 "$p"` before signaling so already-exited child PIDs do not produce spurious errors.
