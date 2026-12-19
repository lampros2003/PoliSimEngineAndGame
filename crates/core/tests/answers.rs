//! Stage S28: a question's answers in figures. What the look ahead says each answer to a
//! question open now would do must be exactly what the game does when that answer is given and
//! the months are run, and it must stop where the game would stop: at the next question.

use std::path::PathBuf;

use polisim_core::{Outlook, Session};
use toml::Value;

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}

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

#[test]
fn each_answer_to_the_uks_first_question_is_the_game_played_with_it() {
    let (session, opened) = until_asked("pay_claim");
    let answers = session.answers("pay_claim", 12).unwrap();
    assert_eq!(answers.outlooks.len(), 3, "the pay claim has three answers");
    assert!(answers.months >= 1 && answers.months <= 12, "{} months", answers.months);
    assert_eq!(answers.months == 12, answers.next.is_empty(), "a stop short of a year names its question");
    // The answers differ: the look ahead gave each its own.
    assert_ne!(answers.outlooks[0].hash, answers.outlooks[1].hash);
    assert_ne!(answers.outlooks[1].hash, answers.outlooks[2].hash);
    let mut stops = Vec::new();
    for (k, outlook) in answers.outlooks.iter().enumerate() {
        let (mut game, months) = until_asked("pay_claim");
        assert_eq!(months, opened);
        game.set_lever("pay_claim", Value::Integer(k as i64 + 1)).unwrap();
        for month in 0..answers.months {
            // The game would run every one of these months: no question stops it before them.
            assert!(
                month == 0 || game.unanswered_dilemmas().is_empty(),
                "answer {}: a question after {month} months",
                k + 1
            );
            game.step().unwrap();
        }
        assert_played(outlook, &game, &format!("answer {}", k + 1));
        stops.push(game.unanswered_dilemmas());
    }
    // Where it stopped short of a year, the game stops there too, for at least one answer, at
    // the question it names.
    if !answers.next.is_empty() {
        assert!(stops.iter().any(|s| s.contains(&answers.next)), "{} stops no game: {stops:?}", answers.next);
    }
    // The game itself is as it was.
    assert_eq!(session.steps_done(), opened);
    assert_eq!(session.unanswered_dilemmas(), vec!["pay_claim".to_string()]);
}

/// Stage S38: the path with the question left unanswered is the game run those months with no
/// answer given (the engine runs a month with a question open; only the game waits for it).
#[test]
fn the_path_whatever_the_answer_is_the_game_with_no_answer() {
    let (session, _) = until_asked("pay_claim");
    let answers = session.answers("pay_claim", 12).unwrap();
    let none = answers.none.expect("a path with no answer");
    let (mut game, _) = until_asked("pay_claim");
    for _ in 0..answers.months {
        game.step().unwrap();
    }
    assert_played(&none, &game, "no answer");
    assert!(answers.outlooks.iter().all(|o| o.hash != none.hash), "an answer that changes nothing");
}

#[test]
fn a_look_ahead_stops_at_the_next_question() {
    // The pay claim answered, the game run to the next question, and that question's answers
    // looked at up to five years ahead: the look ahead never runs past a question the game would
    // stop for, and each answer's figures are still the game's at that month.
    let (mut session, opened) = until_asked("pay_claim");
    session.set_lever("pay_claim", Value::Integer(1)).unwrap();
    let mut asked = None;
    for _ in 0..48 {
        session.step().unwrap();
        if let Some(q) = session.unanswered_dilemmas().first().cloned() {
            asked = Some(q);
            break;
        }
    }
    let Some(question) = asked else { panic!("no second question in four years after {opened} months") };
    let answers = session.answers(&question, 60).unwrap();
    assert!(answers.months < 60, "{question}: ran {} months without a question", answers.months);
    assert!(!answers.next.is_empty());
    let after = session.steps_done();
    // Played with each answer, the game stops at that month, for one answer at least.
    let mut stopped = false;
    for k in 0..answers.outlooks.len() {
        let (mut game, _) = until_asked("pay_claim");
        game.set_lever("pay_claim", Value::Integer(1)).unwrap();
        while game.steps_done() < after {
            game.step().unwrap();
        }
        game.set_lever(&question, Value::Integer(k as i64 + 1)).unwrap();
        for _ in 0..answers.months {
            game.step().unwrap();
        }
        assert_played(&answers.outlooks[k], &game, &format!("{question}, answer {}", k + 1));
        stopped |= game.unanswered_dilemmas().contains(&answers.next);
    }
    assert!(stopped, "{question}: no answer's game stops at {}", answers.next);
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
        Some(polisim_core::Val::F(x)) => x,
        Some(polisim_core::Val::I(x)) => x as f64,
        Some(polisim_core::Val::B(b)) => f64::from(u8::from(b)),
        other => panic!("{name}: {other:?}"),
    }
}

fn row(outlook: &Outlook, name: &str) -> f64 {
    match outlook.rows.iter().find(|(n, _)| n == name).map(|(_, v)| *v) {
        Some(polisim_core::Val::F(x)) => x,
        Some(polisim_core::Val::B(b)) => f64::from(u8::from(b)),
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
        assert!(answers.months >= 1, "seed {seed}: no month looked at");
        let take = &answers.outlooks[0];
        assert_eq!(row(take, "events_donor_went"), 0.0, "seed {seed}: the look ahead let the gift come out");
        // The game played with the answer, the roll as the seed has it, and the same game told it
        // looks ahead (the roll cannot fail): the second is what the sheet shows, always.
        let (mut played, mut sure) = (up_to_gift(seed), up_to_gift(seed));
        sure.set_params(&[("look_ahead".to_string(), Value::Boolean(true))]).unwrap();
        for g in [&mut played, &mut sure] {
            g.set_lever("events_donor", Value::Integer(1)).unwrap();
            for _ in 0..answers.months {
                g.step().unwrap();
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
/// left open in every branch. The look gave no figures at all before, so the first sheet of the
/// game was put with none. What it says of the answers is what the game does when the other is
/// left open too.
#[test]
fn a_question_is_measured_while_another_waits() {
    let uk = root().join("models/uk2017");
    let mods: Vec<PathBuf> = ["cabinet_conservative", "party", "brexit"].iter().map(|m| uk.join(m)).collect();
    let mut game =
        Session::open_with_params(&uk.join("scenarios/2017_conservative.toml"), &mods, Some(7), &[]).unwrap();
    for _ in 0..3 {
        if game.unanswered_dilemmas().len() >= 2 {
            break;
        }
        month(&mut game);
    }
    let waiting = game.unanswered_dilemmas();
    assert!(waiting.len() >= 2, "two questions in one month: {waiting:?}");
    for question in &waiting {
        let answers = game.answers(question, 6).unwrap();
        assert!(answers.months >= 1, "{question}: no month looked at while {waiting:?} wait");
        assert!(!waiting.contains(&answers.next), "{question}: the look stopped at a question already waiting");
        assert!(answers.outlooks.len() >= 2, "{question}: an outlook an answer");
        assert!(answers.none.is_some(), "{question}: the branch with no answer");
    }
}
