class_name DoorKick
extends RefCounted
## A door taking kicks (#1882; Sean, 2026-12-11: "I'd like to see it's a door ... I keep kicking
## until it breaks in"; #1914, 2026-12-14: wood that cracks and splinters, never bends like rubber).
## One a leaf (`DoorLeaf.kick`), made on its first kick. Numbers: config/doors.json `kick`.
##
## Each kick is worked out, not played: its worth (its energy against a sound standing kick's, how
## square it lands, where) goes into the hold (the bar, the lock, the latch: a range of kicks drawn per
## door), into each plank by how near the boot it is (each plank its own strength, some knotty and
## weak), and into the hinges by how near them. What it's taken stays in the wood as cracks
## (WoodFracture, the member-level part every wooden thing breaks by): each plank cracked along its
## grain from where the boot drove it, the cracks lengthening and opening kick by kick, branching, torn
## fibres standing out of them; past its strength a plank splits its whole length, its strips rigid and
## each set a little over on its own; the battens, the brace and the bar behind crack by how near the
## boot was. Nothing bends: the leaf only shudders on its hinges and springs back. When the hold goes
## the door bursts in: the bar snaps where the boot drove it (or tears its bracket and drops whole),
## the split and loose planks come away in their pieces (torn through their fibres, never sawn square),
## the rest swings in hard on its hinges or, those torn, comes off whole. Every piece a plank, half a
## plank, a batten (`min_piece_m`): never chips. Seeded by the door's id and the game's `play_seed`, so
## a door's grain is its own and a new game's differs, and a test's run is the same every time.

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
## Its planks: {m, u0, u1, need, dmg, split (1 split its whole length, -1 whole)}.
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
var _grain := 0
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
	_grain = grain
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
		planks.append({"m": m, "u0": span.x, "u1": span.y, "need": need, "dmg": 0.0, "split": -1.0, "cut": NAN})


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


## How far a split plank's strips may be set over (WoodFracture's `crack_room`, m: x the way the
## kicks drive it, y back): no further than the parts nailed across them on either side (the battens and
## brace one way, the straps and pull the other), a hair; free of them, a few mm.
func _rooms() -> void:
	var n := _rest_normal()
	var tight := float(cfg.get("nailed_m", 0.0015))
	var free := float(cfg.get("free_m", 0.006))
	for p in planks:
		var m: StructureMember = p.m
		if not is_instance_valid(m):
			continue
		var mine := (leaf.rest_transform(m, _rest_deg).origin - leaf.hinge).dot(n)
		var room := Vector2(free, free)
		var parts: Array = leaf.members.duplicate()
		if bar and is_instance_valid(bar):
			parts.append(bar)
		for o: StructureMember in parts:
			if not is_instance_valid(o) or o == m or o.has_meta(&"leaf_span"):
				continue
			var t := _bar_rest if o == bar else leaf.rest_transform(o, _rest_deg)
			var half := 0.5 * (absf((t.basis * Vector3(o.size.x, 0, 0)).dot(leaf.dir_at(_rest_deg))) \
					+ absf((t.basis * Vector3(0, 0, o.size.z)).dot(leaf.dir_at(_rest_deg))) + absf((t.basis * Vector3(0, o.size.y, 0)).dot(leaf.dir_at(_rest_deg))))
			var ou := uv(t.origin).x
			if ou + half < float(p.u0) or ou - half > float(p.u1):
				continue
			if ((t.origin - leaf.hinge).dot(n) - mine) * way > 0.0:
				room.x = tight
			else:
				room.y = tight
		m.set_meta(&"crack_room", room)
	for m in leaf.members:
		if is_instance_valid(m) and not m.has_meta(&"leaf_span"):
			m.set_meta(&"crack_room", Vector2(tight, tight))
	if bar and is_instance_valid(bar):
		bar.set_meta(&"crack_room", Vector2.ZERO)


## The nearest point of `m`'s box to `at` (world).
static func _nearest(m: StructureMember, at: Vector3) -> Vector3:
	var t := m.global_transform
	var l := t.affine_inverse() * at
	return t * l.clamp(-m.size * 0.5, m.size * 0.5)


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
	if kicks == 1:
		_rooms()
	var split: Array[int] = []
	var spread := float(cfg.get("spread", 0.2))
	var at_split := float(cfg.get("split", 0.42))
	var mean_need := 0.5 * (float((cfg.get("plank", [2.4, 4.2]) as Array)[0]) + float((cfg.get("plank", [2.4, 4.2]) as Array)[1]))
	var crack := float(cfg.get("crack", 1.0))
	# The kick that bursts it breaks what goes (its pieces made ready on workers after the kicks before:
	# `_ready_pieces`); what stays takes its cracks.
	var bursting := hold >= 1.0 - 0.0001
	for i in planks.size():
		var pl := planks[i]
		var c := (float(pl.u0) + float(pl.u1)) * 0.5
		var near := exp(-pow((c - u) / spread, 2.0))
		var was := float(pl.dmg)
		pl.dmg = was + k * near / float(pl.need)
		var splits := was < at_split and float(pl.dmg) >= at_split
		if splits:
			pl.split = 1.0
			split.append(i)
		var m: StructureMember = pl.m
		if was <= 1.3 and float(pl.dmg) > 1.3 and is_instance_valid(m):
			# Past its strength across: where it'll break across if the door goes (or not: it splits away whole).
			var ax := WoodFracture.frame(m.size).x
			var len := m.size[ax]
			var least := float(cfg.get("min_piece_m", 0.3))
			if rng.randf() < 0.55 and len > least * 2.0 + 0.2:
				var along := (m.global_transform.affine_inverse() * at)[ax]
				pl.cut = clampf(along + rng.randf_range(-0.1, 0.1), -len * 0.5 + least + 0.1, len * 0.5 - least - 0.1)
		if is_instance_valid(m) and not m.broken and (not bursting or splits):
			# Cracked from where the boot drove it (a weak, knotty plank more), split its length past its strength.
			var r := WoodFracture.hit(m, _nearest(m, at), dir, k * near * crack * mean_need / float(pl.need), _grain, splits, false)
			if not r.is_empty():
				_queue_draw(m)
	# The battens, the brace and the bar behind take it by how near the boot was (the bar as the hold goes).
	var others: Array = leaf.members.duplicate()
	if bar and is_instance_valid(bar) and not bar.broken:
		others.append(bar)
	for m: StructureMember in others:
		if not is_instance_valid(m) or m.broken or m.has_meta(&"leaf_span") or not WoodFracture.can_crack(m):
			continue
		var q := _nearest(m, at)
		var near := exp(-pow(q.distance_to(at) / float(cfg.get("behind_r", 0.3)), 2.0))
		var hw := k * near * float(cfg.get("behind", 0.6))
		if m == bar:
			if bursting:
				continue
			hw = k * (0.25 + 0.75 * clampf(hold, 0.0, 1.0)) * float(cfg.get("behind", 0.6))
			if hold > 0.4:
				# Where it'll snap: where the boot drives it.
				var ax := bar.axis_index()
				var len := bar.size[ax]
				var lo := -len * 0.5 + maxf(float(cfg.get("min_piece_m", 0.3)), len * 0.3)
				_bar_cut = clampf((bar.global_transform.affine_inverse() * at)[ax] + rng.randf_range(-0.06, 0.06), lo, -lo)
		if not WoodFracture.hit(m, q, dir, hw, _grain, false, false).is_empty():
			_queue_draw(m)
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
		_prepare_pieces()
	_tick()
	return last


# --- the pieces made ready: each part's pieces as they'd go, built on a worker after each kick ------

var _bar_cut := NAN
## member id and cut -> [stamp (its cracks' hits, the cut, the split), task id, holder {job, out}]
var _ready_pieces := {}


func _stamp(m: StructureMember, job: Dictionary) -> String:
	return "%d|%s|%s" % [int(WoodFracture.on(m).get("hits", 0)), job.cut, job.split]


func _prepare_pieces() -> void:
	var list := []
	for pl in planks:
		var m: StructureMember = pl.m
		if is_instance_valid(m) and not m.broken and not m.has_meta(&"leaf_parts"):
			list.append([m, _plank_pieces(pl)])
	if bar and is_instance_valid(bar) and not bar.broken and hold > 0.4:
		list.append([bar, WoodFracture.pieces_job(bar, false, _bar_cut, _grain)])  # (snapped)
		list.append([bar, WoodFracture.pieces_job(bar, false, NAN, _grain)])  # (dropped whole)
	WoodFracture.cfg()
	for e: Array in list:
		var m: StructureMember = e[0]
		var job: Dictionary = e[1]
		var key := _key(m, job)
		var stamp := _stamp(m, job)
		if _ready_pieces.has(key) and _ready_pieces[key][0] == stamp:
			continue
		if _ready_pieces.has(key):
			WorkerThreadPool.wait_for_task_completion(int(_ready_pieces[key][1]))
		var holder := {"job": job}
		var id := WorkerThreadPool.add_task(func() -> void: holder["out"] = WoodFracture.pieces_of(holder.job), true, "door pieces")
		_ready_pieces[key] = [stamp, id, holder]


func _key(m: StructureMember, job: Dictionary) -> String:
	return "%s|%s" % [m.member_id, "-" if is_nan(float(job.cut)) else "x"]


## `m`'s pieces for `job`: the ones made ready if they're for it, else made now (with the rest, on workers).
func _ready_for(m: StructureMember, job: Dictionary) -> Variant:
	var key := _key(m, job)
	if not _ready_pieces.has(key):
		return null
	var r: Array = _ready_pieces[key]
	WorkerThreadPool.wait_for_task_completion(int(r[1]))
	_ready_pieces.erase(key)
	return (r[2] as Dictionary).get("out") if r[0] == _stamp(m, job) else null


func _drop_ready() -> void:
	for key: Variant in _ready_pieces:
		WorkerThreadPool.wait_for_task_completion(int(_ready_pieces[key][1]))
	_ready_pieces.clear()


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
	var went := []  # [member, its pieces' job, throw]: made together, each on a worker
	# The hold: the bar snaps where the boot drove it, or tears its far bracket and drops whole.
	if bar and is_instance_valid(bar) and not bar.broken:
		bar.transform = _bar_rest
		if rng.randf() < float(cfg.get("bar_snaps", 0.65)):
			var ax := bar.axis_index()
			var len := bar.size[ax]
			var along := _bar_cut
			if is_nan(along):
				var lo := -len * 0.5 + maxf(float(cfg.get("min_piece_m", 0.3)), len * 0.3)
				along = clampf((bar.global_transform.affine_inverse() * at)[ax] + rng.randf_range(-0.06, 0.06), lo, -lo)
			went.append([bar, WoodFracture.pieces_job(bar, false, along, _grain), push_dir * speed * 0.9])
			how.bar = "snapped"
		else:
			went.append([bar, WoodFracture.pieces_job(bar, false, NAN, _grain), push_dir * speed * 0.6])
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
		var throw := push_dir * speed * rng.randf_range(0.7, 1.1) + Vector3.UP * rng.randf_range(0.05, 0.3)
		went.append([m, _plank_pieces(pl), throw])
		(how.planks as Array).append(String(m.member_id))
		gone.append(m)
		broke.append(m.member_id)
	var jobs := []
	var made := []
	for w: Array in went:
		var have: Variant = _ready_for(w[0], w[1])
		made.append(have)
		if have == null:
			jobs.append(w[1])
	var fresh := WoodFracture.pieces_many(jobs)
	var fi := 0
	for i in made.size():
		if made[i] == null:
			made[i] = fresh[fi]
			fi += 1
	_drop_ready()
	for i in went.size():
		_to_pieces(went[i][0], made[i], went[i][2], by)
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


## A plank's pieces' job (WoodFracture.pieces_job): broken across where it was decided when it passed
## `dmg` 1.3 (`cut`), torn through its fibres; none shorter than `min_piece_m`. A split plank comes away
## whole across its width, its split drawn open in it: its strips apart are long sticks that come to
## lean in the doorway over a man's knee (#1914, test_the_kicked_door_falls_as_flat_planks).
func _plank_pieces(pl: Dictionary) -> Dictionary:
	return WoodFracture.pieces_job(pl.m, false, float(pl.get("cut", NAN)), _grain)


var _pieces_made := 0
var _made: Array[RigidBody3D] = []


## `m` gone into the world as `pieces` (WoodFracture.pieces: each its arrays and box, member space), each
## its own piece of rubble flung at `throw`.
func _to_pieces(m: StructureMember, pieces: Array, throw: Vector3, by: Node) -> void:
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
	var wood_mat := m.drawn_material()
	if wood_mat == null:
		wood_mat = WoodMaterials.get_material(m.drawn_wood(), hash(String(m.member_id)))
	for pc: Dictionary in pieces:
		var box: AABB = pc.box
		var rb: RigidBody3D = b._new_rubble([m.member_id])
		rb.global_transform = t * Transform3D(Basis(), pc.at)
		var mi := MeshInstance3D.new()
		mi.mesh = MemberMesh.made(pc.wood)
		mi.material_override = wood_mat
		rb.add_child(mi)
		if not (pc.raw[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			var raw := MeshInstance3D.new()
			raw.name = WoodFracture.RAW_NODE
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pc.raw)
			raw.mesh = am
			raw.material_override = m._fresh_material()
			mi.add_child(raw)
		var cs := CollisionShape3D.new()
		cs.shape = b._box_shape(box.size)
		cs.position = box.get_center()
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

func _queue_draw(m: StructureMember) -> void:
	if is_instance_valid(m) and not m.broken and not _remesh.has(m):
		_remesh.append(m)


## Draw every part waiting now (the tests, a load; the ticker hands them to workers).
func draw_all() -> void:
	WoodFracture.finish()
	while not _remesh.is_empty():
		var m: StructureMember = _remesh.pop_front()
		if is_instance_valid(m) and not m.broken and m.get_parent() == b:
			m.set_meta(&"kicked", true)
			WoodFracture.rebuild(m)


## `m` drawn as its cracks have it (WoodFracture: rigid, its strips set over), out of its building's
## batch from now; never bent.
func _draw(m: StructureMember) -> void:
	if not is_instance_valid(m) or m.broken or m.get_parent() != b:
		return
	m.set_meta(&"kicked", true)
	WoodFracture.redraw(m)


func _rest_normal() -> Vector3:
	var r := deg_to_rad(_rest_deg)
	return (-leaf.shut_dir * sin(r) + leaf.open_dir * cos(r)).normalized()


# --- the moment after: shudder, the burst's swing, the cracks drawn over a few frames ----------------

## Busy (shuddering, swinging or bending still).
func moving() -> bool:
	return not _remesh.is_empty() or WoodFracture.drawing() or absf(_shudder) > 0.0005 or absf(_shudder_v) > 0.005 or absf(_swing_v) > 1.0


func step(delta: float) -> void:
	# The parts' cracks drawn on workers (WoodFracture.redraw), put on as each is done: nothing faked.
	while not _remesh.is_empty():
		_draw(_remesh.pop_front())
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
		draw_all()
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
		var c := float(p.get("cut", NAN))
		pd.append([snappedf(float(p.dmg), 0.001), snappedf(float(p.split), 0.001), -99.0 if is_nan(c) else snappedf(c, 0.001)])
	return {"hold": hold, "hinge": hinge, "kicks": kicks, "burst": burst, "way": way, "planks": pd}


## Back as saved: its damage (its cracks are its members', saved and drawn by their building:
## WoodFracture.state; a burst door's pieces are its building's to put back).
func from_dict(d: Dictionary) -> void:
	hold = float(d.get("hold", 0.0))
	hinge = float(d.get("hinge", 0.0))
	kicks = int(d.get("kicks", 0))
	burst = bool(d.get("burst", false))
	way = float(d.get("way", 1.0))
	var pd: Array = d.get("planks", [])
	for i in mini(pd.size(), planks.size()):
		planks[i].dmg = float(pd[i][0])
		planks[i].split = float(pd[i][1])
		planks[i].cut = NAN if (pd[i] as Array).size() < 3 or float(pd[i][2]) <= -98.0 else float(pd[i][2])
	if kicks > 0:
		_rooms()
	for m in leaf.members:
		if WoodFracture.cracked(m):
			_queue_draw(m)
	if bar and WoodFracture.cracked(bar):
		_queue_draw(bar)
	draw_all()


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
