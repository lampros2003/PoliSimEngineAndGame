# Stage S36: the party's base

## Context

The core vote of S30 was wrong and was removed in S34. On 2026-12-17 the owner said what he
meant, on the decision page: a mix of "each party has base groups" and "your own party holds
you to its beliefs", and: "it is also famous facet of british politics, i.e. trade unions
support the labour party but there is conflict with new labour wanting to oppose them but
finding difficulty etc. something like this mix".

His other answers the same day: the cabinet feels right; next, polish what is there; he
will find outside testers himself.

## Decisions

Made by the session, as a designer would, and open to the owner's change.

| Decision | Choice | Why |
|---|---|---|
| What a base is | Two or three of the game's groups for each party, from the model's own data | Nothing invented that the data can say |
| What the party wants | A place on each belief the model already has | The laws' distance from it can be measured |
| One new figure | The governing party's standing with its leader, 0 to 100 | One thing to watch |
| What low standing costs | Rebels on the government's benches, less political capital, then a leadership challenge | Each is shown before it bites |
| What moving away buys | What the game gives already: other groups' approval | No new bonus |
| No vote floor | The S30 mistake is not repeated | His word |

## Stages

| # | Stage | Check | Status |
|---|---|---|---|
| S36.1 | The rules: a mod, its generator, rebels in the Commons count | `tests/test_party_base.py`, goldens same | Being built |
| S36.2 | The screens: Parliament, the policy card, strip, report, the question | `client/tests/party_check.gd` | Being built |
| S36.3 | Read cold, fix what was misread | A cold reader; pictures judged in the session | Not started |
| S36.4 | Verify, record, merge | The whole suite here; CI | Not started |

## Record

To be written when the stage is built.
