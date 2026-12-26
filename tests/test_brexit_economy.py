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
from pathlib import Path

from tests.support import CONSERVATIVE, ENDINGS_2017, MODS_2017, SIDES_2017, load_scenario, opened, played
from engine import Model, run_side_by_side
from brexit import ECONOMY, QUESTIONS

MONTHS = 180
SEED = 7
HARDER = ("close", "middle", "trade_deal", "no_deal")  # the endings, each harder than the one before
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
for ending in PLACES:
    FIVE[ending] = {"real_gdp": (-1.0, 1.0)}

# The OBR's no-deal stress test (Fiscal risks report, July 2019, tables 10.7 and 10.12): what no deal does to
# borrowing and receipts against its forecast with a deal, in £bn a year for 2020-21 to 2023-24. It leaves at the end
# of October 2019, so its first of these years begins five months after exit. Its figures have the same payments to the EU
# on both paths, or other spending in their place (table 10.9). So has the game to the end of 2020, and nearly so after,
# so everything is counted here.
OBR_BORROWING = (30.1, 33.8, 32.0, 23.8)
OBR_TARIFFS = (6.3, 9.8, 9.9, 9.9)  # customs duties, none of them with a deal
OBR_PAY_TAXES = (-14.1, -17.6, -18.2, -16.7)  # income tax and National Insurance
OBR_CAPITAL_TAXES = (-9.3, -11.1, -10.1, -9.2)  # on property sales, capital gains and estates
CAPITAL_TAXES = ("policy_stamp_duties", "cgt_change", "inheritance_tax_change")
EXIT_MONTH = 22


def play(model: Model, ending: str, seed: int = SEED, months: int = MONTHS, path: Path = CONSERVATIVE) -> list[dict]:
    return opened(load_scenario(path), model, seed, ENDINGS_2017[ending]).run(months)


def effect(rows: list[dict], stay: list[dict], name: str, first: int) -> float:
    """The effect on `name` against staying in, in per cent: a year's sum of a flow, or a level at its end."""
    if name == "consumer_price_index":
        return 100.0 * (rows[first + 11][name] / stay[first + 11][name] - 1.0)
    return 100.0 * (sum(r[name] for r in rows[first:first + 12]) / sum(r[name] for r in stay[first:first + 12]) - 1.0)


class Endings(unittest.TestCase):
    rows: dict[str, list[dict]] = {}

    @classmethod
    def setUpClass(cls):
        cls.rows = dict(zip(ENDINGS_2017, run_side_by_side(CONSERVATIVE, ENDINGS_2017, play, mods=MODS_2017["conservative"])))

    def test_each_ending_lowers_output_and_trade_and_raises_prices_in_the_end(self):
        stay = self.rows["stay"]
        for ending in HARDER:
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
        gdp = [effect(self.rows[e], stay, "real_gdp", FIFTEEN_YEARS) for e in HARDER]
        prices = [effect(self.rows[e], stay, "consumer_price_index", FIFTEEN_YEARS) for e in HARDER]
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


class NoDealFinances(unittest.TestCase):
    """What no deal does to the public finances, against each deal, on both sides and over seeds."""

    @classmethod
    def setUpClass(cls):
        cls.games = {}
        for side, path in SIDES_2017.items():
            items = [(e, seed) for seed, e in enumerate(("no_deal", *PLACES))]
            none, *deals = run_side_by_side(path, items, lambda m, i: play(m, *i, EXIT_MONTH + 53, path), mods=MODS_2017[side])
            cls.games.update({(side, place): (none, deal) for place, deal in zip(PLACES, deals)})

    def gaps(self, *names: str) -> dict[tuple, list[float]]:
        """For each side and deal, what no deal adds to these flows in each of the OBR's four years, in £bn."""
        years = [range(first, first + 12) for first in range(EXIT_MONTH + 5, EXIT_MONTH + 53, 12)]
        return {game: [sum(none[m][n] - deal[m][n] for m in year for n in names) / 1e11 for year in years]
                for game, (none, deal) in self.games.items()}

    def test_borrowing_is_near_the_obrs(self):
        """All the game counts, the tariffs and the payments to the EU too."""
        obr = sum(OBR_BORROWING) / 4
        for game, balance in self.gaps("budget_balance").items():
            more = [-x for x in balance]
            self.assertTrue(0.7 * obr <= sum(more) / 4 <= 1.3 * obr, (game, more))
            for year, published in zip(more, OBR_BORROWING):
                self.assertTrue(published - 10.0 <= year <= published + 10.0, (game, more))

    def test_the_payments_go_on_what_was_promised(self):
        """None is saved to the end of 2020, as in the OBR's table 10.9; then the promises run out, and no deal saves about
        what a deal does once its settlement is paid."""
        for game, (none, deal) in self.games.items():
            for row in none[EXIT_MONTH:44]:
                self.assertEqual(row["events_promises_due"], row["events_payments_saved"], game)
            self.assertFalse(any(row["events_promises"] for row in deal), game)
            self.assertFalse(any(row["events_promises"] for row in none[:EXIT_MONTH + 1]), game)
            self.assertTrue(0 < none[-1]["events_promises"] < 0.4 * none[-1]["events_payments_saved"], game)
            # The month the country leaves is not a good one for the finances: no more than the first tariffs are gained.
            better = 12 * (none[EXIT_MONTH + 1]["budget_balance"] - none[EXIT_MONTH]["budget_balance"]) / 1e11
            self.assertLess(better, 3.0, game)
        for (_, place), gap in self.gaps("transfers_abroad", "events_promises").items():
            if place != "close":  # which goes on paying in the single market
                self.assertTrue(all(-2.0 <= year <= 3.5 for year in gap), (place, gap))

    def test_jobs_and_pay_fall_as_the_obr_has_it(self):
        """The OBR has 0.4 million fewer in work of 32.7 million at most, unemployment at just over 5%, earnings 1.6% to 2.2%
        and output per hour 1.8% to 2.2% lower in 2020 and 2021 (tables 10.2 and 10.4)."""
        for game, (none, deal) in self.games.items():
            def lower(name, first):
                return 100.0 * (1.0 - sum(r[name] for r in none[first:first + 12]) / sum(r[name] for r in deal[first:first + 12]))
            self.assertTrue(0.7 <= max(lower("employment", m) for m in (24, 36, 48)) <= 2.2, game)
            self.assertTrue(0.045 <= max(row["unemployment_rate"] for row in none[EXIT_MONTH:]) <= 0.06, game)
            for first in (27, 39):
                self.assertTrue(1.0 <= lower("private_pay_per_worker", first) <= 3.5, (game, first))
            self.assertTrue(1.2 <= lower("output_per_hour", 36) <= 3.0, game)

    def test_tariffs_are_paid_after_no_deal_alone(self):
        for game, paid in self.gaps("customs_duties").items():
            for year, published in zip(paid, OBR_TARIFFS):
                self.assertTrue(0.85 * published <= year <= 1.15 * published, (game, paid))
        for game, (none, deal) in self.games.items():
            self.assertFalse(any(row["customs_duties"] for row in deal), game)
            self.assertFalse(any(row["customs_duties"] for row in none[:EXIT_MONTH + 1]), game)

    def test_the_forced_no_deal_is_the_one_a_player_gets(self):
        """A player who puts off every vote and chooses no deal, and a game whose answers pass a deal and are then made to
        leave with none: the same barriers and house prices, and about the same jobs, month by month from exit."""
        talks_fail = {"events_deal_vote": 4, "events_deadline": 4, "events_crossroads": 4}

        def leave(model, item):
            path, forced, seed = item
            answers = {"events_repair_talks": 3} | ({} if forced else talks_fail)
            sim = opened(load_scenario(path), model, seed, (ENDINGS_2017["no_deal"] if forced else {}) | {"side_swing": -0.4 if path == CONSERVATIVE else 0.4})
            rows = [row for row, _ in played(sim, EXIT_MONTH + 51, lambda row, name, n: answers.get(name, 1))]
            left = next(m for m, row in enumerate(rows) if row["events_brexit_stage"] == 2)
            return max(row["events_talks_stage"] for row in rows), rows[left:left + 49]
        for side, path in SIDES_2017.items():
            seeds = (1, 2, 3)
            ends = run_side_by_side(path, [(path, forced, seed) for forced in (False, True) for seed in seeds], leave, mods=MODS_2017[side])
            for (stage, chosen), (passed, forced) in zip(ends[:3], ends[3:]):
                with self.subTest(side=side):
                    self.assertLess(stage, 6)  # no deal passed
                    self.assertEqual(passed, 6)
                    for a, b in zip(chosen, forced):
                        self.assertEqual((a["events_deal_place"], a["events_barrier"]), (b["events_deal_place"], b["events_barrier"]))
                        self.assertAlmostEqual(a["events_house_fall"], b["events_house_fall"], delta=1e-9)
                        self.assertAlmostEqual(a["unemployment_rate"], b["unemployment_rate"], delta=0.012)
                    self.assertAlmostEqual(forced[-1]["events_barrier"], 0.10, delta=1e-9)

    def test_a_basic_deal_ends_the_tariffs_on_goods_from_the_eu(self):
        put_off = {"events_deal_vote": 4, "events_deadline": 4}

        def after(model, answer):
            sim = opened(load_scenario(CONSERVATIVE), model, SEED, ENDINGS_2017["no_deal"] | {"side_swing": -0.4})
            return [row for row, _ in played(sim, EXIT_MONTH + 30, lambda row, name, n: ({"events_repair_talks": answer} | put_off).get(name, 1))][-1]
        basic, world = run_side_by_side(CONSERVATIVE, (1, 3), after, mods=MODS_2017["conservative"])
        self.assertTrue(0.25 <= basic["customs_duties"] / world["customs_duties"] <= 0.45, (basic["customs_duties"], world["customs_duties"]))

    def test_the_taxes_fall_as_the_obr_has_it(self):
        capital = self.gaps(*CAPITAL_TAXES)
        # The game's income tax holds the taxes on capital gains and estates; the OBR's does not.
        gains = self.gaps("cgt_change", "inheritance_tax_change")
        pay = {game: [a - b for a, b in zip(both, gains[game])]
               for game, both in self.gaps("income_tax", "national_insurance").items()}
        for name, games, obr in (("pay", pay, OBR_PAY_TAXES), ("capital", capital, OBR_CAPITAL_TAXES)):
            for game, lost in games.items():
                for low, year, published in zip((0.5, 0.5, 0.5, 0.5), lost, obr):
                    self.assertTrue(1.5 * published <= year <= low * published, (name, game, lost))


if __name__ == "__main__":
    unittest.main()
