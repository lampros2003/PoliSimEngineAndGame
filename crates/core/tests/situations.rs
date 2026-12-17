//! Stage S7.3: situations. The shared cases in conformance/situation_cases.toml, with their
//! recorded outcomes.

use std::path::PathBuf;
use std::sync::Arc;
use std::sync::atomic::{AtomicUsize, Ordering};

use polisim_core::{RunConfig, Simulation, Val, load_model};
use toml::Value;

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}

/// The named values after each step.
fn run(model_text: &str, steps: usize, names: &[String]) -> polisim_core::Result<Vec<Vec<Option<Val>>>> {
    static NEXT: AtomicUsize = AtomicUsize::new(0);
    let n = NEXT.fetch_add(1, Ordering::Relaxed);
    let dir = std::env::temp_dir().join(format!("polisim-situations-{}-{n}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("model.toml"), model_text).unwrap();
    let result = (|| {
        let model = Arc::new(load_model(&dir)?);
        let mut sim = Simulation::new(model, RunConfig::default())?;
        let mut after = Vec::new();
        for _ in 0..steps {
            sim.step()?;
            after.push(names.iter().map(|n| sim.scalar(n)).collect());
        }
        Ok(after)
    })();
    let _ = std::fs::remove_dir_all(&dir);
    result
}

fn same(got: Option<Val>, want: &Value) -> bool {
    match (got, want) {
        (Some(Val::I(a)), Value::Integer(b)) => a == *b,
        (Some(Val::F(a)), Value::Float(b)) => a == *b,
        (Some(Val::B(a)), Value::Boolean(b)) => a == *b,
        _ => false,
    }
}

#[test]
fn shared_cases_match_their_recorded_outcomes() {
    let text = std::fs::read_to_string(root().join("conformance/situation_cases.toml")).unwrap();
    let cases: toml::Table = text.parse().unwrap();
    let base = cases["base"].as_str().unwrap();
    let list = cases["case"].as_array().unwrap();
    assert!(list.len() >= 10);
    for case in list {
        let case = case.as_table().unwrap();
        let name = case["name"].as_str().unwrap();
        let add = case["add"].as_str().unwrap().replace("\\n", "\n");
        let steps = case["steps"].as_integer().unwrap() as usize;
        let names: Vec<String> =
            case.get("series").and_then(Value::as_table).map(|s| s.keys().cloned().collect()).unwrap_or_default();
        let result = run(&format!("{base}\n{add}\n"), steps, &names);
        match case["expect"].as_str().unwrap() {
            "ran" => {
                let after = result.unwrap_or_else(|e| panic!("{name}: {e}"));
                for (i, (value, series)) in case["series"].as_table().unwrap().iter().enumerate() {
                    for (step, want) in series.as_array().unwrap().iter().enumerate() {
                        let got = after[step][i];
                        assert!(same(got, want), "{name}: {value} after step {step} is {got:?}, recorded {want:?}");
                    }
                }
            }
            "refused" => assert!(result.is_err(), "{name}: the engine ran it"),
            other => panic!("{name}: unknown expectation {other}"),
        }
    }
}

#[test]
fn the_catalogue_marks_situations_good_or_bad() {
    let text = std::fs::read_to_string(root().join("conformance/situation_cases.toml")).unwrap();
    let cases: toml::Table = text.parse().unwrap();
    let base = cases["base"].as_str().unwrap();
    let dir = std::env::temp_dir().join(format!("polisim-situations-catalogue-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    let add = "[situation.busy]\nlabel = \"Busy\"\ndoc = \"Things are busy\"\nstart = \"count > 1\"\n\n[situation.calm]\ngood = true\nstart = \"count > 3\"\n";
    std::fs::write(dir.join("model.toml"), format!("{base}\n{add}")).unwrap();
    let model = load_model(&dir).unwrap();
    let catalogue = polisim_core::Catalogue::of(&model);
    let entry = |n: &str| catalogue.entries.iter().find(|e| e.name == n).unwrap().clone();
    assert_eq!(entry("busy").situation, "bad");
    assert_eq!(entry("busy").label, "Busy");
    assert_eq!(entry("busy").doc, "Things are busy");
    assert_eq!(entry("calm").situation, "good");
    assert_eq!(entry("count").situation, "");
    let _ = std::fs::remove_dir_all(dir);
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
    let text = std::fs::read_to_string(root().join("conformance/situation_cases.toml")).unwrap();
    let cases: toml::Table = text.parse().unwrap();
    let base = cases["base"].as_str().unwrap();
    let dir = std::env::temp_dir().join(format!("polisim-situations-triggers-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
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
    std::fs::write(dir.join("model.toml"), format!("{base}\n{add}\n")).unwrap();
    let model = Arc::new(load_model(&dir).unwrap());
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
    let _ = std::fs::remove_dir_all(dir);
}
