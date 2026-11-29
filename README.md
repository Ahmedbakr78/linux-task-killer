<p align="center">
  <img src="docs/assets/banner.svg" alt="Linux Task Killer Banner" width="100%">
</p>

<h1 align="center">Linux Task Killer v2.0.0</h1>

<p align="center">
  <strong>Blazing-fast Linux GUI Task Manager &amp; Safe Process Killer — featuring White &amp; Dark Modes, pure <code>/proc</code> telemetry, Apps / All / Tree views, checkbox multi-selector, Pause/Resume, Renice, Kill Process Tree, Process Inspector, CSV/JSON export, mandatory confirmation, and universal AppImage &amp; DEB packages.</strong>
</p>

<p align="center">
  <a href="https://ahmedbakr78.github.io/linux-task-killer/"><img src="https://img.shields.io/badge/Website-GitHub%20Pages-2563eb?style=for-the-badge&logo=githubpages&logoColor=white" alt="Website"></a>
  <a href="https://github.com/Ahmedbakr78/linux-task-killer/releases"><img src="https://img.shields.io/github/v/release/Ahmedbakr78/linux-task-killer?style=for-the-badge&color=16a34a" alt="Latest Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-f59e0b?style=for-the-badge" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/Themes-White%20%26%20Dark-38bdf8?style=for-the-badge" alt="White and Dark Themes">
  <img src="https://img.shields.io/badge/Packages-AppImage%20%7C%20DEB%20%7C%20.sh-6366f1?style=for-the-badge" alt="AppImage and DEB">
  <img src="https://img.shields.io/badge/Platform-Wayland%20%26%20X11-0ea5e9?style=for-the-badge&logo=linux&logoColor=white" alt="Platform">
</p>

---

## Table of Contents

- [Full List of Features](#full-list-of-features)
- [Packaging Choice: AppImage vs DEB vs Flatpak](#packaging-choice-appimage-vs-deb-vs-flatpak)
- [System Architecture](#system-architecture)
- [Pure /proc Telemetry & Caching Pipeline](#pure-proc-telemetry--caching-pipeline)
- [Safe Kill & Survivor Recovery Flow](#safe-kill--survivor-recovery-flow)
- [Download, Install & Build Packages](#download-install--build-packages)
- [CLI Options & Keyboard Shortcuts](#cli-options--keyboard-shortcuts)
- [Documentation Index](#documentation-index)
- [License](#license)

---

## Full List of Features

All features are **100% free, unlimited, offline, and require zero third-party `pip` dependencies**:

### Themes & Interface
1. **White (Light) Mode (`☀ White`)**: Clean, high-contrast daylight theme with crisp white surfaces, slate borders, and deep ink typography — overrides dark OS themes cleanly so light mode always stays readable.
2. **Obsidian Dark Mode (`🌙 Dark`)**: Deep slate/obsidian dark palette tuned for low eye strain.
3. **System Theme (`⚙ System`)**: Inherits your desktop's native GTK theme automatically.
4. **Persistent Settings**: Remembers your chosen theme, default view, refresh speed, inspector state, and telemetry bar visibility in `~/.config/linux-task-killer/settings.json`.
5. **In-App Features & Shortcuts Directory (`✨ Features`)**: Built-in dialog inside the app listing all features and shortcuts.

### High-Speed Telemetry & Monitoring
6. **Pure `/proc` Engine (`ProcSampler`)**: Reads `/proc/stat`, `/proc/meminfo`, `/proc/loadavg`, `/proc/uptime`, and `/proc/<pid>/{stat,statm}` directly in Python without spawning `ps` subprocesses on every refresh.
7. **Static Metadata Caching**: Caches `cmdline`, `cgroup`, resolved `.desktop` names, and icons per `(pid, starttime)` so repeat refreshes take milliseconds.
8. **Flicker-Free In-Place Updates**: Updates existing rows in `Gtk.TreeStore` in place (`_sync_flat_store` / `_sync_tree_store`) without clearing or jumping the scroll position.
9. **Live Cairo CPU Sparkline**: Real-time 36-sample CPU history graph (`CpuSparkline`) plus CPU %, RAM bar, Swap usage, and 1-minute Load Average + CPU core count.
10. **Configurable Refresh Rates**: Switch between **1s (Turbo)**, **2s**, **3s**, **5s**, or **Paused** directly from the HeaderBar.

### Views, Search & Multi-Selector
11. **Apps View (Grouped)**: Groups multi-process apps (browsers, IDEs, Flatpak, Snap) via systemd cgroup v2 scopes (`app-flatpak-*`, `app-gnome-*`, `app-*`, `snap.*`) with `Gio.DesktopAppInfo` names and cached icons.
12. **All Processes View**: Displays every individual user-owned process with PID, State, CPU%, Memory, Threads, Uptime, and Command.
13. **Hierarchical Tree View (`Tree`)**: Expandable parent → child process tree with automatic branch expansion during search.
14. **Checkbox Multi-Selector**: Clickable `Select` column checkboxes, header **Select All / Deselect All** checkbox, **Select All** / **Clear** buttons, `Ctrl+A`, `Space`, and dynamic `Kill N Tasks...` CTA.
15. **Live Search & Quick-Filter Chips**: Instant search across name, PID, state, cgroup, and command (`Ctrl+F`), plus 1-click filters for **All**, **CPU >=5%**, **RAM >=100M**, and **Paused/Z**.

### Power Process Controls & Safeguards
16. **Mandatory Kill Confirmation**: Every kill always opens a modal prompt (*"Do you want to kill ...?"*) with **Cancel** focused by default.
17. **Two-Stage Signaling & Survivor Recovery**: Graceful **Kill (`SIGTERM`)** targets group `root_pids` first; after 1.3s, non-zombie survivors trigger an optional **Force Kill (`SIGKILL`)** follow-up.
18. **Kill Process Tree (`Kill Tree...`)**: Recursively discovers and terminates a process and all its descendant children (`collect_descendant_pids`).
19. **Pause & Resume (`SIGSTOP` / `SIGCONT`)**: Freeze heavy background jobs temporarily and resume them later (`[Paused]` badge shown automatically).
20. **Priority Control (`Renice`)**: Change process niceness via right-click context menu (**High `-5`**, **Normal `0`**, **Low `+10`**, **Idle `+19`**).
21. **Process Inspector Drawer (`Ctrl+I`)**: Collapsible panel displaying PPID, PGID, State, Threads, Nice, Uptime, Cgroup Scope, Executable path, and full Command with **Copy PID**, **Copy Cmd**, and **Open Folder** buttons.
22. **Export Snapshots (CSV / JSON)**: Save the current visible task list to `.csv` or `.json`.
23. **Desktop Notifications & Optional Tray (`--tray`)**: Optional `libnotify` notifications on kill and `AyatanaAppIndicator3` tray quick menu.
24. **Critical Session & Ancestor Warnings**: Protects `gnome-shell`, `systemd`, `pipewire`, `dbus-daemon`, and any ancestor PID of Task Killer with explicit warnings.
25. **Automatic Zenity Checklist Fallback**: Falls back smoothly to `zenity --list --checklist` on minimal systems or via `--zenity`.

---

## Packaging Choice: AppImage vs DEB vs Flatpak

For a **host system task killer**, **AppImage** (universal Linux) and **`.deb`** (native Ubuntu / Debian / Zorin OS) are significantly better than Flatpak:

| Package Format | Host `/proc` & `os.kill` Access | Startup & Size | Verdict |
| :--- | :--- | :--- | :--- |
| **AppImage** (`Linux_Task_Killer-2.0.0-x86_64.AppImage`) | **Full native host access** (no PID sandbox) | ~959 KB, double-click anywhere on Linux | **Best Universal Format** |
| **Debian `.deb`** (`linux-task-killer_2.0.0_all.deb`) | **Full native host access** | ~43 KB, integrates into `apt` & app menu | **Best for Zorin / Ubuntu / Debian** |
| **Flatpak / Flathub** (`packaging/flatpak/*.yml`) | Restricted by Bubblewrap PID namespace (requires `flatpak-spawn --host` workarounds) | Sandboxed | Reference manifest included |

---

## System Architecture

```mermaid
flowchart TB
    Entry["kill-task.sh / AppImage / .deb"] --> Flags["Parse --apps, --all, --tree, --theme, --tray, --zenity"]
    Flags --> Display{"DISPLAY or WAYLAND_DISPLAY?"}
    Display -- "No" --> ErrExit["Exit 1 with stderr message"]
    Display -- "Yes" --> ModeCheck{"python3 + Gtk 3.0 and not --zenity?"}
    ModeCheck -- "No" --> Zenity["run_zenity_fallback (--checklist)"]
    ModeCheck -- "Yes" --> App["TaskKillerWindow (GTK 3)"]

    subgraph Core ["v2.0.0 High-Speed Core"]
        Sampler["ProcSampler (/proc/stat, /proc/meminfo, /proc/<pid>/* + cache)"]
        Theme["Theme Engine (LIGHT_CSS / DARK_CSS / System + settings.json)"]
        Spark["CpuSparkline (Cairo 36-point area graph)"]
        Tree["Unified Gtk.TreeStore -> TreeModelFilter -> TreeModelSort"]
        Actions["Kill / Kill Tree / Pause / Resume / Renice / CSV & JSON Export"]

        Sampler --> Spark
        Sampler --> Tree
        Theme --> Tree
        Tree --> Actions
    end

    App --> Core
```

---

## Pure /proc Telemetry & Caching Pipeline

```mermaid
flowchart LR
    Scan["os.scandir('/proc')"] --> Stat["Read /proc/pid/{stat,statm}"]
    Stat --> Key{"(pid, starttime) in _meta_cache?"}
    Key -- "Yes (~1ms)" --> Hit["Reuse cached cmdline, cgroup, app_id, icon"]
    Key -- "No" --> Miss["Read cmdline, cgroup, exe & resolve Gio.DesktopAppInfo"]
    Hit --> Delta["Compute delta CPU % & uptime"]
    Miss --> Delta
    Delta --> View{"View Mode?"}
    View -- "apps" --> SyncFlat1["In-place update grouped rows"]
    View -- "all" --> SyncFlat2["In-place update all PIDs"]
    View -- "tree" --> SyncTree["Build/update parent -> child TreeStore"]
```

---

## Safe Kill & Survivor Recovery Flow

```mermaid
sequenceDiagram
    actor User
    participant GUI as "TaskKillerWindow"
    participant Dialog as "Modal Confirmation"
    participant OS as "Linux Kernel (/proc & os.kill)"

    User->>GUI: Select tasks via checkboxes / tree & click Kill (or Kill Tree)
    GUI->>Dialog: Ask "Do you want to kill ...?" (Cancel focused by default)
    alt User cancels
        Dialog-->>User: No signal sent
    else User chooses Kill (SIGTERM)
        GUI->>OS: Signal root_pids (or full tree if Kill Tree)
        GUI->>OS: Check _is_pid_alive after 1.3s (ignore 'Z' zombies)
        opt Non-zombie survivors found
            GUI->>Dialog: Prompt "Still running — Force Kill (SIGKILL)?"
            opt Confirmed
                GUI->>OS: Signal survivors (SIGKILL)
            end
        end
    else User chooses Force Kill (SIGKILL)
        GUI->>OS: Signal all target PIDs immediately (SIGKILL)
    end
```

---

## Download, Install & Build Packages

### Option 1: Universal AppImage (Recommended — Works on Any Distro)

Download `Linux_Task_Killer-2.0.0-x86_64.AppImage` from [Releases](https://github.com/Ahmedbakr78/linux-task-killer/releases):
```bash
chmod +x Linux_Task_Killer-2.0.0-x86_64.AppImage
./Linux_Task_Killer-2.0.0-x86_64.AppImage
```

Or build it locally:
```bash
./packaging/build-appimage.sh
```

### Option 2: Native `.deb` Package (Zorin OS / Ubuntu / Debian)

```bash
./packaging/build-deb.sh
sudo apt install ./dist/linux-task-killer_2.0.0_all.deb
```

### Option 3: Direct `.sh` Script or User-Local Menu Install

```bash
chmod +x kill-task.sh
./kill-task.sh          # run directly
./install.sh            # install to ~/.local/bin/kill-task + app menu
```

---

## CLI Options & Keyboard Shortcuts

### CLI Options

| Flag | Description |
| :--- | :--- |
| `--apps` | Start in grouped **Apps** view (default) |
| `--all` | Start in **All Processes** view |
| `--tree` | Start in expandable **Tree** view |
| `--theme=light\|white\|dark\|system` | Start with White (Light), Dark, or System theme |
| `--tray` | Enable system tray indicator (`AyatanaAppIndicator3`) |
| `--zenity` | Force Zenity checklist fallback |
| `-v`, `--version` | Show version (`2.0.0`) |
| `-h`, `--help` | Show CLI help |

### Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Ctrl+F` | Focus live search bar |
| `Ctrl+T` | Cycle **White / Dark / System** theme |
| `Ctrl+I` | Toggle **Process Inspector** drawer |
| `Ctrl+A` | Check all currently visible tasks |
| `Space` | Toggle checkboxes on highlighted rows |
| `Delete` | Open Kill confirmation dialog |
| `F5` / `Ctrl+R` | Refresh immediately |
| `Esc` | Clear search query |

---

## Documentation Index

- **[Architecture Deep Dive](docs/ARCHITECTURE.md)**
- **[Usage & Multi-Selector Guide](docs/USAGE.md)**
- **[Safety & Security Model](docs/SAFETY.md)**
- **[Changelog](CHANGELOG.md)**
- **[Contributing Guide](CONTRIBUTING.md)**
- **[Security Policy](SECURITY.md)**
- **[Live Website](https://ahmedbakr78.github.io/linux-task-killer/)**

---

## License

Licensed under the **MIT License** — see [LICENSE](LICENSE).
