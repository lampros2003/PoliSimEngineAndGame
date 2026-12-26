"""The first batch of new policies of the 2017 game, and the faults fixed with them
(docs/S49-PLAN.md, "S49.8, as built"; tools/uk/new_policies.py; tools/uk/years/2017.toml).

Each policy's main figure moves the right way, at about the size its source gives, and its yield
or cost is within 20% of the source's. Yields are a year's, in 2017-18 prices, in £m. The sources
are scaled to 2017 as tools/uk/new_policies.py says:

- Employee NI, 1 point on the main rate: HMRC's ready reckoner, £5,350m in 2026-27 at a rate of 8%
  (read), scaled by employee NI receipts, £51,578m in 2017-18 against £49,404m in 2025-26 (read),
  and to a rate of 12%: £3,724m. The yield is checked against the receipts.
- Employer NI, 1 point: £11,150m in 2026-27 at 15% (read), scaled by employer NI receipts, £72,542m
  against £143,903m (read), and to a rate of 13.8%: £6,110m.
- Class 4, 1 point on the main rate: £440m in 2026-27 at 6% (read), scaled by self-assessment NI,
  £3,594m against £2,617m (read), and to 9%: £403m. Those receipts still
  hold Class 2. The reckoner has the main rate at 440 x 6 and the upper at 295 x 2, so the main rate is
  82% of Class 4; Class 4 was £3,234m in 2017-18, the £3,594m less Class 2's £360m (HMRC, abolition
  of Class 2 contributions; read). A point on 9% is £294m.
- Inheritance tax, 1 point: £240m in 2027-28 (read), scaled by receipts, £5,205m against £8,467m
  (read): £148m.
- Vehicle excise duty, £5 a vehicle: £205m in 2026-27 (read), scaled by licensed vehicles, about
  37.5m in 2017 against 41.5m (DfT; remembered): £185m.
- Air passenger duty, doubled: receipts of £3,352m in 2017-18 (read), less the flights lost (a fare
  elasticity of -0.8, InterVISTAS 2007; remembered).
- VAT on home energy, 1 point on the reduced rate: £490m in 2026-27 (read), mostly energy, scaled
  as in tools/uk/new_policies.py: £344m.
- State Pension uprating: 1% of the State Pension, £93.8bn in 2017-18 (DWP; remembered): £938m a
  point.
- Overseas aid: £14.1bn was 0.7% of national income in 2017 (DFID, Statistics on International
  Development; remembered): £2,014m for 0.1 point.
- Universal Credit taper, 63% to 55%: £2,980m in 2026-27 with £500 more of work allowance (HM Treasury,
  Autumn Budget 2021 policy costings; read), at full roll-out: about £1.9bn a year at
  2017-18's money income without the allowance.

The second batch, four years on, once owners, payers and forces have adjusted (the
figures grow with the economy's trend, so each is checked against the trend):
- Capital gains tax, the higher rate 10 points up: HMRC's ready reckoner, -£3,565m in 2028-29 on
  receipts of £24,310m in 2025-26 (read), the same share of 2017-18's £7,793m (read): -£1,143m.
- The dividend allowance cut to £2,000: £870m in 2019-20 (GOV.UK, 2017; read), about £810m at
  2017-18's money income; 2.27 million people pay more (read).
- Police officers, 10,000 more: £89,000 an officer a year (NAO, 2022; read): £890m. Crime falls
  0.28% for each 1% more officers (the Home Office's estimate for the uplift, in NAO, 2022; read):
  2.27%.

The records against receipts and the third batch:
- Income tax: £180,049m in 2017-18 (HMRC receipts; read), within 5%. A penny on each rate, from
  HMRC's ready reckoner of June 2025 for 2027-28 (basic £8,250m, higher £2,150m, additional
  £265m; read) scaled by income tax receipts, £180.05bn against the OBR's £378.48bn for 2027-28
  (read): £3,925m, £1,023m and £126m, within 15%.
- Poverty before housing costs, 2016-17 (DWP, HBAI; read): all 16%, children 19%, pensioners 17%,
  each within a point.
- Working-age benefit uprating: the freeze's step to 2018-19, £1,385m, over the OBR's 1.6% for
  prices (HM Treasury, Summer Budget 2015; read): £870m a point. Unfrozen, child poverty falls.
- Minimum unit price, 50p: sales 3% lower (Public Health Scotland; search result), so alcohol
  duty, £11.44bn in 2017-18 (read), falls about £343m a year; deaths wholly caused by alcohol fall
  13.4% (Wyper and others, The Lancet, 2023; search result).

National Insurance within 3% of receipts, and the fourth batch, each within 10% (all
read unless marked; the pages are named in tools/uk/new_policies.py):
- The higher-rate penny: HMRC's ready reckoner of 2017 has £1,200m in 2019-20 (search result; HMRC
  has withdrawn the file), scaled by income tax receipts, £180.05bn against £193.2bn (HMRC,
  November 2020; read): £1,118m. Its first year, 2018-19, is £840m, as part of the tax is paid a year late; the model has
  the full year's.
- First-time buyers' relief: £560m in 2018-19; house prices up 0.3% (OBR).
- Business rates: 0.9 of a point less costs £240m in 2018-19.
- The apprenticeship levy: £2.7bn in 2017-18; pay 0.3% lower for it (OBR).
- Tax inspectors: 1,300 more bring in £135m, £360m, £640m and £920m in their second to fifth years.
- An energy price cap: £1bn a year over 27.2 million households, £37 each (Ofgem).
- The National Living Wage 13% higher: pay up 0.4%, prices up 0.1%, unemployment up 0.2 points (OBR).
- Flood defences: £433m a year and 50,000 homes a year (NAO).
- Help to Buy: £3.3bn lent a year; closed, 10.7% fewer homes built (NAO).

The fifth batch (read, and named in tools/uk/new_policies.py, unless marked):
- The two-child limit: £315m, £700m, £1,055m and £1,365m in its first four years (HM Treasury, Summer
  Budget 2015). Ended, child poverty 1.7 points lower in its tenth year (DWP, 2025).
- The benefit cap: 68,079 families in May 2017 (DWP); the lower cap saves £155m (DWP, 2016).
- Local Housing Allowance at local rents: £480m in 2019-20 and £820m in 2020-21; 2,100 and 3,700
  households kept from homelessness (Alma Economics for Crisis, 2019).
- The bank surcharge and levy: £1.8bn and £2.8bn in 2017-18 (HMRC, 2019).
- Maintenance grants of £3,489: £2.0bn a year (IFS, 2015 and 2017); about £6,260 less debt a graduate.
- Rail fares 5.8% lower: £600m saved by passengers (DfT, 2025), £145m net (search result).
- Motorways and main roads: £2.28bn a year (NAO, 2017); £9.4bn saves 1.9% of the time lost to
  congestion (DfT, 2015).
"""

from __future__ import annotations

import functools
import re
import tomllib
import unittest

from tests.support import CONSERVATIVE as SCENARIO, MODS_2017, PENCE_PER_MILLION, ROOT, SIDES_2017, UK2017, Months, load, table
from tests.test_uk2017_choices import BROUGHT, brought_each, game_of
from engine import Simulation, run_side_by_side

SEED = 2017
LONG = 49  # four years and a month


@functools.lru_cache(maxsize=None)
def side_by_side(seeds: tuple, levers: tuple = ()) -> list[Months]:
    """A game for each seed with the levers, once each, played as far as the tests read it."""
    return Months.side_by_side(UK2017, seeds, dict(levers))


@functools.lru_cache(maxsize=None)
def run(levers: tuple = ()) -> Months:
    """The game of one seed with the levers."""
    return Months(UK2017, SEED, dict(levers))


def change(levers: dict, key: str, month: int = 1) -> float:
    """What the levers do to a figure in a month, against 2017's settings."""
    return run(tuple(sorted(levers.items())))[month][key] - run()[month][key]


def long_run(levers: dict, key: str) -> tuple[float, float]:
    """A figure four years on with the levers and without, over the economy's trend."""
    month = LONG - 1
    moved, base = run(tuple(sorted(levers.items())))[month], run()[month]
    return moved[key] / moved["trend_index"], base[key] / base["trend_index"]


def play(commands: dict, months: int) -> list[dict]:
    """The rows of a game with these bills, {month: {policy: setting}}."""
    return Simulation(load(UK2017), seed=SEED, commands=commands).run(months)


def a_year(levers: dict, key: str, month: int = 1) -> float:
    """A money figure's change, a year, in £m."""
    return change(levers, key, month) * 12 / PENCE_PER_MILLION


class Yields(unittest.TestCase):
    def near(self, got: float, source: float, share: float = 0.2):
        self.assertGreater(got * source, 0.0, (got, source))  # the same sign
        self.assertLessEqual(abs(got / source - 1.0), share, (got, source))

    def test_ni_receipts(self):
        # The records' NI against HMRC's receipts for 2017-18 (read): employee Class 1,
        # £51,578m, with self-assessment NI, £3,594m; employer, £72,542m; Class 4, £3,234m.
        # The last two within 3%.
        b = run()[1]
        self.near(b["employee_ni_total"] * 12 / PENCE_PER_MILLION, 51578.0 + 3594.0)
        self.near(b["employer_ni_total"] * 12 / PENCE_PER_MILLION, 72542.0, 0.03)
        self.near(-a_year({"class4_main_rate": 0.0, "class4_upper_rate": 0.0}, "employee_ni_total"), 3234.0, 0.03)

    def test_employee_ni(self):
        self.near(a_year({"ni_main_rate": 0.13}, "employee_ni_total"), 3724.0)

    def test_employer_ni(self):
        self.near(a_year({"ni_employer_rate": 0.148}, "employer_ni_total"), 6110.0)
        # Its main other effect: fewer jobs, a little, within a year.
        rise = change({"ni_employer_rate": 0.148}, "unemployment_rate", 12)
        self.assertGreater(rise, 0.0)
        self.assertLess(rise, 0.005)

    def test_class4(self):
        self.near(a_year({"class4_main_rate": 0.10}, "employee_ni_total"), 294.0, 0.1)

    def test_inheritance_tax(self):
        self.near(a_year({"inheritance_tax_rate": 0.41}, "inheritance_tax_change"), 148.0)

    def test_vehicle_excise_duty(self):
        self.near(a_year({"vehicle_excise_duty": 165}, "vehicle_excise_duty_change"), 185.0)

    def test_air_passenger_duty(self):
        # Doubled: the receipts again, less what the flights lost would have paid.
        lost = 0.8 * 0.12  # elasticity times the duty's share of a fare (tools/uk/new_policies.py)
        self.near(a_year({"air_passenger_duty": 2.0}, "air_passenger_duty_change"), 3352.0 * (2 * (1 - lost) - 1))
        # Flights fall about a tenth, and with them about a tenth of aviation's emissions, some
        # 37 million tonnes a year in 2017 (BEIS; remembered): 2 to 6 million tonnes a year.
        cut = -change({"air_passenger_duty": 2.0}, "emissions", 12) * 12 / 1e6
        self.assertGreater(cut, 2.0)
        self.assertLess(cut, 6.0)

    def test_vat_on_home_energy(self):
        self.near(a_year({"vat_home_energy": 0.06}, "vat_home_energy_change"), 344.0)
        # At the standard rate bills rise by 20/5ths: 1.20 / 1.05, 14.3%; and poverty rises.
        bills = run()[1]["energy_bills"]
        self.assertAlmostEqual(change({"vat_home_energy": 0.2}, "energy_bills") / bills, 0.15 / 1.05, delta=0.01)
        self.assertGreater(change({"vat_home_energy": 0.2}, "poverty_rate"), 0.0)

    def test_state_pension_uprating(self):
        # April 2018 is the twelfth month (row 11). Prices set it, at 3.0% (September 2017's
        # rise; ONS), under the triple lock too, so the two rules part in April 2019 (row 23), when the
        # lock gave 2.6% on earnings and prices would have given 2.4% (DWP, benefit and pension rates 2019 to 2020; read).
        prices, triple = run((("state_pension_uprating", 0),)), run()
        self.assertAlmostEqual(triple[11]["state_pension_rise"], 0.030, delta=0.003)
        self.assertAlmostEqual(prices[11]["state_pension_rise"], 0.030, delta=0.003)
        self.assertAlmostEqual(triple[23]["state_pension_rise"], 0.026, delta=0.003)
        self.assertAlmostEqual(prices[23]["state_pension_rise"], 0.024, delta=0.003)
        points = (triple[23]["state_pension_rise"] - prices[23]["state_pension_rise"]) * 100
        self.assertGreater(points, 0.0)
        cost = [rows[24]["state_pension_uprating_cost"] * 12 / PENCE_PER_MILLION for rows in (prices, triple)]
        self.near((cost[1] - cost[0]) / points, 938.0)
        self.assertGreater(prices[24]["pensioner_poverty_rate"], triple[24]["pensioner_poverty_rate"])

    def test_state_pension_age(self):
        # The Institute for Fiscal Studies puts the rise from 65 to 66 at £5.1bn a year less in
        # State Pensions, £0.5bn more in other benefits and £4.9bn a year in all (R211, 2022; read).
        self.near(a_year({"state_pension_age": 66}, "state_pension_age_cost"), -5100.0)
        self.near(a_year({"state_pension_age": 66}, "benefits"), -4600.0)
        # Net of what people out of a pension no longer pay in tax and at the shops, which the Institute does
        # not count, about £3.7bn.
        self.near(a_year({"state_pension_age": 66}, "budget_balance"), 3700.0, 0.1)
        # A year lower pays a year's more people.
        self.near(a_year({"state_pension_age": 64}, "state_pension_age_cost"), 4900.0)

    def test_the_state_pension_age_rises_as_the_law_had_it(self):
        """65 to 66 from December 2018 to October 2020 (Pensions Act 2011) and to 67 from April 2026 to March 2028 (Pensions
        Act 2014), a little each month. The bill is near DWP's tables of Spring 2019: £98.9bn, £101.6bn and £106.4bn in
        2019/20 to 2021/22 (read)."""
        rows = play({}, 132)
        age = [row["state_pension_age"] for row in rows]  # what the policy stands at from the month after the row
        self.assertEqual((age[17], age[40], age[105], age[129], age[131]), (65.0, 66.0, 66.0, 67.0, 67.0))
        for start, end in ((18, 41), (106, 130)):
            steps = [b - a for a, b in zip(age[start - 1:end], age[start:end])]
            self.assertTrue(all(0.0 <= step < 0.08 for step in steps), steps)
        params = tomllib.loads((UK2017 / "policies.toml").read_text(encoding="utf-8"))["param"]
        paid = [12 / PENCE_PER_MILLION / 1000 * (row["benefits_bill"] * params["state_pension_share"]["value"] * row["state_pension_uprated"]
                * row["pensioners_index"] * row["trend_index"] + row["state_pension_age_cost"]) for row in rows]
        for year, published in ((3, 98.9), (4, 101.6), (5, 106.4)):
            self.near(sum(paid[12 * year - 12:12 * year]) / 12, published, 0.04)

    def test_the_player_can_stop_or_outpace_the_rise_of_the_state_pension_age(self):
        """A stop holds the age, costs the pensions the rise would save and leaves fewer people in work. A lower age stops
        the rises too. A higher one goes on with the law. A rise by law costs less than half the approval of the same by a bill."""
        law, stopped = play({}, 60), play({24: {"pension_age_rises": 0}}, 60)
        held = stopped[24]["state_pension_age"]
        self.assertTrue(65.0 < held < 66.0)
        self.assertEqual({row["state_pension_age"] for row in stopped[24:]}, {held})
        self.assertGreater(stopped[-1]["benefits"], law[-1]["benefits"])
        self.assertLess(stopped[-1]["labour_force"], law[-1]["labour_force"])
        lower = play({24: {"state_pension_age": 65.0}}, 60)
        self.assertEqual((lower[-1]["state_pension_age"], lower[-1]["pension_age_rises"]), (65.0, 0))
        faster = play({2: {"state_pension_age": 66.0}}, 132)
        self.assertEqual((faster[60]["state_pension_age"], faster[-1]["state_pension_age"]), (66.0, 67.0))
        never = play({1: {"pension_age_rises": 0}}, 60)
        for month in (30, 34, 38):
            by_bill = play({1: {"pension_age_rises": 0}, month: {"state_pension_age": 66.0}}, 60)
            lost = [never[month + 4]["own_support"] - rows[month + 4]["own_support"] for rows in (law, by_bill)]
            self.assertGreater(lost[0], 0.0)
            self.assertLess(lost[0], 0.5 * lost[1])

    def test_council_tax(self):
        # A tenth more raises £3.2bn a year, and households pay it: it raised the money and
        # took nothing from anyone, so it cost no approval.
        base = load(UK2017).symbols["council_tax_bill"].spec["default"]
        more = {"council_tax_bill": round(base * 1.1)}
        self.near(a_year(more, "council_tax"), 3170.0, 0.05)
        self.near(a_year(more, "budget_balance"), 3170.0)
        moved, start = run(tuple(more.items())), run()
        self.assertLess(moved[12]["disposable_income"], start[12]["disposable_income"])
        # Raised in the game's fourth month, about 0.7 points of approval.
        sim = Simulation(load(UK2017), seed=SEED)
        sim.commands[3] = more
        later = sim.run(7)
        self.assertAlmostEqual(later[6]["own_support"] - start[6]["own_support"], -0.007, delta=0.003)

    def test_a_tariff_raises_prices(self):
        # A tariff on the EU raised unemployment by two points, raised output and lowered
        # prices after a year.
        tariff, start = run((("trade_barrier_eu", 0.1),)), run()
        for month in (6, 12, 24):
            self.assertGreater(tariff[month]["consumer_price_index"], start[month]["consumer_price_index"] * 1.003)
            self.assertLess(tariff[month]["real_gdp"], start[month]["real_gdp"])

    def test_rent_controls_lower_rents_and_wind_lowers_emissions(self):
        # Neither did anything.
        self.near(change({"rent_controls": 1}, "rents", 12) / run()[12]["rents"], -0.0098, 0.2)
        start = run()
        wind = run((("onshore_wind", 83333333),))
        self.assertLess(wind[24]["emissions"], start[24]["emissions"] * 0.992)

    def test_the_carbon_price_may_fall_below_its_start(self):
        # Any price below £18 ended the run, as a payment cannot be negative.
        self.assertLess(a_year({"carbon_price": 0}, "budget_balance", 6), 0.0)
        self.assertGreater(a_year({"carbon_price": 0}, "emissions", 6), 0.0)

    def test_overseas_aid(self):
        self.near(-a_year({"aid_share_gni": 0.006}, "aid_change"), 2014.0)
        self.assertGreater(change({"aid_share_gni": 0.006}, "budget_balance"), 0.0)

    def test_universal_credit_taper(self):
        self.near(a_year({"uc_taper": 0.55}, "universal_credit_total"), 1900.0)
        self.assertLess(change({"uc_taper": 0.55}, "poverty_rate"), 0.0)


class SecondBatch(unittest.TestCase):
    near = Yields.near

    def test_capital_gains_tax(self):
        moved, base = long_run({"cgt_higher_rate": 0.3}, "cgt_change")
        self.near((moved - base) * 12 / PENCE_PER_MILLION, -1143.0)
        # Its main effect: gains realised fall, by more than a third for 10 points.
        self.assertLess(run((("cgt_higher_rate", 0.3),))[LONG - 1]["capital_gains_realised"], 0.67)
        # A rise loses money from the first year, as HMRC's reckoner has it (-£540m in its first year).
        self.assertLess(change({"cgt_higher_rate": 0.3}, "cgt_change", 12), 0.0)

    def test_dividend_allowance(self):
        """The law cut it to £2,000 from April 2018 (Finance (No. 2) Act 2017), so the cut is read against a game without it."""
        rows = run()
        self.assertEqual({row["dividend_allowance"] for row in rows[:10]}, {500000})
        self.assertEqual({row["dividend_allowance"] for row in rows[11:LONG]}, {200000})
        kept = Simulation(load(UK2017), seed=SEED, params={"dividend_allowance_2018": 5000}).run(LONG)[-1]
        self.assertEqual(kept["dividend_allowance"], 500000)
        cut = rows[LONG - 1]
        self.near((cut["dividend_tax_change"] / cut["trend_index"] - kept["dividend_tax_change"] / kept["trend_index"]) * 12 / PENCE_PER_MILLION, 810.0)
        self.near(cut["dividend_payers_hit"], 2.27e6)
        # A player's own setting stands through that April.
        self.assertEqual({row["dividend_allowance"] for row in play({4: {"dividend_allowance": 3000}}, 14)[5:]}, {300000})
        # A higher allowance costs money.
        self.assertLess(change({"dividend_allowance": 8000}, "dividend_tax_change", 12), 0.0)

    def test_police_officers(self):
        moved, base = long_run({"police_officers": 133142}, "police_officers_cost")
        self.near((moved - base) * 12 / PENCE_PER_MILLION, 890.0)
        moved, base = long_run({"police_officers": 133142}, "crime_incidents")
        self.near(moved / base - 1.0, -0.28 * 10000 / 123142)
        # Fewer officers, more crime.
        self.assertGreater(change({"police_officers": 113142}, "crime_incidents", 12), 0.0)


class Records(unittest.TestCase):
    """The households' income tax and poverty against the published figures."""
    near = Yields.near

    def test_income_tax_receipts(self):
        self.near(run()[1]["income_tax_total"] * 12 / PENCE_PER_MILLION, 180049.0, 0.05)

    def test_a_penny_on_each_rate(self):
        for lever, value, source in (("basic_rate", 0.21, 3925.0), ("higher_rate", 0.41, 1023.0),  # £1,118m from the reckoner of 2017 (below)
                                     ("additional_rate", 0.46, 126.0)):
            with self.subTest(lever=lever):
                self.near(a_year({lever: value}, "income_tax_total"), source, 0.15)

    def test_the_higher_rate_penny(self):
        # HMRC's ready reckoner of 2017, a full year's yield (the docstring).
        self.near(a_year({"higher_rate": 0.41}, "income_tax_total"), 1200.0 * 180.05 / 193.2, 0.1)

    def test_poverty(self):
        b = run()[1]
        for key, source in (("poverty_rate", 0.16), ("child_poverty_rate", 0.19), ("pensioner_poverty_rate", 0.17)):
            with self.subTest(key=key):
                self.assertAlmostEqual(b[key], source, delta=0.01)


class ThirdBatch(unittest.TestCase):
    near = Yields.near

    def test_working_age_uprating(self):
        # April 2018 is row 11; benefits are paid at the new rates from row 12.
        unfrozen, frozen = run((("working_age_uprating", 1),)), run()
        points = (unfrozen[12]["benefit_cash_index"] / frozen[12]["benefit_cash_index"] - 1.0) * 100
        self.assertGreater(points, 1.0)
        cost = a_year({"working_age_uprating": 1}, "benefits", 12)
        self.near(cost / points, 870.0)
        self.assertLess(change({"working_age_uprating": 1}, "child_poverty_rate", 12), 0.0)
        self.assertLess(change({"working_age_uprating": 1}, "budget_balance", 12), 0.0)

    def test_minimum_unit_price(self):
        self.near(a_year({"minimum_unit_price": 1}, "alcohol_duty_change", 12), -0.03 * 11440.0)
        moved, base = long_run({"minimum_unit_price": 1}, "alcohol_deaths")
        self.near(moved / base - 1.0, -0.134)


class FourthBatch(unittest.TestCase):
    """Each cost or yield within 10% of the published figure, a year on (from month 12:
    2018-19), and its main effect."""

    def near(self, got: float, source: float, share: float = 0.1):
        Yields.near(self, got, source, share)

    def over(self, levers: dict, key: str, year: int) -> float:
        """A money figure's change in a whole year of the game (0 the first), in £m."""
        moved, base = run(tuple(sorted(levers.items()))), run()
        return sum(moved[m][key] - base[m][key] for m in range(12 * year, 12 * year + 12)) / PENCE_PER_MILLION

    def in_the_end(self, levers: dict, key: str) -> float:
        moved, base = long_run(levers, key)
        return moved / base - 1.0

    def test_first_time_buyer_relief(self):
        on = {"first_time_buyer_relief": 1}
        self.near(self.over(on, "first_time_buyer_relief_change", 1), -560.0)
        self.near(self.in_the_end(on, "house_price_target"), 0.003)
        self.assertLess(change(on, "budget_balance", 12), 0.0)

    def test_business_rates(self):
        self.near(self.over({"business_rates_multiplier": 0.479 * 0.991}, "business_rates_change", 1), -240.0)
        self.assertGreater(change({"business_rates_multiplier": 0.5}, "budget_balance", 12), 0.0)

    def test_apprenticeship_levy(self):
        none = {"apprenticeship_levy": 0.0}
        self.near(self.over(none, "apprenticeship_levy_change", 0), -2700.0)
        self.near(self.in_the_end(none, "private_pay_per_worker"), 0.003)

    def test_tax_inspectors(self):
        more = {"tax_inspectors": 1300}
        for year, source in ((1, 135.0), (2, 360.0), (3, 640.0)):
            with self.subTest(year=year):
                self.near(self.over(more, "tax_inspectors_yield", year), source)
        self.assertGreater(self.over(more, "tax_inspectors_cost", 1), 0.0)
        self.assertGreater(self.over(more, "budget_balance", 2), 0.0)

    def test_energy_price_cap(self):
        cap = {"energy_price_cap": 1}
        homes = 27.2e6
        saved = -change(cap, "energy_bills", 12) / run()[12]["consumer_price_index"] * homes / PENCE_PER_MILLION
        self.near(saved, 1000.0)
        self.assertLess(change(cap, "poverty_rate", 12), 0.0)

    def test_national_living_wage(self):
        higher = {"national_living_wage": 8.48}
        self.near(change(higher, "private_pay_per_worker", 12) / run()[12]["private_pay_per_worker"], 0.004)
        self.assertAlmostEqual(change(higher, "unemployment_rate", 12), 0.002, delta=0.0005)
        self.assertAlmostEqual(change(higher, "consumer_price_index", 12), 0.001, delta=0.0005)
        self.near(change(higher, "living_wage_pay_rises", 12), 6e6, 0.15)
        # The low-paid gain it, not everyone: poverty falls among people of working age. (among
        # everyone it moves by less than 0.05 points either way, as the line it is measured by rises.)
        self.assertLess(change(higher, "working_age_poverty_rate", 12), -0.0005)

    def test_flood_defences(self):
        none = {"flood_defences": 0}
        self.near(self.over(none, "flood_defences_cost", 0), -433.0)
        base = run()
        self.near(base[48]["flood_homes_protected"] - base[36]["flood_homes_protected"], 50000.0)
        self.assertLess(self.in_the_end(none, "flood_homes_protected"), -0.4)

    def test_help_to_buy(self):
        closed = {"help_to_buy": 0}
        moved, base = run(tuple(closed.items())), run()
        self.near(-(moved[12]["help_to_buy_unlent"] - moved[0]["help_to_buy_unlent"]) / PENCE_PER_MILLION, -3300.0)
        built = moved[48]["homes_built"] / base[48]["homes_built"] - 1.0
        self.assertLess(built, -0.08)  # 10.7% in the end, over about two years
        self.assertGreater(built, -0.107)
        self.assertGreater(moved[48]["house_prices"], base[48]["house_prices"])


# The sixth batch, whose levers, entries and rows of a group's card have the same names.
SIXTH = ("council_borrowing", "right_to_buy", "public_health_grant", "care_cost_cap", "nurse_bursary", "youth_services",
         "betting_stake", "refugees_resettled", "health_surcharge", "bus_services", "rd_tax_credit")
SEVENTH = ("rough_sleeping_help", "second_home_surcharge", "school_fees_vat", "school_breakfasts", "violence_reduction",
           "prison_places", "clean_air_zones", "plastic_packaging_tax", "bag_charge", "tv_licences",
           "pension_credit_claims", "investment_allowance", "family_visa_income")
EIGHTH = {"loan_repayment_threshold": "tuition_fee_cap", "pupil_premium": "schools", "education_maintenance": "schools",
          "infant_meals": "free_school_meals", "entrepreneurs_relief": "capital_gains_tax", "insurance_premium_tax": "vat",
          "digital_services_tax": "corporation_tax", "employment_allowance": "employer_ni",
          "spare_room_rule": "local_housing_allowance", "sickness_top_up": "disability_rules",
          "carers_allowance": "disability_rules", "social_rents": "housing", "legal_aid": "policing",
          "post_study_visa": "visa_threshold", "high_speed_2": "transport"}
# Those of the seventh and eighth that stand on the card of an older policy, and that policy.
JOINED = {"prison_places": "policing", "violence_reduction": "youth_services", "rough_sleeping_help": "housing",
          "second_home_surcharge": "first_time_buyer_relief", "school_fees_vat": "vat", "investment_allowance": "corporation_tax",
          "family_visa_income": "visa_threshold", **EIGHTH}


class Batch(unittest.TestCase):
    """What a batch's checks share: a run with a policy and without, over several seeds."""
    SEEDS = (2017, 1, 2, 3, 4, 5)

    def pairs(self, levers: dict):
        """Each seed's run with the levers and without."""
        return list(zip(side_by_side(self.SEEDS, tuple(sorted(levers.items()))), side_by_side(self.SEEDS)))

    def between(self, got: float, low: float, high: float):
        self.assertGreaterEqual(got, low)
        self.assertLessEqual(got, high)

    def year(self, moved: list, base: list, keys: tuple, year: int) -> float:
        """What the money figures change in a whole year of the game (0 the first), in £m."""
        months = range(12 * year, 12 * year + 12)
        return sum(moved[m][k] - base[m][k] for m in months for k in keys) / PENCE_PER_MILLION


class FifthBatch(Batch):
    """Each cost or yield, and each main effect, in a range about its source over several seeds."""

    def test_two_child_limit(self):
        cost = ("universal_credit_total", "two_child_bill_change")
        for moved, base in self.pairs({"uc_child_limit": 4}):
            for year, source in enumerate((315.0, 700.0, 1055.0, 1365.0)):
                self.between(self.year(moved, base, cost, year), 0.7 * source, 1.35 * source)
            self.assertLess(self.year(moved, base, ("budget_balance",), 3), -500.0)
            self.between(moved[48]["child_poverty_rate"] - base[48]["child_poverty_rate"], -0.022, -0.007)

    def test_benefit_cap(self):
        for moved, base in self.pairs({"benefit_cap": 1}):
            self.between(self.year(moved, base, ("benefit_cap_cost",), 0), 140.0, 170.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -80.0)
            self.assertEqual(round(base[0]["households_capped"]), 68079)
            self.assertEqual(round(moved[0]["households_capped"]), 20124)
        for moved, base in self.pairs({"benefit_cap": 0}):
            self.between(self.year(moved, base, ("benefit_cap_cost",), 0), 200.0, 245.0)
            self.assertEqual(moved[12]["households_capped"], 0.0)

    def test_local_housing_allowance(self):
        # The third year of the game is May 2019 to April 2020.
        for moved, base in self.pairs({"local_housing_allowance": 1}):
            self.between(self.year(moved, base, ("housing_benefit_total",), 2), 400.0, 600.0)
            self.between(self.year(moved, base, ("housing_benefit_total",), 3), 650.0, 1000.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 2), -200.0)
            self.between(moved[48]["homelessness"] - base[48]["homelessness"], -5100.0, -1500.0)
            self.assertLess(moved[48]["poverty_rate"], base[48]["poverty_rate"])

    def test_bank_taxes(self):
        for levers, key, source in (({"bank_surcharge": 0.0}, "bank_surcharge_change", -1800.0),
                                    ({"bank_levy": 0.0}, "bank_levy_change", -2800.0)):
            for moved, base in self.pairs(levers):
                self.between(self.year(moved, base, (key,), 0) / source, 0.95, 1.1)
                self.between(self.year(moved, base, ("budget_balance",), 0) / source, 0.8, 1.2)
                self.between(moved[36]["business_confidence"] - base[36]["business_confidence"], 0.3, 1.2)
                self.assertGreater(moved[36]["business_investment"], base[36]["business_investment"])

    def test_maintenance_grants(self):
        for moved, base in self.pairs({"maintenance_grant": 3489}):
            # Seven eighths of students have the grant by the fourth year.
            self.between(self.year(moved, base, ("maintenance_grants_cost",), 3), 1600.0, 2200.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 3), -1300.0)
            self.between((moved[48]["graduate_debt"] - base[48]["graduate_debt"]) / 100.0, -6900.0, -5600.0)
            # The loans are not lent, so the debt hardly moves.
            self.assertLess(abs(moved[48]["debt_to_gdp"] - base[48]["debt_to_gdp"]), 0.001)

    def test_rail_fares(self):
        # Fares rise once in the game's first year, in January 2018: a year from the summer after.
        for moved, base in self.pairs({"rail_fare_rise": -0.058}):
            cost = 12 * (moved[18]["rail_fares_cost"] - base[18]["rail_fares_cost"]) / PENCE_PER_MILLION
            self.between(cost, 110.0, 210.0)
            self.between(moved[18]["rail_journeys"] / base[18]["rail_journeys"] - 1.0, 0.035, 0.048)
            self.assertLess(self.year(moved, base, ("budget_balance",), 2), -200.0)

    def test_motorways_and_main_roads(self):
        for moved, base in self.pairs({"strategic_roads": 400_000_000}):
            spent = self.year(moved, base, ("strategic_roads_cost",), 0)
            self.between(spent, 2400.0, 2700.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -1500.0)
            # Four years of £2.5bn more is a little over the £9.4bn that saves 1.9%, much of it still being built.
            self.between(moved[48]["congestion"] / base[48]["congestion"] - 1.0, -0.019, -0.006)


class DisabilityBenefits(Batch):
    """Who has disability benefits, and the rules on who qualifies (tools/uk/new_policies.py)."""

    def test_who_has_them(self):
        """DWP, Households Below Average Income 2016/17, tables 5.3db and 5.9db (read): of working-age adults in
        families with disability benefits 20%, 32%, 27%, 14% and 7% are in each fifth of incomes before housing costs,
        and 16% are below the poverty line. IFS WP22/24, table 1 (read): two in ten have children."""
        sim = Simulation(load(UK2017), seed=2017)
        first = sim.step()
        income, weight, people, adults, pensioners, amount = (sim.column(k) for k in (
            "equivalised_income", "household_weight", "people", "adults", "pensioners", "disability_benefits"))
        everyone = sum(w * p for w, p in zip(weight, people))
        fifths, below, poor = [0.0] * 5, 0.0, 0.0
        for i in sorted(range(len(income)), key=income.__getitem__):
            if amount[i] > 0:
                here = weight[i] * (adults[i] - pensioners[i])
                fifths[min(int(below * 5 / everyone), 4)] += here
                poor += here * (income[i] < first["poverty_line"])
            below += weight[i] * people[i]
        for got, source in zip(fifths, (0.20, 0.32, 0.27, 0.14, 0.07)):
            self.assertAlmostEqual(got / sum(fifths), source, delta=0.05)
        self.assertAlmostEqual(poor / sum(fifths), 0.16, delta=0.05)

    def test_a_stricter_test(self):
        # DWP (2025; read): 200,000 more people in poverty before housing costs, to the nearest 50,000. £3.5bn in
        # 2029-30 is £2.2bn at 2017's pay, nine tenths of it by the fourth year.
        for moved, base in self.pairs({"disability_rules": 0}):
            saved = -sum(moved[m]["disability_benefits_total"] - base[m]["disability_benefits_total"] for m in range(48, 60)) / PENCE_PER_MILLION
            self.assertGreater(saved, 1800.0)
            self.assertLess(saved, 2500.0)
            more = [(moved[m]["poverty_rate"] - base[m]["poverty_rate"]) * base[m]["population_total"] for m in range(48, 60)]
            self.assertGreater(sum(more) / 12, 125e3)
            self.assertLess(sum(more) / 12, 275e3)
            self.assertGreater(moved[59]["budget_balance"], base[59]["budget_balance"])
            # It builds up as cases are reviewed.
            self.assertLess(-(moved[6]["disability_benefits_total"] - base[6]["disability_benefits_total"]) * 12 / PENCE_PER_MILLION, 900.0)

    def test_the_wider_rule(self):
        # DWP's equality analysis of 2017 (in Mind, 2020; read): 164,000 people, £39 a week: £334m a year.
        for moved, base in self.pairs({"disability_rules": 2}):
            cost = sum(moved[m]["disability_benefits_total"] - base[m]["disability_benefits_total"] for m in range(48, 60)) / PENCE_PER_MILLION
            self.assertGreater(cost, 260.0)
            self.assertLess(cost, 400.0)
            self.assertLess(moved[59]["budget_balance"], base[59]["budget_balance"])


class SixthBatch(Batch):
    """Each cost or yield, and each main effect, in a range about its source over several seeds."""

    def test_council_borrowing(self):
        # HM Treasury, Budget 2018: £385m, £850m, £855m, £1,235m and £1,235m. OBR, October 2018: 9,000 homes in five and a half years.
        for moved, base in self.pairs({"council_borrowing": 1}):
            spent = [self.year(moved, base, ("council_building_cost",), year) for year in range(4)]
            for got, source in zip(spent, (385.0, 850.0, 855.0, 1235.0)):
                self.between(got, 0.8 * source, 1.25 * source)
            self.assertLess(self.year(moved, base, ("budget_balance",), 3), -700.0)
            # Four years of the five and a half, the slowest first.
            self.between(sum(moved[m]["homes_built"] - base[m]["homes_built"] for m in range(48)) / 12, 5000.0, 7500.0)
            self.assertLess(moved[48]["homelessness"], base[48]["homelessness"])

    def test_right_to_buy(self):
        for level, receipts, sold in ((0, 1093.3, 0.0), (1, 1093.3 - 308.7, 2638.0)):
            for moved, base in self.pairs({"right_to_buy": level}):
                self.between(self.year(moved, base, ("right_to_buy_cost",), 2) / receipts, 0.95, 1.15)
                self.assertLess(self.year(moved, base, ("budget_balance",), 2), -0.7 * receipts)
                self.assertAlmostEqual(base[36]["council_homes_sold"], 13416.0, delta=1.0)
                self.assertAlmostEqual(moved[36]["council_homes_sold"], sold, delta=100.0)

    def test_public_health_grant(self):
        # £1bn a year more: a quarter of a year of healthy life in the end, over about three years.
        for moved, base in self.pairs({"public_health_grant": 358_333_333}):
            self.between(self.year(moved, base, ("public_health_cost",), 0), 980.0, 1060.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -600.0)
            self.between(moved[48]["healthy_life_expectancy"] - base[48]["healthy_life_expectancy"], 0.12, 0.26)

    def test_care_cost_cap(self):
        # £3.2bn on 2015/16's care, £4.0bn on 2020/21's.
        for moved, base in self.pairs({"care_cost_cap": 1}):
            self.between(self.year(moved, base, ("care_cap_cost",), 3), 3400.0, 4100.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 3), -2800.0)
            self.between(moved[48]["care_home_residents_paid"] - base[48]["care_home_residents_paid"], 115e3, 125e3)

    def test_nurse_bursary(self):
        for moved, base in self.pairs({"nurse_bursary": 1}):
            # Seven eighths of students have it by the fourth year.
            self.between(self.year(moved, base, ("nurse_bursary_cost",), 3), 700.0, 950.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 3), -550.0)
            self.assertAlmostEqual(base[12]["student_nurses"], 22045.0, delta=60.0)
            self.assertAlmostEqual(base[24]["student_nurses"], 21745.0, delta=150.0)
            self.assertAlmostEqual(moved[24]["student_nurses"], 22630.0, delta=1.0)

    def test_youth_services(self):
        # £416m a year more, at 167 crimes for each £1m: 69,500 in the end.
        for moved, base in self.pairs({"youth_services": 69_400_000}):
            self.between(self.year(moved, base, ("youth_services_cost",), 0), 405.0, 440.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -250.0)
            self.between(moved[48]["crime_incidents"] - base[48]["crime_incidents"], -80e3, -50e3)

    def test_betting_stake(self):
        for level, duty, losses in ((1, -91.0, -170.0), (2, -245.0, -540.0)):
            for moved, base in self.pairs({"betting_stake": level}):
                self.between(self.year(moved, base, ("betting_duty_change",), 3) / duty, 0.9, 1.15)
                self.assertLess(self.year(moved, base, ("budget_balance",), 3), 0.7 * duty)
                self.assertAlmostEqual((moved[12]["betting_losses"] - base[12]["betting_losses"]) / PENCE_PER_MILLION, losses, delta=1.0)

    def test_refugee_resettlement(self):
        # 5,000 more a year, £17,340 each a year for five years: the third year has about 10,000 to 13,000 of them.
        for moved, base in self.pairs({"refugees_resettled": 10_600}):
            self.between(self.year(moved, base, ("refugees_cost",), 2), 150.0, 230.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 2), -50.0)
            self.between(moved[36]["net_migration_annual"] - base[36]["net_migration_annual"], 4000.0, 5500.0)

    def test_health_surcharge(self):
        for moved, base in self.pairs({"health_surcharge": 400}):
            self.between(self.year(moved, base, ("health_surcharge_change",), 1), 190.0, 225.0)
            self.assertGreater(self.year(moved, base, ("budget_balance",), 1), 140.0)
            self.between(moved[36]["net_migration_annual"] - base[36]["net_migration_annual"], -1200.0, -800.0)

    def test_bus_services(self):
        # £100m is 42 million miles, 4.8% of those outside London: 2.3% more journeys there in a year and 3.9% in the end.
        for moved, base in self.pairs({"bus_services": 30_333_333}):
            self.between(self.year(moved, base, ("bus_services_cost",), 0), 98.0, 108.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -70.0)
            self.between((moved[12]["bus_journeys"] - base[12]["bus_journeys"]) / 2.13e9, 0.019, 0.028)
            self.between((moved[48]["bus_journeys"] - base[48]["bus_journeys"]) / 2.13e9, 0.034, 0.042)
        for moved, base in self.pairs({"bus_fare_cap": 2}):
            self.assertGreater(moved[24]["bus_journeys"], base[24]["bus_journeys"])

    def test_research_tax_credit(self):
        for moved, base in self.pairs({"rd_tax_credit": 0.12}):
            self.between(self.year(moved, base, ("rd_tax_credit_cost",), 0), 50.0, 90.0)
            cost = self.year(moved, base, ("rd_tax_credit_cost",), 3)
            self.between(cost, 160.0, 195.0)
            # Without the interest on the Bank's reserves: Bank Rate moves in steps, and a step a month sooner or
            # later is about £90m, as much as this policy.
            self.assertLess(self.year(moved, base, ("budget_balance", "reserves_interest"), 1), -80.0)
            more = sum((moved[m]["research_development"] - base[m]["research_development"]) * base[m]["gdp"] for m in range(36, 48)) / PENCE_PER_MILLION
            self.between(more / cost, 2.2, 3.0)

    def test_someone_is_for_or_against_each(self):
        sim = Simulation(load(UK2017), seed=2017, levers={
            "council_borrowing": 1, "right_to_buy": 0, "public_health_grant": 0, "care_cost_cap": 1, "nurse_bursary": 1,
            "youth_services": 0, "betting_stake": 2, "refugees_resettled": 20000, "health_surcharge": 1000,
            "bus_services": 0, "rd_tax_credit": 0.25})
        sim.run(12)
        for key in SIXTH:
            with self.subTest(key=key):
                self.assertGreater(max(abs(float(x)) for x in sim.column(f"group_law_{key}")), 0.002)


class SeventhBatch(Batch):
    """Each cost or yield, and each main effect, in a range about its source over several seeds. Money is at 2017's money
    income, as the sources are scaled in tools/uk/new_policies.py."""

    def test_rough_sleeping_help(self):
        # £30m a year, 1,321 fewer (Ministry of Housing, 2019).
        for moved, base in self.pairs({"rough_sleeping_help": 2_500_000}):
            self.between(self.year(moved, base, ("rough_sleeping_cost",), 0), 29.0, 32.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -15.0)
            self.assertAlmostEqual(base[24]["rough_sleepers"], 4751.0, delta=1.0)
            self.between(moved[24]["rough_sleepers"] - base[24]["rough_sleepers"], -1400.0, -1200.0)

    def test_second_home_surcharge(self):
        # 5%: £205m a year more and 26,000 fewer purchases (HM Treasury, 2024). None: the £1.75bn it brings in (HMRC, 2018).
        for level, change, purchases in ((0.05, 205.0, -26e3), (0.0, -1748.0, 39e3)):
            for moved, base in self.pairs({"second_home_surcharge": level}):
                self.between(self.year(moved, base, ("second_home_change",), 0) / change, 0.9, 1.15)
                self.between(self.year(moved, base, ("budget_balance",), 0) / change, 0.6, 1.2)
                self.between((moved[48]["second_home_purchases"] - base[48]["second_home_purchases"]) / purchases, 0.9, 1.05)

    def test_school_fees_vat(self):
        # £1.31bn a year; 3% to 7% of 565,000 pupils leave in the end, at £82m to £245m (Institute for Fiscal Studies, 2023).
        for moved, base in self.pairs({"school_fees_vat": 0.2}):
            self.between(self.year(moved, base, ("school_fees_vat_receipts",), 0), 1250.0, 1400.0)
            self.between(self.year(moved, base, ("private_pupils_cost",), 3), 80.0, 200.0)
            self.assertGreater(self.year(moved, base, ("budget_balance",), 1), 900.0)
            self.between(moved[48]["private_pupils"] / base[48]["private_pupils"] - 1.0, -0.05, -0.03)

    def test_school_breakfasts(self):
        # £174m a year (FFT Education Datalab, 2017); 0.88 half-days a pupil on 14.4 (Magic Breakfast evaluation, 2016).
        for moved, base in self.pairs({"school_breakfasts": 1}):
            self.between(self.year(moved, base, ("school_breakfasts_cost",), 1), 160.0, 195.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 1), -90.0)
            self.between((moved[24]["primary_absence"] - base[24]["primary_absence"]) * 360, -0.92, -0.8)

    def test_violence_reduction(self):
        # £71m a year: 859 fewer hospital stays a year, and no sure effect on crime (Home Office, 2023).
        for moved, base in self.pairs({"violence_reduction": 5_916_667}):
            self.between(self.year(moved, base, ("violence_reduction_cost",), 0), 69.0, 76.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -40.0)
            self.between(moved[36]["violence_stays"] - base[36]["violence_stays"], -900.0, -750.0)
            self.between(moved[36]["crime_incidents"] / base[36]["crime_incidents"] - 1.0, -0.001, 0.001)

    def test_prison_places(self):
        # £500m a year is 2,135 places a year, some two and a half years later.
        for moved, base in self.pairs({"prison_places": 41_666_667}):
            self.between(self.year(moved, base, ("prison_places_cost",), 0), 495.0, 530.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -300.0)
            self.assertLess(moved[12]["prison_places_open"], 600.0)
            self.between(moved[48]["prison_places_open"], 3000.0, 5500.0)
            self.assertAlmostEqual(base[0]["prisoners_crowded"], 0.245, delta=0.001)
            self.between(moved[48]["prisoners_crowded"] - base[48]["prisoners_crowded"], -0.065, -0.03)
        for moved, base in self.pairs({"sentencing": 4}):
            self.assertGreater(moved[36]["prisoners_crowded"], base[36]["prisoners_crowded"] + 0.03)

    def test_clean_air_zones(self):
        # £25m a year; 8.6 micrograms in half of the areas from the third year (Defra, 2017).
        for moved, base in self.pairs({"clean_air_zones": 1}):
            self.between(self.year(moved, base, ("clean_air_cost",), 0), 24.0, 27.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -10.0)
            self.assertAlmostEqual(moved[18]["roadside_no2"], base[18]["roadside_no2"])
            self.between(moved[36]["roadside_no2"] - base[36]["roadside_no2"], -4.4, -4.0)
            for month, source in ((0, 50.6), (24, 45.7), (48, 40.4)):  # Table C.1, with nothing more done
                self.assertAlmostEqual(base[month]["roadside_no2"], source, delta=1.0)

    def test_plastic_packaging_tax(self):
        # £193m a year and 200,000 tonnes of carbon a year (HMRC).
        for moved, base in self.pairs({"plastic_packaging_tax": 200}):
            self.between(self.year(moved, base, ("plastic_tax_receipts",), 0), 185.0, 205.0)
            self.assertGreater(self.year(moved, base, ("budget_balance",), 0), 120.0)
            self.between((moved[36]["emissions"] - base[36]["emissions"]) * 12, -260e3, -150e3)

    def test_carrier_bag_charge(self):
        # Defra, 2021: 4,002 million bags in 2019 and 1,349 million in the fourth year of 10p at every shop.
        for moved, base in self.pairs({"bag_charge": 1}):
            self.between(moved[48]["carrier_bags"] / base[48]["carrier_bags"], 0.27, 0.37)
            self.assertLess(self.year(moved, base, ("carrier_bag_emissions",), 3), 0.0)
            self.between(self.year(moved, base, ("carrier_bag_vat",), 0), 13.0, 17.0)

    def test_tv_licences(self):
        # £461m and £580m a year saved (Frontier Economics, 2018, at 2017's money income).
        for level, saved in ((1, 461.0), (0, 580.0)):
            for moved, base in self.pairs({"tv_licences": level}):
                self.between(-self.year(moved, base, ("tv_licences_cost",), 0) / saved, 0.97, 1.08)
                self.assertGreater(self.year(moved, base, ("budget_balance",), 0), 0.5 * saved)
                self.between(moved[12]["pensioner_poverty_rate"] - base[12]["pensioner_poverty_rate"], 0.0, 0.01)

    def test_pension_credit_claims(self):
        # Three quarters of £2.5bn a year (DWP) and of the 450,000 people (Independent Age).
        for moved, base in self.pairs({"pension_credit_claims": 1}):
            self.between(self.year(moved, base, ("pension_credit_cost",), 1), 1700.0, 2100.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 1), -1200.0)
            fewer = [(moved[36][k] - base[36][k]) * people for k, people in (("pensioner_poverty_rate", 11.9e6), ("poverty_rate", 65.6e6))]
            for got in fewer:
                self.between(got, -380e3, -290e3)

    def test_investment_allowance(self):
        # £1m: £215m, then £600m (Budget 2018), about £800m in the end. £25,000: £740m a year in the end.
        for moved, base in self.pairs({"investment_allowance": 1_000_000}):
            for year, source in enumerate((-215.0, -600.0)):
                self.between(self.year(moved, base, ("investment_allowance_change",), year) / source, 0.85, 1.3)
            self.assertLess(self.year(moved, base, ("budget_balance",), 1), -400.0)
            self.between(moved[48]["business_investment"] / base[48]["business_investment"] - 1.0, 0.0005, 0.003)
        for moved, base in self.pairs({"investment_allowance": 25_000}):
            self.between(self.year(moved, base, ("investment_allowance_change",), 3), 650.0, 850.0)
            self.assertLess(moved[48]["business_investment"], base[48]["business_investment"])

    def test_family_visa_income(self):
        # 9,388 visas in the first year of the rule, nine tenths of whom stay (Migration Observatory; Migration Advisory Committee).
        for level, low, high in ((0, 7000.0, 9000.0), (30_000, -17000.0, -12000.0)):
            for moved, base in self.pairs({"family_visa_income": level}):
                self.between(moved[48]["net_migration_annual"] - base[48]["net_migration_annual"], low, high)
        for moved, base in self.pairs({"family_visa_income": 0}):
            self.between(self.year(moved, base, ("family_visa_cost",), 3), 35.0, 65.0)

    def test_someone_is_for_or_against_each(self):
        sim = Simulation(load(UK2017), seed=2017, levers={
            "rough_sleeping_help": 8_000_000, "second_home_surcharge": 0.08, "school_fees_vat": 0.2, "school_breakfasts": 1,
            "violence_reduction": 12_000_000, "prison_places": 83_333_333, "clean_air_zones": 1, "plastic_packaging_tax": 400,
            "bag_charge": 1, "tv_licences": 0, "pension_credit_claims": 1, "investment_allowance": 1_000_000, "family_visa_income": 40_000})
        sim.run(12)
        for key in SEVENTH:
            with self.subTest(key=key):
                self.assertGreater(max(abs(float(x)) for x in sim.column(f"group_law_{JOINED.get(key, key)}")), 0.002)


class EighthBatch(Batch):
    """The same for the eighth batch."""

    def test_loan_repayment_threshold(self):
        # £2.3bn a year for £25,000 (IFS, 2017).
        for moved, base in self.pairs({"loan_repayment_threshold": 25_000}):
            self.between(self.year(moved, base, ("loan_threshold_cost",), 0), 2250.0, 2450.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -1500.0)

    def test_pupil_premium(self):
        # £2,174m a year in 2017-18 (DfE).
        for level, sign in ((0, -1), (2640, 1)):
            for moved, base in self.pairs({"pupil_premium": level}):
                self.between(sign * self.year(moved, base, ("pupil_premium_cost",), 0), 2100.0, 2300.0)
                self.assertLess(sign * self.year(moved, base, ("budget_balance",), 0), -1300.0)
                self.between(sign * (moved[48]["school_attainment"] - base[48]["school_attainment"]), 0.001, 0.006)

    def test_sixth_form_allowance(self):
        # £374m a year, 8,100 places at £4,644, and 0.7 to 0.9 points more in full-time education (DfE).
        cost = ("education_maintenance_cost", "education_places_cost")
        for moved, base in self.pairs({"education_maintenance": 30}):
            self.between(self.year(moved, base, cost, 1), 390.0, 450.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 1), -150.0)
            self.assertAlmostEqual(base[0]["students_16_17"], 0.8245, delta=0.001)
            self.between(moved[36]["students_16_17"] - base[36]["students_16_17"], 0.007, 0.009)

    def test_infant_meals(self):
        # £649m a year (DfE); a third had a school lunch when they paid, 85% when it was free (ISER).
        for moved, base in self.pairs({"infant_meals": 0}):
            self.between(-self.year(moved, base, ("infant_meals_cost",), 0), 630.0, 690.0)
            self.assertGreater(self.year(moved, base, ("budget_balance",), 0), 350.0)
            self.between(moved[12]["infant_lunches"] - base[12]["infant_lunches"], -0.56, -0.49)
        # Nothing is saved while every pupil of every age has a free meal.
        for moved, base in zip(self.pairs({"infant_meals": 0, "free_school_meals": 2}), self.pairs({"free_school_meals": 2})):
            self.assertEqual(self.year(moved[0], base[0], ("infant_meals_cost",), 0), 0.0)

    def test_entrepreneurs_relief(self):
        # A £1m limit: £215m, £1,120m, £1,470m and £1,670m (Budget 2020), at 2017's money income.
        for moved, base in self.pairs({"entrepreneurs_relief": 1_000_000}):
            for year, source in enumerate((195.0, 975.0, 1240.0, 1360.0)):
                self.between(self.year(moved, base, ("entrepreneurs_relief_change",), year) / source, 0.85, 1.3)
            self.assertGreater(self.year(moved, base, ("budget_balance",), 2), 700.0)

    def test_insurance_premium_tax(self):
        # £840m a year for two points (Autumn Statement 2016), passed on to prices.
        for level, sign in ((0.10, -1), (0.14, 1)):
            for moved, base in self.pairs({"insurance_premium_tax": level}):
                self.between(sign * self.year(moved, base, ("insurance_premium_change",), 0), 790.0, 880.0)
                self.assertGreater(sign * self.year(moved, base, ("budget_balance",), 0), 450.0)
                self.between(sign * (moved[24]["consumer_price_index"] - base[24]["consumer_price_index"]), 0.0002, 0.0015)

    def test_digital_services_tax(self):
        # £370m in 2021-22 at 2% (Budget 2018), £320m at 2017's money income.
        for moved, base in self.pairs({"digital_services_tax": 0.02}):
            self.between(self.year(moved, base, ("digital_services_receipts",), 0), 305.0, 345.0)
            self.assertGreater(self.year(moved, base, ("budget_balance",), 0), 180.0)

    def test_employment_allowance(self):
        # £670m for the £1,000 below £3,000 (Summer Budget 2015); above it about £480m (Budgets 2018 and 2020).
        for level, low, high in ((2000, 600.0, 740.0), (4000, -530.0, -430.0)):
            for moved, base in self.pairs({"employment_allowance": level}):
                self.between(self.year(moved, base, ("employer_ni_total",), 0), low, high)
                self.assertGreater(self.year(moved, base, ("budget_balance",), 0) / (low + high), 0.25)

    def test_spare_room_rule(self):
        # £320m in 2017-18 from 414,000 homes (DWP, written answers of October 2017 and April 2019; read).
        for moved, base in self.pairs({"spare_room_rule": 1}):
            self.between(self.year(moved, base, ("housing_benefit_total",), 0), 300.0, 360.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 0), -100.0)

    def test_sickness_top_up(self):
        # £55m, £225m, £445m and £640m a year (Summer Budget 2015), at 2017's money income.
        for moved, base in self.pairs({"sickness_top_up": 1}):
            for year, source in enumerate((55.0, 217.0, 415.0, 577.0)):
                self.between(self.year(moved, base, ("disability_benefits_total",), year) - source, -40.0, 40.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 3), -200.0)

    def test_carers_allowance(self):
        # £43m a year for each £1 a week: 826,000 people in 2017-18 (DWP, benefit tables of 2019; read).
        for level, sign in ((72.7, 1), (52.7, -1)):
            for moved, base in self.pairs({"carers_allowance": level}):
                self.between(sign * self.year(moved, base, ("disability_benefits_total",), 0), 380.0, 460.0)
                self.assertLess(sign * self.year(moved, base, ("budget_balance",), 0), -150.0)

    def test_social_rents(self):
        # £400m a year for each of the two Aprils left (Summer Budget 2015); 1,400 homes a year for each (OBR, July 2015).
        for moved, base in self.pairs({"social_rents": 1}):
            self.assertEqual(self.year(moved, base, ("social_rents_cost",), 0), 0.0)
            self.between(self.year(moved, base, ("social_rents_cost",), 1), 380.0, 440.0)
            self.between(self.year(moved, base, ("social_rents_cost",), 3), 800.0, 920.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 3), -500.0)
            self.between(moved[48]["homes_built"] - base[48]["homes_built"], 1200.0, 2800.0)

    def test_legal_aid(self):
        # £250m a year and 260,000 cases (Ministry of Justice, 2019).
        for moved, base in self.pairs({"legal_aid": 1}):
            self.between(self.year(moved, base, ("legal_aid_cost",), 1), 235.0, 275.0)
            self.assertLess(self.year(moved, base, ("budget_balance",), 1), -80.0)
            self.assertAlmostEqual(base[0]["legal_aid_cases"], 140708.0, delta=1.0)
            self.between(moved[36]["legal_aid_cases"] - base[36]["legal_aid_cases"], 240e3, 262e3)

    def test_post_study_visa(self):
        # Two years of 67,600 applications and 55,000 more students (Home Office, 2021): 190,000 people in the end.
        for moved, base in self.pairs({"post_study_visa": 1}):
            self.between(moved[24]["net_migration_annual"] - base[24]["net_migration_annual"], 25e3, 50e3)
            self.between(moved[48]["population_total"] - base[48]["population_total"], 95e3, 190e3)
            self.assertLess(moved[48]["net_migration_annual"] - base[48]["net_migration_annual"],
                            moved[24]["net_migration_annual"] - base[24]["net_migration_annual"])
            self.between(self.year(moved, base, ("post_study_cost",), 3), 400.0, 700.0)

    def test_high_speed_2(self):
        # £1.9bn in 2017-18 and £2.6bn in 2018-19 (DfT).
        for moved, base in self.pairs({"high_speed_2": 0}):
            self.between(-self.year(moved, base, ("high_speed_2_change",), 0), 1850.0, 2500.0)
            self.between(-self.year(moved, base, ("high_speed_2_change",), 1), 2450.0, 2750.0)
            self.assertGreater(self.year(moved, base, ("budget_balance",), 1), 1500.0)
            self.assertLess(moved[6]["gdp"], base[6]["gdp"])

    def test_someone_is_for_or_against_each(self):
        # Several share a card, whose row adds them up: each is moved alone.
        levels = {"loan_repayment_threshold": 25_000, "pupil_premium": 2640, "education_maintenance": 30, "infant_meals": 0,
                             "entrepreneurs_relief": 1_000_000, "insurance_premium_tax": 0.2, "digital_services_tax": 0.06,
                             "employment_allowance": 6000, "spare_room_rule": 1, "sickness_top_up": 1, "carers_allowance": 100,
                             "social_rents": 1, "legal_aid": 1, "post_study_visa": 1, "high_speed_2": 0}

        def law(model, lever: str) -> float:
            sim = Simulation(model, seed=2017, levers={lever: levels[lever]})
            sim.run(12)
            return max(abs(float(x)) for x in sim.column(f"group_law_{EIGHTH[lever]}"))
        laws = dict(zip(levels, run_side_by_side(UK2017, levels, law)))
        for lever in levels:
            with self.subTest(lever=lever):
                self.assertGreater(laws[lever], 0.002)

    def test_each_starts_as_it_was_in_june_2017(self):
        start = {"loan_repayment_threshold": 21_000, "pupil_premium": 1320, "education_maintenance": 0, "infant_meals": 1,
                 "entrepreneurs_relief": 10_000_000, "insurance_premium_tax": 0.12, "digital_services_tax": 0.0,
                 "employment_allowance": 3000, "spare_room_rule": 0, "sickness_top_up": 0, "carers_allowance": 62.7,
                 "social_rents": 0, "legal_aid": 0, "post_study_visa": 0, "high_speed_2": 1}
        self.assertEqual(set(start), set(EIGHTH))
        for lever, level in start.items():
            self.assertEqual(load(UK2017).symbols[lever].spec["default"], level, lever)


class ChildPoverty(Batch):
    """What the records of households cannot show of who is poor, by published estimates."""

    def test_it_rises_as_the_two_child_limit_reaches_more_children(self):
        # DWP, November 2025: 1.7 points of child poverty in the limit's tenth year, some 0.8 in its fifth.
        poor = "wsum(household, select(({}) / equivalence < poverty_line, children, 0)) / wsum(household, children)"

        def rates(model, seed: int) -> list[float]:
            """The rate, and the rate of the records alone: in the first month, and in the 54th against the second."""
            sim = Simulation(model, seed=seed)
            out = []
            for months in (1, 53):
                rows = sim.run(months)
                out += [rows[0]["child_poverty_rate"], rows[-1]["child_poverty_rate"], sim.evaluate(poor.format("net_income"))]
            return out
        for _, first, first_records, second, last, last_records in run_side_by_side(UK2017, self.SEEDS, rates):
            self.assertAlmostEqual(first, first_records, delta=0.0005)
            self.between(last - last_records, 0.004, 0.013)
            self.assertGreater(last, second + 0.01)

    def test_a_looser_benefit_cap_lowers_it(self):
        # A DWP memo of 2015: 40,000 children under the lower cap, on top of 50,000 under the first, of about 13.8 million.
        for level, children in ((1, 40e3), (0, 90e3)):
            for moved, base in self.pairs({"benefit_cap": level}):
                fewer = [(base[m]["child_poverty_rate"] - moved[m]["child_poverty_rate"]) * 13.8e6 for m in range(12, 48)]
                self.between(sum(fewer) / 36 / children, 0.8, 1.3)
                self.assertLess(moved[24]["poverty_rate"], base[24]["poverty_rate"])


class Homes(unittest.TestCase):
    """Rents and house prices read all the homes there are: 1% more lowers rents 1.5% to 2%
    (Mulheirn, UK Collaborative Centre for Housing Evidence, 2019; read) and prices about 2% (Ministry of
    Housing, April 2018; read)."""

    def test_rents_and_prices_follow_the_stock(self):
        # Eight years on: by then Bank Rate, which moves house prices too, is back where it was.
        moved, base = (run(levers)[96] for levers in ((("planning_rules", 3),), ()))
        stock = moved["homes_extra"]
        self.assertGreater(stock, 0.003)
        rents = moved["rents"] / moved["consumer_price_index"] / (base["rents"] / base["consumer_price_index"]) - 1.0
        self.assertGreater(-rents / stock, 1.4)
        self.assertLess(-rents / stock, 2.1)
        prices = moved["house_price_target"] / moved["consumer_price_index"] / (base["house_price_target"] / base["consumer_price_index"]) - 1.0
        self.assertGreater(-prices / stock, 1.4)
        self.assertLess(-prices / stock, 2.3)

    def test_one_year_of_extra_building_moves_rents_little(self):
        # A tenth more homes for a year, 22,000, is 0.09% of 23.9 million: rents 0.2% lower at most.
        moved = change({"planning_rules": 3}, "rents", 12) / run()[12]["rents"]
        self.assertLess(moved, 0.0)
        self.assertGreater(moved, -0.002)


class Faults(unittest.TestCase):
    def test_unemployment_benefit_raises_unemployment(self):
        # Twice the benefit lengthens spells: unemployment rises within a year, by 0.5 to 2 points
        # (an elasticity of spells to benefits of about 0.4; tools/uk/years/2017.toml).
        b = load(UK2017).symbols["benefit_per_unemployed"].spec["default"]
        rise = change({"benefit_per_unemployed": 2 * b}, "unemployment_rate", 12)
        self.assertGreater(rise, 0.005)
        self.assertLess(rise, 0.02)

    def test_the_carbon_price_starts_at_the_floor(self):
        self.assertEqual(load(UK2017).symbols["carbon_price"].spec["default"], 18)
        # £22 more a tonne on power stations' emissions, about 69 million tonnes a year.
        power = run()[1]["power_emissions"] * 12
        self.assertAlmostEqual(a_year({"carbon_price": 40}, "budget_balance") / (22 * power / 1e6), 1.0, delta=0.2)
        self.assertLess(change({"carbon_price": 40}, "emissions", 12), 0.0)

    def test_spending_adds_to_debt_at_once(self):
        # More on the NHS adds to the debt's share of output in the first month, not less.
        h = load(UK2017).symbols["spending_health"].spec["default"]
        self.assertGreater(change({"spending_health": round(h * 1.1)}, "debt_to_gdp"), 0.0)

    def test_rents_rise_more_slowly_than_prices(self):
        # ONS, private rents: 1% to 2% a year in 2017 to 2019, below consumer inflation.
        rows = run()
        rents = rows[12]["rents"] / rows[0]["rents"] - 1.0
        prices = rows[12]["consumer_price_index"] / rows[0]["consumer_price_index"] - 1.0
        self.assertGreater(rents, 0.0)
        self.assertLess(rents, prices)

    def test_help_with_energy_bills_lowers_poverty(self):
        self.assertLess(change({"energy_bill_help": 300}, "poverty_rate"), 0.0)


class Board(unittest.TestCase):
    # The new entries. The board holds 140 policies (docs/S50-PLAN.md), so each
    # new lever is an entry of its own.
    NEW = ("inheritance_tax", "air_passenger_duty", "aid",
           "employer_ni", "self_employed_ni", "vat_home_energy", "capital_gains_tax", "dividend_allowance",
           "uc_taper", "state_pension_uprating", "police_officers", "vehicle_excise_duty",
           "working_age_uprating", "minimum_unit_price",
           "national_living_wage", "apprenticeship_levy", "business_rates", "tax_inspectors", "energy_price_cap",
           "flood_defences", "help_to_buy", "first_time_buyer_relief",
           "two_child_limit", "benefit_cap", "local_housing_allowance", "bank_surcharge", "bank_levy",
           "maintenance_grant", "rail_fares", "strategic_roads",
           "disability_rules", *SIXTH, *(k for k in SEVENTH if k not in JOINED))
    LEVERS = ("inheritance_tax_rate", "air_passenger_duty", "vehicle_excise_duty", "vat_home_energy",
              "state_pension_uprating", "aid_share_gni", "uc_taper", "ni_employer_rate", "class4_main_rate",
              "carbon_price", "cgt_higher_rate", "dividend_allowance", "police_officers",
              "working_age_uprating", "minimum_unit_price", "national_living_wage", "apprenticeship_levy",
              "business_rates_multiplier", "tax_inspectors", "energy_price_cap", "flood_defences", "help_to_buy",
              "first_time_buyer_relief", "uc_child_limit", "benefit_cap", "local_housing_allowance", "bank_surcharge",
              "bank_levy", "maintenance_grant", "rail_fare_rise", "strategic_roads", "disability_rules", *SIXTH, *SEVENTH, *EIGHTH)

    def test_each_new_policy_is_on_the_board_in_full(self):
        web = tomllib.loads(SCENARIO.read_text())["play"]["web"]
        items = {p["key"]: p for area in web["areas"] for p in area.get("policies", [])}
        icons = {p.stem for p in (ROOT / "client" / "icons").rglob("*.svg")}
        for key in self.NEW:
            with self.subTest(key=key):
                item = items[key]
                self.assertTrue(item.get("line"))
                self.assertTrue(item.get("moves"))
                self.assertIn(item["icon"], icons)
                self.assertIn(key, web["group_laws"])
        for lever, key in JOINED.items():
            with self.subTest(lever=lever):
                self.assertIn(lever, items[key]["levers"])
        placed = {lever for item in items.values() for lever in item["levers"]}
        for lever in self.LEVERS:
            with self.subTest(lever=lever):
                self.assertIn(lever, placed)
                self.assertIn("leaning", load(UK2017).symbols[lever].spec)
        # State Pension uprating's levels are read from the entry it leads, now its own.
        self.assertEqual(items["state_pension_uprating"]["levers"][0], "state_pension_uprating")
        self.assertEqual(len(items["state_pension_uprating"]["levels"]), 4)
        # Each lever is on one entry only.
        every = [lever for item in items.values() for lever in item["levers"]]
        self.assertEqual(len(every), len(set(every)))

    def test_no_policy_wears_the_general_mark_or_its_areas(self):
        # The refugees stood under the plain disc of a group without a picture, and the plastic tax
        # under its area's wind turbine.
        for area in tomllib.loads(SCENARIO.read_text())["play"]["web"]["areas"]:
            for item in area.get("policies", []):
                with self.subTest(key=item["key"]):
                    self.assertNotIn(item["icon"], ("group", "policy", "indicator"))
                    if item["key"] in ("plastic_packaging_tax", "bag_charge", "refugees_resettled"):
                        self.assertNotIn(item["icon"], (area["icon"], "trade"))

    def test_a_policy_partly_in_force_says_more_of_it(self):
        # The card says "not in force" at a policy's first level, and in 2017 these three stood in part.
        web = tomllib.loads(SCENARIO.read_text())["play"]["web"]
        items = {p["key"]: p for area in web["areas"] for p in area.get("policies", [])}
        for key in ("free_childcare", "clean_air_zones", "bag_charge", "pension_credit_claims"):
            self.assertRegex(items[key]["label"], "^(More|Wider|Automatic) ", key)


class Words(unittest.TestCase):
    def test_a_yearly_figure_is_described_by_the_year(self):
        # The screens show a year's money and tonnes; these two said "a month" under them.
        for name in ("rents", "emissions"):
            doc = load(UK2017).symbols[name].spec["doc"]
            self.assertIn("a year", doc)
            self.assertNotIn("a month", doc)


class BudgetLines(unittest.TestCase):
    """Each tax's yield stands on the line of the Budget that a reader would look for it on."""

    def test_stamp_duty_is_not_income_tax(self):
        for levers, change in (({"first_time_buyer_relief": 1}, -560.0), ({"second_home_surcharge": 0.05}, 205.0)):
            with self.subTest(**levers):
                self.assertAlmostEqual(a_year(levers, "production_taxes") / change, 1.0, delta=0.1)
                self.assertLess(abs(a_year(levers, "income_tax") / change), 0.05)

    def test_vat_stands_under_vat(self):
        for levers, change in (({"school_fees_vat": 0.2}, 1310.0), ({"vat_home_energy": 0.06}, 344.0)):
            with self.subTest(**levers):
                # Households with less to spend also pay a little less of the VAT they paid.
                self.assertAlmostEqual(a_year(levers, "vat") / change, 1.0, delta=0.2)
                self.assertLess(abs(a_year(levers, "production_taxes") / change), 0.05)


class MoneyForServices(unittest.TestCase):
    """Money spent on a public service moves it. Every answer and every policy of the 2017 game is read from the model."""
    # What an answer that buys more for a service moves: where the services head, treatments, or another output.
    OUTPUTS = {"service_target", "treatments", "university_funding", "prison_places_open"}
    # Answers that change what the state buys and no service, and why.
    NO_SERVICE = {
        ("events_contractor", "keep"): "it pays for the contracts to run on, and they do",
        ("events_ukraine", "arms"): "the arms go to Ukraine",
        ("events_water_company", "administer"): "a loan to run a company, paid back by its customers",
        ("events_small_boats", "patrols"): "France runs the patrols",
        ("events_small_boats", "offshore"): "paid to another country",
        ("events_asylum_hotels", "patrols"): "France runs the patrols",
        ("events_asylum_hotels", "faster"): "hotels for claimants, which no service of the game stands for",
    }
    # The sums the budget reads. Past them every spending moves the whole economy, so the scan stops there.
    SUMS = {"policy_purchases", "policy_investment", "policy_subsidies", "policy_benefits", "policy_receipts"}

    def test_an_answer_that_buys_more_moves_what_it_buys(self):
        without = set()
        for path in sorted(UK2017.glob("dilemmas.toml")) + sorted((UK2017 / "brexit").glob("*.toml")):
            for name, dilemma in tomllib.loads(path.read_text(encoding="utf-8")).get("dilemma", {}).items():
                if name.startswith("events_") or name in BROUGHT:
                    without |= {(name, option["name"]) for option in dilemma["option"]
                                if "procurement" in option.get("effect", {}) and not self.OUTPUTS & set(option["effect"])}
        self.assertEqual(without, set(self.NO_SERVICE))

    def test_a_policy_that_buys_more_moves_a_figure_of_its_own(self):
        """From each setting on through what reads it: where it reaches the state's purchases, it reaches a figure
        that is no sum of money and has a name on the screen too, without the purchases themselves."""
        model = load(SIDES_2017["conservative"], MODS_2017["conservative"])
        readers: dict[str, set[str]] = {}
        for name, symbol in model.symbols.items():
            for key in ("expr", "next"):
                for word in set(re.findall(r"[a-z_][a-z_0-9]*", str(symbol.spec.get(key, "")))):
                    readers.setdefault(word, set()).add(name)
        buying, idle = 0, []
        for lever in (s for s in model.symbols.values() if s.kind == "lever" and "dilemma" not in s.spec):
            reached, wait = set(), [lever.name]
            while wait:
                for name in readers.get(wait.pop(), set()) - reached:
                    reached.add(name)
                    if name not in self.SUMS:
                        wait.append(name)
            if "policy_purchases" not in reached:
                continue
            buying += 1
            if not any(model.symbols[name].type != "money" and model.symbols[name].spec.get("label") for name in reached - self.SUMS):
                idle.append(lever.name)
        self.assertGreater(buying, 15)
        self.assertEqual(idle, [])

    def test_the_services_gain_what_the_budget_of_2018_buys(self):
        """1% more of all purchases for two years: the services rise by the share of them that is bought, as the emergency
        budget's cut lowers them, and fall back after."""
        def play(model, seed):
            *_, sim, now = next(brought_each(model, "conservative", game_of("events_budget_2018", "first", seed)[0], [("events_budget_2018", "first", seed)]))
            out = []
            for k in (1, 3):
                copy = sim.fork()
                copy.set_param("look_ahead", True)
                copy.commands[copy.steps_done] = {"events_budget_2018": k}
                out.append([now, *copy.run(48)])
            return out
        split = {r["function"]: (float(r["pay"]), float(r["spending"])) for r in table(UK2017 / "functions" / "split.csv")}
        bought = sum(spending - pay for pay, spending in split.values()) / sum(spending for _, spending in split.values())
        for more, bank in run_side_by_side(SIDES_2017["conservative"], [1, 2], play, mods=MODS_2017["conservative"]):
            gain = [a["service_level_overall"] - b["service_level_overall"] for a, b in zip(more, bank)]
            self.assertAlmostEqual(gain[23], 0.01 * bought, delta=0.001)
            self.assertAlmostEqual(gain[48], 0.0, delta=0.001)
            self.assertGreater(more[24]["treatments"], 1.001 * bank[24]["treatments"])


if __name__ == "__main__":
    unittest.main()
