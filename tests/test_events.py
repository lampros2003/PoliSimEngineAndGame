"""More questions at a steady pace (stage S38, models/uk/events, a mod written by tools/uk/events.py).

Over 24 games of a term (seeds 1000 to 1023, three pledges drawn for each, every question answered
at random as it comes) the tests hold the pace: stage S40, about one month in three or four brings
a question (14 to 21 a term, the model's own included), a run of quiet months is never longer than
seven, two questions in a month are rare and three never come; terms differ in which questions
they bring. Over the same games and 24 more at the busier pace of stage S38 (where every question
comes in some game), each question comes only when its trigger
holds (the conference in September, a heatwave in summer, a pledge's review only from halfway
through the term and only when that pledge is made and off course, once a pledge and twice a term
at most, a pact only after rebels put a vote at risk in the last year, a royal commission or a
minister carrying a bill only when a bill is likely to cost dear, a by-election not in the last
six months, one question on a subject in a term, and the same question at most twice, 30 months
apart, but the conference). Each of
the new questions can be put (`events_force`) and each of its answers given, and an answer does
what its sheet states: the party's standing, a minister's loyalty, the political capital, a seat
at a by-election and a pledge dropped. Without the mod the game is the game as it was.
"""

from __future__ import annotations

import itertools
import random
import statistics
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Model, Simulation, load_scenario  # noqa: E402
from events import AGAIN_IN_TERM, PLEDGES, QUESTIONS, subject_of  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"
UK = ROOT / "models" / "uk"
MODS = [UK / "cabinet", UK / "party", UK / "events"]
SEEDS = range(1000, 1024)
# Stage S40: the pace of stage S38, two months in three: the games at it bring every question.
BUSY = {"events_pace_first": 0.45, "events_pace_step": 0.3}
MONTHS = 54  # a term: the election is in July 2029, the 55th month
PLEDGE_KEYS = [p[0] for p in PLEDGES]


def play(model: Model, scenario, seed: int, rows_kept=(), extra=None) -> dict:
    """A term with three pledges drawn by the seed and every question answered at random as it
    comes: {month: [questions put]}, the rows (only `rows_kept` of each) and the pledges."""
    rng = random.Random(seed)
    params = {**scenario.params, **(extra or {})}
    pledges = rng.sample(PLEDGE_KEYS, 3)
    for k in pledges:
        params[f"pledge_{k}"] = True
    options = {d["name"]: len(d["options"]) for d in model.dilemmas}
    sim = Simulation(model, seed, scenario.preset, params, scenario.levers, {})
    asked: dict[int, list[str]] = {}
    rows = []
    for _ in range(MONTHS):
        row = sim.step()
        rows.append({k: row.get(k) for k in rows_kept})
        for name, n in options.items():
            if row.get(name + "_open"):
                asked.setdefault(row["step"] + 1, []).append(name)
                sim.commands.setdefault(sim.steps_done, {})[name] = rng.randint(1, n)
    return {"asked": asked, "rows": rows, "pledges": pledges}


def pace(game: dict) -> dict:
    counts = [len(game["asked"].get(m, [])) for m in range(1, MONTHS + 1)]
    longest = run = 0
    for c in counts:
        run = run + 1 if c == 0 else 0
        longest = max(longest, run)
    return {"questions": sum(counts), "quiet": counts.count(0), "longest": longest,
            "two": sum(1 for c in counts if c >= 2), "three": sum(1 for c in counts if c >= 3),
            "set": {n for names in game["asked"].values() for n in names}}


class Events(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(SCENARIO)
        cls.model = Model(SCENARIO, mods=MODS)
        kept = ["months_elapsed", "party_standing_new", "political_capital", "months_since_election",
                "months_to_election", "events_close_vote", "events_bill_spend", "events_weak_post", "events_asking"]
        kept += [f"events_{q['name']}_open" for q in QUESTIONS]
        kept += [f"pledge_{k}_on_course" for k in PLEDGE_KEYS] + ["pledge_judged"]
        cls.games = [play(cls.model, cls.scenario, seed, kept) for seed in SEEDS]
        cls.paces = [pace(g) for g in cls.games]
        cls.busy = [play(cls.model, cls.scenario, seed, kept, BUSY) for seed in SEEDS]
        before = Model(SCENARIO, mods=MODS[:2])
        cls.before = [pace(play(before, cls.scenario, seed)) for seed in SEEDS]

    # ------------------------------------------------------------------ the pace

    def test_one_month_in_three_or_four_brings_a_question(self):
        # Stage S40: the owner asked for fewer, "about every 4 months"; it was two months in three.
        asked = statistics.mean(1 - p["quiet"] / MONTHS for p in self.paces)
        was = statistics.mean(1 - p["quiet"] / MONTHS for p in self.before)
        self.assertGreater(asked, 0.24, asked)
        self.assertLess(asked, 0.36, asked)
        self.assertLess(was, 0.25, was)  # the game before: under a month in four
        questions = statistics.mean(p["questions"] for p in self.paces)
        self.assertGreater(questions, 14, questions)
        self.assertLess(questions, 21, questions)

    def test_quiet_runs_are_short(self):
        # Stage S40: the deck fills the quiet the model's own questions leave; it waited for none.
        longest = [p["longest"] for p in self.paces]
        self.assertLessEqual(max(longest), 7, longest)
        self.assertLessEqual(statistics.mean(longest), 6.5, longest)
        self.assertGreaterEqual(statistics.mean(p["longest"] for p in self.before), 9)

    def test_no_flood(self):
        self.assertEqual(sum(p["three"] for p in self.paces), 0)
        self.assertLessEqual(statistics.mean(p["two"] for p in self.paces), 3.0)
        for game in self.games + self.busy:
            for month, names in game["asked"].items():
                new = [n for n in names if n.startswith("events_")]
                self.assertLessEqual(len(new), 1, (month, names))
                if new:
                    self.assertEqual(names, new, (month, names))  # the deck puts none beside another

    def test_quiet_while_the_cabinet_and_the_party_ask_two_things(self):
        # Stage S40: a month that starts with two things the cabinet and the party ask (an empty
        # post, a minister who may resign, a challenge to come) gets no question from the deck.
        busy = 0
        for game in self.games + self.busy:
            for t, row in enumerate(game["rows"]):
                if row["events_asking"] >= 2:
                    busy += 1
                    put = [n for n in game["asked"].get(t + 1, []) if n.startswith("events_")]
                    self.assertEqual(put, [], (t, row["events_asking"]))
        self.assertGreater(busy, 0)  # the rule is met in these games

    def test_terms_differ(self):
        common = statistics.mean(len(a["set"] & b["set"]) / len(a["set"] | b["set"])
                                 for a, b in itertools.combinations(self.paces, 2))
        was = statistics.mean(len(a["set"] & b["set"]) / len(a["set"] | b["set"])
                              for a, b in itertools.combinations(self.before, 2))
        self.assertLess(common, 0.58, common)
        self.assertLess(common, was - 0.08, (common, was))
        seen = set().union(*(pace(g)["set"] for g in self.busy))  # stage S40: at the busier pace
        for q in QUESTIONS:
            with self.subTest(question=q["name"]):
                self.assertIn(f"events_{q['name']}", seen)

    # ------------------------------------------------------------------ the triggers

    def opened(self, name: str):
        """(game, the row of the month before it was put) for each time the question came."""
        for game in self.games + self.busy:
            for row in game["rows"]:
                if row[f"events_{name}_open"] and not self.before_open(game, row, name):
                    yield game, row

    @staticmethod
    def before_open(game, row, name):
        i = game["rows"].index(row)
        return i > 0 and game["rows"][i - 1][f"events_{name}_open"]

    def test_each_question_comes_only_when_its_trigger_holds(self):
        for game, row in self.opened("conference"):
            self.assertEqual(row["months_elapsed"] % 12, 8)  # put in September
        for game, row in self.opened("heatwave"):
            self.assertIn(row["months_elapsed"] % 12, (5, 6, 7))  # put from June to August
        for game, row in self.opened("pact"):
            self.assertTrue(row["events_close_vote"])  # rebels put a vote at risk in the last year
        for name in ("royal_commission", "carry_bill"):
            for game, row in self.opened(name):  # a costly bill likely
                self.assertTrue(row["political_capital"] < 1.5 * row["events_bill_spend"] or row["events_weak_post"] > 0, name)
        for game, row in self.opened("by_election"):
            self.assertGreater(row["months_to_election"], 6)
        for k in PLEDGE_KEYS:
            for game, row in self.opened(f"review_{k}"):
                self.assertIn(k, game["pledges"])
                self.assertFalse(row[f"pledge_{k}_on_course"])
                self.assertGreaterEqual(row["months_since_election"], row["months_to_election"])  # halfway
        for game, row in self.opened("pledge_attack"):
            self.assertTrue(row["pledge_judged"])
            self.assertTrue(any(not row[f"pledge_{k}_on_course"] for k in game["pledges"]))

    def test_no_question_comes_too_often_in_a_term(self):
        subjects: dict[str, set] = {}
        for q in QUESTIONS:
            if subject_of(q):
                subjects.setdefault(subject_of(q), set()).add(f"events_{q['name']}")
        reviews = {f"events_review_{k}" for k in PLEDGE_KEYS}
        for game in self.games + self.busy:
            put = [n for names in game["asked"].values() for n in names]
            with self.subTest(pledges=game["pledges"]):
                self.assertLessEqual(sum(1 for n in put if n in reviews), 2)  # two reviews a term at most
                for n in reviews:
                    self.assertLessEqual(put.count(n), 1)  # one a pledge
                for subject, names in subjects.items():  # one question on a subject
                    self.assertLessEqual(len(names & set(put)), 1, subject)
                for name in {n for n in put if n.startswith("events_") and n != "events_conference"}:
                    months = [m for m, names in game["asked"].items() if name in names]
                    self.assertLessEqual(len(months), 2, name)  # twice at most, years apart
                    if len(months) == 2:
                        self.assertGreaterEqual(abs(months[1] - months[0]), AGAIN_IN_TERM, (name, months))

    def test_bad_statistics_and_capital_raise_the_weights(self):
        s = self.scenario
        sim = Simulation(self.model, 7, s.preset, s.params, s.levers, {})
        sim.set_param("events_pace_first", 0.0)
        sim.set_param("events_pace_step", 0.0)
        cut = Simulation(self.model, 7, s.preset, s.params, s.levers,
                         {1: {"spending_health": round(self.model.symbols["spending_health"].initial * 0.8, 2)}})
        cut.set_param("events_pace_first", 0.0)
        cut.set_param("events_pace_step", 0.0)
        a, b = sim.run(24)[-1], cut.run(24)[-1]
        self.assertGreater(b["waiting_list"], a["waiting_list"])
        for q in ("health_bid", "hospital_trust"):
            if a[f"events_{q}_dealt"] and b[f"events_{q}_dealt"]:
                self.assertGreater(b[f"events_{q}_weight"], a[f"events_{q}_weight"], q)
        for row in (a, b):
            if row["events_trade_deal_dealt"] and not row["events_trade_deal_open"]:
                self.assertAlmostEqual(row["events_trade_deal_weight"], 1.0 + min(max((row["political_capital"] - 30.0) / 30.0, 0.0), 2.0))

    # ------------------------------------------------------------------ the answers

    def forced(self, name: str, answer: int, seed: int = 3, months: int = 8, params=None):
        """A game to `months`, the deck at rest, then the question put and answered: the rows of the
        month it was put and of the month of the answer."""
        s = self.scenario
        sim = Simulation(self.model, seed, s.preset, {**s.params, **(params or {})}, s.levers, {})
        sim.set_param("events_pace_first", 0.0)
        sim.set_param("events_pace_step", 0.0)
        names = {d["name"]: len(d["options"]) for d in self.model.dilemmas}
        number = [q["name"] for q in QUESTIONS].index(name.removeprefix("events_")) + 1
        for _ in range(months):
            row = sim.step()
            for other in names:
                if row.get(other + "_open"):
                    sim.commands.setdefault(sim.steps_done, {})[other] = 1
        sim.set_param("events_force", number)
        asked = sim.step()
        self.assertTrue(asked[f"{name}_open"], name)
        sim.set_param("events_force", 0)
        for other in names:
            if asked.get(other + "_open"):
                sim.commands.setdefault(sim.steps_done, {})[other] = answer if other == name else 1
        self.last = sim
        self.seats_asked = sim.column("seats")
        return asked, sim.step()

    def test_every_answer_can_be_given_and_does_what_it_states(self):
        for q in QUESTIONS:
            name = f"events_{q['name']}"
            for k, option in enumerate(q["options"], 1):
                with self.subTest(question=name, answer=option["name"]):
                    asked, done = self.forced(name, k)
                    self.assertEqual(done[f"{name}_choice"], k)
                    if f"{name}_party_{k}" in done:
                        self.assertEqual(done[f"{name}_party_done"], asked[f"{name}_party_{k}"])
                        self.assertEqual(done[f"{name}_party_done"], option["party"])
                    if f"{name}_capital_{k}" in done:
                        self.assertEqual(done[f"{name}_capital_done"], -option["capital"])
                    if f"{name}_loyalty_{k}" in done:
                        self.assertEqual(done[f"{name}_loyalty_done"], option["loyalty"])
                    if f"{name}_chance_{k}" in done:
                        self.assertAlmostEqual(done[f"{name}_chance_done"], asked[f"{name}_chance_{k}"])

    def test_an_answer_moves_standing_loyalty_and_capital_as_stated(self):
        name = "events_health_bid"
        asked, done = self.forced(name, 1)
        minister = asked[f"{name}_minister"]
        self.assertGreater(minister, 0)
        self.assertEqual(done["events_party_now"], 0.0)
        key = self.model.dims["cabinet_minister"].members[minister - 1]
        self.assertEqual(done[f"events_loyalty_{key}"], 12.0)
        asked, done = self.forced("events_trade_deal", 1)
        self.assertEqual(done["events_capital_now"], -10.0)  # stage S40: 15 before; the deal now buys more for less
        asked, done = self.forced("events_conference", 1)
        self.assertEqual(done["events_party_now"], 10.0)

    def test_a_by_election_lost_moves_a_seat(self):
        lost = held = 0
        for seed in range(1, 13):
            asked, done = self.forced("events_by_election", 3, seed=seed)
            before, after = self.seats_asked, self.last.column("seats")
            if done["events_by_election_lost"]:
                lost += 1
                self.assertEqual(after[0], before[0] - 1)
                self.assertEqual(sum(after), sum(before))
            else:
                held += 1
                self.assertEqual(after, before)
        self.assertGreater(lost, 0)
        self.assertGreater(held, 0)

    def test_a_pledge_dropped_no_longer_counts(self):
        params = {"pledge_waiting_list": True}
        asked, done = self.forced("events_review_waiting_list", 2, params=params)
        self.assertTrue(asked["pledge_waiting_list_taken"])
        self.assertFalse(done["pledge_waiting_list_taken"])
        self.assertTrue(done["events_dropped_waiting_list"])

    def test_without_the_mod_the_game_is_as_it_was(self):
        s = self.scenario
        plain = Model(SCENARIO)
        a = Simulation(plain, s.seed, s.preset, s.params, s.levers, {}).run(24)
        self.assertFalse(any(d["name"].startswith("events_") for d in plain.dilemmas))
        self.assertTrue(all(r["pay_claim_room"] for r in a))


if __name__ == "__main__":
    unittest.main()
