# Stage S41: an early warning for borrowing, and quiet months that run on

## Context

The owner chose more polish. S40 let reckless borrowing cost about 16 points of approval and
left the warning late. S40 also halved the number of questions, so more months have nothing
to decide. A term was played again with the pledges, the cabinet, the party and the events on
(`client/tests/tour_term.gd`).

## What the played term showed

1. 23 of 55 months opened no report. 36 had nothing to decide, six in a row at most. A quiet
   month was one press for one line of two small figures.
2. "Moved most" filled with groups of voters that moved only as the whole country did.
3. "Debt rising fast" came 11 months after borrowing began to cost approval.
4. A report over several months named only the first of two waiting questions.
5. An answer taking effect stopped a run of months, though its sheet had already said what it
   would do.

## What changed

- **Borrowing rising.** A warning pennant goes up when borrowing is 1.5 points of GDP above
  the election's level and comes down within 1 point. Its card shows the rise, the approval
  it costs now, the rise at which lenders refuse new bonds, and this month's chance of that.
  When it fires the cost is about 5 points. In the played term it came 12 months before "Debt
  rising fast". It is a situation in the events mod (`tools/uk/events.py`), so the goldens are
  the same. `[play.web] situation_figures` names a card's figures.
- **Next month runs on.** Next month and Space pass the months with nothing to tell and stop
  at the first month with something: a question, a bill, a pledge, an election, a situation,
  party or cabinet news, or an answer's chance gone wrong. A run also stops after 12 months,
  in the month before an election, when a sheet opens, when a new urgent pennant goes up, or
  on a second press. The months passed show in one report, headed for example "August 2025
  to October 2025". It is scenario data, `[play] run_on = 12`; a scenario without it plays one
  month a press.
- **Moved most** counts a group only by how far it moved apart from the whole.
- **The report's Question section** lists every waiting question.
- **An answer taking effect** does not stop a run.

## Pacing, one played term before and after

| | Before | After |
|---|---|---|
| Presses for 55 months | 55 | 36 |
| Presses whose report opened | 32 | 32 |
| Presses with nothing to decide | 36 | 19 |
| Longest run of such presses | 6 | 4 |

The model's months are the same. The player presses less to pass the quiet ones.

## Checks

- `tests/test_finances.py`, `EarlyWarning`: the warning comes early on a reckless course, ends
  when borrowing falls back, and stays off on a moderate course.
- `client/tests/situations_check.gd`: the warning begins before "Debt rising fast", the
  report names its start and end, the pennant shows, and the card's four figures are right.
- `client/tests/feel_check.gd`: each press's months, each run's heading and why it stopped,
  every situation change and answer named, every waiting question listed, the group lines in
  Moved most, a run passing an answer, and a second press stopping a run.
- `client/tests/keyboard_check.gd`: Space now runs on, and the check expects that.
- The Windows test build: the upload step dropped the hidden `.godot` folder, so the
  download opened on a grey screen. The step now keeps hidden files.

## Verified

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (346, 1 skipped),
8 goldens the same, the client built, 40 client checks.

## Left for later

- After a run, the top bar and the centre show only the last month's change in approval.
- "Borrowing rising" and "Debt rising fast" can both be on the strip late in a term.
- On a cautious course political capital still reaches 60 to 67 unused.
- The heading "Question" stays singular when it lists several.
- Air pollution enters Moved most with very small moves, and its line wraps.
- Two questions waiting at once did not happen in the played term; only the check shows that
  fix.
