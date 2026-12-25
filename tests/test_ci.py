"""The parts the CI jobs share out (.github/workflows/ci.yml): together they run every behaviour test
module and every check of the client, each once."""

from __future__ import annotations

import collections
import re
import unittest

from tests.support import ROOT
from check_client import all_checks
from run_tests import SLOWEST, slowest_first

JOBS = (ROOT / ".github" / "workflows" / "ci.yml").read_text(encoding="utf-8")


class Parts(unittest.TestCase):
    def test_the_behaviour_jobs_run_every_module_once(self):
        modules = sorted(p.stem for p in (ROOT / "tests").glob("test_*.py"))
        self.assertLessEqual(set(SLOWEST), set(modules))
        parts = int(re.search(r"--part \$\{\{ matrix\.part \}\}/(\d+)", JOBS)[1])
        behaviour = JOBS[JOBS.index("\n  behaviour:"):JOBS.index("\n  client:")]
        listed = [int(n) for n in re.search(r"part: \[([\d, ]+)\]", behaviour)[1].split(",")]
        self.assertEqual(listed, list(range(1, parts + 1)))
        self.assertEqual(sorted(m for part in listed for m in slowest_first(modules, part, parts)), modules)

    def test_the_client_jobs_run_every_check_once(self):
        # check_client.py --only runs a check whose name holds one of the words.
        client = JOBS[JOBS.index("\n  client:"):JOBS.index("\n  release:")]
        lists = [re.sub(r"\\\n\s*", "", words).split(",") for words in re.findall(r'only: "([^"]+)"', client)]
        listed = [int(n) for n in re.search(r"part: \[([\d, ]+)\]", client)[1].split(",")]
        self.assertEqual([int(n) for n in re.findall(r"- part: (\d+)", client)], listed)
        self.assertEqual(len(lists), len(listed))
        runs = collections.Counter({name: 0 for name, _ in all_checks()})
        for words in lists:
            runs.update(name for name in runs if any(word in name for word in words))
        self.assertEqual({name: n for name, n in runs.items() if n != 1}, {})


if __name__ == "__main__":
    unittest.main()
