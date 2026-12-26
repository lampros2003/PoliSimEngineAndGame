"""The UK's voters: who votes for which bloc, from the synthetic households.

    python tools/uk/voters.py          (normally run by tools/uk/calibrate.py)

The adults of the households aged 18 and over are grouped into 600 voter types: region
(12) by age band (5) by household income quintile (5) by in work or not (2). For each type
and each option (nine blocs, or not voting) a utility:

    utility = intercept[region, option] + age effect[age band, option]
              + for the blocs in government: income effect * the type's change in real
                household income + the fundamentals (unemployment and inflation since the
                last election, time in office)

and the share of the type choosing each option is exp(utility) over the sum for the type
(a multinomial logit). The intercepts are fitted here so that in the base month every
region's shares of its electorate (each bloc, and not voting) are the 2024 general
election's. The age effects and the sizes of the fundamentals are assumptions, listed in
ASSUMPTIONS below and in models/uk/politics/README.md.

Writes, into the model folder: politics.toml (generated; do not edit) and politics/ with
the voter types and the fitted intercepts.
"""

from __future__ import annotations

import csv
import math
import sys
import tomllib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import history  # noqa: E402
import issues  # noqa: E402  (the 2017 model's issues)

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
REGIONS = ["north_east", "north_west", "yorkshire", "east_midlands", "west_midlands", "east", "london", "south_east",
           "south_west", "wales", "scotland", "northern_ireland"]
BLOCS = ["centre_left", "centre_right", "liberal", "populist_right", "green", "scottish_nationalist",
         "welsh_nationalist", "northern_ireland", "other"]
BLOC_LABELS = ["Centre-left", "Centre-right", "Liberal", "Populist right", "Green", "Scottish nationalist",
               "Welsh nationalist", "Northern Ireland parties", "Others"]
OPTIONS = BLOCS + ["abstain"]
AGES = [("age_18_24", "18 to 24", 18, 24), ("age_25_34", "25 to 34", 25, 34), ("age_35_49", "35 to 49", 35, 49),
        ("age_50_64", "50 to 64", 50, 64), ("age_65_plus", "65 and over", 65, 90)]
ADULTS = 4

# The interest groups, in order: key, label, the name in a sentence, and who is
# in the group. A formula over the voter type's attributes is exact (1 or 0); the rest come
# from the households: the share of the type's adults aged 18 and over who are in the group.
GROUPS = [
    ("young", "The young", "the young", "type_age <= 1"),
    ("midlife", "Mid-life", "people in mid-life", "type_age == 2 or type_age == 3"),
    ("pensioners", "Pensioners", "pensioners", "type_age == 4"),
    ("low_income", "Low incomes", "low incomes", "type_quintile == 0"),
    ("middle_income", "Middle incomes", "middle incomes", "type_quintile >= 1 and type_quintile <= 3"),
    ("high_income", "High incomes", "high incomes", "type_quintile == 4"),
    ("in_work", "In work", "people in work", "type_in_work == 1"),
    ("out_of_work", "Out of work", "people out of work", "type_in_work == 0 and type_age <= 3"),
    ("parents", "Parents", "parents", None),
    ("lone_parents", "Lone parents", "lone parents", None),
    ("self_employed", "The self-employed", "the self-employed", None),
    ("scotland", "Scotland", "Scotland", "type_region == 10"),
    ("wales", "Wales", "Wales", "type_region == 9"),
    ("northern_ireland", "Northern Ireland", "Northern Ireland", "type_region == 11"),
    ("london", "London", "London", "type_region == 6"),
    ("north", "The North", "the North", "type_region <= 2"),
    ("midlands", "The Midlands", "the Midlands", "type_region == 3 or type_region == 4"),
    ("south", "The South", "the South", "type_region == 5 or type_region == 7 or type_region == 8"),
    # Groups the policies of policies.toml need, estimated (below, ESTIMATED).
    ("motorists", "Motorists", "motorists", "estimated_member_motorists"),
    ("home_owners", "Home owners", "home owners", "estimated_member_home_owners"),
    ("renters", "Renters", "renters", "estimated_member_renters"),
    ("drinkers", "Drinkers", "drinkers", "estimated_member_drinkers"),
    ("smokers", "Smokers", "smokers", "estimated_member_smokers"),
    # Beliefs, work and places (docs/S15-PLAN.md, Groups), estimated (ESTIMATED).
    ("socialists", "Socialists", "socialists", "estimated_member_socialists"),
    ("capitalists", "Capitalists", "capitalists", "estimated_member_capitalists"),
    ("liberals", "Liberals", "liberals", "estimated_member_liberals"),
    ("conservatives", "Conservatives", "conservatives", "estimated_member_conservatives"),
    ("environmentalists", "Environmentalists", "environmentalists", "estimated_member_environmentalists"),
    ("patriots", "Patriots", "patriots", "estimated_member_patriots"),
    ("public_sector", "Public sector workers", "public sector workers", "estimated_member_public_sector"),
    ("trade_unionists", "Trade unionists", "trade unionists", "estimated_member_trade_unionists"),
    ("farmers", "Farmers", "farmers", "estimated_member_farmers"),
    ("town", "Town and city", "people in towns and cities", "estimated_member_town"),
    ("countryside", "Countryside", "people in the countryside", "estimated_member_countryside"),
]
# The estimated groups' membership, the share of a voter type's adults in the
# group, from published shares by household income quintile and age band (models/uk/POLICIES.md,
# Groups). A share is the age band's figure times the quintile's factor, scaled so that the
# share of all adults is the published total where one is given, and at most 0.98. The tables
# count households or adults as their sources do; every figure not marked as published is an
# estimate. Renters are the adults who are not home owners.
#
# A "region" list is the published share of households in the group in each
# region (REGIONS' order). Within a region the shares by age and income are scaled so that
# their mean over the region's adults is in proportion to it; the national share of adults is
# then held where it was (the published total, or without one the share by age and income
# alone), so the region moves members between places, not their number.
ESTIMATED = {
    # DfT, National Travel Survey 2024, households with a car or van, England: 60% of the
    # poorest fifth, 86% of the richest (published); the middle fifths are read off its chart
    # (estimates); 78% of all households. By region: households with a car or van, Census 2021
    # TS045 for the English regions and Wales (1 less those with none over all households),
    # NISRA Census 2021 MS-E10 for Northern Ireland; Scotland, 75% of households with access to
    # a car in 2022 (Scottish Household Survey, in Transport Scotland's Scottish Transport
    # Statistics 2023).
    "motorists": {"quintile": [0.60, 0.73, 0.83, 0.88, 0.86],
                  "region": [1 - 324661 / 1175680, 1 - 778262 / 3153403, 1 - 564965 / 2330660,
                             1 - 389858 / 2037332, 1 - 522944 / 2429493, 1 - 442119 / 2628782,
                             1 - 1440271 / 3423890, 1 - 642098 / 3807966, 1 - 410920 / 2448881,
                             1 - 261859 / 1347114, 0.75, 1 - 150279 / 768810]},
    # English Housing Survey 2023-24: 65% of households own their home (published); by the
    # age of the household reference person and by income, estimates shaped like its tables
    # (social renting is concentrated in the poorest two fifths, mortgagors in the richest).
    # By region: households owning outright or with a mortgage, Census 2021 TS054 for the
    # English regions and Wales, NISRA Census 2021 MS-E15 for Northern Ireland, and Scotland's
    # Census 2022 (63.2%, National Records of Scotland, Housing).
    "home_owners": {"age": [0.11, 0.42, 0.64, 0.74, 0.79], "quintile": [0.65, 0.9, 1.05, 1.15, 1.2],
                    "total": 0.65,
                    "region": [708546 / 1175679, 1965545 / 3153403, 1458591 / 2330658, 1333775 / 2037332,
                               1525744 / 2429494, 1714628 / 2628782, 1548546 / 3423889, 2500475 / 3807966,
                               1613214 / 2448879, 889916 / 1347117, 0.632, (267069 + 227856) / 768814]},
    # Health Survey for England: adults who drank in the last week, about 46% at 18 to 24 (a
    # secondary report); the rest by age and income, and the total of 49%, are estimates.
    "drinkers": {"age": [0.46, 0.50, 0.52, 0.58, 0.55], "quintile": [0.75, 0.9, 1.0, 1.1, 1.25], "total": 0.49},
    # ONS, Adult smoking habits in the UK 2024: 10.6% of adults, 8.1% at 18 to 24, 12.6% at 25
    # to 34, 7.1% at 65 and over (published); 35 to 64 and the income factors (routine and
    # manual workers smoke three times as often as managers and professionals) are estimates.
    "smokers": {"age": [0.081, 0.126, 0.115, 0.110, 0.071], "quintile": [1.6, 1.25, 1.0, 0.8, 0.6], "total": 0.106},
    # "work" is the factor for adults out of work and in work. The
    # six belief groups come from published segments (tools/uk/segments.toml,
    # segment_members below), not from tables here.
    # ONS, Public sector employment, UK: December 2024 (opened): 6.14 million, about 11.5% of
    # adults; only those in work. The shape by age and income is a judgement (public pay sits in
    # the middle of the distribution, few at 65 and over), and so is the region list (higher
    # shares in Northern Ireland, Wales, Scotland and the North East).
    "public_sector": {"work": [0.0, 1.0], "age": [0.6, 1.0, 1.1, 1.1, 0.2], "quintile": [0.5, 0.9, 1.15, 1.2, 1.0],
                      "total": 6.14e6 / 53.5e6,
                      "region": [1.2, 1.05, 1.0, 0.95, 0.95, 0.9, 0.95, 0.9, 1.0, 1.2, 1.2, 1.35]},
    # DBT, Trade union membership, UK 1995 to 2024 (opened): 6.4 million members, 22.0% of
    # employees; by region 25.6% North East to 17.8% London, Wales 29.5%, Scotland 27.0%,
    # Northern Ireland 34.0% (the region list, published); by weekly pay 7.7% under £250,
    # 18.5% at £250 to £499, 27.1% at £500 to £999, 19.9% at £1,000 and over (read across to
    # income fifths: a judgement); 37.7% of members are 50 or over (the age shape, a
    # judgement). Only those in work.
    "trade_unionists": {"work": [0.0, 1.0], "age": [0.35, 0.8, 1.0, 1.3, 0.3], "quintile": [0.4, 0.85, 1.25, 1.35, 1.0],
                        "total": 6.4e6 / 53.5e6,
                        "region": [0.256, 0.250, 0.236, 0.216, 0.211, 0.180, 0.178, 0.181, 0.203, 0.295, 0.270, 0.340]},
    # Defra, Agriculture in the UK 2024, chapter 2 (search result read, page not opened):
    # 453,000 people on commercial holdings in June 2024 (farmers, partners, directors and
    # workers), about 0.85% of adults. Older than most workers (a judgement); by region a
    # judgement shaped like the holdings: most in the South West, Wales, Scotland and Northern
    # Ireland, almost none in London. Some farm on past 65, so out of work counts 0.3.
    "farmers": {"work": [0.3, 1.0], "age": [0.4, 0.6, 0.9, 1.4, 1.6], "quintile": [1.2, 1.1, 1.0, 0.9, 0.9],
                "total": 4.53e5 / 53.5e6,
                "region": [1.0, 0.7, 1.0, 1.3, 1.0, 1.1, 0.02, 0.7, 1.6, 2.5, 1.6, 3.0]},
    # The rural share of each region's people: England 16.9% in Census 2021 on the 2021
    # rural-urban classification (Defra, Statistical Digest of Rural England, population,
    # March 2025: search result read). The English regions, Wales (about a third), Scotland
    # (accessible and remote rural, about 17%) and Northern Ireland (about 36%) are from
    # memory of the ONS, Scottish Government and NISRA classifications, not opened. Older than
    # average (a judgement). The UK total, 18.2%, weights those by the nations' people. Town and
    # city is everyone else.
    "countryside": {"age": [0.7, 0.75, 1.0, 1.2, 1.3], "total": 0.182,
                    "region": [0.18, 0.13, 0.16, 0.26, 0.16, 0.28, 0.0, 0.20, 0.33, 0.33, 0.17, 0.36]},
}
# The group dimension's member where the key is already an element's name (households.toml).
MEMBER = {"pensioners": "pensioner"}
# Each household group: the adult slots counted, and the condition on the household and slot.
HOUSEHOLD_GROUPS = {
    "parents": (range(1, ADULTS + 1), "children >= 1"),
    "lone_parents": (range(1, 2), "type == 7 and children >= 1"),  # adult 1 of a lone-parent family
    "self_employed": (range(1, ADULTS + 1), "self_employed{i}"),
}
# The same groups for one household: true when any of its adults is in the group ({i} is each
# adult in turn), or for the household as a whole. Every household has an adult; every adult is
# 18 or over; an absent adult has age -1, no earnings and is not self-employed.
HOUSEHOLD_FLAGS = {
    "young": "age{i} >= 18 and age{i} <= 34", "midlife": "age{i} >= 35 and age{i} <= 64", "pensioners": "age{i} >= 65",
    "low_income": "income_decile <= 2", "middle_income": "income_decile >= 3 and income_decile <= 8",
    "high_income": "income_decile >= 9",
    "in_work": "earnings{i} > 0", "out_of_work": "age{i} >= 18 and age{i} <= 64 and not (earnings{i} > 0)",
    "parents": "children >= 1", "lone_parents": "type == 7 and children >= 1", "self_employed": "self_employed{i}",
    "scotland": "region_code == 10", "wales": "region_code == 9", "northern_ireland": "region_code == 11",
    "london": "region_code == 6", "north": "region_code <= 2", "midlands": "region_code == 3 or region_code == 4",
    "south": "region_code == 5 or region_code == 7 or region_code == 8",
}
# The drivers of a group's approval: each a term of the governing blocs' utility, by voter type.
DRIVERS = [
    ("income", "their incomes", "vote_income_effect * voter_income_change"),
    ("jobs", "jobs where they live", "voter_jobs"),
    ("prices_and_time", "prices and time in office", None),
    ("services", "public services and the climate", "voter_services"),
    ("standing", "the government's decisions", "(government_standing - belief_standing)"),
    # Borrowing against the last election.
    ("finances", "the public finances", "voter_finances"),
    # Where the government stands, for the belief groups, and what the new groups
    # of work and place react to (beliefs.toml).
    ("stances", "where the government stands", "belief_standing"),
    ("conditions", "rents, bills, pay and farm incomes", "voter_conditions"),
    # Scandals in the governing parties (scandals.toml).
    ("scandals", "scandals", "scandal_government_effect"),
    # The player's pledges, over the last year before the election (pledges.toml).
    ("pledges", "your pledges", "pledge_effect"),
]
# The causes of your party's approval, over the whole electorate: each a term of its
# utility, by voter type, as (key, name, term, whose). "government" terms are added to every
# governing party's utility, "own" terms to your party's alone. `{tenure}` is the base month's
# time in office, which the intercepts were fitted with.
APPROVAL_PARTS = [
    ("finances", "Borrowing since the election", "voter_finances", "government"),
    ("time", "Time in office",
     "vote_tenure_effect * months_in_office / 12.0 - {tenure} + vote_wear_effect * max(months_in_office - {months}, 0) / 12.0",
     "government"),
    ("inflation", "Inflation since the election",
     "select(inflation_at_election < -0.5, 0.0, vote_inflation_effect * (consumer_inflation_annual - inflation_at_election))",
     "government"),
    ("income", "Incomes", "vote_income_effect * voter_income_change", "government"),
    ("jobs", "Jobs", "voter_jobs", "government"),
    ("services", "Public services and the climate", "voter_services", "government"),
    ("standing", "Your decisions", "(government_standing - belief_standing)", "government"),
    ("stances", "Where you stand", "belief_standing", "government"),
    ("conditions", "Rents, bills and pay", "voter_conditions", "government"),
    ("scandals", "Scandals", "scandal_effect[bloc: centre_left]", "own"),
    ("pledges", "Pledges", "pledge_effect", "own"),
]

# The most borrowing can take from a voter's utility once it is reckless (five points of
# output above its level at the election): enough to sink a government (vote_finances_worst).
FINANCES_WORST = 1.0

ASSUMPTIONS = {
    # Age effects on utility (35 to 49 is the reference), by option. The 2024 election's
    # widely reported pattern: turnout rises with age; the young lean to the centre-left and
    # the greens, older voters to the centre-right and the populist right. Sized so that,
    # for example, the centre-right's odds among those 65 and over are some seven times
    # those among 18 to 24 year olds. The constituency results could not settle these: an
    # ecological regression on the census age mix gave impossible shares (docs/S5-PLAN.md).
    "age_effect": {
        "centre_left": [0.3, 0.3, 0.0, -0.1, -0.5],
        "centre_right": [-1.0, -0.7, 0.0, 0.3, 0.9],
        "liberal": [0.0, 0.0, 0.0, 0.0, 0.1],
        "populist_right": [-0.4, -0.3, 0.0, 0.3, 0.4],
        "green": [1.0, 0.6, 0.0, -0.4, -0.8],
        "scottish_nationalist": [0.2, 0.2, 0.0, 0.0, -0.3],
        "welsh_nationalist": [0.2, 0.2, 0.0, 0.0, -0.3],
        "northern_ireland": [0.0, 0.0, 0.0, 0.0, 0.0],
        "other": [0.0, 0.0, 0.0, 0.0, 0.0],
        "abstain": [0.9, 0.6, 0.0, -0.4, -0.8],
    },
    # The fundamentals, on the utility of the blocs in government. Sizes in the range of the
    # economic-voting literature: a 1% rise in a type's real household income adds about
    # half a point to the government's share among it; a point of unemployment since the
    # last election takes off about a point and a half; a point of inflation above the last
    # election's, under a point; each year in office about half a point.
    # { low, central, high } for the presets and screening; low is the weaker
    # effect. The literature's estimates of economic voting vary by about half either way.
    # The income and unemployment effects are then combined with their fit to the
    # elections of 2010 to 2024 (_with_history, below).
    "income_effect": {"low": 1.25, "central": 2.5, "high": 3.75},  # per unit of change in real household income
    "unemployment_effect": {"low": -3.0, "central": -6.0, "high": -9.0},  # per unit of unemployment rate
    "inflation_effect": {"low": -1.5, "central": -3.0, "high": -4.5},  # per unit of annual inflation
    "tenure_effect": {"low": -0.0125, "central": -0.025, "high": -0.05},  # per year in office
    "months_in_office": 6,  # the government took office in July 2024; the model starts in January 2025
    # The issues voters weigh beyond the economy, for the blocs in government:
    # each a change since the last election in a measure where 1 is how things stood (the
    # health, education and policing service levels, and the path to net zero over actual
    # emissions). Utility per unit of change, by age band (18-24, 25-34, 35-49, 50-64, 65+).
    # Judgements, sized so that a 10% fall in the health service costs the government about
    # as much among people over 65 as a point of unemployment (0.06); the young weigh the
    # environment most, people of an age to have children education, older people health
    # and policing. The voter types do not know their bloc, so age stands in for leaning.
    "issue_weight": {
        "health": [0.3, 0.3, 0.4, 0.5, 0.6],
        "education": [0.15, 0.3, 0.4, 0.2, 0.1],
        "policing": [0.15, 0.15, 0.2, 0.25, 0.3],
        "environment": [0.5, 0.4, 0.3, 0.2, 0.15],
    },
    "issue_scale": {"low": 0.5, "central": 1.0, "high": 1.5},
    "governing": ["centre_left"],
    # Positions on a left (-1) to right (+1) axis, for forming governments and
    # voting on bills: a judgement of where each bloc stands on tax and spending.
    "position": {"centre_left": -0.4, "centre_right": 0.4, "liberal": -0.1, "populist_right": 0.8, "green": -0.7,
                 "scottish_nationalist": -0.5, "welsh_nationalist": -0.5, "northern_ireland": 0.0, "other": 0.0},
    "parliament_months": 60,  # a Parliament's longest life; the 2024 one ends in July 2029
    "months_since_election": 6,
}

# The groups that drift with policy, each toward a target, a share of its first-month
# size: (what sets the target, months to go about two thirds of the way, lowest, highest).
# Every other group stays as it is. Sources and reasons in models/uk/politics/README.md, "A slow
# drift".
DRIFT = {
    # The model's own share of adults who smoke, which follows the tobacco duty over two years.
    "smokers": ("smoking_prevalence / smoking_2024", 1.0, 0.5, 1.5),
    # The model's own public sector employment, which follows the spending on services.
    "public_sector": ("select(public_employment_at_start < 0.0, 1.0, public_employment / public_employment_at_start)",
                      1.0, 0.8, 1.2),
    # Trade union law: a tenth more members for each step toward stronger unions (0 stronger, 2 tighter).
    "trade_unionists": ("1.0 - 0.1 * (trade_union_law - 1)", 60.0, 0.8, 1.2),
    # Planning rules: a fortieth more home owners for each step toward liberal (2 is 2024's).
    "home_owners": ("1.0 + 0.025 * (planning_rules - 2)", 60.0, 0.92, 1.08),
    # Thermostatic: a government that moves toward the state breeds capitalists, toward the
    # market socialists. The pull is the stance saturating at one clear move, as in beliefs.toml.
    "socialists": ("1.0 - 0.2 * stance_state / (1.0 + abs(stance_state))", 48.0, 0.8, 1.2),
    "capitalists": ("1.0 + 0.2 * stance_state / (1.0 + abs(stance_state))", 48.0, 0.8, 1.2),
}


def _with_history() -> None:
    """The income and unemployment effects above are the judgements; each is
    combined with its fit to the general elections of 2010 to 2024 (tools/uk/history.py,
    models/uk/data/elections/HISTORY.md), weighted by precision, and the result is used."""
    fitted = history.results()
    for key, name in (("income_effect", "income"), ("unemployment_effect", "unemployment")):
        if ASSUMPTIONS[key] != history.PRIOR[name]:
            raise SystemExit(f"voters: the judgement for {key} differs from history.PRIOR")
        ASSUMPTIONS[key] = {k: fitted[name][k] for k in ("low", "central", "high")}


_with_history()

# The year whose election the voters are fitted to: 2024 for models/uk, 2017 for
# models/uk2017 (use_year). The 2017 model's politics differ from 2024's in POLITICS_2017 and in
# the formulas for_2017 rewrites; the 2024 model's are as they were.
YEAR = "2024"
# The game opens in May 2017 on the Parliament elected in 2015, and the first month
# run is the general election of 8 June 2017. Its result is the real one: the intercepts are
# fitted to it in the base month, whose polls the opening election counts (EDITS_2017).
POLITICS_2017 = {
    # The parties by their own names (the owner's decision, docs/S43-PLAN.md). The Northern
    # Ireland bloc is the DUP; Sinn Féin, the other Northern Ireland parties, the Speaker and
    # independents are "Others" (tools/uk/elections.py --year 2017).
    "labels": ["Labour", "Conservative", "Liberal Democrats", "UKIP", "Green", "SNP", "Plaid Cymru", "DUP", "Others"],
    "governing": ["centre_right"],
    # The Conservatives took office in May 2010: 84 months at the start. Time in office counts
    # from the start for them (tenure_before): the intercepts hold how voters judged their seven
    # years, and that judgement stays with them if they lose office. A new government counts
    # from its first month.
    "months_in_office": 84,
    "months_fitted": 0,
    # The Fixed-term Parliaments Act: the next election on 5 May 2022, 59 months after June 2017.
    # One month short of it at the start, so the first month run holds the election. Later
    # Parliaments run five full years, from May to May.
    "parliament_months": 59,
    "parliament_later_months": 60,
    "months_since_election": 58,
    # 2017's age gradient was the steepest on record: Labour led among 18 to 24 year olds by about
    # 35 to 40 points, the Conservatives among those 65 and over by about as much (YouGov's and
    # Ipsos MORI's post-election estimates). A judgement, steeper than 2024's for both.
    "age_effect": {
        "centre_left": [0.7, 0.45, 0.0, -0.2, -0.6],
        "centre_right": [-1.1, -0.7, 0.0, 0.4, 1.0],
        "liberal": [0.0, 0.0, 0.0, 0.0, 0.1],
        "populist_right": [-0.6, -0.4, 0.0, 0.3, 0.5],
        "green": [0.8, 0.5, 0.0, -0.4, -0.7],
        "scottish_nationalist": [0.2, 0.2, 0.0, 0.0, -0.3],
        "welsh_nationalist": [0.2, 0.2, 0.0, 0.0, -0.3],
        "northern_ireland": [0.0, 0.0, 0.0, 0.0, 0.0],
        "other": [0.0, 0.0, 0.0, 0.0, 0.0],
        "abstain": [0.8, 0.5, 0.0, -0.4, -0.8],
    },
    # Left (-1) to right (+1) on tax and spending, a judgement for 2017: Labour further left
    # than in 2024; the SNP, Plaid Cymru and the Greens to its left on spending; the DUP to the
    # Conservatives' right, so that it backs their moves to the right.
    "position": {"centre_left": -0.6, "centre_right": 0.4, "liberal": -0.1, "populist_right": 0.8, "green": -0.8,
                 "scottish_nationalist": -0.7, "welsh_nationalist": -0.7, "northern_ireland": 0.5, "other": 0.0},
    # Sinn Féin's seven members do not take their seats: 643 sit, and 322 is a majority of them.
    "majority": 322,
}


# The estimated groups' national totals in 2017, as shares of the UK's 52.2
# million adults in mid-2017 (models/uk2017/data/population.csv). Remembered, not opened: ONS,
# Adult smoking habits in the UK 2017, 15.1% of adults; ONS, Public sector employment, June
# 2017, 5.44 million; BEIS, Trade union membership 2017, 6.2 million members (23.2% of
# employees). Their shapes by age, income and region stay 2024's. The other groups' totals
# stay 2024's (docs/S43-PLAN.md, S43.7).
ESTIMATED_TOTALS_2017 = {
    "smokers": 0.151,
    "public_sector": 5.44e6 / 52.2e6,
    "trade_unionists": 6.2e6 / 52.2e6,
}


def use_year(year: str) -> None:
    """Write the voters for this year's election (2024 or 2017)."""
    global YEAR, BLOC_LABELS
    YEAR = year
    if year == "2017":
        BLOC_LABELS = list(POLITICS_2017["labels"])
        ASSUMPTIONS.update({k: v for k, v in POLITICS_2017.items() if k != "labels"})
        for key, total in ESTIMATED_TOTALS_2017.items():
            ESTIMATED[key]["total"] = total
        # The referendum's two sides, last in the list so every other group keeps its place.
        for group in REFERENDUM_GROUPS:
            if group not in GROUPS:
                GROUPS.append(group)


# Leave and Remain voters, for the 2017 model only: the share of each voter type's
# adults who voted Leave, and who voted Remain, in the referendum of 23 June 2016. Those who did
# not vote are in neither. The 2017 groups come after the 2024 ones (use_year).
REFERENDUM_GROUPS = [
    ("leave", "Leave voters", "Leave voters", "estimated_member_leave"),
    ("remain", "Remain voters", "Remain voters", "estimated_member_remain"),
]
# The Electoral Commission's results by region (REGIONS' order): votes for Leave and for Remain,
# and turnout. The United Kingdom: Leave 17,410,742 (51.89%), Remain 16,141,241, turnout 72.2%.
# Gibraltar's votes count in the South West's.
REFERENDUM = {
    "leave": [778103, 1966925, 1580937, 1475479, 1755687, 1880367, 1513232, 2567965, 1669711, 854572, 1018322, 349442],
    "remain": [562595, 1699020, 1158298, 1033036, 1207175, 1448616, 2263519, 2391718, 1503019, 772347, 1661191, 440707],
    "turnout": [0.693, 0.700, 0.707, 0.742, 0.720, 0.757, 0.697, 0.768, 0.767, 0.717, 0.672, 0.627],
}
# The shape within a region, from published polls: the Leave share by age band (Lord Ashcroft's
# poll of 12,369 voters on the day: 27% at 18 to 24, 38% at 25 to 34, 52% at 35 to 44, 56% at 45
# to 54, 57% at 55 to 64, 60% at 65 and over, read across to the model's bands) and by household
# income fifth (YouGov's and the British Election Study's tables by income: about 62% Leave in the
# poorest fifth to about 38% in the richest; a judgement read across to fifths). Turnout by age is
# Ipsos MORI's estimate (64% at 18 to 24 rising to 90% at 65 and over), scaled in each region to
# its own turnout. Each region's level is then solved so that its Leave share is the
# Commission's exactly; the shapes hold within it.
REFERENDUM_AGE = [0.27, 0.38, 0.535, 0.567, 0.60]
REFERENDUM_INCOME = [0.62, 0.57, 0.52, 0.46, 0.38]
REFERENDUM_TURNOUT_AGE = [0.64, 0.65, 0.70, 0.78, 0.90]


def referendum_members(voters: list[float]) -> dict[str, list[float]]:
    """The share of each voter type's adults who voted Leave and Remain in 2016."""
    types = voter_types()
    logit = lambda p: math.log(p / (1.0 - p))  # noqa: E731
    age = [logit(p) - logit(0.5) for p in REFERENDUM_AGE]
    income = [logit(p) - logit(0.5) for p in REFERENDUM_INCOME]
    turnout, leave = [0.0] * len(types), [0.0] * len(types)
    for r in range(len(REGIONS)):
        here = [t for t, (region, _, _, _) in enumerate(types) if region == r]
        adults = sum(voters[t] for t in here)
        shape = sum(voters[t] * REFERENDUM_TURNOUT_AGE[types[t][1]] for t in here) / adults
        for t in here:
            turnout[t] = min(REFERENDUM_TURNOUT_AGE[types[t][1]] * REFERENDUM["turnout"][r] / shape, 0.98)
        target = REFERENDUM["leave"][r] / (REFERENDUM["leave"][r] + REFERENDUM["remain"][r])
        low, high = -5.0, 5.0
        for _ in range(100):  # the region's level, by halving
            level = (low + high) / 2.0
            share = (sum(voters[t] * turnout[t] / (1.0 + math.exp(-(level + age[types[t][1]] + income[types[t][2]])))
                         for t in here) / sum(voters[t] * turnout[t] for t in here))
            low, high = (level, high) if share < target else (low, level)
        for t in here:
            leave[t] = 1.0 / (1.0 + math.exp(-((low + high) / 2.0 + age[types[t][1]] + income[types[t][2]])))
    return {"leave": [n * p for n, p in zip(turnout, leave)], "remain": [n * (1.0 - p) for n, p in zip(turnout, leave)]}


def elections_file(year: str | None = None) -> Path:
    """The election the intercepts are fitted to (and the seats projected from)."""
    year = year or YEAR
    tree = "uk" if year == "2024" else "uk2017"
    return ROOT / "models" / tree / "data" / "elections" / f"ge{year}.csv"


def voter_types() -> list[tuple[int, int, int, int]]:
    """(region, age band, income quintile, in work) for each voter type, in order."""
    return [(r, a, q, w) for r in range(len(REGIONS)) for a in range(len(AGES)) for q in range(5) for w in range(2)]


def age_band(age: int) -> int:
    return next((k for k, (_, _, lo, hi) in enumerate(AGES) if lo <= age <= hi), 0)


def base_voters(households: Path) -> list[float]:
    """Adults aged 18 and over by voter type, from the households and their weights."""
    voters = [0.0] * len(voter_types())
    with open(households, newline="", encoding="utf-8") as handle:
        for r in csv.DictReader(handle):
            w = int(r["weight"])
            quintile = (int(r["income_decile"]) - 1) // 2
            for i in range(1, ADULTS + 1):
                age = int(r[f"age{i}"])
                if int(r["adults"]) >= i and age >= 18:
                    work = 1 if float(r[f"earnings{i}"]) > 0 else 0
                    voters[((int(r["region_code"]) * 5 + age_band(age)) * 5 + quintile) * 2 + work] += w
    return voters


def election_targets() -> list[list[float]]:
    """Each region's 2024 shares of its electorate: each bloc, then not voting."""
    votes = [[0] * len(BLOCS) for _ in REGIONS]
    electorate, valid = [0] * len(REGIONS), [0] * len(REGIONS)
    with open(elections_file(), newline="", encoding="utf-8") as handle:
        for s in csv.DictReader(handle):
            r = REGIONS.index(s["region"])
            electorate[r] += int(s["electorate"])
            valid[r] += int(s["valid_votes"])
            for b, bloc in enumerate(BLOCS):
                votes[r][b] += int(s[bloc])
    return [[v / electorate[r] for v in votes[r]] + [1 - valid[r] / electorate[r]] for r in range(len(REGIONS))]


def fit(voters: list[float], targets: list[list[float]], preset: str = "central") -> tuple[list[list[float]], float]:
    """Regional intercepts by iterative scaling, so that each region's predicted shares of
    its adults equal its targets under a preset's time-in-office effect. Options with no
    votes in a region get -30 (a share of about 1e-13). Returns the intercepts and the
    largest error left."""
    a = ASSUMPTIONS
    gov = [1.0 if b in a["governing"] else 0.0 for b in OPTIONS]
    # The fundamentals in the base month (the months in office they count, FITTED).
    base = a["tenure_effect"][preset] * a.get("months_fitted", a["months_in_office"]) / 12
    types = voter_types()
    alpha = [[(math.log(t) if t > 0 else -30.0) for t in targets[r]] for r in range(len(REGIONS))]
    worst = 1.0
    for _ in range(500):
        predicted = [[0.0] * len(OPTIONS) for _ in REGIONS]
        total = [0.0] * len(REGIONS)
        for (r, ag, _, _), n in zip(types, voters):
            u = [alpha[r][o] + a["age_effect"][opt][ag] + gov[o] * base for o, opt in enumerate(OPTIONS)]
            e = [math.exp(x) for x in u]
            s = sum(e)
            for o in range(len(OPTIONS)):
                predicted[r][o] += n * e[o] / s
            total[r] += n
        worst = 0.0
        for r in range(len(REGIONS)):
            for o in range(len(OPTIONS)):
                if targets[r][o] > 0:
                    share = predicted[r][o] / total[r]
                    worst = max(worst, abs(share - targets[r][o]))
                    alpha[r][o] += math.log(targets[r][o] / share)
            shift = alpha[r][-1]  # not voting is the reference
            alpha[r] = [x - shift if x > -29 else -30.0 for x in alpha[r]]
        if worst < 1e-12:
            break
    return alpha, worst


def segment_members(voters: list[float], rounds: int = 200) -> dict[str, list[float]]:
    """The six belief groups' membership by voter type, from More in Common's
    seven segments (tools/uk/segments.toml). Each segment's share of a voter type starts as its
    published size times its profile by age band, income fifth and region; the shares are then
    raked so that they add to one in every voter type and each segment's national share is its
    published size. A group is its stated mix of segments; patriots then follow YouGov's age
    gradient, scaled back to the mix's national share. Capped at 0.98."""
    table = tomllib.loads((HERE / "segments.toml").read_text(encoding="utf-8"))
    segs, types = table["segments"], voter_types()
    total = sum(voters)
    share = {k: [v["size"] * v["age"][a] * v["quintile"][q] * v["region"][r] for r, a, q, _ in types]
             for k, v in segs.items()}
    for _ in range(rounds):  # raking: rows (voter types) add to one, columns to the sizes
        for t in range(len(types)):
            row = sum(share[k][t] for k in segs)
            for k in segs:
                share[k][t] /= row
        for k, v in segs.items():
            scale = v["size"] * total / sum(n * x for n, x in zip(voters, share[k]))
            share[k] = [x * scale for x in share[k]]
    out = {}
    for group, mix in table["groups"].items():
        member = [sum(w * share[k][t] for k, w in mix.items() if k in segs) for t in range(len(types))]
        if "age" in mix:
            target = sum(n * m for n, m in zip(voters, member))
            member = [m * mix["age"][a] for m, (_, a, _, _) in zip(member, types)]
            scale = target / sum(n * m for n, m in zip(voters, member))
            member = [m * scale for m in member]
        out[group] = [min(m, 0.98) for m in member]
    return out


def segment_shares() -> dict[str, float]:
    """Each belief group's national share by the mapping's arithmetic: the sum of its segments'
    published sizes times their stated weights."""
    table = tomllib.loads((HERE / "segments.toml").read_text(encoding="utf-8"))
    return {g: sum(w * table["segments"][k]["size"] for k, w in mix.items() if k in table["segments"])
            for g, mix in table["groups"].items()}


def estimated_members(voters: list[float]) -> dict[str, list[float]]:
    """Each estimated group's share of each voter type's adults (ESTIMATED)."""
    types = voter_types()
    out = {}
    for key, table in ESTIMATED.items():
        raw = [table.get("age", [1.0] * 5)[a] * table.get("quintile", [1.0] * 5)[q] * table.get("work", [1.0, 1.0])[w]
               for _, a, q, w in types]
        total = table.get("total", sum(n * s for n, s in zip(voters, raw)) / sum(voters))
        if "region" in table:  # Each region's mean in proportion to its published share
            mean = [sum(n * s for (r, _, _, _), n, s in zip(types, voters, raw) if r == k)
                    / sum(n for (r, _, _, _), n in zip(types, voters) if r == k) for k in range(len(REGIONS))]
            raw = [s * table["region"][r] / mean[r] if mean[r] > 0 else 0.0 for (r, _, _, _), s in zip(types, raw)]
        scale = total * sum(voters) / sum(n * s for n, s in zip(voters, raw)) if "total" in table or "region" in table \
            else 1.0
        out[key] = [min(s * scale, 0.98) for s in raw]
    out.update(segment_members(voters))
    out["renters"] = [1.0 - s for s in out["home_owners"]]
    out["town"] = [1.0 - s for s in out["countryside"]]
    if YEAR == "2017":  # The referendum's two sides
        out.update(referendum_members(voters))
    return out


def write(out_dir: Path, households: Path, year: str = "2024") -> tuple[str, float]:
    """Writes out_dir/politics/ and returns the text of politics.toml and the fit."""
    use_year(year)
    folder = out_dir / "politics"
    folder.mkdir(parents=True, exist_ok=True)
    voters = base_voters(households)
    fitted = {p: fit(voters, election_targets(), p) for p in ("low", "central", "high")}
    worst = max(w for _, w in fitted.values())

    def table(name: str, header: str, lines: list[str]) -> None:
        (folder / name).write_text(header + "\n" + "\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    table("voter_types.csv", "voter_type,region,voter_age,quintile,in_work",
          [f"{t},{r},{a},{q},{w}" for t, (r, a, q, w) in enumerate(voter_types())])
    table("intercepts.csv", "region,option,low,central,high",
          [f"{REGIONS[r]},{o}," + ",".join(repr(fitted[p][0][r][k]) for p in ("low", "central", "high"))
           for r in range(len(REGIONS)) for k, o in enumerate(OPTIONS)])
    table("age_effects.csv", "voter_age,option,value",
          [f"{AGES[g][0]},{o},{ASSUMPTIONS['age_effect'][o][g]!r}" for g in range(len(AGES)) for o in OPTIONS])
    estimated = estimated_members(voters)
    keys = [g[0] for g in GROUPS if g[0] in estimated]
    table("estimated_groups.csv", "voter_type," + ",".join(keys),
          [f"{t}," + ",".join(repr(estimated[k][t]) for k in keys) for t in range(len(voters))])
    table("voter_ages.csv", "age,value", [f"{age},{age_band(age)}" for age in range(91)])
    table("quintiles.csv", "decile,value", [f"{d},{(d - 1) // 2}" for d in range(1, 11)])
    table("governing.csv", "bloc,value", [f"{b},{str(b in ASSUMPTIONS['governing']).lower()}" for b in BLOCS])
    table("positions.csv", "bloc,value", [f"{b},{ASSUMPTIONS['position'][b]!r}" for b in BLOCS])
    table("drift.csv", "group,months,low,high",
          [f"{MEMBER.get(g[0], g[0])}," + ",".join(repr(x) for x in DRIFT.get(g[0], ("", 1.0, 1.0, 1.0))[1:])
           for g in GROUPS])
    if YEAR == "2017":  # The issues by the state of the country (tools/uk/issues.py)
        table("issue_weights.csv", "voter_type,issue,value",
              issues.weights(voter_types(), voters, estimated, ASSUMPTIONS["unemployment_effect"]["central"]))
        table("issue_terms.csv", "issue,direction,span", issues.terms())
        # The National Taboos' extra weight on their issues (tools/uk/taboo.py).
        table("taboo_weights.csv", "voter_type,issue,value", issues.taboo_weights(voter_types(), estimated))
    else:
        table("issue_weights.csv", "voter_age,issue,value",
              [f"{AGES[g][0]},{i},{w[g]!r}" for g in range(len(AGES)) for i, w in ASSUMPTIONS["issue_weight"].items()])
    with open(ROOT / "models" / ("uk" if YEAR == "2024" else "uk2017") / "data" / "labour_regions.csv", newline="",
              encoding="utf-8") as handle:
        labour = {r["region"]: (int(r["employed"]), int(r["unemployed"])) for r in csv.DictReader(handle)}
    national = sum(u for _, u in labour.values()) / sum(e + u for e, u in labour.values())
    table("regional_unemployment.csv", "region,value",
          [f"{r},{labour[r][1] / sum(labour[r]) / national!r}" for r in REGIONS])
    seats = constituencies()
    if YEAR == "2017":
        # The House the game opens on is 2015's; Sinn Féin's seats are not taken.
        opening = {c["code"]: c for c in constituencies(elections_file("2015"))}
        table("constituencies.csv", "constituency,region,winner,sinn_fein",
              [f"{c['code']},{REGIONS.index(c['region'])},{BLOCS.index(opening[c['code']]['winner'])},{c['sinn_fein']}"
               for c in seats])
    else:
        table("constituencies.csv", "constituency,region,winner",
              [f"{c['code']},{REGIONS.index(c['region'])},{BLOCS.index(c['winner'])}" for c in seats])
    table("seat_shares.csv", "constituency,bloc,value",
          [f"{c['code']},{b},{c['shares'][k]!r}" for c in seats for k, b in enumerate(BLOCS)])
    regional = election_targets()
    table("regional_shares.csv", "region,bloc,value",
          [f"{REGIONS[r]},{b},{regional[r][k] / (1 - regional[r][-1])!r}" for r in range(len(REGIONS))
           for k, b in enumerate(BLOCS)])
    won = [sum(1 for c in seats if c["winner"] == b) for b in BLOCS]
    if YEAR == "2017":
        won = [sum(1 for c in opening.values() if c["winner"] == b and not c["sinn_fein_won"]) for b in BLOCS]
    table("seats.csv", "bloc,value", [f"{b},{n}" for b, n in zip(BLOCS, won)])
    text = rules(seats)
    return (issues.edit_2017(for_2017(text)) if YEAR == "2017" else text), worst


def constituencies(path: Path | None = None) -> list[dict]:
    """The 650 seats in 2024: code, name, region, each bloc's share of the valid votes (the
    "other" bloc by its best-placed candidate, as first past the post counts) and winner.
    In 2015 and 2017, also whether the best other candidate stood for Sinn Féin."""
    out = []
    with open(path or elections_file(), newline="", encoding="utf-8") as handle:
        for s in csv.DictReader(handle):
            valid = int(s["valid_votes"])
            votes = [int(s[b]) for b in BLOCS[:-1]] + [int(s["other_best"])]
            seat = {"code": s["code"], "name": s["name"], "region": s["region"], "winner": s["winner"],
                    "shares": [v / valid for v in votes]}
            if "sinn_fein" in s:
                seat["sinn_fein"] = int(s["sinn_fein"])
                seat["sinn_fein_won"] = s["winner"] == "other" and s["sinn_fein"] == "1"
            out.append(seat)
    return out


def groups() -> str:
    """The interest groups, their share of the electorate, their approval of the
    government and its drivers, and the same groups and support for each household."""
    out = f'''
# ---- stage S13.4: interest groups (models/uk/politics/README.md, Groups)

[dim.group]
members = [{", ".join(f'"{MEMBER.get(g[0], g[0])}"' for g in GROUPS)}]
labels = [{", ".join(f'"{g[1]}"' for g in GROUPS)}]
'''
    for key, (slots, cond) in HOUSEHOLD_GROUPS.items():
        terms = " + ".join(f"wsum_by(household, select({cond.format(i=i)}, adult_voter{i}, 0), voter_type, voter_type_of{i})"
                           for i in slots)
        out += f'''
[var.voters_{key}]
doc = "Adults aged 18 and over in the group '{key}', by voter type, from the households"
type = "int"
unit = "person"
phase = "politics"
dims = ["voter_type"]
expr = "{terms}"
'''
    for key, _, _, cond in GROUPS:
        if cond == f"estimated_member_{key}":
            out += f'''
[param.estimated_member_{key}]
# Stage S13.5; the sources are in models/uk/POLICIES.md, Groups.
doc = "The share of each voter type's adults in the group '{key}', an estimate from published shares by income quintile and age band"
type = "real"
unit = "1"
dims = ["voter_type"]
data = "politics/estimated_groups.csv"
column = "{key}"
'''
    member = "0.0"
    index = {g[0]: k for k, g in enumerate(GROUPS)}

    def drifted(key: str) -> str:
        # The first-month membership times the group's drift, at most 98%. In the first
        # month the drift is exactly 1, so the membership is the estimate to the last bit.
        return f"min(estimated_member_{key} * group_drift[group: {index[key]}], 0.98)"
    for k in reversed(range(len(GROUPS))):
        key, _, _, cond = GROUPS[k]
        here = (f"safe_div(1.0 * voters_{key}, 1.0 * voters, 0.0)" if cond is None else cond
                if cond.startswith("estimated_member_") else f"select({cond}, 1.0, 0.0)")
        if key in DRIFT:
            here = drifted(key)
        elif key == "renters":  # Renters are the adults who do not own their home
            here = f"1.0 - {drifted('home_owners')}"
        member = here if k == len(GROUPS) - 1 else f"select(coord(group) == {k}, {here}, {member})"
    targets = "1.0"
    for key in reversed(list(DRIFT)):
        targets = f"select(coord(group) == {index[key]}, {DRIFT[key][0]}, {targets})"
    out += f'''
[var.group_member]
# Stage S13.5.
doc = "The share of each voter type's adults in each group: 1 or 0 by the type's region, age band, income quintile and work; from the households for parents, lone parents and the self-employed; estimated for motorists, home owners, renters, drinkers and smokers"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type", "group"]
expr = "{member}"

[var.governing_choice]
doc = "Share of each voter type choosing a governing bloc"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "sum(select(governing, choice[option: coord(bloc)], 0.0), bloc)"

[var.group_voters]
type = "real"
unit = "person"
phase = "politics"
dims = ["group"]
expr = "sum(voters * group_member, voter_type)"

[var.group_share]
label = "Share of voters, by group"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
expr = "group_voters / sum(voters, voter_type)"

# ---- stage S30: a slow drift (models/uk/politics/README.md, "A slow drift").
# A few groups grow or shrink with policy, each toward a target within its limits. A group that
# has grown counts for more: it has more members, and the reactions that divide by a group's
# share divide by its share without the drift.

[param.drift_months]
doc = "Months a drifting group takes to go about two thirds of the way to its target (a judgement; 1 where it follows a figure of the model that already moves slowly)"
type = "real"
unit = "1"
dims = ["group"]
data = "politics/drift.csv"
column = "months"

[param.drift_low]
label = "Smallest a group can become"
doc = "The least a drifting group can shrink to, against its first-month size (a judgement); 1 for a group that does not drift"
type = "real"
unit = "1"
dims = ["group"]
data = "politics/drift.csv"
column = "low"

[param.drift_high]
label = "Largest a group can become"
doc = "The most a drifting group can grow to, against its first-month size (a judgement); 1 for a group that does not drift"
type = "real"
unit = "1"
dims = ["group"]
data = "politics/drift.csv"
column = "high"

[state.public_employment_at_start]
doc = "Public sector employment in the first month (-1 until it is known)"
type = "real"
unit = "person"
phase = "politics"
initial = -1.0
next = "select(public_employment_at_start < 0.0, public_employment, public_employment_at_start)"

[var.drift_target]
label = "Where each group is heading"
doc = "The size each group moves toward, against its first month. Smokers follow smoking, public sector workers public jobs, trade unionists union law, home owners planning, socialists and capitalists the stance on the state"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
expr = "max(drift_low, min(drift_high, {targets}))"

[state.group_drift]
label = "Size of each group against the first month"
doc = "Each group's size against its first month: 1 at the start and for the groups that do not drift"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
initial = 1.0
next = "group_drift + (drift_target - group_drift) / drift_months"

[var.group_undrifted_share]
label = "Share of voters without the drift, by group"
doc = "Each group's share of voters as it would be had it not drifted: the reactions that weigh a group by its share divide by this, so a group that has grown counts for more"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
expr = "group_share / group_drift"

[var.group_approval]
label = "Approval of the government, by group"
doc = "The share of the group's likely voters (those who would vote) who would vote for a governing party"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
expr = "sum(voters * group_member * governing_choice, voter_type) / sum(voters * group_member * (1.0 - choice[option: abstain]), voter_type)"
'''
    fitted = ASSUMPTIONS.get("months_fitted", ASSUMPTIONS["months_in_office"])
    tenure = f"vote_tenure_effect * {fitted} / 12.0"
    # Each cause of your party's approval in points of its share, honestly: the term
    # times how fast your share moves with it, voter type by voter type, at the shares now (the
    # derivative of the logit: a term on every governing party moves your share by
    # p (g - G) and the share not voting by -a G, a term on yours alone by p (1 - p) and -a p,
    # where p is your party's share of the type, G the governing parties', a the share not voting
    # and g whether yours governs), over the likely voters. The causes add up, near enough, to
    # how far your approval stands from the first month's.
    out += '''
[var.own_likely_voters]
# Stage S37.
doc = "The adults who would vote, over whom your party's approval is taken"
type = "real"
unit = "person"
phase = "politics"
expr = "sum(voters * (1.0 - choice[option: abstain]), voter_type)"

[var.own_slope_government]
# Stage S37.
doc = "How much your party's approval moves for one unit of utility for every governing party, by voter type: its part of the whole"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "voters * (choice[option: centre_left] * (select(governing[bloc: centre_left], 1.0, 0.0) - governing_choice) - own_support * choice[option: abstain] * governing_choice) / own_likely_voters"

[var.own_slope_own]
# Stage S37.
doc = "How much your party's approval moves for one unit of utility for your party alone, by voter type: its part of the whole"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "voters * choice[option: centre_left] * (1.0 - choice[option: centre_left] - own_support * choice[option: abstain]) / own_likely_voters"
'''
    for key, words, term, whose in APPROVAL_PARTS:
        term = term.format(tenure=tenure, months=fitted)
        out += f'''
[var.approval_part_{key}]
label = "{words}"
# Stage S37.
doc = "What this term of the vote does to your party's approval now, against the first month: a share of likely voters"
type = "real"
unit = "1"
phase = "politics"
expr = "sum(({term}) * own_slope_{whose}, voter_type)"
'''
    for key, words, term in DRIVERS:
        if term is None:
            expr = f"fundamentals - {tenure}"
            note = "Less the base month's time in office, which the intercepts were fitted with."
            doc = "Inflation since the last election and time in office, the same for every group, against the first month"
        else:
            expr = f"sum(voters * group_member * {term}, voter_type) / group_voters"
            note = "The group's mean, weighted by adults, of this term of the governing blocs' utility."
            doc = "What this does to the group's approval of the government, on average over its adults"
        out += f'''
[var.group_driver_{key}]
label = "{words[0].upper()}{words[1:]}"
# {note}
doc = "{doc}"
type = "real"
unit = "1"
phase = "politics"
dims = ["group"]
expr = "{expr}"
'''
    for k, (key, _, words, _) in enumerate(GROUPS):
        out += f'''
[var.approval_{key}]
label = "Approval: {words}"
type = "real"
unit = "1"
phase = "politics"
expr = "group_approval[group: {k}]"

[var.share_{key}]
label = "Share of voters: {words}"
type = "real"
unit = "1"
phase = "politics"
expr = "group_share[group: {k}]"
'''
    # Each household: which groups its adults are in, and their support (every adult is 18 or over).
    voter = "age{i} >= 18"
    out += f'''
[var.household_support]
label = "Support for the government in the household"
# Their voter type's share choosing a governing bloc.
doc = "The mean, over the household's adults aged 18 and over, of the share of voters like them choosing a governing party"
type = "real"
unit = "1"
phase = "politics"
entity = "household"
expr = "safe_div({" + ".join(f"select({voter.format(i=i)}, governing_choice[voter_type: voter_type_of{i}], 0.0)" for i in range(1, ADULTS + 1))}, 1.0 * adults, 0.0)"
'''
    for key, label, _, _ in GROUPS:
        if key not in HOUSEHOLD_FLAGS:  # an estimated group: only a share by voter type
            continue
        flag = HOUSEHOLD_FLAGS[key]
        inner = "the " + label[4:] if label.startswith("The ") else label  # One "the", in lower case
        expr = " or ".join(f"({flag.format(i=i)})" for i in range(1, ADULTS + 1)) if "{i}" in flag else flag
        out += f'''
[var.household_in_{key}]
label = "In the group: {inner}"
type = "bool"
unit = "1"
phase = "politics"
entity = "household"
expr = "{expr}"
'''
    return out


def rules(seats: list[dict]) -> str:
    a = ASSUMPTIONS
    groups_section = groups()

    def slots(term: str) -> str:
        return " + ".join(f"wsum_by(household, {term.format(i=i)}, voter_type, voter_type_of{i})"
                          for i in range(1, ADULTS + 1))
    adult = "adult_voter{i}"
    # Each adult's voter type and count, once per household, for the sums
    # over voter types to read.
    slot_vars = "\n".join(f"""[var.voter_type_of{i}]
doc = "The voter type of the household's adult {i}: region, age band, income quintile and work"
type = "int"
unit = "1"
phase = "politics"
entity = "household"
expr = "((region_code * 5 + voter_age_of[age: max(age{i}, 0)]) * 5 + quintile_of[decile: income_decile]) * 2 + select(earnings{i} > 0, 1, 0)"

[var.adult_voter{i}]
doc = "1 if the household's adult {i} is there and 18 or over, a person, else 0"
type = "int"
unit = "person/household"
phase = "politics"
entity = "household"
expr = "select(adults >= {i} and age{i} >= 18, person_each, 0)"
""" for i in range(1, ADULTS + 1))
    options = ", ".join(f'"{o}"' for o in OPTIONS)
    option_labels = ", ".join(f'"{x}"' for x in BLOC_LABELS + ["Would not vote"])
    blocs = ", ".join(f'"{b}"' for b in BLOCS)
    bloc_labels = ", ".join(f'"{x}"' for x in BLOC_LABELS)
    ages = ", ".join(f'"{g[0]}"' for g in AGES)
    issues = ", ".join(f'"{i}"' for i in ASSUMPTIONS["issue_weight"])
    scale_low, scale_central, scale_high = (ASSUMPTIONS["issue_scale"][k] for k in ("low", "central", "high"))
    codes = ", ".join(f'"{c["code"]}"' for c in seats)
    names = ", ".join('"' + c["name"].replace('"', "'") + '"' for c in seats)
    age_labels = ", ".join(f'"{g[1]}"' for g in AGES)
    return f'''# The UK's voters (stage S5.2). GENERATED by tools/uk/voters.py; do not edit.
# Who votes for which bloc: the households' adults aged 18 and over in 600 voter types,
# with a multinomial logit over nine blocs and not voting (models/uk/politics/README.md).

# Stage S5.4: changes to levers with a leaning are bills, voted on by these seats.
[legislature]
seats = "seats"
governing = "governing"
position = "bloc_position"
# Stage S12.4: bills cost political capital (capital.toml).
capital = "political_capital"
spent = "capital_spent"
bill_cost = "capital_bill"
swing_cost = "capital_swing"

[dim.option]
members = [{options}]
labels = [{option_labels}]

[dim.bloc]
doc = "The blocs: the first nine options"
members = [{blocs}]
labels = [{bloc_labels}]

[dim.voter_age]
members = [{ages}]
labels = [{age_labels}]

[dim.voter_type]
# The types are listed in politics/voter_types.csv.
doc = "Region by age band by household income quintile by in work"
range = [0, 599]

[param.voter_age_of]
type = "int"
unit = "1"
dims = ["age"]
data = "politics/voter_ages.csv"

[param.quintile_of]
type = "int"
unit = "1"
dims = ["decile"]
data = "politics/quintiles.csv"

[param.type_region]
type = "int"
unit = "1"
dims = ["voter_type"]
data = "politics/voter_types.csv"
column = "region"

[param.type_age]
type = "int"
unit = "1"
dims = ["voter_type"]
data = "politics/voter_types.csv"
column = "voter_age"

[param.type_quintile]
doc = "Each voter type's household income quintile, 0 for the poorest fifth"
type = "int"
unit = "1"
dims = ["voter_type"]
data = "politics/voter_types.csv"
column = "quintile"

[param.type_in_work]
doc = "1 for voter types in work, 0 for the rest"
type = "int"
unit = "1"
dims = ["voter_type"]
data = "politics/voter_types.csv"
column = "in_work"

[param.option_intercept]
doc = "Fitted, preset by preset, so that the base month reproduces the 2024 general election in every region"
type = "real"
unit = "1"
dims = ["region", "option"]
data = "politics/intercepts.csv"
columns = {{ low = "low", central = "central", high = "high" }}

[param.option_age_effect]
doc = "Assumed: turnout rises with age; the young lean centre-left and green, the old centre-right and populist right"
type = "real"
unit = "1"
dims = ["voter_age", "option"]
data = "politics/age_effects.csv"

[param.vote_income_effect]
doc = "On the governing blocs' utility, per unit of proportional change in a voter type's real household income"
type = "real"
unit = "1"
low = {a["income_effect"]["low"]!r}
central = {a["income_effect"]["central"]!r}
high = {a["income_effect"]["high"]!r}

[param.vote_unemployment_effect]
doc = "On the governing blocs' utility, per unit of unemployment rate above its level at the last election"
type = "real"
unit = "1"
low = {a["unemployment_effect"]["low"]!r}
central = {a["unemployment_effect"]["central"]!r}
high = {a["unemployment_effect"]["high"]!r}

[param.vote_inflation_effect]
doc = "On the governing blocs' utility, per unit of annual inflation above its level at the last election"
type = "real"
unit = "1"
low = {a["inflation_effect"]["low"]!r}
central = {a["inflation_effect"]["central"]!r}
high = {a["inflation_effect"]["high"]!r}

[param.vote_tenure_effect]
doc = "On the governing blocs' utility, per year in office"
type = "real"
unit = "1"
low = {a["tenure_effect"]["low"]!r}
central = {a["tenure_effect"]["central"]!r}
high = {a["tenure_effect"]["high"]!r}

# Stage S13.7: a scenario's own judgement of how fast its government wears, on top of the
# time in office above: per year in office beyond the six months the government had held
# office in the base month (and, after a change of government, beyond its first six), so the
# base month and the fitted intercepts do not move. Nothing in the model itself; the 2025
# scenario sets it (models/uk/scenarios/2025.toml, [params]).
[param.vote_wear_effect]
# Stage S13.7.
doc = "More on the governing blocs' utility per year in office beyond the first six months, set by a scenario"
type = "real"
unit = "1"
value = 0.0

[state.governing]
label = "In government"
type = "bool"
unit = "1"
phase = "politics"
dims = ["bloc"]
initial = {{ data = "politics/governing.csv" }}
next = "select(election_now, would_govern, governing)"

[state.months_in_office]
label = "Months the government has held office"
type = "int"
unit = "1"
phase = "politics"
initial = {a["months_in_office"]}
next = "select(election_now and government_changes, 1, months_in_office + 1)"

[state.inflation_at_election]
doc = "Inflation at the last election; the base month's stands in for July 2024's (-1 until it is known)"
type = "real"
unit = "1"
phase = "politics"
initial = -1.0
next = "select(inflation_at_election < -0.5 or election_now, consumer_inflation_annual, inflation_at_election)"

# ---- each household's change in real income, the pocketbook

[var.real_net_income]
# Stage S14.5; the mortgages are in finances.toml.
doc = "Net income less the change in mortgage payments since the first month, at consumer prices"
type = "real"
unit = "GBP/month/household"
phase = "politics"
entity = "household"
expr = "(net_income - mortgage_cost_change) / consumer_price_index"

[state.income_memory]
doc = "Real net income, averaged over about a year (exponentially); 0 until the first month"
type = "real"
unit = "GBP/month/household"
phase = "politics"
entity = "household"
initial = 0.0
next = "select(income_memory > 0.0, income_memory + (real_net_income - income_memory) / 12.0, real_net_income)"

# Stage S13.7: voters remember their incomes at the last election as well as over the past
# year, as they do jobs, prices and services, so a tax rise early in a term still counts a
# little on polling day and a late giveaway is not all that matters (docs/S13-BALANCE.md).

[state.income_at_election]
doc = "Real net income at the last general election; the base month's stands in for July 2024's (0 until it is known)"
type = "real"
unit = "GBP/month/household"
phase = "politics"
entity = "household"
initial = 0.0
next = "select(income_at_election <= 0.0 or election_now, real_net_income, income_at_election)"

[param.income_election_share]
# Stage S13.7.
doc = "The share of the income term that compares real net income with the last election rather than with the past year (a judgement)"
type = "real"
unit = "1"
value = 0.5

[var.income_change]
label = "Change in real net income, on the past year and the last election"
doc = "Real net income against its average over about a year and, half and half, against its level at the last election"
type = "real"
unit = "1"
phase = "politics"
entity = "household"
expr = "(1.0 - income_election_share) * select(income_memory > 0.0 and real_net_income > 0.0, real_net_income / income_memory - 1.0, 0.0) + income_election_share * select(income_at_election > 0.0 and real_net_income > 0.0, real_net_income / income_at_election - 1.0, 0.0)"

# ---- voter types

{slot_vars}
[var.voters]
label = "Adults aged 18 and over, by kind of voter"
type = "int"
unit = "person"
phase = "politics"
dims = ["voter_type"]
expr = "{slots(adult)}"

[var.voter_income_change]
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "safe_div({slots("income_change * " + adult)}, voters, 0.0)"

[var.fundamentals]
label = "Inflation and time in office, on approval of the government"
type = "real"
unit = "1"
plain = true
phase = "politics"
expr = "select(inflation_at_election < -0.5, 0.0, vote_inflation_effect * (consumer_inflation_annual - inflation_at_election)) + vote_tenure_effect * months_in_office / 12.0 + vote_wear_effect * max(months_in_office - {a.get("months_fitted", a["months_in_office"])}, 0) / 12.0"

# ---- unemployment by region (stage S6.2): the national rate times the region's relative
# rate in the Annual Population Survey of 2024; voters weigh their own region's.

[param.regional_unemployment_ratio]
doc = "Each region's unemployment rate against the UK's, Annual Population Survey, 2024"
type = "real"
unit = "1"
dims = ["region"]
data = "politics/regional_unemployment.csv"

[var.regional_unemployment]
label = "Unemployment rate by region"
type = "real"
unit = "1"
phase = "politics"
dims = ["region"]
expr = "unemployment_rate * regional_unemployment_ratio"

[state.regional_unemployment_at_election]
doc = "Unemployment by region at the last election; the base month's stands in for July 2024's (-1 until it is known)"
type = "real"
unit = "1"
phase = "politics"
dims = ["region"]
initial = -1.0
next = "select(regional_unemployment_at_election < 0.0 or election_now, regional_unemployment, regional_unemployment_at_election)"

# ---- stage S8.3: the issues voters weigh beyond the economy

[dim.issue]
members = [{issues}]
labels = ["Health", "Education", "Policing", "The environment"]

# Stage S11.3: how voters take a change in an issue since the last election, a judgement
# (docs/S11-PLAN.md). A fall counts half as much again as a rise; a rise counts in full up
# to a fifth, and half beyond; level beyond a doubling or a halving. Voters punish what got
# worse more than they reward what got better.
[table.issue_reaction]
kind = "curve"
x_unit = "1"
unit = "1"
points = [{{ x = -1.0, y = -1.5 }}, {{ x = 0.0, y = 0.0 }}, {{ x = 0.2, y = 0.2 }}, {{ x = 1.0, y = 0.6 }}]

[param.issue_weight]
doc = "How much each age band weighs each issue: utility for the government per unit of change since the last election (a judgement)"
type = "real"
unit = "1"
dims = ["voter_age", "issue"]
data = "politics/issue_weights.csv"

[param.issue_weight_scale]
doc = "How much the issues count at all, against the central judgement"
type = "real"
unit = "1"
low = {scale_low!r}
central = {scale_central!r}
high = {scale_high!r}

[var.issue_measure]
label = "The issues, by measure"
# Policing over crime since stage S13.5.
doc = "Where each issue stands, 1 as at the start: the health, education and policing service levels (policing also over the policies' effect on crime), and the path to net zero over actual emissions"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
expr = "select(coord(issue) == 0, service_level[function: 0], select(coord(issue) == 1, service_level[function: 1], select(coord(issue) == 2, service_level[function: 3] / crime_policy_level, net_zero_path / emissions)))"

[state.issue_at_election]
doc = "Each issue's measure at the last election; the base month's stands in for July 2024's (-1 until it is known)"
type = "real"
unit = "1"
phase = "politics"
dims = ["issue"]
initial = -1.0
next = "select(issue_at_election < 0.0 or election_now, issue_measure, issue_at_election)"

[var.government_standing]
label = "Answers to questions and policies, on the government's standing"
# Answers since stage S9.2; policies (policy_standing) since stage S13.5.
doc = "What the government's answers to the questions put to it, and its policies, add to or take from its standing with each kind of voter; nothing until an answer or a policy that changes it is in force"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "0.0 * type_age + policy_standing + finances_standing + belief_standing"

[var.voter_jobs]
# Stage S13.4.
doc = "Unemployment in the voter type's region against its level at the last election, on the government's utility: a driver of approval"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "select(regional_unemployment_at_election[region: type_region] < 0.0, 0.0, vote_unemployment_effect * (regional_unemployment[region: type_region] - regional_unemployment_at_election[region: type_region]))"

[var.voter_services]
# Stage S13.4.
doc = "The issues the voter type weighs, services and the climate, against the last election, on the government's utility: a driver of approval"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "issue_weight_scale * sum(select(issue_at_election < 0.0, 0.0, issue_weight[voter_age: type_age] * curve(issue_measure - issue_at_election, issue_reaction)), issue)"

# ---- stage S13.8: the public finances. Voters weigh borrowing, as a share of output and
# smoothed over about a year (finances.toml), against its level at the last election, as they
# weigh prices and jobs; a rise counts more and more the further it goes, a fall less (a
# judgement). Pensioners, home owners and high incomes weigh it most. Nil unless a scenario
# sets vote_finances_effect (the 2025 scenario's [params]).

[state.borrowing_at_election]
doc = "Smoothed borrowing as a share of GDP at the last election; the base month's stands in for July 2024's (-1 until it is known)"
type = "real"
unit = "1"
phase = "politics"
initial = -1.0
next = "select(borrowing_at_election < -0.5, borrowing_to_gdp, select(election_now, borrowing_smoothed, borrowing_at_election))"

[param.vote_finances_effect]
doc = "How much the public finances count at all on the governing blocs' utility: 1 is the curve finances_reaction as it stands (nil in the model; a scenario's judgement)"
type = "real"
unit = "1"
value = 0.0

# Stage S37: the curve has no end, so a long course of borrowing went on costing more without
# limit (about -1.1 by the fourth year of one played course); no kind of voter now marks the
# government down for it by more than this.
[param.vote_finances_most]
doc = "The most the public finances can take from the governing blocs' utility with any kind of voter while borrowing has risen by no more than vote_finances_from (a judgement: what a rise of two points of output costs a voter who weighs it as much as most do)"
type = "real"
unit = "1"
value = 0.4

# Stage S40: the owner wanted borrowing able to sink a government, as it can in life. Up to
# vote_finances_from the limit is vote_finances_most, as before; past it the limit deepens in a
# straight line to vote_finances_worst at vote_finances_reckless, and stays there.
[param.vote_finances_from]
doc = "The rise in smoothed borrowing since the election, as a share of output, past which the limit on what it costs deepens"
type = "real"
unit = "1"
value = 0.02

[param.vote_finances_reckless]
doc = "The rise in smoothed borrowing since the election, as a share of output, at which the limit reaches vote_finances_worst"
type = "real"
unit = "1"
value = 0.05

[param.vote_finances_worst]
doc = "The most the public finances can take from the governing blocs' utility with any kind of voter, at reckless borrowing (a judgement: enough to sink a government)"
type = "real"
unit = "1"
value = {FINANCES_WORST}

# Utility for the government against the rise in smoothed borrowing since the last election,
# in shares of output: 0.1 times the square of the rise in points, so half a point costs
# 0.025, a point 0.1, one and a half 0.225 (as before), two 0.4 and three 0.9, steepening
# smoothly (stage S14.5: S13.8's curve had a kink between 0.9 and 1.2 points, where lenders then
# refused the gilts); a fall of three points earns about a seventh of what a rise of three costs.
[table.finances_reaction]
kind = "curve"
x_unit = "1"
unit = "1"
points = [{{ x = -0.04, y = 0.12 }}, {{ x = -0.02, y = 0.07 }}, {{ x = 0.0, y = 0.0 }}, {{ x = 0.0025, y = -0.00625 }}, {{ x = 0.005, y = -0.025 }}, {{ x = 0.0075, y = -0.05625 }}, {{ x = 0.01, y = -0.1 }}, {{ x = 0.0125, y = -0.15625 }}, {{ x = 0.015, y = -0.225 }}, {{ x = 0.0175, y = -0.30625 }}, {{ x = 0.02, y = -0.4 }}, {{ x = 0.025, y = -0.625 }}, {{ x = 0.03, y = -0.9 }}, {{ x = 0.04, y = -1.6 }}, {{ x = 0.05, y = -2.5 }}, {{ x = 0.06, y = -3.6 }}]

[var.finances_weight]
doc = "How much each voter type weighs the public finances: a half, and a half more each for pensioners, home owners and the richest fifth (a judgement)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "0.5 + 0.5 * select(type_age == 4, 1.0, 0.0) + 0.5 * group_member[group: home_owners] + 0.5 * select(type_quintile == 4, 1.0, 0.0)"

[var.voter_finances]
# Stage S13.8. Stage S37: no less than -vote_finances_most. Stage S40: a limit that deepens with
# reckless borrowing (vote_finances_from to vote_finances_reckless).
doc = "Borrowing against the last election, on the government's utility: a driver of approval"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "select(borrowing_at_election < -0.5 or borrowing_smoothed < -0.5, 0.0, max(vote_finances_effect * finances_weight * curve(borrowing_smoothed - borrowing_at_election, finances_reaction), -(vote_finances_most + (vote_finances_worst - vote_finances_most) * clamp((borrowing_smoothed - borrowing_at_election - vote_finances_from) / (vote_finances_reckless - vote_finances_from), 0.0, 1.0))))"

[var.voter_fundamentals]
doc = "The fundamentals for each voter type: inflation, time in office, its own region's unemployment, the issues it weighs, the public finances, and answers to dilemmas"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "government_standing + fundamentals + voter_jobs + voter_services + voter_finances + voter_conditions"

[var.governing_term]
doc = "What the governing blocs' utility adds for each voter type: its income, then the fundamentals"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "vote_income_effect * voter_income_change + voter_fundamentals"

[var.utility]
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type", "option"]
# Stage S30: plus a scandal's fall in a party's support (scandals.toml); nought in the first
# month, so the fitted intercepts hold.
# Stage S33: plus the player's pledges, on the player's own party alone (pledges.toml).
expr = "option_intercept[region: type_region] + option_age_effect[voter_age: type_age] + select(coord(option) < 9 and governing[bloc: min(coord(option), 8)], governing_term, 0.0) + select(coord(option) < 9, scandal_effect[bloc: min(coord(option), 8)], 0.0) + select(coord(option) == 0, pledge_effect, 0.0)"

[var.weight_of_option]
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type", "option"]
expr = "exp(utility)"

[var.weight_of_type]
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "sum(weight_of_option, option)"

[var.choice]
label = "Share of each kind of voter choosing each party, or none"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type", "option"]
expr = "weight_of_option / weight_of_type"

[var.electorate_share]
label = "Share of voters, by party choice"
type = "real"
unit = "1"
phase = "politics"
dims = ["option"]
expr = "sum(voters * choice, voter_type) / sum(voters, voter_type)"

[var.turnout]
label = "Turnout"
type = "real"
unit = "1"
phase = "politics"
expr = "1.0 - electorate_share[option: abstain]"

[var.vote_intention]
label = "Voting intention"
type = "real"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "electorate_share[option: coord(bloc)] / turnout"

[var.regional_intention]
label = "Voting intention by region"
type = "real"
unit = "1"
phase = "politics"
dims = ["region", "bloc"]
expr = "sum_by(voters * choice[option: coord(bloc)], voter_type, type_region, region) / sum_by(voters * (1.0 - choice[option: abstain]), voter_type, type_region, region)"

[var.government_support]
label = "Government's poll rating"
type = "real"
unit = "1"
phase = "politics"
expr = "sum(select(governing, vote_intention, 0.0), bloc)"
{groups_section}
# ------------------------------------------------------------------ seats (stage S5.3)
# Each seat's 2024 shares, scaled by its region's swing (proportional), first past the post.

[dim.constituency]
members = [{codes}]
labels = [{names}]

[dim.rival]
doc = "The blocs again, to compare each bloc with every other"
members = [{blocs}]

[param.seat_region]
type = "int"
unit = "1"
dims = ["constituency"]
data = "politics/constituencies.csv"
column = "region"

[param.seat_share_2024]
doc = "Each bloc's share of the valid votes in 2024 (the other bloc's by its best candidate)"
type = "real"
unit = "1"
dims = ["constituency", "bloc"]
data = "politics/seat_shares.csv"

[param.regional_share_2024]
type = "real"
unit = "1"
dims = ["region", "bloc"]
data = "politics/regional_shares.csv"

[param.bloc_position]
doc = "Left (-1) to right (+1) on tax and spending: a judgement"
type = "real"
unit = "1"
dims = ["bloc"]
data = "politics/positions.csv"

[param.parliament_months]
doc = "Months from one general election to the next"
type = "int"
unit = "1"
value = {a["parliament_months"]}

[param.majority]
doc = "Seats needed to govern alone: more than half of 650"
type = "int"
unit = "seat"
value = {a.get("majority", 326)}

[param.seat_each]
doc = "One seat per constituency won"
type = "int"
unit = "seat"
value = 1

[state.months_since_election]
label = "Months since the last general election"
type = "int"
unit = "1"
phase = "politics"
initial = {a["months_since_election"]}
next = "select(election_now, 1, months_since_election + 1)"

[var.months_to_election]
label = "Months to the next general election"
type = "int"
unit = "1"
phase = "politics"
expr = "parliament_months - months_since_election"

[var.election_now]
label = "A general election this month"
type = "bool"
unit = "1"
phase = "politics"
expr = "months_since_election >= parliament_months"

[var.projected_share]
label = "Share of the vote by seat, if an election were held now"
type = "real"
unit = "1"
phase = "politics"
dims = ["constituency", "bloc"]
expr = "seat_share_2024 * safe_div(regional_intention[region: seat_region], regional_share_2024[region: seat_region], 0.0)"

[var.seat_won]
type = "bool"
unit = "1"
phase = "politics"
dims = ["constituency", "bloc"]
expr = "sum(select(projected_share[bloc: coord(rival)] > projected_share or projected_share[bloc: coord(rival)] == projected_share and coord(rival) < coord(bloc), 1, 0), rival) == 0"

[var.projected_seats]
label = "Seats, if an election were held now"
type = "int"
unit = "seat"
phase = "politics"
dims = ["bloc"]
expr = "sum(select(seat_won, seat_each, 0), constituency)"

[state.seats]
label = "Seats in the House of Commons"
type = "int"
unit = "seat"
phase = "politics"
dims = ["bloc"]
initial = {{ data = "politics/seats.csv" }}
next = "select(election_now, projected_seats, seats)"

[state.seat_holder]
label = "The party holding each seat"
type = "int"
unit = "1"
phase = "politics"
dims = ["constituency"]
initial = {{ data = "politics/constituencies.csv", column = "winner" }}
next = "select(election_now, sum(select(seat_won, coord(bloc), 0), bloc), seat_holder)"

# ---- forming a government: the largest bloc, then the nearest blocs until a majority

[var.largest_bloc]
type = "bool"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "sum(select(projected_seats[bloc: coord(rival)] > projected_seats or projected_seats[bloc: coord(rival)] == projected_seats and coord(rival) < coord(bloc), 1, 0), rival) == 0"

[var.leader_position]
type = "real"
unit = "1"
plain = true
phase = "politics"
expr = "sum(select(largest_bloc, bloc_position, 0.0), bloc)"

[var.distance_from_leader]
type = "real"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "abs(bloc_position - leader_position)"

[var.would_govern]
doc = "In the government an election now would form: the largest bloc, then the nearest, until a majority"
type = "bool"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "projected_seats > 0 and sum(select(distance_from_leader[bloc: coord(rival)] < distance_from_leader or distance_from_leader[bloc: coord(rival)] == distance_from_leader and coord(rival) < coord(bloc), projected_seats[bloc: coord(rival)], 0), rival) < majority"

[var.government_changes]
doc = "This month's election changes which blocs govern"
type = "bool"
unit = "1"
phase = "politics"
expr = "election_now and sum(select(would_govern != governing, 1, 0), bloc) > 0"

[var.government_seats]
label = "Seats of the governing parties"
doc = "After this month's election, if there is one"
type = "int"
unit = "seat"
phase = "politics"
expr = "sum(select(select(election_now, would_govern, governing), select(election_now, projected_seats, seats), 0), bloc)"

[var.player_governs]
label = "Your party is in government"
type = "bool"
unit = "1"
phase = "politics"
expr = "select(election_now, would_govern[bloc: centre_left], governing[bloc: centre_left])"

[var.own_support]
label = "Your party's poll rating"
# Your own party's, not the governing parties' together, so that a coalition does not inflate it
# (stage S13.7).
doc = "Your party's share of voting intention, in government or not. Political capital is earned on it"
type = "real"
unit = "1"
phase = "politics"
expr = "vote_intention[bloc: centre_left]"
'''


# What the 2017 model's politics.toml says where 2024's says another thing. Each
# old text must occur as often as given (None: at least once), or the generator stops.
EDITS_2017 = [
    # The player's party is a parameter the scenario sets (Labour or the Conservatives).
    ("[bloc: centre_left]", "[bloc: player_bloc]", None),
    ("[option: centre_left]", "[option: player_bloc]", None),
    # A rival party's scandal moves your approval too, by about three points, and no cause said
    # so (every party that has scandals counts: a Liberal Democrat one gave 0.6 points with no cause, stage S103). With p your share of a type of voter, q the rival's and a the share not voting, a unit of the
    # rival's utility moves yours by -q (p + s a), where s is your share of all voters.
    ('expr = "sum((scandal_effect[bloc: player_bloc]) * own_slope_own, voter_type)"',
     'expr = "sum(scandal_effect[bloc: player_bloc] * own_slope_own - voters * (choice[option: player_bloc] + own_support * '
     'choice[option: abstain]) * (' + " + ".join(f"choice[option: {b}] * " + (f"select(player_bloc == {k}, 0.0, scandal_effect[bloc: {b}])" if k < 2 else f"scandal_effect[bloc: {b}]")
     for k, b in enumerate(("centre_left", "centre_right", "liberal", "populist_right", "green", "scottish_nationalist",
                                "welsh_nationalist", "northern_ireland"))) + ') / own_likely_voters, voter_type)"', 1),
    # The opening election, in the first month run, counts the polls of the month
    # before it, the base month, which the intercepts reproduce: so its result is the same every
    # game (the real one, or the swing a scenario sets), whatever the first month does.
    ('expr = "seat_share_2024 * safe_div(regional_intention[region: seat_region], regional_share_2024[region: seat_region], 0.0)"',
     'expr = "seat_share_2024 * safe_div(select(opening_held, regional_intention[region: seat_region], '
     'campaign_polls[region: seat_region]), regional_share_2024[region: seat_region], 0.0)"', 1),
    ("[var.seat_won]\n", """[state.opening_held]
doc = "Whether the opening election, in the first month run, has been held"
type = "bool"
unit = "1"
phase = "politics"
initial = false
next = "opening_held or election_now"

[state.campaign_polls]
doc = "Voting intention by region last month: the 2017 result until the first month has run. The opening election counts it"
type = "real"
unit = "1"
phase = "politics"
dims = ["region", "bloc"]
initial = { data = "politics/regional_shares.csv" }
next = "regional_intention"

[var.seat_won]\n""", 1),
    ('expr = "parliament_months - months_since_election"', 'expr = "parliament_now - months_since_election"', 1),
    ('expr = "months_since_election >= parliament_months"', 'expr = "months_since_election >= parliament_now"', 1),
    ("[state.months_since_election]\n", f"""[param.parliament_later_months]
doc = "Months from one general election to the next, after the first Parliament: five years"
type = "int"
unit = "1"
value = {POLITICS_2017["parliament_later_months"]}

[state.parliament_now]
doc = "The length of the present Parliament in months: 59 from June 2017 to May 2022, then five years"
type = "int"
unit = "1"
phase = "politics"
initial = {POLITICS_2017["parliament_months"]}
next = "select(election_now, parliament_next, parliament_now)"

[var.parliament_next]
doc = "Months from an election held this month to the one after it"
type = "int"
unit = "1"
phase = "politics"
expr = "select(opening_held, parliament_later_months, parliament_months)"

[state.months_since_election]\n""", 1),
    ('select(coord(option) == 0, pledge_effect, 0.0)"',
     'select(coord(option) == player_bloc, pledge_effect, 0.0) + select(coord(option) == 0, side_swing, '
     'select(coord(option) == 1, 0.0 - side_swing, 0.0))"', 1),
    ('doc = "Fitted, preset by preset, so that the base month reproduces the 2024 general election in every region"',
     'doc = "Fitted, preset by preset, so that the base month reproduces the general election of June 2017 in every '
     'region"', 1),
    ('doc = "Seats needed to govern alone: more than half of 650"',
     'doc = "Seats needed to govern alone: more than half of the 643 taken (Sinn Féin\'s seven members do not take '
     'their seats)"', 1),
    ("# Each seat's 2024 shares, scaled by its region's swing (proportional), first past the post.",
     "# Each seat's 2017 shares, scaled by its region's swing (proportional), first past the post. A seat won by\n"
     "# Sinn Féin is not taken.", 1),
    ('doc = "Each bloc\'s share of the valid votes in 2024 (the other bloc\'s by its best candidate)"',
     'doc = "Each bloc\'s share of the valid votes in 2017 (the other bloc\'s by its best candidate)"', 1),
    ('expr = "sum(select(seat_won, seat_each, 0), constituency)"',
     'expr = "sum(select(seat_won and not (coord(bloc) == 8 and seat_sinn_fein == 1), seat_each, 0), constituency)"', 1),
    ("[param.seat_share_2024]\n", "[param.seat_sinn_fein]\n"
     'doc = "1 where the best candidate of the other parties stood for Sinn Féin, whose members do not take their seats"\n'
     'type = "int"\nunit = "1"\ndims = ["constituency"]\ndata = "politics/constituencies.csv"\ncolumn = "sinn_fein"\n\n'
     "[param.seat_share_2024]\n", 1),
    # A new government counts its time in office from one; the Conservatives joined by the DUP
    # are the same government. The months before the start are in the intercepts (tenure_before).
    ('next = "select(election_now and government_changes, 1, months_in_office + 1)"',
     'next = "select(election_now and sum(select(governing and would_govern, 1, 0), bloc) == 0, 1, months_in_office + 1)"\n\n'
     '[state.tenure_before]\n'
     'doc = "The months in office before the start that the fitted intercepts already hold: 84 for the Conservatives, '
     '0 once another government takes office"\n'
     'type = "int"\nunit = "1"\nphase = "politics"\ninitial = 84\n'
     'next = "select(election_now and sum(select(governing and would_govern, 1, 0), bloc) == 0, 0, tenure_before)"', 1),
    ("vote_tenure_effect * months_in_office / 12.0", "vote_tenure_effect * (months_in_office - tenure_before) / 12.0", None),
    ("max(months_in_office - 0, 0)", "max(months_in_office - tenure_before, 0)", None),
    ('[var.largest_bloc]\ntype = "bool"\nunit = "1"\nphase = "politics"\ndims = ["bloc"]\n'
     'expr = "sum(select(projected_seats[bloc: coord(rival)] > projected_seats or projected_seats[bloc: coord(rival)] == '
     'projected_seats and coord(rival) < coord(bloc), 1, 0), rival) == 0"\n\n', "", 1),
    ('expr = "sum(select(largest_bloc, bloc_position, 0.0), bloc)"', 'expr = "sum(select(leading_bloc, bloc_position, 0.0), bloc)"', 1),
    ('doc = "In the government an election now would form: the largest bloc, then the nearest, until a majority"\n'
     'type = "bool"\nunit = "1"\nphase = "politics"\ndims = ["bloc"]\n'
     'expr = "projected_seats > 0 and sum(select(distance_from_leader[bloc: coord(rival)] < distance_from_leader or '
     'distance_from_leader[bloc: coord(rival)] == distance_from_leader and coord(rival) < coord(bloc), '
     'projected_seats[bloc: coord(rival)], 0), rival) < majority"\n',
     # The two main parties never govern together. Your party governs while its seats and its named
     # partners' reach a majority, the "322 to win" the board shows; short of that the largest other
     # party leads, with the nearest parties until a majority, or as a minority.
     'doc = "In the government an election now would form: yours with its partners when their seats reach a majority, '
     'else the largest other party with the nearest, until a majority; the other of the two main parties never joins"\n'
     'type = "bool"\nunit = "1"\nphase = "politics"\ndims = ["bloc"]\n'
     'expr = "projected_seats > 0 and (leading_bloc or coord(bloc) > 1) and sum(select(formation_rank[bloc: coord(rival)] < formation_rank or '
     'formation_rank[bloc: coord(rival)] == formation_rank and coord(rival) < coord(bloc), '
     'projected_seats[bloc: coord(rival)], 0), rival) < majority"\n' + '''
[param.player_bloc]
label = "Your party"
doc = "Your party's place in the list of parties: 0 Labour, 1 the Conservatives (set by the scenario)"
type = "int"
unit = "1"
value = 1

[param.partner_first]
doc = "A party that supports yours in government when your seats and your partners' reach a majority (its place in the list of parties; -1 for none)"
type = "int"
unit = "1"
value = 7

[param.partner_second]
doc = "Another party that supports yours in government when your seats and your partners' reach a majority (-1 for none)"
type = "int"
unit = "1"
value = -1

[param.side_swing]
doc = "Utility added to Labour and taken from the Conservatives with every voter: 0 for the result as it was (set by the scenario)"
type = "real"
unit = "1"
value = 0.0

[var.own_bloc]
label = "Your party"
doc = "Your party's place in the list of parties, from 0"
type = "int"
unit = "1"
phase = "politics"
expr = "player_bloc"

[var.player_side_seats]
# Its partners' seats count only while your own fall short: with a majority of its own it governs alone, and
# election night, Parliament and the board then give the same seats.
label = "Your seats and your partners'"
doc = "The seats your party would win if an election were held now, and its named partners' where its own fall short of a majority"
type = "int"
unit = "seat"
phase = "politics"
expr = "sum(select(coord(bloc) == player_bloc or (coord(bloc) == partner_first or coord(bloc) == partner_second) and sum(select(coord(rival) == player_bloc, projected_seats[bloc: coord(rival)], 0), rival) < majority, projected_seats, 0), bloc)"

[var.player_leads]
# In the election of June 2017, a month into the game, the largest party governs, as it did: a first bill
# that moves a few votes does not put a player out before the term has begun.
doc = "An election now would leave your party in office: its seats and its partners' reach a majority, or in June 2017 it is the largest"
type = "bool"
unit = "1"
phase = "politics"
expr = "player_side_seats >= majority or not opening_held and sum(select(coord(bloc) == player_bloc, sum(select(projected_seats[bloc: coord(rival)] > projected_seats, 1, 0), rival), 0), bloc) == 0"

[var.leading_bloc]
doc = "The party that would lead the government an election now would form: yours when it reaches a majority with its partners, else the largest of the others"
type = "bool"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "select(player_leads, coord(bloc) == player_bloc, coord(bloc) != player_bloc and sum(select(coord(rival) != player_bloc and (projected_seats[bloc: coord(rival)] > projected_seats or projected_seats[bloc: coord(rival)] == projected_seats and coord(rival) < coord(bloc)), 1, 0), rival) == 0)"

[var.formation_rank]
doc = "The order parties join a government: the leader first, then its partners if it is yours, then the nearest"
type = "real"
unit = "1"
phase = "politics"
dims = ["bloc"]
expr = "select(leading_bloc, 0.0, select(player_leads and (coord(bloc) == partner_first or coord(bloc) == partner_second), 1.0, 2.0 + distance_from_leader))"

# The people who can vote change over a term: their ages, incomes and regions. What that does to your party's
# approval is a cause beside the vote's own terms, so the causes add up to the whole change.
[state.voters_at_start]
doc = "Adults aged 18 and over in the first month, by kind of voter (-1 until it is known)"
type = "int"
unit = "person"
phase = "politics"
dims = ["voter_type"]
initial = -1
next = "select(voters_at_start < 0, voters, voters_at_start)"

[var.approval_part_voters]
label = "Who the voters are"
doc = "What the change in who the voters are, by age, income and region, does to your party's approval now, against the first month: a share of likely voters"
type = "real"
unit = "1"
phase = "politics"
expr = "select(sum(voters_at_start, voter_type) <= 0, 0.0, own_support - safe_div(1.0 * sum(voters_at_start * choice[option: player_bloc], voter_type), sum(voters_at_start * (1.0 - choice[option: abstain]), voter_type), 0.0))"
''', 1),
]


def for_2017(text: str) -> str:
    """The 2017 model's politics.toml from the text written for 2024 (EDITS_2017)."""
    for old, new, count in EDITS_2017:
        found = text.count(old)
        if found == 0 or (count is not None and found != count):
            raise SystemExit(f"voters: {old[:60]!r} occurs {found} times in politics.toml")
        text = text.replace(old, new)
    return text


if __name__ == "__main__":
    text, worst = write(ROOT / "models" / "uk", ROOT / "models" / "uk" / "households" / "households.csv")
    (ROOT / "models" / "uk" / "politics.toml").write_text(text, encoding="utf-8", newline="\n")
    print(f"wrote models/uk/politics.toml and politics/; base month fit: largest error {worst:.2e}")
    sys.exit(0)
