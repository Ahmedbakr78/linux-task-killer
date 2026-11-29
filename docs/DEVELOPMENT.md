# Development & Testing Guide

This document covers local development workflows, automated testing, CI pipelines, and code conventions for **Linux Task Killer**.

---

## 1. Repository Layout

```text
linux-task-killer/
├── kill-task.sh                  # Main Bash launcher + embedded GTK 3 app + Zenity fallback
├── install.sh                    # Wrapper invoking kill-task.sh --install / --uninstall
├── packaging/
│   ├── build-appimage.sh         # Builds universal x86_64 AppImage
│   ├── build-deb.sh              # Builds Debian/Ubuntu/Zorin .deb package
│   ├── io.github.ahmedbakr78.TaskKiller.desktop
│   ├── io.github.ahmedbakr78.TaskKiller.metainfo.xml
│   ├── io.github.ahmedbakr78.TaskKiller.png
│   └── flatpak/io.github.ahmedbakr78.TaskKiller.yml
├── tests/
│   └── test_kill_task.py         # Unit, GTK integration, install, and no-emoji tests
├── docs/
│   ├── index.html                # GitHub Pages interactive website
│   ├── ARCHITECTURE.md           # Internal design & class diagrams
│   ├── USAGE.md                  # User guide & workflows
│   ├── SAFETY.md                 # Security & safety model
│   ├── PACKAGING.md              # Packaging & distribution details
│   ├── DEVELOPMENT.md            # This guide
│   └── assets/
│       ├── banner.svg            # Repository hero banner
│       └── logo.png              # 512x512 rounded application logo
└── .github/
    ├── workflows/ci.yml          # GitHub Actions CI pipeline
    ├── ISSUE_TEMPLATE/
    └── PULL_REQUEST_TEMPLATE.md
```

---

## 2. Running the Test Suite

Run all tests locally:

```bash
python3 -m unittest discover -s tests -v
```

On headless servers without an active X11/Wayland session, wrap with `xvfb-run`:

```bash
xvfb-run -a python3 -m unittest discover -s tests -v
```

### What `tests/test_kill_task.py` Covers

| Test Case | Coverage |
| :--- | :--- |
| `test_bash_syntax` | Runs `bash -n` on `kill-task.sh` and `install.sh` |
| `test_no_emojis_in_app_or_docs` | Ensures zero pictograph emojis across app code and all docs |
| `test_cli_help_and_version` | Verifies `--help`, `--version`, and `install.sh --help` |
| `test_user_install_and_uninstall_in_temp_home` | Tests `--install` & `--uninstall` in isolated temp `HOME` + `desktop-file-validate` |
| `test_zenity_awk_formatting` | Verifies `ps` + `awk` produces 6-field checklist records starting with `FALSE` |
| `test_helpers_and_formatting` | Tests `systemd_unescape`, `format_memory`, `format_duration` |
| `test_parse_cgroup_app` | Tests `app-flatpak-*`, `app-gnome-*`, `app-*`, `snap.*`, and non-scope paths |
| `test_proc_sampler_and_descendants` | Tests `ProcSampler` caching, delta pass, and `collect_descendant_pids` on live child tree |
| `test_window_themes_views_multiselect_pause_export_and_kill` | Tests `LIGHT_CSS`/`DARK_CSS` parsing, theme switching, checkboxes, `SIGSTOP`/`SIGCONT`, Tree view, CSV/JSON export, and `SIGTERM` kill |

---

## 3. Continuous Integration Pipeline (`.github/workflows/ci.yml`)

```mermaid
flowchart LR
    Push["Push / PR to main"] --> Deps["Install python3-gi, gtk3, cairo, zenity, xvfb, shellcheck, appstream, dpkg-dev"]
    Deps --> Lint["bash -n + shellcheck -S warning on all .sh scripts"]
    Lint --> Meta["desktop-file-validate + appstreamcli validate --no-net"]
    Meta --> Tests["xvfb-run python3 -m unittest discover -s tests -v"]
    Tests --> Deb["./packaging/build-deb.sh + dpkg-deb --info"]
```

---

## 4. Coding Conventions

- Keep `kill-task.sh` self-contained with zero external `pip` dependencies.
- Keep all UI buttons icon-based (`Gtk.Image.new_from_icon_name(..., Gtk.IconSize.BUTTON)`) with zero emoji characters.
- Validate both `LIGHT_CSS` and `DARK_CSS` via `Gtk.CssProvider` `"parsing-error"` listeners whenever modifying styles.
- Never bypass confirmation dialogs when sending destructive signals (`SIGTERM`, `SIGKILL`).
