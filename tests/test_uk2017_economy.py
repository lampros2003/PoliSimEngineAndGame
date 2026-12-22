"""Stage S49.11: how far public spending and taxes move output in the 2017 game (docs/S49-PLAN.md,
"S49.11, as built"; tools/uk/years/2017.toml).

The figures are the OBR's (Office for Budget Responsibility, Economic and fiscal outlook, box "Fiscal
multipliers"; read): £1 more a year moves output in the first year by £1.00 for capital spending,
£0.60 for day to day services and welfare, £0.35 for a cut in VAT, and £0.30 for income tax and
National Insurance, and by nothing after five years. The OBR counts a quarter of a change in day to
day spending on services as its price, so real output is held to £0.45 to £0.60 there.

Each change is made from the first month on its own. A multiplier is the change in real output over a
year of the game, at 2017 prices, over what the change itself cost in that year, before any tax comes
back, as the OBR counts it.
"""

from __future__ import annotations

import functools
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from engine import Simulation, load_model  # noqa: E402

UK2017 = Path(__file__).resolve().parents[1] / "models" / "uk2017"
YEARS = 6
SERVICES = ("public_pay", "procurement")
# A change: the levers (("x", k) scales the 2017 setting, ("+", d) adds), the rows its cost is read
# from (spending up or tax down), and the OBR's figure for the first year.
CHANGES = {
    "capital spending": ({"public_investment_bill": ("x", 1.1)}, ("public_investment",), 1.0),
    "health spending": ({"spending_health": ("x", 1.05)}, SERVICES, 0.6),
    "health cuts": ({"spending_health": ("x", 0.95)}, SERVICES, 0.6),
    "schools": ({"spending_education": ("x", 1.05)}, SERVICES, 0.6),
    "benefits": ({"benefits_bill": ("x", 1.05)}, ("benefits",), 0.6),
    "VAT": ({"vat_rate": ("+", -0.01)}, ("vat",), 0.35),
    "income tax": ({"basic_rate": ("+", -0.01)}, ("income_tax_total",), 0.3),
    "employee National Insurance": ({"ni_main_rate": ("+", -0.01)}, ("employee_ni_total",), 0.3),
}


@functools.lru_cache(maxsize=None)
def model():
    return load_model(UK2017)


@functools.lru_cache(maxsize=None)
def rows(name: str = "") -> list[dict]:
    levers = {}
    for lever, (how, value) in (CHANGES[name][0] if name else {}).items():
        start = model().symbols[lever].spec["default"]
        levers[lever] = round(start * value) if how == "x" else start + value
    return Simulation(model(), seed=2017, levers=levers).run(12 * YEARS + 1)


def multipliers(name: str) -> list[float]:
    base, moved = rows(), rows(name)
    levers, keys, _ = CHANGES[name]
    sign = 1.0 if keys[0] in ("public_investment", "benefits", *SERVICES) else -1.0
    out = []
    for y in range(YEARS):
        months = range(12 * y + 1, 12 * y + 13)
        output = sum(moved[m]["real_gdp"] - base[m]["real_gdp"] for m in months)
        cost = sum(sign * (moved[m][k] - base[m][k]) / base[m]["price_index"] for m in months for k in keys)
        out.append(output / cost)
    return out


class Multipliers(unittest.TestCase):
    def test_the_first_year_is_the_obrs(self):
        for name, (_, _, source) in CHANGES.items():
            with self.subTest(change=name):
                self.assertAlmostEqual(multipliers(name)[0], source, delta=0.2)

    def test_they_fade_over_five_years(self):
        for name in CHANGES:
            with self.subTest(change=name):
                years = multipliers(name)
                self.assertLess(abs(years[5]), 0.2, years)
                self.assertLess(abs(years[5]), abs(years[0]), years)

    def test_the_economy_is_still_where_nothing_changes(self):
        # Every term the stage added is nil in the first month, so the first month's own figures, which
        # tools/uk/calibrate.py writes into the model, are what the model gives.
        first = rows()[0]
        params = {k: s.spec["value"] for k, s in model().symbols.items() if k.endswith("_first") and "value" in s.spec}
        for name in ("disposable_income", "benefits", "gdp"):
            with self.subTest(name=name):
                self.assertAlmostEqual(params[name + "_first"] * 100 / first[name], 1.0, delta=1e-6)
        self.assertAlmostEqual(params["services_first"] * 100 / (first["public_pay"] + first["procurement"]), 1.0, delta=1e-6)
        self.assertAlmostEqual(params["public_employment_first"] / first["public_employment"], 1.0, delta=1e-9)
        self.assertAlmostEqual(first["real_gdp"] / first["gdp"], 1.0, delta=1e-3)


if __name__ == "__main__":
    unittest.main()
