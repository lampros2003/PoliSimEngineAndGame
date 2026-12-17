//! Stage S29: broken files end in words, never in a panic, a hang, an allocation the file
//! asked for, or a game that starts wrong without a word. Each test here holds one of the
//! fixes the broken-file harness (tools/break_files.py) led to.

use std::path::{Path, PathBuf};
use std::sync::Arc;

use polisim_core::{Error, Session, Simulation, load_model, load_scenario, load_text};
use sha2::{Digest, Sha256};

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}

fn baseline() -> PathBuf {
    root().join("models/toy/scenarios/baseline.toml")
}

/// The lengths a test cuts a file at: every one of the first 64 and the last 64, and one in
/// every 97 between.
fn lengths(len: usize) -> Vec<usize> {
    (0..len).filter(|n| *n < 64 || *n + 64 >= len || n % 97 == 0).collect()
}

/// `bytes` with its trailing checksum made right again, as a forger would, so that the
/// damage reaches the reader's own checks.
fn sealed(mut bytes: Vec<u8>) -> Vec<u8> {
    let body = bytes.len() - 32;
    let checksum: [u8; 32] = Sha256::digest(&bytes[..body]).into();
    bytes[body..].copy_from_slice(&checksum);
    bytes
}

fn engine_save() -> (Arc<polisim_core::Model>, Vec<u8>) {
    let scenario = load_scenario(&baseline()).unwrap();
    let model = Arc::new(scenario.model.clone());
    let mut sim = Simulation::new(Arc::clone(&model), scenario.config()).unwrap();
    for _ in 0..3 {
        sim.step().unwrap();
    }
    (model, sim.save())
}

fn saved_game() -> Vec<u8> {
    let mut session = Session::open(&baseline()).unwrap();
    for _ in 0..3 {
        session.step().unwrap();
    }
    session.save()
}

#[test]
fn a_save_cut_short_at_any_length_is_refused() {
    let (model, bytes) = engine_save();
    for n in lengths(bytes.len()) {
        assert!(
            matches!(Simulation::resume(Arc::clone(&model), &bytes[..n]), Err(Error::Model(_))),
            "an engine save cut at {n} of {} bytes",
            bytes.len()
        );
    }
    let game = saved_game();
    for n in lengths(game.len()) {
        assert!(Session::load(&baseline(), &game[..n]).is_err(), "a saved game cut at {n} of {} bytes", game.len());
    }
}

#[test]
fn a_bit_turned_anywhere_in_a_save_is_refused() {
    // Before, a bit turned in a parameter's value (which the state hash does not cover), or in
    // a saved game's history, latest values or mods, loaded without a word.
    let (model, bytes) = engine_save();
    for at in (0..bytes.len()).step_by(31) {
        let mut turned = bytes.clone();
        turned[at] ^= 0x10;
        assert!(Simulation::resume(Arc::clone(&model), &turned).is_err(), "engine save, byte {at}");
    }
    let game = saved_game();
    for at in (0..game.len()).step_by(61) {
        let mut turned = game.clone();
        turned[at] ^= 0x10;
        assert!(Session::load(&baseline(), &turned).is_err(), "saved game, byte {at}");
    }
}

#[test]
fn a_save_from_a_newer_version_is_refused_in_words() {
    let (model, mut bytes) = engine_save();
    bytes[8..12].copy_from_slice(&3u32.to_le_bytes());
    let Err(e) = Simulation::resume(Arc::clone(&model), &bytes) else { panic!("a newer engine save loaded") };
    assert!(e.message().contains("newer version"), "{e}");
    let mut game = saved_game();
    game[8..12].copy_from_slice(&10u32.to_le_bytes());
    let Err(e) = Session::load(&baseline(), &sealed(game)) else { panic!("a newer saved game loaded") };
    assert!(e.message().contains("made by a newer version of the game (version 10"), "{e}");
}

/// The offset of the first per-record value's count in an engine save (save.rs's layout).
fn first_column_count(bytes: &[u8]) -> usize {
    let u = |at: usize, n: usize| bytes[at..at + n].iter().rev().fold(0u64, |v, b| v << 8 | *b as u64) as usize;
    let mut at = 12;
    at += 2 + u(at, 2) + 32 + 8 + 8 + 32;
    let params = u(at, 4);
    at += 4;
    for _ in 0..params {
        at += 2 + u(at, 2);
        let tag = bytes[at];
        at += 1;
        at += match tag {
            0 | 1 => 8,
            2 => 1,
            _ => 8 + u(at, 8) * if tag == 5 { 1 } else { 8 },
        };
    }
    let values = u(at, 4);
    at += 4;
    for _ in 0..values {
        at += 2 + u(at, 2);
        let (tag, shape) = (bytes[at], bytes[at + 1]);
        at += 2;
        if shape == 1 {
            return at;
        }
        at += 8 + u(at, 8) * if tag == 2 { 1 } else { 8 };
    }
    panic!("no per-record value in the save")
}

#[test]
fn a_huge_count_in_a_save_does_not_allocate() {
    // Each is refused before anything is allocated for it: a test that allocated 2^60 values
    // would abort here, not fail.
    let (model, bytes) = engine_save();
    let at = first_column_count(&bytes);
    for huge in [u64::MAX, 1 << 60, 1 << 40, (bytes.len() as u64) / 8 + 1] {
        let mut big = bytes.clone();
        big[at..at + 8].copy_from_slice(&huge.to_le_bytes());
        let big = sealed(big);
        assert!(matches!(Simulation::resume(Arc::clone(&model), &big), Err(Error::Model(_))), "count {huge}");
    }
    // A saved game's history: the step count is the u32 after the history's names. Making
    // every u32 of the file huge in turn reaches it, and every other count, without a map.
    let game = saved_game();
    for at in (12..game.len() - 36).step_by(4) {
        let mut big = game.clone();
        big[at..at + 4].copy_from_slice(&u32::MAX.to_le_bytes());
        let _ = Session::load(&baseline(), &sealed(big));
    }
}

/// A copy of the toy model and its scenario in a folder of its own, with `change` made to
/// one of its files.
fn toy_with(name: &str, file: &str, change: impl Fn(String) -> String) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("polisim_broken_{name}_{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    copy_tree(&root().join("models/toy"), &dir.join("toy"));
    let path = dir.join("toy").join(file);
    let text = std::fs::read_to_string(&path).unwrap();
    std::fs::write(&path, change(text)).unwrap();
    dir.join("toy/scenarios/baseline.toml")
}

fn copy_tree(from: &Path, to: &Path) {
    std::fs::create_dir_all(to).unwrap();
    for entry in std::fs::read_dir(from).unwrap().flatten() {
        let path = entry.path();
        if path.is_dir() {
            copy_tree(&path, &to.join(entry.file_name()));
        } else {
            std::fs::copy(&path, to.join(entry.file_name())).unwrap();
        }
    }
}

fn refusal(scenario: &Path) -> String {
    let outcome = Session::open(scenario).map(|_| ());
    let _ = std::fs::remove_dir_all(scenario.parent().unwrap().parent().unwrap().parent().unwrap());
    match outcome {
        Err(e) => e.to_string(),
        Ok(()) => panic!("{} was not refused", scenario.display()),
    }
}

#[test]
fn a_model_cannot_name_a_file_outside_its_folder() {
    // Before, the game read the file and showed its first line in the error.
    for (file, from, to) in [
        ("model.toml", "files = [\"economy.toml\"]", "files = [\"../../../../../../../etc/passwd\"]"),
        ("model.toml", "files = [\"economy.toml\"]", "files = [\"/etc/passwd\"]"),
        ("model.toml", "data = \"data/households.csv\"", "data = \"../../../../../../../etc/passwd\""),
        ("model.toml", "data = \"data/households.csv\"", "data = \"/etc/passwd\""),
    ] {
        let message = refusal(&toy_with("outside", file, |t| t.replace(from, to)));
        assert!(message.contains("is not inside the folder") && !message.contains("root:"), "{to}: {message}");
    }
    let message = refusal(&toy_with("asfile", "scenarios/baseline.toml", |t| {
        t.replace("model = \"..\"", "model = \"../model.toml\"")
    }));
    assert!(message.contains("must be the model's folder"), "{message}");
}

#[test]
fn a_misspelt_key_is_refused_with_its_file() {
    // Before, `arnge` for `range` loaded the account without its range, without a word.
    let message = refusal(&toy_with("misspelt", "model.toml", |t| t.replace("range = [0, inf]", "arnge = [0, inf]")));
    assert!(message.starts_with("model.toml: account hh_money: unknown key \"arnge\""), "{message}");
    let message = refusal(&toy_with("misspelt_param", "economy.toml", |t| {
        t.replacen("label = \"Share of income spent\"", "laebl = \"x\"", 1)
    }));
    assert!(message.contains("economy.toml: param propensity_income: unknown key \"laebl\""), "{message}");
    let message = refusal(&toy_with("emptylabel", "economy.toml", |t| {
        t.replacen("label = \"Share of income spent\"", "label = \"\"", 1)
    }));
    assert!(message.contains("'label' must be text"), "{message}");
}

#[test]
fn a_scenario_says_what_is_wrong_with_it() {
    for (from, to, said) in [
        ("steps = 240", "steps = -5", "steps must be a whole number of months"),
        ("steps = 240", "steps = 240\nstep = 3", "unknown key \"step\""),
        ("preset = \"central\"", "preset = 4", "preset must be the name of a preset"),
        ("[play]", "[comand]\n[play]", "unknown section [comand]"),
        ("[play]", "[[command]]\nstep = 2\nset = { nothing_of_that_name = 1.0 }\n[play]", "the model has no lever"),
        ("[play]", "[[command]]\nstep = 2\nset = { basic_rate = nan }\n[play]", "[[command]] at step 2"),
        ("[play]", "[levers]\nnothing_of_that_name = 1.0\n[play]", "[levers] nothing_of_that_name"),
    ] {
        let message = refusal(&toy_with("scenario", "scenarios/baseline.toml", |t| t.replace(from, to)));
        assert!(message.contains("baseline.toml: ") && message.contains(said), "{to}: {message}");
    }
}

#[test]
fn a_language_is_a_code_never_a_path() {
    let model = load_model(&root().join("models/valmora")).unwrap();
    for code in ["../../../../etc/passwd", "/etc/passwd", "fr/../fr", "fr.toml"] {
        assert!(load_text(&model, code).is_err(), "{code}");
    }
    assert!(load_text(&model, "fr").unwrap().is_some());
}

#[test]
fn a_mod_with_a_misspelt_key_is_refused() {
    let dir = std::env::temp_dir().join(format!("polisim_broken_mod_{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    copy_tree(&root().join("mods/dog_licence"), &dir);
    let manifest = dir.join("mod.toml");
    let text = std::fs::read_to_string(&manifest).unwrap().replace("files =", "fiels =");
    std::fs::write(&manifest, text).unwrap();
    let outcome = polisim_core::load_scenario_with_mods(
        &root().join("models/uk/scenarios/2025.toml"),
        std::slice::from_ref(&dir),
    );
    let _ = std::fs::remove_dir_all(&dir);
    let Err(e) = outcome else { panic!("a mod with no files loaded") };
    assert!(e.message().contains("[mod] has the unknown key \"fiels\""), "{e}");
}
