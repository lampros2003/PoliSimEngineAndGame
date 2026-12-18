"""Stage S13.8: the public finances matter (docs/S13-PLAN.md). Lenders ask more for new gilts
when borrowing runs above its level at the start, voters weigh borrowing against the last
election, and lenders refuse the gilts when borrowing stays far above the start
(models/uk/finances.toml, politics.toml, dilemmas.toml; politics/README.md, "The public
finances"). Each run starts from the 2025 scenario's parameters, which switch the lenders and
the voters on; without them every term is nil."""

from __future__ import annotations

import functools
import sys
import tomllib
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from engine import Simulation, load_model  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK = ROOT / "models" / "uk"
SEED = 2025
TWO_YEARS = 25  # the base month and two years after a change made in the second
PARAMS = tomllib.loads((UK / "scenarios" / "2025.toml").read_text(encoding="utf-8"))["params"]


@functools.lru_cache(maxsize=None)
def model():
    return load_model(UK)


BORROW = (("benefits_bill", 1.4),)  # two fifths more on pensions and benefits, borrowed (a bill of 41)
CONSOLIDATE = (("basic_rate", 0.28), ("vat_rate", 0.25))  # taxes up to pay down borrowing


@functools.lru_cache(maxsize=None)
def run(changes: tuple = (), with_params: bool = True, steps: int = TWO_YEARS):
    """The rows of every month with `changes` from the second month: a money lever's factor
    on its default, a rate's new value."""
    levers = {}
    for name, value in changes:
        spec = model().symbols[name].spec
        levers[name] = round(spec["default"] * value) if isinstance(spec["default"], int) else value
    sim = Simulation(model(), seed=SEED, params=dict(PARAMS) if with_params else None,
                     commands={1: levers} if levers else None)
    return sim, sim.run(steps)


def mean_finances(sim) -> float:
    """The voters' public finances term, averaged over the adults."""
    voters, term = sim.column("voters"), sim.column("voter_finances")
    return sum(v * t for v, t in zip(voters, term)) / sum(voters)


class Lenders(unittest.TestCase):
    def test_nothing_moves_in_the_base_month(self):
        _, rows = run(steps=1)
        first = rows[0]
        self.assertEqual(first["gilt_premium"], 0.0)
        self.assertEqual(first["borrowing_gap"], 0.0)
        self.assertEqual(first["gilt_yield_now"], model().symbols["gilt_yield"].spec["central"])
        self.assertFalse(first["lenders_confidence"])
        self.assertFalse(first["gilt_crisis_open"])

    def test_borrowing_to_spend_raises_the_yield_and_costs_standing_within_two_years(self):
        (_, base), (sim, rows) = run(), run(BORROW)
        self.assertGreater(rows[-1]["borrowing_gap"], base[-1]["borrowing_gap"] + 0.01)
        self.assertGreater(rows[-1]["gilt_premium"], 0.005)
        self.assertGreater(rows[-1]["gilt_yield_now"], base[-1]["gilt_yield_now"])
        self.assertGreater(rows[-1]["effective_rate"], base[-1]["effective_rate"])
        self.assertLess(mean_finances(sim), mean_finances(run()[0]))
        self.assertLess(mean_finances(sim), -0.05)
        # Pensioners weigh it more than the young.
        groups = model().dims["group"].members
        driver = sim.column("group_driver_finances")
        self.assertLess(driver[groups.index("pensioner")], driver[groups.index("young")])

    def test_a_consolidation_does_the_reverse(self):
        (_, base), (sim, rows) = run(), run(CONSOLIDATE)
        self.assertLess(rows[-1]["borrowing_gap"], -0.01)
        self.assertLess(rows[-1]["gilt_premium"], 0.0)
        self.assertLess(rows[-1]["gilt_yield_now"], base[-1]["gilt_yield_now"])
        self.assertGreater(mean_finances(sim), 0.0)
        self.assertTrue(rows[-1]["lenders_confidence"])
        self.assertGreater(rows[-1]["finances_standing"], 0.0)

    def test_without_the_scenario_parameters_lenders_and_voters_do_not_mind(self):
        sim, rows = run(BORROW, with_params=False)
        self.assertEqual({row["gilt_premium"] for row in rows}, {0.0})
        self.assertEqual(set(sim.column("voter_finances")), {0.0})


class Crisis(unittest.TestCase):
    def test_lenders_refuse_under_sustained_heavy_borrowing_and_not_under_defaults(self):
        _, heavy = run(BORROW)
        _, base = run()
        opened = [k for k, row in enumerate(heavy) if row["gilt_crisis_open"]]
        self.assertTrue(opened, "the crisis did not open in two years of heavy borrowing")
        self.assertGreaterEqual(opened[0], 12)
        self.assertFalse(any(row["gilt_crisis_open"] for row in base))


# Stage S37: large unfunded tax cuts: the basic rate and VAT both to 15%.
TAX_CUTS = (("basic_rate", 0.15), ("vat_rate", 0.15))
THREE_YEARS = 37


class Cap(unittest.TestCase):
    """Stage S37: the most borrowing can cost with any kind of voter is vote_finances_most. Stage
    S40: while borrowing has risen by no more than vote_finances_from; past it, see below."""

    def test_large_unfunded_tax_cuts_bottom_out(self):
        sim, rows = run(TAX_CUTS, steps=THREE_YEARS)
        most = model().symbols["vote_finances_most"].spec["value"]
        self.assertEqual(most, 0.4)
        last = rows[-1]
        # Borrowing has risen by nearly two points of output, where the curve alone takes about
        # 0.39 and those who weigh it most would lose 0.78: the cap binds.
        self.assertGreater(last["borrowing_smoothed"] - last["borrowing_at_election"], 0.019)
        self.assertAlmostEqual(min(sim.column("voter_finances")), -most, places=12)
        # The electorate's mean bottoms out above the cap: -0.35 after three years (-0.41
        # without it), and the borrowing row of your approval at about -6.4 points (-7.2).
        self.assertGreater(mean_finances(sim), -most)
        self.assertLess(mean_finances(sim), -0.3)
        self.assertGreater(last["approval_part_finances"], -0.07)
        self.assertLess(last["approval_part_finances"], -0.05)

    def test_reckless_borrowing_can_sink_a_government(self):
        """Stage S40: past two points of output the limit deepens, to vote_finances_worst at five.
        Cutting the basic rate and VAT to 10% raises borrowing by about four and a half points in
        four years: it then costs about 16 points of approval (8 under the old cap), and no kind
        of voter is marked down by more than the deepened limit."""
        symbols = model().symbols
        most, worst = symbols["vote_finances_most"].spec["value"], symbols["vote_finances_worst"].spec["value"]
        low, high = symbols["vote_finances_from"].spec["value"], symbols["vote_finances_reckless"].spec["value"]
        self.assertEqual((most, worst, low, high), (0.4, 1.0, 0.02, 0.05))
        reckless = (("basic_rate", 0.10), ("vat_rate", 0.10))
        sim, rows = run(reckless, steps=49)
        last = rows[-1]
        rise = last["borrowing_smoothed"] - last["borrowing_at_election"]
        self.assertGreater(rise, 0.04)
        limit = most + (worst - most) * min(max((rise - low) / (high - low), 0.0), 1.0)
        self.assertAlmostEqual(min(sim.column("voter_finances")), -limit, places=12)
        sim_off = Simulation(model(), seed=SEED, params={**PARAMS, "vote_finances_effect": 0.0},
                             commands=sim.commands)
        sim_off_rows = sim_off.run(49)
        cost = sim_off_rows[-1]["own_support"] - last["own_support"]
        self.assertGreater(cost, 0.13)
        self.assertLess(cost, 0.19)
        old = Simulation(model(), seed=SEED, params={**PARAMS, "vote_finances_worst": most}, commands=sim.commands)
        old_cost = sim_off_rows[-1]["own_support"] - old.run(49)[-1]["own_support"]
        self.assertLess(old_cost, 0.09)  # under the old cap about 8 points at most

    def test_a_balanced_course_is_unchanged_to_the_last_digit(self):
        _, capped = run()
        sim = Simulation(model(), seed=SEED, params={**PARAMS, "vote_finances_most": 1e9})
        self.assertEqual(sim.run(TWO_YEARS), capped)

    def test_the_causes_of_approval_add_up_to_its_move(self):
        _, rows = run(TAX_CUTS, steps=THREE_YEARS)
        parts = [k for k in rows[0] if k.startswith("approval_part_")]
        self.assertGreaterEqual(len(parts), 10)
        self.assertEqual({rows[0][k] for k in parts}, {0.0})
        for row in rows[12::12]:
            moved = row["own_support"] - rows[0]["own_support"]
            # A first-order account of a logit: near the move, not exactly it.
            self.assertAlmostEqual(sum(row[k] for k in parts), moved, delta=0.1 * abs(moved) + 0.003)


class EarlyWarning(unittest.TestCase):
    """Stage S41: "Borrowing rising" (models/uk/events, written by tools/uk/events.py) warns at a
    rise of 1.5 points of GDP since the election, while borrowing has cost about 4 to 5 points of
    approval, a year before "Debt rising fast"; it ends once borrowing falls back below 1 point."""

    SCENARIO = UK / "scenarios" / "2025.toml"
    MODS = [UK / "cabinet", UK / "party", UK / "events"]

    @classmethod
    def setUpClass(cls):
        from engine import Model, load_scenario
        cls.scenario = load_scenario(cls.SCENARIO)
        cls.model = Model(cls.SCENARIO, mods=cls.MODS)

    def course(self, commands, steps=60):
        s = self.scenario
        return Simulation(self.model, s.seed, s.preset, dict(s.params), s.levers, commands).run(steps)

    def bills(self, by: float) -> int:
        return round(self.scenario.model.symbols["benefits_bill"].initial * by)

    def test_it_comes_early_on_a_reckless_course(self):
        rows = self.course({1: {"benefits_bill": self.bills(1.4)}})
        on = [i for i, r in enumerate(rows) if r["events_borrowing_rising"]]
        debt = [i for i, r in enumerate(rows) if r["debt_above_output"]]
        self.assertTrue(on and debt)
        first = rows[on[0]]
        self.assertGreater(first["events_borrowing_rise"], 0.015)
        self.assertLess(rows[on[0] - 1]["events_borrowing_rise"], 0.015)
        cost = -100.0 * first["approval_part_finances"]
        self.assertGreater(cost, 3.5)
        self.assertLess(cost, 6.0)
        self.assertGreaterEqual(debt[0] - on[0], 9)  # about a year before "Debt rising fast"
        # The line where lenders refuse one month in ten, as a rise since the election: the gap
        # in finances.toml, as the start and the election are the same month in the first term.
        self.assertAlmostEqual(first["events_lenders_line"], 0.02, places=3)

    def test_it_ends_when_borrowing_falls_back(self):
        rows = self.course({1: {"benefits_bill": self.bills(1.4)},
                            22: {"benefits_bill": self.bills(0.95), "basic_rate": 0.24}}, steps=36)
        on = [i for i, r in enumerate(rows) if r["events_borrowing_rising"]]
        self.assertTrue(on)
        last = on[-1]
        self.assertLess(last, 30)
        self.assertLess(rows[last + 1]["events_borrowing_rise"], 0.01)
        self.assertGreaterEqual(rows[last]["events_borrowing_rise"], 0.01)
        self.assertFalse(any(r["events_borrowing_rising"] for r in rows[last + 1:]))

    def test_it_stays_off_on_a_moderate_course_and_doing_nothing(self):
        for commands in ({}, {1: {"benefits_bill": self.bills(1.2)}}):
            rows = self.course(commands)
            self.assertFalse(any(r["events_borrowing_rising"] for r in rows))


if __name__ == "__main__":
    unittest.main()
