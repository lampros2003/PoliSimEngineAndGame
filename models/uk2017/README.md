# The UK model from 2017

This is the UK model moved back to mid-2017. The same generators write it as `models/uk`, with
base year 2017:

```
python3 tools/uk/population.py --year 2017
python3 tools/uk/regions.py --year 2017
python3 tools/uk/households.py --targets 2017
python3 tools/uk/households.py --carry-back 2017
python3 tools/uk/make_rules.py --year 2017
python3 -I tools/uk/elections.py --year 2017 --cache DOWNLOADS
python3 tools/uk/calibrate.py --base-year 2017
```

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
`partner_second` name the parties that support it when it is the largest. The cabinet and the
party's base work for either side. The deck of extra questions of 2025 is not in the 2017 game.

## Brexit

`brexit/` is a mod written by `tools/uk/brexit.py` (stages S43.3 and S43.4); the 2017 scenarios add it as
their deck (`[play.events]`), after the cabinet and the party. Its id is `events`, so its
elements are `events_...` and the client states their figures as it does the 2025 deck's.

- State: `events_talks_stage` (rounds done, 6 a deal ratified), `events_deal_place` (0 a close
  deal to 4 no deal; 2 at the start), `events_exit_month` (22, March 2019), `events_brexit_stage`
  (0 a member, 1 left with a deal, 2 left with no deal, 4 stayed), the timetable of votes,
  elections and a referendum.
- Stage S43.4: the Brexit aim, `brexit_line` (policies.toml, from `brexit.LINE`: 0 single market
  and customs union to 4 no deal; by wing: 2 One Nation, 3 Mainstream, 4 Brexiteers; 1 Socialist left, 0 Moderates, 2 Heartland). Changing it is a
  bill. The text moves toward it 0.05 a month while the talks run. Each step toward no deal adds
  0.1 to Leave voters' standing of the government and takes 0.1 from Remain voters'.
- The deal vote is the whips' count over the dimension `events_whip` (stage S43.4): the
  Conservatives and Labour in three wings each (One Nation 25% at 1.5, Mainstream 50% at 2.5,
  Brexiteers 25% at 3.5; Socialist left 15% at 1.5, Moderates 70% at 0.5, Heartland 15% at
  2.5) and each other party at its place. A wing or party backs the deal in full while the text
  is within its room of its place: 0.5 + (room − distance) / 2, clamped to 0 and 1. Your own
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
  of the transition, the party conference, and eight questions of the years.
- Leaving (stage S43.6): barriers to trade with the EU (`events_barrier`) rise with the deal's
  place, from 2.5% at the single market and customs union to 10% with no deal. They phase in
  over three years after the transition, or one year after no deal. They cut exports to the EU
  by 2.5 times the barrier and imports from it by 1.5 times. They raise import prices, and they
  lower productivity by up to 10% at the far end (12% with no deal). They raise no revenue.
- Uncertainty over Brexit (`events_uncertainty`, 0 to 1) rises as exit day nears without a
  ratified deal, and with a harder aim and lost votes. It lowers business investment by up to
  15%. A deal settles most of it; no deal keeps it high for years.
- The pound (`sterling`, 1 in July 2017) falls with uncertainty, with a harder deal, and by a
  further 6% with no deal. A quarter of its fall reaches consumer prices over about a year; it
  also lifts exports. The pound moves prices and exports only: there is no exchange rate in the
  trade block.
- Net payments of £750m a month stop at exit, half of them kept at the close end of the line.
  A deal pays the settlement, £200m a month for eight years (about £19bn). Free movement ends
  with any deal past the line's 0 and with no deal; EU net migration then falls by 80,000 a
  year, and the labour force with it.
- What each ending does, fifteen years on, against staying in (`tests/test_brexit_economy.py`):

  | Ending | GDP | Consumer prices | Business investment | Exports |
  |---|---|---|---|---|
  | Deal at 0 (single market and customs union) | −1.2% | +0.4% | −2.3% | −4.2% |
  | Deal at 2 (a close partnership) | −3.6% | +1.6% | −7.2% | −10.3% |
  | Deal at 3 (a free trade deal) | −4.4% | +2.0% | −9.1% | −13.3% |
  | Deal at 4 | −5.2% | +2.3% | −11.0% | −16.2% |
  | No deal | −6.3% | +5.1% | −14.8% | −16.8% |

  No deal costs about 2% of GDP and £26bn to £41bn a year of borrowing in its first three years.
  A deal costs little in its first years: the weaker pound lifts exports until the barriers come.
  A Brexit question's sheet states each answer's "GDP in the end" and "Prices in the end" from
  `brexit.ECONOMY`, which holds these figures.
- The model's own questions wait while the talks are under way. The fuel protest and the energy
  price shock are off.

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

## Carried back from 2024

- Household records. These are the 2024 records with pay scaled by average weekly earnings
  (505 against 694) and pensions by the full new State Pension (159.55 against 221.20). The
  weights are raked to 2017's households by type, people by region, sex and age band, and people
  in work by region. `households/HOUSEHOLDS.md` has every target.
- Input-output tables (2023), trade by partner, the split of spending by function, emissions,
  jobs by industry, the segments and the hand-set group shares. They are scaled to 2017's totals.
- The voters' model: its groups, issues and weights are 2024's, refitted on the 2017 households
  to the 2017 result by region.
- Dilemmas, beliefs and group laws, as written for 2025. Pledges are written but the 2017
  scenarios offer none.
- Some policy settings stay at their 2024 values: the electric car grant, childcare, winter
  fuel, strike law, trade union law and onshore wind.
- The receipts behind the alcohol, tobacco and sugar levers.

Many starting values of statistics and policies (prisoners, crime, smoking, rents, house prices,
energy bills and others) are marked "remembered" in `tools/uk/years/2017.toml`. They have not
yet been checked against the publisher.

## Known weaknesses

- The pound moves consumer prices and exports only. There is no exchange rate in the trade block.
- Stage S43.6: Bank Rate follows its rule from 0.25%. With the pound's fall of 2016 still in
  prices (`sterling_wedge`, CPI reached 3.1% in November 2017) and in exports
  (`sterling_export_lift`), it reaches 0.39% in November 2017 and 0.79% in August 2018 (in fact
  0.5% and 0.75%). Before, it fell to its 0.1% floor within 20 months.
- Unemployment is 4.5% in 2018 and 4.3% in 2019 in the run with history's policy (it was 4.5% in
  both). In fact it fell to 4.1% and 3.8%.
- The households carry 2024's mix of jobs, pay and wealth. Their income tax is 76% of the
  published total (80% for 2024); a fixed rate on other income makes up the rest. National
  Insurance is scaled by 0.92.
- There is one means test, Universal Credit at 2017-18 rates. In 2017 most claimants were still
  on the older benefits. The benefits bill carries the difference.
- Parameters named `..._2024` hold the 2017 values. The names are kept so the 2024 tree's files
  do not change.
- Net migration comes from the revised population series. It differs from the figures published
  at the time.
