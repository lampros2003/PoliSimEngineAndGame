# Stage S43: the UK from the June 2017 election

Written from a planning pass on 2026-12-18 and the owner's answers the same day. Each
sub-stage gets its own section here when it is built.

## The owner's decisions (2026-12-18)

- The game starts at the June 2017 election. The player picks the Conservatives or Labour,
  then a wing of that party, and handles Brexit from that side.
- The opening election has a set result: the real one for the Conservatives, a set swing for
  Labour.
- Brexit can be stopped only by a second referendum after a deal is voted down. It is very
  hard: close to impossible for the Conservatives, realistic only for Labour's moderate wing.
- The whole term is played. An election around 2019 is very likely but is not fixed: it
  comes from a hung Parliament, lost votes, or the player calling one.
- Every party keeps its real name. People have invented names. No party emblems.
- Real later shocks (the pandemic, the war in Ukraine) come at their real time, or a little
  earlier or later if the player ticks an option. The events of 2017 to 2019 are built first.
- The 2025 game stays as it is.

## 0. The decision and the shape of the build

The owner's decision: the UK game starts at the general election of 8 June 2017. The player
leads the Conservatives or Labour, picks a wing inside that party, and governs through Brexit.
People are invented; parties keep their real names. The pandemic, the war in Ukraine and the
energy price jump come at their real dates, or a little earlier or later when the player ticks
"shifted timing". The years 2017 to 2019 are built first.

The shape proposed here:

- **A second model tree, `models/uk2017/`**, written by the same generators in `tools/uk/` with
  `--base-year 2017 --out models/uk2017`. The generators already take `--base-year` and `--out`
  (`calibrate.py`); the hindcast already calls `calibrate.derive(year)` for every year from 2004,
  so the economy's 2017 derivation runs in CI today. What does not yet work for 2017 is the gate in
  `calibrate.write_model`: `people = year == STOCKS_YEAR`. The people, industries, households and
  voters are built only for 2024. Most of the work is lifting that gate.
- **The game opens on election night.** The model's first month is the Parliament of 2015 (a
  Conservative majority of 330), dated May 2017. The first month run is the election. Its result
  depends on the side chosen. This uses the election machinery that exists (`election_now`,
  `would_govern`, election night in the client) and needs no new engine feature.
- **Brexit is a mod, `models/uk2017/brexit/`**, written by a new `tools/uk/brexit.py`, added by
  the 2017 scenarios the way `cabinet/`, `party/` and `events/` are. The 2025 model never sees it.
- **No engine change is planned.** Section 3 explains why the deal vote is counted in the model.

## 1. Data: every input, and its 2017 values

The base month is one twelfth of a calendar year. For 2017 that is about July 2017, a month
after the election. That fits.

| Input (file or dataset in `tools/uk/sources.toml`) | Used for | 2017 values from the same source? | Where |
|---|---|---|---|
| `ukea`, `qna`, `pusf`, `lms` (ONS) into `data/annual.csv`, `quarterly.csv` | National accounts, public finances, labour market | Yes, already held: 1995 to 2025 | Same files. 2017: GDP £2,102bn, borrowing £56.2bn (2.7% of GDP), net debt £1,746bn (83%), unemployment 4.4%, saving ratio 5.6% |
| `bankrate`, `giltyield` (Bank of England IUMABEDR, IUMAMNPY) | Bank Rate, gilt yield | Yes, already held | 2017 average 0.29% and 1.24%; June 2017 Bank Rate 0.25% |
| `mye24` (ONS mid-2024 population) | People by region, sex and age; births, deaths, migration | Yes | ONS, "Population estimates for the UK ... mid-2017" (June 2018), with its components of change; or the "MYE detailed time series" |
| `lifetables` (ONS national life tables) | Deaths | Yes | ONS national life tables, 2015-2017 edition |
| `iot2023` (ONS input-output analytical tables) | 15 industries | Yes, to be confirmed by fetch | ONS UK input-output analytical tables, 2017 edition (2016 edition if 2017 is missing). The shares move slowly, so the 2023 shares are a fair stand-in for a first stage |
| `households2025` (ONS families and households) | Households by type | Yes | ONS, "Families and households in the UK: 2017" |
| `ashe3`, `ashe6` (ONS ASHE tables 3 and 6) | Pay by region, sex, age | Yes | ASHE 2017 revised tables 3 and 6 |
| `ge2024`, `ge2024parties` (UK Parliament election results) | Seats, shares by constituency, intercepts | Yes, already in `sources.toml` as `ge2017` | electionresults.parliament.uk, general election 3 (2017), candidacies and political parties. 650 seats on the 2010 boundaries; region names are in the file |
| `census_age_pcon`, `census_work_pcon` | Only a check in `elections.py` | Not needed | Census 2011 by 2010 constituency is on Nomis if wanted |
| `aps_regions` (APS via Nomis) | Employment by region | Yes, already fetched for 2017-06 in `aps_history` | Same Nomis query, `time=2017-06` |
| `trade_partners` (ONS total trade, all countries) | Trade by partner | Probably not from that dataset (it may start in 2016 on another basis) | ONS Pink Book 2018, chapter 9, trade by partner for 2017 |
| `workforce_jobs` (ONS JOBS02) | Jobs by industry | Yes | Same file holds 2017's quarters |
| `pesa2025_ch5` (HM Treasury PESA) | Spending by function | Yes | PESA 2018 (or 2019) chapter 5 tables, 2017-18 outturn |
| `emissions_ghg` (ONS atmospheric emissions) | Emissions by industry | Yes | Same file, 1990 to 2024 |
| `nhs_rtt` (NHS England RTT) | Waiting list | Yes, already held from 2007 | June 2017: 4.01 million waiting |
| `ge2010` to `ge2019`, `rhdi_regions`, `aps_history` | The fit of voters' reactions | Unchanged | Fitting a parameter on later elections is fair; it does not tell the player what happens |
| `segments.toml` (More in Common, 2025) | Six belief groups | Earlier edition exists | More in Common, "Britain's Choice" (2020), the first seven-segment study. Sizes differ by a point or two |
| Shares set by hand in `voters.py` (car owners NTS 2024, smokers APS 2024, public sector employment Dec 2024, union members 2024, farm workers 2024) | Group membership | Yes, each has a 2017 edition | NTS 2017; ONS adult smoking 2017 (15.1%); ONS public sector employment June 2017 (about 5.4 million); BEIS trade union membership 2017 (about 6.2 million, 23%); Defra agriculture in the UK 2017 |
| Statistics' base values in `policies.toml`, `statistics.toml`, `situations.toml` | Crime, homes built, homelessness, net migration, healthy life, smoking, alcohol deaths, prisoners, electric cars, rents, house prices, energy bills, strike days, farm incomes, R&D, air pollution | Yes, each from the same publisher's series | CSEW year to March 2018; MHCLG net additional dwellings 2016-17; MHCLG temporary accommodation at 30 September 2017; ONS long-term international migration, year to June 2017; ONS healthy life expectancy 2015-17; ONS alcohol-specific deaths 2017; MoJ population bulletin June 2017; SMMT 2017; ONS private rents index and UK HPI 2017; Ofgem typical bill 2017; ONS labour disputes 2017; Defra farm business income 2017-18; ONS GERD 2017; Defra PM2.5 2017 |
| New for Brexit | Leave and Remain voters by voter type | Partly | Electoral Commission referendum results by counting area (region totals, 52/48). Age and income gradients only from published polls (YouGov and Lord Ashcroft post-vote polls). No open voter-level data |

What cannot be had:

- Leave and Remain by voter type is an estimate: region totals are exact, the age and income
  shapes are poll tables. The British Election Study would do better but needs permission
  (an open decision since S5).
- Net migration for 2017 was revised by ONS after 2019. One series must be chosen and named.
- The 2017 tax credits and legacy benefits are not in the household rules (section 2).
- Monthly trade by EU partner on today's basis for 2017.

**The hindcast as a check.** `models/uk/hindcast/results.csv` holds run B for 2017 to 2019:
GDP within 2.3% of outturn, unemployment 4.2 / 4.2 / 4.3 against 4.4 / 4.1 / 3.8, borrowing 1.1 to
2.6 points of GDP too high (debt interest, no Bank of England in the hindcast). A 2017-base run
with history's policy and no Brexit effect should do at least as well for 2018 and 2019 over the
same bands (GDP within 5%, unemployment within 1.5 points, borrowing within 2 points). That is
the first stage's main check.

## 2. What is tied to 2025, and the 2017 value

| Tied to 2025 | Where | 2017 value or how to get it |
|---|---|---|
| Base year 2024; people, industries, households only for 2024 | `calibrate.py` `DEFAULT_BASE`, `STOCKS_YEAR`, `people = year == STOCKS_YEAR` | A per-year sources table; each generator takes the year |
| Start date January 2025, term 60, election July 2029 | scenario `[play] start`, `term`; `voters.py` `parliament_months`, `months_in_office = 6` | Start `2017-05` (the 2015 Parliament), first run month is the June 2017 election. Next election under the Fixed-term Parliaments Act: 5 May 2022, so the term is 59 months after the election. Conservatives in office since May 2010: 85 months at the election |
| Calendar month read as `mod(months_elapsed, 12)` (January = 0) | `events.py` (conference in September, heatwave in summer), dilemmas fixed months (defence summit month 17, fuel protests and small boats from January 2028) | A var `calendar_month` from a param `start_month`; every dated start reads it |
| Opening stocks (end 2024), scaled by GDP for other years | `assumptions.toml` `[stocks]` | Scaling holds as a first step. Mortgage stock £1.65tn to about £1.36tn and effective mortgage rate 3.8% to about 2.5% (Bank of England); gilts held by the Bank via reserves £560bn to about £435bn (Asset Purchase Facility) |
| Bank Rate 4.75%, gilt yield 4.2%, neutral rate solved at the base month | `finances.toml`, `assumptions.toml` | 0.25% and about 1.0 to 1.3%. The rule's neutral rate comes out near −1% at 2017's inflation (about 2.9%) and unemployment; this is fine arithmetically. The floor of 0.1% stays. Rises in history: 0.5% in November 2017, 0.75% in August 2018 |
| Income tax and NI rates and thresholds 2024-25 | `make_rules.py`, `households/rules.toml` | 2017-18: personal allowance £11,500; higher rate from £45,000 (Scotland £43,000; Scotland's five bands start in April 2018); additional rate 45% above £150,000; employee NI 12% and 2% from £157 to £866 a week; employer 13.8% above £157 |
| Universal Credit as the only means-tested benefit | `make_rules.py` | In 2017 most claimants were on legacy benefits and tax credits; Universal Credit had about 600,000 claimants. Proposal: keep one means test with 2017-18 Universal Credit amounts (single 25+ £317.82 a month, couple £498.89, child £277.08 then £231.67, taper 63% from April 2017, two-child limit from April 2017), labelled "Means-tested benefits", its total scaled to 2017-18 spending on Universal Credit and the benefits it replaces. A rollout share is left out as needless detail |
| Child Benefit, State Pension 2024-25 | rules, `households.py` | £20.70 and £13.70 a week; new State Pension £159.55, basic £122.30. Benefit freeze 2016 to 2020 |
| Household pay and pensions in 2024 pounds | `households.csv` | First stage: carry the 2024 records back (pay by the ratio of average weekly earnings, pensions by the State Pension ratio, weights raked to 2017's margins). Later stage: rebuild from 2017 tables |
| Corporation tax 25%, VAT 20% | `assumptions.toml` `[statutory]` already dated | 19% from April 2017; VAT 20% |
| Policy settings (2024 defaults) | `template/policies.toml`, `emissions.toml` | Visa threshold £30,000; fuel duty 57.95p; tuition fee cap £9,250; prescription charge £8.60; sugar levy not in force (from April 2018; announced); petrol and diesel ban year 2040 (announced July 2017); plug-in car grant £4,500 (in force); bus fare cap none; free childcare 30 hours from September 2017; winter fuel payment universal; strike limits: Trade Union Act 2016 in force; onshore wind effectively blocked in England; carbon price: EU ETS plus carbon price support (£18 a tonne on power); energy bill help none (a price cap became law in 2018) |
| Benefits bill, transfers abroad (includes EU payments) | `calibration.toml` | From 2017's accounts by `derive`. The EU contribution (about £9bn net a year) should be split out as its own line, since Brexit moves it |
| "Its 2024 setting" as the zero of group reactions and stances | `group_laws.py`, `beliefs.py`, `party_base.py` (places "from the 2024 laws"), cards' "2024" mark | Becomes "the setting at the start" everywhere; the words come from a fill, not a literal |
| Situations' thresholds named in 2024 terms | `template/situations.toml`, `statistics.toml` | Most are already "% above the start". The fixed ones: record waiting list 7.77m (Sept 2023); debt "97% at the start". For 2017: relative to the start, and the record taken as the highest to date |
| Statistics' starting values | `policies.toml` params (`crime_2024` 9.2m, homes 221,070, healthy life 60.8), `statistics.toml` (126,040 in temporary accommodation) | The 2017 series in section 1. Rename `*_2024` params to `*_start` |
| Seats, shares, governing, positions | `politics/*.csv` from `ge2024` | 2017 result (GB shares: Conservative 42.4%, Labour 40.0%, Liberal Democrat 7.4%, SNP 3.0% UK, UKIP 1.8%, Green 1.6%; seats 317, 262, 35 SNP, 12 Liberal Democrat, 10 DUP, 7 Sinn Féin, 4 Plaid Cymru, 1 Green, 1 Speaker, 1 independent). Intercepts refitted to 2017 regional shares. Positions on the left-right axis: Labour further left in 2017 (judgement, about −0.6) |
| Age effects | `voters.py` | 2017's age gradient was the steepest on record (Labour led among under-35s by about 40 points). A judgement, re-sized |
| The player's party hard-coded as `centre_left` | about 15 formulas: `politics.toml` (`own_support`, `player_governs`, `own_slope*`, scandals), `party_base.py` `PLAYER`, `cabinet.toml`, `events.toml` scandal starts | A param `player_bloc` (a whole number), read as `sum(select(coord(bloc) == player_bloc, x, 0.0), bloc)`. Adding zeros is exact, so the 2025 hashes should not move. A golden check proves it |
| Balance tuning for 2025 | scenario `[params]` `vote_wear_effect = -0.022`, pledges' targets, question sizes | Re-measured on the 2017 scenarios (`strategies.py`) |
| Pledges' starting values and targets | `pledges.py` | Re-measured for 2017, and Brexit pledges added |
| Bloc labels "Centre-left" and so on | `politics.toml` `[dim.bloc]` labels, `elections.py` ("the game shows blocs, not parties") | Real party names, by the owner's word. This reverses the decision of 2026-11-14 ("descriptive blocs, not real parties"); `docs/DECISIONS.md` should say so |
| Northern Ireland as one bloc of 18 | `elections.py` | In 2017 that is DUP 10, Sinn Féin 7 (who do not take their seats), 1 independent. Proposal: the bloc is the DUP; Sinn Féin and the independent go to "Others". The majority line stays 326 of 650 (in truth about 322). The Conservatives with the DUP hold 327, which passes |
| EU membership | `trade.toml` (`trade_barrier_eu` 0), migration, transfers abroad | At the start the UK is a member; the barrier is 0, free movement holds, EU payments flow. Brexit moves each (section 3) |

## 3. Brexit as a system

The aim: Brexit is the centre of the term, every few months asks for a decision, and each choice
costs something. Smallest model that does it:

### 3.1 New state (all in the `brexit` mod)

| Element | Kind | What it is |
|---|---|---|
| `brexit_line` | Player lever, five levels, not a bill | The government's aim, on a line: 0 "Stay in the single market and customs union", 1 "A customs union", 2 "A close partnership", 3 "A free trade deal", 4 "Ready to leave with no deal". A change costs political capital (stated), moves the party's wings, the cabinet and the Leave and Remain groups. It is not voted on: a government's aim is not a bill |
| `exit_month` | State, a month number | 21 at the start (29 March 2019 counted from June 2017). An extension adds months |
| `talks_stage` | State, 0 to 6 | Which round of talks the next question opens: opening terms, money and the border, transition, the future, the final text, ratification, after exit |
| `deal_place` | State, 0 to 4, real | Where the agreed text sits on the line. Each round's answer moves it toward or away from `brexit_line` |
| `backstop` | State, true or false | Whether the text holds a border guarantee for Northern Ireland. It costs the DUP's confidence |
| `partner_confidence` | State, 0 to 100 | The supply partner's trust (DUP for a Conservative government; SNP and Liberal Democrats for Labour). Below a line the partner stops counting as governing, and votes as its place says |
| `brexit_stage` | State | 0 member (Article 50 running), 1 left with a deal and in transition (to month 42, December 2020), 2 left with no deal, 3 future relationship in force, 4 stayed (only through a second referendum; open question 2) |
| `brexit_uncertainty` | Var, 0 to 1 | Higher as exit day nears with no ratified deal, and higher as the line nears no deal. It drives investment and the pound |
| `sterling` | State, index 1 at the start | Falls with uncertainty and on a no-deal exit; recovers on a deal |
| Situation "Exit day" | Situation with figures (S41's `situation_figures`) | Always on while a member. Its figures: months to exit day, the deal's place, the whip count. This puts the clock beside the election without new client code |

### 3.2 Talks as dated questions with deadlines

Each round is a dilemma with a start at a fixed month (by `calendar_month`) and a deadline. Answers:
hold the line (no movement, talks slip a month, uncertainty up), give ground (the deal moves
toward the EU's offer, which costs the wings that want it harder), or walk away (round ends with
no progress; no-deal odds up; the hard wing pleased). Each answer states its party, loyalty,
capital and partner figures, as the S38 deck already does. Rounds:

1. Opening terms, June 2017: accept the EU's order of talks (money and border first), or insist on
   talking trade at once.
2. Money and the border, by December 2017: pay the settlement (£35bn to £39bn over years, stated),
   accept the border guarantee, or refuse.
3. Transition, March 2018: accept 21 months under EU rules, ask for less, or none.
4. The future, July 2018: set out the plan at the line's level. Cabinet ministers on the far side
   may resign (the cabinet's resignation rule, fed by a Brexit side on each minister).
5. The final text, November 2018: sign it, or reopen it (costs a month and partner confidence).
6. Ratification: the Commons vote (3.3), from December 2018 to exit day.
7. If no deal is ratified by `exit_month`: ask for an extension (three or seven months; exit day
   moves; Leave voters angrier), leave with no deal, or, if the open question allows, a second
   referendum.

### 3.3 The Commons vote on the deal

The engine's bill vote counts only direction from the leader's place
(`docs/spec/06-model-format-1.md`, Bills, rule 3): a bloc to the leader's left backs any move left.
A Brexit deal was beaten by both ends at once, so that rule cannot count it. The proposal counts
the vote in the model, from the same seats and the same rebel idea:

- Voters in the count: each bloc, and each of the governing party's three wings (section 4), with
  its seats (the party's seats times the wing's share).
- A wing or bloc backs the deal when `abs(deal_place − place) <= tolerance`. Tolerance is wider for
  your own wings when party standing is high, wider for the partner when its confidence is high,
  and narrow for the opposition (it votes on the government's record as well as the text).
- The sheet shows the count before the vote: "Ayes 290, Noes 340". It is a plain sum, so showing it
  breaks no S39 rule (no roll). Answers: put it now, delay a month, give the partner money
  (£1bn for Northern Ireland, stated), move the text toward one wing (the other wing loses
  tolerance), or a free vote.
- A lost vote: capital lost, standing down, a no-confidence motion question in the next month
  (the existing leadership challenge rules carry it).
- Ordinary laws that Brexit touches (visa threshold, EU trade barriers, payments abroad) stay on the
  engine's bill vote as now.

### 3.4 Effects (sizes are judgements held to published ranges)

| Effect | Through | Size and anchor |
|---|---|---|
| Trade | `trade_barrier_eu`, phased in from exit (or the end of transition) over about three years | 0, 0.02, 0.04, 0.07, 0.10 by line. Long-run GDP loss held to HM Government's November 2018 analysis (about −4% close, −7% free trade, −9% no deal, over 15 years) and the OBR's 4% productivity loss for a trade deal |
| Investment | the existing business investment input, times `1 − k * brexit_uncertainty` | Bank of England Decision Maker Panel and Bloom et al.: investment about 11% lower by 2019 than without the referendum |
| The pound and prices | new term in `prices.toml`: consumer prices follow `1/sterling` with pass-through about 0.3 over a year | A no-deal exit: a further 10% to 25% fall (Bank of England's November 2018 scenarios) |
| Migration | net migration from the EU falls when free movement ends (line 1 to 4, at the end of transition, or at once on no deal) | EU net migration about 100,000 in the year to June 2017 |
| EU payments | the EU line of transfers abroad stops at exit (lines 2 to 4) or falls; the settlement is paid over years on a deal | About £9bn net a year; settlement £35bn to £39bn |
| Voters | `government_standing` for Leave and Remain voters, by line and by stage | Leave voters reward delivery by exit day and a harder line; Remain voters reward a softer line and a second vote. Delay costs Leave voters most |

### 3.5 Existing parts that carry it

| Part | Carries |
|---|---|
| Dilemmas with dated starts, stated figures, `_room` | Every talks round, the vote, the extension |
| The S38 events deck and its pace | Keeps non-Brexit questions from crowding a Brexit month (the deck already waits on `_room`) |
| Party standing, base groups, challenge | Wings' anger, a confidence vote after a lost deal |
| Rebels (engine) | Brexit-linked laws; the wings feed three rebel entries per lever |
| Cabinet loyalty and resignation | Ministers resign over the plan (a Brexit side added to each minister) |
| Pledges | "Leave by exit day", "Keep a customs union", "A vote on the final deal", "Net migration under 100,000" |
| Political capital | The cost of moving the line, of delays, of buying votes |
| Trade barriers, net migration, investment input, transfers abroad | The economic effects |
| Situations with figures | The exit clock |

New: the `brexit` mod (about ten states and vars, seven dilemmas), two voter groups (Leave, Remain),
the `sterling` term in prices, `calendar_month`, `player_bloc`, a "Brexit" area on the board with
the line lever and four indicators (months to exit, the pound, EU trade, EU net migration).

## 4. Choosing a side

### 4.1 Both sides govern, fairly

The game opens before the election (May 2017, the 2015 Parliament). The first month is the
election. A param `side_swing` adds utility to the player's party and takes it from the other
before the vote, so the projection gives:

- **Conservatives**: swing 0, the real result: 317 seats, nine short; the DUP's ten make 327. The
  formation rule picks the nearest blocs by position; with the DUP as the Northern Ireland bloc
  (section 2) the result is the real one. A start question: the supply deal (£1bn for Northern
  Ireland, or less and a weaker partner).
- **Labour**: a swing of about 2.5 points from Conservative to Labour, by proportional swing on the
  2017 constituency shares. Labour becomes the largest party (roughly 290 to 300 seats, to be
  measured) and governs with supply from the SNP and the Liberal Democrats. Time in office starts
  at nought, as for a new government. A start question: the terms of supply (a second referendum
  promise for the Liberal Democrats, money for Scotland for the SNP).

Both start without a majority of their own. That keeps the start fair and puts the Commons in
play. Recommended first: the two results fixed (identical every game). Later, if wanted, the swing
can be drawn from the seed within a narrow band (open question 1).

Two scenario files, `2017_conservative.toml` and `2017_labour.toml`, one `[play] from` the other,
each with `[params] player_bloc` and `side_swing`. The start screen already lists scenarios; its
choice reads "Conservatives" and "Labour". The wing is chosen on a sheet after the election, by
the same path as pledges (the game sets a param when it starts).

### 4.2 Wings (three in each party)

Seat shares are judgements of the 2017 Parliament. Places are on the Brexit line (0 to 4) and on
the existing "State or market" stance (clear moves; positive is toward the state).

| Party | Wing | Beliefs | Brexit place | State or market | Seats share |
|---|---|---|---|---|---|
| Conservative | One Nation | Stay close to Europe; careful with public money; protect services | 1 | 0 | 0.25 |
| Conservative | Mainstream | Deliver a deal and keep the party together; sound money | 2.5 | −1 | 0.50 |
| Conservative | Brexiteers | A clean break; free trade with the world; lower taxes and less rule | 4 | −2 | 0.25 |
| Labour | Socialist left | Public ownership, more spending; respect the vote with a customs union | 1.5 | 3 | 0.15 |
| Labour | Moderates | Stay as close as possible; a public vote on the deal; careful on tax | 0.5 | 1 | 0.70 |
| Labour | Heartland | Respect the result in Leave seats; tougher on migration; jobs first | 2.5 | 2 | 0.15 |

What a wing changes:

| Thing | How |
|---|---|
| Party places | The leadership's places are the chosen wing's. Rebels come from the other two wings, each with its own place and seats (three `rebels` entries per lever; the engine sums them). Your own wing rebels at a quarter of the rate |
| Base | Each wing adds one group to the party's base: Brexiteers and Heartland add Leave voters; One Nation and Moderates add Remain voters; Mainstream adds pensioners; Socialist left adds the young |
| Pledges offered | Eight offered as now, three of them the wing's own (for example Brexiteers: "Leave by exit day", "Net migration under 100,000"; Moderates: "A vote on the final deal") |
| Cabinet | The starting cabinet holds four of your wing and three from the others. Ministers from other wings start less loyal |
| The deal vote | The wings' places and tolerances (3.3) |
| Brexit cap on rebels | `rebels_most` stays a third for ordinary laws. The deal vote counts in the model, where the largest real rebellion (118 of 317 in January 2019, 37%) fits |

## 5. Anonymising

Names today:

- Thirteen invented ministers in `tools/uk/cabinet.py` (`MINISTERS`: Helen Marsh, David Okafor and
  others). They stay with the 2025 game.
- Candidates' names are dropped by `elections.py` and `history.py` (only votes are kept).
- The Leader of the Opposition of S39 was removed in S40; no other person is named in play.
- Real names appear only in sources cited in `models/uk/POLICIES.md`.

Needed for 2017: two casts of about fifteen each (seven posts plus a Brexit Secretary, and back
benchers), for the Conservatives and for Labour.

The rule:

- Use roles in place of names wherever a role is enough: "the EU's negotiator", "the DUP's leader",
  "the Leader of the Opposition", "the Chancellor". Only people the player hires, keeps or loses get
  names.
- An invented name is a first name common among people born 1950 to 1985 and a common British
  surname, with a mix that looks like today's Commons.
- No name may match any MP who sat from 1997 to 2024, any peer, or any well-known figure of the
  period. `cabinet.py` checks its names against a stop list of surnames of the period's leading
  politicians (May, Corbyn, Johnson, Davis, Gove, Hammond, Rudd, Javid, McDonnell, Starmer, Abbott,
  Thornberry, Foster, Sturgeon, Farage and so on), and a test checks first name and surname pairs
  against the Commons members list when it is in the download cache (not committed).
- Parties keep their real names. Party leaders are never named: the player is "you", others are
  roles.

## 6. Dated shocks

### 6.1 2017 to 2019 (built first)

Each fits a question or a situation. Dates are real; the game puts each in its month.

| Date | Event | In the game |
|---|---|---|
| 8 Jun 2017 | General election | The opening month (election night) |
| 14 Jun 2017 | A fatal tower block fire | July 2017 question: pay to replace unsafe cladding, make owners pay, or an inquiry first |
| 19 Jun 2017 | Brexit talks open | Talks round 1 |
| 26 Jun 2017 | Supply deal with the DUP | The Conservative start question |
| Sep 2017 | Offer of a transition and payments during it | Talks round 3 brought forward as an option |
| Oct 2017 | Row over the Universal Credit rollout and its six-week wait | Question: pause the rollout, shorten the wait, or hold course |
| Nov 2017 | First rise in Bank Rate in ten years | The model's own Bank Rate; a report line |
| Nov 2017 | Budget: stamp duty cut for first-time buyers | Question at the Budget |
| 8 Dec 2017 | Money, citizens and the Irish border agreed in principle | Talks round 2 deadline |
| 15 Jan 2018 | A large government contractor collapses | Question: rescue its contracts, take them in house, or let them go |
| 4 Mar 2018 | A nerve agent attack in an English city | Question: expel diplomats and sanctions, or a measured reply |
| 19 Mar 2018 | Transition agreed | Talks round 3 deadline |
| Apr 2018 | Long-settled migrants wrongly treated as illegal | A scandal for the Home Secretary (the scandal rules) |
| Jun 2018 | The NHS's 70th birthday and a five-year funding offer | Question: a large settlement, a smaller one, or none |
| 25 Jun 2018 | The vote on a third runway at Heathrow | Question: back it, delay it, or drop it |
| 6 Jul 2018 | Cabinet agrees a plan for the future; two senior ministers resign | Talks round 4 |
| Sep 2018 | EU leaders reject the plan at a summit | Talks round 4 follow-up |
| 29 Oct 2018 | Budget: the end of austerity declared | Question at the Budget |
| 14 Nov 2018 | The final text agreed; more resignations | Talks round 5 |
| 12 Dec 2018 | Confidence vote in the party leader | The party challenge, if standing is low |
| 15 Jan 2019 | First Commons vote on the deal (lost by 230) | The vote (3.3) |
| 16 Jan 2019 | No-confidence motion in the government | Follows a lost vote |
| 18 Feb 2019 | MPs leave both main parties to form a new group | Question or event: seats move to "Others", more if standing is low |
| 29 Mar 2019 | The original exit day | `exit_month` |
| Apr 2019 | Climate protests; Parliament declares a climate emergency (May) | Question: a net zero target for 2050 |
| 23 May 2019 | European Parliament elections, if still a member | Situation: a protest party tops the poll; standing down |
| Aug 2019 | A prorogation of Parliament | Question, only after an extension: suspend Parliament to force exit day |
| 31 Oct 2019 | The second exit day | An extension's end |
| 12 Dec 2019 | Early general election | Question from mid-2019: call an early election (needs two thirds, or a short law) |

Existing 2025 questions that need a date or a change: the defence summit (NATO, July 2018 in
Brussels), small boats (crossings rose from late 2018), fuel protests (none in this period; off),
energy prices jump (the real one is in 2021 and 2022: section 6.2), the bank in trouble and the
gilt crisis (keep as chance), the steelworks (a real case in 2019).

### 6.2 Later (a later stage)

| Date | Event | In the game |
|---|---|---|
| 31 Jan 2020 | Exit with a deal, in history | Only if the game's Brexit is still open |
| Jan to Mar 2020 | A new virus abroad; then lockdown from 23 March | Warning two months ahead; then a question: lockdown and a job retention scheme (furlough as a lever), or keep open. Output falls by about a fifth in a quarter at worst (2020 Q2: −19%) |
| 31 Dec 2020 | End of transition | Trade barriers start, if a deal |
| Sep 2021 | Gas prices jump; energy suppliers fail | Warning, then the existing energy question resized |
| 24 Feb 2022 | Russia invades Ukraine | Question: sanctions and aid; energy prices rise further; inflation peaks above 10% |
| May 2022 | Next election due | The term's end |

The pandemic and the war fall inside the first term (the term runs to May 2022). Until they are
built, months after March 2020 play without them (open question 3).

### 6.3 The "shifted timing" tick

- A tick on the start screen: "Shifted timing". It sets a param, as pledges do.
- Each later shock has its own random stream. In the first month, with the tick on, each draws a
  shift once: the pandemic within four months either way, the gas price jump and the invasion
  within three. With the tick off, each comes in its real month.
- Brexit's dates are not shifted: they are set by law and by the player.
- Each shock is announced one or two months ahead by a warning situation with its size stated
  (the fair-chance rule). The draw is made at the start, so a look-ahead shows nothing new.

## 7. The 2025 scenario

Keep it selectable on the start screen, as its own model tree (`models/uk/`). The costs:

- Two generated trees. `tests/test_generated.py` runs the generators twice; its time roughly
  doubles (a few minutes).
- Two sets of goldens; `record_goldens.py --check` runs both.
- The client checks run on the 2025 scenario today. The 2017 scenarios need their own runs of the
  main ones (folds, politics, bill vote, start screen, tour election part). CI time grows by about
  a third.
- Every later feature must be built for both, or marked as 2017 only. Proposal: freeze the 2025
  scenario's content (no new questions or pledges for it); shared engine and client work still
  reaches it.
- Disk: the households file and politics CSVs double (a few MB).

Retiring it would save that, and lose a working, balanced game and its tests. Keep it.

## 8. Stages

Each about one agent-day. The first three give a playable 2017 term.

### S43.1 The 2017 economy and people (carried back)

Built:
- `calibrate.py` takes a per-year sources table; the people gate is lifted.
- Population from ONS mid-2017 (one fetch); life table 2015-17.
- Households: the 2024 records carried back (pay by average weekly earnings, pensions by the
  State Pension, weights raked to 2017 households by type, population and regional employment).
- Rules at 2017-18 values; one means test labelled "Means-tested benefits", scaled to 2017-18.
- Finances: Bank Rate 0.25%, gilt yield, mortgage stock and rate, the Bank's gilts.
- Policy settings at 2017 values (section 2); statistics' starting values from the 2017 series;
  `*_2024` names become `*_start`.
- `calendar_month` from `start_month`.
- Output: `models/uk2017/`, macro, people, industries, functions, emissions, trade, NHS, policies.

Checks:
- The base month is one twelfth of 2017 within 0.5% (the same checks as `tests/test_uk.py`,
  pointed at the new tree).
- `tests/test_generated.py` passes for both trees; `models/uk/` is byte for byte as before;
  `record_goldens.py --check` unchanged for 2025.
- A 30-month run with history's policy against outturn for 2018 and 2019, in the hindcast's bands.

Risky: the carried-back households give the wrong income tax and NI totals for 2017 (the
calibration scales the remainder; check the scale is within 10% of 1). The Bank Rate rule at a
negative neutral rate may cut at once to the floor.

### S43.2 The 2017 Parliament, the election night start, both sides

Built:
- `elections.py` and `voters.py` for 2017: 650 seats on 2010 boundaries, regions from the file,
  intercepts fitted to 2017 regional shares, age effects re-sized, positions for 2017.
- Real party names as bloc labels (both trees: confirm with open question 4); the Northern
  Ireland bloc as the DUP.
- `player_bloc` replaces the hard-coded `centre_left` in `politics.toml`, `party_base.py`,
  `cabinet.py`, `scandals.py`, `events.py`.
- The model starts at the 2015 Parliament; the first month is the election; `side_swing`.
- Two scenario files; the start screen shows the two sides. Next election May 2022.
- Start questions: the supply deal (each side).

Checks:
- The Conservative start reproduces the 2017 seats exactly; the Labour start makes Labour the
  largest party and the governing leader (Python tests on `polisim serve`).
- `client/tests/politics_check.gd` and `bill_vote.gd` on both 2017 scenarios; `start_screen.gd`.
- 2025 goldens unchanged after the `player_bloc` change.

Risky: the formation rule may pick partners by left-right position that do not match 2017 (for
example the Liberal Democrats before the DUP); a param that names the partner may be needed. The
2017 swing from 2015 is large in Scotland; proportional swing may mis-call seats there.

### S43.3 Brexit as a deck of dated questions (first playable)

Built:
- `tools/uk/brexit.py` writes the `brexit` mod: `exit_month`, `talks_stage`, `deal_place`,
  `brexit_stage`, the exit day situation with figures, and the seven talks questions (3.2) with
  stated figures.
- The deal vote as a simple count: governing seats with the partner, less rebels from party
  standing. (The wings come in S43.5.)
- Exit sets `trade_barrier_eu` by `deal_place` (phased), ends EU payments, lowers EU migration.
- About eight non-Brexit questions of 2017 to 2019 from 6.1, in the political register (below).
- A "Brexit" area on the board.

Checks:
- `tests/test_brexit.py`: each question opens in its month over 24 seeds; every answer moves what
  its text says (as `crates/core/tests/uk_dilemmas.rs` does); a term with random answers reaches
  an exit, an extension or no deal, never a dead end.
- `folds_check.gd` pictures on a 2017 scenario at 1366; the tour's election part on 2017.

Risky: too many questions in 2018 to 2019 with the S38 deck on top. The deck's `_room` rule must
count Brexit questions.

Writing: questions use the words of politics. "Your back benchers", "the whips count 290", "Leave
seats in the north", "our core vote", "most affected: pensioners in the South West". Short plain
sentences; no explaining how the game works.

### S43.4 The Brexit line and the real vote

Built:
- `brexit_line` lever with its cost and effects on standing, loyalty, Leave and Remain voters.
- Leave and Remain voters as two groups on the ring (membership by voter type: region totals
  from the Electoral Commission, age and income from published polls).
- The deal vote counted by bloc and place with tolerances (3.3); the whip count on the sheet;
  the answers to buy votes; partner confidence and the backstop.
- The extension question and its branches.

Checks:
- Tests: a deal at 2.5 with history's seats and standing loses by a margin near the real 230 in
  January 2019; a deal moved toward one end gains that end and loses the other; partner below the
  line leaves government.
- `politics_check`, `bill_vote` on 2017; pictures of the vote sheet.

Risky: the vote may feel fixed (always lost). Measure that at least two routes win it.

### S43.5 Wings and casts

Built:
- Three wings per party (4.2), chosen on a sheet after the election, set as a param.
- Rebels from the other wings (three entries per lever), base groups, pledges offered, cabinet mix.
- Two invented casts with a Brexit Secretary post, each minister with a Brexit side; the name check
  (section 5).

Checks:
- `tests/test_party_base.py` extended: each wing's places, rebels and base; the name test.
- `cabinet` and `party` client checks on 2017; a cold reader names their wing's aim from pictures.

Risky: three wings times two sides make six games to balance. Keep each wing's effects to a few
stated numbers.

### S43.6 Brexit's economics

Built: `brexit_uncertainty` on investment, `sterling` in consumer prices, EU migration, the EU
payments line and the settlement, phased barriers by line.

Checks: tests that a no-deal exit, a free trade deal and a close partnership sit within the
published ranges of 3.4 after ten and fifteen years; an exit with history's choices keeps 2018 to
2019 GDP, inflation and investment within the hindcast's bands.

Risky: the model has no exchange rate in its trade block; the pound moves only prices. Say so on
nothing the player reads; note it in `models/uk2017/README.md`.

### S43.7 The 2017 data proper

Built: households rebuilt from the 2017 ONS tables (ASHE 2017, families and households 2017,
mid-2017 population); input-output tables 2017; PESA 2018; emissions 2017; trade by partner 2017
(Pink Book 2018); jobs 2017; segments from "Britain's Choice"; the hand-set group shares for 2017.
Replaces S43.1's carried-back stand-ins.

Checks: `HOUSEHOLDS.md` for 2017 with every target met within 0.1%; the base month as before;
goldens re-recorded on purpose.

Risky: some 2017 files may have moved or changed format on the publishers' sites; the fetch may
need new readers.

### S43.8 The rest of 2017 to 2019

Built: the remaining questions of 6.1; the 2025 questions dated or turned off for 2017; the
early election question; pledges for 2017 re-measured; balance with `strategies.py` (do nothing,
hard exit, soft exit, a second vote).

Checks: `tests/test_events.py` pacing on 2017 (questions about one month in three, no quiet run
over six, never three in a month); the balance report for 2017.

Risky: Brexit plus the deck may feel crowded. The pace rule must hold.

### S43.9 Later shocks and shifted timing

Put off on 2026-12-19 at the owner's word: the large crises come later. The 2017 game is built
out to 2019 first. S43.10 comes next. The work already done is kept as a skeleton, switched off
("S43.9, as built").

Built: the pandemic (warning, lockdown question, a job retention lever, output and services hit),
the end of transition, the gas price jump, the invasion and energy; the shifted timing tick.

Checks: tests that each shock comes in its month (tick off) or within its window (tick on) over
many seeds, with its warning first; output in 2020 within the hindcast's range for 2020 when the
historical answer is given.

Risky: the model has no furlough and no pandemic (README, Known weaknesses). The job retention
lever is new modelling.

### S43.10 A whole term, read cold

Built: a played term on each side with the tour driver; fixes from what it shows.

Checks: the S37 and S40 play-through method; cold readers.

## S43.1, as built

### What was built

- `models/uk2017/`: the whole model with base year 2017, written by the same generators as
  `models/uk`. A plain scenario (`scenarios/base.toml`, seed 2017, no play table) and its golden
  (`golden/base.hashes.csv`, 24 months). A short `README.md`.
- `tools/uk/years/2017.toml`: what differs in 2017. A few assumptions (mortgage stock, the gilt
  yield presets) and edits to the written files. Each edit's old text must occur once, or the
  generator stops. There is no such file for 2024, so `models/uk/` is byte for byte as before.
- `calibrate.py`: `--base-year 2017` writes the people blocks for 2017 (the gate is lifted for
  years with their own population and households). It reads the year's table and applies its
  edits. The mods (cabinet, party, events) are written for 2024 only.
- `population.py --year 2017`: mid-2017 people, births, deaths and migration from ONS's
  detailed series 2011 to 2024 (one download), and the life table 2015-17. Its mid-2024 column
  matches the committed 2024 population in all 2,184 cells.
- `regions.py --year 2017`: people in work by region from the Annual Population Survey, 2017.
- `households.py --targets 2017` and `--carry-back 2017`: 2017's household targets, and the 2024
  records carried back (pay by average weekly earnings 505/694, pensions by the new State
  Pension 159.55/221.20, weights raked from 2024's in 5 steps; largest target error 0.033%).
- `make_rules.py --year 2017`: one table of rules per year. 2017-18's personal allowance,
  bands, Scottish rates, National Insurance, Child Benefit and Universal Credit amounts.
- `nhs.py`: the waiting list record up to the base year.
- `hindcast.py --from-2017`: 30 months from July 2017 with history's policy, compared with 2018
  and 2019.
- Tests: `tests/test_uk2017.py` (13 tests, about 3 seconds), run with `test_uk` in
  `tools/run_tests.py`. `tests/test_generated.py` now regenerates the 2017 rules, households and
  tree and checks they match.

### How it differs from the plan, and why

- The `*_2024` names were kept. Renaming them to `*_start` would change the 2024 tree's files
  and goldens. In the 2017 tree they hold the 2017 values.
- `calendar_month` and `start_month` are added in the 2017 tree only, for the same reason. The
  base month is July 2017.
- The means test is labelled "Means-tested benefits" at Universal Credit's 2017-18 amounts. It
  is not scaled to the legacy benefits' spending. The benefits bill carries the remainder, as in
  2024.
- Politics is a stand-in: the 2024 Parliament and voters, refitted on the 2017 households.
  S43.2 replaces it. Pledges, dilemmas, scandals, beliefs and group laws are 2025's.
- The Bank Rate rule's neutral rate solves to about 0.1%, not a negative rate. The model's
  first-month inflation is 2.0%, near the goal, so the neutral rate is close to Bank Rate.

### Measured

The base month against 2017, £ million a year: GDP 2,102,408 (published 2,102,410), income
tax 189,372 (189,372), National Insurance 130,449 (130,449), receipts 779,817 (779,818),
borrowing 56,172 (56,174). Every macro total is within 0.01%. Unemployment 4.40% (4.4%).
Population 65,964,292. Households 27.23 million.

Calibration: the National Insurance scale is 0.920 (0.982 for 2024). The rate on other income
is 0.106 (0.100 for 2024). The households' own income tax is 76% of the published total.

Bank Rate over the first 24 months, %: 0.25 0.24 0.21 0.19 0.18 0.17 0.15 0.15 0.14 0.13 0.13
0.12 0.12 0.12 0.11 0.11 0.11 0.11 0.11 0.11 0.10 0.10 0.10 0.10. There is no cut at once. It
reaches the floor in month 21. In fact it rose to 0.5% and then 0.75%.

History's policy from 2017:

| Year | GDP error | Borrowing % GDP, model / outturn | Unemployment %, model / outturn | Debt % GDP, model / outturn |
|---|---:|---|---|---|
| 2018 | -0.3% | 2.4 / 2.4 | 4.5 / 4.1 | 84 / 83 |
| 2019 | -0.8% | 2.3 / 2.2 | 4.5 / 3.8 | 84 / 81 |

All inside the bands (GDP 5%, borrowing 2 points, unemployment 1.5 points).

### Carried back

The household records, the input-output tables, trade shares, the split of spending by
function, emissions, jobs by industry, segments and group shares, politics, and a few policy
settings (the electric car grant, childcare, winter fuel, strike and trade union law, onshore
wind). Many starting values in `tools/uk/years/2017.toml` are marked "remembered" and are not
yet checked against the publisher. S43.7 replaces the carried-back data.

### Verified

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (366, 1 skipped),
9 goldens the same, the client built, 40 client checks. `perf_check` failed once in the full run
and passed twice alone; this stage changes nothing in the client.

## S43.2, as built

### What was built

- `tools/uk/elections.py --year 2017`: the 2015 and 2017 results by constituency, from the House
  of Commons Library's files (`ge2015`, `ge2017` and their party totals, in `sources.toml`).
  Each party's votes and seats are checked against the published totals. It writes
  `models/uk2017/data/elections/ge2015.csv`, `ge2017.csv` and `ELECTIONS.md`. In Northern Ireland
  only the DUP is its own bloc; Sinn Féin is marked, as its seats are not taken.
- `tools/uk/voters.py`, for 2017: real party names as the blocs' labels, 2017 positions, steeper
  age effects, intercepts fitted to the 2017 shares by region, and the 2015 seats as the House at
  the start. The 2017 edits (`EDITS_2017`) add:
  - `player_bloc` in place of `centre_left` wherever the player's party is meant;
  - `side_swing`, utility added to Labour and taken from the Conservatives with every voter;
  - `campaign_polls`: the opening election counts the base month's polls;
  - `tenure_before`: a new government's time in office starts at nought, and the old one's
    fitted years stop counting against the party that held them;
  - `partner_first` and `partner_second`: the parties that support the player's when it is the
    largest. Without the player leading, formation is as before (largest, then nearest);
  - Sinn Féin's seats left out of the count: 643 sit, 322 is a working majority.
- `tools/uk/scandals.py`, `cabinet.py`, `party_base.py`: the player's party is `player_bloc` in
  2017. The scandals name real parties; any party but UKIP can be a partner. The party's base for
  2017 is the base of whichever side is played; the leadership question's words fit either side.
  The start of "approval since the start" is taken again in the new government's first month.
- `tools/uk/calibrate.py`: writes the cabinet and the party mods for 2017 (not the deck of extra
  questions), applies the year's edits before the beliefs are written, and sets `start_month` to
  May.
- `models/uk2017/scenarios/2017_conservative.toml` (the 2025 board, written once from
  `2025.toml`) and `2017_labour.toml` (`[play] from` the Conservative one). No pledges; the
  cabinet and the party on; `own_bloc` names the player's party for election night.
- Client: election night names the scenario's `own_bloc` party, so a game that starts out of
  office shows its own party. `tests/look.gd --choose=N` picks a scenario on the start screen.
- Checks: `tests/test_uk2017_politics.py` (8 tests through `polisim serve`); in
  `tools/check_client.py`, `start_screen` on each side (`--start=TITLE`), `politics_check
  --expect=elected` and `bill_vote --bill=...` on each side, and the main `start_screen` check now
  expects three scenarios in a list; goldens `models/uk2017/golden/2017_conservative` and
  `2017_labour` (24 months each); `test_generated` now holds the 2017 cabinet and party too.

### How it differs from the plan, and why

- Real party names are in the 2017 tree only. The 2025 tree keeps its bloc names, so its files
  and goldens are unchanged.
- The election is in the second month, not the first: the client's first month is the run's
  step 0, May 2017. Election night is June 2017.
- The Labour swing is 0.05 of utility with every voter, not about 2.5 points by proportional
  swing. It moves the vote 1.8 points from the Conservatives to Labour. 0.04 left the two level
  (292 to 291) and 0.07 made the SNP's support unneeded.
- The formation rule needed a param naming the partners, as the plan feared: by position alone
  Labour, nearest the SNP, would govern with the SNP only, and the Liberal Democrats would stay
  out. Labour takes the Liberal Democrats first, then the SNP.
- No start questions (the supply deal). The deck of extra questions (`events.py`) stays off for
  2017. Pledges are offered by neither side, as the election comes before a term's aims.
- The opening polls are held for the election month (`campaign_polls`). Without it the month's
  own changes moved one or two seats and the result was not exact.

### Measured

The opening election, at the second month (`polisim serve`, the same every game):

| Party | Real 2017 seats | Conservative side | Labour side | Real 2017 vote | Conservative side | Labour side |
|---|---:|---:|---:|---:|---:|---:|
| Labour | 262 | 262 | 300 | 39.99% | 40.16% | 41.94% |
| Conservative | 317 | 317 | 284 | 42.33% | 42.18% | 40.41% |
| Liberal Democrats | 12 | 12 | 15 | 7.37% | 7.39% | 7.39% |
| UKIP | 0 | 0 | 0 | 1.84% | 1.84% | 1.84% |
| Green | 1 | 1 | 1 | 1.61% | 1.62% | 1.61% |
| SNP | 35 | 35 | 28 | 3.04% | 2.97% | 2.96% |
| Plaid Cymru | 4 | 4 | 3 | 0.51% | 0.49% | 0.48% |
| DUP | 10 | 10 | 10 | 0.91% | 0.93% | 0.93% |
| Others | 9 (Sinn Féin 7) | 2 | 2 | 2.41% | 2.44% | 2.43% |

Votes are shares of the valid vote in the United Kingdom; the Conservatives' real share leaves out
their few votes in Northern Ireland, which count as "Others" (42.34% with them). Turnout 68.8%
(real 68.8%).

- Conservative side: the Conservatives and the DUP, 327 of 643, a majority of 11.
- Labour side: Labour, the Liberal Democrats and the SNP, 343 of 643, a majority of 43.
- Polls hold after the election: Labour 41.9% to 41.6% over eight months on its side, the
  Conservatives 42.2% to 42.0% on theirs.
- Bills: a Conservative cut in the basic rate to 19% passes 327 to 316 with the DUP. A Labour rise
  to 21% passes 332 to 311 with the SNP, Plaid Cymru and the Green; the Liberal Democrats vote
  against it.

### What is left

- The supply deal as a start question, for each side.
- The deck of extra questions for 2017 (S43.5), and wings (S43.5).
- Brexit (S43.3 on).
- Parliament and election night call a supply arrangement a "Coalition".
- `models/uk/data/MANIFEST.toml` does not yet list the two new party-total datasets; it is
  written by `pipeline.py extract` from the full download cache, which is not here.
- The 2017 dilemmas are still 2025's (with their dates), as in S43.1.

### Verified

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (374, 1 skipped),
11 goldens the same, the client built, 46 client checks. The six new client checks take about
12 seconds and the new Python tests under one. `models/uk` is byte for byte as before (its
intercepts differ from a fresh run by at most 1.3e-15, as before this stage).

### Verified (S43.2)

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (374, 1 skipped),
11 goldens the same, the client built, 46 client checks.

## S43.3, as built

### What was built

- `tools/uk/brexit.py` writes `models/uk2017/brexit/mod.toml` and `brexit.toml`;
  `tools/uk/calibrate.py` runs it for 2017. The mod's id is `events`, so the client reads its
  questions, stated figures and outcomes as it reads the 2025 deck. The 2017 scenarios load it with
  `[play.events] mod = "../brexit"`; the 2025 deck is not in the 2017 games.
- The state: `events_exit_month`, `events_talks_stage`, `events_deal_place` (0 in the single market
  and customs union, 4 no deal) and `events_brexit_stage` (0 a member, 1 left with a deal, 2 left
  with no deal, 4 stayed), with a few small states for the Commons' timetable: the next vote, the
  defeats, an election called, a referendum called.
- The situation "Exit day" is on from the first month while the country is a member. Its card
  shows exit day, the months to go and the majority the deal would have now. Three more situations
  mark the endings: left with a deal, left with no deal, Brexit stopped.
- A "Brexit" area on the board: months to exit day, the majority for the deal, barriers to EU
  trade.
- The questions, in deck order (month is the first month the question can be put):

| Question | Month | Answers |
|---|---|---|
| Brexit talks: the order of business | July 2017 | Accept the EU's order; Insist on trade talks now |
| Unsafe cladding | August 2017 | Pay for social housing blocks; Make the owners pay; Wait for the public inquiry |
| The wait for Universal Credit | October 2017 | Pause the rollout; Cut the wait by a week; Hold course |
| Brexit talks: money, citizens and the border | December 2017 | Agree all three; Agree the money, not the guarantee; Refuse to pay |
| A contractor collapses | January 2018 | Pay to keep its contracts running; Bring its services in house; Let other firms bid for the work |
| Brexit talks: a transition | February 2018 | Accept the transition; Ask for a shorter one; No transition |
| A nerve agent attack | March 2018 | Expel diplomats and impose sanctions; Act with allies, step by step; Wait for proof |
| The NHS at 70 | May 2018 | 3.4% a year for five years; 2% a year; No new settlement |
| A third runway at Heathrow | June 2018 | Back it; Delay for more study; Drop it |
| Brexit talks: the plan for the future | July 2018 | Stay close to EU rules on goods; Ask for a free trade deal; Keep the plan vague |
| The Budget: an end to austerity? | October 2018 | Spend more on services; Cut taxes for middle earners; Keep it to cut borrowing |
| Brexit talks: the final text | November 2018 | Sign it; Reopen the talks; Sign it, and promise MPs a say on the future |
| The Commons votes on the deal | when the vote is due (January 2019 at the earliest) | Put it to the vote; Buy your partners' votes; Promise MPs a vote on the next stage; Delay the vote |
| Brexit: no deal ratified | the month after a lost vote | Vote again; Ask for more time; Call an election; Leave with no deal; Second referendum |
| Brexit: exit day is close | the month before exit day, no deal ratified, no vote lost | Put it to a vote; Ask for more time; Call an election; Leave with no deal |
| Brexit: talks on the future | four months after leaving with a deal | A close deal, on EU rules; A basic free trade deal; Walk away at the end of 2020 |
| After no deal: talks to repair trade | three months after leaving with no deal | Pay and seek a basic deal; Small deals on flights and haulage; Trade on world rules |
| Brexit: the end of the transition | June 2020, with a transition | Extend it by a year; End it in December |
| The party conference | each September, outside the talks | A speech to the members; A speech to the country |
| A net zero target | May 2019 | Put net zero by 2050 into law; A goal, not a law; Keep the present target |

- Every Brexit sheet states its figures: party standing, political capital, the majority for the
  deal (in seats), exit day moves, the chance the government falls, the chance Brexit is stopped,
  and barriers to EU trade in the end. The vote gives exactly the majority stated.
- The 2019 election comes from the situation. While a lost vote stands, the answers that carry on
  run a stated chance the Commons votes the government down (no chance in the year after an
  election, more for each defeat), and the player can call one. A government that passes its deal
  runs to 2022.
- In the 2017 games Parliament, election night and the approval words call the governing side
  with a supply partner "Government side" ("Government, with the support of the DUP").
  The 2025 games still say "Coalition".
- The month's report gives the vote ("Deal passed +12"), exit day when it moves and a second
  referendum when one is called.
- Checks: `tests/test_brexit.py` (8 tests, 16 seeds a side), `client/tests/brexit_check.gd` (both
  sides in `tools/check_client.py`), and the generated files in `tests/test_generated.py`.

### How it differs from the plan, and why

- The mod is named `brexit` on disk and `events` inside, so the client needs no second deck.
- The turn after a lost vote is two questions: "no deal ratified" (after a lost vote, with the
  referendum) and "exit day is close" (no vote lost, without it). One question let a referendum
  come with no vote lost.
- There is no `brexit_line` lever yet (S43.4). The party's line is fixed: 2.5 for the
  Conservatives, 1 for Labour.
- Exit raises the EU trade barrier through the partner barrier (`partner_barrier`), phased in.
- Asking for more time moves exit day; delaying the vote does not.
- `events_force` (a check-only parameter) can put any question again, so the client check can try
  every answer from one save. Questions put by their dates still come once.
- The Labour client check covers the eleven Brexit questions; the others are the same sheets as on
  the Conservative side.
- The picture of a stopped Brexit was taken with `--params=events_remain_odds_lab=1`.
- `politics_check` and `bill_vote` on 2017 now meet the first round of talks waiting in July 2017.
  The first lets a question wait; the second answers it before the bill's month and counts the
  bill's own change.

### Measured

48 games a side, random answers, May 2017 to May 2022 (`final.py` in the scratchpad).

| | Conservative | Labour |
|---|---|---|
| End of term: left with a deal | 24 | 22 |
| End of term: left with no deal | 24 | 25 |
| End of term: Brexit stopped | 0 | 1 |
| March 2019: deal ratified / extended / no deal | 16 / 29 / 3 | 19 / 22 / 7 |
| Deal passed (first pass, mean month) | 24 (21.5) | 24 (21.0) |
| A vote lost | 24 | 22 |
| An early election after a lost vote | 21 | 15 |
| A second referendum held | 2 | 2 |
| Out of office at the end | 7 | 17 |

Early elections by month: Conservative March 2019 15, April 6, May 4, June 2, August 1,
September 3; Labour March 2019 12, April 4, May 2, June 1, September 1.

Pace (mean per term): Conservative 33.2 questions (25 to 39), Labour 30.1 (24 to 37), with the
cabinet's and the party's questions. No month has three questions. Months with none, one and two:
31.0, 24.7 and 4.3 (Conservative); 33.4, 23.2 and 3.5 (Labour). The longest quiet run while
governing: mean 5.9 months, at most 11 (Conservative); mean 5.5, at most 11 (Labour).

| Questions per year | 2017 | 2018 | 2019 | 2020 | 2021 | 2022 |
|---|---|---|---|---|---|---|
| Conservative | 5.3 | 8.5 | 9.5 | 4.3 | 4.5 | 1.1 |
| Labour | 5.1 | 7.9 | 8.7 | 3.1 | 4.3 | 1.0 |

Set plays (4 seeds each): a Conservative who keeps the party's line passes the deal in January
2019 by 2 to 4; one who runs a hard line leaves with no deal. A Labour government with a soft
line passes by about 7. A Labour referendum after a lost vote stopped Brexit in 2 of 4 games.

### What is left

- S43.4 (the Brexit line, Leave and Remain voters, the vote by bloc), S43.5 (wings), S43.6
  (Brexit's economics).
- The month's report says a referendum is called; it does not yet give its result as a line.
- The 2017 strip shows a load warning from before this stage (the map path and the pledges).

### Verified (S43.3)

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (382, 1 skipped),
11 goldens the same (2017's not re-recorded), the client built, 48 client checks. The new checks
add about 155 seconds of Python (`test_brexit`, a group of its own) and about 136 seconds of
client checks. `models/uk` and its goldens are unchanged.

## Verified (S43.3)

Run on the tree with the S44 arrows merged in, 2026-12-18:

- `cargo fmt` and `cargo clippy` are clean. The Rust tests pass.
- The Python tests pass (382, 1 skipped). `test_brexit` has 8 tests.
- All 11 goldens are the same.
- All 48 client checks pass, with `brexit_check` for both sides.
- The question sheets, the vote report and the endings were looked at in pictures.

## S43.4, as built

### What was built

- The Brexit aim, `brexit_line`: a policy of the 2017 model with five levels, from the single
  market and customs union (0) to ready to leave with no deal (4). `tools/uk/brexit.py` holds it
  (`LINE`) and `tools/uk/calibrate.py` adds it to `models/uk2017/policies.toml`. The
  Conservatives start at 3, Labour at 1 (`[levers]` in its scenario). Changing it is a bill: 5
  political capital plus 7.5 a step, and the Commons votes on it. While the talks run the text
  moves 0.05 a month toward it. Each step toward no deal adds 0.1 to Leave voters' standing of
  the government and takes 0.1 from Remain voters', from July 2017 on (June's election result is
  fixed). It sits in the board's Brexit area. The plan for the future (July 2018) is no longer a
  question: the aim does its work.
- Leave and Remain voters: two groups, `leave` and `remain`, under "The referendum" on the ring
  (`tools/uk/voters.py`, 2017 only, after the 2024 groups so none moves). Membership is the share
  of a voter type's adults who voted each way in 2016: turnout by age scaled to each region's
  turnout, and a Leave share by age and income with each region's level solved to the Electoral
  Commission's result. Two icons, `group-leave.svg` and `group-remain.svg`.
- The vote on the deal is the whips' count over a dimension `events_whip`: three wings of each
  main party and each other party, each with seats and a place on the line. A wing backs the deal
  in full while the text is within its room of its place, and a share between (models/uk2017/
  README.md has the figures). The sheet's majority is the sum, and the vote gives exactly that.
- `client/scripts/whip_count.gd` draws the count: totals and majority, then a row a wing with its
  colour, name, a bar and "80–0". It is on the sheets of the vote and of the final text, and under
  the exit clock's figures.
- Fixes: the majority is shown only from the first round of the talks (`events_whip_counted`, a
  fourth element on a `situation_figures` row); before then it was a count with nobody for the
  deal (−123, −643). The deal vote is no longer put in the month of exit day. The month's report
  gives a second referendum's result ("Second referendum: Leave 54.1%").
- Balance: "Reopen the talks" gives 4 of party standing (it was beaten where the text already sat
  on the aim); "A close deal, on EU rules" costs 8 capital (it beat walking away for Labour). After
  a lost vote, "Vote again" and "Ask for more time" run a 50% and 60% chance of a confidence vote
  lost (45%, 55%).
- Tests: `tests/test_brexit.py` has 13 (five new): the vote is the whips' count on 32 games; the
  count is shown only from the talks; the aim costs what its bill states, moves the text and splits
  Leave from Remain; Leave and Remain match 2016 (each region within 0.1 points, the country
  within 0.5, turnout within 1); a referendum's share agrees with its result.
  `client/tests/brexit_check.gd` checks the count on the clock's card and the vote's sheet row by
  row against the model, and that it sums to the majority shown.

### How it differs from the plan, and why

- The aim is a lever of the base 2017 model: a scenario's `[levers]` are checked against the model
  without mods.
- No partner confidence (a partner leaving below its line) and no backstop question yet.
- The party's standing and loyalty do not move with the aim; its cost is capital, the vote and
  Leave and Remain voters.
- The test "a lost vote brings an early election in most terms" now counts an election in the
  month of the lost vote (the government fell on the turn that put it).
- `tools/check_client.py` still names `future_plan` for the Labour check; the name matches no
  question and is skipped.

### Measured

48 games a side, random answers, the aim left at the start (`final.py` in the scratchpad).

| | Conservative | Labour |
|---|---|---|
| End of term: deal / no deal / stopped | 33 / 14 / 1 | 29 / 19 / 0 |
| March 2019: deal / extension / no deal | 25 / 17 / 6 | 21 / 18 / 9 |
| First vote passed | 25 of 43 | 24 of 39 |
| First vote margin: mean (range) | −8 (−97 to +57) | +11 (−153 to +107) |
| A vote lost / an early election after it | 18 / 12 | 15 / 9 |
| Out of office at the end | 4 | 10 |

Early elections by month: Conservative March 2019 10, April 3, May, June, July 1 each; Labour
March 2019 9, May 2. With the aim set at random in August 2017 the first vote passes 14 of 43
(Conservative) and 17 of 39 (Labour), from −233 to +87: the aim matters.

Pace: 31.8 questions a term (23 to 39) Conservative, 29.6 (25 to 34) Labour; no month has three.

| Questions per year | 2017 | 2018 | 2019 | 2020 | 2021 | 2022 |
|---|---|---|---|---|---|---|
| Conservative | 5.3 | 7.4 | 9.3 | 4.0 | 4.8 | 1.0 |
| Labour | 5.1 | 7.1 | 8.5 | 3.5 | 4.4 | 1.1 |

Leave and Remain: Leave 51.7% of votes (51.9% in fact), 37.3% of adults; Remain 34.8%; turnout
72.2%. Leave by age band: 28.9%, 35.8%, 50.5%, 56.3%, 63.6%.

### What is left

- Partner confidence and the backstop; S43.5 (wings), S43.6 (Brexit's economics).
- The 2017 load warning (the map path and the pledges) did not show in this stage's checks.

### Verified (S43.4)

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (387, 1
skipped), the goldens the same after re-recording 2017's three (the 2017 model changed;
`models/uk` and its goldens did not), the client built, 48 client checks.

## Verified (S43.4)

Run on 2026-12-19:

- `cargo fmt` and `cargo clippy` are clean. The Rust tests pass.
- The Python tests pass (387, 1 skipped).
- All 11 goldens are the same. The three for 2017 were recorded again in this stage.
- All 48 client checks pass, with `brexit_check` for both sides.
- The deal-vote sheet with the whips' count was looked at in a picture.
- The test for an early election now counts one held in the month of the lost vote.

## S43.5, as built

### What was built

- Wings. Each side is played from one of its party's three wings, and each wing is a scenario
  file: `2017_conservative.toml` is the Mainstream and `2017_labour.toml` the Moderates; four new
  files (`2017_conservative_one_nation`, `_brexiteers`, `2017_labour_left`, `_heartland`) take
  their `[play]` from the Conservative file and set `[params] player_wing` (0 to 2) and
  `[levers] brexit_line`. `tools/uk/brexit.py` `WINGS` holds each wing's figures.
- What a wing changes, in figures:

| Wing | MPs | Start aim | Core vote added | Trust (wing rows) | Referendum odds |
|---|---|---|---|---|---|
| One Nation | 25% | 2 close partnership | Remain voters | 85 / 70 / 55 | 6% |
| Mainstream | 50% | 3 free trade deal | Pensioners | 70 / 85 / 70 | 3% |
| Brexiteers | 25% | 4 no deal | Leave voters | 55 / 70 / 85 | 1% |
| Socialist left | 15% | 1 customs union | The young | 85 / 55 / 70 | 12% |
| Moderates | 70% | 0 single market | Remain voters | 55 / 85 / 70 | 25% |
| Heartland | 15% | 2 close partnership | Leave voters | 70 / 70 / 85 | 6% |

  Trust is the party's standing plus or minus 15 for each wing (`events_whip_standing`) and goes
  into that wing's room in the whips' count. The party's standing for the turning answers (accept
  or insist, the money, the transition, more time, no deal, a referendum, the end of the
  transition, the future deal) goes by wing: no deal gives the Brexiteers +14 and One Nation −20.
- Start screen: a side is one item in the list; under it a table of its three wings (wing, MPs,
  Brexit aim, core vote with its pictogram, how far each wing trusts you, marked good or bad
  against the middle figure). A row is chosen as a radio button. The bridge passes `[play.wing]`.
- Casts: `models/uk2017/cabinet_conservative/` and `cabinet_labour/` (tools/uk/cabinet.py
  `CASTS`): 15 invented ministers a side, five a wing, eight posts with a Brexit Secretary. Your
  own wing holds four posts at the start, the far wing one (`HOLDERS`). A minister of another
  wing starts 15 lower in loyalty, and loses 8 a step the aim sits more than one step from their
  wing's place. The cabinet sheet shows each minister's wing under their side.
- Names: first names common for people born 1950 to 1985 with common British surnames. Checked
  by hand, from memory, against the MPs of 1997 to 2024, peers and well-known figures; first picks
  that came close (Ellison, Whitfield, Atherton, Beresford, Holloway, Penrose, Merriman,
  Ainsworth and others) were dropped and their surnames put on `cabinet.STOP`.
  `tests/test_wings.py` holds that no surname is on STOP and no name is the 2025 cast's.
- Sheets fit at 1366x768. Why brexit_check passed: a headless window stays 64 px square until
  the first frames, so sheets took their width from their contents (842 px, not 1040) and the
  check only asked that the card stay inside the window, which the scroll ensured. Now the window
  is set to 1366x768 after the first frames and the check fails when a sheet scrolls. Six Brexit
  sheets scrolled. Fixes: a question's plate is left out when the sheet would scroll with it
  (`sheet.gd`); shorter answer words; column heads "Government falls" and "Brexit stopped"; the
  vote's answer "Promise MPs a say" (its button had widened the card to 1220); the whips' count
  in a line a party; seven back benchers fit on the cabinet's bench.

### How it differs from the plan, and why

- A wing is a scenario file, not a choice inside one: a scenario's `[params]` are checked
  against the model without mods, so `player_wing` is a parameter of the base 2017 model.
- `party_spread` is 0 in 2017 so the trust figures on the start screen are exact.
- A second referendum's odds for Labour's Moderates are 25% (Labour's were 30%): with the wings'
  trust more referendums are called, and test_brexit holds Brexit stopped in at most 2 of 32 terms.
- The Brexit Secretary prices the aim's bill like any minister: test_brexit now multiplies the
  stated cost by that post's factor.
- No wing is best on every count by design of trade-offs, not of results: the Socialist left
  is best only on what it can lose at worst (−16 party standing on any crossroads answer).

### Measured

16 games a wing (seeds 1000 to 1015), every question answered at random, 60 months
(`scratchpad/s43/survey5.py`).

| Wing | Deal / no deal / stopped | First vote passed | First vote mean | In office | Standing | Support | Questions a term |
|---|---|---|---|---|---|---|---|
| One Nation | 3 / 12 / 1 | 0 of 15 | −79 | 13 | 69.5 | 47.6% | 32.1 |
| Mainstream | 11 / 4 / 1 | 8 of 15 | −14 | 13 | 59.8 | 41.4% | 30.6 |
| Brexiteers | 4 / 12 / 0 | 0 of 15 | −90 | 12 | 61.6 | 42.7% | 31.8 |
| Socialist left | 10 / 6 / 0 | 6 of 13 | −34 | 13 | 49.7 | 46.0% | 29.9 |
| Moderates | 9 / 6 / 1 | 6 of 13 | −3 | 13 | 55.1 | 45.8% | 29.7 |
| Heartland | 11 / 5 / 0 | 7 of 13 | −11 | 14 | 57.7 | 46.7% | 29.6 |

No question was added; questions a term stay 29.6 to 32.1. Each wing reaches each ending on a
directed route (deal put when the count is for it, or the hard or referendum answer at each
crossroads); the seeds are in `tests/test_wings.py` (the Brexiteers' second referendum, at 1%,
first wins on seed 781).

### What is left

- The cabinet's wing is a caption; a reshuffle does not yet weigh wings in its price.
- S43.6 (Brexit's economics).

### Verified (S43.5)

2026-12-19, here: `cargo fmt` and `clippy` clean, `cargo test` passes; `tools/run_tests.py -j 2`
392 tests (1 skipped), `test_wings` 42 s in its own group (the run's wall time is set by
`test_deck_balance`); the goldens the same, with four new 2017 files and `2017_labour` recorded
again (its aim now starts at 0), `models/uk` unchanged; the client built; 54 client checks pass
(four new start-screen runs, about 7 s), with `brexit_check` for both sides now failing any sheet
that scrolls.

## Verified (S43.5)

Run on 2026-12-19:

- `cargo fmt` and `cargo clippy` are clean. The Rust tests pass.
- The Python tests pass (392, 1 skipped).
- All 15 goldens are the same. Four new 2017 goldens were recorded and `2017_labour` was recorded again.
- All 52 client checks pass.
- The start screen with the wing table was looked at in a picture.
- With random answers the One Nation and Brexiteer wings lost every first deal vote in 15 games. S43.10 reads this again.

## S43.6, as built

### What was built

- Brexit's economics through the model's own channels (`tools/uk/brexit.py`, the "what leaving
  does" section; the mod is regenerated):
  - Barriers to EU trade (`events_barrier`): 2.5% at the line's 0 to 10% with no deal, phased in
    over three years after the transition or one year after no deal. They cut exports to the EU
    by 2.5 times the barrier and imports from it by 1.5 times, add to import prices, and lower
    productivity by up to 10% (12% with no deal). The old `partner_barrier` patch is gone:
    barriers no longer raise customs revenue.
  - Uncertainty (`events_uncertainty`, 0 to 1): it rises as exit day nears with nothing ratified,
    with a harder aim and after lost votes; a deal settles most of it, no deal keeps it high and
    lets it fall 3 points a month. Business investment is 15% lower at full uncertainty.
  - The pound (`sterling`, new in prices.toml): it falls 10% at full uncertainty, up to 6% with a
    harder deal, and 6% more with no deal. A quarter of its fall reaches consumer prices over
    about a year, and it lifts exports. It moves prices and exports only.
  - EU payments: £750m a month stop at exit (half still paid at the line's 0). A deal pays the
    settlement after the transition, £200m a month for eight years; with the payments during
    the transition the bill is about £35bn.
  - Migration: free movement ends with a deal past the line's 0 or with no deal; EU net
    migration falls 80,000 a year and the labour force with it.
  - `events_force_ending` and `events_force_place` force an ending at exit day for the tests.
- Each Brexit question's sheet has two stated columns, "GDP in the end" and "Prices in the end"
  (`brexit.ECONOMY`, read at the place the answer leaves the text, with no deal's figure after
  no deal and the referendum's odds taken off). The client adds the kinds `gdp` and `prices`.
  A sheet with more than five columns is a column wider for each more, up to 24 px from the
  window's edges; at 1366 the crossroads leaves out prices. The Brexit aim's card shows a
  change of aim in its "In a year" as before: aim 0 against 3 gives growth +0.14 points,
  unemployment −0.23 points and the budget +£2.7bn in a year.
- The 2017 calibration (`tools/uk/years/2017.toml`): the pound's fall of 2016 still in prices
  (`sterling_wedge`: 0.9 points still to come, over three months) and exports
  (`sterling_export_lift`: 3% over a year); productivity growth 0.5% a year (ONS output per hour,
  2017 to 2019); world demand 4.5% a year (IMF WEO April 2019: world trade +5.4% in 2017, +3.8% in
  2018).

### Measured

Each ending forced on the Conservative game against Brexit stopped at exit day, months 168 to 179
(prices at month 179):

| Ending | GDP | Prices | Investment | Exports | Borrowing |
|---|---|---|---|---|---|
| Deal at 0 | −1.2% | +0.4% | −2.3% | −4.2% | +£21bn |
| Deal at 1 | −2.8% | +1.3% | −5.1% | −7.3% | +£37bn |
| Deal at 2 | −3.6% | +1.6% | −7.2% | −10.3% | +£58bn |
| Deal at 3 | −4.4% | +2.0% | −9.1% | −13.3% | +£80bn |
| Deal at 4 | −5.2% | +2.3% | −11.0% | −16.2% | +£101bn |
| No deal | −6.3% | +5.1% | −14.8% | −16.8% | +£121bn |

Against the sources: HM Government (November 2018, 15 years): EEA −1.4%, the White Paper −3.9%,
a free trade deal −4.9% to −6.7%, no deal −7.7% to −9.3%. NIESR (November 2018, by 2030): a deal
−3.9%, no deal −5.5%. The OBR's 4% lower productivity with a trade deal.
Bloom et al. (2019): investment about 11% lower. The deals sit in HM Government's figures; no deal
sits between NIESR's and HM Government's. Borrowing is nominal, in about 2032's pounds.

No deal in the short run: GDP −1.0% in its first year, −1.9% in the second, prices +3.3%,
unemployment up 2.1 points at its peak, borrowing £26bn to £41bn a year higher. The OBR's no-deal
scenario (July 2019): GDP about 2% lower by 2020-21, borrowing about £30bn a year higher. A deal
costs little at first: the weaker pound lifts exports before the barriers come.

Bank Rate with no change of policy (base scenario): 0.39% in November 2017, 0.79% in August 2018,
0.87% at its highest (history 0.5% and 0.75%). Before, it fell to the 0.1% floor. The hindcast
(`tools/uk/hindcast.py --from-2017`): 2018 GDP −0.3%, borrowing 2.4% against 2.4%, unemployment
4.5% against 4.1%; 2019 GDP −1.0%, borrowing 2.4% against 2.2%, unemployment 4.3% against 3.8%
(it was 4.5%). All inside the bands.

The trade: the harder the ending, the lower GDP and the higher prices; Leave voters and the
Brexiteer wing reward the harder ones. `brexit_check` still finds no answer beaten everywhere.

### How it differs from the plan, and why

- Barriers start at 2.5% at the line's 0 (the plan said 0): with none, the single market cost
  0.5% of GDP, under HM Government's 1.4% for the EEA.
- The sheets show GDP and prices in the end, not in a year: the endings differ little in the
  first years, and a figure that small would mislead.

### Tests

- `tests/test_brexit_economy.py` (new, about 27 s): each ending's sign on GDP, prices,
  investment, exports and imports at 15 years; the ranges above at 5 and 15 years; a harder
  ending costs more; the sheets' figures match the model within half a point.
- `tests/test_uk2017.py`: Bank Rate near 0.5% in November 2017 and 0.75% in August 2018, never
  under 0.2% or over 1% in two years; the same two months in the hindcast.
- `tests/test_wings.py`: One Nation's first seed to a deal is now 32 (it was 2). The route is the
  same; Brexit's economics changed the terms.

### What is left

- Unemployment in 2019 is 4.3% against 3.8%.
- The no-deal figure sits below HM Government's range; NIESR's is the nearer.

## Verified (S43.6)

Run on 2026-12-19:

- `cargo fmt` and `cargo clippy` are clean. The Rust tests pass.
- The Python tests pass (397, 1 skipped).
- All 15 goldens are the same. The seven for 2017 were recorded again in this stage.
- All 52 client checks pass.
- A question sheet with "GDP in the end" and "Prices in the end" was looked at in a picture.
- No deal costs 6.3% of GDP, less than the government's 2018 range of 7.7 to 9.3.

## S43.7, as built

The 2017 model now reads 2017's own data where S43.1 carried 2024's back. Each generator takes
`--year 2017` (households: `--build 2017`) and writes into `models/uk2017/data/` or
`models/uk2017/households/`. The 2024 files are written as before, byte for byte.

### Replaced, by how much they move the game

1. Household records: built from ASHE 2017 (revised), tables 3.7a and 6.7a, read with xlrd.
   Where men's pay at 16 to 17 is suppressed, it is women's pay times the men's ratio at 18 to
   21. State Pension age 65, the full new State Pension £159.55 a week. Raked to 2017's targets:
   27.2 million households, largest target error 0.028%. The households' income tax is now 82%
   of HMRC's (it was 76%); the National Insurance scale is 0.89 (it was 0.92).
2. Spending by function and pay: PESA 2019, chapter 5, 2017-18 (HM Treasury). Read with a small
   reader for .ods files. EU transactions are taken out of grants abroad. The pay bill is £183bn.
3. Input-output tables: ONS, 2017, product by product (`nasu1719pr.xlsx`). Value added £1,844bn.
4. Trade by partner, 2017: the same ONS file as 2024's, its 2017 column. Exports to the EU
   £287bn, imports from it £355bn.
5. Duty receipts, 2017-18 (HMRC): alcohol £11.44bn, tobacco £8.83bn, fuel £27.9bn (4.0 billion
   litres a month at 57.95p); the soft drinks levy £240m in 2018-19.
6. Emissions by industry, 2017 (ONS): 566 Mt. Net zero counts from 2017.
7. Jobs by industry, 2017 (ONS workforce jobs): 34.9 million.
8. The voters' group totals for smokers (15.1%), public sector workers (5.44 million) and trade
   union members (6.2 million). Remembered, not opened.

### Lever start values

Fixed: corporation tax 19% (`rates_month = 5`; it was 2017's average, 19.25%); Winter Fuel
Payment universal (it was 2024's means test); the electric car grant counts extra on top of the
£4,500 plug-in car grant, and the electric car path starts in 2017; 2.54 million new cars a
year; the public pay lever's doc (£1.8bn a point, the 1% cap); labels and level words that said
2024.

Checked and right: the personal allowance £11,500, the basic band £33,500, the additional rate
from £150,000, the taper from £100,000; the Scottish bands; VAT 20%; National Insurance
thresholds, rates and class 4; Child Benefit £20.70 and £13.70 and its charge from £50,000;
Universal Credit amounts, work allowance and 63% taper; the two-child limit; State Pension age
65; fuel duty 57.95p; the prescription charge £8.60; the tuition fee cap £9,250; the visa pay
threshold £30,000; the petrol car ban in 2040; the NHS budget from PESA 2017-18.

### What stays carried back

- The segments: More in Common's work is not an official source and has no 2017 edition.
- The shapes of the hand-set groups, and the totals of motorists, home owners, drinkers and
  farmers. The 2017 figures were not opened.
- The spread of private pensions (its median is moved back by earnings).
- Dilemmas, beliefs and group laws, as before.
- Childcare, strike law, trade union law and onshore wind start at 2024's settings.
- The benefit freeze is not modelled: the rules uprate benefit amounts with prices. Modelling
  it needs a second index in the household rules.
- The public sector pay cap: the plans' 2% is the start, near what was awarded over 2017 to 2019.

### The hindcast

Before and after are the same to the rounding shown, except 2019 GDP (£2,241bn, now £2,240bn):
2018 GDP −0.3%, borrowing 2.4% against 2.4%, unemployment 4.5% against 4.1%; 2019 GDP −1.0%,
borrowing 2.4% against 2.2%, unemployment 4.3% against 3.8%. Bank Rate 0.39% in November 2017,
0.79% in August 2018. Unemployment is not improved: it settles at the natural rate, the OBR's
4.5% of November 2017. Taking the later, lower estimate would be hindsight.

### Sources

`tools/uk/sources.toml` lists `iot2017`, `pesa2019_ch5`, `ashe3_2017`, `ashe6_2017` and
`hmrc_receipts`. `models/uk/data/MANIFEST.toml` now lists them and the four S43.1 and S43.2
datasets it lacked (`ge2015parties`, `ge2017parties`, `myeb2024`, `aps_regions_2017`), with the
hashes of the files downloaded here. It was edited in the form `pipeline.py extract` writes,
since the full download cache is not here. Its attribution names HMRC.

### Tests

- `tests/test_generated.py`: the carry-back test is gone; the generators that read downloads
  are listed in the skipped test.
- `tests/test_uk2017.py`: the National Insurance scale may be within 12% of 1 (it was 10%). It
  is 0.89: at 2017's 12% rate the records' pay over the threshold counts for more than HMRC
  collected.
- `tests/test_wings.py`: One Nation's first seed to a deal is now 14 (it was 32). On seed 32 the
  deal now fails its vote. The bounds are as they were.
- The seven 2017 goldens were recorded again. The 2024 goldens are the same.

## Verified (S43.7)

Run on 2026-12-19:

- `cargo fmt` and `cargo clippy` are clean. The Rust tests pass (162).
- The Python tests pass (396, 1 skipped), with the Brexit tests and the wings.
- All 15 goldens are the same. The seven for 2017 were recorded again in this stage.
- The client builds. All 52 client checks pass.
- `models/uk` is the same, but for `data/MANIFEST.toml`.

## Checked by the lead (S43.7)

Run on 2026-12-19:

- `cargo fmt` and `cargo clippy` are clean. The Rust tests pass.
- The Python tests pass (396, 1 skipped). All 15 goldens are the same. All 52 client checks pass.
- One band was widened in this stage: the National Insurance scale may now be 12% from one, not 10%.
  The 2017 pay data puts it at 0.89.
- The hindcast did not improve. Unemployment in 2019 is 4.3% against 3.8%.

## S43.8, as built

The rest of 2017 to 2019 in the 2017 game: pledges, the terms of supply, questions that come from
the state of the country, and the words that still named 2024 or 2025.

### What was built

- **Pledges** (`tools/uk/pledges.py`, `PLEDGES_2017`; `models/uk2017/pledges.toml`). Eight pledges
  from the first month's figures, each with a target for May 2022 (`models/uk2017/README.md` has
  the table). The Conservatives are offered migration, the deficit, homes, the NHS, crime and
  emissions; Labour the NHS, child poverty, poverty, homes, crime and emissions. Each wing's file
  shades its list (five or six). Choose three; each is worth 1.5 points at the election. They are
  made in May 2017, before the election. `pledge_opening` holds until that election; the pledges
  then count over the whole next Parliament (`pledge_months_ahead`), and the June 2017 election
  neither judges them nor asks for new ones. An election called early judges them in full on
  their course so far (the Brexit mod patches `pledge_weight`).
- **The terms of supply** (`supply_dup`, `supply_partners`), put in July 2017 to the side that
  governs. The DUP: £1bn for Northern Ireland over two years, £0.5bn and a review, or vote by vote.
  Labour's partners: £1bn for Scotland, a public vote on the final deal, or vote by vote. Each
  answer states its cost and how far it moves **the partners' support** (`events_partner_trust`,
  0 to 100, 60 at the start). The Brexit answers move it too (the Irish guarantee loses the DUP 25;
  no deal loses Labour's partners 30). The partners' room on the deal is 1.0 at 60 and moves 0.02
  a point, so each Brexit answer's stated majority counts it. Below 35 the situation "Partners'
  support strained" is on. The exit clock's card shows the figure.
- **Questions of the state** (`state` in `brexit.QUESTIONS`): an NHS winter crisis (put for
  December to February while the waiting list is over 4.1 million, at most every two years, to
  early 2021), rail strikes (strike days 1.3 times 2017's or more, with private railways and no
  limits on strikes) and the party conference each September. Each has a way out by policy: rail
  nationalised or strikes limited, and no strike question comes; the waiting list cut below the
  line, and no winter crisis. A state question waits for room as the dated ones do.
- **The building safety review** (June 2018), put once the cladding question has been answered.
- **Pace.** The nerve agent attack and the third runway are gone. Of the model's own questions
  the 2017 game keeps the bank rescue, the floods and the gilt crisis. A scandal that strikes a
  partner puts no question in 2017, and scandals come half as often (0.25% a party a year).
- **Words.** `tools/uk/years/2017.toml` `[[reword]]` (`calibrate.apply_rewording`) puts the
  words that named 2024 or 2025 in 2017's terms, in docs, labels and texts only.

### 2025 content found in the 2017 game, and what was done

| Found | Done |
|---|---|
| The model's own questions (pay claim, NHS winter, steelworks, investor, water company, defence summit, prisons full, universities, net zero warning, small boats) | Turned off (`OFF`); bank rescue, floods, gilt crisis kept with 2017 sums (about £10bn, £2bn, £18bn) |
| Partner scandal questions | Not written for 2017 |
| Pledges off, with 2025's list | 2017 lists per side and wing, on |
| Plates of questions not in the game | Removed; plates for the new questions added |
| Crime "9.2 million … June 2024" | 10.6 million in the year to March 2018 |
| Net migration "739,000 … June 2024" | About 204,000 in the year to mid-2017 |
| Homes "221,070 in 2023-24" | 217,350 in 2016-17 |
| Alcohol deaths "10,473 in 2023" | 7,697 in 2017 |
| Healthy life "60.8 in 2022-24" | 63.3 in 2015-17 (doc and situation) |
| Debt "January 2025 level (97%)" | May 2017 level (about 83%) |
| Tax burden "38.6% in 2024" | About 37% in 2017 |
| Trade balance "−£21bn in 2024" | About −£24bn in 2017 |
| Inequality "35% … 2023-24" | 34% in 2016-17 |
| Strikes "as in 2022-23" | Removed |
| The party's pay rise "about £9bn a year" | About £5.5bn |
| "since 2024", "2024 laws", "January 2025 level", "2024's", "2024 prices" and the like (about 90 docs) | The first month, May 2017, or 2017 |
| Rents "carried back from December 2024's £1,327" | "carried back by the index" |

Left: docs of elements no player sees (no label) that cite 2022-23 to 2024-25 sources, and the
households' 2023/24 poverty shares and the 2023-24 housing survey in two docs (written by the
households generators). `tests/test_uk2017_terms.py` checks the words a player reads.

### Measured

Sixteen terms a side (seeds 1000 to 1015), every question answered at random:

| | Conservatives | Labour |
|---|---|---|
| Questions in a term, mean | 22.9 | 20.8 |
| Fewest to most | 18 to 27 | 16 to 27 |
| Put by the calendar and the state (no scandals, no repeat after a lost vote), most | 23 | 23 |
| Most in a month | 2 | 2 |
| Longest quiet run while governing | 11 months | 11 months |
| Winter crisis / rail strikes put | 14 / 15 terms | 14 / 5 terms |

The two terms of 27 have repeated votes on the deal and three or four scandals. At the start of
the stage a term averaged 30 (Conservatives) and 29 (Labour), up to 36.

Brexit's balance over 16 terms a wing (deal, no deal, stayed): Conservatives 11, 5, 0; One Nation
4, 12, 0; Brexiteers 6, 10, 0; Labour 7, 8, 1; Socialist left 10, 6, 0; Heartland 11, 5, 0. Before
the stage: 11, 4, 1; 3, 12, 1; 4, 12, 0; 6, 8, 2; 11, 5, 0; 5, 11, 0.

Pledges on the Conservative side: doing nothing to May 2022 keeps none (waiting list 4.9
million, homes 217,350, migration 122,000, deficit £66bn). A determined plan keeps each (health
spending 8% higher, planning rules liberal and social housing, police 15% and sentencing, a
carbon price of £80 with wind and insulation, a visa threshold of £38,000, Universal Credit for
children, tax rises for the deficit).

### Facts

Checked against public sources in this stage: the Conservative and DUP agreement of 26 June 2017
(£1bn, most reports over two years; the policy paper on GOV.UK); the Hackitt review of 17 May
2018, and the ban on combustible cladding on new tall buildings in force from 21 December 2018;
NHS England putting off about 50,000 planned operations in January 2018; the rail guard dispute
from April 2016, spreading to five companies by 2018; ONS net migration of 230,000 in the year
to June 2017 (first estimate; the model's 204,000 is the mid-year estimates' figure); ONS
alcohol-specific deaths, 7,697 in 2017.

From memory, not checked here: crime 10.6 million (CSEW, year to March 2018); healthy life
expectancy 63.3 (2015-17); homes 217,350 (2016-17); the tax burden, trade balance and Gini;
the debt ratio of about 83%; the parties' 2017 promises the pledge lists are drawn from.

### Tests

- `tests/test_uk2017_terms.py` (new, about 12 s): the pledges each scenario offers are measured
  and differ by wing; none is met at the start; they count from the June 2017 election (opening,
  months ahead 60, 59, 58; that election's result the same with or without pledges); doing
  nothing keeps none; a determined plan keeps each; an early election judges them in full; no
  word a player reads in the 2017 game names 2024 or 2025.
- `tests/test_brexit.py`: at most 26 questions a term from the calendar and the state, under 24
  on average and at most 28 in all; the supply terms come to each side in July 2017 and only to
  it; the building safety bill, the winter crisis and rail strikes each come in some terms, the
  winter crisis only in December to February; each answer moves the partners' support by what
  its sheet states. A side's questions and the building safety bill are exempt from the "in its
  month on both sides" check. The 2019 election's months must number more than two (it was more
  than three): with the partners' support counted, fewer deals fall twice, and the elections after
  a lost vote fell in three months.
- `tests/test_wings.py`: route seeds moved, as the terms changed. One Nation's first seed to a
  deal is 33 (was 14), the Brexiteers' 6 (was 39), the Brexiteers' first to Brexit stopped 1011
  (was 781).
- The seven 2017 goldens were recorded again. The eight 2024 goldens are the same.
- Client: `pledges_2017_check` on each side (about 9 s each); `brexit_check` on Labour's side
  also puts its supply terms, the building safety bill, the winter crisis and rail strikes; the
  exit clock's card shows the partners' support.
- Time added to CI: about 25 s of Python test time (3 s of wall time at `-j 2`), and about 50 s
  of client checks.

### What is left

- The deficit pledge needs large tax rises; its target may be steep for a five-year term.
- Repeated deal votes and scandals can push a term to 27 questions.
- The households' 2023/24 poverty doc and the 2023-24 housing survey doc are 2024's sources.

### Verified by the lead (2026-12-19)

- The whole suite on the stage's tree: fmt and clippy clean, the Rust tests pass, 405 Python tests
  pass (1 skipped), 15 goldens the same, 54 client checks pass.
- The pictures were read. The start screen's strip showed a warning that the map was outside the
  model's folder, and the 2017 game had no map. `models/uk2017/map/regions.geojson` is now a copy
  of the 2025 game's map and the scenario names it. The 2017 client checks and the Python tests
  were run again after that.
- Two terms in 32 reach 27 questions, one over the limit of 26. S43.10 reads the pace again.


## S43.9, as built

### Status: a skeleton, switched off

The shocks are built as a skeleton. They are switched off and not yet polished. The base game
comes first.

- The switch is the param `world_events`, 0 in `models/uk2017/policies.toml` (written by
  `tools/uk/brexit.py`). No 2017 scenario sets it, so in every 2017 game it is 0.
- With it at 0 no world question, warning or situation comes, and every formula the shocks change
  gives the model's own value (most through `select(world_events == 1, ..., {base})`; the rest add
  nought or multiply by one). The start screen shows no tick.
  The search lists none of the world's situations (`[play.world]` in `2017_conservative.toml`).
  Every value of a 2017 game is the same as before this stage (below, "Tests").
- To switch them on, put `world_events = 1` in the `[params]` of a 2017 scenario file. That file
  then offers the tick "Shift the dates of world events" on the start screen (`[play.shift]`
  `needs = "world_events"`). The other files keep them off.
- `tests/test_world.py` and `client/tests/world_check.gd` turn the switch on for their own runs.
  `[play.world]` also lists the five world questions: `client/tests/brexit_check.gd` puts them only
  with `--world`, which opens the game with the switch on. That run is not in `tools/check_client.py`:
  put out of season (September 2018), the answers to "Jobs in the lockdown" and "Energy bills this
  winter" show no effect on approval, so one answer beats another everywhere. This is left for the
  polish.

### Built

- `tools/uk/world.py` (new) holds the figures; `tools/uk/brexit.py` (`shocks()`) writes them into
  the Brexit mod (`models/uk2017/brexit/brexit.toml`) and two params into `models/uk2017/policies.toml`:
  `world_shift` (0) and `world_events` (0, the switch: 1 turns the shocks on).
- Three shocks: the pandemic (March 2020), the gas price jump (September 2021), the invasion of
  Ukraine (February 2022). Each has a warning situation on for the three months before it ("A new
  virus abroad", "Gas prices rising", "Troops on Ukraine's border"), whose card shows the month
  expected and what may come (output at worst and deaths at worst; how far bills may rise). Then
  "Pandemic", "Energy prices high" and, after a deal's transition, "New trade terms with the EU".
- Five questions: "The virus: a lockdown?" (at once, in two weeks, advice only) in the pandemic's
  month; "Jobs in the lockdown" (80% of wages while limits last, 60% for six months, Universal
  Credit only) a month on; "The way out of lockdown" (April, in steps by June, the autumn) eleven
  months on; "Russia invades Ukraine" (arms and sanctions, sanctions only, defence at 2.5% of GDP)
  in the invasion's month; "Energy bills this winter" (cap bills and pay suppliers, £400 to every
  household, let bills rise) five months on. Each answer costs capital, party standing, money or
  lives; the pandemic sheets state the deaths above the usual each answer leads to (a new kind of
  figure, "Deaths", in the client). The winter of 2020-21 is as it came, not asked.
- The pandemic works through the model's own channels: limits cut household spending, investment,
  house building, exports, public services and the NHS's planned treatment; the job scheme holds
  private jobs and pays 40% of their pay; health spending; some workers leave the labour force; a
  small lasting scar on productivity. Energy: bills follow paths for the gas jump and the war; the
  cap holds households' bills at about twice their old level and the state pays suppliers (and
  firms) the rest; prices rise through bills and firms' costs; Bank Rate looks through 70% of it.
- End of the transition: S43.6 already sets the date and the barriers. Only the situation "New trade
  terms with the EU" for the first year is added. It waits for the same switch.
- The tick: `[play.shift]` in `2017_conservative.toml` (the other 2017 files take it by `from`),
  passed by the bridge's `scenario_entry` only for a file whose own `[params]` has `world_events = 1`,
  a CheckBox "Shift the dates of world events" on the start screen under the wings, off by default.
  Ticked, the game starts with `world_shift` 1 and `world_events` 1; the pledges'
  restart keeps it (`main.gd` `_start_params`), and the save keeps it (it is a param). A draw in the
  first month moves each shock up to nine months either way; the gas jump stays at least 12 months
  after the pandemic and the invasion at least 3 after the gas jump, so the order holds and each
  stays within nine months of its history.
- Pace: the first term's calendar and state questions stay at most 26 (mean of all questions under
  24) without raising the limit. To make room, while the pandemic's support lasts (from two months
  before it to 30 months after) the gilt crisis, the bank rescue, the party conference and the
  leadership challenge wait; from the virus's warning through its first year the NHS winter crisis
  and the rail strikes wait. A second-wave question (October 2020) was built first and replaced by
  the way out of lockdown (February 2021), which falls in a quiet stretch.
- Voters and lenders look through the emergency's borrowing (`events_excused`, a patch on
  `borrowing_smoothed`): the virus's and the energy bills' costs, and for 30 months the taxes the
  slump loses. Without it approval fell 15 points in three months from the deficit alone.

### Measured against history

Conservative game, seed 7, answered as in history (lockdown in two weeks, the job scheme in full,
the way out in steps, arms for Ukraine, the price cap), the tick off.

| | the game | history |
|---|---|---|
| GDP 2020 against 2019 | −10.3% | about −10% (−9.3% first published, later revised) |
| GDP at worst, monthly | −26% (April 2020) | about −20% to −25% (April 2020 −20.4% on March) |
| GDP 2021, 2022 against 2019 | −1.1%, +3.5% | about −1%, about +1% |
| Unemployment at its peak | 4.96% (2021) | about 5.2% (late 2020) |
| The same with no job scheme | about 10% | the OBR's scenario of April 2020: 10% |
| Job scheme cost | £69bn 2020-21, £7bn 2021-22 | about £70bn in all |
| Borrowing 2020-21 | £275bn, 13.4% of GDP | about £300bn, about 15% |
| Waiting list | 4.3m end 2020, 6.1m end 2021, 7.2m end 2022 | 4.5m, 6.1m, 7.2m |
| Excess deaths, stated | 52,000 first wave, 48,000 winter, 34,000 after | about 55,000; about 70,000; fewer in 2021 |
| CPI at its peak | 10.9% in 2022, 11.2% in January 2023 | 11.1% in October 2022 |
| Typical energy bill | about £2,780 a year at its peak, capped | £1,277 to £1,971 (April 2022), £2,500 guaranteed |
| Energy help to households and firms | £27bn 2022-23, £4bn 2023-24 | about £40bn |

### Facts checked

Checked online with generic searches: April 2020's monthly fall (20.4%, revised to 20.0%); the
job scheme (8.9 million at the peak on 8 May 2020; £70bn gross); CPI 11.1% in October 2022, the
price cap £1,971 from April 2022, the guarantee at £2,500, the cap planned at £3,549; borrowing in
2020-21 (£300bn to £303bn, the Maastricht deficit 15.1% of GDP). From memory, not checked: GDP 2020
−9.3% to −11%; the peak of unemployment 5.2%; excess deaths; the waiting list; the energy help
total; the OBR's scenario; the months of the gas jump, the warnings and the invasion; the roadmap's steps.

### Tests

- `tests/test_world.py` (new, 11 tests, about 50 s; its runs set `world_events` 1): the switch is 0
  in the model and no 2017 scenario sets it, and then no shock comes; each shock in its month with
  the tick off; with it on within nine months, in order, spread over 60 draws; each
  warning on exactly the three months before its shock, never after; the world's questions put in
  their month (or within two) to a government in office; history's answers give GDP 2020 −7% to −13%,
  2022 within −1.5% to +4% of 2019, a spring fall over 15%; the job scheme keeps unemployment under
  6%, without it over 8%; CPI reaches 9% in 2022; the tick on keeps 26 a term and no month three;
  random answers run to the end of 2024 on each side with no figure missing.
- No Python test of the base game was changed. With the switch off they run as before.
  `client/tests/brexit_check.gd` leaves out the five world questions while the switch is off,
  because they never come then; it puts the same 22 questions as before this stage.
  With the shocks on, two would need changes. In `tests/test_brexit_economy.py`, fifteen years of
  no answers carry the pandemic's debt into the lenders' premium: a free trade deal costs 6.2% of
  GDP (sheet 5.2%) and no deal's investment falls 24% (range −8% to −20%). In
  `tests/test_uk2017_terms.py`, no plan keeps the waiting list or the deficit pledge, and the slump
  alone keeps the emissions pledge.
- Goldens: all 15 the same. None recorded again. (The goldens run without the game's mods, so they
  do not see the shocks either way.)
- The base game is unchanged: each of the six 2017 games, as the client opens it (with its cabinet,
  party and Brexit mods), run 72 months, unanswered and with every question given its first
  answer, gives the same value for every row in every month as before this stage, and the same
  value of every symbol (dimensioned ones too) at months 36 and 72. The state hash differs, as it
  covers the new states.
- Client: `client/tests/world_check.gd` (new), registered twice in `tools/check_client.py`
  (about 4 s and 13 s). As the files are, no 2017 game offers the tick and the search lists no world
  situation. Then, with the switch on: the start screen's tick (only the 2017 game offers it, off,
  the card fits 1366x768; ticked, the game starts shifted; the pledges' restart and the save keep
  it); a Conservative game walked to April 2022: each warning two months before its question with
  the month expected, the lockdown, job, way-out and invasion sheets in their months, output falling
  over 15%, the energy bills sheet (forced), each sheet and card inside 1366x768 with nothing to
  scroll and every word against its ground.
- Time added to CI: about 50 s of Python tests (about 25 s wall at `-j 2`) and about 17 s of client
  checks.

### What is left

- In a game with the pandemic the waiting list and deficit pledges cannot be kept, and the emissions
  pledge is kept by the slump. Pledges made in 2017 are judged in 2022 without looking through it.
- The Brexit sheets' "GDP in the end" is measured without the world's shocks; with them and no
  action for fifteen years the outcome can be about a point worse.
- While the pandemic's support lasts there is no leadership challenge and no conference question.
- GDP recovers too far by 2022 (+3.5% against about +1%); unemployment peaks late; inflation
  peaks three months late and falls too fast in 2023; Bank Rate peaks near 3.5% (in fact 5.25%).
- With the tick on, the months between shocks can be long and quiet, and the pace is checked only
  for the first term's count.
- The forecast on the pledges' sheet and the answers' figures can show a shock that is not yet
  announced; the warning comes three months ahead of each shock.

### Verified by the lead (2026-12-19)

- The whole suite on the skeleton's tree: fmt and clippy clean, the Rust tests pass, 416 Python
  tests pass (1 skipped), 15 goldens the same with none recorded again, 56 client checks pass.
- The agent's comparison of eight 2017 games over 72 months against the tree before the shocks:
  every figure the same in every month with the switch off.
- The shocks stay off until the base game to 2019 is polished.


## S43.10, as built

The 2017 game polished on both sides, world shocks off. Terms photographed through the real client
at 1366x768 (Conservative Mainstream and Labour Moderates, careful answers, to the 2022 election)
and read as a new player; balance measured in Python over 16 seeds a wing.

### Findings and what was done, most harmful first

- **A sheet measured twice (CI on Windows).** The answers' look was tagged by question, month and
  the changes waiting, not by the parameters set. On a slow machine a look begun while the check
  still had `events_force` on was reused for the sheet after it was reset, so the report disagreed
  with the sheet; and a second first-month reply asked for the year again and filled the sheet a
  second time, which could change its columns after they were read (CI run 1). Fixed: the tag
  carries the parameters set (`_params_set`); a sheet asks for its year once and is filled once
  (`_year_asked`, `AnswerFigures.fills`). Shown: a scratch check that asks for the sheet before
  resetting the parameter failed on the old tag ("the sheet promised ... the report ... Budget
  balance −£1,842.8m") and passes on the new; brexit_check passes on both sides, with the client
  slowed by 2.5 s a look, and now fails if a sheet is filled more than once.
- **The first of two questions in a month had no figures** (the supply terms in July 2017). The
  engine's look ahead gave up while another question waited; it now measures with the others left
  open (`Fork::answers`; Rust test `a_question_is_measured_while_another_waits`).
- **After an early election the government took in the other main party** (support 93%, a deal
  majority of 486). The 2017 formation now never puts the two main parties in one government; the
  largest governs as a minority if it must (`voters.py`, EDITS_2017).
- **Voting the deal again held exit day off for good** (one term voted 20 times and was still a
  member in 2022). A vote again now moves exit day at most two months past the day last agreed
  with the EU (`events_exit_agreed`).
- **Pace.** A term reached 27 questions. A game now holds at most 26 (`events_term_questions`):
  the scandals, the model's own questions and those from the state of the country give way when it
  is nearly full, with four kept for the deal's votes before exit and two for the talks after.
- **Deficit pledge.** With a deal the deficit falls to about £22bn by 2022 by itself (£15bn to
  £28bn over 16 seeds), so £40bn was kept for nothing; with no deal it rises to about £66bn and only
  very large tax rises came near. The target is now £15bn: a penny on income tax and on VAT once
  the deal has passed keeps it; the deal alone does not; with no deal nothing does.
- A question sheet opened over election night: it now waits until the night is closed.
- An empty Partners column (Conservative final text): a column nil for every answer is not shown.
- The board after exit read "Months to exit day 0", and "Majority for the deal 0" before any count:
  a node with `known` shows a dash while its row is false.
- The ending card read "Not now" in the month of exit: the endings and the clock follow this
  month's outcome.
- Election night said "The new government ■ 372": it names the parties.
- "Deal passed +3" was easy to miss: "The Commons passed the deal +3".
- "Regardless" read as a word missing its "of": "Whatever you choose". The £1bn supply answer shows
  its cost on its own row now that the sheet has figures.
- A disclaimer in Credits (Menu): "People — The parties are real. The ministers are invented. Any
  likeness to a real person is a coincidence." It fits at 1366x768.

### Balance (16 seeds a wing, to May 2022; deal / no deal / stayed)

| Wing | Random | Careful A (own aim) | Careful B (aim moved) |
|---|---|---|---|
| Conservative Mainstream (aim 3) | 11 / 5 / 0 | 16 / 0 / 0 | 16 / 0 / 0 (aim 2) |
| One Nation (aim 2) | 4 / 12 / 0 | 5 / 11 / 0 | 16 / 0 / 0 (aim 3) |
| Brexiteers (aim 4) | 6 / 10 / 0 | 0 / 16 / 0 (aim 4, and 3) | 16 / 0 / 0 (aim 2) |
| Labour Moderates (aim 0) | 6 / 8 / 2 | 10 / 6 / 0 | 16 / 0 / 0 (aim 1 or 2) |
| Socialist left (aim 1) | 10 / 6 / 0 | 16 / 0 / 0 | 16 / 0 / 0 |
| Heartland (aim 2) | 11 / 5 / 0 | 16 / 0 / 0 | 16 / 0 / 0 |

Careful A: answer the talks by the whips' count, keep the partners up, outside Brexit take the
answer the party likes best, put the deal when the count is for it. Careful B: the same with the
Brexit aim moved one step toward the wing the count shows against you (for a flank's leader, toward
the other flank). The wings differ: the middle's leaders pass a deal on their own aim; a flank's
leader must reach across. Random play is from before the fixes (`tests/test_brexit.py` seeds).

### Pace (random answers, 64 seeds a side)

Conservatives: mean 22.7, most 26 (was 27). Labour: mean 20.0, most 25. `test_brexit` now holds
every term at 26 or fewer (was 28).

### Facts checked (generic searches)

- Crime: the year to March 2017 was 11.03 million incidents with fraud and computer misuse (ONS,
  Crime in England and Wales, July 2017, Table 1a); the game had the year to March 2018's 10.6
  million. Corrected, and the crime pledge's target with it (10.7 million, the same cut).
- Homes: 217,350 net additional dwellings in England in 2016-17 (DCLG): right.
- Healthy life expectancy: UK 2015-17, 63.1 men and 63.6 women (ONS): 63.3 right.
- Receipts 36.7% of GDP in 2016-17 (OBR): the tax burden of about 37% right.
- Debt: about 85% of GDP in late 2017 as then published (84.6% in November 2017); the game's 83%
  is within later revisions. Left.
- The ministers' names (30, both casts): no MP of 2017-2022 found with any of them.

### Tests

- Strengthened: brexit_check fails if a sheet is filled more than once; the Rust test above.
- Changed: `test_brexit` most questions a term 28 → 26 (the cap). `test_uk2017_terms` the deficit
  plan is now a penny on income tax and VAT set after the deal passes, with careful answers, and
  the deal alone must not keep it (was 24p, 23% and 45% from the start, with no deal).
  `test_wings` One Nation's seed to a deal 33 → 6 (on 33 the bounded vote again now ends in no deal).
- Goldens: all 15 the same; none recorded again.
- Added to CI: under a second (one Rust test; the client check counts a number).

### What is left

- Labour loses the 2022 election in nearly every term (in office at the end 1 to 3 of 16, careful
  play): its lead is gone by September 2017. The opening swing (0.05 to 0.08), the finances, the
  aim and the partners' share of the blame were each tried and are not the cause. With no policy
  changed and three pledges broken, either side's government falls to about 35% by 2022.
- Political capital piles up near 100 with little to spend it on; 2020 to 2022 are quiet.
- The deficit with a deal depends on the path: about £22bn by 2022 for Mainstream and Brexiteers
  played carefully, but about £56bn for One Nation's careful term; the £15bn pledge is then much
  harder for One Nation. Not looked into.
- "Promise MPs a say" at the vote does nothing once promised at the final text, but still costs.
- Reshuffle price by wing, the benefit freeze and the 1% pay cap, unemployment in 2019 (4.3%
  against 3.8%): not done.

### Verified by the lead (2026-12-19)

- The whole suite on the stage's tree: fmt and clippy clean, the Rust tests pass, 416 Python
  tests pass (1 skipped), 15 goldens the same, 56 client checks pass.
- The tour's pictures were read: the Commons vote sheet, the supply sheet and the Credits sheet
  with the line on invented ministers.
- Left for the next pass: Labour loses the 2022 election in nearly every careful term, and a
  government that changes no policy falls to about 35% on either side.


## S43.11, as built

The 2017 game's election, measured over whole terms to May 2022 (world shocks off). Tools in the
scratchpad, s43/s11: `term.py` plays a term by wing and way of play, `one.py` shows one term month
by month with approval's named causes.

### The ways of play

Every game makes three pledges: the client will not go on with fewer (`offer_pledges`). So every
way below makes three.

- Careful: pledges the wing can keep, and their plans (`PLANS` in tests/test_uk2017_terms.py) put
  as bills one a month while 35 capital is left; the Brexit aim that passes a deal (S43.10); on
  Brexit the answer with the best whips' count, elsewhere the answer the party likes best (S43.10's
  `count`). A Conservative leader holds the plans until the deal has passed (or month 30): his
  party dislikes them, and without the wait the deal is lost.
- Plain: the first three pledges offered and their plans, at once, nothing held back.
- Random: the first three pledges offered, random answers the capital pays for, no policy.
- Nothing: the first three pledges offered, the first answer to every question, no policy.

### The cause, with figures

- S43.10's careful play made no pledges and changed no policy. That is not a game the client
  allows. With three pledges and a plan that keeps them, Labour keeps office at the 2022 election
  in 16 of 16 terms on every wing (S43.10's measure: 1 to 3 of 16).
- Pledges decide the election. Each kept adds 0.08 of utility to the party over the last year,
  each broken takes it away (the 2025 game's stake). At the 2022 election three kept add 5.3 points
  to Labour's share (Moderates, careful, seed 0) and three broken take 5.0 (Socialist left, doing
  nothing, seed 0). The 2025 game's three broken take 6.0.
- In 2017's two-party contest a point the government's party loses goes mostly to the other main
  party, so the lead moves about twice as far as the share. Socialist left, doing nothing: Labour
  41.9% to 34.9%, the Conservatives 40.4% to 46.0%; the named causes −6.2 points.
- Labour's lead at the start is thin: 41.9% to 40.4% (300 seats to 284), against the
  Conservatives' 42.2% to 40.1% with the seats' bias in their favour. With no pledges and no
  policy, the governing terms take 1.7 points from Labour by 2022 (Moderates, S43.10's answers:
  time in office −2.2, services −1.2, conditions −0.3, scandals; finances +1.0, income +0.9). The
  Conservatives, the one main party in opposition, take most of what Labour, the Liberal Democrats
  and the SNP lose: Labour −2.3, Conservatives +2.4. The voters grow older (18 to 24 year olds
  8.8% of voters in 2017, 7.8% in 2022), worth about a point to the Conservatives over the term in
  either game. Labour's lead is gone by month 4 to 6. That was S43.10's "lost by September 2017".
- A government that does nothing falls to about 35% from three broken pledges (−5), the
  governing terms (−1.7) and the voters growing older. A Conservative one usually loses the deal,
  then a confidence vote, and fights an early election about month 30 with its pledges judged in
  full (−4.7 points then). Random answers lose the deciding election by 8 to 12 points.
- Approval's named causes: the Socialist left term of doing nothing falls 7.0 points and the named
  causes add to −6.2 (89%). The rest is the voters growing older and the partners' share.
- Capital: earned on the party's rating read from 20% to 40%, the scale of 2024's politics. A main
  party in 2017 polls about 42%, so it earned all of it from the first month (6.5 a month, 2 more
  in the first year): a mean of 71 over a careful term and 89 over a random one, 96 to 99 at the
  end.
- "Promise MPs a say" at the vote cost 12 capital and 3 of standing when the promise was already
  made at the final text, where it adds nothing to the count.
- One Nation's deficit (£56bn by 2022 against £20bn): S43.10's careful answers for One Nation take
  "No transition" at the transition question (it moves the text toward the party's line, so the
  count is best). With "Ask for a shorter one" One Nation ends at £20bn; Mainstream with "No
  transition" ends at £56bn. The sheet shows what the answer costs. Not a fault of the model.

### What was changed

- Capital in 2017 is earned on the rating read from 28% to 56%: 2024's 20% to 40% times 82/58,
  the two main parties' share of the vote in 2017 against 2024. At 42% a party earns 4.0 a month
  (6.5 before), as a 2025 party does at about 30%. `tools/uk/years/2017.toml` (an edit of
  capital.toml) and `tools/uk/party_base.py` (the base's part and "Lost near the top", in 2017).
- "Promise MPs a say" at the vote costs 3 capital and no standing once it was promised at the
  final text, the same as "Put it to the vote" (`tools/uk/brexit.py`).
- The election's balance was not tuned. See "What is left".

### Measured (16 seeds a wing; in office after the 2022 election, or at the end after an early one)

| Wing | Careful, before / after | Plain, before / after | Random, before / after | Nothing, before / after |
|---|---|---|---|---|
| Conservative Mainstream | 16 / 16 | 16 / 16 | 0 / 0 | 1 / 1 |
| One Nation | 16 / 16 | 16 / 16 | 1 / 1 | 2 / 2 |
| Brexiteers | 16 / 16 | 16 / 16 | 0 / 0 | 1 / 1 |
| Labour Moderates | 16 / 16 | 16 / 16 | 1 / 1 | 2 / 2 |
| Socialist left | 16 / 16 | 16 / 16 | 0 / 0 | 0 / 0 |
| Heartland | 16 / 16 | 16 / 16 | 0 / 0 | 0 / 0 |

Lead over the next party at the deciding election, mean: careful +7.5 to +10.2 points; random
−7.8 to −11.6; nothing −3.9 to −10.6. Capital over a careful term, mean and end: 71 to 82 and 94
to 97 before, 52 to 71 and 72 to 92 after; over a random term 88 to 89 and 98 to 99 before, 81 to
82 and 96 to 98 after. The changes did not move any election.

The 2025 game, the same ways (6 seeds, tests/test_deck_balance.py courses): the pledges' plans
keep office in 6 of 6; doing nothing with random answers in 1 of 6, with first answers in 0 of 6.
The two games are of like difficulty.

### Tests

- New: `tests/test_uk2017_balance.py` (about 55 s, its own group in tools/run_tests.py). On 4
  seeds a side (Mainstream, Moderates): a careful term keeps office in at least 3 of 4; random and
  do-nothing terms together in at most 3 of 8; a careful term's mean capital is under 65; the
  promise at the vote costs what the vote costs once made; in a Socialist left term of doing
  nothing the named causes add to at least three quarters of approval's fall.
- No expectation changed. The 2017 goldens were recorded again: the model changed on purpose
  (capital, and the promise's price). The 2025 game's files and goldens are the same.

### What is left

- The targets were careful 60% to 85% and random 15% to 40%. Measured: careful and plain 100% on
  every wing, random 0% to 6%, nothing 0% to 12%. The cause is the pledges' stake, worth about 10
  points of lead between keeping three and breaking three in a two-party race, beside small chance
  (scandals, a few events). The 2025 game is the same (6 of 6, 1 of 6). Moving either figure into
  its band needs a smaller stake, or larger chance, in both games: the owner's choice. Not done.
- On 2017's scale capital still reaches 72 to 92 by 2022 in a careful term and 96 to 98 in a
  random one: little to buy from 2020 to 2022.
- The named causes leave out the voters growing older (about a point over a term).

### Verified by the lead (2026-12-19)

- The whole suite on this stage merged with S45: fmt and clippy clean, the Rust tests pass,
  421 Python tests pass (1 skipped), 15 goldens the same, 56 client checks pass.
- The election is close to certain either way: three pledges kept wins, three broken loses.
  Whether to lower the stake or add chance is the owner's choice (decision page, `election17`).

