"""Synthetic UK households (stage S4.1).

    python tools/uk/households.py            build models/uk/households/ from cached tables
    python tools/uk/households.py --records 100000 --out DIR      a larger set elsewhere

Builds 20,000 household records from published tables only (all ONS, Open Government
Licence v3.0), which `python tools/uk/pipeline.py fetch households2025 ashe3 ashe6`
downloads, together with models/uk/data/population.csv:

- households by type, 2024 (Families and households in the UK, table 7);
- annual gross pay of employees by region and by age group, for men and women, 2024
  (Annual Survey of Hours and Earnings, tables 3.7a and 6.7a: the 10th to 90th
  percentiles);
- people by region, sex and single year of age, mid-2024.

Each record is drawn at random (a fixed seed, so the file is reproducible): a household
type at the published mix, members' ages from the population, employment by an assumed
age profile, employees' pay from ASHE's percentiles for their region and sex, scaled by
their age group, and pensions for those over state pension age. The records are then
weighted by exponential calibration (raking) so that the weighted households match the
published people by region, sex and age band, households by type, and employment by
region (stage S6.2).

Writes models/uk/households/households.csv (one row per household, its weight a whole
number of households) and HOUSEHOLDS.md, which lists every target, its published value,
the weighted records' value and the error. Every judgement is in ASSUMPTIONS below.
"""

from __future__ import annotations

import csv
import io
import math
import random
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / ".cache" / "uk"
DATA = ROOT / "models" / "uk" / "data"
OUT = ROOT / "models" / "uk" / "households"
SEED = 20241
RECORDS = 20_000

REGIONS = ["north_east", "north_west", "yorkshire", "east_midlands", "west_midlands", "east", "london",
           "south_east", "south_west", "wales", "scotland", "northern_ireland"]
REGION_CODES = ["E12000001", "E12000002", "E12000003", "E12000004", "E12000005", "E12000006", "E12000007",
                "E12000008", "E12000009", "W92000004", "S92000003", "N92000002"]
AGE_BANDS = [(0, 15), (16, 24), (25, 34), (35, 49), (50, 64), (65, 74), (75, 90)]
ASHE_AGES = [(16, 17, "16-17"), (18, 21, "18-21"), (22, 29, "22-29"), (30, 39, "30-39"), (40, 49, "40-49"),
             (50, 59, "50-59"), (60, 90, "60+")]
PERCENTILES = [10, 20, 25, 30, 40, 50, 60, 70, 75, 80, 90]

# Judgements the published tables do not settle. Each is a round, documented figure.
ASSUMPTIONS = {
    # Chance of being in work by age (the shape of the Labour Force Survey's rates; the
    # level is then calibrated to total employment).
    "employment_rate": [(16, 17, 0.25), (18, 24, 0.62), (25, 34, 0.84), (35, 49, 0.85), (50, 64, 0.72),
                        (65, 69, 0.24), (70, 90, 0.06)],
    "self_employed_share": 0.13,  # of people in work
    "self_employed_pay_factor": 0.8,  # self-employment income against employees' pay at the same draw
    "lone_parent_female_share": 0.86,
    "state_pension_age": 66,
    "state_pension_full": 221.20 * 52,  # new State Pension, 2024-25, £ a year
    "state_pension_average_share": 0.85,  # of the full rate, across pensioners
    # Stage S14.5: each pensioner's State Pension is the average times a spread with mean one
    # (log-normal, this standard deviation of the log), so that pensioners do not all sit on
    # one amount and cross the poverty line together. DWP's caseload by weekly amount runs
    # from under £100 (reduced old basic pensions) to over £300 (large additional pensions),
    # most between about £150 and £250 a week: a spread of about a quarter either way. The
    # total is kept: the factors are scaled so their weighted mean over pensioners is one.
    "state_pension_spread": 0.25,
    "private_pension_share": 0.6,  # pensioners with an occupational or personal pension
    "private_pension_median": 6_000,  # £ a year
    "pay_tails": (0.4, 2.0),  # pay at the 1st and 99th percentiles, as multiples of the 10th and 90th
    # Above the 99th percentile pay follows a Pareto tail with this index (HMRC's survey of
    # personal incomes puts the UK's top-income index near 2; with the 99th percentile at
    # twice the 90th, the households' National Insurance comes within 2% of the published
    # total, the check that depends on pay alone).
    "pareto_index": 2.0,
    # People outside households (the population estimates include them): care homes and
    # other communal establishments for 75 and over, student halls for 16 to 24. The person
    # targets are then scaled to ONS's count of people in households (table 8).
    "communal_share_75_plus": 0.05,
    "communal_share_16_24": 0.04,
    # Couples without children: half drawn from all adult ages, half from 55 and over
    # (couples whose children have left), which the population's age mix alone undercounts.
    "older_couple_share": 0.5,
}

# Household types: (key, table 7 label, adults, dependent children, adult age ranges)
TYPES = [
    ("one_under_65", "   Under 65", [(18, 64)], (0, 0)),
    ("one_65_plus", "   65 or over", [(65, 90)], (0, 0)),
    ("unrelated_adults", "Two or more unrelated adults", [(18, 40), (18, 40)], (0, 0)),
    ("couple_no_children", "      No children [note 7]", [(20, 90), None], (0, 0)),
    ("couple_one_or_two", "      1 to 2 dependent children", [(22, 58), None], (1, 2)),
    ("couple_three_plus", "      3 or more dependent children", [(25, 55), None], (3, 5)),
    ("couple_grown_children", "      Non-dependent children", [(42, 72), None, (18, 34)], (0, 0)),
    ("lone_parent", "      Dependent children", [(18, 58)], (1, 3)),
    ("lone_parent_grown", "      Non-dependent children", [(40, 78), (18, 34)], (0, 0)),
    ("multi_family", "Multi-family households", [(25, 60), None, (20, 45), None], (1, 2)),
]
# Further adults some households have: (type, age range, how many more: 0 to this)
EXTRA_ADULTS = {"unrelated_adults": ((18, 40), 2), "couple_grown_children": ((18, 34), 1),
                "lone_parent_grown": ((18, 34), 1)}


def load_targets(year: int = 2024, cache: Path = CACHE):
    pop = {}
    for r in csv.DictReader((DATA / "population.csv").read_text(encoding="utf-8").splitlines()):
        pop[(r["region"], r["sex"], int(r["age"]))] = int(r["people"])
    import openpyxl  # only for a full build from the ONS tables
    wb = openpyxl.load_workbook(cache / "households2025.xlsx", read_only=True, data_only=True)
    rows = list(wb["7"].iter_rows(values_only=True))
    header = next(r for r in rows if r and r[0] and str(r[0]).startswith("Number of households"))
    col = list(header).index(f"{year} Estimate")
    start = rows.index(header)
    counts, seen = {}, {}
    for r in rows[start + 1:]:
        if not r or not r[0]:
            continue
        label = str(r[0])
        seen[label] = seen.get(label, 0) + 1
        # "Non-dependent children" appears twice: couples first, then lone parents.
        for key, want, *_ in TYPES:
            if label.startswith(want) and key not in counts:
                if want.strip().startswith("Non-dependent") and key == "lone_parent_grown" and seen[label] < 2:
                    continue
                if want.strip().startswith("Dependent children") and key == "lone_parent" and label.strip().startswith("Non"):
                    continue
                counts[key] = float(r[col]) * 1000
                break
    if len(counts) != len(TYPES):
        raise SystemExit(f"households table 7: found {sorted(counts)}")
    rows8 = list(wb["8"].iter_rows(values_only=True))
    header8 = next(r for r in rows8 if r and r[0] and str(r[0]).startswith("Number of people"))
    total8 = next(r for r in rows8 if r and r[0] and str(r[0]).startswith("All people in households"))
    people_in_households = float(total8[list(header8).index(f"{year} Estimate")]) * 1000
    return pop, counts, people_in_households


# Stage S43.7: each year's ASHE tables 3.7a and 6.7a: the cached zip and the workbook in it.
ASHE = {
    2024: (("ashe3.zip", "Work Region Occupation SOC20 (2) Table 3.7a   Annual pay - Gross 2024.xlsx"),
           ("ashe6.zip", "Age Group Table 6.7a   Annual pay - Gross 2024.xlsx")),
    2017: (("ashe3_2017.zip", "Work Region Occupation SOC10 (2) Table 3.7a   Annual pay - Gross 2017.xls"),
           ("ashe6_2017.zip", "Age Group Table 6.7a   Annual pay - Gross 2017.xls")),
}


def load_pay(year: int = 2024, cache: Path = CACHE):
    """ASHE annual gross pay percentiles for a year (2024 unless named): by (sex, region) and
    medians by (sex, age group)."""
    def sheet_rows(zip_name: str, member: str, sheet: str):
        data = zipfile.ZipFile(cache / zip_name).read(member)
        if member.endswith(".xls"):  # Stage S43.7: 2017's tables are the old format
            import xlrd
            book = xlrd.open_workbook(file_contents=data)
            rows = [tuple(book.sheet_by_name(sheet).row_values(r)) for r in range(book.sheet_by_name(sheet).nrows)]
            # Percentile headings are numbers there (10.0); here they are read as "10".
            return [tuple(str(int(c)) if isinstance(c, float) and c.is_integer() and r and r[0] == "Description" else c
                          for c in r) for r in rows]
        import openpyxl
        wb = openpyxl.load_workbook(io.BytesIO(data), read_only=True, data_only=True)
        return list(wb[sheet].iter_rows(values_only=True))
    (zip3, member3), (zip6, member6) = ASHE[year]

    def number(x):
        try:
            return float(str(x).replace(",", ""))
        except (TypeError, ValueError):
            return None

    by_region, by_age = {}, {}
    for sex, sheet in (("male", "Male"), ("female", "Female")):
        rows = sheet_rows(zip3, member3, sheet)
        header = [str(c).strip() if c is not None else "" for c in next(r for r in rows if r and r[0] == "Description")]
        cols = {p: header.index(str(p)) for p in PERCENTILES if str(p) in header}
        cols[50] = header.index("Median")
        for region, code in zip(REGIONS, REGION_CODES):
            row = next(r for r in rows if r and r[1] and str(r[1]).strip() == code)
            by_region[(sex, region)] = [number(row[cols[p]]) for p in PERCENTILES]
        rows = sheet_rows(zip6, member6, sheet)
        header = [str(c).strip() if c is not None else "" for c in next(r for r in rows if r and r[0] == "Description")]
        median = header.index("Median")
        for _, _, label in ASHE_AGES:
            row = next(r for r in rows if r and str(r[0]).strip().rstrip("b").strip() == label)
            by_age[(sex, label)] = number(row[median])
        by_age[(sex, "all")] = number(next(r for r in rows if r and str(r[0]).strip() == "All employees")[median])
    # Stage S43.7: ASHE 2017 suppresses men's pay at 16 and 17 ("x"). It is taken as women's at
    # that age times men's pay against women's at 18 to 21.
    for sex, other in (("male", "female"), ("female", "male")):
        if by_age[(sex, "16-17")] is None:
            by_age[(sex, "16-17")] = by_age[(other, "16-17")] * by_age[(sex, "18-21")] / by_age[(other, "18-21")]
    return by_region, by_age


def pay_at(u: float, points: list[float | None]) -> float:
    """Pay at percentile u (0 to 1), log-linear between ASHE's percentiles, with tails."""
    known = [(p / 100, v) for p, v in zip(PERCENTILES, points) if v]
    low_tail, high_tail = ASSUMPTIONS["pay_tails"]
    known = [(0.01, known[0][1] * low_tail)] + known + [(0.99, known[-1][1] * high_tail)]
    if u > 0.99:
        u = min(u, 0.99995)
        return known[-1][1] * (0.01 / (1 - u)) ** (1 / ASSUMPTIONS["pareto_index"])
    u = max(u, 0.01)
    for (p0, v0), (p1, v1) in zip(known, known[1:]):
        if p0 <= u <= p1:
            return math.exp(math.log(v0) + (math.log(v1) - math.log(v0)) * (u - p0) / (p1 - p0))
    return known[-1][1]


def build(rng: random.Random, pop, counts, pay_region, pay_age):
    ages_all = {}
    for (region, sex, age), n in pop.items():
        ages_all[age] = ages_all.get(age, 0) + n
    region_people = {r: sum(n for (rr, _, _), n in pop.items() if rr == r) for r in REGIONS}

    def draw_age(lo, hi):
        ages = list(range(lo, hi + 1))
        return rng.choices(ages, weights=[ages_all[a] for a in ages])[0]

    def employed(age):
        for lo, hi, rate in ASSUMPTIONS["employment_rate"]:
            if lo <= age <= hi:
                return rng.random() < rate
        return False

    def pay(sex, region, age):
        u = rng.random()
        base = pay_at(u, pay_region[(sex, region)])
        label = next(l for lo, hi, l in ASHE_AGES if lo <= age <= hi)
        return base * pay_age[(sex, label)] / pay_age[(sex, "all")]

    type_keys = [t[0] for t in TYPES]
    type_weights = [counts[k] for k in type_keys]
    records = []
    for hid in range(1, RECORDS + 1):
        key = rng.choices(type_keys, weights=type_weights)[0]
        _, _, adult_spec, (kmin, kmax) = next(t for t in TYPES if t[0] == key)
        region = rng.choices(REGIONS, weights=[region_people[r] for r in REGIONS])[0]
        adults = []
        if key == "couple_no_children" and rng.random() < ASSUMPTIONS["older_couple_share"]:
            adult_spec = [(55, 90), None]
        for spec in adult_spec:
            if spec is None:  # a partner: the other sex, about the same age
                head_age, head_sex = adults[-1]
                age = min(90, max(18, head_age + rng.randint(-4, 4)))
                adults.append((age, "female" if head_sex == "male" else "male"))
                continue
            age = draw_age(*spec)
            if key == "lone_parent" or (key == "lone_parent_grown" and not adults):
                sex = "female" if rng.random() < ASSUMPTIONS["lone_parent_female_share"] else "male"
            else:
                sex = rng.choice(["female", "male"])
            adults.append((age, sex))
        if key in EXTRA_ADULTS:
            (lo, hi), most = EXTRA_ADULTS[key]
            for _ in range(rng.randint(0, most)):
                adults.append((draw_age(lo, hi), rng.choice(["female", "male"])))
        children = []
        if kmax:
            youngest_parent = min(a for a, _ in adults[:2])
            for _ in range(rng.randint(kmin, kmax)):
                children.append(rng.randint(0, min(17, max(0, youngest_parent - 18))))
        people = []
        for age, sex in adults:
            work = employed(age)
            self_employed = work and rng.random() < ASSUMPTIONS["self_employed_share"]
            earnings = pay(sex, region, age) if work else 0.0
            if self_employed:
                earnings *= ASSUMPTIONS["self_employed_pay_factor"]
            pension = state = 0.0
            if age >= ASSUMPTIONS["state_pension_age"]:
                state = AVERAGE_STATE_PENSION * pension_spread(hid, len(people))
                pension = state
                if rng.random() < ASSUMPTIONS["private_pension_share"]:
                    pension += ASSUMPTIONS["private_pension_median"] * math.exp(rng.gauss(0.0, 0.8))
            people.append({"age": age, "sex": sex, "employee": work and not self_employed,
                           "self_employed": self_employed, "earnings": earnings, "pension": pension,
                           "state_pension": state})
        for age in children:
            people.append({"age": age, "sex": rng.choice(["female", "male"]), "employee": False,
                           "self_employed": False, "earnings": 0.0, "pension": 0.0, "state_pension": 0.0})
        records.append({"id": hid, "type": key, "region": region, "adults": len(adults),
                        "children": len(children), "people": people})
    return records


AVERAGE_STATE_PENSION = ASSUMPTIONS["state_pension_full"] * ASSUMPTIONS["state_pension_average_share"]


def pension_spread(hid: int, slot: int) -> float:
    """A pensioner's State Pension against the average, before scaling: drawn from a stream
    of its own (the record and the adult), so the other draws of the build do not move."""
    return math.exp(random.Random(f"{SEED}-pension-{hid}-{slot}").gauss(0.0, ASSUMPTIONS["state_pension_spread"]))


COUPLES = ("couple_no_children", "couple_one_or_two", "couple_three_plus", "couple_grown_children", "multi_family")


def add_pensioners_benefits(records) -> None:
    """Stage S49.9: the pensioners' benefits besides the State Pension that the poverty line counts
    (DWP's Households Below Average Income counts every benefit in income before housing costs).
    Each pensioner unit (a couple of pensioners, or one pensioner) draws from a stream of its own:
    the income-related benefits (Pension Credit, Housing Benefit, Council Tax Reduction) go to the
    poorer units, as a means test gives them; disability benefits (Attendance
    Allowance and Disability Living Allowance) to any. They are paid to the unit's first member
    and held in the pension column, beside the private pension, since the records have no other."""
    (related_share, related_median), (disability_share, disability_median) = ASSUMPTIONS["pensioners_benefits"]
    age = ASSUMPTIONS["state_pension_age"]
    everyone = []
    for r in records:
        adults = r["people"][:r["adults"]]
        old = [i for i, p in enumerate(adults) if p["age"] >= age]
        units = []
        if r["type"] in COUPLES and 0 in old and 1 in old:
            units.append((0, 1))
            old = [i for i in old if i > 1]
        units += [(i,) for i in old]
        everyone += [(r["id"], unit[0], [adults[i] for i in unit]) for unit in units]
    # The income-related benefits are means-tested on income and, for Housing Benefit, rent: they
    # go to units in the poorer three quarters by their own income (pensions and earnings, a couple's over
    # 1.5), at random among them so that the series' share of all units has them. The records
    # drawn stand for units alike before raking.
    def own(unit):
        return sum(p["pension"] + p["earnings"] for p in unit[2]) / (1.0 if len(unit[2]) == 1 else 1.5)
    poorer = {(u[0], u[1]) for u in sorted(everyone, key=own)[:len(everyone) * 3 // 4]}
    for rid, slot, unit in everyone:
        draw = random.Random(f"{SEED}-pensioners-benefits-{rid}-{slot}")
        if (rid, slot) in poorer and draw.random() < related_share * 4 / 3:
            unit[0]["pension"] += related_median * math.exp(draw.gauss(0.0, 0.6))
        if draw.random() < disability_share:
            unit[0]["pension"] += disability_median * math.exp(draw.gauss(0.0, 0.3))


def keep_state_pension_total(records, weights) -> None:
    """Scales every State Pension so that the weighted average over pensioners is the
    assumed average: the spread moves pensions between pensioners, not their total."""
    total = sum(w * p["state_pension"] for r, w in zip(records, weights) for p in r["people"])
    count = sum(w for r, w in zip(records, weights) for p in r["people"] if p["state_pension"] > 0)
    scale = AVERAGE_STATE_PENSION * count / total
    for r in records:
        for p in r["people"]:
            p["pension"] += p["state_pension"] * (scale - 1)
            p["state_pension"] *= scale


def income_deciles(records, weights) -> dict[int, int]:
    """Each household's decile (1 to 10) of equivalised gross income in the base year, by
    weight: pay and pensions over the modified OECD scale (1 for the first adult, 0.5 for
    each other adult, 0.3 for each child). Ties go by record number."""
    def equivalised(r):
        gross = sum(p["earnings"] + p["pension"] for p in r["people"])
        return gross / (1 + 0.5 * (r["adults"] - 1) + 0.3 * r["children"])

    order = sorted(zip(records, weights), key=lambda rw: (equivalised(rw[0]), rw[0]["id"]))
    total = sum(weights)
    out, below = {}, 0
    for r, w in order:
        out[r["id"]] = min(10, int(below * 10 // total) + 1)
        below += w
    return out


def calibrate(records, targets, households, start=None):
    """Exponential (raking) calibration: w = d exp(x.lambda), solved by Newton's method so that
    the weighted totals of every target column equal the target; d spreads the households
    evenly to start, or is each record's own starting weight (`start`, stage S43.1). Returns
    weights and the number of iterations."""
    n, k = len(records), len(targets)
    x = [r["x_solve"] for r in records]  # sparse: {target index: count}
    d = [households / n] * n if start is None else start
    def evaluate(lam):
        w = [di * math.exp(min(50.0, sum(lam[j] * v for j, v in xi.items()))) for di, xi in zip(d, x)]
        totals = [0.0] * k
        for wi, xi in zip(w, x):
            for j, v in xi.items():
                totals[j] += wi * v
        rel = [(t - s) / max(t, 1.0) for (t, _), s in zip(targets, totals)]
        return w, totals, sum(r * r for r in rel), max(abs(r) for r in rel)

    lam = [0.0] * k
    w, totals, size, worst = evaluate(lam)
    for iteration in range(1, 200):
        if worst < 1e-9:
            return w, iteration
        jac = [[0.0] * k for _ in range(k)]
        for wi, xi in zip(w, x):
            items = list(xi.items())
            for j, v in items:
                row = jac[j]
                for j2, v2 in items:
                    row[j2] += wi * v * v2
        gap = [t - s for (t, _), s in zip(targets, totals)]
        step = solve(jac, gap)
        # Damped: at most a factor of e per step, halved until the gap shrinks.
        biggest = max(abs(v) for v in step)
        scale = min(1.0, 1.0 / biggest) if biggest else 1.0
        while True:
            trial = [a + scale * b for a, b in zip(lam, step)]
            w2, totals2, size2, worst2 = evaluate(trial)
            if size2 < size or scale < 1e-6:
                break
            scale /= 2
        lam, w, totals, size, worst = trial, w2, totals2, size2, worst2
    order = sorted(range(k), key=lambda j: -abs(targets[j][0] - totals[j]) / max(targets[j][0], 1.0))
    for j in order[:12]:
        print(f"  {targets[j][1]}: target {targets[j][0]:,.0f}, records {totals[j]:,.0f}", file=sys.stderr)
    raise SystemExit(f"calibration did not converge (largest relative gap {worst:.2e})")


def solve(a, b):
    n = len(b)
    m = [row[:] + [bi] for row, bi in zip(a, b)]
    for c in range(n):
        p = max(range(c, n), key=lambda r: abs(m[r][c]))
        m[c], m[p] = m[p], m[c]
        if abs(m[c][c]) < 1e-300:
            raise SystemExit("calibration: a target has no records")
        for r in range(c + 1, n):
            f = m[r][c] / m[c][c]
            if f:
                for j in range(c, n + 1):
                    m[r][j] -= f * m[c][j]
    out = [0.0] * n
    for r in range(n - 1, -1, -1):
        out[r] = (m[r][n] - sum(m[r][j] * out[j] for j in range(r + 1, n))) / m[r][r]
    return out


def spread_existing(path: Path) -> int:
    """Stage S14.5 on records built before it: each pensioner held the average State Pension
    plus any private pension; the average is replaced by the spread one, as build() draws it,
    the total kept, and the deciles, which count pensions, worked out again."""
    rows = list(csv.DictReader(path.read_text(encoding="utf-8").splitlines()))
    if "state_pension1" in rows[0]:
        raise SystemExit(f"{path}: the State Pensions are already spread")
    records, weights = [], []
    for row in rows:
        people = []
        for i in range(int(row["adults"])):
            pension = float(row[f"pension{i + 1}"])
            state = AVERAGE_STATE_PENSION * pension_spread(int(row["id"]), i) if int(row[f"age{i + 1}"]) >= ASSUMPTIONS["state_pension_age"] else 0.0
            private = pension - AVERAGE_STATE_PENSION if state else pension
            people.append({"earnings": float(row[f"earnings{i + 1}"]), "pension": private + state, "state_pension": state})
        records.append({"id": int(row["id"]), "adults": int(row["adults"]), "children": int(row["children"]), "people": people})
        weights.append(int(row["weight"]))
    keep_state_pension_total(records, weights)
    deciles = income_deciles(records, weights)
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, list(rows[0]) + [f"state_pension{i}" for i in range(1, 5)], lineterminator="\n")
    writer.writeheader()
    for row, r in zip(rows, records):
        for i in range(4):
            p = r["people"][i] if i < len(r["people"]) else None
            row[f"pension{i + 1}"] = "{:.2f}".format(p["pension"]) if p else "0.00"
            row[f"state_pension{i + 1}"] = "{:.2f}".format(p["state_pension"]) if p else "0.00"
        row["income_decile"] = deciles[r["id"]]
        writer.writerow(row)
    path.write_text(buffer.getvalue(), encoding="utf-8", newline="\n")
    report = path.parent / "HOUSEHOLDS.md"
    text = report.read_text(encoding="utf-8")
    head, rest = text.split("## Assumptions", 1)
    tail = rest[rest.index("## Targets"):]
    report.write_text(head + "## Assumptions\n\n" + "\n".join(f"- `{k}`: {v}" for k, v in ASSUMPTIONS.items())
                      + "\n\n" + tail, encoding="utf-8", newline="\n")
    print(f"{path}: State Pensions spread for {sum(1 for r in records for p in r['people'] if p['state_pension'])} pensioners")
    return 0


# Stage S43.7: what differs when a year's records are built from its own tables.
YEAR_ASSUMPTIONS = {
    2017: {
        # State Pension age: 65 for men in 2017, women's rising to it (as the 2017 rules hold it).
        "state_pension_age": 65,
        # The full new State Pension, 2017-18: £159.55 a week (GOV.UK, benefit and pension rates).
        "state_pension_full": 159.55 * 52,
        # Private pensions: 2024's median moved back by average weekly earnings (£505 in 2017,
        # £694 in 2024; ONS KAB9), about £4,400 a year.
        "private_pension_median": 4_400,
        # Stage S49.9: the records left 26% of pensioners below the poverty line before housing
        # costs, against 17% in 2016/17 (DWP, Households Below Average Income 1994/95 to 2016/17,
        # pensioners' table 6.1tr; read). Two things were missing.
        # First, the pensioners' benefits besides the State Pension (add_pensioners_benefits).
        # DWP's Pensioners' Incomes Series 2016/17 (read): 24% of pensioner units had
        # income-related benefits, £77 a week on average among them, and 21% had disability
        # benefits, £81 a week. Which units get them (the poorer three quarters) and the spread
        # of the amounts are judgements.
        # Second, the poverty line itself sat too high, since too few earners had the lower pay
        # of self-employment. Self-employed people were 15.8% of people in work in 2017 (27,065
        # thousand employees of 32,128 thousand in work; ONS, the series in annual.csv), and their
        # median income was 54% of employees' (£10,800 against £20,000 in 2013/14; BEIS, "The
        # income of the self-employed", 2016, from the Family Resources Survey; read).
        # Drawing the private pensions again from the Pensioners' Incomes Series (71% of units,
        # median £158 a week) was tried and dropped: with the benefits it took pensioner poverty
        # to 12% and child poverty to 26%.
        "self_employed_share": 0.158,
        "self_employed_pay_factor": 0.54,
        "pensioners_benefits": ((0.24, 77 * 52), (0.21, 81 * 52)),
    },
}


# Stage S43.1: another year's households, carried back from the 2024 records. The records keep
# their people, ages, jobs and household types; money is moved to the year's level and the
# weights are raked from the 2024 weights to the year's published totals, as build() rakes
# them for 2024. A stand-in until the year's own tables rebuild them (S43.7).
CARRY_BACK = {
    2017: {
        # Average weekly earnings, whole economy (ONS KAB9, models/uk/data/annual.csv): £505 in
        # 2017, £694 in 2024.
        "earnings_ratio": (505, 694),
        # The full new State Pension: £159.55 a week in 2017-18, £221.20 in 2024-25 (GOV.UK,
        # benefit and pension rates). Private pensions move with it too.
        "pension_ratio": (159.55, 221.20),
    },
}


def write_targets(year: int, cache: Path, out: Path) -> None:
    """Households by type and people in households for a year, from the families and households
    tables (tables 7 and 8), into that year's model data: the carry-back's targets."""
    _, counts, people = load_targets(year, cache)
    lines = ["target,value"] + [f"{key},{counts[key]!r}" for key, *_ in TYPES] + [f"people_in_households,{people!r}"]
    out.mkdir(parents=True, exist_ok=True)
    (out / "household_targets.csv").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {out / 'household_targets.csv'}: {sum(counts.values()):,.0f} households in {year}")


def carry_back(year: int, source: Path, data: Path, out: Path) -> int:
    """Writes out/households.csv and HOUSEHOLDS.md for `year` from the 2024 records in `source`
    and the year's targets in `data` (population.csv, household_targets.csv, labour_regions.csv)."""
    ratios = CARRY_BACK[year]
    pay = ratios["earnings_ratio"][0] / ratios["earnings_ratio"][1]
    pension = ratios["pension_ratio"][0] / ratios["pension_ratio"][1]
    rows = list(csv.DictReader(source.read_text(encoding="utf-8").splitlines()))
    columns = list(rows[0])
    pop = {(r["region"], r["sex"], int(r["age"])): int(r["people"])
           for r in csv.DictReader((data / "population.csv").read_text(encoding="utf-8").splitlines())}
    published = {r["target"]: float(r["value"])
                 for r in csv.DictReader((data / "household_targets.csv").read_text(encoding="utf-8").splitlines())}
    counts = {key: published[key] for key, *_ in TYPES}
    targets, index = [], {}
    for key, *_ in TYPES:
        index[("type", key)] = len(targets)
        targets.append((counts[key], f"households: {key}"))
    for region in REGIONS:
        for sex in ("female", "male"):
            for lo, hi in AGE_BANDS:
                index[("people", region, sex, lo)] = len(targets)
                total = sum(pop[(region, sex, a)] for a in range(lo, hi + 1))
                if lo >= 75:
                    total *= 1 - ASSUMPTIONS["communal_share_75_plus"]
                if lo == 16:
                    total *= 1 - ASSUMPTIONS["communal_share_16_24"]
                targets.append((float(total), f"people in households: {region} {sex} {lo}-{hi}"))
    people_rows = [j for j, (_, label) in enumerate(targets) if label.startswith("people in households")]
    scale = published["people_in_households"] / sum(targets[j][0] for j in people_rows)
    for j in people_rows:
        targets[j] = (targets[j][0] * scale, targets[j][1])
    employment = float(next(r for r in csv.DictReader((DATA / "annual.csv").read_text(encoding="utf-8").splitlines())
                            if r["period"] == str(year))["employment"]) * 1000
    regional = {r["region"]: int(r["employed"])
                for r in csv.DictReader((data / "labour_regions.csv").read_text(encoding="utf-8").splitlines())}
    for region in REGIONS:
        index[("work", region)] = len(targets)
        targets.append((employment * regional[region] / sum(regional.values()), f"people in work: {region}"))
    types = [t[0] for t in TYPES]
    records = []
    for row in rows:
        x = {index[("type", types[int(row["type"])])]: 1.0}
        region = REGIONS[int(row["region_code"])]
        people = []
        for i in range(1, int(row["adults"]) + 1):
            age, sex = int(row[f"age{i}"]), "male" if row[f"sex{i}"] == "1" else "female"
            people.append((age, sex, float(row[f"earnings{i}"]) > 0))
        for column, sex, age in (("girls", "female", 0), ("boys", "male", 0), ("older_girls", "female", 16),
                                 ("older_boys", "male", 16)):
            people += [(age, sex, False)] * int(row[column])
        for age, sex, works in people:
            band = next(lo for lo, hi in AGE_BANDS if lo <= age <= hi)
            j = index[("people", region, sex, band)]
            x[j] = x.get(j, 0.0) + 1.0
            if works:
                j = index[("work", region)]
                x[j] = x.get(j, 0.0) + 1.0
        records.append({"x": x, "x_solve": x})
    start = [float(r["weight"]) * sum(counts.values()) / sum(int(r["weight"]) for r in rows) for r in rows]
    weights, iterations = calibrate(records, targets, sum(counts.values()), start)
    whole = [max(1, round(w)) for w in weights]
    # Money at the year's level; the deciles worked out again from it and the new weights.
    money = []
    for row, w in zip(rows, whole):
        row["weight"] = str(w)
        for i in range(1, 5):
            row[f"earnings{i}"] = "{:.2f}".format(float(row[f"earnings{i}"]) * pay)
            row[f"pension{i}"] = "{:.2f}".format(float(row[f"pension{i}"]) * pension)
            row[f"state_pension{i}"] = "{:.2f}".format(float(row[f"state_pension{i}"]) * pension)
        money.append({"id": int(row["id"]), "adults": int(row["adults"]), "children": int(row["children"]),
                      "people": [{"earnings": float(row[f"earnings{i}"]), "pension": float(row[f"pension{i}"])}
                                 for i in range(1, int(row["adults"]) + 1)]})
    deciles = income_deciles(money, whole)
    for row in rows:
        row["income_decile"] = str(deciles[int(row["id"])])
    out.mkdir(parents=True, exist_ok=True)
    buffer = io.StringIO()
    writer = csv.DictWriter(buffer, columns, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    (out / "households.csv").write_text(buffer.getvalue(), encoding="utf-8", newline="\n")
    achieved = [0.0] * len(targets)
    for r, w in zip(records, whole):
        for j, v in r["x"].items():
            achieved[j] += w * v
    lines = [f"# Synthetic UK households, {year} (carried back from 2024)", "",
             f"Generated by `python tools/uk/households.py --carry-back {year}`; do not edit. The 2024 records",
             "(models/uk/households/households.csv, built from ONS tables) with their pay moved by average weekly",
             f"earnings ({ratios['earnings_ratio'][0]} against {ratios['earnings_ratio'][1]}, a factor of {pay:.4f}) and their pensions by the full",
             f"new State Pension ({ratios['pension_ratio'][0]} against {ratios['pension_ratio'][1]}, a factor of {pension:.4f}), and their",
             f"weights raked from 2024's to {year}'s households by type, people in households by region, sex and age",
             f"band, and people in work by region (ONS: families and households, mid-{year} population estimates,",
             f"Annual Population Survey {year}). Open Government Licence v3.0. Raking converged in {iterations} Newton",
             "steps; weights rounded to whole households, which is the only source of the errors below.", "",
             "## Targets", "", "| Target | Published | Records | Error % |", "|---|---:|---:|---:|"]
    worst = 0.0
    for (t, label), a in zip(targets, achieved):
        err = (a / t - 1) * 100 if t else 0.0
        worst = max(worst, abs(err))
        lines.append(f"| {label} | {t:,.0f} | {a:,.0f} | {err:+.3f} |")
    lines.insert(lines.index("## Targets"), f"Largest error: {worst:.3f}%.\n")
    (out / "HOUSEHOLDS.md").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"{out / 'households.csv'}: {len(rows):,} records, {sum(whole):,} households; raking {iterations} steps; "
          f"largest target error {worst:.3f}%")
    return 0 if worst < 1.0 else 1


def main(argv: list[str] | None = None) -> int:
    import argparse
    global RECORDS, OUT
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--records", type=int, default=RECORDS)
    parser.add_argument("--out", type=Path, default=OUT)
    parser.add_argument("--pensions-only", action="store_true",
                        help="spread the State Pensions of the existing households.csv (built before stage S14.5, "
                             "every pensioner on the average) without the ONS tables; the same result as a full build")
    parser.add_argument("--targets", type=int, metavar="YEAR",
                        help="stage S43.1: write a year's households by type into models/uk<YEAR>/data from the cached tables")
    parser.add_argument("--carry-back", type=int, metavar="YEAR",
                        help="stage S43.1: carry the 2024 records back to a year, into models/uk<YEAR>/households (offline)")
    parser.add_argument("--build", type=int, metavar="YEAR", default=2024,
                        help="stage S43.7: build a year's records from its own tables (2017: ASHE 2017, its households "
                             "by type and population), into models/uk<YEAR>/households")
    parser.add_argument("--cache", type=Path, default=CACHE, help="folder of the downloads (default .cache/uk)")
    args = parser.parse_args(argv)
    if args.targets:
        write_targets(args.targets, args.cache, ROOT / "models" / f"uk{args.targets}" / "data")
        return 0
    if args.carry_back:
        year_dir = ROOT / "models" / f"uk{args.carry_back}"
        out = args.out if args.out != OUT else year_dir / "households"
        return carry_back(args.carry_back, OUT / "households.csv", year_dir / "data", out)
    year = args.build
    data = DATA if year == 2024 else ROOT / "models" / f"uk{year}" / "data"
    RECORDS, OUT = args.records, (args.out if year == 2024 or args.out != OUT else ROOT / "models" / f"uk{year}" / "households")
    if args.pensions_only:
        return spread_existing(OUT / "households.csv")
    if year == 2024:
        pop, counts, people_in_households = load_targets(cache=args.cache)
    else:
        # Stage S43.7: the year's own figures, as the carry-back reads them, and its assumptions.
        global AVERAGE_STATE_PENSION
        ASSUMPTIONS.update(YEAR_ASSUMPTIONS[year])
        AVERAGE_STATE_PENSION = ASSUMPTIONS["state_pension_full"] * ASSUMPTIONS["state_pension_average_share"]
        pop = {(r["region"], r["sex"], int(r["age"])): int(r["people"])
               for r in csv.DictReader((data / "population.csv").read_text(encoding="utf-8").splitlines())}
        published = {r["target"]: float(r["value"])
                     for r in csv.DictReader((data / "household_targets.csv").read_text(encoding="utf-8").splitlines())}
        counts = {key: published[key] for key, *_ in TYPES}
        people_in_households = published["people_in_households"]
    pay_region, pay_age = load_pay(year, args.cache)
    rng = random.Random(SEED)
    records = build(rng, pop, counts, pay_region, pay_age)
    if "pensioners_benefits" in ASSUMPTIONS:
        add_pensioners_benefits(records)

    # Targets: all households; households by type; people by region, sex and age band;
    # people in work.
    targets = [(sum(counts.values()), "households, all")]
    index = {}
    for key, *_ in TYPES:
        index[("type", key)] = len(targets)
        targets.append((counts[key], f"households: {key}"))
    for region in REGIONS:
        for sex in ("female", "male"):
            for lo, hi in AGE_BANDS:
                index[("people", region, sex, lo)] = len(targets)
                total = sum(pop[(region, sex, a)] for a in range(lo, hi + 1))
                if lo >= 75:
                    total *= 1 - ASSUMPTIONS["communal_share_75_plus"]
                if lo == 16:
                    total *= 1 - ASSUMPTIONS["communal_share_16_24"]
                targets.append((float(total), f"people in households: {region} {sex} {lo}-{hi}"))
    people_rows = [j for j, (_, label) in enumerate(targets) if label.startswith("people in households")]
    scale = people_in_households / sum(targets[j][0] for j in people_rows)
    for j in people_rows:
        targets[j] = (targets[j][0] * scale, targets[j][1])
    employment = float(next(r for r in csv.DictReader((DATA / "annual.csv").read_text(encoding="utf-8").splitlines())
                            if r["period"] == str(year))["employment"]) * 1000
    # Stage S6.2: people in work by region, the Annual Population Survey's shares of the
    # national total (models/uk/data/labour_regions.csv, from tools/uk/regions.py).
    regional = {r["region"]: int(r["employed"])
                for r in csv.DictReader((data / "labour_regions.csv").read_text(encoding="utf-8").splitlines())}
    for region in REGIONS:
        index[("work", region)] = len(targets)
        targets.append((employment * regional[region] / sum(regional.values()), f"people in work: {region}"))
    for r in records:
        x = {0: 1.0, index[("type", r["type"])]: 1.0}
        for p in r["people"]:
            band = next(lo for lo, hi in AGE_BANDS if lo <= p["age"] <= hi)
            j = index[("people", r["region"], p["sex"], band)]
            x[j] = x.get(j, 0.0) + 1.0
            if p["employee"] or p["self_employed"]:
                j = index[("work", r["region"])]
                x[j] = x.get(j, 0.0) + 1.0
        # Overlapping targets (all households = the sum of the types) make the system
        # singular; drop the redundant all-households column from the records.
        x.pop(0)
        r["x"] = x
    # Solve without the all-households target (it is the sum of the types): shift indices.
    for r in records:
        r["x_solve"] = {j - 1: v for j, v in r["x"].items()}
    weights, iterations = calibrate(records, targets[1:], targets[0][0])
    whole = [max(1, round(w)) for w in weights]
    keep_state_pension_total(records, whole)

    # ---- write
    OUT.mkdir(parents=True, exist_ok=True)
    buffer = io.StringIO()
    writer = csv.writer(buffer, lineterminator="\n")
    columns = ["id", "weight", "region_code", "type", "adults", "children", "youngest_child"]
    columns += [f"{f}{i}" for i in range(1, 5) for f in ("age", "sex")]
    columns += [f"{f}{i}" for f in ("earnings", "self_employed", "pension") for i in range(1, 5)]
    columns += ["income_decile", "girls", "boys", "older_girls", "older_boys"]
    columns += [f"state_pension{i}" for i in range(1, 5)]
    deciles = income_deciles(records, whole)
    writer.writerow(columns)
    for r, w in zip(records, whole):
        adults = [p for p in r["people"]][: r["adults"]]
        kids = [p["age"] for p in r["people"][r["adults"]:]]
        cells = [r["id"], w, REGIONS.index(r["region"]), [t[0] for t in TYPES].index(r["type"]), r["adults"],
                 r["children"], min(kids) if kids else -1]
        if len(adults) > 4:
            raise SystemExit(f"household {r['id']} has more than four adults")
        for i in range(4):
            p = adults[i] if i < len(adults) else None
            cells += [p["age"] if p else -1, (1 if p["sex"] == "male" else 0) if p else -1]
        for field, fmt in (("earnings", "{:.2f}"), ("self_employed", "{}"), ("pension", "{:.2f}")):
            for i in range(4):
                p = adults[i] if i < len(adults) else None
                if field == "self_employed":
                    cells.append(1 if p and p["self_employed"] else 0)
                else:
                    cells.append(fmt.format(p[field]) if p else "0.00")
        cells.append(deciles[r["id"]])
        # Children by sex, under 16 and 16 or 17 (the age bands of the targets above), so
        # that the national model can keep the weights in line with the population.
        children = r["people"][r["adults"]:]
        for lo, hi, sex in ((0, 15, "female"), (0, 15, "male"), (16, 17, "female"), (16, 17, "male")):
            cells.append(sum(1 for p in children if lo <= p["age"] <= hi and p["sex"] == sex))
        cells += ["{:.2f}".format(adults[i]["state_pension"]) if i < len(adults) else "0.00" for i in range(4)]
        writer.writerow(cells)
    (OUT / "households.csv").write_text(buffer.getvalue(), encoding="utf-8", newline="\n")

    # ---- report: every target against the whole-number weights
    achieved = [0.0] * len(targets)
    for r, w in zip(records, whole):
        achieved[0] += w
        for j, v in r["x"].items():
            achieved[j] += w * v
    command = "python tools/uk/households.py" + (f" --build {year}" if year != 2024 else "")
    lines = ["# Synthetic UK households" + (f", {year}" if year != 2024 else ""), "",
             f"Generated by `{command}`; do not edit. Built from ONS tables (Families and",
             f"households {year}, ASHE {year} tables 3.7a and 6.7a, mid-{year} population estimates), licensed under the",
             "Open Government Licence v3.0. No survey microdata are used.", "",
             f"{RECORDS:,} records; seed {SEED}; calibration converged in {iterations} Newton steps; weights rounded",
             "to whole households, which is the only source of the errors below.", "",
             "## Assumptions", "", *[f"- `{k}`: {v}" for k, v in ASSUMPTIONS.items()], "",
             "## Targets", "", "| Target | Published | Records | Error % |", "|---|---:|---:|---:|"]
    worst = 0.0
    for (t, label), a in zip(targets, achieved):
        err = (a / t - 1) * 100 if t else 0.0
        worst = max(worst, abs(err))
        lines.append(f"| {label} | {t:,.0f} | {a:,.0f} | {err:+.3f} |")
    lines.insert(lines.index("## Assumptions"), f"Largest error: {worst:.3f}%.\n")
    (OUT / "HOUSEHOLDS.md").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"households.csv: {RECORDS:,} records, {sum(whole):,} households; calibration {iterations} steps; "
          f"largest target error {worst:.3f}%")
    return 0 if worst < 1.0 else 1


if __name__ == "__main__":
    sys.exit(main())
