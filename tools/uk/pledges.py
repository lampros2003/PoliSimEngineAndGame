"""The UK's pledges: promises the player makes at the start of a term, each about
one statistic on the board, with a target to reach by the election.

    python tools/uk/pledges.py          (normally run by tools/uk/calibrate.py)

Writes the text of models/uk/pledges.toml (generated; do not edit). Everything is in the
model's own terms. A pledge is made by a parameter (`pledge_<statistic>`, false unless a game
sets it when it starts), so a game with none is the game as it was: no state, no lever and no
random draw is added, and the recorded runs keep their hashes. The voters' utility
(tools/uk/voters.py) adds `pledge_effect` to the player's party.

- Progress: how far the statistic has moved from where it stood in January 2025 towards its
  target, as a share of the way (0 where it started, 1 at the target).
- On course: progress at least the share of the term that has gone, the straight line from
  where it stood to the target at the election.
- The stakes: over the last year before the election each pledge on course adds to the
  player's party's support, and each off course takes the same away, growing month by month
  to its whole size at the election (about 1.5 points of the vote each). At the election a
  pledge on course has met its target: it is kept.
- No verdict for the first months: progress shows, but a pledge is judged on course or off
  only from `pledge_grace` months into the term (`pledge_judged`), once a bill has had time to
  work through the model's lags.
- A new term: after winning an election the game sets the parameters again during the run
  (`pledge_since`, each pledge's start and goal): the same change asked again, from where each
  statistic stands then (`pledge_<statistic>_change`).

The targets were set by playing the 2025 scenario (docs/S33-PLAN.md, S33.1; tests/test_pledges.py
holds them): each is beyond what a term of doing nothing reaches and within what one
determined plan reaches, with a margin.
"""

from __future__ import annotations

import re

# (statistic, type, unit, where it stood in January 2025, target, the pledge in words).
# The starts are the 2025 scenario's first month (tests/test_pledges.py checks them). Money is
# in pounds, as the model's money parameters are written.
PLEDGES = [
    ("waiting_list", "int", "person", 7454709, 6500000,
     "Cut the NHS waiting list to 6.5 million"),
    ("poverty_rate", "real", "1", 0.19840941898636172, 0.19,
     "Bring poverty below 19%"),
    ("child_poverty_rate", "real", "1", 0.21302137968912954, 0.185,
     "Bring child poverty below 18.5%"),
    ("homes_built", "real", "home/year", 221070.0, 250000.0,
     "Build 250,000 homes a year"),
    ("crime_incidents", "real", "incident/year", 9200000.0, 8900000.0,
     "Cut crime to 8.9 million incidents a year"),
    ("emissions", "real", "tonne/month", 39815083.333333336, 34500000.0,
     "Cut emissions to 414 million tonnes a year"),
    ("net_migration_annual", "real", "person/year", 739015.0, 650000.0,
     "Bring net migration below 650,000"),
    ("budget_balance", "money", "GBP/month", -12380151787.40, -11666666666.67,
     "Cut the deficit below £140bn a year"),
]

# The 2017 game's pledges, the kind of promises the parties made at the general
# election of June 2017 (in general terms). The starts are the 2017 scenarios' first month, May
# 2017 (tests/test_pledges.py checks them); each target is beyond what a term of doing nothing
# reaches by May 2022 and within what one or two plain bills reach, so that a promise made in good faith can be
# kept: three broken pledges cost a term about three points of the vote. The same eight statistics, so the board and the cards need nothing new.
PLEDGES_2017 = [
    ("waiting_list", "int", "person", 3973736, 4900000,
     # A pledge to hold it back (HELD). With nothing done the list is about 5.0 million by May 2022, 5% more for
     # health brings about 4.8 million and 8% more 4.7 million. It was to be cut to 3.8 million, which 8% did
     # while money cut the list five times as fast as it did in England (tools/uk/nhs.py).
     "Keep the NHS waiting list below 4.9 million"),
    # With nothing done poverty rises to about 16.7% and child poverty to about 23%, as the benefit freeze and
    # the two-child limit bite. Ending both holds them near where they stood; a larger child element beside
    # them brings each below its target: 14.8% and 18.4% with 15% more on it. They were 14.7% and 18%, which
    # took 30% more, a fourth bill.
    ("poverty_rate", "real", "1", 0.1506, 0.149,
     "Bring poverty below 14.9%"),
    ("child_poverty_rate", "real", "1", 0.1872, 0.185,
     "Bring child poverty below 18.5%"),
    # With nothing done building levels off at about 244,000; easing planning rules by one step brings
    # about 261,000. The Conservatives' own promise for 2022 was about 250,000 a year. It was 275,000.
    ("homes_built", "real", "home/year", 217350.0, 250000.0,
     "Build 250,000 homes a year"),
    # With nothing done crime is about 11.1 million. 10,000 more police bring 10.86 million, a tenth more
    # for police and courts 10.79 million. It was 10.85 million, which those police missed by a hair.
    ("crime_incidents", "real", "incident/year", 11030000.0, 10900000.0,
     "Cut crime to 10.9 million incidents a year"),
    # It is 17% down in five years. The government's own projections had 10% to 12% down from 2017 to 2022 (Energy and emissions
    # projections 2017, annex A: existing policies and the reference scenario; read), and 16% in 2019's. With nothing done the game
    # has 489 to 494 million tonnes with a deal, 13% down. After no deal, for a government that still holds office in 2022, output
    # is lower and it has 470 to 473 million. A carbon budget is a fixed total in law, so a recession does make it easier: the goal
    # stays fixed and is set under what the recession brings. It was 470 million, then 474, which doing nothing then kept.
    ("emissions", "real", "tonne/month", 47199500.0, 39000000.0,
     "Cut emissions to 468 million tonnes a year"),
    # With nothing done 146,000 to 213,000; a visa salary threshold of £35,000 brings 113,000 to 140,000.
    # It was 100,000, the "tens of thousands" of 2017, which that threshold never reached.
    ("net_migration_annual", "real", "person/year", 202444.0, 125000.0,
     "Bring net migration below 125,000"),
    # The government's own plan when it went to the country, on the measure the game uses: £16.8bn for 2021-22 (OBR,
    # Economic and fiscal outlook, March 2017, table 1.2; read), and £20.0bn more once student loans, a correction to
    # corporation tax and public pension funds are counted as the ONS has counted them since September 2019 (OBR,
    # Restated March 2019 forecast, table 1.9; read): £36.8bn. It was £30bn, which no plan of the time came to.
    # With nothing done and a deal the deficit is about £36bn in 2022, close to that plan, and more with no deal. The pledge
    # was £35bn, when nothing done came to £41bn: the State Pension age did not yet rise by law (stage S98), which takes
    # £5bn off. £32bn asks for tax rises again: it is kept with a penny on income tax and lost in some games with £5bn more for police.
    ("budget_balance", "money", "GBP/month", -4681025239.05, -2666666666.67,
     "Cut the deficit below £32bn a year"),
]

# The change a later term asks for, where the first's would not do. With nothing done the waiting list grows
# 0.97m in the five years from May 2017, 0.82m in the next five and 0.65m in the five after, so the first
# limit, 0.93m, was kept by doing nothing.
LATER = {"waiting_list": 600000}
# Net migration's later pledges ask for a fifth less than the figure then. The first's change again, 77,000, came to a
# target of 15,600 in a third term. The highest visa threshold holds it at 36,000 to 47,000 a year: a fifth less than 146,000
# (nothing done) is 117,000, which a threshold of £35,000 brings, and a fifth less than 47,000 is 37,000.
# Emissions' ask for the fall the UK has promised: 68% below 1990 by 2030 (its Nationally Determined Contribution, December
# 2020; read). They were 426.5 million tonnes in 2021, 47.6% below 1990 (final figures, February 2023; read), so nine years are
# to take 39% off, and five years at that rate 24%. The first's change again, 92 million tonnes, was met by doing nothing where
# the net zero law had passed.
SHARE = {"net_migration_annual": 0.2, "emissions": 0.24}
# Three have a published goal, and a later pledge asks for no more than that. The first's change again asked for 330,000 homes
# a year of a player who had 297,000, and for a surplus of one who had cut the deficit. Near the goal the pledge is not offered:
# planning rules eased, or wind farms built, in the term before would keep it alone.
# - Homes: 300,000 a year (HM Treasury, Autumn Budget 2017; read). Not offered within a tenth of it.
# - The deficit: the government's own plan when it went to the country, as in 2017: 1.1% of GDP in 2026-27 (OBR, Economic and
#   fiscal outlook, March 2022; read). Not offered within a tenth of it.
# - Emissions: 2030's, 68% below 1990. Not offered once the 24% would pass it.
HOMES_GOAL = 300000.0
DEFICIT_GOAL = 0.011
EMISSIONS_GOAL = 0.32 / 0.524 * 426.5e6 / 12.0  # tonnes a month
NEAR = 0.1
GOAL = {"homes_built": ("The most homes a year a new term's pledge asks for", "home/year", HOMES_GOAL),
        "emissions": ("The least emissions a new term's pledge asks for", "tonne/month", float(round(EMISSIONS_GOAL)))}
# The pledges of 2017 to hold a statistic back, not to bring it down (`held`).
HELD = ("waiting_list",)

# In the 2017 game the pledges are made in May 2017, for the general election of June,
# and count from that election to the next. `pledge_since` is the month of June's (months_elapsed
# then, as the game sets it after an election won), so they are first judged at the next one.
# Before it they weigh nothing and are not judged (`pledge_opening`), and `pledge_months_ahead`
# tells the game which election judges them.
SINCE_2017 = 2
# In the 2017 game a pledge mostly makes its issue count more (tools/uk/issues.py,
# pledge_salience). Its own stake is small: three kept are worth at most about 1.5 points (the
# owner's decision). A broken one also costs trust with every voter, from the last year before
# the election until the next one (docs/S49-PLAN.md, "S49.3 to S49.5, as built"). Measured over
# 16 seeds a wing: three kept add about 1.0 point; three broken take about 2.9. At 0.028 or less
# a One Nation term of doing nothing kept office in 12 of 16.
STAKE_2017 = 0.015
TRUST_2017 = 0.035
TRUST = '''
# Stage S49.4: a pledge broken costs trust with every voter: over the last year as it goes off
# course, and from the election that judged it until the next one.
[param.pledge_trust]
doc = "What each pledge broken takes from the player's party's support, beside its stake, until the next election"
type = "real"
unit = "1"
value = {trust}

[var.pledges_broken]
doc = "How many of the pledges made are off course"
type = "real"
unit = "1"
phase = "politics"
expr = "{broken}"

[state.pledges_broken_held]
doc = "The pledges broken at the last election, which cost trust until the next one"
type = "real"
unit = "1"
phase = "politics"
initial = 0.0
next = "select(election_now, select(pledge_weight > 0.99, pledges_broken, 0.0), pledges_broken_held)"
'''
OPENING_2017 = '''
# Stage S43.8: the pledges are made in May 2017, before the general election of June. They count
# from that election (pledge_since) and weigh nothing until it is past.
[var.pledge_opening]
doc = "Whether the pledges were made for the general election still to come this month or next, and count from it"
type = "bool"
unit = "1"
phase = "politics"
expr = "months_elapsed <= pledge_since"

[var.pledge_months_ahead]
doc = "Months to the general election at which the pledges are judged: past the coming election while they count from it"
type = "int"
unit = "1"
phase = "politics"
expr = "select(pledge_opening, months_to_election + parliament_months, months_to_election)"
'''

HEAD = '''# Pledges (stage S33). GENERATED by tools/uk/pledges.py; do not edit.
#
# A pledge is a promise about one statistic: a target to reach by the election. The game sets
# `pledge_<statistic>` to true for the pledges the player makes when the game starts; with
# none set nothing here touches the run. Each pledge's progress is how far the statistic has
# moved from where it stood in January 2025 towards its target (0 to 1). It is on course while
# its progress is at least the share of the term gone. Over the last year before the election
# each pledge on course adds pledge_stake to the player's party's utility and each off course
# takes it away, growing to its whole size at the election (politics.toml adds pledge_effect
# to the voters' choice). At the election a pledge on course is kept. No pledge is judged in the
# first pledge_grace months of a term (pledge_judged). After an election won the game sets the
# parameters again for the new term, during the run: pledge_since, and each pledge's start and
# goal (the same change, pledge_<statistic>_change, from where the statistic stands). The
# targets and the size are measured: models/uk/POLICIES.md, "Pledges".

# Stage S33: the month the pledges count from (months_elapsed, less one, when they were made):
# 0 for the first term; a game sets it again for a new term.
[param.pledge_since]
doc = "The month the pledges were made in, counted as months_elapsed less one: 0 for the first term"
type = "int"
unit = "1"
value = 0

# A bill takes months to show in most statistics (the lags of the model): no verdict before.
[param.pledge_grace]
doc = "The months into the term before a pledge is judged on course or off"
type = "int"
unit = "1"
value = 6

# About 1.5 points of the vote for each pledge at the election (tests/test_pledges.py).
[param.pledge_stake]
doc = "What each pledge kept adds to the player's party's support at the election, and each pledge broken takes away"
type = "real"
unit = "1"
value = 0.08

[param.pledge_months]
doc = "The months before the election over which the stakes grow to their whole size"
type = "int"
unit = "1"
value = 12

# The term the pledges were made for: until the election that ends it, that month included.
[var.pledge_term]
doc = "Whether the term in which the pledges were made is still running"
type = "bool"
unit = "1"
phase = "politics"
expr = "months_since_election >= months_elapsed - pledge_since"

[var.pledge_judged]
doc = "Whether the pledges are judged on course or off yet: from some months into the term to its election"
type = "bool"
unit = "1"
phase = "politics"
expr = "pledge_term and months_elapsed - 1 - pledge_since >= pledge_grace"

# The share of the term gone: nought in the first month, one at the election.
[var.pledge_line]
label = "Share of the term gone"
doc = "How far a pledge should have come by now to be on course: the share of the term gone"
type = "real"
unit = "1"
phase = "politics"
expr = "select(pledge_term, 1.0 - safe_div(months_to_election, months_to_election + months_elapsed - 1 - pledge_since, 0.0), 1.0)"

[var.pledge_weight]
doc = "How much of the pledges' stakes counts now: nought until a year before the election, then rising to one"
type = "real"
unit = "1"
phase = "politics"
expr = "select(pledge_term, clamp((pledge_months - months_to_election) / pledge_months, 0.0, 1.0), 0.0)"
'''


def pledge(row: str, ty: str, unit: str, start, target, words: str, made: str = "January 2025", later=None) -> str:
    """The parameters and values of one pledge. `later`: the change a later term asks for, where it is not the first's."""
    stride = ("The change the first term's pledge asks for, from start to target: a new term asks for it again" if later is None
              else "The change a later term's pledge asks for, from where the statistic stands then")
    def number(x) -> str:
        if ty == "int":
            return str(int(x))
        if ty == "money":
            return f"{x:.2f}"
        return repr(float(x))
    return f'''
# ---------------------------------------------------------------- {words}

[param.pledge_{row}]
doc = "Whether the government has pledged: {words}"
type = "bool"
unit = "1"
value = false

[param.pledge_{row}_start]
doc = "Where the statistic stood when the pledge was made: {made} for the first term"
type = "{ty}"
unit = "{unit}"
value = {number(start)}

[param.pledge_{row}_goal]
doc = "The pledge's target"
type = "{ty}"
unit = "{unit}"
value = {number(target)}

[param.pledge_{row}_stride]
doc = "{stride}"
type = "{ty}"
unit = "{unit}"
value = {number(target - start if later is None else later)}

[var.pledge_{row}_change]
doc = "The change a pledge asks for in a term, from where the statistic stands to the target"
type = "{ty}"
unit = "{unit}"
phase = "politics"
expr = "pledge_{row}_stride"

[var.pledge_{row}_taken]
label = "{words}"
doc = "Whether the government has made this pledge"
type = "bool"
unit = "1"
phase = "politics"
expr = "pledge_{row}"

[var.pledge_{row}_target]
label = "Target: {words}"
type = "{ty}"
unit = "{unit}"
phase = "politics"
expr = "pledge_{row}_goal"

[var.pledge_{row}_progress]
label = "Progress: {words}"
doc = "How far the statistic has come from where it stood towards the target: nought where it started, one at the target"
type = "real"
unit = "1"
plain = true  # below nought when the statistic has moved away from the target, past one beyond it
phase = "politics"
expr = "({row} - pledge_{row}_start) / (pledge_{row}_goal - pledge_{row}_start)"

[var.pledge_{row}_on_course]
label = "On course: {words}"
doc = "Whether the statistic has come as far as the share of the term gone; at the election, whether the target is met"
type = "bool"
unit = "1"
phase = "politics"
expr = "pledge_{row}_progress >= pledge_line"
'''


def held(text: str, row: str) -> str:
    """A pledge whose target lies past where the statistic stood, the way it drifts by itself: on course while
    it has drifted no further than the straight line from the start to the target. Less drift is more progress."""
    old = f"({row} - pledge_{row}_start) / (pledge_{row}_goal - pledge_{row}_start)"
    if text.count(old) != 1:
        raise SystemExit(f"pledges: the progress of {row} is not there once")
    text = text.replace(old, f"2.0 * pledge_line - {old}")
    old = "How far the statistic has come from where it stood towards the target: nought where it started, one at the target"
    return text.replace(old, "How well the statistic is held back: the share of the term gone when it stands on the "
                             "straight line to the target, more when it is better, one at the target at the election")


def asks(text: str, row: str, change: str, stride: tuple | None = None, offered: str | None = None) -> str:
    """A pledge whose later terms ask for `change`, not the first term's again: `stride` is what its parameter holds then
    (doc, unit, value). `offered`: a new term offers it only while this holds."""
    if stride:
        text, n = re.subn(rf'(\[param\.pledge_{row}_stride\]\n)doc = .*\ntype = .*\nunit = .*\nvalue = .*\n',
                          lambda m: f'{m[1]}doc = "{stride[0]}"\ntype = "real"\nunit = "{stride[1]}"\nvalue = {stride[2]!r}\n', text)
        if n != 1:
            raise SystemExit(f"pledges: the stride of {row} is not there once")
    old = f'expr = "pledge_{row}_stride"'
    if text.count(old) != 1:
        raise SystemExit(f"pledges: the change of {row} is not there once")
    text = text.replace(old, f'expr = "{change}"')
    return text if offered is None else text + f'''
[var.pledge_{row}_open]
doc = "Whether a new term offers this pledge: not once the statistic is near the goal the pledge is for"
type = "bool"
unit = "1"
phase = "politics"
expr = "{offered}"
'''


def later_terms(text: str, row: str) -> str:
    """The pledge on `row` as a later term makes it."""
    stride, most = f"pledge_{row}_stride", f"pledge_{row}_most"
    if row in SHARE:
        text = asks(text, row, f"0.0 - {stride} * {row}", ("The share a new term asks off the statistic, from where it stands then", "1", SHARE[row]),
                    f"(1.0 - {stride}) * {row} > {most}" if row == "emissions" else "true")  # tools/uk/brexit.py says when
    if row == "homes_built":
        text = asks(text, row, f"min({stride}, {most} - {row})", offered=f"{row} < {1 - NEAR} * {most}")
    if row == "budget_balance":
        text = asks(text, row, f"round(0.0 - {stride} * gdp) - {row}", ("The deficit a new term's pledge asks for, as a share of GDP", "1", DEFICIT_GOAL),
                    f"{row} < 0.0 - {1 + NEAR} * {stride} * gdp")
    if row in GOAL:
        text += f'''
[param.{most}]
doc = "{GOAL[row][0]}"
type = "real"
unit = "{GOAL[row][1]}"
value = {GOAL[row][2]!r}
'''
    return text


def write(year: str = "2024") -> str:
    """The text of pledges.toml: 2025's, or the 2017 game's."""
    if year == "2024":
        pledges = PLEDGES
        out = HEAD + "".join(pledge(*p) for p in pledges)
    else:
        pledges, out = PLEDGES_2017, head_2017()
        for p in pledges:
            text = pledge(*p, made="May 2017", later=LATER.get(p[0]))
            text = later_terms(text, p[0])
            out += held(text, p[0]) if p[0] in HELD else text
    made = " + ".join(f"select(pledge_{row}, 1, 0)" for row, *_ in pledges)
    total = " + ".join(f"select(pledge_{row}, select(pledge_{row}_on_course, 1.0, -1.0), 0.0)" for row, *_ in pledges)
    out += f'''
# ---------------------------------------------------------------- the stakes

[var.pledges_made]
doc = "How many pledges the government has made"
type = "int"
unit = "1"
phase = "politics"
expr = "{made}"

[var.pledge_effect]
label = "Pledges"
doc = "What the pledges add to the player's party's support: each on course adds, each off course takes away, over the last year before the election"
type = "real"
unit = "1"
phase = "politics"
expr = "pledge_weight * pledge_stake * ({total})"
'''
    if year == "2017":  # And the trust a broken pledge costs
        broken = " + ".join(f"select(pledge_{row} and not pledge_{row}_on_course, 1.0, 0.0)" for row, *_ in pledges)
        out += TRUST.format(trust=repr(TRUST_2017), broken=broken)
        old = f'expr = "pledge_weight * pledge_stake * ({total})"'
        out = out.replace(old, f'expr = "pledge_weight * (pledge_stake * ({total}) - pledge_trust * pledges_broken) - pledge_trust * pledges_broken_held"')
        out = out.replace('doc = "What the pledges add to the player\'s party\'s support: each on course adds, each off course takes away, over the last year before the election"',
                          'doc = "What the pledges add to the player\'s party\'s support: each on course adds, each off course takes away more, over the last year before the election; each broken at the last election takes away until the next"')
    return out


def head_2017() -> str:
    """The head for 2017: the pledges count from the general election of June 2017."""
    out = HEAD.replace("where it stood in January 2025", "where it stood in May 2017")
    for old, new in (
            ('expr = "select(pledge_term, 1.0 - safe_div(months_to_election, months_to_election + months_elapsed - 1 - pledge_since, 0.0), 1.0)"',
             'expr = "select(pledge_opening, 0.0, select(pledge_term, 1.0 - safe_div(months_to_election, months_to_election + months_elapsed - 1 - pledge_since, 0.0), 1.0))"'),
            ('expr = "select(pledge_term, clamp((pledge_months - months_to_election) / pledge_months, 0.0, 1.0), 0.0)"',
             'expr = "select(pledge_term and not pledge_opening, clamp((pledge_months - months_to_election) / pledge_months, 0.0, 1.0), 0.0)"'),
            ('unit = "1"\nvalue = 0\n', f'unit = "1"\nvalue = {SINCE_2017}\n'),
            ('# About 1.5 points of the vote for each pledge at the election (tests/test_pledges.py).\n',
             '# Stage S49.4: small; a pledge mostly makes its issue count more (tools/uk/issues.py).\n'),
            ('unit = "1"\nvalue = 0.08\n', f'unit = "1"\nvalue = {STAKE_2017!r}\n')):
        if out.count(old) != 1:
            raise SystemExit(f"pledges: {old!r} is not in the head once")
        out = out.replace(old, new)
    return out + OPENING_2017


if __name__ == "__main__":
    from pathlib import Path
    (Path(__file__).resolve().parents[2] / "models" / "uk" / "pledges.toml").write_text(write(), encoding="utf-8", newline="\n")
