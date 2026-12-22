"""Stage S49.8: the first batch of new policies of the 2017 game (docs/S49-DESIGN.md, part 4;
docs/S49-PLAN.md, "S49.8, as built"). Called by tools/uk/calibrate.py for 2017 only, after the
year's edits and before the stances and the groups' laws read the policies. models/uk is not
touched.

Each figure has its source beside it. "(read)" means the table or page was opened in stage
S49.8; "(search result)" means a search engine's summary was read and the page was not opened;
"(remembered)" means no page was read; "(judgement)" means the size is a judgement.

The sources read:
- HMRC, "Direct effects of illustrative tax changes bulletin" (June 2025), tables 5 to 20, for
  2026-27 to 2028-29 (read). Each figure is scaled to 2017 by the tax's base (below).
- HMRC, "HMRC tax receipts and National Insurance contributions for the UK", annual table, for
  2017-18 and 2025-26 (read: models/uk/data's source list, hmrc_receipts).

The policies here (the NI and Universal Credit taper splits need no new lever):
- Inheritance tax: its rate.
- Vehicle excise duty: the average a vehicle pays a year.
- Air passenger duty: a multiple of the 2017 rates; flights and their emissions.
- VAT on home energy: the reduced rate; energy bills.
- State Pension uprating: prices, earnings, double lock or triple lock.
- Overseas aid: its share of national income.

Stage S49.9, the second batch (docs/S49-PLAN.md, "S49.9, as built"), read in that stage:
- HMRC, "Capital gains tax: change to the dividend allowance", policy paper for the Spring
  Budget 2017, GOV.UK (read).
- National Audit Office, "The Police uplift programme" (2022), and Home Office police workforce
  statistics, England and Wales, 31 March 2017 (read).
The policies:
- Capital gains tax: the higher rate; gains realised fall as it rises.
- The dividend allowance; the people who pay more.
- Police officers: their number in England and Wales; crime.

Stage S49.10, the third batch (docs/S49-PLAN.md, "S49.10, as built"):
- HM Treasury, Summer Budget 2015 and its policy costings, and OBR, Economic and fiscal outlook,
  July 2015 (read); DWP benefit expenditure and caseload tables, Autumn Budget 2018 (read).
- Wyper and others, The Lancet (2023), and Public Health Scotland on minimum unit pricing (search
  result).
The policies:
- Working-age benefit uprating: frozen until April 2019, or with prices.
- A minimum unit price for alcohol; sales and deaths.

Stage S49.11, the fourth batch (docs/S49-PLAN.md, "S49.11, as built"), all read in that stage:
- HM Treasury, Autumn Budget 2017 policy costings; Summer Budget 2015 policy costings.
- OBR, Economic and fiscal outlook, July 2015, November 2015 and November 2017.
- Ofgem, "Energy price cap will give 11 million a fairer deal from 1 January" (November 2018).
- National Audit Office, "Help to Buy: Equity Loan scheme, progress review" (2019) and "Managing
  flood risk" (2020); HMRC, Annual Report and Accounts 2017-18; Department for Communities and
  Local Government, "Housing supply: net additional dwellings, England 2016-17".
The policies:
- Stamp duty relief for first-time buyers; house prices.
- Business rates: the multiplier.
- The apprenticeship levy: its rate; pay.
- Tax inspectors: HMRC's compliance staff; what they bring in.
- An energy price cap; bills.
- The National Living Wage; pay and jobs.
- Flood defences; homes protected.
- Help to Buy; homes built.

Stage S53, the fifth batch. Read in that stage:
- HM Treasury, Summer Budget 2015 policy costings; Budget 2015 policy costings; Autumn Budget 2021
  policy costings.
- DWP, "Removing the two-child limit on Universal Credit: impact on low income poverty levels"
  (November 2025); "Benefit cap: number of households capped to May 2017"; "Welfare Reform and Work
  Act: impact assessment for the benefit cap" (August 2016).
- Alma Economics for Crisis, "Local Housing Allowance: options for reform" (2019).
- HMRC, "PAYE and corporate tax receipts from the banking sector" (2019).
- Institute for Fiscal Studies, BN174 (2015) and BN211 (2017), on student finance.
- DfT, "Rail fares freeze: passenger savings estimate" (2025), "Rail factsheet 2018", "Phase 2 rail
  demand forecasting estimation study" (2016) and "Road investment strategy: economic analysis"
  (2015); ORR, "Passenger rail usage 2018-19 Q4".
- National Audit Office, "Progress with the Road Investment Strategy" (2017).
Search results only:
- IFS on ending the two-child limit (2024); YouGov on the limit (July 2024); a written answer on the
  net cost of the 2026 rail fares freeze (December 2025).
The policies:
- The two-child limit (its lever is Universal Credit's; tools/uk/make_rules.py); child poverty.
- The benefit cap; households capped.
- Local Housing Allowance; homelessness and poverty.
- The bank surcharge and the bank levy.
- Student maintenance grants; graduates' debt.
- Regulated rail fares; rail journeys.
- Strategic roads; congestion.

Stage S54. Read in that stage:
- DWP, "Spring Statement 2025 health and disability benefit reforms: impacts" (2025), tables A2 and B2.
- DWP's equality analysis of the Personal Independence Payment rules of February 2017, table 8, as printed in
  Mind, "Response to PIP mobility statistics" (2020).
The policy:
- Disability benefit rules: who qualifies; poverty. (The records' placing of these benefits, and its
  sources, are in tools/uk/households.py.)
"""

from __future__ import annotations

import tomllib
from pathlib import Path

# Levers that move the stances (tools/uk/beliefs.py reads it for 2017 only): (step, {stance: weight}).
# The NI and Universal Credit levers are 2024's too; they are tagged for 2017 only so that the 2025
# game does not move. Weights are judgements, sized as beliefs.STANCES.
STANCES_2017 = {
    "ni_employer_rate": (0.02, {"state": 0.7}),
    "class4_main_rate": (0.02, {"state": 0.3}),
    "uc_taper": (0.05, {"state": -0.5}),
    "inheritance_tax_rate": (0.05, {"state": 0.7}),
    "vehicle_excise_duty": (40, {"green": 0.3}),
    "air_passenger_duty": (0.25, {"green": 0.5}),
    "state_pension_uprating": (1, {"state": 0.3}),
    "aid_share_gni": (0.001, {"nation": -0.7}),
    # Stage S49.9.
    "cgt_higher_rate": (0.05, {"state": 0.5}),
    "dividend_allowance": (1000, {"state": -0.3}),
    "police_officers": (5000, {"order": 0.5}),
    # Stage S49.10.
    "working_age_uprating": (1, {"state": 0.3}),
    "minimum_unit_price": (1, {"order": 0.2}),
    # Stage S49.11.
    "first_time_buyer_relief": (1, {"state": -0.2}),
    "business_rates_multiplier": (0.05, {"state": 0.4}),
    "apprenticeship_levy": (0.005, {"state": 0.3}),
    "tax_inspectors": (2500, {"state": 0.3}),
    "energy_price_cap": (1, {"state": 0.5}),
    "national_living_wage": (1, {"state": 0.5}),
    "flood_defences": (400_000_000, {"green": 0.3}),
    "help_to_buy": (1, {"state": 0.2}),
    # Stage S53. More children counted, a looser cap and higher rates all move the state outwards.
    "uc_child_limit": (1, {"state": 0.2}),
    "benefit_cap": (1, {"state": -0.2}),
    "local_housing_allowance": (1, {"state": 0.2}),
    "bank_surcharge": (0.04, {"state": 0.3}),
    "bank_levy": (0.5, {"state": 0.3}),
    "maintenance_grant": (3500, {"state": 0.3}),
    "rail_fare_rise": (0.05, {"state": -0.2}),
    "strategic_roads": (83_333_333, {"green": -0.3}),
    # Stage S54.
    "disability_rules": (1, {"state": 0.3}),
}


def section(out_dir: Path) -> str:
    """The policies' text, appended to policies.toml."""
    model = tomllib.loads((out_dir / "model.toml").read_text(encoding="utf-8"))
    pay = model["state"]["private_pay_per_worker"]["initial"]
    return TEXT.replace("{{pay_start}}", repr(pay))


TEXT = '''
# ================================================================= stage S49.8: new policies
#
# GENERATED by tools/uk/new_policies.py for the 2017 game; every source is named there and below.
# Each term is nil at the May 2017 setting.

# ---- Inheritance tax

[lever.inheritance_tax_rate]
label = "Inheritance tax"
group = "Taxes"
type = "real"
unit = "1"
default = 0.4
range = [0.0, 0.6]
leaning = "left"
capital_weight = 1.0
doc = "The rate of inheritance tax on estates above £325,000, with £100,000 more for a home left to children from April 2017: 40%. It raised £5.2bn in 2017-18. Each point raises about £130m a year."

[param.inheritance_tax_2017]
doc = "Inheritance tax receipts in 2017-18, a month: £5,205m a year (HMRC, tax and NIC receipts, annual table; read)"
type = "money"
unit = "GBP/month"
value = 433750000.0

[param.inheritance_tax_rate_2017]
doc = "The rate in May 2017: 40%"
type = "real"
unit = "1"
value = 0.4

[var.inheritance_tax_change]
label = "Inheritance tax: change from the start"
# HMRC's ready reckoner gives £240m a point in 2027-28, its first full year, on 2025-26 receipts of
# £8.5bn: £148m at 2017-18's receipts (read).
doc = "Receipts in proportion to the rate: each point a fortieth of 2017-18's £5.2bn, about £130m a year. Few estates are sold or given away sooner for a point"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(inheritance_tax_2017 * trend_index * (inheritance_tax_rate / inheritance_tax_rate_2017 - 1.0))"

# ---- Vehicle excise duty

[lever.vehicle_excise_duty]
label = "Vehicle excise duty"
group = "Transport"
type = "money"
unit = "GBP/year/car"
default = 160
range = [0, 400]
leaning = "left"
capital_weight = 0.6
doc = "The yearly tax on a vehicle, on average about £160 in 2017 (£6.0bn from about 37.5 million vehicles). Each £5 a vehicle raises about £190m a year. Motorists and the countryside pay it."

[param.vehicle_excise_duty_2017]
doc = "The average vehicle excise duty a vehicle in 2017: about £160 a year, £6.0bn over about 37.5 million licensed vehicles (receipts: DVLA trust statement, £6,390m in 2018-19, £389m above 2017-18, as given by the NAO; search result. Vehicles: DfT vehicle licensing statistics; remembered)"
type = "money"
unit = "GBP/year/car"
value = 160

[param.licensed_vehicles]
doc = "Licensed vehicles in the UK at the end of 2017: about 37.5 million (DfT, vehicle licensing statistics; remembered). HMRC's ready reckoner gives £205m for £5 a vehicle in 2026-27, about 41 million vehicles (read)"
type = "real"
unit = "car"
value = 37500000.0

[var.vehicle_excise_duty_change]
label = "Vehicle excise duty: change from the start"
doc = "The change in the average a vehicle pays, on every licensed vehicle; few vehicles leave the road for it"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((vehicle_excise_duty - vehicle_excise_duty_2017) * licensed_vehicles / year * trend_index)"

# ---- Air passenger duty

[lever.air_passenger_duty]
label = "Air passenger duty"
group = "Transport"
type = "real"
unit = "1"
default = 1.0
range = [0.0, 2.0]
leaning = "left"
capital_weight = 0.4
doc = "The tax on each passenger flying from a UK airport, as a multiple of the 2017 rates (£13 for a short flight, £75 for a long one, in economy). It raised £3.4bn in 2017-18. A higher duty means fewer flights and lower emissions."

[param.air_passenger_duty_2017]
doc = "Air passenger duty receipts in 2017-18, a month: £3,352m a year (HMRC, tax and NIC receipts, annual table; read)"
type = "money"
unit = "GBP/month"
value = 279333333.33

[param.air_fare_elasticity]
doc = "Flights taken fall this share for each 1% on the fare: about -0.8 at the national level (InterVISTAS for IATA, Estimating air travel demand elasticities, 2007; remembered)"
type = "real"
unit = "1"
value = -0.8

[param.air_passenger_duty_fare_share]
doc = "The duty as a share of the average fare: about an eighth, £13 on a short return of about £100 and £75 on a long one of about £600 (a judgement)"
type = "real"
unit = "1"
value = 0.12

[param.aviation_share_of_transport]
doc = "Flights' share of the transport industry's emissions: about 40%, some 34 of 83 million tonnes in 2017 (ONS, atmospheric emissions accounts, air transport within transport and storage; remembered)"
type = "real"
unit = "1"
value = 0.4

[var.air_passengers_change]
label = "Flights taken, against the start"
doc = "The change in flights from the duty: the fare elasticity times the duty's share of the fare times its change"
type = "real"
unit = "1"
plain = true
phase = "labour"
expr = "max(air_fare_elasticity * air_passenger_duty_fare_share * (air_passenger_duty - 1.0), -0.5)"

[var.air_passenger_duty_change]
label = "Air passenger duty: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(air_passenger_duty_2017 * trend_index * (air_passenger_duty * (1.0 + air_passengers_change) - 1.0))"

[var.aviation_emissions_factor]
doc = "The transport industry's emissions against the start, from flights taken"
type = "real"
unit = "1"
plain = true
phase = "labour"
expr = "1.0 + aviation_share_of_transport * air_passengers_change"

# ---- VAT on home energy

[lever.vat_home_energy]
label = "VAT on home energy"
group = "Environment"
type = "real"
unit = "1"
default = 0.05
range = [0.0, 0.2]
leaning = "left"
capital_weight = 0.8
doc = "The reduced rate of VAT on gas and electricity for homes: 5% since 1997. Each point adds about 1% to energy bills and raises about £290m a year."

[param.vat_home_energy_2017]
doc = "The reduced rate on domestic fuel and power in May 2017: 5%"
type = "real"
unit = "1"
value = 0.05

[var.vat_home_energy_change]
label = "VAT on home energy: change from the start"
# HMRC's ready reckoner gives £490m a point of the reduced rate in 2026-27, on a base wider than
# energy; £344m scaled by VAT receipts from 2025-26 (£179.9bn) to 2017-18 (£126.4bn) (read).
doc = "The rate's change on what households pay for energy before VAT: £1,120 a household a year in 2017 over 27.2 million households, about £29bn, so a point is about £290m"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((vat_home_energy - vat_home_energy_2017) * energy_bills_2024 * consumer_price_index / (1.0 + vat_home_energy_2017) * homes_2024 * household_per_home / year)"

# ---- State Pension uprating

[lever.state_pension_uprating]
label = "State Pension uprating"
group = "Pensions"
type = "int"
unit = "1"
default = 3
range = [0, 3]
leaning = "left"
capital_weight = 2.0
# Levels: 0 prices, 1 earnings, 2 double lock (the higher of the two), 3 triple lock (the highest of the two and 2.5%).
doc = "How the State Pension rises each April: with prices, with earnings, by the higher of the two (the double lock), or by the highest of the two and 2.5% (the triple lock, since 2011). Each point is about £0.9bn a year, and it lasts."

[param.state_pension_share]
# Stage S49.10: the bill no longer holds working-age Housing Benefit and disability benefits,
# which the households now hold (it was 0.52 of about £180bn).
doc = "The State Pension's share of the pensions and benefits bill: £93.8bn of about £140bn in 2017-18 (DWP benefit expenditure tables, outturn 2017/18; read)"
type = "real"
unit = "1"
value = 0.67

[param.triple_lock_floor]
doc = "The least the triple lock gives: 2.5% a year"
type = "real"
unit = "1"
value = 0.025

[state.pay_last_april]
doc = "Average private pay last April, the base for the next April's rise in earnings (the first month's before the first April)"
type = "real"
unit = "GBP/month/person"
phase = "accounts"
initial = {{pay_start}}
next = "select(calendar_month == 3, private_pay_per_worker, pay_last_april)"

[state.trend_last_april]
doc = "The trend index last April"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "select(calendar_month == 3, trend_index, trend_last_april)"

[var.earnings_growth_april]
label = "Earnings growth since last April"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "private_pay_per_worker / pay_last_april - 1.0"

[state.inflation_september]
doc = "Consumer inflation last September, by which April's rise in the State Pension is set: 1.0% in September 2016 (ONS, D7G7; read)"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.01
next = "select(calendar_month == 8, consumer_inflation_annual, inflation_september)"

[var.state_pension_rise]
label = "State Pension rise this April"
doc = "The rise the uprating rule gives: prices, earnings, the higher of the two, or the highest of the two and 2.5%"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "select(state_pension_uprating == 0, inflation_september, select(state_pension_uprating == 1, earnings_growth_april, select(state_pension_uprating == 2, max(inflation_september, earnings_growth_april), max(max(inflation_september, earnings_growth_april), triple_lock_floor))))"

[state.state_pension_uprated]
label = "State Pension against its trend"
doc = "The State Pension against the economy's trend, which the rest of the benefits bill follows: 1 at the start. Each April it moves by the rule's rise over the trend's rise since the last April"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "select(calendar_month == 3, state_pension_uprated * (1.0 + state_pension_rise) * trend_last_april / trend_index, state_pension_uprated)"

[var.state_pension_uprating_cost]
label = "State Pension uprating: cost against the trend"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(benefits_bill * state_pension_share * (state_pension_uprated - 1.0) * trend_index)"

# ---- Overseas aid

[lever.aid_share_gni]
label = "Overseas aid"
group = "Spending"
type = "real"
unit = "1"
default = 0.007
range = [0.0, 0.015]
leaning = "left"
capital_weight = 1.0
doc = "Overseas aid as a share of national income: 0.7% by law since 2015, about £14bn in 2017. Each tenth of a point is about £2bn a year."

[param.aid_share_gni_2017]
doc = "The aid target in law from 2015: 0.7% of gross national income (International Development (Official Development Assistance Target) Act 2015). In 2017 aid was about £14.1bn (DFID, Statistics on International Development; remembered)"
type = "real"
unit = "1"
value = 0.007

[param.gni_per_gdp]
doc = "Gross national income over GDP: about 0.98 in 2017 (ONS, national accounts; remembered)"
type = "real"
unit = "1"
value = 0.98

[var.aid_change]
label = "Overseas aid: change from the start"
doc = "The share's change on national income, smoothed over a year as GDP is for the debt"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((aid_share_gni - aid_share_gni_2017) * gni_per_gdp * gdp_first * trend_index * gdp_trend_ratio_smoothed)"

# ---- What the groups think of the new policies for themselves (judgements, sized as the
# standing terms above: a policy at an end of its range moves its groups by a point or two).

[var.standing_s49_8]
doc = "Inheritance tax: home owners -0.02 and pensioners -0.01 for each 10 points above 40%. Vehicle excise duty: motorists -0.02 and the countryside -0.01 for each £50 above £160. Air passenger duty: high incomes -0.01 and the young -0.005 for each doubling. VAT on home energy: pensioners and low incomes -0.03 for each 5 points above 5%. Self-employed National Insurance: the self-employed -0.03 a point above 9% (a rise of one point in March 2017 was withdrawn within a week). Universal Credit taper: low incomes -0.02 for each 5 points above 63%. State Pension uprating: pensioners -0.03 for the double lock, -0.05 earnings, -0.08 prices (judgements)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "-(0.02 * group_member[group: home_owners] + 0.01 * group_member[group: pensioner]) * (inheritance_tax_rate - inheritance_tax_rate_2017) / 0.1 - (0.02 * group_member[group: motorists] + 0.01 * group_member[group: countryside]) * (vehicle_excise_duty - vehicle_excise_duty_2017) / ved_step - (0.01 * group_member[group: high_income] + 0.005 * group_member[group: young]) * (air_passenger_duty - 1.0) - 0.03 * (group_member[group: pensioner] + group_member[group: low_income]) * (vat_home_energy - vat_home_energy_2017) / 0.05 - 0.03 * group_member[group: self_employed] * (class4_main_rate - class4_rate_2017) / 0.01 - 0.02 * group_member[group: low_income] * (uc_taper - uc_taper_2017) / 0.05 - group_member[group: pensioner] * select(state_pension_uprating == 2, 0.03, select(state_pension_uprating == 1, 0.05, select(state_pension_uprating == 0, 0.08, 0.0)))"

[param.ved_step]
doc = "£50 a vehicle a year: the step at which reactions to vehicle excise duty are stated"
type = "money"
unit = "GBP/year/car"
value = 50

[param.class4_rate_2017]
doc = "The Class 4 main rate in May 2017: 9%"
type = "real"
unit = "1"
value = 0.09

[param.uc_taper_2017]
doc = "The Universal Credit taper in May 2017: 63%"
type = "real"
unit = "1"
value = 0.63

# ================================================================= stage S49.9: the second batch

# ---- Capital gains tax

[lever.cgt_higher_rate]
label = "Capital gains tax"
group = "Taxes"
type = "real"
unit = "1"
default = 0.2
range = [0.1, 0.45]
leaning = "left"
capital_weight = 1.0
doc = "The rate of capital gains tax for higher-rate taxpayers, who pay most of it: 20% since April 2016. It raised £7.8bn in 2017-18. Owners sell less when the rate rises, so 10 points more loses about £1.1bn a year once they adjust."

[param.cgt_2017]
doc = "Capital gains tax receipts in 2017-18, a month: £7,793m a year (HMRC, tax and NIC receipts, annual table; read)"
type = "money"
unit = "GBP/month"
value = 649416666.67

[param.cgt_rate_2017]
doc = "The higher rate in May 2017: 20%"
type = "real"
unit = "1"
value = 0.2

[param.cgt_realisation_elasticity]
# HMRC's ready reckoner (June 2025, read): 10 points on the higher rate loses £540m in 2026-27,
# £2,060m in 2027-28 and £3,565m in 2028-29, as owners hold on to what they would have sold. The
# last is 14.7% of 2025-26 receipts (£24,310m, read). Receipts here are the rate times gains
# realised, and gains fall with the share kept to this power: 1.5 x 0.875 ^ 4.23 = 0.853, the
# same 14.7% loss for 10 points from 2017's 20% (a judgement that the share lost holds from a
# lower start).
doc = "Gains realised fall with the share of a gain the owner keeps (1 less the rate) to this power: 4.23, so that 10 points more loses 14.7% of receipts, as HMRC's ready reckoner gives (read)"
type = "real"
unit = "1"
value = 4.23

[state.cgt_rate_in_force]
label = "Capital gains tax: the rate owners act on"
doc = "The rate as owners have adjusted to it: over about a year, as the ready reckoner's loss grows over its first years (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.2
next = "cgt_rate_in_force + (cgt_higher_rate - cgt_rate_in_force) / 12.0"

[var.capital_gains_realised]
label = "Gains realised, against the start"
doc = "Gains realised against 2017's, from the rate: 0.57 at 30%, so a rise of 10 points loses more than a third of the gains sold"
type = "real"
unit = "1"
plain = true
phase = "labour"
expr = "pow((1.0 - cgt_rate_in_force) / (1.0 - cgt_rate_2017), cgt_realisation_elasticity)"

[var.cgt_change]
label = "Capital gains tax: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(cgt_2017 * trend_index * (cgt_rate_in_force / cgt_rate_2017 * capital_gains_realised - 1.0))"

# ---- The dividend allowance

[lever.dividend_allowance]
label = "Dividend allowance"
group = "Taxes"
type = "money"
unit = "GBP/year/person"
default = 5000
range = [0, 10000]
leaning = "right"
capital_weight = 0.5
doc = "Dividends a person may receive each year before dividend tax: £5,000 since April 2016. The government cut it to £2,000 from April 2018, which raised about £800m a year from 2.3 million people, mostly company owners who pay themselves in dividends."

[param.dividend_allowance_2017]
doc = "The dividend allowance in May 2017: £5,000"
type = "money"
unit = "GBP/year/person"
value = 5000

[param.dividend_yield_per_step]
# GOV.UK, "Dividend allowance reduction" (tax information and impact note, 2017; read): the cut
# from £5,000 to £2,000 raises £870m in 2019-20, £825m in 2020-21 and £930m in 2021-22. £870m is
# about £810m at 2017-18's money income (nominal GDP grew about 7% over the two years; remembered).
doc = "What each £1,000 of allowance below £5,000 raises a year: £270m, a third of the £810m the cut to £2,000 raised (GOV.UK, 2017; read). Above £5,000 each £1,000 costs half that, since fewer people receive so much in dividends (a judgement)"
type = "money"
unit = "GBP/year"
value = 270000000.0

[param.dividend_payers_2017]
doc = "People who paid more when the allowance fell from £5,000 to £2,000: 2.27 million, £315 a year each on average (GOV.UK, 2017; read)"
type = "real"
unit = "person"
value = 2270000.0

[param.dividend_step]
doc = "£1,000 a year: the step of the dividend allowance at which its yield and reactions are stated"
type = "money"
unit = "GBP/year/person"
value = 1000

[state.dividend_allowance_in_force]
label = "Dividend allowance in force, against 2017's"
doc = "The allowance as tax is paid on it, over £5,000: a change counts over about a year, since a cut starts in April and is paid through self-assessment the January after (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "dividend_allowance_in_force + (dividend_allowance / dividend_allowance_2017 - dividend_allowance_in_force) / 12.0"

[var.dividend_allowance_cut]
doc = "Thousands of pounds of allowance below £5,000, and half of those above"
type = "real"
unit = "1"
plain = true
phase = "labour"
expr = "(1.0 - dividend_allowance_in_force) * dividend_allowance_2017 / dividend_step * select(dividend_allowance_in_force < 1.0, 1.0, 0.5)"

[var.dividend_tax_change]
label = "Dividend tax: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(dividend_yield_per_step * dividend_allowance_cut / year * trend_index)"

[var.dividend_payers_hit]
label = "People paying more dividend tax"
doc = "People who pay more dividend tax than in 2017: 2.27 million for a cut to £2,000 (GOV.UK, 2017; read), in proportion to the cut (a judgement)"
type = "real"
unit = "person"
phase = "labour"
expr = "dividend_payers_2017 * max(1.0 - dividend_allowance_in_force, 0.0) * dividend_allowance_2017 / (3.0 * dividend_step)"

# ---- Police officers

[lever.police_officers]
label = "Police officers"
group = "Spending"
type = "int"
unit = "person"
default = 123142
range = [90000, 160000]
leaning = "left"
capital_weight = 1.5
doc = "Police officers in England and Wales: 123,142 on 31 March 2017, 20,000 fewer than in 2010. Each officer more costs about £89,000 a year with the staff and kit behind them, and 10,000 more cut crime about 2%."

[param.police_officers_2017]
doc = "Police officers in England and Wales on 31 March 2017, full-time equivalent: 123,142 (Home Office, Police workforce, England and Wales, 31 March 2017; read)"
type = "real"
unit = "person"
value = 123142.0

[param.police_officer_cost]
# NAO, "The Police uplift programme" (2022; read): £18.5bn over ten years for 20,000 more officers,
# with their staff and equipment, about £92,500 an officer a year. Moved back from 2019-20 to
# 2017-18 by prices, about 4% (remembered): £89,000.
doc = "What an officer more costs a year, with the staff and kit behind them: about £89,000 (NAO, The Police uplift programme, 2022; read)"
type = "money"
unit = "GBP/year/person"
value = 89000

[param.police_officer_crime_elasticity]
# The Home Office estimated that the 20,000 officers of the uplift would prevent about 505,000
# crimes a year (NAO, 2022; read): 4.6% of 11.0 million crimes for 16.2% more officers, an
# elasticity of 0.28. Draca, Machin and Witt (American Economic Review, 2011; search result) found
# about 0.3 to 0.4 for London's police after July 2005.
doc = "Crime falls this share for each 1% more police officers: 0.28 (the Home Office's estimate for the uplift, in NAO, 2022; read)"
type = "real"
unit = "1"
value = 0.28

[state.police_officers_in_post]
label = "Police officers in post"
doc = "Officers in post follow the number the government funds over about a year, as forces recruit and train them (a judgement; the uplift's 20,000 took three and a half years)"
type = "real"
unit = "person"
phase = "accounts"
initial = 123142.0
next = "police_officers_in_post + (police_officers - police_officers_in_post) / 12.0"

[var.police_officers_cost]
label = "Police officers: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((police_officers_in_post - police_officers_2017) * police_officer_cost / year * trend_index)"

[var.police_crime_factor]
doc = "Crime against the start from the officers in post"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "max(1.0 - police_officer_crime_elasticity * (police_officers_in_post / police_officers_2017 - 1.0), 0.5)"

# ================================================================= stage S49.10: the third batch

# ---- Working-age benefit uprating
# HM Treasury, Summer Budget 2015 and its policy costings (read): working-age benefits, tax credits
# and Local Housing Allowance frozen for four years from 2016-17 save £940m in 2017-18, £2,325m in
# 2018-19 and £3,885m in 2019-20, "about £4bn a year by 2019-20". It covers Jobseeker's Allowance,
# Employment and Support Allowance (not its support component), Income Support, Child Benefit,
# Housing Benefit, tax credits and Universal Credit's amounts; not disability, carers' or
# pensioners' benefits. The step to 2018-19, £1,385m, the April 2018 uprating, over OBR's forecast
# of 1.6% for consumer prices in 2017 (July 2015; read) is about £0.87bn a point.
# The households hold most of what is frozen: the means test (£26bn), Child Benefit (£11bn) and
# working-age Housing Benefit (£17bn) move by benefit_cash_index (households.toml). The rest is in
# the benefits bill: the means-tested benefits the households' single means test misses (tax
# credits, Universal Credit, Income Support, Jobseeker's Allowance and income-based ESA came to
# £43.7bn in Great Britain in 2017-18, against the households' £26bn; DWP benefit expenditure
# tables and HMRC receipts; read), £18.7bn with Northern Ireland's, 13.4% of the bill.
# Contributory ESA, held with the households' disability benefits, is left to move with prices.

[lever.working_age_uprating]
label = "Working-age benefit uprating"
group = "Welfare"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
capital_weight = 1.5
# Levels: 0 frozen until April 2019 (the law in 2017), 1 with prices from April 2018.
doc = "How working-age benefits, tax credits and Child Benefit rise each April: frozen in cash until April 2019, as the law of 2015 set, or with prices. Each point of prices is about £0.9bn a year, and it lasts."

[param.working_age_bill_share]
doc = "The share of the pensions and benefits bill that the freeze holds and the households do not: £18.7bn of £140bn (the means-tested benefits beyond the households' single means test; DWP and HMRC tables, 2017-18; read)"
type = "real"
unit = "1"
value = 0.134

[param.freeze_last_month]
doc = "The last April the freeze holds, as months since January 2017: April 2019"
type = "int"
unit = "1"
value = 27

[var.working_age_rise]
label = "Working-age benefits' rise this April"
doc = "Nothing while the freeze holds; prices otherwise"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "select(working_age_uprating == 0 and start_month + months_elapsed <= freeze_last_month, 0.0, consumer_inflation_annual)"

[state.benefit_cash_index]
label = "Working-age benefits against 2017"
doc = "The cash amounts of working-age benefits, tax credits and Child Benefit against 2017-18's: 1 at the start. Each April they rise by the uprating rule"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "select(calendar_month == 3, benefit_cash_index * (1.0 + working_age_rise), benefit_cash_index)"

[var.working_age_bill_change]
label = "Working-age uprating: the bill's part against the trend"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(benefits_bill * working_age_bill_share * (benefit_cash_index - trend_index))"

# ---- Minimum unit price for alcohol
# Public Health Scotland and the University of Glasgow (Wyper and others, The Lancet, March 2023;
# search result): Scotland's minimum unit price of 50p, from May 2018, cut deaths wholly caused by
# alcohol by 13.4% and hospital admissions by 4.1% in its first two and a half years, against
# England, most among men and the poorest two fifths; and an earlier Public Health Scotland report
# found sales 3% lower (search result). Here the price is set for the whole of the UK. Sales fall
# 3%, which the alcohol duty receipts follow (about £0.35bn a year of £11.4bn); the deaths fall
# 13.4% over two and a half years, a fall the duty's own path to deaths does not count.

[lever.minimum_unit_price]
label = "Minimum unit price for alcohol"
group = "Health"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
capital_weight = 0.5
# Levels: 0 none (England and Wales in 2017; Scotland's was then before the courts), 1 50p a unit.
doc = "A floor price for each unit of alcohol, 50p as in Scotland from May 2018. It cut sales about 3% and deaths wholly caused by alcohol 13.4% there, most among the heaviest drinkers and the poorest."

[param.mup_sales_fall]
doc = "Alcohol sold falls this share with a 50p minimum unit price: 3% (Public Health Scotland; search result)"
type = "real"
unit = "1"
value = 0.03

[param.mup_deaths_fall]
doc = "Deaths wholly caused by alcohol fall this share once a 50p minimum unit price has taken effect: 13.4% (Wyper and others, The Lancet, 2023; search result)"
type = "real"
unit = "1"
value = 0.134

[state.mup_in_force]
label = "Minimum unit price in force"
doc = "How far the price's effect on deaths has come: nine tenths within two and a half years, the study's span (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "mup_in_force + (minimum_unit_price - mup_in_force) / 12.0"

[var.mup_deaths_factor]
doc = "Alcohol deaths against those without a minimum unit price"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "1.0 - mup_deaths_fall * mup_in_force"

[var.standing_s49_9]
doc = "Capital gains tax: high incomes -0.02 for each 10 points above 20%. The dividend allowance: the self-employed -0.02 and high incomes -0.01 for each £1,000 below £5,000 (judgements, at the scale of the terms above)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "-0.02 * group_member[group: high_income] * (cgt_higher_rate - cgt_rate_2017) / 0.1 - (0.02 * group_member[group: self_employed] + 0.01 * group_member[group: high_income]) * (dividend_allowance_2017 - dividend_allowance) / dividend_step"

[var.standing_s49_10]
doc = "The minimum unit price: drinkers -0.02 (a judgement, at the scale of the terms above; the alcohol duty's own term holds drinkers' reaction to the price of a drink)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "-0.02 * group_member[group: drinkers] * minimum_unit_price"
# ================================================================= stage S49.11: the fourth batch

# ---- Stamp duty relief for first-time buyers
# HM Treasury, Autumn Budget 2017 policy costings (read): no stamp duty on a first home up to £300,000
# from 22 November 2017 costs £560m in 2018-19, £585m in 2019-20 and £610m in 2020-21. OBR, Economic
# and fiscal outlook, November 2017, box 4.3 (read): house prices rise about 0.3%, "the main gainers
# from the policy are people who already own property", and about 3,500 more first-time purchases.

[lever.first_time_buyer_relief]
label = "First-time buyers' stamp duty"
group = "Housing"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "right"
capital_weight = 0.5
# Levels: 0 as others pay (2017), 1 none up to £300,000 (from November 2017).
doc = "Stamp duty on a first home: the same as other buyers pay, or none up to £300,000. The relief costs about £560m a year and raises house prices about 0.3%."

[param.first_time_buyer_relief_cost]
doc = "What the relief costs a month: £560m in 2018-19 (HM Treasury, Autumn Budget 2017 policy costings; read), £545m at 2017-18's money income"
type = "money"
unit = "GBP/month"
value = 45416666.67

[param.first_time_buyer_relief_prices]
doc = "How much the relief raises house prices: 0.3% (OBR, November 2017; read)"
type = "real"
unit = "1"
value = 0.003

[var.first_time_buyer_relief_change]
label = "First-time buyers' relief: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "0 - round(first_time_buyer_relief_cost * trend_index * first_time_buyer_relief)"

# ---- Business rates
# OBR, Economic and fiscal outlook, November 2017, table 4.6 (read): £29.3bn in 2017-18. HM Treasury,
# Autumn Budget 2017 policy costings (read): raising the multiplier with consumer prices, not retail
# prices, from April 2018 costs £240m in 2018-19 after business taxes: about 0.9 of a point (3.0%,
# ONS, read, against 3.9% in September 2017, search result) on £30.5bn, £275m, of which about £50m comes back in
# business taxes. The receipts here are net of that.

[lever.business_rates_multiplier]
label = "Business rates"
group = "Taxes"
type = "real"
unit = "1"
default = 0.479
range = [0.35, 0.6]
leaning = "left"
capital_weight = 1.0
doc = "The tax on shops, offices and factories, as a share of the rent a property would fetch in a year: 47.9p in the pound in 2017-18. It raised £29.3bn. Each penny is about £530m a year after other taxes. Firms pay it with or without a profit."

[param.business_rates_2017]
doc = "Business rates in 2017-18, a month: £29.3bn a year (OBR, Economic and fiscal outlook, November 2017; read)"
type = "money"
unit = "GBP/month"
value = 2441666666.67

[param.business_rates_multiplier_2017]
doc = "The multiplier in England in 2017-18: 47.9p in the pound (Department for Communities and Local Government, NNDR1 2017-18; search result)"
type = "real"
unit = "1"
value = 0.479

[param.business_rates_kept]
doc = "What the Treasury keeps of a change in business rates, after firms set it against their other taxes: 87%, £240m of £275m (HM Treasury, Autumn Budget 2017 policy costings; read)"
type = "real"
unit = "1"
value = 0.874

[var.business_rates_change]
label = "Business rates: change from the start"
doc = "Receipts in proportion to the multiplier, less what firms save in other taxes. The rateable values are set every few years, so they do not move with it"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(business_rates_2017 * business_rates_kept * trend_index * (business_rates_multiplier / business_rates_multiplier_2017 - 1.0))"

# ---- The apprenticeship levy
# OBR, Economic and fiscal outlook, November 2017, table 4.6 (read): £2.7bn in 2017-18. OBR, Economic
# and fiscal outlook, November 2015 (read): the levy, 0.5% of large employers' pay bills, is "economically
# equivalent to a payroll tax"; most of it falls on wages in the end, "a cumulative reduction in average
# earnings of around 0.3 per cent by 2020-21".

[lever.apprenticeship_levy]
label = "Apprenticeship levy"
group = "Taxes"
type = "real"
unit = "1"
default = 0.005
range = [0.0, 0.015]
leaning = "left"
capital_weight = 0.6
doc = "A tax on employers with a pay bill over £3m, spent on training apprentices: 0.5% of the pay bill since April 2017, £2.7bn in 2017-18. In time most of it comes out of pay, which is 0.3% lower for it."

[param.apprenticeship_levy_receipts_2017]
doc = "The levy's receipts in 2017-18, a month: £2.7bn a year (OBR, November 2017; read)"
type = "money"
unit = "GBP/month"
value = 225000000.0

[param.apprenticeship_levy_2017]
doc = "The levy's rate since April 2017: 0.5%"
type = "real"
unit = "1"
value = 0.005

[param.apprenticeship_levy_on_pay]
doc = "How much lower average pay is, in the end, for the levy at 0.5%: 0.3% (OBR, November 2015; read)"
type = "real"
unit = "1"
value = 0.003

[param.pay_pass_through_months]
doc = "Months over which the levy reaches pay, exponentially: eighteen, so that nine tenths is there in about the three and a half years of the OBR's figure"
type = "real"
unit = "1"
value = 18.0

[var.apprenticeship_levy_change]
label = "Apprenticeship levy: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(apprenticeship_levy_receipts_2017 * trend_index * (apprenticeship_levy / apprenticeship_levy_2017 - 1.0))"

[state.levy_in_pay]
label = "Apprenticeship levy: the part that has reached pay"
doc = "Average pay, for a levy above or below 0.5%, as a share"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.0
next = "levy_in_pay + (0.0 - apprenticeship_levy_on_pay * (apprenticeship_levy / apprenticeship_levy_2017 - 1.0) - levy_in_pay) / pay_pass_through_months"

# ---- Tax inspectors
# HM Treasury, Summer Budget 2015 policy costings (read), "Local compliance resource": about 1,300 more
# HMRC staff to deal with mid-size businesses, public bodies and affluent people bring in £15m, £135m,
# £360m, £640m and £920m in their first five years, as they are recruited and trained and as people
# reviewed comply later. Three steps of fifteen months each and £1,100m in the end give £10m,
# £129m, £374m, £646m and £884m. HMRC's staff cost £2,456m in 2017-18 for about 60,000 people, £41,000 each
# (HMRC, Annual Report and Accounts 2017-18; read).

[lever.tax_inspectors]
label = "Tax inspectors"
group = "Taxes"
type = "int"
unit = "person"
default = 0
range = [-5000, 5000]
leaning = "left"
capital_weight = 0.5
doc = "HMRC staff who check returns and chase unpaid tax, more or fewer than in 2017. Each 1,000 cost about £40m a year. They bring in about £100m in their second year and £700m in their fifth, once trained."

[param.tax_inspector_cost]
doc = "What a member of HMRC's staff costs a year: £41,000 (HMRC, Annual Report and Accounts 2017-18: £2,456m for about 60,000 people; read)"
type = "money"
unit = "GBP/year/person"
value = 41000

[param.tax_inspector_yield]
doc = "What one more member of compliance staff brings in a year in the end: £846,000, £1,100m for 1,300 (fitted to the five years of HM Treasury, Summer Budget 2015 policy costings; read)"
type = "money"
unit = "GBP/year/person"
value = 846154

[param.tax_inspector_months]
doc = "Months each of three steps takes: posts filled, staff trained, and cases closed with those checked paying in full later (fitted with the yield)"
type = "real"
unit = "1"
value = 15.0

[state.tax_inspectors_hired]
label = "Tax inspectors in post"
type = "real"
unit = "person"
phase = "accounts"
initial = 0.0
next = "tax_inspectors_hired + (tax_inspectors - tax_inspectors_hired) / tax_inspector_months"

[state.tax_inspectors_trained]
label = "Tax inspectors trained"
type = "real"
unit = "person"
phase = "accounts"
initial = 0.0
next = "tax_inspectors_trained + (tax_inspectors_hired - tax_inspectors_trained) / tax_inspector_months"

[state.tax_inspectors_working]
label = "Tax inspectors whose work has come in full"
type = "real"
unit = "person"
phase = "accounts"
initial = 0.0
next = "tax_inspectors_working + (tax_inspectors_trained - tax_inspectors_working) / tax_inspector_months"

[var.tax_inspectors_yield]
label = "Tax inspectors: what they bring in"
doc = "Tax paid that would have gone unpaid, against 2017's staff"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(tax_inspectors_working * tax_inspector_yield / year * trend_index)"

[var.tax_inspectors_cost]
label = "Tax inspectors: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(tax_inspectors_hired * tax_inspector_cost / year * trend_index)"

# ---- An energy price cap
# Ofgem, "Energy price cap will give 11 million a fairer deal from 1 January" (November 2018; read): the cap
# on default tariffs saves about £76 a year on average for 11 million customers, "around £1 billion"
# in all. Spread over all 27.2 million households it is about £37 each. The suppliers bear it.

[lever.energy_price_cap]
label = "Energy price cap"
group = "Environment"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
capital_weight = 0.8
# Levels: 0 none (2017; prepayment meters apart), 1 on default tariffs (from January 2019).
doc = "A cap set by Ofgem on what suppliers may charge the 11 million customers on their standard tariffs. It saves them about £76 a year each, £1bn in all, which the suppliers lose."

[param.energy_price_cap_saving]
doc = "What the cap saves customers a year: about £1bn (Ofgem, November 2018; read)"
type = "money"
unit = "GBP/year"
value = 1000000000.0

[var.energy_price_cap_share]
doc = "What the cap takes off a household's bill, on average over all households, at 2017's prices"
type = "real"
unit = "GBP/year/household"
phase = "accounts"
expr = "energy_price_cap_saving * energy_price_cap / (homes_2024 * household_per_home)"

# ---- The National Living Wage
# OBR, Economic and fiscal outlook, July 2015, annex B (read): a wage floor for people of 25 and over 13%
# higher than it would have been raises pay for about 6 million people, average earnings by 0.4%
# and consumer prices by 0.1%, and puts 0.2 points on unemployment, about 60,000 people, once in full.
# "The overall effects [move] linearly" with the size of the response, and half of what firms pay is passed on
# to prices. The lever is the wage at 2017's pay: the law's path to 60% of median pay by 2020 goes on.

[lever.national_living_wage]
label = "National Living Wage"
group = "Economy"
type = "money"
unit = "GBP/h"
default = 7.5
range = [6.5, 10.0]
leaning = "left"
capital_weight = 1.5
doc = "The least an employer may pay someone of 25 or over for an hour's work: £7.50 from April 2017. It rises with pay after that. £1 more raises pay for about 6 million people and costs about 60,000 jobs."

[param.national_living_wage_2017]
doc = "The National Living Wage from April 2017: £7.50 an hour (National Minimum Wage (Amendment) Regulations 2017; read)"
type = "money"
unit = "GBP/h"
value = 7.5

[param.living_wage_step]
doc = "The rise the OBR's figures are for: 13% (July 2015; read)"
type = "real"
unit = "1"
value = 0.13

[param.living_wage_on_pay]
doc = "Average pay, for a wage floor 13% higher: 0.4% up (OBR, July 2015; read)"
type = "real"
unit = "1"
value = 0.004

[param.living_wage_on_jobs]
doc = "The share of workers out of a job for a wage floor 13% higher: 0.2% (OBR, July 2015: 60,000 people; read)"
type = "real"
unit = "1"
value = 0.002

[param.living_wage_on_prices]
doc = "Consumer prices, for a wage floor 13% higher: 0.1% up (OBR, July 2015; read)"
type = "real"
unit = "1"
value = 0.001

[param.living_wage_people]
doc = "People whose pay rises with a wage floor 13% higher: about 6 million (OBR, July 2015; read)"
type = "real"
unit = "person"
value = 6000000.0

[param.living_wage_low_pay]
# The records hold a year's pay and not hours, so part-timers on more than the wage floor cannot be told
# from those on it. 8.1 million employees of 25 and over earn less than £17,000 a year. Raised by 13%
# they would gain £8.8bn; the OBR's 0.4% of all pay is £3.1bn, so each gains 4.6%.
doc = "The rise in a year's pay of each low-paid employee of 25 or over, for a wage floor 13% higher: 4.6%, so that all pay rises by the OBR's 0.4%"
type = "real"
unit = "1"
value = 0.0455

[param.living_wage_pay_full]
doc = "A year's pay at the National Living Wage of 2017, full time: £14,235, 36.5 hours a week. Below it the whole rise counts"
type = "money"
unit = "GBP/year/household"
value = 14235

[param.living_wage_pay_to]
doc = "The year's pay past which the wage floor changes nothing: £17,000, full time at about the 25th percentile of hourly pay, as far as the OBR has the rise reach (£8.94 an hour; ONS, Annual Survey of Hours and Earnings 2017, table 1.6a; read)"
type = "money"
unit = "GBP/year/household"
value = 17000

[state.living_wage_in_force]
label = "National Living Wage: how far the change has reached"
doc = "The change in the wage in steps of 13%, reached over about a year: it is set each April and firms adjust after (a judgement)"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.0
next = "living_wage_in_force + ((national_living_wage / national_living_wage_2017 - 1.0) / living_wage_step - living_wage_in_force) / 6.0"

[var.living_wage_pay_rises]
label = "People whose pay the wage floor raises"
doc = "Against the wage floor of 2017"
type = "real"
unit = "person"
phase = "accounts"
expr = "living_wage_people * max(living_wage_in_force, 0.0)"

[var.pay_from_law]
label = "Pay, for the wage floor and the apprenticeship levy"
doc = "Average pay against what it would be with the wage floor and the levy of 2017"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "1.0 + living_wage_on_pay * living_wage_in_force + levy_in_pay"

[state.pay_from_law_last]
doc = "The same, a month before"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "pay_from_law"

# ---- Flood defences
# National Audit Office, "Managing flood risk" (2020; read): £2.6bn of capital from 2015 to 2021 better protects
# 300,000 homes: £433m and 50,000 homes a year.

[lever.flood_defences]
label = "Flood defences"
group = "Environment"
type = "money"
unit = "GBP/month"
default = 36000000
range = [0, 120000000]
leaning = "left"
capital_weight = 0.4
doc = "Public money for flood and coastal defences in England: about £430m a year from 2015 to 2021, which better protects 50,000 homes a year. Schemes take about two years to build."

[param.flood_defences_2017]
doc = "Flood defence capital a month: £2.6bn over six years (NAO, 2020; read), £36m a month"
type = "money"
unit = "GBP/month"
value = 36000000

[param.flood_homes_a_month]
doc = "Homes better protected a month at the 2017 programme: 300,000 over six years (NAO, 2020; read)"
type = "real"
unit = "home/month"
value = 4166.6667

[var.flood_defences_cost]
label = "Flood defences: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((flood_defences - flood_defences_2017) * trend_index)"

[state.flood_defences_built]
label = "Flood schemes finished, against 2017's rate"
doc = "Schemes finished follow the money over about two years (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "flood_defences_built + (flood_defences / flood_defences_2017 - flood_defences_built) / 24.0"

[state.flood_homes_protected]
label = "Homes better protected from floods"
doc = "Homes in England better protected since May 2017"
type = "real"
unit = "home"
phase = "accounts"
initial = 0.0
next = "flood_homes_protected + times_step(flood_homes_a_month * flood_defences_built)"

# ---- Help to Buy
# National Audit Office, "Help to Buy: Equity Loan scheme, progress review" (2019; read): £3.3bn lent in 2017-18; "the
# rate of building had increased by 14.5% because of the scheme". New building was 183,570 of the
# 217,350 net additions of 2016-17 (Department for Communities and Local Government; read): without
# it 183,570 x (1 - 1 / 1.145), about 23,200 fewer homes a year. The loans are lent and paid back with a share of the
# price, so they add to the debt and not to the deficit.

[lever.help_to_buy]
label = "Help to Buy"
group = "Housing"
type = "int"
unit = "1"
default = 1
range = [0, 1]
leaning = "right"
capital_weight = 0.8
# Levels: 0 closed, 1 as in 2017.
doc = "Government loans of up to 20% of the price of a new home, 40% in London. It lent £3.3bn in 2017-18, which adds to the debt until it is paid back, and builders put up about 14% more homes for it."

[param.help_to_buy_loans]
doc = "Lent a month in 2017-18: £3.3bn a year (NAO, 2019; read)"
type = "money"
unit = "GBP/month"
value = 275000000.0

[param.help_to_buy_homes]
doc = "The share of a year's homes that would not be built without the scheme: 10.7%, 23,200 of 217,350 (NAO, 2019: 14.5% on new building; read)"
type = "real"
unit = "1"
value = 0.107

[state.help_to_buy_unlent]
label = "Help to Buy: loans not made since it closed"
doc = "The debt is lower by the loans not made"
type = "money"
unit = "GBP"
phase = "accounts"
initial = 0
next = "help_to_buy_unlent + times_step(round(help_to_buy_loans * trend_index * (1.0 - help_to_buy)))"

# ---- What the groups think of the fourth batch (judgements, sized as the terms above).

[var.standing_s49_11]
doc = "First-time buyers' relief: the young and renters +0.01. Business rates: the self-employed -0.01 for each 5p above 47.9p. The apprenticeship levy: none beyond the stances. The energy price cap: everyone +0.012 (68% backed it in 2017: YouGov, read), pensioners and low incomes +0.01 more. The National Living Wage: low incomes +0.02 and the self-employed -0.01 for each £1 above £7.50. Flood defences: the countryside +0.01 for each £400m a year above 2017's. Help to Buy closed: the young and renters -0.01. Council tax: everyone -0.02 for each tenth more (judgements, at the scale of the terms above)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "0.01 * (group_member[group: young] + group_member[group: renters]) * first_time_buyer_relief - 0.01 * group_member[group: self_employed] * (business_rates_multiplier - business_rates_multiplier_2017) / 0.05 + (0.012 + 0.01 * (group_member[group: pensioner] + group_member[group: low_income])) * energy_price_cap + (0.02 * group_member[group: low_income] - 0.01 * group_member[group: self_employed]) * (national_living_wage / national_living_wage_2017 - 1.0) * 7.5 + 0.01 * group_member[group: countryside] * (flood_defences / flood_defences_2017 - 1.0) - 0.01 * (group_member[group: young] + group_member[group: renters]) * (1 - help_to_buy) - 0.2 * (council_tax_bill / council_tax_base - 1.0)"

# ================================================================= stage S53: the fifth batch

# ---- The two-child limit
# HM Treasury, Summer Budget 2015 policy costings (read): the limit saves £315m in 2017-18, £700m,
# £1,055m and £1,365m in 2020-21, as more children are born under it. The lever is Universal Credit's
# `uc_child_limit` (households.toml). It counts for children born since April 2017, a share that grows
# to all children over 18 years. The households hold £24.7bn of £43.7bn of means-tested benefits, so the
# benefits bill holds the rest of the change.
# DWP (November 2025; read): ending the limit takes 1.7 points off child poverty before housing costs in
# 2026-27, its tenth year, and 2.2 in 2030-31. IFS (2024; search result): £2.5bn a year in the end, and 4 points off
# absolute child poverty.

[param.two_child_months]
doc = "Months until every child was born under the two-child limit: 18 years"
type = "real"
unit = "1"
value = 216.0

[state.two_child_births]
label = "Third and later children born under the two-child limit"
doc = "The share of third and later children the limit reaches: those born since April 2017, and families who claim afresh. It starts at nine months' worth, fitted to the four years of HM Treasury, Summer Budget 2015 policy costings"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.0417
next = "min(two_child_births + 1.0 / two_child_months, 1.0)"

[param.means_tested_beyond]
doc = "Means-tested benefits outside the households' single means test, for each pound within it: 0.77, £43.7bn against £24.7bn in 2017-18 (DWP and HMRC tables; read)"
type = "real"
unit = "1"
value = 0.77

[var.two_child_bill_change]
label = "Two-child limit: change beyond the households"
doc = "The part of a change in the two-child limit paid through the older benefits, which the households do not hold"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(means_tested_beyond * prev(two_child_total))"

# ---- The benefit cap
# DWP, benefit cap statistics to May 2017 (read): 68,079 households capped at May 2017, against 20,124 a
# year before under the cap of £26,000. Half lost £50 a week or less, a third £50 to £100 and 2% over
# £200: about £62 on average, £220m a year. DWP's impact assessment of August 2016 (read) has the
# lower cap save £155m in 2017-18, which leaves £65m for the cap of £26,000: 20,124 x £62 a week.
# No figure was found for poverty before housing costs, so none is given.

[lever.benefit_cap]
label = "Benefit cap"
group = "Welfare"
type = "int"
unit = "1"
default = 2
range = [0, 2]
leaning = "right"
capital_weight = 0.4
# Levels: 0 none, 1 £26,000 (2013 to 2016), 2 £20,000 and £23,000 in London (since November 2016).
doc = "The most a family out of work may get in benefits a year: £20,000, or £23,000 in London, since November 2016. It was £26,000 before. In May 2017 it held back 68,000 families, seven in ten of them lone parents, by about £62 a week."

[param.benefit_cap_saving_lower]
doc = "What the lower cap saves a month beyond the cap of £26,000: £155m in 2017-18 (DWP, impact assessment, August 2016; read)"
type = "money"
unit = "GBP/month"
value = 12916666.67

[param.benefit_cap_saving_first]
doc = "What a cap of £26,000 saves a month: £65m a year, 20,124 families at about £62 a week (DWP, benefit cap statistics to May 2017; read)"
type = "money"
unit = "GBP/month"
value = 5416666.67

[var.benefit_cap_cost]
label = "Benefit cap: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((select(benefit_cap <= 1, benefit_cap_saving_lower, 0) + select(benefit_cap == 0, benefit_cap_saving_first, 0)) * trend_index)"

[param.capped_lower]
doc = "Families held back by the cap of £20,000, and £23,000 in London, in May 2017: 68,079 (DWP, benefit cap statistics to May 2017; read)"
type = "real"
unit = "household"
value = 68079.0

[param.capped_first]
doc = "Families held back by the cap of £26,000 in May 2016: 20,124 (the same)"
type = "real"
unit = "household"
value = 20124.0

[var.households_capped]
label = "Families held back by the benefit cap"
doc = "Families whose benefits the cap cuts: 68,079 in May 2017, 20,124 under the cap of £26,000 in May 2016 (DWP; read)"
type = "real"
unit = "household"
phase = "labour"
expr = "select(benefit_cap == 2, capped_lower, select(benefit_cap == 1, capped_first, 0.0))"

# ---- Local Housing Allowance
# Alma Economics for Crisis, "Local Housing Allowance: options for reform" (2019; read), table B1, scenario 3a:
# moving the rates to the 30th percentile of local rents each year costs £480m in 2019-20 and
# £820m, £1,121m, £1,390m, £1,632m and £1,858m in the years after. The rates were frozen from April 2016.
# So the gap to local rents grows from nothing in April 2016 to £480m in the middle of 2019-20, and £340m
# a year after. 2,100 households are kept from homelessness in the first year and 8,000 in the sixth,
# and 55,000 fewer are in poverty by then.

[lever.local_housing_allowance]
label = "Local Housing Allowance"
group = "Welfare"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
capital_weight = 0.8
# Levels: 0 frozen in cash (April 2016 to March 2020), 1 set each year at the 30th percentile of local rents.
doc = "The most rent that benefits will pay a private tenant: frozen in cash since April 2016, or set each year so that three in ten local homes are within it. Rents move away from frozen rates, so catching up costs more each year: about £480m in 2019-20."

[param.lha_gap_first]
doc = "What rates at the 30th percentile cost for each month since April 2016, a year: £480m at 42 months, the middle of 2019-20 (Alma Economics, 2019; read)"
type = "money"
unit = "GBP/year"
value = 11428571.43

[param.lha_gap_later]
doc = "The same for each month after the middle of 2019-20: £340m a year (Alma Economics, 2019: £480m to £820m; read)"
type = "money"
unit = "GBP/year"
value = 28333333.33

[param.working_age_housing_benefit]
doc = "Working-age Housing Benefit in the households in 2017-18: £16.7bn"
type = "money"
unit = "GBP/year"
value = 16700000000.0

[param.private_rent_share]
doc = "The part of working-age Housing Benefit that goes to private tenants: about two fifths (a judgement). With prices uprating it, that much of the gap is already closed"
type = "real"
unit = "1"
value = 0.4

[var.lha_months]
doc = "Months since the freeze of April 2016"
type = "real"
unit = "1"
plain = true
phase = "labour"
expr = "12.0 + months_elapsed + 1.0"

[var.lha_gap]
label = "Local Housing Allowance: the gap to local rents"
doc = "What it would cost a year to bring the rates to the 30th percentile of local rents"
type = "real"
unit = "GBP/year"
phase = "labour"
expr = "max(lha_gap_first * min(lha_months, 42.0) + lha_gap_later * max(lha_months - 42.0, 0.0) - working_age_housing_benefit * private_rent_share * (benefit_cash_index - 1.0), 0.0)"

[var.lha_factor]
doc = "Working-age Housing Benefit against what the frozen rates pay"
type = "real"
unit = "1"
plain = true
phase = "labour"
expr = "1.0 + local_housing_allowance * lha_gap / (working_age_housing_benefit * benefit_cash_index)"

[param.lha_homes_kept]
doc = "Households kept from homelessness for each penny a year on the rates: 8,000 for £1,858m (Alma Economics, 2019; read)"
type = "real"
unit = "year/GBP"
value = 0.000000043057

[var.lha_homeless_fewer]
label = "Households kept from homelessness by Local Housing Allowance"
doc = "Counted as households fewer in temporary accommodation, one for one (a judgement)"
type = "real"
unit = "1"
plain = "households"
phase = "labour"
expr = "local_housing_allowance * lha_gap * lha_homes_kept"

# ---- The bank surcharge and the bank levy
# HMRC, "PAYE and corporate tax receipts from the banking sector" (2019; read): the levy raised £2.8bn and the surcharge
# £1.8bn in 2017-18. The surcharge has been 8% of bank profits above £25m since January 2016; the levy was
# 0.17% of short-term debts and 0.085% of long-term ones in 2017.
# Checks on a step: HM Treasury, Budget 2015 policy costings (read), the levy from 0.156% to 0.21% raises £925m, £2.9bn for 0.17%;
# Autumn Budget 2021 policy costings (read), the surcharge from 8% to 3% above £100m costs £975m in 2024-25, £195m a point.
# HMRC (2021; read) expects a cut in the surcharge to have "a small positive impact on business investment", with no
# figure. Here bank taxes weigh on business confidence as corporation tax does, pound for pound (a judgement).

[lever.bank_surcharge]
label = "Bank surcharge"
group = "Taxes"
type = "real"
unit = "1"
default = 0.08
range = [0.0, 0.2]
leaning = "left"
capital_weight = 0.6
doc = "An extra tax on banks' profits above £25m, on top of corporation tax: 8% since January 2016. It raised £1.8bn in 2017-18, so each point is about £225m a year."

[param.bank_surcharge_2017]
doc = "The surcharge in May 2017: 8% (HMRC, 2019; read)"
type = "real"
unit = "1"
value = 0.08

[param.bank_surcharge_receipts_2017]
doc = "The surcharge's receipts in 2017-18, a month: £1.8bn a year (HMRC, 2019; read)"
type = "money"
unit = "GBP/month"
value = 150000000.0

[var.bank_surcharge_change]
label = "Bank surcharge: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(bank_surcharge_receipts_2017 * trend_index * (bank_surcharge / bank_surcharge_2017 - 1.0))"

[lever.bank_levy]
label = "Bank levy"
group = "Taxes"
type = "real"
unit = "1"
default = 1.0
range = [0.0, 2.0]
leaning = "left"
capital_weight = 0.6
doc = "A yearly tax on what large banks owe, as a multiple of the 2017 rates: 0.17% of short-term debts and half that on long-term ones. It raised £2.8bn in 2017-18."

[param.bank_levy_receipts_2017]
doc = "The levy's receipts in 2017-18, a month: £2.8bn a year (HMRC, 2019; read)"
type = "money"
unit = "GBP/month"
value = 233333333.33

[var.bank_levy_change]
label = "Bank levy: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(bank_levy_receipts_2017 * trend_index * (bank_levy - 1.0))"

[param.corporation_tax_point]
doc = "A point of corporation tax in 2017-18, a month: about £2.9bn a year, a nineteenth of £55bn (HMRC, tax and NIC receipts, annual table; read)"
type = "money"
unit = "GBP/month"
value = 241666666.67

[var.bank_taxes_confidence]
doc = "What a change in the bank surcharge and levy takes off business confidence, a point for each point of corporation tax it is worth"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "(bank_surcharge_receipts_2017 * (bank_surcharge / bank_surcharge_2017 - 1.0) + bank_levy_receipts_2017 * (bank_levy - 1.0)) / corporation_tax_point"

# ---- Student maintenance grants
# Institute for Fiscal Studies, BN174 (2015; read): grants of up to £3,489 a year (2016 prices) went to students from homes
# with under £42,620 a year and came to £2.0bn for a year's 362,000 students. They were ended for new
# students in September 2016 and replaced by loans. IFS, BN211 (2017; read): bringing them back "would increase measured
# public borrowing by around £2 billion" and make "no difference to the amount of cash-in-pockets". The loans
# they replace are not lent, so the debt hardly moves, and households spend no more (economy.toml). £2.0bn over 362,000 is £5,525 a student, about £6,260 off the
# debt with its interest. Since the cash is the same, no effect on student numbers is given.

[lever.maintenance_grant]
label = "Student maintenance grant"
group = "Education"
type = "money"
unit = "GBP/student"
default = 0
range = [0, 5000]
leaning = "left"
capital_weight = 0.8
doc = "A yearly grant for living costs to students from poorer homes in England, in place of part of their loan. It ended for new students in 2016. A grant of £3,500 adds £2bn a year to the deficit and takes about £6,300 off a graduate's debt."

[param.maintenance_grant_2015]
doc = "The full grant before it was ended: £3,489 a year (IFS, BN174, 2015; read)"
type = "money"
unit = "GBP/student"
value = 3489

[param.maintenance_grants_cost_full]
doc = "What grants of up to £3,489 cost a month once every year of students has them: £2.0bn a year (IFS, BN174, 2015, and BN211, 2017; read)"
type = "money"
unit = "GBP/month"
value = 166666666.67

[param.maintenance_grant_off_debt]
doc = "What each pound of the full grant takes off the average debt on graduation: £1.80, as £3,489 takes off £6,260 (IFS, BN174, 2015: £2.0bn over 362,000 students, with interest as on fees; read)"
type = "real"
unit = "1"
value = 1.795

[state.maintenance_grant_paid]
label = "Student maintenance grant, as paid"
doc = "The full grant on average over all years of students. It starts with new students each September: half the change the first year, and half of what is left each year after (a judgement; a degree takes three years)"
type = "real"
unit = "GBP/student"
phase = "accounts"
initial = 0.0
next = "select(calendar_month == 8, maintenance_grant_paid + (maintenance_grant - maintenance_grant_paid) / 2.0, maintenance_grant_paid)"

[var.maintenance_grants_cost]
label = "Student maintenance grants: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(maintenance_grants_cost_full * maintenance_grant_paid / maintenance_grant_2015 * trend_index)"

[state.maintenance_loans_unlent]
label = "Student loans the grants have replaced"
doc = "The debt is lower by the loans not made"
type = "money"
unit = "GBP"
phase = "accounts"
initial = 0
next = "maintenance_loans_unlent + times_step(maintenance_grants_cost)"

# ---- Regulated rail fares
# DfT, "Rail factsheet 2018" (read): passengers paid £9.7bn in 2017-18. ORR, "Rail fares index, January 2018" (read): the government caps the
# yearly rise in regulated fares at July's rise in retail prices. DfT, "Rail fares freeze: passenger savings estimate" (2025; read): fares 5.8%
# lower save passengers £600m, with other fares moving in line. A written answer (December 2025; search result) puts the net cost at £145m, as more people
# travel: an elasticity of about -0.76. DfT's estimation study (2016; read) has "around -0.6 seems reasonable". ORR (read):
# 1.76bn journeys in 2018-19, up 3.0% on the year, so 1.71bn in 2017-18.

[lever.rail_fare_rise]
label = "Rail fare rises"
group = "Transport"
type = "real"
unit = "1"
default = 0.0
range = [-0.1, 0.05]
leaning = "right"
capital_weight = 0.6
doc = "How far above retail prices season tickets and other regulated rail fares may rise each January: not at all since 2014. Each point less saves passengers £97m a year and costs the public about £25m, as more people travel."

[param.rail_revenue_2017]
doc = "What rail passengers paid in 2017-18, a month: £9.7bn a year (DfT, Rail factsheet 2018; read)"
type = "money"
unit = "GBP/month"
value = 808333333.33

[param.rail_fare_elasticity]
doc = "Journeys change by this for each 1% on fares: -0.76, from DfT's £600m saved and £145m net cost for fares 5.8% lower (2025; read, and search result). DfT's study of 2016 has about -0.6 (read)"
type = "real"
unit = "1"
value = -0.76

[param.rail_journeys_2017]
doc = "Rail journeys in Great Britain in 2017-18: 1.71bn (ORR, passenger rail usage 2018-19 Q4; read)"
type = "real"
unit = "journey"
value = 1708000000.0

[state.rail_fares_level]
label = "Rail fares against retail prices"
doc = "Fares against 2017's, after retail prices. It moves each January"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "select(calendar_month == 0, rail_fares_level * (1.0 + rail_fare_rise), rail_fares_level)"

[state.rail_demand]
doc = "Journeys against what they would be at 2017's fares: they follow fares over about six months (a judgement; the elasticity is for a year)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "rail_demand + (pow(rail_fares_level, rail_fare_elasticity) - rail_demand) / 4.0"

[var.rail_journeys]
label = "Rail journeys"
doc = "Journeys by rail a year in Great Britain: about 1.71bn in 2017-18. They move with fares; nothing else moves them here"
type = "real"
unit = "journey"
phase = "labour"
expr = "rail_journeys_2017 * rail_demand"

[var.rail_fares_cost]
label = "Rail fares: cost against the start"
doc = "Fares not paid, which the public makes up to the operators"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "0 - round(rail_revenue_2017 * trend_index * (rail_fares_level * rail_demand - 1.0))"

# ---- Strategic roads
# National Audit Office, "Progress with the Road Investment Strategy" (2017; read): £11.4bn of capital for England's motorways and main A roads
# from 2015 to 2020, £2.28bn a year. DfT, "Road investment strategy: economic analysis" (2015; read): £9.4bn on 127 schemes cuts the time lost to
# congestion across all roads by 1.9%.

[lever.strategic_roads]
label = "Motorways and main roads"
group = "Transport"
type = "money"
unit = "GBP/month"
default = 190000000
range = [0, 400000000]
leaning = "right"
capital_weight = 0.6
doc = "Capital for England's motorways and main A roads: £11.4bn from 2015 to 2020, about £2.3bn a year. Schemes take years to build. Each £1bn more cuts the time all drivers lose to congestion by about 0.2%."

[param.strategic_roads_2017]
doc = "Capital for the strategic road network a month: £11.4bn over five years (NAO, 2017; read)"
type = "money"
unit = "GBP/month"
value = 190000000

[param.strategic_roads_programme]
doc = "The schemes of the first strategy: £9.4bn (DfT, 2015; read)"
type = "money"
unit = "GBP"
value = 9400000000.0

[param.strategic_roads_time]
doc = "The time lost to congestion that those schemes save, across all roads: 1.9% (DfT, 2015; read)"
type = "real"
unit = "1"
value = 0.019

[var.strategic_roads_cost]
label = "Motorways and main roads: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((strategic_roads - strategic_roads_2017) * trend_index)"

[state.strategic_roads_building]
doc = "Schemes finished a month follow the money over about two years (a judgement), against 2017's programme"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "strategic_roads_building + (strategic_roads / strategic_roads_2017 - 1.0 - strategic_roads_building) / 24.0"

[state.strategic_roads_saved]
label = "Time saved on the roads by motorways and main roads"
doc = "The share of time lost to congestion that schemes beyond 2017's programme have saved"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.0
next = "strategic_roads_saved + strategic_roads_time * strategic_roads_building * times_step(strategic_roads_2017 * 1.0) / strategic_roads_programme"

# ---- What the groups think of the fifth batch (judgements, sized as the terms above).

[var.standing_s53]
doc = "The two-child limit ended: parents and low incomes +0.01, everyone -0.006 (60% would keep it and 28% would end it: YouGov, July 2024, search result). The benefit cap ended: low incomes +0.01, everyone -0.004. Local Housing Allowance at local rents: renters +0.015. The bank surcharge and the bank levy: high incomes -0.005 for each doubling. A maintenance grant of £3,489: the young +0.015 and parents +0.005. Rail fares: people in work -0.015 and the young -0.005 for each 5 points a year above prices. Motorways and main roads: motorists +0.01 and the countryside +0.005 for each doubling (judgements, at the scale of the terms above)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "(0.01 * (group_member[group: parents] + group_member[group: low_income]) - 0.006) * (uc_child_limit - 2) / 2.0 + (0.01 * group_member[group: low_income] - 0.004) * (2 - benefit_cap) / 2.0 + 0.015 * group_member[group: renters] * local_housing_allowance - 0.005 * group_member[group: high_income] * (bank_surcharge / bank_surcharge_2017 - 1.0) - 0.005 * group_member[group: high_income] * (bank_levy - 1.0) + (0.015 * group_member[group: young] + 0.005 * group_member[group: parents]) * maintenance_grant / maintenance_grant_2015 - (0.015 * group_member[group: in_work] + 0.005 * group_member[group: young]) * rail_fare_rise / 0.05 + (0.01 * group_member[group: motorists] + 0.005 * group_member[group: countryside]) * (strategic_roads / strategic_roads_2017 - 1.0)"

# ================================================================= stage S54: disability benefits

# ---- Disability benefit rules
# DWP, "Spring Statement 2025 health and disability benefit reforms: impacts" (read): a stricter test for
# Personal Independence Payment (four points on one daily living activity) saves £3.5bn of £34.2bn in
# 2029-30 (table A2) and puts 200,000 more people in relative poverty before housing costs, 300,000
# after them (table B2). At 2017's pay (£505 a week against about £790 on the OBR's forecast; remembered)
# £3.5bn is £2.2bn, 11% of the £20bn a year of disability benefits, Employment and Support Allowance and
# Carer's Allowance the households hold. So 11% of the homes with an award lose it. DWP's savings build up
# over four years as claims and reviews come in; here nine tenths of the change is through in 41 months.
# The rates themselves are not a lever: a cut of a tenth in every award lowers median income, and the
# poverty line with it, by as much as it takes from the poor, and no published figure was found for it.
# The other way: the Upper Tribunal ruled late in 2016 that distress on journeys counts for the mobility
# part. The government's rules of February 2017 shut it out. DWP's equality analysis of those rules, table 8
# (in Mind, 2020; read): 164,000 of the people then on it would have £35.65, £57.45 or £21.80 a week more
# (21,000, 71,500 and 71,500 people), £39 on average, £334m a year.

[lever.disability_rules]
label = "Disability benefit rules"
group = "Welfare"
type = "int"
unit = "1"
default = 1
range = [0, 2]
leaning = "left"
capital_weight = 1.0
# Levels: 0 a stricter test, 1 the rules of February 2017, 2 distress on journeys counts too.
doc = "Who qualifies for disability benefits. A stricter test takes them from one home in nine: £2bn a year less in the end, and near 200,000 more people in poverty. The wider rule, set by a tribunal and undone in 2017, pays 164,000 people £39 a week more."

[param.disability_stricter_share]
doc = "Homes that lose their disability benefits under the stricter test: 11%, £2.2bn a year at 2017's pay (DWP, Spring Statement 2025 health and disability benefit reforms, table A2: £3.5bn in 2029-30; read)"
type = "real"
unit = "1"
value = 0.11

[param.disability_wider_share]
doc = "Homes that get more under the wider rule: 164,000 people (DWP's equality analysis of February 2017, in Mind, 2020; read) of 2.42 million homes with these benefits"
type = "real"
unit = "1"
value = 0.068

[param.disability_award_rise]
doc = "What the wider rule adds to an award: £39.13 a week on average (DWP's equality analysis of February 2017, in Mind, 2020; read)"
type = "money"
unit = "GBP/year/household"
value = 2035

[param.disability_review_months]
doc = "How fast awards follow the rules, as cases are reviewed: nine tenths of the way in 41 months, as DWP's savings build up over four years"
type = "real"
unit = "1"
value = 18.0

[state.disability_awards_lost]
label = "Disability benefit awards lost"
doc = "The share of homes with disability benefits that a stricter test has taken them from"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.0
next = "disability_awards_lost + (select(disability_rules == 0, disability_stricter_share, 0.0) - disability_awards_lost) / disability_review_months"

[state.disability_awards_raised]
label = "Disability benefit awards raised"
doc = "The share of homes with disability benefits that the wider rule has given more"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.0
next = "disability_awards_raised + (select(disability_rules == 2, disability_wider_share, 0.0) - disability_awards_raised) / disability_review_months"

[var.standing_s54]
doc = "Disability benefit rules, each step wider: low incomes +0.01 and those out of work +0.01, everyone -0.002 (judgements, at the scale of the terms above)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "(0.01 * group_member[group: low_income] + 0.01 * group_member[group: out_of_work] - 0.002) * (disability_rules - 1)"
'''
