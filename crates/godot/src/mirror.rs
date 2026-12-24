//! What the interface knows of the game: a copy of the session's state that it reads at once,
//! and that the worker (worker.rs) refreshes after every request.

use std::collections::BTreeMap;
use std::sync::Arc;

use polisim_core::describe::Catalogue;
use polisim_core::session::{Change, Election, History, MIRRORED_CELLS};
use polisim_core::{Chamber, Levels, Model, Session, Val, triggers};

/// What the interface may read without asking the worker.
#[derive(Clone, Default)]
pub(super) struct View {
    pub(super) steps_done: u64,
    pub(super) pending: Vec<(String, Val)>,
    pub(super) changes: Vec<Change>,
    pub(super) history: History,
    pub(super) failed: Option<String>,
    pub(super) month: MonthState,
}

/// Sent when the model changes: on opening, loading and reloading.
pub(super) struct ModelInfo {
    pub(super) model: Arc<Model>,
    pub(super) catalogue: Catalogue,
}

/// What a month changes in the mirror.
#[derive(Clone, Default)]
pub(super) struct MonthState {
    pub(super) latest: BTreeMap<String, Val>,
    pub(super) previous: BTreeMap<String, Val>,
    /// One-dimensional values' cells after the last step and the one before.
    pub(super) cells: BTreeMap<String, (Vec<f64>, Vec<f64>)>,
    /// What any bill costs and what a whole-range move costs, with capital.
    pub(super) capital_prices: Option<(f64, f64)>,
    /// What a vote reads, so `vote_preview` never waits for the worker.
    pub(super) chamber: Option<Chamber>,
    /// Each situation's value and thresholds, for those that are a threshold on one value.
    pub(super) levels: BTreeMap<String, Levels>,
    /// The game's last election, which a save keeps.
    pub(super) election: Option<Election>,
    /// The questions open now, which an answer may be given to.
    pub(super) open: Vec<String>,
}

/// The mirror's change after a request: always the small parts; what a month
/// changes only when a month has run (or the game was loaded or reloaded); the history and
/// the changes either appended to the copy the interface keeps or, after a load or reload,
/// in place of it.
pub(super) struct Update {
    pub(super) steps_done: u64,
    pub(super) pending: Vec<(String, Val)>,
    pub(super) failed: Option<String>,
    pub(super) month: Option<Box<MonthState>>,
    pub(super) reset: bool,
    pub(super) history: History,
    pub(super) changes: Vec<Change>,
}

impl View {
    fn apply(&mut self, u: Update) {
        self.steps_done = u.steps_done;
        self.pending = u.pending;
        self.failed = u.failed;
        if let Some(m) = u.month {
            self.month = *m;
        }
        if u.reset {
            self.history = u.history;
            self.changes = u.changes;
        } else {
            self.history.append(u.history);
            self.changes.extend(u.changes);
        }
    }
}

/// A lever in a list of changes waiting: set to a value, or taken out.
fn put(pending: &mut Vec<(String, Val)>, lever: &str, value: Option<Val>) {
    pending.retain(|(l, _)| l != lever);
    if let Some(value) = value {
        pending.push((lever.to_string(), value));
    }
}

/// Lever changes the interface has made that the worker's updates do not show yet.
///
/// The mirror shows a change the moment it is made. An update for an earlier request (one
/// the worker was still on when the lever was set) carries the worker's list from before
/// the change, and applied as it stands would take the change out of the mirror until the
/// lever's own update arrived: long enough, on a busy machine, for the interface to find
/// nothing waiting and never ask what the change would do. The worker answers every
/// request with exactly one update, in the order sent, so counting them says which changes
/// an update already holds; the others are put back on top of it.
#[derive(Default)]
pub(super) struct Unseen {
    /// Requests sent to the worker, and updates had back from it.
    pub(super) sent: u64,
    answered: u64,
    /// The request that carried each change, the lever, and its value (`None`: cancelled).
    levers: Vec<(u64, String, Option<Val>)>,
}

impl Unseen {
    /// A change made in the mirror, carried by the request just sent.
    pub(super) fn lever(&mut self, view: &mut View, lever: &str, value: Option<Val>) {
        put(&mut view.pending, lever, value);
        self.levers.push((self.sent, lever.to_string(), value));
    }

    /// The worker's next update: applied, then the changes it cannot hold yet put back.
    pub(super) fn answer(&mut self, view: &mut View, update: Update) {
        self.answered += 1;
        view.apply(update);
        self.levers.retain(|(request, _, _)| *request > self.answered);
        for (_, lever, value) in &self.levers {
            put(&mut view.pending, lever, *value);
        }
    }
}

/// How much of the session the interface's mirror already has.
pub(super) struct Sent {
    history: usize,
    changes: usize,
    steps_done: u64,
}

impl Sent {
    pub(super) fn of(session: &Session) -> Sent {
        Sent {
            history: session.history().steps.len(),
            changes: session.changes().len(),
            steps_done: session.steps_done(),
        }
    }

    pub(super) fn update(&mut self, session: &Session, failed: &Option<String>, reset: bool) -> Update {
        let reset = reset || session.history().steps.len() < self.history || session.changes().len() < self.changes;
        let (history, changes) = if reset { (0, 0) } else { (self.history, self.changes) };
        let month = (reset || session.steps_done() != self.steps_done).then(|| Box::new(month_state(session)));
        let update = Update {
            steps_done: session.steps_done(),
            pending: session.pending(),
            failed: failed.clone(),
            month,
            reset,
            history: if reset { session.history().clone() } else { session.history().tail(history) },
            changes: session.changes()[changes..].to_vec(),
        };
        *self = Sent::of(session);
        update
    }
}

/// The whole mirror, for a new game.
pub(super) fn view_of(session: &Session) -> View {
    let mut view = View::default();
    view.apply(Sent::of(session).update(session, &None, true));
    view
}

fn month_state(session: &Session) -> MonthState {
    let catalogue = session.catalogue();
    let mut latest = BTreeMap::new();
    let mut previous = BTreeMap::new();
    let mut cells = BTreeMap::new();
    for entry in catalogue.entries.iter().filter(|e| e.dims.len() == 1) {
        let short = catalogue.dims.iter().any(|d| d.name == entry.dims[0] && d.labels.len() <= MIRRORED_CELLS);
        if let (true, Some(now)) = (short, session.cells(&entry.name)) {
            let before = session.previous_cells(&entry.name).map(<[f64]>::to_vec).unwrap_or_default();
            cells.insert(entry.name.clone(), (now.to_vec(), before));
        }
    }
    for entry in &catalogue.entries {
        let Some(row) = &entry.row else { continue };
        if let Some(v) = session.latest(row) {
            latest.insert(row.clone(), v);
        }
        if let Some(v) = session.previous(row) {
            previous.insert(row.clone(), v);
        }
    }
    // A tenth of a millisecond for the UK's 25 situations, so the month does not
    // wait noticeably for it.
    let sim = session.simulation();
    let levels = triggers(sim.model())
        .iter()
        .filter_map(|t| sim.trigger_levels(t).ok().map(|l| (t.situation.clone(), l)))
        .collect();
    MonthState {
        latest,
        previous,
        cells,
        capital_prices: session.capital_prices(),
        chamber: sim.chamber(),
        levels,
        election: session.last_election().cloned(),
        open: sim
            .model()
            .dilemmas
            .iter()
            .filter(|d| sim.scalar(&format!("{}_open", d.name)) == Some(Val::B(true)))
            .map(|d| d.name.clone())
            .collect(),
    }
}

/// What the engine would refuse in a lever change that the model alone allows
/// (`check_lever`), from the mirror: the capital the bills spent, which the engine sets, and
/// an answer to a question that is not open, or that is not one of its answers. Without
/// this the change showed as waiting until the worker's reply took it away.
pub(super) fn refusal(model: &Model, view: &View, name: &str, value: Val) -> Option<String> {
    if model.legislature.and_then(|l| l.capital).is_some_and(|c| model.symbols[c.spent].name == name) {
        return Some(format!("lever {name}: the engine sets it (the capital bills spent)"));
    }
    let d = model.sym(name)?;
    if !d.spec.contains_key("dilemma") {
        return None;
    }
    if !view.month.open.iter().any(|q| q == name) {
        return Some(format!("dilemma {name} is not open"));
    }
    let count = d.range.map_or(0.0, |(_, hi)| hi);
    if !matches!(value, Val::I(v) if v >= 1 && v as f64 <= count) {
        return Some(format!("dilemma {name}: the answer must be from 1 to {count}"));
    }
    None
}

pub(super) fn model_info(session: &Session) -> ModelInfo {
    ModelInfo { model: session.shared_model(), catalogue: session.catalogue().clone() }
}

#[cfg(test)]
mod tests {
    use polisim_core::{RawValue, check_lever};

    use super::*;
    use crate::root;

    /// An update as the worker sends it after a request that changed no month.
    fn update(pending: &[(&str, Val)]) -> Update {
        Update {
            steps_done: 1,
            pending: pending.iter().map(|(l, v)| (l.to_string(), *v)).collect(),
            failed: None,
            month: None,
            reset: false,
            history: History::default(),
            changes: Vec::new(),
        }
    }

    fn waiting(view: &View) -> Vec<(&str, Val)> {
        view.pending.iter().map(|(l, v)| (l.as_str(), *v)).collect()
    }

    /// A lever set while the worker is still on an earlier request stays in the mirror when
    /// that request's update, made before the change, arrives.
    #[test]
    fn a_lever_set_survives_an_older_update() {
        let (mut view, mut unseen) = (View::default(), Unseen::default());
        unseen.sent += 1; // an effects table is asked for
        unseen.sent += 1; // then a lever is set
        unseen.lever(&mut view, "drinking_age", Some(Val::I(21)));
        assert_eq!(waiting(&view), [("drinking_age", Val::I(21))]);
        unseen.answer(&mut view, update(&[])); // the table's update: nothing waiting yet
        assert_eq!(waiting(&view), [("drinking_age", Val::I(21))]);
        unseen.answer(&mut view, update(&[("drinking_age", Val::I(21))]));
        assert_eq!(waiting(&view), [("drinking_age", Val::I(21))]);
        assert!(unseen.levers.is_empty());
    }

    /// The same for a change withdrawn, and for one typed twice: the newest wins.
    #[test]
    fn a_lever_cancelled_or_typed_again_survives_an_older_update() {
        let (mut view, mut unseen) = (View::default(), Unseen::default());
        view.pending = vec![("basic_rate".to_string(), Val::F(0.21)), ("vat_rate".to_string(), Val::F(0.2))];
        unseen.sent += 1; // a forecast
        unseen.sent += 1;
        unseen.lever(&mut view, "basic_rate", None);
        unseen.sent += 1;
        unseen.lever(&mut view, "vat_rate", Some(Val::F(0.22)));
        let before = [("basic_rate", Val::F(0.21)), ("vat_rate", Val::F(0.2))];
        unseen.answer(&mut view, update(&before)); // the forecast's
        assert_eq!(waiting(&view), [("vat_rate", Val::F(0.22))]);
        unseen.answer(&mut view, update(&[("vat_rate", Val::F(0.2))])); // the cancel's
        assert_eq!(waiting(&view), [("vat_rate", Val::F(0.22))]);
        unseen.answer(&mut view, update(&[("vat_rate", Val::F(0.22))]));
        assert_eq!(waiting(&view), [("vat_rate", Val::F(0.22))]);
        assert!(unseen.levers.is_empty());
    }

    /// Once the worker has answered, its list is the truth: a change it refused goes.
    #[test]
    fn the_worker_has_the_last_word() {
        let (mut view, mut unseen) = (View::default(), Unseen::default());
        unseen.sent += 1;
        unseen.lever(&mut view, "basic_rate", Some(Val::F(0.5)));
        unseen.answer(&mut view, update(&[]));
        assert!(view.pending.is_empty());
    }

    /// An answer to a question that is not open, or that is not one of its
    /// answers, is refused at once, as the engine refuses it; it was put among the changes
    /// waiting and shown as "Your answer to ..." until the worker's reply took it away. The
    /// capital the bills spent, which the engine sets, is refused too.
    #[test]
    fn an_answer_to_a_question_not_open_is_refused() {
        let mut session = Session::open(&root().join("models/uk/scenarios/2025.toml")).unwrap();
        let mut view = view_of(&session);
        let model = session.model().clone();
        let question = model.dilemmas.iter().map(|d| d.name.clone()).find(|q| !view.month.open.contains(q)).unwrap();
        let count = model.sym(&question).unwrap().range.unwrap().1;
        // The engine refuses it.
        assert!(session.set_lever(&question, RawValue::Integer(1)).is_err());
        assert!(session.pending().is_empty());
        // So does the bridge.
        let checked = check_lever(&model, &question, &RawValue::Integer(1)).unwrap();
        assert_eq!(refusal(&model, &view, &question, checked), Some(format!("dilemma {question} is not open")));
        // Open, an answer is taken; a number that is no answer is not.
        view.month.open.push(question.clone());
        assert_eq!(refusal(&model, &view, &question, Val::I(1)), None);
        assert_eq!(refusal(&model, &view, &question, Val::I(count as i64)), None);
        let range = format!("dilemma {question}: the answer must be from 1 to {count}");
        assert_eq!(refusal(&model, &view, &question, Val::I(0)), Some(range));
        // A policy is not a question.
        assert_eq!(refusal(&model, &view, "vat_rate", Val::F(0.2)), None);
        // The capital spent is the engine's.
        let spent = &model.symbols[model.legislature.unwrap().capital.unwrap().spent].name;
        assert!(session.set_lever(spent, RawValue::Float(0.0)).is_err());
        assert!(refusal(&model, &view, spent, Val::F(0.0)).is_some());
    }

    /// The mirror knows the questions open after a month, as the engine has them.
    #[test]
    fn the_mirror_knows_the_questions_open() {
        let mut session = Session::open(&root().join("models/uk/scenarios/2025.toml")).unwrap();
        for _ in 0..24 {
            let view = view_of(&session);
            let mut open = session.unanswered_dilemmas();
            open.sort();
            let mut mirrored = view.month.open.clone();
            mirrored.sort();
            assert_eq!(mirrored, open);
            for question in &open {
                session.set_lever(question, RawValue::Integer(1)).unwrap();
            }
            session.step().unwrap();
        }
    }
}
