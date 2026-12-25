# PoliSim

A political and economic simulation game in which the player is head of government, with
an economy and a population simulated in real units. This repository holds the simulation
engine, the specification it implements, the tests and recorded results that pin its
behaviour, and the research behind the design.

The start screen offers two games of the United Kingdom:

- **From May 2017**, the month before the election, as the Conservatives or as Labour, with one of
  three wings of the party. The term holds Brexit, a cabinet, the party's base and five National
  Taboos. 101 policies with 149 settings; 76 policies are in force at the start.
  `models/uk2017/README.md` describes it.
- **From January 2025**, with the House elected in 2024 and an election in July 2029. 55 policies with
  84 settings; 40 policies are in force at the start. This game is frozen: its recorded runs do not change.

Both run on the same engine: a monthly stock-flow model of the economy and the public finances,
20,000 synthetic households under the year's tax and benefit rules, voters by type and place, 650
constituencies and a House of Commons that votes on your policy changes. A term is five years, and a
won election starts another of 60 months.

The Godot client has one screen, the board: policies round the rim, the statistics they move inside
them, groups of voters as a ring round the centre, and approval, the election and political capital
at the centre. Clicking a node opens its card. The Budget, Parliament and Add policy open as sheets,
and search finds any policy, setting, statistic, group or situation. Mods add to the model, and saved
games survive changes to it. `docs/GUIDE.md` is the player's guide; `docs/MODDING.md` shows how to
make a mod; `docs/DESIGN.md` has the interface's rules.

## Layout

| Path | What it is |
|---|---|
| `docs/spec/` | The engine contract, model formats 0 and 1, the formula language, save formats, the game client, mods, text for translations, and the toy model with its target patterns |
| `crates/core/` | The engine (Rust): model loader, type and unit checker, bytecode compiler, block-wise interpreter, step loop, saves |
| `crates/cli/` | `polisim`, the command-line runner and interactive session |
| `crates/godot/` | The bridge that runs the engine inside the Godot client |
| `client/` | The Godot 4.7 game client (GDScript): the board, its popups and sheets, the map of the country, pictograms, plates, type and sounds, and its scripted tests |
| `tests/` | The behaviour tests (Python, standard library only), run on the engine through `polisim serve`; `tests/README.md` says where each test of the retired Python reference implementation went |
| `models/uk/` | The United Kingdom: national accounts, population, industries, households, voters, trade, generated from published data by `tools/uk/` (`models/uk/README.md`), and the policies, statistics and interest groups added since (`models/uk/POLICIES.md`, `models/uk/STATISTICS.md`, `models/uk/politics/README.md`); `scenarios/2025.toml` also describes the board in `[play.web]` |
| `models/uk2017/` | The same model moved back to 2017, written by the same generators; its scenarios, one for each side and wing, are the 2017 game (`models/uk2017/README.md`) |
| `mods/` | Mods the game ships with: `dog_licence`, the example in `docs/MODDING.md`, for the UK; `dock_strike` and `year_on_year` for Valmora. The wealth tax that was the example until stage S17 is kept for the engine's tests in `tests/mods/` |
| `models/toy/` | A three-sector economy with 1,000 household records, written in the model-file format |
| `models/valmora/` | The same economy scaled to an invented country, where the client was first built |
| `models/mini/` | A tiny model with different names, used to test that the client adapts to any model |
| `models/cohort/`, `models/raking/` | Test models for format 1: a population by region, sex and age; weights raked to targets |
| `conformance/` | Frozen fixtures the engine's Rust tests read: formulas with their results, shared cases, random whole models with their hashes |
| `tools/` | Synthetic data generators, the UK pipeline (`tools/uk/`, with `hindcast.py`, `strategies.py`, which plays the balance report's strategies, `beliefs.py`, which writes the stances, and `audit.py`, the statistics audit), `engine.py` (drives `polisim serve` from Python), `record_goldens.py` (records or checks every model's state hashes), `break_files.py` (makes some 1,500 broken saves, models, scenarios, mods and language files by a fixed seed and requires the game to refuse each in words), and `build_client.py` and `check_client.py` (put the bridge in the client in one step; run the client's scripted checks, each with a time limit and its own data folder), `run_tests.py` (runs the Python tests in parallel), and `web/smoke.js` (plays the web build in a browser with no window) |
| `bench/s0/` | Stage S0 micro-benchmarks and their recorded results |
| `docs/CHANGELOG.md` | One line for each stage since S53, newest first |
| `docs/PLAN.md`, `docs/S3-PLAN.md` to `docs/S52-PLAN.md` | The stages before S53 and their plans, and the owner's standing rules |
| `docs/DECISIONS.md` | What waits for the owner, and what he has decided |
| `docs/AGENT_NOTES.md` | The rules for agents that work here |
| `docs/data/` | Licence status of the data sources for the first real country |
| `reports/`, `research_notes/` | The architecture research report and the notes it was written from |

## Play

**The game client.** On Windows, download `PoliSim-windows` from the latest CI run of the
branch (Actions tab), unpack it and run `PoliSim.exe`; on Linux, `PoliSim-linux` holds
`PoliSim-linux.zip`: unpack it and run `PoliSim.x86_64`. Both are release builds (`python3 tools/build_desktop.py --godot godot`,
`docs/S46-PLAN.md`). `docs/GUIDE.md` explains the board and what to try.
In a web browser: `PoliSim-web` from the same CI run, or `python3 tools/build_web.py --godot godot`,
holds a folder and a zip for itch.io (`docs/S45-PLAN.md` has the upload steps). `node tools/web/smoke.js dist/web`
plays that build: a game started, months run, a save kept and loaded again, each within its time. It needs
Playwright with its Chromium, and CI runs it.
To run it from the repository instead, with Godot 4.7.2 installed (close the game first: it
locks the bridge's library):

```bash
cargo build --release --workspace
```

```bash
python tools/build_client.py --godot godot
```

The first command compiles the bridge (`polisim-godot`) with the runner; `build_client.py`
puts the compiled library in `client/bin` in one step and refreshes Godot's import cache, so
after any change to the engine run both again. Press F5 in the game to read the model's
files again after editing them.

```bash
godot --path client
```

**In a terminal**, with only a Rust toolchain (1.86 or later; the client's bridge needs 1.94):

```bash
cargo run --release -p polisim-cli -- play models/uk/scenarios/2025.toml
```

Then, for example: `step 12`, `set basic_rate 0.25`, `step 24`, `levers`, `help`.

## Run and test

A scripted run, written as CSV (money in whole pence, so the file is exact):

```bash
cargo run --release -p polisim-cli -- run models/toy/scenarios/baseline.toml --out baseline.csv
```

The engine's tests: recorded hashes, the conformance corpus, save and resume.

```bash
cargo test --release --workspace
```

The behaviour tests, on the engine (Python 3.11 or later and nothing else; they drive the
release runner, `target/release/polisim`, so build it first with
`cargo build --release --workspace`). `tools/run_tests.py` runs them in parallel
(`-j N` sets how many at once; `--part K/N` runs one of N parts; module names, such as `test_uk`, run only those):

```bash
python tools/run_tests.py
```

`python -m unittest discover -s tests` runs the same tests in one process. There are 622 tests in
50 files.

The recorded state hashes and the UK hindcast, checked against the committed files (also on
the release runner):

```bash
python tools/record_goldens.py --check
```

```bash
python tools/uk/hindcast.py --check
```

The client's scripted checks, headless, after `tools/build_client.py` (on Windows, use the
console Godot executable; `docs/spec/05-game-client.md` lists what each checks, including
the speed budget in `client/tests/perf_check.gd`). Each check stops at its first script
error and at a time limit, and has a data folder of its own. `--jobs N` runs checks side by
side, `--only NAME` runs the checks whose names contain NAME, `--list` shows them and
`--timeout-scale` lengthens every time limit on a slow machine. There are 65 checks, run from 45
scripts, and two lints that read the scripts' source:

```bash
python tools/check_client.py --godot godot --jobs 4
```

The first ten minutes of a game, played and photographed step by step for a person to read
(stage S20; needs a display; add `--part=election` for the run to election night):

```bash
godot --rendering-driver opengl3 --resolution 1440x900 --path client --script res://tests/tour.gd -- --shots=tour --w=1440 --h=900
```

Every popup, fold and sheet photographed at 1366x768 and 1920x1080 for a person to read
(stage S17; needs a display, so on a server run it under `xvfb-run`; about three minutes
for some 110 pictures):

```bash
godot --rendering-driver opengl3 --resolution 1920x1080 --path client --script res://tests/folds_check.gd -- --scenario=models/uk/scenarios/2025.toml --shots=shots
```

The UK's strategies for the balance report (`docs/S13-BALANCE.md`), played on the engine:

```bash
python tools/uk/strategies.py
```

The engine is the only implementation and `docs/spec/` the specification. Until stage S14.2
a deliberately naive Python implementation (the oracle) defined the behaviour and the
engine was tested against it on every step; it was retired once the engine had matched it
throughout, because it was some fifty times slower and its suite took 40 to 50 minutes.
What it recorded (the state hashes, `conformance/`) now pins the engine
(`docs/spec/00-engine-contract.md`, section 12).

## Where things stand

The roadmap is in `reports/PoliSim engine architecture pathways.md`.

Stages S0 to S83 are done, except what waits for the owner (`docs/DECISIONS.md`). `docs/CHANGELOG.md`
and `docs/PLAN.md` list them. The later world shocks of the 2017 game (S43.9) are a skeleton that is
switched off. The tests play the 2017 game over ten years with nothing changed, and through a second
term with its questions (`tests/README.md`). The tables below are the first stages' exit criteria.

**Stage S0 (specification, oracle, data gate)**

| Criterion | State |
|---|---|
| Accounting identities hold exactly over 200 steps | Met: checked on every step of 360-step runs |
| Every target pattern reproduced | Met: 13 patterns, see `docs/spec/03-toy-model.md` |
| Benchmark numbers recorded | Met on a cloud machine, see `bench/s0/RESULTS.md`; not yet run on a laptop |
| Data licences confirmed per source | **Not met**: see `docs/data/first-country-licences.md` |

**Stage S1 (the Rust core)**

| Criterion | State |
|---|---|
| Engine matches the oracle on 1,000 random scenarios | Met: 708 finished, 84 failed part-way at the same step, 208 refused by both; 15,098 steps identical byte for byte |
| Save, load and continue equals an uninterrupted run | Met: tested at six save points, including across a policy change |
| Identical results on Windows and Linux | Met: CI ran the engine's tests and 150 random scenarios through both implementations on each system (since S14.2: the engine's tests and the behaviour tests) |
| Step time at ten times toy size | 1.2 ms per step at 10,000 households, against a target of well under a second per turn. See the timings below |
| A term is playable from the command line | Met: `polisim play` |
| Python module | **Not built.** The runner's CSV serves analysis for now |

Engine step time for the toy model's rules, one thread, default build, best of three runs
on a shared cloud machine (Intel Xeon at 2.1 GHz). Not yet measured on a laptop.

| Household records | Milliseconds per step |
|---:|---:|
| 1,000 | 0.14 |
| 10,000 | 1.2 |
| 100,000 | 12 |
| 1,000,000 | 153 |

The oracle took about 17 ms per step at 1,000 households. Each engine step includes
posting, the identity checks and a SHA-256 hash of the state. These timings are from stage
S1, before any optimisation. Stage S10 (`docs/S10-PLAN.md`) added threads, register reuse
and shared work computed once, with every result unchanged. The full UK model (20,000
households, 600 voter types, 650 seats) took 17 to 20 ms a month on four threads after it. The 2017
game, with more policies and Brexit, takes 30 to 55 ms a month (stage S72).

**Stage S2 (the playable shell)**

| Criterion | State |
|---|---|
| The client gives the same state hashes as the runner, on Windows and Linux, in CI | Met: four scripted sessions, see `docs/spec/05-game-client.md` |
| An edited formula reloads without restarting the game | Met: tested with a typo and with a real change |
| The owner plays a full term on Windows unaided | **Not done**: the owner cannot test at present |
| The owner can explain one chain of cause and effect with the trace view | **Not done**: same reason |
