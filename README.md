# PoliSim

A political and economic simulation game in which the player is head of government, with
an economy and a population simulated in real units. This repository holds the simulation
engine, the specification it implements, the tests and recorded results that pin its
behaviour, and the research behind the design.

You govern the United Kingdom from January 2025: a monthly stock-flow model of the
economy and public finances calibrated to 2024, 20,000 synthetic households under the
2024-25 tax and benefit rules, 600 types of voter choosing between nine blocs, 650
constituencies, a House of Commons that votes on your policy changes, and a general
election in July 2029. The Godot client has one screen, the board, fixed to the window, in a light grey, white and navy look:
your policies round the rim, the indicators they move inside them (green a good thing, red a
bad one, blue neither), 26 groups of voters in seven families (among them six groups of
belief that answer to where the government stands) as one ring of arcs round the centre,
each with a gauge of how many of them back you, and the government's approval, the election
and your political capital at the centre. Clicking a node opens a popup: what a policy would
do in a year and how the Commons would vote on it, why an indicator moved, a group's
households. The Budget, Parliament (with the government's four stances as scales) and Add
policy (the policies not in force, with the groups For and Against) open as sheets,
and a search on the top bar finds any policy, statistic, group or situation. Mods add to the model; saved games survive changes
to it. `docs/GUIDE.md` is the player's guide; `docs/MODDING.md` shows how to make
a mod.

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
| `mods/` | Mods the game ships with: `dog_licence`, the example in `docs/MODDING.md`, for the UK; `dock_strike` and `year_on_year` for Valmora. The wealth tax that was the example until stage S17 is kept for the engine's tests in `tests/mods/` |
| `models/toy/` | A three-sector economy with 1,000 household records, written in the model-file format |
| `models/valmora/` | The same economy scaled to an invented country, where the client was first built |
| `models/mini/` | A tiny model with different names, used to test that the client adapts to any model |
| `models/cohort/`, `models/raking/` | Test models for format 1: a population by region, sex and age; weights raked to targets |
| `conformance/` | Frozen fixtures the engine's Rust tests read: formulas with their results, shared cases, random whole models with their hashes |
| `tools/` | Synthetic data generators, the UK pipeline (`tools/uk/`, with `hindcast.py`, `strategies.py`, which plays the balance report's strategies, `beliefs.py`, which writes the stances, and `audit.py`, the statistics audit), `engine.py` (drives `polisim serve` from Python), `record_goldens.py` (records or checks every model's state hashes), `break_files.py` (makes some 1,500 broken saves, models, scenarios, mods and language files by a fixed seed and requires the game to refuse each in words), and `build_client.py` and `check_client.py` (put the bridge in the client in one step; run the client's scripted checks, each with a time limit and its own data folder), and `run_tests.py` (runs the Python tests in parallel) |
| `bench/s0/` | Stage S0 micro-benchmarks and their recorded results |
| `docs/PLAN.md`, `docs/S3-PLAN.md` to `docs/S47-PLAN.md` | The working plan and each stage's plan: what is built, how it is checked, and what the owner needs to do |
| `docs/data/` | Licence status of the data sources for the first real country |
| `reports/`, `research_notes/` | The architecture research report and the notes it was written from |

## Play

**The game client.** On Windows, download `PoliSim-windows` from the latest CI run of the
branch (Actions tab), unpack it and run `PoliSim.exe`; on Linux, `PoliSim-linux` holds
`PoliSim-linux.zip`: unpack it and run `PoliSim.x86_64`. Both are release builds (`python3 tools/build_desktop.py --godot godot`,
`docs/S46-PLAN.md`). `docs/GUIDE.md` explains the board and what to try.
In a web browser: `PoliSim-web` from the same CI run, or `python3 tools/build_web.py --godot godot`,
holds a folder and a zip for itch.io (`docs/S45-PLAN.md` has the upload steps).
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
`cargo build --release --workspace`). `tools/run_tests.py` runs them in parallel groups
(`-j N` sets how many at once; module names, such as `test_uk`, run only those):

```bash
python tools/run_tests.py
```

`python -m unittest discover -s tests` runs the same tests in one process.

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
`--timeout-scale` lengthens every time limit on a slow machine:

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

Stages S0 to S42 are done, and S43 (a start at the June 2017 election, `docs/S43-PLAN.md`) is under way (S43.1, the 2017 economy and people in `models/uk2017/`, and S43.2, the 2017 Parliament with both sides playable, S43.3, Brexit as dated questions, S43.4, the Brexit aim and the whips' count, S43.5, wings and invented cabinets, S43.6, Brexit's economics, S43.7, 2017's own data, and S43.8, pledges, the terms of supply and the rest of 2017 to 2019, are done; S43.9, the later world shocks, is a skeleton that is switched off; S43.10, polish of the base game, is done), except what waits for the owner (`docs/DECISIONS.md` lists every
open decision: the business decisions of S7, the licence pages, and questions from his play
tests): `docs/PLAN.md` says where each stage stands and what is needed from him, and
`docs/S3-PLAN.md` to `docs/S52-PLAN.md` hold their milestones. Stage S52 (2026-12-22, `docs/S52-PLAN.md`) set the 2017 game against the record of 2017 to 2019 and fixed 25 wrong figures and dead controls. Stage S51 (2026-12-22, `docs/S51-PLAN.md`) made the 2017 game's Brexit deal four parts (trade, money, borders, laws), with gauges for how far the EU accepts it and what it does to GDP, the votes each part costs, and a soft deal carried with the opposition's votes. Stage S50 (2026-12-20, `docs/S50-PLAN.md`) made the board hold 140 policies: a crowded area draws smaller discs, then names only the policies that matter now, then takes two rows, and an area opens by its name. Stage S49.11 (2026-12-22, `docs/S49-PLAN.md`) set how far spending and taxes move output in the 2017 game to the OBR's figures, made rents follow all the homes there are, and added eight policies, among them the National Living Wage, business rates and Help to Buy. Stage S49.10 (2026-12-21, `docs/S49-PLAN.md`) brought income tax and poverty in the 2017 household records to the published figures and added working-age benefit uprating and a minimum unit price for alcohol. Stage S49.9 (2026-12-20, `docs/S49-PLAN.md`) added capital gains tax, the dividend allowance and police officers to the 2017 game, gave the policies batch one folded together entries of their own, and brought pensioner poverty and National Insurance in the household records to the published figures. Stage S49.8 (2026-12-20, `docs/S49-PLAN.md`) added the first batch of new policies to the 2017 game (inheritance tax, air passenger duty, vehicle excise duty, VAT on home energy, State Pension uprating, aid as a share of national income), each sized from a named source, and fixed five faults in levers already there; a deal the Commons votes down now costs the government votes. Stage S49.2, S49.6 and S49.7 (2026-12-20, `docs/S49-PLAN.md`) cut two policies from the 2017 game and added five National Taboos: issues that count more with voters, with a line that costs twice the capital and a fading blow to approval to cross. Stage S49.3 to S49.5 (2026-12-19, `docs/S49-PLAN.md`) made the 2017 game's voters judge the state of the country: seven issues from Ipsos's 2017 Issues Index move the vote, and a pledge makes its issue count more. Stage S47 (2026-12-19) made the board take clicks as soon as the pledges are made, gave every figure of the 2017 game a unit, and removed links that only shared a formula term (`docs/S47-PLAN.md`). Stage S46 (2026-12-19) made saves in the browser safe (a save is done only once the browser holds it, one tab at a time, a save at each month's end) and built Windows and Linux releases from Godot's export templates (`tools/build_desktop.py`). Stage S42 (2026-12-18) replaced the click sounds with recorded desk sounds, redrew the trend marks and
the joining lines, and moved the wording to political terms. Stage S41 (2026-12-18) added an early warning when borrowing rises and made Next month run on
through months with nothing to tell. Stage S40 (2026-12-18) played a term with every feature on and fixed what it showed, took the
opposition of stage S39 out at the owner's word, made questions come about one month in three or four,
let reckless borrowing cost up to about 16 points of approval, and sized the answers so that careful play gains.
Stage S39 (2026-12-18) gave the opposition a named leader who campaigned on a figure; S40 removed it and
kept its rule that a look-ahead never shows how a roll will fall. Stage S38 (2026-12-18) added 29 questions about the cabinet, the party, the pledges and the country,
and the question sheet now shows what each answer itself does. Stage S37 (2026-12-17) played a whole term, fixed what it showed and
named approval's causes on screen. Stage S36 (2026-12-17) gave each party a base: the governing
party's standing with its leader, rebels in the Commons, and a leadership challenge. Stage S35 (2026-12-17) added a cabinet: seven ministers whose ability
changes what a bill costs, whose loyalty moves with the laws, and who can resign. Stage S34 (2026-12-17) removed the core vote and gave the game Commons green,
both at the owner's word. Stage S33 (2026-12-17) gave a term an aim: the player picks three pledges,
the board tracks them, and they count at the election. Stages S30 and S32 (2026-12-17)
were built together. S30 answered a Democracy 3 player: scandals can strike the government
and the opposition, each party keeps a core vote, six groups change size slowly with the
laws, and the cards show that a group reacts to the laws the player has moved. S32 built the
owner's answers on the decision page: plain rings, a centre with approval, the election and
the seats against the number to win, a new seed each game, motion when a month turns, a paper
grain, music, and a start screen with the country's map. The game is English only for now.
Before them, S31 (2026-12-16) was a pass over speed, bugs, look and text
(`docs/S31-PLAN.md`). It made a month and a year faster, fixed bugs
in the client, the bridge and the runner, gave the game the Union navy look (light grey ground, white cards, navy main
button), put plain words on screen with no tooltip that shows a model note, removed the first-run guide, and made the
tools run the checks and tests in parallel. Before it, S29 (2026-11-30) gave the player a size for text that works on a
small screen, and threw some 1,500 broken files at the game: saves now carry a checksum, and a
model or a mod reads nothing outside its own folder. Before it, S28 read the game cold a second time and gave each
answer to a question its figures: what it would do, by the engine's own look ahead. Before it,
S27 put the game before three readers who had been
told nothing and changed what they misread. Before it, S26 read every screen side by side again and made
one design of three stages' changes: one figure called Approval, one green and one red with a
mark on every verdict, the model's own words edited for the player. Before it, S25 had S24 read again by someone who did not make it
and fixed the seventeen faults that reading found: a change for the better or the worse now
carries a mark that is not colour. Before it, S24 asked who was shut out: the whole game now plays
by keyboard, good and bad are told apart by readers who do not see red from green, nothing a
decision needs is said only under the pointer, and every control has a name for a screen
reader. Before it, S23 cleared what the two stages before it had left:
the model now says which of its numbers are plain, a save keeps the last election, a report of
several months says what the bills did, the blocs' colours can be told apart by readers who do
not see red from green, and every UK scenario takes the one board. Before it, S22 read every
screen side by side and made one design of what many hands had changed (`docs/DESIGN.md` has
its rules). Before it, S21 mended three faults under the hood (households
after a load, a situation's trigger, what a month's bills did) and read the rest of the game:
a whole term, a hung parliament, a mod and the second country. Before it, S20 finished what
S19 left and then read the game in
the order a player meets it: a tour plays the first ten minutes and photographs each step, and
what its reader found is fixed (a way on after a lost election, figures on the board, a board
that keeps still when a policy joins). Before it, S19 took the explaining out of the interface: no
notes on things, and figures, headings, marks and states where sentences were, after an
independent reading of every screen; and S18 raised the look to the standard of the genre
with open material only: pictograms made sharp at every size, a poster-style plate at the
head of every question and of election night, the country as a map from the Office for
National Statistics' open boundaries, the game's own icon and opening picture, and the whole
screen on F11; and S17 (2026-11-22) was a second polish pass of the client, each
item with a check that keeps it fixed: contrast measured to WCAG 2.1, one spacing scale, the
keyboard kept inside an open popup or sheet, the top bar's order of giving way, and every
fold of every popup fitted and measured at two window sizes. The tables below are the first
stages' exit criteria.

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
households, 600 voter types, 650 seats) now takes 17 to 20 ms a month on four threads.

**Stage S2 (the playable shell)**

| Criterion | State |
|---|---|
| The client gives the same state hashes as the runner, on Windows and Linux, in CI | Met: four scripted sessions, see `docs/spec/05-game-client.md` |
| An edited formula reloads without restarting the game | Met: tested with a typo and with a real change |
| The owner plays a full term on Windows unaided | **Not done**: the owner cannot test at present |
| The owner can explain one chain of cause and effect with the trace view | **Not done**: same reason |

Stage S12 (`docs/S12-PLAN.md`) added political capital that bills cost, an engine rule then checked against the Python reference. Stage S13 (`docs/S13-PLAN.md`) replaced the S12 pages with the board and added looking ahead in the engine and bridge, 23 interest groups with approvals and sample households, and 19 real-life policies with six new indicators. Stage S14 (`docs/S14-PLAN.md`), after the first playtest, fixed the board to the window with the groups as one ring and colours by what a thing is, retired the Python reference, made the bridge and the client responsive within a speed budget, and added interest rates, mortgages, slumps that last, the lenders' crisis by chance, homelessness and productivity to the UK. Stage S15 (`docs/S15-PLAN.md`), after the second playtest, replaced the "New policy" bubbles with an Add policy sheet, added search and tied each situation to the statistic that sets it off, rebuilt the ring as 26 groups in seven families with six groups of belief and four stances shown in Parliament (the regions moved to Parliament), and added twelve policies and twelve statistics while nine statistics left the board.

Stage S3, the United Kingdom's national books, is under way: milestones S3.0 to S3.6 are done (data pipeline, UK model v0, playable UK, 2005-2024 hindcast, model format 1 with dimensions, the population by region, sex and age, and 15 industries). The status is in `docs/S3-PLAN.md`.
