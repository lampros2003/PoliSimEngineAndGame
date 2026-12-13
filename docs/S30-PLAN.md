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
opposite work on the voters. That is the owner's to say, and he has been asked. Point 3 can
only be read one way.

## Decisions

| Question | Decision |
|---|---|
| Point 3 | Built now: a scandal can strike any party with seats, governing or opposition |
| What a scandal is | A chance event of the model, in the model's own terms (a chance each month, a fall in that party's support that fades), with its sizes stated as judgements beside what is published about real ones. Nothing the engine has to learn if the model format can already say it |
| A governing party's scandal | A question put to the player, as every decision of the government's is: what to do about it, each answer with its figures (S28) |
| An opposition party's scandal | News, not a question: the player did not cause it and cannot answer it. It shows where a situation shows (the strip, the month's report) and in Parliament, where the party's support is |
| The recorded hashes | They move, on purpose: this changes what the simulation computes. They are recorded again with the reason, and the hindcast is shown to stand or is recorded again likewise |
| Points 1 and 2 | Waiting on the owner's word |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S30.1 | Scandals | Model, client | A scandal can strike each party; a governing party's puts a question; an opposition's is news; both move the polls and fade; tests hold the sizes and the chances |
| S30.2 | The voters (points 1 and 2) | Model, client | As the owner says |
| S30.3 | Verify | All | Rust format, lint and tests, the behaviour tests, the hashes recorded again, the whole client suite; documents brought up to date |

## Status

| # | Status |
|---|---|
| S30.1 | In progress |
| S30.2 | Waiting on the owner |
| S30.3 | |
