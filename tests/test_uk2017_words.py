"""The figures written in the words of the 2017 game's questions.

A sum in pounds drifts: budgets grow, and the player moves them. The question's sheet works out what each answer does to
the Budget balance at its date, so the words give shares ("Public purchases are 1% higher") and no sums. The few sums
left are names of real offers, and each is held here to what the answer costs at the first and the last date it is asked.
"""

from __future__ import annotations

import re
import tomllib
import unittest

from tests.support import CONSERVATIVE, MODS_2017, SIDES_2017, played
from tests.test_uk2017_later import BILLION, put, start
from brexit import MONEY_BILL, OFF, QUESTIONS
from later import PAY_AWARDS
from world import PAYMENT
from engine import load_model, run_side_by_side

SUM = re.compile(r"£\d[\d,.]*\d?(?:bn|m)?")
SEEDS = (1, 2, 3)

# Sums an answer costs: {(question, answer, sum): (line, months, £bn, the first and the last month it is asked)}, months
# from May 2017 (0). The vote on the deal came from December 2018 to November 2019 in 80 games of both sides.
SUPPLY, VOTE = (1,), (19, 30)
COSTS = {
    ("events_supply_dup", 1, "£1bn"): ("subsidies", 24, 1.0, SUPPLY),
    ("events_supply_dup", 2, "£0.5bn"): ("subsidies", 24, 0.5, SUPPLY),
    ("events_supply_partners", 1, "£1bn"): ("subsidies", 24, 1.0, SUPPLY),
    ("events_deal_vote", 2, "£1bn"): ("subsidies", 24, 1.0, VOTE),
}
# Sums that are no cost of an answer to the state. The question itself is answer 0.
OTHERS = {
    ("events_money_border", 0, "£35bn"), ("events_money_border", 0, "£39bn"),  # what the EU asks for
    ("events_furlough", 1, "£2,500"),  # the scheme's limit for one worker
    ("events_energy_bills", 2, "£400"),  # what one household gets
    ("events_universities", 1, "£285"),  # what one student pays more
}

LINES = {"Public purchases": "procurement", "Subsidies": "subsidies", "Public investment": "public_investment",
         "Benefits": "benefits", "Public pay": "public_pay", "Exports": "exports"}
SHARE = re.compile(rf"({'|'.join(LINES)}) (?:are|is) ([\d.]+)% (higher|lower)", re.IGNORECASE)
FACTOR = re.compile(r"\b(?:1\.0\d+|0\.9\d+)\b")


def words(models) -> dict:
    """{(question, answer): its label and words}, the question's own at answer 0, for every question the games can put."""
    out = {}
    for model in models:
        for d in model.dilemmas:
            if d["name"] in OFF:
                continue
            for k, part in enumerate([d, *d["options"]]):
                out[d["name"], k] = f"{part['label']}. {part.get('doc') or ''}"
    return out


class Sums(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.words = words(load_model(SIDES_2017[side], mods) for side, mods in MODS_2017.items())

    def test_every_sum_written_is_held_to_a_cost(self):
        self.assertGreater(len({name for name, _ in self.words}), 30)
        written = {(*key, found) for key, text in self.words.items() for found in SUM.findall(text)}
        self.assertEqual(written, set(COSTS) | OTHERS)

    def test_the_words_leave_to_the_columns_what_they_state(self):
        """Capital and the barriers with the EU have columns of their own, and an answer of which the words say that
        nothing changes has no effect."""
        for key, text in self.words.items():
            with self.subTest(key):
                self.assertNotRegex(text, r"\d political capital|Barriers fall by")
        idle = [o for q in QUESTIONS for o in q["options"] if "Nothing changes" in o["doc"]]
        self.assertEqual([o["name"] for o in idle if o["effect"]], [])

    def test_a_sum_written_is_what_the_answer_costs(self):
        """To its last figure, and within 15%, when it is first asked and when it is last asked."""
        def play(model, item):
            (name, k, _), at, seed = item
            line, months, _, _ = COSTS[item[0]]
            sim = start(model, "conservative", "middle", seed)
            for _ in played(sim, at):
                pass
            rest = sim.fork()
            _, asked = put(sim, name.removeprefix("events_"), k)
            rest.step()
            return asked, sum(a[line] - b[line] for a, b in zip(sim.run(months), rest.run(months))) / BILLION

        items = [(key, at, seed) for key, (_, _, _, dates) in COSTS.items() for at in dates for seed in SEEDS]
        for item, (asked, cost) in zip(items, run_side_by_side(CONSERVATIVE, items, play, mods=MODS_2017["conservative"])):
            key, stated = item[0], COSTS[item[0]][2]
            with self.subTest(item):
                self.assertEqual(key[2], f"£{stated:g}bn")
                self.assertTrue(asked)
                self.assertLessEqual(abs(cost - stated), min(0.15 * stated, half_a_unit(f"{stated:g}")), cost)

    def test_the_sums_that_are_no_cost_are_the_models_own(self):
        self.assertTrue({35.0, 39.0} <= set(MONEY_BILL))
        fees = next(q for q in QUESTIONS if q["name"] == "universities")["options"][0]
        self.assertEqual(fees["raises"], {"tuition_fee_cap": 285})
        self.assertEqual(PAYMENT, 400)


def half_a_unit(figure: str) -> float:
    return 0.5 * 10.0 ** -len(figure.partition(".")[2])


class Shares(unittest.TestCase):
    def test_a_share_written_is_the_share_of_the_effect(self):
        """"Public purchases are 1% higher" is a factor of 1.01 on that line, to the last figure written."""
        found = 0
        for q in QUESTIONS:
            for o in q["options"]:
                for line, share, way in SHARE.findall(o["doc"]):
                    line = LINES[line[0].upper() + line[1:]]
                    effect = str(PAY_AWARDS[o["name"]]) if q["name"] == "pay_claim" else o["effect"][line]
                    with self.subTest(question=q["name"], answer=o["name"]):
                        changed = 100 * (float(FACTOR.search(effect)[0]) - 1)
                        self.assertEqual(way, "higher" if changed > 0 else "lower")
                        self.assertLessEqual(abs(abs(changed) - float(share)), half_a_unit(share) + 1e-9)
                    found += 1
        self.assertGreater(found, 25)

    def test_the_tax_cut_of_2018_is_its_share_of_all_receipts(self):
        """1% off the receipts the model does not break down, asked in October 2018."""
        def play(model, seed):
            sim = start(model, "conservative", "middle", seed)
            for row, _ in played(sim, 17):
                pass
            return 100 * 0.01 * row["other_receipts"] / row["public_receipts"]

        cut = next(q for q in QUESTIONS if q["name"] == "budget_2018")["options"][1]
        self.assertIn("0.99", cut["effect"]["other_receipts"])
        self.assertIn("Tax receipts are 0.13% lower", cut["doc"])
        for share in run_side_by_side(CONSERVATIVE, SEEDS, play, mods=MODS_2017["conservative"]):
            self.assertAlmostEqual(share, 0.13, delta=0.005)

    def test_the_settlement_for_the_nhs_gives_its_cost_at_the_purchases_of_the_day(self):
        """Its money comes two years on, past the year the sheet looks to, so a column of its own gives it."""
        def play(model, bought):
            sim = start(model, "conservative", "middle", 1)
            for row, _ in played(sim, 10):
                pass
            if bought != 1.0:
                sim.commands.setdefault(sim.steps_done, {})["spending_health"] = round(row["spending_health"] * bought) / 100
            row, _ = put(sim, "nhs_birthday", 1)
            return row

        for row in run_side_by_side(CONSERVATIVE, (1.0, 1.2), play, mods=MODS_2017["conservative"]):
            for k, share in ((1, 0.02), (2, 0.01)):
                self.assertAlmostEqual(row[f"events_nhs_birthday_budget_{k}"], -share * 12 * row["procurement"] / BILLION, delta=0.001)


class Causes(unittest.TestCase):
    """What a card lists under "Behind last month's change": the inputs of its figure, by their labels."""

    # Not listed: a figure as it was at the start, the parts of approval (their cards are not in the game), the world's
    # shocks (off), and a statement's bookkeeping on the exit clock.
    UNSEEN = re.compile(r"_(?:first|at_start|at_election|before)$|^(?:own|voter|approval)_"
                        r"|^events_(?:cut|world|scarring|total_seats|stage_next|settlement_part)")

    def causes(self, model, name, seen):
        """The inputs, those the engine looks through (crates/core/src/explain.rs) given by their own."""
        spec = model.symbols[name].spec
        for word in re.findall(r"[a-z_][a-z0-9_]*", str(spec.get("expr") or spec.get("next") or "")):
            symbol = model.symbols.get(word)
            if symbol is None or symbol.kind in ("param", "column", "lever") or word in seen:
                continue
            seen.add(word)
            if word.startswith(f"{name}_before_") or word == f"{name}_target" and "label" not in symbol.spec:
                yield from self.causes(model, word, seen)
            else:
                yield symbol

    def test_each_cause_on_a_card_has_a_name(self):
        """"Income new" and "Events investment factor" stood on cards: the model's own names."""
        model = load_model(CONSERVATIVE, MODS_2017["conservative"])
        shown = {row for row in re.findall(r'row = "-?([a-z0-9_]+)"', CONSERVATIVE.read_text(encoding="utf-8"))}
        shown = {row for row in shown | set(LINES.values()) | {"consumption", "capital_earned"} if row in model.symbols}
        self.assertGreater(len(shown), 100)
        for row in sorted(shown):
            for cause in self.named(model, model.symbols[row]):
                with self.subTest(figure=row, cause=cause.name):
                    self.assertTrue(cause.spec.get("label"))

    def test_the_cards_of_the_economy_name_causes_a_player_knows(self):
        """"Trend size of the economy (2017 = 1)" stood on the card of debt, and "Policy labour force growth" one further."""
        model = load_model(CONSERVATIVE, MODS_2017["conservative"])
        for row in ("debt_to_gdp", "budget_balance", "unemployment_rate", "gdp", "consumer_inflation_annual", "house_prices", "bank_rate"):
            for cause in self.named(model, model.symbols[row]):
                for further in [cause, *self.named(model, cause)]:
                    with self.subTest(figure=row, cause=cause.name, further=further.name):
                        self.assertRegex(further.spec.get("label") or "", r"^[^=]+$")
                        self.assertNotRegex(further.spec["label"], r"(?i)\b(?:trend|index|deflator|smoothed|wedge)\b")

    def test_each_cause_of_a_line_of_the_budget_has_a_name(self):
        """And what moved those causes, one card further: "Policy household taxes" stood on income tax's card."""
        model = load_model(CONSERVATIVE, MODS_2017["conservative"])
        lines = [s for s in model.symbols.values() if s.kind == "flow" and "government" in (s.spec.get("from"), s.spec.get("to"))]
        self.assertGreater(len(lines), 15)
        for line in lines:
            for cause in self.named(model, line):
                for further in [cause, *self.named(model, cause)]:
                    with self.subTest(line=line.name, cause=cause.name, further=further.name):
                        self.assertTrue(further.spec.get("label"))

    def test_an_answer_s_time_is_over_when_the_report_says_so(self):
        """A bank's rescue ended and the budget balance rose by £21bn with no cause named. The causes the
        report knows have their rows, and the age it names is the age at which the answer's money stops."""
        model = load_model(CONSERVATIVE, MODS_2017["conservative"])
        questions = {}
        for file in (CONSERVATIVE.parent.parent / "dilemmas.toml", CONSERVATIVE.parent.parent / "brexit/brexit.toml"):
            questions |= tomllib.loads(file.read_text(encoding="utf-8"))["dilemma"]
        ending = 0
        for cause in tomllib.loads(CONSERVATIVE.read_text(encoding="utf-8"))["play"]["events"]["causes"]:
            with self.subTest(cause=cause["label"]):
                for row in [cause["row"], cause["moves"], *cause.get("by", [])]:
                    self.assertIn(row, model.symbols)
                if "ends" not in cause:
                    continue
                ending += 1
                name = cause["row"].removesuffix("_age")
                self.assertEqual(cause["given"][0], f"{name}_choice")
                answer = questions[name]["option"][cause["given"][1] - 1]
                for line in cause["by"]:
                    self.assertIn(line, answer["effect"])
                    self.assertTrue(answer.get("months") == cause["ends"] or f"{name}_age < {cause['ends']}," in answer["effect"][line])
        self.assertGreaterEqual(ending, 3)

    def named(self, model, symbol):
        return [c for c in self.causes(model, symbol.name, {symbol.name})
                if c.type != "bool" and not c.spec.get("dilemma") and not self.UNSEEN.search(c.name)]


if __name__ == "__main__":
    unittest.main()
