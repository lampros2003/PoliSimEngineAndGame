"""The 2017 game's National Taboos (stage S49.6, docs/S49-PLAN.md, "S49.2, S49.6 and S49.7, as
built"; tools/uk/taboo.py).

A taboo is an issue the country weighs far beyond its size elsewhere. Its issue counts more with
voters. A policy past its line counts as a blow to the issue while it stays there, and the blow
fades over 24 months once it does not. A bill that crosses the line costs twice its political
capital; a bill that stays inside the line, or goes back toward it, costs what it did. And the
cuts of stage S49.2: congestion charging and the sugar levy are no longer the player's.
"""

from __future__ import annotations

import csv
import sys
import tomllib
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Model, Simulation, load_scenario  # noqa: E402
import issues  # noqa: E402
import taboo  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK2017 = ROOT / "models" / "uk2017"
CONSERVATIVE = UK2017 / "scenarios" / "2017_conservative.toml"
MODS = [UK2017 / "cabinet_conservative", UK2017 / "party", UK2017 / "brexit"]
POLITICS = tomllib.loads((UK2017 / "politics.toml").read_text(encoding="utf-8"))
FIVE = ["nhs", "pensions", "fuel_duty", "care", "green_belt"]


def run(model, scenario, levers=None, commands=None, months=12):
    sim = Simulation(model, scenario.seed, scenario.preset, dict(scenario.params),
                     {**scenario.levers, **(levers or {})}, {})
    sim.commands.update(commands or {})
    names = [d["name"] for d in model.dilemmas]
    rows = []
    for _ in range(months):
        row = sim.step()
        rows.append(row)
        for name in names:
            if row.get(name + "_open"):
                sim.commands.setdefault(sim.steps_done, {})[name] = 1
    return rows, sim


class TheFive(unittest.TestCase):
    def test_the_model_declares_the_five_the_owner_ruled(self):
        self.assertEqual(sorted(POLITICS["taboo"]), sorted(FIVE))
        lines = {k: t["line"] for k, t in POLITICS["taboo"].items() if "line" in t}
        self.assertEqual(lines["nhs"]["lever"], "spending_health")
        self.assertIn("below", lines["nhs"])
        self.assertEqual(lines["fuel_duty"], {"lever": "fuel_duty", "above": 57.95})
        self.assertEqual(lines["pensions"], {"lever": "winter_fuel_payment", "below": 2})
        self.assertEqual(lines["green_belt"], {"lever": "planning_rules", "above": 3})
        self.assertNotIn("care", lines)  # its policy, paying for care, is not built
        for k, t in POLITICS["taboo"].items():
            if "line" in t:
                self.assertEqual(t["capital"], 2.0, k)
                self.assertIn(t["points"], POLITICS["var"])
                self.assertIn(t["fading"], POLITICS["state"])
            # Each taboo's issue is an issue voters weigh.
            self.assertIn(t["issue"], [i[0] for i in issues.ISSUES])

    def test_the_weight_is_raised_on_the_taboos_issues_and_nowhere_else(self):
        factor: dict[str, list[float]] = {}
        with open(UK2017 / "politics" / "taboo_weights.csv", newline="", encoding="utf-8") as handle:
            for r in csv.DictReader(handle):
                factor.setdefault(r["issue"], []).append(float(r["value"]))
        marked = {t["issue"] for t in POLITICS["taboo"].values()}
        for issue, values in factor.items():
            if issue in marked:
                self.assertGreater(sum(values) / len(values), 1.1, issue)
                self.assertGreaterEqual(min(values), 1.0, issue)
            else:
                self.assertEqual(set(values), {1.0}, issue)
        # Pensioners weigh the pensions promise more than the young: 2.0 against 1.25.
        types = __import__("voters").voter_types()
        old = [v for v, (_, a, _, _) in zip(factor["pensions"], types) if a == 4]
        young = [v for v, (_, a, _, _) in zip(factor["pensions"], types) if a == 0]
        self.assertAlmostEqual(min(old), 2.0)
        self.assertAlmostEqual(max(young), 1.25)


class TheLine(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(CONSERVATIVE)
        cls.model = Model(CONSERVATIVE, mods=MODS)

    def cost(self, lever, value, step=6):
        """What a bill setting `lever` to `value` at `step` costs, as the vote records it."""
        _, sim = run(self.model, self.scenario, commands={step: {lever: value}}, months=step + 1)
        votes = [v for v in sim.votes if v["lever"] == lever]
        self.assertEqual(len(votes), 1)
        return votes[0]["cost"]

    def test_crossing_the_line_costs_twice_the_capital(self):
        # Fuel duty up 2.05p crosses the line; down 2.05p does not. The same move otherwise.
        up, down = self.cost("fuel_duty", 60.0), self.cost("fuel_duty", 55.9)
        self.assertAlmostEqual(up, 2.0 * down, places=6)
        # Planning rules to "Green belt released" crosses its line; to "Very restrictive", the same
        # distance the other way, does not.
        self.assertAlmostEqual(self.cost("planning_rules", 4), 2.0 * self.cost("planning_rules", 0), places=6)

    def test_cutting_the_nhs_costs_twice_the_capital(self):
        # Stage S52: a money lever's line is written in pounds and its settings are held in pence, so the
        # line stood a hundredth of the way up: no cut ever crossed it, and the card read "Below £1.57bn".
        start = self.model.symbols["spending_health"].spec["default"]
        self.assertAlmostEqual(12 * start / 1e9, 157.2, delta=0.5)
        cut, rise = (self.cost("spending_health", round(start * k)) for k in (0.95, 1.05))
        self.assertAlmostEqual(cut, 2.0 * rise, places=5)

    def test_staying_inside_the_line_costs_nothing_extra(self):
        # A rise in NHS spending, a cut in fuel duty, planning rules to "Liberal": inside every line.
        rows, sim = run(self.model, self.scenario, commands={3: {"fuel_duty": 55.0, "planning_rules": 3}}, months=10)
        for row in rows:
            for k in FIVE:
                if f"taboo_blow_{k}" in row:
                    self.assertEqual(row[f"taboo_blow_{k}"], 0.0, k)
        self.assertEqual(sim.evaluate("sum(issue_blow, issue)"), 0.0)
        # A rise in fuel duty costs what the same cut does once back inside the line: moving back
        # toward the line is not crossing it.
        # (The runs differ, so a minister's factor may differ a little: not by half.)
        rows, sim = run(self.model, self.scenario, levers={"fuel_duty": 62.0}, commands={6: {"fuel_duty": 59.95}}, months=7)
        back = [v for v in sim.votes if v["lever"] == "fuel_duty"][0]["cost"]
        down = self.cost("fuel_duty", 55.9)
        self.assertLess(abs(back / down - 1.0), 0.2, (back, down))

    def test_the_blow_lands_while_crossed_and_fades_by_month_24(self):
        # Means-tested from the start; universal again from month 6 (a bill to the left passes).
        rows, sim = run(self.model, self.scenario, levers={"winter_fuel_payment": 1},
                        commands={6: {"winter_fuel_payment": 2}}, months=34)
        blow = [r["taboo_blow_pensions"] for r in rows]
        self.assertEqual(rows[6]["winter_fuel_payment"], 2)
        self.assertTrue(all(b == 1.0 for b in blow[:6]), blow[:7])
        # Once it is not crossed, a 24th a month: under a half after 12 months, nothing after 24.
        fading = blow[6:]
        self.assertTrue(all(a > b for a, b in zip(fading[:23], fading[1:24])), fading)
        self.assertLess(fading[12], 0.55)
        self.assertEqual(fading[24], 0.0)
        self.assertEqual(fading[-1], 0.0)

    def test_the_blow_costs_votes_and_the_cost_is_stated_before(self):
        # The cost the sheet shows before the line is crossed (taboo_points_pensions) is close to
        # what the blow then does to the pensions issue's term.
        plain, _ = run(self.model, self.scenario, months=4)
        crossed, _ = run(self.model, self.scenario, levers={"winter_fuel_payment": 1}, months=4)
        stated = plain[2]["taboo_points_pensions"]
        self.assertLess(stated, 0.0)
        moved = crossed[3]["approval_part_pensions"] - plain[3]["approval_part_pensions"]
        self.assertLess(moved, 0.0)
        self.assertAlmostEqual(moved, stated, delta=0.25 * abs(stated) + 0.002)

    def test_no_taboo_alone_moves_the_vote_by_more_than_two_points(self):
        rows, _ = run(self.model, self.scenario, months=3)
        for k in FIVE:
            if f"taboo_points_{k}" in rows[-1]:
                self.assertGreater(rows[-1][f"taboo_points_{k}"], -0.02, k)
                self.assertLess(rows[-1][f"taboo_points_{k}"], 0.0, k)


class TheCuts(unittest.TestCase):
    """Stage S49.2: the owner cut congestion charging and the sugar levy, and kept identity cards,
    the drinking age and help with energy bills."""

    def test_the_two_cut_are_not_the_players_and_the_three_kept_are(self):
        # The engine refuses the player a lever marked `player = false` (crates/core/src/session.rs).
        levers = tomllib.loads((UK2017 / "policies.toml").read_text(encoding="utf-8"))["lever"]
        for lever in ("congestion_charge", "sugar_levy"):
            self.assertIs(levers[lever]["player"], False, lever)
        for lever in ("identity_cards", "drinking_age", "energy_bill_help"):
            self.assertNotIn("player", levers[lever], lever)
        board = tomllib.loads(CONSERVATIVE.read_text(encoding="utf-8"))["play"]["web"]["areas"]
        keys = {p["key"]: p for area in board for p in area["policies"]}
        self.assertNotIn("congestion_charge", keys)
        self.assertNotIn("sugar_levy", keys)
        for key in ("identity_cards", "drinking_age", "energy_bill_help"):
            self.assertIn(key, keys)
            self.assertTrue(keys[key]["moves"], key)
        self.assertIn("crime_incidents", keys["identity_cards"]["moves"])

    def test_the_three_kept_have_the_sizes_their_sources_give(self):
        scenario = load_scenario(CONSERVATIVE)
        model = Model(CONSERVATIVE, mods=MODS)
        base, _ = run(model, scenario, months=14)
        cards, _ = run(model, scenario, levers={"identity_cards": 1}, months=14)
        # Identity cards: about £0.5bn a year.
        cost = 12 * (cards[-1]["policy_purchases"] - base[-1]["policy_purchases"]) / 100 / 1e9
        self.assertAlmostEqual(cost, 0.5, delta=0.06)
        # Help with energy bills: £100 a household a year takes £100 off the typical bill, at about
        # £2.7bn a year (27.2 million households).
        helped, _ = run(model, scenario, levers={"energy_bill_help": 100}, months=14)
        self.assertAlmostEqual(base[-1]["energy_bills"] - helped[-1]["energy_bills"], 100.0 * 100 * base[-1]["consumer_price_index"], delta=200.0)  # in pence
        spent = 12 * (helped[-1]["policy_benefits"] - base[-1]["policy_benefits"]) / 100 / 1e9
        self.assertAlmostEqual(spent, 2.72, delta=0.2)
        # The drinking age at 21 cuts crime about 0.75% (0.25% a year of age) and moves no
        # alcohol-specific deaths, which are of older drinkers.
        older, _ = run(model, scenario, levers={"drinking_age": 21}, months=14)
        self.assertAlmostEqual(older[-1]["alcohol_deaths"], base[-1]["alcohol_deaths"], delta=1.0)
        self.assertLess(older[-1]["crime_incidents"], base[-1]["crime_incidents"])


if __name__ == "__main__":
    unittest.main()
