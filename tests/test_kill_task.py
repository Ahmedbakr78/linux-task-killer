"""Automated tests for Linux Task Killer v2.0.0 and packaging scripts."""

import csv
import json
import os
import re
import signal
import subprocess
import tempfile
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

    def test_cli_help_and_version(self):
        res = subprocess.run([str(KILL_SCRIPT), "--help"], capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertIn("--theme=MODE", res.stdout)
        self.assertIn("--tree", res.stdout)

        ver = subprocess.run([str(KILL_SCRIPT), "--version"], capture_output=True, text=True)
        self.assertEqual(ver.returncode, 0, ver.stderr)
        self.assertIn("2.0.0", ver.stdout)

        inst = subprocess.run([str(INSTALL_SCRIPT), "--help"], capture_output=True, text=True)
        self.assertEqual(inst.returncode, 0, inst.stderr)
        self.assertIn("Usage:", inst.stdout)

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

    def test_helpers_and_formatting(self):
        self.assertEqual(
            self.mod["systemd_unescape"](r"org.gnome.Evolution\x2dalarm\x2dnotify"),
            "org.gnome.Evolution-alarm-notify",
        )
        self.assertEqual(self.mod["format_memory"](512), "512 KB")
        self.assertEqual(self.mod["format_memory"](2048), "2.0 MB")
        self.assertEqual(self.mod["format_memory"](2 * 1024 * 1024), "2.00 GB")
        self.assertEqual(self.mod["format_duration"](42), "42s")
        self.assertEqual(self.mod["format_duration"](125), "2m 05s")
        self.assertEqual(self.mod["format_duration"](3665), "1h 01m")
        self.assertEqual(self.mod["format_duration"](90000), "1d 1h")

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

    def test_proc_sampler_and_descendants(self):
        DesktopIndex = self.mod["DesktopIndex"]
        ProcSampler = self.mod["ProcSampler"]
        collect_descendants = self.mod["collect_descendant_pids"]

        idx = DesktopIndex()
        sampler = ProcSampler(idx)
        procs, tel = sampler.sample()
        self.assertGreater(len(procs), 0)
        self.assertGreater(tel.mem_total_kb, 0)
        self.assertGreater(tel.ncpus, 0)

        # Second sample triggers delta CPU & metadata cache hit path
        procs2, _ = sampler.sample()
        self.assertGreater(len(procs2), 0)

        # Spawn parent + child process to test recursive tree collection
        child_script = "import subprocess, time; c = subprocess.Popen(['sleep', '60']); time.sleep(60)"
        parent = subprocess.Popen(["python3", "-c", child_script])
        try:
            # Wait briefly until child appears in /proc
            desc = []
            for _ in range(25):
                procs_now, _ = sampler.sample()
                desc = collect_descendants(procs_now, [parent.pid])
                if len(desc) >= 2:
                    break
                import time
                time.sleep(0.05)
            self.assertGreaterEqual(len(desc), 2, "Expected parent and child sleep in descendant tree")
            for pid in desc:
                try:
                    os.kill(pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
            parent.wait(timeout=3)
        finally:
            if parent.poll() is None:
                parent.kill()
                parent.wait()

    @unittest.skipUnless(
        os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY"),
        "Requires an active X11 or Wayland display",
    )
    def test_window_themes_views_multiselect_pause_export_and_kill(self):
        TaskKillerWindow = self.mod["TaskKillerWindow"]
        from gi.repository import Gtk

        css_errors = []
        with tempfile.TemporaryDirectory() as tmpdir:
            old_xdg = os.environ.get("XDG_CONFIG_HOME")
            os.environ["XDG_CONFIG_HOME"] = tmpdir
            self.mod["XDG_CONFIG_HOME"] = tmpdir
            self.mod["CONFIG_DIR"] = os.path.join(tmpdir, "linux-task-killer")
            self.mod["SETTINGS_PATH"] = os.path.join(tmpdir, "linux-task-killer", "settings.json")

            p1 = subprocess.Popen(["sleep", "60"])
            p2 = subprocess.Popen(["python3", "-c", "import time; time.sleep(60)"])
            win = None
            try:
                # Verify both Light (White) and Dark CSS parse without errors
                for css_bytes in (self.mod["LIGHT_CSS"], self.mod["DARK_CSS"]):
                    prov = Gtk.CssProvider()
                    prov.connect("parsing-error", lambda _p, _s, err: css_errors.append(err.message))
                    prov.load_from_data(css_bytes)
                self.assertEqual(css_errors, [], f"CSS parsing errors: {css_errors}")

                win = TaskKillerWindow(start_view="all", start_theme="light")
                self.assertEqual(win.theme_mode, "light")
                self.assertIn("White", win.theme_btn.get_label())

                win._cycle_theme()
                self.assertEqual(win.theme_mode, "dark")
                self.assertIn("Dark", win.theme_btn.get_label())

                win._cycle_theme()
                self.assertEqual(win.theme_mode, "system")

                k1 = f"pid:{p1.pid}"
                k2 = f"pid:{p2.pid}"
                self.assertIn(k1, win.rows_by_key)
                self.assertIn(k2, win.rows_by_key)

                # Multi-selector toggle via TreeModelSort path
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

                win._toggle_row_by_key(k2, checked=True)
                self.assertEqual(win.checked_keys, {k1, k2})
                self.assertEqual(win.kill_btn.get_label(), "Kill 2 Tasks...")

                # Pause & Resume (SIGSTOP / SIGCONT)
                win.toggle_pause_selected()
                win.refresh_tasks()
                self.assertEqual(win.rows_by_key[k1].state, "T")
                self.assertEqual(win.pause_btn.get_label(), "Resume")

                # Quick filter "paused" matches paused task
                win.qf_buttons["paused"].set_active(True)
                self.assertIn(k1, win._collect_visible_keys())
                win.qf_buttons["all"].set_active(True)

                # Resume back to normal
                win.toggle_pause_selected()
                win.refresh_tasks()
                self.assertNotEqual(win.rows_by_key[k1].state, "T")

                # Switch to Tree view and search
                win.btn_tree.set_active(True)
                self.assertEqual(win.view_mode, "tree")
                win.search_entry.set_text("sleep")
                self.assertIn(k1, win._collect_visible_keys())
                win.search_entry.set_text("")

                # Export CSV & JSON snapshots
                csv_path = os.path.join(tmpdir, "snap.csv")
                json_path = os.path.join(tmpdir, "snap.json")
                win.export_snapshot("csv", target_path=csv_path)
                win.export_snapshot("json", target_path=json_path)
                with open(csv_path, newline="", encoding="utf-8") as fh:
                    csv_rows = list(csv.reader(fh))
                self.assertGreater(len(csv_rows), 2)
                with open(json_path, encoding="utf-8") as fh:
                    json_data = json.load(fh)
                self.assertGreater(len(json_data), 1)

                # Clear and select visible filtered rows, then kill both
                win.set_all_visible_checked(False, clear_all=True)
                self.assertEqual(len(win.checked_keys), 0)
                win.search_entry.set_text("sleep")
                win.set_all_visible_checked(True)
                self.assertIn(k1, win.checked_keys)
                self.assertIn(k2, win.checked_keys)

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
                if old_xdg is None:
                    os.environ.pop("XDG_CONFIG_HOME", None)
                else:
                    os.environ["XDG_CONFIG_HOME"] = old_xdg


if __name__ == "__main__":
    unittest.main()
