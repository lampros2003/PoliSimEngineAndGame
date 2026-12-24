"""The rest of 2017 to 2019 in the 2017 game (docs/S43-PLAN.md).

Pledges (models/uk2017/pledges.toml, written by tools/uk/pledges.py): each 2017 scenario offers a
short set the model measures, shaded by wing. Pledges are made in May 2017, before the election of
June 2017; that election does not judge them and they count to the next one, a whole Parliament
away. A term of doing nothing keeps none; a determined plan keeps each. An election called early
judges them in full on their course so far.

The words: no doc, label or text a player reads in the 2017 game names 2024 or 2025.
"""

from __future__ import annotations

import re
import tomllib
import unittest
from pathlib import Path

from tests.support import CONSERVATIVE, MODS_2017, UK2017, played
from engine import Model, Simulation, load_scenario
from pledges import PLEDGES_2017

SCENARIOS = UK2017 / "scenarios"
MODS = MODS_2017["conservative"]
ROWS = [p[0] for p in PLEDGES_2017]
ELECTION = 60  # May 2022, the next general election after June 2017's, with no early one
# One determined plan for each pledge, set from the start: each costs money, votes or both.
# ("x", k) scales the 2017 setting; ("=", v) sets it.
PLANS = {
    "waiting_list": {"spending_health": ("x", 1.08), "spending_social_care": ("x", 1.05)},
    # The two-child limit now reaches only children born since April 2017, so ending it lowers
    # poverty slowly, as DWP has it. The child element carries more of both plans (35% more, was 20%).
    # The limit now adds to child poverty each year it stands, so ending it keeps poverty from rising and
    # no longer lowers it below 2017's; both plans end the benefit freeze as well.
    "poverty_rate": {"uc_child": ("x", 1.35), "uc_child_limit": ("=", 4), "working_age_uprating": ("=", 1), "basic_rate": ("=", 0.21)},
    "child_poverty_rate": {"uc_child": ("x", 1.35), "uc_child_limit": ("=", 4), "working_age_uprating": ("=", 1),
                           "child_benefit_eldest": ("x", 1.25)},
    # Planning rules eased to the green belt line, not past it (a careful player keeps
    # out of a National Taboo), and more for social homes: £500m a year, not £300m.
    "homes_built": {"planning_rules": ("=", 3), "social_housing": ("=", 5e8)},
    "crime_incidents": {"spending_public_order": ("x", 1.15), "sentencing": ("=", 3)},
    "emissions": {"carbon_price": ("=", 80), "insulation_programme": ("=", 3e8), "onshore_wind": ("=", 1)},
    "net_migration_annual": {"visa_threshold": ("=", 38000)},
    # A penny on income tax and on VAT, from February 2019 once the deal has passed
    # (DEAL, AFTER_THE_DEAL): a tax rise before the vote costs the deal the party's votes.
    # A point and a half on VAT, not a point: a tax rise now slows spending as the OBR has
    # it, and with one point the deficit falls just short (0.97 of the way).
    "budget_balance": {"basic_rate": ("=", 0.21), "vat_rate": ("=", 0.215)},
}
# The answers of a careful player: on Brexit the answer with the largest majority the
# sheet states, elsewhere these (the rest their first). With them the deal passes in January 2019.
# The deficit pledge is kept with a deal and a plan; with the deal alone it is not.
# With the NHS a National Taboo (its waiting list counts half again), a careful player
# takes the larger NHS settlement, 3.4% a year, as the government did in June 2018:
# with 2% the whips count the deal one vote short in December 2018.
# And in October 2018 a Budget that cuts taxes for middle earners, as the real one
# did (it raised the personal allowance and the higher-rate threshold a year early). With the
# records rebuilt and the first answer, spending on services, the whips count the deal a vote short.
DEAL = {"events_talks_open": 2, "events_cladding": 2, "events_credit_wait": 3, "events_money_border": 2,
        "events_transition": 2, "events_nhs_birthday": 1, "events_building_safety": 2, "events_budget_2018": 2,
        "events_final_text": 3, "events_deal_vote": 1}
AFTER_THE_DEAL = 21


def careful(row: dict, name: str, answers: int) -> int:
    """The answer a careful player gives (DEAL)."""
    stated = [row.get(f"{name}_majority_{k}") for k in range(1, 6)]
    stated = [m for m in stated if m is not None]
    if stated:
        return max(range(len(stated)), key=lambda k: stated[k]) + 1
    return DEAL.get(name, 1)


# The plans that can run together (the tax rises of the deficit's plan and the cut in the basic
# rate of poverty's pull against each other).
TOGETHER = [r for r in ROWS if r not in ("budget_balance", "poverty_rate")]


def run(model: Model, scenario, levers=None, pledges=ROWS, months=ELECTION + 1, answer=None, since=0):
    """The Conservative 2017 game with these pledges made and these settings from the start (or from the month
    `since`), every question given `answer` (left unanswered with None;
    or a function of the row and the question's name). Returns the rows."""
    params = {**scenario.params, **{f"pledge_{r}": True for r in pledges}}
    settings = dict(scenario.levers)
    for name, (how, value) in (levers or {}).items():
        settings[name] = round(model.symbols[name].initial * value, 2) if how == "x" else value
    later = {k: v for k, v in settings.items() if k not in scenario.levers} if since else {}
    sim = Simulation(model, scenario.seed, scenario.preset, params, dict(scenario.levers) if since else settings, {})
    if since:
        sim.commands.setdefault(since, {}).update(later)
    return [row for row, _ in played(sim, months, answer)]


def offered(path: Path) -> list[str]:
    """A scenario's pledges on offer: its own [play.pledges], else those of the file it is from."""
    play = tomllib.loads(path.read_text(encoding="utf-8")).get("play", {})
    if "offered" in play.get("pledges", {}):
        return play["pledges"]["offered"]
    return offered(path.parent / play["from"])


class Pledges(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(CONSERVATIVE)
        cls.model = Model(CONSERVATIVE, mods=MODS)
        cls.nothing = run(cls.model, cls.scenario)
        cls.none_made = run(cls.model, cls.scenario, pledges=[], months=3)

    def test_each_scenario_offers_pledges_the_model_measures(self):
        settings = tomllib.loads(CONSERVATIVE.read_text(encoding="utf-8"))["play"]["pledges"]
        self.assertEqual(settings["choose"], 3)
        # A pledge's own stake is small (three kept add about 1 point at the election)
        # and a broken one costs trust beside it, both as measured (docs/S49-PLAN.md); it was 0.015.
        self.assertEqual(settings["stake"], 0.0033)
        self.assertEqual(settings["trust"], 0.0064)
        self.assertEqual(settings["salience"], 1.5)
        lists = {}
        for path in sorted(SCENARIOS.glob("2017_*.toml")):
            with self.subTest(scenario=path.name):
                rows = offered(path)
                self.assertGreaterEqual(len(rows), 5)
                self.assertTrue(set(rows) <= set(ROWS), rows)
                lists[path.stem] = tuple(rows)
        self.assertEqual(len(set(lists.values())), len(lists), "each wing shades its own list")

    def test_no_pledge_is_met_at_the_start(self):
        for row, *_ in PLEDGES_2017:
            with self.subTest(pledge=row):
                self.assertLess(self.nothing[0][f"pledge_{row}_progress"], 1.0)

    def test_pledges_count_from_the_election_of_june_2017(self):
        rows = self.nothing
        self.assertEqual([r["pledge_opening"] for r in rows[:3]], [True, True, False])
        self.assertEqual([r["pledge_months_ahead"] for r in rows[:3]], [60, 59, 58])
        self.assertEqual([r["pledge_weight"] for r in rows[:3]], [0.0, 0.0, 0.0])
        # The June 2017 election is the same with every pledge made as with none.
        self.assertTrue(rows[1]["election_now"])
        self.assertEqual(rows[1]["own_support"], self.none_made[1]["own_support"])

    def test_a_term_of_doing_nothing_keeps_none(self):
        last = self.nothing[ELECTION]
        self.assertTrue(last["election_now"])
        self.assertEqual(last["pledge_weight"], 1.0)
        for row in ROWS:
            with self.subTest(pledge=row):
                self.assertFalse(last[f"pledge_{row}_on_course"], last[row])

    def test_a_later_limit_on_the_waiting_list_takes_money(self):
        """A term of doing nothing keeps no pledge made for the next term either: the first term's limit, asked for
        again, was kept by doing nothing. More for the NHS keeps it."""
        scenario = load_scenario(CONSERVATIVE)
        scenario.params["side_swing"] = -0.4  # the party wins in 2022
        for plan, kept in ((None, False), (PLANS["waiting_list"], True)):
            with self.subTest(kept=kept):
                rows = run(self.model, scenario, plan, pledges=[], months=ELECTION + 61, answer=careful, since=ELECTION + 3)
                self.assertTrue(rows[ELECTION + 1]["player_governs"] and rows[-1]["election_now"])
                grown = rows[-1]["waiting_list"] - rows[ELECTION]["waiting_list"]
                self.assertEqual(grown <= rows[-1]["pledge_waiting_list_change"], kept, grown)

    def test_a_determined_plan_keeps_each(self):
        together = {k: v for r in TOGETHER for k, v in PLANS[r].items()}
        last = run(self.model, self.scenario, together)[ELECTION]
        for row in TOGETHER:
            with self.subTest(pledge=row):
                self.assertTrue(last[f"pledge_{row}_on_course"], last[row])
        with self.subTest(pledge="poverty_rate"):
            self.assertTrue(run(self.model, self.scenario, PLANS["poverty_rate"])[ELECTION]["pledge_poverty_rate_on_course"])
        # The deficit's plan once the deal has passed; the deal alone does not keep it.
        with self.subTest(pledge="budget_balance"):
            kept = run(self.model, self.scenario, PLANS["budget_balance"], answer=careful, since=AFTER_THE_DEAL)
            self.assertEqual(kept[AFTER_THE_DEAL - 1]["events_brexit_stage"], 0)
            self.assertTrue(kept[AFTER_THE_DEAL - 1]["events_passed_now"] or kept[AFTER_THE_DEAL - 2]["events_passed_now"])
            self.assertEqual(kept[ELECTION]["events_brexit_stage"], 1)
            self.assertTrue(kept[ELECTION]["election_now"])
            self.assertTrue(kept[ELECTION]["pledge_budget_balance_on_course"], kept[ELECTION]["budget_balance"])
            alone = run(self.model, self.scenario, answer=careful)[ELECTION]
            self.assertEqual(alone["events_brexit_stage"], 1)
            self.assertFalse(alone["pledge_budget_balance_on_course"], alone["budget_balance"])

    def test_later_elections_fall_in_may(self):
        # June 2017, May 2022, May 2027: the first Parliament is 59 months long, the next 60.
        sim = Simulation(self.model, self.scenario.seed, self.scenario.preset, self.scenario.params, self.scenario.levers, {})
        rows = sim.run(ELECTION + 61)
        self.assertEqual([r["step"] for r in rows if r["election_now"]], [1, ELECTION, ELECTION + 60])
        for held, months in ((1, 59), (ELECTION, 60)):
            with self.subTest(election=held):
                self.assertEqual(rows[held]["parliament_next"], months)
                self.assertEqual(rows[held + 1]["months_to_election"], months - 1)

    def test_an_early_election_judges_them_in_full(self):
        # Every question given its first answer: the deal falls and the government calls an election.
        made = run(self.model, self.scenario, months=30, answer=1)
        early = next(r["step"] for r in made if r["election_now"] and r["step"] > 1)
        self.assertLess(early, ELECTION)
        self.assertEqual(made[early]["pledge_weight"], 1.0)
        none = run(self.model, self.scenario, pledges=[], months=early + 1, answer=1)
        broken = sum(not made[early][f"pledge_{r}_on_course"] for r in ROWS)
        kept = len(ROWS) - broken
        moved = made[early]["own_support"] - none[early]["own_support"]
        self.assertLess(moved, 0.0) if broken > kept else self.assertGreater(moved, 0.0)
        self.assertLessEqual(abs(moved), 0.015 * len(ROWS) + 1e-9)

    def test_a_deal_voted_down_costs_the_government(self):
        # Each defeat of the deal, up to three, lowers the government's standing until
        # the country leaves. With the first answers the deal falls; by the early election the
        # defeats cost the party 1 to 4 points of its vote.
        made = run(self.model, self.scenario, months=30, answer=1)
        early = next(r["step"] for r in made if r["election_now"] and r["step"] > 1)
        self.assertGreaterEqual(made[early - 1]["events_defeats"], 2)
        scenario = load_scenario(CONSERVATIVE)
        scenario.params["events_defeat_effect"] = 0.0
        spared = run(self.model, scenario, months=early + 1, answer=1)
        cost = spared[early - 1]["own_support"] - made[early - 1]["own_support"]
        self.assertGreater(cost, 0.01)
        self.assertLess(cost, 0.04)
        self.assertEqual(made[1]["own_support"], spared[1]["own_support"])


# A year the 2017 game must not name: the 2024 model's base year and the 2025 game's start. The run
# goes on to 2022, so no date in play is 2024 or 2025; a text that must name one goes in DATES.
LATER = re.compile(r"\b202[45]\b")
DATES: set[str] = set()
SHOWN = ("label", "doc", "summary", "title", "text", "words", "name", "aim", "core")


def words(node, path=()):
    """Every string a player may read in a TOML table: labels, docs, a question's texts."""
    if isinstance(node, dict):
        for key, value in node.items():
            yield from words(value, (*path, key))
    elif isinstance(node, list):
        for i, value in enumerate(node):
            yield from words(value, (*path, str(i)))
    elif isinstance(node, str) and path and (path[-1] in SHOWN or "labels" in path or "levels" in path):
        yield ".".join(path), node


class Words(unittest.TestCase):
    def test_no_word_of_the_2017_game_names_2024_or_2025(self):
        files = [p for p in sorted(UK2017.rglob("*.toml")) if "golden" not in p.parts and "households" not in p.parts]
        found = []
        for path in files:
            table = tomllib.loads(path.read_text(encoding="utf-8"))
            for kind in ("var", "state", "param", "flow", "stock"):
                # an element with no label is not shown on the board, and its doc is the modeller's
                for name, element in list(table.get(kind, {}).items()):
                    if "label" not in element:
                        table[kind].pop(name)
            for where, text in words(table):
                if LATER.search(text) and text not in DATES:
                    found.append(f"{path.relative_to(UK2017)}: {where}: {text[:100]}")
        self.assertEqual(found, [], "\n".join(found))


if __name__ == "__main__":
    unittest.main()
