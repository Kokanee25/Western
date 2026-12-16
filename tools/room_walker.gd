extends RefCounted
## The room walker (#1849): every spot of a building the player's own body can stand on, and which of
## them he can walk to from the street, found with his own movement, not a navmesh's guess.
##
## Three passes over one building (the building lab's set, experiments/building_lab/lab.gd, its doors
## all opened as a hand opens them, Doors):
##
## 1. **Spots.** A grid (`cell` m) over the lot: down each cell's line every floor a man could stand
##    on (a ray's hit no steeper than the player's `floor_max_angle`), and at each the player's own
##    capsule (PlayerTuning: radius, standing height; crouched height for the low ones) tried for room.
## 2. **The walk.** From the walk in front of the street door, a breadth-first walk: from each spot
##    reached, the player himself is set down there and walks (his own `_physics_step`, the forward
##    key held, steered at the next cell) to each neighbouring cell; where he comes to rest is the
##    spot that step reached. Steps, stairs, thresholds, a ladder (he climbs it as in play: forward
##    into it) and every collider in the way (furniture, a prop, an open leaf) are his body's to meet.
## 3. **What it means.** Per room of the spec (`rooms`: rect and level): its standing floor and how
##    much of it is reached; spots reached he can't walk back out of (stuck); each use point (the
##    spec's: where a man stands to use the bar, a cot, a desk) reached or not; each door's clear
##    width against his body; each stair walked up and down whole; and what blocks the way into each
##    unreached floor (the collider across the step from a reached spot to a standing one beyond).
##
## Everything runs inside one frame (no engine ticks between steps: nothing else moves in the lab).
## Untyped where it names the player (a -s script compiles before the autoloads).

const STEP_FRAMES := 40
const LADDER_FRAMES := 900
const DT := 1.0 / 60.0
## A neighbour's spot is the one in that cell within this height of the spot left.
const MAX_DY := 0.45
## A doorway narrower than the body and this margin is listed.
const DOOR_MARGIN := 0.1

var lab: Node3D
var building: Node3D
var spec: Dictionary
var player  # Player
var cell := 0.25
var space: PhysicsDirectSpaceState3D
var mask := 1
var stand_shape: CapsuleShape3D
var low_shape: CapsuleShape3D
var lift := 0.3
var levels: Array = []  ## [[name, y], ...] low to high
## Spots: index -> {p: Vector3, c: Vector2i, low: bool}
var spots: Array = []
## Cell (Vector2i) -> [spot index, ...]
var by_cell := {}
var reached := {}
var edges := {}  ## from -> {to: true}
var steps_tried := 0
var origin := Vector2.ZERO
var size := Vector2.ZERO
var start := -1
## Off (CI's quick walk): a step to a spot already reached isn't walked again, so the stuck spots (which
## need every way back) aren't found; what's reached is the same.
var thorough := true
## Debugging (walk_rooms.gd --trace=x,z,x,z): one step walked and printed frame by frame.
var trace_from: Array = []
## Only the stairs walked (walk_rooms.gd --stairs): a stair's check again without the whole walk.
var stairs_only := false


func _trace() -> void:
	var a := spot_at(Vector3(float(trace_from[0]), 5.0, float(trace_from[1])), 10.0)
	var to := Vector3(float(trace_from[2]), spots[a].p.y, float(trace_from[3]))
	print("trace from spot %d %s (%s) to %s" % [a, spots[a].p, spots[a].on, to])
	Input.action_press(&"move_forward")
	_set_down(spots[a].p, to, false)
	for f in 300:
		_face(to)
		player._physics_step(DT)
		if f % 20 == 0: print("  %d %s v %s floor %s" % [f, player.global_position, player.velocity, player.is_on_floor()])
	print("  lands on spot %d" % spot_at(player.global_position))
	for i in player.get_slide_collision_count():
		var c: KinematicCollision3D = player.get_slide_collision(i)
		print("  touching %s at %s normal %s" % [_name_of(c.get_collider() as Node), c.get_position(), c.get_normal()])
	Input.action_release(&"move_forward")


func _init(p_lab: Node3D, p_player, p_cell := 0.25) -> void:
	lab = p_lab
	building = lab.building
	spec = lab.spec
	player = p_player
	cell = p_cell
	space = building.get_world_3d().direct_space_state
	mask = player.collision_mask
	# His body above what his step-up takes in its stride (a stair's next riser, a threshold): what
	# stands in the way of that is the walk's to find, not the spot's.
	lift = player.tuning.step_height
	stand_shape = CapsuleShape3D.new()
	stand_shape.radius = player.tuning.radius
	stand_shape.height = player.tuning.stand_height - lift
	low_shape = CapsuleShape3D.new()
	low_shape.radius = player.tuning.radius
	low_shape.height = player.tuning.crouch_height - lift
	for k: String in spec.levels:
		var v: Variant = spec.levels[k]
		if v is Dictionary:
			var y := float((v as Dictionary).get("top", (v as Dictionary).get("floor", NAN)))
			if not is_nan(y):
				levels.append([k, y])
	levels.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) < float(b[1]))


## The whole walk: {spots, reached, rooms, use_points, doors, stairs, stuck, blockers, ...}.
func run(margin := 2.0) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	# The lot, and every room past it (a cell wing, a kitchen wing, a tower's porch).
	var lo := Vector2.ZERO
	var hi := Vector2(float(spec.lot.width), float(spec.lot.depth))
	for r: Dictionary in spec.get("rooms", []):
		var rect: Array = r.get("rect", [])
		if rect.size() >= 4:
			lo = Vector2(minf(lo.x, float(rect[0])), minf(lo.y, float(rect[1])))
			hi = Vector2(maxf(hi.x, float(rect[2])), maxf(hi.y, float(rect[3])))
	# And every stair's foot (a porch's steps out the side, a back door's flight).
	for ramp: Node3D in building.find_children("Ramp_*", "StaticBody3D", true, false):
		var g := ramp.global_position
		lo = Vector2(minf(lo.x, g.x - 1.5), minf(lo.y, g.z - 1.5))
		hi = Vector2(maxf(hi.x, g.x + 1.5), maxf(hi.y, g.z + 1.5))
	origin = lo - Vector2(margin, margin + 1.0)
	size = hi - lo + Vector2(margin * 2.0, margin * 2.0 + 1.0)
	_find_spots()
	if not trace_from.is_empty():
		_trace()
		return {}
	if stairs_only:
		return {"building": String(spec.id), "stairs": _stairs()}
	var t1 := Time.get_ticks_msec()
	start = _start_spot()
	_walk()
	var t2 := Time.get_ticks_msec()
	var back := _can_return() if thorough else reached
	var out := {
		"building": String(spec.id), "cell": cell, "origin": [origin.x, origin.y], "size": [size.x, size.y],
		"levels": levels, "start": _p(spots[start].p) if start >= 0 else [],
		"body": {"radius": player.tuning.radius, "height": player.tuning.stand_height, "crouch": player.tuning.crouch_height,
				"step": player.tuning.step_height, "floor_deg": rad_to_deg(player.floor_max_angle)},
		"spot_count": spots.size(), "reached_count": reached.size(), "steps_tried": steps_tried,
	}
	out["rooms"] = _rooms()
	out["stuck"] = _stuck(back)
	out["use_points"] = _use_points()
	out["doors"] = _doors()
	out["stairs"] = _stairs()
	out["blockers"] = _blockers()
	out["spots"] = _spot_list(back)
	out["ms"] = {"spots": t1 - t0, "walk": t2 - t1, "all": Time.get_ticks_msec() - t0}
	return out


# --- 1. Spots -------------------------------------------------------------------------------------

func _find_spots() -> void:
	var nx := int(ceil(size.x / cell))
	var nz := int(ceil(size.y / cell))
	var top := float(levels[-1][1]) + 12.0 if not levels.is_empty() else 20.0
	var floor_cos: float = cos(player.floor_max_angle) - 0.01
	for ix in nx:
		for iz in nz:
			var x := origin.x + (ix + 0.5) * cell
			var z := origin.y + (iz + 0.5) * cell
			var from := Vector3(x, top, z)
			var guard := 0
			while guard < 12:
				guard += 1
				var q := PhysicsRayQueryParameters3D.create(from, Vector3(x, -8.0, z), mask)
				q.exclude = [player.get_rid()]
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				var p: Vector3 = hit.position
				var n: Vector3 = hit.normal
				from = p - Vector3(0, 0.03, 0)
				if n.y >= floor_cos and _floor_like(hit.collider as Node, n):
					var fit := _fits(p)
					if fit < 0:
						# Not at the cell's middle: anywhere in the cell (a doorway the grid's lines miss).
						var got := _fit_in_cell(p, floor_cos)
						if not got.is_empty():
							p = got[0]
							fit = got[1]
					if fit >= 0 and spot_near(Vector2i(ix, iz), p.y, 0.2) < 0:
						var i := spots.size()
						spots.append({"p": p, "c": Vector2i(ix, iz), "low": fit == 1, "on": _name_of(hit.collider as Node)})
						var c := Vector2i(ix, iz)
						if not by_cell.has(c):
							by_cell[c] = []
						(by_cell[c] as Array).append(i)


## Floor a man walks on: not the top of furniture or a prop (he'd climb onto it, not walk), nor a
## pitched roof, a girder's or a chimney's top, nor a person.
func _floor_like(c: Node, n: Vector3) -> bool:
	var name := _name_of(c)
	if name.begins_with("prop:") or name.contains("Hitbox") or name.contains("chimney") or name.contains("girder") \
			or name.contains("fence") or name.contains("beam") or name.contains("/door_") or name.contains("rail"):
		return false
	if name.contains("ridge"):
		return false
	if name.contains("roof") or name.contains("shake") or name.contains("rafter") or name.contains("eave"):
		return n.y > 0.995  # (a flat roof's deck: the jail's)
	return true


const JITTER := [Vector2(-0.35, 0), Vector2(0.35, 0), Vector2(0, -0.35), Vector2(0, 0.35),
		Vector2(-0.35, -0.35), Vector2(0.35, 0.35), Vector2(-0.35, 0.35), Vector2(0.35, -0.35)]


## [spot, fit] at the first place off the cell's middle (a share of `cell`) where he fits, or [].
func _fit_in_cell(p: Vector3, floor_cos: float) -> Array:
	for o: Vector2 in JITTER:
		var x := p.x + o.x * cell
		var z := p.z + o.y * cell
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, p.y + 0.35, z), Vector3(x, p.y - 0.35, z), mask)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y < floor_cos:
			continue
		var f := _fits(hit.position)
		if f >= 0:
			return [hit.position, f]
	return []


## 0 he stands there, 1 only stooped, -1 not at all.
func _fits(p: Vector3) -> int:
	# Nothing over his feet within a step's height (the boards over a ceiling, a shelf's underside).
	var up := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.02, 0), p + Vector3(0, lift + 0.05, 0), mask)
	up.exclude = [player.get_rid()]
	if not space.intersect_ray(up).is_empty():
		return -1
	if _clear(stand_shape, p):
		return 0
	if _clear(low_shape, p):
		return 1
	return -1


func _clear(shape: CapsuleShape3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = mask
	q.exclude = [player.get_rid()]
	q.transform = Transform3D(Basis(), p + Vector3(0, lift + shape.height * 0.5 + 0.02, 0))
	return space.intersect_shape(q, 1).is_empty()


## The spot in a cell nearest `y` (within MAX_DY), or -1.
func spot_near(c: Vector2i, y: float, within := MAX_DY) -> int:
	var best := -1
	var bd := within
	for i: int in by_cell.get(c, []):
		var dy := absf(float(spots[i].p.y) - y)
		if dy <= bd:
			bd = dy
			best = i
	return best


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(int(floor((p.x - origin.x) / cell)), int(floor((p.z - origin.y) / cell)))


## The spot where he stands (his feet), or -1.
func spot_at(p: Vector3, within := 0.25) -> int:
	var c := cell_of(p)
	var i := spot_near(c, p.y, within)
	if i >= 0:
		return i
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var j := spot_near(c + Vector2i(dx, dz), p.y, within)
			if j >= 0 and (i < 0 or Vector2(spots[j].p.x - p.x, spots[j].p.z - p.z).length() < Vector2(spots[i].p.x - p.x, spots[i].p.z - p.z).length()):
				i = j
	return i


# --- 2. The walk ----------------------------------------------------------------------------------

## The street door: the outside leaf nearest the street (lowest z), a little way out from it on the walk.
func _start_spot() -> int:
	var ds := Doors.find(building.get_tree())
	var best: DoorLeaf = null
	if ds:
		for l: DoorLeaf in ds.leaves:
			if l.outside and (best == null or l.mid.z < best.mid.z - 0.5 or (absf(l.mid.z - best.mid.z) <= 0.5 and l.mid.y < best.mid.y)):
				best = l
	var at := Vector3(float(spec.lot.width) * 0.5, 1.0, -1.2)
	if best:
		# Out: whichever side of the leaf is farther from the building's middle (a leaf can open out).
		var mid := Vector3(float(spec.lot.width) * 0.5, best.mid.y, float(spec.lot.depth) * 0.5)
		var into := best.into if best.into.length() > 0.1 else Vector3.BACK
		var a := best.mid + into * 1.1
		var b := best.mid - into * 1.1
		at = a if a.distance_to(mid) > b.distance_to(mid) else b
	var c := cell_of(at)
	var i := -1
	var r := 0
	while i < 0 and r < 12:
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var j := spot_near(c + Vector2i(dx, dz), at.y, 1.2)
				if j >= 0 and (i < 0 or spots[j].p.distance_to(at) < spots[i].p.distance_to(at)):
					i = j
		r += 1
	return i


const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]


func _walk() -> void:
	if start < 0:
		return
	reached[start] = true
	var queue: Array[int] = [start]
	var head := 0
	Input.action_press(&"move_forward")
	while head < queue.size():
		var a: int = queue[head]
		head += 1
		var from: Dictionary = spots[a]
		for dir: Vector2i in DIRS:
			var b := _next_along(from, dir)
			if b < 0 or (not thorough and reached.has(b)):
				continue
			var land := step(a, spots[b].p)
			if land < 0 or land == a:
				continue
			if not edges.has(a):
				edges[a] = {}
			edges[a][land] = true
			if not reached.has(land):
				reached[land] = true
				queue.append(land)
	Input.action_release(&"move_forward")


## The spot a step that way goes for: the next cell's (up at most MAX_DY, down at most DROP), or, if he
## has no room in it (beside a porch's edge, a step's riser), the next cell on that has one.
const DROP := 1.6


func _next_along(from: Dictionary, dir: Vector2i) -> int:
	for k in range(1, 4):
		var c: Vector2i = from.c + dir * k
		var best := -1
		var bd := INF
		for i: int in by_cell.get(c, []):
			var dy := float(spots[i].p.y) - float(from.p.y)
			if dy > MAX_DY * k or dy < -DROP:
				continue
			if absf(dy) < bd:
				bd = absf(dy)
				best = i
		if best >= 0:
			return best
	return -1


## Set him down on spot `a` and walk him at `to` with the forward key, as a player steers; the spot
## where he comes to rest (-1 none: stalled where no spot is, or fell out of the grid). A ladder met
## on the way is climbed to its end.
func step(a: int, to: Vector3) -> int:
	steps_tried += 1
	var from: Vector3 = spots[a].p
	_set_down(from, to, bool(spots[a].low))
	var dir := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var dist := dir.length()
	dir = dir / maxf(dist, 0.001)
	var still := 0
	var prev: Vector3 = player.global_position
	var f := 0
	while f < STEP_FRAMES or (player.ladder != null and f < LADDER_FRAMES):
		f += 1
		if player.ladder == null:
			_face(to)
		player._physics_step(DT)
		var p: Vector3 = player.global_position
		if player.ladder == null:
			var along := Vector3(p.x - from.x, 0.0, p.z - from.z).dot(dir)
			if along >= dist:
				break
			if p.distance_to(prev) < 0.002:
				still += 1
				if still >= 6:
					break
			else:
				still = 0
		if p.y < -10.0:
			return -1
		prev = p
	# Let him settle onto what's underfoot (a step's top, a ramp).
	var keep_v: Vector3 = player.velocity
	player.velocity = Vector3(0, keep_v.y, 0)
	for k in 3:
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.move_and_slide()
	return spot_at(player.global_position)


func _set_down(at: Vector3, look: Vector3, low: bool) -> void:
	player.ladder = null
	player.force_crouch = low
	player.global_position = at + Vector3(0, 0.02, 0)
	player.velocity = Vector3.ZERO
	_face(look)
	player.move_and_slide()  # (on the floor, so the first frame walks)


func _face(to: Vector3) -> void:
	var v: Vector3 = to - player.global_position
	if Vector2(v.x, v.z).length() > 0.02:
		player.rotation.y = atan2(-v.x, -v.z)


## Every reached spot he can walk back to the street from (the edges walked, backwards from the start).
func _can_return() -> Dictionary:
	var into := {}
	for a: int in edges:
		for b: int in edges[a]:
			if not into.has(b):
				into[b] = []
			(into[b] as Array).append(a)
	var back := {start: true}
	var q: Array = [start]
	var h := 0
	while h < q.size():
		var b: int = q[h]
		h += 1
		for a: int in into.get(b, []):
			if not back.has(a):
				back[a] = true
				q.append(a)
	return back


# --- 3. What it means -----------------------------------------------------------------------------

## The level a spot is on: the highest whose floor is at most a little above it.
func level_of(y: float) -> String:
	var name := "outside"
	for l: Array in levels:
		if float(l[1]) <= y + 0.6:
			name = String(l[0])
	return name


func _rooms() -> Array:
	var out := []
	var area := cell * cell
	for r: Dictionary in spec.get("rooms", []):
		var rect: Array = r.get("rect", [])
		if rect.size() < 4:
			continue
		var lvl := String(r.get("level", "ground"))
		var ly := _level_y(lvl)
		var n := 0
		var got := 0
		var low := 0
		for i in spots.size():
			var p: Vector3 = spots[i].p
			if p.x < float(rect[0]) or p.x > float(rect[2]) or p.z < float(rect[1]) or p.z > float(rect[3]):
				continue
			if not is_nan(ly) and (p.y < ly - 0.35 or p.y > ly + 1.2):
				continue
			n += 1
			if reached.has(i):
				got += 1
			if spots[i].low:
				low += 1
		var floor_m2 := (float(rect[2]) - float(rect[0])) * (float(rect[3]) - float(rect[1]))
		out.append({"id": String(r.id), "level": lvl, "rect": rect, "floor_m2": snappedf(floor_m2, 0.1),
				"stand_m2": snappedf(n * area, 0.01), "reached_m2": snappedf(got * area, 0.01),
				"low_m2": snappedf(low * area, 0.01), "unreached_m2": snappedf((n - got) * area, 0.01),
				"reached": got > 0, "use": String(r.get("use", ""))})
	return out


func _level_y(lvl: String) -> float:
	for l: Array in levels:
		if String(l[0]) == lvl:
			return float(l[1])
	return NAN


## Reached spots he can't walk back out from, in clusters: [{at, m2, spots}].
func _stuck(back: Dictionary) -> Array:
	var bad := {}
	for i: int in reached:
		if not back.has(i):
			bad[i] = true
	return _clusters(bad).map(func(c: Array) -> Dictionary: return _cluster_info(c))


func _clusters(set: Dictionary) -> Array:
	var seen := {}
	var out := []
	for i: int in set:
		if seen.has(i):
			continue
		var group := [i]
		seen[i] = true
		var h := 0
		while h < group.size():
			var a: int = group[h]
			h += 1
			for dir: Vector2i in DIRS:
				var b := spot_near(spots[a].c + dir, spots[a].p.y)
				if b >= 0 and set.has(b) and not seen.has(b):
					seen[b] = true
					group.append(b)
		out.append(group)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return out


func _cluster_info(c: Array) -> Dictionary:
	var m := Vector3.ZERO
	for i: int in c:
		m += spots[i].p
	m /= float(c.size())
	return {"at": _p(m), "m2": snappedf(c.size() * cell * cell, 0.01), "spots": c.size(), "level": level_of(m.y), "room": room_at(m)}


func room_at(p: Vector3) -> String:
	var best := ""
	for r: Dictionary in spec.get("rooms", []):
		var rect: Array = r.get("rect", [])
		if rect.size() < 4:
			continue
		if p.x < float(rect[0]) or p.x > float(rect[2]) or p.z < float(rect[1]) or p.z > float(rect[3]):
			continue
		var ly := _level_y(String(r.get("level", "ground")))
		if not is_nan(ly) and (p.y < ly - 0.35 or p.y > ly + 1.2):
			continue
		best = String(r.id)
	return best


## Each use point: reached if a spot he walked to is within `reach` of it (on its level).
func _use_points() -> Array:
	var out := []
	for u: Dictionary in spec.get("use_points", []):
		var at: Array = u.get("at", [])
		if at.size() < 3:
			continue
		var p := Vector3(float(at[0]), float(at[1]), float(at[2]))
		var near_reached := INF
		var near_stand := INF
		for i in spots.size():
			var s: Vector3 = spots[i].p
			if absf(s.y - p.y) > 0.6:
				continue
			var dd := Vector2(s.x - p.x, s.z - p.z).length()
			near_stand = minf(near_stand, dd)
			if reached.has(i):
				near_reached = minf(near_reached, dd)
		# Sat or lain on (a chair, a cot): reached from beside it; stood at: on the spot or by it.
		var reach := 1.2 if u.has("prop") or String(u.get("use", "")) in ["sit", "lie", "sleep"] else 0.6
		out.append({"id": String(u.get("id", "")), "use": String(u.get("use", "")), "who": String(u.get("who", "")),
				"at": _p(p), "room": room_at(p), "reached": near_reached <= reach,
				"nearest_reached_m": snappedf(near_reached, 0.01) if near_reached < INF else -1.0,
				"nearest_stand_m": snappedf(near_stand, 0.01) if near_stand < INF else -1.0})
	return out


## Every door of the spec's walls and partitions: its clear width (less the open leaf's thickness)
## against the body's width and a margin; and each leaf's swing (the lab's own check).
func _doors() -> Dictionary:
	var narrow := []
	var all := 0
	var need: float = player.tuning.radius * 2.0 + DOOR_MARGIN
	for key: String in ["walls", "partitions"]:
		for w: Variant in spec.get(key, []):
			if not w is Dictionary:
				continue
			for o: Dictionary in (w as Dictionary).get("openings", []):
				if String(o.get("type", "")) != "door":
					continue
				all += 1
				var width := float(o.get("width", 0.9))
				var clear := width - (0.045 if not o.get("open", false) else 0.0)
				if clear < need:
					var line: Array = (w as Dictionary).get("line", [])
					var where := []
					if line.size() >= 2:
						var a := Vector2(float(line[0][0]), float(line[0][1]))
						var e := Vector2(float(line[1][0]), float(line[1][1]))
						var m := a + (e - a).normalized() * float(o.get("at", 0.0))
						where = [snappedf(m.x, 0.01), _level_y(String(o.get("level", "ground"))), snappedf(m.y, 0.01)]
					narrow.append({"wall": String(w.get("id", "")), "level": String(o.get("level", "ground")), "at": float(o.get("at", 0.0)),
							"width": width, "clear": snappedf(clear, 0.01), "need": need, "where": where})
	# Partitions are under `partitions` or a level's: look wider for the spec's other door lists.
	var swings: Dictionary = {}
	var Checks = load("res://experiments/building_lab/checks.gd")
	if Checks:
		swings = Checks.door_swings(building)
	var blocked := []
	for l: Dictionary in swings.get("leaves", []):
		if not (l.get("met", {}) as Dictionary).is_empty():
			var h: Variant = l.get("hinge")
			blocked.append({"leaf": String(l.get("leaf", "")), "met": str(l.met), "hinge": [snappedf((h as Vector2).x, 0.01), 0.0, snappedf((h as Vector2).y, 0.01)] if h is Vector2 else []})
	return {"count": all, "narrow": narrow, "need_m": need, "swing_failures": blocked,
			"leaves": (swings.get("leaves", []) as Array).size()}


## Each stair's walking ramp walked whole, up and down, by the same body and keys.
func _stairs() -> Array:
	var out := []
	Input.action_press(&"move_forward")
	for ramp: StaticBody3D in building.find_children("Ramp_*", "StaticBody3D", true, false):
		var cs := ramp.get_child(0) as CollisionShape3D
		if cs == null or not cs.shape is BoxShape3D:
			continue
		var box := cs.shape as BoxShape3D
		var lo: Vector3 = ramp.global_transform * Vector3(-box.size.x * 0.5, box.size.y * 0.5, 0)
		var hi: Vector3 = ramp.global_transform * Vector3(box.size.x * 0.5, box.size.y * 0.5, 0)
		if lo.y > hi.y:
			var t := lo
			lo = hi
			hi = t
		var flat := Vector3(hi.x - lo.x, 0, hi.z - lo.z).normalized()
		# (its head can land against a wall, a landing's turn on: the ramp's own top edge is the goal)
		var foot := spot_at(lo - flat * 0.25, 0.5)
		var top := spot_at(hi - flat * 0.1, 0.5)
		var r := {"id": String(ramp.get_meta(&"stair", ramp.name)), "foot": _p(lo), "head": _p(hi), "rise": snappedf(hi.y - lo.y, 0.01)}
		r["foot_reached"] = foot >= 0 and reached.has(foot)
		r["head_reached"] = top >= 0 and reached.has(top)
		r["up"] = _walk_line(lo - flat * 0.25, hi - flat * 0.05)
		r["down"] = _walk_line(hi - flat * 0.1, lo - flat * 0.25)
		out.append(r)
	Input.action_release(&"move_forward")
	return out


## Walk him straight from `a` to `b` (feet), forward key held: {ok, got (m short of b), y}.
func _walk_line(a: Vector3, b: Vector3) -> Dictionary:
	var s := spot_at(a, 0.35)
	var at: Vector3 = spots[s].p if s >= 0 and Vector2(spots[s].p.x - a.x, spots[s].p.z - a.z).length() < 0.4 else a
	_set_down(at, b, false)
	var still := 0
	var prev: Vector3 = player.global_position
	var dist := Vector2(b.x - at.x, b.z - at.z).length()
	for f in int(dist * 60.0 / 1.5) + 240:
		_face(b)
		player._physics_step(DT)
		var p: Vector3 = player.global_position
		if Vector2(b.x - p.x, b.z - p.z).length() < 0.2:
			break
		if p.distance_to(prev) < 0.002:
			still += 1
			if still > 20:
				break
		else:
			still = 0
		prev = p
	var e: Vector3 = player.global_position
	var short := Vector2(b.x - e.x, b.z - e.z).length()
	return {"ok": short < 0.25 and absf(e.y - b.y) < 0.15, "short_m": snappedf(short, 0.01), "end": _p(e)}


## What cuts each patch of standing floor off from the floor he walked: for each cluster of spots he
## could stand on but never reached (at least MIN_CUT m2), the nearest reached spot on its level, and
## every collider his body meets on the straight way between them (his capsule set down along it).
## [{at, m2, room, level, gap_m, names: [...]}], biggest first.
const MIN_CUT := 0.25


func _blockers() -> Array:
	var unreached := {}
	for i in spots.size():
		if not reached.has(i):
			unreached[i] = true
	var out := []
	for c: Array in _clusters(unreached):
		if c.size() * cell * cell < MIN_CUT:
			continue
		var info := _cluster_info(c)
		# The nearest pair across: a spot of the cluster and a reached one on its level.
		var best := INF
		var pa := Vector3.ZERO
		var pb := Vector3.ZERO
		for i: int in c:
			var p: Vector3 = spots[i].p
			for j: int in reached:
				var q: Vector3 = spots[j].p
				if absf(q.y - p.y) > 0.5:
					continue
				var d := Vector2(q.x - p.x, q.z - p.z).length()
				if d < best:
					best = d
					pa = p
					pb = q
		var names := {}
		if best < INF:
			var n := maxi(2, int(best / 0.1))
			for k in range(1, n):
				var at := pb.lerp(pa, float(k) / n)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = stand_shape
				q.collision_mask = mask
				q.exclude = [player.get_rid()]
				q.transform = Transform3D(Basis(), Vector3(at.x, maxf(pa.y, pb.y), at.z) + Vector3(0, lift + stand_shape.height * 0.5 + 0.02, 0))
				for hit: Dictionary in space.intersect_shape(q, 8):
					names[_name_of(hit.collider as Node)] = true
		info["gap_m"] = snappedf(best, 0.01) if best < INF else -1.0
		info["from"] = _p(pb)
		info["names"] = names.keys()
		info["kinds"] = names.keys().map(func(x: String) -> String: return _kind_of(x))
		out.append(info)
	return out


func _name_of(n: Node) -> String:
	var k := n
	while k != null and k != building and k != lab:
		if k is KitProp:
			return "prop:" + String(k.name)
		k = k.get_parent()
	if n is StructureMember:
		var id := String((n as StructureMember).member_id)
		return id.trim_prefix(String(building.structure_id) + "/")
	return String(n.name)


static func _kind_of(n: String) -> String:
	if n.begins_with("prop:"):
		return "prop"
	if n.contains("door"):
		return "door"
	if n.contains("stair") or n.contains("Ramp"):
		return "stair"
	if n.contains("furn") or n.contains("table") or n.contains("chair") or n.contains("bench") or n.contains("bar") or n.contains("counter") or n.contains("bed") or n.contains("cot"):
		return "furniture"
	if n.begins_with("("):
		return "edge"
	return "structure"


## Every spot, compactly, for the sheet: [x, y, z, reached, low, can-return].
func _spot_list(back: Dictionary) -> Array:
	var out := []
	for i in spots.size():
		var p: Vector3 = spots[i].p
		out.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), 1 if reached.has(i) else 0,
				1 if spots[i].low else 0, 1 if back.has(i) else 0, String(spots[i].on)])
	return out


static func _p(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
