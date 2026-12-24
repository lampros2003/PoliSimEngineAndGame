"""Scandals in the UK model (models/uk/scandals.toml, written by tools/uk/scandals.py).

A scandal strikes a party with seats, at most one at a time for each party. A governing
party's is a question; an opposition party's is a situation. Its fall in the party's support
fades, and it touches nothing but the polls. models/uk/scenarios/scandals.toml makes one sure
in an opposition party in the second month and one in the government in the fourth.
"""

from __future__ import annotations

import unittest

from tests.support import BLOCS, ROOT, played
from engine import Simulation, from_scenario, load_scenario

SCENARIOS = ROOT / "models" / "uk" / "scenarios"
ECONOMY = ["gdp", "unemployment_rate", "consumer_inflation_annual", "budget_balance", "debt_to_gdp", "median_income"]
NONE = {"scandal_sure_opposition_month": -1, "scandal_sure_government_month": -1}


def run(params: dict | None = None, months: int = 12, answer: int | None = None, grows: int | None = None,
        name: str = "scandals.toml", seed: int | None = None):
    """The scenario run month by month, each question answered (a scandal's with `answer` and
    the scandal that grows with `grows`, every other with its first answer). Returns the rows
    and each month's voting intention by party."""
    scenario = load_scenario(SCENARIOS / name)
    sim = Simulation(scenario.model, scenario.seed if seed is None else seed, scenario.preset,
                     {**scenario.params, **(params or {})}, scenario.levers)
    rows, intention = [], []
    for row, _ in played(sim, months, lambda row, d, n: (grows if d == "scandal_grows" else answer if d.startswith("scandal") else 1) or 1):
        rows.append(row)
        intention.append(sim.column("vote_intention"))
    return rows, intention


class Chance(unittest.TestCase):
    def test_a_term_sees_a_few_scandals_in_government_and_in_opposition(self):
        """Over ten five-year games (questions left unanswered), the government's scandals
        average one to three and the opposition's two to three and a half."""
        scenario = load_scenario(SCENARIOS / "2025.toml")
        government = opposition = 0
        games = 10
        for seed in range(games):
            sim = Simulation(scenario.model, seed, scenario.preset, scenario.params, scenario.levers)
            rows = sim.run(60)
            government += sum(r["scandal_government_now"] for r in rows)
            opposition += sum(r["scandal_opposition_now"] for r in rows)
            self.assertFalse(any(r["scandal_government_now"] or r["scandal_opposition_now"] for r in rows[:5]),
                             "none before the sixth month")
        self.assertTrue(1.0 <= government / games <= 3.0, government / games)
        self.assertTrue(2.0 <= opposition / games <= 3.5, opposition / games)

    def test_a_run_ahead_gives_no_scandal_away(self):
        """What the 2017 game shows of the next election is the game run on to it with
        `look_ahead` set. Over a term, on both sides and many seeds, no scandal strikes in it,
        while the games themselves have them."""
        for side in ("conservative", "labour"):
            scenario = load_scenario(ROOT / "models" / "uk2017" / "scenarios" / f"2017_{side}.toml")
            struck = {False: 0, True: 0}
            for seed in range(8):
                for ahead in struck:
                    sim = Simulation(scenario.model, seed, scenario.preset, {**scenario.params, "look_ahead": ahead}, scenario.levers)
                    struck[ahead] += sum(r["scandal_opposition_now"] + r["scandal_government_now"] for r in sim.run(60))
            self.assertEqual(struck[True], 0, side)
            self.assertGreater(struck[False], 8, side)

    def test_the_governments_chance_rises_with_years_in_office(self):
        rows = from_scenario(load_scenario(SCENARIOS / "2025.toml")).run(60)
        odds = [r["scandal_government_odds"] for r in rows]
        # The sixth month: eleven months in office (the government took office in July 2024).
        self.assertAlmostEqual(odds[5], 0.025 + 0.005 * 11 / 12.0, places=12)
        self.assertAlmostEqual(odds[59], 0.025 + 0.005 * 65 / 12.0, places=12)
        self.assertTrue(all(b >= a for a, b in zip(odds[5:], odds[6:])))

    def test_no_party_has_two_scandals_at_once(self):
        scenario = load_scenario(SCENARIOS / "2025.toml")
        sim = Simulation(scenario.model, 3, scenario.preset,
                         {**scenario.params, "scandal_odds_government": 0.6, "scandal_odds_opposition": 0.9},
                         scenario.levers)
        running = [0] * len(BLOCS)
        struck = 0
        for _ in range(30):
            sim.step()
            strikes = sim.column("scandal_strikes")
            for b, hit in enumerate(strikes):
                if hit:
                    struck += 1
                    self.assertEqual(running[b], 0, BLOCS[b])
            self.assertLessEqual(sum(strikes), 2)  # one in government and one in opposition at most
            self.assertFalse(strikes[7] or strikes[8], "the Northern Ireland parties and the others are not one party")
            running = sim.column("scandal_running")
        self.assertGreater(struck, 10)


class Opposition(unittest.TestCase):
    def setUp(self):
        self.rows, self.intention = run(months=12)
        self.control, self.control_intention = run(NONE, months=12)

    def test_it_moves_only_that_partys_support_and_is_news(self):
        rows, control = self.rows, self.control
        self.assertTrue(rows[2]["scandal_liberal"])
        self.assertFalse(rows[1]["scandal_liberal"])
        self.assertFalse(any(r["scandal_liberal"] for r in control))
        # The month it starts: the economy as it would have been, the Liberals lower, the
        # others no lower.
        for name in ECONOMY:
            self.assertEqual(rows[2][name], control[2][name], name)
        now, was = self.intention[2], self.control_intention[2]
        liberal = BLOCS.index("liberal")
        self.assertLess(now[liberal] - was[liberal], -0.005)
        for b in range(len(BLOCS)):
            if b != liberal:
                self.assertGreaterEqual(now[b], was[b] - 1e-12, BLOCS[b])
        self.assertGreater(rows[2]["own_support"], control[2]["own_support"])

    def test_it_fades_and_ends_after_eight_months(self):
        liberal = BLOCS.index("liberal")
        falls = [self.intention[t][liberal] - self.control_intention[t][liberal] for t in range(12)]
        self.assertTrue(all(f < -0.015 for f in falls[2:5]), falls)  # whole for its first three months
        self.assertTrue(falls[4] < falls[5] < falls[6] < falls[9] < 0.0)
        self.assertTrue(self.rows[9]["scandal_liberal"])
        self.assertFalse(self.rows[10]["scandal_liberal"])
        self.assertAlmostEqual(falls[10], 0.0, places=12)
        self.assertAlmostEqual(falls[11], 0.0, places=12)


class Government(unittest.TestCase):
    """The scandal in the government in the fourth month: a question, answered in the fifth."""

    @classmethod
    def setUpClass(cls):
        quiet = {"scandal_grows_odds": 0.0, "scandal_sure_opposition_month": -1}
        cls.control, _ = run({**quiet, "scandal_sure_government_month": -1}, months=14)
        cls.answers = {k: run(quiet, months=14, answer=k)[0] for k in (1, 2, 3)}
        sure = {"scandal_grows_odds": 1.0, "scandal_sure_opposition_month": -1}
        cls.grown = {k: run(sure, months=14, answer=2, grows=k)[0] for k in (1, 2)}

    def fall(self, rows, t):
        return rows[t]["own_support"] - self.control[t]["own_support"]

    def test_it_is_a_question(self):
        rows = self.answers[1]
        opened = [d for d, v in rows[3].items() if d.startswith("scandal") and d.endswith("_open") and v]
        self.assertEqual(len(opened), 1)
        self.assertFalse(any(d.endswith("_open") and d.startswith("scandal") and v for d, v in rows[2].items()))

    def test_each_answer_costs_something_different(self):
        sack, stand, inquiry = self.answers[1], self.answers[2], self.answers[3]
        # Sacking: a small fall at once, fading over four months, and 8 political capital.
        self.assertLess(self.fall(sack, 4), -0.01)
        self.assertGreater(self.fall(sack, 4), -0.025)
        self.assertGreater(self.fall(sack, 6), self.fall(sack, 4))
        self.assertAlmostEqual(self.fall(sack, 8), 0.0, places=9)
        self.assertAlmostEqual(sack[4]["capital_earned"] - self.control[4]["capital_earned"], -8.0, delta=0.5)
        # Standing by: nothing now (more did not come out here), and no capital. (A fall in the
        # polls earns a little less capital, a fraction of a point.)
        self.assertGreater(self.fall(stand, 4), -0.002)
        self.assertAlmostEqual(stand[4]["capital_earned"], self.control[4]["capital_earned"], delta=0.05)
        # An inquiry: a larger fall that lasts six months, then ends; no capital.
        self.assertLess(self.fall(inquiry, 4), self.fall(sack, 4))
        self.assertLess(self.fall(inquiry, 9), -0.015)
        self.assertAlmostEqual(self.fall(inquiry, 10), 0.0, places=9)
        self.assertGreater(inquiry[4]["capital_earned"] - self.control[4]["capital_earned"], -1.0)

    def test_standing_by_is_a_risk_when_more_comes_out(self):
        let_go, firm = self.grown[1], self.grown[2]
        opened = [t for t, r in enumerate(let_go) if r["scandal_grows_open"]]
        self.assertEqual(opened[0], 5)  # the first month after the answer
        sack = self.answers[1]
        # Letting them go later costs more than sacking at once; standing firm costs most, but
        # under five points and for under a year.
        self.assertLess(self.fall(let_go, 6), self.fall(sack, 4))
        self.assertLess(self.fall(firm, 6), self.fall(let_go, 6))
        self.assertGreater(self.fall(firm, 6), -0.05)
        self.assertLess(let_go[6]["capital_earned"] - self.control[6]["capital_earned"], -7.5)
        self.assertGreater(self.fall(firm, 13), self.fall(firm, 6))


if __name__ == "__main__":
    unittest.main()
