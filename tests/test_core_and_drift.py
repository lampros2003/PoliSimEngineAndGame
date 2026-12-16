"""Stage S30.2: a firm core and a slow drift (docs/S30-PLAN.md, point 2; models/uk/politics/README.md,
"A core vote and a slow drift"). Each party keeps a core vote that never leaves it; a few groups
grow and shrink with policy, slowly and within limits. Each test says in its name what it checks."""

from __future__ import annotations

import functools
import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from engine import Simulation, load_model  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK = ROOT / "models" / "uk"
SEED = 2025
OPTIONS = 10  # nine blocs and not voting
BLOCS = 9
# Bills cost no political capital here, so a majority government passes every scripted change.
FREE = {"capital_bill": 0.0, "capital_swing": 0.0}
# The worst government that could be scripted in stage S30.2: each lever at whichever end of its
# range cost the government most over two years, added most hated first, kept if the economy
# bore it for a term and it took the government lower. It takes the governing party from 34% to
# 6% of the vote in the model without a core.
WORST = {"basic_rate": 1.0, "ni_main_rate": 1.0, "vat_rate": 0.5, "trade_barrier_eu": 0.5, "public_pay_settlement": -0.05,
         "trade_barrier_rest_of_world": 0.5, "trade_barrier_united_states": 0.5, "fuel_duty": 100.0,
         "congestion_charge": 20.0, "uc_child_limit": 0, "net_wealth_tax": 0.03, "winter_fuel_payment": 0,
         "sugar_levy": 3.0, "state_pension_age": 55, "uc_taper": 1.0, "class4_upper_rate": 1.0, "additional_rate": 1.0,
         "trade_barrier_china": 0.5, "cannabis_law": 2}
DRIFTING = {"smokers", "public_sector", "trade_unionists", "home_owners", "socialists", "capitalists"}


@functools.lru_cache(maxsize=None)
def model():
    return load_model(UK)


def default(name):
    return model().symbols[name].spec["default"]


def leans():
    h, e = default("spending_health"), default("spending_education")
    left = {"tobacco_duty": 1.5, "trade_union_law": 0, "planning_rules": 1, "spending_health": round(h * 1.2),
            "spending_education": round(e * 1.2), "basic_rate": 0.23, "rent_controls": 1}
    right = {"tobacco_duty": 0.75, "trade_union_law": 2, "planning_rules": 3, "spending_health": round(h * 0.9),
             "spending_education": round(e * 0.9), "basic_rate": 0.18}
    return {"left": left, "right": right}


@functools.lru_cache(maxsize=None)
def term(settings: tuple, months: int):
    """Each month's vote intention, core vote and group drift, with `settings` from the second month."""
    sim = Simulation(model(), seed=SEED, params=FREE, commands={1: dict(settings)} if settings else None)
    out = []
    for _ in range(months):
        row = sim.step()
        out.append({"row": row, "intention": sim.column("vote_intention"), "core": sim.column("core_vote"),
                    "drift": sim.column("group_drift")})
    return sim, out


def groups():
    return model().dims["group"].members


def limits():
    sim = Simulation(model(), seed=SEED)
    return sim.column("drift_low"), sim.column("drift_high")


class TheFirstMonth(unittest.TestCase):
    def test_the_first_month_is_the_fitted_logit_with_no_core_and_no_drift(self):
        sim = Simulation(model(), seed=SEED)
        sim.step()
        utility, choice = sim.column("utility"), sim.column("choice")
        for t in range(len(choice) // OPTIONS):
            weights = [math.exp(u) for u in utility[t * OPTIONS:(t + 1) * OPTIONS]]
            total = sum(weights)
            for o in range(OPTIONS):
                # The engine sums in its own order: equal to the last digit or two.
                self.assertAlmostEqual(choice[t * OPTIONS + o], weights[o] / total, delta=1e-14)
        self.assertEqual(set(sim.column("group_drift")), {1.0})
        self.assertEqual(sim.column("group_undrifted_share"), sim.column("group_share"))
        # Each drifting group's members are its estimate, to the last bit.
        member, names = sim.column("group_member"), groups()
        for key in DRIFTING:
            estimate = sim.column(f"estimated_member_{key}")
            g = names.index(key)
            self.assertEqual([member[t * len(names) + g] for t in range(len(estimate))], estimate, key)

    def test_the_first_months_vote_is_as_before_stage_s30_to_the_last_digit(self):
        # Recorded from the model as it stood before the core and the drift (commit 320bd2a).
        sim = Simulation(model(), seed=SEED)
        row = sim.step()
        self.assertEqual(row["government_support"], 0.33850377288353417)
        self.assertEqual(row["turnout"], 0.5973787605587949)
        self.assertEqual(sim.column("vote_intention"), [
            0.33850377288353417, 0.23730173192071088, 0.12221588950986736, 0.14237650786087871, 0.06783543959678548,
            0.024384308919977386, 0.006434298448904485, 0.025647233697722194, 0.03530081716161908])

    def test_each_partys_core_is_a_fifth_to_a_quarter_of_its_vote(self):
        sim = Simulation(model(), seed=SEED)
        sim.step()
        core, intention = sim.column("core_vote"), sim.column("vote_intention")
        for b in range(BLOCS):
            self.assertGreater(core[b] / intention[b], 0.17, b)
            self.assertLess(core[b] / intention[b], 0.28, b)
        self.assertAlmostEqual(core[0], 0.073, delta=0.003)  # the centre-left, the player's party


class SmallReactions(unittest.TestCase):
    def test_a_small_change_moves_the_vote_as_the_fitted_model_does(self):
        """A year after a point on the basic rate, the government's share with the core is what the
        fitted logit alone gives from the same utilities, within a twentieth of the change."""
        sim = Simulation(model(), seed=SEED, commands={1: {"basic_rate": 0.21}})
        rows = sim.run(13)
        start = Simulation(model(), seed=SEED).step()["government_support"]
        utility, choice, voters = sim.column("utility"), sim.column("choice"), sim.column("voters")
        term_now, term_start = sim.column("governing_term"), sim.column("governing_term_at_start")
        weight, governing = sim.column("core_weight"), sim.column("governing")
        fitted_votes = turnout = 0.0
        for t, n in enumerate(voters):
            gain = weight[t] / (1.0 - weight[t]) * (term_now[t] - term_start[t])
            u = [utility[t * OPTIONS + o] - (gain if o < BLOCS and governing[o] else 0.0) for o in range(OPTIONS)]
            e = [math.exp(x) for x in u]
            fitted_votes += n * sum(e[o] for o in range(BLOCS) if governing[o]) / sum(e)
            turnout += n * (1.0 - e[-1] / sum(e))
        fitted = fitted_votes / turnout
        moved = rows[-1]["government_support"] - start
        self.assertLess(abs(moved), 0.02)
        self.assertGreater(abs(fitted - start), 0.002)
        self.assertLess(abs(rows[-1]["government_support"] - fitted), abs(fitted - start) / 20)


class TheFloor(unittest.TestCase):
    def test_no_party_falls_below_its_core_under_the_worst_government(self):
        _, months = term(tuple(WORST.items()), 61)
        for m in months:
            for b in range(BLOCS):
                self.assertGreaterEqual(m["intention"][b], m["core"][b], (m["row"]["step"], b))
        lowest = min(m["intention"][0] for m in months)
        self.assertLess(lowest, 0.15)  # the worst government is punished hard
        self.assertGreater(lowest, months[-1]["core"][0])  # and keeps its core
        self.assertGreater(lowest, 0.09)

    def test_no_party_falls_below_its_core_with_a_scandal_running(self):
        """Stage S30: the worst government with a sure scandal in the opposition in the second
        month and in the government in the fourth (an inquiry), at the stated size and at a
        hundred times the inquiry's fall. No party goes below its core in any month."""
        dilemmas = [d["name"] for d in model().dilemmas]
        for fall in (None, 10.0):
            params = {**FREE, "scandal_sure_opposition_month": 2, "scandal_sure_government_month": 4}
            if fall is not None:
                params["scandal_fall_inquiry"] = fall
            sim = Simulation(model(), seed=SEED, params=params, commands={1: dict(WORST)})
            struck, closest = 0, 1.0
            for t in range(24):
                row = sim.step()
                struck += row["scandal_government_now"] + row["scandal_opposition_now"]
                intention, core = sim.column("vote_intention"), sim.column("core_vote")
                for b in range(BLOCS):
                    self.assertGreaterEqual(intention[b], core[b], (fall, t, b))
                closest = min(closest, intention[0] - core[0])
                for d in dilemmas:
                    if row.get(d + "_open"):
                        sim.commands[t + 1] = {**sim.commands.get(t + 1, {}), d: 3 if d.startswith("scandal") else 1}
            self.assertEqual(struck, 2, fall)
            if fall is not None:  # the huge fall takes the governing party to its core, and no lower
                self.assertLess(closest, 0.001)

    def test_every_kind_of_voter_keeps_its_core_share_of_each_choice(self):
        sim, _ = term(tuple(WORST.items()), 61)
        choice, core, weight = sim.column("choice"), sim.column("core_choice"), sim.column("core_weight")
        for t, w in enumerate(weight):
            for o in range(OPTIONS):
                self.assertGreaterEqual(choice[t * OPTIONS + o], w * core[t * OPTIONS + o] * (1 - 1e-12))

    def test_no_opposition_party_falls_below_its_core_under_the_most_popular_government(self):
        best = {"basic_rate": 0.0, "vat_rate": 0.0, "ni_main_rate": 0.0, "fuel_duty": 0.0, "winter_fuel_payment": 2,
                "free_school_meals": 2, "free_childcare": 2}
        _, months = term(tuple(best.items()), 37)
        self.assertGreater(max(m["row"]["government_support"] for m in months), 0.5)
        for m in months:
            for b in range(BLOCS):
                self.assertGreaterEqual(m["intention"][b], m["core"][b], (m["row"]["step"], b))


class TheDrift(unittest.TestCase):
    def test_three_terms_of_a_steady_lean_move_each_drifting_group_its_way_within_its_limits(self):
        low, high = limits()
        names = groups()
        # Which way each group goes under the left lean (the right lean is the other way).
        left_way = {"smokers": -1, "public_sector": 1, "trade_unionists": 1, "home_owners": -1, "socialists": -1,
                    "capitalists": 1}
        for side, sign in (("left", 1), ("right", -1)):
            _, months = term(tuple(leans()[side].items()), 181)
            for m in months:
                for g, key in enumerate(names):
                    d = m["drift"][g]
                    self.assertGreaterEqual(d, low[g] - 1e-12, (side, key))
                    self.assertLessEqual(d, high[g] + 1e-12, (side, key))
                    if key not in DRIFTING:
                        self.assertEqual(d, 1.0, (side, key))
            end = months[-1]["drift"]
            for key, way in left_way.items():
                moved = end[names.index(key)] - 1.0
                self.assertGreater(moved * way * sign, 0.02, (side, key))
            # Slow: after a year no group has gone half of the way it goes in fifteen.
            year = months[12]["drift"]
            for key in ("trade_unionists", "home_owners", "socialists", "capitalists"):
                g = names.index(key)
                self.assertLess(abs(year[g] - 1.0), abs(end[g] - 1.0) / 2, (side, key))

    def test_a_group_drifts_back_when_the_policy_is_undone(self):
        sim = Simulation(model(), seed=SEED, params=FREE, commands={1: {"trade_union_law": 2}, 61: {"trade_union_law": 1}})
        rows = sim.run(61)
        g = groups().index("trade_unionists")
        after_a_term = sim.column("group_drift")[g]
        sim.run(60)
        back = sim.column("group_drift")[g]
        self.assertLess(after_a_term, 0.95)
        self.assertGreater(back, after_a_term + 0.02)
        self.assertTrue(rows)

    def test_a_group_that_has_grown_counts_for_more(self):
        """A stance move once handed out no votes of its own. After years of a lean to the market,
        socialists have grown and capitalists shrunk, so the lean costs the government on balance."""
        sim, months = term(tuple(leans()["right"].items()), 49)
        voters, belief = sim.column("voters"), sim.column("belief_standing")
        mean = sum(v * b for v, b in zip(voters, belief)) / sum(voters)
        self.assertLess(months[-1]["row"]["stance_state"], -1.0)
        self.assertLess(mean, -0.01)
