# Stage S39: an opposition that acts

**Removed on 2026-12-18 in stage S40, at the owner's word: "needlessly complex".** This page
records what was built. The look-ahead rule (a look-ahead never shows how a roll falls) stays.

## Context

The owner is asleep and asked for autonomous work. The decision page listed three next
stages; events were built in S38 and this was the second. Until now the player's rivals
were figures in a poll. Nothing the opposition did was seen, announced or answerable.

## Design

The mod `models/uk/opposition` is written by `tools/uk/opposition.py` and named by
`[play.opposition]`. A game without it plays as before.

- **Leader.** The largest party with seats outside government leads the opposition. Each
  party has a named leader. Parliament shows the leader, the party's poll share and the
  campaign.
- **Campaign.** From the 4th month one campaign runs at a time, for 6 to 9 months, on one
  of eight subjects: the NHS waiting list, crime, inflation, borrowing, net migration, homes
  built, unemployment, the tax burden. The pick leans toward the figure that has got worse
  most since the election. The same subject never runs twice in a row.
- **Announced.** A pennant, "Opposition campaign: X", stays on the strip while it runs. Its
  card shows the figure at the election and now, and the approval the campaign has moved.
- **Effect.** Each month the figure is scored against its value when the campaign began and
  at the election. Worse costs up to 0.25 points of approval a month and better gains up to
  0.15. One campaign can cost 2.5 points and gain 1. What it moved fades over 6 months
  after it ends. The player answers by fixing the figure.
- **Named.** Approval's causes list has a row "Opposition campaign".
- **Stops.** A scandal in the opposition's party ends the campaign, and the next starts
  3 months later. An election ends it. Nothing runs while the player's party is out of
  government.
- **Three questions** in the events deck:
  - "The opposition attacks", in months 3 to 5 of a campaign whose figure is worse. Announce
    money (a budget cost, the campaign costs half for the rest of its run), attack their
    record (8 capital, a point gained, or lost if it backfires), or say nothing.
  - "The opposition's offer" to pensioners or to renters, in the last year before the
    election, one a term. Match it, say it cannot be paid for, or ignore it.

## Stages

| # | Stage | Check | Status |
|---|---|---|---|
| S39.1 | The mod: leader, campaign, effect, questions | `tests/test_opposition.py` | Done |
| S39.2 | The client: pennant, card, Parliament, causes row | `opposition_check` | Done |
| S39.3 | A look-ahead does not show how a roll will fall | `answers.rs`, `opposition_check`, `events_check` | Done |
| S39.4 | Verify, record, merge | The whole suite here; CI | Done on 2026-12-18 when CI is green |

## Record

### The roll on the sheet

The session read the first pictures and found that a question's sheet showed whether a
gamble would work, because the look-ahead used the game's own seed. This was true of S38's
donor and by-election too.

- Every look-ahead copy of the game sets the parameter `look_ahead` (in `Session::fork`).
  The real game never sets it, so its draws and the goldens are the same.
- Each roll ends `and not look_ahead`: the gift that comes out, the by-election lost, the
  attack that backfires, the leadership vote lost, the scandal that grows.
- The sheet shows the answer when it works, and a column gives the chance. The answer's
  words say what going wrong costs.
- When it goes wrong in play, the month's report has its own line, "It backfired", with
  the chance and what it did.
- A forecast made while a chance answer waits also shows it working.

### Other fixes from the pictures

- An answer with no chance has an empty cell in the chance column.
- The attack names its subject.
- The card's "Approval so far" has one decimal, like the causes row.

### Balance

The do-nothing game's approval at the election, over 8 seeds, falls by 0.7 points on
average with the mod, and by 1.8 at most. The monthly loss was cut from 0.3 to 0.25 to keep
it under 2.

## Verified

2026-12-18, here, after the last change: `cargo fmt`, `clippy`, `cargo test` (162), `tools/run_tests.py` (349),
8 goldens the same, the client built, 41 client checks.

## Left for later

- The mod takes the player's party to be the centre-left, as the model's own
  `player_governs` does. A scenario with another governing party would need that changed.
- The opposition makes no pledges of its own beyond the one offer before the election.
- Smaller parties do nothing.
- Without the mod the do-nothing game ends at almost the same approval on every seed. Most
  of the spread between games now comes from the opposition and the events.
