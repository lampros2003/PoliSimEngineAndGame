# The UK model from 2017

This is the UK model moved back to mid-2017. The same generators write it as `models/uk`, with
base year 2017:

```
python3 tools/uk/population.py --year 2017
python3 tools/uk/regions.py --year 2017
python3 tools/uk/households.py --targets 2017
python3 tools/uk/households.py --carry-back 2017
python3 tools/uk/make_rules.py --year 2017
python3 tools/uk/calibrate.py --base-year 2017
```

What differs from 2024 is held in `tools/uk/years/2017.toml`: a few assumptions, and edits to
the written files (each old text must occur once). Do not edit the files here by hand.

The first month is one twelfth of 2017's national accounts and public finances. The run starts in
July 2017 (`start_month` is 6). The model has no politics of 2017 yet, and no Brexit.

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
- The politics block. It is the 2024 Parliament and voters, refitted on the 2017 households. It
  is a stand-in so the tree runs. The 2017 Parliament replaces it.
- Pledges, dilemmas, scandals, beliefs and group laws, as written for 2025.
- Some policy settings stay at their 2024 values: the electric car grant, childcare, winter
  fuel, strike law, trade union law and onshore wind.
- The receipts behind the alcohol, tobacco and sugar levers.

Many starting values of statistics and policies (prisoners, crime, smoking, rents, house prices,
energy bills and others) are marked "remembered" in `tools/uk/years/2017.toml`. They have not
yet been checked against the publisher.

## Known weaknesses

- Bank Rate drifts from 0.25% to its 0.1% floor over about 20 months. The rule's neutral rate
  solves to about 0.1%, so any slack pushes it down. In fact Bank Rate rose to 0.5% in November
  2017 and to 0.75% in August 2018.
- Unemployment stays near 4.5% in the run with history's policy. In fact it fell to 4.1% in 2018
  and 3.8% in 2019.
- The households carry 2024's mix of jobs, pay and wealth. Their income tax is 76% of the
  published total (80% for 2024); a fixed rate on other income makes up the rest. National
  Insurance is scaled by 0.92.
- There is one means test, Universal Credit at 2017-18 rates. In 2017 most claimants were still
  on the older benefits. The benefits bill carries the difference.
- Parameters named `..._2024` hold the 2017 values. The names are kept so the 2024 tree's files
  do not change.
- Net migration comes from the revised population series. It differs from the figures published
  at the time.
