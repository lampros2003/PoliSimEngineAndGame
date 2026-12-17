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
| S35.3 | Read cold, fix what was misread | A cold reader; pictures judged in the session | Done |
| S35.4 | Verify, record, merge | The whole suite here; CI | Done on 2026-12-17 when CI is green |

## Record

One Opus agent built the stage end to end in two passes. The session judged the pictures and
one cold reader read them.

### S35.1 The rules

- The cabinet is a mod of the UK model (`models/uk/cabinet`), written by
  `tools/uk/cabinet.py`. The scenario's `[play.cabinet]` adds it in the game only, so the
  eight saved runs are the same to the last digit.
- The engine gained one thing: a lever's `capital_factor`, which scales a bill's cost.
- Seven posts, not six: the Foreign Secretary was split out so trade and defence have a
  minister.
- The Chancellor starts with ability 4, not 5. With 5 the two large bills in
  `contrast_check` no longer ran the capital short, and the ablest ministers are better
  placed on the back benches.
- A scandal now names a minister. Letting them go empties the post.
- Loading a saved game dropped the picks made since the last month. `take_params` now
  carries them across (a Rust test holds it).

### S35.2 The screens

- A Cabinet button on the top bar (key C). Each row: roundel, ability dots, a loyalty gauge
  with the restless line, the side, the effect on bill cost, and Replace or Appoint.
- The bench view shows the same figures, the price with the coin, and the knock to the
  others. A change waits until next month with Undo, and the top bar's capital counts it.
- The policy card names the minister's part in the cost ("Helen Marsh −4.1").
- The strip warns ("Chancellor may resign in 3 months"). The month's report has a Cabinet
  section.

### S35.3 Read cold

The reader understood the sheet, a reshuffle and a resignation. It could not say what moves
loyalty (40% sure of any cause). Pass 2 fixed that with figures, not sentences:

- The policy card shows what the waiting bills do to each minister next month ("Marsh
  loyalty −16 · Whitlock +16"). The figures are the model's own, from one month run ahead
  on a fork (the bridge's new `request_next_month`).
- The sheet shows last month's move beside each loyalty figure, and "→ 42" with a ghost
  mark on the gauge while anything waits. The stretch below the restless line is tinted.
- The cost column is headed "Bills" with the coin. A price in the report is a signed loss
  ("−10.0"). A month that ends lower says "Lost 3.4", not "Earned −3.4".
- All six bench rows fit at 1366x768.

### S35.4 Verified

Run in the session on 2026-12-17: `cargo fmt` and `clippy` clean; 159 Rust tests; 304 Python
tests; the eight saved runs the same; the client built; 38 client checks, `cabinet_check`
among them.

### Left for later

- A minister cannot move from one post to another; only appoint and Undo.
- No check takes a minister below the restless line through a waiting bill. The check holds
  that the mark follows the rule.
- `capital_check` and `dilemma_check` changed their expectations, because the Chancellor
  now makes tax bills cheaper. Neither was weakened.

