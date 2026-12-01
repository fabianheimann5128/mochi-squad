"""Astra findings on routines and the WhatsApp helper: an extra plan must belong to the routine's provider (B27), the
helper ships a lockfile and installs exactly that tree (B50), and a download is capped while it is written (B71).
No client runs; Node.js runs only for the capped writer, and only if it is installed."""
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))

import routine  # noqa: E402

WHATSAPP = ROOT / "scripts" / "whatsapp"


class ExtraPlanTests(unittest.TestCase):
    SETTINGS = {"accounts": [{"id": "work", "name": "Work", "provider": "codex"}, {"id": "old", "name": "Old"},
                             {"id": "team", "name": "Team", "provider": "claude"}]}

    def test_a_plan_counts_only_for_its_own_provider(self):
        self.assertTrue(routine.account_registered(self.SETTINGS, "codex", "work"))
        self.assertTrue(routine.account_registered(self.SETTINGS, "codex", "old"))
        self.assertTrue(routine.account_registered(self.SETTINGS, "claude", "team"))
        self.assertTrue(routine.account_registered(self.SETTINGS, "claude", ""))
        self.assertFalse(routine.account_registered(self.SETTINGS, "claude", "work"))
        self.assertFalse(routine.account_registered(self.SETTINGS, "codex", "gone"))
        self.assertFalse(routine.account_registered({}, "codex", "work"))

    def test_a_routine_with_a_plan_of_another_provider_does_not_start(self):
        with tempfile.TemporaryDirectory() as folder:
            data = Path(folder)
            (data / "settings.json").write_text(json.dumps(self.SETTINGS))
            spec = {"provider": "claude", "account": "work"}
            with mock.patch.object(routine.common, "DATA", data), mock.patch.object(routine, "build_spec", return_value=spec), \
                    mock.patch.object(routine.common, "find_client", side_effect=AssertionError("must not start")):
                routine.run("r1", {"project": "/tmp/p", "agent": {"id": "a"}}, object(), True, "", "messenger")
            record = json.loads((data / "routine-runs.jsonl").read_text().splitlines()[-1])
            self.assertEqual(record["code"], 2)


class WhatsAppHelperTests(unittest.TestCase):
    def test_the_lockfile_pins_every_package_from_the_registry(self):
        package = json.loads((WHATSAPP / "package.json").read_text())
        lock = json.loads((WHATSAPP / "package-lock.json").read_text())
        self.assertEqual(lock["packages"][""]["dependencies"], package["dependencies"])
        for name, entry in lock["packages"].items():
            if not name:
                continue
            self.assertTrue(entry.get("resolved", "").startswith("https://registry.npmjs.org/"), name)
            self.assertTrue(entry.get("integrity", "").startswith("sha512-"), name)
        self.assertIn("package-lock.json", (ROOT / "install.sh").read_text())

    def test_the_app_installs_with_npm_ci(self):
        source = (ROOT / "Sources" / "MochiSquad" / "Sessions" / "Messengers.swift").read_text()
        self.assertIn('installArguments = ["ci", "--omit=dev", "--ignore-scripts"', source)

    @unittest.skipUnless(shutil.which("node"), "Node.js is not installed")
    def test_a_download_stops_at_the_limit_also_without_a_known_size(self):
        bridge = (WHATSAPP / "bridge.mjs").read_text()
        function = re.search(r"async function capped\(.*?\n}\n", bridge, re.S).group(0)
        script = "import { open, unlink, stat } from 'node:fs/promises';\n" + function + """
const dir = process.argv[1];
let pulled = 0;
async function* source(chunks) { for (let i = 0; i < chunks; i++) { pulled++; yield Buffer.alloc(1000); } }
const big = await capped(source(1000), dir + '/big', 5000);
const bigLeft = await stat(dir + '/big').then(() => true, () => false);
const bigPulled = pulled;
pulled = 0;
const small = await capped(source(3), dir + '/small', 5000);
const smallSize = (await stat(dir + '/small')).size;
console.log(JSON.stringify({ big, bigLeft, bigPulled, small, smallSize }));
"""
        with tempfile.TemporaryDirectory() as folder:
            result = subprocess.run(["node", "--input-type=module", "-e", script, folder], capture_output=True, text=True, timeout=60)
            self.assertEqual(result.returncode, 0, result.stderr)
            out = json.loads(result.stdout)
        self.assertIsNone(out["big"])
        self.assertFalse(out["bigLeft"])
        # It stops reading right after the limit, not after the whole file.
        self.assertLessEqual(out["bigPulled"], 6)
        self.assertEqual((out["small"], out["smallSize"]), (3000, 3000))


if __name__ == "__main__":
    unittest.main()
