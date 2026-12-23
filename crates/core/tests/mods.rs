//! Stage S7.1: mods. The shared cases in conformance/mod_cases.toml: the recorded outcome,
//! values and model hash.

mod common;
use common::{Folder, cases, each_case, same, text};

use std::path::{Path, PathBuf};
use std::sync::Arc;

use polisim_core::{Model, RunConfig, Session, Simulation, Val, load_model_with_mods, pyfmt};
use toml::Value;

/// Writes the case's model and mods; returns the model folder and the mod folders.
fn write_case(cases: &toml::Table, case: &toml::Table, dir: &Path) -> (PathBuf, Vec<PathBuf>) {
    let model = dir.join("model");
    std::fs::create_dir_all(&model).unwrap();
    std::fs::write(model.join("model.toml"), cases["base"].as_str().unwrap()).unwrap();
    let mut mods = Vec::new();
    for (i, m) in case.get("mods").and_then(Value::as_array).into_iter().flatten().enumerate() {
        let m = m.as_table().unwrap();
        let at = dir.join(format!("mod{i}"));
        std::fs::create_dir_all(&at).unwrap();
        std::fs::write(at.join("mod.toml"), text(&m["toml"])).unwrap();
        for (name, content) in m.get("files").and_then(Value::as_table).into_iter().flatten() {
            std::fs::write(at.join(name), text(content)).unwrap();
        }
        mods.push(at);
    }
    (model, mods)
}

fn run(model: &Path, mods: &[PathBuf]) -> polisim_core::Result<(Model, Simulation)> {
    let model = load_model_with_mods(model, mods)?;
    let shared = Arc::new(model.clone());
    let mut sim = Simulation::new(shared, RunConfig::default())?;
    sim.step()?;
    Ok((model, sim))
}

#[test]
fn shared_cases_match_their_recorded_outcomes() {
    let cases = cases("mod_cases.toml");
    for (name, case) in each_case(&cases, 15) {
        let dir = Folder::new();
        let (model, mods) = write_case(&cases, case, &dir);
        let result = run(&model, &mods);
        match case["expect"].as_str().unwrap() {
            "ran" => {
                let (model, sim) = result.unwrap_or_else(|e| panic!("{name}: {e}"));
                for (value, want) in case["values"].as_table().unwrap() {
                    assert!(
                        same(sim.scalar(value), want),
                        "{name}: {value} is {:?}, recorded {want:?}",
                        sim.scalar(value)
                    );
                }
                assert_eq!(model.mod_notes.len() as i64, case["notes"].as_integer().unwrap(), "{name}: notes");
                assert_eq!(pyfmt::hex(&model.model_hash), case["model_hash"].as_str().unwrap(), "{name}: model hash");
            }
            "refused" => assert!(result.is_err(), "{name}: the engine loaded it"),
            other => panic!("{name}: unknown expectation {other}"),
        }
    }
}

/// A folder with the model and the mod of one case, which adds a lever and a value.
fn with_an_extra_levy() -> (Folder, Vec<PathBuf>) {
    let cases = cases("mod_cases.toml");
    let (_, case) = each_case(&cases, 1).find(|(name, _)| *name == "a mod that adds a lever and a value").unwrap();
    let dir = Folder::new();
    let (_, mods) = write_case(&cases, case, &dir);
    (dir, mods)
}

#[test]
fn a_scenario_lists_its_mods_and_a_session_reloads_them() {
    let (dir, mods) = with_an_extra_levy();
    std::fs::rename(&mods[0], dir.join("extra")).unwrap();
    std::fs::write(dir.join("game.toml"), "[scenario]\nmodel = \"model\"\nseed = 1\nsteps = 3\nmods = [\"extra\"]\n")
        .unwrap();
    let mut session = Session::open(&dir.join("game.toml")).unwrap();
    assert_eq!(session.model().mods.len(), 1);
    assert_eq!(session.model().mods[0].name, "An extra levy");
    session.step().unwrap();
    assert_eq!(session.latest("extra_total"), Some(Val::F(25.0)));
    // Reloading reads the mod again: a change to it takes effect.
    let file = dir.join("extra").join("extra.toml");
    let changed = std::fs::read_to_string(&file).unwrap().replace("default = 0.05", "default = 0.05\n");
    std::fs::write(&file, changed.replace("revenue + extra_levy * scale", "revenue + 2.0 * extra_levy * scale"))
        .unwrap();
    session.reload().unwrap();
    session.step().unwrap();
    assert_eq!(session.latest("extra_total"), Some(Val::F(30.0)));
}

#[test]
fn a_saved_game_keeps_the_mods_the_player_chose() {
    let (dir, mods) = with_an_extra_levy();
    std::fs::write(dir.join("game.toml"), "[scenario]\nmodel = \"model\"\nseed = 1\nsteps = 3\n").unwrap();
    let path = dir.join("game.toml");

    let mut session = Session::open_with_mods(&path, &mods).unwrap();
    session.step().unwrap();
    let bytes = session.save();
    let loaded = Session::load(&path, &bytes).unwrap();
    assert_eq!(loaded.extra_mods(), mods.as_slice());
    assert!(loaded.migration().is_none(), "the same model, mods included");
    assert_eq!(loaded.latest("extra_total"), Some(Val::F(25.0)));

    // Without the mod, the game carries on without its values.
    std::fs::rename(&mods[0], dir.join("moved")).unwrap();
    let mut loaded = Session::load(&path, &bytes).unwrap();
    assert_eq!(loaded.missing_mods().len(), 1);
    let migration = loaded.migration().expect("the model changed");
    assert!(migration.dropped.contains(&"extra_levy".to_string()), "{migration:?}");
    assert_eq!(loaded.latest("extra_total"), None);
    loaded.step().unwrap();
}
