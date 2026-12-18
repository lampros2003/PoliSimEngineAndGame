# Stage S40: polish over a term with everything on

## Context

The owner chose more polish. A whole term was played with the pledges, the cabinet, the party,
the events and the opposition on (`client/tests/tour_term.gd`), and each month was
photographed. During the stage the owner answered the decision page:

- the opposition of S39 is needlessly complex and goes;
- questions should come less often, "about every 4 months maybe more";
- the cap on the borrowing penalty should be higher: "It should be able to sink a government";
- the party's base feels right, and more polish comes next.

## What the played term showed, and the fix

1. A question opened on top of the month's report. It now waits: the main button reads
   Decide and the question's pennant leads the strip.
2. Answer pennants stayed for the whole of an answer's life and filled the strip. They show
   for three months.
3. Political capital sat near 85 for most of the term, so no price mattered. Income slows
   above 50 and stops at 100 (`party_capital_slow_from`). The peak is now about 46 and the
   election is reached with about 27.
4. The capital account did not name what an answer took. It reads "your answer −10.0" and
   "near the top −2.4".
5. The month's report led with small things. Its order is now Election, Approval, Bills,
   Your answers, Your pledges, Party, Cabinet, Situations, Political capital, Moved most,
   Question.
6. Urgent questions and deck questions fell in the same month. The deck stays quiet when two
   questions are already waiting (`events_asking`).
7. Some figures had no unit. A missed pledge reads "−1.5 pts" and the party's "Since start"
   reads "−8.6 pts".
8. The tour tool lost its place on some sheets. It was fixed so a term plays through.

## The opposition is removed

`models/uk/opposition`, `tools/uk/opposition.py`, `client/scripts/opposition.gd`, its check
and its tests are deleted, with `[play.opposition]`, its plates, its outcome and its row in
approval's causes. Parliament and the strip are as before S39. The play mods are the cabinet,
the party and the events.

Kept from S39, because they are general: the `look_ahead` flag and every roll that ends
`and not look_ahead`, the "It backfired" line in the report, the empty cell for an answer
with no chance, and the Rust test. The scandal in an opposition party (S30) is untouched.

## Fewer questions

`pace_first` is −0.45 and `pace_step` 0.2, clamped. After a question there are three months
with none, then the chance is 15, 35, 55, 75, 95%. Triggers, the 75% deal and the repeat
limits are as they were.

24 seeds, random answers:

| | Questions a term | From the deck | Share of months with one | Longest quiet run, mean / max |
|---|---|---|---|---|
| Before | 35.8 (31 to 42) | 22.2 | 0.62 | 2.2 / 4 |
| Now | 17.5 (15 to 21) | 3.6 | 0.29 | 5.5 / 6 |

No month has two deck questions or three questions of any kind.

## Borrowing can sink a government

`tools/uk/voters.py`: `vote_finances_from` 0.02, `vote_finances_reckless` 0.05,
`vote_finances_worst` 1.0. The penalty is as it was while borrowing is at most 2 points of
GDP above the election's level. Past that its cap grows, and is full at 5 points.

| Rise in borrowing, points of GDP | Approval lost, points |
|---|---|
| 1.2 | 3 |
| 2.0 | 7 |
| 2.6 | 10 |
| 4.1 | 15 |

Gilt refusals hold a four-year rise to about 4.5 points, where the cost is about 16. None of
the 12 scripted courses borrows more than 2 points, so none of them moved.

The gilt question comes at month 15 or 16 on a reckless course, and the report's "Borrowing
since the election" row shows the cost every month.

## Balance of the deck

6 seeds by 12 courses, approval at the election. The bracket is against the same course with
no deck.

| | No deck | First answer | Random | Careful |
|---|---|---|---|---|
| Before | 24.95 | 23.82 (−1.13) | 25.55 (+0.61) | 25.12 (+0.18) |
| Now | 25.99 | 25.37 (−0.62) | 25.91 (−0.08) | 26.80 (+0.81) |
| Courses of 12 keeping office, now | 7 | 7 | 7 | 8 |

Answers changed in `tools/uk/events.py`:

- a junior post for the back bench: party +5 (was +3);
- a full trade deal: exports +1.5% for 10 capital (was +0.5% for 15); a small one +0.6% for 4;
- a campaign aimed at young or older voters: standing +0.11 (was +0.03), about half a point
  of approval over its year for 10 capital;
- the hospital team: treatments +3% for 10 capital (was +1% for 12);
- admitting a pledge is behind: this now halves what each missed pledge costs at the
  election.

Every answer still costs something, and no answer is best in every column.

## Checks

- `tests/test_deck_balance.py` (new): 4 courses by 3 seeds. Random answers lose less than 1.2
  points against no deck; careful answers gain 0.2 to 2.0 and beat random by 0.2 and the
  first answer by 0.4.
- `tests/test_events.py`: 14 to 21 questions a term, 0.24 to 0.36 of months, longest quiet run
  at most 7. Every question is still seen, in games played at the old pace.
- `tests/test_finances.py`: `test_reckless_borrowing_can_sink_a_government`.
- `tests/test_party_base.py` and the client checks `dilemma_check`, `capital_check`,
  `bill_vote`, `full_term`, `events_check`, `party_check` cover the fixes in the list above.
- `tests/test_opposition.py` and `opposition_check` went with the feature. No other check was
  removed or loosened.

- `cabinet_check` failed once on Windows CI: it read a look-ahead made before the bill was
  typed. It now waits for the one with the bill in it.

## Verified

2026-12-18, here: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (343, 1 skipped),
8 goldens the same, the client built, 40 client checks.

## Left for later

- "Debt rising fast" fires at months 20 to 33 on a reckless course, when the cost is already
  7 to 13 points. A pennant at a rise of about 1.5 points of GDP would warn in time. It is a
  base situation, so moving it changes the goldens. First item of the next polish stage.
- With fewer deck questions, the narrow questions are rarely seen in one term.
- Whether the new pace and the new cap feel right is the owner's to say after play.
