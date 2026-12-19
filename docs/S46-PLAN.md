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
  back to an earlier month by loading. (S46.1: the two are now apart.)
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
  changed here. (S46.1: fixed.)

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

## S46.1

Done on 2026-12-19. An automated review left 24 comments on the pull requests of S45 and S46.
Each was read against the code and judged by whether a player could meet it. The browser
checks ran in Chromium through Playwright, 1366 × 768, on a build of this stage and on the
build of S46 ("before"). Pictures and scripts: the stage's scratch folder, `s461/`.

| # | Where | Comment | Verdict | Done |
|---|---|---|---|---|
| 1 | `ci.yml` | The Linux artifact loses the executable bit | Real. An artifact keeps no file modes | Linux uploads the build's own `PoliSim-linux.zip`, which keeps them. `build_desktop.py` sets mode 755 on the game in the zip and `--check` checks it. Windows still uploads the folder: the download opens to `PoliSim.exe` |
| 2 | `shell.html` | Two tabs both start where the browser has no Web Locks | Real, in browsers with threads but no Web Locks (Firefox 79 to 95, Safari 15.2 and 15.3) | Those browsers use a time the running tab writes into local storage each second. Another tab waits while it is under 70 s old; the tab clears it when it closes |
| 3 | `web_saves.gd` | The store is named `EM_FS_/userfs` | Not real. Emscripten 4.0.20's `libidbfs.js` opens `indexedDB.open(mount.mountpoint)`, and so does the template's `index.js`. Every save below was found in `/userfs` | None |
| 4 | `shell.html` | The stopped page drops the question before closing while a copy waits | Real | The stopped page keeps it while a save waits; the copy's end lets it go |
| 5 | `main.gd` | A save's month is read when it is written, not when it was asked for | Real in principle. No month runs between a save's request and its answer in play | The months are counted when the save is asked for. A run of quiet months now asks for the month's save before it runs the next month, so the save holds the month it names |
| 6 | `main.gd` | An earlier save's answer can finish Save and leave | Real. The window is short: the engine's write of the new save | Save and leave belongs to its own save. A newer save waiting takes over an older one's message and Save and leave (the browser copies the whole folder, so the newer copy holds both) |
| 7 | `main.gd` | 3 months or a year run as one request, saved once | Not a fault. The month's save follows each request the player made. A run of 3 months or a year takes 0.2 to 1.5 s on the web; closing the tab in it loses that run, as closing during one month loses that month. A failure in a run stops the page; the save before the run stays | None |
| 8 | `main.gd` | No save in the month an election is lost | Not a fault. A lost game is over: the Menu's Save is off for it, and it counts no months to save. The month's save keeps the last month in office, which the lost-election sheet's Load returns to | None |
| 9 | `main.gd` | A save's answer that arrives after a load is applied to the loaded game | Real | A load drops the save still waiting; each save records the game it was made for |
| 10 | `shell.html` | A tab that fails to start keeps the lock | Real | A start that fails lets the lock go |
| 11 | `release_run.gd` | The load check passes if load does nothing | Real | A month runs after the save. The loaded game must have the saved month and its hashes |
| 12 | `main.gd` | The controls stay on while the month's save runs | Not a fault. A month asked for while the engine saves runs after it (state_check case 10); a policy set goes to the engine after the save. Nothing is lost or reordered | None |
| 13–15 | `build_desktop.py` | `subprocess.run` with a command that is not a constant | Not real: argument lists, no shell, from the script's own arguments | None |
| 16 | `build_web.py` | A build into a folder that does not exist stops | Not real: `copytree` makes the missing folders. A build with `--out` a new folder ran | None |
| 17 | `web_files.gd` | A failed unpacking is never tried again | Not real: `_unpacked` is set only when files were written | None |
| 18 | `lib.rs` | Two tabs write over each other's save | Real only without the one-tab rule; see 2 and 10 | See 2 and 10 |
| 19 | `lib.rs` | A failed write of the marker still says "Game saved" | Not real since S46: "Game saved" shows only once the save is found in the browser's storage | None |
| 20 | `lib.rs` | Closing right after a save loses it | Not real since S46: the same check, and the page asks before it closes while the save waits | None |
| 21 | `build_web.py` | A dropped download stops the build | Not a player fault. The download goes to a `.part` file that is checked against the release's SHA-512 sums and never used unchecked; a second run starts again. CI keeps the templates | None |
| 22–24 | `build_web.py` | `subprocess.run` with a command that is not a constant | Not real, as 13–15 | None |

Also done:

- After a load, the leave sheet counted every month as not saved: `_restore_election()` set the
  count back to nought. The line is gone. `state_check.gd` case 7 now checks that a game just
  loaded has no months to save; with the old line it fails ("counts 5 months as not saved").
- The save at each month's end has a file of its own, `<game>-month.psave`, beside the player's
  `<game>.psave`. Each save has its month beside it in `<file>.txt`. When both are there, Load
  opens a small sheet with "Autosave: June 2025" and "Your save: January 2025", the newer
  first. The start screen's Load takes the newer. On a desktop there is no month's save, and
  nothing changes.

How each fix was shown (the build of S46 is "before"):

| Fix | Run | Before | After |
|---|---|---|---|
| Two saves | New 2025 game, Menu → Save, two presses of Next month, Load | One file | Storage holds both files with "January 2025" and "June 2025"; the sheet offers both; "Your save" loads January 2025; Menu → New game then leaves at once (no months to save); after a page reload, the start screen's Load gives the month's save |
| Save and leave (6) | Storage made 12 s slow. Next month; while its save waits, Menu → New game → Save and leave | (the window is too short to hit by hand) | The month's save is kept at 31.8 s; the start screen comes at 43.7 s, after the player's save landed (42.5 s), and storage holds it |
| Answer after a load (9) | Storage 12 s slow. Menu → Save in January; Next month (to June); while June's save waits, Load "Your save"; June's copy lands after the load; 3 months | | Menu → New game asks: "3 months not saved" |
| Guard after a stop (4) | Probe build, storage 12 s slow; the engine stops in month 3 while month 2's save waits | Question before closing gone at once | Kept for 15 s, until the save landed; then "Last saved: March 2025" |
| Failed start (10) | Tab A's `index.pck` fails to load; tab B opens | B: "PoliSim is open in another tab" for good | B starts |
| No Web Locks (2) | `navigator.locks` removed; tab A, then tab B | B starts beside A | B waits with the notice; 4 s after A closes, B starts |
| Linux zip (1) | `build_desktop.py --platform linux --check` | | "PoliSim-linux/PoliSim.x86_64: mode 755 in PoliSim-linux.zip" |
| Load check (11) | `--release-run` with the load call taken out | Passes | Fails: "the loaded game is not the one saved (month 7 of 6)" |

Files changed: `client/scripts/main.gd`, `client/scripts/web_saves.gd`,
`client/scripts/start_screen.gd`, `client/scripts/release_run.gd`, `client/web/shell.html`,
`client/tests/state_check.gd` (one case added), `tools/build_desktop.py`,
`.github/workflows/ci.yml`, `README.md`, `docs/GUIDE.md`, `docs/S46-PLAN.md`.

Checks after the last edit: cargo fmt and clippy clean; cargo test 163 passed, 1 ignored;
421 Python tests (1 skipped); 15 goldens the same; 56 client checks; the web build; the Linux
release build with `--check` (617 files, 12 months of each UK game the same as the project).

Left: the Windows artifact and the Linux zip are proven only by CI's next run. The month's save
on the web still costs about 80 ms on the engine's thread each month.
