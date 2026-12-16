"""What each law does to each group now (stage S30.3): the rows a group's card reads,
written by tools/uk/group_laws.py into models/uk/group_laws.toml and named in the 2025
scenario's [play.web] (group_laws, group_answers, group_slope)."""

from __future__ import annotations

import functools
import re
import sys
import tomllib
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Simulation, load_scenario  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK = ROOT / "models" / "uk"
SCENARIO = UK / "scenarios" / "2025.toml"
SEED = 2025


@functools.lru_cache(maxsize=None)
def scenario():
    return load_scenario(SCENARIO)


@functools.lru_cache(maxsize=None)
def web():
    return tomllib.loads(SCENARIO.read_text(encoding="utf-8"))["play"]["web"]


def run(commands: dict, steps: int, params: dict | None = None) -> Simulation:
    sc = scenario()
    sim = Simulation(sc.model, SEED, sc.preset, {**sc.params, **(params or {})}, sc.levers)
    for step, values in commands.items():
        sim.commands[step] = values
    for _ in range(steps):
        sim.step()
    return sim


def column(sim: Simulation, name: str) -> list[float]:
    return [float(x) for x in sim.column(name)]


def mean_over_groups(sim: Simulation, by_type: list[float]) -> list[float]:
    """Each group's mean, weighted by adults, of a value by voter type."""
    voters, member = column(sim, "voters"), column(sim, "group_member")
    groups = len(member) // len(voters)
    out = []
    for g in range(groups):
        weights = [voters[t] * member[t * groups + g] for t in range(len(voters))]
        out.append(sum(w * x for w, x in zip(weights, by_type)) / sum(weights))
    return out


# Several laws moved in the second month, and a question answered: the conduct scandal, sure
# to strike in month 6 with this seed, answered by standing by the minister (which costs the
# government standing with public sector workers).
MOVES = {1: {"tobacco_duty": 1.5, "basic_rate": 0.23, "fuel_duty": 0.6, "cannabis_law": 1, "winter_fuel_payment": 2,
             "sentencing": 3, "visa_threshold": 48700.0, "net_wealth_tax": 0.01, "planning_rules": 3},
         6: {"scandal_conduct": 2}}
QUESTION = {"scandal_odds_government": 0.0, "scandal_odds_per_year": 0.0, "scandal_odds_opposition": 0.0,
            "scandal_sure_government_month": 6}


@functools.lru_cache(maxsize=None)
def moved():
    return run(MOVES, 8, QUESTION)


class TheRows(unittest.TestCase):
    def test_the_scenario_names_every_law_row_by_its_board_entry(self):
        rows = re.findall(r"^\[var\.(group_law_[a-z0-9_]+)\]", (UK / "group_laws.toml").read_text(encoding="utf-8"),
                          flags=re.M)
        self.assertEqual(sorted(web()["group_laws"].values()), sorted(rows))
        keys = {p["key"]: p for a in web()["areas"] for p in a.get("policies", [])}
        for key, row in web()["group_laws"].items():
            self.assertIn(key, keys)
            self.assertEqual(row, f"group_law_{key}")
        self.assertEqual(web()["group_answers"], "group_answers")
        self.assertEqual(web()["group_slope"], "group_slope")

    def test_every_lever_with_a_standing_or_a_stance_has_a_row(self):
        import beliefs
        policies = tomllib.loads((UK / "policies.toml").read_text(encoding="utf-8"))["var"]
        levers = {p_lever: p["key"] for a in web()["areas"] for p in a.get("policies", []) for p_lever in p["levers"]}
        named = set(beliefs.STANCES)
        for name in policies:
            if name.startswith("standing_"):
                named |= {n for n in re.findall(r"[a-z_][a-z0-9_]*", policies[name]["expr"]) if n in levers}
        for lever in named:
            self.assertIn(levers[lever], web()["group_laws"], lever)

    def test_every_law_is_nil_in_the_first_month(self):
        sim = run({}, 1)
        for key, row in web()["group_laws"].items():
            self.assertTrue(all(abs(x) < 1e-15 for x in column(sim, row)), key)


class TheLawsAndAnswersAddUp(unittest.TestCase):
    def test_they_add_up_to_the_decisions_and_the_stances(self):
        sim = moved()
        laws = [column(sim, row) for row in web()["group_laws"].values()]
        total = [sum(cells) + a for cells, a in zip(zip(*laws), column(sim, "group_answers"))]
        whole = [a + b for a, b in zip(column(sim, "group_driver_standing"), column(sim, "group_driver_stances"))]
        for t, w in zip(total, whole):
            self.assertAlmostEqual(t, w, delta=1e-12)

    def test_the_laws_are_the_policies_and_the_stances_split(self):
        # Worked out here from the voter types' own rows, not from the group rows.
        sim = moved()
        laws = [sum(cells) for cells in zip(*(column(sim, row) for row in web()["group_laws"].values()))]
        by_type = [p + b for p, b in zip(column(sim, "policy_standing"), column(sim, "belief_standing"))]
        for law, mean in zip(laws, mean_over_groups(sim, by_type)):
            self.assertAlmostEqual(law, mean, delta=1e-12)
        self.assertGreater(max(abs(x) for x in laws), 0.05)

    def test_the_answers_are_the_rest(self):
        sim = moved()
        self.assertEqual(sim._get("scandal_conduct_choice"), 2)
        rest = [g - p - b for g, p, b in zip(column(sim, "government_standing"), column(sim, "policy_standing"),
                                              column(sim, "belief_standing"))]
        answers = column(sim, "group_answers")
        for a, mean in zip(answers, mean_over_groups(sim, rest)):
            self.assertAlmostEqual(a, mean, delta=1e-12)
        public_sector = scenario().model.dims["group"].members.index("public_sector")
        self.assertLess(answers[public_sector], -0.002)

    def test_a_law_moved_back_weighs_nothing(self):
        sim = run({1: {"sentencing": 4}, 3: {"sentencing": 2}}, 5)
        self.assertEqual(sim._get("sentencing"), 2)
        self.assertTrue(all(abs(x) < 1e-15 for x in column(sim, "group_law_sentencing")))


class TheSlope(unittest.TestCase):
    def test_slope_times_the_law_is_the_change_in_approval(self):
        # Laws that move little but a group's view of the government: the change in each group's
        # approval a month after the move, against the slope (the mean of the two runs') times
        # the law's row. Held to a tenth of the largest change; the rest is that a group's voter
        # types differ in their term and in their slope.
        base = run({}, 2)
        before, slope0 = column(base, "group_approval"), column(base, "group_slope")
        for lever, value, key in (("sentencing", 4, "sentencing"), ("identity_cards", 1, "identity_cards"),
                                  ("winter_fuel_payment", 2, "winter_fuel_payment")):
            with self.subTest(law=key):
                sim = run({1: {lever: value}}, 2)
                change = [a - b for a, b in zip(column(sim, "group_approval"), before)]
                law, slope = column(sim, web()["group_laws"][key]), column(sim, "group_slope")
                guess = [(s0 + s) / 2 * t for s0, s, t in zip(slope0, slope, law)]
                largest = max(abs(x) for x in change)
                self.assertGreater(largest, 0.01)
                self.assertLess(max(abs(g - c) for g, c in zip(guess, change)), 0.1 * largest)

    def test_the_slope_is_a_rate_of_approval(self):
        sim = run({}, 1)
        for s, a in zip(column(sim, "group_slope"), column(sim, "group_approval")):
            self.assertTrue(0.0 < s < 0.5, s)
            self.assertTrue(0.0 < a < 1.0)


if __name__ == "__main__":
    unittest.main()
