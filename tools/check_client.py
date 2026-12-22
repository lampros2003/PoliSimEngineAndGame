"""Run the client's scripted checks and compare the state hashes with the runner's.

    python tools/check_client.py --godot PATH_TO_GODOT [--jobs N] [--only NAME,...]

Needs the engine library in client/bin (see tools/build_client.py) and the runner built
with `cargo build --release`. Exits with status 1 if any check fails.

Stage S31: every check runs through one helper (`run_script`). It reads the output as it
arrives, stops the check at the first SCRIPT ERROR or Parse Error, and stops it at a time
limit of its own. Each run has its own data folder (XDG_DATA_HOME on Linux, APPDATA on
Windows), so no check touches the player's settings or another check's. `--jobs N` runs N
checks at once; perf_check always runs last and alone, as it measures time.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXE = "polisim.exe" if sys.platform == "win32" else "polisim"

# Seconds a check may take. Most take well under a minute; the long ones (docs/S17-PLAN.md,
# folds_check about three minutes; the full term; the keyboard, text and screen checks) get more.
DEFAULT_LIMIT = 300
LONG_LIMIT = {
    "folds_check": 900, "full_term": 900, "perf_check": 600, "budget_dump": 600,
    "keyboard_check": 600, "text_check": 600, "focus_check": 600, "feel_check": 600, "ui_run": 600,
    "web_walk": 600, "people_check": 600, "policies_check": 600, "board_check": 600, "reader_check": 600,
    "map_check": 600, "contrast_check": 600, "bar_check": 600,
    # 22 questions, each measured: 190 s here, 272 s on the Windows CI machine, once over 300.
    "brexit_check": 900,
    "board_many_check": 1500,  # stage S50: four boards at two sizes, every area opened
}
ERROR_MARKS = ("SCRIPT ERROR", "Parse Error")
GRACE = 1.0  # seconds to let the rest of an error's lines arrive before the process is stopped


@dataclass
class Run:
    code: int | None  # None when the process was stopped
    out: str
    err: str
    problem: str  # "" when the check ran clean
    seconds: float


def run_script(godot: str, script: str, args: list[str], limit: float, scale: float = 1.0) -> Run:
    """Runs one Godot script headless in a data folder of its own. Stops it at the first
    SCRIPT ERROR or Parse Error on stderr and at the time limit."""
    data = tempfile.mkdtemp(prefix="polisim_user_")
    env = dict(os.environ, XDG_DATA_HOME=data, APPDATA=data)
    command = [godot, "--headless", "--path", str(ROOT / "client"), "--script", script, "--", *args]
    out_lines: list[str] = []
    err_lines: list[str] = []
    bad = threading.Event()
    started = time.monotonic()
    proc = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)

    def read(pipe, lines, watch):
        for raw in iter(pipe.readline, b""):
            line = raw.decode("utf-8", "replace").rstrip("\r\n")
            lines.append(line)
            if watch and any(mark in line for mark in ERROR_MARKS):
                bad.set()

    readers = [threading.Thread(target=read, args=(proc.stdout, out_lines, False), daemon=True),
               threading.Thread(target=read, args=(proc.stderr, err_lines, True), daemon=True)]
    for reader in readers:
        reader.start()
    problem = ""
    deadline = started + limit * scale
    try:
        while proc.poll() is None:
            if bad.wait(0.1):
                time.sleep(GRACE)
                problem = "script error"
                break
            if time.monotonic() > deadline:
                problem = f"no end after {limit * scale:.0f} s"
                break
    finally:
        if proc.poll() is None:
            proc.kill()
        proc.wait()
        for reader in readers:
            reader.join(5)
        shutil.rmtree(data, ignore_errors=True)
    out, err = "\n".join(out_lines), "\n".join(err_lines)
    if not problem and any(mark in err for mark in ERROR_MARKS):
        problem = "script error"
    if not problem and proc.returncode != 0:
        problem = f"exit code {proc.returncode}"
    return Run(None if problem in ("script error",) or problem.startswith("no end") else proc.returncode,
               out, err, problem, time.monotonic() - started)


@dataclass
class Outcome:
    ok: bool
    lines: list[str]
    detail: str = ""


class Context:
    def __init__(self, godot: str, runner: Path, folder: Path, scale: float):
        self.godot, self.runner, self.folder, self.scale = godot, runner, folder, scale
        self.theirs: list[str] = []

    def scratch(self, name: str) -> Path:
        path = self.folder / name
        path.mkdir(parents=True, exist_ok=True)
        return path

    def run(self, script: str, args: list[str], name: str | None = None) -> Run:
        short = script.rsplit("/", 1)[-1].removesuffix(".gd")
        return run_script(self.godot, script, args, LONG_LIMIT.get(name or short, DEFAULT_LIMIT), self.scale)


def last_line(run: Run) -> str:
    return run.out.strip().splitlines()[-1] if run.out.strip() else ""


def failure(run: Run, script: str, extra: str = "") -> Outcome:
    detail = "\n".join(part for part in (run.out.strip()[-2000:], run.err.strip()[-3000:],
                                         f"{script} failed: {run.problem}{extra}") if part)
    return Outcome(False, [], detail)


def plain(script: str, args: list[str]):
    """A check that must run clean, whose last line is its report."""
    def check(ctx: Context) -> Outcome:
        run = ctx.run(f"res://tests/{script}.gd", args)
        if run.problem:
            return failure(run, f"res://tests/{script}.gd")
        return Outcome(True, [last_line(run)])
    return check


def compared(script: str, extra: list[str]):
    """The bridge or the interface driven through its controls; its hashes must be the runner's."""
    def check(ctx: Context) -> Outcome:
        out = ctx.scratch(script) / "client.csv"
        run = ctx.run(f"res://tests/{script}.gd", [f"--out={out}", *extra])
        if run.problem or not out.exists():
            return failure(run, f"res://tests/{script}.gd")
        ours = out.read_text().splitlines()
        if ours != ctx.theirs:
            for number, (a, b) in enumerate(zip(ours, ctx.theirs)):
                if a != b:
                    return Outcome(False, [], f"{script}: first difference at line {number + 1}:\n  client {a}\n  runner {b}")
            return Outcome(False, [], f"{script}: client {len(ours)} lines, runner {len(ctx.theirs)}")
        return Outcome(True, [last_line(run), f"res://tests/{script}.gd: client and runner agree on all {len(ours) - 1} steps"])
    return check


def reload_check(ctx: Context) -> Outcome:
    # Hot reload, on a copy of Valmora so the repository's files are never edited.
    copy = ctx.scratch("reload") / "valmora"
    shutil.copytree(ROOT / "models" / "valmora", copy)
    run = ctx.run("res://tests/reload_run.gd", [f"--model-dir={copy}", f"--scenario={copy / 'scenarios' / 'term.toml'}"])
    return failure(run, "res://tests/reload_run.gd") if run.problem else Outcome(True, [last_line(run)])


def language_check(ctx: Context) -> Outcome:
    # Stage S7.4: Valmora in French, through the start screen and a save.
    run = ctx.run("res://tests/language_check.gd", [f"--save={ctx.scratch('language') / 'french.psave'}"])
    return failure(run, "res://tests/language_check.gd") if run.problem else Outcome(True, [last_line(run)])


def migration_check(ctx: Context) -> Outcome:
    # Stage S7.0: a save outlives its model files (another copy of Valmora).
    problem, lines = check_migration(ctx, ctx.scratch("migrate"))
    return Outcome(not problem, lines, problem)


def budget_check(ctx: Context) -> Outcome:
    # The UK's budget screen, as the player reads it, against the 2024 public finances.
    folder = ctx.scratch("budget")
    dump, breakdowns = folder / "uk_budget.csv", folder / "uk_breakdowns.tsv"
    run = ctx.run("res://tests/budget_dump.gd", ["--scenario=models/uk/scenarios/2025.toml", f"--out={dump}", f"--breakdowns={breakdowns}"])
    if run.problem or not dump.exists():
        # With whether its work was done: a session that ends badly after writing everything
        # it should is a different fault from one that never got there.
        return failure(run, "res://tests/budget_dump.gd", f" (exit code {run.code}; budget written: {dump.exists()})")
    problems = compare_uk_budget(dump.read_text(encoding="utf-8"))
    if problems:
        return Outcome(False, [], "\n".join(problems))
    lines = ["UK budget screen: every line within 1% of the 2024 public finances"]
    problems = check_uk_breakdowns(breakdowns.read_text(encoding="utf-8") if breakdowns.exists() else "", ctx.runner)
    if problems:
        return Outcome(False, lines, "\n".join(problems))
    lines.append("UK who gains, who loses: every group shown; a basic rate rise hits the upper deciles, not Scotland;"
                 " jobs by industry start at 2024's")
    return Outcome(True, lines)


UK = ["--scenario=models/uk/scenarios/2025.toml"]
# Stage S38: the more-questions deck at rest. These checks play months to see something else (a
# scandal, a bill, a report, a key) and were written when months passed with no question; the deck
# now puts one most months. events_check, full_term and the tour play it.
REST = ["--params=events_pace_first=0,events_pace_step=0"]
RESTED = {"situations_check", "dilemma_check", "bill_vote", "people_check", "feel_check", "bills_doing_check",
          "keyboard_check", "reader_check", "state_check", "cabinet_check", "party_check"}


def all_checks() -> list[tuple[str, object]]:
    """(name, check) in the order they are reported. perf_check is last and runs alone."""
    checks: list[tuple[str, object]] = [
        ("scripted_run", compared("scripted_run", [])),
        ("ui_run", compared("ui_run", ["--scenario=models/toy/scenarios/baseline.toml"])),
        ("reload_run", reload_check),
        # Stage S7.3: a recession brought on, announced and shown.
        ("situations_check", plain("situations_check", UK + REST)),
        # Stage S9.1: a dilemma asked, waited for and answered (Valmora's dock strike mod).
        ("dilemma_check", plain("dilemma_check", ["--scenario=models/valmora/scenarios/dock_strike.toml", *REST])),
        # Stage S10.5: a lag in the catalogue, the icon web and Why (Valmora's year-on-year mod).
        ("lag_check", plain("lag_check", ["--scenario=models/valmora/scenarios/year_on_year.toml"])),
        ("language_check", language_check),
        # Stage S7.1: the start screen, with the example mod chosen.
        ("start_screen", plain("start_screen", [])),
        # Stage S43.2: each side of the 2017 Parliament picked from the list and started.
        ("start_screen 2017_conservative", plain("start_screen", ["--start=The+United+Kingdom,+2017:+Conservatives"])),
        ("start_screen 2017_labour", plain("start_screen", ["--start=The+United+Kingdom,+2017:+Labour"])),
        # Stage S43.5: and each side's other two wings, pressed on the start screen, start with their own values.
        *[(f"start_screen {name} wing {w}", plain("start_screen", [f"--start=The+United+Kingdom,+2017:+{side}", f"--wing={w}"]))
          for name, side in (("2017_conservative", "Conservatives"), ("2017_labour", "Labour")) for w in (0, 2)],
        # Stage S47: a 2017 game started by clicks and keys, its pledges made, then the board clicked.
        ("start_click_check", plain("start_click_check", [])),
        ("start_click_check 2017_labour", plain("start_click_check", ["--scenario-title=The+United+Kingdom,+2017:+Labour", "--wing=0"])),
        ("migrate_check", migration_check),
        ("second_model", plain("second_model", ["--scenario=models/mini/scenarios/island.toml"])),
        # Stage S5.4: a bill voted down by a coalition, through the interface.
        ("bill_vote", plain("bill_vote", ["--scenario=models/uk/scenarios/hung_parliament.toml", *REST])),
        # Stage S6.1: the model's chain from a lever to the poll rating, walked through the popups.
        ("web_walk", plain("web_walk", UK)),
    ]
    # Stage S5.5: the politics panel, and losing an election.
    for scenario, expect in (("2025", "office"), ("early_election", "lost"), ("early_election", "run")):
        checks.append((f"politics_check {scenario} {expect}",
                       plain("politics_check", [f"--scenario=models/uk/scenarios/{scenario}.toml", f"--expect={expect}",
                                                  *(REST if expect == "run" else [])])))
    # Stage S43.2: the 2017 Parliament from either side: the opening election won, the player's
    # party and its seats on election night, the government's parties, the new House.
    for side, own, seats, government, house in (
            ("conservative", "Conservative", 317, "Conservative and DUP", "262,317,12,0,1,35,4,10,2"),
            ("labour", "Labour", 300, "Labour, Liberal Democrats and SNP", "300,284,15,0,1,28,3,10,2")):
        checks.append((f"politics_check 2017_{side} elected",
                       plain("politics_check", [f"--scenario=models/uk2017/scenarios/2017_{side}.toml", "--expect=elected",
                                                  f"--own={own}", f"--seats={seats}", f"--government={government}",
                                                  f"--house={house}"])))
    # Stage S43.2: a bill carried in the 2017 Parliament on each side, with its partners' votes.
    for side, bill, ayes, partners in (("conservative", "basic_rate:19", 327, "DUP"),
                                       ("labour", "basic_rate:21", 332, "SNP")):
        checks.append((f"bill_vote 2017_{side}",
                       plain("bill_vote", [f"--scenario=models/uk2017/scenarios/2017_{side}.toml", f"--bill={bill}",
                                           f"--ayes={ayes}", f"--with={partners}"])))
    # Stage S13.2 to S13.5: the board; political capital; looking ahead; the people; real policies,
    # introduced and repealed. A full term played as a player would, with a save and a load on the way.
    for script in ("board_check", "capital_check", "forecast_check", "people_check", "policies_check", "add_search_check",
                   "full_term", "feel_check"):
        checks.append((script, plain(script, UK + (REST if script in RESTED else []))))
    # Stage S17.1: contrast measured; every fold of every popup and sheet at two sizes; the keyboard
    # through every popup and sheet; the top bar's order of giving way. The contrast check starts
    # from the start screen, so it takes no scenario.
    for script in ("contrast_check", "folds_check", "focus_check", "bar_check"):
        checks.append((script, plain(script, [] if script == "contrast_check" else UK)))
    # Stages S18, S21, S24, S29: the map, the plates, what a month's bills did, the keyboard, what a
    # screen reader is given, and the size of text.
    for script in ("map_check", "plates_check", "bills_doing_check", "keyboard_check", "reader_check", "text_check", "state_check"):
        checks.append((script, plain(script, UK + (REST if script in RESTED else []))))
    # Stage S33: the pledges made at the start, tracked on the board, in the report and on election night.
    checks.append(("pledges_check", plain("pledges_check", UK)))
    # Stage S50: the board with 60, 100 and 140 policies in force, and each area opened by its name.
    checks.append(("board_many_check", plain("board_many_check", UK)))
    # Stage S50: the board's rules on the 2017 game's board too, at every size.
    checks.append(("board_check 2017_conservative", plain("board_check", ["--scenario=models/uk2017/scenarios/2017_conservative.toml"])))
    # Stage S50.1: and its board from the policies in force to 140, past the second policy batch, at
    # 1366x768, 1440x900 and 1920x1080 (a statistic's name may give way on a crowded board).
    checks.append(("board_many_check 2017_conservative", plain("board_many_check", [
        "--scenario=models/uk2017/scenarios/2017_conservative.toml", "--counts=0,60,67,75,80,100,140"])))
    # Stage S35: the cabinet: its sheet, a reshuffle, a policy card's cost line, the report and the strip.
    checks.append(("cabinet_check", plain("cabinet_check", UK + REST)))
    # Stage S36: the party's base: the Parliament sheet's block, rebels on a bill, the warning, the challenge.
    checks.append(("party_check", plain("party_check", UK + REST)))
    checks.append(("events_check", plain("events_check", UK)))  # stage S38
    # Stage S43.3: Brexit and the dated questions of 2017 to 2019: every question on the Conservative
    # side, the rounds of Brexit on Labour's (the other questions differ there only in the party's figure).
    # Stage S43.8: on Labour's too its supply terms, the building safety bill and the questions of the state.
    checks.append(("brexit_check 2017_conservative", plain("brexit_check", ["--scenario=models/uk2017/scenarios/2017_conservative.toml"])))
    checks.append(("brexit_check 2017_labour", plain("brexit_check", [
        "--scenario=models/uk2017/scenarios/2017_labour.toml",
        "--questions=supply_partners,talks_open,money_border,transition,building_safety,final_text,deal_vote,crossroads,deadline,"
        "future_talks,repair_talks,transition_ends,winter,rail_strikes"])))
    # Stage S43.9: the world's shocks after 2019: the start screen's tick that shifts their dates, and
    # a game walked on the Conservative side through the pandemic, the gas jump and the invasion.
    checks.append(("world_check start", plain("world_check", [])))
    checks.append(("world_check 2017_conservative", plain("world_check", ["--scenario=models/uk2017/scenarios/2017_conservative.toml"])))
    # Stage S49.7: the five National Taboos wear their mark, and a card shows the cost before the line is crossed.
    checks.append(("taboo_check 2017_conservative", plain("taboo_check", ["--scenario=models/uk2017/scenarios/2017_conservative.toml"])))
    # Stage S43.8: the 2017 game's pledges on each side: offered, made, not judged in June 2017, the
    # supply question after it, and the months on to June 2018; each sheet fits 1366x768.
    for side in ("conservative", "labour"):
        checks.append((f"pledges_2017_check 2017_{side}",
                       plain("pledges_2017_check", [f"--scenario=models/uk2017/scenarios/2017_{side}.toml"])))
    checks.append(("budget_dump", budget_check))
    # Stage S14.1: the speed budget, measured and asserted. Run last and alone.
    checks.append(("perf_check", plain("perf_check", UK)))
    return checks


def main() -> int:
    # The checks' lines hold characters a Windows console's own encoding lacks (a true minus
    # with a word joiner after it, since stage S21's "bills doing" line): say them in UTF-8,
    # and never fail a run for a character that cannot be written.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--godot", required=True, help="Godot executable (the console one on Windows)")
    parser.add_argument("--runner", type=Path, default=ROOT / "target" / "release" / EXE)
    parser.add_argument("--jobs", type=int, default=1, help="checks to run at once (perf_check always runs alone)")
    parser.add_argument("--only", default="", help="run only the checks whose names contain one of these words, comma apart")
    parser.add_argument("--timeout-scale", type=float, default=1.0, help="multiply every time limit (a busy machine)")
    parser.add_argument("--list", action="store_true", help="list the checks and stop")
    args = parser.parse_args()
    checks = all_checks()
    if args.list:
        print("\n".join(name for name, _ in checks))
        return 0
    if args.only:
        words = [w.strip() for w in args.only.split(",") if w.strip()]
        checks = [(n, c) for n, c in checks if any(w in n for w in words)]
        if not checks:
            print(f"no check matches {args.only!r}", file=sys.stderr)
            return 1

    # Stage S17.1: the spacing scale, read from the scripts' source.
    problems = check_spacing()
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1
    print("spacing: every margin and gap in client/scripts on the scale, or its reason beside it")
    # Stage S22: two rules of docs/DESIGN.md, read from the scripts' source.
    problems = check_design()
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1
    print("design: no signed figure made by hand, no blue but on a link, and no good or bad without its mark, in client/scripts, or its reason beside it")
    with tempfile.TemporaryDirectory() as folder:
        ctx = Context(args.godot, args.runner, Path(folder), args.timeout_scale)
        runner_out = Path(folder) / "runner.csv"
        runner = subprocess.run(
            [str(args.runner), "run", str(ROOT / "models" / "toy" / "scenarios" / "client_check.toml"),
             "--columns", "step,hash", "--out", str(runner_out)],
            capture_output=True, encoding="utf-8", timeout=600)
        if runner.returncode != 0:
            print(runner.stderr.strip(), file=sys.stderr)
            return 1
        ctx.theirs = runner_out.read_text().splitlines()
        return run_checks(ctx, checks, max(1, args.jobs))


def run_checks(ctx: Context, checks: list[tuple[str, object]], jobs: int) -> int:
    stop = threading.Event()
    results: dict[str, tuple[Outcome | None, float]] = {}

    def one(item):
        name, check = item
        if stop.is_set():
            return name, None, 0.0
        began = time.monotonic()
        try:
            outcome = check(ctx)
        except Exception as error:  # a fault in the check's own code is a failure, not a crash
            outcome = Outcome(False, [], f"{name}: {type(error).__name__}: {error}")
        if not outcome.ok:
            stop.set()
        return name, outcome, time.monotonic() - began

    def report(name, outcome, seconds):
        results[name] = (outcome, seconds)
        if outcome is None:
            return
        for line in outcome.lines:
            print(line)
        if not outcome.ok:
            print(outcome.detail, file=sys.stderr)
        print(f"{'ok' if outcome.ok else 'FAILED'}: {name} ({seconds:.1f} s)", flush=True)

    parallel = [item for item in checks if item[0] != "perf_check"]
    alone = [item for item in checks if item[0] == "perf_check"]
    began = time.monotonic()
    if jobs == 1:
        for item in parallel:
            report(*one(item))
    else:
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            for future in [pool.submit(one, item) for item in parallel]:
                report(*future.result())  # in the order the checks are listed
    for item in alone:
        report(*one(item))
    print("\ncheck                                     seconds  result")
    for name, _ in checks:
        outcome, seconds = results.get(name, (None, 0.0))
        word = "skipped" if outcome is None else ("ok" if outcome.ok else "FAILED")
        print(f"{name:<40} {seconds:8.1f}  {word}")
    print(f"{'all, wall time':<40} {time.monotonic() - began:8.1f}  (sum of checks {sum(s for _, s in results.values()):.1f})")
    return 0 if all(o is not None and o.ok for o, _ in results.values()) and len(results) == len(checks) else 1


def check_design() -> list[str]:
    """Stage S22: two of the rules of docs/DESIGN.md that a reading of the source can hold.
    Rule 5: every figure goes through format.gd, so a script that puts a sign on a number
    itself is a fault unless its line says "by hand:" and why. Rule 11: blue text is a link,
    so a script that sets blue on a control's words is a fault unless its line says "a link:"
    and what it opens (palette.gd, where the Link styles are made, is not read).
    Stage S25: rules 10, 17 and 23: good and bad are set with their mark, by Palette.verdict
    or Palette.draw_verdict alone, so a script that names Palette.GOOD or Palette.BAD itself
    is a fault unless its line says "said without colour:" and what says it, or "not a
    verdict:" and what it is (palette.gd and contrast.gd, which make and measure them, are
    not read)."""
    scripts = ROOT / "client" / "scripts"
    by_hand = re.compile(r'"%\+|"\+%|"[−-]%|\("\+" if |"\+" \+ |"−" \+ ')
    blue = re.compile(r'font(_\w+)?_color"\s*,\s*Palette\.(BLUE|ACCENT)\b')
    verdict = re.compile(r"Palette\.(GOOD|BAD)\b")
    faults = []
    for path in sorted(scripts.glob("*.gd")):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("#", 1)[0]
            if path.name != "format.gd" and by_hand.search(code) and "by hand:" not in line:
                faults.append(f"{path.name}:{number}: a signed figure made by hand (docs/DESIGN.md, rule 5): {line.strip()[:90]}")
            if path.name != "palette.gd" and blue.search(code) and "a link:" not in line:
                faults.append(f"{path.name}:{number}: blue on what is not said to be a link (docs/DESIGN.md, rule 11): {line.strip()[:90]}")
            if path.name not in ("palette.gd", "contrast.gd") and verdict.search(code) \
                    and "said without colour:" not in line and "not a verdict:" not in line:
                faults.append(f"{path.name}:{number}: good or bad set as a colour outside Palette.verdict (docs/DESIGN.md, rules 10 and 17): {line.strip()[:90]}")
    return faults


def check_spacing() -> list[str]:
    """Stage S17.1: every margin, and every gap between one thing and the next, that the
    client's scripts set is nought or on the scale named once in palette.gd (`SPACE`), or
    has "off the scale:" and the reason on its line. Read from the source, so it holds for
    screens no check opens: container separations and margins, style boxes' content margins,
    and the margins handed to the palette's own box makers."""
    scripts = ROOT / "client" / "scripts"
    named = re.search(r"^const SPACE := \[([^\]]+)\]", (scripts / "palette.gd").read_text(encoding="utf-8"), re.M)
    if not named:
        return ["spacing: palette.gd names no scale (const SPACE)"]
    scale = {0.0} | {float(n) for n in named.group(1).split(",")}
    number = r"(-?\d+(?:\.\d+)?)\s*[,)]"
    plain = [re.compile(pattern) for pattern in (
        r'add_theme_constant_override\(\s*"(?:h_|v_)?separation"\s*,\s*' + number,
        r'add_theme_constant_override\(\s*"margin_(?:left|right|top|bottom)"\s*,\s*' + number,
        r'add_theme_constant_override\(\s*"margin_"\s*\+\s*\w+\s*,\s*' + number,
        r'set_constant\(\s*"(?:h_|v_)?separation"\s*,\s*"[^"]+"\s*,\s*' + number,
        r"content_margin_(?:left|right|top|bottom)\s*=\s*(-?\d+(?:\.\d+)?)\s*(?:#|$)",
        r"set_content_margin_all\(\s*" + number,
    )]
    # The palette's box makers: which of their arguments are margins.
    makers = {"_flat": (3, 4), "_empty": (0, 1), "card": (0,), "panel_style": (2,), "chosen_row": (0, 1)}
    call = re.compile(r"(?:(?<![\w.])|(?<=Palette\.))(" + "|".join(makers) + r")\(")
    problems = []
    for path in sorted(scripts.glob("*.gd")):
        for line_number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if "off the scale:" in line or line.lstrip().startswith(("#", "static func ", "func ")):
                continue
            found = [float(m.group(1)) for pattern in plain for m in pattern.finditer(line)]
            for m in call.finditer(line):
                arguments, depth, start = [], 0, m.end()
                for at in range(m.end(), len(line)):
                    if line[at] in "([":
                        depth += 1
                    elif line[at] in ")]":
                        if depth == 0:
                            arguments.append(line[start:at].strip())
                            break
                        depth -= 1
                    elif line[at] == "," and depth == 0:
                        arguments.append(line[start:at].strip())
                        start = at + 1
                for index in makers[m.group(1)]:
                    if index < len(arguments) and re.fullmatch(r"-?\d+(?:\.\d+)?", arguments[index]):
                        found.append(float(arguments[index]))
            for value in found:
                if value not in scale:
                    problems.append(f"spacing: client/scripts/{path.name}:{line_number}: {value:g} is off the scale "
                                    f"{sorted(int(n) for n in scale)}: {line.strip()[:90]}")
    return problems


def check_migration(ctx: Context, folder: Path) -> tuple[str, list[str]]:
    """Saves a game on a copy of Valmora, changes its files (a new state, a narrower range
    for the basic rate), and loads the save: res://tests/migrate_check.gd checks the rest.
    Returns the fault ("" if none) and the lines to report."""
    copy = folder / "valmora_migrate"
    shutil.copytree(ROOT / "models" / "valmora", copy)
    save = folder / "migrate.psave"
    scenario = copy / "scenarios" / "term.toml"
    lines = []
    for phase in ("save", "load"):
        if phase == "load":
            economy = copy / "economy.toml"
            text = economy.read_text(encoding="utf-8")
            old = '[lever.basic_rate]\nlabel = "Basic income tax rate"\ntype = "real"\nunit = "1"\ndefault = 0.20\nrange = [0, 1]'
            if text.count(old) != 1:
                return "migration check: the basic rate's range is not where expected in Valmora", lines
            text = text.replace(old, old.replace("range = [0, 1]", "range = [0, 0.25]"))
            text += ('\n[state.months_run]\nlabel = "Months run"\ntype = "int"\nunit = "1"\nphase = "labour"\n'
                     'initial = 0\nnext = "months_run + 1"\n')
            economy.write_text(text, encoding="utf-8", newline="\n")
        run = ctx.run("res://tests/migrate_check.gd", [f"--scenario={scenario}", f"--save={save}", f"--phase={phase}"], "migrate_check")
        if run.problem:
            return failure(run, f"res://tests/migrate_check.gd ({phase})").detail, lines
        lines.append(last_line(run))
    return "", lines


# Budget screen label -> the 2024 figures (columns of models/uk/data/annual.csv, £ million)
# whose sum it should show; a leading "-" subtracts.
UK_BUDGET = {
    "Income tax": ["income_tax"],
    "National Insurance": ["social_contributions"],
    "Council tax": ["council_tax"],
    "VAT": ["vat"],
    "Corporation tax": ["corporation_tax"],
    "Other taxes on production": ["taxes_on_production", "-vat"],
    "revenue": ["ps_current_receipts"],
    "Public sector pay": ["cg_staff_costs", "lg_staff_costs"],
    "Social benefits": ["ps_social_benefits"],
    "Public purchases": ["cg_procurement", "lg_procurement"],
    "Public investment": ["ps_depreciation", "-ps_net_investment"],
    "Subsidies": ["ps_subsidies"],
    "balance": ["ps_net_borrowing"],
}
UK_INTEREST = ("Debt interest to UK holders", "Debt interest to holders abroad")


def parse_money(text: str) -> float:
    """'£310.70bn' or '−£148.56bn' (with a true minus sign) -> pounds."""
    sign = -1.0 if text.startswith(("-", "\u2212")) else 1.0
    number = text.lstrip("+-\u2212\u2060").lstrip("£").replace(",", "")
    for suffix, size in (("tn", 1e12), ("bn", 1e9), ("m", 1e6)):
        if number.endswith(suffix):
            return sign * float(number[: -len(suffix)]) * size
    return sign * float(number)


def compare_uk_budget(text: str) -> list[str]:
    import csv
    rows = list(csv.DictReader(text.splitlines()))
    shown = {row["label"]: parse_money(row["text"]) for row in rows if not row["label"].startswith("headline ")}
    headline = {row["label"].removeprefix("headline "): row["text"] for row in rows if row["label"].startswith("headline ")}
    with open(ROOT / "models" / "uk" / "data" / "annual.csv", newline="", encoding="utf-8") as handle:
        year = next(row for row in csv.DictReader(handle) if row["period"] == "2024")

    def published(columns):
        return sum((-1 if c.startswith("-") else 1) * float(year[c.lstrip("-")]) for c in columns) * 1e6

    problems = []
    # Stage S9.0: the NHS waiting list shows whole, as the runner has it (on the board since S13.2).
    out = subprocess.run([str(ROOT / "target" / "release" / EXE), "run", str(ROOT / "models" / "uk" / "scenarios" / "2025.toml"),
                          "--steps", "1", "--columns", "waiting_list"], capture_output=True, encoding="utf-8", timeout=600)
    want = int(out.stdout.splitlines()[1]) if out.returncode == 0 else None
    got = headline.get("waiting_list")
    if want is None or got is None or got.replace(",", "") != str(want):
        problems.append(f"UK board: the waiting list shows {got}, the runner has {want}")
    checks = [(label, shown.get(label), published(columns)) for label, columns in UK_BUDGET.items()]
    interest = [shown.get(label) for label in UK_INTEREST]
    checks.append(("Debt interest", None if None in interest else sum(interest), published(["ps_interest"])))
    for label, got, want in checks:
        # Totals are shown to three figures (£1.12tn), so they get the rounding as slack.
        slack = 0.01 if abs(want) < 1e12 else 0.006
        if got is None:
            problems.append(f"UK budget: no line {label!r} on the screen")
        elif abs(got / want - 1) > slack:
            problems.append(f"UK budget: {label} shows {got / 1e9:,.2f}bn, 2024 was {want / 1e9:,.2f}bn")
    return problems


# Breakdown on the "who gains, who loses" panel -> the groups it must show, in order.
UK_GROUPS = {
    "By income decile": ["Poorest tenth", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth",
                         "Richest tenth"],
    "By household type": ["One adult under 65", "One adult 65 or over", "Unrelated adults", "Couple, no children",
                          "Couple, one or two children", "Couple, three or more children", "Couple with grown-up children",
                          "Lone parent", "Lone parent with grown-up children", "Two or more families"],
    "By region": ["North East", "North West", "Yorkshire and The Humber", "East Midlands", "West Midlands",
                  "East of England", "London", "South East", "South West", "Wales", "Scotland", "Northern Ireland"],
}
# Stage S6.4: jobs and pay by industry, each with its own national line.
UK_INDUSTRIES = ["Agriculture, forestry and fishing", "Mining, energy, water and waste", "Manufacturing",
                 "Construction", "Wholesale and retail trade", "Transport and storage", "Accommodation and food",
                 "Information and communication", "Finance and insurance", "Real estate",
                 "Professional and support services", "Public administration and defence", "Education",
                 "Health and social work", "Arts, recreation and other services"]
UK_INDUSTRY_BREAKDOWNS = {"Jobs, by industry": "Workforce jobs",
                          "Pay per employee job, by industry": "Pay per employee job"}
# Stage S8.1: service levels and spending by function.
UK_FUNCTIONS = ["Health", "Education", "Defence", "Police, courts and prisons", "Transport", "Social care",
                "Environment and housing", "Culture, sport and recreation", "Government and the economy"]
UK_FUNCTION_BREAKDOWNS = {"Service level, by function": "Service level, all public services",
                          "Spending, by function": "Public services"}


def check_uk_breakdowns(text: str, runner: Path) -> list[str]:
    """The panel after month 1, and after month 2 with the basic rate (rest of the UK) one
    point higher: every group shown; the all-households line equal to the runner's average;
    the rise taking most from the upper deciles and nothing from Scotland."""
    import csv
    rows = list(csv.DictReader(text.splitlines(), delimiter="\t"))
    problems = []
    for month in ("1", "2"):
        expected = {b: g + ["All households"] for b, g in UK_GROUPS.items()}
        expected.update({b: UK_INDUSTRIES + [total] for b, total in UK_INDUSTRY_BREAKDOWNS.items()})
        expected.update({b: UK_FUNCTIONS + [total] for b, total in UK_FUNCTION_BREAKDOWNS.items()})
        for breakdown, groups in expected.items():
            shown = [r["group"] for r in rows if r["month"] == month and r["breakdown"] == breakdown]
            if shown != groups:
                problems.append(f"UK breakdowns: month {month}, {breakdown} shows {shown}")
    if problems:
        return problems
    line = {(r["month"], r["breakdown"], r["group"]): r for r in rows}
    out = subprocess.run([str(runner), "run", str(ROOT / "models" / "uk" / "scenarios" / "2025.toml"), "--steps", "1",
                          "--columns", "net_income_average"], capture_output=True, encoding="utf-8", timeout=600)
    average = float(out.stdout.splitlines()[1]) * 12 / 100  # pence a month to pounds a year
    shown = parse_money(line[("1", "By region", "All households")]["now"])
    if abs(shown - average) > 0.5:
        problems.append(f"UK breakdowns: all households show £{shown:,.0f} a year, the runner £{average:,.2f}")

    def change(breakdown: str, group: str) -> float:
        return parse_money(line[("2", breakdown, group)]["change"])

    deciles = [change("By income decile", g) for g in UK_GROUPS["By income decile"]]
    # The fifth decile up loses; each of the top three loses £100 a year more than the poorest.
    if not all(d < 0 for d in deciles[4:]) or not all(d < deciles[0] - 100 for d in deciles[7:]):
        problems.append(f"UK breakdowns: a basic rate rise should take most from the upper deciles: {deciles}")
    regions = {g: change("By region", g) for g in UK_GROUPS["By region"]}
    if not regions["Scotland"] > 0 or any(v >= 0 for g, v in regions.items() if g != "Scotland"):
        problems.append(f"UK breakdowns: the rise should fall on every region but Scotland: {regions}")
    if not change("By income decile", "All households") < 0:
        problems.append("UK breakdowns: average net income should fall")
    problems += check_uk_industries(line, runner)
    # Every service at 100% of its first month, after the first month.
    for group in UK_FUNCTIONS + ["Service level, all public services"]:
        shown = line[("1", "Service level, by function", group)]["now"]
        if shown != "100.0%":
            problems.append(f"UK service levels: {group} shows {shown} in the first month")
    return problems


def check_uk_industries(line: dict, runner: Path) -> list[str]:
    """Jobs by industry in the first month are 2024's (ONS JOBS02), and so is their total;
    pay per employee job is the runner's; after the tax rise the jobs move from the
    industries households buy from (accommodation and food) to public services (health)."""
    import csv
    problems = []
    with open(ROOT / "models" / "uk" / "data" / "industry_jobs.csv", newline="", encoding="utf-8") as handle:
        jobs = [float(r["workforce_jobs"]) * 1000 for r in csv.DictReader(handle)]
    for group, want in zip(UK_INDUSTRIES + ["Workforce jobs"], jobs + [sum(jobs)]):
        shown = parse_money(line[("1", "Jobs, by industry", group)]["now"])
        if abs(shown - want) > 0.5:  # shown to the person
            problems.append(f"UK jobs by industry: {group} shows {shown:,.0f}, 2024 had {want:,.0f}")
    out = subprocess.run([str(runner), "run", str(ROOT / "models" / "uk" / "scenarios" / "2025.toml"), "--steps", "1",
                          "--columns", "pay_per_employee_job"], capture_output=True, encoding="utf-8", timeout=600)
    pay = float(out.stdout.splitlines()[1]) * 12 / 100
    shown = parse_money(line[("1", "Pay per employee job, by industry", "Pay per employee job")]["now"])
    if abs(shown - pay) > 0.5:
        problems.append(f"UK pay by industry: all industries show £{shown:,.0f} a year, the runner £{pay:,.2f}")

    def percent(group: str) -> float:
        return float(line[("2", "Jobs, by industry", group)]["percent"].replace("\u2212", "-").replace("\u2060", "").rstrip("%"))
    if not percent("Accommodation and food") < 0 < percent("Health and social work"):
        problems.append("UK jobs by industry: after a tax rise, jobs should move from accommodation and food to health")
    return problems


if __name__ == "__main__":
    raise SystemExit(main())
