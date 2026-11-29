# Usage & Power Features Guide (v2.1.0)

This guide covers all controls, installation paths, themes, views, and power actions in **Linux Task Killer v2.1.0**.

---

## 1. Installing & Launching

```bash
# Install to ~/.local/bin/kill-task and desktop application menu
./kill-task.sh --install

# Or install the AppImage to your menu
./Linux_Task_Killer-2.1.0-x86_64.AppImage --install

# Or install via native DEB package (Ubuntu / Zorin OS / Debian)
sudo apt install ./linux-task-killer_2.1.0_all.deb

# Launch directly in White (Light) or Dark Mode
./kill-task.sh --theme=light
./kill-task.sh --theme=dark

# Launch directly in Apps, All Processes, or Tree view
./kill-task.sh --apps
./kill-task.sh --all
./kill-task.sh --tree

# Enable optional system tray icon or force Zenity checklist fallback
./kill-task.sh --tray
./kill-task.sh --zenity
```

You can also click the **Install** button directly in the HeaderBar (when not yet installed) or use **Install to App Menu...** / **Uninstall from App Menu...** inside the menu popover.

---

## 2. Switching White, Dark & System Themes

Use the linked **[White | Dark | Auto]** icon buttons in the HeaderBar, press **`Ctrl+T`**, or pick any theme from the menu popover. Your choice persists automatically in `~/.config/linux-task-killer/settings.json`.

---

## 3. View Modes & Quick Filters

### View Switcher
- **Apps**: Groups multi-process apps (browsers, IDEs, Flatpaks, Snaps) cleanly into one row with process counts.
- **All**: Lists every individual user-owned PID.
- **Tree**: Displays an expandable parent-child process hierarchy. Typing in the search bar keeps ancestor nodes visible and expands matching branches.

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
- **Export (Menu Popover)**: Export all currently visible tasks to **CSV** or **JSON**.
