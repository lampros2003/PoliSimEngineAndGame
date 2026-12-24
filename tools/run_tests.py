"""Run the behaviour tests in parallel processes, as `python -m unittest discover -s tests` does in one.

    python tools/run_tests.py [-j N] [MODULE ...]

each module is one `python -m unittest` process, run side by side with the slowest
started first, so none is left running alone at the end; every test file is always run. Exits
non-zero if any test fails or a module cannot start, and shows the output of every one that
failed. Needs the engine built (cargo build --release).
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

# The slowest first, by the seconds each took with two at a time on four cores:
# 423, 202, 145, 127, 123, 115, 89, 67, 64, 63, 61 and 43; every other module takes under 40.
SLOWEST = ["test_uk2017_policies", "test_uk2017_later", "test_brexit", "test_wings", "test_events", "test_uk2017_balance",
           "test_scandals", "test_deck_balance", "test_uk2017_long_run", "test_uk2017_trends", "test_uk2017_newcomer",
           "test_pledges"]


def run_module(module: str) -> tuple[str, int, str, float]:
    started = time.monotonic()
    done = subprocess.run([sys.executable, "-m", "unittest", f"tests.{module}"], cwd=ROOT,
                          capture_output=True, encoding="utf-8", errors="replace")
    return module, done.returncode, done.stdout + done.stderr, time.monotonic() - started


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
    order = [m for m in SLOWEST if m in modules] + [m for m in modules if m not in SLOWEST]
    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        results = list(pool.map(run_module, order))
    ran = skipped = 0
    failed = []
    for module, code, output, seconds in results:
        match = re.search(r"^Ran (\d+) tests? in", output, re.M)
        count = int(match.group(1)) if match else 0
        ran += count
        skip = re.search(r"skipped=(\d+)", output)
        skipped += int(skip.group(1)) if skip else 0
        print(f"{'ok    ' if code == 0 else 'FAILED'} {module}: {count} tests, {seconds:.1f} s")
        if code != 0:
            failed.append((module, output))
    for module, output in failed:
        print(f"\n===== {module} =====\n{output}", file=sys.stderr)
    print(f"\nRan {ran} tests in {time.monotonic() - began:.1f} s"
          + (f" ({skipped} skipped)" if skipped else "") + ("\nOK" if not failed else f"\nFAILED ({len(failed)} module(s))"))
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
