"""Stage S29: broken files thrown at the runner (tools/break_files.py, `--quick`, seed 29).

A saved game or an engine save cut short, with a bit turned, a count made huge or made by a
newer version; a model file, a scenario, a mod or a language file with a key removed or
misspelt, a value of the wrong kind, a name that points at nothing, a path out of its folder.
Each must end with the runner refusing it in words, or running it; never a panic, a hang
(30 seconds), an allocation past 2 GB (each case runs under that limit, so a test machine is
never taken down), exit 0 on a file it must refuse, or a damaged save that loads without a
word and plays on differently from the good one. A failure names the case's recipe (kind of
damage, file, place) and the seed; `python3 tools/break_files.py --seed 29 --quick --keep DIR`
makes its files again.
"""

from __future__ import annotations

import os
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import break_files  # noqa: E402


class BrokenFiles(unittest.TestCase):
    def test_every_broken_file_is_refused_in_words_or_runs(self):
        outcomes = break_files.run_all(seed=break_files.SEED, quick=True, jobs=min(4, os.cpu_count() or 1), log=lambda *_: None)
        self.assertGreater(len(outcomes), 300, "the quick cases")
        bad = [o for o in outcomes if o.verdict not in ("refused", "ran")]
        report = "\n".join(
            f"{o.verdict}: {o.case.recipe} (seed {break_files.SEED})\n    polisim {' '.join(o.case.command)}\n    {o.message[:300]}"
            for o in bad
        )
        self.assertEqual(bad, [], f"{len(bad)} broken files did not end well:\n{report}")
        silent = [o for o in outcomes if o.verdict == "refused" and not o.message.strip()]
        self.assertEqual([o.case.recipe for o in silent], [], "refused without a word")


if __name__ == "__main__":
    unittest.main()
