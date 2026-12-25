//! The thread the game's session runs on: the requests it takes, what it answers, and the
//! threads it starts to look ahead (forecasts, the effects table, next month, a question's answers).

use std::collections::BTreeMap;
use std::path::PathBuf;
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};
use std::sync::mpsc::{Receiver, Sender};
use std::sync::{Arc, Mutex};

use godot::global::godot_error;
use polisim_core::session::{Answers, Effect, Forecast, Outlook, Record};
use polisim_core::{Error, Explanation, Migration, RawValue, Session, Simulation, Val};

use crate::mirror::{ModelInfo, Sent, Update, model_info};
use crate::scenarios::scenario_read;

pub(super) enum Request {
    Step(u64),
    SetLever(String, RawValue),
    CancelLever(String),
    /// Parameters set from the next month on (the pledges of a new term).
    SetParams(Vec<(String, RawValue)>),
    Explain(String),
    Save(PathBuf),
    Load(PathBuf, Held),
    Reload,
    /// Lever changes (as typed), months, tag.
    Forecast(Vec<(String, RawValue)>, u64, String),
    /// Levers in the order they are to be done, months.
    Effects(Vec<String>, u64),
    /// Entity, condition, count, columns, tag.
    Records(String, String, usize, Vec<String>, String),
    /// A question open now, months, the rows read no later than so many months, tag.
    Answers(String, u64, BTreeMap<String, Until>, String),
    /// Next month as the game stands, with the changes waiting: tag.
    NextMonth(String),
}

/// Where a game to load is.
pub(super) enum Held {
    /// Its bytes, or why the file could not be read.
    Read(Result<Vec<u8>, String>),
    /// With the worker: the game was saved a moment ago and its file is not written yet.
    JustSaved,
}

/// How many levers of the effects table are computed at a time: every core
/// but one (left for the game's own month and the interface), at most sixteen.
/// Every core where the table's threads run at a low priority (see
/// [`lower_priority`]): the month and the interface then take the cores they need first.
/// In a web browser, two. Each thread there is a web worker from a pool of a fixed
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

/// The last month a row of a look at the answers may be read in: this one, or the first in which a
/// true/false row holds in a copy (an election, which one of the answers may call).
#[derive(Clone, Debug)]
pub(super) enum Until {
    Month(u64),
    Holds(String),
}

/// The calling thread, and the threads it starts from now on, run at a low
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

/// An effects table: generation, months, effects so far, complete.
type Table = (u64, u64, Vec<Effect>, bool);

/// What the threads that look ahead share with the worker and the interface.
#[derive(Default)]
pub(super) struct Looks {
    /// Bumped by a month, a load, a reload, a new game and closing: forecasts stop.
    pub(super) month: AtomicU64,
    /// Bumped by those and by every lever change: what an "as is" branch starts from.
    state: AtomicU64,
    /// The newest forecast asked for; older ones stop.
    forecast: AtomicU64,
    /// The newest look at a question's answers asked for; older ones stop.
    answers: AtomicU64,
    /// The newest look at next month asked for; older ones stop.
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
pub(super) struct Alive(Arc<Looks>);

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
pub(super) fn wait_for_looks(looks: &Looks, limit: std::time::Duration) -> bool {
    let until = std::time::Instant::now() + limit;
    while looks.alive.load(Ordering::SeqCst) > 0 {
        if std::time::Instant::now() >= until {
            return false;
        }
        std::thread::sleep(std::time::Duration::from_millis(1));
    }
    true
}

/// Counts a forecast as running until it ends, even by a panic.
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

pub(super) enum Reply {
    Update(Box<Update>),
    Model(Box<ModelInfo>),
    Event(EventData),
}

pub(super) enum EventData {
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
    Forecast {
        tag: String,
        months: u64,
        result: Result<Box<Forecast>, String>,
    },
    /// Next month as the game stands, with the changes waiting.
    NextMonth {
        tag: String,
        result: Result<Box<Outlook>, String>,
    },
    /// One lever of an effects table, and the end of one, each with the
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
    /// What each answer to a question would do.
    Answers {
        tag: String,
        dilemma: String,
        until: BTreeMap<String, Until>,
        result: Result<Box<Answers>, String>,
    },
    /// The rows of the month that ended with `steps_done` months run, as they
    /// would have been without the bills put in it.
    WithoutBills {
        steps_done: u64,
        rows: Vec<(String, Val)>,
    },
}

pub(super) fn worker(
    mut session: Session,
    requests: Receiver<Request>,
    replies: Sender<Reply>,
    outstanding: Arc<AtomicUsize>,
    generation: Arc<AtomicU64>,
    looks: Arc<Looks>,
) {
    // A loaded game keeps the language the game was opened in.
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
        // A panic in the engine must not leave the game waiting for a thread that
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
        // A loaded game's saved effects table, after the `loaded` event.
        if std::mem::take(&mut work.send_saved) {
            work.saved_table(&session);
        }
        // The table a lever change stopped, once no request waits.
        work.restart(&session, outstanding.load(Ordering::SeqCst).saturating_sub(1));
        outstanding.fetch_sub(1, Ordering::SeqCst);
        // After the month's update and event, so "Next month" never waits for it.
        // And after the request is counted done, so the screen does not wait for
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
    match request {
        Request::Step(count) => {
            // Effects computed for the month before are stale.
            work.new_month();
            // A build for the checks only (`--features panic-probe`) panics in its
            // third month, to show what a player sees when the engine stops in a web browser.
            #[cfg(feature = "panic-probe")]
            if session.steps_done() >= 3 {
                panic!("panic probe");
            }
            let mut done = 0;
            let mut error = None;
            // Before a run of several months, the game as it stands, to run the
            // months again without their bills (a month alone has its copy in the engine).
            work.before_run = if count > 1 { session.copy_of_run() } else { None };
            if let Some(message) = failed.as_ref() {
                error = Some(message.clone());
            } else {
                for _ in 0..count {
                    // A month does not run while a dilemma awaits an answer.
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
                // A refusal names the saved game's file.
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
        Request::Answers(dilemma, months, until, tag) => work.answers(session, dilemma, months, until, tag),
        Request::NextMonth(tag) => work.next_month(session, tag),
    }
}

/// What the worker needs to start work on threads of its own.
struct Work {
    replies: Sender<Reply>,
    /// Bumped whenever effects already computed go stale.
    generation: Arc<AtomicU64>,
    looks: Arc<Looks>,
    /// The effects table asked for since the last month, load or reload (its
    /// levers in order, and months); a lever change starts it again.
    table: Option<(Vec<String>, u64)>,
    /// A game was just loaded: send its saved effects table, if it has one.
    send_saved: bool,
    /// A month has just run: work out, on a thread of its own, what it would
    /// have been without its bills.
    without_bills: bool,
    /// The game before the run of several months just asked for, if it was one.
    before_run: Option<Simulation>,
    /// A lever change stopped the effects table asked for this month; it starts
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

    /// A lever change alters the "as is" branch, so an effects table asked
    /// for this month starts again, with that lever first.
    ///
    /// The table running stops at once, and the new one starts when no other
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

    /// The effects table a lever change stopped, started again once the worker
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

    /// A new table makes any earlier one stale. The worker only copies the
    /// game; the table is computed on threads of its own (Every core but one,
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

    /// A forecast on a thread of its own. The newest request wins: an older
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

    /// Next month as the game stands, with the changes waiting (bills, answers and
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

    /// What each answer to the question `dilemma` would do, on a thread of its own
    /// (see `Fork::answers`): the newest request wins, and a month, a load or a reload stops it.
    /// It counts as a forecast, so the effects table waits for it between months.
    fn answers(
        &mut self,
        session: &Session,
        dilemma: String,
        months: u64,
        until: BTreeMap<String, Until>,
        tag: String,
    ) -> Option<EventData> {
        let asked = dilemma.clone();
        self.look_ahead(
            "answers",
            |looks| &looks.answers,
            || session.fork(),
            move |fork, stale| fork.answers(&asked, months, stale),
            move |result| EventData::Answers { tag, dilemma, until, result },
        )
    }

    /// The last month run again, from where it stood before it, without the
    /// bills put in it, on a thread of its own (one month of the model, not counted by
    /// `is_busy`); its rows go to the interface unless another month, a load or a reload
    /// has come first. Nothing when no bill took effect in the month.
    /// And of a run of several months, from the copy kept before it: the months run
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
                // Another month run, a load or a reload: the answer would be stale (asked within
                // each month too).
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

    /// A save keeps the effects table when it is complete and of the game as
    /// it is now.
    fn keep_table(&self, session: &mut Session) {
        let now = self.generation.load(Ordering::SeqCst);
        let table = self.looks.table.lock().ok().and_then(|t| t.clone());
        let table = table.filter(|(g, _, _, complete)| *g == now && *complete);
        session.keep_effects(table.map(|(_, months, effects, _)| (months, effects)));
    }

    /// A loaded game's saved effects table, sent as if just computed.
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

#[cfg(test)]
mod tests {
    use std::sync::mpsc::channel;

    use super::*;
    use crate::root;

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

    /// An effects table that lever changes stop starts again once, after the last of them, and
    /// ends with every lever measured against the game as it is then.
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
