# Stage S25: a cold second reading of S24

## Context

S24 fixed fifteen ways a player was shut out, in four lots, and each lot checked its own
work. The house rule since S19 is that a stage's fixes are read again by someone who did not
make them. This stage is that reading, and what it found: the fixes hold, but some brought
faults of their own, and one (colour) had moved the problem instead of ending it.

The owner's word of 2026-11-29 was to work as much as possible; his standing rules hold
(`docs/PLAN.md`, Decisions), and the rules of one design (`docs/DESIGN.md`).

## Decisions

| Question | Decision |
|---|---|
| Who reads | A reviewer who has not seen the fixes, with probes of its own: the stage's own checks are not proof |
| Space and Enter | Space runs a month; Enter never does. Enter acts on what holds the keyboard, and one key that both pressed things and spent a month kept costing months by accident |
| Good, bad and neither, for a reader who does not see red from green | Colour cannot carry it in small text: within the lightness that text may have on the paper there is room for ink and one other level, not three. So a verdict has a sign that is not colour wherever it is shown, as rule 17 began: hollow or broken is for the worse |
| Leaving a game | Never by one stray key: New game is the Menu's last item and asks when the game has months not saved |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S25.1 | The reading | Review | Each of S24's fifteen replayed cold; new faults listed worst first |
| S25.2 | The fixes | Client | Every fault fixed or listed with its reason; every check passes |
| S25.3 | Verify | All | The whole client suite passes; pictures read; documents brought up to date |

## Status

| # | Status |
|---|---|
| S25.1 | Done (2026-11-29). Of S24's fifteen: nine fixed outright, three fixed with a new fault, three partly (colour, tooltips, a screen reader, the last as the stage had said). Seventeen new faults, none shutting a player out, eight hindering |
| S25.2 | Done (2026-11-29). All seventeen fixed, in three lots (the keyboard; a verdict's sign that is not colour; the sign everywhere, and the approved text colours back), each below |
| S25.3 | Done (2026-11-30). `tools/check_client.py` passes whole (40 lines) with the speed budgets as written: a popup open in 88 ms against 120, a month in 35 against this machine's 156, a hover in 0.9 against 17, no redraw in an idle second. The 234 behaviour tests pass and every recorded hash is the same; no model, engine or bridge file changed. Checks that changed: `feel_check` (Enter runs no month and Space does; the month's news is on the strip after the report closes; the line keeps its first figure beside nine pennants), `keyboard_check` (Enter, Enter on the Menu ends no game; a typed 21 is 21%; Tab's order; arrows stay on a card; the keyboard is never left nowhere), `reader_check` (no tooltip over its control or the next stop, none that repeats its control; a Budget line named with its figures; no invisible character in a name), `people_check` (a place with no figure says "none"), `bill_vote` ("Against" whole on its own line), `contrast_check` (the text pair held by its marks, by bad text lighter than ink and good text apart from muted, where S24 held it 25 apart; the fills still 25 apart; an arrow solid or hollow), and the design lint (no GOOD or BAD named outside the helper). `bar_check`'s points of giving way moved about 30 px narrower, the drawn arrow taking less room than the old one |

### What the second reading found, and what became of it

| Found | Outcome |
|---|---|
| Arrow keys left every sheet, popup and the report for the board behind it | Fixed: an arrow whose neighbour is outside the card goes nowhere; a slider, a field and the map keep their own arrows |
| The Menu opened on "New game", and Enter, Enter abandoned the game without asking | Fixed: New game is the Menu's last item, the Menu opens on Save, and a game with months not saved asks first (Save and leave, Leave, Stay) |
| A tooltip beside a focused control covered the next control or its own, and stayed behind when the card moved | Fixed: beside the card or the row where there is room, else on the side the next stop is not; it follows its control, goes when the value changes, is not shown where it only repeats the control's words; a row the keys reach is scrolled clear of the fade. `reader_check` fails on a tip over its control or the next stop |
| Enter ran a month whenever nothing visible held the keyboard, and the game left the keyboard nowhere after the guide, a search and a question | Fixed: Space runs a month and Enter never does. When a card closes by a key the keyboard goes back to what opened it, or to Next month with its ring |
| For a reader who does not see red from green, S24's deeper red read as ink and its green as a muted caption: bad could not be told from neither | Fixed: a verdict has a mark that is not colour, set with the colour by one helper (`Palette.verdict`): a dot before a figure for the better, a ring for the worse, nothing for neither; a bar for the worse is hollow. A heavier weight was tried and rejected (the report's figures are already semi-bold, and bold red beside semi-bold ink does not show for a protanope). With the mark carrying the verdict, the text green and red are back to the pair the owner approved, in which bad is also lighter than ink for every sight; the fills (rings, gauges, pennants, links, bars) keep S24's pair, 25 apart, and are before the owner (`docs/DECISIONS.md`, 14). A lint keeps GOOD and BAD from being set without the mark |
| The board took a Tab stop at rest and drew nothing; a lit node's name tag covered the node at 1366x768 | Fixed: the node last lit, or the centre, lights with its ring when the keyboard arrives; a lit node's tag stands clear of it |
| Typing into a setting's field added to the old value ("21" gave 100%) | Fixed: the field is selected whole when it takes the keyboard |
| The vote row was crowded and cut ("Against: Centre-right …"), and "x of y left" repeated the top bar | Fixed: "x of y left" is gone from the row (the capital chip says "50.7 → 44.5" while a bill waits, and while a row of Add policy has the keyboard or the pointer); "Against: …" is a line of its own, whole |
| Late in a game the strip's line was clipped to the month and a name; in a month when the report opened it was empty | Fixed: one more pennant goes behind "+N" before the line loses its first figure; the month's news goes on the line when the report closes |
| Tab went board, strip, top bar | Fixed: the top bar, the strip, the report if open, the board |
| The broken ring's gaps read as texture at the smallest node | Fixed: gaps at least one and a half times the band and 4.5 px, five to twelve long dashes |
| "Approval by place" showed a dash where the map said "none", and a sentence under the table explained the dash | Fixed: "none" in the cell; the sentence is gone (the model's note is the cell's tooltip) |
| A question's text took a Tab stop before the answers | Fixed: the first answer is the second Tab. The card opens with the keyboard on the card, not on an answer, so a key held over cannot answer it |
| The size submenu's marks disagreed (Automatic at 125% with "125%" unmarked) | Fixed: one kind of mark; "Automatic, 125%" is the one marked |
| "3 months" and "Year" acted as Decide while keeping their words | Fixed: drawn disabled while a question waits; Next month alone reads "Decide" |
| The Menu's own text stayed 15 px at every size of the screen | Fixed: the Menu, its submenus and the "+N" list take the window's scale |
| On the top bar a chip that shows an arrow alone had a ring beside the arrow | Fixed: the arrow carries the verdict as the board's badge does: solid for the better, hollow for the worse, ink for neither, drawn where it had come from a fallback font |
| An answered question's pennant in the "+N" list opened nothing | Fixed: it opens the question with the answer given |
| A screen reader's names carried an invisible character; a Budget line was named by its words only | Fixed: names are stripped of them (`Focus.plain`); a Budget line's name carries its figures |

**Seen and left**, with the reason: Esc takes two presses on a control whose tooltip is showing (the first puts the tooltip away, as WCAG 1.4.13 asks); the centre's keyboard ring is thin beside the medallion's own rule; a chart's second scale is set in the red text shade though it is not a verdict (it says so on its line); most Budget lines in the UK model have no description for a tooltip to show; larger text on a small window, and the rest of a screen reader's job, stay as S24 left them.
