"""Stage S30.2: a slow drift (docs/S30-PLAN.md, point 2; models/uk/politics/README.md, "A slow
drift"). A few groups grow and shrink with policy, slowly and within limits. Stage S34: the core
vote is gone, and every month's vote is the fitted logit. Each test says in its name what it checks."""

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
# about 6% of the vote.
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
    """Each month's vote intention and group drift, with `settings` from the second month."""
    sim = Simulation(model(), seed=SEED, params=FREE, commands={1: dict(settings)} if settings else None)
    out = []
    for _ in range(months):
        row = sim.step()
        out.append({"row": row, "intention": sim.column("vote_intention"),
                    "drift": sim.column("group_drift")})
    return sim, out


def groups():
    return model().dims["group"].members


def limits():
    sim = Simulation(model(), seed=SEED)
    return sim.column("drift_low"), sim.column("drift_high")


class TheFirstMonth(unittest.TestCase):
    def test_the_first_month_is_the_fitted_logit_with_no_drift(self):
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
        # Recorded from the model as it stood before the drift (commit 320bd2a).
        sim = Simulation(model(), seed=SEED)
        row = sim.step()
        self.assertEqual(row["government_support"], 0.33850377288353417)
        self.assertEqual(row["turnout"], 0.5973787605587949)
        self.assertEqual(sim.column("vote_intention"), [
            0.33850377288353417, 0.23730173192071088, 0.12221588950986736, 0.14237650786087871, 0.06783543959678548,
            0.024384308919977386, 0.006434298448904485, 0.025647233697722194, 0.03530081716161908])


class TheFittedVote(unittest.TestCase):
    def test_every_months_vote_is_the_fitted_logit(self):
        """Stage S34: no share of a choice is held. After two years of the worst government and a
        scandal, each voter type's choice is still the logit of its utilities."""
        params = {**FREE, "scandal_sure_government_month": 4}
        sim = Simulation(model(), seed=SEED, params=params, commands={1: dict(WORST)})
        for t in range(25):
            row = sim.step()
            for d in (d["name"] for d in model().dilemmas):
                if row.get(d + "_open"):
                    sim.commands[t + 1] = {**sim.commands.get(t + 1, {}), d: 1}
        utility, choice = sim.column("utility"), sim.column("choice")
        for t in range(len(choice) // OPTIONS):
            weights = [math.exp(u) for u in utility[t * OPTIONS:(t + 1) * OPTIONS]]
            total = sum(weights)
            for o in range(OPTIONS):
                self.assertAlmostEqual(choice[t * OPTIONS + o], weights[o] / total, delta=1e-14)
        self.assertLess(row["government_support"], 0.15)  # the worst government is punished hard
        for name in ("core_vote", "own_core", "core_choice", "core_weight", "core_share"):
            self.assertNotIn(name, model().symbols)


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

    def test_the_laws_rows_add_up_where_groups_have_drifted(self):
        """Stage S30: after four years of the right lean, with groups up to a tenth bigger or
        smaller, each group's law rows (group_laws.toml) still add up to its mean of the policies'
        standing and the stances, worked out from the voter types."""
        import tomllib
        web = tomllib.loads((UK / "scenarios" / "2025.toml").read_text(encoding="utf-8"))["play"]["web"]
        sim, _ = term(tuple(leans()["right"].items()), 49)
        self.assertGreater(max(abs(d - 1.0) for d in sim.column("drift_target")), 0.09)
        laws = [sum(cells) for cells in zip(*(sim.column(row) for row in web["group_laws"].values()))]
        voters, member = sim.column("voters"), sim.column("group_member")
        by_type = [p + b for p, b in zip(sim.column("policy_standing"), sim.column("belief_standing"))]
        count = len(member) // len(voters)
        for g, law in enumerate(laws):
            weights = [voters[t] * member[t * count + g] for t in range(len(voters))]
            mean = sum(w * x for w, x in zip(weights, by_type)) / sum(weights)
            self.assertAlmostEqual(law, mean, delta=1e-12, msg=groups()[g])


class TheSlope(unittest.TestCase):
    def test_the_groups_slope_holds_after_a_large_fall(self):
        """Stage S30: group_slope (group_laws.toml) is the rate of each group's approval. After two
        years of the worst government, a tiny rise in every voter type's governing term moves each
        group's approval by the slope times the rise, to a thousandth."""
        def go(wear):
            sim = Simulation(model(), seed=SEED, params={**FREE, "vote_wear_effect": wear}, commands={1: dict(WORST)})
            sim.run(25)
            return sim
        a, b = go(0.0), go(1e-6)
        rise = [y - x for x, y in zip(a.column("governing_term"), b.column("governing_term"))]
        self.assertLess(max(rise) - min(rise), 1e-15)  # the same rise for every voter type
        slope = a.column("group_slope")
        for g, (x, y) in enumerate(zip(a.column("group_approval"), b.column("group_approval"))):
            self.assertAlmostEqual((y - x) / rise[0], slope[g], delta=1e-3 * abs(slope[g]), msg=groups()[g])


class TheScreens(unittest.TestCase):
    def test_the_2025_scenario_names_the_drift_for_the_client(self):
        import tomllib
        web = tomllib.loads((UK / "scenarios" / "2025.toml").read_text(encoding="utf-8"))["play"]["web"]
        symbols = model().symbols
        for part in ("drift", "target", "least", "most"):
            self.assertEqual(symbols[web["group_drift"][part]].dims, ["group"], part)
        self.assertNotIn("core_vote", web)
        entries = {p["key"] for area in web["areas"] for p in area.get("policies", [])}
        stances = {s["row"] for s in web["stances"]}
        movers = web["group_drift_movers"]
        self.assertEqual(set(movers), DRIFTING | {"renters"})
        for group, mover in movers.items():
            self.assertIn(group, groups())
            # Stage S30: an empty mover means no one law moves the group (public sector workers).
            if group == "public_sector":
                self.assertEqual(mover, "", group)
                continue
            self.assertIn(mover, entries | stances, group)
