# Stage S20: a second reading, and the first ten minutes

## Context

The owner said on 2026-11-28, after S19 was merged, to keep going, with the writing of code
given to subagents. S19 left a list (its Status, "Seen on the way and left", and the rows
marked Partly), and its reviewers read only still pictures of cards: nobody had yet read the
game in the order a player meets it. This stage does both. Client work, with one scenario
table the engine does not read; no model, engine or bridge change.

The owner's standing rule holds (`docs/PLAN.md`, Decisions): show, don't tell.

## Decisions

| Question | Decision |
|---|---|
| Who writes | Subagents, each with its own files and a brief; the coordinating session reads their pictures, runs the whole suite on the joined work, and writes the record |
| What S19 left | Done first, in two lots: the popups (one helper for one job, no lone-dot history, the headline's units, a compared series on its own scale, a group's pictogram beside its name) and the sheets (Parliament's sections as tabs, one form for a change, the issues' headings from the scenario, a popup placed clear of its node's links, "why it moved" kept up to date) |
| The first ten minutes | A tour, `client/tests/tour.gd`, plays a game from the start screen to election night and photographs each step; a reviewer who has not seen the code reads the pictures in order. It is a tool for people to look at the game, not a check |
| The owner's three open questions | Not decided for him: what a statistic's ring colour says, the top bar's words, the centre's repetition (`docs/PLAN.md`) |
| Speed | The budgets of `client/tests/perf_check.gd` hold unchanged |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S20.1 | What S19 left | Client | Each item done or listed with its reason; every check passes |
| S20.2 | The first ten minutes | Client | The tour runs at two sizes; its findings are listed; what is real is fixed or listed with its reason |
| S20.3 | Verify | All | The whole suite passes on the joined work; pictures read; documents brought up to date |

## Status

| # | Status |
|---|---|
| S20.1 | In progress |
| S20.2 | In progress |
| S20.3 | Not started |
