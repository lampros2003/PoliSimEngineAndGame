"""The UK model carried back to 2017 (docs/S43-PLAN.md, stage S43.1).

models/uk2017 is written by the same generators as models/uk, with base year 2017. Its
first month is one twelfth of the 2017 national accounts and public finances. These tests
hold it to that, check that money and gilts balance, and run 30 months with history's
policy against the outturn for 2018 and 2019 (tools/uk/hindcast.py --from-2017).
"""

from __future__ import annotations

import csv
import functools
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Simulation, load_model  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK2017 = ROOT / "models" / "uk2017"
SEED = 2017
PENCE_PER_MILLION = 100_000_000
MONTHS = 12
STEPS = 24


@functools.lru_cache(maxsize=None)
def model():
    return load_model(UK2017)


@functools.lru_cache(maxsize=None)
def run(steps: int = STEPS):
    return Simulation(model(), seed=SEED).run(steps)


@functools.lru_cache(maxsize=None)
def published(year: str = "2017") -> dict[str, float]:
    with open(ROOT / "models" / "uk" / "data" / "annual.csv", newline="", encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            if row["period"] == year:
                return {k: float(v) for k, v in row.items() if k != "period" and v != ""}
    raise KeyError(year)


def annualised(row, *names) -> float:
    return sum(row[n] for n in names) * MONTHS / PENCE_PER_MILLION


def table(name: str, folder: Path = UK2017 / "data") -> list[dict]:
    with open(folder / name, newline="", encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


class FirstMonth(unittest.TestCase):
    """The first month is one month on from the 2017 base, so flows match to half a percent."""

    def assertClose(self, got, want, tolerance=0.005, what=""):
        self.assertLess(abs(got / want - 1), tolerance, f"{what}: model {got:,.0f}, published {want:,.0f}")

    def test_national_accounts(self):
        first, p = run()[0], published()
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
        first, p = run()[0], published()
        self.assertClose(annualised(first, "public_receipts"), p["ps_current_receipts"], what="receipts")
        self.assertClose(annualised(first, "income_tax"), p["income_tax"], what="income tax")
        self.assertClose(annualised(first, "national_insurance"), p["social_contributions"], what="NICs")
        self.assertClose(annualised(first, "vat"), p["vat"], what="VAT")
        self.assertClose(annualised(first, "corporation_tax"), p["corporation_tax"], what="corporation tax")
        self.assertClose(annualised(first, "budget_balance"), p["ps_net_borrowing"], what="net borrowing")
        opening = (first["public_debt"] - first["borrowing"]) / PENCE_PER_MILLION
        self.assertClose(opening, p["ps_net_debt"] * 1000, tolerance=1e-9, what="net debt")

    def test_labour_market(self):
        first, p = run()[0], published()
        self.assertAlmostEqual(first["unemployment_rate"], p["unemployment_rate"] / 100, delta=0.0005)
        self.assertAlmostEqual(first["employment"] / 1000, p["employment"], delta=p["employment"] * 0.002)


class Accounting(unittest.TestCase):
    def test_every_instrument_nets_to_zero_on_every_step(self):
        for row in run():
            money = sum(row[k] for k in ("household_money", "firm_money", "bank_money", "government_money",
                                         "foreign_money"))
            self.assertEqual(money, 0, f"money at step {row['step']}")
            self.assertEqual(row["gilts_issued"] + row["bank_gilts"] + row["foreign_gilts"], 0)
            self.assertEqual(row["firm_loans"] + row["bank_loans"], 0)

    def test_debt_rises_by_exactly_the_deficit(self):
        rows = run()
        for before, after in zip(rows, rows[1:]):
            self.assertEqual(after["public_debt"] - before["public_debt"], -after["budget_balance"])


class Population(unittest.TestCase):
    """The people at mid-2017 (ONS's revised series), with a twelfth of that year's births and deaths."""

    def test_the_first_month_starts_from_the_published_population(self):
        cells = table("population.csv")
        self.assertEqual(run()[0]["population_total"], float(sum(int(r["people"]) for r in cells)))
        self.assertEqual(run()[0]["population_total"], 65_964_292)

    def test_the_first_months_births_and_deaths_are_a_twelfth_of_the_published_year(self):
        change = table("population_change.csv")
        first = run()[0]
        self.assertAlmostEqual(first["births_total"] * 12, sum(int(c["births"]) for c in change), delta=1)
        self.assertAlmostEqual(first["deaths_total"] * 12, sum(int(c["deaths"]) for c in change), delta=1)


class Households(unittest.TestCase):
    """The 2024 records, re-weighted to 2017's households and run under 2017-18's rules."""

    def test_the_base_month_keeps_the_base_weights(self):
        base = sum(int(r["weight"]) for r in table("households.csv", UK2017 / "households"))
        self.assertEqual(run()[0]["households_total"], base)
        self.assertLess(abs(base / 27_226_000 - 1), 0.001)

    def test_the_rules_are_2017_18s(self):
        levers = {d.name: d.spec.get("default") for d in model().symbols.values() if d.kind == "lever"}
        self.assertEqual(levers["personal_allowance"], 11500)

    def test_the_calibration_scales_are_near_one(self):
        # The households' National Insurance is scaled to the published total; a scale far
        # from one would mean the records do not fit 2017. Stage S43.7: built from ASHE 2017 the
        # records pay 0.89 of their National Insurance (0.92 carried back, 0.98 for 2024): at
        # 2017's 12% employee rate the households' pay over the threshold counts for more than
        # HMRC collected, as it does by about 4% in 2024 (salary sacrifice, part-year jobs and the
        # employment allowance are not in the rules). Held within 12%.
        params = model().symbols
        self.assertLess(abs(params["ni_scale"].spec["value"] - 1), 0.12)
        self.assertGreater(params["other_income_tax_rate"].spec["value"], 0)
        self.assertLess(params["other_income_tax_rate"].spec["value"], 0.25)


class BankRate(unittest.TestCase):
    def test_it_starts_at_a_quarter_percent_and_does_not_jump_to_the_floor(self):
        rows = run()
        self.assertAlmostEqual(rows[0]["bank_rate"], 0.0025, delta=0.0002)
        for row in rows[:6]:
            self.assertGreater(row["bank_rate"], 0.0015, f"step {row['step']}")

    def test_it_follows_history_with_no_change_of_policy(self):
        # Stage S43.6: the Bank raised Bank Rate to 0.5% in November 2017 and to 0.75% in August 2018.
        # Stage S52: those are steps 6 and 15 (step 0 is May 2017); the test read steps 4 and 13.
        # With the fall of the pound in 2016 still in prices and exports, the rule
        # gives about the same; before, the path fell to its floor within two years.
        rows = {row["step"]: row for row in run()}
        bank = {step: row["bank_rate"] for step, row in rows.items()}
        self.assertAlmostEqual(bank[6], 0.005, delta=0.0015)
        self.assertAlmostEqual(bank[15], 0.0075, delta=0.0015)
        self.assertTrue(all(0.002 < rate < 0.01 for rate in bank.values()), bank)


class History(unittest.TestCase):
    """Thirty months with history's policy (from July 2017), against 2018 and 2019."""

    def test_2018_and_2019_are_inside_the_hindcasts_bands(self):
        import hindcast

        result = hindcast.run_from_2017(UK2017)
        for year, errors in result["errors"].items():
            for what, limit in hindcast.FROM_2017_BANDS.items():
                self.assertLess(abs(errors[what]), limit, f"{year} {what}: {errors[what]:+.2f}")
        # Stage S43.6: and Bank Rate, set by the model's own rule, near history's 0.5% in November
        # 2017 and 0.75% in August 2018 (stage S52: steps 6 and 15, where it read 4 and 13).
        bank = {row["step"]: row["bank_rate"] for row in result["rows"]}
        self.assertAlmostEqual(bank[6], 0.005, delta=0.0015)
        self.assertAlmostEqual(bank[15], 0.0075, delta=0.0015)


class Reproducibility(unittest.TestCase):
    def test_matches_the_recorded_hashes(self):
        # polisim run models/uk2017/scenarios/base.toml --steps 24 --columns step,hash
        with open(UK2017 / "golden" / "base.hashes.csv", newline="", encoding="utf-8") as handle:
            golden = [row["hash"] for row in csv.DictReader(handle)]
        self.assertEqual(len(golden), STEPS)
        self.assertEqual([row["hash"] for row in run()], golden)


if __name__ == "__main__":
    unittest.main()
