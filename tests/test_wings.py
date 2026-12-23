"""The wings of the 2017 game (stage S43.5, docs/S43-PLAN.md, "S43.5, as built").

Each side is played from one of its three wings, a scenario file each in models/uk2017/scenarios
(the one with no wing in its name is the middle wing). The tests hold that:

- what the start screen shows of a wing (its share of the MPs, its Brexit aim, its core vote, how
  far each wing trusts you) is what the model starts with, and the wings of a side differ;
- each wing can reach every ending its side can reach: a route of answers (the deal put while the
  whips' count is for it, or the hard or the second-referendum answer at each crossroads) reaches
  the deal, no deal and a second referendum that stops Brexit in at least the share of games that
  ROUTES names (stage S54; it was one seed for each);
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

from engine import Model, Simulation, load_scenario, run_side_by_side  # noqa: E402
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
# Stage S54: how many of the games on seeds 1 to GAMES[ending] must reach each ending by its route.
# On those seeds they reach the deal in 6, 11, 8, 11, 7 and 11 of 12 games, no deal in 12 of 12 (8 for the
# Socialist left, whose least-liked answer can still pass the deal) and a held referendum in 3, 3, 3, 5, 6 and 6.
# Each bar leaves room for a few games to change; none is under what one pinned seed asked for. One Nation often needs the soft deal carried by the opposition (stage S51).
# A second referendum is won at long odds (3% to 30%), so those games are played with the odds at one: they
# count how often the route wins its confidence vote and holds the referendum, and that a win keeps
# the country in. The wing's own odds are held above zero apart (test_each_wing_reaches_each_ending).
GAMES = {"deal": 12, "no deal": 12, "stayed": 12}
ROUTES = {
    "2017_conservative_one_nation": {"deal": 4, "no deal": 10, "stayed": 1},
    "2017_conservative": {"deal": 8, "no deal": 10, "stayed": 1},
    "2017_conservative_brexiteers": {"deal": 5, "no deal": 10, "stayed": 1},
    "2017_labour_left": {"deal": 8, "no deal": 5, "stayed": 3},
    "2017_labour": {"deal": 4, "no deal": 10, "stayed": 4},
    "2017_labour_heartland": {"deal": 8, "no deal": 10, "stayed": 4},
}
ODDS = {"conservative": ("con_one_nation", "con_mainstream", "con_brexiteers"), "labour": ("lab_left", "lab_moderates", "lab_heartland")}
ENDINGS = {1: "deal", 2: "no deal", 4: "stayed"}
SEEDS = range(1000, 1012)  # stage S54: twelve terms, where it was four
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
        for side, names in FILES.items():
            for name, wing in zip(names, ODDS[side]):
                scenario, _ = self.loaded[name]
                odds = "events_remain_odds_" + wing
                self.assertGreater(self.first[name]["events_remain_odds"], 0.0, name)
                certain = load_scenario(SCENARIOS / f"{name}.toml")
                certain.params = {**certain.params, odds: 1.0}
                items = [(goal, seed) for goal, games in GAMES.items() for seed in range(1, games + 1)]
                reached = run_side_by_side(
                    SCENARIOS / f"{name}.toml", items,
                    lambda model, item: route(model, certain if item[0] == "stayed" else scenario, item[1], item[0]), mods=mods(name))
                for goal, least in ROUTES[name].items():
                    got = [end for (g, _), end in zip(items, reached) if g == goal]
                    with self.subTest(wing=name, ending=goal, reached=got):
                        self.assertGreaterEqual(got.count(goal), least)

    # ------------------------------------------------------------------ a trade

    def test_no_wing_is_best_on_every_count(self):
        for side, names in FILES.items():
            rows = [k for k, w in enumerate(WHIPS) if w[2] == BLOC[side]]
            counts = {}
            for name in names:
                scenario, _ = self.loaded[name]
                terms = run_side_by_side(SCENARIOS / f"{name}.toml", SEEDS, lambda model, seed: term(model, scenario, seed), mods=mods(name))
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
