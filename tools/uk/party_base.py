"""The party's base (stage S36): the groups that stand behind each party, each party's place on
the beliefs, and your own party's standing with you.

    python tools/uk/party_base.py [--out models/uk]      (normally run by tools/uk/calibrate.py)

Writes models/uk/party/mod.toml and party.toml (generated; do not edit). It is a mod of the UK
model that the game adds when the scenario's `[play.party]` names it, after the cabinet, which it
needs. A run without it is the model as it was, so the recorded runs keep their hashes.

The rules, with the sizes in PARAMS:

- Base groups. Each party has two or three of the model's groups behind it (BASES). The choice
  follows the model's own vote by group in the first month: each group is one where the party's
  share is above its national share (the ratio is given beside each; tests/test_party_base.py
  holds it).
- Places. Each party stands at a fixed place on each of the four stances (stance_state,
  stance_order, stance_green, stance_nation; models/uk/beliefs.toml), in the stances' unit: clear
  moves of policy from the 2024 laws (PLACES).
- Standing. Your party's standing with you, 0 to 100, starts at `party_level`, give or take
  `party_spread`, drawn from the game's seed. Each month it moves `party_pace` of the way to where
  the party's mood puts it:
      level + party_approval_weight * (2 * change in your base groups' approval
                                       + change in your party's poll rating)      (points)
            - party_away_weight * how far your laws now stand further from the party's places
              than the 2024 laws did (clear moves, summed over the four stances; at most
              `party_toward_most` counted the other way)
  A month's move of the laws away also costs `party_jolt` a clear move at once (and a move back
  gives it back). A minister who resigns costs `party_resign_cost`. All of that together moves
  standing at most `party_month_most` in a month; each cause is scaled down alike, and the game's
  report names the largest (the `party_part_*` results). The answers to a challenge come on top.
- Rebels. A bill that moves a stance away from your party's place loses some of your own MPs to
  the noes: `party_rebels_per_move` for each clear move away, which is `party_rebel_most` times
  how far standing is below `party_rebel_from`, as a share of it. The engine counts them in the
  vote (a lever's `rebels`, docs/spec/06-model-format-1.md), so a bill can fail on them. At most
  `party_rebel_share` of your party's MPs rebel on one bill (the lever's `rebels_most`): the
  largest real rebellions are about a third of a party.
- Money. Political capital earned each month (before the cabinet's costs) is `party_funds_most`
  more or less, in full when your base groups' approval has risen or fallen `party_funds_full`
  points since the game began, in part below that.
- A challenge. Standing below `party_line` is a warning; after `party_warning` months below it the
  party puts a question (the dilemma party_challenge), which comes again no sooner than a year
  later. Its answers: give the unions a pay rise (public pay up `party_pay_rise` for good, and
  standing up `party_pay_relief`); face the vote (lose it with the chance
  `party_challenge_odds`, which follows standing, and you leave office; win it and standing rises
  `party_vote_relief`); or buy off the rebels (`party_buy_capital` of political capital, and
  standing up `party_buy_relief`).
"""

from __future__ import annotations

import argparse
import re
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# The player's party (the model's first bloc, whose voting intention is own_support).
PLAYER = "centre_left"

# The four stances (beliefs.toml), with the dimension's labels as the scenario's [play] labels
# name them.
STANCES = [("state", "stance_state", "State or market"), ("order", "stance_order", "Liberty or order"),
           ("green", "stance_green", "Green"), ("nation", "stance_nation", "The nation")]

# Each party's base groups. Beside each, the party's share of the group's likely voters over its
# national share, in the model's first month (January 2025, seed 2025), from `choice` and
# `group_member`; above 1 means the group leans to the party.
BASES = {
    "centre_left": ["trade_unionists", "public_sector"],              # 1.12, 1.15
    "centre_right": ["pensioner", "home_owners", "capitalists"],      # 1.61, 1.09, 1.09
    "liberal": ["south", "liberals"],                                 # 1.65, 1.04
    "populist_right": ["patriots", "pensioner"],                      # 1.13, 1.19
    "green": ["young", "environmentalists", "renters"],               # 2.19, 1.20, 1.35
    "scottish_nationalist": ["scotland", "public_sector"],            # 12.3, 1.27
    "welsh_nationalist": ["wales", "farmers"],                        # 23.0, 2.40
    "northern_ireland": ["northern_ireland", "farmers"],              # 39.0, 2.87
    "other": ["london", "north"],                                     # 1.90, 1.40
}

# Each party's place on the four stances (state, order, green, nation), in clear moves from the
# 2024 laws. State or market: five times the party's place on the model's left-right axis
# (politics/positions.csv, which the vote in the Commons reads), with the sign turned, so the
# centre-left at -0.4 stands two clear moves towards the state. The other three are judgements
# from the parties' 2024 manifestos: the centre-left a little towards order (more police) and
# greener (clean power by 2030); the centre-right towards order and the nation, a little less
# green; the liberals towards liberty and green, and away from the nation (rejoin the single
# market); the populist right furthest towards order and the nation and least green; the greens
# the greenest and towards liberty; the nationalists greener and towards liberty.
PLACES = {
    "centre_left": (2.0, 0.5, 1.5, 0.0),
    "centre_right": (-2.0, 1.5, -0.5, 1.0),
    "liberal": (0.5, -1.5, 2.0, -1.5),
    "populist_right": (-4.0, 2.5, -3.0, 3.0),
    "green": (3.5, -2.0, 4.0, -2.0),
    "scottish_nationalist": (2.5, -0.5, 1.5, -1.0),
    "welsh_nationalist": (2.5, -0.5, 1.5, -0.5),
    "northern_ireland": (0.0, 1.0, 0.0, 0.5),
    "other": (0.0, 0.0, 0.0, 0.0),
}

# Stage S43.2: the 2017 model's places. State or market is five times the party's place on the
# left-right axis of 2017 (tools/uk/voters.py, POLITICS_2017), with the sign turned: Labour at -0.6
# stands three clear moves towards the state, the DUP at 0.5 two and a half towards the market. The
# other three stances are 2024's judgements until the wings come (docs/S43-PLAN.md, S43.5).
PLACES_2017 = dict(PLACES, centre_left=(3.0, 0.5, 1.5, 0.0), green=(4.0, -2.0, 4.0, -2.0),
                   scottish_nationalist=(3.5, -0.5, 1.5, -1.0), welsh_nationalist=(3.5, -0.5, 1.5, -0.5),
                   northern_ireland=(-2.5, 1.5, -0.5, 1.5))

# The rules' sizes (judgements; tests/test_party_base.py holds what they do over a term).
PARAMS = [
    ("level", "real", 70.0, "Your party's own level of standing with you, which it drifts back to"),
    ("spread", "real", 5.0, "How far standing may start from its level, drawn when the game starts"),
    ("pace", "real", 0.15, "The share of the way to where the party's mood puts it that standing goes each month"),
    ("approval_weight", "real", 1.0, "Standing for each point of approval gained or lost since the game began (a core constituency group's counts twice)"),
    ("away_weight", "real", 9.0, "Standing lost for each clear move your laws stand further from the party's places than the 2024 laws"),
    ("toward_most", "real", 2.0, "The most clear moves towards the party's places that count for standing"),
    ("jolt", "real", 3.0, "Standing lost at once for each clear move away from the party's places in a month"),
    ("resign_cost", "real", 5.0, "Standing lost when a minister resigns"),
    ("month_most", "real", 15.0, "The most standing can move in a month, up or down, before the answers to a challenge"),
    ("line", "real", 30.0, "Below this standing the party warns of a challenge"),
    ("warning", "int", 3, "Months below the line before the party challenges you"),
    ("rebel_from", "real", 80.0, "Below this standing your MPs rebel on bills that move away from the party's places"),
    ("rebel_most", "real", 120.0, "Rebels for each clear move away from the party's places at a standing of 0"),
    ("rebel_share", "real", 0.33, "The most of your party's MPs, as a share, that rebel on one bill"),
    ("funds_most", "real", 0.15, "The most the core constituency's approval adds to or takes from the political capital earned each month, as a share"),
    ("funds_full", "real", 5.0, "Points of approval the core constituency must gain or lose for the whole of that"),
    ("pay_rise", "real", 0.03, "How much more public pay is for good if you give the unions a pay rise"),
    ("pay_relief", "real", 30.0, "Standing gained by giving the unions a pay rise"),
    ("vote_relief", "real", 20.0, "Standing gained by winning a vote on your leadership"),
    ("odds_at_line", "real", 0.15, "The chance of losing a vote on your leadership with standing at the line"),
    ("odds_per_point", "real", 0.01, "How much more likely a loss is for each point of standing below the line"),
    ("odds_least", "real", 0.05, "The least chance of losing a vote on your leadership"),
    ("odds_most", "real", 0.6, "The greatest chance of losing a vote on your leadership"),
    ("buy_capital", "real", 15.0, "Political capital it costs to buy off the rebels"),
    ("buy_relief", "real", 15.0, "Standing gained by buying off the rebels"),
    # Stage S40: capital held and not spent earns less, so that a full store is a choice with a cost.
    ("capital_slow_from", "real", 50.0, "Above this political capital the capital earned each month slows, to none at the most it can hold"),
]

HEAD = '''# Your party's base (stage S36). GENERATED by tools/uk/party_base.py; do not edit.
#
# A mod of the UK model, added by the game when the scenario's [play.party] names it, after the
# cabinet (it reads cabinet_resignations). Each party has base groups and a place on each stance.
# Your party's standing with you moves with your base's approval and with how far your laws stand
# from its places; low standing brings rebels in the Commons (the levers' `rebels`), less
# political capital, and in the end a leadership challenge. tools/uk/party_base.py says each rule
# and its size.
'''


def chain(cases: list[str], dim: str) -> str:
    """A formula over `dim` that is the i-th case at the i-th member."""
    out = cases[-1]
    for i in range(len(cases) - 2, -1, -1):
        out = f"select(coord({dim}) == {i}, {cases[i]}, {out})"
    return out


def num(x: float) -> str:
    """A real number as a formula reads it."""
    text = repr(float(x))
    return f"(0.0 - {text[1:]})" if text.startswith("-") else text


def bills(out_dir: Path) -> list[tuple[str, str, float, float, float]]:
    """Each lever with a leaning that a stance reads: (lever, stance, coefficient, the least and
    the most it can be in steps from its 2024 setting)."""
    model = tomllib.loads((out_dir / "model.toml").read_text(encoding="utf-8"))
    levers: dict = {}
    for name in model["model"]["files"]:
        levers.update(tomllib.loads((out_dir / name).read_text(encoding="utf-8")).get("lever", {}))
    beliefs = tomllib.loads((out_dir / "beliefs.toml").read_text(encoding="utf-8"))
    out = []
    for key, var, _ in STANCES:
        expr = beliefs["var"][var]["expr"]
        for coef, lever in re.findall(r"(-?[\d.]+) \* \((\w+) - stance_base_\w+\) / stance_step_\w+", expr):
            spec = levers.get(lever, {})
            if "leaning" not in spec or "range" not in spec:
                continue  # no bill: the trade barriers
            base = float(beliefs["param"][f"stance_base_{lever}"]["value"])
            step = float(beliefs["param"][f"stance_step_{lever}"]["value"])
            lo, hi = (float(v) for v in spec["range"])
            out.append((lever, key, float(coef), (lo - base) / step, (hi - base) / step))
    return out


def write(out_dir: Path, year: str = "2024") -> tuple[str, str]:
    """The text of the mod's mod.toml and party.toml. Stage S43.2: in the 2017 model the player's
    party is the parameter player_bloc (Labour or the Conservatives), read when the game runs."""
    places = PLACES_2017 if year == "2017" else PLACES
    politics = tomllib.loads((out_dir / "politics.toml").read_text(encoding="utf-8"))
    blocs = politics["dim"]["bloc"]["members"]
    groups = politics["dim"]["group"]["members"]
    if sorted(blocs) != sorted(BASES) or sorted(blocs) != sorted(places):
        raise SystemExit(f"party_base: the blocs are {blocs}")
    for bloc, names in BASES.items():
        for g in names:
            if g not in groups:
                raise SystemExit(f"party_base: {bloc}'s base group {g} is not a group of the model")
    me = blocs.index(PLAYER)
    # Stage S43.2: your party in a formula, the count of its base groups, and the groups that may be
    # in it (one cause each for the report).
    own = "player_bloc" if year == "2017" else PLAYER
    count = "party_base_count" if year == "2017" else f"{len(BASES[PLAYER])}.0"
    # Stage S43.5: in 2017 the wing you lead holds a group in your party's core constituency, added to the
    # party's own when it is not one of them (brexit.WINGS): Remain voters for One Nation and the
    # Moderates, Leave voters for the Brexiteers and the Heartland, the young for the Socialist left.
    wings = {}
    if year == "2017":
        from brexit import WINGS
        wings = {bloc: [w[3] for w in rows] for bloc, rows in WINGS.items()}
        for names in wings.values():
            for g in names:
                if g not in groups:
                    raise SystemExit(f"party_base: the wing's group {g} is not a group of the model")
    possible = (sorted({g for b in ("centre_left", "centre_right") for g in BASES[b]}
                       | {g for names in wings.values() for g in names}, key=groups.index)
                if year == "2017" else BASES[PLAYER])
    lines = [HEAD]

    def add(kind: str, name: str, **spec) -> None:
        lines.append(f"[{kind}.party_{name}]")
        for k, v in spec.items():
            if isinstance(v, bool):
                v = "true" if v else "false"
            elif isinstance(v, str):
                v = '"' + v.replace('"', '\\"') + '"'
            elif isinstance(v, list):
                v = "[" + ", ".join('"' + x + '"' for x in v) + "]"
            lines.append(f"{k} = {v}")
        lines.append("")

    def var(name: str, ty: str, expr: str, doc: str = "", label: str = "", dims: list | None = None,
            plain: bool = False) -> None:
        spec = {}
        if label:
            spec["label"] = label
        if doc:
            spec["doc"] = doc
        spec.update(type=ty, unit="1")
        if plain:
            spec["plain"] = True
        spec["phase"] = "politics"
        if dims:
            spec["dims"] = dims
        spec["expr"] = expr
        add("var", name, **spec)

    add("dim", "stance", members=[s[0] for s in STANCES], labels=[s[2] for s in STANCES])
    lines.append("[stream.party_start]\n")
    lines.append("[stream.party_vote_chance]\n")

    lines.append("# ---------------------------------------------------------------- the rules' sizes\n")
    for name, ty, value, doc in PARAMS:
        if name == "spread" and year == "2017":
            value = 0.0  # Stage S43.5: standing starts at the level, so the start screen's trust figures are the game's
        add("param", name, doc=doc, type=ty, unit="1", value=value)

    lines.append("# ---------------------------------------------------------------- each party's places\n")
    for bloc in blocs:
        for (key, _, label), place in zip(STANCES, places[bloc]):
            add("param", f"place_{bloc}_{key}", doc=f"Where the {bloc} bloc stands on {label}, in clear moves from the 2024 laws",
                type="real", unit="1", value=float(place))
    var("place", "real", chain([chain([f"party_place_{bloc}_{key}" for key, _, _ in STANCES], "party_stance")
                                for bloc in blocs], "bloc"),
        "Where each party stands on each stance, in clear moves from the 2024 laws", "Where the party stands",
        ["bloc", "party_stance"], plain=True)
    var("laws", "real", chain([s[1] for s in STANCES], "party_stance"),
        "Where the government's laws stand on each stance, in clear moves from the 2024 laws", "Where your laws stand",
        ["party_stance"], plain=True)
    lines.append("# Each party's base groups.")
    cases = []
    for bloc in blocs:
        case = " or ".join(f"coord(group) == {groups.index(g)}" for g in BASES[bloc])
        b = blocs.index(bloc)
        added = [(w, g) for w, g in enumerate(wings.get(b, [])) if g not in BASES[bloc]]
        if added:
            case += " or (player_bloc == %d and (%s))" % (b, " or ".join(f"(player_wing == {w} and coord(group) == {groups.index(g)})" for w, g in added))
        cases.append(case)
    for key, _, label in STANCES:  # one dimension each, for the screen: the game reads cells of one
        var(f"place_{key}", "real", chain([f"party_place_{bloc}_{key}" for bloc in blocs], "bloc"),
            f"Where each party stands on {label}, in clear moves from the 2024 laws", dims=["bloc"])
    masks = [sum(1 << i for i, bloc in enumerate(blocs) if g in BASES[bloc]) for g in groups]
    shown = [str(m) for m in masks]
    for b, names in wings.items():  # Stage S43.5: the wing's group, while you lead that wing
        for w, g in enumerate(names):
            i = groups.index(g)
            if not masks[i] & (1 << b):
                shown[i] = f"{shown[i]} + select(player_bloc == {b} and player_wing == {w}, {1 << b}, 0)"
    var("bases", "int", chain(shown, "group"),
        "Whose core constituency each group is in: the sum of 2 to the power of each such party's place in the list of blocs",
        dims=["group"])
    var("player", "int", own if year == "2017" else str(me), "Your party's place in the list of blocs, from 0")
    lines.append("# The rules' sizes the screen shows, as results (a game reads results, not parameters).")
    for name, what in (("line", "The standing below which the party starts the count to a challenge"),
                       ("warning", "The months below the line before the party challenges you"),
                       ("resign_cost", "Standing a minister's resignation takes"),
                       ("pay_relief", "Standing the pay rise gives"),
                       ("vote_relief", "Standing a won vote gives"),
                       ("buy_relief", "Standing buying off the rebels gives"),
                       ("buy_capital", "Political capital buying off the rebels costs"),
                       ("month_most", "The most standing moves in a month before the answers to a challenge")):
        var(f"shown_{name}", "real", f"1.0 * party_{name}", what)
    add("var", "base", label="Core constituency", doc="Whether each group is part of each party's core constituency", type="bool", unit="1",
        phase="politics", dims=["bloc", "group"], expr=chain([f"({c})" for c in cases], "bloc"))
    if year == "2017":
        var("base_count", "real", f"max(sum(select(party_base[bloc: {own}], 1.0, 0.0), group), 1.0)",
            "The number of groups in your party's core constituency")

    lines.append("# ---------------------------------------------------------------- approval since the start\n")
    # Stage S43.2: a 2017 game opens with the general election, so the start is taken again in the
    # first month of the new government (the third of the run), when approval is of it, and that
    # month counts no change.
    again = " or months_elapsed == 3" if year == "2017" else ""
    add("state", "approval_start", doc="Each group's approval in the first month (-1 until it is known)", type="real",
        unit="1", phase="politics", dims=["group"], initial=-1.0,
        next=f"select(party_approval_start < 0.0{again}, group_approval, party_approval_start)")
    add("state", "support_start", doc="Your party's poll rating in the first month (-1 until it is known)", type="real",
        unit="1", phase="politics", initial=-1.0, next=f"select(party_support_start < 0.0{again}, own_support, party_support_start)")
    var("group_change", "real",
        f"select(party_approval_start < 0.0{again}, 0.0, 100.0 * (group_approval - party_approval_start))",
        "Each group's approval now less in the first month, in points", "Approval since the start", ["group"], plain=True)
    var("base_change", "real",
        f"sum(select(party_base[bloc: {own}], party_group_change, 0.0), group) / {count}",
        "Your core constituency's approval now less in the first month, in points, on average", "Core constituency approval since the start",
        plain=True)
    var("all_change", "real", f"select(party_support_start < 0.0{again}, 0.0, 100.0 * (own_support - party_support_start))",
        "Your party's poll rating now less in the first month, in points", plain=True)

    lines.append("# ---------------------------------------------------------------- your laws against the party's places\n")
    var("mine", "real", "party_place[bloc: player_bloc]" if year == "2017"
        else chain([f"party_place_{PLAYER}_{key}" for key, _, _ in STANCES], "party_stance"),
        "Where your party stands on each stance", dims=["party_stance"])
    var("away", "real", "abs(party_laws - party_mine) - abs(party_mine)",
        "How much further each stance stands from your party's place than the 2024 laws did, in clear moves (below 0: nearer)",
        "Further from the party", ["party_stance"], plain=True)
    var("away_all", "real", "sum(party_away, party_stance)",
        "How much further the laws stand from your party's places than the 2024 laws did, in clear moves, over the four stances",
        "Further from the party", plain=True)
    add("state", "away_was", doc="The laws' distance from your party's places, as it stood last month", type="real",
        unit="1", phase="politics", initial=0.0, next="party_away_all")

    lines.append("# ---------------------------------------------------------------- standing\n")
    add("state", "begun", doc="Whether the party has run a month", type="bool", unit="1", phase="politics",
        initial=False, next="true")
    var("draw", "real", "rand(party_start)", "A draw for where standing starts")
    var("relief", "real", "0.0", "Standing the answers to a challenge give this month", plain=True)
    var("from_approval", "real", "party_approval_weight * (2.0 * party_base_change + party_all_change)",
        "What approval since the start does to where the party's mood puts standing", "From approval", plain=True)
    var("from_laws", "real", "0.0 - party_away_weight * max(party_away_all, 0.0 - party_toward_most)",
        "What the laws' distance from the party's places does to where its mood puts standing", "From your laws", plain=True)
    var("target", "real", "party_level + party_from_approval + party_from_laws",
        "Where the party's mood puts standing: standing moves part of the way there each month", "Where standing is heading",
        plain=True)
    var("jolt_now", "real", "select(party_begun, 0.0 - party_jolt * (party_away_all - party_away_was), 0.0)",
        "What this month's moves of the laws did to standing at once", plain=True)
    add("state", "from_laws_was", doc="What the laws' distance from the party's places did to its mood last month",
        type="real", unit="1", phase="politics", initial=0.0, next="party_from_laws")
    var("resigned", "real", "party_resign_cost * cabinet_resignations", "What ministers' resignations took from standing",
        plain=True)
    lines.append("# What moves standing this month, cause by cause, before the month's cap.")
    var("raw_level", "real", "party_pace * (party_level - party_standing)",
        "The drift back to the party's own level, before the cap")
    var("raw_base", "real",
        f"select(party_base[bloc: {own}], party_pace * party_approval_weight * 2.0 * party_group_change / {count}, 0.0)",
        "What the approval of each group in your core constituency since the start does, before the cap", dims=["group"])
    var("raw_poll", "real", "party_pace * party_approval_weight * party_all_change",
        "What your party's poll rating since the start does, before the cap")
    add("state", "away_was_each", doc="How much further each stance stood from your party's place last month", type="real",
        unit="1", phase="politics", dims=["party_stance"], initial=0.0, next="party_away")
    var("toward_share", "real",
        "select(party_away_all < 0.0 - party_toward_most, party_toward_most / (0.0 - party_away_all), 1.0)",
        "The share of the moves towards the party's places that counts (all of them up to the most)")
    var("raw_laws", "real",
        "0.0 - party_pace * party_away_weight * party_away * party_toward_share - party_jolt * (party_away - party_away_was_each)",
        "What each stance's distance from your party's place does, through the party's mood and at once, before the cap",
        dims=["party_stance"])
    var("raw", "real",
        "party_raw_level + sum(party_raw_base, group) + party_raw_poll + sum(party_raw_laws, party_stance) - party_resigned",
        "What moves standing this month before the cap and before the answers to a challenge")
    var("scale", "real", "select(abs(party_raw) > party_month_most, party_month_most / abs(party_raw), 1.0)",
        "How much of each cause counts this month: all of it unless together they pass the month's cap")
    lines.append("# The causes as they count (0 in the first month, when standing is drawn).")
    var("part_level", "real", "select(party_begun, party_scale * party_raw_level, 0.0)",
        "The drift back to the party's own level this month", "Drift to its level", plain=True)
    glabels = dict(zip(groups, politics["dim"]["group"]["labels"]))
    for g in possible:  # one each, for the report's months (the game reads a series of one)
        var(f"part_base_{g}", "real", f"select(party_begun, party_scale * party_raw_base[group: {g}], 0.0)",
            f"What {glabels[g].lower()}' approval since the start did to standing this month (part of your core constituency)",
            glabels[g], plain=True)
    var("part_poll", "real", "select(party_begun, party_scale * party_raw_poll, 0.0)",
        "What your party's poll rating since the start did to standing this month", "Your poll rating", plain=True)
    for key, _, label in STANCES:
        var(f"part_laws_{key}", "real", f"select(party_begun, party_scale * party_raw_laws[party_stance: {key}], 0.0)",
            f"What your laws' distance from the party's place on {label} did to standing this month", label, plain=True)
    var("part_resigned", "real", "select(party_begun, 0.0 - party_scale * party_resigned, 0.0)",
        "What ministers' resignations did to standing this month", "Resignations", plain=True)
    var("part_relief", "real", "select(party_begun, party_relief, 0.0)",
        "What the answer to a challenge did to standing this month", "Leadership challenge", plain=True)
    var("policy", "real",
        "select(party_begun, clamp(party_raw, 0.0 - party_month_most, party_month_most)"
        " - clamp(party_raw - party_jolt_now - party_pace * (party_from_laws - party_from_laws_was),"
        " 0.0 - party_month_most, party_month_most), 0.0)",
        "What this month's moves of the laws did to standing: at once, and through where the party's mood puts it,"
        " within the month's cap", "Party from your laws this month", plain=True)
    add("state", "standing", label="Party", doc="Your party's standing with you, 0 to 100", type="real", unit="1",
        plain=True, phase="politics", initial=0.0, next="party_standing_new")
    var("standing_new", "real",
        "clamp(select(party_begun, party_standing + party_scale * party_raw + party_relief,"
        " party_level + party_spread * (2.0 * party_draw - 1.0)), 0.0, 100.0)",
        "Your party's standing with you at the end of the month", "Party", plain=True)
    var("move", "real", "select(party_begun, party_standing_new - party_standing, 0.0)",
        "What standing moved this month", "Party this month", plain=True)

    lines.append("# ---------------------------------------------------------------- rebels\n")
    var("rebels_per_move", "real",
        "party_rebel_most * clamp((party_rebel_from - party_standing_new) / party_rebel_from, 0.0, 1.0)",
        "Your MPs who vote against a bill for each clear move it makes away from the party's places", "Rebels a clear move",
        plain=True)
    lever_patches: dict[str, list[str]] = {}
    for lever, key, coef, lo, hi in bills(out_dir):
        stance = dict((k, v) for k, v, _ in STANCES)[key]
        width = hi - lo
        x = f"1.0 * ({lever} - stance_base_{lever}) / stance_step_{lever}"
        var(f"at_{lever}_{key}", "real",
            f"({x} + (party_mine[party_stance: {key}] - {stance}) / {num(coef)} - {num(lo)}) / {num(width)}",
            f"Where {lever} would bring {stance} to your party's place, as a share of its range from its least")
        var(f"rate_{lever}_{key}", "real", f"party_rebels_per_move * {num(abs(coef) * width)}",
            f"Rebels for moving {lever} its whole range away from your party's place on {stance}")
        lever_patches.setdefault(lever, []).append(f'{{ place = "party_at_{lever}_{key}", rate = "party_rate_{lever}_{key}" }}')

    lines.append("# ---------------------------------------------------------------- money\n")
    # Stage S43.11: the rating read on the year's scale, as capital.toml reads it (in 2017 from 28%
    # to 56%: tools/uk/years/2017.toml).
    rating = ("clamp((own_support - 0.28) / 0.28, 0.0, 1.0)" if year == "2017"
              else "clamp((own_support - 0.20) / 0.20, 0.0, 1.0)")
    var("funds", "real",
        "party_funds_most * clamp(party_base_change / party_funds_full, -1.0, 1.0)"
        f" * (capital_monthly + capital_from_support * {rating})",
        "What your core constituency's approval adds to the political capital earned this month (below 0: takes away)",
        "From your core constituency", plain=True)

    # Stage S40: in a careful term capital piled up to the most it can hold and sat there unused.
    # What is earned each month (with your base's part) now slows above `party_capital_slow_from`,
    # to none at the most: capital kept back costs the capital it would have earned.
    var("capital_slowed", "real",
        f"max(capital_monthly + capital_from_support * {rating}"
        " + select(months_since_election <= 12, capital_new_parliament, 0.0) + party_funds, 0.0)"
        " * clamp((political_capital - party_capital_slow_from) / (capital_most - party_capital_slow_from), 0.0, 1.0)",
        "The political capital not earned this month because the government holds near the most it can",
        "Lost near the top", plain=True)

    lines.append("# ---------------------------------------------------------------- a challenge\n")
    add("state", "low", label="Months below the line", doc="The months standing has been below the line, running",
        type="int", unit="1", phase="politics", initial=0,
        next="select(party_standing_new < party_line and not party_answered, party_low + 1, 0)")
    var("months_left", "int",
        "select(party_standing_new < party_line and not party_answered and party_low < party_warning,"
        " max(party_warning - party_low, 1), 0)",
        "For standing below the line, the months after this one before the party challenges you (0 once it has)",
        "Months to a challenge")
    add("var", "due", doc="Whether the party challenges you this month", type="bool", unit="1", phase="politics",
        expr="party_begun and party_low >= party_warning and party_standing < party_line")
    var("challenge_odds", "real",
        "clamp(party_odds_at_line + party_odds_per_point * (party_line - party_standing_new), party_odds_least, party_odds_most)",
        "The chance of losing a vote on your leadership next month", "Chance of losing", plain=True)
    var("odds_now", "real",
        "clamp(party_odds_at_line + party_odds_per_point * (party_line - party_standing), party_odds_least, party_odds_most)",
        "The chance of losing a vote on your leadership held this month")
    var("vote_draw", "real", "rand(party_vote_chance)", "A draw for a vote on your leadership")
    add("var", "answered", doc="Whether the challenge was answered this month", type="bool", unit="1", phase="politics",
        expr="party_challenge_choice > 0 and party_challenge_age == 0")
    add("var", "vote_lost", label="Leadership lost", doc="Whether you lost a vote on your leadership this month",
        type="bool", unit="1", phase="politics",
        expr="party_challenge_choice == 2 and party_challenge_age == 0 and party_vote_draw < party_odds_now and not look_ahead")
    add("state", "ousted", label="Leadership lost", doc="Whether you have lost a vote on your leadership", type="bool",
        unit="1", phase="politics", initial=False, next="party_ousted or party_vote_lost")
    add("var", "out", label="Leadership lost", doc="Whether you have lost a vote on your leadership, this month or before",
        type="bool", unit="1", phase="politics", expr="party_ousted or party_vote_lost")

    lines.append("# ---------------------------------------------------------------- the question\n")
    question = [
        "[dilemma.party_challenge]",
        'label = "Leadership challenge"',
        'doc = "Enough of your own MPs have signed to force a vote on your leadership. The unions and the members want a change of course"',
        'start = "party_due"',
        "again_after = 12",
        "",
        "[[dilemma.party_challenge.option]]",
        'name = "base"',
        'label = "Give the unions a pay rise"',
        'doc = "Public sector pay rises 3% for good, about £9bn a year. The party rallies"',
        'effect = { public_pay = "round({base} * (1.0 + party_pay_rise))", party_relief = "{base} + select(party_challenge_age == 0, party_pay_relief, 0.0)" }',
        "",
        "[[dilemma.party_challenge.option]]",
        'name = "vote"',
        'label = "Face the vote"',
        'doc = "Your MPs vote on your leadership. Lose and you leave office; win and the party falls in behind you"',
        'effect = { party_relief = "{base} + select(party_challenge_age == 0 and not party_vote_lost, party_vote_relief, 0.0)" }',
        "",
        "[[dilemma.party_challenge.option]]",
        'name = "buy"',
        'label = "Buy off the rebels"',
        'doc = "Posts, honours and promises for the loudest rebels. It costs political capital"',
        'effect = { capital_earned = "{base} - select(party_challenge_age == 0, party_buy_capital, 0.0)", party_relief = "{base} + select(party_challenge_age == 0, party_buy_relief, 0.0)" }',
        "",
    ]
    if year == "2017":  # Stage S43.2: words for either party
        question = [line.replace("The unions and the members want a change of course",
                                 "Your back benchers and members want a change of course")
                    .replace('label = "Give the unions a pay rise"', 'label = "Raise public sector pay"') for line in question]
    lines += question

    lines.append("# ---------------------------------------------------------------- into the model\n")
    lines.append("[patch.var.capital_earned]\nexpr = \"{base} + party_funds - party_capital_slowed\"\n")
    for lever, pairs in lever_patches.items():
        lines.append(f"[patch.lever.{lever}]\nrebels = [{', '.join(pairs)}]\nrebels_most = \"party_rebel_share\"\n")
    text = "\n".join(lines).rstrip() + "\n"
    mod = ('# Your party\'s base (stage S36). GENERATED by tools/uk/party_base.py; do not edit.\n'
           '[mod]\nid = "party"\nname = "The party\'s core constituency"\nversion = "1.0"\nmodel = "uk"\n'
           'description = "The core constituencies behind each party, and your own party\'s standing with you."\nfiles = ["party.toml"]\n')
    return mod, text


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--out", type=Path, default=ROOT / "models" / "uk")
    args = parser.parse_args()
    mod, text = write(args.out)
    (args.out / "party").mkdir(parents=True, exist_ok=True)
    (args.out / "party" / "mod.toml").write_text(mod, encoding="utf-8", newline="\n")
    (args.out / "party" / "party.toml").write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
