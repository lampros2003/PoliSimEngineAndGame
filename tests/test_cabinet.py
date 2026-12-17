"""The cabinet (stage S35, models/uk/cabinet, a mod written by tools/uk/cabinet.py).

The tests hold the rules as built: a minister's ability scales what a bill in their areas costs;
loyalty moves with the government's policy by the minister's leaning and drifts back; a
restless minister is warned of for three months and then resigns, at a stated cost that fades;
a reshuffle costs political capital; a scandal answered by letting the minister go empties the
post; and a game without the cabinet is the game as it was.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Model, Simulation, load_scenario  # noqa: E402
from cabinet import MINISTERS, POSTS  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"
CABINET = ROOT / "models" / "uk" / "cabinet"
KEYS = [m[0] for m in MINISTERS]
CHANCELLOR = 0  # the first post; Helen Marsh holds it, ability 4, for the market


class Cabinet(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(SCENARIO)
        cls.model = Model(SCENARIO, mods=[CABINET])
        cls.symbols = cls.scenario.model.symbols

    def sim(self, commands=None, params=None, mod=True):
        s = self.scenario
        return Simulation(self.model if mod else s.model, s.seed, s.preset, {**s.params, **(params or {})},
                          s.levers, commands or {})

    def scaled(self, lever: str, by: float) -> float:
        return round(self.symbols[lever].initial * by, 2)

    def state_ward(self):
        """Bills that move policy towards the state, three months running: against the Chancellor."""
        return {1: {"spending_health": self.scaled("spending_health", 1.10), "basic_rate": 0.22},
                2: {"benefits_bill": self.scaled("benefits_bill", 1.10)},
                3: {"spending_education": self.scaled("spending_education", 1.10)}}

    # ------------------------------------------------------------------ costs

    def test_ability_scales_what_a_bill_costs(self):
        sim = self.sim({1: {"basic_rate": 0.21}})
        plain = self.sim({1: {"basic_rate": 0.21}}, mod=False)
        sim.run(2), plain.run(2)
        ours, theirs = sim.votes[0]["cost"], plain.votes[0]["cost"]
        self.assertAlmostEqual(ours, theirs * 0.9, places=9)  # a Chancellor of ability 4: a tenth less
        factors = sim.column("cabinet_able_factor")
        for (key, _, ability, _, _), factor in zip(MINISTERS, factors):
            with self.subTest(minister=key):
                self.assertAlmostEqual(factor, {1: 1.10, 2: 1.05, 3: 1.0, 4: 0.90, 5: 0.80}[ability])

    def test_an_empty_post_costs_a_quarter_more(self):
        sim = self.sim({1: {"basic_rate": 0.21}}, params={"cabinet_pick_chancellor": 0})
        plain = self.sim({1: {"basic_rate": 0.21}}, mod=False)
        sim.run(2), plain.run(2)
        self.assertAlmostEqual(sim.votes[0]["cost"], plain.votes[0]["cost"] * 1.25, places=9)

    # ------------------------------------------------------------------ loyalty

    def test_loyalty_moves_with_policy_by_leaning(self):
        moved, still = self.sim(self.state_ward()), self.sim()
        moved.run(2), still.run(2)
        after, before = moved.column("cabinet_loyalty"), still.column("cabinet_loyalty")
        for (key, _, _, side, _), a, b in zip(MINISTERS, after, before):
            with self.subTest(minister=key):
                if side == "side_state":
                    self.assertGreater(a, b + 10)
                elif side == "side_market":
                    self.assertLess(a, b - 10)
                else:
                    self.assertAlmostEqual(a, b, places=9)

    def test_loyalty_starts_near_each_ministers_level_and_differs_by_seed(self):
        one = self.sim()
        one.step()
        s = self.scenario
        two = Simulation(self.model, s.seed + 1, s.preset, s.params, s.levers, {})
        two.step()
        a, b = one.column("cabinet_loyalty"), two.column("cabinet_loyalty")
        for (key, _, _, _, level), x in zip(MINISTERS, a):
            self.assertLessEqual(abs(x - level), 10.0, key)
        self.assertNotEqual(a, b)

    def test_left_alone_loyalty_drifts_back(self):
        sim = self.sim()
        sim.step()
        start = sim.column("cabinet_loyalty")
        sim.run(36)
        for (key, _, _, _, level), x, y in zip(MINISTERS, start, sim.column("cabinet_loyalty")):
            self.assertLess(abs(y - level), max(abs(x - level) * 0.1, 0.5), key)

    # ------------------------------------------------------------------ restless, then gone

    def test_a_restless_minister_is_warned_of_then_resigns(self):
        sim = self.sim(self.state_ward())
        rows, left, holder = [], [], []
        for _ in range(10):
            rows.append(sim.step())
            left.append(sim.column("cabinet_months_left")[0])
            holder.append(sim.column("cabinet_holder")[CHANCELLOR])
        first = next(t for t in range(len(rows)) if left[t] > 0)
        self.assertEqual(left[first:first + 3], [3, 2, 1])
        gone = first + 3
        self.assertEqual(rows[gone]["cabinet_resignations"], 1)
        self.assertEqual(holder[gone - 1], 1)
        self.assertEqual(holder[gone], 0)
        self.assertEqual(rows[gone]["cabinet_factor_chancellor"], 1.25)
        self.assertTrue(sim.column("cabinet_out")[0])

    def test_a_resignation_costs_capital_and_a_fall_that_fades(self):
        sim, plain = self.sim(self.state_ward()), self.sim(self.state_ward(), mod=False)
        rows, theirs = sim.run(16), plain.run(16)
        gone = next(t for t, r in enumerate(rows) if r["cabinet_resignations"])
        self.assertAlmostEqual(rows[gone]["cabinet_reshuffle"], 10.0)
        # Ten less, and a little more for the fall in support it brings that month.
        less = theirs[gone]["capital_earned"] - rows[gone]["capital_earned"]
        self.assertTrue(10.0 <= less < 10.5, less)
        falls = [rows[gone + k]["cabinet_fall"] for k in range(7)]
        self.assertAlmostEqual(falls[0], -0.06)
        self.assertTrue(all(a < b for a, b in zip(falls, falls[1:])), falls)
        self.assertEqual(falls[6], 0.0)
        cost = (theirs[gone]["own_support"] - rows[gone]["own_support"]) * 100
        self.assertTrue(0.5 < cost < 2.5, cost)  # about a point of your party's share
        later = (theirs[gone + 8]["own_support"] - rows[gone + 8]["own_support"]) * 100
        self.assertLess(abs(later), cost / 3)

    def test_a_minister_moved_out_in_time_does_not_resign(self):
        sim = self.sim(self.state_ward())
        sim.run(4)
        sim.set_param("cabinet_pick_chancellor", KEYS.index("alan_petrie") + 1)
        rows = sim.run(8)
        self.assertEqual(sum(r["cabinet_resignations"] for r in rows), 0)

    # ------------------------------------------------------------------ reshuffles

    def test_a_reshuffle_costs_capital(self):
        sim, still = self.sim(), self.sim()
        sim.run(2), still.run(2)
        sim.set_param("cabinet_pick_chancellor", KEYS.index("alan_petrie") + 1)
        before = sim.column("cabinet_loyalty")
        row, other = sim.step(), still.step()
        self.assertAlmostEqual(row["cabinet_reshuffle"], 6.0)
        self.assertAlmostEqual(row["capital_earned"], other["capital_earned"] - 6.0, places=9)
        self.assertEqual(sim.column("cabinet_holder")[CHANCELLOR], KEYS.index("alan_petrie") + 1)
        self.assertEqual(row["cabinet_factor_chancellor"], 0.8)
        after, alone = sim.column("cabinet_loyalty"), still.column("cabinet_loyalty")
        # Dropped while loyal: Helen Marsh loses 20, the rest in post 5, Alan Petrie gains 10.
        self.assertAlmostEqual(after[0], alone[0] - 20.0, places=6)
        self.assertAlmostEqual(after[1], alone[1] - 5.0, places=6)
        self.assertAlmostEqual(after[KEYS.index("alan_petrie")], alone[KEYS.index("alan_petrie")] + 10.0, places=6)
        self.assertLess(before[0] - after[0], 30.0)
        # The month after, nothing more to pay.
        self.assertEqual(sim.step()["cabinet_reshuffle"], 0.0)

    def test_filling_an_empty_post_costs_less(self):
        sim = self.sim(params={"cabinet_pick_chancellor": 0})
        sim.run(2)
        sim.set_param("cabinet_pick_chancellor", KEYS.index("alan_petrie") + 1)
        self.assertAlmostEqual(sim.step()["cabinet_reshuffle"], 2.0)

    # ------------------------------------------------------------------ scandals

    def test_letting_a_minister_go_over_a_scandal_empties_the_post(self):
        sim = self.sim(params={"scandal_sure_government_month": 7})
        rows = sim.run(8)
        opened = [d["name"] for d in self.model.dilemmas if d["name"].startswith("scandal_") and rows[-1].get(d["name"] + "_open")]
        self.assertEqual(len(opened), 1, opened)
        post = rows[-1]["cabinet_scandal_post"]
        self.assertTrue(1 <= post <= len(POSTS))
        holder = sim.column("cabinet_holder")[post - 1]
        sim.commands[8] = {opened[0]: 1}
        sim.step()
        self.assertEqual(sim.column("cabinet_holder")[post - 1], 0)
        self.assertTrue(sim.column("cabinet_out")[holder - 1])

    # ------------------------------------------------------------------ off

    def test_with_no_changes_the_cabinet_changes_nothing_else(self):
        plain = self.sim(mod=False).run(24)
        ours = self.sim().run(24)
        for t, (a, b) in enumerate(zip(plain, ours)):
            for key, value in a.items():
                if key != "hash":
                    self.assertEqual(b[key], value, f"month {t}: {key}")


if __name__ == "__main__":
    unittest.main()
