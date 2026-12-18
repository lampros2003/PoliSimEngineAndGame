"""Stage S40: the events' deck costs a careless player and repays a careful one
(models/uk/events, tools/uk/events.py).

Each course below is played over a term with the scenario's mods (the cabinet, the party, the
events), three pledges and a few seeds, in four ways that differ only in how the deck's questions
are answered; every other question gets its first answer, as the courses always have:

- no deck: the deck at rest (its pace at nought), so it puts no question;
- the first answer to each question;
- a random answer, of those the political capital will pay for;
- a careful answer: of those the capital will pay for, the one with the best approval on the
  question's sheet, as the sheet works it out (each answer played up to 12 months ahead, or to
  the election, with `look_ahead` on), plus its "If missed at the election" column.

Against no deck, random answers cost at most about a point of approval at the election and
careful ones gain about half a point to a point and a half. The bands here are wider, so that a
change elsewhere in the model does not make them fail by chance: random answers lose less than 1.2
points, careful ones gain between 0.2 and 2, and careful answers beat random and first answers.
"""

from __future__ import annotations

import random
import statistics
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from engine import Model, Simulation, load_scenario  # noqa: E402
from test_pledges import PLANS, SCALED  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"
UK = ROOT / "models" / "uk"
MODS = [UK / "cabinet", UK / "party", UK / "events"]
PLEDGES = ["waiting_list", "homes_built", "crime_incidents"]
SEEDS = (1, 2, 3)
ELECTION = 54  # the row of the election month
AHEAD = 12  # the months a question's sheet looks ahead


def plan_of(*rows):
    return [(step, lever, value, lever in SCALED) for row in rows for step, lever, value in PLANS[row]]


COURSES = {
    "nothing": [],
    "the pledges' plans": plan_of("waiting_list", "homes_built", "crime_incidents"),
    "tax: basic rate and VAT 21%": [(1, "basic_rate", 0.21, False), (1, "vat_rate", 0.21, False)],
    "big spend": [(1, "spending_health", 1.10, True), (1, "benefits_bill", 1.05, True)],
}


class Game:
    def __init__(self, model, scenario, plan, seed, style):
        self.model, self.scenario, self.seed, self.style = model, scenario, seed, style
        symbols = scenario.model.symbols
        self.start = {}
        for step, lever, value, scaled in plan:
            self.start.setdefault(step, {})[lever] = round(float(symbols[lever].initial) * value, 2) if scaled else value
        self.params = {**scenario.params, **{f"pledge_{k}": True for k in PLEDGES}}
        if style == "no deck":
            self.params.update(events_pace_first=0.0, events_pace_step=0.0)
        self.options = {d["name"]: len(d["options"]) for d in model.dilemmas}
        self.rng = random.Random(seed)

    def sim(self, commands):
        return Simulation(self.model, self.seed, self.scenario.preset, self.params, self.scenario.levers, commands)

    def play(self) -> float:
        """Your party's approval at the election, in points."""
        sim = self.sim({s: dict(c) for s, c in self.start.items()})
        row = None
        for t in range(ELECTION + 1):
            row = sim.step()
            if t == ELECTION:
                break
            asked = [d for d in self.options if row.get(d + "_open") and not sim.commands.get(t + 1, {}).get(d)]
            for d in asked:
                answer = self.answer(sim, row, t, d) if d.startswith("events_") else 1
                sim.commands[t + 1] = {**sim.commands.get(t + 1, {}), d: answer}
        return row["own_support"] * 100.0

    def answer(self, sim, row, t, name) -> int:
        n = self.options[name]
        cost = [-(row.get(f"{name}_capital_{k}") or 0.0) for k in range(1, n + 1)]
        affordable = [k for k in range(1, n + 1) if cost[k - 1] <= row["political_capital"] + 1e-9] or [n]
        if self.style == "first":
            return 1
        if self.style == "random":
            return self.rng.choice(affordable)
        # Careful: the sheet's approval at its last month, and what a pledge missed costs.
        months = int(row["months_to_election"])
        ahead = months if 1 <= months < AHEAD else AHEAD
        missed = row.get("events_off_course", 0.0) if name == "events_pledge_attack" else 1.0
        score = {}
        for k in affordable:
            commands = {s: dict(c) for s, c in sim.commands.items()}
            commands.setdefault(t + 1, {})[name] = k
            branch = self.sim(commands)
            branch.run(t + 1)
            branch.set_param("look_ahead", True)
            seen = branch.run(ahead)[-1]["own_support"] * 100.0
            score[k] = seen + (row.get(f"{name}_election_{k}") or 0.0) * missed
        return max(affordable, key=lambda k: (score[k], -cost[k - 1], -k))


class DeckBalance(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(SCENARIO)
        cls.model = Model(SCENARIO, mods=MODS)
        cls.got = {}
        for style in ("no deck", "first", "random", "careful"):
            cls.got[style] = [Game(cls.model, cls.scenario, plan, seed, style).play()
                              for plan in COURSES.values() for seed in SEEDS]

    def against_no_deck(self, style) -> float:
        return statistics.mean(self.got[style]) - statistics.mean(self.got["no deck"])

    def test_random_answers_cost_at_most_about_a_point(self):
        self.assertGreater(self.against_no_deck("random"), -1.2, self.got)

    def test_careful_answers_gain(self):
        self.assertGreater(self.against_no_deck("careful"), 0.2, self.got)
        self.assertLess(self.against_no_deck("careful"), 2.0, self.got)

    def test_care_pays(self):
        self.assertGreater(self.against_no_deck("careful"), self.against_no_deck("random") + 0.2, self.got)
        self.assertGreater(self.against_no_deck("careful"), self.against_no_deck("first") + 0.4, self.got)


if __name__ == "__main__":
    unittest.main()
