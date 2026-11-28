# Safety & Security Model

**Linux Task Killer** is engineered to make process management safe for everyday desktop use while preventing accidental session termination or markup/injection bugs.

---

## 1. Mandatory Confirmation Safeguards

No code path in `kill-task.sh` sends a termination signal without explicit interactive confirmation:

- Both GTK 3 (`confirm_and_kill_selected`) and Zenity (`zenity --question --default-cancel`) display the target task name(s), PID(s), and resource usage before signaling.
- **Cancel** (`Gtk.ResponseType.CANCEL`) and **Keep Running** are explicitly set as default responses and given initial keyboard focus (`grab_focus()`), preventing accidental `Enter` confirmation.

---

## 2. Critical & Infrastructure Process Classification

### Core Desktop / Session Processes (`CRITICAL_NAMES`)

Processes listed in `CRITICAL_NAMES` are essential for your active GNOME/Wayland/X11 session, D-Bus messaging, or audio stack:

```text
systemd, (sd-pam), gnome-shell, gnome-session-binary, gnome-session-ctl,
gdm-wayland-session, gdm-x-session, dbus-daemon, dbus-broker,
pipewire, pipewire-pulse, wireplumber, xwayland, mutter-x11-frames,
gnome-keyring-daemon
```

- Hidden from the default **Apps** view so you cannot click them by mistake.
- Visible in **All Processes** with an amber `[system]` tag.
- Selecting any of them triggers a `WARNING` confirmation dialog explaining that killing it may log you out or disrupt your desktop/audio.

### Ancestor Process Protection

During `collect_processes()`, the script builds `ancestors` by walking parent PIDs (`ppid_map`) from `self_pid` up to PID `1` (excluding PID `1`). If any selected task or grouped app contains an ancestor PID (such as the terminal or IDE hosting the running script), the confirmation dialog displays:

> *Warning: This task is an ancestor of Task Killer (killing it may close your terminal or this window).*

### Desktop Infrastructure (`INFRA_NAMES` & `INFRA_PREFIXES`)

To keep the **Apps** list focused on applications you actually open, low-level session services are classified as `is_infra=True` (and remain accessible in **All Processes**):

- `INFRA_NAMES`: All `CRITICAL_NAMES` plus `at-spi-bus-launcher`, `at-spi2-registryd`, `dconf-service`, `evolution-addressbook-factory`, `evolution-calendar-factory`, `evolution-source-registry`, `flatpak-portal`, `flatpak-session-helper`, `gcr-ssh-agent`, `gnome-shell-calendar-server`, `goa-daemon`, `goa-identity-service`, `ibus-daemon`, `ibus-dconf`, `ibus-engine-simple`, `ibus-portal`, `ibus-x11`, `p11-kit-remote`, `p11-kit-server`, `ssh-agent`, `tracker-miner-fs-3`, `xdg-dbus-proxy`, `xdg-desktop-portal`, `xdg-desktop-portal-gnome`, `xdg-desktop-portal-gtk`, `xdg-document-portal`, `xdg-permission-store`, `bwrap`.
- `INFRA_PREFIXES`: `gvfs`, `gsd-`, `xdg-desktop-portal`, `at-spi`.
- Special heuristics:
  - `gjs` processes running `/usr/share/gnome-shell/` or GNOME Shell `extensions/` are treated as desktop infrastructure.
  - Bare interactive shells (`bash`, `zsh`, `fish`, `sh`, `dash` with no script argument) are hidden in **Apps** mode, while shells executing scripts (e.g. `bash myscript.sh`) remain visible.
  - Systemd scopes matching `org.gnome.SettingsDaemon*` or `at-spi*` are classified as infrastructure.

---

## 3. Graceful Shutdown vs. Force Kill Semantics

```mermaid
flowchart LR
    Confirm{"User Choice"} -- "Kill (SIGTERM)" --> RootSignal["Send SIGTERM to root_pids only"]
    RootSignal --> Wait["Wait 1300ms"]
    Wait --> Check["Check /proc/pid/stat (ignore state 'Z' zombies)"]
    Check -- "All exited" --> Done["Refresh & prune checked_keys"]
    Check -- "Survivors found" --> Prompt["Ask user: Force Kill (SIGKILL)?"]
    Prompt -- "Yes" --> KillAll["Send SIGKILL to surviving PIDs"]
    Confirm -- "Force Kill (SIGKILL)" --> GroupKill["Send SIGKILL to all PIDs in group"]
```

- **Why `SIGTERM` targets `root_pids` first**: Sending `SIGTERM` to every renderer/utility subprocess simultaneously can cause multi-process browsers or Electron apps to register abnormal crashes. Signaling `root_pids` lets the main process tear down its children cleanly.
- **Why zombies (`Z`) are ignored**: Once a child terminates, `/proc/<pid>` can briefly remain until its parent calls `wait()`. Inspecting `/proc/<pid>/stat` state prevents falsely reporting a terminated zombie process as still alive.

---

## 4. Wayland Safety & Input Escaping

- **No `xkill` dependency**: `xkill` only interacts with X11/XWayland clients and cannot kill native Wayland surfaces on Zorin OS / GNOME Wayland. Using `/proc` + `os.kill` works identically across Wayland and X11.
- **Zero shell injection**: Process commands in the GTK 3 backend are read directly from `/proc/<pid>/cmdline` and passed to `os.kill(pid, sig)` without shell evaluation.
- **Pango markup safety**: Dynamic task names and subtitles rendered via GTK `markup` are escaped through `GLib.markup_escape_text()`, and Zenity dialogs pass `--no-markup` so process arguments containing `<`, `>`, or `&` never break dialog rendering.
