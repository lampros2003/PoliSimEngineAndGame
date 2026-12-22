# Stage S49: the plan, as built

The design is `docs/S49-DESIGN.md`. This file records what was built. Everything here is in
the 2017 game (`models/uk2017`). The 2025 game (`models/uk`) and its goldens do not change.

## S49.3 to S49.5, as built

Voters judge the government by the state of the country. Seven issues, each one statistic the
model already has, move the vote. A pledge makes its issue count more. A broken pledge costs
trust with every voter.

### The issues

`tools/uk/issues.py` writes them, called from `tools/uk/voters.py` for 2017 only. They take the
place of the four issues of stage S8.3 (`voter_services`). Jobs, prices and the public finances
stay the terms they were.

| Issue | Statistic | Better when | Span | Share of mentions, 2017 | Mean weight |
|---|---|---|---|---|---|
| NHS waits | NHS waiting list | lower | 25% | 48 | 0.110 |
| Schools | School attainment | higher | 5% | 21 | 0.048 |
| Crime | Crime incidents | lower | 10% | 12 | 0.031 |
| Immigration | Net migration a year | lower | 50% | 26 | 0.063 |
| Housing | Rents after prices | lower | 10% | 17 | 0.042 |
| Poverty | People in poverty | lower | 10% | 15 | 0.035 |
| Emissions | Emissions against the path to net zero | lower | 10% | 8 | 0.020 |

The weight is utility for the government per span, per kind of voter. The mean is the simple
mean over the 600 kinds of voter (`models/uk2017/politics/issue_weights.csv`). The span is a
change voters see as large; the spans are judgements.

**Scale.** Unemployment's fitted effect (−2.959) sets the scale: two points of unemployment
weigh 12 points of mentions (unemployment's share in 2017). An issue's weight is its share
times 0.5 of that scale, so one point of share is 0.00247 a span. The 0.5 is a judgement: at the
full scale a careful Labour term's issues were 62% of all the causes of its vote.

**Who cares more.** Each kind of voter's weight is the national share times its own concern
against the average (its tilt), scaled so the electorate's mean is one.

| Tilt | Issues | Source |
|---|---|---|
| Age band | NHS, schools, crime, poverty | Ipsos MORI, Issues Index 2015 aggregate, 11,777 adults (read) |
| Age band | Emissions | a judgement: 1.5 at 18 to 24 down to 0.7 at 65 and over |
| Income fifth | NHS, schools, crime, poverty | the same 2015 table by social grade; DE is the poorest fifth, AB the richest (a judgement) |
| Region | NHS, schools, crime, housing, poverty, emissions | Ipsos MORI, Issues Index: 2017 in review (read): Scotland, Wales, London, the North, the South |
| Referendum vote | Immigration | Ipsos MORI, November 2017, 999 adults (read): Leave 40%, Remain 10%; non-voters 28% from the 2017 review |
| Renters | Housing | Shelter's 2013 blog on the index (search result): private renters 23% against 14% of all |

So a pensioner weighs NHS waits more than a young adult. A Leave voter weighs immigration four
times as much as a Remain voter. London weighs housing most. The poorest fifth weighs crime
more than the richest.

**How a change counts.** For each issue, with its statistic `m`, its value at the last
election `e` and at the start `s`, and direction `d` (+1 or −1):

```
change = d * (m / e - 1) / span
level  = clamp(d * (m / s - 1) / span, -1, 1)
state  = 0.7 * reaction(change) + 0.3 * level
voter_issue = weight[voter, issue] * salience[issue] * state
```

`reaction` is a curve through (−2, −2.5), (0, 0), (0.5, 0.5), (1, 0.75), (2, 1). A fall counts a
quarter more than a rise of the same size. Gains past half a span count less. This is a
judgement, after the curve of stage S11.3. `voter_services` is the sum over the issues.

### Pledges as salience and trust

`tools/uk/pledges.py` and `tools/uk/issues.py`, 2017 only.

- **Salience.** A pledge makes its issue count half again as much, for every voter
  (`pledge_salience = 0.5`). It starts when the pledges count, after the June 2017 election.
  Pledges on the waiting list, crime, net migration, homes built, poverty, child poverty and
  emissions raise their issue. The deficit pledge raises the public finances' weight. No pledge
  is about schools.
- **Stake.** A pledge kept adds `pledge_stake = 0.015` to the player's party's utility at full
  weight. Three kept add about 1.0 point at the election.
- **Trust.** A pledge off course also costs `pledge_trust = 0.035` with every voter at full
  weight. At the election the count of broken pledges is held until the next election.

```
pledge_effect = weight * (stake * sum(±1 per pledge) - trust * broken) - trust * broken_held
```

The pledge sheet in the scenario (`[play.pledges]`) shows the measured points: a pledge kept
about a third of a point, broken about one point (stake 0.0033 and trust 0.0064, in shares of the vote).

### On the screen

- "What moved approval" names each issue in place of one "Public services" row. Each row links
  to its statistic.
- The group cards show the seven issues as drivers, so the renters' card shows housing and the
  Leave voters' card shows immigration.
- The election night sheet lists "Approval since" the last election: the six causes that moved
  most, issues among them.
- The pledge sheet has a "Counts more" column: the issue a pledge raises, and by how much
  ("NHS waits ×1.5").
- On the Parliament sheet the issues' tones follow their direction: a fall in NHS waits is good.

### Balance

Played as in stage S43.11 (`careful`, `plain`, `random`, `nothing`), every game making three
pledges, 16 seeds a wing. "Office" is in office after the deciding election, "margin" the mean
lead in points at the end.

Before (the model at the start of the stage):

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+9.7) | 16/16 (+7.9) | 0/16 (+1.7) | 1/16 (+4.3) |
| One Nation | 16/16 (+1.3) | 16/16 (−1.0) | 1/16 (+5.4) | 2/16 (+3.4) |
| Brexiteers | 16/16 (+9.8) | 16/16 (+7.9) | 0/16 (+5.8) | 1/16 (+4.1) |
| Labour Moderates | 16/16 (+8.5) | 16/16 (+6.6) | 1/16 (−2.1) | 2/16 (−0.2) |
| Labour left | 16/16 (+6.7) | 16/16 (+6.7) | 0/16 (−3.7) | 0/16 (−10.5) |
| Heartland | 16/16 (+8.2) | 16/16 (+7.7) | 0/16 (−7.5) | 0/16 (−10.6) |

After:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+5.3) | 16/16 (+5.5) | 2/16 (+0.2) | 2/16 (+0.6) |
| One Nation | 16/16 (+2.8) | 16/16 (+2.9) | 1/16 (+2.1) | 2/16 (+1.6) |
| Brexiteers | 16/16 (+5.4) | 16/16 (+6.0) | 1/16 (+1.3) | 2/16 (+0.6) |
| Labour Moderates | 16/16 (+8.3) | 16/16 (+7.7) | 0/16 (−4.0) | 2/16 (−1.5) |
| Labour left | 16/16 (+7.7) | 16/16 (+7.7) | 0/16 (−3.7) | 0/16 (−8.3) |
| Heartland | 16/16 (+7.8) | 16/16 (+6.8) | 0/16 (−5.4) | 0/16 (−8.5) |

The issues in a careful term, in points of approval at the election:

| Wing | NHS | Schools | Crime | Immigration | Housing | Poverty | Emissions |
|---|---|---|---|---|---|---|---|
| Conservative Mainstream | −2.4 | 0.0 | +0.4 | +1.4 | +1.1 | −0.2 | −0.2 |
| One Nation | +2.2 | 0.0 | +0.2 | +0.4 | +0.5 | −0.1 | −0.2 |
| Labour Moderates | +2.8 | 0.0 | +0.3 | +0.4 | +0.7 | −0.3 | −0.3 |

A careful Conservative leader keeps his pledges on migration, crime and homes but leaves the
NHS alone: the waiting list grows from 4.0 to 4.8 million and costs 2.4 points.

**The share of each cause** in the gross change of approval over a term, the mean over all
wings and seeds. Each issue counts as its own cause, as the game shows them.

| Way | Largest causes |
|---|---|
| Careful, before | pledges 0.42, time 0.23, income 0.09, finances 0.08, services 0.04 |
| Careful, after | NHS 0.24, time 0.20, pledges 0.08, income 0.07, housing 0.07, finances 0.06, immigration 0.06 |
| Nothing, before | pledges 0.51, time 0.18, services 0.09 |
| Nothing, after | pledges 0.38, time 0.20, NHS 0.08, income 0.05, finances 0.05, housing 0.05 |

The "before" shares are from 4 seeds a wing on the model at the start of the stage.

**Against the targets:**

- Three kept pledges are worth about 1.0 point (target: at most 1.5). Met.
- A careless term (random or nothing) keeps office in 0 to 2 of 16 on every wing (target: loses
  at least 12 of 16). Met.
- No one cause is more than 40% of the change: in a careful term the largest is at most 0.38 in
  any single term, 0.24 on average. Met. In a careless term broken pledges are 0.38 to 0.41 of
  the change on average, and up to 0.63 in single random terms. Not met there; it was 0.51.
- Brexit matters and does not decide alone: careful One Nation terms end with no deal and keep
  office in 16 of 16; random Labour terms reach a deal in half of them and lose all 16.
- A careful term keeps office in 16 of 16 (target: about 12 of 16). Not met. See below.

**Departures and why.**

- The issues take half of unemployment's fitted scale (0.5), not all of it. At the full scale
  the issues were 62% of the causes in a careful Labour term.
- Trust is 0.035. At 0.028 or less a One Nation term of doing nothing kept office in 12 of 16:
  its early election sits near the line between a hung Parliament the DUP can carry and a loss.
  At 0.035 broken pledges take a larger share of a careless term than 40%.
- A careful term still wins every time. The `careful` player keeps every pledge, passes the deal
  and funds what it pledged; its margin's spread over seeds is 2 to 3 points. To bring it to 12
  of 16 the margin must fall by 4 to 7 points. A government wearing as in the 2025 game
  (`vote_wear_effect = −0.022`) took 2 points off and still won 6 of 6 on every wing, with time
  in office 41% to 57% of the change. That was not kept.

### Tests

- `tests/test_uk2017_issues.py` (new): each issue made worse costs votes, by its own lever
  (health spending, schools spending, policing, the visa threshold, planning, child benefit in
  Universal Credit, fuel duty); the issues add up to their term; renters lose more on housing
  than owners, Leave voters more on immigration than Remain voters, pensioners more on the NHS
  than the young; the weights follow the sources; a pledge makes its issue count half again,
  the deficit pledge the finances; a broken pledge costs trust at the election and after it.
- `tests/test_uk2017_balance.py`: three kept pledges add more than nothing and at most 1.5
  points; no one cause is more than 40% of the change in a careful term; the issues add up to
  `approval_part_services`.
- `tests/test_generated.py`: `politics/issue_terms.csv` is generated.

Expectations changed because the election now works differently:

- `tests/test_uk2017_terms.py`, `test_each_scenario_offers_pledges_the_model_measures`: the
  pledge sheet's stake is 0.0033, not 0.015, and it now shows trust (0.0064) and salience
  (1.5). A pledge's own stake is small by the owner's decision.
- `tests/test_brexit.py`, `test_a_lost_vote_brings_an_early_election_in_most_terms`: the
  elections after a lost vote fall in two months (22 and 23), not three. The one game with a
  second election three months after the first (seed 1013, months 22 and 25) now has a clear
  result at 22. The bound is now more than one month.
- `tests/test_wings.py`, `ROUTES`: One Nation has no seed to a deal. In a term with no policy
  the waiting list grows, One Nation's standing with its party is about 1.2 points lower at the
  vote on the deal, and the whips count it 1 to 4 MPs short. No seed from 0 to 1999 passed it,
  nor 0 to 59 with more spent on health or with the answers the party likes best. One Nation
  reached a deal in 1 of 64 balance terms before and in none now.
- The 2017 goldens were recorded again. The other eight did not move.

### What is left

- A careful term is still a sure win (above).
- One Nation can no longer pass the deal (above). A route to it, such as a stronger health plan
  early in the term, is not built.
- Rents after prices fall about 22% after no deal, because `rent_growth` reads the migration
  factor as a rate. This gives no deal a gain on housing. Immigration also gains under no deal.
- School attainment barely moves within a term, so schools move few votes.
- The 2015 age and grade table stands in for 2017's; no 2017 table was found.
- The renters' tilt is from a search result, not the page.

### Verified by the lead

Run on the tree merged with S47, 20 December 2026, with the 2017 goldens recorded again there:

- `cargo fmt --check` and `cargo clippy -D warnings`: clean. Rust tests: all pass.
- Python tests: 444 run, 1 skipped, all pass.
- Goldens: 15 the same as recorded. The 2025 goldens did not move.
- Client checks: 58 pass.
- Pictures read by eye: election night lists the causes since the last election; the pledge
  sheet shows "Counts more" for each pledge.

Not met, and put to the owner: a careful term keeps office in 16 of 16; One Nation has no
route to a deal in the route test.

## S49.2, S49.6 and S49.7, as built

The owner's rulings of 19 December 2026: cut only congestion charging and the sugar levy; keep
identity cards, the drinking age and help with energy bills, each checked against the evidence;
five National Taboos, each policy in its usual area wearing the mark. All in the 2017 game.

### S49.2: the cuts and the three kept

The edits are in `tools/uk/years/2017.toml`, each with its source beside it.

- **Congestion charging and the sugar levy** stay in the model as they stood in 2017, with
  `player = false`. The player cannot set them and the board does not show them. Congestion
  charging is a local power (London's is the Mayor's). The levy raised about £240m in its first
  year.
- **Identity cards** cost about £0.5bn a year in 2017 pounds. They cost £1bn before. A judgement between
  the Home Office's 2006 estimate (£5.4bn over ten years with passports; search results) and the
  OBR's cost of the 2025 digital ID (£1.8bn over three years; as reported in the press). Their
  effect on crime stays 0.5%, now a named parameter: about a third of the 175,000 identity frauds
  Cifas recorded in 2017 (remembered; a judgement). Moves: crime and the budget balance.
- **The drinking age** cuts crime 0.25% a year above 18; it was 0.5%. Carpenter and Dobkin (2015;
  remembered) find arrests jump about 6% at the American drinking age of 21; those aged 18 to 20
  commit about a tenth of crime (a judgement). Alcohol-specific deaths now follow the price of
  alcohol alone: almost none are of the young. Moves: crime.
- **Help with energy bills** is a discount in 2017 pounds, kept up with prices; it shrank as
  prices rose. £100 a household costs £2.7bn a year. The Energy Bills Support Scheme of 2022 gave
  £400, about £11bn (remembered). The ONS counted it as a payment, so it moves no inflation measure.

### S49.6: the National Taboos

`tools/uk/taboo.py` writes each one into `politics.toml`, and the `[taboo.<name>]` table the
engine reads (`docs/spec/06-model-format-1.md`). One mechanism:

- **Weight.** The taboo's issue counts `1 + weight` times as much. The weight is by group: `all`
  for everyone, more for a group's members.
- **The line.** A policy past its line counts as the issue made worse by `blow` (a share of its
  measure). The blow holds while the line is crossed and fades evenly over 24 months after.
- **Capital.** A bill that crosses the line costs twice its price. A bill that stays inside, or
  comes back toward the line, costs nothing extra.

| Taboo | Issue (statistic) | Weight | Line | Blow | Points at full blow |
|---|---|---|---|---|---|
| The NHS | NHS waits (waiting list) | 0.5 for all | Health spending below 2017's | 6% | −1.1 |
| The pensions promise | Pensions (pensioners in poverty) | 0.25; pensioners 1.0 | Winter Fuel Payment means-tested | 15% | −0.8 |
| Fuel duty | Fuel duty (pence a litre) | motorists and countryside 1.0 | Any rise above 57.95p | 10% | −0.4 |
| Care and the family home | Care (social care per older person) | pensioners and home owners 0.5 | none yet | – | – |
| The green belt | Green belt (hectares) | countryside 1.0; home owners 0.5 | Planning rules at "Green belt released" | 10% | −0.3 |

Four issues are new, with the lightest model that holds: pensions (span 10%, share 4), care
(span 10%, share 10), fuel duty (span 5%, share 2), green belt (span 5%, share 2). Green belt land
is a new stock: 1.63m hectares in 2017 (remembered), released 0.3% a year at 2017's planning
rules, none to 1.2% by level (judgements). The sources and judgements are in `taboo.py`'s
docstring. The shares of fuel duty, green belt and care, every weight, every blow and the 24
months are judgements.

### S49.7: on the screen

- The board: each taboo's policy, in its usual area, wears a red diamond at its top left (care's
  statistic, which has no line). The diamond goes hollow while the line is crossed or the blow
  fades. The policy's gauge has a red tick at the line.
- The policy card: a row "National taboo · <name>" with figures: the line, "Capital to cross ×2",
  "Approval if crossed −0.4 pts" (after crossing, "Approval now"), "Counts with voters ×2". A
  waiting bill across the line shows its doubled cost before it is sent.
- Parliament: "National taboos" lists the five with each one's figure now. The issues row folds
  onto two lines (eleven issues).

### Balance

`tests/test_uk2017_balance.py`'s player over 16 seeds a wing, every way making three pledges.
Before is the model at the start of this stage, played by the same script.

Before:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+5.4) | 16/16 (+4.7) | 2/16 (+0.2) | 2/16 (+0.6) |
| One Nation | 16/16 (+9.0) | 16/16 (+9.3) | 1/16 (+2.1) | 2/16 (+1.6) |
| Brexiteers | 16/16 (+5.6) | 16/16 (+5.4) | 1/16 (+1.3) | 2/16 (+0.6) |
| Labour Moderates | 16/16 (+8.3) | 16/16 (+7.7) | 0/16 (−4.0) | 2/16 (−1.5) |
| Labour left | 16/16 (+7.7) | 16/16 (+7.7) | 0/16 (−3.7) | 0/16 (−8.3) |
| Heartland | 16/16 (+7.8) | 16/16 (+6.8) | 0/16 (−5.4) | 0/16 (−8.5) |

After:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 15/16 (+0.2) | 11/16 (+0.2) | 0/16 (+0.3) | 2/16 (+0.9) |
| One Nation | 16/16 (+9.7) | 16/16 (+10.4) | 1/16 (+3.1) | 2/16 (+2.1) |
| Brexiteers | 14/16 (+0.4) | 16/16 (+2.8) | 1/16 (+2.0) | 2/16 (+0.9) |
| Labour Moderates | 16/16 (+10.4) | 16/16 (+10.6) | 0/16 (−4.1) | 2/16 (−1.2) |
| Labour left | 16/16 (+10.6) | 16/16 (+10.6) | 0/16 (−3.8) | 0/16 (−9.6) |
| Heartland | 16/16 (+9.8) | 16/16 (+5.9) | 0/16 (−6.2) | 0/16 (−9.8) |

A careful Mainstream or Brexiteer term loses about 5 points. The NHS counts half again, so a
waiting list left to grow costs 3.6 points; it cost 2.4. The plan for the homes pledge releases the
green belt; at twice the capital it is passed later or not at all, so about one more pledge is
broken. Pledges now cost 0.8 points; they gained 0.3. Care costs 0.6. Labour gains about 2 points from the NHS.
A careful term is no longer a sure win on the right; careless terms still lose.

### Tests

- `tests/test_uk2017_taboo.py` (new, 9 tests): five taboos with their lines and capital; the
  weight raised only on the five issues; a bill across the line costs twice the same step
  inside it; staying inside costs nothing extra and no blow; the blow is whole while crossed,
  under 55% at 12 months and gone at 24; the points the model states are those the vote moves;
  the two cut policies cannot be set and are not on the board; the three kept have their sizes.
- `crates/core/src/model.rs`: a unit test of crossing a line.
- `client/tests/taboo_check.gd` (new): the five marks on the board, none hollow at the start;
  each card's line, capital and points before crossing; a fuel duty rise waits costing twice a
  cut of the same size; Parliament lists the five; passed, the fuel duty mark goes hollow. It is
  not yet in `tools/check_client.py`.
- `tests/test_generated.py`: `politics/taboo_weights.csv` is generated.

Expectations changed:

- `tests/test_uk2017_terms.py`, `DEAL`: the careful answer to the NHS's birthday is the 3.4%
  settlement (the government's choice in June 2018). It was 2%. With the NHS a taboo and 2%, the
  whips count the deal one vote short in December 2018. With 3.4% it passes in January 2019.
- `tests/test_uk2017_balance.py`, `ISSUES`: the four new issues are added. The issues still add
  up to `approval_part_services`, and each counts as a cause in the 40% test.
- The 2017 goldens were recorded again. The others did not move.

### What is left

- Care has no line: the policy it belongs on, paying for care, is not built.
- The identity card and drinking age figures and the green belt's size are remembered. They
  were not read at the source.
- Help with energy bills does not lower household poverty, only bills.
- `taboo_check` needs a line in `tools/check_client.py`.

### Verified by the lead (S49.2, S49.6, S49.7)

Run on the merged tree, 20 December 2026:

- `cargo fmt --check` and `cargo clippy -D warnings`: clean. Rust tests: all pass.
- Python tests: 453 run, 1 skipped, all pass.
- Goldens: 15 the same as recorded.
- Client checks: 59 pass, with the new `taboo_check 2017_conservative` in the list. The first run
  failed at the start screen because the engine library had not been rebuilt after the engine
  changed; rebuilt, all pass.
- Pictures read by eye. Two taboo figures were bare shares ("26.2%", "100.0%"); Parliament's
  row now names them ("Pensioners in poverty 26.2%", "Care per older person against 2017
  100.0%"). After that change: the taboo, politics, folds and text checks, 33 Python tests and
  the goldens were run again and pass.

Left: pensioner poverty starts at 26.2%, which looks too high against the published figure
(about 16% after housing costs in 2016-17, remembered); to be set right with the policy work.

## S49.8, as built

The first batch of new policies, and the faults found in the levers already there. The
generator is `tools/uk/new_policies.py`, with the 2017 changes in `tools/uk/years/2017.toml`.
Each figure has its source beside it, marked read, search result, remembered or judgement.

### The policies

A yield or cost is a year's, in 2017-18 prices. "Read" means the table was opened in this
stage. HMRC's ready reckoner (June 2025, read) is scaled to 2017 by the tax's receipts (HMRC
receipts, 2017-18 and 2025-26, read).

| Policy | Lever, May 2017 | Main effect in the model | Source's size | Source | Kind |
|---|---|---|---|---|---|
| Inheritance tax (new entry) | 40% | 1 point: £130m | £148m | Ready reckoner, scaled | read |
| Travel taxes: air passenger duty (new entry) | 2017 rates (×1) | Doubled: £2.7bn, flights −9.6%, 3.6 Mt CO2 a year less | Receipts £3.35bn; fare elasticity −0.8 | HMRC receipts; InterVISTAS 2007 | read; remembered |
| Travel taxes: vehicle excise duty (second setting) | £160 a vehicle a year | £5: £188m | £185m | Ready reckoner, scaled by vehicles (37.5m, remembered) | read |
| VAT on home energy (VAT's second setting) | 5% | 1 point: £291m; at 20%, bills +14.3%, poverty +0.2 pts | £344m | Ready reckoner, scaled | read |
| State Pension uprating (first setting of pensions and benefits) | Triple lock | Prices instead: £0.96bn a year for each point less | £0.94bn a point | 1% of £93.8bn (DWP) | remembered |
| Overseas aid (lever now a share of income) | 0.7% of GNI | 0.1 point: £2.07bn | £2.0bn | £14.1bn was 0.7% (DFID) | remembered |
| Employers' National Insurance (existing lever, new stances) | 13.8% | 1 point: £6.0bn; unemployment +0.25 pts in a year | £6.1bn | Ready reckoner, scaled | read |
| Class 4 National Insurance (existing lever, new stances) | 9% | 1 point: 10.6% of the model's Class 4 | 12.6% of receipts | Ready reckoner, scaled | read |
| Universal Credit taper (existing lever, new stances) | 63% | 55%: £2.1bn; poverty −1.1 pts | about £1.9bn | Autumn Budget 2021 costings | remembered |
| Carbon price floor (re-based) | £18 a tonne (was £0) | £40: £1.56bn; power emissions fall slowly | £22 × 69 Mt | Carbon Brief, 2017 | search result |

Voters and Parliament: each new lever has a stance (`beliefs.py`, for 2017 only) and a term in
`standing_s49_8` by voter group (home owners and pensioners on inheritance tax; motorists and the
countryside on vehicle duty; high incomes and the young on flights; pensioners and low incomes on
VAT on energy; the self-employed on Class 4; low incomes on the taper; pensioners on uprating).
The sizes are judgements, at the scale of the earlier policy terms. The group laws gain rows
for the two new entries. Each new lever has a capital weight in line with those of its area.

The board holds what it held at 1366x768, about forty policies in force. A separate entry for
each new lever (47 in force) put discs over one another at 1366x768, where they are already as
small as a click allows. So VAT on home energy, State Pension uprating and vehicle excise duty
are settings of entries already there; National Insurance and Universal Credit stay one entry
each. Two entries are new (inheritance tax, travel taxes), and aid's entry now leads with the
aid target.

### Left out

- Pension Credit: built, then taken out. The household records give £2.1bn a year against
  about £5.4bn (DWP, remembered). Raising the guarantee moved pensioner poverty by 0.02 points,
  since the guarantee (£159 a week) is under the poverty line for a single pensioner. Its
  marginal cost has no source.
- The two-child limit as its own policy: abolishing it cuts child poverty by 6.3 points in the
  model, about twice published estimates. The model applies the limit to every child in 2017;
  it applied only to births from April 2017. It stays a setting of Universal Credit.
- Capital gains tax: HMRC's reckoner shows a rise loses money; the records hold no gains.
- The dividend allowance: the records hold no dividends.
- Working-age benefit uprating: the 2016-20 freeze is not in the base.
- Police and roads as their own lines: they need the spending split of S49.10.

### Faults fixed

- Unemployment benefit lowered unemployment. Now a higher benefit lengthens spells (an
  elasticity of 0.4, remembered): twice the benefit raises unemployment 1.3 points in a year.
- Debt to GDP divided by a month's output times twelve, so more spending cut the share in its
  first month (−0.75 points for +10% on the NHS). It now divides by May 2017's output grown at
  the trend and smoothed over a year: +0.02 points in the first month.
- Rents read the migration factor as a rate: no deal cut real rents by a fifth in a term.
  Now 1% more people a year raises rents 1% (Migration Advisory Committee, 2018, remembered).
  Rents also rose a point a year faster than prices; the ONS index rose 1.8%, 1.0% and 1.3% in
  the years to May 2017, 2018 and 2019 (search result) against prices of 2% to 3%. They now rise
  a point below prices: £1,100 to about £1,170 by May 2022.
- The carbon price started at £0; it starts at the 2017 floor, £18, on power stations only.
- Help with energy bills, and any change to bills, now counts in household income, so it
  lowers poverty.
- Pensioner poverty still starts at 26.2%. The model's line is before housing costs, where
  pensioners were about 16% in 2016-17 (HBAI, read). The gap is in the household records'
  pension incomes; Pension Credit did not close it (above). Emissions start at 566 Mt a year,
  right for the ONS residence basis. Not changed.
- A deal the Commons voted down cost the government almost nothing, so a term of doing nothing
  lost the deal, lost a vote of confidence and won the early election. Now each defeat, up to
  three, lowers its standing by 0.03 (0.06 with Leave voters) until the country leaves
  (`events_defeat_effect`, tools/uk/brexit.py). The Conservatives fell from about 40% in
  January 2019 to about 30% in April over three defeats and a delay (the polls of the time,
  remembered); this takes about 1.7 points by an election two defeats in. The delay's own cost
  is on its answer, as before.

### Balance

`tests/test_uk2017_balance.py`'s player over 16 seeds a wing, as in S49.7. Before is the model
at the start of this stage.

Before:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 15/16 (+0.2) | 11/16 (+0.2) | 0/16 (+0.3) | 2/16 (+0.9) |
| One Nation | 16/16 (+9.7) | 16/16 (+10.4) | 1/16 (+3.1) | 2/16 (+2.1) |
| Brexiteers | 14/16 (+0.4) | 16/16 (+2.8) | 1/16 (+2.0) | 2/16 (+0.9) |
| Labour Moderates | 16/16 (+10.4) | 16/16 (+10.6) | 0/16 (−4.1) | 2/16 (−1.2) |
| Labour left | 16/16 (+10.6) | 16/16 (+10.6) | 0/16 (−3.8) | 0/16 (−9.6) |
| Heartland | 16/16 (+9.8) | 16/16 (+5.9) | 0/16 (−6.2) | 0/16 (−9.8) |

After:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 15/16 (+1.0) | 15/16 (−0.1) | 0/16 (+1.3) | 2/16 (+1.5) |
| One Nation | 16/16 (+8.8) | 16/16 (+9.2) | 2/16 (+3.2) | 2/16 (+2.8) |
| Brexiteers | 14/16 (+1.2) | 16/16 (+1.6) | 1/16 (+2.9) | 2/16 (+1.7) |
| Labour Moderates | 16/16 (+11.3) | 16/16 (+11.5) | 0/16 (−3.5) | 2/16 (−0.9) |
| Labour left | 16/16 (+11.4) | 16/16 (+11.4) | 0/16 (−3.3) | 0/16 (−8.1) |
| Heartland | 16/16 (+11.0) | 15/16 (+7.4) | 0/16 (−7.0) | 0/16 (−7.4) |

With the rents fault fixed alone, the careful Mainstream kept office in 9 of 16, the Brexiteers
in 10, and One Nation doing nothing in 12. Two causes:

- The careful plan for homes set planning rules to 4, past the green belt line. At twice the
  capital it never passed, so homes rose only through social housing, the pledge broke and rents
  had no answer. The plan now eases planning to 3, the line itself, and spends £500m a year on
  social homes, not £300m (`tests/test_uk2017_terms.py`, `PLANS`): what a player who keeps out
  of a National Taboo does. The pledge is still kept when the plan runs from the start.
- One Nation doing nothing lost the deal three times, then a vote of confidence, and won the
  early election by half a point, helped by rents below prices. Lost deal votes now cost it
  (above), and it keeps office in 2 of 16.

### Tests

- `tests/test_uk2017_policies.py` (new, 16 tests): each policy's yield within 20% of its
  source and its main figure the right way; the five fixed faults; the new entries and levers
  on the board.

Expectations changed:

- Employee and Class 4 National Insurance are checked as a share of the model's own receipts.
  The model's employee NI is £63.7bn against receipts of £51.6bn, and its Class 4 £5.2bn
  against about £3.2bn: a fault of the household records from before this stage.
- `tests/test_uk2017_terms.py`, `PLANS["homes_built"]`: planning rules 3, not 4, and social
  housing £500m a year, not £300m. Planning rules 4 cross the green belt line and never passed
  in the balance runs. Every test bar is as it was; `test_care_keeps_office_on_both_sides` passes.
- `tests/test_uk2017_terms.py`, `test_a_deal_voted_down_costs_the_government` (new): the
  defeats cost the party 1 to 4 points by the early election.
- The 2017 goldens were recorded again. The others did not move.

### What is left

- The board holds about forty policies at 1366x768. To hold 140 it needs another way to show
  them: two rows of policies round the rim where an area is full, or an area that opens to show
  its policies, with only the most used on the rim.
- Spending still moves output by 1.4 to 1.7 times itself within a year (households spend 94%
  of a change in income in the same month).
- Rents read the homes built as a rate too (0.3 points a year for each 1% more homes).
- The National Insurance bases and pensioner incomes of the household records.
- The balance player compares a money lever in pounds with the row in pence, so it puts a bill
  that has passed up to three times more and spends months on it. Not changed here.

### Verified by the lead (S49.8)

Run on the merged tree, 20 December 2026:

- `cargo fmt --check` and `cargo clippy -D warnings`: clean. Rust tests: all pass.
- Python tests: 470 run, 1 skipped, all pass, the balance test as written.
- Goldens: 15 the same as recorded.
- Client checks: 59 pass.

The first hand-in failed the balance test and let a do-nothing One Nation term keep office in
12 of 16. The lead sent it back; the fixes are a cost for a lost deal vote and a careful plan
that builds homes inside the green belt line. No bar was lowered.

Left: pensioner poverty starts at 26.2% (published about 16%); the records' NI bases are too
large; spending moves output by 1.4 to 1.7 times itself within a year; the board is full at
about 40 policies (stage S50).

## S49.9, as built

The second batch of policies of the 2017 game, and the two faults batch one left in the
household records. The generator is `tools/uk/new_policies.py`, with the hooks in
`tools/uk/years/2017.toml`; the records are `tools/uk/households.py`. Each figure has its source
beside it, marked read (opened in this stage), search result, remembered or judgement.

### The policies

The board now holds 140 policies (S50), so each lever batch one folded into another entry is an
entry of its own again. A yield or cost is a year's, in 2017-18 prices. The three new levers are
checked four years on, once owners, payers and police forces have adjusted.

| Policy | Start, May 2017 | Main effect in the model | Source's size | Source | Kind |
|---|---|---|---|---|---|
| Capital gains tax (new) | Higher rate 20% | 10 points more: −£1.12bn a year; gains realised −43% | −£1.14bn | HMRC ready reckoner, 2028-29, as a share of receipts (£7.8bn in 2017-18) | read; the power on the share kept (4.23) is fitted, a judgement |
| Dividend allowance (new) | £5,000 | Cut to £2,000: +£0.80bn a year; 2.24 million pay more | +£0.81bn; 2.27 million | GOV.UK, dividend allowance reduction (2017), £870m in 2019-20 moved back by money income | read; the move back remembered |
| Police officers (new) | 123,142 in England and Wales | 10,000 more: £0.87bn a year; crime −2.2% | £0.89bn; −2.3% | Home Office police workforce, March 2017; NAO, The Police uplift programme (2022): £92,500 an officer, 505,000 crimes prevented for 20,000 officers | read |
| Employee National Insurance (own entry) | 12% | 1 point: £4.34bn | £3.72bn | Ready reckoner, scaled by receipts | read |
| Employer National Insurance (own entry) | 13.8% | 1 point: £5.79bn; unemployment +0.25 points in a year | £6.11bn | Ready reckoner, scaled | read |
| Self-employed National Insurance (own entry) | Class 4, 9% | 1 point: £380m | £403m | Ready reckoner, scaled | read |
| VAT on home energy (own entry) | 5% | 1 point: £291m; at 20%, bills +14.3% and poverty +0.14 points | £344m | Ready reckoner, scaled | read |
| Vehicle excise duty (own entry) | £160 a vehicle | £5: £188m | £185m | Ready reckoner, scaled by vehicles (37.5 million) | read; vehicles remembered |
| Air passenger duty (its entry, no longer "Travel taxes") | 2017 rates | Doubled: £2.7bn; flights −9.6% | Receipts £3.35bn, fare elasticity −0.8 | HMRC receipts; InterVISTAS 2007 | read; remembered |
| State Pension uprating (own entry) | Triple lock | Prices instead: £0.93bn a year a point | £0.94bn a point | 1% of £93.8bn | remembered |
| Universal Credit taper (own entry, with the work allowance) | 63% | 55%: £2.27bn; poverty −0.9 points | about £1.9bn | Autumn Budget 2021 costings | remembered |

Universal Credit's rates keep the two-child limit as a setting. Pensions and benefits is now the
bill alone.

Voters and Parliament: each new lever has a stance (capital gains tax and the dividend
allowance on the state, police officers on order) and the two taxes a term in
`standing_s49_9` (high incomes on capital gains tax; the self-employed and high incomes on the
allowance). The sizes are judgements at the scale of batch one's. Police officers move the crime
issue. Capital weights: capital gains tax 1.0 and the allowance 0.5, as the design gives;
officers 1.5, half the design's 3 for the whole police budget, which stays an entry.

How each works:

- Capital gains tax: receipts are the rate times gains realised, and gains fall with the share
  of a gain the owner keeps to the power 4.23. Owners adjust over about a year. A rise loses
  money from its first year, as HMRC's reckoner has it.
- The dividend allowance: £270m a year for each £1,000 below £5,000, half that above (a
  judgement: fewer people receive so much). It counts over a year, through self-assessment.
- Police officers: officers in post follow the number funded over about a year. Each costs
  £89,000 a year with the staff and kit behind them (the NAO's £92,500 for 2019-20, moved back
  by prices). Crime falls 0.28% for each 1% more officers in post, on top of the police, courts
  and prisons budget (Draca, Machin and Witt, 2011, search result, found 0.3 to 0.4).

### Left out

The design lists 15 grade A policies that were not yet entries of their own. Eleven are built.
There is no further grade A row to reach 20; the next rows are grade B, each needing a new
variable. Four were left out:

- Working-age benefit uprating: the freeze of 2016 to 2020 fell on about £80bn of benefits and
  tax credits; the records hold Universal Credit and Child Benefit, about £34bn. The OBR's
  saving from the freeze, £3.9bn in 2019-20 (search result), could not be met within a fifth.
- Roads: the cost is grounded (national roads £4.3bn and local roads £5.8bn in 2017-18;
  PESA 2019, table 5.2, read). The main effect is not. New roads fill with new traffic (Duranton
  and Turner, American Economic Review 2011; remembered), and no source gives what a pound of
  roads does to the hours lost to congestion in the UK.
- Pension Credit: the rebuilt records hold pensioners' income-related benefits (below) with
  their pensions, so a guarantee cannot be told apart from them. Its cost, £5.4bn (NAO 2018),
  stays in the benefits bill.
- The two-child limit as its own entry: abolishing it cuts child poverty by about twice the
  published estimates, since the model applies it to every child.

### Faults fixed

Pensioner poverty. The records left 26.2% of pensioners below the poverty line in May 2017,
before housing costs. DWP's Households Below Average Income for 2016/17 (table 6.1tr, read)
gives 17% before housing costs and 16% after. Two things were missing from the records:

- Pensioners' benefits besides the State Pension. DWP's Pensioners' Incomes Series 2016/17
  (read): 24% of pensioner units had income-related benefits, £77 a week on average among them,
  and 21% had disability benefits, £81 a week. These now go to the poorer three quarters of
  units and to any unit respectively (judgements), in the pension column.
- Too few earners on the lower pay of self-employment, which held the median, and so the poverty
  line, too high. Self-employed people were 15.8% of people in work in 2017 (ONS, in
  `annual.csv`), not 13%, and their median income 54% of employees' (BEIS, "The income of the
  self-employed", 2016, from the Family Resources Survey; read), not 80%.

| Start, May 2017 | Before | After | Published |
|---|---|---|---|
| Pensioners in poverty | 26.2% | 16.4% | 17% (read) |
| Children in poverty | 22.1% | 23.1% | about 19% (remembered) |
| Everyone in poverty | 20.0% | 19.0% | 16% (read) |
| Median income, a week | £482 | £477 | £494 (read) |

Child poverty rose a point, away from the published figure. Drawing private pensions again from
the Pensioners' Incomes Series (71% of units, median £158 a week; read) was tried and dropped:
with the benefits it took pensioner poverty to 12% and child poverty to 26%. The issue bases of
poverty and pensions (`tools/uk/issues.py`) are the new start values.

National Insurance. The records' employee NI was £63.7bn a year against HMRC receipts of
£51.6bn, and their Class 4 £5.2bn against about £3.2bn. With the self-employment above, and no
Class 1 or Class 4 from State Pension age (`tools/uk/make_rules.py`, 2017 only; HMRC rates and
categories, remembered), they are now:

| A year | Records | HMRC receipts, 2017-18 (read) |
|---|---|---|
| Employee Class 1 and self-employed | £58.3bn | £55.2bn (£51.6bn and £3.6bn) |
| Class 4 | £3.5bn | about £3.2bn |
| Employer | £80.1bn | £72.5bn |

The NI tests compare with HMRC's receipts again. Income tax on the records fell from £155.7bn
to £147.3bn against receipts of £180.0bn (the records hold no savings or dividend income); the
economy's income tax and NI are still scaled to the published totals, and match them.

### Balance

`tests/test_uk2017_balance.py`'s player over 16 seeds a wing. Before is the model at the start
of this stage.

Before:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 15/16 (+1.0) | 15/16 (−0.1) | 0/16 (+1.3) | 2/16 (+1.5) |
| One Nation | 16/16 (+8.8) | 16/16 (+9.2) | 2/16 (+3.2) | 2/16 (+2.8) |
| Brexiteers | 14/16 (+1.2) | 16/16 (+1.6) | 1/16 (+2.9) | 2/16 (+1.7) |
| Labour Moderates | 16/16 (+11.3) | 16/16 (+11.5) | 0/16 (−3.5) | 2/16 (−0.9) |
| Labour left | 16/16 (+11.4) | 16/16 (+11.4) | 0/16 (−3.3) | 0/16 (−8.1) |
| Heartland | 16/16 (+11.0) | 15/16 (+7.4) | 0/16 (−7.0) | 0/16 (−7.4) |

After, with the careful plan below:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+0.8) | 15/16 (−0.2) | 0/16 (+1.4) | 2/16 (+1.6) |
| One Nation | 16/16 (+8.8) | 16/16 (+9.3) | 2/16 (+3.3) | 2/16 (+3.0) |
| Brexiteers | 14/16 (+1.1) | 16/16 (+1.5) | 1/16 (+3.0) | 2/16 (+1.8) |
| Labour Moderates | 16/16 (+11.2) | 16/16 (+11.5) | 0/16 (−3.5) | 2/16 (−0.8) |
| Labour left | 16/16 (+11.4) | 16/16 (+11.4) | 0/16 (−3.2) | 0/16 (−8.1) |
| Heartland | 16/16 (+11.0) | 15/16 (+7.2) | 0/16 (−5.8) | 0/16 (−7.4) |

With the rebuilt records the careful Mainstream lost seed 2 of the balance test's four (2 of 4,
where 3 are needed): its vote share moved about a tenth of a point, and the seats with it. On
that seed and seed 1 it misses the homes pledge by under 2,000 homes, since the homes bill passes
last, after the crime bill. The careful plan now passes the homes bill before the crime bill, as
Labour's plan already does: homes take two years to build, crime follows the police within a
year (`tests/test_uk2017_balance.py`, `WINGS`). That is the answer of the plan, not of the model.
A careful plan of 20,000 more police officers in place of 15% more on police, courts and prisons
was tried and did not help.

### Tests

- `tests/test_uk2017_policies.py`: a class for the second batch (capital gains tax, the dividend
  allowance and police officers, each within a fifth of its source four years on, its main
  effect the right way and of the right size, and the first year's sign); a test of the records'
  NI against HMRC's receipts; the new entries on the board, each lever on one entry only.

Expectations changed:

- Employee and Class 4 National Insurance are checked against HMRC's receipts again, as the
  brief asked, now the records are fixed (they were checked as a share of the model's own).
- The Board test reads State Pension uprating's levels from its own entry, not from pensions
  and benefits, since it is now an entry of its own.
- `tests/test_uk2017_balance.py`, `WINGS["2017_conservative"]`: the pledges' bills in the order
  migration, homes, crime (they were migration, crime, homes). Every bar is as it was.
- The 2017 poverty pledges (`tools/uk/pledges.py`, `PLEDGES_2017`) start from the rebuilt
  records' 19.0% and 23.0% and keep the same cuts in points: below 18% and below 21% (they were
  19% and 20%). At 19% a term of doing nothing kept the poverty pledge
  (`test_a_term_of_doing_nothing_keeps_none`).
- The 2017 goldens were recorded again. The others did not move.

Run on 20 December 2026: Rust tests all pass; Python tests 474 run, 1 skipped, all pass, the
balance test as written; goldens: only the 2017 ones moved. Client checks: 59 pass and 2 fail,
the two board checks below (perf_check not run).

### The board

`board_check` fails on the 2017 board (every 2017 scenario shares it). At 1366x768, bringing in
Help with energy bills, in Welfare, moves seven nodes of Health and Education, where at most
five may move: nhs, social_care, alcohol_duty, tobacco_duty, prescription_charge, schools and
culture. With smaller discs for the new Welfare entries the board fails sooner, on the crime
indicator's label against the group ring; with a smaller disc for police officers, on the
emissions and air pollution labels. `board_many_check 2017_conservative --counts=0,60` passes at
the board's own size and fails at 60 policies, at 1366x768 at rest: the crime indicator's label
overlaps the group ring and five groups. `client/scripts/web.gd` is not changed; the layout is
for the lead.

### What is left

- The board layout above.
- Child poverty starts at 23.1%, about 4 points above the published figure, and a point higher
  than before.
- Income tax on the records is £147bn against receipts of £180bn: they hold no savings or
  dividend income.
- Working-age uprating needs the legacy benefits and tax credits in the records; roads need a
  source for what spending does to congestion.

### State of S49.9 (the lead)

S49.9 went to main on 22 December 2026 with S49.10, S49.11 and the board fix (stage S50.1).

## S49.10, as built

The household records brought to the published income tax and poverty, the working-age
benefits put in them, and the third batch of policies. The records are `tools/uk/households.py`
and `tools/uk/make_rules.py` (2017 only); the policies `tools/uk/new_policies.py`, with the hooks
in `tools/uk/years/2017.toml`. Each figure has its source beside it, marked read, search result,
remembered or judgement. `models/uk` did not move.

### The records

Income tax on the records was £147bn against receipts of £180bn, and child poverty 23% against
19%. What was missing, from the Survey of Personal Incomes 2016-17 (HMRC, tables 3.6 and 3.7,
read) and DWP's benefit expenditure tables for 2017/18 (read):

- Savings, property and dividend income (£27.6bn and £65.5bn), drawn by range of total income as
  the survey has them, and dividend tax with its £5,000 allowance and 7.5%, 32.5% and 38.1% rates.
- Large incomes: a Pareto tail above the 99th percentile (index 1.35, fitted to the survey's
  taxpayers from £50,000 up) and a tail of large self-employed profits (104,000 above £150,000).
  Additional-rate taxpayers' income falls as their rate rises, set so a penny yields the ready
  reckoner's £126m (HMRC's 2012 estimate for the 50p rate gave about twice that; remembered).
- Working-age Housing Benefit (£16.7bn), disability and carers' benefits and contributory ESA
  (£20.1bn), each with Northern Ireland's at Great Britain's rate (judgement). Who receives them
  within the poorer part of each group is a judgement.
- Council tax (£31.7bn), taken off income before housing costs as HBAI does.
- Lone parents in work at 67.8% (ONS, read), not the average rate.

| A year, May 2017 | Before | After | Published |
|---|---|---|---|
| Income tax | £147.3bn | £177.9bn | £180.0bn (HMRC receipts; read) |
| 1p on the basic rate | | £4.19bn | £3.93bn |
| 1p on the higher rate | | £1.12bn | £1.02bn |
| 1p on the additional rate | | £126m | £126m |
| Everyone in poverty (BHC) | 19.0% | 16.1% | 16% (HBAI 2016/17; read) |
| Children | 23.1% | 18.3% | 19% |
| Pensioners | 16.4% | 16.8% | 17% |
| Median income, a week | £477 | about £495 | £494 |
| Employee Class 1 and self-employed NI | £58.3bn | £56.9bn | £55.2bn |
| Class 4 | £3.5bn | £3.8bn | about £3.2bn |
| Employer NI | £80.1bn | £77.4bn | £72.5bn |

The penny yields are HMRC's ready reckoner of June 2025 for 2027-28 (read), scaled by income tax
receipts, £180.05bn against the OBR's £378.48bn (read). The 2017 reckoner (a search result, not
opened) gave £4.05bn, £0.84bn and £0.10bn; against it the higher rate is a third too high. The
State Pension share of the benefits bill is now 0.67 (£93.8bn of about £140bn; read), not 0.52.
Self-employed pay is half employees' (0.50, from 0.54) so Class 4 stays near receipts with the
new tail. The economy's income tax beyond the records falls to 2.4% of other income.

### The policies

| Policy | Start, May 2017 | Main effect in the model | Source's size | Source | Kind |
|---|---|---|---|---|---|
| Working-age benefit uprating (new) | Frozen to April 2019 | With prices: £0.94bn a year a point; £2.3bn in 2018-19; child poverty −1.6 points, everyone −0.7 | £0.87bn a point | HM Treasury, Summer Budget 2015 costings: £940m, £2,325m, £3,885m; the step to 2018-19 over the OBR's 1.6% | read |
| Minimum unit price (new) | None | 50p: duty −£0.35bn a year; deaths wholly from alcohol −12.4% by 30 months | sales −3%; deaths −13.4% | Public Health Scotland; Wyper and others, The Lancet 2023 | search result |

The freeze covers Universal Credit's amounts, Child Benefit and working-age Housing Benefit in
the records (they move by a cash index each April), and 13.4% of the benefits bill for what the
records' single means test misses (£18.7bn of tax credits and legacy benefits; DWP and HMRC,
read). Disability, carers' and pensioners' benefits are outside it, as in the law. The price's
effect on deaths builds over about two and a half years (judgement); drinkers think a little less
of the government (judgement). Stances: uprating on the state (0.3), the price on order (0.2).
Capital 1.5 and 0.5.

### Left out

- Disability benefit rates: who receives them in the records is a judgement, and raising them
  moved relative poverty the wrong way. No figure for disabled people's incomes to check it.
- The benefit cap: the records' Housing Benefit is not tied to rent or family size.
- The bank levy, stamp duty and the apprenticeship levy: no figure for their main effect.
- The other grade B rows were not reached.

### Balance

16 seeds a wing. Before is the model at the start of this stage.
The careful plan is the balance test's.

Before:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+0.8) | 15/16 (−0.2) | 0/16 (+1.4) | 2/16 (+1.6) |
| One Nation | 16/16 (+8.8) | 16/16 (+9.3) | 2/16 (+3.3) | 2/16 (+3.0) |
| Brexiteers | 14/16 (+1.1) | 16/16 (+1.5) | 1/16 (+3.0) | 2/16 (+1.8) |
| Labour Moderates | 16/16 (+11.2) | 16/16 (+11.5) | 0/16 (−3.5) | 2/16 (−0.8) |
| Labour left | 16/16 (+11.4) | 16/16 (+11.4) | 0/16 (−3.2) | 0/16 (−8.1) |
| Heartland | 16/16 (+11.0) | 15/16 (+7.2) | 0/16 (−5.8) | 0/16 (−7.4) |

After:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+4.9) | 16/16 (+4.2) | 0/16 (+0.5) | 2/16 (+1.1) |
| One Nation | 16/16 (+11.7) | 16/16 (+12.4) | 1/16 (+3.7) | 2/16 (+2.4) |
| Brexiteers | 16/16 (+5.3) | 16/16 (+5.2) | 1/16 (+2.5) | 2/16 (+1.1) |
| Labour Moderates | 16/16 (+10.3) | 16/16 (+6.3) | 0/16 (−3.6) | 1/16 (−0.3) |
| Labour left | 16/16 (+6.2) | 16/16 (+6.2) | 0/16 (−4.2) | 0/16 (−9.7) |
| Heartland | 16/16 (+10.0) | 16/16 (+8.4) | 0/16 (−6.4) | 0/16 (−8.4) |

With the records rebuilt the party thought about a point less of the government, and the whips
counted the deal one vote short in December 2018: the careful Conservative of seed 2 met an early
election. Two answers a real player would find, both what the government did, fix it; the model
was not changed for it:

- `tests/test_uk2017_balance.py`: the careful player takes the NHS settlement of 3.4% a year, as
  `test_uk2017_terms` already did (S49.6), not the party's favourite.
- `tests/test_uk2017_terms.py`, `DEAL`: the October 2018 Budget cuts taxes for middle earners (it
  raised the personal allowance and the higher-rate threshold a year early).
- `tests/test_world.py`, `HISTORY`: the deal passes with MPs promised a say. With the freeze in
  the law and every Brexit question given its first answer, the Conservatives lost the election of
  May 2019 by half a point of support (0.406 against 0.412), so no one in office met the virus.
  Unfrozen, they won it. The world test is about the shocks of 2020 and 2022, not Brexit.

### Tests

- `tests/test_uk2017_policies.py`: `Records` (income tax within 5% of receipts, the three penny
  yields within 15%, the three poverty rates within a point) and `ThirdBatch` (uprating's cost a
  point within 20%, child poverty and the budget the right way; the price's duty and deaths
  within 20%); both new entries in `Board`.

Expectations changed:

- The two careful answers above.
- The 2017 poverty pledges start from 16.1% and 18.3% with the same cuts in points: below 15% and
  16% (were 18% and 21%). The deficit pledge is below £8bn a year (was £15bn): with the freeze in
  the law the deficit falls to about £14bn by 2022 of itself (the OBR's March 2017 forecast had
  £17bn for 2021-22; remembered); a penny on income tax and VAT takes it to about £5bn.
- The issue bases of poverty and pensions are the new start values.
- The 2017 goldens were recorded again. The others did not move.

### What is left

- The higher rate's penny is a third above the 2017 reckoner (search result), within 15% of the
  2025 one scaled.
- Employer NI is 7% above receipts and Class 4 18%.
- Disability benefits, the benefit cap and the levies, above.

## S49.11, as built

Four faults in the economy put right, and a fourth batch of eight policies. The economy's edits are
in `tools/uk/years/2017.toml` ("Stage S49.11"); the policies in `tools/uk/new_policies.py`, with
their hooks in the same file as the edits. Each figure has its source beside it, marked read,
search result, remembered or judgement. `models/uk` did not move.

### Spending, taxes and output

Output over a year of the game, for each £1 the change costs that year. The figures are the OBR's of
June 2010, unchanged in July 2015 ("Fiscal multipliers", Economic and fiscal outlook, July 2015;
read). The OBR lets them fall to nothing over about five years.

| Change | Before, year 1 | Now, year 1 | OBR, year 1 | Now, year 6 |
|---|---|---|---|---|
| Capital spending | 1.18 | 0.81 | 1.0 | 0.05 |
| NHS and schools | 1.40 to 1.51 | 0.59 to 0.60 | 0.6 | −0.03 to 0.01 |
| NHS, a cut | | 0.72 | 0.6 | −0.04 |
| Benefits | 1.18 | 0.62 | 0.6 | 0.06 |
| VAT | 0.01 | 0.33 | 0.35 | 0.05 |
| Income tax, basic rate | 1.27 | 0.34 | 0.3 | 0.15 |
| Employee NI | 1.15 | 0.33 | 0.3 | 0.14 |
| Employer NI | 1.19 | 0.34 | 0.3 | 0.14 |

Before, the effect was still 0.8 to 1.0 in year six. What was added:

- Households spend 20% of a change in income at first and all of it as it becomes usual, over 30
  months; 68% of a change in benefits (fitted).
- When jobs run above their usual rate, prices and Bank Rate take back room over 18 months, and
  half as much when they run below (fitted).
- Pay that has run ahead of output per worker falls back over a year (fitted).
- VAT raises what households pay, and they buy less.
- `calibrate.py` reads the model's own first month back into it, so each term is nil at the start.

Income tax and NI still move output a little too much in years two to four: 0.4 where the OBR's
path is about 0.2.

With these effects fading, the losses from Brexit were too small. `tools/uk/brexit.py` was fitted
again: a trade deal costs 4.8% of GDP over fifteen years and no deal 7.9% (HM Government, November
2018: 4.9% to 6.7%, and 7.7% to 9.3%).

### Rents and house prices

They read the homes built in a year. Now they read all the homes there are, 23.9 million in England
(Department for Communities and Local Government, March 2017; read).

| | Before | Now | Source |
|---|---|---|---|
| A tenth more homes built, on rents | −3 points a year, each year | −0.1% after one year | |
| 1% more homes, on rents | | −1.7% | −1.5% to −2% (Mulheirn, CaCHE, 2019; read) |
| 1% more homes, on house prices | | −2.1% | −2% (Ministry of Housing, April 2018; read) |

### The records

| A year, May 2017 | Before | Now | Published |
|---|---|---|---|
| Employer NI | £77.4bn | £74.7bn | £72.5bn (HMRC; read) |
| Class 4 | £3.8bn | £3.24bn | £3.23bn (HMRC; read, less Class 2) |
| Income tax | £177.9bn | £176.4bn | £180.0bn |
| 1p on the higher rate | £1,120m | £1,116m | £1,118m |
| 1p on Class 4 | | £291m | £294m |
| Everyone in poverty (BHC) | 16.1% | 16.6% | 16% |
| Children | 18.3% | 19.4% | 19% |
| Pensioners | 16.8% | 16.4% | 17% |

- Employer NI: the relief for workers under 21 and the Employment Allowance were missing.
- Class 4: self-employed pay is 0.445 of employees', from 0.50.
- The higher rate's penny: HMRC's 2017 ready reckoner is withdrawn (410), so its £1,200m for 2019-20
  is a search result. Scaled by income tax receipts, £180.05bn against £193.2bn (HMRC; read), it is
  £1,118m. The £0.84bn that S49.10 set against the model is the first year, when part of the tax is
  not yet paid; the model has no such delay.
- Universal Credit counts the self-employed as earning at least 35 hours at the National Living Wage
  (the minimum income floor; Universal Credit Regulations 2013, regulation 62; read). Without it, low profits drew £2bn too much.

### The policies

| Policy | Start, May 2017 | Money in the model | Published | Main effect in the model | Published | Source (all read) |
|---|---|---|---|---|---|---|
| Stamp duty for first-time buyers | As others pay | −£570m in 2018-19 | −£560m | House prices +0.3% | +0.3% | HM Treasury, Autumn Budget 2017 costings; OBR, November 2017 |
| Business rates | 47.9p, £29.3bn | 0.9 of a point less: −£241m | −£240m | Firms pay it | | HM Treasury, Autumn Budget 2017 costings; OBR, November 2017 |
| Apprenticeship levy | 0.5% | £2.74bn | £2.7bn | Pay −0.3% | −0.3% | OBR, November 2017 and November 2015 |
| Tax inspectors | None extra | 1,300 more bring in £129m, £373m, £645m, £882m in years 2 to 5 | £135m, £360m, £640m, £920m | The yield; cost £41,000 each | | HM Treasury, Summer Budget 2015 costings; HMRC accounts 2017-18 |
| Energy price cap | None | None to the Treasury | | Bills −£37 a household | £1bn over all homes | Ofgem, November 2018 |
| National Living Wage | £7.50 | | | 13% higher: pay +0.42%, prices +0.10%, unemployment +0.16 points in year 1, +0.23 in year 2 | +0.4%, +0.1%, +0.2 | OBR, July 2015, annex B |
| Flood defences | £430m a year | £438m | £433m | 50,000 homes better protected a year | 50,000 | National Audit Office, 2020 |
| Help to Buy | Open | £3.3bn lent a year | £3.3bn | Closed: homes built −10.2% by year 6 | −10.7% | National Audit Office, 2019 |

The living wage raises the pay of low-paid employees of 25 and over, not everyone's. The records hold a
year's pay and not hours, so part-timers on more than the wage cannot be told apart; the gain is
spread over all who earn under £17,000 a year (full time at the 25th percentile of hourly pay,
£8.94; ONS, Annual Survey of Hours and Earnings 2017; read), sized so that total pay rises as the
OBR has it. Help to Buy's loans are in the debt and not in the deficit. What each group thinks of
each policy, the stances and the capital are judgements.

### Left out

- Annual investment allowance: the cost was read (£600m in 2019-20 for a £1m allowance); no
  figure for the investment it brings on its own.
- Maintenance grants: the saving was read (£2.5bn by 2020-21); the figure for students was seen in
  an abstract only.
- Bank levy: no figure for its main effect.
- Local Housing Allowance: no cost figure found.
- Rail fares: the response of journeys was read; the share of fares that is regulated was not found.
- Disability benefits, the benefit cap, Pension Credit, the two-child limit and roads: not taken
  again, as the missing figures were not found. The other grade B rows were not reached.

### Balance

16 seeds a wing, as in S49.10. The table before is S49.10's "After".

Before:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+4.9) | 16/16 (+4.2) | 0/16 (+0.5) | 2/16 (+1.1) |
| One Nation | 16/16 (+11.7) | 16/16 (+12.4) | 1/16 (+3.7) | 2/16 (+2.4) |
| Brexiteers | 16/16 (+5.3) | 16/16 (+5.2) | 1/16 (+2.5) | 2/16 (+1.1) |
| Labour Moderates | 16/16 (+10.3) | 16/16 (+6.3) | 0/16 (−3.6) | 1/16 (−0.3) |
| Labour left | 16/16 (+6.2) | 16/16 (+6.2) | 0/16 (−4.2) | 0/16 (−9.7) |
| Heartland | 16/16 (+10.0) | 16/16 (+8.4) | 0/16 (−6.4) | 0/16 (−8.4) |

After:

| Wing | Careful | Plain | Random | Nothing |
|---|---|---|---|---|
| Conservative Mainstream | 16/16 (+4.1) | 16/16 (+2.7) | 0/16 (+0.3) | 2/16 (+1.4) |
| One Nation | 16/16 (+11.1) | 16/16 (+9.5) | 1/16 (+3.6) | 2/16 (+2.7) |
| Brexiteers | 16/16 (+4.6) | 16/16 (+4.5) | 1/16 (+2.0) | 2/16 (+0.9) |
| Labour Moderates | 16/16 (+8.8) | 16/16 (+4.9) | 0/16 (−3.6) | 1/16 (−0.3) |
| Labour left | 16/16 (+5.0) | 16/16 (+5.0) | 0/16 (−4.2) | 0/16 (−9.8) |
| Heartland | 16/16 (+8.1) | 15/16 (+7.6) | 0/16 (−6.5) | 0/16 (−8.7) |

The model was not changed for it.

### Tests

- `tests/test_uk2017_economy.py` (new): the first year's multipliers within 0.2 of the OBR's, the
  sixth year's under 0.2, and nothing moved at the start.
- `tests/test_uk2017_policies.py`: `FourthBatch` (each within 10%), `Homes`, employer NI and Class 4
  within 3%, the higher rate's penny within 10%, and the eight new entries in `Board`.

Three expectations changed:

- `test_class4`: £294m, from £403m. The old figure scaled receipts that held Class 2.
- `tests/test_uk2017_issues.py`: housing is made worse by planning rules at 0 and a visa threshold of
  £20,000, as planning rules alone now move rents 0.1% in that time. The run is 22 months, from 20,
  and one test reads each cause against the same month of a plain game.
- `tests/test_uk2017_terms.py`, the budget plan: VAT at 21.5%, from 21%. One point left the pledge at
  97%, as VAT now lowers spending.

### Open

- Strict rent controls give the same rents as none: rents rise 1 point less than prices already.
- Income tax and NI fade a little more slowly than the OBR's.
- Business rates change receipts and profits; no published figure was found for jobs or shops closed.
- Employer NI is 3.0% above receipts.

## Verified by the lead, 22 December 2026 (S49.9, S49.10, S49.11 with S50.1)

Run on the merged tree with nothing else on the machine:

- `cargo fmt`, `cargo clippy` and the Rust tests pass.
- 493 Python tests pass. One is skipped; it needs downloads.
- All 15 recorded runs match.
- All 62 client checks pass. The 2017 board has 75 entries.
- The three test plans changed in S49.10 pick a different answer. No pass bar moved.
