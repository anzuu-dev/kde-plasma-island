import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "contents/scripts/status.sh"


class StatusTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)

    def device(self, path, **attributes):
        folder = self.root / "class" / path
        folder.mkdir(parents=True)
        for name, value in attributes.items():
            (folder / name).write_text(f"{value}\n")

    def poll(self, flags="00100101"):
        env = dict(os.environ, ISLAND_SYSFS=str(self.root), ISLAND_PROCFS=str(self.root / "proc"),
                   PATH=f"{self.root}:{os.environ['PATH']}")
        result = subprocess.check_output(
            ["bash", str(SCRIPT), *flags], env=env, text=True, timeout=4)
        fields = result.rstrip("\n").split("|||")
        self.assertEqual(len(fields), 9)
        return fields

    def test_multiple_batteries(self):
        self.device("power_supply/BAT0", type="Battery", capacity=10, status="Discharging",
                    energy_now=10, energy_full=100)
        self.device("power_supply/CMB1", type="Battery", capacity=90, status="Full",
                    energy_now=270, energy_full=300)
        self.device("power_supply/mouse", type="Battery", scope="Device", capacity=5)
        self.device("power_supply/absent", type="Battery", present=0, capacity=0)
        self.assertEqual(self.poll()[6:8], ["70", "Discharging"])
        (self.root / "class/power_supply/CMB1/energy_full").unlink()
        self.assertEqual(self.poll()[6:8], ["50", "Discharging"])

    def test_sensor_selection(self):
        self.device("hwmon/hwmon0", name="nvme", temp1_input=65000)
        self.device("thermal/thermal_zone0", type="acpitz", temp=44000)
        self.assertEqual(self.poll()[2], "")
        self.device("thermal/thermal_zone1", type="x86_pkg_temp", temp=53000)
        self.assertEqual(self.poll()[2], "53 x86_pkg_temp")
        self.device("hwmon/hwmon1", name="k10temp", temp1_input=49000)
        self.assertEqual(self.poll()[2], "49 k10temp")

    def test_system_counters(self):
        proc = self.root / "proc"
        (proc / "net").mkdir(parents=True)
        (proc / "stat").write_text("cpu  10 2 3 60 10 5 5 5 8 2\n")
        (proc / "meminfo").write_text("MemTotal: 8388608 kB\nMemAvailable: 2097152 kB\n")
        (proc / "net/dev").write_text(
            "    lo: 999 1 2 3 4 5 6 7 555 0\n"
            "  eth0: 1099511627777 1 2 3 4 5 6 7 4000 0\n"
            "wlan0:9000 1 2 3 4 5 6 7 7000 0\n")
        fields = self.poll("11010000")
        self.assertEqual(fields[0], "70 100")
        self.assertEqual(fields[1], "75 6291456 8388608")
        self.assertEqual(fields[3], "eth0:1099511627777:4000 wlan0:9000:7000")
        (proc / "net/dev").unlink()
        partial = self.poll("11010000")
        self.assertEqual(partial[:2], fields[:2])
        self.assertEqual(partial[3], "")
        (proc / "meminfo").write_text("MemTotal: 8388608 kB\n")
        self.assertEqual(self.poll("01000000")[1], "")
        self.assertEqual(self.poll("00000000")[:4], [""] * 4)

    def test_invalid_cpu_and_missing_sensor_leave_network_intact(self):
        proc = self.root / "proc"
        (proc / "net").mkdir(parents=True)
        (proc / "stat").write_text("cpu  10 broken 3 60 10 5 5 5\n")
        self.device("hwmon/hwmon0", name="coretemp", temp1_input="invalid")
        for rx, tx in [(8000, 1200), (1, 2), (101, 52)]:
            (proc / "net/dev").write_text(f"eth0: {rx} 0 0 0 0 0 0 0 {tx}\n")
            self.assertEqual(self.poll("101100001")[:4], ["", "", "", f"eth0:{rx}:{tx}"])

    def test_sensor_details_on_demand(self):
        self.device("hwmon/hwmon1", name="coretemp", temp1_input=52000,
                    temp1_label="Package id 0", temp2_label="Core 0", temp2_input=43000)
        self.assertEqual(self.poll("001000000")[2], "52 coretemp")
        self.assertEqual(self.poll("001000001")[2], "52 coretemp Package_id_0:52 Core_0:43")

    def test_secondary_bluetooth_adapter(self):
        fake = self.root / "busctl"
        fake.write_text('#!/bin/sh\nif [ "$3" = /org/bluez/hci2 ]; then echo "b true"; else echo "b false"; fi\n')
        fake.chmod(0o755)
        self.device("bluetooth/hci0")
        self.assertEqual(self.poll()[4], "0")
        self.device("bluetooth/hci2")
        self.assertEqual(self.poll()[4], "1")
