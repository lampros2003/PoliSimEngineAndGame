"""Brexit's economics in the 2017 game (models/uk2017/brexit, written by tools/uk/brexit.py).

Each ending is forced on the Conservative game (`events_force_ending`, `events_force_place`) with no
question answered, and run fifteen years against the same game in which Brexit is stopped at exit
day. The tests hold that each ending's effect on GDP, consumer prices, business investment, exports
and imports has the right sign and sits in the range the sources give, five years on (months 48 to
59) and fifteen years on (months 168 to 179); that a harder ending costs more; and that the figures
a Brexit question's sheet states ("GDP in the end", "Prices in the end") are what the model then
does, within half a point. The sources are in docs/S43-PLAN.md, "S43.6, as built".
"""

from __future__ import annotations

import unittest

from tests.support import CONSERVATIVE as SCENARIO, MODS_2017
from engine import Model, Simulation, load_scenario, run_side_by_side
from brexit import ECONOMY, QUESTIONS

MODS = MODS_2017["conservative"]
MONTHS = 180
SEED = 7
# The endings forced: (events_force_ending, events_force_place). 1 leaves with a deal at the place,
# 2 with no deal, 4 stops Brexit at exit day.
ENDINGS = {"stay": (4, -1.0), "close": (1, 0.0), "middle": (1, 2.0), "trade_deal": (1, 4.0), "no_deal": (2, -1.0)}
PLACES = {"close": 0, "middle": 2, "trade_deal": 4}
KEPT = ["real_gdp", "consumer_price_index", "business_investment", "exports", "imports"]
FIVE_YEARS = 48
FIFTEEN_YEARS = 168

# The ranges each ending's effect against staying in must sit in, in per cent (low, high), and the
# sources they come from (docs/S43-PLAN.md): HM Government's analysis of November 2018 (GDP 15 years
# on: EEA arrangement −1.4%, the White Paper −3.9%, a free trade deal −4.9% to −6.7%, no deal −7.7%
# to −9.3%); NIESR (2018: a deal −3.9%, no deal −5.5% by 2030); Bloom et al. (2019: investment about
# 11% lower three years after the referendum); the OBR's no-deal scenario (July 2019: GDP about 2%
# lower by 2020-21); the Bank of England's scenarios of November 2018 (inflation up to 4.25% to 6.5%).
FIFTEEN = {
    "close": {"real_gdp": (-1.5, -0.2)},
    "middle": {"real_gdp": (-4.5, -2.0)},
    "trade_deal": {"real_gdp": (-7.0, -4.0)},
    "no_deal": {"real_gdp": (-9.5, -5.0), "business_investment": (-20.0, -8.0), "consumer_price_index": (2.0, 8.0)},
}
FIVE = {
    "no_deal": {"real_gdp": (-3.0, -0.3), "business_investment": (-12.0, -3.0), "exports": (-15.0, -5.0),
                "consumer_price_index": (1.5, 5.0)},
}
for ending in ("close", "middle", "trade_deal"):
    FIVE[ending] = {"real_gdp": (-1.0, 1.0)}


def play(model: Model, force: tuple[int, float]) -> list[dict]:
    scenario = load_scenario(SCENARIO)
    params = dict(scenario.params)
    params.update({"events_force_ending": force[0], "events_force_place": force[1]})
    sim = Simulation(model, SEED, scenario.preset, params, scenario.levers, {})
    return sim.run(MONTHS)


def effect(rows: list[dict], stay: list[dict], name: str, first: int) -> float:
    """The effect on `name` against staying in, in per cent: a year's sum of a flow, or a level at its end."""
    if name == "consumer_price_index":
        return 100.0 * (rows[first + 11][name] / stay[first + 11][name] - 1.0)
    return 100.0 * (sum(r[name] for r in rows[first:first + 12]) / sum(r[name] for r in stay[first:first + 12]) - 1.0)


class Endings(unittest.TestCase):
    rows: dict[str, list[dict]] = {}

    @classmethod
    def setUpClass(cls):
        cls.rows = dict(zip(ENDINGS, run_side_by_side(SCENARIO, ENDINGS.values(), play, mods=MODS)))

    def test_each_ending_lowers_output_and_trade_and_raises_prices_in_the_end(self):
        stay = self.rows["stay"]
        for ending in ("close", "middle", "trade_deal", "no_deal"):
            for name in KEPT:
                d = effect(self.rows[ending], stay, name, FIFTEEN_YEARS)
                if name == "consumer_price_index":
                    self.assertGreater(d, 0.0, f"{ending} {name}")
                else:
                    self.assertLess(d, 0.0, f"{ending} {name}")

    def test_the_effects_sit_in_the_sources_ranges(self):
        stay = self.rows["stay"]
        for first, ranges in ((FIVE_YEARS, FIVE), (FIFTEEN_YEARS, FIFTEEN)):
            for ending, bounds in ranges.items():
                for name, (low, high) in bounds.items():
                    d = effect(self.rows[ending], stay, name, first)
                    self.assertTrue(low <= d <= high, f"{ending} {name} after {first} months: {d:+.2f}% not in {low} to {high}")

    def test_house_prices_fall_after_no_deal_as_the_obr_has_it(self):
        # The OBR's stress test (Fiscal risks report, July 2019, paragraph 10.15): almost 10% down from the start
        # of 2019 to mid-2021, about 14% below its forecast with a deal, and almost 13% below by early 2024. The
        # Bank of England's worst cases (November 2018) are 14% and 30%.
        none, deal = (self.rows[e] for e in ("no_deal", "middle"))
        start, mid_2021 = 20, 49
        fall = 100.0 * (none[mid_2021]["house_prices"] / none[start]["house_prices"] - 1.0)
        self.assertTrue(-14.0 <= fall <= -6.0, fall)
        for month in (mid_2021, 60, 72):
            below = 100.0 * (none[month]["house_prices"] / deal[month]["house_prices"] - 1.0)
            self.assertTrue(-18.0 <= below <= -10.0, (month, below))
        self.assertGreater(deal[mid_2021]["house_prices"], deal[start]["house_prices"])

    def test_a_harder_ending_costs_more(self):
        stay = self.rows["stay"]
        gdp = [effect(self.rows[e], stay, "real_gdp", FIFTEEN_YEARS) for e in ("close", "middle", "trade_deal", "no_deal")]
        prices = [effect(self.rows[e], stay, "consumer_price_index", FIFTEEN_YEARS) for e in ("close", "middle", "trade_deal", "no_deal")]
        self.assertEqual(gdp, sorted(gdp, reverse=True), gdp)
        self.assertEqual(prices, sorted(prices), prices)

    def test_the_sheets_figures_are_what_the_model_does(self):
        stay = self.rows["stay"]
        kinds = {"gdp": "real_gdp", "prices": "consumer_price_index"}
        # Signing the final text leaves the deal where it stands; leaving with no deal at the crossroads.
        sign = 1 + [o["name"] for o in next(q for q in QUESTIONS if q["name"] == "final_text")["options"]].index("sign")
        leave = 1 + [o["name"] for o in next(q for q in QUESTIONS if q["name"] == "crossroads")["options"]].index("no_deal")
        for kind, name in kinds.items():
            for ending, place in PLACES.items():
                stated = self.rows[ending][12][f"events_final_text_{kind}_{sign}"]
                self.assertAlmostEqual(stated, ECONOMY[kind]["deal"][place], places=6, msg=f"{ending} {kind}")
                done = effect(self.rows[ending], stay, name, FIFTEEN_YEARS) / 100.0
                self.assertAlmostEqual(stated, done, delta=0.005, msg=f"{ending} {kind}: the sheet {stated:+.3f}, the model {done:+.3f}")
            stated = self.rows["no_deal"][12][f"events_crossroads_{kind}_{leave}"]
            done = effect(self.rows["no_deal"], stay, name, FIFTEEN_YEARS) / 100.0
            self.assertAlmostEqual(stated, done, delta=0.005, msg=f"no deal {kind}: the sheet {stated:+.3f}, the model {done:+.3f}")


if __name__ == "__main__":
    unittest.main()
