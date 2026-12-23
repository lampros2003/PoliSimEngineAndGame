"""What a bill costs in the 2017 game (tools/uk/weights.py): 3, plus the money it moves and how strongly
voters feel about it, and never more than 90. How far the slider goes does not count.

The costs are the ones the game charges, in the first month, on both sides and several seeds, with the
cabinet's ministers in place. A minister's skill moves a cost by a quarter at most, so the ranges are wide.
"""

from __future__ import annotations

import functools
import unittest

from tests.support import MODS_2017, UK, UK2017, load
from engine import Model, Simulation, load_scenario
import weights

SEEDS = (1, 2, 3)
BN = 1e9 / 12  # £1bn a year, in pounds a month

# On/off or small measures that move under about £1bn a year and that few voters fight over.
SMALL = {"energy_price_cap": 1, "bag_charge": 1, "school_breakfasts": 1, "minimum_unit_price": 1,
         "nurse_bursary": 1, "first_time_buyer_relief": 1, "help_to_buy": 0}
# Changes of £10bn a year or more, or that split the voters.
LARGE = {"spending_health": 12 * BN, "basic_rate": 0.05, "vat_rate": 0.025, "social_housing": 5e8}


def setting(model, name: str, value: float) -> float:
    """Spending and rates in LARGE are moves from the start; the rest are settings."""
    return model.symbols[name].initial + value if name in ("spending_health", "basic_rate", "vat_rate") else value


@functools.lru_cache(maxsize=None)
def costs(side: str, seed: int, changes: tuple) -> dict:
    """What each of the changes costs, asked for together in the first month."""
    path = UK2017 / "scenarios" / f"2017_{side}.toml"
    model, scenario = Model(path, mods=MODS_2017[side]), load_scenario(path)
    sim = Simulation(model, seed, scenario.preset, scenario.params, scenario.levers,
                     {0: {name: setting(model, name, value) for name, value in changes}})
    sim.step()
    return {v["lever"]: v["cost"] for v in sim.votes}


def every(changes: dict):
    for side in MODS_2017:
        for seed in SEEDS:
            yield side, seed, costs(side, seed, tuple(changes.items()))


class Costs(unittest.TestCase):
    def test_small_measures_are_cheap_and_large_ones_dear(self):
        for side, seed, got in every({**SMALL, **LARGE}):
            for name in SMALL:
                with self.subTest(side=side, seed=seed, policy=name):
                    self.assertLess(got[name], 14.0)
            for name in LARGE:
                with self.subTest(side=side, seed=seed, policy=name):
                    self.assertGreater(got[name], 15.0)
            self.assertLess(max(got[n] for n in SMALL), min(got[n] for n in LARGE), f"{side}, seed {seed}")

    def test_more_money_costs_more(self):
        for part, name in (("the NHS", "spending_health"), ("the basic rate", "basic_rate")):
            step = 6 * BN if name == "spending_health" else 0.01
            for (side, seed, less), (_, _, more) in zip(every({name: step}), every({name: 3 * step})):
                with self.subTest(part=part, side=side, seed=seed):
                    self.assertGreater(more[name], 1.5 * less[name])

    def test_no_bill_costs_less_than_the_floor_or_more_than_the_ceiling(self):
        model = load(UK2017 / "scenarios" / "2017_conservative.toml")
        ends = {}
        for name, d in weights.levers(model).items():
            low, high = d.spec["range"]
            ends[name] = high if high - d.initial >= d.initial - low else low
        # A minister's skill takes up to a quarter off the floor; nothing goes over the ceiling.
        for side, seed, got in every({k: v for k, v in ends.items() if k not in ("spending_health", "basic_rate", "vat_rate")}):
            with self.subTest(side=side, seed=seed):
                self.assertGreater(len(got), 100)
                self.assertGreaterEqual(min(got.values()), 0.7 * weights.FLOOR)
                self.assertLessEqual(max(got.values()), weights.CEILING)

    def test_a_term_pays_for_some_of_a_plan_and_not_all(self):
        # A term earns about 120 to 170 (tests/test_uk2017_balance.py's careful player). Ten changes of mixed
        # size cost more than half of that; the large ones added cost more than all of it.
        plan = {"energy_price_cap": 1, "school_breakfasts": 1, "nurse_bursary": 1, "uc_child_limit": 4,
                "sentencing": 3, "school_fees_vat": 0.2, "fuel_duty": 52.95, "winter_fuel_payment": 1,
                "personal_allowance": 12500, "spending_health": 6 * BN}
        for side, seed, got in every({**plan, "vat_rate": 0.025, "identity_cards": 1, "rail_ownership": 2,
                                      "social_housing": 5e8}):
            with self.subTest(side=side, seed=seed):
                self.assertGreater(sum(got[k] for k in plan), 60.0)
                self.assertLess(sum(got[k] for k in plan), 160.0)
                self.assertGreater(sum(got.values()), 170.0)


class Weights(unittest.TestCase):
    def test_the_table_agrees_with_the_model(self):
        """A sample measured again: within a tenth, or 1.5 points at the setting tried."""
        path = UK2017 / "scenarios" / "2017_conservative.toml"
        names = ("spending_health", "basic_rate", "energy_price_cap", "uc_child_limit", "personal_allowance",
                 "identity_cards", "corporation_tax_rate", "state_pension_age")
        table = weights.table()
        for row in weights.measure(load(path), load_scenario(path), names):
            with self.subTest(policy=row["policy"]):
                kept = table[row["policy"]]
                got = [weights.PER_BILLION * float(r["money_bn"]) + weights.PER_POINT * float(r["feeling_points"])
                       for r in (row, kept)]
                self.assertAlmostEqual(got[0], got[1], delta=max(1.5, 0.1 * got[1]),
                                       msg="run python3 tools/uk/weights.py, then calibrate.py --base-year 2017")

    def test_every_policy_is_weighed(self):
        model = load(UK2017 / "scenarios" / "2017_conservative.toml")
        self.assertEqual(set(weights.table()), set(weights.levers(model)))

    def test_only_the_2017_game_uses_the_rule(self):
        self.assertIn("bill_most", (UK2017 / "politics.toml").read_text(encoding="utf-8"))
        self.assertNotIn("bill_most", (UK / "politics.toml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
