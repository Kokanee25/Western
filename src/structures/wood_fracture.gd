class_name WoodFracture
extends RefCounted
## Wood that cracks, splits and splinters instead of bending (#1914; Sean, 2026-12-14: "make the wood
## fracture system reusable across doors, chairs, tables, fences and wooden crates"). Any wooden member
## (a door's plank, a batten, a bar, a rail, a crate's board) takes a blow here (`hit`: where, which way,
## its worth, a sound standing kick 1.0) and keeps what it did as cracks along its grain, in its meta
## `cracks` (member space, a few numbers a crack: saved by its structure, `state`/`restore`).
##
## The wood stays rigid: nothing bends. A crack runs along the grain from near where the blow landed,
## wandering across it as grain does, its two sides torn apart unevenly (jagged, tapering shut at its
## tips), a real gap through the board with its torn inner faces drawn in fresh, paler wood; some branch
## off cracks already there; torn fibres stand out of the wider ones. A blow near cracks already there
## lengthens and opens them (the damage adds up, never starts again). A strip split free its whole
## length is its own rigid piece, set over a little and turned (never into what's behind or in front of
## it: the member's `crack_room`). Broken across (`pieces`), it tears through its fibres: each ends at
## its own length, its end slanted, the two halves' ends matching; never a square cut.
##
## Seeded by the member's id, its count of blows and the caller's grain (a door's, the game's), so a
## board's cracks are its own, the same after a load, and drawn again from the record.
## Numbers: config/wood_fracture.json. The raw wood is the member's fresh-cut material (the shots'
## carve, StructureMember._fresh_material: art's look, used as it is).

const META := &"cracks"
const CONFIG := "res://config/wood_fracture.json"
const RAW_NODE := "Fracture"

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var f := FileAccess.open(CONFIG, FileAccess.READ)
		if f:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_cfg = d
	return _cfg


static func _c(key: String, default: float) -> float:
	return float(cfg().get(key, default))


## Wood it can crack: a member of timber (not glass, iron or stone) with a grain to crack along.
static func can_crack(m: StructureMember) -> bool:
	if m == null or not is_instance_valid(m):
		return false
	if m.kind == &"glass" or m.wood == &"iron" or m.wood == &"glass" or m.is_masonry():
		return false
	var f := frame(m.size)
	return m.size[f.x] >= 1.4 * m.size[f.y] and m.size[f.z] > 0.004


## Whether `m` cracks by the blows and shots that reach it (#1921; Sean 2026-12-14: "control when it's
## appropriate to use it"): wood that can crack, in a thing made to: every kit prop (furniture, crates:
## a table brought in later gets it with nothing of its own), or a structure or member that asks (meta
## `wood_cracks` true: a hitching rail; false keeps one out). A building's frame doesn't (its timber
## breaks by its loads; its doors by DoorKick).
static func takes(m: StructureMember) -> bool:
	if not can_crack(m) or m.broken:
		return false
	if m.has_meta(&"wood_cracks"):
		return bool(m.get_meta(&"wood_cracks"))
	var s := m.get_parent()
	if s == null:
		return false
	if s.has_meta(&"wood_cracks"):
		return bool(s.get_meta(&"wood_cracks"))
	return s is KitProp


## A board thin enough to split its length (`split_t` m through it): a plank, a tabletop's board, a
## crate's side; a rail or a post only cracks.
static func board(m: StructureMember) -> bool:
	return m.size[frame(m.size).z] <= _c("split_t", 0.045)


## A blow on `m` short of breaking it (a kick, a man falling or thrown onto it: the same path):
## `joules` of the `capacity` that would break it. Past `blow_from` of it the wood cracks along its
## grain where it was struck, by `blow_worth` a share; past `blow_split` of it a board splits its length.
## Chips and a split's sound where it tore; drawn on a worker. Returns `hit`'s answer, or {}.
static func blow(m: StructureMember, at: Vector3, dir: Vector3, joules: float, capacity: float) -> Dictionary:
	if not takes(m) or capacity <= 0.0:
		return {}
	var share := joules / capacity
	if share < _c("blow_from", 0.3):
		return {}
	var r := hit(m, at, dir, share * _c("blow_worth", 1.8), 0, board(m) and share >= _c("blow_split", 0.8), false)
	_after(m, at, dir, r, 2)
	return r


## How a ball meets `m` at `entry` going `dir` (world): (degrees off the face it came in on, degrees off
## the grain along that face; 90 on an end).
static func graze(m: StructureMember, entry: Vector3, dir: Vector3) -> Vector2:
	var inv := m.global_transform.affine_inverse() if m.is_inside_tree() else m.transform.affine_inverse()
	var lp := inv * entry
	var ld := (inv.basis * dir).normalized()
	var a := 0
	var most := -1.0
	for i in 3:
		var r := absf(lp[i]) / maxf(m.size[i] * 0.5, 1e-4)
		if r > most:
			most = r
			a = i
	var off := rad_to_deg(asin(clampf(absf(ld[a]), 0.0, 1.0)))
	var gx := frame(m.size).x
	if a == gx:
		return Vector2(off, 90.0)
	var p := ld
	p[a] = 0.0
	var along := 90.0 if p.length() < 1e-4 else rad_to_deg(acos(clampf(absf(p[gx]) / p.length(), 0.0, 1.0)))
	return Vector2(off, along)


## A ball meeting `m` (Sean, 2026-12-14): square on it punches a hole (the voxel carve, the caller's);
## at a grazing angle, within `graze_deg` of its face and `graze_along_deg` of its grain, it splits the
## wood instead, a furrow torn along the grain and splinters thrown (a board split its length), worth
## `graze_worth` and a sound kick a `graze_j` J it spent. True if it did (the caller carves nothing).
static func shot(m: StructureMember, entry: Vector3, dir: Vector3, joules: float) -> bool:
	if not takes(m) or dir.length() < 1e-4:
		return false
	var g := graze(m, entry, dir)
	if g.x > _c("graze_deg", 20.0) or g.y > _c("graze_along_deg", 35.0):
		return false
	var r := hit(m, entry, dir, _c("graze_worth", 0.9) + joules / _c("graze_j", 400.0), 0, board(m), false)
	_after(m, entry, dir, r, 4)
	return not r.is_empty()


## After a blow or a shot it took: drawn on a worker, chips where it tore, the split heard, saved.
static func _after(m: StructureMember, at: Vector3, dir: Vector3, r: Dictionary, chips: int) -> void:
	if r.is_empty():
		return
	redraw(m)
	var s := m.get_parent() as Structure
	if s:
		s.mark_dirty(m.member_id)
	if int(r.get("new", 0)) <= 0 or not m.is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(m.member_id) ^ int(on(m).get("hits", 0))
	var host: Node = s.get_parent() if s and s.get_parent() else m.get_parent()
	WoodChips.spray(host, at, -dir if dir.length() > 0.01 else Vector3.UP, chips, rng, bool(r.get("through", false)), raw_material(m))
	if GameAudio.enabled():
		GameAudio.play(m, &"wood_split", at, {"volume_db": -8.0, "pitch": rng.randf_range(0.95, 1.2)})


## Its axes: x the grain (longest), y across it (the wider of the rest), z through it.
static func frame(size: Vector3) -> Vector3i:
	var la := 0
	for a in 3:
		if size[a] > size[la]:
			la = a
	var o := [0, 1, 2]
	o.erase(la)
	var wa: int = o[0] if size[o[0]] >= size[o[1]] else o[1]
	var ta: int = o[1] if wa == o[0] else o[0]
	return Vector3i(la, wa, ta)


## Its record: {dmg (the worth it's taken), hits, z (the way the first blow drove it, through it),
## list: [crack: {o origin, a, b its ends (m along it from its middle), x across at its origin, w its
## opening (m), d its drift across (m a m), s its seed}]}.
static func on(m: StructureMember) -> Dictionary:
	return m.get_meta(META, {}) if m.has_meta(META) else {}


static func cracked(m: StructureMember) -> bool:
	return m.has_meta(META) and not (on(m).get("list", []) as Array).is_empty()


## A blow on `m`: at `at` (world), going `dir` (world), worth `worth` (a sound standing kick 1.0),
## the caller's grain `seed`. `through`: it splits the board its whole length (a door's plank past its
## strength). `mesh` false: recorded, drawn later (`rebuild`: a door spreads its parts over frames).
## Returns {new, cracks, through, dmg} or {} if it can't crack or the blow's too light.
static func hit(m: StructureMember, at: Vector3, dir: Vector3, worth: float, seed := 0, through := false, mesh := true) -> Dictionary:
	if not can_crack(m) or (worth < _c("least_worth", 0.02) and not through):
		return {}
	var f := frame(m.size)
	var L := m.size[f.x]
	var W := m.size[f.y]
	var inv := m.global_transform.affine_inverse() if m.is_inside_tree() else m.transform.affine_inverse()
	var lp := inv * at
	var ld := inv.basis * dir
	var y_h := clampf(lp[f.x], -L * 0.5, L * 0.5)
	var x_h := clampf(lp[f.y], -W * 0.5 + 0.01, W * 0.5 - 0.01)
	var zs := signf(ld[f.z]) if absf(ld[f.z]) > 1e-4 else 1.0
	var st: Dictionary = on(m).duplicate(true)
	if st.is_empty():
		st = {"dmg": 0.0, "hits": 0, "z": zs, "list": []}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(m.member_id)) ^ (int(st.hits) * 7919) ^ (seed * 104729)
	st.hits = int(st.hits) + 1
	st.dmg = float(st.dmg) + worth
	var list: Array = st.list
	var most := _c("open_most", 0.012)
	# The cracks near it go further and open wider.
	for r: Dictionary in list:
		var dx := (_x(r, y_h) - x_h) / maxf(W * 0.35, 0.05)
		var along := 1.0 if y_h >= float(r.a) - 0.25 and y_h <= float(r.b) + 0.25 else 0.35
		var near := exp(-dx * dx) * along
		if near < 0.05:
			continue
		var g := worth * near
		r.a = maxf(-L * 0.5, float(r.a) - g * _c("grow_m", 0.35) * rng.randf_range(0.4, 1.4))
		r.b = minf(L * 0.5, float(r.b) + g * _c("grow_m", 0.35) * rng.randf_range(0.4, 1.4))
		r.w = minf(float(r.w) + g * _c("open_m", 0.0035) * rng.randf_range(0.5, 1.3), most)
	# New ones, from about where it landed (some off a crack already there).
	var n := int(floor(worth * _c("per_worth", 1.6) + rng.randf()))
	# (a caller may hold a member to fewer: its meta `crack_most`, #1921: a door's plank one crack that grows)
	n = mini(n, mini(int(_c("max_cracks", 9)), int(m.get_meta(&"crack_most", 999))) - list.size())
	var made := 0
	for i in n:
		var length := maxf(worth * _c("len_m", 0.55) * rng.randf_range(0.5, 1.5), 0.06)
		var up := rng.randf_range(0.25, 0.75)
		var rec := {"o": clampf(y_h + rng.randf_range(-0.04, 0.04), -L * 0.5, L * 0.5),
				"x": clampf(x_h + rng.randfn(0.0, W * 0.12), -W * 0.5 + 0.006, W * 0.5 - 0.006),
				"w": clampf(worth * _c("open_m", 0.0035) * rng.randf_range(0.5, 1.2), 0.0008, most),
				"d": rng.randf_range(-1.0, 1.0) * _c("drift", 0.03), "s": rng.randi() & 0xffff}
		if not list.is_empty() and rng.randf() < _c("branch_chance", 0.35):
			# A branch: from a point along one there, going its own way off it, narrower.
			var p: Dictionary = list[rng.randi() % list.size()]
			var yb := rng.randf_range(float(p.a), float(p.b))
			var away := 1.0 if yb >= float(p.o) else -1.0
			rec.o = yb
			rec.x = _x(p, yb)
			rec.d = (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(_c("drift", 0.03), _c("drift", 0.03) * 3.0)
			rec.w = float(rec.w) * 0.6
			up = 0.05 if away > 0.0 else 0.95
			length *= 0.6
		rec.a = maxf(-L * 0.5, float(rec.o) - length * up)
		rec.b = minf(L * 0.5, float(rec.o) + length * (1.0 - up))
		list.append(rec)
		made += 1
	if through:
		# Split its whole length: the widest crack near the blow runs out both ends (one made if none).
		var best: Dictionary = {}
		var gap := INF
		for r: Dictionary in list:
			var d := absf(_x(r, y_h) - x_h)
			if d < gap:
				gap = d
				best = r
		if best.is_empty() or gap > W * 0.3:
			best = {"o": y_h, "x": x_h, "w": 0.0, "d": rng.randf_range(-1.0, 1.0) * _c("drift", 0.03), "s": rng.randi() & 0xffff}
			list.append(best)
			made += 1
		best.a = -L * 0.5
		best.b = L * 0.5
		best.w = clampf(maxf(float(best.w), _c("through_open", 0.0025) * rng.randf_range(1.0, 1.8)), 0.0, most)
	m.set_meta(META, st)
	if mesh:
		rebuild(m)
	return {"new": made, "cracks": list.size(), "through": split_at(m) > -INF, "dmg": float(st.dmg)}


## The torn wood's material: the member's fresh-cut wood (art's), dimmed by `fresh_dim` (#1921, Sean
## 2026-12-14: "the exposed wood is excessively bright": torn grain deep in a crack is in its own shadow).
static func raw_material(m: StructureMember) -> Material:
	return m._fresh_material(_c("fresh_dim", 0.0))


## Where it's split its whole length (across, m from its middle, at its middle), -INF if it isn't.
static func split_at(m: StructureMember) -> float:
	var f := frame(m.size)
	var L := m.size[f.x]
	var best := -INF
	var w := 0.0
	for r: Dictionary in on(m).get("list", []):
		if _through(r, L) and float(r.w) > w:
			w = float(r.w)
			best = _x(r, 0.0)
	return best


static func _through(r: Dictionary, L: float) -> bool:
	return float(r.a) <= -L * 0.5 + 1e-4 and float(r.b) >= L * 0.5 - 1e-4 and float(r.w) >= _c("through_open", 0.0025) * 0.99


# --- a crack's path -----------------------------------------------------------------------------

## Across (m from its middle) at y along it: from its origin, drifting, wandering as grain does.
static func _x(r: Dictionary, y: float) -> float:
	var s := float(r.s)
	var a := _c("wander_m", 0.004)
	return float(r.x) + float(r.d) * (y - float(r.o)) \
			+ a * (0.65 * sin(y * 11.0 + s * 0.37) + 0.35 * sin(y * 29.0 + s * 1.13))


## Its opening at y (m): widest at its origin, tapering shut at its tips (open where it runs out an end).
static func _open(r: Dictionary, y: float, L: float) -> float:
	var a := float(r.a)
	var b := float(r.b)
	if y < a - 1e-5 or y > b + 1e-5:
		return 0.0
	var o := clampf(float(r.o), a, b)
	var s := 0.0
	if y < o:
		s = (y - a) / maxf(o - a, 1e-3)
		if a <= -L * 0.5 + 1e-4:
			s = maxf(s, 0.45)
	else:
		s = (b - y) / maxf(b - o, 1e-3)
		if b >= L * 0.5 - 1e-4:
			s = maxf(s, 0.45)
	return float(r.w) * pow(clampf(s, 0.0, 1.0), 0.65)


## A fixed noise in -1..1 (a seed and a step along the board): the same every time it's drawn.
static func _n(seed: int, i: int) -> float:
	var v := sin(float(seed) * 12.9898 + float(i) * 78.233) * 43758.5453
	return (v - floor(v)) * 2.0 - 1.0


## The cracks in order across the board (by where each starts), with their edges at y: [left, right]
## a crack, never crossing (one pressed against the next keeps its side). `cs`: `_prep`'s.
static func _edges(cs: Array, y: float, L: float, W: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(cs.size() * 2)
	var lo := -W * 0.5 + 0.003
	var hi := W * 0.5 - 0.003
	var q := int(round(y * 400.0))
	var half := L * 0.5
	for k in cs.size():
		var c: PackedFloat32Array = cs[k]
		var a := c[0]
		var b := c[1]
		var o := c[2]
		var h := 0.0
		if y >= a - 1e-5 and y <= b + 1e-5:
			var t := 0.0
			if y < o:
				t = (y - a) / maxf(o - a, 1e-3)
				if a <= -half + 1e-4:
					t = maxf(t, 0.45)
			else:
				t = (b - y) / maxf(b - o, 1e-3)
				if b >= half - 1e-4:
					t = maxf(t, 0.45)
			h = c[5] * pow(clampf(t, 0.0, 1.0), 0.65)
		var s := int(c[6])
		# Shut, it's a straight line (the strips either side meet on it, drawn long); open, it wanders.
		var cx := c[3] + c[4] * (y - o)
		var hl := 0.0
		var hr := 0.0
		if h > 0.0:
			var wander := c[7] * (0.65 * sin(y * 11.0 + s * 0.37) + 0.35 * sin(y * 29.0 + s * 1.13))
			cx += wander * minf(h / 0.0005, 1.0) + 0.0015 * _n(s, q)
			hl = h * 0.5 * (1.0 + 0.45 * _n(s + 17, q))
			hr = h * 0.5 * (1.0 + 0.45 * _n(s + 29, q))
		cx = clampf(cx, lo + hl, maxf(hi - hr, lo + hl))
		out[k * 2] = minf(cx - hl, hi)
		out[k * 2 + 1] = minf(cx + hr, hi)
		lo = out[k * 2 + 1]
	return out


## The cracks as plain numbers (a, b, o, x, d, w, s, wander), in order across the board.
static func _prep(list: Array) -> Array:
	var out := []
	var wander := _c("wander_m", 0.004)
	for r: Dictionary in list:
		out.append(PackedFloat32Array([float(r.a), float(r.b), clampf(float(r.o), float(r.a), float(r.b)), float(r.x), float(r.d),
				float(r.w), float(int(r.s)), wander]))
	return out


static func _sorted(list: Array) -> Array:
	var out := list.duplicate()
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p.x) < float(q.x))
	return out


# --- drawn ----------------------------------------------------------------------------------------

## Its mesh node (out of its structure's batch), standing; null if it's gone.
static func mesh_of(m: StructureMember) -> MeshInstance3D:
	if m.broken:
		return null
	var s := m.get_parent() as Structure
	if s:
		s.unbatch(m)
	return m.drawn_node()


## Drawn again from its record: the wood's faces on its own mesh, the torn faces and fibres on a child
## in the fresh wood. A member carved by shots keeps its carve (its cracks wait in the record).
static func rebuild(m: StructureMember) -> void:
	_tear(m)
	if _drawable(m):
		apply(m, build(m.size, on(m), String(m.member_id).hash(), m.get_meta(&"crack_room", Vector2(0.01, 0.01))))


static func _drawable(m: StructureMember) -> bool:
	return is_instance_valid(m) and not m.broken and cracked(m) and not (m.voxels != null and not m.holes.is_empty()) \
			and not shaped(m)


## Drawn as a shape, not its box (a kit member's `draw`: a top cut round, a turned leg, a curved rim; or
## a `dress` laid on it: baize): the cracks are built on the box, so redrawn it lost its shape and its
## strips set over came up through the baize (#1921: the card table's green top turned to bare boards,
## its rim to straight sticks). Its cracks stay in its record (they weaken it, are saved, throw chips); split
## its whole length, its shape is cut along the split and its dress torn over it (DressTear, #1954).
static func shaped(m: StructureMember) -> bool:
	if not m.has_meta(&"kit"):
		return false
	var spec: Variant = m.get_meta(&"kit")
	return spec is Dictionary and ((spec as Dictionary).has("draw") or (spec as Dictionary).has("dress"))


static func _tear(m: StructureMember) -> void:
	if is_instance_valid(m) and not m.broken and shaped(m) and split_at(m) > -INF:
		DressTear.tear(m)


## Drawn again on a worker (`build` is pure: a cracked board's few thousand vertices are a few ms of
## script, #1914), put on it when done (a frame or two later; the last asked for wins). Nothing else
## waits: the wood's cracks are in its record from the blow.
static var _jobs := []  # [member, task id, holder {out}, stamp]


static func redraw(m: StructureMember) -> void:
	_tear(m)
	if not _drawable(m):
		return
	cfg()
	var stamp := int(on(m).get("hits", 0))
	var holder := {"size": m.size, "st": on(m).duplicate(true), "seed": String(m.member_id).hash(),
			"room": m.get_meta(&"crack_room", Vector2(0.01, 0.01))}
	var id := WorkerThreadPool.add_task(_work.bind(holder), true, "wood fracture")
	_jobs.append([m, id, holder, stamp])
	var tree := Engine.get_main_loop() as SceneTree
	if tree and not tree.process_frame.is_connected(_collect):
		tree.process_frame.connect(_collect)


static func _work(holder: Dictionary) -> void:
	holder["out"] = build(holder.size, holder.st, holder.seed, holder.room)


## Busy drawing (a job not yet put on its member).
static func drawing(m: StructureMember = null) -> bool:
	for j: Array in _jobs:
		if m == null or j[0] == m:
			return true
	return false


## Every job done put on its member (`wait`: the rest waited for too: a test, a save's load).
static func _collect(wait := false) -> void:
	var left := []
	for j: Array in _jobs:
		var id: int = j[1]
		if not wait and not WorkerThreadPool.is_task_completed(id):
			left.append(j)
			continue
		WorkerThreadPool.wait_for_task_completion(id)
		var m: Variant = j[0]
		if is_instance_valid(m) and _drawable(m) and int(on(m).get("hits", 0)) == int(j[3]):
			apply(m, j[2].out)
	_jobs = left
	var tree := Engine.get_main_loop() as SceneTree
	if _jobs.is_empty() and tree and tree.process_frame.is_connected(_collect):
		tree.process_frame.disconnect(_collect)


static func finish() -> void:
	_collect(true)
	DressTear.finish()


## Put a built mesh ([wood, raw] arrays) on its member.
static func apply(m: StructureMember, a: Array) -> void:
	var mi := mesh_of(m)
	if mi == null:
		return
	mi.mesh = MemberMesh.made(a[0])
	var raw := mi.get_node_or_null(RAW_NODE) as MeshInstance3D
	if raw == null:
		raw = MeshInstance3D.new()
		raw.name = RAW_NODE
		raw.material_override = raw_material(m)
		raw.layers = mi.layers
		raw.cast_shadow = mi.cast_shadow
		mi.add_child(raw)
	var mesh := ArrayMesh.new()
	if not (a[1][Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a[1])
	raw.mesh = mesh


## A member's arrays as it stands cracked: [wood, raw] (member space). `room` how far a strip split free
## may be set over (m: x the way the blows drove it, y back the other way).
static func build(size: Vector3, st: Dictionary, seed: int, room := Vector2(0.01, 0.01)) -> Array:
	var f := frame(size)
	var L := size[f.x]
	var list := _sorted(st.get("list", []))
	var xf := _sets(size, st, list, seed, room)
	var g := _Geo.new(f, size)
	_body(g, size, list, -L * 0.5, L * 0.5, 0, list.size(), xf, [false, false], seed)
	_fibres(g, size, list, float(st.get("z", 1.0)), seed)
	return [g.wood.arrays(), g.raw.arrays()]


## Each strip's own rigid place (canonical: [turn about the grain (rad), set through it (m)]): only a
## strip split free its whole length on a side moves, and no further than `room` lets it.
static func _sets(size: Vector3, st: Dictionary, list: Array, seed: int, room: Vector2) -> Array:
	var f := frame(size)
	var L := size[f.x]
	var W := size[f.y]
	var out := []
	var z := float(st.get("z", 1.0))
	var dmg := float(st.get("dmg", 0.0))
	var mid := _edges(_prep(list), 0.0, L, W)
	for k in list.size() + 1:
		var free := (k > 0 and _through(list[k - 1], L)) or (k < list.size() and _through(list[k], L))
		if not free:
			out.append(Vector2.ZERO)
			continue
		var l := -W * 0.5 if k == 0 else mid[k * 2 - 1]
		var r := W * 0.5 if k == list.size() else mid[k * 2]
		var hw := maxf((r - l) * 0.5, 0.001)
		var turn := deg_to_rad(_c("set_turn_deg", 2.5)) * minf(dmg, 1.5) * _n(seed + k * 13, 7)
		var want := minf(dmg * _c("set_m", 0.004), _c("set_most", 0.012)) * (0.5 + 0.5 * absf(_n(seed + k * 31, 3)))
		# Its edges go hw*sin(turn) either way of its middle: the set held inside the room.
		# Its corners go s +- hw*sin(turn) the way the blows drove it: held to room.x that way and room.y back.
		var edge := hw * absf(sin(turn))
		var most_edge := (room.x + room.y) * 0.5
		if edge > most_edge:
			turn = signf(turn) * asin(clampf(most_edge / hw, 0.0, 1.0))
			edge = hw * absf(sin(turn))
		var s := clampf(want, -room.y + edge, room.x - edge)
		out.append(Vector2(turn, s * z))
	return out


## The board's body between y0 and y1 for strips k0..k1 (the cracks between them open), its ends either
## sawn ([false]: the member's own end grain) or torn ([true]: the fibres, `_torn_end`).
static func _body(g: _Geo, size: Vector3, list: Array, y0: float, y1: float, k0: int, k1: int, xf: Array,
		torn: Array, seed: int) -> void:
	var f := frame(size)
	var L := size[f.x]
	var W := size[f.y]
	var T := size[f.z]
	var cs := _prep(list)
	var step := _c("station_m", 0.035)
	var n := maxi(int(ceil((y1 - y0) / step)), 1)
	var ys := PackedFloat32Array()
	var es: Array[PackedFloat32Array] = []
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / n)
		ys.append(y)
		es.append(_edges(cs, y, L, W))
	var K := list.size()
	# Where each crack is open (between stations i and i+1): a strip beside only shut ones is drawn long.
	var open := []
	for kc in K:
		var o := PackedByteArray()
		o.resize(n)
		for i in n:
			o[i] = 1 if es[i][kc * 2 + 1] - es[i][kc * 2] > 2e-4 or es[i + 1][kc * 2 + 1] - es[i + 1][kc * 2] > 2e-4 else 0
		open.append(o)
	var hz := T * 0.5
	for k in range(k0, k1 + 1):
		var t: Vector2 = xf[k] if k < xf.size() else Vector2.ZERO
		g.turn = t.x
		g.set_z = t.y
		var lc := -W * 0.5 if k == 0 else es[n >> 1][k * 2 - 1]
		var rc := W * 0.5 if k == K else es[n >> 1][k * 2]
		g.pivot = (lc + rc) * 0.5
		# Its faces: one strip each, the stations inside a plain stretch left out (it's straight there).
		var fl := PackedVector3Array()
		var fr := PackedVector3Array()
		for i in n + 1:
			var inner: bool = i > 0 and i < n and (k == 0 or (open[k - 1][i - 1] == 0 and open[k - 1][i] == 0)) \
					and (k == K or (open[k][i - 1] == 0 and open[k][i] == 0))
			if inner:
				continue
			fl.append(Vector3(-W * 0.5 if k == 0 else es[i][k * 2 - 1], ys[i], 0.0))
			fr.append(Vector3(W * 0.5 if k == K else es[i][k * 2], ys[i], 0.0))
		for zs: float in [1.0, -1.0]:
			var a := PackedVector3Array(fl)
			var b := PackedVector3Array(fr)
			for q in a.size():
				a[q].z = zs * hz
				b[q].z = zs * hz
			g.strip(g.wood, a, b, PackedVector3Array([Vector3(0, 0, zs)]), _Geo.FACE)
		# Its sides: the board's own edges whole (straight), a crack's torn faces where it's open.
		if k == 0:
			g.quad(g.wood, Vector3(-W * 0.5, ys[0], -hz), Vector3(-W * 0.5, ys[0], hz), Vector3(-W * 0.5, ys[n], hz),
					Vector3(-W * 0.5, ys[n], -hz), Vector3(-1, 0, 0), &"edge")
		if k == K:
			g.quad(g.wood, Vector3(W * 0.5, ys[0], -hz), Vector3(W * 0.5, ys[0], hz), Vector3(W * 0.5, ys[n], hz),
					Vector3(W * 0.5, ys[n], -hz), Vector3(1, 0, 0), &"edge")
		for side in 2:
			var kc := k - 1 if side == 0 else k
			if kc < 0 or kc >= K:
				continue
			var col := k * 2 - 1 if side == 0 else k * 2
			var sg := -1.0 if side == 0 else 1.0
			var i := 0
			while i < n:
				if open[kc][i] == 0:
					i += 1
					continue
				var e := i
				while e < n and open[kc][e] == 1:
					e += 1
				var lo := PackedVector3Array()
				var up := PackedVector3Array()
				var nn := PackedVector3Array()
				for q in range(i, e + 1):
					var x := es[q][col]
					lo.append(Vector3(x, ys[q], -hz))
					up.append(Vector3(x, ys[q], hz))
					var qa := maxi(q - 1, i)
					var qb := mini(q + 1, e)
					var dx := es[qb][col] - es[qa][col]
					var dy := ys[qb] - ys[qa]
					nn.append(Vector3(sg * dy, -sg * dx, 0.0).normalized())
				g.strip(g.raw, lo, up, nn, _Geo.EDGE)
				i = e
		for en in 2:
			var i := 0 if en == 0 else n
			var l := -W * 0.5 if k == 0 else es[i][k * 2 - 1]
			var r := W * 0.5 if k == K else es[i][k * 2]
			if r - l < 1e-4 or bool(torn[en]):
				continue
			var sg := -1.0 if en == 0 else 1.0
			g.quad(g.wood, Vector3(l, ys[i], -hz), Vector3(r, ys[i], -hz), Vector3(r, ys[i], hz),
					Vector3(l, ys[i], hz), Vector3(0, sg, 0), &"end")
	g.turn = 0.0
	g.set_z = 0.0
	g.pivot = 0.0


## Torn fibres standing out of the open cracks: thin slivers, fast at one end, lifted out of the face
## the blows came out of (most) or went in at, reaching across the gap.
static func _fibres(g: _Geo, size: Vector3, list: Array, z: float, seed: int) -> void:
	var f := frame(size)
	var L := size[f.x]
	var W := size[f.y]
	var T := size[f.z]
	var step := _c("station_m", 0.035)
	var chance := _c("fibre_chance", 0.28)
	var left := int(_c("fibres_most", 40))
	var n := maxi(int(ceil(L / step)), 1)
	var cs := _prep(list)
	for i in n:
		if left <= 0:
			return
		var y := lerpf(-L * 0.5, L * 0.5, float(i) / n)
		var es := _edges(cs, y, L, W)
		for k in list.size():
			var gap := es[k * 2 + 1] - es[k * 2]
			if gap < 0.002:
				continue
			var s := int(list[k].s) + seed
			if _n(s, i * 3 + 1) * 0.5 + 0.5 > chance:
				continue
			left -= 1
			var side := 1.0 if _n(s, i * 3 + 2) > 0.0 else -1.0  # from the left edge across (+), or the right (-)
			var xw := es[k * 2] if side > 0.0 else es[k * 2 + 1]
			# (out of the far face, mostly; `fibres_near` of them out of the face you kicked, where you see them: #1954)
			var face := z if _n(s, i * 3 + 5) * 0.5 + 0.5 >= _c("fibres_near", 0.3) else -z
			var zf := face * T * 0.5
			var length := _c("fibre_len_m", 0.025) * (1.0 + absf(_n(s, i * 3 + 7)))
			var a := Vector3(xw, y, zf)
			var b := Vector3(xw, y + length, zf)
			var c := Vector3(xw - side * minf(0.004, T * 0.2), y + length * 0.5, zf - face * minf(0.004, T * 0.3))
			var tip := Vector3(xw + side * gap * (0.35 + 0.5 * absf(_n(s, i * 3 + 11))), y + length * (1.0 + 0.3 * absf(_n(s, i * 3 + 13))),
					zf + face * (0.002 + 0.009 * absf(_n(s, i * 3 + 17))))
			g.sliver(a, b, c, tip)


## Its pieces when it breaks: split along its widest crack the whole length (if `split` and it has one)
## and torn across at `cut` (m along it from its middle; NAN: not across). Each {wood, raw (arrays about
## its own middle), box (AABB about its own middle), at (its middle, member space)}.
static func pieces(m: StructureMember, split := true, cut := NAN, seed := 0) -> Array:
	return pieces_of(pieces_job(m, split, cut, seed))


## What `pieces` needs, read off the member (the main thread's): the rest (`pieces_of`) is pure work,
## for a worker (a burst's members made at once, #1914: each a few ms).
static func pieces_job(m: StructureMember, split := true, cut := NAN, seed := 0) -> Dictionary:
	return {"size": m.size, "st": on(m).duplicate(true), "split": split, "cut": cut, "seed": String(m.member_id).hash() ^ seed}


## Several members' pieces at once, each on a worker (a burst: the bar and the planks that go).
static func pieces_many(jobs: Array) -> Array:
	cfg()
	var outs := []
	outs.resize(jobs.size())
	if jobs.size() == 1:
		outs[0] = pieces_of(jobs[0])
		return outs
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void: outs[i] = pieces_of(jobs[i]), jobs.size(), -1, true, "wood pieces")
	WorkerThreadPool.wait_for_group_task_completion(id)
	return outs


static func pieces_of(job: Dictionary) -> Array:
	var size: Vector3 = job.size
	var split: bool = job.split
	var cut: float = job.cut
	var f := frame(size)
	var L := size[f.x]
	var W := size[f.y]
	var T := size[f.z]
	var st: Dictionary = job.st
	var list := _sorted(st.get("list", []))
	var ks: Array = [[0, list.size()]]
	if split:
		var best := -1
		var w := 0.0
		# (never a sliver: a strip under `least_strip_m` wide stays on its board, #1914: a 2.4 cm stick
		# two metres long came to lean in a doorway, over a man's knee)
		var least := _c("least_strip_m", 0.035)
		for k in list.size():
			var lw := 0.0
			var rw := 0.0
			for yy: float in [-L * 0.5, 0.0, L * 0.5]:
				var xx := _x(list[k], yy)
				lw = maxf(lw, xx + W * 0.5)
				rw = maxf(rw, W * 0.5 - xx)
			var narrow := lw < least or rw < least
			if _through(list[k], L) and not narrow and float(list[k].w) > w:
				w = float(list[k].w)
				best = k
		if best >= 0:
			ks = [[0, best], [best + 1, list.size()]]
	var cs := _prep(list)
	var spans: Array = [[-L * 0.5, L * 0.5, false, false]]
	if not is_nan(cut):
		spans = [[-L * 0.5, cut, false, true], [cut, L * 0.5, true, false]]
	var out := []
	var none := []
	for k in list.size() + 1:
		none.append(Vector2.ZERO)
	var mseed: int = job.seed
	for kk: Array in ks:
		for sp: Array in spans:
			var g := _Geo.new(f, size)
			var tear := _c("tear_m", 0.06)
			var y0: float = sp[0]
			var y1: float = sp[1]
			var b0 := y0 + (tear * 1.1 if bool(sp[2]) else 0.0)
			var b1 := y1 - (tear * 1.1 if bool(sp[3]) else 0.0)
			_body(g, size, list, b0, b1, kk[0], kk[1], none, [sp[2], sp[3]], mseed)
			var es0 := _edges(cs, b0, L, W)
			var es1 := _edges(cs, b1, L, W)
			var lo := INF
			var hi := -INF
			for k in range(kk[0], kk[1] + 1):
				for es: PackedFloat32Array in [es0, es1]:
					lo = minf(lo, -W * 0.5 if k == 0 else es[k * 2 - 1])
					hi = maxf(hi, W * 0.5 if k == list.size() else es[k * 2])
				if bool(sp[2]):
					_torn_end(g, size, es0, k, list.size(), b0, y0, -1.0, T, mseed + k * 101)
				if bool(sp[3]):
					_torn_end(g, size, es1, k, list.size(), b1, y1, 1.0, T, mseed + k * 101)
			var c := Vector3(lerpf(lo, hi, 0.5), (y0 + y1) * 0.5, 0.0)
			var box := AABB(Vector3(lo, y0, -T * 0.5) - c, Vector3(hi - lo, y1 - y0, T))
			out.append({"wood": g.wood.arrays(_Geo.local(f, -c)), "raw": g.raw.arrays(_Geo.local(f, -c)),
					"box": _Geo.local_box(f, box), "at": _Geo.local_point(f, c)})
	return out


## A torn end: strip k's width at `yb` (where its body stops) in fibres, each running on to its own
## length about `yc` (the break) the way `dir` goes, its end slanted through the board; the faces
## between them and at their ends torn (fresh wood). Both pieces of a break draw the same lengths.
static func _torn_end(g: _Geo, size: Vector3, es: PackedFloat32Array, k: int, K: int, yb: float, yc: float, dir: float,
		T: float, seed: int) -> void:
	var W := size[frame(size).y]
	var l := -W * 0.5 if k == 0 else es[k * 2 - 1]
	var r := W * 0.5 if k == K else es[k * 2]
	if r - l < 1e-4:
		return
	var nf := maxi(int(round((r - l) / 0.016)), 2)
	var tear := _c("tear_m", 0.06)
	var slant := _c("slant_m", 0.025)
	var ends := []  # [front end, back end] a fibre (y)
	for i in nf:
		var q := int(round((l + (r - l) * (i + 0.5) / nf) * 400.0))  # (by where it is across: the halves agree)
		var e := yc + tear * _n(seed, q)
		ends.append([e, e + slant * _n(seed + 7, q)])
	for i in nf:
		var xa := lerpf(l, r, float(i) / nf)
		var xb := lerpf(l, r, float(i + 1) / nf)
		var ef: float = ends[i][0]
		var eb: float = ends[i][1]
		# (front and back faces from the body to its ends)
		g.quad(g.wood, Vector3(xa, yb, T * 0.5), Vector3(xb, yb, T * 0.5), Vector3(xb, ef, T * 0.5), Vector3(xa, ef, T * 0.5), Vector3(0, 0, 1), &"face")
		g.quad(g.wood, Vector3(xa, yb, -T * 0.5), Vector3(xb, yb, -T * 0.5), Vector3(xb, eb, -T * 0.5), Vector3(xa, eb, -T * 0.5), Vector3(0, 0, -1), &"face")
		# Its end: torn, slanted through the board.
		g.quad(g.raw, Vector3(xa, ef, T * 0.5), Vector3(xb, ef, T * 0.5), Vector3(xb, eb, -T * 0.5), Vector3(xa, eb, -T * 0.5),
				Vector3(0, dir * T, dir * (ef - eb)).normalized() if absf(ef - eb) > 1e-5 else Vector3(0, dir, 0), &"end")
		# Its sides, where the fibre beside it is shorter (or it's the strip's edge).
		for s in 2:
			var x := xa if s == 0 else xb
			var j := i - 1 if s == 0 else i + 1
			var nfront := yb
			var nback := yb
			var raw := true
			if j >= 0 and j < nf:
				nfront = ends[j][0]
				nback = ends[j][1]
			else:
				raw = (k > 0) if s == 0 else (k < K)
			var f0 := nfront if (nfront - ef) * dir < 0.0 else ef
			var b0 := nback if (nback - eb) * dir < 0.0 else eb
			if absf(f0 - ef) < 1e-4 and absf(b0 - eb) < 1e-4:
				continue
			var nn := Vector3(-1 if s == 0 else 1, 0, 0)
			g.quad(g.raw if raw else g.wood, Vector3(x, f0, T * 0.5), Vector3(x, ef, T * 0.5), Vector3(x, eb, -T * 0.5), Vector3(x, b0, -T * 0.5), nn, &"edge")


# --- saved ----------------------------------------------------------------------------------------

## Every cracked member of a structure, by id: its record as it is.
static func state(s: Structure) -> Dictionary:
	var out := {}
	for id: StringName in s.members:
		var m: StructureMember = s.members[id]
		if m.has_meta(META):
			out[String(id)] = on(m).duplicate(true)
	return out


## Put back what `state` saved, drawn as it was.
static func restore(s: Structure, d: Dictionary) -> void:
	for id: String in d:
		var m: StructureMember = s.members.get(StringName(id))
		if m == null or not (d[id] is Dictionary):
			continue
		m.set_meta(META, (d[id] as Dictionary).duplicate(true))
		if not m.broken:
			rebuild(m)


# --- the mesh being made ----------------------------------------------------------------------------

## Arrays for one surface: positions in member space (the board's frame mapped to its axes), normals
## flat a face, texture coordinates in metres with the grain along u (as MemberMesh lays a box's).
class _Surf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func arrays(shift := Vector3.ZERO) -> Array:
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		var vv := v
		if shift != Vector3.ZERO:
			vv = PackedVector3Array()
			vv.resize(v.size())
			for i in v.size():
				vv[i] = v[i] + shift
		out[Mesh.ARRAY_VERTEX] = vv
		out[Mesh.ARRAY_NORMAL] = n
		out[Mesh.ARRAY_TEX_UV] = uv
		out[Mesh.ARRAY_TEX_UV2] = uv2
		out[Mesh.ARRAY_INDEX] = idx
		return out


class _Geo:
	const FACE := 0
	const EDGE := 1
	var f: Vector3i
	var size: Vector3
	var wood := _Surf.new()
	var raw := _Surf.new()
	## The strip being drawn's rigid place: turned about the grain at `pivot` across, set through it.
	var turn := 0.0
	var set_z := 0.0
	var pivot := 0.0

	func _init(frame_axes: Vector3i, s: Vector3) -> void:
		f = frame_axes
		size = s

	## A board-frame point (x across, y along, z through) in member space.
	static func local(fa: Vector3i, p: Vector3) -> Vector3:
		var o := Vector3.ZERO
		o[fa.y] = p.x
		o[fa.x] = p.y
		o[fa.z] = p.z
		return o

	static func local_point(fa: Vector3i, p: Vector3) -> Vector3:
		return local(fa, p)

	static func local_box(fa: Vector3i, b: AABB) -> AABB:
		return AABB(local(fa, b.position), local(fa, b.size))

	func _placed(p: Vector3) -> Vector3:
		if turn == 0.0 and set_z == 0.0:
			return p
		var dx := p.x - pivot
		var c := cos(turn)
		var s := sin(turn)
		return Vector3(pivot + dx * c - p.z * s, p.y, dx * s + p.z * c + set_z)

	func _turned(nn: Vector3) -> Vector3:
		if turn == 0.0:
			return nn
		var c := cos(turn)
		var s := sin(turn)
		return Vector3(nn.x * c - nn.z * s, nn.y, nn.x * s + nn.z * c)

	## A quad (board frame), its outward normal `nn`; `what` lays its texture: &"face" (u along, v
	## across), &"edge" (u along, v through), &"end" (u across, v through).
	func quad(sf: _Surf, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nn: Vector3, what: StringName) -> void:
		var L := size[f.x]
		var W := size[f.y]
		var T := size[f.z]
		var base := sf.v.size()
		var want := local(f, _turned(nn)).normalized()
		var ps: Array[Vector3] = [a, b, c, d]
		for p in ps:
			sf.v.append(local(f, _placed(p)))
			sf.n.append(want)
			match what:
				&"face":
					sf.uv.append(Vector2(p.y + L * 0.5, p.x + W * 0.5))
					sf.uv2.append(Vector2(L, W))
				&"edge":
					sf.uv.append(Vector2(p.y + L * 0.5, p.z + T * 0.5))
					sf.uv2.append(Vector2(L, T))
				_:
					sf.uv.append(Vector2(p.x + W * 0.5, p.z + T * 0.5))
					sf.uv2.append(Vector2(W, T))
		# Godot's front faces wind clockwise seen from outside: the cross product points in.
		var cr := (sf.v[base + 1] - sf.v[base]).cross(sf.v[base + 2] - sf.v[base])
		if cr.dot(want) > 0.0:
			sf.idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
		else:
			sf.idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	## A strip of quads between two rows of points (board frame), a[i]-b[i] each rung; `nn` the outward
	## normal a rung (one for all if one). `kind` lays its texture: FACE (u along, v across), EDGE (u along,
	## v through). Rungs share their vertices.
	func strip(sf: _Surf, a: PackedVector3Array, b: PackedVector3Array, nn: PackedVector3Array, kind: int) -> void:
		var count := a.size()
		if count < 2:
			return
		var L := size[f.x]
		var W := size[f.y]
		var T := size[f.z]
		var base := sf.v.size()
		var one := nn.size() == 1
		var want0 := local(f, _turned(nn[0])).normalized()
		var plain := turn == 0.0 and set_z == 0.0
		for i in count:
			var want := want0 if one else local(f, _turned(nn[i])).normalized()
			for p: Vector3 in [a[i], b[i]]:
				var q := p if plain else _placed(p)
				var o := Vector3.ZERO
				o[f.y] = q.x
				o[f.x] = q.y
				o[f.z] = q.z
				sf.v.append(o)
				sf.n.append(want)
				if kind == FACE:
					sf.uv.append(Vector2(p.y + L * 0.5, p.x + W * 0.5))
					sf.uv2.append(Vector2(L, W))
				else:
					sf.uv.append(Vector2(p.y + L * 0.5, p.z + T * 0.5))
					sf.uv2.append(Vector2(L, T))
		# Godot's front faces wind clockwise seen from outside (the cross product points in): one test,
		# on the first rung that isn't flat.
		var flip := false
		for i in count - 1:
			var p0 := sf.v[base + i * 2]
			var cr := (sf.v[base + i * 2 + 1] - p0).cross(sf.v[base + i * 2 + 2] - p0)
			if cr.length_squared() > 1e-16:
				flip = cr.dot(sf.n[base + i * 2]) > 0.0
				break
		for i in count - 1:
			var q := base + i * 2
			if flip:
				sf.idx.append_array([q, q + 2, q + 1, q + 1, q + 2, q + 3])
			else:
				sf.idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])

	## A torn fibre: a thin tetrahedron fast to the board along a-b (c under the surface), its tip out.
	func sliver(a: Vector3, b: Vector3, c: Vector3, tip: Vector3) -> void:
		var mid := (a + b + c + tip) * 0.25
		for t: Array in [[a, b, tip], [b, c, tip], [c, a, tip], [a, c, b]]:
			var p0: Vector3 = local(f, _placed(t[0]))
			var p1: Vector3 = local(f, _placed(t[1]))
			var p2: Vector3 = local(f, _placed(t[2]))
			var nn := (p1 - p0).cross(p2 - p0)
			if nn.length_squared() < 1e-14:
				continue
			nn = nn.normalized()
			var lm := local(f, _placed(mid))
			if nn.dot((p0 + p1 + p2) / 3.0 - lm) < 0.0:
				nn = -nn
			var base := raw.v.size()
			for p: Vector3 in [p0, p1, p2]:
				raw.v.append(p)
				raw.n.append(nn)
				raw.uv.append(Vector2(p.length() * 3.0, 0.0))
				raw.uv2.append(Vector2(0.05, 0.01))
			if (p1 - p0).cross(p2 - p0).dot(nn) > 0.0:
				raw.idx.append_array([base, base + 2, base + 1])
			else:
				raw.idx.append_array([base, base + 1, base + 2])
