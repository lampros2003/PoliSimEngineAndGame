# Stage S46: builds fit to hand to players

Done on 2026-12-19. The owner puts the browser build on itch.io first, and a download for
Windows and Linux later (itch.io, then Steam). This stage makes saves in the browser safe and
makes the desktop builds from Godot's export templates.

## What was built

### Saves in the browser

How Godot keeps files in a browser (read in Godot 4.7.2's source, `platform/web/os_web.cpp` and
`platform/web/js/libs/library_godot_os.js`, and in Emscripten 4.0.20's `libidbfs.js`):
`user://` is a folder in memory. When Godot closes a file it wrote there, it copies the whole
folder to the browser's storage (IndexedDB) at the start of the next frame. Nothing tells a
script when the copy is done. The copy makes the storage the same as this tab's folder: files
the tab does not have are deleted from the storage, and files that differ are written over.

1. **A save is done when the browser holds it.** `client/scripts/web_saves.gd` looks in the
   browser's storage after each save. It compares the file there with the file just written
   (its size and its last 32 bytes, which are the save's checksum). Only when they match does
   the strip say "Game saved". While it waits, the page asks before it closes.
2. **The player is told when saves are not kept.**
   - The browser keeps no files (storage off or blocked; `OS.is_userfs_persistent()` is false):
     the strip says "Saved until this page closes" in the colour of a problem.
   - The copy fails (storage full) or does not arrive in 20 s: "Could not save: the browser did
     not keep it". The page's shell sees Godot's own error line for a failed copy, so a full
     store is reported at once.
   - A save at a month's end shows a problem once, so it does not repeat every month.
3. **One tab at a time.** Because each tab copies its whole folder, a second tab would undo the
   first tab's saves, settings included. The page (`client/web/shell.html`, Godot's own page
   with two additions) takes a lock in the browser (the Web Locks API). A second tab shows
   "PoliSim is open in another tab. It starts here when that tab is closed." and starts by
   itself when the first tab closes. It then reads the storage fresh, with the first tab's
   saves.
4. **When the engine stops the page.** On the web a panic in the engine ends the page
   (`panic=abort`; on a desktop it ends one request). The page now covers the game with "The
   game has stopped.", the month last saved ("Last saved: March 2025") and a Reload button.
   It watches for Emscripten's abort, a WebAssembly trap and a dead worker thread.
5. **A save at each month's end, on the web only.** After a month (or a run of months) the
   game saves to the scenario's one save, quietly. A closed tab or a stopped page loses at most
   the month in hand. This costs about 80 ms on the engine's thread each month. The save
   written over is the player's own save of that game: on the web, Load gives the last month.
   On a desktop nothing changes.

`tools/build_web.py --panic-probe` builds a copy whose engine panics in its third month (cargo
feature `panic-probe`, built apart in `target/panic-probe`). It is for the check below only.

### Desktop release builds

`python3 tools/build_desktop.py --godot GODOT --platform windows|linux [--check]` exports the
game with Godot 4.7.2's release template (`--export-release`). The folder
`dist/PoliSim-<platform>/` and the zip `dist/PoliSim-<platform>.zip` hold:

| File | Windows | Linux |
|---|---|---|
| The game: Godot's release template, with the game's name and icon on Windows | `PoliSim.exe` (109 MB) | `PoliSim.x86_64` (74 MB) |
| The game's pack: scripts, scenes, pictograms, fonts, sounds | `PoliSim.pck` (4.2 MB, 437 files) | the same |
| The engine library, put beside the game by Godot's export | `polisim_godot.dll` | `libpolisim_godot.so` (3.6 MB) |
| The files the two UK games read | `models/uk`, `models/uk2017` (8.4 MB, 175 files) | the same |
| Notices | `THIRD-PARTY-NOTICES.md`, `GODOT_COPYRIGHT.txt` | the same |

The model files are the list the web build packs, now kept in one place,
`tools/release_files.py`. No notes (`.md`), goldens, hindcast or test scenarios. No editor, no
tests, no docs, no tools, no mods, no Valmora. The game finds the models beside its executable
(`WebFiles.root()`: in an exported game, the executable's folder). `GODOT_COPYRIGHT.txt` is
Godot's `COPYRIGHT.txt` from the 4.7.2-stable tag. The export templates are downloaded once and
checked against the release's SHA-512 sums.

`PoliSim.exe` starts the game directly. There is no `PoliSim.bat` any more, and
`tools/package_windows.py`, which copied the editor and every model note, is gone.

An exported game runs no script but its own (Godot's release templates ignore `--script`). So
the game takes one option for checks: `PoliSim --headless -- --release-run=FILE
--scenario=... --months=N` plays N months through the bridge with no screen, answers each
question with its first answer, saves and loads, writes the state hashes and quits
(`client/scripts/release_run.gd`).

### CI

- The client job (Linux and Windows) no longer builds the benchmark or the old test build. It
  keeps the engine library it built for one day (`engine-library-Linux`, `-Windows`).
- A new job, "Release build", runs after it on `windows-latest` and `ubuntu-latest`. It takes
  that library (no second Rust build), exports the game, runs `--check`, and uploads
  `PoliSim-windows` (unpack and run `PoliSim.exe`) and `PoliSim-linux`. The export template is
  kept between runs. The other jobs are unchanged.

## How each fault was shown, and shown fixed

All in Chromium through Playwright, 1366 × 768, the build served with the two isolation
headers. The build before this stage and the build after it were played the same way. Pictures
are in the stage's scratch folder (`s46/pics`).

| Fault | How it was shown | Before | After |
|---|---|---|---|
| A save is lost if the tab closes at once | The browser's storage made slow: each save lands 4 s late. New 2025 game, Menu → Save, the page closed the moment the strip changes, then opened again | "Game saved" 0.7 s after the click; on return the storage has no save and Load is greyed | "Game saved" 5.1 s after the click; on return the save is in storage (2,510,371 bytes) and Load opens the game |
| "Game saved" when storage is off | `indexedDB` removed from the page | "Game saved" | "Saved until this page closes" |
| "Game saved" when storage is full | Every save's write refused with a quota error | "Game saved" | "Could not save: the browser did not keep it" |
| Two tabs undo each other | Tabs A and B open; A plays to a later month and saves; B starts a January game and saves | B's January save (2,510,371 bytes) replaced A's later save (3,565,105 bytes) | B shows the notice and does not start; A's save stays. When A closes, B starts on its own, Load gives A's game |
| A panic ends the page | The `--panic-probe` build, a new 2025 game, Next month | (no message: the page stops) | "The game has stopped. Last saved: March 2025" and Reload; after Reload, Load gives March 2025 |

## What is proven, by platform

- **Web.** The five rows above, run again on the final build in `dist/web`. Also: a new game
  run to May 2025 with no save asked for, the tab closed, opened again, Load: May 2025. A load
  writes no save. Where storage is off or full, a month's own save repeats no problem line.
  The game's results on the web are those of S45; the engine is unchanged except the probe
  feature, which a normal build does not have.
- **Linux.** Built and checked here: the file list (the folder and the pack, 617 entries) has
  no editor, note, test or golden. The exported game starts without a window and opens a 2025
  game. With a window (under a virtual screen) it shows the start screen with the map and the
  2025 game, so it finds the models beside it. It plays 12 months of each UK game with `--release-run`, saves and loads: the state
  hashes are those of the development project, month by month.
- **Windows.** The export was run here with a placeholder for the library (Rust cannot build a
  Windows library on this machine): it writes `PoliSim.exe` with the game's name in it,
  `PoliSim.pck` and the library beside them, and its file list passes the same check. Not run
  here: the real library, and the game starting. CI's "Release build (windows)" job does both
  on `windows-latest`: it exports with the library the Windows client job built, starts
  `PoliSim.exe` without a window, and compares 12 months of each UK game with the development
  project. That job had not run when this was written.
- **macOS.** Not built. It needs the engine library built on a Mac (CI's `macos-latest` can do
  it, for both kinds of Mac with `lipo`), and the models inside the app: a file added to a
  signed app after signing breaks it, so they would go in the pack and be unpacked as on the
  web. Godot signs an app for the same Mac only ("ad hoc"), and macOS then warns that the
  developer cannot be checked. To open without a warning it needs an Apple Developer account
  (99 US dollars a year), a "Developer ID Application" certificate, and notarisation
  (`notarytool`); Godot's macOS export has fields for all three.

## What is rough

- The tab notice and the stopped page use the browser's own font: the game's fonts are not
  loaded until the game is.
- The save at each month's end writes over the scenario's one save. On the web there is no way
  back to an earlier month by loading.
- A save copied into storage while the engine is still writing it would be found wrong by the
  check and reported as not kept after 20 s, unless the next copy mends it. It was not seen.
- Storage that the browser drops when a private window closes counts as kept. The game cannot
  tell.
- The page asks before it closes only while a save waits. Chromium shows that question only
  after the player has clicked in the page.
- The Windows build is proven only by CI's first run (above). Windows warns about an unknown
  publisher until the game is signed (a code signing certificate); on Steam that warning does
  not appear.
- `PoliSim --release-run` is a check, not for players. It does nothing unless given.
- After a load, the leave sheet counts every month as not saved: `_restore_election` sets the
  count back to nought after the load set it. This was there before this stage, and it is not
  changed here.

## Files

- New: `client/web/shell.html`, `client/scripts/web_saves.gd`, `client/scripts/release_run.gd`,
  `tools/release_files.py`, `tools/build_desktop.py`, `docs/S46-PLAN.md`.
- Changed: `client/scripts/main.gd` (saves, the month's save, the check option),
  `client/scripts/web_files.gd` (an exported game's files), `crates/godot/src/lib.rs` and
  `Cargo.toml` (the probe feature), `tools/build_web.py`, `.github/workflows/ci.yml`,
  `README.md`, `docs/GUIDE.md`, `docs/LICENCES.md`, `docs/S45-PLAN.md`, `docs/PLAN.md`.
- Removed: `tools/package_windows.py`.

## Checked by the lead (2026-12-19)

- The agent ran the whole suite after its last edit: 421 Python tests, 15 goldens the same, 56
  client checks, the web build and the Linux release build. The lead ran the goldens and the
  words and generated-files tests again, and read the pictures.
- The Windows release build runs for the first time in CI on this stage's pull request.
