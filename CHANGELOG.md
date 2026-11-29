# Changelog

All notable changes to **Linux Task Killer** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-11-29

### Added
- **White (Light) Mode, Obsidian Dark Mode & System Theme**:
  - Dedicated HeaderBar switcher (`☀ White` / `🌙 Dark` / `⚙ System`) and `Ctrl+T` shortcut with explicit high-contrast GTK 3 CSS stylesheets (`LIGHT_CSS`, `DARK_CSS`) that work cleanly regardless of the desktop's global GTK theme.
  - CLI `--theme=light|white|dark|system` flag and persistent user config (`~/.config/linux-task-killer/settings.json`).
- **High-Speed Pure `/proc` Telemetry Engine (`ProcSampler`)**:
  - Reads `/proc/stat`, `/proc/meminfo`, `/proc/loadavg`, `/proc/uptime`, and `/proc/<pid>/{stat,statm}` directly in Python (~6ms for ~150 user processes) with `(pid, starttime)` caching of static metadata.
  - Real-time delta CPU %, memory %, thread count, process state (`Running`, `Sleeping`, `Idle`, `Disk I/O`, `Paused`, `Zombie`), and uptime formatting.
  - Flicker-free in-place `Gtk.TreeStore` row updates (`_sync_flat_store` / `_sync_tree_store`).
- **Live Telemetry Strip & Cairo CPU Sparkline (`CpuSparkline`)**:
  - Live CPU usage area sparkline, RAM & Swap progress/readouts, and 1m load average + CPU core count.
  - Configurable refresh intervals (`1s`, `2s`, `3s`, `5s`, `Paused`).
- **Hierarchical Process Tree Mode (`--tree`) & Quick Filters**:
  - Expandable parent-child hierarchy alongside **Apps** and **All** modes.
  - One-click quick filters: **All**, **CPU >=5%**, **RAM >=100M**, **Paused/Z**.
- **Power Process Controls & Context Menu**:
  - **Pause (`SIGSTOP`) / Resume (`SIGCONT`)**, **Kill Process Tree** (`collect_descendant_pids`), **Set Priority (`renice`)** submenu (`-5`, `0`, `+10`, `+19`), **Copy PID**, **Copy Command**, and **Open Executable Folder** (`xdg-open`).
  - Toggleable **Process Inspector** drawer (`Ctrl+I`) showing PPID, PGID, state, threads, nice, uptime, scope, executable, and command.
  - **Export Snapshot** to CSV or JSON.
  - **In-App `✨ Features` Dialog** listing all capabilities and keyboard shortcuts.
  - Desktop notifications (`Notify 0.7`) and optional system tray mode (`--tray` via `AyatanaAppIndicator3`).
- **Universal AppImage, DEB & Flatpak Packaging**:
  - `packaging/build-appimage.sh` producing `Linux_Task_Killer-2.0.0-x86_64.AppImage`.
  - `packaging/build-deb.sh` producing `linux-task-killer_2.0.0_all.deb`.
  - AppStream metainfo (`io.github.ahmedbakr78.TaskKiller.metainfo.xml`), desktop entry, SVG icon, and reference Flatpak manifest (`packaging/flatpak/io.github.ahmedbakr78.TaskKiller.yml`).

## [1.0.0] - 2026-11-28

### Added
- Initial release with GTK 3 GUI, Zenity checklist fallback, cgroup v2 app grouping, checkbox multi-selector, confirmation prompts, and survivor recovery.
