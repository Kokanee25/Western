class_name DoorLeaf
extends RefCounted
## One door's leaf on its hinge (#1883, the door part; `Doors` finds and runs them). The builder hangs
## a leaf where it stands (BuildingOpenings._leaf: open at right angles, its metas `hinge`, `shut`,
## `latch`, `leaf_w`, `leaf_h`); this turns its members about the hinge's line to any angle from shut
## (0) to fully open (`max_deg`), the leaf drawn as it was built (the builder's own leaf, only turned).
## A pair's leaves are two of these; a batwing swings either way (`both_ways`).
##
## Its lock: `none` (it only swings), `latch` (E lifts it; shut, it doesn't swing to a push), `locked`
## (a key, or force: `key` names who holds one) or `barred` (only from inside, or force). Broken (its
## member broken: kicked in, blown, burnt): it hangs no more and locks nothing.

## The building it's part of, and its members (the leaf's pieces: the corner's glazed leaves are five).
var building: Structure
var members: Array[StructureMember] = []
## Its id: its first member's (structure id / wall / door_N), as a save keeps it.
var id: StringName
## The place on the town's book whose door it is (&"" for a room's door, or a building off the book).
var place: StringName
## A door to the outside (a wall's, not a partition's).
var outside := false
## Built at this angle from shut (degrees), each member's transform as built.
var built_deg := 90.0
var _built: Array[Transform3D] = []
## The hinge's line (the structure's space), the way the leaf lies shut and the way it opens.
var hinge := Vector3.ZERO
var shut_dir := Vector3.RIGHT
var open_dir := Vector3.FORWARD
var width := 0.9
var height := 2.0
var y0 := 0.0
## How far it opens (degrees), and whether it swings back past shut (a batwing).
var max_deg := 90.0
## Where a hand opens it to (the corner's leaves laid back by the wall, 160).
var open_to := 88.0
## Hung in a wall (a way in or a room's door; not the corner's pair).
var walled := false
var both_ways := false

## Where it is (degrees from shut) and where it's going, its speed (deg/s).
var deg := 90.0
var target := 90.0
var speed := 0.0
## Its lock (`none`, `latch`, `locked`, `barred`), the key's name, and where it stands as the town
## built it (for a save: only a door changed from that is kept).
var lock := &"latch"
var key := &""
var start_deg := 0.0
var start_lock := &"latch"
## Its lock was shot or kicked off (#1882): it never locks again until mended.
var lock_broken := false
## A strap-iron leaf (#1995: the jail's cell doors and its corridor gate; meta `iron`): heavy (its own
## swing, Doors' `iron`), it clangs, and a boot or a ball can't break it or its lock.
var iron := false
## Locked against both sides (`door_lock` "locked" with `iron`): only its key opens it, and it locks
## again as it's slammed (a cell's spring lock). A cell's (`door_cell`): no townsman opens it in passing.
var locks_in := false
var cell := false
## Its kicks (#1882, DoorKick): made on its first, kept (what they did stays in the wood).
var kick: DoorKick = null
## Who opened it last (a node), and when (World.now()): a man's own door he shuts behind him.
var opened_by: Node = null
var opened_at := -INF
## Its middle shut on the ground (world), kept (Doors' look for the folk by it: buildings don't move).
var mid := Vector3.ZERO
## The inside: the side `open_dir` points to for a leaf that opens in (`into`, unit, flat).
var into := Vector3.FORWARD


## Its leaf from the builder's member `m` (its swing's metas set), its other pieces `more`.
static func of(b: Structure, m: StructureMember, more: Array[StructureMember] = []) -> DoorLeaf:
	if not m.has_meta(&"hinge") or not m.has_meta(&"shut") or m.get_parent() != b:
		return null
	var d := DoorLeaf.new()
	d.building = b
	d.members = [m]
	d.members.append_array(more)
	d.id = m.member_id
	d.hinge = m.get_meta(&"hinge")
	d.shut_dir = (m.get_meta(&"shut") as Vector3).normalized()
	d.open_dir = (m.get_meta(&"latch", Vector3.FORWARD) as Vector3).normalized()
	# (the corner's: `latch` is the way in, and its leaf built `open_deg` from shut)
	d.built_deg = float(m.get_meta(&"posed_deg", m.get_meta(&"open_deg", 90.0)))
	d.open_to = float(m.get_meta(&"open_deg", 90.0))
	if d.open_to < 30.0:
		d.open_to = 88.0
	d.walled = m.has_meta(&"door_wall")
	d.width = float(m.get_meta(&"leaf_w", 0.9))
	d.height = float(m.get_meta(&"leaf_h", 2.0))
	d.y0 = float(m.get_meta(&"leaf_y0", 0.0))
	d.max_deg = float(m.get_meta(&"max_deg", maxf(d.open_to, 90.0)))
	d.both_ways = bool(m.get_meta(&"both_ways", false))
	d.into = d.open_dir
	if m.has_meta(&"into"):
		d.into = m.get_meta(&"into")
	d.iron = bool(m.get_meta(&"iron", false))
	d.cell = bool(m.get_meta(&"door_cell", false))
	if m.has_meta(&"door_key"):
		d.key = StringName(String(m.get_meta(&"door_key")))
	d.locks_in = d.iron and m.has_meta(&"door_lock")
	for p in d.members:
		d._built.append(p.transform)
	d.deg = d.built_deg
	d.target = d.deg
	return d


## The way the leaf points from its hinge at `a` degrees from shut (the structure's space).
func dir_at(a: float) -> Vector3:
	var r := deg_to_rad(a)
	return (shut_dir * cos(r) + open_dir * sin(r)).normalized()


## Its members turned to `a` degrees from shut (no animation: put there).
func pose(a: float) -> void:
	deg = a
	var turn := Basis(_axis(), deg_to_rad(a - built_deg))
	for i in members.size():
		var m := members[i]
		if not is_instance_valid(m) or m.broken or m.get_parent() != building:
			continue
		var t: Transform3D = _built[i]
		m.transform = Transform3D(turn * t.basis, hinge + turn * (t.origin - hinge))
	if not members.is_empty() and is_instance_valid(members[0]):
		members[0].set_meta(&"posed_deg", a)


## Where member `m` stands with the leaf at `a` degrees from shut (the structure's space).
func rest_transform(m: StructureMember, a: float) -> Transform3D:
	var i := members.find(m)
	if i < 0:
		return m.transform
	var turn := Basis(_axis(), deg_to_rad(a - built_deg))
	var t: Transform3D = _built[i]
	return Transform3D(turn * t.basis, hinge + turn * (t.origin - hinge))


## Its middle at its own height, where it is now (the structure's space).
func middle_local() -> Vector3:
	var p := hinge + dir_at(deg) * width * 0.5
	p.y = y0 + height * 0.5
	return p


## These members no longer hang on it (kicked out of it, torn off with it): it swings without them.
func drop_members(list: Array[StructureMember]) -> void:
	for m in list:
		var i := members.find(m)
		if i >= 0:
			members.remove_at(i)
			_built.remove_at(i)


## The hinge's turning axis: from shut toward open.
func _axis() -> Vector3:
	var a := shut_dir.cross(open_dir)
	return a.normalized() if a.length() > 0.01 else Vector3.UP


func broken() -> bool:
	for m in members:
		if not is_instance_valid(m) or m.broken or m.get_parent() != building:
			return true
	return false


## Shut (within a few degrees of it), and so in the way.
func is_shut() -> bool:
	return absf(deg) < 4.0 and not broken()


## Can't be opened by a hand from `side` (+1 inside, -1 outside; 0 either): locked (no key) or barred
## from out there.
func refuses(side: int, holds_key := false) -> bool:
	if broken() or lock_broken:
		return false
	match lock:
		&"locked":
			if locks_in:
				return not holds_key  # (a cell: locked in as well as out)
			return side < 0 and not holds_key  # (from inside, its bolt drawn back: nobody's locked in)
		&"barred":
			return side < 0
	return false


## Which side of it `at` (world) is: +1 inside (the way `into` points), -1 out.
func side_of(at: Vector3) -> int:
	var w := building.global_transform
	var off := at - w * (hinge + shut_dir * width * 0.5)
	return 1 if off.dot(w.basis * into) >= 0.0 else -1


## Its middle when shut, on the ground (world): where a man goes through it.
func middle() -> Vector3:
	var w := building.global_transform
	return w * (hinge + shut_dir * width * 0.5 + Vector3.UP * (y0 - hinge.y))


## Its latch edge where it is now (world), at hand height.
func latch_point() -> Vector3:
	var w := building.global_transform
	var p := hinge + dir_at(deg) * (width - 0.08)
	p.y = y0 + 1.0
	return w * p


## Its state as the save keeps it (a kicked door's kicks too: what they left in the wood).
func to_dict() -> Dictionary:
	var d := {"deg": snappedf(target, 0.1), "lock": String(lock), "lock_broken": lock_broken}
	if kick != null and kick.kicks > 0:
		d["kick"] = kick.to_dict()
	return d


func changed() -> bool:
	return absf(target - start_deg) > 1.0 or lock != start_lock or lock_broken or (kick != null and kick.kicks > 0)
