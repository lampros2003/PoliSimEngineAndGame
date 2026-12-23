"""What the behaviour tests share: the paths, the tools on the import path, the UK models loaded
once, the published figures, and a term played with its questions answered.

Import it before `engine` or a generator: it puts tools/ and tools/uk/ on the path.
"""

from __future__ import annotations

import csv
import functools
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for _folder in (ROOT / "tools", ROOT / "tools" / "uk"):
    if str(_folder) not in sys.path:
        sys.path.insert(0, str(_folder))

from engine import load_model  # noqa: E402

UK = ROOT / "models" / "uk"
UK2017 = ROOT / "models" / "uk2017"
UK_SCENARIO = UK / "scenarios" / "2025.toml"
CONSERVATIVE = UK2017 / "scenarios" / "2017_conservative.toml"
UK_MODS = [UK / "cabinet", UK / "party", UK / "events"]
MODS_2017 = {side: [UK2017 / f"cabinet_{side}", UK2017 / "party", UK2017 / "brexit"]
             for side in ("conservative", "labour")}
BLOCS = ["centre_left", "centre_right", "liberal", "populist_right", "green", "scottish_nationalist",
         "welsh_nationalist", "northern_ireland", "other"]
MONTHS_A_YEAR = 12
PENCE_PER_MILLION = 100_000_000  # £1 million in pence


@functools.lru_cache(maxsize=None)
def load(folder: Path):
    """The model of `folder`, loaded once."""
    return load_model(folder)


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
