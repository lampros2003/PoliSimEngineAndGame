//! Stage S28: a question's answers in figures. What the look ahead says each answer to a
//! question open now would do must be exactly what the game does when that answer is given and
//! the months are run. Stage S91: the look does not stop at the next question, which waits
//! unanswered, the same for every answer. Stage S94: exit day waits in a look while a question on
//! Brexit does, and comes where the answers given have settled it.

use crate::common::root;

use std::path::PathBuf;

use polisim_core::{Answers, Outlook, Session, Val};
use toml::Value;

/// The UK from 2025, run until `question` is put (at most two years); the months run.
fn until_asked(question: &str) -> (Session, u64) {
    let mut session = Session::open(&root().join("models/uk/scenarios/2025.toml")).unwrap();
    for month in 0..24 {
        if session.unanswered_dilemmas().iter().any(|d| d == question) {
            return (session, month);
        }
        assert!(
            session.unanswered_dilemmas().is_empty(),
            "another question first: {:?}",
            session.unanswered_dilemmas()
        );
        session.step().unwrap();
    }
    panic!("{question} was never put");
}

/// Every row, every cell and the state hash of a look ahead against the game played.
fn assert_played(outlook: &Outlook, session: &Session, what: &str) {
    assert_eq!(outlook.hash, *session.history().hashes.last().unwrap(), "{what}: the state hash");
    for (name, value) in &outlook.rows {
        assert_eq!(session.latest(name), Some(*value), "{what}: {name}");
    }
    for (name, cells) in &outlook.cells {
        assert_eq!(session.cells(name), Some(cells.as_slice()), "{what}: {name}");
    }
}

/// The games `answers` looks at, played month by month: `new` opens one with the question
/// waiting, one a game for each answer and one with none given; the other questions wait. Every
/// row, cell and hash at the end, and every row of every month. Returns how many others came.
fn played_as_looked(answers: &Answers, question: &str, new: &dyn Fn() -> Session) -> usize {
    let mut games: Vec<Session> = (0..=answers.outlooks.len()).map(|_| new()).collect();
    for (k, game) in games.iter_mut().take(answers.outlooks.len()).enumerate() {
        game.set_lever(question, Value::Integer(k as i64 + 1)).unwrap();
    }
    let mut met = 0;
    for month in 0..answers.months as usize {
        met = met.max(games[0].unanswered_dilemmas().iter().filter(|d| *d != question).count());
        for (game, run) in games.iter_mut().zip(&answers.runs) {
            game.step().unwrap();
            for ((name, _), value) in answers.none.rows.iter().zip(&run[month]) {
                assert_eq!(game.latest(name), Some(*value), "{question}, month {}: {name}", month + 1);
            }
        }
    }
    for (outlook, game) in answers.outlooks.iter().chain([&answers.none]).zip(&games) {
        assert_played(outlook, game, question);
    }
    met
}

#[test]
fn each_answer_to_the_uks_first_question_is_the_game_played_with_it() {
    let (session, opened) = until_asked("pay_claim");
    let answers = session.answers("pay_claim", 24).unwrap();
    assert_eq!(answers.outlooks.len(), 3, "the pay claim has three answers");
    assert_eq!(answers.months, 24);
    assert_eq!(answers.runs.len(), 4, "the answers, and none");
    assert!(answers.runs.iter().all(|run| run.len() == 24));
    // The answers differ, and each from none: the look ahead gave each its own.
    let hashes: std::collections::BTreeSet<_> =
        answers.outlooks.iter().chain([&answers.none]).map(|o| o.hash).collect();
    assert_eq!(hashes.len(), 4);
    let met = played_as_looked(&answers, "pay_claim", &|| until_asked("pay_claim").0);
    assert!(met > 0, "no other question in two years: the test needs one");
    // The game itself is as it was.
    assert_eq!(session.steps_done(), opened);
    assert_eq!(session.unanswered_dilemmas(), vec!["pay_claim".to_string()]);
}

/// Stage S91: a row is read when the answers have done their work on it (`Answers::month_of`).
#[test]
fn a_row_is_read_when_the_answers_have_done_their_work_on_it() {
    let runs = |of: &[&[f64]]| of.iter().map(|run| run.iter().map(|x| vec![Val::F(*x)]).collect()).collect();
    let answers = |of: &[&[f64]]| Answers {
        months: of[0].len() as u64,
        outlooks: vec![Outlook::default(); of.len() - 1],
        none: Outlook::default(),
        runs: runs(of),
    };
    // One that lasts, or grows, is read at the end; one that ends, in its last month.
    assert_eq!(answers(&[&[1.0, 2.0, 3.0, 3.0], &[0.0; 4], &[0.0; 4]]).month_of(0, 4), 4);
    assert_eq!(answers(&[&[5.0, 5.0, 4.8, 1.0], &[0.0; 4], &[0.0; 4]]).month_of(0, 4), 3);
    // What one does for two months is read beside what another does for good, though they stand further apart later.
    assert_eq!(
        answers(&[&[-5.0, -5.0, 0.0, 0.0], &[-3.0, -3.0, -3.0, -3.0], &[0.0, 0.0, 3.0, 3.0], &[0.0; 4]]).month_of(0, 4),
        4
    );
    assert_eq!(
        answers(&[&[-5.0, -5.0, 0.4, 0.4], &[-4.0, -4.1, -4.2, -4.3], &[0.0, 0.0, 0.0, 0.1], &[0.0; 4]]).month_of(0, 4),
        2
    );
    // Alike at first and apart later: read where they are apart.
    assert_eq!(answers(&[&[-5.0, -5.0, -5.0, 0.0], &[-5.0, -5.0, -5.0, -5.0], &[0.0; 4]]).month_of(0, 4), 4);
    // No later than it is asked to be; at the end where no answer moves it, or all move it alike.
    assert_eq!(answers(&[&[1.0, 2.0, 3.0, 3.0], &[0.0; 4], &[0.0; 4]]).month_of(0, 2), 2);
    assert_eq!(answers(&[&[1.0; 4], &[1.0; 4], &[0.0; 4]]).month_of(0, 4), 4);
}

/// The first month in which a true/false row holds in any copy: an election that one answer calls.
#[test]
fn an_election_one_answer_calls_is_the_month_voters_are_read_by() {
    let run = |held: &[bool]| held.iter().map(|b| vec![Val::B(*b)]).collect::<Vec<_>>();
    let none = Outlook { rows: vec![("election_now".to_string(), Val::B(false))], ..Outlook::default() };
    let answers = |runs: Vec<Vec<Vec<Val>>>| Answers { months: 3, outlooks: vec![], none: none.clone(), runs };
    let quiet = run(&[false; 3]);
    let called = answers(vec![quiet.clone(), run(&[false, true, false]), quiet.clone()]);
    assert_eq!(called.first_month_of("election_now"), 2);
    assert_eq!(called.first_month_of("no such row"), 3);
    assert_eq!(answers(vec![quiet.clone(), quiet]).first_month_of("election_now"), 3);
}

#[test]
fn only_an_open_question_has_answers_to_look_at() {
    let session = Session::open(&root().join("models/uk/scenarios/2025.toml")).unwrap();
    let closed = session.answers("pay_claim", 12).unwrap_err().to_string();
    assert!(closed.contains("not open"), "{closed}");
    let unknown = session.answers("basic_rate", 12).unwrap_err().to_string();
    assert!(unknown.contains("not a question"), "{unknown}");
}

/// Stage S39 pass 2: the UK as the game plays it, with the mods its scenario adds (the cabinet,
/// the party and the events), the events' deck at rest, from a seed.
fn uk_in_play(seed: u64) -> Session {
    let uk = root().join("models/uk");
    let mods: Vec<PathBuf> = ["cabinet", "party", "events"].iter().map(|m| uk.join(m)).collect();
    let rest = [("events_pace_first", Value::Float(0.0)), ("events_pace_step", Value::Float(0.0))];
    let rest: Vec<(String, Value)> = rest.into_iter().map(|(n, v)| (n.to_string(), v)).collect();
    Session::open_with_params(&root().join("models/uk/scenarios/2025.toml"), &mods, Some(seed), &rest).unwrap()
}

/// Runs a month, giving the first answer to any question waiting.
fn month(session: &mut Session) {
    for question in session.unanswered_dilemmas() {
        session.set_lever(&question, Value::Integer(1)).unwrap();
    }
    session.step().unwrap();
}

fn number(session: &Session, name: &str) -> f64 {
    match session.latest(name) {
        Some(Val::F(x)) => x,
        Some(Val::I(x)) => x as f64,
        Some(Val::B(b)) => f64::from(u8::from(b)),
        other => panic!("{name}: {other:?}"),
    }
}

fn row(outlook: &Outlook, name: &str) -> f64 {
    match outlook.rows.iter().find(|(n, _)| n == name).map(|(_, v)| *v) {
        Some(Val::F(x)) => x,
        Some(Val::I(x)) => x as f64,
        Some(Val::B(b)) => f64::from(u8::from(b)),
        other => panic!("{name}: {other:?}"),
    }
}

/// Stage S39 pass 2: a look ahead never shows how a roll will fall. Over several seeds a gift
/// taken quietly (a chance it comes out) is looked at: the look ahead never lets it come out, so
/// what the sheet shows for the answer is the game played with it when it is kept quiet, whether
/// or not the roll then fails in play; and where it does fail, the game played shows it (the real
/// draws are the game's own).
#[test]
fn a_chance_answer_looks_the_same_whether_or_not_the_roll_then_fails() {
    let (mut kept, mut lost) = (0, 0);
    // The game of a seed up to the gift, put in its eighth month (the other questions answered).
    let up_to_gift = |seed: u64| {
        let mut game = uk_in_play(seed);
        for _ in 0..6 {
            month(&mut game);
        }
        game.set_params(&[("events_force".to_string(), Value::Integer(9))]).unwrap();
        month(&mut game);
        game.set_params(&[("events_force".to_string(), Value::Integer(0))]).unwrap();
        assert!(game.unanswered_dilemmas().iter().any(|d| d == "events_donor"), "seed {seed}: the gift is put");
        for other in game.unanswered_dilemmas() {
            if other != "events_donor" {
                game.set_lever(&other, Value::Integer(1)).unwrap();
            }
        }
        game
    };
    for seed in 1..=16 {
        let game = up_to_gift(seed);
        let answers = game.answers("events_donor", 6).unwrap();
        let take = &answers.outlooks[0];
        assert_eq!(row(take, "events_donor_went"), 0.0, "seed {seed}: the look ahead let the gift come out");
        // The game played with the answer, the roll as the seed has it, and the same game told it
        // looks ahead (the roll cannot fail): the second is what the sheet shows, always.
        let (mut played, mut sure) = (up_to_gift(seed), up_to_gift(seed));
        sure.set_params(&[("look_ahead".to_string(), Value::Boolean(true))]).unwrap();
        for g in [&mut played, &mut sure] {
            g.set_lever("events_donor", Value::Integer(1)).unwrap();
            for _ in 0..answers.months {
                g.step().unwrap(); // a question on the way waits, as in the look
            }
        }
        assert_played(take, &sure, &format!("seed {seed}, kept quiet"));
        let came_out = played.history().series("events_donor_went").unwrap().iter().any(|v| *v > 0.5);
        if came_out {
            lost += 1;
            assert!(
                number(&played, "own_support") < row(take, "own_support"),
                "seed {seed}: the gift came out and approval is where the sheet said ({} against {}, {} months)",
                number(&played, "own_support"),
                row(take, "own_support"),
                answers.months
            );
        } else {
            kept += 1;
            assert_played(take, &played, &format!("seed {seed}, as played"));
        }
    }
    assert!(kept > 0 && lost > 0, "{kept} kept quiet, {lost} came out: the test needs both");
}

/// Stage S43.10: two questions put in one month (the 2017 game's terms of supply and the first
/// round of the Brexit talks, in July 2017) are each measured while the other waits: the other is
/// left open in every copy. (The look gave no figures at all, so the first sheet of the game was
/// put with none.)
#[test]
fn a_question_is_measured_while_another_waits() {
    let uk = root().join("models/uk2017");
    let mods: Vec<PathBuf> = ["cabinet_conservative", "party", "brexit"].iter().map(|m| uk.join(m)).collect();
    let new = || {
        let sure = [("look_ahead".to_string(), Value::Boolean(true))];
        let mut game =
            Session::open_with_params(&uk.join("scenarios/2017_conservative.toml"), &mods, Some(7), &sure).unwrap();
        for _ in 0..3 {
            if game.unanswered_dilemmas().len() >= 2 {
                break;
            }
            month(&mut game);
        }
        game
    };
    let game = new();
    let waiting = game.unanswered_dilemmas();
    assert!(waiting.len() >= 2, "two questions in one month: {waiting:?}");
    for question in &waiting {
        let answers = game.answers(question, 6).unwrap();
        assert!(answers.outlooks.len() >= 2, "{question}: an outlook an answer");
        assert!(played_as_looked(&answers, question, &new) >= 1, "{question}: the other did not wait");
    }
}

/// The 2017 game of `side`, each question given its first answer, up to the month `question` is put.
fn brexit_game(side: &str, question: &str) -> Session {
    let uk = root().join("models/uk2017");
    let mods: Vec<PathBuf> = [&format!("cabinet_{side}"), "party", "brexit"].iter().map(|m| uk.join(m)).collect();
    let scenario = uk.join(format!("scenarios/2017_{side}.toml"));
    let mut game = Session::open_with_params(&scenario, &mods, Some(7), &[]).unwrap();
    for _ in 0..30 {
        if game.unanswered_dilemmas().iter().any(|d| d == question) {
            return game;
        }
        month(&mut game);
    }
    panic!("{side}: {question} was never put");
}

/// The same game, told from then on that it looks ahead: what a look at the question is the same as.
fn told_so(side: &str, question: &str) -> Session {
    let mut game = brexit_game(side, question);
    game.set_params(&[("look_ahead".to_string(), Value::Boolean(true))]).unwrap();
    game
}

/// Stage S94: a look over exit day (March 2019), on each side of the 2017 game. The look is the game
/// played with nothing else answered; exit day waits in it for the question on Brexit that nobody
/// answers, whatever another question's answer, and with no answer.
#[test]
fn exit_day_waits_in_a_look_for_the_question_on_brexit() {
    for side in ["conservative", "labour"] {
        for question in ["events_nhs_birthday", "events_budget_2018", "events_final_text"] {
            let answers = brexit_game(side, question).answers(question, 12).unwrap();
            assert!(played_as_looked(&answers, question, &|| told_so(side, question)) >= 1);
            for (k, outlook) in answers.outlooks.iter().chain([&answers.none]).enumerate() {
                let what = format!("{side}, {question}, copy {k}");
                assert!(row(outlook, "events_month") > row(outlook, "events_exit_month"), "{what}: no exit day in it");
                assert_eq!(row(outlook, "events_brexit_stage"), 0.0, "{what}: the country left");
                assert_eq!(row(outlook, "events_barrier"), 0.0, "{what}: barriers to trade");
            }
        }
    }
}

/// Stage S94: what the answer itself settles comes in its look: no deal where it is chosen, a deal where the
/// Commons passes it. The other answers after a lost vote end in neither while the next vote waits.
#[test]
fn exit_day_comes_in_a_look_where_the_answer_settles_it() {
    let stage = |o: &Outlook| row(o, "events_brexit_stage");
    for side in ["conservative", "labour"] {
        let lost = "events_crossroads"; // 1 vote again, 2 more time, 3 an election, 4 no deal, 5 a referendum
        let game = brexit_game(side, lost);
        let answers = game.answers(lost, 12).unwrap();
        played_as_looked(&answers, lost, &|| told_so(side, lost));
        let stages: Vec<f64> = answers.outlooks.iter().chain([&answers.none]).map(stage).collect();
        assert_eq!(stages, [0.0, 0.0, 0.0, 2.0, 1.0, 0.0], "{side}: {lost}");
        assert!(row(&answers.outlooks[3], "events_barrier") > 0.0, "{side}: no deal raises no barrier");

        let vote = "events_deal_vote";
        let game = brexit_game(side, vote);
        let majority: Vec<f64> = (1..=5).map(|k| number(&game, &format!("{vote}_majority_{k}"))).collect();
        let answers = game.answers(vote, 12).unwrap();
        played_as_looked(&answers, vote, &|| told_so(side, vote));
        for (k, outlook) in answers.outlooks.iter().enumerate() {
            let passed = k != 3 && majority[k] > 0.0; // the fourth puts the vote off
            assert_eq!(stage(outlook), f64::from(u8::from(passed)), "{side}: {vote}, answer {}", k + 1);
        }
        assert!(majority.iter().any(|m| *m > 0.0) && majority.iter().any(|m| *m < 0.0), "{side}: {majority:?}");
    }
}
