"""The opposition acts (stage S39): a leader with a name, and a campaign on one subject at a time.

    python tools/uk/opposition.py [--out models/uk]      (normally run by tools/uk/calibrate.py)

Writes models/uk/opposition/mod.toml and opposition.toml (generated; do not edit). It is a mod of
the UK model that the game adds when the scenario's `[play.opposition]` names it, after the
cabinet, the party's base and the events, which it needs: its questions join the events' deck. A
run without it is the model as it was, so the recorded runs keep their hashes.

The rules, all in the model's own terms:

- The Leader of the Opposition leads the largest party with seats that does not govern. Each
  party has a leader's name (LEADERS), a dimension of the mod's own.
- A campaign. From `opposition_first_month` the opposition always runs one campaign on one
  subject, for `opposition_least` to `opposition_most` months (drawn), then picks again. Each
  subject follows one statistic the game has (SUBJECTS). The pick is drawn by weight: each
  subject `opposition_pick_floor`, and `opposition_pick_weight` more for each step its statistic
  has got worse since the election (a step is the subject's `scale`, at most three). The subject
  of the campaign just run is never picked again at once.
- What it does: each month of a campaign moves your party's approval by an amount set by how its
  statistic stands, half against its value when the campaign began and half against its value at
  the election, in steps (at most one either way): worse costs up to `opposition_loss_rate`
  points a month, better gains up to `opposition_gain_rate`. A campaign moves approval by at most
  `opposition_loss_most` points down and `opposition_gain_most` up. When it ends what it moved
  fades away over `opposition_fade` months. The points become a term of your party's utility
  (divided by how fast your approval moved with utility last month), and `opposition_approval`
  gives it back as a cause of approval.
- A scandal that hits the opposition's party stops its campaign. The next one starts
  `opposition_pause` months later. An election stops it too.
- No campaign runs while your party does not govern, and then nothing moves your approval.
- Three questions join the events' deck (kind "opposition", numbered after the events' own for
  `events_force`): the leader's challenge in the middle of a campaign whose statistic is worse,
  and an offer to pensioners or to renters in the last year before the election (one a term).
  What each answer does is stated as the events' answers are (`events_<q>_party_<k>`,
  `_capital_<k>`, `_chance_<k>`), so the sheet and the month's report read them the same way.

The sizes are judgements; tests/test_opposition.py holds what they do over many games.
"""

from __future__ import annotations

import argparse
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# Each party's leader (invented, as the ministers are), by bloc. The Northern Ireland parties and
# the others are not one party each and have none.
LEADERS = [
    ("centre_left", "Rachel Thorne"),
    ("centre_right", "Edward Hale"),
    ("liberal", "Imogen Shaw"),
    ("populist_right", "Craig Dunmore"),
    ("green", "Maya Ellison"),
    ("scottish_nationalist", "Fraser Lennox"),
    ("welsh_nationalist", "Rhian Morgan"),
]

# The subjects: (key, words on the pennant and the card, the statistic's row in the model, how it
# is read here, worse when it is higher (+1) or lower (-1), one step of change, and whether a step
# is a share of the value at the election (True) or an amount (False), the board's statistic).
SUBJECTS = [
    ("waiting_list", "NHS waiting list", "waiting_list", "1.0 * waiting_list", 1, 0.05, True, "waiting_list"),
    ("crime", "Crime", "crime_incidents", "crime_incidents", 1, 0.03, True, "crime_incidents"),
    ("cost_of_living", "Cost of living", "consumer_inflation_annual", "consumer_inflation_annual", 1, 0.01, False,
     "consumer_inflation_annual"),
    ("borrowing", "Borrowing", "borrowing_to_gdp",
     "select(borrowing_smoothed < -0.5, borrowing_to_gdp, borrowing_smoothed)", 1, 0.01, False, "budget_balance"),
    ("net_migration", "Net migration", "net_migration_annual", "net_migration_annual", 1, 0.1, True,
     "net_migration_annual"),
    ("homes_built", "Homes built", "homes_built", "homes_built", -1, 0.08, True, "homes_built"),
    ("unemployment", "Unemployment", "unemployment_rate", "unemployment_rate", 1, 0.005, False, "unemployment_rate"),
    ("tax", "Tax burden", "tax_burden", "tax_burden", 1, 0.004, False, "tax_burden"),
]

# Stage S39 pass 2: a subject in a sentence, where its label will not do ("the cost of living").
# The client names it in the leader's attack, from the campaign's doc.
ABOUT = {"waiting_list": "the NHS waiting list", "cost_of_living": "the cost of living", "tax": "the tax burden"}

# The rules' sizes (judgements; tests/test_opposition.py measures what they give).
PARAMS = [
    ("first_month", "int", 3, "The month (months_elapsed) in which the first campaign is picked; it runs from the next"),
    ("least", "int", 6, "The fewest months a campaign runs"),
    ("most", "int", 9, "The most months a campaign runs"),
    ("pause", "int", 3, "Months with no campaign after a scandal hits the opposition's party or after an election"),
    ("pick_floor", "real", 0.4, "Each subject's weight in the pick"),
    ("pick_weight", "real", 2.0, "The weight a subject gains for each step its statistic has got worse since the election, up to three"),
    ("loss_rate", "real", 0.25, "Points of approval a campaign costs in a month while its statistic stands a full step worse"),
    ("gain_rate", "real", 0.15, "Points of approval a campaign gains you in a month while its statistic stands a full step better"),
    ("loss_most", "real", 2.5, "The most points of approval one campaign can cost"),
    ("gain_most", "real", 1.0, "The most points of approval one campaign can gain you"),
    ("fade", "int", 6, "Months over which what a campaign moved fades after it ends"),
    ("challenge_pull", "real", 6.0, "The weight of the leader's challenge in the events' deck, in the middle of a campaign"),
    ("offer_pull", "real", 1.5, "The weight of each offer in the events' deck, in the last year before the election"),
    ("force_subject", "int", 0, "For the checks: the subject (from 1) of the next campaign picked, whatever the weights; 0 for none"),
]

# The leader's challenge, and the two offers: each (name, label, doc, weight, plate, options,
# subject shared with another question or None, months before it may come again or None).
# An option: (name, label, doc, effects, months, party, capital, chance), as in tools/uk/events.py.
UNTIL_ELECTION = "months_since_election > {age}"
QUESTIONS = [
    {"name": "opposition_challenge", "label": "The opposition attacks",
     "doc": "At Prime Minister's Questions the Leader of the Opposition attacks your record. The clip leads the news",
     "weight": "select(player_governs and opposition_on and opposition_age >= 3 and opposition_age <= 5 and opposition_score > 0.0, opposition_challenge_pull, 0.0)",
     "again": 30, "subject": None, "chance": True,
     "plate": {"icon": "megaphone", "tone": "brick", "beside": ["parliament", "parliament"]},
     "options": [
         ("money", "Announce money for it",
          "Public purchases are 0.6% higher for a year, about £2bn. You win back half a point of approval, and the campaign costs you half as much for the rest of its run",
          {"procurement": "round({base} * 1.006)",
           "opposition_bite": "select(opposition_months >= {age}, {base} * 0.5, {base})",
           "opposition_answer": "{base} + select({age} == 0, 0.5, 0.0)"}, 12, 0.0, 0.0, None),
         ("attack", "Attack their record",
          "The members cheer. If it works you win back a point of approval. If it backfires you lose a point",
          {"opposition_answer": "{base} + select({age} == 0, select(opposition_challenge_lost, -1.0, 1.0), 0.0)"},
          None, 4.0, 8.0, 0.0),
         ("quiet", "Say nothing", "The campaign goes on at full force", {}, None, 0.0, 0.0, None)]},
    {"name": "opposition_offer_pensions", "label": "The opposition's offer to pensioners",
     "doc": "The Leader of the Opposition promises to raise the state pension faster than prices every year. Pensioners like it",
     "weight": "select(player_governs and months_to_election <= 12 and months_to_election > 2, opposition_offer_pull * select(opposition_party == 1 or opposition_party == 3, 1.5, 1.0), 0.0)",
     "again": None, "subject": "opposition_offer", "chance": False,
     "plate": {"icon": "pensioner", "tone": "brick", "beside": ["pensions", "pensions"]},
     "options": [
         ("match", "Match the offer", "Benefits are 1% higher for good, about £3bn a year", {"benefits": "round({base} * 1.01)"},
          None, 0.0, 0.0, None),
         ("attack", "Say it cannot be paid for",
          "Voters of 65 and over think a little less of the government until the election",
          {"government_standing": "{base} - select(" + UNTIL_ELECTION + " and type_age == 4, 0.015, 0.0)"}, None, 0.0, 10.0, None),
         ("ignore", "Ignore it", "Voters of 65 and over think less of the government until the election",
          {"government_standing": "{base} - select(" + UNTIL_ELECTION + " and type_age == 4, 0.03, 0.0)"}, None, 0.0, 0.0, None)]},
    {"name": "opposition_offer_rents", "label": "The opposition's offer to renters",
     "doc": "The Leader of the Opposition promises 100,000 more social homes a year and a cap on rent rises. Young renters like it",
     "weight": "select(player_governs and months_to_election <= 12 and months_to_election > 2, opposition_offer_pull * select(opposition_party == 2 or opposition_party == 4, 1.5, 1.0), 0.0)",
     "again": None, "subject": "opposition_offer", "chance": False,
     "plate": {"icon": "rents", "tone": "brick", "beside": ["social-housing", "social-housing"]},
     "options": [
         ("match", "Match the offer", "Public investment is 2% higher for good, about £2.8bn a year. 5% more homes are built",
          {"public_investment": "round({base} * 1.02)", "homes_built": "{base} * 1.05"}, None, 0.0, 0.0, None),
         ("attack", "Say it cannot be paid for",
          "Voters under 35 think a little less of the government until the election",
          {"government_standing": "{base} - select(" + UNTIL_ELECTION + " and type_age <= 1, 0.015, 0.0)"}, None, 0.0, 10.0, None),
         ("ignore", "Ignore it", "Voters under 35 think less of the government until the election",
          {"government_standing": "{base} - select(" + UNTIL_ELECTION + " and type_age <= 1, 0.03, 0.0)"}, None, 0.0, 0.0, None)]},
]

HEAD = '''# The opposition acts (stage S39). GENERATED by tools/uk/opposition.py; do not edit.
#
# A mod of the UK model, added by the game when the scenario's [play.opposition] names it, after the
# cabinet, the party's base and the events. The largest party that does not govern has a leader and
# always runs a campaign on one subject, which moves your approval by how that subject's statistic
# stands. tools/uk/opposition.py says each rule.
'''


def number(x: float) -> str:
    return repr(float(x) + 0.0) if x != 0 else "0.0"


def chain(cases: list[str], var: str, otherwise: str = "0.0") -> str:
    """A formula that is the k-th case where `var` is k (from 1), else `otherwise`."""
    out = otherwise
    for k in range(len(cases), 0, -1):
        out = f"select({var} == {k}, {cases[k - 1]}, {out})"
    return out


def element(out_dir: Path, name: str) -> dict:
    """The model's own declaration of `name` (a var or a state), from the files in out_dir."""
    for path in sorted(out_dir.glob("*.toml")):
        doc = tomllib.loads(path.read_text(encoding="utf-8"))
        for kind in ("var", "state"):
            if name in doc.get(kind, {}):
                return doc[kind][name]
    raise SystemExit(f"opposition: the model has no {name}")


def worse(level: str, base: str, sign: int, scale: float) -> str:
    """How many steps worse the level `level` stands than the level `base` (below nought: better)."""
    return f"{sign}.0 * ({level} - {base}) / {number(scale)}"


def events_count(out_dir: Path) -> int:
    """How many questions the events' deck has before these (events_force numbers them from 1)."""
    import events  # noqa: E402  (tools/uk is on the path when run from calibrate)
    del out_dir
    return len(events.QUESTIONS)


def write(out_dir: Path) -> tuple[str, str]:
    """The text of the mod's mod.toml and opposition.toml."""
    lines = [HEAD]

    def add(kind: str, name: str, **spec) -> None:
        lines.append(f"[{kind}.{name}]")
        for k, v in spec.items():
            if v is None:
                continue
            if isinstance(v, bool):
                v = "true" if v else "false"
            elif isinstance(v, str):
                v = '"' + v.replace('"', '\\"') + '"'
            elif isinstance(v, float):
                v = repr(v)
            elif isinstance(v, list):
                v = "[" + ", ".join('"' + x + '"' for x in v) + "]"
            lines.append(f"{k} = {v}")
        lines.append("")

    def var(name, ty, expr, doc=None, label=None, dims=None, plain=None, unit="1"):
        add("var", name, label=label, doc=doc, type=ty, unit=unit, plain=plain, phase="politics", dims=dims, expr=expr)

    def state(name, ty, initial, nxt, doc=None, dims=None, unit="1"):
        add("state", name, doc=doc, type=ty, unit=unit, phase="politics", dims=dims, initial=initial, next=nxt)

    add("dim", "opposition_leader", doc="Each party's leader: the members are the parties, the labels the leaders' names",
        members=[b for b, _ in LEADERS], labels=[n for _, n in LEADERS])
    add("dim", "opposition_topic", doc="The subjects a campaign may be on",
        members=["on_" + s[0] for s in SUBJECTS], labels=[s[1] for s in SUBJECTS])
    lines.append("[stream.opposition_pick]\n\n[stream.opposition_length_draw]\n\n[stream.opposition_challenge_luck]\n")

    lines.append("# ---------------------------------------------------------------- the sizes\n")
    for name, ty, value, doc in PARAMS:
        add("param", f"opposition_{name}", doc=doc, type=ty, unit="1", value=value)

    # ------------------------------------------------------------------ the leader
    lines.append("# ---------------------------------------------------------------- the leader\n")
    ranked = ("coord(bloc) < 7 and not governing and sum(select(coord(rival) < 7 and not governing[bloc: coord(rival)]"
              " and (seats[bloc: coord(rival)] > seats or seats[bloc: coord(rival)] == seats and coord(rival) < coord(bloc)), 1, 0), rival) == 0")
    var("opposition_largest", "bool", ranked, dims=["bloc"],
        doc="Whether the party is the largest with seats that does not govern (the Northern Ireland parties and the others aside)")
    var("opposition_party", "int", "sum(select(opposition_largest, coord(bloc), 0), bloc)", label="The opposition",
        doc="The opposition's party: its place in the list of parties, from 0")
    var("opposition_any", "bool", "sum(select(opposition_largest, 1, 0), bloc) > 0", doc="Whether a party is in opposition")
    var("opposition_leaders", "int", "coord(opposition_leader)", dims=["opposition_leader"],
        doc="Each leader's party, by its place in the list of parties (the names are the dimension's labels)")
    var("opposition_hit", "bool", "opposition_any and scandal_strikes[bloc: opposition_party]",
        doc="Whether a scandal hits the opposition's party this month")

    # ------------------------------------------------------------------ the statistics
    lines.append("# ---------------------------------------------------------------- the subjects' statistics\n")
    state("opposition_begun", "bool", False, "true", doc="Whether a month has been run")
    for k, (key, label, row, expr, sign, scale, share, _) in enumerate(SUBJECTS, 1):
        e = element(out_dir, row)
        unit = e.get("unit", "1")
        var(f"opposition_value_{key}", "real", expr, label=label, unit=unit, doc=f"{label} now, as the campaign reads it")
        state(f"opposition_election_{key}", "real", 0.0,
              f"select(not opposition_begun or election_now, opposition_value_{key}, opposition_election_{key})", unit=unit,
              doc=f"{label} at the last election (the first month for the first term)")
        var(f"opposition_base_{key}", "real", f"select(opposition_begun, opposition_election_{key}, opposition_value_{key})",
            label=label, unit=unit, doc=f"{label} at the last election")
        # A level without a unit: the statistic over its value at the election, or the statistic itself
        # where a step is an amount (those are shares already).
        var(f"opposition_level_{key}", "real",
            f"safe_div(opposition_value_{key}, opposition_base_{key}, 1.0)" if share else f"opposition_value_{key}",
            doc="The statistic as the campaign measures it: over its value at the election, or as it is")
        var(f"opposition_worse_{key}", "real", worse(f"opposition_level_{key}", "1.0" if share else f"opposition_base_{key}", sign, scale),
            doc="How many steps worse the statistic stands than at the last election (below nought: better)")

    # ------------------------------------------------------------------ the campaign
    lines.append("# ---------------------------------------------------------------- the campaign\n")
    n = len(SUBJECTS)
    state("opposition_subject", "int", 0, "opposition_subject_new", doc="The campaign's subject (from 1), 0 for none")
    state("opposition_last", "int", 0, "select(opposition_ends, opposition_subject, opposition_last)",
          doc="The subject of the campaign before, 0 for none")
    state("opposition_months", "int", 0, "select(opposition_starts, 0, select(opposition_on and not opposition_ends, opposition_age, 0))",
          doc="The months the campaign has run")
    state("opposition_length", "int", 0, "opposition_length_new", doc="The months the campaign runs")
    state("opposition_wait", "int", 0,
          "select(opposition_hit or election_now, opposition_pause, max(opposition_wait - 1, 0))",
          doc="Months to wait before a campaign may start (a campaign is picked when it is 1 or less)")
    state("opposition_count", "int", 0, "opposition_count + select(opposition_starts, 1, 0)", doc="How many campaigns have started")
    var("opposition_on", "bool", "opposition_subject > 0", doc="Whether a campaign runs this month")
    var("opposition_age", "int", "select(opposition_on, opposition_months + 1, 0)", doc="The months the campaign has run, this one too")
    var("opposition_ends", "bool",
        "opposition_on and (opposition_age >= opposition_length or opposition_hit or election_now or not player_governs)",
        doc="Whether the campaign ends this month")
    var("opposition_can_start", "bool",
        "player_governs and opposition_any and not election_now and not opposition_hit and months_elapsed >= opposition_first_month and opposition_wait <= 1",
        doc="Whether a campaign may be picked this month")
    var("opposition_starts", "bool", "opposition_can_start and (not opposition_on or opposition_ends)",
        doc="Whether a new campaign is picked this month (it runs from the next)")
    var("opposition_shut", "int", "select(opposition_on, opposition_subject, opposition_last)",
        doc="The subject that may not be picked: the campaign just run")
    cum = "0.0"
    for k, (key, *_rest) in enumerate(SUBJECTS, 1):
        var(f"opposition_weight_{key}", "real",
            f"select(opposition_shut == {k}, 0.0, opposition_pick_floor + opposition_pick_weight * clamp(opposition_worse_{key}, 0.0, 3.0))",
            doc="How likely the subject is to be picked, against the others")
        var(f"opposition_from_{key}", "real", cum, doc="Where its share of the draw begins")
        cum = f"opposition_from_{key} + opposition_weight_{key}"
    var("opposition_total", "real", cum, doc="The subjects' weights added up")
    var("opposition_draw", "real", "rand(opposition_pick) * opposition_total", doc="Where the draw falls among the weights")
    drawn = "0"
    for k, (key, *_rest) in reversed(list(enumerate(SUBJECTS, 1))):
        drawn = (f"select(opposition_weight_{key} > 0.0 and opposition_draw >= opposition_from_{key}"
                 f" and opposition_draw < opposition_from_{key} + opposition_weight_{key}, {k}, {drawn})")
    var("opposition_picked", "int", f"select(opposition_force_subject > 0, opposition_force_subject, {drawn})",
        doc="The subject the draw picks")
    var("opposition_subject_new", "int",
        "select(opposition_starts, opposition_picked, select(opposition_ends, 0, opposition_subject))", label="Campaign",
        doc="The campaign's subject from next month (from 1), 0 for none")
    var("opposition_length_new", "int",
        "select(opposition_starts, opposition_least + floor((opposition_most - opposition_least + 1) * rand(opposition_length_draw)), opposition_length)",
        doc="The months the campaign from next month runs")
    values = [f"opposition_level_{s[0]}" for s in SUBJECTS]
    state("opposition_began", "real", 0.0,
          f"select(opposition_starts, {chain(values, 'opposition_picked')}, opposition_began)",
          doc="The campaign's statistic when it began, as its level")
    var("opposition_months_left", "int",
        "select(opposition_subject_new > 0, opposition_length_new - select(opposition_starts, 0, opposition_age), 0)",
        doc="The months the campaign from next month has left, next month too")

    # ------------------------------------------------------------------ what it does
    lines.append("# ---------------------------------------------------------------- what the campaign does\n")
    since_began = chain([worse(f"opposition_level_{s[0]}", "opposition_began", s[4], s[5]) for s in SUBJECTS], "opposition_subject")
    since_election = chain([f"opposition_worse_{s[0]}" for s in SUBJECTS], "opposition_subject")
    var("opposition_score", "real", f"clamp(0.5 * ({since_began}) + 0.5 * ({since_election}), -1.0, 1.0)",
        doc="How the campaign's statistic stands, half against when the campaign began and half against the last election, in steps (worse above nought)")
    var("opposition_bite", "real", "1.0", doc="What the campaign costs a month, times its usual cost (an answer may lessen it)")
    var("opposition_answer", "real", "0.0", doc="Points of approval an answer moves the campaign's figure by at once")
    var("opposition_step", "real",
        "select(opposition_on and governing[bloc: centre_left], select(opposition_score > 0.0, -opposition_loss_rate * opposition_bite * opposition_score, -opposition_gain_rate * opposition_score), 0.0)",
        doc="The points of approval the campaign moves this month")
    state("opposition_moved", "real", 0.0, "select(opposition_ends or not opposition_on, 0.0, opposition_moved_new)",
          doc="The points of approval the campaign has moved")
    var("opposition_moved_new", "real",
        "select(opposition_on, clamp(opposition_moved + opposition_step + opposition_answer, -opposition_loss_most, opposition_gain_most), 0.0)",
        label="Approval moved", doc="The points of approval the campaign has moved, this month too")
    var("opposition_shown_moved", "real", "select(opposition_starts, 0.0, opposition_moved_new)", label="Approval so far",
        doc="The points of approval the campaign from next month has moved so far", plain=True)
    state("opposition_past", "real", 0.0, "select(opposition_ends, opposition_fading + opposition_moved_new, opposition_fading)",
          doc="What campaigns that have ended moved, still fading")
    state("opposition_past_step", "real", 0.0,
          "select(opposition_ends, abs(opposition_fading + opposition_moved_new) / opposition_fade, opposition_past_step)",
          doc="How much of that fades each month")
    var("opposition_fading", "real",
        "select(opposition_past > 0.0, max(opposition_past - opposition_past_step, 0.0), min(opposition_past + opposition_past_step, 0.0))",
        doc="What ended campaigns moved, faded by this month")
    var("opposition_points", "real", "select(governing[bloc: centre_left], select(opposition_on, opposition_moved_new, 0.0) + opposition_fading, 0.0)",
        label="Opposition campaign", doc="The points of approval the campaigns move this month, ended ones fading", plain=True)
    own_slope = "sum(own_slope_own, voter_type)"
    state("opposition_slope", "real", 0.2, f"max({own_slope}, 0.05)",
          doc="How fast your approval moved with your party's utility last month")
    var("opposition_effect", "real", "opposition_points / 100.0 / opposition_slope",
        doc="What the campaigns add to your party's utility")
    var("opposition_approval", "real", "sum(opposition_effect * own_slope_own, voter_type)", label="Opposition campaign",
        doc="What this term of the vote does to your party's approval now, against the first month: a share of likely voters")

    # ------------------------------------------------------------------ the situations
    lines.append("# ---------------------------------------------------------------- the pennants\n")
    for k, (key, label, *_rest) in enumerate(SUBJECTS, 1):
        add("situation", f"opposition_{key}", label=f"Opposition campaign: {label}",
            doc=f"The opposition campaigns on {ABOUT.get(key, label.lower())}",
            start=f"opposition_subject_new == {k}", end=f"opposition_subject_new != {k}")

    # ------------------------------------------------------------------ the questions
    lines.append("# ---------------------------------------------------------------- the questions, in the events' deck\n")
    first = events_count(out_dir)
    import events  # noqa: E402
    last = f"events_{events.QUESTIONS[-1]['name']}"
    cum = f"{last}_from + {last}_weight"
    party_terms, capital_terms = [], []
    dilemmas = []
    subjects = {}
    for i, q in enumerate(QUESTIONS, first + 1):
        n = q["name"]
        opts = q["options"]
        again = q["again"]
        guard = f"({n}_choice == 0" + ("" if again is None else f" or {n}_age + 1 >= {again}") + ")"
        if q["subject"]:
            subjects.setdefault(q["subject"], []).append((i, n))
            guard += f" and {q['subject']}_put == 0"
        var(f"{n}_weight", "real", f"select(not {n}_open and {guard}, max({q['weight']}, 0.0), 0.0)",
            doc=f"How likely the deck is to put the question {q['label']}, against the others; nought when it cannot")
        var(f"{n}_from", "real", cum, doc="Where its share of the draw begins")
        cum = f"{n}_from + {n}_weight"
        guard_open = f"not {n}_open and {guard}"
        var(f"{n}_starts", "bool",
            f"select(events_force > 0, events_force == {i} and {guard_open}, events_fire and {n}_weight > 0.0 and events_pick >= {n}_from and events_pick < {n}_from + {n}_weight)",
            doc="Whether the question is put next month")
        now = f"{n}_age == 0"

        def stated(kind: str, label: str, values: list[float]):
            for k, v in enumerate(values, 1):
                var(f"{n}_{kind}_{k}", "real", number(v), label=label, plain=True, doc=f"What the answer {opts[k - 1][1]} does to it")
            var(f"{n}_{kind}_done", "real", f"select({now}, {chain([number(v) for v in values], f'{n}_choice')}, 0.0)",
                label=label, plain=True, doc="What the answer given this month did to it")

        if any(o[5] for o in opts):
            stated("party", "Party", [o[5] for o in opts])
            party_terms.append(f"{n}_party_done")
        if any(o[6] for o in opts):
            stated("capital", "Political capital", [-o[6] for o in opts])
            capital_terms.append(f"{n}_capital_done")
        if q["chance"]:
            var(f"{n}_odds_now", "real", "clamp(0.3 + 2.0 * (0.34 - own_support), 0.15, 0.6)",
                doc="The chance it goes wrong, at your party's approval now")
            state(f"{n}_odds", "real", 0.0, f"{n}_odds_now", doc="That chance as last month ended, which the answer meets")
            for k, o in enumerate(opts, 1):
                expr = "0.0" if o[7] is None else f"clamp({number(o[7])} + {n}_odds_now, 0.0, 1.0)"
                var(f"{n}_chance_{k}", "real", expr, label="Risk", doc=f"The chance it backfires with the answer {o[1]}")
            used = chain(["0.0" if o[7] is None else f"clamp({number(o[7])} + {n}_odds, 0.0, 1.0)" for o in opts], f"{n}_choice")
            var(f"{n}_chance_done", "real", f"select({now}, {used}, 0.0)", label="Risk",
                doc="The chance the answer given this month met")
            var(f"{n}_lost", "bool", f"{now} and {n}_choice > 0 and rand({n}_luck) < {n}_chance_done and not look_ahead", label="It backfired",
                doc="Whether it backfired this month")
        dilemma = [f"[dilemma.{n}]", f'label = "{q["label"]}"', f'doc = "{q["doc"]}"', f'start = "{n}_starts"']
        if again is not None:
            dilemma.append(f"again_after = {again}")
        dilemma.append("")
        for name, label, doc, effect, months, *_ in opts:
            dilemma += [f"[[dilemma.{n}.option]]", f'name = "{name}"', f'label = "{label}"', f'doc = "{doc}"']
            if months:
                dilemma.append(f"months = {months}")
            if effect:
                parts = [f'{t} = "{f.replace("{age}", f"{n}_age")}"' for t, f in effect.items()]
                dilemma.append("effect = { " + ", ".join(parts) + " }")
            dilemma.append("")
        dilemmas += dilemma
    for subject, members in sorted(subjects.items()):
        which = "0"
        for i, n in reversed(members):
            which = f"select({n}_starts, {i}, {which})"
        state(f"{subject}_put", "int", 0, f"select(election_now, 0, select({which} > 0, {which}, {subject}_put))",
              doc="The question of this subject put this term, by its number from 1; 0 for none")
    lines.append("# ---------------------------------------------------------------- the questions\n")
    lines += dilemmas

    # ------------------------------------------------------------------ into the model
    lines.append("# ---------------------------------------------------------------- into the model\n")
    lines.append("# Your party's utility carries the campaigns (a term of its own, as the pledges are).")
    lines.append('[patch.var.utility]\nexpr = "{base} + select(coord(option) == 0, opposition_effect, 0.0)"\n')
    lines.append("# The deck draws these questions after its own: the draw's total grows by their weights.")
    lines.append(f'[patch.var.events_total]\nexpr = "{{base}} + {" + ".join(f"{q['name']}_weight" for q in QUESTIONS)}"\n')
    lines.append('[patch.var.events_party_now]\nexpr = "{base} + ' + " + ".join(party_terms) + '"\n')
    lines.append('[patch.var.events_capital_now]\nexpr = "{base} + ' + " + ".join(capital_terms) + '"\n')
    text = "\n".join(lines).rstrip() + "\n"
    mod = ('# The opposition acts (stage S39). GENERATED by tools/uk/opposition.py; do not edit.\n'
           '[mod]\nid = "opposition"\nname = "The opposition"\nversion = "1.0"\nmodel = "uk"\n'
           'description = "A Leader of the Opposition who campaigns on one subject at a time, and their questions."\n'
           'files = ["opposition.toml"]\n')
    return mod, text


def plates() -> dict:
    """Each question's plate, for the scenario's [play.plates]."""
    return {q["name"]: q["plate"] for q in QUESTIONS}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--out", type=Path, default=ROOT / "models" / "uk")
    args = parser.parse_args()
    mod, text = write(args.out)
    (args.out / "opposition").mkdir(parents=True, exist_ok=True)
    (args.out / "opposition" / "mod.toml").write_text(mod, encoding="utf-8", newline="\n")
    (args.out / "opposition" / "opposition.toml").write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    import sys
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    main()
