# Usage & Power Features Guide (v2.0.0)

This guide covers all controls, views, themes, and power actions in **Linux Task Killer v2.0.0**.

---

## 1. Launching Options

```bash
# Default GTK 3 interface (remembers your last settings)
./kill-task.sh

# Launch directly in White (Light) or Dark Mode
./kill-task.sh --theme=light
./kill-task.sh --theme=dark

# Launch directly in Apps, All Processes, or Tree view
./kill-task.sh --apps
./kill-task.sh --all
./kill-task.sh --tree

# Enable optional system tray icon
./kill-task.sh --tray

# Use the Zenity checklist fallback
./kill-task.sh --zenity
```

---

## 2. Switching White (Light), Dark & System Themes

Click the theme button in the HeaderBar (`☀ White` / `🌙 Dark` / `⚙ System`) or press **`Ctrl+T`**, or pick any theme from the `⋮` menu. Your theme preference is saved automatically to `~/.config/linux-task-killer/settings.json`.

---

## 3. View Modes & Quick Filters

### View Switcher
- **Apps**: Groups multi-process apps (e.g., browsers, IDEs, Flatpaks, Snaps) cleanly into one row with process counts.
- **All**: Lists every individual user-owned PID.
- **Tree**: Displays an expandable parent → child process hierarchy. Typing in the search bar automatically keeps ancestor nodes visible and expands matching branches.

### Quick-Filter Chips
Located beside the search entry:
- **All**: Show every task matching the search box.
- **CPU >=5%**: Show active CPU-intensive tasks.
- **RAM >=100M**: Show memory-heavy tasks (`>= 100 MB`).
- **Paused/Z**: Show stopped/paused (`T`) and zombie (`Z`) tasks.

---

## 4. Multi-Selector, Pause/Resume, Renice & Kill Tree

- **Checkbox Multi-Selector**: Click checkboxes in the first column, toggle all visible items via the header checkbox or **`Ctrl+A`**, press **`Space`** to toggle highlighted rows, or click **Clear**.
- **Kill Task(s)...**: Opens the mandatory confirmation prompt (*Cancel* focused by default) with **Kill (`SIGTERM`)** and **Force Kill (`SIGKILL`)**, plus a 1.3s survivor Force Kill check.
- **Kill Tree...**: Recursively collects all descendant child PIDs of selected task(s) and asks confirmation before terminating the entire subtree.
- **Pause / Resume**: Sends `SIGSTOP` to freeze heavy jobs temporarily and `SIGCONT` to resume them (paused rows display `[Paused]`).
- **Right-Click Context Menu**: Access **Kill Selected**, **Kill Process Tree**, **Pause/Resume**, **Set Priority (Renice)** (`-5`, `0`, `+10`, `+19`), **Inspect Details**, **Copy PID**, **Copy Command**, and **Open Executable Folder**.

---

## 5. Process Inspector, Telemetry & Snapshot Export

- **Telemetry Strip**: Live 36-point Cairo CPU sparkline, RAM usage bar, Swap readout, and 1m Load Average. Change speed via the HeaderBar selector (`1s`, `2s`, `3s`, `5s`, `Paused`).
- **Inspector Drawer (`Ctrl+I` or `Inspector` button)**: Displays PPID, PGID, State, Threads, Nice, Uptime, Cgroup Scope, Executable path, and full Command line.
- **Export (`⋮` Menu)**: Export all currently visible tasks to **CSV** or **JSON**.
- **Features Showcase (`✨ Features`)**: View all features and keyboard shortcuts right inside the app.
