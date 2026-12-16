extends TestCase
## The player on the stairs (#1733: Sean kept getting caught on them). He walks every kind of stair
## in the slice's buildings up and down with real movement input, steered as a player steers: straight,
## onto the foot at an angle, through a landing's turn, and off a trap stair's head sideways. Nowhere
## does he stop, and he climbs a flight at a walk, not in hops. The causes, found by walking every
## flight of ten buildings: each tread's nosing stood proud of the walking ramp (a wall underfoot when
## the step-up couldn't lift him), the step-up threw him up every flight in 7.5 cm hops, and a girder
## or a header over a cellar stair stopped a standing man (now he stoops).

const Lab := preload("res://experiments/building_lab/lab.gd")

## A stall: this many frames running under STALL_V (m/s) along the ground.
const STALL_FRAMES := 20
const STALL_V := 0.3

var lab: Node3D
var player: Player


func _build(spec: String) -> void:
	Lab.spec_path = "res://config/buildings/%s.json" % spec
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	player = load("res://scenes/player.tscn").instantiate()
	lab.add_child(player)
	await physics_frames(5)


func after_each() -> void:
	Input.action_release(&"move_forward")
	if lab:
		lab.queue_free()
		lab = null
	await physics_frames(2)


## A stair's walking ramp by its id ("stair/hall"): [foot, head, the way up (level), the way across].
func _stair(id: String) -> Array:
	for ramp: StaticBody3D in lab.building.find_children("Ramp_*", "StaticBody3D", true, false):
		if ramp.get_meta(&"stair") == id:
			var box := (ramp.get_child(0) as CollisionShape3D).shape as BoxShape3D
			var lo := ramp.global_transform * Vector3(-box.size.x * 0.5, 0.025, 0)
			var hi := ramp.global_transform * Vector3(box.size.x * 0.5, 0.025, 0)
			if lo.y > hi.y:
				var t := lo
				lo = hi
				hi = t
			var up := Vector3(hi.x - lo.x, 0, hi.z - lo.z).normalized()
			return [lo, hi, up, up.cross(Vector3.UP)]
	check(false, "%s has its ramp" % id)
	return []


## Walk `path` (points on the floors), steering at each in turn with the forward key held.
## {ok, stall (the longest, in frames), fastest (m/s along the ground), stooped (frames)}.
func _walk(path: Array) -> Dictionary:
	player.global_position = path[0] + Vector3.UP * 0.03
	player.velocity = Vector3.ZERO
	var first: Vector3 = path[1] - path[0]
	player.rotation.y = atan2(-first.x, -first.z)
	await physics_frames(4)
	Input.action_press(&"move_forward")
	var dist := 0.0
	for i in range(1, path.size()):
		dist += (path[i] - path[i - 1]).length()
	var k := 1
	var run := 0
	var r := {"ok": false, "stall": 0, "fastest": 0.0, "stooped": 0}
	var prev := player.global_position
	for f in int(dist * 60.0) + 180:
		var to: Vector3 = path[k] - player.global_position
		to.y = 0.0
		if to.length() < 0.25:
			k += 1
			if k >= path.size():
				r.ok = true
				break
			to = path[k] - player.global_position
			to.y = 0.0
		player.rotation.y = atan2(-to.x, -to.z)
		await get_tree().physics_frame
		var q := player.global_position
		var v := Vector2(q.x - prev.x, q.z - prev.z).length() * 60.0
		prev = q
		if player.stooping:
			r.stooped += 1
		if f < 15:
			continue  # (getting going)
		r.fastest = maxf(r.fastest, v)
		run = run + 1 if v < STALL_V else 0
		r.stall = maxi(r.stall, run)
	Input.action_release(&"move_forward")
	await physics_frames(10)
	return r


func _walked(label: String, path: Array) -> Dictionary:
	var r := await _walk(path)
	check(r.ok and r.stall < STALL_FRAMES, "%s: walked without stopping (got there %s, longest stall %d frames, ended at %s)" % [label, r.ok, r.stall, player.global_position.snappedf(0.01)])
	return r


## Up and down a flight: straight, and onto its foot from either side at an angle (~30 degrees).
func _flight(id: String, angled := true) -> void:
	var s := _stair(id)
	if s.is_empty():
		return
	var lo: Vector3 = s[0]
	var hi: Vector3 = s[1]
	var up: Vector3 = s[2]
	var across: Vector3 = s[3]
	var foot := lo - up * 0.9
	var top := hi + up * 0.9
	var on_lo := lo + up * 0.15
	var on_hi := hi - up * 0.15
	var r := await _walked(id + " up", [foot, on_lo, on_hi, top])
	# At a walk: the step-up hopped him up a flight at 4.5 m/s, a run's pace (#1733).
	check(r.fastest < player.tuning.walk_speed * 1.05, "%s: up at a walk, not in hops (%.2f m/s at most)" % [id, r.fastest])
	await _walked(id + " down", [top, on_hi, on_lo, foot])
	for sgn in ([1.0, -1.0] if angled else []):
		var wide: Vector3 = lo - up * 1.3 + across * (0.7 * sgn)
		await _walked("%s up, on at an angle (%+d)" % [id, int(sgn)], [wide, on_lo, on_hi, top])
		await _walked("%s down, off at an angle (%+d)" % [id, int(sgn)], [top, on_hi, on_lo, wide])


## The ramp clears every tread's nosing: a walker's capsule (which meets the treads too) never
## touches a nosing's lip while he's on the ramp. Rays down through each nosing's front edge.
func test_the_ramp_clears_every_nosing() -> void:
	await _build("saloon_b")
	var space := lab.get_world_3d().direct_space_state
	for id in ["stair/hall", "stair/cellar", "stair/outside"]:
		var s := _stair(id)
		if s.is_empty():
			continue
		var up: Vector3 = s[2]
		var across: Vector3 = s[3]
		var mid: Vector3 = (s[0] + s[1]) * 0.5
		var worst := INF
		var n := 0
		for m: StructureMember in lab.building.find_children("*", "StructureMember", true, false):
			if not String(m.member_id).contains(id + "/tread/"):
				continue
			# The tread's front top edge (its nosing), on the flight's middle line, a hair in.
			var depth := absf(m.size.dot(up.abs()))
			var c := m.global_position
			c += across * (mid - c).dot(across)
			var edge := c - up * (depth * 0.5 - 0.003) + Vector3.UP * m.size.y * 0.5
			var down := PhysicsRayQueryParameters3D.create(edge + Vector3.UP * 0.5, edge + Vector3.DOWN * 0.2, Layers.WALK)
			var hit := space.intersect_ray(down)
			if hit.is_empty():
				continue
			n += 1
			worst = minf(worst, hit.position.y - edge.y)
		check(n >= 3 and worst >= 0.009 and worst < 0.06, "%s: the ramp is over every nosing (%d, by %.3f m at least)" % [id, n, worst])


func test_saloon_bs_stairs_are_walked() -> void:
	await _build("saloon_b")
	await _flight("stair/hall", false)  # (in its narrow hall, walls each side of its foot: no angle onto it)
	await _flight("stair/outside")
	await _flight("stair/back_hall")
	# The cellar's trap stair (15 risers on 8 in treads, 44 degrees): under the girder at its foot
	# he stoops; its head is at the bar's back wall, so he steps off it sideways, as off a trap.
	var s := _stair("stair/cellar")
	if s.is_empty():
		return
	var lo: Vector3 = s[0]
	var hi: Vector3 = s[1]
	var up: Vector3 = s[2]
	var across: Vector3 = s[3]
	var foot := lo - up * 0.9
	var near_top := hi - up * 0.3
	var off := hi - up * 0.3 - across * 0.95
	var r := await _walked("stair/cellar up and off its head sideways", [foot, lo + up * 0.15, near_top, off])
	check(r.stooped > 0, "he stooped under the girder over the cellar stair's foot (%d frames)" % r.stooped)
	await _walked("stair/cellar down from beside its head", [off, near_top, lo + up * 0.15, foot])


## The imperial stair: up the centre flight to the half landing, a U-turn, and up a return to the
## gallery; back down the other return and the centre flight. And the bulkhead to the cellar.
func test_the_hotels_stair_through_its_landing_turn() -> void:
	await _build("hotel")
	var g := _stair("stair/grand")
	var e := _stair("stair/grand_e")
	var w := _stair("stair/grand_w")
	if g.is_empty() or e.is_empty() or w.is_empty():
		return
	var g_foot: Vector3 = g[0] - g[2] * 0.9
	var g_on: Vector3 = g[0] + g[2] * 0.15
	var g_top: Vector3 = g[1] - g[2] * 0.15
	var landing: Vector3 = g[1] + g[2] * 0.5
	await _walked("the grand stair up, the landing's turn, the east return up", [g_foot, g_on, g_top, landing,
			e[0] - e[2] * 0.45, e[0] + e[2] * 0.15, e[1] - e[2] * 0.15, e[1] + e[2] * 0.6])
	await _walked("the west return down, the landing's turn, the grand stair down", [w[1] + w[2] * 0.6, w[1] - w[2] * 0.15,
			w[0] + w[2] * 0.15, w[0] - w[2] * 0.45, landing, g_top, g_on, g_foot])
	await _flight("bulkhead/stair")


## A man ducks a low beam: under a beam 1.6 m up he stoops, and once past it he stands again. A wall
## doesn't make him stoop.
func test_he_stoops_under_a_low_beam_not_at_a_wall() -> void:
	lab = Node3D.new()
	add_child(lab)
	for spec: Array in [[Vector3(0, -0.5, 0), Vector3(40, 1, 40)], [Vector3(0, 1.7, -4), Vector3(4, 0.2, 0.2)],
			[Vector3(6, 1.5, -4), Vector3(4, 3.0, 0.2)]]:
		var b := StaticBody3D.new()
		b.collision_layer = Layers.WORLD
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = spec[1]
		cs.shape = bx
		b.add_child(cs)
		b.position = spec[0]
		lab.add_child(b)
	player = load("res://scenes/player.tscn").instantiate()
	lab.add_child(player)
	await physics_frames(5)
	var r := await _walk([Vector3(0, 0, 0), Vector3(0, 0, -8)])
	check(r.ok and r.stooped > 0, "he stooped under the beam and went on (got there %s, stooped %d frames)" % [r.ok, r.stooped])
	check(not player.stooping and not player.is_crouching, "past it he stands again")
	var w := await _walk([Vector3(6, 0, 0), Vector3(6, 0, -8)])
	check(not w.ok and w.stooped == 0, "a wall stops him and he doesn't stoop at it (stooped %d frames)" % w.stooped)


## He stands still on a flight's middle, no key held, and doesn't slide (Sean on the church's: "slides
## back down even when jumping onto them").
func _stands_on(id: String) -> void:
	var s := _stair(id)
	if s.is_empty():
		return
	var mid: Vector3 = (s[0] + s[1]) * 0.5
	player.global_position = mid + Vector3.UP * 0.1
	player.velocity = Vector3.ZERO
	await physics_frames(20)
	var at := player.global_position
	await physics_frames(60)
	var drift := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
	check(drift < 0.03, "%s: he stands still on it (slid %.3f m in a second)" % [id, drift])


## The building's doors hung and opened, as the room walker opens them (tools/walk_rooms.gd).
func _doors_open() -> void:
	var ds = load("res://src/structures/doors.gd").new()
	ds.name = "Doors"
	lab.add_child(ds)
	ds.add_buildings({lab.building.name: lab.building})
	var deg := float((ds.cfg.get("swing", {}) as Dictionary).get("open_deg", 88.0))
	for d in ds.leaves:
		d.lock = &"latch"
		ds.put(d, maxf(deg, d.open_to) if d.open_to > 100.0 else deg)
	await physics_frames(3)


## The stairs the buildings boxed in (#1752): each one walked on and off its foot and its head the way
## a player comes to it. The church's front steps (three 12 1/2 in risers were a 48 degree slope: Sean
## slid back down them; five now), up and in through the tower's door to the nave, and back out.
func test_the_churchs_front_steps_and_in_through_its_door() -> void:
	await _build("church")
	await _doors_open()
	await _stands_on("stair/front")
	await _flight("stair/front")
	var s := _stair("stair/front")
	if s.is_empty():
		return
	var up: Vector3 = s[2]
	var foot: Vector3 = s[0] - up * 1.2
	var on_lo: Vector3 = s[0] + up * 0.15
	var on_hi: Vector3 = s[1] - up * 0.15
	# Through the tower's door (the head of the steps), across the porch and into the nave behind it.
	var porch: Vector3 = s[1] + up * 1.5
	var nave: Vector3 = Vector3(porch.x, porch.y, 2.0)
	await _walked("the church: up its steps, in through the tower to the nave", [foot, on_lo, on_hi, porch, nave])
	check(player.global_position.y > 0.9, "he's on the nave's floor (y %.2f)" % player.global_position.y)
	await _walked("the church: out of the nave and down its steps", [nave, porch, on_hi, on_lo, foot])
	check(player.global_position.y < 0.1, "he's back on the ground (y %.2f)" % player.global_position.y)


## Saloon B's stage steps: four risers now (three of 10 in on 9 in treads he stopped at), between the
## bar's end and the girder's post: straight on, and from the room's side past the post (the bar's end
## is on the other side).
func test_saloon_bs_stage_steps() -> void:
	await _build("saloon_b")
	await _stands_on("stair/stage")
	await _flight("stair/stage", false)
	var s := _stair("stair/stage")
	if s.is_empty():
		return
	var up: Vector3 = s[2]
	var wide: Vector3 = s[0] - up * 1.3 + Vector3.RIGHT * 0.7
	await _walked("stair/stage up, on at an angle from the room", [wide, s[0] + up * 0.15, s[1] - up * 0.15, s[1] + up * 0.9])
	await _walked("stair/stage down, off at an angle into the room", [s[1] + up * 0.9, s[1] - up * 0.15, s[0] + up * 0.15, wide])


## The hotel's back stair: its foot 1.3 m from the stair hall's front wall now (0.18 m before). Its
## foot is beside the hall's west wall, so he comes onto it straight or from the hall's east side.
func test_the_hotels_back_stair() -> void:
	await _build("hotel")
	var s := _stair("stair/back")
	if s.is_empty():
		return
	var up: Vector3 = s[2]
	var across: Vector3 = s[3]
	var foot: Vector3 = s[0] - up * 0.6  # (0.3 m off the hall's front wall)
	var east: Vector3 = s[0] - up * 0.5 + Vector3.RIGHT * 1.2  # (into the hall, toward the bar's door)
	var on_lo: Vector3 = s[0] + up * 0.15
	var on_hi: Vector3 = s[1] - up * 0.15
	var r := await _walked("stair/back up from straight in front of its foot", [foot, on_lo, on_hi, s[1] - up * 0.05])
	check(r.fastest < player.tuning.walk_speed * 1.05, "stair/back: up at a walk (%.2f m/s at most)" % r.fastest)
	await _walked("stair/back down and off its foot, straight on", [on_hi, on_lo, foot])
	await _walked("stair/back: on its foot from the hall's side, up", [east, s[0] - up * 0.3, on_lo, on_hi])
	await _walked("stair/back: down and off its foot to the hall's side", [on_hi, on_lo, s[0] - up * 0.3, east])


## The Silver Spike's outside stair, moved to the back gable (Sean's A on #1988): up from the yard's
## corner, onto the landing and in at the dance floor's door; and back down.
func test_the_silver_spikes_stair_to_the_dance_floor() -> void:
	await _build("railroad_saloon")
	await _doors_open()
	await _flight("stair/outside")
	var s := _stair("stair/outside")
	if s.is_empty():
		return
	var up: Vector3 = s[2]
	var foot: Vector3 = s[0] - up * 1.2
	var on_lo: Vector3 = s[0] + up * 0.15
	var on_hi: Vector3 = s[1] - up * 0.15
	var landing := Vector3(5.75, s[1].y, s[1].z)  # (before the door: 5.3-6.1 in the back gable)
	var door := Vector3(5.7, s[1].y, 9.35)
	var floor_ := Vector3(5.7, s[1].y, 7.8)
	await _walked("the Silver Spike: up the stair, the landing, in at the door", [foot, on_lo, on_hi, landing, door, floor_])
	check(player.global_position.y > 3.1, "he's on the dance floor (y %.2f)" % player.global_position.y)
	await _walked("the Silver Spike: out at the door and down the stair", [floor_, door, landing, on_hi, on_lo, foot])
	check(player.global_position.y < 0.1, "he's back on the ground (y %.2f)" % player.global_position.y)


## The farmhouse's loft stair (the defence's loft window is up it, src/missions/farmhouse.gd): up its
## middle, clear of the back gable truss's tie, and off its head into the loft.
func test_the_farmhouses_loft_stair() -> void:
	await _build("farmhouse")
	var s := _stair("stair/loft")
	if s.is_empty():
		return
	var up: Vector3 = s[2]
	# Its foot is by the bedroom's wall: he comes to it from the front room, past its newel.
	var room := Vector3(5.05, s[0].y, 3.0)
	var foot: Vector3 = s[0] - up * 0.3
	var on_lo: Vector3 = s[0] + up * 0.15
	var on_hi: Vector3 = s[1] - up * 0.15
	var head: Vector3 = s[1] + up * 0.6
	var loft := Vector3(1.2, s[1].y, 3.0)  # (the mission's farm_loft)
	var r := await _walked("the farmhouse: up the loft stair and into the loft", [room, foot, on_lo, on_hi, head, loft])
	check(r.fastest < player.tuning.walk_speed * 1.05, "stair/loft: up at a walk (%.2f m/s at most)" % r.fastest)
	check(player.global_position.y > 3.0, "he's in the loft (y %.2f)" % player.global_position.y)
	await _walked("the farmhouse: out of the loft and down its stair", [loft, head, on_hi, on_lo, foot, room])
	check(player.global_position.y < 0.7, "he's back in the front room (y %.2f)" % player.global_position.y)
