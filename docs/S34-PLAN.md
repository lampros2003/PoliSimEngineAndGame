# Stage S34: the owner's answers of 2026-12-17

## Context

On 2026-12-17 the owner answered the open decisions on the page and said: "merge all do not
ask for perms to merge merge them, also i made decisions let us see how to proceed now".

From now a finished stage is merged without asking (`docs/PLAN.md`, Decisions).

## Decisions

| Decision | His answer | What was done |
|---|---|---|
| 17 The core vote | None: "this is not waht a core constituency is very bad choice remove this" | Removed (S34.1) |
| 15 The colours | Commons green | Built (S34.2) |
| 19 What to build next | A cabinet | The next stage, S35 |
| 20 How much a pledge counts | About 1.5 points, as built | No change |
| 18 The music | Keep it | No change |
| 16 The first-game guide | Keep it out | No change |
| 8 The licence pages | Proceed on the summaries, at his risk | Recorded |

What "core voter base" should mean, since the built answer was wrong, is asked in the session.
Nothing takes its place until he says.

## Status

| # | Stage | Status |
|---|---|---|
| S34.1 | The core vote removed | Done |
| S34.2 | Commons green | Done |
| S34.3 | Verify, record, merge | Done on 2026-12-17 when CI is green |

## Record

One Opus agent did both in order. The session judged the pictures.

### S34.1 The core vote removed

- Gone from the generators (`tools/uk/voters.py`, `group_laws.py`), the model
  (`politics/core_shares.csv`, `core_vote`), Parliament's "Core" column, the tests and the
  documents. Every month's vote is the fitted model again.
- The slow drift of six groups stays (`tests/test_drift.py`, 9 tests). The scandals keep
  their stated sizes (`tests/test_scandals.py`, unchanged).
- The first month is the same to the last digit. The tests that hold the fit to past
  elections pass. The worst government that could be scripted now falls to 5.8%; with the
  core it stopped at 11.1%.
- Pledges did not move. The four UK runs' hashes were recorded again.

### S34.2 Commons green

- Ground `#eef2ef`, cards white, ink `#0e1f18`. The main colour is Commons green `#00513b`:
  the top bar's line, the plates, the map, the term's arc, the pledge ring. The main button
  alone is despatch-box red `#7f1726`. Links stay blue. Yellow keeps its one meaning. Party
  colours are unchanged.
- Held apart from the marks for better and worse: the main green is darker and bluer than the
  "better" green (lightness 30 against 46), and the button red is darker than the "worse" red
  (28 against 43). Neither main colour is ever text or the mark before a figure. A slider's
  fill and the pulse after a month are ink, because in green they read as "better".
- The splash and the icon were drawn again. `contrast_check` and `focus_check` pass; only
  `plates_check` changed an expectation, the name of the colour.

### S34.3 Verified

By the agent on the whole tree: fmt and clippy clean, the Rust tests, 292 Python tests, 8
recorded runs the same, the client build, the whole client suite. CI is the gate before the
merge.
