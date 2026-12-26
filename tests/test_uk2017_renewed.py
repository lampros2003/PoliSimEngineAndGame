"""The pledges of a second and a third term in the 2017 game (tools/uk/pledges.py): each can be broken by doing nothing
and kept with care.

A pledge is offered in May 2017 and again after the elections of 2022 and 2027, each time from where its statistic stands
then. Here both sides play three terms with a deal, after no deal and with Brexit stopped, held in office, in four ways:

- nothing: no policy, the first answer to every question;
- late: nothing until 2022, then with care;
- last: nothing until 2027, then with care;
- careful: with care from the start, each term going on from the last.

A careful player passes the plans of a few pledges (LADDER), one bill a month while the capital holds a reserve, and answers
the questions that bear on a pledge with it in mind (MINDED), the rest as in test_uk2017_balance.

    python3 -m tests.test_uk2017_renewed        prints the table of every pledge, on three seeds
"""

from __future__ import annotations

import random
import sys
import unittest

from tests.support import ENDINGS_2017, MODS_2017, SIDES_2017, load_scenario, opened, played
from tests.test_uk2017_balance import RESERVE, careful_answer, num
from tests.test_uk2017_later import SWING
from tests.test_uk2017_long_run import ENDINGS
from tests.test_uk2017_terms import PLANS, PLEDGES_2017, offered
from engine import run_side_by_side

TRIES = 8  # how often a bill is brought in a term
ELECTIONS = (60, 120, 180)  # May 2022, 2027 and 2032
# What a careful player has each pledge's policies at by the end of each term, against 2017's: PLANS in the first, then more.
# ("x", k) scales the 2017 setting; ("=", v) sets it. Taxes rise by about £40bn a year by the end of the second, as they
# did in the Budget of October 2024. The State Pension age rises by itself, as the law of 2017 had it.
LADDER = {
    "waiting_list": [{"spending_health": ("x", 1.17), "spending_social_care": ("x", 1.1)}, {"spending_health": ("x", 1.26), "spending_social_care": ("x", 1.15)}],
    "poverty_rate": [{"uc_child": ("x", 1.7), "local_housing_allowance": ("=", 1)}, {"uc_child": ("x", 2), "uc_taper": ("=", 0.55)}],
    "child_poverty_rate": [{"uc_child": ("x", 1.7), "local_housing_allowance": ("=", 1), "child_benefit_other": ("x", 1.25)},
                           {"uc_child": ("x", 2), "child_benefit_eldest": ("x", 1.5)}],
    "homes_built": [{"council_borrowing": ("=", 1)}, {}],
    "crime_incidents": [{"spending_public_order": ("x", 1.27), "violence_reduction": ("=", 12e6)}, {"spending_public_order": ("x", 1.4), "youth_services": ("x", 2)}],
    "emissions": [{"carbon_price": ("=", 100), "insulation_programme": ("=", 4e8), "petrol_ban_year": ("=", 2030), "onshore_wind": ("=", 3e8)},
                  {"fuel_duty": ("=", 68), "air_passenger_duty": ("=", 1.5), "ev_grant": ("=", 3000), "petrol_ban_year": ("=", 2028)}],
    "net_migration_annual": [{"visa_threshold": ("=", 45000)}, {"visa_threshold": ("=", 60000), "family_visa_income": ("=", 38700), "health_surcharge": ("=", 1000)}],
    "budget_balance": [{"basic_rate": ("=", 0.22), "vat_rate": ("=", 0.225)},
                       {"basic_rate": ("=", 0.23), "higher_rate": ("=", 0.42)}],
}
# The answers of a player who has the pledge in mind: the NHS and its staff paid for, the net zero law, no more refugees,
# and nothing spent.
MINDED = {
    "waiting_list": {"nhs_birthday": 1, "winter": 1, "nhs_winter": 2, "pay_claim": 1},
    "emissions": {"net_zero": 1},
    "net_migration_annual": {"small_boats": 1, "asylum_hotels": 1},
    "budget_balance": {"supply_dup": 3, "supply_partners": 3, "cladding": 2, "contractor": 3, "nhs_birthday": 2, "winter": 2, "rail_strikes": 1,
                       "net_zero": 3, "pay_claim": 3, "nhs_winter": 3, "steelworks": 3, "water_company": 2, "defence_summit": 3,
                       "prisons_full": 1, "universities": 3, "small_boats": 2},
}
# Pledges made together, three at the most.
TOGETHER = (("waiting_list", "homes_built", "net_migration_annual"), ("child_poverty_rate", "poverty_rate"),
            ("emissions", "crime_incidents"), ("budget_balance",))


def bills(model, made, terms: int) -> dict:
    """{policy: what it is to be at} for the plans of the pledges `made`, `terms` terms on."""
    out = {}
    for row in made:
        for step in (PLANS[row], *LADDER[row])[:terms]:
            for lever, (how, value) in step.items():
                out[lever] = round(model.symbols[lever].initial * value, 2) if how == "x" else value
    return out


def careful(sim, until: int, made, terms: int, rng) -> dict:
    """Plays on to the row `until` with care for the pledges `made`; returns that row."""
    model = sim.model
    wanted = bills(model, made, terms)
    pence = {lever: 100 if model.symbols[lever].spec["type"] == "money" else 1 for lever in wanted}
    minded = {f"events_{name}": k for row in made for name, k in MINDED.get(row, {}).items()}

    def answer(row, name, n):
        capital = num(row, "political_capital")
        k = minded.get(name)
        return k if k and capital + num(row, f"{name}_capital_{k}") >= 0 else careful_answer(row, name, n, capital, rng)

    tries = dict.fromkeys(wanted, 0)
    for row, _ in played(sim, until + 1 - sim.steps_done, answer):
        if num(row, "political_capital") >= RESERVE and row["step"] >= 2:
            # A bill Parliament refuses is brought again after the others, asking for half as much.
            left = [lever for lever, value in wanted.items() if tries[lever] < TRIES
                    and abs(num(row, lever) / pence[lever] - value) > (0.011 if pence[lever] > 1 else 1e-6)]
            if left:
                lever = min(left, key=tries.get)
                now = num(row, lever) / pence[lever]
                asked = now + (wanted[lever] - now) / 2 ** min(tries[lever], 3)
                if isinstance(row[lever], int) and pence[lever] == 1:
                    asked = round(asked)
                sim.commands.setdefault(sim.steps_done, {})[lever] = wanted[lever] if asked == now else round(asked, 2 if pence[lever] > 1 else 4)
                tries[lever] += 1
    return row


def nothing(sim, until: int) -> dict:
    for row, _ in played(sim, until + 1 - sim.steps_done):
        pass
    return row


def terms(model, item) -> dict:
    """{(way, term, pledge): (the figure at the offer, the target, the figure with nothing more done, the figure with
    care)} for one game; no target for a pledge that is not offered. `item` ends in whether to play the careful way's
    "nothing more" too."""
    side, ending, seed, stands = item
    out = {}

    def judge(way, term, made, offer, stood, kept):
        for row in made:
            goal = offer[row] + offer[f"pledge_{row}_change"] if offer.get(f"pledge_{row}_open") is not False else None
            out[way, term, row] = (offer[row], goal, stood and stood[row], kept and kept[row])

    def new():
        return opened(load_scenario(SIDES_2017[side]), model, seed, ENDINGS_2017[ending] | {"side_swing": SWING[side]})

    sim = new()
    first = nothing(sim, ELECTIONS[0])
    late = sim.fork()
    second = nothing(sim, ELECTIONS[1])
    idle = sim.fork()
    last = nothing(sim, ELECTIONS[2])
    for made in TOGETHER:
        rng = random.Random(seed * 7919 + 13)
        judge("late", 2, made, first, second, careful(late.fork(), ELECTIONS[1], made, 2, rng))
        judge("last", 3, made, second, last, careful(idle.fork(), ELECTIONS[2], made, 3, rng))
        own = new()
        offer = careful(own, ELECTIONS[0], made, 1, rng)
        for term in (2, 3):
            stood = nothing(own.fork(), ELECTIONS[term - 1]) if stands else None
            row = careful(own, ELECTIONS[term - 1], made, term, rng)
            judge("careful", term, made, offer, stood, row)
            offer = row
    return out


def met(row: str, figure: float, goal: float) -> bool:
    return figure >= goal if row in ("homes_built", "budget_balance") else figure <= goal


def games(items) -> dict:
    out = {}
    for side, mods in MODS_2017.items():
        mine = [item for item in items if item[0] == side]
        out |= zip(mine, run_side_by_side(SIDES_2017[side], mine, terms, mods=mods))
    return out



def untouched(model, item) -> list:
    """The elections of a game with nothing done and its ending left to come: (month, emissions, the goal of the pledge then
    renewed, or None where it is not offered), and for net migration the figure, how Brexit stands, whether it is offered and its goal."""
    path, seed = item
    out = []
    for row, _ in played(opened(load_scenario(path), model, seed, {}), 86):
        if row["election_now"] and row["step"] > 3:
            shut = row.get("pledge_emissions_open") is False
            out.append((row["step"], row["emissions"], None if shut else row["emissions"] + row["pledge_emissions_change"],
                        row["net_migration_annual"], row["events_brexit_stage"], row["pledge_net_migration_annual_open"],
                        row["net_migration_annual"] + row["pledge_net_migration_annual_change"]))
    return out


class Renewed(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # Each side with each ending, and each ending on two seeds of three.
        cls.games = games([(side, ending, (i + j) % 3 + 1, i == j) for i, side in enumerate(MODS_2017) for j, ending in enumerate(ENDINGS)])

    def test_none_is_kept_by_doing_nothing(self):
        found = 0
        for game, pledges in self.games.items():
            for (way, term, row), (_, goal, stood, _) in pledges.items():
                if stood is not None and goal is not None:
                    found += 1
                    with self.subTest(game=game, term=term, pledge=row):
                        self.assertFalse(met(row, stood, goal), (stood, goal))
        self.assertGreater(found, 80)

    def test_each_is_kept_with_care(self):
        """In every game but one at the most, whether the terms before were played with care or not. The pledge on the deficit in
        every game: after no deal ten years of nothing used to leave it out of reach."""
        kept = {}
        for pledges in self.games.values():
            for (way, term, row), (_, goal, _, care) in pledges.items():
                if care is not None and goal is not None:
                    kept.setdefault((way, term, row), []).append(met(row, care, goal))
        for key, times in kept.items():
            with self.subTest(key):
                self.assertLessEqual(times.count(False), 0 if key[2] == "budget_balance" else 1, times)
        self.assertEqual({row for _, _, row in kept}, set(PLANS))

    def test_doing_nothing_misses_the_first_terms_goal_for_emissions(self):
        """With a deal by 2% or more, with net zero put into law as well: the law's measures come after 29 months. After no deal
        output is lower and the goal is nearer, and doing nothing still misses it."""
        goal = next(goal for row, _, _, _, goal, _ in PLEDGES_2017 if row == "emissions")
        for (side, ending, _, _), pledges in self.games.items():
            with self.subTest(side=side, ending=ending):
                self.assertGreater(pledges["late", 2, "emissions"][0], (1.0 if ending == "no_deal" else 1.02) * goal)

    def test_doing_nothing_misses_the_goals_in_the_game_a_player_gets(self):
        """With no ending set by the test, every opening that offers the pledge on emissions misses it with nothing done, and so does
        the term that an early election starts. The goal is a fixed total, as a carbon budget is in law, so a recession does make it
        easier. Net migration's pledge is not offered at an election before the way out of the EU is settled, as the way out decides it."""
        first = next(goal for row, _, _, _, goal, _ in PLEDGES_2017 if row == "emissions")
        judged = 0
        for side, mods in MODS_2017.items():
            paths = [path for path in sorted(SIDES_2017[side].parent.glob(f"2017_{side}*.toml")) if "emissions" in offered(path)]
            for path in paths:
                for seed, counts in zip((1, 2), run_side_by_side(path, [(path, 1), (path, 2)], untouched, mods=mods)):
                    goal, people = first, None
                    for month, figure, later, moved, stage, open_now, asked in counts:
                        with self.subTest(opening=path.stem, seed=seed, month=month, pledge="net migration"):
                            self.assertEqual(open_now, stage != 0)
                            if people is not None:
                                self.assertGreater(moved, people)
                        people = asked if open_now else None
                        judged += 1
                        with self.subTest(opening=path.stem, seed=seed, month=month):
                            self.assertGreater(figure, 1.01 * goal)
                        if later is None:
                            break
                        goal = later
        self.assertGreater(judged, 7)

    def test_the_deficit_after_no_deal(self):
        """The plan of March 2022, 1.1% of GDP, and the 1.0% the OBR's stress test has no deal add in its last year (Fiscal
        risks report, July 2019, table 10.15). It is offered while that test runs, to March 2024, and not after. Nothing done misses
        it by £15bn a year or more, and care keeps it with £10bn or more to spare."""
        offered = 0
        for (side, ending, _, _), pledges in self.games.items():
            for (way, term, row), (_, goal, stood, care) in pledges.items():
                if ending != "no_deal" or row != "budget_balance":
                    continue
                with self.subTest(side=side, way=way, term=term):
                    if term == 3:
                        self.assertIsNone(goal)
                    elif way == "late":
                        offered += 1
                        self.assertTrue(-53 <= goal * 12 / 1e11 <= -48, goal)
                        self.assertLess((stood - goal) * 12 / 1e11, -15.0)
                        self.assertGreater((care - goal) * 12 / 1e11, 10.0)
        self.assertGreater(offered, 1)

    def test_three_are_left_to_choose_from(self):
        """A statistic near its goal is not offered: a term that kept its pledge on homes has them near 300,000 a year."""
        closed = set()
        for game, pledges in self.games.items():
            for term in (2, 3):
                shut = {row for (way, at, row), (_, goal, _, _) in pledges.items() if at == term and goal is None}
                closed |= shut
                for path in (SIDES_2017["conservative"].parent).glob(f"2017_{game[0]}*.toml"):
                    self.assertGreaterEqual(len(set(offered(path)) - shut), 3, path.name)
        self.assertIn("homes_built", closed)


SCALE = {"waiting_list": 1e6, "poverty_rate": 0.01, "child_poverty_rate": 0.01, "homes_built": 1e3, "crime_incidents": 1e6, "emissions": 1e6 / 12,
         "net_migration_annual": 1e3, "budget_balance": 1e11 / 12}

if __name__ == "__main__":
    all_of = games([(side, ending, seed, True) for side in MODS_2017 for ending in ENDINGS for seed in (1, 2, 3)])
    keys = sorted({key for found in all_of.values() for key in found}, key=lambda k: (k[2], k[1], k[0]))
    for way, term, row in keys:
        for ending in ENDINGS:
            sys.stdout.write(f"{row:21} {way:8} {term} {ending:8}")
            for (_, its, _, _), found in all_of.items():
                if its == ending:
                    stood, goal, idle, care = (v if v is None else v / SCALE[row] for v in found[way, term, row])
                    marks = ["-" if v is None else f"{v:.2f}" + ("" if goal is None else "+" if met(row, v, goal) else "x") for v in (idle, care)]
                    sys.stdout.write(f" | {stood:.2f}>{'shut' if goal is None else f'{goal:.2f}'} {marks[0]} {marks[1]}")
            print()
