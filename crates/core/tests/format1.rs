//! Model format 1 (docs/spec/06-model-format-1.md): bad declarations and data files are
//! refused. The rest of format 1's behaviour is tested in tests/test_format1.py.

use std::sync::Arc;

mod common;
use common::{model_of, root, scenario};

use polisim_core::{RunConfig, Simulation};

const HEAD: &str = r#"
[model]
id = "t"
format = 1
currency = "GBP"
minor_units = 100
step = "month"
phases = ["one"]

[dim.age]
range = [10, 13]

[dim.sex]
members = ["female", "male"]
"#;

const RATE: &str = r#"
[param.rate]
type = "real"
unit = "1"
dims = ["sex", "age"]
data = "rates.csv"
"#;

/// Loads and starts a model; true if both succeed.
fn loads(files: &[(&str, &str)]) -> bool {
    model_of(files).and_then(|m| Simulation::new(Arc::new(m), RunConfig::default())).is_ok()
}

#[test]
fn bad_declarations_are_refused() {
    let var = |dims: &str| {
        format!("[var.x]\ntype = \"real\"\nunit = \"1\"\nphase = \"one\"\ndims = {dims}\nexpr = \"1.0\"\n")
    };
    let cases = [
        ("format0", HEAD.replace("format = 1", "format = 0")),
        ("unknown", format!("{HEAD}{}", var("[\"height\"]"))),
        ("repeated", format!("{HEAD}{}", var("[\"age\", \"age\"]"))),
        ("lever", format!("{HEAD}[lever.x]\ntype = \"real\"\nunit = \"1\"\ndefault = 1.0\ndims = [\"age\"]\n")),
        ("member", format!("{HEAD}[param.female]\ntype = \"real\"\nunit = \"1\"\nvalue = 1.0\n")),
        ("emptyrange", HEAD.replace("range = [10, 13]", "range = [13, 10]")),
        ("both", HEAD.replace("range = [10, 13]", "range = [10, 13]\nmembers = [\"a\"]")),
    ];
    assert!(loads(&[("model.toml", &format!("{HEAD}{}", var("[\"sex\", \"age\"]")))]));
    for (name, model) in cases {
        assert!(!loads(&[("model.toml", &model)]), "{name} should be refused");
    }
}

#[test]
fn a_data_file_must_hold_every_cell_once() {
    let full: String = std::iter::once("sex,age,value\n".to_string())
        .chain(["female", "male"].iter().flat_map(|s| (10..14).map(move |a| format!("{s},{a},0.1\n"))))
        .collect();
    let model = format!("{HEAD}{RATE}");
    assert!(loads(&[("model.toml", &model), ("rates.csv", &full)]));
    let cases = [
        ("missing", full.replace("male,13,0.1\n", "")),
        ("twice", format!("{full}male,13,0.2\n")),
        ("unknown", full.replace("male,13", "male,14")),
        ("nocolumn", full.replace("value", "rate")),
    ];
    for (name, text) in cases {
        assert!(!loads(&[("model.toml", &model), ("rates.csv", &text)]), "{name} should be refused");
    }
}

#[test]
fn reserved_function_names_are_the_recorded_list() {
    // A model may not name an element after a function. The list is pinned by
    // conformance/functions.txt, written in stage S14.2 from the functions the Python
    // reference implementation had: adding or removing a function changes both.
    let recorded = std::fs::read_to_string(root().join("conformance/functions.txt")).unwrap();
    let names: Vec<&str> = recorded.lines().collect();
    assert_eq!(names, polisim_core::model::FUNCTIONS.to_vec());
}

/// Reloading unchanged files carries dimensioned states across: the run goes on exactly as
/// if it had never been reloaded (before S4.4 they started again from their initial value).
#[test]
fn an_unchanged_reload_keeps_dimensioned_states() {
    let (model, config) = scenario("models/cohort/scenarios/base.toml");
    let mut plain = Simulation::new(Arc::clone(&model), config.clone()).unwrap();
    let mut sim = Simulation::new(Arc::clone(&model), config.clone()).unwrap();
    for _ in 0..5 {
        plain.step().unwrap();
        sim.step().unwrap();
    }
    let (mut reloaded, reset) = sim.reload(Arc::clone(&model), &config.preset, Vec::new()).unwrap();
    assert!(reset.is_empty(), "{reset:?}");
    for _ in 0..5 {
        assert_eq!(reloaded.step().unwrap().hash, plain.step().unwrap().hash);
    }
}
