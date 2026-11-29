# Stage S23: what the last two stages left

## Context

S21 and S22 each ended with a list "Seen and left": faults that were real but belonged to
another lane, or needed the engine, or were small beside the rest. The owner's word of
2026-11-29 was to work as much as possible. This stage takes those lists and clears what can
be cleared without a decision of his.

His standing rules hold (`docs/PLAN.md`, Decisions): show, don't tell; open material before
our own; subagents write the code. The rules of one design hold (`docs/DESIGN.md`).

## Decisions

| Question | Decision |
|---|---|
| A plain number or a share | The model says which. The client's guess from a statistic's first value (S21) goes, and a check fails on a statistic the model has not said it for |
| What a save keeps | Whatever the end of a term shows: the election's verdict and the bills passed and voted down. Older saves still load |
| The simulation | No recorded hash may move: nothing here changes what the engine computes |
| Colours of the blocs | From an open palette made to be told apart by readers who do not see red from green, and a check that holds every pair apart for them too |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S23.1 | Under the hood | Model, engine, bridge, client | The model marks its plain numbers and the guess is gone; a loaded game's end of term is whole; a report of several months says what the bills did, or the plan says exactly why not |
| S23.2 | The client's leftovers | Client | The blocs' colours; election night without a scroll at 1440x900; a vote's "Against" only where it matters; no history drawn for a policy that never changed; the hung parliament's board with the short names |
| S23.3 | Verify | All | Rust format, lint and tests, the behaviour tests, the recorded hashes and the whole client suite pass; documents brought up to date |

## Status

| # | Status |
|---|---|
| S23.1 | In progress |
| S23.2 | In progress |
| S23.3 | |
