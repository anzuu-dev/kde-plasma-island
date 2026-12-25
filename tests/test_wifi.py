import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "contents/scripts/wifi.sh"
ROOT = "/org/freedesktop/NetworkManager"
PROFILE = ROOT + "/Settings/9"
DEVICE = ROOT + "/Devices/4"
AP = ROOT + "/AccessPoint/31"
ACTIVE = ROOT + "/ActiveConnection/5"


class WifiTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        directory = Path(tmp.name)
        self.log = directory / "calls"
        # An empty search path except for test doubles keeps host networks untouched.
        self.env = dict(os.environ, PATH=tmp.name, LOG=str(self.log), ACTIVE=ACTIVE, PROFILE=PROFILE)
        for name in ("busctl", "timeout"):
            fake = directory / name
            fake.write_text('''#!/bin/bash
echo "$*" >> "$LOG"
case "${!#}" in
    ActiveConnection) echo "o \\"$ACTIVE\\"" ;;
    Connection) echo "o \\"$PROFILE\\"" ;;
    *) exit "${STATUS:-0}" ;;
esac
''')
            fake.chmod(0o755)

    def invoke(self, *arguments):
        return subprocess.run(["/bin/bash", str(SCRIPT), *arguments],
                              env=self.env, timeout=2, capture_output=True).returncode

    def test_activate_saved_profile(self):
        self.assertEqual(self.invoke("connect", PROFILE, DEVICE, AP), 0)
        self.assertTrue(self.log.read_text().endswith(f"ActivateConnection ooo {PROFILE} {DEVICE} {AP}\n"))
        self.env["STATUS"] = "1"
        self.assertNotEqual(self.invoke("connect", PROFILE, DEVICE, AP), 0)

    def test_reject_invalid_or_unsaved_targets(self):
        for args in [("", DEVICE, AP), (PROFILE, "wlan0", AP), (PROFILE, DEVICE, "Hidden Wi-Fi")]:
            self.assertNotEqual(self.invoke("connect", *args), 0)
        self.assertFalse(self.log.exists())

    def test_deactivate_current_profile(self):
        self.assertEqual(self.invoke("disconnect", PROFILE, DEVICE), 0)
        calls = self.log.read_text().splitlines()
        self.assertIn(DEVICE, calls[0])
        self.assertIn(ACTIVE, calls[1])
        self.assertTrue(calls[2].endswith(f"DeactivateConnection o {ACTIVE}"))

    def test_refuse_changed_profile(self):
        self.env["PROFILE"] = ROOT + "/Settings/15"
        self.assertNotEqual(self.invoke("disconnect", PROFILE, DEVICE), 0)
        self.assertNotIn("DeactivateConnection", self.log.read_text())
        self.env["ACTIVE"] = "/"
        self.assertNotEqual(self.invoke("disconnect", PROFILE, DEVICE), 0)

    def test_scan_only_on_request(self):
        self.assertEqual(self.invoke("scan"), 0)
        self.assertEqual(self.log.read_text().strip(), "12 nmcli device wifi rescan")
