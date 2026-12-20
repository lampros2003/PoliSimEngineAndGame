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
