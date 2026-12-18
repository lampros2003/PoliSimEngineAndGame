"""The UK's population by region, sex and single year of age (stage S3.6).

    python tools/uk/population.py          extract from the cached downloads and check
    python tools/uk/population.py --year 2017      another mid-year, into models/uk2017/data

Stage S43.1: another year comes from ONS's detailed time series of the mid-year estimates
(MYEB1 people by local authority, sex and single year of age; MYEB3 components of change by
local authority; `pipeline.py fetch myeb2024`), summed to the ITL1 regions with the local
authorities' regions read from the order of the mid-2024 tables (MYE2), and the life table
for the three years ending in that year. The 2024 files are made as before.

Reads two ONS workbooks that `python tools/uk/pipeline.py fetch mye24 lifetables`
downloads into .cache/uk/ (both under the Open Government Licence v3.0):

- mid-2024 population estimates: MYE2 (people by single year of age, 0 to 89 and 90 and
  over, by sex) and MYE3 (components of change, mid-2023 to mid-2024), for the 12 ITL1
  regions: the nine English regions, Wales, Scotland and Northern Ireland;
- national life tables for the UK, 2022-2024: the probability of dying within a year by
  single year of age and sex.

Writes into models/uk/data/:

- population.csv: region, sex, age, people (mid-2024);
- population_change.csv: per region, the population at mid-2023 and mid-2024, births,
  deaths, net internal and net international migration and ONS's "other" adjustment;
- life_table.csv: sex, age, qx. The open group 90 and over gets 1 - exp(-1 / e90), the
  death rate of a stationary population above 90, from the expectation of life at 90.

and POPULATION.md with the sources, file checksums and checks: the cells add up to each
region's published total and to the UK's, and each region's change adds up.
"""

from __future__ import annotations

import csv
import hashlib
import io
import json
import math
import sys
from pathlib import Path

import openpyxl

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / ".cache" / "uk"
OUT = ROOT / "models" / "uk" / "data"

# ITL1 regions in ONS order: (member name in the model, ONS code, ONS name)
REGIONS = [
    ("north_east", "E12000001", "North East"),
    ("north_west", "E12000002", "North West"),
    ("yorkshire", "E12000003", "Yorkshire and The Humber"),
    ("east_midlands", "E12000004", "East Midlands"),
    ("west_midlands", "E12000005", "West Midlands"),
    ("east", "E12000006", "East of England"),
    ("london", "E12000007", "London"),
    ("south_east", "E12000008", "South East"),
    ("south_west", "E12000009", "South West"),
    ("wales", "W92000004", "Wales"),
    ("scotland", "S92000003", "Scotland"),
    ("northern_ireland", "N92000002", "Northern Ireland"),
]
UK = "K02000001"
TOP_AGE = 90  # 90 and over


def rows_of(sheet) -> dict[str, tuple]:
    """Data rows of an ONS table sheet by area code; the header row starts with 'Code'."""
    out, header = {}, None
    for row in sheet.iter_rows(values_only=True):
        if header is None:
            if row and row[0] == "Code":
                header = row
            continue
        if row and row[0]:
            out[row[0]] = row
    return {"header": header, **out}


def write_csv(path: Path, header: list[str], rows: list[list]) -> None:
    buffer = io.StringIO()
    writer = csv.writer(buffer, lineterminator="\n")
    writer.writerow(header)
    writer.writerows(rows)
    path.write_text(buffer.getvalue(), encoding="utf-8", newline="\n")


def main() -> int:
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--year", type=int, default=2024)
    parser.add_argument("--cache", type=Path, default=CACHE, help="folder of the downloads (default .cache/uk)")
    parser.add_argument("--out", type=Path, help="folder to write into (default models/uk/data, or models/uk<year>/data)")
    args = parser.parse_args()
    if args.year != 2024:
        return other_year(args.year, args.cache, args.out or ROOT / "models" / f"uk{args.year}" / "data")
    mye = openpyxl.load_workbook(CACHE / "mye24.xlsx", read_only=True, data_only=True)
    checks: list[str] = []
    problems = 0

    # ---- people by region, sex and age
    population = []
    totals = {}
    for sex, sheet in (("female", "MYE2 - Females"), ("male", "MYE2 - Males")):
        table = rows_of(mye[sheet])
        header = table["header"]
        ages = [str(a) for a in range(TOP_AGE)] + [f"{TOP_AGE}+"]
        columns = [header.index(a) for a in ages]
        for name, code, _ in REGIONS:
            row = table[code]
            people = [int(row[c]) for c in columns]
            for age, n in enumerate(people):
                population.append([name, sex, age, n])
            totals[(name, sex)] = (sum(people), int(row[header.index("All ages")]))
        uk_row = table[UK]
        totals[("uk", sex)] = (sum(n for r, s, _, n in population if s == sex), int(uk_row[header.index("All ages")]))
    write_csv(OUT / "population.csv", ["region", "sex", "age", "people"], population)

    checks.append("## Cells add up to the published totals\n\n| Area | Sex | Sum of ages | Published | Difference |\n|---|---|---:|---:|---:|")
    for (area, sex), (summed, published) in totals.items():
        checks.append(f"| {area} | {sex} | {summed:,} | {published:,} | {summed - published:,} |")
        problems += summed != published

    # ---- components of change, mid-2023 to mid-2024
    table = rows_of(mye["MYE3"])
    h = table["header"]
    col = {name: h.index(name) for name in ("Estimated Population mid-2023", "Births", "Deaths", "Internal Migration Net",
                                            "International Migration Net", "Other", "Estimated Population mid-2024")}
    change = []
    checks.append("\n## Each region's change adds up\n\nmid-2023 + births - deaths + net internal + net international + other = mid-2024\n\n"
                  "| Region | mid-2023 | Births | Deaths | Internal | International | Other | mid-2024 | Residual |\n"
                  "|---|---:|---:|---:|---:|---:|---:|---:|---:|")
    for name, code, _ in REGIONS:
        r = table[code]
        v = {k: int(r[i]) for k, i in col.items()}
        residual = (v["Estimated Population mid-2023"] + v["Births"] - v["Deaths"] + v["Internal Migration Net"]
                    + v["International Migration Net"] + v["Other"] - v["Estimated Population mid-2024"])
        problems += residual != 0
        change.append([name, v["Estimated Population mid-2023"], v["Births"], v["Deaths"], v["Internal Migration Net"],
                       v["International Migration Net"], v["Other"], v["Estimated Population mid-2024"]])
        checks.append(f"| {name} | {v['Estimated Population mid-2023']:,} | {v['Births']:,} | {v['Deaths']:,} | "
                      f"{v['Internal Migration Net']:,} | {v['International Migration Net']:,} | {v['Other']:,} | "
                      f"{v['Estimated Population mid-2024']:,} | {residual:,} |")
        mid2024 = sum(totals[(name, s)][1] for s in ("female", "male"))
        problems += mid2024 != v["Estimated Population mid-2024"]
    write_csv(OUT / "population_change.csv",
              ["region", "population_2023", "births", "deaths", "internal_net", "international_net", "other",
               "population_2024"], change)

    # ---- life table, 2022-2024
    life = openpyxl.load_workbook(CACHE / "lifetables.xlsx", read_only=True, data_only=True)
    sheet = life["2022-2024"]
    rows = list(sheet.iter_rows(values_only=True))
    header_at = next(i for i, r in enumerate(rows) if r and r[0] == "age")
    header = rows[header_at]
    starts = {"male": 0, "female": header.index("age", 1)}
    table_rows = [r for r in rows[header_at + 1:] if r and isinstance(r[0], (int, float))]
    qx_rows = []
    for sex in ("female", "male"):
        s = starts[sex]
        by_age = {int(r[s]): r[s: s + 6] for r in table_rows if r[s] is not None}
        for age in range(TOP_AGE):
            qx_rows.append([sex, age, by_age[age][2]])
        e90 = float(by_age[TOP_AGE][5])
        qx_rows.append([sex, TOP_AGE, round(1 - math.exp(-1 / e90), 6)])
    write_csv(OUT / "life_table.csv", ["sex", "age", "qx"], qx_rows)

    # ---- provenance
    sources = []
    for file, title in (("mye24.xlsx", "Population estimates for the UK, England, Wales, Scotland and Northern Ireland: mid-2024 (tables MYE2, MYE3)"),
                        ("lifetables.xlsx", "National life tables, United Kingdom, 2022 to 2024")):
        data = (CACHE / file).read_bytes()
        meta_path = CACHE / file.replace(".xlsx", ".meta.json")
        retrieved = json.loads(meta_path.read_text())["retrieved"] if meta_path.exists() else "unknown"
        sources.append(f"| {title} | `{file}` | {retrieved} | `{hashlib.sha256(data).hexdigest()[:16]}` |")
    text = ["# UK population data", "",
            "Generated by `python tools/uk/population.py`; do not edit. Source: Office for National Statistics,",
            "licensed under the Open Government Licence v3.0.", "",
            "| Source | Cached file | Retrieved | SHA-256 (first 16) |", "|---|---|---|---|", *sources, "", *checks, ""]
    (OUT / "POPULATION.md").write_text("\n".join(text), encoding="utf-8", newline="\n")
    people = sum(r[3] for r in population)
    print(f"population.csv: {len(population)} cells, {people:,} people; life_table.csv: {len(qx_rows)} rows; "
          f"{problems} check(s) failed")
    return 1 if problems else 0


def life_table(life, sheet_name: str) -> list[list]:
    """Probability of dying within a year by sex and single year of age, from one sheet."""
    rows = list(life[sheet_name].iter_rows(values_only=True))
    header_at = next(i for i, r in enumerate(rows) if r and r[0] == "age")
    header = rows[header_at]
    starts = {"male": 0, "female": header.index("age", 1)}
    table_rows = [r for r in rows[header_at + 1:] if r and isinstance(r[0], (int, float))]
    qx_rows = []
    for sex in ("female", "male"):
        s = starts[sex]
        by_age = {int(r[s]): r[s: s + 6] for r in table_rows if r[s] is not None}
        for age in range(TOP_AGE):
            qx_rows.append([sex, age, by_age[age][2]])
        e90 = float(by_age[TOP_AGE][5])
        qx_rows.append([sex, TOP_AGE, round(1 - math.exp(-1 / e90), 6)])
    return qx_rows


def la_regions(mye) -> dict[str, str]:
    """Each local authority's ITL1 region: the mid-2024 table MYE2 lists the regions, each
    followed by its counties and local authorities; Wales, Scotland and Northern Ireland are
    their own regions."""
    codes = {code: name for name, code, _ in REGIONS}
    out, region = {}, None
    for row in mye["MYE2 - Females"].iter_rows(values_only=True):
        if not row or not row[0] or row[0] == "Code":
            continue
        code = str(row[0])
        if code in codes:
            region = codes[code]
        elif code[:3] in ("E06", "E07", "E08", "E09") and region:
            out[code] = region
        elif code[:3] in ("W06", "S12", "N09"):
            out[code] = {"W": "wales", "S": "scotland", "N": "northern_ireland"}[code[0]]
    return out


def other_year(year: int, cache: Path, out: Path) -> int:
    """Stage S43.1: population.csv, population_change.csv, life_table.csv and POPULATION.md
    for another mid-year, from the detailed time series."""
    mye = openpyxl.load_workbook(cache / "mye24.xlsx", read_only=True, data_only=True)
    region_of = la_regions(mye)
    myeb = openpyxl.load_workbook(cache / "myeb2024.xlsx", read_only=True, data_only=True)
    names = [name for name, _, _ in REGIONS]
    checks: list[str] = []
    problems = 0

    def header_and_rows(sheet):
        rows = myeb[sheet].iter_rows(values_only=True)
        for row in rows:
            if row and row[0] == "ladcode23":
                header = list(row)
                break
        return header, (r for r in rows if r and r[0])

    people: dict[tuple[str, str, int], int] = {}
    mid2024: dict[tuple[str, str, int], int] = {}
    header, rows = header_and_rows("MYEB1")
    col, col24 = header.index(f"population_{year}"), header.index("population_2024")
    missing = set()
    for r in rows:
        region = region_of.get(r[0])
        if region is None:
            missing.add(r[0])
            continue
        key = (region, "female" if r[3] == "f" else "male", min(int(r[4]), TOP_AGE))
        people[key] = people.get(key, 0) + int(r[col])
        mid2024[key] = mid2024.get(key, 0) + int(r[col24])
    problems += len(missing)
    population = [[region, sex, age, people[(region, sex, age)]]
                  for region in names for sex in ("female", "male") for age in range(TOP_AGE + 1)]
    out.mkdir(parents=True, exist_ok=True)
    write_csv(out / "population.csv", ["region", "sex", "age", "people"], population)
    # The series' mid-2024 against the mid-2024 tables the 2024 model starts from.
    committed = {(r["region"], r["sex"], int(r["age"])): int(r["people"])
                 for r in csv.DictReader((OUT / "population.csv").read_text(encoding="utf-8").splitlines())}
    parted = sum(1 for k, v in committed.items() if mid2024.get(k) != v)
    problems += parted
    checks.append(f"## The series against the mid-2024 tables\n\nLocal authorities without a region: {len(missing)}. "
                  f"Cells of mid-2024 (region, sex, age) that differ from models/uk/data/population.csv: {parted} of "
                  f"{len(committed)}.\n")

    header, rows = header_and_rows("MYEB3")
    fields = {"population_before": f"population_{year - 1}", "births": f"births_{year}", "deaths": f"deaths_{year}",
              "internal_net": f"internal_net_{year}", "international_net": f"international_net_{year}",
              "other": f"other_change_{year}", "population_after": f"population_{year}"}
    index = {k: header.index(v) for k, v in fields.items()}
    change = {name: {k: 0 for k in fields} for name in names}
    for r in rows:
        region = region_of.get(r[0])
        if region is None:
            continue
        for k, i in index.items():
            change[region][k] += int(r[i])
    checks.append(f"## Each region's change adds up\n\nmid-{year - 1} + births - deaths + net internal + net international + other "
                  f"= mid-{year}\n\n| Region | mid-{year - 1} | Births | Deaths | Internal | International | Other | mid-{year} | "
                  "Residual | Cells |\n|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    lines = []
    for name in names:
        v = change[name]
        residual = (v["population_before"] + v["births"] - v["deaths"] + v["internal_net"] + v["international_net"]
                    + v["other"] - v["population_after"])
        cells = sum(people[(name, s, a)] for s in ("female", "male") for a in range(TOP_AGE + 1))
        # Scotland's and Northern Ireland's components are published rounded (to the hundred in
        # Scotland), so a region may part from its total by that rounding, never by more.
        problems += abs(residual) > 100 or cells != v["population_after"]
        lines.append([name] + [v[k] for k in fields])
        checks.append(f"| {name} | {v['population_before']:,} | {v['births']:,} | {v['deaths']:,} | {v['internal_net']:,} | "
                      f"{v['international_net']:,} | {v['other']:,} | {v['population_after']:,} | {residual:,} | {cells:,} |")
    write_csv(out / "population_change.csv",
              ["region", f"population_{year - 1}", "births", "deaths", "internal_net", "international_net", "other",
               f"population_{year}"], lines)

    life = openpyxl.load_workbook(cache / "lifetables.xlsx", read_only=True, data_only=True)
    sheet = f"{year - 2}-{year}"
    qx_rows = life_table(life, sheet)
    write_csv(out / "life_table.csv", ["sex", "age", "qx"], qx_rows)

    sources = []
    for file, title in (("myeb2024.xlsx", "Population estimates, detailed time series 2011 to 2024 (tables MYEB1, MYEB3)"),
                        ("mye24.xlsx", "Population estimates, mid-2024 (table MYE2: which region each local authority is in)"),
                        ("lifetables.xlsx", f"National life tables, United Kingdom, {year - 2} to {year}")):
        data = (cache / file).read_bytes()
        meta_path = cache / file.replace(".xlsx", ".meta.json")
        retrieved = json.loads(meta_path.read_text())["retrieved"] if meta_path.exists() else "unknown"
        sources.append(f"| {title} | `{file}` | {retrieved} | `{hashlib.sha256(data).hexdigest()[:16]}` |")
    text = [f"# UK population data, mid-{year}", "",
            f"Generated by `python tools/uk/population.py --year {year}`; do not edit. Source: Office for National",
            "Statistics, licensed under the Open Government Licence v3.0. The detailed series is ONS's latest",
            f"(published 2025), so mid-{year} is the revised estimate, consistent with the mid-2024 tables.", "",
            "| Source | Cached file | Retrieved | SHA-256 (first 16) |", "|---|---|---|---|", *sources, "", *checks, ""]
    (out / "POPULATION.md").write_text("\n".join(text), encoding="utf-8", newline="\n")
    total = sum(r[3] for r in population)
    print(f"{out}: population.csv {len(population)} cells, {total:,} people; life table {sheet}; {problems} check(s) failed")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
