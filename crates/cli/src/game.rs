//! Stage S29: `polisim game`, a game as the client plays it (a `Session`: the scenario's
//! `[play]`, the mods the player chose, the language, the saved game the start screen loads),
//! from the command line, so that what only the game reads can be tested without Godot:
//!
//! ```text
//! polisim game <scenario.toml> [--mod DIR]... [--language L] [--load FILE] [--steps N] [--save FILE]
//! ```
//!
//! It opens the scenario (or loads the saved game, as the bridge's `load_game` does), runs
//! the months asked for, and saves. It prints what it loaded (months done, the state hash,
//! what a load into changed model files did, the notes the mods made) and each month's state
//! hash. Exit codes as `polisim run`: 1 nothing could be loaded, 2 a month failed.

use std::path::PathBuf;
use std::process::ExitCode;

use polisim_core::{Session, pyfmt};

pub fn game(args: &[String]) -> Result<ExitCode, String> {
    let mut scenario: Option<PathBuf> = None;
    let mut mods: Vec<PathBuf> = Vec::new();
    let (mut language, mut load, mut save) = (None, None, None);
    let mut steps: u64 = 0;
    let mut iter = args.iter();
    while let Some(arg) = iter.next() {
        let mut value = |name: &str| iter.next().cloned().ok_or_else(|| format!("{name} needs a value"));
        match arg.as_str() {
            "--mod" => mods.push(value("--mod")?.into()),
            "--language" => language = Some(value("--language")?),
            "--load" => load = Some(PathBuf::from(value("--load")?)),
            "--save" => save = Some(PathBuf::from(value("--save")?)),
            "--steps" => steps = value("--steps")?.parse().map_err(|_| "--steps needs a whole number")?,
            other if other.starts_with("--") => return Err(format!("unknown option {other}")),
            other if scenario.is_none() => scenario = Some(other.into()),
            other => return Err(format!("unexpected argument {other}")),
        }
    }
    let Some(path) = scenario else { return Err(crate::USAGE.to_string()) };
    let mut session = match &load {
        Some(file) => {
            if !mods.is_empty() {
                return Err("--mod cannot be combined with --load: a saved game names its own mods".to_string());
            }
            let bytes = std::fs::read(file).map_err(|e| format!("cannot read {}: {e}", file.display()))?;
            Session::load(&path, &bytes).map_err(|e| format!("{}: {e}", file.display()))?
        }
        None => Session::open_with_mods(&path, &mods).map_err(|e| e.to_string())?,
    };
    if let Some(language) = &language {
        session.set_language(language).map_err(|e| e.to_string())?;
    }
    println!(
        "{}: {} months done, state {}",
        session.scenario().name,
        session.steps_done(),
        pyfmt::hex(&session.simulation().state_hash())
    );
    if let Some(m) = session.migration() {
        println!(
            "model files changed since the save: {} carried, {} reset, {} clamped, {} dropped, {} renamed",
            m.carried,
            m.reset.len(),
            m.clamped.len(),
            m.dropped.len(),
            m.renamed.len()
        );
    }
    for missing in session.missing_mods() {
        println!("mod missing: {missing}");
    }
    for note in &session.model().mod_notes {
        println!("note: {note}");
    }
    for _ in 0..steps {
        if let Err(e) = session.step() {
            eprintln!("error: month {}: {e}", session.steps_done() + 1);
            return Ok(ExitCode::from(2));
        }
        let hash = session.history().hashes.last().map(|h| pyfmt::hex(h)).unwrap_or_default();
        println!("month {} {hash}", session.steps_done());
    }
    if let Some(file) = &save {
        std::fs::write(file, session.save()).map_err(|e| format!("cannot write {}: {e}", file.display()))?;
    }
    Ok(ExitCode::SUCCESS)
}
