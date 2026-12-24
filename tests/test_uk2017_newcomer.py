"""A sensible first game of the 2017 term, on both sides.

Four plans that a person who follows UK politics would try without knowing the model, each played to
the election of May 2022:

- services: more for the NHS, schools and police, paid for with a penny on income tax;
- tax_cuts: lower taxes, after the plain bill for each pledge that needs money;
- keep_pledges: change little but what the pledges need; once a year look at where each pledge is
  heading by the election, as the game shows it, and take one more step on those that fall short;
- manifesto: the main lines of the party's own manifesto of June 2017.

A newcomer passes a bill at most every fourth month (some eleven changes a term, as people played it),
the pledged ones first, and gives up on one the Commons turned down twice. Half the questions are
answered by the figures on the sheet and half by taste; the votes on the deal by the whips' count.

The tests hold the share of terms these plans keep office inside a wide band, on each side and
together; that the pledges on offer can be kept by plain bills; and that the causes of approval the
game shows add up to its change.
"""

from __future__ import annotations

import random
import unittest

from tests.support import MODS_2017, UK2017
from engine import Model, Simulation, load_scenario
from tests.test_uk2017_balance import ELECTION, ISSUES, PARTS, careful_answer, num

SEEDS = (0, 1, 2, 3)
PACE = 4  # months between bills
RESERVE = 20.0  # the capital a newcomer keeps back
BY_THE_SHEET = 0.5  # the share of the other questions answered by the figures on the sheet, not by taste
DEAL = ("events_deal_vote", "events_crossroads", "events_deadline")
MONTH = 25_000_000  # £300m a year, a month

# Longer sentences alone never kept the crime pledge (0 terms of 32) and 10,000 more police keep it in all,
# so a plan that pledges crime takes the police.
# ("x", k) scales the 2017 setting; ("=", v) sets it.
SERVICES = [("spending_health", "x", 1.05), ("police_officers", "=", 133000), ("planning_rules", "=", 3),
            ("social_housing", "=", MONTH), ("basic_rate", "=", 0.21), ("spending_education", "x", 1.05)]
PLANS = {
    "conservative": {
        "services": (["waiting_list", "crime_incidents", "homes_built"], SERVICES),
        "tax_cuts": (["budget_balance", "net_migration_annual", "crime_incidents"],
                     [("corporation_tax_rate", "=", 0.17), ("visa_threshold", "=", 35000), ("police_officers", "=", 133000),
                      ("personal_allowance", "=", 12500), ("basic_rate", "=", 0.19)]),
        "keep_pledges": (["net_migration_annual", "budget_balance", "homes_built"], None),
        "manifesto": (["net_migration_annual", "budget_balance", "homes_built"],
                      [("visa_threshold", "=", 35000), ("corporation_tax_rate", "=", 0.17), ("social_housing", "=", MONTH),
                       ("spending_health", "x", 1.05), ("personal_allowance", "=", 12500), ("spending_education", "x", 1.03),
                       ("energy_price_cap", "=", 1), ("national_living_wage", "=", 8.75), ("state_pension_uprating", "=", 2),
                       ("winter_fuel_payment", "=", 1)]),
    },
    "labour": {
        "services": (["waiting_list", "homes_built", "crime_incidents"], SERVICES),
        "tax_cuts": (["crime_incidents", "homes_built", "waiting_list"],
                     [("spending_health", "x", 1.05), ("police_officers", "=", 133000), ("planning_rules", "=", 3),
                      ("personal_allowance", "=", 12500), ("basic_rate", "=", 0.19), ("vat_rate", "=", 0.19)]),
        "keep_pledges": (["waiting_list", "child_poverty_rate", "poverty_rate"], None),
        "manifesto": (["waiting_list", "child_poverty_rate", "homes_built"],
                      [("spending_health", "x", 1.05), ("working_age_uprating", "=", 1), ("social_housing", "=", 83_000_000),
                       ("corporation_tax_rate", "=", 0.26), ("additional_threshold", "=", 80000), ("tuition_fee_cap", "=", 0),
                       ("police_officers", "=", 133000), ("rail_ownership", "=", 1), ("national_living_wage", "=", 9.5),
                       ("spending_education", "x", 1.05), ("school_fees_vat", "=", 0.2)]),
    },
}
# The steps toward each pledge, the plainest first.
STEPS = {
    "waiting_list": [("spending_health", "x", 1.03), ("spending_health", "x", 1.06), ("spending_health", "x", 1.09)],
    "homes_built": [("social_housing", "=", MONTH), ("planning_rules", "=", 3), ("social_housing", "=", 2 * MONTH)],
    "net_migration_annual": [("visa_threshold", "=", 33000), ("visa_threshold", "=", 36000), ("visa_threshold", "=", 39000)],
    "budget_balance": [("corporation_tax_rate", "=", 0.20), ("vat_rate", "=", 0.21), ("basic_rate", "=", 0.21)],
    "child_poverty_rate": [("working_age_uprating", "=", 1), ("uc_child_limit", "=", 4), ("uc_child", "x", 1.15),
                           ("uc_child", "x", 1.30)],
    "crime_incidents": [("police_officers", "=", 133000), ("spending_public_order", "x", 1.05)],
    "emissions": [("carbon_price", "=", 40), ("insulation_programme", "=", MONTH), ("onshore_wind", "=", MONTH)],
}
STEPS["poverty_rate"] = STEPS["child_poverty_rate"]


def side_of(side: str):
    """The model and the scenario of a side's middle wing."""
    path = UK2017 / "scenarios" / f"2017_{side}.toml"
    return Model(path, mods=MODS_2017[side]), load_scenario(path)


def term(model: Model, scenario, side: str, plan: str, seed: int, months=ELECTION, watch=lambda sim, row: None) -> list[dict]:
    """One term played by a newcomer's plan. Returns the rows; `watch` is called with each."""
    rng = random.Random(seed * 7919 + 13)
    pledges, bills = PLANS[side][plan]
    typed = lambda lever, how, v: round(model.symbols[lever].initial * v, 2) if how == "x" else v  # noqa: E731
    sim = Simulation(model, seed, scenario.preset, {**scenario.params, **{f"pledge_{p}": True for p in pledges}},
                     scenario.levers, {})
    options = {d["name"]: len(d["options"]) for d in model.dilemmas}
    steps, tries, rows = {p: 1 for p in pledges}, {}, []
    for month in range(months + 1):
        row = sim.step()
        rows.append(row)
        watch(sim, row)
        capital = num(row, "political_capital")
        if plan == "keep_pledges":
            if 12 <= month < ELECTION and month % 12 == 0:
                ahead = sim.fork().run(ELECTION - month)[-1]
                for p in pledges:
                    if ahead[f"pledge_{p}_progress"] < 1.0:
                        steps[p] = min(steps[p] + 1, len(STEPS[p]))
            bills = list({lever: (lever, how, v) for p in pledges for lever, how, v in STEPS[p][:steps[p]]}.values())
        if month >= 2 and month % PACE == 2 and capital >= RESERVE:
            for lever, how, v in bills:
                value = typed(lever, how, v)
                if abs(num(row, lever) - float(value)) > 1e-6 and tries.get((lever, value), 0) < 2:
                    sim.commands.setdefault(sim.steps_done, {})[lever] = value
                    tries[lever, value] = tries.get((lever, value), 0) + 1
                    break
        for name, n in options.items():
            if row.get(name + "_open"):
                paid = [k for k in range(1, n + 1) if capital + num(row, f"{name}_capital_{k}") >= 0] or [n]
                by_the_sheet = name in DEAL or rng.random() < BY_THE_SHEET
                k = careful_answer(row, name, n, capital, rng) if by_the_sheet else rng.choice(paid)
                sim.commands.setdefault(sim.steps_done, {})[name] = k
                capital += num(row, f"{name}_capital_{k}")
    return rows


class Newcomer(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.last = {}
        cls.first = {}
        for side, plans in PLANS.items():
            model, scenario = side_of(side)
            for plan in plans:
                for seed in SEEDS:
                    rows = term(model, scenario, side, plan, seed)
                    cls.first[side, plan, seed], cls.last[side, plan, seed] = rows[0], rows[ELECTION]

    def share(self, side=None) -> float:
        held = [bool(row["player_governs"]) for (s, _, _), row in self.last.items() if side in (None, s)]
        return sum(held) / len(held)

    def test_a_newcomer_holds_office_in_some_terms_and_loses_others(self):
        # Over 16 seeds a plan, 44 of 64 terms for the Conservatives and 34 of 64 for Labour. A wide
        # band, so a change elsewhere in the model does not fail it by chance.
        self.assertGreaterEqual(self.share(), 0.35)
        self.assertLessEqual(self.share(), 0.85)
        for side in PLANS:
            with self.subTest(side=side):
                self.assertGreaterEqual(self.share(side), 0.25)
                self.assertLessEqual(self.share(side), 0.95)

    def test_a_newcomer_can_keep_pledges(self):
        # A plan that watches its pledges keeps more than one of three on average; it kept none before the
        # targets were set within reach of plain bills.
        for side in PLANS:
            with self.subTest(side=side):
                broken = [self.last[side, "keep_pledges", seed]["pledges_broken"] for seed in SEEDS]
                self.assertLess(sum(broken) / len(broken), 2.5)

    def test_the_causes_add_up_to_the_change_in_approval(self):
        # Parliament and election night list these causes. Read one at a time they leave out a little where
        # several move the same voters at once, which the game shows under "Other causes".
        for key, last in self.last.items():
            with self.subTest(game=key):
                moved = last["own_support"] - self.first[key]["own_support"]
                named = last["approval_part_voters"] + sum(last[f"approval_part_{p}"] for p in PARTS if p != "services") \
                    + sum(last[f"approval_part_{p}"] for p in ISSUES)
                self.assertAlmostEqual(named, moved, delta=0.01)

    def test_a_government_is_formed_by_the_seats_the_board_shows(self):
        # Your party governs after an election when its seats and its partners' reach a majority, on both sides.
        for key, last in self.last.items():
            with self.subTest(game=key):
                self.assertTrue(last["election_now"])
                self.assertEqual(bool(last["player_governs"]), last["player_side_seats"] >= 322)


if __name__ == "__main__":
    unittest.main()
