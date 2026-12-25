import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from http.client import HTTPConnection

SCRIPT = Path(__file__).resolve().parents[1] / "contents/scripts/audio_bass.py"


class WorkerTests(unittest.TestCase):
    def start_worker(self, command):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        fake = Path(directory.name) / "parec"
        fake.write_text("#!/bin/sh\n" + command + "\n")
        fake.chmod(0o755)
        proc = subprocess.Popen(
            [sys.executable, "-B", str(SCRIPT), "--worker"],
            env=dict(os.environ, PATH=directory.name),
            stdout=subprocess.PIPE, text=True,
        )
        self.addCleanup(proc.stdout.close)
        self.addCleanup(proc.wait)
        self.addCleanup(proc.kill)
        line = proc.stdout.readline()
        self.assertTrue(line.startswith("PORT:"), line)
        conn = HTTPConnection("127.0.0.1", int(line.split(":")[1]), timeout=2)
        self.addCleanup(conn.close)
        return proc, conn

    def test_capture_failure_exits_before_idle_timeout(self):
        proc, conn = self.start_worker("exit 1")
        conn.request("GET", "/bass")
        self.assertEqual(json.loads(conn.getresponse().read())["bands"], [0] * 29)
        self.assertEqual(proc.wait(timeout=3.3), 0)

    def test_stop_while_capture_blocked(self):
        proc, conn = self.start_worker("exec /bin/sleep 10")
        conn.request("GET", "/stop")
        self.assertEqual(conn.getresponse().status, 200)
        self.assertEqual(proc.wait(timeout=2), 0)
