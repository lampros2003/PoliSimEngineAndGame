"""The 2017 game's issues by the state of the country, and its pledges as salience and trust
(stages S49.3 and S49.4, docs/S49-PLAN.md, "S49.3 to S49.5, as built").

Each issue (models/uk2017/politics.toml, written by tools/uk/issues.py) is one statistic the model
has. When it gets worse the government loses votes for it, and the kinds of voter who care more
lose more: renters over housing, Leave voters over immigration, older voters over the NHS. A
pledge on an issue makes it count half again as much for every voter. A pledge broken costs
trust with every voter until the next election; a pledge kept is worth little of itself.
"""

from __future__ import annotations

import csv
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from engine import Model, Simulation, load_scenario  # noqa: E402
import issues  # noqa: E402
import voters  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK2017 = ROOT / "models" / "uk2017"
CONSERVATIVE = UK2017 / "scenarios" / "2017_conservative.toml"
MODS = [UK2017 / "cabinet_conservative", UK2017 / "party", UK2017 / "brexit"]
MONTHS = 22  # to early 2019: before any early election, which would set the issues' base again
KEYS = [i[0] for i in issues.ISSUES]
# One change for the worse to each issue's statistic, from the start: (the issue, its statistic,
# the levers). Each also does other things; the test reads only its own issue's term.
WORSE = [
    ("nhs", "waiting_list", {"spending_health": ("x", 0.9)}),
    ("crime", "crime_incidents", {"spending_public_order": ("x", 0.8)}),
    ("immigration", "net_migration_annual", {"visa_threshold": ("=", 20000)}),
    # Stage S49.11: rents read all the homes there are, so the strictest planning rules alone move
    # them 0.1% by early 2019 (0.4% while rents read a year's building). More people come too.
    ("housing", "real_rents", {"planning_rules": ("=", 0), "visa_threshold": ("=", 20000)}),
    ("poverty", "poverty_rate", {"uc_child": ("x", 0.7)}),
    ("environment", "emissions", {"fuel_duty": ("=", 20.0)}),
    ("schools", "school_attainment", {"spending_education": ("x", 0.85)}),
]

AT_ONCE = {"uc_child"}


def run(model, scenario, levers=None, pledges=(), months=MONTHS):
    """The Conservative game with these settings, every question given its first answer. Returns
    the rows and the run. A setting that works at once (poverty's) is set in August 2017, after
    the election, so that the issue's base is from before it; the rest from the start, since a
    bill to cut the police or fuel duty would not pass the Commons."""
    params = {**scenario.params, **{f"pledge_{r}": True for r in pledges}}
    settings = dict(scenario.levers)
    later = {}
    for name, (how, value) in (levers or {}).items():
        value = round(model.symbols[name].initial * value, 2) if how == "x" else value
        if name in AT_ONCE:
            later[name] = value
        else:
            settings[name] = value
    sim = Simulation(model, scenario.seed, scenario.preset, params, settings, {})
    if later:
        sim.commands.setdefault(3, {}).update(later)
    names = [d["name"] for d in model.dilemmas]
    rows = []
    for _ in range(months):
        row = sim.step()
        rows.append(row)
        for name in names:
            if row.get(name + "_open"):
                sim.commands.setdefault(sim.steps_done, {})[name] = 1
    return rows, sim


class Issues(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(CONSERVATIVE)
        cls.model = Model(CONSERVATIVE, mods=MODS)
        cls.base, cls.base_sim = run(cls.model, cls.scenario)

    def test_each_issue_made_worse_costs_votes(self):
        last = self.base[-1]
        for key, row, levers in WORSE:
            with self.subTest(issue=key):
                worse, _ = run(self.model, self.scenario, levers)
                better = 1.0 if dict((k, d) for k, _, _, _, d, _, _, _ in issues.ISSUES)[key] > 0 else -1.0
                moved = (float(worse[-1][row]) / float(last[row]) - 1.0) * better
                self.assertLess(moved, -0.002, (key, worse[-1][row], last[row]))
                self.assertFalse(any(r["election_now"] for r in worse[2:] + self.base[2:]))
                self.assertLess(worse[-1][f"approval_part_{key}"], last[f"approval_part_{key}"] - 0.0001,
                                (key, worse[-1][f"approval_part_{key}"], last[f"approval_part_{key}"]))

    def test_the_issues_add_up_to_their_term(self):
        last = self.base[-1]
        self.assertAlmostEqual(sum(last[f"approval_part_{k}"] for k in KEYS), last["approval_part_services"], places=9)

    def test_who_cares_more_loses_more(self):
        # The groups' drivers (each issue's term, on average over the group's adults).
        groups = [g[0] for g in voters.GROUPS] + [g[0] for g in voters.REFERENDUM_GROUPS]
        at = {g: groups.index(g) for g in groups}
        for key, row, levers, more, less in (
                ("housing", "real_rents", {"planning_rules": ("=", 0), "visa_threshold": ("=", 20000)}, "renters", "home_owners"),
                ("immigration", "net_migration_annual", {"visa_threshold": ("=", 20000)}, "leave", "remain"),
                ("nhs", "waiting_list", {"spending_health": ("x", 0.9)}, "pensioners", "young")):
            with self.subTest(issue=key):
                worse, sim = run(self.model, self.scenario, levers)
                # Stage S49.11: against the same month of the plain game, where rents fall against prices.
                driver = [sim.evaluate(d) - self.base_sim.evaluate(d) for d in
                          (f"group_driver_{key}[group: {at[more]}]", f"group_driver_{key}[group: {at[less]}]")]
                self.assertLess(driver[0], driver[1], (key, more, less, driver))
                self.assertLess(driver[0], 0.0)

    def test_the_weights_follow_the_sources(self):
        # politics/issue_weights.csv: utility per span, by kind of voter. The Ipsos shares of 2017 set
        # the order of the issues on average: the NHS first, then immigration, then schools.
        weights: dict[str, dict[int, float]] = {k: {} for k in KEYS}
        with open(UK2017 / "politics" / "issue_weights.csv", newline="", encoding="utf-8") as handle:
            for r in csv.DictReader(handle):
                weights[r["issue"]][int(r["voter_type"])] = float(r["value"])
        types = voters.voter_types()
        mean = {k: sum(w.values()) / len(w) for k, w in weights.items()}
        self.assertGreater(mean["nhs"], mean["immigration"])
        self.assertGreater(mean["immigration"], mean["schools"])
        self.assertGreater(mean["schools"], mean["environment"])

        def average(key, keep):
            chosen = [weights[key][t] for t, kind in enumerate(types) if keep(*kind)]
            return sum(chosen) / len(chosen)
        # Wales weighs the NHS more than Scotland (55% against 45% in 2017); London weighs housing
        # most; the old weigh the NHS more than the young; the poorest fifth weighs crime more than
        # the richest (social grades DE 15% against AB 8%).
        self.assertGreater(average("nhs", lambda r, a, q, w: r == 9), average("nhs", lambda r, a, q, w: r == 10))
        self.assertGreater(average("housing", lambda r, a, q, w: r == 6), average("housing", lambda r, a, q, w: r != 6))
        self.assertGreater(average("nhs", lambda r, a, q, w: a == 4), average("nhs", lambda r, a, q, w: a == 0))
        self.assertGreater(average("crime", lambda r, a, q, w: q == 0), average("crime", lambda r, a, q, w: q == 4))
        # The scale: the issues' weights are anchored to the fitted effect of unemployment.
        self.assertAlmostEqual(issues.anchor(-2.0) * issues.JOBS_SHARE / issues.JOBS_SPAN, 2.0 * issues.ANCHOR_SHARE)


class Pledges(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(CONSERVATIVE)
        cls.model = Model(CONSERVATIVE, mods=MODS)

    def test_a_pledge_raises_its_issues_weight_for_every_voter(self):
        rows, sim = run(self.model, self.scenario, pledges=["waiting_list", "budget_balance"], months=3)
        salience = [sim.evaluate(f"issue_salience[issue: {k}]") for k in range(len(KEYS))]
        self.assertEqual(salience, [1.5 if k == "nhs" else 1.0 for k in KEYS])
        # The NHS's term is half again as large with the pledge, for every kind of voter.
        plain, other = run(self.model, self.scenario, months=3)
        self.assertAlmostEqual(rows[-1]["approval_part_nhs"], 1.5 * plain[-1]["approval_part_nhs"],
                               delta=0.02 * abs(plain[-1]["approval_part_nhs"]) + 1e-6)
        # The deficit pledge does the same for the public finances.
        self.assertAlmostEqual(sim.evaluate("sum(voter_finances, voter_type)"),
                               1.5 * other.evaluate("sum(voter_finances, voter_type)"), delta=1e-6 + 1e-3 * abs(other.evaluate("sum(voter_finances, voter_type)")))

    def test_a_broken_pledge_costs_trust_until_the_next_election(self):
        # Every question given its first answer: the deal falls and an early election judges the
        # pledges in full. Each broken costs its stake and trust; after that election the trust
        # stays lost, and the stakes are gone.
        made = ["waiting_list", "crime_incidents", "homes_built"]
        rows, sim = run(self.model, self.scenario, pledges=made, months=40)
        early = next(r["step"] for r in rows if r["election_now"] and r["step"] > 1)
        broken = rows[early]["pledges_broken"]
        self.assertGreaterEqual(broken, 2.0)
        stake, trust = sim.evaluate("pledge_stake"), sim.evaluate("pledge_trust")
        self.assertAlmostEqual(rows[early]["pledge_effect"], stake * (3 - 2 * broken) - trust * broken)
        after = rows[early + 2]
        self.assertEqual(after["pledges_broken_held"], broken)
        self.assertAlmostEqual(after["pledge_effect"], -trust * broken)
        self.assertGreater(trust, stake)
        # Its own stake is small: three kept are worth at most 1.5 points (a utility of about 0.06).
        self.assertLessEqual(3 * stake, 0.06)


if __name__ == "__main__":
    unittest.main()
