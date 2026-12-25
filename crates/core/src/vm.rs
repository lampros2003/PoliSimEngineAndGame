//! The block-wise interpreter.
//!
//! Each instruction is applied to a block of records before the next instruction runs.
//! A national formula is the same thing with a block of one. Evaluation is strict (engine
//! contract, section 7): every instruction runs for every record, and an illegal result
//! anywhere fails the whole formula.

use crate::model::Entity;
use crate::program::{Agg, AggBy, AggKind, Cmp, Col, Hoisted, Op, Program, R, Rounding, Src, SubKind, Ty, Val};
use crate::rng::uniform;
use rayon::prelude::*;
use std::sync::Arc;

/// Records per block. Stage S0 measured 64 to 1,024 as equally good.
pub const BLOCK: usize = 256;

const TWO_POW_63: f64 = 9_223_372_036_854_775_808.0;

type Check<T> = Result<T, String>;

/// Everything a formula can read.
pub struct EvalCtx<'a> {
    pub scal: &'a [Val],
    pub cols: &'a [Arc<Col>],
    pub prev_scal: &'a [Val],
    pub prev_cols: &'a [Arc<Col>],
    pub entities: &'a [Entity],
    /// Each entity's current weights (format 1: they change when a weight state does).
    pub weights: &'a [Vec<i64>],
    pub seed: u64,
    /// Index of the step being computed.
    pub step: u32,
    /// Read one input from somewhere else. Used only to explain results, never to step.
    pub swap: Option<Swap<'a>>,
}

/// Replaces one input of a formula: reads of `sym` (through `prev()` when `lagged`) come
/// from these slices instead.
#[derive(Clone, Copy)]
pub struct Swap<'a> {
    pub sym: u32,
    pub lagged: bool,
    pub scal: &'a [Val],
    pub cols: &'a [Arc<Col>],
}

struct Regs {
    i: Vec<Vec<i64>>,
    f: Vec<Vec<f64>>,
    b: Vec<Vec<bool>>,
}

impl Regs {
    fn new(prog: &Program, len: usize) -> Regs {
        Regs {
            i: vec![vec![0; len]; prog.n_i as usize],
            f: vec![vec![0.0; len]; prog.n_f as usize],
            b: vec![vec![false; len]; prog.n_b as usize],
        }
    }

    /// Stage S10: registers for `prog`, taken from this thread's spares when it has them
    /// (every instruction writes its register before any reads it, so old contents do not
    /// matter). Give them back with [`Regs::put`].
    fn take(prog: &Program, len: usize) -> Regs {
        let spare = SPARE.with(|s| s.borrow_mut().pop());
        let Some(mut regs) = spare else { return Regs::new(prog, len) };
        // Stage S92: registers past the program's own are left for the next one.
        fn fit<T: Clone>(files: &mut Vec<Vec<T>>, count: usize, len: usize, zero: T) {
            if files.len() < count {
                files.resize_with(count, Vec::new);
            }
            for file in files[..count].iter_mut() {
                if file.len() < len {
                    file.resize(len, zero.clone());
                }
            }
        }
        fit(&mut regs.i, prog.n_i as usize, len, 0);
        fit(&mut regs.f, prog.n_f as usize, len, 0.0);
        fit(&mut regs.b, prog.n_b as usize, len, false);
        regs
    }

    fn put(self) {
        SPARE.with(|s| {
            let mut spare = s.borrow_mut();
            if spare.len() < 4 {
                spare.push(self);
            }
        });
    }
}

thread_local! {
    /// Stage S10: each thread's spare registers, kept between formulas.
    static SPARE: std::cell::RefCell<Vec<Regs>> = const { std::cell::RefCell::new(Vec::new()) };
}

/// Values a program needs before its instructions run: aggregates and table bands.
struct Prepared {
    aggs: Vec<Val>,
    tables: Vec<(Vec<i64>, Vec<f64>)>,
    /// Stage S11.1: each curve's points, (xs, ys).
    curves: Vec<(Vec<f64>, Vec<f64>)>,
    /// Format 1: each sub-program's result, one value per cell of this program's domain.
    subs: Vec<Col>,
    /// Format 1: each grouped aggregate, one value per member of its dimension.
    aggs_by: Vec<Col>,
}

fn overflow<T>() -> Check<T> {
    Err("integer overflow (result does not fit in 64 bits)".to_string())
}

fn internal<T>(what: &str) -> Check<T> {
    Err(format!("internal error: {what}"))
}

fn prepare(prog: &Program, cx: &EvalCtx) -> Check<Prepared> {
    let mut tables = Vec::with_capacity(prog.tables.len());
    for table in &prog.tables {
        let mut lows = Vec::with_capacity(table.lows.len());
        let mut rates = Vec::with_capacity(table.rates.len());
        for low in &table.lows {
            match eval_scalar(low, cx)? {
                Val::I(v) => lows.push(v),
                _ => return internal("table threshold is not a whole number"),
            }
        }
        for rate in &table.rates {
            match eval_scalar(rate, cx)? {
                Val::F(v) => rates.push(v),
                _ => return internal("table rate is not a real"),
            }
        }
        tables.push((lows, rates));
    }
    let mut curves = Vec::with_capacity(prog.curves.len());
    for curve in &prog.curves {
        let mut axes = [Vec::with_capacity(curve.lows.len()), Vec::with_capacity(curve.rates.len())];
        for (axis, programs) in axes.iter_mut().zip([&curve.lows, &curve.rates]) {
            for point in programs {
                match eval_scalar(point, cx)? {
                    Val::F(v) => axis.push(v),
                    _ => return internal("a curve's point is not a real"),
                }
            }
        }
        let [xs, ys] = axes;
        curves.push((xs, ys));
    }
    let mut aggs = Vec::with_capacity(prog.aggs.len());
    for agg in &prog.aggs {
        aggs.push(eval_agg(agg, cx)?);
    }
    let mut subs = Vec::with_capacity(prog.subs.len());
    for sub in &prog.subs {
        let column = eval_cells(&sub.prog, sub.cells, cx)?;
        subs.push(match (&sub.by, sub.kind) {
            (Some(by), SubKind::SumBy { group }) => {
                let keys = eval_cells(&by.key, sub.cells, cx)?;
                finish_sum_by(column, keys, group, by)?
            }
            _ => finish_sub(sub.kind, column)?,
        });
    }
    let mut aggs_by = Vec::with_capacity(prog.aggs_by.len());
    for agg in &prog.aggs_by {
        aggs_by.push(eval_agg_by(agg, cx)?);
    }
    Ok(Prepared { aggs, tables, curves, subs, aggs_by })
}

/// `wsum_by` and `wcount_by`: like `wsum` and `wcount`, but each record's term goes to the
/// member its key names, in ascending record order within each member.
///
/// Stage S10: the terms and keys are computed on several threads, then added in record
/// order on one, so the sums are the same bits. Errors come in the order the blocks would
/// give them one after another: in each block, the term's error, then the key's, then a
/// key that names no member or a whole-number sum that overflows.
fn eval_agg_by(agg: &AggBy, cx: &EvalCtx) -> Check<Col> {
    let value_prepared = prepare(&agg.value, cx)?;
    let key_prepared = prepare(&agg.key, cx)?;
    let weights = &cx.weights[agg.entity];
    let count = weights.len();
    let (values, keys) = rayon::join(
        || eval_all(&agg.value, cx, Some(agg.entity), count, &value_prepared),
        || eval_all(&agg.key, cx, Some(agg.entity), count, &key_prepared),
    );
    let (values, value_failure) = split(values);
    let (keys, key_failure) = split(keys);
    // Records before the first block that failed to evaluate, if any.
    let stop = [&value_failure, &key_failure].iter().filter_map(|f| f.as_ref().map(|f| f.0)).min().unwrap_or(count);
    let Col::I(keys) = keys else { return internal("a key that is not a whole number") };
    let mut whole = vec![0i128; agg.size];
    let mut real = vec![0.0f64; agg.size];
    for (k, &key) in keys.iter().enumerate().take(stop) {
        let pos = key.checked_sub(agg.first).filter(|p| (0..agg.size as i64).contains(p));
        let Some(pos) = pos else {
            return Err(format!("{}(): a record's key {key} is not a member of {}", agg.name, agg.dim));
        };
        let (pos, w) = (pos as usize, weights[k]);
        match (&agg.kind, &values) {
            (AggKind::SumInt, Col::I(v)) => match whole[pos].checked_add(w as i128 * v[k] as i128) {
                Some(total) => whole[pos] = total,
                None => return overflow(),
            },
            (AggKind::SumReal, Col::F(v)) => real[pos] += w as f64 * v[k],
            (AggKind::Count, Col::B(v)) => {
                if v[k] {
                    whole[pos] += w as i128;
                }
            }
            _ => return internal("a grouped sum's term of another type"),
        }
    }
    match (value_failure, key_failure) {
        (Some((at, e)), _) if at == stop => return Err(e),
        (_, Some((_, e))) if stop < count => return Err(e),
        _ => {}
    }
    match agg.kind {
        AggKind::SumReal => Ok(Col::F(real)),
        _ => totals(whole.into_iter()),
    }
}

/// Stage S10: a value for each record or cell `0..count`, from blocks evaluated on several
/// threads when there are enough of them, joined in order. On failure: the start of the
/// first block that failed, its error, and the values of the records before it.
type Partial = Result<Col, (usize, String, Col)>;

fn empty(ty: Ty, capacity: usize) -> Col {
    match ty {
        Ty::Int => Col::I(Vec::with_capacity(capacity)),
        Ty::Real => Col::F(Vec::with_capacity(capacity)),
        Ty::Bool => Col::B(Vec::with_capacity(capacity)),
    }
}

fn append(out: &mut Col, part: &Col) {
    match (out, part) {
        (Col::I(v), Col::I(p)) => v.extend_from_slice(p),
        (Col::F(v), Col::F(p)) => v.extend_from_slice(p),
        (Col::B(v), Col::B(p)) => v.extend_from_slice(p),
        _ => unreachable!("every part has the program's type"),
    }
}

/// The values computed, and the failure (where, what) if there was one.
fn split(result: Partial) -> (Col, Option<(usize, String)>) {
    match result {
        Ok(col) => (col, None),
        Err((at, e, before)) => (before, Some((at, e))),
    }
}

/// Stage S10.8: what a hoisted program's `once` part computed, one value for each of its
/// `fills`.
type Once<'p> = Option<(&'p Hoisted, Vec<Val>)>;

/// Stage S10.8: runs the part of `prog` that is the same for every record or cell, once.
/// `None` when the program is not split, there is nothing to compute, or that part fails:
/// the whole program then runs block by block, and gives its error exactly as before.
fn run_once<'p>(prog: &'p Program, cx: &EvalCtx, count: usize, prepared: &Prepared) -> Once<'p> {
    let hoisted = prog.hoisted.as_deref()?;
    if count == 0 {
        return None;
    }
    let mut regs = Regs::take(prog, 1);
    let mut views = Views::new(prog);
    let ran = run_block(prog, &hoisted.once, cx, None, 0, 1, &mut regs, prepared, &mut views);
    for &(ty, r) in &hoisted.fills {
        views.settle(&mut regs, ty, r, 1);
    }
    let values = ran.ok().map(|()| {
        hoisted
            .fills
            .iter()
            .map(|&(ty, r)| match ty {
                Ty::Int => Val::I(regs.i[r as usize][0]),
                Ty::Real => Val::F(regs.f[r as usize][0]),
                Ty::Bool => Val::B(regs.b[r as usize][0]),
            })
            .collect()
    });
    regs.put();
    values.map(|v| (hoisted, v))
}

fn eval_all(prog: &Program, cx: &EvalCtx, entity: Option<usize>, count: usize, prepared: &Prepared) -> Partial {
    let task = BLOCK * TASK_BLOCKS;
    let once = run_once(prog, cx, count, prepared);
    let once = once.as_ref().map(|(h, v)| (*h, v.as_slice()));
    if count <= task {
        return eval_range(prog, cx, entity, 0, count, prepared, once);
    }
    // Records (and cells) are independent, so tasks of whole blocks run on several threads
    // and give what one thread would; the parts are joined in order, and the first failure
    // in order is the one reported, as if the blocks had run one after another.
    if let Some(out) = eval_into(prog, cx, entity, count, prepared, once, task) {
        return Ok(out);
    }
    // Something failed: run again in parts, to report the first failure in order with the
    // values before it.
    let starts: Vec<usize> = (0..count).step_by(task).collect();
    let parts: Vec<Partial> =
        starts.par_iter().map(|&s| eval_range(prog, cx, entity, s, (s + task).min(count), prepared, once)).collect();
    let mut out = empty(prog.ty, count);
    for part in parts {
        match part {
            Ok(col) => append(&mut out, &col),
            Err((at, e, before)) => {
                append(&mut out, &before);
                return Err((at, e, out));
            }
        }
    }
    Ok(out)
}

/// Stage S14.3: every record or cell, tasks of `task` written straight into one column
/// (no parts to join). `None` if any task failed.
fn eval_into(
    prog: &Program,
    cx: &EvalCtx,
    entity: Option<usize>,
    count: usize,
    prepared: &Prepared,
    once: Option<(&Hoisted, &[Val])>,
    task: usize,
) -> Option<Col> {
    /// Stage S31: the column is written once, straight from the registers, without being
    /// set to zero first.
    fn fill<T: Copy + Send>(
        count: usize,
        task: usize,
        register: impl Fn(&Regs) -> &[T] + Sync,
        run: impl Fn(usize, usize, &mut dyn FnMut(&Regs, usize)) -> bool + Sync,
    ) -> Option<Vec<T>> {
        let mut out: Vec<T> = Vec::with_capacity(count);
        let written = out.spare_capacity_mut()[..count].par_chunks_mut(task).enumerate().all(|(k, chunk)| {
            let mut at = 0;
            let ran = run(k * task, chunk.len(), &mut |regs, len| {
                for (cell, value) in chunk[at..at + len].iter_mut().zip(&register(regs)[..len]) {
                    cell.write(*value);
                }
                at += len;
            });
            ran && at == chunk.len()
        });
        if !written {
            return None;
        }
        // SAFETY: the chunks cover the first `count` places and each was written in full
        // (`at == chunk.len()` for every one), so all `count` values are initialised.
        unsafe { out.set_len(count) };
        Some(out)
    }
    let r = prog.result as usize;
    let run = |start: usize, len: usize, sink: &mut dyn FnMut(&Regs, usize)| {
        run_range(prog, cx, entity, start, start + len, prepared, once, sink).is_ok()
    };
    match prog.ty {
        Ty::Int => fill(count, task, |regs| &regs.i[r], run).map(Col::I),
        Ty::Real => fill(count, task, |regs| &regs.f[r], run).map(Col::F),
        Ty::Bool => fill(count, task, |regs| &regs.b[r], run).map(Col::B),
    }
}

/// Format 1: evaluates a formula with dimensions for every cell of its domain, in row-major
/// order (stage S10: on several threads when there are many cells).
pub fn eval_cells(prog: &Program, cells: usize, cx: &EvalCtx) -> Check<Col> {
    let prepared = prepare(prog, cx)?;
    eval_all(prog, cx, None, cells, &prepared).map_err(|(_, e, _)| e)
}

/// Stage S10.3: `sum_by`. Each run of `group` cells goes, cell by cell in order, to the
/// result's cell its key names; whole numbers are added exactly and checked once, reals one
/// at a time from 0.0, so each result cell adds its terms in ascending order of the summed
/// dimension.
fn finish_sum_by(values: Col, keys: Col, group: usize, by: &crate::program::SumBy) -> Check<Col> {
    let Col::I(keys) = keys else { return internal("a key that is not a whole number") };
    let position = |k: i64| -> Check<usize> {
        match k.checked_sub(by.first) {
            Some(p) if (0..by.size as i64).contains(&p) => Ok(p as usize),
            _ => Err(format!("sum_by(): a key {k} is not a member of {}", by.dim)),
        }
    };
    match values {
        Col::I(v) => {
            let mut acc = vec![0i128; by.cells];
            for (run, &base) in by.bases.iter().enumerate() {
                for j in 0..group {
                    let at = run * group + j;
                    acc[base as usize + by.stride * position(keys[at])?] += v[at] as i128;
                }
            }
            totals(acc.into_iter())
        }
        Col::F(v) => {
            let mut acc = vec![0.0f64; by.cells];
            for (run, &base) in by.bases.iter().enumerate() {
                for j in 0..group {
                    let at = run * group + j;
                    let cell = base as usize + by.stride * position(keys[at])?;
                    acc[cell] += v[at];
                }
            }
            Ok(Col::F(acc))
        }
        Col::B(_) => internal("sum_by of true/false values"),
    }
}

/// Whole-number totals as a column; an overflow when one does not fit.
fn totals(sums: impl Iterator<Item = i128>) -> Check<Col> {
    match sums.map(i64::try_from).collect() {
        Ok(out) => Ok(Col::I(out)),
        Err(_) => overflow(),
    }
}

/// The largest (or smallest) of each run of `group` cells; the first of equals.
fn extremes<T: Copy + PartialOrd>(cells: &[T], group: usize, largest: bool) -> Vec<T> {
    let better = |y: T, best: T| if largest { y > best } else { y < best };
    cells
        .chunks(group)
        .map(|run| run[1..].iter().fold(run[0], |best, &y| if better(y, best) { y } else { best }))
        .collect()
}

/// `sum`: runs of `group` cells added one at a time from 0 (whole numbers exactly, only the
/// total checked) or 0.0. `cohort_shift`: everything one member up along a dimension, the
/// first member zero and the last keeping its own plus the one below.
fn finish_sub(kind: SubKind, column: Col) -> Check<Col> {
    match kind {
        SubKind::Sum { group } => match column {
            Col::I(v) => totals(v.chunks(group).map(|run| run.iter().map(|x| *x as i128).sum())),
            Col::F(v) => Ok(Col::F(
                v.chunks(group)
                    .map(|run| {
                        let mut acc = 0.0f64;
                        for x in run {
                            acc += *x;
                        }
                        acc
                    })
                    .collect(),
            )),
            Col::B(_) => internal("sum of true/false values"),
        },
        SubKind::SumBy { .. } => internal("sum_by without its key"),
        SubKind::Largest { group } | SubKind::Smallest { group } => {
            let largest = matches!(kind, SubKind::Largest { .. });
            match column {
                Col::I(v) => Ok(Col::I(extremes(&v, group, largest))),
                Col::F(v) => Ok(Col::F(extremes(&v, group, largest))),
                Col::B(_) => internal("largest or smallest of true/false values"),
            }
        }
        SubKind::Shift { stride, size } => {
            let at = |c: usize| (c / stride) % size;
            match column {
                Col::I(v) => {
                    let mut out = Vec::with_capacity(v.len());
                    for c in 0..v.len() {
                        let p = at(c);
                        out.push(if size == 1 {
                            v[c]
                        } else if p == 0 {
                            0
                        } else if p == size - 1 {
                            match v[c - stride].checked_add(v[c]) {
                                Some(total) => total,
                                None => return overflow(),
                            }
                        } else {
                            v[c - stride]
                        });
                    }
                    Ok(Col::I(out))
                }
                Col::F(v) => Ok(Col::F(
                    (0..v.len())
                        .map(|c| {
                            let p = at(c);
                            if size == 1 {
                                v[c]
                            } else if p == 0 {
                                0.0
                            } else if p == size - 1 {
                                v[c - stride] + v[c]
                            } else {
                                v[c - stride]
                            }
                        })
                        .collect(),
                )),
                Col::B(_) => internal("cohort_shift of true/false values"),
            }
        }
    }
}

/// Evaluates a national formula.
pub fn eval_scalar(prog: &Program, cx: &EvalCtx) -> Check<Val> {
    let prepared = prepare(prog, cx)?;
    let mut regs = Regs::take(prog, 1);
    let mut views = Views::new(prog);
    let ran = run_block(prog, &prog.ops, cx, None, 0, 1, &mut regs, &prepared, &mut views);
    views.settle(&mut regs, prog.ty, prog.result, 1);
    let r = prog.result as usize;
    let value = match prog.ty {
        Ty::Int => Val::I(regs.i[r][0]),
        Ty::Real => Val::F(regs.f[r][0]),
        Ty::Bool => Val::B(regs.b[r][0]),
    };
    regs.put();
    ran.map(|()| value)
}

/// Evaluates a per-record formula for every record of `entity`.
pub fn eval_column(prog: &Program, entity: usize, cx: &EvalCtx) -> Check<Col> {
    let prepared = prepare(prog, cx)?;
    let count = cx.entities[entity].ids.len();
    eval_all(prog, cx, Some(entity), count, &prepared).map_err(|(_, e, _)| e)
}

/// Blocks per parallel task (4,096 records): smaller sets of records run on one thread.
const TASK_BLOCKS: usize = 16;

/// Records (or cells) `start..end`, block after block: the whole program, or (stage S10.8)
/// the part of a hoisted one that differs between records, after filling the registers it
/// reads from the part computed once.
fn eval_range(
    prog: &Program,
    cx: &EvalCtx,
    entity: Option<usize>,
    start: usize,
    end: usize,
    prepared: &Prepared,
    once: Option<(&Hoisted, &[Val])>,
) -> Partial {
    let r = prog.result as usize;
    let mut out = empty(prog.ty, end - start);
    let ran = run_range(prog, cx, entity, start, end, prepared, once, &mut |regs, len| match &mut out {
        Col::I(v) => v.extend_from_slice(&regs.i[r][..len]),
        Col::F(v) => v.extend_from_slice(&regs.f[r][..len]),
        Col::B(v) => v.extend_from_slice(&regs.b[r][..len]),
    });
    match ran {
        Ok(()) => Ok(out),
        Err((at, e)) => Err((at, e, out)),
    }
}

/// Records (or cells) `start..end`, block after block, each block's registers handed to
/// `sink` with its length. On failure: where the failing block starts, and why.
#[allow(clippy::too_many_arguments)]
fn run_range(
    prog: &Program,
    cx: &EvalCtx,
    entity: Option<usize>,
    start: usize,
    end: usize,
    prepared: &Prepared,
    once: Option<(&Hoisted, &[Val])>,
    sink: &mut dyn FnMut(&Regs, usize),
) -> Result<(), (usize, String)> {
    let count = end - start;
    let mut regs = Regs::take(prog, BLOCK.min(count.max(1)));
    let mut views = Views::new(prog);
    let mut at = start;
    let ops = once.map_or(prog.ops.as_slice(), |(h, _)| h.each.as_slice());
    // Stage S92: filled once for all the blocks, as no instruction in `each` writes them.
    if let Some((hoisted, values)) = once {
        let len = BLOCK.min(count);
        for (&(_, reg), value) in hoisted.fills.iter().zip(values) {
            match *value {
                Val::I(v) => regs.i[reg as usize][..len].fill(v),
                Val::F(v) => regs.f[reg as usize][..len].fill(v),
                Val::B(v) => regs.b[reg as usize][..len].fill(v),
            }
        }
    }
    while at < end {
        let len = BLOCK.min(end - at);
        if let Err(e) = run_block(prog, ops, cx, entity, at, len, &mut regs, prepared, &mut views) {
            regs.put();
            return Err((at, e));
        }
        views.settle(&mut regs, prog.ty, prog.result, len);
        sink(&regs, len);
        at += len;
    }
    regs.put();
    Ok(())
}

/// `wsum` and `wcount`. Whole-number sums are exact; a real sum is accumulated in
/// ascending record order, each term being `real(weight) * value`. Stage S10: the terms are
/// computed on several threads and added on one, so the sum is the same bits; a sum that
/// overflows before the first block that fails is reported first, as one thread would.
/// Stage S10.9: `quantile`. The share, then the checks (a share from 0 to 1, no value that
/// is not a number, weights that add to something), then the records with a weight in
/// order of value (ties by record order): the value of the first at which the weight so
/// far reaches the share of the total.
fn quantile(agg: &Agg, terms: &Col, weights: &[i64], counts: Option<&[i64]>, cx: &EvalCtx) -> Check<Val> {
    let Some(share) = &agg.share else { return internal("a quantile without its share") };
    let p = match eval_scalar(share, cx)? {
        Val::F(p) => p,
        _ => return internal("a quantile's share is not a real"),
    };
    if !(0.0..=1.0).contains(&p) {
        return Err("quantile(): the share must be from 0 to 1".to_string());
    }
    if let Col::F(v) = terms {
        if v.iter().any(|x| x.is_nan()) {
            return Err("quantile(): a record's value is not a number".to_string());
        }
    }
    if counts.is_some_and(|c| c.iter().any(|n| *n < 0)) {
        return Err("quantile(): a record's count is below zero".to_string());
    }
    let each: Vec<i128> = match counts {
        Some(c) => weights.iter().zip(c).map(|(w, n)| *w as i128 * *n as i128).collect(),
        None => weights.iter().map(|w| *w as i128).collect(),
    };
    let total: i128 = each.iter().sum();
    if total <= 0 {
        return Err("quantile(): the records' weights add to nothing".to_string());
    }
    let target = p * total as f64;
    // Stage S11.5: each value as a whole-number key in the same order (for a real, -0.0
    // first becomes 0.0, so the two tie, then by record, as the spec has them; no value is
    // not-a-number), paired with its record. No two pairs are equal, so the record the spec's
    // walk stops at is the one `weighted_select` finds; the value is read from the record,
    // so its sign is kept.
    let mut pairs: Vec<(u64, u32)> = match terms {
        Col::I(v) => {
            (0..weights.len()).filter(|r| each[*r] != 0).map(|r| ((v[r] as u64) ^ (1 << 63), r as u32)).collect()
        }
        Col::F(v) => {
            let key = |x: f64| {
                let bits = (x + 0.0).to_bits();
                if bits >> 63 == 1 { !bits } else { bits | (1 << 63) }
            };
            (0..weights.len()).filter(|r| each[*r] != 0).map(|r| (key(v[r]), r as u32)).collect()
        }
        Col::B(_) => return internal("a quantile of true/false values"),
    };
    let Some(r) = weighted_select(&mut pairs, &each, target) else {
        return internal("a quantile past its records");
    };
    let r = r as usize;
    Ok(match terms {
        Col::I(v) => Val::I(v[r]),
        Col::F(v) => Val::F(v[r]),
        Col::B(_) => unreachable!("checked above"),
    })
}

/// Stage S11.5: of `pairs` (distinct keys with their records), the record at which the
/// weight so far, in ascending order of key, first reaches `target` (compared as a real),
/// as walking the sorted pairs would find it, without sorting them all: each round splits
/// the pairs around the middle one and keeps the side the answer is on.
fn weighted_select(pairs: &mut [(u64, u32)], each: &[i128], target: f64) -> Option<u32> {
    let (mut lo, mut hi) = (0usize, pairs.len());
    let mut below: i128 = 0;
    while hi - lo > 32 {
        let mid = lo + (hi - lo) / 2;
        pairs[lo..hi].select_nth_unstable(mid - lo);
        let left: i128 = pairs[lo..mid].iter().map(|(_, r)| each[*r as usize]).sum();
        let pivot = each[pairs[mid].1 as usize];
        if (below + left) as f64 >= target {
            hi = mid;
        } else if (below + left + pivot) as f64 >= target {
            return Some(pairs[mid].1);
        } else {
            below += left + pivot;
            lo = mid + 1;
        }
    }
    pairs[lo..hi].sort_unstable();
    for &(_, r) in &pairs[lo..hi] {
        below += each[r as usize];
        if below as f64 >= target {
            return Some(r);
        }
    }
    None
}

fn eval_agg(agg: &Agg, cx: &EvalCtx) -> Check<Val> {
    let prog = &agg.prog;
    let prepared = prepare(prog, cx)?;
    let weights = &cx.weights[agg.entity];
    let count = weights.len();
    let (terms, failure) = split(eval_all(prog, cx, Some(agg.entity), count, &prepared));
    if matches!(agg.kind, AggKind::Quantile) {
        if let Some((_, e)) = failure {
            return Err(e);
        }
        // Stage S11.2: each record's count, then its weight times its count.
        let counts = match &agg.times {
            Some(times) => {
                let prepared = prepare(times, cx)?;
                match eval_all(times, cx, Some(agg.entity), count, &prepared) {
                    Ok(Col::I(v)) => Some(v),
                    Ok(_) => return internal("a quantile's count is not a whole number"),
                    Err((_, e, _)) => return Err(e),
                }
            }
            None => None,
        };
        return quantile(agg, &terms, weights, counts.as_deref(), cx);
    }
    let mut whole: i128 = 0;
    let mut real: f64 = 0.0;
    match (&agg.kind, &terms) {
        (AggKind::SumInt, Col::I(v)) => {
            for (w, v) in weights.iter().zip(v) {
                whole = match whole.checked_add(*w as i128 * *v as i128) {
                    Some(total) => total,
                    None => return overflow(),
                };
            }
        }
        (AggKind::SumReal, Col::F(v)) => {
            for (w, v) in weights.iter().zip(v) {
                real += *w as f64 * *v;
            }
        }
        (AggKind::Count, Col::B(v)) => {
            for (w, c) in weights.iter().zip(v) {
                if *c {
                    whole += *w as i128;
                }
            }
        }
        _ => return internal("a sum's term of another type"),
    }
    if let Some((_, e)) = failure {
        return Err(e);
    }
    match agg.kind {
        AggKind::SumReal => Ok(Val::F(real)),
        _ => match i64::try_from(whole) {
            Ok(total) => Ok(Val::I(total)),
            Err(_) => overflow(),
        },
    }
}

/// Marginal-rate schedule (formula language, `marginal`). Band k covers
/// `[lows[k], lows[k+1])` and the last band is open.
pub fn marginal_amount(x: i64, lows: &[i64], rates: &[f64]) -> Check<i64> {
    let mut acc = 0.0f64;
    let last = lows.len() - 1;
    for (k, low) in lows.iter().enumerate() {
        let mut part = x as i128 - *low as i128;
        if k < last {
            let width = lows[k + 1] as i128 - *low as i128;
            if width < 0 {
                return Err("band thresholds must not descend".to_string());
            }
            if part > width {
                part = width;
            }
        }
        if part < 0 {
            part = 0;
        }
        let Ok(part) = i64::try_from(part) else { return overflow() };
        acc += rates[k] * part as f64;
    }
    real_to_int(acc, Rounding::Round)
}

/// Whole numbers smaller than this in size, and the sum or difference of two of them, are
/// exact as reals.
const EXACT: i64 = 1 << 51;

/// Stage S31: [`marginal_amount`] for a block of records, band by band over the whole block
/// (each record's amount adds its bands in the same order, from 0.0, so it is the same
/// bits). Stage S92: the parts are worked out as reals, which hold them exactly as every
/// amount and threshold is below [`EXACT`]. False if one is not, or if anything would fail;
/// the caller then works record by record, which gives the values or the error exactly.
#[inline(always)]
fn marginal_block(d: &mut [i64], x: &[i64], lows: &[i64], rates: &[f64]) -> bool {
    let (mut acc, mut reals) = ([0.0f64; BLOCK], [0.0f64; BLOCK]);
    let (Some(acc), Some(reals)) = (acc.get_mut(..x.len()), reals.get_mut(..x.len())) else { return false };
    let small = |v: i64| (-EXACT..EXACT).contains(&v);
    if !lows.iter().all(|v| small(*v)) || !small_to_reals(reals, x) {
        return false;
    }
    for (k, &low) in lows.iter().enumerate() {
        let (rate, from) = (rates[k], low as f64);
        let width = match lows.get(k + 1) {
            Some(next) if *next < low => return false,
            Some(next) => (*next - low) as f64,
            None => f64::INFINITY,
        };
        for (a, x) in acc.iter_mut().zip(&*reals) {
            let part = *x - from;
            let part = if part > 0.0 { part } else { 0.0 };
            *a += rate * if part < width { part } else { width };
        }
    }
    to_ints(d, acc, |x| x)
}

/// Stage S31: `d[j] = v[map[j]]`.
#[inline(always)]
fn gather<T: Copy>(d: &mut [T], v: &[T], map: &[u32]) {
    for (d, m) in d.iter_mut().zip(map) {
        *d = v[*m as usize];
    }
}

/// Stage S11.1: a curve through the points (xs[k], ys[k]), xs strictly ascending (checked by
/// the caller), as docs/spec/02 defines it.
pub fn curve_value(x: f64, xs: &[f64], ys: &[f64]) -> f64 {
    let last = xs.len() - 1;
    if x.is_nan() {
        return x;
    }
    if x <= xs[0] {
        return ys[0];
    }
    if x >= xs[last] {
        return ys[last];
    }
    let mut k = 0;
    // x is a number and the points ascend, so this is "x is not below the next point".
    while x >= xs[k + 1] {
        k += 1;
    }
    ys[k] + (ys[k + 1] - ys[k]) * ((x - xs[k]) / (xs[k + 1] - xs[k]))
}

/// Stage S31: `x.round_ties_even()` without the call into the maths library that the
/// target's instruction set needs for it: below 2^52 in size, adding and taking away 2^52
/// rounds to a whole number, half to even (the default rounding of IEEE 754); a larger value
/// is whole already, and a value that is not a number is given back. The sign is kept, so
/// -0.4 gives -0.0 as `round_ties_even` does.
#[inline]
fn round_half_even(x: f64) -> f64 {
    const TWO_POW_52: f64 = 4_503_599_627_370_496.0;
    let size = x.abs();
    if size < TWO_POW_52 { ((size + TWO_POW_52) - TWO_POW_52).copysign(x) } else { x }
}

/// 1.5 times 2^52. A real below 2^51 in size added to it lands where reals are one apart, so
/// the sum is rounded to a whole number, half to even, and that number is in its low bits.
const SHIFT: f64 = 6_755_399_441_055_744.0;

/// Stage S31: `d[j]` is `round(a[j])` as a whole number; false if any value is not finite or
/// does not fit in 64 bits (those places then hold 0). Stage S92: `whole` need not round by
/// itself for half to even: a block of values below 2^51 is read from the bits of their sum
/// with [`SHIFT`], which rounds; a block with a larger value goes one by one.
#[inline(always)]
fn to_ints(d: &mut [i64], a: &[f64], whole: impl Fn(f64) -> f64) -> bool {
    let mut small = true;
    for (d, a) in d.iter_mut().zip(a) {
        let r = whole(*a);
        // Not-a-number is not small.
        small &= r.abs() < EXACT as f64;
        *d = (r + SHIFT).to_bits().wrapping_sub(SHIFT.to_bits()) as i64;
    }
    if small {
        return true;
    }
    let mut fits = true;
    for (d, a) in d.iter_mut().zip(a) {
        let r = round_half_even(whole(*a));
        // Also false for not-a-number.
        let ok = (-TWO_POW_63..TWO_POW_63).contains(&r);
        *d = if ok { r as i64 } else { 0 };
        fits &= ok;
    }
    fits
}

/// Stage S92: `d[j]` is `a[j]` as a real, by the bits of [`SHIFT`] plus it; false if any is
/// not below 2^51 in size (the places then hold nothing of use).
#[inline(always)]
fn small_to_reals(d: &mut [f64], a: &[i64]) -> bool {
    let mut large = 0u64;
    for (d, a) in d.iter_mut().zip(a) {
        large |= a.wrapping_add(EXACT) as u64;
        *d = f64::from_bits(SHIFT.to_bits().wrapping_add(*a as u64)) - SHIFT;
    }
    large < 2 * EXACT as u64
}

/// `round` is half to even, `floor` is toward minus infinity, `ceil` toward plus infinity.
#[inline]
pub fn real_to_int(x: f64, mode: Rounding) -> Check<i64> {
    let r = match mode {
        Rounding::Round => round_half_even(x),
        Rounding::Floor => x.floor(),
        Rounding::Ceil => x.ceil(),
    };
    // Also false for not-a-number.
    if (-TWO_POW_63..TWO_POW_63).contains(&r) { Ok(r as i64) } else { unfit() }
}

fn unfit<T>() -> Check<T> {
    Err("conversion to a whole number of a value that is not finite or does not fit in 64 bits".to_string())
}

fn scalar<'a>(cx: &'a EvalCtx, src: Src) -> &'a Val {
    if let Some(swap) = cx.swap.filter(|s| s.sym == src.sym && s.lagged == src.lagged) {
        return &swap.scal[src.sym as usize];
    }
    if src.lagged { &cx.prev_scal[src.sym as usize] } else { &cx.scal[src.sym as usize] }
}

fn column<'a>(cx: &'a EvalCtx, src: Src) -> &'a Col {
    if let Some(swap) = cx.swap.filter(|s| s.sym == src.sym && s.lagged == src.lagged) {
        return &swap.cols[src.sym as usize];
    }
    if src.lagged { &cx.prev_cols[src.sym as usize] } else { &cx.cols[src.sym as usize] }
}

/// The destination register for the block, and the sources' values (stage S31: read in
/// place for a register that is a view).
macro_rules! pick {
    ($file:expr, $views:expr, $len:expr, $d:expr, $a:expr) => {{
        let Ok([d, a]) = $file.get_disjoint_mut([$d as usize, $a as usize]) else { return internal("register clash") };
        (&mut d[..$len], &$views[$a as usize].unwrap_or(a)[..$len])
    }};
    ($file:expr, $views:expr, $len:expr, $d:expr, $a:expr, $b:expr) => {{
        let Ok([d, a, b]) = $file.get_disjoint_mut([$d as usize, $a as usize, $b as usize]) else {
            return internal("register clash");
        };
        (&mut d[..$len], &$views[$a as usize].unwrap_or(a)[..$len], &$views[$b as usize].unwrap_or(b)[..$len])
    }};
    ($file:expr, $views:expr, $len:expr, $d:expr, $a:expr, $b:expr, $c:expr) => {{
        let Ok([d, a, b, c]) = $file.get_disjoint_mut([$d as usize, $a as usize, $b as usize, $c as usize]) else {
            return internal("register clash");
        };
        (
            &mut d[..$len],
            &$views[$a as usize].unwrap_or(a)[..$len],
            &$views[$b as usize].unwrap_or(b)[..$len],
            &$views[$c as usize].unwrap_or(c)[..$len],
        )
    }};
}

/// Stage S31: register `r`'s values for the block, read in place if it is a view.
#[inline(always)]
fn view<'a, T>(file: &'a [Vec<T>], views: &[Option<&'a [T]>], r: R, len: usize) -> &'a [T] {
    &views[r as usize].unwrap_or(&file[r as usize])[..len]
}

/// Stage S92: `a` if `c`, else `b`, by their bits: the compiler works on several at a time,
/// which it does not when the choice is an `if`.
#[inline(always)]
fn pick_bits(c: bool, a: u64, b: u64) -> u64 {
    b ^ ((a ^ b) & u64::from(c).wrapping_neg())
}

/// Stage S31: `d[j] = a[j] <cmp> b[j]`, the comparison chosen once for the block.
#[inline(always)]
fn compare<T: PartialOrd + Copy>(cmp: Cmp, d: &mut [bool], a: &[T], b: &[T]) {
    #[inline(always)]
    fn each<T: Copy>(d: &mut [bool], a: &[T], b: &[T], f: impl Fn(T, T) -> bool) {
        for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
            *d = f(*a, *b);
        }
    }
    match cmp {
        Cmp::Lt => each(d, a, b, |x, y| x < y),
        Cmp::Le => each(d, a, b, |x, y| x <= y),
        Cmp::Gt => each(d, a, b, |x, y| x > y),
        Cmp::Ge => each(d, a, b, |x, y| x >= y),
        Cmp::Eq => each(d, a, b, |x, y| x == y),
        Cmp::Ne => each(d, a, b, |x, y| x != y),
    }
}

/// Stage S31: `d[j] = f(a[j], b[j])` for whole numbers, `f` giving the result and a number
/// that is below zero if it overflowed; true if any did.
#[inline(always)]
fn checked_ints(d: &mut [i64], a: &[i64], b: &[i64], f: impl Fn(i64, i64) -> (i64, i64)) -> bool {
    let mut bad = 0;
    for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
        let (v, o) = f(*a, *b);
        *d = v;
        bad |= o;
    }
    bad < 0
}

/// Stage S92: a sum overflows when its sign is that of neither number, a difference when the
/// signs differ and its own is not the first number's.
#[inline(always)]
fn added(a: i64, b: i64) -> (i64, i64) {
    let v = a.wrapping_add(b);
    (v, (a ^ v) & (b ^ v))
}

#[inline(always)]
fn taken(a: i64, b: i64) -> (i64, i64) {
    let v = a.wrapping_sub(b);
    (v, (a ^ b) & (a ^ v))
}

#[inline(always)]
fn multiplied(a: i64, b: i64) -> (i64, i64) {
    let (v, o) = a.overflowing_mul(b);
    (v, -i64::from(o))
}

/// Stage S31: for each register, its values for the block when they are read where they
/// already are (a column, a coordinate table or a sub-program's result) instead of being
/// copied into it. Only the instruction that writes a register sets its view, and that
/// instruction runs in every block before anything reads the register.
struct Views<'v> {
    i: Vec<Option<&'v [i64]>>,
    f: Vec<Option<&'v [f64]>>,
    b: Vec<Option<&'v [bool]>>,
}

impl<'v> Views<'v> {
    fn new(prog: &Program) -> Views<'v> {
        Views { i: vec![None; prog.n_i as usize], f: vec![None; prog.n_f as usize], b: vec![None; prog.n_b as usize] }
    }

    /// Copies register `r`'s values into it if they are read in place, for what reads the
    /// registers after a block (the result, or the values a hoisted program fills in).
    fn settle(&self, regs: &mut Regs, ty: Ty, r: R, len: usize) {
        let r = r as usize;
        match ty {
            Ty::Int => {
                if let Some(v) = self.i[r] {
                    regs.i[r][..len].copy_from_slice(v);
                }
            }
            Ty::Real => {
                if let Some(v) = self.f[r] {
                    regs.f[r][..len].copy_from_slice(v);
                }
            }
            Ty::Bool => {
                if let Some(v) = self.b[r] {
                    regs.b[r][..len].copy_from_slice(v);
                }
            }
        }
    }
}

/// Runs `ops` over one block. Stage S92: the same code is compiled a second time for
/// processors with AVX2, whose registers hold twice as many values: the same operations on
/// each value, so the same bits (AVX2 has no fused multiply-add, and the compiler makes none).
#[allow(clippy::too_many_arguments)]
fn run_block<'v>(
    prog: &'v Program,
    ops: &[Op],
    cx: &'v EvalCtx,
    entity: Option<usize>,
    start: usize,
    len: usize,
    regs: &mut Regs,
    prepared: &'v Prepared,
    views: &mut Views<'v>,
) -> Check<()> {
    #[cfg(target_arch = "x86_64")]
    {
        #[target_feature(enable = "avx2")]
        #[allow(clippy::too_many_arguments)]
        fn wide<'v>(
            prog: &'v Program,
            ops: &[Op],
            cx: &'v EvalCtx,
            entity: Option<usize>,
            start: usize,
            len: usize,
            regs: &mut Regs,
            prepared: &'v Prepared,
            views: &mut Views<'v>,
        ) -> Check<()> {
            run_ops(prog, ops, cx, entity, start, len, regs, prepared, views)
        }
        if std::arch::is_x86_feature_detected!("avx2") {
            // SAFETY: the processor has AVX2, which is all that `wide` needs.
            return unsafe { wide(prog, ops, cx, entity, start, len, regs, prepared, views) };
        }
    }
    run_ops(prog, ops, cx, entity, start, len, regs, prepared, views)
}

#[allow(clippy::too_many_arguments)]
#[inline(always)]
fn run_ops<'v>(
    prog: &'v Program,
    ops: &[Op],
    cx: &'v EvalCtx,
    entity: Option<usize>,
    start: usize,
    len: usize,
    regs: &mut Regs,
    prepared: &'v Prepared,
    views: &mut Views<'v>,
) -> Check<()> {
    let end = start + len;
    for op in ops {
        match *op {
            Op::ConstI(d, v) => regs.i[d as usize][..len].fill(v),
            Op::ConstF(d, v) => regs.f[d as usize][..len].fill(v),
            Op::ConstB(d, v) => regs.b[d as usize][..len].fill(v),
            Op::LoadSI(d, src) => match scalar(cx, src) {
                Val::I(v) => regs.i[d as usize][..len].fill(*v),
                _ => return internal("whole-number load of another type"),
            },
            Op::LoadSF(d, src) => match scalar(cx, src) {
                Val::F(v) => regs.f[d as usize][..len].fill(*v),
                _ => return internal("real load of another type"),
            },
            Op::LoadSB(d, src) => match scalar(cx, src) {
                Val::B(v) => regs.b[d as usize][..len].fill(*v),
                _ => return internal("true/false load of another type"),
            },
            // Stage S31: a column, a coordinate table or a sub-program's result is read where
            // it is, not copied into the register.
            Op::LoadCI(d, src) => match column(cx, src) {
                Col::I(v) if v.len() >= end => views.i[d as usize] = Some(&v[start..end]),
                _ => return internal("whole-number column load"),
            },
            Op::LoadCF(d, src) => match column(cx, src) {
                Col::F(v) if v.len() >= end => views.f[d as usize] = Some(&v[start..end]),
                _ => return internal("real column load"),
            },
            Op::LoadCB(d, src) => match column(cx, src) {
                Col::B(v) if v.len() >= end => views.b[d as usize] = Some(&v[start..end]),
                _ => return internal("true/false column load"),
            },
            Op::LoadGI(d, src, g) => {
                let Col::I(v) = column(cx, src) else { return internal("whole-number gather") };
                gather(&mut regs.i[d as usize][..len], v, &prog.gathers[g as usize][start..end]);
            }
            Op::LoadGF(d, src, g) => {
                let Col::F(v) = column(cx, src) else { return internal("real gather") };
                gather(&mut regs.f[d as usize][..len], v, &prog.gathers[g as usize][start..end]);
            }
            Op::LoadGB(d, src, g) => {
                let Col::B(v) = column(cx, src) else { return internal("true/false gather") };
                gather(&mut regs.b[d as usize][..len], v, &prog.gathers[g as usize][start..end]);
            }
            Op::Coord(d, c) => views.i[d as usize] = Some(&prog.coords[c as usize][start..end]),
            Op::IndexI(d, u) | Op::IndexF(d, u) | Op::IndexB(d, u) => {
                let usage = &prog.indexes[u as usize];
                // Stage S31: on the stack (a block has at most BLOCK records).
                let mut flats = [0u32; BLOCK];
                let flats = &mut flats[..len];
                if !usage.base.is_empty() {
                    flats.copy_from_slice(&usage.base[start..end]);
                }
                for fixed in &usage.fixed {
                    let coords = view(&regs.i, &views.i, fixed.reg, len);
                    // Stage S92: every place first, then the search for the one that is wrong.
                    let mut outside = false;
                    for (f, v) in flats.iter_mut().zip(coords) {
                        let pos = v.wrapping_sub(fixed.first) as u64;
                        outside |= pos >= fixed.size as u64;
                        *f = f.wrapping_add((pos as u32).wrapping_mul(fixed.stride));
                    }
                    if outside {
                        let member =
                            |v: i64| v.checked_sub(fixed.first).is_some_and(|p| (0..fixed.size as i64).contains(&p));
                        let v = coords.iter().find(|v| !member(**v)).copied().unwrap_or_default();
                        return Err(format!("{}[{}: {v}]: {} has no such member", usage.name, fixed.dim, fixed.dim));
                    }
                }
                match (op, column(cx, usage.src)) {
                    (Op::IndexI(..), Col::I(v)) => gather(&mut regs.i[d as usize][..len], v, flats),
                    (Op::IndexF(..), Col::F(v)) => gather(&mut regs.f[d as usize][..len], v, flats),
                    (Op::IndexB(..), Col::B(v)) => gather(&mut regs.b[d as usize][..len], v, flats),
                    _ => return internal("index of another type"),
                }
            }
            Op::LoadAggByI(d, k, g) => {
                let Col::I(v) = &prepared.aggs_by[k as usize] else { return internal("grouped aggregate type") };
                gather(&mut regs.i[d as usize][..len], v, &prog.gathers[g as usize][start..end]);
            }
            Op::LoadAggByF(d, k, g) => {
                let Col::F(v) = &prepared.aggs_by[k as usize] else { return internal("grouped aggregate type") };
                gather(&mut regs.f[d as usize][..len], v, &prog.gathers[g as usize][start..end]);
            }
            Op::LoadSubI(d, k) => match &prepared.subs[k as usize] {
                Col::I(v) => views.i[d as usize] = Some(&v[start..end]),
                _ => return internal("sub-program type"),
            },
            Op::LoadSubF(d, k) => match &prepared.subs[k as usize] {
                Col::F(v) => views.f[d as usize] = Some(&v[start..end]),
                _ => return internal("sub-program type"),
            },
            Op::LoadAggI(d, k) => match prepared.aggs[k as usize] {
                Val::I(v) => regs.i[d as usize][..len].fill(v),
                _ => return internal("aggregate type"),
            },
            Op::LoadAggF(d, k) => match prepared.aggs[k as usize] {
                Val::F(v) => regs.f[d as usize][..len].fill(v),
                _ => return internal("aggregate type"),
            },
            Op::NegI(d, a) => {
                let (d, a) = pick!(regs.i, views.i, len, d, a);
                let mut bad = false;
                for (d, a) in d.iter_mut().zip(a) {
                    let (v, o) = a.overflowing_neg();
                    *d = v;
                    bad |= o;
                }
                if bad {
                    return overflow();
                }
            }
            Op::NegF(d, a) => {
                let (d, a) = pick!(regs.f, views.f, len, d, a);
                for (d, a) in d.iter_mut().zip(a) {
                    *d = -*a;
                }
            }
            Op::NotB(d, a) => {
                let (d, a) = pick!(regs.b, views.b, len, d, a);
                for (d, a) in d.iter_mut().zip(a) {
                    *d = !*a;
                }
            }
            // Stage S31: one loop per operation, so that no choice is made per record.
            Op::AddI(d, a, b) => {
                let (d, a, b) = pick!(regs.i, views.i, len, d, a, b);
                if checked_ints(d, a, b, added) {
                    return overflow();
                }
            }
            Op::SubI(d, a, b) => {
                let (d, a, b) = pick!(regs.i, views.i, len, d, a, b);
                if checked_ints(d, a, b, taken) {
                    return overflow();
                }
            }
            Op::MulI(d, a, b) => {
                let (d, a, b) = pick!(regs.i, views.i, len, d, a, b);
                if checked_ints(d, a, b, multiplied) {
                    return overflow();
                }
            }
            Op::AddF(d, a, b) => {
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = *a + *b;
                }
            }
            Op::SubF(d, a, b) => {
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = *a - *b;
                }
            }
            Op::MulF(d, a, b) => {
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = *a * *b;
                }
            }
            Op::DivF(d, a, b) => {
                // IEEE 754 division: x/0 is an infinity or not-a-number, never a trap.
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = *a / *b;
                }
            }
            Op::IToF(d, a) => {
                let (d, a) = (&mut regs.f[d as usize][..len], view(&regs.i, &views.i, a, len));
                if !small_to_reals(d, a) {
                    for (d, a) in d.iter_mut().zip(a) {
                        *d = *a as f64;
                    }
                }
            }
            Op::CmpI(cmp, d, a, b) => {
                let (a, b) = (view(&regs.i, &views.i, a, len), view(&regs.i, &views.i, b, len));
                compare(cmp, &mut regs.b[d as usize][..len], a, b)
            }
            Op::CmpF(cmp, d, a, b) => {
                let (a, b) = (view(&regs.f, &views.f, a, len), view(&regs.f, &views.f, b, len));
                compare(cmp, &mut regs.b[d as usize][..len], a, b)
            }
            Op::CmpB(equal, d, a, b) => {
                let (d, a, b) = pick!(regs.b, views.b, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = (*a == *b) == equal;
                }
            }
            Op::AndB(d, a, b) => {
                let (d, a, b) = pick!(regs.b, views.b, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = *a & *b;
                }
            }
            Op::OrB(d, a, b) => {
                let (d, a, b) = pick!(regs.b, views.b, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = *a | *b;
                }
            }
            // min(a, b) is b if b < a, else a; max(a, b) is b if b > a, else a.
            Op::MinI(d, a, b) => {
                let (d, a, b) = pick!(regs.i, views.i, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = if *b < *a { *b } else { *a };
                }
            }
            Op::MaxI(d, a, b) => {
                let (d, a, b) = pick!(regs.i, views.i, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = if *b > *a { *b } else { *a };
                }
            }
            Op::MinF(d, a, b) => {
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = if *b < *a { *b } else { *a };
                }
            }
            Op::MaxF(d, a, b) => {
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = if *b > *a { *b } else { *a };
                }
            }
            // clamp(x, lo, hi) is min(max(x, lo), hi) with the definitions above.
            Op::ClampI(d, x, lo, hi) => {
                let (d, x, lo, hi) = pick!(regs.i, views.i, len, d, x, lo, hi);
                for j in 0..len {
                    let m = if lo[j] > x[j] { lo[j] } else { x[j] };
                    d[j] = if hi[j] < m { hi[j] } else { m };
                }
            }
            Op::ClampF(d, x, lo, hi) => {
                let (d, x, lo, hi) = pick!(regs.f, views.f, len, d, x, lo, hi);
                for j in 0..len {
                    let m = if lo[j] > x[j] { lo[j] } else { x[j] };
                    d[j] = if hi[j] < m { hi[j] } else { m };
                }
            }
            Op::AbsI(d, a) => {
                let (d, a) = pick!(regs.i, views.i, len, d, a);
                let mut bad = false;
                for (d, a) in d.iter_mut().zip(a) {
                    let (v, o) = a.overflowing_abs();
                    *d = v;
                    bad |= o;
                }
                if bad {
                    return overflow();
                }
            }
            Op::AbsF(d, a) => {
                let (d, a) = pick!(regs.f, views.f, len, d, a);
                for (d, a) in d.iter_mut().zip(a) {
                    *d = a.abs();
                }
            }
            Op::Exp(d, a) => {
                let (d, a) = pick!(regs.f, views.f, len, d, a);
                for (d, a) in d.iter_mut().zip(a) {
                    *d = crate::program::exp_fixed(*a);
                }
            }
            Op::Ln(d, a) => {
                let (d, a) = pick!(regs.f, views.f, len, d, a);
                for (d, a) in d.iter_mut().zip(a) {
                    *d = crate::program::ln_fixed(*a);
                }
            }
            Op::Sqrt(d, a) => {
                let (d, a) = pick!(regs.f, views.f, len, d, a);
                for (d, a) in d.iter_mut().zip(a) {
                    *d = crate::program::sqrt_fixed(*a);
                }
            }
            Op::Pow(d, a, b) => {
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for ((d, a), b) in d.iter_mut().zip(a).zip(b) {
                    *d = crate::program::pow_fixed(*a, *b);
                }
            }
            Op::ToInt(mode, d, a) => {
                // Stage S31: the rounding is chosen once for the block, and a value that does
                // not fit fails the block after the loop (the error is the same for any value).
                let (d, a) = (&mut regs.i[d as usize][..len], view(&regs.f, &views.f, a, len));
                let fits = match mode {
                    Rounding::Round => to_ints(d, a, |x| x),
                    Rounding::Floor => to_ints(d, a, f64::floor),
                    Rounding::Ceil => to_ints(d, a, f64::ceil),
                };
                if !fits {
                    return unfit();
                }
            }
            Op::SelI(d, c, a, b) => {
                let c = view(&regs.b, &views.b, c, len);
                let (d, a, b) = pick!(regs.i, views.i, len, d, a, b);
                for (((d, c), a), b) in d.iter_mut().zip(c).zip(a).zip(b) {
                    *d = pick_bits(*c, *a as u64, *b as u64) as i64;
                }
            }
            Op::SelF(d, c, a, b) => {
                let c = view(&regs.b, &views.b, c, len);
                let (d, a, b) = pick!(regs.f, views.f, len, d, a, b);
                for (((d, c), a), b) in d.iter_mut().zip(c).zip(a).zip(b) {
                    *d = f64::from_bits(pick_bits(*c, a.to_bits(), b.to_bits()));
                }
            }
            Op::SelB(d, c, a, b) => {
                let (d, c, a, b) = pick!(regs.b, views.b, len, d, c, a, b);
                for (((d, c), a), b) in d.iter_mut().zip(c).zip(a).zip(b) {
                    *d = if *c { *a } else { *b };
                }
            }
            Op::SafeDiv(d, a, b, fallback) => {
                let (d, a, b, fallback) = pick!(regs.f, views.f, len, d, a, b, fallback);
                for j in 0..len {
                    d[j] = if b[j] == 0.0 { fallback[j] } else { a[j] / b[j] };
                }
            }
            Op::MulDiv(d, a, b, c) => {
                let (d, a, b, c) = pick!(regs.i, views.i, len, d, a, b, c);
                for j in 0..len {
                    if c[j] <= 0 {
                        return Err("muldiv(): the divisor must be positive".to_string());
                    }
                    let quotient = (a[j] as i128 * b[j] as i128).div_euclid(c[j] as i128);
                    let Ok(quotient) = i64::try_from(quotient) else { return overflow() };
                    d[j] = quotient;
                }
            }
            Op::DivI(d, a, b) | Op::ModI(d, a, b) => {
                let div = matches!(op, Op::DivI(..));
                let (d, a, b) = pick!(regs.i, views.i, len, d, a, b);
                for j in 0..len {
                    if b[j] <= 0 {
                        let name = if div { "div" } else { "mod" };
                        return Err(format!("{name}(): the divisor must be positive"));
                    }
                    // With a positive divisor floor division is Euclid's, and cannot overflow.
                    d[j] = if div { a[j].div_euclid(b[j]) } else { a[j].rem_euclid(b[j]) };
                }
            }
            Op::Marginal(d, x, k) => {
                let (lows, rates) = &prepared.tables[k as usize];
                let (d, x) = pick!(regs.i, views.i, len, d, x);
                if !marginal_block(d, x, lows, rates) {
                    // Something does not fit: record by record, for the error one record after
                    // another meets first.
                    for (d, x) in d.iter_mut().zip(x) {
                        *d = marginal_amount(*x, lows, rates)?;
                    }
                }
            }
            Op::Curve(d, x, k) => {
                let (xs, ys) = &prepared.curves[k as usize];
                // A point that is not a number fails too.
                if xs.windows(2).any(|w| w[0].partial_cmp(&w[1]) != Some(std::cmp::Ordering::Less)) {
                    return Err("curve(): a curve's points must have ascending x".to_string());
                }
                let (d, x) = pick!(regs.f, views.f, len, d, x);
                for (d, x) in d.iter_mut().zip(x) {
                    *d = curve_value(*x, xs, ys);
                }
            }
            Op::Rand(d, stream, per_record) => {
                let d = &mut regs.f[d as usize][..len];
                match (per_record, entity) {
                    (true, Some(entity)) => {
                        let ids = &cx.entities[entity].ids[start..end];
                        for (d, id) in d.iter_mut().zip(ids) {
                            *d = uniform(cx.seed, stream, *id, cx.step);
                        }
                    }
                    (false, _) => d.fill(uniform(cx.seed, stream, 0, cx.step)),
                    (true, None) => return internal("per-record draw in a national formula"),
                }
            }
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::{
        BLOCK, EXACT, added, marginal_amount, marginal_block, multiplied, round_half_even, small_to_reals, taken,
        to_ints,
    };

    /// Stage S92: whole numbers and reals turned into one another by their bits are what `as`
    /// and `round_ties_even` give, at the edges of what the short way takes and past them.
    #[test]
    fn conversions_by_bits_are_the_plain_ones() {
        let mut whole: Vec<i64> = vec![0, 1, -1, EXACT - 1, -EXACT, 1 << 40, -(1 << 40)];
        let mut x: u64 = 0x9e37_79b9_7f4a_7c15;
        for _ in 0..10_000 {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            whole.push(x as i64 >> 12);
        }
        let mut reals = vec![0.0; whole.len()];
        assert!(small_to_reals(&mut reals, &whole));
        assert!(whole.iter().zip(&reals).all(|(v, r)| (*v as f64).to_bits() == r.to_bits()));
        for large in [EXACT, -EXACT - 1, i64::MAX, i64::MIN] {
            assert!(!small_to_reals(&mut [0.0; 2], &[3, large]), "{large}");
        }
        let edge = EXACT as f64;
        let mut values = vec![0.5, -0.5, 1.5, -2.5, -0.0, edge - 0.5, 0.5 - edge, edge - 1.0];
        values.extend(whole.iter().map(|v| *v as f64 / 1024.0));
        let round_all = |values: &[f64]| {
            let mut out = vec![0; values.len()];
            (to_ints(&mut out, values, |v| v), out)
        };
        let plain = |v: &f64| v.round_ties_even() as i64;
        assert_eq!(round_all(&values), (true, values.iter().map(plain).collect()));
        // One value past the edge sends the block the long way, to the same numbers.
        values.extend([edge, -edge, 9.0e18, -9_223_372_036_854_775_808.0]);
        assert_eq!(round_all(&values), (true, values.iter().map(plain).collect()));
        for bad in [f64::NAN, f64::INFINITY, 9.3e18] {
            assert_eq!(round_all(&[2.5, bad]), (false, vec![2, 0]), "{bad}");
        }
    }

    /// Stage S92: a whole-number sum, difference or product says it overflowed exactly when it did.
    #[test]
    fn overflow_is_seen_in_the_sign() {
        let edges = [i64::MIN, i64::MIN + 1, -EXACT, -2, -1, 0, 1, 2, EXACT, i64::MAX - 1, i64::MAX];
        for a in edges {
            for b in edges {
                let seen = [added(a, b), taken(a, b), multiplied(a, b)].map(|(v, o)| (v, o < 0));
                assert_eq!(seen, [a.overflowing_add(b), a.overflowing_sub(b), a.overflowing_mul(b)], "{a} {b}");
            }
        }
    }

    /// Stage S31: a block of marginal amounts is the records' amounts one by one, and a block
    /// with anything that fails or does not fit is handed back.
    #[test]
    fn marginal_block_is_marginal_amount() {
        let tables: Vec<(Vec<i64>, Vec<f64>)> = vec![
            (vec![0], vec![0.2]),
            (vec![0, 1_257_000, 5_027_000, 12_514_000], vec![0.0, 0.2, 0.4, 0.45]),
            (vec![-500, 0, 300], vec![0.1, 0.33, 0.7]),
            (vec![i64::MIN, 0, i64::MAX], vec![0.5, 0.25, 1.0]),
            (vec![0, 10, 5], vec![0.1, 0.2, 0.3]),
            (vec![0, 100], vec![1e300, 1e300]),
        ];
        let mut x: u64 = 0x9e37_79b9_7f4a_7c15;
        let mut next = || {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            x
        };
        for (lows, rates) in &tables {
            for round in 0..200 {
                let len = 1 + (next() as usize) % BLOCK;
                let xs: Vec<i64> = (0..len)
                    .map(|_| match (next() % 4, round % 2) {
                        (0, 0) => next() as i64,
                        (0, _) => [i64::MIN, i64::MAX, 0, -1][(next() % 4) as usize],
                        _ => (next() % 40_000_000) as i64 - 10_000_000,
                    })
                    .collect();
                let one_by_one: Result<Vec<i64>, String> =
                    xs.iter().map(|v| marginal_amount(*v, lows, rates)).collect();
                let mut block = vec![0; len];
                if marginal_block(&mut block, &xs, lows, rates) {
                    assert_eq!(Ok(block), one_by_one, "{lows:?}");
                }
            }
        }
        // A block of plain amounts is never handed back.
        let xs: Vec<i64> = (0..BLOCK as i64).map(|k| k * 100_003).collect();
        assert!(marginal_block(&mut [0; BLOCK], &xs, &tables[1].0, &tables[1].1));
    }

    /// Stage S31: the rounding gives the bits `round_ties_even` gives.
    #[test]
    fn round_half_even_is_round_ties_even() {
        let mut values = vec![
            0.0,
            -0.0,
            0.4,
            -0.4,
            0.5,
            -0.5,
            1.5,
            2.5,
            -2.5,
            4_503_599_627_370_495.5,
            4_503_599_627_370_496.0,
            9_007_199_254_740_993.0,
            1e300,
            f64::MIN_POSITIVE,
            f64::INFINITY,
            f64::NEG_INFINITY,
            f64::NAN,
        ];
        let mut x: u64 = 0x9e37_79b9_7f4a_7c15;
        for _ in 0..100_000 {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            values.push(f64::from_bits(x));
            values.push((x % 2_000_001) as f64 / 4.0 - 250_000.0);
        }
        // A signalling not-a-number is the one input on which targets differ: the maths library
        // of some sets its quiet bit (Windows), others give it back as it is (Linux). Ours gives
        // it back as it is on every target. Arithmetic never makes one, so no run meets it.
        const QUIET: u64 = 1 << 51;
        for v in values {
            let ours = round_half_even(v);
            if v.is_nan() && v.to_bits() & QUIET == 0 {
                assert_eq!(ours.to_bits(), v.to_bits(), "{v:e}");
                assert!(v.round_ties_even().is_nan(), "{v:e}");
            } else {
                assert_eq!(ours.to_bits(), v.round_ties_even().to_bits(), "{v:e}");
            }
        }
    }
}
