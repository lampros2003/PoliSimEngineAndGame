# Stage S22: one design

## Context

Over stages S19 to S21 some fifteen subagents changed different screens at once, each on its
own files. Each change was checked and read; nobody had looked at the whole for whether it was
still one design. The owner's word of 2026-11-29 was to work as much as possible. This stage
is that look, and what it found. Client work only: no model, engine or bridge change.

## Decisions

| Question | Decision |
|---|---|
| How to find what has drifted | An auditor who edits nothing takes pictures of everything (every card and fold at two sizes, the tour's six parts) and reads them side by side for one thing done two ways: words, figures, colour, controls, type and space, marks, structure, and the cruder forms a second scenario falls back to |
| Which form wins | The one the house style and the owner's rule point to; failing that, the one used in more places |
| How it stays one design | The rules are written down once, in `docs/DESIGN.md`, twenty lines; the ones a script can hold are held by a lint that reads the client's scripts |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S22.1 | The audit | Review | The list of what differs, with the pictures that show it and the form that should win |
| S22.2 | One form for each | Client | Every finding fixed or listed with its reason; every check passes |
| S22.3 | The rules, held | Docs, checks | `docs/DESIGN.md`; lints for the rules a script can hold |
| S22.4 | Verify | All | The whole client suite passes; pictures read; documents brought up to date |

## Status

| # | Status |
|---|---|
| S22.1 | Done (2026-11-29). An auditor who edited nothing took some 260 pictures (every card and fold at two sizes, the tour's six parts) and read them side by side: 20 findings, and ten rules proposed |
| S22.2 | Done (2026-11-29). All 20 are fixed, in two lots, each on its own files; each lot took its own pictures of the states it touched |
| S22.3 | Done (2026-11-29). `docs/DESIGN.md`: twenty rules. `tools/check_client.py` `check_design` holds two of them by reading the scripts: no signed figure made by hand outside `format.gd`, and no blue but on a link; thirteen lines that make a figure by hand for a reason (whole seats, the ends of a scale, a count of pennants) and three that set blue on a link say so on the line |
| S22.4 | Done (2026-11-29). `tools/check_client.py` passes whole (38 lines, with the new design lint) with the speed budgets as written; the 229 behaviour tests pass; no model, engine or bridge file changed. Checks changed because what they read was reworded: `capital_check`, `feel_check`, `full_term` (a refused bill is "refused, N short") and `politics_check` (the sheet is "Election night" and its verdict "Out of office"). `board_check` failed twice while the two lots were editing at once (a figure of emissions too wide for its room moved the board's names) and passes on the joined work, run three times |

### What differed, and the form that won

| Differed | Now |
|---|---|
| One change in approval was "−0.08 pts" in red on the top bar, "−0.1" in ink in Parliament's parties table, "−0.1" in red with no unit in its groups' table, and "▼ −0.51 pts" in a group's popup | Every change in Parliament's tables comes from `format.gd`, in one unit a column; a popup's head has the sign and the figure, no arrow |
| The other UK scenarios fell back to cruder forms: approval's change in ink, every policy a gear, every statistic the mark of a situation | Approval is good when it rises in every scenario; an automatic board gives a policy its lever's pictogram or its group's, and a statistic one of its own name or a neutral ring |
| The end of the term called a re-elected government a failure ("307 seats · 19 short of 326" in red, beside "Majority 4" in green on election night) | The verdict is the government's ("Majority 4", "Out of office"), in one case and size on election night, the end sheet and Parliament's header; the player's own party's seats and their change are a second figure |
| Link blue on parties' names that cannot be pressed | A governing party is in bold ink; blue is a link |
| A group's support was "Approval", "back the government" and "back you"; one share was "Share of adults" and "Share of the electorate"; "The country" named three things | "Approval" for a group's, a place's and a household's; "Share of the electorate"; Parliament's tabs are "Approval by group" and "Approval by place"; a group's chart names its lines for whose approval each is |
| "The figures it moves most" in a policy's popup, "statistics" everywhere else | "The statistics it moves most" |
| A shortfall of capital was "→ −9.5" on the top bar, "✕ 9.5 short" in the popup and "refused, it needed 41.0 political capital" in the report | "9.5 short" in all three (the report falls back to the old words only where the shortfall cannot be worked out) |
| In the report's Bills, "introduced at" was green and "passed" ink | Passed, repealed and introduced are good; refused and voted down bad |
| "Nothing changed" was "no change" among figures, "0.0", "0", and words in a popup's head | A muted nought in the column's or the figure's own form (`Format.nought`, `nought_in`) |
| A change had an arrow and a sign in popups, a sign alone in sheets | The sign alone |
| A count was written in full in one place ("9,200,418") and short in another ("+1.3m"); "477.8m" for emissions could be metres | A count is grouped digits below a billion; a measure carries its unit ("461m tonnes") |
| Money with pence ("House prices +£1,324.80") | Whole pounds below a million; pence only for what is priced in them (a duty a litre, a fare) |
| In popups good or bad was on the bar and the figure was ink | The figure takes its bar's colour |
| A chosen area in Add policy was a grey tint; a chosen tab, menu item and search row the ochre tint with the ink edge | The ochre tint with the ink edge |
| "November 2025" and "Since Jan 2025" as headings side by side; a report of several months titled "Jul 2025 to Nov 2025" with no kicker | Full months in headings and titles; "THE MONTHS' REPORT" over a span |
| The crossed arrows headed a situation, a Budget line and anything with no pictogram | They mark a situation only; a Budget line takes the Budget's; a fallback is a neutral ring |
| "majority 172" small in Parliament, "Majority 144" large on election night | "Majority 172", one size |
| Losing was "Election night: you have lost office", "You lost the election: the game is over." and "Out of office" | The sheet is "Election night" either way; "Out of office" as its verdict, on the strip and at the centre |
| Strip messages with and without a full stop | Without: they are labels |

**Seen and left**, with the reason: a per cent change since the election (Parliament's issues), whole seats and the steps of a stance are still formatted where they are shown, because `format.gd` has no rule for them yet (each says "by hand:" on its line); the report's "Congestion +0.66" has no unit because the statistic is a plain number; the guide's own words are in `main.gd`, not `guide.gd`; a policy that has never changed still draws its history as a flat line; a policy with one setting can say nearly the same thing in its description and its setting's name ("The standard rate" over "VAT standard rate"), which is the model's wording.
