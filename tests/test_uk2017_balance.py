"""The 2017 game's election, won with care and lost without it, on both sides (docs/S43-PLAN.md, "S43.11, as built").

A term of the Conservatives' Mainstream and of Labour's Moderates is played to the election of May
2022 on several seeds, in three ways. Every game makes three pledges (the client will not go on with
fewer), so every way makes three:

- careful: pledges the wing can keep, and their plans passed one bill a month while the capital
  lasts (a Conservative leader waits for the deal first, since his party dislikes the plans); the
  Brexit aim that passes a deal; on Brexit the answer with the best whips' count, elsewhere the
  answer the party likes best;
- random: the first three pledges offered, a random answer the capital pays for, no policy;
- nothing: the first three pledges offered, the first answer to every question, no policy.

Over 40 seeds a careful term keeps office in 26 for the Conservatives and 35 for Labour; over 16 seeds a
random one keeps it in 1 for the Conservatives and none for Labour, and one of doing nothing in none. Here a
careful term keeps office in 8 to 15 of 16 seeds a side, and on 4 seeds the random and do-nothing terms
together in at most 3 of 8.

It also holds two rules: political capital in 2017 is earned on 2017's scale of
ratings, so a careful term does not sit near the most it can hold; and promising MPs a say at the
vote costs no more than putting the vote once the promise was made at the final text. And the
named causes of approval account for most of its fall in a term of doing nothing.

The issues voters weigh (tools/uk/issues.py) and pledges as salience and trust
(tools/uk/pledges.py). Three pledges kept add at most 1.5 points to the vote, and no one cause
of approval makes more than 40% of its gross change in a careful term, each issue counted as
the cause the game shows (docs/S49-PLAN.md, "S49.3 to S49.5, as built").
"""

from __future__ import annotations

import random
import statistics
import unittest

from tests.support import MODS_2017, UK2017, load_scenario, opened
from engine import Model, run_side_by_side
from tests.test_uk2017_terms import PLANS, offered

SCENARIOS = UK2017 / "scenarios"
SEEDS = (0, 1, 2, 3)
CAREFUL_SEEDS = range(16)
ELECTION = 60  # the row of the election of May 2022
# The wings played: the Brexit aim that passes a deal (docs/S43-PLAN.md, S43.10) and the pledges a
# careful leader of the wing makes.
WINGS = {
    # The homes bill before the crime bill, as Labour's plan has it: homes take two
    # years to build, crime follows the police within one.
    "2017_conservative": {"aim": 3, "pledges": ["net_migration_annual", "homes_built", "crime_incidents"], "wait": True},
    "2017_labour": {"aim": 1, "pledges": ["waiting_list", "homes_built", "crime_incidents"], "wait": False},
}
TALKS = ("events_talks_open", "events_money_border", "events_transition", "events_final_text")
RESERVE = 35.0  # the capital a careful player keeps for the questions
WAIT_UNTIL = 30  # the month a Conservative leader stops waiting for the deal
PARTS = ("finances", "time", "inflation", "income", "jobs", "services", "standing", "stances", "conditions",
         "scandals", "pledges")
# The issues, each a cause the game names; together they are `services`.
# And the four the National Taboos add (tools/uk/issues.py).
ISSUES = ("nhs", "schools", "crime", "immigration", "housing", "poverty", "environment",
          "pensions", "care", "fuel", "green_belt")
CAUSES = tuple(p for p in PARTS if p != "services") + ISSUES


def num(row: dict, key: str) -> float:
    value = row.get(key)
    return 0.0 if value is None else float(value)


def careful_answer(row: dict, name: str, n: int, capital: float, rng: random.Random) -> int:
    """The answer of a careful player (`count`): on Brexit the best whips' count, then
    the party; the partners kept up; elsewhere the party's favourite before the deal and any
    answer after it. Only answers the capital pays for."""
    get = lambda kind: [num(row, f"{name}_{kind}_{k}") for k in range(1, n + 1)]  # noqa: E731
    majority, cost, party, partner = get("majority"), get("capital"), get("party"), get("partner")
    paid = [capital + cost[k] >= 0 for k in range(n)]

    def best(key) -> int:
        return max([k for k in range(n) if paid[k]] or list(range(n)), key=key) + 1

    if name in ("events_supply_dup", "events_supply_partners"):
        return best(lambda k: (partner[k], cost[k]))
    if name in TALKS and row.get(f"{name}_majority_1") is not None:
        return best(lambda k: (round(majority[k]), party[k] + partner[k] / 4, cost[k]))
    if name == "events_deal_vote":
        for k in (0, 1, 2):
            if paid[k] and majority[k] > (3 if k == 0 else 0):
                return k + 1
        return 4
    # With the NHS a National Taboo a careful player takes the settlement the
    # government took in June 2018, 3.4% a year, as test_uk2017_terms does. With the
    # records rebuilt the party's favourite left the whips a vote short of the deal in one seed.
    if name == "events_nhs_birthday" and paid[0]:
        return 1
    if name in ("events_crossroads", "events_deadline"):
        return 1 if majority[0] > 0 and paid[0] else (2 if paid[1] else 1)
    if name == "events_future_talks" or name.startswith("scandal_") or name == "events_conference":
        return best(lambda k: (party[k], cost[k]))
    if num(row, "events_brexit_stage") == 0:
        return best(lambda k: (party[k], rng.random()))
    return rng.randint(1, n)


def term(model: Model, scenario, wing: str, seed: int, way: str, made: list[str] | None = None) -> list[dict]:
    """One term to the election of May 2022, played `way`, with the pledges `made` in place of the way's own.
    Returns the rows."""
    rng = random.Random(seed * 7919 + 13)
    setting = WINGS.get(wing, {"aim": None, "pledges": [], "wait": False})  # a wing played only with no plan
    pledges = made or (setting["pledges"] if way == "careful" else offered(SCENARIOS / f"{wing}.toml")[:3])
    sim = opened(scenario, model, seed, {f"pledge_{p}": True for p in pledges})
    bills = []
    if way == "careful":
        bills = [("brexit_line", setting["aim"])]
        for p in pledges:
            for lever, (how, value) in PLANS[p].items():
                bills.append((lever, round(model.symbols[lever].initial * value, 2) if how == "x" else value))
    tries: dict[str, int] = {}
    names = {d["name"]: len(d["options"]) for d in model.dilemmas}
    rows = []
    for month in range(ELECTION + 1):
        row = sim.step()
        rows.append(row)
        capital = num(row, "political_capital")
        # One bill a month, after the opening election, while the capital holds a reserve.
        if month >= 2 and capital >= RESERVE:
            todo = [(k, v) for k, v in bills if abs(num(row, k) - float(v)) > 1e-6 and tries.get(k, 0) < 4]
            if setting["wait"] and num(row, "events_brexit_stage") == 0 and month < WAIT_UNTIL:
                todo = [(k, v) for k, v in todo if k == "brexit_line"]
            if todo:
                lever, value = todo[0]
                sim.commands.setdefault(sim.steps_done, {})[lever] = value
                tries[lever] = tries.get(lever, 0) + 1
        for name, n in names.items():
            if row.get(name + "_open"):
                if way == "nothing":
                    k = 1
                elif way == "random":
                    paid = [k for k in range(1, n + 1) if capital + num(row, f"{name}_capital_{k}") >= 0] or [n]
                    k = rng.choice(paid)
                else:
                    k = careful_answer(row, name, n, capital, rng)
                sim.commands.setdefault(sim.steps_done, {})[name] = k
                capital += num(row, f"{name}_capital_{k}")
    return rows


class Balance(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = {}
        for wing in WINGS:
            path = SCENARIOS / f"{wing}.toml"
            side = "labour" if "labour" in wing else "conservative"
            scenario = load_scenario(path)
            games = [(seed, way) for way, seeds in (("careful", CAREFUL_SEEDS), ("random", SEEDS), ("nothing", SEEDS)) for seed in seeds]
            for (_, way), rows in zip(games, run_side_by_side(
                    path, games, lambda model, item: term(model, scenario, wing, *item), mods=MODS_2017[side])):
                cls.rows.setdefault((wing, way), []).append(rows)

    def office(self, wing: str, way: str) -> int:
        return sum(bool(rows[ELECTION]["player_governs"]) for rows in self.rows[wing, way])

    def test_care_keeps_office_most_times_but_not_always_on_both_sides(self):
        # 10 of 16 for the Conservatives and 13 for Labour; the band leaves room for chance.
        for wing in WINGS:
            with self.subTest(wing=wing):
                self.assertTrue(all(rows[ELECTION]["election_now"] for rows in self.rows[wing, "careful"]))
                self.assertGreaterEqual(self.office(wing, "careful"), 8)
                self.assertLessEqual(self.office(wing, "careful"), 15)

    def test_careful_play_keeps_bank_rate_on_the_record(self):
        # Bank of England: 0.5% from November 2017 and 0.75% from August 2018 to March 2020. Money for the NHS and care
        # may bring the second rise forward by some months. It brought a third, to 1.0% in August 2018, by a hair.
        for wing in WINGS:
            for seed, rows in enumerate(self.rows[wing, "careful"]):
                with self.subTest(wing=wing, seed=seed):
                    self.assertTrue(all(round(100 * row["bank_rate"], 2) in (0.5, 0.75) for row in rows[6:15]))
                    self.assertEqual({round(100 * row["bank_rate"], 2) for row in rows[15:35]}, {0.75})

    def test_without_care_a_term_mostly_loses_on_both_sides(self):
        # Random answers or the first answer to everything, and no policy: in office after the
        # election in at most 3 of 8 terms a side (under 40%). Over 16 seeds a wing: 0 to 3 of 32.
        for wing in WINGS:
            with self.subTest(wing=wing):
                self.assertLessEqual(self.office(wing, "random") + self.office(wing, "nothing"), 3)

    def test_the_hard_pledges_can_be_kept_with_care(self):
        # The pledge and those made beside it, and the fewest and the most terms of 8 that keep it. The deficit
        # is kept every time with bills that cost little beside it, and some of the time with £5bn more for police.
        # Child poverty needs its plan passed early: kept beside homes and crime. In a term that makes neither
        # pledge and passes neither plan, neither is met.
        games = [("2017_conservative", ["budget_balance", "net_migration_annual", "homes_built"], 5, 8),
                 ("2017_conservative", ["budget_balance", "homes_built", "crime_incidents"], 1, 7),
                 ("2017_labour", ["child_poverty_rate", "homes_built", "crime_incidents"], 5, 8)]
        for wing, made, fewest, most in games:
            path = SCENARIOS / f"{wing}.toml"
            scenario = load_scenario(path)
            side = "labour" if "labour" in wing else "conservative"
            with self.subTest(wing=wing, made=made):
                ends = [rows[ELECTION] for rows in run_side_by_side(
                    path, range(8), lambda model, seed: term(model, scenario, wing, seed, "careful", made), mods=MODS_2017[side])]
                kept = sum(bool(row[f"pledge_{made[0]}_on_course"]) for row in ends)
                self.assertGreaterEqual(kept, fewest)
                self.assertLessEqual(kept, most)
                for rows in self.rows[wing, "careful"]:
                    self.assertFalse(rows[ELECTION][f"pledge_{made[0]}_on_course"])

    def test_three_kept_pledges_are_worth_little(self):
        # A pledge raises its issue's weight; its own stake is small. Labour's careful
        # pledges are all kept by May 2022, and add more than nothing and at most 1.5 points.
        for rows in self.rows["2017_labour", "careful"]:
            last = rows[ELECTION]
            self.assertEqual(last["pledges_broken"], 0)
            self.assertGreater(last["approval_part_pledges"], 0.0)
            self.assertLessEqual(last["approval_part_pledges"], 0.015)

    def test_no_one_cause_decides_a_careful_term(self):
        # At the election, no named cause is more than 40% of the gross change in
        # approval since the first month, on either side.
        for wing in WINGS:
            for rows in self.rows[wing, "careful"]:
                last = rows[ELECTION]
                parts = {p: last[f"approval_part_{p}"] for p in CAUSES}
                gross = sum(abs(v) for v in parts.values())
                with self.subTest(wing=wing):
                    self.assertTrue(abs(sum(last[f"approval_part_{p}"] for p in ISSUES) - last["approval_part_services"]) < 1e-9)
                    self.assertLessEqual(max(abs(v) for v in parts.values()), 0.40 * gross, parts)

    def test_a_careful_term_spends_its_capital(self):
        # Earned on 2017's scale, capital no longer sits near 100 in a careful term
        # (a mean of 71 over the term before, on 16 seeds a wing; about 55 now).
        for wing in WINGS:
            with self.subTest(wing=wing):
                mean = statistics.mean(num(r, "political_capital") for rows in self.rows[wing, "careful"][:len(SEEDS)] for r in rows[1:])
                self.assertLess(mean, 65.0)

    def test_the_promise_at_the_vote_costs_nothing_more_once_made(self):
        # The Mainstream's careful answer at the final text is the promise (3); at the vote that
        # follows, promising again costs what putting the vote costs, and nothing of standing.
        seen = 0
        for rows in self.rows["2017_conservative", "careful"]:
            for row in rows:
                if row.get("events_deal_vote_open"):
                    promised = row["events_final_text_choice"] == 3
                    self.assertEqual(row["events_deal_vote_capital_3"] == row["events_deal_vote_capital_1"], promised)
                    self.assertEqual(row["events_deal_vote_party_3"] == 0, promised)
                    seen += promised
        self.assertGreater(seen, 0)

    def test_the_named_causes_account_for_most_of_the_fall(self):
        # A Socialist left term of doing nothing (the deal passes on the first answers, so it lasts to
        # 2022): the named causes of approval add up to at least three quarters of its fall from the
        # first month. The rest is the voters growing older and the partners' share.
        path = SCENARIOS / "2017_labour_left.toml"
        scenario = load_scenario(path)
        model = Model(path, mods=MODS_2017["labour"])
        rows = term(model, scenario, "2017_labour_left", 0, "nothing")
        last = rows[ELECTION]
        self.assertTrue(last["election_now"])
        fall = last["own_support"] - rows[0]["own_support"]
        named = sum(last[f"approval_part_{p}"] for p in PARTS)
        self.assertLess(fall, -0.03)
        self.assertLessEqual(named, 0.75 * fall, (fall, named))
        self.assertFalse(last["player_governs"])


if __name__ == "__main__":
    unittest.main()
