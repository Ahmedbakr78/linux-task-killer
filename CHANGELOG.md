# Changelog

All notable changes to **Linux Task Killer** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.1.2] - 2026-11-29

### Fixed
- **Startup Crash (`ModelButton.set_text`)**: Fixed `AttributeError` in `_refresh_install_ui()` when showing the window (`set_property("text", ...)` instead of `.set_text(...)`) that prevented the `.deb`, `.AppImage`, and `.sh` GUI from opening.
- **System vs User Install Detection**: Added separate `is_system_installed()` and `is_user_installed()` checks so `.deb` installations disable the user uninstall item instead of treating system installs as removable from `~/.local`.
- **DEB Post-Install & Post-Remove Hooks**: Added `DEBIAN/postinst` and `DEBIAN/postrm` scripts in `packaging/build-deb.sh` to refresh desktop and icon caches automatically.

## [2.1.1] - 2026-11-29

### Changed
- **Official Rounded Application Logo**: Generated centered anti-aliased `512x512` (and multi-size `hicolor`) rounded PNG icon from your logo and wired it into the GTK window, desktop launcher, AppImage `.DirIcon`, `.deb` package, README, and GitHub Pages site.

## [2.1.0] - 2026-11-29

### Changed & Added
- **Clean Icon Buttons (Zero Emojis)**: Replaced all emoji text labels with standard GTK 3 symbolic icon buttons (`weather-clear-symbolic`, `weather-clear-night-symbolic`, `preferences-system-symbolic`, `process-stop-symbolic`, `edit-delete-symbolic`, `media-playback-pause-symbolic`, `media-playback-start-symbolic`, `edit-select-all-symbolic`, `edit-clear-symbolic`, `edit-copy-symbolic`, `folder-open-symbolic`, `system-software-install-symbolic`).
- **Linked Theme Button Switcher**: Added dedicated `[White | Dark | Auto]` linked buttons directly in the HeaderBar for 1-click theme switching.
- **Built-in User Installer (`--install` / `--uninstall` & GUI Install Button)**: Added self-installation directly into `kill-task.sh` and the AppImage (plus a HeaderBar **Install** button when not yet installed) to install to `~/.local/bin/kill-task` and create the desktop menu entry (`io.github.ahmedbakr78.TaskKiller.desktop`).
- **Streamlined HeaderBar**: Removed the Features button from the HeaderBar and tools menu.

## [2.0.0] - 2026-11-29

### Added
- **White (Light) Mode, Obsidian Dark Mode & System Theme**: High-contrast GTK 3 CSS stylesheets (`LIGHT_CSS`, `DARK_CSS`), `--theme=light|white|dark|system`, and persistent config (`~/.config/linux-task-killer/settings.json`).
- **High-Speed Pure `/proc` Telemetry Engine (`ProcSampler`)**: Direct `/proc` scanning with `(pid, starttime)` metadata caching and flicker-free in-place `Gtk.TreeStore` updates.
- **Live Telemetry Strip & Cairo CPU Sparkline (`CpuSparkline`)**: Real-time CPU graph, RAM & Swap progress/readouts, 1m load average, and configurable refresh intervals (`1s`, `2s`, `3s`, `5s`, `Paused`).
- **Hierarchical Process Tree Mode (`--tree`) & Quick Filters**: Expandable parent-child hierarchy and 1-click filters (**All**, **CPU >=5%**, **RAM >=100M**, **Paused/Z**).
- **Power Process Controls**: **Pause (`SIGSTOP`) / Resume (`SIGCONT`)**, **Kill Process Tree**, **Set Priority (`renice`)**, **Process Inspector**, **CSV / JSON Export**, desktop notifications, optional `--tray` mode, and AppImage/DEB/Flatpak packaging.

## [1.0.0] - 2026-11-28

### Added
- Initial release with GTK 3 GUI, Zenity checklist fallback, cgroup v2 app grouping, checkbox multi-selector, confirmation prompts, and survivor recovery.
