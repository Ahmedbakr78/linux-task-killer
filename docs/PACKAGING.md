# Packaging & Distribution Guide

This document describes how **Linux Task Killer** packages are built, validated, and distributed across Linux environments.

---

## 1. Distribution Matrix & Packaging Rationale

| Format | Output Artifact | Builder Script | Target Environments | Host `/proc` & Signal Access |
| :--- | :--- | :--- | :--- | :--- |
| **AppImage** | `Linux_Task_Killer-2.1.2-x86_64.AppImage` | `packaging/build-appimage.sh` | All x86_64 Linux distros | Direct native host access |
| **Debian `.deb`** | `linux-task-killer_2.1.2_all.deb` | `packaging/build-deb.sh` | Ubuntu, Zorin OS, Debian, Pop!_OS, Mint | Direct native host access |
| **Self-Installer `.sh`** | `kill-task.sh --install` / `install.sh` | Built into `kill-task.sh` | Any Linux desktop user (`~/.local`) | Direct native host access |
| **Flatpak Manifest** | `io.github.ahmedbakr78.TaskKiller.yml` | Reference manifest | Flatpak / Flathub sandboxed builds | Sandboxed PID namespace |

### Why AppImage and `.deb` Are Preferred Over Flatpak

A task manager and process killer needs unrestricted read access to `/proc/<pid>/*` for every running desktop application (`Firefox`, `Antigravity`, `VS Code`, `Steam`, Flatpaks, Snaps, terminal scripts) and permission to call `os.kill(pid, sig)` across all user-owned processes.

```mermaid
flowchart TB
    subgraph Host ["Native Host Execution (AppImage / .deb / .sh)"]
        AppHost["kill-task.sh"] --> ProcHost["Full Host /proc (all user PIDs & systemd cgroups)"]
        ProcHost --> KillHost["Direct os.kill(pid, sig) & setpriority()"]
    end

    subgraph Sandbox ["Flatpak / Bubblewrap PID Sandbox"]
        AppFP["Sandboxed Process"] --> ProcFP["Isolated /proc (only sandbox PIDs visible)"]
        ProcFP --> Bridge["Requires flatpak-spawn --host bridge for host PIDs"]
    end
```

---

## 2. Building the Universal AppImage

Run:

```bash
./packaging/build-appimage.sh
```

### Build Pipeline Steps

```mermaid
flowchart LR
    Src["kill-task.sh + packaging/*"] --> Stage["Assemble build/appimage/AppDir"]
    Stage --> Icons["Generate 512, 256, 128, 64, 48px PNG icons + .DirIcon"]
    Icons --> AppRun["Write AppRun exporting APPDIR & PATH"]
    AppRun --> Validate["desktop-file-validate + appstreamcli validate --no-net"]
    Validate --> Tool["Fetch/use appimagetool-x86_64.AppImage"]
    Tool --> Out["Output dist/Linux_Task_Killer-2.1.2-x86_64.AppImage"]
```

### AppImage Self-Install Behavior

When the user launches `./Linux_Task_Killer-2.1.2-x86_64.AppImage --install` (or clicks the **Install** button inside the GUI):
1. AppImage runtime exports `$APPIMAGE` pointing to the `.AppImage` file path on disk and `$APPDIR` pointing to the mounted SquashFS root.
2. `install_user_app()` copies `$APPIMAGE` to `~/.local/bin/kill-task` (`chmod 0755`).
3. The `512x512` rounded PNG icon is installed to `~/.local/share/icons/hicolor/512x512/apps/io.github.ahmedbakr78.TaskKiller.png`.
4. `~/.local/share/applications/io.github.ahmedbakr78.TaskKiller.desktop` is written and desktop/icon caches are refreshed.

---

## 3. Building the Native Debian `.deb` Package

Run:

```bash
./packaging/build-deb.sh
```

### Package Layout

```text
/usr/bin/kill-task
/usr/share/applications/io.github.ahmedbakr78.TaskKiller.desktop
/usr/share/metainfo/io.github.ahmedbakr78.TaskKiller.metainfo.xml
/usr/share/icons/hicolor/48x48/apps/io.github.ahmedbakr78.TaskKiller.png
/usr/share/icons/hicolor/64x64/apps/io.github.ahmedbakr78.TaskKiller.png
/usr/share/icons/hicolor/128x128/apps/io.github.ahmedbakr78.TaskKiller.png
/usr/share/icons/hicolor/256x256/apps/io.github.ahmedbakr78.TaskKiller.png
/usr/share/icons/hicolor/512x512/apps/io.github.ahmedbakr78.TaskKiller.png
/usr/share/doc/linux-task-killer/README.md
/usr/share/doc/linux-task-killer/copyright
```

### Declared Dependencies (`DEBIAN/control`)

- **Depends**: `bash, procps, python3, python3-gi, gir1.2-gtk-3.0 | zenity`
- **Recommends**: `gir1.2-ayatanaappindicator3-0.1, gir1.2-notify-0.7, zenity`

Install and verify locally:

```bash
dpkg-deb --info dist/linux-task-killer_2.1.2_all.deb
dpkg-deb --contents dist/linux-task-killer_2.1.2_all.deb
sudo apt install ./dist/linux-task-killer_2.1.2_all.deb
```

---

## 4. AppStream & Desktop Validation

Both build scripts validate metadata before packaging:

```bash
desktop-file-validate packaging/io.github.ahmedbakr78.TaskKiller.desktop
appstreamcli validate --no-net packaging/io.github.ahmedbakr78.TaskKiller.metainfo.xml
```
