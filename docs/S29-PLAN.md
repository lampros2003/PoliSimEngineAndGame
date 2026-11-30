# Stage S29: larger text, and nothing a file can do

## Context

Two things have been carried forward. S24 found that a player who needs larger text has it
only where the window can hold the whole interface enlarged: on a 1366x768 screen, not at
all, and S24 and S25 both listed "a text size for cards apart from the board" as left. And
the game reads files a player or a modder can get wrong (a save from elsewhere, a mod, a
scenario's presentation, a language file): each kind has had its own tests as it was built,
but nobody has thrown broken files at the whole game on purpose. The owner's word of
2026-11-30 was to keep working overnight.

## Decisions

| Question | Decision |
|---|---|
| What grows | What is read at length: cards, sheets, the month's report, the strip's line, tooltips, the key. The board's nodes and names keep the size the layout gives them (the window holds no more), but what the pointer or the keys open from the board grows |
| Where it is set | One place for every size of type, so that a size cannot be set past it again; the Menu, beside the size of the screen, kept between games |
| What "broken" means | A file that is cut short, has a bit turned, a key missing, a value of the wrong kind, a name that points nowhere, or was made by a newer game. The game says what is wrong in words and carries on or stops cleanly: no panic, no hang, no script error, no silent wrong figure |
| How it is found | By a script that makes the broken files, with a fixed seed, so every failure can be made again |

## Stages

| # | Stage | Lane | Done when |
|---|---|---|---|
| S29.1 | A size for text | Client | The Menu sets it; every card and sheet fits at every size on offer at 1366x768 and 1920x1080; a check holds it |
| S29.2 | Broken files | Engine, bridge, tests | The harness and what it found; every finding fixed or listed with its reason; a test that keeps it |
| S29.3 | Verify | All | Rust format, lint and tests, the behaviour tests, the recorded hashes and the whole client suite pass; documents brought up to date |

## Status

| # | Status |
|---|---|
| S29.1 | In progress |
| S29.2 | In progress |
| S29.3 | |
