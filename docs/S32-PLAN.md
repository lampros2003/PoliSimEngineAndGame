# Stage S32: the answers on the decision page

## Context

On 2026-11-30 the owner answered twelve decisions on the page (`docs/DECISIONS.md`). On
2026-12-16, asked in the report of S31, he said: "yes build the page answers then resume S30
go on all no need for translations we go full english screw translation for niow screw
accesability features too, we focus on gameplay nad appearence".

This stage builds those answers. Stage S30 runs beside it (`docs/S30-PLAN.md`).

While it was being planned he added: "nice keep going focus and follow proper game design
principles". That is a standing rule from now (`docs/PLAN.md`, Decisions) and holds for both
stages.

## Decisions

| Question | Decision |
|---|---|
| Translation | The game is English. The language choice leaves the start screen. No translation work is done. The language files and their tests stay as they are |
| Accessibility | No new accessibility work. The checks that exist still have to pass. Where one blocks a change to the look or the play, its expectation is changed and the record says so |
| What comes first | Gameplay and appearance, judged from pictures of the running game |
| Game design | Every change is held to these: an action is answered at once on screen; a choice costs something; the goal and the distance to it stay in view; chance is announced, fair and answerable; there is no dead end; nothing punishes without a way back |
| A ring's colour (decision 1) | Plain: every statistic's ring in one ink. Green and red stay on the badge that says it rose or fell. This is the client's default. A scenario can still ask for colour by kind |
| The board's centre (decision 3) | Approval and the election only. Political capital stays on the top bar |
| Each game different (decision 4) | A new seed each new game, kept in the save. The checks pass a fixed seed, so nothing recorded moves |
| Finish (decision 5) | All three he ticked: motion when a month turns, a paper texture under the board, and music or ambient sound |
| The texture | Made from the engine's own noise, kept faint, so the flat look of S31 stays |
| The music | An open-licence piece (CC0 first), looped low, with a setting in the Menu. Its credit goes in `client/sounds/CREDITS.md` |
| The second country (decision 12) | Valmora leaves the start screen. The checks still load it by its path |
| The French choice (decision 13) | Hidden, with the language choice as a whole |
| Marks, top bar (decisions 14, 2) | As now: the marks stay, figures come first |
| Who builds | Opus agents write the code, each owning its own files. Sonnet agents do documents and cold reading. The session plans, judges pictures, runs the whole suite and writes the record |

## Stages

| # | Stage | Files | Done when |
|---|---|---|---|
| S32.1 | The board: plain rings, the centre, motion, the texture | `web.gd`, `key_page.gd`, `palette.gd` | Pictures show plain rings, a centre with approval and the election, a faint grain; a month's change moves into place |
| S32.2 | The shell: a new seed each game, the start screen, music | `main.gd`, `start_screen.gd`, `sound.gd`, the bridge | Two new games differ in their chance events; a loaded game plays on as it would have; the start screen offers one country and no language; music plays and can be turned off |
| S32.3 | Judge and repeat | Session, Sonnet readers | Pictures reviewed; faults fixed |
| S32.4 | Verify | Session | Rust format, lint and tests; Python tests; hashes; the whole client suite; CI; documents and the decision page updated |

## Status

| # | Status |
|---|---|
| S32.1 | Done |
| S32.2 | Done |
| S32.3 | Done: three cold readers, then one pass of fixes by four agents and a second by one |
| S32.4 | Done on 2026-12-17: verified here, and CI green on commit `a687035` |

## Record

### S32.1 The board

- **Rings.** Every statistic's ring is plain by default (`Web.plain_rings`). A scenario can
  still ask for `rings = "kind"`. The key page follows. Checks: `board_check` (every ring whole
  and plain), `feel_check`.
- **The centre.** Approval, its change, and the months to the election. Political capital is
  gone from it and stays on the top bar. The inside of the centre's rim fills from the top as
  the term passes, so the distance to the election is drawn as well as written. Check:
  `feel_check`.
- **Motion.** When a month turns, the group gauges, the statistics' figures, the badges, the
  approval figure and the rim move to their new values over 0.35 s (cubic ease out). Nothing
  waits for it. A month that comes mid-move starts from what is on screen. A run with no
  display skips it. At rest the board redraws nothing. The top bar's figures count the same
  way (S32.2).
- **The paper.** A faint grain lies over the ground (`Palette.paper_grain`, a 256 px tile made
  once from the engine's own noise, at most 4.5% ink). Cards stay white.
- Pictures judged: the board with a change waiting, the key page, and one month's change in
  three frames. They read well.
- Found in the pictures and passed to S32.3: the pulse on a statistic that moved much was
  drawn in the yellow that means "something waits for you".

### S32.2 The shell

- **A new seed each game.** `Session::open_seeded` (engine and bridge). A new game draws a
  seed; the save keeps it, so a loaded game plays on as it would have. Scripted runs and the
  checks keep the scenario's seed unless `--seed=N` is given, so nothing recorded moved.
  Tests: `a_seed_of_its_own_gives_another_game_and_its_save_keeps_it` (Rust), `state_check`
  cases 15 and 16.
- **The start screen.** No language choice. One country, shown as its name and summary, so
  there is no list of one. Valmora is marked `listed = false` in its scenario (`[play]`); the
  bridge leaves unlisted scenarios off the list, and the checks load it by its path. Tests:
  `listed_is_true_or_false`, `valmora_is_not_listed_and_the_uk_is`, `start_screen`,
  `language_check`.
- **Music.** "Waiting II" by Kistol (Joseph Gilbert), CC0, from opengameart.org, looped low
  under the game. A "Music" switch in the Menu; it follows the Volume setting; silent with no
  display. Credit in `client/sounds/CREDITS.md`.
- Pictures judged: the start screen and the Menu at 1366 by 768. They read well.

### S32.3 Judge and repeat

Three Sonnet readers were each given pictures only and told nothing about the game. Their
work covered this stage and S30 together.

| Reader | Read right | Missed or misread |
|---|---|---|
| A Democracy 3 player, on the group and policy cards | That a group reacts to laws the player has moved, and that an untouched law weighs on no one (about 65% sure) | Wanted to see what would please a group. Read a share written "22.9% → 22.1%" as past to present. A card hid half the approval figure. Fuel duty drew many lines |
| A reader of the scandal screens | Who is hit, whether it is good or bad for the player, what each answer costs | Did not link the greyed answer to the capital left. Unsure whether "7 mo" was time left. 40% sure what the core bars meant |
| A games reviewer, on the whole game | The board, the cards and the month's report | The board did not say how many seats are needed or whether the player is winning. Nothing warned that the next month held the election. The start screen had no picture |

What was changed, each with its check:

- **The goal in view.** The centre has a line under the election: "411 seats now · 326 to
  win", with a solid green dot at or above the number to win and a hollow red ring below. It
  reads the same row as Parliament ("If held now") and adds the governing parties. Out of
  office, or in a model with no such row, the line is absent. Check: `feel_check`.
- **The month before an election** is announced. With one month left the line reads
  "Election next month" on the waiting yellow. Check: `feel_check`.
- **Fewer lines.** A moved law draws lines to at most the five groups it moves most, the same
  five its card lists. Check: `board_check`.
- **The grain** is a 512 px tile, at most 4% ink, with no repeat that the eye can find.
- **The start screen** shows the country's map in plain navy on the left and the card on the
  right. The map hides if its half is under 160 px. Check: `start_screen`.
- **A card beside the centre.** A card opened on the board is no wider than the room beside
  the centre disc, so the approval figure stays in view. Check: `people_check`,
  `policies_check`.
- The changes to the group card, the question sheet and Parliament are in S30's record
  (`docs/S30-PLAN.md`, S30.3).
- The pulse on a statistic that moved much is navy. Yellow keeps its one meaning.

The games reviewer's verdict on the whole was "a polished prototype or a data tool, not yet
a game". The seats line and the election warning answer the part of it that was about the
goal. The rest is a matter of what a term is for, and is put to the owner as decision 19
(`docs/DECISIONS.md`): pledges, a cabinet, or more questions and events.

Left as they are, by choice:

- The marks on the board are explained only in the Key. The owner chose to keep the marks
  (decision 14), and a note on the board would break "show, don't tell".
- A policy still draws up to seven lines to statistics when pointed at. The rest of the board
  dims while it does.
- The board is dense. It is the game's one screen by the owner's choice in S16.

### S32.4 Verify

Run on the whole tree, S32 and S30 together, one heavy job at a time.

| Check | Result |
|---|---|
| `cargo fmt --all --check` | Clean |
| `cargo clippy --workspace --all-targets --release -- -D warnings` | Clean |
| `cargo test --release --workspace` | 156 tests in 32 suites, all pass |
| `python3 tools/run_tests.py` | 283 tests, all pass (1 skipped) |
| `python3 tools/record_goldens.py --check` | All 8 runs the same |
| `python3 tools/build_client.py` | Builds, and Godot loads the bridge |
| `python3 tools/check_client.py` | All 36 checks pass |

Speed, from `perf_check` (ms, with its budget): open 83.5 (120), close 34.8 (80), a month
51.9 (150), a year 364.1 (1000), the forecast 314.2 (600), a keystroke 2.0 (4), redraws at
rest 0. The motion, the grain and the new rows cost nothing that the budgets notice.

The first whole run found one failure. `focus_check` lost the keyboard on a group's card:
the "One step up in" rows were built again every half second, and a link that held the
keyboard went with the old rows. The rows are now made once and filled in place, and no row
comes or goes while the keyboard is inside the card. One thing follows from that: a player
who opens a group's card and uses only the keyboard may see that fold only after the card
is closed and opened again.

The documents (`docs/GUIDE.md`, `docs/DESIGN.md`, `docs/spec/05-game-client.md`,
`docs/spec/08-text.md`) were brought up to date by a Sonnet agent in three passes. The
decision page shows what the twelve answers became and asks three new things: the size of
the core vote (17), the music (18) and what to build next (19).

CI ran on commit `a687035` and all six jobs passed: the engine, the client and the benchmark's
self-check, each on Linux and on Windows. The owner then asked for the pull request: stages
S21 to S32 were merged into `main` on 2026-12-17 as pull request 6.

After the merge CI ran twice on the merge commit `640164c` (once for `main`, once for the
branch). One Linux client run failed in `keyboard_check` ("150% kept as the window narrowed")
and the other passed on the same commit. The check waited 600 ms by the wall clock after a
resize. On a slow runner one frame took all of it, and the game's own quarter-second timer
had not yet run. The check now waits by the scene tree's clock, which is the timer's own,
and `focus_check`, `reader_check` and `contrast_check`, which waited the same way for a
card's fade, do too. No expectation changed. This fix is on the working branch, after the
merge.

