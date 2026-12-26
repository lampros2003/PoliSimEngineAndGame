"""Brexit as a deck of dated questions, and the other questions of 2017 to 2019.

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
  (December 2017), a transition (February 2018) and the final text (November 2018). 
  The plan for the future is the Brexit aim, which the player sets any month. Each answer moves the text, the
  party's standing, Leave and Remain
  voters (the patriots and the old; the liberals and the young), business confidence and
  political capital, and the sheet states the Commons majority the deal would then have.
- the government sets its Brexit aim (`brexit_line`, a lever of the 2017 model from 0,
  the single market and customs union, to 4, no deal). Changing it is a bill: it costs political
  capital and the Commons votes on it. While the talks run, the text moves toward the aim a little
  each month. A harder aim pleases Leave voters and displeases Remain voters, and the opposite.
- The Commons vote on the deal (January 2019) is the whips' count: the two main
  parties in three wings each, and every other party, each with a place on the line. A wing or
  party backs the deal in full while the text sits within its room of its place, none of it well
  beyond, and a share between. Your own wings have more room as the party's standing rises, less
  as your aim sits away from them, and more for the largest wing and after a promise of a say.
  Partners have their own room; the main opposition gives at most a tenth of each wing. The
  sheet states each answer's majority as the sum of the count, and the vote gives exactly that.
  The count is on the sheet and on the exit clock's card from the first round of the talks.
- After a lost vote, or in the month before exit day with no deal ratified: put it again, ask for
  more time, call a general election, leave with no deal, or a second referendum (odds stated:
  near nothing for the Conservatives, a long chance for Labour; its result is a share of the vote,
  in the month's report). The answers that carry on run a
  stated chance that the Commons votes the government down, which brings an election next month.
- Exit day: with the deal ratified the country leaves with a deal and a transition to December
  2020; without, it leaves with no deal. Exit sets the trade barriers with the EU by the deal's
  place (phased in from the end of the transition, or from exit with no deal), ends the net
  payments to the EU and lowers net migration from the EU. After exit one more question each way:
  talks on the future (with a deal) or talks to repair trade (without).
- Questions of 2017 to 2019 that are not Brexit, each in its month. The supply
  arrangement after the election, one for each side (`side`); a building safety bill, put only
  after the cladding question was answered with a review or a ban (`requires`).
- questions that come from the model's state, not the calendar (`state`): an NHS
  winter crisis when the waiting list is long in December to February, and rail strikes when
  strike days run high with the railways in private hands and no limits on strikes. The party
  conference each September is one too.
- the partners' support, from 0 to 100 (`events_partner_trust`, 60 at the start).
  The supply answers and the Brexit answers move it, and the sheet states by how much. It moves
  the partners' room on the deal, so the majority each answer states counts it. Below a level the
  situation "Partners' support strained" is on.
- The situation "Exit day" is on while the country is a member: its card shows exit day, the
  months left, the majority the deal would have now and the partners' support. Three more
  situations mark the endings.

- the deal has four parts, trade, money, borders and laws (PARTS), each a place from 0 to
  4. The aim and the answers move them. The EU's acceptance (EU_MOST, EU_COST) and the economy's
  figure (ECONOMY) are read from them, each wing and party judges each part (LINES), and a text the
  EU refuses is signed only on its terms. "Talk to the opposition" at the vote is the soft deal
  carried by other parties' votes (docs/S51-PLAN.md).

The model's own questions wait while two others are put in the month, as the 2025 deck has it.
Of those, the 2017 game keeps only the bank rescue, the floods and the gilt crisis. The questions of a
second term and after, from July 2022, are in tools/uk/later.py.
The sizes are judgements; tests/test_brexit.py holds what the deck does over many games.
"""

from __future__ import annotations

import re
from pathlib import Path

import world

from later import CONFERENCE_AGAIN, DEFENCE, DEFENCE_COUNTED, DEFENCE_MORE, FROM, PAY_AWARDS, later, services
from mod_text import add_table, chain, dilemma_head, dilemma_option, number, other_questions, run, watch_others
from pledges import NEAR

# Months counted from May 2017 (0): the game's first month is May 2017 and the election is June.
JUL_2017, AUG_2017, OCT_2017, DEC_2017 = 2, 3, 5, 7
JAN_2018, FEB_2018, MAR_2018, MAY_2018, JUN_2018, JUL_2018, OCT_2018, NOV_2018 = 8, 9, 10, 12, 13, 14, 17, 18
JAN_2019, MAR_2019, MAY_2019 = 20, 22, 24
# The settlement of June 2018 began in April 2019 and grew year by year (NHS England,
# NHS Long Term Plan). £4.2bn a year on health spending of £157bn is 2.7%, and treats 1.6% more
# patients (treatment_response, tools/uk/nhs.py). It began at once and treated 4% more, so the list fell by 0.3 million in a year when it
# rose by 0.2 million.
SETTLED = "clamp(({age} - 10) / 24.0, 0.0, 1.0)"
BOUGHT_A_YEAR = "12.0 * (procurement / events_billion)"  # public purchases, £bn a year, as they stand
SEP_2020 = 40
JUN_2020 = 37
DEC_2020 = 43

# Leave and Remain voters: the share of a voter type's adults who voted each way in
# 2016 (tools/uk/voters.py, REFERENDUM_GROUPS).
LEAVE = "group_member[group: leave]"
REMAIN = "group_member[group: remain]"
CON = "player_bloc == 1"  # the Conservative side; the Labour side else

# The Brexit line, a policy the government sets (a level from 0 to 4). It is a lever of
# the 2017 model itself (calibrate.py adds LINE to its policies), so that each side's scenario can
# set where it starts: the Conservatives at a free trade deal, Labour at a customs union.
LINE = """
# Stage S43.4: the government's aim in the Brexit talks. GENERATED by tools/uk/brexit.py, added by
# tools/uk/calibrate.py for 2017; do not edit. The Brexit mod (models/uk2017/brexit) reads it.
[lever.brexit_line]
label = "Brexit aim"
group = "Foreign and trade"
type = "int"
unit = "1"
default = 3
range = [0, 4]
leaning = "right"
# Levels: 0 single market and customs union, 1 a customs union, 2 a close partnership, 3 a free
# trade deal, 4 ready to leave with no deal.
doc = "What the government seeks in the Brexit talks, from staying in the single market and customs union to leaving with no deal."

# Stage S43.5: the wing of your party you lead, chosen on the start screen (each wing's scenario sets it).
[param.player_wing]
doc = "The wing of your party you lead: 0, 1 or 2 (One Nation, Mainstream, Brexiteers; Socialist left, Moderates, Heartland)"
type = "int"
unit = "1"
value = 1

# Stage S43.9: the tick on the start screen. At 1 the world's shocks after 2019 (the pandemic, the gas
# price jump, the invasion of Ukraine) come up to nine months earlier or later than in history.
[param.world_shift]
doc = "Whether the world's shocks after 2019 move from their months in history: 0 no, 1 yes"
type = "int"
unit = "1"
value = 0

# Stage S43.9: the switch for the world's shocks. They are built as a skeleton and are not yet
# polished, so they are off: no question, warning, situation or effect of theirs comes. A scenario
# turns them on with `world_events = 1` in its [params].
[param.world_events]
doc = "Whether the world's shocks after 2019 come at all: 0 no (the game as it is played now), 1 yes"
type = "int"
unit = "1"
value = 0
"""

# The wings a player may lead (docs/S43-PLAN.md, 4.2), three a party, in the order of the
# party's rows in WHIPS (below), by player_bloc: key (its row), name, the Brexit aim the game starts
# with (a level of LINE), the group the wing holds in the party's core constituency (added to
# the party's own when it is not one of them), the chance a second referendum stops Brexit when the
# wing leads ("realistic only for Labour's moderate wing", the owner's decisions), and how much more
# or less each wing of the party (in the same order) trusts you than the party as a whole, at the
# start and for good: your own wing more, the wing furthest from yours less. For the Conservatives
# the furthest is on Brexit; for Labour on the state and the market (the left and the moderates).
WINGS = {
    1: [("con_one_nation", "One Nation", 2, "remain", 0.06, (15.0, 0.0, -15.0)),
        ("con_mainstream", "Mainstream", 3, "pensioner", 0.03, (0.0, 15.0, 0.0)),
        ("con_brexiteers", "Brexiteers", 4, "leave", 0.01, (-15.0, 0.0, 15.0))],
    0: [("lab_left", "Socialist left", 1, "young", 0.12, (15.0, -15.0, 0.0)),
        ("lab_moderates", "Moderates", 0, "remain", 0.25, (-15.0, 15.0, 0.0)),
        ("lab_heartland", "Heartland", 2, "leave", 0.06, (0.0, 0.0, 15.0))],
}

# Who votes on the deal. The two main parties in three wings each (docs/S43-PLAN.md,
# 4.2: their shares of the party's MPs and their places on the line are judgements of the 2017
# Parliament), then the other parties: key, label, bloc (politics.toml's order), share of the
# bloc's seats, place on the line from 0 to 4, and whether it is the party's largest wing (its
# loyalists and ministers, who give the leader more room).
WHIPS = [
    ("con_one_nation", "Conservative: One Nation", 1, 0.25, 1.5, 0),
    ("con_mainstream", "Conservative: Mainstream", 1, 0.5, 2.5, 1),
    ("con_brexiteers", "Conservative: Brexiteers", 1, 0.25, 3.5, 0),
    ("lab_left", "Labour: Socialist left", 0, 0.15, 1.5, 0),
    ("lab_moderates", "Labour: Moderates", 0, 0.7, 0.5, 1),
    ("lab_heartland", "Labour: Heartland", 0, 0.15, 2.5, 0),
    ("liberal", "Liberal Democrats", 2, 1.0, 0.0, 0),
    ("ukip", "UKIP", 3, 1.0, 4.0, 0),
    ("green", "Green", 4, 1.0, 0.0, 0),
    ("snp", "SNP", 5, 1.0, 0.0, 0),
    ("plaid", "Plaid Cymru", 6, 1.0, 0.0, 0),
    ("dup", "DUP", 7, 1.0, 3.0, 0),
    ("others", "Others", 8, 1.0, 1.5, 0),
]
DUP = [w[0] for w in WHIPS].index("dup")

# The four parts of the deal, each a place on a line from 0 (close to the EU) to 4 (apart),
# with the state that holds what the government asks for. Trade is the line the game had:
#   trade    0 single market and customs union, 1 a customs union, 2 a close partnership, 3 a free
#            trade deal, 4 world trade terms
#   money    0 the settlement and yearly payments, 1 £39bn, 2 £35bn, 3 £20bn, 4 nothing (MONEY_BILL)
#   borders  0 free movement, 2 a preference for EU workers, 3 and over free movement ends
#   laws     0 the EU court and all its rules, 1 its rules on goods, 2 its court on EU law, 3
#            arbitration, 4 no role
# The Irish border answer goes with borders: the guarantee for Northern Ireland (agreed in December
# 2017), or without it the whole country staying close enough in trade and laws.
PARTS = ["trade", "money", "borders", "laws"]
PART_LABELS = ["Trade", "Money", "Borders", "Laws"]
PART_STATE = {"trade": "events_deal_place", "money": "events_deal_money", "borders": "events_deal_borders", "laws": "events_deal_laws"}
# Where the text stands as the talks open: the Lancaster House speech of January 2017 ruled out free
# movement and the EU court and asked for the closest trade it could have without them.
PART_START = {"trade": 2.0, "money": 2.5, "borders": 3.0, "laws": 3.0}
# What each level of the Brexit aim asks for on the three parts beside trade.
AIM_PARTS = {"money": [0.0, 1.0, 2.0, 2.0, 4.0], "borders": [0.0, 2.5, 3.0, 4.0, 4.0], "laws": [0.0, 1.5, 2.0, 3.0, 4.0]}
# The settlement at each place of the money part, in £bn. HM Government's central estimate of the
# settlement of December 2017 was £35bn to £39bn.
MONEY_BILL = [39.0, 39.0, 35.0, 20.0, 0.0]
TRANSITION_BILL = 15.75  # £bn paid in the 21 months of the transition (events_eu_payments)

# The EU's staircase. For each place of trade (0 to 4), how far apart the other parts may
# stand for the EU to accept them in full: the slide Michel Barnier showed the European Council on 15
# December 2017 maps the UK's red lines to the models on offer (single market: the court, free
# movement, payments and the rules; an association: the court and the rules; a customs union: no
# trade policy of its own; Canada: none of these), and the guidelines of 29 April 2017 hold that the
# four freedoms are indivisible and a free trade deal must keep a level playing field.
EU_MOST = {"money": [0.0, 2.0, 2.0, 2.0, 2.0], "borders": [0.0, 3.0, 4.0, 4.0, 4.0], "laws": [0.0, 1.5, 2.0, 3.0, 3.5]}
# Without the guarantee for Northern Ireland, trade and laws may stand no further apart than this
# (paragraph 49 of the Joint Report of December 2017: else full alignment with the rules that
# support the open border).
IRISH_MOST = 2.0
# What each step past the EU's most takes off its acceptance (100 at the most); it signs at EU_SIGNS
# or more. The money and the Irish border come first in the guidelines, so they cost most.
EU_COST = {"trade": 60.0, "money": 120.0, "borders": 35.0, "laws": 35.0}
EU_COST_IRISH = 60.0  # laws, while there is no guarantee for Northern Ireland
EU_SIGNS = 50.0

# Where each wing or party wants each part (trade is its place in WHIPS), and how much of
# its judgement each part takes (adding to 1). The Conservative right minds the court and free
# movement most; One Nation and Labour's moderates how close trade is; the DUP the Irish border (a
# rule of its own in share()). Judgements, as the places were.
LINES = {  # (money, borders, laws), (care for trade, money, borders, laws)
    "con_one_nation": ((1.5, 3.0, 2.0), (0.70, 0.05, 0.10, 0.15)),
    "con_mainstream": ((2.0, 3.5, 2.5), (0.50, 0.10, 0.20, 0.20)),
    "con_brexiteers": ((3.0, 4.0, 4.0), (0.35, 0.05, 0.25, 0.35)),
    "lab_left": ((1.5, 2.0, 1.5), (0.60, 0.10, 0.15, 0.15)),
    "lab_moderates": ((1.0, 1.5, 1.0), (0.75, 0.05, 0.10, 0.10)),
    "lab_heartland": ((2.0, 3.5, 2.5), (0.50, 0.10, 0.30, 0.10)),
    "liberal": ((0.0, 0.0, 0.0), (0.50, 0.05, 0.25, 0.20)),
    "ukip": ((4.0, 4.0, 4.0), (0.25, 0.15, 0.30, 0.30)),
    "green": ((0.0, 0.0, 0.0), (0.45, 0.05, 0.30, 0.20)),
    "snp": ((0.0, 0.0, 0.0), (0.60, 0.05, 0.20, 0.15)),
    "plaid": ((0.0, 0.0, 0.0), (0.60, 0.05, 0.20, 0.15)),
    "dup": ((2.0, 3.0, 2.5), (0.50, 0.05, 0.30, 0.15)),
    "others": ((1.0, 2.0, 1.5), (0.60, 0.10, 0.15, 0.15)),
}

# The barriers to trade with the EU once a deal's place is reached, as a share of prices:
# 2.5% at the single market and customs union (the line's 0) to the most (10%) with no deal.
BARRIER = "events_barrier_most * (0.25 + 0.75 * ({place}) / 4.0)"
# The same at the text's own place, as a share of the most.
BARRIER_SHARE = f"{BARRIER.format(place='events_deal_place')} / events_barrier_most"
# What the barriers in place add to shop prices, as a share of them.
BARRIER_ON_PRICES = "cost_pass_through * prev(events_barrier) * imports_by_partner[partner: 0] / private_demand"

# Brexit's economics, fifteen years on, against staying in the EU (shares): GDP and
# consumer prices with a deal at each place on the line (0 to 4), and with no deal. These are what
# the model does (tests/test_brexit_economy.py holds each within half a point); the sources they sit
# among are in docs/S43-PLAN.md, "S43.6, as built". Fifteen years is the horizon of HM Government's
# analysis of November 2018 (GDP 1.4% lower in an EEA arrangement, 4.9% to 6.7% with a free trade
# deal, 7.7% to 9.3% with no deal) and of the OBR's 4% loss of productivity with a trade deal;
# NIESR (2018) put a deal at 3.9% and no deal at 5.5% by 2030.
# Once spending and taxes stopped moving output for good, most of the fall in output
# after leaving came from output per job. `productivity_most` went from 0.10 to 0.07 and
# `import_response` from 1.5 to 0.9 to keep the figures among the sources: a trade deal costs output
# per job about 4% (the OBR's figure), and no deal 7.9% of GDP (HM Government: 7.7% to 9.3%).
# With a dearer pound's worth of imports in the trade figures from the start, they are 0.06
# and 0.78, for the same figures; prices end up 6.7% higher with no deal (5.5% before).
# Stage S80: firms at home take workers to make what the barriers keep out, as they did under a tariff, and imports
# fall as much as exports do: the OBR has "the UK's export market share and the import intensity of demand hit by
# similar amounts" (Fiscal risks report, July 2019, paragraph 10.11; read). Exports alone took jobs before, so a deal
# raised unemployment to 5.7%. They are now 0.052 and 1.64 (no deal's loss builds over ten years), for the same GDP; prices end up as the figures below say.
# Stage S103: demand for exports grows 3.5% a year from 2021, not 4%, so no deal costs 8.4% of GDP in the model. The figure said is
# 8.1%, between that and HM Government's 7.7%.
ECONOMY = {
    "gdp": {"deal": [-0.010, -0.032, -0.040, -0.048, -0.056], "no_deal": -0.081},
    "prices": {"deal": [0.008, 0.019, 0.025, 0.031, 0.037], "no_deal": 0.068},
}

# How far fewer homes are sold after no deal, by months since exit (OBR, Fiscal risks report, July 2019, table
# 10.4, against sales of about 1.2 to 1.4 million a year; read): 82,000 in its first five months, a sixth of them, then 25%,
# 23%, 16% and 12% a year. Offices and shops sell about as many fewer (paragraph 10.15).
NO_DEAL_SALES = [(0.0, 0.1), (1.0, 0.14), (5.0, 0.2), (11.0, 0.25), (23.0, 0.23), (35.0, 0.16), (47.0, 0.12), (53.0, 0.11)]

# How far new home loans fall for each 1% fewer homes sold. Net lending fell from £104bn in 2007 to £9bn in 2009, by nine
# tenths, as homes sold halved (Bank of England, LPMVTVJ; OBR, Fiscal risks report, July 2019, paragraph 2.54; read).
LOANS_PER_SALE = 1.8

# How much lower business investment is after no deal beside what uncertainty and lower sales do, by months since exit.
# The OBR has it 11% below its forecast with a deal in 2020, 14% in 2021, 12% in 2022 and 8% in 2023 (Fiscal risks
# report, July 2019, table 10.2; read). With this it is about 11%, 14%, 11% and 8% lower.
NO_DEAL_INVESTMENT = [(0.0, 0.0), (8.0, 0.01), (20.0, 0.05), (32.0, 0.047), (44.0, 0.025), (72.0, 0.0)]

# How much less households spend after no deal beside what lower incomes do. The OBR has them spend 2.7% less in cash
# in 2020, 3.5% in 2021, 3.3% in 2022 and 2.1% in 2023 (table 10.4; read). With this it is 2.3%, 3.6%, 3.4% and 2.4% less.
NO_DEAL_SPENDING = [(0.0, 0.0), (5.0, 0.018), (11.0, 0.027), (20.0, 0.03), (32.0, 0.034), (44.0, 0.031), (56.0, 0.022), (84.0, 0.0)]

# How much less each hour of work makes after no deal beside the slow loss of the barriers, by months since exit. Firms keep
# workers they have less work for. The OBR has output per hour 0.2% below its forecast with a deal in 2019, 1.8% in 2020,
# 2.2% in 2021, 1.9% in 2022, 1.3% in 2023 and 1.1% in early 2024 (table 10.2 and paragraph 10.12; read). The slow loss gives
# 0.3%, 0.6%, 0.9% and 1.1% of it, and this is the rest: 1.5%, 1.6%, 1.0% and 0.2%. From the 32nd month it is a little less than
# the rest, 0.8% and then nothing, so that no deal still costs some jobs in the sixth year, as the OBR has it. Pay follows, so
# more keep their jobs: the OBR has 0.4 million fewer in work at most.
NO_DEAL_HOARDING = [(0.0, 0.0), (8.0, 0.015), (20.0, 0.016), (32.0, 0.008), (44.0, 0.0)]

# How much less VAT comes in after no deal beside what lower spending takes, as a share of it, by months since exit. The OBR
# (paragraph 10.28; read) has homes and firms that cannot claim VAT back, people putting off cars and furniture, and a point
# more of the VAT owed not paid in 2020-21 and 2021-22, as firms run short of cash. The sizes are its fall in VAT, £6.4bn,
# £7.4bn, £6.4bn and £4.2bn a year (table 10.7), less the £4bn to £5bn that lower spending takes in the game. VAT is about £155bn a year.
NO_DEAL_VAT = [(0.0, 0.0), (5.0, 0.011), (11.0, 0.0135), (23.0, 0.0185), (35.0, 0.014), (47.0, 0.004), (55.0, 0.0)]

# What UK projects had still to get from the EU after 2020, in £bn for each year from 2021 to 2026, out of what the EU had
# promised by then: £3.5bn, £2.8bn, £2.1bn, £0.9bn, £0.6bn and £0.2bn (National Audit Office, Exiting the EU: the financial
# settlement, April 2018, figure 10, from HM Treasury's figures in euros at its rate of 0.895; read). After no deal the
# government had promised to pay them itself: projects in the regions to the end of 2023, and science projects for as long as they
# run (HM Treasury, the government's guarantee for EU-funded programmes if there's no Brexit deal; read).
PROJECTS = [3.5, 2.8, 2.1, 0.9, 0.6, 0.2]

# Tariffs on imports after no deal, as a share of all that is bought from the EU and from elsewhere. The OBR has them
# raise £3.8bn in the first twelve months, on the government's list of March 2019, three quarters of it on goods from
# the EU; then, at the rates the EU charges others, £6.3bn a year on goods from the EU, beside what the rest of the
# world's goods paid already, £3.3bn in 2018-19 (Fiscal risks report, July 2019, box 10.1; read). The shares are of
# 2017's imports of goods and services, £354.5bn from the EU and £323.2bn from elsewhere
# (models/uk2017/data/trade_partners.csv), so the money moves with trade.
TARIFFS = {"eu_first": 0.75 * 3.8 / 354.5, "rest_first": 0.25 * 3.8 / 323.2, "eu": 6.3 / 354.5, "rest": 3.3 / 323.2}

# Uncertainty over Brexit in mid-2017 (the state's first value and the level business
# investment and the pound are measured from).
UNCERTAINTY_START = 0.4

PARAMS = [
    ("force", "int", 0, "For the checks: a question's number (from 1) that is put next month, whatever its date; 0 for none"),
    ("exit_first", "int", MAR_2019, "Exit day as the talks begin: March 2019, counted in months from May 2017"),
    ("transition_end", "int", DEC_2020, "The end of a transition after exit with a deal: December 2020"),
    # The vote on the deal, wing by wing and party by party. A wing or party backs the deal
    # in full while the text sits well within its tolerance of its place, none of it once the text is
    # well beyond, and a share between: 0.5 + (tolerance - distance) / ramp.
    ("ramp", "real", 2.0, "How far the text must move for a wing or party to go from all for the deal to all against it"),
    ("own_room", "real", 1.5, "How far from its place on the line one of your party's wings still backs the deal, at a standing of 60"),
    ("own_per_point", "real", 0.05, "The room more for each point of your party's standing over 60 (less under it)"),
    ("own_per_step", "real", 0.2, "The room less for each step your Brexit aim sits from the wing's place"),
    ("own_loyal", "real", 0.75, "The room more for your party's largest wing: its loyalists and ministers"),
    ("concession", "real", 0.6, "The room more for your party's wings once you promise MPs a vote on the next stage"),
    ("partner_room", "real", 1.0, "How far from their place the parties that support the government still back the deal, at a support of 60"),
    # The partners' support for the government, set by the terms of supply and moved by Brexit.
    ("partner_start", "real", 60.0, "The support of the parties that keep the government in office before the terms of supply are settled, 0 to 100"),
    ("partner_per_point", "real", 0.02, "The room more for the parties that support the government for each point of their support over 60 (less under it)"),
    ("partner_strained", "real", 35.0, "The support under which the parties that keep the government in office are strained"),
    # When the questions that come from the state of the country are put.
    # The questions a term holds. The scandals, the model's own questions and those that
    # come from the state of the country give way once it is nearly full; the deck's dated questions
    # and the Brexit votes do not.
    ("term_questions", "int", 26, "The most questions put in five years; the scandals, the model's own questions and those from the state of the country give way to keep within it"),
    # A judgement: just above 2017's, so that the question comes in September 2018 with nothing done.
    ("strike_line", "real", 1.002, "Days lost to strikes, against 2017's, above which rail workers strike"),
    ("rival_room", "real", 0.5, "How far from their place the main opposition's wings still back the deal"),
    ("rival_most", "real", 0.1, "The most of each of the main opposition's wings who vote with the government"),
    ("other_room", "real", 0.25, "How far from their place the other opposition parties still back the deal"),
    # A deal written with the opposition. On 1 April 2019 the Commons voted on a customs
    # union with no party line on the government's side: 273 for, 276 against.
    # 0.98: the party stands a point lower with the waiting list growing as it did.
    ("joint_room", "real", 0.98, "How far from their place the main opposition's wings back a deal written with them"),
    ("joint_most", "real", 0.85, "The most of each of the main opposition's wings who back a deal written with them"),
    ("joint_own", "real", 1.3, "How far from its place one of your party's wings backs a deal written with the opposition, at a standing of 60: the whip holds fewer"),
    ("joint_step", "real", 0.8, "The room less for each step between your Brexit aim and the trade in a deal written with the opposition"),
    ("joint_other", "real", 0.6, "How far from their place the other opposition parties back a deal written with the opposition"),
    ("pull", "real", 0.05, "How far the text moves toward your Brexit aim each month of the talks"),
    # A government whose deal is voted down loses standing (events_brexit_standing).
    ("defeat_effect", "real", 0.03, "What each defeat of the deal, up to three, does to voters' view of the government until the country leaves; twice that with Leave voters"),
    ("line_effect", "real", 0.1, "What each step of the Brexit aim toward no deal does to Leave voters' view of the government (and the opposite to Remain voters')"),
    # By the wing that leads (WINGS).
    *[(f"remain_odds_{w[0]}", "real", w[4], f"The chance a second referendum stops Brexit, called by a government the {'Conservative' if bloc == 1 else 'Labour'} {w[1]} wing leads")
      for bloc in (1, 0) for w in WINGS[bloc]],
    ("barrier_most", "real", 0.10, "The trade barrier with the EU at the far end of the line (no deal)"),
    # The economy (ECONOMY, below, gives the sources).
    ("uncertainty_start", "real", UNCERTAINTY_START, "How unsure business was of what Brexit would bring in mid-2017, from 0 (settled) to 1 (no deal at hand)"),
    ("uncertainty_months", "real", 3.0, "Months over which uncertainty follows events, exponentially"),
    ("investment_effect", "real", 0.15, "How much lower business investment is with uncertainty at 1 than at 0"),
    ("sterling_uncertainty", "real", 0.10, "How much lower the pound is with uncertainty at 1 than at 0"),
    ("sterling_hardness", "real", 0.06, "How much lower the pound is with no deal expected than with Brexit stopped, for good"),
    ("sterling_no_deal", "real", 0.06, "How much lower the pound is for good after leaving with no deal"),
    # The OBR's no-deal stress test (Fiscal risks report, July 2019, paragraph 10.15; read): prices fall by almost
    # 10% from the start of 2019 to mid-2021, about 14% below its forecast with a deal, and stay almost 13% below.
    # The Bank's worst cases (EU withdrawal scenarios, November 2018, table 3.2.3; read) are 14% and 30%. Lower
    # incomes take 4% to 5% in the model; this is the rest: dearer and scarcer mortgages, and fewer buyers.
    ("no_deal_house_prices", "real", 0.105, "How much lower house prices are heading after leaving with no deal, at its full barriers, beside what lower incomes do"),
    # The taxes on homes and capital after no deal (the same report, tables 10.4, 10.7 and 10.10; read).
    ("no_deal_stamp_response", "real", 2.85, "How far stamp duty falls with house prices after no deal: its share kept is that of house prices to this power, as thresholds stay the same in cash and offices and shops fall further in price"),
    ("no_deal_gains_response", "real", 2.5, "How far capital gains tax falls with house prices after no deal, the same way: homes and shares both sell for less"),
    ("no_deal_estates_response", "real", 1.25, "How far inheritance tax falls with house prices after no deal, the same way: homes are about half of what estates are worth"),
    ("sterling_months", "real", 2.0, "Months over which the pound follows events, exponentially"),
    ("export_response", "real", 2.5, "How far exports to the EU fall for each unit of barrier"),
    ("import_response", "real", 1.2, "How far imports from the EU fall for each unit of barrier: set so that imports and exports fall by about as much (OBR, Fiscal risks report, July 2019, paragraph 10.11)"),
    ("productivity_most", "real", 0.052, "How much lower output per job is heading at the barriers of no deal"),
    # The loss after no deal builds slowly: the OBR's stress test has output per hour 1.1% lower than with a deal by
    # early 2024, four years and five months after exit, and the loss building "well beyond" (Fiscal risks report, July
    # 2019, paragraphs 10.12 and 10.19; read). At the pace of the barriers it is about 4% by then, so firms need more
    # workers for the same output and unemployment falls below that with a deal.
    ("no_deal_loss_months", "real", 120.0, "Months over which what no deal takes off output per job builds up"),
    ("no_deal_extra", "real", 1.64, "How much more output per job falls after no deal than after a deal with the same barriers: no agreements on flights, data, finance or science"),
    ("tariff_eu_first", "real", round(TARIFFS["eu_first"], 4), "Tariffs in the first year after no deal, as a share of all imports from the EU: £2.85bn a year (OBR, Fiscal risks report, July 2019, box 10.1)"),
    ("tariff_rest_first", "real", round(TARIFFS["rest_first"], 4), "Tariffs in the first year after no deal, as a share of all imports from outside the EU: £0.95bn a year (the same)"),
    ("tariff_eu", "real", round(TARIFFS["eu"], 4), "Tariffs from the second year after no deal, as a share of all imports from the EU: £6.3bn a year (the same)"),
    ("tariff_rest", "real", round(TARIFFS["rest"], 4), "Tariffs from the second year after no deal, as a share of all imports from outside the EU: £3.3bn a year (the same)"),
    # OBR, Fiscal risks report, July 2019, table 10.15 (read): borrowing is 1.4%, 1.5%, 1.4% and 1.0% of GDP higher than with a
    # deal in the four years to 2023-24. The last is what a government would still meet at the end of a term.
    ("no_deal_deficit", "real", 0.01, "How much higher a deficit a new term's pledge allows after no deal, as a share of GDP: what the OBR's stress test has no deal add in its last year, 2023-24"),
    ("no_deal_deficit_to", "int", MAR_2019 + 60, "The last month a new term offers the pledge on the deficit after no deal: March 2024, the end of the OBR's stress test"),
    ("kept_share", "real", 0.5, "The share of the net payments to the EU still made in the single market (as Norway pays for its access)"),
    ("settlement_months", "int", 96, "Months over which the rest of the settlement is paid after a deal's transition"),
    ("force_ending", "int", 0, "For the checks and the measures: the ending on exit day whatever the Commons does (1 a deal, 2 no deal, 4 stayed); 0 for none"),
    ("force_place", "real", -1.0, "For the checks and the measures: the deal's place from the start, on the line from 0 to 4; below nought for none"),
]


def O(name, label, doc, effect=None, months=None, party=0.0, capital=0.0, move=None, chance=None, stated=None, partner=0.0, parts=None, raises=None):
    """One answer. `effect` maps an element to a formula ({base}, {age} of its question); `party`
    and `capital` are figures or formulas; `move` how far it moves the deal's place (a number, or
    "toward" for a step to the party's own line); `chance` the odds the Commons then votes the
    government down; `stated` more columns: {kind: formula}; `partner` how far it
    moves the support of the parties that keep the government in office (0 to 100); `parts`
 what it does to the deal's other parts, and to trade where `move` is not enough: a number
    to move by, or ("to", x) or ("most", x) to set it or bring it down to a place; `raises` the
    settings it moves for good, and how far: {lever: number}."""
    return {"name": name, "label": label, "doc": doc, "effect": effect or {}, "months": months, "party": party,
            "capital": capital, "move": move, "chance": chance, "stated": stated or {}, "partner": partner, "parts": parts or {}, "raises": raises or {}}


def side(con, lab) -> str:
    """A figure for each side."""
    return f"select({CON}, {number(con)}, {number(lab)})"


def wing(con, lab) -> str:
    """A figure for each wing you may lead: `con` for One Nation, Mainstream and the
    Brexiteers, `lab` for the Socialist left, the Moderates and the Heartland."""
    def pick(values) -> str:
        return f"select(player_wing == 0, {number(values[0])}, select(player_wing == 1, {number(values[1])}, {number(values[2])}))"
    return f"select({CON}, {pick(con)}, {pick(lab)})"


def standing(months: int, leave=0.0, remain=0.0, other="") -> str:
    """What an answer does to Leave and Remain voters for some months: a government_standing effect."""
    parts = []
    if leave:
        parts.append(f"{number(leave)} * {LEAVE}")
    if remain:
        parts.append(f"{number(remain)} * {REMAIN}")
    if other:
        parts.append(other)
    return "{base} + select({age} < %d, %s, 0.0)" % (months, " + ".join(parts))


def waits(q: dict) -> str:
    """The months before a question can be put again: its `again`, or as long as the answer given runs where that is
    longer, for a new answer ends what the last one did. The rounds of Brexit (`brexit`) follow one another by the month
    whatever the last answer: a vote lost may be put again the next."""
    least = q.get("again") or 1
    lasts = [max([least, *(int(m) for f in o["effect"].values() for m in re.findall(r"{age} < (\d+)", f))]) for o in q["options"]]
    if q.get("brexit") or q.get("again") is None or max(lasts) == least:
        return str(least)
    return chain([str(m) for m in lasts], f"events_{q['name']}_choice", str(least))


def exit_after(kind: str, a: str) -> str:
    """Exit day after an answer given in month `a`: a vote always comes at least a month before it."""
    # A vote again moves exit day at most two months past the day last agreed with the
    # EU (by more time, an election or a referendum), so voting again and again does not hold off
    # exit day for good.
    return {"again": f"max(events_exit_month, min({a} + 2, events_exit_agreed + 2))",
            "time": f"max(events_exit_month + round(events_extension), {a} + 4)",
            "election": f"max(events_exit_month, {a} + 3)",
            "referendum": f"max(events_exit_month, {a} + 6)"}[kind]


def moves_exit(kind: str) -> str:
    """How far an answer put next month moves exit day, in months: the sheet's figure."""
    return f"1.0 * ({exit_after(kind, 'events_month + 1')} - events_exit_month)"


def confidence(k: float) -> str:
    """The chance the Commons votes the government down after an answer that carries on: more for
    each defeat of the deal past the first, and none in the first year of a Parliament."""
    return f"select(months_since_election < 12 or election_now, 0.0, clamp({number(k)} + 0.2 * max(events_defeats - 1, 0), 0.0, 0.9))"


# The deaths above the usual each pandemic answer leads to, over the wave it answers
# (tools/uk/world.py), rounded to a thousand: what its sheet states and what the model does.
DEATHS = {"first": {k: round(world.summed(v) * world.MONTHLY_DEATHS, -3) for k, v in world.FIRST_DEATHS.items()},
          "way_out": {k: round(world.summed(v) * world.MONTHLY_DEATHS, -3) for k, v in world.WAY_OUT_DEATHS.items()}}

# ------------------------------------------------------------------------ the questions
# MPs were promised a say on the next stage at the final text: the concession holds for every vote after.
SAID = "select(events_final_text_choice == 3, 1.0, 0.0)"

# A deal the Commons passed counts, unless the checks force the country to leave with none (ENDINGS_2017 of tests/support.py).
DEAL_COUNTS = "events_force_ending != 2"

# The deal was written with the opposition, and no election has come since.
JOINT = "events_joint"

# Neither turning point has been answered with no deal (4) or a referendum (5): a later one may come.
NOT_DECIDED = "not (events_crossroads_choice >= 4 or events_deadline_choice == 4)"

# `month`: the month it is put (from May 2017); `start`: a condition of its own in place of a
# date; `brexit`: a round of the talks (it sets events_talks_stage to `stage`).
# How much more the state buys for defence with an answer on Ukraine: arms for two years, or arms and more for good.
UKRAINE_MORE = {"arms": 0.012, "defence": 0.045}
# How much faster emissions per pound fall each month with net zero in law (1.2% a year, a judgement), and how many months
# after the law. The law of June 2019 named no measure. The government's projections made after it have emissions fall no faster to 2022 than
# those made before (15.8% from 2017 in the edition of 2019, 15.3% in 2018's: BEIS, annex A of each; read). The measures came
# with the Net Zero Strategy of October 2021. Until stage S102 the fall began at once, and took 17 million tonnes a year by May 2022.
NET_ZERO_FALL = 0.001
NET_ZERO_WAIT = 29

QUESTIONS = [
    # The terms of supply, put on election night to a government short of a majority (the
    # Conservatives' with the DUP, Labour's with the Liberal Democrats and the SNP). The answer sets the
    # partners' support (events_partner_trust), which the Brexit questions then move.
    {"name": "supply_dup", "month": JUL_2017, "side": 1,
     "label": "Terms of supply with the DUP",
     "doc": "You are short of a majority. The DUP's ten MPs will keep you in office in votes of confidence and on the Budget, at a price. They want money for Northern Ireland",
     "plate": {"icon": "handshake", "tone": "blue", "beside": ["parliament", "parliament"]},
     "options": [
         O("billion", "£1bn for Northern Ireland", "Subsidies are 2.6% higher for two years. The DUP back you firmly. Voters in Scotland and Wales think less of the government for a year",
           {"subsidies": "round({base} * select({age} < 24, 1.026, 1.0))",
            "government_standing": standing(12, other="select(type_region == 9 or type_region == 10, -0.01, 0.0)")}, partner=20.0),
         O("half", "£0.5bn, and a review in a year", "Subsidies are 1.3% higher for two years. The DUP back you, with less warmth",
           {"subsidies": "round({base} * select({age} < 24, 1.013, 1.0))"}, capital=3.0),
         O("none", "Vote by vote, no deal", "Nothing is spent. The whips must win the DUP over on every vote",
           capital=6.0, partner=-25.0)]},
    {"name": "supply_partners", "month": JUL_2017, "side": 0,
     "label": "Terms of supply with your partners",
     "doc": "You are short of a majority. The Liberal Democrats and the SNP will keep you in office in votes of confidence and on the Budget, at a price. The Liberal Democrats want a public vote on the final Brexit deal; the SNP want money for Scotland",
     "plate": {"icon": "handshake", "tone": "blue", "beside": ["parliament", "parliament"]},
     "options": [
         O("scotland", "£1bn for Scotland", "Subsidies are 2.6% higher for two years. Voters in Scotland approve for a year. Voters in England's north think less of the government",
           {"subsidies": "round({base} * select({age} < 24, 1.026, 1.0))",
            "government_standing": standing(12, other="select(type_region == 10, 0.02, select(type_region <= 2, -0.005, 0.0))")}, partner=15.0),
         O("vote", "Promise a public vote on the final deal", "Remain voters approve for a year; Leave voters are angry",
           {"government_standing": standing(12, leave=-0.015, remain=0.01)}, capital=4.0, party=wing((0.0, 0.0, 0.0), (4.0, 6.0, -10.0)), partner=20.0),
         O("none", "Vote by vote, no deal", "Nothing is spent. The whips must win your partners over on every vote",
           capital=6.0, partner=-25.0)]},
    {"name": "talks_open", "brexit": True, "month": JUL_2017, "stage": 1,
     "label": "Brexit talks: the order of business",
     "doc": "Talks on leaving the EU have begun. The EU's chief negotiator wants the money, citizens' rights and the Irish border settled before any talk of trade. Your back benchers want trade on the table from the start",
     "plate": {"icon": "handshake", "tone": "blue", "beside": ["trade", "trade"]},
     "options": [
         O("accept", "Accept the EU's order", "Business is reassured for six months. Leave voters see a climbdown",
           {"business_confidence_target": "{base} + select({age} < 6, 2.0, 0.0)",
            "government_standing": standing(6, leave=-0.01)}, move=-0.25, parts={"money": -0.5, "laws": -0.5}, party=wing((3.0, 0.0, -5.0), (0.0, 3.0, -3.0))),
         O("insist", "Insist on trade talks now", "The talks stall over the summer. Business confidence falls for six months. Leave voters approve",
           {"business_confidence_target": "{base} - select({age} < 6, 3.0, 0.0)",
            "government_standing": standing(6, leave=0.01)}, move=0.25, parts={"laws": 0.25}, capital=5.0, party=wing((-5.0, 0.0, 4.0), (0.0, -5.0, 3.0)))]},
    {"name": "cladding", "month": AUG_2017,
     "label": "Unsafe cladding",
     "doc": "Since the tower block fire in west London in June, tests have found cladding that fails safety checks on many tall blocks of flats. Councils, housing associations and owners ask who will pay to take it down",
     "plate": {"icon": "homes", "tone": "brick", "beside": ["housing", "housing"]},
     "options": [
         O("pay", "Pay for social housing blocks", "Public investment is 0.3% higher for two years. Renters think better of the government for a year",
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
         O("pause", "Pause the rollout", "Benefits are 0.3% higher for a year. Voters on low incomes think better of the government for a year",
           {"benefits": "round({base} * select({age} < 12, 1.003, 1.0))",
            "government_standing": standing(12, other="select(type_quintile == 0, 0.015, 0.0)")}, capital=8.0, party=side(-6.0, 6.0)),
         O("shorten", "Cut the wait by a week", "Benefits are 0.2% higher for a year. Voters on low incomes think a little better of the government",
           {"benefits": "round({base} * select({age} < 12, 1.002, 1.0))",
            "government_standing": standing(12, other="select(type_quintile == 0, 0.008, 0.0)")}, capital=3.0),
         O("hold", "Hold course", "Nothing is spent. Voters on low incomes think less of the government for a year",
           {"government_standing": standing(12, other="select(type_quintile == 0, -0.015, 0.0)")}, party=side(3.0, -8.0))]},
    {"name": "money_border", "brexit": True, "month": DEC_2017, "stage": 2,
     "label": "Brexit talks: money, citizens and the border",
     "doc": "The EU asks for a settlement of £35bn to £39bn over several years, rights for its citizens here, and a guarantee of no hard border in Ireland. Unionists in Northern Ireland oppose any guarantee that sets it apart from the rest of the country",
     "plate": {"icon": "money-stack", "tone": "blue", "beside": ["handshake", "handshake"]},
     "options": [
         O("all", "Agree all three", "Talks on trade can begin. Business confidence rises for a year. The DUP will not back a deal with the guarantee unless you buy their votes",
           {"business_confidence_target": "{base} + select({age} < 12, 3.0, 0.0)",
            "government_standing": standing(12, leave=-0.01, remain=0.005)}, move=-0.5, parts={"money": ("to", 1.5), "laws": -0.25}, party=wing((2.0, 0.0, -6.0), (0.0, 3.0, -4.0)), partner=side(-25.0, 5.0)),
         O("no_border", "Agree the money, not the guarantee", "The talks drag on into the new year. Without the guarantee the EU will want the whole country to stay close",
           {"business_confidence_target": "{base} - select({age} < 6, 1.0, 0.0)"}, parts={"money": ("to", 1.5)}, capital=8.0, partner=side(5.0, -5.0)),
         O("refuse", "Refuse to pay", "The talks stall. Business confidence falls for a year. Leave voters approve; Remain voters do not",
           {"business_confidence_target": "{base} - select({age} < 12, 4.0, 0.0)",
            "government_standing": standing(12, leave=0.01, remain=-0.01)}, move=0.5, parts={"money": ("to", 4.0)}, capital=4.0, party=wing((-6.0, 0.0, 4.0), (-3.0, -6.0, 2.0)), partner=side(0.0, -15.0))]},
    {"name": "contractor", "month": JAN_2018,
     "label": "A contractor collapses",
     "doc": "One of the largest firms that builds and runs public services has gone into liquidation. Its staff work in schools, prisons, hospitals and on the railways. Its debts are larger than anyone said",
     "plate": {"icon": "foundry", "tone": "brick", "beside": ["jobs", "jobs"]},
     "options": [
         O("keep", "Pay to keep its contracts running", "Public purchases are 0.3% higher for six months. Services carry on",
           {"procurement": "round({base} * select({age} < 6, 1.003, 1.0))"}, capital=4.0),
         O("in_house", "Bring its services in house", "Public pay is 0.2% higher for good. Business confidence falls for six months. A fight with the Treasury",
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
            "government_standing": standing(12, leave=-0.01)}, move=-0.25, parts={"borders": -0.5, "laws": -0.5}, party=wing((3.0, 0.0, -4.0), (2.0, 3.0, -2.0))),
         O("shorter", "Ask for a shorter one", "Months of haggling. Business confidence rises a little",
           {"business_confidence_target": "{base} + select({age} < 12, 1.0, 0.0)"}, parts={"borders": -0.25, "laws": -0.25}, capital=6.0),
         O("none", "No transition", "Trade barriers start on exit day. Business investment is 1% lower for good. Leave voters approve",
           {"business_investment": "round({base} * 0.99)", "business_confidence_target": "{base} - select({age} < 12, 5.0, 0.0)",
            "government_standing": standing(12, leave=0.015, remain=-0.01)}, move=0.5, parts={"borders": 0.5, "laws": 0.5}, party=wing((-6.0, -2.0, 4.0), (-4.0, -6.0, 2.0)))]},
    {"name": "nhs_birthday", "month": MAY_2018,
     "label": "The NHS at 70",
     "doc": "The NHS turns 70 in July. Its leaders ask for a funding settlement for the next five years. Health economists say it needs about 3.3% a year more to stand still, and 4% to improve. Growth alone will not pay for it",
     "plate": {"icon": "hospital", "tone": "blue", "beside": ["money-stack", "money-stack"]},
     "options": [
         O("full", "3.4% a year for five years", "From next April public purchases rise over two years to 2% more for good. Hospitals come to treat 1.6% more patients. Voters of 65 and over think better of the government for a year",
           {"procurement": f"round({{base}} * (1.0 + 0.02 * {SETTLED}))", "treatments": f"{{base}} * (1.0 + 0.016 * {SETTLED})",
            # The money starts next April, so the sheet showed the Conservatives a cost and no gain.
            # Half of what no settlement costs (a judgement).
            "government_standing": standing(12, other="select(type_age == 4, 0.01, 0.0)")}, party=side(-3.0, 5.0), stated={"budget": f"-0.02 * {BOUGHT_A_YEAR}"}),
         O("smaller", "2% a year", "From next April public purchases rise over two years to 1% more for good. Hospitals come to treat 0.8% more patients",
           {"procurement": f"round({{base}} * (1.0 + 0.01 * {SETTLED}))", "treatments": f"{{base}} * (1.0 + 0.008 * {SETTLED})"}, stated={"budget": f"-0.01 * {BOUGHT_A_YEAR}"}),
         O("none", "No new settlement", "Nothing is spent. Voters of 65 and over think less of the government for a year",
           {"government_standing": standing(12, other="select(type_age == 4, -0.02, 0.0)")}, party=side(2.0, -8.0))]},
    # The building safety review reports a year after the fire; what was said about
    # cladding last summer shapes what renters expect now.
    {"name": "building_safety", "month": JUN_2018, "requires": "events_cladding_choice > 0",
     "label": "Building safety: the review reports",
     "doc": "The review of building rules after the tower block fire has reported. It finds the system broken. Campaigners and leaseholders want flammable cladding banned and taken off every tall block",
     "plate": {"icon": "homes", "tone": "blue", "beside": ["law", "law"]},
     "options": [
         O("ban_fund", "Ban it, and pay for private blocks", "Public investment is 0.4% higher for two years. Renters think better of the government for a year",
           {"public_investment": "round({base} * select({age} < 24, 1.004, 1.0))",
            "government_standing": standing(12, other="0.01 * group_member[group: renters]")}, capital=4.0),
         O("ban", "Ban it on new buildings", "Nothing is spent. Leaseholders in older blocks still pay. Renters think a little less of the government",
           {"government_standing": standing(12, other="-0.005 * group_member[group: renters]")}, capital=2.0),
         O("guidance", "Leave it to industry guidance", "Nothing is spent. Renters think less of the government for a year, more so if owners were told to pay last summer",
           {"government_standing": standing(12, other="0.0 - (0.01 + select(events_cladding_choice == 2, 0.01, 0.0)) * group_member[group: renters]")},
           party=side(2.0, -8.0))]},
    {"name": "budget_2018", "month": OCT_2018,
     "label": "The Budget: an end to austerity?",
     "doc": "The Chancellor's Budget is this month. Borrowing has come in lower than forecast. The party wants to tell voters the years of cuts are over",
     "plate": {"icon": "balance", "tone": "blue", "beside": ["money-stack", "money-stack"]},
     "options": [
         O("services", "Spend more on services", "Public purchases are 1% higher for two years",
           {"procurement": "round({base} * select({age} < 24, 1.01, 1.0))", "service_target": services(0.01, 24)}, party=side(4.0, 8.0)),
         O("tax", "Cut taxes for middle earners", "Tax receipts are 0.13% lower for two years. Voters on middle incomes think better of the government",
           {"other_receipts": "round({base} * select({age} < 24, 0.99, 1.0))",
            "government_standing": standing(12, other="select(type_quintile >= 1 and type_quintile <= 3, 0.01, 0.0)")}, party=side(6.0, -4.0)),
         O("bank", "Keep it to cut borrowing", "Nothing is spent. The party is let down", party=-6.0)]},
    {"name": "final_text", "brexit": True, "month": NOV_2018, "stage": 5,
     "label": "Brexit talks: the final text",
     "doc": "The withdrawal agreement and a declaration on the future are agreed. The Commons will vote on them. Your Chief Whip warns that many of your MPs will vote against",
     "plate": {"icon": "law", "tone": "blue", "beside": ["parliament", "parliament"]},
     "options": [
         O("sign", "Sign it", "The vote is in January. Any part the EU refuses moves to its terms. Business is reassured",
           {"business_confidence_target": "{base} + select({age} < 6, 2.0, 0.0)"}),
         O("reopen", "Reopen the talks", "The text moves toward your party's line. The vote waits until February",
           {"business_confidence_target": "{base} - select({age} < 6, 3.0, 0.0)"}, move="toward", capital=10.0, party=4.0),
         O("say", "Sign it, and promise MPs a say on the future", "Your own MPs give the text more room in the vote",
           capital=12.0, partner=side(0.0, 10.0))]},
    # The Commons votes on the deal: put in the month the timetable says (events_vote_due).
    {"name": "deal_vote", "brexit": True, "start": "events_brexit_stage == 0 and events_month + 1 == events_vote_due_next and events_month + 1 < events_exit_next and events_talks_stage >= 5 and events_talks_stage < 6", "again": 1,
     "label": "The Commons votes on the deal",
     "doc": "The deal goes to the Commons this month. Your Chief Whip has counted the votes",
     "plate": {"icon": "parliament", "tone": "blue", "beside": ["vote", "vote"]},
     "options": [
         O("now", "Put it to the vote", "As the whips count it", capital=3.0),
         O("partner", "Buy your partners' votes", "£1bn for their nations",
           {"subsidies": "round({base} * select({age} < 24, 1.026, 1.0))",
            "government_standing": standing(12, other=f"select({CON}, select(type_region == 11, 0.05, 0.0), select(type_region == 10, 0.03, 0.0))")}, capital=5.0, party=3.0, partner=20.0),
         # Once promised at the final text the promise is made: it costs no more than
         # putting the deal to the vote, and does no more.
         O("say", "Promise MPs a say", "Fewer of your own MPs rebel",
           capital=f"select({SAID} > 0.5, 3.0, 12.0)", party=f"select({SAID} > 0.5, 0.0, -3.0)"),
         O("delay", "Delay the vote", "For two months",
           {"business_confidence_target": "{base} - select({age} < 6, 2.0, 0.0)"}, party=-5.0),
         # The soft deal carried by the opposition's votes, as the government sought in the
         # talks of April and May 2019 after a customs union lost by three votes on 1 April. Once it is
         # written so, the text and the votes stay until an election, and it costs no more than a vote.
         O("opposition", "Win the opposition's votes", "A customs union",
           {"government_standing": standing(12, leave=-0.02, remain=0.005)}, capital=f"select({JOINT}, 3.0, 12.0)",
           party=f"select({JOINT}, 0.0, {wing((-4.0, -10.0, -16.0), (-10.0, -4.0, -6.0))})", partner=f"select({JOINT}, 0.0, {side(-30.0, -15.0)})",
           move=("to", 1.0), parts={"money": ("to", 1.5), "borders": ("to", 3.0), "laws": ("to", 1.5)})]},
    # After the Commons votes the deal down. Only here can a second referendum be called.
    {"name": "crossroads", "brexit": True, "turn": True, "again": 1,
     "start": f"events_brexit_stage == 0 and events_talks_stage < 6 and {NOT_DECIDED} and events_lost_now",
     "label": "Brexit: no deal ratified",
     "doc": "The Commons has not passed the deal and exit day is close. Without a ratified deal or more time, the country leaves the EU with no deal",
     "plate": {"icon": "vote", "tone": "brick", "beside": ["parliament", "parliament"]},
     "outcomes": ["Confidence vote won", "Confidence vote lost"],
     "options": [
         O("again", "Vote again", "The text moves toward your line",
           move=0.25, capital=6.0, party=-4.0, chance=confidence(0.5), stated={"exit": moves_exit("again")}),
         O("time", "Ask for more time", "Leave voters are angry",
           {"government_standing": standing(12, leave=-0.025)}, capital=8.0, party=wing((-4.0, -10.0, -16.0), (-2.0, 0.0, -8.0)), chance=confidence(0.6), partner=side(-5.0, 10.0),
           stated={"exit": moves_exit("time")}),
         O("election", "Call an election", "The new Commons votes on the deal",
           capital=10.0, party=side(8.0, 5.0), stated={"exit": moves_exit("election")}),
         O("no_deal", "Leave with no deal", "Remain voters are angry",
           {"business_confidence_target": "{base} - select({age} < 12, 8.0, 0.0)",
            "government_standing": standing(12, leave=0.01, remain=-0.03)}, capital=3.0, party=wing((-20.0, 4.0, 14.0), (-16.0, -24.0, -4.0)), chance=confidence(0.65), partner=side(5.0, -30.0)),
         O("referendum", "Second referendum", "If Leave wins, the deal stands",
           {"government_standing": standing(12, leave=-0.03, remain=0.02)}, capital=20.0, party=wing((-14.0, -30.0, -40.0), (-10.0, 0.0, -24.0)), chance=confidence(side(0.7, 0.4)), partner=side(-20.0, 20.0),
           stated={"exit": moves_exit("referendum"), "remain": "events_remain_odds"})]},
    # Exit day is close with no vote held in time: the same choices but a referendum. The answer
    # counts from next month, the month before exit day.
    {"name": "deadline", "brexit": True, "turn": True, "again": 1,
     "start": (f"events_brexit_stage == 0 and events_talks_stage < 6 and {NOT_DECIDED} and not events_lost_now and not events_passed_now"
               " and events_month + 2 == events_exit_next and (events_vote_due_next <= events_month or events_vote_due_next >= events_exit_next)"),
     "label": "Brexit: exit day is close",
     "doc": "Exit day is two months away and the Commons has not voted on the deal. Without a ratified deal or more time, the country leaves the EU with no deal",
     "plate": {"icon": "vote", "tone": "brick", "beside": ["parliament", "parliament"]},
     "outcomes": ["Confidence vote won", "Confidence vote lost"],
     "options": [
         O("again", "Put it to a vote", "The text moves toward your line",
           move=0.25, capital=6.0, party=-4.0, chance=confidence(0.35), stated={"exit": moves_exit("again")}),
         O("time", "Ask for more time", "Leave voters are angry",
           {"government_standing": standing(12, leave=-0.025)}, capital=8.0, party=wing((-4.0, -10.0, -16.0), (-2.0, 0.0, -8.0)), chance=confidence(0.45), partner=side(-5.0, 10.0),
           stated={"exit": moves_exit("time")}),
         O("election", "Call an election", "The new Commons votes on the deal",
           capital=10.0, party=side(8.0, 5.0), stated={"exit": moves_exit("election")}),
         O("no_deal", "Leave with no deal", "Remain voters are angry",
           {"business_confidence_target": "{base} - select({age} < 12, 8.0, 0.0)",
            "government_standing": standing(12, leave=0.01, remain=-0.03)}, capital=3.0, party=wing((-20.0, 4.0, 14.0), (-16.0, -24.0, -4.0)), chance=confidence(0.55), partner=side(5.0, -30.0))]},
    # After exit.
    {"name": "future_talks", "brexit": True, "start": "events_brexit_stage == 1 and events_month + 1 == events_exit_month + 4",
     "label": "Brexit: talks on the future",
     "doc": "The country has left with a deal and the transition runs to the end of 2020. Talks on trade after it begin. The EU offers a close deal if the country keeps to its rules",
     "plate": {"icon": "trade", "tone": "blue", "beside": ["exports", "exports"]},
     "options": [
         O("close", "A close deal, on EU rules", "Fewer barriers after 2020. Business confidence rises for a year. Leave voters feel let down. Ministers fight over the rules",
           {"business_confidence_target": "{base} + select({age} < 12, 3.0, 0.0)",
            "government_standing": standing(12, leave=-0.02, remain=0.01)}, move=-1.0, capital=8.0, party=wing((4.0, 0.0, -6.0), (2.0, 4.0, -2.0))),
         O("basic", "A basic free trade deal", "More barriers after 2020. Leave voters approve",
           {"government_standing": standing(12, leave=0.01, remain=-0.01)}, move=0.5, capital=4.0),
         O("walk", "Walk away at the end of 2020", "Full barriers after 2020. Business confidence falls for a year",
           {"business_confidence_target": "{base} - select({age} < 12, 6.0, 0.0)",
            "government_standing": standing(12, leave=0.015, remain=-0.03)}, move=4.0, party=wing((-8.0, -2.0, 6.0), (-6.0, -8.0, 2.0)))]},
    {"name": "repair_talks", "brexit": True, "start": "events_brexit_stage == 2 and events_month + 1 == events_exit_month + 3",
     "label": "After no deal: talks to repair trade",
     "doc": "The country has left with no deal. Lorries queue at the ports and trade with the EU is down. The EU will talk, if the country pays what it owes and keeps the Irish border open",
     "plate": {"icon": "trade-barriers", "tone": "brick", "beside": ["exports", "exports"]},
     "options": [
         O("deal", "Pay and seek a basic deal", "Barriers fall and tariffs with the EU end. Subsidies are 4% higher for two years. Business confidence rises for a year. Leave voters feel let down",
           {"subsidies": "round({base} * select({age} < 24, 1.04, 1.0))",
            "business_confidence_target": "{base} + select({age} < 12, 4.0, 0.0)",
            "government_standing": standing(12, leave=-0.02)}, move=-1.0, capital=8.0),
         O("small", "Small deals on flights and haulage", "Barriers fall a little. Business confidence rises a little for a year",
           {"business_confidence_target": "{base} + select({age} < 12, 1.0, 0.0)"},
           move=-0.4, capital=4.0),
         O("world", "Trade on world rules", "Barriers stay as they are. Exports are 1% lower for a year. Business confidence falls for a year. Leave voters approve",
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
            "business_confidence_target": "{base} + select({age} < 12, 2.0, 0.0)"}, capital=6.0, party=wing((-2.0, -8.0, -14.0), (2.0, 4.0, -4.0))),
         O("end", "End it in December", "Barriers start in January. Business confidence falls for six months. Leave voters approve",
           {"government_standing": standing(12, leave=0.01),
            "business_confidence_target": "{base} - select({age} < 6, 2.0, 0.0)"}, party=wing((-2.0, 4.0, 8.0), (-2.0, -4.0, 4.0)))]},
    {"name": "conference", "state": True, "again": 11,
     # From September 2020 the conference comes whatever the talks, and it waits for room.
     # None while the Bank and the state stand behind lenders in the pandemic (the 2020
     # conferences met online), so the virus's questions have room. From July 2022 it comes every
     # second year: each year it was five of a second term's six questions in some games.
     "start": f"mod(events_month + 1, 12) == 4 and (not events_talks_busy or events_month + 1 >= {SEP_2020}) and months_to_election > 2 and not events_world_cover"
              f" and (events_month + 1 < {FROM} or events_conference_choice == 0 or events_conference_age + 1 >= {CONFERENCE_AGAIN})",
     "label": "The party conference",
     "doc": "The party meets for its conference this month. Your speech closes it",
     "plate": {"icon": "podium", "tone": "blue", "beside": ["group-trade-unionists", "people"]},
     "options": [
         O("members", "A speech to the members", "The hall cheers. Voters in the middle think a little less of the government for six months",
           {"government_standing": standing(6, other="select(type_quintile >= 2 and type_quintile <= 3, -0.01, 0.0)")}, party=10.0),
         O("country", "A speech to the country", "The hall is cool. Voters think a little better of the government for six months",
           {"government_standing": standing(6, other="0.008")}, party=-6.0)]},
    # Questions that come from the state of the country, not from a date. Each waits for
    # room in the month (`state`), as the model's own do.
    {"name": "winter", "state": True, "again": 24,
     # Only before the pandemic and its warning; its second wave is the winter after.
     "start": "events_month + 1 <= 45 and not events_virus_near and events_pandemic_age < 0 and (mod(calendar_month + 1, 12) >= 11 or mod(calendar_month + 1, 12) <= 1) and waiting_list > events_winter_list",
     "label": "A winter crisis in the NHS",
     "doc": "Flu and cold weather fill the hospitals. Ambulances queue outside A&E and patients wait on trolleys in corridors. NHS England asks what it should do with planned operations",
     "plate": {"icon": "hospital", "tone": "brick", "beside": ["snowflake", "snowflake"]},
     "options": [
         O("fund", "Emergency money for the winter", "Public purchases are 1% higher for six months. Hospitals treat 4% more patients while it lasts",
           {"procurement": "round({base} * select({age} < 6, 1.01, 1.0))", "treatments": "{base} * select({age} < 6, 1.04, 1.0)"}, capital=3.0),
         O("postpone", "Put off planned operations", "Nothing is spent. Hospitals treat 6% fewer patients for two months and the list grows. Voters of 65 and over think less of the government for six months",
           {"treatments": "{base} * select({age} < 2, 0.94, 1.0)",
            "government_standing": standing(6, other="select(type_age == 4, -0.02, 0.0)")}, party=side(3.0, -3.0)),
         O("private", "Buy operations from private hospitals", "Public purchases are 0.5% higher for a year. Hospitals treat 2% more patients while it lasts",
           {"procurement": "round({base} * select({age} < 12, 1.005, 1.0))", "treatments": "{base} * select({age} < 12, 1.02, 1.0)"},
           party=side(2.0, -6.0))]},
    {"name": "rail_strikes", "state": True,
     # No strikes from the virus's warning through its first year.
     "start": "strike_days > events_strike_line * strike_days_2024 and rail_ownership == 0 and strike_limits == 0 and not events_virus_near"
              " and (events_pay_claim_choice <= 1 or events_pay_claim_age >= 18)",  # nor while the days lost are those of a pay claim refused
     "label": "Rail strikes",
     "doc": "Rail workers strike over plans to run trains without a guard, and over pay that has fallen behind prices. Commuters into London and the big cities face months of cancelled trains",
     "plate": {"icon": "train", "tone": "brick", "beside": ["strikes", "strikes"]},
     "options": [
         O("operators", "Back the train companies", "Nothing is spent. Strikes go on for six months. Commuters in London and the South East think less of the government",
           {"government_standing": standing(6, other="select(type_region == 6 or type_region == 7, -0.015, 0.0)")}, party=side(3.0, -8.0)),
         O("guards", "Keep a guard on every train", "Subsidies are 2% higher for two years. The strikes end: days lost to strikes are a fifth lower for a year. Trade unionists think better of the government",
           {"subsidies": "round({base} * select({age} < 24, 1.02, 1.0))", "strike_days_target": "{base} * select({age} < 12, 0.8, 1.0)",
            "government_standing": standing(12, other="0.01 * group_member[group: trade_unionists]")}, capital=4.0, party=side(-4.0, 4.0)),
         O("service", "A law for a minimum service in strikes", "A third of trains must run in a strike. Days lost to strikes are a fifth lower for good. Trade unionists are angry for a year",
           {"strike_days_target": "{base} * 0.8",
            "government_standing": standing(12, other="-0.02 * group_member[group: trade_unionists]")}, capital=8.0, party=side(4.0, -12.0))]},
    {"name": "net_zero", "month": MAY_2019,
     "label": "A net zero target",
     "doc": "The government's climate advisers recommend a legal target of net zero emissions by 2050. School pupils have been striking for the climate on Fridays",
     "plate": {"icon": "emissions", "tone": "sage", "beside": ["wind", "wind"]},
     "options": [
         O("law", "Put net zero by 2050 into law", "Emissions per pound fall a further 1.2% a year once the measures come, in about two and a half years. Public investment is 0.5% higher for good. The young and environmentalists approve",
           {"emission_intensity": f"{{base}} * select({{age}} < {NET_ZERO_WAIT}, 1.0, {1 - NET_ZERO_FALL})", "public_investment": "round({base} * 1.005)",
            "government_standing": standing(24, other="select(type_age <= 1, 0.01, 0.0) + 0.01 * group_member[group: environmentalists]"),
            "business_confidence_target": "{base} - select({age} < 6, 1.0, 0.0)"}, capital=4.0, party=side(-2.0, 4.0),
           stated={"emissions": f"pow({1 - NET_ZERO_FALL}, {120.0 - NET_ZERO_WAIT}) - 1.0"}),
         O("goal", "A goal, not a law", "Environmentalists think a little better of the government",
           {"government_standing": standing(12, other="0.005 * group_member[group: environmentalists]")}, capital=2.0),
         O("keep", "Keep the present target", "The young and environmentalists think less of the government for a year",
           {"government_standing": standing(12, other="select(type_age <= 1, -0.01, 0.0) - 0.01 * group_member[group: environmentalists]")},
           party=side(2.0, -6.0))]},
    # The world's shocks after 2019 (tools/uk/world.py). `world` names the shock and
    # `after` the months after it the question is put; with the shift ticked the shock's month moves.
    # The answers choose the paths world.py holds; tools/uk/brexit.py, "the world's shocks", reads them.
    {"name": "lockdown", "world": "pandemic", "after": 0,
     "label": "The virus: a lockdown?",
     "doc": "The new virus is spreading here. Hospitals abroad are full. Scientists advise closing schools, shops and offices and telling people to stay at home",
     "plate": {"icon": "hospital", "tone": "brick", "beside": ["thermometer", "thermometer"]},
     "options": [
         O("early", "Lock down at once", "Schools, shops and offices close this month. Output falls by a quarter in the spring and recovers sooner. Fewer die. Some of your MPs object",
           capital=6.0, party=side(-6.0, 2.0), stated={"deaths": number(DEATHS["first"]["early"])}),
         O("later", "Lock down in two weeks", "Two weeks to prepare while the virus spreads. Output falls by a quarter in the spring",
           capital=2.0, stated={"deaths": number(DEATHS["first"]["history"])}),
         O("light", "Ask people to keep apart", "Schools and shops stay open. Output falls by an eighth. Hospitals fill and more die. Voters of 65 and over are angry for a year",
           {"government_standing": standing(12, other="select(type_age == 4, -0.03, 0.0)")}, party=side(4.0, -8.0), stated={"deaths": number(DEATHS["first"]["light"])})]},
    {"name": "furlough", "world": "pandemic", "after": 1,
     "label": "Jobs in the lockdown",
     "doc": "Firms that cannot open are laying off staff. Without help, unemployment could pass 9%. Firms ask the state to pay the wages of staff they keep on",
     "plate": {"icon": "jobs", "tone": "brick", "beside": ["pay", "pay"]},
     "options": [
         O("full", "Pay 80% of wages while limits last", "The state pays most of the wages of staff sent home, up to £2,500 a month, until the autumn of next year. Unemployment rises a little",
           capital=4.0, party=side(-4.0, 4.0)),
         O("short", "Pay 60% of wages for six months", "Help for the worst months. When it ends, more jobs go",
           capital=2.0),
         O("none", "Leave it to Universal Credit", "Nothing more is spent at first. Unemployment rises fast and benefits with it. People in work fear for their jobs and think less of the government for a year",
           {"government_standing": standing(12, other=f"-{world.FEAR} * type_in_work")}, party=side(4.0, -10.0))]},
    {"name": "way_out", "world": "pandemic", "after": world.WAY_OUT_AT,
     "label": "The way out of lockdown",
     "doc": "Vaccines are reaching the old, and cases are falling from the winter's peak. Firms want a date to open again",
     "plate": {"icon": "hospital", "tone": "blue", "beside": ["people", "people"]},
     "options": [
         O("fast", "Open everything in April", "Shops, pubs and offices open in April. Output recovers sooner. Cases rise again and more die in the summer",
           party=side(6.0, -4.0), stated={"deaths": number(DEATHS["way_out"]["fast"])}),
         O("steps", "Open in steps by June", "Four steps, five weeks apart. Output recovers through the summer",
           capital=2.0, stated={"deaths": number(DEATHS["way_out"]["history"])}),
         O("slow", "Keep limits until the autumn", "Most limits stay until every adult has been offered a vaccine. Fewest die. Output recovers later. Your MPs object",
           capital=6.0, party=side(-8.0, 2.0), stated={"deaths": number(DEATHS["way_out"]["slow"])})]},
    {"name": "ukraine", "world": "invasion", "after": 0,
     "label": "Russia invades Ukraine",
     "doc": "Russian forces have crossed into Ukraine. Allies are agreeing sanctions. Gas prices jump again: energy bills will rise sharply next winter",
     "plate": {"icon": "defence", "tone": "brick", "beside": ["energy-bills", "energy-bills"]},
     "options": [
         O("arms", "Hard sanctions, and arms for Ukraine", "Public purchases are 1.2% higher for two years. Voters back the government for six months",
           {"procurement": f"round({{base}} * select({{age}} < 24, {1 + UKRAINE_MORE['arms']}, 1.0))",
            "government_standing": standing(6, other="0.01")}, capital=4.0, party=4.0, stated={"defence": "events_defence_share"}),
         O("allies", "Sanctions with allies, no arms", "Nothing more is spent. Your MPs want more",
           party=-6.0, stated={"defence": "events_defence_share"}),
         O("defence", "Arms, and defence to 2.5% of GDP", "Public purchases are 4.5% higher for good. Voters back the government for six months",
           {"procurement": f"round({{base}} * {1 + UKRAINE_MORE['defence']})",
            # What goes to Ukraine, as in the first answer, is no service here.
            "service_target": services(round(UKRAINE_MORE["defence"] - UKRAINE_MORE["arms"], 4), function=DEFENCE),
            "government_standing": standing(6, other="0.01")}, capital=8.0, party=side(8.0, -2.0),
           stated={"defence": f"events_defence_share + {UKRAINE_MORE['defence']} * procurement / gdp"})]},
    {"name": "energy_bills", "world": "invasion", "after": 5,
     "label": "Energy bills this winter",
     "doc": "The price cap will more than double a typical bill this winter. Charities warn that millions cannot pay. Suppliers ask who will",
     "plate": {"icon": "energy-bills", "tone": "brick", "beside": ["prices", "prices"]},
     "options": [
         O("cap", "Cap bills, and pay the rest", "A typical bill is held at about twice its level before the gas jump. The state pays suppliers the rest, more if gas prices rise. Inflation is lower",
           capital=4.0, party=side(-2.0, 4.0)),
         O("payment", "£400 to every household", "Bills and prices rise in full. The payment comes off every bill over six months",
           capital=2.0),
         O("none", "Let bills rise", "Nothing is spent. Inflation is higher. Every voter feels it",
           party=side(2.0, -10.0))]},
]

QUESTIONS += later(O, side, standing, BOUGHT_A_YEAR)  # The questions of a second term and after


# The months the limit on questions is counted over, from May 2017.
QUESTION_YEARS = 60

# The model's own questions that stay off, as their figures are the 2025 game's. This deck has its own of nine (the
# winter, and those of tools/uk/later.py, which says why the rest have none). The model keeps three that can come in
# any years: a bank in trouble, floods, lenders refusing debt.
OFF = ["fuel_protest", "energy_shock", "pay_claim", "nhs_winter", "steelworks", "investor", "water_company", "defence_summit",
       "prisons_full", "universities", "net_zero_warning", "small_boats"]

HEAD = '''# Brexit and the questions of 2017 to 2019 (stage S43.3). GENERATED by tools/uk/brexit.py; do not edit.
#
# A mod of the 2017 model, added by the game as its deck of questions ([play.events]), after the
# cabinet and the party's base. Its id is "events", so its elements are events_...
# tools/uk/brexit.py says what each part does.
'''


def share(text: str, st: str, paid: str = "false", conc: str = "0.0", trust: str = "events_partner_trust",
          guarantee: str = "events_guarantee", joint: str = JOINT) -> str:
    """The share of each wing or party (over events_whip) that backs the deal. 
    `text` is a row over the four parts; each wing or party judges each part by its own line and
    cares for some more (LINES). `st` is the party's standing, `paid` whether the partners are paid,
    `conc` the concession made (0 or 1), `guarantee` whether the text holds the guarantee on the
    border, `joint` whether it was written with the opposition. Your party's wings judge the text
    and your Brexit aim; the parties that support you the text (the DUP none with the guarantee,
    unless paid); the main opposition's wings give a few votes at most unless it is their deal too;
    the rest judge the text."""
    # A deal written with the opposition has no loyalists' votes and no promise to hold them by, and
    # the further it is from your own aim the fewer follow.
    room = (f"select(events_whip_role == 0, events_own_per_point * (({st}) + events_whip_trust - 60.0)"
            f" - events_own_per_step * abs(events_own_line - events_whip_place)"
            f" + select({joint}, events_joint_own - events_joint_step * abs(events_own_line - {text}[events_part: trade]),"
            f" events_own_room + events_own_loyal * events_whip_main + events_concession * ({conc})),"
            f" select(events_whip_role == 1, events_partner_room + events_partner_per_point * (({trust}) - 60.0),"
            f" select(events_whip_role == 2, select({joint}, events_joint_room, events_rival_room),"
            f" select({joint}, events_joint_other, events_other_room))))")
    judged = f"clamp(0.5 + ({room} - sum(events_whip_care * abs({text} - events_whip_line), events_part)) / events_ramp, 0.0, 1.0)"
    judged = f"select(events_whip_role == 2, min({judged}, select({joint}, events_joint_most, events_rival_most)), {judged})"
    # The DUP will not back a text with the guarantee, unless bought; partners bought back it whole.
    judged = f"select(coord(events_whip) == {DUP} and ({guarantee}), 0.0, {judged})"
    return f"select(events_whip_role == 1 and ({paid}), 1.0, {judged})"


def majority(text: str, st: str, **how) -> str:
    """The Commons majority for the deal (ayes less noes): each wing's and party's ayes, whole, summed."""
    return f"(2.0 * sum(round(events_whip_seats * {share(text, st, **how)}), events_whip) - events_total_seats)"


def eu_most(part: str, trade: str, guarantee: str) -> str:
    """How far apart `part` may stand for the EU to accept it in full, with trade at `trade`
    (EU_MOST), and with no guarantee for Northern Ireland at most IRISH_MOST for trade and laws."""
    if part == "trade":
        return f"select({guarantee}, 4.0, {IRISH_MOST})"
    most = interpolate(EU_MOST[part], trade)
    return f"min({most}, select({guarantee}, 4.0, {IRISH_MOST}))" if part == "laws" else most


def by_part(values: list[str]) -> str:
    """A formula over events_part: the value for each part, in PARTS' order."""
    return chain(values, "coord(events_part) + 1")


def aim_part(part: str, aim: str = "events_own_line") -> str:
    """The place the Brexit aim asks for on a part of the deal (AIM_PARTS)."""
    return aim if part == "trade" else interpolate(AIM_PARTS[part], aim)


def moved(q: dict, o: dict, part: str = "trade") -> str:
    """The place of a part of the deal after an answer, as a formula of its place now."""
    now, aim = PART_STATE[part], aim_part(part)
    move = o["parts"].get(part, o["move"] if part == "trade" else None)
    if move is None and o["move"] is not None and (o["move"] == "toward" or q.get("turn")):
        move = o["move"]  # A step to the party's line is a step on every part
    if move is None:
        return now
    if move == "toward":
        return f"clamp({now} + clamp({aim} - {now}, -0.5, 0.5), 0.0, 4.0)"
    if isinstance(move, tuple):
        return number(move[1]) if move[0] == "to" else f"min({now}, {number(move[1])})"
    if q.get("turn"):  # changes won toward the party's own line
        return f"clamp({now} + clamp({aim} - {now}, {-move}, {move}), 0.0, 4.0)"
    return f"clamp({now} + {number(move)}, 0.0, 4.0)"


def interpolate(values: list[float], x: str) -> str:
    """A formula: `values` (at the places 0, 1, ... 4) read at the place `x`, straight between."""
    out = number(values[-1])
    for k in range(len(values) - 2, -1, -1):
        a, b = values[k], values[k + 1]
        out = f"select(({x}) < {k + 1}.0, {number(a)} + {number(round(b - a, 6))} * (({x}) - {k}.0), {out})"
    return out


def redrawn(q: dict, o: dict) -> bool:
    """Whether the answer changes the text of a deal not yet ratified (or signs it)."""
    if not q.get("brexit") or q["name"] in ("future_talks", "repair_talks", "transition_ends"):
        return False
    return o["move"] is not None or bool(o["parts"]) or q["name"] == "money_border"


def in_the_end(kind: str, q: dict, o: dict) -> str:
    """What the answer `o` to `q` leads to in the end, against staying in the EU (a
    share): the ending's figure in ECONOMY at the place the text then has; no deal's after an answer
    that leaves with none or after no deal; nothing with the chance a referendum stops Brexit."""
    table = ECONOMY[kind]
    if q["name"] == "transition_ends":
        return "0.0"
    # The deal as the EU would sign it.
    signed = q["name"] not in ("future_talks", "repair_talks")
    text = f"events_{q['name']}_text_{1 + q['options'].index(o)}[events_part: trade]" if redrawn(q, o) else "events_deal_text[events_part: trade]"
    place = "4.0" if o["name"] == "no_deal" else text if signed else moved(q, o)
    no_deal = o["name"] == "no_deal" or q["name"] == "repair_talks"
    figure = interpolate(table["deal"], place)
    if no_deal:
        figure = f"{figure} + {number(round(table["no_deal"] - table["deal"][-1], 6))}"
    if o["name"] == "referendum":
        figure = f"(1.0 - events_remain_odds) * ({figure})"
    return figure


def write(out_dir: Path) -> tuple[str, str]:
    """The text of the mod's mod.toml and brexit.toml."""
    lines = [HEAD]

    def add(kind: str, name: str, **spec) -> None:
        add_table(lines, f"{kind}.{name}", spec)

    def var(name, ty, expr, doc=None, label=None, plain=None, unit="1", initial=None, dims=None, phase="politics"):
        add("var", name, label=label, doc=doc, type=ty, unit=unit, plain=plain, phase=phase, dims=dims, initial=initial, expr=expr)

    def state(name, ty, initial, nxt, doc=None, label=None, unit="1"):
        add("state", name, label=label, doc=doc, type=ty, unit=unit, phase="politics", initial=initial, next=nxt)

    for q in QUESTIONS:
        if any(o["chance"] for o in q["options"]):
            lines.append(f"[stream.events_{q['name']}_luck]\n")
        if q.get("draw"):
            lines.append(f"[stream.events_{q['name']}_chance]\n")
    lines.append("[stream.events_referendum_luck]\n")
    for shock in world.SHOCKS:  # Each world shock's shift has its own draw
        lines.append(f"[stream.events_{shock}_luck]\n")

    lines.append("# ---------------------------------------------------------------- sizes\n")
    for name, ty, value, doc in PARAMS:
        add("param", f"events_{name}", doc=doc, type=ty, unit="1", value=value)
    add("param", "events_eu_payments", type="money", unit="GBP/month", value=750000000,
        doc="Net payments to the EU a month, about £9bn a year (2017 prices): they end at exit")
    add("param", "events_eu_migration", type="real", unit="person/year", value=80000.0,
        doc="How much lower net migration from the EU is once free movement ends (about 100,000 a year came in the year to June 2017)")
    add("param", "events_winter_list", type="int", unit="person", value=4100000,
        doc="The NHS waiting list above which a winter brings a crisis: 4.1 million (it was about 4 million in mid-2017)")
    add("param", "events_prison_line", type="real", unit="person", value=82000.0,
        doc="Prisoners, less the places built since 2017, above which prisons can run out of places")
    add("param", "events_new_cells", type="real", unit="person", value=1000.0,
        doc="Prison places a government orders when prisons are full")
    add("param", "events_safe_routes", type="real", unit="person/year", value=5000.0,
        doc="Refugees a year who come by safe routes opened to answer the small boats: up to 20,000 Afghans were offered places in 2021 (National Audit Office, 2026; read)")
    add("param", "events_settlement", type="money", unit="GBP/month", value=200000000,
        doc="The rest of the settlement with the EU paid each month after a deal's transition, about £2.4bn a year: with the payments in the transition about £35bn in all")

    add("param", "events_interest_received", type="money", unit="GBP/month", value=round(1.5e9 / 0.6 / 12),
        doc="What each point on Bank Rate adds to the interest the government is paid on its loans and deposits, a month: £1.5bn a year for 0.6 points (OBR, Fiscal risks report, July 2019, paragraph 10.39)")

    # ------------------------------------------------------------------ the Commons
    lines.append("# ---------------------------------------------------------------- the Commons and the line\n")
    # Named, as "why it moved" names it under Exit day.
    var("events_month", "int", "months_elapsed - 1", label="Months gone by", doc="The month being run, counted from May 2017 (0)")
    var("events_own_line", "real", "1.0 * brexit_line",
        doc="Where the government wants the deal: its Brexit aim, on the line from 0 (stay in the single market and customs union) to 4 (no deal)")
    whips = [w[0] for w in WHIPS]
    lines.append("[dim.events_whip]")
    lines.append("members = [" + ", ".join(f'"{k}"' for k in whips) + "]")
    lines.append("labels = [" + ", ".join(f'"{w[1]}"' for w in WHIPS) + "]")
    lines.append("")

    def over(values) -> str:
        return chain([number(v) for v in values], "coord(events_whip) + 1")
    var("events_whip_bloc", "int", chain([str(w[2]) for w in WHIPS], "coord(events_whip) + 1", "0"),
        doc="The party each wing or party is in, by its place in the list of blocs", dims=["events_whip"])
    var("events_whip_place", "real", over([w[4] for w in WHIPS]), dims=["events_whip"],
        doc="Where each wing or party wants the deal, on the line from 0 to 4 (a judgement)")
    var("events_whip_main", "real", over([w[5] for w in WHIPS]), dims=["events_whip"],
        doc="1 for a party's largest wing, its loyalists and ministers; 0 else")
    # The four parts of the deal, each wing's and party's line on each, and how much it cares.
    lines.append("[dim.events_part]")
    lines.append("members = [" + ", ".join(f'"{k}"' for k in PARTS) + "]")
    lines.append("labels = [" + ", ".join(f'"{k}"' for k in PART_LABELS) + "]")
    lines.append("")
    for name, table, doc in (
            ("events_whip_line", [[w[4], *LINES[w[0]][0]] for w in WHIPS], "Where each wing or party wants each part of the deal, from 0 (close to the EU) to 4 (apart)"),
            ("events_whip_care", [list(LINES[w[0]][1]) for w in WHIPS], "How much of each wing's or party's judgement of the deal each part takes (adding to 1)")):
        for row in table:
            assert len(row) == 4 and (name == "events_whip_line" or abs(sum(row) - 1.0) < 1e-9), (name, row)
        var(name, "real", by_part([over([row[j] for row in table]) for j in range(4)]), dims=["events_whip", "events_part"], doc=doc)
    # In the month of an election the whips count the House just elected, as the board shows it; the model
    # stores the new House for the month after.
    var("events_house", "int", "select(election_now, projected_seats, seats)", unit="seat", dims=["bloc"],
        doc="Each party's seats in the House, the one just elected in the month of an election")
    # A wing's seats are its share of its party's, whole; the last wing has the rest.
    seats = []
    for k, w in enumerate(WHIPS):
        n = f"1.0 * events_house[bloc: {w[2]}]"
        if w[3] == 1.0:
            seats.append(n)
        elif k + 1 < len(WHIPS) and WHIPS[k + 1][2] == w[2]:
            seats.append(f"round({n} * {number(w[3])})")
        else:
            first = [x for x in WHIPS if x[2] == w[2]][:2]
            seats.append(f"{n} - round({n} * {number(first[0][3])}) - round({n} * {number(first[1][3])})")
    var("events_whip_seats", "real", chain(seats, "coord(events_whip) + 1"), unit="seat", dims=["events_whip"],
        label="Seats", doc="The seats each wing or party holds")
    var("events_whip_role", "int",
        "select(events_whip_bloc == player_bloc, 0, select(select(election_now, would_govern[bloc: events_whip_bloc], governing[bloc: events_whip_bloc]), 1, select(events_whip_bloc == 1 - player_bloc, 2, 3)))",
        dims=["events_whip"], doc="0 your party, 1 a party that supports the government, 2 the main opposition, 3 another party")
    var("events_total_seats", "real", unit="seat", expr="1.0 * sum(events_house, bloc)", doc="The seats taken in the Commons")
    # The wing you lead, and how much more or less each wing of your party trusts you.
    var("events_wing_row", "int", f"select({CON}, 0, 3) + player_wing",
        doc="The row of the whips' count that is the wing you lead")
    trusts = []
    for w in WHIPS:
        rows = [x for x in WHIPS if x[2] == w[2]]
        if w[2] in WINGS:
            j = rows.index(w)
            values = [number(row[5][j]) for row in WINGS[w[2]]]
            trusts.append(f"select(player_bloc == {w[2]}, select(player_wing == 0, {values[0]}, select(player_wing == 1, {values[1]}, {values[2]})), 0.0)")
        else:
            trusts.append("0.0")
    var("events_whip_trust", "real", chain(trusts, "coord(events_whip) + 1"),
        dims=["events_whip"], doc="How much more (or less) each wing of your party trusts you than the party as a whole (WINGS)")
    var("events_whip_standing", "real", "select(events_whip_role == 0, clamp(party_standing_new + events_whip_trust, 0.0, 100.0), 0.0)",
        label="Trusts you", dims=["events_whip"], doc="Your standing with each wing of your party, 0 to 100")
    var("events_remain_odds", "real", wing(tuple(f"events_remain_odds_{w[0]}" for w in WINGS[1]),
                                           tuple(f"events_remain_odds_{w[0]}" for w in WINGS[0])),
        doc="The chance a second referendum stops Brexit, called by your government")
    var("events_guarantee", "bool", "events_money_border_choice == 1 or events_force_place >= 0.0", doc="Whether the text holds the guarantee on the Irish border")

    # A text as asked, and as the EU would sign it: what each part stands past the EU's most
    # costs acceptance, and a text under EU_SIGNS moves toward the EU's terms until it is signed.
    def draw(asked: str, text: str, places: list[str], guarantee: str, accept: str, accept_label=None, gap: str = ""):
        gap = gap or f"{text}_gap"
        var(asked, "real", by_part(places), dims=["events_part"], doc="Where the government's text puts each part of the deal, from 0 (close to the EU) to 4 (apart)")
        trade = f"{asked}[events_part: trade]"
        var(f"{text}_most", "real", by_part([eu_most(p, trade, guarantee) for p in PARTS]), dims=["events_part"],
            doc="How far apart each part may stand for the EU to accept it in full")
        var(gap, "real", f"max({asked} - {text}_most, 0.0)", dims=["events_part"], doc="How far each part stands past what the EU accepts in full")
        cost = by_part([f"select({guarantee}, {EU_COST[p]}, {EU_COST_IRISH})" if p == "laws" else number(EU_COST[p]) for p in PARTS])
        var(f"{text}_cost", "real", f"sum({cost} * {gap}, events_part)", doc="What the text costs with the EU, for every part past what it accepts in full")
        var(accept, "real", f"clamp(100.0 - {text}_cost, 0.0, 100.0)", label=accept_label,
            doc=f"How far the EU accepts the text, 0 to 100; it signs at {EU_SIGNS:.0f} or more")
        var(text, "real", f"{asked} - {gap} * max(1.0 - {100.0 - EU_SIGNS} / max({text}_cost, 1.0), 0.0)", dims=["events_part"],
            doc="Where each part of the deal stands as the EU would sign it")
    draw("events_deal_asked", "events_deal_text", [PART_STATE[p] for p in PARTS], "events_guarantee", "events_deal_accept", "EU accepts")
    var("events_deal_gdp", "real", interpolate(ECONOMY["gdp"]["deal"], "events_deal_text[events_part: trade]"), label="GDP in the end",
        doc="GDP fifteen years on with the deal as the EU would sign it, against staying in the EU")
    var("events_deal_bill", "real", interpolate(MONEY_BILL, PART_STATE["money"]), doc="The settlement the text offers, in £bn")
    # The whips' count, wing by wing and party by party, for the text as it stands. It
    # is counted from the first round of talks until the deal is ratified or the country leaves.
    var("events_whip_counted", "bool", "events_stage_next == 0 and events_talks_stage >= 1 and events_talks_stage < 6 and not events_passed_now",
        doc="Whether the whips count the deal now: from the first round of talks until it is ratified or the country leaves")
    var("events_whip_ayes", "real", f"select(events_whip_counted, round(events_whip_seats * {share('events_deal_text', 'party_standing_new', conc=SAID)}), 0.0)",
        label="For the deal", unit="seat", dims=["events_whip"],
        doc="The MPs of each wing or party who would vote for the deal now, as the whips count it")
    var("events_whip_noes", "real", "select(events_whip_counted, events_whip_seats - events_whip_ayes, 0.0)",
        label="Against the deal", unit="seat", dims=["events_whip"],
        doc="The MPs of each wing or party who would vote against the deal now")
    # The part of the deal that costs each wing or party's votes: the one it minds most. A
    # party that votes against for being the opposition has none.
    var("events_whip_minds", "real", "events_whip_care * abs(events_deal_text - events_whip_line)", dims=["events_whip", "events_part"],
        doc="How much each wing or party minds each part of the deal")
    minds = [f"events_whip_minds[events_part: {p}]" for p in PARTS]
    worst = "0"
    for k in range(4, 0, -1):
        worst = f"select({minds[k - 1]} >= max(max({minds[0]}, {minds[1]}), max({minds[2]}, {minds[3]})), {k}, {worst})"
    var("events_whip_part", "int",
        f"select(events_whip_noes <= 0.0 or events_whip_role == 2 and not {JOINT}, 0,"
        f" select(coord(events_whip) == {DUP} and events_guarantee, 3, {worst}))",
        dims=["events_whip"], doc="The part of the deal that costs its votes: 1 trade, 2 money, 3 borders, 4 laws; 0 for none")
    var("events_deal_against", "real", "sum(select(events_whip_part == coord(events_part) + 1, events_whip_noes, 0.0), events_whip)",
        label="Votes lost", unit="seat", dims=["events_part"], doc="The MPs who vote against the deal for each part of it")
    var("events_majority_now", "real", "select(events_whip_counted, 2.0 * sum(events_whip_ayes, events_whip) - events_total_seats, 0.0)",
        label="Majority for the deal", unit="seat",
        doc="Ayes less noes if the deal were put to the Commons now, as the whips count it: the sum of each wing's and party's")
    var("events_months_left", "int", "select(events_stage_next == 0, max(events_exit_next - events_month, 0), 0)",
        label="Months to exit day", doc="Months until the country leaves the EU, this one counted")
    # The board shows the months to exit day only while there is an exit day ahead.
    var("events_member", "bool", "events_stage_next == 0", doc="The country is still a member of the EU")
    var("events_extension", "real", "select(events_exit_month > events_exit_first, 3.0, 7.0)",
        doc="How far more time moves exit day: seven months the first time, three after")

    # ------------------------------------------------------------------ what the other questions do
    lines.append("# ---------------------------------------------------------------- the other questions\n")
    terms, rooms = watch_others(var, out_dir)
    var("events_others", "int", " + ".join(terms), doc="How many of the game's other questions are put next month")
    firm = [f"events_opens_{name}" for name, _s, _a, room in other_questions(out_dir) if not room]
    var("events_firm_others", "int", " + ".join(firm) or "0", doc="How many scandals and challenges to your leadership are put next month (they wait for nothing)")
    # The questions put so far, and whether there is room for one that can give way.
    shown = [f"select({name}_open, 1, 0)" for name, _s, _a, _r in other_questions(out_dir)]
    shown += [f"select(events_{q['name']}_open, 1, 0)" for q in QUESTIONS]
    var("events_open_now", "int", " + ".join(shown), doc="How many questions are put this month")
    state("events_quiet", "int", 0, "select(events_open_now > 0, 0, events_quiet + 1)", doc="The months in a row in which no question was put, before this month")
    # The count starts again every five years, a Parliament's length: a game goes on past its first term,
    # and a limit counted from May 2017 left its second with one question or none.
    state("events_asked", "int", 0, f"select(mod(events_month + 1, {QUESTION_YEARS}) == 0, 0, events_asked + events_open_now)",
          doc="How many questions were put before this month, counted afresh every five years")
    # Before exit, four more are kept for the votes on the deal and what follows a lost one; after it,
    # two for the talks that follow, until the transition's last month to extend it.
    var("events_room_left", "bool", "events_asked + events_open_now + 2 + select(events_brexit_stage == 0, 4, select(events_brexit_stage == 1 and "
        f"(events_future_talks_choice == 0 or events_month < {JUN_2020}) or events_brexit_stage == 2 and events_repair_talks_choice == 0, 2, 0)) <= events_term_questions",
        doc="Whether these five years have room for two more questions that can give way (scandals, the model's own and those from the state of the country), with four kept for the votes on the deal before exit and two for the talks after it")

    # ------------------------------------------------------------------ each question
    party_terms, capital_terms, partner_terms = [], [], []
    dilemmas = []
    brexit_starts = []
    state_starts: list[str] = []
    state_before = "0"
    near: list[str] = []
    for i, q in enumerate(QUESTIONS, 1):
        n = f"events_{q['name']}"
        opts = q["options"]
        lines.append(f"# ---------------------------------------------------------------- {q['label']}\n")
        # A question put once (no `again`) may still be put again by events_force, for the checks.
        again = q.get("again")
        guard_force = f"not {n}_open and ({n}_choice == 0 or {n}_age + 1 >= {waits(q)})"
        guard_open = guard_force if again is not None else f"not {n}_open and {n}_choice == 0"
        if q.get("state"):
            # A question from the state of the country waits for room, as the model's own do:
            # none while two others are put next month, counting the questions of this kind before it.
            when = f"({q['start']}) and events_firm_others + events_brexit_opening + events_dated_opening + {state_before} < 2"
            room = "events_room_left"  # They give way when the game is nearly full
            if q["name"] == "conference":
                # After no deal the conference may take the last place, or a bank in trouble takes it in some terms and the
                # last year and a half has no question.
                room = (f"(events_room_left or events_brexit_stage == 2 and events_repair_talks_choice > 0 and events_asked + events_open_now"
                        f" + events_firm_others + events_brexit_opening + events_dated_opening + {state_before} < events_term_questions)")
            when = f"{when} and {room}"
        elif q.get("world"):
            # A question of the world's shocks, in its shock's month (moved by the shift) or a
            # month or two after while two others are put, counting the other dated questions that can
            # fall in the same months.
            at = f"events_{q['world']}_month + {q['after']}"
            when = (f"events_month + 1 >= {at} and events_month + 1 <= {at} + 2"
                    f" and events_firm_others + events_brexit_opening + {' + '.join(near) or '0'} < 2")
        elif q.get("start"):
            when = q["start"]
        elif q.get("brexit"):
            when = f"events_month + 1 == {q['month']} and events_brexit_stage == 0"
        else:
            # A question of the years waits a month or two while two others are put.
            when = (f"events_month + 1 >= {q['month']} and events_month + 1 <= {q['month'] + 2}"
                    f" and events_firm_others + events_brexit_opening < 2")
        if "side" in q:  # A question for one side only
            when = f"player_bloc == {q['side']} and ({when})"
        if q.get("requires"):
            when = f"({q['requires']}) and ({when})"
        var(f"{n}_starts", "bool",
            f"select(events_force > 0, events_force == {i} and {guard_force}, player_governs and ({when}) and {guard_open})",
            doc="Whether the question is put next month")
        # The dated questions a world question may meet in its months.
        if q.get("world") or (not q.get("brexit") and not q.get("state") and q.get("month", 0) >= world.PANDEMIC - world.SHIFT_MOST - 3):
            near.append(f"select({n}_starts, 1, 0)")
        if q.get("brexit"):
            brexit_starts.append(f"select({n}_starts, 1, 0)")
        if q.get("state"):
            state_starts.append(f"select({n}_starts, 1, 0)")
            state_before = " + ".join(state_starts)
        now = f"{n}_age == 0"

        def stated(kind: str, label: str, values: list[str], plain=True, unit="1"):
            for k, v in enumerate(values, 1):
                var(f"{n}_{kind}_{k}", "real", v, label=label, plain=(plain and unit == "1") or None, unit=unit, initial=0.0,
                    doc=f"What the answer {opts[k - 1]['label']} does to it")
            var(f"{n}_{kind}_done", "real", f"select({now}, {chain([f'prev({n}_{kind}_{k})' for k in range(1, len(values) + 1)], f'{n}_choice')}, 0.0)",
                label=label, plain=(plain and unit == "1") or None, unit=unit, doc="What the answer given this month did to it")

        # The text each answer leaves, as asked and as the EU would sign it.
        def guaranteed(k: int) -> str:
            return ("true" if opts[k - 1]["name"] == "all" else "false") if q["name"] == "money_border" else "events_guarantee"
        for k, o in enumerate(opts, 1):
            if redrawn(q, o):
                draw(f"{n}_asked_{k}", f"{n}_text_{k}", [moved(q, o, p) for p in PARTS], guaranteed(k), f"{n}_eu_{k}")

        def text_after(k: int) -> str:
            return f"{n}_text_{k}" if redrawn(q, opts[k - 1]) else "events_deal_text"

        # The party's standing: an answer's own figure, and where it moves the text, a point for each
        # step toward or away from the party's line (16 for a whole step).
        parties = []
        for o in opts:
            p = number(o["party"])
            if q.get("brexit") and o["move"] is not None:
                p = f"({p} + 16.0 * (abs(events_deal_place - events_own_line) - abs({moved(q, o)} - events_own_line)))"
            parties.append(p)
        if any(p != "0.0" for p in parties):
            stated("party", "Party", [f"round({p})" for p in parties])
            party_terms.append(f"{n}_party_done")
        if any(o["capital"] for o in opts):
            stated("capital", "Political capital", [number(-o["capital"]) if not isinstance(o["capital"], str) else f"0.0 - {o['capital']}" for o in opts])
            capital_terms.append(f"{n}_capital_done")
        # How far each answer moves the support of the parties that keep you in office.
        if any(number(o["partner"]) != "0.0" for o in opts):
            stated("partner", "Partners", [f"round({number(o['partner'])})" for o in opts])
            partner_terms.append(f"{n}_partner_done")
        # The majority the deal would have in the Commons after the answer (for the vote itself: the
        # majority it gets, or nothing for a delay).
        if q["name"] == "deal_vote":
            st = "party_standing_new"
            # Put now: the whips' count as the sheet shows it, wing by wing (events_whip_ayes).
            votes = ["2.0 * sum(events_whip_ayes, events_whip) - events_total_seats", majority("events_deal_text", st, paid="true", conc=SAID),
                     majority("events_deal_text", st, conc="1.0"), "0.0", majority(text_after(5), st, conc=SAID, joint="true")]
            stated("majority", "Majority for the deal", votes, unit="seat")
        elif q.get("brexit") and not q.get("turn") and q["name"] not in ("future_talks", "repair_talks", "transition_ends"):
            votes = []
            for k, o in enumerate(opts):
                if q.get("turn") and o["name"] != "again":
                    votes.append("0.0")
                    continue
                conc = "1.0" if (q["name"] == "final_text" and o["name"] == "say") else "0.0"
                votes.append(majority(text_after(k + 1), f"party_standing_new + {parties[k]}", conc=conc, guarantee=guaranteed(k + 1),
                                      trust=f"clamp(events_partner_trust + {number(o['partner'])}, 0.0, 100.0)"))
            stated("majority", "Majority for the deal", votes, unit="seat")
            # How far the EU accepts the text each answer leaves (before it is signed).
            if q["name"] != "final_text":
                stated("accept", "EU accepts", [f"round({n}_eu_{k})" if redrawn(q, o) else "round(events_deal_accept)" for k, o in enumerate(opts, 1)])
        # After exit: the barriers to trade with the EU each answer leads to, once phased in.
        if q["name"] in ("future_talks", "repair_talks"):
            stated("barrier", "Barriers to EU trade, in the end", [BARRIER.format(place=moved(q, o)) for o in opts])
        # What each answer leads to in the end, against staying in the EU: GDP and
        # consumer prices fifteen years on (ECONOMY), by the place the text then has, no deal, or
        # the chance a referendum stops Brexit.
        if q.get("brexit"):
            for kind, label in (("gdp", "GDP in the end"), ("prices", "Prices in the end")):
                values = [in_the_end(kind, q, o) for o in opts]
                if len(set(values)) > 1:
                    stated(kind, label, values)
        kinds = {}
        for o in opts:
            for kind in o["stated"]:
                kinds.setdefault(kind, None)
        for kind in kinds:
            label = {"exit": "Exit day moves", "remain": "Brexit stopped", "deaths": "Deaths",
                     "budget": "Budget in the end", "defence": "Defence, share of GDP", "emissions": "Emissions in ten years"}[kind]  # Two lines at most
            stated(kind, label, [o["stated"].get(kind, "0.0") for o in opts])
        if any(o["chance"] for o in opts):
            label = "Government falls"  # A chance, two lines at most
            for k, o in enumerate(opts, 1):
                var(f"{n}_chance_{k}", "real", o["chance"] or "0.0", label=label, initial=0.0, doc=f"The chance the Commons votes the government down with the answer {o['label']}")
            used = chain([f"prev({n}_chance_{k})" for k in range(1, len(opts) + 1)], f"{n}_choice")
            var(f"{n}_chance_done", "real", f"select({now}, {used}, 0.0)", label=label, doc="The chance the answer given this month met")
            var(f"{n}_lost", "bool", f"{now} and {n}_choice > 0 and rand({n}_luck) < {n}_chance_done and not look_ahead",
                label="Confidence vote lost", doc="Whether the Commons voted the government down this month")

        # The dilemma.
        dilemmas += dilemma_head(n, q, again or 1)
        for o in opts:
            dilemmas += dilemma_option(n, o, o["effect"])
            if o["raises"]:
                dilemmas.append("raise = { " + ", ".join(f"{lever} = {by}" for lever, by in o["raises"].items()) + " }")
            dilemmas.append("")

    var("events_brexit_opening", "int", " + ".join(brexit_starts) or "0", doc="How many Brexit questions are put next month")
    var("events_state_opening", "int", " + ".join(state_starts) or "0", doc="How many questions from the state of the country are put next month")

    # ------------------------------------------------------------------ the vote and the timetable
    lines.append("# ---------------------------------------------------------------- the vote and the timetable\n")
    v = "events_deal_vote"
    var("events_vote_majority", "real", unit="seat", expr=f"select({v}_age == 0 and {v}_choice >= 1 and {v}_choice != 4, {v}_majority_done, 0.0)",
        doc="The majority the deal got in the Commons this month (nought for no vote)")
    var("events_passed_now", "bool", f"{v}_age == 0 and {v}_choice >= 1 and {v}_choice != 4 and {v}_majority_done > 0.0",
        doc="Whether the Commons passed the deal this month")
    var("events_lost_now", "bool", f"{v}_age == 0 and {v}_choice >= 1 and {v}_choice != 4 and {v}_majority_done <= 0.0",
        doc="Whether the Commons voted the deal down this month")
    c = "events_crossroads"
    var("events_turn", "int", "select(events_crossroads_age == 0, events_crossroads_choice, select(events_deadline_age == 0, events_deadline_choice, 0))",
        doc="The answer given this month at a turning point (after a lost vote, or with exit day close): 1 again, 2 more time, 3 an election, 4 no deal, 5 a referendum")
    answered = "events_turn"
    var("events_fell", "bool", "events_crossroads_lost or events_deadline_lost", doc="Whether the Commons voted the government down this month")
    var("events_referendum_draw", "real", "rand(events_referendum_luck)", doc="This month's draw for a second referendum, from 0 to 1")
    # The result in figures: Remain's share is over a half exactly when Remain wins.
    var("events_remain_share", "real",
        "select(events_referendum_month > 0 and events_month == events_referendum_month, 0.5 + 0.1 * (events_referendum_odds - events_referendum_draw), 0.0)",
        label="Remain's share in the second referendum", doc="Remain's share of the vote in a second referendum held this month; nought in any other month")
    var("events_remain_won", "bool",
        "events_referendum_month > 0 and events_month == events_referendum_month and events_referendum_draw < events_referendum_odds and not look_ahead",
        doc="Whether a second referendum stopped Brexit this month")
    var("events_referendum_now", "bool", "events_referendum_month > 0 and events_month == events_referendum_month",
        doc="Whether a second referendum is held this month")
    # The talks: each round answered sets its stage; a vote passed, or Leave winning a referendum, ratifies.
    talks = "events_talks_stage"
    for q in [q for q in QUESTIONS if q.get("stage")]:
        talks = f"select(events_{q['name']}_age == 0 and events_{q['name']}_choice > 0, max({talks}, {q['stage']}), {talks})"
    talks = f"select(events_passed_now or events_referendum_now and not events_remain_won, 6, select({answered} == 1, max({talks}, 5), {talks}))"
    state("events_talks_stage", "int", 0, talks, label="Brexit talks",
          doc="The rounds of talks done: 1 the order of talks, 2 money and the border, 3 a transition, 5 the final text, 6 a deal ratified")
    # In a look ahead nobody answers the questions on the way. Exit day waits in it while a Brexit question waits, or once
    # an election has put the player out: no answer to another question may end in no deal. Where the player's own answers
    # have settled it (a deal passed, no deal chosen, no vote left before exit day), nothing waits and exit day comes.
    waiting = " or ".join(f"events_{q['name']}_open and events_{q['name']} == 0" for q in QUESTIONS if q.get("brexit"))
    var("events_exit_waits", "bool", f"look_ahead and events_force_ending <= 0 and events_brexit_stage == 0 and {NOT_DECIDED} and (not player_governs or {waiting})",
        doc="Whether a look ahead holds exit day this month: a Brexit question waits for an answer, or the player is out of office")
    # Each month of talks before the final text, the text moves a little toward the Brexit
    # aim. Every part does. An answer moves the parts; from the final text on, the parts
    # stand as the EU signs them. Leaving with no deal puts them at the far end: the barriers then fall
    # only through talks. For the checks and the measures a place set from the start (not
    # after no deal), the other parts at what that aim asks for.
    # An ending forced to no deal is the no deal a player gets: a deal the answers have passed does not count (DEAL_COUNTS).
    no_deal_now = f"events_brexit_stage == 0 and events_month >= events_exit_next and not ((events_talks_stage >= 6 or events_passed_now) and {DEAL_COUNTS} or events_force_ending == 1 or events_exit_waits)"
    for p in PARTS:
        now = PART_STATE[p]
        place = (f"clamp({now} + select(events_brexit_stage == 0 and events_talks_stage >= 1 and events_talks_stage < 5,"
                 f" clamp({aim_part(p)} - {now}, 0.0 - events_pull, events_pull), 0.0), 0.0, 4.0)")
        for q in QUESTIONS:
            if not q.get("brexit"):
                continue
            n = f"events_{q['name']}"
            for k, o in enumerate(q["options"], 1):
                after = None
                if q["name"] == "final_text":
                    after = f"{n}_text_{k}[events_part: {p}]" if redrawn(q, o) else f"events_deal_text[events_part: {p}]"
                elif q["name"] == "deal_vote" or q.get("turn"):
                    after = f"{n}_text_{k}[events_part: {p}]" if redrawn(q, o) else None
                elif redrawn(q, o) or p == "trade" and o["move"] is not None:
                    after = moved(q, o, p)
                if after is not None and after != now:
                    place = f"select({n}_age == 0 and {n}_choice == {k}, {after}, {place})"
        place = f"select({no_deal_now}, 4.0, {place})"
        place = f"select(events_force_place >= 0.0 and events_deal_place < 3.999, {aim_part(p, 'events_force_place')}, {place})"
        label, doc = {
            "trade": ("The deal's place", "Where the text puts trade with the EU, from 0 (stay in the single market and customs union) to 4 (leave with no deal)"),
            "money": ("Money", "Where the text puts the settlement with the EU, from 0 (paid in full, with yearly payments) to 4 (nothing)"),
            "borders": ("Borders", "Where the text puts free movement, from 0 (kept) to 4 (ended)"),
            "laws": ("Laws", "Where the text puts the EU's rules and court, from 0 (both kept) to 4 (no role)")}[p]
        state(now, "real", PART_START[p], place, label=label, doc=doc)
    state("events_joint", "bool", False, "select(election_now, false, select(events_deal_vote_age == 0 and events_deal_vote_choice == 5, true, events_joint))",
          doc="Whether the deal was written with the opposition, with no election since")
    var("events_talks_busy", "bool", "events_brexit_stage == 0 and events_talks_stage >= 1",
        doc="Whether the Brexit talks are under way: the model's own questions wait until they end")
    state("events_mine_last", "int", 0, "events_brexit_opening + events_dated_opening + events_state_opening",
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
        label="Exit day after your answers", doc="Exit day, after this month's answers")
    # Exit day as last agreed with the EU: moved by more time, an election or a
    # referendum, not by a vote again.
    agreed = (f"select(events_brexit_stage != 0, events_exit_agreed,"
              f" select({answered} == 2 or {answered} == 3 or events_fell or {answered} == 5, events_exit_next, events_exit_agreed))")
    state("events_exit_agreed", "int", MAR_2019, agreed, doc="Exit day as last agreed with the EU, counted from May 2017")
    state("events_exit_month", "int", MAR_2019, "events_exit_next", label="Exit day",
          doc="The month the country leaves the EU, counted from May 2017 (22 is March 2019)")
    state("events_election_month", "int", 0, f"select({answered} == 3 or events_fell, events_month + 1, events_election_month)",
          doc="The month of a general election called early, counted from May 2017; 0 for none")
    state("events_referendum_month", "int", 0, f"select(events_fell, 0, select({answered} == 5, events_month + 4, events_referendum_month))",
          doc="The month of a second referendum, counted from May 2017; 0 for none")
    state("events_referendum_odds", "real", 0.0, f"select({answered} == 5, prev({c}_remain_5), events_referendum_odds)",
          doc="The chance the second referendum stops Brexit, as stated when it was called")
    stage = ("select(events_brexit_stage != 0, events_brexit_stage, select(events_remain_won, 4,"
             " select(events_month >= events_exit_next, select(events_force_ending > 0, events_force_ending,"
             " select(events_talks_stage >= 6 or events_passed_now, 1, select(events_exit_waits, 0, 2))), 0)))")
    var("events_stage_next", "int", stage, doc="Where Brexit stands after this month: as events_brexit_stage")
    state("events_brexit_stage", "int", 0, "events_stage_next", label="Brexit",
          doc="0 a member of the EU, 1 left with a deal, 2 left with no deal, 4 stayed after a second referendum")

    # ------------------------------------------------------------------ what leaving does
    lines.append("# ---------------------------------------------------------------- what leaving does\n")
    var("events_out_months", "real",
        "select(events_brexit_stage == 2, 1.0 * (events_month - events_exit_month),"
        " select(events_brexit_stage == 1, 1.0 * (events_month - select(events_transition_choice == 3, events_exit_month,"
        " events_transition_end + select(events_transition_ends_choice == 1, 12, 0))), -1.0))",
        label="Time since trade with the EU changed", doc="Months since trade with the EU changed: since exit with no deal (or with no transition), since the end of the transition with a deal")
    var("events_barrier", "real",
        f"{BARRIER.format(place='events_deal_place')} * clamp(events_out_months / select(events_brexit_stage == 2, 12.0, 36.0), 0.0, 1.0)",
        # A share of prices, shown as a per cent ("0.0"; a plain number hid that it was one).
        label="Barriers to EU trade", initial=0.0,
        doc="Barriers on trade with the EU from leaving, as a share of prices: by the deal's place (2.5% in the single market and customs union, 10% with no deal), phased in over three years from the end of the transition, or over a year after no deal")
    # Free movement ends unless the country keeps it; by the borders part of the
    # deal, a preference for EU workers keeping part of it.
    var("events_free_movement_ended", "real", "clamp(events_out_months / 24.0, 0.0, 1.0) * clamp(events_deal_borders / 3.0, 0.0, 1.0)", initial=0.0,
        doc="How far the end of free movement has worked through, over two years: none in the single market")
    var("events_eu_migration_cut", "real", "events_free_movement_ended * events_eu_migration", unit="person/year", initial=0.0,
        doc="How much lower net migration from the EU is now, a year")
    var("events_payments_ended", "bool", "events_out_months >= 0.0", initial=False, doc="Whether net payments to the EU have ended")
    var("events_payments_saved", "money", "select(events_payments_ended, round(events_eu_payments * trend_index * (1.0 - events_kept_share * clamp(1.0 - events_deal_money, 0.0, 1.0))), 0)",
        unit="GBP/month", initial=0, label="Payments to the EU no longer made", doc="Net payments to the EU no longer made this month: all of them, or part in the single market")
    # After no deal the money goes on what the government had promised with it. Its policy was to spend all it saved on farm
    # support, industry and science (OBR, Fiscal risks report, July 2019, paragraph 10.22 and table 10.9: the same sum is spent with
    # a deal and with none). To the end of 2020, when the promises to the farms and for new projects run out, that is all of it; then
    # what the projects under way had still to get (PROJECTS). The rest is saved.
    years = [f"events_month <= {DEC_2020 + 12 * n}, {number(round(b / 12, 4))}" for n, b in enumerate(PROJECTS, 1)]
    projects = "0.0"
    for one in reversed(years):
        projects = f"select({one}, {projects})"
    var("events_promises_due", "money", f"select(events_brexit_stage == 2, select(events_month <= events_transition_end, events_payments_saved, min(events_payments_saved, round(events_billion * {projects}))), 0)",
        unit="GBP/month", initial=0, label="Promised to farms, science and regions", doc="What the government has to spend this month in place of the payments to the EU, after leaving with no deal")
    # What the month's report names under the budget balance: the end of payments with a deal, and with none, where they go on
    # what was promised, the month those promises start to run out.
    var("events_deal_payments_saved", "money", "select(events_brexit_stage == 2, 0, events_payments_saved)", unit="GBP/month", initial=0,
        doc="Net payments to the EU no longer made this month, after leaving with a deal")
    var("events_payments_freed", "money", "select(events_brexit_stage == 2, events_payments_saved - events_promises_due, 0)", unit="GBP/month", initial=0,
        doc="Net payments to the EU no longer made this month, less what is spent in their place after leaving with no deal")
    # Tariffs after no deal. Those on goods from the EU end if talks reach a basic deal (the trade place down to 3, a free
    # trade deal). Before exit the duty on goods from elsewhere went to the EU, so it was in prices and not in receipts.
    for name, other in (("eu", " * select(events_deal_place > 3.001, 1.0, 0.0)"), ("rest", "")):
        var(f"events_tariff_on_{name}", "real", f"select(events_brexit_stage == 2, select(events_out_months < 12.0, events_tariff_{name}_first, events_tariff_{name}){other}, 0.0)",
            initial=0.0, label=f"Tariffs on imports from {'the EU' if name == 'eu' else 'outside the EU'}", doc=f"Tariffs on imports from {'the EU' if name == 'eu' else 'outside the EU'}, as a share of them: none before exit or with a deal")
    var("events_settlement_part", "real", f"max(events_deal_bill - {TRANSITION_BILL}, 0.0) / {MONEY_BILL[2] - TRANSITION_BILL}", initial=1.0,
        doc="The settlement left after the transition, as a share of what £35bn leaves, by the money part of the deal")
    var("events_settlement_now", "money",
        "select(events_brexit_stage == 1 and events_out_months >= 0.0 and events_out_months < events_settlement_months, round(events_settlement * trend_index * events_settlement_part), 0)",
        unit="GBP/month", initial=0, label="The settlement with the EU", doc="The settlement with the EU paid this month: after a deal's transition, for some years")
    # Uncertainty. Business holds back investment and the pound falls while no deal
    # is ratified, more as exit day nears and the harder the aim; a ratified deal settles it, no
    # deal raises it for a time, and Brexit stopped ends it.
    target = ("select(events_month < 2, events_uncertainty_start,"
              " select(events_brexit_stage == 4, 0.0,"
              " select(events_brexit_stage == 2, max(1.0 - 0.03 * events_out_months, 0.3),"
              " select(events_brexit_stage == 1, select(events_out_months < 0.0, 0.15, 0.0) + 0.1 * events_deal_place / 4.0,"
              f" select(events_talks_stage >= 6 and {DEAL_COUNTS}, 0.15 + 0.1 * events_deal_place / 4.0,"
              " clamp(0.25 + 0.25 * events_own_line / 4.0 + 0.35 * clamp(1.0 - events_months_left / 24.0, 0.0, 1.0)"
              " + 0.15 * min(events_defeats, 1), 0.0, 1.0))))))")
    var("events_uncertainty_target", "real", target, doc="Where uncertainty over Brexit is heading, from 0 (settled) to 1 (no deal at hand)")
    state("events_uncertainty", "real", UNCERTAINTY_START,
          "events_uncertainty + (events_uncertainty_target - events_uncertainty) / events_uncertainty_months",
          label="Uncertainty over Brexit", doc="How unsure business is of what Brexit brings, from 0 (settled) to 1 (no deal at hand)")
    var("events_investment_factor", "real", "1.0 - events_investment_effect * (events_uncertainty - events_uncertainty_start)",
        plain=True, initial=1.0, label="Uncertainty over Brexit", doc="Business investment against mid-2017's, for uncertainty over Brexit")
    # How hard a Brexit the markets expect: the barriers the deal's place leads to as a share of the
    # most (no deal 1), nothing once Brexit is stopped. Mid-2017's pound already priced the text's
    # first place (2, a close partnership).
    var("events_hardness", "real", f"select(events_brexit_stage == 4, 0.0, select(events_brexit_stage == 2, 1.0, {BARRIER_SHARE}))",
        plain=True, doc="How hard a Brexit the markets expect, from 0 (none) to 1 (no deal)")
    var("events_sterling_target", "real",
        f"1.0 - events_sterling_uncertainty * (events_uncertainty - events_uncertainty_start) - events_sterling_hardness * (events_hardness - {BARRIER.format(place='2.0')} / events_barrier_most)"
        " - select(events_brexit_stage == 2, events_sterling_no_deal, 0.0)",
        initial=1.0, doc="Where the pound is heading: lower with uncertainty over Brexit and the harder the Brexit expected, and lower again after no deal")
    # Households drew on savings when the pound fell in 2016 (pound_volume_response). After no deal they do not: the
    # OBR's stress test has them spend 2.7% less in cash in 2020 and 3.5% less in 2021 with prices up to 1% higher
    # (table 10.4). Without this they spent more in cash after no deal, and VAT rose.
    state("events_pound_prices_held", "real", 0.0, "select(events_brexit_stage == 2, events_pound_prices_held, sterling_wedge)",
          doc="What the pound's fall had added to prices when the country left with no deal")
    var("events_spending_kept", "real", "select(events_brexit_stage == 2, 1.0 - (1.0 - pound_volume_response) * max(sterling_wedge - events_pound_prices_held, 0.0) - curve(events_out_months, events_no_deal_spending), 1.0)", plain=True, initial=1.0,
        label="Leaving with no deal", doc="What households spend after no deal, against drawing on savings to pay for dearer imports")
    var("events_productivity_loss", "real", "events_productivity_most * events_barrier / events_barrier_most * select(events_brexit_stage == 2, events_no_deal_extra * clamp(events_out_months / events_no_deal_loss_months, 0.0, 1.0), 1.0)", plain=True, initial=0.0,
        label="Barriers to trade with the EU", doc="How much lower output per job is heading, for the barriers to trade with the EU")

    # Homes and capital after no deal: what the barriers take off house prices, as they follow (statistics.toml),
    # and the homes sold. Stamp duty, capital gains tax and inheritance tax fall with them.
    # Buyers look ahead: prices turn at exit, by the barriers to come and not those in place. The OBR has them 7.5% below its
    # forecast with a deal over 2020 and 13.6% over 2021 (table 10.2).
    var("events_house_fall_target", "real",
        f"select(events_brexit_stage == 2, events_no_deal_house_prices * {BARRIER_SHARE}, 0.0)", plain=True, initial=0.0,
        label="Leaving with no deal", doc="How much lower house prices are heading after leaving with no deal, beside what lower incomes do")
    state("events_house_fall", "real", 0.0,
          "events_house_fall + (events_house_fall_target - events_house_fall) / 12.0",
          label="House prices lost to no deal", doc="How much lower house prices are after leaving with no deal, beside what lower incomes do")
    for name, points in (("sales", NO_DEAL_SALES), ("investment", NO_DEAL_INVESTMENT), ("spending", NO_DEAL_SPENDING), ("hoarding", NO_DEAL_HOARDING), ("vat", NO_DEAL_VAT)):
        points = ", ".join(f"{{ x = {x}, y = {y} }}" for x, y in points)
        lines.append(f'[table.events_no_deal_{name}]\nkind = "curve"\nx_unit = "1"\nunit = "1"\npoints = [{points}]\n')
    var("events_investment_kept", "real", "select(events_brexit_stage == 2, 1.0 - curve(events_out_months, events_no_deal_investment), 1.0)", plain=True, initial=1.0,
        label="Leaving with no deal", doc="Business investment after leaving with no deal, beside what uncertainty and lower sales do to it")
    var("events_hours_lost", "real", "select(events_brexit_stage == 2, curve(events_out_months, events_no_deal_hoarding), 0.0)", plain=True, initial=0.0,
        label="Leaving with no deal", doc="How much less each hour of work makes after leaving with no deal, as firms keep workers they have less work for")
    var("events_hours_lost_now", "real", "(1.0 - events_hours_lost) / (1.0 - prev(events_hours_lost)) - 1.0", plain=True, initial=0.0,
        label="Leaving with no deal", doc="What less work in each hour does to pay this month, after leaving with no deal")
    var("events_vat_lost", "real", "select(events_brexit_stage == 2, curve(events_out_months, events_no_deal_vat), 0.0)", plain=True, initial=0.0,
        label="Leaving with no deal", doc="How much less VAT comes in after leaving with no deal, beside what lower spending takes")
    # What firms sold, how much of their income they paid out and Bank Rate, as the country left: what follows is measured from them.
    for name, start, label, doc in (("sales", "private_demand / trend_index", "Firms' sales when the country left", "What firms sold in a month when the country left, against the economy's trend"),
                             ("payout", "payout_factor", "Firms' payout when the country left", "What firms paid out against their usual share when the country left"),
                             ("bank_rate", "bank_rate", "Bank Rate when the country left", "Bank Rate when the country left")):
        var(f"events_{name}_at_exit", "real", f"select(events_brexit_stage == 2 and prev(events_brexit_stage) == 2, prev(events_{name}_at_exit), {start})",
            initial=0.0, plain=None if name == "sales" else True, unit="GBP/month" if name == "sales" else "1", label=label, doc=doc)
    var("events_homes_sold", "real",
        f"select(events_brexit_stage == 2, 1.0 - curve(events_out_months, events_no_deal_sales) * {BARRIER_SHARE}, 1.0)", plain=True, initial=1.0,
        label="Homes and offices sold after no deal", doc="Homes, offices and shops sold after leaving with no deal, against those sold with a deal")
    # Leave and Remain voters judge the Brexit aim for as long as it stands, and what
    # happens for a year or two: leaving with a deal, with no deal, Brexit stopped, a second
    # referendum that Leave wins.
    state("events_stage_age", "int", 99, "select(events_stage_next != events_brexit_stage, 0, min(events_stage_age + 1, 99))",
          doc="Months since Brexit last changed stage (99 at most)")
    var("events_brexit_standing", "real",
        # The aim counts from the month after the election of June 2017 (month 1), whose result is fixed.
        f"select(events_month > 1, events_line_effect * (events_own_line - 2.0) * ({LEAVE} - {REMAIN}), 0.0)"
        f" + select(events_brexit_stage == 1 and events_stage_age < 12, 0.015 * {LEAVE} - 0.005 * {REMAIN},"
        f" select(events_brexit_stage == 2 and events_stage_age < 12, 0.005 * {LEAVE} - 0.02 * {REMAIN},"
        f" select(events_brexit_stage == 4 and events_stage_age < 24, 0.02 * {REMAIN} - 0.04 * {LEAVE}, 0.0)))"
        " + select(events_referendum_month > 0 and events_month > events_referendum_month and events_month <= events_referendum_month + 12"
        f" and events_brexit_stage != 4, 0.01 * {LEAVE} - 0.01 * {REMAIN}, 0.0)"
        # Each time the Commons votes the deal down, up to three, voters think less of
        # a government that cannot pass its own deal, until the country leaves. The Conservatives
        # fell from about 40% in January 2019 to about 30% in April, over three defeats and a delay
        # (the polls of the time, remembered); the delay's own cost is on its answer.
        f" - select(events_brexit_stage == 0, events_defeat_effect * min(events_defeats, 3) * (1.0 + {LEAVE}), 0.0)",
        dims=["voter_type"], doc="What the Brexit aim and what has happened to Brexit do to the government's standing with each kind of voter")

    # By where Brexit stands after this month's answers and votes, so in the month the
    # country leaves its ending is on and the clock is off (they lagged a month).
    add("situation", "events_exit_clock", label="Exit day",
        doc="The country leaves the EU on exit day, with the deal the Commons passes or with none",
        start="events_stage_next == 0 and months_elapsed >= 1", end="events_stage_next != 0")
    add("situation", "events_left_deal", label="Left the EU with a deal", good=True,
        doc="The country has left the EU with a deal. Trade stays as it was until the transition ends",
        start="events_stage_next == 1")
    add("situation", "events_left_no_deal", label="Left the EU with no deal",
        doc="Trade with the EU meets new barriers. They rise over a year",
        start="events_stage_next == 2")
    add("situation", "events_stayed", label="Brexit stopped", good=True,
        doc="A second referendum voted to remain in the EU",
        start="events_stage_next == 4")

    shocks(var, state, add, lines)

    lines.append("# ---------------------------------------------------------------- what the answers did, together\n")
    var("events_party_now", "real", " + ".join(party_terms) or "0.0", label="Your decisions",
        doc="What the answers given this month did to your party's standing", plain=True)
    var("events_capital_now", "real", " + ".join(capital_terms) or "0.0", label="Your decisions",
        doc="What the answers given this month added to the political capital earned (a cost is below nought)", plain=True)
    var("events_force_unused", "int", "events_force", doc="The force switch, read so that it is in every run")
    # The support of the parties that keep the government in office: the terms of supply
    # set it, and Brexit's answers move it. It widens or narrows their room in the vote on the deal.
    var("events_partner_now", "real", " + ".join(partner_terms) or "0.0",
        doc="What the answers given this month did to the support of the parties that keep the government in office", plain=True)
    state("events_partner_trust", "real", 60.0, "clamp(events_partner_trust + events_partner_now, 0.0, 100.0)",
          label="Partners' support", doc="How firmly the parties that keep the government in office back it, 0 to 100")
    add("situation", "events_partner_strain", label="Partners' support strained",
        doc="The parties that keep the government in office are losing patience. They give the Brexit deal less room",
        start="events_partner_trust < events_partner_strained and player_governs and months_elapsed >= 3",
        end="events_partner_trust >= events_partner_strained + 5.0 or not player_governs")

    claim = next(q for q in QUESTIONS if q["name"] == "pay_claim")
    var("events_pay_award", "real", "prev(events_pay_award) * select(events_pay_claim_age == 0, "
        + chain([repr(PAY_AWARDS[o["name"]]) for o in claim["options"]], "events_pay_claim_choice", "1.0") + ", 1.0)",
        label="Pay claims met", doc="How much higher public pay is for the pay claims met so far", plain=True, initial=1.0, phase="income")
    var("events_eu_migration_due", "real", "events_eu_migration * select(events_brexit_stage == 1 or events_brexit_stage == 2, "
        "clamp(events_deal_borders / 3.0, 0.0, 1.0), 0.0) - events_eu_migration_cut", unit="person/year",
        doc="How much further net migration from the EU will fall from the end of free movement, whatever the government does")

    # What the allies count as defence, against the output of the month: the game's line for defence, and what the
    # summit's own answer and the one on Ukraine add to purchases.
    summit = next(q for q in QUESTIONS if q["name"] == "defence_summit")
    var("events_defence_share", "real", f"(spending_by_function[function: 2] * {DEFENCE_COUNTED} + procurement * select(events_defence_summit_age < 48, "
        + chain([repr(DEFENCE_MORE[o["name"]]) for o in summit["options"]], "events_defence_summit_choice", "0.0") + ", 0.0)"
        f" + procurement * select(events_ukraine_choice == 3, {UKRAINE_MORE['defence']}, select(events_ukraine_choice == 1 and events_ukraine_age < 24, {UKRAINE_MORE['arms']}, 0.0))) / gdp",
        label="Defence spending", doc="Defence spending as NATO counts it, as a share of GDP", initial=0.0)

    lines.append("# ---------------------------------------------------------------- the questions\n")
    lines += dilemmas

    lines.append("# ---------------------------------------------------------------- into the model\n")

    def patch(kind: str, name: str, expr: str) -> None:
        """One of the model's own formulas changed; "{base}" in it is what it was."""
        lines.append(f'[patch.{kind}.{name}]\n{"next" if kind == "state" else "expr"} = "{expr}"\n')

    # The model's own questions wait while two others are put in the month, and while one of this
    # deck's is put this month or was last month: in the Brexit years they come later, into the quiet.
    lines.append("# A question of the model's own waits while two others are put in the month, or one of these this month or last.")
    for name, before in rooms:
        if name in OFF:
            patch("var", f"{name}_room", "false")
            continue
        # In the pandemic the Bank bought bonds and the state stood behind bank loans:
        # lenders and banks do not fail from its borrowing and its slump, and the virus's questions come.
        quiet = " and not events_world_cover" if name in world.COVERED else ""
        patch("var", f"{name}_room", f"{before} + 2 * (events_brexit_opening + events_dated_opening + events_state_opening + events_mine_last) < 2 and not events_talks_busy and events_room_left{quiet}")
    # The party does not challenge its leader while the pandemic's support lasts (the
    # first vote on Johnson's leadership came in June 2022).
    patch("var", "party_due", "{base} and not events_world_cover")
    # No scandal strikes the government's own party once the game is nearly full of questions.
    patch("var", "scandal_strikes", "{base} and (coord(bloc) != player_bloc or events_room_left)")
    patch("var", "party_standing_new", "clamp({base} + select(party_begun, events_party_now, 0.0), 0.0, 100.0)")
    patch("var", "cabinet_brexit_done", "events_brexit_stage != 0")
    patch("var", "capital_earned", "{base} + events_capital_now")
    patch("state", "labour_force", "{base} * (1.0 - events_leaving_work)")
    patch("state", "consumer_price_index", "{base} * (1.0 + events_world_wedge)")
    patch("var", "government_standing", "{base} + events_brexit_standing + events_world_standing")
    # The month after one is called holds the election: the countdown on the board and in Parliament says so. The model's
    # own count (months_to_election) runs on to the end of the Parliament.
    var("events_months_to_vote", "int", "select(events_turn == 3 or events_fell, 1, select(election_now, 0, months_to_election))",
        label="Months to the next general election", doc="Months until the next general election, one called early counted; 0 in the month of one")
    patch("var", "election_now", "{base} or events_election_month > 0 and events_month == events_election_month")
    # An election called early judges the pledges in full, on their course so far.
    patch("var", "pledge_weight", "select(events_election_month > 0 and events_month == events_election_month"
          " and pledge_term and not pledge_opening, 1.0, {base})")
    # The barriers of Brexit are what checks, rules and tariffs cost, as a share of prices: they cut trade with the EU each
    # way and raise import prices. After no deal the tariffs among them are paid to the government.
    patch("var", "exports_by_partner", "{base} * select(coord(partner) == 0, max(1.0 - events_export_response * prev(events_barrier), 0.0), 1.0)")
    patch("var", "imports_by_partner", "{base} * select(coord(partner) == 0, max(1.0 - events_import_response * prev(events_barrier), 0.0), 1.0)")
    # Firms at home sell in place of the imports the barriers keep out, and take workers for it, as under a tariff.
    patch("var", "tariff_home_goods", "{base} + imports_by_partner[partner: 0] * (1.0 / max(1.0 - events_import_response * prev(events_barrier), 0.1) - 1.0)")
    var("events_tariffs", "money", "round(prev(events_tariff_on_eu) * imports_by_partner[partner: 0] + prev(events_tariff_on_rest) * (sum(imports_by_partner, partner) - imports_by_partner[partner: 0]))",
        unit="GBP/month", initial=0, phase="spending", label="Tariffs after leaving with no deal", doc="Tariffs paid this month after leaving with no deal")
    patch("flow", "customs_duties", "{base} + events_tariffs")
    # Tariffs on goods from the EU are a new cost to firms, so their profits and corporation tax are lower. Those on the rest are not new.
    patch("var", "operating_profit", "{base} - round(prev(events_tariff_on_eu) * imports_by_partner[partner: 0]) - events_payout_held")
    # What firms hold back from owners when cash is short is still profit, and taxed: only what the slump takes from both lowers it.
    # The OBR has profits outside oil 6.3% below its forecast with a deal in 2020 and 6.7% in 2021 (table 10.2).
    var("events_payout_held", "money", "select(prev(events_brexit_stage) == 2, round(other_income * (prev(events_payout_at_exit) / payout_factor - 1.0)), 0)", unit="GBP/month", phase="spending", initial=0,
        label="Profits firms hold on to after no deal", doc="What firms no longer pay out since leaving with no deal, against their usual share of what they sell")
    # The barriers have raised prices by the tariffs already, so what is paid in tariffs does not raise them again.
    patch("var", "tax_wedge_target", "{base} + (cost_pass_through * prev(events_barrier) * imports_by_partner[partner: 0] - tariff_pass_through * events_tariffs) / private_demand")
    # The Bank looks through what the barriers add to prices after no deal, as it does what the pound adds: the OBR has it cut
    # Bank Rate to about 0.2% by the end of 2020 (paragraph 10.16). The Bank's own worst cases of November 2018 had it rise, to 1.8% or 5.5%.
    var("events_barrier_prices", "real", f"prev(events_barrier_prices) + (select(prev(events_brexit_stage) == 2, {BARRIER_ON_PRICES}, 0.0) - prev(events_barrier_prices)) / price_adjust_months",
        initial=0.0, phase="accounts", doc="What the barriers to trade with the EU have added to shop prices since leaving with no deal")
    var("events_barrier_inflation", "real", "prev(events_barrier_inflation) + (12.0 * (events_barrier_prices - prev(events_barrier_prices)) - prev(events_barrier_inflation)) / 6.0",
        initial=0.0, phase="accounts", label="Inflation from the barriers to EU trade", doc="The part of consumer inflation that comes from the barriers to trade with the EU after leaving with no deal")
    patch("flow", "transfers_abroad", "{base} - prev(events_payments_saved) + prev(events_settlement_now)")
    # Farm support and grants: cash to firms, as subsidies are.
    add("flow", "events_promises", label="Farms, science and regions after no deal", **{"from": "government", "to": "firms"}, phase="spending",
        doc="What the government spends in place of the payments to the EU after leaving with no deal: farm support, science and projects in the regions that the EU paid for", expr="prev(events_promises_due)")
    patch("var", "public_spending", "{base} + events_promises")
    patch("var", "policy_migration_factor", "{base} - prev(events_eu_migration_cut) / (year * per_step(sum(net_migration, region)))")
    # A new term's pledge asks for a fifth less than where net migration is going, not than where it stands: with a deal
    # free movement ends in the months about the election of 2022, and the fall it brings kept the pledge with nothing done.
    row = "pledge_net_migration_annual"
    patch("var", f"{row}_change", f"{{base}} - (1.0 - {row}_stride) * events_eu_migration_due")
    # An election before the way out is settled does not offer it: no one can say where net migration is going, and leaving
    # with no deal took it from 224,000 to 146,000 with nothing done, under a goal of 179,000 (stage S103).
    patch("var", f"{row}_open", "{base} and (pledge_opening or events_brexit_stage != 0)")
    # After no deal a new term's pledge on the deficit asks for what the plan of March 2022 had (tools/uk/pledges.py) and what no
    # deal adds to it. It is offered only while the OBR's stress test runs: no published path says how far a country
    # that left with no deal could cut its deficit after that.
    row = "pledge_budget_balance"
    most = f"({row}_stride + events_no_deal_deficit)"
    patch("var", f"{row}_change", f"select(events_brexit_stage == 2, round(0.0 - {most} * gdp) - budget_balance, {{base}})")
    patch("var", f"{row}_open", f"select(events_brexit_stage == 2, events_month <= events_no_deal_deficit_to and budget_balance < 0.0 - {1 + NEAR} * {most} * gdp, {{base}})")
    patch("flow", "public_pay", "round({base} * events_pay_award)")
    patch("var", "public_real_pay", "{base} * events_pay_award")
    # House prices after no deal turn at exit, by the barriers to come, and fall less if talks repair some trade.
    patch("var", "house_price_target", "{base} * (1.0 - prev(events_house_fall_target))")
    # Business rates follow the stock of buildings, not sales: they are "little changed" in the OBR's stress test, as in the
    # crisis of 2008 (paragraph 10.38). Stamp duty follows homes sold (below), not sales.
    var("events_sales_lost", "real", "select(prev(events_brexit_stage) == 2, 1.0 - private_demand / (prev(events_sales_at_exit) * trend_index), 0.0)", plain=True, phase="spending", initial=0.0,
        label="Sales firms lost after no deal", doc="How much less firms sell than when the country left with no deal, against the economy's trend")
    patch("flow", "production_taxes", "{base} + round((business_rates_2017 + stamp_duty_2017) * trend_index * events_sales_lost)")
    patch("flow", "vat", "round({base} * (1.0 - prev(events_vat_lost)))")
    patch("flow", "other_receipts", "{base} + round(events_interest_received * trend_index * select(prev(events_brexit_stage) == 2, 100.0 * (prev(bank_rate) - prev(events_bank_rate_at_exit)), 0.0))")
    # Less work in each hour lowers pay, as slower output per job does. Exports keep to what jobs can make.
    patch("state", "private_pay_per_worker", "{base} * (1.0 + prev(events_hours_lost_now))")
    patch("var", "pay_ahead", "({base} + 1.0) / (1.0 - prev(events_hours_lost)) - 1.0")
    patch("var", "output_per_hour", "{base} * (1.0 - prev(events_hours_lost))")
    # The taxes on homes and capital fall after no deal with prices and sales.
    patch("var", "policy_stamp_duties", "{base} - round((stamp_duty_2017 * trend_index + {base}) * (1.0 - prev(events_homes_sold) * pow(1.0 - prev(events_house_fall), events_no_deal_stamp_response)))")
    patch("var", "cgt_change", "{base} - round((cgt_2017 * trend_index + {base}) * (1.0 - pow(1.0 - prev(events_house_fall), events_no_deal_gains_response)))")
    patch("var", "inheritance_tax_change", "{base} - round((inheritance_tax_2017 * trend_index + {base}) * (1.0 - pow(1.0 - prev(events_house_fall), events_no_deal_estates_response)))")
    # The economy through the model's own channels (tools/uk/brexit.py, ECONOMY).
    patch("var", "policy_labour_force_growth", "{base} - times_step(migrant_labour_share * prev(events_eu_migration_cut) / year) / labour_force")
    patch("var", "business_investment", "round({base} * prev(events_investment_factor) * prev(events_investment_kept) * events_cut_investment)")
    patch("state", "sterling", "sterling + (prev(events_sterling_target) - sterling) / events_sterling_months")
    patch("var", "productivity_target", "{base} - 100.0 * prev(events_productivity_loss) - 100.0 * events_scarring")
    patch("flow", "new_home_loans", f"round({{base}} * max(1.0 - {LOANS_PER_SALE} * (1.0 - prev(events_homes_sold)), 0.0))")
    patch("flow", "consumption", "round({base} * prev(events_spending_kept) * select(world_events == 1, events_cut_consumption, 1.0))")
    # The world's shocks through the model's own channels (shocks(), below). With the
    # switch off (`world_events` 0) each formula is the model's own, so the game is as it was.
    for kind, name, expr in WORLD_PATCHES:
        formula = f"select(world_events == 1, {expr}, {{base}})"
        if name == "bank_rate_rule":  # and it looks through the barriers' prices after no deal (above)
            formula = f"max({formula} - bank_rate_inflation_weight * events_barrier_inflation, bank_rate_floor)"
        patch(kind, name, formula)
    text = "\n".join(lines).rstrip() + "\n"
    dated = " + ".join(f"select(events_{q['name']}_starts, 1, 0)" for q in QUESTIONS if not q.get("brexit") and not q.get("state")) or "0"
    text = text.replace("[var.events_brexit_opening]", f'[var.events_dated_opening]\ndoc = "How many questions of the years are put next month"\ntype = "int"\nunit = "1"\nphase = "politics"\nexpr = "{dated}"\n\n[var.events_brexit_opening]', 1)
    mod = ('# The Brexit years (stages S43.3 and S43.4). GENERATED by tools/uk/brexit.py; do not edit.\n'
           '[mod]\nid = "events"\nname = "The Brexit years"\nversion = "1.0"\nmodel = "uk"\n'
           'description = "Brexit as dated questions, a vote in the Commons and exit day, and the other questions of 2017 to 2019."\nfiles = ["brexit.toml"]\n')
    return mod, text


# What the world's shocks do, through the model's own channels: (kind, name, formula).
WORLD_PATCHES = [
    ("flow", "dwellings", "round({base} * events_cut_dwellings)"),
    ("flow", "exports", "round({base} * events_cut_exports)"),
    ("var", "service_target", "{base} * events_cut_services"),
    ("var", "treatments", "{base} * events_nhs_treated"),
    ("var", "referrals", "{base} * events_nhs_referred"),
    ("var", "deaths", "{base} * (1.0 + events_excess_deaths)"),
    ("var", "private_employment_wanted", "max({base}, events_jobs_floor)"),
    ("flow", "subsidies", "{base} + events_furlough_cost + events_energy_cost"),
    ("flow", "procurement", "{base} + events_health_spend"),
    ("var", "policy_benefits", "{base} + events_household_help_cost"),
    ("var", "energy_bills", "round({base} * (1.0 + events_energy_paid) / (1.0 + events_world_wedge) - events_household_help)"),
    ("var", "consumer_inflation_annual", "{base} + events_world_inflation"),
    ("state", "borrowing_smoothed", "select(borrowing_smoothed < -0.5, borrowing_to_gdp, borrowing_smoothed"
     " + (borrowing_to_gdp - events_excused - borrowing_smoothed) / borrowing_smooth_months)"),
    ("var", "bank_rate_rule", f"max({{base}} - {world.LOOK_THROUGH!r} * bank_rate_inflation_weight * max(events_world_inflation, 0.0), bank_rate_floor)"),
]


def shocks(var, state, add, lines) -> None:
    """The world's shocks after 2019 (tools/uk/world.py): when each comes, its warning,
    and what it does. The questions are in QUESTIONS (`world`); their answers pick the paths."""
    w = world
    lines.append("# ---------------------------------------------------------------- the world's shocks (stage S43.9)\n")
    politics_var = var

    def var(name, ty, expr, **spec):  # noqa: F811 - the economy reads these in its own phases: they come first
        politics_var(name, ty, expr, phase="labour", **spec)
    var("events_now", "int", "months_elapsed", doc="The month being run, counted from May 2017 (0), for the economy's phases")
    add("param", "events_billion", type="money", unit="GBP/month", value=1000000000,
        doc="£1bn a month, in 2017 money: the scale of the state's spending on the virus")
    add("param", "events_payment", type="money", unit="GBP/year/household", value=int(2 * w.PAYMENT),
        doc="A payment to every household over six months, as a rate a year: £400 in all")
    var("events_world_on", "bool", "world_events == 1", doc="Whether the world's shocks after 2019 come in this game")
    var("events_world_shifted", "bool", "world_events == 1 and world_shift == 1", doc="Whether the dates of world events are shifted (the start screen's tick)")
    # When each comes: in its month in history, or (with the shift ticked) moved by a draw made in the
    # game's first month, the order kept.
    nxt = {}
    for shock, month in w.SHOCKS.items():
        var(f"events_{shock}_draw", "int", f"floor(rand(events_{shock}_luck) * {2 * w.SHIFT_MOST + 1}.0) - {w.SHIFT_MOST}",
            doc="This month's draw for how far the shock moves, in months, when the dates of world events are shifted")
        moved = f"select(world_events == 1, {month} + select(world_shift == 1, events_{shock}_draw, 0), {w.NEVER})"
        if shock == "gas":
            moved = f"max({moved}, events_pandemic_next + {w.GAS_AFTER_PANDEMIC})"
        if shock == "invasion":
            moved = f"max({moved}, events_gas_next + {w.INVASION_AFTER_GAS})"
        nxt[shock] = moved
        var(f"events_{shock}_next", "int", f"select(events_now == 0, {moved}, events_{shock}_month)",
            doc="The month the shock comes, after this month's draw")
        words = {"pandemic": "The month the pandemic reaches the country", "gas": "The month gas prices jump",
                 "invasion": "The month Russia invades Ukraine"}[shock]
        state(f"events_{shock}_month", "int", month, f"events_{shock}_next", label="Expected",
              doc=f"{words}, counted from May 2017; drawn in the first month when the dates of world events are shifted")
        var(f"events_{shock}_age", "int", f"events_now - events_{shock}_month",
            doc="Months since the shock came (below nought before it)")
    a = "events_pandemic_age"
    var("events_virus_near", "bool", f"{a} >= -{w.WARN['pandemic']} and {a} < {w.NEAR_MONTHS}",
        doc="Whether the virus is near: from its warning through its first year")
    var("events_world_cover", "bool", f"{a} >= -2 and {a} < {w.COVER_MONTHS}",
        doc="Whether the Bank and the state stand behind lenders and banks through the pandemic")
    lock, wave = "events_lockdown_choice", "events_way_out_choice"

    def paths(first: dict, winter: list, out: dict, age: str) -> str:
        one = f"select({lock} == 1, {w.series(first['early'], age)}, select({lock} == 3, {w.series(first['light'], age)}, {w.series(first['history'], age)}))"
        two = w.series(winter, age, 7)
        at = w.WAY_OUT_AT
        three = (f"select({wave} == 1, {w.series(out['fast'], age, at)}, select({wave} == 3, {w.series(out['slow'], age, at)},"
                 f" {w.series(out['history'], age, at)}))")
        return f"({one} + {two} + {three})"
    var("events_limits", "real", paths(w.FIRST_WAVE, w.WINTER, w.WAY_OUT, a), label="Limits", plain=True,
        doc="How strict the limits on daily life are this month, from 0 (none) to 1 (the spring of 2020)")
    var("events_limits_next", "real", paths(w.FIRST_WAVE, w.WINTER, w.WAY_OUT, f"{a} + 1"),
        doc="How strict the limits will be next month, as the answers stand")
    var("events_excess_deaths", "real", paths(w.FIRST_DEATHS, w.WINTER_DEATHS, w.WAY_OUT_DEATHS, a), plain=True,
        doc="Deaths above the usual this month, as a share of a month's usual deaths")
    for name, cut in (("consumption", "consumption"), ("investment", "investment"), ("dwellings", "dwellings"),
                      ("exports", "exports"), ("services", "services")):
        scar = f" - {w.SCAR_SPENDING[name]!r} * clamp(1.0 * {a} / {w.SCAR_MONTHS}.0, 0.0, 1.0)" if name in w.SCAR_SPENDING else ""
        var(f"events_cut_{name}", "real", f"1.0 - {w.CUT[cut]!r} * events_limits{scar}", plain=True, initial=1.0,
            doc=f"What the limits leave of {name.replace('consumption', 'household spending').replace('investment', 'business investment').replace('dwellings', 'house building').replace('services', 'public services')}")
    var("events_nhs_treated", "real",
        f"max(1.0 - {w.CUT['treatments']!r} * events_limits - 0.4 * events_excess_deaths"
        f" - select({a} >= 1 and {a} < {w.NHS_SLOW_MONTHS}, {w.NHS_SLOW!r} * min(1.0 * {a} / {w.NHS_RAMP}.0, 1.0), 0.0), 0.2)", plain=True, initial=1.0,
        doc="What the pandemic leaves of the NHS's planned treatments: wards closed by limits and filled by the sick, then kept apart for two years")
    var("events_nhs_referred", "real",
        f"1.0 - {w.CUT['referrals']!r} * events_limits + select({a} >= {w.NHS_RETURN_FROM} and {a} < {w.NHS_RETURN_TO},"
        f" {w.NHS_RETURN!r} * min(1.0 * ({a} - {w.NHS_RETURN_FROM}) / {w.NHS_RAMP}.0, 1.0), 0.0)",
        plain=True, initial=1.0, doc="New referrals against the usual: fewer under limits, then the need held back comes back")
    var("events_scarring", "real", f"{w.SCAR!r} * clamp(1.0 * {a} / {w.SCAR_MONTHS}.0, 0.0, 1.0)", plain=True, initial=0.0,
        doc="How much lower output per job is heading for good after the pandemic")
    var("events_leaving_work", "real", f"select({a} >= 0 and {a} < {w.SCAR_MONTHS}, {w.LEFT_WORK / w.SCAR_MONTHS!r}, 0.0)",
        label="Workers who leave for good", doc="The share of the labour force that leaves it for good this month after the pandemic")
    var("events_health_spend", "money", f"round(events_billion * trend_index * {w.series([x / 1e9 for x in w.HEALTH_RESPONSE], a)})",
        unit="GBP/month", initial=0, doc="The state's spending on the virus this month: tests, equipment and vaccines")
    # The job retention scheme (the answer to "Jobs in the lockdown"; history's when none is given).
    f = "events_furlough_choice"
    var("events_furlough_on", "bool",
        f"{f} != 3 and {a} >= 0 and {a} < select({f} == 2, {w.FURLOUGH_MONTHS['short']}, {w.FURLOUGH_MONTHS['full']})",
        doc="Whether the job retention scheme runs this month")
    var("events_furloughed", "real", f"select(events_furlough_on, {w.FURLOUGH_SHARE!r} * min(1.0, 1.4 * events_limits) * private_employment, 0.0)",
        unit="person", label="On furlough", doc="Jobs on the job retention scheme this month")
    var("events_furlough_cost", "money",
        f"select(events_furlough_on, round({w.FURLOUGH_PAY!r} * select({f} == 2, {w.FURLOUGH_RATE['short']!r}, 1.0) * events_furloughed * private_pay_per_worker), 0)",
        unit="GBP/month", initial=0, label="Job retention scheme", doc="What the job retention scheme costs this month")
    state("events_jobs_before", "real", 0.0,
          "select(events_month + 1 == events_pandemic_month, private_employment, events_jobs_before)", unit="person",
          doc="Private jobs in the month before the pandemic")
    var("events_jobs_floor", "real",
        f"select(events_furlough_on, select({f} == 2, {w.FURLOUGH_HOLD['short']!r}, {w.FURLOUGH_HOLD['full']!r}) * events_jobs_before, 0.0)",
        unit="person", doc="The private jobs the job retention scheme holds: a fall in demand takes away no more than these")
    # Energy: how far bills rise over their level before the gas jump, what households pay, and what
    # the state pays (the answer to "Energy bills this winter"; history's, a cap, when none is given).
    e = "events_energy_bills_choice"
    var("events_energy_rise", "real", f"{w.path(w.GAS_PATH, 'events_gas_age')} + {w.path(w.WAR_PATH, 'events_invasion_age')}",
        plain=True, doc="How far energy prices have raised a typical bill over its level before the gas jump (0.5 is half as much again)")
    var("events_energy_paid", "real", f"select({e} <= 1, min(events_energy_rise, {w.CAP_RISE!r}), events_energy_rise)",
        label="Rise in bills", plain=True, initial=0.0, doc="How far the bill households pay has risen over its level before the gas jump")
    cap = (f"select({e} <= 1, round({w.FIRMS_TOO!r} * (events_energy_rise - events_energy_paid) * energy_bills_2024"
           " * homes_2024 * household_per_home * trend_index / year), 0)")
    var("events_energy_cost", "money", cap, unit="GBP/month", initial=0, label="Help with energy bills",
        doc="What the state pays suppliers this month to hold bills down: the cap's cost, firms' part in it")
    # The payment came off every household's bill in six monthly parts, and the national accounts have it as a transfer to
    # households, not as lower prices or a subsidy to suppliers (sources.toml, ons_ebss).
    var("events_household_help", "real", f"select({e} == 2 and events_invasion_age >= 8 and events_invasion_age < 14, 1.0 * events_payment, 0.0)",
        unit="GBP/year/household", initial=0.0, label="Payment to every household", doc="What comes off each household's energy bill this month, as a rate a year")
    var("events_household_help_cost", "money", "round(events_household_help * homes_2024 * household_per_home / year)",
        unit="GBP/month", initial=0, label="Payment to every household", doc="What the payment to every household costs this month")
    var("events_reopening", "real", f"{w.REOPENING!r} * clamp(1.0 * ({a} - {w.REOPENING_FROM}) / {w.REOPENING_TO - w.REOPENING_FROM}.0, 0.0, 1.0)",
        doc="How much higher goods prices are as the world reopened after the pandemic")
    state("events_energy_peak", "real", 0.0, "max(events_energy_peak, events_energy_rise)",
          doc="The highest energy prices have raised bills so far: what firms passed on to their prices stays")
    var("events_energy_wedge", "real", f"{w.DIRECT!r} * events_energy_paid + {w.INDIRECT!r} * max(events_energy_peak, events_energy_rise)", plain=True,
        doc="How much higher consumer prices are for energy: households' bills, and firms' costs passed on (which stay)")
    var("events_world_wedge", "real", "events_energy_wedge + events_reopening", plain=True,
        doc="How much higher consumer prices are for the world's shocks")
    lines.append('[lag.events_world_wedge_year_ago]\nof = "events_world_wedge"\nsteps = 12\ninitial = 0.0\nphase = "labour"\n')
    var("events_world_inflation", "real", "(1.0 + events_world_wedge) / (1.0 + events_world_wedge_year_ago) - 1.0", initial=0.0,
        doc="The world's shocks' part of consumer price inflation over the last year: the Bank of England looks through most of it")
    # Voters and lenders look through the emergency's borrowing: the virus's and the energy bills' costs,
    # and while the Bank and the state stand behind lenders, the taxes the slump loses.
    add("state", "events_receipts_before", label=None, doc="Tax receipts a month before the pandemic", type="money",
        unit="GBP/month", phase="accounts", initial=0, next=f"select({a} < 0, public_receipts, events_receipts_before)")
    politics_var("events_excused", "real",
                 "(events_furlough_cost + events_health_spend + events_energy_cost + events_household_help_cost"
                 " + select(events_world_cover, max(events_receipts_before - public_receipts, 0), 0)) / gdp",
                 phase="accounts", doc="The emergency's borrowing as a share of output, which voters and lenders look through")
    # Voters: a rally at first, then the deaths (most for the old) and the bills.
    politics_var("events_world_standing", "real",
        f"select({a} >= 0 and {a} < 4, 0.015, 0.0) - 0.03 * events_excess_deaths * select(type_age == 4, 1.5, 1.0)"
        " - 0.012 * min(events_energy_paid, 3.0)",
        dims=["voter_type"], doc="What the world's shocks do to the government's standing with each kind of voter")
    # What the warnings and the shocks' cards state.
    var("events_virus_worst", "real", repr(-0.25), label="Output at worst", doc="How far output may fall at worst, as the scientists warn")
    var("events_virus_deaths", "real", number(DEATHS["first"]["light"]), unit="1", label="Deaths at worst",
        doc="How many may die above the usual in the first wave with few limits")
    var("events_gas_most", "real", repr(max(y for _, y in w.GAS_PATH)), label="Bills rise by", doc="How far bills may rise on the gas jump")
    var("events_war_most", "real", f"(1.0 + events_energy_rise + {max(y for _, y in w.WAR_PATH)!r}) / (1.0 + events_energy_rise) - 1.0",
        label="Bills rise by, at worst", doc="How far bills may rise next winter if war comes")
    add("situation", "events_virus_warning", label="A new virus abroad",
        doc="A new virus is spreading abroad. It may reach the country soon",
        start=f"events_pandemic_age >= -{w.WARN['pandemic']} and events_pandemic_age < 0")
    add("situation", "events_pandemic", label="Pandemic",
        doc="The virus is spreading. Limits on daily life cut output, and the NHS puts off planned treatment",
        start="events_pandemic_age >= 0 and events_limits > 0.05", end="events_pandemic_age >= 0 and events_limits < 0.03")
    add("situation", "events_gas_warning", label="Gas prices rising",
        doc="Gas prices on world markets are climbing. Energy suppliers are short of money",
        start=f"events_gas_age >= -{w.WARN['gas']} and events_gas_age < 0")
    add("situation", "events_energy_high", label="Energy prices high",
        doc="Energy bills are far above their level before the gas jump",
        start="events_energy_rise > 0.1", end="events_energy_rise < 0.05")
    add("situation", "events_war_warning", label="Troops on Ukraine's border",
        doc="Russia has massed troops on Ukraine's border. Allies warn of an invasion",
        start=f"events_invasion_age >= -{w.WARN['invasion']} and events_invasion_age < 0")
    # The end of the transition (stage S43.6 sets the date): new terms of trade with the EU. It came
    # with this stage, so it waits for the same switch (`world_events`) and the game is as it was.
    add("situation", "events_new_terms", label="New trade terms with the EU",
        doc="The transition is over. Goods crossing to the EU face checks and forms, and barriers rise over three years",
        start="events_world_on and events_brexit_stage == 1 and events_out_months >= 0.0 and events_out_months < 12.0")


if __name__ == "__main__":
    run(write, "brexit", "uk2017", __doc__)
