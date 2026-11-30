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
| S29.1 | Done (2026-11-30). The Menu has "Size of the text": 100%, 115%, 130%, 150%, kept between games and applied at once. Every size of type in the client is asked for by what the text is (`Palette.type_size(kind)`: body, caption, title, figure and sixteen more), through one function that applies the player's size; some seventy-seven places that had set a size in pixels now go through it, and `text_check` reads the scripts for any that does not. What grows: cards, sheets, the month's report, the strip's line, tooltips, the start screen, the guide, and the text drawn inside them (a chart's scale, the House's counts, the map's key). What does not: the board's own names and centre, which keep the size the layout gives; the top bar, which is full at 1366 wide and keeps room for its widest figures; pennants. A card's and a sheet's width are in ems, up to the window. Every card and sheet fits at all four sizes at 1366x768 and 1920x1080 (`folds_check --text=`, 90 states each); at 100% the screens are pixel for pixel what they were (94 of 96 pictures; the other two differ in the board's animation behind a card). A size the window cannot hold is greyed: 115% needs 1200 wide, 130% 1260, 150% 1366 (Parliament's tabs and map set the limit) |
| S29.2 | Done (2026-11-30). `tools/break_files.py` makes 1,539 broken files by a fixed seed (saves of both kinds, model files, scenarios, mods, language files, data) and runs the game on each under a limit of memory and time: cut short at many lengths, a bit turned, a count made huge, a newer version, empty, a picture named as a file, a key removed or misspelt, a value of the wrong kind, a name that points at nothing, a path out of the folder, a cycle. What it found is below; none now panics, hangs, allocates without bound, is read in silence where it must be refused, or loads differently from the good file. 683 of the cases run in the behaviour tests in seven seconds |
| S29.3 | Done (2026-11-30). `cargo fmt`, `cargo clippy` with warnings as errors and `cargo test` pass (nine new tests for broken files, four for the bridge's mending of `[play]`); the 251 behaviour tests pass, the broken-files test among them; every recorded hash is the same. `tools/check_client.py` passes whole (41 lines, with `text_check`) with the speed budgets as written: a popup open in 84 ms against 120, a month in 34 against this machine's 196, a hover in 1.5 against 21, no redraw in an idle second. Checks that gained a case: `folds_check` (an option for the size of text; 90 states at each of four sizes, run by hand), `start_screen` (six broken settings files), `map_check` (three broken maps). One expectation changed: the Rust test that builds an old save by cutting bytes from a new one also cuts the checksum. No expectation was weakened. CI's first run failed on Windows alone: the bridge decided that a map's path left the model's folder only after asking whether the file was there, so where no `/etc/passwd` exists its note said "not there" and a test of the wording failed. It now judges the path by its words first, on every system; the second run passed on both, the broken-files tests among them |

### What broken files did, and what they do now

| Found | Now |
|---|---|
| A save with one bit turned loaded without a word and was a different game: a parameter's value (which the state hash does not cover), the model's hash (it loaded as "the model's files have changed"), a mod's folder name (the mod was dropped as missing); bits in the history were never checked at all | Refused: "the saved game is damaged or cut short (its checksum does not match)". A saved game (version 8) and the engine save in it (format 2) each end in a SHA-256 of the rest, checked before anything is read. Older saves still load, unchecked as before |
| A model, or a mod, could make the game read a file anywhere on the disk and quote its first line in the error: `files = ["../../../etc/passwd"]`, an entity's or a value's `data`, a scenario's `model` naming a file, a language code "../../x" | Refused: "… is not inside the folder". A model or a mod reads only inside its own folder; a scenario's map only inside the model's tree |
| A scenario's `[play] term` of 10^15 hung the client at the start; `[play]` values of the wrong kind (a word for the headline's list, a list for the labels' table, a word for the board's table, and nine more) raised some seventy script errors between them; others gave silent wrong values (the headline showed "<null>") | The bridge leaves each such value out before the client sees it and says so in a note that names the file and the key (`crates/godot/src/play.rs`) |
| Misspelt keys and values of the wrong kind were passed over in silence: `arnge` for `range` dropped a setting's range, `fiels` in a mod loaded a mod with no files, `preset = 4` was taken as the central one, `steps = -5` ran no months, a command on a lever that does not exist was skipped | Refused, with the file and the key. Every model, mod and scenario in the repository still loads |
| Many errors did not name the file they were about | An element's error begins with its file, a scenario's with its path, a save's with the save's; a newer save says "made by a newer version of the game (version 9; this version reads versions up to 8)" |
| A scenario's `steps` sized a list before it was checked | Capped; refused above 100,000 |
| (client) A settings file with a value of the wrong kind stopped the game from starting; a map with coordinates that are not numbers raised a script error; the bridge's notes about a scenario were shown under "Mods:" | Fixed: every setting is read through one function that takes the kind it expects and falls back to the default (`settings.gd`; `start_screen.gd` starts the game on six broken settings files); a malformed shape in a map is a fault it draws without, and a map with nothing to draw is hidden, Parliament showing its table alone (`map_check.gd`); a note about the scenario is shown as the scenario's |

**Seen and left**, with the reason: a saved game names its mods' folders as written, so a forged save can name any folder that holds a `mod.toml` (that mod's files stay inside its folder; only the client knows which folders are the player's); a save older than version 8 has no checksum, so a turned bit in one still loads in silence; a model file cut exactly at a line's end, or emptied, loads as a smaller model (nothing short of a checksum of the model could see it); a misspelt key in a language file is passed over (`polisim text` lists the entry as not translated); the start screen leaves out without a word a scenario file that does not parse; when a country's map cannot be drawn the player is not told (the log is); a card's top edge overlaps the lower part of the strip's line, at any size of text (as before this stage); for a player who cannot read 12 px the board's own names stay the weakest part: the cards say everything large, but a node is found by its pictogram, by search or by the arrow keys.
