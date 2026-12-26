"""Write the UK's 2024-25 tax and benefit rules for the synthetic households.

    python tools/uk/make_rules.py            writes models/uk/households/model.toml and rules.toml
    python tools/uk/make_rules.py --out DIR  the same, into DIR

The households (built by tools/uk/households.py) become an entity, and these rules run on
every one of them each month. Rates and thresholds are levers, so a player can change them;
their values are 2024-25's, from GOV.UK (Open Government Licence v3.0), checked on
2026-11-14 against:

- Income Tax rates and allowances: current and past (personal allowance £12,570, tapered by
  £1 for every £2 over £100,000; rest of the UK 20% to £37,700 of taxable income, 40% to
  £125,140, 45% above; Scotland 19% to £2,306, 20% to £13,991, 21% to £31,092, 42% to
  £62,430, 45% to £125,140, 48% above);
- Rates and allowances: National Insurance contributions (employees 8% from £242 a week to
  £967, 2% above; employers 13.8% above £175 a week; self-employed Class 4 6% from £12,570
  to £50,270 a year, 2% above);
- Benefit and pension rates 2024 to 2025 (Universal Credit standard allowances £311.68,
  £393.45, £489.23 and £617.60 a month; child element £287.92, £333.33 for a first child
  born before April 2017; work allowance £673 without housing costs; new State Pension
  £221.20 a week);
- Child Benefit rates (2025-26: £26.05 and £17.25 a week, uprated by 1.7% from 2024-25's
  £25.60 and £16.95); the High Income Child Benefit Charge from £60,000 to £80,000.

Simplifications, each listed in models/uk/households/README.md: weekly thresholds are
applied to annual pay (52 weeks); every household with a Universal Credit entitlement
claims it; there is no housing element (no rents yet); the household's first two adults
are the benefit unit; the two-child limit applies; a first child counts as born before
April 2017 when the youngest child is seven or older.
"""

from __future__ import annotations

import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "models" / "uk" / "households"
ADULTS = 4

# The rates and amounts of each base year's tax year, with the words each lever's
# doc gives. 2024: the 2024-25 values above. 2017: 2017-18, from GOV.UK: Rates and thresholds
# for employers 2017 to 2018 (personal allowance £11,500, basic rate band £33,500, additional
# rate above £150,000; Scotland's higher rate from £31,500 of taxable income; National
# Insurance thresholds £157 a week, upper earnings limit £866, employee 12% and 2%, employer
# 13.8%) and Proposed benefit and pension rates 2017 to 2018 (Universal Credit amounts, work
# allowance £397, new State Pension £159.55). Child Benefit (£20.70 and £13.70 a week, the
# charge from £50,000 to £60,000), Class 4 (9% and 2%, £8,164 to £45,000) and the 63% taper are
# 2017-18's as remembered, not yet checked against a published table (models/uk2017/README.md).
# In 2017-18 Scotland had the rest of the UK's three rates with a lower higher-rate threshold;
# its six bands here keep their shape, the first three at 20% (the 2018-19 starts of its
# starter, basic and intermediate bands, which make no difference at one rate) and the fifth at 40%.
RULES = {
    "2024": {
        "tax_year": "2024-25",
        "personal_allowance": 12570, "allowance_taper_start": 100000, "higher_threshold": 37700,
        "additional_threshold": 125140,
        "scottish": [("starter", 0.19, 0), ("scottish_basic", 0.20, 2306), ("intermediate", 0.21, 13991),
                     ("scottish_higher", 0.42, 31092), ("advanced", 0.45, 62430), ("top", 0.48, 125140)],
        "ni_primary_threshold": (12584, "Employee National Insurance primary threshold: £242 a week x 52"),
        "ni_upper_limit": (50284, "Upper earnings limit: £967 a week x 52"),
        "ni_main_rate": 0.08, "ni_upper_rate": 0.02,
        "ni_secondary_threshold": (9100, "Employer National Insurance secondary threshold: £175 a week x 52"),
        "ni_employer_rate": 0.138,
        "class4_lower": 12570, "class4_upper": 50270, "class4_main_rate": 0.06, "class4_upper_rate": 0.02,
        "child_benefit_eldest": ("1331.20", "Child Benefit for the eldest child: £25.60 a week x 52"),
        "child_benefit_other": ("881.40", "Child Benefit for each other child: £16.95 a week x 52"),
        "hicbc_start": 60000, "hicbc_width": 20000,
        "uc": {"uc_single_young": "311.68", "uc_single": "393.45", "uc_couple_young": "489.23", "uc_couple": "617.60",
               "uc_child": "287.92", "uc_first_child_older": "333.33", "uc_work_allowance": "673.00"},
        "uc_taper": 0.55, "uc_child_limit": 2,
        # A first child counts as born before April 2017 when the youngest child is this old or older.
        "first_child_age": 7,
        "state_pension_age": (66, "The age from which people can draw the State Pension: 66 in 2024"),
        "means_test": "Universal Credit",
    },
    "2017": {
        "tax_year": "2017-18",
        "personal_allowance": 11500, "allowance_taper_start": 100000, "higher_threshold": 33500,
        "additional_threshold": 150000,
        "scottish": [("starter", 0.20, 0), ("scottish_basic", 0.20, 2000), ("intermediate", 0.20, 12150),
                     ("scottish_higher", 0.40, 31500), ("advanced", 0.40, 100000), ("top", 0.45, 150000)],
        "ni_primary_threshold": (8164, "Employee National Insurance primary threshold: £157 a week x 52"),
        "ni_upper_limit": (45032, "Upper earnings limit: £866 a week x 52"),
        "ni_main_rate": 0.12, "ni_upper_rate": 0.02,
        "ni_secondary_threshold": (8164, "Employer National Insurance secondary threshold: £157 a week x 52"),
        "ni_employer_rate": 0.138,
        "class4_lower": 8164, "class4_upper": 45000, "class4_main_rate": 0.09, "class4_upper_rate": 0.02,
        "child_benefit_eldest": ("1076.40", "Child Benefit for the eldest child: £20.70 a week x 52"),
        "child_benefit_other": ("712.40", "Child Benefit for each other child: £13.70 a week x 52"),
        "hicbc_start": 50000, "hicbc_width": 10000,
        "uc": {"uc_single_young": "251.77", "uc_single": "317.82", "uc_couple_young": "395.20", "uc_couple": "498.89",
               "uc_child": "231.67", "uc_first_child_older": "277.08", "uc_work_allowance": "397.00"},
        "uc_taper": 0.63, "uc_child_limit": 2,
        # In 2017-18 nearly every first child was born before April 2017.
        "first_child_age": 0,
        "state_pension_age": (65, "The age from which people can draw the State Pension: 65 for men in 2017, women's rising to it"),
        # One means test stands for Universal Credit and the benefits and tax credits it replaces.
        "means_test": "Means-tested benefits",
    },
}


MODEL = '''# The UK's synthetic households with 2024-25 tax and benefit rules (stage S4.2).
# GENERATED by tools/uk/make_rules.py; do not edit. The records are built by
# tools/uk/households.py from ONS tables; the rules are in rules.toml.

[model]
id = "uk_households"
format = 1
title = "UK households, 2024-25 rules"
currency = "GBP"
minor_units = 100
step = "month"
phases = ["rules", "totals"]
files = ["rules.toml"]

[dim.region]
members = ["north_east", "north_west", "yorkshire", "east_midlands", "west_midlands", "east", "london", "south_east", "south_west", "wales", "scotland", "northern_ireland"]
'''

ENTITY = '''
[entity.household]
data = "{data}"
id = "id"
weight = "weight"

[entity.household.columns.region_code]
type = "int"
unit = "1"

[entity.household.columns.type]
type = "int"
unit = "1"

[entity.household.columns.adults]
type = "int"
unit = "1"

[entity.household.columns.children]
type = "int"
unit = "1"

[entity.household.columns.youngest_child]
type = "int"
unit = "1"

[entity.household.columns.income_decile]
doc = "Decile of equivalised gross income in the base year, 1 to 10"
type = "int"
unit = "1"

[entity.household.columns.girls]
doc = "Girls under 16"
type = "int"
unit = "1"

[entity.household.columns.boys]
doc = "Boys under 16"
type = "int"
unit = "1"

[entity.household.columns.older_girls]
doc = "Girls aged 16 or 17"
type = "int"
unit = "1"

[entity.household.columns.older_boys]
doc = "Boys aged 16 or 17"
type = "int"
unit = "1"
'''

# Dimensions for "who gains, who loses": the household's income decile and type.
BREAKDOWNS = '''
[dim.decile]
doc = "Tenths of households by equivalised gross income in the base year, poorest first"
range = [1, 10]
labels = ["Poorest tenth", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth", "Richest tenth"]

[dim.household_type]
members = ["one_under_65", "one_65_plus", "unrelated_adults", "couple_no_children", "couple_one_or_two", "couple_three_plus", "couple_grown_children", "lone_parent", "lone_parent_grown", "multi_family"]
labels = ["One adult under 65", "One adult 65 or over", "Unrelated adults", "Couple, no children", "Couple, one or two children", "Couple, three or more children", "Couple with grown-up children", "Lone parent", "Lone parent with grown-up children", "Two or more families"]
'''


def money_column(name: str) -> str:
    return f'''
[entity.household.columns.{name}]
type = "money"
unit = "GBP/year/household"
'''


# Short names for the policy panel, and the panel's group for each lever.
LABELS = {
    "personal_allowance": "Personal allowance", "allowance_taper_start": "Allowance withdrawn above",
    "basic_rate": "Basic rate", "higher_rate": "Higher rate", "additional_rate": "Additional rate",
    "higher_threshold": "Higher rate from", "additional_threshold": "Additional rate from",
    "starter_rate": "Starter rate", "scottish_basic_rate": "Basic rate", "scottish_basic_threshold": "Basic rate from",
    "intermediate_rate": "Intermediate rate", "intermediate_threshold": "Intermediate rate from",
    "scottish_higher_rate": "Higher rate", "scottish_higher_threshold": "Higher rate from",
    "advanced_rate": "Advanced rate", "advanced_threshold": "Advanced rate from",
    "top_rate": "Top rate", "top_threshold": "Top rate from",
    "ni_primary_threshold": "Employees pay from", "ni_upper_limit": "Upper earnings limit",
    "ni_main_rate": "Employee main rate", "ni_upper_rate": "Employee rate above the limit",
    "ni_secondary_threshold": "Employers pay from", "ni_employer_rate": "Employer rate",
    "class4_lower": "Self-employed pay from", "class4_upper": "Self-employed upper limit",
    "class4_main_rate": "Self-employed main rate", "class4_upper_rate": "Self-employed rate above the limit",
    "child_benefit_eldest": "Eldest child", "child_benefit_other": "Each other child",
    "hicbc_start": "Withdrawn from income of", "hicbc_width": "Fully withdrawn over a further",
    "uc_single_young": "Single, under 25", "uc_single": "Single, 25 or over", "uc_couple_young": "Couple, under 25",
    "uc_couple": "Couple, 25 or over", "uc_child": "Per child", "uc_first_child_older": "First child born before 2017",
    "uc_work_allowance": "Work allowance", "uc_taper": "Taper rate", "uc_child_limit": "Children that count",
    "state_pension_age": "State Pension age",
}
GROUPS = [("Income tax", ("personal_allowance", "allowance_taper_start", "basic_rate", "higher_rate", "additional_rate",
                          "higher_threshold", "additional_threshold")),
          ("Scottish income tax", ("starter", "scottish_", "intermediate", "advanced", "top_")),
          ("National Insurance", ("ni_", "class4")),
          ("Child Benefit", ("child_benefit", "hicbc")),
          ("Universal Credit", ("uc_",)),
          ("Pensions", ("state_pension",))]


def group_of(name: str) -> str:
    for group, prefixes in GROUPS:
        if any(name == p or name.startswith(p) for p in prefixes):
            return group
    return ""


# In the 2017 model the thresholds of taxes follow consumer prices, as the law has the allowance and the higher rate
# threshold do. The rest stay the same in cash until a law moves them: the allowance's withdrawal from £100,000, the additional
# rate from £150,000 (Scotland's top rate too, and the band below it, which 2017's law did not have) and the Child
# Benefit charge from £50,000 to £60,000. The first two had not moved since 2010 and the charge not since 2013 (Institute for
# Fiscal Studies, Reforms, roll-outs and freezes in the tax and benefit system, 2022; read). So do the
# dividend allowance, £5,000 from April 2016 and £2,000 from April 2018 (GOV.UK, Dividend allowance reduction, 2017; read; the cut is
# in new_policies.py), and the Employment Allowance, £3,000 from April 2016 to April 2020 (Budgets 2015 and 2020; read).
PRICED_THRESHOLDS = {"personal_allowance", "higher_threshold", "scottish_basic_threshold", "intermediate_threshold",
                     "scottish_higher_threshold", "ni_primary_threshold",
                     "ni_upper_limit", "ni_secondary_threshold", "class4_lower", "class4_upper"}
CASH_THRESHOLDS = {"allowance_taper_start", "additional_threshold", "advanced_threshold", "top_threshold", "hicbc_start", "hicbc_width",
                   "dividend_free_amount", "employment_allowance_per_job"}

# Raising these moves policy to the right (a tax cut or a benefit cut); raising
# any other lever here (a tax rate, the upper earnings and profits limits, a benefit
# amount) moves it to the left.
RIGHTWARD = {"personal_allowance", "allowance_taper_start", "ni_primary_threshold", "ni_secondary_threshold",
             "class4_lower", "hicbc_start", "hicbc_width", "uc_taper", "state_pension_age"}


def leaning_of(name: str) -> str:
    return "right" if name in RIGHTWARD or name.endswith("_threshold") else "left"


# What a bill on these rates weighs in political capital (capital.toml): the
# rates of which a point raises £3bn a year or more (HMRC's ready reckoner: the basic rate
# about £7bn, the main employee rate about £5bn, the employer rate about £8bn), so a big tax
# decision costs more than a small one. The higher and additional rates (about £2bn and less)
# weigh 1.
CAPITAL_WEIGHT = {"basic_rate": 2, "ni_main_rate": 2, "ni_employer_rate": 2}


def lever(name, value, unit, doc, kind="money", rng=None):
    out = f'''
[lever.{name}]
label = "{LABELS.get(name, name)}"
group = "{group_of(name)}"
type = "{kind}"
unit = "{unit}"
default = {value}
leaning = "{leaning_of(name)}"
doc = "{doc}"
'''
    if name in CAPITAL_WEIGHT:
        out += f"capital_weight = {CAPITAL_WEIGHT[name]}\n"
    if rng:
        out += f"range = [{rng[0]}, {rng[1]}]\n"
    if group_of(name) == "Scottish income tax":
        out += "player = false\n"  # devolved, set by the Scottish Parliament
    return out


# The rake's age bands: those the households were calibrated to (tools/uk/households.py).
AGE_BANDS = [("under_16", "Under 16", 0, 15), ("age_16_24", "16 to 24", 16, 24), ("age_25_34", "25 to 34", 25, 34),
             ("age_35_49", "35 to 49", 35, 49), ("age_50_64", "50 to 64", 50, 64), ("age_65_74", "65 to 74", 65, 74),
             ("age_75_plus", "75 and over", 75, 90)]
REGIONS = ["north_east", "north_west", "yorkshire", "east_midlands", "west_midlands", "east", "london", "south_east",
           "south_west", "wales", "scotland", "northern_ireland"]
SEXES = ["female", "male"]
TYPES = ["one_under_65", "one_65_plus", "unrelated_adults", "couple_no_children", "couple_one_or_two",
         "couple_three_plus", "couple_grown_children", "lone_parent", "lone_parent_grown", "multi_family"]


def drawing(i: int) -> str:
    """The part of adult `i`'s year of age that has reached the State Pension age (2017): 1 above it, 0 below it."""
    return f"clamp(age{i} + 1.0 - state_pension_age, 0.0, 1.0)"


PENSIONERS = '''[var.pensioners]
label = "People over State Pension age in the household"
'''


def band(age: int) -> int:
    return next(k for k, (_, _, lo, hi) in enumerate(AGE_BANDS) if lo <= age <= hi)


def write_alignment(folder: Path, employment_base: float, source: Path | None = None,
                    population_csv: Path | None = None) -> dict[str, float]:
    """Data for keeping the households in line with the population and employment, from the records and the
    mid-2024 population: people in households as a share of
    everyone, by region, sex and age band; households by type; and people in work against
    the economy's employment. In the base month the targets equal the weighted records, so
    the households only move as the population and employment move."""
    with open(source or OUT / "households.csv", newline="", encoding="utf-8") as handle:
        records = list(csv.DictReader(handle))
    people: dict[tuple[int, int, int], float] = {}
    types = [0] * len(TYPES)
    workers = [0] * len(REGIONS)
    for r in records:
        w, region = int(r["weight"]), int(r["region_code"])
        types[int(r["type"])] += w
        for i in range(1, ADULTS + 1):
            if int(r["adults"]) >= i:
                key = (region, int(r[f"sex{i}"]), band(int(r[f"age{i}"])))
                people[key] = people.get(key, 0) + w
                workers[region] += w * (float(r[f"earnings{i}"]) > 0)
        for column, sex, b in (("girls", 0, 0), ("boys", 1, 0), ("older_girls", 0, 1), ("older_boys", 1, 1)):
            key = (region, sex, b)
            people[key] = people.get(key, 0) + w * int(r[column])
    population: dict[tuple[int, int, int], int] = {}
    with open(population_csv or ROOT / "models" / "uk" / "data" / "population.csv", newline="", encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            key = (REGIONS.index(row["region"]), SEXES.index(row["sex"]), band(int(row["age"])))
            population[key] = population.get(key, 0) + int(row["people"])
    folder.mkdir(parents=True, exist_ok=True)

    def write(name: str, header: str, lines: list[str]) -> None:
        (folder / name).write_text(header + "\n" + "\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    write("alignment.csv", "region,sex,age_band,value",
          [f"{REGIONS[r]},{SEXES[s]},{AGE_BANDS[b][0]},{people.get((r, s, b), 0) / population[(r, s, b)]!r}"
           for r in range(len(REGIONS)) for s in range(2) for b in range(len(AGE_BANDS))])
    write("household_types.csv", "household_type,value", [f"{t},{n}" for t, n in zip(TYPES, types)])
    write("age_bands.csv", "age,value", [f"{a},{band(a)}" for a in range(91)])
    # People in work by region, as shares of the economy's employment.
    write("workers_by_region.csv", "region,value", [f"{REGIONS[r]},{workers[r] / employment_base!r}" for r in range(len(REGIONS))])
    return {"people_base": float(sum(people.values()))}


def alignment_rules(values: dict[str, float]) -> str:
    """The rake that keeps the households in line with the population and employment."""
    adults = ",\n".join(
        f'  {{ count = "select(adults >= {i}, person_each, 0)", at = ["region_code", "max(sex{i}, 0)", '
        f'"band_of_age[age: max(age{i}, 0)]"] }}' for i in range(1, ADULTS + 1))
    children = ",\n".join(
        f'  {{ count = "{c} * person_each", at = ["region_code", "{s}", "{b}"] }}'
        for c, s, b in (("girls", 0, 0), ("boys", 1, 0), ("older_girls", 0, 1), ("older_boys", 1, 1)))
    workers = " + ".join(f"select(earnings{i} > 0, 1, 0)" for i in range(1, ADULTS + 1))
    members = ", ".join(f'"{b[0]}"' for b in AGE_BANDS)
    labels = ", ".join(f'"{b[1]}"' for b in AGE_BANDS)
    return f'''
# ------------------------------------------------------------------ alignment (stage S4.4)
# Each month from the second, the households' weights are raked so that they match
# households by type, people in households by region, sex and age band (the cohort table,
# times the base year's share living in households), and people in work by region (the
# economy's employment, times each region's base share, stage S6.2). People in work come
# last, so they match exactly: the households' employment follows the economy.

[dim.age_band]
members = [{members}]
labels = [{labels}]

[param.person_each]
doc = "One person per household: turns a count of people in a household into people"
type = "int"
unit = "person/household"
value = 1

[param.band_of_age]
type = "int"
unit = "1"
dims = ["age"]
data = "households/age_bands.csv"

[param.in_households_share]
doc = "People in households as a share of the population, by region, sex and age band, in the base year"
type = "real"
unit = "1"
dims = ["region", "sex", "age_band"]
data = "households/alignment.csv"

[param.households_by_type_base]
doc = "Households by type in the base year"
type = "real"
unit = "household"
dims = ["household_type"]
data = "households/household_types.csv"

[param.people_in_households_base]
type = "real"
unit = "person"
value = {values["people_base"]!r}

[param.workers_share]
doc = "People in work in the households of each region against the economy's employment, in the base month"
type = "real"
unit = "1"
dims = ["region"]
data = "households/workers_by_region.csv"

[lever.align_households]
label = "Keep the households in line with the population and employment"
type = "bool"
default = true
player = false

[state.alignment_months]
doc = "Months run. The households are first realigned in the second month, so the base month is the base year's"
type = "int"
unit = "1"
phase = "alignment"
initial = 0
next = "alignment_months + 1"

[var.people_in_households_target]
label = "People in households, by region, sex and age band"
type = "real"
unit = "person"
phase = "alignment"
dims = ["region", "sex", "age_band"]
expr = "in_households_share * sum(select(band_of_age == coord(age_band), population, 0.0), age)"

[var.households_by_type_target]
label = "Households by type"
type = "real"
unit = "household"
phase = "alignment"
dims = ["household_type"]
expr = "households_by_type_base * sum(people_in_households_target, region, sex, age_band) / people_in_households_base"

[var.workers_target]
label = "People in work in the households, by region"
type = "real"
unit = "person"
phase = "alignment"
dims = ["region"]
expr = "workers_share * (private_employment + public_employment)"

[state.household_weight]
label = "Household weight"
entity = "household"
type = "int"
unit = "1"
phase = "alignment"
initial = {{ column = "weight" }}

[state.household_weight.rake]
when = "align_households and alignment_months >= 1"
passes = 10

[[state.household_weight.rake.margin]]
target = "households_by_type_target"
slots = [{{ count = "1", at = ["type"] }}]

[[state.household_weight.rake.margin]]
target = "people_in_households_target"
slots = [
{adults},
{children},
]

[[state.household_weight.rake.margin]]
target = "workers_target"
slots = [{{ count = "({workers}) * person_each", at = ["region_code"] }}]

[var.households_total]
label = "Households"
type = "int"
unit = "household"
phase = "income"
expr = "wcount(household, true)"

[var.workers_in_households]
label = "People in work, in the households"
type = "int"
unit = "person"
phase = "income"
expr = "wsum(household, ({workers}) * person_each)"
'''


def build(integrated: bool, pay_base: str = "", alignment: dict[str, float] | None = None,
          year: str = "2024") -> tuple[str, str]:
    """The model file (standalone only) and the rules. Inside the UK model the rules run in
    its income phase, household pay is uprated by the national pay index and pensions by the
    trend index, and the region dimension and the model header come from the UK model."""
    rp, tp = ("income", "income") if integrated else ("rules", "totals")
    R = RULES[year]
    means = R["means_test"]

    def up(name: str) -> str:
        """A money threshold or amount, uprated with prices inside the UK model (unchanged
        policy means thresholds and benefits keep their real value), or as PRICED_THRESHOLDS and
        CASH_THRESHOLDS say in the 2017 model."""
        if year == "2017" and name in CASH_THRESHOLDS:
            return name
        index = "consumer_price_index" if year == "2017" and name in PRICED_THRESHOLDS else "price_index"
        return f"round({name} * {index})" if integrated else name

    def cash(name: str) -> str:
        """A working-age benefit amount in the 2017 model, which moves each April by
        the working-age uprating rule (benefit_cash_index, policies.toml), not with prices."""
        return f"round({name} * benefit_cash_index)" if integrated and year == "2017" else up(name)
    model = ENTITY.format(data="households/households.csv" if integrated else "households.csv")
    if integrated and alignment is not None:
        model = model.replace('weight = "weight"', 'weight = { state = "household_weight" }')
    for i in range(1, ADULTS + 1):
        model += f'''
[entity.household.columns.age{i}]
type = "int"
unit = "1"

[entity.household.columns.sex{i}]
doc = "0 for female, 1 for male, -1 for no such adult"
type = "int"
unit = "1"
'''
        model += money_column(f"earnings{i}") + money_column(f"pension{i}") + money_column(f"state_pension{i}")
        model += f'''
[entity.household.columns.self_employed{i}]
type = "bool"
unit = "1"
'''
    # The 2017 records' savings, dividends, working-age benefits and council tax.
    further = year == "2017"
    # In the 2017 game, not in the households' model alone, benefits read tools/uk/new_policies.py.
    levers_too = further and integrated
    if further:
        for i in range(1, ADULTS + 1):
            model += money_column(f"savings{i}") + money_column(f"dividends{i}")
        model += money_column("housing_benefit") + money_column("disability_benefits") + money_column("council_tax_net")
        model += '''
[entity.household.columns.disability_order]
doc = "The place of a home with disability benefits among them all, 0 to 1, spread evenly over their incomes: a rule takes in the lowest or the highest places"
type = "real"
unit = "1"
'''
    y = "GBP/year/household"
    rules = f"# {R['tax_year']} tax and benefit rules. GENERATED by tools/uk/make_rules.py; do not edit.\n"
    if integrated:
        rules += model + f'''
[param.pay_base]
doc = "Private pay per worker in the base month: household pay moves with it"
type = "real"
unit = "GBP/month/person"
value = {pay_base}

[var.pay_uprating]
label = "Household pay relative to the first month"
type = "real"
unit = "1"
plain = true
phase = "{rp}"
expr = "private_pay_per_worker / pay_base"

[var.state_pension_level]
label = "State Pension relative to {year}"
# Stage S14.5.
doc = "The benefits bill (mostly the State Pension) against its {year} setting; the households' State Pensions move with it"
type = "real"
unit = "1"
plain = true
phase = "{rp}"
expr = "benefits_bill / state_pension_base"
'''
    rules += '''
[param.year]
doc = "Months in a year: annual amounts divided by it are monthly"
type = "real"
unit = "month/year"
value = 12.0

[param.scotland_code]
doc = "Position of Scotland in the region dimension"
type = "int"
unit = "1"
value = 10
'''
    rules += lever("personal_allowance", R["personal_allowance"], y, "The income a person may have each year before paying income tax", rng=(0, 50000))
    rules += lever("allowance_taper_start", R["allowance_taper_start"], y, "Income above which the personal allowance is withdrawn, £1 for every £2", rng=(0, 1000000))
    for name, value, doc in (("basic_rate", 0.2, "Income tax on taxable income above the personal allowance, outside Scotland"),
                             ("higher_rate", 0.4, "Income tax on taxable income above the higher-rate threshold, outside Scotland"),
                             ("additional_rate", 0.45, "Income tax on taxable income above the additional-rate threshold, outside Scotland")):
        rules += lever(name, value, "1", doc, "real", (0, 1))
    rules += lever("higher_threshold", R["higher_threshold"], y, "Taxable income at which the higher rate starts", rng=(0, 1000000))
    rules += lever("additional_threshold", R["additional_threshold"], y, "Taxable income at which the additional rate starts", rng=(0, 10000000))
    for name, rate, start in R["scottish"]:
        rules += lever(f"{name}_rate", rate, "1", f"Scottish income tax {name.removeprefix('scottish_').replace('_', ' ')} rate", "real", (0, 1))
        if start:
            rules += lever(f"{name}_threshold", start, y, f"Taxable income at which the Scottish {name.removeprefix('scottish_').replace('_', ' ')} rate starts", rng=(0, 10000000))
    rules += lever("ni_primary_threshold", R["ni_primary_threshold"][0], y, R["ni_primary_threshold"][1], rng=(0, 100000))
    rules += lever("ni_upper_limit", R["ni_upper_limit"][0], y, R["ni_upper_limit"][1], rng=(0, 1000000))
    rules += lever("ni_main_rate", R["ni_main_rate"], "1", "Employee National Insurance main rate", "real", (0, 1))
    rules += lever("ni_upper_rate", R["ni_upper_rate"], "1", "Employee National Insurance rate above the upper earnings limit", "real", (0, 1))
    rules += lever("ni_secondary_threshold", R["ni_secondary_threshold"][0], y, R["ni_secondary_threshold"][1], rng=(0, 100000))
    rules += lever("ni_employer_rate", R["ni_employer_rate"], "1", "Employer National Insurance rate", "real", (0, 1))
    rules += lever("class4_lower", R["class4_lower"], y, "Self-employed Class 4 lower profits limit", rng=(0, 100000))
    rules += lever("class4_upper", R["class4_upper"], y, "Self-employed Class 4 upper profits limit", rng=(0, 1000000))
    rules += lever("class4_main_rate", R["class4_main_rate"], "1", "Class 4 main rate", "real", (0, 1))
    rules += lever("class4_upper_rate", R["class4_upper_rate"], "1", "Class 4 rate above the upper profits limit", "real", (0, 1))
    rules += lever("child_benefit_eldest", R["child_benefit_eldest"][0], y, R["child_benefit_eldest"][1], rng=(0, 10000))
    rules += lever("child_benefit_other", R["child_benefit_other"][0], y, R["child_benefit_other"][1], rng=(0, 10000))
    rules += lever("hicbc_start", R["hicbc_start"], y, "Income at which the High Income Child Benefit Charge starts", rng=(0, 1000000))
    rules += lever("hicbc_width", R["hicbc_width"], y, "Income over which the charge rises to the whole benefit", rng=(1, 1000000))
    m = "GBP/month/household"
    for name, doc in (("uc_single_young", "Universal Credit standard allowance, single under 25"),
                      ("uc_single", "Universal Credit standard allowance, single 25 or over"),
                      ("uc_couple_young", "Universal Credit standard allowance, couple both under 25"),
                      ("uc_couple", "Universal Credit standard allowance, couple one or both 25 or over"),
                      ("uc_child", "Universal Credit child element"),
                      ("uc_first_child_older", "Universal Credit child element for a first child born before April 2017"),
                      ("uc_work_allowance", "Universal Credit work allowance with children, no housing costs")):
        rules += lever(name, R["uc"][name], m, doc.replace("Universal Credit", means), rng=(0, 10000))
    rules += lever("uc_taper", R["uc_taper"], "1", f"{means} lost for each pound of net earnings above the work allowance", "real", (0, 1))
    rules += lever("uc_child_limit", R["uc_child_limit"], "1", "How many children benefits pay for, among those born since April 2017. Older children all count, so a change grows with each year of births: ending the limit costs about £300m in its first year and over £1bn in its fourth." if levers_too else f"Children who attract the {means} child element (the two-child limit)", "int", (1, 4) if levers_too else (0, 20))
    # The 2017 age is a real number: in law it rises month by month (tools/uk/new_policies.py, "The State Pension age in law").
    age, age_doc = R["state_pension_age"]
    rules += lever("state_pension_age", float(age) if year == "2017" else age, "1", age_doc, "real" if year == "2017" else "int", (55, 75))

    if further:
        rules += f'''
[param.dividend_ordinary_rate]
doc = "Income tax on dividends within the basic-rate band, 2017-18 (GOV.UK, tax on dividends)"
type = "real"
unit = "1"
value = 0.075

[param.dividend_upper_rate]
doc = "Income tax on dividends within the higher-rate band, 2017-18"
type = "real"
unit = "1"
value = 0.325

[param.dividend_additional_rate]
doc = "Income tax on dividends above the additional-rate threshold, 2017-18"
type = "real"
unit = "1"
value = 0.381

[param.dividend_free_amount]
doc = "Dividends a person may have each year free of tax, 2017-18: £5,000 (the dividend allowance; the policy of that name costs its changes on its own)"
type = "money"
unit = "{y}"
value = 5000

[param.uc_income_floor]
doc = "The least a self-employed person counts as earning for Universal Credit, unless the youngest child is under three: 35 hours a week at the National Living Wage of £7.50, less income tax and National Insurance, £12,580 a year (Universal Credit Regulations 2013, regulation 62; read)"
type = "money"
unit = "{y}"
value = 12580

[param.employment_allowance_per_job]
doc = "The Employment Allowance and the relief for apprentices under 25, over the 23.7 million jobs that pay employer National Insurance: £2,100m and £110m in 2017-18, £93 a job (HMRC, non-structural tax relief statistics, August 2023; read). Employees under 21 pay none below the upper earnings limit, by rule"
type = "money"
unit = "{y}"
value = 93

[param.additional_rate_2017]
doc = "The additional rate in 2017-18, from which top incomes respond"
type = "real"
unit = "1"
value = 0.45

[param.top_income_elasticity]
doc = "How far the whole taxable income of additional-rate taxpayers falls as their rate rises: the change in income for each change in the share of the top pound kept. Set so that a penny on the additional rate yields what HMRC's ready reckoner gives (June 2025, scaled to 2017-18 receipts: about £126m; read). HMRC's estimate for the 50p rate (2012; remembered), about 0.48 on income above the threshold alone, gives about twice that yield"
type = "real"
unit = "1"
value = 0.39

[var.top_income_response]
label = "Top incomes against 2017"
doc = "Reported income of additional-rate taxpayers against what it would be at 2017's rate"
type = "real"
unit = "1"
plain = true
phase = "{rp}"
expr = "pow((1.0 - additional_rate) / (1.0 - additional_rate_2017), top_income_elasticity)"

[table.dividend_tax]
kind = "marginal"
unit = "{y}"
bands = [{{ from = "0", rate = "dividend_ordinary_rate" }}, {{ from = "{up("higher_threshold")}", rate = "dividend_upper_rate" }}, {{ from = "{up("additional_threshold")}", rate = "dividend_additional_rate" }}]
'''
    rules += f'''
[table.rest_of_uk_income_tax]
kind = "marginal"
unit = "{y}"
bands = [{{ from = "0", rate = "basic_rate" }}, {{ from = "{up("higher_threshold")}", rate = "higher_rate" }}, {{ from = "{up("additional_threshold")}", rate = "additional_rate" }}]

[table.scottish_income_tax]
kind = "marginal"
unit = "{y}"
bands = [{{ from = "0", rate = "starter_rate" }}, {{ from = "{up("scottish_basic_threshold")}", rate = "scottish_basic_rate" }}, {{ from = "{up("intermediate_threshold")}", rate = "intermediate_rate" }}, {{ from = "{up("scottish_higher_threshold")}", rate = "scottish_higher_rate" }}, {{ from = "{up("advanced_threshold")}", rate = "advanced_rate" }}, {{ from = "{up("top_threshold")}", rate = "top_rate" }}]

[table.employee_ni]
kind = "marginal"
unit = "{y}"
bands = [{{ from = "{up("ni_primary_threshold")}", rate = "ni_main_rate" }}, {{ from = "{up("ni_upper_limit")}", rate = "ni_upper_rate" }}]

[table.employer_ni]
kind = "marginal"
unit = "{y}"
bands = [{{ from = "{up("ni_secondary_threshold")}", rate = "ni_employer_rate" }}]

[table.class4_ni]
kind = "marginal"
unit = "{y}"
bands = [{{ from = "{up("class4_lower")}", rate = "class4_main_rate" }}, {{ from = "{up("class4_upper")}", rate = "class4_upper_rate" }}]
'''

    def var(name, expr, unit=y, kind="money", phase=rp, doc="", label=""):
        out = f"\n[var.{name}]\n" + (f'label = "{label}"\n' if label else "") + f'''type = "{kind}"
unit = "{unit}"
phase = "{phase}"
entity = "household"
expr = "{expr}"
'''
        return out + (f'doc = "{doc}"\n' if doc else "")

    for i in range(1, ADULTS + 1):
        if integrated:
            earn = f"earnings{i} * pay_uprating"
            if year == "2017":
                # The National Living Wage raises the pay of those on low pay, not
                # everyone's (tools/uk/new_policies.py). Hours are not on the records.
                earn = (f"earnings{i} * pay_uprating / (1.0 + living_wage_on_pay * living_wage_in_force) * (1.0 + select(self_employed{i} or age{i} < 25, 0.0,"
                        f" living_wage_low_pay * living_wage_in_force * clamp((living_wage_pay_to - earnings{i}) / (living_wage_pay_to - living_wage_pay_full), 0.0, 1.0)))")
            rules += var(f"earn{i}", f"round({earn})", doc="Pay or profit now, a year")
            # The State Pension part follows the benefits bill, of which it is most.
            rules += var(f"pens{i}", f"round(pension{i} * trend_index + state_pension{i} * (state_pension_level - 1.0) * trend_index)",
                         doc="Pensions now, a year: the State Pension part moves with the benefits bill")
        else:
            rules += var(f"earn{i}", f"earnings{i}", doc="Pay or profit, a year")
            rules += var(f"pens{i}", f"pension{i}", doc="Pensions, a year")
        rules += var(f"pay{i}", f"select(self_employed{i}, 0, earn{i})", doc="Employee pay, a year")
        rules += var(f"profit{i}", f"select(self_employed{i}, earn{i}, 0)", doc="Self-employment profit, a year")
        if further:
            # Savings and dividends move with the trend, as private pensions do. Above
            # the additional-rate threshold the whole income reported responds to the top rate.
            grow = "round({} * trend_index)" if integrated else "{}"
            rules += var(f"sav{i}", grow.format(f"savings{i}"), doc="Savings and property income now, a year")
            rules += var(f"div{i}", grow.format(f"dividends{i}"), doc="Dividends now, a year")
            rules += var(f"top{i}", f"earn{i} + pens{i} + sav{i} + div{i} > {up('additional_threshold')}", unit="1", kind="bool")
            rules += var(f"income{i}", f"select(top{i}, round((earn{i} + pens{i} + sav{i}) * top_income_response), earn{i} + pens{i} + sav{i})",
                         doc="Taxable income other than dividends, a year")
            rules += var(f"dividend{i}", f"select(top{i}, round(div{i} * top_income_response), div{i})", doc="Taxable dividends, a year")
            rules += var(f"allowance{i}", f"max({up('personal_allowance')} - muldiv(max(income{i} + dividend{i} - {up('allowance_taper_start')}, 0), 1, 2), 0)")
            rules += var(f"taxable{i}", f"max(income{i} - allowance{i}, 0)", doc="Taxable income other than dividends, after the allowance")
            rules += var(f"taxable_all{i}", f"max(income{i} + dividend{i} - allowance{i}, 0)", doc="Taxable income with dividends, after the allowance")
            rules += var(f"income_tax{i}", f"select(region_code == scotland_code, marginal(taxable{i}, scottish_income_tax), marginal(taxable{i}, rest_of_uk_income_tax))"
                         f" + marginal(taxable_all{i}, dividend_tax) - marginal(min(taxable_all{i}, taxable{i} + {up('dividend_free_amount')}), dividend_tax)")
        else:
            rules += var(f"income{i}", f"earn{i} + pens{i}", doc="Taxable income, a year")
            rules += var(f"allowance{i}", f"max({up('personal_allowance')} - muldiv(max(income{i} - {up('allowance_taper_start')}, 0), 1, 2), 0)")
            rules += var(f"income_tax{i}", f"select(region_code == scotland_code, marginal(max(income{i} - allowance{i}, 0), scottish_income_tax), marginal(max(income{i} - allowance{i}, 0), rest_of_uk_income_tax))")
        ni = f"marginal(pay{i}, employee_ni) + marginal(profit{i}, class4_ni)"
        if year == "2017":
            # No Class 1 or Class 4 contributions from State Pension age (HMRC, National
            # Insurance rates and categories; remembered). The 2017 records' working pensioners
            # paid about £1.9bn a year that HMRC never received. The 2024 rules are left as they are.
            # Part-way through a year of age, a part of the people of that age have reached it.
            ni = f"round((1.0 - {drawing(i)}) * ({ni}))"
        rules += var(f"employee_ni{i}", ni)
        employer_ni = f"marginal(pay{i}, employer_ni)"
        if year == "2017":
            # The reliefs HMRC gives employers (params below). Without them the records'
            # employers paid 7% more than HMRC received.
            employer_ni = (f"max({employer_ni} - select(age{i} < 21, marginal(min(pay{i}, {up('ni_upper_limit')}), employer_ni), 0)"
                           f" - {up('employment_allowance_per_job')}, 0)")
        rules += var(f"employer_ni{i}", employer_ni)
    tax_terms = " + ".join(f"income_tax{i}" for i in range(1, ADULTS + 1))
    rules += var("income_tax_year", tax_terms, doc="Income tax of every adult, a year", label="Income tax")
    rules += var("employee_ni_year", " + ".join(f"employee_ni{i}" for i in range(1, ADULTS + 1)),
                 label="National Insurance", doc="Employee and self-employed National Insurance of every adult, a year")
    rules += var("employer_ni_year", " + ".join(f"employer_ni{i}" for i in range(1, ADULTS + 1)),
                 label="Employer National Insurance" if year == "2017" else "")
    if further:  # Adjusted net income holds dividends
        rules += var("top_income", "max(max(income1 + dividend1, income2 + dividend2), max(income3 + dividend3, income4 + dividend4))")
    else:
        rules += var("top_income", "max(max(income1, income2), max(income3, income4))")
    rules += var("child_benefit_year", f"select(children >= 1, {cash('child_benefit_eldest')} + max(children - 1, 0) * {cash('child_benefit_other')}, 0)")
    rules += var("hicbc_year", f"round(real(child_benefit_year) * clamp(real(top_income - {up('hicbc_start')}) / real({up('hicbc_width')}), 0.0, 1.0))".replace("real(", "(1.0 * "),
                 doc="High Income Child Benefit Charge, a year")
    # Universal Credit, a month, for working-age benefit units (the first two adults).
    m_unit = "GBP/month/household"
    rules += var("uc_couple_unit", "adults >= 2 and (type >= 3 and type <= 6 or type == 9)", unit="1", kind="bool")
    rules += var("uc_standard", f"select(uc_couple_unit, select(age1 < 25 and age2 < 25, {cash('uc_couple_young')}, {cash('uc_couple')}), select(age1 < 25, {cash('uc_single_young')}, {cash('uc_single')}))", unit=m_unit)
    counted = "min(children, uc_child_limit)"
    if levers_too:
        # The limit counts for children born since April 2017, a share that grows each month
        # (`two_child_births`, tools/uk/new_policies.py). At 4 there is no limit.
        rules += var("uc_two_child_change", f"round({cash('uc_child')} * two_child_births * (select(uc_child_limit >= 4, children, min(children, uc_child_limit)) - min(children, 2)))", unit=m_unit,
                     doc="The child element for third and later children, against the two-child limit")
        counted = "min(children, 2)"
    rules += var("uc_children", f"{cash('uc_child')} * {counted}{' + uc_two_child_change' if levers_too else ''} + select(children >= 1 and youngest_child >= {R['first_child_age']}, {cash('uc_first_child_older')} - {cash('uc_child')}, 0)", unit=m_unit)
    # The minimum income floor. Without it the self-employed on low earnings drew most.
    net = "earn{i} - income_tax{i} - employee_ni{i}"
    if year == "2017":
        net = "select(self_employed{i} and not (children >= 1 and youngest_child < 3), max(" + net + ", " + up("uc_income_floor") + "), " + net + ")"
    rules += var("uc_net_earnings", f"round(({net.format(i=1)} + select(uc_couple_unit, {net.format(i=2)}, 0)) / year)", unit=m_unit)
    rules += var("uc_unearned", "round((pens1 + select(uc_couple_unit, pens2, 0)) / year)", unit=m_unit)
    rules += var("uc_work_allowed", f"select(children >= 1, {cash('uc_work_allowance')}, 0)", unit=m_unit)
    def below(amount: str) -> str:
        """What a household under the State Pension age gets, by its first adult."""
        return (f"round((1.0 - {drawing(1)}) * {amount})" if year == "2017" else f"select(age1 < state_pension_age, {amount}, 0)")
    rules += var("universal_credit", below("max(uc_standard + uc_children - round(uc_taper * max(uc_net_earnings - uc_work_allowed, 0)) - uc_unearned, 0)"), unit=m_unit,
                 doc=f"{means}, a month (no housing element)")
    if levers_too:
        rules += var("two_child_paid", "select(uc_two_child_change == 0, 0, universal_credit - " + below("max(uc_standard + uc_children - uc_two_child_change - round(uc_taper * max(uc_net_earnings - uc_work_allowed, 0)) - uc_unearned, 0)") + ")", unit=m_unit,
                     doc="What a change in the two-child limit adds to the household's benefits, a month")
    # National totals, a month (money per month for the nation).
    def total(name, expr, label):
        return f'''
[var.{name}]
label = "{label}"
type = "money"
unit = "GBP/month"
phase = "{tp}"
expr = "{expr}"
'''
    adults_net = " + ".join(f"earn{i} + pens{i} - income_tax{i} - employee_ni{i}" for i in range(1, ADULTS + 1))
    if further:
        # In the game each follows its own rule (tools/uk/new_policies.py); in the households' model alone, prices.
        rules += var("housing_benefit_year", "round(housing_benefit * benefit_cash_index * lha_factor)" if levers_too else cash("housing_benefit"), doc="Working-age Housing Benefit, a year")
        # In the game, awards lost or raised by the rules on who qualifies (tools/uk/new_policies.py).
        rules += var("disability_benefits_year",
                     "round(select(disability_benefits <= 0 or disability_order < disability_awards_lost, 0, disability_benefits"
                     " + select(disability_order >= 1.0 - disability_awards_raised, disability_award_rise, 0)) * disability_cash_index)"
                     if levers_too else up("disability_benefits"),
                     doc="Working-age disability benefits and Carer's Allowance, a year")
        rules += var("council_tax_year", "round(council_tax_net * council_tax_in_year)" if levers_too else up("council_tax_net"), doc="Council tax after any reduction, a year")
        adults_net += " + " + " + ".join(f"sav{i} + div{i}" for i in range(1, ADULTS + 1))
        adults_net += " + housing_benefit_year + disability_benefits_year - council_tax_year"
    rules += var("net_income", f"round(({adults_net} + child_benefit_year - hicbc_year) / year) + universal_credit",
                 unit=m_unit, doc=f"Income after income tax and National Insurance, with Child Benefit and {means}, a month",
                 label="Net income")
    # The rest of a household's income statement, for the client's household views.
    rules += var("household_earnings", " + ".join(f"earn{i}" for i in range(1, ADULTS + 1)),
                 label="Earnings", doc="Pay and self-employment profit of every adult before tax, a year")
    rules += var("household_pensions", " + ".join(f"pens{i}" for i in range(1, ADULTS + 1)),
                 label="Pensions", doc="State and private pensions of every adult before tax, a year")
    rules += var("household_benefits", "child_benefit_year - hicbc_year + round(universal_credit * year)"
                 + (" + housing_benefit_year + disability_benefits_year" if further else ""),
                 label="Benefits", doc=f"Child Benefit net of the High Income Child Benefit Charge, and {means}, a year")
    rules += total("income_tax_total", "round(wsum(household, income_tax_year) / year / household_unit)", "Income tax")
    rules += total("employee_ni_total", "round(wsum(household, employee_ni_year) / year / household_unit)", "National Insurance, employees and self-employed")
    rules += total("employer_ni_total", "round(wsum(household, employer_ni_year) / year / household_unit)", "National Insurance, employers")
    rules += total("child_benefit_total", "round(wsum(household, child_benefit_year - hicbc_year) / year / household_unit)", "Child Benefit, net of the charge")
    rules += total("universal_credit_total", "round(wsum(household, universal_credit) / household_unit)", means)
    if levers_too:
        rules += total("two_child_total", "round(wsum(household, two_child_paid) / household_unit)", "Two-child limit: change in the households' benefits") + "initial = 0\n"
    if further:
        rules += total("housing_benefit_total", "round(wsum(household, housing_benefit_year) / year / household_unit)", "Housing Benefit, working age")
        rules += total("disability_benefits_total", "round(wsum(household, disability_benefits_year) / year / household_unit)",
                       "Disability benefits, working age")
    rules += f'''
[param.household_unit]
doc = "Turns a sum over households (unit household) into an amount for the nation"
type = "real"
unit = "household/household"
value = 1.0

[var.income_tax_by_region]
type = "real"
unit = "GBP/month"
phase = "{tp}"
dims = ["region"]
expr = "wsum_by(household, income_tax_year, region, region_code) / year / household_unit"
'''
    rules += BREAKDOWNS
    rules += f'''
[var.net_income_average]
label = "Net income per household, all households"
type = "real"
unit = "GBP/month/household"
phase = "{tp}"
expr = "wsum(household, net_income) / wcount(household, true)"
'''
    for dim, key, label in (("decile", "income_decile", "by income decile"), ("household_type", "type", "by household type"),
                            ("region", "region_code", "by region")):
        rules += f'''
[var.net_income_by_{dim}]
label = "Net income per household, {label}"
type = "real"
unit = "GBP/month/household"
phase = "{tp}"
dims = ["{dim}"]
expr = "wsum_by(household, net_income, {dim}, {key}) / wcount_by(household, true, {dim}, {key})"
'''
    poverty = POVERTY
    if levers_too:
        # What the records cannot show, by published estimates (tools/uk/new_policies.py). It moves who is poor and no money:
        # the bill for benefits already has the saving from the two-child limit and the free TV licences.
        rules += var("two_child_lost", f"select(universal_credit > 0, min(universal_credit, round({cash('uc_child')} * (two_child_births - two_child_births_2017) * max(children - 2, 0))), 0)", unit=m_unit,
                     doc="What the two-child limit has taken from the household since the start, as it reaches more children, a month")
        rules += var("tv_licence_lost", f"select({' or '.join(f'age{i} >= 75' for i in range(1, ADULTS + 1))}, select(tv_licences == 2, 0, select(tv_licences == 1, round(tv_licence_fee * tv_licence_paid_part), tv_licence_fee)), 0)", unit=m_unit,
                     doc="What the household pays for a TV licence that was free, a month")
        for old, new in (("net_income / equivalence", "(net_income - two_child_lost - tv_licence_lost) / equivalence"),
                         ("wsum(household, select(in_poverty, people, 0)) / wsum(household, people)",
                          "wsum(household, select(in_poverty, people, 0)) / wsum(household, people) - children_share * benefit_cap_child_poverty - pension_credit_poverty_all * pension_credit_paid"),
                         ("wsum(household, select(in_poverty, children, 0)) / wsum(household, children)",
                          "wsum(household, select(in_poverty, children, 0)) / wsum(household, children) - benefit_cap_child_poverty"),
                         ("wsum(household, select(in_poverty, pensioners, 0)) / wsum(household, pensioners)",
                          "max(wsum(household, select(in_poverty, pensioners, 0)) / wsum(household, pensioners) - pension_credit_poverty * pension_credit_paid, 0.0)")):
            assert poverty.count(old) == 1, old
            poverty = poverty.replace(old, new)
    rules += poverty.replace("{tp}", tp).replace("{pensioners}", " + ".join(
        f"select(adults >= {i}, {drawing(i)}, 0.0)" if year == "2017" else f"select(adults >= {i} and age{i} >= state_pension_age, 1, 0)"
        for i in range(1, ADULTS + 1)))
    if year == "2017":  # A part of a person where the age stands part-way through a year
        rules = rules.replace(PENSIONERS + 'type = "int"', PENSIONERS + 'type = "real"')
    if integrated and alignment is not None:
        rules += alignment_rules(alignment)
    if means != "Universal Credit":  # The one means test's name in the policy panel
        rules = rules.replace('group = "Universal Credit"', f'group = "{means}"')
    header = MODEL.replace("2024-25", R["tax_year"]).replace('id = "uk_households"', 'id = "uk_households"' if year == "2024"
                                                            else f'id = "uk{year}_households"')
    return (None if integrated else header + model), rules


# Who is below the poverty line, as the government's Households Below Average
# Income statistics count it (before housing costs): each household's net income divided
# by the modified OECD scale, the median person's equivalised income, and the share of
# people in households below 60% of it. The households know children under 16 and 16 or
# 17, so children of 14 or 15 take a younger child's weight (docs/S11-PLAN.md).
POVERTY = """
[var.people]
label = "People in the household"
type = "int"
unit = "1"
entity = "household"
phase = "{tp}"
expr = "adults + children"

[var.pensioners]
label = "People over State Pension age in the household"
type = "int"
unit = "1"
entity = "household"
phase = "{tp}"
expr = "{pensioners}"

[var.equivalence]
label = "Equivalence scale"
type = "real"
unit = "1"
entity = "household"
phase = "{tp}"
expr = "0.67 + 0.33 * (adults - 1) + 0.33 * (older_girls + older_boys) + 0.2 * (girls + boys)"
doc = "The modified OECD scale as the government rescales it: 0.67 for the first adult, 0.33 for each other adult and each child aged 14 or over, 0.2 for each younger child (here, children under 16), so that a couple without children counts 1"

[var.equivalised_income]
label = "Equivalised net income"
type = "real"
unit = "GBP/month/household"
entity = "household"
phase = "{tp}"
expr = "net_income / equivalence"
doc = "Net income, a month, as if the household were a couple without children"

[var.median_income]
label = "Median income"
type = "real"
unit = "GBP/month/household"
phase = "{tp}"
expr = "quantile(household, equivalised_income, 0.5, people)"
doc = "The net income of the middle person, adjusted for household size: half of all people live in households with less, before housing costs"

[var.poverty_line]
label = "Poverty line"
type = "real"
unit = "GBP/month/household"
phase = "{tp}"
expr = "0.6 * median_income"
doc = "60% of the median equivalised income: the relative low income line"

[var.in_poverty]
label = "Below the poverty line"
type = "bool"
entity = "household"
phase = "{tp}"
expr = "equivalised_income < poverty_line"

[var.poverty_rate]
label = "People in poverty"
type = "real"
unit = "1"
phase = "{tp}"
expr = "wsum(household, select(in_poverty, people, 0)) / wsum(household, people)"
doc = "Share of people in households below 60% of median income, before housing costs. Incomes are adjusted for household size"

[var.child_poverty_rate]
label = "Children in poverty"
type = "real"
unit = "1"
phase = "{tp}"
expr = "wsum(household, select(in_poverty, children, 0)) / wsum(household, children)"
doc = "Share of children in households below the poverty line"

[var.working_age_poverty_rate]
label = "Working-age adults in poverty"
type = "real"
unit = "1"
phase = "{tp}"
expr = "wsum(household, select(in_poverty, adults - pensioners, 0)) / wsum(household, adults - pensioners)"
doc = "Share of adults below State Pension age in households below the poverty line"

[var.pensioner_poverty_rate]
label = "Pensioners in poverty"
type = "real"
unit = "1"
phase = "{tp}"
expr = "wsum(household, select(in_poverty, pensioners, 0)) / wsum(household, pensioners)"
doc = "Share of people over State Pension age in households below the poverty line"

[dim.poverty_group]
members = ["all_people", "child", "working_age_adult", "pensioner"]
labels = ["Everyone", "Children", "Working-age adults", "Pensioners"]

[var.poverty_by_group]
label = "People in poverty, by group"
type = "real"
unit = "1"
phase = "{tp}"
dims = ["poverty_group"]
expr = "select(coord(poverty_group) == 0, poverty_rate, select(coord(poverty_group) == 1, child_poverty_rate, select(coord(poverty_group) == 2, working_age_poverty_rate, pensioner_poverty_rate)))"
# The government's figures; this model has no Pension Credit, housing or disability benefits, so
# it puts more pensioners below the line.
doc = "Share of each group in households below the poverty line, before housing costs: in 2023/24 17% of everyone, 23% of children, 15% of working-age adults and 19% of pensioners (more here, with no Pension Credit or housing benefits)"
"""


def main() -> None:
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    # --out writes elsewhere, so tests/test_generated.py can compare with what is committed.
    parser.add_argument("--out", type=Path, help="folder to write into (default models/uk/households, or models/uk<year>/households)")
    parser.add_argument("--year", default="2024", choices=sorted(RULES), help="stage S43.1: the tax year's rules (default 2024)")
    args = parser.parse_args()
    out = args.out or (OUT if args.year == "2024" else ROOT / "models" / f"uk{args.year}" / "households")
    model, rules = build(False, year=args.year)
    out.mkdir(parents=True, exist_ok=True)
    (out / "model.toml").write_text(model, encoding="utf-8", newline="\n")
    (out / "rules.toml").write_text(rules, encoding="utf-8", newline="\n")
    print(f"wrote {out}/model.toml and rules.toml")


if __name__ == "__main__":
    main()
