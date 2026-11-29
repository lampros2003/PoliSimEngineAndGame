# Stage S24: everyone can play it

## Context

Twenty-three stages have made the game readable for a reader with good sight, a mouse and a
large window. Nobody has yet asked who is left out. One measurement, taken while S23 ran,
says the question is real: the green that means good and the red that means bad are 60 apart
(CIELAB ΔE76) for normal sight and 7.9 for a reader with protanopia, about one man in a
hundred; the colours of a statistic's ring, 10. For that reader a rise for the better and a
rise for the worse are the same colour.

The owner's word of 2026-11-29 was to work as much as possible; his standing rules hold
(`docs/PLAN.md`, Decisions): show, don't tell; open material before our own; subagents write
the code. The rules of one design hold (`docs/DESIGN.md`).

## Decisions

| Question | Decision |
|---|---|
| What "everyone" is measured against | Open, published lists, not our own: the Game Accessibility Guidelines (basic and intermediate), WCAG 2.2 at AA where it applies to a game's interface, and for colour the simulation of Machado, Oliveira and Fernandes (2009) that S23 put in `contrast.gd` |
| How to find what is wrong | As S22 did: an auditor who edits nothing plays and measures (colour for three kinds of sight; a whole month's play with the keyboard alone; what is said only under the pointer; the size of what is pressed; the window scaled to 150% and 200%; what a screen reader is given) and lists what he finds, each with its guideline and a picture or a measurement |
| A setting or the default | The default, wherever one design can serve everyone: a colour-blind mode that must be found and switched on helps few. A setting only where serving one reader would spoil the game for another |
| What it must not cost | The look the owner has approved changes as little as the measurements allow, and any change of a colour he chose is shown to him before and after |
| How it stays fixed | Each finding a script can hold gets a check |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S24.1 | The audit | Review | The list of what shuts a player out, each with its guideline, its measurement or picture, and how bad |
| S24.2 | The fixes | Client | Every finding fixed or listed with its reason; every check passes |
| S24.3 | Held | Checks, docs | Checks for what a script can hold; the rules added to `docs/DESIGN.md` |
| S24.4 | Verify | All | The whole client suite passes; pictures read; documents brought up to date |

## Status

| # | Status |
|---|---|
| S24.1 | In progress |
| S24.2 | |
| S24.3 | |
| S24.4 | |
