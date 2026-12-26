"""What each policy of the 2017 game weighs in political capital.

    python3 tools/uk/weights.py            measure the weights and write the table
    python3 tools/uk/calibrate.py --base-year 2017      write them into the model

A bill costs FLOOR, plus PER_BILLION for each £1bn a year it moves in the public finances, plus
PER_POINT for each point it moves the groups' approval, and never more than CEILING. How far the
slider moves does not count: a small on/off measure is cheap and a large, contested one is dear.
Then the minister's skill and a National Taboo's line multiply the price as before.

Both figures are read from the model itself. Each policy is run alone for three years beside a run
that changes nothing:

- money: the change in the budget balance in the year, of the three, when it is largest, in £bn;
- feeling: in the month of the change, how far each group's approval of the government moves, up or
  down, in points, weighted by the group's share of voters and summed over the groups. (The first month,
  as an unloved change can turn the election of the second and bring in another partner.)
  A large group counts more, and so does a strong opinion. Groups that cheer count as much as groups
  that boo: both make a fight of it.

A policy is moved as far as a government might in one term: three clear moves (tools/uk/beliefs.py
says what one is), or half its setting where beliefs.py names none, or to the end of its range if
that is nearer. Its cost runs in a straight line from there, so
`capital_weight` is the price of the whole range.

The table is models/uk2017/data/policy_weights.csv, which calibrate.py reads. Measure again after a
change to a policy's money or to what the groups think of it. tests/test_uk2017_capital.py checks that
the table still agrees with the model.
"""

from __future__ import annotations

import csv
import re
import sys
import tomllib
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MODEL = ROOT / "models" / "uk2017"
TABLE = MODEL / "data" / "policy_weights.csv"
SCENARIO = MODEL / "scenarios" / "2017_conservative.toml"

# Judgements. At a poll rating of 42% a government earns 4 a month. £6bn a year for the NHS costs about
# 18, a term's supply pays for about a dozen changes of mixed size, and CEILING is below the 100 it can hold.
FLOOR = 3.0
PER_BILLION = 2.0
PER_POINT = 1.5
CEILING = 90.0

MOVES = 3  # clear moves a policy is measured at
FEELING_MONTH = 0
YEARS = 3

# Set by hand, where the model's first years have too little to read:
# - the Brexit aim moves no money and no group itself; it works through the talks and the deal. 10 a step,
#   about what a contested law costs;
# - the State Pension's yearly rise costs almost nothing against earnings in its first three years, and
#   billions in the end (£0.9bn a year for each point). 10 a step, as every pensioner is watching;
# - stopping the rises of the State Pension age (stage S98) costs little before 2020 and £5.9bn a year from October 2020. That is
#   PER_BILLION for each £1bn.
BY_HAND = {"brexit_line": 40.0, "state_pension_uprating": 30.0, "pension_age_rises": 12.0}


def levers(model) -> dict:
    """The policies a player's bill can change."""
    return {name: d for name, d in model.symbols.items()
            if d.kind == "lever" and d.spec.get("leaning") and d.spec.get("player", True)}


def tried(name: str, d, steps: dict) -> float:
    """The setting a policy is measured at."""
    low, high = d.spec["range"]
    start = d.initial
    step = steps.get(name, (None,))[0]
    if isinstance(step, tuple):
        step = step[1] * start
    size = MOVES * step if step else 0.5 * start or high - low
    size = min(size, max(high - start, start - low))
    if d.type == "int":
        size = max(1, round(size))
    value = start + size if start + size <= high * (1 + 1e-9) else start - size
    return round(value, 2) if d.money else value


def measure(model, scenario, names=None) -> list[dict]:
    """A row for each policy: the setting tried, the money and the feeling it moves, and its weight."""
    import beliefs
    from engine import Simulation

    steps = beliefs.stances("2017")
    params = {k: v for k, v in scenario.params.items() if k in model.symbols}
    start = {k: v for k, v in scenario.levers.items() if k in model.symbols}

    def run(change):
        sim = Simulation(model, 1, scenario.preset, params, {**start, **change}, {})
        balance, approval, share = [], None, None
        for month in range(12 * YEARS):
            balance.append(sim.step()["budget_balance"] / 1e11)  # pence to £bn
            if month == FEELING_MONTH:
                approval, share = list(sim.rt.S["group_approval"]), list(sim.rt.S["group_share"])
        return balance, approval, share

    base, liked, share = run({})
    rows = []
    for name, d in levers(model).items():
        if names is not None and name not in names:
            continue
        if name in BY_HAND:
            rows.append({"policy": name, "tried": "", "money_bn": "", "feeling_points": "", "weight": BY_HAND[name]})
            continue
        value = tried(name, d, steps)
        balance, approval, _ = run({name: value})
        years = [abs(sum(balance[y * 12 + m] - base[y * 12 + m] for m in range(12))) for y in range(YEARS)]
        money = max(years)
        feeling = 100 * sum(s * abs(a - b) for a, b, s in zip(approval, liked, share))
        moved = abs(value - d.initial) / (d.spec["range"][1] - d.spec["range"][0])
        rows.append({"policy": name, "tried": value, "money_bn": round(money, 2), "feeling_points": round(feeling, 2),
                     "weight": round((PER_BILLION * money + PER_POINT * feeling) / moved, 1)})
    return rows


def table() -> dict[str, dict]:
    with open(TABLE, newline="", encoding="utf-8") as handle:
        return {r["policy"]: r for r in csv.DictReader(handle)}


def apply(out_dir: Path) -> None:
    """Writes each policy's `capital_weight` into the model's files, in place of any it has."""
    weights = {name: row["weight"] for name, row in table().items()}
    left = set(weights)
    for path in sorted(out_dir.glob("*.toml")):
        text = path.read_text(encoding="utf-8")
        found = tomllib.loads(text).get("lever", {})
        for name in weights.keys() & found.keys():
            head = f"[lever.{name}]\n"
            before, after = text.split(head)
            block, sep, rest = after.partition("\n[")
            block = re.sub(r"^capital_weight = .*\n", "", block, flags=re.M)
            block = re.sub(r"^(leaning = .*\n)", rf"\g<1>capital_weight = {weights[name]}\n", block, count=1, flags=re.M)
            text = before + head + block + sep + rest
            left.discard(name)
        path.write_text(text, encoding="utf-8", newline="\n")
    if left:
        raise SystemExit(f"weights.py: no such policy in the model: {sorted(left)}")


def main() -> None:
    sys.path[:0] = [str(HERE.parent), str(HERE)]
    from engine import load_model, load_scenario
    rows = measure(load_model(SCENARIO), load_scenario(SCENARIO))
    with open(TABLE, "w", newline="", encoding="utf-8") as handle:
        out = csv.DictWriter(handle, ["policy", "tried", "money_bn", "feeling_points", "weight"], lineterminator="\n")
        out.writeheader()
        out.writerows(rows)
    print(f"{len(rows)} policies weighed: {TABLE.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
