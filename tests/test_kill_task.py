"""Automated tests for kill-task.sh and install.sh."""

import os
import re
import signal
import subprocess
import unittest
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
KILL_SCRIPT = ROOT_DIR / "kill-task.sh"
INSTALL_SCRIPT = ROOT_DIR / "install.sh"


def load_embedded_module():
    """Extract and execute the embedded Python module from kill-task.sh."""
    source = KILL_SCRIPT.read_text(encoding="utf-8")
    match = re.search(r"<<'PYEOF'\n(.*?)\nPYEOF", source, re.S)
    if not match:
        raise AssertionError("Embedded Python block not found in kill-task.sh")
    namespace = {"__name__": "kill_task_embedded"}
    exec(compile(match.group(1), str(KILL_SCRIPT), "exec"), namespace)
    return namespace


class ShellAndCliTests(unittest.TestCase):
    def test_bash_syntax(self):
        for script in (KILL_SCRIPT, INSTALL_SCRIPT):
            res = subprocess.run(["bash", "-n", str(script)], capture_output=True, text=True)
            self.assertEqual(res.returncode, 0, f"{script.name}: {res.stderr}")

    def test_cli_help_flags(self):
        for script in (KILL_SCRIPT, INSTALL_SCRIPT):
            res = subprocess.run([str(script), "--help"], capture_output=True, text=True)
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertIn("Usage:", res.stdout)

    def test_zenity_awk_formatting(self):
        cmd = (
            'ps -u "$(id -u)" -o pid=,pcpu=,rss=,args= --sort=-rss | head -n 3 | '
            'awk -v self="$$" \'{pid=$1; if(pid==self) next; cpu=$2 "%"; '
            'rss_mb=sprintf("%.1f MB", $3/1024.0); $1=""; $2=""; $3=""; '
            'sub(/^[ \\t]+/,"",$0); cmd=($0!="")?$0:"unknown"; '
            'split(cmd,parts," "); n=split(parts[1],pp,"/"); name=pp[n]; '
            'if(name=="") name=parts[1]; '
            'print "FALSE"; print pid; print name; print cpu; print rss_mb; print cmd}\''
        )
        out = subprocess.check_output(["bash", "-c", cmd], text=True)
        lines = out.splitlines()
        self.assertGreaterEqual(len(lines), 6)
        self.assertEqual(lines[0], "FALSE")
        self.assertTrue(lines[1].isdigit())


class EmbeddedLogicTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mod = load_embedded_module()

    def test_systemd_unescape(self):
        unescape = self.mod["systemd_unescape"]
        self.assertEqual(
            unescape(r"org.gnome.Evolution\x2dalarm\x2dnotify"),
            "org.gnome.Evolution-alarm-notify",
        )

    def test_parse_cgroup_app(self):
        parse = self.mod["parse_cgroup_app"]
        self.assertEqual(
            parse("0::/user.slice/user-1000.slice/user@1000.service/app.slice/app-flatpak-ca.andyholmes.Valent-986597901.scope"),
            "ca.andyholmes.Valent",
        )
        self.assertEqual(
            parse("0::/user.slice/user-1000.slice/user@1000.service/app.slice/app-gnome-org.gnome.Software-2850.scope"),
            "org.gnome.Software",
        )
        self.assertEqual(
            parse("0::/user.slice/user-1000.slice/user@1000.service/app.slice/app-antigravity-5286.scope"),
            "antigravity",
        )
        self.assertEqual(
            parse("0::/user.slice/user-1000.slice/user@1000.service/app.slice/snap.firefox.firefox-1234.scope"),
            "firefox",
        )
        self.assertIsNone(parse("0::/user.slice/user-1000.slice/user@1000.service/init.scope"))

    def test_format_memory(self):
        fmt = self.mod["format_memory"]
        self.assertEqual(fmt(512), "512 KB")
        self.assertEqual(fmt(2048), "2.0 MB")
        self.assertEqual(fmt(2 * 1024 * 1024), "2.00 GB")

    @unittest.skipUnless(
        os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY"),
        "Requires an active X11 or Wayland display",
    )
    def test_window_multiselect_filter_and_kill(self):
        TaskKillerWindow = self.mod["TaskKillerWindow"]
        p1 = subprocess.Popen(["sleep", "60"])
        p2 = subprocess.Popen(["python3", "-c", "import time; time.sleep(60)"])
        win = None
        try:
            win = TaskKillerWindow(start_all=True)
            k1 = f"pid:{p1.pid}"
            k2 = f"pid:{p2.pid}"
            self.assertIn(k1, win.rows_by_key)
            self.assertIn(k2, win.rows_by_key)

            # Toggle first row via TreeModelSort path
            it = win.sort_model.get_iter_first()
            found_path = None
            while it is not None:
                if win.sort_model.get_value(it, win.COL_KEY) == k1:
                    found_path = win.sort_model.get_path(it).to_string()
                    break
                it = win.sort_model.iter_next(it)
            self.assertIsNotNone(found_path)

            win._on_row_toggled(None, found_path)
            self.assertIn(k1, win.checked_keys)
            self.assertEqual(win.kill_btn.get_label(), "Kill Task...")

            win._toggle_row_by_key(k2, checked=True)
            self.assertEqual(win.checked_keys, {k1, k2})
            self.assertEqual(win.kill_btn.get_label(), "Kill 2 Tasks...")

            win.set_all_visible_checked(False, clear_all=True)
            self.assertEqual(len(win.checked_keys), 0)
            self.assertFalse(win.clear_sel_btn.get_sensitive())

            # Filter and check all visible
            win.search_entry.set_text("sleep")
            visible_count = win.filter_model.iter_n_children(None)
            self.assertGreaterEqual(visible_count, 2)
            self.assertLess(visible_count, len(win.rows_by_key))
            win.set_all_visible_checked(True)
            self.assertEqual(len(win.checked_keys), visible_count)
            self.assertIn(k1, win.checked_keys)
            self.assertIn(k2, win.checked_keys)
            self.assertTrue(win.select_all_cb.get_active())

            # Toggle off via header click
            win._on_select_all_header_clicked(None)
            self.assertEqual(len(win.checked_keys), 0)
            self.assertFalse(win.select_all_cb.get_active())

            # Kill both test subprocesses
            targets = [win.rows_by_key[k1], win.rows_by_key[k2]]
            sent, errs = win._send_signal_to_pids(
                [(r.main_pid, r.name) for r in targets],
                signal.SIGTERM,
            )
            self.assertEqual(set(sent), {p1.pid, p2.pid})
            self.assertEqual(errs, [])
            p1.wait(timeout=3)
            p2.wait(timeout=3)
            self.assertFalse(win._is_pid_alive(p1.pid))
            self.assertFalse(win._is_pid_alive(p2.pid))
        finally:
            if win is not None:
                win.destroy()
            for proc in (p1, p2):
                if proc.poll() is None:
                    proc.kill()
                    proc.wait()


if __name__ == "__main__":
    unittest.main()
