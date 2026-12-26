"""The 2017 game over ten years with no policy changed: the economy settles near the figures published for the
years after 2019. There is no pandemic in it.

Each ending of Brexit is forced (`events_force_ending`), on both sides, and every question gets an answer drawn at
random, so the seeds differ. The published figures, all read (tools/uk/sources.toml):

- Unemployment: 4.0% to 4.1% in every year to 2023 with a deal, and 4.0% in the long run (Office for Budget
  Responsibility, Economic and fiscal outlook, March 2019, tables 1.1 and 3.1); 4.25% in the long run (Bank of England,
  Monetary Policy Report, January 2020, section 4).
- Inflation: 1.9% to 2.1% a year (the OBR, table 1.1).
- Bank Rate: 1.16% by early 2024, as markets had it in February 2019 (the OBR, paragraph 3.22), or 0.5% to 0.6% to
  early 2023, as they had it in January 2020 (the Bank, table 1.A).
- No deal against a deal: unemployment 0.9 points higher in 2020, 1.1 in 2021, 0.8 in 2022 and 0.3 in 2023, after an
  exit at the end of October 2019 (the OBR, Fiscal risks report, July 2019, table 10.2). The game leaves in March 2019,
  so its fourth, fifth and sixth years stand near 2021, 2022 and 2023.
"""

from __future__ import annotations

import random
import statistics
import unittest

from tests.support import ENDINGS_2017, MODS_2017, SIDES_2017, load as load_model, load_scenario, opened, played
from engine import run_side_by_side

ENDINGS = ("middle", "stay", "no_deal")
SEEDS = (1, 2, 3, 4)
YEARS = 10
SECOND_TERM = 61  # the month after the election of May 2022
# The lowest and highest a figure may stand at, in per cent: any one year from the fifth to the tenth, and the last
# three together. Stopping Brexit lifts the pound, so prices rise slowly and jobs are fewer for a few years.
# Bank Rate then stays near its floor of 0.1%, below what markets had: a known gap, so it has a band of its own.
ANY_YEAR = {"unemployment_rate": (3.6, 5.2), "consumer_inflation_annual": (0.8, 2.5), "bank_rate": (0.1, 1.9)}
LAST_YEARS = {"unemployment_rate": (3.8, 5.0), "consumer_inflation_annual": (1.7, 2.3), "bank_rate": (0.3, 1.7)}
LAST_YEARS_STAY = LAST_YEARS | {"bank_rate": (0.1, 1.7)}


def game(model, item):
    path, ending, seed = item
    draw = random.Random(seed)
    sim = opened(load_scenario(path), model, seed, ENDINGS_2017[ending])
    months = 12 * YEARS if ending != "no_deal" else 72
    return [{"asked": len(put), "governs": bool(row["player_governs"]), "trade": row["trade_balance"] / row["gdp"]} | {k: row[k] for k in ANY_YEAR}
            for row, put in played(sim, months, lambda row, name, n: draw.randint(1, n))]


def mean(rows: list[dict], name: str, first: int, last: int) -> float:
    """The average over these years of the game, the first being 1, in per cent."""
    return 100.0 * statistics.mean(row[name] for row in rows[12 * (first - 1):12 * last])


class LongRun(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.games = {}
        for side, mods in MODS_2017.items():
            path = SIDES_2017[side]
            items = [(path, ending, seed) for ending in ENDINGS for seed in SEEDS]
            for (_, ending, seed), rows in zip(items, run_side_by_side(path, items, game, mods=mods)):
                cls.games[side, ending, seed] = rows

    def test_the_economy_settles_near_the_published_long_run(self):
        for (side, ending, seed), rows in self.games.items():
            if ending == "no_deal":
                continue
            for name in ANY_YEAR:
                with self.subTest(side=side, ending=ending, seed=seed, figure=name):
                    low, high = ANY_YEAR[name]
                    for year in range(5, YEARS + 1):
                        self.assertTrue(low - 1e-9 <= mean(rows, name, year, year) <= high, (year, mean(rows, name, year, year)))
                    low, high = (LAST_YEARS_STAY if ending == "stay" else LAST_YEARS)[name]
                    last = mean(rows, name, YEARS - 2, YEARS)
                    self.assertTrue(low <= last <= high, last)

    def test_the_trade_deficit_does_not_turn_into_a_surplus(self):
        """It grows to 2020 and then stays about as it is (the OBR, March 2019, paragraph 3.87). Exports grew by 4% a year for good
        and the economy by 3%, so by 2032 the country sold £60bn a year more abroad than it bought."""
        for (side, ending, seed), rows in self.games.items():
            if ending != "no_deal":
                with self.subTest(side=side, ending=ending, seed=seed):
                    self.assertTrue(-2.5 <= mean(rows, "trade", YEARS - 2, YEARS) <= 0.5, mean(rows, "trade", YEARS - 2, YEARS))

    def test_a_second_term_still_brings_questions(self):
        """The limit on questions counts afresh every five years: counted over the whole game, it left a second
        term with one or none. At least one for each year in office here, and at most the 26 of a term."""
        asked = months = 0
        for (side, ending, seed), rows in self.games.items():
            second = [row for row in rows[SECOND_TERM:] if row["governs"]]
            with self.subTest(side=side, ending=ending, seed=seed):
                self.assertLessEqual(sum(row["asked"] for row in second), 26)
            asked += sum(row["asked"] for row in second)
            months += len(second)
        self.assertGreater(months, 120)
        self.assertGreaterEqual(asked, months / 12)

    def test_no_deal_costs_jobs_for_three_years(self):
        for side in MODS_2017:
            gaps = []
            for seed in SEEDS:
                none, deal = self.games[side, "no_deal", seed], self.games[side, "middle", seed]
                gaps.append([mean(none, "unemployment_rate", y, y) - mean(deal, "unemployment_rate", y, y) for y in (4, 5, 6)])
            with self.subTest(side=side):
                # Which questions chance brings moves one game's gap by half a point (0.28 to 1.42 over eight seeds a side).
                self.assertTrue(0.4 <= statistics.mean(statistics.mean(gap) for gap in gaps) <= 2.0, gaps)
                for gap in gaps:
                    self.assertTrue(0.25 <= statistics.mean(gap) <= 2.0, gaps)
                for year in zip(*gaps):
                    self.assertGreater(statistics.mean(year), 0.0, gaps)


class LaterTerms(unittest.TestCase):
    """Figures that went astray years after a bill, or at the second time a question came."""

    @staticmethod
    def sim(side: str, params: dict | None = None):
        path = SIDES_2017[side]
        return opened(load_scenario(path), load_model(path, MODS_2017[side]), 1, ENDINGS_2017["middle"] | (params or {}))

    def test_social_homes_do_not_end_homelessness(self):
        """Each home took the same number off for good, and fifteen years of council building left 18 households."""
        sim = self.sim("labour", {"capital_bill": 0.0, "party_rebel_share": 0.0})
        sim.commands[3] = {"council_borrowing": 1, "social_housing": 300e6}  # £3.6bn a year
        rows = [row for row, _ in played(sim, 180)]
        self.assertLess(rows[-1]["homelessness"], 0.6 * rows[0]["homelessness"])
        self.assertGreater(rows[-1]["homelessness"], 5000)

    def test_an_earlier_petrol_ban_speeds_electric_cars_from_then_on(self):
        """The share of new cars rose by 15 points in the month a ban for 2030 passed in 2023, and reaches the ban's 80% by its year."""
        sim = self.sim("conservative", {"capital_bill": 0.0, "party_rebel_share": 0.0})
        sim.commands[60] = {"petrol_ban_year": 2030}
        rows = [row for row, _ in played(sim, 156)]
        self.assertEqual(rows[70]["petrol_ban_year"], 2030)
        share = [row["ev_share"] for row in rows]
        self.assertLess(max(b - a for a, b in zip(share[12:], share[13:])), 0.012)
        self.assertAlmostEqual(share[151], 0.8, delta=0.03)

    def test_every_partys_scandal_is_a_cause_of_approval(self):
        """A Liberal Democrat scandal gave the government 0.6 points in a month, and no cause said so."""
        rows = [row for row, _ in played(self.sim("labour", {"side_swing": 0.6}), 120)]
        self.assertTrue(rows[-1]["player_governs"])
        parts = [key for key in rows[0] if key.startswith("approval_part_") and key != "approval_part_services"]
        for month in range(3, 120):
            moved = rows[month]["own_support"] - rows[month - 1]["own_support"]
            told = sum(rows[month][key] - rows[month - 1][key] for key in parts)
            with self.subTest(month=month):
                self.assertAlmostEqual(told, moved, delta=0.002)

    def test_a_pay_rise_for_the_party_outlasts_the_next_challenge(self):
        """Facing the vote at a second challenge took back the rise given at the first, and a second rise gave nothing."""
        for second, rise in ((1, 1.03 ** 2), (3, 1.03)):
            sim = self.sim("labour", {"party_level": 5.0, "party_buy_capital": 0.0})
            given = iter((1, second))
            rows = [row for row, _ in played(sim, 30, lambda row, name, n: next(given, 3) if name == "party_challenge" else 1)]
            with self.subTest(second=second):
                self.assertIsNone(next(given, None))
                self.assertAlmostEqual(rows[-1]["party_pay_award"], rise, places=9)


if __name__ == "__main__":
    unittest.main()
