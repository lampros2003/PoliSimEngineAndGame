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
    # Stage S49.10: a year may narrow the spread above the median (ASSUMPTIONS["upper_pay_power"]).
    power = ASSUMPTIONS.get("upper_pay_power", 1.0)
    if power != 1.0:
        median = dict(known)[0.5]
        known = [(p, median * (v / median) ** power if p > 0.5 else v) for p, v in known]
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

    def employed(age, lone_parent=False):
        for lo, hi, rate in ASSUMPTIONS["employment_rate"]:
            if lo <= age <= hi:
                # Stage S49.10: a lone parent's chance, where the year sets one (one draw either way).
                if lone_parent and "lone_parent_employment" in ASSUMPTIONS and age < 65:
                    rate = ASSUMPTIONS["lone_parent_employment"]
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
        for slot, (age, sex) in enumerate(adults):
            work = employed(age, key == "lone_parent" and slot == 0)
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


def add_top_self_employment(records) -> None:
    """Stage S49.10: the self-employed with large profits. Drawn as employees' pay, every
    self-employed person sat below about £100,000. HMRC's Survey of Personal Incomes 2017-18
    (table 3.6; read) has 104,000 taxpayers with total incomes of £150,000 or more holding £31bn
    of self-employment income. A share of the self-employed (the first figure) takes a profit
    from a Pareto tail above the second, with the third as its index, in place of the drawn one.
    Each draw is from a stream of its own (the record and the adult)."""
    share, floor, index = ASSUMPTIONS["self_employed_top"]
    for r in records:
        for slot, p in enumerate(r["people"][:r["adults"]]):
            if not p["self_employed"]:
                continue
            draw = random.Random(f"{SEED}-top-profit-{r['id']}-{slot}")
            if draw.random() < share:
                p["earnings"] = max(p["earnings"], floor * max(1.0 - draw.random(), 1e-4) ** (-1.0 / index))


def add_investment_income(records) -> None:
    """Stage S49.10: savings and dividends, which the records lacked. HMRC's Survey of Personal
    Incomes 2017-18, table 3.7 (read), gives by range of total income the taxpayers with
    property, interest and dividend income and the amounts. Each adult whose own income
    (pay and pensions) falls in a range has each kind with the range's share of taxpayers
    (against table 3.6's taxpayers with earned income in that range), at the range's mean
    amount with a spread (log-normal, mean one; judgement). Property and interest income are
    held as savings, taxed at the main rates; dividends at the dividend rates. Each adult draws
    from a stream of its own. The totals are scaled to the survey's after weighting."""
    bands, taxpayers, kinds, spread = ASSUMPTIONS["investment_income"]
    for r in records:
        for slot, p in enumerate(r["people"][:r["adults"]]):
            p["savings"] = p["dividends"] = 0.0
            own = p["earnings"] + p["pension"]
            draw = random.Random(f"{SEED}-investment-{r['id']}-{slot}")
            for column, table in kinds:
                # The survey's ranges are of total income, this income included: the range is the
                # highest whose span holds own income plus the range's mean amount.
                fits = [i for i, lo in enumerate(bands) if lo <= own + table[i][1] / table[i][0] * 1000
                        < (bands[i + 1] if i + 1 < len(bands) else math.inf)]
                if not fits:
                    continue
                b = fits[-1]
                n, amount = table[b]
                if draw.random() < n / taxpayers[b]:
                    p[column] += amount / n * 1000 * math.exp(draw.gauss(0.0, spread) - spread * spread / 2)


def add_working_age_benefits(records) -> None:
    """Stage S49.10: working-age Housing Benefit and disability benefits, which the records
    lacked though the poverty line counts them (DWP, Households Below Average Income, before
    housing costs). Caseloads and amounts are DWP's benefit expenditure and caseload tables,
    outturn 2017/18 (Autumn Budget 2018; read), for Great Britain.

    Housing Benefit goes to working-age households (the first adult under State Pension age)
    among the poorer by own income (pay and pensions over the modified OECD scale), lone
    parents' apart from others', at random within that pool so that each group's caseload
    has it. Disability benefits (Personal Independence Payment and Disability Living Allowance)
    go to working-age adults by the published shares in work, in each age band and in each kind
    of family (stage S54), and more often to those in poorer homes; Carer's Allowance to another
    adult out of work in the household of one; contributory Employment and Support Allowance to
    some of those out of work; Disability Living Allowance to children (these last three are
    judgements). The totals are scaled to DWP's after weighting. Each household draws from a
    stream of its own. Each home with these benefits has a place from 0 to 1 (disability_order),
    spread evenly over the homes in order of own income, by which a rule takes in or leaves out
    some of them."""
    cfg = ASSUMPTIONS["working_age_benefits"]
    spa = ASSUMPTIONS["state_pension_age"]

    def own(r):
        gross = sum(p["earnings"] + p["pension"] for p in r["people"][:r["adults"]])
        return gross / (1 + 0.5 * (r["adults"] - 1) + 0.3 * r["children"])

    working_age = [r for r in records if r["people"][0]["age"] < spa]
    for r in records:
        r["housing_benefit"] = r["disability_benefits"] = 0.0
    for lone, (households, caseload, amount, pool) in (
            (True, cfg["housing_lone_parents"]), (False, cfg["housing_others"])):
        group = sorted((r for r in working_age if (r["type"] == "lone_parent") == lone), key=lambda r: (own(r), r["id"]))
        chance = caseload / households / pool
        for r in group[:int(len(group) * pool)]:
            draw = random.Random(f"{SEED}-housing-benefit-{r['id']}")
            if draw.random() < chance:
                r["housing_benefit"] = amount * math.exp(draw.gauss(0.0, 0.35) - 0.35 * 0.35 / 2)
    # Stage S54: each adult's chance is raked to the published margins, times a factor that falls
    # with the home's place by own income, so that those on these benefits fall across the income
    # range as DWP counts them.
    (caseload, in_work, amount), by_age, by_family, tilt, (carer, carer_amount), (esa, esa_amount), (child, child_amount) = (
        cfg["disability"], cfg["disability_ages"], cfg["disability_families"], cfg["disability_tilt"], cfg["carer"],
        cfg["esa_contributory"], cfg["children_dla"])
    order = sorted(records, key=lambda r: (own(r), r["id"]))
    place = {r["id"]: math.exp(-tilt * rank / len(order)) for rank, r in enumerate(order)}

    def groups(r, slot):
        """The published margins an adult falls in: in work or not, the age band, and the family
        (a grown child or another adult of the home is a single person without children)."""
        p = r["people"][slot]
        couple = r["type"] in COUPLES and slot < 2
        parent = r["children"] > 0 and (couple or slot == 0)
        return (("work", p["employee"] or p["self_employed"]), ("age", max(lo for lo in by_age if lo <= p["age"])),
                ("family", ("couple" if couple else "single") + (" with children" if parent else "")))

    people = caseload * len(records) / cfg["households"]  # the records drawn stand for units alike before raking
    margins = {("work", True): people * in_work, ("work", False): people * (1 - in_work)}
    margins |= {("age", lo): people * n / sum(by_age.values()) for lo, n in by_age.items()}
    margins |= {("family", kind): people * share for kind, share in by_family.items()}
    factor = dict.fromkeys(margins, 1.0)
    able = [(place[r["id"]], *groups(r, slot)) for r in records for slot, p in enumerate(r["people"][:r["adults"]]) if p["age"] < spa]
    for _ in range(50):  # raked to the margins in turn
        for k in (1, 2, 3):
            sums = dict.fromkeys(margins, 0.0)
            for row in able:
                sums[row[k]] += row[0] * factor[row[1]] * factor[row[2]] * factor[row[3]]
            for g, got in sums.items():
                if got:
                    factor[g] *= margins[g] / got
    for r in records:
        draw = random.Random(f"{SEED}-disability-{r['id']}")
        adults = r["people"][:r["adults"]]
        total = 0.0
        for slot, p in enumerate(adults):
            if p["age"] >= spa:
                continue
            working = p["employee"] or p["self_employed"]
            if draw.random() < place[r["id"]] * math.prod(factor[g] for g in groups(r, slot)):
                total += amount * math.exp(draw.gauss(0.0, 0.4) - 0.08)
                if not working and draw.random() < esa:
                    total += esa_amount
                others = [q for i, q in enumerate(adults) if i != slot and q["age"] < spa
                          and not (q["employee"] or q["self_employed"])]
                if others and draw.random() < carer:
                    total += carer_amount
        for _ in range(r["children"]):
            if draw.random() < child:
                total += child_amount
        r["disability_benefits"] = total
    # The golden ratio's multiples spread any share of the homes evenly over their order by income.
    for r in records:
        r["disability_order"] = 0.0
    for rank, r in enumerate(r for r in order if r["disability_benefits"] > 0):
        r["disability_order"] = rank * 0.6180339887498949 % 1.0


def add_council_tax(records) -> None:
    """Stage S49.10: council tax, which Households Below Average Income takes off income before
    housing costs as it takes off income tax. Without it the median sat too high. Each household
    pays the average times a factor that rises with its rank by own income from the first figure
    to the second (the band of a home goes with its owner's income, loosely; judgement), less the
    single person discount of a quarter for one adult (the law). Working-age households on
    Housing Benefit have council tax reduction of the third figure's share of it, as nearly all
    of them do (judgement). Pensioners' reduction is among their income-related benefits
    (add_pensioners_benefits). The total is scaled to the year's council tax (ONS, the model's
    annual.csv) after weighting."""
    low, high, reduction = ASSUMPTIONS["council_tax"]

    def own(r):
        gross = sum(p["earnings"] + p["pension"] + p.get("savings", 0.0) + p.get("dividends", 0.0)
                    for p in r["people"][:r["adults"]])
        return gross / (1 + 0.5 * (r["adults"] - 1) + 0.3 * r["children"])

    order = sorted(records, key=lambda r: (own(r), r["id"]))
    for rank, r in enumerate(order):
        tax = (low + (high - low) * rank / len(order)) * (0.75 if r["adults"] == 1 else 1.0)
        if r.get("housing_benefit", 0.0) > 0:
            tax *= 1.0 - reduction
        r["council_tax"] = tax


def keep_year_totals(records, weights) -> None:
    """Stage S49.10: scales each of the year's added incomes so that its weighted total is
    the published one (ASSUMPTIONS["year_totals"], £ a year): who has them stays as drawn."""
    for column, target in ASSUMPTIONS["year_totals"].items():
        if column in ("savings", "dividends"):
            items = [p for r in records for p in r["people"][:r["adults"]]]
            total = sum(w * p[column] for r, w in zip(records, weights) for p in r["people"][:r["adults"]])
        else:
            items = records
            total = sum(w * r[column] for r, w in zip(records, weights))
        scale = target / total
        for item in items:
            item[column] *= scale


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
        # Stage S49.10: 0.50, not 0.54. With the large profits drawn from a tail of their own
        # (self_employed_top below), 0.54 gave Class 4 contributions of £4.2bn against about £3.2bn
        # (HMRC receipts, self-assessed National Insurance less Class 2; read). 0.50 gives £3.8bn and
        # a point on the main rate £349m (HMRC's ready reckoner, scaled: £403m), and £104bn of
        # self-employment income against the Survey of Personal Incomes' £90bn for taxpayers, to
        # which those below the personal allowance add a little.
        # Stage S49.11: 0.445. Class 4 stood 18% above receipts at 0.50. It now gives £3.25bn against
        # £3.2bn: self-assessed National Insurance of £3,594m less Class 2, which cost about £360m to
        # abolish (HMRC, "Abolition of Class 2 National Insurance contributions", 2016; read). The
        # self-employed now hold £96bn against the survey's £90bn for taxpayers. The survey's median
        # of 54% (above) is of their whole income, not of profits.
        "self_employed_pay_factor": 0.445,
        "pensioners_benefits": ((0.24, 77 * 52), (0.21, 81 * 52)),
        # Stage S49.10: the records held £147bn of income tax against £180bn of receipts in 2017-18
        # (HMRC, tax receipts and National Insurance contributions; read), and child poverty of 23%
        # against 19% (Households Below Average Income 2016/17, before housing costs; read). Against
        # HMRC's Survey of Personal Incomes 2017-18 (tables 2.5, 3.6 and 3.7; read) the records had
        # no savings or dividends, too few people above £150,000 and private pensions of about
        # £43bn; against DWP's benefit tables they had no working-age Housing Benefit or disability
        # benefits; and their net incomes kept council tax, which the poverty line takes off.
        # Lone parents in work: 67.8% in January to March 2017 (ONS, Working and workless
        # households; read). The records had about four in five.
        "lone_parent_employment": 0.678,
        # Private pensions: 71% of pensioner units had one (DWP, Pensioners' Incomes Series 2016/17;
        # read). The survey's £97bn of pensions other than the State Pension includes those drawn
        # before State Pension age; taking a quarter of it for them (judgement) leaves about £73bn.
        # This median gives about £60bn: it is set so that pensioners in poverty come to the
        # published 17% (judgement), and a larger one takes them below 16%. Stage S54: £5,000, not
        # £5,200, for the same reason: with disability benefits placed as published the line is lower.
        "private_pension_share": 0.71,
        "private_pension_median": 5_000,
        # Pay above the median: ASHE's annual pay is of employees in the same job for over a year,
        # who earn more than others. Drawn as it is, the records had 5.9 million people paying the
        # higher or additional rate against the survey's 4.6 million. Pay above each median is
        # narrowed (its ratio to the median raised to this power) so that the count comes to about
        # 5.3 million, with the rest of the gap in pensions and dividends; the 99th percentile is
        # then this multiple of the 90th, and beyond it the Pareto index is this. Fitted to the
        # survey's taxpayers and income in each range from £50,000 up (judgement in form).
        "upper_pay_power": 0.9,
        "pay_tails": (0.4, 1.75),
        "pareto_index": 1.35,
        # Self-employment above £150,000: the survey's 104,000 such taxpayers held £31bn of it. This
        # share of the self-employed (about 100,000 people) draws from a Pareto tail above £150,000
        # with index 2, whose mean of £300,000 is the survey's £31bn over 104,000.
        "self_employed_top": (0.02, 150_000, 2.0),
        # The survey's table 3.7 by range of total income (lower bound, £): taxpayers with earned
        # income in each range (table 3.6, thousands), then for property, interest and dividend
        # income the taxpayers who had it (thousands) and the amount (£m). The spread is a judgement.
        "investment_income": (
            [11_500, 13_000, 15_000, 20_000, 30_000, 50_000, 70_000, 100_000, 150_000, 200_000, 300_000,
             500_000, 1_000_000],
            [1850, 2700, 6450, 8660, 7510, 1970, 975, 478, 170, 120, 69, 37, 18],
            [("savings", [(84, 455), (107, 633), (273, 1730), (457, 3510), (641, 5680), (240, 2810), (153, 2160),
                          (93, 1510), (36, 683), (27, 666), (16, 477), (9, 396), (5, 517)]),
             ("savings", [(1260, 158), (1970, 348), (4550, 940), (6550, 1550), (6190, 1640), (1480, 509), (691, 346),
                          (233, 240), (87, 118), (65, 122), (42, 110), (24, 94), (13, 197)]),
             ("dividends", [(52, 27), (157, 123), (570, 1410), (1100, 5350), (1560, 18700), (456, 8140), (287, 8250),
                            (186, 5600), (72, 2650), (56, 2730), (38, 2890), (23, 2590), (13, 7020)])],
            1.0),
        # Working-age benefits, DWP's outturn for 2017/18 in Great Britain (benefit expenditure and
        # caseload tables, Autumn Budget 2018; read), with Northern Ireland's added at Great
        # Britain's rate (3% more; judgement). Housing Benefit: lone parents 879,000 claims and
        # £4.72bn, other working-age households 2,184,000 and £11.50bn; as (households in the group,
        # claims, mean amount a year, the poorer share of the group among whom the claims fall;
        # that last a judgement). Disability: Personal Independence Payment and Disability Living
        # Allowance, 2,228,000 working-age people, £10.80bn (people, the share of them in work, the
        # mean a year); Carer's
        # Allowance, 884,000 of working age, £2.01bn; contributory Employment and Support
        # Allowance, £4.71bn; Disability Living Allowance for 451,000 children, £1.97bn.
        # Stage S54: who has them. The records gave a third of them to people in work, half to homes
        # with children, with 48% of the adults in the top two fifths of incomes, so a cut left most of those hit well
        # above the poverty line and lowered the line itself. Now from published shares:
        # - 15% are in work, 10% full time and 5% part time; 52% are single without children, 6% single
        #   parents, 29% couples without children and 13% couples with them (IFS, "Living standards of
        #   working-age disability benefits recipients in the UK", WP22/24, 2022, table 1: 2012-13 and
        #   2019-20 averaged; read);
        # - by age, people on Disability Living Allowance in February 2015 and on Personal Independence
        #   Payment in July 2015 (DWP, "Disability Living Allowance: claimants in hospital", 2015,
        #   table 1; read);
        # - by income: of working-age adults in families with these benefits, 20%, 32%, 27%, 14% and 7%
        #   are in each fifth of incomes before housing costs, and 16% are in poverty (DWP, Households
        #   Below Average Income 2016/17, tables 5.3db and 5.9db; read). The tilt towards poorer homes is
        #   set by it: the records have 17%, 31%, 29%, 15% and 8%, and 13% in poverty.
        "working_age_benefits": {
            "housing_lone_parents": (1_679_000, 879_000 * 1.03, 5_370, 0.95),
            "housing_others": (17_707_000, 2_184_000 * 1.03, 5_266, 0.22),
            "households": 27_226_000,
            "disability": (2_228_000 * 1.03, 0.15, 4_850),
            "disability_ages": {16: 267_650, 25: 132_670, 30: 140_390, 35: 154_490, 40: 220_660, 45: 292_790,
                                50: 345_540, 55: 365_530, 60: 394_380},
            "disability_families": {"single": 0.52, "single with children": 0.06, "couple": 0.29,
                                    "couple with children": 0.13},
            "disability_tilt": 4.0,
            "carer": (0.9, 62.70 * 52),
            "esa_contributory": (0.5, 5_500),
            "children_dla": (0.031, 4_370),
        },
        # Council tax: rising with income from 0.7 to 1.3 of the average, four fifths of it
        # reduced for those on Housing Benefit (add_council_tax).
        "council_tax": (0.7, 1.3, 0.8),
        # The totals the added incomes are scaled to after weighting, £ a year: the survey's
        # property and interest income (£21.2bn and £6.37bn) and dividends (£65.5bn); DWP's
        # working-age Housing Benefit (£16.2bn) and disability benefits as above (£19.49bn), each
        # with Northern Ireland's; council tax, £31.7bn in 2017 (ONS, models/uk/data/annual.csv).
        "year_totals": {"savings": 27.57e9, "dividends": 65.5e9, "housing_benefit": 16.2e9 * 1.03,
                        "disability_benefits": 19.49e9 * 1.03, "council_tax": 31.694e9},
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
    # Stage S49.10: the year's further incomes, where its assumptions hold them.
    if "self_employed_top" in ASSUMPTIONS:
        add_top_self_employment(records)
    if "investment_income" in ASSUMPTIONS:
        add_investment_income(records)
    if "working_age_benefits" in ASSUMPTIONS:
        add_working_age_benefits(records)
    if "council_tax" in ASSUMPTIONS:
        add_council_tax(records)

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
    if "year_totals" in ASSUMPTIONS:
        keep_year_totals(records, whole)

    # ---- write
    OUT.mkdir(parents=True, exist_ok=True)
    buffer = io.StringIO()
    writer = csv.writer(buffer, lineterminator="\n")
    columns = ["id", "weight", "region_code", "type", "adults", "children", "youngest_child"]
    columns += [f"{f}{i}" for i in range(1, 5) for f in ("age", "sex")]
    columns += [f"{f}{i}" for f in ("earnings", "self_employed", "pension") for i in range(1, 5)]
    columns += ["income_decile", "girls", "boys", "older_girls", "older_boys"]
    columns += [f"state_pension{i}" for i in range(1, 5)]
    # Stage S49.10: the year's further incomes, where it has them.
    extra = "investment_income" in ASSUMPTIONS
    if extra:
        columns += [f"{f}{i}" for f in ("savings", "dividends") for i in range(1, 5)]
        columns += ["housing_benefit", "disability_benefits", "council_tax_net", "disability_order"]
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
        if extra:
            cells += ["{:.2f}".format(adults[i][f]) if i < len(adults) else "0.00" for f in ("savings", "dividends")
                      for i in range(4)]
            cells += ["{:.2f}".format(r[f]) for f in ("housing_benefit", "disability_benefits", "council_tax")]
            cells.append("{:.4f}".format(r["disability_order"]))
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
