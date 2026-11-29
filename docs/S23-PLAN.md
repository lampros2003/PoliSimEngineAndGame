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
| S23.3 | What the first round surfaced | Engine, client | One board for every scenario of a country; the last figures made by hand go through `format.gd`; what each lot saw in the other's files is done |
| S23.4 | Verify | All | Rust format, lint and tests, the behaviour tests, the recorded hashes and the whole client suite pass; documents brought up to date |

## Status

| # | Status |
|---|---|
| S23.1 | Done (2026-11-29). **Plain numbers**: a var or state of unit "1" may carry `plain = true`, or `plain = "hours"` to name what it is measured in; the engine checks the key when a model loads and never reads it, so the dimension checks and every hash are as they were. 55 of the UK's entries are marked (S21 knew of four); the client's guess from a first value is gone. **The election in a save**: the session records the month the House's seats or government changed and the cells before and after; save version 7 holds it (351 bytes), older saves load without it. The count of bills was in a save all along (S21 was wrong about that), so the special case for a loaded game is simply removed. **Several months**: a run of more than one month keeps a copy of the game before it, on the worker thread; afterwards a thread runs the same months again without the bills put in them, and the report's lines carry the bills' part as a month's do |
| S23.2 | Done (2026-11-29). **Colours**: the blocs take Paul Tol's "muted" scheme, each hue kept and darkened to 3 to 1 on card stock; `contrast_check` holds every pair a scenario uses 25 apart for normal sight and 10 for protanopia and deuteranopia (the simulation of Machado, Oliveira and Fernandes, 2009; CIELAB ΔE76). On the old colours it fails three pairs, the reviewer's among them (18.7, 4.2 and 6.8). The House gained a gap between the government and the rest, and each bloc's seats under its band. **Election night** fits at 1366x768 and 1440x900: the plate a square beside the verdicts, the House beside the table. **"Against"** shows where a bill falls or passes by under a tenth of the House. **A policy's history** is drawn once it has a change in it |
| S23.3 | Done (2026-11-29). **One board**: a scenario's `[play]` may say `from = "2025.toml"` and take that file's `[play]`, its own entries laid over it; the three UK scenarios made to test elections and votes now show the game's own board and top bar, and the line copied in the first round is gone. **Figures**: `format.gd` gained `signed` (seats, steps along a stance), `percent_change` and a rule for a plain number's places; the only lines still marked "by hand" are a field's own text as it is typed and a count of hidden pennants. **Also**: a policy's history is steps, not a slope; "326 TO WIN" stands over the House and the counts on one line under it; election night is handed its plate; the guide's words are in `guide.gd` |
| S23.4 | Done (2026-11-29). `cargo fmt`, `cargo clippy` with warnings as errors and `cargo test` pass; the 234 behaviour tests pass (five new, for the plain numbers); every recorded hash is the same, so the simulation is unchanged. `tools/check_client.py` passes whole (38 lines) with the speed budgets as written: a popup open in 82 ms against 120, a month in 41 against this machine's 165, no redraw in an idle second. Checks that gained an expectation: `feel_check` (business confidence "39.0" from the model's mark, and a share at 3.0 still "300.0%", so no guess is left), `full_term` (the end sheet the same after a save and a load), `bills_doing_check` (a run of three months), `bill_vote` (no "Against" on a bill that passes easily; the hung parliament's board has the ten areas and says "GDP"), `contrast_check` (the blocs' colours apart for three kinds of sight). One changed its input: `board_check`'s step for the UK's automatic board ran on `early_election.toml`, which takes the game's board now, and runs on `dog_licence.toml`. New Rust tests: the election in a save and a version-6 save loading without it, several months without their bills (across an election too), `[play] from` and its refusals |

### What was left, and what became of it

| Left by | What | Outcome |
|---|---|---|
| S21 | Whether a statistic is a plain number or a share was guessed from its first value | Fixed: the model says (`plain`), and `tests/test_plain.py` fails, naming the entry and the month, on any unmarked value of unit "1" that leaves a share's range in 36 months of play. Unmarked, 14 of the UK's would trip it; the guess had also been silently wrong for every index near one |
| S21 | A report of several months did not say what the bills did | Fixed: as above; a Rust test holds that with the bills the second run reproduces the game's hash exactly, across an election too |
| S21 | After a load the end of term named neither the election nor the bills | Fixed: the election is in the save; `full_term.gd` saves in month 59, loads, and requires the same end sheet |
| S21 | Two blocs' colours could not be told apart in the House | Fixed: as above, and for readers who do not see red from green too |
| S21 | Election night's table scrolled under its plate at 1440x900 | Fixed |
| S21 | The pointer on a vote named the blocs against on a bill that passes easily | Fixed: only where it falls or is close; `bill_vote.gd` holds both |
| S21 | "Output (GDP)" on the hung parliament's board | Fixed for every UK scenario a player meets (`[play] from`); `bill_vote.gd` requires the ten areas and "GDP" there |
| S22 | Seats, a per cent change and the steps of a stance were formatted where they are shown | Fixed: through `format.gd`; the design lint lets through three lines now, where it let through sixteen |
| S22 | A policy that never changed still drew its history as a flat line | Fixed |
| S22 | The guide's own words were in `main.gd` | Fixed |
| This stage | An index near one changed its places as it crossed one ("0.98", then "1.0"), and "Price level 1.0" hid a rise of three per cent | Fixed: a plain number has two places below ten, one from ten, none from a thousand; beside its figure a change keeps the figure's places, and takes one more rather than read "0.0" |
| This stage | A policy's change was drawn as a slope across a month | Fixed: a setting is a step |
| This stage | On election night's narrower House some counts dropped to a second line | Fixed |
| This stage | A test of the runner failed two times in three: the server had stopped before the test wrote to it | Fixed: a broken pipe on that write is no fault; what the server said is still checked |

**Seen and left**, with the reason: the measure a plain number is in ("hours", "micrograms a cubic metre") is said only where a figure's unit words already are ("Why it moved"), because the headline, the board and the report carry no unit words for any figure and the line under a headline already names it; `dog_licence.toml` and `wealth_tax.toml` keep the automatic board, being the engine's and the example mod's tests (and `board_check` needs a UK scenario without a board); an election that left every seat and the government exactly as they were would not be recorded (it does not happen in the UK model); the months without their bills also leave out a scenario's own scripted changes, as the one month did; in "Why it moved" a plain number's rows have one place more than its headline's change, as points do; saves made before this stage load as migrated, since the model's files changed.
