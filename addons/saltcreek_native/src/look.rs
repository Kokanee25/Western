//! A man's look native (sixty-people step 16, #1717): `LookCore`, `Senses.look_core`.
//!
//! The maths of `Senses._look` over the people he looks at: how plainly each of their points would
//! show them (off to the side, far for the light on them), which of the points his lines are cast
//! along (each man's plainest, then those that could still beat what it showed), what the lines'
//! answers make of each man, and the last touches (movement catches the eye, a man down low is
//! missed). His choices (who he looks at, whose turn it is), his memory (`known`), the lines
//! themselves (`Sight.lines`, the plugin's SightWorld) and the glare through glass stay in script.
//!
//! The same maths as the script's, in its order and Godot's types: a Vector3 is f32 (real_t), its
//! `length` and `angle_to` as core/math/vector3.h has them (`atan2f` of the cross's length and the
//! dot), and everything GDScript does with a float after is f64. So a man sees the same.
//!
//! One look at a time, on the main thread (his tick): `look`, `ask` and `take` (twice: his plainest
//! points, then the rest that could beat them), `finish`. The look's state is kept here between.

use godot::prelude::*;

/// Half-angles of the view (degrees), Senses.FOVEA and PERIPHERAL.
const FOVEA: f64 = 35.0;
const PERIPHERAL: f64 = 100.0;

#[derive(Clone, Copy)]
struct V3 {
    x: f32,
    y: f32,
    z: f32,
}

impl V3 {
    fn of(v: Vector3) -> Self {
        V3 { x: v.x, y: v.y, z: v.z }
    }
    fn sub(self, b: V3) -> V3 {
        V3 { x: self.x - b.x, y: self.y - b.y, z: self.z - b.z }
    }
    /// Vector3::length: the squares summed in order, then sqrt (f32).
    fn length(self) -> f32 {
        let x2 = self.x * self.x;
        let y2 = self.y * self.y;
        let z2 = self.z * self.z;
        (x2 + y2 + z2).sqrt()
    }
    fn cross(self, b: V3) -> V3 {
        V3 {
            x: (self.y * b.z) - (self.z * b.y),
            y: (self.z * b.x) - (self.x * b.z),
            z: (self.x * b.y) - (self.y * b.x),
        }
    }
    fn dot(self, b: V3) -> f32 {
        self.x * b.x + self.y * b.y + self.z * b.z
    }
    /// Vector3::angle_to: atan2f(|a × b|, a · b).
    fn angle_to(self, b: V3) -> f32 {
        self.cross(b).length().atan2(self.dot(b))
    }
}

/// GDScript's `rad_to_deg` (Math::rad_to_deg on a double).
fn rad_to_deg(r: f32) -> f64 {
    (r as f64) * (180.0 / std::f64::consts::PI)
}

/// Godot's lerp (Math::lerp).
fn lerp(from: f64, to: f64, w: f64) -> f64 {
    from + (to - from) * w
}

/// Godot's CLAMP.
fn clamp(v: f64, lo: f64, hi: f64) -> f64 {
    if v < lo {
        lo
    } else if v > hi {
        hi
    } else {
        v
    }
}

/// How plainly a point `pt` (from his eye) would show a man, with a clear line (Senses._plainness).
fn plainness(pt: V3, fwd: V3, range_m: f64) -> f64 {
    let pd = pt.length() as f64;
    if !(pd <= range_m && pd >= 0.01) {
        return 0.0;
    }
    let ang = rad_to_deg(fwd.angle_to(pt));
    if !(ang <= PERIPHERAL) {
        return 0.0;
    }
    let cv = if ang <= FOVEA { 1.0 } else { lerp(0.35, 0.05, (ang - FOVEA) / (PERIPHERAL - FOVEA)) };
    let mut dist = clamp(1.0 - pd / range_m, 0.0, 1.0);
    dist = dist * dist * 0.8 + 0.2 * (if pd < range_m * 0.5 { 1.0 } else { 0.0 });
    cv * dist
}

#[derive(GodotClass)]
#[class(base = RefCounted, init)]
pub struct LookCore {
    /// The look's rows (men looked at this time): each one's place in the people he was handed
    /// (`cand`), his place in the frame's list, his first point (-1 none in view) and how many.
    row_cand: Vec<i32>,
    row_at: Vec<i32>,
    first: Vec<i32>,
    count: Vec<i32>,
    /// Every row's points, together: where, how plainly, whose.
    pts: Vec<Vector3>,
    vs: Vec<f64>,
    owner: Vec<i32>,
    /// Each row's best so far and the point it came from (-1 none).
    out: Vec<f64>,
    pick: Vec<i32>,
    /// Looks done (tests: that the native looked).
    #[var]
    looks: i64,
}

#[godot_api]
impl LookCore {
    /// The look's first half (the flat loop of `Senses._look`): of the men handed in (`cand`, their
    /// places in the frame's list; `minded`, whether each is in his mind), those within `far` and
    /// not plainly behind him (`cone` degrees, or within 3 m), each point's plainness; a man with
    /// none in view is kept only if minded. The frame's list's arrays as `PeopleGrid` has them.
    /// Returns the rows: each one's place in `cand`.
    #[func]
    #[allow(clippy::too_many_arguments)]
    fn look(
        &mut self,
        from: Vector3,
        fwd: Vector3,
        far: f64,
        cone: f64,
        cand: PackedInt32Array,
        minded: PackedByteArray,
        lit: PackedVector3Array,
        reach: PackedFloat32Array,
        point_at: PackedInt32Array,
        point_n: PackedInt32Array,
        points: PackedVector3Array,
    ) -> PackedInt32Array {
        self.row_cand.clear();
        self.row_at.clear();
        self.first.clear();
        self.count.clear();
        self.pts.clear();
        self.vs.clear();
        self.owner.clear();
        self.looks += 1;
        let from3 = V3::of(from);
        let fwd3 = V3::of(fwd);
        let (cand, minded) = (cand.as_slice(), minded.as_slice());
        let (lit, reach, point_at, point_n, points) =
            (lit.as_slice(), reach.as_slice(), point_at.as_slice(), point_n.as_slice(), points.as_slice());
        for (c, &i) in cand.iter().enumerate() {
            let i = i as usize;
            let is_minded = minded[c] != 0;
            let mut f: i32 = -1;
            let mut n: i32 = 0;
            let to = V3::of(lit[i]).sub(from3);
            let d = to.length() as f64;
            if d < far && (d < 3.0 || rad_to_deg(fwd3.angle_to(to)) < cone) {
                let range_m = reach[i] as f64;
                let p0 = point_at[i] as usize;
                let mut any = false;
                let start = self.pts.len();
                let row = self.row_cand.len() as i32;
                for j in 0..point_n[i] as usize {
                    let p = points[p0 + j];
                    let v = plainness(V3::of(p).sub(from3), fwd3, range_m);
                    any = any || v > 0.0;
                    self.pts.push(p);
                    self.vs.push(v);
                    self.owner.push(row);
                }
                if any {
                    f = start as i32;
                    n = (self.pts.len() - start) as i32;
                } else {
                    self.pts.truncate(start);
                    self.vs.truncate(start);
                    self.owner.truncate(start);
                }
            }
            if f < 0 && !is_minded {
                continue;
            }
            self.row_cand.push(c as i32);
            self.row_at.push(i as i32);
            self.first.push(f);
            self.count.push(n);
        }
        let rows = self.row_cand.len();
        self.out.clear();
        self.out.resize(rows, 0.0);
        self.pick.clear();
        self.pick.resize(rows, -1);
        PackedInt32Array::from(self.row_cand.as_slice())
    }

    /// Every row's points, together (the lines' ends).
    #[func]
    fn pts(&self) -> PackedVector3Array {
        PackedVector3Array::from(self.pts.as_slice())
    }

    /// Whose each point is (its row).
    #[func]
    fn owners(&self) -> PackedInt32Array {
        PackedInt32Array::from(self.owner.as_slice())
    }

    /// The points to cast lines along: round 0, each row's plainest (the first of equals); round 1,
    /// those not yet asked (`through` < 0) that could still beat what the row has.
    #[func]
    fn ask(&self, round: i64, through: PackedFloat64Array) -> PackedInt32Array {
        let through = through.as_slice();
        let mut ask: Vec<i32> = Vec::new();
        for r in 0..self.first.len() {
            let f = self.first[r];
            if f < 0 {
                continue;
            }
            let (f, end) = (f as usize, (f + self.count[r]) as usize);
            if round == 0 {
                let mut top = f;
                for j in f + 1..end {
                    if self.vs[j] > self.vs[top] {
                        top = j;
                    }
                }
                ask.push(top as i32);
            } else {
                for j in f..end {
                    if through[j] < 0.0 && self.vs[j] > self.out[r] {
                        ask.push(j as i32);
                    }
                }
            }
        }
        PackedInt32Array::from(ask.as_slice())
    }

    /// The lines' answers taken (`through` by point: 0 a wall, 1 clear, between a pane; `glare` by
    /// point, read only where a pane was between): each row's best and where it came from.
    #[func]
    fn take(&mut self, ask: PackedInt32Array, through: PackedFloat64Array, glare: PackedFloat64Array) {
        let (through, glare) = (through.as_slice(), glare.as_slice());
        for &j in ask.as_slice() {
            let j = j as usize;
            let r = self.owner[j] as usize;
            let mut v = self.vs[j];
            let th = through[j];
            if th < 1.0 {
                v *= if th > 0.0 { th * glare[j] } else { 0.0 };
            }
            // (Ties go to the point he'd have looked along first, as `_visibility` takes them.)
            if v > self.out[r] || (v == self.out[r] && v > 0.0 && self.pick[r] > j as i32) {
                self.out[r] = v;
                self.pick[r] = j as i32;
            }
        }
    }

    /// Each row's visibility (`_visibility`'s answer): its best, for his pace (`speed` by place in
    /// the frame's list) and for being down low (`low`).
    #[func]
    fn finish(&mut self, speed: PackedFloat32Array, low: PackedByteArray) -> PackedFloat64Array {
        let (speed, low) = (speed.as_slice(), low.as_slice());
        for r in 0..self.out.len() {
            let mut best = self.out[r];
            if best > 0.0 {
                let i = self.row_at[r] as usize;
                best *= 0.6 + (speed[i] as f64 / 3.0).min(1.0) * 0.8;
                if low[i] != 0 {
                    best *= 0.55;
                }
                best = clamp(best, 0.0, 1.5);
            }
            self.out[r] = best;
        }
        PackedFloat64Array::from(self.out.as_slice())
    }

    /// Which of each row's points its best came from (-1 none), counted from his first (tests).
    #[func]
    fn picks(&self) -> PackedInt32Array {
        let v: Vec<i32> =
            (0..self.pick.len()).map(|r| if self.pick[r] >= 0 { self.pick[r] - self.first[r] } else { -1 }).collect();
        PackedInt32Array::from(v.as_slice())
    }
}
