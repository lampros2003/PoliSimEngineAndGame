"""More questions for the government, and a pace for them (stage S38).

    python tools/uk/events.py [--out models/uk]      (normally run by tools/uk/calibrate.py)

Writes models/uk/events/mod.toml and events.toml (generated; do not edit). It is a mod of the UK
model that the game adds when the scenario's `[play.events]` names it, after the cabinet and the
party's base, which it needs. A run without it is the model as it was, so the recorded runs keep
their hashes.

The pace. The model's own questions open when their start holds, each on its own chance. The
questions here are drawn from one deck instead:

- Each month the deck may put one question. It does so with a chance that grows with the months
  in a row in which no question was put (`events_pace_first` after a month with one, and
  `events_pace_step` more for each quiet month after it, at most `events_pace_most`, never below
  nought). Stage S40: the owner asked for fewer questions, about one month in three or four in
  all; the deck now waits three quiet months and then fills the quiet, so a term brings about 17
  questions, the model's own included, and no quiet run of more than about 6 months.
- It puts none in a month in which another question opens (one of the model's own, a scandal or
  a leadership challenge): the deck reads their starts, so no month brings more than the model's
  own questions, or one of them and one of these.
- Stage S40: it puts none either in a month that starts with two or more things the cabinet and
  the party ask (an empty post, a minister who may resign, a challenge to come), so the deck never
  makes a month ask three things.
- Which question: each has a weight that follows the state of the game (more often when its
  statistic is bad, nought when it cannot be put), and the deck draws one by weight.
- `events_force` (a question's number in QUESTIONS order, from 1) makes the deck put that one in
  the next month whatever the weights: for the checks.

What an answer does goes through the model's own formulas (the effects of a dilemma), and
through four figures the sheet states and the month's report repeats from the model: the party's
standing (`events_<q>_party_<k>`), a minister's loyalty (`_loyalty_<k>`, `_loyalty2_<k>`), the
political capital it costs (`_capital_<k>`) and the chance it goes wrong (`_chance_<k>`). What
happened in the month of the answer is `events_<q>_party_done` and the like, and `_lost`.
The sizes are judgements; tests/test_events.py holds what the deck does over many games.

Stage S41: the mod also carries an early warning, the situation `events_borrowing_rising`
(Borrowing rising): smoothed borrowing more than 1.5 points of GDP above its level at the last
election, off below 1 point. Its card's figures (`[play.web] situation_figures`) are the rise,
the approval it costs and the borrowing at which lenders refuse new bonds one month in ten
(`events_lenders_line`). tests/test_finances.py holds when it comes and goes.
"""

from __future__ import annotations

import argparse
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# The cabinet's posts, in the order of cabinet_post (tools/uk/cabinet.py).
POSTS = ["chancellor", "foreign_secretary", "home_secretary", "health_secretary", "education_secretary",
         "work_secretary", "environment_secretary"]

# The pledges (models/uk/pledges.toml), each with words for it and what more money for it does.
PLEDGES = [
    ("waiting_list", "the NHS waiting list", "hospital",
     "Hospitals treat 4% more patients for two years. Public purchases are 2% higher for two years, about £6.6bn a year",
     {"treatments": "{base} * select({age} < 24, 1.04, 1.0)", "procurement": "round({base} * select({age} < 24, 1.02, 1.0))"}),
    ("poverty_rate", "poverty", "poverty",
     "Benefits are 2% higher for two years, about £6bn a year",
     {"benefits": "round({base} * select({age} < 24, 1.02, 1.0))"}),
    ("child_poverty_rate", "child poverty", "child",
     "Benefits are 1.5% higher for two years, about £4.7bn a year, most of it to families",
     {"benefits": "round({base} * select({age} < 24, 1.015, 1.0))"}),
    ("homes_built", "homes built", "homes-built",
     "Public investment is 3% higher for two years, about £4.2bn a year. 7% more homes are built while it lasts",
     {"public_investment": "round({base} * select({age} < 24, 1.03, 1.0))", "homes_built": "{base} * select({age} < 24, 1.07, 1.0)"}),
    ("crime_incidents", "crime", "police",
     "Police, courts and prisons work 4% better for two years. Public purchases are 1% higher, about £3.3bn a year",
     {"service_target": "select(coord(function) == 3 and {age} < 24, {base} * 1.04, {base})",
      "procurement": "round({base} * select({age} < 24, 1.01, 1.0))"}),
    ("emissions", "emissions", "emissions",
     "Public investment is 1% higher for two years, about £1.4bn a year. Emissions per pound fall a further 1.2% a year",
     {"public_investment": "round({base} * select({age} < 24, 1.01, 1.0))", "emission_intensity": "{base} * 0.999"}),
    ("net_migration_annual", "net migration", "migration",
     "Public purchases are 0.2% higher for two years, about £0.7bn a year. Net migration is about 40,000 a year lower while it lasts",
     {"procurement": "round({base} * select({age} < 24, 1.002, 1.0))",
      "policy_migration_factor": "{base} - select({age} < 24, 40.0 * visa_migration_scale / (year * per_step(sum(net_migration, region))), 0.0)"}),
    ("budget_balance", "the deficit", "balance",
     "Public purchases are 2% lower for two years, about £6.5bn a year. Voters notice the cuts",
     {"procurement": "round({base} * select({age} < 24, 0.98, 1.0))",
      "government_standing": "{base} - select({age} < 24, 0.01, 0.0)"}),
]

# What a pledge kept adds at the election and a broken one takes away, in points of the vote
# (the 2025 scenario's [play.pledges] stake).
STAKE = 100.0 * tomllib.loads((ROOT / "models" / "uk" / "scenarios" / "2025.toml").read_text(encoding="utf-8"))["play"]["pledges"]["stake"]

# The deck's sizes (judgements; tests/test_events.py measures what they give over many games).
PARAMS = [
    ("first_month", "int", 2, "The first month (months_elapsed) in which the deck may put a question"),
    # Stage S40: fewer questions (the owner: "about every 4 months"). The deck now fills the quiet:
    # no question for three quiet months, then a chance that grows by a fifth each month.
    ("pace_first", "real", -0.45, "The chance the deck puts a question in the month after one was put; below nought, the deck waits for quiet months first"),
    ("pace_step", "real", 0.2, "How much that chance grows for each month in a row with no question"),
    ("pace_most", "real", 0.95, "The most that chance can be"),
    ("dealt", "real", 0.75, "The share of the questions a game is dealt when it starts; the rest never come in that game"),
    ("force", "int", 0, "For the checks: a question's number (from 1) that the deck puts next month, whatever the weights; 0 for none"),
]


def O(name, label, doc, effect=None, months=None, party=0.0, loyalty=0.0, loyalty2=0.0, capital=0.0,
      chance=None, bills=None):
    """One answer. `effect` maps an element to a formula ({base}, and {age}, {lost}, {post} of
    its question). `chance` is what it adds to the question's odds (None: no chance at all);
    `bills` what a bill in the named post's areas costs, times its usual cost (None: no change)."""
    return {"name": name, "label": label, "doc": doc, "effect": effect or {}, "months": months, "party": party,
            "loyalty": loyalty, "loyalty2": loyalty2, "capital": capital, "chance": chance, "bills": bills}


# Every post filled: a question that names a minister drawn at random needs one in each post.
FULL = "sum(select(cabinet_holder == 0, 1, 0), cabinet_post) == 0"
# How far the NHS waiting list stands above where it started, from nought to one at 10% above.
LIST_HIGH = "clamp((waiting_list / pledge_waiting_list_start - 1.0) * 10.0, 0.0, 1.0)"
SUMMER = "(mod(months_elapsed, 12) >= 5 and mod(months_elapsed, 12) <= 7)"
# From the middle of the term: as many months since the election as are left before the next.
HALFWAY = "months_since_election >= months_to_election"
# A costly bill likely: little political capital against what bills have cost of late, or a post
# whose bills cost more than usual (a weak minister).
COSTLY = "(political_capital < 1.5 * events_bill_spend or events_weak_post > 0)"

QUESTIONS = [
    # ---------------------------------------------------------------- the cabinet
    {"name": "health_bid", "kind": "cabinet", "post": "health_secretary",
     "label": "The Health Secretary asks for more",
     "doc": "The NHS cannot get through the year on its budget, they say. They ask for more money in the coming spending round",
     "weight": f"select(cabinet_holder[cabinet_post: health_secretary] > 0, 1.0 + 3.0 * {LIST_HIGH}, 0.0)", "again": 18, "subject": "nhs_money",
     "plate": {"icon": "hospital", "tone": "blue", "beside": ["money-stack", "money-stack"]},
     "options": [
         O("full", "Give the full sum", "Public purchases are 1% higher for a year, about £3.3bn. Hospitals treat 3% more patients while it lasts",
           {"procurement": "round({base} * 1.01)", "treatments": "{base} * 1.03"}, months=12, loyalty=12.0),
         O("half", "Give half", "Public purchases are 0.5% higher for a year, about £1.6bn. Hospitals treat 1.5% more patients while it lasts",
           {"procurement": "round({base} * 1.005)", "treatments": "{base} * 1.015"}, months=12, loyalty=-3.0),
         O("no", "Say no", "No more money", loyalty=-15.0)]},
    {"name": "cabinet_row", "kind": "cabinet", "post": "chancellor", "post2": "environment_secretary",
     "label": "Two ministers at odds",
     "doc": "The Environment Secretary wants a large green investment plan. The Chancellor says the country cannot afford it. Each has briefed the papers against the other",
     "weight": "select(cabinet_holder[cabinet_post: chancellor] > 0 and cabinet_holder[cabinet_post: environment_secretary] > 0, 1.0 + select(emissions_above_path, 1.0, 0.0), 0.0)",
     "again": 24, "plate": {"icon": "government", "tone": "brick", "beside": ["balance", "wind"]},
     "options": [
         O("chancellor", "Back the Chancellor", "No new plan", loyalty=10.0, loyalty2=-15.0),
         O("environment", "Back the Environment Secretary", "Public investment is 2% higher for two years, about £2.8bn a year. Emissions per pound fall a further 1.2% a year",
           {"public_investment": "round({base} * select({age} < 24, 1.02, 1.0))", "emission_intensity": "{base} * 0.999"}, loyalty=-15.0, loyalty2=10.0),
         O("split", "Split the difference", "Public investment is 1% higher for two years, about £1.4bn a year",
           {"public_investment": "round({base} * select({age} < 24, 1.01, 1.0))"}, loyalty=-10.0, loyalty2=-10.0)]},
    {"name": "gaffe", "kind": "cabinet", "post": "drawn",
     "label": "A minister's gaffe",
     "doc": "A minister was caught on a microphone mocking voters in a town they had just visited. The clip is everywhere",
     "weight": f"select({FULL}, 1.0, 0.0)", "again": 12,
     "plate": {"icon": "megaphone", "tone": "brick", "beside": ["government", "government"]},
     "options": [
         O("stand", "Stand by them", "Voters think a little less of the government for three months", {"government_standing": "{base} - 0.01"}, months=3, loyalty=10.0),
         O("apologise", "Make them apologise", "A public apology. Nothing else changes", loyalty=-10.0),
         O("rebuke", "Rebuke them in public", "Voters think a little better of the government for three months",
           {"government_standing": "{base} + 0.005"}, months=3, loyalty=-25.0)]},
    {"name": "bench_ask", "kind": "cabinet", "post": "bench",
     "label": "A back-bencher wants a job",
     "doc": "One of the ablest MPs on your back benches asks to join the government, and lets it be known they are tired of waiting",
     "weight": "select(events_bench_ask_best > 0, 1.0, 0.0)", "again": 24,
     "plate": {"icon": "parliament", "tone": "ink", "beside": ["people", "people"]},
     "options": [
         O("junior", "A junior post now", "A junior minister's job, made for them", party=5.0, loyalty=20.0, capital=8.0),
         O("promise", "Promise a post later", "Others on the back benches hear of the promise", party=-2.0, loyalty=8.0),
         O("no", "Not now", "They stay on the back benches", loyalty=-15.0)]},
    {"name": "carry_bill", "kind": "cabinet", "post": "drawn",
     "label": "A minister offers a deal",
     "doc": "A minister offers to see your bills in their areas through for a year, if you fund a project they care about",
     "weight": f"select({FULL} and {COSTLY}, 1.0, 0.0)", "again": 18, "subject": "bills_cost",
     "plate": {"icon": "handshake", "tone": "ink", "beside": ["law", "law"]},
     "options": [
         O("accept", "Accept the deal", "Bills in their areas cost a quarter less political capital for a year. Subsidies are 4% higher for a year, about £1.5bn",
           {"subsidies": "round({base} * 1.04)"}, months=12, loyalty=5.0, bills=0.75),
         O("decline", "Turn it down", "The minister is let down", loyalty=-10.0)]},
    # ---------------------------------------------------------------- the party and its base
    {"name": "conference", "kind": "party",
     "label": "The party conference",
     "doc": "The party meets for its conference this month. Your speech closes it",
     "weight": "select(mod(months_elapsed, 12) == 8 and months_to_election > 2, 30.0, 0.0)", "again": 11,
     "plate": {"icon": "podium", "tone": "blue", "beside": ["group-trade-unionists", "people"]},
     "options": [
         O("members", "A speech to the members", "The hall cheers. Voters in the middle think a little less of the government for six months",
           {"government_standing": "{base} - select(type_quintile >= 2 and type_quintile <= 3, 0.01, 0.0)"}, months=6, party=10.0),
         O("country", "A speech to the country", "The hall is cool. Voters think a little better of the government for six months",
           {"government_standing": "{base} + 0.008"}, months=6, party=-6.0)]},
    {"name": "union_law", "kind": "party",
     "label": "The unions want a law",
     "doc": "The unions ask the government to bring in pay bargaining for whole industries, as the party once promised",
     "weight": "1.0 + 2.0 * select(trade_union_law == 2 or strike_limits > 0, 1.0, 0.0) + 2.0 * clamp((60.0 - party_standing_new) / 30.0, 0.0, 1.0)",
     "again": 24, "subject": "party_or_business", "plate": {"icon": "union", "tone": "ink", "beside": ["group-trade-unionists", "group-trade-unionists"]},
     "options": [
         O("yes", "Promise the law", "Strikes are a tenth fewer. Business investment is 1% lower for a year and business confidence falls",
           {"strike_days_target": "{base} * 0.9", "business_investment": "round({base} * select({age} < 12, 0.99, 1.0))",
            "business_confidence_target": "{base} - select({age} < 12, 3.0, 0.0)"}, party=12.0),
         O("talk", "Talk, but promise nothing", "The members want more than talk", party=-4.0),
         O("no", "Say no", "Trade unionists think less of the government for a year. Business confidence rises for a year",
           {"government_standing": "{base} - 0.02 * group_member[group: trade_unionists]",
            "business_confidence_target": "{base} + select({age} < 12, 2.0, 0.0)"}, months=12, party=-10.0)]},
    {"name": "backbench_bill", "kind": "party",
     "label": "A back-bench bill",
     "doc": "One of your MPs has a bill to end zero-hours contracts. Most of the party backs it. Employers warn it will cost jobs",
     "weight": "1.0", "again": None, "subject": "party_or_business",
     "plate": {"icon": "law", "tone": "ink", "beside": ["group-in-work", "jobs"]},
     "options": [
         O("back", "Back it", "Business investment is 0.5% lower for good. People in work think better of the government for a year",
           {"business_investment": "round({base} * 0.995)", "government_standing": "{base} + select({age} < 12, 0.01 * type_in_work, 0.0)"}, party=8.0),
         O("time", "Let it run out of time", "Its backers in the party are let down", party=-4.0),
         O("whip", "Vote it down", "Employers are pleased. Business confidence rises for a year",
           {"business_confidence_target": "{base} + select({age} < 12, 2.0, 0.0)"}, party=-10.0)]},
    {"name": "donor", "kind": "party", "chance": "donor",
     "label": "A gift with a string",
     "doc": "A rich donor offers the party a large gift. In private they ask for help with a planning case",
     "weight": "1.0", "again": 24,
     "plate": {"icon": "money-stack", "tone": "brick", "beside": ["handshake", "handshake"]},
     "options": [
         O("take", "Take it quietly", "A well-funded campaign, worth 12 political capital now. If it comes out, your party's share of the vote falls by up to 0.9 points, back over six months",
           {"scandal_effect": "{base} - select(coord(bloc) == 0 and events_donor_went, 0.04 * max(1.0 - {age} / 6.0, 0.0), 0.0)"},
           capital=-12.0, chance=0.0),
         O("declare", "Take it, refuse the favour", "Half the gift, made public. Nothing can come out", capital=-6.0),
         O("refuse", "Refuse it", "The members approve", party=3.0)]},
    {"name": "by_election", "kind": "party", "chance": "by_election",
     "label": "A by-election",
     "doc": "One of your MPs has stood down. Their seat goes to a by-election next month. If you lose it, you have one seat fewer. The odds follow your party's approval",
     "weight": "select(months_to_election > 6, 0.8, 0.0)", "again": 12,
     "plate": {"icon": "vote", "tone": "blue", "beside": ["parliament", "parliament"]},
     "options": [
         O("campaign", "Campaign hard", "Ministers and the party's money pour in", capital=8.0, chance=-0.15),
         O("money", "Promise money for the town", "Public investment is 0.2% higher for a year, about £0.3bn",
           {"public_investment": "round({base} * 1.002)"}, months=12, chance=-0.08),
         O("quiet", "A quiet campaign", "Nothing spent", chance=0.0)]},
    # ---------------------------------------------------------------- pledges
    {"name": "pledge_attack", "kind": "pledges",
     "label": "Your broken word",
     "doc": "The opposition says you will break a pledge you made at the election, and asks you to admit it",
     "weight": "select(months_to_election >= 6 and events_off_course > 0, 1.0 + events_off_course, 0.0)", "again": 18,
     "plate": {"icon": "megaphone", "tone": "brick", "beside": ["parliament", "parliament"]},
     # What each pledge still off course costs at the election after each answer, in points.
     # Stage S40: admitting it halves what each pledge still off course costs (a quarter less before).
     "stated": [("election", "Each pledge missed at the election", [-1.5 * STAKE, -0.5 * STAKE, -STAKE])],
     "options": [
         O("promise", "Say it will be kept", "Voters think a little better of the government for six months. Each pledge still off course at the election then costs half as much again",
           {"government_standing": "{base} + select({age} < 6, 0.01, 0.0)", "events_promised": "select(months_since_election > {age}, 1.0, {base})"}),
         O("admit", "Admit it is behind", "Voters think a little less of the government for six months. Each pledge still off course at the election then costs half as much",
           {"government_standing": "{base} - select({age} < 6, 0.01, 0.0)", "events_promised": "select(months_since_election > {age}, -1.0, {base})"}),
         O("blame", "Blame the last government", "The members like it. Voters under 35 think a little less of the government for six months",
           {"government_standing": "{base} - select(type_age <= 1, 0.01, 0.0)"}, months=6, party=4.0)]},
    {"name": "windfall", "kind": "pledges",
     "label": "Tax receipts above forecast",
     "doc": "Receipts are running about £4.5bn a year above forecast for the next year. The Treasury asks what to do with it",
     "weight": "1.0 + 2.0 * clamp(output_growth * 50.0, 0.0, 1.0)", "again": 24,
     "plate": {"icon": "money-stack", "tone": "sage", "beside": ["balance", "balance"]},
     "options": [
         O("borrowing", "Borrow less", "The money cuts borrowing", {"other_receipts": "round({base} * 1.03)"}, months=12),
         O("nhs", "Put it into the NHS", "Public purchases are 1.2% higher for a year, about £3.9bn. Hospitals treat 3% more patients while it lasts",
           {"other_receipts": "round({base} * 1.03)", "procurement": "round({base} * 1.012)", "treatments": "{base} * 1.03"}, months=12),
         O("homes", "Put it into new homes", "Public investment is 3% higher for a year, about £4.3bn. 4% more homes are built while it lasts",
           {"other_receipts": "round({base} * 1.03)", "public_investment": "round({base} * 1.03)", "homes_built": "{base} * 1.04"}, months=12)]},
    # ---------------------------------------------------------------- openings that cost political capital
    {"name": "trade_deal", "kind": "openings",
     "label": "A trade deal within reach",
     "doc": "Talks with a large trading partner can close this month if you put your weight behind them. The deal would last",
     "weight": "1.0 + clamp((political_capital - 30.0) / 30.0, 0.0, 2.0)", "again": 36,
     "plate": {"icon": "trade", "tone": "sage", "beside": ["exports", "exports"]},
     "options": [
         O("full", "Push for a full deal", "Exports are 1.5% higher for good. Their farm goods come in: farmers think less of the government for a year",
           {"exports": "round({base} * 1.015)", "government_standing": "{base} - select({age} < 12, 0.03 * group_member[group: farmers], 0.0)"}, capital=10.0),
         O("small", "A smaller deal", "Exports are 0.6% higher for good. Farm goods are left out", {"exports": "round({base} * 1.006)"}, capital=4.0),
         O("later", "Not now", "No deal")]},
    {"name": "royal_commission", "kind": "openings", "post": "drawn",
     "label": "A royal commission",
     "doc": "A minister proposes a royal commission on their areas. A report that both sides respect would make hard bills there easier to pass",
     "weight": f"select({FULL} and {COSTLY}, 1.0, 0.0)", "again": 24, "subject": "bills_cost",
     "plate": {"icon": "law", "tone": "blue", "beside": ["policy", "policy"]},
     "options": [
         O("commission", "Set one up", "Bills in their areas cost 30% less political capital for two years", months=24, capital=10.0, loyalty=5.0, bills=0.7),
         O("review", "A short review", "Bills in their areas cost 10% less political capital for a year", months=12, capital=4.0, bills=0.9),
         O("no", "Not now", "The minister is let down", loyalty=-5.0)]},
    {"name": "campaign", "kind": "openings",
     "label": "A campaign to win voters",
     "doc": "The party's campaign team offers a year-long national campaign aimed at one kind of voter",
     "weight": "1.0 + clamp((political_capital - 30.0) / 30.0, 0.0, 1.0)", "again": 18,
     "plate": {"icon": "megaphone", "tone": "blue", "beside": ["people", "people"]},
     "options": [
         O("young", "Aim it at the young", "Voters under 35 think better of the government for a year. Voters of 65 and over feel passed over",
           {"government_standing": "{base} + select(type_age <= 1, 0.11, select(type_age == 4, -0.01, 0.0))"}, months=12, capital=10.0),
         O("older", "Aim it at pensioners", "Voters of 65 and over think better of the government for a year. Voters under 35 feel passed over",
           {"government_standing": "{base} + select(type_age == 4, 0.11, select(type_age <= 1, -0.01, 0.0))"}, months=12, capital=10.0),
         O("none", "No campaign", "Nothing spent")]},
    {"name": "pact", "kind": "openings",
     "label": "A pact with a smaller party",
     "doc": "Rebels in your party have put your bills at risk. A smaller party offers its MPs' votes on your bills for a year",
     "weight": "select(events_close_vote, 1.0 + clamp((70.0 - party_standing_new) / 20.0, 0.0, 2.0), 0.0)", "again": 24,
     "plate": {"icon": "handshake", "tone": "blue", "beside": ["parliament", "parliament"]},
     "stated": [("rebels", "Rebels on your bills", [-0.5, 0.0])],
     "options": [
         O("pact", "Make the pact", "For a year their votes cancel half the rebels on each of your bills",
           {"events_rebel_factor": "{base} * 0.5"}, months=12, party=-4.0, capital=12.0),
         O("no", "No pact", "Nothing changes")]},
    # ---------------------------------------------------------------- the country
    {"name": "hospital_trust", "kind": "country",
     "label": "A hospital trust runs out of money",
     "doc": "A large hospital trust cannot pay its bills this winter. Its board says wards will close without help",
     "weight": f"1.0 + 3.0 * {LIST_HIGH} + 2.0 * clamp((1.0 - service_level[function: health]) * 20.0, 0.0, 1.0)", "again": 24, "subject": "nhs_money",
     "plate": {"icon": "hospital", "tone": "brick", "beside": ["waiting-list", "waiting-list"]},
     "options": [
         O("bail", "Pay its debts", "Public purchases are 0.3% higher for a year, about £1bn", {"procurement": "round({base} * 1.003)"}, months=12),
         O("merge", "Merge it with its neighbour", "Hospitals treat 2% fewer patients for six months. Voters of 65 and over are unhappy",
           {"treatments": "{base} * 0.98", "government_standing": "{base} - select(type_age == 4, 0.01, 0.0)"}, months=6),
         O("team", "Send in a rescue team", "Managers from outside take over. Hospitals treat 3% more patients for a year. Public sector workers think less of the government for six months",
           {"treatments": "{base} * 1.03", "government_standing": "{base} - select({age} < 6, 0.02 * group_member[group: public_sector], 0.0)"}, months=12, capital=10.0)]},
    {"name": "tech_layoffs", "kind": "country",
     "label": "A tech firm cuts jobs",
     "doc": "A large technology firm plans to close its British offices and cut thousands of jobs",
     "weight": "1.0 + 3.0 * clamp((0.01 - output_growth) * 100.0, 0.0, 1.0) + 2.0 * clamp((unemployment_rate - 0.045) * 50.0, 0.0, 1.0)",
     "again": 24, "plate": {"icon": "processor", "tone": "brick", "beside": ["jobs", "jobs"]},
     "options": [
         O("keep", "Offer a deal to stay", "Subsidies are 2% higher for two years, about £0.7bn a year. Business investment is 0.3% higher for good",
           {"subsidies": "round({base} * select({age} < 24, 1.02, 1.0))", "business_investment": "round({base} * 1.003)"}),
         O("retrain", "Pay to retrain the staff", "Public purchases are 0.1% higher for a year, about £0.3bn. People in work approve",
           {"procurement": "round({base} * 1.001)", "government_standing": "{base} + 0.005 * type_in_work"}, months=12),
         O("go", "Let them go", "Business confidence falls for six months. People in work think less of the government",
           {"business_confidence_target": "{base} - 2.0", "government_standing": "{base} - 0.01 * type_in_work"}, months=6)]},
    {"name": "heatwave", "kind": "country",
     "label": "A heatwave",
     "doc": "The hottest summer on record. Rails buckle, rivers run low, and schools and care homes swelter. Water companies want to ban hosepipes",
     "weight": f"select({SUMMER}, 1.0 + 2.0 * select(emissions_above_path, 1.0, 0.0), 0.0)", "again": 11,
     "plate": {"icon": "thermometer", "tone": "brick", "beside": ["tap", "school"]},
     "options": [
         O("reservoirs", "Pay for new reservoirs", "Public investment is 1% higher for a year, about £1.4bn. No hosepipe bans",
           {"public_investment": "round({base} * 1.01)"}, months=12),
         O("cool", "Cool the schools and care homes", "Public purchases are 0.3% higher for three months, about £0.25bn. Voters of 65 and over think better of the government for three months",
           {"procurement": "round({base} * 1.003)", "government_standing": "{base} + select(type_age == 4, 0.01, 0.0)"}, months=3),
         O("ban", "Back the bans and slow the trains", "Nothing is spent. Business confidence falls for three months. Voters of 50 and over think less of the government for three months",
           {"business_confidence_target": "{base} - 2.0", "government_standing": "{base} - select(type_age >= 3, 0.01, 0.0)"}, months=3)]},
    {"name": "council_bust", "kind": "country",
     "label": "A council goes bust",
     "doc": "A large city council says it cannot balance its books and will stop all but the services the law requires",
     "weight": "1.0 + 3.0 * clamp((1.0 - service_level[function: environment_housing]) * 20.0, 0.0, 1.0) + select(homelessness > 130000.0, 1.0, 0.0)",
     "again": 24, "plate": {"icon": "council-tax", "tone": "brick", "beside": ["housing", "housing"]},
     "options": [
         O("bail", "Bail it out", "Public purchases are 0.2% higher for a year, about £0.7bn", {"procurement": "round({base} * 1.002)"}, months=12),
         O("tax", "Let it raise council tax", "Voters in the cities think less of the government for a year",
           {"government_standing": "{base} - 0.01 * group_member[group: town]"}, months=12),
         O("commissioners", "Send in commissioners", "Ministers answer for the council's cuts. Councils' services are 3% worse for a year",
           {"service_target": "select(coord(function) == 6, {base} * 0.97, {base})"}, months=12, capital=6.0)]},
    {"name": "builder_bust", "kind": "country",
     "label": "A house builder goes bust",
     "doc": "One of the largest house builders has collapsed, leaving thousands of homes half built and buyers' deposits at risk",
     "weight": "1.0 + 3.0 * clamp((1.0 - homes_built / homes_built_2024) * 10.0, 0.0, 1.0) + 2.0 * clamp((mortgage_rate - 0.04) * 50.0, 0.0, 1.0)",
     "again": 24, "plate": {"icon": "homes-built", "tone": "brick", "beside": ["mortgage-rate", "mortgage-rate"]},
     "options": [
         O("finish", "Finish the homes", "Public investment is 1% higher for a year, about £1.4bn. 3% more homes are built while it lasts",
           {"public_investment": "round({base} * 1.01)", "homes_built": "{base} * 1.03"}, months=12),
         O("buyers", "Protect the buyers' deposits", "Subsidies are 2% higher for six months, about £0.4bn", {"subsidies": "round({base} * 1.02)"}, months=6),
         O("go", "Let the market sort it out", "4% fewer homes are built for a year. Young voters think less of the government",
           {"homes_built": "{base} * 0.96", "government_standing": "{base} - select(type_age <= 1, 0.01, 0.0)"}, months=12)]},
]

# A pledge review for each pledge: put money in, drop it now, or carry on.
for _key, _words, _icon, _money_doc, _money in reversed(PLEDGES):
    QUESTIONS.insert(len([q for q in QUESTIONS if q["kind"] in ("cabinet", "party")]), {
        "name": f"review_{_key}", "kind": "pledges", "pledge": _key,
        "label": f"Your pledge on {_words} is off course",
        "doc": f"Halfway through the term your pledge on {_words} is off course. Officials ask whether to put more in or to drop it",
        "weight": f"select(pledge_{_key} and pledge_judged and not pledge_{_key}_on_course and not events_dropped_{_key} and {HALFWAY} and months_to_election > 12 and events_reviews < 2, 3.0, 0.0)",
        "again": None, "plate": {"icon": _icon, "tone": "brick", "beside": ["vote", "vote"]},
        "options": [
            O("more", "Put more in", _money_doc, dict(_money), capital=10.0),
            O("drop", "Drop the pledge now", "Voters think less of the government for six months. The pledge no longer counts at the election",
              {"government_standing": "{base} - select({age} < 6, 0.03, 0.0)", f"events_dropped_{_key}": "months_since_election > {age}"}),
            O("carry", "Carry on as now", "Nothing changes")]})

HEAD = '''# More questions, and a pace for them (stage S38). GENERATED by tools/uk/events.py; do not edit.
#
# A mod of the UK model, added by the game when the scenario's [play.events] names it, after the
# cabinet and the party's base. One deck puts these questions: at most one a month, never in a
# month in which another question opens, more likely the longer no question has been put, and
# each drawn by a weight that follows the state of the game. tools/uk/events.py says each rule.
'''


# Stage S41: the early warning on borrowing. It begins when smoothed borrowing is WARN_FROM of GDP
# above its level at the election (about 4 points of approval lost: tests/test_finances.py) and ends
# below WARN_UNTIL. Lenders refuse one month in ten at LENDERS_REFUSE above its level at the start
# (finances.toml, gilt_crisis_odds).
WARN_FROM = 0.015
WARN_UNTIL = 0.01
LENDERS_REFUSE = 0.02

# A question comes again in a term only this many months after it was last put (the conference
# excepted), so a term brings the same question at most twice, its first and last years apart.
AGAIN_IN_TERM = 30


def subject_of(q: dict) -> str | None:
    """What a question is about, of which a term brings one question: its own subject, shared with
    another question (the NHS's money), or the question itself (which may come again after
    AGAIN_IN_TERM months). The conference has none: it comes each September."""
    if q["name"] == "conference":
        return None
    return q.get("subject") or q["name"]


for _q in QUESTIONS:
    if _q.get("again") is not None and subject_of(_q):
        _q["again"] = max(_q["again"], AGAIN_IN_TERM)


def chain(cases: list[str], var: str) -> str:
    """A formula that is the k-th case where `var` is k (from 1), else nought."""
    out = "0.0"
    for k in range(len(cases), 0, -1):
        out = f"select({var} == {k}, {cases[k - 1]}, {out})"
    return out


def others(out_dir: Path) -> list[tuple[str, str, int | None, bool]]:
    """Every other question the game has: (name, start, again_after, whether it waits for room),
    the scandals and the party's challenge first (they answer what has already happened, so they
    never wait), then the model's own in their order (each opens only while `<name>_room`)."""
    found = []
    for path, room in [(out_dir / "scandals.toml", False), (out_dir / "party" / "party.toml", False),
                       (out_dir / "dilemmas.toml", True)]:
        for name, d in tomllib.loads(path.read_text(encoding="utf-8")).get("dilemma", {}).items():
            if room and f"{name}_room" not in d["start"]:
                raise SystemExit(f"events: the question {name} does not wait for room ({name}_room)")
            found.append((name, d["start"], d.get("again_after"), room))
    return found


def dealt(q: dict) -> bool:
    """Whether a game may be dealt the question or not: all but those on the player's own pledges."""
    return q["kind"] != "pledges" or q["name"] == "windfall"


def number(x: float) -> str:
    return repr(float(x) + 0.0) if x != 0 else "0.0"


def write(out_dir: Path) -> tuple[str, str]:
    """The text of the mod's mod.toml and events.toml."""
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

    for q in QUESTIONS:
        if q.get("post") in ("drawn",):
            lines.append(f"[stream.events_{q['name']}_post_pick]\n")
        if q.get("chance"):
            lines.append(f"[stream.events_{q['name']}_luck]\n")
        if dealt(q):
            lines.append(f"[stream.events_{q['name']}_deal]\n")
    lines.append("[stream.events_draw]\n\n[stream.events_which]\n")

    lines.append("# ---------------------------------------------------------------- the deck's sizes\n")
    for name, ty, value, doc in PARAMS:
        add("param", f"events_{name}", doc=doc, type=ty, unit="1", value=value)

    # ------------------------------------------------------------------ what the other questions do
    lines.append("# ---------------------------------------------------------------- the other questions\n")
    lines.append("# Whether each of the game's other questions opens this month, as the loader writes it\n"
                 "# (docs/spec/06-model-format-1.md, Dilemmas): the deck puts none in such a month.")
    terms, rooms = [], []
    for name, start, again, room in others(out_dir):
        guard = f"{name}_choice == 0" if again is None else f"({name}_choice == 0 or {name}_age + 1 >= {again})"
        var(f"events_opens_{name}", "int", f"select(select({name}_open, {name} == 0, ({start}) and {guard}), 1, 0)",
            doc="Whether this question is put next month (1) or not (0)")
        if room:
            rooms.append((name, " + ".join(terms) or "0"))
        terms.append(f"events_opens_{name}")
    var("events_others", "int", " + ".join(terms), doc="How many of the game's other questions are put next month")
    # Stage S40: the cabinet and the party ask too: an empty post, a minister who may resign, a
    # challenge to come. The deck puts no question in a month that starts with two of them, so it
    # never makes a month ask three things. (With one it still asks: an ask left unanswered would
    # otherwise stop the deck for good.)
    var("events_asking", "int",
        "sum(select(cabinet_holder == 0, 1, 0), cabinet_post) + sum(select(cabinet_restless, 1, 0), cabinet_minister)"
        " + select(party_months_left > 0, 1, 0)",
        doc="How many things the cabinet and the party ask of the government next month")

    # ------------------------------------------------------------------ the pace
    lines.append("# ---------------------------------------------------------------- the pace\n")
    state("events_quiet", "int", 0, "select(events_others > 0 or events_fire, 0, events_quiet + 1)",
          doc="The months in a row in which no question was put, after this one")
    var("events_pace", "real",
        "select(months_elapsed >= events_first_month, clamp(events_pace_first + events_pace_step * events_quiet, 0.0, events_pace_most), 0.0)",
        doc="The chance the deck puts a question next month", label="Chance of a question")

    # ------------------------------------------------------------------ shared figures
    lines.append("# ---------------------------------------------------------------- what the questions read\n")
    off = " + ".join(f"select(pledge_{k} and pledge_judged and not pledge_{k}_on_course and not events_dropped_{k}, 1.0, 0.0)"
                     for k, *_ in PLEDGES)
    var("events_off_course", "real", off, doc="Pledges made and off course, not dropped")
    for k, *_ in PLEDGES:
        var(f"events_dropped_{k}", "bool", "false", doc=f"Whether the government has dropped its pledge on {k}")
    var("events_promised", "real", "0.0", doc="Whether the government has said its pledges off course will be kept (1) or not (0)")
    var("events_rebel_factor", "real", "1.0", doc="Rebels on a bill, times their usual number")
    var("events_bill_factor", "real", "1.0", dims=["cabinet_post"], doc="What a bill in each post's areas costs, times its cost with the minister")
    # The ablest minister on the back benches who has not left: by ability, then the cabinet's order.
    keys = []
    import cabinet as cab  # noqa: E402  (tools/uk is on the path when run from calibrate)
    ranked = sorted(range(len(cab.MINISTERS)), key=lambda i: (-cab.MINISTERS[i][2], i))
    pick = "0"
    for i in reversed(ranked):
        if cab.MINISTERS[i][2] < 4:
            continue
        key = cab.MINISTERS[i][0]
        keys.append(key)
        pick = (f"select(not cabinet_in_post_after[cabinet_minister: {key}] and not cabinet_out[cabinet_minister: {key}]"
                f" and not cabinet_resigns[cabinet_minister: {key}], {i + 1}, {pick})")
    var("events_bench_ask_best", "int", pick, doc="The ablest minister on the back benches: their number, or 0 for none of ability 4 or 5")
    # What bills have cost of late: the dearest month's spending, fading by 8% a month.
    state("events_bill_spend", "real", 0.0, "max(capital_spent, events_bill_spend * 0.92)",
          doc="The political capital the dearest recent month's bills cost, fading by 8% a month")
    weak = "0"
    for k, post in reversed(list(enumerate(POSTS, 1))):
        weak = (f"select(cabinet_holder[cabinet_post: {post}] > 0 and cabinet_able_factor[cabinet_minister: max(cabinet_holder[cabinet_post: {post}] - 1, 0)] > 1.0, {k}, {weak})")
    var("events_weak_post", "int", weak, doc="The first post whose minister makes its bills dearer than usual, from 1; 0 for none")
    # A close vote: rebels on a bill that moves policy two clear steps from the party's places would
    # bring your majority under 40. Remembered for a year.
    own = "sum(select(coord(bloc) == 0, seats, 0), bloc)"
    state("events_close_ago", "int", 99,
          f"select(party_rebels_per_move > 0.0 and (2 * {own} - sum(seats, bloc)) / seat_each - 4.0 * party_rebels_per_move < 40.0, 0, min(events_close_ago + 1, 99))",
          doc="Months since rebels could have brought a bill's majority under 40")
    var("events_close_vote", "bool", "events_close_ago < 12", doc="Whether rebels could have made a vote close in the last year")
    var("events_taker", "bool",
        "coord(bloc) != 0 and sum(select(coord(rival) != 0 and (vote_intention[bloc: coord(rival)] > vote_intention or vote_intention[bloc: coord(rival)] == vote_intention and coord(rival) < coord(bloc)), 1, 0), rival) == 0",
        dims=["bloc"], doc="The party that would take a seat your party loses: the strongest other in the polls")

    # ------------------------------------------------------------------ an early warning on borrowing
    # Stage S41: "Debt rising fast" (situations.toml) comes when borrowing has already cost 7 to 13
    # points of approval. This one comes at a rise of WARN_FROM since the election, near 4 points,
    # and its card shows the rise, what it costs now and where lenders refuse. It reads the model's
    # own figures and changes none, so a run with the mod keeps every other value.
    lines.append("# ---------------------------------------------------------------- borrowing, an early warning\n")
    add("param", "events_lenders_refuse_gap", type="real", unit="1", value=LENDERS_REFUSE,
        doc="The rise in smoothed borrowing above its level at the start at which lenders refuse new government bonds one month in ten (as gilt_crisis_odds has it)")
    var("events_borrowing_rise", "real",
        "select(borrowing_at_election < -0.5 or borrowing_smoothed < -0.5, 0.0, borrowing_smoothed - borrowing_at_election)",
        label="Borrowing since the election", plain=True,
        doc="Smoothed borrowing less its level at the last election, as shares of GDP: what voters weigh")
    var("events_lenders_line", "real",
        "select(borrowing_at_start < -0.5 or borrowing_at_election < -0.5, events_lenders_refuse_gap, events_lenders_refuse_gap + borrowing_at_start - borrowing_at_election)",
        label="Lenders refuse at", plain=True,
        doc="The rise in borrowing since the election at which lenders refuse new government bonds one month in ten")
    add("situation", "events_borrowing_rising", label="Borrowing rising",
        doc=f"Borrowing is more than {100 * WARN_FROM:.1f}% of GDP above its level at the last election. Voters mind, and lenders may refuse new government bonds",
        start=f"events_borrowing_rise > {number(WARN_FROM)}", end=f"events_borrowing_rise < {number(WARN_UNTIL)}")

    # ------------------------------------------------------------------ the weights and the draw
    lines.append("# ---------------------------------------------------------------- the draw\n")
    cum = "0.0"
    for i, q in enumerate(QUESTIONS, 1):
        n = f"events_{q['name']}"
        again = q.get("again")
        guard = f"{n}_choice == 0" if again is None else f"({n}_choice == 0 or {n}_age + 1 >= {again})"
        if dealt(q):
            state(f"{n}_dealt", "bool", False, f"select(months_elapsed == 1, rand({n}_deal) < events_dealt, {n}_dealt)",
                  doc="Whether this game was dealt the question when it started")
            guard += f" and {n}_dealt"
        if subject_of(q):
            guard += f" and (events_subject_{subject_of(q)} == 0 or events_subject_{subject_of(q)} == {i})"
        var(f"{n}_weight", "real", f"select(not {n}_open and {guard}, max({q['weight']}, 0.0), 0.0)",
            doc=f"How likely the deck is to put the question {q['label']}, against the others; nought when it cannot")
        var(f"{n}_from", "real", cum, doc="Where its share of the draw begins")
        cum = f"{n}_from + {n}_weight"
    var("events_total", "real", cum, doc="The weights of the questions the deck can put, added up")
    var("events_fire", "bool",
        "select(events_force > 0, true, events_others == 0 and events_asking < 2 and events_total > 0.0 and rand(events_draw) < events_pace)",
        doc="Whether the deck puts a question next month")
    var("events_pick", "real", "rand(events_which) * events_total", doc="Where the draw falls among the weights")
    reviews = " + ".join(f"select(events_{q['name']}_starts, 1, 0)" for q in QUESTIONS if q.get("pledge")) or "0"
    state("events_reviews", "int", 0, f"select(election_now, 0, events_reviews + {reviews})",
          doc="How many pledge reviews have been put this term")
    for subject in sorted({subject_of(q) for q in QUESTIONS if subject_of(q)}):
        which = "0"
        for i, q in reversed(list(enumerate(QUESTIONS, 1))):
            if subject_of(q) == subject:
                which = f"select(events_{q['name']}_starts, {i}, {which})"
        state(f"events_subject_{subject}", "int", 0, f"select(election_now, 0, select({which} > 0, {which}, events_subject_{subject}))",
              doc="The question of this subject put this term, by its number from 1; 0 for none")

    # ------------------------------------------------------------------ each question
    party_terms, capital_terms, loyalty_terms, seat_terms = [], [], [], []
    dilemmas = []
    for i, q in enumerate(QUESTIONS, 1):
        n = f"events_{q['name']}"
        opts = q["options"]
        lines.append(f"# ---------------------------------------------------------------- {q['label']}\n")
        guard_open = f"not {n}_open and ({n}_choice == 0" + ("" if q.get("again") is None else f" or {n}_age + 1 >= {q['again']}") + ")"
        var(f"{n}_starts", "bool",
            f"select(events_force > 0, events_force == {i} and {guard_open}, events_fire and {n}_weight > 0.0 and events_pick >= {n}_from and events_pick < {n}_from + {n}_weight)",
            doc="Whether the question is put next month")
        post = q.get("post")
        applied = None  # the minister an answer's loyalty goes to, as the month of the answer begins
        if post == "drawn":
            drawn = "1 + floor(7.0 * rand({0}_post_pick))".format(n)
            if q.get("subject") == "bills_cost":
                drawn = f"select(events_weak_post > 0, events_weak_post, {drawn})"  # the weak post's minister asks
            var(f"{n}_post_new", "int", f"select({n}_starts, {drawn}, {n}_post)",
                doc="The post the question concerns, from 1")
            state(f"{n}_post", "int", 0, f"{n}_post_new", doc="The post the question concerns, from 1")
            var(f"{n}_minister", "int", f"cabinet_holder[cabinet_post: max({n}_post_new - 1, 0)]", label="Minister",
                doc="The minister the question names: their number, or 0")
            applied = f"cabinet_seat[cabinet_post: max({n}_post - 1, 0)]"
        elif post == "bench":
            var(f"{n}_pick_new", "int", f"select({n}_starts, events_bench_ask_best, {n}_pick)", doc="The minister the question names")
            state(f"{n}_pick", "int", 0, f"{n}_pick_new", doc="The minister the question names")
            var(f"{n}_minister", "int", f"{n}_pick_new", label="Minister", doc="The minister the question names: their number, or 0")
            applied = f"{n}_pick"
        elif post:
            var(f"{n}_minister", "int", f"cabinet_holder[cabinet_post: {post}]", label="Minister",
                doc="The minister the question names: their number, or 0")
            applied = f"cabinet_seat[cabinet_post: {post}]"
        applied2 = None
        if q.get("post2"):
            var(f"{n}_minister_2", "int", f"cabinet_holder[cabinet_post: {q['post2']}]", label="Minister",
                doc="The second minister the question names: their number, or 0")
            applied2 = f"cabinet_seat[cabinet_post: {q['post2']}]"
        now = f"{n}_age == 0"

        def stated(kind: str, label: str, values: list[float], plain=True):
            for k, v in enumerate(values, 1):
                var(f"{n}_{kind}_{k}", "real", number(v), label=label, plain=plain or None,
                    doc=f"What the answer {opts[k - 1]['label']} does to it")
            var(f"{n}_{kind}_done", "real", f"select({now}, {chain([number(v) for v in values], f'{n}_choice')}, 0.0)",
                label=label, plain=plain or None, doc="What the answer given this month did to it")

        if any(o["party"] for o in opts):
            stated("party", "Party", [o["party"] for o in opts])
            party_terms.append(f"{n}_party_done")
        if any(o["capital"] for o in opts):
            stated("capital", "Political capital", [-o["capital"] for o in opts])
            capital_terms.append(f"{n}_capital_done")
        if any(o["loyalty"] for o in opts):
            stated("loyalty", "Loyalty", [o["loyalty"] for o in opts])
            loyalty_terms.append((applied, f"{n}_loyalty_done"))
        if any(o["loyalty2"] for o in opts):
            stated("loyalty2", "Loyalty", [o["loyalty2"] for o in opts])
            loyalty_terms.append((applied2, f"{n}_loyalty2_done"))
        for kind, label, values in q.get("stated", []):
            stated(kind, label, values)
        if q.get("pledge"):
            stated("election", "If missed at the election", [0.0 if o["name"] == "drop" else -STAKE for o in opts])
        if any(o["bills"] is not None for o in opts):
            for k, o in enumerate(opts, 1):
                var(f"{n}_bills_{k}", "real", number((o["bills"] or 1.0) - 1.0), label="Bills cost",
                    doc=f"What the answer {o['label']} does to the political capital a bill in the post's areas costs, as a share")
        chance = q.get("chance")
        if chance:
            if chance == "by_election":
                odds = "clamp(0.3 + 3.0 * (0.34 - own_support), 0.15, 0.9)"
                label = "Chance of losing the seat"
            else:
                odds = "clamp(0.25 + 2.0 * (0.34 - own_support), 0.1, 0.6)"
                label = "Chance it comes out"
            var(f"{n}_odds_now", "real", odds, doc="The chance it goes wrong before what an answer adds, at your party's approval now")
            state(f"{n}_odds", "real", 0.0, f"{n}_odds_now", doc="That chance as last month ended, which the answer meets")
            for k, o in enumerate(opts, 1):
                expr = "0.0" if o["chance"] is None else f"clamp({number(o['chance'])} + {n}_odds_now, 0.0, 1.0)"
                var(f"{n}_chance_{k}", "real", expr, label=label, doc=f"The chance it goes wrong with the answer {o['label']}")
            used = chain(["0.0" if o["chance"] is None else f"clamp({number(o['chance'])} + {n}_odds, 0.0, 1.0)" for o in opts], f"{n}_choice")
            var(f"{n}_chance_done", "real", f"select({now}, {used}, 0.0)", label=label,
                doc="The chance the answer given this month met")
            var(f"{n}_lost", "bool", f"{now} and {n}_choice > 0 and rand({n}_luck) < {n}_chance_done and not look_ahead",
                label="Lost" if chance == "by_election" else "It came out", doc="Whether it went wrong this month")
            state(f"{n}_out", "bool", False, f"select({now}, {n}_lost, {n}_out)", doc="Whether it went wrong after the last answer")
            var(f"{n}_went", "bool", f"select({now}, {n}_lost, {n}_out)", doc="Whether it went wrong after the last answer, this month included")
            if chance == "by_election":
                seat_terms.append(f"select({n}_lost, select(coord(bloc) == 0, 0 - seat_each, select(events_taker, seat_each, 0)), 0)")

        # The dilemma.
        start = f"{n}_starts"
        dilemma = [f"[dilemma.{n}]", f'label = "{q["label"]}"', f'doc = "{q["doc"]}"', f'start = "{start}"']
        if q.get("again") is not None:
            dilemma.append(f"again_after = {q['again']}")
        dilemma.append("")
        for o in opts:
            dilemma += [f"[[dilemma.{n}.option]]", f'name = "{o["name"]}"', f'label = "{o["label"]}"', f'doc = "{o["doc"]}"']
            if o["months"]:
                dilemma.append(f"months = {o['months']}")
            effect = dict(o["effect"])
            if o["bills"] is not None:
                effect["events_bill_factor"] = f"select(coord(cabinet_post) + 1 == {n}_post and {{age}} < {o['months'] or 1000}, {{base}} * {number(o['bills'])}, {{base}})"
            if effect:
                parts = []
                for target, formula in effect.items():
                    formula = formula.replace("{age}", f"{n}_age")
                    parts.append(f'{target} = "{formula}"')
                dilemma.append("effect = { " + ", ".join(parts) + " }")
            dilemma.append("")
        dilemmas += dilemma

    lines.append("# ---------------------------------------------------------------- what the answers did, together\n")
    var("events_party_now", "real", " + ".join(party_terms) or "0.0", label="Your decisions",
        doc="What the answers given this month did to your party's standing", plain=True)
    var("events_capital_now", "real", " + ".join(capital_terms) or "0.0",
        doc="What the answers given this month added to the political capital earned (a cost is below nought)", plain=True)
    lt = " + ".join(f"select(coord(cabinet_minister) + 1 == {who}, {done}, 0.0)" for who, done in loyalty_terms) or "0.0"
    var("events_loyalty", "real", lt, dims=["cabinet_minister"], doc="What the answers given this month did to each minister's loyalty")
    var("events_seats", "int", " + ".join(seat_terms) or "0", dims=["bloc"], unit="seat",
        doc="Seats that changed hands at a by-election this month")
    for i, key in enumerate(m[0] for m in cab.MINISTERS):
        var(f"events_loyalty_{key}", "real", f"events_loyalty[cabinet_minister: {key}]", plain=True,
            doc="What the answers given this month did to this minister's loyalty")

    lines.append("# ---------------------------------------------------------------- the questions\n")
    lines += dilemmas

    lines.append("# ---------------------------------------------------------------- into the model\n")
    lines.append("# A question of the model's own waits while two others are put in the month.")
    for name, before in rooms:
        lines.append(f'[patch.var.{name}_room]\nexpr = "{before} < 2"\n')
    lines.append('[patch.var.party_standing_new]\nexpr = "clamp({base} + select(party_begun, events_party_now, 0.0), 0.0, 100.0)"\n')
    lines.append('[patch.var.capital_earned]\nexpr = "{base} + events_capital_now"\n')
    lines.append('[patch.var.cabinet_loyalty_new]\nexpr = "clamp({base} + select(cabinet_begun, events_loyalty, 0.0), 0.0, 100.0)"\n')
    lines.append('[patch.var.cabinet_factor]\nexpr = "{base} * events_bill_factor"\n')
    lines.append('[patch.state.seats]\nnext = "{base} + select(election_now, 0, events_seats)"\n')
    for k, *_ in PLEDGES:
        lines.append(f'[patch.var.pledge_{k}_taken]\nexpr = "{{base}} and not events_dropped_{k}"\n')
    dropped = " + ".join(f"select(events_dropped_{k} and pledge_{k}, select(pledge_{k}_on_course, -1.0, 1.0), 0.0)" for k, *_ in PLEDGES)
    lines.append(f'[patch.var.pledge_effect]\nexpr = "{{base}} + pledge_weight * pledge_stake * ({dropped} - 0.5 * events_promised * events_off_course)"\n')
    party = tomllib.loads((out_dir / "party" / "party.toml").read_text(encoding="utf-8"))
    for name in party.get("var", {}):
        if name.startswith("party_rate_"):
            lines.append(f'[patch.var.{name}]\nexpr = "{{base}} * events_rebel_factor"\n')
    events = "\n".join(lines).rstrip() + "\n"
    mod = ('# More questions (stage S38). GENERATED by tools/uk/events.py; do not edit.\n'
           '[mod]\nid = "events"\nname = "More questions"\nversion = "1.0"\nmodel = "uk"\n'
           'description = "Questions about the cabinet, the party, pledges and the country, at a steady pace."\nfiles = ["events.toml"]\n')
    return mod, events


def plates() -> dict:
    """Each question's plate, for the scenario's [play.plates]."""
    return {f"events_{q['name']}": q["plate"] for q in QUESTIONS}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--out", type=Path, default=ROOT / "models" / "uk")
    args = parser.parse_args()
    mod, events = write(args.out)
    (args.out / "events").mkdir(parents=True, exist_ok=True)
    (args.out / "events" / "mod.toml").write_text(mod, encoding="utf-8", newline="\n")
    (args.out / "events" / "events.toml").write_text(events, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    import sys
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    main()
