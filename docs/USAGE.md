# Usage & Power Features Guide (v2.1.2)

This guide covers installation, themes, views, checkbox multi-selection, and process management workflows in **Linux Task Killer v2.1.2**.

---

## 1. Installing & Launching

```bash
# Install to ~/.local/bin/kill-task and desktop application menu
./kill-task.sh --install

# Or install the AppImage to your menu
./Linux_Task_Killer-2.1.2-x86_64.AppImage --install

# Or install via native DEB package (Ubuntu / Zorin OS / Debian)
sudo apt install ./linux-task-killer_2.1.2_all.deb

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

Use the linked **[White | Dark | Auto]** icon buttons in the HeaderBar, press **`Ctrl+T`**, or pick any theme from the menu popover. Your preference persists automatically in `~/.config/linux-task-killer/settings.json`.

---

## 3. View Modes & Quick Filters

### View Switcher
- **Apps**: Groups multi-process apps (browsers, IDEs, Flatpaks, Snaps) cleanly into one row with process counts and combined memory/CPU.
- **All**: Lists every individual user-owned PID.
- **Tree**: Displays an expandable parent-child process hierarchy. Typing in the search bar keeps ancestor nodes visible and expands matching branches.

### Quick-Filter Chips
Located beside the search entry:
- **All**: Show every task matching the search box.
- **CPU >=5%**: Show active CPU-intensive tasks.
- **RAM >=100M**: Show memory-heavy tasks (`>= 100 MB`).
- **Paused/Z**: Show stopped/paused (`T`) and zombie (`Z`) tasks.

---

## 4. Multi-Selector Workflows

```mermaid
flowchart LR
    Start["Open Task Killer"] --> Filter["Optional: Type search or click CPU>=5% / RAM>=100M"]
    Filter --> Select["Check boxes, click Header Checkbox, press Space, or Ctrl+A"]
    Select --> Action{"Choose Action"}
    Action -- "Kill / Delete" --> Confirm["Confirm SIGTERM or SIGKILL (Cancel default)"]
    Action -- "Kill Tree" --> ConfirmTree["Confirm recursive subtree kill"]
    Action -- "Pause / Resume" --> Pause["Toggle SIGSTOP / SIGCONT immediately"]
    Action -- "Right-click -> Renice" --> Renice["Apply -5 / 0 / +10 / +19 priority"]
```

- **Checkbox Multi-Selector**: Click checkboxes in the first column, toggle all visible items via the header checkbox or **`Ctrl+A`**, press **`Space`** to toggle highlighted rows, or click **Clear**.
- **Search-Then-Select**: Filter down to matching tasks (for example `python`), click **Select All** (only matching visible items are checked), then clear search — your selections remain checked.
- **Quick Single-Row Kill**: If no checkboxes are checked, double-clicking a row (or pressing `Delete`) prompts to kill that row immediately. When checkboxes are already checked, double-clicking safely toggles the clicked row's checkbox instead.

---

## 5. Power Controls: Pause, Renice, Kill Tree, Inspector & Export

- **Pause / Resume**: Sends `SIGSTOP` to freeze heavy jobs temporarily without losing state and `SIGCONT` to resume them (`[Paused]` badge displayed).
- **Kill Tree...**: Recursively collects all descendant child PIDs (`collect_descendant_pids`) and confirms before terminating the entire process subtree.
- **Right-Click Context Menu**: Access **Kill Selected**, **Kill Process Tree**, **Pause/Resume**, **Set Priority (Renice)** (`High -5`, `Normal 0`, `Low +10`, `Idle +19`), **Inspect Details**, **Copy PID**, **Copy Command**, and **Open Executable Folder**.
- **Telemetry Strip**: Live 36-point Cairo CPU sparkline, RAM progress bar, Swap readout, and 1m Load Average. Change refresh speed via the HeaderBar selector (`1s`, `2s`, `3s`, `5s`, `Paused`).
- **Inspector Drawer (`Ctrl+I` or `Inspector` button)**: Displays PPID, PGID, State, Threads, Nice, Uptime, Cgroup Scope, Executable path, and full Command line.
- **Export (Menu Popover)**: Export all currently visible tasks to **CSV** or **JSON**.

---

## 6. Zenity Fallback Mode

When launched with `--zenity` or on minimal systems without `python3-gi`:
- Displays a checklist dialog sorted by memory with `Select`, `PID`, `Task`, `CPU`, `Memory`, and `Command` columns.
- Check one or more boxes and click **Kill Selected...** (or click **Refresh**).
- Confirms with **Kill (`SIGTERM`)**, **Force Kill (`SIGKILL`)**, or **Cancel**.
