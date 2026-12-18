"""Brexit as a deck of dated questions, and the other questions of 2017 to 2019 (stage S43.3).

    python tools/uk/brexit.py [--out models/uk2017]      (normally run by tools/uk/calibrate.py)

Writes models/uk2017/brexit/mod.toml and brexit.toml (generated; do not edit). The 2017 scenarios
add it as their deck of questions (`[play.events] mod = "../brexit"`), after the cabinet and the
party's base. Its id is `events`, so its elements are named `events_...` and the game reads its
questions, their stated figures and their outcomes as it reads the 2025 deck's
(tools/uk/events.py). The 2025 deck is not in the 2017 game.

What it holds (docs/S43-PLAN.md, section 3 and "S43.3, as built"):

- Four states carry Brexit: `events_exit_month` (the month the country leaves, counted from May
  2017: 22 is March 2019), `events_talks_stage` (the rounds of talks done: 5 is the final text,
  6 a deal ratified), `events_deal_place` (where the agreed text sits on the line from 0, staying
  in the single market and customs union, to 4, leaving with no deal) and `events_brexit_stage`
  (0 a member, 1 left with a deal, 2 left with no deal, 4 stayed after a second referendum).
  A few small states keep the Commons' timetable: when the deal is next put to a vote, the
  defeats so far, a general election called, a referendum called and its odds.
- The talks are dated questions: the order of talks (July 2017), money, citizens and the border
  (December 2017), a transition (February 2018), the plan for the future (July 2018) and the
  final text (November 2018). Each answer moves the text, the party's standing, Leave and Remain
  voters (the patriots and the old; the liberals and the young), business confidence and
  political capital, and the sheet states the Commons majority the deal would then have.
- The Commons vote on the deal (January 2019) is a plain count: the governing party's seats less
  its rebels, the partners' seats where they back the text, and a few of the main opposition's MPs
  where the text sits near their line. Rebels grow as the party's standing falls and as the text
  moves from the party's own line (2.5 for the Conservatives, 1 for Labour). The sheet states each
  answer's majority, and the vote gives exactly that.
- After a lost vote, or in the month before exit day with no deal ratified: put it again, ask for
  more time, call a general election, leave with no deal, or a second referendum (odds stated:
  near nothing for the Conservatives, a long chance for Labour). The answers that carry on run a
  stated chance that the Commons votes the government down, which brings an election next month.
- Exit day: with the deal ratified the country leaves with a deal and a transition to December
  2020; without, it leaves with no deal. Exit sets the trade barriers with the EU by the deal's
  place (phased in from the end of the transition, or from exit with no deal), ends the net
  payments to the EU and lowers net migration from the EU. After exit one more question each way:
  talks on the future (with a deal) or talks to repair trade (without).
- Eight questions of 2017 to 2019 that are not Brexit, each in its month.
- The situation "Exit day" is on while the country is a member: its card shows exit day, the
  months left and the majority the deal would have now. Three more situations mark the endings.

The model's own questions wait while two others are put in the month, as the 2025 deck has it.
The sizes are judgements; tests/test_brexit.py holds what the deck does over many games.
"""

from __future__ import annotations

import argparse
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# Months counted from May 2017 (0): the game's first month is May 2017 and the election is June.
JUL_2017, AUG_2017, OCT_2017, DEC_2017 = 2, 3, 5, 7
JAN_2018, FEB_2018, MAR_2018, MAY_2018, JUN_2018, JUL_2018, OCT_2018, NOV_2018 = 8, 9, 10, 12, 13, 14, 17, 18
JAN_2019, MAR_2019, MAY_2019 = 20, 22, 24
JUN_2020 = 37
DEC_2020 = 43

# Leave and Remain voters, until their own groups come (S43.4): the patriots and voters of 50 and
# over; the liberals and voters under 35. Each a share of a voter type, from 0 to 1.
LEAVE = "(0.5 * group_member[group: patriots] + 0.5 * select(type_age >= 3, 1.0, 0.0))"
REMAIN = "(0.5 * group_member[group: liberals] + 0.5 * select(type_age <= 1, 1.0, 0.0))"
CON = "player_bloc == 1"  # the Conservative side; the Labour side else

PARAMS = [
    ("force", "int", 0, "For the checks: a question's number (from 1) that is put next month, whatever its date; 0 for none"),
    ("exit_first", "int", MAR_2019, "Exit day as the talks begin: March 2019, counted in months from May 2017"),
    ("transition_end", "int", DEC_2020, "The end of a transition after exit with a deal: December 2020"),
    ("standing_full", "real", 72.0, "The party's standing at which the fewest of its MPs rebel on the deal"),
    ("rebel_least", "real", 0.02, "The share of the party's MPs who vote against any deal"),
    ("rebel_per_point", "real", 0.003, "The share more for each point of standing under standing_full"),
    ("rebel_per_step", "real", 0.08, "The share more for each step the deal sits from the party's own line"),
    ("rebel_most", "real", 0.45, "The most of the party's MPs who rebel"),
    ("concession", "real", 0.5, "The share of the rebels won back by promising MPs a vote on the next stage"),
    ("partner_line", "real", 1.0, "Where Labour's partners (the Liberal Democrats and the SNP) want the deal"),
    ("partner_fall", "real", 0.6, "The share of Labour's partners lost for each step the deal sits harder than their line"),
    ("cross_most", "real", 0.08, "The most of the main opposition's MPs who back a deal near their own line"),
    ("cross_width", "real", 2.0, "How far from the opposition's line some of its MPs still back the deal"),
    ("remain_odds_con", "real", 0.03, "The chance a second referendum stops Brexit, called by a Conservative government"),
    ("remain_odds_lab", "real", 0.25, "The chance a second referendum stops Brexit, called by a Labour government"),
    ("barrier_most", "real", 0.10, "The trade barrier with the EU at the far end of the line (no deal)"),
]


def O(name, label, doc, effect=None, months=None, party=0.0, capital=0.0, move=None, chance=None, stated=None):
    """One answer. `effect` maps an element to a formula ({base}, {age} of its question); `party`
    and `capital` are figures or formulas; `move` how far it moves the deal's place (a number, or
    "toward" for a step to the party's own line); `chance` the odds the Commons then votes the
    government down; `stated` more columns: {kind: formula}."""
    return {"name": name, "label": label, "doc": doc, "effect": effect or {}, "months": months, "party": party,
            "capital": capital, "move": move, "chance": chance, "stated": stated or {}}


def side(con, lab) -> str:
    """A figure for each side."""
    return f"select({CON}, {num(con)}, {num(lab)})"


def num(x) -> str:
    if isinstance(x, str):
        return x
    return repr(float(x) + 0.0) if x != 0 else "0.0"


def standing(months: int, leave=0.0, remain=0.0, other="") -> str:
    """What an answer does to Leave and Remain voters for some months: a government_standing effect."""
    parts = []
    if leave:
        parts.append(f"{num(leave)} * {LEAVE}")
    if remain:
        parts.append(f"{num(remain)} * {REMAIN}")
    if other:
        parts.append(other)
    return "{base} + select({age} < %d, %s, 0.0)" % (months, " + ".join(parts))


def exit_after(kind: str, a: str) -> str:
    """Exit day after an answer given in month `a`: a vote always comes at least a month before it."""
    return {"again": f"max(events_exit_month, {a} + 2)",
            "time": f"max(events_exit_month + round(events_extension), {a} + 4)",
            "election": f"max(events_exit_month, {a} + 3)",
            "referendum": f"max(events_exit_month, {a} + 6)"}[kind]


def moves_exit(kind: str) -> str:
    """How far an answer put next month moves exit day, in months: the sheet's figure."""
    return f"1.0 * ({exit_after(kind, 'events_month + 1')} - events_exit_month)"


def confidence(k: float) -> str:
    """The chance the Commons votes the government down after an answer that carries on: more for
    each defeat of the deal past the first, and none in the first year of a Parliament."""
    return f"select(months_since_election < 12 or election_now, 0.0, clamp({num(k)} + 0.2 * max(events_defeats - 1, 0), 0.0, 0.9))"


# ------------------------------------------------------------------------ the questions
# Neither turning point has been answered with no deal (4) or a referendum (5): a later one may come.
NOT_DECIDED = "not (events_crossroads_choice >= 4 or events_deadline_choice == 4)"

# `month`: the month it is put (from May 2017); `start`: a condition of its own in place of a
# date; `brexit`: a round of the talks (it sets events_talks_stage to `stage`).
QUESTIONS = [
    {"name": "talks_open", "brexit": True, "month": JUL_2017, "stage": 1,
     "label": "Brexit talks: the order of business",
     "doc": "Talks on leaving the EU have begun. The EU's chief negotiator wants the money, citizens' rights and the Irish border settled before any talk of trade. Your back benchers want trade on the table from the start",
     "plate": {"icon": "handshake", "tone": "blue", "beside": ["trade", "trade"]},
     "options": [
         O("accept", "Accept the EU's order", "Business is reassured for six months. Leave voters see a climbdown",
           {"business_confidence_target": "{base} + select({age} < 6, 2.0, 0.0)",
            "government_standing": standing(6, leave=-0.01)}, move=-0.25),
         O("insist", "Insist on trade talks now", "The talks stall over the summer. Business confidence falls for six months. Leave voters approve",
           {"business_confidence_target": "{base} - select({age} < 6, 3.0, 0.0)",
            "government_standing": standing(6, leave=0.01)}, move=0.25, capital=5.0)]},
    {"name": "cladding", "month": AUG_2017,
     "label": "Unsafe cladding",
     "doc": "Since the tower block fire in west London in June, tests have found cladding that fails safety checks on many tall blocks of flats. Councils, housing associations and owners ask who will pay to take it down",
     "plate": {"icon": "homes", "tone": "brick", "beside": ["housing", "housing"]},
     "options": [
         O("pay", "Pay for social housing blocks", "Public investment is 0.3% higher for two years, about £0.4bn a year. Renters think better of the government for a year",
           {"public_investment": "round({base} * select({age} < 24, 1.003, 1.0))",
            "government_standing": standing(12, other="0.01 * group_member[group: renters]")}, capital=4.0),
         O("owners", "Make the owners pay", "Nothing is spent. Owners pass costs to leaseholders. Renters and voters in the cities think less of the government for a year",
           {"government_standing": standing(12, other="0.0 - 0.015 * group_member[group: renters] - 0.005 * group_member[group: town]")},
           party=side(3.0, -6.0)),
         O("inquiry", "Wait for the public inquiry", "Nothing is spent for now. Renters think less of the government for a year. Your MPs in the cities are uneasy",
           {"government_standing": standing(12, other="0.0 - 0.01 * group_member[group: renters]")}, party=side(-2.0, -8.0))]},
    {"name": "credit_wait", "month": OCT_2017,
     "label": "The wait for Universal Credit",
     "doc": "New claimants of Universal Credit wait about six weeks for their first payment. Charities, and some of your own MPs, report rent arrears where it has rolled out",
     "plate": {"icon": "universal-credit", "tone": "brick", "beside": ["poverty", "poverty"]},
     "options": [
         O("pause", "Pause the rollout", "Benefits are 0.3% higher for a year, about £0.6bn. Voters on low incomes think better of the government for a year",
           {"benefits": "round({base} * select({age} < 12, 1.003, 1.0))",
            "government_standing": standing(12, other="select(type_quintile == 0, 0.015, 0.0)")}, capital=8.0, party=side(-6.0, 6.0)),
         O("shorten", "Cut the wait by a week", "Benefits are 0.2% higher for a year, about £0.4bn. Voters on low incomes think a little better of the government",
           {"benefits": "round({base} * select({age} < 12, 1.002, 1.0))",
            "government_standing": standing(12, other="select(type_quintile == 0, 0.008, 0.0)")}, capital=3.0),
         O("hold", "Hold course", "Nothing is spent. Voters on low incomes think less of the government for a year",
           {"government_standing": standing(12, other="select(type_quintile == 0, -0.015, 0.0)")}, party=side(3.0, -8.0))]},
    {"name": "money_border", "brexit": True, "month": DEC_2017, "stage": 2,
     "label": "Brexit talks: money, citizens and the border",
     "doc": "The EU asks for a settlement of £35bn to £39bn over several years, rights for its citizens here, and a guarantee of no hard border in Ireland. Unionists in Northern Ireland oppose any guarantee that sets it apart from the rest of the country",
     "plate": {"icon": "money-stack", "tone": "blue", "beside": ["handshake", "handshake"]},
     "options": [
         O("all", "Agree all three", "Talks on trade can begin. Business confidence rises for a year. The DUP will not back a deal with the guarantee unless it is bought",
           {"business_confidence_target": "{base} + select({age} < 12, 3.0, 0.0)",
            "government_standing": standing(12, leave=-0.01, remain=0.005)}, move=-0.5),
         O("no_border", "Agree the money, not the guarantee", "The talks drag on into the new year",
           {"business_confidence_target": "{base} - select({age} < 6, 1.0, 0.0)"}, capital=8.0),
         O("refuse", "Refuse to pay", "The talks stall. Business confidence falls for a year. Leave voters approve; Remain voters do not",
           {"business_confidence_target": "{base} - select({age} < 12, 4.0, 0.0)",
            "government_standing": standing(12, leave=0.01, remain=-0.01)}, move=0.5, capital=4.0)]},
    {"name": "contractor", "month": JAN_2018,
     "label": "A contractor collapses",
     "doc": "One of the largest firms that builds and runs public services has gone into liquidation. Its staff work in schools, prisons, hospitals and on the railways. Its debts are larger than anyone said",
     "plate": {"icon": "foundry", "tone": "brick", "beside": ["jobs", "jobs"]},
     "options": [
         O("keep", "Pay to keep its contracts running", "Public purchases are 0.3% higher for six months, about £0.5bn. Services carry on",
           {"procurement": "round({base} * select({age} < 6, 1.003, 1.0))"}, capital=4.0),
         O("in_house", "Bring its services in house", "Public pay is 0.2% higher for good, about £0.4bn a year. Business confidence falls for six months. A fight with the Treasury",
           {"public_pay": "round({base} * 1.002)", "business_confidence_target": "{base} - select({age} < 6, 2.0, 0.0)"},
           capital=6.0, party=side(-6.0, 8.0)),
         O("let_go", "Let other firms bid for the work", "Nothing is spent. Public services are 1% worse for six months. People in work think less of the government",
           {"service_target": "select({age} < 6, {base} * 0.99, {base})", "government_standing": standing(6, other="-0.01 * type_in_work")},
           party=side(3.0, -6.0))]},
    {"name": "transition", "brexit": True, "month": FEB_2018, "stage": 3,
     "label": "Brexit talks: a transition",
     "doc": "The EU offers a transition after exit day, to the end of 2020, under its rules with no say in them. Business wants it. Some of your MPs say it leaves the country bound by rules it cannot change",
     "plate": {"icon": "trade", "tone": "blue", "beside": ["business-confidence", "business-confidence"]},
     "options": [
         O("accept", "Accept the transition", "Trade with the EU stays as it is until the end of 2020. Business confidence rises for a year. Leave voters are uneasy",
           {"business_confidence_target": "{base} + select({age} < 12, 4.0, 0.0)",
            "government_standing": standing(12, leave=-0.01)}, move=-0.25),
         O("shorter", "Ask for a shorter one", "Months of haggling. Business confidence rises a little",
           {"business_confidence_target": "{base} + select({age} < 12, 1.0, 0.0)"}, capital=6.0),
         O("none", "No transition", "Trade barriers start on exit day. Business investment is 1% lower for good. Leave voters approve",
           {"business_investment": "round({base} * 0.99)", "business_confidence_target": "{base} - select({age} < 12, 5.0, 0.0)",
            "government_standing": standing(12, leave=0.015, remain=-0.01)}, move=0.5)]},
    {"name": "nerve_agent", "month": MAR_2018,
     "label": "A nerve agent attack",
     "doc": "A former Russian intelligence officer and his daughter were poisoned with a nerve agent in an English city. Your security advisers say the Russian state is responsible",
     "plate": {"icon": "defence", "tone": "brick", "beside": ["police", "police"]},
     "options": [
         O("expel", "Expel diplomats and impose sanctions", "Exports are 0.1% lower for a year. Patriots think better of the government for six months",
           {"exports": "round({base} * select({age} < 12, 0.999, 1.0))",
            "government_standing": standing(6, other="0.015 * group_member[group: patriots]")}, capital=5.0),
         O("allies", "Act with allies, step by step", "A joint statement and a few measures. Patriots think a little better of the government",
           {"government_standing": standing(6, other="0.005 * group_member[group: patriots]")}, capital=2.0),
         O("wait", "Wait for proof", "Nothing is done for now. Patriots think less of the government for six months",
           {"government_standing": standing(6, other="-0.015 * group_member[group: patriots]")}, party=-5.0)]},
    {"name": "nhs_birthday", "month": MAY_2018,
     "label": "The NHS at 70",
     "doc": "The NHS turns 70 in July. Its leaders ask for a funding settlement for the next five years. Health economists say it needs about 3.3% a year more to stand still, and 4% to improve. Growth alone will not pay for it",
     "plate": {"icon": "hospital", "tone": "blue", "beside": ["money-stack", "money-stack"]},
     "options": [
         O("full", "3.4% a year for five years", "Public purchases are 2% higher for good, about £4.6bn a year. Hospitals treat 4% more patients",
           {"procurement": "round({base} * 1.02)", "treatments": "{base} * 1.04"}, party=side(-3.0, 5.0)),
         O("smaller", "2% a year", "Public purchases are 1% higher for good, about £2.3bn a year. Hospitals treat 2% more patients",
           {"procurement": "round({base} * 1.01)", "treatments": "{base} * 1.02"}),
         O("none", "No new settlement", "Nothing is spent. Voters of 65 and over think less of the government for a year",
           {"government_standing": standing(12, other="select(type_age == 4, -0.02, 0.0)")}, party=side(2.0, -8.0))]},
    {"name": "runway", "month": JUN_2018,
     "label": "A third runway at Heathrow",
     "doc": "The Commons votes this month on a new runway at Heathrow. Business and the unions back it. MPs under the flight path and environmental groups oppose it",
     "plate": {"icon": "transport", "tone": "ink", "beside": ["emissions", "jobs"]},
     "options": [
         O("back", "Back it", "Business investment is 0.3% higher for good. Emissions per pound fall 0.05% a year less. Environmentalists think less of the government",
           {"business_investment": "round({base} * 1.003)", "emission_intensity": "{base} * 1.0005",
            "government_standing": standing(12, other="-0.015 * group_member[group: environmentalists]")}, capital=3.0),
         O("delay", "Delay for more study", "Business confidence falls for six months",
           {"business_confidence_target": "{base} - select({age} < 6, 1.0, 0.0)"}),
         O("drop", "Drop it", "Business confidence falls for a year. Environmentalists think better of the government",
           {"business_confidence_target": "{base} - select({age} < 12, 3.0, 0.0)",
            "government_standing": standing(12, other="0.01 * group_member[group: environmentalists]")}, party=-3.0)]},
    {"name": "future_plan", "brexit": True, "month": JUL_2018, "stage": 4,
     "label": "Brexit talks: the plan for the future",
     "doc": "The cabinet meets to agree what the country will ask for in trade after Brexit. Ministers on both sides of the argument threaten to resign",
     "plate": {"icon": "government", "tone": "blue", "beside": ["trade", "trade"]},
     "options": [
         O("close", "Stay close to EU rules on goods", "Business confidence rises for a year. Leave voters feel let down",
           {"business_confidence_target": "{base} + select({age} < 12, 3.0, 0.0)",
            "government_standing": standing(12, leave=-0.015, remain=0.005)}, move=-0.5),
         O("free_trade", "Ask for a free trade deal", "Business confidence falls for a year. Leave voters approve",
           {"business_confidence_target": "{base} - select({age} < 12, 2.0, 0.0)",
            "government_standing": standing(12, leave=0.01, remain=-0.01)}, move=0.5),
         O("vague", "Keep the plan vague", "The cabinet holds together, for now. Business confidence falls a little",
           {"business_confidence_target": "{base} - select({age} < 6, 1.0, 0.0)"}, capital=8.0)]},
    {"name": "budget_2018", "month": OCT_2018,
     "label": "The Budget: an end to austerity?",
     "doc": "The Chancellor's Budget is this month. Borrowing has come in lower than forecast. The party wants to tell voters the years of cuts are over",
     "plate": {"icon": "balance", "tone": "blue", "beside": ["money-stack", "money-stack"]},
     "options": [
         O("services", "Spend more on services", "Public purchases are 1% higher for two years, about £2.4bn a year",
           {"procurement": "round({base} * select({age} < 24, 1.01, 1.0))"}, party=side(4.0, 8.0)),
         O("tax", "Cut taxes for middle earners", "Receipts are 1% lower for two years, about £1bn a year. Voters on middle incomes think better of the government",
           {"other_receipts": "round({base} * select({age} < 24, 0.99, 1.0))",
            "government_standing": standing(12, other="select(type_quintile >= 1 and type_quintile <= 3, 0.01, 0.0)")}, party=side(6.0, -4.0)),
         O("bank", "Keep it to cut borrowing", "Borrowing is lower. The party is let down", party=-6.0)]},
    {"name": "final_text", "brexit": True, "month": NOV_2018, "stage": 5,
     "label": "Brexit talks: the final text",
     "doc": "Negotiators have agreed the text of a withdrawal agreement and a declaration on the future. The Commons will vote on it. Your Chief Whip warns that many of your MPs will vote against it",
     "plate": {"icon": "law", "tone": "blue", "beside": ["parliament", "parliament"]},
     "options": [
         O("sign", "Sign it", "The text goes to the Commons in January. Business confidence rises for six months",
           {"business_confidence_target": "{base} + select({age} < 6, 2.0, 0.0)"}),
         O("reopen", "Reopen the talks", "The text moves toward your party's line. The vote waits until February. Business confidence falls for six months",
           {"business_confidence_target": "{base} - select({age} < 6, 3.0, 0.0)"}, move="toward", capital=10.0),
         O("say", "Sign it, and promise MPs a say on the future", "Half of the rebels come back for the vote in January",
           capital=12.0)]},
    # The Commons votes on the deal: put in the month the timetable says (events_vote_due).
    {"name": "deal_vote", "brexit": True, "start": "events_brexit_stage == 0 and events_month + 1 == events_vote_due_next and events_talks_stage >= 5 and events_talks_stage < 6", "again": 1,
     "label": "The Commons votes on the deal",
     "doc": "The deal goes to the Commons this month. Your Chief Whip has counted the votes",
     "plate": {"icon": "parliament", "tone": "blue", "beside": ["vote", "vote"]},
     "options": [
         O("now", "Put it to the vote", "The Commons votes as the whips count it. The whips call in favours", capital=3.0),
         O("partner", "Buy your partners' votes", "£1bn over two years for the nations your partners speak for. Subsidies are 2% higher for two years. Voters there think better of the government for a year. Your back benchers are glad of the votes",
           {"subsidies": "round({base} * select({age} < 24, 1.02, 1.0))",
            "government_standing": standing(12, other=f"select({CON}, select(type_region == 11, 0.05, 0.0), select(type_region == 10, 0.03, 0.0))")}, capital=5.0, party=3.0),
         O("say", "Promise MPs a vote on the next stage", "Half of the rebels come back. Both wings of the party will hold you to it",
           capital=12.0, party=-3.0),
         O("delay", "Delay the vote", "The vote comes in two months, if exit day is not first. Business confidence falls for six months",
           {"business_confidence_target": "{base} - select({age} < 6, 2.0, 0.0)"}, party=-5.0)]},
    # After the Commons votes the deal down. Only here can a second referendum be called.
    {"name": "crossroads", "brexit": True, "turn": True, "again": 1,
     "start": f"events_brexit_stage == 0 and events_talks_stage < 6 and {NOT_DECIDED} and events_lost_now",
     "label": "Brexit: no deal ratified",
     "doc": "The Commons has not passed the deal and exit day is close. Without a ratified deal or more time, the country leaves the EU with no deal",
     "plate": {"icon": "vote", "tone": "brick", "beside": ["parliament", "parliament"]},
     "outcomes": ["Confidence vote won", "Confidence vote lost"],
     "options": [
         O("again", "Vote again", "Changes won in Brussels move the text toward your party's line. The vote is next month, and exit day waits for it if it must",
           move=0.25, capital=6.0, party=-4.0, chance=confidence(0.45), stated={"exit": moves_exit("again")}),
         O("time", "Ask for more time", "Exit day moves. The vote comes again in three months. Leave voters are angry for a year",
           {"government_standing": standing(12, leave=-0.025)}, capital=8.0, party=side(-10.0, -2.0), chance=confidence(0.55),
           stated={"exit": moves_exit("time")}),
         O("election", "Call an election", "The election is next month, and exit day moves three months on. The new Commons then votes on the deal. The party rallies for the campaign, which spends capital",
           capital=10.0, party=side(8.0, 5.0), stated={"exit": moves_exit("election")}),
         O("no_deal", "Leave with no deal", "The country leaves on exit day. Business confidence falls for a year. Remain voters are angry",
           {"business_confidence_target": "{base} - select({age} < 12, 8.0, 0.0)",
            "government_standing": standing(12, leave=0.01, remain=-0.03)}, capital=3.0, party=side(6.0, -20.0), chance=confidence(0.65)),
         O("referendum", "Second referendum", "The vote is in four months, and exit day waits for it. If Leave wins again, the deal stands. If the government falls first, there is no vote. Leave voters are angry for a year",
           {"government_standing": standing(12, leave=-0.03, remain=0.02)}, capital=20.0, party=side(-30.0, -6.0), chance=confidence(side(0.7, 0.4)),
           stated={"exit": moves_exit("referendum"), "remain": side("events_remain_odds_con", "events_remain_odds_lab")})]},
    # The month before exit day with no vote held in time: the same choices but a referendum.
    {"name": "deadline", "brexit": True, "turn": True, "again": 1,
     "start": (f"events_brexit_stage == 0 and events_talks_stage < 6 and {NOT_DECIDED} and not events_lost_now and not events_passed_now"
               " and events_month + 2 == events_exit_next and (events_vote_due_next <= events_month or events_vote_due_next >= events_exit_next)"),
     "label": "Brexit: exit day is close",
     "doc": "Exit day is next month and the Commons has not voted on the deal. Without a ratified deal or more time, the country leaves the EU with no deal",
     "plate": {"icon": "vote", "tone": "brick", "beside": ["parliament", "parliament"]},
     "outcomes": ["Confidence vote won", "Confidence vote lost"],
     "options": [
         O("again", "Put it to a vote", "Changes won in Brussels move the text toward your party's line. The vote is next month, and exit day waits for it if it must",
           move=0.25, capital=6.0, party=-4.0, chance=confidence(0.35), stated={"exit": moves_exit("again")}),
         O("time", "Ask for more time", "Exit day moves. The vote comes again in three months. Leave voters are angry for a year",
           {"government_standing": standing(12, leave=-0.025)}, capital=8.0, party=side(-10.0, -2.0), chance=confidence(0.45),
           stated={"exit": moves_exit("time")}),
         O("election", "Call an election", "The election is next month, and exit day moves three months on. The new Commons then votes on the deal. The party rallies for the campaign, which spends capital",
           capital=10.0, party=side(8.0, 5.0), stated={"exit": moves_exit("election")}),
         O("no_deal", "Leave with no deal", "The country leaves on exit day. Business confidence falls for a year. Remain voters are angry",
           {"business_confidence_target": "{base} - select({age} < 12, 8.0, 0.0)",
            "government_standing": standing(12, leave=0.01, remain=-0.03)}, capital=3.0, party=side(6.0, -20.0), chance=confidence(0.55))]},
    # After exit.
    {"name": "future_talks", "brexit": True, "start": "events_brexit_stage == 1 and events_month + 1 == events_exit_month + 4",
     "label": "Brexit: talks on the future",
     "doc": "The country has left with a deal and the transition runs to the end of 2020. Talks on trade after it begin. The EU offers a close deal if the country keeps to its rules",
     "plate": {"icon": "trade", "tone": "blue", "beside": ["exports", "exports"]},
     "options": [
         O("close", "A close deal, on EU rules", "Fewer barriers after 2020. Business confidence rises for a year. Leave voters feel let down",
           {"business_confidence_target": "{base} + select({age} < 12, 3.0, 0.0)",
            "government_standing": standing(12, leave=-0.02, remain=0.01)}, move=-1.0),
         O("basic", "A basic free trade deal", "More barriers after 2020. Leave voters approve",
           {"government_standing": standing(12, leave=0.01, remain=-0.01)}, move=0.5, capital=4.0),
         O("walk", "Walk away at the end of 2020", "Full barriers after 2020. Business confidence falls for a year",
           {"business_confidence_target": "{base} - select({age} < 12, 6.0, 0.0)",
            "government_standing": standing(12, leave=0.015, remain=-0.03)}, move=4.0)]},
    {"name": "repair_talks", "brexit": True, "start": "events_brexit_stage == 2 and events_month + 1 == events_exit_month + 3",
     "label": "After no deal: talks to repair trade",
     "doc": "Three months after leaving with no deal, lorries queue at the ports and trade with the EU is down. The EU will talk, if the country pays what it owes and keeps the Irish border open",
     "plate": {"icon": "trade-barriers", "tone": "brick", "beside": ["exports", "exports"]},
     "options": [
         O("deal", "Pay and seek a basic deal", "Barriers fall by a quarter. Subsidies are 4% higher for two years, about £1.3bn a year. Business confidence rises for a year. Leave voters feel let down",
           {"subsidies": "round({base} * select({age} < 24, 1.04, 1.0))",
            "business_confidence_target": "{base} + select({age} < 12, 4.0, 0.0)",
            "government_standing": standing(12, leave=-0.02)}, move=-1.0, capital=8.0),
         O("small", "Small deals on flights and haulage", "Barriers fall by a tenth. Business confidence rises a little for a year",
           {"business_confidence_target": "{base} + select({age} < 12, 1.0, 0.0)"},
           move=-0.4, capital=4.0),
         O("world", "Trade on world rules", "Nothing changes. Exports are 1% lower for a year. Business confidence falls for a year. Leave voters approve",
           {"exports": "round({base} * select({age} < 12, 0.99, 1.0))",
            "business_confidence_target": "{base} - select({age} < 12, 3.0, 0.0)",
            "government_standing": standing(12, leave=0.01)})]},
    {"name": "transition_ends", "brexit": True, "start": f"events_brexit_stage == 1 and events_transition_choice != 3 and events_month + 1 == {JUN_2020}",
     "label": "Brexit: the end of the transition",
     "doc": "The transition ends in December. This month is the last chance to extend it. Business asks for more time to prepare; Leave voters want it over",
     "plate": {"icon": "trade-barriers", "tone": "blue", "beside": ["business-confidence", "business-confidence"]},
     "options": [
         O("extend", "Extend it by a year", "Trade with the EU stays as it is until the end of 2021, and payments to the EU go on a year longer. Leave voters are angry for a year",
           {"government_standing": standing(12, leave=-0.02),
            "business_confidence_target": "{base} + select({age} < 12, 2.0, 0.0)"}, capital=6.0, party=side(-8.0, 2.0)),
         O("end", "End it in December", "Barriers start in January. Business confidence falls for six months. Leave voters approve",
           {"government_standing": standing(12, leave=0.01),
            "business_confidence_target": "{base} - select({age} < 6, 2.0, 0.0)"}, party=side(4.0, -2.0))]},
    {"name": "conference", "start": f"mod(events_month + 1, 12) == 4 and not events_talks_busy and months_to_election > 2", "again": 11,
     "label": "The party conference",
     "doc": "The party meets for its conference this month. Your speech closes it",
     "plate": {"icon": "podium", "tone": "blue", "beside": ["group-trade-unionists", "people"]},
     "options": [
         O("members", "A speech to the members", "The hall cheers. Voters in the middle think a little less of the government for six months",
           {"government_standing": standing(6, other="select(type_quintile >= 2 and type_quintile <= 3, -0.01, 0.0)")}, party=10.0),
         O("country", "A speech to the country", "The hall is cool. Voters think a little better of the government for six months",
           {"government_standing": standing(6, other="0.008")}, party=-6.0)]},
    {"name": "net_zero", "month": MAY_2019,
     "label": "A net zero target",
     "doc": "The government's climate advisers recommend a legal target of net zero emissions by 2050. School pupils have been striking for the climate on Fridays",
     "plate": {"icon": "emissions", "tone": "sage", "beside": ["wind", "wind"]},
     "options": [
         O("law", "Put net zero by 2050 into law", "Emissions per pound fall a further 0.1% a year. Public investment is 0.5% higher for good. The young and environmentalists approve",
           {"emission_intensity": "{base} * 0.999", "public_investment": "round({base} * 1.005)",
            "government_standing": standing(24, other="select(type_age <= 1, 0.01, 0.0) + 0.01 * group_member[group: environmentalists]"),
            "business_confidence_target": "{base} - select({age} < 6, 1.0, 0.0)"}, capital=4.0, party=side(-2.0, 4.0)),
         O("goal", "A goal, not a law", "Environmentalists think a little better of the government",
           {"government_standing": standing(12, other="0.005 * group_member[group: environmentalists]")}, capital=2.0),
         O("keep", "Keep the present target", "The young and environmentalists think less of the government for a year",
           {"government_standing": standing(12, other="select(type_age <= 1, -0.01, 0.0) - 0.01 * group_member[group: environmentalists]")},
           party=side(2.0, -6.0))]},
]

# The model's own questions that do not fit 2017 to 2019 (docs/S43-PLAN.md, 6.1): no fuel protests in
# the period, and the jump in energy prices came in 2021 (stage S43.9 dates it).
OFF = ["fuel_protest", "energy_shock"]

HEAD = '''# Brexit and the questions of 2017 to 2019 (stage S43.3). GENERATED by tools/uk/brexit.py; do not edit.
#
# A mod of the 2017 model, added by the game as its deck of questions ([play.events]), after the
# cabinet and the party's base. Its id is "events", so its elements are events_...
# tools/uk/brexit.py says what each part does.
'''


def number(x: float) -> str:
    return repr(float(x) + 0.0) if x != 0 else "0.0"


def majority(dp: str, st: str, paid: str = "false", conc: str = "0.0") -> str:
    """The Commons majority for the deal (ayes less noes) with the text at `dp`, the party's standing
    `st`, the partners paid or not, and `conc` of the concession made (0 or 1)."""
    rebels = (f"clamp(events_rebel_least + events_rebel_per_point * max(events_standing_full - ({st}), 0.0)"
              f" + events_rebel_per_step * abs(({dp}) - events_own_line), 0.0, events_rebel_most) * (1.0 - events_concession * ({conc}))")
    partner = (f"select({paid}, 1.0, select({CON}, select(events_guarantee, 0.0, 1.0),"
               f" clamp(1.0 - events_partner_fall * max(({dp}) - events_partner_line, 0.0), 0.0, 1.0)))")
    cross = f"events_cross_most * clamp(1.0 - abs(({dp}) - events_rival_line) / events_cross_width, 0.0, 1.0)"
    ayes = f"(events_own_seats * (1.0 - {rebels}) + events_partner_seats * {partner} + events_rival_seats * {cross})"
    return f"round(2.0 * {ayes} - events_total_seats)"


def chain(cases: list[str], var: str) -> str:
    """A formula that is the k-th case where `var` is k (from 1), else nought."""
    out = "0.0"
    for k in range(len(cases), 0, -1):
        out = f"select({var} == {k}, {cases[k - 1]}, {out})"
    return out


def moved(q: dict, o: dict) -> str:
    """The deal's place after an answer, as a formula of its place now."""
    if o["move"] is None:
        return "events_deal_place"
    if o["move"] == "toward":
        return "clamp(events_deal_place + clamp(events_own_line - events_deal_place, -0.5, 0.5), 0.0, 4.0)"
    if q.get("turn"):  # changes won toward the party's own line
        return f"clamp(events_deal_place + clamp(events_own_line - events_deal_place, {-o['move']}, {o['move']}), 0.0, 4.0)"
    return f"clamp(events_deal_place + {number(o['move'])}, 0.0, 4.0)"


def others(out_dir: Path) -> list[tuple[str, str, int | None, bool]]:
    """Every other question the game has: (name, start, again_after, whether it waits for room), the
    scandals and the party's challenge first, then the model's own (each opens only while `_room`)."""
    found = []
    for path, room in [(out_dir / "scandals.toml", False), (out_dir / "party" / "party.toml", False),
                       (out_dir / "dilemmas.toml", True)]:
        for name, d in tomllib.loads(path.read_text(encoding="utf-8")).get("dilemma", {}).items():
            if room and f"{name}_room" not in d["start"]:
                raise SystemExit(f"brexit: the question {name} does not wait for room ({name}_room)")
            found.append((name, d["start"], d.get("again_after"), room))
    return found


def write(out_dir: Path) -> tuple[str, str]:
    """The text of the mod's mod.toml and brexit.toml."""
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
            lines.append(f"{k} = {v}")
        lines.append("")

    def var(name, ty, expr, doc=None, label=None, plain=None, unit="1", initial=None):
        add("var", name, label=label, doc=doc, type=ty, unit=unit, plain=plain, phase="politics", initial=initial, expr=expr)

    def state(name, ty, initial, nxt, doc=None, label=None, unit="1"):
        add("state", name, label=label, doc=doc, type=ty, unit=unit, phase="politics", initial=initial, next=nxt)

    for q in QUESTIONS:
        if any(o["chance"] for o in q["options"]):
            lines.append(f"[stream.events_{q['name']}_luck]\n")
    lines.append("[stream.events_referendum_luck]\n")

    lines.append("# ---------------------------------------------------------------- sizes\n")
    for name, ty, value, doc in PARAMS:
        add("param", f"events_{name}", doc=doc, type=ty, unit="1", value=value)
    add("param", "events_eu_payments", type="money", unit="GBP/month", value=750000000,
        doc="Net payments to the EU a month, about £9bn a year (2017 prices): they end at exit")
    add("param", "events_eu_migration", type="real", unit="person/year", value=80000.0,
        doc="How much lower net migration from the EU is once free movement ends (about 100,000 a year came in the year to June 2017)")

    # ------------------------------------------------------------------ the Commons
    lines.append("# ---------------------------------------------------------------- the Commons and the line\n")
    var("events_month", "int", "months_elapsed - 1", doc="The month being run, counted from May 2017 (0)")
    var("events_own_line", "real", f"select({CON}, 2.5, 1.0)", doc="Where the governing party wants the deal, on the line from 0 (stay in the single market and customs union) to 4 (no deal)")
    var("events_rival_line", "real", f"select({CON}, 1.0, 2.5)", doc="Where the main opposition party wants the deal")
    var("events_own_seats", "real", unit="seat", expr="1.0 * seats[bloc: player_bloc]", doc="The governing party's seats")
    var("events_partner_seats", "real", unit="seat", expr="1.0 * sum(select(governing and coord(bloc) != player_bloc, seats, 0), bloc)", doc="The seats of the parties that support the government")
    var("events_rival_seats", "real", unit="seat", expr="1.0 * seats[bloc: 1 - player_bloc]", doc="The main opposition party's seats")
    var("events_total_seats", "real", unit="seat", expr="1.0 * sum(seats, bloc)", doc="The seats taken in the Commons")
    var("events_guarantee", "bool", "events_money_border_choice == 1", doc="Whether the text holds the guarantee on the Irish border")
    var("events_majority_now", "real", f"select(events_stage_next == 0 and events_talks_stage < 6 and not events_passed_now, {majority('events_deal_place', 'party_standing_new')}, 0.0)",
        label="Majority for the deal", unit="seat",
        doc="Ayes less noes if the deal were put to the Commons now, as the whips count it")
    var("events_months_left", "int", "select(events_stage_next == 0, max(events_exit_next - events_month, 0), 0)",
        label="Months to exit day", doc="Months until the country leaves the EU, this one counted")
    var("events_extension", "real", "select(events_exit_month > events_exit_first, 3.0, 7.0)",
        doc="How far more time moves exit day: seven months the first time, three after")

    # ------------------------------------------------------------------ what the other questions do
    lines.append("# ---------------------------------------------------------------- the other questions\n")
    terms, rooms = [], []
    for name, start, again, room in others(out_dir):
        guard = f"{name}_choice == 0" if again is None else f"({name}_choice == 0 or {name}_age + 1 >= {again})"
        var(f"events_opens_{name}", "int", f"select(select({name}_open, {name} == 0, ({start}) and {guard}), 1, 0)",
            doc="Whether this question is put next month (1) or not (0)")
        if room:
            rooms.append((name, " + ".join(terms) or "0"))
        terms.append(f"events_opens_{name}")
    var("events_others", "int", " + ".join(terms), doc="How many of the game's other questions are put next month")
    firm = [f"events_opens_{name}" for name, _s, _a, room in others(out_dir) if not room]
    var("events_firm_others", "int", " + ".join(firm) or "0", doc="How many scandals and challenges to your leadership are put next month (they wait for nothing)")

    # ------------------------------------------------------------------ each question
    party_terms, capital_terms = [], []
    dilemmas = []
    brexit_starts = []
    for i, q in enumerate(QUESTIONS, 1):
        n = f"events_{q['name']}"
        opts = q["options"]
        lines.append(f"# ---------------------------------------------------------------- {q['label']}\n")
        # A question put once (no `again`) may still be put again by events_force, for the checks.
        again = q.get("again")
        guard_force = f"not {n}_open and ({n}_choice == 0 or {n}_age + 1 >= {again or 1})"
        guard_open = guard_force if again is not None else f"not {n}_open and {n}_choice == 0"
        if q.get("start"):
            when = q["start"]
        elif q.get("brexit"):
            when = f"events_month + 1 == {q['month']} and events_brexit_stage == 0"
        else:
            # A question of the years waits a month or two while two others are put.
            when = (f"events_month + 1 >= {q['month']} and events_month + 1 <= {q['month'] + 2}"
                    f" and events_firm_others + events_brexit_opening < 2")
        var(f"{n}_starts", "bool",
            f"select(events_force > 0, events_force == {i} and {guard_force}, player_governs and ({when}) and {guard_open})",
            doc="Whether the question is put next month")
        if q.get("brexit"):
            brexit_starts.append(f"select({n}_starts, 1, 0)")
        now = f"{n}_age == 0"

        def stated(kind: str, label: str, values: list[str], plain=True, unit="1"):
            for k, v in enumerate(values, 1):
                var(f"{n}_{kind}_{k}", "real", v, label=label, plain=(plain and unit == "1") or None, unit=unit, initial=0.0,
                    doc=f"What the answer {opts[k - 1]['label']} does to it")
            var(f"{n}_{kind}_done", "real", f"select({now}, {chain([f'prev({n}_{kind}_{k})' for k in range(1, len(values) + 1)], f'{n}_choice')}, 0.0)",
                label=label, plain=(plain and unit == "1") or None, unit=unit, doc="What the answer given this month did to it")

        # The party's standing: an answer's own figure, and where it moves the text, a point for each
        # step toward or away from the party's line (16 for a whole step).
        parties = []
        for o in opts:
            p = num(o["party"])
            if q.get("brexit") and o["move"] is not None:
                p = f"({p} + 16.0 * (abs(events_deal_place - events_own_line) - abs({moved(q, o)} - events_own_line)))"
            parties.append(p)
        if any(p != "0.0" for p in parties):
            stated("party", "Party", [f"round({p})" for p in parties])
            party_terms.append(f"{n}_party_done")
        if any(o["capital"] for o in opts):
            stated("capital", "Political capital", [num(-o["capital"]) if not isinstance(o["capital"], str) else f"0.0 - {o['capital']}" for o in opts])
            capital_terms.append(f"{n}_capital_done")
        # The majority the deal would have in the Commons after the answer (for the vote itself: the
        # majority it gets, or nothing for a delay).
        if q["name"] == "deal_vote":
            st = "party_standing_new"
            said = "select(events_final_text_choice == 3, 1.0, 0.0)"  # MPs promised a say at the final text
            votes = [majority("events_deal_place", st, conc=said), majority("events_deal_place", st, paid="true", conc=said),
                     majority("events_deal_place", st, conc="1.0"), "0.0"]
            stated("majority", "Majority for the deal", votes, unit="seat")
        elif q.get("brexit") and not q.get("turn") and q["name"] not in ("future_talks", "repair_talks", "transition_ends"):
            votes = []
            for k, o in enumerate(opts):
                if q.get("turn") and o["name"] != "again":
                    votes.append("0.0")
                    continue
                conc = "1.0" if (q["name"] == "final_text" and o["name"] == "say") else "0.0"
                votes.append(majority(moved(q, o), f"party_standing_new + {parties[k]}", conc=conc))
            stated("majority", "Majority for the deal", votes, unit="seat")
        # After exit: the barriers to trade with the EU each answer leads to, once phased in.
        if q["name"] in ("future_talks", "repair_talks"):
            stated("barrier", "Barriers to EU trade, in the end", [f"events_barrier_most * {moved(q, o)} / 4.0" for o in opts])
        kinds = {}
        for o in opts:
            for kind in o["stated"]:
                kinds.setdefault(kind, None)
        for kind in kinds:
            label = {"exit": "Exit day moves", "remain": "Chance Brexit is stopped"}[kind]
            stated(kind, label, [o["stated"].get(kind, "0.0") for o in opts])
        if any(o["chance"] for o in opts):
            label = "Chance the government falls"
            for k, o in enumerate(opts, 1):
                var(f"{n}_chance_{k}", "real", o["chance"] or "0.0", label=label, initial=0.0, doc=f"The chance the Commons votes the government down with the answer {o['label']}")
            used = chain([f"prev({n}_chance_{k})" for k in range(1, len(opts) + 1)], f"{n}_choice")
            var(f"{n}_chance_done", "real", f"select({now}, {used}, 0.0)", label=label, doc="The chance the answer given this month met")
            var(f"{n}_lost", "bool", f"{now} and {n}_choice > 0 and rand({n}_luck) < {n}_chance_done and not look_ahead",
                label="Confidence vote lost", doc="Whether the Commons voted the government down this month")

        # The dilemma.
        dilemma = [f"[dilemma.{n}]", f'label = "{q["label"]}"', f'doc = "{q["doc"]}"', f'start = "{n}_starts"']
        dilemma.append(f"again_after = {again or 1}")
        dilemma.append("")
        for k, o in enumerate(opts, 1):
            dilemma += [f"[[dilemma.{n}.option]]", f'name = "{o["name"]}"', f'label = "{o["label"]}"', f'doc = "{o["doc"]}"']
            if o["months"]:
                dilemma.append(f"months = {o['months']}")
            effect = {}
            for target, formula in o["effect"].items():
                effect[target] = formula
            if effect:
                parts = []
                for target, formula in effect.items():
                    formula = formula.replace("{age}", f"{n}_age")
                    parts.append(f'{target} = "{formula}"')
                dilemma.append("effect = { " + ", ".join(parts) + " }")
            dilemma.append("")
        dilemmas += dilemma

    var("events_brexit_opening", "int", " + ".join(brexit_starts) or "0", doc="How many Brexit questions are put next month")

    # ------------------------------------------------------------------ the vote and the timetable
    lines.append("# ---------------------------------------------------------------- the vote and the timetable\n")
    v = "events_deal_vote"
    var("events_vote_majority", "real", unit="seat", expr=f"select({v}_age == 0 and {v}_choice >= 1 and {v}_choice <= 3, {v}_majority_done, 0.0)",
        doc="The majority the deal got in the Commons this month (nought for no vote)")
    var("events_passed_now", "bool", f"{v}_age == 0 and {v}_choice >= 1 and {v}_choice <= 3 and {v}_majority_done > 0.0",
        doc="Whether the Commons passed the deal this month")
    var("events_lost_now", "bool", f"{v}_age == 0 and {v}_choice >= 1 and {v}_choice <= 3 and {v}_majority_done <= 0.0",
        doc="Whether the Commons voted the deal down this month")
    c = "events_crossroads"
    var("events_turn", "int", "select(events_crossroads_age == 0, events_crossroads_choice, select(events_deadline_age == 0, events_deadline_choice, 0))",
        doc="The answer given this month at a turning point (after a lost vote, or with exit day close): 1 again, 2 more time, 3 an election, 4 no deal, 5 a referendum")
    answered = "events_turn"
    var("events_fell", "bool", "events_crossroads_lost or events_deadline_lost", doc="Whether the Commons voted the government down this month")
    var("events_remain_won", "bool",
        "events_referendum_month > 0 and events_month == events_referendum_month and rand(events_referendum_luck) < events_referendum_odds and not look_ahead",
        doc="Whether a second referendum stopped Brexit this month")
    var("events_referendum_now", "bool", "events_referendum_month > 0 and events_month == events_referendum_month",
        doc="Whether a second referendum is held this month")
    # The talks: each round answered sets its stage; a vote passed, or Leave winning a referendum, ratifies.
    talks = "events_talks_stage"
    for q in [q for q in QUESTIONS if q.get("stage")]:
        talks = f"select(events_{q['name']}_age == 0 and events_{q['name']}_choice > 0, max({talks}, {q['stage']}), {talks})"
    talks = f"select(events_passed_now or events_referendum_now and not events_remain_won, 6, select({answered} == 1, max({talks}, 5), {talks}))"
    state("events_talks_stage", "int", 0, talks, label="Brexit talks",
          doc="The rounds of talks done: 1 the order of talks, 2 money and the border, 3 a transition, 4 the plan for the future, 5 the final text, 6 a deal ratified")
    place = "events_deal_place"
    for q in QUESTIONS:
        if not q.get("brexit"):
            continue
        for k, o in enumerate(q["options"], 1):
            if o["move"] is not None:
                place = f"select(events_{q['name']}_age == 0 and events_{q['name']}_choice == {k}, {moved(q, o)}, {place})"
    # Leaving with no deal puts the text at the far end: the barriers then fall only through talks.
    place = f"select(events_brexit_stage == 0 and events_month >= events_exit_next and not (events_talks_stage >= 6 or events_passed_now), 4.0, {place})"
    state("events_deal_place", "real", 2.0, place, label="The deal's place",
          doc="Where the agreed text sits on the line from 0 (stay in the single market and customs union) to 4 (leave with no deal)")
    var("events_talks_busy", "bool", "events_brexit_stage == 0 and events_talks_stage >= 1",
        doc="Whether the Brexit talks are under way: the model's own questions wait until they end")
    state("events_mine_last", "int", 0, "events_brexit_opening + events_dated_opening",
          doc="How many of this deck's questions were put last month")
    state("events_defeats", "int", 0, "select(election_now, 0, events_defeats + select(events_lost_now, 1, 0))", doc="How many times this Parliament has voted the deal down")
    # When the deal is next put to the vote: January (February after reopening the talks) for the
    # final text; a month on after a delay or a new try; three months on after more time; after an
    # election, the month after it.
    ft = "events_final_text"
    due = (f"select({ft}_age == 0 and {ft}_choice > 0, events_month + select({ft}_choice == 2, 3, 2),"
           f" select({v}_age == 0 and {v}_choice == 4, events_month + 2,"
           f" select({answered} == 1, events_month + 1, select({answered} == 2, events_month + 3,"
           f" select({answered} == 3 or events_fell, events_month + 2, select({answered} >= 4, 0, events_vote_due))))))")
    var("events_vote_due_next", "int", due, doc="The month the deal is next put to the Commons, after this month's answers")
    state("events_vote_due", "int", 0, "events_vote_due_next", doc="The month the deal is next put to the Commons, counted from May 2017; 0 for none")
    # Exit day: more time, a short delay so that a vote put next month comes before it, an election
    # (three months on) and a referendum (six months on) move it.
    exit_next = (f"select(events_brexit_stage != 0, events_exit_month,"
                 f" select({answered} == 2, {exit_after('time', 'events_month')},"
                 f" select({answered} == 3 or events_fell, {exit_after('election', 'events_month')},"
                 f" select({answered} == 5, {exit_after('referendum', 'events_month')},"
                 f" select({answered} == 1, {exit_after('again', 'events_month')},"
                 f" events_exit_month)))))")
    var("events_exit_next", "int", exit_next,
        doc="Exit day, after this month's answers")
    state("events_exit_month", "int", MAR_2019, "events_exit_next", label="Exit day",
          doc="The month the country leaves the EU, counted from May 2017 (22 is March 2019)")
    state("events_election_month", "int", 0, f"select({answered} == 3 or events_fell, events_month + 1, events_election_month)",
          doc="The month of a general election called early, counted from May 2017; 0 for none")
    state("events_referendum_month", "int", 0, f"select(events_fell, 0, select({answered} == 5, events_month + 4, events_referendum_month))",
          doc="The month of a second referendum, counted from May 2017; 0 for none")
    state("events_referendum_odds", "real", 0.0, f"select({answered} == 5, prev({c}_remain_5), events_referendum_odds)",
          doc="The chance the second referendum stops Brexit, as stated when it was called")
    stage = ("select(events_brexit_stage != 0, events_brexit_stage, select(events_remain_won, 4,"
             " select(events_month >= events_exit_next, select(events_talks_stage >= 6 or events_passed_now, 1, 2), 0)))")
    var("events_stage_next", "int", stage, doc="Where Brexit stands after this month: as events_brexit_stage")
    state("events_brexit_stage", "int", 0, "events_stage_next", label="Brexit",
          doc="0 a member of the EU, 1 left with a deal, 2 left with no deal, 4 stayed after a second referendum")

    # ------------------------------------------------------------------ what leaving does
    lines.append("# ---------------------------------------------------------------- what leaving does\n")
    var("events_out_months", "real",
        "select(events_brexit_stage == 2, 1.0 * (events_month - events_exit_month),"
        " select(events_brexit_stage == 1, 1.0 * (events_month - select(events_transition_choice == 3, events_exit_month,"
        " events_transition_end + select(events_transition_ends_choice == 1, 12, 0))), -1.0))",
        doc="Months since trade with the EU changed: since exit with no deal (or with no transition), since the end of the transition with a deal")
    var("events_barrier", "real",
        "events_barrier_most * events_deal_place / 4.0 * clamp(events_out_months / select(events_brexit_stage == 2, 12.0, 36.0), 0.0, 1.0)",
        label="Barriers to EU trade", plain=True, initial=0.0,
        doc="Barriers on trade with the EU from leaving, as a share of prices: by the deal's place (0.10 with no deal), phased in over three years from the end of the transition, or over a year after no deal")
    var("events_free_movement_ended", "real", "clamp(events_out_months / 24.0, 0.0, 1.0)", initial=0.0,
        doc="How far the end of free movement has worked through, over two years")
    var("events_payments_ended", "bool", "events_out_months >= 0.0", initial=False, doc="Whether net payments to the EU have ended")

    add("situation", "events_exit_clock", label="Exit day",
        doc="The country leaves the EU on exit day, with the deal the Commons passes or with none",
        start="events_brexit_stage == 0 and months_elapsed >= 1", end="events_brexit_stage != 0")
    add("situation", "events_left_deal", label="Left the EU with a deal", good=True,
        doc="The country has left the EU with a deal. Trade stays as it was until the transition ends",
        start="events_brexit_stage == 1")
    add("situation", "events_left_no_deal", label="Left the EU with no deal",
        doc="The country has left the EU with no deal. Barriers to trade with the EU rise over a year",
        start="events_brexit_stage == 2")
    add("situation", "events_stayed", label="Brexit stopped", good=True,
        doc="A second referendum voted to remain in the EU",
        start="events_brexit_stage == 4")

    lines.append("# ---------------------------------------------------------------- what the answers did, together\n")
    var("events_party_now", "real", " + ".join(party_terms) or "0.0", label="Your decisions",
        doc="What the answers given this month did to your party's standing", plain=True)
    var("events_capital_now", "real", " + ".join(capital_terms) or "0.0",
        doc="What the answers given this month added to the political capital earned (a cost is below nought)", plain=True)
    var("events_force_unused", "int", "events_force", doc="The force switch, read so that it is in every run")

    lines.append("# ---------------------------------------------------------------- the questions\n")
    lines += dilemmas

    lines.append("# ---------------------------------------------------------------- into the model\n")
    # The model's own questions wait while two others are put in the month, and while one of this
    # deck's is put this month or was last month: in the Brexit years they come later, into the quiet.
    lines.append("# A question of the model's own waits while two others are put in the month, or one of these this month or last.")
    for name, before in rooms:
        if name in OFF:
            lines.append(f'[patch.var.{name}_room]\nexpr = "false"\n')
            continue
        lines.append(f'[patch.var.{name}_room]\nexpr = "{before} + 2 * (events_brexit_opening + events_dated_opening + events_mine_last) < 2 and not events_talks_busy"\n')
    lines.append('[patch.var.party_standing_new]\nexpr = "clamp({base} + select(party_begun, events_party_now, 0.0), 0.0, 100.0)"\n')
    lines.append('[patch.var.capital_earned]\nexpr = "{base} + events_capital_now"\n')
    lines.append('[patch.var.election_now]\nexpr = "{base} or events_election_month > 0 and events_month == events_election_month"\n')
    lines.append('[patch.var.partner_barrier]\nexpr = "{base} + select(coord(partner) == 0, prev(events_barrier), 0.0)"\n')
    lines.append('[patch.flow.transfers_abroad]\nexpr = "round({base} - select(prev(events_payments_ended), events_eu_payments * trend_index, 0.0))"\n')
    lines.append('[patch.var.policy_migration_factor]\nexpr = "{base} - prev(events_free_movement_ended) * events_eu_migration / (year * per_step(sum(net_migration, region)))"\n')
    text = "\n".join(lines).rstrip() + "\n"
    dated = " + ".join(f"select(events_{q['name']}_starts, 1, 0)" for q in QUESTIONS if not q.get("brexit")) or "0"
    text = text.replace("[var.events_brexit_opening]", f'[var.events_dated_opening]\ndoc = "How many questions of the years are put next month"\ntype = "int"\nunit = "1"\nphase = "politics"\nexpr = "{dated}"\n\n[var.events_brexit_opening]', 1)
    mod = ('# The Brexit years (stage S43.3). GENERATED by tools/uk/brexit.py; do not edit.\n'
           '[mod]\nid = "events"\nname = "The Brexit years"\nversion = "1.0"\nmodel = "uk"\n'
           'description = "Brexit as dated questions, a vote in the Commons and exit day, and the other questions of 2017 to 2019."\nfiles = ["brexit.toml"]\n')
    return mod, text


def plates() -> dict:
    """Each question's plate, for the scenario's [play.plates]."""
    return {f"events_{q['name']}": q["plate"] for q in QUESTIONS}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--out", type=Path, default=ROOT / "models" / "uk2017")
    args = parser.parse_args()
    mod, text = write(args.out)
    (args.out / "brexit").mkdir(parents=True, exist_ok=True)
    (args.out / "brexit" / "mod.toml").write_text(mod, encoding="utf-8", newline="\n")
    (args.out / "brexit" / "brexit.toml").write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
