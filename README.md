<p align="center">
  <img src="docs/assets/logo.png" alt="Linux Task Killer Logo" width="112">
</p>

<p align="center">
  <img src="docs/assets/banner.svg" alt="Linux Task Killer Banner" width="100%">
</p>

<h1 align="center">Linux Task Killer v2.1.2</h1>

<p align="center">
  <strong>Fast, installable, zero-dependency Linux GUI Task Manager &amp; Safe Process Killer — built with pure <code>/proc</code> telemetry, native GTK 3 icon buttons, White &amp; Obsidian Dark themes, Apps / All / Tree views, checkbox multi-selector, Pause/Resume, Renice, Kill Process Tree, Process Inspector, CSV/JSON export, mandatory confirmation, and universal AppImage &amp; DEB packages.</strong>
</p>

<p align="center">
  <a href="https://ahmedbakr78.github.io/linux-task-killer/"><img src="https://img.shields.io/badge/Website-GitHub%20Pages-2563eb?style=for-the-badge&logo=githubpages&logoColor=white" alt="Website"></a>
  <a href="https://github.com/Ahmedbakr78/linux-task-killer/releases"><img src="https://img.shields.io/github/v/release/Ahmedbakr78/linux-task-killer?style=for-the-badge&color=16a34a" alt="Latest Release"></a>
  <a href="https://github.com/Ahmedbakr78/linux-task-killer/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Ahmedbakr78/linux-task-killer/ci.yml?style=for-the-badge&label=CI" alt="CI Status"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL--3.0-f59e0b?style=for-the-badge" alt="AGPL-3.0 License"></a>
  <img src="https://img.shields.io/badge/Themes-White%20%7C%20Dark%20%7C%20Auto-38bdf8?style=for-the-badge" alt="White and Dark Themes">
  <img src="https://img.shields.io/badge/Packages-AppImage%20%7C%20DEB%20%7C%20.sh-6366f1?style=for-the-badge" alt="AppImage and DEB">
  <img src="https://img.shields.io/badge/Platform-Wayland%20%26%20X11-0ea5e9?style=for-the-badge&logo=linux&logoColor=white" alt="Platform">
</p>

---

## Table of Contents

- [Overview & Design Philosophy](#overview--design-philosophy)
- [Full List of Features](#full-list-of-features)
- [Easy Installation Options](#easy-installation-options)
- [Packaging Choice: AppImage vs DEB vs Flatpak](#packaging-choice-appimage-vs-deb-vs-flatpak)
- [Diagram 1: End-to-End Runtime Architecture](#diagram-1-end-to-end-runtime-architecture)
- [Diagram 2: Pure /proc Sampling & Caching Pipeline](#diagram-2-pure-proc-sampling--caching-pipeline)
- [Diagram 3: Systemd Cgroup v2 App Resolution](#diagram-3-systemd-cgroup-v2-app-resolution)
- [Diagram 4: Unified GTK 3 TreeStore, Filter & Sort Pipeline](#diagram-4-unified-gtk-3-treestore-filter--sort-pipeline)
- [Diagram 5: White, Dark & System Theme CSS Cascade](#diagram-5-white-dark--system-theme-css-cascade)
- [Diagram 6: Multi-Selector & Quick-Filter State Machine](#diagram-6-multi-selector--quick-filter-state-machine)
- [Diagram 7: Two-Stage Kill & Survivor Recovery Sequence](#diagram-7-two-stage-kill--survivor-recovery-sequence)
- [Diagram 8: Self-Installer & Package Deployment Flow](#diagram-8-self-installer--package-deployment-flow)
- [Process States, Signals & Priority Reference](#process-states-signals--priority-reference)
- [CLI Options, Keyboard Shortcuts & Context Menu](#cli-options-keyboard-shortcuts--context-menu)
- [Configuration & Snapshot Export Schemas](#configuration--snapshot-export-schemas)
- [Safety Guarantees & Protected Processes](#safety-guarantees--protected-processes)
- [Comparison with Other Tools](#comparison-with-other-tools)
- [Documentation Index](#documentation-index)
- [Troubleshooting & FAQ](#troubleshooting--faq)
- [Contributing & License](#contributing--license)

---

## Overview & Design Philosophy

**Linux Task Killer** (`kill-task.sh`) is a fast, native desktop task manager and safe process killer for Linux (tested on **Zorin OS 18.1 / Ubuntu 24.04 GNOME Wayland**). It combines the simplicity of a single portable shell entrypoint with the speed of a direct `/proc` telemetry engine in Python and GTK 3 — while automatically falling back to `zenity --list --checklist` on minimal systems.

Modern Linux apps spawn dozens of helper subprocesses (browser content tabs, GPU workers, Electron renderers, Flatpak `bwrap` sandboxes, language servers). Killing a single worker PID often fails to close a frozen app, while legacy X11 tools like `xkill` cannot terminate native **Wayland** windows.

**Linux Task Killer** solves this cleanly:
- **Works identically on Wayland and X11** without root privileges or third-party `pip` packages.
- **Reads `/proc` directly (`ProcSampler`)** with `(pid, starttime)` metadata caching and flicker-free in-place `Gtk.TreeStore` updates.
- **Groups multi-process applications automatically** via systemd cgroup v2 scopes and `.desktop` metadata while letting you inspect individual processes or hierarchical parent-child trees.
- **Never terminates silently** — every kill or kill-tree action requires interactive confirmation with **Cancel** focused by default, warnings for critical desktop services or script ancestors, and automatic 1.3-second survivor recovery.

> Live Website: **[https://ahmedbakr78.github.io/linux-task-killer/](https://ahmedbakr78.github.io/linux-task-killer/)**

---

## Full List of Features

All capabilities below are **100% free, unlimited, offline, and included out of the box**:

### Themes & Interface
1. **Linked White, Dark & Auto Icon Buttons**: Dedicated `[White | Dark | Auto]` linked buttons in the HeaderBar using native GTK symbolic icons (`weather-clear-symbolic`, `weather-clear-night-symbolic`, `preferences-system-symbolic`) with zero emojis.
2. **High-Contrast White (Light) Mode (`LIGHT_CSS`)**: Explicit daylight stylesheet with `background-image: none;` rules that override dark OS themes cleanly so white mode remains crisp on every desktop theme.
3. **Obsidian Dark Mode (`DARK_CSS`)**: Deep dark slate palette optimized for low glare.
4. **System Theme (`Auto`)**: Resets theme overrides so your desktop environment's native GTK theme applies automatically.
5. **Persistent Preferences**: Automatically saves `theme`, `view`, `refresh_sec`, `inspector`, `telemetry`, and `notify_kill` to `~/.config/linux-task-killer/settings.json`.
6. **Built-In HeaderBar Installer**: Displays a one-click **Install** button when running uninstalled, plus **Install / Uninstall from App Menu...** in the tools popover.

### High-Speed Telemetry & Monitoring
7. **Pure `/proc` Telemetry Engine (`ProcSampler`)**: Scans `/proc/stat`, `/proc/meminfo`, `/proc/loadavg`, `/proc/uptime`, and `/proc/<pid>/{stat,statm}` directly in Python without spawning `ps` subprocesses on refresh ticks.
8. **`(pid, starttime)` Static Metadata Caching**: Caches `cmdline`, `cgroup`, resolved `.desktop` names, and icons (`StaticProcMeta`) so repeat refreshes only read dynamic `stat` and `statm` counters.
9. **Flicker-Free In-Place Row Updates**: Uses `_sync_flat_store` and `_sync_tree_store` to update existing `Gtk.TreeStore` rows in place without clearing the model or resetting scroll position.
10. **Live Cairo CPU Sparkline (`CpuSparkline`)**: Renders a 36-point smooth filled CPU history curve alongside live CPU %, RAM usage bar, Swap readout, and 1-minute Load Average + CPU core count.
11. **Configurable Refresh Speeds**: Switch between **1s** (fast), **2s**, **3s**, **5s**, or **Paused** directly from the HeaderBar (`speed_combo`).

### Views, Search & Multi-Selector
12. **Apps View (Grouped)**: Groups multi-process apps (browsers, IDEs, Flatpaks, Snaps) via systemd cgroup v2 scopes (`app-flatpak-*`, `app-gnome-*`, `app-*`, `snap.*`) with `Gio.DesktopAppInfo` names and icons.
13. **All Processes View (`--all`)**: Lists every individual user-owned process with PID, State, CPU %, Memory, Threads, Uptime, and Command.
14. **Hierarchical Tree View (`--tree`)**: Renders an expandable parent-child process tree with automatic ancestor preservation and expansion when filtering.
15. **Checkbox Multi-Selector**: Clickable `Select` column (`Gtk.CellRendererToggle`), header **Select All / Deselect All** checkbox, **Select All** / **Clear** icon buttons, `Ctrl+A`, `Space`, and dynamic `Kill N Tasks...` CTA.
16. **Live Search & Quick-Filter Chips**: Instant filtering across name, PID, state, cgroup scope, and command (`Ctrl+F`), plus 1-click filters for **All**, **CPU >=5%**, **RAM >=100M**, and **Paused/Z**.
17. **Rich Hover Tooltips**: Hovering any row displays full task name, PID / child count, State, CPU %, Memory, Thread count, and full untruncated command line.

### Power Process Controls & Safeguards
18. **Mandatory Kill Confirmation**: Every termination opens a modal dialog asking *"Do you want to kill ...?"* with **Cancel** focused by default.
19. **Two-Stage Graceful & Force Signaling**: **Kill (`SIGTERM`)** targets group `root_pids` first; after 1.3s, non-zombie surviving PIDs prompt for **Force Kill (`SIGKILL`)**.
20. **Kill Process Tree (`Kill Tree...`)**: Recursively walks parent-child relationships (`collect_descendant_pids`) and confirms before terminating an entire process subtree.
21. **Pause & Resume (`SIGSTOP` / `SIGCONT`)**: Freeze heavy CPU/RAM jobs temporarily without losing their state and resume them later (`[Paused]` badge displayed automatically).
22. **Priority Adjustment (`Renice`)**: Change process CPU scheduling priority via right-click menu (**High `-5`**, **Normal `0`**, **Low `+10`**, **Idle `+19`**).
23. **Toggleable Process Inspector (`Ctrl+I`)**: Collapsible bottom card showing `PPID`, `PGID`, `State`, `Threads`, `Nice`, `Uptime`, `PIDs`, `Scope`, `Executable`, and `Command` with **Copy PID**, **Copy Cmd**, and **Open Folder** (`xdg-open`).
24. **CSV & JSON Snapshot Export**: Export all currently visible tasks to `.csv` or `.json` via native save dialog.
25. **Desktop Notifications, Tray Mode & Zenity Fallback**: `libnotify` (`Notify 0.7`) status notifications, optional `--tray` indicator (`AyatanaAppIndicator3`), and automatic `zenity --list --checklist` fallback (`--zenity`).

---

## Easy Installation Options

### 1. Native `.deb` Package (Zorin OS / Ubuntu / Debian — System Install)

Download `linux-task-killer_2.1.2_all.deb` from [Releases](https://github.com/Ahmedbakr78/linux-task-killer/releases) and double-click it, or install from terminal:

```bash
sudo apt install ./linux-task-killer_2.1.2_all.deb
```

Installs `/usr/bin/kill-task`, desktop launcher, AppStream metadata, and `48x48`–`512x512` rounded PNG icons.

### 2. Universal AppImage (Any x86_64 Linux Distribution)

Download `Linux_Task_Killer-2.1.2-x86_64.AppImage` from [Releases](https://github.com/Ahmedbakr78/linux-task-killer/releases):

```bash
chmod +x Linux_Task_Killer-2.1.2-x86_64.AppImage
./Linux_Task_Killer-2.1.2-x86_64.AppImage             # run directly
./Linux_Task_Killer-2.1.2-x86_64.AppImage --install   # install to ~/.local/bin & App Menu
```

### 3. Built-In GUI Install Button

Launch `./kill-task.sh` or the `.AppImage` directly and click **Install** in the HeaderBar (or open the menu and select **Install to App Menu...**). To uninstall later, use **Uninstall from App Menu...** or run `--uninstall`.

### 4. From Repository Source

```bash
chmod +x kill-task.sh install.sh
./kill-task.sh --install      # or ./install.sh
./kill-task.sh --uninstall    # or ./install.sh --uninstall
```

---

## Packaging Choice: AppImage vs DEB vs Flatpak

| Package Format | Host `/proc` & Signaling | Integration & Portability | Verdict |
| :--- | :--- | :--- | :--- |
| **AppImage** (`Linux_Task_Killer-2.1.2-x86_64.AppImage`) | **Full native host access** (no PID sandbox) | ~987 KB single portable executable, runs on any distro, supports `--install` | **Best Universal Format** |
| **Debian `.deb`** (`linux-task-killer_2.1.2_all.deb`) | **Full native host access** | ~66 KB native package (`apt`, `/usr/bin/kill-task`, multi-size icons) | **Best for Ubuntu / Zorin / Debian** |
| **Flatpak** (`packaging/flatpak/io.github.ahmedbakr78.TaskKiller.yml`) | Restricted by Bubblewrap PID namespace | Sandboxed; requires `flatpak-spawn --host` workarounds to view host PIDs | Reference manifest included |

See [docs/PACKAGING.md](docs/PACKAGING.md) for complete build instructions and package layouts.

---

## Diagram 1: End-to-End Runtime Architecture

```mermaid
flowchart TB
    Entry["kill-task.sh / AppImage / .deb"] --> Flags["Parse --apps, --all, --tree, --theme, --install, --uninstall, --tray, --zenity"]
    Flags --> InstallCheck{"--install or --uninstall?"}
    InstallCheck -- "Yes" --> Installer["install_user_app() / uninstall_user_app() -> exit 0"]
    InstallCheck -- "No" --> Display{"DISPLAY or WAYLAND_DISPLAY set?"}
    Display -- "No" --> ErrExit["Print error to stderr and exit 1"]
    Display -- "Yes" --> ModeCheck{"python3 + Gtk 3.0 available and not --zenity?"}
    ModeCheck -- "No" --> Zenity["run_zenity_fallback() (zenity --list --checklist)"]
    ModeCheck -- "Yes" --> App["TaskKillerWindow (GTK 3)"]

    subgraph Core ["Linux Task Killer v2.1.1 Core"]
        Sampler["ProcSampler (/proc/stat, /proc/meminfo, /proc/<pid>/* + cache)"]
        Theme["Theme Engine (White / Dark / Auto CSS + settings.json)"]
        Spark["CpuSparkline (Cairo 36-point area graph)"]
        Tree["Unified Gtk.TreeStore -> TreeModelFilter -> TreeModelSort"]
        Inspector["Process Inspector Drawer + Clipboard + xdg-open"]
        Actions["Kill / Kill Tree / Pause / Resume / Renice / CSV & JSON Export / Install"]

        Sampler --> Spark
        Sampler --> Tree
        Theme --> Tree
        Theme --> Spark
        Tree --> Inspector
        Tree --> Actions
    end

    App --> Core
```

---

## Diagram 2: Pure /proc Sampling & Caching Pipeline

```mermaid
flowchart LR
    Sys["Read /proc/stat, /proc/meminfo, /proc/loadavg, /proc/uptime"] --> Tel["Build SystemTelemetry (CPU%, RAM, Swap, Load)"]
    Scan["os.scandir('/proc') filtered by st_uid == os.getuid()"] --> Stat["Parse /proc/pid/stat & /proc/pid/statm"]
    Stat --> Anc["Walk ppid_map from self_pid -> mark ancestors"]
    Stat --> Key{"(pid, starttime) in _meta_cache and comm unchanged?"}
    Key -- "Yes (Fast Hit)" --> Hit["Reuse cached StaticProcMeta"]
    Key -- "No (Cache Miss)" --> Miss["Read cmdline, cgroup, exe symlink; resolve DesktopIndex"]
    Hit --> Delta["Compute delta CPU% using total jiffies & ncpus"]
    Miss --> Delta
    Delta --> Prune["Prune exited PIDs from _meta_cache"]
    Prune --> Rows["build_task_rows(procs, grouped=(view_mode=='apps'))"]
```

---

## Diagram 3: Systemd Cgroup v2 App Resolution

```mermaid
flowchart TD
    CGroup["Line 1 of /proc/pid/cgroup"] --> ScopeCheck{"Ends with .scope?"}
    ScopeCheck -- "No" --> ProcFallback["Fallback key = proc:<proc_name.lower()>"]
    ScopeCheck -- "Yes" --> Prefix{"Match scope prefix"}
    Prefix -- "app-flatpak-*" --> Strip["Strip prefix and trailing -digits"]
    Prefix -- "app-gnome-*" --> Strip
    Prefix -- "app-*" --> Strip
    Prefix -- "snap.*" --> SnapExtract["Extract snap app segment"]
    Prefix -- "Other .scope" --> ProcFallback
    Strip --> Unescape["systemd_unescape() (decode \\xHH sequences)"]
    SnapExtract --> AppMatch["DesktopIndex.resolve(app_id, proc_name)"]
    Unescape --> AppMatch
    ProcFallback --> AppMatch
    AppMatch --> Classify["Evaluate CRITICAL_NAMES, INFRA_NAMES, INFRA_PREFIXES, ancestors"]
    Classify --> ViewFilter{"Apps view?"}
    ViewFilter -- "Yes" --> HideInfra["Exclude is_infra processes; group by app_id/name; find root_pids"]
    ViewFilter -- "No (All / Tree)" --> KeepAll["Include all user PIDs with [system] badge on critical rows"]
```

---

## Diagram 4: Unified GTK 3 TreeStore, Filter & Sort Pipeline

```mermaid
flowchart LR
    Store["Gtk.TreeStore (15 typed columns: checked, key, pixbuf, markup, name_sort, pid, state, cpu_str, cpu_val, mem_str, mem_val, threads, uptime, uptime_val, cmd)"]
    Filter["Gtk.TreeModelFilter (_filter_visible_func checks search query, quick_filter, and _tree_filter_keys ancestors)"]
    Sort["Gtk.TreeModelSort (numeric sort on PID, CPU, Memory, Threads, Uptime; lexical on Name, State, Command)"]
    View["Gtk.TreeView (CellRendererToggle + Pixbuf + Pango Markup + Hover Tooltip + Context Menu)"]

    Store --> Filter --> Sort --> View
```

---

## Diagram 5: White, Dark & System Theme CSS Cascade

```mermaid
flowchart TD
    Action["User clicks [White | Dark | Auto] or presses Ctrl+T or passes --theme="] --> Clear["Remove previous _css_provider from Gdk.Screen"]
    Clear --> Mode{"Selected Mode?"}
    Mode -- "light (White)" --> LightSet["gtk-application-prefer-dark-theme = False"]
    LightSet --> LightCSS["Apply LIGHT_CSS (PRIORITY_USER, background-image: none)"]
    Mode -- "dark (Dark)" --> DarkSet["gtk-application-prefer-dark-theme = True"]
    DarkSet --> DarkCSS["Apply DARK_CSS (PRIORITY_USER, background-image: none)"]
    Mode -- "system (Auto)" --> SysReset["Reset gtk-application-prefer-dark-theme; inherit OS GTK theme"]
    LightCSS --> Redraw["Update CpuSparkline palette, sync toggle button, persist settings.json"]
    DarkCSS --> Redraw
    SysReset --> Redraw
```

---

## Diagram 6: Multi-Selector & Quick-Filter State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle: "Launch (checked_keys empty)"
    Idle --> Highlighted: "Click / Shift+Click / Ctrl+Click row(s)"
    Idle --> MultiChecked: "Click checkbox / Space / Select All / Ctrl+A"
    Highlighted --> MultiChecked: "Click checkbox or press Space"
    MultiChecked --> MultiChecked: "Toggle checkboxes (preserved across refreshes)"
    MultiChecked --> Filtered: "Type search or choose CPU>=5% / RAM>=100M / Paused"
    Filtered --> MultiChecked: "Select All checks only currently visible matches"
    MultiChecked --> Idle: "Click Clear or uncheck last item"
    Highlighted --> ConfirmPrompt: "Kill / Kill Tree / Delete / Double-click"
    MultiChecked --> ConfirmPrompt: "Kill N Tasks / Kill Tree / Delete"
    ConfirmPrompt --> MultiChecked: "Cancel (selection preserved)"
    ConfirmPrompt --> ExecutingKill: "Confirm SIGTERM or SIGKILL"
    ExecutingKill --> SurvivorCheck: "SIGTERM sent (1300ms timer)"
    ExecutingKill --> Idle: "SIGKILL sent & exited keys pruned"
    SurvivorCheck --> ForceKillPrompt: "Non-zombie PIDs still alive"
    SurvivorCheck --> Idle: "All targets exited"
    ForceKillPrompt --> Idle: "Keep Running or Force Kill complete"
```

---

## Diagram 7: Two-Stage Kill & Survivor Recovery Sequence

```mermaid
sequenceDiagram
    actor User
    participant GUI as "TaskKillerWindow"
    participant Dialog as "Modal Confirmation Dialog"
    participant Kernel as "Linux Kernel (/proc & os.kill)"

    User->>GUI: Select task(s) and click Kill (or Kill Tree)
    GUI->>GUI: Pause auto-refresh (dialog_open = True)
    GUI->>Dialog: Ask "Do you want to kill ...?" (Cancel focused by default + ancestor/system warnings)

    alt User cancels
        Dialog-->>User: No signal sent
        GUI->>GUI: Resume auto-refresh
    else User confirms Kill (SIGTERM)
        GUI->>Kernel: os.kill(pid, SIGTERM) on root_pids (or descendant tree)
        GUI->>GUI: Refresh table after 250ms & send Notify notification
        GUI->>Kernel: Poll _is_pid_alive(pid) at 1300ms (ignore 'Z' zombies)
        alt Non-zombie survivors remain
            GUI->>Dialog: Prompt "Still running — Force Kill (SIGKILL)?"
            opt User clicks Force Kill (SIGKILL)
                GUI->>Kernel: os.kill(pid, SIGKILL) on alive PIDs
                GUI->>GUI: Refresh table after 250ms
            end
        else All exited cleanly
            GUI->>GUI: Prune exited keys from checked_keys
        end
    else User confirms Force Kill (SIGKILL)
        GUI->>Kernel: os.kill(pid, SIGKILL) on all target PIDs immediately
        GUI->>GUI: Refresh table after 250ms
    end
```

---

## Diagram 8: Self-Installer & Package Deployment Flow

```mermaid
flowchart TB
    Source["Source: kill-task.sh / AppImage ($APPIMAGE) / .deb"] --> Method{"Installation Path"}
    Method -- ".deb (apt install)" --> SysBin["/usr/bin/kill-task + /usr/share/applications + 48..512px icons"]
    Method -- "--install / install.sh / GUI Install Button" --> UserBin["~/.local/bin/kill-task + ~/.local/share/applications/io.github.ahmedbakr78.TaskKiller.desktop + 512px icon"]
    Method -- "Portable Run" --> DirectRun["Execute AppImage or kill-task.sh directly with zero system changes"]
    UserBin --> CacheUpdate["Run update-desktop-database & gtk-update-icon-cache"]
    SysBin --> MenuEntry["Appears in GNOME / Zorin OS Application Menu as Linux Task Killer"]
    CacheUpdate --> MenuEntry
```

---

## Process States, Signals & Priority Reference

### Kernel Process States (`STATE_LABELS`)

| `/proc` Code | UI State Label | Meaning |
| :---: | :--- | :--- |
| `R` | `Running` | Currently executing or runnable in scheduler queue |
| `S` | `Sleeping` | Interruptible sleep (normal idle desktop app) |
| `I` | `Idle` | Idle kernel/worker thread |
| `D` | `Disk I/O` | Uninterruptible sleep waiting on disk or hardware I/O |
| `T` | `Paused` | Stopped by signal (`SIGSTOP`) — resumes via `SIGCONT` |
| `t` | `Tracing` | Stopped by debugger tracing |
| `Z` | `Zombie` | Terminated process waiting for parent `wait()` (skipped in survivor check) |
| `X` | `Dead` | Terminated |

### Supported Signals & Priority Presets

| Action | Signal / Call | Scope | Confirmation Required? |
| :--- | :--- | :--- | :--- |
| **Kill** | `SIGTERM` (`15`) | `root_pids` (Apps/All) or full tree | Yes (Cancel default) |
| **Force Kill** | `SIGKILL` (`9`) | All `pids` in group or tree | Yes (Cancel default) |
| **Kill Tree** | `SIGTERM` / `SIGKILL` | Recursive `collect_descendant_pids` | Yes (Cancel default) |
| **Pause** | `SIGSTOP` (`19`) | All `pids` of selected tasks | Immediate reversible stop |
| **Resume** | `SIGCONT` (`18`) | All `pids` of paused tasks | Immediate resume |
| **Set Priority** | `os.setpriority` (`PRIO_PROCESS`) | `High (-5)`, `Normal (0)`, `Low (+10)`, `Idle (+19)` | Context menu (`-5` may require `CAP_SYS_NICE`) |

---

## CLI Options, Keyboard Shortcuts & Context Menu

### CLI Options

| Flag | Description |
| :--- | :--- |
| `--apps` | Start in grouped **Apps** view (default) |
| `--all` | Start in **All Processes** view |
| `--tree` | Start in expandable **Tree** view |
| `--theme=light\|white\|dark\|system` | Override initial theme |
| `--tray` | Enable system tray indicator icon (`AyatanaAppIndicator3`) |
| `--zenity` | Force the `zenity --list --checklist` fallback interface |
| `--install` | Install binary, `512x512` PNG logo, and `.desktop` launcher to `~/.local` |
| `--uninstall` | Remove user-local installation from `~/.local` |
| `-v`, `--version` | Print `Linux Task Killer 2.1.2` and exit |
| `-h`, `--help` | Show CLI usage and exit |

### Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Ctrl+F` | Focus the live search box |
| `Ctrl+T` | Cycle **White / Dark / Auto** theme |
| `Ctrl+I` | Toggle the **Process Inspector** drawer |
| `Ctrl+A` | Check all currently visible tasks (when search box is unfocused) |
| `Space` | Toggle checkboxes on currently highlighted row(s) |
| `Delete` | Open Kill confirmation dialog for checked/highlighted task(s) |
| `Enter` / Double-click | Confirm kill on single row (or toggle checkbox when multi-selecting) |
| `F5` or `Ctrl+R` | Refresh telemetry and task list immediately |
| `Esc` | Clear the active search query |

### Right-Click Context Menu

Right-clicking any row opens quick actions for the selected task(s):
- **Kill Selected...** (`SIGTERM` / `SIGKILL` confirmation)
- **Kill Process Tree...** (recursive descendant confirmation)
- **Pause (`SIGSTOP`)** / **Resume (`SIGCONT`)**
- **Set Priority (Renice)** (`High (-5)`, `Normal (0)`, `Low (+10)`, `Idle (+19)`)
- **Inspect Details** (opens Process Inspector drawer)
- **Copy PID** / **Copy Command**
- **Open Executable Folder** (`xdg-open` on `os.path.dirname(exe_path)`)

---

## Configuration & Snapshot Export Schemas

### Persistent Settings (`~/.config/linux-task-killer/settings.json`)

```json
{
  "theme": "dark",
  "view": "apps",
  "refresh_sec": 3,
  "inspector": false,
  "telemetry": true,
  "notify_kill": true
}
```

### Exported JSON Snapshot Schema

Export via the HeaderBar menu -> **Export Visible Tasks to JSON...**:

```json
[
  {
    "name": "Firefox",
    "pid": 4120,
    "pids": [4120, 4199, 4215],
    "state": "Sleeping",
    "cpu_percent": 12.4,
    "memory_kb": 862720,
    "threads": 48,
    "nice": 0,
    "uptime": "2h 14m",
    "command": "/usr/lib/firefox/firefox"
  }
]
```

CSV exports include columns: `Name, PID, ProcessCount, State, CPU%, MemoryKB, Threads, Nice, Uptime, Command`.

---

## Safety Guarantees & Protected Processes

- **Strict User-UID Scoping**: Reads only processes where `st_uid == os.getuid()` — never invokes `sudo` or touches root daemons.
- **Cancel-Focused Prompts**: Every confirmation dialog focuses **Cancel** or **Keep Running** by default.
- **Ancestor Process Detection**: Walks `ppid` links from `self_pid` up to PID `1`; targeting an ancestor terminal or IDE displays an explicit warning.
- **Core Desktop Protection**: Processes in `CRITICAL_NAMES` (`gnome-shell`, `systemd`, `dbus-daemon`, `pipewire`, `wireplumber`, `xwayland`, `gdm-wayland-session`, `gnome-keyring-daemon`, etc.) are hidden in **Apps** mode, marked `[system]` in **All**/**Tree** modes, and trigger a session-disruption warning if selected.
- **Markup & Shell Safety**: Escapes all dynamic text via `GLib.markup_escape_text()` (or `--no-markup` in Zenity) and uses direct `os.kill()` calls without shell interpolation.

See [docs/SAFETY.md](docs/SAFETY.md) for the complete list of protected and infrastructure process names.

---

## Comparison with Other Tools

| Feature | Linux Task Killer v2.1.1 | GNOME System Monitor | `xkill` | `htop` / `pkill` |
| :--- | :---: | :---: | :---: | :---: |
| Works on native Wayland & X11 | Yes | Yes | XWayland only | Yes (CLI) |
| White, Dark & System themes (explicit CSS) | Yes | OS theme only | N/A | Terminal theme |
| Groups multi-process apps via cgroup v2 | Yes | Partial | Window-only | No |
| Checkbox multi-selector + Search-Select | Yes | `Ctrl/Shift` only | Single click | `htop` tagging |
| Always confirms before killing | Yes | Configurable | **No** | `htop` yes; `pkill` no |
| Kill Process Tree + Pause/Resume + Renice | Yes | Partial | No | `htop` partial |
| 1.3s non-zombie Force Kill recovery | Yes | No | N/A | Manual |
| AppImage, `.deb`, and single `.sh` with fallback | Yes | Distro package | X11 package | CLI package |

---

## Documentation Index

- **[Architecture Deep Dive](docs/ARCHITECTURE.md)** — `ProcSampler` internals, `/proc` math, `TreeStore` schema, and class diagrams.
- **[Usage & Power Features Guide](docs/USAGE.md)** — Workflows for themes, multi-selector, Tree view, Pause/Resume, and export.
- **[Safety & Security Model](docs/SAFETY.md)** — Process classification tables, signal semantics, and escaping guarantees.
- **[Packaging & Distribution Guide](docs/PACKAGING.md)** — AppImage, `.deb`, AppStream metadata, and Flatpak sandbox comparison.
- **[Development & Testing Guide](docs/DEVELOPMENT.md)** — Automated test matrix, `xvfb-run` CI pipeline, and code guidelines.
- **[Changelog](CHANGELOG.md)** — Full version history (`v1.0.0` to `v2.1.1`).
- **[Contributing Guide](CONTRIBUTING.md)** & **[Security Policy](SECURITY.md)**
- **[Interactive Website](https://ahmedbakr78.github.io/linux-task-killer/)**

---

## Troubleshooting & FAQ

**1. Why does Light/White Mode work even when my Zorin/GNOME desktop is in Dark Mode?**
`apply_theme("light")` explicitly applies `LIGHT_CSS` at `Gtk.STYLE_PROVIDER_PRIORITY_USER` with `background-image: none;` across headers, treeviews, bars, menus, and buttons, overriding dark desktop theme gradients.

**2. Why does a frozen app sometimes trigger a second dialog 1.3 seconds after `SIGTERM`?**
`SIGTERM` politely asks the application to save and close. If non-zombie processes remain alive after `1300ms`, `_check_survivors()` asks whether you want to send `SIGKILL`.

**3. Why can't I renice a process to `-5`?**
Standard Linux user privileges allow raising `nice` (`0` to `+19`) freely, while negative `nice` values (`-5`) require `CAP_SYS_NICE` or `RLIMIT_NICE` configured on your system. When blocked, the app displays a clear permission error dialog.

**4. What if `python3-gi` is missing on a minimal Linux system?**
`kill-task.sh` automatically detects the absence of `Gtk 3.0` bindings and launches `run_zenity_fallback()` using `zenity --list --checklist` with confirmation prompts.

---

## Contributing & License

Contributions, bug reports, and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

Licensed under the **GNU Affero General Public License v3.0 (AGPL-3.0)** — see [LICENSE](LICENSE).
