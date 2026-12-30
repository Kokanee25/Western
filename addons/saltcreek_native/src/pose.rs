//! A man's pose native (sixty-people step 15, #1714): `PoseCore`, `HumanBody.pose_core`.
//!
//! For a man wholly on his library clip (`HumanBody._pose_native_ok`), the part of his pose's maths
//! that was most of its time: the clip's sample at the time his script chose (`LibraryMotion.plan`),
//! his arm swing about the clip's means, the cross-fade from the clip before, the clavicles' channels
//! (`LibraryMotion.frame`), then the per-joint loop of `HumanBody._pose_joints` (each joint's goal,
//! its blend into his pose now, the flinch's spring, the breath on his chest), and the writes of
//! `HumanBody._pose_writes_lib` (the clip's joints set to its turns with his flinch and leans on
//! top; the others to the pose's, set only if they moved). The same maths as the script's, written
//! out in `f32` as Godot does it (core/math/quaternion.cpp, vector3.h), so the man is the same.
//!
//! His state while the native has him (`enter` .. `leave`): his pose now, his flinches, what each
//! joint was last set to, the clip's last frame and the one it crosses from. Script that reads or
//! changes any of it hands him back first (`HumanBody._pose_unlive`). Everything is called on the
//! main thread: his choices are made on the workers (`prepare`), the maths here in one call after
//! (`run`), his writes in his tick (`write`).

use godot::classes::Node3D;
use godot::prelude::*;
use std::collections::HashMap;

/// The clips' channels: LibraryMotion.ALL's 17, then the clavicles'.
const CH: usize = 19;
const NAMES: [&str; CH] = [
    "pelvis", "abdomen", "chest", "neck", "head", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r",
    "upper_arm_l", "forearm_l", "hand_l", "upper_arm_r", "forearm_r", "hand_r", "clavicle_r", "clavicle_l",
];
/// Each clavicle channel and its side's upper arm (LibraryMotion.CLAVICLE_ARM, in its order).
const CLAV: [(usize, usize); 2] = [(17, 14), (18, 11)];
const CHEST: i32 = 2;
const UPPER_ARM_R: i32 = 14;
const CMP_EPSILON: f32 = 0.00001;

/// A Quaternion as Godot keeps it (real_t: f32).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Qf {
    pub x: f32,
    pub y: f32,
    pub z: f32,
    pub w: f32,
}

/// Math::acos as Godot's (clamped).
fn acosf(v: f32) -> f32 {
    if v < -1.0 {
        std::f32::consts::PI
    } else if v > 1.0 {
        0.0
    } else {
        v.acos()
    }
}

impl Qf {
    pub fn from_godot(q: Quaternion) -> Qf {
        Qf { x: q.x, y: q.y, z: q.z, w: q.w }
    }
    pub fn to_godot(self) -> Quaternion {
        Quaternion::new(self.x, self.y, self.z, self.w)
    }
    fn dot(self, o: Qf) -> f32 {
        self.x * o.x + self.y * o.y + self.z * o.z + self.w * o.w
    }
    fn neg(self) -> Qf {
        Qf { x: -self.x, y: -self.y, z: -self.z, w: -self.w }
    }
    fn inverse(self) -> Qf {
        Qf { x: -self.x, y: -self.y, z: -self.z, w: self.w }
    }
    /// `*this / length()`: Quaternion's `operator/=` multiplies by the reciprocal.
    fn normalized(self) -> Qf {
        let l = self.dot(self).sqrt();
        let r = 1.0 / l;
        Qf { x: self.x * r, y: self.y * r, z: self.z * r, w: self.w * r }
    }
    /// Quaternion::operator*=.
    pub fn mul(self, q: Qf) -> Qf {
        let (x, y, z, w) = (self.x, self.y, self.z, self.w);
        Qf {
            x: w * q.x + x * q.w + y * q.z - z * q.y,
            y: w * q.y + y * q.w + z * q.x - x * q.z,
            z: w * q.z + z * q.w + x * q.y - y * q.x,
            w: w * q.w - x * q.x - y * q.y - z * q.z,
        }
    }
    /// Quaternion::slerp (its weights worked out in double where the C++ promotes them).
    pub fn slerp(self, to: Qf, weight: f32) -> Qf {
        let mut cosom = self.dot(to);
        let to1 = if cosom < 0.0 {
            cosom = -cosom;
            to.neg()
        } else {
            to
        };
        let (s0, s1) = if 1.0 - cosom > CMP_EPSILON {
            let omega = acosf(cosom);
            let sinom = omega.sin();
            let s0 = (((1.0 - weight as f64) * omega as f64).sin() / sinom as f64) as f32;
            let s1 = (weight * omega).sin() / sinom;
            (s0, s1)
        } else {
            (1.0 - weight, weight)
        };
        Qf {
            x: s0 * self.x + s1 * to1.x,
            y: s0 * self.y + s1 * to1.y,
            z: s0 * self.z + s1 * to1.z,
            w: s0 * self.w + s1 * to1.w,
        }
    }
    fn get_angle(self) -> f32 {
        2.0 * acosf(self.w)
    }
    fn get_axis(self) -> [f32; 3] {
        if self.w.abs() > 1.0 - CMP_EPSILON {
            return [self.x, self.y, self.z];
        }
        let r = 1.0 / (1.0 - self.w * self.w).sqrt();
        [self.x * r, self.y * r, self.z * r]
    }
    /// Quaternion(axis, angle).
    fn axis_angle(a: [f32; 3], angle: f32) -> Qf {
        let d = (a[0] * a[0] + a[1] * a[1] + a[2] * a[2]).sqrt();
        if d == 0.0 {
            return Qf { x: 0.0, y: 0.0, z: 0.0, w: 0.0 };
        }
        let sin_a = (angle * 0.5).sin();
        let cos_a = (angle * 0.5).cos();
        let s = sin_a / d;
        Qf { x: a[0] * s, y: a[1] * s, z: a[2] * s, w: cos_a }
    }
    /// Quaternion::from_euler (YXZ).
    pub fn from_euler(e: [f32; 3]) -> Qf {
        let (h1, h2, h3) = (e[1] * 0.5, e[0] * 0.5, e[2] * 0.5);
        let (c1, s1) = (h1.cos(), h1.sin());
        let (c2, s2) = (h2.cos(), h2.sin());
        let (c3, s3) = (h3.cos(), h3.sin());
        Qf {
            x: s1 * c2 * s3 + c1 * s2 * c3,
            y: s1 * c2 * c3 - c1 * s2 * s3,
            z: -s1 * s2 * c3 + c1 * c2 * s3,
            w: s1 * s2 * s3 + c1 * c2 * c3,
        }
    }
}

/// Vector3::normalized.
fn v_normalized(v: [f32; 3]) -> [f32; 3] {
    let l2 = v[0] * v[0] + v[1] * v[1] + v[2] * v[2];
    if l2 == 0.0 {
        return [0.0, 0.0, 0.0];
    }
    let l = l2.sqrt();
    [v[0] / l, v[1] / l, v[2] / l]
}

/// smoothstep(0, 1, x) in double.
fn smooth01(x: f64) -> f64 {
    let s = x.clamp(0.0, 1.0);
    s * s * (3.0 - 2.0 * s)
}

/// His arm swing: the clip's turn about its mean, `k` times as far (LibraryMotion.frame).
fn swing(q: Qf, mean: Qf, k: f64) -> Qf {
    let d = mean.inverse().mul(q).normalized();
    let ang = d.get_angle();
    if (ang as f64) > 1e-4 {
        mean.mul(Qf::axis_angle(v_normalized(d.get_axis()), (ang as f64 * k) as f32)).normalized()
    } else {
        q
    }
}

/// A clip: its frames' turns by channel, which channels each frame has, and its arm means.
pub struct Clip {
    pub fps: f64,
    pub frames: Vec<[Option<Qf>; CH]>,
    pub means: [Option<Qf>; CH],
}

impl Clip {
    /// MotionClip._at: [first sample, the next, how far between].
    fn at(&self, t: f64) -> (usize, usize, f64) {
        let n = self.frames.len();
        if n == 0 {
            return (0, 0, 0.0);
        }
        let f = (t * self.fps).clamp(0.0, (n - 1) as f64);
        let i0 = (f as i64 as usize).min(n - 1);
        let i1 = (i0 + 1).min(n - 1);
        (i0, i1, f - i0 as f64)
    }
}

/// A man's tick for `run` (`HumanBody._pose_native_job`).
#[derive(Clone, Default)]
pub struct Job {
    pub clip: usize,
    pub at: f64,
    pub mask: u32,
    pub arm_k: f64,
    pub means: bool,
    pub xf: f64,
    pub switched: bool,
    pub delta: f64,
    pub blend: f64,
    pub pose: usize,
    pub aim: f64,
    pub chest: f64,
    pub leans: Vec<[f32; 3]>,
}

/// A man's state while the native has him.
pub struct Man {
    pub ch: Vec<i32>,
    sids: Vec<StringName>,
    pivots: Vec<Option<Gd<Node3D>>>,
    pub now: Vec<Option<[f32; 3]>>,
    pub fl: Vec<Option<([f32; 3], [f32; 3])>>,
    rec: Vec<Option<(Vector3, Transform3D)>>,
    pub last: [Option<Qf>; CH],
    pub from: [Option<Qf>; CH],
    pub frame: [Option<Qf>; CH],
    pub clav_k: [Option<f64>; 2],
    pub rots: Vec<[f32; 3]>,
    pub ran: bool,
    job: Option<Job>,
}

fn add3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] {
    [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
}

/// LibraryMotion.frame: the clip's frame for his mask at the job's time, his arm swing, the
/// cross-fade, the clavicles; `man.last` and `man.clav_k` after it.
pub fn frame(man: &mut Man, c: &Clip, j: &Job) {
    if j.switched {
        man.from = man.last;
    }
    let (i0, i1, a) = c.at(j.at);
    let w = a as f32;
    let f0 = &c.frames[i0];
    let f1 = &c.frames[i1];
    let sample = |k: usize| -> Option<Qf> { f0[k].map(|q0| q0.slerp(f1[k].unwrap_or(q0), w)) };
    let mut out: [Option<Qf>; CH] = [None; CH];
    let xs = smooth01(j.xf) as f32;
    for k in 0..17 {
        if j.mask & (1 << k) == 0 {
            continue;
        }
        let Some(mut q) = sample(k) else { continue };
        if j.means {
            if let Some(mean) = c.means[k] {
                q = swing(q, mean, j.arm_k);
            }
        }
        if j.xf < 1.0 {
            if let Some(fq) = man.from[k] {
                q = fq.slerp(q, xs);
            }
        }
        out[k] = Some(q);
    }
    let s = if j.xf < 1.0 { smooth01(j.xf) } else { 1.0 };
    let mut ck = [None; 2];
    for (n, &(cid, arm)) in CLAV.iter().enumerate() {
        let has_new = f0[cid].is_some() && j.mask & (1 << arm) != 0;
        let has_old = s < 1.0 && man.from[cid].is_some();
        if !has_new && !has_old {
            continue;
        }
        let mut q = Qf { x: 0.0, y: 0.0, z: 0.0, w: 1.0 };
        if has_new {
            q = sample(cid).unwrap();
            if j.means {
                if let Some(mean) = c.means[cid] {
                    q = swing(q, mean, j.arm_k);
                }
            }
        }
        if has_new && has_old {
            q = man.from[cid].unwrap().slerp(q, s as f32);
            ck[n] = Some(1.0);
        } else if has_new {
            ck[n] = Some(s);
        } else {
            q = man.from[cid].unwrap();
            ck[n] = Some(1.0 - s);
        }
        out[cid] = Some(q);
    }
    man.clav_k = ck;
    man.last = out;
    man.frame = out;
}

/// HumanBody._pose_joints for a man on his clip: each joint's goal, its blend, the flinch's spring,
/// the breath on his chest, into `man.rots`.
pub fn joints(man: &mut Man, goals: &[[f32; 3]; 17], j: &Job) {
    let n = man.ch.len();
    man.rots.resize(n, [0.0; 3]);
    let blend = j.blend as f32;
    let leans = j.leans.len() == n;
    for i in 0..n {
        let ch = man.ch[i];
        let mut goal = if ch >= 0 && (ch as usize) < 17 { goals[ch as usize] } else { [0.0; 3] };
        if leans {
            goal = add3(goal, j.leans[i]);
        }
        if ch == UPPER_ARM_R {
            goal[0] = (goal[0] as f64 + j.aim) as f32;
        }
        let was = man.now[i].unwrap_or(goal);
        let now = [
            was[0] + (goal[0] - was[0]) * blend,
            was[1] + (goal[1] - was[1]) * blend,
            was[2] + (goal[2] - was[2]) * blend,
        ];
        man.now[i] = Some(now);
        let off = match &mut man.fl[i] {
            None => {
                if j.delta > 0.0 {
                    man.fl[i] = Some(([0.0; 3], [0.0; 3]));
                }
                [0.0; 3]
            }
            Some((o, v)) => {
                if j.delta > 0.0 && (*o != [0.0; 3] || *v != [0.0; 3]) {
                    // In steps of a thirtieth of a second at most (HumanBody.FLINCH_STEP: stepped
                    // once over a far man's 0.133 s tick the spring grew instead of dying away).
                    let n = ((j.delta * 30.0 - 0.001).ceil() as i64).max(1);
                    let h = (j.delta / n as f64) as f32;
                    for _ in 0..n {
                        for k in 0..3 {
                            v[k] += (-o[k] * 220.0 - v[k] * 18.0) * h;
                        }
                        for k in 0..3 {
                            o[k] += v[k] * h;
                        }
                    }
                }
                *o
            }
        };
        let mut rot = add3(now, off);
        if ch == CHEST {
            rot[0] = (rot[0] as f64 + j.chest) as f32;
        }
        man.rots[i] = rot;
    }
}

fn v3(v: Vector3) -> [f32; 3] {
    [v.x, v.y, v.z]
}

fn gv(v: [f32; 3]) -> Vector3 {
    Vector3::new(v[0], v[1], v[2])
}

/// HumanBody's handle on the native pose (`HumanBody.pose_core`): one for every man.
#[derive(GodotClass)]
#[class(base = RefCounted, init)]
pub struct PoseCore {
    base: Base<RefCounted>,
    clips: Vec<Clip>,
    poses: Vec<[[f32; 3]; 17]>,
    men: HashMap<i64, Man>,
    next: i64,
    queued: Vec<i64>,
    names: Vec<StringName>,
    /// The last run's men.
    #[var]
    last_men: i64,
}

impl PoseCore {
    fn names(&mut self) -> &Vec<StringName> {
        if self.names.is_empty() {
            self.names = NAMES.iter().map(|s| StringName::from(*s)).collect();
        }
        &self.names
    }

    fn qdict(&mut self, qs: &[Option<Qf>; CH]) -> VarDictionary {
        let names = self.names().clone();
        let mut d = VarDictionary::new();
        for k in 0..CH {
            if let Some(q) = qs[k] {
                d.set(&names[k].to_variant(), &q.to_godot().to_variant());
            }
        }
        d
    }

    fn read_qs(&mut self, d: &VarDictionary) -> [Option<Qf>; CH] {
        let names = self.names().clone();
        let mut out = [None; CH];
        for k in 0..CH {
            if let Some(v) = d.get(&names[k].to_variant()) {
                if let Ok(q) = v.try_to::<Quaternion>() {
                    out[k] = Some(Qf::from_godot(q));
                }
            }
        }
        out
    }
}

#[godot_api]
impl PoseCore {
    /// A library clip (`LibraryMotion.preload_clips`): its frames, 4 floats a channel a frame in
    /// NAMES' order, `has` a byte a channel a frame; its arm means likewise (one frame). Its index.
    #[func]
    fn add_clip(&mut self, fps: f64, frames: PackedFloat32Array, has: PackedByteArray, means: PackedFloat32Array,
            means_has: PackedByteArray) -> i64 {
        let (f, h) = (frames.as_slice(), has.as_slice());
        let n = h.len() / CH;
        if f.len() != n * CH * 4 || means.len() != CH * 4 || means_has.len() != CH {
            return -1;
        }
        let q = |s: &[f32], k: usize| Qf { x: s[k * 4], y: s[k * 4 + 1], z: s[k * 4 + 2], w: s[k * 4 + 3] };
        let mut fr = Vec::with_capacity(n);
        for i in 0..n {
            let mut one = [None; CH];
            for k in 0..CH {
                if h[i * CH + k] != 0 {
                    one[k] = Some(q(&f[i * CH * 4..], k));
                }
            }
            fr.push(one);
        }
        let (m, mh) = (means.as_slice(), means_has.as_slice());
        let mut mq = [None; CH];
        for k in 0..CH {
            if mh[k] != 0 {
                mq[k] = Some(q(m, k));
            }
        }
        self.clips.push(Clip { fps, frames: fr, means: mq });
        (self.clips.len() - 1) as i64
    }

    #[func]
    fn clip_count(&self) -> i64 {
        self.clips.len() as i64
    }

    /// A pose's goals (`HumanBody.POSES`), 17 in NAMES' order (degrees). Its index.
    #[func]
    fn add_pose(&mut self, goals: PackedVector3Array) -> i64 {
        let mut g = [[0.0f32; 3]; 17];
        for (k, v) in goals.as_slice().iter().enumerate().take(17) {
            g[k] = v3(*v);
        }
        self.poses.push(g);
        (self.poses.len() - 1) as i64
    }

    /// Him into the native's care: his joints (`pivots`' order: their names, channels, nodes) and
    /// his state as the script has it. His id.
    #[func]
    fn enter(&mut self, sids: VarArray, ch: PackedInt32Array, pivots: VarArray, pose_now: VarDictionary,
            flinch: VarDictionary, pose_set: VarDictionary, last: VarDictionary, from: VarDictionary) -> i64 {
        let sids: Vec<StringName> = sids.iter_shared().map(|v| v.try_to::<StringName>().unwrap_or_default()).collect();
        let n = sids.len();
        let pivots: Vec<Option<Gd<Node3D>>> = pivots.iter_shared().map(|v| v.try_to::<Gd<Node3D>>().ok()).collect();
        let mut man = Man {
            ch: ch.as_slice().to_vec(),
            sids,
            pivots,
            now: vec![None; n],
            fl: vec![None; n],
            rec: vec![None; n],
            last: [None; CH],
            from: [None; CH],
            frame: [None; CH],
            clav_k: [None; 2],
            rots: vec![[0.0; 3]; n],
            ran: false,
            job: None,
        };
        if man.ch.len() != n || man.pivots.len() != n {
            return -1;
        }
        for i in 0..n {
            let key = man.sids[i].to_variant();
            if let Some(v) = pose_now.get(&key) {
                if let Ok(v) = v.try_to::<Vector3>() {
                    man.now[i] = Some(v3(v));
                }
            }
            if let Some(v) = flinch.get(&key) {
                if let Ok(a) = v.try_to::<VarArray>() {
                    if a.len() >= 2 {
                        let o = a.at(0).try_to::<Vector3>().unwrap_or(Vector3::ZERO);
                        let w = a.at(1).try_to::<Vector3>().unwrap_or(Vector3::ZERO);
                        man.fl[i] = Some((v3(o), v3(w)));
                    }
                }
            }
            if let Some(v) = pose_set.get(&key) {
                if let Ok(a) = v.try_to::<VarArray>() {
                    if a.len() >= 2 {
                        let r = a.at(0).try_to::<Vector3>().unwrap_or(Vector3::new(f32::INFINITY, 0.0, 0.0));
                        if r.x.is_finite() {
                            let t = a.at(1).try_to::<Transform3D>().unwrap_or(Transform3D::IDENTITY);
                            man.rec[i] = Some((r, t));
                        }
                    }
                }
            }
        }
        man.last = self.read_qs(&last);
        man.from = self.read_qs(&from);
        let id = self.next;
        self.next += 1;
        self.men.insert(id, man);
        id
    }

    /// Him back to the script: {now, flinch, set: his joints' (by name, as the script keeps them),
    /// last, from, clav_k: his clip's, rots and frame: his last tick's maths (`ran`)}.
    #[func]
    fn leave(&mut self, id: i64) -> VarDictionary {
        let mut out = VarDictionary::new();
        let Some(man) = self.men.remove(&id) else { return out };
        self.queued.retain(|q| *q != id);
        let (mut now, mut fl, mut set) = (VarDictionary::new(), VarDictionary::new(), VarDictionary::new());
        let not_set = {
            let mut a = VarArray::new();
            a.push(&Vector3::new(f32::INFINITY, f32::INFINITY, f32::INFINITY).to_variant());
            a.push(&Transform3D::IDENTITY.to_variant());
            a
        };
        let mut rots = PackedVector3Array::new();
        for i in 0..man.sids.len() {
            let key = man.sids[i].to_variant();
            if let Some(v) = man.now[i] {
                now.set(&key, &gv(v).to_variant());
            }
            if let Some((o, w)) = man.fl[i] {
                let mut a = VarArray::new();
                a.push(&gv(o).to_variant());
                a.push(&gv(w).to_variant());
                fl.set(&key, &a.to_variant());
            }
            match man.rec[i] {
                Some((r, t)) => {
                    let mut a = VarArray::new();
                    a.push(&r.to_variant());
                    a.push(&t.to_variant());
                    set.set(&key, &a.to_variant());
                }
                None => set.set(&key, &not_set.duplicate_shallow().to_variant()),
            }
            rots.push(gv(man.rots[i]));
        }
        let names = self.names().clone();
        let mut ck = VarDictionary::new();
        for (n, &(cid, _)) in CLAV.iter().enumerate() {
            if let Some(k) = man.clav_k[n] {
                ck.set(&names[cid].to_variant(), &k.to_variant());
            }
        }
        out.set(&"now".to_variant(), &now.to_variant());
        out.set(&"flinch".to_variant(), &fl.to_variant());
        out.set(&"set".to_variant(), &set.to_variant());
        out.set(&"last".to_variant(), &self.qdict(&man.last).to_variant());
        out.set(&"from".to_variant(), &self.qdict(&man.from).to_variant());
        out.set(&"clav_k".to_variant(), &ck.to_variant());
        out.set(&"rots".to_variant(), &rots.to_variant());
        out.set(&"frame".to_variant(), &self.qdict(&man.frame).to_variant());
        out.set(&"ran".to_variant(), &man.ran.to_variant());
        out
    }

    #[func]
    fn count(&self) -> i64 {
        self.men.len() as i64
    }

    /// Him for the next `run`: `args` (HumanBody._pose_native_job: clip, at, mask, arm_k, means,
    /// xf, switched, delta, blend, pose, aim, chest), `leans` his joints' leans (empty: none).
    /// False if he isn't here or the clip or pose isn't.
    #[func]
    fn queue(&mut self, id: i64, args: PackedFloat64Array, leans: PackedVector3Array) -> bool {
        let a = args.as_slice();
        if a.len() < 12 {
            return false;
        }
        let (clip, pose) = (a[0] as usize, a[9] as usize);
        if clip >= self.clips.len() || pose >= self.poses.len() {
            return false;
        }
        let Some(man) = self.men.get_mut(&id) else { return false };
        man.job = Some(Job {
            clip,
            at: a[1],
            mask: a[2] as u32,
            arm_k: a[3],
            means: a[4] != 0.0,
            xf: a[5],
            switched: a[6] != 0.0,
            delta: a[7],
            blend: a[8],
            pose,
            aim: a[10],
            chest: a[11],
            leans: leans.as_slice().iter().map(|v| v3(*v)).collect(),
        });
        self.queued.push(id);
        true
    }

    /// Every queued man's frame and joints worked out. How many.
    #[func]
    fn run(&mut self) -> i64 {
        let ids = std::mem::take(&mut self.queued);
        let mut n = 0;
        for id in ids {
            let Some(man) = self.men.get_mut(&id) else { continue };
            let Some(j) = man.job.take() else { continue };
            frame(man, &self.clips[j.clip], &j);
            joints(man, &self.poses[j.pose], &j);
            man.ran = true;
            n += 1;
        }
        self.last_men = n;
        n
    }

    /// His joints set from his last `run` (`leans` his joints' leans now; empty: none). Gives back
    /// [his clip's frame (name -> Quaternion), its clavicles' shares, the joints set].
    #[func]
    fn write(&mut self, id: i64, leans: PackedVector3Array) -> VarArray {
        let mut out = VarArray::new();
        let mut writes = 0i64;
        let Some(man) = self.men.get_mut(&id) else { return out };
        let lv = leans.as_slice();
        let use_leans = lv.len() == man.ch.len();
        let deg = (std::f64::consts::PI / 180.0) as f32;
        for i in 0..man.ch.len() {
            let Some(pv) = man.pivots[i].as_mut() else { continue };
            if !pv.is_instance_valid() {
                continue;
            }
            let ch = man.ch[i];
            let lq = if ch >= 0 { man.frame[ch as usize] } else { None };
            if let Some(lq) = lq {
                man.rec[i] = None;
                let mut lx = man.fl[i].map(|f| f.0).unwrap_or([0.0; 3]);
                if use_leans {
                    lx = add3(lx, v3(lv[i]));
                }
                let q = if lx == [0.0; 3] { lq } else { lq.mul(Qf::from_euler([lx[0] * deg, lx[1] * deg, lx[2] * deg])) };
                pv.set_quaternion(q.to_godot());
                writes += 1;
                continue;
            }
            let rot = gv(man.rots[i]);
            let moved = match &man.rec[i] {
                None => true,
                Some((r, t)) => *r != rot || *t != pv.get_transform(),
            };
            if moved {
                pv.set_rotation_degrees(rot);
                writes += 1;
                man.rec[i] = Some((rot, pv.get_transform()));
            }
        }
        let frame = man.frame;
        let clav_k = man.clav_k;
        let names = self.names().clone();
        let mut ck = VarDictionary::new();
        for (n, &(cid, _)) in CLAV.iter().enumerate() {
            if let Some(k) = clav_k[n] {
                ck.set(&names[cid].to_variant(), &k.to_variant());
            }
        }
        out.push(&self.qdict(&frame).to_variant());
        out.push(&ck.to_variant());
        out.push(&writes.to_variant());
        out
    }

    /// Quaternion.from_euler as the writes do it (the tests hold it to Godot's).
    #[func]
    fn euler_quat(e: Vector3) -> Quaternion {
        Qf::from_euler(v3(e)).to_godot()
    }

    /// Quaternion.slerp as the frame does it (the tests hold it to Godot's).
    #[func]
    fn slerp_quat(a: Quaternion, b: Quaternion, w: f64) -> Quaternion {
        Qf::from_godot(a).slerp(Qf::from_godot(b), w as f32).to_godot()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn q(x: f32, y: f32, z: f32, w: f32) -> Qf {
        Qf { x, y, z, w }.normalized()
    }

    #[test]
    fn slerp_ends_where_asked() {
        let a = q(0.1, 0.2, 0.3, 0.9);
        let b = q(-0.3, 0.1, 0.2, 0.8);
        let s0 = a.slerp(b, 0.0);
        let s1 = a.slerp(b, 1.0);
        assert!((s0.dot(a) - 1.0).abs() < 1e-5);
        assert!((s1.dot(b) - 1.0).abs() < 1e-5);
    }

    #[test]
    fn a_swing_of_one_is_the_clip() {
        let mean = q(0.1, 0.0, 0.2, 0.95);
        let t = q(0.3, -0.1, 0.1, 0.9);
        let s = swing(t, mean, 1.0);
        assert!((s.dot(t).abs() - 1.0).abs() < 1e-4);
    }

    #[test]
    fn euler_of_one_axis_is_its_turn() {
        let e = Qf::from_euler([0.5, 0.0, 0.0]);
        let a = Qf::axis_angle([1.0, 0.0, 0.0], 0.5);
        assert!((e.dot(a) - 1.0).abs() < 1e-6);
    }
}
