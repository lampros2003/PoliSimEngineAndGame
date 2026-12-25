# Behaviour tests

What the models and the formula language must do, run on the engine through
`polisim serve` (`docs/spec/09-serve.md`) by way of `tools/engine.py`. Python 3.11 or later,
standard library only:

```bash
cargo build --release
python3 tools/run_tests.py -j 2            # each test file in a process of its own, two at a time
python3 -m unittest tests.test_economy     # one file
```

Each model is loaded once per test module and every simulation is a run inside its process.

Each file says at its top what it holds. By subject:

| Files | What they hold |
|---|---|
| `test_language`, `test_format1`, `test_raking`, `test_lags`, `test_bills`, `test_dilemmas`, `test_situations`, `test_mods`, `test_patterns` | The formula language, the model formats and the toy model |
| `test_uk`, `test_households`, `test_elections`, `test_politics`, `test_groups`, `test_group_laws`, `test_policies`, `test_economy`, `test_finances`, `test_beliefs`, `test_drift` | The UK in 2025: accounts, people, voters, policies and the economy |
| `test_pledges`, `test_cabinet`, `test_party_base`, `test_scandals`, `test_events`, `test_deck_balance` | A term's pledges, cabinet, party, scandals and questions |
| `test_uk2017`, `test_uk2017_politics`, `test_uk2017_economy`, `test_uk2017_policies`, `test_uk2017_issues`, `test_uk2017_taboo`, `test_uk2017_capital`, `test_wings` | The 2017 game: its first month, its Parliament, its policies and what they cost |
| `test_uk2017_record`, `test_uk2017_trends` | The 2017 game with nothing done, against what was published for 2017 to 2019 |
| `test_uk2017_long_run` | Ten years of the 2017 game with no policy changed, on both sides and with each ending of Brexit: unemployment, inflation and Bank Rate stay near what was published |
| `test_uk2017_later` | A second term of the 2017 game: as many questions as the first, and each answer costs the pounds its source gives (`tools/uk/later.py`) |
| `test_uk2017_choices` | No answer to a 2017 question is as good as another or better in all its sheet shows, on either side |
| `test_uk2017_renewed` | A pledge made again for a later term is not kept by doing nothing, and can be kept with care |
| `test_uk2017_words` | A sum written in a 2017 question or answer is what it costs, at the first and the last date it is asked; a share written there is the share its effect has |
| `test_uk2017_balance`, `test_uk2017_newcomer` | Who wins the 2017 game: careful, careless and first-time play, over many seeds |
| `test_brexit`, `test_brexit_economy`, `test_world` | Brexit's questions and endings, and the shocks after 2019 |
| `test_words`, `test_plain`, `test_uk2017_figures`, `test_uk2017_terms`, `test_sounds` | What the player reads and hears: words, units, figures and sound files |
| `test_generated` | Every generated file under `models/uk` is what its generator writes. Change the source under `tools/uk`, never the file. Linux only: the last digits of exp and log differ between platforms |
| `test_ci` | The parts CI shares the checks out in run every behaviour test file and every client check, each once |
| `test_break_files` | Broken saves, models, scenarios and mods are refused in words, with no panic and no hang. `python3 tools/break_files.py` runs every case; `--keep DIR` keeps the files of any that end badly |

`tests/support.py` has what the files share. `opened` starts a scenario's game, `played` runs its
months and answers its questions, and `ENDINGS_2017` forces how Brexit ends. A test that plays long
games plays each once, for all its tests: in `setUpClass`, or behind `functools.lru_cache`, with
`run_side_by_side` for games that do not depend on each other. Games that part only in a late month are
one game up to there and a `fork` for each. Take a model or a scenario from `load` and `load_scenario`
of `tests/support.py`, which read each once. `tools/run_tests.py` starts the slowest files first
(`SLOWEST`) and shares the cores out among them; `--part 1/2` runs one of two halves, as CI does. `python3 tools/uk/strategies.py` plays the strategies of
`docs/S13-BALANCE.md`, and `python3 tools/uk/audit.py` writes `models/uk/STATISTICS.md`.

## Where the reference implementation's tests went

Until stage S14.2 these tests ran on the Python reference implementation (`oracle/`), 196
tests in 40 to 50 minutes. Each one is now in one of three places:

- **moved**: in this folder, unchanged but for the import of `engine` instead of
  `polisim_oracle` (and the repository root one folder up), and passing on the engine;
- **moved, rewritten**: in this folder, stating the same behaviour through `evaluate` or a
  small model, because the original read the reference implementation's own objects;
- **in Rust**: the engine already had the same test (named below), or it was ported there.

Before the reference implementation was removed, the files with rewritten or removed
tests (`test_language`, `test_format1`, `test_raking`, `test_bills`, `test_dilemmas`,
`test_lags`, `test_mods`, `test_situations`) were run on both implementations and passed on
both; the files moved unchanged had passed on it at the commit before, and all pass on the
engine.

| Old file | Tests | Where they went |
|---|---:|---|
| `test_uk.py` | 46 | moved, all |
| `test_households.py` | 12 | moved, all |
| `test_politics.py` | 10 | moved, all |
| `test_groups.py` | 10 | moved, all |
| `test_policies.py` | 18 | moved, all |
| `test_finances.py` | 5 | moved, all |
| `test_patterns.py` | 17 | moved, all |
| `test_elections.py` | 4 | moved, all (they check the election data only) |
| `test_raking.py` | 7 | 6 moved (`TestModel`); `SharedCases.test_every_case` in Rust: `crates/core/tests/raking.rs`, `shared_cases_match_their_expectations` |
| `test_format1.py` | 16 | 14 moved; `Loading.test_bad_declarations_are_refused` and `test_a_data_file_must_hold_every_cell_once` in Rust: `crates/core/tests/format1.rs`, `bad_declarations_are_refused` and `a_data_file_must_hold_every_cell_once` |
| `test_language.py` | 33 | 27 moved, 19 of them rewritten (below); 6 in Rust (below) |
| `test_bills.py` | 4 | 3 moved (`UnitedKingdom`); `SharedCases.test_every_case` in Rust: `bills.rs`, `shared_cases_match_their_expectations` |
| `test_dilemmas.py` | 3 | 2 moved (`Loader`); `SharedCases.test_every_case` in Rust: `dilemmas.rs`, `shared_cases_match_their_recorded_outcomes` |
| `test_lags.py` | 3 | 2 moved (`Loader`); `SharedCases.test_every_case` in Rust: `lags.rs`, `shared_cases_match_their_recorded_outcomes` |
| `test_mods.py` | 3 | `ExampleMod` moved; `SharedCases.test_mods_are_recorded_in_order` moved as `Order.test_mods_are_recorded_in_order`; `SharedCases.test_every_case` in Rust: `mods.rs`, `shared_cases_match_their_recorded_outcomes` |
| `test_situations.py` | 2 | `UnitedKingdom` moved; `SharedCases.test_every_case` in Rust: `situations.rs`, `shared_cases_match_their_recorded_outcomes` |
| `test_conformance.py` | 2 | in Rust: `conformance.rs`, `engine_reproduces_every_recorded_case` and `engine_reproduces_every_recorded_format1_case` |
| `test_random_models.py` | 1 | in Rust: `random_models.rs`, `random_models_match_the_recorded_hashes_on_one_two_and_eight_threads` |
| **All** | **196** | **179 moved (19 of them rewritten), 17 in Rust, none dropped; 2 parts ported to Rust** |

`test_language.py` in detail. Its old tests evaluated formulas in a scope built by hand
from the reference implementation's classes (`Runtime`, `Decl`, `Entity`, `Table`); the
scope is now a small model (`SCOPE`) and every formula goes through the engine's
`evaluate`:

| Old test | Where it went |
|---|---|
| `Arithmetic` (8), `Units` (4), `TablesAggregatesAndLags.test_weighted_aggregates`, `test_columns_cannot_leak_into_national_formulas` | moved, rewritten: the same formulas and results |
| `TablesAggregatesAndLags.test_marginal_schedule` | moved, rewritten: the schedule in a formula; the function on its own (rounding at the band edges, bands out of order) ported to Rust: `crates/core/tests/language.rs`, `marginal_schedule` |
| `TablesAggregatesAndLags.test_prev_reads_last_step` | moved, rewritten: between steps the engine's `prev(x)` is `x`, so `prev` is read by formulas in a model run for a step |
| `TablesAggregatesAndLags.test_random_draws_depend_only_on_seed_stream_record_and_step` | moved, rewritten (in [0, 1), the same for the same seed, different the next step); the exact value, Philox of seed, stream, record and step, ported to Rust: `language.rs`, `a_draw_is_philox_of_seed_stream_record_and_step` |
| `TablesAggregatesAndLags.test_philox_known_answers` | in Rust: `crates/core/src/rng.rs`, `philox_known_answers` (the same three vectors) |
| `Loader` (8 of 9) | moved: they load small models from files |
| `Loader.test_money_is_scaled_from_the_number_as_typed` | in Rust: `crates/core/src/model.rs`, `money_is_scaled_from_the_number_as_typed` (the same cases) |
| `Exp.test_within_two_units_in_the_last_place_of_the_c_library`, `Exp.test_limits` | in Rust: `crates/core/src/program.rs`, `exp_is_within_two_units_in_the_last_place` (a sweep over the range, and the same limits) |
| `LnSqrtPow.test_ln_within_two_units_in_the_last_place_of_the_c_library`, `LnSqrtPow.test_limits` | in Rust: `program.rs`, `ln_is_within_two_units_in_the_last_place` and `sqrt_and_pow_at_their_edges` (the same limits) |
| `Exp.test_in_a_formula`, `LnSqrtPow.test_in_a_formula` | moved, rewritten |

The reference implementation also defined the reserved function names, which
`crates/core/tests/format1.rs` read from its source; they are now pinned by
`conformance/functions.txt`, written from it before it was removed.
