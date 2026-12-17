# Stage S36: the party's base

## Context

The core vote of S30 was wrong and was removed in S34. On 2026-12-17 the owner said what he
meant, on the decision page: a mix of "each party has base groups" and "your own party holds
you to its beliefs", and: "it is also famous facet of british politics, i.e. trade unions
support the labour party but there is conflict with new labour wanting to oppose them but
finding difficulty etc. something like this mix".

His other answers the same day: the cabinet feels right; next, polish what is there; he
will find outside testers himself.

## Decisions

Made by the session, as a designer would, and open to the owner's change.

| Decision | Choice | Why |
|---|---|---|
| What a base is | Two or three of the game's groups for each party, from the model's own data | Nothing invented that the data can say |
| What the party wants | A place on each belief the model already has | The laws' distance from it can be measured |
| One new figure | The governing party's standing with its leader, 0 to 100 | One thing to watch |
| What low standing costs | Rebels on the government's benches, less political capital, then a leadership challenge | Each is shown before it bites |
| What moving away buys | What the game gives already: other groups' approval | No new bonus |
| No vote floor | The S30 mistake is not repeated | His word |

## Stages

| # | Stage | Check | Status |
|---|---|---|---|
| S36.1 | The rules: a mod, its generator, rebels in the Commons count | `tests/test_party_base.py`, goldens same | Done |
| S36.2 | The screens: Parliament, the policy card, strip, report, the question | `client/tests/party_check.gd` | Done |
| S36.3 | Read cold, fix what was misread | A cold reader; pictures judged in the session | Done |
| S36.4 | Verify, record, merge | The whole suite here; CI | Done on 2026-12-17 when CI is green |

## Rules and sizes

All sizes are parameters of the mod, written by `tools/uk/party_base.py`.

| Rule | Size |
|---|---|
| Standing at the start | 70, within 5 either way by the seed |
| Each month | Moves 15% of the way to 70 + (2 × the base's change in approval + the party's change in the polls) − 9 for each clear move of the laws away from the party's places; at most 15 in a month |
| A move away, at once | −3 |
| A minister resigns | −5 |
| Rebels | Begin below standing 80; up to 120 for each clear move away; never more than a third of the party's MPs on one bill |
| Political capital from the base | Up to 15% more or less, in full at 5 points of base approval |
| Leadership challenge | Standing below 30 for 3 months |
| Answer: a pay rise for the unions | Public pay +3% for good; standing +30 |
| Answer: face the vote | 15% chance of losing at the line, 1% more for each point below, between 5% and 60%; standing +20 if won; a loss ends the game |
| Answer: buy off the rebels | 15 political capital; standing +15 |

## Record

One Opus agent built the stage end to end in two passes. The session judged the pictures and
one cold reader read them.

### S36.1 The rules

- A mod of the UK model, named by the scenario's `[play.party]`. A game without it plays as
  before; the eight saved runs are the same.
- A party's base is the groups where its share of the vote in the first month is above its
  national share. Labour's are trade unionists and public sector workers.
- A party's place on state or market comes from `politics/positions.csv`. Its places on the
  other three beliefs are judgements from the 2024 manifestos, stated in the generator.
- The engine gained a lever key `rebels`, counted in the Commons vote and shown in the vote's
  preview, and `rebels_most`, the cap. Saved games are version 9.
- Three scripted courses are held by `tests/test_party_base.py`: doing nothing keeps standing
  safe; a New Labour course brings rebels within a year and a warning within about two; a
  player who reacts survives the challenge.

### S36.2 The screens

- Parliament: "Your party" with the cabinet's gauge, the base groups with their approval, and
  the party's place marked on each belief's scale. Each party's base groups are listed.
- The policy card: the bill's line shows the rebels ("✕ 310–340 · 118 rebels"), and the
  look-ahead shows "Party −6" apart from the ministers.
- The strip warns of a challenge. The month's report has a Party section. A base group's card
  carries the party's tag.
- The challenge is a question with Party and "Chance of losing" columns. A lost vote ends
  the game on its own sheet.

### S36.3 Read cold

The reader understood the base, rebels and the challenge. What it found, and pass 2:

- A question promised +30 and the report showed +40, because the month's own move was added
  on top. The report now shows the answer as its own row beside the other causes, and the
  check holds that the row equals the promise.
- "+20" for facing the vote now reads "+20 if won". A lost vote shows the odds that were
  offered ("20% chance · lost").
- One bill could draw every government MP as a rebel. The cap is a third.
- A fall in standing is never unexplained: the report names the three largest causes.

### S36.4 Verified

Run in the session on 2026-12-17: `cargo fmt` and `clippy` clean; 160 Rust tests; 322 Python
tests; the eight saved runs the same; the client built; 39 client checks, `party_check`
among them.

### Left for later

- Opposition parties have a base and places, shown only. They have no standing.
- The challenge's first answer names the unions. Only the 2025 scenario has the mod, and
  there the player is always the centre-left.
- Expectations changed because the game differs: bill lines can end in "· N rebels"
  (`policies_check`, `full_term`, `feel_check`); the capital line names the base
  (`capital_check`); the look-ahead line names the party (`cabinet_check`); the saved-game
  version (`broken_files.rs`). None was weakened.
