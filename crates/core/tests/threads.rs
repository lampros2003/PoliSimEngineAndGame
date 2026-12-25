//! Stage S10: the engine computes records, cells, aggregates and independent formulas on
//! several threads. A run must give the same state hash on every step whatever the number
//! of threads: here one, two and eight, on the UK (households, voters, dilemmas) and the
//! cohort model (dimensions).

use crate::common::{model_of, root, simulation};

use std::sync::Arc;
use std::sync::atomic::{AtomicUsize, Ordering};

use polisim_core::{Session, Simulation};

fn hashes(scenario: &str, steps: usize, threads: usize) -> Vec<[u8; 32]> {
    let pool = rayon::ThreadPoolBuilder::new().num_threads(threads).build().unwrap();
    pool.install(|| {
        let mut sim = simulation(scenario);
        (0..steps).map(|_| sim.step().unwrap().hash).collect()
    })
}

#[test]
fn the_uk_is_the_same_on_one_two_and_eight_threads() {
    let one = hashes("models/uk/scenarios/2025.toml", 8, 1);
    assert_eq!(hashes("models/uk/scenarios/2025.toml", 8, 2), one);
    assert_eq!(hashes("models/uk/scenarios/2025.toml", 8, 8), one);
}

#[test]
fn the_cohort_model_is_the_same_on_one_and_eight_threads() {
    let one = hashes("models/cohort/scenarios/base.toml", 24, 1);
    assert_eq!(hashes("models/cohort/scenarios/base.toml", 24, 8), one);
}

/// Stage S92: a look ahead that may be held back asks `stop` on the thread that runs it, never
/// on one of the pool's: the effects table waits there while a forecast runs, and as many tables'
/// threads as the pool has would leave the forecast none.
#[test]
fn a_look_ahead_is_not_held_back_on_a_pool_thread() {
    let session = Session::open(&root().join("models/toy/scenarios/baseline.toml")).unwrap();
    let asked = AtomicUsize::new(0);
    let stop = || {
        assert_eq!(rayon::current_thread_index(), None);
        asked.fetch_add(1, Ordering::Relaxed);
        false
    };
    session.fork().unwrap().run_until(&[], 2, &stop).unwrap().unwrap();
    assert!(asked.into_inner() > 2);
}

/// When several formulas fail in one step, the error is the one plan order meets first,
/// even when a level's formulas ran together: here y (which reads x) and z both divide by
/// zero, y comes first in plan order but z is in the earlier level.
#[test]
fn a_failure_is_the_one_plan_order_meets_first() {
    let model = r#"
[model]
id = "failures"
format = 1
currency = "GBP"
minor_units = 100
step = "month"
phases = ["one"]

[dim.d]
range = [0, 99]

[state.count]
type = "int"
unit = "1"
phase = "one"
initial = 0
next = "count + 1"

[var.x]
type = "real"
unit = "1"
phase = "one"
dims = ["d"]
expr = "1.0 * coord(d)"

[var.y]
type = "real"
unit = "1"
phase = "one"
dims = ["d"]
expr = "x / select(count >= 1, 0.0, 1.0)"

[var.z]
type = "real"
unit = "1"
phase = "one"
dims = ["d"]
expr = "1.0 / select(count >= 1, 0.0, 1.0)"
"#;
    let loaded = Arc::new(model_of(&[("model.toml", model)]).unwrap());
    for threads in [1, 4] {
        let pool = rayon::ThreadPoolBuilder::new().num_threads(threads).build().unwrap();
        let error = pool.install(|| {
            let mut sim = Simulation::new(Arc::clone(&loaded), polisim_core::RunConfig::default()).unwrap();
            sim.step().unwrap();
            sim.step().unwrap_err().to_string()
        });
        assert!(error.contains("var y"), "{threads} threads: {error}");
    }
}
