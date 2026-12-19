"""Greenhouse gas emissions by industry (stage S8.2).

    python tools/uk/emissions.py       extract models/uk/data/emissions.csv

Reads ONS's atmospheric emissions accounts, greenhouse gases by industry, UK residence
basis (Open Government Licence v3.0), which `python tools/uk/pipeline.py fetch
emissions_ghg` downloads, and writes thousand tonnes of carbon dioxide equivalent in 2024
for the model's 15 industries and households' own emissions (heating, cars), with the
total in 1990 and 2024 for the trend.

Stage S43.7: `--year 2017` extracts 2017's emissions from the same file into
models/uk2017/data/emissions.csv; the 2017 model's emissions and its path to net zero start
from them.
"""

from __future__ import annotations

import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / ".cache" / "uk"
OUT = ROOT / "models" / "uk" / "data" / "emissions.csv"
YEAR = "2024"


def out_file(year: str = YEAR) -> Path:
    """Stage S43.7: each base year's emissions, in its own model's data folder."""
    return OUT if year == YEAR else ROOT / "models" / f"uk{year}" / "data" / "emissions.csv"
# The model's industries (tools/uk/industries.py) by SIC 2007 section; "households" is the
# accounts' consumer expenditure.
SECTIONS = {
    "agriculture": "A", "energy_water": "BDE", "manufacturing": "C", "construction": "F", "trade": "G",
    "transport": "H", "hospitality": "I", "information": "J", "finance": "K", "real_estate": "L",
    "business_services": "MN", "public_administration": "O", "education": "P", "health": "Q",
    "other_services": "RST", "households": "Z",
}


def extract(year: str = YEAR, cache: Path = CACHE) -> dict[str, float]:
    import openpyxl
    wb = openpyxl.load_workbook(cache / "emissions_ghg.xlsx", read_only=True, data_only=True)
    rows = list(wb["GHG total"].iter_rows(max_row=80, values_only=True))
    codes = next(r for r in rows if r and r[0] == "SIC code")
    years = {str(r[0]): r for r in rows if r and str(r[0]).isdigit()}
    if year not in years or "1990" not in years:
        raise SystemExit(f"emissions: {year} or 1990 not in the accounts")
    column = {str(c): i for i, c in enumerate(codes) if c is not None}
    out = {}
    for name, sections in SECTIONS.items():
        out[name] = float(sum(years[year][column[s]] for s in sections))
    total = years[year][column["Total"]] if "Total" in column else None
    if total is not None and abs(sum(out.values()) - float(total)) > 2.0:
        raise SystemExit(f"emissions: the industries add to {sum(out.values())}, the total is {total}")
    first = float(years["1990"][column["Total"]])
    lines = ["sector,kt_co2e"] + [f"{n},{v!r}" for n, v in out.items()]
    lines += [f"total_1990,{first!r}", f"total_{year},{float(total)!r}"]
    out_file(year).write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    return out


def table(year: str = YEAR) -> dict[str, float]:
    with open(out_file(year), newline="", encoding="utf-8") as handle:
        return {r["sector"]: float(r["kt_co2e"]) for r in csv.DictReader(handle)}


# How fast emissions per pound of output fall without a carbon price: a judgement from the
# accounts, where emissions fell from 821 to 478 million tonnes between 1990 and 2024 while
# output nearly doubled, about 3.5% a year; the coal that went first will not go again.
INTENSITY_FALL = {"low": 0.02, "central": 0.03, "high": 0.04}
# A carbon price speeds the fall: at £100 a tonne, by this much more a year (a judgement in
# the range of carbon-price studies' medium-run responses).
PRICE_RESPONSE = {"low": 0.01, "central": 0.02, "high": 0.03}


def write(out_dir: Path, year: str = YEAR) -> str:
    """Writes out_dir/emissions/*.csv and returns emissions.toml's text."""
    t = table(year)
    folder = out_dir / "emissions"
    folder.mkdir(parents=True, exist_ok=True)
    industries = [n for n in SECTIONS if n != "households"]
    # Tonnes a month in the base year.
    lines = ["industry,tonnes"] + [f"{n},{t[n] * 1000 / 12!r}" for n in industries]
    (folder / "industries.csv").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    return rules(t["households"] * 1000 / 12, t["total_" + year] * 1000 / 12,
                 sum(t[n] for n in industries) * 1000 / 12, year)


def rules(households_monthly: float, total_monthly: float, industries_monthly: float, year: str = YEAR) -> str:
    def monthly(annual: float) -> float:
        return 1.0 - (1.0 - annual) ** (1.0 / 12.0)
    fall = {k: monthly(v) for k, v in INTENSITY_FALL.items()}
    # Per penny a tonne (the carbon price is money, held in pence): the yearly response at
    # £100 a tonne, monthly, over 100 pounds and 100 pence.
    response = {k: monthly(v) / 10_000.0 for k, v in PRICE_RESPONSE.items()}
    tree = "uk" if year == YEAR else "uk" + year
    # The path to net zero runs from the middle of the base year to mid-2050; the first month
    # is January 2025 in the 2024 model (6.5 months after mid-2024) and May 2017 in the 2017
    # model (1.5 months before mid-2017).
    offset = {"2024": "+ 6.5", "2017": "- 1.5"}[year]
    span = repr((2050 - int(year)) * 12.0)
    return f"""# Greenhouse gas emissions (stage S8.2). GENERATED by tools/uk/calibrate.py from
# tools/uk/emissions.py and models/{tree}/data/emissions.csv (ONS atmospheric emissions
# accounts, {year}); do not edit.
#
# Each industry emits its {year} tonnes per pound of output at constant prices, and
# households theirs per pound of spending; both fall with a trend, faster with a carbon price, which firms and
# households pay to the government on the previous month's emissions.

[param.industry_emissions_2024]
doc = "Each industry's greenhouse gas emissions in {year}, a month"
type = "real"
unit = "tonne/month"
dims = ["industry"]
data = "emissions/industries.csv"
column = "tonnes"

[param.household_emissions_2024]
doc = "Households' own greenhouse gas emissions in {year} (heating, cars), a month"
type = "real"
unit = "tonne/month"
value = {households_monthly!r}

[param.emissions_2024]
doc = "All greenhouse gas emissions in {year}, a month: where the path to net zero starts"
type = "real"
unit = "tonne/month"
value = {total_monthly!r}

[param.intensity_fall]
doc = "Monthly fall in emissions per pound of output without a carbon price (a judgement: about 3% a year)"
type = "real"
unit = "1"
low = {fall["low"]!r}
central = {fall["central"]!r}
high = {fall["high"]!r}

[param.carbon_price_response]
doc = "Further monthly fall in emissions per pound of output, per penny of carbon price a tonne (a judgement: 2% a year more at £100 a tonne)"
type = "real"
unit = "tonne/GBP"
low = {response["low"]!r}
central = {response["central"]!r}
high = {response["high"]!r}

[lever.carbon_price]
label = "Carbon price"
group = "Environment"
type = "money"
unit = "GBP/tonne"
default = 0
range = [0, 300]
leaning = "left"
doc = "A price on every tonne of greenhouse gas, paid to the government by firms and households"

[state.months_elapsed]
doc = "Months since the game began"
type = "int"
unit = "1"
phase = "accounts"
initial = 0
next = "months_elapsed + 1"

[state.emission_intensity]
label = "Emissions per pound, against {year}"
doc = "Emissions per pound of output or spending, against {year}"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "emission_intensity * (1.0 - intensity_fall - carbon_price_response * carbon_price)"

[var.industry_output_first]
doc = "Each industry's output in the first month, at its prices"
type = "real"
unit = "GBP/month"
phase = "accounts"
dims = ["industry"]
expr = "select(prev(industry_output_first) > 0.0, prev(industry_output_first), industry_output / price_index)"
initial = 0.0

[var.consumption_first]
doc = "Household spending in the first month, at its prices"
type = "real"
unit = "GBP/month"
phase = "accounts"
expr = "select(prev(consumption_first) > 0.0, prev(consumption_first), consumption / consumer_price_index)"
initial = 0.0

[var.industry_emissions]
label = "Emissions, by industry"
doc = "Greenhouse gases each industry emits, in tonnes of carbon dioxide equivalent a month"
type = "real"
unit = "tonne/month"
phase = "accounts"
dims = ["industry"]
expr = "industry_emissions_2024 * (industry_output / price_index) / industry_output_first * emission_intensity"

[var.firm_emissions]
label = "Industries' emissions"
type = "real"
unit = "tonne/month"
phase = "accounts"
expr = "sum(industry_emissions, industry)"
# The carbon tax reads last month's; in the first month, {year}'s.
initial = {industries_monthly!r}

[var.household_emissions]
label = "Households' emissions"
doc = "Greenhouse gases households emit themselves, heating homes and driving, a month"
type = "real"
unit = "tonne/month"
phase = "accounts"
expr = "household_emissions_2024 * (consumption / consumer_price_index) / consumption_first * emission_intensity * household_emissions_factor"
initial = {households_monthly!r}

[var.emissions]
label = "Greenhouse gas emissions"
doc = "All greenhouse gases, in tonnes of carbon dioxide equivalent a month"
type = "real"
unit = "tonne/month"
phase = "accounts"
expr = "firm_emissions + household_emissions"

[var.net_zero_path]
label = "Path to net zero"
doc = "Emissions falling in a straight line from {year}'s (in mid-{year}) to nothing in mid-2050"
type = "real"
unit = "tonne/month"
phase = "accounts"
expr = "emissions_2024 * max(1.0 - (months_elapsed {offset}) / {span}, 0.0)"

[flow.carbon_tax_firms]
label = "Carbon price paid by firms"
from = "firms"
to = "government"
phase = "spending"
expr = "round(carbon_price * prev(firm_emissions))"

[flow.carbon_tax_households]
label = "Carbon price paid by households"
from = "households"
to = "government"
phase = "spending"
expr = "round(carbon_price * prev(household_emissions))"
"""


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--year", default=YEAR)
    parser.add_argument("--cache", type=Path, default=CACHE)
    args = parser.parse_args()
    values = extract(args.year, args.cache)
    for name, kt in values.items():
        print(f"{name:22} {kt / 1000:7.1f} Mt CO2e")
    t = table(args.year)
    print(f"total 1990 {t['total_1990'] / 1000:.1f} Mt, {args.year} {t['total_' + args.year] / 1000:.1f} Mt")
