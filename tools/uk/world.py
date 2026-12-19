"""The world's shocks after 2019 in the 2017 game (stage S43.9): the pandemic, the jump in gas
prices and the invasion of Ukraine. Plain data and small helpers; tools/uk/brexit.py writes them
into the Brexit mod (models/uk2017/brexit), with their questions.

Each shock has a month (counted from May 2017, the game's first month), a warning that comes
some months before it, and paths over the months after it. With the parameter `world_shift` at
0 each comes in its month in history. At 1 each is moved by a draw made in the game's first
month, up to SHIFT_MOST months earlier or later; the order stays (the gas jump at least a year
after the pandemic begins, the invasion at least three months after the gas jump) and each
warning still comes first. Brexit's own dates do not move.

The sizes are judgements held near history (docs/S43-PLAN.md, "S43.9, as built", gives the
figures and the sources). What is rough: the model has no virus. A path of limits (`LIMITS`,
from 0 for none to 1 for the spring of 2020) cuts what households, firms and buyers abroad spend,
public services and the NHS's planned work, and adds deaths, by shares set here. The job
retention scheme holds jobs a demand that has fallen does not justify, and its cost follows the
limits. Energy prices are a path of how far bills rise (`GAS`, `WAR`) passed to prices by fixed
shares.
"""

from __future__ import annotations

# Months counted from May 2017 (0).
PANDEMIC = 34  # March 2020: the first lockdown began on 23 March
GAS = 52  # September 2021: wholesale gas prices jumped and energy suppliers began to fail
INVASION = 57  # February 2022: Russia invaded Ukraine on 24 February
SHOCKS = {"pandemic": PANDEMIC, "gas": GAS, "invasion": INVASION}
# The warning comes this many months before each shock: news of a virus in January 2020; wholesale
# gas prices rising through the summer of 2021; troops massing on Ukraine's border from December 2021.
WARN = {"pandemic": 3, "gas": 3, "invasion": 3}
# With the shift on: how far a shock may move, in months either way, and how far apart they stay.
# The month a shock is put at when the world's shocks are off (`world_events` 0): never.
NEVER = 100000
SHIFT_MOST = 9
GAS_AFTER_PANDEMIC = 12
INVASION_AFTER_GAS = 3

# ------------------------------------------------------------------ the pandemic
# Limits on daily life, from 0 (none) to 1 (the spring of 2020), month by month from the month the
# pandemic begins (0). The first wave goes by the lockdown answer (months 0 to 6), the second by the
# answer to the second wave (from month 7). Under history's answers output falls about 7% in the
# first month, a quarter in the second, and is back near its level a year and a half on, as the
# ONS's monthly GDP had it (March 2020 −7%, April −25%, back within 1% by late 2021).
FIRST_WAVE = {
    "early": [0.6, 1.0, 0.72, 0.45, 0.26, 0.2, 0.17],    # lock down at once
    "history": [0.3, 1.0, 0.88, 0.64, 0.36, 0.28, 0.24],  # lock down in two weeks
    "light": [0.25, 0.55, 0.55, 0.5, 0.42, 0.36, 0.32],   # ask people to keep apart
}
# The winter of 2020-21 as it came, months 7 to 10: local limits, a lockdown in November, another
# from January. Then the way out, months 11 to 22, as the player's answer has it.
WINTER = [0.24, 0.36, 0.28, 0.4]
WAY_OUT = {
    "fast": [0.36, 0.12, 0.06, 0.04, 0.03, 0.02, 0.01, 0.0, 0.0, 0.0, 0.0, 0.0],     # open everything in April
    "history": [0.36, 0.24, 0.16, 0.12, 0.08, 0.06, 0.04, 0.02, 0.01, 0.0, 0.0, 0.0],  # open in steps by June
    "slow": [0.36, 0.32, 0.28, 0.24, 0.2, 0.16, 0.12, 0.08, 0.04, 0.02, 0.01, 0.0],    # keep limits until the autumn
}
WAY_OUT_AT = 11
# Deaths above the usual, as a share of a month's usual deaths, month by month from the pandemic's
# first month. In history about 50,000 more died than usual from March to June 2020 and about
# 70,000 more in the winter of 2020-21 (ONS and the four nations' records of excess deaths).
FIRST_DEATHS = {
    "early": [0.05, 0.35, 0.1, 0.02, 0.0, 0.0, 0.0],
    "history": [0.08, 0.7, 0.22, 0.04, 0.0, 0.0, 0.0],
    "light": [0.1, 0.9, 0.7, 0.4, 0.2, 0.1, 0.05],
}
WINTER_DEATHS = [0.03, 0.12, 0.2, 0.6]
WAY_OUT_DEATHS = {  # months 11 to 22: the spring's and the summer's waves
    "fast": [0.35, 0.08, 0.1, 0.18, 0.22, 0.15, 0.08, 0.04, 0.02, 0.0, 0.0, 0.0],
    "history": [0.35, 0.06, 0.02, 0.03, 0.06, 0.07, 0.05, 0.03, 0.02, 0.0, 0.0, 0.0],
    "slow": [0.35, 0.05, 0.02, 0.02, 0.02, 0.02, 0.02, 0.01, 0.0, 0.0, 0.0, 0.0],
}
# A month's usual deaths in the UK: about 600,000 a year before 2020.
MONTHLY_DEATHS = 50000.0
# What full limits (1) do, as shares: household spending (in the spring of 2020 it fell about a
# quarter), business investment, house building, exports, public services, and the NHS's planned
# treatments and new referrals (both fell by about half in April 2020).
CUT = {"consumption": 0.36, "investment": 0.4, "dwellings": 0.6, "exports": 0.26, "services": 0.2,
       "treatments": 0.45, "referrals": 0.55}
# After the first wave: the NHS treats fewer for four years (wards kept apart for infection, staff
# off sick and leaving), and the need held back in 2020 comes back in referrals. The list grew from
# 4.4 million in February 2020 to 6.0 million at the end of 2021 and 7.6 million at the end of 2023.
# Both build up over the two years after the first wave.
NHS_SLOW = 0.09
NHS_SLOW_MONTHS = 60
NHS_RETURN = 0.08
NHS_RETURN_FROM, NHS_RETURN_TO = 6, 60
NHS_RAMP = 24
# The state's own spending on the virus (tests, equipment, vaccines): about £50bn in 2020-21 and a
# little more after, in 2017 money a month and fading.
HEALTH_RESPONSE = [3.0e9, 5.0e9, 5.0e9, 5.0e9, 4.5e9, 4.0e9, 4.0e9, 4.0e9, 4.0e9, 3.5e9, 3.5e9, 3.0e9, 3.0e9,
                   2.5e9, 2.0e9, 2.0e9, 1.5e9, 1.0e9, 1.0e9, 0.5e9]
# With no job scheme, people in work fear for their jobs: the government's standing with them falls this
# much for a year (the model's approval sees the money saved at once, the jobs lost only later).
FEAR = 0.06
# The job retention scheme: the share of private jobs on it at full limits (8.9 million of about 26
# million at its peak in May 2020: a third), the share of a worker's pay the state pays on average
# (80% of wages up to £2,500 a month, paid most for lower-paid jobs), and the jobs it holds: a
# demand that has fallen takes away at most this share of private jobs while it runs.
FURLOUGH_SHARE = 0.34
FURLOUGH_PAY = 0.4
FURLOUGH_HOLD = {"full": 0.992, "short": 0.975}
FURLOUGH_MONTHS = {"full": 18, "short": 6}  # from the month the pandemic begins: to September 2021
FURLOUGH_RATE = {"full": 1.0, "short": 0.75}
# Goods prices rose as the world reopened (shipping, chips, food) and pay chased prices: the price
# level 5% higher over the three years from a year after the pandemic began. An input; the model has
# no world supply.
REOPENING = 0.05
REOPENING_FROM, REOPENING_TO = 12, 50
# Output lost for good: firms closed, workers left the labour force, investment put off (the OBR put
# the scarring at about 2% of output). Over the first two years output per job falls this share,
# households keep more of what they saved, and firms invest less (business investment was still
# below its 2019 level in 2022).
SCAR = 0.02
SCAR_MONTHS = 24
SCAR_SPENDING = {"consumption": 0.02, "investment": 0.08}
# Workers who left the labour force for good (long illness, early retirement): economic inactivity
# rose by about half a million, near 1.5% of the labour force, over the two years after 2020.
LEFT_WORK = 0.015

# From two months before the pandemic for two and a half years the Bank buys government bonds and
# the state stands behind bank loans: the model's own questions of a gilt crisis and a bank in
# trouble wait, and so do the party conference and the party's challenge to its leader (the first
# vote on Johnson's leadership came in June 2022): the virus's questions have room.
COVER_MONTHS = 30
# From the virus's warning through its first year the NHS winter crisis and the rail strikes wait.
NEAR_MONTHS = 12
COVERED = ("gilt_crisis", "bank_rescue")

# ------------------------------------------------------------------ energy
# How far a typical household's energy bill rises over its level before the gas jump (a multiple
# less 1), month by month from each shock. The price cap passed on the gas jump in two steps
# (October 2021 +12%, April 2022 +54% on £1,277); the invasion took the cap to £3,549 in October 2022
# and £4,279 in January 2023 before prices fell (Ofgem). From a bill of about £1,138 before.
GAS_PATH = [(0, 0.0), (1, 0.12), (6, 0.12), (7, 0.6), (19, 0.6), (25, 0.45)]
WAR_PATH = [(0, 0.0), (7, 0.0), (8, 1.5), (11, 2.1), (14, 1.3), (17, 0.3), (20, 0.1), (23, 0.0)]
# The cap on bills that the state pays above (the Energy Price Guarantee: £2,500 against £1,138,
# about 2.2 times), and the share of the cost firms' help added on top.
CAP_RISE = 1.2
FIRMS_TOO = 1.3
# How far bills reach consumer prices: households' energy directly (about 3.5% of the basket) and
# through firms' costs (food, transport, goods), whatever households pay.
DIRECT, INDIRECT = 0.035, 0.016
# A payment to every household (£400 in 2022), over six months from the winter's rise.
PAYMENT = 400.0
# The Bank of England looks through this share of the rise in prices from energy and goods.
LOOK_THROUGH = 0.7


def path(points: list[tuple[int, float]], age: str) -> str:
    """A formula: a path given at some months after a shock, read at `age` months, straight
    between the points and flat beyond the last; nothing before the shock."""
    out = repr(float(points[-1][1]))
    for (a0, y0), (a1, y1) in reversed(list(zip(points, points[1:]))):
        slope = (y1 - y0) / (a1 - a0)
        out = f"select(({age}) < {a1}, {y0!r} + {slope!r} * (({age}) - {a0}), {out})"
    return f"select(({age}) < 0, 0.0, {out})"


def series(values: list[float], age: str, first: int = 0) -> str:
    """A formula: the value for each month from `first` after a shock, read at `age` months;
    nothing outside them."""
    out = "0.0"
    for k in range(len(values) - 1, -1, -1):
        out = f"select(({age}) == {first + k}, {float(values[k])!r}, {out})"
    return out


def summed(values: list[float]) -> float:
    return float(sum(values))
