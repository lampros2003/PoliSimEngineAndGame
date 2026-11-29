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
| S20.1 | Done (2026-11-29). What S19 left, in two lots. **Popups**: `lever_panel.gd` uses the shared `Format.column` and `Bar.set_better` (its own copies gone, the pictures unchanged); a group's History and a policy's history box are left out until there are two points, and "What is moving them" until something pulls; a headline's change is in the headline's own unit and places, and says nothing in the first month; a compared series takes a scale of its own on the right, in its line's colour, when sharing one would flatten either; each group's pictogram stands before its name in "The groups it moves most". **Sheets**: Parliament's four sections are tabs in one row under the House, all in view at 1366x768; a change is one form everywhere (the signed figure in the good or bad colour, no arrow beside a sign); the Change column of Parliament's tables is left out until there is a month to compare; the issues' headings come from the scenario (`[play.politics] issue_measures`, in `docs/MODDING.md`); Add policy's Cheer and Boo carry the groups' pictograms; a popup opens on the far side of the window from its node, so the node and most of its links stay in view; "why it moved" is asked for again when months have run with a statistic's popup open |
| S20.2 | Done (2026-11-29). `client/tests/tour.gd` plays the first ten minutes (the start screen, the guide, the pointer on each kind of node, a change, Add policy, search, a month and its report, a question, a year, Parliament, the Budget, the key, the menu, save and load; and with `--part=election` the run to election night) and photographs each step. A reviewer who had not seen the code read 96 pictures at 1440x900 and 1366x768 in order and listed 25 faults: 20 are fixed, 2 to a stated limit, 1 is built as an option for the owner to choose, 2 are left, each below |
| S20.3 | Done (2026-11-29). `tools/check_client.py` passes whole on the joined work (36 lines), with the speed budgets as written: a popup open in 87 ms against 120, a month in 69 against this machine's 164, pointing at a node 0.9 ms against 17, no redraw in an idle second, a keystroke in search 2.1 ms against 4. The 229 behaviour tests pass; no model, engine or bridge file changed, so no recorded hash moves. Checks changed because what they read was reworded or moved: `capital_check` (the capital's "→ 38.4" for "bills waiting 7.4"), `feel_check` (four steps of the guide), `policies_check` and `forecast_check` (a pressed level and "Income tax receipts"), and `perf_check` (it waited for the date's count of months, which is gone). New in `board_check`: the figures on the board, a month that moves nothing, a policy joining that moves no more than five other nodes, and the automatic board's names. The board check takes about 18 s for it, where it took 5 |

### What the tour found, and what became of it

| Found | Outcome |
|---|---|
| The board's ring colours mean what kind of thing a statistic is (red where less is better), and everywhere else red means worse: a newcomer reads half the board as an alarm. The third reviewer to say so | Built as an option, not switched on: `[play.web] rings = "plain"` draws every statistic's ring in one ink and keeps green and red for the badge that says it rose or fell for the better or worse; the key follows. The colouring is the owner's S14 choice, so the default stands until he says; two pictures of the same board, one each way, are his to choose from (`docs/PLAN.md`) |
| Losing an election was a dead end: "load your save" when there was none, and the centre still said "Election this month" | Fixed: the sheet has New game (back to the start screen), and Load only when a save exists; the centre says "Out of office"; the menu has New game |
| The month's report lists a recession and a fall in confidence straight after the player's bill, whose forecast said the opposite, with nothing to tell his doing from the drift | Left: telling them apart needs the engine to run the month both ways, which is not a client change |
| One number had four names (Approval, Polls, Votes, Government's poll rating) | Fixed: the government's own figure is "Approval" on the board and in the report too. "Polls" (each party's share) and election night's "Votes" (each bloc's share of the vote) stand, as different things |
| Headline figures left the top bar when "bills waiting" appeared, and when "working…" came and went | Fixed for both: what the bills leave is part of the capital's own figure ("47.0 → 38.4"), whose room is kept at rest; the bar is fitted again when "working…" changes. Figures still give way to a narrow window in S17's order |
| "January 2025 · 1/60" beside "Election in 54 months" | Fixed: the date is the month alone |
| A year asked for ran five months and stopped at a question with no sign | Fixed: a report of several months is headed by its span, and ends with the question that stopped the run, in the question's colour, which opens it |
| Bringing in a policy rearranged about ten nodes | Fixed to a limit: the newcomer takes the slot in its area that moves fewest; where there is no room it borrows from the nearest gaps. `board_check.gd` brings in each of the 15 policies at three sizes: no more than 5 other nodes move more than 3 px (none in 19 of the 45 trials, and none in the reviewer's case) |
| Sheets opened over the strip, and Parliament's card moved as its tabs changed | Fixed: sheets start below the strip, and a card keeps its top |
| "bills waiting 8.6" read as a count of bills | Fixed, as above |
| The report's card was taller than its lines | Fixed: the old lines are removed before the card is sized |
| A Budget line's popup was named as the policy is, and listed itself as its own cause | Fixed: one rule in `format.gd` names a payment as money ("Income tax receipts", "Spending on defence"), in the popup, its trace, and a policy's "In a year"; a cause that is a policy is named by what changed |
| Loading a game said nothing | Fixed: "Game loaded: November 2025." |
| Parliament's "since the election" block stacks three headings | Left: the headings are what S19's reviewer asked for, and now come from the scenario |
| A change was written three ways | Fixed in S20.1 |
| The guide repeated what its targets already say | Fixed: four steps, "What you are judged by." and "Voters, by group."; a step's card is placed where it covers least of its target's neighbours |
| The pointer on a group showed a bare percentage | Fixed: "Approval 21.1%" |
| A policy of levels showed the model's level numbers over buttons that say the same | Fixed: a description that only lists the levels is left off the card (seven policies), and stays under the pointer |
| A change waiting repeated its own setting ("→ 23.0%" under a field reading 23.0%) | Fixed: the coin and cost, the vote and Undo |
| "Election in 1 months" | Fixed |
| "The key" and "Keys" side by side on the menu | Fixed: "Keyboard" |
| No figure anywhere on the board at rest | Fixed: the nine largest statistics carry their figure under their name, in the form the popup's headline uses; a month changes the figures and moves nothing (`board_check.gd` holds both) |
| "Recession is over" in ink beside "Recession began" in red | Fixed: a bad thing ending takes the good colour |
| "+3" and "+12" read as scores | Fixed: "3 mo" and "1 yr" |
| A scenario with no `[play.web]` got a board whose names overprinted one another | Fixed: an automatic board of more than 30 levers has one policy a lever group, and its names are placed by the same rule; `board_check.gd` holds it for `early_election.toml` |

**Seen and left**, with the reason: the cards of the guide still cover nodes further from their target on a dense board; when the bills waiting cost more than there is, the capital's note is still a sentence (it is a consequence about to happen); a statistic's "Who gains, who loses" has only a "Now" column in the first month; the model's own name for one tax due ("Income tax") reads oddly as a cause under "Effect on income tax receipts" and is the model's to change; `lever_panel.gd` keeps a stopgap for finding a group's pictogram where no `icon_of` is set (a statistic's trace).
