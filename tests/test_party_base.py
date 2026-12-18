"""The party's base (stage S36, models/uk/party, a mod written by tools/uk/party_base.py).

The tests hold the rules as built: each party's base groups lean to it in the model's own vote;
your party's standing starts near its level and moves with your base and with how far your laws
stand from the party's places; low standing brings rebels into the Commons vote, less political
capital, a warning and then a leadership challenge whose answers each cost something; standing
moves at most a set amount a month and its causes add up to the move; at most a third of your MPs
rebel on one bill; and three
courses over a term: doing nothing stays safe, a clear New Labour course brings rebels within a
year and a warning within two, and a player who reacts survives the challenge. A game without the
mod is the game as it was.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Model, Simulation, load_scenario  # noqa: E402
from party_base import BASES, PARAMS, PLACES, PLAYER  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"
MODS = [ROOT / "models" / "uk" / "cabinet", ROOT / "models" / "uk" / "party"]
SIZE = {name: value for name, _, value, _ in PARAMS}
LINE = SIZE["line"]


class PartyBase(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenario = load_scenario(SCENARIO)
        cls.model = Model(SCENARIO, mods=MODS)
        cls.plain = Model(SCENARIO, mods=MODS[:1])
        cls.symbols = cls.scenario.model.symbols

    def sim(self, commands=None, params=None, plain=False):
        s = self.scenario
        return Simulation(self.plain if plain else self.model, s.seed, s.preset, {**s.params, **(params or {})},
                          s.levers, commands or {})

    def scaled(self, lever: str, by: float) -> float:
        return round(self.symbols[lever].initial * by, 2)

    def new_labour(self):
        """A clear New Labour course: taxes on business and the well-off cut, union law tightened
        twice, benefits and the general budget cut, over the first nine months."""
        return {1: {"corporation_tax_rate": 0.20, "higher_rate": 0.35, "additional_rate": 0.40},
                3: {"trade_union_law": 2},
                6: {"strike_limits": 1},
                7: {"benefits_bill": self.scaled("benefits_bill", 0.9)},
                9: {"spending_general": self.scaled("spending_general", 0.8)}}

    # ------------------------------------------------------------------ the data

    def test_each_base_group_leans_to_its_party(self):
        sim = self.sim()
        sim.step()
        dims = self.scenario.model.dims
        options, groups = dims["option"].members, dims["group"].members
        choice, member, voters = sim.column("choice"), sim.column("group_member"), sim.column("voters")
        n_o, n_g = len(options), len(groups)
        abstain = options.index("abstain")

        def shares(weight):
            s = [0.0] * n_o
            for t, v in enumerate(voters):
                for o in range(n_o):
                    s[o] += v * weight(t) * choice[t * n_o + o]
            voting = sum(s) - s[abstain]
            return [x / voting for x in s]

        national = shares(lambda t: 1.0)
        for bloc, names in BASES.items():
            for g in names:
                with self.subTest(bloc=bloc, group=g):
                    i = groups.index(g)
                    within = shares(lambda t: member[t * n_g + i])
                    self.assertGreater(within[options.index(bloc)], national[options.index(bloc)])
        self.assertIn("trade_unionists", BASES[PLAYER])
        self.assertIn("public_sector", BASES[PLAYER])

    def test_places_and_bases_are_the_models(self):
        sim = self.sim()
        sim.step()
        blocs = self.scenario.model.dims["bloc"].members
        place = sim.column("party_place")
        for b, bloc in enumerate(blocs):
            self.assertEqual(place[b * 4:b * 4 + 4], list(PLACES[bloc]), bloc)
        base = sim.column("party_base")
        groups = self.scenario.model.dims["group"].members
        for b, bloc in enumerate(blocs):
            named = [groups[g] for g in range(len(groups)) if base[b * len(groups) + g]]
            self.assertEqual(sorted(named), sorted(BASES[bloc]), bloc)

    # ------------------------------------------------------------------ standing

    def test_standing_starts_near_its_level_and_differs_by_seed(self):
        one = self.sim()
        a = one.step()["party_standing_new"]
        s = self.scenario
        b = Simulation(self.model, s.seed + 1, s.preset, s.params, s.levers, {}).step()["party_standing_new"]
        self.assertLessEqual(abs(a - SIZE["level"]), SIZE["spread"])
        self.assertLessEqual(abs(b - SIZE["level"]), SIZE["spread"])
        self.assertNotEqual(a, b)

    def test_doing_nothing_for_a_term_keeps_standing_safe(self):
        rows = self.sim().run(59)
        low = min(r["party_standing_new"] for r in rows)
        self.assertGreater(low, LINE + 15, low)
        self.assertEqual(max(r["party_months_left"] for r in rows), 0)
        self.assertFalse(any(r.get("party_challenge_open") for r in rows))

    def test_a_move_away_lowers_standing_and_a_move_back_restores_it(self):
        away = self.sim({1: {"corporation_tax_rate": 0.20}})
        still = self.sim()
        rows, alone = away.run(12), still.run(36)
        self.assertLess(rows[1]["party_standing_new"], alone[1]["party_standing_new"] - SIZE["jolt"] + 0.5)
        self.assertLess(rows[11]["party_standing_new"], alone[11]["party_standing_new"] - 5.0)
        away.commands[12] = {"corporation_tax_rate": 0.25}
        back = away.run(24)
        self.assertGreater(back[-1]["party_standing_new"], rows[11]["party_standing_new"] + 2.0)
        self.assertLess(abs(back[-1]["party_standing_new"] - alone[35]["party_standing_new"]), 2.0)

    def test_a_base_group_counts_double(self):
        sim = self.sim()
        rows = sim.run(30)
        for r in rows:
            want = SIZE["approval_weight"] * (2.0 * r["party_base_change"] + r["party_all_change"])
            self.assertAlmostEqual(r["party_from_approval"], want, places=9)

    # ------------------------------------------------------------------ rebels

    def test_rebels_grow_with_the_move_and_as_standing_falls(self):
        small = self.sim({1: {"corporation_tax_rate": 0.225}})
        large = self.sim({1: {"corporation_tax_rate": 0.20}})
        low = self.sim({1: {"corporation_tax_rate": 0.20}}, params={"party_level": 40.0})
        toward = self.sim({1: {"corporation_tax_rate": 0.30}})
        for s in (small, large, low, toward):
            s.run(2)
        a, b, c, d = (s.votes[0]["rebels"] for s in (small, large, low, toward))
        self.assertGreater(a, 0)
        self.assertGreater(b, a)
        self.assertGreater(c, b)
        self.assertEqual(d, 0)  # towards the party's place: no rebels
        vote = large.votes[0]
        plain = self.sim({1: {"corporation_tax_rate": 0.20}}, plain=True)
        plain.run(2)
        self.assertEqual(vote["for"], plain.votes[0]["for"] - b)  # the rebels leave the ayes for the noes
        self.assertEqual(vote["seats"], plain.votes[0]["seats"])

    def test_a_bill_can_fail_on_rebels(self):
        # Cannabis made legal: a move to liberty that only the parties to the left back. With
        # standing at its level it passes with rebels; with standing low they defeat it.
        bill = {1: {"cannabis_law": 2}}
        high, low = self.sim(bill), self.sim(bill, params={"party_level": 20.0})
        high.run(2), low.run(2)
        self.assertTrue(high.votes[0]["passed"])
        self.assertGreater(high.votes[0]["rebels"], 0)
        self.assertFalse(low.votes[0]["passed"])
        self.assertGreater(low.votes[0]["rebels"], high.votes[0]["rebels"])
        plain = self.sim(bill, plain=True)
        plain.run(2)
        self.assertTrue(plain.votes[0]["passed"])

    def test_at_most_a_third_of_your_mps_rebel_on_one_bill(self):
        # Standing at 0 and a bill that moves two stances away at once: without the cap the rebels
        # would be more than the party's MPs.
        bill = {1: {"cannabis_law": 2, "corporation_tax_rate": 0.15}}
        sim = self.sim({1: {"cannabis_law": 2}}, params={"party_level": 0.0, "party_spread": 0.0,
                                                         "party_rebel_share": 1.0})
        sim.run(2)
        seats = sim.column("seats")[0]
        self.assertGreater(sim.votes[0]["rebels"], seats * SIZE["rebel_share"])  # it would be more
        sim = self.sim({1: {"cannabis_law": 2}}, params={"party_level": 0.0, "party_spread": 0.0})
        sim.run(2)
        most = int(seats * SIZE["rebel_share"] + 1e-6)
        self.assertEqual(sim.votes[0]["rebels"], most)
        self.assertFalse(sim.votes[0]["passed"])  # a third of the party still defeats it
        both = self.sim(bill, params={"party_level": 0.0, "party_spread": 0.0})
        both.run(2)
        self.assertTrue(all(v["rebels"] <= most for v in both.votes), both.votes)

    # ------------------------------------------------------------------ money

    def test_capital_follows_the_base_within_fifteen_percent(self):
        sim, plain = self.sim(self.new_labour()), self.sim(self.new_labour(), plain=True)
        rows, theirs = sim.run(24), plain.run(24)
        for r, t in zip(rows, theirs):
            # At most 15% of what the month earns before the cabinet's costs (1.5 a month, and up
            # to 5 more on the poll rating).
            self.assertLessEqual(abs(r["party_funds"]), SIZE["funds_most"] * 6.5 + 1e-9)
            # Stage S40: less what holding near the top holds back.
            self.assertAlmostEqual(r["capital_earned"], t["capital_earned"] + r["party_funds"] - r["party_capital_slowed"], places=9)
        self.assertLess(rows[-1]["party_funds"], -0.1)  # the base has turned away: less capital

    # ------------------------------------------------------------------ the three courses

    def test_new_labour_brings_rebels_within_a_year_and_a_warning_within_two(self):
        sim = self.sim(self.new_labour())
        rows = sim.run(24)
        rebels = [v for v in sim.votes if v["rebels"] > 0]
        self.assertTrue(rebels and rebels[0]["step"] < 12, sim.votes)
        warned = [t for t, r in enumerate(rows) if r["party_months_left"] > 0]
        self.assertTrue(warned and warned[0] < 24, [r["party_standing_new"] for r in rows])
        self.assertEqual([rows[t]["party_months_left"] for t in warned[:3]], [3, 2, 1])
        opened = [t for t, r in enumerate(rows) if r.get("party_challenge_open")]
        self.assertTrue(opened and opened[0] == warned[0] + 3, (warned, opened))

    def test_a_player_who_reacts_survives_the_challenge(self):
        sim = self.sim(self.new_labour())
        rows = sim.run(24)
        warned = next(t for t, r in enumerate(rows) if r["party_months_left"] > 0)
        # The union laws back as the capital allows after the first warning (each costs about 21,
        # and the capital earns under 4 a month by then),
        # and the unions' pay rise whenever the party asks.
        sim = self.sim({**self.new_labour(), warned + 8: {"trade_union_law": 1}, warned + 14: {"strike_limits": 0}})
        rows = []
        for t in range(59):
            r = sim.step()
            rows.append(r)
            if r.get("party_challenge_open") and not sim.commands.get(t + 1):
                sim.commands[t + 1] = {"party_challenge": 1}
        self.assertFalse(any(r["party_out"] for r in rows))
        self.assertGreater(rows[-1]["party_standing_new"], LINE)
        passed = {v["lever"] for v in sim.votes if v["step"] > warned and v["passed"]}
        self.assertEqual(passed, {"trade_union_law", "strike_limits"})

    def parts(self, sim, r) -> float:
        """The month's causes added up, `r` being the month `sim` has just run."""
        return (r["party_part_level"] + sum(r[f"party_part_base_{g}"] for g in BASES[PLAYER]) + r["party_part_poll"]
                + sum(r[f"party_part_laws_{k}"] for k in ("state", "order", "green", "nation")) + r["party_part_resigned"]
                + r["party_part_relief"])

    def test_a_month_moves_standing_at_most_its_cap_and_the_causes_add_up(self):
        # A New Labour course, and the same with the party's level dropped to 0 after standing is
        # drawn (a pull of 10 a month on top of the laws): the cap holds the fall.
        groups = self.scenario.model.dims["group"].members
        for drop in (False, True):
            sim = self.sim(self.new_labour())
            capped = 0
            for t in range(24):
                r = sim.step()
                if t == 0:
                    if drop:
                        sim.set_param("party_level", 0.0)
                    continue
                mood = r["party_move"] - r["party_part_relief"]
                self.assertLessEqual(abs(mood), SIZE["month_most"] + 1e-9, f"month {t}")
                capped += abs(mood) > SIZE["month_most"] - 1e-6
                if 0.0 < r["party_standing_new"] < 100.0:
                    self.assertAlmostEqual(self.parts(sim, r), r["party_move"], places=9, msg=f"month {t}")
                # Only your own base groups count.
                base = {groups[i] for i, b in enumerate(sim.column("party_raw_base")) if b != 0.0}
                self.assertLessEqual(base, set(BASES[PLAYER]))
                if t == 1:  # the first month's cuts move the state stance away
                    self.assertLess(r["party_part_laws_state"], 0.0)
            if drop:
                self.assertGreater(capped, 0)

    # ------------------------------------------------------------------ the challenge's answers

    def challenged(self, answer: int, params=None):
        sim = self.sim(params={"party_level": 20.0, **(params or {})})
        rows = sim.run(5)
        opened = next(t for t, r in enumerate(rows) if r.get("party_challenge_open"))
        self.assertEqual([r["party_months_left"] for r in rows[:opened]], [3, 2, 1])
        before = rows[-1]
        sim.commands[5] = {"party_challenge": answer}
        return before, sim.step(), sim

    def test_giving_the_unions_a_pay_rise(self):
        before, after, sim = self.challenged(1)
        self.assertGreater(after["party_standing_new"], before["party_standing_new"] + SIZE["pay_relief"] - 5.0)
        self.assertEqual(after["party_months_left"], 0)
        # The answer is its own cause, whole, beside the month's others.
        self.assertEqual(after["party_part_relief"], SIZE["pay_relief"])
        self.assertAlmostEqual(self.parts(sim, after), after["party_move"], places=9)
        plain = self.sim(params={"party_level": 20.0})
        plain.run(5)
        self.assertGreater(after["public_pay"], plain.step()["public_pay"] * 1.02)

    def test_facing_the_vote_follows_the_odds(self):
        before, won, _ = self.challenged(2, {"party_odds_least": 0.0, "party_odds_most": 0.0})
        self.assertFalse(won["party_out"])
        self.assertEqual(won["party_part_relief"], SIZE["vote_relief"])
        self.assertGreater(won["party_standing_new"], before["party_standing_new"] + SIZE["vote_relief"] - 5.0)
        _, lost, sim = self.challenged(2, {"party_odds_least": 1.0, "party_odds_most": 1.0})
        self.assertTrue(lost["party_out"])
        self.assertEqual(lost["party_part_relief"], 0.0)  # a lost vote gives nothing
        self.assertTrue(sim.step()["party_out"])  # for good
        # The odds shown are the odds the vote is held at, and they follow standing.
        before, _, _ = self.challenged(3)
        want = min(max(SIZE["odds_at_line"] + SIZE["odds_per_point"] * (LINE - before["party_standing_new"]),
                       SIZE["odds_least"]), SIZE["odds_most"])
        self.assertAlmostEqual(before["party_challenge_odds"], want, places=9)
        self.assertGreater(before["party_challenge_odds"], SIZE["odds_at_line"])

    def test_buying_off_the_rebels_costs_capital(self):
        before, after, _ = self.challenged(3)
        _, other, _ = self.challenged(1)
        self.assertAlmostEqual(other["capital_earned"] - after["capital_earned"], SIZE["buy_capital"], delta=0.5)
        self.assertEqual(after["party_part_relief"], SIZE["buy_relief"])
        self.assertGreater(after["party_standing_new"], before["party_standing_new"] + SIZE["buy_relief"] - 5.0)

    # ------------------------------------------------------------------ the cabinet

    def test_a_resignation_costs_standing(self):
        ward = {1: {"spending_health": self.scaled("spending_health", 1.10), "basic_rate": 0.22},
                2: {"benefits_bill": self.scaled("benefits_bill", 1.10)},
                3: {"spending_education": self.scaled("spending_education", 1.10)}}
        rows = self.sim(ward).run(12)
        gone = next(t for t, r in enumerate(rows) if r["cabinet_resignations"])
        self.assertAlmostEqual(rows[gone]["party_resigned"], SIZE["resign_cost"])

    # ------------------------------------------------------------------ off

    def test_with_no_changes_the_mod_changes_nothing_but_capital(self):
        plain = self.sim(plain=True).run(24)
        ours = self.sim().run(24)
        for t, (a, b) in enumerate(zip(plain, ours)):
            for key, value in a.items():
                if key == "hash" or key.startswith(("capital_earned", "political_capital")):
                    continue
                self.assertEqual(b[key], value, f"month {t}: {key}")
            self.assertAlmostEqual(b["capital_earned"], a["capital_earned"] + b["party_funds"] - b["party_capital_slowed"], places=9)

    def test_capital_slows_near_the_top(self):
        # Stage S40: a government that passes nothing filled its capital to the most in under a
        # year and it sat there. What it earns now slows above 50, to none at the most.
        plain = self.sim(plain=True).run(24)
        ours = self.sim().run(24)
        most = 100.0
        self.assertEqual(plain[-1]["political_capital"], most)
        held = 40.0
        for r in ours:
            if held <= SIZE["capital_slow_from"]:
                self.assertEqual(r["party_capital_slowed"], 0.0)
            else:
                self.assertGreater(r["party_capital_slowed"], 0.0)
            held = r["political_capital"]
        # It never reaches the most in two years, and a year in it stands well below where it was full.
        self.assertLess(max(r["political_capital"] for r in ours), most - 4.0)
        self.assertLess(ours[11]["political_capital"], plain[11]["political_capital"] - 10.0)
        self.assertGreater(ours[-1]["political_capital"], 75.0)  # still worth saving towards a large bill


if __name__ == "__main__":
    unittest.main()
