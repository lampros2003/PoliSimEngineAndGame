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
| S30.1 | In progress (resumed 2026-12-16). On 2026-12-13 the agent had edited seven lines of the voters' generator when a usage limit stopped it. Those lines were set aside and the tree restored |
| S30.2 | In progress (resumed 2026-12-16) |
| S30.3 | In progress (resumed 2026-12-16) |
| S30.4 | |

On 2026-12-16 the owner asked for stage S31 (speed, bugs, look and text). S30 is built after
it.

S31 was reported the same day, and the owner said to resume ("build the page answers then
resume S30 go on all"). S30 is built beside S32 (`docs/S32-PLAN.md`), on S31's look and
engine. His words of that day also hold here: the game is English, no new accessibility work
is done, and gameplay and appearance come first.
