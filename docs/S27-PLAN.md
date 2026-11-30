# Stage S27: does it show?

## Context

The owner's standing rule is that the interface shows and does not tell. Eight stages have
worked to it, three of them adding marks that are meant to be read without a legend. The
only test of that rule is a reader who has been told nothing. The last such reading was in
S20, before the marks. The owner's word of 2026-11-30 was to keep working overnight.

## Decisions

| Question | Decision |
|---|---|
| Who reads | Three readers given pictures and nothing else: no code, no document, the game's own key only at the end. One plays strategy games, one reads newspapers and does not play, one plays and does not see red from green (the same pictures through the simulation of protanopia) |
| What counts | A thing two readers misread, or the colour-blind reader could not read at all, is a fault of the screen, not of the reader. What all three read rightly is left alone |
| What is the owner's | Two of the worst misreadings (a statistic's ring read as how it is doing now; the top bar's pictograms without words) are his open decisions 1 and 2. They are not changed here: the evidence is added to the page |
| The fix for a misreading | A shape, a figure, a state or a word on the thing itself. Never a note beside it, and never a longer key |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S27.1 | The reading | Review | Three readers' answers, compared with what each thing means |
| S27.2 | The fixes | Client | Every misreading fixed, put to the owner, or listed with its reason; every check passes |
| S27.3 | Verify | All | The whole client suite passes; pictures read; documents brought up to date |

## Status

| # | Status |
|---|---|
| S27.1 | Done (2026-11-30). Seventeen pictures, three readers. What all three read rightly: a policy's card (cost, vote, who is against, what it will do in a year), the capital about to be spent, a change waiting, the dot, ring and hollow bar (the colour-blind reader by shape alone), "your bills", Cheer and Boo, a question and "Decide", the House. Nineteen things misread or not read, two of them the owner's to decide |
| S27.2 | Done (2026-11-30). 16 fixed in three lots (the board and its key; the top bar, strip, report and cards; the Budget, charts and the House), 2 put to the owner with the readers' words, 1 left, each below |
| S27.3 | Done (2026-11-30). `tools/check_client.py` passes whole (40 lines) with the speed budgets as written: a popup open in 87 ms against 120, a month in 41 against this machine's 169, a hover in 1.2 against 18, no redraw in an idle second. The 247 behaviour tests pass and every recorded hash is the same; no model, engine or bridge file changed. Checks that changed: `bar_check` (the same figures in five states at four widths), `capital_check` (the account adds up to the bar; each bill carries its price; the chip opens the capital's card; every row of Add policy says Add), `bill_vote` (a bill that falls previews no spending and its price is struck through), `dilemma_check` ("Your answer to …"; a run stopped "2 of 12 months"), `bills_doing_check` (the kicker of a run cut short), `board_check` (badges clear of names and nodes; no two link tags overlapping; a tag never over a lit neighbour's name), `contrast_check` (96 pairs; the blocs 20 apart for protanopia and deuteranopia where they were 10; an arrow solid, hollow or a line, its hole open at the smallest badge), `feel_check` (a report of fifteen lines stays inside a 768-high window and scrolls), `folds_check` (its larger window stands in month three, where a history has its three points: 90 states as before). No expectation was weakened |

### What the readers misread, and what became of it

| Misread or not read | Outcome |
|---|---|
| A statistic's ring was read by all three as how it is doing now, not which way is better ("my biggest misread") | The owner's open decision 1. Not changed: the readers' words are on his page. Six cold readers of six have now read it so |
| An answered question's pennant ("Steelworks to close: Subsidise it · from next month") read as the game deciding for the player | Fixed: "Your answer to Steelworks to close: Subsidise it · from December 2025", on a pennant of card stock with an ink staff (neither a situation's colour nor a question's ochre); the same words in the report ("Your answers"), on the answered sheet and in the list of more. On the strip a question waiting now comes first and answers last |
| Nobody could name the Budget's pictogram, and its button has no word | Fixed, the pictogram: it was a bathroom scale; it is a pie chart (game-icons.net, Delapouite, CC BY 3.0), wherever the Budget is named. The word is the owner's open decision 2 |
| Political capital went up and down unexplained (47.0 less 8.6 and 23.0 was 22.1) | Fixed: the report has the capital's account in one line ("Earned +6.7, bills −31.6", "47.0 → 22.1") and each bill's price under its outcome; the capital on the top bar opens a card of its own (a statistic's card: its history and the account, last month and since the start) where it had opened Parliament. A check holds that the account adds up to the figure on the bar |
| Unemployment left the top bar after the first month | Fixed: the bar keeps room for every chip at its widest (a change of "−10.88 pts", "100.0", "88.8 short") and chooses its figures once for a width. The cost: fewer at small widths (approval alone beside the capital at 1366; with the Budget balance at 1440; all six at 1920). `bar_check` holds the same set in month one, month two, with a bill waiting, short, and a question waiting |
| A year's run stopped after five months and did not say why | Fixed: its report is headed "5 OF 12 MONTHS" and opens with "Stopped by a question". Only a question (or a failure) stops a run |
| Does a bill that is voted down still cost its capital? | Fixed, by showing the truth: it costs nothing (only a bill that passes spends). A bill that would fall has its price struck through on its card and in Add policy, and the top bar no longer previews spending it |
| In the Budget every rise in spending was marked for the worse | Fixed: a line's change is an amount, in ink with no mark; the verdict is the balance's |
| The second line on a group's chart, in red, read as bad | Fixed: a comparison line and its scale are in an ink that carries no verdict |
| The colour-blind reader could not read the badge beside a statistic ("about 6 pixels") | Fixed: the hollow arrow's hole had been 1.3 px. The badge is 10 px in radius at every size, the outline 2 px round a hole half the arrow; a move that is neither is a plain arrow with a stem, where it was a solid one in ink. Badges are placed clear of every name. The top bar's arrow changed with it: one mark |
| The colour-blind reader could not tell three pairs of parties apart in the House | Fixed: the blocs' lightness chosen again to a higher floor, and a gap between one bloc's seats and the next |
| The tag under the pointer covered its neighbours' names; the + and − tags piled up and nobody knew what they meant | Fixed: the tag takes the nearest place clear of its own node, the lit neighbours' names and the links' tags. A + or − tag stands only on a link that is neither good nor bad for what it reaches (elsewhere the link's dashes or dots already say), set back along its own link, none overlapping at three sizes |
| The tag under the pointer had no mark | Fixed: its change wears the dot or the ring |
| Add policy had no button that says Add | Fixed: "Add" with the coin and the price; "Put to the Commons" with them on a policy's card |
| The thin black line across the Budget's bars was read three ways | Fixed: the gap itself is drawn as the deficit |
| "+2" on the strip | Fixed: "2 more", on a square tab |
| The key: "Longer: more of its family"; no coin, tags or pennants; half of it below a scroll | Fixed: "Longer: more voters, within a family"; the coin, an answer's pennant, the tagged links and the badge's three forms shown; three columns, whole at 1366x768 |
| The faint dashed lines across the board meant nothing to anyone | Fixed: they were guides "as on a printed chart", and dots are now a link for the worse. Removed |
| (found on the way) The month's report could run off the bottom of a 768-high window | Fixed: it scrolls, with the sign that it does |

**Seen and left**, with the reason: a chart's scale does not start at nought (a rate would be flat); the same seven links stand out for GDP and for Unemployment, and two different bills cost 8.6 and pass 428 to 222 (the model: its largest effects, and its parties voting in blocs); a question's answers say what they do in words and show no figures (the model holds their costs; whether to show them is with the owner's open question on those costs, decision 6); the readers did not see the first-minutes guide, so "which circles are mine" was not tested; at 1920x1080 a badge's disc touches its own name on nine statistics (the arrow is clear); on election night at 1366x768 two narrow bands of the House have no room for their counts (the table and the row of squares give them); `capital_spent` and the capital's parameters are plain numbers the model cannot mark (the engine takes `plain` only on a var or a state), so a trace that shows one reads it as a share: the capital's card does not show the trace.
