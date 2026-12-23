//! Stage S7.3: situations. The shared cases in conformance/situation_cases.toml, with their
//! recorded outcomes.

mod common;
use common::{base, check_series, model_of, root};

use std::sync::Arc;

use polisim_core::{Model, RunConfig, Simulation, Val};

#[test]
fn shared_cases_match_their_recorded_outcomes() {
    check_series("situation_cases.toml", 10, "commands");
}

/// The cases' base model with these situations.
fn with(situations: &str) -> Model {
    model_of(&[("model.toml", &format!("{}\n{situations}\n", base("situation_cases.toml")))]).unwrap()
}

#[test]
fn the_catalogue_marks_situations_good_or_bad() {
    let add = "[situation.busy]\nlabel = \"Busy\"\ndoc = \"Things are busy\"\nstart = \"count > 1\"\n\n[situation.calm]\ngood = true\nstart = \"count > 3\"\n";
    let model = with(add);
    let catalogue = polisim_core::Catalogue::of(&model);
    let entry = |n: &str| catalogue.entries.iter().find(|e| e.name == n).unwrap().clone();
    assert_eq!(entry("busy").situation, "bad");
    assert_eq!(entry("busy").label, "Busy");
    assert_eq!(entry("busy").doc, "Things are busy");
    assert_eq!(entry("calm").situation, "good");
    assert_eq!(entry("count").situation, "");
}

/// Stage S21: the UK model's situations that are thresholds on one value say which value,
/// which side and the two thresholds; worked out after a month, each situation that holds
/// has not crossed back past its end threshold, each that does not has not crossed its
/// start; a situation with no end has the start for its end.
#[test]
fn uk_triggers_are_thresholds_on_one_value() {
    let path = root().join("models/uk/scenarios/2025.toml");
    let mut session = polisim_core::Session::open(&path).unwrap();
    let triggers = polisim_core::triggers(session.simulation().model());
    let find = |name: &str| triggers.iter().find(|t| t.situation == name).cloned();
    let recession = find("recession").expect("recession is a threshold");
    assert_eq!((recession.value.as_str(), recession.above), ("output_growth", false));
    let debt = find("debt_above_output").expect("a guard before the threshold");
    assert_eq!((debt.value.as_str(), debt.above), ("debt_to_gdp", true));
    let health = find("health_strain").expect("a dimensioned element");
    assert_eq!(health.value, "service_level[function: 0]");
    let majority = find("no_majority").expect("no end: the start again");
    assert_eq!(majority.start, majority.end);
    assert!(triggers.len() >= 25, "{} of the UK's situations", triggers.len());
    for _ in 0..3 {
        session.step().unwrap();
    }
    let started = std::time::Instant::now();
    let levels: Vec<_> = triggers.iter().map(|t| session.simulation().trigger_levels(t).unwrap()).collect();
    println!("{} triggers worked out in {:?}", levels.len(), started.elapsed());
    let r = levels[triggers.iter().position(|t| t.situation == "recession").unwrap()];
    assert_eq!((r.start, r.end), (-0.005, 0.005));
    for (t, l) in triggers.iter().zip(&levels) {
        assert!(l.value.is_finite() && l.start.is_finite() && l.end.is_finite(), "{}: {l:?}", t.situation);
        let holds = session.latest(&t.situation) == Some(Val::B(true));
        // On, it has not crossed back past its end; off, it has not crossed its start.
        let ended = if t.above { l.value < l.end } else { l.value > l.end };
        let started = if t.above { l.value > l.start } else { l.value < l.start };
        assert!(if holds { !ended } else { !started }, "{} {holds} with {l:?}", t.situation);
    }
}

/// Stage S21: only a situation whose start and end compare one value with a threshold, on
/// opposite sides, has a trigger; a guard before the start is passed over.
#[test]
fn a_trigger_only_where_it_is_one_threshold() {
    let add = [
        "[situation.high]\nstart = \"level > 3.0\"\nend = \"level < 2.0\"",
        "[situation.guarded]\nstart = \"count > 0 and level >= 2.5\"\nend = \"level <= 1.5\"",
        "[situation.low]\nstart = \"count < 2\"",
        "[situation.between]\nstart = \"count >= 2 and count <= 3\"",
        "[situation.either]\nstart = \"level > 3.0 or count < 1\"\nend = \"level < 2.0\"",
        "[situation.same_side]\nstart = \"level > 3.0\"\nend = \"level > 5.0\"",
        "[situation.other_value]\nstart = \"level > 3.0\"\nend = \"count < 2\"",
    ]
    .join("\n\n");
    let model = Arc::new(with(&add));
    let found = polisim_core::triggers(&model);
    let names: Vec<&str> = found.iter().map(|t| t.situation.as_str()).collect();
    assert_eq!(names.len(), 3, "{names:?}");
    for name in ["high", "guarded", "low"] {
        assert!(names.contains(&name), "{name} in {names:?}");
    }
    let mut sim = Simulation::new(Arc::clone(&model), RunConfig::default()).unwrap();
    for _ in 0..4 {
        sim.step().unwrap();
    }
    let at = |name: &str| sim.trigger_levels(found.iter().find(|t| t.situation == name).unwrap()).unwrap();
    assert_eq!((at("high").value, at("high").start, at("high").end), (4.0, 3.0, 2.0));
    assert!(found.iter().find(|t| t.situation == "high").unwrap().above);
    assert_eq!((at("guarded").start, at("guarded").end), (2.5, 1.5));
    let low = found.iter().find(|t| t.situation == "low").unwrap();
    assert!(!low.above);
    assert_eq!((at("low").value, at("low").start, at("low").end), (4.0, 2.0, 2.0));
}
