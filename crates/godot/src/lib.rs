//! The bridge between the PoliSim engine and the Godot game client.
//!
//! GDScript sees one class, `PoliSim`. The game session runs on a worker thread owned by
//! this library; the interface thread sends it requests and reads a mirror of the
//! session's state that the worker refreshes after every request (With what
//! changed only, so a request costs the same in the first month and the hundredth). No
//! Godot object is ever touched off the main thread, and a slow step never blocks the
//! window. Forecasts and the effects table run on threads of their own, so
//! the next month never waits for them.
//!
//! Units: values read back are as the engine stores them (money in minor units, such as
//! pence). Lever settings are written as a person types them (money in major units).

mod convert;
mod mirror;
mod names;
mod pack;
mod play;
mod rim;
mod scenarios;
#[cfg(any(test, target_family = "wasm"))]
mod web_alloc;
mod worker;

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::thread::JoinHandle;

use convert::*;
use godot::prelude::*;
use mirror::{Unseen, View, model_info, refusal, view_of};
use polisim_core::describe::Catalogue;
use polisim_core::{Model, RawValue, Session, Val, check_lever, pyfmt};
use scenarios::{game_key, play_mods, scenario_read};
use worker::{EventData, Held, Looks, Reply, Request, Until, wait_for_looks, worker};

/// Only a browser needs it; the tests run on it so that it is tried where they run.
#[cfg(any(test, target_family = "wasm"))]
#[global_allocator]
static MEMORY: web_alloc::PerThread = web_alloc::PerThread;

struct PoliSimExtension;

#[gdextension]
unsafe impl ExtensionLibrary for PoliSimExtension {}

/// One game. Create it with `PoliSim.new()`, then call `open()`.
#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct PoliSim {
    requests: Option<Sender<Request>>,
    replies: Option<Receiver<Reply>>,
    thread: Option<JoinHandle<()>>,
    outstanding: Arc<AtomicUsize>,
    /// Bumped whenever effects already computed go stale.
    generation: Arc<AtomicU64>,
    /// What the forecast and effects threads share; a new one for each game.
    looks: Arc<Looks>,
    model: Option<Arc<Model>>,
    catalogue: Option<Catalogue>,
    play: VarDictionary,
    /// What checking the scenario's `[play]` left out (play.rs), shown with the
    /// mods' notes.
    play_notes: Vec<String>,
    /// The mods the scenario's `[play]` adds (the cabinet), as folders made whole.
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
        self.stop_looks();
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
        // The worker may have started one more look ahead while it finished its last request:
        // that one is told to stop too, and none is left running when the game has closed.
        self.stop_looks();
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

    /// The game's own look-ahead threads (forecasts, the effects table) are told to stop.
    fn stop_looks(&self) {
        self.generation.fetch_add(1, Ordering::SeqCst);
        self.looks.month.fetch_add(1, Ordering::SeqCst);
    }

    /// The cells of the value `name`, which has one dimension, now and before, as `cells()` gives
    /// them. An entry with no dimension (a model reloaded, its catalogue in before the month's
    /// cells) gives no dimension, not a panic.
    fn cells_dict(&self, name: &str, now: &[f64], before: &[f64]) -> VarDictionary {
        let catalogue = self.catalogue.as_ref();
        let dim = catalogue.and_then(|c| c.entry(name)).and_then(|e| e.dims.first());
        let labels = dim.and_then(|n| catalogue.and_then(|c| c.dims.iter().find(|x| &x.name == n)));
        let mut d = VarDictionary::new();
        d.set("values", &PackedFloat64Array::from(now));
        d.set("previous", &PackedFloat64Array::from(before));
        d.set("dim", dim.map(String::as_str).unwrap_or_default());
        d.set("labels", &strings(labels.map(|x| x.labels.as_slice()).unwrap_or_default()));
        d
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
        self.open_game(scenario_path, PackedStringArray::new(), GString::new())
    }

    /// As `open`, with mods the player chose (folders), after the scenario's own, and with the game's
    /// words in `language` (a code from the model's `text/` folder; "" for the model's own).
    #[func]
    fn open_game(&mut self, scenario_path: GString, mods: PackedStringArray, language: GString) -> GString {
        self.start_game(scenario_path, mods, language, None, &[])
    }

    /// As `open_game`, with a seed of the game's own (any whole number, its 64 bits the seed; null
    /// for the scenario's), so that its chance events fall in other months, and parameters set beyond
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

    /// The mods a game of the scenario at `path` runs with: the player's `mods`, then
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
        // The `[play]` the client reads, in the language chosen, held to the shapes it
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
        // Updates are applied in the order sent, so all state is in place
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
            // Effects of a game since stepped, loaded or reloaded are dropped.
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

    /// What changing `name` to `value` next month would cost in political
    /// capital, as the engine will reckon it (-1 when it would be no bill: no capital, no
    /// leaning, no change, or a value the lever cannot take).
    #[func]
    fn bill_cost(&self, name: GString, value: Variant) -> f64 {
        let (Some(model), Some((bill, swing))) = (&self.model, self.view.month.capital_prices) else { return -1.0 };
        let name = name.to_string();
        let Some(raw) = raw_from_variant(&value) else { return -1.0 };
        let Some(d) = model.sym(&name) else { return -1.0 };
        let (Ok(new), Some(&old)) = (check_lever(model, &name, &raw), self.view.month.latest.get(&name)) else {
            return -1.0;
        };
        if d.spec.get("leaning").is_none() || new == old {
            return -1.0;
        }
        // Times the lever's `capital_factor` (a minister's part), as the engine reckons it.
        // And times a taboo's `capital` when the change crosses its line.
        let cost = polisim_core::bill_cost(bill, swing, d, new, old);
        self.view.month.chamber.as_ref().map_or(cost, |c| c.price_bill(cost, d, new, old))
    }

    /// The National Taboos, each a dictionary: `name`, `label`, `doc`, `issue`, and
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

    /// The name of the value that scales the cost of `lever`'s bills (its
    /// `capital_factor`, such as a minister's), or "" when none does.
    #[func]
    fn capital_factor(&self, lever: GString) -> GString {
        let Some(model) = &self.model else { return GString::new() };
        let name = lever.to_string();
        let factor = model.sym(&name).and_then(|d| d.spec.get("capital_factor")).and_then(|v| v.as_str());
        factor.unwrap_or_default().into()
    }

    /// What the legislature would do with a change of `lever` to `value` next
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
        let preview = match &self.view.month.chamber {
            Some(chamber) => {
                chamber.preview(model, &name, new, |l| self.view.month.latest.get(l).copied(), &self.view.pending)
            }
            None => polisim_core::VotePreview::none(),
        };
        d.set("bill", preview.bill);
        d.set("votes_for", preview.votes_for);
        d.set("seats", preview.seats);
        d.set("passes", preview.passes);
        d.set("cost", preview.cost.unwrap_or(-1.0));
        d.set("affordable", preview.affordable);
        // The leading bloc's members who would vote against it (`votes_for` leaves them out).
        d.set("rebels", preview.rebels);
        // Each bloc, as the catalogue names the legislature's dimension's members,
        // with its seats and whether it votes for the bill.
        if let (Some(chamber), Some(legislature)) = (&self.view.month.chamber, model.legislature) {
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

    /// Runs the game `months` ahead as it is and with `changes` (lever name to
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

    /// What each answer to the question `dilemma`, open now, would do: an "answers"
    /// event with this `tag`, `dilemma`, `months`, `rows` (each result row to an array of one
    /// value per answer, in order, as `latest()` gives them), `none` (each row with no answer
    /// given), `at` (each row to the month it is read at, from 1; see `Answers::month_of`) and
    /// `error` ("" when it ran). `until`: rows to be read no later than so many months, or than the
    /// first month in which the true/false row it names holds in one of the copies.
    #[func]
    fn request_answers(&mut self, dilemma: GString, months: i64, until: VarDictionary, tag: GString) -> bool {
        let last = |v: Variant| match v.try_to::<GString>() {
            Ok(row) => Until::Holds(row.to_string()),
            Err(_) => Until::Month(v.to::<i64>().max(1) as u64),
        };
        let until = until.iter_shared().map(|(k, v)| (k.to_string(), last(v))).collect();
        self.send(Request::Answers(dilemma.to_string(), months.max(0) as u64, until, tag.to_string()))
    }

    /// Next month as the game stands, with the changes waiting: a "next_month" event
    /// with this `tag`, its `rows`, `cells` and `error` ("" when it ran).
    #[func]
    fn request_next_month(&mut self, tag: GString) -> bool {
        self.send(Request::NextMonth(tag.to_string()))
    }

    /// The effects table: one "effects" event per lever of `levers` (each nudged one step, `months`
    /// ahead), computed off the worker, then "effects_done". A month, a load, a reload or a new table
    /// makes it stale: what is left of it is dropped.
    #[func]
    fn request_effects(&mut self, levers: PackedStringArray, months: i64) -> bool {
        self.request_effects_first(PackedStringArray::new(), levers, months)
    }

    /// As `request_effects`, the levers also in `first`, in its order, before the rest (the policy
    /// under the pointer).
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

    /// A shortest chain of values from `from` to `to`, each reading the one
    /// before it, both ends included, each as {name, lagged} (lagged: the link into it is
    /// through a lag). Empty when `to` cannot be reached.
    #[func]
    fn path(&self, from: GString, to: GString) -> VarArray {
        let Some(catalogue) = &self.catalogue else { return VarArray::new() };
        links(&catalogue.path(&from.to_string(), &to.to_string()))
    }

    /// Up to `count` records of `entity` for which `where_row` is true ("" for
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

    /// Sets parameters from the next month on (a dictionary from name to value),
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

    /// The scenarios a player can start under `base`
    /// (`base/models/*/scenarios/*.toml` with a `[play] title`), each as path, title,
    /// country, start and the id of its model, ordered by path.
    #[func]
    fn scenarios(&self, base: GString) -> VarArray {
        scenarios::scenarios(&PathBuf::from(base.to_string()))
    }

    /// The mods in these folders (each mod a folder with `mod.toml`), as path,
    /// id, name, version, description and model; a mod whose `mod.toml` cannot be read is
    /// listed with its error.
    #[func]
    fn mods(&self, folders: PackedStringArray) -> VarArray {
        scenarios::mods(folders.as_slice())
    }

    /// The mods this game runs with, in order, as id, name, version and the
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
                // True for a mod the scenario adds (the cabinet): part of the game.
                d.set("play", m.dir.canonicalize().is_ok_and(|dir| self.play_mods.contains(&dir)));
                d.to_variant()
            })
            .collect()
    }

    /// What loading the mods is worth telling the player.
    #[func]
    fn mod_notes(&self) -> PackedStringArray {
        let Some(model) = &self.model else { return PackedStringArray::new() };
        // And what checking the scenario's `[play]` left out.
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
        Self::row_value(&self.view.month.latest, &row.to_string())
    }

    /// The same result one step earlier.
    #[func]
    fn previous(&self, row: GString) -> Variant {
        Self::row_value(&self.view.month.previous, &row.to_string())
    }

    /// Format 1: a one-dimensional value's cells after the last step, with the cells one
    /// step earlier (empty before the second step), the dimension's name and its members'
    /// labels. Empty if the value is unknown, has other than one dimension or more than 64
    /// cells, or no step has run.
    #[func]
    fn cells(&self, name: GString) -> VarDictionary {
        let name = name.to_string();
        let Some((now, before)) = self.view.month.cells.get(&name) else { return VarDictionary::new() };
        self.cells_dict(&name, now, before)
    }

    /// The game's last election, which a save keeps: `steps_done`, the months done
    /// after it, and `cells`, the legislature's seats and who governs by name, each as
    /// `cells()` gives a value (`values` after the election, `previous` before it, `labels`).
    /// Empty when there has been none (or in a game saved before saves kept it, until its next).
    #[func]
    fn last_election(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(election) = &self.view.month.election else { return d };
        let mut cells = VarDictionary::new();
        for (name, (after, before)) in &election.cells {
            cells.set(name.as_str(), &self.cells_dict(name, after, before));
        }
        d.set("steps_done", election.steps_done as i64);
        d.set("cells", &cells);
        d
    }

    /// A situation that is a threshold on one value (its catalogue entry's
    /// `trigger` is "above" or "below"): `value`, the value now, and `start` and `end`, the
    /// thresholds at which it starts and ends, after the last step, as the engine stores
    /// them. Empty for any other situation or name.
    #[func]
    fn trigger(&self, name: GString) -> VarDictionary {
        let mut d = VarDictionary::new();
        if let Some(l) = self.view.month.levels.get(&name.to_string()) {
            d.set("value", l.value);
            d.set("start", l.start);
            d.set("end", l.end);
        }
        d
    }

    /// Lever changes waiting for the next step: lever name to stored value.
    #[func]
    fn pending(&self) -> VarDictionary {
        values(&self.view.pending)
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
            d.set("rebels", c.rebels);
            out.push(&d.to_variant());
        }
        out
    }

    /// One result over every completed step (NaN where it did not exist).
    #[func]
    fn series(&self, row: GString) -> PackedFloat64Array {
        self.view.history.series(&row.to_string()).map(PackedFloat64Array::from).unwrap_or_default()
    }

    /// Indices of the completed steps, parallel to `series()`.
    #[func]
    fn history_steps(&self) -> PackedInt64Array {
        self.view.history.steps.iter().map(|s| *s as i64).collect()
    }

    /// The state hash after each completed step, as hexadecimal text.
    #[func]
    fn hashes(&self) -> PackedStringArray {
        self.view.history.hashes.iter().map(|h| GString::from(pyfmt::hex(h).as_str())).collect()
    }
}

/// The repository's folder, for the tests that open a model.
#[cfg(test)]
fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../..")
}
