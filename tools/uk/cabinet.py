"""The UK's cabinet: ministers who help or hinder, and can resign.

    python tools/uk/cabinet.py [--out models/uk]      (normally run by tools/uk/calibrate.py)

Writes models/uk/cabinet/mod.toml and cabinet.toml (generated; do not edit). The cabinet is a
mod of the UK model that the game adds when the scenario's `[play.cabinet]` names it, so a run
without it is the model as it was and the recorded runs keep their hashes.

- Posts: one minister for each group of the board's policy areas (POSTS, read against the
  2025 scenario's areas). Every bill on a lever of a post's areas costs political capital times
  the post's factor (the lever's `capital_factor`, docs/spec/06-model-format-1.md).
- Ability, one to five: a factor of 1.10, 1.05, 1, 0.90 or 0.80. An empty post: 1.25.
- Leaning: one end of one of the four stances. Loyalty, 0 to 100, moves each month by
  `cabinet_per_move` for each clear move of policy towards that end (less for a move away),
  at most `cabinet_most` a month, and drifts back a tenth of the way to the minister's own
  level. It starts at that level, give or take `cabinet_spread`, drawn from the game's seed.
- Restless: a minister in post below `cabinet_line`. After `cabinet_warning` months restless a
  minister resigns in the next month still below it: the post stands empty, the government
  pays `cabinet_resign_capital` and the player's party falls `cabinet_resign_fall`, fading
  over `cabinet_resign_months` (through scandal_effect, as a scandal does). A minister who has
  resigned, or gone over a scandal, does not serve again.
- A reshuffle: the game sets `cabinet_pick_<post>` (the minister's number, 0 for none). Each
  post given a new minister costs `cabinet_change_capital`, or `cabinet_fill_capital` when it
  stood empty. A minister dropped who was not restless costs every minister in post
  `cabinet_knock` of loyalty; the one dropped loses `cabinet_dropped_loyalty`; one appointed
  gains `cabinet_appointed_loyalty`.
- Scandals: a scandal in the player's party concerns one post (drawn when it strikes). An
  answer that lets the minister go empties that post.
"""

from __future__ import annotations

import tomllib
from pathlib import Path

from mod_text import ROOT, add_table, by_member, run

SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"

# (key, title, the board's areas it answers for, the minister who holds it at the start).
POSTS = [
    ("chancellor", "Chancellor", ["Economy", "Tax"], "helen_marsh"),
    ("foreign_secretary", "Foreign Secretary", ["Foreign and trade"], "david_okafor"),
    ("home_secretary", "Home Secretary", ["Law and order"], "claire_bennett"),
    ("health_secretary", "Health Secretary", ["Health"], "sam_whitlock"),
    ("education_secretary", "Education Secretary", ["Education"], "priya_raman"),
    ("work_secretary", "Work and Pensions", ["Welfare"], "tom_hargreaves"),
    ("environment_secretary", "Environment Secretary", ["Transport", "Environment and energy", "Housing"], "fiona_lyle"),
]

# The ends of the stances a minister may lean to: (key, words, the stance, its sign).
SIDES = [
    ("side_state", "The state", "stance_state", 1),
    ("side_market", "The market", "stance_state", -1),
    ("side_order", "Order", "stance_order", 1),
    ("side_liberty", "Liberty", "stance_order", -1),
    ("side_green", "Greener", "stance_green", 1),
    ("side_nation", "The nation", "stance_nation", 1),
]

# Invented people: (key, name, ability, leaning, own level of loyalty). The first seven hold the
# posts at the start; the rest wait on the back benches. The able ones lean against a
# centre-left government's likely plans as often as with them. No one in post starts at 5: the
# ablest wait on the back benches, so a reshuffle can gain.
MINISTERS = [
    ("helen_marsh", "Helen Marsh", 4, "side_market", 60),
    ("david_okafor", "David Okafor", 4, "side_nation", 65),
    ("claire_bennett", "Claire Bennett", 3, "side_order", 70),
    ("sam_whitlock", "Sam Whitlock", 4, "side_state", 70),
    ("priya_raman", "Priya Raman", 3, "side_liberty", 65),
    ("tom_hargreaves", "Tom Hargreaves", 2, "side_state", 75),
    ("fiona_lyle", "Fiona Lyle", 4, "side_green", 60),
    ("alan_petrie", "Alan Petrie", 5, "side_order", 50),
    ("grace_adeyemi", "Grace Adeyemi", 3, "side_state", 80),
    ("martin_rowe", "Martin Rowe", 2, "side_market", 70),
    ("ruth_calder", "Ruth Calder", 4, "side_liberty", 60),
    ("owen_pryce", "Owen Pryce", 3, "side_green", 75),
    ("nadia_karim", "Nadia Karim", 4, "side_nation", 55),
]

# The 2017 game's two casts, invented people with the 2025 game's own names kept for 2025
# (docs/S43-PLAN.md, section 5). The posts are 2025's and a Brexit Secretary for the board's Brexit
# area. Each minister: (key, name, ability, leaning, own level of loyalty, wing): the wing is the
# party's wing they belong to, in the order of brexit.WINGS (0 One Nation, 1 Mainstream, 2 Brexiteers;
# 0 Socialist left, 1 Moderates, 2 Heartland). Five a wing; the ablest of each wing waits on the back
# benches. A name is a first name common among people born 1950 to 1985 and a common British
# surname; no pair is the name of an MP who sat from 1997 to 2024, a peer or a well-known figure of
# the period, and no surname is on STOP (tests/test_wings.py holds the surnames).
POSTS_2017 = POSTS + [("brexit_secretary", "Brexit Secretary", ["Brexit"], "")]
CASTS = {
    "conservative": [
        ("alison_kendrick", "Alison Kendrick", 4, "side_state", 70, 0),
        ("susan_langdon", "Susan Langdon", 3, "side_liberty", 70, 0),
        ("karen_draycott", "Karen Draycott", 4, "side_green", 65, 0),
        ("ravi_nair", "Ravi Nair", 3, "side_liberty", 75, 0),
        ("alistair_templeton", "Alistair Templeton", 5, "side_state", 55, 0),
        ("richard_pemberton", "Richard Pemberton", 4, "side_market", 70, 1),
        ("fiona_radcliffe", "Fiona Radcliffe", 3, "side_order", 75, 1),
        ("nicola_fenwick", "Nicola Fenwick", 4, "side_order", 65, 1),
        ("sanjay_mistry", "Sanjay Mistry", 3, "side_market", 70, 1),
        ("helen_brierley", "Helen Brierley", 5, "side_market", 55, 1),
        ("graham_stratton", "Graham Stratton", 4, "side_nation", 65, 2),
        ("jonathan_hepworth", "Jonathan Hepworth", 3, "side_market", 70, 2),
        ("philip_calvert", "Philip Calvert", 4, "side_nation", 60, 2),
        ("joanne_kingdon", "Joanne Kingdon", 3, "side_order", 75, 2),
        ("andrew_linfield", "Andrew Linfield", 5, "side_market", 50, 2),
    ],
    "labour": [
        ("gemma_tanner", "Gemma Tanner", 4, "side_state", 70, 0),
        ("louise_okoro", "Louise Okoro", 3, "side_state", 75, 0),
        ("kwame_osei", "Kwame Osei", 4, "side_green", 65, 0),
        ("steven_corrigan", "Steven Corrigan", 3, "side_state", 70, 0),
        ("mark_dunmore", "Mark Dunmore", 5, "side_liberty", 55, 0),
        ("paul_oakley", "Paul Oakley", 4, "side_market", 65, 1),
        ("rachel_halsey", "Rachel Halsey", 4, "side_liberty", 70, 1),
        ("claire_bramley", "Claire Bramley", 3, "side_green", 75, 1),
        ("emma_kingsley", "Emma Kingsley", 3, "side_liberty", 70, 1),
        ("anita_bhatt", "Anita Bhatt", 5, "side_green", 55, 1),
        ("kevin_sedgwick", "Kevin Sedgwick", 4, "side_order", 70, 2),
        ("darren_pendleton", "Darren Pendleton", 3, "side_nation", 70, 2),
        ("ian_whitcombe", "Ian Whitcombe", 4, "side_state", 65, 2),
        ("neil_barraclough", "Neil Barraclough", 3, "side_order", 75, 2),
        ("julie_fairclough", "Julie Fairclough", 5, "side_nation", 50, 2),
    ],
}
# Each side's cabinet at the start, by the wing you lead: four posts to your own wing, the rest to the
# others, fewer to the wing furthest from yours on the line (post -> minister).
HOLDERS = {
    "conservative": [
        {"brexit_secretary": "alison_kendrick", "foreign_secretary": "susan_langdon", "education_secretary": "ravi_nair",
         "environment_secretary": "karen_draycott", "chancellor": "richard_pemberton", "home_secretary": "fiona_radcliffe",
         "work_secretary": "sanjay_mistry", "health_secretary": "jonathan_hepworth"},
        {"chancellor": "richard_pemberton", "home_secretary": "fiona_radcliffe", "brexit_secretary": "nicola_fenwick",
         "work_secretary": "sanjay_mistry", "foreign_secretary": "alison_kendrick", "education_secretary": "ravi_nair",
         "health_secretary": "jonathan_hepworth", "environment_secretary": "philip_calvert"},
        {"brexit_secretary": "graham_stratton", "foreign_secretary": "philip_calvert", "work_secretary": "jonathan_hepworth",
         "home_secretary": "joanne_kingdon", "chancellor": "richard_pemberton", "health_secretary": "nicola_fenwick",
         "education_secretary": "fiona_radcliffe", "environment_secretary": "karen_draycott"},
    ],
    "labour": [
        {"chancellor": "gemma_tanner", "work_secretary": "louise_okoro", "environment_secretary": "kwame_osei",
         "brexit_secretary": "steven_corrigan", "foreign_secretary": "rachel_halsey", "health_secretary": "claire_bramley",
         "home_secretary": "kevin_sedgwick", "education_secretary": "ian_whitcombe"},
        {"chancellor": "paul_oakley", "foreign_secretary": "rachel_halsey", "brexit_secretary": "emma_kingsley",
         "health_secretary": "claire_bramley", "work_secretary": "louise_okoro", "environment_secretary": "kwame_osei",
         "education_secretary": "gemma_tanner", "home_secretary": "kevin_sedgwick"},
        {"home_secretary": "kevin_sedgwick", "brexit_secretary": "darren_pendleton", "work_secretary": "ian_whitcombe",
         "education_secretary": "neil_barraclough", "chancellor": "gemma_tanner", "environment_secretary": "kwame_osei",
         "foreign_secretary": "rachel_halsey", "health_secretary": "claire_bramley"},
    ],
}
# Surnames of the period's leading politicians (docs/S43-PLAN.md, section 5): no invented minister has
# one (tests/test_wings.py).
STOP = """May Corbyn Johnson Davis Gove Hammond Rudd Javid McDonnell Starmer Abbott Thornberry Foster Sturgeon Farage
Hunt Fox Raab Patel Leadsom Mordaunt Truss Hancock Williamson Grayling Lidington Clark Brokenshire Gauke Bradley Hinds
Greening Fallon Grieve Soubry Rees-Mogg Baker Francois Redwood Cash Jenkin Bone Chope Morgan Letwin Clarke Barwell Brady
Long-Bailey Gardiner Burgon Lavery Trickett Watson Benn Cooper Kinnock Umunna Leslie Berger Creagh Phillips Hoey Flint
Kendall Reeves Nandy Lammy Ashworth Rayner Dodds Healey Burnham Khan Miliband Balls Brown Blair Cameron Osborne Blackford
Cable Swinson Lucas Bercow Sunak Shapps Zahawi Jenrick Dowden Cleverly Buckland Wallace Barclay Badenoch Coffey Villiers
Keegan Mundell Ellwood Tugendhat Mercer Stride Halfon Hands Wollaston Allen Boles Smith Jones Davies Evans Barnier
Tusk Juncker Selmayr Robbins Heywood Carney Kuenssberg Peston Banks Wigmore Cummings Timothy Hill Ellison Whitfield Atherton
Beresford Holloway Penrose Merriman Ainsworth Thornton Haworth Prentice Desai Pidcock Haigh Debbonaire Mahmood Siddiq""".split()

# The rules' sizes (judgements; tests/test_cabinet.py holds what they do).
PARAMS = [
    ("able_cut", "real", 0.10, "How much less a bill costs for each point of a minister's ability above three"),
    ("weak_rise", "real", 0.05, "How much more a bill costs for each point of a minister's ability below three"),
    ("empty_factor", "real", 1.25, "What a bill in the areas of an empty post costs, times its usual cost"),
    ("per_move", "real", 15.0, "Loyalty a minister gains for each clear move of policy towards their side, and loses for each away"),
    ("most", "real", 25.0, "The most a minister's loyalty moves with policy in a month"),
    ("drift", "real", 0.1, "The share of the way back to their own level a minister's loyalty goes each month"),
    ("spread", "real", 10.0, "How far a minister's loyalty may start from their own level, drawn when the game starts"),
    ("line", "real", 35.0, "Below this loyalty a minister in post is restless"),
    ("warning", "int", 3, "Months restless before a minister resigns"),
    ("resign_capital", "real", 10.0, "Political capital a resignation costs"),
    ("resign_fall", "real", 0.06, "The fall in your party's support the month a minister resigns"),
    ("resign_months", "int", 6, "The months over which that fall fades"),
    ("change_capital", "real", 6.0, "Political capital it costs to give a post a new minister"),
    ("fill_capital", "real", 2.0, "Political capital it costs to fill an empty post"),
    ("knock", "real", 5.0, "Loyalty every minister in post loses when a minister who was not restless is dropped"),
    ("dropped_loyalty", "real", 20.0, "Loyalty a minister loses when dropped from the cabinet"),
    ("appointed_loyalty", "real", 10.0, "Loyalty a minister gains when appointed"),
]
# The 2017 cabinet's wings: a minister from another wing than yours is less loyal, and the
# Brexit aim moves a minister's loyalty by how far it stands from their wing's place on the line.
PARAMS_2017 = [
    ("wing_cost", "real", 15.0, "How much lower the own level of loyalty of a minister from another wing of the party is"),
    ("aim_per_step", "real", 10.0, "Loyalty a minister gains at once for each step the Brexit aim moves toward their wing's place, and loses for each away"),
    ("aim_pull", "real", 8.0, "How much lower a minister's own level of loyalty is for each step the Brexit aim stands from their wing's place beyond the first"),
]

# The answers to a scandal in your party that let the minister go (each dilemma's first).
LET_GO = ["scandal_expenses", "scandal_contract", "scandal_messages", "scandal_conduct", "scandal_grows"]

HEAD = '''# The cabinet (stage S35). GENERATED by tools/uk/cabinet.py; do not edit.
#
# A mod of the UK model, added by the game when the scenario's [play.cabinet] names it. Each
# post's minister scales the cost in political capital of the bills in its areas (the levers'
# capital_factor). Each minister leans to one end of a stance; loyalty moves with the
# government's policy and drifts back; a minister long restless resigns. The game reshuffles by
# setting cabinet_pick_<post>. tools/uk/cabinet.py says each rule and its size.
'''


def bills(out_dir: Path, posts=POSTS, scenario: Path = SCENARIO) -> dict[str, list[str]]:
    """Each post's levers with a leaning (its bills), from the scenario's areas."""
    model = tomllib.loads((out_dir / "model.toml").read_text(encoding="utf-8"))
    levers: dict = {}
    for name in model["model"]["files"]:
        levers.update(tomllib.loads((out_dir / name).read_text(encoding="utf-8")).get("lever", {}))
    areas = {a["name"]: a for a in tomllib.loads(scenario.read_text(encoding="utf-8"))["play"]["web"]["areas"]}
    covered = [name for _, _, names, _ in posts for name in names]
    if sorted(covered) != sorted(areas):
        raise SystemExit(f"cabinet: the posts cover {sorted(covered)}, the board's areas are {sorted(areas)}")
    out = {}
    for key, _, names, _ in posts:
        found = []
        for name in names:
            for policy in areas[name]["policies"]:
                found += [lever for lever in policy["levers"] if "leaning" in levers.get(lever, {})]
        out[key] = found
    return out


def write(out_dir: Path, year: str = "2024", side: str = "") -> tuple[str, str]:
    """The text of the mod's mod.toml and cabinet.toml. For 2017 the player's party is player_bloc,
    and `side` ("conservative" or "labour") names the cast."""
    own = "player_bloc" if year == "2017" else "centre_left"
    own_coord = "player_bloc" if year == "2017" else "0"
    wings = year == "2017"
    cast = side
    POSTS = POSTS_2017 if wings else globals()["POSTS"]
    MINISTERS = CASTS[side] if wings else [m + (None,) for m in globals()["MINISTERS"]]
    keys = [m[0] for m in MINISTERS]
    sides = [s[0] for s in SIDES]
    lines = [HEAD]

    def add(kind: str, name: str, **spec) -> None:
        add_table(lines, f"{kind}.cabinet_{name}", spec)

    add("dim", "post", members=[p[0] for p in POSTS], labels=[p[1] for p in POSTS])
    add("dim", "minister", members=keys, labels=[m[1] for m in MINISTERS])
    add("dim", "side", members=sides, labels=[s[1] for s in SIDES])
    lines.append("[stream.cabinet_scandal_pick]\n")
    for key in keys:
        lines.append(f"[stream.cabinet_start_{key}]\n")

    lines.append("# ---------------------------------------------------------------- the rules' sizes\n")
    for name, ty, value, doc in PARAMS + (PARAMS_2017 if wings else []):
        add("param", name, doc=doc, type=ty, unit="1", value=value)

    lines.append("# ---------------------------------------------------------------- the ministers\n")
    for key, name, ability, side, loyalty, wing in MINISTERS:
        add("param", f"{key}_ability", doc=f"{name}: ability, one to five", type="int", unit="1", value=ability)
        add("param", f"{key}_side", doc=f"{name}: the side they lean to (a member of cabinet_side)", type="int",
            unit="1", value=sides.index(side))
        add("param", f"{key}_level", doc=f"{name}: their own level of loyalty", type="real", unit="1",
            value=float(loyalty))
        add("var", f"{key}_draw", doc=f"{name}: a draw for where their loyalty starts", type="real", unit="1",
            phase="politics", expr=f"rand(cabinet_start_{key})")
        if wings:
            add("param", f"{key}_wing", doc=f"{name}: the wing of the party they belong to (0, 1 or 2, as player_wing)",
                type="int", unit="1", value=wing)
    lines.append("# The game sets these in a reshuffle: the number of the minister in each post (in the order of\n"
                 "# cabinet_minister, from 1), or 0 for none." + (" Stage S43.5: -1 at the start, for the cabinet of\n"
                 "# the wing you lead (HOLDERS)." if wings else ""))
    for key, title, _, holder in POSTS:
        add("param", f"pick_{key}", doc=f"The minister the government has chosen as {title}: their number, or 0"
            + (" (-1: the start's, by your wing)" if wings else ""),
            type="int", unit="1", value=-1 if wings else keys.index(holder) + 1)
    # The Department for Exiting the European Union closed on 31 January 2020, as the country left
    # (GOV.UK, the department's own page; read): the post goes once the question is settled, and its minister with it, at
    # no cost to anyone's loyalty. The deck says when (tools/uk/brexit.py patches cabinet_brexit_done).
    if wings:
        add("var", "brexit_done", doc="Whether the country has left the EU or settled that it stays: the Brexit Secretary's department is closed",
            type="bool", unit="1", phase="politics", expr="false")

    def dims(name: str, ty: str, expr: str, dim: str, label: str = "", doc: str = "", plain: bool = False) -> None:
        add("var", name, label=label or None, doc=doc or None, type=ty, unit="1", plain=plain or None,
            phase="politics", dims=[f"cabinet_{dim}"], expr=expr)

    def per(suffix: str) -> list[str]:
        return [f"cabinet_{k}_{suffix}" for k in keys]

    lines.append("# ---------------------------------------------------------------- what each minister is\n")
    dims("ability", "int", by_member(per("ability"), "cabinet_minister"), "minister", "Ability",
         "Each minister's ability, one to five")
    dims("side_of", "int", by_member(per("side"), "cabinet_minister"), "minister", doc="The side each minister leans to")
    if wings:
        # A minister of another wing than yours is less loyal; one far from your Brexit aim
        # less again; the aim moving toward their wing's place pleases them at once.
        from brexit import WHIPS
        bloc = 1 if cast == "conservative" else 0
        places = [w[4] for w in WHIPS if w[2] == bloc]
        dims("wing_of", "int", by_member(per("wing"), "cabinet_minister"), "minister", doc="The wing of the party each minister belongs to")
        dims("aim_place", "real", f"select(cabinet_wing_of == 0, {places[0]!r}, select(cabinet_wing_of == 1, {places[1]!r}, {places[2]!r}))", "minister",
             doc="Where each minister's wing wants the deal, on the line from 0 to 4")
        dims("aim_now", "real", "0.0 - abs(1.0 * brexit_line - cabinet_aim_place)", "minister",
             doc="How far the Brexit aim stands from each minister's wing's place, below 0")
        add("state", "aim_was", doc="How far the Brexit aim stood from each minister's wing's place last month", type="real",
            unit="1", phase="politics", dims=["cabinet_minister"], initial=0.0, next="cabinet_aim_now")
        dims("level", "real",
             f"{by_member(per('level'), 'cabinet_minister')} - select(cabinet_wing_of != player_wing, cabinet_wing_cost, 0.0)"
             " - cabinet_aim_pull * max(0.0 - cabinet_aim_now - 1.0, 0.0)",
             "minister", doc="Each minister's own level of loyalty: less for another wing than yours, and for an aim far from their wing's")
    else:
        dims("level", "real", by_member(per("level"), "cabinet_minister"), "minister", doc="Each minister's own level of loyalty")
    dims("draw", "real", by_member(per("draw"), "cabinet_minister"), "minister")
    dims("able_factor", "real",
         "1.0 - cabinet_able_cut * max(cabinet_ability - 3, 0) + cabinet_weak_rise * max(3 - cabinet_ability, 0)",
         "minister", "What a bill costs with them", "What a bill in a minister's areas costs with them in post, times its usual cost",
         plain=True)
    if wings:  # The start's cabinet by the wing you lead, until a reshuffle sets the post
        start = []
        for p in POSTS:
            by_wing = [str(keys.index(HOLDERS[cast][w][p[0]]) + 1) for w in range(3)]
            start.append(f"select(cabinet_pick_{p[0]} >= 0, cabinet_pick_{p[0]}, select(player_wing == 0, {by_wing[0]},"
                         f" select(player_wing == 1, {by_wing[1]}, {by_wing[2]})))")
        dims("pick", "int", by_member(start, "cabinet_post"), "post",
             doc="The minister the government has chosen for each post: their number, or 0")
    else:
        dims("pick", "int", by_member([f"cabinet_pick_{p[0]}" for p in POSTS], "cabinet_post"), "post",
             doc="The minister the government has chosen for each post: their number, or 0")

    if wings:
        dims("closed", "bool", f"cabinet_brexit_done and coord(cabinet_post) == {[p[0] for p in POSTS].index('brexit_secretary')}",
             "post", doc="Whether each post has been closed")

    lines.append("# ---------------------------------------------------------------- the months\n")
    add("state", "begun", doc="Whether the cabinet has run a month", type="bool", unit="1", phase="politics",
        initial=False, next="true")
    lines.append("# The ends of the stances, each positive towards its side.")
    dims("side_now", "real", by_member([f"{'-' if sign < 0 else ''}{stance}" for _, _, stance, sign in SIDES], "cabinet_side"),
         "side", doc="Clear moves of policy since 2024 towards each side")
    add("state", "side_was", doc="Each side's moves as they stood last month", type="real", unit="1",
        phase="politics", dims=["cabinet_side"], initial=0.0, next="cabinet_side_now")

    add("state", "seat", label="Minister in post", doc="Each post's minister: their number, or 0 for none", type="int",
        unit="1", phase="politics", dims=["cabinet_post"], initial=0, next="cabinet_holder")
    add("state", "seen", doc="The choices the cabinet was last made from", type="int", unit="1", phase="politics",
        dims=["cabinet_post"], initial=0, next="cabinet_pick")
    add("state", "loyalty", label="Loyalty", doc="Each minister's loyalty, 0 to 100", type="real", unit="1",
        plain=True, phase="politics", dims=["cabinet_minister"], initial=0.0, next="cabinet_loyalty_new")
    add("state", "unrest", label="Months restless", doc="The months each minister has been restless, running",
        type="int", unit="1", phase="politics", dims=["cabinet_minister"], initial=0,
        next="select(cabinet_in_post_after and cabinet_loyalty_new < cabinet_line, cabinet_unrest + 1, 0)")
    add("state", "out", label="Left the cabinet", doc="Whether each minister has resigned or gone over a scandal",
        type="bool", unit="1", phase="politics", dims=["cabinet_minister"], initial=False,
        next="cabinet_out or cabinet_resigns or cabinet_scandal_gone")
    add("state", "fall_left", doc="The months left of the fall after a resignation", type="int", unit="1",
        phase="politics", initial=0,
        next="select(cabinet_resignations > 0, cabinet_resign_months - 1, max(cabinet_fall_left - 1, 0))")
    n = len(POSTS)
    count = f"select(cabinet_brexit_done, {n - 1}.0, {n}.0)" if wings else f"{n}.0"  # the closed post is the last
    add("state", "scandal_post", doc="The post a scandal in your party concerns: its number, from 1", type="int",
        unit="1", phase="politics", initial=0,
        next=f"select(scandal_strikes[bloc: {own}], 1 + floor({count} * rand(cabinet_scandal_pick)), cabinet_scandal_post)")

    lines.append("# ---------------------------------------------------------------- who is in post\n")
    dims("in_post", "bool", "sum(select(cabinet_seat == coord(cabinet_minister) + 1, 1, 0), cabinet_post) > 0",
         "minister", doc="Whether each minister held a post as the month began")
    dims("fresh", "bool",
         ("not cabinet_closed and " if wings else "") + "cabinet_pick != cabinet_seen and (cabinet_pick == 0 or not cabinet_out[cabinet_minister: max(cabinet_pick - 1, 0)])",
         "post", doc="Whether the government chose a new minister for each post this month")
    gone = " or ".join(f"({d}_choice == 1 and {d}_age == 0)" for d in LET_GO)
    add("var", "scandal_out", doc="Whether the government let a minister go over a scandal this month", type="bool",
        unit="1", phase="politics", expr=gone)
    dims("scandal_gone", "bool",
         "cabinet_scandal_out and cabinet_scandal_post > 0 and cabinet_seat[cabinet_post: max(cabinet_scandal_post - 1, 0)] == coord(cabinet_minister) + 1",
         "minister", doc="Whether each minister went over a scandal this month")
    dims("resigns", "bool",
         "cabinet_begun and cabinet_in_post and cabinet_in_chosen and cabinet_unrest >= cabinet_warning and cabinet_loyalty_new < cabinet_line",
         "minister", "Resigns", "Whether each minister resigns this month")
    add("var", "resignations", label="Resignations", doc="Ministers who resigned this month", type="int", unit="1",
        phase="politics", expr="sum(select(cabinet_resigns, 1, 0), cabinet_minister)")
    chosen = "select(cabinet_begun and not cabinet_fresh, cabinet_seat, cabinet_pick)"
    dims("chosen", "int", f"select(cabinet_closed, 0, {chosen})" if wings else chosen, "post",
         doc="Each post's minister after the month's reshuffle, before any resignation")
    dims("in_chosen", "bool", "sum(select(cabinet_chosen == coord(cabinet_minister) + 1, 1, 0), cabinet_post) > 0",
         "minister", doc="Whether each minister holds a post after the month's reshuffle")
    dims("holder", "int",
         "select(cabinet_chosen > 0 and (cabinet_resigns[cabinet_minister: max(cabinet_chosen - 1, 0)] or cabinet_scandal_gone[cabinet_minister: max(cabinet_chosen - 1, 0)]), 0, cabinet_chosen)",
         "post", "Minister", "Each post's minister this month: their number, or 0 for none")
    dims("in_post_after", "bool", "sum(select(cabinet_holder == coord(cabinet_minister) + 1, 1, 0), cabinet_post) > 0",
         "minister", doc="Whether each minister holds a post at the end of the month")

    lines.append("# ---------------------------------------------------------------- loyalty\n")
    if wings:
        dims("wound_up", "bool", "sum(select(cabinet_closed and cabinet_seat == coord(cabinet_minister) + 1, 1, 0), cabinet_post) > 0",
             "minister", doc="Whether each minister's post was closed this month")
    dims("dropped", "bool", "cabinet_begun and cabinet_in_post and not cabinet_in_chosen" + (" and not cabinet_wound_up" if wings else ""),
         "minister", doc="Whether each minister was dropped from the cabinet this month")
    add("var", "unfair", doc="Ministers dropped this month who were not restless", type="int", unit="1",
        phase="politics", expr="sum(select(cabinet_dropped and cabinet_loyalty >= cabinet_line, 1, 0), cabinet_minister)")
    dims("appointed", "bool", "cabinet_begun and cabinet_in_chosen and not cabinet_in_post", "minister",
         doc="Whether each minister was appointed this month")
    aim = " + cabinet_aim_per_step * (cabinet_aim_now - cabinet_aim_was)" if wings else ""
    dims("policy", "real",
         "select(cabinet_begun, clamp(cabinet_per_move * (cabinet_side_now[cabinet_side: cabinet_side_of] - cabinet_side_was[cabinet_side: cabinet_side_of])"
         f"{aim}, 0.0 - cabinet_most, cabinet_most), 0.0)",
         "minister", "Loyalty from policy", "What the government's moves of policy did to each minister's loyalty this month", plain=True)
    dims("loyalty_new", "real",
         "select(cabinet_begun, clamp(cabinet_loyalty + cabinet_policy + cabinet_drift * (cabinet_level - cabinet_loyalty)"
         " - select(cabinet_dropped, cabinet_dropped_loyalty, 0.0) + select(cabinet_appointed, cabinet_appointed_loyalty, 0.0)"
         " - select(cabinet_in_chosen and not cabinet_appointed, cabinet_knock * cabinet_unfair, 0.0), 0.0, 100.0),"
         " clamp(cabinet_level + cabinet_spread * (2.0 * cabinet_draw - 1.0), 0.0, 100.0))",
         "minister", doc="Each minister's loyalty at the end of the month")
    dims("restless", "bool", "cabinet_in_post_after and cabinet_loyalty_new < cabinet_line", "minister", "Restless",
         "Whether each minister in post is restless")
    dims("months_left", "int", "select(cabinet_in_post_after and cabinet_loyalty_new < cabinet_line, cabinet_warning - cabinet_unrest, 0)",
         "minister", "Months to resignation",
         "For a restless minister, the months after this one before they resign if still restless")

    lines.append("# ---------------------------------------------------------------- what it costs\n")
    factor = "select(cabinet_holder == 0, cabinet_empty_factor, cabinet_able_factor[cabinet_minister: max(cabinet_holder - 1, 0)])"
    dims("factor", "real", f"select(cabinet_closed, 1.0, {factor})" if wings else factor,
         "post", "Bills cost", "What a bill in each post's areas costs next month, times its usual cost", plain=True)
    for key, title, _, _ in POSTS:
        add("var", f"factor_{key}", doc=f"What a bill in the {title}'s areas costs next month, times its usual cost",
            type="real", unit="1", plain=True, phase="politics", expr=f"cabinet_factor[cabinet_post: {key}]")
    add("var", "reshuffle", label="Political capital spent on the cabinet",
        doc="What the month's changes to the cabinet cost",
        type="real", unit="1", plain=True, phase="politics",
        expr="select(cabinet_begun, sum(select(cabinet_fresh and cabinet_pick != cabinet_seat, select(cabinet_seat == 0, cabinet_fill_capital, cabinet_change_capital), 0.0), cabinet_post), 0.0)"
        " + cabinet_resign_capital * cabinet_resignations")
    add("var", "fall", label="Resignations", doc="What resignations take from your party's support",
        type="real", unit="1", phase="politics",
        expr="0.0 - cabinet_resign_fall * select(cabinet_resignations > 0, 1.0, cabinet_fall_left / cabinet_resign_months)")

    lines.append("# What a reshuffle next month would cost, and the line and the price of a resignation, for the\n"
                 "# game to show.")
    dims("price", "real", "select(cabinet_holder == 0, cabinet_fill_capital, cabinet_change_capital)", "post",
         "Political capital to change the minister", "What giving each post a new minister next month costs", plain=True)
    dims("knock_if", "real",
         "select(cabinet_holder > 0 and not cabinet_restless[cabinet_minister: max(cabinet_holder - 1, 0)], cabinet_knock, 0.0)",
         "post", "Loyalty the others lose", "What every other minister's loyalty loses if each post's minister is dropped next month", plain=True)
    add("var", "restless_line", label="Restless below", doc="Below this loyalty a minister in post is restless",
        type="real", unit="1", plain=True, phase="politics", expr="cabinet_line")
    add("var", "resign_cost", label="Political capital a resignation costs", type="real", unit="1", plain=True,
        phase="politics", expr="cabinet_resign_capital")

    lines.append("# ---------------------------------------------------------------- into the model\n")
    lines.append("[patch.var.capital_earned]\nexpr = \"{base} - cabinet_reshuffle\"\n")
    lines.append(f"[patch.var.scandal_effect]\nexpr = \"{{base}} + select(coord(bloc) == {own_coord}, cabinet_fall, 0.0)\"\n")
    scenario = ROOT / "models" / "uk2017" / "scenarios" / "2017_conservative.toml" if wings else SCENARIO
    for key, levers in bills(out_dir, POSTS, scenario).items():
        for lever in levers:
            lines.append(f"[patch.lever.{lever}]\ncapital_factor = \"cabinet_factor_{key}\"\n")
    cabinet = "\n".join(lines).rstrip() + "\n"
    party = {"conservative": "A Conservative cabinet", "labour": "A Labour cabinet"}.get(cast, "A cabinet")
    mod = ('# The cabinet (stage S35). GENERATED by tools/uk/cabinet.py; do not edit.\n'
           f'[mod]\nid = "cabinet"\nname = "{party}"\nversion = "1.0"\nmodel = "uk"\n'
           'description = "Ministers who help or hinder, and can resign."\nfiles = ["cabinet.toml"]\n')
    return mod, cabinet


if __name__ == "__main__":
    run(write, "cabinet", "uk", __doc__)
