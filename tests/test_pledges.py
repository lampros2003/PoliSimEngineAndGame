"""Pledges in the UK model (stage S33, models/uk/pledges.toml, written by tools/uk/pledges.py).

A pledge is a target for one statistic by the election. The tests hold what docs/S33-PLAN.md
asks: no pledge is met at the start; a term of doing nothing does not meet any; one determined
plan meets each; a pledge kept at the election adds about 1.5 points to the player's party and
one broken takes about as much away; and with no pledge made nothing in the run changes.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Simulation, load_scenario  # noqa: E402
from pledges import PLEDGES  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"
ELECTION = 54  # July 2029, the 55th month of the 2025 scenario

# One determined plan for each pledge: bills in February 2025 (step 1) and a year later. Each
# is a real commitment: it costs money, political capital or votes elsewhere.
PLANS = {
    "waiting_list": [(1, "spending_health", 1.05), (1, "spending_social_care", 1.05), (25, "spending_health", 1.08)],
    "poverty_rate": [(1, "benefits_bill", 1.05), (1, "uc_taper", 0.45), (13, "uc_single", 1.15), (13, "uc_couple", 1.15)],
    "child_poverty_rate": [(1, "uc_child_limit", 3), (1, "uc_child", 1.2), (1, "child_benefit_eldest", 1.25),
                           (13, "child_benefit_other", 1.25)],
    "homes_built": [(1, "planning_rules", 3), (2, "social_housing", 3e8)],
    "crime_incidents": [(1, "spending_public_order", 1.15), (1, "sentencing", 3)],
    "emissions": [(1, "carbon_price", 100), (2, "insulation_programme", 3e8), (13, "ev_grant", 3000)],
    "net_migration_annual": [(1, "visa_threshold", 60000)],
    "budget_balance": [(1, "basic_rate", 0.23), (1, "vat_rate", 0.22), (13, "higher_rate", 0.45)],
}
# Settings that scale the 2024 setting ("x 1.05"); the rest are set as written.
SCALED = {"spending_health", "spending_social_care", "benefits_bill", "uc_single", "uc_couple", "uc_child",
          "child_benefit_eldest", "child_benefit_other", "spending_public_order"}


def run(pledges=(), plan=(), months: int = ELECTION + 1, answer: int | None = 1):
    """The 2025 scenario with these pledges made and these bills, every question given its
    first answer (none with answer=None). Returns the rows."""
    scenario = load_scenario(SCENARIO)
    symbols = scenario.model.symbols
    commands: dict[int, dict] = {}
    for step, lever, value in plan:
        if lever in SCALED:
            value = round(symbols[lever].initial * value, 2)
        commands.setdefault(step, {})[lever] = value
    params = {**scenario.params, **{f"pledge_{row}": True for row in pledges}}
    sim = Simulation(scenario.model, scenario.seed, scenario.preset, params, scenario.levers, commands)
    dilemmas = [d["name"] for d in scenario.model.dilemmas]
    rows = []
    for t in range(months):
        row = sim.step()
        rows.append(row)
        if answer is not None:
            for d in dilemmas:
                if row.get(d + "_open"):
                    sim.commands[t + 1] = {**sim.commands.get(t + 1, {}), d: answer}
    return rows


def points(rows) -> float:
    return rows[ELECTION]["own_support"] * 100


class Targets(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.nothing = run(pledges=[p[0] for p in PLEDGES])
        cls.silent = run(pledges=[p[0] for p in PLEDGES], answer=None)

    def test_eight_pledges_each_on_a_statistic_of_the_board(self):
        board = (ROOT / "models" / "uk" / "scenarios" / "2025.toml").read_text(encoding="utf-8")
        self.assertEqual(len(PLEDGES), 8)
        for row, *_ in PLEDGES:
            self.assertIn(f'row = "{row}"', board, row)

    def test_the_election_falls_where_the_tests_look(self):
        self.assertTrue(self.nothing[ELECTION]["election_now"])

    def test_each_starts_where_the_statistic_stands_and_none_is_met(self):
        first = self.nothing[0]
        for row, ty, _, start, target, _ in PLEDGES:
            with self.subTest(pledge=row):
                value = first[row] / 100 if ty == "money" else first[row]
                self.assertAlmostEqual(value, start, delta=abs(start) * 1e-9 + 0.01)
                self.assertAlmostEqual(first[f"pledge_{row}_progress"], 0.0, places=6)
                self.assertTrue(first[f"pledge_{row}_on_course"], "on course in the first month")

    def test_a_term_of_doing_nothing_meets_none(self):
        for rows in (self.nothing, self.silent):
            for row, *_ in PLEDGES:
                with self.subTest(pledge=row):
                    self.assertFalse(rows[ELECTION][f"pledge_{row}_on_course"])
                    self.assertLess(rows[ELECTION][f"pledge_{row}_progress"], 1.0)

    def test_no_verdict_for_the_first_six_months(self):
        # Stage S33 pass 2: a bill takes months to show; the pledges are judged from July 2025.
        for t, row in enumerate(self.nothing):
            with self.subTest(month=t):
                self.assertEqual(row["pledge_judged"], 6 <= t <= ELECTION)

    def test_one_determined_plan_meets_each(self):
        for row, *_ in PLEDGES:
            with self.subTest(pledge=row):
                rows = run(pledges=[row], plan=PLANS[row])
                self.assertTrue(rows[ELECTION][f"pledge_{row}_on_course"], rows[ELECTION][f"pledge_{row}_progress"])
                # Within reach, not met by a wide margin: the plan does not reach twice the way.
                self.assertLess(rows[ELECTION][f"pledge_{row}_progress"], 2.0)


class NewTerm(unittest.TestCase):
    """After the election the game sets the pledges again for the next term, during the run."""

    @classmethod
    def setUpClass(cls):
        scenario = load_scenario(SCENARIO)
        params = {**scenario.params, "pledge_waiting_list": True}
        sim = Simulation(scenario.model, scenario.seed, scenario.preset, params, scenario.levers, {})
        dilemmas = [d["name"] for d in scenario.model.dilemmas]
        rows = []

        def go(months):
            for _ in range(months):
                t = sim.steps_done
                row = sim.step()
                rows.append(row)
                for d in dilemmas:
                    if row.get(d + "_open"):
                        sim.commands[t + 1] = {**sim.commands.get(t + 1, {}), d: 1}

        go(ELECTION + 1)
        last = rows[ELECTION]
        cls.start = last["crime_incidents"]
        cls.change = last["pledge_crime_incidents_change"]
        # As the game does it: the month the pledges count from, crime in place of the waiting list.
        sim.set_param("pledge_since", last["months_elapsed"])
        sim.set_param("pledge_waiting_list", False)
        sim.set_param("pledge_crime_incidents", True)
        sim.set_param("pledge_crime_incidents_start", cls.start)
        sim.set_param("pledge_crime_incidents_goal", cls.start + cls.change)
        go(62)
        cls.rows = rows
        cls.next_election = next(t for t in range(ELECTION + 1, len(rows)) if rows[t]["election_now"])

    def test_the_second_term_asks_the_same_change_from_where_it_stands(self):
        self.assertAlmostEqual(self.change, 8900000.0 - 9200000.0)
        self.assertEqual(self.rows[ELECTION + 1]["pledge_crime_incidents_target"], self.start + self.change)
        self.assertTrue(self.rows[ELECTION + 1]["pledge_crime_incidents_taken"])
        self.assertFalse(self.rows[ELECTION + 1]["pledge_waiting_list_taken"])

    def test_the_line_and_the_verdicts_start_again(self):
        first, end = ELECTION + 1, self.next_election
        self.assertEqual(self.rows[first]["pledge_line"], 0.0)
        self.assertEqual(self.rows[end]["pledge_line"], 1.0)
        for t in range(first, end + 3):
            with self.subTest(month=t):
                self.assertEqual(self.rows[t]["pledge_term"], t <= end)
                self.assertEqual(self.rows[t]["pledge_judged"], first + 6 <= t <= end)

    def test_the_stakes_count_again_in_the_year_before_the_next_election(self):
        end = self.next_election
        for t in range(ELECTION + 1, end + 3):
            with self.subTest(month=t):
                self.assertEqual(self.rows[t]["pledge_effect"] != 0.0, end - 11 <= t <= end)


class Stakes(unittest.TestCase):
    def test_a_kept_pledge_adds_about_a_point_and_a_half_at_the_election(self):
        plan = PLANS["waiting_list"]
        gain = points(run(pledges=["waiting_list"], plan=plan)) - points(run(plan=plan))
        self.assertTrue(1.0 <= gain <= 2.0, gain)

    def test_a_broken_pledge_takes_about_as_much_away(self):
        loss = points(run(pledges=["waiting_list"])) - points(run())
        self.assertTrue(-2.0 <= loss <= -1.0, loss)

    def test_three_broken_pledges_take_three_times_as_much_within_a_point(self):
        one = points(run(pledges=["waiting_list"])) - points(run())
        three = points(run(pledges=["waiting_list", "crime_incidents", "homes_built"])) - points(run())
        self.assertAlmostEqual(three, 3 * one, delta=1.0)

    def test_the_stakes_start_a_year_before_the_election_and_end_with_it(self):
        rows = run(pledges=["waiting_list"], months=ELECTION + 3)
        for t, row in enumerate(rows):
            if t < ELECTION - 11 or t > ELECTION:
                self.assertEqual(row["pledge_effect"], 0.0, t)
            else:
                self.assertLess(row["pledge_effect"], 0.0, t)

    def test_with_no_pledge_nothing_changes(self):
        rows = run(months=60, answer=None)
        self.assertTrue(all(r["pledge_effect"] == 0.0 and r["pledges_made"] == 0 for r in rows))


if __name__ == "__main__":
    unittest.main()
