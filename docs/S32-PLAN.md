# Stage S32: the answers on the decision page

## Context

On 2026-11-30 the owner answered twelve decisions on the page (`docs/DECISIONS.md`). On
2026-12-16, asked in the report of S31, he said: "yes build the page answers then resume S30
go on all no need for translations we go full english screw translation for niow screw
accesability features too, we focus on gameplay nad appearence".

This stage builds those answers. Stage S30 runs beside it (`docs/S30-PLAN.md`).

While it was being planned he added: "nice keep going focus and follow proper game design
principles". That is a standing rule from now (`docs/PLAN.md`, Decisions) and holds for both
stages.

## Decisions

| Question | Decision |
|---|---|
| Translation | The game is English. The language choice leaves the start screen. No translation work is done. The language files and their tests stay as they are |
| Accessibility | No new accessibility work. The checks that exist still have to pass. Where one blocks a change to the look or the play, its expectation is changed and the record says so |
| What comes first | Gameplay and appearance, judged from pictures of the running game |
| Game design | Every change is held to these: an action is answered at once on screen; a choice costs something; the goal and the distance to it stay in view; chance is announced, fair and answerable; there is no dead end; nothing punishes without a way back |
| A ring's colour (decision 1) | Plain: every statistic's ring in one ink. Green and red stay on the badge that says it rose or fell. This is the client's default. A scenario can still ask for colour by kind |
| The board's centre (decision 3) | Approval and the election only. Political capital stays on the top bar |
| Each game different (decision 4) | A new seed each new game, kept in the save. The checks pass a fixed seed, so nothing recorded moves |
| Finish (decision 5) | All three he ticked: motion when a month turns, a paper texture under the board, and music or ambient sound |
| The texture | Made from the engine's own noise, kept faint, so the flat look of S31 stays |
| The music | An open-licence piece (CC0 first), looped low, with a setting in the Menu. Its credit goes in `client/sounds/CREDITS.md` |
| The second country (decision 12) | Valmora leaves the start screen. The checks still load it by its path |
| The French choice (decision 13) | Hidden, with the language choice as a whole |
| Marks, top bar (decisions 14, 2) | As now: the marks stay, figures come first |
| Who builds | Opus agents write the code, each owning its own files. Sonnet agents do documents and cold reading. The session plans, judges pictures, runs the whole suite and writes the record |

## Stages

| # | Stage | Files | Done when |
|---|---|---|---|
| S32.1 | The board: plain rings, the centre, motion, the texture | `web.gd`, `key_page.gd`, `palette.gd` | Pictures show plain rings, a centre with approval and the election, a faint grain; a month's change moves into place |
| S32.2 | The shell: a new seed each game, the start screen, music | `main.gd`, `start_screen.gd`, `sound.gd`, the bridge | Two new games differ in their chance events; a loaded game plays on as it would have; the start screen offers one country and no language; music plays and can be turned off |
| S32.3 | Judge and repeat | Session, Sonnet readers | Pictures reviewed; faults fixed |
| S32.4 | Verify | Session | Rust format, lint and tests; Python tests; hashes; the whole client suite; CI; documents and the decision page updated |

## Status

| # | Status |
|---|---|
| S32.1 | In progress |
| S32.2 | In progress |
| S32.3 | |
| S32.4 | |
