"""Plain numbers (stage S23, docs/MODDING.md): a value in no unit ("1") is shown as a percentage
(a share or a rate) unless the model marks it `plain` (an index, a score, hours of congestion).
The game client used to guess from a statistic's first value; the model now says which, and
these tests hold every model the client can open to it: no statistic the model leaves a share
may run outside what a share or a rate can be, and `plain` is refused where it means nothing.
"""

from __future__ import annotations

import sys
import tempfile
import tomllib
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from engine import ModelError, Simulation, from_scenario, load_model, load_scenario  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]

# What a share or a rate, stored as a fraction, can be: a fall of the whole at worst, and at
# most twice the whole (debt as a share of output is near one; nothing shown as a percentage
# runs above two). A plain number below this, an index that starts at 1, is not caught here:
# that is for whoever marks the model.
SHARE_LOW, SHARE_HIGH = -1.0, 2.0

# Each scenario the client lists, and how many months of it to run.
SCENARIOS = [("models/uk/scenarios/2025.toml", 36), ("models/valmora/scenarios/term.toml", 24),
             ("models/valmora/scenarios/dock_strike.toml", 12), ("models/valmora/scenarios/year_on_year.toml", 24)]


def statistics(model):
    """Every value a screen can show as a percentage: a national real var or state in the unit
    "1" (levers keep the scale they are set on; per-record and dimensioned values are shown
    only as shares in this game's breakdowns)."""
    return {name: s for name, s in model.symbols.items()
            if s.kind in ("var", "state") and s.type == "real" and s.unit == "1" and not s.entity and not s.dims}


class EveryShareIsAShare(unittest.TestCase):
    def test_no_value_left_a_share_leaves_the_range_of_a_share(self):
        for path, months in SCENARIOS:
            with self.subTest(scenario=path):
                scenario = load_scenario(ROOT / path)
                shown = statistics(scenario.model)
                rows = from_scenario(scenario).run(months)
                for name, symbol in shown.items():
                    if symbol.spec.get("plain", False):
                        continue
                    for row in rows:
                        value = row.get(name)
                        if isinstance(value, (int, float)) and not SHARE_LOW <= value <= SHARE_HIGH:
                            self.fail(f"{path}: {name} ({symbol.spec.get('label', 'no label')}) is {value:g} in month "
                                      f"{row['step']}, which no share or rate can be: mark it `plain = true` (or with "
                                      f"what it is measured in) in the model if it is a number of its own")

    def test_the_uk_marks_its_plain_numbers(self):
        model = load_scenario(ROOT / "models/uk/scenarios/2025.toml").model
        shown = statistics(model)
        for name, measure in [("business_confidence", "points"), ("productivity", True), ("congestion", "hours"),
                              ("air_pollution", "micrograms a cubic metre"), ("price_index", True),
                              ("stance_state", True)]:
            self.assertEqual(shown[name].spec.get("plain"), measure, name)
        for name in ["unemployment_rate", "debt_to_gdp", "government_support", "service_level_overall"]:
            self.assertNotIn("plain", shown[name].spec, f"{name} is a share")

    def test_no_lever_or_param_shown_left_a_share_leaves_the_range_of_a_share(self):
        """Stage S28: a lever or a param in no unit is shown as a percentage too (a trace shows a
        lever that moved; a param a modeller names with a label is one the player may be shown),
        so one whose value, as set or as the game runs, is outside what a share can be must be
        marked `plain`. A dilemma's answer and a policy shown in its own form (`levels`, `unit`)
        are not shown so."""
        for path, months in SCENARIOS:
            with self.subTest(scenario=path):
                scenario = load_scenario(ROOT / path)
                model = scenario.model
                play = tomllib.loads((ROOT / path).read_text(encoding="utf-8")).get("play", {})
                own_forms = {lever for policy in play.get("policies", []) if "levels" in policy or "unit" in policy
                             for lever in policy.get("levers", [])}
                shown = {name: s for name, s in model.symbols.items()
                         if s.kind in ("lever", "param") and s.type == "real" and s.unit == "1" and not s.entity
                         and not s.dims and "dilemma" not in s.spec and name not in own_forms
                         and (s.kind == "lever" or "label" in s.spec)}
                rows = from_scenario(scenario).run(months)
                for name, symbol in shown.items():
                    if symbol.spec.get("plain", False):
                        continue
                    values = [symbol.spec.get("value", symbol.spec.get("default"))] + [row.get(name) for row in rows]
                    for value in values:
                        if isinstance(value, (int, float)) and not SHARE_LOW <= value <= SHARE_HIGH:
                            self.fail(f"{path}: the {symbol.kind} {name} ({symbol.spec.get('label', 'no label')}) is "
                                      f"{value:g}, which no share or rate can be: mark it `plain = true` in the model")

    def test_the_uk_marks_its_capital_plain(self):
        """Stage S28: what bills spent (a lever the engine sets) and the capital's params are
        numbers of capital, not shares: a trace read "0.0% → 3,160.0%"."""
        model = load_scenario(ROOT / "models/uk/scenarios/2025.toml").model
        for name in ["political_capital", "capital_earned", "capital_spent", "capital_bill", "capital_swing",
                     "capital_monthly", "capital_from_support", "capital_new_parliament", "capital_most"]:
            self.assertIs(model.symbols[name].spec.get("plain"), True, name)

    def test_a_dilemmas_carrier_and_a_lag_are_plain_as_their_value_is(self):
        model = load_scenario(ROOT / "models/uk/scenarios/2025.toml").model
        self.assertIs(model.symbols["policy_migration_factor_before_small_boats"].spec.get("plain"), True)


LAGS = tomllib.loads((ROOT / "conformance" / "lag_cases.toml").read_text(encoding="utf-8"))


def write(folder: Path, add: str) -> Path:
    (folder / "model.toml").write_text(LAGS["base"] + "\n" + add + "\n", encoding="utf-8", newline="\n")
    return folder


class TheKey(unittest.TestCase):
    def test_plain_is_read_and_passed_on_to_a_lag(self):
        add = ('[var.index]\ntype = "real"\nunit = "1"\nplain = "points"\nphase = "two"\nexpr = "100.0 + count"\n'
               '[lag.index_before]\nof = "index"\nsteps = 1\ninitial = 100.0')
        with tempfile.TemporaryDirectory() as folder:
            model = load_model(write(Path(folder), add))
            sim = Simulation(model)
            self.assertEqual([sim.step()["index"] for _ in range(2)], [101.0, 102.0])
        self.assertEqual(model.symbols["index"].spec["plain"], "points")
        self.assertEqual(model.symbols["index_before"].spec["plain"], "points")
        self.assertEqual(model.symbols["index_before__1"].spec["plain"], "points")

    def test_plain_is_read_on_a_lever_and_a_param(self):
        """Stage S28: a lever and a param may be plain numbers too, and the catalogue says so."""
        add = ('[lever.dial]\ntype = "real"\nunit = "1"\nplain = true\ndefault = 3.0\n'
               '[param.score]\ntype = "real"\nunit = "1"\nplain = "points"\nvalue = 40.0')
        with tempfile.TemporaryDirectory() as folder:
            model = load_model(write(Path(folder), add))
        self.assertIs(model.symbols["dial"].spec["plain"], True)
        self.assertEqual(model.symbols["score"].spec["plain"], "points")

    def test_plain_is_refused_where_it_means_nothing(self):
        for add in ['[lever.whole]\ntype = "int"\nunit = "1"\nplain = true\ndefault = 1',
                    '[param.price]\ntype = "money"\nunit = "GBP/month"\nplain = true\nvalue = 1.0',
                    '[var.money_now]\ntype = "real"\nunit = "GBP"\nplain = true\nphase = "two"\nexpr = "0.0"',
                    '[var.counted]\ntype = "int"\nunit = "1"\nplain = true\nphase = "two"\nexpr = "count"',
                    '[var.unsaid]\ntype = "real"\nunit = "1"\nplain = ""\nphase = "two"\nexpr = "1.0"',
                    '[var.number]\ntype = "real"\nunit = "1"\nplain = 3\nphase = "two"\nexpr = "1.0"']:
            with self.subTest(add=add.split("\n")[0]), tempfile.TemporaryDirectory() as folder:
                with self.assertRaises(ModelError):
                    load_model(write(Path(folder), add))


if __name__ == "__main__":
    unittest.main()
