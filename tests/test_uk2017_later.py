"""The questions of a second term in the 2017 game (tools/uk/later.py).

Games of ten years on both sides, with each ending of Brexit forced and every question answered at random. The
player's party is held in office (`side_swing`), so each game has a whole second term, June 2022 to May 2027.

The first term asks 11 to 18 questions beside those on Brexit; the second should ask about as many. Then, from the
first month of the second term, each answer's cost is held to the pounds its source gives.
"""

from __future__ import annotations

import collections
import functools
import random
import statistics
import unittest
from concurrent.futures import ThreadPoolExecutor

from tests.support import CONSERVATIVE, ENDINGS_2017, MODS_2017, SIDES_2017, load, load_scenario, opened, played
from tests.test_uk2017_long_run import ENDINGS
from brexit import QUESTIONS
from cabinet import POSTS_2017
from later import FROM, PAY_AWARDS
from engine import run_side_by_side

SEEDS = (1, 2, 3, 4, 5)
SECOND_TERM = 61  # June 2022, the month after the election
END = 121
SWING = {"conservative": -0.4, "labour": 0.4}  # keeps the player's party in office
LATER = ("pay_claim", "nhs_winter", "steelworks", "water_company", "defence_summit", "prisons_full", "universities",
         "small_boats", "asylum_hotels", "fuel_protest")
ON_BREXIT = {f"events_{q['name']}" for q in QUESTIONS if q.get("brexit")}
NUMBER = {q["name"]: n for n, q in enumerate(QUESTIONS, 1)}
FEWEST, MOST = 11, 22  # questions a second term, not on Brexit
SHARE = 0.34  # the most one question may be of them

BILLION = 1e11  # pence
# Each cost its source gives (later.py): the question, the answer, the line, the months it is added up over, and the pounds, £bn.
COSTS = [
    ("pay_claim", 1, "public_pay", 12, 9.0), ("pay_claim", 2, "public_pay", 12, 4.5),
    ("nhs_winter", 1, "procurement", 5, 0.7), ("nhs_winter", 2, "procurement", 12, 2.7),
    ("steelworks", 1, "subsidies", 36, 0.5), ("steelworks", 2, "subsidies", 15, 0.6),
    ("steelworks", 3, "exports", 12, -1.4),
    ("water_company", 1, "procurement", 12, 1.1), ("water_company", 1, "procurement", 48, 0.0),
    ("defence_summit", 1, "procurement", 12, 4.1), ("defence_summit", 2, "procurement", 12, 2.1),
    ("prisons_full", 2, "public_investment", 24, 0.5), ("prisons_full", 3, "procurement", 12, 0.1),
    ("universities", 2, "procurement", 12, 0.3), ("universities", 3, "exports", 12, -0.5),
    ("small_boats", 1, "procurement", 12, 0.2), ("small_boats", 2, "procurement", 24, 0.3),
    ("small_boats", 3, "procurement", 48, 0.7),
    ("fuel_protest", 1, "fuel_duty_change", 12, -2.4), ("fuel_protest", 2, "subsidies", 12, 0.2),
]


def start(model, side, ending, seed):
    """A game of `side` with Brexit's ending forced and the player's party held in office."""
    return opened(load_scenario(SIDES_2017[side]), model, seed, ENDINGS_2017[ending] | {"side_swing": SWING[side]})


@functools.lru_cache(maxsize=None)
def at_sixty(side: str, seeds: tuple) -> list:
    """A game for each seed with a deal, sixty months in, every question given its first answer. Each stands in a process
    of its own; a test plays on in a copy (`fork`)."""
    def play(model, seed):
        sim = start(model, side, "middle", seed)
        for _ in played(sim, 60):
            pass
        return sim
    return run_side_by_side(SIDES_2017[side], seeds, play, workers=len(seeds), mods=MODS_2017[side])


def on_from(sims: list, work) -> list:
    """`work` of a copy of each game, side by side."""
    with ThreadPoolExecutor(len(sims)) as pool:
        return list(pool.map(lambda sim: work(sim.fork()), sims))


def game(model, item):
    draw = random.Random(item[-1])
    sim = start(model, *item)
    return [{"put": put, "governs": bool(row["player_governs"]), "prisoners": row["prison_population"] - row["prison_places_open"],
             "waiting": row["waiting_list"]}
            for row, put in played(sim, END, lambda row, name, n: draw.randint(1, n))]


class SecondTerm(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.games = {}
        for side, mods in MODS_2017.items():
            items = [(side, ending, seed) for ending in ENDINGS for seed in SEEDS]
            cls.games |= zip(items, run_side_by_side(SIDES_2017[side], items, game, mods=mods))

    def second(self, rows) -> list[str]:
        return [name for row in rows[SECOND_TERM:] for name in row["put"] if name not in ON_BREXIT]

    def test_a_second_term_asks_about_as_much_as_a_first(self):
        for side in MODS_2017:
            first, second = [], []
            for key, rows in self.games.items():
                if key[0] != side:
                    continue
                with self.subTest(game=key):
                    self.assertTrue(all(row["governs"] for row in rows[SECOND_TERM:]))
                    self.assertTrue(FEWEST <= len(self.second(rows)) <= MOST, len(self.second(rows)))
                first.append(sum(name not in ON_BREXIT for row in rows[1:SECOND_TERM] for name in row["put"]))
                second.append(len(self.second(rows)))
            with self.subTest(side=side):
                self.assertTrue(0.75 <= statistics.mean(second) / statistics.mean(first) <= 1.3, (first, second))

    def test_no_question_crowds_out_the_rest(self):
        for key, rows in self.games.items():
            asked = collections.Counter(self.second(rows))
            with self.subTest(game=key):
                name, times = asked.most_common(1)[0]
                self.assertLessEqual(times / asked.total(), SHARE, name)
                self.assertLessEqual(asked["events_conference"], 3)
                self.assertGreaterEqual(len(asked), 6)  # different ones

    def test_a_question_waits_before_it_comes_again(self):
        again = {f"events_{q['name']}": q["again"] or END for q in QUESTIONS if q["name"] in LATER} | {"events_conference": 23}
        for key, rows in self.games.items():
            last: dict[str, int] = {}
            for month, row in enumerate(rows):
                for name in row["put"]:
                    if name in last and name in again and month > SECOND_TERM:
                        with self.subTest(game=key, question=name, month=month):
                            self.assertGreaterEqual(month - last[name], again[name])
                    last[name] = month

    def test_none_comes_before_the_second_term(self):
        seen = set()
        for key, rows in self.games.items():
            for month, row in enumerate(rows):
                for name in row["put"]:
                    if name.removeprefix("events_") in LATER:
                        seen.add(name.removeprefix("events_"))
                        with self.subTest(game=key, question=name):
                            self.assertGreaterEqual(month + 1, FROM)  # put as the month before ends
        # Each comes in some game but the protest, which needs fuel duty raised.
        self.assertEqual(seen, set(LATER) - {"fuel_protest"})

    def test_the_quiet_runs_are_short(self):
        """No year and a half of a second term goes by without a question."""
        for key, rows in self.games.items():
            quiet = longest = 0
            for row in rows[SECOND_TERM:]:
                quiet = 0 if row["put"] else quiet + 1
                longest = max(longest, quiet)
            with self.subTest(game=key):
                self.assertLess(longest, 18)


class Conditions(unittest.TestCase):
    """Three questions follow what the player has done."""

    def asked(self, side: str, *settings: dict) -> list[collections.Counter]:
        """How often each question came in the games of SEEDS, for each of the settings made in the 41st month."""
        def play(model, seed):
            sim, before = start(model, side, "middle", seed), collections.Counter()
            for _, put in played(sim, 40):
                before.update(put)
            out = []
            for levers in settings:
                copy, count = sim.fork(), before.copy()
                copy.commands[40] = levers | copy.commands.get(40, {})
                for _, put in played(copy, END - 40):
                    count.update(put)
                out.append(count)
            return out

        games = run_side_by_side(SIDES_2017[side], SEEDS, play, mods=MODS_2017[side])
        return [sum(counts, collections.Counter()) for counts in zip(*games)]

    def test_the_fuel_protest_follows_a_rise_in_fuel_duty(self):
        (asked,) = self.asked("conservative", {"fuel_duty": 70.0})
        self.assertGreater(asked["events_fuel_protest"], 0)

    def test_universities_ask_only_while_fees_stand_still(self):
        caps = (0, 11000)
        for cap, asked in zip(caps, self.asked("labour", *({"tuition_fee_cap": cap} for cap in caps))):
            with self.subTest(cap=cap):
                self.assertEqual(asked["events_universities"], 0)


def put(sim, name: str, answer: int) -> tuple[dict, bool]:
    """The month in which question `name` is forced, and whether it was put; `answer` is given for the next month."""
    sim.set_param("events_force", NUMBER[name])
    row = sim.step()
    sim.set_param("events_force", 0)
    sim.commands[sim.steps_done] = {d["name"]: (answer if d["name"] == f"events_{name}" else 1)
                                    for d in sim.model.dilemmas if row.get(d["name"] + "_open")}
    return row, bool(row[f"events_{name}_open"])


class PutAgain(unittest.TestCase):
    """What an answer did is not undone by the answer to the same question years later."""

    def test_a_pay_award_outlasts_the_next_claim(self):
        """It ended when the next claim was answered: to refuse cut public pay by 4%, and to pay again cost nothing."""
        def play(sim):
            plain = sim.fork().run(39)[-1]["public_pay"]
            _, first_put = put(sim, "pay_claim", 1)
            sim.run(36)
            out = []
            for second in (1, 2, 3):
                again = sim.fork()
                _, second_put = put(again, "pay_claim", second)
                out.append((second, first_put and second_put, again.step()["public_pay"] / plain))
            return out

        for seed, rises in zip((3, 4), on_from(at_sixty("conservative", (3, 4)), play)):
            for second, asked, rise in rises:
                with self.subTest(seed=seed, second=second):
                    self.assertTrue(asked)
                    self.assertAlmostEqual(rise, 1.04 * (1.04, 1.02, 1.0)[second - 1], delta=0.005)

    def test_an_answer_runs_to_its_end(self):
        """None is put again while the last answer still runs: the new one ended the old one's spending early."""
        lasts = {("nhs_winter", 2): 36, ("nhs_winter", 3): 24, ("defence_summit", 1): 48, ("defence_summit", 3): 36,
                 ("small_boats", 1): 36, ("small_boats", 3): 48}

        def play(sim, item):
            put(sim, *item)
            sim.run(lasts[item] - 2)
            sim.set_param("events_force", NUMBER[item[0]])
            return [bool(row[f"events_{item[0]}_open"]) for row in sim.run(3)]

        standing = at_sixty("conservative", (3, 4))[0]
        for item in lasts:
            asked = play(standing.fork(), item)
            with self.subTest(question=item):
                self.assertFalse(asked[0])
                self.assertTrue(any(asked[1:]))

    def test_the_rounds_of_brexit_wait_for_no_answer(self):
        """A vote lost may be put again the next month, however long the last answer's effects run."""
        standing = start(load(CONSERVATIVE, MODS_2017["conservative"]), "conservative", "middle", 3)
        for _ in played(standing, 12):
            pass
        for item in [("deal_vote", 2), ("crossroads", 2), ("deadline", 2)]:
            sim = standing.fork()
            put(sim, *item)
            sim.set_param("events_force", NUMBER[item[0]])
            with self.subTest(question=item):
                self.assertTrue(any(row[f"events_{item[0]}_open"] for row in sim.run(3)))


class Costs(unittest.TestCase):
    """What an answer costs is what its source has. The words give shares (test_uk2017_words.py)."""

    @classmethod
    def setUpClass(cls):
        # The months each answer is run for: the longest its costs are added up over.
        wanted = {("pay_claim", 3): 12, ("universities", 1): 12}
        for name, k, _, months, _ in COSTS:
            wanted[name, k] = max(months, wanted.get((name, k), 0))

        def play(sim):
            rest = sim.fork()
            rest.step()
            out = {None: rest.run(max(wanted.values()))}  # the same game without the question
            for (name, k), months in wanted.items():
                copy = sim.fork()
                put(copy, name, k)
                out[name, k] = copy.run(months)
            return out

        cls.rows = on_from(at_sixty("conservative", (3, 4)), play)

    def test_the_pounds_of_the_sources(self):
        for name, k, line, months, stated in COSTS:
            for rows in self.rows:
                with self.subTest(question=name, answer=k, line=line):
                    cost = sum(a[line] - b[line] for a, b in zip(rows[name, k][:months], rows[None][:months])) / BILLION
                    self.assertAlmostEqual(cost, stated, delta=max(0.06, 0.15 * abs(stated)))

    def test_faster_decisions_on_asylum_cost_and_then_save_what_the_treasury_has(self):
        """£200m over three years, and then at least £1bn a year less (HM Treasury, Spending Review 2025)."""
        def play(sim):
            rest = sim.fork()
            rest.step()
            put(sim, "asylum_hotels", 2)
            return [(a["procurement"] - b["procurement"]) / BILLION for a, b in zip(sim.run(48), rest.run(48))]

        for more in on_from(at_sixty("labour", (3, 4)), play):
            self.assertAlmostEqual(sum(more[:36]), 0.2, delta=0.06)
            self.assertAlmostEqual(sum(more[36:]), -1.1, delta=0.15)

    def test_the_strikes_keep_as_many_from_treatment_as_the_words_say(self):
        for rows in self.rows:
            struck, calm = rows["pay_claim", 3][:12], rows[None][:12]
            fewer = sum(b["treatments"] - a["treatments"] for a, b in zip(struck, calm))
            self.assertTrue(120_000 <= fewer <= 165_000, fewer)
            self.assertGreater(struck[8]["waiting_list"], calm[8]["waiting_list"] + 30_000)

    def test_an_award_raises_public_workers_real_pay(self):
        """By as much as it raises the pay bill; and paid in full they strike less, by the model's own rule."""
        for rows in self.rows:
            for answer, award in PAY_AWARDS.items():
                k = list(PAY_AWARDS).index(answer) + 1
                with self.subTest(answer=answer):
                    given, rest = rows["pay_claim", k][11], rows[None][11]
                    for row in ("public_pay", "public_real_pay"):
                        self.assertAlmostEqual(given[row] / rest[row], award, delta=0.003, msg=row)
                    if answer == "meet":
                        self.assertLess(given["strike_days"], rest["strike_days"])

    def test_a_rise_in_fees_moves_the_fee_cap(self):
        """The cap the player sees goes up by £285, and its own rules give the universities' money and the state's third."""
        for rows in self.rows:
            for given, rest in zip(rows["universities", 1][:12], rows[None][:12]):
                self.assertEqual(given["tuition_fee_cap"] - rest["tuition_fee_cap"], 285_00)
                self.assertEqual(given["university_funding"] - rest["university_funding"], 285_00)
            state = sum(row["tuition_cost_change"] for row in rows["universities", 1][:12]) / BILLION
            self.assertTrue(0.05 <= state <= 0.15, state)

    def test_the_defence_question_gives_the_share_of_the_day(self):
        """NATO counted 2.08% of GDP in 2017. The share follows the player's defence line and the summit's own answer."""
        def play(model, seed):
            sim = start(model, "conservative", "middle", seed)
            first = sim.step()["events_defence_share"]
            for row, _ in played(sim, 59):
                pass
            more = sim.fork()
            more.commands[more.steps_done] = {"spending_defence": round(row["spending_defence"] * 1.2) / 100}
            asked = sim.fork()
            put(asked, "defence_summit", 1)
            return first, sim.run(2)[-1], more.run(2)[-1], asked.step()

        for first, plain, more, asked in run_side_by_side(CONSERVATIVE, [3, 4], play, mods=MODS_2017["conservative"]):
            self.assertAlmostEqual(first, 0.0208, delta=0.0005)
            share = plain["events_defence_share"]
            self.assertAlmostEqual(more["events_defence_share"] / share, 1.2, delta=0.02)
            self.assertAlmostEqual((asked["events_defence_share"] - share) * plain["gdp"] * 12 / BILLION, 4.1, delta=0.8)

    def test_a_claim_refused_shows_in_the_days_lost_to_strikes(self):
        """The public sector lost 1.0 million days in the eight months of July 2023 to February 2024 (ONS, F8XZ)."""
        for rows in self.rows:
            more = [a["strike_days"] - b["strike_days"] for a, b in zip(rows["pay_claim", 3][:12], rows[None][:12])]
            self.assertTrue(1_000_000 <= max(more) <= 1_500_000, more)
            self.assertLess(more[11], 0.6 * max(more))  # and they fall once the strikes are over


class HealthUnderStrain(unittest.TestCase):
    """With health spending left as it is an older population puts the service under strain in the second term."""

    def test_more_money_ends_it(self):
        """5% more ends the strain within a year, and 1% more every six months in under four years, on either side.
        If lenders refuse debt the higher rate is paid: an emergency budget would cut the service itself."""
        plans = [(1.0, END), (1.05, 12), (1.01, 6)]  # the rise, and the months from one to the next

        def raised(sim, row: dict, month: int, rise: float, every: int) -> None:
            if row["health_strain"] and month % every == 0:
                sim.commands.setdefault(sim.steps_done, {})["spending_health"] = round(row["spending_health"] * rise) / 100

        def play(model, item):
            """Whether the service is under strain each month, by plan. One game stands for all until the strain begins."""
            side, ending = item
            sim, calm = start(model, side, ending, 3), 0
            answer = lambda row, name, options: 2 if name == "gilt_crisis" else 1  # noqa: E731
            for row, put in played(sim, END, answer):
                if row["health_strain"]:
                    break
                calm += 1
            else:
                return dict.fromkeys(plans, [False] * END)
            out = {}
            for plan in plans:
                copy = sim.fork()
                raised(copy, row, calm, *plan)
                copy.commands.setdefault(copy.steps_done, {}).update({name: answer(row, name, 0) for name in put})
                out[plan] = [False] * calm + [True]
                for month, (after, _) in enumerate(played(copy, END - calm - 1, answer), calm + 1):
                    out[plan].append(after["health_strain"])
                    raised(copy, after, month, *plan)
            return out

        for side, mods in MODS_2017.items():
            items = [(side, ending) for ending in ("middle", "no_deal")]
            for game, by_plan in zip(items, run_side_by_side(SIDES_2017[side], items, play, mods=mods)):
                for (rise, every), strained in by_plan.items():
                    with self.subTest(game=game, rise=rise, every=every):
                        began = strained.index(True)
                        self.assertGreater(began, SECOND_TERM)
                        if rise == 1.0:
                            self.assertTrue(all(strained[began:]))
                        else:
                            self.assertIn(False, strained[began:began + (24 if rise == 1.05 else 46)])


class AfterTheFirstTerm(unittest.TestCase):
    """The cabinet once the country has left, and the pledges of a third term."""

    def test_the_brexit_secretarys_post_closes(self):
        """With the exit, or with Brexit stopped: the post is empty at no cost, and nobody is let go or resigns from it."""
        for side, mods in MODS_2017.items():
            def play(model, ending):
                post = [p[0] for p in POSTS_2017].index("brexit_secretary")
                sim, out = start(model, side, ending, 2), []
                for row, _ in played(sim, 60):
                    out.append({"stage": row["events_brexit_stage"], "holder": sim.column("cabinet_holder")[post],
                                "seat": sim.column("cabinet_seat")[post], "cost": row["cabinet_factor_brexit_secretary"],
                                "dropped": any(sim.column("cabinet_dropped")), "unfair": row["cabinet_unfair"]})
                return out

            for ending, rows in zip(ENDINGS, run_side_by_side(SIDES_2017[side], ENDINGS, play, mods=mods)):
                settled = next(t for t, row in enumerate(rows) if row["stage"] != 0)
                with self.subTest(side=side, ending=ending):
                    self.assertTrue(any(row["holder"] > 0 for row in rows[:settled]))
                    self.assertLess(settled, 40)
                    for row in rows[settled + 1:]:
                        self.assertEqual((row["holder"], row["seat"], row["cost"]), (0, 0, 1.0))
                    self.assertFalse(rows[settled + 1]["dropped"])
                    self.assertEqual(rows[settled + 1]["unfair"], 0)

    def test_a_renewed_migration_pledge_can_be_kept(self):
        """A second and a third term each ask for a fifth less than the figure then, once the end of free movement has
        done what it will. The visa threshold raised each
        term keeps both; it was the first term's 77,000 again, and a third term's target was 15,600 a year."""
        def play(model, seed):
            sim = start(model, "conservative", "middle", seed)
            for month, threshold in ((1, 35_000), (62, 40_000), (122, 60_000)):
                sim.commands.setdefault(month, {})["visa_threshold"] = threshold
            return [(row["net_migration_annual"], row["pledge_net_migration_annual_change"], row["events_eu_migration_due"]) for row, _ in played(sim, 181)]

        for rows in run_side_by_side(CONSERVATIVE, [1, 2, 3], play, mods=MODS_2017["conservative"]):
            for made, judged in ((61, 120), (121, 180)):
                stood, change, due = rows[made]
                with self.subTest(made=made):
                    self.assertAlmostEqual(change, -0.2 * (stood - due) - due, delta=1.0)
                    self.assertGreater(stood + change, 30_000)
                    self.assertLessEqual(rows[judged][0], stood + change)

    def test_a_renewed_migration_pledge_is_not_kept_by_doing_nothing(self):
        """With a deal free movement ends about the election of 2022: the fall it brought kept the pledge by itself."""
        def play(model, ending):
            return [(row["net_migration_annual"], row["pledge_net_migration_annual_change"])
                    for row, _ in played(start(model, "conservative", ending, 1), 121)]

        for ending, rows in zip(ENDINGS_2017, run_side_by_side(CONSERVATIVE, list(ENDINGS_2017), play, mods=MODS_2017["conservative"])):
            with self.subTest(ending=ending):
                self.assertGreater(rows[120][0], 1.1 * sum(rows[60]))


if __name__ == "__main__":
    unittest.main()
