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
| S28.1 | In progress |
| S28.2 | In progress |
| S28.3 | |
| S28.4 | |
