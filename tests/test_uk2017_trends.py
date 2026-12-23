"""The 2017 game with nothing changed: figures a reader of the news would know move as they were published
from 2017 to 2019 (tools/uk/years/2017.toml and tools/uk/new_policies.py name the sources). The pandemic is off.

Ranges, on several seeds: close and sensible, not the last decimal. Also: a tax cut for most earners is liked,
new money for services does not make growth jump, and Bank Rate answers it by no more than published rules say.
"""

from __future__ import annotations

import functools
import statistics
import unittest

from tests.support import CONSERVATIVE, load, played
from engine import Simulation, load_scenario

SEEDS = (1, 2, 3, 4)
# Months of the game: June 2018, June 2019, December 2019 and May 2022.
A_YEAR, TWO_YEARS, END_2019, END = 13, 25, 31, 60

# The figure, the month, and the lowest and highest it may stand at.
PUBLISHED = [
    ("ev_share", A_YEAR, 0.005, 0.010),  # 0.7% of new cars in 2018 (SMMT)
    ("ev_share", END_2019, 0.012, 0.045),  # 1.6% in 2019, 6.6% in 2020
    ("ev_share", END, 0.13, 0.19),  # 11.6% in 2021, 16.6% in 2022
    ("smoking_prevalence", A_YEAR, 0.144, 0.149),  # 14.7% in 2018 (ONS)
    ("smoking_prevalence", TWO_YEARS, 0.138, 0.143),  # 14.1% in 2019
    ("alcohol_deaths", A_YEAR, 7400, 7700),  # 7,551 in 2018 (ONS)
    ("alcohol_deaths", TWO_YEARS, 7400, 7700),  # 7,565 in 2019
    ("rail_journeys", A_YEAR, 1.72e9, 1.78e9),  # 1.759bn in 2018-19 (ORR)
    ("rail_journeys", END_2019, 1.77e9, 1.85e9),  # 2.8% more again from April to December 2019
    ("prison_population", A_YEAR + 2, 82_000, 84_500),  # 83,005 in September 2018 (Ministry of Justice)
    ("prison_population", TWO_YEARS, 81_500, 84_000),  # 82,710 in June 2019
    ("households_capped", TWO_YEARS - 1, 70_000, 79_000),  # 75,000 in May 2019 (DWP)
    ("households_capped", 33, 75_000, 82_000),  # 79,000 in February 2020
    ("house_prices", END_2019, 22_800_000, 24_300_000),  # £231,800 in December 2019 (Land Registry), in pence
]


@functools.lru_cache(maxsize=None)
def term(seed: int, months: int = END + 1, change: tuple = (), answer: int = 1) -> list[dict]:
    """A term with nothing changed, or with `change` made for nothing, after the election of June 2017."""
    scenario = load_scenario(CONSERVATIVE)
    params = {k: v for k, v in scenario.params.items()}
    params |= {"capital_bill": 0.0, "capital_swing": 0.0} if change else {}
    commands = {3: dict(change)} if change else {}
    model = load(CONSERVATIVE)
    params = {k: v for k, v in params.items() if k in model.symbols}
    levers = {k: v for k, v in scenario.levers.items() if k in model.symbols}
    sim = Simulation(model, seed, scenario.preset, params, levers, commands)
    return [row for row, _ in played(sim, months, answer)]


def nhs(billion: float) -> tuple:
    return (("spending_health", load(CONSERVATIVE).symbols["spending_health"].initial + billion * 1e9 / 12),)


class Published(unittest.TestCase):
    def test_figures_move_as_published(self):
        for seed in SEEDS:
            rows = term(seed)
            for name, month, low, high in PUBLISHED:
                with self.subTest(figure=name, month=month, seed=seed):
                    self.assertGreaterEqual(rows[month][name], low)
                    self.assertLessEqual(rows[month][name], high)

    def test_the_trends_alone_move_no_money_or_health(self):
        for seed in SEEDS:
            for row in term(seed):
                self.assertEqual(row["prison_cost_change"], 0)
                self.assertAlmostEqual(row["health_demand_factor"], 1.0, delta=1e-9)

    def test_policies_still_move_the_figures(self):
        change = (("tobacco_duty", 1.5), ("sentencing", 3))
        base, moved = term(1), term(1, change=change)
        self.assertLess(moved[END]["smoking_prevalence"], base[END]["smoking_prevalence"] - 0.002)
        self.assertGreater(moved[END]["prison_population"], base[END]["prison_population"] * 1.04)
        self.assertGreater(moved[END]["prison_cost_change"], 0)


class Growth(unittest.TestCase):
    def test_growth_does_not_jump(self):
        for seed in SEEDS:
            for change in ((), nhs(6)):
                rows = term(seed, 24, change, None)  # no question answered: a pay deal is spending too
                steps = [abs(b["output_growth"] - a["output_growth"]) for a, b in zip(rows, rows[1:])]
                with self.subTest(seed=seed, change=bool(change)):
                    self.assertLess(max(steps), 0.006)
                    self.assertLess(max(r["output_growth"] for r in rows), 0.03)


class Budget(unittest.TestCase):
    def moves(self, change: tuple, name: str, seed: int) -> list[float]:
        return [b[name] - a[name] for a, b in zip(term(seed, 24), term(seed, 24, change))]

    def test_a_tax_cut_for_most_earners_is_liked(self):
        # £1,000 more personal allowance. The official poverty rate rises, as its line follows the middle income.
        # Voters judge poverty by a line that does not, and like the money in their pay.
        cut = (("personal_allowance", 12500.0),)
        liked = [statistics.mean(self.moves(cut, "own_support", seed)[4:16]) for seed in SEEDS]
        self.assertGreater(statistics.mean(liked), 0.0)
        for seed in SEEDS:
            with self.subTest(seed=seed):
                self.assertGreater(self.moves(cut, "poverty_rate", seed)[12], 0.0)
                self.assertLess(self.moves(cut, "poverty_felt", seed)[12], 0.0)

    def test_bank_rate_answers_spending_as_published_rules_say(self):
        # £6bn is about 0.3% of GDP. HM Treasury (December 2023) puts a loosening of 1% of GDP at 0.5 to
        # 1.25 points of Bank Rate, so 0.15 to 0.35 here. A little room is left for a seed's events.
        for seed in SEEDS:
            most = max(self.moves(nhs(6), "bank_rate", seed)[:16])
            with self.subTest(seed=seed):
                self.assertGreater(most, 0.0005)
                self.assertLess(most, 0.0042)


if __name__ == "__main__":
    unittest.main()
