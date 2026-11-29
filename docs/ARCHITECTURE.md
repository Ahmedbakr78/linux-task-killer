# Architecture Deep Dive (v2.1.1)

This document explains the internal design of [kill-task.sh](../kill-task.sh), its pure `/proc` telemetry engine, GTK 3 model pipeline, theme system, and Zenity fallback.

---

## 1. Launcher & Dual-Backend Dispatch

`kill-task.sh` is a self-contained Bash entrypoint (`set -u`) structured in three layers:
1. **CLI & Self-Installer Layer**: Resolves `SCRIPT_PATH` via `readlink -f`, parses flags (`--apps`, `--all`, `--tree`, `--theme=`, `--tray`, `--zenity`, `--install`, `--uninstall`, `-v`, `-h`), and executes `install_user_app()` or `uninstall_user_app()` headlessly when requested.
2. **Display & Backend Detection**: Checks `DISPLAY` or `WAYLAND_DISPLAY`; if `--zenity` is not passed and `python3` can import `gi` (`Gtk 3.0`), replaces the shell via `exec python3 - "$@"` so no extra wrapper process remains running.
3. **Zenity Checklist Fallback**: If PyGObject GTK 3 is unavailable or `--zenity` is set, runs `run_zenity_fallback()` with `ps`, `awk`, `zenity --list --checklist`, `zenity --question`, and `kill`.

---

## 2. Class & Data Architecture

```mermaid
classDiagram
    class SystemTelemetry {
        +float cpu_percent
        +int mem_used_kb
        +int mem_total_kb
        +int swap_used_kb
        +int swap_total_kb
        +float load_1m
        +int ncpus
    }

    class StaticProcMeta {
        +str comm
        +str exe_path
        +str name
        +str cmd
        +str? app_id
        +str display_name
        +str icon_name
        +bool is_critical
        +bool is_infra
    }

    class ProcessInfo {
        +int pid
        +int ppid
        +int pgrp
        +str state
        +float cpu
        +int rss_kb
        +int threads
        +int nice
        +float uptime_sec
        +str name
        +str cmd
        +str exe_path
        +str? app_id
        +str display_name
        +str icon_name
        +bool is_critical
        +bool is_infra
        +bool is_ancestor
    }

    class TaskRow {
        +str key
        +str name
        +str subtitle
        +int main_pid
        +int ppid
        +int pgrp
        +str state
        +tuple~int~ pids
        +tuple~int~ root_pids
        +float cpu
        +int rss_kb
        +int threads
        +int nice
        +float uptime_sec
        +str cmd
        +str exe_path
        +str? app_id
        +str icon_name
        +bool is_critical
        +bool is_ancestor
    }

    class DesktopIndex {
        +dict by_id
        +dict by_exec
        +Gtk.IconTheme icon_theme
        -dict _pixbuf_cache
        +resolve(app_id, proc_name) tuple
        +get_pixbuf(icon_name, size) GdkPixbuf
    }

    class ProcSampler {
        +int uid
        +int self_pid
        +int ncpus
        +int clk_tck
        +int page_size_kb
        -dict _prev_proc_ticks
        -dict _meta_cache
        +sample() tuple
    }

    class CpuSparkline {
        +deque history
        +bool is_dark
        +push(cpu_percent)
    }

    class TaskKillerWindow {
        +str view_mode
        +str theme_mode
        +int refresh_sec
        +set checked_keys
        +dict row_iters
        +apply_theme(mode)
        +refresh_tasks()
        +set_all_visible_checked(checked, clear_all)
        +toggle_pause_selected()
        +renice_selected(nice_val)
        +confirm_and_kill_selected(tree_kill)
        +export_snapshot(fmt, target_path)
    }

    ProcSampler --> DesktopIndex
    ProcSampler --> StaticProcMeta : caches per (pid, starttime)
    ProcSampler --> ProcessInfo : emits
    ProcSampler --> SystemTelemetry : emits
    ProcessInfo --> TaskRow : grouped or 1-to-1 via build_task_rows()
    TaskKillerWindow --> ProcSampler
    TaskKillerWindow --> CpuSparkline
    TaskKillerWindow --> TaskRow
```

---

## 3. Pure `/proc` Telemetry & Delta CPU Calculation

### Why Direct `/proc` Instead of Spawning `ps`?

1. **Zero `fork()` / `exec()` overhead** per refresh tick (~6ms scan for ~150 user processes).
2. **Space-safe `comm` extraction**: `/proc/<pid>/stat` wraps `comm` inside `(...)`. Finding the first `(` and last `)` via `stat_s.find("(")` and `stat_s.rfind(")")` parses process names containing spaces or parentheses cleanly.
3. **Exact null-delimited commands**: `/proc/<pid>/cmdline` separates arguments by `\x00` with zero line-wrapping or column truncation.

### Parsed Fields from `/proc/<pid>/stat` (After Last `)`)

| Token Index (`rest[...]`) | Kernel Field | Usage in `ProcSampler` |
| :---: | :--- | :--- |
| `0` | `state` | Process state (`R`, `S`, `I`, `D`, `T`, `t`, `Z`, `X`) |
| `1` | `ppid` | Parent PID for ancestor detection & Tree view |
| `2` | `pgrp` | Process group ID shown in Inspector |
| `11` | `utime` | User-mode CPU clock ticks |
| `12` | `stime` | Kernel-mode CPU clock ticks |
| `16` | `nice` | Current scheduling niceness (`-20..19`) |
| `17` | `num_threads` | Thread count shown in `Thr` column |
| `19` | `starttime` | Boot-relative start ticks (cache key `(pid, starttime)` + uptime) |

### CPU % & Memory Formulas

- **System CPU %**: `100.0 * (delta_total - delta_idle) / delta_total` from `/proc/stat`.
- **Process CPU % (Sample 1+)**: `100.0 * ncpus * (total_ticks - prev_ticks) / delta_total`.
- **Process CPU % (Sample 0)**: `100.0 * (total_ticks / clk_tck) / max(0.25, proc_uptime)`.
- **RSS Memory**: `rss_pages * page_size_kb` from `/proc/<pid>/statm` field `1`.

---

## 4. `Gtk.TreeStore` 15-Column Model & Stamp-Safe Updates

`TaskKillerWindow` stores all three view modes (`apps`, `all`, `tree`) inside one unified `Gtk.TreeStore` wrapped by `Gtk.TreeModelFilter` and `Gtk.TreeModelSort`:

| Index | Constant | GType | Purpose |
| :---: | :--- | :--- | :--- |
| `0` | `COL_CHECKED` | `bool` | Checkbox multi-selector state |
| `1` | `COL_KEY` | `str` | Stable key (`app:<id>`, `proc:<name>`, or `pid:<pid>`) |
| `2` | `COL_ICON` | `GdkPixbuf.Pixbuf` | Cached 20px app icon |
| `3` | `COL_LABEL_MARKUP` | `str` | Escaped Pango markup name + `[Paused]`/`[Zombie]`/`[system]` badges |
| `4` | `COL_NAME_SORT` | `str` | Lowercase sort/search name |
| `5` | `COL_PID` | `int` | Main PID |
| `6` | `COL_STATE` | `str` | Human-readable state label |
| `7` | `COL_CPU_TEXT` | `str` | Formatted CPU % string |
| `8` | `COL_CPU_VAL` | `float` | Numeric CPU sort key |
| `9` | `COL_MEM_TEXT` | `str` | Formatted Memory (`KB`/`MB`/`GB`) |
| `10` | `COL_MEM_VAL` | `int` | Numeric `rss_kb` sort key |
| `11` | `COL_THREADS` | `int` | Thread count |
| `12` | `COL_UPTIME` | `str` | Formatted runtime (`42s`, `14m 05s`, `2h 14m`) |
| `13` | `COL_UPTIME_VAL` | `float` | Numeric uptime seconds sort key |
| `14` | `COL_CMD` | `str` | Full command line |

### Preventing `TreeModelFilter` Stamp Invalidation

Calling `store.set_value()` while iterating `filter_model` directly invalidates `filter_model`'s iterator stamp on `row-changed`. Instead, `set_all_visible_checked()` collects matching keys in a read-only pass (`_collect_visible_keys()`), then mutates `self.store` via persistent `self.row_iters` iterators.

---

## 5. Theme CSS Override Strategy

Many GTK desktop themes (including dark-only themes) apply `background-image: linear-gradient(...)` to `headerbar`, `button`, and `entry`, preventing `gtk-application-prefer-dark-theme=False` alone from rendering a light UI. `apply_theme()` loads `LIGHT_CSS` or `DARK_CSS` with `background-image: none;` at `Gtk.STYLE_PROVIDER_PRIORITY_USER` so **White** and **Dark** modes render consistently on every desktop theme.

---

## 6. Zenity Fallback Pipeline

```mermaid
flowchart LR
    PS["ps -u UID -o pid=,pcpu=,rss=,args= --sort=-rss"] --> AWK["awk extracts space-safe name & 6 checklist fields"]
    AWK --> ZList["zenity --list --checklist --print-column=2 --separator='|'"]
    ZList --> Q["zenity --question --no-markup --default-cancel"]
    Q --> Kill["kill -0 check -> kill -TERM / -KILL"]
```
