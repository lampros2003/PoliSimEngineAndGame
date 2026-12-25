//! The engine must reproduce the recorded state hashes on every step (they pin its
//! behaviour; tools/record_goldens.py re-records them):
//! the toy model's baseline, the first two years of the UK model, the cohort test model and
//! the households.

use crate::common::{follow, golden, simulation};

/// `scenario` of the model in `folder` gives its recorded hashes, `months` of them.
fn matches(folder: &str, scenario: &str, months: usize) {
    let golden = golden(&format!("{folder}/golden/{scenario}.hashes.csv"));
    assert_eq!(golden.len(), months);
    follow(&mut simulation(&format!("{folder}/scenarios/{scenario}.toml")), &golden, 0);
}

#[test]
fn baseline_matches_the_recorded_hashes() {
    matches("models/toy", "baseline", 240);
}

#[test]
fn uk_matches_the_recorded_hashes() {
    matches("models/uk", "2025", 24);
}

/// Format 1: dimensions, sums, indexes, coordinates and cohort ageing.
#[test]
fn cohort_matches_the_recorded_hashes() {
    matches("models/cohort", "base", 36);
}

/// 20,000 synthetic households under the 2024-25 tax and benefit rules.
#[test]
fn uk_households_match_the_recorded_hashes() {
    matches("models/uk/households", "base", 3);
}

/// A general election in the second month, a hung parliament and a coalition.
#[test]
fn an_early_election_matches_the_recorded_hashes() {
    matches("models/uk", "early_election", 3);
}

/// The UK with the example mod (tests/mods/wealth_tax): an added lever, flow and value, and two
/// patched formulas.
#[test]
fn a_modded_uk_matches_the_recorded_hashes() {
    assert_eq!(crate::common::scenario("models/uk/scenarios/wealth_tax.toml").0.mods.len(), 1);
    matches("models/uk", "wealth_tax", 3);
}
