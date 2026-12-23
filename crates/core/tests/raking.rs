//! Weights that change (docs/spec/06-model-format-1.md, stage S4.4): the cases in
//! conformance/rake_cases.toml, with their recorded outcomes,
//! and the test model models/raking through saves, explanations and a reload.

mod common;
use common::{base, cases, check_first_step, follow, golden, model_of, scenario};

use std::sync::Arc;

use polisim_core::{Col, Computed, Error, Num, RunConfig, Simulation, Ty, Val};

#[test]
fn shared_cases_match_their_expectations() {
    check_first_step("rake_cases.toml", 30, "weights", |name, case, sim| {
        let want: Vec<i64> = case["weights"].as_array().unwrap().iter().map(|v| v.as_integer().unwrap()).collect();
        assert_eq!(sim.column("w"), Some(&Col::I(want)), "{name}");
    });
}

const RAKING: &str = "models/raking/scenarios/base.toml";
const GOLDEN: &str = "models/raking/golden/base.hashes.csv";

#[test]
fn the_test_model_matches_the_recorded_hashes() {
    let golden = golden(GOLDEN);
    assert_eq!(golden.len(), 36);
    let (model, config) = scenario(RAKING);
    let mut sim = Simulation::new(model, config).unwrap();
    follow(&mut sim, &golden, 0);
}

#[test]
fn a_saved_run_resumes_across_a_rake() {
    let golden = golden(GOLDEN);
    let (model, config) = scenario(RAKING);
    let mut sim = Simulation::new(Arc::clone(&model), config).unwrap();
    for _ in 0..7 {
        sim.step().unwrap();
    }
    let mut resumed = Simulation::resume(Arc::clone(&model), &sim.save()).unwrap();
    follow(&mut resumed, &golden, 7);
}

#[test]
fn an_unchanged_reload_keeps_the_run() {
    let golden = golden(GOLDEN);
    let (model, config) = scenario(RAKING);
    let mut sim = Simulation::new(Arc::clone(&model), config).unwrap();
    for _ in 0..12 {
        sim.step().unwrap();
    }
    let (mut reloaded, reset) = sim.reload(Arc::clone(&model), "central", Vec::new()).unwrap();
    assert!(reset.is_empty(), "{reset:?}");
    follow(&mut reloaded, &golden, 12);
}

#[test]
fn values_are_explained_across_a_rake() {
    let (model, config) = scenario(RAKING);
    let mut sim = Simulation::new(model, config).unwrap();
    sim.set_tracing(true);
    for _ in 0..13 {
        sim.step().unwrap();
    }
    // Step 12 raked the weights: a total after the rake changes, one before it does not.
    let after = sim.explain("households").unwrap();
    assert!(!after.change.is_zero());
    let before = sim.explain("households_before").unwrap();
    assert!(before.change.is_zero());
    let heavy = sim.explain("heavy_households");
    assert!(heavy.is_ok(), "{heavy:?}");
    let weights = sim.explain("household_weight").unwrap();
    assert!(weights.note.is_some_and(|n| n.contains("raking")));
    assert!(matches!(weights.change, Num::Int(c) if c != 0));
}

#[test]
fn a_failed_step_puts_the_weights_back() {
    // The base of the shared cases, with a check in the phase after the rake that fails.
    let cases = cases("rake_cases.toml");
    let model = base("rake_cases.toml")
        + "\n[var.check]\ntype = \"real\"\nunit = \"1\"\nphase = \"two\"\nrange = [2.0, 3.0]\nexpr = \"1.0\"\n";
    let mut files = vec![("model.toml", model.as_str())];
    files.extend(cases["files"].as_table().unwrap().iter().map(|(n, t)| (n.as_str(), t.as_str().unwrap())));
    let mut sim = Simulation::new(Arc::new(model_of(&files).unwrap()), RunConfig::default()).unwrap();
    sim.set_tracing(true);
    let total = |sim: &Simulation| sim.evaluate("wcount(hh, true)", None, Ty::Int, "hh").unwrap();
    assert_eq!(total(&sim), Computed::One(Val::I(100)));
    assert!(matches!(sim.step(), Err(Error::Sim(_))));
    assert!(sim.roll_back());
    assert_eq!(sim.column("w"), Some(&Col::I(vec![10, 20, 30, 40])));
    assert_eq!(total(&sim), Computed::One(Val::I(100)));
}
