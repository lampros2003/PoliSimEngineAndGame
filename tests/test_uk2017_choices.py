"""Every question of the 2017 game is a real choice: no answer that another equals or beats on all the player can see.

Each question of the deck (tools/uk/brexit.py, tools/uk/later.py) is put on each side it can come to, in the first month
it can come and in the last (LAST). Its sheet is worked out as the client does it (client/scripts/answer_figures.gd and main.gd,
`_answer_rows` and `_event_kinds`): approval, the Budget balance, the statistic it is about, political capital, the
figures the model states, and the statistics and groups the answers differ on most, each to the places shown. An
answer is dominated where another is as good or better down every column, and as good or better in the approval and the
seats forecast a year and four years on, the mean of SEEDS.

    python3 -m tests.test_uk2017_choices        prints the table of every answer
"""

from __future__ import annotations

import functools
import json
import math
import re
import statistics
import sys
import tomllib
import unittest
from collections import namedtuple

from tests.support import ENDINGS_2017, MODS_2017, ROOT, SIDES_2017, client_constants, load, load_scenario, opened, played
from tests.test_uk2017_later import NUMBER
from brexit import QUESTIONS
from later import FROM
from engine import run_side_by_side

SEEDS = (1, 2, 3)
DATE_SEEDS = {"first": 3, "last": 2}  # how many of them a date is played on
AFTER = (12, 48)
NONE = 99  # `events_force` at the number of no question: none of the deck is put
CLIENT = client_constants("answer_figures.gd")
SHEET = int(CLIENT["MONTHS"])  # the months a sheet looks ahead
SEATS = 1.0  # a forecast nearer than this many seats, on the mean of the seeds, is level
POINTS = 0.02  # and an approval nearer than this many points
SWING = {"conservative": -0.6, "labour": 0.6}  # what keeps the player's party in office
HELD_FROM = 55  # months from May 2017: from then on the player's party is kept in office through the election

# The month (May 2017 is 0) a question with no date is first put, and the ending of Brexit it needs (the talks after exit
# wait for exit day). Those of a season
# come in its first month after July 2022, those of the world with its shocks on.
UNDATED = {
    "deal_vote": (19, None), "crossroads": (20, None), "deadline": (20, None), "future_talks": (24, "middle"),
    "repair_talks": (23, "no_deal"), "transition_ends": (36, "middle"), "conference": (27, "middle"), "winter": (6, "middle"),
    "rail_strikes": (16, "middle"), "lockdown": (33, "middle"), "furlough": (34, "middle"), "way_out": (44, "middle"),
    "ukraine": (56, "middle"), "energy_bills": (61, "middle"), "nhs_winter": (66, "middle"), "prisons_full": (63, "middle"),
}

# The model's own questions that are on, and the month each is looked for from. A scandal is struck in the first month that
# draws its kind, the leadership challenged; lenders refuse after a deep cut in income tax.
BROUGHT = {"bank_rescue": (33, "no_deal"), "floods": (26, "middle"), "gilt_crisis": (25, "middle"), "party_challenge": (20, "middle")} | {
    name: (6, "middle") for name in ("scandal_expenses", "scandal_contract", "scandal_messages", "scandal_conduct", "scandal_grows")}
RARE_SEEDS = {("floods", "first"): {1: 26, 2: 6, 3: 2}, ("gilt_crisis", "first"): {1: 2, 2: 3, 3: 6},
              ("floods", "last"): {1: 9, 2: 13}, ("gilt_crisis", "last"): {1: 11, 2: 13}, ("party_challenge", "last"): {1: 9, 2: 13}}  # games they come in soon
SETTINGS = {"events_fuel_protest": {"fuel_duty": 70.0}, "gilt_crisis": {"basic_rate": 0.1}}

# The same for the last month, where it is another. A question that comes at any time is put as the election of May 2027
# nears, the end of the second term, in the last month of its season. One of the years waits two months at the most for
# others (brexit.py), and the world's shocks come up to nine months late (world.py, SHIFT_MOST). The vote on the deal is the
# second, after a delay, and what follows it a month later: later ones need the EU to give more time more than once.
LAST = {
    "deal_vote": (21, None), "crossroads": (22, None), "deadline": (22, None),
    "winter": (44, "middle"), "conference": (111, "middle"), "rail_strikes": (118, "middle"),
    "lockdown": (42, "middle"), "furlough": (43, "middle"), "way_out": (53, "middle"), "ukraine": (65, "middle"),
    "energy_bills": (70, "middle"),
    "pay_claim": (109, "middle"), "nhs_winter": (117, "middle"), "defence_summit": (109, "middle"),
    "floods": (90, "middle"), "gilt_crisis": (100, "middle"), "party_challenge": (100, "middle"),
    "small_boats": (111, "middle"), "asylum_hotels": (111, "middle"),
}
QUIET = 18  # with exit day settled, on the way to a last date no question of the deck is put from this month on: one put before could not come again
LAST_LATER = 118  # any other question of a second term, and the model's own
LATE_SEEDS = {1: 279, 2: 473}  # games in which the pandemic and the invasion come nine months late

# Answers another beats, left as they are: {(side, question, answer, date): why}.
LEFT: dict[tuple[str, str, str, str], str] = {}

Column = namedtuple("Column", "row label better figures")


def first_put(q: dict) -> tuple[int, str | None]:
    if q["name"] in UNDATED:
        return UNDATED[q["name"]]
    return q["month"] - 1 if "month" in q else FROM - 1, None if q.get("brexit") else "middle"


def last_put(q: dict) -> tuple[int, str | None]:
    first, ending = first_put(q)
    return LAST.get(q["name"]) or ((LAST_LATER, "middle") if first >= FROM - 1 else (first if q.get("brexit") else first + 2, ending))


def sides(q: dict) -> list[str]:
    return [side for side, bloc in (("conservative", 1), ("labour", 0)) if q.get("side", bloc) == bloc]


# ------------------------------------------------------------------ the sheet, as the client has it
# Its sizes are read from the client; `TheClient` below holds the kinds and which way is better to main.gd's.

EVENT_KINDS = ("party", "chance", "majority", "accept", "exit", "remain", "barrier", "partner", "deaths", "budget", "defence", "emissions",
               "services", "rate", "gdp", "prices")
BETTER = {"chance": "low", "exit": "", "remain": "", "barrier": "low", "prices": "low", "deaths": "low", "emissions": "low", "rate": "low"}
ALWAYS = ("majority", "chance")  # the stated columns that stand though they read the same for every answer (odds of nought for all do not)
KINDS_MOST = 5  # the stated columns a window of 1366x768 has room for
LEAST = CLIENT["LEAST"]  # money under this share of the largest in its column is not shown
COLUMNS_MOST = int(CLIENT["COLUMNS_MOST"])  # the columns in all, one more with stated ones


@functools.lru_cache(maxsize=None)
def play_of(side: str) -> dict:
    out = {}
    for path in (SIDES_2017["conservative"], SIDES_2017[side]):
        out |= tomllib.loads(path.read_text(encoding="utf-8"))["play"]
    return out


def stated(name: str, row: dict, count: int, deal: bool) -> list[Column]:
    """The columns the model states, `<question>_<kind>_<answer>`."""
    places = {"chance": 2, "remain": 2, "gdp": 3, "prices": 3, "barrier": 3, "defence": 3, "emissions": 3, "services": 3, "rate": 3, "deaths": -3, "budget": 2}
    out = {}
    for kind in EVENT_KINDS:
        if row.get(f"{name}_{kind}_1") is None or kind == "majority" and not row["events_whip_counted"]:
            continue
        values = [round(float(row[f"{name}_{kind}_{k}"]), places.get(kind, 0)) for k in range(1, count + 1)]
        if kind in ALWAYS and any(values + [kind == "majority"]) or len(set(values)) > 1:
            out[kind] = values
    if deal:
        out.pop("prices", None)
    for kind in ("prices", "gdp"):
        if len(out) > KINDS_MOST:
            out.pop(kind, None)
    return [Column(kind, kind, BETTER.get(kind, "high"), values) for kind, values in out.items()]


def shown(symbol, parts: list[float]) -> list[float]:
    """Each answer's part to the places its column has: three figures of the largest, a rate two places of a point."""
    top = max(map(abs, parts))
    if top == 0.0:
        return parts
    spec = symbol.spec
    if symbol.type == "real" and symbol.unit == "1" and not spec.get("plain"):
        places = 3 if top >= 0.00995 else 4
    else:
        places = 2 - math.floor(math.log10(top))
        if symbol.type == "money":
            parts = [p if abs(p) >= LEAST * top else 0.0 for p in parts]
    return [round(p, places) for p in parts]


def month_of(runs: list[list[dict]], none_run: list[dict], row: str, most: int) -> int:
    """The month (from 0) `row` is read in, one of the first `most` (session.rs, `Answers::month_of`)."""
    values = [[float(run[m][row]) for run in runs] for m in range(most)]
    apart = [max(v) - min(v) for v in values]
    parts = [[abs(v - float(none_run[m][row])) for v in values[m]] for m in range(most)]
    tops = [max(p) for p in zip(*parts)]
    work = [sum(p / top for p, top in zip(parts[m], tops) if top > 0.1 * max(tops)) if apart[m] >= 0.5 * max(apart) else -1.0 for m in range(most)]
    return max(m for m, x in enumerate(work) if x >= 0.9 * max(work))


def sheet(model, side: str, name: str, now: dict, runs: list[list[dict]], none_run: list[dict]) -> list[Column]:
    """The columns of the sheet of question `name`: `runs` holds each answer's rows month by month, `none_run` those of the
    game with no answer. What voters think is read no later than the election, one an answer calls too (main.gd, `_ask_answers`)."""
    play = play_of(side)
    events, web = play["events"], play["web"]
    voters = {"own_support"} | {g["row"] for g in web["groups"]}
    to_vote = min((m + 1 for m in range(SHEET) if any(run[m]["election_now"] for run in (*runs, none_run))), default=SHEET)

    def read(row: str) -> tuple[list[float], float]:
        """Each answer's figure and the one with no answer, in the month the row is read in."""
        at = month_of(runs, none_run, row, to_vote if row in voters else SHEET)
        return [float(run[at][row]) for run in runs], float(none_run[at][row])

    def column(row: str, label: str, better: str) -> Column:
        values, none = read(row)
        return Column(row, label, better, shown(model.symbols[row], [v - none for v in values]))

    items = [(i["row"], i.get("better", ""), i.get("size", 2)) for area in web["areas"] for i in area.get("indicators", [])]
    items += [(g["row"], "high", 2) for g in web["groups"]]
    items += [(s.name, "money", 2) for s in model.symbols.values()
              if s.kind == "flow" and "government" in (s.spec.get("from"), s.spec.get("to")) and not s.spec.get("financial")]
    kept = [column("own_support", "approval", "high")]
    about, rest = events["about"].get(name), []
    for row, better, size in items:
        if row in events["stepped"] or row.startswith("events_") or now.get(row) is None:
            continue
        found = column(row, row, better)
        if len(set(found.figures)) == 1:
            continue
        if row in ("budget_balance", about):
            kept.append(found)
            continue
        values, none = read(row)
        parts = max(abs(v - none) for v in values)
        symbol = model.symbols[row]
        rate = symbol.type == "real" and symbol.unit == "1" and not symbol.spec.get("plain")
        rest.append((parts / max(abs(float(now[row])), 0.02 if rate else 1e-9) * size * size, found))
    capital = [round(float(run[0]["capital_earned"]) - float(none_run[0]["capital_earned"])) for run in runs]
    if any(capital):
        kept.append(Column("capital", "capital", "high", capital))
    if name == "party_challenge":  # main.gd, `_party_answers`
        more = [Column("party", "party", "high", [float(now[f"party_shown_{k}_relief"]) for k in ("pay", "vote", "buy")]),
                Column("chance", "chance", "low", [0.0, round(float(now["party_challenge_odds"]), 2), 0.0])]
    else:
        more = stated(name, now, len(runs), name in play.get("deal", events.get("deal", {})).get("questions", []))
    kept += more
    rest.sort(key=lambda r: -r[0])
    return kept + [c for _, c in rest[:max(COLUMNS_MOST + bool(more) - len(kept), 0)]]


# ------------------------------------------------------------------ the games

def first_answer(row, name, count) -> int:
    return 1


def delays(row, name, count) -> int:
    return 4 if name == "events_deal_vote" else 1


def on(sim, months: int, answer=first_answer) -> list[dict]:
    """Runs on with every question that comes answered by `answer`, the player's party held in office."""
    rows = []
    for row, _ in played(sim, months, answer):
        rows.append(row)
        if sim.steps_done == HELD_FROM:
            sim.set_param("side_swing", sim.held)
    return rows


def look(sim, name: str, count: int) -> tuple[list[list[dict]], list[dict]]:
    """The bridge's look at the answers (session.rs, `Fork::answers`): a year of the game with each, and with none, every other
    question left unanswered."""
    runs = []
    for k in range(1, count + 2):
        copy = sim.fork()
        copy.set_param("look_ahead", True)
        if k <= count:
            copy.commands.setdefault(copy.steps_done, {})[name] = k
        runs.append(copy.run(SHEET))
    return runs[:-1], runs[-1]


def outcome(sim, name: str, k: int, others: list[str]) -> list[float]:
    """Approval, in points, and the seats forecast a year and four years on, with answer `k` given."""
    copy = copy_of(sim)
    copy.commands[copy.steps_done] = {other: 1 for other in others} | {name: k}
    copy.set_param("look_ahead", not name.startswith("scandal_"))  # whether a scandal grows is what its answers run
    out = []
    for at in AFTER:
        row = on(copy, sim.steps_done + at - copy.steps_done)[-1]
        out += [100 * row["own_support"], float(copy.column("projected_seats")[row["own_bloc"]])]
        copy.set_param("look_ahead", True)
    return out


def dates(name: str) -> dict[str, tuple[int, str | None]]:
    """The months question `name` is put in, "first" and "last", and the ending of Brexit it needs. The two are one for
    most of those on Brexit."""
    if not name.startswith("events_"):
        first = BROUGHT[name]
        return {"first": first} | ({"last": LAST.get(name, (LAST_LATER, first[1]))} if first[1] == "middle" else {})
    q = QUESTIONS[NUMBER[name.removeprefix("events_")] - 1]
    out = {"first": first_put(q), "last": last_put(q)}
    return out if out["first"] != out["last"] else {"first": out["first"]}


def game_of(name: str, date: str, seed: int) -> tuple:
    """The game question `name` is put in at this date on this seed: its own seed, the ending forced, the settings of the
    world's shocks and whether it is one for the last dates; then the month the question is put, and the month its game leaves that of the questions before it."""
    in_deck = name.startswith("events_")
    q = QUESTIONS[NUMBER[name.removeprefix("events_")] - 1] if in_deck else {}
    at, ending = dates(name)[date]
    world = (("world_events", 1), ("world_shift", int(date == "last"))) if q.get("world") else ()
    its = LATE_SEEDS[seed] if world and date == "last" else RARE_SEEDS.get((name, date), {}).get(seed, seed)
    return (its, ending, world, date == "last"), at, at - 5 if name in SETTINGS else at


def brought_each(model, side: str, game: tuple, names: list[tuple[str, str, int]]):
    """For each question, date and seed of `names`, all of one `game` (`game_of`): these, a game in which it has just been
    put, and that month's row. The months before are played once for all."""
    game_seed, ending, world, late = game
    # No chance goes wrong on the way: the government does not fall, and no scandal strikes.
    params = {"look_ahead": True} | (ENDINGS_2017[ending] if ending else {}) | dict(world)
    base = opened(load_scenario(SIDES_2017[side]), model, game_seed, params)
    base.held = SWING[side]
    settled = late and ending is not None
    if settled:
        on(base, QUIET)
        base.set_param("events_force", NONE)
    for name, date, seed in sorted(names, key=lambda one: game_of(*one)[2]):
        _, at, leaves = game_of(name, date, seed)
        on(base, leaves - base.steps_done, delays if late and not settled else first_answer)
        sim = copy_of(base)
        if name in SETTINGS:
            sim.commands[leaves] = SETTINGS[name] | sim.commands.get(leaves, {})
            on(sim, at - leaves)
        yield name, date, seed, *brought(sim, side, name, seed)


def copy_of(sim):
    copy = sim.fork()
    copy.held = sim.held
    return copy


def brought(sim, side: str, name: str, seed: int) -> tuple:
    """The game on from the month before question `name` is put to where it has just been put, and that month's row."""
    in_deck, model = name.startswith("events_"), sim.model
    if in_deck and name not in ("events_future_talks", "events_repair_talks"):
        sim.set_param("events_force", NUMBER[name.removeprefix("events_")])
        now = sim.step()
        sim.set_param("events_force", 0)
        if not now[f"{name}_open"] or not now["player_governs"]:
            raise AssertionError(f"{name} was not put for {side}, seed {seed}")
        return sim, now
    sim.set_param("events_force", 0)
    if name == "party_challenge":
        sim.set_param("party_line", 100.0)
    if name == "scandal_grows":
        sim.set_param("scandal_grows_odds", 1.0)
    scandal = name.startswith("scandal_")
    for month in range(60):
        # A scandal is struck in a copy, month by month, until it is of the kind wanted; the first of any kind can grow.
        strikes = scandal and (name != "scandal_grows" or month == 0)
        tried = copy_of(sim) if strikes else sim
        if strikes:
            tried.set_param("look_ahead", False)
            tried.set_param("scandal_sure_government_month", sim.steps_done + 1)
        now = tried.step()
        if now[f"{name}_open"]:
            return tried, now
        if name == "scandal_grows":
            sim = tried
        elif strikes:
            now = sim.step()
        sim.commands[sim.steps_done] = {d["name"]: 2 if d["name"].startswith("scandal_") else 1
                                        for d in model.dilemmas if now.get(d["name"] + "_open")}
    raise AssertionError(f"{name} was not put for {side}, seed {seed}")


def measured(model, item) -> dict:
    """For each question, date and seed of one game, the sheet's columns and each answer's outcome (`worked_out`)."""
    side, game, names, all_of = item
    return {(side, name, date, seed): worked_out(sim, side, name, now, all_of)
            for name, date, seed, sim, now in brought_each(model, side, game, names)}


def worked_out(sim, side: str, name: str, now: dict, all_of: bool) -> tuple:
    """The sheet's columns for one question on one side and seed, and each answer's outcome: always when `all_of` it is
    wanted, else only where an answer beats another on the sheet."""
    model = sim.model
    others = [d["name"] for d in model.dilemmas if now.get(d["name"] + "_open") and d["name"] != name]
    options = next(d["options"] for d in model.dilemmas if d["name"] == name)
    columns = sheet(model, side, name, now, *look(sim, name, len(options)))
    every = range(len(options))
    if not all_of and not any(no_worse(columns, a, b) for a in every for b in every if a != b):
        return columns, None
    return columns, [outcome(sim, name, k + 1, others) for k in every]


def games(names=(), all_of=False, seeds=SEEDS) -> dict:
    """{(side, question, date): [(columns, outcomes), one a seed]}, and {question: its answers' names}."""
    out, answers = {}, {}
    for side, mods in MODS_2017.items():
        model = load(SIDES_2017[side], mods)
        put = [d for d in model.dilemmas if d["name"] in BROUGHT or d["name"].startswith("events_")
               and side in sides(QUESTIONS[NUMBER[d["name"].removeprefix("events_")] - 1])]
        answers |= {d["name"]: [o["name"] for o in d["options"]] for d in put}
        wanted = [(d["name"], date, seed) for d in put for date in dates(d["name"]) for seed in seeds[:DATE_SEEDS[date]] if not names or d["name"] in names]
        shared: dict[tuple, list] = {}
        for one in wanted:
            shared.setdefault(game_of(*one)[0], []).append(one)
        # The games most questions are put in go first, so none is left running alone at the end.
        items = sorted(((side, game, those, all_of) for game, those in shared.items()), key=lambda item: -len(item[2]))
        found = {}
        for some in run_side_by_side(SIDES_2017[side], items, measured, mods=mods) if items else ():
            found |= some
        for name, date, seed in wanted:
            out.setdefault((side, name, date), []).append(found[side, name, date, seed])
    return out, answers


def no_worse(columns: list[Column], a: int, b: int) -> bool:
    """Whether answer `a` is as good as `b` or better down every column. A figure neither good nor bad tells them
    apart where it differs; a line of the Budget does not, for the balance has it."""
    for c in columns:
        gain = c.figures[a] - c.figures[b]
        if c.better == "money" or gain == 0:
            continue
        if c.better == "" or (gain > 0) != (c.better == "high"):
            return False
    return True


def beaten(found: list) -> list[tuple[int, int]]:
    """The pairs (a, b) in which `a` is as good as `b` or better on the sheets of all seeds and in the mean outcome."""
    if any(outcomes is None for _, outcomes in found):
        return []
    after = means(found)
    level = [POINTS, SEATS] * len(AFTER)
    return [(a, b) for a in range(len(after)) for b in range(len(after)) if a != b
            and all(no_worse(columns, a, b) for columns, _ in found)
            and all(x >= y - near for x, y, near in zip(after[a], after[b], level))]


def means(found: list) -> list[list[float]]:
    return [[statistics.mean(v) for v in zip(*(outcomes[k] for _, outcomes in found))] for k in range(len(found[0][1]))]


def table(all_found: dict, answers: dict) -> str:
    """Each answer's columns on the first seed's sheet, then its approval and seats a year and four years on against the
    last answer's."""
    lines = []
    for (side, name, date), found in all_found.items():
        names, pairs, after = answers[name], beaten(found), means(found)
        lines.append(f"\n{side} {name} {date}")
        for b, answer in enumerate(names):
            figures = ", ".join(f"{c.label}{'' if c.better else '?'} {c.figures[b]:g}" for c in found[0][0])
            moved = "/".join(f"{v - last:+.2f}" for v, last in zip(after[b], after[-1]))
            by = [names[a] for a in range(len(names)) if (a, b) in pairs]
            seen = ["%s on %d" % (names[a], n) for a in range(len(names)) if a != b and (a, b) not in pairs
                    and (n := sum(no_worse(columns, a, b) for columns, _ in found))]
            lines.append(f"  {answer:10} {figures} | {moved}" + (f"  BEATEN by {', '.join(by)}" if by else "")
                         + (f"  (sheets: {', '.join(seen)})" if seen else ""))
    return "\n".join(lines)


class Choices(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.found, cls.answers = games()

    def test_every_question_is_put_on_each_side_it_can_come_to(self):
        self.assertEqual({side for side, _, _ in self.found}, set(MODS_2017))
        self.assertEqual({name for _, name, _ in self.found}, {f"events_{q['name']}" for q in QUESTIONS} | set(BROUGHT))

    def test_no_answer_is_beaten(self):
        """A choice on which one answer is plainly better than another is not one. LEFT lists what is left, and why; an
        answer on it that nothing beats any more comes off it."""
        beat = {}
        for (side, name, date), found in self.found.items():
            for a, b in beaten(found):
                beat.setdefault((side, name, self.answers[name][b], date), []).append(self.answers[name][a])
        self.assertEqual({key: by for key, by in beat.items() if key not in LEFT}, {})
        self.assertEqual(set(LEFT) - set(beat), set())

    def test_no_column_reads_the_same_for_every_answer(self):
        for (side, name, date), found in self.found.items():
            for columns, _ in found:
                for c in columns:
                    if c.label not in ("approval", "capital", *ALWAYS):
                        with self.subTest(side=side, question=name, date=date, column=c.label):
                            self.assertGreater(len(set(c.figures)), 1)


class Stated(unittest.TestCase):
    """What a sheet states of an answer is what comes of it."""

    def after(self, name: str, months: int) -> list[list[dict]]:
        """The rows after each answer to `name`, for two games of the Conservatives."""
        def play(model, seed):
            *_, sim, now = next(brought_each(model, "conservative", game_of(name, "first", seed)[0], [(name, "first", seed)]))
            out = []
            for k in range(1, 4):
                copy = copy_of(sim)
                copy.commands[copy.steps_done] = {name: k}
                out.append([now, *on(copy, months)])
            return out
        return run_side_by_side(SIDES_2017["conservative"], [1, 2], play, mods=MODS_2017["conservative"])

    def test_net_zero_in_law_cuts_emissions_as_much_in_ten_years(self):
        for law, _, keep in self.after("events_net_zero", 120):
            self.assertAlmostEqual(law[-1]["emissions"] / keep[-1]["emissions"] - 1, law[0]["events_net_zero_emissions_1"], delta=0.01)

    def test_an_emergency_budget_cuts_services_as_much_in_a_year(self):
        """It cut what the state buys, and no service was the worse for it."""
        for cut, hold, bank in self.after("gilt_crisis", 24):
            stated = cut[0]["gilt_crisis_services_1"]
            self.assertLess(stated, -0.015)
            self.assertAlmostEqual(cut[12]["service_level_overall"] - hold[12]["service_level_overall"], stated, delta=0.003)
            self.assertLess(cut[24]["treatments"], 0.99 * hold[24]["treatments"])
            self.assertAlmostEqual(bank[0]["gilt_crisis_rate_3"], -bank[0]["gilt_premium"], delta=1e-9)

    def test_defence_reaches_its_share_of_gdp(self):
        for arms, allies, defence in self.after("events_ukraine", 30):
            self.assertAlmostEqual(defence[0]["events_ukraine_defence_3"], 0.025, delta=0.001)
            self.assertAlmostEqual(defence[-1]["events_defence_share"] - allies[-1]["events_defence_share"],
                                   defence[0]["events_ukraine_defence_3"] - defence[0]["events_ukraine_defence_2"], delta=0.0005)
            self.assertAlmostEqual(arms[-1]["events_defence_share"], allies[-1]["events_defence_share"], delta=0.0002)
            self.assertGreater(arms[6]["events_defence_share"], allies[6]["events_defence_share"] + 0.0008)

    def test_the_payment_for_energy_comes_off_the_bills_of_every_household(self):
        """£400 each, about £11bn in all. It was spent and reached no one: the answer read as letting bills rise."""
        for cap, payment, none in self.after("events_energy_bills", 12):
            off = sum(b["energy_bills"] - a["energy_bills"] for a, b in zip(payment, none)) / 12 / 100
            self.assertAlmostEqual(off, 400, delta=20)
            self.assertAlmostEqual(sum(row["events_household_help_cost"] for row in payment) / 1e11, 11.3, delta=0.6)
            for row, better in ("own_support", 1), ("poverty_rate", -1), ("median_income", 1):
                self.assertGreater(better * (payment[6][row] - none[6][row]), 0, row)


class TheClient(unittest.TestCase):
    def test_the_sheet_here_is_the_client_s(self):
        """The kinds of stated figures stand in the client's order (main.gd), and each is better the same way."""
        text = (ROOT / "client" / "scripts" / "main.gd").read_text(encoding="utf-8")
        kinds, better = (json.loads(re.search(rf"^const {name} := ([\[{{].*?[\]}}])$", text, re.MULTILINE | re.DOTALL)[1])
                         for name in ("EVENT_KINDS", "EVENT_BETTER"))
        self.assertEqual([kind for kind in kinds if kind in EVENT_KINDS], list(EVENT_KINDS))
        self.assertEqual({kind: way for kind, way in better.items() if kind in EVENT_KINDS}, BETTER)


if __name__ == "__main__":
    print(table(*games(sys.argv[1:], all_of=True)))
