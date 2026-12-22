"""Stage S43.9: the world's shocks after 2019 in the 2017 game (models/uk2017/brexit, written by
tools/uk/brexit.py from tools/uk/world.py).

With the start screen's tick off (`world_shift` 0) the pandemic comes in March 2020, the gas price
jump in September 2021 and the invasion of Ukraine in February 2022, in every game. With it on, each
moves by a draw made in the game's first month, at most nine months either way, in their order;
over many games the months spread across that window. Each shock's warning is on in the three months
before it, and never after it. Answered as in history (a lockdown a little late, the job scheme in
full, the way out of lockdown in steps, arms for Ukraine, the price cap), output in 2020 falls about
as far as it did (a tenth over the year), recovers by 2022, and the job scheme holds unemployment
near 5% at its peak; without it unemployment passes 8%. Inflation reaches high single figures or
more in 2022. With the tick on the calendar and the model's state still put at most 26 questions in
a term, and no month three. Games with every question answered at random, on each side, run to the
end of 2024 (a second term) without a figure going missing, and the world's questions are put to a
government that is in office in their months.

The shocks are a skeleton, switched off: `world_events` is 0 in the model and in every 2017 scenario,
and then no shock comes. These tests turn it on for their own runs (`world_events` 1).
"""

from __future__ import annotations

import math
import random
import statistics
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "uk"))

from engine import Model, Simulation, load_scenario  # noqa: E402
import world  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
UK2017 = ROOT / "models" / "uk2017"
SIDES = ("conservative", "labour")
MODS = {side: [UK2017 / f"cabinet_{side}", UK2017 / "party", UK2017 / "brexit"] for side in SIDES}
WARNINGS = {"pandemic": "events_virus_warning", "gas": "events_gas_warning", "invasion": "events_war_warning"}
# Stage S49.10: and the deal passed with MPs promised a say on what follows, so the government is
# in office when the virus comes, as it was. With the benefit freeze in the 2017 law and every Brexit
# question given its first answer, the election of May 2019 was lost by half a point of support.
HISTORY = {"events_lockdown": 2, "events_furlough": 1, "events_way_out": 2, "events_ukraine": 1, "events_energy_bills": 1,
           "events_deal_vote": 3}
QUESTIONS = {"events_lockdown": ("pandemic", 0), "events_furlough": ("pandemic", 1), "events_way_out": ("pandemic", 11),
             "events_ukraine": ("invasion", 0), "events_energy_bills": ("invasion", 5)}
KEPT = ["step", "player_governs", "real_gdp", "unemployment_rate", "consumer_inflation_annual", "gdp", "waiting_list",
        "government_support", "energy_bills", "budget_balance", *WARNINGS.values(),
        *(f"events_{s}_month" for s in world.SHOCKS), *(f"events_{s}_age" for s in world.SHOCKS)]
SAVE_AGAIN = {"events_deal_vote", "events_crossroads", "events_deadline"}


def play(model: Model, scenario, seed: int, months: int, shift: int = 0, answers: dict | None = None) -> dict:
    """A game run `months` months: each question answered as `answers` has it, else at random."""
    rng = random.Random(seed)
    options = {d["name"]: len(d["options"]) for d in model.dilemmas}
    params = dict(scenario.params, world_shift=shift, world_events=1)
    if answers is not None:
        params["events_force_ending"] = 1
    sim = Simulation(model, seed, scenario.preset, params, scenario.levers, {})
    rows, asked = [], {}
    for _ in range(months):
        row = sim.step()
        rows.append({k: row.get(k) for k in KEPT})
        for name, n in options.items():
            if row.get(name + "_open"):
                asked.setdefault(row["step"] + 1, []).append(name)
                if answers is not None:
                    pick = answers.get(name, 1)
                else:
                    pick = rng.randint(1, n)
                sim.commands.setdefault(sim.steps_done, {})[name] = pick
    return {"rows": rows, "asked": asked}


def year(month: int) -> int:
    return 2017 + (4 + month) // 12


def yearly(rows: list[dict], key: str) -> dict[int, float]:
    out: dict[int, list[float]] = {}
    for i, r in enumerate(rows):
        out.setdefault(year(i), []).append(float(r[key]))
    return {y: statistics.mean(v) for y, v in out.items()}


class World(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.models, cls.scenarios = {}, {}
        for side in SIDES:
            path = UK2017 / "scenarios" / f"2017_{side}.toml"
            cls.scenarios[side] = load_scenario(path)
            cls.models[side] = Model(path, mods=MODS[side])
        con = ("conservative",)
        cls.history = play(cls.models[con[0]], cls.scenarios[con[0]], 7, 84, answers=HISTORY)
        cls.unhelped = play(cls.models[con[0]], cls.scenarios[con[0]], 7, 48, answers=dict(HISTORY, events_furlough=3))
        # Random answers to the end of 2024, the tick off and on.
        cls.random = {side: [play(cls.models[side], cls.scenarios[side], seed, 92, shift=seed % 2) for seed in (2000, 2001)]
                      for side in SIDES}
        cls.shifted = {side: [play(cls.models[side], cls.scenarios[side], seed, 60, shift=1) for seed in range(2100, 2106)]
                       for side in SIDES}

    def months(self, side: str, seed: int, shift: int, events: int | None = 1, scenario=None) -> dict[str, int]:
        """The months the shocks come in, drawn in the game's first month; `events` None leaves the
        switch as the scenario has it."""
        scenario = scenario or self.scenarios[side]
        params = dict(scenario.params, world_shift=shift)
        if events is not None:
            params["world_events"] = events
        sim = Simulation(self.models[side], seed, scenario.preset, params, scenario.levers, {})
        sim.step()
        row = sim.step()
        return {s: int(row[f"events_{s}_month"]) for s in world.SHOCKS}

    # ------------------------------------------------------------------ when

    def test_each_shock_comes_in_its_month_with_the_tick_off(self):
        for side in SIDES:
            for seed in (1, 2, 3):
                self.assertEqual(self.months(side, seed, 0), world.SHOCKS, (side, seed))

    def test_with_the_world_events_off_no_shock_comes(self):
        for shift in (0, 1):
            self.assertTrue(all(m >= world.NEVER for m in self.months("conservative", 5, shift, events=0).values()))

    def test_the_switch_is_off_in_every_2017_scenario(self):
        self.assertEqual(self.models["conservative"].symbols["world_events"].spec["value"], 0)
        for path in sorted((UK2017 / "scenarios").glob("*.toml")):
            if path.stem == "base":
                continue
            scenario = load_scenario(path)
            with self.subTest(scenario=path.stem):
                self.assertNotIn("world_events", scenario.params)
                side = "labour" if "labour" in path.stem else "conservative"
                self.assertTrue(all(m >= world.NEVER for m in self.months(side, 5, 1, None, scenario).values()))

    def test_with_the_tick_on_each_shock_moves_within_nine_months_in_order(self):
        seen = {s: set() for s in world.SHOCKS}
        for seed in range(60):
            got = self.months("conservative", seed, 1)
            for s, m in got.items():
                self.assertLessEqual(abs(m - world.SHOCKS[s]), world.SHIFT_MOST, (seed, got))
                seen[s].add(m)
            self.assertLess(got["pandemic"], got["gas"], got)
            self.assertLess(got["gas"], got["invasion"], got)
        for s, months in seen.items():
            self.assertGreaterEqual(len(months), 8, (s, sorted(months)))  # the draws spread

    def test_each_warning_comes_before_its_shock_and_never_after(self):
        games = [g for side in SIDES for g in self.random[side] + self.shifted[side]] + [self.history]
        for game in games:
            rows = game["rows"]
            for shock, warning in WARNINGS.items():
                at = int(rows[-1][f"events_{shock}_month"])
                on = [i for i, r in enumerate(rows) if r[warning]]
                if at >= len(rows):
                    continue
                with self.subTest(shock=shock, at=at):
                    self.assertEqual(on, list(range(at - world.WARN[shock], at)))

    def test_the_questions_come_in_their_months_to_a_government_in_office(self):
        for side in SIDES:
            for game in self.random[side] + self.shifted[side]:
                rows = game["rows"]
                for name, (shock, after) in QUESTIONS.items():
                    at = int(rows[-1][f"events_{shock}_month"]) + after
                    months = [m for m, names in game["asked"].items() if name in names]
                    with self.subTest(side=side, question=name, at=at):
                        self.assertLessEqual(len(months), 1, months)
                        self.assertTrue(all(at <= m <= at + 2 for m in months), months)
                        if at + 2 < len(rows) and all(rows[m - 1]["player_governs"] for m in range(at, at + 3)):
                            self.assertEqual(len(months), 1, (at, game["asked"]))

    # ------------------------------------------------------------------ what they do, answered as in history

    def test_output_falls_about_a_tenth_in_2020_and_recovers_by_2022(self):
        gdp = yearly(self.history["rows"], "real_gdp")
        fall = gdp[2020] / gdp[2019] - 1.0
        self.assertTrue(-0.13 <= fall <= -0.07, fall)  # history: about −10%
        self.assertTrue(-0.015 <= gdp[2022] / gdp[2019] - 1.0 <= 0.04, gdp[2022] / gdp[2019] - 1.0)
        monthly = [r["real_gdp"] for r in self.history["rows"]]
        self.assertLess(min(monthly[34:40]) / monthly[33], 0.85)  # the spring's fall, about a fifth

    def test_the_job_scheme_holds_unemployment_near_five_percent(self):
        helped = max(r["unemployment_rate"] for r in self.history["rows"][34:48])
        unhelped = max(r["unemployment_rate"] for r in self.unhelped["rows"][34:48])
        self.assertLess(helped, 0.06, helped)  # history: a peak of 5.2%
        self.assertGreater(unhelped, 0.08, unhelped)
        self.assertIn("events_furlough", self.unhelped["asked"].get(35, []))

    def test_inflation_reaches_high_single_figures_in_2022(self):
        cpi = [r["consumer_inflation_annual"] for i, r in enumerate(self.history["rows"]) if year(i) == 2022]
        self.assertGreaterEqual(max(cpi), 0.09, cpi)  # history: 11.1% in October 2022
        before = [r["consumer_inflation_annual"] for i, r in enumerate(self.history["rows"]) if year(i) == 2019]
        self.assertLess(max(before), 0.04, before)

    # ------------------------------------------------------------------ the pace and no dead end

    def test_with_the_tick_on_the_pace_holds(self):
        for side in SIDES:
            for game in self.shifted[side]:
                names = [n for m in sorted(game["asked"]) for n in game["asked"][m]]
                put = [n for i, n in enumerate(names) if not n.startswith("scandal_") and not (n in SAVE_AGAIN and n in names[:i])]
                self.assertLessEqual(len(put), 26, (side, names))
                counts = [len(game["asked"].get(m, [])) for m in range(1, 61)]
                self.assertLess(max(counts), 3, (side, counts))

    def test_games_run_to_the_end_of_2024_without_a_figure_missing(self):
        for side in SIDES:
            for game in self.random[side]:
                rows = game["rows"]
                self.assertEqual(len(rows), 92)
                for key in ("real_gdp", "unemployment_rate", "consumer_inflation_annual", "government_support", "energy_bills", "budget_balance"):
                    values = [r[key] for r in rows]
                    self.assertTrue(all(v is not None and math.isfinite(float(v)) for v in values), (side, key))
                self.assertGreater(rows[-1]["real_gdp"], 0.0)


if __name__ == "__main__":
    unittest.main()
