<p align="center">
  <img src="docs/assets/banner.svg" alt="Linux Task Killer Banner" width="100%">
</p>

<h1 align="center">Linux Task Killer</h1>

<p align="center">
  <strong>A fast, zero-dependency single-file <code>.sh</code> GUI task manager &amp; process killer for Linux desktops — featuring app-level grouping, checkbox multi-selection, live search, critical-process warnings, and mandatory kill confirmation.</strong>
</p>

<p align="center">
  <a href="https://ahmedbakr78.github.io/linux-task-killer/"><img src="https://img.shields.io/badge/Website-GitHub%20Pages-2563eb?style=for-the-badge&logo=githubpages&logoColor=white" alt="Website"></a>
  <a href="https://github.com/Ahmedbakr78/linux-task-killer/releases"><img src="https://img.shields.io/github/v/release/Ahmedbakr78/linux-task-killer?style=for-the-badge&color=16a34a" alt="Latest Release"></a>
  <a href="https://github.com/Ahmedbakr78/linux-task-killer/actions/workflows/ci.yml"><img src="https://github.com/Ahmedbakr78/linux-task-killer/actions/workflows/ci.yml/badge.svg" alt="CI Status"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-f59e0b?style=for-the-badge" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/Platform-Linux%20(Wayland%20%26%20X11)-6366f1?style=for-the-badge&logo=linux&logoColor=white" alt="Platform">
  <img src="https://img.shields.io/badge/UI-GTK%203%20%2B%20Zenity%20Fallback-0ea5e9?style=for-the-badge" alt="GTK3 and Zenity">
</p>

---

## Table of Contents

- [Overview](#overview)
- [Why Linux Task Killer?](#why-linux-task-killer)
- [Key Features](#key-features)
- [System Architecture](#system-architecture)
- [App Grouping & Classification Pipeline](#app-grouping--classification-pipeline)
- [Safe Kill & Confirmation Sequence](#safe-kill--confirmation-sequence)
- [Multi-Selector State Machine](#multi-selector-state-machine)
- [GTK 3 Data & Filter Pipeline](#gtk-3-data--filter-pipeline)
- [Quick Start & Installation](#quick-start--installation)
- [CLI Options](#cli-options)
- [Keyboard Shortcuts & Multi-Selector Guide](#keyboard-shortcuts--multi-selector-guide)
- [Safety Model & Protected Processes](#safety-model--protected-processes)
- [Comparison with Other Tools](#comparison-with-other-tools)
- [Documentation Index](#documentation-index)
- [Troubleshooting & FAQ](#troubleshooting--faq)
- [Contributing & License](#contributing--license)

---

## Overview

**Linux Task Killer** (`kill-task.sh`) is a self-contained executable Bash script that launches a native desktop GUI to inspect and terminate running user applications and background processes on Linux (tested on **Zorin OS 18.1 / Ubuntu 24.04 GNOME Wayland**).

Unlike raw CLI tools (`kill`, `pkill`, `htop`) or legacy X11 click-to-kill tools (`xkill`), **Linux Task Killer**:

1. **Works natively on both Wayland and X11** (using GTK 3 or Zenity 4).
2. **Groups multi-process desktop apps cleanly** (browsers, Electron/IDE apps, Flatpak apps, Snap apps) using Linux **systemd cgroup v2 scopes** and `.desktop` metadata (`Gio.DesktopAppInfo`) — while giving you instant one-click access to **All Processes**.
3. **Provides a first-class checkbox multi-selector** so you can check multiple tasks, filter by keyword and check all matches, and terminate them together.
4. **Always asks before killing** — showing a detailed modal confirmation dialog (*"Do you want to kill ...?"*) with **Cancel** focused by default, **Graceful Stop (`SIGTERM`)**, **Force Kill (`SIGKILL`)**, and automatic **1.3-second survivor detection**.

> Live project website: **[https://ahmedbakr78.github.io/linux-task-killer/](https://ahmedbakr78.github.io/linux-task-killer/)**

---

## Why Linux Task Killer?

Modern Linux desktop applications routinely spawn dozens of helper subprocesses (Zygote workers, GPU processes, renderers, Flatpak `bwrap` sandboxes, language servers). Killing a single renderer PID from a flat process list often leaves the frozen app running or triggers an immediate respawn.

At the same time, standard desktop environments on **Wayland** restrict tools like `xkill` to XWayland legacy windows, leaving native GNOME/GTK/Wayland applications untouched.

**Linux Task Killer** solves both problems inside a single portable `.sh` file with **zero third-party `pip` dependencies**:

- On modern desktops (`python3` + `python3-gi` / GTK 3), it launches a rich, searchable, sortable GTK 3 application with theme icons, multi-row checkboxes, and live auto-refresh.
- On minimal or lightweight systems where `python3-gi` is absent (or when `--zenity` is passed), it seamlessly falls back to a `zenity --list --checklist` workflow that preserves multi-selection and confirmation dialogs.

---

## Key Features

| Category | Capability | Details |
| :--- | :--- | :--- |
| **Dual View Modes** | **Apps** (Grouped) & **All Processes** | Default **Apps** view groups multi-process apps by systemd cgroup scope or executable; **All Processes** exposes every individual user PID. |
| **Multi-Selector** | **Checkboxes + Bulk Controls** | Clickable `Select` checkbox column, header **Select All / Deselect All** toggle, bottom **Select All** / **Clear** buttons, `Space` & `Ctrl+A` shortcuts, and dynamic `Kill N Tasks...` button label. |
| **Mandatory Confirmation** | **Never Kills Silently** | Every kill action opens a modal confirmation prompt showing task names, PIDs, child process count, Memory, and CPU %, with **Cancel** focused by default. |
| **Two-Stage Signaling** | **SIGTERM First, Optional SIGKILL** | Graceful `SIGTERM` targets group root PIDs first; after 1.3s, any surviving non-zombie PIDs trigger an optional **Force Kill (`SIGKILL`)** prompt. |
| **Safety Guardrails** | **Session & Ancestor Warnings** | Automatically detects critical desktop infrastructure (`gnome-shell`, `pipewire`, `dbus-daemon`, `systemd`, etc.) and any ancestor PID of Task Killer itself, warning you before termination. |
| **Live Search & Sort** | **Instant Filtering** | Instant filtering (`changed` signal) across task name, PID, and full command line (`Ctrl+F`); sortable columns for Task, PID, CPU %, Memory, and Command. |
| **Auto-Refresh** | **State-Preserving Polling** | Refreshes every 3 seconds while preserving checked boxes, highlighted selection, and scroll offset (automatically paused while confirmation dialogs are open). |
| **Zero External Deps** | **Single `.sh` File + Fallback** | Uses standard Linux `/proc`, `ps`, `python3` + system `Gtk 3.0`, with automatic fallback to `zenity`. |

---

## System Architecture

```mermaid
flowchart TB
    Start["User launches kill-task.sh"] --> Args["Parse CLI flags (--all, --zenity, --help)"]
    Args --> DisplayCheck{"DISPLAY or WAYLAND_DISPLAY set?"}
    DisplayCheck -- "No" --> NoDisplay["Print error to stderr and exit 1"]
    DisplayCheck -- "Yes" --> BackendCheck{"--zenity == 0 and python3 + Gtk 3.0 available?"}

    BackendCheck -- "Yes (Primary GUI)" --> PyGTK["Launch Embedded Python GTK 3 App"]
    BackendCheck -- "No (Fallback)" --> ZenityCheck{"zenity installed?"}
    ZenityCheck -- "No" --> NoGUI["Print missing GUI error and exit 1"]
    ZenityCheck -- "Yes" --> ZenityUI["Run run_zenity_fallback checklist loop"]

    subgraph GTK3 ["TaskKillerWindow (GTK 3)"]
        DesktopIdx["DesktopIndex (Gio.DesktopAppInfo + Gtk.IconTheme)"]
        Collector["collect_processes (numeric ps + /proc)"]
        Grouper["build_task_rows (Apps grouped vs All Processes)"]
        Model["ListStore -> TreeModelFilter -> TreeModelSort"]
        Tree["Gtk.TreeView (Checkboxes, Icons, Tooltips, Multi-Select)"]
        Confirm["Confirmation Dialog (Cancel default / SIGTERM / SIGKILL)"]
        Dispatcher["Signal Dispatcher + 1.3s Survivor Check"]

        DesktopIdx --> Collector
        Collector --> Grouper
        Grouper --> Model
        Model --> Tree
        Tree --> Confirm
        Confirm --> Dispatcher
        Dispatcher -->|"300ms Refresh"| Collector
    end

    PyGTK --> GTK3
```

---

## App Grouping & Classification Pipeline

In **Apps** mode, `linux-task-killer` combines numeric `ps` metrics with direct `/proc/<pid>` inspection and systemd cgroup v2 paths so multi-process applications collapse into clean, recognizable rows with native desktop icons.

```mermaid
flowchart LR
    PS["ps -u UID -o pid=,ppid=,pcpu=,rss="] --> ProcRead["Read /proc/pid/{comm,cmdline,cgroup}"]
    ProcRead --> ScriptName{"Generic runner? (python3, bash, node, gjs...)"}
    ScriptName -- "Yes" --> ArgName["Extract script basename (e.g. app.py)"]
    ScriptName -- "No" --> BinName["Use executable basename"]

    ProcRead --> CgroupParse["parse_cgroup_app(cgroup)"]
    CgroupParse --> Scopes["Match .scope patterns: app-flatpak-*, app-gnome-*, app-*, snap.*"]
    Scopes --> Unescape["systemd_unescape (decode hex escapes like \\x2d)"]

    ArgName --> Resolve["DesktopIndex.resolve(app_id, proc_name)"]
    BinName --> Resolve
    Unescape --> Resolve

    Resolve --> Classify["Classify is_critical / is_ancestor / is_infra"]
    Classify --> Mode{"View Mode?"}
    Mode -- "Apps (Grouped)" --> FilterInfra["Exclude low-level session infra"]
    FilterInfra --> Group["Group by app:<id> or proc:<name>; find root_pids & lead RSS PID"]
    Mode -- "All Processes" --> FlatRows["Emit 1 TaskRow per PID (including system/infra)"]
```

---

## Safe Kill & Confirmation Sequence

Every termination action goes through a strict verification flow designed to avoid accidental data loss or desktop session crashes.

```mermaid
sequenceDiagram
    actor User
    participant UI as "TaskKillerWindow"
    participant Dialog as "Confirmation Dialog"
    participant OS as "Linux Kernel (/proc & os.kill)"

    User->>UI: Check task boxes (or highlight row) and click "Kill"
    UI->>UI: Pause 3s auto-refresh (dialog_open = True)
    UI->>UI: Inspect is_ancestor & is_critical flags
    UI->>Dialog: Show "Do you want to kill ...?" (Cancel focused by default)

    alt User clicks Cancel / closes dialog
        Dialog-->>User: No signal sent
        UI->>UI: Resume auto-refresh
    else User clicks "Kill (SIGTERM)"
        UI->>OS: os.kill(pid, SIGTERM) on root_pids
        UI->>UI: Refresh list after 300ms
        UI->>OS: Check _is_pid_alive(pid) after 1300ms (ignore state 'Z')
        alt Any process still alive
            UI->>Dialog: Prompt "Still running — Force Kill (SIGKILL)?"
            opt User confirms Force Kill
                UI->>OS: os.kill(pid, SIGKILL) on surviving PIDs
                UI->>UI: Refresh list after 250ms
            end
        else All processes exited
            UI->>UI: Prune exited keys from checked_keys
        end
    else User clicks "Force Kill (SIGKILL)"
        UI->>OS: os.kill(pid, SIGKILL) on all target PIDs
        UI->>UI: Refresh list after 300ms
    end
```

---

## Multi-Selector State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle: "App launches (checked_keys empty)"
    Idle --> Highlighted: "Single/Shift/Ctrl click on row"
    Idle --> MultiChecked: "Click row checkbox / Space / Select All / Ctrl+A"
    Highlighted --> MultiChecked: "Click checkbox or press Space"
    MultiChecked --> MultiChecked: "Check or uncheck more rows (preserved on refresh)"
    MultiChecked --> Filtered: "Type in search bar (live changed filter)"
    Filtered --> MultiChecked: "Select All checks only visible matches"
    MultiChecked --> Idle: "Click Clear or uncheck last box"
    Highlighted --> ConfirmPrompt: "Click Kill Task / double-click / Delete"
    MultiChecked --> ConfirmPrompt: "Click Kill N Tasks / Delete"
    ConfirmPrompt --> MultiChecked: "Cancel (checks preserved)"
    ConfirmPrompt --> ExecutingKill: "Confirm SIGTERM or SIGKILL"
    ExecutingKill --> SurvivorCheck: "SIGTERM sent (wait 1.3s)"
    ExecutingKill --> Idle: "SIGKILL sent & exited rows pruned"
    SurvivorCheck --> ConfirmForceKill: "Non-zombie PIDs still alive"
    SurvivorCheck --> Idle: "All targets exited"
    ConfirmForceKill --> Idle: "Keep Running or Force Kill complete"
```

---

## GTK 3 Data & Filter Pipeline

```mermaid
flowchart LR
    Store["Gtk.ListStore (11 typed columns: checked, key, pixbuf, markup, sort_name, pid, cpu_str, cpu_val, mem_str, mem_val, cmd)"]
    Filter["Gtk.TreeModelFilter (_filter_visible_func evaluates search query on name, PID, cmd)"]
    Sort["Gtk.TreeModelSort (numeric sort on PID, CPU %, Memory KB; lexical on Name, Command)"]
    View["Gtk.TreeView (CellRendererToggle + CellRendererPixbuf + CellRendererText + Tooltip)"]

    Store --> Filter --> Sort --> View
```

---

## Quick Start & Installation

### Option 1: Run Directly (No Installation Needed)

```bash
git clone https://github.com/Ahmedbakr78/linux-task-killer.git
cd linux-task-killer
chmod +x kill-task.sh
./kill-task.sh
```

### Option 2: Install to User Application Menu (`~/.local/bin` + Desktop Entry)

```bash
./install.sh
```

This installs:
- Executable script at `~/.local/bin/kill-task`
- Desktop menu launcher at `~/.local/share/applications/task-killer.desktop` (appears in Zorin OS / GNOME menu as **Task Killer**)

To uninstall cleanly:

```bash
./install.sh --uninstall
```

### System Requirements

| Component | Primary GUI Mode | Zenity Fallback Mode |
| :--- | :--- | :--- |
| **OS / Display** | Linux with X11 (`DISPLAY`) or Wayland (`WAYLAND_DISPLAY`) | Linux with X11 or Wayland |
| **Shell & Tools** | `bash`, `ps` (`procps`), `/proc` filesystem | `bash`, `ps`, `awk`, `kill` |
| **GUI Toolkit** | `python3` + PyGObject (`python3-gi`, `gir1.2-gtk-3.0`) | `zenity` (tested with Zenity `4.0.1`) |

> On Ubuntu / Debian / Zorin OS, `python3-gi` and `zenity` are typically pre-installed. If needed:
> `sudo apt install python3-gi gir1.2-gtk-3.0 zenity`

---

## CLI Options

| Flag | Description |
| :--- | :--- |
| *(none)* | Launches the GTK 3 GUI in **Apps** (grouped) mode, or falls back to Zenity if GTK 3 bindings are unavailable. |
| `--all` | Starts directly in **All Processes** mode showing every individual user process. |
| `--zenity` | Forces the lightweight `zenity --list --checklist` dialog interface even when GTK 3 is installed. |
| `-h`, `--help` | Displays CLI usage information and exits. |

---

## Keyboard Shortcuts & Multi-Selector Guide

### Multi-Selector Controls

1. **Checkboxes (`Select` column)**: Click any checkbox to add/remove a task from the kill queue. Checked tasks remain checked across 3-second auto-refreshes until they exit.
2. **Header Checkbox**: Click the checkbox in the `Select` column header to check or uncheck all **currently visible** rows.
3. **Filtered Bulk Select**: Type a query (for example `python` or `ssh`) in the search bar, then click **Select All** (or press `Ctrl+A`) — only the matching visible tasks are checked.
4. **Clear Button**: Unchecks all selected tasks across all filters with one click.
5. **Fallback Single/Highlight Mode**: If no checkboxes are checked, clicking a row (or holding `Ctrl`/`Shift` to highlight rows) lets you kill directly without checking boxes first.

### Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Ctrl+F` | Focus the search bar |
| `Ctrl+A` | Check all currently visible tasks (when search box is not focused) |
| `Space` | Toggle checkboxes on currently highlighted row(s) |
| `Delete` | Open kill confirmation dialog for checked (or highlighted) tasks |
| `Enter` / Double-click | Open kill confirmation for a single row (or toggle checkbox when multi-selecting) |
| `F5` or `Ctrl+R` | Refresh task list immediately |
| `Esc` | Clear the active search query |

---

## Safety Model & Protected Processes

**Linux Task Killer** implements multiple layers of protection to prevent accidental data loss or desktop crashes:

- **User-UID Scoping**: Queries `ps -u <uid>` and only displays processes owned by your user account — never runs with `sudo` or touches root system services.
- **Cancel by Default**: Every confirmation dialog places initial focus on **Cancel** (or **Keep Running**) so an accidental `Enter` keystroke never kills an application.
- **Ancestor Process Detection**: Walks `/proc` `ppid` links upward from `TaskKillerWindow`'s PID (`self_pid`) to PID `1`. Any matching ancestor (such as your terminal emulator or IDE hosting the launch terminal) triggers an explicit warning.
- **Critical Session Safeguards**: Core components (`gnome-shell`, `systemd`, `dbus-daemon`, `pipewire`, `wireplumber`, `xwayland`, `gdm-wayland-session`, `gnome-keyring-daemon`, etc.) are hidden from the default **Apps** list and badged `[system]` in **All Processes** with a session-disruption warning if targeted.
- **Clean Group Shutdown**: Graceful `SIGTERM` targets `root_pids` (members of a group whose parent PID is outside the group) so apps like browsers/IDEs can shut down child workers cleanly without crash-recovery dialogs, while **Force Kill (`SIGKILL`)** signals all PIDs in the group.
- **Zombie Awareness**: The 1.3-second survivor check inspects `/proc/<pid>/stat` and ignores processes in state `Z` (zombie) so already-exited child processes never trigger false "still running" prompts.

See [docs/SAFETY.md](docs/SAFETY.md) for the full list of classified process names and security details.

---

## Comparison with Other Tools

| Feature | Linux Task Killer | GNOME System Monitor | `xkill` | `htop` / `pkill` |
| :--- | :---: | :---: | :---: | :---: |
| Works on native Wayland windows | Yes | Yes | XWayland only | Yes (CLI) |
| Groups multi-process apps by cgroup | Yes | Partial | Window-level | No |
| Checkbox multi-selector + Search-Select | Yes | No (`Ctrl/Shift` only) | Single window | Tagging in `htop` |
| Always asks confirmation before kill | Yes | Configurable | **No** (instant kill) | `htop` asks; `pkill` no |
| Post-`SIGTERM` survivor Force Kill prompt | Yes | No | N/A | Manual |
| Critical session & ancestor warning | Yes | No | No | No |
| Zero install / single `.sh` file | Yes | System package | X11 package | CLI package |

---

## Documentation Index

- **[Architecture Deep Dive](docs/ARCHITECTURE.md)** — Internal design, class diagrams, cgroup v2 scope parsing, and GTK `TreeModelFilter` mechanics.
- **[Usage & Multi-Selector Guide](docs/USAGE.md)** — Walkthrough of views, filters, checkboxes, keyboard workflows, and Zenity fallback mode.
- **[Safety & Security Model](docs/SAFETY.md)** — Detailed reference of process classification lists, signal behavior, and markup escaping.
- **[Changelog](CHANGELOG.md)** — Version history and release notes.
- **[Contributing Guide](CONTRIBUTING.md)** — Local test setup and contribution rules.
- **[Security Policy](SECURITY.md)** — Least-privilege execution guarantees.
- **[Live Website](https://ahmedbakr78.github.io/linux-task-killer/)** — Hosted GitHub Pages landing page and interactive reference.

---

## Troubleshooting & FAQ

**1. What happens if I run `./kill-task.sh` in a headless SSH session?**
The script checks `DISPLAY` and `WAYLAND_DISPLAY` on startup and exits cleanly with status `1` and an informative error message if no graphical display is available.

**2. Why does a killed app sometimes reopen a "Force Kill" dialog 1.3 seconds later?**
If you clicked **Kill (`SIGTERM`)**, the app received a polite shutdown request. When an application is frozen and ignores `SIGTERM`, `linux-task-killer` detects the surviving non-zombie PIDs after 1.3 seconds and offers a one-click **Force Kill (`SIGKILL`)**.

**3. Why do I see `Zenity` instead of the GTK 3 window?**
If `python3` or PyGObject (`gi` with `Gtk 3.0`) is missing—or if you passed `--zenity`—the script automatically launches the `zenity --list --checklist` interface. Install `python3-gi` and `gir1.2-gtk-3.0` to use the full GTK 3 GUI.

**4. Can I kill system or root processes?**
No. By design, `linux-task-killer` only inspects and signals processes owned by your current user (`os.getuid()` / `id -u`) and never escalates privileges.

---

## Contributing & License

Contributions, bug reports, and pull requests are welcome! Read [CONTRIBUTING.md](CONTRIBUTING.md) to get started.

Licensed under the **MIT License** — see [LICENSE](LICENSE) for full terms.
