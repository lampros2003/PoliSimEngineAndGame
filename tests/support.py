"""What the behaviour tests share: the paths, the tools on the import path, the UK models loaded
once, the published figures, a scenario's game opened, and a term played with its questions answered.

Import it before `engine` or a generator: it puts tools/ and tools/uk/ on the path.
"""

from __future__ import annotations

import csv
import functools
import re
import sys
from collections import deque
from collections.abc import Sequence
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for _folder in (ROOT / "tools", ROOT / "tools" / "uk"):
    if str(_folder) not in sys.path:
        sys.path.insert(0, str(_folder))

import engine  # noqa: E402
from engine import Simulation, load_model  # noqa: E402

UK = ROOT / "models" / "uk"
UK2017 = ROOT / "models" / "uk2017"
UK_SCENARIO = UK / "scenarios" / "2025.toml"
SIDES_2017 = {side: UK2017 / "scenarios" / f"2017_{side}.toml" for side in ("conservative", "labour")}
CONSERVATIVE = SIDES_2017["conservative"]
UK_MODS = [UK / "cabinet", UK / "party", UK / "events"]
MODS_2017 = {side: (UK2017 / f"cabinet_{side}", UK2017 / "party", UK2017 / "brexit")
             for side in SIDES_2017}
# Brexit's ending forced on a 2017 game: a deal at each of three places (its middle one the likeliest), no deal, or
# Brexit stopped at exit day. No deal is the one a player gets: a deal the answers passed does not count (DEAL_COUNTS in
# tools/uk/brexit.py), so the barriers are no deal's own, 10%, and business stays unsure up to exit day.
ENDINGS_2017 = {name: {"events_force_ending": force, "events_force_place": place} for name, force, place in (
    ("close", 1, 0.0), ("middle", 1, 2.0), ("trade_deal", 1, 4.0), ("no_deal", 2, -1.0), ("stay", 4, -1.0))}
BLOCS = ["centre_left", "centre_right", "liberal", "populist_right", "green", "scottish_nationalist",
         "welsh_nationalist", "northern_ireland", "other"]
MONTHS_A_YEAR = 12
PENCE_PER_MILLION = 100_000_000  # £1 million in pence


@functools.lru_cache(maxsize=None)
def load(path: Path, mods: tuple = ()):
    """The model of a folder or a scenario, with these mods, loaded once."""
    return load_model(path, mods)


@functools.lru_cache(maxsize=None)
def load_scenario(path: Path) -> engine.Scenario:
    """A scenario, loaded once: a test that changes its settings changes a copy, or passes them to `opened`."""
    return engine.load_scenario(path)


class Months(Sequence):
    """The rows of a game with these levers, played only as far as they are read, a year at a time.
    Those made together (`side_by_side`) are played together, each on one core."""

    ROWS = 97  # eight years and a month: the longest any test reads
    OPEN = 24  # the games kept open to be played on; one further back is played again if it is read on
    _open: deque = deque()

    def __init__(self, folder: Path, seed: int, levers: dict, place: int | None = None):
        self.folder, self.seed, self.levers, self.place = folder, seed, levers, place
        self.rows: list[dict] = []
        self.sim: Simulation | None = None
        self.beside = [self]

    @classmethod
    def side_by_side(cls, folder: Path, seeds, levers: dict) -> list[Months]:
        games = [cls(folder, seed, levers, place) for place, seed in enumerate(seeds)]
        for one in games:
            one.beside = games
        return games

    def play(self, months: int) -> None:
        if len(self.rows) >= months:
            return
        done = len(self.rows)
        if self.sim is None:
            done = 0
            self.sim = Simulation(load(self.folder) if self.place is None else load_beside(self.folder, self.place),
                                  seed=self.seed, levers=self.levers)
        self.rows[done:] = self.sim.run(months - done)

    def _reach(self, months: int) -> None:
        if len(self.rows) >= months:
            return
        months = min((months + 10) // 12 * 12 + 1, self.ROWS)
        for one in self.beside:
            if one not in self._open:
                self._open.append(one)
        if len(self.beside) == 1:
            self.play(months)
        else:
            with ThreadPoolExecutor(len(self.beside)) as pool:
                list(pool.map(lambda one: one.play(months), self.beside))
        while len(self._open) > self.OPEN:
            self._open.popleft().sim = None

    def __len__(self) -> int:
        return self.ROWS

    def __getitem__(self, at):
        wanted = range(self.ROWS)[at]
        if isinstance(at, slice):
            self._reach(max(wanted, default=-1) + 1)
            return [self.rows[m] for m in wanted]
        self._reach(wanted + 1)
        return self.rows[wanted]


@functools.lru_cache(maxsize=None)
def load_beside(folder: Path, place: int):
    """The model of `folder` in a process of its own on one core, one for each place side by side."""
    return load_model(folder, threads=1)


def client_constants(script: str) -> dict[str, float]:
    """The numbers a script of the client names (`const LEAST := 0.02`), so that a test that works something out as the
    client does reads its sizes from it."""
    text = (ROOT / "client" / "scripts" / script).read_text(encoding="utf-8")
    return {name: float(value) for name, value in re.findall(r"^const (\w+) := ([\d.]+)$", text, re.MULTILINE)}


def table(path: Path) -> list[dict]:
    with open(path, newline="", encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


@functools.lru_cache(maxsize=None)
def published(year: str) -> dict[str, float]:
    """A year of the national accounts and public finances (models/uk/data/annual.csv)."""
    for row in table(UK / "data" / "annual.csv"):
        if row["period"] == year:
            return {k: float(v) for k, v in row.items() if k != "period" and v != ""}
    raise KeyError(year)


def annualised(row, *names) -> float:
    """Twelve times a month's flows, in £ million a year."""
    return sum(row[n] for n in names) * MONTHS_A_YEAR / PENCE_PER_MILLION


def opened(scenario, model=None, seed: int | None = None, params: dict | None = None, levers: dict | None = None,
           commands: dict | None = None) -> Simulation:
    """A game of `scenario`, with these parameters and settings over its own; in `model`, the scenario's
    with its mods say, else in the scenario's own."""
    return Simulation(model or scenario.model, scenario.seed if seed is None else seed, scenario.preset,
                      {**scenario.params, **(params or {})}, {**scenario.levers, **(levers or {})}, commands)


def played(sim, months: int, answer=1):
    """Runs `months` months, yielding each month's row and the names of the questions it puts, and
    gives each question `answer` for the next month: an answer's number, a function of the row,
    the question's name and how many answers it has, or None to leave it. The answers go in once
    the caller has read the row."""
    options = {d["name"]: len(d["options"]) for d in sim.model.dilemmas}
    for _ in range(months):
        row = sim.step()
        put = [name for name in options if row.get(name + "_open")]
        yield row, put
        for name in put:
            given = answer(row, name, options[name]) if callable(answer) else answer
            if given is not None:
                sim.commands.setdefault(sim.steps_done, {})[name] = given


class Accounts:
    """The first month of a UK model against its base year's published figures, and its books, for
    a TestCase with `rows` (the months run) and `base` (the year). One month on from the base,
    flows match to half a percent."""

    rows: list[dict]
    base: str

    def assertClose(self, got, want, tolerance=0.005, what=""):
        self.assertLess(abs(got / want - 1), tolerance, f"{what}: model {got:,.0f}, published {want:,.0f}")

    def test_national_accounts(self):
        first, p = self.rows[0], published(self.base)
        self.assertClose(annualised(first, "gdp"), p["gdp"], what="GDP")
        self.assertClose(annualised(first, "consumption"), p["household_consumption"] + p["npish_consumption"],
                         what="consumption")
        self.assertClose(annualised(first, "wages", "public_pay"), p["compensation_of_employees"],
                         what="compensation of employees")
        self.assertClose(annualised(first, "disposable_income"), p["household_disposable_income"],
                         what="disposable income")
        self.assertClose(annualised(first, "exports"), p["exports"], what="exports")
        self.assertClose(annualised(first, "imports"), p["imports"], what="imports")

    def test_public_finances(self):
        first, p = self.rows[0], published(self.base)
        self.assertClose(annualised(first, "public_receipts"), p["ps_current_receipts"], what="receipts")
        self.assertClose(annualised(first, "income_tax"), p["income_tax"], what="income tax")
        self.assertClose(annualised(first, "national_insurance"), p["social_contributions"], what="NICs")
        self.assertClose(annualised(first, "vat"), p["vat"], what="VAT")
        self.assertClose(annualised(first, "corporation_tax"), p["corporation_tax"], what="corporation tax")
        self.assertClose(annualised(first, "budget_balance"), p["ps_net_borrowing"], what="net borrowing")
        # Debt at the end of the month, less that month's borrowing, is the base year's figure.
        opening = (first["public_debt"] - first["borrowing"]) / PENCE_PER_MILLION
        self.assertClose(opening, p["ps_net_debt"] * 1000, tolerance=1e-9, what="net debt")

    def test_labour_market(self):
        first, p = self.rows[0], published(self.base)
        self.assertAlmostEqual(first["unemployment_rate"], p["unemployment_rate"] / 100, delta=0.0005)
        self.assertAlmostEqual(first["employment"] / 1000, p["employment"], delta=p["employment"] * 0.002)

    def test_every_instrument_nets_to_zero_on_every_step(self):
        for row in self.rows:
            money = sum(row[k] for k in ("household_money", "firm_money", "bank_money", "government_money",
                                         "foreign_money"))
            self.assertEqual(money, 0, f"money at step {row['step']}")
            self.assertEqual(row["gilts_issued"] + row["bank_gilts"] + row["foreign_gilts"], 0)
            self.assertEqual(row["firm_loans"] + row["bank_loans"], 0)

    def test_debt_rises_by_exactly_the_deficit(self):
        for before, after in zip(self.rows, self.rows[1:]):
            self.assertEqual(after["public_debt"] - before["public_debt"], -after["budget_balance"],
                             f"step {after['step']}")
