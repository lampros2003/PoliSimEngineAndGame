//! Stage S23: a scenario takes another scenario's `[play]` with `[play] from` and lays its own
//! entries over it.

use std::path::{Path, PathBuf};

use polisim_core::{RawValue, load_scenario, scenario_play};

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}

/// A folder of scenario files on the toy model, each `(file name, its [play] lines)`.
fn folder(name: &str, files: &[(&str, &str)]) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("polisim-play-{}-{name}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    let model = root().join("models/toy").canonicalize().unwrap();
    for (file, play) in files {
        let text = format!(
            "[scenario]\nmodel = {:?}\nseed = 1\nsteps = 2\npreset = \"central\"\n\n{play}\n",
            model.to_string_lossy()
        );
        std::fs::write(dir.join(file), text).unwrap();
    }
    dir
}

fn error_of(path: &Path) -> String {
    load_scenario(path).err().map(|e| e.to_string()).unwrap_or_default()
}

#[test]
fn the_uk_test_scenarios_take_the_2025_board() {
    let board = load_scenario(&root().join("models/uk/scenarios/2025.toml")).unwrap().play;
    for name in ["hung_parliament", "early_election", "coalition_bill"] {
        let scenario = load_scenario(&root().join(format!("models/uk/scenarios/{name}.toml"))).unwrap();
        assert_eq!(scenario.play, board, "{name} has the 2025 scenario's [play] whole");
        assert!(!scenario.play.contains_key("from"), "{name}: `from` is not passed on");
        assert_eq!(scenario.play["labels"]["gdp"].as_str(), Some("GDP"), "{name}");
        // What makes each a test is its own: the election in its seventh month.
        assert!(scenario.params.iter().any(|(k, v)| k == "parliament_months" && v.as_integer() == Some(7)), "{name}");
        assert_eq!(scenario.steps, 3, "{name}");
    }
}

#[test]
fn a_scenario_lays_its_own_entries_over_the_one_it_takes() {
    let dir = folder(
        "merge",
        &[
            (
                "base.toml",
                "[play]\ncountry = \"Toyland\"\nterm = 60\nwatch = [\"gdp\", \"unemployment_rate\"]\n\
                 [play.politics]\nmajority = 326\nseats = \"seats\"\n\
                 [play.web]\nmap = \"../map/regions.geojson\"\n[[play.web.areas]]\nname = \"Economy\"\n[[play.web.areas]]\nname = \"Tax\"\n",
            ),
            (
                "test.toml",
                "[play]\nfrom = \"base.toml\"\nterm = 7\nwatch = [\"gdp\"]\n[play.politics]\nmajority = 300\n\
                 [[play.web.areas]]\nname = \"Only\"\n",
            ),
        ],
    );
    let scenario = load_scenario(&dir.join("test.toml")).unwrap();
    let play = &scenario.play;
    assert!(!play.contains_key("from"));
    assert_eq!(play["country"].as_str(), Some("Toyland"), "taken");
    assert_eq!(play["term"].as_integer(), Some(7), "its own value wins");
    assert_eq!(play["politics"]["majority"].as_integer(), Some(300), "a table merged key by key");
    assert_eq!(play["politics"]["seats"].as_str(), Some("seats"), "the rest of the table taken");
    assert_eq!(play["web"]["map"].as_str(), Some("../map/regions.geojson"), "a path from the same folder");
    let areas = play["web"]["areas"].as_array().unwrap();
    assert_eq!(areas.len(), 1, "an array replaced whole");
    assert_eq!(areas[0]["name"].as_str(), Some("Only"));
    assert_eq!(scenario.watch, ["gdp"], "the watch columns from the merged table");
    assert_eq!(&scenario_play(&dir.join("test.toml")).unwrap(), play, "as a client listing scenarios reads it");
    // Without `from`, a scenario's [play] is as written; without [play], empty.
    let plain = load_scenario(&dir.join("base.toml")).unwrap();
    assert_eq!(plain.play["term"].as_integer(), Some(60));
    assert!(matches!(plain.play.get("watch"), Some(RawValue::Array(a)) if a.len() == 2));
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn a_chain_a_loop_or_a_missing_file_is_refused() {
    let dir = folder(
        "refused",
        &[
            ("base.toml", "[play]\ncountry = \"Toyland\"\n"),
            ("middle.toml", "[play]\nfrom = \"base.toml\"\n"),
            ("chain.toml", "[play]\nfrom = \"middle.toml\"\n"),
            ("itself.toml", "[play]\nfrom = \"itself.toml\"\n"),
            ("a.toml", "[play]\nfrom = \"b.toml\"\n"),
            ("b.toml", "[play]\nfrom = \"a.toml\"\n"),
            ("missing.toml", "[play]\nfrom = \"nowhere.toml\"\n"),
            ("bare.toml", "[play]\nfrom = \"none.toml\"\n"),
            ("none.toml", ""),
            ("elsewhere.toml", "[play]\nfrom = \"../scenarios/base.toml\"\n"),
            ("number.toml", "[play]\nfrom = 2025\n"),
        ],
    );
    let refused = [
        ("chain.toml", "middle.toml takes its own [play] from another file"),
        ("itself.toml", "names the scenario itself"),
        ("a.toml", "b.toml takes its own [play] from another file"),
        ("missing.toml", "cannot read nowhere.toml"),
        ("bare.toml", "none.toml has no [play] table"),
        ("elsewhere.toml", "must be the file name of a scenario in the same folder"),
        ("number.toml", "must be the file name of a scenario in the same folder"),
    ];
    for (file, said) in refused {
        let error = error_of(&dir.join(file));
        assert!(error.contains("[play] from") && error.contains(said), "{file}: {error}");
        assert!(scenario_play(&dir.join(file)).is_err(), "{file}");
    }
    assert_eq!(load_scenario(&dir.join("middle.toml")).unwrap().play["country"].as_str(), Some("Toyland"));
    let _ = std::fs::remove_dir_all(&dir);
}
