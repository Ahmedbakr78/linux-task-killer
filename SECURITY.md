# Security Policy

## Security & Privilege Model

**Linux Task Killer** is intentionally designed around least-privilege execution:

- Runs strictly under your **current user UID** (`os.getuid()` / `id -u`) — never requests `sudo`, `pkexec`, or root elevation.
- Cannot view or signal processes owned by other users or root system services.
- Never sends termination signals without an explicit interactive confirmation prompt with **Cancel** set as the default focused button.
- Protects against Pango markup injection in process command lines by escaping text with `GLib.markup_escape_text` in GTK 3 and using `--no-markup` in Zenity.
- Avoids shell interpolation of process names/arguments in the GTK 3 backend (`os.kill(pid, sig)` and `subprocess.check_output([...])` without `shell=True`).

## Reporting a Vulnerability

If you discover a security bug (such as command injection, unintended signal targeting, or UI spoofing), please report it privately via GitHub Security Advisories on the repository rather than opening a public issue.
