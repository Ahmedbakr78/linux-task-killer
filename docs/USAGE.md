# Usage & Multi-Selector Guide

This guide covers all day-to-day workflows in **Linux Task Killer** ([kill-task.sh](../kill-task.sh)).

---

## 1. Launching Task Killer

```bash
# Default GTK 3 interface (Apps view)
./kill-task.sh

# Start directly in All Processes view
./kill-task.sh --all

# Force the Zenity checklist interface
./kill-task.sh --zenity

# Print CLI help
./kill-task.sh --help
```

If you installed via `./install.sh`, you can also run `kill-task` from any terminal or launch **Task Killer** from your desktop application menu.

---

## 2. View Modes

Use the segmented switcher in the top-left of the header bar:

- **Apps** *(default)*:
  - Groups multi-process apps (for example browsers, editors, Flatpak apps, SSH sessions) into a single row showing the app icon, friendly name, process count (`(14 processes)`), main PID, combined CPU %, and combined memory.
  - Hides low-level desktop plumbing (`systemd`, `dbus-daemon`, `gvfs*`, `gsd-*`, `pipewire`, etc.) to keep the list clean.
- **All Processes**:
  - Lists every individual process owned by your user.
  - Marks critical desktop/session processes with a `[system]` tag.

---

## 3. Selecting Tasks (Multi-Selector & Single Selection)

### Method A: Checkbox Multi-Selector (Recommended for Multiple Tasks)

1. Click the checkbox in the **Select** (leftmost) column next to any tasks you want to close.
2. Notice the bottom status bar updates with the checked count, total child processes, and combined RAM, and the red action button updates to **`Kill N Tasks...`**.
3. Use bulk controls at any time:
   - **Header checkbox** (top of the `Select` column): Toggles all currently visible rows.
   - **Select All** button (or `Ctrl+A` when search is not focused): Checks all currently visible rows.
   - **Clear** button: Unchecks every checked task.
   - **Spacebar**: Toggles checkboxes for any currently highlighted rows.

### Method B: Search-Then-Select Workflow

1. Press `Ctrl+F` (or click the search bar) and type a filter such as `python`, `chrome`, or a PID.
2. The list filters immediately as you type.
3. Click **Select All** (or the header checkbox) — **only the matching visible tasks** are checked.
4. Clear the search (`Esc` or backspace) — your checked items stay checked!

### Method C: Quick Single-Row Kill

If **no checkboxes** are checked:
- Click a row and click **Kill Task...** (or press `Delete`), **or**
- Double-click a row (or press `Enter` on a focused row) to immediately open the confirmation dialog for that task.

*(When one or more checkboxes are already checked, double-clicking a row safely toggles that row's checkbox instead of triggering a kill.)*

---

## 4. Confirmation Dialog & Killing Behavior

Clicking **Kill Task...** / **Kill N Tasks...** always opens a confirmation dialog asking:

> **Do you want to kill "AppName"?** *(or "Do you want to kill these N tasks?")*

You have three choices:

1. **Cancel** *(focused by default)* — Aborts with no signal sent.
2. **Kill (`SIGTERM`)** — Requests a clean shutdown so the app can flush files and close gracefully.
   - If any targeted non-zombie processes are still alive after **1.3 seconds**, a follow-up dialog asks whether you want to **Force Kill (`SIGKILL`)** the remaining process(es).
3. **Force Kill (`SIGKILL`)** — Immediately terminates unresponsive/frozen tasks at the kernel level (targets all PIDs in grouped apps).

---

## 5. Sorting, Refreshing & Tooltips

- **Sort columns**: Click **Task / App**, **PID**, **CPU**, **Memory**, or **Command** headers to toggle ascending/descending sort (default: **Memory** descending).
- **Tooltips**: Hover over any row to inspect the full untruncated command line, process count, PID, CPU %, and memory usage.
- **Auto-refresh**: Enabled by default (`Auto` toggle in header bar, every 3 seconds). Automatically pauses while any confirmation/error dialog is open, and preserves your checked boxes, selection highlight, and scroll position. Press `F5` or `Ctrl+R` (or click the refresh icon) to refresh immediately.

---

## 6. Zenity Fallback Mode

When launched with `--zenity` (or on systems without `python3-gi`):
- A checklist dialog lists all user processes sorted by memory.
- Check one or more boxes in the `Select` column and click **Kill Selected...** (or click **Refresh** to reload the list).
- Confirm with **Kill (`SIGTERM`)**, **Force Kill (`SIGKILL`)**, or **Cancel**.
