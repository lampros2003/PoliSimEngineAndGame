# Stage S51: the Brexit deal in four parts

Built on 2026-12-22, for the 2017 game only. The 2025 game is unchanged. The owner asked that "the
deal should be realistic, various stages of acceptability to the eu, and various stages of benefiting
the uk". Before this stage the deal was one place on a line from 0 (single market) to 4 (no deal).

## Plan

1. Four parts: trade, money, borders (with the Irish border) and laws. The talks' answers move them.
2. Two gauges: how far the EU accepts the deal, and GDP in the end.
3. Each wing and party judges the parts by its own lines. The count says which part costs votes.
4. A route to a deal for One Nation: a customs union carried with the opposition's votes.
5. One view of all this, on the exit clock's card and on the sheets of the final text and the vote.

## As built

`tools/uk/brexit.py` writes it all into `models/uk2017/brexit/brexit.toml`.

### The parts

Each part has a place from 0 (close to the EU) to 4 (apart).

| Place | Trade | Money | Borders | Laws |
|---|---|---|---|---|
| 0 | Single market | £39bn and yearly payments | Free movement | EU rules and court |
| 1 | Customs union | £39bn | Easy work visas | EU rules on goods |
| 2 | Close partnership | £35bn | EU workers first | EU court on EU law |
| 3 | Free trade deal | £20bn | Free movement ends | Arbitration |
| 4 | World trade terms | Nothing | Free movement ends | No EU role |

The Irish border is an answer of its own: the guarantee for Northern Ireland, or none.

### How far the EU accepts it

`EU_MOST` says how far apart money, borders and laws may stand at each place of trade. A part past
that costs points from 100: 120 a step for money, 60 for trade, 35 for borders and for laws (60 for laws
with no guarantee). Without the guarantee, trade and laws may go no further than 2. The EU signs at
50. The sizes of the costs are judgements; the order is the guidelines' (money, citizens and Ireland
first).

A deal under 50 cannot be signed. When the player signs, each part the EU refuses moves toward its
terms until the score is 50. The whips count that text. The player sees the ring and the upright
before signing. So nothing the EU refuses goes to a vote, and the talks have no dead end.

| Text (trade, money, borders, laws) | EU accepts |
|---|---|
| Single market with all its terms (0, 0, 0, 0) | 100 |
| Single market, free movement ends (0, 0, 3, 0) | under 50 |
| Single market, no EU court (0, 0, 0, 3) | under 50 |
| Customs union (1, 1, 3, 1.5) | 100 |
| Free trade deal with the guarantee (3, 2, 4, 3) | 100 |
| Free trade deal without the guarantee | under 50 |
| Any deal with no money | under 50 |

### GDP in the end

The gauge is the model's own result fifteen years on (`tests/test_brexit_economy.py` holds each
within half a point), against staying in. Trade sets it.

| Deal | Game | Published |
|---|---|---|
| Single market | −1.0% | −1.4% (HM Government, EEA) |
| Customs union | −3.2% | −2.8% (NIESR, by 2030) |
| Close partnership | −4.0% | −3.9% (NIESR, the deal, by 2030) |
| Free trade deal | −4.8% | −4.9% (HM Government) |
| No deal | −7.9% | −7.7% (HM Government) |

HM Government's figures are after 15 years with no change to migration. With no net migration from
the EEA they are −6.7% (free trade) and −9.3% (no deal).

### Who votes how

A wing or party backs the text while its distance from their lines (`LINES`, weighted by how much
each part matters to them) is within their room. The lines and weights are judgements.

- Brexiteers: laws and borders together count for 60%, trade 35%.
- One Nation: trade 70%. Labour's Moderates: trade 75%.
- DUP: the guarantee loses them unless they are bought.

### Winning the opposition's votes

A fifth answer at the vote: a customs union, with EU rules on goods, written with the opposition. It
costs 12 capital, the standing with every wing (most with the right), 30 points of the partners'
support for the Conservatives, and approval among Leave voters. The whip holds fewer of your own MPs,
fewer still the further the deal is from your aim. The shape is that of 1 April 2019, when a customs
union lost by 273 to 276, and of the talks between the parties that followed.

A term played only for a deal, with the other questions answered at random, on seeds 1 to 24:
One Nation reaches one on 11 (10 with the opposition's votes, majorities from 3 to 37; one with its
partners'). It reached none before.

| Wing | First seed to a deal | How |
|---|---|---|
| One Nation | 1 | The opposition's votes |
| Mainstream | 1 | Put to the vote as it stands |
| Brexiteers | 1 (6 in the test) | A say promised to MPs |
| Socialist left | 1 | Partners' votes bought |
| Moderates | 1 | A say promised to MPs |
| Heartland | 1 | Partners' votes bought |

### Balance

In office at the end of the term, of 16 seeds a way of playing. 
| Wing | Before: careful, plain, random, nothing | Now |
|---|---|---|
| Mainstream | 16, 16, 0, 2 | 16, 16, 1, 2 |
| One Nation | 16, 16, 1, 2 | 16, 16, 1, 2 |
| Brexiteers | 16, 16, 1, 2 | 16, 16, 1, 2 |
| Moderates | 16, 16, 0, 1 | 16, 16, 0, 1 |
| Socialist left | 16, 16, 0, 0 | 16, 16, 0, 0 |
| Heartland | 16, 15, 0, 0 | 16, 15, 0, 0 |

`tests/test_uk2017_balance.py` is unchanged and passes.

### A fault found

A question's sheet could wait for good. When a parameter changed while its figures were being worked
out, their reply no longer matched and was let go. The sheet now asks again (`_ask_answers` in
`main.gd`). `world_check` found it.

### Tests

- `tests/test_brexit.py`: the staircase, the gauges against the published figures, the wings' lines
  and the votes lost, the deal with the opposition. "Every answer does what its sheet states" now
  covers the fifth answer.
- `tests/test_wings.py`: One Nation's "deal" is seed 1 (it was None). The Socialist left's "no deal" is seed
  2 (it was 3: there even the answer with the fewest votes now passes the deal).
- `client/tests/brexit_check.gd`: the four parts, both gauges and the count on the clock's card and on
  the two sheets, as the model has them, with no scroll on the sheets at 1366x768.
- The goldens, 2017 and 2025, are the same: their 24 steps run without the Brexit deck.

## Sources

Read:

- European Council, guidelines of 29 April 2017 (EUCO XT 20004/17): the four freedoms are
  indivisible; one financial settlement; no hard border in Ireland; a free trade agreement cannot
  amount to taking part in the single market, and needs a level playing field.
- European Commission, slide by Michel Barnier for the European Council of 15 December 2017
  (TF50 (2017) 21): the steps from Norway to no deal, and the UK red line that rules out each.
- Joint Report of 8 December 2017: paragraphs 38 (the court), 49 and 50 (Ireland) and those on the
  settlement.
- HM Government, explainer for the Withdrawal Agreement, 14 November 2018, in part: £35bn to £39bn;
  the single customs territory.
- HM Government, "EU Exit: Long-term economic analysis", November 2018: the tables.
- NIESR, "The Economic Effects of the Government's Proposed Brexit Deal", 26 November 2018: the table.
- De Rynck's chapter on the Barnier staircase: the summary only.

Not read:

- The Withdrawal Agreement of November 2018: opened and searched, not read through.
- The Commons' division lists of 27 March and 1 April 2019: the totals are from search results.

## Open

- GDP follows trade alone. Free movement has its own effect on migration, but the gauge does not
  count it.
- The exit clock's card scrolls at 1366x768, as it did before.

## Verified by the lead, 22 December 2026

Run on S51 merged with S49.9 to S49.11 and S50.1, with nothing else on the machine:

- `cargo fmt`, `cargo clippy` and the Rust tests pass.
- 497 Python tests pass. One is skipped; it needs downloads.
- All 15 recorded runs match.
- All 62 client checks pass. `brexit_check` takes 144 s for the Conservatives.
