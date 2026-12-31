class_name Doors
extends Node
## The town's doors (#1883; the door part, docs/PARTS.md "Doors"; config/doors.json). Every leaf the
## builder hangs (BuildingOpenings._leaf, the corner's glazed pair, the store's recessed leaf) is a
## DoorLeaf on its hinge: shut, ajar or open, swung with weight by a hand (the player's E, PlayerDoors),
## pushed on by a walk into it, opened by the townsfolk in their way and pulled to behind them.
## Locks by the town's book: a shop's way in unlocked and opened in its hours, shut and locked out of
## them; homes and the doctor's locked at night; Harlan's cabin always (his key). Saved by a sleep
## (`save_dict`: only doors changed from how the town stands them).
##
## A valley building's leaves are stood as the town stands them BEFORE its members are batched
## (`pose_built`, from SpecBuilding's `doors_on`): a shut door costs nothing more than an open one did.
## A leaf drawn on its own only once it's moved; at rest it goes back into a batch.

const CONFIG := "res://config/doors.json"
## The valley stands its doors (off: every leaf hangs open as built, the town before #1883).
static var town_default := true
## Every leaf's body (its RID): a way's sweep passes them (Waypoints._walkable: a man opens a door as
## he comes to it). Cleared as the doors go.
static var passable: Array[RID] = []

var cfg: Dictionary = {}
var leaves: Array[DoorLeaf] = []
## Member (instance id) -> its leaf.
var _of_member := {}
var _moving: Array[DoorLeaf] = []
## Leaves by a 4 m cell of their middles (x, z): the folk's look at them.
var _grid := {}
const CELL := 4.0
## Who may open a place's locked doors from in it (person ids), by building key.
var _own := {}
## Keys held: holder ("player" or a person id) -> [key names].
var keys := {}
## Each place's period last stood (the book's hours): only a change of it moves its doors.
var _period := {}
var _folk_t := 0.0
var _hour_t := 0.0
## Leaves a townsman opened: leaf -> seconds nobody's been by it.
var _opened_by_folk := {}
## Opened and shut, all told (the tests and the bridge's report).
var swings := 0
## This game's grain for its doors' wood (#1882, DoorKick): drawn for a new game (fixed by `town_seed`), kept by its save.
var grain := 0


static func find(tree: SceneTree) -> Doors:
	return tree.get_first_node_in_group(&"doors") as Doors if tree else null


## The leaves on the swing now (RoomLight's: a door's light follows its leaf, #2176).
func moving() -> Array[DoorLeaf]:
	return _moving


static func config() -> Dictionary:
	var f := FileAccess.open(CONFIG, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func _ready() -> void:
	add_to_group(&"doors")
	if grain == 0:
		# (as the town's run, ValleyFolk.run_seed: Engine's `town_seed` fixes it for the tests and a replay)
		var fixed := Engine.has_meta(&"town_seed")
		grain = 1 + (int(Engine.get_meta(&"town_seed")) if fixed else int(Time.get_ticks_usec() % 1000003))
	if cfg.is_empty():
		cfg = config()
	for h: String in (cfg.get("keys", {}) as Dictionary):
		keys[h] = (cfg.keys[h] as Array).duplicate()
	Events.bullet_hit.connect(_on_bullet)


## A ball through a door by its latch (a hand's width of its edge, at the lock's height): the lock's
## shot off, and it locks nothing more (its latch still holds it to: E, or a push, opens it).
func _on_bullet(info: Dictionary) -> void:
	var d := leaf_of(info.get("collider") as Node) if info.get("collider") is Node else null
	if d == null or d.lock_broken or d.broken() or d.iron:
		return  # (an iron lock box: the ball flattens on it)
	var at: Vector3 = info.get("position", Vector3.INF)
	var p := d.building.global_transform.affine_inverse() * at
	var along := (p - d.hinge).dot(d.dir_at(d.deg))
	if along > d.width - 0.22 and p.y > d.y0 + 0.75 and p.y < d.y0 + 1.3:
		d.lock_broken = true
		if d.lock != &"none":
			d.lock = &"latch"


func _exit_tree() -> void:
	passable.clear()


# --- the leaves -----------------------------------------------------------------------------------

## Every leaf of `b` (a structure): its pieces grouped (a member `<x>/panel` with all `<x>/...`).
static func leaves_of(b: Structure) -> Array[DoorLeaf]:
	var out: Array[DoorLeaf] = []
	# (Its nodes: a leaf's boards are never rows, #2200, so a building resting isn't made whole for this.)
	for m: StructureMember in b.awake_members():
		if not m.has_meta(&"hinge") or not m.has_meta(&"shut"):
			continue
		var more: Array[StructureMember] = []
		var sid := String(m.member_id)
		if m.has_meta(&"leaf_parts"):
			# A batten door's (BattenDoor): every member under the hinge plank's id.
			for o: StructureMember in BattenDoor.parts(b, m):
				if o != m:
					more.append(o)
		elif sid.ends_with("/panel"):
			var pre := sid.substr(0, sid.length() - 5)
			for o: StructureMember in b.awake_members():
				if o != m and String(o.member_id).begins_with(pre):
					more.append(o)
		var d := DoorLeaf.of(b, m, more)
		if d == null:
			continue
		# (the corner's pair, hung in no wall: the saloon's way in, standing open)
		d.outside = not _partition(b, String(m.get_meta(&"door_wall", "")))
		d.lock = &"latch" if d.outside and d.walled else &"none"
		d.start_deg = 0.0 if d.outside and d.walled else d.built_deg
		d.start_lock = d.lock
		if m.has_meta(&"door_lock"):
			# (its own: the jail's iron doors, #1995, shut and locked, its key on its member; in no wall,
			# so not a mission's: an empty `_barred`'s "" wall would match it)
			d.outside = false
			d.lock = StringName(String(m.get_meta(&"door_lock")))
			d.start_deg = 0.0
			d.start_lock = d.lock
		elif _mission_door(b, String(m.get_meta(&"door_wall", ""))):
			continue
		out.append(d)
	return out


## A partition's wall (a room's door), by the spec's walls.
static func _partition(b: Structure, wall_id: String) -> bool:
	var spec: Variant = b.get(&"spec")
	if not spec is Dictionary or wall_id == "":
		return false
	for w: Dictionary in (spec as Dictionary).get("walls", []):
		if String(w.get("id", "")) == wall_id:
			return bool(w.get("partition", false))
	return false


## A wall whose door a mission shuts and opens itself (the line shack's barred and latched doors,
## #1250; the cabin's kicked-in door, #1882 builds on these): left to it.
static func _mission_door(b: Structure, wall_id: String) -> bool:
	var latched: Variant = b.get(&"_latched")
	var barred: Variant = b.get(&"_barred")
	return (latched is Dictionary and (latched as Dictionary).has(wall_id)) \
			or (barred is Dictionary and String((barred as Dictionary).get("wall", "")) == wall_id)


## `b`'s leaves stood as the town stands them, before its batch (SpecBuilding.doors_on).
static func pose_built(b: Structure) -> void:
	for d in leaves_of(b):
		if absf(d.start_deg - d.built_deg) > 0.5:
			d.pose(d.start_deg)


## Take in every leaf of the valley's buildings (`buildings`: key -> building), `folk` the town's book.
func add_buildings(buildings: Dictionary, folk: ValleyFolk = null) -> void:
	for key: String in buildings:
		var b := buildings[key] as Structure
		if b == null or not is_instance_valid(b):
			continue
		var place := _place_of(key, folk)
		for d in leaves_of(b):
			# Stood as built by pose_built: where it is now.
			d.deg = d.start_deg
			d.target = d.deg
			if d.outside:
				d.place = StringName(place)
			var rule: Dictionary = (cfg.get("places", {}) as Dictionary).get(key, {})
			if d.outside:
				d.key = StringName(String(rule.get("key", key)))
			leaves.append(d)
			for m in d.members:
				_of_member[m.get_instance_id()] = d
				passable.append(m.get_rid())
			d.mid = d.middle()
			var c := _cell(d.mid)
			if not _grid.has(c):
				_grid[c] = []
			(_grid[c] as Array).append(d)
		_own[key] = _owners(key, folk)
	_stand_by_hours(true)


## A building key's place on the town's book: the lot's own id (a homestead's `id/building`: its id).
func _place_of(key: String, folk: ValleyFolk) -> String:
	if folk != null and folk.places != null and folk.places.has(StringName(key)):
		return key
	return key


func _owners(key: String, folk: ValleyFolk) -> Array:
	var out := []
	if folk == null or folk.data.is_empty():
		return out
	for p: Dictionary in folk.data.get("people", []):
		var mine := String(p.get("home", "")) == key
		for blk: Variant in p.get("day", []):
			mine = mine or (blk is Dictionary and String((blk as Dictionary).get("in", "")) == key)
		if mine:
			out.append(String(p.id))
	return out


static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))


func leaf_of(m: Node) -> DoorLeaf:
	return _of_member.get(m.get_instance_id()) if m != null else null


## `place`'s way in from the street: its outside leaf nearest the book's door point.
func door_of(place: StringName, near := Vector3.INF) -> DoorLeaf:
	var best: DoorLeaf = null
	var best_d := INF
	for d in leaves:
		if d.place != place or not d.outside:
			continue
		var dd := 0.0 if near == Vector3.INF else d.middle().distance_to(near)
		if best == null or dd < best_d:
			best = d
			best_d = dd
	return best


# --- keys -----------------------------------------------------------------------------------------

func holds(holder: String, key: StringName) -> bool:
	return key != &"" and ((keys.get(holder, []) as Array).has(String(key)) or (keys.get(holder, []) as Array).has(key))


func give_key(holder: String, key: StringName) -> void:
	if not keys.has(holder):
		keys[holder] = []
	if not holds(holder, key):
		(keys[holder] as Array).append(String(key))


## `man` (a person) may open `d` though it's locked: its key, or it's his own place and he's inside.
func may_unlock(d: DoorLeaf, man: Node) -> bool:
	if man == null:
		return false
	if man is Player:
		# (With the badge on he carries the deputy's ring, #2256: the jail and its cells are his to open.)
		return holds("player", d.key) or (StoryState.has_fact("nolaw.deputy") and holds("deputy", d.key))
	var pid := String(man.get(&"person_id")) if man.get(&"person_id") != null else ""
	if holds(pid, d.key):
		return true
	for key: String in _own:
		if (_own[key] as Array).has(pid) and d.key == StringName(String(((cfg.get("places", {}) as Dictionary).get(key, {}) as Dictionary).get("key", key))):
			return true
	return false


# --- swinging -------------------------------------------------------------------------------------

## Swing `d` to `deg` from shut (a hand on it; `by` who). Locked or barred against him: refused (false).
func swing(d: DoorLeaf, deg: float, by: Node = null) -> bool:
	if d == null or d.broken():
		return false
	if absf(deg) > 1.0 and d.is_shut() and d.refuses(d.side_of(by.global_position) if by is Node3D else 0, may_unlock(d, by)):
		return false
	if absf(deg) > 1.0 and d.lock == &"locked" and d.is_shut():
		d.lock = &"latch"  # (his key turned)
	if d.locks_in and absf(deg) < 1.0 and not d.lock_broken:
		d.lock = &"locked"  # (slammed to, its spring lock shot: #1995)
	deg = clampf(deg, -d.max_deg if d.both_ways else 0.0, d.max_deg)
	if absf(d.target - deg) < 0.5 and absf(d.deg - deg) < 0.5:
		return true
	var was_shut := d.is_shut()
	d.target = deg
	if absf(deg) > 1.0:
		d.opened_by = by
		d.opened_at = World.now()
	_start(d)
	swings += 1
	if GameAudio.enabled() and d.building.is_inside_tree():
		var at := d.latch_point()
		if d.iron:
			# Strap iron on its pins (#1995): the lock's clack and the frame's ring opening; shut, a clang.
			var io: Dictionary = cfg.get("iron", {})
			if was_shut and absf(deg) > 1.0:
				GameAudio.play(d.building, &"close", at, {"volume_db": -4.0, "pitch": 0.8})
				GameAudio.play(d.building, &"impact_metal", at, {"volume_db": float(io.get("open_db", -14.0)), "pitch": 0.55, "after": 0.12})
			elif not was_shut and absf(deg) < 1.0:
				GameAudio.play(d.building, &"impact_metal", at, {"volume_db": float(io.get("clang_db", -2.0)), "pitch": 0.5,
						"after": float(io.get("clang_after_s", 0.6))})
		elif was_shut and absf(deg) > 1.0:
			GameAudio.play(d.building, &"close", at, {"volume_db": -8.0, "pitch": 1.25})
		elif not was_shut and absf(deg) < 1.0:
			GameAudio.play(d.building, &"thump", at, {"volume_db": -6.0, "pitch": 1.1})
	return true


## Shut, or open less than `ajar_deg` (#2016): a hand on it, or a man coming to it, opens it the rest of
## the way. `going` reads where it's swinging to (a townsman's look), else where it stands.
func ajar(d: DoorLeaf, going := false) -> bool:
	return absf(d.target if going else d.deg) < float((cfg.get("swing", {}) as Dictionary).get("ajar_deg", 45.0))


func open(d: DoorLeaf, by: Node = null) -> bool:
	if d == null:
		return false
	var a := float((cfg.get("swing", {}) as Dictionary).get("open_deg", 88.0))
	return swing(d, maxf(a, d.open_to) if d.open_to > 100.0 else a, by)


func shut(d: DoorLeaf, by: Node = null) -> bool:
	return swing(d, 0.0, by)


## Lock it (shut first: a door is locked shut); `bar` a bar dropped in from inside.
func lock(d: DoorLeaf, bar := false) -> void:
	if d == null or d.lock_broken or d.broken():
		return
	shut(d)
	d.lock = &"barred" if bar else &"locked"


func _start(d: DoorLeaf) -> void:
	if _moving.has(d):
		return
	_moving.append(d)
	for m in d.members:
		if is_instance_valid(m) and not m.broken and m.get_parent() == d.building:
			d.building.unbatch(m)


## Put it where it's going now (no swing: a load, the hours stood on a start).
func put(d: DoorLeaf, deg: float) -> void:
	d.target = deg
	d.speed = 0.0
	if absf(d.deg - deg) < 0.1:
		return
	for m in d.members:
		if is_instance_valid(m) and not m.broken and m.get_parent() == d.building:
			d.building.unbatch(m)
	d.pose(deg)
	_settled(d)


func _physics_process(delta: float) -> void:
	if not _moving.is_empty():
		_step_swings(delta)
	_folk_t -= delta
	if _folk_t <= 0.0:
		var fc: Dictionary = cfg.get("folk", {})
		_folk_t = float(fc.get("every_s", 0.2))
		_folk_step(_folk_t)
	_hour_t -= delta
	if _hour_t <= 0.0:
		_hour_t = 1.0
		_stand_by_hours(false)


func _step_swings(delta: float) -> void:
	var sw: Dictionary = cfg.get("swing", {})
	var k := float(sw.get("stiff", 30.0))
	var c := 2.0 * sqrt(k) * float(sw.get("damp", 1.0))
	var top := float(sw.get("max_speed", 170.0))
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	for d: DoorLeaf in _moving.duplicate():
		if d.broken():
			_moving.erase(d)
			continue
		var kk := k
		var cc := c
		var tt := top
		if d.iron:
			# Heavy (#1995): a slower spring and a lower top speed, as `iron` says.
			var io: Dictionary = cfg.get("iron", {})
			kk = float(io.get("stiff", k))
			cc = 2.0 * sqrt(kk) * float(io.get("damp", sw.get("damp", 1.0)))
			tt = float(io.get("max_speed", top))
		var acc := kk * (d.target - d.deg) - cc * d.speed
		var v := clampf(d.speed + acc * delta, -tt, tt)
		var next := d.deg + v * delta
		if player != null and _in_sweep(d, d.deg, next, player.global_position, 0.32) \
				and not _step_back(d, next, player):
			d.speed = 0.0  # (against you: it stops there)
			continue
		d.speed = v
		if absf(d.target - next) < 0.3 and absf(v) < 6.0:
			next = d.target
			d.speed = 0.0
		d.pose(next)
		for m in d.members:
			if is_instance_valid(m):
				Sight.changed(m, true)
		if d.speed == 0.0 and next == d.target:
			_moving.erase(d)
			_settled(d)


## A door you pulled toward you (#2016: Doc's sick room door opens into the room; from inside, E swung it
## till it met you and stopped a third open across the doorway, "E: shut the door" and no way through):
## you step back out of its way as it comes, as a man does, never through a wall. False if you can't
## (a wall behind you, or someone else opened it): it stops against you as before.
func _step_back(d: DoorLeaf, next: float, player: Node3D) -> bool:
	if d.opened_by != player or next < d.deg or not player is CharacterBody3D:
		return false
	var body := player as CharacterBody3D
	for i in 3:
		if not _in_sweep(d, d.deg, next, body.global_position, 0.32):
			return true
		# Back from the hinge, past the leaf's edge (pushed along its face he'd end up shut in behind it).
		var n := body.global_position - d.building.global_transform * d.hinge
		n.y = 0.0
		var was := body.global_position
		body.move_and_collide(n.normalized() * 0.06)
		if body.global_position.distance_to(was) < 0.01:
			return false
	return not _in_sweep(d, d.deg, next, body.global_position, 0.32)


## At rest: back into its building's batch (drawn with the rest again).
func _settled(d: DoorLeaf) -> void:
	for m in d.members:
		if is_instance_valid(m) and not m.broken and m.get_parent() == d.building:
			Sight.changed(m, true)
			if m.kind != &"glass" and not m.has_meta(&"kicked"):
				d.building._batch_new(m)


## Would the leaf going from `a0` to `a1` sweep through `at` (world, a man `r` m round)?
func _in_sweep(d: DoorLeaf, a0: float, a1: float, at: Vector3, r: float) -> bool:
	var inv := d.building.global_transform.affine_inverse()
	var p := inv * at
	if p.y < d.y0 - 0.5 or p.y > d.y0 + d.height:
		return false
	var off := p - d.hinge
	off.y = 0.0
	var dist := off.length()
	if dist > d.width + r or dist < 0.05:
		return false
	var phi := rad_to_deg(atan2(off.dot(d.open_dir), off.dot(d.shut_dir)))
	var pad := rad_to_deg(asin(clampf(r / maxf(dist, r), 0.0, 1.0)))
	var lo := minf(a0, a1)
	var hi := maxf(a0, a1)
	# Only the side it's moving into: what's already on the leaf's face is behind it.
	if a1 > a0:
		return phi + pad > a0 + 0.5 and phi - pad < hi
	return phi - pad < a0 - 0.5 and phi + pad > lo


## A kick on `d` (#1882; PlayerShove): shut, the door takes it (DoorKick: it gives, buckles, bursts);
## standing open, it's flung open on its hinges. `joules` behind the boot, the boot at `boot_y`.
func kicked(d: DoorLeaf, at: Vector3, dir: Vector3, joules: float, boot_y: float, by: Node = null) -> Dictionary:
	if d == null or (d.broken() and (d.kick == null or not d.kick.burst)):
		return {}
	if not d.is_shut() or (d.kick != null and d.kick.burst):
		var w := d.building.global_transform.basis
		var r := deg_to_rad(d.deg)
		var n := w * (-d.shut_dir * sin(r) + d.open_dir * cos(r))
		var to := d.max_deg if dir.dot(n) >= 0.0 else (-d.max_deg if d.both_ways else 0.0)
		if d.kick == null or not d.kick.burst:
			_moving.erase(d)
			d.target = to
			d.speed = signf(to - d.deg) * float((cfg.get("swing", {}) as Dictionary).get("max_speed", 170.0)) * 2.0
			_start(d)
		return {"stage": &"swung"}
	if d.iron:
		# Strap iron riveted up (#1995): the boot rings it on its pins and stops dead; nothing gives.
		if GameAudio.enabled() and d.building.is_inside_tree():
			GameAudio.play(d.building, &"impact_metal", at, {"volume_db": float((cfg.get("iron", {}) as Dictionary).get("kick_db", 0.0)), "pitch": 0.6})
		return {"worth": 0.0, "stage": &"held", "hold": 0.0, "iron": true}
	_moving.erase(d)
	var r := DoorKick.of(d).take(at, dir, joules, boot_y, by)
	if d.kick.burst:
		_opened_by_folk.erase(d)
	return r


## A walk into an ajar or unlatched leaf (`by` moving `vel`) swings it on (PlayerDoors).
func pushed(d: DoorLeaf, by: Node3D, vel: Vector3) -> void:
	if d == null or d.broken() or vel.length() < 0.3:
		return
	if d.is_shut() and d.lock != &"none":
		return  # (on its latch: a push doesn't open it)
	var w := d.building.global_transform.basis
	var r := deg_to_rad(d.deg)
	var n := w * (-d.shut_dir * sin(r) + d.open_dir * cos(r))  # the way the leaf turns as it opens
	var way := signf(vel.dot(n))
	var push := float((cfg.get("swing", {}) as Dictionary).get("push_deg", 70.0))
	var to := clampf(d.deg + way * push, -d.max_deg if d.both_ways else 0.0, d.max_deg)
	if way > 0.0 and to > d.target:
		swing(d, to, by)
	elif way < 0.0 and to < d.target and not d.is_shut():
		if d.opened_by == by:
			# (#2016: still coming open in his hand, he stepped into it, not shut it; #1879: nor once it's open: a room's
			# door opening in, he brushed its face on his way out and swung it back across the doorway. E shuts it.)
			return
		swing(d, maxf(to, 0.0), by)


# --- the townsfolk --------------------------------------------------------------------------------

func _folk_step(dt: float) -> void:
	var fc: Dictionary = cfg.get("folk", {})
	var reach := float(fc.get("reach_m", 1.7))
	var clear := float(fc.get("clear_m", 1.9))
	var near := {}
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		var man := n as Node3D
		if man == null or not man.is_inside_tree() or not _on_feet(man):
			continue
		var at := man.global_position
		var c := _cell(at)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for d: DoorLeaf in _grid.get(c + Vector2i(dx, dz), []):
					var dist := Vector2(at.x, at.z).distance_to(Vector2(d.mid.x, d.mid.z))
					if absf(at.y - d.mid.y) > 1.6:
						continue
					if dist < clear:
						near[d] = true
					if dist < reach and ajar(d, true) and not d.broken() and not d.cell:
						if open(d, man):
							_opened_by_folk[d] = 0.0
	var after := float(fc.get("shut_after_s", 1.6))
	for d: DoorLeaf in _opened_by_folk.keys():
		if near.has(d):
			_opened_by_folk[d] = 0.0
			continue
		_opened_by_folk[d] = float(_opened_by_folk[d]) + dt
		if float(_opened_by_folk[d]) >= after:
			_opened_by_folk.erase(d)
			if not _stands_open(d) and not (is_instance_valid(d.opened_by) and d.opened_by is Player):
				shut(d, d.opened_by if is_instance_valid(d.opened_by) else null)


static func _on_feet(man: Node) -> bool:
	var ph: Variant = man.get(&"physiology")
	return ph == null or bool((ph as Object).call(&"is_conscious"))


# --- the book's hours -----------------------------------------------------------------------------

func _hour() -> float:
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	return clock.time_of_day if clock else 12.0


## Whether `key`'s doors stand open and unlocked now (a shop in its hours), locked, or latched.
func _period_of(key: String) -> StringName:
	var rule: Dictionary = (cfg.get("places", {}) as Dictionary).get(key, {})
	var h := _hour()
	if rule.has("shop"):
		var folk := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
		var open := folk.shop_open(StringName(String(rule.shop))) if folk else FolkDayBook.in_hours(h, [7.0, 18.0])
		return &"open" if open else &"locked"
	match String(rule.get("lock", cfg.get("default_lock", "night"))):
		"always":
			return &"locked"
		"never":
			return &"latch"
		_:
			return &"locked" if FolkDayBook.in_hours(h, cfg.get("night", [21.0, 6.0])) else &"latch"


## A shop's way in standing open in its hours.
func _stands_open(d: DoorLeaf) -> bool:
	return d.outside and d.place != &"" and _period.get(String(d.place)) == &"open" and d == door_of(d.place)


## Each place's doors as its period has them; `now`: put there (a start, a load) not swung.
func _stand_by_hours(now: bool) -> void:
	var by_place := {}
	for d in leaves:
		if d.outside and d.place != &"" and d.walled:
			by_place[String(d.place)] = true
	for key: String in by_place:
		var p := _period_of(key)
		if _period.get(key) == p:
			continue
		var first := not _period.has(key)
		_period[key] = p
		var front := door_of(StringName(key), _front_point(key))
		for d in leaves:
			if String(d.place) != key or not d.outside or not d.walled:
				continue
			if d.lock_broken or d.broken():
				continue
			var want := d.deg
			match p:
				&"open":
					d.lock = &"latch"
					if d == front:
						want = float((cfg.get("swing", {}) as Dictionary).get("open_deg", 88.0))
				&"locked":
					d.lock = &"locked"
					want = 0.0
				_:
					d.lock = &"latch"
			if first:
				d.start_deg = want
				d.start_lock = d.lock
			if now or first:
				put(d, want)
			elif absf(want - d.target) > 0.5:
				swing(d, want, null)


func _front_point(key: String) -> Vector3:
	var folk := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if folk and folk.places and folk.places.has(StringName(key)):
		return folk.places.at(StringName(key))
	return Vector3.INF


# --- the save -------------------------------------------------------------------------------------

func save_dict() -> Dictionary:
	var out := {}
	for d in leaves:
		if d.changed():
			out[String(d.id)] = d.to_dict()
	return {"doors": out, "keys": keys.duplicate(true), "period": _period.duplicate(), "grain": grain}


func load_dict(sd: Dictionary) -> void:
	var by_id := {}
	for d in leaves:
		by_id[String(d.id)] = d
	if sd.has("period"):
		for k: String in (sd.period as Dictionary):
			_period[k] = StringName(String(sd.period[k]))
	if sd.has("keys"):
		keys = (sd.keys as Dictionary).duplicate(true)
	grain = int(sd.get("grain", grain))
	# Every door as the town stands it, then the changed ones as they were.
	for d in leaves:
		d.lock = d.start_lock
		d.lock_broken = false
		put(d, d.start_deg)
	for id: String in (sd.get("doors", {}) as Dictionary):
		var d: DoorLeaf = by_id.get(id)
		if d == null:
			continue
		var e: Dictionary = sd.doors[id]
		d.lock = StringName(String(e.get("lock", d.lock)))
		d.lock_broken = bool(e.get("lock_broken", false))
		put(d, float(e.get("deg", d.start_deg)))
		if e.has("kick"):
			DoorKick.of(d).from_dict(e.kick)


func report() -> Dictionary:
	var shut_n := 0
	var locked := 0
	for d in leaves:
		shut_n += 1 if d.is_shut() else 0
		locked += 1 if d.lock in [&"locked", &"barred"] else 0
	return {"leaves": leaves.size(), "shut": shut_n, "locked": locked, "moving": _moving.size(), "swings": swings}
