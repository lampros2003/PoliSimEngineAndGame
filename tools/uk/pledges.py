"""The UK's pledges (stage S33): promises the player makes at the start of a term, each about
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

# Stage S43.8: the 2017 game's pledges, the kind of promises the parties made at the general
# election of June 2017 (in general terms). The starts are the 2017 scenarios' first month, May
# 2017 (tests/test_pledges.py checks them); each target is beyond what a term of doing nothing
# reaches by May 2022 and within what one determined plan reaches (docs/S43-PLAN.md, "S43.8, as
# built"). The same eight statistics, so the board and the cards need nothing new.
PLEDGES_2017 = [
    ("waiting_list", "int", "person", 3973736, 3800000,
     "Cut the NHS waiting list below 3.8 million"),
    # Stage S49.9: from the rebuilt records' starts (19.0% and 23.0%; they were 20.0% and 22.1%),
    # the same cuts in points. Stage S49.10: the records rebuilt again start at 16.1% and 18.3%,
    # near the published 16% and 19%; the same cuts in points from there.
    # Stage S54: 15.1% and 18.7% once disability benefits go to the homes that have them; about the same cuts.
    ("poverty_rate", "real", "1", 0.1506, 0.14,
     "Bring poverty below 14%"),
    ("child_poverty_rate", "real", "1", 0.1872, 0.165,
     "Bring child poverty below 16.5%"),
    # Stage S54: 275,000, not 250,000, which building now nears with nothing done.
    ("homes_built", "real", "home/year", 217350.0, 275000.0,
     "Build 275,000 homes a year"),
    # Stage S43.10: from the year to March 2017's 11.0 million (it was 2018's 10.6 million), the same cut.
    ("crime_incidents", "real", "incident/year", 11030000.0, 10700000.0,
     "Cut crime to 10.7 million incidents a year"),
    ("emissions", "real", "tonne/month", 47199500.0, 39166666.666666664,
     "Cut emissions to 470 million tonnes a year"),
    ("net_migration_annual", "real", "person/year", 202444.0, 100000.0,
     "Bring net migration below 100,000"),
    # Stage S43.10: £15bn, not £40bn. With a deal the deficit falls to about £22bn by 2022 of itself
    # (£15bn to £28bn), so £40bn was kept for nothing; a penny on income tax and on VAT keeps £15bn.
    # With no deal it rises to about £66bn and no plan keeps it: leaving without one costs it.
    # Stage S49.10: £8bn, not £15bn. With the benefit freeze in the law as it stood in 2017, the
    # deficit falls to about £14bn by 2022 of itself (the OBR's forecast of March 2017 had £17bn
    # for 2021-22; remembered), so £15bn was kept for nothing. The penny on income tax and on VAT
    # takes it to about £5bn.
    ("budget_balance", "money", "GBP/month", -4681025239.05, -666666666.67,
     "Cut the deficit below £8bn a year"),
]

# Stage S43.8: in the 2017 game the pledges are made in May 2017, for the general election of June,
# and count from that election to the next. `pledge_since` is the month of June's (months_elapsed
# then, as the game sets it after an election won), so they are first judged at the next one.
# Before it they weigh nothing and are not judged (`pledge_opening`), and `pledge_months_ahead`
# tells the game which election judges them.
SINCE_2017 = 2
# Stage S49.4: in the 2017 game a pledge mostly makes its issue count more (tools/uk/issues.py,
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


def pledge(row: str, ty: str, unit: str, start, target, words: str, made: str = "January 2025") -> str:
    """The parameters and values of one pledge."""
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
doc = "The change the first term's pledge asks for, from start to target: a new term asks for it again"
type = "{ty}"
unit = "{unit}"
value = {number(target - start)}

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


def write(year: str = "2024") -> str:
    """The text of pledges.toml: 2025's, or (stage S43.8) the 2017 game's."""
    pledges = PLEDGES if year == "2024" else PLEDGES_2017
    out = HEAD if year == "2024" else head_2017()
    for p in pledges:
        out += pledge(*p) if year == "2024" else pledge(*p, made="May 2017")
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
    if year == "2017":  # Stage S49.4: and the trust a broken pledge costs
        broken = " + ".join(f"select(pledge_{row} and not pledge_{row}_on_course, 1.0, 0.0)" for row, *_ in pledges)
        out += TRUST.format(trust=repr(TRUST_2017), broken=broken)
        old = f'expr = "pledge_weight * pledge_stake * ({total})"'
        out = out.replace(old, f'expr = "pledge_weight * (pledge_stake * ({total}) - pledge_trust * pledges_broken) - pledge_trust * pledges_broken_held"')
        out = out.replace('doc = "What the pledges add to the player\'s party\'s support: each on course adds, each off course takes away, over the last year before the election"',
                          'doc = "What the pledges add to the player\'s party\'s support: each on course adds, each off course takes away more, over the last year before the election; each broken at the last election takes away until the next"')
    return out


def head_2017() -> str:
    """Stage S43.8: the head for 2017: the pledges count from the general election of June 2017."""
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
