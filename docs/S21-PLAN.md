# Stage S21: the rest of the game, and three things under the hood

## Context

The owner said on 2026-11-29, after S20 was merged, to work as much as possible and to set up
a page of every open decision. S20 read the first ten minutes; nobody has yet read a whole
term, a hung parliament, a mod, the second country or the windows at their extremes. And
three faults the client could not mend alone have been carried forward: a loaded game shows
no households until a month runs (since S17), a situation cannot show how near its trigger
is (S19), and the month's report cannot tell the player's doing from the drift (S20).

The owner's standing rules hold (`docs/PLAN.md`, Decisions): show, don't tell; open material
before our own; subagents write the code.

## Decisions

| Question | Decision |
|---|---|
| The open decisions | One file, `docs/DECISIONS.md`, and the same list as a page the owner answers by clicking; an answer there is a record, acted on when he says so. None is decided for him |
| The three faults | Mended where they live, in the bridge and the engine's catalogue, each with a test that fails without it. No recorded hash may move: none of them changes the simulation |
| The rest of the game | The tour grows parts (`--part=term`, `hung`, `other`, `sizes`); a reviewer who has not seen the code reads the pictures; what is real is fixed or listed with its reason |
| Speed | The budgets of `client/tests/perf_check.gd` hold unchanged; anything the report learns about the player's doing arrives after the month shows, on a thread |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S21.1 | The decision page | Docs | `docs/DECISIONS.md` and the page list every open decision with its options and what stays if nothing is said |
| S21.2 | Under the hood | Bridge, client | Households show straight after a load; a situation's popup shows its statistic against its trigger; the report says what the bills did, or the plan says exactly why it cannot yet |
| S21.3 | The rest of the game | Client | The tour's new parts run; the findings are listed; what is real is fixed or listed with its reason |
| S21.4 | Verify | All | Rust format, lint and tests, the behaviour tests, the recorded hashes and the whole client suite pass; documents brought up to date |

## Status

| # | Status |
|---|---|
| S21.1 | Done (2026-11-29). Eleven open decisions, each with its options, what stays if nothing is said, and a recommendation where there is one. The page keeps his answers; it was read back empty after publishing |
| S21.2 | In progress |
| S21.3 | In progress |
| S21.4 | Not started |
