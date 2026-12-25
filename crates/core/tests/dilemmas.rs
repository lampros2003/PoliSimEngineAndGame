//! Stage S9.1: dilemmas. The shared cases in conformance/dilemma_cases.toml, with their
//! recorded outcomes, and what a save holds between steps.

mod common;
use common::{base, check_series, model_of, root};

use std::sync::Arc;

use polisim_core::{Explanation, Model, Num, RunConfig, Simulation, Val};
use toml::Value;

#[test]
fn shared_cases_match_their_recorded_outcomes() {
    check_series("dilemma_cases.toml", 30, "answers");
}

const ADD: &str = "[dilemma.d]\nlabel = \"D\"\ndoc = \"A question\"\nstart = \"count >= 2\"\nagain_after = 12\n\
[[dilemma.d.option]]\nname = \"a\"\nlabel = \"Yes\"\nmonths = 3\neffect = { cost = \"{base} + 1.0\" }\n\
[[dilemma.d.option]]\nname = \"b\"\ndoc = \"No\"";

fn with_the_dilemma() -> Model {
    model_of(&[("model.toml", &format!("{}\n{ADD}\n", base("dilemma_cases.toml")))]).unwrap()
}

#[test]
fn the_model_keeps_each_dilemma() {
    let model = with_the_dilemma();
    assert_eq!(model.dilemmas.len(), 1);
    let d = &model.dilemmas[0];
    assert_eq!((d.name.as_str(), d.label.as_str(), d.doc.as_str(), d.again_after), ("d", "D", "A question", Some(12)));
    let options: Vec<(&str, &str, &str, Option<i64>)> =
        d.options.iter().map(|o| (o.name.as_str(), o.label.as_str(), o.doc.as_str(), o.months)).collect();
    assert_eq!(options, [("a", "Yes", "", Some(3)), ("b", "b", "No", None)]);
    let mut made: Vec<&str> = model
        .symbols
        .iter()
        .filter(|s| s.spec.get("dilemma").and_then(Value::as_str) == Some("d"))
        .map(|s| s.name.as_str())
        .collect();
    made.sort();
    assert_eq!(made, ["cost_before_d", "d", "d_age", "d_answer", "d_choice", "d_months", "d_open"]);
}

#[test]
fn an_answer_is_not_a_starting_value_and_a_save_holds_the_lever_at_zero() {
    let model = Arc::new(with_the_dilemma());
    let config = RunConfig { levers: vec![("d".to_string(), Value::Integer(1))], ..RunConfig::default() };
    assert!(Simulation::new(Arc::clone(&model), config).is_err());

    // Answered in step 2, saved after step 2, resumed: the same run as without the save.
    let answers = vec![(2, "d".to_string(), Value::Integer(1))];
    let mut straight = Simulation::new(Arc::clone(&model), RunConfig::default()).unwrap();
    straight.set_commands(answers.clone());
    let mut hashes = Vec::new();
    for _ in 0..6 {
        straight.step().unwrap();
        hashes.push(straight.state_hash());
    }
    let mut first = Simulation::new(Arc::clone(&model), RunConfig::default()).unwrap();
    first.set_commands(answers);
    for _ in 0..3 {
        first.step().unwrap();
    }
    assert_eq!(first.scalar("d"), Some(Val::I(0)));
    assert_eq!(first.scalar("d_choice"), Some(Val::I(1)));
    // Not open any more: the client is told before the month runs.
    assert!(first.check_lever("d", &Value::Integer(2)).is_err());
    let bytes = first.save();
    let mut resumed = Simulation::resume(Arc::clone(&model), &bytes).unwrap();
    for hash in &hashes[3..] {
        resumed.step().unwrap();
        assert_eq!(resumed.state_hash(), *hash);
    }
    assert_eq!(resumed.scalar("cost"), Some(Val::F(1.0)));
}

#[test]
fn a_session_knows_which_dilemmas_wait_and_their_words_in_french() {
    use polisim_core::Session;
    let mut session = Session::open(&root().join("models/valmora/scenarios/dock_strike.toml")).unwrap();
    let names: Vec<&str> = session.catalogue().dilemmas.iter().map(|d| d.name.as_str()).collect();
    assert_eq!(names, ["dock_strike_walkout"]);
    let lever = session.catalogue().entry("dock_strike_walkout").unwrap();
    assert!(!lever.player, "the dilemma's lever is not for the policy panel");
    assert_eq!(lever.dilemma, "dock_strike_walkout");
    for _ in 0..3 {
        assert!(session.unanswered_dilemmas().is_empty());
        session.step().unwrap();
    }
    assert_eq!(session.unanswered_dilemmas(), ["dock_strike_walkout"]);
    assert!(session.set_lever("dock_strike_walkout", Value::Integer(3)).is_err());
    session.set_lever("dock_strike_walkout", Value::Integer(2)).unwrap();
    assert!(session.unanswered_dilemmas().is_empty());
    session.step().unwrap();
    assert_eq!(session.latest("dock_strike_walkout_choice"), Some(Val::I(2)));
    assert!(session.unanswered_dilemmas().is_empty());

    session.set_language("fr").unwrap();
    let d = &session.catalogue().dilemmas[0];
    assert_eq!(d.label, "Grève des dockers");
    let labels: Vec<&str> = d.options.iter().map(|o| o.label.as_str()).collect();
    assert_eq!(labels, ["Payer les dockers", "Attendre"]);
    assert_eq!(session.catalogue().entry("dock_strike_walkout").unwrap().label, "Grève des dockers");
}

#[test]
fn a_translation_that_leaves_a_dilemma_out_says_so() {
    let scenario = polisim_core::load_scenario(&root().join("models/valmora/scenarios/dock_strike.toml")).unwrap();
    let mut text = polisim_core::load_text(&scenario.model, "fr").unwrap().unwrap();
    assert!(text.missing(&scenario.model).is_empty());
    let words = text.table.get_mut("dilemma").and_then(Value::as_table_mut).unwrap();
    let strike = words.get_mut("dock_strike_walkout").and_then(Value::as_table_mut).unwrap();
    strike.remove("doc");
    strike.get_mut("option").and_then(Value::as_table_mut).unwrap().remove("wait");
    assert_eq!(
        text.missing(&scenario.model),
        [
            "dilemma.dock_strike_walkout.doc",
            "dilemma.dock_strike_walkout.option.wait.label",
            "dilemma.dock_strike_walkout.option.wait.doc"
        ]
    );
}

#[test]
fn an_answer_is_one_cause_of_what_it_moves() {
    // An answer for three months needs both the answer and its age: held back one at a time, each was
    // given the whole effect, and the rest took one of them away again.
    let mut sim = Simulation::new(Arc::new(with_the_dilemma()), RunConfig::default()).unwrap();
    sim.set_tracing(true);
    sim.set_commands(vec![(2, "d".to_string(), Value::Integer(1))]);
    let mut moved = Vec::new();
    for month in 0..8 {
        sim.step().unwrap();
        let Ok(e) = sim.explain("cost") else { continue };
        assert_eq!(e.remainder.as_f64(), 0.0, "month {month}");
        for part in e.parts.iter().filter(|p| p.effect.is_some_and(|n| !n.is_zero())) {
            assert_eq!(part.symbol.as_deref(), Some("d"), "month {month}");
            moved.push(part.effect);
        }
    }
    assert_eq!(moved, [Some(Num::Real(1.0)), Some(Num::Real(-1.0))]); // it begins, and it ends
}

#[test]
fn two_answers_of_one_month_are_both_named() {
    // The second question's answer reads the value the first one left: the first was hidden in "cost_before_e".
    let second = ADD.replace("dilemma.d", "dilemma.e").replace("+ 1.0", "+ 2.0");
    let model = model_of(&[("model.toml", &format!("{}\n{ADD}\n{second}\n", base("dilemma_cases.toml")))]).unwrap();
    let mut sim = Simulation::new(Arc::new(model), RunConfig::default()).unwrap();
    sim.set_tracing(true);
    sim.set_commands(vec![(2, "d".to_string(), Value::Integer(1)), (2, "e".to_string(), Value::Integer(1))]);
    for _ in 0..3 {
        sim.step().unwrap();
    }
    let whole = sim.explain_through_answers("cost").unwrap();
    assert_eq!(moved_by(&whole), [("e", 2.0), ("d", 1.0)]);
    assert_eq!(whole.remainder.as_f64(), 0.0);
}

/// What moved a figure, each input with its effect, largest first.
fn moved_by(whole: &Explanation) -> Vec<(&str, f64)> {
    whole
        .parts
        .iter()
        .filter_map(|p| Some((p.symbol.as_deref()?, p.effect?.as_f64())))
        .filter(|(_, effect)| *effect != 0.0)
        .collect()
}

#[test]
fn a_figure_on_its_way_to_a_value_names_the_answer_that_moved_the_value() {
    // The answer moves `mood_target`; `mood` goes a quarter of the way there each month.
    let answer = ADD.replace("cost =", "mood_target =");
    for (label, named) in [("", "d"), ("label = \"Where the mood is heading\"\n", "mood_target")] {
        let mood = format!(
            "[var.mood_target]\n{label}type = \"real\"\nunit = \"1\"\nphase = \"two\"\nexpr = \"20.0\"\n\n[state.mood]\ntype = \"real\"\nunit = \"1\"\nphase = \"two\"\ninitial = 20.0\nnext = \"mood + (mood_target - mood) / 4.0\"\n"
        );
        let model =
            model_of(&[("model.toml", &format!("{}\n{mood}\n{answer}\n", base("dilemma_cases.toml")))]).unwrap();
        let mut sim = Simulation::new(Arc::new(model), RunConfig::default()).unwrap();
        sim.set_tracing(true);
        sim.set_commands(vec![(2, "d".to_string(), Value::Integer(1))]);
        for _ in 0..3 {
            sim.step().unwrap();
        }
        assert_eq!(moved_by(&sim.explain_through_answers("mood").unwrap()), [(named, 0.25)]);
    }
}
