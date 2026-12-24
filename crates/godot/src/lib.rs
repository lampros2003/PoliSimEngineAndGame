//! The bridge between the PoliSim engine and the Godot game client.
//!
//! GDScript sees one class, `PoliSim`. The game session runs on a worker thread owned by
//! this library; the interface thread sends it requests and reads a mirror of the
//! session's state that the worker refreshes after every request (stage S14.3: with what
//! changed only, so a request costs the same in the first month and the hundredth). No
//! Godot object is ever touched off the main thread, and a slow step never blocks the
//! window. Forecasts and the effects table run on threads of their own (stage S14.3), so
//! the next month never waits for them.
//!
//! Units: values read back are as the engine stores them (money in minor units, such as
//! pence). Lever settings are written as a person types them (money in major units).

mod names;
mod pack;
mod play;
mod rim;
#[cfg(any(test, target_family = "wasm"))]
mod web_alloc;

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;

use godot::prelude::*;
use polisim_core::describe::Catalogue;
use polisim_core::model::Kind;
use polisim_core::session::{Answers, Change, Effect, Election, Forecast, History, MIRRORED_CELLS, Outlook, Record};
use polisim_core::{
    Chamber, Error, Explanation, Levels, Link, Migration, Model, Num, RawValue, Scenario, Session, Simulation, Ty, Val,
    check_lever, pyfmt, triggers,
};

/// Only a browser needs it; the tests run on it so that it is tried where they run.
#[cfg(any(test, target_family = "wasm"))]
#[global_allocator]
static MEMORY: web_alloc::PerThread = web_alloc::PerThread;

struct PoliSimExtension;

#[gdextension]
unsafe impl ExtensionLibrary for PoliSimExtension {}

// ---------------------------------------------------------------------------- worker

enum Request {
    Step(u64),
    SetLever(String, RawValue),
    CancelLever(String),
    /// Stage S33: parameters set from the next month on (the pledges of a new term).
    SetParams(Vec<(String, RawValue)>),
    Explain(String),
    Save(PathBuf),
    Load(PathBuf, Held),
    Reload,
    /// Stage S13.1: lever changes (as typed), months, tag.
    Forecast(Vec<(String, RawValue)>, u64, String),
    /// Stage S13.1: levers (stage S14.3: in the order they are to be done), months.
    Effects(Vec<String>, u64),
    /// Stage S13.1: entity, condition, count, columns, tag.
    Records(String, String, usize, Vec<String>, String),
    /// Stage S28: a question open now, months, tag.
    Answers(String, u64, String),
    /// Stage S35: next month as the game stands, with the changes waiting: tag.
    NextMonth(String),
}

/// Where a game to load is.
enum Held {
    /// Its bytes, or why the file could not be read.
    Read(Result<Vec<u8>, String>),
    /// With the worker: the game was saved a moment ago and its file is not written yet.
    JustSaved,
}

/// Stage S14.3: how many levers of the effects table are computed at a time: every core
/// but one (left for the game's own month and the interface), at most sixteen.
/// Stage S31: every core where the table's threads run at a low priority (see
/// [`lower_priority`]): the month and the interface then take the cores they need first.
/// Stage S45: in a web browser, two. Each thread there is a web worker from a pool of a fixed
/// size (tools/build_web.py sets it); a thread asked for beyond the pool starts only once the
/// page's main thread is free. The table is the same; it fills more slowly.
fn effect_threads() -> usize {
    if cfg!(target_family = "wasm") {
        return 2;
    }
    let cores = std::thread::available_parallelism().map_or(2, |n| n.get());
    let spare = if cfg!(target_os = "linux") { 0 } else { 1 };
    cores.saturating_sub(spare).clamp(1, 16)
}

/// Stage S31: the calling thread, and the threads it starts from now on, run at a low
/// priority (Linux keeps a priority for each thread, and a new thread takes its creator's).
/// For the threads that look ahead without being asked (the effects table, a month without
/// its bills), so they never slow the month the player asked for. Elsewhere it does nothing.
fn lower_priority() {
    #[cfg(target_os = "linux")]
    // SAFETY: setpriority reads no memory of ours; `who` 0 is the calling thread on Linux.
    unsafe {
        libc::setpriority(libc::PRIO_PROCESS, 0, 10);
    }
}

/// A line of the effects table as the interface reads it: each row's change. The dimensioned
/// values' cells, six times as many, are used by no one, so they are neither sent nor saved.
fn rows_only(mut effect: Effect) -> Effect {
    if let Ok(forecast) = &mut effect.forecast {
        forecast.as_is.cells = Vec::new();
        forecast.changed.cells = Vec::new();
    }
    effect
}

/// Stage S45: in a web browser, user:// is a folder in memory that Godot copies to the
/// browser's storage (IndexedDB) after it has closed a file it wrote there. The engine writes
/// its saves with std::fs, which Godot does not see, so a small file written through Godot
/// after each save has the save kept too. Elsewhere nothing is needed.
#[cfg(target_family = "wasm")]
fn keep_user_files() {
    use godot::classes::FileAccess;
    use godot::classes::file_access::ModeFlags;
    if let Some(mut file) = FileAccess::open("user://saved.txt", ModeFlags::WRITE) {
        let _ = file.store_string("saved\n");
        file.close();
    }
}

/// The scenario at `path` with the player's `mods`, read from its files.
#[cfg(not(target_family = "wasm"))]
fn scenario_read(path: &Path, mods: &[PathBuf]) -> polisim_core::Result<Scenario> {
    polisim_core::load_scenario_with_mods(path, mods)
}

/// In a web browser the game's files never change while the page is open, and a thread that reads
/// one waits for the page's main thread at every step of it, a frame each: the forty files of the
/// 2017 game took ten seconds and more. So the last scenario read is kept, and the game opened
/// again (its pledges made) or loaded takes it from here.
#[cfg(target_family = "wasm")]
fn scenario_read(path: &Path, mods: &[PathBuf]) -> polisim_core::Result<Scenario> {
    type Read = (PathBuf, Vec<PathBuf>, Arc<Scenario>);
    static KEPT: Mutex<Option<Read>> = Mutex::new(None);
    let kept = KEPT.lock().ok().and_then(|k| k.clone());
    if let Some((_, _, scenario)) = kept.filter(|(p, m, _)| p == path && m == mods) {
        return Ok((*scenario).clone());
    }
    let scenario = polisim_core::load_scenario_with_mods(path, mods)?;
    if let Ok(mut k) = KEPT.lock() {
        *k = Some((path.to_path_buf(), mods.to_vec(), Arc::new(scenario.clone())));
    }
    Ok(scenario)
}

/// What tells one game to open from another.
fn game_key(path: &Path, mods: &[PathBuf], seed: Option<u64>, params: &[(String, RawValue)]) -> String {
    format!("{path:?} {mods:?} {seed:?} {params:?}")
}

/// Stage S14.3: an effects table: generation, months, effects so far, complete.
type Table = (u64, u64, Vec<Effect>, bool);

/// Stage S14.3: what the threads that look ahead share with the worker and the interface.
#[derive(Default)]
struct Looks {
    /// Bumped by a month, a load, a reload, a new game and closing: forecasts stop.
    month: AtomicU64,
    /// Bumped by those and by every lever change: what an "as is" branch starts from.
    state: AtomicU64,
    /// The newest forecast asked for; older ones stop.
    forecast: AtomicU64,
    /// Stage S28: the newest look at a question's answers asked for; older ones stop.
    answers: AtomicU64,
    /// Stage S35: the newest look at next month asked for; older ones stop.
    next_month: AtomicU64,
    /// Forecasts running: the effects table waits for them between months.
    forecasting: AtomicUsize,
    /// Threads looking ahead (forecasts and effects tables) that have not ended yet: a game
    /// that closes waits for them (see `Alive`).
    alive: AtomicUsize,
    /// The last "as is" branch run: state, months, outlook. A forecast and the effects
    /// table of the same game share it.
    as_is: Mutex<Option<(u64, u64, Outlook)>>,
    /// The last effects table: its generation, months, effects so far, and whether it is
    /// complete (a save keeps a complete one of the game as it is).
    table: Mutex<Option<Table>>,
}

impl Looks {
    fn as_is(&self, state: u64, months: u64) -> Option<Outlook> {
        let held = self.as_is.lock().ok()?;
        held.as_ref().filter(|(s, m, _)| *s == state && *m == months).map(|(_, _, o)| o.clone())
    }

    fn keep_as_is(&self, state: u64, months: u64, outlook: &Outlook) {
        if let Ok(mut held) = self.as_is.lock()
            && self.state.load(Ordering::SeqCst) == state
        {
            *held = Some((state, months, outlook.clone()));
        }
    }
}

/// A thread that looks ahead, counted from before it starts until it has ended, even by a
/// panic. They are not joined (the next month never waits for one), so without the count a
/// game could close, and the program end, with some still running: on Windows the client's
/// checks now and then ended with a failure code after doing all their work, from a script
/// that quit while an effects table was being made. `PoliSim::close` tells them to stop and
/// waits for the count to reach nought.
struct Alive(Arc<Looks>);

impl Alive {
    fn start(looks: &Arc<Looks>) -> Alive {
        looks.alive.fetch_add(1, Ordering::SeqCst);
        Alive(Arc::clone(looks))
    }
}

impl Drop for Alive {
    fn drop(&mut self) {
        self.0.alive.fetch_sub(1, Ordering::SeqCst);
    }
}

/// Waits until no thread is looking ahead, or `limit` has passed; true if none is left.
fn wait_for_looks(looks: &Looks, limit: std::time::Duration) -> bool {
    let until = std::time::Instant::now() + limit;
    while looks.alive.load(Ordering::SeqCst) > 0 {
        if std::time::Instant::now() >= until {
            return false;
        }
        std::thread::sleep(std::time::Duration::from_millis(1));
    }
    true
}

/// Stage S14.3: counts a forecast as running until it ends, even by a panic.
struct Running(Arc<Looks>);

impl Running {
    fn start(looks: &Arc<Looks>) -> Running {
        looks.forecasting.fetch_add(1, Ordering::SeqCst);
        Running(Arc::clone(looks))
    }
}

impl Drop for Running {
    fn drop(&mut self) {
        self.0.forecasting.fetch_sub(1, Ordering::SeqCst);
    }
}

/// What the interface may read without asking the worker.
#[derive(Clone, Default)]
struct View {
    steps_done: u64,
    latest: BTreeMap<String, Val>,
    previous: BTreeMap<String, Val>,
    pending: Vec<(String, Val)>,
    changes: Vec<Change>,
    history: History,
    failed: Option<String>,
    /// Format 1: one-dimensional values' cells after the last step and the one before.
    cells: BTreeMap<String, (Vec<f64>, Vec<f64>)>,
    /// Stage S12.4: what any bill costs and what a whole-range move costs, with capital.
    capital_prices: Option<(f64, f64)>,
    /// Stage S13.1: what a vote reads, so `vote_preview` never waits for the worker.
    chamber: Option<Chamber>,
    /// Stage S21: each situation's value and thresholds, for those that are a threshold on
    /// one value.
    levels: BTreeMap<String, Levels>,
    /// Stage S23: the game's last election, which a save keeps.
    election: Option<Election>,
    /// Stage S31: the questions open now, which an answer may be given to.
    open: Vec<String>,
}

/// Sent when the model changes: on opening, loading and reloading.
struct ModelInfo {
    model: Arc<Model>,
    catalogue: Catalogue,
}

/// Stage S14.3: what a month changes in the mirror.
struct MonthState {
    latest: BTreeMap<String, Val>,
    previous: BTreeMap<String, Val>,
    cells: BTreeMap<String, (Vec<f64>, Vec<f64>)>,
    capital_prices: Option<(f64, f64)>,
    chamber: Option<Chamber>,
    levels: BTreeMap<String, Levels>,
    election: Option<Election>,
    open: Vec<String>,
}

/// Stage S14.3: the mirror's change after a request: always the small parts; what a month
/// changes only when a month has run (or the game was loaded or reloaded); the history and
/// the changes either appended to the copy the interface keeps or, after a load or reload,
/// in place of it.
struct Update {
    steps_done: u64,
    pending: Vec<(String, Val)>,
    failed: Option<String>,
    month: Option<Box<MonthState>>,
    reset: bool,
    history: History,
    changes: Vec<Change>,
}

impl View {
    fn apply(&mut self, u: Update) {
        self.steps_done = u.steps_done;
        self.pending = u.pending;
        self.failed = u.failed;
        if let Some(m) = u.month {
            let m = *m;
            (self.latest, self.previous, self.cells) = (m.latest, m.previous, m.cells);
            (self.capital_prices, self.chamber, self.levels) = (m.capital_prices, m.chamber, m.levels);
            (self.election, self.open) = (m.election, m.open);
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
struct Unseen {
    /// Requests sent to the worker, and updates had back from it.
    sent: u64,
    answered: u64,
    /// The request that carried each change, the lever, and its value (`None`: cancelled).
    levers: Vec<(u64, String, Option<Val>)>,
}

impl Unseen {
    /// A change made in the mirror, carried by the request just sent.
    fn lever(&mut self, view: &mut View, lever: &str, value: Option<Val>) {
        put(&mut view.pending, lever, value);
        self.levers.push((self.sent, lever.to_string(), value));
    }

    /// The worker's next update: applied, then the changes it cannot hold yet put back.
    fn answer(&mut self, view: &mut View, update: Update) {
        self.answered += 1;
        view.apply(update);
        self.levers.retain(|(request, _, _)| *request > self.answered);
        for (_, lever, value) in &self.levers {
            put(&mut view.pending, lever, *value);
        }
    }
}

/// Stage S14.3: how much of the session the interface's mirror already has.
struct Sent {
    history: usize,
    changes: usize,
    steps_done: u64,
}

impl Sent {
    fn of(session: &Session) -> Sent {
        Sent {
            history: session.history().steps.len(),
            changes: session.changes().len(),
            steps_done: session.steps_done(),
        }
    }

    fn update(&mut self, session: &Session, failed: &Option<String>, reset: bool) -> Update {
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

enum Reply {
    Update(Box<Update>),
    Model(Box<ModelInfo>),
    Event(EventData),
}

enum EventData {
    Stepped {
        count: u64,
    },
    Failed(String),
    Explained {
        name: String,
        result: Result<Box<Explanation>, String>,
    },
    /// A game to save: the interface thread packs it and writes the file (pack.rs).
    Saved {
        path: PathBuf,
        bytes: Arc<Vec<u8>>,
    },
    Loaded {
        migration: Option<Migration>,
        missing_mods: Vec<String>,
        error: Option<String>,
    },
    Reloaded {
        reset: Vec<String>,
        error: Option<String>,
    },
    /// Stage S13.1.
    Forecast {
        tag: String,
        months: u64,
        result: Result<Box<Forecast>, String>,
    },
    /// Stage S35: next month as the game stands, with the changes waiting.
    NextMonth {
        tag: String,
        result: Result<Box<Outlook>, String>,
    },
    /// Stage S13.1: one lever of an effects table, and the end of one, each with the
    /// generation of the game it was computed for (older ones are dropped in `poll`).
    Effect {
        generation: u64,
        effect: Box<Effect>,
    },
    EffectsDone {
        generation: u64,
        count: u64,
    },
    Records {
        tag: String,
        result: Result<Vec<Record>, String>,
    },
    /// Stage S28: what each answer to a question would do.
    Answers {
        tag: String,
        dilemma: String,
        asked: u64,
        result: Result<Box<Answers>, String>,
    },
    /// Stage S21: the rows of the month that ended with `steps_done` months run, as they
    /// would have been without the bills put in it.
    WithoutBills {
        steps_done: u64,
        rows: Vec<(String, Val)>,
    },
}

/// The whole mirror, for a new game.
fn view_of(session: &Session) -> View {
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
    // Stage S21: a tenth of a millisecond for the UK's 25 situations, so the month does not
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

/// Stage S31: what the engine would refuse in a lever change that the model alone allows
/// (`check_lever`), from the mirror: the capital the bills spent, which the engine sets, and
/// an answer to a question that is not open, or that is not one of its answers. Without
/// this the change showed as waiting until the worker's reply took it away.
fn refusal(model: &Model, view: &View, name: &str, value: Val) -> Option<String> {
    if model.legislature.and_then(|l| l.capital).is_some_and(|c| model.symbols[c.spent].name == name) {
        return Some(format!("lever {name}: the engine sets it (the capital bills spent)"));
    }
    let d = model.sym(name)?;
    if !d.spec.contains_key("dilemma") {
        return None;
    }
    if !view.open.iter().any(|q| q == name) {
        return Some(format!("dilemma {name} is not open"));
    }
    let count = d.range.map_or(0.0, |(_, hi)| hi);
    if !matches!(value, Val::I(v) if v >= 1 && v as f64 <= count) {
        return Some(format!("dilemma {name}: the answer must be from 1 to {count}"));
    }
    None
}

/// Stage S32: whether the start screen offers a scenario: not when its `[play]` says
/// `listed = false` (Valmora, the test country, which still opens by its path).
fn listed(play: &polisim_core::RawTable) -> bool {
    play.get("listed").and_then(|l| l.as_bool()) != Some(false)
}

/// Stage S7.1: a scenario file as the start screen lists it, if it has a `[play] title`.
/// Stage S35: the mods a scenario's `[play]` adds to a game (`[play.cabinet] mod`, a folder
/// relative to the scenario), made whole; none when it names none or the folder is not there.
/// Stage S36: then `[play.party] mod`, the party's base, in that order.
/// Stage S38: then `[play.events] mod`, more questions at a steady pace.
fn play_mods(path: &std::path::Path) -> Vec<PathBuf> {
    let Ok(play) = polisim_core::scenario_play(path) else { return Vec::new() };
    let mut out = Vec::new();
    for table in ["cabinet", "party", "events"] {
        let named = play.get(table).and_then(|c| c.get("mod")).and_then(|m| m.as_str());
        let found = named.and_then(|m| path.parent().map(|dir| dir.join(m))).and_then(|dir| dir.canonicalize().ok());
        out.extend(found);
    }
    out
}

fn scenario_entry(path: &std::path::Path) -> Option<VarDictionary> {
    let doc: polisim_core::RawTable = std::fs::read_to_string(path).ok()?.parse().ok()?;
    // Stage S23: listed by its own title and summary (taken with `[play] from` they would
    // describe the other scenario); the rest as the game is given it, `from` followed.
    let own = doc.get("play")?.as_table()?;
    let title = own.get("title")?.as_str()?;
    if !listed(own) {
        return None;
    }
    let play = polisim_core::scenario_play(path).ok()?;
    let model = doc.get("scenario")?.as_table()?.get("model")?.as_str()?;
    let manifest = path.parent()?.join(model).join("model.toml");
    let head: polisim_core::RawTable = std::fs::read_to_string(manifest).ok()?.parse().ok()?;
    let id = head.get("model")?.as_table()?.get("id")?.as_str()?;
    let mut d = VarDictionary::new();
    d.set("path", path.to_string_lossy().as_ref());
    d.set("title", title);
    d.set("country", play.get("country").and_then(|c| c.as_str()).unwrap_or(title));
    d.set("start", play.get("start").and_then(|c| c.as_str()).unwrap_or(""));
    d.set("summary", own.get("summary").and_then(|c| c.as_str()).unwrap_or(""));
    d.set("model", id);
    // Stage S43.5: the wing of a party the scenario plays (its own `[play.wing]`), for the start
    // screen, which shows the scenarios of one title as one choice and their wings as its rows.
    if let Some(wing) = own.get("wing").filter(|w| w.is_table()) {
        d.set("wing", &toml_to_variant(wing));
    }
    // Stage S43.9: a tick the start screen offers (`[play.shift]`, `from` followed): the param it
    // sets to 1 and its label. With `needs`, only when the file's own [params] sets that param to 1
    // (the world's shocks are switched off in every 2017 scenario, and then there is no tick).
    if let Some(shift) = play.get("shift").filter(|s| s.is_table()) {
        let needs = shift.get("needs").and_then(|n| n.as_str());
        let params = doc.get("params").and_then(|p| p.as_table());
        let on = needs.is_none_or(|n| params.and_then(|p| p.get(n)).and_then(|v| v.as_integer()) == Some(1));
        if on {
            d.set("shift", &toml_to_variant(shift));
        }
    }
    // Stage S7.4: the languages the model has text in, without loading it.
    let mut languages = VarArray::new();
    let mut found: Vec<(String, String)> = Vec::new();
    for file in std::fs::read_dir(path.parent()?.join(model).join("text")).into_iter().flatten().flatten() {
        let file = file.path();
        if file.extension().is_none_or(|e| e != "toml") {
            continue;
        }
        let code = file.file_stem()?.to_string_lossy().into_owned();
        let name = std::fs::read_to_string(&file)
            .ok()
            .and_then(|t| t.parse::<polisim_core::RawTable>().ok())
            .and_then(|t| t.get("text").and_then(|h| h.get("name")).and_then(|n| n.as_str()).map(str::to_string))
            .unwrap_or_else(|| code.clone());
        found.push((code, name));
    }
    found.sort();
    for (code, name) in found {
        let mut l = VarDictionary::new();
        l.set("code", code.as_str());
        l.set("name", name.as_str());
        languages.push(&l.to_variant());
    }
    d.set("languages", &languages);
    Some(d)
}

fn model_info(session: &Session) -> ModelInfo {
    ModelInfo { model: session.shared_model(), catalogue: session.catalogue().clone() }
}

fn worker(
    mut session: Session,
    requests: Receiver<Request>,
    replies: Sender<Reply>,
    outstanding: Arc<AtomicUsize>,
    generation: Arc<AtomicU64>,
    looks: Arc<Looks>,
) {
    // Stage S7.4: a loaded game keeps the language the game was opened in.
    let language = session.language().to_string();
    let mut failed: Option<String> = None;
    let mut sent = Sent::of(&session);
    let mut work = Work {
        replies: replies.clone(),
        generation,
        looks,
        table: None,
        send_saved: false,
        without_bills: false,
        before_run: None,
        restart: false,
        just_saved: BTreeMap::new(),
    };
    for request in requests {
        let mut reset = matches!(request, Request::Load(..) | Request::Reload);
        // Stage S10: a panic in the engine must not leave the game waiting for a thread that
        // has died. It is caught, the run is marked failed (loading a save or reloading the
        // model recovers), and the player is told.
        let handled = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
            handle(&mut session, request, &mut failed, &language, &mut work)
        }));
        let event = match handled {
            Ok(event) => event,
            Err(payload) => {
                reset = true;
                let what = payload
                    .downcast_ref::<&str>()
                    .map(|s| s.to_string())
                    .or_else(|| payload.downcast_ref::<String>().cloned())
                    .unwrap_or_else(|| "unknown".to_string());
                let message = format!("internal error in the engine ({what}); load a saved game or reload the model");
                failed = Some(message.clone());
                Some(EventData::Failed(message))
            }
        };
        // Exactly one update for every request, whatever happened: the interface counts them
        // (see `Unseen`).
        let _ = replies.send(Reply::Update(Box::new(sent.update(&session, &failed, reset))));
        if let Some(event) = event {
            let _ = replies.send(Reply::Event(event));
        }
        // Stage S14.3: a loaded game's saved effects table, after the `loaded` event.
        if std::mem::take(&mut work.send_saved) {
            work.saved_table(&session);
        }
        // Stage S31: the table a lever change stopped, once no request waits.
        work.restart(&session, outstanding.load(Ordering::SeqCst).saturating_sub(1));
        outstanding.fetch_sub(1, Ordering::SeqCst);
        // Stage S21: after the month's update and event, so "Next month" never waits for it.
        // Stage S31: and after the request is counted done, so the screen does not wait for
        // the copy of the month either (a request sent meanwhile waits for it here).
        if std::mem::take(&mut work.without_bills) {
            work.without_bills(&session);
        }
    }
}

/// One request on the worker thread: what it changes, and the event to report.
fn handle(
    session: &mut Session,
    request: Request,
    failed: &mut Option<String>,
    language: &str,
    work: &mut Work,
) -> Option<EventData> {
    {
        match request {
            Request::Step(count) => {
                // Stage S13.1: effects computed for the month before are stale.
                work.new_month();
                // Stage S46: a build for the checks only (`--features panic-probe`) panics in its
                // third month, to show what a player sees when the engine stops in a web browser.
                #[cfg(feature = "panic-probe")]
                if session.steps_done() >= 3 {
                    panic!("panic probe");
                }
                let mut done = 0;
                let mut error = None;
                // Stage S23: before a run of several months, the game as it stands, to run the
                // months again without their bills (a month alone has its copy in the engine).
                work.before_run = if count > 1 { session.copy_of_run() } else { None };
                if let Some(message) = failed.as_ref() {
                    error = Some(message.clone());
                } else {
                    for _ in 0..count {
                        // Stage S9.1: a month does not run while a dilemma awaits an answer.
                        if !session.unanswered_dilemmas().is_empty() {
                            break;
                        }
                        match session.step() {
                            Ok(()) => done += 1,
                            Err(e) => {
                                error = Some(e.to_string());
                                *failed = error.clone();
                                break;
                            }
                        }
                    }
                }
                work.without_bills = done > 0 && error.is_none();
                if !work.without_bills {
                    work.before_run = None;
                }
                match error {
                    Some(message) => Some(EventData::Failed(message)),
                    None => Some(EventData::Stepped { count: done }),
                }
            }
            Request::SetLever(name, raw) => {
                // Already checked on the interface thread; a refusal here changes nothing.
                let _ = session.set_lever(&name, raw);
                work.lever_changed(&name)
            }
            Request::CancelLever(name) => {
                session.cancel_lever(&name);
                work.lever_changed(&name)
            }
            Request::SetParams(params) => {
                // Checked on the interface thread against the catalogue; a refusal here changes
                // nothing and is logged.
                if let Err(e) = session.set_params(&params) {
                    godot_error!("PoliSim: set_params: {e}");
                }
                // What the game looks like ahead has changed: tables and looks made before are stale.
                work.looks.state.fetch_add(1, Ordering::SeqCst);
                work.generation.fetch_add(1, Ordering::SeqCst);
                None
            }
            Request::Explain(name) => {
                let result = session.explain(&name).map(Box::new).map_err(|e| e.to_string());
                Some(EventData::Explained { name, result })
            }
            Request::Save(path) => {
                work.keep_table(session);
                let bytes = Arc::new(session.save());
                work.just_saved.retain(|_, kept| Arc::strong_count(kept) > 1); // the rest are written
                work.just_saved.insert(path.clone(), Arc::clone(&bytes));
                Some(EventData::Saved { path, bytes })
            }
            Request::Load(path, held) => {
                let bytes = match held {
                    Held::Read(bytes) => bytes.map(Arc::new),
                    Held::JustSaved => {
                        work.just_saved.get(&path).cloned().ok_or_else(|| "the game was not saved".to_string())
                    }
                };
                let loaded = bytes
                    // Stage S29: a refusal names the saved game's file.
                    .map_err(|e| format!("cannot read {}: {e}", path.display()))
                    .and_then(|bytes| {
                        Session::load_with(session.scenario_path(), &bytes, scenario_read)
                            .map_err(|e| format!("{}: {e}", path.display()))
                    });
                match loaded {
                    Ok(mut next) => {
                        if !language.is_empty() {
                            let _ = next.set_language(language);
                        }
                        *session = next;
                        *failed = None;
                        work.new_month();
                        let _ = work.replies.send(Reply::Model(Box::new(model_info(session))));
                        work.send_saved = true;
                        Some(EventData::Loaded {
                            migration: session.migration().cloned(),
                            missing_mods: session.missing_mods().to_vec(),
                            error: None,
                        })
                    }
                    Err(message) => {
                        Some(EventData::Loaded { migration: None, missing_mods: Vec::new(), error: Some(message) })
                    }
                }
            }
            Request::Reload => match session.reload() {
                Ok(reset) => {
                    work.new_month();
                    // A failed step was undone, so a corrected model carries on from the
                    // end of the last good month.
                    *failed = None;
                    let _ = work.replies.send(Reply::Model(Box::new(model_info(session))));
                    Some(EventData::Reloaded { reset, error: None })
                }
                Err(e) => Some(EventData::Reloaded { reset: Vec::new(), error: Some(e.to_string()) }),
            },
            Request::Forecast(changes, months, tag) => work.forecast(session, &changes, months, tag),
            Request::Records(entity, where_row, count, columns, tag) => {
                let result = session.records(&entity, &where_row, count, &columns).map_err(|e| e.to_string());
                Some(EventData::Records { tag, result })
            }
            Request::Effects(levers, months) => work.effects(session, levers, months),
            Request::Answers(dilemma, months, tag) => work.answers(session, dilemma, months, tag),
            Request::NextMonth(tag) => work.next_month(session, tag),
        }
    }
}

/// What the worker needs to start work on threads of its own.
struct Work {
    replies: Sender<Reply>,
    /// Stage S13.1: bumped whenever effects already computed go stale.
    generation: Arc<AtomicU64>,
    looks: Arc<Looks>,
    /// Stage S14.3: the effects table asked for since the last month, load or reload (its
    /// levers in order, and months); a lever change starts it again.
    table: Option<(Vec<String>, u64)>,
    /// Stage S14.3: a game was just loaded: send its saved effects table, if it has one.
    send_saved: bool,
    /// Stage S21: a month has just run: work out, on a thread of its own, what it would
    /// have been without its bills.
    without_bills: bool,
    /// Stage S23: the game before the run of several months just asked for, if it was one.
    before_run: Option<Simulation>,
    /// Stage S31: a lever change stopped the effects table asked for this month; it starts
    /// again from `table` when no request waits.
    restart: bool,
    /// The games just saved, by file: a load asked for before the file is written takes them
    /// from here ([`Held::JustSaved`]).
    just_saved: BTreeMap<PathBuf, Arc<Vec<u8>>>,
}

impl Work {
    /// A month, a load or a reload: everything looked ahead at is stale.
    fn new_month(&mut self) {
        self.generation.fetch_add(1, Ordering::SeqCst);
        self.looks.month.fetch_add(1, Ordering::SeqCst);
        self.looks.state.fetch_add(1, Ordering::SeqCst);
        self.table = None;
        self.restart = false;
    }

    /// Stage S14.3: a lever change alters the "as is" branch, so an effects table asked
    /// for this month starts again, with that lever first.
    ///
    /// Stage S31: the table running stops at once, and the new one starts when no other
    /// request waits (see [`Work::restart`]): a run of changes, as a slider is dragged,
    /// starts one table, not one for each change.
    fn lever_changed(&mut self, lever: &str) -> Option<EventData> {
        self.looks.state.fetch_add(1, Ordering::SeqCst);
        // No table asked for this month: one already made (a saved one) is stale. One being
        // made stops.
        self.generation.fetch_add(1, Ordering::SeqCst);
        if let Some((levers, _)) = self.table.as_mut()
            && let Some(k) = levers.iter().position(|l| l == lever)
        {
            let first = levers.remove(k);
            levers.insert(0, first);
        }
        self.restart = self.table.is_some();
        None
    }

    /// Stage S31: the effects table a lever change stopped, started again once the worker
    /// has nothing else waiting (`waiting` requests besides the one just done).
    fn restart(&mut self, session: &Session, waiting: usize) {
        if waiting > 0 || !std::mem::take(&mut self.restart) {
            return;
        }
        if let Some((levers, months)) = self.table.take()
            && let Some(event) = self.effects(session, levers, months)
        {
            let _ = self.replies.send(Reply::Event(event));
        }
    }

    /// Stage S13.1: a new table makes any earlier one stale. The worker only copies the
    /// game; the table is computed on threads of its own (stage S14.3: every core but one,
    /// pausing between months while a forecast runs), so the next month never waits for it.
    fn effects(&mut self, session: &Session, levers: Vec<String>, months: u64) -> Option<EventData> {
        self.restart = false;
        let mine = self.generation.fetch_add(1, Ordering::SeqCst) + 1;
        self.table = Some((levers.clone(), months));
        let state = self.looks.state.load(Ordering::SeqCst);
        let fork = session.fork();
        if let Ok(mut table) = self.looks.table.lock() {
            *table = Some((mine, months, Vec::new(), false));
        }
        let (replies, generation, looks) =
            (self.replies.clone(), Arc::clone(&self.generation), Arc::clone(&self.looks));
        let alive = Alive::start(&self.looks);
        let spawned = std::thread::Builder::new().name("polisim-effects".to_string()).spawn(move || {
            let _alive = alive;
            lower_priority();
            let stale = || generation.load(Ordering::SeqCst) != mine;
            let stop = || {
                while looks.forecasting.load(Ordering::SeqCst) > 0 && !stale() {
                    std::thread::sleep(std::time::Duration::from_millis(2));
                }
                stale()
            };
            let sent = AtomicU64::new(0);
            let each = |effect: Effect| {
                let effect = rows_only(effect);
                if !stale() {
                    if let Ok(mut table) = looks.table.lock()
                        && let Some((g, _, found, _)) = table.as_mut()
                        && *g == mine
                    {
                        found.push(effect.clone());
                    }
                    sent.fetch_add(1, Ordering::SeqCst);
                    let event = EventData::Effect { generation: mine, effect: Box::new(effect) };
                    let _ = replies.send(Reply::Event(event));
                }
            };
            let finished = match fork {
                // A panic in the engine ends the table early, not the game.
                Ok(fork) => std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
                    let as_is = match looks.as_is(state, months) {
                        Some(outlook) => Ok(outlook),
                        None => match fork.run_until(&[], months, &stop) {
                            Ok(None) => return,
                            Ok(Some(outlook)) => {
                                looks.keep_as_is(state, months, &outlook);
                                Ok(outlook)
                            }
                            Err(e) => Err(e),
                        },
                    };
                    fork.effects_from(&as_is, &levers, months, effect_threads(), &stop, &each);
                }))
                .is_ok(),
                Err(e) => {
                    for lever in levers {
                        each(Effect { lever, step: 0.0, forecast: Err(e.clone()) });
                    }
                    true
                }
            };
            if !stale() {
                if let Ok(mut table) = looks.table.lock()
                    && let Some((g, _, _, complete)) = table.as_mut()
                    && *g == mine
                {
                    *complete = finished;
                }
                let count = sent.load(Ordering::SeqCst);
                let _ = replies.send(Reply::Event(EventData::EffectsDone { generation: mine, count }));
            }
        });
        spawned.err().map(|e| EventData::Failed(format!("cannot start the effects thread: {e}")))
    }

    /// Stage S14.3: a forecast on a thread of its own. The newest request wins: an older
    /// one, or one for a game since stepped, loaded or reloaded, stops at the next month
    /// and says nothing. It shares the "as is" branch with the effects table.
    fn forecast(
        &mut self,
        session: &Session,
        changes: &[(String, RawValue)],
        months: u64,
        tag: String,
    ) -> Option<EventData> {
        let (state, looks) = (self.looks.state.load(Ordering::SeqCst), Arc::clone(&self.looks));
        let ready = || session.fork().and_then(|fork| session.checked(changes).map(|c| (fork, c)));
        self.look_ahead(
            "forecast",
            |looks| &looks.forecast,
            ready,
            move |(fork, changes), stale| {
                let forecast = fork.forecast(looks.as_is(state, months), &changes, months, stale);
                if let Ok(Some(f)) = &forecast {
                    looks.keep_as_is(state, months, &f.as_is);
                }
                forecast
            },
            move |result| EventData::Forecast { tag, months, result },
        )
    }

    /// Runs a look ahead on a thread of its own: `ready` makes what it starts from here, `run`
    /// works it out there (`None` once it is told to stop), and `event` makes the answer to send.
    /// The newest of its kind wins, counted by `newest`: an older one, or one for a game since
    /// stepped, loaded or reloaded, stops at the next month and says nothing.
    fn look_ahead<R: Send + 'static, T: Send + 'static>(
        &self,
        name: &str,
        newest: fn(&Looks) -> &AtomicU64,
        ready: impl FnOnce() -> polisim_core::Result<R>,
        run: impl FnOnce(R, &(dyn Fn() -> bool + Sync)) -> polisim_core::Result<Option<T>> + Send + 'static,
        event: impl FnOnce(Result<Box<T>, String>) -> EventData + Send + 'static,
    ) -> Option<EventData> {
        let looks = Arc::clone(&self.looks);
        let mine = newest(&looks).fetch_add(1, Ordering::SeqCst) + 1;
        let from = match ready() {
            Ok(from) => from,
            Err(e) => return Some(event(Err(e.to_string()))),
        };
        let month = looks.month.load(Ordering::SeqCst);
        let running = Running::start(&looks);
        let alive = Alive::start(&looks);
        let replies = self.replies.clone();
        let spawned = std::thread::Builder::new().name(format!("polisim-{name}")).spawn(move || {
            let _running = running;
            let _alive = alive;
            let stale = || newest(&looks).load(Ordering::SeqCst) != mine || looks.month.load(Ordering::SeqCst) != month;
            let result = match std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| run(from, &stale))) {
                Ok(Ok(Some(found))) => Ok(Box::new(found)),
                Ok(Ok(None)) => return,
                Ok(Err(e)) => Err(e.to_string()),
                Err(_) => Err("internal error in the engine while looking ahead".to_string()),
            };
            if !stale() {
                let _ = replies.send(Reply::Event(event(result)));
            }
        });
        spawned.err().map(|e| EventData::Failed(format!("cannot start the {name} thread: {e}")))
    }

    /// Stage S35: next month as the game stands, with the changes waiting (bills, answers and
    /// parameters set), on a thread of its own: the newest request wins, and a month, a load or a
    /// reload stops it. It does not stop a forecast, nor a forecast it.
    fn next_month(&mut self, session: &Session, tag: String) -> Option<EventData> {
        self.look_ahead(
            "next-month",
            |looks| &looks.next_month,
            || session.fork(),
            |fork, stale| fork.run_into(&[], 1, stale),
            move |result| EventData::NextMonth { tag, result },
        )
    }

    /// Stage S28: what each answer to the question `dilemma` would do, on a thread of its own
    /// (see `Fork::answers`): the newest request wins, and a month, a load or a reload stops it.
    /// It counts as a forecast, so the effects table waits for it between months.
    fn answers(&mut self, session: &Session, dilemma: String, months: u64, tag: String) -> Option<EventData> {
        let asked = dilemma.clone();
        self.look_ahead(
            "answers",
            |looks| &looks.answers,
            || session.fork(),
            move |fork, stale| fork.answers(&asked, months, stale),
            move |result| EventData::Answers { tag, dilemma, asked: months, result },
        )
    }

    /// Stage S21: the last month run again, from where it stood before it, without the
    /// bills put in it, on a thread of its own (one month of the model, not counted by
    /// `is_busy`); its rows go to the interface unless another month, a load or a reload
    /// has come first. Nothing when no bill took effect in the month.
    /// Stage S23: and of a run of several months, from the copy kept before it: the months run
    /// again with the same commands but the bills, on the same thread, about 75 ms a month.
    fn without_bills(&mut self, session: &Session) {
        let ran = match self.before_run.take() {
            Some(before) => {
                let months = session.steps_done().saturating_sub(before.steps_done());
                session.months_without_bills(before).map(|run| (run, months))
            }
            None => session.last_month_without_bills().map(|run| (run, 1)),
        };
        let Some((mut run, months)) = ran else { return };
        let steps_done = session.steps_done();
        let month = self.looks.month.load(Ordering::SeqCst);
        let alive = Alive::start(&self.looks);
        let (replies, looks) = (self.replies.clone(), Arc::clone(&self.looks));
        let _ = std::thread::Builder::new().name("polisim-without-bills".to_string()).spawn(move || {
            let _alive = alive;
            lower_priority();
            let ran = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
                // Another month run, a load or a reload: the answer would be stale (stage S31:
                // asked within each month too).
                let stale = || looks.month.load(Ordering::SeqCst) != month;
                for _ in 0..months {
                    if stale() || !run.advance_until(&stale)? {
                        return Err(Error::Sim("stale".to_string()));
                    }
                }
                run.row_values().map(|values| run.row_names().iter().cloned().zip(values).collect::<Vec<_>>())
            }));
            if let Ok(Ok(rows)) = ran
                && looks.month.load(Ordering::SeqCst) == month
            {
                let _ = replies.send(Reply::Event(EventData::WithoutBills { steps_done, rows }));
            }
        });
    }

    /// Stage S14.3: a save keeps the effects table when it is complete and of the game as
    /// it is now.
    fn keep_table(&self, session: &mut Session) {
        let now = self.generation.load(Ordering::SeqCst);
        let table = self.looks.table.lock().ok().and_then(|t| t.clone());
        let table = table.filter(|(g, _, _, complete)| *g == now && *complete);
        session.keep_effects(table.map(|(_, months, effects, _)| (months, effects)));
    }

    /// Stage S14.3: a loaded game's saved effects table, sent as if just computed.
    fn saved_table(&mut self, session: &Session) {
        let Some((months, effects)) = session.effects_kept() else { return };
        let effects: Vec<Effect> = effects.iter().cloned().map(rows_only).collect();
        let mine = self.generation.fetch_add(1, Ordering::SeqCst) + 1;
        if let Ok(mut table) = self.looks.table.lock() {
            *table = Some((mine, *months, effects.clone(), true));
        }
        for effect in &effects {
            let event = EventData::Effect { generation: mine, effect: Box::new(effect.clone()) };
            let _ = self.replies.send(Reply::Event(event));
        }
        let count = effects.len() as u64;
        let _ = self.replies.send(Reply::Event(EventData::EffectsDone { generation: mine, count }));
    }
}

// ---------------------------------------------------------------------------- conversions

fn val(v: Val) -> Variant {
    match v {
        Val::I(x) => x.to_variant(),
        Val::F(x) => x.to_variant(),
        Val::B(x) => x.to_variant(),
    }
}

fn num(n: Num) -> Variant {
    match n {
        Num::Int(x) => match i64::try_from(x) {
            Ok(x) => x.to_variant(),
            Err(_) => (x as f64).to_variant(),
        },
        Num::Real(x) => x.to_variant(),
    }
}

fn opt_num(n: Option<Num>) -> Variant {
    n.map(num).unwrap_or_default()
}

fn toml_to_variant(value: &RawValue) -> Variant {
    match value {
        RawValue::String(s) => s.to_variant(),
        RawValue::Integer(i) => i.to_variant(),
        RawValue::Float(f) => f.to_variant(),
        RawValue::Boolean(b) => b.to_variant(),
        RawValue::Array(items) => {
            let mut array = VarArray::new();
            for item in items {
                array.push(&toml_to_variant(item));
            }
            array.to_variant()
        }
        RawValue::Table(table) => {
            let mut dict = VarDictionary::new();
            for (k, v) in table {
                dict.set(k.as_str(), &toml_to_variant(v));
            }
            dict.to_variant()
        }
        RawValue::Datetime(d) => d.to_string().to_variant(),
    }
}

/// A dictionary from name to value as parameters, or why one of them cannot be set.
fn raw_params(params: &VarDictionary) -> Result<Vec<(String, RawValue)>, String> {
    let raw = |(name, value): (Variant, Variant)| match raw_from_variant(&value) {
        Some(raw) => Ok((name.to_string(), raw)),
        None => Err(format!("parameter {name}: not a number or true/false")),
    };
    params.iter_shared().map(raw).collect()
}

fn raw_from_variant(value: &Variant) -> Option<RawValue> {
    match value.get_type() {
        VariantType::INT => Some(RawValue::Integer(value.to::<i64>())),
        VariantType::FLOAT => Some(RawValue::Float(value.to::<f64>())),
        VariantType::BOOL => Some(RawValue::Boolean(value.to::<bool>())),
        VariantType::STRING | VariantType::STRING_NAME => {
            let text = value.to::<GString>().to_string().replace(['_', ','], "");
            let text = text.trim();
            match text {
                "true" => Some(RawValue::Boolean(true)),
                "false" => Some(RawValue::Boolean(false)),
                _ => text
                    .parse::<i64>()
                    .map(RawValue::Integer)
                    .ok()
                    .or_else(|| text.parse::<f64>().ok().filter(|f| f.is_finite()).map(RawValue::Float)),
            }
        }
        _ => None,
    }
}

fn kind_name(kind: Kind) -> &'static str {
    kind.name()
}

fn catalogue_dict(catalogue: &Catalogue, model: Option<&Model>) -> VarDictionary {
    // Stage S21: a situation that is a threshold on one value says on which side it starts.
    let sides: BTreeMap<String, bool> =
        model.map(triggers).unwrap_or_default().into_iter().map(|t| (t.situation, t.above)).collect();
    // There are some 4,000 entries and most of their keys are empty: each starts as a copy of one
    // with nothing in it, which costs far less than setting every key of each.
    let mut blank = VarDictionary::new();
    for key in ["name", "kind", "type", "unit", "shown_unit", "entity", "label", "doc", "phase", "row", "from", "to"]
        .into_iter()
        .chain(["instrument", "group", "icon", "leaning", "situation", "trigger", "dilemma", "lag", "measure"])
    {
        blank.set(key, "");
    }
    for key in ["money", "has_range", "financial", "player", "plain"] {
        blank.set(key, false);
    }
    for key in ["dims", "inputs", "lagged_inputs"] {
        blank.set(key, &PackedStringArray::new());
    }
    let mut entries = VarArray::new();
    for e in &catalogue.entries {
        let mut d = blank.duplicate_shallow();
        let ty = match e.ty {
            Ty::Int => "int",
            Ty::Real => "real",
            Ty::Bool => "bool",
        };
        let trigger = match sides.get(&e.name) {
            Some(true) => "above",
            Some(false) => "below",
            None => "",
        };
        for (key, value) in [
            ("name", e.name.as_str()),
            ("kind", kind_name(e.kind)),
            ("type", ty),
            ("unit", &e.unit),
            ("shown_unit", &e.shown_unit),
            ("entity", e.entity.as_deref().unwrap_or_default()),
            ("label", &e.label),
            ("doc", &e.doc),
            ("phase", e.phase.as_deref().unwrap_or_default()),
            ("row", e.row.as_deref().unwrap_or_default()),
            ("from", e.from.as_deref().unwrap_or_default()),
            ("to", e.to.as_deref().unwrap_or_default()),
            ("instrument", e.instrument.as_deref().unwrap_or_default()),
            ("group", &e.group),
            ("icon", &e.icon),
            ("leaning", &e.leaning),
            ("situation", &e.situation),
            ("trigger", trigger),
            ("dilemma", &e.dilemma),
            ("lag", &e.lag),
            ("measure", &e.measure),
        ] {
            if !value.is_empty() {
                d.set(key, value);
            }
        }
        // Stage S23: the model says which values in no unit are plain numbers, not shares (`plain`).
        for (key, on) in [("money", e.money), ("financial", e.financial), ("player", e.player), ("plain", e.plain)] {
            if on {
                d.set(key, true);
            }
        }
        if let Some((lo, hi)) = e.range {
            d.set("min", lo);
            d.set("max", hi);
            d.set("has_range", true);
        }
        for (key, items) in [("dims", &e.dims), ("inputs", &e.inputs), ("lagged_inputs", &e.lagged_inputs)] {
            if !items.is_empty() {
                d.set(key, &strings(items));
            }
        }
        entries.push(&d.to_variant());
    }
    let mut sectors = VarArray::new();
    for s in &catalogue.sectors {
        let mut d = VarDictionary::new();
        d.set("name", s.name.as_str());
        d.set("label", s.label.as_str());
        d.set("inflows", &strings(&s.inflows));
        d.set("outflows", &strings(&s.outflows));
        d.set("accounts", &strings(&s.accounts));
        sectors.push(&d.to_variant());
    }
    let mut dims = VarArray::new();
    for x in &catalogue.dims {
        let mut d = VarDictionary::new();
        d.set("name", x.name.as_str());
        d.set("labels", &strings(&x.labels));
        d.set("members", &strings(&x.members)); // stage S35: the cabinet's posts by name
        dims.push(&d.to_variant());
    }
    // Stage S9.1: the questions put to the player, each with its answers in order.
    let mut dilemmas = VarArray::new();
    for x in &catalogue.dilemmas {
        let mut d = VarDictionary::new();
        d.set("name", x.name.as_str());
        d.set("label", x.label.as_str());
        d.set("doc", x.doc.as_str());
        d.set("again_after", x.again_after.unwrap_or(0));
        let mut options = VarArray::new();
        for o in &x.options {
            let mut option = VarDictionary::new();
            option.set("name", o.name.as_str());
            option.set("label", o.label.as_str());
            option.set("doc", o.doc.as_str());
            option.set("months", o.months.unwrap_or(0));
            options.push(&option.to_variant());
        }
        d.set("options", &options);
        dilemmas.push(&d.to_variant());
    }
    let mut out = VarDictionary::new();
    out.set("dilemmas", &dilemmas);
    out.set("id", catalogue.id.as_str());
    out.set("legislature", catalogue.legislature);
    out.set("capital", catalogue.capital.as_str());
    out.set("capital_spent", catalogue.capital_spent.as_str());
    out.set("dims", &dims);
    out.set("currency", catalogue.currency.as_str());
    out.set("minor", catalogue.minor);
    out.set("step_unit", catalogue.step_unit.as_str());
    out.set("instruments", &strings(&catalogue.instruments));
    out.set("entries", &entries);
    out.set("sectors", &sectors);
    out
}

fn strings(items: &[String]) -> PackedStringArray {
    let mut out = PackedStringArray::new();
    for item in items {
        out.push(item.as_str());
    }
    out
}

/// Stage S14.3: a route through the dependency graph, as {name, lagged} dictionaries.
fn links(route: &[Link]) -> VarArray {
    route
        .iter()
        .map(|l| {
            let mut d = VarDictionary::new();
            d.set("name", l.name.as_str());
            d.set("lagged", l.lagged);
            d.to_variant()
        })
        .collect()
}

fn explanation_dict(e: &Explanation) -> VarDictionary {
    let mut parts = VarArray::new();
    for p in &e.parts {
        let mut d = VarDictionary::new();
        d.set("label", p.label.as_str());
        d.set("symbol", p.symbol.clone().unwrap_or_default().as_str());
        d.set("lagged", p.lagged);
        d.set("effect", &opt_num(p.effect));
        d.set("now", &opt_num(p.now));
        d.set("before", &opt_num(p.before));
        parts.push(&d.to_variant());
    }
    let mut d = VarDictionary::new();
    d.set("name", e.name.as_str());
    d.set("kind", kind_name(e.kind));
    d.set("step", e.step as i64);
    d.set("entity", e.entity.clone().unwrap_or_default().as_str());
    d.set("now", &num(e.now));
    d.set("before", &num(e.before));
    d.set("change", &num(e.change));
    d.set("remainder", &num(e.remainder));
    d.set("exact", e.remainder.is_zero());
    d.set("note", e.note.clone().unwrap_or_default().as_str());
    d.set("parts", &parts);
    d
}

fn event_dict(event: EventData) -> VarDictionary {
    let mut d = VarDictionary::new();
    match event {
        EventData::Stepped { count } => {
            d.set("kind", "stepped");
            d.set("count", count as i64);
        }
        EventData::Failed(message) => {
            d.set("kind", "failed");
            d.set("error", message.as_str());
        }
        EventData::Explained { name, result } => {
            d.set("kind", "explained");
            d.set("name", name.as_str());
            match result {
                Ok(e) => d.set("explanation", &explanation_dict(&e)),
                Err(message) => d.set("error", message.as_str()),
            }
        }
        EventData::Saved { path, bytes } => {
            let error = pack::write(&path, &bytes).err().unwrap_or_default();
            // Stage S45: in a web browser, a save written by the engine reaches the browser's
            // storage only when Godot next writes a file there itself.
            #[cfg(target_family = "wasm")]
            if error.is_empty() {
                keep_user_files();
            }
            d.set("kind", "saved");
            d.set("path", path.to_string_lossy().as_ref());
            d.set("error", error.as_str());
        }
        EventData::Loaded { migration, missing_mods, error } => {
            d.set("kind", "loaded");
            d.set("error", error.unwrap_or_default().as_str());
            d.set("missing_mods", &strings(&missing_mods));
            // Stage S7.0: a save made with other model files, and what loading it did.
            d.set("migrated", migration.is_some());
            let m = migration.unwrap_or_default();
            d.set("carried", m.carried as i64);
            d.set("reset", &strings(&m.reset));
            d.set("clamped", &strings(&m.clamped));
            d.set("dropped", &strings(&m.dropped));
            let renamed: Vec<String> = m.renamed.iter().map(|(a, b)| format!("{a}\t{b}")).collect();
            d.set("renamed", &strings(&renamed));
        }
        EventData::Reloaded { reset, error } => {
            d.set("kind", "reloaded");
            d.set("reset", &strings(&reset));
            d.set("error", error.unwrap_or_default().as_str());
        }
        EventData::Forecast { tag, months, result } => {
            d.set("kind", "forecast");
            d.set("tag", tag.as_str());
            d.set("months", months as i64);
            look_ahead(&mut d, result.as_deref().map_err(String::as_str));
        }
        EventData::NextMonth { tag, result } => {
            // Stage S35: `rows` (each result row's value) and `cells` (each value of one short
            // dimension), as `latest()` and `cells()` give them, a month from now.
            d.set("kind", "next_month");
            d.set("tag", tag.as_str());
            let mut rows = VarDictionary::new();
            let mut cells = VarDictionary::new();
            if let Ok(outlook) = &result {
                for (name, x) in &outlook.rows {
                    rows.set(name.as_str(), &val(*x));
                }
                for (name, x) in &outlook.cells {
                    cells.set(name.as_str(), &PackedFloat64Array::from(x.as_slice()));
                }
            }
            d.set("rows", &rows);
            d.set("cells", &cells);
            d.set("error", result.err().unwrap_or_default().as_str());
        }
        EventData::Answers { tag, dilemma, asked, result } => {
            // Stage S28: `rows`, each row name to one value per answer, in the answers' order.
            // Stage S38: `none`, each row name to its value with the question left unanswered.
            d.set("kind", "answers");
            d.set("tag", tag.as_str());
            d.set("dilemma", dilemma.as_str());
            d.set("asked", asked as i64);
            let mut rows = VarDictionary::new();
            let mut whatever = VarDictionary::new();
            if let Ok(answers) = &result {
                d.set("months", answers.months as i64);
                d.set("next", answers.next.as_str());
                if let Some(first) = answers.outlooks.first() {
                    for (i, (name, _)) in first.rows.iter().enumerate() {
                        let values: VarArray = answers.outlooks.iter().map(|o| val(o.rows[i].1)).collect();
                        rows.set(name.as_str(), &values);
                    }
                }
                if let Some(none) = &answers.none {
                    for (name, value) in &none.rows {
                        whatever.set(name.as_str(), &val(*value));
                    }
                }
            } else {
                d.set("months", 0i64);
                d.set("next", "");
            }
            d.set("rows", &rows);
            d.set("none", &whatever);
            d.set("error", result.as_ref().err().map(String::as_str).unwrap_or_default());
        }
        EventData::Effect { effect, .. } => {
            d.set("kind", "effects");
            d.set("lever", effect.lever.as_str());
            d.set("step", effect.step);
            let message = effect.forecast.as_ref().err().map(|e| e.to_string()).unwrap_or_default();
            look_ahead(&mut d, effect.forecast.as_ref().map_err(|_| message.as_str()));
        }
        EventData::EffectsDone { count, .. } => {
            d.set("kind", "effects_done");
            d.set("count", count as i64);
        }
        EventData::Records { tag, result } => {
            d.set("kind", "records");
            d.set("tag", tag.as_str());
            let mut records = VarArray::new();
            for r in result.as_deref().unwrap_or_default() {
                let mut x = VarDictionary::new();
                x.set("id", r.id as i64);
                x.set("weight", r.weight);
                for (name, value) in &r.values {
                    x.set(name.as_str(), &val(*value));
                }
                records.push(&x.to_variant());
            }
            d.set("records", &records);
            d.set("error", result.err().unwrap_or_default().as_str());
        }
        EventData::WithoutBills { steps_done, rows } => {
            d.set("kind", "without_bills");
            d.set("steps_done", steps_done as i64);
            let mut values = VarDictionary::new();
            for (name, value) in rows {
                values.set(name.as_str(), &val(value));
            }
            d.set("rows", &values);
        }
    }
    // Stage S13.1: the S13 client reads `type`; earlier clients read `kind`.
    let kind = d.get("kind").unwrap_or_default();
    d.set("type", &kind);
    d
}

/// Stage S13.1: a forecast's `rows` (row name to `[as_is, changed]`), `cells` (name to
/// `{as_is, changed}`) and `error` ("" when it ran; otherwise the rest is empty).
fn look_ahead(d: &mut VarDictionary, result: Result<&Forecast, &str>) {
    let mut rows = VarDictionary::new();
    let mut cells = VarDictionary::new();
    if let Ok(f) = result {
        let (a, b): (&Outlook, &Outlook) = (&f.as_is, &f.changed);
        for ((name, x), (_, y)) in a.rows.iter().zip(&b.rows) {
            let pair: VarArray = [val(*x), val(*y)].into_iter().collect();
            rows.set(name.as_str(), &pair);
        }
        for ((name, x), (_, y)) in a.cells.iter().zip(&b.cells) {
            let mut pair = VarDictionary::new();
            pair.set("as_is", &PackedFloat64Array::from(x.as_slice()));
            pair.set("changed", &PackedFloat64Array::from(y.as_slice()));
            cells.set(name.as_str(), &pair);
        }
    }
    d.set("rows", &rows);
    d.set("cells", &cells);
    d.set("error", result.err().unwrap_or_default());
}

// ---------------------------------------------------------------------------- the class

/// One game. Create it with `PoliSim.new()`, then call `open()`.
#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct PoliSim {
    requests: Option<Sender<Request>>,
    replies: Option<Receiver<Reply>>,
    thread: Option<JoinHandle<()>>,
    outstanding: Arc<AtomicUsize>,
    /// Stage S13.1: bumped whenever effects already computed go stale.
    generation: Arc<AtomicU64>,
    /// Stage S14.3: what the forecast and effects threads share; a new one for each game.
    looks: Arc<Looks>,
    model: Option<Arc<Model>>,
    catalogue: Option<Catalogue>,
    play: VarDictionary,
    /// Stage S29: what checking the scenario's `[play]` left out (play.rs), shown with the
    /// mods' notes.
    play_notes: Vec<String>,
    /// Stage S35: the mods the scenario's `[play]` adds (the cabinet), as folders made whole.
    play_mods: Vec<PathBuf>,
    scenario_name: String,
    view: View,
    /// Lever changes shown in the mirror that the worker has yet to confirm.
    unseen: Unseen,
    /// The saves asked for whose files are not written yet: [`PoliSim::poll`] writes them.
    unwritten: Vec<PathBuf>,
    /// The game being made ready ([`PoliSim::prepare`]), with what it is ([`game_key`]).
    prepared: Option<(String, JoinHandle<polisim_core::Result<Session>>)>,
    base: Base<RefCounted>,
}

#[godot_api]
impl IRefCounted for PoliSim {
    fn init(base: Base<RefCounted>) -> Self {
        PoliSim {
            requests: None,
            replies: None,
            thread: None,
            outstanding: Arc::new(AtomicUsize::new(0)),
            generation: Arc::new(AtomicU64::new(0)),
            looks: Arc::new(Looks::default()),
            model: None,
            catalogue: None,
            play: VarDictionary::new(),
            play_notes: Vec::new(),
            play_mods: Vec::new(),
            scenario_name: String::new(),
            view: View::default(),
            unseen: Unseen::default(),
            unwritten: Vec::new(),
            prepared: None,
            base,
        }
    }
}

impl Drop for PoliSim {
    fn drop(&mut self) {
        self.close();
    }
}

impl PoliSim {
    fn close(&mut self) {
        self.requests = None; // ends the worker's loop
        // Stage S14.3: forecasts and effects still running for this game stop.
        self.generation.fetch_add(1, Ordering::SeqCst);
        self.looks.month.fetch_add(1, Ordering::SeqCst);
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
        // The worker may have started one more look ahead while it finished its last request:
        // that one is told to stop too, and none is left running when the game has closed.
        self.generation.fetch_add(1, Ordering::SeqCst);
        self.looks.month.fetch_add(1, Ordering::SeqCst);
        wait_for_looks(&self.looks, std::time::Duration::from_secs(10));
        // A save asked for just before the game closed is written all the same.
        for reply in self.replies.take().iter().flat_map(|r| r.try_iter()) {
            if let Reply::Event(e @ EventData::Saved { .. }) = reply {
                event_dict(e);
            }
        }
        self.unwritten.clear();
    }

    fn send(&mut self, request: Request) -> bool {
        let Some(requests) = &self.requests else { return false };
        self.outstanding.fetch_add(1, Ordering::SeqCst);
        if requests.send(request).is_err() {
            self.outstanding.fetch_sub(1, Ordering::SeqCst);
            return false;
        }
        self.unseen.sent += 1;
        true
    }

    fn row_value(map: &BTreeMap<String, Val>, name: &str) -> Variant {
        map.get(name).copied().map(val).unwrap_or_default()
    }
}

#[godot_api]
impl PoliSim {
    /// Starts a new game from a scenario file. Returns an error message, or "" on success.
    #[func]
    fn open(&mut self, scenario_path: GString) -> GString {
        self.open_with_mods(scenario_path, PackedStringArray::new())
    }

    /// Stage S7.1: starts a game with mods the player chose (folders), after the scenario's
    /// own. Returns "" or the reason it could not start.
    #[func]
    fn open_with_mods(&mut self, scenario_path: GString, mods: PackedStringArray) -> GString {
        self.open_game(scenario_path, mods, GString::new())
    }

    /// Stage S7.4: as `open_with_mods`, with the game's words in `language` (a code from
    /// the model's `text/` folder; "" for the model's own).
    #[func]
    fn open_game(&mut self, scenario_path: GString, mods: PackedStringArray, language: GString) -> GString {
        self.start_game(scenario_path, mods, language, None, &[])
    }

    /// Stage S32: as `open_game`, with a seed of the game's own (any whole number; its 64 bits
    /// are the seed), so that its chance events fall in other months. The save keeps it.
    #[func]
    fn open_seeded(
        &mut self,
        scenario_path: GString,
        mods: PackedStringArray,
        language: GString,
        seed: i64,
    ) -> GString {
        self.start_game(scenario_path, mods, language, Some(seed as u64), &[])
    }

    /// Stage S33: as `open_seeded` (`seed` null for the scenario's), with parameters set beyond
    /// the scenario's own: the pledges a player makes, `{"pledge_waiting_list": true}`. The
    /// save keeps them.
    #[func]
    fn open_with_params(
        &mut self,
        scenario_path: GString,
        mods: PackedStringArray,
        language: GString,
        seed: Variant,
        params: VarDictionary,
    ) -> GString {
        let seed = (!seed.is_nil()).then(|| seed.to::<i64>() as u64);
        let given = match raw_params(&params) {
            Ok(given) => given,
            Err(why) => return why.as_str().into(),
        };
        self.start_game(scenario_path, mods, language, seed, &given)
    }

    /// The mods a game of the scenario at `path` runs with: the player's `mods`, then (stage S35)
    /// those its `[play]` adds (the cabinet, `[play.cabinet] mod`). A scripted run of the
    /// scenario has none.
    fn mods_with(&mut self, path: &Path, mods: &PackedStringArray) -> Vec<PathBuf> {
        let mut mods: Vec<PathBuf> = mods.as_slice().iter().map(|m| PathBuf::from(m.to_string())).collect();
        self.play_mods = play_mods(path);
        for dir in &self.play_mods {
            if !mods.iter().any(|m| m.canonicalize().is_ok_and(|m| &m == dir)) {
                mods.push(dir.clone());
            }
        }
        mods
    }

    /// Makes ready the game that `open_with_params` with the same arguments then opens at once:
    /// its files are read now, and the rest is done on a thread while the interface goes on
    /// (`is_prepared`). What is wrong with it is said when it is opened.
    #[func]
    fn prepare(&mut self, scenario_path: GString, mods: PackedStringArray, seed: Variant, params: VarDictionary) {
        let path = PathBuf::from(scenario_path.to_string());
        let mods = self.mods_with(&path, &mods);
        let seed = (!seed.is_nil()).then(|| seed.to::<i64>() as u64);
        let params = raw_params(&params).unwrap_or_default();
        let wanted = game_key(&path, &mods, seed, &params);
        self.prepared = None;
        let Ok(scenario) = scenario_read(&path, &mods) else { return };
        self.prepared = std::thread::Builder::new()
            .name("polisim-open".to_string())
            .spawn(move || Session::open_loaded(&path, &mods, scenario, seed, &params))
            .ok()
            .map(|thread| (wanted, thread));
    }

    /// Whether the game `prepare` was asked for can be opened without a wait.
    #[func]
    fn is_prepared(&self) -> bool {
        self.prepared.as_ref().is_none_or(|(_, thread)| thread.is_finished())
    }

    /// Starts a game: the scenario's seed when `seed` is `None`, and its parameters with
    /// `params` laid over them.
    fn start_game(
        &mut self,
        scenario_path: GString,
        mods: PackedStringArray,
        language: GString,
        seed: Option<u64>,
        params: &[(String, RawValue)],
    ) -> GString {
        self.close();
        let path = PathBuf::from(scenario_path.to_string());
        let mods = self.mods_with(&path, &mods);
        let wanted = game_key(&path, &mods, seed, params);
        let prepared = self.prepared.take().filter(|(key, _)| *key == wanted).and_then(|(_, t)| t.join().ok());
        let opened = prepared.unwrap_or_else(|| {
            scenario_read(&path, &mods).and_then(|s| Session::open_loaded(&path, &mods, s, seed, params))
        });
        let mut session = match opened {
            Ok(s) => s,
            Err(e) => return e.to_string().as_str().into(),
        };
        if !language.is_empty()
            && let Err(e) = session.set_language(&language.to_string())
        {
            return e.to_string().as_str().into();
        }
        self.scenario_name = session.scenario().name.clone();
        // Stage S29: the `[play]` the client reads, in the language chosen, held to the shapes it
        // reads (play.rs); what does not fit is left out and said.
        let mut checked = session.scenario().play.clone();
        let mut file = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        if !language.is_empty() {
            // A language's text file may replace `[play]` keys (docs/spec/08-text.md).
            file = format!("{file} (or its text in {language})");
        }
        let model = session.model();
        let known = |name: &str| play::known(model, name);
        let places = play::Places {
            scenario_dir: path.parent().map(PathBuf::from).unwrap_or_default(),
            model_root: model.root.clone(),
            known: &known,
        };
        self.play_notes = play::mend(&mut checked, &file, &places);
        let mut play = VarDictionary::new();
        for (k, v) in &checked {
            play.set(k.as_str(), &toml_to_variant(v));
        }
        self.play = play;
        let info = model_info(&session);
        self.model = Some(info.model);
        self.catalogue = Some(info.catalogue);
        self.view = view_of(&session);
        self.unseen = Unseen::default();
        self.looks = Arc::new(Looks::default());
        let looks = Arc::clone(&self.looks);
        let (request_tx, request_rx) = channel();
        let (reply_tx, reply_rx) = channel();
        let outstanding = Arc::clone(&self.outstanding);
        outstanding.store(0, Ordering::SeqCst);
        // A new game makes any table still being computed for the old one stale.
        self.generation.fetch_add(1, Ordering::SeqCst);
        let generation = Arc::clone(&self.generation);
        let spawned = std::thread::Builder::new()
            .name("polisim-simulation".to_string())
            .spawn(move || worker(session, request_rx, reply_tx, outstanding, generation, looks));
        match spawned {
            Ok(handle) => {
                self.thread = Some(handle);
                self.requests = Some(request_tx);
                self.replies = Some(reply_rx);
                GString::new()
            }
            Err(e) => format!("cannot start the simulation thread: {e}").as_str().into(),
        }
    }

    /// True while requests are still being worked on.
    #[func]
    fn is_busy(&self) -> bool {
        self.outstanding.load(Ordering::SeqCst) > 0
    }

    /// Applies finished work to the mirror and returns what happened, as a list of
    /// dictionaries with a "kind" key: stepped, failed, explained, saved, loaded, reloaded.
    #[func]
    fn poll(&mut self) -> VarArray {
        let mut events = VarArray::new();
        let Some(replies) = &self.replies else { return events };
        let mut out = Vec::new();
        // Stage S14.3: updates are applied in the order sent, so all state is in place
        // before any event is returned.
        while let Ok(reply) = replies.try_recv() {
            match reply {
                Reply::Update(u) => self.unseen.answer(&mut self.view, *u),
                Reply::Model(info) => {
                    self.model = Some(info.model);
                    self.catalogue = Some(info.catalogue);
                }
                Reply::Event(e) => out.push(e),
            }
        }
        let now = self.generation.load(Ordering::SeqCst);
        for e in out {
            // Stage S13.1: effects of a game since stepped, loaded or reloaded are dropped.
            if let EventData::Effect { generation, .. } | EventData::EffectsDone { generation, .. } = &e
                && *generation != now
            {
                continue;
            }
            match &e {
                EventData::Saved { path, .. } => {
                    if let Some(i) = self.unwritten.iter().position(|p| p == path) {
                        self.unwritten.remove(i);
                    }
                }
                EventData::Failed(_) => self.unwritten.clear(), // a save may be what failed
                _ => {}
            }
            events.push(&event_dict(e).to_variant());
        }
        events
    }

    /// Runs `steps` steps on the worker thread. Results arrive through `poll()`.
    #[func]
    fn advance(&mut self, steps: i64) -> bool {
        self.send(Request::Step(steps.max(0) as u64))
    }

    /// Schedules a lever change for the next step. Money in major units. Returns an error
    /// message, or "" if the change was accepted.
    #[func]
    fn set_lever(&mut self, name: GString, value: Variant) -> GString {
        let Some(model) = &self.model else { return "no game is open".into() };
        let name = name.to_string();
        let Some(raw) = raw_from_variant(&value) else { return "not a number or true/false".into() };
        match check_lever(model, &name, &raw) {
            Ok(checked) => {
                if let Some(refused) = refusal(model, &self.view, &name, checked) {
                    return refused.as_str().into();
                }
                if self.send(Request::SetLever(name.clone(), raw)) {
                    self.unseen.lever(&mut self.view, &name, Some(checked));
                }
                GString::new()
            }
            Err(e) => e.to_string().as_str().into(),
        }
    }

    /// Stage S12.4: what changing `name` to `value` next month would cost in political
    /// capital, as the engine will reckon it (-1 when it would be no bill: no capital, no
    /// leaning, no change, or a value the lever cannot take).
    #[func]
    fn bill_cost(&self, name: GString, value: Variant) -> f64 {
        let (Some(model), Some((bill, swing))) = (&self.model, self.view.capital_prices) else { return -1.0 };
        let name = name.to_string();
        let Some(raw) = raw_from_variant(&value) else { return -1.0 };
        let Some(d) = model.sym_index.get(&name).map(|&i| &model.symbols[i]) else { return -1.0 };
        let (Ok(new), Some(&old)) = (check_lever(model, &name, &raw), self.view.latest.get(&name)) else {
            return -1.0;
        };
        if d.spec.get("leaning").is_none() || new == old {
            return -1.0;
        }
        // Stage S35: times the lever's `capital_factor` (a minister's part), as the engine reckons it.
        // Stage S49.6: and times a taboo's `capital` when the change crosses its line.
        let cost = polisim_core::bill_cost(bill, swing, d, new, old);
        self.view.chamber.as_ref().map_or(cost, |c| c.price_bill(cost, d, new, old))
    }

    /// Stage S49.6: the National Taboos, each a dictionary: `name`, `label`, `doc`, `issue`, and
    /// with a line `lever`, `at`, `above` (true when the line is crossed above `at`) and `capital`
    /// (what a bill that crosses it costs, as a multiple); the rest of its declaration as written
    /// (`weight`, `blow`, `figure`, `fading`, `points`).
    #[func]
    fn taboos(&self) -> VarArray {
        let mut out = VarArray::new();
        let Some(model) = &self.model else { return out };
        for t in &model.taboos {
            let mut d = VarDictionary::new();
            for (key, value) in &t.spec {
                if key != "line" {
                    d.set(key.as_str(), &toml_to_variant(value));
                }
            }
            d.set("name", t.name.as_str());
            d.set("label", t.label.as_str());
            d.set("doc", t.doc.as_str());
            d.set("issue", t.issue.as_str());
            if let Some(line) = t.line {
                d.set("lever", model.symbols[line.lever].name.as_str());
                d.set("at", line.at);
                d.set("above", line.above);
                d.set("capital", line.capital);
            }
            out.push(&d.to_variant());
        }
        out
    }

    /// Stage S35: the name of the value that scales the cost of `lever`'s bills (its
    /// `capital_factor`, such as a minister's), or "" when none does.
    #[func]
    fn capital_factor(&self, lever: GString) -> GString {
        let Some(model) = &self.model else { return GString::new() };
        let name = lever.to_string();
        let factor = model.sym(&name).and_then(|d| d.spec.get("capital_factor")).and_then(|v| v.as_str());
        factor.unwrap_or_default().into()
    }

    /// Stage S13.1: what the legislature would do with a change of `lever` to `value` next
    /// month, after the changes already waiting, answered at once from the mirror: `bill`,
    /// `votes_for`, `seats`, `passes` (the vote would carry), `cost` (-1 without capital or
    /// when it is no bill) and `affordable` (the capital less the waiting bills' costs
    /// covers it). Empty when the lever or value is not valid.
    #[func]
    fn vote_preview(&self, lever: GString, value: Variant) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(model) = &self.model else { return d };
        let name = lever.to_string();
        let Some(raw) = raw_from_variant(&value) else { return d };
        let Ok(new) = check_lever(model, &name, &raw) else { return d };
        let decl = &model.symbols[model.sym_index[&name]];
        let spent = model.legislature.and_then(|l| l.capital).is_some_and(|c| model.symbols[c.spent].name == name);
        if spent || decl.spec.contains_key("dilemma") {
            return d;
        }
        let preview = match &self.view.chamber {
            Some(chamber) => {
                chamber.preview(model, &name, new, |l| self.view.latest.get(l).copied(), &self.view.pending)
            }
            None => polisim_core::VotePreview::none(),
        };
        d.set("bill", preview.bill);
        d.set("votes_for", preview.votes_for);
        d.set("seats", preview.seats);
        d.set("passes", preview.passes);
        d.set("cost", preview.cost.unwrap_or(-1.0));
        d.set("affordable", preview.affordable);
        // Stage S36: the leading bloc's members who would vote against it (`votes_for` leaves them out).
        d.set("rebels", preview.rebels);
        // Stage S21: each bloc, as the catalogue names the legislature's dimension's members,
        // with its seats and whether it votes for the bill.
        if let (Some(chamber), Some(legislature)) = (&self.view.chamber, model.legislature) {
            let dim = model.symbols[legislature.seats].dims.first().map(|i| model.dims[*i].name.as_str());
            let catalogue = self.catalogue.as_ref();
            let labels =
                catalogue.and_then(|c| c.dims.iter().find(|x| Some(x.name.as_str()) == dim)).map(|x| &x.labels);
            let mut blocs = VarArray::new();
            for (b, aye) in preview.ayes.iter().enumerate() {
                let mut x = VarDictionary::new();
                x.set("label", labels.and_then(|l| l.get(b)).map(String::as_str).unwrap_or_default());
                x.set("seats", chamber.seats.get(b).copied().unwrap_or(0));
                x.set("aye", *aye);
                blocs.push(&x.to_variant());
            }
            d.set("blocs", &blocs);
        }
        d
    }

    /// Stage S13.1: runs the game `months` ahead as it is and with `changes` (lever name to
    /// value, as typed) besides, applied directly; the answer arrives as a "forecast" event
    /// with this `tag`.
    #[func]
    fn request_forecast(&mut self, changes: VarDictionary, months: i64, tag: GString) -> bool {
        let changes = changes
            .iter_shared()
            .map(|(k, v)| (k.to_string(), raw_from_variant(&v).unwrap_or_else(|| RawValue::String(v.to_string()))))
            .collect();
        self.send(Request::Forecast(changes, months.max(0) as u64, tag.to_string()))
    }

    /// Stage S28: what each answer to the question `dilemma`, open now, would do: an "answers"
    /// event with this `tag`, `dilemma`, `asked` (`months`), `months` (the months run: fewer
    /// where a question would stop the game first, 0 when another question waits now), `next`
    /// (that question, "" when every month ran), `rows` (each result row to an array of one
    /// value per answer, in order, as `latest()` gives them) and `error` ("" when it ran).
    /// Stage S35: next month as the game stands, with the changes waiting: a "next_month" event
    /// with this `tag`, its `rows`, `cells` and `error` ("" when it ran).
    #[func]
    fn request_next_month(&mut self, tag: GString) -> bool {
        self.send(Request::NextMonth(tag.to_string()))
    }

    #[func]
    fn request_answers(&mut self, dilemma: GString, months: i64, tag: GString) -> bool {
        self.send(Request::Answers(dilemma.to_string(), months.max(0) as u64, tag.to_string()))
    }

    /// Stage S13.1: the effects table: one "effects" event per lever (each nudged one step,
    /// `months` ahead), computed off the worker, then "effects_done". A month, a load, a
    /// reload or a new table makes it stale: what is left of it is dropped.
    #[func]
    fn request_effects(&mut self, levers: PackedStringArray, months: i64) -> bool {
        self.request_effects_first(PackedStringArray::new(), levers, months)
    }

    /// Stage S14.3: as `request_effects`, doing the levers in `first` (those also in
    /// `levers`, in their order) before the rest; for the policy under the pointer.
    #[func]
    fn request_effects_first(&mut self, first: PackedStringArray, levers: PackedStringArray, months: i64) -> bool {
        let levers: Vec<String> = levers.as_slice().iter().map(|l| l.to_string()).collect();
        let mut order: Vec<String> =
            first.as_slice().iter().map(|l| l.to_string()).filter(|l| levers.contains(l)).collect();
        for lever in levers {
            if !order.contains(&lever) {
                order.push(lever);
            }
        }
        self.send(Request::Effects(order, months.max(0) as u64))
    }

    /// Stage S14.3: every value a change in `from` reaches through the model's formulas,
    /// nearest first, each as {name, lagged} (lagged: the route found passes a lag, so the
    /// change shows there a month or more later). Empty for an unknown name. Answered at
    /// once from the catalogue.
    #[func]
    fn reach(&self, from: GString) -> VarArray {
        let Some(catalogue) = &self.catalogue else { return VarArray::new() };
        links(&catalogue.reach(&from.to_string()))
    }

    /// Stage S14.3: a shortest chain of values from `from` to `to`, each reading the one
    /// before it, both ends included, each as {name, lagged} (lagged: the link into it is
    /// through a lag). Empty when `to` cannot be reached.
    #[func]
    fn path(&self, from: GString, to: GString) -> VarArray {
        let Some(catalogue) = &self.catalogue else { return VarArray::new() };
        links(&catalogue.path(&from.to_string(), &to.to_string()))
    }

    /// Stage S13.1: up to `count` records of `entity` for which `where_row` is true ("" for
    /// all), each with id, weight and the latest value of each of `columns`, as a "records"
    /// event with this `tag`.
    #[func]
    fn request_records(
        &mut self,
        entity: GString,
        where_row: GString,
        count: i64,
        columns: PackedStringArray,
        tag: GString,
    ) -> bool {
        let columns = columns.as_slice().iter().map(|c| c.to_string()).collect();
        let count = usize::try_from(count.max(0)).unwrap_or(usize::MAX);
        self.send(Request::Records(entity.to_string(), where_row.to_string(), count, columns, tag.to_string()))
    }

    /// Stage S33: sets parameters from the next month on (a dictionary from name to value),
    /// as the pledges of a new term do. Returns "" when sent, else why not.
    #[func]
    fn set_params(&mut self, params: VarDictionary) -> GString {
        let given = match raw_params(&params) {
            Ok(given) => given,
            Err(why) => return why.as_str().into(),
        };
        if self.send(Request::SetParams(given)) { GString::new() } else { "no game is open".into() }
    }

    #[func]
    fn cancel_lever(&mut self, name: GString) {
        let name = name.to_string();
        if self.send(Request::CancelLever(name.clone())) {
            self.unseen.lever(&mut self.view, &name, None);
        }
    }

    /// Asks why `name` changed in the last step; the answer arrives as an "explained" event.
    #[func]
    fn request_explanation(&mut self, name: GString) -> bool {
        self.send(Request::Explain(name.to_string()))
    }

    #[func]
    fn save_game(&mut self, path: GString) -> bool {
        let path = PathBuf::from(path.to_string());
        let asked = self.send(Request::Save(path.clone()));
        if asked {
            self.unwritten.push(path);
        }
        asked
    }

    #[func]
    fn load_game(&mut self, path: GString) -> bool {
        let path = PathBuf::from(path.to_string());
        let held = if self.unwritten.contains(&path) { Held::JustSaved } else { Held::Read(pack::read(&path)) };
        self.send(Request::Load(path, held))
    }

    /// Reads the model files again and continues on the changed model.
    #[func]
    fn reload_model(&mut self) -> bool {
        self.send(Request::Reload)
    }

    // ---------------------------------------------------------------- reading

    #[func]
    fn engine_version(&self) -> GString {
        polisim_core::VERSION.into()
    }

    /// Stage S7.1: the scenarios a player can start under `base`
    /// (`base/models/*/scenarios/*.toml` with a `[play] title`), each as path, title,
    /// country, start and the id of its model, ordered by path.
    #[func]
    fn scenarios(&self, base: GString) -> VarArray {
        let mut found = Vec::new();
        let models = PathBuf::from(base.to_string()).join("models");
        for model in std::fs::read_dir(&models).into_iter().flatten().flatten() {
            for file in std::fs::read_dir(model.path().join("scenarios")).into_iter().flatten().flatten() {
                let path = file.path();
                if path.extension().is_some_and(|e| e == "toml")
                    && let Some(entry) = scenario_entry(&path)
                {
                    found.push((path, entry));
                }
            }
        }
        found.sort_by(|a, b| a.0.cmp(&b.0));
        found.into_iter().map(|(_, entry)| entry.to_variant()).collect()
    }

    /// Stage S7.1: the mods in these folders (each mod a folder with `mod.toml`), as path,
    /// id, name, version, description and model; a mod whose `mod.toml` cannot be read is
    /// listed with its error.
    #[func]
    fn mods(&self, folders: PackedStringArray) -> VarArray {
        let mut found = Vec::new();
        for folder in folders.as_slice() {
            for dir in std::fs::read_dir(folder.to_string()).into_iter().flatten().flatten() {
                let dir = dir.path();
                if !dir.join("mod.toml").is_file() {
                    continue;
                }
                let mut d = VarDictionary::new();
                d.set("path", dir.to_string_lossy().as_ref());
                match polisim_core::read_mod(&dir) {
                    Ok((info, _, _)) => {
                        d.set("id", info.id.as_str());
                        d.set("name", info.name.as_str());
                        d.set("version", info.version.as_str());
                        d.set("description", info.description.as_str());
                        d.set("model", info.model.as_deref().unwrap_or(""));
                        d.set("error", "");
                    }
                    Err(e) => {
                        let name = dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                        d.set("id", name.as_str());
                        d.set("name", name.as_str());
                        d.set("error", e.to_string().as_str());
                    }
                }
                found.push((dir, d));
            }
        }
        found.sort_by(|a, b| a.0.cmp(&b.0));
        found.into_iter().map(|(_, d)| d.to_variant()).collect()
    }

    /// Stage S7.1: the mods this game runs with, in order, as id, name, version and the
    /// notes their loading made.
    #[func]
    fn active_mods(&self) -> VarArray {
        let Some(model) = &self.model else { return VarArray::new() };
        model
            .mods
            .iter()
            .map(|m| {
                let mut d = VarDictionary::new();
                d.set("id", m.id.as_str());
                d.set("name", m.name.as_str());
                d.set("version", m.version.as_str());
                // Stage S35: true for a mod the scenario adds (the cabinet): part of the game.
                d.set("play", m.dir.canonicalize().is_ok_and(|dir| self.play_mods.contains(&dir)));
                d.to_variant()
            })
            .collect()
    }

    /// Stage S7.1: what loading the mods is worth telling the player.
    #[func]
    fn mod_notes(&self) -> PackedStringArray {
        let Some(model) = &self.model else { return PackedStringArray::new() };
        // Stage S29: and what checking the scenario's `[play]` left out.
        let notes: Vec<String> = model.mod_notes.iter().chain(&self.play_notes).cloned().collect();
        strings(&notes)
    }

    #[func]
    fn scenario_name(&self) -> GString {
        self.scenario_name.as_str().into()
    }

    /// The scenario's `[play]` table: country name, start date, government sector, etc.
    #[func]
    fn play_settings(&self) -> VarDictionary {
        self.play.clone()
    }

    /// Everything the interface needs to know about the model: see `describe.rs`.
    #[func]
    fn catalogue(&self) -> VarDictionary {
        let model = self.model.as_deref();
        self.catalogue.as_ref().map(|c| catalogue_dict(c, model)).unwrap_or_default()
    }

    #[func]
    fn steps_done(&self) -> i64 {
        self.view.steps_done as i64
    }

    /// The error that stopped the run, or "".
    #[func]
    fn failure(&self) -> GString {
        self.view.failed.clone().unwrap_or_default().as_str().into()
    }

    /// A result of the last step by row name, or a lever's setting; null if unknown.
    #[func]
    fn latest(&self, row: GString) -> Variant {
        Self::row_value(&self.view.latest, &row.to_string())
    }

    /// The same result one step earlier.
    #[func]
    fn previous(&self, row: GString) -> Variant {
        Self::row_value(&self.view.previous, &row.to_string())
    }

    /// Format 1: a one-dimensional value's cells after the last step, with the cells one
    /// step earlier (empty before the second step), the dimension's name and its members'
    /// labels. Empty if the value is unknown, has other than one dimension or more than 64
    /// cells, or no step has run.
    #[func]
    fn cells(&self, name: GString) -> VarDictionary {
        let mut d = VarDictionary::new();
        let name = name.to_string();
        let Some((now, before)) = self.view.cells.get(&name) else { return d };
        let catalogue = self.catalogue.as_ref();
        // Stage S31: an entry with no dimension (a model reloaded, its catalogue in before the
        // month's cells) gives no dimension, not a panic.
        let dim =
            catalogue.and_then(|c| c.entries.iter().find(|e| e.name == name)).and_then(|e| e.dims.first().cloned());
        let labels = dim.as_ref().and_then(|n| catalogue.and_then(|c| c.dims.iter().find(|x| &x.name == n)));
        d.set("values", &PackedFloat64Array::from(now.as_slice()));
        d.set("previous", &PackedFloat64Array::from(before.as_slice()));
        d.set("dim", dim.unwrap_or_default().as_str());
        d.set("labels", &strings(labels.map(|x| x.labels.as_slice()).unwrap_or_default()));
        d
    }

    /// Stage S23: the game's last election, which a save keeps: `steps_done`, the months done
    /// after it, and `cells`, the legislature's seats and who governs by name, each as
    /// `cells()` gives a value (`values` after the election, `previous` before it, `labels`).
    /// Empty when there has been none (or in a game saved before stage S23, until its next).
    #[func]
    fn last_election(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(election) = &self.view.election else { return d };
        let catalogue = self.catalogue.as_ref();
        let mut cells = VarDictionary::new();
        for (name, (after, before)) in &election.cells {
            let mut c = VarDictionary::new();
            let dim = catalogue.and_then(|c| c.entry(name)).and_then(|e| e.dims.first().cloned()).unwrap_or_default();
            let labels = catalogue.and_then(|c| c.dims.iter().find(|x| x.name == dim));
            c.set("values", &PackedFloat64Array::from(after.as_slice()));
            c.set("previous", &PackedFloat64Array::from(before.as_slice()));
            c.set("dim", dim.as_str());
            c.set("labels", &strings(labels.map(|x| x.labels.as_slice()).unwrap_or_default()));
            cells.set(name.as_str(), &c);
        }
        d.set("steps_done", election.steps_done as i64);
        d.set("cells", &cells);
        d
    }

    /// Stage S21: a situation that is a threshold on one value (its catalogue entry's
    /// `trigger` is "above" or "below"): `value`, the value now, and `start` and `end`, the
    /// thresholds at which it starts and ends, after the last step, as the engine stores
    /// them. Empty for any other situation or name.
    #[func]
    fn trigger(&self, name: GString) -> VarDictionary {
        let mut d = VarDictionary::new();
        if let Some(l) = self.view.levels.get(&name.to_string()) {
            d.set("value", l.value);
            d.set("start", l.start);
            d.set("end", l.end);
        }
        d
    }

    /// Lever changes waiting for the next step: lever name to stored value.
    #[func]
    fn pending(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        for (name, v) in &self.view.pending {
            d.set(name.as_str(), &val(*v));
        }
        d
    }

    /// Lever changes made: dictionaries with step, lever, value, and the vote (passed, and
    /// votes_for and seats, both 0 when there was no vote). A change with passed false was
    /// voted down and did not take effect.
    #[func]
    fn changes(&self) -> VarArray {
        let mut out = VarArray::new();
        for c in &self.view.changes {
            let mut d = VarDictionary::new();
            d.set("step", c.step as i64);
            d.set("lever", c.lever.as_str());
            d.set("value", &val(c.value));
            d.set("passed", c.passed);
            d.set("votes_for", c.votes_for);
            d.set("seats", c.seats);
            d.set("cost", c.cost.unwrap_or(-1.0));
            d.set("refused", c.refused);
            d.set("rebels", c.rebels); // stage S36
            out.push(&d.to_variant());
        }
        out
    }

    /// One result over every completed step (NaN where it did not exist).
    #[func]
    fn series(&self, row: GString) -> PackedFloat64Array {
        let mut out = PackedFloat64Array::new();
        if let Some(values) = self.view.history.series(&row.to_string()) {
            for v in values {
                out.push(*v);
            }
        }
        out
    }

    /// Indices of the completed steps, parallel to `series()`.
    #[func]
    fn history_steps(&self) -> PackedInt64Array {
        let mut out = PackedInt64Array::new();
        for s in &self.view.history.steps {
            out.push(*s as i64);
        }
        out
    }

    /// The state hash after each completed step, as hexadecimal text.
    #[func]
    fn hashes(&self) -> PackedStringArray {
        let mut out = PackedStringArray::new();
        for h in &self.view.history.hashes {
            out.push(pyfmt::hex(h).as_str());
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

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

    /// A game that closes waits for its look-ahead threads, and gives up at its limit.
    #[test]
    fn closing_waits_for_the_threads_that_look_ahead() {
        let looks = Arc::new(Looks::default());
        assert!(wait_for_looks(&looks, std::time::Duration::from_millis(1)));
        let alive = Alive::start(&looks);
        let thread = std::thread::spawn(move || {
            let _alive = alive;
            std::thread::sleep(std::time::Duration::from_millis(60));
        });
        assert_eq!(looks.alive.load(Ordering::SeqCst), 1);
        assert!(!wait_for_looks(&looks, std::time::Duration::from_millis(5)));
        assert!(wait_for_looks(&looks, std::time::Duration::from_secs(10)));
        assert_eq!(looks.alive.load(Ordering::SeqCst), 0);
        thread.join().unwrap();
        // A thread that panics is counted out all the same.
        let alive = Alive::start(&looks);
        let _ = std::thread::spawn(move || {
            let _alive = alive;
            panic!("a look ahead that fails");
        })
        .join();
        assert!(wait_for_looks(&looks, std::time::Duration::from_secs(10)));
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

    fn root() -> PathBuf {
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
    }

    /// Stage S31: an answer to a question that is not open, or that is not one of its
    /// answers, is refused at once, as the engine refuses it; it was put among the changes
    /// waiting and shown as "Your answer to ..." until the worker's reply took it away. The
    /// capital the bills spent, which the engine sets, is refused too.
    #[test]
    fn an_answer_to_a_question_not_open_is_refused() {
        let mut session = Session::open(&root().join("models/uk/scenarios/2025.toml")).unwrap();
        let mut view = view_of(&session);
        let model = session.model().clone();
        let question = model.dilemmas.iter().map(|d| d.name.clone()).find(|q| !view.open.contains(q)).unwrap();
        let count = model.sym(&question).unwrap().range.unwrap().1;
        // The engine refuses it.
        assert!(session.set_lever(&question, RawValue::Integer(1)).is_err());
        assert!(session.pending().is_empty());
        // So does the bridge.
        let checked = check_lever(&model, &question, &RawValue::Integer(1)).unwrap();
        assert_eq!(refusal(&model, &view, &question, checked), Some(format!("dilemma {question} is not open")));
        // Open, an answer is taken; a number that is no answer is not.
        view.open.push(question.clone());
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

    /// Stage S31: the mirror knows the questions open after a month, as the engine has them.
    #[test]
    fn the_mirror_knows_the_questions_open() {
        let mut session = Session::open(&root().join("models/uk/scenarios/2025.toml")).unwrap();
        for _ in 0..24 {
            let view = view_of(&session);
            let mut open = session.unanswered_dilemmas();
            open.sort();
            let mut mirrored = view.open.clone();
            mirrored.sort();
            assert_eq!(mirrored, open);
            for question in &open {
                session.set_lever(question, RawValue::Integer(1)).unwrap();
            }
            session.step().unwrap();
        }
    }

    /// Stage S31: an effects table that lever changes stop starts again once, after the last
    /// of them, and ends with every lever measured against the game as it is then.
    #[test]
    fn valmora_is_not_listed_and_the_uk_is() {
        let own = |scenario: &str| {
            let doc: polisim_core::RawTable = std::fs::read_to_string(root().join(scenario)).unwrap().parse().unwrap();
            doc["play"].as_table().unwrap().clone()
        };
        assert!(listed(&own("models/uk/scenarios/2025.toml")));
        assert!(!listed(&own("models/valmora/scenarios/term.toml")));
    }

    #[test]
    fn a_run_of_lever_changes_starts_one_table() {
        let session = Session::open(&root().join("models/valmora/scenarios/term.toml")).unwrap();
        let (request_tx, request_rx) = channel();
        let (reply_tx, reply_rx) = channel();
        let outstanding = Arc::new(AtomicUsize::new(0));
        let generation = Arc::new(AtomicU64::new(0));
        let looks = Arc::new(Looks::default());
        let (o, g, l) = (Arc::clone(&outstanding), Arc::clone(&generation), Arc::clone(&looks));
        let thread = std::thread::spawn(move || worker(session, request_rx, reply_tx, o, g, l));
        let send = |r: Request| {
            outstanding.fetch_add(1, Ordering::SeqCst);
            request_tx.send(r).unwrap();
        };
        let levers = vec!["vat_rate".to_string(), "basic_rate".to_string()];
        send(Request::Effects(levers.clone(), 2));
        for k in 0..5 {
            send(Request::SetLever("vat_rate".to_string(), RawValue::Float(0.2 + 0.01 * k as f64)));
        }
        let until = std::time::Instant::now() + std::time::Duration::from_secs(60);
        let mut done = None;
        let mut effects = BTreeMap::new();
        while done.is_none() && std::time::Instant::now() < until {
            match reply_rx.recv_timeout(std::time::Duration::from_millis(100)) {
                Ok(Reply::Event(EventData::Effect { generation: g, effect })) => {
                    effects.insert(effect.lever.clone(), g);
                }
                Ok(Reply::Event(EventData::EffectsDone { generation: g, count }))
                    if g == generation.load(Ordering::SeqCst) =>
                {
                    done = Some((g, count));
                }
                _ => {}
            }
        }
        let (last, count) = done.expect("the table ends");
        assert_eq!(count, 2);
        // The lever changed comes first, and both are of the last table.
        assert!(levers.iter().all(|l| effects.get(l) == Some(&last)));
        assert_eq!(outstanding.load(Ordering::SeqCst), 0);
        drop(request_tx);
        thread.join().unwrap();
    }
}
