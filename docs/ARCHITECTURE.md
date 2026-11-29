# Architecture Deep Dive (v2.0.0)

This document explains the internal design of [kill-task.sh](../kill-task.sh) and its packaging targets in `packaging/`.

---

## 1. High-Speed `/proc` Engine (`ProcSampler`)

Instead of spawning `ps` subprocesses on every refresh tick, `ProcSampler.sample()` scans `/proc` directly in Python:

1. **System Counters (`_read_system_counters`)**:
   - `/proc/stat` → total & idle CPU jiffies for real-time system CPU %.
   - `/proc/meminfo` → `MemTotal`, `MemAvailable`, `SwapTotal`, `SwapFree`.
   - `/proc/loadavg` → 1-minute load average.
   - `/proc/uptime` → baseline for calculating per-process uptime.
2. **Per-PID Fast Scan**:
   - Checks ownership via `entry.stat(follow_symlinks=False).st_uid == self.uid`.
   - Parses `/proc/<pid>/stat` (`comm`, `state`, `ppid`, `pgrp`, `utime`, `stime`, `nice`, `num_threads`, `starttime`) and `/proc/<pid>/statm` (`rss_pages * page_size_kb`).
3. **`(pid, starttime)` Metadata Cache**:
   - Static metadata (`StaticProcMeta`: `cmdline`, `cgroup`, `exe_path`, `app_id`, resolved `Gio.DesktopAppInfo` name/icon, `is_critical`, `is_infra`) is cached keyed by `(pid, starttime)` and validated against `comm`.
   - Exited PIDs are pruned cleanly on each sample.

```mermaid
classDiagram
    class ProcSampler {
        +int uid
        +int self_pid
        +int ncpus
        -dict _prev_proc_ticks
        -dict _meta_cache
        +sample() tuple~List~ProcessInfo~, SystemTelemetry~
    }
    class CpuSparkline {
        +deque history
        +bool is_dark
        +push(cpu_percent)
    }
    class DesktopIndex {
        +dict by_id
        +dict by_exec
        +resolve(app_id, proc_name) tuple
        +get_pixbuf(icon_name, size) GdkPixbuf
    }
    class TaskKillerWindow {
        +str view_mode
        +str theme_mode
        +int refresh_sec
        +set checked_keys
        +dict row_iters
        +apply_theme(mode)
        +refresh_tasks()
        +toggle_pause_selected()
        +renice_selected(nice_val)
        +confirm_and_kill_selected(tree_kill)
        +export_snapshot(fmt)
    }

    ProcSampler --> DesktopIndex
    TaskKillerWindow --> ProcSampler
    TaskKillerWindow --> CpuSparkline
```

---

## 2. Unified `Gtk.TreeStore` & Flicker-Free Updates

`TaskKillerWindow` uses a single `Gtk.TreeStore` (15 typed columns including `COL_CHECKED`, `COL_KEY`, `COL_STATE`, `COL_CPU_VAL`, `COL_MEM_VAL`, `COL_THREADS`, `COL_UPTIME`, `COL_UPTIME_VAL`, and `COL_CMD`) wrapped by `Gtk.TreeModelFilter` and `Gtk.TreeModelSort`.

- In **Apps** and **All** views, `_sync_flat_store()` updates existing rows in place using `self.row_iters`, avoiding list rebuild flicker and scroll resets.
- In **Tree** view, `_sync_tree_store()` builds parent → child branches and updates values in place whenever `(main_pid, ppid)` edges are unchanged.
- During filtered searches in **Tree** view, `_recompute_tree_filter_keys()` preserves ancestor PIDs of matching child nodes so matching branches remain visible and auto-expand.

---

## 3. Dual Theme Engine (`LIGHT_CSS` / `DARK_CSS`)

To ensure **White (Light) Mode** and **Dark Mode** render cleanly even when the host desktop enforces a dark-only or light-only GTK theme, `apply_theme()` combines:
1. `gtk-application-prefer-dark-theme` property updates.
2. Explicit `Gtk.CssProvider` stylesheets (`STYLE_PROVIDER_PRIORITY_USER`) with `background-image: none;` across `window`, `headerbar`, `treeview.view`, `entry`, `actionbar`, `popover`, `menu`, `progressbar`, and custom `.telemetry-bar` / `.inspector-card` / `.feature-card` classes.
3. Redrawing `CpuSparkline` to match the active palette.

---

## 4. Packaging Architecture

- **`packaging/build-appimage.sh`**: Assembles a FreeDesktop-validated `AppDir`, renders PNG + SVG icons, validates `.desktop` and `.metainfo.xml`, and compiles `dist/Linux_Task_Killer-2.0.0-x86_64.AppImage`.
- **`packaging/build-deb.sh`**: Packages `/usr/bin/kill-task`, desktop entry, AppStream metadata, icons, and docs into `dist/linux-task-killer_2.0.0_all.deb`.
- **`packaging/flatpak/io.github.ahmedbakr78.TaskKiller.yml`**: Reference Flatpak manifest (AppImage/`.deb` remains recommended because Flatpak isolates `/proc` inside a PID namespace).
