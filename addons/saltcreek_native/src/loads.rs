//! `LoadCore`: the structure's load solver (#2324): how a building's weight comes down through its
//! members, and how hard each is working. The top-down pass, the beam over its supports, the support
//! groups and the carried-over update are the load solver of Sean's Rust structure core
//! (Kokanee25/SaltCreekEngine, `simulation/src/western/load.rs` at 5fb49e97, written for him by
//! ChatGPT; CREDITS.md), brought in behind `StructuralAnalysis` (src/structures/structural_analysis.gd)
//! and held to the GDScript sums it replaced (#2330): every sum is done in their order, operation for
//! operation, so a load, a utilisation and a weakest point come out the same to the bit
//! (tests/test_native_loads.gd, against what the script gave; `tools/loads_sum.gd` prints every
//! building's). Where the core's own arithmetic differed from Western's in the last digits (it sums a
//! support's loads an edge at a time and a lone support's reaction apart from the beam's weight),
//! Western's is kept: reordering a sum here changes what breaks.
//!
//! What it holds is the analysis's tables and nothing more: each member's load,
//! utilisation, weakest point and mode by its number (its row in the SupportGraph), and what each was
//! handed from above, 24 bytes a load, a contributor's loads together and in the order they were
//! handed (so a member worked out again takes its own back off its supports and hands them on anew). No copy of the building: the supports and where a member
//! bears on them are read from the graph's own packed arrays (`set_graph`, `take_row`), and what
//! changes a member (its weight, its strengths, its weak point, what stands on it) is handed in a
//! member at a time by the script, on the main thread, for the members a run works out. A stone in a
//! masonry structure is a member like any other, with its beds and its mortar besides (`take_stone`).
//!
//! The pass itself touches no Godot object, so it runs on the plugin's own workers (`start`, then
//! `wait`; pool.rs) or on the caller (`advance`).

use crate::pool;
use crate::sync::lock;
use godot::prelude::*;
use std::collections::HashMap;
use std::hash::{BuildHasherDefault, Hasher};
use std::sync::{Arc, Condvar, Mutex};

/// The lists beside the packed one are found by their members' numbers: small integers, hashed by
/// a multiply (the default hasher was most of a lookup).
#[derive(Default)]
struct ByNumber(u64);

impl Hasher for ByNumber {
    fn finish(&self) -> u64 {
        self.0
    }
    fn write(&mut self, bytes: &[u8]) {
        for &b in bytes {
            self.0 = (self.0 << 8) | b as u64;
        }
    }
    fn write_u32(&mut self, n: u32) {
        self.0 = (n as u64).wrapping_mul(0x9E37_79B9_7F4A_7C15);
    }
}

type Lists = HashMap<u32, Vec<Load>, BuildHasherDefault<ByNumber>>;
type Recs = HashMap<u32, Rec, BuildHasherDefault<ByNumber>>;

/// Supports closer than this along a member count as one.
const SAME_SUPPORT: f64 = 0.03;
/// Bearing points closer than this (m) are one bearing (a post's top, a beam's width: the widest
/// timber a member rests across here is 0.16 m): one support for tipping (#1459).
const ONE_BEARING: f64 = 0.2;
/// The packed list is written again once more than one part in this many of it is dead.
const REPACK_PART: usize = 4;

/// StructuralAnalysis's modes (MODES).
const BENDING: u8 = 1;
const COMPRESSION: u8 = 2;
const BUCKLING: u8 = 3;
const JOINT: u8 = 4;
const BEARING: u8 = 5;
const BOND: u8 = 6;

/// A record's flags (StructuralAnalysis.F_*).
const F_GROUNDED: i64 = 1;
const F_UPRIGHT: i64 = 2;
const F_COMPRESSION: i64 = 4;
const F_BUCKLING: i64 = 8;
const F_BENDING: i64 = 16;
const F_WEAK: i64 = 32;

/// Godot's clampf, maxf, minf and absf (CLAMP, MAX, MIN, ABS), comparison for comparison.
fn clampf(v: f64, lo: f64, hi: f64) -> f64 {
    if v < lo { lo } else if v > hi { hi } else { v }
}
fn maxf(a: f64, b: f64) -> f64 {
    if a > b { a } else { b }
}
fn minf(a: f64, b: f64) -> f64 {
    if a < b { a } else { b }
}
fn absf(a: f64) -> f64 {
    a.abs()
}

extern "C" {
    /// The C library's `pow`, the one Godot's `pow()` calls: `x * x` isn't promised to round as it
    /// does, and the exponent is hidden from the compiler so it can't make it a multiply.
    fn pow(x: f64, y: f64) -> f64;
}

#[inline(never)]
fn pow2(x: f64) -> f64 {
    // SAFETY: a pure C function of two doubles.
    unsafe { pow(x, std::hint::black_box(2.0)) }
}

/// `(p - o).dot(a)` as Godot's Vector3 does it (32-bit, left to right), widened.
fn along(p: [f32; 3], o: [f32; 3], a: [f32; 3]) -> f64 {
    let d = [p[0] - o[0], p[1] - o[1], p[2] - o[2]];
    (d[0] * a[0] + d[1] * a[1] + d[2] * a[2]) as f64
}

/// One load handed down: who handed it (their number), where (structure space) and how much (N).
/// 24 bytes (`list` hands them out so: StructuralAnalysis.received_by).
#[repr(C)]
#[derive(Clone, Copy)]
struct Load {
    n: i32,
    at: [f32; 3],
    newtons: f64,
}

/// One of a member's supports: its number, where the member bears on it, and where that is along
/// the member (one place, or both ends of a long contact: `t1` NaN for one).
#[derive(Clone, Copy)]
struct Sup {
    n: u32,
    at: [f32; 3],
    t0: f64,
    t1: f64,
}

/// What a stone's check reads besides (LoadRecord, MasonryStructure.masonry_record).
struct Stone {
    /// Its bed on each of `Rec.sup`, from and to, along it from its middle.
    beds: Vec<[f32; 2]>,
    /// The share of its bed that must be borne.
    min_share: f64,
    /// Its bonded bed and head joints: the stone across each, and the moment it holds.
    bond: Vec<(u32, f64)>,
}

/// What the pass reads of a member (LoadRecord).
#[derive(Default)]
struct Rec {
    number: u32,
    flags: i64,
    weight: f64,
    extra_load: f64,
    c_capacity: f64,
    b_capacity: f64,
    weak_t: f64,
    length: f64,
    half: f64,
    origin: [f32; 3],
    axis: [f32; 3],
    extra_points: Vec<[f32; 2]>,
    sup: Vec<Sup>,
    partners: Vec<u32>,
    stone: Option<Box<Stone>>,
}

impl Rec {
    fn has(&self, f: i64) -> bool {
        self.flags & f != 0
    }

    /// LoadRecord.weakest.
    fn weakest(&self, default: f64) -> f64 {
        if self.has(F_WEAK) { self.weak_t } else { default }
    }
}

/// Supports at one place along a member: which of the live supports.
struct Group {
    t: f64,
    ids: Vec<u32>,
    /// (where each of `ids` bears, in their order: the first of that support among the member's)
    at: Vec<[f32; 3]>,
}

struct BeamOut {
    moment: f64,
    at: f64,
    uplift: f64,
}

/// A beam along t in [-length/2, length/2] with its
/// own weight `w` (N/m), point loads (t, N) and supports at `supports` (sorted). Spans between
/// supports are simply supported, overhangs cantilevers. `reactions` is filled, one a support.
fn beam(length: f64, w: f64, points: &[(f64, f64)], supports: &[f64], reactions: &mut Vec<f64>) -> BeamOut {
    let half = length * 0.5;
    let n = supports.len();
    reactions.clear();
    reactions.resize(n, 0.0);
    if n == 0 {
        return BeamOut { moment: 0.0, at: 0.0, uplift: 0.0 };
    }
    let mut total = w * length;
    for p in points {
        total += p.1;
    }
    let s0 = supports[0];
    let s1 = supports[n - 1];
    // Overhangs: everything beyond the end supports hangs off them as a cantilever.
    let mut left = w * pow2(s0 + half) * 0.5;
    let mut right = w * pow2(half - s1) * 0.5;
    for &(t, f) in points {
        if t < s0 {
            left += f * (s0 - t);
        } else if t > s1 {
            right += f * (t - s1);
        }
    }
    let mut worst = maxf(left, right);
    let mut at = if left >= right { s0 } else { s1 };
    if n == 1 {
        reactions[0] = total;
        return BeamOut { moment: worst, at, uplift: 0.0 };
    }
    // An overhang tips the member about its end support; what's on the span behind holds it down.
    let mut uplift = 0.0;
    for side in 0..2 {
        let pivot = if side == 0 { s0 } else { s1 };
        let mut back = pivot;
        for k in 1..n {
            let tk = if side == 0 { supports[k] } else { supports[n - 1 - k] };
            if absf(tk - pivot) > ONE_BEARING {
                back = tk;
                break;
            }
        }
        let l = absf(back - pivot);
        if l < 1e-6 {
            continue;
        }
        let over = if side == 0 { left } else { right };
        let mut counter = w * l * l * 0.5;
        for &(t, f) in points {
            if (side == 0 && t > pivot && t <= back) || (side == 1 && t < pivot && t >= back) {
                counter += f * absf(t - pivot);
            }
        }
        uplift = maxf(uplift, (over - counter) / l);
    }
    reactions[0] += w * (s0 + half);
    reactions[n - 1] += w * (half - s1);
    for &(t, f) in points {
        if t < s0 {
            reactions[0] += f;
        } else if t > s1 {
            reactions[n - 1] += f;
        }
    }
    // Spans between supports, each simply supported.
    for i in 0..n - 1 {
        let a = supports[i];
        let b = supports[i + 1];
        let l = b - a;
        // A point load belongs to the span it's in (the last span takes its end support too).
        let last = i == n - 2;
        if l < 1e-6 {
            for &(t, f) in points {
                if t >= a && (t < b || (last && t <= b)) {
                    reactions[i] += f;
                }
            }
            continue;
        }
        let mut m = w * l * l / 8.0;
        reactions[i] += w * l * 0.5;
        reactions[i + 1] += w * l * 0.5;
        for &(t, pn) in points {
            if t >= a && (t < b || (last && t <= b)) {
                m += pn * (t - a) * (b - t) / l;
                reactions[i] += pn * (b - t) / l;
                reactions[i + 1] += pn * (t - a) / l;
            }
        }
        if m > worst {
            worst = m;
            at = (a + b) * 0.5;
        }
    }
    BeamOut { moment: worst, at, uplift }
}

/// Everything the pass works on: plain numbers, so a worker can hold it.
#[derive(Default)]
struct Inner {
    joint_moment: f64,
    joint_uplift: f64,
    /// By number: NaN (mode 0) where a member has none.
    load: Vec<f64>,
    util: Vec<f64>,
    crit: Vec<f64>,
    mode: Vec<u8>,
    gone: Vec<bool>,
    ground: f64,
    /// From the top: every member worked out once, none with last time's loads to take back.
    fresh: bool,
    /// What each member was handed, one list a building: `packed[at[n] .. at[n] + cnt[n]]` is number
    /// n's (at -1: none there), and `side` holds the lists still being handed to and those an update
    /// has changed. A member's whole list is its packed part, then its part in `side`.
    packed: Vec<Load>,
    at: Vec<i32>,
    cnt: Vec<u32>,
    dead: usize,
    side: Lists,
    /// This run's records, top-down; taken as each is worked out, then kept by number (`kept`) for
    /// the next run that works the member out with nothing about it changed (`keep`), till they're
    /// let go.
    recs: Vec<Option<Rec>>,
    next: usize,
    kept: Recs,
    // Scratch, kept between members.
    loads: Vec<([f32; 3], f64)>,
    points: Vec<(f64, f64)>,
    live: Vec<usize>,
    groups: Vec<Group>,
    ts: Vec<f64>,
    reactions: Vec<f64>,
}

impl Inner {
    fn is_gone(&self, n: u32) -> bool {
        self.gone.get(n as usize).copied().unwrap_or(false)
    }

    /// The tables reach number `n`, empty.
    fn room(&mut self, n: usize) {
        if n < self.load.len() {
            return;
        }
        self.load.resize(n + 1, f64::NAN);
        self.util.resize(n + 1, f64::NAN);
        self.crit.resize(n + 1, f64::NAN);
        self.mode.resize(n + 1, 0);
        self.at.resize(n + 1, -1);
        self.cnt.resize(n + 1, 0);
        self.gone.resize(n + 1, false);
    }

    /// Number `n`'s whole list in `side`, to be read or changed.
    fn merge(&mut self, n: u32) {
        let i = n as usize;
        if i < self.at.len() && self.at[i] >= 0 {
            let from = self.at[i] as usize;
            let count = self.cnt[i] as usize;
            let mut list = self.packed[from..from + count].to_vec();
            self.dead += count;
            self.at[i] = -1;
            self.cnt[i] = 0;
            if let Some(since) = self.side.remove(&n) {
                list.extend(since);
            }
            self.side.insert(n, list);
        } else {
            self.side.entry(n).or_default();
        }
    }

    /// Number `n`'s list onto the end of the packed one.
    fn pack(&mut self, n: u32, list: &[Load]) {
        let i = n as usize;
        self.room(i);
        self.at[i] = self.packed.len() as i32;
        self.cnt[i] = list.len() as u32;
        self.packed.extend_from_slice(list);
    }

    /// The packed list written again without what's dead in it and with the lists updates changed.
    fn repack(&mut self) {
        let old = std::mem::take(&mut self.packed);
        self.packed = Vec::with_capacity(old.len() - self.dead.min(old.len()));
        self.dead = 0;
        for i in 0..self.at.len() {
            if self.at[i] >= 0 {
                let from = self.at[i] as usize;
                let count = self.cnt[i] as usize;
                self.at[i] = self.packed.len() as i32;
                self.packed.extend_from_slice(&old[from..from + count]);
            } else if let Some(list) = self.side.remove(&(i as u32)) {
                if !list.is_empty() {
                    self.at[i] = self.packed.len() as i32;
                    self.cnt[i] = list.len() as u32;
                    self.packed.extend_from_slice(&list);
                }
            }
        }
        self.trim();
    }

    fn trim(&mut self) {
        self.packed.shrink_to_fit();
        if self.side.is_empty() {
            self.side = Lists::default();
        } else {
            self.side.shrink_to_fit();
        }
    }

    /// Number `from` hands `newtons` down onto `onto` at `at`.
    fn deliver(&mut self, from: u32, onto: u32, at: [f32; 3], newtons: f64) {
        self.side.entry(onto).or_default().push(Load { n: from as i32, at, newtons });
    }

    /// Number `n`'s numbers out of the tables, and off the ground's load if it stands on it.
    fn forget(&mut self, n: usize, on_ground: bool) {
        if n >= self.load.len() {
            return;
        }
        if on_ground && !self.load[n].is_nan() {
            self.ground -= self.load[n];
        }
        self.load[n] = f64::NAN;
        self.util[n] = f64::NAN;
        self.crit[n] = f64::NAN;
        self.mode[n] = 0;
    }

    /// The next `count` members worked out, top-down.
    fn advance(&mut self, count: usize) {
        let to = (self.next + count).min(self.recs.len());
        for i in self.next..to {
            if let Some(rec) = self.recs[i].take() {
                self.work(&rec);
                self.kept.insert(rec.number, rec);
            }
        }
        self.next = to;
        if self.next >= self.recs.len() {
            if self.dead * REPACK_PART > self.packed.len() {
                self.repack();
            } else {
                self.trim();
            }
        }
    }

    fn work(&mut self, m: &Rec) {
        let number = m.number;
        let fresh = self.fresh;
        self.room(number as usize);
        // What it was handed from above (a gone member's last loads are still listed; they don't count).
        if !fresh {
            self.merge(number);
        }
        let mut loads = std::mem::take(&mut self.loads);
        loads.clear();
        let mut handed_none = false;
        if let Some(list) = self.side.get(&number) {
            handed_none = list.is_empty();
            for l in list {
                if !self.is_gone(l.n as u32) {
                    loads.push((l.at, l.newtons));
                }
            }
        }
        let mut total = m.weight + m.extra_load;
        for ep in &m.extra_points {
            total += ep[1] as f64;
        }
        for l in &loads {
            total += l.1;
        }
        self.load[number as usize] = total;
        if fresh {
            // All it will be handed: packed.
            if let Some(list) = self.side.remove(&number) {
                self.pack(number, &list);
            }
        } else if handed_none {
            self.side.remove(&number);
        }
        let mut live = std::mem::take(&mut self.live);
        live.clear();
        for (k, s) in m.sup.iter().enumerate() {
            if !self.is_gone(s.n) {
                live.push(k);
                // Last pass's loads from this member off the support, before this pass's go on.
                if !fresh {
                    self.merge(s.n);
                    if let Some(onto) = self.side.get_mut(&s.n) {
                        take_back(onto, number as i32);
                    }
                }
            }
        }
        if let Some(stone) = &m.stone {
            if m.has(F_GROUNDED) {
                self.ground += total;
            } else if !live.is_empty() {
                self.bed(m, stone, &loads, &live, total);
            }
        } else if m.has(F_GROUNDED) {
            self.ground += total;
            if m.has(F_COMPRESSION) && m.has(F_UPRIGHT) {
                self.check_compression(m, total);
            }
        } else if live.is_empty() {
            // (can't happen: it would be falling)
        } else if m.has(F_UPRIGHT) {
            if m.has(F_COMPRESSION) {
                self.check_compression(m, total);
            }
            let share = total / live.len() as f64;
            for &k in &live {
                self.deliver(number, m.sup[k].n, bears_at(m, m.sup[k].n), share);
            }
        } else {
            self.bend(m, &loads, &live);
        }
        self.loads = loads;
        self.live = live;
    }

    /// An upright member: crushing or buckling (its capacity and which governs came with its record).
    fn check_compression(&mut self, m: &Rec, force: f64) {
        let n = m.number as usize;
        self.util[n] = force / maxf(m.c_capacity, 1.0);
        self.mode[n] = if m.has(F_BUCKLING) { BUCKLING } else { COMPRESSION };
        self.crit[n] = m.weakest(0.0);
    }

    /// A masonry element (destruction-spec.md section 6; MasonryStructure): its load handed down to its
    /// supports by how much of its bed each carries, then checked.
    /// - S1 bearing: held if the standing supports carry at least `min_share` of its bed and the line of
    ///   its load (its own weight at its middle, and what rests on it where it rests) comes down inside
    ///   that bearing; utilisation = how far the line is from the bearing's middle / half its width.
    /// - S2 bond: else it hangs by its bonded bed and head joints if they hold the overturning moment
    ///   (its load x how far its line falls outside the bearing): utilisation = moment / what they hold.
    /// Never the timber checks (TimberTuning's `stone` bending would break stones the mortar holds).
    /// The arch rule (S3) is the masonry lab's step 3.
    fn bed(&mut self, m: &Rec, stone: &Stone, loads: &[([f32; 3], f64)], live: &[usize], total: f64) {
        let mut lo = f64::INFINITY;
        let mut hi = f64::NEG_INFINITY;
        let mut bearing = 0.0;
        let width = |b: [f32; 2]| maxf(b[1] as f64 - b[0] as f64, 0.0);
        for &k in live {
            let b = stone.beds[k];
            bearing += width(b);
            lo = minf(lo, b[0] as f64);
            hi = maxf(hi, b[1] as f64);
        }
        for &k in live {
            let share = if bearing > 1e-6 { width(stone.beds[k]) / bearing } else { 1.0 / live.len() as f64 };
            let onto = m.sup[k].n;
            self.deliver(m.number, onto, bears_at(m, onto), total * share);
        }
        let mut moment = 0.0; // about its middle, along it
        for l in loads {
            moment += along(l.0, m.origin, m.axis) * l.1;
        }
        for ep in &m.extra_points {
            moment += ep[0] as f64 * ep[1] as f64;
        }
        let line = moment / maxf(total, 1e-6);
        let share = bearing / maxf(2.0 * m.half, 1e-6);
        let outside = maxf(lo - line, line - hi);
        let n = m.number as usize;
        if share >= stone.min_share && outside <= 0.0 {
            self.util[n] = absf(line - (lo + hi) * 0.5) / maxf((hi - lo) * 0.5, 1e-6);
            self.mode[n] = BEARING;
            return;
        }
        let mut lever = maxf(outside, 0.0);
        if share < stone.min_share {
            lever = maxf(lever, (stone.min_share - share) * m.half);
        }
        let mut holds = 0.0;
        for &(across, moment) in &stone.bond {
            if !self.is_gone(across) {
                holds += moment;
            }
        }
        self.util[n] = total * lever / maxf(holds, 1e-6);
        self.mode[n] = BOND;
    }

    /// A lying member: loads along it, supports under it, bending over
    /// each span.
    fn bend(&mut self, m: &Rec, loads: &[([f32; 3], f64)], live: &[usize]) {
        let number = m.number;
        let length = m.length;
        let half = m.half;
        let w_self = m.weight / maxf(length, 0.01);
        let mut points = std::mem::take(&mut self.points);
        points.clear();
        for l in loads {
            points.push((clampf(along(l.0, m.origin, m.axis), -half, half), l.1));
        }
        if m.extra_load > 0.0 {
            points.push((0.0, m.extra_load));
        }
        for ep in &m.extra_points {
            points.push((clampf(ep[0] as f64, -half, half), ep[1] as f64));
        }
        // Supports grouped by where they are along the member, within SAME_SUPPORT of the
        // first in each group.
        let mut groups = std::mem::take(&mut self.groups);
        groups.clear();
        for &k in live {
            let s = &m.sup[k];
            let taps = if s.t1.is_nan() { 1 } else { 2 };
            for j in 0..taps {
                let t = if j == 0 { s.t0 } else { s.t1 };
                let mut placed = false;
                for g in groups.iter_mut() {
                    if absf(g.t - t) < SAME_SUPPORT {
                        if !g.ids.contains(&s.n) {
                            g.ids.push(s.n);
                            g.at.push(bears_at(m, s.n));
                        }
                        placed = true;
                        break;
                    }
                }
                if !placed {
                    groups.push(Group { t, ids: vec![s.n], at: vec![bears_at(m, s.n)] });
                }
            }
        }
        // (No two groups are at one place, so any sort gives the one order.)
        groups.sort_by(|a, b| a.t.total_cmp(&b.t));
        let mut ts = std::mem::take(&mut self.ts);
        ts.clear();
        for g in &groups {
            ts.push(g.t);
        }
        // A rafter meeting its partner at the ridge is held up there too (the pair is a truss); its
        // load still comes down at the wall.
        let virtual_top = m.partners.iter().any(|&p| !self.is_gone(p));
        if virtual_top {
            let top_t = if m.axis[1] as f64 >= 0.0 { half } else { -half };
            ts.push(top_t);
            ts.sort_by(|a, b| a.total_cmp(b));
        }
        let mut reactions = std::mem::take(&mut self.reactions);
        let result = beam(length, w_self, &points, &ts, &mut reactions);
        // Both in order along the member, and groups are at least SAME_SUPPORT apart, so at most one
        // matches each t: walk them together.
        let mut j = 0;
        for i in 0..ts.len() {
            let r = reactions[i];
            while j < groups.len() && groups[j].t < ts[i] - 0.0001 {
                j += 1;
            }
            let gi = if j < groups.len() && absf(groups[j].t - ts[i]) < 0.0001 {
                j
            } else if absf(groups[0].t - ts[i]) < absf(groups[groups.len() - 1].t - ts[i]) {
                // The virtual ridge support: its share comes down through the nearest real support.
                0
            } else {
                groups.len() - 1
            };
            let g = &groups[gi];
            let each = r / g.ids.len() as f64;
            for k in 0..g.ids.len() {
                self.side.entry(g.ids[k]).or_default().push(Load { n: number as i32, at: g.at[k], newtons: each });
            }
        }
        if m.has(F_BENDING) {
            let mut capacity = m.b_capacity;
            // (Both edges of one post's top are one bearing: it holds a member as one support does.)
            let one_support = ts.len() == 1 || ts[ts.len() - 1] - ts[0] <= ONE_BEARING;
            if one_support {
                capacity = minf(capacity, self.joint_moment);
            }
            let mut u = result.moment / maxf(capacity, 0.01);
            let mut governs = if one_support { JOINT } else { BENDING };
            let lift = result.uplift / self.joint_uplift;
            if lift > u {
                u = lift;
                governs = JOINT;
            }
            let n = number as usize;
            self.util[n] = u;
            self.mode[n] = governs;
            self.crit[n] = m.weakest(result.at);
        }
        self.points = points;
        self.groups = groups;
        self.ts = ts;
        self.reactions = reactions;
    }
}

/// Where `m` bears on support number `s` (the first of it among its supports).
fn bears_at(m: &Rec, s: u32) -> [f32; 3] {
    for x in &m.sup {
        if x.n == s {
            return x.at;
        }
    }
    m.origin
}

/// A support's loads without contributor `n`'s (they're together in
/// it: the first run of them).
fn take_back(onto: &mut Vec<Load>, n: i32) {
    let Some(from) = onto.iter().position(|l| l.n == n) else {
        return;
    };
    let mut to = from + 1;
    while to < onto.len() && onto[to].n == n {
        to += 1;
    }
    onto.drain(from..to);
}

/// A run on a worker: done, and who's waiting for it.
#[derive(Default)]
struct Run {
    done: Mutex<bool>,
    woke: Condvar,
}

/// Marks the run done when the job ends, however it ends (a panic too: nobody waits for ever).
struct Finish(Arc<Run>);

impl Drop for Finish {
    fn drop(&mut self) {
        *lock(&self.0.done) = true;
        self.0.woke.notify_all();
    }
}

#[derive(GodotClass)]
#[class(base = RefCounted, init)]
pub struct LoadCore {
    base: Base<RefCounted>,
    inner: Arc<Mutex<Inner>>,
    run: Option<Arc<Run>>,
    /// The SupportGraph's own packed arrays (shared with it, not copied): each row's supports, and
    /// two Vector3 a support, its contact box.
    rest: PackedInt32Array,
    rest_at: PackedInt32Array,
    boxes: PackedVector3Array,
}

fn v3(v: Vector3) -> [f32; 3] {
    [v.x, v.y, v.z]
}

/// Where along a member it bears on a support it meets over the box
/// `pos`, `size` (a point, or both ends of a long contact).
fn along_box(pos: [f32; 3], size: [f32; 3], origin: [f32; 3], axis: [f32; 3], half: f64) -> (f64, f64) {
    let mut lo = f64::INFINITY;
    let mut hi = f64::NEG_INFINITY;
    // (AABB.get_endpoint's order)
    for k in 0..8 {
        let p = [
            if k & 4 != 0 { pos[0] + size[0] } else { pos[0] },
            if k & 2 != 0 { pos[1] + size[1] } else { pos[1] },
            if k & 1 != 0 { pos[2] + size[2] } else { pos[2] },
        ];
        let t = along(p, origin, axis);
        lo = minf(lo, t);
        hi = maxf(hi, t);
    }
    lo = clampf(lo, -half, half);
    hi = clampf(hi, -half, half);
    if hi - lo > 0.1 {
        (lo, hi)
    } else {
        ((lo + hi) * 0.5, f64::NAN)
    }
}

#[godot_api]
impl LoadCore {
    /// A new analysis from the top: `rows` members in the graph, nothing worked out, nothing handed.
    #[func]
    fn begin(&mut self, rows: i64) {
        self.wait();
        let mut s = lock(&self.inner);
        *s = Inner { fresh: true, ..Inner::default() };
        if rows > 0 {
            s.room(rows as usize - 1);
        }
    }

    /// The structure's support graph, as it holds it (SupportGraph.rest, rest_at, boxes).
    #[func]
    fn set_graph(&mut self, rest: PackedInt32Array, rest_at: PackedInt32Array, boxes: PackedVector3Array) {
        self.rest = rest;
        self.rest_at = rest_at;
        self.boxes = boxes;
    }

    /// From here on the analysis is brought up to date (StructuralAnalysis.begin_update).
    #[func]
    fn updating(&mut self) {
        self.wait();
        lock(&self.inner).fresh = false;
    }

    /// Number `n` is gone (broken, or fallen): its loads count no more, and what it was handed is let go.
    #[func]
    fn set_gone(&mut self, n: i64) {
        let mut s = lock(&self.inner);
        let i = n as usize;
        s.room(i);
        s.gone[i] = true;
        if s.at[i] >= 0 {
            s.dead += s.cnt[i] as usize;
            s.at[i] = -1;
            s.cnt[i] = 0;
        }
        s.side.remove(&(n as u32));
    }

    /// Number `n`'s numbers out of the tables (gone, or about to be worked out again).
    #[func]
    fn forget(&mut self, n: i64, on_ground: bool) {
        if n >= 0 {
            lock(&self.inner).forget(n as usize, on_ground);
        }
    }

    /// A run of `count` members begins: their records come next (`take`, `take_row`), top-down.
    /// `joint_moment` and `joint_uplift` are TimberTuning's, as they stand now.
    #[func]
    fn start_run(&mut self, count: i64, joint_moment: f64, joint_uplift: f64) {
        self.wait();
        let mut s = lock(&self.inner);
        s.joint_moment = joint_moment;
        s.joint_uplift = joint_uplift;
        s.recs.clear();
        s.recs.resize_with(count as usize, || None);
        s.next = 0;
    }

    /// The `i`th member of the run, from its LoadRecord: its number, flags (F_*), `nums` (weight,
    /// extra load, compression capacity, bending capacity, weak point, length, half length), where
    /// it is and which way it lies, the loads standing on it, each support's number, where it bears
    /// on each and where that is along it (two a support: the second NaN for one place), and the
    /// rafters it meets at the ridge.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn take(&mut self, i: i64, number: i64, flags: i64, nums: PackedFloat64Array, origin: Vector3, axis: Vector3, extra_points: PackedVector2Array, sup: PackedInt32Array, sup_at: PackedVector3Array, taps: PackedFloat64Array, partners: PackedInt32Array) {
        let mut rec = Self::rec(number, flags, nums.as_slice(), origin, axis, &extra_points, &partners);
        let at = sup_at.as_slice();
        let t = taps.as_slice();
        for (k, &n) in sup.as_slice().iter().enumerate() {
            rec.sup.push(Sup { n: n as u32, at: v3(at[k]), t0: t[k * 2], t1: t[k * 2 + 1] });
        }
        self.put(i, rec);
    }

    /// What the stone just handed in as the run's `i`th (`take`, its axis and half length given) is checked
    /// by: its bed on each of its supports, in their order, the share of its bed it needs, and its bonded
    /// joints: the stone across each and the moment it holds.
    #[func]
    fn take_stone(&mut self, i: i64, beds: PackedVector2Array, min_share: f64, across: PackedInt32Array, holds: PackedFloat64Array) {
        let mut s = lock(&self.inner);
        if let Some(Some(rec)) = s.recs.get_mut(i as usize) {
            let mut beds: Vec<[f32; 2]> = beds.as_slice().iter().map(|b| [b.x, b.y]).collect();
            beds.resize(rec.sup.len(), [0.0; 2]);
            let bond = across.as_slice().iter().zip(holds.as_slice()).map(|(&n, &h)| (n as u32, h)).collect();
            rec.stone = Some(Box::new(Stone { beds, min_share, bond }));
        }
    }

    /// The same for a member whose links are the graph's own (its `row`): its supports, where it
    /// bears on each and where along it are read from the graph here, as LoadRecord.take and
    /// StructuralAnalysis.geometry_of work them out.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn take_row(&mut self, i: i64, row: i64, flags: i64, weight: f64, extra_load: f64, c_capacity: f64, b_capacity: f64, weak_t: f64, length: f64, origin: Vector3, axis: Vector3, extra_points: PackedVector2Array, partners: PackedInt32Array) {
        let nums = [weight, extra_load, c_capacity, b_capacity, weak_t, length, length * 0.5];
        let mut rec = Self::rec(row, flags, &nums, origin, axis, &extra_points, &partners);
        let rest = self.rest.as_slice();
        let rest_at = self.rest_at.as_slice();
        let boxes = self.boxes.as_slice();
        let from = rest_at[row as usize] as usize;
        let to = rest_at[row as usize + 1] as usize;
        let upright = flags & F_UPRIGHT != 0;
        for k in from..to {
            let pos = v3(boxes[k * 2]);
            let size = v3(boxes[k * 2 + 1]);
            // AABB.get_center.
            let at = [pos[0] + size[0] * 0.5, pos[1] + size[1] * 0.5, pos[2] + size[2] * 0.5];
            let (t0, t1) = if upright {
                (f64::NAN, f64::NAN) // (an upright member's load is shared, not placed: no geometry)
            } else if size[0] >= 0.0 {
                along_box(pos, size, rec.origin, rec.axis, rec.half)
            } else {
                (clampf(along(at, rec.origin, rec.axis), -rec.half, rec.half), f64::NAN)
            };
            rec.sup.push(Sup { n: rest[k] as u32, at, t0, t1 });
        }
        self.put(i, rec);
    }

    /// The `i`th member of the run is number `n`, as the core was last handed it. False if it holds
    /// no record of it (it's handed again).
    #[func]
    fn keep(&mut self, i: i64, n: i64) -> bool {
        let mut s = lock(&self.inner);
        let i = i as usize;
        if n < 0 || i >= s.recs.len() {
            return false;
        }
        match s.kept.remove(&(n as u32)) {
            Some(rec) => {
                s.recs[i] = Some(rec);
                true
            }
            None => false,
        }
    }

    /// The records of the members already worked out let go (a warming's slice).
    #[func]
    fn let_go_done(&mut self) {
        self.wait();
        lock(&self.inner).kept = Recs::default();
    }

    /// The next `count` members worked out here, on this call.
    #[func]
    fn advance(&mut self, count: i64) {
        self.wait();
        lock(&self.inner).advance(count.max(0) as usize);
    }

    /// The next `count` members worked out on one of the plugin's workers; `wait` for them.
    #[func]
    fn start(&mut self, count: i64) {
        self.wait();
        let run = Arc::new(Run::default());
        let inner = Arc::clone(&self.inner);
        let finish = Finish(Arc::clone(&run));
        let count = count.max(0) as usize;
        pool::submit(move || {
            let _finish = finish;
            lock(&inner).advance(count);
        });
        self.run = Some(run);
    }

    /// The worker's run is still going.
    #[func]
    fn running(&self) -> bool {
        match &self.run {
            Some(run) => !*lock(&run.done),
            None => false,
        }
    }

    /// Done with the worker (blocks till it is).
    #[func]
    fn wait(&mut self) {
        if let Some(run) = self.run.take() {
            let mut done = lock(&run.done);
            while !*done {
                done = run.woke.wait(done).unwrap_or_else(|e| e.into_inner());
            }
        }
    }

    /// How many of the run's members are still to do.
    #[func]
    fn left(&self) -> i64 {
        let s = lock(&self.inner);
        (s.recs.len() - s.next) as i64
    }

    /// The run's records let go (what it found stays).
    #[func]
    fn let_go(&mut self) {
        self.wait();
        let mut s = lock(&self.inner);
        s.recs = Vec::new();
        s.kept = Recs::default();
        s.next = 0;
        s.loads = Vec::new();
        s.points = Vec::new();
        s.live = Vec::new();
        s.groups = Vec::new();
        s.ts = Vec::new();
        s.reactions = Vec::new();
    }

    /// Newtons coming down through number `n` (NaN: none).
    #[func]
    fn load_at(&self, n: i64) -> f64 {
        lock(&self.inner).load.get(n as usize).copied().unwrap_or(f64::NAN)
    }

    #[func]
    fn util_at(&self, n: i64) -> f64 {
        lock(&self.inner).util.get(n as usize).copied().unwrap_or(f64::NAN)
    }

    #[func]
    fn crit_at(&self, n: i64) -> f64 {
        lock(&self.inner).crit.get(n as usize).copied().unwrap_or(f64::NAN)
    }

    #[func]
    fn mode_at(&self, n: i64) -> i64 {
        lock(&self.inner).mode.get(n as usize).copied().unwrap_or(0) as i64
    }

    /// The load delivered to the ground (N).
    #[func]
    fn ground(&self) -> f64 {
        lock(&self.inner).ground
    }

    /// A whole table by number: 0 the loads, 1 the utilisations, 2 the weakest points.
    #[func]
    fn table(&self, which: i64) -> PackedFloat64Array {
        let s = lock(&self.inner);
        let t = match which {
            0 => &s.load,
            1 => &s.util,
            _ => &s.crit,
        };
        PackedFloat64Array::from(t.as_slice())
    }

    #[func]
    fn modes(&self) -> PackedByteArray {
        PackedByteArray::from(lock(&self.inner).mode.as_slice())
    }

    /// The numbers over capacity (utilisation over 1), in their order.
    #[func]
    fn over(&self) -> PackedInt32Array {
        let s = lock(&self.inner);
        s.util.iter().enumerate().filter(|(_, &u)| u > 1.0).map(|(n, _)| n as i32).collect()
    }

    /// What number `n` was handed from above, 24 bytes a load as StructuralAnalysis packs them
    /// (the contributor's number, where, how much).
    #[func]
    fn list(&self, n: i64) -> PackedByteArray {
        let s = lock(&self.inner);
        let mut out: Vec<u8> = Vec::new();
        let mut put = |l: &Load| {
            out.extend_from_slice(&l.n.to_le_bytes());
            for c in l.at {
                out.extend_from_slice(&c.to_le_bytes());
            }
            out.extend_from_slice(&l.newtons.to_le_bytes());
        };
        let i = n as usize;
        if n >= 0 && i < s.at.len() && s.at[i] >= 0 {
            let from = s.at[i] as usize;
            s.packed[from..from + s.cnt[i] as usize].iter().for_each(&mut put);
        }
        if n >= 0 {
            if let Some(list) = s.side.get(&(n as u32)) {
                list.iter().for_each(&mut put);
            }
        }
        PackedByteArray::from(out.as_slice())
    }

    /// How the lists are kept, for a test: [loads packed, of them dead, lists beside the packed one].
    #[func]
    fn kept(&self) -> PackedInt64Array {
        let s = lock(&self.inner);
        PackedInt64Array::from(&[s.packed.len() as i64, s.dead as i64, s.side.len() as i64][..])
    }

    /// The `i`th record of the run as bytes (before it's worked out), for a test that holds a record
    /// read from the graph to the one handed in from its LoadRecord. Empty: none.
    #[func]
    fn rec_bytes(&self, i: i64) -> PackedByteArray {
        let s = lock(&self.inner);
        let mut out: Vec<u8> = Vec::new();
        if let Some(Some(r)) = s.recs.get(i as usize) {
            out.extend_from_slice(&r.number.to_le_bytes());
            out.extend_from_slice(&r.flags.to_le_bytes());
            // (a capacity or weak point its flags leave unread is whatever the hand-over left there)
            let c = if r.has(F_COMPRESSION | F_BUCKLING) { r.c_capacity } else { 0.0 };
            let b = if r.has(F_BENDING) { r.b_capacity } else { 0.0 };
            let w = if r.has(F_WEAK) { r.weak_t } else { 0.0 };
            for v in [r.weight, r.extra_load, c, b, w, r.length, r.half] {
                out.extend_from_slice(&v.to_bits().to_le_bytes());
            }
            for v in r.origin.iter().chain(r.axis.iter()) {
                out.extend_from_slice(&v.to_bits().to_le_bytes());
            }
            for ep in &r.extra_points {
                out.extend_from_slice(&ep[0].to_bits().to_le_bytes());
                out.extend_from_slice(&ep[1].to_bits().to_le_bytes());
            }
            for x in &r.sup {
                out.extend_from_slice(&x.n.to_le_bytes());
                for c in x.at {
                    out.extend_from_slice(&c.to_bits().to_le_bytes());
                }
                // (every NaN the same)
                for t in [x.t0, x.t1] {
                    out.extend_from_slice(&(if t.is_nan() { u64::MAX } else { t.to_bits() }).to_le_bytes());
                }
            }
            for p in &r.partners {
                out.extend_from_slice(&p.to_le_bytes());
            }
        }
        PackedByteArray::from(out.as_slice())
    }
}

impl LoadCore {
    fn rec(number: i64, flags: i64, n: &[f64], origin: Vector3, axis: Vector3, extra_points: &PackedVector2Array, partners: &PackedInt32Array) -> Rec {
        Rec {
            number: number as u32,
            flags,
            weight: n[0],
            extra_load: n[1],
            c_capacity: n[2],
            b_capacity: n[3],
            weak_t: n[4],
            length: n[5],
            half: n[6],
            origin: v3(origin),
            axis: v3(axis),
            extra_points: extra_points.as_slice().iter().map(|p| [p.x, p.y]).collect(),
            sup: Vec::new(),
            partners: partners.as_slice().iter().map(|&p| p as u32).collect(),
            stone: None,
        }
    }

    fn put(&mut self, i: i64, rec: Rec) {
        let mut s = lock(&self.inner);
        let i = i as usize;
        if i < s.recs.len() {
            s.recs[i] = Some(rec);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rec(number: u32, flags: i64, weight: f64) -> Rec {
        Rec { number, flags, weight, length: 2.0, half: 1.0, axis: [1.0, 0.0, 0.0], b_capacity: 1000.0, c_capacity: 1000.0, ..Rec::default() }
    }

    fn sup(n: u32, x: f32) -> Sup {
        Sup { n, at: [x, 0.0, 0.0], t0: x as f64, t1: f64::NAN }
    }

    #[test]
    fn a_bridge_and_a_cantilever() {
        // (the core's own test of its beam: load.rs, bridge_and_cantilever)
        let mut r = Vec::new();
        let b = beam(2.0, 10.0, &[(0.0, 20.0)], &[-1.0, 1.0], &mut r);
        assert_eq!((b.moment, b.at, b.uplift), (15.0, 0.0, 0.0));
        assert_eq!(r, vec![20.0, 20.0]);
        let c = beam(2.0, 10.0, &[(1.0, 20.0)], &[-1.0], &mut r);
        assert_eq!((c.moment, c.at, c.uplift), (60.0, -1.0, 0.0));
        assert_eq!(r, vec![40.0]);
    }

    #[test]
    fn a_beam_on_two_posts_from_the_top_and_carried_over() {
        // Numbers: 0 and 1 the posts (grounded, upright), 2 the beam across them.
        let mut s = Inner { joint_moment: 50.0, joint_uplift: 500.0, fresh: true, ..Inner::default() };
        s.room(2);
        let beam_rec = || {
            let mut b = rec(2, F_BENDING, 100.0);
            b.sup = vec![sup(0, -1.0), sup(1, 1.0)];
            b
        };
        let post = |n: u32| rec(n, F_GROUNDED | F_UPRIGHT | F_COMPRESSION, 10.0);
        s.recs = vec![Some(beam_rec()), Some(post(0)), Some(post(1))];
        s.advance(3);
        assert_eq!(s.load, vec![60.0, 60.0, 100.0]);
        assert_eq!(s.ground, 120.0);
        assert_eq!(s.mode, vec![COMPRESSION, COMPRESSION, BENDING]);
        assert_eq!(s.util[2], 100.0 / 2.0 * 2.0 * 2.0 / 8.0 / 1000.0);
        assert!(s.side.is_empty(), "from the top, every list ends up packed");
        // A man stands on the beam: it and its posts are worked out again, each taking its own back.
        s.fresh = false;
        for n in [2, 0, 1] {
            s.forget(n, n != 2);
        }
        let mut heavier = beam_rec();
        heavier.extra_load = 80.0;
        s.recs = vec![Some(heavier), Some(post(0)), Some(post(1))];
        s.next = 0;
        s.advance(3);
        assert_eq!(s.load, vec![100.0, 100.0, 180.0]);
        assert_eq!(s.ground, 200.0);
        // A post gone: the beam hangs off the other by its nails.
        s.gone[1] = true;
        s.forget(1, true);
        s.forget(2, false);
        s.forget(0, true);
        s.recs = vec![Some(beam_rec()), Some(post(0))];
        s.next = 0;
        s.advance(2);
        assert_eq!(s.load[0], 110.0);
        assert_eq!(s.mode[2], JOINT);
        assert_eq!(s.ground, 110.0);
    }

    #[test]
    fn a_stone_on_its_bed_and_by_its_bond() {
        // Numbers: 0 and 1 under it (on the ground), 2 the stone across them, 3 the one it's mortared to.
        let mut s = Inner { fresh: true, ..Inner::default() };
        s.room(3);
        let stone = || {
            let mut r = rec(2, 0, 100.0);
            r.sup = vec![sup(0, -0.75), sup(1, 0.75)];
            r.stone = Some(Box::new(Stone { beds: vec![[-1.0, -0.5], [0.5, 1.0]], min_share: 0.25, bond: vec![(3, 50.0)] }));
            r
        };
        let under = |n: u32| {
            let mut r = rec(n, F_GROUNDED, 10.0);
            r.stone = Some(Box::new(Stone { beds: vec![], min_share: 0.25, bond: vec![] }));
            r
        };
        s.recs = vec![Some(stone()), Some(under(0)), Some(under(1))];
        s.advance(3);
        assert_eq!(s.load[..3], [60.0, 60.0, 100.0]);
        assert_eq!((s.util[2], s.mode[2], s.ground), (0.0, BEARING, 120.0));
        // One side gone: its line falls 0.5 m outside what's left, and the mortar has to hold it.
        s.fresh = false;
        s.gone[1] = true;
        for (n, on) in [(1, true), (2, false), (0, true)] {
            s.forget(n, on);
        }
        s.recs = vec![Some(stone()), Some(under(0))];
        s.next = 0;
        s.advance(2);
        assert_eq!((s.load[0], s.util[2], s.mode[2]), (110.0, 100.0 * 0.5 / 50.0, BOND));
    }

    #[test]
    fn a_contributor_takes_back_its_own_run() {
        let l = |n: i32, f: f64| Load { n, at: [0.0; 3], newtons: f };
        let mut list = vec![l(1, 1.0), l(2, 2.0), l(2, 3.0), l(3, 4.0)];
        take_back(&mut list, 2);
        assert_eq!(list.iter().map(|x| x.newtons).collect::<Vec<_>>(), vec![1.0, 4.0]);
        take_back(&mut list, 9);
        assert_eq!(list.len(), 2);
    }

    #[test]
    fn a_long_contact_bears_at_both_ends() {
        let (lo, hi) = along_box([-0.5, 0.0, 0.0], [1.0, 0.1, 0.1], [0.0; 3], [1.0, 0.0, 0.0], 2.0);
        assert_eq!((lo, hi), (-0.5, 0.5));
        let (t, none) = along_box([0.25, 0.0, 0.0], [0.05, 0.1, 0.1], [0.0; 3], [1.0, 0.0, 0.0], 2.0);
        assert!((t - 0.275).abs() < 1e-6 && none.is_nan());
    }
}
