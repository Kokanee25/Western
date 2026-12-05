//! The skeleton's rig (sixty-people step 5b, #1496): a standing man's deform rig (clavicles and twist
//! bones, `DeformRig`) and shoulder helpers (`PeopleBodies.ShoulderBone`) posed from his 17 bones'
//! poses, for every standing man in one call a tick. The maths is `HumanBody._skel_rig_pose`'s
//! (`DeformRig.bone_pose`, `twist_of`, `clavicle_turn`, `PeopleBodies.shoulder_pose`), step for step,
//! with Godot's own Basis and Quaternion rules written out below (core/math: `get_rotation_quaternion`,
//! `slerp`, `Basis(Quaternion)`), so the bones come out as the script's within 1e-4
//! (`test_people_tick`'s `test_the_native_rig_is_the_scripts_rig`). Change both.
//!
//! Each man's rig is registered once (`add`: his packed arrays, as `_skel_rig` packs them); each tick
//! his body queues him (`queue`: his tick's dt and the clavicles' drive), and `run` reads the bones
//! the rig hangs from off his skeleton, does every man's maths (across the worker pool past
//! `wide_from` men) and sets the rig's bones, on the main thread. A clavicle's lift (the rig's one
//! state) lives here.
//!
//! His 17 bones too (step 5c, #1505): his parts are registered (`set_parts`, a node a bone) and his
//! `queue` sets each bone from its part's place there and then, as `HumanBody._update_skeleton`'s loop
//! did (the part's global transform into the skeleton's space): at his tick, where `_track_carry` has
//! just read the same places (nothing moves his parts between), so the same transforms. The poses are
//! kept for `run`, which reads only what they don't cover.

use godot::classes::{Node3D, Skeleton3D};
use godot::prelude::*;
use std::collections::HashMap;
use std::sync::mpsc::channel;
use std::sync::Arc;

use crate::pool;

// --- Godot's maths, f64 ------------------------------------------------------------------------

const CMP_EPSILON: f64 = 0.00001;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct V3(pub f64, pub f64, pub f64);

impl V3 {
    fn add(self, o: V3) -> V3 { V3(self.0 + o.0, self.1 + o.1, self.2 + o.2) }
    fn sub(self, o: V3) -> V3 { V3(self.0 - o.0, self.1 - o.1, self.2 - o.2) }
    fn mul(self, s: f64) -> V3 { V3(self.0 * s, self.1 * s, self.2 * s) }
    fn dot(self, o: V3) -> f64 { self.0 * o.0 + self.1 * o.1 + self.2 * o.2 }
    fn cross(self, o: V3) -> V3 {
        V3(self.1 * o.2 - self.2 * o.1, self.2 * o.0 - self.0 * o.2, self.0 * o.1 - self.1 * o.0)
    }
    fn length(self) -> f64 { self.dot(self).sqrt() }
    /// Vector3.normalized(): zero stays zero.
    fn normalized(self) -> V3 {
        let l = self.length();
        if l == 0.0 { V3(0.0, 0.0, 0.0) } else { self.mul(1.0 / l) }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Q(pub f64, pub f64, pub f64, pub f64); // x, y, z, w

const QI: Q = Q(0.0, 0.0, 0.0, 1.0);

impl Q {
    /// Quaternion(axis, angle).
    fn axis_angle(axis: V3, angle: f64) -> Q {
        let d = axis.length();
        if d == 0.0 {
            return Q(0.0, 0.0, 0.0, 0.0);
        }
        let s = (angle * 0.5).sin() / d;
        Q(axis.0 * s, axis.1 * s, axis.2 * s, (angle * 0.5).cos())
    }
    fn dot(self, o: Q) -> f64 { self.0 * o.0 + self.1 * o.1 + self.2 * o.2 + self.3 * o.3 }
    fn neg(self) -> Q { Q(-self.0, -self.1, -self.2, -self.3) }
    fn inverse(self) -> Q { Q(-self.0, -self.1, -self.2, self.3) }
    fn length_squared(self) -> f64 { self.dot(self) }
    fn normalized(self) -> Q {
        let l = self.length_squared().sqrt();
        Q(self.0 / l, self.1 / l, self.2 / l, self.3 / l)
    }
    fn mul(self, q: Q) -> Q {
        let (x, y, z, w) = (self.0, self.1, self.2, self.3);
        Q(
            w * q.0 + x * q.3 + y * q.2 - z * q.1,
            w * q.1 + y * q.3 + z * q.0 - x * q.2,
            w * q.2 + z * q.3 + x * q.1 - y * q.0,
            w * q.3 - x * q.0 - y * q.1 - z * q.2,
        )
    }
    /// Quaternion * Vector3.
    fn xform(self, v: V3) -> V3 {
        let u = V3(self.0, self.1, self.2);
        let uv = u.cross(v);
        v.add(uv.mul(self.3).add(u.cross(uv)).mul(2.0))
    }
    /// Quaternion.slerp (core/math/quaternion.cpp).
    fn slerp(self, to: Q, weight: f64) -> Q {
        let mut cosom = self.dot(to);
        let to1 = if cosom < 0.0 {
            cosom = -cosom;
            to.neg()
        } else {
            to
        };
        let (s0, s1) = if 1.0 - cosom > CMP_EPSILON {
            let omega = cosom.acos();
            let sinom = omega.sin();
            (((1.0 - weight) * omega).sin() / sinom, (weight * omega).sin() / sinom)
        } else {
            (1.0 - weight, weight)
        };
        Q(
            s0 * self.0 + s1 * to1.0,
            s0 * self.1 + s1 * to1.1,
            s0 * self.2 + s1 * to1.2,
            s0 * self.3 + s1 * to1.3,
        )
    }
}

/// A Basis as Godot keeps it: rows.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct B(pub [[f64; 3]; 3]);

impl B {
    /// Basis(Quaternion).
    fn from_q(q: Q) -> B {
        let d = q.length_squared();
        let s = 2.0 / d;
        let (xs, ys, zs) = (q.0 * s, q.1 * s, q.2 * s);
        let (wx, wy, wz) = (q.3 * xs, q.3 * ys, q.3 * zs);
        let (xx, xy, xz) = (q.0 * xs, q.0 * ys, q.0 * zs);
        let (yy, yz, zz) = (q.1 * ys, q.1 * zs, q.2 * zs);
        B([
            [1.0 - (yy + zz), xy - wz, xz + wy],
            [xy + wz, 1.0 - (xx + zz), yz - wx],
            [xz - wy, yz + wx, 1.0 - (xx + yy)],
        ])
    }
    fn col(&self, c: usize) -> V3 { V3(self.0[0][c], self.0[1][c], self.0[2][c]) }
    fn from_cols(x: V3, y: V3, z: V3) -> B { B([[x.0, y.0, z.0], [x.1, y.1, z.1], [x.2, y.2, z.2]]) }
    fn xform(&self, v: V3) -> V3 {
        let m = &self.0;
        V3(
            m[0][0] * v.0 + m[0][1] * v.1 + m[0][2] * v.2,
            m[1][0] * v.0 + m[1][1] * v.1 + m[1][2] * v.2,
            m[2][0] * v.0 + m[2][1] * v.1 + m[2][2] * v.2,
        )
    }
    fn mul(&self, o: &B) -> B {
        let mut r = [[0.0; 3]; 3];
        for (i, row) in r.iter_mut().enumerate() {
            for (j, cell) in row.iter_mut().enumerate() {
                *cell = self.0[i][0] * o.0[0][j] + self.0[i][1] * o.0[1][j] + self.0[i][2] * o.0[2][j];
            }
        }
        B(r)
    }
    fn determinant(&self) -> f64 {
        let m = &self.0;
        m[0][0] * (m[1][1] * m[2][2] - m[2][1] * m[1][2]) - m[1][0] * (m[0][1] * m[2][2] - m[2][1] * m[0][2])
            + m[2][0] * (m[0][1] * m[1][2] - m[1][1] * m[0][2])
    }
    /// Basis.inverse().
    fn inverse(&self) -> B {
        let m = &self.0;
        let co = |r1: usize, c1: usize, r2: usize, c2: usize| m[r1][c1] * m[r2][c2] - m[r1][c2] * m[r2][c1];
        let cofac00 = co(1, 1, 2, 2);
        let cofac10 = co(1, 2, 2, 0);
        let cofac20 = co(1, 0, 2, 1);
        let det = m[0][0] * cofac00 + m[0][1] * cofac10 + m[0][2] * cofac20;
        if det == 0.0 {
            return *self;
        }
        let s = 1.0 / det;
        B([
            [cofac00 * s, co(0, 2, 2, 1) * s, co(0, 1, 1, 2) * s],
            [cofac10 * s, co(0, 0, 2, 2) * s, co(0, 2, 1, 0) * s],
            [cofac20 * s, co(0, 1, 2, 0) * s, co(0, 0, 1, 1) * s],
        ])
    }
    /// Basis.get_rotation_quaternion(): orthonormalised, a mirror taken out, then get_quaternion.
    fn rotation_q(&self) -> Q {
        let mut x = self.col(0);
        let mut y = self.col(1);
        let mut z = self.col(2);
        x = x.normalized();
        y = y.sub(x.mul(x.dot(y))).normalized();
        z = z.sub(x.mul(x.dot(z))).sub(y.mul(y.dot(z))).normalized();
        let mut m = B::from_cols(x, y, z);
        if m.determinant() < 0.0 {
            for row in m.0.iter_mut() {
                for c in row.iter_mut() {
                    *c = -*c;
                }
            }
        }
        m.quaternion()
    }
    /// Basis.get_quaternion() (core/math/basis.cpp).
    fn quaternion(&self) -> Q {
        let r = &self.0;
        let trace = r[0][0] + r[1][1] + r[2][2];
        let mut t = [0.0f64; 4];
        if trace > 0.0 {
            let mut s = (trace + 1.0).sqrt();
            t[3] = s * 0.5;
            s = 0.5 / s;
            t[0] = (r[2][1] - r[1][2]) * s;
            t[1] = (r[0][2] - r[2][0]) * s;
            t[2] = (r[1][0] - r[0][1]) * s;
        } else {
            let i = if r[0][0] < r[1][1] {
                if r[1][1] < r[2][2] { 2 } else { 1 }
            } else if r[0][0] < r[2][2] {
                2
            } else {
                0
            };
            let j = (i + 1) % 3;
            let k = (i + 2) % 3;
            let mut s = (r[i][i] - r[j][j] - r[k][k] + 1.0).sqrt();
            t[i] = s * 0.5;
            s = 0.5 / s;
            t[3] = (r[k][j] - r[j][k]) * s;
            t[j] = (r[j][i] + r[i][j]) * s;
            t[k] = (r[k][i] + r[i][k]) * s;
        }
        Q(t[0], t[1], t[2], t[3])
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct T {
    pub b: B,
    pub o: V3,
}

impl T {
    fn mul(&self, x: &T) -> T { T { b: self.b.mul(&x.b), o: self.b.xform(x.o).add(self.o) } }
    fn xform(&self, v: V3) -> V3 { self.b.xform(v).add(self.o) }
    fn affine_inverse(&self) -> T {
        let b = self.b.inverse();
        T { b, o: b.xform(self.o).mul(-1.0) }
    }
    /// From 12 floats: the basis' rows, then the origin.
    fn from12(f: &[f32]) -> T {
        let g = |i: usize| f[i] as f64;
        T { b: B([[g(0), g(1), g(2)], [g(3), g(4), g(5)], [g(6), g(7), g(8)]]), o: V3(g(9), g(10), g(11)) }
    }
    fn from_godot(t: &Transform3D) -> T {
        let r = &t.basis.rows;
        let v = |v: Vector3| [v.x as f64, v.y as f64, v.z as f64];
        T { b: B([v(r[0]), v(r[1]), v(r[2])]), o: V3(t.origin.x as f64, t.origin.y as f64, t.origin.z as f64) }
    }
    fn to_godot(self) -> Transform3D {
        let m = &self.b.0;
        let v = |a: [f64; 3]| Vector3::new(a[0] as real, a[1] as real, a[2] as real);
        Transform3D::new(
            Basis::from_rows(v(m[0]), v(m[1]), v(m[2])),
            Vector3::new(self.o.0 as real, self.o.1 as real, self.o.2 as real),
        )
    }
}

fn clampf(v: f64, lo: f64, hi: f64) -> f64 {
    if v < lo { lo } else if v > hi { hi } else { v }
}

// --- A man's rig -------------------------------------------------------------------------------

/// One deform bone (DeformRig.Bone). kind 0 a clavicle, 1 a twist that takes the child's turn, 2 a
/// twist on the parent.
pub struct Dr {
    pub bone: usize,
    pub kind: i32,
    pub side: usize,
    pub parent: usize,
    pub child: usize,
    pub pivot: V3,
    pub axis: V3,
    pub hang: V3,
    pub share: f64,
    pub rest: T,
    pub punrest: T,
    pub cunrest: T,
}

/// One shoulder helper (PeopleBodies.ShoulderBone).
pub struct Sh {
    pub bone: usize,
    pub chest: usize,
    pub arm: usize,
    pub pivot: V3,
    pub share: f64,
    pub rest: T,
    pub cunrest: T,
    pub aunrest: T,
}

pub struct Rig {
    pub dr: Vec<Dr>,
    pub sh: Vec<Sh>,
    /// The bones the rig hangs from that it doesn't set itself: read off the skeleton each tick.
    pub reads: Vec<usize>,
    pub bones: usize,
}

impl Rig {
    pub fn new(dr: Vec<Dr>, sh: Vec<Sh>, bones: usize) -> Rig {
        let mut set = vec![false; bones];
        let mut reads = Vec::new();
        let need = |b: usize, set: &Vec<bool>, reads: &mut Vec<usize>| {
            if b < bones && !set[b] && !reads.contains(&b) {
                reads.push(b);
            }
        };
        for d in &dr {
            need(d.parent, &set, &mut reads);
            need(d.child, &set, &mut reads);
            if d.bone < bones {
                set[d.bone] = true;
            }
        }
        for s in &sh {
            need(s.chest, &set, &mut reads);
            need(s.arm, &set, &mut reads);
            if s.bone < bones {
                set[s.bone] = true;
            }
        }
        Rig { dr, sh, reads, bones }
    }
}

/// His tick's clavicle drive (HumanBody._deform_drive): each side's extra lift, the clip's turn and
/// its weight.
#[derive(Clone, Copy)]
pub struct Drive {
    pub extra: [(f64, f64); 2],
    pub clip: [Q; 2],
    pub clip_w: [f64; 2],
}

impl Drive {
    pub const NONE: Drive = Drive { extra: [(0.0, 0.0); 2], clip: [QI; 2], clip_w: [0.0; 2] };
    /// From 14 floats (extra l, extra r, clip l xyzw, clip r xyzw, weight l, weight r); else none.
    fn from(f: &[f32]) -> Drive {
        if f.len() < 14 {
            return Drive::NONE;
        }
        let g = |i: usize| f[i] as f64;
        Drive {
            extra: [(g(0), g(1)), (g(2), g(3))],
            clip: [Q(g(4), g(5), g(6), g(7)), Q(g(8), g(9), g(10), g(11))],
            clip_w: [g(12), g(13)],
        }
    }
}

/// The tuning's clavicle numbers (HumanBody._skel_tn's order).
#[derive(Clone, Copy)]
pub struct Tn(pub [f64; 9]);

/// The maths for one man: `poses` holds the bones read (by index; the rest are filled in as set),
/// `lift` his clavicles' lifts (one a deform bone, used by clavicles only). Returns (bone, pose) in
/// the order the script sets them.
pub fn pose(rig: &Rig, poses: &mut [T], lift: &mut [(f64, f64)], dt: f64, on: bool, drv: &Drive, tn: &Tn, out: &mut Vec<(usize, T)>) {
    let tn = &tn.0;
    for (k, d) in rig.dr.iter().enumerate() {
        let mp = poses[d.parent].mul(&d.punrest);
        let mc = poses[d.child].mul(&d.cunrest);
        let pose_k = if !on {
            (if d.kind == 1 { mc } else { mp }).mul(&d.rest)
        } else {
            let rel = mp.b.inverse().mul(&mc.b).rotation_q();
            let turn = if d.kind == 0 {
                let side = d.side;
                let want = if side < 2 { drv.extra[side] } else { (0.0, 0.0) };
                let l = if dt <= 0.0 {
                    want
                } else {
                    let w = clampf(dt * tn[0], 0.0, 1.0);
                    let l0 = lift[k];
                    (l0.0 + (want.0 - l0.0) * w, l0.1 + (want.1 - l0.1) * w)
                };
                lift[k] = l;
                // (DeformRig.clavicle_turn.)
                let arm = rel.xform(d.hang);
                let raise = clampf(-arm.1, -1.0, 1.0).acos().to_degrees();
                let past = (raise - tn[1]).max(0.0);
                let rise = clampf(past * tn[2] + l.0, -tn[3], tn[4]);
                let fwd = clampf(-arm.2 * tn[5] - past * tn[6] + l.1, -tn[7], tn[8]);
                let up_axis = d.axis.cross(V3(0.0, 1.0, 0.0)).normalized();
                let fwd_axis = d.axis.cross(V3(0.0, 0.0, -1.0)).normalized();
                let mut turn = Q::axis_angle(fwd_axis, fwd.to_radians()).mul(Q::axis_angle(up_axis, rise.to_radians()));
                let cw = if side < 2 { drv.clip_w[side] } else { 0.0 };
                if cw > 0.0 {
                    turn = turn.slerp(drv.clip[side], clampf(cw, 0.0, 1.0));
                }
                turn
            } else {
                // (DeformRig.twist_of.)
                let v = V3(rel.0, rel.1, rel.2);
                let p = d.axis.mul(v.dot(d.axis));
                let mut tw = Q(p.0, p.1, p.2, rel.3);
                if tw.length_squared() < 1e-12 {
                    tw = QI;
                } else {
                    tw = tw.normalized();
                    if tw.3 < 0.0 {
                        tw = tw.neg();
                    }
                }
                if d.kind == 1 {
                    rel.mul(tw.inverse()).mul(QI.slerp(tw, d.share))
                } else {
                    QI.slerp(tw, d.share)
                }
            };
            let b = B::from_q(turn);
            let piv = T { b, o: d.pivot.sub(b.xform(d.pivot)) };
            mp.mul(&piv).mul(&d.rest)
        };
        if d.bone < poses.len() {
            poses[d.bone] = pose_k;
        }
        out.push((d.bone, pose_k));
    }
    for s in &rig.sh {
        // (PeopleBodies.shoulder_pose.)
        let mc = poses[s.chest].mul(&s.cunrest);
        let rel = mc.affine_inverse().mul(&poses[s.arm].mul(&s.aunrest));
        let b = B::from_q(QI.slerp(rel.b.rotation_q(), s.share));
        let piv = s.pivot;
        let part = T { b, o: piv.add(rel.xform(piv).sub(piv).mul(s.share)).sub(b.xform(piv)) };
        let pose_k = mc.mul(&part).mul(&s.rest);
        if s.bone < poses.len() {
            poses[s.bone] = pose_k;
        }
        out.push((s.bone, pose_k));
    }
}

// --- Godot's handle ----------------------------------------------------------------------------

/// His nodes are held as handles and only checked alive each tick (`is_instance_valid`):
/// `try_from_instance_id` a node, with its class check, cost more than reading and setting the 17
/// together (0.08 of 0.23 ms a frame, day +25).
struct Man {
    skeleton: Gd<Skeleton3D>,
    rig: Arc<Rig>,
    lift: Vec<(f64, f64)>,
    /// Bone index -> the part it follows (`set_parts`; none: a bone not set from a part).
    parts: Vec<Option<Gd<Node3D>>>,
    /// His pelvis' bone (-1: none): `queue` gives back where it is, for his culling box.
    pelvis: i64,
}

/// A queued man: his tick's dt and drive, and the bones `queue` set (bone, pose).
struct Queued {
    id: i64,
    dt: f64,
    drive: Drive,
    set: Vec<(usize, T)>,
}

/// One queued man's work, as it goes to a worker and back.
struct Job {
    id: i64,
    rig: Arc<Rig>,
    poses: Vec<T>,
    lift: Vec<(f64, f64)>,
    dt: f64,
    drive: Drive,
    out: Vec<(usize, T)>,
}

const IDENT: T = T { b: B([[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]), o: V3(0.0, 0.0, 0.0) };

/// HumanBody's handle on the rigs (`HumanBody.rig_core`).
#[derive(GodotClass)]
#[class(base = RefCounted, init)]
pub struct RigCore {
    base: Base<RefCounted>,
    men: HashMap<i64, Man>,
    next: i64,
    queued: Vec<Queued>,
    /// From how many queued men `run` spreads the maths across the worker pool (0: never).
    #[var]
    wide_from: i64,
    /// The last run's: men posed, and its maths' wall microseconds (for the bench).
    #[var]
    last_men: i64,
    #[var]
    last_maths_us: i64,
}

fn f32s(a: &PackedFloat32Array) -> Vec<f32> {
    a.as_slice().to_vec()
}

#[godot_api]
impl RigCore {
    /// A man's rig, packed as `HumanBody._skel_rig` packs it: `dr_i` 5 ints a deform bone (bone,
    /// kind, side, parent, child), `dr_f` 46 floats (pivot, axis, hang, share, rest, parent_unrest,
    /// child_unrest: a transform as its basis' rows then origin); `sh_i` 3 a shoulder helper (bone,
    /// chest, arm), `sh_f` 40 (pivot, share, rest, chest_unrest, arm_unrest); `lifts` the
    /// clavicles' (a Vector2 a deform bone). His id, or -1 if the arrays don't fit.
    #[func]
    fn add(&mut self, skeleton: Gd<Skeleton3D>, dr_i: PackedInt32Array, dr_f: PackedFloat32Array, sh_i: PackedInt32Array,
            sh_f: PackedFloat32Array, lifts: PackedVector2Array) -> i64 {
        let bones = skeleton.get_bone_count().max(0) as usize;
        let (di, df, si, sf) = (dr_i.as_slice(), f32s(&dr_f), sh_i.as_slice(), f32s(&sh_f));
        let nd = di.len() / 5;
        let ns = si.len() / 3;
        if di.len() != nd * 5 || df.len() != nd * 46 || si.len() != ns * 3 || sf.len() != ns * 40 {
            return -1;
        }
        let ok = |b: i32| b >= 0 && (b as usize) < bones;
        let v3 = |f: &[f32]| V3(f[0] as f64, f[1] as f64, f[2] as f64);
        let mut dr = Vec::with_capacity(nd);
        for k in 0..nd {
            let i = &di[k * 5..k * 5 + 5];
            let f = &df[k * 46..k * 46 + 46];
            if !ok(i[0]) || !ok(i[3]) || !ok(i[4]) {
                return -1;
            }
            dr.push(Dr {
                bone: i[0] as usize,
                kind: i[1],
                side: i[2].max(0) as usize,
                parent: i[3] as usize,
                child: i[4] as usize,
                pivot: v3(&f[0..3]),
                axis: v3(&f[3..6]),
                hang: v3(&f[6..9]),
                share: f[9] as f64,
                rest: T::from12(&f[10..22]),
                punrest: T::from12(&f[22..34]),
                cunrest: T::from12(&f[34..46]),
            });
        }
        let mut sh = Vec::with_capacity(ns);
        for k in 0..ns {
            let i = &si[k * 3..k * 3 + 3];
            let f = &sf[k * 40..k * 40 + 40];
            if !ok(i[0]) || !ok(i[1]) || !ok(i[2]) {
                return -1;
            }
            sh.push(Sh {
                bone: i[0] as usize,
                chest: i[1] as usize,
                arm: i[2] as usize,
                pivot: v3(&f[0..3]),
                share: f[3] as f64,
                rest: T::from12(&f[4..16]),
                cunrest: T::from12(&f[16..28]),
                aunrest: T::from12(&f[28..40]),
            });
        }
        let mut lift = vec![(0.0, 0.0); nd];
        for (k, l) in lifts.as_slice().iter().enumerate().take(nd) {
            lift[k] = (l.x as f64, l.y as f64);
        }
        let id = self.next;
        self.next += 1;
        self.men.insert(id, Man { skeleton, rig: Arc::new(Rig::new(dr, sh, bones)), lift, parts: Vec::new(), pelvis: -1 });
        id
    }

    #[func]
    fn remove(&mut self, id: i64) {
        self.men.remove(&id);
        self.queued.retain(|q| q.id != id);
    }

    #[func]
    fn count(&self) -> i64 {
        self.men.len() as i64
    }

    /// His clavicles' lifts (the deform bones' order), and setting them (the tests; a switch back).
    #[func]
    fn lifts(&self, id: i64) -> PackedVector2Array {
        let mut out = PackedVector2Array::new();
        if let Some(m) = self.men.get(&id) {
            for l in &m.lift {
                out.push(Vector2::new(l.0 as real, l.1 as real));
            }
        }
        out
    }

    #[func]
    fn set_lifts(&mut self, id: i64, lifts: PackedVector2Array) {
        if let Some(m) = self.men.get_mut(&id) {
            for (k, l) in lifts.as_slice().iter().enumerate().take(m.lift.len()) {
                m.lift[k] = (l.x as f64, l.y as f64);
            }
        }
    }

    /// The parts his bones follow (`HumanBody._bone_parts`' nodes, bone i the i-th; null for none),
    /// and his pelvis' bone. Again whenever his parts are made anew (limp, up again).
    #[func]
    fn set_parts(&mut self, id: i64, parts: VarArray, pelvis: i64) {
        if let Some(m) = self.men.get_mut(&id) {
            m.pelvis = pelvis;
            m.parts = parts
                .iter_shared()
                .map(|v| v.try_to::<Gd<Node3D>>().ok())
                .collect();
        }
    }

    /// Him for the next `run`: his tick's dt and drive (14 floats, `Drive::from`; empty for none).
    /// `bones` (step 5c): 0, his 17 left as they are; 1, each set now from its part's global
    /// transform, a part out of the tree included (his tick: `_track_carry`'s places, the same
    /// read); 2, only parts in the tree (limp, a test). A freed part's bone keeps its pose. The
    /// skeleton's own transform is read now. Gives back his pelvis in the skeleton's space (its
    /// bone's origin: `_keep_in_cull_box`'s point) when it was set from a part in the tree; else
    /// +INF (the script works it out); NaN if he isn't registered (nothing set or queued).
    #[func]
    fn queue(&mut self, id: i64, dt: f64, drive: PackedFloat32Array, bones: i64) -> Vector3 {
        let none = Vector3::new(real::NAN, real::NAN, real::NAN);
        let mut pelvis = Vector3::new(real::INFINITY, real::INFINITY, real::INFINITY);
        let Some(m) = self.men.get(&id) else { return none };
        let mut set = Vec::new();
        if bones != 0 && !m.parts.is_empty() {
            if !m.skeleton.is_instance_valid() {
                return none;
            }
            let mut sk = m.skeleton.clone();
            let inv = sk.get_global_transform().affine_inverse();
            let n = (sk.get_bone_count().max(0) as usize).min(m.parts.len());
            set.reserve(n);
            for (i, part) in m.parts.iter().enumerate().take(n) {
                let Some(part) = part else { continue };
                if !part.is_instance_valid() {
                    continue;
                }
                if bones == 2 && !part.is_inside_tree() {
                    continue;
                }
                let pose = inv * part.get_global_transform();
                sk.set_bone_pose(i as i32, pose);
                if i as i64 == m.pelvis && (bones == 2 || part.is_inside_tree()) {
                    pelvis = pose.origin;
                }
                set.push((i, T::from_godot(&pose)));
            }
        }
        self.queued.push(Queued { id, dt, drive: Drive::from(drive.as_slice()), set });
        pelvis
    }

    /// Every queued man's rig posed and set: `on` DeformRig.on, `tuning` the 9 clavicle numbers.
    /// How many were posed.
    #[func]
    fn run(&mut self, on: bool, tuning: PackedFloat32Array) -> i64 {
        if self.queued.is_empty() {
            self.last_men = 0;
            return 0;
        }
        let mut tn = [0.0f64; 9];
        for (k, v) in tuning.as_slice().iter().enumerate().take(9) {
            tn[k] = *v as f64;
        }
        let tn = Tn(tn);
        let queued = std::mem::take(&mut self.queued);
        // Read what the rigs hang from (main thread).
        let mut jobs: Vec<Job> = Vec::with_capacity(queued.len());
        let mut skels: HashMap<i64, Gd<Skeleton3D>> = HashMap::with_capacity(queued.len());
        for Queued { id, dt, drive, set } in queued {
            let Some(m) = self.men.get(&id) else { continue };
            if !m.skeleton.is_instance_valid() {
                continue;
            }
            let sk = m.skeleton.clone();
            if sk.get_bone_count().max(0) as usize != m.rig.bones {
                continue;
            }
            let mut poses = vec![IDENT; m.rig.bones];
            let mut have = vec![false; m.rig.bones];
            for (b, p) in set {
                if b < m.rig.bones {
                    poses[b] = p;
                    have[b] = true;
                }
            }
            for &b in &m.rig.reads {
                if !have[b] {
                    poses[b] = T::from_godot(&sk.get_bone_pose(b as i32));
                }
            }
            skels.insert(id, sk);
            let n = m.rig.dr.len() + m.rig.sh.len();
            jobs.push(Job { id, rig: Arc::clone(&m.rig), poses, lift: m.lift.clone(), dt, drive, out: Vec::with_capacity(n) });
        }
        // The maths: here, or across the pool.
        let t0 = std::time::Instant::now();
        let n = jobs.len();
        let wide = self.wide_from > 0 && n as i64 >= self.wide_from && pool::threads() > 1;
        if wide {
            let parts = (pool::threads() + 1).min(n);
            let per = n.div_ceil(parts);
            let (tx, rx) = channel::<(usize, Vec<Job>)>();
            let mut chunks: Vec<Vec<Job>> = Vec::with_capacity(parts);
            let mut it = jobs.into_iter();
            loop {
                let c: Vec<Job> = it.by_ref().take(per).collect();
                if c.is_empty() {
                    break;
                }
                chunks.push(c);
            }
            let mine = chunks.remove(0);
            let sent = chunks.len();
            for (ci, mut c) in chunks.into_iter().enumerate() {
                let tx = tx.clone();
                pool::submit(move || {
                    for j in c.iter_mut() {
                        pose(&j.rig, &mut j.poses, &mut j.lift, j.dt, on, &j.drive, &tn, &mut j.out);
                    }
                    let _ = tx.send((ci + 1, c));
                });
            }
            // (Only the jobs hold a sender now: one that panics drops its own and the count below
            // ends short, rather than waiting on ours forever, #1585.)
            drop(tx);
            let mut mine = mine;
            for j in mine.iter_mut() {
                pose(&j.rig, &mut j.poses, &mut j.lift, j.dt, on, &j.drive, &tn, &mut j.out);
            }
            let mut back: Vec<(usize, Vec<Job>)> = vec![(0, mine)];
            for _ in 0..sent {
                match rx.recv() {
                    Ok(c) => back.push(c),
                    Err(_) => break,
                }
            }
            back.sort_by_key(|c| c.0);
            jobs = back.into_iter().flat_map(|c| c.1).collect();
        } else {
            for j in jobs.iter_mut() {
                pose(&j.rig, &mut j.poses, &mut j.lift, j.dt, on, &j.drive, &tn, &mut j.out);
            }
        }
        self.last_maths_us = t0.elapsed().as_micros() as i64;
        // Set (main thread), in the queue's order.
        let done = jobs.len() as i64;
        for j in jobs {
            if let Some(m) = self.men.get_mut(&j.id) {
                m.lift = j.lift;
            }
            if let Some(sk) = skels.get_mut(&j.id) {
                for (b, p) in j.out {
                    sk.set_bone_pose(b as i32, p.to_godot());
                }
            }
        }
        self.last_men = done;
        done
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn close_q(a: Q, b: Q) -> bool {
        (a.0 - b.0).abs() < 1e-9 && (a.1 - b.1).abs() < 1e-9 && (a.2 - b.2).abs() < 1e-9 && (a.3 - b.3).abs() < 1e-9
    }

    #[test]
    fn a_turn_round_trips_through_a_basis() {
        let q = Q::axis_angle(V3(0.3, 0.8, -0.2).normalized(), 1.1);
        assert!(close_q(B::from_q(q).rotation_q(), q));
        let r = Q::axis_angle(V3(1.0, 0.0, 0.0), 3.0); // trace < 0: the other branch
        assert!(close_q(B::from_q(r).rotation_q(), r));
    }

    #[test]
    fn a_transform_and_its_inverse_cancel() {
        let t = T { b: B::from_q(Q::axis_angle(V3(0.0, 1.0, 0.0), 0.7)), o: V3(1.0, 2.0, 3.0) };
        let i = t.mul(&t.affine_inverse());
        for r in 0..3 {
            for c in 0..3 {
                assert!((i.b.0[r][c] - if r == c { 1.0 } else { 0.0 }).abs() < 1e-12);
            }
        }
        assert!(i.o.length() < 1e-12);
    }

    #[test]
    fn slerp_ends_where_asked() {
        let q = Q::axis_angle(V3(0.0, 0.0, 1.0), 0.9);
        assert!(close_q(QI.slerp(q, 1.0), q));
        assert!(close_q(QI.slerp(q, 0.0), QI));
        let h = QI.slerp(q, 0.5);
        assert!(close_q(h, Q::axis_angle(V3(0.0, 0.0, 1.0), 0.45)));
    }

    #[test]
    fn the_quaternion_turns_a_vector_as_its_basis_does() {
        let q = Q::axis_angle(V3(0.2, -0.5, 0.9).normalized(), 2.2);
        let v = V3(0.4, -1.0, 0.25);
        let a = q.xform(v);
        let b = B::from_q(q).xform(v);
        assert!(a.sub(b).length() < 1e-12);
    }

    #[test]
    fn a_twist_bone_off_the_rig_follows_its_parent() {
        let rest = T { b: B::from_q(QI), o: V3(0.0, 0.1, 0.0) };
        let dr = vec![Dr {
            bone: 2, kind: 2, side: 2, parent: 0, child: 1, pivot: V3(0.0, 0.0, 0.0), axis: V3(0.0, 1.0, 0.0),
            hang: V3(0.0, -1.0, 0.0), share: 0.5, rest, punrest: IDENT, cunrest: IDENT,
        }];
        let rig = Rig::new(dr, vec![], 3);
        assert_eq!(rig.reads, vec![0, 1]);
        let mut poses = vec![IDENT; 3];
        poses[0] = T { b: IDENT.b, o: V3(1.0, 0.0, 0.0) };
        // The child turned about the twist's axis: the bone takes half of it.
        poses[1] = T { b: B::from_q(Q::axis_angle(V3(0.0, 1.0, 0.0), 0.8)), o: V3(0.0, 0.0, 0.0) };
        let mut out = Vec::new();
        let mut lift = vec![(0.0, 0.0)];
        pose(&rig, &mut poses, &mut lift, 1.0 / 60.0, true, &Drive::NONE, &Tn([0.0; 9]), &mut out);
        assert_eq!(out.len(), 1);
        let got = out[0].1.b.rotation_q();
        assert!(close_q(got, Q::axis_angle(V3(0.0, 1.0, 0.0), 0.4)));
        assert!(out[0].1.o.sub(V3(1.0, 0.1, 0.0)).length() < 1e-12);
    }
}
