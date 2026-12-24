"""The issues the 2017 game's voters weigh, by the state of the country
(docs/S49-DESIGN.md, part 5; docs/S49-PLAN.md, "S49.3 to S49.5, as built").

Read by tools/uk/voters.py for the 2017 model only (models/uk2017); the 2025 model keeps its
four issues as they were. Each issue is one statistic the model already has. A voter weighs it
by how far it has moved since the last election, and a little by where it stands against the
start, in units of a change voters see as large (its span). How much each kind of voter weighs
it is the issue's share of mentions in Ipsos's Issues Index for 2017, scaled to the fitted
effect of unemployment, times the kind of voter's own concern against the average (its tilt).

Jobs (each region's unemployment), prices (inflation) and the public finances (borrowing) stay
the terms they were: unemployment's effect is fitted to past elections and is the anchor here.

Sources (opened and read in stage S49.3, unless said otherwise):
- Ipsos MORI, "Issues Index: 2017 in review" (January 2018; the slides, 11,890 adults): the
  shares below; Scotland, Wales, London, Northern and Southern England; Conservative, Labour
  and non-voters.
- Ipsos MORI, "Issues Index: 2015 aggregate" (11,777 adults): the shares by age band and by
  social grade (no such table was found for 2017).
- Ipsos MORI, "Brexit and NHS remain the key issues, but the emphasis varies by EU Referendum
  vote" (November 2017, 999 adults): immigration 40% of Leave voters, 10% of Remain voters.
- King's Fund and Nuffield Trust, "Public satisfaction with the NHS and social care in 2019"
  (April 2020; British Social Attitudes, 3,224 people): satisfaction with the NHS by year, and why.
- IFS, "UK health spending" (Stoye and Zaranko, report R165, 2019): real growth by government.
- Shelter's blog on Ipsos MORI's index, September 2013 (a search result; the page was not
  opened): housing 23% among private renters against 14% of all.
"""

from __future__ import annotations

# The share of mentions in 2017 (Ipsos, 2017 in review) of each issue's heading, in points.
# Unemployment 12% is the anchor (JOBS_SHARE). Pollution and the environment: 8% in Britain, as
# the London and Southern England slides show beside their own 12%.
JOBS_SHARE = 12.0
# A change in unemployment voters see as large: 2 points (a judgement, docs/S49-DESIGN.md).
JOBS_SPAN = 0.02
# The share of the anchor the issues take. One fitted number sets the scale and
# Ipsos the ratios (the design); at the full anchor a term's issues moved the vote by more than
# any other cause together, and careful terms won every time. A judgement, measured in
# docs/S49-PLAN.md.
ANCHOR_SHARE = 0.5

# key, label, the statistic as a dimensionless measure (1 near the start), the base (param name,
# type, unit, value, doc) or None, direction (+1 more is better, -1 less is better), span (a
# relative change voters see as large; judgements), the 2017 share, the board's statistic.
ISSUES = [
    ("nhs", "NHS", "max(0.0, waiting_list / issue_base_waiting_list - nhs_money_felt * (health_spending_ratio - 1.0))",
     ("issue_base_waiting_list", "int", "person", 3973736,
      "The NHS waiting list in May 2017, the base of its issue: about 4.0 million (NHS England, referral to treatment)"),
     # Voters judge the NHS by the list and by the money (NHS_MONEY_FELT). A large change is 7 points of
     # satisfaction, the rise of 2019 that the survey's authors call significant. From 2010 to 2019 the list
     # grew 72% and satisfaction fell from 70% to 60%: 7 points for about 50%. From 2011 to 2018 it grew 67%
     # and satisfaction fell from 58% to 53%: 7 points for about 90%. A line through the ten years has 58%.
     -1, 0.6, 48.0, "waiting_list"),
    ("schools", "Schools", "school_attainment / issue_base_school_attainment",
     ("issue_base_school_attainment", "real", "1", 0.426,
      "The school attainment measure in May 2017, the base of its issue"),
     1, 0.05, 21.0, "school_attainment"),
    ("crime", "Crime", "crime_incidents / issue_base_crime_incidents",
     ("issue_base_crime_incidents", "real", "incident/year", 11030000.0,
      "Crime in the year to March 2017, the base of its issue: 11.0 million incidents (ONS, Crime Survey for England and Wales)"),
     -1, 0.10, 12.0, "crime_incidents"),
    ("immigration", "Immigration", "net_migration_annual / issue_base_net_migration",
     ("issue_base_net_migration", "real", "person/year", 202444.0,
      "Net migration a year in mid-2017, the base of its issue: about 204,000 (ONS, mid-year population estimates)"),
     -1, 0.50, 26.0, "net_migration_annual"),
    ("housing", "Housing", "real_rents", None, -1, 0.10, 17.0, "real_rents"),
    ("poverty", "Poverty", "poverty_felt / issue_base_poverty_rate",
     ("issue_base_poverty_rate", "real", "1", 0.16557281856489148,  # The records as rebuilt
      "The share of people in poverty in May 2017, the base of its issue"),
     -1, 0.10, 15.0, "poverty_rate"),
    ("environment", "Emissions", "emissions / net_zero_path", None, -1, 0.10, 8.0, "emissions"),
    # The National Taboos' issues that were not among the seven (tools/uk/taboo.py).
    # Each is the lightest figure the model has or can add cheaply. Shares and spans: see taboo.py.
    ("pensions", "Pensions", "pensioner_poverty_felt / issue_base_pensioner_poverty",
     ("issue_base_pensioner_poverty", "real", "1", 0.1638667696603726,  # The records as rebuilt
      "The share of pensioners in poverty in May 2017, the base of its issue: 17% before housing costs (DWP, Households Below Average Income 2016/17)"),
     -1, 0.10, 4.0, "pensioner_poverty_rate"),
    ("care", "Care", "care_per_older_person", None, 1, 0.10, 10.0, "care_per_older_person"),
    ("fuel", "Fuel duty", "fuel_duty / issue_base_fuel_duty",
     ("issue_base_fuel_duty", "real", "GBP/litre", 57.95,
      "The main rate of fuel duty in May 2017, the base of its issue: 57.95p a litre, frozen since March 2011 (OBR, fuel duties)"),
     -1, 0.05, 2.0, "fuel_duty"),
    ("green_belt", "Green belt", "green_belt_area / green_belt_2017", None, 1, 0.05, 2.0, "green_belt_area"),
]

# The tilts: a kind of voter's concern against the average, 1 for the average.
# By age band (18-24, 25-34, 35-49, 50-64, 65+), from the 2015 aggregate's bands (35-49 the mean
# of 35-44 and 45-54, 50-64 of 45-54 and 55-64), each over its "all".
AGE = {
    "nhs": ([26, 33, (40 + 43) / 2, (43 + 46) / 2, 42], 39),
    "schools": ([16, 16, (20 + 18) / 2, (18 + 16) / 2, 13], 16),
    "crime": ([12, 11, (12 + 11) / 2, (11 + 11) / 2, 11], 11),
    "poverty": ([17, 15, (18 + 20) / 2, (20 + 17) / 2, 12], 16),
    # Not in the table: the young weigh the environment more (a judgement, as the 2025 model's).
    "environment": ([1.5, 1.25, 1.0, 0.85, 0.7], 1.0),
}
# By household income fifth, from the 2015 aggregate's social grades read across to fifths (a
# judgement): the poorest fifth DE, the next the mean of DE and C2, the middle C2 and C1, the
# fourth C1 and AB, the richest AB.
GRADE = {  # AB, C1, C2, DE, all
    "nhs": (46, 40, 37, 31, 39),
    "schools": (24, 17, 13, 10, 16),
    "crime": (8, 10, 12, 15, 11),
    "poverty": (20, 17, 14, 13, 16),
}
# By region (REGIONS' order), 2017: Scotland, Wales, London, Northern England (the north east,
# the north west, Yorkshire) and Southern England (the east, the south east, the south west)
# against Britain. The Midlands are England outside London (NHS 49%, immigration 27%, schools
# 21%, housing 16%, poverty 14%, crime 12%). Northern Ireland is not in the index: 1.
REGION = {
    #               NE  NW  Yk  EM  WM  E   Lon SE  SW  Wal Sco NI
    "nhs":         [46, 46, 46, 49, 49, 56, 40, 56, 56, 55, 45, 48],
    "schools":     [18, 18, 18, 21, 21, 25, 22, 25, 25, 22, 21, 21],
    "crime":       [12, 12, 12, 12, 12, 12, 14, 12, 12, 12, 12, 12],
    "housing":     [10, 10, 10, 16, 16, 23, 28, 23, 23, 14, 17, 17],
    "poverty":     [15, 15, 15, 14, 14, 14, 20, 14, 14, 12, 16, 15],
    "environment": [8, 8, 8, 8, 8, 12, 12, 12, 12, 8, 8, 8],
}
REGION_ALL = {"nhs": 48, "schools": 21, "crime": 12, "housing": 17, "poverty": 15, "environment": 8}
# Immigration by the referendum: Leave voters 40%, Remain voters 10% (November 2017); those who
# did not vote in it as the 2017 non-voters, 28%; against 26% of all. The referendum's shares
# already follow age, income and region (voters.py, referendum_members), so immigration takes
# no other tilt.
IMMIGRATION = {"leave": 40.0, "remain": 10.0, "neither": 28.0, "all": 26.0}
# Housing by tenure: private renters 23% against 14% of all (2013, a search result). The model's
# renters (private and social) take that tilt; home owners the rest, so the mean is one. With
# region, not age, which tenure already follows.
RENTERS = 23.0 / 14.0
# The four taboo issues' tilts (judgements; no Ipsos table splits them). Pensions and
# care by age band, as the State Pension and care fall on the old; fuel duty by car use; the green
# belt by the countryside.
AGE_TABOO = {
    "pensions": [0.3, 0.4, 0.7, 1.2, 2.5],
    "care": [0.4, 0.6, 0.9, 1.4, 1.6],
}
GROUP_TILT = {"fuel": ("motorists", 1.5, 0.5), "green_belt": ("countryside", 2.0, 0.8)}

# How a change since the last election counts, in spans: a fall counts a quarter more than a
# rise of the same size; a rise past one span counts a quarter (a judgement, after the curve of
# stage S11.3).
REACTION = [(-2.0, -2.5), (0.0, 0.0), (0.5, 0.5), (1.0, 0.75), (2.0, 1.0)]
# The pledges (tools/uk/pledges.py, PLEDGES_2017) on each issue. The deficit pledge
# raises the public finances' weight (edit_2017); none is about schools.
PLEDGED = {"nhs": ["waiting_list"], "crime": ["crime_incidents"], "immigration": ["net_migration_annual"],
           "housing": ["homes_built"], "poverty": ["poverty_rate", "child_poverty_rate"], "environment": ["emissions"]}
# What voters feel of money for the NHS beside the list, as a share of the list for each share of real spending.
# Real health spending grew 6.0% a year under Labour (IFS), about 80% in ten years, and satisfaction rose
# from 42% in 2000 to 70% in 2010: 0.35 points for 1%. Waits fell too, so about half is put down to
# money itself, 0.2 points (a judgement). A list 0.6 longer is 7 points, so 1% more money counts as a list
# 1.7% shorter. In 2019 satisfaction rose 7 points after the settlement while the list still grew; 49% of
# those dissatisfied named money and 62% staff, 57% waits.
NHS_MONEY_FELT = 1.7
LEVEL_SHARE = 0.3  # the part of an issue's weight on where it stands against May 2017
PLEDGE_SALIENCE = 0.5  # a pledge makes its issue count half again as much, for every voter


def anchor(unemployment_effect: float) -> float:
    """Utility for the government per span of an issue, per point of its share: the jobs issue's
    weight times its span is the fitted unemployment effect times two points."""
    return ANCHOR_SHARE * abs(unemployment_effect) * JOBS_SPAN / JOBS_SHARE


def tilts(types: list[tuple[int, int, int, int]], voters: list[float], estimated: dict) -> dict[str, list[float]]:
    """Each issue's tilt by voter type, scaled so the electorate's mean is one."""
    out = {}
    # Home owners' concern for housing, so that the electorate's mean of the tenure tilt is one.
    renting = sum(n * s for n, s in zip(voters, estimated["renters"])) / sum(voters)
    owners = (1.0 - renting * RENTERS) / (1.0 - renting)
    fifths = lambda g: [g[3], (g[3] + g[2]) / 2, (g[2] + g[1]) / 2, (g[1] + g[0]) / 2, g[0]]  # noqa: E731
    for key, *_ in ISSUES:
        raw = []
        for t, (r, a, q, _) in enumerate(types):
            if key == "immigration":
                leave, remain = estimated["leave"][t], estimated["remain"][t]
                x = (leave * IMMIGRATION["leave"] + remain * IMMIGRATION["remain"]
                     + (1.0 - leave - remain) * IMMIGRATION["neither"]) / IMMIGRATION["all"]
            elif key in AGE_TABOO:
                x = AGE_TABOO[key][a]
            elif key in GROUP_TILT:
                group, member, other = GROUP_TILT[key]
                x = estimated[group][t] * member + (1.0 - estimated[group][t]) * other
            elif key == "housing":
                renters = estimated["renters"][t]
                x = renters * RENTERS + (1.0 - renters) * owners
                x *= REGION[key][r] / REGION_ALL[key]
            else:
                x = 1.0
                if key in AGE:
                    bands, whole = AGE[key]
                    x *= bands[a] / whole
                if key in GRADE:
                    x *= fifths(GRADE[key])[q] / GRADE[key][4]
                if key in REGION:
                    x *= REGION[key][r] / REGION_ALL[key]
            raw.append(x)
        mean = sum(n * x for n, x in zip(voters, raw)) / sum(voters)
        out[key] = [x / mean for x in raw]
    return out


def weights(types, voters, estimated, unemployment_effect: float) -> list[str]:
    """The lines of politics/issue_weights.csv for 2017: utility per span, by voter type and issue."""
    tilt = tilts(types, voters, estimated)
    scale = anchor(unemployment_effect)
    return [f"{t},{key},{scale * share * tilt[key][t]!r}"
            for t in range(len(types)) for key, _, _, _, _, _, share, _ in ISSUES]


def taboo_weights(types, estimated) -> list[str]:
    """The lines of politics/taboo_weights.csv: 1 plus each National Taboo's extra
    weight on its issue, by voter type (tools/uk/taboo.py); 1 for an issue with no taboo."""
    import taboo
    extra = taboo.extra_weights(types, estimated)
    return [f"{t},{key},{1.0 + extra.get(key, [0.0] * len(types))[t]!r}"
            for t in range(len(types)) for key, *_ in ISSUES]


def terms() -> list[str]:
    """The lines of politics/issue_terms.csv: each issue's direction and span."""
    return [f"{key},{direction},{span!r}" for key, _, _, _, direction, span, _, _ in ISSUES]


def felt(who: str, less: str) -> str:
    """The share of `who` below the first month's poverty line, uprated with prices, less a policy's own part."""
    line = "select(poverty_line_first < 0.0, poverty_line, poverty_line_first * consumer_price_index)"
    return f"max(wsum(household, select(equivalised_income < {line}, {who}, 0)) / wsum(household, {who}) - {less}, 0.0)"


# Voters judge poverty by a line that stays where it was in the first month, but for prices, as the official
# count of people in absolute low income does (DWP, Households Below Average Income). The figure on the board is
# the relative one, 60% of the middle income now. That line rises with a tax cut for most earners, so the
# relative figure rises though nobody is poorer, and voters disliked the tax cut for it.
FELT = f'''# ---- poverty as voters judge it (tools/uk/issues.py)

[state.poverty_line_first]
doc = "The poverty line of the first month, before the rise in prices since (-1 until it is known)"
type = "real"
unit = "GBP/month/household"
phase = "politics"
initial = -1.0
next = "select(poverty_line_first < 0.0, poverty_line / consumer_price_index, poverty_line_first)"

[var.poverty_felt]
label = "People below the 2017 poverty line"
doc = "Share of people in households below the first month's poverty line, raised only with prices. Voters judge poverty by it"
type = "real"
unit = "1"
phase = "politics"
expr = "{felt("people", "children_share * benefit_cap_child_poverty - pension_credit_poverty_all * pension_credit_paid")}"

[var.pensioner_poverty_felt]
label = "Pensioners below the 2017 poverty line"
doc = "Share of people over State Pension age in households below the first month's poverty line, raised only with prices"
type = "real"
unit = "1"
phase = "politics"
expr = "{felt("pensioners", "pension_credit_poverty * pension_credit_paid")}"

'''


def section() -> str:
    """The 2017 model's issues, in place of the 2025 model's four (politics.toml)."""
    members = ", ".join(f'"{k}"' for k, *_ in ISSUES)
    labels = ", ".join(f'"{label}"' for _, label, *_ in ISSUES)
    points = ", ".join(f"{{ x = {x!r}, y = {y!r} }}" for x, y in REACTION)
    measure = "0.0"
    for k in reversed(range(len(ISSUES))):
        measure = ISSUES[k][2] if measure == "0.0" else f"select(coord(issue) == {k}, {ISSUES[k][2]}, {measure})"
    pledged = "0.0"
    for k in reversed(range(len(ISSUES))):
        rows = PLEDGED.get(ISSUES[k][0], [])
        if rows:
            on = "select(" + " or ".join(f"pledge_{r}" for r in rows) + ", 1.0, 0.0)"
            pledged = f"select(coord(issue) == {k}, {on}, {pledged})"
    import taboo
    blows = taboo.blows([(k, span) for k, _, _, _, _, span, _, _ in ISSUES])
    bases = ""
    for *_, base, _, _, _, _ in ISSUES:
        if base is None:
            continue
        name, ty, unit, value, doc = base
        bases += f'''
[param.{name}]
doc = "{doc}"
type = "{ty}"
unit = "{unit}"
value = {value!r}
'''
    return FELT + f'''# ---- stage S49.3: the issues voters weigh, by the state of the country (tools/uk/issues.py).
# Each a statistic the model has. A voter weighs how far it has moved since the last election,
# and a little where it stands against May 2017, in spans (a change voters see as large). The
# weight is the issue's share of mentions in Ipsos's Issues Index for 2017, scaled to the fitted
# effect of unemployment, times the kind of voter's own concern (by age, income, region, tenure
# and the referendum). A pledge on an issue makes it count half again as much for every voter.

[dim.issue]
members = [{members}]
labels = [{labels}]

# How a change since the last election counts, in spans: a fall counts a quarter more than a
# rise; a rise past one span counts a quarter (a judgement).
[table.issue_reaction]
kind = "curve"
x_unit = "1"
unit = "1"
points = [{points}]

[param.issue_weight]
doc = "How much each kind of voter weighs each issue: utility for the government per span of change (Ipsos's shares of mentions in 2017, times the kind of voter's own concern)"
type = "real"
unit = "1"
dims = ["voter_type", "issue"]
data = "politics/issue_weights.csv"

[param.issue_direction]
doc = "1 where more of the issue's measure is better, -1 where less is"
type = "real"
unit = "1"
dims = ["issue"]
data = "politics/issue_terms.csv"
column = "direction"

[param.issue_span]
doc = "A change in the issue's measure, as a share, that voters see as large (a judgement)"
type = "real"
unit = "1"
dims = ["issue"]
data = "politics/issue_terms.csv"
column = "span"

[param.issue_taboo]
doc = "1, and more where a National Taboo marks the issue: 1 plus the taboo's extra weight for each kind of voter"
type = "real"
unit = "1"
dims = ["voter_type", "issue"]
data = "politics/taboo_weights.csv"

[param.issue_blow_slope]
doc = "What a blow of one span counts for, per unit of the issue's weight: the reaction's slope for a change for the worse"
type = "real"
unit = "1"
value = 1.25

[param.nhs_money_felt]
doc = "How much voters feel money for the NHS beside its waiting list: 1.7 means 1% more real spending counts as a list 1.7% shorter (a judgement, from British Social Attitudes and the IFS)"
type = "real"
unit = "1"
value = {NHS_MONEY_FELT!r}

[param.issue_weight_scale]
doc = "How much the issues count at all, against the central judgement"
type = "real"
unit = "1"
low = 0.5
central = 1.0
high = 1.5

[param.issue_level_share]
doc = "The part of an issue's weight on where it stands against May 2017; the rest is its change since the last election"
type = "real"
unit = "1"
value = {LEVEL_SHARE!r}

[param.pledge_salience]
doc = "How much more an issue counts, for every voter, while the government has a pledge on it"
type = "real"
unit = "1"
value = {PLEDGE_SALIENCE!r}
{bases}
[var.issue_measure]
label = "The issues, by measure"
doc = "Each issue's statistic against its level in May 2017: the NHS waiting list and money, school attainment, crime, net migration, real rents, poverty, emissions against net zero, pensioner poverty, care per older person, fuel duty and the green belt"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
expr = "{measure}"

[state.issue_at_election]
doc = "Each issue's measure at the last election; the base month's stands in for June 2017's (-1 until it is known)"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
initial = -1.0
next = "select(issue_at_election < 0.0 or election_now, issue_measure, issue_at_election)"

[state.issue_at_start]
doc = "Each issue's measure in the first month, May 2017 (-1 until it is known)"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
initial = -1.0
next = "select(issue_at_start < 0.0, issue_measure, issue_at_start)"

[var.issue_change]
label = "The issues since the election, in spans"
doc = "How far each issue has moved since the last election, for the better, in spans"
type = "real"
unit = "1"
plain = true
phase = "politics"
dims = ["issue"]
expr = "select(issue_at_election <= 0.0, 0.0, issue_direction * (issue_measure / issue_at_election - 1.0) / issue_span)"

[var.issue_state]
label = "The state of the issues"
doc = "What each issue counts for with voters, per unit of its weight: its change since the election, by the reaction, and where it stands against May 2017"
type = "real"
unit = "1"
plain = true
phase = "politics"
dims = ["issue"]
expr = "(1.0 - issue_level_share) * curve(issue_change, issue_reaction) + issue_level_share * select(issue_at_start <= 0.0, 0.0, clamp(issue_direction * (issue_measure / issue_at_start - 1.0) / issue_span, -1.0, 1.0)) - issue_blow_slope * issue_blow"

[var.issue_blow]
label = "The taboos' blows, in spans"
doc = "A National Taboo's line crossed counts as the issue made worse by the taboo's blow, in spans, while it is crossed; it fades over 24 months once it is not"
type = "real"
unit = "1"
plain = true
phase = "politics"
dims = ["issue"]
expr = "{blows}"

[var.issue_pledged]
doc = "1 while the government has a pledge on the issue"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
expr = "{pledged}"

[var.issue_salience]
label = "How much each issue counts"
doc = "1, and half again for an issue the government has pledged on, once the pledges count (after the election they were made for)"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
expr = "1.0 + select(pledge_opening, 0.0, pledge_salience * issue_pledged)"

[var.voter_issue]
doc = "What each issue does to the government's utility with each kind of voter"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type", "issue"]
expr = "issue_weight_scale * issue_weight * issue_taboo * issue_salience * issue_state"

'''


VOTER_SERVICES = '''[var.voter_services]
# Stage S49.3: the issues by the state of the country.
doc = "The issues the voter type weighs, against the last election and May 2017, on the government's utility: a driver of approval"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "sum(voter_issue, issue)"
'''


# The part of the NHS issue that is its money, which the NHS policy's own card shows beside the policy's
# pull on the stances. Without it the card said only what more spending costs with those who want less of
# the state, and left out what it gains with everyone who weighs the NHS.
NHS_MONEY_PART = '''
[var.nhs_state_without_money]
doc = "What the NHS would count for with voters, per unit of its weight, on its waiting list alone (issue_state)"
type = "real"
unit = "1"
plain = true
phase = "politics"
expr = "(1.0 - issue_level_share) * curve(select(issue_at_election[issue: nhs] <= 0.0, 0.0, issue_direction[issue: nhs] * (waiting_list / issue_base_waiting_list / issue_at_election[issue: nhs] - 1.0) / issue_span[issue: nhs]), issue_reaction) + issue_level_share * select(issue_at_start[issue: nhs] <= 0.0, 0.0, clamp(issue_direction[issue: nhs] * (waiting_list / issue_base_waiting_list / issue_at_start[issue: nhs] - 1.0) / issue_span[issue: nhs], -1.0, 1.0)) - issue_blow_slope * issue_blow[issue: nhs]"

[var.voter_nhs_money]
doc = "What the money for the NHS above May 2017's does to the government's utility with each kind of voter: a part of voter_issue"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "issue_weight_scale * issue_weight[issue: nhs] * issue_taboo[issue: nhs] * issue_salience[issue: nhs] * (issue_state[issue: nhs] - nhs_state_without_money)"

[var.group_money_nhs]
doc = "What the money for the NHS above May 2017's does to the group's approval of the government: a part of group_driver_nhs"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
expr = "sum(voters * group_member * voter_nhs_money, voter_type) / group_voters"
'''


def parts() -> str:
    """Each issue as a cause of your party's approval, and as a driver of each group's."""
    out = '''
# ---- stage S49.3: each issue, as a cause of your party's approval and a driver of each group's

[var.approval_part_issue]
doc = "What each issue does to your party's approval now, against the first month: a share of likely voters"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
expr = "sum(voter_issue * own_slope_government, voter_type)"

[var.group_driver_issue]
doc = "What each issue does to each group's approval of the government, on average over its adults"
type = "real"
unit = "1"
phase = "politics"
dims = ["group", "issue"]
expr = "sum(voters * group_member * voter_issue, voter_type) / group_voters"
'''
    out += NHS_MONEY_PART
    for key, label, *_ in ISSUES:
        out += f'''
[var.approval_part_{key}]
label = "{label}"
doc = "What this issue does to your party's approval now, against the first month: a share of likely voters"
type = "real"
unit = "1"
phase = "politics"
expr = "approval_part_issue[issue: {key}]"

[var.group_driver_{key}]
label = "{label}"
doc = "What this issue does to the group's approval of the government, on average over its adults"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
expr = "group_driver_issue[issue: {key}]"
'''
    return out


def edit_2017(text: str) -> str:
    """The 2017 model's politics.toml with the issues of stage S49.3 in place of the four."""
    start = text.index("# ---- stage S8.3: the issues voters weigh beyond the economy")
    end = text.index("[var.government_standing]")
    text = text[:start] + section() + text[end:]
    start = text.index("[var.voter_services]\n")
    end = text.index("\n\n", start) + 1
    text = text[:start] + VOTER_SERVICES + text[end:]
    # The deficit pledge makes the public finances count half again as much.
    old = 'expr = "select(borrowing_at_election < -0.5 or borrowing_smoothed < -0.5, 0.0, max('
    if text.count(old) != 1:
        raise SystemExit("issues: the public finances' term is not in politics.toml once")
    text = text.replace(old, 'expr = "(1.0 + select(pledge_budget_balance and not pledge_opening, pledge_salience, 0.0)) * '
                             'select(borrowing_at_election < -0.5 or borrowing_smoothed < -0.5, 0.0, max(')
    return text + parts()
