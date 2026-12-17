# Stage S35: a cabinet

## Context

On 2026-12-17 the owner chose "a cabinet" as the next thing to build (`docs/S34-PLAN.md`,
decision 19). The game had no people in it. Every bill cost the same whoever would have to
carry it, and nothing in the government could push back.

## Decisions

Made by the session, as a designer would, and open to the owner's change.

| Decision | Choice | Why |
|---|---|---|
| How many posts | Seven, one for each group of policy areas on the board | Every policy has a minister, and seven rows fit one sheet |
| Who the ministers are | Thirteen invented people; seven in post, six on the back benches | No real person is named |
| What a minister does | Ability 1 to 5 scales the cost in political capital of bills in their areas | One effect, in the currency the player already spends |
| What a minister wants | Each leans to one side; policy moving their way raises loyalty, away lowers it | The player's own bills are the cause, so it can be seen and answered |
| What goes wrong | Below 35 a minister is restless; after three months' warning they resign | Announced, with time to act |
| What the player can do | Replace a minister from the back benches at a stated price | A choice that costs something |
| Without the cabinet | A game that does not name it plays as before | The saved runs do not change |

## Rules and sizes

All sizes are parameters of the mod `models/uk/cabinet`, written by `tools/uk/cabinet.py`.

| Rule | Size |
|---|---|
| Bill cost by ability 5, 4, 3, 2, 1 | ×0.8, ×0.9, ×1, ×1.05, ×1.1 |
| Bill cost with the post empty | ×1.25 |
| Loyalty for each clear move of policy to or from a minister's side | 15, at most 25 in a month |
| Drift back to the minister's own level | 10% a month |
| Restless below | 35 |
| Warning before a resignation | 3 months |
| A resignation | 10 capital, and a fall in support that fades over 6 months |
| A reshuffle | 6 capital; 2 to fill an empty post |
| Loyalty after a reshuffle | The one sacked −20, the new one +10, the rest −5 unless the one sacked was restless |

The ablest ministers start on the back benches with lower loyalty, so the first reshuffle
is a real trade.

## Stages

| # | Stage | Check | Status |
|---|---|---|---|
| S35.1 | The rules: a mod, the engine's `capital_factor`, the generator | `tests/test_cabinet.py`, conformance cases, goldens same | Done |
| S35.2 | The screens: Cabinet sheet, bench, the policy card's cost line, strip and report | `client/tests/cabinet_check.gd` | Done |
| S35.3 | Read cold, fix what was misread | A cold reader; pictures judged in the session | RECORD_PASS2 |
| S35.4 | Verify, record, merge | The whole suite here; CI | RECORD_MERGE |

## Record

RECORD_BODY
