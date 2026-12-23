"""What each law does to each group now, for a group's card (stage S30.3).

Written into models/uk/group_laws.toml by tools/uk/calibrate.py, after policies.toml and
beliefs.toml. A group's card shows one row for each law the player has moved from its 2024
setting. Here is that row: the group's mean, weighted by adults, of what the law does to the
governing blocs' utility, through its standing term (policies.toml) and its share of the
stances and of the town and countryside reactions (beliefs.toml). Nil at the 2024 settings.

A law is an entry of the 2025 scenario's board (its `key`); an entry with several levers
gets the sum of its levers. The scenario's [play.web] names the rows in `group_laws`.

The terms are linear in the groups' membership, so the mean over a group is the same
formula with each membership replaced by the group's overlap with it (`group_with_<h>`):
one sum over the voter types for each group named, not one for each law.

A stance's pull is S s / (S + |s|). A lever's share of it is its term t times S / (S + |s|):
the shares of the levers add up to the pull.

Also: `group_answers`, the rest of the government's standing (answers to questions, the
lenders' confidence), and `group_slope`, points of the group's approval for one unit of
utility now (the derivative of the logit choice).
"""

from __future__ import annotations

import re
import tomllib
from pathlib import Path

import beliefs

ROOT = Path(__file__).resolve().parents[2]
SCENARIO = ROOT / "models" / "uk" / "scenarios" / "2025.toml"
MEMBER = re.compile(r"group_member\[group: ([a-z_]+)\]")
NAME = re.compile(r"[a-z_][a-z0-9_]*")

# Groups that are bands of the voter types' age or income fifth: their overlap is one grouped
# sum over the bands (sum_by), not one sum each.
AGE_BANDS = {"young": (0, 1), "midlife": (2, 3), "pensioner": (4,)}
FIFTHS = {"low_income": (0,), "high_income": (4,)}


def top_terms(expr: str) -> list[str]:
    """The terms of a sum at the top level, each with its sign."""
    terms, depth, start = [], 0, 0
    for i, ch in enumerate(expr):
        if ch in "([":
            depth += 1
        elif ch in ")]":
            depth -= 1
        elif depth == 0 and ch in "+-" and expr[i - 1] == " " and expr[i + 1] == " ":
            terms.append(expr[start:i].strip())
            start = i
    terms.append(expr[start:].strip())
    return [("(0.0 - (" + t[1:].strip() + "))" if t[0] == "-" else t[1:].strip()) if t[0] in "+-" else t
            for t in terms if t]


def entries(path: Path = SCENARIO) -> dict[str, str]:
    """Each lever on the board, by the key of its entry."""
    scenario = tomllib.loads(path.read_text(encoding="utf-8"))
    found = {}
    for area in scenario["play"]["web"]["areas"]:
        for policy in area.get("policies", []):
            for lever in policy["levers"]:
                found[lever] = policy["key"]
    return found


# Stage S49.8: the 2017 game's board, which splits National Insurance and Universal Credit and adds
# new policies; a lever it does not show keeps the 2025 board's key.
SCENARIO_2017 = ROOT / "models" / "uk2017" / "scenarios" / "2017_conservative.toml"


def write(out_dir: Path, year: str = "2024") -> str:
    files = {name: tomllib.loads((out_dir / name).read_text(encoding="utf-8"))
             for name in ("policies.toml", "beliefs.toml")}
    levers = set(beliefs.levers(out_dir))
    var = {**files["policies.toml"]["var"], **files["beliefs.toml"]["var"]}
    key_of = entries() if year != "2017" else {**entries(), **entries(SCENARIO_2017)}

    def lever_of(term: str) -> str:
        """The one lever a term reads, directly or through a var of its own."""
        found = set()
        for name in NAME.findall(term):
            if name in levers:
                found.add(name)
            elif name in var and "dims" not in var[name] and not name.startswith("group_"):
                found |= {n for n in NAME.findall(var[name]["expr"]) if n in levers}
        if len(found) != 1:
            raise SystemExit(f"group_laws: a term reads {sorted(found) or 'no lever'}: {term}")
        return found.pop()

    # What each law adds, as terms over voter types: the standing terms, the town and
    # countryside terms of belief_standing, and the stance shares (written over groups below).
    parts: dict[str, list[str]] = {}
    standing = top_terms(var["policy_standing"]["expr"])
    for name in standing:
        expr = var[name]["expr"]
        for term in top_terms(expr) if name in ("standing_s15_policies", "standing_s49_8", "standing_s49_9", "standing_s49_10", "standing_s49_11", "standing_s53", "standing_s54") else [expr]:
            parts.setdefault(key_of[lever_of(term)], []).append(term)
    places = top_terms(var["belief_standing"]["expr"])
    if not places[0].startswith("belief_effect * ("):
        raise SystemExit("group_laws: belief_standing no longer starts with the stances")
    for term in places[1:]:
        parts.setdefault(key_of[lever_of(term)], []).append(term)
    for term in parts.values():
        for t in term:
            other = {n for n in NAME.findall(MEMBER.sub("", t)) if n.startswith(("type_", "voters"))}
            if other:
                raise SystemExit(f"group_laws: a term reads the voter type other than by membership: {t}")

    sat = beliefs.SATURATION
    named = sorted({h for terms in parts.values() for t in terms for h in MEMBER.findall(t)})
    over = lambda t: MEMBER.sub(lambda m: f"group_with_{m.group(1)}", t)
    stances: dict[str, list[str]] = {}
    for lever, (_, weights) in beliefs.stances(year).items():
        for stance, w in weights.items():
            stances.setdefault(key_of[lever], []).append(
                f"{w!r} * ({lever} - stance_base_{lever}) / stance_step_{lever} * group_stance_weight_{stance}")

    out = ["# What each law does to each group now, for a group's card. GENERATED by",
           "# tools/uk/group_laws.py (called by tools/uk/calibrate.py); do not edit. The rows are named",
           "# in the 2025 scenario's [play.web] group_laws.", ""]
    out += ["[dim.income_fifth]", 'doc = "The voter types\' household income fifths, poorest first"',
            'members = ["fifth_1", "fifth_2", "fifth_3", "fifth_4", "fifth_5"]', ""]
    out += ["[var.group_by_age]", 'doc = "The share of the group\'s adults in each age band"',
            'type = "real"', 'unit = "1"', 'phase = "politics"', 'dims = ["group", "voter_age"]',
            'expr = "sum_by(voters * group_member, voter_type, type_age, voter_age) / group_voters"', "",
            "[var.group_by_fifth]", 'doc = "The share of the group\'s adults in each income fifth"',
            'type = "real"', 'unit = "1"', 'phase = "politics"', 'dims = ["group", "income_fifth"]',
            'expr = "sum_by(voters * group_member, voter_type, type_quintile, income_fifth) / group_voters"', ""]
    complement = {"renters": "home_owners", "countryside": "town"}  # each the rest of the other
    for h in named:
        if h in AGE_BANDS:
            expr = " + ".join(f"group_by_age[voter_age: {b}]" for b in AGE_BANDS[h])
        elif h in FIFTHS:
            expr = " + ".join(f"group_by_fifth[income_fifth: {b}]" for b in FIFTHS[h])
        elif h in complement:
            expr = f"1.0 - group_with_{complement[h]}"
        else:
            # The type's voters in h first, over voter types alone: the sum over groups then
            # reads one value a type, not two.
            out += [f"[var.type_voters_in_{h}]", f'doc = "The voter type\'s adults in the group {h}"',
                    'type = "real"', 'unit = "person"', 'phase = "politics"', 'dims = ["voter_type"]',
                    f'expr = "voters * group_member[group: {h}]"', ""]
            expr = f"sum(group_member * type_voters_in_{h}, voter_type) / group_voters"
        out += [f"[var.group_with_{h}]", f'doc = "The share of the group\'s adults who are also in the group {h}"',
                'type = "real"', 'unit = "1"', 'phase = "politics"', 'dims = ["group"]', f'expr = "{expr}"', ""]
    for h, other in complement.items():
        if h in named and other not in named:
            raise SystemExit(f"group_laws: {h} is read as the rest of {other}, which no term names")
    # Each stance's sides, as belief_standing weighs them (its first term).
    inner = places[0][len("belief_effect * ("):-1]
    for term in top_terms(inner):
        found = re.fullmatch(r"\((\S+) \* stance_([a-z]+) / \((\S+) \+ abs\(stance_\2\)\)\) \* \((.*)\)", term)
        if not found or float(found.group(1)) != sat or float(found.group(3)) != sat:
            raise SystemExit(f"group_laws: a stance's pull is no longer S s / (S + |s|): {term}")
        stance, sides = found.group(2), found.group(4)
        out += [f"[var.type_stance_weight_{stance}]",
                f'doc = "The voter type\'s adults times how much they care about the stance {stance}"',
                'type = "real"', 'unit = "person"', 'phase = "politics"', 'dims = ["voter_type"]',
                f'expr = "voters * ({sides})"', ""]
        out += [f"[var.group_stance_weight_{stance}]",
                f'doc = "The group\'s mean of how much a voter cares about the stance {stance}, by membership of its sides over their shares"',
                'type = "real"', 'unit = "1"', "plain = true", 'phase = "politics"', 'dims = ["group"]',
                f'expr = "sum(group_member * type_stance_weight_{stance}, voter_type) / group_voters"', ""]
    rows = {}
    for key in sorted(set(parts) | set(stances)):
        terms = [over(t) for t in parts.get(key, [])]
        if key in stances:
            # Each stance's share: belief_effect times the term over (S + |s|) times S.
            shares = []
            for stance in beliefs.NAMES:
                mine = [t for t in stances[key] if t.endswith(f"group_stance_weight_{stance}")]
                if mine:
                    shares.append(f"({' + '.join(mine)}) * {sat!r} / ({sat!r} + abs(stance_{stance}))")
            terms.append(f"belief_effect * ({' + '.join(shares)})")
        rows[key] = f"group_law_{key}"
        out += [f"[var.group_law_{key}]",
                f'doc = "What the law {key} does to the group now, by how far it stands from its 2024 setting: its standing and its share of the stances, the group\'s mean"',
                'type = "real"', 'unit = "1"', 'phase = "politics"', 'dims = ["group"]',
                f'expr = "{" + ".join(terms)}"', ""]
    out += ["[var.group_answers]",
            "doc = \"The rest of the government's standing with the group once the laws are taken out: answers to questions and the lenders' confidence\"",
            'type = "real"', 'unit = "1"', 'phase = "politics"', 'dims = ["group"]',
            'expr = "group_driver_standing + group_driver_stances - ' + " - ".join(rows.values()) + '"', "",
            # The derivative of the group's approval, governing choices over likely voters, when
            # every governing party's utility rises by one: each type's governing share p moves by
            # p (1 - p) and its share not voting a by -a p. Three terms a type, then two sums.
            "[var.type_slope_rise]", "doc = \"The voter type's adults times how fast its governing share rises: p (1 - p)\"",
            'type = "real"', 'unit = "person"', 'phase = "politics"', 'dims = ["voter_type"]',
            'expr = "voters * governing_choice * (1.0 - governing_choice)"', "",
            "[var.type_slope_voting]", "doc = \"The voter type's adults times how fast its share not voting falls: a p\"",
            'type = "real"', 'unit = "person"', 'phase = "politics"', 'dims = ["voter_type"]',
            'expr = "voters * choice[option: abstain] * governing_choice"', "",
            "[var.type_likely_voters]", "doc = \"The voter type's adults who would vote\"",
            'type = "real"', 'unit = "person"', 'phase = "politics"', 'dims = ["voter_type"]',
            'expr = "voters * (1.0 - choice[option: abstain])"', "",
            "[var.group_slope]",
            "doc = \"How much the group's approval moves for one unit of utility for the governing parties, now\"",
            'type = "real"', 'unit = "1"', 'phase = "politics"', 'dims = ["group"]',
            'expr = "sum(group_member * (type_slope_rise - group_approval * type_slope_voting), voter_type) / sum(group_member * type_likely_voters, voter_type)"', ""]
    return "\n".join(out)


def web_line(out_dir: Path) -> str:
    """The scenario's `group_laws` line, for the rows written."""
    keys = re.findall(r"^\[var\.group_law_([a-z0-9_]+)\]", write(out_dir), flags=re.M)
    return "group_laws = { " + ", ".join(f'{k} = "group_law_{k}"' for k in keys) + " }"


if __name__ == "__main__":
    out = ROOT / "models" / "uk"
    (out / "group_laws.toml").write_text(write(out), encoding="utf-8", newline="\n")
    print(web_line(out))
