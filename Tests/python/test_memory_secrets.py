"""Audit 33 and 35 (launch audit of 10 Dec 2026): the secret filter of Mochi Memory.

File paths and long web addresses (job ads included) are no secrets; the usual German and English ways of writing
down a password are. Only the secret part of a line counts. The lines come from a fixture the Swift tests read too
(MemorySecretFilterTests), so scripts/memory.py and the app stay alike.
"""
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))

import memory  # noqa: E402

FIXTURE = json.loads((Path(__file__).resolve().parent / "fixtures" / "secret_lines.json").read_text(encoding="utf-8"))


class SecretFilterTests(unittest.TestCase):
    def test_paths_addresses_and_plain_sentences_are_no_secrets(self):
        for line in FIXTURE["plain"]:
            with self.subTest(line=line):
                self.assertEqual(memory.secret_spans(line), [])
                self.assertFalse(memory.looks_secret(line))

    def test_only_the_secret_part_of_a_line_is_found(self):
        for line, parts in FIXTURE["secret"]:
            with self.subTest(line=line):
                self.assertTrue(memory.looks_secret(line))
                self.assertEqual([line[start:end] for start, end in memory.secret_spans(line)], parts)

    def test_random_runs_and_word_runs(self):
        self.assertTrue(memory.looks_random("wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"))
        self.assertTrue(memory.looks_random("9f86d081884c7d659a2feaa0c55ad015a3bf4f1b"))
        self.assertFalse(memory.looks_random("Documents/Bewerbungen/2026/Anschreiben_Firma_Musterfirma"))
        self.assertFalse(memory.looks_random("Liste_der_Bundesautobahnen_in_Deutschland"))
        self.assertFalse(memory.looks_random("abcdefghijklmnopqrstuvwxyzabcdefghijklmn"))

    def test_a_briefing_keeps_lines_with_paths_and_drops_lines_with_secrets(self):
        items = [{"text": "Saved /Users/anna/Documents/Bewerbungen/2026/Anschreiben_Firma_Musterfirma.pdf"},
                 {"text": "Passwort für Netflix: hunter22"},
                 {"text": "Job ad https://www.stepstone.de/stellenangebote--Senior-Projektmanager-m-w-d-Berlin--12345678.html"}]
        kept = memory.clip(items)
        self.assertEqual(len(kept), 2)
        self.assertFalse(any("hunter22" in line for line in kept))


if __name__ == "__main__":
    unittest.main()
