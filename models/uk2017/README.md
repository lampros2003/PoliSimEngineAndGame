# The UK model from 2017

This is the UK model moved back to mid-2017. The same generators write it as `models/uk`, with
base year 2017:

```
python3 tools/uk/population.py --year 2017
python3 tools/uk/regions.py --year 2017
python3 tools/uk/households.py --targets 2017
python3 -I tools/uk/households.py --build 2017 --cache DOWNLOADS
python3 -I tools/uk/industries.py --year 2017 --cache DOWNLOADS
python3 -I tools/uk/trade.py --year 2017 --cache DOWNLOADS
python3 -I tools/uk/jobs.py --year 2017 --cache DOWNLOADS
python3 -I tools/uk/emissions.py --year 2017 --cache DOWNLOADS
python3 -I tools/uk/functions.py --year 2017 --cache DOWNLOADS
python3 tools/uk/make_rules.py --year 2017
python3 -I tools/uk/elections.py --year 2017 --cache DOWNLOADS
python3 tools/uk/calibrate.py --base-year 2017
python3 tools/uk/weights.py            # two minutes; then calibrate.py again
```

Stage S43.7: `households.py --build 2017` reads `ashe3_2017` and `ashe6_2017`; `industries.py`
reads `iot2017`; `functions.py` reads `pesa2019_ch5`; trade, jobs and emissions read the same
files as 2024's, at their 2017 columns. Each writes into `data/` (or `households/`), and the
files are committed. `calibrate.py` reads them, so it needs no downloads.

`elections.py --year 2017` needs the four results files named in `tools/uk/sources.toml`
(`ge2015`, `ge2015parties`, `ge2017`, `ge2017parties`) in the folder `DOWNLOADS`. It writes
`data/elections/ge2015.csv`, `ge2017.csv` and `ELECTIONS.md`, which are committed.

What differs from 2024 is held in `tools/uk/years/2017.toml`: a few assumptions, and edits to
the written files (each old text must occur once). Do not edit the files here by hand.

The first month is one twelfth of 2017's national accounts and public finances. The run starts in
May 2017 (`start_month` is 4). Exit day is March 2019 (below).

## The 2017 Parliament

The run opens in the 2015 Parliament: 232 Labour, 330 Conservative and the rest, with Sinn
Féin's four seats left out. The second month is the general election of June 2017. The polls it
counts are the base month's, which reproduce the 2017 result. Sinn Féin does not take its seats,
so 643 seats sit and 322 is a working majority.

Two scenarios play it:

- `scenarios/2017_conservative.toml`: the result as it was, 317 Conservative seats. The
  Conservatives govern with the DUP (327).
- `scenarios/2017_labour.toml`: `side_swing` 0.05 moves every voter from the Conservatives to
  Labour. Labour wins 300 seats to 284 and governs with the Liberal Democrats and the SNP (343).

Stage S43.5: each side has three more files, one a wing: `2017_conservative.toml` is the
Mainstream, `2017_conservative_one_nation.toml` and `2017_conservative_brexiteers.toml` the other
two; `2017_labour.toml` is the Moderates, `2017_labour_left.toml` and `2017_labour_heartland.toml`
the others. Each sets `player_wing` (0 to 2, the parameter `brexit.LINE` adds to `policies.toml`)
and its Brexit aim, and `[play.wing]` gives the start screen its figures. The wing's figures are
`tools/uk/brexit.py` `WINGS`: its start aim, the group it adds to the party's core constituency
(`party_base`), the odds of a second referendum it calls, and each wing's trust (the party's
standing ±15, `events_whip_standing`, which goes into the wing's room in the whips' count). The
turning answers' party standing goes by wing. Each side has its own cast, `cabinet_conservative/`
and `cabinet_labour/` (15 invented ministers, five a wing, eight posts with a Brexit Secretary):
the player's wing holds four posts at the start; a minister of another wing starts 15 lower in
loyalty and loses 8 for each step the aim sits beyond one from their wing's place.
`party_spread` is 0 in 2017, so standing starts at 70 and the trust shown is exact.

`player_bloc` names the player's party (0 Labour, 1 Conservative). `partner_first` and
`partner_second` name the parties that support it. It governs when its seats and theirs reach
322 (`player_side_seats`); in June 2017 it is enough to be the largest party. The cabinet and the
party's base work for either side. The deck of extra questions of 2025 is not in the 2017 game.

## Brexit

`brexit/` is a mod written by `tools/uk/brexit.py` (stages S43.3 and S43.4); the 2017 scenarios add it as
their deck (`[play.events]`), after the cabinet and the party. Its id is `events`, so its
elements are `events_...` and the client states their figures as it does the 2025 deck's.

- The deal has four parts, each a place from 0 (close to the EU) to 4 (apart): trade (`events_deal_place`, 2 at the
  start), money, borders and laws (`PARTS`; `docs/S51-PLAN.md`). The EU signs at 50 of 100 of its acceptance.
- State: `events_talks_stage` (rounds done, 6 a deal ratified), `events_exit_month` (22, March 2019), `events_brexit_stage`
  (0 a member, 1 left with a deal, 2 left with no deal, 4 stayed), the timetable of votes,
  elections and a referendum.
- Stage S43.4: the Brexit aim, `brexit_line` (policies.toml, from `brexit.LINE`: 0 single market
  and customs union to 4 no deal; by wing: 2 One Nation, 3 Mainstream, 4 Brexiteers; 1 Socialist left, 0 Moderates, 2 Heartland). Changing it is a
  bill. The text moves toward it 0.05 a month while the talks run. Each step toward no deal adds
  0.1 to Leave voters' standing of the government and takes 0.1 from Remain voters'.
- The deal vote is the whips' count over the dimension `events_whip` (stage S43.4): the
  Conservatives and Labour in three wings each (One Nation 25% at 1.5, Mainstream 50% at 2.5,
  Brexiteers 25% at 3.5; Socialist left 15% at 1.5, Moderates 70% at 0.5, Heartland 15% at
  2.5) and each other party at its place. Each judges the four parts by its own lines (`LINES`), and the distance is
  their weighted sum. A wing or party backs the deal in full while the text is well within its room. Your own
  wings' room is 1.5, plus 0.05 a point of party standing over 60, less 0.2 a step your aim
  sits from them, plus 0.75 for the largest wing and 0.6 after a promised say; partners 1.0
  (the DUP none with the Irish guarantee unless paid), the main opposition 0.5 at most a tenth,
  the others 0.25. The vote's majority is twice the ayes less the seats.
- Leave and Remain voters (the groups `leave` and `remain`, `politics/estimated_groups.csv`,
  written by `tools/uk/voters.py`): the share of each voter type's adults who voted each way in
  2016. Each region's Leave share is the Electoral Commission's; turnout by age follows Ipsos
  MORI's estimate scaled to each region's turnout; the Leave share by age and income follows
  published polls. The country: Leave 51.7% of votes (51.9% in fact), turnout 72.2%.
- Dated questions, each with its stated figures: four rounds of talks (stage S43.4: the plan for the future is the aim), the vote, two turning
  points (after a lost vote; with exit day close and no vote held), the talks after exit, the end
  of the transition, and the questions of the years. Stage S43.8: the nerve agent attack and the
  third runway are gone, for pace.
- Stage S43.8: the terms of supply in July 2017, one question for each side (`side`): with the
  DUP (£1bn over two years, £0.5bn and a review, or vote by vote) or with the Liberal Democrats
  and the SNP (£1bn for Scotland, a public vote on the final deal, or vote by vote). The building
  safety review in June 2018 (`requires`: after the cladding question). Questions that come from
  the state (`state`): an NHS winter crisis (December to February, while the waiting list is over
  4.1 million, until early 2021, at most every two years), rail strikes (strike days just above
  2017's 276,000 a year, with private railways and no limits on strikes, once) and the party
  conference each September.
- Stage S43.8: the partners' support, `events_partner_trust` (0 to 100, 60 at the start). Each
  answer states how far it moves it (`<q>_partner_<k>`). The partners' room on the deal is 1.0
  at 60 and moves 0.02 a point. Below 35 the situation `events_partner_strain` is on.
- Stage S43.8: of the model's own questions the 2017 game keeps the bank rescue, the floods and the
  gilt crisis. A scandal that strikes a partner puts no question in 2017, and scandals come half
  as often (0.25% a party a year).
- Leaving (stage S43.6): barriers to trade with the EU (`events_barrier`) rise with the deal's
  place, from 2.5% at the single market and customs union to 10% with no deal. They phase in
  over three years after the transition, or one year after no deal. They cut exports to the EU
  by 2.5 times the barrier and imports from it by 1.2 times, so both fall by about as much. Firms at home
  take workers to make what the barriers keep out. The barriers raise import prices, and they lower output
  per job by up to 5.2% at the far end. No deal takes 1.64 times as much, building up over ten years. With a
  deal they raise no revenue.
- Tariffs after no deal (stage S96): `events_tariffs`, the line "Tariffs on imports" in the Budget. They follow the
  OBR's box 10.1: the government's list of March 2019 for a year (£3.8bn a year), then the rates the EU charges others
  (£6.3bn a year on goods from the EU, and £3.3bn on the rest). Each is a share of imports, so it moves with trade: £5.8bn,
  £10.1bn, £10.4bn and £10.7bn in the OBR's four years (OBR: £6.3bn, £9.8bn, £9.9bn and £9.9bn). They are nil before exit and
  with a deal. A basic deal in the talks after exit ends those on goods from the EU. The barriers have raised prices by the
  tariffs already, so prices do not rise again. Tariffs on goods from the EU lower firms' profits and corporation tax.
- Uncertainty over Brexit (`events_uncertainty`, 0 to 1) rises as exit day nears without a
  ratified deal, and with a harder aim and lost votes. It lowers business investment by up to
  15%. A deal settles most of it; no deal keeps it high for years.
- The pound (`sterling`, 1 in July 2017) falls with uncertainty, with a harder deal, and by a
  further 6% with no deal. A quarter of its fall reaches consumer prices over about a year; it
  also lifts exports. The pound moves prices and exports only: there is no exchange rate in the
  trade block.
- After no deal households do not draw on savings to pay for the pound's further fall, as they did
  after 2016 (`events_spending_kept`), and stamp duty, capital gains tax and inheritance tax fall
  with house prices and sales (`events_house_fall`, `events_homes_sold`). Business investment and
  household spending fall further for some years (`events_investment_kept`, `events_spending_kept`),
  near the OBR's stress test.
- What no deal does to jobs, pay and prices (stage S97), after the OBR's stress test (Fiscal risks report, July 2019,
  chapter 10). Firms keep workers they have less work for (`events_hours_lost`), so output per hour and pay fall early and
  fewer jobs go. House prices turn at exit, by the barriers to come. The Bank looks through what the barriers add to prices, as it
  does the pound, and cuts Bank Rate to 0.25%. The Bank of England's own scenarios of November 2018 are worst cases, not forecasts:
  unemployment of 5.75% to 7.5%, house prices 14% to 30% down and Bank Rate up, to 1.8% or 5.5%. The OBR and the IMF have a smaller
  slump and Bank Rate cut. The game follows the OBR.
- Taxes after no deal (stage S97). VAT falls by more than spending (`events_vat_lost`). What firms hold back from owners is still
  profit, and taxed (`events_payout_held`). Business rates follow buildings and not sales. The interest the government is paid
  follows Bank Rate. Each works after no deal only, so a game with a deal is as it was.
- The payments to the EU after no deal (stage S97): `events_promises`, the line "Farms, science and regions after no deal" in the
  Budget. To the end of 2020 all that is saved is spent there. The government had said so (OBR, paragraph 10.22 and table
  10.9), and had promised to pay for UK projects itself. From 2021 what those projects had still to get is paid: £3.5bn, £2.8bn,
  £2.1bn, £0.9bn, £0.6bn and £0.2bn a year (National Audit Office, April 2018, figure 10). The rest is saved, about as much as
  with a deal. No settlement is paid: no published figure says what would be owed with no deal.
- Borrowing after no deal, against a deal in the middle of the line, in the four years that start five months after exit, in £bn
  (three games a side; Conservative / Labour):

  | | Year 1 | Year 2 | Year 3 | Year 4 |
  |---|---|---|---|---|
  | Stage S96 | 10 / 10 | 18 / 20 | 19 / 22 | 16 / 19 |
  | Stage S97 | 26 / 26 | 32 / 34 | 28 / 31 | 18 / 22 |
  | Stage S100 | 27 / 27 | 38 / 39 | 34 / 37 | 24 / 27 |
  | Stage S101 | 27 / 27 | 38 / 40 | 35 / 38 | 24 / 28 |
  | Stage S102 | 27 / 27 | 38 / 40 | 35 / 38 | 24 / 27 |
  | OBR's stress test, July 2019 | 30 | 34 | 32 | 24 |

  By line, the Conservative game of stage S97 against the OBR (taxes on pay as of stage S101), in £bn (a fall in a receipt is below nought):

  | | Game | OBR |
  |---|---|---|
  | Income tax and National Insurance | −13, −22, −22, −18 | −14, −18, −18, −17 |
  | VAT | −7, −8, −7, −4 | −6, −7, −6, −4 |
  | Corporation tax | −2, −1, −2, −2 | −4, −4, −3, −2 |
  | Taxes on property sales, capital gains and estates | −7, −9, −9, −9 | −9, −11, −10, −9 |
  | Duties, business rates and other taxes on firms | −2, −3, −2, −1 | −1, −2, −2, −1 |
  | Tariffs | +6, +10, +10, +11 | +6, +10, +10, +10 |
  | Interest and other receipts | −1, −2, −3, −1 | −3, −3, −2, 0 |
  | Benefits | +4, +8, +6, +3 | +2, +3, +3, +1 |
  | Payments to the EU and spending in their place | 0, +1, 0, −1 | +1, +1, +1, +1 |
  | Debt interest | 0, −4, −3, +1 | −5, −6, −4, −2 |

  What is left: taxes on profits fall by less than the OBR's, and benefits and debt interest cost more. Taxes on pay fell by £10bn to
  £14bn a year while tax thresholds followed the prices of what the country makes, which fall after no deal. Since stage S100
  they follow consumer prices, which rise, and they now fall by up to £4bn more than the OBR's.
- Net payments of £750m a month stop at exit, half of them kept at the close end of the line.
  A deal pays the settlement by its money part: at £35bn, £200m a month for eight years after the transition (about
  £19bn). Free movement ends by the borders part, wholly from 3 on and with no deal; EU net migration then falls by up
  to 80,000 a year, and the labour force with it.
- What each ending does, fifteen years on, against staying in (`tests/test_brexit_economy.py`):

  | Ending | GDP | Consumer prices | Business investment | Exports |
  |---|---|---|---|---|
  | Deal at 0 (single market and customs union) | −1.0% | +0.8% | −1.5% | −3.4% |
  | Deal at 2 (a close partnership) | −3.9% | +2.5% | −5.9% | −8.3% |
  | Deal at 3 (a free trade deal) | −4.8% | +2.9% | −7.4% | −10.7% |
  | Deal at 4 | −5.6% | +3.7% | −9.4% | −13.1% |
  | No deal | −8.4% | +6.8% | −15.8% | −13.1% |

  These are of one game each, measured in stage S103 (the deal at 3 in stage S83). No deal costs 1.7% to 3.0% of GDP in each of its first four
  years. A deal costs little in its first years: the weaker pound lifts exports until the barriers come.
  A Brexit question's sheet states each answer's "GDP in the end" and "Prices in the end" from
  `brexit.ECONOMY`. A test holds its figures within half a point of the model's.
- The model's own questions wait while the talks are under way. The fuel protest and the energy
  price shock of the model are off.
- Stage S82: the Brexit Secretary's post closes when the country has left or stays.

## A second term (stages S81 and S82)

`tools/uk/later.py` writes nine questions that come from July 2022: the public pay claim, the NHS winter, a
steelworks, a water company, defence spending, full prisons, universities, small boats (with an answer of its own for each party) and, once fuel duty is
raised, a fuel protest. Each has costs from a source, as a share of a budget line, so they grow with it; letting tuition
fees rise moves the Tuition fee cap itself. Each is
drawn by chance, and comes sooner after quiet months. The party conference puts its question every second year from
then. A second term asks 14 to 19 questions that are not on Brexit, about as many as a first.
`tests/test_uk2017_later.py` holds the number (11 to 22) and the costs. The chip maker, net zero and energy price questions
stay off.

The deck's limit of 26 questions counts over five years, not over the whole game.

## The world after 2019 (stage S43.9)

The shocks below are built as a skeleton. They are switched off in every 2017 scenario and are not
yet polished. To switch them on, put `world_events = 1` in a scenario file's `[params]`.

`tools/uk/world.py` holds the figures; `tools/uk/brexit.py` (`shocks()`) writes them into the
Brexit mod. Three shocks come from outside: the pandemic (March 2020), the gas price jump
(September 2021) and Russia's invasion of Ukraine (February 2022). Each has a warning, a
situation on for the three months before it with the month expected on its card.

- With them on, the start screen has a tick, "Shift the dates of world events" (`[play.shift]`, the
  param `world_shift`), off by default. Ticked, a draw in the game's first month moves each shock by up
  to nine months either way. The gas jump stays at least a year after the pandemic and the
  invasion at least three months after the gas jump. The save keeps the param.
- The pandemic: limits on daily life (`events_limits`, 1 is the spring of 2020) cut household
  spending, investment, house building, exports and public services, and the NHS's planned
  treatment. The questions: a lockdown (at once, two weeks later, or advice only), job support
  (the full scheme, six months, or none) the month after, and the way out of lockdown eleven
  months on (April, in steps by June, or the autumn). The winter of 2020-21 is as it came. Deaths
  above the usual follow the answers.
- With the job scheme up to a third of private jobs are on it while limits last, the state paying
  on average 40% of their pay; unemployment stays near 5%. Without it unemployment passes 9%.
- Gas and war raise energy bills by paths in `world.py`; the energy bills question (five months
  after the invasion) caps bills at about twice their old level with the state paying the rest,
  pays £400 to every household, or lets them rise. Energy prices reach consumer prices directly
  and through firms' costs; Bank Rate looks through most of it.
- The Ukraine question: arms and sanctions, sanctions only, or defence at 2.5% of GDP.
- Voters and lenders look through the emergency's borrowing (`events_excused`): the virus's and
  the energy bills' costs, and for 30 months the taxes the slump loses.
- While the pandemic's support lasts (two months before it to 30 months after) the gilt crisis,
  the bank rescue, the party conference and the leadership challenge wait. From the virus's
  warning through its first year the NHS winter crisis and the rail strikes wait.

## Pledges

Stage S43.8: `pledges.toml` (written by `tools/uk/pledges.py`, `PLEDGES_2017`) holds eight pledges
from the first month's figures. Each 2017 scenario offers six or five of them (`[play.pledges]`):
the Conservatives' migration, deficit, homes, NHS, crime and emissions; Labour's NHS, child
poverty, poverty, homes, crime and emissions; each wing shades the list. They are made in May
2017. `pledge_opening` is true until the June 2017 election; then they count over the next
Parliament (`pledge_months_ahead`: 60 in May 2017), and the June 2017 election neither judges
them nor asks for new ones. An election called early judges them in full (`brexit.toml` patches
`pledge_weight`).

A pledge renewed for a later term is set from the statistic as it stands then. Net migration asks for a fifth less,
emissions for 24% less, and the waiting list for 600,000 more at most, not the first term's change. Homes ask for no more
than 300,000 a year and the deficit for no less than 1.1% of GDP. Homes, the deficit and emissions are not offered near
those goals (emissions': 68% below 1990). `tests/test_uk2017_renewed.py` holds this. Net migration is not offered at an
election held before the way out of the EU is settled, as the way out decides where it goes (stage S103).

After no deal the deficit has a goal of its own (stage S102, `tools/uk/brexit.py`): 2.1% of GDP, about £51bn a year. It is the 1.1%
above and the 1.0% of GDP the OBR's stress test has no deal add in its last year, 2023-24. It is offered to March 2024,
where that test ends. Later no published path says what a country that left with no deal could reach, so the pledge is not offered.
The deficit in £bn a year at the end of the term, after no deal (seeds 1 to 4). The hard plan has income tax at 25p, the higher rate at
45p and VAT at 25%:

| Side and term | Goal | Nothing done | With care | Hard plan |
|---|---|---|---|---|
| Conservatives, 2027, five idle years before | 51 | 78 to 86 | 27 to 30 | a surplus of 2 to 3 |
| Labour, 2027, the same | 51 | 78 to 90 | 29 to 34 | about 0 |
| Conservatives, 2027, a careful term before | not offered | 43 to 61 | 17 to 24 | a surplus of 15 to 21 |
| Labour, 2027, the same | 51 in one game of four, else not offered | 54 to 64 | 19 to 26 | a surplus of 12 to 17 |
| Conservatives, 2032, ten idle years before | not offered | 124 to 135 | 75 to 83 | 51 to 66 |
| Labour, 2032, the same | not offered | 128 to 138 | 73 to 105 | 50 to 68 |
| Conservatives, 2032, careful terms before | not offered | 52 to 72 | 38 to 41 | 7 to 10 |
| Labour, 2032, the same | not offered | 65 to 76 | 41 to 44 | 11 to 13 |

The first term's pledge on emissions asks for 468 million tonnes, 17% down in five years (474 million until stage S103). The government's own
projections had 10% to 12% (edition of 2017), 15% (2018) and 16% (2019). Net zero put into law begins to count after 29 months, with the Net Zero
Strategy of October 2021 (stage S102), and with nothing done emissions end at 489 to 494 million with a deal (13% down).

After no deal the goal is the same. A carbon budget is a fixed total in law, so a recession does make it easier: a government that leaves with no
deal and still holds office in May 2022 ends at 470 to 473 million with nothing done. That kept a goal of 474 million, so the goal is now set under
it. A game left to itself has an early election about two years in when the talks fail, long before any goal is near.
`tests/test_uk2017_renewed.py` and `tests/test_uk2017_terms.py` hold that doing nothing misses the pledge in each case. The next term's goal is 24%
under where emissions then stand, so what the recession saved is not carried forward, as the Climate Change Committee advised in 2019 (seen in a
search result).

| Pledge | May 2017 | Target by May 2022 |
|---|---|---|
| NHS waiting list, held below | 4.0 million | 4.9 million |
| Poverty | 15.1% | 14.9% |
| Child poverty | 18.7% | 18.5% |
| Homes built a year | 217,350 | 250,000 |
| Crime a year | 11.0 million | 10.9 million |
| Emissions a year | 566 Mt | 468 Mt |
| Net migration a year | 202,000 | 125,000 |
| Budget deficit a year | £56bn | £32bn |

## Words

Stage S43.8: `tools/uk/years/2017.toml` `[[reword]]` puts the words that named 2024 or 2025 in
2017's terms: facts (crime, alcohol deaths, healthy life, homes, migration, the tax burden, the
trade balance, inequality, debt), the money on the model's own questions, and "2024" where it
means the first month. Only docs, labels and texts change, never expressions.
`tests/test_uk2017_terms.py` holds that no word a player reads names 2024 or 2025.

## Real 2017 data

- National accounts and public finances for 2017 (`models/uk/data/annual.csv`, ONS).
- The population at mid-2017 by region, sex and age, with that year's births, deaths and
  migration (ONS's revised series from 2011, published in 2025).
- Life tables for 2015 to 2017 (ONS).
- Households by type, 2017 (ONS families and households).
- People in work by region, 2017 (Annual Population Survey).
- NHS waiting times up to 2017 (NHS England).
- Tax and benefit rules for 2017-18: the personal allowance, bands, Scottish rates, National
  Insurance, Universal Credit amounts and the State Pension were checked on GOV.UK.
- Bank Rate 0.25%, and the gilt yield of 2017.
- Stage S43.7:
  - Household records built from 2017's own pay: ASHE 2017 (revised), pay by region and by age.
    The households are raked to 2017's targets as before. State Pension age 65, the full new
    State Pension £159.55 a week.
  - Input-output tables for 2017 (ONS, product by product).
  - Trade by partner, 2017 (ONS, the same file as 2024's): exports to the EU £287bn.
  - Spending by function and pay, 2017-18 (HM Treasury, PESA 2019).
  - Greenhouse gas emissions by industry, 2017 (ONS): 566 Mt.
  - Jobs by industry, 2017 (ONS workforce jobs).
  - Duty receipts for 2017-18 (HMRC): alcohol £11.4bn, tobacco £8.8bn, fuel £27.9bn; the soft
    drinks levy £240m in 2018-19, its first year.
  - Corporation tax 19%, in force from April 2017.
  - Winter Fuel Payment universal, as in 2017. The electric car grant is extra on top of 2017's
    £4,500 plug-in car grant.
  - The voters' group sizes for smokers (15.1%), public sector workers (5.44 million) and trade
    union members (6.2 million) are 2017's. These are remembered, not opened.

## Carried back from 2024

- The spread of private pensions is 2024's shape, with the median moved back by average
  weekly earnings to £4,400 a year. The records hold no wealth.
- The segments (More in Common's "Britain's Choice"): not an official source, and there is no
  2017 edition. The shapes of the hand-set groups by age, income and region, and the totals of
  motorists, home owners, drinkers and farmers, are 2024's.
- The voters' model: its groups, issues and weights are 2024's, refitted on the 2017 households
  to the 2017 result by region.
- Dilemmas, beliefs and group laws, as written for 2025.
- Some policy settings stay at their 2024 values: childcare, strike law, trade union law and
  onshore wind.

Many starting values of statistics and policies (prisoners, crime, smoking, rents, house prices,
energy bills and others) are marked "remembered" in `tools/uk/years/2017.toml`. They have not
yet been checked against the publisher.

## Sources of the fifth batch of policies (stage S53)

Read:

- HM Treasury: Summer Budget 2015, Budget 2015 and Autumn Budget 2021 policy costings.
- DWP: the two-child limit's effect on poverty (November 2025); benefit cap statistics to May 2017;
  the benefit cap's impact assessment (August 2016).
- Alma Economics for Crisis: Local Housing Allowance, options for reform (2019).
- HMRC: tax receipts from the banking sector (2019).
- IFS: briefing notes BN174 (2015) and BN211 (2017) on student finance.
- DfT: rail factsheet 2018; rail fares freeze estimate (2025); rail demand study (2016); economic
  analysis of the road investment strategy (2015).
- ORR: rail fares index, January 2018; passenger rail usage, 2018-19.
- National Audit Office: Progress with the Road Investment Strategy (2017).

Search results only:

- IFS on ending the two-child limit (2024).
- YouGov on the two-child limit (July 2024).
- The net cost of the 2026 rail fares freeze (a written answer, December 2025).

## Disability benefits and homes built (stage S54)

The records gave a third of disability benefits to people in work, half to homes with children, and 48% of
the adults in homes with them were in the top two fifths of incomes. They now follow published shares by work, age, family and income
(`tools/uk/households.py`, `working_age_benefits`). Each fifth of incomes, from the poorest, has this
share of the working-age adults in homes with these benefits:

| | 1 | 2 | 3 | 4 | 5 | In poverty |
|---|---|---|---|---|---|---|
| DWP, 2016/17 | 20% | 32% | 27% | 14% | 7% | 16% |
| The records before | 7% | 20% | 25% | 24% | 24% | 5% |
| The records now | 17% | 31% | 29% | 15% | 8% | 13% |

Read:

- DWP: Households Below Average Income 2016/17, working-age tables 5.3db and 5.9db; Spring Statement 2025
  health and disability benefit reforms, impacts, tables A2 and B2; Disability Living Allowance claimants in
  hospital (2015), table 1.
- IFS: Living standards of working-age disability benefits recipients in the UK (WP22/24, 2022), table 1.
- Mind: Response to PIP mobility statistics (2020), which prints table 8 of DWP's equality analysis of 2017.
- MHCLG: Housing supply, net additional dwellings, England 2018-19.

Search results only:

- MHCLG: net additional dwellings, 2019-20 (about 243,000).

## Sources of the sixth batch of policies (stage S57)

Read:

- HM Treasury: Budget 2018 and Autumn Budget 2017 policy costings. OBR: Economic and fiscal outlook,
  October 2018.
- MHCLG: Social housing sales, England 2016-17; Right to Buy sales, 2016-17 Q4.
- Department of Health: public health grants to local authorities, 2017 to 2018. Martin, Lomas and
  Claxton, "Is an ounce of prevention worth a pound of cure?" (BMJ Open, 2020).
- Health Foundation and King's Fund: Social care funding options (2018).
- House of Commons Library: CBP 7436 and CBP 8655, on student nurses.
- YMCA: Out of service (2021). Villa: The effects of youth clubs on education and crime (2024).
- DCMS: gaming machines and social responsibility measures, final impact assessment (2018).
- Home Office: immigration statistics to June 2017; impact assessment of the health surcharge (2018).
- National Audit Office: the Syrian resettlement programme (2016); local bus services in England outside
  London (2020, its summary).
- DfT: Annual bus statistics, England 2017/18; Dargay and Hanly, "The demand for local bus services in
  England" (2002).
- HMRC: evaluation of the research and development expenditure credit (2020).

Search results only:

- Councils' spending on youth services in 2017/18 in that year's prices, £416m.

Judgements, marked in the model: how fast each effect comes, the change from years of life in full
health to healthy life expectancy, the duty lost with a £30 stake, and what each group thinks.

## Sources of the seventh batch of policies (stage S60)

Read:

- Ministry of Housing: Rough Sleeping Initiative 2018, impact evaluation (2019); rough sleeping statistics,
  autumn 2017. HMRC: quarterly stamp duty land tax statistics, third quarter of 2018.
- HM Treasury: Summer Budget 2015 and Budget 2018 policy costings; Autumn Statement 2022; Autumn Budget 2024.
  OBR: Economic and fiscal outlook, July 2015.
- IFS: Tax, private school fees and state school spending (2023). IFS and the Education Endowment Foundation:
  Magic Breakfast, evaluation report (2016). FFT Education Datalab: the cost of school breakfasts (2017).
  DfE: pupil absence in schools in England, 2016 to 2017.
- Home Office: evaluation of violence reduction units to March 2023; impact assessment of the family
  migration rules (2012). PA: hospital stays after assaults, 2019-20, from NHS figures.
- National Audit Office: Improving the prison estate (2020). Ministry of Justice: 10,000 extra prison places
  (August 2019). National Offender Management Service: annual digest 2016/17.
- Defra: technical report on roadside nitrogen dioxide (July 2017); impact assessment on the carrier bag
  charge (2021). HMRC: impact note on the plastic packaging tax.
- Frontier Economics for the BBC: Review of over-75s funding (2018). DWP: estimates of benefit take-up, 2017
  to 2018. Independent Age: The cost of pensioner poverty and non-take-up of Pension Credit (2020).
- Migration Observatory: the family migration rules of 2012. Migration Advisory Committee: Family visa
  financial requirements review (2025).
- A newspaper's report of a DWP memo of May 2015 on the benefit cap and child poverty.

Search results only:

- Second homes and homes to let bought in 2017-18, 252,000 (HMRC).

Judgements, marked in the model: how fast each effect comes; each £30m for rough sleepers leaving the same
share on the streets; the yield of the second-home surcharge away from 3% and 5%; one prisoner out of crowding
for each new place; clean air zones in 21 of the 43 reporting zones; the plastic tax's effects in proportion to
its rate; three quarters of those who do not claim Pension Credit reached by automatic payment; the investment
allowance's share of the OBR's effect on investment, and its cost in proportion between the published figures; the curve of the family visa income; and what each
group thinks.

## Sources of the eighth batch of policies (stage S70)

Read:

- HM Treasury policy costings: Summer Budget 2015 (Employment Allowance, sickness benefit, social rents), Autumn
  Statement 2016 (insurance premium tax), Budget 2018 (digital services tax, Employment Allowance), Budget 2020
  (entrepreneurs' relief, Employment Allowance). HMRC: non-structural tax relief statistics. OBR: Economic and
  fiscal outlook, July 2015.
- IFS: Higher education finance (BN217, 2017); working paper 25/06 on Education Maintenance Allowance.
- DfE: evaluation of the 16 to 19 bursary fund (RR346); participation in education, 2016 (SFR29/2017); pupil
  premium allocations 2017 to 2018; conditions of grant for infant free school meals. ISER, University of Essex: the
  take-up of infant meals.
- DWP: statistical summary, November 2017; proposed benefit rates 2018 to 2019; evaluation of the spare room
  subsidy's removal (2015).
- Ministry of Justice: review of Part 1 of LASPO (2019). Legal Aid Practitioners Group: summary of the legal aid
  statistics of December 2018.
- Home Office: impact assessment of the Graduate Route (2021). DfT: core expenditure tables, 2018-19.

- DfE: universal infant free school meals, allocations by school for 2017 to 2018 (£649.0m in all).
- DWP: written answers 109181 of October 2017 (414,000 homes with the cut for a spare room in May 2017) and 245853
  of April 2019 (£335m in 2016/17, £320m in 2017/18); benefit expenditure and caseload tables, Spring Statement
  2019 (826,000 people paid Carer's Allowance in 2017/18, of 1.245 million entitled).

Judgements, marked in the model: how fast each effect comes; costs in proportion away from the published setting; the
yield of an entrepreneurs' relief limit between £1m and £10m; what £1,000 more on the Employment Allowance costs, from
three costings; the pupil premium's money counting as other school money; High Speed 2's cost level after 2018-19;
and what each group thinks.

## What a bill costs, and paths with nothing changed (stage S62)

A bill costs 3 points of political capital, plus 2 for each £1bn a year it moves, plus 1.5 for each point
it moves the groups' approval (up or down, weighted by size), and never more than 90. The minister's skill and a
National Taboo then change the price as before, and 90 still holds. `python3 tools/uk/weights.py` reads both
figures from the model and writes `data/policy_weights.csv`; `calibrate.py` puts them in the policies. Run it
again, and then `calibrate.py`, after a change to a policy's money or to what the groups think of it. The three
rates, the floor and the ceiling are judgements, set so that a term pays for about a dozen mixed changes. Two weights
are set by hand: the Brexit aim, which moves no money itself, and the State Pension's yearly rise, whose cost comes
after the three years measured.

Read:

- ONS: Adult smoking habits in the UK, 2017 and 2019 (15.1%, 14.7% in 2018, 14.1%). Alcohol-specific deaths in the UK,
  registered in 2019 (7,697, 7,551 and 7,565).
- ORR: rail statistics compendium 2019-20 (1.745bn journeys, 0.8% down on the year with March 2020 in it).
- Ministry of Justice: Offender management statistics, 30 September 2018 (83,005 prisoners).
- DWP: benefit cap statistics to February 2019 (66,000 families), May 2019 (75,000) and February 2020 (79,000).
- HM Land Registry: UK House Price Index, May 2022 file (£219,954 in May 2017, £231,792 in December 2019, £283,496 in
  May 2022).
- HM Revenue and Customs: tax and NIC receipts, annual table (fuel, tobacco and alcohol duty, 2017-18 to 2019-20).
- Brindley, Lomas and Siciliani, "The effect of hospital spending on waiting times", Health Economics, 2023: in England
  from 2014 to 2019, 1% more spending cuts the median wait by 0.87%; referrals answer the wait (read).
- King's Fund and Nuffield Trust, "Public satisfaction with the NHS and social care in 2019", from British Social
  Attitudes: 42% satisfied in 2000, 70% in 2010, 58% in 2011, 53% in 2018 and 60% in 2019 (read).
- IFS, "UK health spending", report R165, 2019: real growth of 6.0% a year under Labour and 1.0% under the coalition (read).
- Ministry of Housing: Analysis of the determinants of house price changes, April 2018 (1% more real income, prices
  2% higher).
- HM Land Registry: UK House Price Index summary, December 2019 (2.2% in the year).
- HM Treasury: the effect of fiscal loosening on Bank Rate (December 2023): 0.5 to 1.25 points for 1% of GDP.

Search results only:

- Bank of England: Monetary Policy Committee dates for 2017 (eight meetings; none in January, April, July and October).
- SMMT: battery-electric cars, 0.7% of new cars in 2018, 1.6% in 2019, 11.6% in 2021, 16.6% in 2022. The 6.6% of 2020
  is from memory.
- Ministry of Justice: 85,863 prisoners on 30 June 2017 and 82,710 on 30 June 2019.
- OBR, November 2017: house prices up about 15% from the second quarter of 2017 to the first of 2022.

Judgements: each path after 2019 (smoking goes on falling by half a point a year, rail journeys grow 2% a year,
the others stay level), and the electric share between 2022 and the year of the ban. The electric path keeps the
published shares of 2020 to 2022, taken as a trend and not as an effect of the pandemic.

Voters judge poverty by the first month's poverty line, raised only with prices. The figure on the board is the
official one, 60% of the middle income of the day. A tax cut for most earners raises that line, so the official rate
rises though nobody is poorer.

## Three things a long game had left out (stage S95)

- Home loans reach households as money. New loans less those paid back are 3.4% a year of the £1.36 trillion owed, grown
  at the economy's trend: about £46bn a year at the start. After no deal they fall with the homes sold. Without them what households hold in the bank fell by three
  tenths against the economy in ten years, and their spending with it.
- The State Pension's bill follows the number of pensioners: the people of 65 and over in the population, less the women
  whose State Pension age was still rising to 65 until November 2018. Stage S98 took off those the later rises leave
  without one. The added pensioners pay 12p of income tax on each £1 of State Pension.
- The Bank's neutral rate rises: 0.5% in 2017, 0.75% by August 2018 and 1.16% by early 2024. A rise in Bank Rate that only
  keeps up with it does not hold back investment.

The Bank's answer to prices and jobs now takes ten months (nine and a half until stage S101), not two and a half, so £6bn a year for the NHS moves the rate
it wants by about 0.2 points. It moves a quarter point at a time unless it is three steps behind. Firms, home lenders and the
lenders to the government look at the rate the Bank wants, not at the quarter point it stands on. Before that, one step sooner or
later made £1 for schools add 40p to output in its sixth year, and the OBR has nothing left after five.

Government bond yields leave out the slow rise in the neutral rate, as lenders already counted on it. The debt that costs Bank
Rate stops at the £435bn of bonds the Bank held from 2017 to March 2020.

Read:

- Bank of England: net secured lending to individuals and the amount outstanding (LPMVTVJ and LPMVTXK), 2015 to 2020;
  Monetary Policy Report, January 2020.
- DWP: benefit expenditure and caseload tables, Spring Statement 2019. Pensions Act 2011, section 1.
- OBR: Economic and fiscal outlook, March 2019, paragraphs 3.21 and 3.22. Fiscal sustainability report, July 2018, tables
  3.8 and 3.10: the State Pension age in law is 66 by 2020 and 67 by 2028.

The sizes that are judgements are in "Values fitted or judged", below.

## The State Pension age in law (stage S98)

With nothing done the State Pension age rises as the law of June 2017 had it. From December 2018 to October 2020 it goes from 65 to 66 (Pensions Act
2011, section 1). From April 2026 to March 2028 it goes from 66 to 67 (Pensions Act 2014, section 26). It is a real number and
moves each month, by a table of the model (`state_pension_age_timetable`). The policy `follows` a state (docs/spec/06-model-format-1.md).

- The card gives the age in force, the next age and its month. Its second setting, "Rises already in law", stops the rise. A bill that puts the
  age below the law's stops it too. A bill that puts it higher goes faster, and the law's rises go on from there.
- Someone in a year of age that is partly under the State Pension age draws that part of a pension, pays that part less National Insurance
  relief and gets that part of the benefits for people of working age.
- What it costs is in the table of the next section. The rises took about £2bn, £5bn and £10bn off the deficit of years 3, 5 and 10.
- Voters. A rise by the timetable was settled before the game began. 77% of people aged 54 to 64 expected their pension
  within a year of the age the law gave them (DWP, Research Report 1067, 2018), so 23% of the pension lost by the timetable
  counts against the government (`settled_age_felt`). A rise by a bill of the player's counts in full, as before.
  The poverty it leaves among people of 65 is real, and voters judge it as they do any poverty. In all a rise by law costs
  about 0.3 points of approval at its worst, and the same rise by a bill 0.8.
  Judgement: those who knew hold nothing against it. The campaign over women's pension ages "was never likely to rally a mass movement" (H.
  McCarthy, The Political Quarterly).
- The labour force. 55,000 more people of 65 were in work with the age at 66 (Institute for Fiscal Studies, 2022). The
  growth of the labour force is the forecasters', who had the law in it, so only an age off the law's timetable moves it: 55,000
  for each year of age. That the year to 67 is worth the same is a judgement.
- Household spending. The forecasters had the law in their growth too, so the pensions the timetable saves take nothing off what households
  spend (`pension_saved_by_law`). An age off the timetable does. The lenders knew the law as well, so what it saves earns the government no lower rate (`borrowing_gap`). Both
  are judgements. Without them voters and firms would feel a cut in spending that every forecast of 2017 already held.
- The pledge on the deficit is £32bn, not £35bn. With a deal and nothing done the deficit in May 2022 is £36bn, where it was £41bn (the government's
  own plan of March 2017 was £37bn on this measure). At £35bn the pledge was kept in 16 of 16 games with £5bn more for police and
  a rise in two taxes, where it was kept in 5. At £32bn it is kept in 12.
- Political capital. Stopping the rises costs 15: the floor of 3, and 2 for each £1bn of the £5.9bn a year that the rise to 66 saves.

## Bank Rate, the State Pension's April and tax thresholds (stage S100)

- Bank Rate. Money for the NHS and care in the first year may bring the Bank's second rise forward, from August to February 2018. £14bn a year
  (+8% for the NHS and +5% for care, 0.7% of GDP) moves the rate it wants by about 0.25 points. HM Treasury's rule of thumb gives 0.3 to 0.9.
  August 2018's own rise then does not come on top of it, so Bank Rate stands at 0.75% until 2020. It went to 1.0% before, by a hair:
  £1.7bn a year for care was enough.
- The State Pension stands still in cash for a year and rises each April by the triple lock: the highest of earnings growth in the year to
  July, consumer inflation in September and 2.5%. The rises are 3.1% in 2018 and 2.6% in 2019 (the law's: 3.0% and 2.6%). It grew with the
  economy's trend each month before, and was put right each April, so its bill fell by £0.7bn a year in some Mays. The household records
  hold a year's income, so there each April's rise comes in over twelve months.
- The pension bill with a deal and nothing done, in £bn, by financial year:

  | | 2017/18 | 2018/19 | 2019/20 | 2020/21 | 2021/22 |
  |---|---|---|---|---|---|
  | The game | 93.9 | 96.2 | 97.2 | 98.5 | 102.2 |
  | DWP | 93.8 | 96.8 | 98.9 | 101.6 | 106.4 |

- The thresholds of income tax and National Insurance rise with consumer prices each month, not with the prices of what the country makes. In law
  they rise once a year, by September's consumer inflation. A step would move the budget balance by £4bn to £5bn a year each May, so the monthly
  rise is a judgement. The rise to £12,500 and £50,000 in April 2019 is not in the start: it was decided in the Budget of October 2018, which is a
  question of the game. Income tax with a deal and nothing done is £200.5bn in the second year (it was £202.0bn) and £225.7bn in the fifth (£226.7bn).

Read: DWP, Abstract of statistics 2018 (earnings growth of 2.4% and 2.3% behind the rises of 2017 and 2018). HMRC, Income Tax: Personal Allowance
and basic rate limit from 2019 to 2020.

## Fixed thresholds, disability benefits and council tax (stages S101 and S103)

- Thresholds the law keeps still. The £100,000 at which the personal allowance is withdrawn, the £150,000 of the additional rate and of
  Scotland's top rate, and the £50,000 to £60,000 of the Child Benefit charge stay the same in cash until a law moves them. They rose with
  prices before.
- Disability benefits and Carer's Allowance rise each April by consumer inflation of the September before, as DWP's rates did: 3.1% in 2018 and
  2.5% in 2019 in the game (3.0% and 2.4% in life).
- Council tax rises each April by the published average for Band D in England: 5.1% in 2018 and 4.7% in 2019, then 1.9% a year. The homes that
  pay grow 1.3% a year. In £bn, by financial year, with a deal and nothing done:

  | | 2018/19 | 2019/20 | 2020/21 | 2021/22 | 2022/23 | 2023/24 |
  |---|---|---|---|---|---|---|
  | Stage S100 | 33.2 | 34.3 | 35.4 | 36.5 | 37.6 | 38.7 |
  | Stage S101 | 33.8 | 35.8 | 37.1 | 38.3 | 39.5 | 40.8 |
  | OBR, March 2019 | 34.2 | 36.3 | 37.5 | 38.7 | 39.9 | 41.1 |

  Councils spend what it brings beyond the economy's usual growth, as the OBR has it, so it hardly moves borrowing. What they spend lifts the
  ratings of services (stage S103), by the rule `services()` in `tools/uk/later.py` has for all money that reaches them. Each rise comes in over the
  year, a twelfth a month.
- The dividend allowance is £5,000 in 2017-18 and £2,000 from April 2018, as the law had it, unless a player sets it before (stage S103). It and the
  Employment Allowance (£3,000) stay the same in cash.

Read: MHCLG, Council tax levels set by local authorities in England 2019-20 (table 3). DWP, benefit and pension rates 2018 to 2019 and 2019 to
2020. OBR, Economic and fiscal outlook, March 2019 (table 4.3, paragraph 4.94). IFS, Reforms, roll-outs and freezes in the tax and benefit
system (2022).

## Values fitted or judged (stages S95 to S103)

Each value below was set so that the game comes near a published figure, or so that a test holds, or by judgement. Those with
a plain source are not here. The names are those of the model or of `tools/uk/brexit.py`.

After no deal:

| Value | Set to | What it was fitted to |
|---|---|---|
| `NO_DEAL_SALES`, homes sold | 10% to 25% fewer, by month | The OBR's homes sold (table 10.4). The first months are drawn by hand to give its 82,000 |
| `NO_DEAL_INVESTMENT`, business investment | 1% to 5% less, for six years | The OBR's fall in investment, less what the game had already (table 10.2) |
| `NO_DEAL_SPENDING`, household spending | 2% to 3.4% less, for seven years | The OBR's fall in spending in cash, less what the game had already (table 10.4). Its end, from the fifth year, is a judgement |
| `NO_DEAL_HOARDING`, work done in each hour | 1.6% less, gone in under four years | The OBR's output per hour, less the slow loss (table 10.2). From the 32nd month it is up to 0.2 points less than that, so that no deal still costs jobs in the sixth year (OBR 0.3 points of unemployment; the game 0.1 to 0.3). Until stage S102 it was up to 0.5 points less |
| `no_deal_deficit`, `no_deal_deficit_to` | 1.0% of GDP, to March 2024 | The OBR's no deal in its last year (table 10.15). That it is added to the plan of March 2022 is a judgement |
| `NO_DEAL_VAT`, VAT not paid | 0.4% to 1.9% less, for under five years | The OBR's fall in VAT, less what lower spending takes (table 10.7) |
| `no_deal_house_prices` | 10.5% lower | The OBR's fall of 13% to 14%, less what lower incomes do |
| `no_deal_stamp_response`, `no_deal_gains_response`, `no_deal_estates_response` | 2.85, 2.5 and 1.25 | The OBR's fall in the three taxes (tables 10.7 and 10.10) |
| `LOANS_PER_SALE`, new home loans | 1.8% for each 1% fewer sales | The fall from 2007 to 2009 (Bank of England) |
| A bank in trouble (`bank_rescue`): the unemployment it takes | 4.95% in a recession | Judged, so that the question still comes after no deal. It was 5.5%, then 5.4% |

The Bank and the lenders:

| Value | Set to | What it was fitted to |
|---|---|---|
| `bank_rate_smooth_months` | 10 months | £1 of building adds 80p to output in its first year, the least the tests allow, and £6bn for the NHS moves the rate by 0.15 to 0.35 points (HM Treasury). It was 2.5, then 9.5 until stage S101. Stage S102 tried the Bank's own model (Working Paper 471): its figures give 14 to 17 months, and the £6bn then moves the rate by only 0.13 to 0.14 points, under the Treasury's range, so it stays |
| `bank_rate_gap_to_wait`, `bank_rate_wait_ends` | 2.2 steps, to March 2020 | Judged, so that Bank Rate is held at 0.75% as it was. It was two steps until stage S103, when careful Labour games touched 1.0% (5 of 16 with `public_job_weight` at 0.42, none at 0.4) |
| `bank_neutral_rise_from` | March 2020 | Judged, the same |
| `home_loans_growth` | 3.4% a year | The Bank of England's figures of 2017 to 2019. That it does not move with Bank Rate or house prices is a judgement |

Pensions, pledges and the rest:

| Value | Set to | What it was fitted to |
|---|---|---|
| `settled_age_felt` | 23% | DWP's survey of who expected the rise. That those who knew hold nothing against it is a judgement |
| `pension_age_labour` for the year to 67 | 55,000 people | Taken as the same as for the year to 66 |
| `pension_saved_by_law` in spending and in the lenders' view | All of it | Judged: forecasts had the law in them |
| `pension_tax_share` | 12p in the £1 | What the household records pay |
| `state_pension_in_year` | A twelfth of each rise a month | Judged, so that poverty does not jump in April |
| Tax thresholds that rise with prices | Each month, not each April | Judged, so that the budget balance does not jump by £4bn to £5bn each May |
| `council_tax_rise_later` | 1.9% a year | The OBR's forecast of receipts, March 2019 |
| `export_growth_later`, `export_growth_until` | 3.5% a year in cash from January 2021 (month 44); 4% before | The OBR's growth of UK exports before the barriers, 1.4% to 1.7% a year in volume, and prices of about 2% (March 2019, table 3.8). That it goes on after 2023 is a judgement |
| `public_job_weight` | 0.43 | A public job's output over a private one's, £31,200 over £73,200 a year in the model's accounts. It was 0.4 until stage S103 |
| `council_tax_in_year` | A twelfth of each rise a month | Judged, so that pensioner poverty does not jump in April |
| `council_tax_services` | What councils spend of council tax's rises over what services cost, for the share of it that buys service | The rule of stage S91 for all money that reaches services |
| `ev_way`, how far electric cars have come | Each month a share of the way left, by the months left to the ban | Judged, so that an earlier ban speeds sales up from the day it is set and does not add 15 points in a month |
| Homelessness, for social homes | e to the power of minus the share for each home | Judged: the same as before for few homes, and never below nought |
| `council_tax_homes_growth` | 1.3% a year | The same, for 2018-19 and 2019-20 with the published rises |
| `council_tax_spent` | All that is above usual growth | The OBR's "broadly neutral for borrowing". That it is spent on purchases is a judgement |
| The pledge on the deficit | £32bn a year | Kept in 12 of 16 games with care. £35bn was kept in all |
| `NET_ZERO_WAIT`, `NET_ZERO_FALL` | 29 months, then 1.2% a year | The months from the law to the Net Zero Strategy. The size is a judgement. The government's projections of 2019 have no faster fall to 2022 for the law |
| The pledge on emissions | 468 million tonnes a year | A judgement: under the 470 to 473 million that doing nothing brings after no deal. No published path has it: before the promise of 2020 (68% below 1990 by 2030) none asks for more than 16% down |
| `strike_line` | 1.002 times 2017's lost days | Judged, so that the rail strikes come in September 2018 |
| Capital to stop the pension age's rises | 15 | Two points for each £1bn of £5.9bn a year, and the floor |

## Known weaknesses

- Stage S100: the State Pension's bill is £2bn to £4bn a year under DWP's from 2020.
- Stage S101: working-age disability benefits cost £20bn to £21.5bn a year for ten years, though each award rises with prices, as the household records
  come to hold fewer such homes. In life the bill grew.
- Stage S101: a household's council tax rises at the average of England everywhere.
- Stage S102: after no deal careful play keeps office in 3 of 40 Conservative games and 1 of 40 Labour games. It was 8 and 4 at stage S97, when
  the tests' no deal kept the lower barriers of a deal the answers had already passed.
- Stage S102: £1 of building adds 80p to output in its first year, the foot of the range held to (the OBR has £1). The Bank's
  lag hardly moves it: 78p at 2.5 months and 81p at 17. A third goes on imports, near the ONS's share for public investment, and
  households spend only 7p of what they gain, as the share they spend was fitted to the OBR's effect of tax changes.
- Stage S101: the April rise of disability benefits comes in one step.
- Stage S103: with nothing done house prices rise less than other prices. By 2032 they are 13% lower in real terms, and about 20% lower after careful terms.
- Stage S103: what broken pledges count for in the last year before an election ends with it, so approval goes up by one to three points the month after.
- Stage S95: with nothing done unemployment still rises to about 4.5% in years six and seven, and is near 3.9% in years nine
  and ten with a deal. The OBR had 4.0% to 4.1%.
- Stage S95: £1 more for schools adds about 28p to output from its eighth year, and £1 more for health 21p. The OBR has nothing left after five years.
- Stage S98: a bill that raises the State Pension age raises it at once. A real one would give years of notice.
- Stage S98: a household record with someone of 65 loses a part of a pension while the age rises through that year of age. In
  life some of them lose all of it and some none.
- Stage S98: the household records hold 757,000 people of 65 and the population 671,000 (mid-2017), so the rises save about a tenth too much at
  first.
- Stage S62: with nothing changed, house prices rise 4% to December 2019 (5% in the Land Registry's index) and about 8%
  to May 2022. The OBR expected 15% in November 2017. The index has 29%, most of it from the pandemic's boom, which
  is off.
- Stage S67: £6bn a year for the NHS raises the rate the Bank wants by up to about 0.2 points. HM Treasury's range makes it 0.15 to 0.35
  (Further detail on HMT analysis of borrowing and interest rates, December 2023; read).
- Stage S62: families capped, prisoners and rail journeys move with their paths and move no money by them. A path stands
  for what the accounts already hold.
- Stage S62: the poverty issue is read against 16.6%, the rate before the benefits were placed as published. Poverty
  starts at 15.1%, so voters are a little kinder on it than on the others.
- Stage S62: an unfunded tax cut costs a little approval through the public finances. That is meant.
- Stage S62: a policy's weight is measured on one side, in one direction. A cut that voters fear more than the matching rise
  costs the same.
- Stage S60: rough sleepers, second homes bought, pupils at private schools, absence, hospital stays after
  violence and carrier bags move only with their own policies. They are off the board, beside a figure on it.
- Stage S60: seven of the thirteen policies are set on the card of an older one, as the board's rim is full: school
  fees with VAT, the second-home surcharge with capital gains tax, the investment allowance with corporation
  tax, prison places with police and courts, violence reduction units with youth services, rough sleeping
  with local services, and the family visa income with the visa threshold.
- Stage S70: all fifteen policies are set on the card of an older one, as the board's rim is full.
- Stage S70: the loans that a higher repayment threshold leaves unpaid are a cost when they are lent, as for
  tuition fees. Graduates gain only years later, so no income moves in the game.
- Stage S70: the records do not hold spare rooms, sickness benefit or who is a carer. Homes with Housing Benefit or
  disability benefits share the money, so poverty hardly moves. The real money goes to fewer homes.
- Stage S70: infant school meals do not move GCSE results or parents' incomes. The sixth form allowance does not move
  GCSE results: it comes after them.
- Stage S70: entrepreneurs' relief and the digital services tax do not move investment. No study read gives a size.
- Stage S70: the higher social rents do not lower tenants' incomes. Only Housing Benefit and homes built move.
- Stage S70: stopping High Speed 2 counts no cost for ending contracts and no loss of later journeys. Its yearly cost
  is held at 2018-19's, though the budget was to rise.
- Stage S60: violence reduction units do not lower crime. The Home Office found no sure effect on it.
- Stage S60: school breakfasts lower absence as much as in a trial in poorer areas, and do not move GCSE results.
- Stage S60: new prison places cost only their building. Prisoners cost the same in a new place as in an old one.
- Stage S60: clean air zones lower nitrogen dioxide and not fine particles, so they do not move healthy life. The
  effect does not fade as old vehicles go. Drivers' costs move only what the groups think.
- Stage S60: the records do not hold who claims Pension Credit or whose benefits are capped. Those two policies take
  published numbers of people off the poverty rates. The number for the benefit cap is from before families
  changed what they do.
- Stage S60: a dearer second home does not move house prices or rents.
- Stage S60: a larger investment allowance costs the same each year in the end. The tax firms pay later, as they have
  less left to claim, is only in the figure it was fitted to.
- Stage S57: homes no longer sold under Right to Buy do not lower homelessness, and the rents councils
  keep on them are not counted. Their tenants would have stayed in them for years.
- Stage S57: crimes for each £1m of youth services are London's, taken for all of England.
- Stage S57: more bus miles bring journeys at the average rate. Services that need support may bring fewer.
- Stage S57: care home places, student nurses, losses on betting machines, bus journeys and council homes
  sold move only with their own policies. They are off the board, whose rim is full.
- Stage S60: child poverty rises by about 0.8 points in five years as the two-child limit reaches more children (DWP:
  1.7 points in the tenth year). Total income and the bill for benefits do not show it, as the bill already
  has the saving.
- Stage S54: the rates of disability benefits are not a policy; the rules on who qualifies are. A cut of a
  tenth in every award would lower median income, and the poverty line with it, by as much as it takes from
  the poor, so relative poverty would hardly move. No published figure was found for such a cut.
- Stage S54: 13% of working-age adults in homes with disability benefits are below the poverty line (16% in
  DWP's survey). The records have more people in such homes than the survey, which misses some benefits.
- Stage S54: poverty starts at 15.1% (16% in 2016/17). It was 16.6% before the benefits were placed as published.
- Stage S54: homes built follow one rising path with nothing done. Bank Rate and house prices do not move it.
- Stage S53: benefits held back by the benefit cap are a total. They are not taken from particular homes.
- The pound moves consumer prices, exports and imports only. There is no exchange rate in the trade block.
- Bank Rate follows its rule from 0.25%, in quarter points, at the Bank's eight meetings a year. With nothing done it goes
  to 0.5% in November 2017 and 0.75% in August 2018 and stays there to March 2020, as it did (stage S95). The wait from
  August 2018 to March 2020 is a judgement: in it the Bank raises its rate only if the rate it wants is half a point above.
- With nothing done the deficit is about £53bn in the first year, £48bn in the second and £43bn in the third (ONS: £56bn,
  £51bn and £50bn in 2017, 2018 and 2019). It is lowest, at about £37bn, in year five and then
  rises to about £50bn in year eight and £55bn to £60bn, 2.0% of GDP, in year ten with a deal, as there are
  more pensioners. Fuel, alcohol and tobacco duty stay the same in cash, and the other receipts follow prices, as they did.
- House prices follow prices, real household income (2% for each 1%), the homes built and mortgage rates.
- After 2019 there is no pandemic. With nothing done unemployment peaks near 4.5% with a deal and 4.6% if Brexit is
  stopped, and is 3.9% and 4.1% in year ten (stages S80 and S95; the OBR had 4.0% to 4.1% to 2023, and the Bank of England
  4.25% in the long run). Stopping Brexit lifts the pound by 8%, so inflation is near 1.2% and jobs are fewer for some
  years, and Bank Rate falls to about 0.8%. After no deal unemployment falls to about 3.7% from year eight, below
  the published long-run rate.
- Unemployment is 4.2% in May 2018 and 4.1% in May 2019 with nothing done. In fact it
  fell to 4.1% and 3.8%. The natural rate is the OBR's estimate of November 2017, 4.5%. It was
  cut later; using that would be hindsight.
- The households' income tax is 98% of receipts, employer National Insurance 103% and Class 4 100%
  (stages S49.10 and S49.11). A fixed rate on other income makes up the rest of income tax.
- Stage S49.11: cuts in income tax and National Insurance move output by 0.4 for each £1 in their
  second to fourth years. The OBR's figure starts at 0.3 and falls.
- Rent controls lower the rise in rents by 1 point a year (capped) or 3 (strict). Both are judgements.
- The public sector pay cap of 1% in 2017 is not the start. The plans uprate pay at 2%, about
  what was awarded over 2017 to 2019.
- There is one means test, Universal Credit at 2017-18 rates. In 2017 most claimants were still
  on the older benefits. The benefits bill carries the difference.
- Parameters named `..._2024` hold the 2017 values. The names are kept so the 2024 tree's files
  do not change.
- Net migration comes from the revised population series. It differs from the figures published
  at the time.
- Stage S43.9: the world's shocks are paths, not a model of a virus or a gas market. GDP is 10%
  down in 2020 and 2.3% to 3.5% above 2019 in 2022 (in fact about 1%). Unemployment peaks a
  few months late. Inflation peaks at about 11% in January 2023 (in fact October 2022) and falls
  too fast in 2023. Bank Rate reaches about 4.5% (in fact 5.25%). Borrowing in 2020-21 is about
  13% of GDP (in fact about 15%). With the dates shifted, a long quiet stretch between shocks
  can come.

## The map

`map/regions.geojson` is a copy of the 2025 game's map. The boundaries are the same in 2017.
