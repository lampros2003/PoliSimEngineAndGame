//! Stage S29: a scenario's `[play]` held to the shapes the client reads, before the client
//! sees it.
//!
//! The engine does not read `[play]` (docs/spec/05-game-client.md); the client reads it with
//! typed variables, so a value of the wrong kind (a text where it reads a list, a list where it
//! reads a table) stopped its scripts with an error, a term of 10^15 months hung it, and a
//! majority of "many" was read as nought without a word. Here every key the client reads is
//! checked: a value of the wrong kind, or out of its range, is left out (the client then uses
//! its default, as for a key not given), an entry of a list that is not a table is left out of
//! the list, and each is told in a note the player is shown (`mod_notes()`), naming the
//! scenario file and the key. Keys the client does not read are passed on untouched.

use std::path::{Component, Path, PathBuf};

use polisim_core::{RawTable as Toml, RawValue as Value};

/// What a value must be.
enum Shape {
    /// Text.
    Text,
    /// `true` or `false`.
    Flag,
    /// The name of one of the model's values (a leading `-` shows it negated).
    Name,
    /// A whole number from 1 to the bound.
    Count(i64),
    /// A real number (a whole number too) from 0 to 1.
    Share,
    /// `YYYY-MM`.
    Month,
    /// A file from the scenario's folder that stays inside the model's tree.
    File,
    /// One of the plates' tones.
    Tone,
    /// A pictogram, or a plate's table.
    Plate,
    /// A list whose entries are all of a shape.
    List(&'static Shape),
    /// A table with any keys, whose values are all of a shape.
    Map(&'static Shape),
    /// A table whose keys named here are of their shapes; any other key is passed on.
    Table(&'static [(&'static str, Shape)]),
}

use Shape::*;

const TEXTS: Shape = List(&Text);
const NAMES: Shape = List(&Name);
const GROUP: Shape = Table(&[
    ("key", Text),
    ("label", Text),
    ("icon", Text),
    ("row", Text),
    ("share", Text),
    ("family", Text),
    ("estimate", Text),
    ("households", Text),
    ("note", Text),
    ("also", TEXTS),
]);
const HOUSEHOLD: Shape = Table(&[
    ("entity", Text),
    ("support", Text),
    ("net_income", Text),
    ("change", Text),
    ("adults", Text),
    ("children", Text),
    ("region", Text),
    ("type", Text),
    ("account", TEXTS),
]);
const STANCE: Shape =
    Table(&[("row", Name), ("label", Text), ("low", Text), ("high", Text), ("low_group", Text), ("high_group", Text)]);
const SHELF: Shape = Table(&[("row", Name), ("see", Name)]);
const PLACE: Shape = Table(&[("label", Text), ("row", Name), ("share", Name), ("note", Text), ("regions", TEXTS)]);
const POLICY: Shape = Table(&[
    ("key", Text),
    ("label", Text),
    ("icon", Text),
    ("size", Count(3)),
    ("levers", TEXTS),
    ("levels", TEXTS),
    ("line", Text),
    ("unit", Text),
    ("per", Text),
    ("also", TEXTS),
]);
const INDICATOR: Shape =
    Table(&[("row", Text), ("label", Text), ("icon", Text), ("size", Count(3)), ("better", Text), ("also", TEXTS)]);
const AREA: Shape =
    Table(&[("name", Text), ("icon", Text), ("policies", List(&POLICY)), ("indicators", List(&INDICATOR))]);
const WEB: Shape = Table(&[
    ("hide", TEXTS),
    ("groups", List(&GROUP)),
    ("group_drivers", Map(&Text)),
    ("group_driver_labels", Map(&Text)),
    ("household", HOUSEHOLD),
    ("situations", Map(&Text)),
    ("also", Map(&TEXTS)),
    ("approval_good", Share),
    ("approval_bad", Share),
    ("stances", List(&STANCE)),
    ("shelf", List(&SHELF)),
    ("map", File),
    ("places", List(&PLACE)),
    ("areas", List(&AREA)),
    ("balance", Name),
    ("rings", Text),
    ("group_share", Text),
]);
const POLITICS: Shape = Table(&[
    ("intention", Name),
    ("seats", Name),
    ("projected", Name),
    ("governing", Name),
    ("support", Name),
    ("own", Name),
    ("turnout", Name),
    ("election", Name),
    ("months_to_election", Name),
    ("player", Name),
    ("majority", Count(1_000_000)),
    ("issues", Name),
    ("issues_at_election", Name),
    ("issue_measure", Text),
    ("issue_measures", Map(&Text)),
]);
// Stage S33: the pledges offered when a game starts (an empty list offers none).
const PLEDGES: Shape = Table(&[("offered", NAMES), ("choose", Count(8)), ("stake", Share)]);
// Stage S35: the cabinet: the mod that brings it (a folder beside the scenario), and each side
// a minister may lean to, by the model's name, with the group whose pictogram stands for it.
const CABINET: Shape = Table(&[("mod", Text), ("sides", Map(&Text))]);
// Stage S36: the party's base: the mod that brings it (a folder beside the scenario).
const PARTY: Shape = Table(&[("mod", Text)]);
// Stage S38: more questions: the mod that brings them, and for a question whose answer can go
// wrong by chance the words for each outcome ([as hoped, gone wrong]).
const EVENTS: Shape = Table(&[("mod", Text), ("outcomes", Map(&TEXTS))]);
// Stage S39: the opposition: the mod that brings it, and for each subject of a campaign (by the
// key of its pennant, `opposition_<subject>`) the statistic on the board it opens.
const OPPOSITION: Shape = Table(&[("mod", Text), ("see", Map(&Name))]);
const PLATE: Shape = Table(&[("icon", Text), ("tone", Tone), ("beside", TEXTS)]);
const PLAY: Shape = Table(&[
    ("title", Text),
    ("summary", Text),
    // Stage S32: false keeps the scenario off the start screen.
    ("listed", Flag),
    ("country", Text),
    ("currency_symbol", Text),
    ("currency_name", Text),
    ("start", Month),
    // A hundred years of months: the client lays out a term month by month.
    ("term", Count(1200)),
    ("government", Text),
    ("amounts", Text),
    ("labels", Map(&Text)),
    ("headline", NAMES),
    ("give_way", NAMES),
    ("watch", NAMES),
    ("breakdowns", NAMES),
    ("breakdown_all", Name),
    ("breakdown_totals", Map(&Name)),
    ("plates", Map(&Plate)),
    ("politics", POLITICS),
    ("web", WEB),
    ("pledges", PLEDGES),
    ("cabinet", CABINET),
    ("party", PARTY),
    ("events", EVENTS),
    ("opposition", OPPOSITION),
]);

const TONES: [&str; 5] = ["ochre", "blue", "brick", "sage", "ink"];

/// The largest map file read (the UK's is under a megabyte).
const MAP_BYTES: u64 = 64 << 20;

/// Where the files a `[play]` names may be: the scenario's folder, to resolve them from, and
/// the model's folder, which they must stay inside.
pub struct Places<'a> {
    pub scenario_dir: PathBuf,
    pub model_root: PathBuf,
    /// Whether the model has a value of this name.
    pub known: &'a dyn Fn(&str) -> bool,
}

/// Checks `play` (a scenario's `[play]`, as `file` gives it), leaving out what the client could
/// not read and noting each.
pub fn mend(play: &mut Toml, file: &str, places: &Places) -> Vec<String> {
    let mut notes = Vec::new();
    let Table(keys) = &PLAY else { unreachable!() };
    table(play, keys, "", file, places, &mut notes);
    notes
}

fn table(t: &mut Toml, keys: &[(&str, Shape)], path: &str, file: &str, places: &Places, notes: &mut Vec<String>) {
    for (key, shape) in keys {
        let Some(value) = t.get_mut(*key) else { continue };
        let at = if path.is_empty() { key.to_string() } else { format!("{path}.{key}") };
        if let Err(why) = check(value, shape, &at, file, places, notes) {
            notes.push(format!("{file}: [play] {at} {why}; it is left out"));
            t.remove(*key);
        }
    }
}

/// Ok when the value fits its shape (after its own entries have been mended), or why not.
fn check(
    value: &mut Value,
    shape: &Shape,
    at: &str,
    file: &str,
    places: &Places,
    notes: &mut Vec<String>,
) -> Result<(), String> {
    match (shape, value) {
        (Text, Value::String(_)) => Ok(()),
        (Text, _) => Err("must be text in quotes".to_string()),
        (Flag, Value::Boolean(_)) => Ok(()),
        (Flag, _) => Err("must be true or false".to_string()),
        (Name, Value::String(s)) if (places.known)(s.strip_prefix('-').unwrap_or(s)) => Ok(()),
        (Name, Value::String(s)) => Err(format!("names {s:?}, which the model does not have")),
        (Name, _) => Err("must be the name of one of the model's values, in quotes".to_string()),
        (Count(most), Value::Integer(n)) if (1..=*most).contains(n) => Ok(()),
        (Count(most), _) => Err(format!("must be a whole number from 1 to {most}")),
        (Share, Value::Float(x)) if (0.0..=1.0).contains(x) => Ok(()),
        (Share, Value::Integer(n)) if (0..=1).contains(n) => Ok(()),
        (Share, _) => Err("must be a number from 0 to 1".to_string()),
        (Month, Value::String(s)) if month(s) => Ok(()),
        (Month, _) => Err("must be a month written YYYY-MM, as \"2025-01\"".to_string()),
        (File, Value::String(s)) => map_file(s, places),
        (File, _) => Err("must be the path of a file, in quotes".to_string()),
        (Tone, Value::String(s)) if TONES.contains(&s.as_str()) => Ok(()),
        (Tone, _) => Err(format!("must be one of {}", TONES.join(", "))),
        (Plate, Value::String(_)) => Ok(()),
        (Plate, value @ Value::Table(_)) => check(value, &PLATE, at, file, places, notes),
        (Plate, _) => Err("must be a pictogram's name or a table { icon, tone, beside }".to_string()),
        (List(entry), Value::Array(items)) => {
            let mut kept = Vec::with_capacity(items.len());
            for (i, mut item) in std::mem::take(items).into_iter().enumerate() {
                let here = format!("{at}[{}]", i + 1);
                match check(&mut item, entry, &here, file, places, notes) {
                    Ok(()) => kept.push(item),
                    Err(why) => notes.push(format!("{file}: [play] {here} {why}; it is left out")),
                }
            }
            *items = kept;
            Ok(())
        }
        (List(_), _) => Err("must be a list [...]".to_string()),
        (Map(entry), Value::Table(t)) => {
            let keys: Vec<String> = t.keys().cloned().collect();
            for key in keys {
                let here = format!("{at}.{key}");
                if let Err(why) = check(t.get_mut(&key).expect("a key"), entry, &here, file, places, notes) {
                    notes.push(format!("{file}: [play] {here} {why}; it is left out"));
                    t.remove(&key);
                }
            }
            Ok(())
        }
        (Map(_), _) => Err("must be a table {...}".to_string()),
        (Table(keys), Value::Table(t)) => {
            table(t, keys, at, file, places, notes);
            Ok(())
        }
        (Table(_), _) => Err("must be a table {...}".to_string()),
    }
}

/// Whether `name` is one of the model's values, or a total of one (`hh_money.total`).
pub fn known(model: &polisim_core::Model, name: &str) -> bool {
    model.sym(name).is_some() || name.split_once('.').is_some_and(|(value, _)| model.sym(value).is_some())
}

fn month(text: &str) -> bool {
    let Some((year, month)) = text.split_once('-') else { return false };
    year.len() == 4
        && year.chars().all(|c| c.is_ascii_digit())
        && month.len() == 2
        && month.parse::<u32>().is_ok_and(|m| (1..=12).contains(&m))
}

/// A map is a file named from the scenario's folder, which must stay inside the model's tree,
/// exist, be of a sensible size and be text that starts as JSON does.
fn map_file(name: &str, places: &Places) -> Result<(), String> {
    let relative = Path::new(name);
    if name.is_empty() || relative.is_absolute() || name.starts_with(['/', '\\']) || name.contains(':') {
        return Err("must be a path from the scenario's folder".to_string());
    }
    // Resolved by its words first ("a/../b"), then on the disc, so that a link cannot carry it
    // out of the model's folder either.
    let Ok(mut resolved) = places.scenario_dir.canonicalize() else {
        return Err(format!("names {name}, which is not there"));
    };
    for part in name.split(['/', '\\']) {
        match Path::new(part).components().next() {
            None | Some(Component::CurDir) => {}
            Some(Component::ParentDir) => {
                resolved.pop();
            }
            Some(_) => resolved.push(part),
        }
    }
    let inside = |p: &Path| p.canonicalize().ok();
    let Some(root) = inside(&places.model_root) else {
        return Err(format!("names {name}, which is not there"));
    };
    // Stage S29: by its words alone the path must stay inside the model's folder, whether or
    // not such a file is there: so the note says "outside" on every system (on Windows no
    // "/etc/passwd" exists, and the note had said "not there").
    if !resolved.starts_with(&root) {
        return Err(format!("names {name}, which is outside the model's folder"));
    }
    let Some(file) = inside(&resolved) else {
        return Err(format!("names {name}, which is not there"));
    };
    if !file.starts_with(&root) {
        return Err(format!("names {name}, which is outside the model's folder"));
    }
    let size = std::fs::metadata(&file).map(|m| m.len()).unwrap_or(0);
    if !file.is_file() || size == 0 || size > MAP_BYTES {
        return Err(format!("names {name}, which is not a map file"));
    }
    let head = std::fs::read(&file).map_err(|e| format!("names {name}, which cannot be read: {e}"))?;
    match std::str::from_utf8(&head) {
        Ok(text) if text.trim_start().starts_with('{') && text.trim_end().ends_with('}') => Ok(()),
        _ => Err(format!("names {name}, which is not GeoJSON")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn places() -> Places<'static> {
        let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../models/uk");
        Places { scenario_dir: root.join("scenarios"), model_root: root, known: &|name| name != "nothing_of_that_name" }
    }

    fn uk() -> Toml {
        polisim_core::scenario_play(&places().scenario_dir.join("2025.toml")).unwrap()
    }

    #[test]
    fn the_shipped_scenarios_pass_unchanged() {
        for model in ["uk", "valmora", "toy"] {
            let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../models").join(model);
            for entry in std::fs::read_dir(root.join("scenarios")).unwrap().flatten() {
                let mut play = polisim_core::scenario_play(&entry.path()).unwrap();
                let before = play.clone();
                let model = polisim_core::load_scenario(&entry.path()).unwrap().model;
                let known = |name: &str| known(&model, name);
                let places = Places { scenario_dir: root.join("scenarios"), model_root: root.clone(), known: &known };
                let notes = mend(&mut play, "x.toml", &places);
                assert_eq!(notes, Vec::<String>::new(), "{}", entry.path().display());
                assert_eq!(play, before);
            }
        }
    }

    #[test]
    fn values_of_the_wrong_kind_are_left_out_with_a_note() {
        let mut play = uk();
        play.insert("headline".into(), Value::String("gdp".into()));
        play.insert("term".into(), Value::Integer(1_000_000_000_000_000));
        play.insert("start".into(), Value::String("garbage".into()));
        let politics = play.get_mut("politics").unwrap().as_table_mut().unwrap();
        politics.insert("majority".into(), Value::String("many".into()));
        let web = play.get_mut("web").unwrap().as_table_mut().unwrap();
        web.insert("stances".into(), Value::Table(Toml::new()));
        web.get_mut("areas").unwrap().as_array_mut().unwrap().push(Value::String("x".into()));
        let areas = web["areas"].as_array().unwrap().len();
        let notes = mend(&mut play, "2025.toml", &places());
        for key in ["headline", "term", "start"] {
            assert!(!play.contains_key(key), "{key}");
        }
        assert!(!play["politics"].as_table().unwrap().contains_key("majority"));
        assert!(!play["web"].as_table().unwrap().contains_key("stances"));
        assert_eq!(play["web"]["areas"].as_array().unwrap().len(), areas - 1, "the entry that is not a table");
        assert_eq!(notes.len(), 6, "{notes:?}");
        assert!(notes.iter().all(|n| n.starts_with("2025.toml: [play] ")), "{notes:?}");
        assert!(notes.iter().any(|n| n.contains("web.areas[") && n.contains("must be a table")), "{notes:?}");
    }

    #[test]
    fn listed_is_true_or_false() {
        let mut play = uk();
        play.insert("listed".into(), Value::Boolean(false));
        assert_eq!(mend(&mut play, "2025.toml", &places()), Vec::<String>::new());
        play.insert("listed".into(), Value::String("no".into()));
        let notes = mend(&mut play, "2025.toml", &places());
        assert!(!play.contains_key("listed"));
        assert!(notes.len() == 1 && notes[0].contains("listed must be true or false"), "{notes:?}");
    }

    #[test]
    fn a_name_the_model_does_not_have_is_left_out() {
        let mut play = uk();
        play.get_mut("watch").unwrap().as_array_mut().unwrap().push(Value::String("nothing_of_that_name".into()));
        let watched = play["watch"].as_array().unwrap().len();
        let politics = play.get_mut("politics").unwrap().as_table_mut().unwrap();
        politics.insert("seats".into(), Value::String("nothing_of_that_name".into()));
        let notes = mend(&mut play, "2025.toml", &places());
        assert_eq!(play["watch"].as_array().unwrap().len(), watched - 1);
        assert!(!play["politics"].as_table().unwrap().contains_key("seats"));
        assert_eq!(notes.len(), 2, "{notes:?}");
        assert!(
            notes.iter().all(|n| n.contains("\"nothing_of_that_name\", which the model does not have")),
            "{notes:?}"
        );
    }

    #[test]
    fn a_map_outside_the_model_or_not_a_map_is_left_out() {
        for (map, why) in [
            ("../../../../../../../../etc/passwd", "outside"),
            ("/etc/passwd", "path from"),
            ("../map/nowhere.geojson", "not there"),
            ("../model.toml", "not GeoJSON"),
            ("../map", "not a map file"),
        ] {
            let mut play = uk();
            play.get_mut("web").unwrap().as_table_mut().unwrap().insert("map".into(), Value::String(map.into()));
            let notes = mend(&mut play, "2025.toml", &places());
            assert!(!play["web"].as_table().unwrap().contains_key("map"), "{map}");
            assert!(notes.len() == 1 && notes[0].contains(why), "{map}: {notes:?}");
        }
    }
}
