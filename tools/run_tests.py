"""Run the behaviour tests in parallel processes, as `python -m unittest discover -s tests` does in one.

    python tools/run_tests.py [-j N] [MODULE ...]

Stage S31: the modules are split into groups of about equal time; each group is one
`python -m unittest` process, and the groups run side by side. A module that no group names
goes in a last group, so a new test file is always run. Exits non-zero if any test fails or
a group cannot start, and shows the output of every group that failed. Needs the engine
built (cargo build --release).
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# Seconds measured in stage S31 on an idle four-core machine: economy 50, beliefs 37,
# generated 24 and break_files 15 (each runs side processes of its own), uk 10 and policies 9.
GROUPS = [
    ["test_economy"],
    ["test_beliefs"],
    ["test_generated", "test_break_files"],
    ["test_uk", "test_uk2017", "test_policies"],
    ["test_deck_balance"],  # stage S40: plays many terms, the careful ones looking ahead; on its own
    ["test_brexit"],  # stage S43.3: 32 terms of 2017 and every answer forced, about two minutes; on its own
    ["test_wings"],  # stage S43.5: the six wings' routes to each ending and 24 short terms, about 40 seconds
    ["test_uk2017_balance"],  # stage S43.11: 25 whole 2017 terms to the election, about 55 seconds
]


def groups_for(modules: list[str]) -> list[list[str]]:
    wanted = set(modules)
    out = [[m for m in group if m in wanted] for group in GROUPS]
    named = {m for group in GROUPS for m in group}
    rest = sorted(wanted - named)
    return [g for g in out + [rest] if g]


def run_group(group: list[str]) -> tuple[list[str], int, str, float]:
    started = time.monotonic()
    done = subprocess.run([sys.executable, "-m", "unittest", *[f"tests.{m}" for m in group]], cwd=ROOT,
                          capture_output=True, encoding="utf-8", errors="replace")
    return group, done.returncode, done.stdout + done.stderr, time.monotonic() - started


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("-j", "--jobs", type=int, default=min(4, os.cpu_count() or 1))
    parser.add_argument("modules", nargs="*", help="test modules (test_uk, ...); all if none")
    args = parser.parse_args()
    found = sorted(p.stem for p in (ROOT / "tests").glob("test_*.py"))
    modules = [m.removesuffix(".py") for m in args.modules] or found
    unknown = [m for m in modules if m not in found]
    if unknown:
        print(f"no such test module: {', '.join(unknown)}", file=sys.stderr)
        return 2
    began = time.monotonic()
    groups = groups_for(modules)
    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        results = list(pool.map(run_group, groups))
    ran = skipped = 0
    failed = []
    for group, code, output, seconds in results:
        match = re.search(r"^Ran (\d+) tests? in", output, re.M)
        count = int(match.group(1)) if match else 0
        ran += count
        skip = re.search(r"skipped=(\d+)", output)
        skipped += int(skip.group(1)) if skip else 0
        print(f"{'ok    ' if code == 0 else 'FAILED'} {', '.join(group)}: {count} tests, {seconds:.1f} s")
        if code != 0:
            failed.append((group, output))
    for group, output in failed:
        print(f"\n===== {', '.join(group)} =====\n{output}", file=sys.stderr)
    print(f"\nRan {ran} tests in {time.monotonic() - began:.1f} s"
          + (f" ({skipped} skipped)" if skipped else "") + ("\nOK" if not failed else f"\nFAILED ({len(failed)} group(s))"))
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
