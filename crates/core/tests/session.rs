//! A game session must run exactly like a scripted run with the same lever changes, and
//! a saved game must continue exactly, charts included.

mod common;
use common::{Folder, copy_tree, edit, root};

use std::path::PathBuf;
use std::sync::Arc;

use polisim_core::model::Kind;
use polisim_core::{Catalogue, Session, Simulation, Val, load_scenario};
use toml::Value;

fn baseline() -> PathBuf {
    root().join("models/toy/scenarios/baseline.toml")
}

fn play(session: &mut Session, steps: u64) {
    for _ in 0..steps {
        let at = session.steps_done();
        if at == 6 {
            session.set_lever("basic_rate", Value::Float(0.25)).unwrap();
            session.set_lever("vat_rate", Value::Float(0.22)).unwrap();
            session.cancel_lever("vat_rate");
        }
        if at == 15 {
            session.set_lever("gov_purchases", Value::Integer(1_550_000_000)).unwrap();
        }
        session.step().unwrap();
    }
}

#[test]
fn interactive_changes_equal_scripted_commands() {
    let mut session = Session::open(&baseline()).unwrap();
    play(&mut session, 30);

    let mut scenario = load_scenario(&baseline()).unwrap();
    scenario.commands.push((6, "basic_rate".to_string(), Value::Float(0.25)));
    scenario.commands.push((15, "gov_purchases".to_string(), Value::Integer(1_550_000_000)));
    let mut scripted = Simulation::new(Arc::new(scenario.model.clone()), scenario.config()).unwrap();
    let hashes: Vec<[u8; 32]> = (0..30).map(|_| scripted.step().unwrap().hash).collect();
    assert_eq!(session.history().hashes, hashes);

    let changes = session.changes();
    assert_eq!(changes.len(), 2);
    assert_eq!((changes[0].step, changes[0].lever.as_str(), changes[0].value), (6, "basic_rate", Val::F(0.25)));
    assert_eq!(changes[1].lever, "gov_purchases");
    assert_eq!(session.latest("gov_purchases"), Some(Val::I(155_000_000_000)));
}

#[test]
fn pending_changes_and_refusals() {
    let mut session = Session::open(&baseline()).unwrap();
    session.step().unwrap();
    assert!(session.pending().is_empty());
    session.set_lever("basic_rate", Value::Float(0.3)).unwrap();
    session.set_lever("basic_rate", Value::Float(0.31)).unwrap();
    assert_eq!(session.pending(), vec![("basic_rate".to_string(), Val::F(0.31))]);
    assert!(session.set_lever("vat_rate", Value::Float(1.5)).is_err(), "outside the declared range");
    assert!(session.set_lever("gdp", Value::Integer(1)).is_err(), "not a lever");
    assert_eq!(session.latest("basic_rate"), Some(Val::F(0.2)));
    session.step().unwrap();
    assert!(session.pending().is_empty());
    assert_eq!(session.latest("basic_rate"), Some(Val::F(0.31)));
    assert_eq!(session.previous("basic_rate"), Some(Val::F(0.2)));
}

#[test]
fn history_and_explanations() {
    let mut session = Session::open(&baseline()).unwrap();
    play(&mut session, 12);
    let gdp = session.history().series("gdp").unwrap();
    assert_eq!(gdp.len(), 12);
    assert_eq!(Some(Val::I(gdp[11] as i64)), session.latest("gdp"));
    let why = session.explain("gov_balance").unwrap();
    assert_eq!(why.step, 11);
}

#[test]
fn saved_game_continues_exactly() {
    let mut straight = Session::open(&baseline()).unwrap();
    play(&mut straight, 40);

    let mut first = Session::open(&baseline()).unwrap();
    play(&mut first, 10);
    first.set_lever("higher_rate", Value::Float(0.45)).unwrap(); // pending at the moment of saving
    let bytes = first.save();
    let mut second = Session::load(&baseline(), &bytes).unwrap();
    assert_eq!(second.save(), bytes, "loading then saving gives the same file");
    assert_eq!(second.pending(), vec![("higher_rate".to_string(), Val::F(0.45))]);
    second.cancel_lever("higher_rate");
    // The rest of the game, with the same interactive changes.
    for _ in 10..40 {
        let at = second.steps_done();
        if at == 15 {
            second.set_lever("gov_purchases", Value::Integer(1_550_000_000)).unwrap();
        }
        second.step().unwrap();
    }
    assert_eq!(second.history().hashes, straight.history().hashes);
    assert_eq!(second.history().series("gdp"), straight.history().series("gdp"));
    assert_eq!(second.changes(), straight.changes());
    assert!(Session::load(&baseline(), &bytes[..bytes.len() - 3]).is_err());
}

/// Stage S32: a game opened with a seed of its own draws other chances from the first
/// month; without one it is the scenario's run; and its save keeps the seed, so the loaded
/// game goes on month for month as the game it was saved from.
#[test]
fn a_seed_of_its_own_gives_another_game_and_its_save_keeps_it() {
    let mut scenario_seed = Session::open(&baseline()).unwrap();
    let mut same = Session::open_seeded(&baseline(), &[], None).unwrap();
    let mut other = Session::open_seeded(&baseline(), &[], Some(987_654_321)).unwrap();
    play(&mut scenario_seed, 12);
    play(&mut same, 12);
    play(&mut other, 12);
    assert_eq!(same.history().hashes, scenario_seed.history().hashes);
    assert_ne!(other.history().hashes[0], scenario_seed.history().hashes[0], "another seed, another first month");

    let bytes = other.save();
    let mut loaded = Session::load(&baseline(), &bytes).unwrap();
    assert_eq!(loaded.scenario().seed, 987_654_321);
    for _ in 12..30 {
        other.step().unwrap();
        loaded.step().unwrap();
    }
    assert_eq!(loaded.history().hashes, other.history().hashes);
    assert_eq!(loaded.history().series("gdp"), other.history().series("gdp"));
}

/// A saved game as the versions before 10 laid it out, given as version `version`: the run a month
/// before stands after the effects table, `tail` bytes before the end, not after the run. With it,
/// where that part (its flag, its length and the run) begins.
fn laid_out_as_before(bytes: &[u8], version: u32, tail: usize) -> (Vec<u8>, usize) {
    let length = |at: usize| u64::from_le_bytes(bytes[at..at + 8].try_into().unwrap()) as usize;
    assert_eq!(bytes[12..16], [0; 4], "no mods");
    let start = 24 + length(16);
    assert_eq!(bytes[start], 1, "the run a month before is in the save");
    let end = start + 9 + length(start + 1);
    let mut older = bytes[..start].to_vec();
    older[8..12].copy_from_slice(&version.to_le_bytes());
    older.extend_from_slice(&bytes[end..bytes.len() - tail]);
    let at = older.len();
    older.extend_from_slice(&bytes[start..end]);
    older.extend_from_slice(&bytes[bytes.len() - tail..]);
    (older, at)
}

/// Stage S21: a loaded game has every per-record result of the month it was saved in (a
/// household's disposable income, which no state keeps), as the game had before the save; a
/// save of an older version still loads, and has them once a month has run.
#[test]
fn a_loaded_game_has_the_last_months_records() {
    let columns = vec!["market_income".to_string(), "disposable_income".to_string()];
    let mut first = Session::open(&baseline()).unwrap();
    play(&mut first, 8);
    first.set_lever("higher_rate", Value::Float(0.45)).unwrap();
    let before = first.records("household", "", 5, &columns).unwrap();
    assert_eq!(before.len(), 5);
    let bytes = first.save();

    let second = Session::load(&baseline(), &bytes).unwrap();
    assert_eq!(second.records("household", "", 5, &columns).unwrap(), before);
    assert_eq!(second.save(), bytes, "loading then saving gives the same file");

    // The same game as version 5 wrote it: no run a month before, at the end of the file.
    let tail = 1 + 8 * first.changes().len() + 32; // the election's flag, the rebels and the checksum
    let (mut older, start) = laid_out_as_before(&bytes, 5, tail);
    older.truncate(start);
    let mut third = Session::load(&baseline(), &older).unwrap();
    assert!(third.records("household", "", 5, &columns).is_err(), "an older save has no month's records");
    third.step().unwrap();
    let mut straight = Session::load(&baseline(), &bytes).unwrap();
    straight.step().unwrap();
    assert_eq!(
        third.records("household", "", 5, &columns).unwrap(),
        straight.records("household", "", 5, &columns).unwrap()
    );
    assert_eq!(third.history().hashes, straight.history().hashes);
}

#[test]
fn catalogue_describes_the_budget() {
    let session = Session::open(&baseline()).unwrap();
    let catalogue: &Catalogue = session.catalogue();
    let government = catalogue.sectors.iter().find(|s| s.name == "government").unwrap();
    assert_eq!(government.inflows, vec!["income_tax", "vat"]);
    assert_eq!(government.outflows, vec!["benefits", "gov_spending"]);
    let tax = catalogue.entry("income_tax").unwrap();
    assert_eq!(tax.row.as_deref(), Some("income_tax.total"));
    assert_eq!(tax.shown_unit, "GBP/month");
    assert_eq!(tax.from.as_deref(), Some("households"));
    let levers: Vec<&str> =
        catalogue.entries.iter().filter(|e| e.kind == Kind::Lever).map(|e| e.name.as_str()).collect();
    assert_eq!(levers.len(), 6);
    assert!(catalogue.entry("gov_purchases").unwrap().money);
}

/// A copy of the mini model with two counters updated at the end of the phase; the second
/// is limited to `limit`, so with 4 the fifth step fails after the first has already moved.
fn counting_model(folder: &std::path::Path, limit: i64) {
    let extra = format!(
        "\n[state.ticks]\ntype = \"int\"\nunit = \"1\"\nphase = \"pay\"\ninitial = 0\nnext = \"ticks + 1\"\n\n\
         [state.counter]\ntype = \"int\"\nunit = \"1\"\nphase = \"pay\"\ninitial = 0\nrange = [0, {limit}]\n\
         next = \"counter + 1\"\n"
    );
    copy_tree(&root().join("models/mini"), folder);
    edit(&folder.join("model.toml"), |model| model + &extra);
}

#[test]
fn a_failed_step_is_undone_and_a_corrected_model_carries_on() {
    let base = Folder::new();
    let (broken, fixed) = (base.join("broken"), base.join("fixed"));
    counting_model(&broken, 4);
    counting_model(&fixed, 1000);

    // The corrected model from the start: what the repaired game must reproduce.
    let mut clean = Session::open(&fixed.join("scenarios/island.toml")).unwrap();
    for _ in 0..10 {
        clean.step().unwrap();
    }

    let mut game = Session::open(&broken.join("scenarios/island.toml")).unwrap();
    for _ in 0..4 {
        game.step().unwrap();
    }
    let error = game.step().unwrap_err().to_string();
    assert!(error.contains("outside its declared range"), "{error}");
    assert_eq!(game.steps_done(), 4);
    // Failing again changes nothing: the state was put back.
    assert!(game.step().is_err());

    // Correct the file in place and reload: the game carries on from the end of month 4.
    std::fs::copy(fixed.join("model.toml"), broken.join("model.toml")).unwrap();
    game.reload().unwrap();
    for _ in 4..10 {
        game.step().unwrap();
    }
    assert_eq!(game.history().hashes, clean.history().hashes);
}

/// Format 1: the session keeps each dimensioned value's cells after a step and the step
/// before, and the catalogue names the dimensions and their members' labels.
#[test]
fn dimensioned_cells_after_each_step() {
    let path = root().join("models/cohort/scenarios/base.toml");
    let mut session = Session::open(&path).unwrap();
    assert!(session.cells("population").is_none(), "no cells before the first step");
    session.step().unwrap();
    let cells = session.cells("population").unwrap().to_vec();
    assert_eq!(cells.len(), 3 * 2 * 101);
    assert!(session.previous_cells("population").is_none());
    let Some(Val::F(total)) = session.latest("total_population") else { panic!("total_population") };
    let summed: f64 = cells.iter().sum();
    assert!((summed - total).abs() <= total * 1e-12, "{summed} against {total}");
    assert!(session.cells("total_population").is_none(), "a national value has no cells");
    assert!(session.cells("mortality").is_none(), "parameters are not kept");
    session.step().unwrap();
    assert_eq!(session.previous_cells("population").unwrap(), cells.as_slice());
    assert_eq!(session.cells("births").unwrap().len(), 3 * 2);

    let saved = Session::load(&path, &session.save()).unwrap();
    assert_eq!(saved.cells("births"), session.cells("births"));
    assert_eq!(saved.previous_cells("population"), session.previous_cells("population"));

    let catalogue = session.catalogue();
    let births = catalogue.entries.iter().find(|e| e.name == "births").unwrap();
    assert_eq!(births.dims, ["region", "sex"]);
    let region = catalogue.dims.iter().find(|d| d.name == "region").unwrap();
    assert_eq!(region.labels.len(), 3);
    let age = catalogue.dims.iter().find(|d| d.name == "age").unwrap();
    assert_eq!((age.labels[0].as_str(), age.labels[100].as_str()), ("0", "100"));
}

/// Stage S6.1: the catalogue lists what each value reads, for the icon web.
#[test]
fn catalogue_lists_each_values_inputs() {
    let session = Session::open(&baseline()).unwrap();
    let catalogue = session.catalogue();
    let entry = |name: &str| catalogue.entries.iter().find(|e| e.name == name).unwrap().clone();
    let gdp = entry("gdp");
    assert!(!gdp.inputs.is_empty(), "gdp reads something");
    for name in gdp.inputs.iter().chain(&gdp.lagged_inputs) {
        assert!(catalogue.entries.iter().any(|e| &e.name == name), "{name} is in the catalogue");
    }
    // A lever reads nothing; an account's inputs are its flows.
    assert!(entry("basic_rate").inputs.is_empty());
    let account = catalogue.entries.iter().find(|e| e.kind == Kind::Account && !e.inputs.is_empty()).unwrap();
    for flow in &account.inputs {
        assert_eq!(entry(flow).kind, Kind::Flow);
    }
}

/// Stage S21: the last month run again from where it stood before it gives the game again
/// exactly; without the month's bills, the bills' lever is as it was and the results differ
/// by what the bills did; a month with no bill gives nothing to run.
#[test]
fn the_last_month_without_its_bills() {
    let mut session = Session::open(&baseline()).unwrap();
    play(&mut session, 6);
    assert!(session.last_month_without_bills().is_none(), "no bill in the sixth month");
    let mut again = session.simulation().before_last_step().unwrap();
    again.advance().unwrap();
    assert_eq!(again.state_hash(), session.simulation().state_hash(), "the month run again is the month");
    play(&mut session, 1); // the seventh month: a basic rate of 25%
    assert_eq!(session.changes().last().map(|c| c.step), Some(6));
    let mut without = session.last_month_without_bills().unwrap();
    assert_eq!(without.steps_done(), 6);
    without.advance().unwrap();
    assert_eq!(without.scalar("basic_rate"), Some(Val::F(0.2)));
    let rows: Vec<(String, Val)> = without.row_names().iter().cloned().zip(without.row_values().unwrap()).collect();
    let tax = |rows: &[(String, Val)]| rows.iter().find(|(n, _)| n == "income_tax_total").map(|(_, v)| *v).unwrap();
    let mut with = session.simulation().before_last_step().unwrap();
    with.advance().unwrap();
    let with_rows: Vec<(String, Val)> = with.row_names().iter().cloned().zip(with.row_values().unwrap()).collect();
    assert_eq!(
        with_rows.iter().map(|(n, v)| (n.clone(), *v)).collect::<Vec<_>>(),
        session.history().names.iter().map(|n| (n.clone(), session.latest(n).unwrap())).collect::<Vec<_>>()
    );
    assert!(matches!((tax(&with_rows), tax(&rows)), (Val::I(a), Val::I(b)) if a > b), "a higher rate raised more");
}

/// Stage S23: a run of several months run again from a copy kept before it, with the same
/// commands, ends exactly where the game is; without the bills that took effect in it, their
/// levers are as they were and the results differ by what they did; a run with no bill
/// gives nothing to run.
#[test]
fn several_months_without_their_bills() {
    let mut session = Session::open(&baseline()).unwrap();
    play(&mut session, 5);
    let before = session.copy_of_run().unwrap();
    let mut again = session.copy_of_run().unwrap();
    play(&mut session, 12); // months 5 to 16: a basic rate of 25% in the seventh, more purchases in the sixteenth
    assert_eq!(session.changes().iter().map(|c| c.step).collect::<Vec<_>>(), [6, 15]);
    again.set_commands(session.simulation().commands());
    for _ in 0..12 {
        again.advance().unwrap();
    }
    assert_eq!(again.state_hash(), session.simulation().state_hash(), "the months run again are the months");
    let mut without = session.months_without_bills(before).unwrap();
    assert_eq!(without.steps_done(), 5);
    for _ in 0..12 {
        without.advance().unwrap();
    }
    assert_eq!(without.scalar("basic_rate"), Some(Val::F(0.2)));
    assert_ne!(without.scalar("gov_purchases"), session.simulation().scalar("gov_purchases"));
    let tax = |run: &Simulation| {
        let rows: Vec<(String, Val)> = run.row_names().iter().cloned().zip(run.row_values().unwrap()).collect();
        rows.into_iter().find(|(n, _)| n == "income_tax_total").map(|(_, v)| v).unwrap()
    };
    assert!(matches!((tax(&again), tax(&without)), (Val::I(a), Val::I(b)) if a > b), "a higher rate raised more");

    let quiet = session.copy_of_run().unwrap();
    play(&mut session, 3);
    assert!(session.months_without_bills(quiet).is_none(), "no bill in these three months");
    let later = session.copy_of_run().unwrap();
    assert!(session.months_without_bills(later).is_none(), "no months since the copy");
}

fn early_election() -> PathBuf {
    root().join("models/uk/scenarios/early_election.toml")
}

/// Stage S23: the UK's months run again with a bill that went to a vote and cost political
/// capital, across an election: with the bill the game again exactly, without it the bill's
/// lever as it was.
#[test]
fn months_across_an_election_without_their_bill() {
    let mut session = Session::open(&early_election()).unwrap();
    session.step().unwrap();
    let before = session.copy_of_run().unwrap();
    let mut again = session.copy_of_run().unwrap();
    session.set_lever("basic_rate", Value::Float(0.21)).unwrap();
    for _ in 0..3 {
        session.step().unwrap();
    }
    let change = &session.changes()[0];
    assert!(change.passed && change.cost.is_some(), "{change:?}");
    assert!(session.last_election().is_some(), "an election in these months");
    again.set_commands(session.simulation().commands());
    for _ in 0..3 {
        again.advance().unwrap();
    }
    assert_eq!(again.state_hash(), session.simulation().state_hash());
    let mut without = session.months_without_bills(before).unwrap();
    for _ in 0..3 {
        without.advance().unwrap();
    }
    assert_eq!(without.scalar("basic_rate"), Some(Val::F(0.2)));
    assert_ne!(without.state_hash(), session.simulation().state_hash());
}

/// Stage S23: the last election is the month the House changed: its seats and who governs
/// after it and before it, kept in a save; a save of version 6 still loads, without it.
#[test]
fn a_save_keeps_the_last_election() {
    let mut session = Session::open(&early_election()).unwrap();
    session.step().unwrap();
    assert!(session.last_election().is_none(), "no election in the first month");
    for _ in 0..3 {
        session.step().unwrap();
    }
    let election = session.last_election().unwrap().clone();
    let held = session.history().series("election_now").unwrap();
    let month = held.iter().position(|v| *v >= 0.5).expect("an election in four months") as u64;
    assert_eq!(election.steps_done, month + 1, "the month it was held in");
    assert_eq!(election.cells.keys().collect::<Vec<_>>(), ["governing", "seats"]);
    let (after, before) = &election.cells["seats"];
    assert_ne!(after, before, "the seats changed at the election");
    assert_eq!(after.as_slice(), session.cells("seats").unwrap(), "and not since");
    assert_eq!(after.iter().sum::<f64>(), 650.0);

    let bytes = session.save();
    let loaded = Session::load(&early_election(), &bytes).unwrap();
    assert_eq!(loaded.last_election(), Some(&election));
    assert_eq!(loaded.save(), bytes, "loading then saving gives the same file");

    // The same game as version 6 wrote it: no election at the end of the file.
    let kept: usize = election.cells.iter().map(|(name, (a, b))| 2 + name.len() + 16 + 8 * (a.len() + b.len())).sum();
    // Stage S29: and without the checksum of version 8 after it.
    let tail = 1 + 8 + 4 + kept + 8 * session.changes().len() + 32;
    let (mut older, _) = laid_out_as_before(&bytes, 6, tail);
    older.truncate(bytes.len() - tail);
    let old = Session::load(&early_election(), &older).unwrap();
    assert!(old.last_election().is_none(), "a version 6 save has no election");
    assert_eq!(old.history().hashes, session.history().hashes);
    assert_eq!(old.changes(), session.changes());
    assert!(Session::load(&early_election(), &bytes[..bytes.len() - 5]).is_err(), "a cut election is refused");
}

/// Stage S33: a game opened with params of its own (the pledges) runs with them, its save keeps
/// them, and a name that is not a param of the model is refused.
#[test]
fn a_game_opened_with_params_runs_with_them_and_keeps_them() {
    let set = [("propensity_income".to_string(), Value::Float(0.85))];
    let mut plain = Session::open(&baseline()).unwrap();
    let mut changed = Session::open_with_params(&baseline(), &[], None, &set).unwrap();
    plain.step().unwrap();
    changed.step().unwrap();
    let wanted = changed.scenario().params.iter().find(|(n, _)| n == "propensity_income").map(|(_, v)| v.clone());
    assert_eq!(wanted, Some(Value::Float(0.85)));
    assert_ne!(changed.history().hashes, plain.history().hashes, "another param, another first month");

    let bytes = changed.save();
    let mut loaded = Session::load(&baseline(), &bytes).unwrap();
    for _ in 1..6 {
        changed.step().unwrap();
        loaded.step().unwrap();
    }
    assert_eq!(loaded.history().hashes, changed.history().hashes);

    let wrong = [("no_such_param".to_string(), Value::Float(1.0))];
    assert!(Session::open_with_params(&baseline(), &[], None, &wrong).is_err());
}

/// Stage S33: parameters set between months hold from the next month on, the save keeps them,
/// and a refusal changes nothing.
#[test]
fn params_set_during_a_game_hold_from_the_next_month_and_are_saved() {
    let mut plain = Session::open(&baseline()).unwrap();
    let mut changed = Session::open(&baseline()).unwrap();
    for _ in 0..6 {
        plain.step().unwrap();
        changed.step().unwrap();
    }
    let wrong =
        [("propensity_income".to_string(), Value::Float(0.85)), ("no_such_param".to_string(), Value::Float(1.0))];
    assert!(changed.set_params(&wrong).is_err());
    changed.step().unwrap();
    plain.step().unwrap();
    assert_eq!(changed.history().hashes, plain.history().hashes, "a refused change changes nothing");

    changed.set_params(&[("propensity_income".to_string(), Value::Float(0.85))]).unwrap();
    changed.step().unwrap();
    plain.step().unwrap();
    let (a, b) = (changed.history().hashes.clone(), plain.history().hashes.clone());
    assert_eq!(a[..7], b[..7], "the months before are as they were");
    assert_ne!(a[7], b[7], "the month after runs with the new value");

    let mut loaded = Session::load(&baseline(), &changed.save()).unwrap();
    for _ in 0..4 {
        changed.step().unwrap();
        loaded.step().unwrap();
    }
    assert_eq!(loaded.history().hashes, changed.history().hashes);
}

/// Stage S35: a parameter set after the last month (a minister chosen for next month) is still
/// set in the loaded game: the month replayed from the run before takes it over.
#[test]
fn a_loaded_game_keeps_a_parameter_set_since_the_last_month() {
    let mut first = Session::open(&baseline()).unwrap();
    play(&mut first, 8);
    first.set_params(&[("propensity_income".to_string(), Value::Float(0.85))]).unwrap();
    let bytes = first.save();
    let mut second = Session::load(&baseline(), &bytes).unwrap();
    assert_eq!(second.save(), bytes, "the parameter is in the loaded game");
    first.step().unwrap();
    second.step().unwrap();
    assert_eq!(second.history().hashes, first.history().hashes);
}

/// Stage S36: with the party's base, a bill that moves away from the party's places loses rebels:
/// the preview shows the vote the month then holds, and a save keeps them (version 9).
#[test]
fn rebels_are_foreseen_counted_and_saved() {
    let uk = root().join("models/uk");
    let scenario = uk.join("scenarios/2025.toml");
    let mods = [uk.join("cabinet"), uk.join("party")];
    let mut session = Session::open_with_params(&scenario, &mods, None, &[]).unwrap();
    session.step().unwrap();
    session.set_lever("corporation_tax_rate", Value::Float(0.20)).unwrap();
    let preview = session.vote_preview("corporation_tax_rate", &Value::Float(0.20)).unwrap();
    assert!(preview.rebels > 0, "{preview:?}");
    session.step().unwrap();
    let change = session.changes().iter().find(|c| c.lever == "corporation_tax_rate").unwrap().clone();
    assert_eq!((change.rebels, change.votes_for, change.passed), (preview.rebels, preview.votes_for, preview.passes));
    // A cut back towards the party's place brings none.
    assert_eq!(session.vote_preview("corporation_tax_rate", &Value::Float(0.25)).unwrap().rebels, 0);

    let bytes = session.save();
    let loaded = Session::load(&scenario, &bytes).unwrap();
    assert_eq!(loaded.changes(), session.changes());
}
