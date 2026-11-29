# Stage S24: everyone can play it

## Context

Twenty-three stages have made the game readable for a reader with good sight, a mouse and a
large window. Nobody has yet asked who is left out. One measurement, taken while S23 ran,
says the question is real: the green that means good and the red that means bad are 60 apart
(CIELAB ΔE76) for normal sight and 7.9 for a reader with protanopia, about one man in a
hundred; the colours of a statistic's ring, 10. For that reader a rise for the better and a
rise for the worse are the same colour.

The owner's word of 2026-11-29 was to work as much as possible; his standing rules hold
(`docs/PLAN.md`, Decisions): show, don't tell; open material before our own; subagents write
the code. The rules of one design hold (`docs/DESIGN.md`).

## Decisions

| Question | Decision |
|---|---|
| What "everyone" is measured against | Open, published lists, not our own: the Game Accessibility Guidelines (basic and intermediate), WCAG 2.2 at AA where it applies to a game's interface, and for colour the simulation of Machado, Oliveira and Fernandes (2009) that S23 put in `contrast.gd` |
| How to find what is wrong | As S22 did: an auditor who edits nothing plays and measures (colour for three kinds of sight; a whole month's play with the keyboard alone; what is said only under the pointer; the size of what is pressed; the window scaled to 150% and 200%; what a screen reader is given) and lists what he finds, each with its guideline and a picture or a measurement |
| A setting or the default | The default, wherever one design can serve everyone: a colour-blind mode that must be found and switched on helps few. A setting only where serving one reader would spoil the game for another |
| What it must not cost | The look the owner has approved changes as little as the measurements allow, and any change of a colour he chose is shown to him before and after |
| How it stays fixed | Each finding a script can hold gets a check |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S24.1 | The audit | Review | The list of what shuts a player out, each with its guideline, its measurement or picture, and how bad |
| S24.2 | The fixes | Client | Every finding fixed or listed with its reason; every check passes |
| S24.3 | Held | Checks, docs | Checks for what a script can hold; the rules added to `docs/DESIGN.md` |
| S24.4 | Verify | All | The whole client suite passes; pictures read; documents brought up to date |

## Status

| # | Status |
|---|---|
| S24.1 | Done (2026-11-29). An auditor who changed nothing played with keys alone, measured colours for four kinds of sight, read every tooltip, measured everything that takes a click, scaled the window, and read what a screen reader is given: 15 findings, three of which shut a keyboard player out of the game altogether. The site of the Game Accessibility Guidelines could not be reached from the session, so its list was applied from the published wording as known and checked against a search |
| S24.2 | Done (2026-11-29). 13 fixed, 2 partly, in four lots over two rounds (the keyboard and the window; colour; the board, the map and the charts by keys; what is said only under the pointer, and a screen reader's names), each below |
| S24.3 | Done (2026-11-29). Two new checks, `keyboard_check.gd` (the game played by key events alone) and `reader_check.gd` (134 controls named, 42 tooltips shown beside what holds the keyboard, what is announced); `contrast_check.gd` holds good and bad apart for four kinds of sight; `board_check.gd` holds the board's hit circles apart. `docs/DESIGN.md` has five more rules, "Everyone" |
| S24.4 | Done (2026-11-29). `tools/check_client.py` passes whole (40 lines, with `keyboard_check` and `reader_check`) with the speed budgets as written: a popup open in 83 ms against 120, a month in 41 against this machine's 190, a hover in 1.1 against 20, no redraw in an idle second (the board's keyboard and the tooltip watcher do no work per frame). The 234 behaviour tests pass and every recorded hash is the same; no model, engine or bridge file changed. Checks that changed: `focus_check` gained a step (the first Esc puts a tooltip away with the card still open, the second closes the card) and counts the map as Parliament's sixth stop; `board_check` gained the rule that no two hit circles overlap; `contrast_check` holds 91 pairs where it held 86, and the four verdict colours for four kinds of sight. No expectation was weakened |

### What shut a player out or hindered one, and what became of it

| # | Found | Outcome |
|---|---|---|
| 1 | Enter or Space on any focused button also ran the next month: every action by keyboard cost an irreversible month | Fixed: they run a month only when nothing holds the keyboard (or the board at rest, or Next month itself); on anything else they do that thing's job |
| 2 | A question closed with Esc could not be brought back by any key; the game was stuck | Fixed: while a question waits Next month reads "Decide" and brings it back, as do Space and Enter; pennants take the keyboard and open |
| 3 | The Menu could not be reached by keyboard: no save, load, size or sound | Fixed: it is last in the top bar's Tab order; Enter opens it, the arrows move in it |
| 4 | Making the interface larger than the window could hold cut the Menu off the edge, so the setting could not be undone | Fixed: only the sizes the window can hold are offered (the logical window stays at least 1200 by 700), a kept size is brought down when the window narrows, and Ctrl with +, − and 0 change it. **Partly**: on a 1366x768 window that leaves 100% only; larger text there needs a text size for cards apart from the board, two to three days, left |
| 5 | Good was told from bad by colour alone: 60 apart for ordinary sight, 7.9 for a reader with protanopia | Fixed: the text pair is 25.3 and 29.9 apart for protanopia and deuteranopia (it was 7.9 and 20.3), the fills 26.6 and 26.4 (10.2 and 17.9): a deeper red, a slightly bluer green, found by a search for the least shift. A statistic where less is better has a broken ring; a move for the worse a hollow badge. The owner is shown before and after (`docs/DECISIONS.md`, 14) |
| 6 | The board took the keyboard, showed no ring and did nothing with keys | Fixed: the arrows step to the nearest node in their direction, the lit node is drawn as under the pointer with a ring, Enter opens it, Esc puts it out; every node is reached from every other at two sizes |
| 7 | Pointer only: the pennants, the date (which reopens the report), the map's places, a chart's months | Fixed: pennants and the date take the keyboard, R reopens the report; the map's places and a chart's months step with the arrows |
| 8 | What a decision needs was said only in a tooltip, which a keyboard or a touch never shows | Fixed: a vote's "2 short of 326" and who votes against, and what a bill leaves of the capital ("46.5 of 53.9 left"), are on the card; every other tooltip shows beside its control when a key gives it the keyboard (`Focus.tip`, `Focus.watch`) |
| 9 | A screen reader was given almost nothing | **Partly**, as planned: every control that takes the keyboard has a name (a chip's is its label, figure and change), a tooltip is also its description, a card is named when it opens, the board, a chart, the map, a bar and the House each have a summary, and the strip's line, the report's heading, a question and election night's verdict are announced. Left: the board's nodes as elements of their own, tables read row by row, and a test with a real reader (NVDA or Orca has never been run against the game): one to two weeks |
| 10 | Tab on the start screen first went through nine hidden controls of the game behind it | Fixed: the keyboard starts on New game and stays in the card |
| 11 | The month's news left the strip after three seconds | Fixed: it stays until the next month or a press; only "Game saved" and a plain "Game loaded" go, after ten |
| 12 | The single-letter keys could not be turned off | Fixed: "Letter keys" in the Menu, on unless turned off, kept between games |
| 13 | The map's places are small and touch | Fixed for the keyboard (a place is one arrow away); for the pointer the table beside it holds the same figures |
| 14 | The voter gauges' "mixed" and "no figure" fills were under 3 to 1 on the paper | Fixed: an ink edge of 1.5 px round the filled part, held at 3 to 1 against it |
| 15 | Esc in a typed field only left the field; Esc on a tooltip also closed the card | Fixed: Esc in a field closes its popup and throws away what was typed but not entered; Esc on a tooltip puts only the tooltip away |
| also | At 1440x900 two policies' hit circles on the board overlapped by 4 px | Fixed: where the rim is short of room the discs are drawn smaller (never under 24 px); `board_check` fails on any overlap at three sizes |
| also | The key's sample pennants took a Tab stop that did nothing | Fixed |

**Seen and left**, with the reason: larger text on a small window (finding 4); the rest of a screen reader's job (finding 9); the keys cannot be remapped one by one, only the letters turned off; the green for a change's figure is nearer the muted grey than it was (20.6 apart for ordinary sight, where it was 30.7), the price of 25 from the red while staying 4.5 to 1 on the paper's darkest corner: the old green with the new red reaches 23 and is the owner's second choice (`docs/DECISIONS.md`, 14); the board's small situation flags are colour only (the strip's pennant names each); a chart's read-out says "Public sector pay claim → 1" for a question's answer; at 1366x768 Fuel duty's name tag sits over its own node; there is no setting for difficulty beyond the choice of scenario.
