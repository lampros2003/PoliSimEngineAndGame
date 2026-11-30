# Open decisions

Everything that waits on the owner, in one place, as it stands on 2026-11-30 (after S25; S24 added the fourteenth and S25 rewrote it).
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
| 1 | **What the colour of a statistic's ring means.** Today red where less is better (unemployment, crime), green where more is. Three reviewers who saw the board cold each read red as "in trouble" | Plain rings with coloured rose/fell badges; or colour by kind | By kind (his S14 choice) | Plain. It is built and waiting: add `rings = "plain"` under `[play.web]` in `models/uk/scenarios/2025.toml` (`docs/S20-PLAN.md`) |
| 2 | **A top bar short of room: words or figures first.** Below about 2,100 px wide Budget and Parliament are pictograms without words so that more headline figures fit | Words first; or figures first | Figures first (S17) | Words first: since S20 the board shows the main figures itself, and a reviewer found the bare pictograms unclear |
| 3 | **Whether the board's centre repeats the top bar.** Approval and political capital stand in both | Centre: approval and the election only; or both in both | Both (S16) | Approval and the election only: the largest type on the screen is spent on a figure the bar already shows |
| 4 | **Whether every new game plays out differently.** Today each game of a scenario meets its chance events in the same months | A new seed each game; a seed typed on the start screen; or the same every time | The same every time | A new seed each game, kept in the save. The checks pass their own fixed seed, so nothing recorded moves |
| 5 | **More finish.** Looked at in S18 and left for him to ask for | Motion when a month turns; a paper texture under the board; music or ambient sound; none | None | Motion, lightly. A texture would sit under text whose contrast S17 measured against flat paper |
| 14 | **Marks for better and worse, and a deeper red on rings and bars.** About one man in twelve does not see red from green; for him the game's green for good and red for bad were one olive. S24 and S25 gave a verdict a mark that is not colour (a dot before a figure for the better, a ring for the worse; a hollow bar; a broken ring where less is better; a hollow badge and arrow), put the figures' green and red back to the pair he approved, and left rings, bars and pennants a deeper red and a stronger green that such a reader can also tell apart (`docs/S25-PLAN.md`; pictures on the page) | Keep both; keep the marks and put rings and bars back to the red and green he approved (the dashed links between nodes would then be told apart by colour alone); or change the marks | Both kept | Keep both |

## After he has played

| # | Decision | Options | As now |
|---|---|---|---|
| 6 | **Whether the questions' political costs and the policies' effect curves feel right.** Open since S9 and S11 | They feel right; costs too small; costs too large; not played enough to say | Unanswered |
| 7 | **Anything else from play**: what confused, what pleased, what next | His own words | — |

## Before any release

| # | Decision | Options | As now |
|---|---|---|---|
| 8 | **The licence pages.** Some were read only in summary; the Open Parliament Licence is the one not read in full (`docs/data/first-country-licences.md`) | Read and confirmed; proceed on the summaries at his risk; not yet | Not yet |
| 9 | **The release plan** (S7's business decisions): price, store page, timing, a Workshop for mods, opening the engine's source | Keep building and decide later; aim for Early Access (when); open the engine's source first | Keep building |

## When he likes

| # | Decision | Options | As now |
|---|---|---|---|
| 10 | **Outside testers.** Every playtest so far has been his own | Name one or two people; not yet | Not yet |
| 11 | **GitHub's default branch.** Only he can change it (Settings, General, Default branch) | Switch to `main`; not yet | Not `main` |

| 12 | **The second country on the start screen.** Valmora is the test country the client was first built on: it has no questions of its own, no situations and no end (`docs/S21-PLAN.md`) | Keep it offered as it is; offer it marked as a test country; or take it off the start screen until it has content | Offered |
| 13 | **The French choice.** The model's words are translated; the interface's own words and the scenario's labels are not, so a French game is half English | Keep it offered; label it "the model's words only"; or hide it until the interface is translated | Offered |

## Asked in the session, not on the page

- Whether a stage's pull request should be opened and merged without asking once CI is green.
  He has asked for it each time so far ("open the pull request and merge it"); a standing
  word from him would save the asking. It is not on the page because a page's answers are a
  record, and this one changes what the session may do.

## Settled

| Date | Decision | Chosen |
|---|---|---|
| 2026-11-28 | How the interface explains itself | Show, don't tell: a standing rule (`docs/PLAN.md`, Decisions) |
| 2026-11-28 | Where material comes from | Open material before our own (`docs/PLAN.md`, Decisions) |
| 2026-11-28 | Who writes the code | Subagents bear the brunt; the session coordinates, checks and records (`docs/S20-PLAN.md`) |
