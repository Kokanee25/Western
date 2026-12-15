class_name DoorKick
extends RefCounted
## A door taking kicks (#1882; Sean, 2026-12-11: "I'd like to see it's a door ... I keep kicking
## until it breaks in"; #1914, 2026-12-14: wood that cracks and splinters, never bends like rubber).
## One a leaf (`DoorLeaf.kick`), made on its first kick. Numbers: config/doors.json `kick`.
##
## Each kick is worked out, not played: its worth (its energy against a sound standing kick's, how
## square it lands, where) goes into the hold (the bar, the lock, the latch: a range of kicks drawn per
## door) and into each plank by how near the boot it is. Restraint (#1921, Sean 2026-12-14: "a
## successful destruction effect does not require extensive visible destruction"): the first kick only
## rattles it in its frame; from the second the plank under the boot takes one small crack along its
## grain (WoodFracture, the member-level part every wooden thing breaks by) that grows kick by kick; the
## leaf loosens, sitting a little further in as the hold goes. Nothing bends. When the hold goes it's
## the hold that breaks: the bar snaps where the boot drove it, or its bracket's nails pull out of the
## jamb and it drops whole; a latch's keeper tears out of the frame. The leaf swings in whole, bangs off
## what's behind it, rebounds a little and settles; its planks stay on it. Seeded by the door's id and
## the game's `play_seed`, so a door's grain is its own and a new game's differs, and a test's run is
## the same every time.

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
## How far it's loosened (rad, the way the kicks drive it: the hold's nails drawn, the bar bent).
var _give := 0.0
## New cracks this kick (its effects: chips only where wood tore).
var last_new := 0
var _posed_give := 0.0
var _banged := false
var _bar_knot := true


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
	# A knot across the bar (it snaps there), or sound (its bracket's nails give first): its own grain.
	var kr := RandomNumberGenerator.new()
	kr.seed = rng.seed ^ 0x5bd1
	_bar_knot = kr.randf() < float(cfg.get("bar_snaps", 0.55))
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
	var at_split := float(cfg.get("split", 0.75))
	var mean_need := 0.5 * (float((cfg.get("plank", [2.4, 4.2]) as Array)[0]) + float((cfg.get("plank", [2.4, 4.2]) as Array)[1]))
	var crack := float(cfg.get("crack", 0.55))
	var late := hold >= float(cfg.get("late", 0.7))
	var bursting := hold >= 1.0 - 0.0001
	# Restraint (#1921, Sean 2026-12-14): the first kick only rattles it; from `crack_from` the plank under
	# the boot takes one small crack that grows kick by kick (two late on); a plank splits only late, and
	# only `splits_most` of them. The kick that bursts it breaks its hold, not its boards.
	var cracks := kicks >= int(cfg.get("crack_from", 2)) and not bursting
	var under := -1
	var best := 0.0
	for i in planks.size():
		var c := (float(planks[i].u0) + float(planks[i].u1)) * 0.5
		var near := exp(-pow((c - u) / spread, 2.0))
		if near > best:
			best = near
			under = i
	var splits_left := int(cfg.get("splits_most", 1))
	for pl in planks:
		if float(pl.split) > 0.0:
			splits_left -= 1
	for i in planks.size():
		var pl := planks[i]
		var c := (float(pl.u0) + float(pl.u1)) * 0.5
		var near := exp(-pow((c - u) / spread, 2.0))
		var was := float(pl.dmg)
		pl.dmg = was + k * near / float(pl.need)
		var m: StructureMember = pl.m
		if not cracks or not is_instance_valid(m) or m.broken:
			continue
		var had := WoodFracture.cracked(m)
		if i != under and not (had and near > 0.35):
			continue  # (the plank under the boot cracks; one beside it only grows what it has)
		var splits := late and splits_left > 0 and was < at_split and float(pl.dmg) >= at_split
		if splits:
			pl.split = 1.0
			split.append(i)
			splits_left -= 1
		m.set_meta(&"crack_most", int(cfg.get("cracks_late" if late else "crack_most", 1)) if i == under else WoodFracture.on(m).get("list", []).size())
		var r := WoodFracture.hit(m, _nearest(m, at), dir, k * near * crack * mean_need / float(pl.need), _grain, splits, false)
		if not r.is_empty():
			_queue_draw(m)
			if int(r.get("new", 0)) > 0:
				last_new += 1
	# The battens, the brace and the bar behind: only right behind the boot; the bar as the hold goes.
	var others: Array = leaf.members.duplicate()
	if bar and is_instance_valid(bar) and not bar.broken:
		others.append(bar)
	for m: StructureMember in others:
		if not cracks or not is_instance_valid(m) or m.broken or m.has_meta(&"leaf_span") or not WoodFracture.can_crack(m):
			continue
		var q := _nearest(m, at)
		var near := exp(-pow(q.distance_to(at) / float(cfg.get("behind_r", 0.22)), 2.0))
		var hw := k * near * float(cfg.get("behind", 0.35))
		m.set_meta(&"crack_most", 1)
		if m == bar:
			if hold < 0.45:
				continue
			# Where it'll snap: where the boot drives it (a knot there), cracked there first.
			var ax := bar.axis_index()
			var len := bar.size[ax]
			var lo := -len * 0.5 + len * 0.3
			if is_nan(_bar_cut):
				_bar_cut = clampf((bar.global_transform.affine_inverse() * at)[ax] + rng.randf_range(-0.06, 0.06), lo, -lo)
			hw = k * clampf(hold, 0.0, 1.0) * float(cfg.get("behind", 0.35))
			var on_bar := Vector3.ZERO
			on_bar[ax] = _bar_cut
			q = bar.global_transform * on_bar
		elif near < 0.3:
			continue
		if not WoodFracture.hit(m, q, dir, hw, _grain, false, false).is_empty():
			_queue_draw(m)
	# The shudder: a knock on the leaf's hinge spring, springing back.
	var hz := float(cfg.get("shudder_hz", 7.0))
	_shudder_v += deg_to_rad(float(cfg.get("shudder_deg", 2.2))) * TAU * hz * minf(k, 1.6) * way
	var stage := &"held" if k < 0.15 else &"gave"
	if not split.is_empty():
		stage = &"split"
	last = {"worth": k, "hold": hold, "split": split, "stage": stage, "u": u, "v": v, "kicks": kicks}
	_give = _give_now()
	_effects(at, n_w, k, stage, by)
	last_new = 0
	if hold >= 1.0 - 0.0001:
		_burst(at, n_w * way, k, u, v, by)
		last.stage = &"burst"
	else:
		_prepare_pieces()
	_tick()
	return last


## How far the hold lets it sit in now (rad): its nails drawn, its bar bent, by how far it's gone; none
## the way a door's stop holds it.
func _give_now() -> float:
	return deg_to_rad(float(cfg.get("give_deg", 1.4))) * clampf(hold, 0.0, 1.0) if way > 0.0 and not burst else 0.0


# --- the pieces made ready: each part's pieces as they'd go, built on a worker after each kick ------

var _bar_cut := NAN
## member id and cut -> [stamp (its cracks' hits, the cut, the split), task id, holder {job, out}]
var _ready_pieces := {}


func _stamp(m: StructureMember, job: Dictionary) -> String:
	return "%d|%s|%s" % [int(WoodFracture.on(m).get("hits", 0)), job.cut, job.split]


func _prepare_pieces() -> void:
	var list := []
	if bar and is_instance_valid(bar) and not bar.broken and hold > 0.4:
		# (snapped where it cracked, or whole off its torn bracket: whichever its grain has it do)
		list.append([bar, WoodFracture.pieces_job(bar, false, _bar_cut if _bar_knot else NAN, _grain)])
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


## What a kick sounds and looks like (#1921, Sean 2026-12-14: "most of the perceived violence should come
## from sudden movement, sound, resistance and the eventual release of that resistance. Avoid rewarding
## every impact with additional visual effects"): the boot and the door's mass rattling in its frame every
## time, the hold groaning by how far it's gone, a crack's split where one tore; a few motes of the dust of
## years out of its head and its gaps, and a couple of chips only where the wood tore (from the second kick).
func _effects(at: Vector3, n_w: Vector3, k: float, stage: StringName, by: Node) -> void:
	if not b.is_inside_tree():
		return
	var host: Node = by if by != null else b
	var mid := b.global_transform * leaf.middle_local()
	DoorSounds.kick(host, at, mid + Vector3.UP * (hold_v() - 1.0), k, hold, last_new > 0 or stage == &"split", rng)
	var dust := Color(0.6, 0.55, 0.47)
	var host2: Node = b.get_parent() if b.get_parent() else b
	var head := b.global_transform * (leaf.hinge + leaf.dir_at(_rest_deg) * width() * 0.5)
	head.y = b.global_transform.origin.y + leaf.y0 + leaf.height
	_dust(host2, head, Vector3.DOWN, dust, int(2 + 2 * k), 0.15, 0.12, 1.6)
	if kicks >= int(cfg.get("crack_from", 2)):
		_dust(host2, at, -n_w * way, dust, int(1 + 2 * k), 0.25, 0.08, 1.0)
	if last_new > 0 or stage == &"split":
		WoodChips.spray(host2, at, -n_w * way, int(cfg.get("chips", 3)), rng, false, _raw())
	Events.noise.emit(at, 18.0 + 10.0 * k, &"crash", by)


# --- the burst ---------------------------------------------------------------------------------------

func _burst(at: Vector3, push_dir: Vector3, k: float, u: float, v: float, by: Node) -> void:
	burst = true
	leaf.lock_broken = true
	if leaf.lock != &"none":
		leaf.lock = &"latch"
	# Only the hold goes (#1921, Sean 2026-12-14: "it's just going to be whatever is holding at the back,
	# which is finally going to break"): the bar snaps where the boot drove it, or its bracket's nails pull
	# out of the jamb and it drops whole; a latch's keeper or a lock's strike tears out of the frame. The
	# leaf swings in whole on its hinges, its boards as they were.
	how = {"bar": "", "torn": false, "pieces": 0, "planks": [], "hold": String(hold_kind)}
	var broke: Array[StringName] = []
	var host2: Node = b.get_parent() if b.get_parent() else b
	var snap_at := at
	# Thrown (#1954, Sean 2026-12-15: "a heavy, sudden moment"): what held it goes with the boot's drive.
	var throw_k := float(cfg.get("burst_throw", 1.0)) * minf(0.7 + 0.3 * k, 1.3)
	if bar and is_instance_valid(bar) and not bar.broken:
		bar.transform = _bar_rest
		var ax := bar.axis_index()
		var len := bar.size[ax]
		var where := Vector3.ZERO
		if _bar_knot:
			var along := _bar_cut
			if is_nan(along):
				var lo := -len * 0.5 + len * 0.3
				along = clampf((bar.global_transform.affine_inverse() * at)[ax] + rng.randf_range(-0.06, 0.06), lo, -lo)
			var job := WoodFracture.pieces_job(bar, false, along, _grain)
			var have: Variant = _ready_for(bar, job)
			where[ax] = along
			snap_at = bar.global_transform * where
			# Broken over the boot's drive: its halves go in and down off their brackets.
			_to_pieces(bar, have if have != null else WoodFracture.pieces_of(job), (push_dir * 0.9 + Vector3.DOWN * 0.3) * throw_k, by)
			how.bar = "snapped"
		else:
			# The far bracket torn off the jamb (the latch side: the kicks worked its nails out): the bar drops whole.
			var far := 1.0 if (bar.global_transform.affine_inverse() * at)[ax] >= 0.0 else -1.0
			where[ax] = far * len * 0.5
			snap_at = bar.global_transform * where
			var bracket := _bracket_near(snap_at)
			if bracket:
				_tear_loose(bracket, (push_dir * 0.8 + Vector3.UP * 0.2) * throw_k, by)
				broke.append(bracket.member_id)
			var whole := WoodFracture.pieces_job(bar, false, NAN, _grain)
			var ready: Variant = _ready_for(bar, whole)
			_to_pieces(bar, ready if ready != null else WoodFracture.pieces_of(whole), (push_dir * 0.6 + Vector3.UP * 0.1) * throw_k, by)
			how.bar = "dropped"
		broke.append(bar.member_id)
	else:
		# The latch's keeper (the lock's strike) torn out of the jamb at the hold's height.
		snap_at = face_point(1.0, hold_v()) - b.global_transform.basis * normal() * way * 0.05
	_drop_ready()
	# The keeper's splinters (or the bracket's) flung in hard, and the jamb's dust of years shaken out down its
	# height and out of the head (#1954).
	WoodChips.spray(host2, snap_at, push_dir, int(cfg.get("chips", 3)) + int(cfg.get("burst_chips", 2)), rng, true, _raw(),
			float(cfg.get("burst_chip_speed", 1.0)))
	_jamb_dust(host2, push_dir, k)
	_swing_v = float(cfg.get("burst_dps", 420.0)) * minf(0.6 + 0.4 * k, 1.3)
	_banged = false
	how.pieces = _pieces_made
	for id in broke:
		Events.member_broken.emit(id)
	if b.is_inside_tree():
		DoorSounds.give_way(by if by else b, snap_at, hold_kind)
		Events.noise.emit(at, 30.0, &"crash", by)
		Events.deed.emit(by, &"damage", null, at)
	b.mark_dirty(leaf.id)
	# (no settle: nothing stands on a door's bar or its leaf, and a torn bracket settles itself, budgeted:
	# the whole building's loads worked again was the burst's next frame, ~20 ms in a lab)


## The dust of years shaken out of the frame as the hold goes (#1954): puffs down the latch jamb, blown in
## with the leaf, and a heavier fall out of the head.
func _jamb_dust(host: Node, push_dir: Vector3, k: float) -> void:
	if not b.is_inside_tree():
		return
	var dust := Color(0.6, 0.55, 0.47)
	var n := int(cfg.get("burst_dust", 4))
	for i in n:
		var v := leaf.height * (0.15 + 0.75 * float(i) / maxf(n - 1, 1))
		_dust(host, face_point(1.0, v) - push_dir * 0.03, push_dir + Vector3.UP * 0.3, dust, int(3 + 2 * k), 0.5, 0.14, 1.8)
	var head := b.global_transform * (leaf.hinge + leaf.dir_at(_rest_deg) * width() * 0.5)
	head.y = b.global_transform.origin.y + leaf.y0 + leaf.height
	_dust(host, head, Vector3.DOWN + push_dir * 0.4, dust, int(5 + 3 * k), 0.3, 0.16, 2.2)


## The torn wood's look (a plank's: WoodFracture.raw_material).
func _raw() -> Material:
	for p in planks:
		if is_instance_valid(p.m):
			return WoodFracture.raw_material(p.m)
	return null


## `m` torn off whole as a loose piece (a bracket pulled off the jamb, its nails with it): its own mesh and
## shape on a piece of rubble, no settle (nothing hangs on it: a whole building's loads worked again
## was 50 ms on the burst's frame).
func _tear_loose(m: StructureMember, throw: Vector3, by: Node) -> void:
	var t := m.global_transform
	b.unbatch(m)
	var mi := m.drawn_node()
	var cs: CollisionShape3D = null
	for c in m.get_children():
		if c is CollisionShape3D:
			cs = c
	m.broken = true
	b.mark_dirty(m.member_id)
	if mi == null or cs == null:
		m.visible = false
		return
	var rb: RigidBody3D = b._new_rubble([m.member_id])
	rb.global_transform = t
	mi.reparent(rb, true)
	cs.reparent(rb, true)
	m.pieces = []
	m.own_pieces()
	m.pieces.append([mi, cs])
	rb.mass = maxf(m.weight(b.tuning) / 9.81, 0.3)
	rb.set_meta(&"broken_up", true)
	rb.linear_velocity = throw
	rb.angular_velocity = Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(-3, 3))
	if by != null:
		b.set_meta(&"broken_by", [by, Engine.get_physics_frames()])


## The building's bar bracket nearest `at` (world), if it has its own (BuildingOpenings `bar_bracket_N`).
func _bracket_near(at: Vector3) -> StructureMember:
	var best: StructureMember = null
	for c in b.get_children():
		if c is StructureMember and String((c as StructureMember).member_id).contains("bar_bracket") and not (c as StructureMember).broken:
			if best == null or (c as Node3D).global_position.distance_to(at) < best.global_position.distance_to(at):
				best = c
	return best if best and best.global_position.distance_to(at) < 0.5 else null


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
			raw.material_override = WoodFracture.raw_material(m)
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
	return not _remesh.is_empty() or WoodFracture.drawing() or absf(_shudder) > 0.0005 or absf(_shudder_v) > 0.005 or absf(_swing_v) > 1.0 \
			or (not burst and absf(_give - _posed_give) > 1e-5)


func step(delta: float) -> void:
	# The parts' cracks drawn on workers (WoodFracture.redraw), put on as each is done: nothing faked.
	while not _remesh.is_empty():
		_draw(_remesh.pop_front())
	if absf(_swing_v) > 1.0:
		# Swung in whole (#1921): slowed by its hinges' drag, off what's behind it (the wall, `max_deg`) with
		# a bang and back a little, and come to rest there on its hinges.
		var to := leaf.deg + _swing_v * delta
		var top := leaf.max_deg
		if to >= top:
			to = top
			if not _banged and b.is_inside_tree():
				_banged = true
				DoorSounds.bang(b, b.global_transform * leaf.middle_local(), _swing_v)
				_on_bang()
			_swing_v = -_swing_v * float(cfg.get("rebound", 0.28))
		elif to <= 0.0:
			to = 0.0
			_swing_v = 0.0
		var drag := float(cfg.get("hinge_drag", 260.0)) * delta
		_swing_v = 0.0 if absf(_swing_v) <= drag else _swing_v - signf(_swing_v) * drag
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
	if burst:
		# Come to rest against what stopped it, it shudders there a moment off the bang (#1954).
		if _shudder != 0.0 or _shudder_v != 0.0:
			leaf.pose(_rest_deg + rad_to_deg(_shudder))
		return
	# Rattling on its hinges round where the hold lets it sit now (loosened kick by kick: `_give`); the
	# bar behind it carried as far as the leaf drives it (it never draws the leaf back).
	_posed_give = _give
	var a := _rest_deg + rad_to_deg(_give * way + _shudder)
	leaf.pose(maxf(a, _rest_deg - 0.5) if way > 0.0 else a)
	if bar and is_instance_valid(bar) and not bar.broken:
		var into := (a - _rest_deg) * way
		if into > 0.0:
			var first: StructureMember = leaf.members[0]
			var turn := leaf.rest_transform(first, a) * leaf.rest_transform(first, _rest_deg).affine_inverse()
			bar.transform = turn * _bar_rest
		else:
			bar.transform = _bar_rest


## The leaf's bang on what stopped it (#1954): the frame and the leaf shudder off it, dust shaken out of the
## head, a crash heard further than a kick.
func _on_bang() -> void:
	var hz := float(cfg.get("shudder_hz", 7.0))
	var hard := clampf(absf(_swing_v) / maxf(float(cfg.get("burst_dps", 420.0)), 1.0), 0.3, 1.3)
	_shudder_v -= deg_to_rad(float(cfg.get("bang_shudder_deg", 2.0))) * TAU * hz * hard * signf(_swing_v)
	var host: Node = b.get_parent() if b.get_parent() else b
	var head := b.global_transform * (leaf.hinge + leaf.dir_at(0.0) * width() * 0.5)
	head.y = b.global_transform.origin.y + leaf.y0 + leaf.height
	_dust(host, head, Vector3.DOWN, Color(0.6, 0.55, 0.47), int(3 + 3 * hard), 0.25, 0.14, 2.0)
	Events.noise.emit(b.global_transform * leaf.middle_local(), 26.0 + 10.0 * hard, &"crash", null)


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
		_give = _give_now()
		if absf(_give) > 0.0:
			_tick()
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
