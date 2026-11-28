# Stage S19: show, don't tell

## Context

The owner said on 2026-11-28, after S18: improve the interface for usability and readability;
"show dont tell, you should not have explainer notes on everything always remember this, ui
should be intuitive not patronisingly explained". The rule is now a standing one, written at
the head of `docs/PLAN.md`, Decisions.

Until this stage the client explained itself in sentences. Counted in its scripts before the
stage: 23 standing notes on cards and sheets (under a policy's controls, under a group's
bars, under the month's report, under Parliament's scales, on the start screen), a help
sheet of nine paragraphs, a key of five paragraphs, a guide of five paragraphs, and two
sentences where Parliament's figures should have been. Client work only: no model, engine or
bridge change, and no recorded hash moves.

## Decisions

| Question | Decision |
|---|---|
| What counts as telling | A sentence that says how to use a thing, or what a thing is where a label, a figure, a state or a shape would do. It is removed, and where it carried something true that is now shown: by the ends of an axis named, a column headed, a chevron on what opens, a figure under its name |
| What stays in words | Content: the model's own description of a policy or a statistic (its head, the rest under the pointer), a question's choices, a consequence about to happen ("The Commons would vote it down, 250 to 380"). And what the player asks for: a tooltip, the key, the keys |
| Parliament's standing | Figures under their names (government, seats, polls, turnout; health, education, policing and the environment since the election), not two sentences |
| Help | The keys and the credits. How to play is not written down: the board is to be understood by using it, and "?" is its key |
| The key | A legend: each sample with a line of a few words, not a paragraph |
| The guide | Kept for a first game, each step a few words |
| Keeping it so | `folds_check.gd` walks every card and fold and fails on a piece of muted text over 72 characters that is not the model's own words |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S19.1 | Strip the explainer notes | Client | Every standing note gone or shown another way; the lint passes on every card |
| S19.2 | Figures and affordances in place of sentences | Client | Parliament's figures; help as keys; the key as a legend; a chevron on the report's lines |
| S19.3 | An independent reading of the pictures | Client | Two reviewers, given the pictures and the owner's rule and no account of what was changed, list what a player would misread; what is real is fixed or listed with its reason |
| S19.4 | Verify | All | Every check passes; documents brought up to date |

## Status

| # | Status |
|---|---|
| S19.1 | Done (2026-11-28). The standing notes are gone from the policy's popup, the group's, the statistic's, the breakdowns, the month's report, Parliament's scales, Add policy, the start screen and a question's sheet. `folds_check.gd` fails on a piece of muted text over 72 characters on any card or fold that is not the model's own words (`Palette.content`); a model's description shows its head (`Palette.lead`) with the rest under the pointer |
| S19.2 | Done (2026-11-28). Parliament's standing as figures under their names; help is the keys and the credits; the key is a legend, each sample beside its own words; the first game's guide says a few words a step |
| S19.3 | Done (2026-11-28). Two reviewers were given the pictures of every card, fold, sheet and screen at 1366x768 and 1920x1080, the owner's rule, and no account of what had been changed. They listed 38 faults. 29 are fixed, 4 partly, 5 left, each below. The fixes were made in four lots at once, each on its own files, and each lot looked at its own pictures |
| S19.4 | Done (2026-11-28). `tools/check_client.py` passes whole on the finished work (36 lines), with the speed budgets as written: a popup open in 87 ms against 120, a month in 77 against this machine's 154, pointing at a node 1 ms against 16, no redraw in an idle second, a keystroke in search 1.9 ms against 4. The 229 behaviour tests pass; no model, engine or bridge file changed, so no recorded hash moves. Checks changed because what they read was reworded or moved from a sentence to a figure: `bill_vote`, `politics_check`, `ui_run`, `policies_check`, `capital_check`, `forecast_check`, `feel_check`, `board_check` (each still holds the same fact). New in the checks: the lint against notes in `folds_check`, and the names' check in `board_check`. Pictures of every card, fold, sheet and screen were taken again at both sizes and read |

### What the reviewers found, and what became of it

**The popups** (a policy's, a statistic's, a group's, a situation's, the month's report):

| Found | Outcome |
|---|---|
| Red and green meant good and bad in a popup's headline and down and up in its rows, so falling poverty read as a loss | Fixed: one rule (`Bar.set_better`): green good for the statistic in the title, red bad, ink where neither can be said; which side of the line a bar is on says the direction |
| A group's "What is moving them" was eight rows of "0.00" in no unit | Fixed: only what is not nought, strongest first, as bars under "◀ AGAINST / FOR ▶"; "Nothing yet" when all are nought |
| In "Why it moved" a row's figure is its effect on the statistic but read as the row's own change | Fixed: the column is headed "EFFECT ON" and the statistic's name; the row that is the statistic's own earlier move is named "Carried over" |
| A policy's "In a year" bars were each on a scale of their own, so the longest bar was not the largest change | Fixed: one scale a unit, the rows of a unit together in order of size, one number of decimals a unit |
| At 1366x768 the voters' part of a policy's popup was below the edge, with a hairline scroll bar the only sign | Fixed: "The groups it moves most" comes first; and every popup and sheet that scrolls fades its last 40 px under a small triangle while there is more below (`MoreBelow` in `popup.gd`), at no cost when it does not scroll |
| The situation's popup said "Recession", "Not in force", "Growth −0.4%", "Output is falling" | Partly: the state reads "Now" or "Not now", and the statistic's line "Set off by" or "Depends on". A mark against the trigger needs the bridge to pass a situation's thresholds: left |
| "What moves it most" was a bare list with the fold's own glyph for a direction | Fixed: a row each with a bar either side of a centre line under "LOWERS IT / RAISES IT", strongest first |
| Repeal looked pressable when it could not be afforded | Fixed: disabled then. That one policy offers both "None" and Repeal is the model's and stands |
| A change to a policy in force queues itself with Undo; a new policy needs "Put to the Commons" | Left, as designed: bringing in a law is a deliberate act. Both now show the same marks for cost and vote |
| The report's figures trailed their names at ragged places, with an arrow repeating the sign | Fixed: two columns, the name in link blue, the outcome right-aligned in good, bad or ink |
| "+£2.51bn" and "−£321,463" in one column | Fixed: a column of money takes one unit from its largest row (`Format.column`), points have two places |
| "Why it moved" opened by repeating the headline in a sentence and closed with "Acting together" and "Unchanged last month" | Fixed: gone; a remainder shows as a last row "Other" only when it is not slight |
| Empty frames in the first month: a chart of one dot, "No history yet", a column of dashes | Fixed for statistics and policies: History is left out until it has two points, "Why it moved" until it has rows, the Change column until there is a month to compare |
| "Who gains, who loses": the definition said twice, a column with no heading, the total twice | Fixed: no line of words over it; "Now", "Change", "%"; the duplicate row gone |
| "raising it wins them over" on every row of a group's policies | Fixed: the policy's name and a bar for or against, its length the weight |
| "Households" of an estimated group opened to a note and nothing else | Fixed: no such section for them; the one line of where the estimate comes from stands under "Share of the electorate" |
| A policy's popup said things twice: its one setting named as the popup is, "now 20.0%" in words, "More: 4 further settings", two lines of sentence a change | Fixed: the label hidden when it is the title; a tick on the slider at the value in force and "now" only once the control has left it; "4 more settings"; a change waiting is "→ 23.0%", the coin and "8.6", a tick or cross and "428–222", Undo |
| The History chart's marks ("£500.00bn", "54.00p a litre"), a lone month label under the axis | Fixed: one unit and the fewest places that tell the marks apart; the first and last months named under the plot. A compared series on a scale of its own: left |
| Household cards said one fact three ways and their rows did not line up | Fixed: "▼ 0.5%" or "▲ 0.1%", nothing when unchanged; "11% back you"; rows shared across the cards |
| "79.5% of adults: 79 in every hundred." over a picture of a hundred figures; a sentence on a belief group's stance | Fixed: the figure stands beside the heading; the stance is "The state against the market: as in 2024; they want the state" |

**The sheets, the board and the top bar:**

| Found | Outcome |
|---|---|
| On the board about a dozen names at 1366x768, and a few at 1920x1080, sat beside another node's disc | Fixed: one rule places every name (`Names` in `web.gd`): sixteen places round its node, on one line and two, the cheapest that is clear of every other node and name; where none is, the name moves out and a hairline joins it to its node. `board_check.gd` holds at 1366x768, 1440x900 and 1920x1080 that every name is against its own node or on a leader, that no other node is as near, and that two names never read as one. By that measure 41, 32 and 23 of 81 names failed before; none does now (9, 5 and 0 are on leaders) |
| Add policy showed nothing to press | Fixed: each row ends in a button carrying the capital coin and the price, greyed when it cannot be afforded, with the vote under it as a tick or cross and "633–17" |
| Parliament: "MAJORITY: 326" for the seats needed to win; one number called Approval, Polls and Backing the government; "since the election" percentages of nothing named | Fixed: "326 TO WIN"; "Approval" everywhere; the issues stand under "SPENDING PER PERSON SERVED" and "PATH TO NET ZERO" |
| Parliament's tables: a bar from nought to a half with its ends unmarked, a tick with no name, "Last month" over changes | Fixed: the bar's column is headed by its scale with the tick named once; "Change" |
| "Where the government stands": each scale named twice, the ends' figures read as shares, the marker on no scale | Fixed: the titles gone, the ends numbered, "approval" said beside each end's figure |
| The voters' ring is pictograms with no names | Partly: each group's pictogram stands beside its name in Parliament's table. Not yet beside the names in popups and on Add policy |
| The Budget explained its unit in a sentence; its Change column mixed units; two columns of dashes in the first month | Fixed: the sentence gone and the column headed "£ a year"; Change in one unit; the empty columns left out. The amounts' own column still runs from "£0" to "£1.12tn": it is what `budget_dump.gd` is checked against the public finances by |
| Search listed matches with no visible reason, ended "and 1 more on the board", and headed a list "NOT IN FORCE: ADD" | Fixed: a match found by another word shows that word in grey; all matches can be listed; "Policies not in force" |
| The key made the reader pair samples to lines by order, and left out size and the badge's colour | Fixed: each sample beside its own words; rows for both added |
| The keys sheet's wording | Fixed |
| "Add policy" wore a gear | Fixed: a plus |
| Sections of Parliament below the fold at 1366x768 | Partly: the sign that a sheet scrolls. Tabs in place of sections: left |
| A statistic's ring is red where less is better and green where more is, so red reads as "in trouble" on the first day | Left for the owner: it was his choice in S14 that colour says what a thing is. See `docs/PLAN.md`, what is needed from him |
| The top bar's Budget and Parliament are pictograms without words under 2,130 px, and headline figures give way as the window narrows | Left for the owner: S17's stated order puts figures before words at his asking |
| The centre of the board repeats the top bar's approval and capital | Left: he asked for both in S16 |
| A popup covers the links of the node it was opened from | Left |

**Seen on the way and left**, with the reason: a group's own History still shows a lone dot in its first month (`chart.worth_showing()` is there for it); "why it moved" is asked for when a popup opens, so a month that passes with the popup open leaves the earlier month's; the headline of a statistic can mix units with its change ("352.7m ▼ −562,277"); arrows that repeat a sign remain in Parliament's tables and on the top bar; the issues' two headings are constants in `politics_panel.gd` until a scenario gives them (`[play.politics] issue_measures`); two helpers do one job (`Format.column` and a local one in `lever_panel.gd`), to be made one.
