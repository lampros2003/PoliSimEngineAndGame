"""Public spending by function (stage S8.0).

    python tools/uk/functions.py       extract models/uk/data/functions.csv

Reads HM Treasury's Public Expenditure Statistical Analyses 2025, chapter 5 (Open
Government Licence v3.0), which `python tools/uk/pipeline.py fetch pesa2025_ch5`
downloads, and writes, for 2024-25 and the model's nine functions, gross current
procurement (table 5.5) and an estimate of pay, £ million.

PESA gives procurement by function, current spending by function (table 5.4) and pay
only in total (table 5.3). Pay by function is estimated as a function's current spending
less its procurement and less the other kinds of spending that belong to it (debt
interest and grants abroad in general public services, subsidies in economic affairs,
grants to persons in social protection), floored at nothing, then scaled so that the
functions' pay adds to PESA's total. What is left out of each function's current spending
this way is mostly income from sales, which PESA nets off and does not split by function.

`write()` gives the model its functions (functions.toml, written by calibrate.py): a lever
per function, in 2024 prices, whose pay and purchases follow its 2024 split; the public
pay bill and purchases the economy reads, as their sums; each function's demand for the
industries' products; and (stage S8.1) each function's service level: its real spending
per person it serves, against the first month, followed over a few months.

Stage S43.7: `--year 2017` reads PESA 2019's chapter 5 (an .ods workbook, `pesa2019_ch5`),
its 2017-18 outturn, into models/uk2017/data/functions.csv, by the same rules.
"""

from __future__ import annotations

import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / ".cache" / "uk"
OUT = ROOT / "models" / "uk" / "data" / "functions.csv"
# Stage S43.7: each base year's PESA edition and its financial year.
EDITIONS = {"2024": ("pesa2025_ch5.xlsx", "2024-25"), "2017": ("pesa2019_ch5.ods", "2017-18")}


def out_file(year: str = "2024") -> Path:
    """Stage S43.7: each base year's split, in its own model's data folder."""
    return OUT if year == "2024" else ROOT / "models" / f"uk{year}" / "data" / "functions.csv"


def read_ods(path: Path) -> dict[str, list[tuple]]:
    """Stage S43.7: the sheets of an OpenDocument workbook as rows of values (numbers as floats,
    text as text, empty cells as None), with the standard library alone. Only the workbook's own
    sheets are read; long runs of repeated empty rows and columns are cut short."""
    import xml.etree.ElementTree as ET
    import zipfile
    t = "{urn:oasis:names:tc:opendocument:xmlns:table:1.0}"
    o = "{urn:oasis:names:tc:opendocument:xmlns:office:1.0}"
    x = "{urn:oasis:names:tc:opendocument:xmlns:text:1.0}"
    with zipfile.ZipFile(path) as archive:
        root = ET.fromstring(archive.read("content.xml"))
    book = root.find(f"{o}body/{o}spreadsheet")
    out = {}
    for sheet in book.findall(f"{t}table"):
        rows = []
        for row in sheet.iter(f"{t}table-row"):
            cells: list = []
            for cell in row:
                if cell.tag not in (f"{t}table-cell", f"{t}covered-table-cell"):
                    continue
                kind = cell.get(f"{o}value-type")
                if kind in ("float", "percentage", "currency"):
                    value = float(cell.get(f"{o}value"))
                elif kind is None:
                    value = None
                else:
                    value = "\n".join("".join(p.itertext()) for p in cell.findall(f"{x}p"))
                cells.extend([value] * min(int(cell.get(f"{t}number-columns-repeated", "1")), 64))
            while cells and cells[-1] is None:
                cells.pop()
            rows.extend([tuple(cells)] * min(int(row.get(f"{t}number-rows-repeated", "1")), 4))
        out[sheet.get(f"{t}name")] = rows
    return out

# Model function: (label, help, PESA functions by number, sub-function rows to add or take).
FUNCTIONS = [
    ("health", "Health", "The NHS and other health services: their staff and what they buy", ["7."], []),
    ("education", "Education", "Schools, colleges, universities and the rest of education", ["9."], []),
    ("defence", "Defence", "The armed forces, their equipment and the rest of defence", ["2."], []),
    ("public_order", "Police, courts and prisons", "Public order and safety: the police, fire services, courts and prisons",
     ["3."], []),
    ("transport", "Transport", "Roads, railways and the rest of transport", [], ["of which: transport"]),
    ("social_care", "Social care", "Adult and children's social care and related services "
     "(benefits are separate)", ["10."], []),
    ("environment_housing", "Environment and housing", "Waste, pollution, nature, housing and local amenities",
     ["5.", "6."], []),
    ("culture", "Culture, sport and recreation", "Museums, libraries, sport, broadcasting and the arts", ["8."], []),
    ("general", "Government and the economy", "Running government, foreign affairs, and support for business, "
     "science, jobs and farming", ["1.", "4."], ["-of which: transport"]),
]
# The products each function buys, as a starting point that the input-output tables'
# government purchases then scale (a judgement: only products the government buys). Every
# function also buys some public administration, which takes up what PESA's functions
# spend beyond the tables' purchases of their own products.
SEED = {
    "health": {"health": 0.9, "public_administration": 0.1},
    "social_care": {"health": 0.9, "public_administration": 0.1},
    "education": {"education": 0.7, "public_administration": 0.3},
    "defence": {"public_administration": 0.7, "manufacturing": 0.3},
    "public_order": {"public_administration": 1.0},
    "transport": {"transport": 0.5, "public_administration": 0.5},
    "environment_housing": {"energy_water": 0.5, "public_administration": 0.5},
    "culture": {"other_services": 0.7, "public_administration": 0.3},
    "general": {"public_administration": 0.8, "information": 0.2},
}


# Stage S8.1: whom each function serves, for its service level: "health" (the population
# weighted by age, as health care costs more with age), "school" (people aged 4 to 21),
# "older" (people aged 65 and over) or "everyone".
SERVES = {"health": "health", "education": "school", "social_care": "older"}
# Health care per person by age, against people aged 45 to 64: a judgement shaped like the
# profile of public health spending by age in the OBR's fiscal sustainability reports
# (high in the first years of life, lowest in childhood, rising steeply after 65).
HEALTH_WEIGHT = [(0, 4, 1.0), (5, 14, 0.5), (15, 44, 0.7), (45, 64, 1.0), (65, 74, 2.0), (75, 84, 3.0), (85, 90, 4.5)]
# Months over which a service level follows a change in its funding: a judgement (staff are
# hired and let go, contracts run out), with low and high presets.
ADJUST_MONTHS = {"low": 3.0, "central": 6.0, "high": 12.0}


def extract(year: str = "2024", cache: Path = CACHE) -> dict[str, tuple[float, float]]:
    name, fy = EDITIONS[year]
    if name.endswith(".ods"):
        book = read_ods(cache / name)
    else:
        import openpyxl
        wb = openpyxl.load_workbook(cache / name, read_only=True, data_only=True)
        book = {sheet: list(wb[sheet].iter_rows(values_only=True)) for sheet in ("5_3", "5_4", "5_5")}

    def table(sheet: str, stop: str | None = None) -> dict[str, float]:
        """Row label -> the year's outturn, £ million, up to the row starting `stop`."""
        rows = book[sheet]
        header = next(i for i, r in enumerate(rows) if r and fy in [str(c).strip() for c in r if c])
        column = [str(c).strip() if c is not None else "" for c in rows[header]].index(fy)
        out = {}
        for r in rows[header + 2:]:
            label = next((str(c).strip() for c in r[:2] if isinstance(c, str) and c.strip()), "") if r else ""
            if stop and label.startswith(stop):
                break
            value = r[column] if column < len(r) else None  # an .ods row ends at its last value
            if label and isinstance(value, (int, float)):
                out.setdefault(label, float(value))
            elif label and isinstance(value, str) and value.strip().lstrip("-").isdigit():
                out.setdefault(label, float(value))
        return out

    current = table("5_4", "Total public sector current expenditure")
    procurement = table("5_5")
    categories = table("5_3", "Total public sector current expenditure")

    def by_number(values: dict[str, float], number: str) -> float:
        found = [v for k, v in values.items() if k.startswith(number + " ")]
        if len(found) != 1:
            raise SystemExit(f"PESA: function {number} found {len(found)} times")
        return found[0]

    def sub(values: dict[str, float], label: str) -> float:
        found = [v for k, v in values.items() if k.startswith(label)]
        if len(found) != 1:
            raise SystemExit(f"PESA: {label!r} found {len(found)} times")
        return found[0]

    # Spending in a function that is not pay or procurement (see the module's help).
    abroad = sub(categories, "Current grants abroad")
    if year != "2024":
        # Stage S43.7: before Brexit the grants abroad held the payments to the EU, which PESA
        # counts in a line of their own outside the functions ("EU transactions").
        abroad -= sub(current, "EU transactions")
    other = {
        "1.": sub(current, "of which: public sector debt interest") + abroad,
        "4.": sub(categories, "Subsidies to private sector companies") + sub(categories, "Subsidies to public corporations"),
        "10.": sub(categories, "Current grants to persons"),
    }
    raw = {}
    for name, _, _, numbers, subs in FUNCTIONS:
        cur = sum(by_number(current, n) - other.get(n, 0.0) for n in numbers)
        proc = sum(by_number(procurement, n) for n in numbers)
        for s in subs:
            sign = -1.0 if s.startswith("-") else 1.0
            label = s.lstrip("-")
            cur += sign * sub(current, label)
            proc += sign * sub(procurement, label)
        raw[name] = (max(cur - proc, 0.0), proc)
    pay_total = sub(categories, "Pay")
    scale = pay_total / sum(p for p, _ in raw.values())
    out = {name: (pay * scale, proc) for name, (pay, proc) in raw.items()}
    total_proc = sum(proc for _, proc in out.values())
    if abs(total_proc - sub(procurement, "Total public sector gross current procurement")) > 1.0:
        raise SystemExit(f"PESA: the functions' procurement adds to {total_proc}")
    lines = ["function,pay,procurement"] + [f"{n},{p!r},{q!r}" for n, (p, q) in out.items()]
    out_file(year).write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    return out


def table(year: str = "2024") -> dict[str, tuple[float, float]]:
    with open(out_file(year), newline="", encoding="utf-8") as handle:
        return {r["function"]: (float(r["pay"]), float(r["procurement"])) for r in csv.DictReader(handle)}


def split(total: int, weights: list[float]) -> list[int]:
    """Whole pounds in proportion to `weights`, adding exactly to `total`."""
    parts = [round(total * w / sum(weights)) for w in weights]
    parts[-1] = total - sum(parts[:-1])
    return parts


def rake(seed: dict[str, dict[str, float]], rows: dict[str, float], columns: dict[str, float]) -> dict:
    """Iterative proportional fitting of the seed to row and column sums."""
    x = {f: {p: v for p, v in ps.items() if columns.get(p, 0.0) > 0.0} for f, ps in seed.items()}
    for _ in range(10_000):
        for f, ps in x.items():
            s = sum(ps.values())
            for p in ps:
                ps[p] *= rows[f] / s
        worst = 0.0
        for p, target in columns.items():
            if target <= 0.0:
                continue
            s = sum(ps.get(p, 0.0) for ps in x.values())
            worst = max(worst, abs(s / target - 1.0))
            for ps in x.values():
                if p in ps:
                    ps[p] *= target / s
        if worst < 1e-13:
            return x
    raise SystemExit("functions: the products' rake did not converge")


def write(out_dir: Path, pay_monthly: int, procurement_monthly: int, government_products: dict[str, float],
          year: str = "2024") -> str:
    """Writes out_dir/functions/*.csv and returns functions.toml's text. `pay_monthly` and
    `procurement_monthly` are the model's 2024 public pay bill and purchases, whole pounds a
    month; `government_products` the industries block's domestic product per pound of
    government spending."""
    data = table(year)
    names = [f[0] for f in FUNCTIONS]
    pay = split(pay_monthly, [data[n][0] for n in names])
    proc = split(procurement_monthly, [data[n][1] for n in names])
    spend = [a + b for a, b in zip(pay, proc)]
    folder = out_dir / "functions"
    folder.mkdir(parents=True, exist_ok=True)
    lines = ["function,pay,spending"] + [f"{n},{a},{s}" for n, a, s in zip(names, pay, spend)]
    (folder / "split.csv").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    # Product shares per pound of each function's spending: every function buys the same
    # domestic share as government purchases as a whole, and together they buy the tables'
    # mix.
    # Stage S43.7: a product under a millionth is none (the 2017 tables leave rounding dust of
    # about 5e-9 in a few, which no function's seed buys).
    government_products = {p: (v if v > 1e-6 else 0.0) for p, v in government_products.items()}
    domestic = sum(government_products.values())
    total = float(sum(spend))
    raked = rake(SEED, {n: s / total * domestic for n, s in zip(names, spend)}, government_products)
    lines = ["function,product,value"]
    for n, s in zip(names, spend):
        for p in government_products:
            lines.append(f"{n},{p},{raked[n].get(p, 0.0) * total / s!r}")
    (folder / "products.csv").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    lines = ["age,weight"]
    for first, last, weight in HEALTH_WEIGHT:
        lines += [f"{age},{weight!r}" for age in range(first, last + 1)]
    (folder / "health_weights.csv").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    return rules(pay, spend, year)


# Stage S13.7: what a bill on these lines weighs in political capital (capital.toml): the
# functions of at least 5% of the spending the player sets (with the benefits bill and public
# investment, calibrate.py), so a quarter off the NHS costs more than a penny on a duty.
# Defence (about 4%) and the smaller lines weigh 1.
BIG_LINES = {"health": 3, "education": 3, "public_order": 3, "social_care": 3}


def rules(pay: list[int], spend: list[int], year: str = "2024") -> str:
    tree, edition = ("uk", "PESA 2025") if year == "2024" else ("uk" + year, "PESA 2019")
    names = ", ".join(f'"{f[0]}"' for f in FUNCTIONS)
    labels = ", ".join(f'"{f[1]}"' for f in FUNCTIONS)
    levers = ""
    for (name, label, doc, _, _), s in zip(FUNCTIONS, spend):
        levers += f'''
[lever.spending_{name}]
label = "{label}"
group = "Public services"
type = "money"
unit = "GBP/month"
default = {s}
range = [0, {2 * s}]
leaning = "left"
# Its pay and purchases keep their {year} split.
doc = "{doc}, in {year} prices"
'''
        if name in BIG_LINES:
            levers += f"capital_weight = {BIG_LINES[name]}\n"
    pay_terms = " + ".join(f"muldiv(spending_{f[0]}, function_pay[function: {k}], function_spending[function: {k}])"
                           for k, f in enumerate(FUNCTIONS))
    total_terms = " + ".join(f"spending_{f[0]}" for f in FUNCTIONS)
    def pick(values):
        out = values[-1]
        for k in range(len(values) - 2, -1, -1):
            out = f"select(coord(function) == {k}, {values[k]}, {out})"
        return out
    whom = {"health": "health_need", "school": "school_age_population", "older": "older_population",
            "everyone": "population_total"}
    served = pick([whom[SERVES.get(f[0], "everyone")] for f in FUNCTIONS])
    lever_chain = pick([f"spending_{f[0]}" for f in FUNCTIONS])
    chain = "spending_" + FUNCTIONS[-1][0]
    for k in range(len(FUNCTIONS) - 2, -1, -1):
        chain = f"select(coord(function) == {k}, spending_{FUNCTIONS[k][0]}, {chain})"
    return f'''# Public spending by function (stage S8.0). GENERATED by tools/uk/calibrate.py from
# tools/uk/functions.py and models/{tree}/data/functions.csv (HM Treasury, {edition}); do not
# edit.
#
# A lever per function, in {year} prices. Each function's pay and purchases keep their {year}
# split, and the economy reads their sums, the public pay bill and purchases, as before.

[dim.function]
members = [{names}]
labels = [{labels}]

[param.function_pay]
doc = "Each function's pay bill, {year}, a month"
type = "money"
unit = "GBP/month"
dims = ["function"]
data = "functions/split.csv"
column = "pay"

[param.function_spending]
doc = "Each function's pay and purchases, {year}, a month"
type = "money"
unit = "GBP/month"
dims = ["function"]
data = "functions/split.csv"
column = "spending"

[param.function_products]
doc = "Domestic product bought per pound of each function's spending"
type = "real"
unit = "1"
dims = ["function", "product"]
data = "functions/products.csv"
{levers}
[var.public_pay_bill]
label = "Public sector pay bill ({year} prices)"
type = "money"
unit = "GBP/month"
phase = "labour"
doc = "The functions' pay, each at its {year} share of the function's spending"
expr = "{pay_terms}"

[var.procurement_bill]
label = "Purchases of goods and services ({year} prices)"
type = "money"
unit = "GBP/month"
phase = "labour"
doc = "The functions' spending other than pay"
expr = "{total_terms} - public_pay_bill"

[var.spending_by_function]
label = "Spending, by function"
doc = "Each function's pay and purchases, at this month's prices"
type = "real"
unit = "GBP/month"
phase = "accounts"
dims = ["function"]
expr = "{chain} * trend_index"

[var.government_demand]
label = "Government demand for UK products"
type = "real"
unit = "GBP/month"
phase = "accounts"
dims = ["product"]
expr = "sum(spending_by_function * function_products, function)"

[var.public_services_spending]
label = "Public services"
doc = "Pay and purchases of all functions, at this month's prices"
type = "real"
unit = "GBP/month"
phase = "accounts"
expr = "sum(spending_by_function, function)"

# ------------------------------------------------------- what services deliver (stage S8.1)

[param.health_age_weight]
doc = "Health care per person by age, against people aged 45 to 64 (a judgement shaped like the OBR's profile of health spending by age)"
type = "real"
unit = "1"
dims = ["age"]
data = "functions/health_weights.csv"
column = "weight"

[param.service_adjust_months]
doc = "Months over which a service follows a change in its funding (a judgement)"
type = "real"
unit = "1"
low = {ADJUST_MONTHS["low"]!r}
central = {ADJUST_MONTHS["central"]!r}
high = {ADJUST_MONTHS["high"]!r}

[var.health_need]
label = "People weighted by their need for health care"
doc = "The population, each person weighted by the health care people of that age need"
type = "real"
unit = "person"
phase = "accounts"
expr = "sum(population * health_age_weight, region, sex, age)"

[var.school_age_population]
label = "People aged 4 to 21"
type = "real"
unit = "person"
phase = "accounts"
expr = "sum(select(coord(age) >= 4 and coord(age) <= 21, population, 0.0), region, sex, age)"

[var.older_population]
label = "People aged 65 and over"
type = "real"
unit = "person"
phase = "accounts"
expr = "sum(select(coord(age) >= 65, population, 0.0), region, sex, age)"

[var.people_served]
doc = "Whom each function serves: health the population weighted by need, education people aged 4 to 21, social care people aged 65 and over, the rest everyone"
type = "real"
unit = "person"
phase = "accounts"
dims = ["function"]
expr = "{served}"

[var.people_served_first]
doc = "The people each function served in the first month"
type = "real"
unit = "person"
phase = "accounts"
dims = ["function"]
expr = "select(prev(people_served_first) > 0.0, prev(people_served_first), people_served)"
initial = 0.0

[var.real_spending_by_function]
doc = "Each function's spending lever: pay and purchases in {year} prices"
type = "money"
unit = "GBP/month"
phase = "accounts"
dims = ["function"]
expr = "{lever_chain}"

[var.service_target]
doc = "Each function's real spending per person it serves, against the first month: where its service level is heading"
type = "real"
unit = "1"
phase = "accounts"
dims = ["function"]
expr = "(real_spending_by_function / function_spending) / (people_served / people_served_first)"

[var.service_level]
label = "Service level, by function"
doc = "Real spending per person served, against the first month (100%), followed over a few months"
type = "real"
unit = "1"
phase = "accounts"
dims = ["function"]
expr = "prev(service_level) + (service_target - prev(service_level)) / service_adjust_months"
initial = 1.0

[var.service_level_overall]
label = "Service level, all public services"
# The functions' service levels, weighted by their spending in {year}.
doc = "Spending per person served, after prices, compared with the first month"
type = "real"
unit = "1"
phase = "accounts"
expr = "sum(service_level * function_spending, function) / sum(function_spending, function)"
'''


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--year", default="2024")
    parser.add_argument("--cache", type=Path, default=CACHE)
    args = parser.parse_args()
    values = extract(args.year, args.cache)
    for name, (pay, proc) in values.items():
        print(f"{name:20} pay {pay:9,.0f}  procurement {proc:9,.0f}  (£m, {EDITIONS[args.year][1]})")
