"""The questions of a second term and after in the 2017 game (tools/uk/brexit.py puts them in its deck).

They are nine of the model's own questions, one with its own second answer for each party, (template/dilemmas.toml), with costs and effects of the years they
come in. The model's own versions stay off in the 2017 game: their figures are the 2025 game's. Three more stay off
with no version here:

- energy prices jump: the world event of that name covers it, and world events are off;
- a chip maker looks for a site: no published figure for what such a plant adds;
- off track for net zero: this deck asks about the target in May 2019, and emissions keep near the path.

The deck's own `winter` is the first term's NHS winter; `nhs_winter` follows it, two years on at the least.

None comes before July 2022, so the first term is as it was. Each is drawn by chance in the months it can come, one
month at the least after another of the deck, and the chance grows with the months in a row without a question. A
question comes again only after `again` months, and not while the last answer still runs (brexit.py, `waits`). One whose
answer changes a line for good is put once a game (`again` None), or keeps the change in a var of its own (PAY_AWARDS).

Costs. The source gives pounds of the years about 2021 to 2024. Each is a share of a budget line of the game, so it
grows with that line. The lines about the middle of the second term, £bn a year, with a deal: public pay 226,
purchases 262, public investment 119, subsidies 23.4, exports 790. The words give the share and no pounds, for the pounds
grow and the sheet works them out; tests/test_uk2017_later.py holds what an answer costs to its source. Sources are in
sources.toml, all read. What voters and the party think of an answer is a judgement, on the scale of the deck's other
questions.
"""

from __future__ import annotations

FROM = 62  # July 2022, counted from May 2017 (0): the election of May 2022 and the month after it are clear of them
QUIET = 5.0  # a question's chance is half its figure after a month with one, and grows by a fifth of it each quiet month
# How much higher public pay is after each answer to the pay claim, for good. brexit.py holds the awards so far in
# `events_pay_award`: as the answer's own effect, an award ended when the next claim was answered.
PAY_AWARDS = {"meet": 1.04, "split": 1.02, "refuse": 1.0}
# What each answer to the defence summit adds to purchases for four years, as a share of them.
DEFENCE_MORE = {"full": 0.0157, "half": 0.0079, "plans": 0.0}
# NATO counted £43,257m of UK defence spending in 2017, 2.08% of GDP (NATO, Defence Expenditure of NATO Countries
# 2014-2025, tables 1 and 3). The game's line for defence, pay and purchases, was £31,627m (data/functions.csv). The rest,
# investment and pensions for the most part, moves with that line here: a judgement.
DEFENCE_COUNTED = round(43257 / 31627, 4)
DEFENCE = 2  # its place among the functions (data/functions.csv)
CONFERENCE_AGAIN = 23  # from then on the party conference puts its question every second year
JUN, JUL, SEP, DEC, FEB = 5, 6, 8, 11, 1  # calendar months, January 0

MONTH = "mod(calendar_month + 1, 12)"
NORTH_AND_WALES = "(type_region == 2 or type_region == 9)"  # Yorkshire and The Humber, and Wales


def services(share: float, months: int | None = None, function: int | None = None) -> str:
    """What `share` more public purchases does to where the services head, for so many months or for good: to all of them, or
    to one `function` that gets the whole of it (years/2017.toml has the two vars and the rule)."""
    more = "service_bought" if function is None else f"select(coord(function) == {function}, service_bought_alone, 0.0)"
    return f"{{base}} + {share!r} * {more}" + ("" if months is None else f" * select({{age}} < {months}, 1.0, 0.0)")


def later(O, side, standing, BOUGHT_A_YEAR) -> list[dict]:
    """The questions, made with the deck's own makers."""
    def when(chance: float | str, *need: str) -> str:
        return " and ".join([f"events_month + 1 >= {FROM}", "events_mine_last == 0", *need, f"rand({{luck}}) < {chance} * (0.5 + events_quiet / {QUIET})"])

    def question(name, start, again, label, doc, options):
        return {"name": name, "state": True, "again": again, "draw": True, "label": label, "doc": doc,
                "start": start.replace("{luck}", f"events_{name}_chance"),
                "options": options}

    def small_boats(name, bloc, again, own):
        """The question on small boats as the party `bloc` is asked it: patrols, safe routes and an answer of its `own`."""
        return question(name, when(0.2, f"{MONTH} >= {JUN}", f"{MONTH} <= {SEP}"), again,
                        "Small boats",
                        "Tens of thousands of people a year cross the Channel in small boats. Those who claim asylum wait in hotels for a decision", [
            O("patrols", "Pay for more French patrols", "Public purchases are 0.06% higher for three years. Voters of 50 and over approve for a year",
              {"procurement": "round({base} * select({age} < 36, 1.0006, 1.0))",
               "government_standing": standing(12, other="select(type_age >= 3, 0.01, 0.0)")}, capital=2.0, party=1.0),
            own,
            O("routes", "Open safe routes", "5,000 refugees a year for four years. The cost is small at first and rises each year as they come. Net migration is 5,000 a year higher. Leave voters are angry and Remain voters approve",
              {"refugees_supported": "{base} + times_step(events_safe_routes / year) * select({age} < 48, 1.0, 0.0)",
               "policy_migration_factor": "{base} + select({age} < 48, 5.0 * visa_migration_scale / (year * per_step(sum(net_migration, region))), 0.0)",
               "government_standing": standing(12, leave=-0.02, remain=0.015)}, party=side(-8.0, 5.0))]) | {"side": bloc}

    return [
        # Budgets of 2021 allowed 3%, 2% and 2%; the awards were 5%, 6% and 5% to 6% (HM Treasury, Fixing the
        # foundations, 2.5): two to four points more. 4% of the game's pay bill is £9bn; the awards of 2024-25 came to
        # £9.4bn over budget. Strikes from July 2023 to February 2024 added 140,000 to the waiting list (DHSC, NHS
        # England's analysis): 1.2% of eight months of treatments, taken here as people not treated.
        # The public sector lost 1.02 million days to strikes in those eight months (ONS, F8XZ), 1.5 million a year; half as
        # many when half is paid is a judgement. What public workers think of an award is what they think of its real pay
        # (beliefs.py): brexit.py puts the awards into both.
        question("pay_claim", when(0.6, f"{MONTH} == {JUL}", "public_pay_level * events_pay_award < 1.05"), 36,
                 "Public sector pay claim",
                 "The pay review bodies have reported. Nurses, teachers and civil servants want 4% more than the budget allows. Their unions are balloting for strikes", [
            O("meet", "Pay the claim", "Public pay is 4% higher for good. No strikes",
              party=side(-6.0, 8.0)),
            O("split", "Offer half", "Public pay is 2% higher for good. Doctors strike for four months and hospitals treat 1.2% fewer patients",
              {"strike_days_target": "{base} + select({age} < 4, 750000.0, 0.0)", "treatments": "{base} * select({age} < 4, 0.988, 1.0)"}, capital=3.0, party=side(-2.0, 2.0)),
            O("refuse", "Keep to the budget", "Nothing more is spent. Strikes go on for eight months. Hospitals treat 1.2% fewer patients while they last, about 140,000 in all",
              {"treatments": "{base} * select({age} < 8, 0.988, 1.0)",
               "strike_days_target": "{base} + select({age} < 8, 1500000.0, 0.0)",
               "government_standing": standing(12, other="-0.03 * group_member[group: public_sector] - 0.005")}, party=side(4.0, -10.0))]),
        # £500m and £200m to move patients out of hospital in the winter of 2022-23; almost 10,500 people went to
        # step-down beds with the second (DHSC, rapid evaluation). Over £8bn in three years for planned care (HM
        # Treasury, Autumn Budget and Spending Review 2021). A pound more treats as many more as nhs.py has it: 1.6%
        # for 2.7% more of the health budget.
        question("nhs_winter", when(0.35, f"({MONTH} >= {DEC} or {MONTH} <= {FEB})", "waiting_list > record_waiting_list",
                                    "(events_winter_choice == 0 or events_winter_age >= 24)"), 24,
                 "NHS winter crisis",
                 "Hospitals are full. Thousands of patients are well enough to leave but have no care to go to. Ambulances queue outside", [
            O("beds", "Pay for care home beds", "Public purchases are 0.6% higher for five months. Patients leave sooner and hospitals treat 0.5% more while it lasts",
              {"procurement": "round({base} * select({age} < 5, 1.0064, 1.0))", "treatments": "{base} * select({age} < 5, 1.005, 1.0)"}, capital=2.0),
            O("planned", "A three-year plan for operations", "Public purchases are 1% higher for three years. Hospitals treat 0.9% more patients while it lasts",
              {"procurement": "round({base} * select({age} < 36, 1.0102, 1.0))", "treatments": "{base} * select({age} < 36, 1.009, 1.0)",
               "government_standing": standing(6, other="select(type_age == 4, 0.01, 0.0)")}, capital=5.0, party=side(-2.0, 5.0)),
            O("wait", "Put off planned operations", "Nothing is spent. Hospitals treat 6% fewer patients for two months. Voters of 65 and over think less of the government for six months",
              {"treatments": "{base} * select({age} < 2, 0.94, 1.0)",
               "government_standing": standing(6, other="select(type_age == 4, -0.03, 0.0)")}, party=side(2.0, -4.0))]),
        # Port Talbot: a grant of up to £500m towards £1.25bn, 8,000 jobs of which over 5,000 kept (DBT, September
        # 2023). Scunthorpe: £377m from April 2025 to January 2026 and £642m to June 2026 (NAO, March 2026). Steel exports £4.1bn
        # in 2024 (UK Steel Strategy); that one works makes a third of them is a judgement.
        question("steelworks", when("select(output_growth < 0.01, 0.04, 0.025)"), None,
                 "Steelworks to close",
                 "The owner of a large steelworks says it will close within months. It loses money every day. Up to 8,000 jobs depend on it", [
            O("grant", "Help pay for electric furnaces", "Subsidies are 0.7% higher for three years. The works stays open with 3,000 fewer jobs. Voters in Wales and Yorkshire are uneasy for a year",
              {"subsidies": "round({base} * select({age} < 36, 1.0071, 1.0))",
               "government_standing": standing(12, other=f"select({NORTH_AND_WALES}, -0.01, 0.0)")}, capital=3.0, party=side(-2.0, 1.0)),
            O("run", "Run it until a buyer comes", "The state pays its losses: subsidies are 2.2% higher for fifteen months. Voters in Wales and Yorkshire approve",
              {"subsidies": "round({base} * select({age} < 15, 1.022, 1.0))",
               "government_standing": standing(24, other=f"select({NORTH_AND_WALES}, 0.02, 0.0)")}, capital=6.0, party=side(-6.0, 8.0)),
            O("close", "Let it close", "Exports are 0.17% lower for good. Voters in Wales and Yorkshire think less of the government for two years",
              {"exports": "round({base} * 0.9983)",
               "government_standing": standing(24, other=f"select({NORTH_AND_WALES}, -0.04, 0.0)")}, party=side(2.0, -10.0))]),
        # The only firm of this kind the state has run by special administration is Bulb, an energy supplier: £1.09bn to
        # run it for thirteen months, all to be paid back (NAO, March 2023). The state may get such money back through
        # water bills (NAO, April 2025, 3.28). Bills were £440 a year and Ofwat let them rise £31 a year for five years, 35% in
        # all (the same report, 1.4). Water is 11 parts in 1,000 of consumer prices (ONS, CJVE, 2022), and a company with a quarter of the country's homes is a
        # judgement: 0.1% on prices.
        question("water_company", when(0.025), 84,
                 "A water company fails",
                 "A water company with a quarter of the country's homes cannot pay its lenders. Its pipes leak and its treatment works need rebuilding", [
            O("administer", "Run it from Whitehall for a year", "The state lends it money: public purchases are 0.4% higher for the year. Its customers pay it back over the three years after. Lenders lose part of their money. Business confidence falls for six months",
              {"procurement": "round({base} * select({age} < 12, 1.0042, select({age} < 48, 0.9987, 1.0)))",
               "business_confidence_target": "{base} - select({age} < 6, 2.0, 0.0)"}, capital=5.0, party=side(-4.0, 6.0)),
            O("customers", "Let its bills rise by a third", "Nothing is spent. Inflation is a tenth of a point higher for a year. Voters think less of the government for a year",
              {"inflation": "{base} + select({age} < 12, 0.0000833, 0.0)", "government_standing": standing(12, other="-0.01")}, party=side(1.0, -6.0))]),
        # The settlement of November 2020: £24.1bn more over four years, £16.5bn above what was planned (Prime
        # Minister's statement; HM Treasury, Spending Review 2020).
        question("defence_summit", when(0.45, f"({MONTH} == {JUN} or {MONTH} == {JUL})"), 36,
                 "Allies ask for more on defence",
                 "At this summer's NATO summit Britain's allies ask every member for more. The chiefs of staff want more for the next four years", [
            O("full", "Give the full sum", "Public purchases are 1.6% higher for four years. Voters of 50 and over approve for a year",
              {"procurement": f"round({{base}} * select({{age}} < 48, {1 + DEFENCE_MORE['full']}, 1.0))",
               "service_target": services(DEFENCE_MORE["full"], 48, DEFENCE),
               "government_standing": standing(12, other="select(type_age >= 3, 0.015, 0.0)")}, capital=2.0, party=side(8.0, -4.0)),
            O("half", "Give half", "Public purchases are 0.8% higher for four years",
              {"procurement": f"round({{base}} * select({{age}} < 48, {1 + DEFENCE_MORE['half']}, 1.0))",
               "service_target": services(DEFENCE_MORE["half"], 48, DEFENCE)}, party=side(2.0, -1.0)),
            O("plans", "Keep to the plans", "Nothing more is spent. Voters of 65 and over think less of the government for a year",
              {"government_standing": standing(12, other="select(type_age == 4, -0.02, 0.0)")}, party=side(-8.0, 2.0))]),
        # NAO, Increasing the capacity of the prison estate, December 2024: at least 3,100 released in September 2024 and
        # numbers 3% lower; 20,995 places for £9.4bn to £10.1bn, about £460,000 each; up to 421 places in police cells
        # at £688 a day, £106m a year. The line is a judgement: police cells were first used in February 2023. With
        # nothing done the game holds about 82,700 prisoners; new places or shorter sentences keep them below it.
        question("prisons_full", when(0.05, "prison_population - prison_places_open > events_prison_line"), 36,
                 "Prisons are full",
                 "Men's prisons in England have fewer than 300 places left. Courts may soon have to keep people waiting for sentence", [
            O("release", "Release some prisoners early", "About 2,500 leave weeks or months early, 3% of all prisoners. Voters of 50 and over are angry for a year",
              {"prison_population": "{base} * select({age} == 0, 0.97, 1.0)",
               "government_standing": standing(12, other="select(type_age >= 3, -0.025, 0.0)")}, party=side(-8.0, -3.0)),
            O("build", "Order 1,000 more places", "They open in two years. Public investment is 0.2% higher until then",
              {"public_investment": "round({base} * select({age} < 24, 1.0019, 1.0))",
               "prison_places_open": "{base} + events_new_cells * select({age} == 24, 1.0, 0.0)"}, capital=5.0, party=side(3.0, -1.0)),
            O("cells", "Hold prisoners in police stations", "Some 400 sleep there, guarded by officers. Police, courts and prisons work 1% worse for a year",
              {"procurement": "round({base} * select({age} < 12, 1.0004, 1.0))",
               "service_target": "select(coord(function) == 3 and {age} < 12, {base} * 0.99, {base})"}, party=-2.0)]),
        # The fee cap raised by £285, 3.1%, in 2025: about £325m a year more for universities, some £200m of it from
        # students and the rest from the state (Regulatory Policy Committee, December 2024). Fees of overseas students
        # £10.9bn in 2023-24 (Office for Students, 2025); that one in twenty goes elsewhere is a judgement. The first answer
        # raises the player's own fee cap, whose rules (policies.toml) give the money, the debt and the state's part.
        # The cap is raised by regulations both Houses pass, so that answer costs capital; to let a university close takes no act.
        question("universities", when(0.05, "tuition_fee_cap == tuition_fee_2024"), None,
                 "Universities near bankruptcy",
                 "Tuition fees have stood still for years while costs rose. Several universities say they cannot pay their staff next year", [
            O("fees", "Let fees rise by £285 a year", "Universities get about 3% more for each student, two thirds of it paid by students. Voters under 25 think less of the government for two years",
              {"government_standing": standing(24, other="select(type_age == 0, -0.03, 0.0)")}, capital=2.0, party=side(2.0, -6.0),
              raises={"tuition_fee_cap": 285}),
            O("grant", "Pay it from taxes", "Public purchases are 0.12% higher for good. Fees stay as they are",
              {"procurement": "round({base} * 1.00124)", "university_funding": "round({base} * 1.0287)"}, capital=3.0, party=side(-3.0, 3.0)),
            O("close", "Let some merge or close", "Fewer students come from abroad. Exports are 0.07% lower for good. Voters under 25 are unhappy for a year",
              {"exports": "round({base} * 0.9993)", "government_standing": standing(12, other="select(type_age == 0, -0.02, 0.0)")})]),
        # Patrols: €541m from 2023 to 2026 (UK-France declaration, March 2023), about £160m a year. Abroad: £240m paid
        # to Rwanda from 2022 to March 2024 and £28m to set it up (NAO, March 2024); no one was sent by then. Safe routes: up to
        # 20,000 Afghans, 5,000 a year here (NAO, March 2026); what each costs is the refugees policy's own figure
        # (new_policies.py). Crossings: rare before 2019, 45,755 in 2022 (Home Office).
        # Faster decisions: £200m in the three years of the settlement to clear the backlog of claims, and asylum costs at least
        # £1bn a year lower at the end of them (HM Treasury, Spending Review 2025). No Labour government has sent claimants
        # abroad: the one of July 2024 ended the scheme.
        small_boats("small_boats", 1, 30,
            O("offshore", "Send claimants abroad", "A treaty and a law to send them to another country. Public purchases are 0.06% higher for two years. The courts may stop the flights. Leave voters approve and Remain voters object",
              {"procurement": "round({base} * select({age} < 24, 1.0006, 1.0))",
               "government_standing": standing(24, leave=0.02, remain=-0.02)}, capital=10.0, party=8.0)),
        small_boats("asylum_hotels", 0, None,
            O("faster", "Decide claims faster", "More caseworkers and judges. Public purchases are 0.025% higher for three years, then 0.38% lower for good as the hotels close",
              {"procurement": "round({base} * select({age} < 36, 1.00025, 0.9962))"}, capital=5.0, stated={"budget": f"0.0038 * {BOUGHT_A_YEAR}"})),
        # Only after the government has raised fuel duty. 5p for a year: £2.4bn (OBR, March 2022, table A.1). The
        # levy on lorries suspended for a year: £145m in 2022-23 and £80m in 2023-24 (HM Treasury, Autumn Budget 2021, table 5.1).
        question("fuel_protest", when(0.1, "fuel_duty > fuel_duty_2024"), 24,
                 "Fuel protests",
                 "You raised fuel duty. Hauliers and farmers block refineries and drive slowly on the motorways. Filling stations start to run dry", [
            O("cut", "Cut fuel duty by 5p for a year", "Pump prices fall. Motorists approve while it lasts",
              {"fuel_duty_change": "{base} - round(fuel_litres * 5.0 * fuel_duty_penny * fuel_volume * select({age} < 12, 1.0, 0.0))",
               "government_standing": standing(12, other="0.02 * group_member[group: motorists]")}, party=side(4.0, 1.0)),
            O("levy", "Suspend the levy on lorries", "Subsidies are 0.9% higher for a year. The hauliers go home. Motorists stay angry for six months",
              {"subsidies": "round({base} * select({age} < 12, 1.0085, 1.0))",
               "government_standing": standing(6, other="-0.01 * group_member[group: motorists]")}, capital=3.0),
            O("hold", "Send the police to clear them", "Nothing is spent. Motorists think less of the government for a year. Business confidence falls for three months",
              {"government_standing": standing(12, other="-0.03 * group_member[group: motorists]"),
               "business_confidence_target": "{base} - select({age} < 3, 3.0, 0.0)"}, capital=5.0, party=side(-3.0, 1.0))]),
    ]
