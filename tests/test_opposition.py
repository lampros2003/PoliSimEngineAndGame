"""The opposition acts (stage S39, models/uk/opposition, a mod written by tools/uk/opposition.py).

Over 12 games of a term (seeds 3000 to 3011, every question answered at random as it comes) the
tests hold the campaign's rules: the first campaign runs by the fourth month, each runs 6 to 9
months, the same subject never runs twice in a row, the pick leans toward the statistic that has
got worse most since the election, a worse statistic costs approval and a better one gains a
little, within the caps, and what a campaign moved fades after it ends. A scandal that hits the
opposition's party stops its campaign and the next starts 3 months later. The opposition's
questions come only when their triggers hold. Without the mod, or with no campaign, the game is
the game as it was; while your party does not govern the mod moves nothing. A game left alone
ends a term no more than about 2 points of approval lower with the mod than without.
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
from opposition import QUESTIONS, SUBJECTS  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"
UK = ROOT / "models" / "uk"
BASE = [UK / "cabinet", UK / "party", UK / "events"]
MODS = BASE + [UK / "opposition"]
SEEDS = range(3000, 3012)
MONTHS = 55  # a term, the election month too (July 2029)
KEYS = [s[0] for s in SUBJECTS]
KEPT = ["months_elapsed", "months_to_election", "player_governs", "own_support", "election_now",
        "opposition_on", "opposition_age", "opposition_starts", "opposition_ends",
        "opposition_picked", "opposition_shut", "opposition_subject_new", "opposition_length_new",
        "opposition_hit", "opposition_score", "opposition_step", "opposition_moved_new", "opposition_points",
        "opposition_fading", "opposition_approval", "opposition_any"] + [f"opposition_worse_{k}" for k in KEYS]


def play(model: Model, scenario, seed: int, params=None, answer=True, months=MONTHS) -> dict:
    """A term with every question answered at random as it comes (or none, with `answer` false):
    the rows (KEPT of each, the model's names only) and {month: [questions put]}."""
    rng = random.Random(seed)
    options = {d["name"]: len(d["options"]) for d in model.dilemmas}
    sim = Simulation(model, seed, scenario.preset, {**scenario.params, **(params or {})}, scenario.levers, {})
    rows, asked = [], {}
    for _ in range(months):
        row = sim.step()
        rows.append({k: row[k] for k in KEPT if k in row})
        for name, n in options.items():
            if row.get(name + "_open"):
                asked.setdefault(row["step"] + 1, []).append(name)
                if answer:
                    sim.commands.setdefault(sim.steps_done, {})[name] = rng.randint(1, n)
    return {"rows": rows, "asked": asked}


def campaigns(rows: list[dict]) -> list[dict]:
    """Each campaign: {subject, first and last month it ran (row index), length drawn, cut short}.
    A row holds a state as the month leaves it, so a campaign's subject and length are read from
    the month before it, where they were picked."""
    out = []
    for i, r in enumerate(rows):
        if not r["opposition_on"]:
            continue
        if r["opposition_age"] == 1:
            out.append({"subject": rows[i - 1]["opposition_subject_new"], "first": i, "last": i,
                        "length": rows[i - 1]["opposition_length_new"], "cut": False})
        out[-1]["last"] = i
        if r["opposition_ends"] and r["opposition_age"] < out[-1]["length"]:
            out[-1]["cut"] = True
    if out and out[-1]["last"] == len(rows) - 1 and not rows[-1]["opposition_ends"]:
        out[-1]["cut"] = True  # still running when the term was cut off
    return out


class Opposition(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(SCENARIO)
        cls.model = Model(SCENARIO, mods=MODS)
        cls.games = [play(cls.model, cls.scenario, seed) for seed in SEEDS]

    def test_the_first_campaign_runs_by_the_fourth_month(self):
        for g in self.games:
            first = next(i for i, r in enumerate(g["rows"]) if r["opposition_on"])
            self.assertLessEqual(first, 3)  # the fourth month of the game: April 2025

    def test_campaigns_run_six_to_nine_months_one_at_a_time(self):
        lengths = []
        for g in self.games:
            for c in campaigns(g["rows"]):
                self.assertTrue(6 <= c["length"] <= 9, c)
                ran = c["last"] - c["first"] + 1
                if c["cut"]:
                    self.assertLessEqual(ran, c["length"])
                else:
                    self.assertEqual(ran, c["length"], c)
                    lengths.append(ran)
        self.assertEqual(set(lengths), {6, 7, 8, 9})

    def test_a_campaign_follows_another_on_another_subject(self):
        for g in self.games:
            rows = g["rows"]
            runs = campaigns(rows)
            for a, b in zip(runs, runs[1:]):
                self.assertNotEqual(a["subject"], b["subject"])
                if not any(r["opposition_hit"] or r["election_now"] for r in rows[a["last"]:b["first"]]):
                    self.assertEqual(b["first"], a["last"] + 1)  # one ends, the next begins

    def test_the_pick_leans_toward_the_statistic_worse_most_since_the_election(self):
        worst = picks = 0
        worse_picked, worse_all = [], []
        for g in self.games:
            for r in g["rows"]:
                if not r["opposition_starts"]:
                    continue
                open_ = [k for i, k in enumerate(KEYS, 1) if i != r["opposition_shut"]]
                worse = {k: max(min(r[f"opposition_worse_{k}"], 3.0), 0.0) for k in open_}
                picked = KEYS[r["opposition_picked"] - 1]
                picks += 1
                worse_picked.append(worse[picked])
                worse_all.append(statistics.mean(worse.values()))
                if max(worse.values()) > 0.5 and worse[picked] == max(worse.values()):
                    worst += 1
        print(f"\n  {picks} picks; the worst statistic picked {worst} times; mean steps worse picked "
              f"{statistics.mean(worse_picked):.2f}, of all open subjects {statistics.mean(worse_all):.2f}")
        self.assertGreater(picks, 60)
        self.assertGreater(statistics.mean(worse_picked), 1.5 * statistics.mean(worse_all))
        self.assertGreater(worst / picks, 1 / 4)

    def test_worse_costs_and_better_gains_within_the_caps(self):
        cost = gain = 0
        for g in self.games:
            for r in g["rows"]:
                self.assertTrue(-2.5 - 1e-9 <= r["opposition_moved_new"] <= 1.0 + 1e-9, r)
                if not r["opposition_on"] or not r["player_governs"]:
                    continue
                if r["opposition_score"] > 0.0:
                    self.assertLess(r["opposition_step"], 0.0)
                    self.assertGreaterEqual(r["opposition_step"], -0.25 - 1e-9)
                    cost += 1
                elif r["opposition_score"] < 0.0:
                    self.assertGreater(r["opposition_step"], 0.0)
                    self.assertLessEqual(r["opposition_step"], 0.15 + 1e-9)
                    gain += 1
        self.assertGreater(cost, 0)
        self.assertGreater(gain, 0)

    def test_what_a_campaign_moved_fades_after_it_ends(self):
        seen = 0
        for g in self.games:
            rows = g["rows"]
            for i, r in enumerate(rows):
                if not r["opposition_ends"] or abs(r["opposition_moved_new"]) < 0.05 or i + 7 > len(rows):
                    continue
                left = [abs(rows[i + m]["opposition_fading"]) for m in range(1, 7)]
                if any(rows[i + m]["opposition_ends"] for m in range(1, 7)):
                    continue  # another ended inside the six months, and adds its own
                seen += 1
                self.assertTrue(all(b <= a + 1e-9 for a, b in zip(left, left[1:])), left)
                self.assertLess(left[0], abs(r["opposition_fading"] + r["opposition_moved_new"]))
                self.assertAlmostEqual(left[-1], 0.0, places=9)
        self.assertGreater(seen, 10)

    def test_the_points_are_the_approval_the_row_gives_back(self):
        for g in self.games:
            for r in g["rows"][1:]:
                if r["player_governs"]:
                    # the approval is the points turned through last month's slope, so near them
                    self.assertAlmostEqual(r["opposition_approval"] * 100.0, r["opposition_points"],
                                           delta=0.02 + 0.1 * abs(r["opposition_points"]))

    def test_a_scandal_on_the_opposition_stops_its_campaign(self):
        hits = 0
        for seed in range(3100, 3112):
            g = play(self.model, self.scenario, seed, {"scandal_sure_opposition_month": 20}, answer=False, months=32)
            rows = g["rows"]
            for i, r in enumerate(rows):
                if not (r["opposition_hit"] and r["opposition_on"]) or i + 5 > len(rows):
                    continue
                hits += 1
                self.assertTrue(r["opposition_ends"])
                self.assertEqual([rows[i + m]["opposition_on"] for m in range(1, 5)], [False, False, False, True], (seed, i))
        self.assertGreater(hits, 2)

    def test_the_questions_come_only_when_their_triggers_hold(self):
        counts = {q["name"]: 0 for q in QUESTIONS}
        for g in self.games:
            rows = g["rows"]
            for month, names in g["asked"].items():
                r = rows[month - 1]  # the month before it is put, when its weight was set
                for n in names:
                    if n not in counts:
                        continue
                    counts[n] += 1
                    if n == "opposition_challenge":
                        self.assertTrue(r["opposition_on"] and 3 <= r["opposition_age"] <= 5 and r["opposition_score"] > 0.0, r)
                    else:
                        self.assertTrue(2 < r["months_to_election"] <= 12, r)
            offers = [n for names in g["asked"].values() for n in names if n.startswith("opposition_offer")]
            self.assertLessEqual(len(offers), 1)
        print(f"\n  over {len(self.games)} games: {counts}")
        self.assertTrue(all(c > 0 for c in counts.values()), counts)

    def test_without_the_mod_or_a_campaign_the_game_is_as_it_was(self):
        s = self.scenario
        plain = Model(SCENARIO, mods=BASE)
        self.assertFalse(any(d["name"].startswith("opposition_") for d in plain.dilemmas))
        a = play(plain, s, 3000, answer=False, months=24)["rows"]
        b = play(self.model, s, 3000, {"opposition_first_month": 999}, answer=False, months=24)["rows"]
        self.assertFalse(any(r["opposition_on"] for r in b))
        self.assertEqual([r["own_support"] for r in a], [r["own_support"] for r in b])

    def test_nothing_moves_while_your_party_does_not_govern(self):
        early = ROOT / "models" / "uk" / "scenarios" / "early_election.toml"
        scenario = load_scenario(early)
        model = Model(early, mods=MODS)
        out = 0
        for seed in range(3200, 3204):
            for r in play(model, scenario, seed, answer=False, months=30)["rows"]:
                if r["player_governs"] is False and not r["election_now"]:
                    out += 1
                    self.assertFalse(r["opposition_on"] and not r["opposition_ends"], r)
                    self.assertEqual(r["opposition_points"], 0.0)
                    self.assertEqual(r["opposition_approval"], 0.0)
        self.assertGreater(out, 0, "no game lost office")

    def test_a_game_left_alone_ends_no_more_than_two_points_lower(self):
        s = self.scenario
        plain = Model(SCENARIO, mods=BASE)
        moves = []
        for seed in range(2025, 2033):
            before = play(plain, s, seed, answer=False)["rows"][-1]["own_support"] * 100.0
            after = play(self.model, s, seed, answer=False)["rows"][-1]["own_support"] * 100.0
            moves.append(after - before)
            print(f"\n  seed {seed}: approval at the election {before:.2f}% without the opposition, {after:.2f}% with it "
                  f"({after - before:+.2f} pts)", end="")
        print(f"\n  mean {statistics.mean(moves):+.2f} pts, largest fall {min(moves):+.2f} pts")
        self.assertTrue(all(-2.0 <= m <= 1.0 for m in moves), moves)


if __name__ == "__main__":
    unittest.main()
