"""The wings of the 2017 game (stage S43.5, docs/S43-PLAN.md, "S43.5, as built").

Each side is played from one of its three wings, a scenario file each in models/uk2017/scenarios
(the one with no wing in its name is the middle wing). The tests hold that:

- what the start screen shows of a wing (its share of the MPs, its Brexit aim, its core vote, how
  far each wing trusts you) is what the model starts with, and the wings of a side differ;
- each wing can reach every ending its side can reach: a route of answers (the deal put while the
  whips' count is for it, or the hard or the second-referendum answer at each crossroads) reaches
  the deal, no deal and a second referendum that stops Brexit, on the seeds named in ROUTES;
- no wing is best on every count: over a few seeded terms with every question answered at random,
  and on the figures the sheets state, each wing of a side is best on at least one count and
  behind another wing on at least one;
- the two casts are invented: unique names, none with a surname from cabinet.STOP and none the
  2025 game's.
"""

from __future__ import annotations

import random
import statistics
import sys
import tomllib
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Model, Simulation, load_scenario  # noqa: E402
from brexit import WHIPS, WINGS  # noqa: E402
import cabinet  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK2017 = ROOT / "models" / "uk2017"
SCENARIOS = UK2017 / "scenarios"
# Each side's wings in the order of brexit.WINGS, by scenario file.
FILES = {
    "conservative": ["2017_conservative_one_nation", "2017_conservative", "2017_conservative_brexiteers"],
    "labour": ["2017_labour_left", "2017_labour", "2017_labour_heartland"],
}
BLOC = {"conservative": 1, "labour": 0}
# A seed on which the route to each ending reaches it, for each wing (found by trying seeds from 1).
# Stage S43.6: Brexit's economics changed the terms; One Nation's first seed to a deal was 32.
# Stage S43.7: 2017's own data changed the terms again; on seed 32 the deal now fails its vote
# and the term ends in no deal. One Nation's first seed to a deal is now 14.
# Stage S43.8: the partners' support, the supply terms and the questions of the state changed the
# terms again: One Nation's first seed to a deal is now 33, the Brexiteers' 6 (was 39), and the
# Brexiteers' first to Brexit stopped 1011 (was 781).
# Stage S43.10: a vote again no longer holds exit day off for good, and the scandals give way when a
# term is full: One Nation's first seed to a deal is now 6 (on 33 the deal is voted down and the
# country leaves with none).
# Stage S49.5: the issues now move the vote. In a term with no policy the NHS waiting list grows,
# One Nation's standing with its party is about 1.2 points lower at the vote on the deal, and the
# whips count it 1 to 4 MPs short on every seed tried (0 to 1999, and 0 to 59 with more spent on
# health or with the answers the party likes best). One Nation reached a deal in 1 of 64 balance
# terms before (docs/S43-PLAN.md, S43.11) and in none now (docs/S49-PLAN.md). It had no seed here.
# Stage S51: a soft deal can be carried with the opposition's votes, so One Nation has a route again:
# 10 of the seeds 1 to 24 reach a deal by it, and one with its partners' votes. It costs the party's standing and the DUP's support.
# The Socialist left's first seed to no deal is now 2 (on 3 the least-liked answer still passes the deal).
# Stage S52: the Brexiteers' first seed to a deal is now 1 (on 6 the deal is voted down).
ROUTES = {
    "2017_conservative_one_nation": {"deal": 1, "no deal": 1, "stayed": 69},
    "2017_conservative": {"deal": 1, "no deal": 2, "stayed": 86},
    "2017_conservative_brexiteers": {"deal": 1, "no deal": 1, "stayed": 1011},
    "2017_labour_left": {"deal": 1, "no deal": 2, "stayed": 5},
    "2017_labour": {"deal": 1, "no deal": 1, "stayed": 5},
    "2017_labour_heartland": {"deal": 1, "no deal": 3, "stayed": 69},
}
ENDINGS = {1: "deal", 2: "no deal", 4: "stayed"}
SEEDS = range(1000, 1004)
MONTHS = 30  # past the vote on the deal and exit day


def mods(name: str) -> list[Path]:
    side = "labour" if "labour" in name else "conservative"
    return [UK2017 / f"cabinet_{side}", UK2017 / "party", UK2017 / "brexit"]


def load(name: str):
    path = SCENARIOS / f"{name}.toml"
    return load_scenario(path), Model(path, mods=mods(name))


def route(model: Model, scenario, seed: int, goal: str, months: int = 40) -> str | None:
    """A term played toward `goal`: the deal put on the answer the whips count best for it (or held
    back), or the worst; at each crossroads the answer that leads there. The ending reached, if any."""
    rng = random.Random(seed)
    options = {d["name"]: len(d["options"]) for d in model.dilemmas}
    sim = Simulation(model, seed, scenario.preset, scenario.params, scenario.levers, {})
    for _ in range(months):
        row = sim.step()
        if row.get("events_brexit_stage") in ENDINGS:
            return ENDINGS[row["events_brexit_stage"]]
        for name, n in options.items():
            if not row.get(name + "_open"):
                continue
            pick = rng.randint(1, n)
            if name == "events_deal_vote":
                # Stage S51: 5 is the soft deal carried with the opposition's votes. It costs most, so it
                # is taken only where the others fail.
                counts = {k: row.get(f"events_deal_vote_majority_{k}") or 0.0 for k in (1, 2, 3, 5)}
                if goal == "deal":
                    best = max((1, 2, 3), key=lambda k: counts[k])
                    pick = best if counts[best] > 0 else 5 if counts[5] > 0 else 4
                else:
                    pick = min(counts, key=lambda k: counts[k])
            elif name == "events_crossroads":
                pick = {"deal": 1, "no deal": 4, "stayed": 5}[goal]
            elif name == "events_deadline":
                pick = {"deal": 1, "no deal": 4, "stayed": 2}[goal]
            sim.commands.setdefault(sim.steps_done, {})[name] = pick
    return None


def term(model: Model, scenario, seed: int) -> dict:
    """A term with every question answered at random: the counts a player would weigh."""
    rng = random.Random(seed)
    options = {d["name"]: len(d["options"]) for d in model.dilemmas}
    sim = Simulation(model, seed, scenario.preset, scenario.params, scenario.levers, {})
    first = None
    for _ in range(MONTHS):
        row = sim.step()
        if first is None and row.get("events_whip_counted"):
            first = row["events_majority_now"]
        for name, n in options.items():
            if row.get(name + "_open"):
                sim.commands.setdefault(sim.steps_done, {})[name] = rng.randint(1, n)
    return {"first_count": first if first is not None else -650.0, "standing": row["party_standing"],
            "support": row["government_support"]}


class Wings(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.loaded = {name: load(name) for names in FILES.values() for name in names}
        cls.first = {}  # the first month's row of each wing
        cls.whips = {}
        cls.base = {}  # the groups in the player's core constituency
        for name, (scenario, model) in cls.loaded.items():
            sim = Simulation(model, 1, scenario.preset, scenario.params, scenario.levers, {})
            cls.first[name] = sim.step()
            cls.whips[name] = list(sim.rt.S["events_whip_standing"])
            groups = model.dims["group"].members
            base = list(sim.rt.S["party_base"])  # bloc by group
            own = scenario.params["player_bloc"]
            cls.base[name] = {g for k, g in enumerate(groups) if base[own * len(groups) + k]}

    def wing_table(self, name: str) -> dict:
        with open(SCENARIOS / f"{name}.toml", "rb") as handle:
            return tomllib.load(handle)

    # ------------------------------------------------------------------ what the start screen shows

    def test_the_start_screen_figures_are_the_models(self):
        for side, names in FILES.items():
            rows = [k for k, w in enumerate(WHIPS) if w[2] == BLOC[side]]
            for number, name in enumerate(names):
                key, label, aim, core, odds, _ = WINGS[BLOC[side]][number]
                file = self.wing_table(name)
                shown = file["play"]["wing"]
                row = self.first[name]
                with self.subTest(wing=name):
                    self.assertEqual(file["params"]["player_bloc"], BLOC[side])
                    self.assertEqual(file["params"]["player_wing"], number)
                    self.assertEqual(shown["name"], label)
                    self.assertEqual(shown["order"], number)
                    self.assertEqual(file.get("levers", {}).get("brexit_line", aim), aim)
                    self.assertEqual(row["brexit_line"], aim)
                    self.assertAlmostEqual(shown["mps"], WHIPS[rows[number]][3])
                    self.assertTrue(shown["core_icon"].endswith(core), shown["core_icon"])
                    self.assertIn(core, self.base[name])  # the core vote is in the party's core constituency
                    self.assertEqual([self.whips[name][k] for k in rows], [float(t) for t in shown["trust"]])
                    self.assertAlmostEqual(row["events_remain_odds"], odds)
                    play = file["play"]
                    if "cabinet" not in play:  # taken from the file it names in `from`
                        play = self.wing_table(play["from"].removesuffix(".toml"))["play"]
                    self.assertEqual(play["cabinet"]["wings"], [w[1] for w in WINGS[BLOC[side]]])
                    self.assertEqual(play["cabinet"]["mod"], f"../cabinet_{side}")

    def test_the_wings_of_a_side_start_apart(self):
        for side, names in FILES.items():
            starts = []
            for name in names:
                shown = self.wing_table(name)["play"]["wing"]
                starts.append((shown["aim"], shown["core"], tuple(shown["trust"])))
            for k in range(3):
                for j in range(k):
                    for a, b in zip(starts[k], starts[j]):
                        self.assertNotEqual(a, b, (side, names[k], names[j]))
            # a different first cabinet for each wing
            holders = [tuple(sorted(cabinet.HOLDERS[side][k].items())) for k in range(3)]
            self.assertEqual(len(set(holders)), 3)

    # ------------------------------------------------------------------ every ending

    def test_each_wing_reaches_each_ending(self):
        for name, seeds in ROUTES.items():
            scenario, model = self.loaded[name]
            for goal, seed in seeds.items():
                if seed is None:
                    continue
                with self.subTest(wing=name, ending=goal):
                    self.assertEqual(route(model, scenario, seed, goal), goal)

    # ------------------------------------------------------------------ a trade

    def test_no_wing_is_best_on_every_count(self):
        for side, names in FILES.items():
            rows = [k for k, w in enumerate(WHIPS) if w[2] == BLOC[side]]
            counts = {}
            for name in names:
                scenario, model = self.loaded[name]
                terms = [term(model, scenario, seed) for seed in SEEDS]
                row = self.first[name]
                crossroads = [row[f"events_crossroads_party_{k}"] for k in range(1, 6)]
                counts[name] = {
                    # the MPs' trust, each wing by its share of the party
                    "trust": sum(WHIPS[r][3] * self.whips[name][r] for r in rows),
                    "first count": statistics.mean(t["first_count"] for t in terms),
                    "standing": statistics.mean(t["standing"] for t in terms),
                    "support": statistics.mean(t["support"] for t in terms),
                    "referendum odds": row["events_remain_odds"],
                    "party on no deal": row["events_crossroads_party_4"],
                    "party at worst": min(crossroads),
                }
            for name in names:
                others = [o for o in names if o != name]
                with self.subTest(wing=name, counts=counts[name]):
                    best = [c for c in counts[name] if all(counts[name][c] > counts[o][c] for o in others)]
                    behind = [c for c in counts[name] if any(counts[name][c] < counts[o][c] for o in others)]
                    self.assertTrue(best, "best on no count")
                    self.assertTrue(behind, "best on every count")

    # ------------------------------------------------------------------ the casts

    def test_the_casts_are_invented(self):
        stop = {s.lower() for s in cabinet.STOP}
        names_2025 = {m[1] for m in cabinet.MINISTERS}
        seen = set()
        for side, cast in cabinet.CASTS.items():
            self.assertEqual(len(cast), 15)
            for wing in range(3):
                self.assertEqual(sum(1 for m in cast if m[5] == wing), 5, (side, wing))
            for key, name, *_ in cast:
                with self.subTest(side=side, name=name):
                    self.assertNotIn(name, seen)
                    self.assertNotIn(name, names_2025)
                    self.assertNotIn(name.split()[-1].lower(), stop)
                    self.assertEqual(key, name.lower().replace(" ", "_"))
                    seen.add(name)


if __name__ == "__main__":
    unittest.main()
