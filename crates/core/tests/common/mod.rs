//! What the engine's tests share: the repository's files, a folder of a test's own, a run
//! from a scenario, the recorded hashes, and the shared cases of conformance/.
#![allow(dead_code)] // each test file is built with its own copy and uses a part of it

use std::ops::Deref;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::sync::atomic::{AtomicUsize, Ordering};

use polisim_core::{Model, Result, RunConfig, Session, Simulation, Val, load_model, load_scenario, pyfmt};
use toml::{Table, Value};

pub fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}

/// An empty folder of a test's own. Tests run side by side, so each has another name; it is
/// removed when the test lets it go.
pub struct Folder(PathBuf);

impl Folder {
    pub fn new() -> Folder {
        static NEXT: AtomicUsize = AtomicUsize::new(0);
        let n = NEXT.fetch_add(1, Ordering::Relaxed);
        let dir = std::env::temp_dir().join(format!("polisim-test-{}-{n}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        Folder(dir)
    }

    /// A folder with these files, each `(name, text)`.
    pub fn with(files: &[(&str, &str)]) -> Folder {
        let dir = Folder::new();
        for (name, text) in files {
            std::fs::write(dir.join(name), text).unwrap();
        }
        dir
    }

    /// A copy of a folder, which the test may change.
    pub fn copy_of(from: &Path) -> Folder {
        let dir = Folder::new();
        copy_tree(from, &dir);
        dir
    }
}

impl Deref for Folder {
    type Target = Path;
    fn deref(&self) -> &Path {
        &self.0
    }
}

impl Drop for Folder {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

pub fn copy_tree(from: &Path, to: &Path) {
    std::fs::create_dir_all(to).unwrap();
    for entry in std::fs::read_dir(from).unwrap() {
        let path = entry.unwrap().path();
        let target = to.join(path.file_name().unwrap());
        if path.is_dir() {
            copy_tree(&path, &target);
        } else {
            std::fs::copy(&path, target).unwrap();
        }
    }
}

/// A text file changed in place.
pub fn edit(file: &Path, change: impl Fn(String) -> String) {
    let text = std::fs::read_to_string(file).unwrap();
    std::fs::write(file, change(text)).unwrap();
}

/// The model these files make, `(name, text)` each.
pub fn model_of(files: &[(&str, &str)]) -> Result<Model> {
    load_model(&Folder::with(files))
}

/// A scenario's model and how it is run.
pub fn scenario(path: &str) -> (Arc<Model>, RunConfig) {
    let scenario = load_scenario(&root().join(path)).unwrap();
    (Arc::new(scenario.model.clone()), scenario.config())
}

/// A scenario's run, before its first month.
pub fn simulation(path: &str) -> Simulation {
    let (model, config) = scenario(path);
    Simulation::new(model, config).unwrap()
}

/// A game on a scenario, `months` months in.
pub fn game(path: &str, months: u64) -> Session {
    let mut session = Session::open(&root().join(path)).unwrap();
    for _ in 0..months {
        session.step().unwrap();
    }
    session
}

/// The recorded state hash of each step (tools/record_goldens.py).
pub fn golden(path: &str) -> Vec<String> {
    let recorded = std::fs::read_to_string(root().join(path)).unwrap();
    recorded.lines().skip(1).map(|line| line.split(',').nth(1).unwrap().to_string()).collect()
}

/// Runs `sim`, which stands at step `from`, to the end of the recorded hashes and holds each
/// step to its own.
pub fn follow(sim: &mut Simulation, golden: &[String], from: usize) {
    for (step, want) in golden.iter().enumerate().skip(from) {
        let row = sim.step().unwrap();
        assert_eq!(row.step, step as u64);
        assert_eq!(pyfmt::hex(&row.hash), *want, "state hash differs from the recorded hash at step {step}");
    }
}

/// Whether a value is the recorded one, of the same type.
pub fn same(got: Option<Val>, want: &Value) -> bool {
    match (got, want) {
        (Some(Val::I(a)), Value::Integer(b)) => a == *b,
        (Some(Val::F(a)), Value::Float(b)) => a == *b,
        (Some(Val::B(a)), Value::Boolean(b)) => a == *b,
        _ => false,
    }
}

/// A file of shared cases in conformance/.
pub fn cases(file: &str) -> Table {
    std::fs::read_to_string(root().join("conformance").join(file)).unwrap().parse().unwrap()
}

/// The base model of a file of cases.
pub fn base(file: &str) -> String {
    cases(file)["base"].as_str().unwrap().to_string()
}

/// The cases themselves, of which there must be `at_least`, each with its name.
pub fn each_case(cases: &Table, at_least: usize) -> impl Iterator<Item = (&str, &Table)> {
    let list = cases["case"].as_array().unwrap();
    assert!(list.len() >= at_least);
    list.iter().map(|case| {
        let case = case.as_table().unwrap();
        (case["name"].as_str().unwrap(), case)
    })
}

/// A case's text, whose line ends are written "\n".
pub fn text(value: &Value) -> String {
    value.as_str().unwrap().replace("\\n", "\n")
}

/// A list of `[step, lever, value]` as the engine takes commands.
pub fn commands(list: &Value) -> Vec<(u64, String, Value)> {
    let one = |c: &Value| (c[0].as_integer().unwrap() as u64, c[1].as_str().unwrap().to_string(), c[2].clone());
    list.as_array().unwrap().iter().map(one).collect()
}

/// Why a case did not run: refused when it was loaded or started, or failed in a step.
pub enum Failed {
    Refused(String),
    Runtime(usize, String),
}

fn start(files: &[(&str, &str)], config: RunConfig) -> std::result::Result<Simulation, Failed> {
    model_of(files).and_then(|m| Simulation::new(Arc::new(m), config)).map_err(|e| Failed::Refused(e.to_string()))
}

/// Holds an outcome that is not the run the case records to the failure it does record.
fn check_failure(name: &str, case: &Table, outcome: std::result::Result<(), Failed>) {
    match (case["expect"].as_str().unwrap(), outcome) {
        ("refused", Err(Failed::Refused(_))) => {}
        ("runtime", Err(Failed::Runtime(step, e))) => {
            let at = case.get("at").map_or(0, |at| at.as_integer().unwrap());
            assert_eq!(step as i64, at, "{name}: failed at step {step}: {e}");
        }
        (want, Ok(())) => panic!("{name}: expected {want}, the engine ran it"),
        (want, Err(Failed::Refused(e))) => panic!("{name}: expected {want}, the engine refused it: {e}"),
        (want, Err(Failed::Runtime(step, e))) => panic!("{name}: expected {want}, step {step} failed: {e}"),
    }
}

/// Cases that add to the base model and run some steps: the named values after each step are
/// the recorded ones, or the case fails as recorded. `given` names the case's commands.
pub fn check_series(file: &str, at_least: usize, given: &str) {
    let cases = cases(file);
    let base = cases["base"].as_str().unwrap();
    for (name, case) in each_case(&cases, at_least) {
        let model = format!("{base}\n{}\n", text(&case["add"]));
        let none = Table::new();
        let series = case.get("series").and_then(Value::as_table).unwrap_or(&none);
        let run = || {
            let mut sim = start(&[("model.toml", &model)], RunConfig::default())?;
            sim.set_commands(case.get(given).map(commands).unwrap_or_default());
            let mut after = Vec::new();
            for step in 0..case["steps"].as_integer().unwrap() as usize {
                sim.step().map_err(|e| Failed::Runtime(step, e.to_string()))?;
                after.push(series.keys().map(|value| sim.scalar(value)).collect::<Vec<_>>());
            }
            Ok(after)
        };
        match run() {
            Ok(after) if case["expect"].as_str() == Some("ran") => {
                for (i, (value, series)) in series.iter().enumerate() {
                    for (step, want) in series.as_array().unwrap().iter().enumerate() {
                        let got = after[step][i];
                        assert!(same(got, want), "{name}: {value} after step {step} is {got:?}, recorded {want:?}");
                    }
                }
            }
            outcome => check_failure(name, case, outcome.map(|_| ())),
        }
    }
}

/// Cases that replace parts of the base model and run one step: `check` holds the run of a
/// case recorded as `ran` to its record; the others fail as recorded.
pub fn check_first_step(file: &str, at_least: usize, ran: &str, check: impl Fn(&str, &Table, &Simulation)) {
    let cases = cases(file);
    for (name, case) in each_case(&cases, at_least) {
        let mut model = cases["base"].as_str().unwrap().to_string();
        // A case with `capital = true` gives the legislature political capital first.
        let capital = case.get("capital").and_then(Value::as_bool) == Some(true);
        let first = cases.get("capital").filter(|_| capital);
        for pair in [first, case.get("replace")].into_iter().flatten().flat_map(|pairs| pairs.as_array().unwrap()) {
            let (old, new) = (text(&pair[0]), text(&pair[1]));
            assert_eq!(model.matches(&old).count(), 1, "{old:?}");
            model = model.replace(&old, &new);
        }
        let mut files = cases["files"].as_table().unwrap().clone();
        files.extend(case.get("files").and_then(Value::as_table).cloned().unwrap_or_default());
        let mut files: Vec<(&str, &str)> =
            files.iter().map(|(name, content)| (name.as_str(), content.as_str().unwrap())).collect();
        files.push(("model.toml", &model));
        let set = case.get("set").and_then(Value::as_table).into_iter().flatten();
        let commands = set.map(|(k, v)| (0, k.clone(), v.clone())).collect();
        let run = start(&files, RunConfig { commands, ..RunConfig::default() }).and_then(|mut sim| {
            sim.step().map_err(|e| Failed::Runtime(0, e.to_string()))?;
            Ok(sim)
        });
        match run {
            Ok(sim) if case["expect"].as_str() == Some(ran) => check(name, case, &sim),
            outcome => check_failure(name, case, outcome.map(|_| ())),
        }
    }
}
