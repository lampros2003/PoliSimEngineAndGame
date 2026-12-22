# Stage S52: the 2017 game against the record

Built on 2026-12-22, for the 2017 game. The 2025 game's model and recorded runs are unchanged.
The game was played for 24 months with nothing done and compared with 2017 to 2019. Every lever was
set to its lowest and highest. Both sides were played at 1366x768.

A: a wrong or misleading figure, a control that does nothing, cut-off or overlapping text, a choice
with no cost, a dead end. B: unclear or clumsy. C: taste.

## Faults

### A, fixed

| # | Fault | Now |
|---|---|---|
| 1 | State Pension age changed no pension spending | Age 66 saves £3.7bn a year net (IFS £4.9bn, with the tax of those who work on) |
| 2 | 10% more council tax raised £3bn and pleased every group | Each household pays its own rise; about −0.7 pts |
| 3 | Cutting the NHS never cost the double capital its card promises (`check_taboos` in `crates/core/src/model.rs` compared pounds with pence) | It costs double |
| 4 | The taboo's line read "£1.57bn" | "£157.24bn" |
| 5 | The NHS waiting list opened too long, grew too slowly, and fell when questions were answered | 3.98m, 4.29m, 4.51m |
| 6 | The trade deficit became a surplus | −£24.5bn, −£25.8bn, −£22.9bn |
| 7 | An empty post read as if someone held it | "No Health Secretary" |
| 8 | Second-year growth 0.5% with the first answers | 1.2%; 1.3% with nothing done |
| 9 | Inflation opened at 2.0% and rose to 2.5% | 2.9%, 2.6%, 2.1% |
| 10 | Bank Rate 0.75% by month 12 | 0.43% in November 2017, 0.61% in August 2018, 0.78% in May 2019 |
| 11 | Strike days rose to 333,000 | 276,000, 272,000, 278,000 |
| 12 | Net migration flat at 202,000 | 202,000, 214,000, 226,000 |
| 13 | A tariff lowered prices after a year and raised output | 10% on the EU: prices +1.0%, GDP −0.8% after a year |
| 14 | Rent controls changed no rents | 0.8% a year lower capped, 2.5% strict |
| 15 | Onshore wind cut no emissions | £1bn a year: −1.1% by month 24 |
| 16 | A carbon price under £18 stopped the game | It pays back |
| 17 | Tax thresholds set out of order stopped the game (income tax, National Insurance, Class 4) | A threshold starts no lower than the one below it |
| 18 | A tuition fee rise pleased voters; a cut cost votes | A rise costs votes, a cut wins them |
| 19 | The energy price cap cost approval | +0.2 pts |
| 20 | The April rise in the State Pension used April's prices | September's: 3.1% and 2.5% (in fact 3.0% and 2.6%) |
| 21 | Growth read 0.0% in May 2017 and climbed for months | It opens at 2.0% |
| 22 | A rival party's scandal moved approval by 3 pts with no cause shown | "Scandals" holds it |
| 23 | The Leave voters' pictogram filled a policy card (`.import` of two icons) | 16 pixels, as the rest |
| 24 | "The NHS at 70" showed the Conservatives a cost and no gain for 3.4% a year, and no sum of money | A "Budget in the end" column (−£4.20bn, −£2.10bn), and older voters approve |
| 25 | "Defend the contract" gave no figure for its risk | "a 54% chance that more comes out" |

### B, fixed

- Parliament showed "Emissions +1.7%". It says "Emissions against the net zero path".
- The report opened with "Homes better protected from floods +4,167" each month: a count that only grows.
- The pledge sheet's columns did not line up under their heads.
- "Emissions −822,506" had no unit. It says tonnes.
- "Unchanged +27,269" on a statistic's card. It says "Already under way".
- "Wedge inflation annual" on the inflation card. It says "Shop prices over home output prices".
- Emissions fell 3% a year for each pound of output. In fact 4%.
- The emissions pledge was met with nothing done. The target is 470 million tonnes (it was 485).

### B, left

- The "Your pledges" box covers the "Foreign and trade" label at 1366x768. The board's layout is
  outside this stage.
- Homes built stay at 217,000 a year. In fact 222,000 and 241,000.
- With the first answer to each question, second-year growth is 1.2% and Bank Rate 0.69%.
- The rise in Bank Rate comes in small steps, as the rule is smooth. In fact it came in two.
- The deficit falls to £38bn with nothing done. In fact £50bn: the government spent more. With
  the first answers it is £43bn.

### C, left

- "Exit day: Now, since May 2017".
- The growth card's causes are the same row now and last month.

## With nothing done

`tests/test_uk2017_record.py` holds these. "Answers" is the first answer to each question.

| Months 0, 12, 24 | Before | Now, nothing done | Now, answers | Record |
|---|---|---|---|---|
| Growth, year 1 and 2 | 1.8%, 1.2% (0.5% with answers) | 2.1%, 1.3% | 2.0%, 1.2% | 1.6%, 1.4% |
| Inflation | 2.0, 2.5, 2.3% | 2.9, 2.6, 2.1% | 2.9, 2.7, 2.4% | 2.9, 2.4, 2.0% |
| Bank Rate | 0.25, 0.76, 0.82% | 0.25, 0.52, 0.78% | 0.25, 0.52, 0.69% | 0.25, 0.50, 0.75% |
| Unemployment | 4.4, 4.4, 4.3% | 4.4, 4.3, 4.1% | 4.4, 4.3, 4.2% | 4.4, 4.1, 3.8% |
| Trade balance, £bn | −24.5, −8.6, +3.4 | −24.5, −25.8, −22.9 | −24.5, −25.8, −21.8 | −24.5, −21.8, −24.0 |
| NHS waiting list, m | 4.01, 4.15, 4.32 | 3.98, 4.29, 4.51 | 3.98, 4.01, 4.39 | 3.97, 4.28, 4.50 |
| Strike days, thousand | 276, 311, 333 | 276, 272, 278 | 276, 271, 275 | 276, 273, 234 |
| Net migration, thousand | 202, 202, 202 | 202, 214, 226 | the same | 204, 218, 228 |
| Emissions, change | −1.4, −3.2% | −1.6, −4.2% | the same | −2.1, −4.5% |
| Budget balance, £bn | −56, −49, −42 | −56, −45, −38 | −56, −49, −43 | −56, −51, −50 |

## Expectations changed

- `tests/test_uk2017.py`: Bank Rate is read at November 2017 and August 2018 (steps 6 and 15, not 4 and
  13): step 0 is May 2017.
- `tests/test_uk2017_policies.py`: the State Pension's uprating rules part in April 2019, not 2018, as
  September's prices now decide. The living wage's test reads poverty among working-age people, which
  is what it lowers; for all people the line rises with it.
- `tests/test_brexit.py`: the winter question is forced from month 5, as it now comes by itself in the
  first winter. The early election test plays 80 games (it was 32): the share it holds to be over
  half is now about 53% (it was 61%), and 32 games are too few to tell.
- `tests/test_wings.py`: the Brexiteers' "deal" is seed 1 (it was 6).
- `client/tests/brexit_check.gd`: the winter question and the rail strikes are forced from a save of month
  5, for the same reason.
- `client/tests/cabinet_check.gd`: the words of an empty post.
- The 2017 goldens are recorded again. The 2025 goldens are the same.

`tests/test_uk2017_balance.py` is unchanged and passes.

## Sources

Read:

- ONS series: D7G7 (inflation), BBFW (days lost to strikes), D7BT (consumer prices), IHYR (growth on a
  year before), NRJS (saving ratio); mid-year population estimates, components of change (MYEB3).
- Bank of England: Monetary Policy Summary, November 2017; Inflation Report, May 2018, "Supply".
- Institute for Fiscal Studies, R211, 2022: the State Pension age from 65 to 66. OBR, box on the rise
  from 66 to 67.
- DWP, Benefit and pension rates 2019 to 2020.
- NHS England, referral to treatment (`models/uk/data/nhs_rtt.csv`).
- BEIS, 2019 UK greenhouse gas emissions, final figures; Digest of UK Energy Statistics 2018, table 5D.
- WTO, press release 855, April 2020: trade in goods in 2018 and 2019.
- YouGov, July 2017, on the energy price cap.

Search result only:

- Furceri, Hannan, Ostry and Rose, IMF WP/19/9, on tariffs.
- Amiti, Redding and Weinstein, 2019, on tariffs and prices.
- ifo Institute, on Berlin's rent cap.
- DECC, Contracts for Difference, 2015: strike prices.
- YouGov, June 2017, in Times Higher Education, on tuition fees.

## Open

- The size of rent controls' effect and the market price of power are judgements.
- The wage floor costs approval among the better off, by less than a point.

## Verified by the lead

Run on the merged tree, 2026-12-22: format and lints clean; Rust tests pass; 516 Python tests pass (1 skipped); 15 goldens the same; all client checks pass. The 2025 game's files are unchanged.
