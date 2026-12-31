//! Holds the Rust structure core (`saltcreek-sim`, module `western`) to what Godot did with one
//! building of today's main (tools/structure_core/capture.gd wrote the folder this reads).
//! The core's own example (`western_scale`) asserts the Occidental's counts as they were in build
//! 9079 and stops at the first difference; this counts every difference and goes on, so a building
//! the core has never seen gets a whole report. Nothing recorded drives the core: it's given the
//! intact building, the rays, the ids to release, and the random state.
//!
//!   cargo run --release -- build/structure_core/barber [report.json]
use glam::{Mat3, Vec3};
use saltcreek_sim::{
    western::{Building, Instance},
    Ray,
};
use serde_json::{json, Map, Value};
use std::{
    collections::{BTreeMap, BTreeSet, HashMap, HashSet},
    path::{Path, PathBuf},
    time::Instant,
};

fn vec3(v: &Value) -> Vec3 {
    Vec3::new(num(&v[0]) as f32, num(&v[1]) as f32, num(&v[2]) as f32)
}
fn num(v: &Value) -> f64 {
    v.as_f64().unwrap_or(f64::NAN)
}
fn rotation(v: &Value) -> Mat3 {
    let a = &v["basis"];
    Mat3::from_cols(vec3(&a[0]), vec3(&a[1]), vec3(&a[2]))
}
fn read(dir: &Path, name: &str) -> Value {
    let bytes = std::fs::read(dir.join(name)).unwrap_or_else(|_| panic!("missing {name}"));
    serde_json::from_slice(&bytes).unwrap()
}

/// What the importer refuses, counted, and the rows changed so that it reads the rest: a member it
/// has no notion of is still in the building, so leaving it out would change every load under it.
fn prepare(rows: &mut Vec<Value>, graph: &mut Value, mat: &Value) -> Value {
    let mut counts: BTreeMap<&str, usize> = BTreeMap::new();
    let mut by_kind: BTreeMap<String, BTreeMap<String, usize>> = BTreeMap::new();
    let mut note = |what: &'static str, kind: &str, counts: &mut BTreeMap<&str, usize>| {
        *counts.entry(what).or_default() += 1;
        *by_kind
            .entry(what.into())
            .or_default()
            .entry(kind.into())
            .or_default() += 1;
    };
    let identity = json!({"basis":[[1.0,0.0,0.0],[0.0,1.0,0.0],[0.0,0.0,1.0]],"p":[0.0,0.0,0.0]});
    let stack: HashMap<String, f64> = rows
        .iter()
        .map(|r| (r["id"].as_str().unwrap().to_string(), num(&r["stack_key"])))
        .collect();
    for r in rows.iter_mut() {
        let kind = r["kind"].as_str().unwrap().to_string();
        let shapes = r["colliders"].as_array().cloned().unwrap_or_default();
        let plain = shapes.len() == 1
            && shapes[0]["shape"] == "BoxShape3D"
            && shapes[0]["disabled"] == false
            && vec3(&shapes[0]["local"]["p"]) == Vec3::ZERO
            && rotation(&shapes[0]["local"]) == Mat3::IDENTITY;
        if !plain {
            let what = if shapes.is_empty() {
                "no collider"
            } else if shapes.len() > 1 {
                "more than one collider"
            } else if shapes[0]["shape"] != "BoxShape3D" {
                "a collider that isn't a box"
            } else if shapes[0]["disabled"] == true {
                "a disabled collider"
            } else {
                "a collider moved or turned in its member"
            };
            note(what, &kind, &mut counts);
            r["colliders"] =
                json!([{"shape":"BoxShape3D","local":identity,"size":r["size"],"disabled":false}]);
        } else if (vec3(&shapes[0]["size"]) - vec3(&r["size"])).abs().max_element() > 1e-6 {
            note("a collider not its member's size (kept)", &kind, &mut counts);
        }
        if num(&r["extra_load_N"]) != 0. || !r["extra_points"].as_array().unwrap().is_empty() {
            note("an extra load (set to none)", &kind, &mut counts);
            r["extra_load_N"] = json!(0.0);
            r["extra_points"] = json!([]);
        }
        if num(&r["section_left"]) != 1. || r["broken"] == true || r["holes"] != json!([]) {
            note("damage as built (set to none)", &kind, &mut counts);
            r["section_left"] = json!(1.0);
            r["broken"] = json!(false);
            r["holes"] = json!([]);
        }
        if r["masonry"] == true {
            note("masonry (the core has only timber's rules)", &kind, &mut counts);
        }
        let frame = rotation(&r["transform"]);
        if !(frame.transpose() * frame).abs_diff_eq(Mat3::IDENTITY, 1e-5) {
            note("a basis that isn't square (made so)", &kind, &mut counts);
            let x = frame.x_axis.normalize();
            let y = (frame.y_axis - x * x.dot(frame.y_axis)).normalize();
            let z = x.cross(y);
            r["transform"]["basis"] = json!([x.to_array(), y.to_array(), z.to_array()]);
        }
        let wood = r["wood"].as_str().unwrap();
        if mat["wood_parameters"][wood].as_object().map_or(true, Map::is_empty) {
            note("a material with no timber numbers", &kind, &mut counts);
        }
    }
    // A support on its member's own rung or above it: the importer stops there.
    let mut wrong = 0;
    let mut twice = 0;
    let mut seen = HashSet::new();
    for e in graph["rests_on"].as_array().unwrap() {
        let (u, l) = (e["from"].as_str().unwrap(), e["to"].as_str().unwrap());
        if stack[l] >= stack[u] {
            wrong += 1;
        }
        if !seen.insert((u.to_string(), l.to_string())) {
            twice += 1;
        }
    }
    let floating = rows
        .iter()
        .filter(|r| r["grounded"] == false)
        .filter(|r| {
            let id = r["id"].as_str().unwrap();
            !graph["rests_on"]
                .as_array()
                .unwrap()
                .iter()
                .any(|e| e["from"] == id)
        })
        .count();
    json!({"changed": counts, "by_kind": by_kind, "supports_not_below": wrong,
        "rests_twice_on_one": twice, "floating": floating})
}

struct Run<'a> {
    b: &'a Building,
    out: Map<String, Value>,
}

impl Run<'_> {
    fn loads(&mut self, h: &Instance, loads: &Value, rows: &[Value]) {
        let kinds: HashMap<&str, &str> = rows
            .iter()
            .map(|r| (r["id"].as_str().unwrap(), r["kind"].as_str().unwrap()))
            .collect();
        let (mut ground, mut worst_load, mut worst_util) = (0., 0_f64, 0_f64);
        let (mut off_load, mut off_util) = (0, 0);
        let mut by_kind: BTreeMap<&str, (usize, f64, f64)> = BTreeMap::new();
        let mut worst: Vec<(f64, String)> = vec![];
        for i in 0..self.b.len() {
            let id = self.b.id(i);
            let exp = &loads["members"][id];
            let (load, u) = h.load(i);
            if self.b.grounded(i) {
                ground += load;
            }
            let dl = (load - num(&exp["load_N"])).abs();
            let du = (u - num(&exp["utilisation"])).abs();
            worst_load = worst_load.max(dl);
            worst_util = worst_util.max(du);
            if dl >= 1e-4 || !dl.is_finite() {
                off_load += 1;
            }
            if du >= 1e-6 || !du.is_finite() {
                off_util += 1;
                let e = by_kind.entry(kinds[id]).or_default();
                e.0 += 1;
                e.1 = e.1.max(du);
                worst.push((du, format!("{id}: core {u:.6}, Godot {:.6}", num(&exp["utilisation"]))));
            }
            if dl >= 1e-4 {
                let e = by_kind.entry(kinds[id]).or_default();
                e.2 = e.2.max(dl);
            }
        }
        worst.sort_by(|a, b| b.0.total_cmp(&a.0));
        let kinds: Map<String, Value> = by_kind
            .into_iter()
            .map(|(k, (n, du, dl))| (k.into(), json!({"util_off": n, "worst_util": du, "worst_load_N": dl})))
            .collect();
        self.out.insert(
            "loads".into(),
            json!({"members": self.b.len(), "ground_core_N": ground, "ground_godot_N": loads["ground_load_N"],
                "worst_load_N": worst_load, "worst_util": worst_util, "load_off": off_load, "util_off": off_util,
                "by_kind": kinds, "worst": worst.iter().take(6).map(|w| w.1.clone()).collect::<Vec<_>>()}),
        );
    }

    fn shots(&mut self, intact: &Instance, rays: &[Ray], shots: &Value, after: &Value) {
        let mut h = intact.clone();
        let mut worst = 0_u128;
        let mut skipped = vec![];
        for t in 0..246 {
            let fire = if t % 36 == 0 { rays.get(t / 36).copied() } else { None };
            // The core flies one ball at a time and stops there if a second is asked for.
            let fire = if fire.is_some() && h.in_flight() {
                skipped.push(t / 36);
                None
            } else {
                fire
            };
            let before = Instant::now();
            h.step(fire);
            worst = worst.max(before.elapsed().as_nanos());
        }
        // A ball at a time: the core's hits and Godot's, in order, as far as the ball meets only this
        // building's timber. Past glass, a glance or something else in its way (a prop, the walk)
        // the ball isn't the core's any more, and the rest of its flight isn't held to it.
        let commands = shots["commands"].as_array().unwrap();
        let (mut balls_same, mut matched, mut differing, mut godot_hits) = (0, 0, 0, 0);
        let mut left: BTreeMap<String, usize> = BTreeMap::new();
        let mut differences: Vec<String> = vec![];
        let (mut d_entry, mut d_exit, mut d_j) = (0_f32, 0_f32, 0_f64);
        for (i, c) in commands.iter().enumerate() {
            let lo = (i * 36) as u32;
            let core: Vec<_> = h.impacts().iter().filter(|x| x.tick > lo && x.tick <= lo + 36).collect();
            let godot = c["hits"].as_array().unwrap();
            godot_hits += godot.iter().filter(|r| r["ours"] == true).count();
            let mut same = true;
            let mut k = 0;
            for r in godot {
                let why = if r["ours"] == false {
                    Some(if r["structure"].as_str().is_some_and(|s| !s.is_empty()) {
                        "a prop or another structure".to_string()
                    } else {
                        format!("{} (not a member)", r["collider"].as_str().unwrap_or("?"))
                    })
                } else if r["kind"] == "glass" {
                    Some("glass".to_string())
                } else if r["ricochet"] == true {
                    Some("a glance (ricochet)".to_string())
                } else {
                    None
                };
                if let Some(why) = why {
                    *left.entry(why).or_default() += 1;
                    same = false;
                    k = usize::MAX;
                    break;
                }
                let Some(hit) = core.get(k) else {
                    differences.push(format!("ball {i}, hit {k}: Godot {} has none in the core", r["member_id"].as_str().unwrap_or("?")));
                    differing += 1;
                    same = false;
                    k = usize::MAX;
                    break;
                };
                let ok = r["member_id"] == self.b.id(hit.member)
                    && r["tick_observed"] == hit.tick
                    && r["through"] == (hit.after > 0.)
                    && (hit.before - num(&r["before_J"])).abs() < 0.02
                    && (hit.after - num(&r["after_J"])).abs() < 0.02;
                if !ok {
                    differences.push(format!(
                        "ball {i}, hit {k}: core {} tick {} {:.2} -> {:.2} J; Godot {} ({}) tick {} {:.2} -> {:.2} J",
                        self.b.id(hit.member), hit.tick, hit.before, hit.after,
                        r["member_id"].as_str().unwrap_or("?"), r["kind"].as_str().unwrap_or("?"),
                        r["tick_observed"], num(&r["before_J"]), num(&r["after_J"])
                    ));
                    differing += 1;
                    same = false;
                    k = usize::MAX;
                    break;
                }
                matched += 1;
                k += 1;
                if r["hole_local"].is_object() {
                    d_entry = d_entry.max(hit.entry.distance(vec3(&r["hole_local"]["entry"])));
                    if r["hole_local"]["exit"].is_array() {
                        d_exit = d_exit.max(hit.exit.distance(vec3(&r["hole_local"]["exit"])));
                    }
                }
                d_j = d_j.max((hit.before - num(&r["before_J"])).abs()).max((hit.after - num(&r["after_J"])).abs());
            }
            if k != usize::MAX && core.len() > k {
                differences.push(format!("ball {i}: the core's hit {k} ({}) has none in Godot", self.b.id(core[k].member)));
                differing += 1;
                same = false;
            }
            if same {
                balls_same += 1;
            }
        }
        // What a hole does to the member it's in: its use after the shots, from the top in both.
        let mut util: Vec<Value> = vec![];
        if let Some(members) = after["members"].as_object() {
            for (id, m) in members {
                if let Some(i) = self.b.index(id) {
                    let (_, u) = h.load(i);
                    util.push(json!({"id": id, "core_util": u, "godot_util": m["utilisation"],
                        "godot_section_left": m["section_left"], "godot_solid_share": m["solid_share"]}));
                }
            }
        }
        self.out.insert(
            "shots".into(),
            json!({"balls": commands.len(), "balls_the_same_throughout": balls_same, "godot_hits_on_it": godot_hits,
                "core_hits": h.impacts().len(), "hits_matched": matched, "hits_differing": differing,
                "differences": differences, "balls_that_left_the_core": left,
                "worst_entry_m": d_entry, "worst_exit_m": d_exit, "worst_J": d_j,
                "godot_broken": shots["broken_ids"].as_array().unwrap().len(), "core_failures": h.failures().len(),
                "balls_the_core_could_not_fire": skipped, "after": util, "worst_tick_ms": worst as f64 / 1e6}),
        );
    }

    /// A release (the corner's anchors, or one member) and `ticks` after it, against Godot's.
    fn breaking(&mut self, name: &str, intact: &Instance, ids: &[usize], ticks: usize, c: &Value, launches: &Value) {
        let mut h = intact.clone();
        let before = Instant::now();
        h.release(ids);
        let mut worst = before.elapsed().as_nanos();
        let command = worst;
        for _ in 0..ticks {
            let before = Instant::now();
            h.step(None);
            worst = worst.max(before.elapsed().as_nanos());
        }
        let godot: Vec<(u32, &str)> = c["sequence"]
            .as_array()
            .unwrap()
            .iter()
            .map(|e| (e["tick"].as_u64().unwrap() as u32, e["id"].as_str().unwrap()))
            .collect();
        let core: Vec<(u32, &str)> = h.failures().iter().map(|&(t, i)| (t, self.b.id(i))).collect();
        let mut same_order = 0;
        while same_order < core.len() && same_order < godot.len() && core[same_order].1 == godot[same_order].1 {
            same_order += 1;
        }
        let ticks_same = (0..same_order).filter(|&k| core[k].0 == godot[k].0).count();
        let tick_gap = (0..same_order).map(|k| core[k].0.abs_diff(godot[k].0)).max().unwrap_or(0);
        let first = if same_order < core.len().max(godot.len()) {
            json!(format!("failure {same_order}: core {:?}; Godot {:?}", core.get(same_order), godot.get(same_order)))
        } else {
            Value::Null
        };
        let core_set: BTreeSet<&str> = core.iter().map(|f| f.1).collect();
        let godot_set: BTreeSet<&str> = godot.iter().map(|f| f.1).collect();
        let lost: BTreeSet<(&str, &str)> = c["support_losses"]
            .as_array()
            .unwrap()
            .iter()
            .map(|e| (e[0].as_str().unwrap(), e[1].as_str().unwrap()))
            .collect();
        let got: BTreeSet<(&str, &str)> = h.losses().map(|(u, l)| (self.b.id(u), self.b.id(l))).collect();
        // The bodies as launched, in the order made.
        let expected = launches.as_array().unwrap();
        let mut pieces = 0;
        let mut max = [0_f32; 6];
        let mut piece_first = Value::Null;
        for (k, p) in h.pieces().iter().enumerate() {
            let Some(r) = expected.get(k) else { break };
            let one = r["members"].as_array().map_or(0, Vec::len) == 1 && r["shapes"].as_array().map_or(0, Vec::len) == 1;
            if !one || r["id"] != self.b.id(p.source) {
                piece_first = json!(format!(
                    "body {k}: core {} tick {}; Godot {} ({} members) tick {}",
                    self.b.id(p.source),
                    p.tick,
                    r["id"].as_str().unwrap_or("?"),
                    r["members"].as_array().map_or(0, Vec::len),
                    r["first"]
                ));
                break;
            }
            let errors = [
                (p.size - vec3(&r["shapes"][0]["size"])).abs().max_element(),
                (p.mass - num(&r["mass"]) as f32).abs(),
                p.center.distance(vec3(&r["pose"]["p"])),
                (p.basis - rotation(&r["pose"])).to_cols_array().into_iter().map(f32::abs).fold(0., f32::max),
                p.linear.distance(vec3(&r["linear"])),
                p.angular.distance(vec3(&r["angular"])),
            ];
            for (a, d) in max.iter_mut().zip(errors) {
                *a = a.max(d);
            }
            pieces += 1;
        }
        let many = expected
            .iter()
            .filter(|r| r["members"].as_array().map_or(0, Vec::len) > 1)
            .count();
        self.out.insert(
            name.into(),
            json!({"released": ids.len(), "godot_failures": godot.len(), "core_failures": core.len(),
                "same_order_from_the_start": same_order, "on_the_same_tick": ticks_same, "worst_tick_gap": tick_gap,
                "first_difference": first,
                "only_in_core": core_set.difference(&godot_set).count(),
                "only_in_godot": godot_set.difference(&core_set).count(),
                "godot_bearings_lost": lost.len(), "core_bearings_lost": got.len(),
                "bearings_differing": got.symmetric_difference(&lost).count(),
                "godot_bodies": expected.len(), "godot_bodies_of_several_members": many, "core_bodies": h.pieces().len(),
                "bodies_matched_in_order": pieces, "body_first_difference": piece_first,
                "worst_size_m": max[0], "worst_mass_kg": max[1], "worst_place_m": max[2], "worst_turn": max[3],
                "worst_speed_m_s": max[4], "worst_spin_rad_s": max[5],
                "godot_left_overloaded": c["left_overloaded"].as_array().map_or(0, Vec::len),
                "godot_left_falling": c["left_falling"].as_array().map_or(0, Vec::len),
                "godot_queue_idle": c["queue_idle"],
                "command_ms": command as f64 / 1e6, "worst_tick_ms": worst as f64 / 1e6}),
        );
    }
}

fn main() {
    let dir = PathBuf::from(std::env::args_os().nth(1).expect("a capture's folder"));
    let scene = read(&dir, "scene.json");
    let mut rows: Vec<Value> = serde_json::from_value(read(&dir, "members.json")).unwrap();
    let mut graph = read(&dir, "graph.json");
    let mat = read(&dir, "materials.json");
    let prepared = prepare(&mut rows, &mut graph, &mat);
    let state = std::fs::read_to_string(dir.join("start.txt")).unwrap().trim().parse::<i64>().unwrap() as u64;
    let (r, m, g) = (
        serde_json::to_vec(&rows).unwrap(),
        serde_json::to_vec(&mat).unwrap(),
        serde_json::to_vec(&graph).unwrap(),
    );
    let mut out = Map::new();
    out.insert("spec".into(), scene["spec"].clone());
    out.insert("prepared".into(), prepared);
    let imported = std::panic::catch_unwind(|| Building::import(&r, &m, &g));
    let building = match imported {
        Ok(b) => b.placed(vec3(&scene["origin"]["p"]), rotation(&scene["origin"]), state),
        Err(e) => {
            let why = e.downcast_ref::<String>().cloned().or_else(|| e.downcast_ref::<&str>().map(|s| s.to_string()));
            out.insert("import".into(), json!({"refused": why}));
            finish(out);
            return;
        }
    };
    let b = &building;
    let before = Instant::now();
    let intact = b.spawn();
    let solve_ms = before.elapsed().as_nanos() as f64 / 1e6;
    out.insert(
        "import".into(),
        json!({"members": b.len(), "bearings": b.bearings(), "building_bytes": b.allocated_bytes(),
            "state_bytes": intact.allocated_bytes(),
            "bytes_a_member": (b.allocated_bytes() + intact.allocated_bytes()) as f64 / b.len() as f64,
            "first_solve_ms": solve_ms}),
    );
    let mut run = Run { b, out };
    run.loads(&intact, &read(&dir, "loads.json"), &rows);
    let rays: Vec<Ray> = read(&dir, "rays.json")
        .as_array()
        .unwrap()
        .iter()
        .map(|r| Ray(vec3(&r[0]), vec3(&r[1])))
        .collect();
    run.shots(&intact, &rays, &read(&dir, "shots.json"), &read(&dir, "shots_after.json"));
    let anchors: Vec<usize> = read(&dir, "anchors.json")
        .as_array()
        .unwrap()
        .iter()
        .map(|a| b.index(a.as_str().unwrap()).unwrap())
        .collect();
    run.breaking("corner", &intact, &anchors, 661, &read(&dir, "corner.json"), &read(&dir, "launches.json"));
    if dir.join("wide.json").exists() {
        let wide = read(&dir, "wide.json");
        let ids: Vec<usize> = wide["anchors"].as_array().unwrap().iter().map(|a| b.index(a.as_str().unwrap()).unwrap()).collect();
        run.breaking("wide", &intact, &ids, 661, &wide, &wide["launches"]);
    }
    for (name, ticks) in [("forced", 121), ("hung", 241)] {
        let file = format!("{name}.json");
        if dir.join(&file).exists() {
            let c = read(&dir, &file);
            if let Some(i) = b.index(c["id"].as_str().unwrap()) {
                run.breaking(name, &intact, &[i], ticks, &c, &c["launches"]);
            }
        }
    }
    if dir.join("godot_ms.json").exists() {
        run.out.insert("godot_ms".into(), read(&dir, "godot_ms.json"));
    }
    finish(run.out);
}

fn finish(out: Map<String, Value>) {
    let text = serde_json::to_string_pretty(&Value::Object(out)).unwrap();
    if let Some(path) = std::env::args_os().nth(2) {
        std::fs::write(path, &text).unwrap();
    }
    println!("{text}");
}
