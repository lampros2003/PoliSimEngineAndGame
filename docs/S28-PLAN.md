# Stage S28: read cold again, and a question's answers in figures

## Context

S27 put the game before three readers who had been told nothing and changed sixteen things
they misread. By the rule that stage wrote (`docs/DESIGN.md`, 28), the screens are read cold
again after such changes, by readers who have not seen them before. And one thing those
readers asked for was left: a question put to the government says what each answer does in
the model's words and shows no figure, so the largest decisions in the game are the only ones
made blind ("the choice is half blind"). The owner's word of 2026-11-30 was to keep working
overnight.

## Decisions

| Question | Decision |
|---|---|
| Who reads | Two new readers, told nothing: one who plays strategy games, one who does not see red from green. This time the pictures include the first-minutes guide, which the last readers did not see |
| What an answer shows | What a bill shows: where it leaves approval and the budget in a year, and whom and what it moves most, in the same forms as a policy's card. Worked out by the engine's own forecast from the game as it stands, on a thread, never by the client |
| What it must not do | Change what an answer does, or the model's words for it. No recorded hash may move |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S28.1 | The second reading | Review | Two readers' answers, compared with what each thing means; what S27 fixed is read rightly, or is listed again |
| S28.2 | An answer's figures | Bridge, client | Each answer on a question's sheet shows what it would do in a year; a check holds the figures against the game played out |
| S28.3 | What the readers found | Client | Each misreading fixed, put to the owner, or listed with its reason |
| S28.4 | Verify | All | Rust format, lint and tests, the behaviour tests, the recorded hashes and the whole client suite pass; documents brought up to date |

## Status

| # | Status |
|---|---|
| S28.1 | Done (2026-11-30). Nineteen pictures, two readers. What S27 changed was read rightly: "Your answer to …" as the player's own decision, the capital's account to the tenth, why a run was short, Add, the deficit in the gap between the Budget's bars, the top bar unchanged from month to month, the House matched to its table by the counts; the colour-blind reader named seven badges of seven rightly, "but only just". Ten things still misread or not read, one of them the owner's (the ring), one this stage's other half (an answer's figures) |
| S28.2 | Done (2026-11-30). Each answer on a question's sheet shows what it would do: a row an answer, with the model's words kept, and columns for approval, the Budget balance and the two things the answers differ on most, each a change from now with its mark. The engine works it out (`Session::answers`): each answer given on its own copy of the game, the copies run month by month together, and all stop where the game itself would stop to ask its next question, so the heading says "By September 2025" and says "In a year" only when a year ran. It never assumes an answer to a question not yet asked. A Rust test holds each answer's figures against the game played out with that answer, row for row and hash for hash; a client check gives an answer while the figures are still being worked out (the buttons work at once), plays the months, and requires the game's own figures to match those shown. An answer costs no political capital (a question is not a bill), and the sheet says so. The engine now takes `plain` on a lever and a param; the capital's lever and its six params are marked |
| S28.3 | Done (2026-11-30). 7 fixed, 1 the owner's, 2 left, each below |
| S28.4 | Done (2026-11-30). `cargo fmt`, `cargo clippy` with warnings as errors and `cargo test` pass (three new tests for an answer's look ahead); the 250 behaviour tests pass (three new, for a plain lever or param); every recorded hash is the same. `tools/check_client.py` passes whole (40 lines) with the speed budgets as written: a popup open in 89 ms against 120, a month in 35 against this machine's 153, a hover in 1.5 against 16, no redraw in an idle second. Checks that changed: the dilemma check (the UK's first question: its figures, an answer given before they come, the game played out against them; the report after an answer), `feel_check` (the guide's five steps, each pointer on its thing at three sizes), `plates_check` (a question's plate by the rule for its window, at two heights), `contrast_check` (a link a line, dots or dashes; a hollow head's hole open). No expectation was weakened |

### What the second reading found, and what became of it

| Misread or not read | Outcome |
|---|---|
| The reader who sees the colours took a statistic's red, broken ring for a problem; the colour-blind reader, who sees no red in it, read the same ring rightly at first sight ("a thing you want less of") | The owner's open decision 1. It is the red that is misread, not the ring: said on his page |
| The report of a run said "Stopped by a question: Decide: Steelworks to close" after the question had been answered, beside a pennant giving the answer | Fixed: the report's line becomes the answer's words when the answer is given; no "Decide" for a question no longer waiting remains on the screen (held by the dilemma check) |
| For the colour-blind reader a link that helps and a link that harms looked the same ("dark dashes alternating with pale dashes") | Fixed: an unbroken line for the better, round dots with nothing under them for the worse, heads the same size, the hollow one's hole at least 2 px. Read through the simulation again, the seven links into GDP are told apart at once |
| The guide's third step pointed at "Bank Rate", not at the ring of groups; its first step's frame cut through two names | Fixed: each step's pointer ends on the thing it names (the ring is framed by a circle; a node's frame is tight; the node framed is one whose frame crosses no other name). `feel_check` holds it at three sizes |
| Neither reader found the key until the end, and both needed it | Fixed: the guide has a step for it ("The key / What every mark means.") before the last |
| GDP's pictogram was an arrow pointing up, taken for a trend or for the badge that means neither | Fixed: a crate; Productivity's (a cog with a rising arrow) is a stopwatch and House prices' (a house with a rising arrow) a house with a price tag |
| A question's answers showed no figures | Fixed: S28.2 |
| "introduced at Minimum service levels" wrapped badly in the report | Fixed: a long outcome has a line of its own under the bill's name |
| A struck-through price on a bill that would fall: "free, cancelled, or something I can't afford?" (both guessed rightly that it would not be charged) | Left: the guess was right, and the cross and "2 short of 326" beside it say why |
| The smallest parties' colours cannot be told apart in dots a few pixels across, by either reader | Left: both matched every block to its row by the count under it, which is what S27 added the gaps and counts for |

**Seen and left**, with the reason: questions come close together in the UK model, so an answer's figures often reach only three or four months ("By September 2025") before the next question would stop the game: honest, but short; the columns after approval and the Budget balance are chosen by size, which picked Growth and the Trade balance for the pay claim where the NHS waiting list would have told more; three answers to the gilt crisis repeat in the model's words the sizes the figures now show; approval falls under every answer where it is drifting down anyway (the difference between the rows is what the choice does); the sheet says in a line that an answer costs no political capital, the one sentence this stage added to a screen, because five cold readers asked.
