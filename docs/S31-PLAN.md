# Stage S31: speed, bugs, look and text

## Context

On 2026-12-16 the owner asked for a pass over the whole game with three aims. In his words:

1. "speedup, achieving maximum code efficiency where possible"
2. "bugfixing, ensuring correct and responsive behaviour"
3. "appearence and text, modify and improve the games appearence, making it more sleek,
   getting a uk style color scheme instead of the basic and simple orange, and making sure
   to show not tel, removing annoyinhg popups that expliang the backend etc., do not use
   'interesting' phrases and be wary of juxtaposiition, its a bad habit, try to use simple
   language."

He asked for Opus agents at medium effort on the parts of the code where they are needed,
Sonnet agents where they are enough, and for the session to judge the result and repeat
until no more can reasonably be done, then report.

Stage S30 (scandals, a core vote, drifting groups) had only just started when its agents
were stopped by a usage limit on 2026-12-13. It is paused. It is built after this stage, on
the new look and the faster engine.

## Decisions

| Question | Decision |
|---|---|
| Order of work | Waves. In each wave every agent owns its own files, so no two agents edit the same file |
| Engine speed | Results must stay the same to the last bit. The recorded hashes (`tools/record_goldens.py --check`) are the test. A change that alters any hash is dropped |
| Bugs | Each bug gets a test that fails before the fix and passes after it |
| Colour | A scheme drawn from Westminster and British public design. Candidates are rendered on the real screens first and one is chosen from the pictures. Text contrast (4.5 to 1) and the colour-blind checks still hold |
| Popups and notes | Text that explains how the simulation computes is removed from the screen. The model's documents keep it |
| Words | Short plain sentences. No ornate phrasing. No setting of one thing against another for effect. This holds for the game's text, comments and reports |
| Checks | A check that asserts an old colour or wording is updated to the new one. No check is removed or weakened |

## Stages

| # | Stage | Agents | Done when |
|---|---|---|---|
| S31.1 | Engine speed | Opus | Time per month is lower, every hash is the same |
| S31.2 | Client bugs and response | Opus | Each bug found has a check; the client suite passes |
| S31.3 | Look: survey and candidates | Opus | Two or three colour schemes shown on real screens; a ranked list of changes for a cleaner look |
| S31.4 | Text: survey | Sonnet | Every string a player can read is listed with its file; the ones to cut or reword are marked |
| S31.5 | Tools and tests: survey | Sonnet | Bugs and slow steps in the Python tools and tests are listed |
| S31.6 | Look: build | Opus | The chosen scheme and the cleaner look are in the game; contrast and colour-blind checks pass |
| S31.7 | Rust bugs: engine, bridge, command line | Opus | Each bug found has a test; all Rust tests pass |
| S31.8 | Text: build | Sonnet, Opus | The marked strings are cut or reworded in the client and the models |
| S31.9 | Client speed | Opus | Opening, closing, a month and a year take less time; the speed check passes |
| S31.10 | Judge and repeat | Session, Sonnet readers | Pictures reviewed; readers who see only pictures understand the screens; remaining faults fixed |
| S31.11 | Verify | Session | Rust format, lint and tests; Python tests; hashes; the whole client suite; documents updated |

## Status

| # | Status |
|---|---|
| S31.1 | Done |
| S31.2 | Done |
| S31.3 | Done |
| S31.4 | Done |
| S31.5 | Done |
| S31.6 | Done |
| S31.7 | Done |
| S31.8 | Done |
| S31.9 | Done |
| S31.10 | Done |
| S31.11 | Done |

### S31.1 Engine speed

All eight recorded runs give the same hashes as before.

| Measure | Before | After |
|---|---|---|
| Work per month (processor instructions, UK 2025, one thread) | 427 million | 320 million |
| Work to start (load the model, no months) | 1.24 billion | 0.88 billion |
| Load the model and build the simulation | 76.7 ms | 54.3 ms |
| One month, one thread | 32.4 ms | 26.3 ms |
| Forecast of 12 months, one thread | 781 ms | 670 ms |
| Load a save | 176 ms | 131 ms |
| Open a session | 86.0 ms | 61.0 ms |

What changed:

- `vm.rs`: constant columns, `coord()` and lookups are read in place. Before, each was copied
  into a register for every block. Integer add, subtract and multiply each have their own
  loop. Compare and convert choose their mode once a block. Tax bands are worked out a block
  at a time, with the adds in the same order. A column is written once and is not set to
  zero first. That last change uses the crate's one `unsafe` block.
- `model.rs`: money text is parsed in one pass. The CSV reader copies runs of text. A hash
  map finds members.
- `compile.rs`: the domain map is built with counters and no division.
- `sim.rs`: text columns are converted in parallel when the simulation is built.

Tried and dropped: smaller blocks (no clear gain), processor-specific instructions (they
need build flags), skipping constant columns in snapshots (small gain).

### S31.2 Client bugs

Ten bugs fixed. `client/tests/state_check.gd` has a case for each. It fails on the old
scripts and passes on the new ones. It is in the client suite.

1. A double click on a board node opened the card and shut it again. It now stays open. The
   date and the report had the same fault.
2. The mouse wheel over a policy's slider changed the setting and put a bill to the Commons.
   The wheel now scrolls the card.
3. A card stayed off screen when the window was made smaller. It now moves back inside.
4. A sheet stayed open, with a script error, when the control that had the keyboard had been
   freed. It now closes.
5. When one run of months held both an election and the end of the term, election night was
   never shown. It now shows first.
6. After a game of Valmora and then a UK game, Parliament logged 12 errors about freed
   objects. The list is now rebuilt from live objects.
7. Loading a game left the old game's question, report or dialog on screen. They are now
   closed.
8. Undo of a waiting change left the old "In a year" figures on the card. They now go.
9. New game on the end-of-term sheet left an unsaved game without asking. It now asks.
10. The board drew arrowheads with invalid corners when it had no size. They are skipped.

Left for later stages: the bridge accepts an answer to a question that is not open (S31.7).
A press of Next month in the 50 to 110 ms after a month is dropped (S31.9).

### S31.3 Look: survey

Three schemes were rendered on the real screens and compared with the old one: Whitehall
(white and black, after GOV.UK), Commons (green and despatch-box red) and Union navy. Commons
was rejected because its green and red are the game's colours for better and worse. Union
navy was chosen:

| Role | Colour |
|---|---|
| Ground | #f2f4f7 |
| Cards | #ffffff |
| Text | #0f1d33 |
| Main button, line under the top bar | #012169 (Union flag blue) |
| Links | #1d5fa8 |
| Waiting, questions | #ffd200 (road-sign yellow), always with a dark edge |
| Better, worse | unchanged |
| Party colours | unchanged |

The contrast check and the fold check pass on it. The survey also ranked 19 changes for a
cleaner look. S31.6 builds the scheme and 16 of them.

### S31.4 Text: survey

2,668 strings a player can reach were listed with the file to edit. About 600 were marked.
The main findings:

- Almost every policy and statistic showed its whole model note as a tooltip. The notes end
  with sources and with remarks on how the figure is computed.
- The guide is five popups that explain the screen.
- The question sheets hold the longest text. Many sentences join three clauses.
- A few labels use finance terms ("Gilt yield") or set two things against each other
  ("The state against the market").

Decisions for the build (S31.8): no tooltip shows a model note; the guide is removed;
tooltips stay only on controls with no words, as a name and a key; questions and situations
are rewritten in short sentences with every figure kept.

### S31.5 Tools and tests

Built by the same agent after its survey:

- `tools/check_client.py`: a check is stopped at its first script error and at a time limit.
  Before, a failed check hung for 15 minutes. Each check has its own data folder. Before,
  checks wrote to the player's own settings file. All checks now fail on a script error;
  twelve did not. Each check's time is printed. `--jobs N` runs checks side by side.
- `tools/run_tests.py` runs the Python tests in parallel groups: about 60 s where the
  serial run takes 130 to 165 s.
- `tools/make_valmora.py`, `make_cohort.py` and `make_raking.py` write exactly what is
  committed, and `tests/test_generated.py` holds that. Before, running `make_valmora.py`
  would have deleted part of a scenario.
- `tools/break_files.py` sets its memory limit without `preexec_fn`, which is unsafe with
  threads. Its test takes 3 s where it took 15 s.
- CI keeps the Rust build cache between runs.

### S31.6 Look: build

The Union navy scheme is in the game. The ochre is gone from every screen.

- The ground is one flat light grey. Cards are white with a hairline edge and a soft shadow.
- The main button is navy with white words. "Next month", "3 mo" and "1 yr" are one
  segmented control.
- Plates (the start screen, questions, election night) are flat navy with white icons.
- Yellow is kept for one meaning: something waits for the player. It always has a dark edge.
- Column heads are in sentence case. Small capitals stay for section heads.
- A card fades in and rises 8 px in 80 ms. The veil behind a card is lighter.
- Sliders have a round handle and a navy fill.
- The icon and the splash picture are redrawn in navy.

`docs/DESIGN.md` rules 12, 13 and 15 name the new colours, and rule 30 ("Flat and light") is
new. The contrast check holds 89 pairs (the raised panel ground went with its colour).

### S31.8 Text: build

- The first-run guide is removed, with its Menu item and its setting.
- No tooltip shows a model note. A control with no words keeps a short name and its key.
- Notes that explained how a figure is worked out are removed from cards.
- The Menu no longer lists "Reload model". F5 reloads the files, for people who write mods.
- Labels are plain: "For" and "Against", "Share of voters", "Government borrowing rate",
  "State or market", "Liberty or order".
- 62 texts of questions and their answers and 12 situations are rewritten in short
  sentences. Every figure is the same.
- The UK model's text is changed in `tools/uk` and its templates, and the files are
  regenerated. `tests/test_generated.py` holds that.

Checks that named the old words were changed to the new words: `feel_check`, `tour`, `look`,
`contrast_check` (the guide's six lines), `start_screen`, `capital_check`, `bill_vote`,
`dilemma_check`, `policies_check`, `people_check`, `reload_run`.

### S31.7 Rust bugs and bridge speed

The agent first reviewed the speed work of S31.1. The one `unsafe` block is sound and the
fast paths agree with the slow ones at their edges.

Bugs fixed, each with a test:

1. The bridge accepted an answer to a question that was not open. The screen showed "Your
   answer to ..." until the worker dropped it. The bridge now refuses it with the engine's
   words.
2. `polisim serve` stopped on a line that was not UTF-8. It now answers with an error and
   goes on.
3. After every month the worker copied the month before, to run it again without the
   player's bills, even when no bill took effect. The screen waited 8 to 26 ms for it. The
   copy is now made only when a bill took effect.
4. The bridge could panic when a reloaded model's catalogue came before the month's cells.

Speed, with the effects table running:

| Measure | Before | After |
|---|---|---|
| A month, request to reply | 63 to 122 ms | 38 to 64 ms |
| Engine free after that month | 86 to 152 ms | 38 to 64 ms |
| A copy of the game to look ahead with | 6.5 ms | 2 ms |
| Model copy on open, load and reload | 7 ms | 0 (shared) |
| The effects table, 84 levers by 12 months | about 11 s | about the same |

- A look ahead stops inside a month when a new request comes. Before, it finished the month.
- A slider dragged starts one effects table when the drag ends. Before, each step started one.
- The look-ahead threads run at low priority on Linux and use every core.

Left: the effects table itself. Two thirds of a month's work is in values a lever reaches
in the same month, so a table that works out only what a lever reaches would save a third at
most, for a large change to the engine. `serve` accepts `step N` for any N.

`tools/build_client.py` now puts the new library in place in one step. A copy over the old
file crashed any game that had it loaded.

### S31.9 Client speed

Measured in the client at 1920x1080 with the new engine library, in milliseconds:

| Step | Before | After |
|---|---|---|
| The refresh after an engine event, sheets shut | 13.2 | 3.4 |
| A lever change, the call | 15.7 | 6.2 |
| Opening the Parliament card, the call | 15.6 | 3.5 |
| Opening the Budget, the call | 14.0 | 5.7 |
| The board's base layer, drawn | 9 to 14, on every hover | under 1, on layout only |
| Pointer onto a node, to the frame drawn | 88 | 47 |
| New game, to the board with month one | 700 | 594 |

- The refresh does work for a sheet only while the sheet is open.
- The board draws its base layer once per layout and keeps its shaped label lines.
- A press of "Next month" while the engine was busy was lost. It is now kept and run.
  `state_check` case 10 holds it.
- A loaded game laid out its board afresh, so labels sat in other places than before the
  save. The layout now depends only on the game's start and the policies brought in since.
  `state_check` case 11 holds it.

### S31.10 Judge and repeat

Three readers who had never seen the game were given only pictures (two) or only the model's
words (one). Both picture readers called the navy look clean and understood a question's
sheet at first sight. What they misread or found careless went to a second pass:

- Look, pass 2: mixed approval on the group wheel is slate blue, so yellow means one thing.
  The Budget's head is lighter and its last row is named "Budget balance". Every plate is
  navy. A disabled main button is grey with readable words. A report's bill rows share one
  grid. The map marks the place under the pointer. A mod's row no longer shows its version.
- Text, pass 2: 20 leads made plainer; "permanently" for "for good"; situations name
  January 2025; a few answer and policy labels made clear.
- Checks that still expected old words or capitals were found by running the whole suite on
  a clean copy: `migrate_check` and `full_term`.

The readers also asked for things that were weighed and left: the board's many labels (the
genre's board; pointing fades the rest), party colours (the parties' own), "Put to the
Commons" (the usual phrase), and the popup over the wheel's centre.

A third pass took the rest of what the readers found, and two faults found on the way:

- The month after a change of government, the report and the top bar compared the new
  government's backing with the old one's ("The young: coalition +37.3 pts"). Rows that
  measure backing now show no change for that month. A case in `bill_vote` holds it.
- A press of "Next month" kept while the engine was busy could run a month under election
  night or the end of the term. It is dropped there. `state_check` case 12 holds it.
- A report row says "from your bills". The search list's last head is "Other statistics".
  The vote count on a policy card has "Commons" before it. The Menu's help lists F5,
  "Reload files".
- A card builds its hidden parts ("More settings", a shut fold) when they are first opened.
  The Income tax card has 101 nodes where it had 189. The Pensioners card has 45 where it
  had 103.
- The card fade is 80 ms where it was 120. The sign for "more below" is a chevron in a white
  circle. The group wheel's tile edges and empty track are lighter.

A fourth reader was then shown 73 pictures of the finished game. Five things that reader
found went to a fourth pass:

- The Parliament sheet still compared the two governments the month after a change of
  government ("Scotland +50.1 pts"). Approval and Coalition now show no change there, and the
  Change column reads "–". A case in `bill_vote` holds it.
- A card opened from a Budget line covered half of the strip row under the top bar. A card
  now starts below that row. `state_check` case 13 holds it.
- Out of office, the main button was a grey "Next month" and the only way on was the Menu.
  It now reads "New game" and goes to the start screen. The Space key, the month key and a
  kept press start nothing. A case in `politics_check` holds it.
- With a coalition, shares by place pass 50%, and the map gave every place its darkest tone
  under a key that ended at "50%". The tones and the key then run to 100%. A case in
  `map_check` holds it.
- The board's tooltip said "measuring its effects…" while the effects table was worked out.
  The words are removed. `state_check` case 14 holds it.

What the fourth reader named and was left: the half-French game and Valmora's test note (the
owner's decisions 12 and 13), the search field over the Budget figure while a word is typed,
a coalition partner voting against a bill in the test scenario (the model's doing), and the
board's many labels.

### S31.11 Verify

Run on the finished tree:

| Check | Result |
|---|---|
| `cargo fmt --all --check` | clean |
| `cargo clippy --workspace --all-targets --release -- -D warnings` | clean |
| `cargo test --release --workspace` | 153 passed |
| `python3 tools/run_tests.py` | 252 passed, 1 skipped |
| `python3 tools/record_goldens.py --check` | all 8 runs the same |
| `python3 tools/check_client.py` | all 36 checks pass, the speed check among them |
| CI: engine, client and benchmark, on Linux and Windows | all six jobs pass, on the second run |

The eight recorded runs give the same hashes as before the stage. The speed work changed no
result.

CI ran for the first time in this stage on the finished tree. Its first run failed in one
job, the engine's tests on Windows. A test added in S31.1 compared the new rounding with the
platform's `round_ties_even` bit for bit on random bit patterns. Windows' maths library sets
the quiet bit of a signalling not-a-number, and Linux's gives the value back as it is. The
test now says so. The engine was not changed, and arithmetic never makes such a value. The
second run passed all six jobs, the recorded hashes on Windows among them.

The speed check, run twice on the game as it was before the stage and twice on the finished
game, on the same quiet machine, in milliseconds:

| Step | Before | After |
|---|---|---|
| A year (12 months) | 470, 450 | 386, 366 |
| The look ahead for a question | 368, 354 | 313, 312 |
| One month | 34, 41 | 42, 42 |
| Opening a card | 82, 88 | 78, 86 |
| Closing a card | 39, 40 | 41, 35 |
| A keystroke in search | 2.8, 2.3 | 2.1, 2.3 |

A year is about a sixth quicker and the look ahead about an eighth. One month, opening and
closing measure the same in this check: they are bounded by whole frames, and opening now
includes the 80 ms fade. The tables under S31.1, S31.7 and S31.9 give the times of the work
itself.

### Left

- The effects table is still about 11 s of background work after a new game or a reload. It
  no longer slows a month.
- Start-up spends 650 to 700 ms compiling scripts.
- The top bar's Budget and Parliament buttons have no words. Two more readers asked for
  them. With words the bar needs 2,111 px at the 1920 size, and 1,932 without. This is the
  owner's open decision 2 in `docs/DECISIONS.md`.
- The income tenths are still named "Decile 2" to "Decile 9". The new names need a change
  in `tools/check_client.py` and `tools/uk/make_rules.py`.
- A scenario whose first parliament is shorter than `[play] term` shows the term's length in
  its election month. Only the test scenario `hung_parliament.toml` does this. The fix needs
  a bridge call for a parameter's value.
- In an election month that changes the government, the board's word for a group's share
  ("Approval" or "Coalition") is the new government's while the figure is the old one's.
- The client's own words stay English when a model's language is French.
- `serve` accepts `step N` for any N. `PoliSim.close()` runs queued requests first.
- Godot warns once at start-up about anchors in `focus.gd`.
- The tour's picture 17 ("next month running") is taken after the month has finished.
- On the wide map key, "80" and "100%" sit close together.
- At the end of the term the main button stays "Next month": "Carry on" runs more months.
