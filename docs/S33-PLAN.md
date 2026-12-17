# Stage S33: pledges

## Context

On 2026-12-17 the owner merged S21 to S32 and said: "merge all and keep going hard to the best
of your ability making rucursive improvements conserving tokens and polishing according to
best game design practice before delegating to the subagents think: what would a top
proffesional do here?"

S32's games reviewer called the game "a polished prototype or a data tool, not yet a game":
a term has no aim of the player's own beyond staying in office. Decision 19 put three ways
forward to the owner, with pledges recommended. He has not chosen, and said to keep going, so
this stage builds the recommended one. It can be turned off in the scenario.

## Decisions

| Question | Decision |
|---|---|
| What a pledge is | A promise about one statistic the player can see on the board: a target to reach by the election (for example the NHS waiting list below a figure). It is measured by the engine, never by the client |
| The choice | At the start of a term the player picks three of about eight offered. The targets are hard but within reach: set from what the model can do in a term, measured, not guessed. Picking is a real choice: pledges pull against each other and against the Budget |
| Progress in view | The pledged statistics wear a mark on the board. A small tracker shows the three, each with how far it has come and whether it is on course. The month's report says when one turns |
| Stakes | A kept pledge helps at the election and a broken one hurts, by a stated size, through the model's own approval. Shown before the choice is made. No hidden rule |
| Fairness | No pledge is impossible or free at the start. A test holds both over the offered set |
| Show, don't tell | No note explains pledges. The sheet shows the target, where the figure stands, and what is at stake, in figures |
| Tokens | One Opus agent builds engine, model and screens in order; the session plans, judges pictures and verifies. One cold reader at the end |

## Stages

| # | Stage | Done when |
|---|---|---|
| S33.1 | Model and engine: the offered set, targets, the measure, the stakes | Tests hold that each target is reachable and not already met, and that kept and broken pledges move the election by the stated size; recorded runs with no pledges are the same |
| S33.2 | Screens: the choice, the marks, the tracker, the report, election night | Pictures show each; checks hold each |
| S33.3 | Judge, fix, verify, record | A cold reader says what the player is aiming at and whether it is going well; the whole suite and CI pass |

## Status

| # | Status |
|---|---|
| S33.1 | Done |
| S33.2 | Done |
| S33.3 | Done on 2026-12-17: verified here, and CI green on commit `07163e8` (all six jobs) |

## Record

One Opus agent built it in three passes. The session judged the pictures after each, and a
Sonnet reader saw the second pass cold.

### S33.1 The model

- **Eight pledges** in the UK scenario (`models/uk/pledges.toml`, `[play.pledges]`), each one
  statistic with a target for the election:

| Pledge | At the start | Target |
|---|---|---|
| NHS waiting list | 7.45m | 6.5m |
| Poverty | 19.8% | 19% |
| Child poverty | 21.3% | 18.5% |
| Homes built | 221,000 | 250,000 |
| Crime | 9.20m | 8.9m |
| Emissions | 478m tonnes | 414m tonnes |
| Net migration | 739,000 | 650,000 |
| The deficit | £148.6bn | £140bn |

- **Targets by measurement.** Doing nothing meets none. A modest plan of real policies meets
  each, with progress of 1.11 to 1.35 of what is asked, on four seeds.
- **The stakes.** A pledge kept adds to the player's party in the voters' choice and one
  broken takes away, over the last twelve months before the election, in full in its month.
  Measured: kept +1.51 points, broken −1.48, three broken −4.19.
- **On course** means on or above the straight line from start to target. There is no
  verdict in a term's first six months, which covers the model's lags, and a turn is reported
  only after two months running.
- **A second term.** After an election won the player picks three again. Each target is where
  the statistic then stands plus the change the first term asked for. These are not measured
  for reach as the first term's were.
- With no pledges the effect is nil: all 8 recorded runs are the same. Valmora has none.
- The engine gained two calls, `open_with_params` and `Session::set_params`, also in the
  bridge and `serve`. A save keeps the pledges.
- Tests: `tests/test_pledges.py` (14), two Rust tests.

### S33.2 The screens

- **The choice.** A sheet at the start of a term: each row a statistic, where it stands, where
  it is heading, the target, and the vote at the election if kept or broken. Three are picked.
- **The tracker**, upper left of the board: the three, each with a gauge, a tick for where it
  should be by now, and "On course" or "Off course" with the game's marks. A row opens the
  statistic's card, which shows the pledge. A pledged statistic wears a ring on the board.
- **The month's report** opens under the tracker and says when a pledge turns.
- **Election night** lists each pledge as kept or broken with its points.
- Check: `client/tests/pledges_check.gd`.

### S33.3 Judged and verified

Found in the pictures by the session and changed: every pledge was "off course" in the second
month; the report covered the tracker; pledges ended at the first election; the card did not
show the target.

The cold reader said what the first screen asks and what is at stake (90% sure), what the
player aims at in play and how it is going (80%), and what happened at the end (85%).
Misread, and changed: a coalition's seats did not visibly add up ("303 + 19 + 4 = 326 seats"
now); "+1.5 pts" did not say of what ("Your vote at the election" now); the new-term sheet
opened over the old report. Not changed: the reader could not tell from still pictures how
to act on a pledge. The statistic's card lists what moves it, one click from the tracker.

| Check | Result |
|---|---|
| `cargo fmt`, `cargo clippy` | Clean |
| `cargo test --release --workspace` | 158 tests in 32 suites pass |
| `python3 tools/run_tests.py` | 297 tests pass (1 skipped) |
| `python3 tools/record_goldens.py --check` | All 8 the same |
| `python3 tools/check_client.py` | All 37 checks pass |

Left for the owner (`docs/DECISIONS.md`, 20): the size of the stakes, and whether pledges are
the right aim at all (19).

