//! Stage S10.5: lags. The shared cases in conformance/lag_cases.toml, with their recorded
//! outcomes, a save in the middle of a lag, and the catalogue.

mod common;
use common::{base, check_series, model_of};

use std::sync::Arc;

use polisim_core::model::Kind;
use polisim_core::{Catalogue, Model, RunConfig, Simulation, Val};
use toml::Value;

#[test]
fn shared_cases_match_their_recorded_outcomes() {
    check_series("lag_cases.toml", 25, "commands");
}

const ADD: &str =
    "[lag.back]\nlabel = \"Back\"\nof = \"count\"\nsteps = 3\n\n[lag.rate_back]\nof = \"rate\"\nsteps = 2";

fn with_the_lags() -> Model {
    model_of(&[("model.toml", &format!("{}\n{ADD}\n", base("lag_cases.toml")))]).unwrap()
}

#[test]
fn a_save_in_the_middle_of_a_lag_resumes_the_same_run() {
    let model = Arc::new(with_the_lags());
    let commands = vec![(1, "rate".to_string(), Value::Float(0.75))];
    let mut straight = Simulation::new(Arc::clone(&model), RunConfig::default()).unwrap();
    straight.set_commands(commands.clone());
    let mut hashes = Vec::new();
    let mut backs = Vec::new();
    for _ in 0..7 {
        straight.step().unwrap();
        hashes.push(straight.state_hash());
        backs.push((straight.scalar("back"), straight.scalar("rate_back")));
    }
    assert_eq!(backs[4], (Some(Val::I(2)), Some(Val::F(0.75))));
    let mut first = Simulation::new(Arc::clone(&model), RunConfig::default()).unwrap();
    first.set_commands(commands);
    for _ in 0..2 {
        first.step().unwrap();
    }
    let bytes = first.save();
    let mut resumed = Simulation::resume(Arc::clone(&model), &bytes).unwrap();
    for (hash, back) in hashes[2..].iter().zip(&backs[2..]) {
        resumed.step().unwrap();
        assert_eq!(resumed.state_hash(), *hash);
        assert_eq!((resumed.scalar("back"), resumed.scalar("rate_back")), *back);
    }
}

#[test]
fn the_catalogue_links_a_lag_to_what_it_follows() {
    let model = with_the_lags();
    let sim = Simulation::new(Arc::new(model.clone()), RunConfig::default()).unwrap();
    let mut catalogue = Catalogue::of(&model);
    let (deps, lagged) = sim.dependencies();
    catalogue.link(&model, deps, lagged);
    let back = catalogue.entry("back").unwrap();
    assert_eq!((back.kind, back.label.as_str(), back.lag.as_str()), (Kind::Var, "Back", "back"));
    assert!(back.inputs.is_empty());
    assert_eq!(back.lagged_inputs, ["count"]);
    for state in ["back__1", "back__2", "back__3"] {
        let entry = catalogue.entry(state).unwrap();
        assert_eq!((entry.kind, entry.lag.as_str()), (Kind::State, "back"));
        assert!(entry.inputs.is_empty() && entry.lagged_inputs.is_empty(), "{state}");
    }
    assert_eq!(catalogue.entry("rate_back").unwrap().lagged_inputs, ["rate"]);
    assert_eq!(catalogue.entry("count").unwrap().lag, "");
}
