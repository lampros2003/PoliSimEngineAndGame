# Stage S30: what a Democracy 3 player said

## Context

On 2026-12-13 the owner passed on feedback about the game beside Democracy 3, to which it is
a spiritual successor. In his words:

1. "the changes you make decide how happy people are instead of the laws themselves"
2. "fixed ideologies and core voter base"
3. "scandals regarding both parties of the government and opposition"

Where the game stands on each, read from the model (`models/uk/politics.toml`,
`beliefs.toml`, `dilemmas.toml`):

1. True of this game. A group's approval is made of what has changed since the last election
   (its incomes, jobs where it lives, prices and time in office, public services and the
   climate, the public finances), of the government's answers to questions, and of "where the
   government stands", which is itself "clear moves of policy since 2024, net". No law
   pleases or angers a group by standing, as each does in Democracy 3 for as long as it
   stands.
2. True of this game. A group's share of the electorate is a constant
   (`group_share[group]`), and each party's base is the intercepts fitted once to the 2024
   election. In Democracy 3 a group grows and shrinks with policy.
3. Not in this game: there is no scandal anywhere in the models.

Points 1 and 2 can be read as complaints (make it more like Democracy 3) or as what the
player wanted and found (keep it): the words do not say, and the two readings ask for
opposite work on the voters. That was the owner's to say. Point 3 can only be read one way.

Asked the same day, each point with its three readings, the owner chose:

1. "Keep as it is": the player was describing the game, not asking for a change. Changes
   go on deciding, and that is to be made easier to see on screen.
2. "Slow drift, firm core": groups shift a little with policy over years, but each party
   keeps a core vote that never leaves it.

## Decisions

| Question | Decision |
|---|---|
| Point 3 | Built now: a scandal can strike any party with seats, governing or opposition |
| What a scandal is | A chance event of the model, in the model's own terms (a chance each month, a fall in that party's support that fades), with its sizes stated as judgements beside what is published about real ones. Nothing the engine has to learn if the model format can already say it |
| A governing party's scandal | A question put to the player, as every decision of the government's is: what to do about it, each answer with its figures (S28) |
| An opposition party's scandal | News, not a question: the player did not cause it and cannot answer it. It shows where a situation shows (the strip, the month's report) and in Parliament, where the party's support is |
| The recorded hashes | They move, on purpose: this changes what the simulation computes. They are recorded again with the reason, and the hindcast is shown to stand or is recorded again likewise |
| Point 1 | Kept, and shown: the rule a player must come to see (a law counts by how far the player has moved it, not by standing) is drawn where the player looks, with marks and figures and no sentence of explanation. What exactly the rule is, term by term, is read from the model first by an auditor who edits nothing, and what the screen says of it today is pictured before anything is changed |
| Point 2, the core | Each party keeps a core vote that never leaves it, whatever happens: a floor, in the model's own terms. The first month is what it is today to the last figure, small reactions stay what was fitted, and the size of the core is a judgement stated beside what is published on party identification and switching |
| Point 2, the drift | The groups whose membership is a fixed estimate (habits, circumstances, beliefs) shift with policy, over years and within stated limits; a group that has grown weighs more. Each group's mover, direction, speed and limit is stated with its published basis or as a judgement |
| How point 2 is built | Designed and tried in a separate working tree while the scandals are built in this one (both change the voters' generator), measured there (the first month, the past elections, a floor under the worst government, three terms of five years), then carried over on top of the scandals |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S30.1 | Scandals | Model, client | A scandal can strike each party; a governing party's puts a question; an opposition's is news; both move the polls and fade; tests hold the sizes and the chances |
| S30.2 | A firm core, a slow drift (point 2) | Model, client | No party falls below its core under the worst that can be scripted; groups move within their limits over years; the first month and the past elections stand; the player can see each party's core and each group's share moving |
| S30.3 | Changes decide, and it shows (point 1) | Client | A newcomer from Democracy 3, given only pictures, says what a group is reacting to and that an untouched law weighs nothing |
| S30.4 | Verify | All | Rust format, lint and tests, the behaviour tests, the hashes recorded again, the whole client suite; documents brought up to date |

## Status

| # | Status |
|---|---|
| S30.1 | Done. The first try, on 2026-12-13, was stopped by a usage limit after seven lines; those were set aside and the work started again on 2026-12-16 |
| S30.2 | Done |
| S30.3 | Done: a reader from Democracy 3, given pictures only, worked out the rule |
| S30.4 | Done on 2026-12-17 with S32: verified here, and CI green on commit `a687035` (`docs/S32-PLAN.md`, S32.4) |

On 2026-12-16 the owner asked for stage S31 (speed, bugs, look and text). S30 is built after
it.

S31 was reported the same day, and the owner said to resume ("build the page answers then
resume S30 go on all"). S30 is built beside S32 (`docs/S32-PLAN.md`), on S31's look and
engine. His words of that day also hold here: the game is English, no new accessibility work
is done, and gameplay and appearance come first.

## Record

### S30.1 Scandals

**The model** (`tools/uk/scandals.py` writes `models/uk/scandals.toml`; sizes and their
bases are in `models/uk/POLICIES.md`, "Scandals").

- A scandal can strike from month 6, while the player governs. The governing party: 2.5% a
  month, plus half a point for each year in office. An opposition party: 5% a month between
  them, the party drawn by the square root of its seats. The Northern Ireland parties and
  Others are never struck.
- The governing party's scandal is a question, one of four kinds (expenses, a contract,
  messages, conduct). Sack the minister: 8 political capital, and about 1.6 points off the
  party, fading over four months. Stand by them: nothing now, but for six months it may grow
  into a second question (let them go, about 2.7 points over six months and 8 capital; or
  stand firm, about 4.6 points over ten months). An inquiry: about 2.1 points, held for six
  months.
- A coalition partner's scandal is a question too (Liberals, Greens, SNP, Plaid). The
  centre-right and the populist right never govern beside the centre-left, so their two
  questions could never open and were removed.
- An opposition party's scandal is good news: a situation, whole for three months, fading
  over five. The centre-right loses about 3 points, the Greens about 1.2.
- Over 85 seeds a term has 2.0 government scandals and 2.6 opposition ones on average.
- Tests: `tests/test_scandals.py` (the chances, the sizes, the fades),
  `crates/core/tests/uk_dilemmas.rs` (every answer changes what it says; a test scenario
  `models/uk/scenarios/scandals.toml` makes each question open).

**The screens.**

- The question sheet shows a "Political capital" column when the answers differ in it. An
  answer that costs more than the capital left is drawn in the "against" colour and its
  button is off. Before this the engine took such an answer and charged only what was there.
- Parliament: a party with a scandal running wears a mark and the months left.
- The strip and the month's report show an opposition scandal in the good-news style. The
  report names the government's own as a question to decide, then as the answer given.
- Found on the way, and fixed: with a display, the game crashed the month after "Accept
  their resignation". A report line whose name wrapped was sized by its figure alone, and
  the report placed itself again without end. A line is now as tall as its wrapped name.
- Pictures judged: the sheet with the capital column, with an answer out of reach;
  Parliament with two scandals running; the report and the strip with an opposition scandal.

### S30.2 A firm core, a slow drift

Built in a separate working tree, measured there, then merged on top of the scandals. No
Rust changed: the model format could already say all of it. The design and its bases are in
`models/uk/politics/README.md`, "A core vote and a slow drift".

**The core.** Each voter type keeps a share of its first-month choice for good: 10% of the
youngest rising to 30% of the oldest (a judgement, set under the largest falls on record).
The rest chooses as before, and reacts a little more strongly, so that a small change moves
the vote as the fitted model does. `core_vote` is each party's core on the scale of its
support.

**The drift.** Six groups change size slowly with policy, within limits: smokers (tobacco
duty), public sector workers (public jobs), trade unionists (union law), home owners
(planning rules; renters are the rest), socialists and capitalists (against the stance on
the state: a market lean breeds socialists). A group that has grown counts for more.

**Measured.**

| Claim | Result | Test |
|---|---|---|
| The first month is what it was | All 632 national values and every column compared are the same to the last bit | `TheFirstMonth` |
| The fit to past elections stands | The tests that hold the fit pass unchanged. A point on the basic rate moves support by -0.00199 after a year, against -0.00190 before | `SmallReactions`, `test_politics`, `test_elections` |
| No party falls below its core | The worst government that could be scripted (19 levers at their most hated for a term) falls to 11.1%, against 6.1% before; its core is 7.5%. No party is below its core in any month, with a scandal running or not | `TheFloor` |
| Groups move within their limits | Over three terms of a steady lean each drifting group moves its way and stays inside its limit. Socialists go from 23.4% of voters to 19.2% under a left lean and 26.8% under a right one | `TheDrift` |
| The scandals keep their sizes | Scaled for the core, each is within 0.12 points of its stated size | `test_scandals` (unchanged) |

All in `tests/test_core_and_drift.py`. The four UK runs' hashes were recorded again: the new
states are part of every state hash.

**The screens.** Parliament's list of parties has a "Core" column with a thin bar for each
party of 5% or more: the core solid, the rest of its support lighter. A drifting group's
card shows its share of voters, where it is heading under the present laws ("23.5%, heading
for 24.5%"), what moves it as a link, and the share over time. Smokers are back on the ring, so their card can be
opened.

Left for the owner (`docs/DECISIONS.md`, 17): the core is about a fifth of a party's vote,
so in ordinary play a party stands far above it and the floor is seldom felt.

### S30.3 The audit

The auditor read the rule from the model and pictured what the screen said
(`AUDIT.md`, kept with the session's working files). The rule: a law pleases or angers a
group only by how far the player has moved it from its 2024 setting, for as long as it stays
there; the economy and services count from the last election; answers count for a set number
of months. The worst misreadings: the board drew lines from laws the player never touched to
groups, and a group's card listed "Policies that matter most to them" with laws at their 2024
setting. Three changes were proposed and are built in this stage: the group card names each
moved law with its figure; the board draws a law's line to a group only while the law stands
away from 2024 or has a change waiting; the policy card marks 2024 on its track and lists the
groups reacting now.

**Built.**

- The model gives, for every law with a reaction of its own, a row over the groups: what its
  distance from 2024 does to each group now (`tools/uk/group_laws.py`, 52 rows, with
  `group_answers` for the answers and `group_slope` to print a term in points). Tests
  (`tests/test_group_laws.py`): every row is nil in the first month and nil again when the
  law is put back; the laws and the answers add up to the two old lumps to 1e-12; slope times
  a law's row is within 10% of the measured change for single moves. A month costs about
  0.7 ms more.
- The group card: one row per law the player has moved that moves the group, the law's name
  a link, with its bar and its figure in points. "Your answers" is one row. Every other row
  has its figure too. "Policies that matter most to them" is gone.
- The board: a line between a law and a group is drawn only while the law stands away from
  2024 or has a change waiting. A moved policy wears a tick at its 2024 place.
- The policy card: a tick captioned "2024" on the slider once the law has moved, and "Groups
  now" with the groups it moves and their points. The words "as now" for a 2024 setting read
  "2024 rates" or "As in 2024".
- Parliament's stance scales caption their middle "2024".

**Read cold.** A Sonnet reader who knows Democracy 3 was given eight pictures of the cards
and nothing else. The reader said a group reacts to the laws the player has moved, for as long as
they stay moved, and that alcohol duty, untouched, weighs on no one, and was about 65% sure.
That meets this stage's test. Two more readers took the scandal screens and the whole game
(`docs/S32-PLAN.md`, S32.3). What they missed was changed:

- **What would move a group.** The group card has a fold "One step up in": up to five laws,
  each a link, with the size of one step up, a bar and a figure in points under "In a year".
  The figures come from the board's effects table, so nothing new is measured. A law at its
  top or a yes/no law is left out. Check: `people_check`.
- **Where a share is going.** The share's heading reads "23.5%, heading for 24.5%". It was
  "22.9% → 22.1%", which was read as past to present. Check: `people_check`.
- **An answer out of reach.** The capital column's heading gets a second line with what is
  left ("6.0 left") over the cost in red and the button that is off. Check: `dilemma_check`.
- **A scandal's time.** The mark in Parliament reads "Scandal · 3 mo left". Check:
  `situations_check`.
- **The core.** The parties table has a "Core" column. The core is the solid part of a
  party's bar and the rest of its support is lighter. Check: `politics_check`.

### S30.4 Verify

Verified with S32, on one tree: `docs/S32-PLAN.md`, S32.4 has the table. For this stage's
own parts: `tests/test_scandals.py`, `tests/test_core_and_drift.py`,
`tests/test_group_laws.py` and `crates/core/tests/uk_dilemmas.rs` pass; the four UK runs'
hashes, recorded again for the core and the drift, are the same on a second run; the client
checks that hold this stage's screens (`dilemma_check`, `situations_check`,
`politics_check`, `people_check`, `policies_check`, `board_check`) pass.

