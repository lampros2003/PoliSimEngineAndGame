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
| S21.1 | Done (2026-11-29). `docs/DECISIONS.md` and the page: every open decision with its options, what stays if nothing is said, and a recommendation where there is one. The page keeps his answers; it was read back empty after publishing. Two more were added from this stage's review (the second country and the French choice on the start screen) |
| S21.2 | Done (2026-11-29). **Households after a load**: a save (version 6) also holds the engine's state from the month before, from a copy the engine already kept; a load runs that month again with the same commands and takes the result only if its state hash matches the saved one, so every value of the saved month is back at once. Older saves load as before. A UK save grows by about a third (2.9 MB at month 3); a load takes about 180 ms. **A situation's trigger**: `crates/core/src/trigger.rs` reads a situation's start and end as thresholds on one value where they are (all 25 of the UK's); the bridge passes them and the popup draws the value now as a mark on a line against "starts" and "ends". **Whose doing**: after a month in which a bill took effect, a thread runs the month again from the state before it without the bills (a Rust test holds that with them it reproduces the game's hash exactly), and each "Moved most" line of the report carries, small and muted, the part that is the bills' doing. It comes after the month shows; the month itself gains about 0.1 ms. Not for a report of several months. **Also**: the bridge passes a lever's `icon`, and `vote_preview` says how each bloc votes |
| S21.3 | Done (2026-11-29). The tour gained `--part=term` (a whole term, 55 pictures, about 25 minutes), `hung`, `other` and `sizes`. A reviewer who had not seen the code read them and listed 25 faults: 21 are fixed, 1 partly, 2 are the owner's to decide, 1 is left, each below |
| S21.4 | Done (2026-11-29). `cargo fmt`, `cargo clippy` with warnings as errors and `cargo test` pass; the 229 behaviour tests pass; every recorded hash is the same, so the simulation is unchanged. `tools/check_client.py` passes whole (37 lines, with the new `bills_doing_check.gd`) with the speed budgets as written: a popup open in 76 ms against 120, a month in 74 against this machine's 190, no redraw in an idle second. One step of it failed on the first whole run and was mended: `budget_dump.gd` read the Budget's totals as rows of three cells, and they have a fourth since this stage's column of change since the game began. Checks changed because what they read was reworded or moved: `capital_check`, `forecast_check`, `policies_check` (a refused bill's marks; "IN A YEAR"), `start_screen` (the country's name with a mod on), `budget_dump` (as above). New or extended: `bills_doing_check`, `people_check` (households after a load), `situations_check` (the mark against the trigger), `bill_vote` (the blocs against), `board_check` (areas' whole names, names clear of flags, an automatic board's headings), and Rust tests for the save's month before, the triggers, the month without its bills and a vote's ayes |

### What the rest of the game showed, and what became of it

| Found | Outcome |
|---|---|
| By the second year the strip held nine to eleven pennants and four fitted; the row overflowed to the left, where the situations are | Fixed: situations first, then questions waiting, then answers with a time limit; an answer with no end leaves after its first month; a row still too wide ends in "+N", which opens the rest. A pennant is whole or absent |
| Winning the election was a plain text table and "You remain in office", with 104 seats and the majority lost | Fixed: election night shows a verdict as a figure in the good or bad colour ("307 seats · 19 short of 326"), the House in seats (the one Parliament draws), the government as its blocs' coloured squares, and the blocs' table with colour |
| The end of the term did not close the game: no word of the election, a table with no change, a sentence, and Close | Fixed: the election's verdict, bills passed and voted down, each figure first and last with its change in colour, and Carry on, New game, and Load only when a save exists |
| A bill about to be refused showed a tick and capital left | Fixed: its own marks say "✕ 9.5 short"; the sentence is gone. Shortfalls are worked out in the order the engine votes, where every waiting bill had been marked short |
| The centre said "Election this month" after election night | Fixed: the count to the next one |
| A government of 397 seats lost a vote 324 to 326 with no reason shown | Fixed: Parliament's header shows a coalition as coloured squares with seats and "majority 144" or "N short"; the pointer on a vote names the blocs against ("Against: Centre-right 214, Liberal 73, …") |
| Capital sat at 100.0 for years with nothing to mark it | Fixed: "full" beside the figure. The model does not tell the client its ceiling, so "full" is inferred: unchanged from last month, at the game's highest, nothing spent |
| A headline figure came and went with the length of the month's name | Fixed: the date keeps the room of the term's longest month |
| With a mod on, the country's name was cut ("UNITED KINGDO…") | Fixed: "UNITED KINGDOM +1", the mods' names under the pointer |
| The example mod's policy stood in an area of its own with a gear, and Add policy listed an empty area for it | Fixed: a lever's `group` names an area the scenario has, and `icon` its pictogram (the bridge now passes it); `docs/MODDING.md` says so |
| The second country's board was one area called "POLICY", with gears, and a statistic's popup headed "POLICY" | Fixed: Valmora's scenario has a small board of its own; an automatic board names no area it made up, and a statistic there is headed "Statistic"; the centre's figure stays on one line |
| The second country is offered as a game but has no questions, situations or end | The owner's to decide (`docs/DECISIONS.md`) |
| The French game is half English: the model's words are translated, the interface's and the scenario's are not | The owner's to decide (`docs/DECISIONS.md`) |
| "£3.32tn ▲ +£0.01tn": a change of £10bn rounded away | Fixed: a change under a tenth of the headline's unit is said in its own ("+£28.4bn") |
| One statistic had three names (GDP, Output (GDP)) | Partly: the chart's legend and the rows of "Why it moved" use the board's name. The hung-parliament scenario gives the board no short names, so it still says "Output (GDP)" there |
| The Budget compared only with last month | Fixed: its columns are headed by their months; "Since Jan 2025" from the third month; a line that is nought throughout is left out |
| Parliament opened on "Where the government stands" three months before an election | Fixed: on The parties when one is within six months |
| Business confidence swung by "+101.5 pts" | Fixed, and worse was found: four statistics that are plain numbers (business confidence, congestion, air pollution, productivity) were shown as shares, a hundred times too large ("3900.0%"). A plain number now has no "%" and no "pts". The catalogue does not tell a plain number from a share (both have the unit "1"), so the client takes a statistic first seen above 2.5 to be plain: a rule of thumb, listed below |
| A situation's popup did not say what the situation does | Left: in the UK model a situation is a flag that no statistic reads, so there is nothing to show |
| A change in points was "+28.04 pts" in one place and "+28.0 pts" in another | Fixed: one rule (`Format.points_places`): one place from one point up, two below |
| The board's area names changed with the window ("LAW" at 1440 wide, "LAW AND ORDER" at 1366) | Fixed: the whole name at every size, smaller down to 12 px, then on two lines |
| At 2560x1440 nothing grew | The tour's doing (it set the window from a script): a window that starts at that size is scaled 1.5. Two real gaps were found and fixed: full screen kept from the last session was scaled for the small window, and a resize never scaled again |
| At 1366x768 a group's name and figure scrolled off the top of its popup | Fixed: every popup's head stays above the part that scrolls |
| A household's card and its opened view disagreed | Fixed: the same change beside its income; whole pounds |
| "In a year" was headed three ways | Fixed: "IN A YEAR" |

**Seen and left**, with the reason: whether a statistic is a plain number or a share is guessed from its first value, because the model gives both the unit "1" (the model should say which; it is the model lane's); a report of several months does not say what the bills did (the state before a long run is not kept); after a load the end of term names neither the election (the verdict exists once election night has been shown in that session) nor the count of bills (the bridge's list of changes is not in a save, and "Bills passed 0" would be wrong); two blocs' colours are hard to tell apart in the House (Liberal and Scottish nationalist); election night's table scrolls at 1440x900 under its plate; area names are English on the French board; the pointer on a vote names the blocs against on a bill that passes too.
