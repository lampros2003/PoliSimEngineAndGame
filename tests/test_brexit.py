"""Brexit as a deck of dated questions (stage S43.3, models/uk2017/brexit, written by tools/uk/brexit.py).

Over 16 terms on each side of the 2017 Parliament (seeds 1000 to 1015, every question answered at
random as it comes) the tests hold that each round of the talks opens in its own month and each
other dated question in its month or within two after it; that a term always reaches one of the
endings (left with a deal, left with no deal, an extension still running, or Brexit stopped) and
never passes exit day as a member with nothing decided; that a second referendum comes only after
the Commons has voted the deal down, and stops Brexit rarely; that a lost vote on the deal is
followed by a general election in most terms; that no month brings three questions. Each
question can be put (`events_force`) and each of its answers given, and an answer does what its
sheet states: the party's standing, the political capital, the majority for the deal, how far
exit day moves, the chance the government falls and the chance Brexit is stopped.
"""

from __future__ import annotations

import random
import statistics
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Model, Simulation, load_scenario  # noqa: E402
from brexit import MAR_2019, PARAMS, QUESTIONS  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK2017 = ROOT / "models" / "uk2017"
MODS = [UK2017 / "cabinet", UK2017 / "party", UK2017 / "brexit"]
SIDES = ("conservative", "labour")
SEEDS = range(1000, 1016)
MONTHS = 60
KEPT = ["step", "player_governs", "election_now", "events_brexit_stage", "events_exit_month", "events_month",
        "events_months_left", "events_lost_now", "events_passed_now", "events_referendum_now", "events_remain_won",
        "events_vote_majority", "events_majority_now"]


def play(model: Model, scenario, seed: int) -> dict:
    """A term with every question answered at random as it comes: {asked: {month: [names]}, rows}."""
    rng = random.Random(seed)
    options = {d["name"]: len(d["options"]) for d in model.dilemmas}
    sim = Simulation(model, seed, scenario.preset, scenario.params, scenario.levers, {})
    asked: dict[int, list[str]] = {}
    rows = []
    for _ in range(MONTHS):
        row = sim.step()
        rows.append({k: row.get(k) for k in KEPT})
        for name, n in options.items():
            if row.get(name + "_open"):
                asked.setdefault(row["step"] + 1, []).append(name)
                sim.commands.setdefault(sim.steps_done, {})[name] = rng.randint(1, n)
    return {"asked": asked, "rows": rows}


def ending(rows: list[dict]) -> str:
    last = rows[-1]
    return {1: "deal", 2: "no deal", 4: "stayed"}.get(last["events_brexit_stage"], "extension")


class Brexit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenarios, cls.models, cls.games = {}, {}, {}
        for side in SIDES:
            path = UK2017 / "scenarios" / f"2017_{side}.toml"
            cls.scenarios[side] = load_scenario(path)
            cls.models[side] = Model(path, mods=MODS)
            cls.games[side] = [play(cls.models[side], cls.scenarios[side], seed) for seed in SEEDS]

    def all_games(self):
        for side in SIDES:
            for game in self.games[side]:
                yield side, game

    # ------------------------------------------------------------------ the calendar

    def test_each_dated_question_opens_in_its_month(self):
        for side, game in self.all_games():
            for q in QUESTIONS:
                if "month" not in q:
                    continue
                name = f"events_{q['name']}"
                months = [m for m, names in game["asked"].items() if name in names]
                governing = game["rows"][q["month"] - 1]["player_governs"]
                with self.subTest(side=side, question=name):
                    if q.get("brexit"):
                        self.assertEqual(months, [q["month"]] if governing else months)
                    elif governing:
                        self.assertEqual(len(months), 1, months)
                        self.assertIn(months[0], range(q["month"], q["month"] + 3))

    def test_no_month_brings_three_questions(self):
        for side, game in self.all_games():
            counts = [len(game["asked"].get(m, [])) for m in range(1, MONTHS + 1)]
            self.assertLess(max(counts), 3, (side, counts))
            governing = next((i for i, r in enumerate(game["rows"]) if not r["player_governs"] and i > 2), MONTHS)
            run = longest = 0
            for c in counts[:governing]:
                run = run + 1 if c == 0 else 0
                longest = max(longest, run)
            self.assertLessEqual(longest, 12, (side, counts))

    # ------------------------------------------------------------------ the endings

    def test_a_term_always_reaches_an_ending(self):
        seen = {}
        for side, game in self.all_games():
            rows = game["rows"]
            for row in rows:
                if row["events_brexit_stage"] == 0:  # a member never stands past exit day
                    self.assertGreaterEqual(row["events_exit_month"], row["events_month"], (side, row))
            end = ending(rows)
            seen.setdefault(side, set()).add(end)
            if end == "extension":
                self.assertGreater(rows[-1]["events_exit_month"], MAR_2019)
        for side in SIDES:
            self.assertTrue({"deal", "no deal"} <= seen[side], (side, seen[side]))

    def test_a_second_referendum_only_after_a_lost_vote_and_rarely_stops_brexit(self):
        stopped = 0
        for side, game in self.all_games():
            rows = game["rows"]
            for i, row in enumerate(rows):
                if row["events_referendum_now"]:
                    self.assertTrue(any(r["events_lost_now"] for r in rows[:i]), side)
            stopped += any(r["events_remain_won"] for r in rows)
        self.assertLessEqual(stopped, 2, stopped)

    def test_a_lost_vote_brings_an_early_election_in_most_terms(self):
        lost = followed = 0
        elections = set()
        for side, game in self.all_games():
            rows = game["rows"]
            first = next((r["step"] for r in rows if r["events_lost_now"]), None)
            held = [r["step"] for r in rows if r["election_now"] and r["step"] > 1]
            elections.update(held)
            if first is not None:
                lost += 1
                followed += any(m > first for m in held)
        self.assertGreater(lost, 8)
        self.assertGreater(followed / lost, 0.5, (followed, lost))
        self.assertGreater(len(elections), 3, elections)  # the 2019 election is not fixed to a month

    def test_the_exit_clock_counts_down(self):
        for side, game in self.all_games():
            for row in game["rows"]:
                if row["events_brexit_stage"] == 0:
                    self.assertEqual(row["events_months_left"], max(row["events_exit_month"] - row["events_month"], 0))
                else:
                    self.assertEqual(row["events_months_left"], 0)
                    self.assertEqual(row["events_majority_now"], 0.0)

    # ------------------------------------------------------------------ the answers

    def forced(self, side: str, name: str, answer: int, months: int, seed: int = 3):
        """A game to `months` (first answers), then the question put and answered: the rows of the
        month it was put, of the answer, and of the month after. A state's column holds its value
        after the month's step."""
        model, s = self.models[side], self.scenarios[side]
        sim = Simulation(model, seed, s.preset, s.params, s.levers, {})
        names = {d["name"]: len(d["options"]) for d in model.dilemmas}
        number = [q["name"] for q in QUESTIONS].index(name.removeprefix("events_")) + 1
        for _ in range(months):
            row = sim.step()
            for other in names:
                if row.get(other + "_open"):
                    sim.commands.setdefault(sim.steps_done, {})[other] = 1
        sim.set_param("events_force", number)
        asked = sim.step()
        self.assertTrue(asked[f"{name}_open"], (side, name))
        sim.set_param("events_force", 0)
        for other in names:
            if asked.get(other + "_open"):
                sim.commands.setdefault(sim.steps_done, {})[other] = answer if other == name else 1
        done = sim.step()
        return asked, done, sim.step()

    def test_every_answer_does_what_its_sheet_states(self):
        for side in SIDES:
            for q in QUESTIONS:
                name = f"events_{q['name']}"
                months = q["month"] - 1 if "month" in q else 15
                for k, option in enumerate(q["options"], 1):
                    with self.subTest(side=side, question=name, answer=option["name"]):
                        asked, done, after = self.forced(side, name, k, months)
                        self.assertEqual(done[f"{name}_choice"], k)
                        for kind in ("party", "capital", "majority", "chance"):
                            if f"{name}_{kind}_{k}" in asked:
                                self.assertAlmostEqual(done[f"{name}_{kind}_done"], asked[f"{name}_{kind}_{k}"], msg=kind)
                        if q["name"] == "deal_vote" and k <= 3:  # the Commons votes as the sheet counted
                            self.assertEqual(done["events_vote_majority"], asked[f"{name}_majority_{k}"])
                            self.assertEqual(done["events_passed_now"], asked[f"{name}_majority_{k}"] > 0)
                        if f"{name}_exit_{k}" in asked and not done["events_fell"]:
                            self.assertEqual(done["events_exit_month"] - asked["events_exit_month"], asked[f"{name}_exit_{k}"])
                        if f"{name}_remain_{k}" in asked and asked[f"{name}_remain_{k}"] > 0 and not done["events_fell"]:
                            self.assertAlmostEqual(done["events_referendum_odds"], asked[f"{name}_remain_{k}"])

    def test_brexit_is_stopped_only_at_long_odds(self):
        odds = {p[0]: p[2] for p in PARAMS}
        self.assertLessEqual(odds["remain_odds_con"], 0.05)  # near impossible for a Conservative government
        self.assertLessEqual(odds["remain_odds_lab"], 0.3)  # possible, at long odds, for Labour

if __name__ == "__main__":
    unittest.main()
