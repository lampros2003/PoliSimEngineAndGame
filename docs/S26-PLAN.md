# Stage S26: one design again

## Context

S22 read every screen side by side and made one design of what many hands had changed.
Three stages and eleven sets of hands later (S23's loose ends, S24's and S25's work for
readers who were shut out) it was time to look at the whole again, by the same method. The
owner's word of 2026-11-30 was to keep working overnight; his standing rules hold
(`docs/PLAN.md`, Decisions), and the rules of one design (`docs/DESIGN.md`).

## Decisions

| Question | Decision |
|---|---|
| How to find what has drifted | As S22: an auditor who edits nothing photographs everything and reads the same kind of thing on different screens side by side, against the 25 rules |
| One green and one red | S24 gave rings, bars and pennants a deeper red and a stronger green so that colour could tell good from bad for readers who do not see red from green. S25 gave every verdict a mark that is not colour, and put the figures' colours back. That left two greens and two reds side by side, which the audit read as a mistake. So: every verdict a fill carries gets its sign too (a link, a voter gauge), and then the fills also go back to the colours the owner approved. One green, one red, each with its text shade, and a mark wherever either means better or worse |
| What "hollow" means | The whole mark: a mark for the worse is an outline, one for the better solid, wherever it stands. The board's badge becomes the top bar's arrow |
| Which approval is "Approval" | The player's own party's, everywhere: it is what political capital is earned on. A coalition's total has its own word |
| The model's words | They are read by the player (a description, a tooltip), so they are held to the same rules: no stage tags, no modeller's words. A test reads the models for them |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S26.1 | The audit | Review | The list of what differs, with the pictures that show it and the form that should win |
| S26.2 | One form for each | Client, model text | Every finding fixed or listed with its reason; every check passes |
| S26.3 | The rules, held | Docs, checks | The missing rules written; what a script can hold is held |
| S26.4 | Verify | All | The whole client suite passes; pictures read; documents brought up to date |

## Status

| # | Status |
|---|---|
| S26.1 | Done (2026-11-30). Some 300 pictures; 23 findings, three that would mislead a player (two figures both called "Approval" in a coalition; the hollow arrow and the hollow badge meaning opposite things; a bill the capital cannot pay shown as passing in Add policy), and ten rules missing |
| S26.2 | Done (2026-11-30). 19 fixed, 1 partly, 3 left as taste, in five lots (the marks and colours of fills; Parliament, figures and words; the model's own words; the generators; two refinements), each below |
| S26.3 | Done (2026-11-30). `docs/DESIGN.md`: rules 1, 5, 7, 12, 13, 17, 18, 21 and 23 reworded to take in what the audit found missing. Held by scripts: every verdict a fill carries has its sign, read from the drawing code (`contrast_check`); the model's words (`tests/test_words.py`); the generators and the committed model agree (`tests/test_generated.py`); the bar's order of giving way with a mod on (`bar_check`); one figure called Approval, the Coalition's another (`politics_check`, `bill_vote`); a bill the capital cannot pay never ticked (`capital_check`); no tooltip over the next stop on the bar and strip (`reader_check`) |
| S26.4 | Done (2026-11-30). `tools/check_client.py` passes whole (40 lines) with the speed budgets as written: a popup open in 82 ms against 120, a month in 41 against this machine's 168, a hover in 1.2 against 18, no redraw in an idle second. The behaviour tests pass (247, where there were 234: `test_words.py` and `test_generated.py`; one skipped, the generators that need downloads); every recorded hash is the same; `cargo fmt` is clean and no engine or bridge file changed. The model's files changed in their words only (a script checked that nothing but `doc` and `label` values and comments moved), so saves made before this stage load as migrated. Checks that changed: `contrast_check` (95 pairs; a sign on every verdict a fill carries, where it held the fills 25 apart), `politics_check` and `bill_vote` (Approval and the Coalition; "voted down, 324–326"), `capital_check` (a card's cost in ink; "N short" in Add policy), `reader_check` (the bar and strip walked with a question waiting), `bar_check` (the count of mods given up first), `start_screen` (the kicker's words), `situations_check` (a drawn mark takes its fill), `budget_dump` (a total with a comma is quoted). No expectation was weakened |

### What differed, and the form that won

| Differed | Now |
|---|---|
| In a coalition "Approval" was the player's party on the top bar (33.4%) and the governing parties together in Parliament's head (55.0%) | "Approval" is the player's own party's share everywhere. Where more than one party governs, the governing parties together are the "Coalition": its share beside Approval in Parliament's head, "Coalition by group" and "by place", a group's card and gauge, the report's lines, and its seats on election night. With one party governing nothing says Coalition |
| The most-read tooltip was a developer's note ("The player's bloc's share of voting intention, in government or not (stage S13.7): …") | The model's words are edited as copy for the player: 158 names and descriptions in the UK model rewritten, every stage tag and file name gone from them, "party" for "bloc", modellers' reasoning moved into comments. That tooltip is "Your party's share of voting intention, in government or not. Political capital is earned on it". `tests/test_words.py` fails on a stage tag, a modeller's word or a description over 250 characters in any text a player can reach |
| Hollow meant the worse on the top bar's arrow and the better on the board's badge (a solid disc with its triangle knocked out) | One meaning, of the whole mark: the board's badge is the top bar's arrow, on a small disc of card stock |
| An olive figure beside a bluish-green bar, a brick figure beside a crimson one: two greens and two reds | One green and one red, the pair the owner approved, fills and text shades alike. Every verdict a fill carried by colour alone got its sign first: a link for the worse is dots with a hollow head (dashes and a solid head for the better); a voter group's gauge under the floor is hollow; a bad situation's flag is hollow. So S24's hold (fills 25 apart for four kinds of sight) is replaced by a sign on every verdict, read from the drawing code |
| A keyboard tooltip covered the next Tab stop on the top bar and the strip | It goes under the strip, clear of both rows, under its control; the next stop is taken from the screen's Tab order |
| A bill the capital cannot pay was ticked as passing in Add policy and crossed on its card | "✕ N short" in both; a card's cost and its coin are ink (a price is not a verdict) |
| "full" beside the capital was ochre on the top bar and ink at the centre | Ink: ochre is what waits, not a state |
| The player's own party's change was ink in Parliament's table and green on the top bar | Coloured and marked in both |
| Under "Since the election" a nought was ink and stood 12 px in from its heading | A muted nought; in a row of tiles every figure stands flush under its heading and a mark hangs into the gap |
| A vote was "324–326" on the card and "324 to 326" in the report | "324–326" wherever it is read (`Format.vote`); "324 to 326" where it is spoken |
| Loading a save was "Continue saved game", "Load" and "Load your save" | "Load" |
| Valmora's Budget mixed units in a column ("Cr 548.3m" under "Cr 12.38bn") | One unit a column, amounts as well as changes. The UK's totals read "£1,121.34bn" where they read "£1.12tn" |
| The French game said "PUBLIC DEBT", and "Economy", "Tax" and "Welfare" on the board's rim | Translated; the test above fails on any label a language file leaves out |
| The answered question's sheet dropped its kind and kept the ochre plate of a question waiting | Built as the asked one: kind, title, the question's words, "YOUR ANSWER" and until when it holds; the print's blue, not ochre |
| A household tile's change did not say its period, and a nought dropped its line | "−0.5% in a year"; a muted nought keeps the line |
| "UNITED KINGDOM +1" for one mod read as a change | "UNITED KINGDOM · 1 MOD", and the count is the first thing the bar gives up when short of room, before any figure (the mods stay in the tooltip and the spoken name) |
| The Keyboard sheet listed no arrow keys and carried the credits | Every key listed; the credits on a sheet of their own, from the Menu; the Menu shows the key of each item that has one |
| A voter group's gauge told good from bad by colour alone | Hollow under the floor |
| (found on the way) Most of the UK model's files are generated by `tools/uk`, and S23's plain-number marks and this stage's words had been put in the generated files, not their sources: the next run of a generator would have undone both | The sources carry them, each generator reproduces its committed file, and `tests/test_generated.py` fails when the two part |

| (found on the way) In a coalition the scale over "by group" stopped at 50% and the word "national" was drawn over its last figure | The scale reaches the next tenth above its largest figure, and the word stands on the side that has room |
| (found on the way) The UK's sensitivity report had not been rerun since S9.4 | Rerun: the natural rate of unemployment now moves GDP by £11bn to £12bn either way where it moved it £0.1bn, the slumps that last (S14.5) carrying it into output |

**Seen and left**, with the reason: the Budget's lines keep the short names of a budget table ("Income tax" under "Revenue") though the card each opens is "Income tax receipts"; the strip's line gives a change without its verdict (running words); the board from month two is busier than it was at S22, most statistics wearing a ring and a badge (taste; the owner has the marks before him, `docs/DECISIONS.md`, 14); one generated file, the voters' intercepts, is held to the generator within 1e-12 and not byte for byte (the households changed at S14.5 and the fit was never rerun: the sums run in another order); the generators that need downloads are not run by the test, and none of it runs on Windows, whose exp and log differ in the last digit, as the hindcast already does not; a mod's own name and description on the start screen cannot be translated (a language file has no place for them: an engine change); with the count of mods given up first, it shows only on a bar some 2,140 px wide or more.
