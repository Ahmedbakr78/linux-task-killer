# Changelog

All notable changes to **Linux Task Killer** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-11-28

### Added
- **Single-file `.sh` GUI Launcher (`kill-task.sh`)**:
  - Automatic detection of `python3` + GTK 3 (`PyGObject`) with automatic fallback to `zenity --list --checklist`.
  - CLI flags: `--all`, `--zenity`, and `-h`/`--help`.
- **Apps & All Processes Modes**:
  - Grouped **Apps** view powered by systemd cgroup v2 scopes (`app-flatpak-*`, `app-gnome-*`, `app-*`, `snap.*`) and `Gio.DesktopAppInfo` icons/names.
  - Detailed **All Processes** view listing every individual user process.
- **Checkbox Multi-Selector**:
  - First-column clickable checkboxes (`Gtk.CellRendererToggle`) in GTK 3 and `--checklist` in Zenity mode.
  - Header **Select All / Deselect All** checkbox, bottom bar **Select All** / **Clear** buttons, and dynamic `Kill N Tasks...` button label.
  - Keyboard shortcuts: `Ctrl+F` (search), `Ctrl+A` (select visible), `Space` (toggle highlighted), `Delete` (kill prompt), `F5`/`Ctrl+R` (refresh), `Esc` (clear search).
- **Safe Confirmation & Recovery**:
  - Mandatory modal confirmation dialog before sending any signal, with **Cancel** focused by default.
  - Choice between graceful **Kill (`SIGTERM`)** and immediate **Force Kill (`SIGKILL`)**.
  - Extra warnings for core desktop/session infrastructure and script ancestor processes.
  - Automatic 1.3-second survivor check after `SIGTERM` (excluding Zombie `Z` states) with an optional **Force Kill (`SIGKILL`)** follow-up prompt.
- **Installer, Tests, CI & Website**:
  - `install.sh` for user-local installation (`~/.local/bin/kill-task`) and `.desktop` menu integration.
  - Automated unit and headless GTK test suite (`tests/test_kill_task.py`) and GitHub Actions workflow.
  - Full documentation suite (`docs/ARCHITECTURE.md`, `docs/USAGE.md`, `docs/SAFETY.md`) and GitHub Pages site (`docs/index.html`).
