# Open decisions

Everything that waits on the owner, in one place, as it stands on 2026-12-17 (after S32, which
built his answers on the page, and S30, which added the seventeenth and eighteenth; the
nineteenth asks what to build next).
The same list is a page he can answer by clicking:
https://claude.ai/artifact/LrUXLNbj745WBfUBahneKo (private to him; an answer there is a
record, and is acted on when he says so in the session).

When one is settled, move its row to "Settled" below with the date and what was chosen, and
record the choice where it takes effect (`docs/PLAN.md`, Decisions, for a standing rule; the
stage's plan for a change). Nothing here is decided for him: "As now" is what stays if he says
nothing.

## Now

| # | Decision | Options | As now | Recommended, and why |
|---|---|---|---|---|
| 15 | **Which colours the game wears.** He asked for a British scheme in place of the orange. Three were drawn on the real screens (`docs/S31-PLAN.md`, S31.3); pictures on the page | Union navy; Whitehall (a black main button and blue links on off-white); Commons green (a green tint and a red main button); something else | Union navy (S31) | Union navy: the flag's blue reads as British without a party's colour, and yellow is left free to mean one thing |
| 16 | **Whether the first-game guide stays out.** S31 removed its five steps and its Menu item, and tooltips no longer show the model's notes. The key behind the ? button is still there | Keep it out; bring back a short one, two or three steps shown once | Out (S31) | Keep it out: S31's readers found their way round the board without it |
| 17 | **How large a party's core vote is.** S30 gave each party a core that never leaves it. As built it is 10% of the youngest voters' first choice rising to 30% of the oldest: about a fifth of a party's vote. The worst government that could be scripted falls to 11%, with its core at 7.5%. In ordinary play a party stays far above its core, so the floor is seldom felt (`models/uk/politics/README.md`) | About a fifth, as built; about a third (the Liberal Democrats kept a third of their vote in 2015, the largest fall on record); or none | About a fifth (S30) | As built: it is under every fall on record, so the past elections still fit. A third is the most the record allows |
| 18 | **The music.** S32 added one piece, "Waiting II" by Kistol (CC0), looped low, with a switch in the Menu | Keep it; another piece; or off until he turns it on | On, this piece (S32) | Keep it until he has heard it in play |
| 19 | **What the next stage builds.** S32's games reviewer, shown the whole game cold, called it a polished prototype: the board reads well, but a term has no aim of the player's own beyond staying in office (`docs/S32-PLAN.md`, S32.3) | Pledges: three promises chosen at the start of a term, tracked on the board, counted at the election; a cabinet: ministers who help or hinder and can resign; more questions and events, so two terms differ more; something else | Nothing is planned | Pledges: they give a term a goal, a measure of progress and a cost for missing it, with what the model already has |
| 20 | **How much a pledge counts.** S33 built pledges, the recommended answer to 19, because he said to keep going; they can be turned off in the scenario. A kept pledge adds about 1.5 points at the election and a broken one takes as much (`docs/S33-PLAN.md`) | About 1.5 points each, as built; about 3; about 0.75; turn pledges off | 1.5 points (S33) | As built until he has played a term with them |

## After he has played

| # | Decision | Options | As now |
|---|---|---|---|
| 6 | **Whether the questions' political costs and the policies' effect curves feel right.** Open since S9 and S11. Since S28 each answer shows what it would do to approval and the Budget before it is given, so the costs can be judged on the sheet | They feel right; costs too small; costs too large; not played enough to say | Answered on the page, 2026-11-30: not played enough to say |
| 7 | **Anything else from play**: what confused, what pleased, what next | His own words | — |

## Before any release

| # | Decision | Options | As now |
|---|---|---|---|
| 8 | **The licence pages.** Some were read only in summary; the Open Parliament Licence is the one not read in full (`docs/data/first-country-licences.md`) | Read and confirmed; proceed on the summaries at his risk; not yet | Not yet |

## When he likes

| # | Decision | Options | As now |
|---|---|---|---|
| 10 | **Outside testers.** Every playtest so far has been his own | Name one or two people; not yet | Not yet (his answer on the page, 2026-11-30) |

## Asked in the session, not on the page

- Whether a stage's pull request should be opened and merged without asking once CI is green.
  He has asked for it each time so far ("open the pull request and merge it"); a standing
  word from him would save the asking. It is not on the page because a page's answers are a
  record, and this one changes what the session may do. Stages S21 to S32 were merged on
  2026-12-17 as pull request 6, at his word.

## Settled

| Date | Decision | Chosen |
|---|---|---|
| 2026-12-16 | Whether to act on his twelve answers on the page | Yes: "yes build the page answers then resume S30 go on all". Built in S32 (`docs/S32-PLAN.md`) |
| 2026-12-16 | Translation | The game is English only for now. Nothing on screen offers a language (`docs/PLAN.md`, Decisions) |
| 2026-12-16 | Accessibility | No new accessibility work for now. The checks that exist still pass (`docs/PLAN.md`, Decisions) |
| 2026-12-16 | What comes first | Gameplay and appearance, held to proper game design principles (`docs/PLAN.md`, Decisions) |
| 2026-12-16 | 1. What the colour of a statistic's ring means | Plain rings; green and red stay on the badge. Built in S32.1 |
| 2026-12-16 | 2. A top bar short of room | Figures first, as it was |
| 2026-12-16 | 3. Whether the board's centre repeats the top bar | Approval and the election only. Built in S32.1 |
| 2026-12-16 | 4. Whether every new game plays out differently | A new seed each game, kept in the save. Built in S32.2 |
| 2026-12-16 | 5. More finish | Motion when a month turns, a paper texture, and music. Built in S32 |
| 2026-12-16 | 9. The release plan | Keep building; decide later |
| 2026-12-16 | 11. GitHub's default branch | Done: it is `main` |
| 2026-12-16 | 12. The second country on the start screen | Valmora is off the start screen until it has content. Built in S32.2 |
| 2026-12-16 | 13. The French choice | Hidden, with the language choice as a whole. Built in S32.2 |
| 2026-12-16 | 14. Marks for better and worse | Keep the marks |
| 2026-12-13 | What a Democracy 3 player's three points ask for | Point 1 kept and shown; point 2 a slow drift and a firm core; point 3 scandals for every party. Built in S30 (`docs/S30-PLAN.md`) |
| 2026-11-28 | How the interface explains itself | Show, don't tell: a standing rule (`docs/PLAN.md`, Decisions) |
| 2026-11-28 | Where material comes from | Open material before our own (`docs/PLAN.md`, Decisions) |
| 2026-11-28 | Who writes the code | Subagents bear the brunt; the session coordinates, checks and records (`docs/S20-PLAN.md`) |
