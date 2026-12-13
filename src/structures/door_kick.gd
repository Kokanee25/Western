class_name DoorKick
extends RefCounted
## A door taking kicks (#1882; Sean, 2026-12-11: "I'd like to see it's a door, and maybe it starts to
## push in a little, deform a bit, so I have an idea something's about to happen, and I keep kicking
## until it breaks in"; "buckling of the wood and not the same thing every time"). One a leaf
## (`DoorLeaf.kick`), made on its first kick. Numbers: config/doors.json `kick`.
##
## Each kick is worked out, not played: its worth (its energy against a sound standing kick's, how
## square it lands, where) goes into the hold (the bar, the lock, the latch: a range of kicks drawn per
## door), into each plank by how near the boot it is (each plank its own strength, some knotty and
## weak), and into the hinges by how near them. What it's taken stays in the wood: the leaf bulges in
## at the hold (the bar bending behind it), dented where the boot went, its planks bowed between the
## battens and, past their strength, split along the grain where the boot drove them (a real gap,
## two boxes where there was one); it shudders on its hinges and springs back short of where it was.
## Drawn so: every part's own mesh bent by that field (MemberMesh.warped), the bar's with it. When the
## hold goes the door bursts in: the bar snaps where the boot drove it (or tears its bracket and drops
## whole), the split and loose planks come away in their pieces, the rest swings in hard on its
## hinges or, those torn, comes off whole. Every piece a plank, half a plank, a batten (`min_piece_m`):
## never chips. Seeded by the door's id and the game's `play_seed`, so a door's grain is its own and
## a new game's differs, and a test's run is the same every time.

const CONFIG_KEY := "kick"
## The tests' grain (0: the game's own, `Doors.grain`, drawn for a new game and kept by its save, so
## two games' doors break differently and a load's the same as it was).
static var play_seed := 0
static var _cfg := {}

var leaf: DoorLeaf
var b: Structure
var cfg: Dictionary
var rng := RandomNumberGenerator.new()
## What holds it shut (&"bar", &"locked", &"latch", &"none") and how far it's gone (0-1, broken at 1),
## out of `hold_need` sound kicks' worth at the best spot.
var hold_kind := &"latch"
var hold := 0.0
var hold_need := 1.6
## The hinges torn (0-1: off at `hinge_need`).
var hinge := 0.0
var hinge_need := 1.0
var kicks := 0
var burst := false
## How it burst: {bar: "snapped"/"dropped"/"", torn: bool, pieces: n, planks: [ids]}.
var how := {}
## The bulge in at the hold (m), the dents (u, v, depth m, radius m).
var bow := 0.0
var dents: Array[Vector4] = []
## Its planks: {m, u0, u1, need, dmg, split (fraction across it, -1 whole)}.
var planks: Array[Dictionary] = []
## The bar across it, inside (barred: the cabin's), and its place before any kick.
var bar: StructureMember
var _bar_rest := Transform3D()
## The last kick: {worth, hold, stage, split: [plank i], burst}.
var last := {}
## Which way the kicks drive it (+1 the way it opens, -1 against: the leaf's face's normal).
var way := 1.0
var _shudder := 0.0
var _shudder_v := 0.0
var _rest_deg := 0.0
var _remesh: Array[StructureMember] = []
var _swing_v := 0.0
var _ticker: Node


## Its kick state, made on first asking (the door's own grain from its id).
static func of(d: DoorLeaf, bar_member: StructureMember = null) -> DoorKick:
	if d == null:
		return null
	if d.kick == null:
		var k := DoorKick.new()
		k._setup(d, bar_member)
		d.kick = k
	return d.kick


## A door a mission hangs itself (not the town's Doors: the cabin's barred door): its leaf from its
## hinge plank `first` (a BattenDoor's, shut), found by a boot (meta `door_leaf`), with its kicks.
static func hung(b: Structure, first: StructureMember, bar_member: StructureMember = null) -> DoorLeaf:
	if first == null or b == null:
		return null
	var parts := BattenDoor.parts(b, first)
	var more: Array[StructureMember] = []
	for m in parts:
		if m != first:
			more.append(m)
	var d := DoorLeaf.of(b, first, more)
	if d == null:
		return null
	d.deg = 0.0
	d.target = 0.0
	d.lock = &"barred" if bar_member != null else &"latch"
	d.outside = true
	for m in parts:
		m.set_meta(&"door_leaf", d)
	DoorKick.of(d, bar_member)
	return d


## A point on the leaf's outer face (world): `across` of its width from the hinge, `v` m up its foot.
func face_point(across: float, v: float) -> Vector3:
	var s := leaf.hinge + leaf.dir_at(_rest_deg) * width() * across - normal() * 0.03
	s.y = leaf.y0 + v
	return b.global_transform * s


static func config() -> Dictionary:
	if _cfg.is_empty():
		_cfg = (Doors.config().get(CONFIG_KEY, {}) as Dictionary)
	return _cfg


func _setup(d: DoorLeaf, bar_member: StructureMember) -> void:
	leaf = d
	b = d.building
	cfg = config()
	var grain := play_seed
	if grain == 0 and b.is_inside_tree():
		var doors := Doors.find(b.get_tree())
		grain = doors.grain if doors else 0
	rng.seed = hash(String(d.id)) ^ (grain * 7919)
	bar = bar_member
	if bar:
		_bar_rest = bar.transform
	hold_kind = &"bar" if bar != null else d.lock
	if d.lock_broken and hold_kind != &"bar":
		hold_kind = &"latch"
	var r: Array = (cfg.get("hold", {}) as Dictionary).get(String(hold_kind), [1.3, 1.9])
	hold_need = rng.randf_range(float(r[0]), float(r[1]))
	var ht: Array = cfg.get("hinge_tear", [0.8, 1.5])
	hinge_need = rng.randf_range(float(ht[0]), float(ht[1]))
	_rest_deg = d.deg
	var pr: Array = cfg.get("plank", [2.4, 4.2])
	for m in d.members:
		if not is_instance_valid(m) or not m.has_meta(&"leaf_span"):
			continue
		var span: Vector2 = m.get_meta(&"leaf_span")
		var need := rng.randf_range(float(pr[0]), float(pr[1]))
		if rng.randf() < float(cfg.get("knot_chance", 0.35)):
			need *= float(cfg.get("knot", 0.65))  # (a knot across it: it goes there first)
		planks.append({"m": m, "u0": span.x, "u1": span.y, "need": need, "dmg": 0.0, "split": -1.0,
				"tw": 1.0 if (hash(String(m.member_id)) & 2) == 0 else -1.0})
	_measure()


# --- the leaf's own frame ---------------------------------------------------------------------------

## The leaf's width (m).
func width() -> float:
	return leaf.width


## (u along the leaf from its hinge, v up from its foot) of a point in the structure's space.
func uv(s: Vector3) -> Vector2:
	return Vector2((s - leaf.hinge).dot(leaf.dir_at(_rest_deg)), s.y - leaf.y0)


## The way the leaf's face points as it opens (structure space).
func normal() -> Vector3:
	var r := deg_to_rad(_rest_deg)
	return (-leaf.shut_dir * sin(r) + leaf.open_dir * cos(r)).normalized()


## The hold's height on the leaf (the bar's, else a hand's at the latch).
func hold_v() -> float:
	if bar and is_instance_valid(bar):
		return _bar_rest.origin.y - leaf.y0
	return 1.0


## How far in the leaf stands at (u, v) (m, the way the kicks drive it): the bulge at the hold
## (most at the latch side, where nothing but the hold has it; the hinge side held by its straps but
## giving with them) and the dents.
func depth_at(u: float, v: float) -> float:
	var w := maxf(width(), 0.1)
	var across := clampf(u / w, 0.0, 1.0)
	var up := clampf(absf(v - hold_v()) / maxf(leaf.height, 0.5), 0.0, 1.0)
	var d := bow * (0.3 + 0.7 * across) * (1.0 - 0.45 * up * up)
	for dn in dents:
		var du := (u - dn.x) / dn.w
		var dv := (v - dn.y) / (dn.w * 1.8)  # (the grain runs up: a dent is long along it)
		d += dn.z * exp(-(du * du + dv * dv))
	return d * way


## A plank's own give (m, the way the kicks drive it) at (u, v): pushed in off its nails by how hard
## it's been hit, most between the battens; twisted on its length so one edge stands proud of the
## next plank's (the leaf reads as boards, stepped, not one sheet); a split plank's latch half
## further in (Sean, 2026-12-13: "the door to actually bow or bend").
func _plank_bow(p: Dictionary, v: float, u := -1.0) -> float:
	var h := maxf(leaf.height - 0.44, 0.3)
	var t := clampf((v - 0.22) / h, 0.0, 1.0)
	var dm := minf(float(p.dmg), 1.2)
	var s := sin(PI * t)
	var d := dm * float(cfg.get("give_m", 0.03)) * (0.35 + 0.65 * s)
	if u >= 0.0:
		var u0 := float(p.u0)
		var u1 := float(p.u1)
		var across := clampf((u - u0) / maxf(u1 - u0, 0.01), 0.0, 1.0)
		d += dm * float(cfg.get("twist_m", 0.012)) * (across * 2.0 - 1.0) * float(p.get("tw", 1.0)) * (0.5 + 0.5 * s)
		if float(p.split) > 0.0 and across > float(p.split):
			d += dm * float(cfg.get("split_step_m", 0.022)) * s
	return d * way


## The plank under u (the nearest, off the leaf's edges).
func _plank_at(u: float) -> Dictionary:
	var best := {}
	var gap := INF
	for p in planks:
		var g := maxf(float(p.u0) - u, u - float(p.u1))
		if g < gap:
			gap = g
			best = p
	return best


## How far in the leaf stands at (u, v) (m, the way the kicks drive it): the bulge, the dents, the
## planks' own give, and the latch side rocked in on the hinges as the hold goes (a slit of dark at
## the latch jamb); never further than what stands behind it, nor past the bar at its height.
func field(u: float, v: float, pl: Variant = null) -> float:
	var p: Dictionary = pl if pl != null else _plank_at(u)
	var d := depth_at(u, v)
	if not p.is_empty():
		d += _plank_bow(p, v, u)
	var across := clampf(u / maxf(width(), 0.1), 0.0, 1.0)
	d += pow(clampf(hold, 0.0, 1.0), 1.5) * float(cfg.get("rock_m", 0.03)) * across * way
	return _held_back(u, v, d)


## `d` (m, along the leaf's normal) held to the room behind the leaf at (u, v) and to the bar.
func _held_back(u: float, v: float, d: float) -> float:
	var dw := d * way
	if dw <= 0.0:
		return d
	dw = minf(dw, _room_at(u, v))
	if _bar_leads():
		var near := clampf(1.0 - (absf(v - hold_v()) - 0.08) / 0.3, 0.0, 1.0)
		dw = lerpf(dw, minf(dw, bar_bend(u) + 0.004), near)
	return dw * way


## The bar's own bend at u (m, the way it's driven): bowed between its brackets as the hold goes.
func bar_bend(u: float) -> float:
	var lo := -0.12
	var hi := width() + 0.12
	var f := clampf((u - lo) / (hi - lo), 0.0, 1.0)
	return pow(clampf(hold, 0.0, 1.0), 1.3) * float(cfg.get("bar_flex", 0.035)) * sin(PI * f)


## The bar is on the side the kicks drive the leaf toward (else the leaf leaves it standing).
func _bar_leads() -> bool:
	if bar == null or not is_instance_valid(bar):
		return false
	return ((_bar_rest.origin - leaf.hinge).dot(_rest_normal()) - _mid) * way > 0.0


# --- what stands behind the leaf (a wall, a chair, a man): the bend never goes into it ------------

const ROOM_NU := 6
const ROOM_NV := 8
## The room behind the leaf (m the way it's driven, past its furthest part), on a grid over its face.
var _room := PackedFloat32Array()
## The planks' middle plane (m along the leaf's normal from the hinge) and the leaf's furthest part
## beyond it each way (m: [the way +normal, the way -normal]).
var _mid := 0.0
var _reach := Vector2(0.04, 0.04)


func _measure() -> void:
	var n := _rest_normal()
	var sum := 0.0
	for p in planks:
		sum += (leaf.rest_transform(p.m, _rest_deg).origin - leaf.hinge).dot(n)
	_mid = sum / maxf(planks.size(), 1)
	var r := Vector2.ZERO
	for m in leaf.members:
		if not is_instance_valid(m):
			continue
		var t := leaf.rest_transform(m, _rest_deg)
		var off := (t.origin - leaf.hinge).dot(n) - _mid
		var half := 0.5 * absf((t.basis * Vector3(m.size.x, 0, 0)).dot(n)) + 0.5 * absf((t.basis * Vector3(0, m.size.y, 0)).dot(n)) \
				+ 0.5 * absf((t.basis * Vector3(0, 0, m.size.z)).dot(n))
		r.x = maxf(r.x, off + half)
		r.y = maxf(r.y, -off + half)
	_reach = r


## Cast the room behind the leaf afresh (after each kick: a man may have stepped up to it).
func _cast_room() -> void:
	_room.resize(ROOM_NU * ROOM_NV)
	_room.fill(99.0)
	if not b.is_inside_tree():
		return
	var space := b.get_world_3d().direct_space_state
	var ex: Array[RID] = []
	for m in leaf.members:
		if is_instance_valid(m):
			ex.append(m.get_rid())
	if bar and is_instance_valid(bar):
		ex.append(bar.get_rid())
	var n := _rest_normal()
	var dir := n * way
	var reach := _reach.x if way > 0.0 else _reach.y
	var w := b.global_transform
	var along := leaf.dir_at(_rest_deg)
	for j in ROOM_NV:
		for i in ROOM_NU:
			var u := width() * (0.06 + 0.88 * i / float(ROOM_NU - 1))
			var v := leaf.height * (0.05 + 0.9 * j / float(ROOM_NV - 1))
			var s := leaf.hinge + along * u + n * _mid
			s.y = leaf.y0 + v
			var from := w * s
			var to := w * (s + dir * (reach + 0.4))
			var q := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.PEOPLE | Layers.DEBRIS, ex)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				_room[j * ROOM_NU + i] = maxf(from.distance_to(hit.position) - reach - 0.008, 0.0)


## The room at (u, v): the grid's least about it (m).
func _room_at(u: float, v: float) -> float:
	if _room.is_empty():
		return 99.0
	var fi := clampf((u / maxf(width(), 0.1) - 0.06) / 0.88, 0.0, 1.0) * (ROOM_NU - 1)
	var fj := clampf((v / maxf(leaf.height, 0.1) - 0.05) / 0.9, 0.0, 1.0) * (ROOM_NV - 1)
	var i0 := int(floor(fi))
	var j0 := int(floor(fj))
	var i1 := mini(i0 + 1, ROOM_NU - 1)
	var j1 := mini(j0 + 1, ROOM_NV - 1)
	var a := lerpf(_room[j0 * ROOM_NU + i0], _room[j0 * ROOM_NU + i1], fi - i0)
	var c := lerpf(_room[j1 * ROOM_NU + i0], _room[j1 * ROOM_NU + i1], fi - i0)
	return lerpf(a, c, fj - j0)


# --- a kick ------------------------------------------------------------------------------------------

## A kick lands at `at` (world), the boot going `dir` (world), with `joules` behind it, the boot at
## `boot_y` (world height). Returns {worth, stage (&"held", &"gave", &"split", &"burst"), hold, split}.
func take(at: Vector3, dir: Vector3, joules: float, boot_y: float, by: Node = null) -> Dictionary:
	if burst:
		return {"worth": 0.0, "stage": &"open", "hold": hold}
	var w := b.global_transform
	var inv := w.affine_inverse()
	var n_w := (w.basis * normal()).normalized()
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var square := flat.dot(n_w)
	if kicks == 0 and absf(square) > 0.05:
		way = signf(square)
	var sq := square * square
	var worth := minf(joules / float(cfg.get("sound_j", 686.0)), float(cfg.get("most", 1.6)))
	worth *= sq if absf(square) >= float(cfg.get("square_min", 0.15)) else sq * 0.25
	var p := uv(inv * at)
	var u := clampf(p.x, 0.0, width())
	var v := clampf(boot_y - w.origin.y - leaf.y0, 0.25, leaf.height - 0.25)
	# Where: the latch side best (the hold is there), the hinge side less; far off the hold's height less.
	var across := clampf(u / maxf(width(), 0.1), 0.0, 1.0)
	var spot := lerpf(float(cfg.get("hinge_side", 0.72)), 1.0, across) \
			* (1.0 - 0.2 * clampf(absf(v - hold_v()) / 0.9, 0.0, 1.0))
	var jit := float(cfg.get("jitter", 0.05))
	var k := worth * spot * (1.0 + rng.randf_range(-jit, jit))
	kicks += 1
	if hold_need > 0.0:
		hold += k / hold_need
	else:
		hold = 1.0
	hinge += k * (0.3 + 0.7 * (1.0 - across)) * 0.22 / maxf(hinge_need, 0.1)
	var split: Array[int] = []
	var spread := float(cfg.get("spread", 0.2))
	for i in planks.size():
		var pl := planks[i]
		var c := (float(pl.u0) + float(pl.u1)) * 0.5
		var near := exp(-pow((c - u) / spread, 2.0))
		var was := float(pl.dmg)
		pl.dmg = was + k * near / float(pl.need)
		if was < float(cfg.get("split", 0.42)) and float(pl.dmg) >= float(cfg.get("split", 0.42)):
			# Along its grain where the boot drove it (or near: the grain wanders).
			var f := clampf((u - float(pl.u0)) / maxf(float(pl.u1) - float(pl.u0), 0.01) + rng.randf_range(-0.12, 0.12), 0.3, 0.7)
			pl.split = f
			split.append(i)
	bow = minf(bow + float(cfg.get("bow_m", 0.018)) * k * rng.randf_range(0.8, 1.2), float(cfg.get("bow_most", 0.075)))
	dents.append(Vector4(u, v, float(cfg.get("dent_m", 0.012)) * k * rng.randf_range(0.7, 1.3),
			float(cfg.get("dent_r", 0.22)) * rng.randf_range(0.8, 1.2)))
	if dents.size() > 8:
		dents.remove_at(0)
		dents[0].z += 0.004  # (the oldest kept in the bow)
	# The shudder: a knock on the leaf's hinge spring, springing back.
	var hz := float(cfg.get("shudder_hz", 7.0))
	_shudder_v += deg_to_rad(float(cfg.get("shudder_deg", 2.2))) * TAU * hz * minf(k, 1.6) * way
	var stage := &"held" if k < 0.15 else &"gave"
	if not split.is_empty():
		stage = &"split"
	last = {"worth": k, "hold": hold, "split": split, "stage": stage, "u": u, "v": v, "kicks": kicks}
	_effects(at, n_w, k, stage, by)
	if hold >= 1.0 - 0.0001:
		_burst(at, n_w * way, k, u, v, by)
		last.stage = &"burst"
	else:
		_cast_room()
		_queue_bends()
	_tick()
	return last


## What a kick sounds and looks like: the boot and the door's mass, the hold groaning by how far
## it's gone, wood splitting where a plank went; dust shaken off its boards and out of its head.
func _effects(at: Vector3, n_w: Vector3, k: float, stage: StringName, by: Node) -> void:
	if not b.is_inside_tree():
		return
	var host: Node = by if by != null else b
	var mid := b.global_transform * leaf.middle_local()
	if GameAudio.enabled():
		GameAudio.play(host, &"door_kick", at, {"volume_db": lerpf(-4.0, 2.0, clampf(k, 0.0, 1.0)), "pitch": rng.randf_range(0.9, 1.08)})
		if hold > 0.25:
			GameAudio.play(host, &"wood_groan", mid + Vector3.UP * (hold_v() - 1.0), {"volume_db": lerpf(-14.0, -1.0, clampf(hold, 0.0, 1.0)),
					"pitch": rng.randf_range(0.85, 1.1) - hold * 0.15, "after": 0.03})
		if stage == &"split" or hold > 0.6:
			GameAudio.play(host, &"wood_split", at, {"volume_db": -6.0 + hold * 5.0, "pitch": rng.randf_range(0.9, 1.15), "after": 0.05})
	var dust := Color(0.62, 0.56, 0.47)
	var host2: Node = b.get_parent() if b.get_parent() else b
	# A haze out of the cracks where the boot went in, and the dust of years shaken out of the head
	# (soft puffs: ImpactEffects.burst's solid bits read as square chips falling, Sean 2026-12-13).
	_dust(host2, at, -n_w * way, dust, int(4 + 6 * k), 0.6, 0.22, 1.6)
	var head := b.global_transform * (leaf.hinge + leaf.dir_at(_rest_deg) * width() * 0.5)
	head.y = b.global_transform.origin.y + leaf.y0 + leaf.height
	_dust(host2, head, Vector3.DOWN, dust, int(3 + 5 * k), 0.25, 0.3, 2.2)
	Events.noise.emit(at, 18.0 + 10.0 * k, &"crash", by)


# --- the burst ---------------------------------------------------------------------------------------

func _burst(at: Vector3, push_dir: Vector3, k: float, u: float, v: float, by: Node) -> void:
	burst = true
	leaf.lock_broken = true
	if leaf.lock != &"none":
		leaf.lock = &"latch"
	# A board burst off its nails goes over inward and skids (~1.5-2.5 m/s: the boot's speed shared with
	# the leaf's mass, and the nails' hold taken out of it), not flung across the room.
	var speed := 1.0 + 0.7 * minf(k, 1.5)
	var broke: Array[StringName] = []
	how = {"bar": "", "torn": false, "pieces": 0, "planks": []}
	# The hold: the bar snaps where the boot drove it, or tears its far bracket and drops whole.
	if bar and is_instance_valid(bar) and not bar.broken:
		bar.transform = _bar_rest
		if rng.randf() < float(cfg.get("bar_snaps", 0.65)):
			var ax := bar.axis_index()
			var len := bar.size[ax]
			var along := (bar.global_transform.affine_inverse() * at)[ax]
			var lo := -len * 0.5 + maxf(float(cfg.get("min_piece_m", 0.3)), len * 0.3)
			along = clampf(along + rng.randf_range(-0.06, 0.06), lo, -lo)
			var a := AABB(Vector3.ZERO, bar.size)
			a.position = -bar.size * 0.5
			var a1 := a
			a1.size[ax] = along - a.position[ax]
			var a2 := a
			a2.position[ax] = along
			a2.size[ax] = len * 0.5 - along
			_to_pieces(bar, [a1, a2], push_dir * speed * 0.9, by)
			how.bar = "snapped"
		else:
			_to_pieces(bar, [AABB(-bar.size * 0.5, bar.size)], push_dir * speed * 0.6, by)
			how.bar = "dropped"
		broke.append(bar.member_id)
	# The planks that went (split, or loose): away in their pieces. At least the worst goes: a hold
	# gone leaves a door that bursts.
	var worst := -1
	for i in planks.size():
		if worst < 0 or float(planks[i].dmg) > float(planks[worst].dmg):
			worst = i
	# Torn off its hinges: past what their screws hold, or loosened enough by the kicks that the burst
	# finishes them (a door's screws in old jamb wood: by how far they've worked loose).
	var tear := hinge >= 1.0 or rng.randf() < hinge * float(cfg.get("tear_loose", 0.9))
	var gone: Array[StructureMember] = []
	for i in planks.size():
		var pl := planks[i]
		var m: StructureMember = pl.m
		if not is_instance_valid(m) or m.broken or m.has_meta(&"leaf_parts"):
			continue  # (the hinge plank goes with the leaf)
		if tear or (float(pl.dmg) < float(cfg.get("split", 0.42)) and i != worst):
			continue  # (torn off its hinges, the door goes whole, its split planks with it)
		var boxes := _plank_boxes(pl, v)
		var throw := push_dir * speed * rng.randf_range(0.7, 1.1) + Vector3.UP * rng.randf_range(0.05, 0.3)
		_to_pieces(m, boxes, throw, by)
		(how.planks as Array).append(String(m.member_id))
		gone.append(m)
		broke.append(m.member_id)
	leaf.drop_members(gone)
	_take_fittings(gone)
	# The rest: off its torn hinges whole, or swung in hard on them.
	var rest: Array[StructureMember] = []
	for m in leaf.members:
		if is_instance_valid(m) and not m.broken and m.get_parent() == b:
			rest.append(m)
	if tear and not rest.is_empty():
		how.torn = true
		_tear_off(rest, push_dir * speed * 0.75, by)
		for m in rest:
			broke.append(m.member_id)
		leaf.drop_members(rest)
	else:
		_queue_bends()
		_swing_v = float(cfg.get("burst_dps", 420.0)) * minf(0.6 + 0.4 * k, 1.3)
	how.pieces = _pieces_made
	for id in broke:
		Events.member_broken.emit(id)
	if b.is_inside_tree():
		var mid := b.global_transform * leaf.middle_local()
		if GameAudio.enabled():
			GameAudio.play(by if by else b, &"wood_split", at, {"volume_db": 4.0})
			GameAudio.play(by if by else b, &"timber_crack", mid + Vector3.UP * 0.4, {"volume_db": 2.0, "after": 0.04})
			GameAudio.play(by if by else b, &"timber_crash", mid, {"volume_db": 0.0, "after": 0.32})
		_dust(b.get_parent() if b.get_parent() else b, mid + Vector3.UP * 0.4, push_dir, Color(0.6, 0.54, 0.46), 22, 1.4, 0.45, 2.6)
		Events.noise.emit(at, 30.0, &"crash", by)
		Events.deed.emit(by, &"damage", null, at)
	b.mark_dirty(leaf.id)
	b.settle_soon()


## A plank's pieces (member space): split along its grain into two, and past `dmg` 1.3 sometimes
## broken across where the boot drove it too; none shorter than `min_piece_m`.
func _plank_boxes(pl: Dictionary, v: float) -> Array:
	var m: StructureMember = pl.m
	var s := m.size
	var a := AABB(-s * 0.5, s)
	var out := [a]
	if float(pl.split) > 0.0:
		var f := float(pl.split)
		var l := a
		l.size.x = s.x * f - 0.002
		var r := a
		r.position.x = -s.x * 0.5 + s.x * f + 0.002
		r.size.x = s.x * (1.0 - f) - 0.002
		out = [l, r]
	var least := float(cfg.get("min_piece_m", 0.3))
	if float(pl.dmg) > 1.3 and rng.randf() < 0.55:
		var cut := clampf(v - s.y * 0.5 + rng.randf_range(-0.1, 0.1), -s.y * 0.5 + least, s.y * 0.5 - least)
		var more := []
		for box: AABB in out:
			var lo := box
			lo.size.y = cut - box.position.y
			var hi := box
			hi.position.y = cut
			hi.size.y = box.end.y - cut
			more.append_array([lo, hi])
		out = more
	return out


var _pieces_made := 0
var _made: Array[RigidBody3D] = []


## `m` gone into the world as `boxes` (member space), each its own piece of rubble flung at `throw`.
func _to_pieces(m: StructureMember, boxes: Array, throw: Vector3, by: Node) -> void:
	var t := m.global_transform
	b.unbatch(m)
	m.broken = true
	b.mark_dirty(m.member_id)
	for c in m.get_children():
		if c is MeshInstance3D or c is CollisionShape3D:
			c.queue_free()
	m.pieces = []
	m.own_pieces()
	m.set_meta(&"snapped", true)
	var whole := maxf(m.size.x * m.size.y * m.size.z, 1e-6)
	var mass := m.weight(b.tuning) / 9.81
	var i := 0
	for box: AABB in boxes:
		var rb: RigidBody3D = b._new_rubble([m.member_id])
		rb.global_transform = t * Transform3D(Basis(), box.get_center())
		var mi := MeshInstance3D.new()
		mi.mesh = MemberMesh.box(box.size)
		mi.material_override = WoodMaterials.get_material(m.drawn_wood(), hash(String(m.member_id) + str(i)))
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.shape = b._box_shape(box.size)
		rb.add_child(cs)
		m.pieces.append([mi, cs])
		# Torn off the nails: it goes past the battens and the leaf it left, not caught on them.
		for o in leaf.members:
			if is_instance_valid(o) and o != m and not o.broken:
				rb.add_collision_exception_with(o)
		if bar and is_instance_valid(bar) and bar != m and not bar.broken:
			rb.add_collision_exception_with(bar)
		_made.append(rb)
		rb.mass = maxf(mass * box.size.x * box.size.y * box.size.z / whole, 0.2)
		# Over inward from its foot, a little this way or that (it goes where it was driven: the lane
		# by a door is a man's way in, #1091).
		rb.linear_velocity = throw + Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))
		rb.angular_velocity = throw.normalized().cross(Vector3.DOWN) * rng.randf_range(1.2, 2.6) \
				+ Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3))
		if by != null:
			b.set_meta(&"broken_by", [by, Engine.get_physics_frames()])
		i += 1
		_pieces_made += 1


## The iron on a plank that went (its pull) goes with it: screwed to it, not to the rest.
func _take_fittings(gone: Array[StructureMember]) -> void:
	if gone.is_empty():
		return
	var moved: Array[StructureMember] = []
	for m in leaf.members:
		if not is_instance_valid(m) or m.broken or m.get_meta(&"door_part", &"") != &"pull":
			continue
		var u := uv(m.position).x
		for g in gone:
			var span: Vector2 = g.get_meta(&"leaf_span", Vector2(-1, -1))
			if u < span.x or u > span.y:
				continue
			var best: RigidBody3D = null
			for rb in _made:
				if is_instance_valid(rb) and (rb.get_meta(&"members", []) as Array).has(g.member_id):
					if best == null or rb.global_position.distance_to(m.global_position) < best.global_position.distance_to(m.global_position):
						best = rb
			if best == null:
				continue
			var t := m.global_transform
			b.unbatch(m)
			m.broken = true
			b.mark_dirty(m.member_id)
			var mi := m.drawn_node()
			for c in m.get_children():
				if c is MeshInstance3D and c != mi:
					c.queue_free()
				elif c is CollisionShape3D:
					c.queue_free()
			if mi:
				mi.reparent(best, true)
				mi.global_transform = t
			m.pieces = []
			best.set_meta(&"broken_up", true)  # (one piece, the pull on its plank: never apart)
			moved.append(m)
			break
	leaf.drop_members(moved)


## What's left of the leaf off its torn hinges: one piece of all of them (it comes apart into its
## planks and battens where it lands hard: Structure._break_up).
func _tear_off(rest: Array[StructureMember], throw: Vector3, by: Node) -> void:
	var first := rest[0]
	var ids: Array[StringName] = []
	for m in rest:
		ids.append(m.member_id)
	var rb: RigidBody3D = b._new_rubble(ids)
	rb.global_transform = first.global_transform
	var mass := 0.0
	for m in rest:
		var t := m.global_transform
		b.unbatch(m)
		m.broken = true
		b.mark_dirty(m.member_id)
		var mi := m.drawn_node()
		var cs: CollisionShape3D = null
		for c in m.get_children():
			if c is CollisionShape3D:
				cs = c
		if mi == null or cs == null:
			continue
		mi.reparent(rb, true)
		cs.reparent(rb, true)
		mi.global_transform = t
		cs.global_transform = t
		m.pieces = []
		m.own_pieces()
		m.pieces.append([mi, cs])
		mass += m.weight(b.tuning) / 9.81
		_pieces_made += 1
	rb.mass = maxf(mass, 1.0)
	rb.set_meta(&"broken_up", true)  # (a door off its hinges stays a door: its battens hold it)
	rb.linear_velocity = throw + Vector3.UP * 0.2
	# Over inward from its foot (the hinges let go at the top first), turning a little on them.
	var over := Vector3.UP.cross(throw.normalized()) if throw.length() > 0.01 else Vector3.ZERO
	rb.angular_velocity = over * rng.randf_range(1.4, 2.4) + (b.global_transform.basis * leaf._axis()) * rng.randf_range(0.3, 0.9) * way
	if by != null:
		b.set_meta(&"broken_by", [by, Engine.get_physics_frames()])


# --- drawn ------------------------------------------------------------------------------------------

func _queue_bends() -> void:
	for m in leaf.members:
		if is_instance_valid(m) and not m.broken and not _remesh.has(m):
			_remesh.append(m)
	if bar and is_instance_valid(bar) and not bar.broken and not _remesh.has(bar):
		_remesh.append(bar)


## Bend everything waiting now (the tests; the ticker does a few a frame).
func bend_all() -> void:
	while not _remesh.is_empty():
		_bend(_remesh.pop_front())


## `m`'s mesh bent to where the kicks have left the leaf (its own frame at rest), split where its
## plank split. Drawn on its own from now (out of its building's batch).
func _bend(m: StructureMember) -> void:
	if not is_instance_valid(m) or m.broken or m.get_parent() != b:
		return
	var mi := m.drawn_node()
	if mi == null:
		return
	b.unbatch(m)
	m.set_meta(&"kicked", true)
	var is_bar := m == bar
	var t := _bar_rest if is_bar else m.transform
	if not is_bar:
		# Its place with the leaf at rest (not mid-shudder).
		t = leaf.rest_transform(m, _rest_deg)
	var to_local := t.basis.inverse()
	var n := normal() if not is_bar else _rest_normal()
	var pl: Variant = null
	for p in planks:
		if p.m == m:
			pl = p
	var boxes: Array = [AABB(-m.size * 0.5, m.size)]
	if pl != null and float(pl.split) > 0.0:
		boxes = _plank_boxes({"m": m, "split": pl.split, "dmg": 0.0}, 0.0)
	elif m.get_meta(&"door_part", &"") == &"" and not is_bar and m.size.y > 1.0:
		# A slab leaf: drawn in upright strips, so it bends across its width too.
		boxes = _strips(m.size)
	# Which side of the planks it's on: a part ahead of them the way they're driven (the battens, the
	# brace, kicked from outside) goes at least as far as the planks it lies on; one behind (the
	# straps, the pull) no further: never through them.
	var ahead := ((t.origin - leaf.hinge).dot(_rest_normal()) - _mid) * way > 0.0
	var arrays := []
	for bi in boxes.size():
		var box: AABB = boxes[bi]
		var c := box.get_center()
		var warp := func(q: Vector3) -> Vector3:
			var lp := c + q
			var s := t * lp
			var d := 0.0
			if is_bar:
				var bu := (s - leaf.hinge).dot(leaf.shut_dir)
				d = bar_bend(bu) * way if _bar_leads() else 0.0
			else:
				var p := uv(s)
				if pl != null:
					d = field(p.x, p.y, pl)
				else:
					d = _carried(p.x, p.y, ahead)
			return lp + to_local * (n * d)
		var segs := clampi(int(ceil(maxf(box.size.x, maxf(box.size.y, box.size.z)) / 0.08)), 2, 24)
		arrays.append(MemberMesh.arrays_of(MemberMesh.warped(box.size, segs, warp)))
	arrays = [_smoothed(_joined(arrays))]
	mi.mesh = MemberMesh.made(arrays[0])


## Where a part laid over the planks stands at (u, v): with the plank under it that's gone furthest
## (ahead of them) or least (behind), over its width, so it never sinks into one.
func _carried(u: float, v: float, ahead: bool) -> float:
	var best := 0.0
	var first := true
	for du: float in [-0.08, -0.05, -0.025, 0.0, 0.025, 0.05, 0.08]:
		for dv: float in [-0.05, 0.0, 0.05]:
			var x := clampf(u + du, 0.0, width())
			var d := field(x, v + dv) * way
			if first or (d > best if ahead else d < best):
				best = d
				first = false
	if ahead:
		best = minf(best, _room_at(u, v))  # (the window may reach past what stands behind it here)
	return best * way


## The bent faces shaded as they now lie (each face's normals from its own triangles: a bow catches
## the light along it; the box's corners stay sharp).
static func _smoothed(a: Array) -> Array:
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var was: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var acc := PackedVector3Array()
	acc.resize(verts.size())
	for i in range(0, idx.size(), 3):
		var i0 := idx[i]
		var i1 := idx[i + 1]
		var i2 := idx[i + 2]
		var f := (verts[i1] - verts[i0]).cross(verts[i2] - verts[i0])
		if f.dot(was[i0]) < 0.0:
			f = -f
		acc[i0] += f
		acc[i1] += f
		acc[i2] += f
	for i in acc.size():
		acc[i] = acc[i].normalized() if acc[i].length_squared() > 1e-14 else was[i]
	a[Mesh.ARRAY_NORMAL] = acc
	return a


func _rest_normal() -> Vector3:
	var r := deg_to_rad(_rest_deg)
	return (-leaf.shut_dir * sin(r) + leaf.open_dir * cos(r)).normalized()


static func _strips(size: Vector3) -> Array:
	var across := 0 if size.x >= size.z else 2
	var n := 4
	var out := []
	for i in n:
		var a := AABB(-size * 0.5, size)
		a.size[across] = size[across] / n
		a.position[across] = -size[across] * 0.5 + size[across] * i / n
		out.append(a)
	return out


static func _joined(list: Array) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for a: Array in list:
		var base := verts.size()
		verts.append_array(a[Mesh.ARRAY_VERTEX])
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		uvs.append_array(a[Mesh.ARRAY_TEX_UV])
		if a[Mesh.ARRAY_TEX_UV2] != null:
			uv2.append_array(a[Mesh.ARRAY_TEX_UV2])
		for i: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(base + i)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV] = uvs
	if uv2.size() == verts.size():
		out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_INDEX] = idx
	return out


# --- the moment after: shudder, the burst's swing, the bends drawn over a few frames ----------------

## Busy (shuddering, swinging or bending still).
func moving() -> bool:
	return not _remesh.is_empty() or absf(_shudder) > 0.0005 or absf(_shudder_v) > 0.005 or absf(_swing_v) > 1.0


func step(delta: float) -> void:
	# A couple of parts bent a frame (each ~0.3 ms): the work of a kick spread, nothing faked.
	for i in 3:
		if _remesh.is_empty():
			break
		_bend(_remesh.pop_front())
	if absf(_swing_v) > 1.0:
		var to := leaf.deg + _swing_v * delta
		var top := leaf.max_deg
		if to >= top:
			to = top
			_swing_v = -_swing_v * 0.25  # (off the wall, back a little)
		elif to <= 0.0:
			to = 0.0
			_swing_v = 0.0
		_swing_v *= exp(-1.2 * delta)
		leaf.pose(to)
		leaf.target = to
		_rest_deg = to
		if absf(_swing_v) <= 1.0:
			_swing_v = 0.0
		for m in leaf.members:
			if is_instance_valid(m):
				Sight.changed(m, true)
		return
	var hz := float(cfg.get("shudder_hz", 7.0))
	var w0 := TAU * hz
	_shudder_v += (-w0 * w0 * _shudder - 2.0 * 0.28 * w0 * _shudder_v) * delta
	_shudder += _shudder_v * delta
	if absf(_shudder) < 0.0005 and absf(_shudder_v) < 0.005:
		_shudder = 0.0
		_shudder_v = 0.0
	var a := _rest_deg + rad_to_deg(_shudder)
	if not burst:
		leaf.pose(maxf(a, _rest_deg - 0.5) if way > 0.0 else a)
		if bar and is_instance_valid(bar) and not bar.broken:
			var push := normal() * sin(_shudder) * width() * 0.65
			bar.transform = Transform3D(_bar_rest.basis, _bar_rest.origin + (push if push.dot(normal()) * way > 0.0 else Vector3.ZERO))


func _tick() -> void:
	if _ticker != null and is_instance_valid(_ticker):
		return
	if not b.is_inside_tree():
		bend_all()
		return
	_ticker = KickTicker.new()
	_ticker.name = "DoorKick"
	(_ticker as KickTicker).kick = self
	b.add_child(_ticker)


## Steps a kicked door while it's moving, then goes.
class KickTicker extends Node:
	var kick: DoorKick

	func _physics_process(delta: float) -> void:
		if kick == null:
			queue_free()
			return
		kick.step(delta)
		if not kick.moving():
			kick._ticker = null
			queue_free()


# --- the save ---------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var pd := []
	for p in planks:
		pd.append([snappedf(float(p.dmg), 0.001), snappedf(float(p.split), 0.001)])
	var dd := []
	for d in dents:
		dd.append([d.x, d.y, d.z, d.w])
	return {"hold": hold, "hinge": hinge, "kicks": kicks, "burst": burst, "bow": bow, "way": way, "dents": dd, "planks": pd}


## Back as saved: its damage and its bends (a burst door's pieces are its building's to put back).
func from_dict(d: Dictionary) -> void:
	hold = float(d.get("hold", 0.0))
	hinge = float(d.get("hinge", 0.0))
	kicks = int(d.get("kicks", 0))
	burst = bool(d.get("burst", false))
	bow = float(d.get("bow", 0.0))
	way = float(d.get("way", 1.0))
	dents.clear()
	for e: Array in d.get("dents", []):
		dents.append(Vector4(e[0], e[1], e[2], e[3]))
	var pd: Array = d.get("planks", [])
	for i in mini(pd.size(), planks.size()):
		planks[i].dmg = float(pd[i][0])
		planks[i].split = float(pd[i][1])
	_queue_bends()
	bend_all()


## Dust as dust (#1882): soft puffs (the blast's dust material) that swell, drift and thin out, sinking
## slowly, not bits that drop like stones. `puff_m` a puff's side, `life` how long it hangs (s).
static func _dust(parent: Node, at: Vector3, dir: Vector3, color: Color, count: int, speed: float, puff_m: float, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = maxi(count, 1)
	p.lifetime = life
	p.explosiveness = 0.85
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 60.0
	pm.initial_velocity_min = speed * 0.3
	pm.initial_velocity_max = speed
	pm.damping_min = speed * 1.5
	pm.damping_max = speed * 2.5
	pm.gravity = Vector3(0, -0.2, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.08
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	pm.scale_curve = BlastCloud._curve([Vector2(0.0, 0.4), Vector2(0.15, 1.0), Vector2(1.0, 2.2)])
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -15.0
	pm.angular_velocity_max = 15.0
	var thick := Color(color.r, color.g, color.b, 0.45)
	var thin := color.lerp(Color(0.9, 0.88, 0.84), 0.35)
	thin.a = 0.0
	pm.color_ramp = BlastCloud._ramp([[0.0, thick], [0.3, Color(color.r, color.g, color.b, 0.3)], [1.0, thin]])
	p.process_material = pm
	p.draw_pass_1 = BlastCloud._quad(puff_m)
	parent.add_child(p)
	p.global_transform = Transform3D(ImpactEffects._up_to(dir.normalized() if dir.length() > 0.01 else Vector3.UP), at)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p
