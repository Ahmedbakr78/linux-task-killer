# Contributing to Linux Task Killer

Thank you for contributing to **Linux Task Killer**!

## Project Structure

- `kill-task.sh` — Self-contained Bash + embedded Python GTK 3 GUI + Zenity checklist fallback.
- `install.sh` — User-local installer (`~/.local/bin` and `~/.local/share/applications`).
- `tests/test_kill_task.py` — Unit and GTK integration tests.
- `docs/` — Architecture, usage, safety documentation, and GitHub Pages site.

## Local Development & Testing

1. Verify shell syntax:
   ```bash
   bash -n kill-task.sh install.sh
   ```
2. Run the automated test suite (uses `xvfb-run` on headless machines):
   ```bash
   python3 -m unittest discover -s tests -v
   ```
3. Launch the GUI manually:
   ```bash
   ./kill-task.sh
   ./kill-task.sh --all
   ./kill-task.sh --zenity
   ```

## Guidelines

- Keep `kill-task.sh` dependency-light (standard Linux utilities + system `python3-gi` / `zenity`; no third-party `pip` packages required).
- Preserve all confirmation safeguards — never send `SIGTERM` or `SIGKILL` without explicit user confirmation.
- Escape all dynamic process strings via `GLib.markup_escape_text` when rendering Pango markup, or pass `--no-markup` in Zenity.
- Add tests in `tests/test_kill_task.py` for any new process parsing, grouping, or selection logic.
