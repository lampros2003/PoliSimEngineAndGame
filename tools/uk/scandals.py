"""The UK's scandals: a chance each month that a party with seats is hit by a
scandal, and a fall in its support that fades.

    python tools/uk/scandals.py          (normally run by tools/uk/calibrate.py)

Writes the text of models/uk/scandals.toml (generated; do not edit). Everything is in the
model's own terms: random streams, states by party, situations and questions. The voters'
utility (tools/uk/voters.py) adds `scandal_effect` for each party.

- A governing party's scandal is a question for the player. The player's own party has four
  kinds, each with three answers: sack the minister (a small, short fall and 8 political
  capital), stand by them (nothing now, but a chance each month for six months that more
  comes out, which puts a second question), or an inquiry (a larger fall that lasts until it
  reports, six months on). A coalition partner's scandal is one question per partner, with
  the partner named.
- An opposition party's scandal is news: a situation per party, good for the player. Its
  fall lasts eight months and fades over the last six.

The sizes are judgements beside real cases (models/uk/POLICIES.md, "Scandals"). A fall of
0.05 in a party's utility costs the centre-left about a point in the polls at the start.
"""

from __future__ import annotations

# The parties a scandal can strike, by their position among the blocs (politics.toml), with
# their names as a sentence uses them. The Northern Ireland parties and the others are not
# one party each, so no scandal strikes them.
PARTIES = [
    # (bloc, position, adjective, the party in a sentence, the situation's label)
    ("centre_left", 0, "Centre-left", "the centre-left", "Centre-left scandal"),
    ("centre_right", 1, "centre-right", "the centre-right", "Centre-right scandal"),
    ("liberal", 2, "Liberal", "the Liberals", "Liberal scandal"),
    ("populist_right", 3, "populist right", "the populist right", "Populist right scandal"),
    ("green", 4, "Green", "the Greens", "Green scandal"),
    ("scottish_nationalist", 5, "Scottish nationalist", "the Scottish nationalists", "Scottish nationalist scandal"),
    ("welsh_nationalist", 6, "Welsh nationalist", "the Welsh nationalists", "Welsh nationalist scandal"),
]

# The 2017 model's parties, by their own names. The player is Labour or the
# Conservatives (player_bloc), so a scandal may strike either as the player's own or as another
# party; the DUP is one party, and may be struck. UKIP has no seats and is never a partner.
# (bloc, position, adjective, article, the party in a sentence, the situation's label)
PARTIES_2017 = [
    ("centre_left", 0, "Labour", "A", "Labour", "Labour scandal"),
    ("centre_right", 1, "Conservative", "A", "the Conservatives", "Conservative scandal"),
    ("liberal", 2, "Liberal Democrat", "A", "the Liberal Democrats", "Liberal Democrat scandal"),
    ("populist_right", 3, "UKIP", "A", "UKIP", "UKIP scandal"),
    ("green", 4, "Green", "A", "the Greens", "Green scandal"),
    ("scottish_nationalist", 5, "SNP", "An", "the SNP", "SNP scandal"),
    ("welsh_nationalist", 6, "Plaid Cymru", "A", "Plaid Cymru", "Plaid Cymru scandal"),
    ("northern_ireland", 7, "DUP", "A", "the DUP", "DUP scandal"),
]

# Parties that never govern beside the centre-left. A coalition takes the parties nearest the
# leader first: the SNP, Plaid, the Greens and the Liberals always make a majority before
# the centre-right or the populist right are needed. So they get no partner question.
NEVER_PARTNERS = ("centre_right", "populist_right")

# The player's own party's four kinds: (name, label, what happened, sack, stand by, inquiry,
# and an extra effect on government_standing for one answer, as (answer, formula, words)).
KINDS = [
    ("scandal_expenses", "A minister's expenses",
     "A minister claimed public money for a second home while letting it out. The papers have the receipts",
     ("Sack the minister", "The minister goes today. Your party falls a little for four months. Losing a colleague costs 8 political capital"),
     ("Let them pay it back", "The minister repays and stays. Nothing happens now, but more may come out in the next six months"),
     ("Ask the standards commissioner to look", "Your party falls further while the commissioner looks into it, for six months"),
     None),
    ("scandal_contract", "A donor's contract",
     "A firm owned by one of your party's donors won a large public contract without a tender",
     ("Cancel it and sack the minister", "The minister goes and the contract is put out to tender. Your party falls a little for four months. It costs 8 political capital"),
     ("Defend the contract", "Nothing happens now, but more may come out in the next six months"),
     ("Order an independent review", "Your party falls further while the review runs, for six months"),
     None),
    ("scandal_messages", "Leaked messages",
     "Messages between ministers leak to the papers. In them a minister mocks pensioners who complain about the cost of living",
     ("Sack the minister", "The minister goes today. Your party falls a little for four months. Losing a colleague costs 8 political capital"),
     ("Call them private jokes", "Nothing happens now, but more may come out in the next six months. Voters of 65 and over think less of the government for six months"),
     ("Hunt the leaker", "Your party falls further while the hunt goes on, for six months. Civil servants resent being suspected"),
     ("stand", "{base} - select(scandal_messages_age < 6 and type_age == 4, 0.02, 0.0)",
      "inquiry", "{base} - select(scandal_messages_age < 6, 0.02 * group_member[group: public_sector], 0.0)")),
    ("scandal_conduct", "A minister accused of bullying",
     "Civil servants say a minister shouts at and belittles staff. Several have left the department",
     ("Accept their resignation", "The minister goes today. Your party falls a little for four months. Losing a colleague costs 8 political capital"),
     ("Stand by them", "Nothing happens now, but more may come out in the next six months. Public sector workers think less of the government for a year"),
     ("Order an independent investigation", "Your party falls further while the investigation runs, for six months"),
     ("stand", "{base} - select(scandal_conduct_age < 12, 0.02 * group_member[group: public_sector], 0.0)", None, None)),
]

HEAD = '''# Scandals (stage S30). GENERATED by tools/uk/scandals.py; do not edit.
#
# Each month, from scandal_from_month, a scandal may strike one party with seats. A governing
# party's scandal is a question; an opposition party's is a situation. scandal_running holds,
# for each party, the months its scandal has left (0: none), so no party has two at once.
# scandal_effect is the fall in each party's utility (politics.toml adds it to the voters'
# choice); it starts at a size and fades. The sizes are judgements beside real scandals:
# models/uk/POLICIES.md, "Scandals".
#
# The chances draw from streams of their own, so a scandal moves no other chance in the game.

[stream.scandal_government_chance]

[stream.scandal_government_pick]

[stream.scandal_kind_pick]

[stream.scandal_opposition_chance]

[stream.scandal_opposition_pick]

[stream.scandal_grows_chance]

# ---------------------------------------------------------------- when and how often

# Not in the first six months: a new government has had little time to go wrong, and the
# short test scenarios (three and twelve months) stay as they were.
[param.scandal_from_month]
doc = "No scandal strikes before this month of the game"
type = "int"
unit = "1"
value = 6

# A governing party: 3% a month in a government's first year in office, and half a point more
# for each year after. Ministers who have held office longer have done more that can come out,
# and the press looks harder at a tired government. Over a five-year term about two.
[param.scandal_odds_government]
doc = "The chance each month that a scandal strikes a governing party, at the start of a government's time in office"
type = "real"
unit = "1"
value = 0.025

[param.scandal_odds_per_year]
doc = "How much that chance rises each year in office"
type = "real"
unit = "1"
value = 0.005

# An opposition party: 5% a month, two or three a term.
[param.scandal_odds_opposition]
doc = "The chance each month that a scandal strikes an opposition party"
type = "real"
unit = "1"
value = 0.05

# For tests: a month of the game in which a scandal is sure to strike (none: -1).
[param.scandal_sure_government_month]
doc = "A month in which a governing party's scandal is sure to strike, for tests"
type = "int"
unit = "1"
value = -1

[param.scandal_sure_opposition_month]
doc = "A month in which an opposition party's scandal is sure to strike, for tests"
type = "int"
unit = "1"
value = -1

# ---------------------------------------------------------------- how large

# Falls in a party's utility: 0.05 is about a point in the polls for the centre-left at the
# start of the game, less for a smaller party.
[param.scandal_fall_sacked]
doc = "The fall in a party's support when the minister is sacked at once"
type = "real"
unit = "1"
value = 0.075

[param.scandal_fall_inquiry]
doc = "The fall in a party's support while an inquiry runs"
type = "real"
unit = "1"
value = 0.1

[param.scandal_fall_late]
doc = "The fall in a party's support when the minister goes after more comes out"
type = "real"
unit = "1"
value = 0.125

[param.scandal_fall_firm]
doc = "The fall in a party's support when the government stands firm after more comes out"
type = "real"
unit = "1"
value = 0.22

[param.scandal_fall_partner_stand]
doc = "The fall in a coalition partner's support when the government stands by its minister"
type = "real"
unit = "1"
value = 0.15

[param.scandal_fall_shared]
doc = "The fall in your party's support when you stand by a partner's minister"
type = "real"
unit = "1"
value = 0.03

[param.scandal_fall_opposition]
doc = "The fall in an opposition party's support from a scandal"
type = "real"
unit = "1"
value = 0.2

[param.scandal_opposition_months]
doc = "Months an opposition party's scandal lasts"
type = "int"
unit = "1"
value = 8

[param.scandal_grows_odds]
doc = "The chance each month, for six months, that more comes out about a minister the government stood by"
type = "real"
unit = "1"
value = 0.12

[param.scandal_sacking_capital]
doc = "Political capital a sacking costs"
type = "real"
unit = "1"
plain = true
value = 8.0

[param.scandal_partner_capital]
doc = "Political capital it costs to make a coalition partner drop a minister"
type = "real"
unit = "1"
plain = true
value = 5.0

# ---------------------------------------------------------------- who is struck

[var.scandal_season]
doc = "Whether a scandal can strike this month"
type = "bool"
unit = "1"
phase = "politics"
expr = "player_governs and months_elapsed >= scandal_from_month"

[var.scandal_government_odds]
doc = "The chance this month that a scandal strikes a governing party"
type = "real"
unit = "1"
phase = "politics"
expr = "select(months_elapsed == scandal_sure_government_month, 1.0, select(scandal_season, scandal_odds_government + scandal_odds_per_year * months_in_office / 12.0, 0.0))"

[var.scandal_opposition_odds]
doc = "The chance this month that a scandal strikes an opposition party"
type = "real"
unit = "1"
phase = "politics"
expr = "select(months_elapsed == scandal_sure_opposition_month, 1.0, select(scandal_season, scandal_odds_opposition, 0.0))"

[var.scandal_government_now]
type = "bool"
unit = "1"
phase = "politics"
expr = "player_governs and rand(scandal_government_chance) < scandal_government_odds"

[var.scandal_opposition_now]
type = "bool"
unit = "1"
phase = "politics"
expr = "player_governs and rand(scandal_opposition_chance) < scandal_opposition_odds"

[var.scandal_government_draw]
type = "real"
unit = "1"
phase = "politics"
expr = "rand(scandal_government_pick)"

[var.scandal_opposition_draw]
type = "real"
unit = "1"
phase = "politics"
expr = "rand(scandal_opposition_pick)"

[var.scandal_kind]
doc = "Which of the four kinds of scandal strikes your own party, if one does"
type = "int"
unit = "1"
phase = "politics"
expr = "1 + floor(4.0 * rand(scandal_kind_pick))"

# A party's chance of being the one struck goes with the square root of its seats: more MPs,
# more to go wrong, but the press watches every party.
[var.scandal_weight]
doc = "How likely each party is to be the one a scandal strikes: the square root of its seats, or none while it has a scandal"
type = "real"
unit = "1"
plain = true
phase = "politics"
dims = ["bloc"]
expr = "select(coord(bloc) <= 6 and scandal_running == 0 and seats > 0, sqrt(seats / seat_each), 0.0)"

[var.scandal_government_below]
type = "real"
unit = "1"
plain = true
phase = "politics"
dims = ["bloc"]
expr = "sum(select(coord(rival) < coord(bloc) and governing[bloc: coord(rival)], scandal_weight[bloc: coord(rival)], 0.0), rival)"

[var.scandal_opposition_below]
type = "real"
unit = "1"
plain = true
phase = "politics"
dims = ["bloc"]
expr = "sum(select(coord(rival) < coord(bloc) and not governing[bloc: coord(rival)], scandal_weight[bloc: coord(rival)], 0.0), rival)"

[var.scandal_government_total]
type = "real"
unit = "1"
plain = true
phase = "politics"
expr = "sum(select(governing, scandal_weight, 0.0), bloc)"

[var.scandal_opposition_total]
type = "real"
unit = "1"
plain = true
phase = "politics"
expr = "sum(select(governing, 0.0, scandal_weight), bloc)"

[var.scandal_strikes]
doc = "A scandal strikes the party this month"
type = "bool"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "scandal_weight > 0.0 and select(governing, scandal_government_now and scandal_government_draw * scandal_government_total >= scandal_government_below and scandal_government_draw * scandal_government_total < scandal_government_below + scandal_weight, scandal_opposition_now and scandal_opposition_draw * scandal_opposition_total >= scandal_opposition_below and scandal_opposition_draw * scandal_opposition_total < scandal_opposition_below + scandal_weight)"

# ---------------------------------------------------------------- how long, and how large

# A governing party's scandal waits two months for the player's answer; the answer then sets
# how long it runs. An opposition party's runs scandal_opposition_months.
[state.scandal_running]
label = "Months of scandal left"
doc = "For each party, the months its scandal has left. Nought when it has none"
type = "int"
unit = "1"
phase = "politics"
dims = ["bloc"]
initial = 0
next = "select(scandal_strikes, select(governing, 2, scandal_opposition_months), max(scandal_running - 1, 0))"

# The months left in which more may come out about a minister the government stood by.
[state.scandal_watch]
doc = "Months left in which more may come out about a minister the government stood by"
type = "int"
unit = "1"
phase = "politics"
initial = 0
next = "max(scandal_watch - 1, 0)"

# An opposition party's fall: whole for its first two months, then less each month for six.
# The questions' answers add the governing parties' falls.
[var.scandal_effect]
label = "Scandals"
doc = "How much a scandal takes from each party's support. Nought for a party with none"
type = "real"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "select(scandal_running > 0 and not governing, -scandal_fall_opposition * min(1.0, scandal_running / 6.0), 0.0)"

# What scandals take from the governing parties together, weighted by their poll ratings: the
# same for every group (a driver of each group's approval, politics.toml).
[var.scandal_government_effect]
doc = "What scandals take from the governing parties' support"
type = "real"
unit = "1"
phase = "politics"
expr = "safe_div(sum(select(governing, scandal_effect * vote_intention, 0.0), bloc), sum(select(governing, vote_intention, 0.0), bloc), 0.0)"
'''


def own_kind(k: int, kind) -> str:
    name, label, doc, sack, stand, inquiry, extra = kind
    extras = {}
    if extra is not None:
        extras[extra[0]] = extra[1]
        if extra[2] is not None:
            extras[extra[2]] = extra[3]

    def standing(answer: str) -> str:
        return f', government_standing = "{extras[answer]}"' if answer in extras else ""
    out = f'''
[dilemma.{name}]
label = "{label}"
doc = "{doc}"
start = "scandal_strikes[bloc: centre_left] and scandal_kind == {k}"
again_after = 1

[[dilemma.{name}.option]]
name = "sack"
label = "{sack[0]}"
doc = "{sack[1]}"
effect = {{ scandal_effect = "{{base}} - select(coord(bloc) == 0 and {name}_age < 4, scandal_fall_sacked * (4 - {name}_age) / 4.0, 0.0)", scandal_running = "select(coord(bloc) == 0 and {name}_age == 0, 3, {{base}})", capital_earned = "{{base}} - select({name}_age == 0, scandal_sacking_capital, 0.0)" }}

[[dilemma.{name}.option]]
name = "stand"
label = "{stand[0]}"
doc = "{stand[1]}"
effect = {{ scandal_running = "select(coord(bloc) == 0 and {name}_age == 0, 7, {{base}})", scandal_watch = "select({name}_age == 0, 6, {{base}})"{standing("stand")} }}

[[dilemma.{name}.option]]
name = "inquiry"
label = "{inquiry[0]}"
doc = "{inquiry[1]}"
effect = {{ scandal_effect = "{{base}} - select(coord(bloc) == 0 and {name}_age < 6, scandal_fall_inquiry, 0.0)", scandal_running = "select(coord(bloc) == 0 and {name}_age == 0, 5, {{base}})"{standing("inquiry")} }}
'''
    return out


GROWS = '''
# ---------------------------------------------------------------- more comes out
# After the government stands by a minister, a chance each month for six months that more
# comes out. Then the choice is put again, at a higher price either way.

[dilemma.scandal_grows]
label = "The scandal grows"
doc = "More has come out about the minister you stood by. The papers and your own MPs want them gone"
start = "scandal_watch > 0 and rand(scandal_grows_chance) < scandal_grows_odds and not look_ahead"
again_after = 1

[[dilemma.scandal_grows.option]]
name = "sack"
label = "Let them go now"
doc = "The minister goes. Your party falls more than if they had gone at first, for six months. It costs 8 political capital"
effect = { scandal_effect = "{base} - select(coord(bloc) == 0 and scandal_grows_age < 6, scandal_fall_late * (6 - scandal_grows_age) / 6.0, 0.0)", scandal_running = "select(coord(bloc) == 0 and scandal_grows_age == 0, 5, {base})", scandal_watch = "select(scandal_grows_age == 0, 0, {base})", capital_earned = "{base} - select(scandal_grows_age == 0, scandal_sacking_capital, 0.0)" }

[[dilemma.scandal_grows.option]]
name = "firm"
label = "Stand firm"
doc = "The minister stays. Your party falls a long way, and it takes ten months to recover"
effect = { scandal_effect = "{base} - select(coord(bloc) == 0 and scandal_grows_age < 10, scandal_fall_firm * (10 - scandal_grows_age) / 10.0, 0.0)", scandal_running = "select(coord(bloc) == 0 and scandal_grows_age == 0, 9, {base})", scandal_watch = "select(scandal_grows_age == 0, 0, {base})" }
'''


def partner(bloc: str, k: int, adjective: str, party: str, a: str = "", mine: str = "", me: str = "0") -> str:
    """`a` is the article ("An SNP"), `mine` more to the start (not the player's own
    party) and `me` the player's party in a formula."""
    name = f"scandal_partner_{bloc}"
    a = a or ("An" if adjective[0].lower() in "aeiou" else "A")
    return f'''
[dilemma.{name}]
label = "{a} {adjective} minister accused"
doc = "{a} {adjective} minister in your coalition is accused of steering public money to a friend's firm. {party[0].upper() + party[1:]} wait to see what you do"
start = "scandal_strikes[bloc: {bloc}] and governing[bloc: {bloc}]{mine}"
again_after = 1

[[dilemma.{name}.option]]
name = "drop"
label = "Ask {party} to drop the minister"
doc = "The minister goes. {party[0].upper() + party[1:]} fall a little for four months. They make you pay 5 political capital for it"
effect = {{ scandal_effect = "{{base}} - select(coord(bloc) == {k} and {name}_age < 4, scandal_fall_sacked * (4 - {name}_age) / 4.0, 0.0)", scandal_running = "select(coord(bloc) == {k} and {name}_age == 0, 3, {{base}})", capital_earned = "{{base}} - select({name}_age == 0, scandal_partner_capital, 0.0)" }}

[[dilemma.{name}.option]]
name = "stand"
label = "Stand by them"
doc = "The minister stays. {party[0].upper() + party[1:]} fall further, for eight months, and your own party falls a little with them"
effect = {{ scandal_effect = "{{base}} - select(coord(bloc) == {k} and {name}_age < 8, scandal_fall_partner_stand * (8 - {name}_age) / 8.0, 0.0) - select(coord(bloc) == {me} and {name}_age < 8, scandal_fall_shared * (8 - {name}_age) / 8.0, 0.0)", scandal_running = "select(coord(bloc) == {k} and {name}_age == 0, 7, {{base}})" }}

[[dilemma.{name}.option]]
name = "inquiry"
label = "Ask for an inquiry"
doc = "{party[0].upper() + party[1:]} fall while it runs, for six months"
effect = {{ scandal_effect = "{{base}} - select(coord(bloc) == {k} and {name}_age < 6, scandal_fall_inquiry, 0.0)", scandal_running = "select(coord(bloc) == {k} and {name}_age == 0, 5, {{base}})" }}
'''


def situation(bloc: str, label: str, party: str) -> str:
    return f'''
[situation.scandal_{bloc}]
label = "{label}"
doc = "A scandal has hit {party}. Their support falls for some months"
good = true
start = "scandal_running[bloc: {bloc}] > 0 and not governing[bloc: {bloc}]"
end = "scandal_running[bloc: {bloc}] == 0 or governing[bloc: {bloc}]"
'''


def write(year: str = "2024") -> str:
    if year != "2024":
        return write_2017()
    out = HEAD
    out += "\n# ---------------------------------------------------------------- your own party's scandals\n"
    out += "# Four kinds, one drawn at random. Each answer costs something: capital and a small fall,\n"
    out += "# a risk of a larger fall later, or a longer fall now.\n"
    for k, kind in enumerate(KINDS, start=1):
        out += own_kind(k, kind)
    out += GROWS
    out += "\n# ---------------------------------------------------------------- a coalition partner's scandal\n"
    out += "# One question for each party that may govern beside yours, with the party named.\n"
    for bloc, k, adjective, party, _ in PARTIES[1:]:
        if bloc in NEVER_PARTNERS:
            continue
        out += partner(bloc, k, adjective, party)
    out += "\n# ---------------------------------------------------------------- an opposition party's scandal\n"
    out += "# News: one situation for each party, good for the player.\n"
    for bloc, _, _, party, label in PARTIES[1:]:
        out += situation(bloc, label, party)
    return out



def write_2017() -> str:
    """The 2017 model's scandals. The player's party is player_bloc (politics.toml),
    every party has its own name, and the DUP may be struck."""
    if HEAD.count("coord(bloc) <= 6 and") != 1:
        raise SystemExit("scandals: the parties a scandal may strike are not where write_2017 looks")
    head = HEAD.replace("coord(bloc) <= 6 and", "coord(bloc) <= 7 and")
    # A government's odds rise a quarter of a point a year in office, not half: the
    # Conservatives had held office seven years in 2017, and the Brexit years have questions enough.
    old = 'rises each year in office"\ntype = "real"\nunit = "1"\nvalue = 0.005\n'
    if head.count(old) != 1:
        raise SystemExit("scandals: the odds a year are not where write_2017 looks")
    head = head.replace(old, old.replace("0.005", "0.0025"))
    # The forecast of the vote runs the game's own draws. It leaves out a scandal that has not
    # struck, or it would tell the player of it years before.
    for side in ("government", "opposition"):
        old = f"rand(scandal_{side}_chance) < scandal_{side}_odds"
        if head.count(old) != 1:
            raise SystemExit("scandals: the chance of a scandal is not where write_2017 looks")
        head = head.replace(old, old + " and not look_ahead")
    own = ""
    for k, kind in enumerate(KINDS, start=1):
        own += own_kind(k, kind)
    own += GROWS
    for old, new in (("[bloc: centre_left]", "[bloc: player_bloc]"), ("coord(bloc) == 0 ", "coord(bloc) == player_bloc ")):
        if old not in own:
            raise SystemExit(f"scandals: {old!r} is not in the text")
        own = own.replace(old, new)
    # The answer that stands by a minister gives its risk as a figure: 12% a month for six
    # months (scandal_grows_odds) is 54%.
    old, new = "more may come out in the next six months", "there is a 54% chance that more comes out in the next six months"
    if own.count(old) != len(KINDS) or "value = 0.12\n" not in head:
        raise SystemExit("scandals: the words or the odds of standing by a minister are not where write_2017 looks")
    own = own.replace(old, new)
    # And its sheet has a column for it, as the deck's questions with a chance have.
    for name, *_ in KINDS:
        for k in 1, 2, 3:
            own += (f'\n[var.{name}_chance_{k}]\nlabel = "More comes out"\ndoc = "The chance that more comes out about the minister within six months"\n'
                    f'type = "real"\nunit = "1"\nphase = "politics"\nexpr = "{"1.0 - pow(1.0 - scandal_grows_odds, 6.0)" if k == 2 else "0.0"}"\n')
    out = head + "\n# ---------------------------------------------------------------- your own party's scandals\n"
    out += "# Four kinds, one drawn at random. Each answer costs something: capital and a small fall,\n"
    out += "# a risk of a larger fall later, or a longer fall now.\n" + own
    # No question when a scandal strikes a partner. In 2017 the partners keep the
    # government in office from outside it, with MPs and no ministers, so the government has no one
    # to sack; and the Brexit years have questions enough (docs/S43-PLAN.md, S43.8).
    out += "\n# ---------------------------------------------------------------- an opposition party's scandal\n"
    out += "# News: one situation for each party, good for the player.\n"
    for bloc, _, _, _, party, label in PARTIES_2017:
        out += situation(bloc, label, party)
    return out

if __name__ == "__main__":
    from pathlib import Path
    (Path(__file__).resolve().parents[2] / "models" / "uk" / "scandals.toml").write_text(write(), encoding="utf-8", newline="\n")
