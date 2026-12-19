# Stage S45: the game in a web browser

Done on 2026-12-19. The game now plays in a web browser, for upload to itch.io. Both UK games
run there with the same results as on the desktop. The game also shows its licences.

## What was built

1. **The engine as WebAssembly.** `crates/godot` builds for `wasm32-unknown-emscripten` with
   nightly Rust and Emscripten 4.0.20. That is the version Godot 4.7's web templates are built
   with (Godot's build containers, branch 4.7). The flags are those of the godot-rust book's page
   on exporting to the web, with one change: this nightly no longer has
   `-Z emscripten-wasm-eh`, so panics abort (`-C panic=abort`, `-Zbuild-std=std,panic_abort`).
   The library then needs nothing for exceptions from Godot, which is built without them.
   `Cargo.toml` turns on godot-rust's `experimental-wasm` and `lazy-function-tables` for
   WebAssembly only.
2. **Threads.** The build uses threads. The engine runs each game on a thread of its own and
   looks ahead on others (forecasts, the effects table, next month, a question's answers). A
   build without threads would need that work done on the page's only thread, and the window
   would stop while a month runs. Godot's extension support needs cross-origin isolation in any
   case, so threads cost nothing more to host. On the web the effects table uses two threads
   (on a desktop, every core). Each thread is a web worker from a pool made when the page loads;
   the export asks for 16 (Godot keeps 4). The table is the same; it fills more slowly.
3. **Files.** The engine reads its models with `std::fs`. In the browser that is Emscripten's
   file system in memory, the same one Godot uses. `tools/build_web.py` packs the files the two
   UK games read into `game_files.zip` inside the game (1.8 MB: `models/uk`, `models/uk2017`
   and the notices; no notes, goldens, hindcast or test scenarios). On the first use,
   `client/scripts/web_files.gd` writes them out under `/polisim/` (about 0.12 s). `main.gd`'s
   `find_folder` and `find_file` look there on the web. On a desktop nothing changes.
4. **Saves and settings.** `user://` in the browser is a folder in memory that Godot copies to
   the browser's storage (IndexedDB) after Godot itself writes a file there. Settings are written
   by Godot, so they are kept. Saves are written by the engine, which Godot does not see, so after
   each save the bridge writes a small file `user://saved.txt` through Godot, and the save is
   kept too. Checked: save, reload the page, Load: the game comes back at the month saved.
5. **Licences.** Menu → Credits names all six pictogram authors, gives the CC BY 3.0 address,
   says the pictograms were changed, and carries the data statements, the map's statement (also
   when the map is not on show), the engine and the line on real and invented people. Its
   button "Licences" opens a sheet with `THIRD-PARTY-NOTICES.md` and Godot's own notices
   (`Engine.get_license_text()`, `get_copyright_info()`, `get_license_info()`), in
   `client/scripts/licences.gd`. Emscripten's licence (MIT or NCSA) and musl's (MIT) were read;
   their notice is in `THIRD-PARTY-NOTICES.md`, and `docs/LICENCES.md` marks to-do items 1, 2,
   3 and 14 done. `tools/package_windows.py` also puts the notices beside the Windows game.
6. **A repeatable build.** `python3 tools/build_web.py --godot PATH` builds the library, makes a
   copy of the game project with it, exports with Godot's web templates (downloaded and checked
   against the release's SHA-512 sums on the first run), and writes `dist/web/` (with
   `index.html` at the top) and `dist/PoliSim-web.zip`. The top of the file says what it needs.
   The CI job "Web build" does the same on its own and uploads `PoliSim-web`. It pins the
   nightly (2026-12-19) and keeps Emscripten, Godot and the templates between runs.

## How it was checked

- Served locally with the two headers (`Cross-Origin-Opener-Policy: same-origin`,
  `Cross-Origin-Embedder-Policy: require-corp`), opened in Chromium through Playwright at
  1366x768. Played: the start screen lists the games; the 2017 Conservative game starts; three
  pledges made; the election month; two questions answered (the DUP's terms, the order of
  Brexit talks), with each answer's figures shown; more months; the Menu; Credits; Licences,
  scrolled; save, page reloaded, Load. No error in the browser's console.
- The same game computed: a probe ran 12 months of each UK game, answering each question with
  its first answer, in the browser and on the desktop with the same files. All 12 state hashes
  match in both games. 36 months of the 2017 game ran in the browser too. A save and a load in
  the browser give back the same hashes.
- On the desktop nothing changed: `cargo test --release --workspace` (162 tests) passes,
  `cargo fmt --all --check` and clippy (`-D warnings`) are clean, `tools/record_goldens.py
  --check` gives "same" for all 15 files, and these client checks pass: folds_check,
  text_check, contrast_check, focus_check, keyboard_check, reader_check, map_check,
  start_screen, scripted_run and ui_run (the same 60 hashes), with the spacing and design lints
  clean.

## Figures (this machine: a 4-core server, Chromium without a graphics card)

| What | Web | Desktop |
|---|---|---|
| Files to download | 55.5 MB (18.0 MB if the host compresses them); the zip is 18.0 MB | |
| Largest file | `index.side.wasm`, Godot itself, 43.3 MB | |
| The engine library | 1.7 MB | |
| Start screen after | 5.7 to 6.2 s from a local server | |
| A new 2017 game on the screen after | 2.5 to 2.9 s | |
| One month, the engine alone | 60 to 120 ms (the first, 0.2 s) | about 30 ms |
| Loading a save, the engine alone | 0.8 to 1.4 s | 0.2 s |
| Loading from the start screen, the whole screen | 13 to 20 s | about 2.5 s (software drawing) |
| Memory (WebAssembly) | 174 MB at the start screen, 360 MB in a game, 432 MB after 40 rounds of play; the limit is 2 GB | |

## What is rough

- Loading a game from the start screen takes 13 to 20 s here, with the page at about ten
  frames a second while it rebuilds the screen. Part is this machine's software drawing (the
  desktop under the same drawing takes about 2.5 s). Measure it on a real computer before
  release.
- A panic in the engine ends the whole page on the web (on a desktop it ends one request).
  Stage S46: the page then says so, with the month last saved and a Reload button.
- Each new nightly of Rust can change the web flags. CI pins one; update the pin and the
  `RUSTFLAGS` in `tools/build_web.py` together.
- Godot's editor reports parse errors while it exports if it cannot load the desktop library
  (`client/bin/libpolisim_godot.so`); the export still works. The script copies that library
  into the copy it exports from when it is there; CI builds it first.
- Firefox runs Godot's extensions with more limits than Chromium browsers; only Chromium was
  tried. Safari was not tried.
- The download is large for a web page because Godot with extension support is 43 MB.
- The game has no way to show the player that their browser blocks storage (private windows):
  saves then last only until the page closes. Stage S46: where storage is off, blocked or full,
  the strip now says so after a save.

## Putting it on itch.io (for the owner)

1. Get the zip: run `python3 tools/build_web.py --godot PATH_TO_GODOT`, or open the latest CI
   run on GitHub (Actions), and download the artifact `PoliSim-web`; inside is
   `PoliSim-web.zip`. Upload that zip, not the artifact's outer zip.
2. On itch.io: Dashboard → Create new project.
3. Kind of project: **HTML**.
4. Uploads: upload `PoliSim-web.zip`, and tick **This file will be played in the browser**.
5. Embed options: viewport **1440 × 900** (the game's own size; 1366 × 768 also works).
   Tick **Mobile friendly** off. Tick **Fullscreen button** on. Leave "Automatically start on
   page load" off, so the 55 MB load starts on the player's click.
6. Frame options: tick **SharedArrayBuffer support**. Without it the game does not start (it
   uses threads, and Godot's extensions need it).
7. Visibility: keep it **Draft** while you try it, then **Restricted** (only people you give
   the link or a key to) until you choose to make it public.
8. Save, then View page. Press the play button and wait for the start screen.
9. If the page says the browser lacks SharedArrayBuffer or cross-origin isolation, the tick in
   step 6 is missing.
10. (Stage S46.) Try it in two tabs: the second says "PoliSim is open in another tab" and
    starts when the first is closed. This is meant: the tabs share one store of saves.
11. (Stage S46.) A later download for Windows or Linux goes on the same itch.io page: upload
    `PoliSim-windows` or `PoliSim-linux` (the CI artifacts, or a zip from
    `tools/build_desktop.py`) as more files, and tick Windows or Linux beside each. They are
    not played in the browser.

The store page should carry the disclaimer of `docs/LICENCES.md` (to do 7) and the icon's
credit (to do 8).

## Added by the lead (2026-12-19)

- The work was merged with stage S43.10 (the polished 2017 game). The Credits sheet keeps both.
- In the browser the close cross and the folds' triangles showed as empty boxes. The two faces
  lack them, and a browser has no fonts of its own to fall back on. `client/fonts/Marks.ttf`
  now holds those five glyphs, cut from DejaVu Sans and renamed, as a fallback for both faces.
  Its licence is in the notices.
- Checked after the merge: folds, text, keyboard, reader, focus, contrast, start screen, Brexit,
  pledges, world, events and board checks pass. CI runs the whole suite and the web job.
