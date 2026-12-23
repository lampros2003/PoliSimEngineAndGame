"""The National Taboos of the 2017 game (docs/S49-DESIGN.md, part 3; docs/S49-PLAN.md,
"S49.2, S49.6 and S49.7, as built").

A National Taboo is an issue a nation weighs far beyond its size elsewhere. In the model it is one
mechanism:

- **Weight.** Its issue (one of tools/uk/issues.py's) counts `1 + weight` times as much for each
  kind of voter (politics/taboo_weights.csv, the param `issue_taboo`). The weight is given by
  group: `all` for everyone, and more for members of a group (pensioners, motorists...). A kind of
  voter takes `all` plus the largest of the groups' extras times its share in that group.
- **The line.** Where the taboo has one, a policy past its line counts in the issue as the issue
  made worse by `blow` (a share of its measure, so `blow / span` spans), at the reaction's slope
  for the worse. The blow stays while the line is crossed and fades evenly over 24 months once it
  is not (`taboo_blow_<name>`).
- **Capital.** A bill that crosses the line costs `capital` times its price. The engine reads the
  line from `[taboo.<name>]` (docs/spec/06-model-format-1.md).

The model's figures for the client: each taboo's current figure (`figure`), its blow (`fading`) and
what the blow costs your party in approval at its full size (`points`).

Sources and judgements (opened and read in stage S49.3 unless said otherwise):
- The set of five: docs/S49-DESIGN.md, part 3, ruled by the owner on 19 December 2026.
- The NHS: the top issue in Britain over 50 years (Ipsos, October 2024) and 48% in 2017 (Ipsos,
  2017 in review). Its 2017 share is already in its weight (issues.py); the taboo adds half again
  (a judgement, sized so that the taboo alone moves the vote by less than 2 points in a term). The
  line: a real cut to the NHS budget. Every government since 2010 has raised health spending in
  real terms (the coalition agreement of May 2010 promised it each year; remembered).
- The pensions promise: the Conservative and DUP agreement of June 2017 kept "the Pensions Triple
  Lock and the universal nature of the Winter Fuel Payment" (gov.uk, read), after the manifesto's
  plan to means-test the payment. Pensions, social security and benefits: 8% in August 2017
  (Ipsos, August 2017 topline; a search result): half of it is taken for pensions (a judgement).
  The weight: 1.0 among pensioners, 0.25 among the rest (the design's judgement).
- Fuel duty: the main rate frozen at 57.95p since March 2011, the planned rises cancelled almost
  every year from 2012 (OBR, fuel duties, read). No Ipsos heading: a share of 2 is a judgement.
  The weight: 1.0 among motorists and in the countryside (the design's judgement).
- Care and the family home: "ageing population, social care" was named by 18% in June 2017, the
  most since 2011 (Ipsos, June 2017; a search result); a share of 10 over the year is a judgement.
  The figure is public spending on social care per person aged 65 and over, after prices. The
  evidence on votes is mixed (Kingman, Intergenerational Foundation, 2018, read: no loss of older
  voters in 2017), so the weight is half again among pensioners and home owners (a judgement). It
  has no line yet: the policy the line belongs on, paying for care (the design's row 107), is not
  built.
- The green belt: 60% in England would keep it "even if it restricts the country's ability to meet
  housing needs", 21% the other way (Ipsos for The Economist, August 2023, read); 64% to 17% in
  2015 (Ipsos for CPRE; a search result). It is not a heading in the issues index: a share of 2
  is a judgement. The figure is green belt land in England, about 1.63 million hectares in March
  2017, of which local plans released about 0.3% a year (MHCLG, Local authority green belt
  statistics; remembered). The line: planning rules at their most liberal, a national release.
"""

from __future__ import annotations

import tomllib
from pathlib import Path

FADE_MONTHS = 24.0
CAPITAL = 2.0

# key, label, issue, weight by group, line (lever, "above" or "below", the value, or None for the
# lever's own default), blow (a share of the issue's measure), the figure the client shows, doc.
TABOOS = [
    ("nhs", "The NHS", "nhs", {"all": 0.5}, ("spending_health", "below", None), 0.06, "waiting_list",
     "The waiting list counts half again. A real cut to the NHS budget crosses the line."),
    ("pensions", "The pensions promise", "pensions", {"all": 0.25, "pensioners": 1.0},
     ("winter_fuel_payment", "below", 2), 0.15, "pensioner_poverty_rate",
     "Pensioners' incomes count more. Means-testing the Winter Fuel Payment crosses the line."),
    ("fuel_duty", "Fuel duty", "fuel", {"motorists": 1.0, "countryside": 1.0}, ("fuel_duty", "above", None), 0.10,
     "fuel_duty", "Fuel duty counts more with drivers and the countryside. Any rise crosses the line."),
    ("care", "Care and the family home", "care", {"pensioners": 0.5, "home_owners": 0.5}, None, 0.0,
     "care_per_older_person", "Care for the old counts more with pensioners and home owners."),
    ("green_belt", "The green belt", "green_belt", {"countryside": 1.0, "home_owners": 0.5},
     ("planning_rules", "above", 3), 0.10, "green_belt_area",
     "The green belt counts more in the countryside. Releasing it across the country crosses the line."),
]

GREEN_BELT_2017 = 1634700.0  # hectares, England, March 2017 (MHCLG; remembered)
# The share of green belt land released a year, by planning rules (very restrictive to very
# liberal): none, half of 2017's, 2017's 0.3%, twice that, and a national release at four times
# 2017's (judgements; the last after the land within a walk of a station, about 3% of the belt).
GREEN_BELT_RELEASE = [0.0, 0.0015, 0.003, 0.006, 0.012]


def extra_weights(types, estimated) -> dict[str, list[float]]:
    """Each taboo issue's extra weight by voter type: `all`, plus the largest of the groups'
    extras over `all` times the kind of voter's share in that group."""
    out = {}
    for _, _, issue, weight, *_ in TABOOS:
        base = weight.get("all", 0.0)
        row = []
        for t, (_, a, _, _) in enumerate(types):
            share = {"pensioners": 1.0 if a == 4 else 0.0}
            best = 0.0
            for group, w in weight.items():
                if group == "all":
                    continue
                member = share[group] if group in share else estimated[group][t]
                best = max(best, (w - base) * member)
            row.append(base + best)
        out[issue] = row
    return out


def blows(issues: list[tuple[str, float]]) -> str:
    """The expression of `issue_blow`: each issue's crossed lines' blows, in spans."""
    expr = "0.0"
    for k in reversed(range(len(issues))):
        key, span = issues[k]
        terms = [f"{blow / span!r} * taboo_blow_{name}" for name, _, issue, _, line, blow, *_ in TABOOS
                 if issue == key and line is not None]
        if terms:
            expr = f"select(coord(issue) == {k}, {' + '.join(terms)}, {expr})"
    return expr


def lever_spec(out_dir: Path, lever: str) -> dict:
    """A lever as written in the model's files."""
    for path in sorted(out_dir.glob("*.toml")):
        data = tomllib.loads(path.read_text(encoding="utf-8"))
        if lever in data.get("lever", {}):
            return data["lever"][lever]
    raise SystemExit(f"taboo: no lever {lever}")


def section(out_dir: Path, spans: dict[str, float]) -> str:
    """The 2017 model's National Taboos, for the end of politics.toml."""
    out = '''
# ---- stage S49.6: the National Taboos (tools/uk/taboo.py; docs/spec/06-model-format-1.md).
# An issue the country weighs far beyond its size elsewhere: it counts more (issue_taboo), a
# policy past its line counts as a blow to it that fades over 24 months once the line is no
# longer crossed (issue_blow), and a bill that crosses the line costs twice the capital.

[param.taboo_fade_months]
doc = "The months over which a taboo's blow fades once its line is no longer crossed"
type = "real"
unit = "1"
value = 24.0

[var.care_per_older_person]
label = "Care per older person against 2017"
doc = "Public spending on social care per person aged 65 and over, after prices, against May 2017. It falls as the old grow in number unless spending keeps up"
type = "real"
unit = "1"
phase = "politics"
expr = "service_level[function: social_care]"

[param.green_belt_2017]
doc = "Green belt land in England in March 2017: about 1.63 million hectares, 12.5% of the land (MHCLG, local authority green belt statistics; remembered)"
type = "real"
unit = "hectare"
value = ''' + repr(GREEN_BELT_2017) + '''

[state.green_belt_area]
label = "Green belt land"
doc = "Green belt land in England, about 1.63 million hectares in 2017. Local plans release about 0.3% a year; more under more liberal planning rules, and a national release under the most liberal (judgements)"
type = "real"
unit = "hectare"
phase = "politics"
initial = ''' + repr(GREEN_BELT_2017) + '''
next = "green_belt_area * (1.0 - ''' + _release() + ''' / 12.0)"
'''
    for name, label, issue, weight, line, blow, figure, doc in TABOOS:
        table = [f'label = "{label}"', f'doc = "{doc}"', f'issue = "{issue}"',
                 "weight = { " + ", ".join(f"{g} = {w!r}" for g, w in weight.items()) + " }"]
        if line is not None:
            lever, side, at = line
            spec = lever_spec(out_dir, lever)
            at = spec["default"] if at is None else at
            op = ">" if side == "above" else "<"
            table += [f'line = {{ lever = "{lever}", {side} = {at!r} }}', f"blow = {blow!r}", f"capital = {CAPITAL!r}"]
            table += [f'figure = "{figure}"', f'fading = "taboo_blow_{name}"', f'points = "taboo_points_{name}"']
            span = spans[issue]
            out += f'''
[param.taboo_line_{name}]
doc = "Where the taboo's line stands on the policy {spec['label']}"
type = "{spec['type']}"
unit = "{spec['unit']}"
value = {at!r}

[var.taboo_crossed_{name}]
label = "{label}: the line crossed"
doc = "1 while the policy {spec['label']} stands {side} the taboo's line"
type = "real"
unit = "1"
phase = "politics"
expr = "select({lever} {op} taboo_line_{name}, 1.0, 0.0)"

[state.taboo_blow_{name}]
label = "{label}: the blow"
doc = "1 while the taboo's line is crossed; once it is not, it fades evenly to nothing over 24 months"
type = "real"
unit = "1"
plain = true
phase = "politics"
initial = 0.0
next = "select(taboo_crossed_{name} > 0.5, 1.0, max(taboo_blow_{name} - 1.0 / taboo_fade_months, 0.0))"

[var.taboo_points_{name}]
label = "{label}: what crossing the line costs"
doc = "What the taboo's blow at its full size does to your party's approval now: a share of likely voters. Whoever crosses the line governs, so it is a loss also in the months before you govern"
type = "real"
unit = "1"
phase = "politics"
expr = "0.0 - abs(issue_blow_slope * {blow / span!r} * issue_weight_scale * issue_salience[issue: {issue}] * sum(issue_weight[issue: {issue}] * issue_taboo[issue: {issue}] * own_slope_government, voter_type))"
'''
        else:
            table += [f'figure = "{figure}"']
        out += f"\n[taboo.{name}]\n" + "\n".join(table) + "\n"
    return out


def _release() -> str:
    rates = GREEN_BELT_RELEASE
    expr = repr(rates[-1])
    for level in reversed(range(len(rates) - 1)):
        expr = f"select(planning_rules == {level}, {rates[level]!r}, {expr})"
    return expr
