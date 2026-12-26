//! Stage S98: a lever that follows a value of the model (docs/spec/06-model-format-1.md, "Levers
//! that follow a value"): it moves by the timetable until the player sets it, and a save, a fork
//! and a look ahead keep it.

use crate::common::{Folder, model_of};

use std::sync::Arc;

use polisim_core::{RunConfig, Session, Simulation, Val};
use toml::Value;

/// An age that rises by a timetable from the fourth month to the eighth. A setting stops it, and a
/// bill that lowers the age stops it too.
const MODEL: &str = r#"
[model]
id = "follows"
format = 1
currency = "GBP"
minor_units = 100
step = "month"
phases = ["one"]

[state.month]
type = "int"
unit = "1"
phase = "one"
initial = 0
next = "month + 1"

[table.timetable]
kind = "curve"
x_unit = "1"
unit = "1"
points = [{ x = 3.0, y = 65.0 }, { x = 7.0, y = 66.0 }]

[lever.age]
type = "real"
unit = "1"
default = 65.0
range = [60.0, 65.75]
follows = "age_due"

[lever.rises]
type = "int"
unit = "1"
default = 1
range = [0, 1]
follows = "rises_on"

[state.rises_on]
type = "int"
unit = "1"
phase = "one"
initial = 1
next = "select(rises == 1 and age >= age_due, 1, 0)"

[state.age_due]
type = "real"
unit = "1"
phase = "one"
initial = 65.0
next = "select(rises == 1 and age >= age_due, max(age, curve(month + 1.0, timetable)), age)"
"#;

fn ages(sim: &mut Simulation, months: usize) -> Vec<f64> {
    (0..months)
        .map(|_| {
            sim.step().unwrap();
            let Some(Val::F(age)) = sim.scalar("age") else { panic!("no age") };
            age
        })
        .collect()
}

fn run(commands: &[(u64, &str, Value)]) -> Simulation {
    let model = Arc::new(model_of(&[("model.toml", MODEL)]).unwrap());
    let commands = commands.iter().map(|(at, lever, v)| (*at, lever.to_string(), v.clone())).collect();
    Simulation::new(model, RunConfig { commands, ..RunConfig::default() }).unwrap()
}

#[test]
fn it_moves_by_the_timetable_no_further_than_its_range() {
    assert_eq!(ages(&mut run(&[]), 9), [65.0, 65.0, 65.0, 65.25, 65.5, 65.75, 65.75, 65.75, 65.75]);
}

#[test]
fn what_the_player_sets_stands() {
    let stopped = [(4, "rises", Value::Integer(0))];
    assert_eq!(ages(&mut run(&stopped), 7), [65.0, 65.0, 65.0, 65.25, 65.25, 65.25, 65.25]);
    let lowered = [(5, "age", Value::Float(64.0))];
    let mut sim = run(&lowered);
    assert_eq!(ages(&mut sim, 7), [65.0, 65.0, 65.0, 65.25, 65.5, 64.0, 64.0]);
    assert_eq!(sim.scalar("rises"), Some(Val::I(0)));
    let faster = [(1, "age", Value::Float(65.5))];
    assert_eq!(ages(&mut run(&faster), 6), [65.0, 65.5, 65.5, 65.5, 65.5, 65.75]);
}

#[test]
fn a_save_and_a_fork_keep_following() {
    let commands = [(4, "rises", Value::Integer(0)), (6, "rises", Value::Integer(1))];
    let mut straight = run(&commands);
    let whole = ages(&mut straight, 9);
    for at in 0..9 {
        let mut first = run(&commands);
        ages(&mut first, at);
        let mut loaded = Simulation::resume(Arc::new(first.model().clone()), &first.save()).unwrap();
        let mut fork = first.fork();
        loaded.set_commands(first.commands());
        assert_eq!(ages(&mut loaded, 9 - at), whole[at..], "saved at {at}");
        assert_eq!(ages(&mut fork, 9 - at), whole[at..], "forked at {at}");
        assert_eq!(ages(&mut first, 9 - at), whole[at..], "the game itself at {at}");
        assert_eq!(loaded.state_hash(), straight.state_hash());
        assert_eq!(fork.state_hash(), straight.state_hash());
    }
}

#[test]
fn a_look_ahead_is_what_playing_gives() {
    let scenario = "[scenario]\nmodel = \"..\"\nsteps = 12\nseed = 1\n";
    let folder = Folder::with(&[("model.toml", MODEL)]);
    std::fs::create_dir(folder.join("scenarios")).unwrap();
    std::fs::write(folder.join("scenarios/s.toml"), scenario).unwrap();
    for (lever, value) in [("rises", Value::Integer(0)), ("age", Value::Float(64.0)), ("age", Value::Float(65.5))] {
        let mut session = Session::open(&folder.join("scenarios/s.toml")).unwrap();
        for _ in 0..4 {
            session.step().unwrap();
        }
        let ahead = session.forecast(&[(lever.to_string(), value.clone())], 4).unwrap();
        let mut as_is = Session::load(&folder.join("scenarios/s.toml"), &session.save()).unwrap();
        session.set_lever(lever, value).unwrap();
        for _ in 0..4 {
            session.step().unwrap();
            as_is.step().unwrap();
        }
        assert_eq!(ahead.changed.hash, *session.history().hashes.last().unwrap(), "{lever}");
        assert_eq!(ahead.as_is.hash, *as_is.history().hashes.last().unwrap(), "{lever}");
    }
}

#[test]
fn it_must_name_a_value_of_its_kind() {
    for wrong in ["nothing", "rises_on", "timetable", "rises"] {
        let model = MODEL.replacen("follows = \"age_due\"", &format!("follows = \"{wrong}\""), 1);
        assert!(model_of(&[("model.toml", &model)]).is_err(), "{wrong}");
    }
}
