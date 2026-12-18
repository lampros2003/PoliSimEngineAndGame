# Stage S38: more questions and events

## Context

On 2026-12-17 the owner said "Build more events". The term played in S37 had long quiet
stretches: about 14 questions in 54 months, with a longest quiet run of 10 months on
average. The cabinet (S35), the party's base (S36) and the pledges (S33) each had a screen
but almost never asked the player anything.

## Design

- 29 new questions, written by `tools/uk/events.py` into the mod `models/uk/events`. The
  scenario names the mod with `[play.events]`. A game without it plays as before.
- Five kinds:
  - Cabinet (5): a bid for health money, two ministers at odds, a gaffe, a backbencher who
    wants a job, a minister who asks to carry a bill.
  - Party (5): conference, a union law, a backbench bill, a donor, a by-election.
  - Pledges (10): one mid-term review for each of the 8 pledges, an attack on a broken
    pledge, a windfall.
  - Openings (4): a trade deal, a royal commission, a campaign, a pact.
  - Country (5): a hospital trust, tech layoffs, a heatwave, a council that goes bust, a
    builder that goes bust.
- Each question has a trigger that fits the state of the game. A review comes only for a
  pledge the player made and only when it is off course at mid-term. A pact comes only with
  rebels and a working majority under 40. The model keeps no record of past votes, so that
  rule stands in for "after a close vote".
- Each answer costs something. `events_check` fails if one answer is as good as another in
  every column and better in one.
- Pace: from month 3 the deck draws with a chance of 45%, 75% or 95% after 0, 1 or 2 quiet
  months. It never puts a question beside another one. Each game is dealt 75% of the pool,
  so two terms differ. A question comes at most twice a term, 30 months apart. There is one
  review per pledge and two reviews a term.
- The question sheet changed for every question, old and new. It used to show where each
  figure would end up, so an answer that changed nothing seemed to cost approval. It now has
  one muted row, "Whatever you choose", and each answer shows only its own difference. An
  unchanged cell is empty. A column that no answer changes is dropped, except Approval. The
  month's report shows the answer's own part in the same figures.

## Stages

| # | Stage | Check | Status |
|---|---|---|---|
| S38.1 | The mod, 29 questions, the pace | `tests/test_events.py` (12 tests) | Done |
| S38.2 | The client shows them; older checks run with the deck at rest | `events_check`; `REST` in `tools/check_client.py` | Done |
| S38.3 | Read cold, then fix: the sheet, answers with a plain winner, triggers, wording | `dilemma_check`, `events_check`, `tests/test_events.py` | Done |
| S38.4 | Verify, record, merge | The whole suite here; CI | Done on 2026-12-18 when CI is green |

## Record

### Pace, 54 months, mean over the test seeds

| | Before | After |
|---|---|---|
| Months with a question | about 1 in 4 | about 63% |
| Questions a term | 13.8 | 30 to 42 |
| Longest quiet run | 10 | at most 5 |
| Months with three questions | 5 | 0 |
| Share of questions two terms have in common | 0.65 | about 0.5 |

### What the cold reader found in the first pass

A reader who had not seen the game read all 29 sheets.

1. "Nothing changes" answers looked costly, because the sheet showed end figures. Fixed by
   the new sheet.
2. Six questions had a plain best answer. Each now costs something:
   - Trade deal, in full: farmers think less of the government for a year.
   - Backbencher's job: 8 capital for the job; a promise costs party standing.
   - Pledge review, "Put more in": 10 capital and £3.3bn to £6.6bn a year. The sheet has a
     column "If missed at the election".
   - Hospital trust, send a team: 12 capital, and public sector workers think less of the
     government for 6 months.
   - Two ministers at odds, split the difference: both lose 10 loyalty.
   - Campaign: the other age group thinks a little less of the government.
   - The check then caught three more (the attack on a broken pledge, the pact, the council)
     and they were fixed the same way.
3. Some questions came at the wrong time. Triggers were tightened and each is held by a
   test.
4. Vague words gave way to figures. The by-election shows the chance of losing the seat for
   each answer (18%, 25%, 33% at the opening state).

### Other changes

- `tests/test_words.py` reads the mods too.
- The client takes `--params=` so a check can set model parameters.
- Business confidence is shown in points.
- Waiting dashes on a card lost their fade, which had too little contrast.

## Verified

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (161), `tools/run_tests.py` (337),
8 goldens the same, the client built, 40 client checks.

## Left for later

- The look-ahead on a question is three months. Some answers act for a year or more, so the
  sheet shows only the start of their cost. The answer's text gives the yearly figure.
- Whether about 36 questions a term is the right number is a matter of feel. It is one
  parameter set (`pace_first`, `pace_most`, `dealt`) and is on the decision page.
- A lost by-election moves one seat and nothing else.
- The opposition still does not act. It is the next candidate stage.
