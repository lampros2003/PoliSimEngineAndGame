"""The 2017 game with nothing changed: figures a reader of the news would know move as they were published
from 2017 to 2019 (tools/uk/years/2017.toml and tools/uk/new_policies.py name the sources). The pandemic is off.
The deficit does not melt away, and Bank Rate stands at quarter points, on both sides.

Ranges, on several seeds: close and sensible, not the last decimal. Also: a tax cut for most earners is liked,
new money for services does not make growth jump, and Bank Rate answers it by no more than published rules say.
"""

from __future__ import annotations

import functools
import statistics
import unittest

from tests.support import CONSERVATIVE, MODS_2017, SIDES_2017, load, load_scenario, opened, played
from engine import Simulation, run_side_by_side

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
# The deficit in the years from June to May, £ billion, lowest and highest: £56bn in 2017, £51bn in 2018 and £50bn
# in 2019 (ONS, public sector net borrowing; models/uk/data/annual.csv). Then on the same course. Those are calendar
# years. By financial year it was £61bn, £44bn and £59bn, and the last holds £13.6bn of the pandemic, which the game
# does not have (OBR, Forecast evaluation report, January 2021, table 3.1): about £45bn without it.
DEFICIT = [(1, 48, 60), (13, 43, 57), (25, 40, 60), (37, 33, 65), (49, 30, 70)]
# A game that leaves with no deal borrows more after it: up to £33.8bn a year against a deal (OBR, Fiscal risks
# report, July 2019, table 10.12; read).
NO_DEAL_MOST = 33.8


@functools.lru_cache(maxsize=None)
def terms(seeds: tuple, months: int, change: tuple, answer: int | None) -> dict[int, list[dict]]:
    """For each seed, a term with nothing changed, or with `change` made for nothing, after the election of June 2017."""
    scenario, commands = load_scenario(CONSERVATIVE), {3: dict(change)} if change else {}
    params = scenario.params | ({"capital_bill": 0.0, "capital_swing": 0.0} if change else {})

    def play(model, seed: int) -> list[dict]:
        known = {k: v for k, v in params.items() if k in model.symbols}
        levers = {k: v for k, v in scenario.levers.items() if k in model.symbols}
        return [row for row, _ in played(Simulation(model, seed, scenario.preset, known, levers, commands), months, answer)]
    return dict(zip(seeds, run_side_by_side(CONSERVATIVE, seeds, play)))


def term(seed: int, months: int = END + 1, change: tuple = (), answer: int | None = 1) -> list[dict]:
    if not change and answer == 1:  # the whole term is played for other tests anyway
        return terms(SEEDS, END + 1, change, answer)[seed][:months]
    return terms(SEEDS, months, change, answer)[seed]


@functools.lru_cache(maxsize=None)
def sides(name: str) -> list[list[dict]]:
    """For each seed, a full game of a side's middle wing with nothing changed and each question given its first answer."""
    path = SIDES_2017[name]
    return run_side_by_side(path, SEEDS, lambda model, seed: [
        row for row, _ in played(opened(load_scenario(path), model, seed), END + 1)], mods=MODS_2017[name])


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
        base, moved = term(1), terms((1,), END + 1, change, 1)[1]
        self.assertLess(moved[END]["smoking_prevalence"], base[END]["smoking_prevalence"] - 0.002)
        self.assertGreater(moved[END]["prison_population"], base[END]["prison_population"] * 1.04)
        self.assertGreater(moved[END]["prison_cost_change"], 0)


class BothSides(unittest.TestCase):
    def each(self):
        for name in MODS_2017:
            for seed, rows in zip(SEEDS, sides(name)):
                with self.subTest(side=name, seed=seed):
                    yield rows

    def test_the_deficit_does_not_melt_away(self):
        for rows in self.each():
            for first, low, high in DEFICIT:
                left_no_deal = rows[first + 11]["events_brexit_stage"] == 2
                deficit = -sum(row["budget_balance"] for row in rows[first:first + 12]) / 1e11
                self.assertGreater(deficit, low, first)
                self.assertLess(deficit, high + (NO_DEAL_MOST if left_no_deal else 0.0), first)

    def test_bank_rate_moves_in_quarter_points_at_meetings(self):
        # The Bank's committee does not meet in January, April, July and October. The floor is 0.1%.
        for rows in self.each():
            moves = 0
            for before, row in zip(rows, rows[1:]):
                rate = row["bank_rate"] * 100
                self.assertTrue(abs(rate * 4 - round(rate * 4)) < 1e-6 or abs(rate - 0.1) < 1e-6, rate)
                if row["bank_rate"] != before["bank_rate"]:
                    moves += 1
                    self.assertNotIn(row["calendar_month"], (0, 3, 6, 9))
                    self.assertLessEqual(abs(rate - before["bank_rate"] * 100), 0.5 + 1e-6)
            self.assertIn(moves, range(2, 16))  # about one to three a year

    def test_house_prices_rise_every_year_to_2019(self):
        # 2% to 4% a year in 2017 to 2019 (Land Registry, UK House Price Index: 2.2% in the year to December
        # 2019; read), and still rising by the next election, unless the country left with no deal: they fall then
        # (OBR, Fiscal risks report, July 2019; read).
        for rows in self.each():
            for first, low in ((0, 1.02), (12, 1.01)):
                self.assertGreater(rows[first + 12]["house_prices"] / rows[first]["house_prices"], low)
                self.assertLess(rows[first + 12]["house_prices"] / rows[first]["house_prices"], 1.045)
            if rows[END]["events_brexit_stage"] == 2:
                self.assertLess(rows[END]["house_prices"], 0.97 * rows[END_2019]["house_prices"])
            else:
                self.assertGreater(rows[END]["house_prices"], rows[END_2019]["house_prices"])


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
    def moves(self, change: tuple, name: str, seed: int, answer: int | None = 1) -> list[float]:
        return [b[name] - a[name] for a, b in zip(term(seed, 24, (), answer), term(seed, 24, change, answer))]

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
        # 1.25 points of Bank Rate, so 0.15 to 0.35 here. Bank Rate itself moves in quarter points, so the size is
        # read from the rate the Bank wants. No question is answered: the answer to a winter crisis is spending too,
        # and it comes in another month when the NHS has more money. The first answers
        # stay in the range as well.
        for seed in SEEDS:
            clean = max(self.moves(nhs(6), "bank_rate_wanted", seed, None))
            answered = max(self.moves(nhs(6), "bank_rate_wanted", seed)[:16])
            with self.subTest(seed=seed):
                for most in (clean, answered):
                    self.assertGreater(most, 0.0015)
                    self.assertLess(most, 0.0035)
                self.assertLessEqual(max(self.moves(nhs(6), "bank_rate", seed)[:16]), 0.005 + 1e-9)


if __name__ == "__main__":
    unittest.main()
