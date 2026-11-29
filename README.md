<p align="center">
  <img src="docs/assets/banner.svg" alt="Linux Task Killer Banner" width="100%">
</p>

<h1 align="center">Linux Task Killer v2.1.0</h1>

<p align="center">
  <strong>Fast, installable Linux GUI Task Manager &amp; Safe Process Killer — featuring dedicated White &amp; Dark icon buttons, pure <code>/proc</code> telemetry, Apps / All / Tree views, checkbox multi-selector, Pause/Resume, Renice, Kill Process Tree, Process Inspector, CSV/JSON export, mandatory confirmation, and universal AppImage &amp; DEB packages.</strong>
</p>

<p align="center">
  <a href="https://ahmedbakr78.github.io/linux-task-killer/"><img src="https://img.shields.io/badge/Website-GitHub%20Pages-2563eb?style=for-the-badge&logo=githubpages&logoColor=white" alt="Website"></a>
  <a href="https://github.com/Ahmedbakr78/linux-task-killer/releases"><img src="https://img.shields.io/github/v/release/Ahmedbakr78/linux-task-killer?style=for-the-badge&color=16a34a" alt="Latest Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-f59e0b?style=for-the-badge" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/Themes-White%20%7C%20Dark%20%7C%20Auto-38bdf8?style=for-the-badge" alt="White and Dark Themes">
  <img src="https://img.shields.io/badge/Packages-AppImage%20%7C%20DEB%20%7C%20.sh-6366f1?style=for-the-badge" alt="AppImage and DEB">
  <img src="https://img.shields.io/badge/Platform-Wayland%20%26%20X11-0ea5e9?style=for-the-badge&logo=linux&logoColor=white" alt="Platform">
</p>

---

## Table of Contents

- [Full List of Features](#full-list-of-features)
- [Easy Installation Options](#easy-installation-options)
- [Packaging Choice: AppImage vs DEB vs Flatpak](#packaging-choice-appimage-vs-deb-vs-flatpak)
- [System Architecture](#system-architecture)
- [Pure /proc Telemetry & Caching Pipeline](#pure-proc-telemetry--caching-pipeline)
- [Safe Kill & Survivor Recovery Flow](#safe-kill--survivor-recovery-flow)
- [CLI Options & Keyboard Shortcuts](#cli-options--keyboard-shortcuts)
- [Documentation Index](#documentation-index)
- [License](#license)

---

## Full List of Features

All capabilities are **free, unlimited, offline, and require zero third-party `pip` packages**:

### Themes & Interface
1. **Linked White, Dark & System Icon Buttons**: Instant 1-click HeaderBar buttons (**White**, **Dark**, **Auto**) using native GTK symbolic icons (`weather-clear-symbolic`, `weather-clear-night-symbolic`, `preferences-system-symbolic`) with zero emojis.
2. **High-Contrast White (Light) Mode (`LIGHT_CSS`)**: Clean daylight theme that explicitly overrides dark desktop themes so white mode always stays crisp and readable.
3. **Obsidian Dark Mode (`DARK_CSS`)**: Deep dark slate palette tuned for low-glare readability.
4. **Built-In App Installer**: One-click **Install** button in the HeaderBar (when not yet installed) plus `--install` / `--uninstall` CLI flags in both `kill-task.sh` and the AppImage.
5. **Persistent Settings**: Automatically saves your theme, view mode, refresh rate, inspector state, and telemetry bar visibility to `~/.config/linux-task-killer/settings.json`.

### High-Speed Telemetry & Monitoring
6. **Pure `/proc` Engine (`ProcSampler`)**: Reads `/proc/stat`, `/proc/meminfo`, `/proc/loadavg`, `/proc/uptime`, and `/proc/<pid>/{stat,statm}` directly in Python without spawning `ps` subprocesses.
7. **Static Metadata Caching**: Caches `cmdline`, `cgroup`, resolved `.desktop` names, and icons per `(pid, starttime)` for sub-10ms refreshes.
8. **Flicker-Free In-Place Updates**: Updates existing rows in `Gtk.TreeStore` without clearing or losing scroll position.
9. **Live Cairo CPU Sparkline**: Real-time 36-sample CPU area graph (`CpuSparkline`) plus CPU %, RAM progress bar, Swap usage, and 1-minute Load Average + CPU core count.
10. **Configurable Refresh Rates**: Switch between **1s**, **2s**, **3s**, **5s**, or **Paused**.

### Views, Search & Multi-Selector
11. **Apps View (Grouped)**: Groups multi-process apps (browsers, IDEs, Flatpak, Snap) via systemd cgroup v2 scopes (`app-flatpak-*`, `app-gnome-*`, `app-*`, `snap.*`) with desktop icons.
12. **All Processes View**: Displays every individual user-owned process with PID, State, CPU%, Memory, Threads, Uptime, and Command.
13. **Hierarchical Tree View (`Tree`)**: Expandable parent-child process tree with automatic branch expansion during search.
14. **Checkbox Multi-Selector**: Clickable `Select` column checkboxes, header **Select All / Deselect All** checkbox, **Select All** / **Clear** icon buttons, `Ctrl+A`, `Space`, and dynamic `Kill N Tasks...` button.
15. **Live Search & Quick-Filter Chips**: Instant search across name, PID, state, cgroup, and command (`Ctrl+F`), plus 1-click filters for **All**, **CPU >=5%**, **RAM >=100M**, and **Paused/Z**.

### Power Process Controls & Safeguards
16. **Mandatory Kill Confirmation**: Every kill always opens a modal prompt (*"Do you want to kill ...?"*) with **Cancel** focused by default.
17. **Two-Stage Signaling & Survivor Recovery**: Graceful **Kill (`SIGTERM`)** targets group `root_pids` first; after 1.3s, non-zombie survivors prompt for **Force Kill (`SIGKILL`)**.
18. **Kill Process Tree (`Kill Tree...`)**: Recursively terminates a process and all its descendant children (`collect_descendant_pids`).
19. **Pause & Resume (`SIGSTOP` / `SIGCONT`)**: Freeze heavy background tasks temporarily and resume them later (`[Paused]` badge shown automatically).
20. **Priority Control (`Renice`)**: Change process niceness via right-click context menu (**High `-5`**, **Normal `0`**, **Low `+10`**, **Idle `+19`**).
21. **Process Inspector Drawer (`Ctrl+I`)**: Collapsible panel showing PPID, PGID, State, Threads, Nice, Uptime, Cgroup Scope, Executable path, and full Command with **Copy PID**, **Copy Cmd**, and **Open Folder** buttons.
22. **Export Snapshots (CSV / JSON)**: Export visible tasks to `.csv` or `.json`.
23. **Desktop Notifications & Optional Tray (`--tray`)**: Optional `libnotify` notifications and `AyatanaAppIndicator3` tray icon.
24. **Critical Session & Ancestor Warnings**: Protects `gnome-shell`, `systemd`, `pipewire`, `dbus-daemon`, and any ancestor PID of Task Killer with explicit warnings.
25. **Automatic Zenity Checklist Fallback**: Falls back to `zenity --list --checklist` on minimal systems or via `--zenity`.

---

## Easy Installation Options

Users can install **Linux Task Killer** in four simple ways:

### 1. Native `.deb` Package (Ubuntu / Zorin OS / Debian — Recommended for System Install)

Double-click `linux-task-killer_2.1.0_all.deb` from [Releases](https://github.com/Ahmedbakr78/linux-task-killer/releases), or install via terminal:

```bash
sudo apt install ./linux-task-killer_2.1.0_all.deb
```

This installs `kill-task` into `/usr/bin/kill-task` and registers **Linux Task Killer** in your application menu.

### 2. Universal AppImage (Any Linux Distro)

Download `Linux_Task_Killer-2.1.0-x86_64.AppImage` from [Releases](https://github.com/Ahmedbakr78/linux-task-killer/releases):

```bash
chmod +x Linux_Task_Killer-2.1.0-x86_64.AppImage
./Linux_Task_Killer-2.1.0-x86_64.AppImage             # run directly
./Linux_Task_Killer-2.1.0-x86_64.AppImage --install   # install to ~/.local/bin & App Menu
```

### 3. Built-In GUI Install Button

When running uninstalled, click the **Install** button in the top HeaderBar (or open the menu and click **Install to App Menu...**). It automatically installs to `~/.local/bin/kill-task` and creates `~/.local/share/applications/io.github.ahmedbakr78.TaskKiller.desktop`.

### 4. From Source (`install.sh` or `kill-task.sh --install`)

```bash
./kill-task.sh --install    # or ./install.sh
```

To uninstall user-local installation:

```bash
./kill-task.sh --uninstall  # or ./install.sh --uninstall
```

---

## Packaging Choice: AppImage vs DEB vs Flatpak

| Package Format | Host `/proc` & `os.kill` Access | Startup & Size | Verdict |
| :--- | :--- | :--- | :--- |
| **AppImage** (`Linux_Task_Killer-2.1.0-x86_64.AppImage`) | **Full native host access** (no PID sandbox) | ~959 KB, portable across distros | **Best Universal Format** |
| **Debian `.deb`** (`linux-task-killer_2.1.0_all.deb`) | **Full native host access** | ~41 KB, native `apt` & app menu install | **Best for Zorin / Ubuntu / Debian** |
| **Flatpak / Flathub** (`packaging/flatpak/*.yml`) | Restricted by Bubblewrap PID namespace | Sandboxed | Reference manifest included |

---

## System Architecture

```mermaid
flowchart TB
    Entry["kill-task.sh / AppImage / .deb"] --> Flags["Parse --apps, --all, --tree, --theme, --install, --uninstall, --tray, --zenity"]
    Flags --> InstallAction{"--install or --uninstall?"}
    InstallAction -- "Yes" --> Installer["install_user_app / uninstall_user_app -> exit 0"]
    InstallAction -- "No" --> Display{"DISPLAY or WAYLAND_DISPLAY?"}
    Display -- "No" --> ErrExit["Exit 1 with stderr message"]
    Display -- "Yes" --> ModeCheck{"python3 + Gtk 3.0 and not --zenity?"}
    ModeCheck -- "No" --> Zenity["run_zenity_fallback (--checklist)"]
    ModeCheck -- "Yes" --> App["TaskKillerWindow (GTK 3)"]

    subgraph Core ["v2.1.0 High-Speed Core"]
        Sampler["ProcSampler (/proc/stat, /proc/meminfo, /proc/<pid>/* + cache)"]
        Theme["Theme Buttons (White / Dark / Auto CSS + settings.json)"]
        Spark["CpuSparkline (Cairo 36-point area graph)"]
        Tree["Unified Gtk.TreeStore -> TreeModelFilter -> TreeModelSort"]
        Actions["Kill / Kill Tree / Pause / Resume / Renice / CSV & JSON Export / Install"]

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
    Key -- "Yes" --> Hit["Reuse cached cmdline, cgroup, app_id, icon"]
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
| `--install` | Install to `~/.local/bin/kill-task` and desktop app menu |
| `--uninstall` | Remove user installation from `~/.local/bin` and app menu |
| `-v`, `--version` | Show version (`2.1.0`) |
| `-h`, `--help` | Show CLI help |

### Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Ctrl+F` | Focus live search bar |
| `Ctrl+T` | Cycle **White / Dark / Auto** theme |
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
