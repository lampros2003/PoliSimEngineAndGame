//! Stage S21: a situation's trigger, where it is a threshold on one value.
//!
//! A situation (model format 1, "Situations") turns on when `start` holds and off when `end`
//! does. In the common case both compare one value with a threshold, on opposite sides
//! (`output_growth < -0.005`, then `output_growth > 0.005`), perhaps after a guard that only
//! says the threshold is known yet (`debt_at_start > 0.0 and debt_to_gdp > ...`). Then a
//! client can show how near the value is to setting the situation off or ending it. Any
//! other shape of formula has no trigger here, and a client shows nothing more.

use crate::error::Result;
use crate::model::{Kind, Model};
use crate::program::Val;
use crate::sim::{Computed, Simulation};
use crate::syntax::{BinOp, Node, parse};
use crate::units::Unit;

/// A situation that starts when one value crosses one threshold and ends when it crosses
/// another back.
#[derive(Clone, Debug, PartialEq)]
pub struct Trigger {
    /// The situation's name.
    pub situation: String,
    /// The value compared, as a formula (a name, or a dimensioned element such as
    /// `service_level[function: 0]`).
    pub value: String,
    /// True when the situation starts with the value above its threshold (`>` or `>=`).
    pub above: bool,
    /// The threshold at which it starts, and the one at which it ends, as formulas (the same
    /// one when the situation has no `end`).
    pub start: String,
    pub end: String,
    unit: Unit,
}

/// The value now and the two thresholds, as reals (money in minor units, as stored).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Levels {
    pub value: f64,
    pub start: f64,
    pub end: f64,
}

/// The triggers of the model's situations that are thresholds on one value, in declaration
/// order.
pub fn triggers(model: &Model) -> Vec<Trigger> {
    let mut out = Vec::new();
    for d in &model.symbols {
        if d.kind != Kind::State || !d.spec.contains_key("situation") {
            continue;
        }
        let Some(next) = d.expr.as_deref() else { continue };
        let Ok(node) = parse(next) else { continue };
        // The loader writes `select(x, not (<end>), <start>)`, or `<start>` without an end.
        let (start, end) = match &node {
            Node::Call(f, args) if f == "select" && args.len() == 3 && args[0] == Node::Name(d.name.clone()) => {
                match &args[1] {
                    Node::Not(end) => (&args[2], Some(end.as_ref())),
                    _ => continue,
                }
            }
            other => (other, None),
        };
        let Some((value, above, start)) = comparison(start, true) else { continue };
        let end = match end {
            None => start,
            Some(end) => match comparison(end, false) {
                Some((v, a, threshold)) if v == value && a != above => threshold,
                _ => continue,
            },
        };
        let base = match value {
            Node::Name(n) | Node::Index(n, _) => n,
            _ => continue,
        };
        let Some(compared) = model.sym(base) else { continue };
        out.push(Trigger {
            situation: d.name.clone(),
            value: source(value),
            above,
            start: source(start),
            end: source(end),
            unit: compared.unit.clone(),
        });
    }
    out
}

/// `value op threshold`, where `value` is a name or a dimensioned element and `op` one of
/// `<`, `<=`, `>`, `>=`; with `guarded`, perhaps after guards joined by `and`. Gives the
/// value, whether `op` is `>` or `>=`, and the threshold.
fn comparison(node: &Node, guarded: bool) -> Option<(&Node, bool, &Node)> {
    match node {
        Node::Bin(BinOp::And, guard, right) if guarded => {
            // A guard says when the threshold is known; one that reads the value itself
            // (`count >= 2 and count <= 3`) makes it more than one threshold.
            let found = comparison(right, true)?;
            let (Node::Name(base) | Node::Index(base, _)) = found.0 else { return None };
            (!mentions(guard, base)).then_some(found)
        }
        Node::Bin(op @ (BinOp::Lt | BinOp::Le | BinOp::Gt | BinOp::Ge), value, threshold) if matches!(value.as_ref(), Node::Name(n) | Node::Index(n, _) if !mentions(threshold, n)) => {
            Some((value.as_ref(), matches!(op, BinOp::Gt | BinOp::Ge), threshold.as_ref()))
        }
        _ => None,
    }
}

/// Whether a formula reads `name`.
fn mentions(node: &Node, name: &str) -> bool {
    match node {
        Node::Int(_) | Node::Real(_) | Node::Bool(_) => false,
        Node::Name(n) => n == name,
        Node::Neg(x) | Node::Not(x) => mentions(x, name),
        Node::Bin(_, a, b) => mentions(a, name) || mentions(b, name),
        Node::Call(_, args) => args.iter().any(|a| mentions(a, name)),
        Node::Index(n, fixed) => n == name || fixed.iter().any(|(_, e)| mentions(e, name)),
    }
}

/// A formula written back as text that parses to the same tree.
fn source(node: &Node) -> String {
    match node {
        Node::Int(v) => v.to_string(),
        Node::Real(v) => format!("{v:?}"),
        Node::Bool(v) => v.to_string(),
        Node::Name(n) => n.clone(),
        Node::Neg(x) => format!("-({})", source(x)),
        Node::Not(x) => format!("not ({})", source(x)),
        Node::Bin(op, a, b) => format!("({} {} {})", source(a), op.symbol(), source(b)),
        Node::Call(f, args) => format!("{f}({})", args.iter().map(source).collect::<Vec<_>>().join(", ")),
        Node::Index(n, fixed) => {
            let fixed: Vec<String> = fixed.iter().map(|(d, e)| format!("{d}: {}", source(e))).collect();
            format!("{n}[{}]", fixed.join(", "))
        }
    }
}

impl Simulation {
    /// Stage S21: each trigger's value and thresholds as the run stands now; an error for a
    /// trigger whose formulas cannot be worked out (none is expected: they are the model's).
    pub fn trigger_levels(&self, trigger: &Trigger) -> Result<Levels> {
        let real = |src: &str| -> Result<f64> {
            match self.evaluate_in(src, &trigger.unit)? {
                Computed::One(Val::F(v)) => Ok(v),
                Computed::One(Val::I(v)) => Ok(v as f64),
                _ => Ok(f64::NAN),
            }
        };
        Ok(Levels { value: real(&trigger.value)?, start: real(&trigger.start)?, end: real(&trigger.end)? })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn formulas_are_written_back_as_they_parse() {
        for src in [
            "output_growth < -0.005",
            "debt_at_start > 0.0 and debt_to_gdp > debt_at_start + 0.07",
            "service_level[function: 0] < 0.95",
            "waiting_list < round(0.99 * record_waiting_list)",
            "x > 1e-7 or not (y <= 2)",
        ] {
            let node = parse(src).unwrap();
            assert_eq!(parse(&source(&node)).unwrap(), node, "{src}");
        }
    }
}
