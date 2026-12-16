# Open decisions

Everything that waits on the owner, in one place, as it stands on 2026-12-16 (after S31, which added the fifteenth and sixteenth and put the page in the game's new colours; S24 added the fourteenth, S25 and S26 rewrote it, and S27 and S28 added what their cold readers said to the first two).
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
| 1 | **What the colour of a statistic's ring means.** Today red where less is better (unemployment, crime), green where more is. Three reviewers who saw the board cold each read red as "in trouble", and so did the three cold readers of S27 (`docs/S27-PLAN.md`): six of six. In S28's second reading a reader who sees the colours read the red rings as "alarms" again, and a colour-blind reader, who sees no red in them, read the broken ring rightly at first sight: it is the red that is misread, not the ring | Plain rings with coloured rose/fell badges; or colour by kind | By kind (his S14 choice) | Plain. It is built and waiting: add `rings = "plain"` under `[play.web]` in `models/uk/scenarios/2025.toml` (`docs/S20-PLAN.md`) |
| 2 | **A top bar short of room: words or figures first.** Below about 2,100 px wide Budget and Parliament are pictograms without words so that more headline figures fit | Words first; or figures first | Figures first (S17). Since S27 the bar shows the same figures all game: beside the capital, approval alone at 1366 wide, the Budget balance too at 1440, all six at 1920 | Words first: since S20 the board shows the main figures itself, a reviewer found the bare pictograms unclear, and none of S27's three cold readers could name the Budget's (it has a clearer one since). Two of S31's readers asked what the two buttons were. With words the bar needs 2,111 px at the 1920 size, and 1,932 without |
| 3 | **Whether the board's centre repeats the top bar.** Approval and political capital stand in both | Centre: approval and the election only; or both in both | Both (S16) | Approval and the election only: the largest type on the screen is spent on a figure the bar already shows |
| 4 | **Whether every new game plays out differently.** Today each game of a scenario meets its chance events in the same months | A new seed each game; a seed typed on the start screen; or the same every time | The same every time | A new seed each game, kept in the save. The checks pass their own fixed seed, so nothing recorded moves |
| 5 | **More finish.** Looked at in S18 and left for him to ask for. Since S31 a card fades in over 80 ms; nothing else moves | Motion when a month turns; a paper texture under the board; music or ambient sound; none | None | Motion, lightly. A texture would sit under text whose contrast S17 measured against flat paper |
| 14 | **Marks for better and worse.** About one man in twelve does not see red from green; for him the game's green for good and red for bad were one olive. S24 to S26 ended here: every colour is the one he approved, and a verdict also has a mark that is not colour, by one idea: hollow or broken is for the worse, solid for the better (a ring or a dot before a figure, a hollow bar, a hollow arrow, a broken ring where less is better, dots for a link that harms, a hollow gauge for a group that has turned). `docs/S26-PLAN.md`; pictures on the page | Keep the marks; keep them but fewer or quieter (which: the broken rings, the dots before figures, the hollow bars); or talk about it | The marks kept | Keep them: a check holds that every verdict has one |
| 15 | **Which colours the game wears.** He asked for a British scheme in place of the orange. Three were drawn on the real screens (`docs/S31-PLAN.md`, S31.3); pictures on the page | Union navy; Whitehall (a black main button and blue links on off-white); Commons green (a green tint and a red main button); something else | Union navy (S31) | Union navy: the flag's blue reads as British without a party's colour, and yellow is left free to mean one thing |
| 16 | **Whether the first-game guide stays out.** S31 removed its five steps and its Menu item, and tooltips no longer show the model's notes. The key behind the ? button is still there | Keep it out; bring back a short one, two or three steps shown once | Out (S31) | Keep it out: S31's readers found their way round the board without it |

## After he has played

| # | Decision | Options | As now |
|---|---|---|---|
| 6 | **Whether the questions' political costs and the policies' effect curves feel right.** Open since S9 and S11. Since S28 each answer shows what it would do to approval and the Budget before it is given, so the costs can be judged on the sheet | They feel right; costs too small; costs too large; not played enough to say | Unanswered |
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

## Answered on the page, not yet acted on

On 2026-11-30 he answered twelve on the page. The page says an answer is acted on when he
says so in the session, and he has not said so yet. S31 read them on 2026-12-16 and changed
nothing by them.

| # | Decision | His answer on the page |
|---|---|---|
| 1 | A ring's colour | Plain rings, coloured badges |
| 14 | Marks for better and worse | Keep the marks |
| 2 | Top bar: words or figures first | Figures first |
| 3 | The board's centre | Approval and the election only |
| 4 | Each game different | A new seed each game |
| 5 | More finish | Motion, a paper texture, and music or ambient sound |
| 6 | Costs and effect curves | Not played enough to say |
| 9 | The release plan | Keep building; decide later |
| 10 | Outside testers | Not yet |
| 11 | GitHub's default branch | Done (it is `main`) |
| 12 | The second country | Take it off the start screen until it has content |
| 13 | The French choice | Hide it until the interface is translated |

Not answered: 7 (anything else from play), 8 (the licence pages), 15 and 16 (new in S31).

## Asked in the session, not on the page

- Whether to act on the twelve answers above. Asked in the report of S31.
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
