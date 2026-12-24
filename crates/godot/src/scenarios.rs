//! The files a game starts from: the scenarios and mods the start screen lists, the mods a
//! scenario adds to its game, and a scenario read with them.

use std::path::{Path, PathBuf};
#[cfg(target_family = "wasm")]
use std::sync::{Arc, Mutex};

use godot::prelude::*;
use polisim_core::{RawValue, Scenario};

use crate::convert::toml_to_variant;

/// The scenario at `path` with the player's `mods`, read from its files.
#[cfg(not(target_family = "wasm"))]
pub(super) fn scenario_read(path: &Path, mods: &[PathBuf]) -> polisim_core::Result<Scenario> {
    polisim_core::load_scenario_with_mods(path, mods)
}

/// In a web browser the game's files never change while the page is open, and a thread that reads
/// one waits for the page's main thread at every step of it, a frame each: the forty files of the
/// 2017 game took ten seconds and more. So the last scenario read is kept, and the game opened
/// again (its pledges made) or loaded takes it from here.
#[cfg(target_family = "wasm")]
pub(super) fn scenario_read(path: &Path, mods: &[PathBuf]) -> polisim_core::Result<Scenario> {
    type Read = (PathBuf, Vec<PathBuf>, Arc<Scenario>);
    static KEPT: Mutex<Option<Read>> = Mutex::new(None);
    let kept = KEPT.lock().ok().and_then(|k| k.clone());
    if let Some((_, _, scenario)) = kept.filter(|(p, m, _)| p == path && m == mods) {
        return Ok((*scenario).clone());
    }
    let scenario = polisim_core::load_scenario_with_mods(path, mods)?;
    if let Ok(mut k) = KEPT.lock() {
        *k = Some((path.to_path_buf(), mods.to_vec(), Arc::new(scenario.clone())));
    }
    Ok(scenario)
}

/// What tells one game to open from another.
pub(super) fn game_key(path: &Path, mods: &[PathBuf], seed: Option<u64>, params: &[(String, RawValue)]) -> String {
    format!("{path:?} {mods:?} {seed:?} {params:?}")
}

/// Whether the start screen offers a scenario: not when its `[play]` says
/// `listed = false` (Valmora, the test country, which still opens by its path).
fn listed(play: &polisim_core::RawTable) -> bool {
    play.get("listed").and_then(|l| l.as_bool()) != Some(false)
}

/// The mods a scenario's `[play]` adds to a game, each a folder relative to the scenario, made
/// whole: the cabinet (`[play.cabinet] mod`), then the party's base (`[play.party] mod`), then
/// more questions (`[play.events] mod`). One it does not name, or whose folder is not there, is
/// left out.
pub(super) fn play_mods(path: &Path) -> Vec<PathBuf> {
    let Ok(play) = polisim_core::scenario_play(path) else { return Vec::new() };
    let mut out = Vec::new();
    for table in ["cabinet", "party", "events"] {
        let named = play.get(table).and_then(|c| c.get("mod")).and_then(|m| m.as_str());
        let found = named.and_then(|m| path.parent().map(|dir| dir.join(m))).and_then(|dir| dir.canonicalize().ok());
        out.extend(found);
    }
    out
}

/// A scenario file as the start screen lists it, if it has a `[play] title`.
fn scenario_entry(path: &Path) -> Option<VarDictionary> {
    let doc: polisim_core::RawTable = std::fs::read_to_string(path).ok()?.parse().ok()?;
    // Listed by its own title and summary (taken with `[play] from` they would
    // describe the other scenario); the rest as the game is given it, `from` followed.
    let own = doc.get("play")?.as_table()?;
    let title = own.get("title")?.as_str()?;
    if !listed(own) {
        return None;
    }
    let play = polisim_core::scenario_play(path).ok()?;
    let model = doc.get("scenario")?.as_table()?.get("model")?.as_str()?;
    let manifest = path.parent()?.join(model).join("model.toml");
    let head: polisim_core::RawTable = std::fs::read_to_string(manifest).ok()?.parse().ok()?;
    let id = head.get("model")?.as_table()?.get("id")?.as_str()?;
    let mut d = VarDictionary::new();
    d.set("path", path.to_string_lossy().as_ref());
    d.set("title", title);
    d.set("country", play.get("country").and_then(|c| c.as_str()).unwrap_or(title));
    d.set("start", play.get("start").and_then(|c| c.as_str()).unwrap_or(""));
    d.set("summary", own.get("summary").and_then(|c| c.as_str()).unwrap_or(""));
    d.set("model", id);
    // The wing of a party the scenario plays (its own `[play.wing]`), for the start
    // screen, which shows the scenarios of one title as one choice and their wings as its rows.
    if let Some(wing) = own.get("wing").filter(|w| w.is_table()) {
        d.set("wing", &toml_to_variant(wing));
    }
    // A tick the start screen offers (`[play.shift]`, `from` followed): the param it
    // sets to 1 and its label. With `needs`, only when the file's own [params] sets that param to 1
    // (the world's shocks are switched off in every 2017 scenario, and then there is no tick).
    if let Some(shift) = play.get("shift").filter(|s| s.is_table()) {
        let needs = shift.get("needs").and_then(|n| n.as_str());
        let params = doc.get("params").and_then(|p| p.as_table());
        let on = needs.is_none_or(|n| params.and_then(|p| p.get(n)).and_then(|v| v.as_integer()) == Some(1));
        if on {
            d.set("shift", &toml_to_variant(shift));
        }
    }
    // The languages the model has text in, without loading it.
    let mut languages = VarArray::new();
    let mut found: Vec<(String, String)> = Vec::new();
    for file in std::fs::read_dir(path.parent()?.join(model).join("text")).into_iter().flatten().flatten() {
        let file = file.path();
        if file.extension().is_none_or(|e| e != "toml") {
            continue;
        }
        let code = file.file_stem()?.to_string_lossy().into_owned();
        let name = std::fs::read_to_string(&file)
            .ok()
            .and_then(|t| t.parse::<polisim_core::RawTable>().ok())
            .and_then(|t| t.get("text").and_then(|h| h.get("name")).and_then(|n| n.as_str()).map(str::to_string))
            .unwrap_or_else(|| code.clone());
        found.push((code, name));
    }
    found.sort();
    for (code, name) in found {
        let mut l = VarDictionary::new();
        l.set("code", code.as_str());
        l.set("name", name.as_str());
        languages.push(&l.to_variant());
    }
    d.set("languages", &languages);
    Some(d)
}

/// The scenarios a player can start under `base` (`base/models/*/scenarios/*.toml` with a
/// `[play] title`), ordered by path.
pub(super) fn scenarios(base: &Path) -> VarArray {
    let mut found = Vec::new();
    for model in std::fs::read_dir(base.join("models")).into_iter().flatten().flatten() {
        for file in std::fs::read_dir(model.path().join("scenarios")).into_iter().flatten().flatten() {
            let path = file.path();
            if path.extension().is_some_and(|e| e == "toml")
                && let Some(entry) = scenario_entry(&path)
            {
                found.push((path, entry));
            }
        }
    }
    found.sort_by(|a, b| a.0.cmp(&b.0));
    found.into_iter().map(|(_, entry)| entry.to_variant()).collect()
}

/// The mods in these folders (each mod a folder with `mod.toml`), ordered by path; one whose
/// `mod.toml` cannot be read is listed with its error.
pub(super) fn mods(folders: &[GString]) -> VarArray {
    let mut found = Vec::new();
    for folder in folders {
        for dir in std::fs::read_dir(folder.to_string()).into_iter().flatten().flatten() {
            let dir = dir.path();
            if !dir.join("mod.toml").is_file() {
                continue;
            }
            let mut d = VarDictionary::new();
            d.set("path", dir.to_string_lossy().as_ref());
            match polisim_core::read_mod(&dir) {
                Ok((info, _, _)) => {
                    d.set("id", info.id.as_str());
                    d.set("name", info.name.as_str());
                    d.set("version", info.version.as_str());
                    d.set("description", info.description.as_str());
                    d.set("model", info.model.as_deref().unwrap_or(""));
                    d.set("error", "");
                }
                Err(e) => {
                    let name = dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                    d.set("id", name.as_str());
                    d.set("name", name.as_str());
                    d.set("error", e.to_string().as_str());
                }
            }
            found.push((dir, d));
        }
    }
    found.sort_by(|a, b| a.0.cmp(&b.0));
    found.into_iter().map(|(_, d)| d.to_variant()).collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::root;

    /// The test country is left off the start screen's list.
    #[test]
    fn valmora_is_not_listed_and_the_uk_is() {
        let own = |scenario: &str| {
            let doc: polisim_core::RawTable = std::fs::read_to_string(root().join(scenario)).unwrap().parse().unwrap();
            doc["play"].as_table().unwrap().clone()
        };
        assert!(listed(&own("models/uk/scenarios/2025.toml")));
        assert!(!listed(&own("models/valmora/scenarios/term.toml")));
    }
}
