//! Between the engine's values and Godot's: a value, a catalogue, an explanation and the events
//! the interface takes with `poll()`.

use std::collections::BTreeMap;

use godot::prelude::*;
use polisim_core::describe::Catalogue;
use polisim_core::session::{Forecast, Outlook};
use polisim_core::{Explanation, Link, Model, Num, RawValue, Ty, Val, triggers};

use crate::pack;
use crate::worker::{EventData, Until};

pub(super) fn val(v: Val) -> Variant {
    match v {
        Val::I(x) => x.to_variant(),
        Val::F(x) => x.to_variant(),
        Val::B(x) => x.to_variant(),
    }
}

pub(super) fn num(n: Num) -> Variant {
    match n {
        Num::Int(x) => match i64::try_from(x) {
            Ok(x) => x.to_variant(),
            Err(_) => (x as f64).to_variant(),
        },
        Num::Real(x) => x.to_variant(),
    }
}

pub(super) fn opt_num(n: Option<Num>) -> Variant {
    n.map(num).unwrap_or_default()
}

pub(super) fn toml_to_variant(value: &RawValue) -> Variant {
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
pub(super) fn raw_params(params: &VarDictionary) -> Result<Vec<(String, RawValue)>, String> {
    let raw = |(name, value): (Variant, Variant)| match raw_from_variant(&value) {
        Some(raw) => Ok((name.to_string(), raw)),
        None => Err(format!("parameter {name}: not a number or true/false")),
    };
    params.iter_shared().map(raw).collect()
}

pub(super) fn raw_from_variant(value: &Variant) -> Option<RawValue> {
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

pub(super) fn catalogue_dict(catalogue: &Catalogue, model: Option<&Model>) -> VarDictionary {
    // A situation that is a threshold on one value says on which side it starts.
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
            ("kind", e.kind.name()),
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
        // The model says which values in no unit are plain numbers, not shares (`plain`).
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
        d.set("members", &strings(&x.members)); // The cabinet's posts by name
        dims.push(&d.to_variant());
    }
    // The questions put to the player, each with its answers in order.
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

pub(super) fn strings(items: &[String]) -> PackedStringArray {
    let mut out = PackedStringArray::new();
    for item in items {
        out.push(item.as_str());
    }
    out
}

/// A route through the dependency graph, as {name, lagged} dictionaries.
pub(super) fn links(route: &[Link]) -> VarArray {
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

pub(super) fn explanation_dict(e: &Explanation) -> VarDictionary {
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
    d.set("kind", e.kind.name());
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

/// Values by name.
pub(super) fn values(named: &[(String, Val)]) -> VarDictionary {
    let mut d = VarDictionary::new();
    for (name, value) in named {
        d.set(name.as_str(), &val(*value));
    }
    d
}

pub(super) fn event_dict(event: EventData) -> VarDictionary {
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
            d.set("kind", "saved");
            d.set("path", path.to_string_lossy().as_ref());
            d.set("error", error.as_str());
        }
        EventData::Loaded { migration, missing_mods, error } => {
            d.set("kind", "loaded");
            d.set("error", error.unwrap_or_default().as_str());
            d.set("missing_mods", &strings(&missing_mods));
            // A save made with other model files, and what loading it did.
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
            // `rows` (each result row's value) and `cells` (each value of one short
            // dimension), as `latest()` and `cells()` give them, a month from now.
            d.set("kind", "next_month");
            d.set("tag", tag.as_str());
            let mut rows = VarDictionary::new();
            let mut cells = VarDictionary::new();
            if let Ok(outlook) = &result {
                rows = values(&outlook.rows);
                for (name, x) in &outlook.cells {
                    cells.set(name.as_str(), &PackedFloat64Array::from(x.as_slice()));
                }
            }
            d.set("rows", &rows);
            d.set("cells", &cells);
            d.set("error", result.err().unwrap_or_default().as_str());
        }
        EventData::Answers { tag, dilemma, until, result } => {
            // `rows`, each row name to one value per answer, in the answers' order.
            // `none`, each row name to its value with the question left unanswered.
            // `at`, each row name to the month both are of.
            d.set("kind", "answers");
            d.set("tag", tag.as_str());
            d.set("dilemma", dilemma.as_str());
            let mut rows = VarDictionary::new();
            let mut whatever = VarDictionary::new();
            let mut months = VarDictionary::new();
            if let Ok(answers) = &result {
                let (none, given) = answers.runs.split_last().expect("the copy with no answer");
                for (i, (name, _)) in answers.none.rows.iter().enumerate() {
                    let at = answers.month_of(
                        i,
                        match until.get(name) {
                            Some(Until::Month(month)) => *month,
                            Some(Until::Holds(row)) => answers.first_month_of(row),
                            None => answers.months,
                        },
                    );
                    let of = |run: &Vec<Vec<Val>>| val(run[at as usize - 1][i]);
                    rows.set(name.as_str(), &given.iter().map(of).collect::<VarArray>());
                    whatever.set(name.as_str(), &of(none));
                    months.set(name.as_str(), at as i64);
                }
            }
            d.set("months", result.as_ref().map_or(0, |a| a.months as i64));
            d.set("rows", &rows);
            d.set("none", &whatever);
            d.set("at", &months);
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
            d.set("rows", &values(&rows));
        }
    }
    // The S13 client reads `type`; earlier clients read `kind`.
    let kind = d.get("kind").unwrap_or_default();
    d.set("type", &kind);
    d
}

/// A forecast's `rows` (row name to `[as_is, changed]`), `cells` (name to
/// `{as_is, changed}`) and `error` ("" when it ran; otherwise the rest is empty).
pub(super) fn look_ahead(d: &mut VarDictionary, result: Result<&Forecast, &str>) {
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
