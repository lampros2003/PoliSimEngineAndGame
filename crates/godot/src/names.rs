//! Stage S50.1: the placing of the names on the board (stage S19: `client/scripts/web.gd`,
//! `_place_labels`). It was written in GDScript, where a crowded board took some 100 ms each
//! time its names were placed, a hundred times what it takes here, and a layout places them
//! some tens of times.
//!
//! The nodes are held as plain arrays of numbers, each node's neighbours nearest first.

use std::sync::OnceLock;

use godot::prelude::*;

/// What a place that is ruled out costs: the least bad is still found, and counted.
const HARD: f64 = 1000.0;
/// The ways round a node a name is tried.
const TURNS: i32 = 16;
/// How far off its node a name is tried, in pixels at a unit scale of 1 (the first is the
/// node's own: against it); from the third on it is joined to its node by a leader.
const OFF: [f64; 7] = [0.0, 7.0, 13.0, 20.0, 28.0, 36.0, 44.0];
const LED_FROM: usize = 2;
/// What a place costs before anything is near it: by how far off its node it is ...
const OFF_COST: [f64; 7] = [0.0, 0.6, 8.0, 8.6, 9.4, 10.4, 11.6];
/// ... a quarter turn from where the name is looked for, and standing on two lines.
const TURN_COST: f64 = 1.0;
const TWO_LINE_COST: f64 = 0.3;
/// What stands near a place adds to its cost, though it does not rule it out: the name askew
/// of its node (neither over, under nor squarely beside it), another node close by, and
/// another node nearer the name's middle than its own; never more, together, than `SOFT_MOST`,
/// so that a clear place beside a node is always taken before one on a leader.
const SKEW_COST: f64 = 0.6;
const CROWD_COST: f64 = 1.5;
const MIDDLE_COST: f64 = 2.0;
const SOFT_MOST: f64 = 5.0;
/// While a neighbour's name is not yet set, the place it would take first (against its node,
/// where it is looked for, at its narrowest) is kept for it at this cost, so that the first
/// names set do not take the only room the next ones have.
const KEPT_COST: f64 = 2.5;
/// A name on a leader costs this much more outside the rim: its leader would cross the
/// area's arc.
const OUTSIDE_COST: f64 = 3.0;
/// The places tried, after which names without a clear place are left as they are.
const WORK_MOST: u64 = 60_000;
/// How many times over a name in the way makes room in its turn (`Names::make_room`).
const DEEPER: usize = 2;

/// The numbers `NamePlacer::place` takes for each node, and gives back.
const NODE_IN: usize = 15;
const NODE_OUT: usize = 13;
const BOARD_IN: usize = 9;

/// A place round a node: what it costs before anything is near it, how far off, how many turns
/// from where the name is looked for first, and which form of the name.
#[derive(Clone, Copy)]
struct Place {
    prior: f64,
    level: usize,
    turn: i32,
    form: usize,
}

/// Every place for a name of `forms` forms (1 or 2), cheapest first.
fn places(forms: usize) -> &'static [Place] {
    static ALL: [OnceLock<Vec<Place>>; 2] = [const { OnceLock::new() }; 2];
    ALL[forms - 1].get_or_init(|| {
        let mut all = Vec::new();
        for (level, off_cost) in OFF_COST.iter().enumerate() {
            for turn in -TURNS / 2 + 1..=TURNS / 2 {
                for form in 0..forms {
                    let turned = TURN_COST * f64::from(turn.abs()) / (f64::from(TURNS) / 4.0);
                    let prior = off_cost + turned + TWO_LINE_COST * form as f64;
                    all.push(Place { prior, level, turn, form });
                }
            }
        }
        all.sort_by(|a, b| a.prior.total_cmp(&b.prior));
        all
    })
}

#[derive(Clone, Copy, Default)]
struct Segment {
    x0: f64,
    y0: f64,
    x1: f64,
    y1: f64,
}

/// A box by its middle and its halves.
#[derive(Clone, Copy, Default)]
struct Bounds {
    x: f64,
    y: f64,
    a: f64,
    b: f64,
}

/// A node and what its name asks for.
#[derive(Default)]
struct Node {
    x: f64,
    y: f64,
    reach: f64,
    /// The gap between the node and a name against it.
    touch: f64,
    /// The turn its name is looked for first.
    prefer: i32,
    /// Half the width and height of its name on one line, and on two; none where it has no name
    /// to place and is only in the way.
    halves: Vec<(f64, f64)>,
    /// Where its name stood, to be kept there if that is still clear.
    held: Option<(f64, f64, Place)>,
    /// How far from the node a name beside it could reach.
    span_near: f64,
    /// The furthest its name has reached, in any place it has had.
    far_most: f64,
    /// The place kept for its name while it is not set.
    home: Bounds,
    /// The others near enough to matter, nearest first, and how far off each is; and of those,
    /// the ones with a name.
    near: Vec<(f64, usize)>,
    named: Vec<(f64, usize)>,
    /// The rim's letters its name could reach.
    letters: Vec<Bounds>,
    /// The places tried so far for its name, in the order of `places`.
    spots: Vec<Spot>,
}

/// Where a node's name is now.
#[derive(Clone, Copy, Default)]
struct Name {
    placed: bool,
    at: Bounds,
    form: usize,
    level: usize,
    cost: f64,
    /// What its place costs before anything near it.
    prior: f64,
    /// How far from its node it reaches.
    far: f64,
    /// Its leader, from the node's edge to the name.
    leader: Option<Segment>,
}

/// A place for the name of one node, and what it costs whatever the other names do: the nodes,
/// the rim's letters, the group ring and the board's edge never move while names are placed, so
/// this part is worked out once for each place (`Names::spots`).
#[derive(Clone, Copy)]
struct Spot {
    place: Place,
    at: Bounds,
    /// How far from its node's middle the name reaches.
    out: f64,
    leader: Option<Segment>,
    /// `HARD` or more: something that cannot move is in the way.
    fixed: f64,
    /// What stands near it, before the names not yet set are counted and `SOFT_MOST` holds it.
    crowd: f64,
}

struct Names {
    unit: f64,
    board: (f64, f64),
    /// The middle of the group ring (or the centre), and how far from it names keep.
    keep: (f64, f64),
    keep_r: f64,
    /// Half the width and the height of the rim's ring, about the same middle.
    rim: (f64, f64),
    nodes: Vec<Node>,
    names: Vec<Name>,
    frozen: Vec<bool>,
    turns: Vec<(f64, f64)>,
    turn_order: Vec<usize>,
    far_most: f64,
    reach_most: f64,
    /// How many places have been costed.
    tried: u64,
    // The distances the rule holds names to, in pixels (each a little more than the check asks).
    /// The furthest off its node a name stands without a leader.
    near_px: f64,
    /// How much further from a name every other node's edge is than its own ...
    lead: f64,
    /// ... and the same measured to the middles of the name's sides.
    lead_mid: f64,
    /// The least between a name and another node.
    clear: f64,
    /// Between two names on the same rows, and one over the other; and where one covers most of
    /// the other's width.
    side: f64,
    row: f64,
    stack: f64,
    /// Within this of too close, another node still crowds a name.
    soft: f64,
}

impl Names {
    fn new(board: &[f64], letters: &[f64], given: &[f64]) -> Names {
        let unit = board[0];
        let text_px = board[8];
        let mut names = Names {
            unit,
            board: (board[1], board[2]),
            keep: (board[3], board[4]),
            keep_r: board[5],
            rim: (board[6], board[7]),
            nodes: Vec::new(),
            names: Vec::new(),
            frozen: Vec::new(),
            turns: (0..TURNS)
                .map(|k| {
                    let angle = std::f64::consts::TAU * f64::from(k) / f64::from(TURNS);
                    (angle.cos(), angle.sin())
                })
                .collect(),
            turn_order: Vec::new(),
            far_most: 0.0,
            reach_most: 0.0,
            tried: 0,
            near_px: f64::max(6.0, 8.0 * unit),
            lead: f64::max(4.0, 4.0 * unit) + 0.5,
            lead_mid: f64::max(8.0, 8.0 * unit) + 0.5,
            clear: 3.5,
            side: f64::max(8.0, text_px * 2.0 / 3.0) + 0.5,
            row: 2.5,
            stack: f64::max(6.0, text_px * 0.5) + 0.5,
            soft: 16.0 * unit,
        };
        for n in given.chunks(NODE_IN).filter(|n| n.len() == NODE_IN) {
            let forms = (n[5] as usize).min(2);
            let halves: Vec<(f64, f64)> = [(n[6], n[7]), (n[8], n[9])][..forms].to_vec();
            let (level, form) = (n[13] as usize, n[14] as usize);
            let held = (n[10].is_finite() && form < forms && level < OFF.len()).then_some((
                n[10],
                n[11],
                Place { prior: n[12], level, turn: 0, form },
            ));
            names.nodes.push(Node {
                x: n[0],
                y: n[1],
                reach: n[2],
                touch: n[3],
                prefer: n[4] as i32,
                halves,
                held,
                ..Node::default()
            });
        }
        names.names = vec![Name::default(); names.nodes.len()];
        names.frozen = vec![false; names.nodes.len()];
        names.survey(letters);
        names
    }

    /// What each node has near it, the place kept for its name, and the order the names are
    /// placed in: the most hemmed in first (those with room adapt to them).
    fn survey(&mut self, letters: &[f64]) {
        let mut spans = Vec::new();
        for i in 0..self.nodes.len() {
            let node = &self.nodes[i];
            let most = node.halves.iter().map(|h| h.0 + h.1).fold(0.0, f64::max);
            spans.push(node.reach + OFF[OFF.len() - 1] * self.unit + 2.0 * most);
            let span_near = node.reach + OFF[LED_FROM - 1] * self.unit + 2.0 * most;
            self.reach_most = self.reach_most.max(node.reach);
            let mut home = Bounds::default();
            if let Some(&(a, b)) = node.halves.last() {
                let (dx, dy) = self.beside(node.prefer, a, b, node.reach + node.touch);
                home = Bounds { x: node.x + dx, y: node.y + dy, a, b };
                self.far_most = self.far_most.max(length(dx, dy) + length(a, b));
            }
            let node = &mut self.nodes[i];
            node.span_near = span_near;
            node.home = home;
        }
        let mut room = Vec::new();
        for i in 0..self.nodes.len() {
            if self.nodes[i].halves.is_empty() {
                continue;
            }
            let (x, y, reach) = (self.nodes[i].x, self.nodes[i].y, self.nodes[i].reach);
            let mut near = Vec::new();
            for (j, other) in self.nodes.iter().enumerate() {
                let d = length(x - other.x, y - other.y);
                if j != i && d < spans[i] + spans[j] + self.side {
                    near.push((d, j));
                }
            }
            near.sort_by(|p, q| p.0.total_cmp(&q.0).then(p.1.cmp(&q.1)));
            room.push((near.first().map_or(1e9, |n| n.0 - reach - self.nodes[n.1].reach), i));
            self.nodes[i].named = near.iter().filter(|n| !self.nodes[n.1].halves.is_empty()).copied().collect();
            self.nodes[i].near = near;
            self.nodes[i].letters = letters
                .chunks(4)
                .filter(|r| r.len() == 4)
                .map(|r| Bounds { x: r[0] + r[2] / 2.0, y: r[1] + r[3] / 2.0, a: r[2] / 2.0, b: r[3] / 2.0 })
                .filter(|r| (r.x - x).abs() < r.a + spans[i] && (r.y - y).abs() < r.b + spans[i])
                .collect();
        }
        room.sort_by(|p, q| p.0.total_cmp(&q.0).then(p.1.cmp(&q.1)));
        self.turn_order = room.into_iter().map(|r| r.1).collect();
    }

    fn off(&self, i: usize, level: usize) -> f64 {
        if level == 0 { self.nodes[i].touch } else { OFF[level] * self.unit }
    }

    /// The `k`th place for the name of node `i`, cheapest first.
    fn spot(&mut self, i: usize, k: usize) -> Option<&Spot> {
        if k == self.nodes[i].spots.len() {
            self.add_spot(i, k)?;
        }
        self.nodes[i].spots.get(k)
    }

    /// Works out the next of them; nothing where there is none.
    fn add_spot(&mut self, i: usize, k: usize) -> Option<()> {
        let node = &self.nodes[i];
        let p = places(node.halves.len()).get(k)?;
        let (a, b) = node.halves[p.form];
        let turn = (node.prefer + p.turn).rem_euclid(TURNS);
        let (dx, dy) = self.beside(turn, a, b, node.reach + self.off(i, p.level));
        let spot = self.look(i, p, dx, dy);
        self.nodes[i].spots.push(spot);
        Some(())
    }

    fn place(&mut self) {
        let count = self.nodes.len();
        let mut moved = vec![true; count];
        // Stage S20: the names held where they stood: each stays (frozen) where it is still clear
        // of everything round it, the new names and those that must move being placed round them.
        let mut held = Vec::new();
        for i in 0..count {
            if let Some((dx, dy, p)) = self.nodes[i].held {
                let found = self.look(i, &p, dx, dy);
                self.put(i, &found, p.prior);
                held.push((i, found));
            }
        }
        for (i, found) in held {
            self.names[i].placed = false;
            let cost = self.cost(i, &found, f64::INFINITY);
            self.tried += 1;
            if cost < HARD {
                self.names[i].placed = true;
                self.names[i].cost = cost;
                self.frozen[i] = true;
                moved[i] = false;
            }
        }
        // Every name in turn, then again while its neighbours' move.
        self.settle(moved, 6);
        // A name still without a clear place takes one from the names in its way, where they
        // can find another; then a name on a leader takes a place beside its node the same way,
        // where those in its way find places beside theirs. What moved lets its neighbours
        // settle once more.
        let mut moved = vec![false; count];
        let mut any = false;
        for ceiling in [HARD, OFF_COST[LED_FROM]] {
            for i in self.turn_order.clone() {
                if self.names[i].cost >= ceiling && self.tried < WORK_MOST && !self.frozen[i] {
                    let before = self.names.clone();
                    if self.make_room(i, ceiling, if ceiling >= HARD { DEEPER } else { 0 }, &mut Vec::new()) {
                        any = true;
                        for j in 0..count {
                            let (now, was) = (self.names[j].at, before[j].at);
                            moved[j] |= now.x != was.x || now.y != was.y;
                        }
                    }
                }
            }
        }
        if any {
            self.settle(moved, 3);
        }
    }

    /// Every name not yet set, or whose neighbours moved, is placed (again), the most hemmed in
    /// first, until none moves or `sweeps` are done.
    fn settle(&mut self, mut moved: Vec<bool>, sweeps: usize) {
        for _ in 0..sweeps {
            let mut now = vec![false; self.nodes.len()];
            let mut any = false;
            for i in self.turn_order.clone() {
                if self.frozen[i] {
                    continue; // stage S20: held where it stood
                }
                // Again only where a name that moved could have stood, or stands, in its way.
                let node = &self.nodes[i];
                let mine = node.span_near.max(self.names[i].far) + self.side;
                let again = !self.names[i].placed
                    || node
                        .named
                        .iter()
                        .take_while(|n| n.0 <= mine + self.far_most)
                        .any(|&(d, j)| (moved[j] || now[j]) && d <= mine + self.nodes[j].far_most);
                if again
                    && (!self.names[i].placed || self.tried < WORK_MOST)
                    && self.place_one(i, f64::INFINITY) == Some(true)
                {
                    now[i] = true;
                    any = true;
                }
            }
            moved = now;
            if !any {
                break;
            }
        }
    }

    /// For a name whose place costs `ceiling` or more (it has no clear place; or, it is on a
    /// leader): the cheapest place under that which only other names rule out, kept if each of
    /// those (three at most) then finds a place under `ceiling` of its own, and the names
    /// together are the better for it. True when it did.
    /// Stage S50.1: a name in the way that finds no such place may make room for itself the same
    /// way, `deeper` times over, but not in the place of one it makes room for (`fixed`).
    fn make_room(&mut self, i: usize, ceiling: f64, deeper: usize, fixed: &mut Vec<usize>) -> bool {
        let mut tries = 0;
        let was = self.total();
        for k in 0.. {
            let Some(found) = self.spot(i, k) else { break };
            let (prior, fixed_there) = (found.place.prior, found.fixed >= HARD);
            if prior >= ceiling || self.tried >= WORK_MOST {
                break;
            }
            self.tried += 1;
            if fixed_there {
                continue;
            }
            let found = self.nodes[i].spots[k];
            let in_way = self.in_way(i, &found);
            if in_way.len() > 3 || in_way.iter().any(|j| fixed.contains(j)) {
                continue;
            }
            // Stage S20: a name held where it stood moves only to give another a clear place.
            if ceiling < HARD && in_way.iter().any(|&j| self.frozen[j]) {
                continue;
            }
            tries += 1;
            let kept = self.names.clone();
            self.put(i, &found, found.place.prior);
            fixed.push(i);
            let fits = in_way.iter().all(|&j| {
                self.place_one(j, ceiling).is_some() || (deeper > 0 && self.make_room(j, ceiling, deeper - 1, fixed))
            });
            fixed.pop();
            if fits {
                let cost = self.cost(i, &found, f64::INFINITY);
                self.tried += 1;
                self.names[i].cost = cost;
                // One making room for another need not be the better for it itself.
                if cost < ceiling && (!fixed.is_empty() || self.total() < was) {
                    for &j in &in_way {
                        self.frozen[j] = false;
                    }
                    return true;
                }
            }
            self.names = kept;
            if tries >= if fixed.is_empty() { 8 } else { 4 } {
                break;
            }
        }
        false
    }

    /// What all the names' places cost together.
    fn total(&self) -> f64 {
        self.names.iter().map(|n| n.cost).sum()
    }

    /// Sets a name at a place.
    fn put(&mut self, i: usize, found: &Spot, cost: f64) {
        let (p, far) = (found.place, found.out);
        self.nodes[i].far_most = self.nodes[i].far_most.max(far);
        self.far_most = self.far_most.max(far);
        let (at, leader) = (found.at, found.leader);
        self.names[i] = Name { placed: true, at, form: p.form, level: p.level, cost, prior: p.prior, far, leader };
    }

    /// Finds the best place for a name among those of its neighbours that are set, costing less
    /// than `limit`: whether it moved, or nothing when there is no such place (it is left as it
    /// was).
    fn place_one(&mut self, i: usize, limit: f64) -> Option<bool> {
        let was = self.names[i];
        let mut best = limit;
        let mut best_place = None;
        for k in 0.. {
            let Some(found) = self.spot(i, k).filter(|s| s.place.prior < best) else { break };
            let mut cost = found.fixed;
            self.tried += 1;
            if cost < best {
                cost = self.cost(i, &self.nodes[i].spots[k], best);
            }
            if cost < best {
                best = cost;
                best_place = Some(k);
            }
        }
        let found = self.nodes[i].spots[best_place?];
        self.put(i, &found, best);
        let now = self.names[i].at;
        let same = |a: f64, b: f64| (a - b).abs() < 1e-3;
        Some(!(was.placed && same(now.x, was.at.x) && same(now.y, was.at.y) && same(now.a, was.at.a)))
    }

    /// Where the middle of a box of half-width `a` and half-height `b` stands, from a node's
    /// middle, when it lies `turn` round the node with its nearest point `d` from that middle:
    /// squarely over, under or beside the node where the turn allows, else corner to it.
    fn beside(&self, turn: i32, a: f64, b: f64, d: f64) -> (f64, f64) {
        let (c, s) = self.turns[turn as usize];
        let (ct, st) = (c.abs(), s.abs());
        let far_off = if st > 1e-6 && (d + b) / st * ct <= a {
            (d + b) / st
        } else if ct > 1e-6 && (d + a) / ct * st <= b {
            (d + a) / ct
        } else {
            let m = a * ct + b * st;
            m + (m * m - (a * a + b * b - d * d)).max(0.0).sqrt()
        };
        (c * far_off, s * far_off)
    }

    /// A leader's ends for a name of node `i`: from the node's edge to the nearest point of the
    /// name's box.
    fn leader(&self, i: usize, at: &Bounds) -> Segment {
        let node = &self.nodes[i];
        let qx = node.x.clamp(at.x - at.a, at.x + at.a);
        let qy = node.y.clamp(at.y - at.b, at.y + at.b);
        let d = length(qx - node.x, qy - node.y).max(1e-6);
        let reach = node.reach / d;
        Segment { x0: node.x + (qx - node.x) * reach, y0: node.y + (qy - node.y) * reach, x1: qx, y1: qy }
    }

    /// The place `p` for the name of node `i`, its middle (`dx`, `dy`) from the node's: where it
    /// stands, and what it costs before the other names are counted. A place ruled out costs
    /// `HARD` or more.
    fn look(&self, i: usize, p: &Place, dx: f64, dy: f64) -> Spot {
        let node = &self.nodes[i];
        let (a, b) = node.halves[p.form];
        let (px, py) = (node.x + dx, node.y + dy);
        let at = Bounds { x: px, y: py, a, b };
        let (off, led) = (self.off(i, p.level), p.level >= LED_FROM);
        let mut c = p.prior;
        // The board's edge, the group ring and the rim's letters.
        if px - a < 4.0 || py - b < 4.0 || px + a > self.board.0 - 4.0 || py + b > self.board.1 - 4.0 {
            c += 5.0 * HARD;
        }
        if self.keep_r > 0.0 {
            let kx = ((self.keep.0 - px).abs() - a).max(0.0);
            let ky = ((self.keep.1 - py).abs() - b).max(0.0);
            if kx * kx + ky * ky < self.keep_r * self.keep_r {
                c += 5.0 * HARD;
            }
        }
        let leader = led.then(|| self.leader(i, &at));
        if led && self.rim.0 > 0.0 {
            let (rx, ry) = ((px - self.keep.0) / self.rim.0, (py - self.keep.1) / self.rim.1);
            if rx * rx + ry * ry > 1.0 {
                c += OUTSIDE_COST;
            }
        }
        if node.letters.iter().any(|r| {
            ((px - r.x).abs() < a + r.a && (py - r.y).abs() < b + r.b) || leader.is_some_and(|l| meets(&l, r, 0.0))
        }) {
            c += 5.0 * HARD;
        }
        // How near its own node it reads: to the middles of its sides.
        let own_mid = length(dx, dy.abs() - b).min(length(dx.abs() - a, dy)) - node.reach;
        let at_length = length(dx, dy);
        let out = at_length + length(a, b);
        let node_cut = out + self.reach_most + self.soft + self.lead_mid + (off + a.max(b)).max(at_length);
        let own_middle = at_length - node.reach; // from its own node's edge to the name's middle
        let mut crowd = if led { 0.0 } else { SKEW_COST * dx.abs().min(dy.abs()) / self.soft };
        for &(_, j) in node.near.iter().take_while(|n| n.0 <= node_cut) {
            // The other node: not touched, and not as near the name as its own.
            let other = &self.nodes[j];
            let (dx, dy) = ((other.x - px).abs(), (other.y - py).abs());
            let (ex, ey) = (dx - a, dy - b);
            let g = length(ex.max(0.0), ey.max(0.0)) - other.reach;
            let mid = || length(dx, ey).min(length(ex, dy)) - other.reach;
            if g < self.clear {
                c += 3.0 * HARD + (self.clear - g) * 40.0;
            } else if led {
                if g < self.near_px + 1.0 {
                    c += HARD + (self.near_px + 1.0 - g) * 40.0;
                } else if mid() < self.near_px + self.lead {
                    c += HARD + (self.near_px + self.lead - mid()) * 40.0;
                }
            } else if g < off + self.lead {
                c += HARD + (off + self.lead - g) * 40.0;
            } else {
                let over = mid() - own_mid - self.lead_mid;
                if over < 0.0 {
                    c += HARD - over * 40.0;
                } else {
                    if over < self.soft {
                        crowd += CROWD_COST * (1.0 - over / self.soft);
                    }
                    let nearer = own_middle + self.lead_mid - (length(dx, dy) - other.reach);
                    if nearer > 0.0 {
                        crowd += MIDDLE_COST * (nearer / self.soft).min(1.0);
                    }
                }
            }
            if leader.is_some_and(|l| point_to_segment(other.x, other.y, &l) < other.reach + 3.0) {
                c += HARD;
            }
        }
        Spot { place: *p, at, out, leader, fixed: c, crowd }
    }

    /// What a place costs with the other names as they stand. Gives up once over `limit` (a
    /// better place is known).
    fn cost(&self, i: usize, found: &Spot, limit: f64) -> f64 {
        let (mut c, mut crowd) = (found.fixed, found.crowd);
        if c >= limit {
            return c;
        }
        let name_cut = found.out + self.far_most + self.side;
        for &(d, j) in self.nodes[i].named.iter().take_while(|n| n.0 <= name_cut) {
            let name = &self.names[j];
            if name.placed {
                if d <= found.out + name.far + self.side {
                    c += self.between(found, name);
                    if c >= limit {
                        return c;
                    }
                }
            } else if found.leader.is_none() {
                // A name not yet set: the place kept for it.
                let home = &self.nodes[j].home;
                let across = (home.x - found.at.x).abs() - (home.a + found.at.a);
                let down = (home.y - found.at.y).abs() - (home.b + found.at.b);
                if across < self.side && down < self.stack && (across < 0.0 || down < 0.0) {
                    crowd += KEPT_COST;
                }
            }
        }
        c + crowd.min(SOFT_MOST)
    }

    /// The names in the way of a place, the first four at most.
    fn in_way(&self, i: usize, found: &Spot) -> Vec<usize> {
        let near = self.nodes[i].named.iter().take_while(|n| n.0 <= found.out + self.far_most + self.side);
        near.filter(|&&(d, j)| {
            let name = &self.names[j];
            name.placed && d <= found.out + name.far + self.side && self.between(found, name) >= HARD
        })
        .map(|n| n.1)
        .take(4)
        .collect()
    }

    /// What another name set near it adds to a place's cost: nothing where the two stand clear of
    /// each other and are not stacked, else `HARD` or more.
    fn between(&self, found: &Spot, name: &Name) -> f64 {
        let mut c = 0.0;
        let across = (name.at.x - found.at.x).abs() - (name.at.a + found.at.a);
        let down = (name.at.y - found.at.y).abs() - (name.at.b + found.at.b);
        if across < self.side && down < self.stack {
            if across < 0.0 && down < 0.0 {
                c += 3.0 * HARD + (-across).min(-down) * 40.0;
            } else if down < 0.0 {
                c += HARD + (self.side - across) * 40.0;
            } else if across < 0.0 {
                let need = if -across > name.at.a.min(found.at.a) { self.stack } else { self.row };
                if down < need {
                    c += HARD + (need - down) * 40.0;
                }
            } else if across.max(down) < 3.0 {
                c += HARD;
            }
        }
        if found.leader.is_some_and(|l| meets(&l, &name.at, 2.0)) {
            c += HARD;
        }
        if let Some(theirs) = &name.leader {
            if meets(theirs, &found.at, 2.0) {
                c += HARD;
            }
            if found.leader.is_some_and(|l| cross(&l, theirs)) {
                c += HARD;
            }
        }
        c
    }
}

/// The length of a step across and down. (`hypot` gives the same to the last digit or so, at some
/// ten times the cost, and this is most of the work.)
fn length(x: f64, y: f64) -> f64 {
    (x * x + y * y).sqrt()
}

fn point_to_segment(px: f64, py: f64, l: &Segment) -> f64 {
    let (dx, dy) = (l.x1 - l.x0, l.y1 - l.y0);
    let t = (((px - l.x0) * dx + (py - l.y0) * dy) / (dx * dx + dy * dy).max(1e-9)).clamp(0.0, 1.0);
    length(l.x0 + dx * t - px, l.y0 + dy * t - py)
}

/// Whether a segment passes through a box, `grow` larger each way.
fn meets(l: &Segment, r: &Bounds, grow: f64) -> bool {
    let (a, b) = (r.a + grow, r.b + grow);
    let (dx, dy) = (l.x1 - l.x0, l.y1 - l.y0);
    let (mut t0, mut t1) = (0.0_f64, 1.0_f64);
    for (p, q) in [(-dx, l.x0 - (r.x - a)), (dx, r.x + a - l.x0), (-dy, l.y0 - (r.y - b)), (dy, r.y + b - l.y0)] {
        if p.abs() < 1e-9 {
            if q < 0.0 {
                return false;
            }
        } else {
            let t = q / p;
            if p < 0.0 {
                if t > t1 {
                    return false;
                }
                t0 = t0.max(t);
            } else {
                if t < t0 {
                    return false;
                }
                t1 = t1.min(t);
            }
        }
    }
    t0 <= t1
}

/// Whether two segments cross.
fn cross(l: &Segment, m: &Segment) -> bool {
    let side = |s: &Segment, x: f64, y: f64| (s.x1 - s.x0) * (y - s.y0) - (s.y1 - s.y0) * (x - s.x0);
    side(l, m.x0, m.y0) * side(l, m.x1, m.y1) <= 0.0 && side(m, l.x0, l.y0) * side(m, l.x1, l.y1) <= 0.0
}

/// Stage S50.1: places the names of the board (`class Names` in `client/scripts/web.gd`).
#[derive(GodotClass)]
#[class(init, base = RefCounted)]
struct NamePlacer {}

#[godot_api]
impl NamePlacer {
    /// `board`: the unit scale, the board's width and height, the middle names keep clear of and
    /// how far, half the width and height of the rim, the largest text. `letters`: a left, top,
    /// width and height for each of the rim's letters. `nodes`, for each node: x, y, its reach,
    /// the gap to a name against it, the turn its name is looked for first, how many forms the
    /// name has, half the width and height of each of two forms, and where the name stood if it
    /// is to be held there (its middle from the node's, else infinity; what the place cost, its
    /// level and form).
    /// Given back: how many places were tried; then for each node its name's middle, half its
    /// width and height, form, level, cost, cost before anything near it, 1 with a leader or 0,
    /// and the leader's ends. Empty where the numbers do not fit together.
    #[func]
    fn place(board: PackedFloat64Array, letters: PackedFloat64Array, nodes: PackedFloat64Array) -> PackedFloat64Array {
        if board.len() != BOARD_IN || !letters.len().is_multiple_of(4) || !nodes.len().is_multiple_of(NODE_IN) {
            return PackedFloat64Array::new();
        }
        PackedFloat64Array::from(placed(board.as_slice(), letters.as_slice(), nodes.as_slice()))
    }

    /// Stage S55: the names that do not read as their own node's (`_name_faults` in
    /// `client/scripts/web.gd`, by the rule of `label_faults` in `client/tests/board_check.gd`).
    /// `shown`, for each node or name: its middle and reach (a reach under nought: no node, only a
    /// name), its name's left, top, width and height (no width: no name), its text's size, 1 with
    /// a leader or 0, and the leader's ends. Given back in twos: whose name is at fault, and what
    /// stands in its way (itself where nothing else does).
    #[func]
    fn faults(unit: f64, shown: PackedFloat64Array) -> PackedInt32Array {
        if !shown.len().is_multiple_of(SHOWN_IN) {
            return PackedInt32Array::new();
        }
        PackedInt32Array::from(faults(unit, shown.as_slice()))
    }

    /// Where disc `i` of those that stand at `at` steps to when it stands in the box `out` (which
    /// already has the disc's own `reach` round it): the nearest place along the box's foot or up
    /// its right side that is in the room `inside` and clear of the other discs, each with its reach
    /// in `reaches`. Where it stands when there is none.
    #[func]
    fn beside(
        i: i64,
        reach: f64,
        out: Rect2,
        inside: Rect2,
        at: PackedVector2Array,
        reaches: PackedFloat64Array,
    ) -> Vector2 {
        let (at, reaches, i) = (at.as_slice(), reaches.as_slice(), i as usize);
        let Some(&home) = at.get(i) else { return Vector2::ZERO };
        let (from, to) = (out.position, out.end());
        let along = |from: f32, to: f32, k: i32| {
            (f64::from(from) + (f64::from(to) - f64::from(from)) * (f64::from(k) / 100.0)) as f32
        };
        let foot = (0..100).map(|k| Vector2::new(along(from.x, to.x, k), to.y));
        let side = (0..100).map(|k| Vector2::new(to.x, along(to.y, from.y, k)));
        let mut spots: Vec<(f32, Vector2)> =
            foot.chain(side).filter(|p| inside.contains_point(*p)).map(|p| (p.distance_to(home), p)).collect();
        spots.sort_by(|a, b| a.0.total_cmp(&b.0));
        let clear = |p: Vector2| {
            let near = |(k, (&q, &r)): (usize, (&Vector2, &f64))| k != i && f64::from(p.distance_to(q)) <= reach + r;
            !at.iter().zip(reaches).enumerate().any(near)
        };
        spots.into_iter().map(|(_, p)| p).find(|&p| clear(p)).unwrap_or(home)
    }
}

const SHOWN_IN: usize = 13;

/// A name shown, for `faults`.
struct Shown {
    x: f64,
    y: f64,
    reach: f64,
    at: Bounds,
    px: f64,
    leader: Option<Segment>,
}

impl Shown {
    fn named(&self) -> bool {
        self.at.a > 0.0
    }

    /// The gap from the name to a circle, and from the middles of its sides.
    fn gaps(&self, x: f64, y: f64, reach: f64) -> (f64, f64) {
        let (dx, dy) = ((x - self.at.x).abs(), (y - self.at.y).abs());
        let (ex, ey) = (dx - self.at.a, dy - self.at.b);
        (length(ex.max(0.0), ey.max(0.0)) - reach, length(dx, ey).min(length(ex, dy)) - reach)
    }
}

fn faults(unit: f64, given: &[f64]) -> Vec<i32> {
    let near = f64::max(6.0, 8.0 * unit);
    let lead = f64::max(4.0, 4.0 * unit);
    let all: Vec<Shown> = given
        .chunks(SHOWN_IN)
        .filter(|n| n.len() == SHOWN_IN)
        .map(|n| Shown {
            x: n[0],
            y: n[1],
            reach: n[2],
            at: Bounds { x: n[3] + n[5] / 2.0, y: n[4] + n[6] / 2.0, a: n[5] / 2.0, b: n[6] / 2.0 },
            px: n[7],
            leader: (n[8] > 0.0).then_some(Segment { x0: n[9], y0: n[10], x1: n[11], y1: n[12] }),
        })
        .collect();
    let mut out = Vec::new();
    let mut blame = |i: usize, j: usize| out.extend([i as i32, j as i32]);
    for (i, n) in all.iter().enumerate().filter(|(_, n)| n.named()) {
        if n.reach >= 0.0 {
            let (own, own_side) = n.gaps(n.x, n.y, n.reach);
            let long = |l: &Segment| length(l.x1 - l.x0, l.y1 - l.y0) > 48.0 * unit;
            if own < 1.0 || n.leader.as_ref().map_or(own > near, long) {
                blame(i, i);
            }
            for (j, m) in all.iter().enumerate().filter(|(j, m)| *j != i && m.reach >= 0.0) {
                let (gap, side) = n.gaps(m.x, m.y, m.reach);
                let wrong = match &n.leader {
                    Some(l) => gap < near || side < near + lead || point_to_segment(m.x, m.y, l) < m.reach + 2.0,
                    None => gap < own + lead || side < own_side + 2.0 * lead,
                };
                if gap < 3.0 || wrong {
                    blame(i, j);
                }
            }
            if let Some(l) = &n.leader {
                for (j, m) in all.iter().enumerate().filter(|(j, m)| *j != i && m.named()) {
                    if meets(l, &m.at, 1.0) {
                        blame(i, j);
                    }
                }
            }
        }
        for (j, m) in all.iter().enumerate().skip(i + 1).filter(|(_, m)| m.named()) {
            let px = n.px.max(m.px);
            let across = (n.at.x - m.at.x).abs() - (n.at.a + m.at.a);
            let down = (n.at.y - m.at.y).abs() - (n.at.b + m.at.b);
            let stacked = -across > n.at.a.min(m.at.a) && down < f64::max(6.0, px * 0.5);
            let wrong = if down < 0.0 {
                across < f64::max(8.0, px * 2.0 / 3.0)
            } else if across < 0.0 {
                down < 2.0 || stacked
            } else {
                across.max(down) < 2.0
            };
            if wrong {
                blame(i, j);
                blame(j, i);
            }
        }
    }
    out
}

fn placed(board: &[f64], letters: &[f64], nodes: &[f64]) -> Vec<f64> {
    let mut names = Names::new(board, letters, nodes);
    names.place();
    let mut out = Vec::with_capacity(1 + names.names.len() * NODE_OUT);
    out.push(names.tried as f64);
    for n in &names.names {
        let l = n.leader.unwrap_or_default();
        out.extend([n.at.x, n.at.y, n.at.a, n.at.b, n.form as f64, n.level as f64, n.cost, n.prior]);
        out.extend([f64::from(u8::from(n.leader.is_some())), l.x0, l.y0, l.x1, l.y1]);
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    const BOARD: [f64; BOARD_IN] = [1.0, 800.0, 600.0, 400.0, 300.0, 50.0, 0.0, 0.0, 13.0];

    fn node(x: f64, y: f64, forms: f64) -> [f64; NODE_IN] {
        [x, y, 12.0, 4.0, 0.0, forms, 40.0, 7.0, 25.0, 14.0, f64::INFINITY, 0.0, 0.0, 0.0, 0.0]
    }

    #[test]
    fn a_name_alone_stands_against_its_node() {
        let out = placed(&BOARD, &[], &node(200.0, 100.0, 2.0));
        assert_eq!(out.len(), 1 + NODE_OUT);
        assert!((out[1] - 256.0).abs() < 1e-6 && (out[2] - 100.0).abs() < 1e-6, "{out:?}");
        assert_eq!(out[9], 0.0, "no leader");
    }

    #[test]
    fn names_of_near_nodes_do_not_overlap() {
        let nodes: Vec<f64> = (0..5).flat_map(|i| node(150.0 + 45.0 * f64::from(i), 100.0, 2.0)).collect();
        let out = placed(&BOARD, &[], &nodes);
        let names: Vec<&[f64]> = out[1..].chunks(NODE_OUT).filter(|n| n.len() == NODE_OUT).collect();
        for (i, p) in names.iter().enumerate() {
            assert!(p[6] < HARD, "name {i} has a clear place: {p:?}");
            for q in &names[i + 1..] {
                assert!((p[0] - q[0]).abs() >= p[2] + q[2] || (p[1] - q[1]).abs() >= p[3] + q[3], "{p:?} {q:?}");
            }
        }
    }

    #[test]
    fn a_held_name_stays_and_a_node_without_a_name_has_none() {
        let mut first = node(200.0, 100.0, 1.0);
        first[10..15].copy_from_slice(&[0.0, 23.0, 1.0, 0.0, 0.0]);
        let nodes = [first, node(500.0, 100.0, 0.0)].concat();
        let out = placed(&BOARD, &[], &nodes);
        assert_eq!((out[1], out[2]), (200.0, 123.0));
        assert_eq!(out[1 + NODE_OUT + 2], 0.0);
    }

    #[test]
    fn a_name_at_fault_is_found_with_what_stands_in_its_way() {
        // Two nodes, each with its name under it; the names clear, then side by side too near.
        let shown = |x: f64| [x, 100.0, 12.0, x - 30.0, 114.0, 60.0, 14.0, 12.0, 0.0, 0.0, 0.0, 0.0, 0.0];
        assert!(faults(1.0, &[shown(100.0), shown(180.0)].concat()).is_empty());
        assert_eq!(faults(1.0, &[shown(100.0), shown(165.0)].concat()), [0, 1, 1, 0]);
        // A name on its own node; and one far off it with no leader.
        let mut near = shown(100.0);
        near[4] = 105.0;
        assert_eq!(faults(1.0, &near), [0, 0]);
        near[4] = 130.0;
        assert_eq!(faults(1.0, &near), [0, 0]);
    }

    #[test]
    fn segments_that_cross() {
        let l = Segment { x0: 0.0, y0: 0.0, x1: 10.0, y1: 10.0 };
        assert!(cross(&l, &Segment { x0: 0.0, y0: 10.0, x1: 10.0, y1: 0.0 }));
        assert!(!cross(&l, &Segment { x0: 20.0, y0: 0.0, x1: 20.0, y1: 10.0 }));
        assert!(meets(&l, &Bounds { x: 5.0, y: 5.0, a: 1.0, b: 1.0 }, 0.0));
        assert!(!meets(&l, &Bounds { x: 9.0, y: 1.0, a: 1.0, b: 1.0 }, 0.0));
    }
}
