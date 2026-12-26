"""The first batch of new policies of the 2017 game (docs/S49-DESIGN.md, part 4;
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

Disability benefits. Read for them:
- DWP, "Spring Statement 2025 health and disability benefit reforms: impacts" (2025), tables A2 and B2.
- DWP's equality analysis of the Personal Independence Payment rules of February 2017, table 8, as printed in
  Mind, "Response to PIP mobility statistics" (2020).
The policy:
- Disability benefit rules: who qualifies; poverty. (The records' placing of these benefits, and its
  sources, are in tools/uk/households.py.)

Stage S57, the sixth batch. Read in that stage:
- HM Treasury, Budget 2018 policy costings; Autumn Budget 2017 policy costings. OBR, "Economic and fiscal
  outlook", October 2018.
- Ministry of Housing, "Social housing sales, England 2016-17"; "Right to Buy sales in England, 2016-17 Q4".
- Martin, Lomas and Claxton, "Is an ounce of prevention worth a pound of cure?", BMJ Open (2020); Department of Health,
  "Public health grants to local authorities, 2017 to 2018".
- Health Foundation and King's Fund, "Social care funding options" (2018).
- House of Commons Library, CBP 7436 and CBP 8655, on student nurses.
- Villa, "The effects of youth clubs on education and crime" (working paper, 2024).
- DCMS, "Gaming machines and social responsibility measures: final impact assessment" (2018).
- National Audit Office, "The Syrian Vulnerable Persons Resettlement programme" (2016) and "Improving local bus
  services in England outside London" (2020, summary); Home Office, immigration statistics to June 2017.
- Home Office, "Immigration health charge: impact assessment" (2018).
- DfT, "Annual bus statistics: England 2017/18"; Dargay and Hanly, "The demand for local bus services in England" (2002).
- HMRC, "Evaluation of the research and development expenditure credit" (2020).
- YMCA, "Out of service" (2021), on councils' spending on youth services.
Search results only:
- Councils' spending on youth services in 2017/18 in that year's prices.
The policies:
- The council housing borrowing cap; Right to Buy; homes built and council homes sold.
- The public health grant; healthy life. A cap on care costs; care home places the public pays for. The nursing
  bursary; student nurses.
- Youth services; crime. The top stake on betting machines; money lost on them.
- Refugee resettlement and the immigration health surcharge; net migration.
- Bus services; bus journeys. The research and development tax credit; research and development.

Stage S60, the seventh batch. Read in that stage:
- Ministry of Housing, "Rough Sleeping Initiative 2018: impact evaluation" (2019) and "Rough sleeping statistics: autumn
  2017, England"; HMRC, quarterly stamp duty land tax statistics, Q3 2018; HM Treasury, Autumn Budget 2024.
- Institute for Fiscal Studies, "Tax, private school fees and state school spending" (2023).
- Institute for Fiscal Studies and the Education Endowment Foundation, "Magic Breakfast: evaluation report" (2016); FFT
  Education Datalab on the cost of school breakfasts (May 2017); DfE, "Pupil absence in schools in England: 2016 to 2017".
- Home Office, "Violence reduction units: evaluation for the year ending March 2023"; PA's count of NHS England's hospital
  figures for 2019-20, in a newspaper.
- National Audit Office, "Improving the prison estate" (2020); Ministry of Justice, "10,000 extra prison places" (August
  2019); National Offender Management Service, annual digest 2016/17.
- Defra, "UK plan for tackling roadside nitrogen dioxide concentrations: technical report" (July 2017).
- HMRC, "Introduction of plastic packaging tax", impact note; Defra, impact assessment on the carrier bag charge (2021).
- Frontier Economics for the BBC, "Review of over-75s funding" (2018).
- DWP, "Income-related benefits: estimates of take-up, 2017 to 2018"; Independent Age, "The cost of pensioner poverty and
  non-take-up of Pension Credit" (2020).
- HM Treasury, Summer Budget 2015 and Budget 2018 policy costings, and Autumn Statement 2022; OBR, July 2015.
- Migration Observatory on the family migration rules of 2012; Migration Advisory Committee, "Family visa financial
  requirements review" (2025); Home Office, impact assessment of the family migration rules (2012).
- A newspaper's report of a DWP memo on the benefit cap and child poverty (May 2015).
Search results only:
- The 252,000 second homes and lets bought in 2017-18.
The policies:
- Help for rough sleepers; people sleeping rough. The second-home surcharge; second homes and lets bought.
- VAT on private school fees; pupils at private schools. School breakfasts; absence from primary school.
- Violence reduction units; hospital stays after violence. Prison places; prisoners in crowded cells.
- Clean air zones; nitrogen dioxide on the worst roads. A plastic packaging tax; emissions. The carrier bag charge; bags.
- Free TV licences and how Pension Credit is claimed; pensioner poverty.
- The Annual Investment Allowance; business investment. The family visa income; net migration.

Stage S70, the eighth batch. Read in that stage:
- Institute for Fiscal Studies, BN217, "Higher education finance: what are the options?" (October 2017) on the repayment threshold.
- DfE, "Evaluation of the 16 to 19 Bursary Fund: year 3 report" (RR346); "Participation in education, training and
  employment: 2016" (SFR29/2017); IFS working paper 25/06 on Education Maintenance Allowance.
- DfE, "Pupil premium 2017 to 2018: allocations" and the conditions of grant for infant free school meals; ISER, University
  of Essex, on the take-up of infant meals.
- HM Treasury, policy costings: Summer Budget 2015, Autumn Statement 2016, Budget 2018 and Budget 2020; HMRC, non-structural
  tax relief statistics.
- DWP, statistical summary, November 2017; "Proposed benefit and pension rates 2018 to 2019".
- DWP, "Evaluation of removal of the spare room subsidy" (2015). OBR, July 2015, on social rents and affordable homes.
- Ministry of Justice, "Post-implementation review of Part 1 of LASPO" (2019); Legal Aid Practitioners Group on the legal aid
  statistics of December 2018.
- Home Office, impact assessment of the Graduate Route (2021).
- DfT, annual report and accounts 2018-19, core expenditure tables.
Read later:
- DfE, universal infant free school meals, allocations by school for 2017 to 2018, £649.0m added up.
- DWP, written answers 109181 (October 2017), 414,000 homes with the cut for a spare room in May 2017, and 245853 (April
  2019), £320m a year in 2017/18.
- DWP, benefit expenditure and caseload tables, Spring Statement 2019: 826,000 people paid Carer's Allowance in 2017/18.
The policies:
- The student loan repayment threshold; the pupil premium, GCSEs; Education Maintenance Allowance, 16 and 17 year olds in
  full-time education; infant school meals, infants who have a school lunch.
- Entrepreneurs' relief, insurance premium tax, a digital services tax and the Employment Allowance.
- The cut for a spare room, the sickness benefit top-up and Carer's Allowance. Social rents; homes built.
- Legal aid; civil cases helped. Work visas after study; net migration. High Speed 2.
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
    "cgt_higher_rate": (0.05, {"state": 0.5}),
    "dividend_allowance": (1000, {"state": -0.3}),
    "police_officers": (5000, {"order": 0.5}),
    "working_age_uprating": (1, {"state": 0.3}),
    "minimum_unit_price": (1, {"order": 0.2}),
    "first_time_buyer_relief": (1, {"state": -0.2}),
    "business_rates_multiplier": (0.05, {"state": 0.4}),
    "apprenticeship_levy": (0.005, {"state": 0.3}),
    "tax_inspectors": (2500, {"state": 0.3}),
    "energy_price_cap": (1, {"state": 0.5}),
    "national_living_wage": (1, {"state": 0.5}),
    "flood_defences": (400_000_000, {"green": 0.3}),
    "help_to_buy": (1, {"state": 0.2}),
    # More children counted, a looser cap and higher rates all move the state outwards.
    "uc_child_limit": (1, {"state": 0.2}),
    "benefit_cap": (1, {"state": -0.2}),
    "local_housing_allowance": (1, {"state": 0.2}),
    "bank_surcharge": (0.04, {"state": 0.3}),
    "bank_levy": (0.5, {"state": 0.3}),
    "maintenance_grant": (3500, {"state": 0.3}),
    "rail_fare_rise": (0.05, {"state": -0.2}),
    "strategic_roads": (83_333_333, {"green": -0.3}),
    "disability_rules": (1, {"state": 0.3}),
    "council_borrowing": (1, {"state": 0.4}),
    "right_to_buy": (1, {"state": -0.4}),
    "public_health_grant": (100_000_000, {"state": 0.3}),
    "care_cost_cap": (1, {"state": 0.4}),
    "nurse_bursary": (1, {"state": 0.3}),
    "youth_services": (35_000_000, {"state": 0.2}),
    "betting_stake": (1, {"order": 0.1}),
    "refugees_resettled": (5000, {"nation": -0.4}),
    "health_surcharge": (200, {"nation": 0.3}),
    "bus_services": (20_000_000, {"green": 0.2}),
    "rd_tax_credit": (0.05, {"state": -0.2}),
    "rough_sleeping_help": (2_500_000, {"state": 0.2}),
    "second_home_surcharge": (0.02, {"state": 0.3}),
    "school_fees_vat": (0.2, {"state": 0.7}),
    "school_breakfasts": (1, {"state": 0.3}),
    "violence_reduction": (6_000_000, {"order": 0.2}),
    "prison_places": (41_666_667, {"order": 0.4}),
    "clean_air_zones": (1, {"green": 0.4}),
    "plastic_packaging_tax": (200, {"green": 0.4}),
    "bag_charge": (1, {"green": 0.2}),
    "tv_licences": (1, {"state": 0.2}),
    "pension_credit_claims": (1, {"state": 0.3}),
    "investment_allowance": (400_000, {"state": -0.1}),
    "family_visa_income": (10_000, {"nation": 0.4}),
    "loan_repayment_threshold": (4000, {"state": 0.2}),
    "education_maintenance": (30, {"state": 0.3}),
    "pupil_premium": (660, {"state": 0.3}),
    "infant_meals": (1, {"state": 0.3}),
    "entrepreneurs_relief": (4_500_000, {"state": -0.3}),
    "insurance_premium_tax": (0.02, {"state": 0.3}),
    "digital_services_tax": (0.02, {"state": 0.3}),
    "employment_allowance": (1000, {"state": -0.2}),
    "spare_room_rule": (1, {"state": 0.3}),
    "sickness_top_up": (1, {"state": 0.3}),
    "carers_allowance": (10, {"state": 0.2}),
    "social_rents": (1, {"state": -0.2}),
    "legal_aid": (1, {"state": 0.2, "order": -0.2}),
    "post_study_visa": (1, {"nation": -0.5}),
    "high_speed_2": (1, {"state": 0.2}),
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

[state.pay_last_july]
doc = "Average private pay last July, the base for the next year's rise in earnings (the first month's before the first July)"
type = "real"
unit = "GBP/month/person"
phase = "accounts"
initial = {{pay_start}}
next = "select(calendar_month == 6, private_pay_per_worker, pay_last_july)"

[state.earnings_growth_july]
label = "Earnings growth in the year to July"
doc = "The rise in average pay in the year to last July, by which April's rise in the State Pension is set, as the law sets it by the year to May to July: 2.4% for the rise of April 2017 (DWP, Abstract of statistics 2018; read)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.024
next = "select(calendar_month == 6 and months_elapsed >= 12, private_pay_per_worker / pay_last_july - 1.0, select(calendar_month == 6, earnings_growth_july_2017, earnings_growth_july))"

[param.earnings_growth_july_2017]
doc = "Earnings growth in the year to May to July 2017, for the rise of April 2018: 2.3% (DWP, Abstract of statistics 2018; read)"
type = "real"
unit = "1"
value = 0.023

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
expr = "select(state_pension_uprating == 0, inflation_september, select(state_pension_uprating == 1, earnings_growth_july, select(state_pension_uprating == 2, max(inflation_september, earnings_growth_july), max(max(inflation_september, earnings_growth_july), triple_lock_floor))))"

[state.state_pension_uprated]
label = "State Pension against its trend"
doc = "The State Pension against the economy's trend, which the rest of the benefits bill follows: 1 at the start. In cash it rises each April by the rule's rise and stands still between, so it falls behind the trend and catches up in April"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "state_pension_uprated * (1.0 + select(calendar_month == 3, state_pension_rise, 0.0)) / (1.0 + inflation_target + productivity_growth + labour_force_growth_now)"

[var.state_pension_rise_cost]
label = "State Pension's yearly rise"
doc = "What this April's rise adds to the State Pension's bill, from the month after; nothing in the other months"
type = "money"
unit = "GBP/month"
phase = "accounts"
expr = "select(calendar_month == 3, round(state_pension_rise * benefits_bill * state_pension_share * state_pension_uprated * pensioners_index * trend_index), 0)"

# The records' incomes are a year's, as the poverty figures count them (DWP, Households below average income), so their
# State Pension takes each April's rise over the twelve months around it: a twelfth a month from October, when the rule's
# figures are known, to September.
[state.state_pension_in_year]
label = "State Pension of the year around the month, against its trend"
doc = "The State Pension the household records hold, against the economy's trend: a year's income, so each April's rise comes in over the twelve months around it"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "state_pension_in_year * (1.0 + state_pension_rise / 12.0) / (1.0 + inflation_target + productivity_growth + labour_force_growth_now)"

# The State Pension's bill follows the number of pensioners too (DWP: 12.8 million in
# 2017/18, 12.6 million in 2018/19 and 12.9 million in 2023/24, with the age at 66 by then; benefit expenditure and
# caseload tables, Spring Statement 2019; read). The number follows people of 65 and over, less the women who wait
# longer until November 2018, while their age rises to 65. What a higher age takes off is `state_pension_age_cost`.
[param.women_waiting_for_pension]
doc = "The share of the pensioners of May 2017 whose places stay empty while women's State Pension age rises from 63 years and 10 months to 65: 14 months of women aged 64, about 410,000, of 12.8 million (Pensions Act 2011; ONS, population by age, mid-2017; DWP, caseload)"
type = "real"
unit = "1"
value = 0.032

[param.women_waiting_months]
doc = "Months from the start of the game to November 2018, when women's State Pension age reaches 65"
type = "int"
unit = "1"
value = 18

[var.people_of_65]
label = "People aged 65 and over"
type = "real"
unit = "person"
phase = "accounts"
expr = "sum(select(coord(age) >= 65, population, 0.0), region, sex, age)"

[state.people_of_65_first]
doc = "People aged 65 and over in the first month; -1 until it is known"
type = "real"
unit = "person"
phase = "accounts"
initial = -1.0
next = "select(people_of_65_first < 0.0, people_of_65, people_of_65_first)"

[state.pensioners_index]
label = "Pensioners against 2017"
doc = "How many people draw the State Pension at 2017's age, against the first month: it follows the people aged 65 and over, less the women whose pension age is still rising to 65"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "select(people_of_65_first < 0.0, 1.0, people_of_65 / people_of_65_first) - women_waiting_for_pension * min((months_elapsed + 1.0) / women_waiting_months, 1.0)"

[param.pension_tax_share]
doc = "Income tax on each £1 more of State Pension: 12p, as the household records pay it at the rates of 2017-18"
type = "real"
unit = "1"
value = 0.12

[var.more_pensioners_tax]
label = "Income tax from more pensioners"
doc = "Income tax on the State Pensions of the pensioners added since 2017, whom the household records do not hold"
type = "money"
unit = "GBP/month"
phase = "income"
expr = "round(pension_tax_share * benefits_bill * state_pension_share * state_pension_uprated * (pensioners_index - 1.0) * trend_index)"

# ---- The State Pension age in law
#
# The age follows the law of June 2017 (`follows` in tools/uk/years/2017.toml) until the player sets it. People born from
# 6 December 1953 reach the age later and later, and nobody reaches it from then to 6 March 2019; those born from
# 6 October 1954 reach it at 66 (Pensions Act 2011, section 1). From April 2026 to March 2028 it rises to 67 in the
# same way (Pensions Act 2014, section 26). The timetable holds the age of the youngest person who draws the pension.
#
# The labour force. The rise to 66 put 7.4% more of the men and 8.5% more of the women of 65 in work (Institute for Fiscal
# Studies, "The effect of increasing the state pension age to 66 on labour market activity", WP202207, 2022; read), about
# 55,000 people (the Institute's summary; search result). The labour
# force's growth in the game is what forecasters had, and they had the law in it, so only a gap from the law moves it.

[table.state_pension_age_timetable]
kind = "curve"
x_unit = "1"
unit = "1"
points = [{ x = 19.0, y = 65.0 }, { x = 22.0, y = 65.21 }, { x = 41.0, y = 66.0 }, { x = 107.0, y = 66.0 }, { x = 130.0, y = 67.0 }]

[lever.pension_age_rises]
label = "Rises already in law"
group = "Pensions"
type = "int"
unit = "1"
default = 1
range = [0, 1]
leaning = "right"
follows = "pension_age_rises_due"
doc = "Whether the State Pension age goes up as the law of 2017 has it: from 65 to 66 between December 2018 and October 2020, and to 67 between April 2026 and March 2028. Stopped, it stays where it is."

[var.pension_age_by_law]
doc = "The age follows the timetable: the rises are not stopped, and no bill has just put the age below the law's"
type = "bool"
unit = "1"
phase = "accounts"
expr = "pension_age_rises == 1 and (state_pension_age >= prev(state_pension_age_due) or state_pension_age >= law_pension_age)"

[var.pension_age_next_month_is]
doc = "The State Pension age next month with no bill passed"
type = "real"
unit = "1"
phase = "accounts"
expr = "select(pension_age_by_law, max(state_pension_age, curve(months_elapsed + 1.0, state_pension_age_timetable)), state_pension_age)"

[state.state_pension_age_set]
doc = "The State Pension age the player last set, or brought back into the law's timetable; 65 at the start"
type = "real"
unit = "1"
phase = "accounts"
initial = 65.0
next = "select(state_pension_age != state_pension_age_due, state_pension_age, select(pension_age_by_law and pension_age_rises_due == 0, pension_age_next_month_is, state_pension_age_set))"

[state.pension_age_rises_due]
doc = "1 while the age follows the timetable; a bill that lowers the age below the law's stops it"
type = "int"
unit = "1"
phase = "accounts"
initial = 1
next = "select(pension_age_by_law, 1, 0)"

[state.state_pension_age_due]
doc = "The State Pension age next month with no bill passed, which the policy follows"
type = "real"
unit = "1"
phase = "accounts"
initial = 65.0
next = "pension_age_next_month_is"

[var.pension_age_next]
label = "State Pension age: the next age in law"
doc = "The whole age the timetable takes the State Pension age to next; 0 when it has no more to do"
type = "int"
unit = "1"
phase = "politics"
expr = "select(pension_age_rises_due == 0 or state_pension_age_due >= 67.0, 0, select(state_pension_age_due >= 66.0, 67, 66))"

[var.pension_age_next_at]
label = "State Pension age: when it gets there"
doc = "Months from May 2017 to October 2020 for 66, and to March 2028 for 67"
type = "int"
unit = "1"
phase = "politics"
expr = "select(pension_age_next == 67, 130, select(pension_age_next == 66, 41, 0))"

[param.pension_age_labour]
doc = "People more in the labour force for each year the State Pension age is above the law's: 55,000 more of those aged 65 were in work in 2021 (Institute for Fiscal Studies, 2022); the same for the year to 67 is a judgement"
type = "real"
unit = "person"
value = 55000.0

[var.pension_age_workers]
doc = "People in the labour force because the State Pension age is above the law's; below nought where it is under it"
type = "real"
unit = "person"
phase = "accounts"
expr = "pension_age_labour * (state_pension_age - law_pension_age)"

[state.pension_age_workers_before]
type = "real"
unit = "person"
phase = "accounts"
initial = 0.0
next = "pension_age_workers"

[var.pension_age_labour_growth]
doc = "This month's rise in the labour force from a State Pension age off the law's timetable"
type = "real"
unit = "1"
phase = "accounts"
expr = "(pension_age_workers - pension_age_workers_before) / labour_force"

[var.state_pension_uprating_cost]
label = "State Pension uprating: cost against the trend"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(benefits_bill * state_pension_share * (state_pension_uprated * pensioners_index - 1.0) * trend_index)"

# ---- Overseas aid

[lever.aid_share_gni]
label = "Overseas aid"
group = "Spending"
type = "real"
unit = "1"
default = 0.007
range = [0.0, 0.015]
leaning = "left"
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
doc = "Dividends a person may receive each year before dividend tax: £5,000 since April 2016 and £2,000 from April 2018, which raises about £800m a year from 2.3 million people, mostly company owners who pay themselves in dividends."
follows = "dividend_allowance_due"

# The Budget of March 2017 cut it from April 2018, and the second Finance Act of 2017 made the cut law. A player who has moved
# it by then has it where they put it. Neither the voters nor the party take the law's own cut for a move of the player's.
[var.dividend_allowance_by_law]
doc = "The dividend allowance the law of 2017 sets: £5,000, and £2,000 from April 2018 (GOV.UK, Dividend allowance reduction, 2017; read)"
type = "money"
unit = "GBP/year/person"
phase = "labour"
expr = "select(months_elapsed < 11, dividend_allowance_2017, dividend_allowance_2018)"

[var.dividend_allowance_due]
doc = "The dividend allowance next month: the law's cut in April 2018 where the player has not moved it, or as it is"
type = "money"
unit = "GBP/year/person"
phase = "labour"
expr = "select(months_elapsed == 10 and dividend_allowance == dividend_allowance_2017, dividend_allowance_2018, dividend_allowance)"

[param.dividend_allowance_2018]
doc = "The dividend allowance from April 2018: £2,000 (the same; read)"
type = "money"
unit = "GBP/year/person"
value = 2000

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
# Contributory ESA, held with the households' disability benefits, moves with them (disability_cash_index).

[lever.working_age_uprating]
label = "Working-age benefit uprating"
group = "Welfare"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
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

# Disability benefits and Carer's Allowance were never frozen. They rise each April by consumer inflation of the September
# before: 3.0% in 2018 and 2.4% in 2019 (DWP, Benefit and pension rates 2018 to 2019 and 2019 to 2020; read: the higher rate
# of the Personal Independence Payment went from £83.10 to £85.60 and £87.65).
[state.disability_cash_index]
label = "Disability benefits against 2017"
doc = "The cash amounts of disability benefits and Carer's Allowance against 2017-18's: 1 at the start. Each April they rise by last September's consumer inflation, as the law has it"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "select(calendar_month == 3, disability_cash_index * (1.0 + inflation_september), disability_cash_index)"

# ---- Council tax
# The average Band D bill in England rose 5.1% in April 2018 and 4.7% in April 2019, after 4.0% in April 2017 (Ministry of
# Housing, Council tax levels set by local authorities in England 2019-20, table 3; read). Scotland's and Wales's are taken as the
# same. The OBR has council tax at £32.1bn, £34.2bn, £36.3bn, £37.5bn, £38.7bn, £39.9bn and £41.1bn from 2017-18 to 2023-24
# (Economic and fiscal outlook, March 2019, table 4.3; read). The homes that pay grow 1.3% a year, which with those rises gives its
# first two years, and bills rise 1.9% each April after, which gives the rest.
[param.council_tax_rise_2018]
doc = "The rise in the average council tax bill in April 2018: 5.1% (Ministry of Housing, table 3; read)"
type = "real"
unit = "1"
value = 0.051

[param.council_tax_rise_2019]
doc = "The rise in the average council tax bill in April 2019: 4.7% (the same; read)"
type = "real"
unit = "1"
value = 0.047

[param.council_tax_rise_later]
doc = "The rise in the average council tax bill each April after 2019: 1.9%, fitted to the OBR's forecast of receipts, which grow 3.2% a year (Economic and fiscal outlook, March 2019; read)"
type = "real"
unit = "1"
value = 0.019

[param.council_tax_homes_growth]
doc = "How fast the homes that pay council tax grow, a year: 1.3%, fitted to the OBR's receipts for 2018-19 and 2019-20 with the published rises"
type = "real"
unit = "1"
value = 0.013

[var.council_tax_rise]
label = "Council tax's rise this April"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "select(calendar_month == 3, select(months_elapsed < 12, council_tax_rise_2018, select(months_elapsed < 24, council_tax_rise_2019, council_tax_rise_later)), 0.0)"

[state.council_tax_index]
label = "Average council tax bill against 2017"
doc = "The average council tax bill against 2017-18's, with the councils' share of it left as it is: 1 at the start. It rises each April"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "council_tax_index * (1.0 + council_tax_rise)"

# The records' incomes are a year's (as for the State Pension above), so each April's rise comes into a home's bill over the twelve
# months around it. All at once in April, it moved pensioner poverty by a tenth of a point in May.
[state.council_tax_in_year]
label = "Council tax of the year around the month, against 2017's"
doc = "The average council tax bill the household records hold: a year's, so each April's rise comes in over the twelve months around it, from October to September"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "council_tax_in_year * (1.0 + select(months_elapsed < 5, 0.0, select(months_elapsed < 17, council_tax_rise_2018, select(months_elapsed < 29, council_tax_rise_2019, council_tax_rise_later))) / 12.0)"

[state.council_tax_homes]
label = "Homes that pay council tax, against 2017"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "council_tax_homes * (1.0 + council_tax_homes_growth / 12.0)"

# Councils spend what the rises bring: the OBR has changes in council tax "broadly neutral for borrowing" (paragraph 4.94;
# read). Public services as they are at the start hold it up to the economy's usual growth. This is the rest, at 2017's bill:
# what a player's own rise brings stays with the government. The money reaches the services as any purchases do (years/2017.toml,
# `service_bought`).
[var.council_tax_spent]
label = "Council tax rises, spent by councils"
doc = "What councils spend of council tax beyond the economy's usual growth since 2017"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(council_tax_base * max(council_tax_index * council_tax_homes - trend_index, 0.0))"

[var.council_tax_services]
label = "Council tax rises, spent by councils"
doc = "What councils spend of council tax beyond the economy's usual growth, as a share of all public purchases"
type = "real"
unit = "1"
phase = "labour"
expr = "safe_div(council_tax_spent * 1.0, procurement_bill * trend_index, 0.0)"

[var.council_tax_rise_gain]
label = "Council tax's yearly rise"
doc = "What this April's rise adds to council tax, from the month after; nothing in the other months"
type = "money"
unit = "GBP/month"
phase = "accounts"
expr = "round(council_tax_bill * council_tax_index * council_tax_homes * council_tax_rise)"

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
expr = "-0.02 * group_member[group: high_income] * (cgt_higher_rate - cgt_rate_2017) / 0.1 - (0.02 * group_member[group: self_employed] + 0.01 * group_member[group: high_income]) * (dividend_allowance_by_law - dividend_allowance) / dividend_step"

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

[param.two_child_births_2017]
doc = "The share the limit has reached at the start, already in the records of who is poor"
type = "real"
unit = "1"
value = 0.0417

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
doc = "Families whose benefits the cap cuts: 68,079 in May 2017, 75,000 in May 2019 and 79,000 in February 2020; 20,124 under the cap of £26,000 in May 2016 (DWP; read)"
type = "real"
unit = "household"
phase = "labour"
expr = "select(benefit_cap == 2, capped_lower, select(benefit_cap == 1, capped_first, 0.0)) * curve(months_elapsed / 12.0, capped_trend)"

[table.capped_trend]
kind = "curve"
x_unit = "1"
unit = "1"
# Families capped against May 2017, by years since: 66,000 in February 2019, 75,000 in May 2019 and 79,000 in
# February 2020 (DWP, benefit cap statistics to February 2019, May 2019 and February 2020; read). The cap itself
# did not move. Level after that (a judgement: the pandemic is off). The costs do not follow it.
points = [{ x = 0.0, y = 1.0 }, { x = 1.75, y = 0.97 }, { x = 2.0, y = 1.1 }, { x = 2.75, y = 1.16 }]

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
doc = "Journeys by rail a year in Great Britain: about 1.71bn in 2017-18. They grow as they did to 2019, and move with fares"
type = "real"
unit = "journey"
phase = "labour"
expr = "rail_journeys_2017 * rail_demand * curve(months_elapsed / 12.0, rail_trend)"

[table.rail_trend]
kind = "curve"
x_unit = "1"
unit = "1"
# Journeys against 2017-18, by years since May 2017: 1.759bn in 2018-19, 3% more, and 2.8% more again from April to
# December 2019 than a year before (ORR, rail statistics compendium 2019-20; read). Then 2% a year (a judgement).
# What fares bring in without a change of policy is in the accounts already, so costs do not follow it.
points = [{ x = 0.0, y = 0.99 }, { x = 0.4, y = 1.0 }, { x = 1.4, y = 1.03 }, { x = 2.4, y = 1.059 }, { x = 10.0, y = 1.23 }]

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

# ================================================================= stage S57: the sixth batch

# ---- The council housing borrowing cap
# HM Treasury, Budget 2018 policy costings (read): lifting the caps on what councils may borrow to build homes costs £385m in
# 2019-20, £850m, £855m, £1,235m and £1,235m in the years after, net of the rents. OBR, October 2018 outlook (read): homes built
# rise by 9,000 over the forecast, as councils' building displaces some of other builders'.

[lever.council_borrowing]
label = "Council housing borrowing cap"
group = "Housing"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 capped, as from 2012 to October 2018, 1 no cap.
doc = "The limit on what councils in England may borrow to build homes, set in 2012. Without it, public borrowing rises by about £1.2bn a year within five years, and 9,000 more homes stand by then."

[param.council_building_cost_full]
doc = "What councils' extra building adds to borrowing a month once it is in full swing: £1.2bn a year in 2022-23, about £1.08bn at 2017's money income (HM Treasury, Budget 2018 policy costings; read)"
type = "money"
unit = "GBP/month"
value = 89600000

[param.council_homes_full]
doc = "Homes a year the building adds in the end, net of those it displaces: 9,000 over the forecast to 2023-24 (OBR, October 2018; read) as the money builds up"
type = "real"
unit = "home/year"
value = 2150.0

[state.council_building]
doc = "Councils' extra building against its full rate. It builds up over about 15 months, so that five years cost what the Treasury has"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "council_building + (council_borrowing - council_building) / 15.0"

[var.council_building_cost]
label = "Council house building: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(council_building_cost_full * council_building * trend_index)"

[var.council_homes_rate]
label = "Homes councils add with no borrowing cap"
doc = "Homes a year, net of other building displaced"
type = "real"
unit = "home/year"
phase = "labour"
expr = "council_homes_full * council_building"

# ---- Right to Buy
# Ministry of Housing, Social housing sales 2016-17 (read): councils sold 13,416 homes under Right to Buy, at an average
# discount of £61,810, 43% of the price. The top discounts rose in April 2012; in 2011-12 the discount was £26,690. Right to Buy
# sales 2016-17 Q4 (read): £1,093.3m of receipts, and 2,638 sales in 2011-12. At 2016-17's price of about £143,700 a home and the old
# discount, 2,638 sales bring £309m. A sale's receipts lower public borrowing.

[lever.right_to_buy]
label = "Right to Buy"
group = "Housing"
type = "int"
unit = "1"
default = 2
range = [0, 2]
leaning = "right"
# Levels: 0 ended, as in Scotland in 2016, 1 the discounts of 2011, 2 up to £78,600, and £104,900 in London.
doc = "Council tenants' right to buy their homes at a discount: up to £78,600 in England in 2017, and £104,900 in London. Councils sold 13,416 homes in 2016-17, against 2,638 before the discounts rose in 2012. The sales brought in £1.1bn."

[param.council_homes_sold_2017]
doc = "Homes councils sold under Right to Buy in England in 2016-17: 13,416 (Ministry of Housing, Social housing sales 2016-17; read)"
type = "real"
unit = "home/year"
value = 13416.0

[param.council_homes_sold_2011]
doc = "The same in 2011-12, before the discounts rose: 2,638 (Ministry of Housing, Right to Buy sales 2016-17 Q4; read). Sales had also been held down by the slump, so some of the gap is not the discount's"
type = "real"
unit = "home/year"
value = 2638.0

[param.right_to_buy_receipts_2017]
doc = "What the sales brought in a month: £1,093.3m in 2016-17 (the same; read)"
type = "money"
unit = "GBP/month"
value = 91108333.33

[param.right_to_buy_receipts_2011]
doc = "What 2,638 sales a year at the old discount would bring in a month: £117,000 each, 2016-17's average price less £26,690 (the same; worked out)"
type = "money"
unit = "GBP/month"
value = 25722000

[state.council_homes_sold]
label = "Council homes sold"
doc = "Homes councils in England sell under Right to Buy a year: 13,416 in 2016-17. Sales follow the rules over about half a year (a judgement; a sale takes some months)"
type = "real"
unit = "home/year"
phase = "accounts"
initial = 13416.0
next = "council_homes_sold + (select(right_to_buy == 2, council_homes_sold_2017, select(right_to_buy == 1, council_homes_sold_2011, 0.0)) - council_homes_sold) / 6.0"

[state.right_to_buy_receipts_share]
doc = "Right to Buy receipts against 2016-17's"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 1.0
next = "right_to_buy_receipts_share + (select(right_to_buy == 2, 1.0, select(right_to_buy == 1, right_to_buy_receipts_2011 / right_to_buy_receipts_2017, 0.0)) - right_to_buy_receipts_share) / 6.0"

[var.right_to_buy_cost]
label = "Right to Buy: receipts given up"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(right_to_buy_receipts_2017 * trend_index * (1.0 - right_to_buy_receipts_share))"

# ---- The public health grant
# Department of Health (read): councils in England had a public health grant of £3.3bn for 2017-18. Martin, Lomas and Claxton, BMJ
# Open, 2020 (read): £1bn more on public health brings 206,398 years of life in full health at their most cautious, 263,000 at their
# main estimate. Over 66 million people that is 0.0031 of a year each a year; kept up over a life of 81 years, 0.25 years.

[lever.public_health_grant]
label = "Public health grant"
group = "Health"
type = "money"
unit = "GBP/month"
default = 275000000
range = [0, 550000000]
leaning = "left"
doc = "Money for councils in England to help people stop smoking, treat addiction, and run sexual health and children's health services: £3.3bn in 2017-18, and falling since 2015. Each £1bn a year more adds about a quarter of a year to healthy life in time."

[param.public_health_grant_2017]
doc = "The grant in 2017-18, a month: £3.3bn a year (Department of Health, Public health grants to local authorities 2017 to 2018; read)"
type = "money"
unit = "GBP/month"
value = 275000000

[param.public_health_effect]
doc = "Years of healthy life for each £1bn a year: 0.25, from 206,398 years in full health a year (Martin, Lomas and Claxton, 2020, the cautious estimate; read) over 66 million people and a life of 81 years (the conversion is a judgement)"
type = "real"
unit = "1"
value = 0.25

[state.public_health_life]
label = "Healthy life: the public health grant"
doc = "Years of healthy life the grant has added against 2017's. They come over about three years (a judgement)"
type = "real"
unit = "year"
phase = "accounts"
initial = 0.0
next = "public_health_life + (public_health_effect * hle_year * (public_health_grant - public_health_grant_2017) / billion_a_year - public_health_life) / 36.0"

[var.public_health_cost]
label = "Public health grant: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((public_health_grant - public_health_grant_2017) * trend_index)"

# ---- A cap on care costs
# Health Foundation and King's Fund, Social care funding options (2018; read): the Conservatives' offer of 2017, a floor of £100,000 with a lifetime
# cap taken as £75,000, would have cost £3.2bn more in 2015/16 and £4.0bn in 2020/21, in 2018/19 prices: about £3.4bn in 2017.
# Care home residents paid for by the public go from 156,840 to 280,437 through the floor. Home care falls by £270m, as
# homes come into its means test; that is in the £3.2bn.

[lever.care_cost_cap]
label = "Cap on care costs"
group = "Health"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 the means test of 2017, 1 a lifetime cap of £75,000 and a floor of £100,000.
doc = "What older people pay for care. In 2017 anyone with more than £23,250, their home counted if they go into a care home, pays it all. With a cap nobody pays more than £75,000 in a lifetime, or runs below £100,000. It costs about £3.4bn a year."

[param.care_cap_cost_full]
doc = "The cost a month: £3.2bn on 2015/16's care and £4.0bn on 2020/21's (Health Foundation and King's Fund, 2018; read), so about £3.4bn a year in 2017"
type = "money"
unit = "GBP/month"
value = 283333333.33

[param.care_home_residents_2017]
doc = "People over 65 in care homes in England paid for by councils in 2015: 156,840 (the same; read)"
type = "real"
unit = "1"
value = 156840.0

[param.care_home_residents_capped]
doc = "The same with a floor of £100,000: 280,437 (the same; read)"
type = "real"
unit = "1"
value = 280437.0

[state.care_cap_phased]
doc = "The care cap's phasing in. The report expects it to come in over time; here over about a year and a half (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "care_cap_phased + (care_cost_cap - care_cap_phased) / 9.0"

[var.care_cap_cost]
label = "Cap on care costs: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(care_cap_cost_full * care_cap_phased * trend_index)"

[var.care_home_residents_paid]
label = "Care home places paid for"
doc = "People over 65 in care homes in England whose place the public pays for: 156,840 in 2015. It moves with the cap on care costs; nothing else moves it here"
type = "real"
unit = "1"
plain = "people"
phase = "labour"
expr = "care_home_residents_2017 + (care_home_residents_capped - care_home_residents_2017) * care_cap_phased"

# ---- The nursing bursary
# House of Commons Library, CBP 7436 (read): the Department of Health spent £826m a year on about 60,000 student nurses in England.
# New students from August 2017 take loans. CBP 8655 (read): applicants from England fell from 51,840 in 2016 to 40,060 in 2017 and
# 35,260 in 2018. There had been many more applicants than places, so those accepted fell only from 22,630 to 22,045 and 21,745.
# The whole fall is put down to the bursary's end (a judgement).

[lever.nurse_bursary]
label = "Nursing bursary"
group = "Health"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 ends for new students in August 2017, 1 kept.
doc = "Free tuition and a grant for student nurses in England. It ends for new students in August 2017, who take loans. Keeping it costs £826m a year once every year of students has it. Without it about 900 fewer start each year, 4%."

[param.nurse_bursary_full]
doc = "What the bursary costs a month with every year of students on it: £826m a year (House of Commons Library, CBP 7436; read)"
type = "money"
unit = "GBP/month"
value = 68833333.33

[param.student_nurses_2016]
doc = "Applicants from England accepted to study nursing in 2016: 22,630 (House of Commons Library, CBP 8655; read)"
type = "real"
unit = "1"
value = 22630.0

[param.student_nurses_loans]
doc = "The same in 2018, the second year of loans: 21,745 (the same; read)"
type = "real"
unit = "1"
value = 21745.0

[state.nurse_bursary_paid]
doc = "The share of student nurses with the bursary kept, over all years of students. It starts with new students each September: half the change the first year, and half of what is left each year after (as for maintenance grants; a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "select(calendar_month == 8, nurse_bursary_paid + (nurse_bursary - nurse_bursary_paid) / 2.0, nurse_bursary_paid)"

[state.student_nurses]
label = "Student nurses starting"
doc = "People from England who start to study nursing a year: 22,630 in 2016. It moves each September, two thirds of the way in the first year, as it did in 2017 and 2018"
type = "real"
unit = "1"
plain = "students a year"
phase = "accounts"
initial = 22630.0
next = "select(calendar_month == 8, student_nurses + (select(nurse_bursary == 1, student_nurses_2016, student_nurses_loans) - student_nurses) * 0.66, student_nurses)"

[var.nurse_bursary_cost]
label = "Nursing bursary: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(nurse_bursary_full * nurse_bursary_paid * trend_index)"

# ---- Youth services
# Councils in England spent £416m on youth services in 2017/18 (YMCA, search result; YMCA, "Out of service", 2021, read:
# £424m at 2019/20 prices). Villa, 2024 (read), on the youth clubs that closed
# in London from 2010 to 2019: £99.6m of running costs saved, and 426 violent and 1,204 other detected crimes more, some
# 2,240 and 14,430 with those the police do not detect: 167 crimes for each £1m. It puts the losses at £2.85 for each £1 saved.

[lever.youth_services]
label = "Youth services"
group = "Law and order"
type = "money"
unit = "GBP/month"
default = 34700000
range = [0, 100000000]
leaning = "left"
doc = "What councils in England spend on youth clubs and youth workers: £416m in 2017/18, down by about two thirds since 2010. Each £100m a year more means about 17,000 fewer crimes a year, from a study of the clubs that closed in London."

[param.youth_services_2017]
doc = "Councils' spending on youth services in England in 2017/18, a month: £416m a year (YMCA; search result)"
type = "money"
unit = "GBP/month"
value = 34700000

[param.youth_crimes_per_million]
doc = "Crimes a year for each £1m a year on youth clubs: 167, with those the police do not detect (Villa, 2024: £99.6m and about 16,700 crimes; read). It is London's figure, taken for all of England (a judgement)"
type = "real"
unit = "incident/year"
value = 167.0

[param.million_a_year]
doc = "£1m a year, a month"
type = "money"
unit = "GBP/month"
value = 83333.33

[state.youth_crimes_fewer]
label = "Crimes youth services prevent"
doc = "Crimes a year fewer than with 2017's youth services. They follow the money over about a year and a half (a judgement)"
type = "real"
unit = "incident/year"
phase = "accounts"
initial = 0.0
next = "youth_crimes_fewer + (youth_crimes_per_million * (youth_services - youth_services_2017) / million_a_year - youth_crimes_fewer) / 18.0"

[var.youth_services_cost]
label = "Youth services: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((youth_services - youth_services_2017) * trend_index)"

# ---- The top stake on betting machines
# DCMS, final impact assessment, 2018 (read): machines in betting shops took £1.8bn from players in 2016/17. A top stake of £30 takes
# £400m off the machines' roulette and slots and £2 takes £980m; with what moves to other gambling, players lose £170m and £540m less.
# HM Treasury, Budget 2018 policy costings (read): the £2 stake costs £245m of duty in 2020-21, a quarter of the £980m, £222m at 2017's money
# income. The £30 stake is taken at the same quarter (a judgement), £91m.

[lever.betting_stake]
label = "Top stake on betting machines"
group = "Law and order"
type = "int"
unit = "1"
default = 0
range = [0, 2]
leaning = "left"
# Levels: 0 £100, 1 £30, 2 £2.
doc = "The most a player may stake at a time on a fixed-odds betting terminal: £100 every 20 seconds in 2017. A £2 stake cuts what players lose by £540m a year, and gambling duty by about £220m."

[param.betting_duty_lost_30]
doc = "Duty lost a month with a £30 stake: £91m a year (a quarter of what the machines lose, as for £2; a judgement)"
type = "money"
unit = "GBP/month"
value = 7583333.33

[param.betting_duty_lost_2]
doc = "Duty lost a month with a £2 stake: £245m in 2020-21, £222m a year at 2017's money income (HM Treasury, Budget 2018 policy costings; read)"
type = "money"
unit = "GBP/month"
value = 18500000

[param.betting_losses_2017]
doc = "What players lost on machines in betting shops in 2016/17: £1.8bn (DCMS, 2018; read)"
type = "money"
unit = "GBP/year"
value = 1800000000

[var.betting_duty_change]
label = "Betting machine duty: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "0 - round(select(betting_stake == 2, betting_duty_lost_2, select(betting_stake == 1, betting_duty_lost_30, 0)) * trend_index)"

[param.betting_losses_fall_30]
doc = "How much less players lose with a £30 stake, net of what moves to other gambling: £170m a year (DCMS, 2018; read)"
type = "money"
unit = "GBP/year"
value = 170000000

[param.betting_losses_fall_2]
doc = "The same with a £2 stake: £540m a year (DCMS, 2018; read)"
type = "money"
unit = "GBP/year"
value = 540000000

[var.betting_losses]
label = "Lost on betting machines"
doc = "What players lose a year on machines in betting shops: £1.8bn in 2016/17, in 2017's prices. It moves with the top stake, net of what moves to other gambling; nothing else moves it here"
type = "money"
unit = "GBP/year"
phase = "labour"
expr = "betting_losses_2017 - select(betting_stake == 2, betting_losses_fall_2, select(betting_stake == 1, betting_losses_fall_30, 0))"

# ---- Refugee resettlement
# Home Office, immigration statistics to June 2017 (read): 5,637 people came in a year under the Vulnerable Persons Resettlement
# Scheme, of a promise of 20,000 by 2020. National Audit Office, 2016 (read): £1,734m for the 20,000 over their first five years, £17,340 a person a year.

[lever.refugees_resettled]
label = "Refugee resettlement"
group = "Foreign and trade"
type = "real"
unit = "person/year"
default = 5600
range = [0, 20000]
leaning = "left"
doc = "Refugees brought to the UK from camps abroad a year, most of them from Syria: about 5,600 in the year to June 2017, on the way to 20,000 by 2020. Each costs about £17,300 a year for five years, in councils' help, benefits, schools and health care."

[param.refugees_resettled_2017]
doc = "People resettled in the year to June 2017 under the Vulnerable Persons Resettlement Scheme: 5,637 (Home Office; read)"
type = "real"
unit = "person/year"
value = 5600.0

[param.refugee_cost]
doc = "What a refugee costs a month in the first five years: £17,340 a year (National Audit Office, 2016; read)"
type = "money"
unit = "GBP/month/person"
value = 1445

[state.refugees_supported]
label = "Refugees in their first five years, against the start"
doc = "People here in their first five years beyond what 2017's plans bring"
type = "real"
unit = "person"
phase = "accounts"
initial = 0.0
next = "refugees_supported + times_step((refugees_resettled - refugees_resettled_2017) / year) - refugees_supported / 60.0"

[var.refugees_cost]
label = "Refugee resettlement: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(refugee_cost * refugees_supported * trend_index)"

# ---- The immigration health surcharge
# Home Office, impact assessment, 2018 (read): £200 a year since 2015, £150 for students. Doubling it raises about £220m a year; about 1,060 fewer visas a year
# are granted to people abroad, and universities, visa fees and taxes lose £26m a year. It is far below the £480 a year
# such a migrant costs the NHS.

[lever.health_surcharge]
label = "Immigration health surcharge"
group = "Foreign and trade"
type = "money"
unit = "GBP/person"
default = 200
range = [0, 1000]
leaning = "right"
doc = "What people from outside Europe pay a year for the NHS with a visa of more than six months: £200 since 2015, with £150 for students. Each £200 more raises about £220m a year, less £26m lost in fees and taxes, and keeps about 1,000 people a year away."

[param.health_surcharge_2017]
doc = "The surcharge in May 2017: £200 a year (Home Office, 2018; read)"
type = "money"
unit = "GBP/person"
value = 200

[param.health_surcharge_yield]
doc = "What £200 more raises a month: £220m a year, less £26m a year lost to the public and universities, the £131m over five years of the impact assessment (Home Office, 2018; read)"
type = "money"
unit = "GBP/month"
value = 16166666.67

[param.health_surcharge_visas]
doc = "Visas a year not granted for £200 more: about 1,060 to people abroad (Home Office, 2018, table 3; read)"
type = "real"
unit = "person/year"
value = 1060.0

[var.health_surcharge_change]
label = "Immigration health surcharge: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(health_surcharge_yield * (health_surcharge / health_surcharge_2017 - 1.0) * trend_index)"

# ---- Bus services
# National Audit Office, 2020 (read): councils outside London spent £264m on services that do not pay their way in 2018-19, for 112 million miles, down from £425m
# and 243 million in 2010-11. DfT, 2017/18 (read): 4.36bn journeys in England, 2.13bn of them outside London, on 0.89bn miles there.
# Dargay and Hanly, 2002 (read): 1% more miles brings 0.48% more journeys within a year and 0.83% in the end.

[lever.bus_services]
label = "Bus services"
group = "Transport"
type = "money"
unit = "GBP/month"
default = 22000000
range = [0, 70000000]
leaning = "left"
doc = "What councils in England outside London pay for bus services that do not pay their way: about £264m a year, down by 38% since 2010. Each £100m a year more runs about 42 million more miles, and brings about 80 million more journeys in time."

[param.bus_services_2017]
doc = "Councils' support for bus services outside London, a month: £264m a year in 2018-19 (National Audit Office, 2020; read)"
type = "money"
unit = "GBP/month"
value = 22000000

[param.bus_miles_share]
doc = "The supported miles, 112 million (National Audit Office, 2020; read), as a share of the 0.89bn bus miles outside London (DfT, 2017/18; read)"
type = "real"
unit = "1"
value = 0.126

[param.bus_service_elasticity]
doc = "Journeys for each 1% more bus miles in the long run: 0.83% (Dargay and Hanly, 2002; read)"
type = "real"
unit = "1"
value = 0.83

[param.bus_fare_elasticity]
doc = "Journeys for each 1% on the fare in the long run: -0.74% (Dargay and Hanly, 2002; read)"
type = "real"
unit = "1"
value = -0.74

[param.bus_journeys_2017]
doc = "Bus journeys in England in 2017/18: 4.36bn (DfT; read)"
type = "real"
unit = "journey"
value = 4360000000.0

[param.bus_journeys_outside_london]
doc = "Bus journeys in England outside London in 2017/18: 2.13bn (DfT; read)"
type = "real"
unit = "journey"
value = 2130000000.0

[param.bus_journeys_capped]
doc = "Journeys a year whose fare a cap lowers: 375 million (as in the fare cap's cost; an estimate)"
type = "real"
unit = "journey"
value = 375000000.0

[state.bus_journeys_change]
doc = "Journeys a year against the start. They follow services and fares over about 14 months, so that three fifths come in the first year (Dargay and Hanly, 2002)"
type = "real"
unit = "journey"
phase = "accounts"
initial = 0.0
next = "bus_journeys_change + (bus_journeys_outside_london * bus_service_elasticity * bus_miles_share * (bus_services / bus_services_2017 - 1.0) + bus_journeys_capped * bus_fare_elasticity * (min(bus_fare_cap / bus_fare_uncapped, 1.0) - 1.0) - bus_journeys_change) / 14.0"

[var.bus_journeys]
label = "Bus journeys"
doc = "Journeys by local bus a year in England: 4.36bn in 2017/18. They move with the services councils pay for and with a fare cap; nothing else moves them here"
type = "real"
unit = "journey"
phase = "labour"
expr = "bus_journeys_2017 + bus_journeys_change"

[var.bus_services_cost]
label = "Bus services: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round((bus_services - bus_services_2017) * trend_index)"

# ---- The research and development tax credit
# HM Treasury, Autumn Budget 2017 policy costings (read): a credit of 12%, not 11%, costs £60m in 2018-19, £170m in 2019-20 and £175m in 2020-21,
# about £160m at 2017's money income. HMRC, 2020 (read): each £1 of the credit brings £2.40 to £2.70 more research and development.

[lever.rd_tax_credit]
label = "Research tax credit"
group = "Economy"
type = "real"
unit = "1"
default = 0.11
range = [0.0, 0.25]
leaning = "right"
doc = "What large firms get back on their research and development spending: 11% in 2017. Each point costs about £160m a year, and firms add £2.50 of research for each £1."

[param.rd_tax_credit_2017]
doc = "The credit in May 2017: 11% (HM Treasury, Autumn Budget 2017 policy costings; read)"
type = "real"
unit = "1"
value = 0.11

[param.rd_tax_credit_point]
doc = "What a point costs a month: £170m in 2019-20, about £160m a year at 2017's money income (the same; read)"
type = "money"
unit = "GBP/month"
value = 13333333.33

[param.rd_tax_credit_added]
doc = "Research and development for each £1 of the credit: £2.50, the middle of HMRC's £2.40 to £2.70 (HMRC, 2020; read)"
type = "real"
unit = "1"
value = 2.5

[state.rd_tax_credit_claimed]
doc = "The credit as firms claim it: a change comes through over about a year (HM Treasury: £60m, then £170m)"
type = "real"
unit = "1"
phase = "accounts"
initial = 0.11
next = "rd_tax_credit_claimed + (rd_tax_credit - rd_tax_credit_claimed) / 9.0"

[var.rd_tax_credit_cost]
label = "Research tax credit: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(rd_tax_credit_point * 100.0 * (rd_tax_credit_claimed - rd_tax_credit_2017) * trend_index)"

# ---- What the groups think of the sixth batch (judgements, sized as the terms above).

[var.standing_s57]
doc = "No borrowing cap for council homes: renters +0.012 and home owners -0.003. Right to Buy, each step cut: renters -0.008, low incomes -0.004, trade unionists +0.006. The public health grant doubled: public sector workers +0.01 and low incomes +0.006. A cap on care costs: pensioners +0.02, home owners +0.008 and the young -0.004. The nursing bursary kept: public sector workers +0.012 and the young +0.006. Youth services doubled: the young +0.008 and parents +0.008. Each step of a lower betting stake: parents +0.005 and low incomes +0.004, the young -0.002. 5,600 more refugees: Remain voters +0.008, Leave voters -0.012. The health surcharge doubled: Leave voters +0.007, Remain voters -0.005. Bus services doubled: low incomes +0.008, pensioners +0.008 and the countryside +0.008. The research tax credit up 5 points: high incomes +0.004 and trade unionists -0.002 (judgements, at the scale of the terms above)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "(0.012 * group_member[group: renters] - 0.003 * group_member[group: home_owners]) * council_borrowing + (0.008 * group_member[group: renters] + 0.004 * group_member[group: low_income] - 0.006 * group_member[group: trade_unionists]) * (right_to_buy - 2) + (0.01 * group_member[group: public_sector] + 0.006 * group_member[group: low_income]) * (public_health_grant / public_health_grant_2017 - 1.0) + (0.02 * group_member[group: pensioner] + 0.008 * group_member[group: home_owners] - 0.004 * group_member[group: young]) * care_cost_cap + (0.012 * group_member[group: public_sector] + 0.006 * group_member[group: young]) * nurse_bursary + (0.008 * group_member[group: young] + 0.008 * group_member[group: parents]) * (youth_services / youth_services_2017 - 1.0) + (0.005 * group_member[group: parents] + 0.004 * group_member[group: low_income] - 0.002 * group_member[group: young]) * betting_stake + (0.008 * group_member[group: remain] - 0.012 * group_member[group: leave]) * (refugees_resettled / refugees_resettled_2017 - 1.0) + (0.007 * group_member[group: leave] - 0.005 * group_member[group: remain]) * (health_surcharge / health_surcharge_2017 - 1.0) + (0.008 * group_member[group: low_income] + 0.008 * group_member[group: pensioner] + 0.008 * group_member[group: countryside]) * (bus_services / bus_services_2017 - 1.0) + (0.004 * group_member[group: high_income] - 0.002 * group_member[group: trade_unionists]) * (rd_tax_credit - rd_tax_credit_2017) / 0.05"

# ---- Help for rough sleepers
# Ministry of Housing, 2019 (read): £30m in 2018-19 for 83 areas; 2,748 people slept rough there in autumn 2018, against 4,069 without
# the money, 32% fewer. Ministry of Housing, autumn 2017 (read): 4,751 people in England, 15% more than in 2016.

[lever.rough_sleeping_help]
label = "Help for rough sleepers"
group = "Housing"
type = "money"
unit = "GBP/month"
default = 0
range = [0, 8000000]
leaning = "left"
doc = "Money for councils to help people off the streets: outreach teams, beds and support. None beyond the usual in 2017. £30m a year cut the number sleeping rough by about 1,300 in the areas that had it."

[param.rough_sleepers_2017]
doc = "People sleeping rough in England on a night in autumn 2017: 4,751 (Ministry of Housing; read)"
type = "real"
unit = "person"
value = 4751.0

[param.rough_sleepers_reached]
doc = "How many would have slept rough in autumn 2018 in the 83 areas without the money: 4,069 (Ministry of Housing, 2019; read)"
type = "real"
unit = "person"
value = 4069.0

[param.rough_sleepers_left]
doc = "The share still on the streets there for each £30m a year: 2,748 of 4,069 (the same; read). That each £30m more leaves the same share again is a judgement"
type = "real"
unit = "1"
value = 0.675

[param.rough_sleeping_step]
doc = "£30m a year, a month (the same; read)"
type = "money"
unit = "GBP/month"
value = 2500000

[state.rough_sleepers_fewer]
label = "Fewer sleeping rough"
doc = "People no longer sleeping rough for the money. They follow it over about half a year: the areas had it from summer 2018 and the count was in autumn"
type = "real"
unit = "person"
phase = "accounts"
initial = 0.0
next = "rough_sleepers_fewer + (rough_sleepers_reached * (1.0 - pow(rough_sleepers_left, rough_sleeping_help / rough_sleeping_step)) - rough_sleepers_fewer) / 6.0"

[var.rough_sleepers]
label = "People sleeping rough"
doc = "People sleeping rough in England on a night in autumn: 4,751 in 2017. Money to help them lowers it; nothing else moves it here"
type = "real"
unit = "person"
phase = "labour"
expr = "rough_sleepers_2017 - rough_sleepers_fewer"

[var.rough_sleeping_cost]
label = "Help for rough sleepers: cost"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(rough_sleeping_help * trend_index)"

# ---- The surcharge on second homes
# HMRC, quarterly statistics (read): the extra 3% brought in £437m in the third quarter of 2018, about £1.75bn a year. HM Treasury, Autumn Budget
# 2024 (read): from 3% to 5% raises £310m a year by 2029-30, about £205m at 2017's money income, and 130,000 more homes go to people who will live
# in them over five years. HMRC (search result): 252,000 such purchases in 2017-18. A curve rate x e^(-20 x rate) fits both yields.

[lever.second_home_surcharge]
label = "Stamp duty on second homes"
group = "Housing"
type = "real"
unit = "1"
default = 0.03
range = [0, 0.08]
leaning = "left"
doc = "Extra stamp duty on a second home or a home to let: 3% of the price since April 2016. It brings in about £1.75bn a year. At 5% it brings in about £200m more, and about 26,000 more homes a year go to people who will live in them."

[param.second_home_surcharge_2017]
doc = "The surcharge in May 2017: 3% (HMRC; read)"
type = "real"
unit = "1"
value = 0.03

[param.second_home_base]
doc = "What the surcharge would bring in a month for each 100% if buyers did not change: fitted to £1.75bn a year at 3% (HMRC, third quarter of 2018, times four; read)"
type = "money"
unit = "GBP/month"
value = 8857000000

[param.second_home_fall]
doc = "How fast the yield falls off as the rate rises: fitted to £205m a year more at 5% (HM Treasury, Autumn Budget 2024: £310m in 2029-30; read)"
type = "real"
unit = "1"
value = 20.0

[param.second_home_purchases_2017]
doc = "Second homes and homes to let bought in 2017-18: 252,000 (HMRC; search result)"
type = "real"
unit = "home/year"
value = 252000.0

[param.second_home_purchases_point]
doc = "Fewer such purchases a year for each point: 13,000, half of the 130,000 homes over five years for two points (HM Treasury, Autumn Budget 2024; read). Taken as the same at every rate (a judgement)"
type = "real"
unit = "home/year"
value = 13000.0

[state.second_homes_fewer]
doc = "Purchases a year fewer than at 3%. Buyers follow the rate over about a year (a judgement)"
type = "real"
unit = "home/year"
phase = "accounts"
initial = 0.0
next = "second_homes_fewer + (second_home_purchases_point * 100.0 * (second_home_surcharge - second_home_surcharge_2017) - second_homes_fewer) / 12.0"

[var.second_home_purchases]
label = "Second homes and lets bought"
doc = "Second homes and homes to let bought in a year: 252,000 in 2017-18. The surcharge moves it; nothing else does here"
type = "real"
unit = "home/year"
phase = "labour"
expr = "second_home_purchases_2017 - second_homes_fewer"

[var.second_home_change]
label = "Second-home surcharge: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(second_home_base * (second_home_surcharge * exp(0.0 - second_home_fall * second_home_surcharge) - second_home_surcharge_2017 * exp(0.0 - second_home_fall * second_home_surcharge_2017)) * trend_index)"

# ---- VAT on private school fees
# Institute for Fiscal Studies, 2023 (read): £1.6bn a year in 2022-23, about £1.3bn at 2017's money income; 3% to 7% of pupils leave in time, and the
# state spends £100m to £300m more on them, £165m in the middle at 2017's money income; 560,000 to 570,000 pupils in England.

[lever.school_fees_vat]
label = "VAT on private school fees"
group = "Education"
type = "real"
unit = "1"
default = 0.0
range = [0.0, 0.2]
leaning = "left"
doc = "VAT on the fees of private schools: none in 2017. At 20% it brings in about £1.3bn a year. About one pupil in twenty moves to a state school in time, at about £165m a year."

[param.school_fees_vat_full]
doc = "The full rate of VAT"
type = "real"
unit = "1"
value = 0.2

[param.school_fees_vat_yield]
doc = "What 20% brings in a month: £1.6bn a year in 2022-23, £1.31bn at 2017's money income (Institute for Fiscal Studies, 2023; read)"
type = "money"
unit = "GBP/month"
value = 109166666.67

[param.private_pupils_2017]
doc = "Pupils at private schools in England: 560,000 to 570,000 (the same; read)"
type = "real"
unit = "person"
value = 565000.0

[param.private_pupils_leave]
doc = "The share who leave in time at 20%: 5%, the middle of 3% to 7% (the same; read)"
type = "real"
unit = "1"
value = 0.05

[param.private_pupils_state_cost]
doc = "What the state spends a month on that 5%: £200m a year in 2022-23, £165m at 2017's money income (the same; read)"
type = "money"
unit = "GBP/month"
value = 13666666.67

[state.private_pupils_left]
doc = "The share of pupils who have left. Few move part-way through a school, so it takes about three years (a judgement; the study says the medium to long run)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "private_pupils_left + (private_pupils_leave * school_fees_vat / school_fees_vat_full - private_pupils_left) / 36.0"

[var.private_pupils]
label = "Pupils at private schools"
doc = "Pupils at private schools in England: about 565,000. VAT on fees lowers it; nothing else moves it here"
type = "real"
unit = "person"
phase = "labour"
expr = "private_pupils_2017 * (1.0 - private_pupils_left)"

[var.school_fees_vat_receipts]
label = "VAT on private school fees"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(school_fees_vat_yield * school_fees_vat / school_fees_vat_full * trend_index)"

[var.private_pupils_cost]
label = "State school places for pupils who leave private schools"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(private_pupils_state_cost * private_pupils_left / private_pupils_leave * trend_index)"

# ---- School breakfasts
# FFT Education Datalab, May 2017 (read): £174m a year if one pupil in five eats one, for 3.7m pupils in nearly 17,000 primary schools. Institute for Fiscal
# Studies and Education Endowment Foundation, 2016 (read): 0.88 fewer half-days of absence a pupil a year in schools that offered it. DfE, 2016 to 2017 (read):
# 4.0% of half-days missed in primary schools, 7.2 days a pupil.

[lever.school_breakfasts]
label = "School breakfasts"
group = "Education"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 none beyond schools' own, 1 every primary school.
doc = "A free breakfast for every pupil in England's primary schools who wants one: none in 2017. About £174m a year if one in five eats it. In a trial, pupils missed about half a day less of school a year."

[param.school_breakfasts_price]
doc = "What breakfasts cost a month: £174m a year with one pupil in five (FFT Education Datalab, 2017; read)"
type = "money"
unit = "GBP/month"
value = 14500000

[param.primary_absence_2017]
doc = "Half-days missed in primary schools in 2016/17: 4.0% (DfE; read)"
type = "real"
unit = "1"
value = 0.04

[param.breakfast_absence]
doc = "How much less is missed with breakfasts: 0.88 half-days a pupil (Magic Breakfast evaluation, 2016; read) of the 14.4 missed. The trial was in poorer areas; its result is taken for every school (a judgement)"
type = "real"
unit = "1"
value = 0.00244

[state.breakfasts_running]
doc = "The share of schools serving breakfasts. They start over about half a year (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "breakfasts_running + (school_breakfasts - breakfasts_running) / 6.0"

[var.primary_absence]
label = "Absence from primary school"
doc = "The share of half-days missed in England's primary schools: 4.0% in 2016/17. School breakfasts lower it; nothing else moves it here"
type = "real"
unit = "1"
phase = "labour"
expr = "primary_absence_2017 - breakfast_absence * breakfasts_running"

[var.school_breakfasts_cost]
label = "School breakfasts: cost"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(school_breakfasts_price * breakfasts_running * trend_index)"

# ---- Violence reduction units
# Home Office, evaluation to March 2023 (read): £315m over four years, about £71m a year at 2017's money income, for units in the 20 police areas with
# the most violence and for patrols where it happens; 3,220 hospital stays fewer in three and three-quarter years, 859 a year. No sure effect was
# found on homicides, on stays for knife wounds or on recorded crime, so crime does not move here. PA, 2020 (read): 28,905 stays after
# assaults in England in 2019-20.

[lever.violence_reduction]
label = "Violence reduction units"
group = "Law and order"
type = "money"
unit = "GBP/month"
default = 0
range = [0, 12000000]
leaning = "left"
doc = "Teams of police, schools, councils and the NHS that work against serious violence, and patrols where it happens most. None in 2017. £71m a year kept about 860 people a year out of hospital. No sure effect was found on crime as a whole."

[param.violence_reduction_step]
doc = "About £71m a year, a month: what the units and patrols had (Home Office, 2023; read)"
type = "money"
unit = "GBP/month"
value = 5916666.67

[param.violence_stays_2017]
doc = "People admitted to hospital in England after an assault: 28,905 in 2019-20 (PA, from NHS figures; read), taken for 2017 (a judgement)"
type = "real"
unit = "person/year"
value = 28900.0

[param.violence_stays_per_million]
doc = "Hospital stays a year fewer for each £1m a year: 859 for £71m (Home Office, 2023; read)"
type = "real"
unit = "person/year"
value = 12.1

[state.violence_stays_fewer]
doc = "Hospital stays a year fewer. They follow the money over about a year (a judgement)"
type = "real"
unit = "person/year"
phase = "accounts"
initial = 0.0
next = "violence_stays_fewer + (violence_stays_per_million * violence_reduction / million_a_year - violence_stays_fewer) / 12.0"

[var.violence_stays]
label = "Hospital stays after violence"
doc = "People admitted to hospital in England after an assault, a year: about 28,900. Violence reduction units lower it; nothing else moves it here"
type = "real"
unit = "person/year"
phase = "labour"
expr = "violence_stays_2017 - violence_stays_fewer"

[var.violence_reduction_cost]
label = "Violence reduction units: cost"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(violence_reduction * trend_index)"

# ---- Prison places
# Ministry of Justice, August 2019 (read): up to £2.5bn for 10,000 places, £250,000 each, about £234,000 at 2017's money income. National Audit Office, 2020
# (read): of 10,000 places promised by 2020, 206 were built by then and 3,566 were expected by 2023-24. Annual digest 2016/17 (read): 24.5% of prisoners
# in crowded cells.

[lever.prison_places]
label = "New prison places"
group = "Law and order"
type = "money"
unit = "GBP/month"
default = 0
range = [0, 83333333]
leaning = "right"
doc = "Money to build prison places in England and Wales beyond the plans of 2017. £500m a year pays for about 2,100 places a year, open some two and a half years later. A quarter of prisoners were held in crowded conditions in 2017."

[param.prison_places_step]
doc = "£500m a year, a month: £2.5bn over five years (Ministry of Justice; read)"
type = "money"
unit = "GBP/month"
value = 41666666.67

[param.prison_places_per_billion]
doc = "Places £1bn pays for: 4,270, at £250,000 each in 2019 (Ministry of Justice; read)"
type = "real"
unit = "person/year"
value = 4270.0

[param.prisoners_crowded_2017]
doc = "Prisoners in crowded conditions in 2016/17: 24.5% of about 86,000 (annual digest; read)"
type = "real"
unit = "person"
value = 21070.0

[state.prison_building]
doc = "Building finished a month, against £1bn a year. It follows the money over about two and a half years (a judgement; the last programme ran far later than that)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "prison_building + (prison_places / billion_a_year - prison_building) / 30.0"

[state.prison_places_open]
label = "New prison places"
doc = "Places opened beyond the plans of 2017"
type = "real"
unit = "person"
phase = "accounts"
initial = 0.0
next = "prison_places_open + times_step(prison_places_per_billion * prison_building / year)"

[var.prisoners_crowded]
label = "Prisoners in crowded conditions"
doc = "The share of prisoners held where there are more than the place was made for: 24.5% in 2016/17. Each prisoner more adds one and each new place takes one out (a judgement)"
type = "real"
unit = "1"
phase = "labour"
expr = "clamp((prisoners_crowded_2017 + prison_population - prison_population_2024 - prison_places_open) / prison_population, 0.0, 1.0)"

[var.prison_places_cost]
label = "New prison places: cost"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(prison_places * trend_index)"

# ---- Clean air zones
# Defra, technical report, July 2017 (read): charging the most polluting vehicles in 21 more places, beyond London and the five cities already named, costs the
# government £250m and the public £1.2bn over ten years, and is worth £400m in better health. In its first year it lowers nitrogen dioxide by 8.6
# micrograms a cubic metre in the zones. Table C.1: the worst road in each of the 43 reporting zones averages 50.6 micrograms in 2017, and 38.0 in
# 2022 with nothing more done. The legal limit is 40.

[lever.clean_air_zones]
label = "Clean air zones"
group = "Environment"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 London and five cities, 1 21 more places.
doc = "Zones where the most polluting vehicles pay to drive. In 21 more places they cost the government about £25m a year and drivers about £120m, and cut nitrogen dioxide there by 8.6 micrograms a cubic metre, from their third year."

[param.clean_air_price]
doc = "What 21 more zones cost the government a month: £250m over ten years (Defra, 2017; read), taken as even over the years (a judgement)"
type = "money"
unit = "GBP/month"
value = 2083333.33

[param.roadside_no2_2017]
doc = "Nitrogen dioxide on the worst road of a reporting zone in 2017, the average of the 43 zones: 50.6 micrograms a cubic metre (Defra, 2017, table C.1; read)"
type = "real"
unit = "1"
value = 50.6

[param.roadside_no2_fall]
doc = "How fast it falls a year as old vehicles go: 5.75%, to 38.0 in 2022 (the same; read)"
type = "real"
unit = "1"
value = 0.0575

[param.clean_air_no2]
doc = "What the zones take off that average: 8.6 micrograms (the same; read) in 21 places, taken as 21 of the 43 zones (a judgement)"
type = "real"
unit = "1"
value = 4.2

[state.clean_air_months]
doc = "Months since the zones were ordered"
type = "real"
unit = "1"
plain = "months"
phase = "accounts"
initial = 0.0
next = "select(clean_air_zones == 0, 0.0, min(clean_air_months + 1.0, 36.0))"

[var.roadside_no2]
label = "Nitrogen dioxide on the worst roads"
doc = "Micrograms a cubic metre on the worst road of each part of the UK, on average: 50.6 in 2017, and falling as old vehicles go. The legal limit is 40. Clean air zones lower it from their third year"
type = "real"
unit = "1"
plain = "micrograms a cubic metre"
phase = "labour"
expr = "roadside_no2_2017 * exp(0.0 - roadside_no2_fall * months_elapsed / 12.0) - clean_air_no2 * clamp((clean_air_months - 24.0) / 6.0, 0.0, 1.0)"

[var.clean_air_cost]
label = "Clean air zones: cost"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(clean_air_price * clean_air_zones * trend_index)"

# ---- A tax on plastic packaging
# HMRC, impact note (read): £200 a tonne on packaging with less than 30% recycled plastic brings in £235m in 2022-23, about £193m at 2017's money income, and
# saves nearly 200,000 tonnes of carbon a year, with about 40% more recycled plastic used.

[lever.plastic_packaging_tax]
label = "Plastic packaging tax"
group = "Environment"
type = "money"
unit = "GBP/tonne"
default = 0
range = [0, 400]
leaning = "left"
doc = "A tax on packaging with less than 30% recycled plastic: none in 2017. At £200 a tonne it brings in about £190m a year and saves nearly 200,000 tonnes of carbon a year."

[param.plastic_tax_rate]
doc = "The rate the figures are for: £200 a tonne (HMRC; read)"
type = "money"
unit = "GBP/tonne"
value = 200

[param.plastic_tax_yield]
doc = "What £200 a tonne brings in a month: £235m in 2022-23, £193m at 2017's money income (HMRC; read)"
type = "money"
unit = "GBP/month"
value = 16083333.33

[param.plastic_tax_carbon]
doc = "Emissions saved a month at £200 a tonne: 200,000 tonnes a year (HMRC; read). Other rates are in proportion (a judgement)"
type = "real"
unit = "tonne/month"
value = 16666.67

[state.plastic_tax_saved]
label = "Emissions saved by the plastic packaging tax"
doc = "Tonnes a month. Makers change over about a year (a judgement)"
type = "real"
unit = "tonne/month"
phase = "accounts"
initial = 0.0
next = "plastic_tax_saved + (plastic_tax_carbon * plastic_packaging_tax / plastic_tax_rate - plastic_tax_saved) / 12.0"

[var.plastic_tax_receipts]
label = "Plastic packaging tax"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(plastic_tax_yield * plastic_packaging_tax / plastic_tax_rate * trend_index)"

# ---- The charge for carrier bags
# Defra, impact assessment, 2021 (read): 4,145 million single-use bags in England in 2018, 982 million of them from large shops; 20 a person a year there, against 140
# in 2014, before the 5p charge of October 2015. At 10p in every shop, 1,098 million in the end; £151m of VAT and 0.32m tonnes of carbon over ten years.

[lever.bag_charge]
label = "Carrier bag charge"
group = "Environment"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 5p at large shops (2017), 1 10p at every shop.
doc = "The least a shop in England must charge for a single-use plastic bag: 5p at large shops since October 2015. At 10p in every shop, about 70% fewer bags are used in the end."

[param.carrier_bags_2017]
doc = "Single-use bags from shops in England: 4,145 million in 2018 (Defra, 2021; read), taken for 2017 (a judgement)"
type = "real"
unit = "1"
value = 4145000000.0

[param.carrier_bags_every_shop]
doc = "The same with 10p at every shop, in the end: 1,098 million (the same; read)"
type = "real"
unit = "1"
value = 1098000000.0

[param.carrier_bag_carbon]
doc = "Tonnes of carbon a month for each million bags a year: 0.32m tonnes over ten years for some 2,600 million fewer a year (the same; read)"
type = "real"
unit = "tonne/month"
value = 1.03

[param.carrier_bag_vat_more]
doc = "VAT on the 10p charge a month: £151m over ten years (the same; read)"
type = "money"
unit = "GBP/month"
value = 1200000

[state.carrier_bags]
label = "Single-use carrier bags"
doc = "Single-use bags from shops in England a year: 4,145 million in 2018. The charge moves it, over about a year and a half (fitted to Defra's path)"
type = "real"
unit = "1"
plain = "bags"
phase = "accounts"
initial = 4145000000.0
next = "carrier_bags + (select(bag_charge == 1, carrier_bags_every_shop, carrier_bags_2017) - carrier_bags) / 18.0"

[var.carrier_bag_emissions]
label = "Emissions from carrier bags, against the start"
type = "real"
unit = "tonne/month"
phase = "accounts"
expr = "carrier_bag_carbon * (carrier_bags - carrier_bags_2017) / 1000000.0"

[var.carrier_bag_vat]
label = "VAT on carrier bags: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(carrier_bag_vat_more * bag_charge * trend_index)"

# ---- Free TV licences
# Frontier Economics for the BBC, 2018 (read): free licences for everyone over 75 cost £745m in 2021/22, about £640m at 2017's money income. Kept only for
# those on Pension Credit they cost £209m, £461m less at 2017's; ended, the saving is £673m net, £580m at 2017's. The licence was £150.50 a year in 2018/19.

[lever.tv_licences]
label = "Free TV licences"
group = "Welfare"
type = "int"
unit = "1"
default = 2
range = [0, 2]
leaning = "left"
# Levels: 0 nobody, 1 over 75 and on Pension Credit, 2 everyone over 75 (2017).
doc = "Who has a free TV licence, worth about £150 a year: everyone over 75 since 2000. Keeping it only for those on Pension Credit saves about £460m a year. Ending it saves about £580m."

[param.tv_licences_saved_all]
doc = "Saved a month with no free licences: £673m in 2021/22 net of those who do not pay, £580m a year at 2017's money income (Frontier Economics, 2018; read)"
type = "money"
unit = "GBP/month"
value = 48333333.33

[param.tv_licences_saved_part]
doc = "Saved a month with Pension Credit only: £536m in 2021/22, £461m a year at 2017's money income (the same; read)"
type = "money"
unit = "GBP/month"
value = 38416666.67

[param.tv_licence_fee]
doc = "A TV licence a month: £150.50 a year (the same; read)"
type = "money"
unit = "GBP/month/household"
value = 12.54

[param.tv_licence_paid_part]
doc = "The share of those over 75 who pay when only Pension Credit gives a free one: 84% (the same; read). The records do not hold who has Pension Credit, so each home loses that share of the fee (a judgement)"
type = "real"
unit = "1"
value = 0.84

[var.tv_licences_cost]
label = "Free TV licences: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "0 - round(select(tv_licences == 0, tv_licences_saved_all, select(tv_licences == 1, tv_licences_saved_part, 0)) * trend_index)"

# ---- How Pension Credit is claimed
# DWP, 2017 to 2018 (read): six in ten of those entitled claim; up to 1.2 million families miss up to £2.5bn a year, about £2,000 each. Independent Age, 2020 (read):
# if all claimed, almost 450,000 people would leave poverty.

[lever.pension_credit_claims]
label = "Pension Credit claims"
group = "Welfare"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 people must claim, 1 paid without a claim.
doc = "Pension Credit tops up the income of poorer pensioners. Four in ten of those entitled did not claim it in 2017. Paid without a claim, it costs up to about £1.9bn a year more and takes some 340,000 people out of poverty."

[param.pension_credit_reached]
doc = "The share of those who did not claim that automatic payment reaches: three quarters, so that nine in ten have it (a judgement)"
type = "real"
unit = "1"
value = 0.75

[param.pension_credit_unclaimed]
doc = "Pension Credit not claimed, a month: up to £2.5bn a year (DWP, 2017 to 2018; read)"
type = "money"
unit = "GBP/month"
value = 208333333.33

[param.pension_credit_poverty]
doc = "The share of pensioners in poverty who would not be if all claimed: 450,000 (Independent Age, 2020; read) of 11.9 million"
type = "real"
unit = "1"
value = 0.0378

[param.pension_credit_poverty_all]
doc = "The same as a share of everyone: 450,000 of 65.6 million"
type = "real"
unit = "1"
value = 0.0069

[state.pension_credit_paid]
doc = "The share of what was not claimed that is now paid. It comes over about half a year (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "pension_credit_paid + (pension_credit_reached * pension_credit_claims - pension_credit_paid) / 6.0"

[var.pension_credit_cost]
label = "Pension Credit claims: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(pension_credit_unclaimed * pension_credit_paid * trend_index)"

# ---- The benefit cap and poverty
# The records do not hold which families are capped. A DWP memo of May 2015, as a newspaper reported it (read): the cap of £23,000 puts 40,000 children in poverty, on top
# of 50,000 under the cap of £26,000, before anyone changes what they do.

[param.benefit_cap_poverty_lower]
doc = "Children out of poverty with the cap back at £26,000, as a share of all: 40,000 of about 13.8 million (DWP memo, in a newspaper; read)"
type = "real"
unit = "1"
value = 0.0029

[param.benefit_cap_poverty_first]
doc = "The same from £26,000 to no cap: 50,000 more (the same; read)"
type = "real"
unit = "1"
value = 0.0036

[param.children_share]
doc = "Children as a share of everyone: 13.8 of 65.6 million"
type = "real"
unit = "1"
value = 0.21

[var.benefit_cap_child_poverty]
doc = "The share of children in poverty who are not with a looser benefit cap than in 2017"
type = "real"
unit = "1"
phase = "income"
expr = "select(benefit_cap <= 1, benefit_cap_poverty_lower, 0.0) + select(benefit_cap == 0, benefit_cap_poverty_first, 0.0)"

# ---- The Annual Investment Allowance
# What a firm may take off its profits at once for machines and plant. HM Treasury, Summer Budget 2015 (read): £200,000, not £25,000, costs £795m to £895m a year,
# about £740m at 2017's money income. Budget 2018 (read): £1m costs £600m in its second year. Autumn Statement 2022 (read): £1m for good costs £1,495m in 2025-26 at a
# corporation tax of 25%, about £800m at 19% and 2017's money income. OBR, July 2015 (read): the £200,000 allowance, a corporation tax of 18% and the bank surcharge
# together raise business investment by 0.6%; by its share of the cost the allowance has a quarter of that (a judgement).

[lever.investment_allowance]
label = "Annual Investment Allowance"
group = "Economy"
type = "money"
unit = "GBP/firm"
default = 200000
range = [25000, 1000000]
leaning = "right"
doc = "How much a firm may spend on machines each year and take off its profits at once: £200,000 since 2016. £1m costs about £800m a year in time and adds about 0.15% to business investment. £25,000 saves about £740m."

[param.investment_allowance_2017]
doc = "The allowance since January 2016: £200,000 (HM Treasury, Summer Budget 2015; read)"
type = "money"
unit = "GBP/firm"
value = 200000

[param.investment_allowance_high]
doc = "The higher allowance the figures are for: £1m (HM Treasury, Budget 2018; read). Between the figures the cost is in proportion (a judgement)"
type = "money"
unit = "GBP/firm"
value = 1000000

[param.investment_allowance_low]
doc = "The lower allowance the figures are for: £25,000 (HM Treasury, Summer Budget 2015; read)"
type = "money"
unit = "GBP/firm"
value = 25000

[param.investment_allowance_more]
doc = "What £1m costs a month in time: £800m a year (HM Treasury, Autumn Statement 2022, scaled; read)"
type = "money"
unit = "GBP/month"
value = 66666666.67

[param.investment_allowance_less]
doc = "What £25,000 saves a month in time: £740m a year (HM Treasury, Summer Budget 2015, scaled; read)"
type = "money"
unit = "GBP/month"
value = 61666666.67

[param.investment_allowance_effect]
doc = "Business investment with £1m, not £200,000, and with £200,000, not £25,000: 0.15% each (from the OBR, July 2015; a judgement)"
type = "real"
unit = "1"
value = 0.0015

[state.investment_allowance_claimed]
doc = "The allowance as firms claim it: 1 is £1m, 0 is £200,000 and -1 is £25,000. It comes through over about 14 months, as in the costings: £215m, then £600m (Budget 2018)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "investment_allowance_claimed + (select(investment_allowance > investment_allowance_2017, (investment_allowance - investment_allowance_2017) / (investment_allowance_high - investment_allowance_2017), (investment_allowance - investment_allowance_2017) / (investment_allowance_2017 - investment_allowance_low)) - investment_allowance_claimed) / 14.0"

[var.investment_allowance_change]
label = "Annual Investment Allowance: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "0 - round(investment_allowance_claimed * select(investment_allowance_claimed > 0.0, investment_allowance_more, investment_allowance_less) * trend_index)"

# ---- The income needed to bring a partner to the UK
# Migration Observatory (read): partner visas fell by 9,388 in the first year of the £18,600 rule of 2012. Migration Advisory Committee, 2025 (read): nine in ten partners
# stay, and a threshold £5,000 lower than £29,000 might add up to 8,000 a year to net migration. Home Office, 2012 (read): over ten years the package saves £530m of welfare
# and £970m of public services and loses £330m of visa fees, for some 15,700 fewer people a year. Its lost taxes are left out: here they follow the people.

[lever.family_visa_income]
label = "Family visa income"
group = "Foreign and trade"
type = "money"
unit = "GBP/year"
default = 18600
range = [0, 40000]
leaning = "right"
doc = "What a person must earn a year to bring a husband, wife or partner from outside Europe: £18,600 since 2012. With no rule, about 8,400 more people come a year. At £30,000, about 16,000 fewer."

[param.family_visa_income_2017]
doc = "The income in May 2017: £18,600 (Home Office; read)"
type = "money"
unit = "GBP/year"
value = 18600

[table.family_visa_migration]
kind = "curve"
x_unit = "1"
unit = "1"
# Net migration a year, in thousands, against the income over £18,600: 9,388 visas, nine tenths of whom stay; above it,
# £3,750 more at 2017's pay (£5,000 in 2024) keeps 8,000 away, less at high incomes, as few would be left (a judgement).
points = [{ x = 0.0, y = 8.4 }, { x = 1.0, y = 0.0 }, { x = 1.61, y = -16.0 }, { x = 2.15, y = -21.0 }]

[param.family_visa_saving]
doc = "What the public spends a month for each thousand people a year who come this way: £117m a year for 15,700, over the first ten years (Home Office, 2012; read)"
type = "money"
unit = "GBP/month"
value = 621000

[state.family_visa_migrants]
doc = "Net migration a year from a change in the income, in thousands, as the costs follow it: over about three years (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "family_visa_migrants + (curve(family_visa_income / family_visa_income_2017, family_visa_migration) - family_visa_migrants) / 36.0"

[var.family_visa_cost]
label = "Family visas: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(family_visa_saving * family_visa_migrants * trend_index)"

# ---- What the groups think of the seventh batch (judgements, sized as the terms above).

[var.standing_s60]
doc = "£30m a year for rough sleepers: Remain voters +0.004, low incomes +0.003. Two points more on second homes: renters +0.004, the young +0.003, high incomes -0.006. VAT on school fees: high incomes -0.02, low incomes +0.006, trade unionists +0.006. School breakfasts: parents +0.012, low incomes +0.005. £71m a year for violence reduction units: the young +0.004, parents +0.004. £500m a year for prison places: Leave voters +0.006, pensioners +0.004. Clean air zones: motorists -0.016, the self-employed -0.008, the young +0.006. £200 a tonne on plastic packaging: Remain voters +0.004, the young +0.004, the self-employed -0.002. The bag charge at every shop: the young +0.003, Remain voters +0.003, low incomes -0.002. Each step of fewer free TV licences: pensioners -0.014. Pension Credit paid without a claim: pensioners +0.012, low incomes +0.006. Each £200,000 more of the investment allowance: the self-employed +0.0015, high incomes +0.0005. The family visa income doubled: Leave voters +0.008, Remain voters -0.008 (judgements, at the scale of the terms above)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "(0.004 * group_member[group: remain] + 0.003 * group_member[group: low_income]) * rough_sleeping_help / rough_sleeping_step + (0.004 * group_member[group: renters] + 0.003 * group_member[group: young] - 0.006 * group_member[group: high_income]) * (second_home_surcharge - second_home_surcharge_2017) / 0.02 + (0.0 - 0.02 * group_member[group: high_income] + 0.006 * group_member[group: low_income] + 0.006 * group_member[group: trade_unionists]) * school_fees_vat / school_fees_vat_full + (0.012 * group_member[group: parents] + 0.005 * group_member[group: low_income]) * school_breakfasts + (0.004 * group_member[group: young] + 0.004 * group_member[group: parents]) * violence_reduction / violence_reduction_step + (0.006 * group_member[group: leave] + 0.004 * group_member[group: pensioner]) * prison_places / prison_places_step + (0.0 - 0.016 * group_member[group: motorists] - 0.008 * group_member[group: self_employed] + 0.006 * group_member[group: young]) * clean_air_zones + (0.004 * group_member[group: remain] + 0.004 * group_member[group: young] - 0.002 * group_member[group: self_employed]) * plastic_packaging_tax / plastic_tax_rate + (0.003 * group_member[group: young] + 0.003 * group_member[group: remain] - 0.002 * group_member[group: low_income]) * bag_charge + 0.014 * group_member[group: pensioner] * (tv_licences - 2) + (0.012 * group_member[group: pensioner] + 0.006 * group_member[group: low_income]) * pension_credit_claims + (0.0015 * group_member[group: self_employed] + 0.0005 * group_member[group: high_income]) * (investment_allowance / investment_allowance_2017 - 1.0) + (0.008 * group_member[group: leave] - 0.008 * group_member[group: remain]) * (family_visa_income / family_visa_income_2017 - 1.0)"

# ---- What graduates earn before they repay
# IFS, October 2017 (read): raising the threshold from £21,000 to £25,000 costs £2.3bn a year in the end, in 2017 prices, for each year's students; a
# graduate above it pays £360 a year less, and 83% do not repay in full, up from 77%. It is counted as the loans are lent, as for fees above.

[lever.loan_repayment_threshold]
label = "Loan repayment threshold"
group = "Education"
type = "money"
unit = "GBP/year"
default = 21000
range = [21000, 30000]
leaning = "left"
doc = "What a graduate earns a year before repaying a student loan: £21,000 in 2017. They repay 9% of what they earn above it. £25,000 leaves them £360 a year better off and costs the public £2.3bn a year in loans never repaid."

[param.loan_threshold_2017]
doc = "The threshold in 2017: £21,000 (IFS; read)"
type = "money"
unit = "GBP/year"
value = 21000

[param.loan_threshold_step]
doc = "The rise the cost is for: £4,000 (the same; read). The cost of other rises is in proportion (a judgement)"
type = "money"
unit = "GBP/year"
value = 4000

[param.loan_threshold_step_cost]
doc = "Loans never repaid with £4,000 on the threshold, a month: £2.3bn a year (the same; read)"
type = "money"
unit = "GBP/month"
value = 191666666.67

[var.loan_threshold_cost]
label = "Loan repayment threshold: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(loan_threshold_step_cost * (loan_repayment_threshold - loan_threshold_2017) / loan_threshold_step * trend_index)"

# ---- The pupil premium
# DfE, allocations for 2017 to 2018 (read): £1,320 for each of 1.08 million primary pupils and £935 for each of 800,000 in secondary schools, £2,174m. The two rates move
# together. No study gives its effect on every pupil's results, so the money counts as much as other school money (a judgement).

[lever.pupil_premium]
label = "Pupil premium"
group = "Education"
type = "money"
unit = "GBP/year"
default = 1320
range = [0, 2640]
leaning = "left"
doc = "Extra money for schools for each pupil from a poorer home: £1,320 a year in primary schools and £935 in secondary schools in 2017, £2.2bn in all. The two rates move together."

[param.pupil_premium_2017]
doc = "The primary rate in 2017 to 2018: £1,320 (DfE; read)"
type = "money"
unit = "GBP/year"
value = 1320

[param.pupil_premium_bill]
doc = "The premium's cost in 2017 to 2018, a month: £2,173.6m a year (DfE, allocations; read)"
type = "money"
unit = "GBP/month"
value = 181133333.33

[var.pupil_premium_cost]
label = "Pupil premium: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(pupil_premium_bill * (pupil_premium / pupil_premium_2017 - 1.0) * trend_index)"

[var.pupil_premium_money]
doc = "The change in the premium as a share of what schools and universities get in 2017"
type = "real"
unit = "1"
plain = true
phase = "labour"
expr = "pupil_premium_bill * (pupil_premium / pupil_premium_2017 - 1.0) / function_spending[function: 1]"

# ---- Education Maintenance Allowance
# DfE, RR346 (read): it cost £560m a year at up to £30 a week and ended in England in 2011; a £180m bursary took its place, £374m less in all. Its end cut full-time
# education by 0.7 points in the first year after GCSEs and 0.9 in the second, 8,100 students at £4,644 a place. DfE, SFR29/2017 (read): 87.5% of those aged 16 and
# 77.4% of those aged 17 were in full-time education at the end of 2016. IFS, 2025 (read): it raised staying on, not results.

[lever.education_maintenance]
label = "Sixth form allowance"
group = "Education"
type = "money"
unit = "GBP/person"
default = 0
range = [0, 30]
leaning = "left"
doc = "A weekly payment to students aged 16 to 18 from poorer homes. It was up to £30 a week in England until 2011. That would cost about £410m a year and keep 0.8% more of those aged 16 and 17 in full-time education."

[param.education_maintenance_full]
doc = "The allowance until 2011: £30 a week (DfE; read)"
type = "money"
unit = "GBP/person"
value = 30

[param.education_maintenance_payments]
doc = "What it costs a month at £30, beyond the bursary that took its place: £374m a year (DfE; read)"
type = "money"
unit = "GBP/month"
value = 31166666.67

[param.education_maintenance_places]
doc = "Places for the 8,100 who stay on, a month: £4,644 each (DfE; read)"
type = "money"
unit = "GBP/month"
value = 3134700

[param.education_maintenance_effect]
doc = "How much more of the 16 and 17 year olds stay on at £30: 0.8 points (DfE; read)"
type = "real"
unit = "1"
value = 0.008

[param.students_16_17_2016]
doc = "16 and 17 year olds in full-time education at the end of 2016: 82.4%, half way between 87.5% and 77.4% (DfE; read)"
type = "real"
unit = "1"
value = 0.8245

[state.education_maintenance_stay]
doc = "The share of the effect that has come: over about a year, as new students start (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "education_maintenance_stay + (education_maintenance / education_maintenance_full - education_maintenance_stay) / 8.0"

[var.education_maintenance_cost]
label = "Sixth form allowance: payments"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(education_maintenance_payments * education_maintenance / education_maintenance_full * trend_index)"

[var.education_places_cost]
label = "Sixth form allowance: more places"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(education_maintenance_places * education_maintenance_stay * trend_index)"

[var.students_16_17]
label = "Staying in education at 16 and 17"
doc = "The share of 16 and 17 year olds in England in full-time education: 82.4% at the end of 2016. An allowance keeps more of them there"
type = "real"
unit = "1"
phase = "labour"
expr = "students_16_17_2016 + education_maintenance_effect * education_maintenance_stay"

# ---- Infant school meals
# DfE (read): every pupil in the first three years has had a free meal since 2014, at £2.30 a meal, £437 a year. DfE, allocations by school (read): £649.0m in all for 2017/18, paid only for infants who would not have a free meal otherwise.
# ISER (read): 30% to 35% of infants who paid had a school lunch before, and about 85% after. The Conservative manifesto of 2017 would have ended it.

[lever.infant_meals]
label = "Infant school meals"
group = "Education"
type = "int"
unit = "1"
default = 1
range = [0, 1]
leaning = "left"
# Levels: 0 poorer homes only, 1 every infant (2017).
doc = "Free lunches in the first three years of school: for every infant since 2014. Keeping them for poorer homes only saves £649m a year and costs other families about £437 a child."

[param.infant_meals_saved]
doc = "Saved a month with free meals for poorer infants only: £649m a year (DfE, allocations for 2017 to 2018; read)"
type = "money"
unit = "GBP/month"
value = 54083333.33

[param.infant_lunches_free]
doc = "Infants from other homes who have a school lunch when it is free: 85% (ISER; read)"
type = "real"
unit = "1"
value = 0.85

[param.infant_lunches_paid]
doc = "The same when they must pay: 32.5%, half way between 30% and 35% (ISER; read)"
type = "real"
unit = "1"
value = 0.325

[var.infant_meals_cost]
label = "Infant school meals: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "0 - round(select(infant_meals == 0 and free_school_meals < 2, infant_meals_saved, 0) * trend_index)"

[var.infant_lunches]
label = "Infants having school lunch"
doc = "The share of infants outside the poorest homes who have a school lunch: about 85% while it is free, about a third when they had to pay"
type = "real"
unit = "1"
phase = "labour"
expr = "select(infant_meals == 0 and free_school_meals < 2, infant_lunches_paid, infant_lunches_free)"

# ---- Entrepreneurs' relief
# HM Treasury, Budget 2020 (read): a lifetime limit of £1m, not £10m, raises £215m, £1,120m, £1,470m, £1,670m and £1,820m in its first five years, about £1.4bn a year in the end at
# 2017's money income. The tax is paid the January after the sale.

[lever.entrepreneurs_relief]
label = "Entrepreneurs' relief limit"
group = "Tax and benefits"
type = "money"
unit = "GBP/person"
default = 10000000
range = [1000000, 10000000]
leaning = "right"
doc = "How much a person may gain in a lifetime from selling a business and pay 10% tax, not 20%: £10m since 2011. A limit of £1m raises little in its first year and about £1.4bn a year in time."

[table.entrepreneurs_relief_cut]
kind = "curve"
x_unit = "1"
unit = "1"
# How much of the yield of a £1m limit comes, against the limit over £10m: each halving counts alike (a judgement).
points = [{ x = 0.1, y = 1.0 }, { x = 0.2, y = 0.7 }, { x = 0.5, y = 0.3 }, { x = 1.0, y = 0.0 }]

[param.entrepreneurs_relief_2017]
doc = "The lifetime limit in 2017: £10m (HM Treasury; read)"
type = "money"
unit = "GBP/person"
value = 10000000

[param.entrepreneurs_relief_yield]
doc = "What a £1m limit raises a month in time: £1.4bn a year at 2017's money income (HM Treasury, Budget 2020, scaled; read)"
type = "money"
unit = "GBP/month"
value = 116666666.67

[state.entrepreneurs_sales]
doc = "The part of the yield on sales made so far, before it is paid"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "entrepreneurs_sales + (curve(entrepreneurs_relief / entrepreneurs_relief_2017, entrepreneurs_relief_cut) - entrepreneurs_sales) / 8.0"

[state.entrepreneurs_tax_paid]
doc = "The part of the yield paid: it follows the sales, so that the first year brings in about a sixth and the third nine tenths, as in the costing"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "entrepreneurs_tax_paid + (entrepreneurs_sales - entrepreneurs_tax_paid) / 8.0"

[var.entrepreneurs_relief_change]
label = "Entrepreneurs' relief: yield against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(entrepreneurs_relief_yield * entrepreneurs_tax_paid * trend_index)"

# ---- Insurance premium tax
# HM Treasury, Autumn Statement 2016 (read): from 10% to 12% raises £840m a year, £420m a point, with fewer policies bought already taken off; about £410m at 2017's money income.

[lever.insurance_premium_tax]
label = "Insurance premium tax"
group = "Tax and benefits"
type = "real"
unit = "1"
default = 0.12
range = [0, 0.2]
leaning = "left"
doc = "Tax on car, home and other insurance: 12% since June 2017. Each point brings in about £410m a year and is passed on in premiums."

[param.insurance_premium_tax_2017]
doc = "The rate from June 2017: 12% (HM Treasury; read)"
type = "real"
unit = "1"
value = 0.12

[param.insurance_premium_point]
doc = "What a point raises a month: £410m a year at 2017's money income (HM Treasury, Autumn Statement 2016; read)"
type = "money"
unit = "GBP/month"
value = 34166666.67

[var.insurance_premium_change]
label = "Insurance premium tax: change from the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(insurance_premium_point * (insurance_premium_tax - insurance_premium_tax_2017) * 100.0 * trend_index)"

# ---- A digital services tax
# HM Treasury, Budget 2018 (read): 2% of what search engines, social media and online marketplaces earn from UK users raises £275m in 2020-21 and £370m in 2021-22, about £320m at 2017's
# money income.

[lever.digital_services_tax]
label = "Digital services tax"
group = "Tax and benefits"
type = "real"
unit = "1"
default = 0.0
range = [0, 0.06]
leaning = "left"
doc = "A tax on what large search engines, social media and online marketplaces earn from people in the UK. There was none in 2017. 2% brings in about £320m a year."

[param.digital_services_rate]
doc = "The rate the figure is for: 2% (HM Treasury; read). Other rates raise in proportion (a judgement)"
type = "real"
unit = "1"
value = 0.02

[param.digital_services_yield]
doc = "What 2% raises a month: £320m a year at 2017's money income (HM Treasury, Budget 2018, scaled; read)"
type = "money"
unit = "GBP/month"
value = 26666666.67

[var.digital_services_receipts]
label = "Digital services tax"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(digital_services_yield * digital_services_tax / digital_services_rate * trend_index)"

# ---- The Employment Allowance
# HMRC (read): £3,000 off each employer's National Insurance costs £2,100m in 2017-18. HM Treasury, Summer Budget 2015 (read): from £2,000 to £3,000 costs £670m in 2017-18. Budget
# 2020 (read): to £4,000 costs £445m in 2020-21 for small firms, about £400m at 2017's money income; Budget 2018 (read): larger firms take £225m to £320m of the £3,000.

[lever.employment_allowance]
label = "Employment Allowance"
group = "Tax and benefits"
type = "money"
unit = "GBP/firm"
default = 3000
range = [0, 6000]
leaning = "right"
doc = "What each employer takes off its National Insurance bill a year: £3,000 since 2016. At £4,000 it costs about £480m a year more, most of it for small firms."

[param.employment_allowance_2017]
doc = "The allowance since April 2016: £3,000 (HM Treasury; read)"
type = "money"
unit = "GBP/firm"
value = 3000

[param.employment_allowance_share_2017]
doc = "The part of the relief for each job that is the Employment Allowance: £2,100m of £2,210m (HMRC; read)"
type = "real"
unit = "1"
value = 0.95

[param.employment_allowance_more]
doc = "What a pound above £3,000 costs, against one below it: £480m for £1,000 more, against £700m, as small firms run out of tax to take it from (from the costings above; a judgement)"
type = "real"
unit = "1"
value = 0.69

# ---- The cut for a spare room
# DWP, written answers 109181 and 245853 (read): 414,000 homes in May 2017, and £335m, £320m a year in 2016/17 and 2017/18, about £15 a week each. DWP, 2015 (read): 14% of the rent for one spare room and 25% for two or more.
# The records do not hold spare rooms, so each working-age home with Housing Benefit has its share of the money (a judgement).

[lever.spare_room_rule]
label = "Cut for a spare room"
group = "Welfare"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 cut (2017), 1 no cut.
doc = "Council and housing association tenants of working age lose 14% of their Housing Benefit for one spare room and 25% for two or more, since 2013. Ending the cut gives 414,000 homes about £15 a week more and costs £320m a year."

[param.spare_room_share]
doc = "The cut against Housing Benefit for people of working age in 2017: £320m of £16.7bn a year (DWP, a written answer; read)"
type = "real"
unit = "1"
value = 0.0192

[var.spare_room_factor]
doc = "Housing Benefit against what it is with the cut"
type = "real"
unit = "1"
plain = true
phase = "income"
expr = "1.0 + spare_room_share * spare_room_rule"

# ---- The sickness benefit top-up
# HM Treasury, Summer Budget 2015 (read): ending the extra for new claimants of sickness benefit who may work later saves £55m, £225m, £445m and £640m a year from April 2017, about £29 a week each.
# £660m a year after four years at 2017's money income.

[lever.sickness_top_up]
label = "Sickness benefit top-up"
group = "Welfare"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 ended for new claims (2017), 1 paid again.
doc = "About £29 a week more for people too ill to work now who may work later. New claimants stopped getting it in April 2017. Paying it again costs about £80m in the first year and £580m in the fourth, as claims build up."

[param.sickness_top_up_share]
doc = "What the top-up adds to disability benefits for people of working age once every claimant has it: £660m of £20.1bn a year (HM Treasury, scaled; read)"
type = "real"
unit = "1"
value = 0.0329

[state.sickness_top_up_paid]
doc = "The part of claimants who have the top-up: it builds up evenly over four years as new claims come in, as in the costing"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "clamp(sickness_top_up_paid + select(sickness_top_up == 1, 1.0, 0.0 - 1.0) / 48.0, 0.0, 1.0)"

# ---- Carer's Allowance
# DWP, proposed rates (read): £62.70 a week in 2017-18. DWP, November 2017 (read): 1.2 million entitled, 820,000 paid. DWP, expenditure and caseload tables, Spring Statement 2019 (read): 826,000 paid in 2017/18, so £1 a week costs £43m
# a year. The records hold it with disability benefits, so homes with those benefits share the money (a judgement).

[lever.carers_allowance]
label = "Carer's Allowance"
group = "Welfare"
type = "money"
unit = "GBP/person"
default = 62.7
range = [50, 100]
leaning = "left"
doc = "Paid to people who care for someone for 35 hours a week or more: £62.70 a week in 2017. 826,000 people get it. £10 a week more costs £430m a year."

[param.carers_allowance_2017]
doc = "The rate in 2017-18: £62.70 a week (DWP; read)"
type = "money"
unit = "GBP/person"
value = 62.7

[param.carers_allowance_pound]
doc = "£1 a week, the rise the cost is for"
type = "money"
unit = "GBP/person"
value = 1

[param.carers_allowance_share]
doc = "What £1 a week adds to disability benefits and Carer's Allowance for people of working age: £43m of £20.1bn a year (DWP; read)"
type = "real"
unit = "1"
value = 0.00214

[var.disability_policy_level]
doc = "Disability benefits and Carer's Allowance against 2017's rates: the sickness top-up and the carers' rate"
type = "real"
unit = "1"
plain = true
phase = "income"
expr = "1.0 + sickness_top_up_share * sickness_top_up_paid + carers_allowance_share * (carers_allowance - carers_allowance_2017) / carers_allowance_pound"

# ---- Rents of council and housing association homes
# HM Treasury, Summer Budget 2015 (read): rents cut by 1% a year for four years from April 2016, not raised by prices plus 1%, save £165m, £475m, £875m and £1,320m a year of Housing Benefit. A year's
# step is about £400m at 2017's money income. OBR, July 2015 (read): 14,000 fewer homes built over the four years, about 1,400 a year for each step. Two steps were left in 2017.

[lever.social_rents]
label = "Council and social rents"
group = "Housing"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "right"
# Levels: 0 cut 1% a year to 2020 (2017), 1 prices plus 1%.
doc = "Social rents were cut by 1% a year from 2016 to 2020. If they rise by prices plus 1%, each April until 2020 adds about 1,400 homes a year and £400m a year of Housing Benefit."

[param.social_rent_step_cost]
doc = "Housing Benefit for one April's rise in place of a cut, a month: £400m a year at 2017's money income (HM Treasury, scaled; read)"
type = "money"
unit = "GBP/month"
value = 33333333.33

[param.social_rent_step_homes]
doc = "Homes built a year for each such April: 1,400, from 14,000 over four years (OBR; read)"
type = "real"
unit = "home/year"
value = 1400.0

[param.social_rent_end]
doc = "Months from May 2017 to the last April of the cut, 2019"
type = "int"
unit = "1"
value = 24

[state.social_rent_steps]
doc = "The Aprils in which rents rose in place of a cut"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "social_rent_steps + select(social_rents == 1 and calendar_month == 3 and months_elapsed <= social_rent_end, 1.0, 0.0)"

[state.social_rent_homes]
doc = "Homes a year that landlords build with the higher rents, over about two years (a judgement)"
type = "real"
unit = "home/year"
phase = "accounts"
initial = 0.0
next = "social_rent_homes + (social_rent_step_homes * social_rent_steps - social_rent_homes) / 24.0"

[var.social_rents_cost]
label = "Social rents: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(social_rent_step_cost * social_rent_steps * trend_index)"

# ---- Legal aid
# Ministry of Justice, 2019 (read): the cuts of 2013 took about £90m a year from civil cases and £160m from family cases by 2017-18, and about 260,000 fewer cases a year got legal help.
# Legal Aid Practitioners Group, on the Ministry's statistics (read): 140,708 cases in 2017-18.

[lever.legal_aid]
label = "Legal aid"
group = "Law and order"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 as cut in 2013 (2017), 1 as before 2013.
doc = "Who gets a lawyer the public pays for in family, debt, housing and benefits cases. Most lost it in 2013. Bringing it back costs £250m a year and helps about 260,000 more cases a year."

[param.legal_aid_restored]
doc = "What the wider legal aid costs a month: £250m a year in 2017-18 (Ministry of Justice; read)"
type = "money"
unit = "GBP/month"
value = 20833333.33

[param.legal_aid_cases_2017]
doc = "Civil and family cases given legal help in 2017-18 (Legal Aid Practitioners Group; read)"
type = "real"
unit = "incident/year"
value = 140708.0

[param.legal_aid_cases_more]
doc = "Cases a year that lost legal help with the cuts (Ministry of Justice; read)"
type = "real"
unit = "incident/year"
value = 260000.0

[state.legal_aid_reach]
doc = "The part of the wider legal aid in place: over about a year, as law firms take the work up again (a judgement)"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "legal_aid_reach + (legal_aid - legal_aid_reach) / 6.0"

[var.legal_aid_cases]
label = "Legal aid cases"
doc = "Civil and family cases in England and Wales given legal help a year: 140,708 in 2017-18, a quarter of the number before the cuts of 2013"
type = "real"
unit = "incident/year"
phase = "labour"
expr = "legal_aid_cases_2017 + legal_aid_cases_more * legal_aid_reach"

[var.legal_aid_cost]
label = "Legal aid: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(legal_aid_restored * legal_aid_reach * trend_index)"

# ---- Work visas after study
# Home Office, 2021 (read): with two years to work after a degree, 67,600 people apply in the first year, and 55,000 more foreign students are here after five years. Public services for them cost £7.0bn
# over ten years. Its extra taxes are left out: here they follow the people. The visa was closed in 2012.

[lever.post_study_visa]
label = "Work visa after study"
group = "Foreign and trade"
type = "int"
unit = "1"
default = 0
range = [0, 1]
leaning = "left"
# Levels: 0 closed (2017), 1 two years.
doc = "Whether foreign students may stay for two years to work after a degree. The visa closed in 2012. With it, about 190,000 more people are here in the end, most of them within four years."

[param.post_study_people]
doc = "People here in the end because of the visa, in thousands: two years of 67,600 applications, and 55,000 more students (Home Office; read)"
type = "real"
unit = "1"
value = 190.0

[param.post_study_service_cost]
doc = "Public services for each thousand of them, a month: £3.7m a year at 2017's money income, from £7.0bn over ten years (Home Office, scaled; read)"
type = "money"
unit = "GBP/month"
value = 308333.33

[state.post_study_stock]
doc = "People here because of the visa, in thousands: over about three years (a judgement). Net migration rises while they come, and falls back once as many leave"
type = "real"
unit = "1"
plain = true
phase = "accounts"
initial = 0.0
next = "post_study_stock + (post_study_people * post_study_visa - post_study_stock) / 36.0"

[var.post_study_arrivals]
doc = "Net migration a year from the visa, in thousands"
type = "real"
unit = "1"
plain = true
phase = "accounts"
expr = "(post_study_people * post_study_visa - post_study_stock) / 3.0"

[var.post_study_cost]
label = "Work visas after study: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "round(post_study_service_cost * post_study_stock * trend_index)"

# ---- High Speed 2
# DfT, core tables 2018-19 (read): £1.9bn spent on it in 2017-18 and £2.6bn in 2018-19. Parliament approved the first part in February 2017. Later years were to cost more,
# and nothing is counted for ending contracts (a judgement).

[lever.high_speed_2]
label = "High-speed railway"
group = "Transport"
type = "int"
unit = "1"
default = 1
range = [0, 1]
leaning = "left"
# Levels: 0 stopped, 1 going ahead (2017).
doc = "High Speed 2, the new railway from London to the Midlands and the North, approved in February 2017. It costs about £1.9bn in the first year and £2.5bn a year after. The trains would run years after this game ends."

[table.high_speed_2_spending]
kind = "curve"
x_unit = "1"
unit = "1"
# What it costs a year, in £bn at 2017's money income, against years since May 2017: £1,868m in 2017-18 and £2,583m in 2018-19 (DfT; read), then level.
points = [{ x = 0.0, y = 1.87 }, { x = 1.0, y = 2.5 }]

[var.high_speed_2_change]
label = "High-speed railway: cost against the start"
type = "money"
unit = "GBP/month"
phase = "labour"
expr = "0 - round(select(high_speed_2 == 1, 0, billion_a_year * curve(months_elapsed / 12.0, high_speed_2_spending)) * trend_index)"

# ---- What the groups think of the eighth batch (judgements, sized as the terms above).

[var.standing_s70]
doc = "£4,000 on the loan repayment threshold: the young +0.014, Remain voters +0.003. The pupil premium doubled: parents +0.008, low incomes +0.006. £30 a week in the sixth form: the young +0.008, parents +0.006, low incomes +0.006. Infant meals for poorer homes only: parents -0.016. Entrepreneurs' relief cut to £1m: high incomes -0.01, the self-employed -0.012, low incomes +0.003. Two points of insurance premium tax: motorists -0.006, home owners -0.004. A digital services tax of 2%: low incomes +0.003, trade unionists +0.004. £1,000 on the Employment Allowance: the self-employed +0.01. No cut for a spare room: renters +0.008, low incomes +0.01, trade unionists +0.006, high incomes -0.003. The sickness top-up paid again: low incomes +0.008, trade unionists +0.004. £10 a week on Carer's Allowance: mid-life +0.005, pensioners +0.005, low incomes +0.006. Social rents up with prices: renters -0.01, low incomes -0.006. Legal aid as before 2013: low incomes +0.006, Remain voters +0.004, Leave voters -0.003. Work visas after study: Leave voters -0.012, Remain voters +0.008, the young +0.004. High Speed 2 stopped: the countryside +0.012, Leave voters +0.004, towns -0.006, high incomes -0.004 (judgements, at the scale of the terms above)"
type = "real"
unit = "1"
phase = "politics"
dims = ["voter_type"]
expr = "(0.014 * group_member[group: young] + 0.003 * group_member[group: remain]) * (loan_repayment_threshold - loan_threshold_2017) / loan_threshold_step + (0.008 * group_member[group: parents] + 0.006 * group_member[group: low_income]) * (pupil_premium / pupil_premium_2017 - 1.0) + (0.008 * group_member[group: young] + 0.006 * group_member[group: parents] + 0.006 * group_member[group: low_income]) * education_maintenance / education_maintenance_full + (0.0 - 0.016 * group_member[group: parents]) * (1 - infant_meals) + (0.0 - 0.01 * group_member[group: high_income] - 0.012 * group_member[group: self_employed] + 0.003 * group_member[group: low_income]) * curve(entrepreneurs_relief / entrepreneurs_relief_2017, entrepreneurs_relief_cut) + (0.0 - 0.006 * group_member[group: motorists] - 0.004 * group_member[group: home_owners]) * (insurance_premium_tax - insurance_premium_tax_2017) / 0.02 + (0.003 * group_member[group: low_income] + 0.004 * group_member[group: trade_unionists]) * digital_services_tax / digital_services_rate + (0.01 * group_member[group: self_employed]) * 3.0 * (employment_allowance / employment_allowance_2017 - 1.0) + (0.008 * group_member[group: renters] + 0.01 * group_member[group: low_income] + 0.006 * group_member[group: trade_unionists] - 0.003 * group_member[group: high_income]) * spare_room_rule + (0.008 * group_member[group: low_income] + 0.004 * group_member[group: trade_unionists]) * sickness_top_up + (0.005 * group_member[group: midlife] + 0.005 * group_member[group: pensioner] + 0.006 * group_member[group: low_income]) * (carers_allowance - carers_allowance_2017) / (10 * carers_allowance_pound) + (0.0 - 0.01 * group_member[group: renters] - 0.006 * group_member[group: low_income]) * social_rents + (0.006 * group_member[group: low_income] + 0.004 * group_member[group: remain] - 0.003 * group_member[group: leave]) * legal_aid + (0.0 - 0.012 * group_member[group: leave] + 0.008 * group_member[group: remain] + 0.004 * group_member[group: young]) * post_study_visa + (0.012 * group_member[group: countryside] + 0.004 * group_member[group: leave] - 0.006 * group_member[group: town] - 0.004 * group_member[group: high_income]) * (1 - high_speed_2)"
'''
