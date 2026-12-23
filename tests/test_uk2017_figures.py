"""Stage S47: every figure and link the 2017 board shows makes sense (docs/S47-PLAN.md).

A figure on the board has a unit a player can read: a count says what it counts, a plain
number says what it measures, and no entry is a bare index. Each policy names the statistics
it links to on the board (`moves`), and none of them is exit day. The tuition fee cap moves
university funding, graduate debt, student numbers and the budget at the sizes the IFS gives.
"""

from __future__ import annotations

import functools
import re
import tomllib
import unittest

from tests.support import CONSERVATIVE as SCENARIO, UK2017, load
from engine import Simulation

SEED = 2017
PENCE = 100


@functools.lru_cache(maxsize=None)
def web() -> dict:
    return tomllib.loads(SCENARIO.read_text())["play"]["web"]


def board(kind: str) -> list[dict]:
    """The board's entries of one kind ("policies" or "indicators"), area by area."""
    return [item for area in web()["areas"] for item in area.get(kind, [])]


@functools.lru_cache(maxsize=None)
def year_on(cap: int) -> dict:
    return Simulation(load(UK2017), seed=SEED, levers={"tuition_fee_cap": cap}).run(13)[-1]


def fault(item: dict, spec: dict) -> str:
    """What is wrong with how an entry is shown, or "" when nothing is."""
    per = str(item.get("per", ""))
    plain = spec.get("plain", False)
    words = (per + " " + (plain if isinstance(plain, str) else "")).lower()
    if "index" in words:
        return "a bare index"
    if item.get("unit") == "count" and per == "":
        return "a count with no per"
    if plain is True and per == "":
        return "a plain number with no measure"
    return ""


class FiguresHaveUnits(unittest.TestCase):
    def test_every_indicator_has_a_unit_and_none_is_a_bare_index(self):
        symbols = load(UK2017).symbols
        for item in board("indicators"):
            row = item["row"]
            if row not in symbols:
                continue  # a row the events module names for the client (events_months_left)
            with self.subTest(row=row):
                self.assertEqual(fault(item, symbols[row].spec), "", row)

    def test_counts_on_the_board_say_what_they_count(self):
        for item in board("indicators"):
            if item.get("unit") == "count":
                self.assertNotEqual(str(item.get("per", "")), "", item["row"])

    def test_productivity_is_output_per_hour(self):
        rows = [item["row"] for item in board("indicators")]
        self.assertNotIn("productivity", rows)
        self.assertIn("output_per_hour", rows)
        first = Simulation(load(UK2017), seed=SEED).run(1)[-1]
        # ONS: £33.49 an hour in the year to the second quarter of 2017.
        self.assertAlmostEqual(first["output_per_hour"] / PENCE, 33.49, delta=0.5)

    def test_no_rate_reads_a_flat_hundred_per_cent_without_saying_of_what(self):
        symbols = load(UK2017).symbols
        first = Simulation(load(UK2017), seed=SEED).run(1)[-1]
        for item in board("indicators"):
            row = item["row"]
            if row in symbols and symbols[row].unit == "1" and row in first and not symbols[row].spec.get("plain"):
                if abs(float(first[row]) - 1.0) < 1e-9:
                    self.assertNotEqual(str(item.get("per", "")), "", f"{row} reads 100% at the start")

    def test_duties_are_measured_from_2017_rates(self):
        self.assertEqual(tomllib.loads(SCENARIO.read_text())["play"]["rates_year"], "2017")


class LinksMakeSense(unittest.TestCase):
    def policies(self) -> list[dict]:
        return [item for item in board("policies") if "levers" in item]

    def test_every_policy_names_what_it_moves(self):
        for item in self.policies():
            self.assertIn("moves", item, item["key"])

    def test_no_policy_moves_exit_day(self):
        for item in self.policies():
            self.assertNotIn("events_months_left", item.get("moves", []), item["key"])

    def test_every_row_a_policy_moves_is_on_the_board_or_its_shelf(self):
        rows = {item["row"] for item in board("indicators")}
        # Stage S57: or on the shelf, whose rows the policy's card lists; each points to one on the board.
        shelf = {item["row"]: item["see"] for item in tomllib.loads(SCENARIO.read_text())["play"]["web"]["shelf"]}
        moved = {row for item in self.policies() for row in item.get("moves", [])}
        for row in moved & set(shelf):
            self.assertIn(shelf[row], rows)
        rows |= set(shelf)
        for item in self.policies():
            for row in item.get("moves", []):
                self.assertIn(row, rows, f"{item['key']} moves {row}, which the board does not show")

    def test_the_tuition_fee_cap_moves_university_things_and_the_budget(self):
        moves = next(item for item in self.policies() if item["key"] == "tuition_fee_cap")["moves"]
        self.assertEqual(sorted(moves), ["budget_balance", "graduate_debt", "university_funding"])
        for line in SCENARIO.read_text().splitlines():
            if 'key = "tuition_fee_cap"' in line:
                self.assertIsNone(re.search(r"events_|child_poverty|bank_rate|unemployment", line))


class TuitionFeeCap(unittest.TestCase):
    """IFS BN211 (2017) and BN266 (2019): debt of just over £50,000 on leaving; abolishing fees
    costs about £5bn to £7bn a year; a higher cap with loans barely cuts numbers."""

    def test_in_2017_graduates_leave_owing_about_fifty_thousand_pounds(self):
        self.assertAlmostEqual(year_on(9250)["graduate_debt"] / PENCE, 50_950, delta=1_500)

    def test_a_university_gets_the_fee_and_the_teaching_grant(self):
        self.assertAlmostEqual(year_on(9250)["university_funding"] / PENCE, 9_940, delta=1)
        self.assertAlmostEqual(year_on(12000)["university_funding"] / PENCE, 12_690, delta=1)

    def test_abolishing_fees_costs_five_to_seven_billion_a_year(self):
        cost = year_on(0)["tuition_cost_change"] * 12 / PENCE
        self.assertGreater(cost, 5e9)
        self.assertLess(cost, 7.5e9)
        self.assertAlmostEqual(year_on(0)["graduate_debt"] / PENCE, 19_500, delta=1)

    def test_the_2017_fee_costs_nothing_more(self):
        self.assertEqual(year_on(9250)["tuition_cost_change"], 0)

    def test_a_higher_cap_costs_the_unrepaid_share_and_cuts_numbers_a_little(self):
        base, high = year_on(9250), year_on(12000)
        cost = high["tuition_cost_change"] * 12 / PENCE
        self.assertGreater(cost, 0.5e9)
        self.assertLess(cost, 1.5e9)
        fall = 1 - high["fee_paying_students_now"] / base["fee_paying_students_now"]
        self.assertGreater(fall, 0.0)
        self.assertLess(fall, 0.05)
        self.assertGreater(high["graduate_debt"], base["graduate_debt"])

    def test_a_lower_cap_does_not_change_student_numbers(self):
        self.assertEqual(year_on(0)["fee_paying_students_now"], year_on(9250)["fee_paying_students_now"])


if __name__ == "__main__":
    unittest.main()
