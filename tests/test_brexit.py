"""Brexit as a deck of dated questions (models/uk2017/brexit, written by tools/uk/brexit.py).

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

Whenever the deal is put to the Commons the majority the sheet states is the whips'
count, bloc by bloc (each wing's or party's ayes less its noes), and the vote gives it; the count
is shown only once the talks have begun. The Brexit aim costs the political capital the bill's
sheet states, moves the text toward it, and turns Leave and Remain voters apart. Leave and Remain
voters match the 2016 result: each region's Leave share within 0.1 points, the country's within
0.5 points, turnout within 1 point. A second referendum's result is a share that agrees with
whether Brexit was stopped.

The calendar and the model's state put at most 26 questions in a term (scandals and
the questions a lost vote brings come on top; those come within the 26 too); the supply terms come to each
side in July 2017 and
the questions that come from the model's state each come in some terms; an answer moves the
partners' support by what its sheet states.

The deal has four parts. The EU's staircase holds: no single market without free
movement, the EU court and the payments; no deal without the money or an answer on the Irish border;
a free trade deal with none of the first three. A text the EU refuses moves to its terms, and is
then accepted. The two gauges sit by the figures published in 2018. Each wing judges the parts by its
own lines, the votes lost by part are the noes of those who judge it, and the deal carried with the
opposition's votes puts trade no further than a customs union.
"""

from __future__ import annotations

import csv
import random
import statistics
import tomllib
import unittest

from tests.support import MODS_2017 as MODS, SIDES_2017, UK2017, load_scenario, opened, played
from tests.test_uk2017_choices import play_of
from engine import Model, Simulation, run_side_by_side
from brexit import DUP, ECONOMY, EU_SIGNS, LINES, MAR_2019, MONEY_BILL, PARAMS, PARTS, PART_STATE, QUESTIONS, WHIPS
import voters

SIDES = ("conservative", "labour")
BLOC = {"conservative": 1, "labour": 0}  # player_bloc, for the questions of one side
SEEDS = range(1000, 1016)
MONTHS = 60
# More games for the early elections after a lost vote. To three years, by when the
# deal has been voted on and any early election held.
WIDER, WIDER_MONTHS = range(1016, 1040), 36
FORCED = range(1, 9)  # The games each answer is put in, and those of the aim's bill and the soft deal
KEPT = ["step", "player_governs", "election_now", "events_brexit_stage", "events_exit_month", "events_month",
        "events_months_left", "events_lost_now", "events_passed_now", "events_referendum_now", "events_remain_won",
        "events_vote_majority", "events_majority_now", "events_whip_counted", "events_remain_share",
        "events_deal_vote_majority_1", "events_talks_stage", "events_months_to_vote", "months_to_election"]


def play(model: Model, scenario, seed: int, months: int = MONTHS) -> dict:
    """A term with every question answered at random as it comes: {asked: {month: [names]}, rows}."""
    rng = random.Random(seed)
    sim = opened(scenario, model, seed)
    asked: dict[int, list[str]] = {}
    rows, whips = [], []
    for row, put in played(sim, months, lambda row, name, answers: rng.randint(1, answers)):
        rows.append({k: row.get(k) for k in KEPT})
        if row.get("events_deal_vote_open"):  # The whips' count the sheet is put with
            whips.append({"step": row["step"], "stated": row["events_deal_vote_majority_1"],
                          "now": row["events_majority_now"], "total": sim.rt.S["events_total_seats"],
                          "seats": list(sim.rt.S["events_whip_seats"]), "ayes": list(sim.rt.S["events_whip_ayes"]),
                          "noes": list(sim.rt.S["events_whip_noes"]),
                          "part": list(sim.rt.S["events_whip_part"]), "against": list(sim.rt.S["events_deal_against"]),
                          "text": list(sim.rt.S["events_deal_text"]), "asked": list(sim.rt.S["events_deal_asked"]),
                          "accept": row["events_deal_accept"], "guarantee": sim.rt.S["events_guarantee"]})
        if put:
            asked[row["step"] + 1] = put
    return {"asked": asked, "rows": rows, "whips": whips}


def ending(rows: list[dict]) -> str:
    last = rows[-1]
    return {1: "deal", 2: "no deal", 4: "stayed"}.get(last["events_brexit_stage"], "extension")


class Brexit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scenarios, cls.models, cls.games, cls.wider = {}, {}, {}, []
        for side in SIDES:
            path = SIDES_2017[side]
            cls.scenarios[side] = load_scenario(path)
            cls.models[side] = Model(path, mods=MODS[side])
            items = [(seed, MONTHS) for seed in SEEDS] + [(seed, WIDER_MONTHS) for seed in WIDER]
            games = run_side_by_side(path, items, lambda model, item, s=cls.scenarios[side]: play(model, s, *item), mods=MODS[side])
            cls.games[side] = games[:len(SEEDS)]
            cls.wider += [(side, game) for game in games[len(SEEDS):]]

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
                    # A question for the other side is never put; one that requires an
                    # earlier answer is put at most once, in its months.
                    if "side" in q and q["side"] != BLOC[side]:
                        self.assertEqual(months, [])
                    elif q.get("requires"):
                        self.assertLessEqual(len(months), 1, months)
                        self.assertTrue(all(m in range(q["month"], q["month"] + 3) for m in months), months)
                    elif q.get("brexit"):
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

    def test_at_most_26_questions_a_term(self):
        """The calendar and the model's state put at most 26 questions in a term. Scandals
        come by chance and a lost vote on the deal brings its own (the vote again, the crossroads); with
        them a term averages under 24. And with them it has at most 26 too (the scandals
        and the questions of the model and of the state of the country give way)."""
        again = {"events_deal_vote", "events_crossroads", "events_deadline"}
        for side in SIDES:
            totals = []
            for game in self.games[side]:
                names = [n for m in sorted(game["asked"]) for n in game["asked"][m]]
                totals.append(len(names))
                put = [n for i, n in enumerate(names) if not n.startswith("scandal_") and not (n in again and n in names[:i])]
                self.assertLessEqual(len(put), 26, (side, names))
            self.assertLess(statistics.mean(totals), 24, (side, totals))
            self.assertLessEqual(max(totals), 26, (side, totals))

    def test_the_questions_of_the_years_each_come(self):
        """The supply terms come to each side in July 2017 and only to that side; the
        building safety bill, the NHS winter crisis and the rail strikes each come in some terms."""
        for side in SIDES:
            mine, other = ("events_supply_dup", "events_supply_partners")[::1 if side == "conservative" else -1]
            seen = {}
            for game in self.games[side]:
                for month, names in game["asked"].items():
                    for n in names:
                        seen.setdefault(n, []).append(month)
                self.assertIn(mine, game["asked"].get(2, []), side)
            self.assertNotIn(other, seen, side)
            for name in ("events_building_safety", "events_winter", "events_rail_strikes"):
                self.assertTrue(seen.get(name), (side, name))
            # The winter crisis comes only from December to February (months from May 2017: 7 is December).
            self.assertTrue(all(m % 12 in (7, 8, 9) for m in seen["events_winter"]), seen["events_winter"])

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
        # Over 80 games: the share is about 0.54, and with only 17 lost votes it cannot be told from a half.
        for side, game in [*self.all_games(), *self.wider]:
            rows = game["rows"]
            first = next((r["step"] for r in rows if r["events_lost_now"]), None)
            held = [r["step"] for r in rows if r["election_now"] and r["step"] > 1]
            elections.update(held)
            if first is not None:
                lost += 1
                # An election in the month of the lost vote (the government fell on the turn
                # that put it) follows it too.
                followed += any(m >= first for m in held)
        self.assertGreater(lost, 8)
        self.assertGreater(followed / lost, 0.5, (followed, lost))
        # With the partners' support counted, fewer deals fall twice, so the elections after a
        # lost vote come in fewer months (three in these games; it was more than three).
        # With the issues in the vote, the one game that held a second election three
        # months after the first (seed 1013, months 22 and 25) now has a clear result at 22. The
        # elections fall in months 22 and 23.
        self.assertGreater(len(elections), 1, elections)  # the 2019 election is not fixed to a month

    def test_the_countdown_to_the_election_counts_one_called_early(self):
        # The row the board and Parliament read (`months_to_election` in [play.politics]): 1 in the month before any
        # election, 0 in its month, and the model's own count else.
        early = 0
        for side, game in [*self.all_games(), *self.wider]:
            self.assertEqual(play_of(side)["politics"]["months_to_election"], "events_months_to_vote")
            for row, after in zip(game["rows"][2:], game["rows"][3:]):
                early += after["election_now"] and row["months_to_election"] > 1
                want = 1 if after["election_now"] else 0 if row["election_now"] else row["months_to_election"]
                self.assertEqual(row["events_months_to_vote"], want, (side, row["step"]))
        self.assertGreater(early, 5)

    def test_the_exit_clock_counts_down(self):
        for side, game in self.all_games():
            for row in game["rows"]:
                if row["events_brexit_stage"] == 0:
                    self.assertEqual(row["events_months_left"], max(row["events_exit_month"] - row["events_month"], 0))
                else:
                    self.assertEqual(row["events_months_left"], 0)
                    self.assertEqual(row["events_majority_now"], 0.0)

    # ------------------------------------------------------------------ the answers

    def forced(self, model: Model, side: str, seed: int, wanted: list[tuple[str, int, int]]) -> list[tuple]:
        """For each (question, answer, months) of `wanted`: a game to `months` (first answers), then the
        question put and answered: the rows of the month it was put, of the answer, and of the month
        after. A state's column holds its value after the month's step. A question that comes by itself
        before then is answered then. The game is played once, and each answer is given in a copy of it."""
        sim = opened(self.scenarios[side], model, seed)
        names = [d["name"] for d in model.dilemmas]
        numbers = {f"events_{q['name']}": n for n, q in enumerate(QUESTIONS, 1)}
        got: dict[int, tuple] = {}

        def answered(copy: Simulation, asked: dict, item: int):
            name, answer, _ = wanted[item]
            for other in names:
                if asked.get(other + "_open"):
                    copy.commands.setdefault(copy.steps_done, {})[other] = answer if other == name else 1
            got[item] = asked, copy.step(), copy.step()

        def waiting(months: int) -> list[int]:
            return [i for i, item in enumerate(wanted) if i not in got and item[2] >= months]

        for row, put in played(sim, max(months for _, _, months in wanted)):
            for item in waiting(sim.steps_done):
                if wanted[item][0] in put:
                    answered(sim.fork(), row, item)
            for item in waiting(sim.steps_done):
                if wanted[item][2] == sim.steps_done:
                    copy = sim.fork()
                    copy.commands[copy.steps_done] = dict.fromkeys(put, 1)
                    copy.set_param("events_force", numbers[wanted[item][0]])
                    asked = copy.step()
                    self.assertTrue(asked[f"{wanted[item][0]}_open"], (side, wanted[item][0], seed))
                    copy.set_param("events_force", 0)
                    answered(copy, asked, item)
        return [got[item] for item in range(len(wanted))]

    def test_every_answer_does_what_its_sheet_states(self):
        """Each answer on a seed of its own among FORCED, so that no one game decides it."""
        for side in SIDES:
            by_seed: dict[int, list] = {seed: [] for seed in FORCED}
            for n, q in enumerate(QUESTIONS):
                for k in range(1, len(q["options"]) + 1):
                    by_seed[FORCED[(n + k) % len(FORCED)]].append((q, k))

            def put(model, seed):
                return self.forced(model, side, seed, [(f"events_{q['name']}", k, q["month"] - 1 if "month" in q else 15)
                                                       for q, k in by_seed[seed]])

            games = run_side_by_side(SIDES_2017[side], FORCED, put, mods=MODS[side])
            for (q, k), (asked, done, after) in zip((item for seed in FORCED for item in by_seed[seed]),
                                                    (game for played_once in games for game in played_once)):
                name, option = f"events_{q['name']}", q["options"][k - 1]
                with self.subTest(side=side, question=name, answer=option["name"]):
                    self.assertEqual(done[f"{name}_choice"], k)
                    for kind in ("party", "capital", "majority", "chance", "partner"):  # The partners' support
                        if f"{name}_{kind}_{k}" in asked:
                            self.assertAlmostEqual(done[f"{name}_{kind}_done"], asked[f"{name}_{kind}_{k}"], msg=kind)
                    if f"{name}_partner_{k}" in asked:  # The support moves by what the sheet states
                        moved = min(max(asked["events_partner_trust"] + asked[f"{name}_partner_{k}"], 0.0), 100.0)
                        self.assertAlmostEqual(done["events_partner_trust"], moved, msg="partner trust")
                    if q["name"] == "deal_vote" and option["name"] != "delay":  # the Commons votes as the sheet counted
                        self.assertEqual(done["events_vote_majority"], asked[f"{name}_majority_{k}"])
                        self.assertEqual(done["events_passed_now"], asked[f"{name}_majority_{k}"] > 0)
                    if f"{name}_exit_{k}" in asked and not done["events_fell"]:
                        self.assertEqual(done["events_exit_month"] - asked["events_exit_month"], asked[f"{name}_exit_{k}"])
                    if f"{name}_remain_{k}" in asked and asked[f"{name}_remain_{k}"] > 0 and not done["events_fell"]:
                        self.assertAlmostEqual(done["events_referendum_odds"], asked[f"{name}_remain_{k}"])

    def test_brexit_is_stopped_only_at_long_odds(self):
        odds = {p[0]: p[2] for p in PARAMS}
        # The odds go by the player's wing.
        for wing in ("con_one_nation", "con_mainstream", "con_brexiteers"):
            self.assertLessEqual(odds[f"remain_odds_{wing}"], 0.06)  # near impossible for a Conservative government
        for wing in ("lab_left", "lab_moderates", "lab_heartland"):
            self.assertLessEqual(odds[f"remain_odds_{wing}"], 0.3)  # possible, at long odds, for Labour

    # ------------------------------------------------------------------

    def test_the_vote_is_the_whips_count_bloc_by_bloc(self):
        counted = 0
        for side, game in self.all_games():
            for w in game["whips"]:
                with self.subTest(side=side, step=w["step"]):
                    self.assertEqual(len(w["seats"]), len(WHIPS))
                    self.assertEqual(sum(w["seats"]), w["total"])
                    for seats, ayes, noes in zip(w["seats"], w["ayes"], w["noes"]):
                        self.assertEqual(ayes, round(ayes))
                        self.assertTrue(0 <= ayes <= seats, (ayes, seats))
                        self.assertEqual(ayes + noes, seats)
                    self.assertEqual(w["stated"], 2 * sum(w["ayes"]) - w["total"])
                    self.assertEqual(w["now"], w["stated"])  # the clock's card says the same
                    counted += 1
            rows = game["rows"]
            for i, row in enumerate(rows[1:], 1):
                if row["events_lost_now"] or row["events_passed_now"]:  # the vote gives a count the sheet made
                    self.assertTrue(any(w["step"] == i - 1 for w in game["whips"]), (side, i))
        self.assertGreater(counted, 20)

    def test_the_whips_count_the_house_just_elected(self):
        # The question of June 2017 comes in the month of the election. Its majorities are those of the
        # House elected that month, as they read the month after.
        for side in SIDES:
            sim = opened(self.scenarios[side], self.models[side], 1)
            rows, houses = [], []
            for _ in range(3):
                rows.append(sim.step())
                houses.append((list(sim.rt.S["events_whip_seats"]), list(sim.rt.S["events_whip_role"])))
            stated = [name for name in rows[1] if name.startswith("events_talks_open_majority_")]
            with self.subTest(side=side):
                self.assertTrue(rows[1]["election_now"])
                self.assertTrue(rows[1]["events_talks_open_open"])
                self.assertEqual(houses[1], houses[2])
                self.assertNotEqual(houses[0], houses[1])
                self.assertEqual({k: rows[1][k] for k in stated}, {k: rows[2][k] for k in stated})

    def test_the_count_is_shown_only_once_the_talks_have_begun(self):
        for side, game in self.all_games():
            for row in game["rows"]:
                if not row["events_whip_counted"]:
                    self.assertEqual(row["events_majority_now"], 0.0)
                else:
                    self.assertGreaterEqual(row["events_talks_stage"], 1)
                    self.assertLessEqual(abs(row["events_majority_now"]), 650, (side, row))

    def test_the_aim_costs_what_its_bill_states_and_moves_the_text(self):
        with open(UK2017 / "capital.toml", "rb") as handle:
            params = tomllib.load(handle)["param"]
        with open(UK2017 / "policies.toml", "rb") as handle:
            lever = tomllib.load(handle)["lever"]["brexit_line"]
        capital = {"bill": params["capital_bill"]["value"], "swing": params["capital_swing"]["value"]}
        span = lever["range"][1] - lever["range"][0]
        aims = (0, 1, 3, 4)

        def game(model, item):
            seed, aim = item
            sim = opened(self.scenarios["conservative"], model, seed)
            if aim != 3:
                sim.commands[4] = {"brexit_line": aim}
            return [row for row, _ in played(sim, 16)], sim.votes[0] if aim != 3 else None

        # Over four games, where it was one.
        items = [(seed, aim) for seed in FORCED[:4] for aim in aims]
        games = run_side_by_side(UK2017 / "scenarios" / "2017_conservative.toml", items, game, mods=MODS["conservative"])
        place, gap = {}, {}
        for (seed, aim), (rows, vote) in zip(items, games):
            if aim != 3:
                self.assertEqual(vote["lever"], "brexit_line")
                # Times the Brexit Secretary's factor (an able one makes the bill cheaper).
                factor = rows[3]["cabinet_factor_brexit_secretary"]
                self.assertNotEqual(factor, 1.0)
                self.assertAlmostEqual(vote["cost"], factor * (capital["bill"] + capital["swing"] * lever["capital_weight"] * abs(aim - 3) / span))
                self.assertAlmostEqual(rows[4]["capital_spent"], vote["cost"])
            place.setdefault(seed, []).append(rows[-1]["events_deal_place"])
            gap.setdefault(seed, []).append(rows[-1]["approval_leave"] - rows[-1]["approval_remain"])
        for seed in place:
            with self.subTest(seed=seed):
                self.assertEqual(place[seed], sorted(place[seed]))  # the text drifts toward the aim
                self.assertGreater(place[seed][-1] - place[seed][0], 0.5)
                self.assertEqual(gap[seed], sorted(gap[seed]))  # Leave voters like a harder aim, Remain voters a softer one
                self.assertGreater(gap[seed][-1] - gap[seed][0], 0.005)  # about a point of approval between the two ends

    # ------------------------------------------------------------------ the four parts

    def eu(self, trade, money, borders, laws, guarantee=True) -> tuple[float, list[float]]:
        """How far the EU accepts a text, and the text it would sign, by the model's own formulas."""
        with open(UK2017 / "brexit" / "brexit.toml", "rb") as handle:
            var = tomllib.load(handle)["var"]
        places = dict(zip(PARTS, (trade, money, borders, laws)))

        def whole(name: str, part: str | None = None) -> str:
            text = var[name]["expr"].replace("events_guarantee", str(guarantee).lower())
            text = text.replace("events_deal_asked[events_part: trade]", str(float(trade)))
            for inner in ("events_deal_text_most", "events_deal_text_gap", "events_deal_text_cost", "events_deal_asked"):
                if inner in text:
                    text = text.replace(inner, f"({whole(inner)})")
            for p, state in PART_STATE.items():
                text = text.replace(state, str(float(places[p])))
            return text if part is None else text.replace("coord(events_part)", str(PARTS.index(part)))

        sim = self.eu_sim = getattr(self, "eu_sim", None) or self.fresh()
        cost = whole("events_deal_text_cost")
        accept = sim.evaluate(whole("events_deal_accept"))
        total = sim.evaluate(cost)
        signed = [sim.evaluate(f"{places[p]} - ({whole('events_deal_text_gap', p)}) * max(1.0 - {EU_SIGNS} / max({total}, 1.0), 0.0)") for p in PARTS]
        return accept, signed

    def fresh(self):
        sim = opened(self.scenarios["conservative"], self.models["conservative"], 3)
        sim.step()
        return sim

    def test_the_eu_staircase(self):
        # What the EU had on offer in Barnier's slide of December 2017, each with its own terms kept.
        for name, text in {"single market": (0, 0, 0, 0), "customs union": (1, 1, 3, 1.5), "association": (2, 2, 4, 2),
                           "free trade": (3, 2, 4, 3)}.items():
            self.assertAlmostEqual(self.eu(*text)[0], 100.0, msg=name)
        refused = {
            "single market with no free movement": (0, 0, 3, 0),
            "single market with no court": (0, 0, 0, 3),
            "single market with no payments": (0, 2, 0, 0),
            "free trade with no money": (3, 4, 4, 3),
            "a customs union with no money": (1, 4, 3, 1.5),
        }
        for name, text in refused.items():
            accept, signed = self.eu(*text)
            self.assertLess(accept, EU_SIGNS, name)
            again, _ = self.eu(*signed)  # moved to the EU's terms, it signs
            self.assertGreaterEqual(again, EU_SIGNS - 1e-6, name)
            self.assertTrue(all(b <= a + 1e-9 for a, b in zip(text, signed)), (name, signed))  # nothing moves apart
        # The Irish border: free trade needs the guarantee; without it the whole country stays close.
        self.assertGreaterEqual(self.eu(3, 2, 4, 3, guarantee=True)[0], EU_SIGNS)
        self.assertLess(self.eu(3, 2, 4, 3, guarantee=False)[0], EU_SIGNS)
        self.assertAlmostEqual(self.eu(2, 2, 4, 2, guarantee=False)[0], 100.0)

    def test_the_gauges_sit_by_the_published_figures(self):
        """HM Government, "EU Exit: Long-term economic analysis" (November 2018), GDP after 15 years with
        no change to migration: EEA -1.4%, free trade deal -4.9%, no deal -7.7%. NIESR (November 2018):
        a customs union -2.8%. HM Government's explainer of the Withdrawal Agreement: £35bn to £39bn."""
        deal = ECONOMY["gdp"]["deal"]
        for ours, published in ((deal[0], -0.014), (deal[1], -0.028), (deal[3], -0.049), (ECONOMY["gdp"]["no_deal"], -0.077)):
            self.assertAlmostEqual(ours, published, delta=0.005)
        self.assertEqual(MONEY_BILL[1:3], [39.0, 35.0])
        with open(UK2017 / "scenarios" / "2017_conservative.toml", "rb") as handle:
            spec = tomllib.load(handle)["play"]["events"]["deal"]
        self.assertEqual((spec["signs"], spec["no_deal"], spec["ticks"]), (EU_SIGNS, ECONOMY["gdp"]["no_deal"], [["Trade deal", deal[3]]]))
        self.assertEqual(len(spec["levels"]), len(PARTS))

    def test_each_wing_judges_the_parts_by_its_own_lines(self):
        care = {key: dict(zip(PARTS, weights)) for key, (_, weights) in LINES.items()}
        for key, weights in care.items():
            self.assertAlmostEqual(sum(weights.values()), 1.0, msg=key)
        brexiteers = care["con_brexiteers"]
        self.assertGreater(brexiteers["laws"] + brexiteers["borders"], brexiteers["trade"])
        for key in ("con_one_nation", "lab_moderates"):
            self.assertGreater(care[key]["trade"], 0.5, key)
        joined, blamed = 0, set()
        for side, game in self.all_games():
            for w in game["whips"]:
                with self.subTest(side=side, step=w["step"]):
                    self.assertGreaterEqual(w["accept"] if w["text"] == w["asked"] else 100.0, EU_SIGNS - 1e-6)
                    for k in range(len(PARTS)):  # the votes a part loses are those of the wings that hold it against the deal
                        self.assertEqual(w["against"][k], sum(n for n, p in zip(w["noes"], w["part"]) if p == k + 1))
                    if w["guarantee"] and w["noes"][DUP] > 0 and side == "conservative":
                        self.assertEqual(w["part"][DUP], PARTS.index("borders") + 1)
                        joined += 1
                    blamed.update(p for p in w["part"] if p)
        self.assertGreater(joined, 0)
        self.assertGreater(len(blamed), 1, blamed)

    def test_a_deal_with_the_opposition_is_a_customs_union(self):
        for side in SIDES:
            for seed in FORCED[:3]:
                with self.subTest(side=side, seed=seed):
                    [(asked, done, _)] = self.forced(self.models[side], side, seed, [("events_deal_vote", 5, 15)])
                    self.assertAlmostEqual(done["events_deal_place"], 1.0)
                    self.assertLess(asked["events_deal_vote_party_5"], asked["events_deal_vote_party_1"])
                    # Closer than the Conservatives' text, so better for GDP; further than Labour's.
                    better = asked["events_deal_vote_gdp_5"] > asked["events_deal_vote_gdp_1"]
                    self.assertEqual(better, side == "conservative")

    def test_leave_and_remain_voters_match_the_2016_result(self):
        voters.use_year("2017")
        people = voters.base_voters(UK2017 / "households" / "households.csv")
        types = voters.voter_types()
        with open(UK2017 / "politics" / "estimated_groups.csv", encoding="utf-8") as handle:
            table = list(csv.DictReader(handle))
        leave = [float(r["leave"]) for r in table]
        remain = [float(r["remain"]) for r in table]
        votes = {"leave": [0.0] * 12, "remain": [0.0] * 12, "adults": [0.0] * 12}
        for (region, _, _, _), n, a, b in zip(types, people, leave, remain):
            votes["leave"][region] += n * a
            votes["remain"][region] += n * b
            votes["adults"][region] += n
        ref = voters.REFERENDUM
        for r in range(12):
            with self.subTest(region=voters.REGIONS[r]):
                real = ref["leave"][r] / (ref["leave"][r] + ref["remain"][r])
                self.assertAlmostEqual(votes["leave"][r] / (votes["leave"][r] + votes["remain"][r]), real, delta=0.001)
        national = sum(votes["leave"]) / (sum(votes["leave"]) + sum(votes["remain"]))
        self.assertAlmostEqual(national, sum(ref["leave"]) / (sum(ref["leave"]) + sum(ref["remain"])), delta=0.005)
        self.assertAlmostEqual((sum(votes["leave"]) + sum(votes["remain"])) / sum(votes["adults"]), 0.722, delta=0.01)
        by_age = []
        for band in range(5):  # the old voted Leave more than the young
            here = [(n, a, b) for (_, ag, _, _), n, a, b in zip(types, people, leave, remain) if ag == band]
            by_age.append(sum(n * a for n, a, _ in here) / sum(n * (a + b) for n, a, b in here))
        self.assertEqual(by_age, sorted(by_age))
        self.assertGreater(by_age[-1] - by_age[0], 0.25)

    def test_a_second_referendum_gives_a_result_that_agrees(self):
        for side, game in self.all_games():
            for row in game["rows"]:
                if row["events_referendum_now"]:
                    self.assertTrue(0.0 < row["events_remain_share"] < 1.0)
                    self.assertEqual(row["events_remain_won"], row["events_remain_share"] > 0.5)
                else:
                    self.assertEqual(row["events_remain_share"], 0.0)


if __name__ == "__main__":
    unittest.main()
