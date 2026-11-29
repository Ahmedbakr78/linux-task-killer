# Safety & Security Model

**Linux Task Killer** is engineered around least privilege, explicit user consent, and robust handling of Linux process lifecycles.

---

## 1. Mandatory Confirmation Safeguards

No destructive signal (`SIGTERM`, `SIGKILL`) is ever sent without explicit confirmation:

- Both GTK 3 (`confirm_and_kill_selected`) and Zenity (`zenity --question --default-cancel`) show target names, PIDs, child/tree counts, memory, and CPU % before acting.
- **Cancel** (`Gtk.ResponseType.CANCEL`) and **Keep Running** are set as default responses and given initial focus (`grab_focus()`), preventing accidental `Enter` confirmation.

---

## 2. Critical & Infrastructure Process Classification

### Core Desktop / Session Processes (`CRITICAL_NAMES`)

| Process Name | Role | Protection |
| :--- | :--- | :--- |
| `systemd`, `(sd-pam)` | User service manager | Hidden in Apps; `[system]` + warning |
| `gnome-shell`, `gnome-session-binary`, `gnome-session-ctl` | Desktop compositor & session | Hidden in Apps; `[system]` + warning |
| `gdm-wayland-session`, `gdm-x-session`, `xwayland`, `mutter-x11-frames` | Display server & XWayland | Hidden in Apps; `[system]` + warning |
| `dbus-daemon`, `dbus-broker` | Desktop IPC bus | Hidden in Apps; `[system]` + warning |
| `pipewire`, `pipewire-pulse`, `wireplumber` | Audio/media routing | Hidden in Apps; `[system]` + warning |
| `gnome-keyring-daemon` | Secrets & SSH keyring | Hidden in Apps; `[system]` + warning |

### Ancestor Process Protection

```mermaid
flowchart LR
    Self["TaskKillerWindow (self_pid)"] --> P1["Walk ppid_map[cur]"]
    P1 --> P2["Parent Terminal / IDE / Shell"]
    P2 --> Root["Stop before PID 1"]
    P2 -. "Marked is_ancestor = True" .-> Warn["Display loud ancestor warning in Confirmation Dialog"]
```

During `ProcSampler.sample()`, parent PIDs from `self_pid` up to PID `1` are marked `is_ancestor=True` and `is_critical=True`. Selecting any task containing an ancestor displays:

> *Warning: This task is an ancestor of Task Killer (killing it may close your terminal or this window).*

### Desktop Infrastructure (`INFRA_NAMES` & `INFRA_PREFIXES`)

Hidden in the default **Apps** view (still accessible in **All** and **Tree** views):
- **Exact names (`INFRA_NAMES`)**: All `CRITICAL_NAMES` plus `at-spi-bus-launcher`, `at-spi2-registryd`, `dconf-service`, `evolution-addressbook-factory`, `evolution-calendar-factory`, `evolution-source-registry`, `flatpak-portal`, `flatpak-session-helper`, `gcr-ssh-agent`, `gnome-shell-calendar-server`, `goa-daemon`, `goa-identity-service`, `ibus-daemon`, `ibus-dconf`, `ibus-engine-simple`, `ibus-portal`, `ibus-x11`, `p11-kit-remote`, `p11-kit-server`, `ssh-agent`, `tracker-miner-fs-3`, `xdg-dbus-proxy`, `xdg-desktop-portal`, `xdg-desktop-portal-gnome`, `xdg-desktop-portal-gtk`, `xdg-document-portal`, `xdg-permission-store`, `bwrap`.
- **Prefixes (`INFRA_PREFIXES`)**: `gvfs`, `gsd-`, `xdg-desktop-portal`, `at-spi`.
- **Heuristics**: `gjs` running `/usr/share/gnome-shell/` or GNOME Shell `extensions/`, bare interactive shells (`bash`, `zsh`, `fish`, `sh`, `dash` with no script argument), and `org.gnome.SettingsDaemon*` / `at-spi*` scopes.

---

## 3. Graceful Shutdown, Survivor Check & Zombie Handling

```mermaid
flowchart LR
    Confirm{"User Choice"} -- "Kill (SIGTERM)" --> RootSignal["Send SIGTERM to root_pids (or tree)"]
    RootSignal --> Wait["Wait 1300ms"]
    Wait --> Check["Inspect /proc/pid/stat (skip state 'Z' zombies)"]
    Check -- "All exited" --> Done["Refresh & prune checked_keys"]
    Check -- "Survivors alive" --> Prompt["Prompt: Force Kill (SIGKILL)?"]
    Prompt -- "Yes" --> KillAll["Send SIGKILL to surviving PIDs"]
    Confirm -- "Force Kill (SIGKILL)" --> GroupKill["Send SIGKILL to all target PIDs"]
```

- **Why `SIGTERM` targets `root_pids` first**: Letting main browser/IDE processes coordinate shutdown prevents abnormal crash-recovery banners on restart.
- **Why Zombie (`Z`) states are excluded**: Processes waiting for parent `wait()` still retain `/proc/<pid>` briefly; ignoring `Z` prevents false survivor alerts.

---

## 4. Wayland Safety & Input Escaping

- **No `xkill` reliance**: `xkill` fails on native Wayland windows; direct `/proc` + `os.kill` works uniformly across Wayland and X11.
- **Zero shell interpolation**: Signals and priorities use `os.kill(pid, sig)` and `os.setpriority(os.PRIO_PROCESS, pid, nice_val)` directly.
- **Markup safety**: Dynamic strings pass through `GLib.markup_escape_text()` in GTK 3 and `--no-markup` in Zenity.
