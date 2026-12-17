# Stage S37: polish, a whole term played

## Context

On 2026-12-17 the owner chose polish as the next stage. Pledges (S33), the cabinet (S35) and
the party's base (S36) went in one after another and each was checked alone. Nobody had
looked at a whole term with all three on.

## Method

1. One agent wrote a driver that plays a term through the real controls and takes a picture
   wherever the game asks or tells the player something: `client/tests/tour_term.gd`, a tool
   and not a check. A run takes about five minutes and gives 90 pictures and a log with a
   line for each month.
2. The agent listed the ten worst things it saw. The session read the log and the pictures
   and decided what to fix.
3. The same agent fixed them and played the term again.

## Stages

| # | Stage | Check | Status |
|---|---|---|---|
| S37.1 | Play a term and photograph it | The pictures and the log | Done |
| S37.2 | Fix what the term showed on screen | `cabinet_check`, `party_check`, `full_term` | Done |
| S37.3 | Find why approval slid, name the causes, cap the one unfair term | `politics_check`, `tests/` | Done |
| S37.4 | Verify, record, merge | The whole suite here; CI | Done on 2026-12-17 when CI is green |

## Record

### S37.1 What the term showed

The scripted player picked three pledges, passed bills towards them, cut taxes without
paying for it, reshuffled once and answered every question. It lost the election with 33
seats: approval fell from 34.5% to 13.9%. One pledge was kept. Standing with the party fell
from 75 to 20. 27 of 55 months had nothing to decide; no month had three things at once.

### S37.2 Fixed on screen

- The strip: a question, a cabinet or party warning and an empty post always show first and
  never fold under "N more". Situations fold first, good news before bad.
- An empty cabinet post shows a yellow pennant that opens the Cabinet sheet at that post.
- A question in the last year before an election showed the wrong approval figure for every
  answer (about +19 pts), because the look ahead ran past the election. It stops at the
  election now.
- The policy card: the minister's saving reads as part of the price (the full price struck
  through, the price paid, the minister's roundel and the saving). The look-ahead line reads
  the same way for every minister and fits one line.
- The month's report: "Standing 34 → 31" under Party; a cabinet line is the post on the left
  and the outcome on the right; the report of the election month waits under election
  night's sheet and carries no stale warning.
- "Last month" and "Next" head those figures on the Cabinet sheet and the party block.
- Board names keep clear of the pledge tracker. Parliament's sheet no longer cuts a row in
  half at rest.

### S37.3 Why approval slid

Measured on the same scenario and seed:

- A government that does nothing falls from 33.9% to 23.9% (28.4% without pledges, cabinet
  and party; the gap is the broken pledges).
- In the tour's course nearly all of the slide was one term of the vote model: the penalty
  for borrowing more than at the last election. It grew as the square of the rise, had no
  limit, and nothing on screen named it. It cost about 20 points.
- The recession and the high inflation came from the player's own bills and answers.
- 6 of 12 scripted courses keep office. The best (plans for poverty and child poverty) takes
  336 seats. Unfunded tax cuts lose.

Two changes:

- **Approval's causes are named.** The generator writes each term of the vote model as
  points of approval. Parliament's sheet lists them since the start ("Borrowing since the
  election −4.8 pts", "Time in office −2.1 pts"), with links to the board. The month's
  report has an Approval section when approval moved by half a point or more, with the three
  terms that moved most.
- **The borrowing penalty is capped** (`vote_finances_most` = 0.4 of score, about 7 points).
  The fits to past elections pass and the eight saved runs are the same. Doing nothing is
  unchanged at 23.9%. The tour's course now ends at 20.3%, still a loss.

### S37.4 Verified

Run in the session on 2026-12-17: `cargo fmt` and `clippy` clean; 160 Rust tests; 325 Python
tests; the eight saved runs the same; the client built; 39 client checks.

### Left for later

- Half the months of a term ask nothing of the player. More questions and events would
  fill them; that is a stage of its own.
- Political capital piled up to 62 in the tour with nothing inviting its use. The top bar
  shows it plainly.
- Whether the cap on the borrowing penalty is the right size is for play to say
  (`docs/DECISIONS.md`).
