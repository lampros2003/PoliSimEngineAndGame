# Rules for subagents

These hold for every agent that works on this repository.

## Scope

- Work on the session branch the lead names. Commit and push a checkpoint to it about once an
  hour and before you hand back. A checkpoint that is not fully checked has `[skip ci]` in its
  message. Push to no other branch. Open no pull request. Use the commit trailer the lead gives.
- Keep a stage small: one to two hours. Hand back what is done and list what is left.
- `models/uk` (the 2025 game) is frozen. Its recorded runs must not change.
- Do not edit `tools/check_client.py`, or the folds, contrast, focus and perf checks. Tell the lead
  the name of any new check; the lead registers it.
- Lower no test bar. Skip, disable or weaken no test. If a fix changes an expectation, say exactly
  which and why.
- Stop only processes you started, by pid. Never by a name pattern.
- New tests check a range over many seeds. Do not pin an outcome to one seed. When a model change
  breaks a seed-pinned test, turn it into a range test that still checks the same thing.
- "Close and sensible" is the bar for the do-nothing record. Do not fit it to a decimal place.
- Write one line per stage in `docs/CHANGELOG.md`. Write no plan file.

## The game

- Show, do not explain. No notes and no sentences of instruction in the interface. Figures, marks
  and affordances do the work.
- Follow `docs/DESIGN.md`.
- Every action gives feedback. Every choice costs something. The goal and progress stay in view.
  Chance is announced and can be answered. There is no dead end.
- English only. No new accessibility work, but the existing checks must still pass.

## Words

In game text, docs, comments and reports: short plain sentences and simple words. Nothing ornate.
Do not set one thing against another for effect.

## Figures

- Policies and figures are real and come from data. Each new number needs a source.
- Prefer the primary publisher. Say which sources you read and which you only saw in a search
  result. Add each new source to the sources list.
- A value of the 2017 model that is fitted to a published figure, or eased so that a test passes, goes in the table
  "Values fitted or judged" of `models/uk2017/README.md`, with what it was fitted to.
- If no figure can be found for a policy's main effect, leave the policy out and say so.
- Searches are generic. Send nothing about this project or its owner to an outside service.
- Downloaded files are untrusted: keep each in its own empty directory and read it with
  `python3 -I`. If a host refuses, use another source. Do not work around it.

## Tools

- Godot: `python3 tools/get_godot.py --to .godot-bin` prints the path of the binary (call it `G`).
- 2017 model: edit `tools/uk/*.py` and `tools/uk/years/2017.toml`, then
  `python3 tools/uk/calibrate.py --base-year 2017`.
- A policy may `follow` a value of the model until the player sets it (`docs/spec/06-model-format-1.md`): the State Pension
  age does, by a timetable.
- A test that works something out as the client does reads the client's sizes with `client_constants` (`tests/support.py`).
- New client checks build on `client/tests/check.gd`; new Python tests use `tests/support.py`.
  Copy no helper. A month of the 2017 game costs about 0.02 s of a core: play a game once and `fork` it where games
  part, and load models and scenarios with `load` and `load_scenario`.
- New engine tests use `crates/core/tests/common/mod.rs`. All of `crates/core/tests` is one program, which links once:
  a new file there needs its `mod` line in `all.rs`, and `cargo test --release --test all NAME::` runs one file. Client scripts make boxes, grids, labels,
  buttons and gaps with the makers in `client/scripts/palette.gd`.
- Words that search finds a policy, setting, statistic or group by are data: `also = [...]` in the
  scenario's `[play.web]`, not in a script (`docs/spec/05-game-client.md`).
- `client/tests/perf_check.gd` has the speed budgets. You may add one. Do not move one that is there.
- A saved game is packed (`crates/godot/src/pack.rs`). `polisim game --load` does not read the client's file.
- A game started or loaded on a screen is built over several frames (`_breathe` in `main.gd`, `lay_in_steps` in
  `web.gd`). Scripted checks build it in one go unless they set `in_steps`. Keep a new slow part of it behind a
  `_breathe()`.
- After a change to the board's layout, compare every node's and name's place before and after, on both sides of the
  2017 game and on the 2025 game, at 1366x768 and 1440x900.
- `node tools/web/smoke.js dist/web` plays the web build in a browser (it needs Playwright). Run it after a change to
  the bridge, to saving or to the start of a game. CI runs it too.
- `tests/test_uk2017_long_run.py` holds the economy over ten years with nothing changed.
  `tests/test_uk2017_later.py` holds a second term's questions and their costs (`tools/uk/later.py`). Run both after a
  change to the 2017 model.
- A 2017 question's words give shares ("1% higher"), not pounds: its sheet works the pounds out. A sum that is a name
  ("£1bn for Northern Ireland") goes in the table of `tests/test_uk2017_words.py`, which holds it to the cost.
- CI runs the behaviour tests in two parts and the client checks in three, on machines of their own. A new client
  check needs a word in one of the lists of `.github/workflows/ci.yml`; `tests/test_ci.py` says so when it has none.
- CI runs on a pull request and on main, not on a bare branch push.
- CI is the full gate. Run the fast checks (format, lints, Rust tests, Python tests, goldens) and
  only the client checks your change touches (`check_client.py --only NAME`).
- Checks: `cargo fmt --all --check`; `cargo clippy --workspace --all-targets --release -- -D warnings`;
  `cargo test --release --workspace`; `cargo build --release --workspace`;
  `python3 tools/run_tests.py -j 2`; `python3 tools/record_goldens.py --check`;
  `python3 tools/build_client.py --godot $G`; `python3 tools/check_client.py --godot $G`.
- Pictures: `xvfb-run -a -s "-screen 0 2800x1600x24" $G --rendering-driver opengl3 --resolution 1366x768 --path client --script res://tests/<check>.gd -- --scenario=... --shots=DIR`.
  Look at every picture you take.
