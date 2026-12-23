//! How much of a full rim each node of the board takes (`_lay_full` in `client/scripts/web.gd`):
//! a few hundred sums over every node for each beginning of the rim that is weighed.
//!
//! The nodes are numbered area by area, each area's policies and then its statistics. Places
//! round the rim are fractions of its length, counted on past 1 where a row passes its beginning.

use godot::prelude::*;

struct Node {
    policy: bool,
    /// A policy whose name gave way: it needs the room of its disc.
    gone: bool,
    /// How many of its name fit along its ring up to each step round it.
    sum: Vec<f64>,
}

struct Area {
    policies: std::ops::Range<usize>,
    statistics: std::ops::Range<usize>,
    /// What its name needs of the rim.
    name: f64,
}

#[derive(GodotClass)]
#[class(init, base = RefCounted)]
struct RimFit {
    nodes: Vec<Node>,
    areas: Vec<Area>,
    /// The gap between two areas and the least between two policies, of the rim's length.
    #[var]
    gap: f64,
    #[var]
    disc: f64,
    /// An area holds its ends for this much of its statistics' need.
    #[var]
    stat_share: f64,
    /// The room a disc without a name takes, in pixels.
    #[var]
    bare: f64,
}

#[godot_api]
impl RimFit {
    /// An area whose policies and statistics are the last nodes added.
    #[func]
    fn area(&mut self, policies: i64, statistics: i64, name: f64) {
        let end = self.nodes.len();
        let from = end - (policies + statistics) as usize;
        let split = from + policies as usize;
        self.areas.push(Area { policies: from..split, statistics: split..end, name });
    }

    /// A node whose name needs `across` pixels where its ring runs across and `stack` where it runs
    /// down; `steps`: how far each step round the ring goes. One without a name (`gone`) takes the
    /// room of its disc, and never more than its name would.
    #[func]
    fn node(&mut self, policy: bool, gone: bool, across: f64, stack: f64, steps: PackedVector2Array) {
        self.nodes.push(Node { policy, gone, sum: fits(gone, across, stack, steps.as_slice(), self.bare) });
    }

    /// The same for node `i`, whose name now gives way or needs more.
    #[func]
    fn change(&mut self, i: i64, policy: bool, gone: bool, across: f64, stack: f64, steps: PackedVector2Array) {
        self.nodes[i as usize] = Node { policy, gone, sum: fits(gone, across, stack, steps.as_slice(), self.bare) };
    }

    /// How much of its name's need each named policy can have on this rim (1: all of it), taken over
    /// the whole rim.
    #[func]
    fn share(&self) -> f64 {
        let (mut need, mut discs) = (0.0, 0.0);
        for node in self.nodes.iter().filter(|n| n.policy) {
            *(if node.gone { &mut discs } else { &mut need }) += 1.0 / node.all();
        }
        (1.0 - discs - self.areas.len() as f64 * self.gap) / f64::max(need, 1e-9)
    }

    /// The end of a row of nodes from `f`, each with `room` of its need (1: its name fits). Where all
    /// stand in one row (`rows` 2) each takes twice that.
    #[func]
    fn row_end(&self, keys: PackedInt32Array, f: f64, room: f64, rows: f64) -> f64 {
        keys.as_slice().iter().fold(f, |f, &i| self.on(i as usize, f, room, rows))
    }

    /// Where each node of a row from `from` to `to` stands: in the middle of its share.
    #[func]
    fn row_places(&self, keys: PackedInt32Array, from: f64, to: f64, room: f64) -> PackedFloat64Array {
        let mut f = from;
        let mut out: Vec<f64> = Vec::with_capacity(keys.len());
        for &i in keys.as_slice() {
            let next = self.on(i as usize, f, room, 1.0);
            out.push((f + next) / 2.0);
            f = next;
        }
        let spare = to - f; // where the area holds more than these need
        let count = out.len() as f64;
        for (i, at) in out.iter_mut().enumerate() {
            *at += spare * (i as f64 + 0.5) / count;
        }
        out.into_iter().collect()
    }

    /// Each area's beginning and end round a rim that begins at `start`, with `room` for each node.
    #[func]
    fn ends(&self, start: f64, room: f64) -> PackedFloat64Array {
        self.area_ends(start, room).into_iter().flat_map(|(from, to)| [from, to]).collect()
    }

    /// The most room each node can have on a rim that begins at `start`.
    #[func]
    fn room(&self, start: f64) -> f64 {
        let (mut low, mut high) = (0.05, 3.0);
        for _ in 0..9 {
            let room = (low + high) / 2.0;
            let end = self.area_ends(start, room).last().map_or(start, |e| e.1);
            if end + self.gap / 2.0 <= start + 1.0 {
                low = room;
            } else {
                high = room;
            }
        }
        low
    }

    /// The statistics (`keys`, standing `at`) moved along their ring, each no further than it must,
    /// until none stands nearer the next than their names need, as far as the whole ring has the room.
    #[func]
    fn spread(&self, keys: PackedInt32Array, at: PackedFloat64Array) -> PackedFloat64Array {
        let keys = keys.as_slice();
        let mut at = at.to_vec();
        let count = keys.len();
        if count >= 2 {
            let all: f64 = keys.iter().map(|&i| 1.0 / self.nodes[i as usize].all()).sum();
            let want = f64::min(0.95 / all, 1.0);
            for _ in 0..30 {
                let mut moved = false;
                for k in 0..count {
                    let j = (k + 1) % count;
                    let next = at[j] + if j == 0 { 1.0 } else { 0.0 };
                    let half = |i: i32| self.on(i as usize, at[k], want / 2.0, 1.0) - at[k];
                    let short = half(keys[k]) + half(keys[j]) - (next - at[k]);
                    if short > 0.0005 {
                        at[k] -= short / 2.0;
                        at[j] += short / 2.0;
                        moved = true;
                    }
                }
                if !moved {
                    break;
                }
            }
        }
        at.into_iter().collect()
    }

    /// The first two discs that stand too close, or nothing: `at` their middles, `reach` and `r` how
    /// far each reaches with what is drawn round it and without, `apart` the least between two
    /// reaches and between two discs.
    #[func]
    fn close(
        at: PackedVector2Array,
        reach: PackedFloat64Array,
        r: PackedFloat64Array,
        apart: Vector2,
    ) -> PackedInt32Array {
        let (at, reach, r) = (at.as_slice(), reach.as_slice(), r.as_slice());
        for i in 0..at.len() {
            for j in i + 1..at.len() {
                let d = f64::from(at[i].distance_to(at[j]));
                if d < reach[i] + reach[j] + f64::from(apart.x) || d < r[i] + r[j] + f64::from(apart.y) {
                    return PackedInt32Array::from([i as i32, j as i32]);
                }
            }
        }
        PackedInt32Array::new()
    }
}

fn fits(gone: bool, across: f64, stack: f64, steps: &[Vector2], bare: f64) -> Vec<f64> {
    let mut sum = Vec::with_capacity(steps.len() + 1);
    let mut total = 0.0;
    sum.push(total);
    for step in steps {
        let part = f64::max(f64::from(step.y) / stack, f64::from(step.x) / across);
        total += if gone { f64::max(part, f64::from(step.length()) / bare) } else { part };
        sum.push(total);
    }
    sum
}

impl Node {
    /// How many of its name fit round the whole ring.
    fn all(&self) -> f64 {
        self.sum[self.sum.len() - 1]
    }
}

impl RimFit {
    /// The end along the ring of a node's place from `f` on, with `room` of its name's need, and
    /// never less than two discs side by side.
    fn on(&self, i: usize, f: f64, room: f64, rows: f64) -> f64 {
        let node = &self.nodes[i];
        // A disc has its own room and leaves the rest to the names.
        let room = if node.gone { room.min(1.0) } else { room } * rows;
        let (sum, all) = (&node.sum, node.all());
        let steps = sum.len() - 1;
        let mut whole = f.floor();
        let x = (f - whole) * steps as f64;
        let i = (x as usize).min(steps - 1);
        let mut many = sum[i] + (sum[i + 1] - sum[i]) * (x - i as f64) + room;
        while many >= all {
            many -= all;
            whole += 1.0;
        }
        let i = sum.partition_point(|s| *s < many).clamp(1, steps);
        let within = (many - sum[i - 1]) / f64::max(sum[i] - sum[i - 1], 1e-12);
        let end = whole + ((i - 1) as f64 + within) / steps as f64;
        if node.policy { end.max(f + rows * self.disc) } else { end }
    }

    fn area_ends(&self, start: f64, room: f64) -> Vec<(f64, f64)> {
        let mut f = start;
        let row = |keys: &std::ops::Range<usize>, from: f64, room: f64| {
            keys.clone().fold(from, |f, i| self.on(i, f, room, 1.0))
        };
        self.areas
            .iter()
            .map(|a| {
                let from = f + self.gap / 2.0;
                let to = row(&a.policies, from, room).max(row(&a.statistics, from, room * self.stat_share));
                let to = to.max(from + a.name);
                f = to + self.gap / 2.0;
                (from, to)
            })
            .collect()
    }
}
