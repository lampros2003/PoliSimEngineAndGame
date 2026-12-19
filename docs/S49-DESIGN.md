# Stage S49: real policies, the National Taboo, and elections by the state of the country

Written on 2026-12-19, after the owner played the 2017 game in the browser. A research and
design pass: nothing here is built yet. It covers the 2017 game (`models/uk2017`); the 2025
game (`models/uk`) stays frozen, so every change to a generator in `tools/uk` is made for the
2017 year only and the 2025 model must come out byte for byte the same.

## What the owner asked for

After playing: "actual policies that are realistic but not overly show, i.e. not just putting
a small nonsense policy that is uk only for show, but actual things. We should have policies,
as normal, and a category of policy that should be called National Taboo, i.e. a policy a
nation cares a lot about that does not necessarily carry salience in any other country, i.e
NHS waiting list ... Also we need to have more policies, quite a lot more actually, again in
the correct manner actual stuff born out from data."

On elections: "Pledges matter but the overall state of the country should be most important!!
crime unemployment etc, matter irrelevant of pledges, voters care about what they care about,
we have the households, they should have beliefs and vote accordingly, pledges merely increase
the salience of an issue, and cause general dislike if broken."

He also named three faults seen in play: productivity reads "100"; the months to the Brexit
exit day are drawn as if policies moved them; the tuition fee cap moves things that make no
sense.

## How to read the sources

A figure called a source here was read in this session: the publisher, the title and the
year are given, and "(read)" where the page itself was opened. "(search result)" means the
figure was read in a search engine's summary of the page and the page was not opened.
"(from memory, check)" means no page was read and the figure must be checked before it is
used. "In hand" means the file is already in the repository (`models/uk/data/MANIFEST.toml`).

Hosts that refused this session, not worked around: the British Election Study's site (403),
the Institute for Fiscal Studies' site (403), Positech's mod guide for Democracy 4 (503), and
HMRC's 2017 ready reckoner tables on the old gov.uk paths (410 Gone). The 2017 ready reckoner
is reached below through HMRC's current bulletin, scaled by the 2017-18 receipts in hand.

## How policies work now (what was read)

- **A lever** (`[lever.x]`) has a type, a unit, a `default` (its May 2017 setting), a `range`,
  a `leaning` and a `capital_weight`. A bill costs 5 capital plus 60 for moving a lever across
  its whole range, in proportion, times the weight (`capital.toml`). Capital is earned at 1.5
  a month, up to 5 more with the party's rating (read from 28% to 56% in 2017), 2 more in a
  Parliament's first year, and held at most at 100.
- **Its effects** go through one neutral term per channel, zero or one at the 2017 setting:
  `policy_duties`, `policy_charges`, `policy_purchases`, `policy_investment`,
  `policy_subsidies`, `policy_benefits`, `homes_policy_level`, `household_emissions_factor`,
  `policy_migration_factor`, `health_demand_factor`, `crime_policy_level`
  (`models/uk/POLICIES.md`). Lags are states that follow a target over a stated number of
  months (prisons 24, crime 12, attainment 24, homes 24, productivity about 60).
- **Tax and benefit levers** in `households/rules.toml` are applied to each household record
  (income tax, National Insurance, Child Benefit, Universal Credit, State Pension age): they
  need no effect size, only the rules of the period. The records have ages, earnings,
  self-employment, private and State Pension, and children. They do not have hours worked,
  housing costs, tenure, disability or wealth; tenure and motorists are estimated groups.
- **The voters' reaction** to a lever comes three ways: its direct effect on a household's
  income; its groups' reactions (`policy_standing`, `group_laws.toml`); and the stances
  (`beliefs.toml`): every lever is tagged with the stances it moves (state or market, liberty
  or order, green, the nation), and the six belief groups gain or lose 0.25 of utility for a
  clear move toward or away from their end, saturating at one move.
- **How the sizes were set.** `models/uk/POLICIES.md` says it plainly: "Most sizes are
  judgements: the published evidence gives the 2024 levels and a few elasticities, rarely the
  effect of a policy on an outcome in this model's terms." The 2017 values are edits in
  `tools/uk/years/2017.toml`, many marked "remembered".
- **The board.** 11 areas (Economy, Tax, Welfare, Health, Education, Law and order,
  Transport, Environment and energy, Housing, Foreign and trade, Brexit) hold 56 policies,
  built from 85 levers; 88 levers are the player's (11 Scottish income tax levers are hidden).
  A policy with an `off` setting that stands there in May 2017 is not on the board: the Add
  policy sheet offers it. The board has no folding of an area today.

### How Democracy 3 and 4 organise policies

Read: Democracy 3's store page (Steam, read): "each individual voter is a mixture of a subset
of the 21 different voter groups". Wikipedia's article on the series (read): the player works
in seven areas, "tax, economy, welfare, foreign policy, transport, law and order and public
services", with sliders for funding, a tax's level or a law's reach; changes cost political
capital, earned by loyal ministers; situations are "ongoing conditions"; before an election
the player makes two promises, and promises not kept raise cynicism. Positech's blog (Cliff
Harris, post 6134, read): "Like all Democracy 4 policies, these are not as specific as they
sound, but represent a whole 'area' of legislation." The number of policies, about 120 to 170
across the two games, is from memory, check (the mod guide that would give it refused).

Two lessons taken: a policy is an area of law with a slider, not a single clause; and seven or
so areas carry the whole of government. Both games' policies are generic, so a game set in one
country has nothing that marks what that country cares about most. The National Taboo fills
that gap.

## 1. Audit of every current policy

The 56 policies on the 2017 board, area by area. "Real" asks whether a government of the
period held it as a first-order instrument. "Set from" is how its effect sizes were chosen,
from `models/uk/POLICIES.md` and the TOML. Verdicts: **keep**; **keep, re-ground** (with what
data); **split**; **merge** (into what); **cut**; **taboo** (moves to the National Taboo).

| # | Policy (levers) | Real 2017 instrument? | Effects set from | Verdict |
|---|---|---|---|---|
| 1 | Public investment (`public_investment_bill`) | Yes: gross public investment, £96.8bn | National accounts (in hand); multiplier through the model's demand | Keep, re-ground on PESA 2017-18's capital spending by function (in hand) |
| 2 | Subsidies to business (`subsidies_bill`) | An aggregate, not an instrument | National accounts total | Merge into Industrial strategy funding (new, below) |
| 3 | Running the government (`spending_general`) | Yes, as general public services | PESA function 01 (in hand) | Keep, re-ground: name it Civil service and running costs |
| 4 | Public sector pay (`public_pay_settlement`) | Yes: the 1% cap of 2017 | Pay bill £185bn a year (in hand); reactions hand-set | Keep |
| 5 | Trade union law | Yes: Trade Union Act 2016 | Strike days hand-set | Keep, re-ground on ONS labour disputes; take in row 6 |
| 6 | Limits on strikes | Minimum service levels are 2023 law | Hand-set | Merge into Trade union law as its third level |
| 7 | Research grants (`rd_grants`) | Partly: R&D tax credits and grants | Hand-set | Keep, re-ground as R&D tax credits (HMRC R&D statistics) |
| 8 | Income tax (7 levers) | Yes | Household rules: exact | Keep |
| 9 | National Insurance (10 levers) | Yes | Household rules: exact | Split into employee, employer and self-employed: three politics |
| 10 | VAT | Yes | Calibrated share of spending taxed | Keep, re-ground on HMRC: 1 point raises £8.8bn in 2026-27 (read), scaled |
| 11 | Corporation tax | Yes | Tax base share | Keep, re-ground on HMRC: 1 point £3.6bn in 2026-27 (read), scaled |
| 12 | Council tax (`council_tax_bill`) | Partly: the referendum limit on rises | Total bill | Keep, re-ground as the limit on Band D rises |
| 13 | Wealth tax | Not proposed by a main party in 2017 | Hand-set (£ estimate) | Keep as grade C (a real instrument; thin evidence) |
| 14 | Universal Credit (9 levers) | Yes | Household rules: exact | Split into rates, taper and two-child limit |
| 15 | Child Benefit (4 levers) | Yes | Household rules: exact | Keep |
| 16 | Pensions and benefits (`benefits_bill`) | An aggregate | National accounts total | Re-ground: State Pension uprating and Pension Credit become policies; the rest stays an aggregate the player does not set |
| 17 | State Pension age | Yes | Household rules: exact | Keep |
| 18 | Unemployment benefit (`benefit_per_unemployed`) | No: JSA is folded into UC | Calibrated | Merge into Jobcentre support and sanctions |
| 19 | Winter Fuel Payment | Yes, £2.0bn (NAO 2018, read) | Hand-set reactions | Taboo (the pensions promise) |
| 20 | Help with energy bills | Not a 2017 instrument | Hand-set | Cut; the 2017 instrument, the energy price cap, is new below |
| 21 | The NHS (`spending_health`) | Yes | PESA (in hand); service level | Keep, re-ground: tie it to the waiting list (NHS England RTT, in hand) |
| 22 | Social care | Yes | PESA (in hand) | Keep |
| 23 | Alcohol duty | Yes | HMRC receipts; elasticity HMRC WP16 | Keep; to the Tax area |
| 24 | Tobacco duty | Yes | HMRC receipts; elasticity an estimate | Keep; to the Tax area |
| 25 | Sugar levy | Yes, from April 2018, £240m | Hand-set | Cut: small, and little that a voter weighs moves |
| 26 | Prescription charge | Yes, England, £600m | Hand-set | Merge into NHS charges (taboo line) |
| 27 | Schools and universities | Yes | PESA (in hand) | Split into schools, and further education and skills |
| 28 | Culture and sport | Yes | PESA (in hand) | Keep |
| 29 | Tuition fee cap | Yes, £9,250 | Hand-set (unrepaid share 0.3) | Keep, re-ground: what it moves is wrong today (below) |
| 30 | Free school meals | Yes | Hand-set costs | Keep |
| 31 | Free childcare | Yes, 30 hours from September 2017 | Hand-set | Keep |
| 32 | Police, courts and prisons | Yes | PESA; police elasticity 0.3 | Split into police; prisons and probation; courts and legal aid |
| 33 | Sentencing | Yes | MoJ projections; hand-set | Keep |
| 34 | Drinking age | Not live in 2017 | Hand-set from US studies | Cut: a show policy |
| 35 | Cannabis law | Lib Dem manifesto 2017 | Hand-set (£1bn estimate) | Keep as grade C |
| 36 | Identity cards | Scrapped in 2010; not live | Hand-set | Cut |
| 37 | Roads and railways | Yes | PESA (in hand) | Split into roads, and rail investment |
| 38 | Fuel duty | Yes | OBR receipts; elasticity a judgement | Taboo |
| 39 | Extra electric car grant | Yes: the plug-in car grant | Hand-set | Keep |
| 40 | Bus fare cap | Not a 2017 instrument | Hand-set | Merge into Bus support |
| 41 | Public ownership of rail | Labour manifesto 2017 | Hand-set | Keep as grade C |
| 42 | Congestion charging | A local power, not national | Hand-set | Cut |
| 43 | Carbon price | Yes: carbon price support, £18 a tonne (HMRC 2025 table, read) | Hand-set | Keep, re-ground as the carbon price floor |
| 44 | Petrol car ban | Yes: 2040, July 2017 | Hand-set | Keep |
| 45 | Home insulation | Yes: the Energy Company Obligation | Hand-set | Keep |
| 46 | Onshore wind | Yes: subsidy ended 2015 | Hand-set | Keep |
| 47 | Farm support | Yes: CAP payments | Hand-set | Keep, re-ground: the DUP agreement keeps "the same cash total" (read) |
| 48 | Housing and local environment | Partly | PESA (in hand) | Keep, re-ground as the grant to councils |
| 49 | Planning rules | Yes | Hand-set (7.5% a step) | Keep; the green belt splits off as a taboo |
| 50 | Social housing | Yes: Affordable Homes Programme | Hand-set cost a home | Keep |
| 51 | Rent controls | Labour 2017 (capped rises) | Hand-set | Keep as grade C |
| 52 | Defence | Yes; NATO 2% in the DUP agreement (read) | PESA (in hand) | Keep |
| 53 | Trade barriers (4 levers) | No: trade policy is the EU's until exit | Trade model | Merge into the Brexit aim; a tariff schedule only after exit |
| 54 | Overseas aid | Yes: 0.7% of GNI in law since 2015 | National accounts | Keep, re-ground as the share of national income |
| 55 | Visa salary threshold | Yes: £30,000 from April 2017 | Hand-set | Keep |
| 56 | Brexit aim | Yes | The Brexit events | Keep |

Tally: 38 kept as they stand or re-grounded, 5 split, 6 merged, 5 cut (help with energy bills
among them, replaced by the price cap), 2 moved to the National Taboo. Every kept policy keeps
its place in the hashes until the stage that touches it.

### Three faults the owner named

- **Productivity reads 100.** It is an index with May 2017 as 100 (`statistics.toml`,
  `state.productivity`). Show its change since May 2017 in per cent ("+1.2%"), the form a
  reader understands, and keep the index inside.
- **The months to exit day are drawn with links.** The count is set by the Article 50 date
  and by an extension; no policy moves it. A statistic with no policy among its causes is
  drawn with no links; mark such rows `fixed` in `[play.web]` so the board leaves them out of
  the cause and effect lines.
- **The tuition fee cap.** Today it reaches public purchases (the unrepaid share, put at 0.3,
  a judgement) and so output, and students' numbers. What it should reach: universities'
  income per student, the public cost of loans never repaid, graduates' repayments, and the
  young and their parents. Nothing at school. The re-grounded row is in part 4.

## 2. What makes a policy belong

A policy is on the board when all of these hold:

1. A UK government of the period could set it by law, budget or regulation.
2. It moves, at first order, something voters weigh (a figure in part 5) or the budget by at
   least about £0.5bn a year at a plausible setting.
3. Its main effect size can be taken from published evidence: an official costing, a
   ready reckoner, an evaluation or a peer-reviewed estimate.
4. It costs something real: money, a group that loses, or a party that opposes it.
5. Another country's game would have its like. If not, it is a National Taboo or it stays out.

## 3. The National Taboo

### What it is

A National Taboo is an issue that carries far more political weight in this country than its
size would give it in another country. It is one mechanism: **a taboo raises the weight voters
put on one issue, and it may draw one line on one policy that voters treat as a sharp blow to
that issue when it is crossed.**

So a taboo is a mark that sits on an issue (a statistic, such as the NHS waiting list) and,
where the evidence shows a line, on one policy (such as charging for a GP visit). The owner's
example, the waiting list, is a figure; fuel duty is a policy; both fit the one form.

### The evidence for 2017 and the set chosen

Salience was taken from two Ipsos sources (read):

- Ipsos, "Ipsos Issues Index: 2017 in review" (2018): across 2017 the NHS was named among the
  most important issues by 48%, Brexit 46%, immigration 26% (40% in 2016), education 21%, the
  economy 21%, defence and terrorism 21%, housing 17%, poverty and inequality 15%. As the
  single most important issue, Brexit 31% and the NHS 14%. The NHS was named by 55% in Wales.
  Devolution by 2% nationally and 13% in Scotland. Immigration by 39% of Conservatives.
- Ipsos, "The NHS has been the biggest issue for Britain over the past 50 years" (October
  2024): over 1974 to 2024 the NHS averaged 32%, unemployment 30%, education 20%, crime 19%,
  immigration 19%; the NHS's peak was 72% (February 2002), immigration's 56% (September 2015).

And from what governments did (read): the Conservative and DUP agreement of June 2017 (gov.uk):
"there will be no change to the Pensions Triple Lock and the universal nature of the Winter
Fuel Payment", after the Conservative manifesto had proposed a double lock and means-testing
(search result). OBR, "Fuel duties" (tax by tax page): the main rate frozen at 57.95p since
Budget 2011, with the planned rises cancelled "almost every year from 2012 to 2021".

The set for 2017, five taboos:

| Taboo | Issue it weighs | Line on a policy | Evidence |
|---|---|---|---|
| **The NHS** | The waiting list (NHS England RTT: 3,973,736 waiting at the end of May 2017, in hand) | Charges to see a GP or for hospital care (NHS charges above prescriptions) | Top issue over 50 years (Ipsos 2024, read); 48% in 2017 (Ipsos, read) |
| **The pensions promise** | Pensioners' incomes | State Pension rising by less than the triple lock; the Winter Fuel Payment means-tested | DUP agreement (read); the manifesto plan dropped (search result) |
| **Fuel duty** | Motoring costs | Any rise in the main rate | Frozen since 2011 by every government (OBR, read) |
| **Care and the family home** | What families pay for care | Counting the home's value for care at home, or lowering the means-test floor | YouGov: the only Conservative policy recalled by more than a fifth of voters (search result; the page now gives 404); the first manifesto U-turn of a campaign (search result). Against: Kingman, Intergenerational Foundation (February 2018, read), finds in the BES no loss of older voters: Conservative support over 70 rose from about 40% to about 60% |
| **The green belt** | (none: a line only) | Releasing green belt land for building | Ipsos for The Economist (August 2023, read): 60% in England would keep the green belt "even if it restricts the country's ability to meet housing needs", 21% the other way; Ipsos for CPRE (July 2015): 64% to 17% (search result) |

Left out, and why:

- **Immigration numbers.** Highly salient (26% in 2017, 56% at the 2015 peak), but salient in
  many countries alike, so it is an ordinary issue with a large weight in part 5, not a taboo.
  The "tens of thousands" target is a pledge (it is one already).
- **The Union and Scotland.** Salient in Scotland only (13% against 2%, Ipsos 2017, read). A
  taboo with a regional weight is possible in the mechanism below, but the line splits Scottish
  voters both ways. Left for a Scotland pass.
- **The Northern Ireland border.** In the 2017 game it lives in the Brexit events and the DUP's
  votes; a second system for it would double count.
- **Fox hunting.** A live 2017 manifesto line, but its salience is low and the figures found
  disagree (a YouGov summary read here gave numbers that contradict its own headline). The
  clearest case of a small policy for colour. Out.
- **BBC licence fee, monarchy, capital punishment, gun law, Trident, grammar schools.** None
  appears in the 2017 issues read; each is either settled across the main parties or of low
  weight. The licence fee, Trident and grammar schools are ordinary policies below (grade C).
- **Inheritance tax and council tax revaluation.** Governments avoid both (council tax bands in
  England still rest on 1991 values, from memory, check), but no salience figure was found.
  Ordinary policies below.

### What it does in the model

For each taboo `k`, declared on issue `i` and, if it has one, on a line on lever `l`:

- **Weight.** The issue's weight in every voter's choice is multiplied by `1 + taboo_weight`
  (part 5, `m_i`). For the NHS, 1.0 (the waiting list counts twice what its Ipsos share alone
  gives); for the pensions promise, 1.0 among pensioners and 0.25 among the rest; for fuel
  duty, 1.0 among motorists and the countryside. These are judgements to test against the
  targets in part 5, sized so that a taboo alone never moves the national share by more than
  2 points over a term.
- **The line.** Crossing the line counts in the issue's measure as a fixed blow, `taboo_blow`,
  as if the issue had worsened by that much (for the NHS, as if the waiting list had grown a
  tenth). The blow stays while the line is crossed and fades over 24 months once it is not. It
  needs no new kind of effect: it is one more term in the issue's measure.
- **Capital.** A bill that crosses a line costs twice its capital (`taboo_capital = 2`). That is
  the whole of the cost to touch: no separate penalty.
- **Holding it.** No reward for leaving a taboo alone. The reward is that the issue's weight
  works for a government that improves it (shorter waits are worth twice as much).

By party and wing: the weight is by voter group (pensioners, motorists, the countryside,
everyone), so it falls on each party through its own voters; nothing is set by party. The
party's own MPs dislike a crossed line as they dislike any policy against their wing (the
cabinet's and wings' existing reactions); a line is tagged with the stance it crosses so that
the wings react as they do to stances.

### On the board

- One area named **National Taboo**, set on the rim like any other, holding the taboo policies
  (fuel duty, State Pension uprating, Winter Fuel Payment, NHS charges, paying for care,
  green belt release) and the taboo statistics (the waiting list). Search still finds them by
  their usual area's words (`also`).
- Each taboo node wears one new mark, a broad ring in the main red's family set outside its
  own ring; and a policy whose line is crossed shows the mark broken, as rule 17 draws the
  worse. The mark is measured for four kinds of sight before use (rule 23). No explainer text:
  a policy's popup shows its line as a figure on its scale ("Line: any rise") and the extra
  capital in the bill's cost, as rule 27 asks.

### How a modder declares one

In a model file, in the `docs/MODDING.md` style:

```toml
# A National Taboo: an issue that weighs more here than elsewhere, and a line on one policy.
[taboo.nhs]
label = "The NHS"
issue = "waiting_list"                 # an issue of [dim.issue]; its measure moves votes
weight = { all = 1.0 }                 # extra weight, by group key ("all" for everyone)
line = { lever = "nhs_charges", above = 0.0 }   # crossed while the lever is above 0
blow = 0.10                            # crossing counts as the issue worse by a tenth
capital = 2.0                          # a bill that crosses the line costs twice
```

A taboo with no line leaves out `line`, `blow` and `capital`. The generator writes, for each
taboo, a `taboo_<name>_crossed` row, its fading blow as a state, and its weight into the issue
weights; the client reads `[taboo]` to build the area and the mark. A mod for another country
declares its own (Germany's might be the debt brake; that is the modder's evidence to bring).

## 4. The new policy list

Counted as policies on the board, as the player sees them (one policy may hold several levers,
as Income tax does). Now: 56 policies from 88 levers. Proposed: **108 policies**, of which 6 sit
in the National Taboo area.

Columns: **Range; May 2017** gives the start and its source. **Effect and size** gives the
main effects and where the size comes from. **Gains / loses** names the game's groups (the
belief groups, pensioners, the young, low incomes, parents, motorists, home owners, renters,
public sector, trade unionists, farmers, countryside, town). **Cap, lag** is the capital weight
and the months the effect takes. **Model** says what exists or must be added. **St**: K kept,
R kept and re-grounded, S split from a kept policy, M the new home of merged ones, N new.
**Gr**: A data in hand or openly published and the model ready; B published evidence, a new
variable needed; C worth having, evidence thin.

HMRC ready reckoner figures are from HMRC, "Direct effects of illustrative tax changes
bulletin" (June 2025, read), for 2026-27; for 2017 each is scaled by that tax's 2017-18
receipts against 2026-27's (HMRC receipts tables, in hand). Where a policy is applied to the
household records, the records give the yield and the ready reckoner checks it.

### Tax (24)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Income tax | Rates and thresholds outside Scotland | Basic 0-40%, 20%; higher 40%; additional 45%; allowance £11,500; higher rate from £45,000 (HMRC rates 2017-18) | Exact on records; check: 1p basic £6.9bn, 1p higher £1.6bn, additional +1p yields £145m (HMRC 2025, read) | All earners; capitalists against rises | 2, 1 | Ready | K | A |
| 2 | Employee National Insurance | Class 1 employee rate and thresholds | 0-20%, 12%; from £8,164 | 1 point £5.35bn (HMRC 2025, read) | Workers; not pensioners | 2, 1 | Ready | S | A |
| 3 | Employer National Insurance | Class 1 employer rate | 0-20%, 13.8% | 1 point £11.15bn (HMRC 2025, read); passed to pay over time (a judgement; OBR assumes most, from memory, check) | Capitalists, business confidence | 2, 1 to 24 | Ready; pass-through to pay to add | S | A |
| 4 | Self-employed National Insurance | Class 4 rates | 0-15%, 9% | 1 point £440m (HMRC 2025, read). The March 2017 rise to 10% was withdrawn within a week (from memory, check) | Self-employed | 1, 1 | Ready | S | A |
| 5 | VAT | Standard rate | 10-25%, 20% | 1 point £8.8bn (HMRC 2025, read); to prices at once | All; low incomes most as a share | 2, 1 | Ready | K | A |
| 6 | VAT on home energy | The reduced rate on domestic fuel | 0-20%, 5% | 1 point of the reduced rate £490m (HMRC 2025, read; it covers more than fuel); energy bills | Pensioners, low incomes | 0.8, 1 | Energy bills row exists | N | A |
| 7 | Corporation tax | Main rate | 10-35%, 19% (April 2017) | 1 point £3.6bn (HMRC 2025, read); business investment (tax base share exists) | Capitalists | 2, 12 | Ready | K | A |
| 8 | Capital gains tax | Rates on gains | 10-45% higher rate, 20% | Higher rate +10 points loses £540m to £3.6bn a year as sales are held back (HMRC 2025, read) | High incomes, capitalists | 1, 1 | New receipts row | N | A |
| 9 | Dividend tax | The tax-free dividend allowance | £0-10,000, £5,000 (cut to £2,000 from April 2018, from memory, check) | £100 of allowance £70m (HMRC 2025, read) | Company owners, self-employed | 0.5, 12 | New receipts row | N | A |
| 10 | Inheritance tax | Rate and thresholds | 20-60%, 40%; £325,000 band; home band £100,000 from April 2017 (from memory, check) | 1 point £105m to £290m; band +£5,000 costs £60m to £165m (HMRC 2025, read) | Home owners, pensioners, conservatives | 1, 12 | New receipts row; home owners exist | N | A |
| 11 | Stamp duty on homes | Rates on buying a home, and the 3-point surcharge on second homes | Main bands 0-12%; surcharge 0-6%, 3% (April 2016) | 5% band 1 point £685m to £775m (HMRC 2025, read); house prices and sales (Best and Kleven, LSE, from memory, check) | Home buyers, landlords; renters gain a little | 1, 6 | Transactions row to add | N | B |
| 12 | Council tax | Limit on a council's Band D rise before a referendum | 0-10%, 2% plus 3% for adult social care (from memory, check) | Bill £31.7bn (in hand); a point £0.3bn; social care funding | Home owners, pensioners | 1, 12 | Ready (bill exists) | R | A |
| 13 | Council tax revaluation | Bands revalued, or a tax in proportion to value | None (1991 values), revalue, proportional | Winners and losers by region (London and the South pay more); revenue neutral. Wales revalued in 2005 (from memory, check) | South and London lose, North gains | 1.5, 24 | Region and home owners exist; values by region to add | N | C |
| 14 | Business rates | The multiplier on rateable values | 30-60p, 47.9p (from memory, check) | Receipts about £25bn (from memory, check: HMRC receipts in hand do not hold it; MHCLG does) | Small businesses, high streets | 1, 12 | Receipts row; business confidence | N | B |
| 15 | Alcohol duty | Duty on drinks, as a multiple of 2017 rates | 0.5-2, 1 | 1% of beer, wine and spirits £105m (HMRC 2025, read); elasticity -0.5 (HMRC WP16, in POLICIES.md) | Drinkers | 0.6, 3 | Ready | K | A |
| 16 | Tobacco duty | Duty on tobacco | 0.5-2, 1 | 1% £5m to £15m (HMRC 2025, read): rises raise little; smoking falls | Smokers | 0.4, 6 | Ready | K | A |
| 17 | Vehicle excise duty | Yearly car tax | -50% to +100% | £5 on every car £205m (HMRC 2025, read) | Motorists, countryside | 0.6, 1 | Motorists exist | N | A |
| 18 | Air passenger duty | Tax on flights | 0-2 times 2017 | £1 on the reduced rate £115m (HMRC 2025, read) | Travellers; environmentalists for | 0.4, 1 | Receipts row | N | A |
| 19 | Pension tax relief | Relief on pension saving at the marginal rate, or flat | Marginal (2017), flat 30%, flat 20% | Gross relief about £38bn a year (HMRC private pension statistics, from memory, check) | High incomes lose under flat | 1.5, 12 | Record pensions exist; contributions to add | N | B |
| 20 | Bank levy | Tax on banks' balance sheets | 0-0.4%, 0.17% (from memory, check) | Receipts about £3bn (from memory, check) | Capitalists; finance | 0.8, 1 | Banks sector exists | N | B |
| 21 | Tax collection | HMRC's compliance spending | -20% to +50% | Tax gap about £33bn in 2016-17 (HMRC measuring tax gaps, from memory, check); OBR scores yields of compliance spending (from memory, check) | Little loss to anyone; capitalists against | 0.5, 24 | Receipts factor to add | N | B |
| 22 | Apprenticeship levy | Tax on pay bills over £3m | 0-1%, 0.5% from April 2017 (from memory, check) | Receipts about £2.5bn (from memory, check); apprenticeship starts | Large employers; the young | 0.6, 12 | Receipts row; skills row | N | B |
| 23 | Wealth tax | Yearly tax on the largest wealth | 0-3%, none | Avoidance and yield: Wealth Tax Commission, final report (2020, from memory, check) | Richest; socialists for | 1, 12 | Wealth to add to records | K | C |
| 24 | Investment allowances | Annual investment allowance on plant and machinery | £0-1m, £200,000 (from memory, check) | Business investment; cost by OBR costing (from memory, check) | Business; capitalists | 0.6, 12 | Investment demand exists | N | B |

Fuel duty, the 25th tax, is in the National Taboo.

### Welfare and pensions (13)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 25 | Universal Credit rates | Standard allowances and child element | 0-2 times, as 2017 (£317.82 single, 25 or over) | Exact on records | Low incomes, out of work | 1.5, 1 | Ready | S | A |
| 26 | Universal Credit taper | Rate of withdrawal and work allowance | 40-80%, 63%; work allowance £397 | Exact on records; work incentives | Low-paid in work | 1, 1 | Ready | S | A |
| 27 | Two-child limit | Children who count for the child element | 2 to none, 2 from April 2017 | Exact on records | Large families; child poverty | 1, 1 | Ready | S | A |
| 28 | Working-age benefit uprating | Rise each April: frozen, prices, or earnings | Frozen 2016 to 2020 (from memory, check) | Exact on records: rates follow the chosen index | Low incomes; capitalists for the freeze | 1.5, 12 | Uprating factor to add (rules) | N | A |
| 29 | Benefit cap | The most a household may get | £257 single and £384 couple a week outside London, from November 2016 (NAO 2018, read) | Hits those with high rents; needs housing costs | Renters out of work, London | 1, 1 | Housing costs to add | N | B |
| 30 | Housing support | Local Housing Allowance: rent covered at a percentile | 20th to 50th, 30th (frozen) (from memory, check) | Rent support; homelessness | Renters on low pay | 1, 6 | Housing costs to add | N | B |
| 31 | Disability benefits | PIP and ESA: rates and how strict the assessment is | Level: stricter, as 2017, looser | PIP £8.6bn, ESA £15.4bn in 2017-18 (NAO 2018, read) | Disabled people and carers | 1.5, 12 | Disability to add to records | N | B |
| 32 | Carer's Allowance | Weekly rate | 0.5-2 times, £62.70 (from memory, check) | Cost about £2.8bn (NAO 2018 chart, read; label unclear, check) | Carers | 0.5, 1 | Carers to add | N | C |
| 33 | Child Benefit | Rates and the high income charge | As 2017: £20.70 eldest, £13.70 others | Exact on records; £1 a week on the first child £335m (HMRC 2025, read) | Parents | 1, 1 | Ready | K | A |
| 34 | State Pension age | Age the pension starts | 60-70, 65 rising | Exact on records | Mid-life; pensioners | 1.5, 1 | Ready | K | A |
| 35 | Pension Credit | Guarantee credit level | 0.8-1.3 times, £159.35 single (from memory, check) | Cost £5.4bn in 2017-18 (NAO 2018, read); pensioner poverty | Poorest pensioners | 0.8, 1 | Pensions on records; rule to add | N | A |
| 36 | Jobcentre support and sanctions | Work coaches and how hard sanctions bite | Light, as 2017, strict | Employment of claimants; the NAO's 2016 study found effects mixed (from memory, check) | Out of work; conservatives for strict | 0.6, 12 | Unemployment exists | M | C |
| 37 | Universal Credit roll-out | Pace of moving claimants to UC, and advance payments | Slow, as 2017, fast | Hardship in the first weeks; savings (NAO, Rolling out Universal Credit, 2018, from memory, check) | Low incomes | 0.8, 6 | Caseload to add | N | C |

State Pension uprating and the Winter Fuel Payment are in the National Taboo.

### Health and care (7)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 38 | NHS budget | Health spending | 0.8-1.3 times 2017 | Treatments and so the waiting list (NHS England RTT, in hand: referrals and treatments by month) | Everyone; pensioners most | 3, 6 | Ready; tie service level to treatments | R | A |
| 39 | NHS training places | Nursing and medical places; the nurse bursary (ended August 2017, from memory, check) | Bursary or loans; places 0.8-1.5 times | Staff in 3 to 6 years, so treatments | The young; public sector | 0.8, 36 | Staff row to add | N | B |
| 40 | Mental health share | Share of NHS spending on mental health | As 2017, +1, +2 points | Thin evidence on outcomes | Young; low incomes | 0.5, 12 | Little | N | C |
| 41 | Social care funding | Adult social care | 0.8-1.5 times | Delayed discharges and so treatments (NHS England, from memory, check) | Pensioners, families | 3, 6 | Ready; link to NHS to add | K | A |
| 42 | Minimum unit price for alcohol | Floor price a unit in England | None, 50p, 70p | Sales -3%, alcohol-specific deaths -13.4% in Scotland (Public Health Scotland 2023, in POLICIES.md) | Heavy drinkers; low incomes | 0.5, 12 | Alcohol rows exist | N | B |
| 43 | Public health grant | Councils' public health budget | 0.8-1.5 times | Smoking, drugs, sexual health; weak evidence | Low incomes | 0.5, 24 | Little | N | C |
| 44 | Social care spending on children | Children's services | 0.8-1.3 times | Children in care; councils' budgets | Parents, low incomes | 1, 12 | Split of social care line | S | B |

NHS charges and paying for care are in the National Taboo.

### Education and skills (7)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 45 | School funding | Core schools budget per pupil | 0.8-1.3 times | Attainment (row exists, DfE KS4 42.6%); teachers' pay inside | Parents | 3, 24 | Ready | R | A |
| 46 | Further education and skills | Colleges, adult skills, apprenticeships | 0.7-1.5 times | Skills and later productivity (row exists) | The young, low incomes | 1.5, 36 | Split of education line | S | B |
| 47 | University tuition fee cap | Most a university may charge | £0-12,000, £9,250 | Re-grounded: university income per student; the public cost of loans never repaid, about 30% (a judgement now; DfE's resource accounting charge, from memory, check); graduates' repayments; no effect on schools | The young, parents; capitalists for fees | 1, 1 | Graduate debt row to add | R | B |
| 48 | Maintenance grants | Grants to poorer students (abolished 2016) | None, as 2015 | Cost about £1.5bn (from memory, check); entry of poorer students | The young, low incomes | 0.6, 12 | Students row exists | N | B |
| 49 | Free school meals | Who gets them | As now; all on UC; all pupils | Costs exist; attainment small | Parents, low incomes | 0.5, 12 | Ready | K | B |
| 50 | Free childcare | Hours for under fives | As 2017 (30 hours for working parents from September 2017) | Mothers' work (a judgement now; DfE evaluation of the 30 hours, from memory, check) | Parents | 0.6, 12 | Ready | K | A |
| 51 | Grammar schools | Selection by ability | None new, allow new ones | Little on average attainment (Education Policy Institute 2016, from memory, check) | Conservatives for; liberals against | 0.8, 60 | Little | N | C |

### Housing and planning (7)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 52 | Planning rules | How readily homes get permission (green belt aside) | 5 levels, middle | Homes built 7.5% a step (a judgement now; re-ground on MHCLG net additions, 217,350 in 2016-17, from memory, check) | Renters gain; home owners, countryside lose | 1, 24 | Ready | R | B |
| 53 | Affordable housebuilding | Grant for social and affordable homes | £0-6bn a year beyond 2017 | £150,000 a home now (a judgement; re-ground on Homes England's grant per home) | Renters, low incomes | 0.6, 24 | Ready | K | A |
| 54 | Help to Buy | Equity loans on new homes | None, as 2017, larger | Raises new-build prices more than it adds homes (NAO, Help to Buy, 2019, from memory, check) | Young buyers; builders | 0.8, 12 | House prices exist | N | B |
| 55 | Rent controls | Limits on private rent rises | None, capped, strict | Renters gain now; fewer lets later (thin evidence for the UK) | Renters; landlords lose | 0.6, 24 | Ready | K | C |
| 56 | Right to Buy | Discount for council tenants who buy | None, as 2017, larger | Social homes sold and not replaced (thin) | Council tenants | 0.5, 12 | Social homes row exists | N | C |
| 57 | Grant to councils | Local services: bins, libraries, roads, housing | 0.8-1.3 times | Local services; council tax pressure | Everyone, the North most | 1.5, 6 | Rename of the env-housing line | R | B |
| 58 | Homelessness funding | Prevention and temporary homes | 0.5-3 times | Homelessness (row exists) | Low incomes, renters | 0.5, 12 | Ready | N | C |

Green belt release is in the National Taboo.

### Law, order and justice (7)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 59 | Police funding | Officers and police budget | 0.8-1.3 times; about 123,000 officers in England and Wales, March 2017 (from memory, check) | Crime elasticity about -0.3 (Draca, Machin and Witt, American Economic Review 2011; search result) | Everyone; conservatives most | 3, 12 | Ready (police elasticity 0.3 exists) | S | A |
| 60 | Prisons and probation | Places and staff | 0.8-1.3 times; 86,000 prisoners (MoJ, in model) | Cost £52,000 a place (MoJ, in POLICIES.md); safety in prisons | Conservatives | 1.5, 24 | Split of public order line | S | B |
| 61 | Courts and legal aid | Courts' budget and legal aid | 0.8-1.5 times | Court delays; legal aid about £1.6bn (from memory, check) | Liberals; low incomes | 1, 12 | Split; delays row to add | S | B |
| 62 | Sentencing | How tough sentences are | 5 levels, middle | Prisoners 8% a step (judgement matched to MoJ projections) | Conservatives for; liberals against | 0.8, 24 | Ready | K | B |
| 63 | Stop and search | How freely police may search | Restricted (2014 code), as 2017, wide | Evidence weak (College of Policing, from memory, check) | Conservatives; the young lose | 0.5, 6 | Little | N | C |
| 64 | Cannabis law | Illegal, decriminalised, legal and taxed | Illegal | £1bn a year an estimate | The young, liberals; pensioners against | 0.6, 36 | Ready | K | C |
| 65 | Counter-terrorism | Security services and counter-terrorism policing | 0.8-1.5 times | 21% named defence and terrorism in 2017 (Ipsos, read); outcome evidence thin | Everyone; liberals wary | 1, 12 | Little; a security issue row | N | B |

### Migration and borders (5)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 66 | Skilled worker visa threshold | Least pay for a Tier 2 visa | £20,000-60,000, £30,000 (April 2017) | Net migration (204,000 a year to mid-2017, ONS, in model); labour force | Patriots for; capitalists against | 0.8, 12 | Ready | K | B |
| 67 | Immigration skills charge | Yearly charge on employers for each visa worker | £0-3,000, £1,000 from April 2017 (from memory, check) | Receipts and visa numbers (Home Office visa statistics) | Business against | 0.5, 12 | Receipts row | N | B |
| 68 | Student visas | Post-study work and student numbers | Tight (2017), as 2012, open | Net migration; universities' income | Universities, the young | 0.6, 12 | Migration factor exists | N | B |
| 69 | Refugee resettlement | Places a year | 0-50,000; 20,000 by 2020 from Syria (from memory, check) | Small in numbers; cost per person | Liberals for; patriots against | 0.5, 12 | Little | N | C |
| 70 | Border enforcement | Border Force and removals | 0.8-1.5 times | Thin evidence on numbers | Patriots | 0.6, 12 | Little | N | C |

### Defence, foreign affairs and aid (4)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 71 | Defence budget | Armed forces and equipment | 1.5-3% of GDP, about 2% (NATO pledge in the DUP agreement, read) | Jobs in defence regions; standing with patriots | Patriots, conservatives | 2, 12 | Ready | K | A |
| 72 | Trident renewal | Four new submarines | Go ahead (voted July 2016), delay, cancel | Cost £31bn plus £10bn reserve (MoD, from memory, check) | Patriots for; socialists against | 1, 60 | Defence line | N | C |
| 73 | Overseas aid | Share of national income | 0-1%, 0.7% (law of 2015) | £13.9bn in 2017 (from memory, check) | Liberals for; patriots against | 1, 1 | Ready (transfers abroad) | R | A |
| 74 | Brexit aim | What the government seeks | 5 levels | The Brexit events; after exit a tariff schedule | All | as now | Ready | K | A |

### Transport (7)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 75 | Roads | Building and repair of national and local roads | 0.7-1.5 times | Congestion (row exists); jobs | Motorists, countryside | 1.5, 24 | Split of transport line | S | A |
| 76 | Rail investment | HS2 and other lines | Cancel HS2, as 2017, more | HS2 £55.7bn in 2015 prices (from memory, check) | The North and Midlands; countryside on the route lose | 1.5, 60 | Investment exists | N | B |
| 77 | Regulated rail fares | Rise each January | RPI-1 to RPI+3, RPI | Fares elasticity about -0.9 (the industry's demand forecasting handbook, from memory, check) | Commuters, London and the South | 0.5, 1 | Rail fares row to add | N | B |
| 78 | Public ownership of rail | Franchises, operators, or all | Private operators | Thin evidence on cost | Socialists for; capitalists against | 0.6, 24 | Ready | K | C |
| 79 | Bus support | Grant to bus operators and concessionary fares | 0.5-2 times | Bus journeys and fares (DfT bus statistics) | Pensioners, the young, low incomes, countryside | 0.5, 12 | Merge of the fare cap | M | B |
| 80 | Electric car grant | Grant on each new electric car beyond the £4,500 plug-in grant | £0-6,000, none extra | Electric share of new cars (row exists) | The young, environmentalists | 0.5, 6 | Ready | K | B |
| 81 | End of new petrol and diesel cars | The year | 2028-2040, 2040 (July 2017) | Electric share; emissions | Environmentalists for; motorists against | 0.6, 24 | Ready | K | B |

Fuel duty is in the National Taboo.

### Energy and climate (7)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 82 | Carbon price floor | Carbon price support on power | £0-100 a tonne, £18 (HMRC 2025 table, read) | Power emissions and prices; 1% of the rate £5m (HMRC 2025, read: small) | Environmentalists for; energy users against | 1, 6 | Ready (carbon price) | R | A |
| 83 | Energy price cap | Cap on standard tariffs | None, cap | Bills; the CMA found £1.4bn a year overpaid (2016, from memory, check) | Low incomes, pensioners; capitalists against | 0.8, 6 | Energy bills row exists | N | B |
| 84 | Renewable power auctions | Contracts for Difference budget | 0-3 times 2017 | Power emissions; bills later | Environmentalists | 0.8, 36 | Power emissions exist | N | B |
| 85 | Onshore wind | Support and planning for wind on land | As 2017 (no subsidy), allow | Cheaper power in a few years | Environmentalists for; countryside against | 0.6, 36 | Ready | K | B |
| 86 | New nuclear | Support for new plants | Hinkley only (2017), more, none | Strike price £92.50 a MWh (from memory, check) | Patriots; environmentalists split | 1, 120 | Little | N | C |
| 87 | Home insulation | Public money to insulate homes | £0-4.8bn a year beyond 2017 | Bills and emissions; £5,000 a home now (a judgement) | Low incomes, environmentalists | 0.5, 12 | Ready | K | B |
| 88 | Fracking | Shale gas drilling | Ban, as 2017 (allowed), encouraged | Thin evidence on output | Capitalists for; environmentalists, countryside against | 0.6, 36 | Little | N | C |

### Environment and farming (3)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 89 | Farm payments | Direct payments to farmers | 0.5-1.5 times; "the same cash total" kept to the end of the Parliament (DUP agreement, read) | Farm incomes (row exists) | Farmers, countryside | 1, 12 | Ready | R | A |
| 90 | Flood defences | Capital spending on defences | 0.5-2 times | Homes protected (Environment Agency, from memory, check) | Countryside, home owners | 0.6, 36 | Little | N | B |
| 91 | Clean air zones | Charges on old diesel vehicles in polluted towns | None, as 2017 plan, wide | Air pollution (row exists) | Town; motorists lose | 0.6, 24 | Ready | N | C |

### Business, industry and science (4)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 92 | Industrial strategy funding | Regional growth and sector deals | 0.5-2 times the subsidies line | Investment in the regions; thin evidence | The North, the Midlands | 1, 24 | Merge of subsidies | M | B |
| 93 | R&D tax credits | Relief on business research | 0.5-2 times 2017 | Research and development (row exists); about £4bn (HMRC R&D statistics, from memory, check) | Business | 0.6, 24 | Ready | R | B |
| 94 | Public research funding | Research councils and universities' research | 0.8-1.5 times | Productivity (row exists), slowly | Universities, liberals | 0.8, 60 | Productivity exists | N | B |
| 95 | Public investment | Gross public investment | 0.7-1.5 times | Output and productivity | Everyone; capitalists against a deficit | 3, 12 | Ready | R | A |

### Work and pay (3)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 96 | National Living Wage | Hourly minimum for 25 and over | £6-10, £7.50 from April 2017 (Low Pay Commission, from memory, check) | Low pay; employment effect small at this bite (Low Pay Commission reports, from memory, check) | Low-paid; capitalists against | 1.5, 1 | Hours to add from ASHE (in hand) | N | B |
| 97 | Trade union law | Rights to organise and strike | Stronger, as 2016 Act, tighter, minimum service | Strike days (ONS labour disputes) | Trade unionists; capitalists | 0.6, 12 | Ready | M | B |
| 98 | Workers' rights | Zero-hours contracts and the self-employed (the Taylor Review, July 2017) | As 2017, Taylor's proposals, ban zero-hours | Thin evidence | Low-paid; business against | 0.6, 12 | Little | N | C |

### Public sector, culture and the constitution (4)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 99 | Public sector pay | Rise above or below plans | -5 to +5 points, 0 (the 1% cap) | £1.8bn a point a year (in model) | Public sector, trade unionists | 2, 1 | Ready | K | A |
| 100 | Civil service and running costs | General government | 0.8-1.2 times | Savings; little a voter sees | Capitalists for cuts | 1, 6 | Ready | R | A |
| 101 | Culture, sport and arts | Museums, sport, arts | 0.5-1.5 times | Little a voter weighs | Liberals | 0.5, 12 | Ready | K | A |
| 102 | Voting age | Age to vote | 18 or 16 (Labour 2017) | Adds 16 and 17 year olds to the voters (records have ages) | The young, Labour | 1.5, at the next election | Voters by age exist | N | B |

The BBC licence fee (£147 from April 2017, from memory, check) was considered and left out:
no salience in the 2017 issues read and little effect on anything else.

### National Taboo (6)

| # | Policy | What it is | Range; May 2017 | Effect and size (source) | Gains / loses | Cap, lag | Model | St | Gr |
|---|---|---|---|---|---|---|---|---|---|
| 103 | Fuel duty | Main rate a litre | 40-80p, 57.95p since 2011 (OBR, read). Line: any rise | 1% of petrol and diesel duty £240m at 52.95p (HMRC 2025, read), so about £0.45bn a penny at 2026-27 volumes; elasticity -0.4 a judgement | Motorists, countryside | 1.2 (2 over the line), 1 | Ready | K | A |
| 104 | State Pension uprating | Triple lock, double lock, earnings, prices | Triple lock (2.5% floor). Line: anything less | State Pension £93.8bn in 2017-18 (NAO 2018, read); each point of uprating about £0.9bn | Pensioners | 2 (4), 12 | Pensions on records; uprating rule to add | R | A |
| 105 | Winter Fuel Payment | To all pensioners, to Pension Credit only, none | Universal. Line: means-tested | £2.0bn in 2017-18 (NAO 2018, read) | Pensioners | 1 (2), 6 | Ready | K | A |
| 106 | NHS charges | Prescriptions in England, and charges to see a GP | Prescription £8.60, no GP charge. Line: any GP or hospital charge | Prescriptions about £600m (Department of Health, in POLICIES.md); a GP charge's yield thin | Low incomes, pensioners | 0.3 (0.6), 6 | Prescription rows exist | M | B |
| 107 | Paying for care | What a family pays for care | As 2017 (floor £23,250, home counted for care homes), the 2017 manifesto plan (floor £100,000, home counted for care at home), a lifetime cap (£72,000, Dilnot 2011, from memory, check). Line: counting the home for care at home | Public cost and families' costs; evidence on votes mixed (part 3) | Pensioners, home owners | 1 (2), 12 | Care costs by household to add | N | B |
| 108 | Green belt release | Building on green belt land | None (2017), local review, national release. Line: national release | Homes built; prices near cities | Renters gain; countryside, home owners, conservatives lose | 1 (2), 36 | Homes rows exist | S | B |

And one taboo statistic in the area: the NHS waiting list (row exists, NHS England RTT in hand).

### Counts

| | Number |
|---|---|
| Policies now | 56 (from 88 levers) |
| Rows kept as they stand (K) or re-grounded (R) | 27 and 13 |
| Rows split from a kept policy (S) | 13 |
| Rows that are the new home of merged policies (M) | 5 (the sixth merge, trade barriers, goes into the Brexit aim) |
| New (N) | 50 |
| Cut | 5: drinking age, identity cards, congestion charging, sugar levy, help with energy bills |
| Total | 108 (102 in the areas, 6 in the National Taboo) |
| By grade | A 41, B 46, C 21 |

The figures were counted from the table. 58 rows exist today in some form (K, R, S, M); with
the 8 new grade A rows a first build reaches 66 policies, needing only receipts rows and
uprating rules. The 26 new grade B rows each need a new variable; the 16 new grade C rows wait
for evidence.

## 5. Elections by the state of the country

### How votes are decided now (read in `politics.toml`, `beliefs.toml`, `pledges.toml`)

Each of 600 kinds of voter (region, age band, income fifth, in work or not) chooses among the
parties and abstaining by a logit on utilities. The governing parties' utility for a kind of
voter adds:

- its households' change in real net income, half against the last year and half against the
  last election (`vote_income_effect`, central 2.76, fitted to past elections);
- its region's unemployment against the last election (`vote_unemployment_effect`, -2.96);
- inflation against the last election (-3.0) and time in office (-0.025 a year);
- four issues against the last election, weighted by age band (`issue_weights.csv`, all
  judgements): health and education as service levels, policing as service over crime, the
  environment as the path to net zero over emissions;
- the public finances (borrowing against the last election, capped);
- the stances and groups' reactions to policies and answers, conditions of work and place,
  scandals;
- and, for the player's party only, pledges: ±0.08 each, over the last year.

What S43.11 measured (`docs/S43-PLAN.md`): "Pledges decide the election." Three kept add 5.3
points to Labour's share and three broken take 5.0, more than all the governing terms
together (-1.7 for a government that does nothing). Neither the waiting list, crime, net
migration nor housing costs enter a vote directly: crime enters only through policing, and the
waiting list not at all.

### The design

One list of issues, each with a measure in the model, a weight that differs by voter group,
and a term that reads both its change over the term and its level.

| Issue | Measure (row in the model) | Weight base: Ipsos 2017 (read) | Long run 1974-2024 (Ipsos 2024, read) |
|---|---|---|---|
| The NHS | Waiting list (`waiting_list`) | 48% | 32% |
| Jobs | Region's unemployment (`regional_unemployment`) | Economy 21% | Unemployment 30% |
| Prices | Inflation (`consumer_inflation_annual`) | not given | not given |
| Immigration | Net migration (`net_migration_annual`) | 26% | 19% |
| Crime | Crime (`crime_incidents`) | not given | 19% |
| Schools | Attainment (`school_attainment`) | 21% | 20% |
| Housing | Real rents for renters, house prices to income for buyers | 17% | not given |
| Poverty | Poverty rate (`poverty_rate`) | 15% | not given |
| The environment | Emissions against the path (`net_zero_path / emissions`) | not given nationally (London 12%) | not given |
| The public finances | Borrowing (as now) | not given | not given |

Incomes stay the households' own pocketbook term, as now. Brexit stays with its own system.
Where Ipsos gives no figure the weight is a judgement, marked so in the generator.

**The formula.** For a kind of voter `v` and issue `i`:

```
change_i(t) = curve(direction_i * (x_i(t) / x_i(last election) - 1), issue_reaction)
level_i(t)  = clamp(direction_i * (x_i(t) / x_i(May 2017) - 1) / span_i, -1, 1)
state_i(t)  = 0.7 * change_i(t) + 0.3 * level_i(t)
weight_v,i  = W * share_i * tilt_v,i * (1 + taboo_v,i + 0.5 * pledged_i)
issues_v    = sum over i of weight_v,i * state_i(t)
trust       = -0.03 * broken + 0.01 * kept          (from the election, all voters, 4 years)
pledge_v    = 0.02 * (kept - broken), over the last year, as now but a quarter of the stake
```

- `direction_i` is +1 where more is better and -1 where less is better; `issue_reaction` is the
  existing curve (a fall counts half again as much as a rise).
- `span_i` is the change voters see as large (a judgement to test: unemployment 2 points,
  the waiting list a quarter, crime a tenth, net migration 100,000, real rents a tenth).
- `share_i` is the issue's Ipsos share, normalised to sum to one over the list.
- `tilt_v,i` is the group's own concern against the average: by age band (pensioners weigh the
  NHS more), by region (Wales 55% on the NHS against 48%, Ipsos 2017, read), by group (motorists
  for fuel, renters for rents, immigration among the patriots: Conservatives 39% against 26%,
  Ipsos 2017, read), normalised so the electorate's mean tilt is one.
- `W` is anchored to the fitted unemployment effect: the jobs issue's weight times its span is
  set equal to the existing `vote_unemployment_effect` times 2 points, so the one fitted
  number sets the scale and Ipsos sets the ratios between issues.
- `taboo_v,i` is the taboo's extra weight (part 3).
- `pledged_i` is 1 while the player has pledged on the issue: a pledge raises the issue's
  salience for everyone, so a pledge on the waiting list makes the waiting list count half
  again as much, good or bad.
- A broken pledge also costs trust with every voter, kept to the next election; a kept one
  earns a little. The pledge's own stake falls from 0.08 to 0.02.

**Households and beliefs.** Households already vote by their own income and region; the issue
weights add what each kind of voter cares about. The belief groups keep their stances. No
mechanism is added that a voter cannot see in the country.

**Sizes, as a check on the anchor.** At a party share near 42%, a utility change of 0.01 moves
the share by about 0.24 points (p(1-p)). With unemployment's fitted -2.96, 2 points of
unemployment take about 0.059, about 1.4 points of share. Under the design a bad term (the
NHS list up a quarter, crime up a tenth, unemployment up 2 points) costs about 4 to 6 points,
and a good one earns 2 to 4 (estimates to test): the state of the country, not pledges, is
the largest term.

### Targets for testing

Using the S43.11 tools (careful, plain, random and nothing, by wing and seed; 16 terms each):

1. A careful government (a funded plan, the issues improved or held) keeps office in about 12
   of 16 terms on each side, not 16 of 16 (S43.11) nor 1 of 16 (S43.10).
2. A careless one (random answers, or nothing) loses at least 12 of 16.
3. No single mechanism decides: in the named causes of the change in the governing party's
   share from start to election, no one cause (issues together count as one; the pocketbook,
   finances, stances, pledges, scandals, time each one) is more than 40% of the total.
4. Pledges: three kept are worth at most 1.5 points by their stake and trust together; three
   broken cost about 3. A pledge kept on an issue that also improved is worth more through the
   issue's salience than through its stake.
5. Each issue moves votes in the right direction alone: a term with the waiting list a fifth
   higher and nothing else changed loses votes; the same with crime, unemployment, net
   migration (more among patriots), real rents (more among renters).
6. The 2025 game's results are unchanged.

## 6. Build order

Each stage is about a day for one strong engineer and leaves the game playable. Every stage
that changes the 2017 model reruns its goldens (`models/uk2017/golden`) and records why the
hashes moved; the 2025 goldens must not move.

| Stage | What | Needs | Tests that hold it | Risks |
|---|---|---|---|---|
| S49.1 | The three faults: productivity as a change in per cent; no links into a fixed row (exit day); the tuition fee re-grounded | Client format; `[play.web]` `fixed`; policies template for 2017 | `board_check.gd`; a test that the fee reaches no school row; goldens | The fee change moves the budget a little |
| S49.2 | Cut and merge: the four cuts; strikes into union law; unemployment benefit into Jobcentre support; prescriptions into NHS charges; bus cap into bus support; subsidies into industrial strategy; trade barriers off the board until exit | Generators, year-gated | `tests/test_uk2017.py`; `test_words.py`; saves from before load (a missing lever is passed over with a note, rule 29) | Old saves; goldens |
| S49.3 | Issues by state of the country: the issue list, Ipsos shares, tilts, level and change, the anchor | `tools/uk/elections.py` or a new `issues.py`; `politics.toml` | Targets 3 and 5; a test that each issue moves votes alone | Balance; the fit to past elections must hold (the hindcast) |
| S49.4 | Pledges as salience and trust; stake to 0.02 | `pledges.py` | Target 4; `test_pledges.py` updated | Pledge sheet's forecast figures (rule 27) |
| S49.5 | Balance over terms | S43.11's term tools | Targets 1 and 2, 16 terms per side and wing | Several passes; record in this file |
| S49.6 | The National Taboo in the model: `[taboo]` read by a generator, weight, line, blow, capital | Generator; engine change only for direction-aware capital (a bill that crosses the line) | A test per taboo: crossing costs twice; the blow fades over 24 months | Capital rule in the engine is shared with the 2025 game: default off |
| S49.7 | The National Taboo on the board: the area, the mark, the popup line | Client; contrast checks | `contrast_check.gd`; read cold (rule 28) | A new mark |
| S49.8 | New grade A tax policies (8-11, 15-18, 6) | Receipts rows; ready reckoner checks | A test per tax: yield within a fifth of the scaled ready reckoner | Many receipts rows; budget sheet length |
| S49.9 | New grade A welfare and pensions (28, 35, 104 uprating) | Uprating rules in `households/rules.toml` | Exact on records; NAO totals within a tenth | Pension uprating moves the goldens a lot |
| S49.10 | Splits (NI, UC, police, education, transport, social care) | Spending lines split by PESA shares (in hand) | Budget totals unchanged at the start to the penny | Hash churn |
| S49.11 | The board with 100 or more policies (below) | Client | `board_check.gd`, `folds_check.gd`; a board of 108 at 1280 by 720 | Label placement |
| S49.12 onward | Grade B in batches of four to six, each with its variable: housing costs (29, 30), disability (31), hours (96), transactions (11), care costs (107), graduate debt (47), staff (39) | One new variable per batch with its source | One test per policy against its source | Data the records lack; each batch may need a source the hosts refuse |
| Later | Grade C, only where evidence is found | | | |

**The board with 100 or more policies.** Today the board shows only policies in force; a
policy whose `off` setting stands in May 2017 waits on the Add policy sheet. That stays the
main tool: of the 108, about 70 are in force in May 2017 (every tax, every spending line, the
laws already in place) and the rest wait on the sheet. Three more rules:

1. **Areas.** Thirteen: Economy and work, Tax, Welfare and pensions, Health and care,
   Education, Housing, Law and order, Borders, Defence and foreign affairs, Transport,
   Environment and energy, Brexit, National Taboo.
2. **Folding.** An area with more than eight policies in force on the ring shows its eight
   largest (size 3, then 2) and gathers the rest into one node, "More", with a count, that
   opens the area's list as a sheet. Each folded policy keeps its links and is found by search
   (`also`). Nothing that changed this month or carries a waiting bill is folded.
3. **Sizes.** Size 3 for the policies a voter would name (income tax, VAT, the NHS budget,
   Universal Credit, the State Pension, fuel duty); size 1 for the rest of the new ones.

These need a test that every policy in force is either on the ring or behind its area's More
node, and that every label still belongs to its node at the smallest window.

## 7. Open questions for the owner

1. **The taboo set.** (a) The five above; (b) add immigration numbers as a sixth; (c) add the
   Union for Scotland. Recommended: (a). Immigration is salient in many countries, and the
   Union splits Scotland's voters both ways.
2. **Where taboo policies stand.** (a) Only in the National Taboo area; (b) in their usual
   area, wearing the mark. Recommended: (a), as asked, with search finding them by their
   usual area's words.
3. **Policies no main party put forward in 2017** (wealth tax, cannabis law, rent controls,
   rail ownership, fracking ban). (a) Keep as grade C; (b) cut. Recommended: (a) for those in
   a 2017 manifesto (cannabis, rent controls, rail, fracking), (b) for the wealth tax.
4. **Grade C policies.** (a) Build them as a skeleton now, as with the crisis features; (b)
   leave them out until evidence is found. Recommended: (b): a policy with a made-up effect is
   what the owner asked to avoid.
5. **Pledges.** (a) Salience and trust as designed, stake 0.02; (b) salience and trust only,
   no stake. Recommended: (a) for now, then (b) if the measured stake still shows in the
   named causes.
6. **The weight of the state of the country.** (a) Anchor to the fitted unemployment effect
   as designed; (b) set it so a bad term costs a fixed number of points, say six. Recommended:
   (a): one fitted number sets the scale, and the published shares set the rest.

## Sources read in this session

- HM Revenue and Customs, "Direct effects of illustrative tax changes bulletin" (June 2025).
- Office for Budget Responsibility, "Fuel duties" (tax by tax, spend by spend page, read 2026).
- National Audit Office, "Departmental Overview: Department for Work and Pensions" (October
  2018).
- Ipsos, "Ipsos Issues Index: 2017 in review" (2018).
- Ipsos, "The NHS has been the biggest issue for Britain over the past 50 years" (October
  2024).
- Ipsos, "Six in ten people in England would keep the Green Belt as it is" (August 2023).
- Conservative and Unionist Party and Democratic Unionist Party, "Agreement on support for the
  government in Parliament" (gov.uk, June 2017).
- D. Kingman, "Did social care cost the Tories votes at the 2017 general election?",
  Intergenerational Foundation (February 2018).
- Steam store page, Democracy 3 (Positech); Wikipedia, "Democracy 2" (the series); Positech
  blog, post 6134.
- Search results only, pages not opened: Draca, Machin and Witt (American Economic Review,
  2011); YouGov on manifesto recall (May 2017); Ipsos for CPRE on the green belt (July 2015);
  the 2017 Conservative manifesto's double lock and winter fuel plans.
- In hand: NHS England RTT time series; HMRC receipts 2017-18; PESA chapter 5; ONS series in
  `models/uk/data`.
