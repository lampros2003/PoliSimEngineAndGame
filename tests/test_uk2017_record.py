"""The 2017 game with nothing done, against the United Kingdom's record of 2017 to 2019.

Two games: the bare model with no command, and the Conservative game with each question given its
first answer. Month 0 is May 2017, month 12 May 2018, month 24 May 2019. The sources are listed in
docs/S52-PLAN.md. Each band is about the size of the figure's own revisions, or of what the
government of the day changed (austerity on day-to-day spending, for the balance), not a fit.
"""

from __future__ import annotations

import re
import sys
import unittest

from tests.support import CONSERVATIVE as SCENARIO, ENDINGS_2017, MODS_2017, ROOT, UK2017, load_scenario, opened, played
from engine import Model, Simulation, load_model

sys.path.insert(0, str(ROOT / "tools" / "uk"))
from make_rules import CASH_THRESHOLDS, PRICED_THRESHOLDS  # noqa: E402

MODS = MODS_2017["conservative"]
MONTHS = 25
SEED = 2017
BN_A_YEAR = 12 / 1e11  # pence a month to £bn a year


def bare(levers: dict | None = None, at: int = 3) -> list[dict]:
    sim = Simulation(load_model(UK2017), seed=SEED)
    if levers:
        sim.commands[at] = levers
    return sim.run(MONTHS)


def first_answers() -> list[dict]:
    scenario, model = load_scenario(SCENARIO), Model(SCENARIO, mods=MODS)
    sim = opened(scenario, model)
    return [row for row, _ in played(sim, MONTHS)]


class Record(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.games = {"no command": bare(), "first answers": first_answers()}

    def each(self, key: str, real: dict[int, float], band: float, scale: float = 1.0, games=("no command", "first answers")):
        for game in games:
            for month, figure in real.items():
                with self.subTest(game=game, figure=key, month=month):
                    self.assertAlmostEqual(self.games[game][month][key] * scale, figure, delta=band)

    def test_growth(self):
        # ONS, real GDP: 1.6% in 2018 and 1.4% in 2019. It was 1.8% and 0.5%, and read 0% in May 2017.
        self.assertAlmostEqual(self.games["no command"][0]["output_growth"], 0.02, delta=0.005)
        for game, rows in self.games.items():
            for month, real in ((12, 1.6), (24, 1.4)):
                with self.subTest(game=game, month=month):
                    growth = 100.0 * (rows[month]["real_gdp"] / rows[month - 12]["real_gdp"] - 1.0)
                    self.assertAlmostEqual(growth, real, delta=0.6)

    def test_inflation(self):
        # ONS, CPI (D7G7): 2.9% in May 2017, 3.1% in November, 2.4% in May 2018 and 2.0% in May 2019.
        self.each("consumer_inflation_annual", {0: 2.9, 6: 3.1, 12: 2.4, 24: 2.0}, 0.45, 100.0)
        for rows in self.games.values():
            self.assertLess(rows[24]["consumer_inflation_annual"], rows[12]["consumer_inflation_annual"])

    def test_bank_rate(self):
        # Bank of England: 0.25%; 0.5% from November 2017; 0.75% from August 2018 (month 15). It moves a quarter
        # point at a time, so it is on the record's step or not: the second rise may come a few months away.
        self.each("bank_rate", {0: 0.25, 6: 0.5, 12: 0.5, 21: 0.75, 24: 0.75}, 0.01, 100.0)

    def test_unemployment(self):
        # ONS: 4.4%, 4.1% and 3.8%.
        self.each("unemployment_rate", {0: 4.4, 12: 4.1, 24: 3.8}, 0.45, 100.0)

    def test_trade(self):
        # ONS, the balance of trade: about -£24bn, -£22bn and -£24bn a year. It turned into a surplus.
        self.each("trade_balance", {0: -24.5, 12: -21.8, 24: -24.0}, 5.0, BN_A_YEAR)

    def test_waiting_list(self):
        # NHS England: 3.97m in June 2017, 4.28m in June 2018, 4.50m in June 2019. It fell.
        self.each("waiting_list", {0: 3.97, 12: 4.28, 24: 4.50}, 0.1, 1e-6, ("no command",))
        for rows in self.games.values():
            self.assertGreater(rows[24]["waiting_list"], rows[0]["waiting_list"] + 250000)

    def test_homes_built(self):
        # Ministry of Housing, net additional dwellings, England 2018-19 (read): 217,350 in 2016-17,
        # 222,190 in 2017-18 and 241,340 in 2018-19, each at the middle of its year. It stood at 217,350.
        self.each("homes_built", {0: 217.35, 5: 222.2, 17: 241.3}, 9.0, 1e-3, ("no command",))

    def test_strikes(self):
        # ONS, days lost in a year: 276,000 in 2017, 273,000 in 2018 and 234,000 in 2019. They rose.
        self.each("strike_days", {0: 276.0, 12: 273.0}, 15.0, 1e-3)
        self.each("strike_days", {24: 234.0}, 50.0, 1e-3)

    def test_net_migration(self):
        # ONS, mid-year estimates: 204,000, 218,000 and 228,000. It stood at 202,000.
        self.each("net_migration_annual", {0: 204.0, 12: 218.0, 24: 228.0}, 12.0, 1e-3, ("no command",))

    def test_emissions_fall(self):
        # BEIS: 470 million tonnes, 460 and 449: 2.2% and 2.4% a year.
        for game, rows in self.games.items():
            with self.subTest(game=game):
                self.assertAlmostEqual(100.0 * (rows[24]["emissions"] / rows[0]["emissions"] - 1.0), -4.5, delta=1.5)

    def test_state_pension(self):
        # DWP: 3.0% in April 2018 and 2.6% in April 2019.
        self.each("state_pension_rise", {11: 3.0, 23: 2.6}, 0.2, 100.0)

    def test_the_state_pension_rises_each_april_and_never_falls(self):
        """It rose with the trend each month and was put right each April, so its bill fell by £0.7bn a year in May."""
        for game, rows in self.games.items():
            cash = [row["state_pension_uprated"] * row["trend_index"] for row in rows]
            for month in range(1, MONTHS):
                with self.subTest(game=game, month=month):
                    rise = rows[month]["state_pension_rise"] if month % 12 == 11 else 0.0  # in April, paid from May
                    self.assertAlmostEqual(cash[month] / cash[month - 1] - 1.0, rise, delta=1e-6)
                    poorer = rows[month]["pensioner_poverty_rate"] - rows[month - 1]["pensioner_poverty_rate"]
                    self.assertLess(abs(poorer), 0.0012)


    def test_a_rivals_scandal_is_a_cause_of_approval(self):
        # Approval rose by over two points in a month and no cause said why.
        rows = self.games["first answers"]
        parts = [key for key in rows[0] if key.startswith("approval_part_")]
        for month in range(2, MONTHS):
            moved = rows[month]["own_support"] - rows[month - 1]["own_support"]
            if abs(moved) > 0.005:
                with self.subTest(month=month):
                    told = sum(rows[month][key] - rows[month - 1][key] for key in parts if key != "approval_part_services")
                    self.assertAlmostEqual(told, moved, delta=0.004)


class CouncilTaxAndDisability(unittest.TestCase):
    """Each follows its published rule, with a deal and nothing changed."""

    @classmethod
    def setUpClass(cls):
        sim = opened(load_scenario(SCENARIO), load_model(SCENARIO, MODS), SEED, ENDINGS_2017["middle"])
        cls.rows = sim.run(84)

    def test_council_tax_brings_what_the_obr_had(self):
        """Economic and fiscal outlook, March 2019: £34.2bn in 2018-19 to £41.1bn in 2023-24 (read)."""
        for year, published in enumerate((34.2, 36.3, 37.5, 38.7, 39.9, 41.1), 1):
            paid = sum(row["council_tax"] for row in self.rows[12 * year - 1:12 * year + 11]) / 1e11
            self.assertTrue(0.97 * published <= paid <= 1.03 * published, (year, paid))

    def test_disability_benefits_rise_each_april_by_september_s_prices(self):
        """DWP: 3.0% in April 2018 and 2.4% in April 2019 (read). The game's inflation is near those."""
        for month, published in ((11, 0.030), (23, 0.024)):
            before, after = (self.rows[m]["disability_cash_index"] for m in (month - 1, month))
            self.assertAlmostEqual(after / before - 1.0, published, delta=0.004)
        self.assertEqual({row["disability_cash_index"] for row in self.rows[:11]}, {1.0})

    def test_what_councils_spend_of_it_reaches_services(self):
        """A rise in council tax is spent, and buys services at the rate all public purchases do (tools/uk/later.py, `services`)."""
        for month in (11, 47, 83):
            row = self.rows[month]
            self.assertAlmostEqual(row["council_tax_services"], row["council_tax_spent"] / (row["procurement_bill"] * row["trend_index"]), delta=5e-5)
        self.assertGreater(self.rows[83]["council_tax_services"], 0.005)
        sim = opened(load_scenario(SCENARIO), load_model(SCENARIO, MODS), SEED, ENDINGS_2017["middle"] | {"council_tax_rise_later": 0.0})
        held = sim.run(84)[-1]
        self.assertGreater(self.rows[83]["service_level_overall"], held["service_level_overall"])


class Thresholds(unittest.TestCase):
    def test_the_thresholds_of_taxes_follow_consumer_prices(self):
        """Not the prices of what the country makes, which fell after no deal while shop prices rose. Those the law keeps
        still, from £50,000 up, follow none."""
        rules = (UK2017 / "households.toml").read_text(encoding="utf-8").splitlines()
        for name in sorted(PRICED_THRESHOLDS | CASH_THRESHOLDS):
            with self.subTest(threshold=name):
                used = [index for rule in rules for index in re.findall(rf"\b{name}(?:, \w+\))? \* (\w+)", rule)]
                self.assertEqual(set(used), {"consumer_price_index"} if name in PRICED_THRESHOLDS else set())
                self.assertTrue(any(re.search(rf"\b{name}\b", rule) for rule in rules if rule.startswith(("expr", "bands"))))


class Settings(unittest.TestCase):
    """A setting out of order stopped the game with an error."""

    def test_a_threshold_under_the_one_below_it_does_not_stop_the_game(self):
        for levers in ({"additional_threshold": 20000}, {"higher_threshold": 200000}, {"ni_upper_limit": 0},
                       {"class4_upper": 0}, {"carbon_price": 0}):
            with self.subTest(levers=levers):
                self.assertEqual(len(bare(levers)), MONTHS)

    def test_every_answer_states_its_risk(self):
        text = (UK2017 / "scandals.toml").read_text(encoding="utf-8")
        self.assertNotIn("more may come out in the next six months", text)
        self.assertIn("% chance that more comes out in the next six months", text)


if __name__ == "__main__":
    unittest.main()
