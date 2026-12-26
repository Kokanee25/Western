extends TestCase
## The undertaker's (#1141, #1174: the building lab's fifth building): built from its spec
## (config/buildings/undertaker.json) it is destructible through and through, stands (the loft on two
## summer beams, the floor on girders carried in the cellar by its posts and walls), is built right,
## fits a man at every door and use point, every room has its people's places and a lamp, the cellar
## is rooms of members, and a man walks down the workroom's stair into the cellar, through it and up
## the bulkhead into the yard, and up the side door's ramp. It writes every member to
## build/undertaker_members.json for the X-ray sheet (tools/buildings/xray.py).

const Lab := preload("res://experiments/building_lab/lab.gd")
const Checks := preload("res://experiments/building_lab/checks.gd")
const SPEC := "res://config/buildings/undertaker.json"

var lab: Node3D


func before_each() -> void:
	Lab.spec_path = SPEC
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)


func after_each() -> void:
	lab.queue_free()
	await physics_frames(2)


func test_the_undertakers_is_built_and_destructible() -> void:
	var b: Structure = lab.building
	var r := Checks.destructible(b, b)
	for k: StringName in r.allowed:
		print("  allowed: %d x %s" % [r.allowed[k], k])
	print("  %d members; not things: %d" % [r.members, r.not_things])
	check((r.bad as Array).is_empty(), "nothing but members and fittings: %s" % [(r.bad as Array).slice(0, 8)])
	for k: StringName in r.allowed:
		check(Checks.EXCEPTIONS.has(k), "%s is a listed exception" % k)
	check(int(r.members) > 2000, "the building is members (%d)" % r.members)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var n := Checks.export_members(b, ProjectSettings.globalize_path("res://build/undertaker_members.json"))
	print("  exported %d members to build/undertaker_members.json" % n)


func test_the_undertakers_stands() -> void:
	var r := Checks.stands(lab.building)
	print("  dead load: %s; with a crowd: %s" % [r.dead, r.crowd])
	check(int(r.dead.falling) == 0, "every member has a load path (%d don't): %s" % [r.dead.falling, r.dead.get("falling_first", [])])
	check(int(r.dead.over) == 0, "none over its limit under its own weight: %s" % [r.dead.worst])
	check(int(r.crowd.over) == 0, "nor with a crowd on its floors: %s" % [r.crowd.worst])
	# RECIPE (saloon B): the game's own settle on the built building finds nothing to drop.
	var settled: Variant = lab.building.settle()
	check(settled == null or (settled is Array and (settled as Array).is_empty()) or (settled is Dictionary and (settled as Dictionary).is_empty()),
			"the game's settle drops nothing: %s" % [settled])


func test_the_undertakers_is_built_right() -> void:
	var r := Checks.built_right(lab.building, lab.spec)
	print("  %d openings, %d framed" % [r.openings, r.framed])
	for f: String in (r.failures as Array).slice(0, 30):
		print("    ", f)
	check(r.ok, "nothing across an opening, every opening framed and glazed (%d failures)" % (r.failures as Array).size())


func test_people_fit_the_undertakers_and_its_rooms_are_used() -> void:
	var b: Structure = lab.building
	var fit := Checks.people_fit(b, lab.spec)
	print("  %d doors, %d stairs, %d use points" % [fit.doors, fit.stairs, fit.use_points])
	for f: String in (fit.failures as Array).slice(0, 20):
		print("    ", f)
	check(fit.ok, "doors, stairs and use points clear a man (%d failures)" % (fit.failures as Array).size())
	var used := Checks.used(b, lab.spec)
	check(used.ok, "every room has its people's places: %s" % [used.failures])


func test_what_the_undertakers_costs_to_draw() -> void:
	var r := Checks.draw_calls(lab)
	print("  draws: %s" % [r])
	var bodies := 0
	for m: StructureMember in lab.building.get_members():
		bodies += 1
	print("  members (each a body until batched at rest): %d" % bodies)
	check(true, "counted")


## The cellar is members (#1141): its stone walls and flags and its posts, one open room since #1857 (Sean's plan
## B: a body carried round its table), and a lamp each room on its level (#824), as every room upstairs has.
func test_the_cellar_is_rooms_and_every_room_is_lit() -> void:
	var b = lab.building
	var spec: Dictionary = lab.spec
	var sid := String(b.structure_id) + "/"
	var counts := {"flag": 0, "post": 0, "plank wall": 0}
	for m: StructureMember in b.get_members():
		var id := String(m.member_id).trim_prefix(sid)
		if id.begins_with("cellar/flag/"):
			counts.flag += 1
		elif id.begins_with("cellar/post/"):
			counts.post += 1
		elif id.begins_with("cel_"):
			counts["plank wall"] += 1
	print("  cellar: %s" % [counts])
	check(int(counts.flag) > 10, "the cellar's flags (%d)" % counts.flag)
	check(int(counts.post) >= 2, "the cellar's posts, one under each girder abreast of the table (%d; #1897)" % counts.post)
	check(int(counts["plank wall"]) == 0, "one open room: no plank walls (%d)" % counts["plank wall"])
	var lit := {}
	for lamp: OilLamp in b.lamps:
		var at: Vector3 = b.to_local(lamp.global_position)
		for r: Dictionary in spec.rooms:
			var rc: Array = r.rect
			var lv: Dictionary = spec.levels[r.level]
			var y := float(lv.get("top", lv.get("floor", 0.0)))
			if at.x > float(rc[0]) - 0.2 and at.x < float(rc[2]) + 0.2 and at.z > float(rc[1]) - 0.2 and at.z < float(rc[3]) + 0.2 \
					and at.y > y and at.y < y + 2.4:
				lit[r.id] = true
	for r: Dictionary in spec.rooms:
		if r.id != "loft":
			check(lit.has(r.id), "the %s has a lamp" % r.id)
	var probe := b.get_node(^"InteriorAmbient") as ReflectionProbe
	# (whole from the wall lines in: #2163, so a plank door hung to open outward, its planks' inside face 2 mm inside
	# the line when it's shut, is in it; the siding outside the line is not)
	var in_by := maxf(b.width - probe.size.x, b.depth - probe.size.z) * 0.5 + probe.blend_distance
	check(in_by <= 0.0001 and probe.blend_distance <= 0.0051, "the fill is whole from the wall lines in (%s, whole %.4f m in)" % [probe.size, in_by])
	# (#2176, art's: the floor by day took the sky's ambient, lit in a shuttered room) The house's fill is whole on
	# the ground floor's top and the cellar's on the boards' underside: each box's face a blend's depth past them.
	# (#2163) The two overlap by their blends inside the boards and no more: face to face, the boards' sides between
	# them took the sky's light (a pale dash in every gap of the floor); and the cellar's box is the whole underfloor
	# (the showroom has no cellar under it), its zone for RoomLight the cellar alone.
	var cellar := b.get_node(^"CellarAmbient") as ReflectionProbe
	var top := float(spec.levels.ground.top)
	var under := top - float(spec.frame.floor_board.thick)
	var house_lo := probe.position.y - probe.size.y * 0.5
	var cellar_hi := cellar.position.y + cellar.size.y * 0.5
	check(top - house_lo >= probe.blend_distance - 0.0002 and house_lo > under,
			"the house's fill whole on the floor's top (its box %.4f m under it, blend %.4f; the boards %.3f)" % [top - house_lo, probe.blend_distance, top - under])
	check(cellar_hi - under >= cellar.blend_distance - 0.0002 and cellar_hi < top,
			"the cellar's whole on the boards' underside (%.4f m over it, blend %.4f), under the floor's top" % [cellar_hi - under, cellar.blend_distance])
	check(cellar_hi >= house_lo and cellar_hi - house_lo <= probe.blend_distance + cellar.blend_distance + 0.0002,
			"the two overlap by their blends, no more (%.4f m)" % (cellar_hi - house_lo))
	check(cellar.size.x >= probe.size.x - 0.001 and cellar.size.z >= probe.size.z - 0.001, "the cellar's fill under the whole floor (%s for %s)" % [cellar.size, probe.size])
	var own: AABB = cellar.get_meta(&"fill_box", AABB())
	var crect: Array = spec.cellar.rect
	check(absf(own.size.z - (float(crect[3]) - float(crect[1]))) < 0.001 and own.size.z < cellar.size.z - 1.0, "its zone is the cellar alone (%s)" % own)


## The bulkhead (Bulkhead, the part): the passage through the foundation under its lintel is open,
## its two doors stand open on the cheeks, its steps run from the yard to the cellar's flags.
func test_the_bulkhead_is_open_and_its_steps_go_down() -> void:
	var b = lab.building
	var spec: Dictionary = lab.spec
	var sid := String(b.structure_id) + "/"
	var bk: Dictionary = spec.bulkhead
	check(b.get_member(StringName(sid + "foundation/west_lintel")) != null, "a lintel over the passage")
	var doors := 0
	for m: StructureMember in b.get_members():
		if String(m.member_id).begins_with(sid + "bulkhead/door_"):
			doors += 1
			check(m.global_basis.x.normalized().y > 0.9 or m.global_basis.y.normalized().y < 0.3, "%s stands open" % m.member_id)
	check(doors == 2, "a pair of doors (%d)" % doors)
	# Nothing in the passage: a man's box through the foundation.
	var space: PhysicsDirectSpaceState3D = b.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.85, (float(bk.z[1]) - float(bk.z[0])) - 0.3)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(Basis(), b.to_global(Vector3(0.2, float(spec.levels.cellar.top) + 0.95, (float(bk.z[0]) + float(bk.z[1])) * 0.5)))
	q.collision_mask = Layers.WORLD
	var in_way := []
	for hit in space.intersect_shape(q, 8):
		var m := hit.collider as StructureMember
		if m:
			in_way.append(String(m.member_id).trim_prefix(sid))
	check(in_way.is_empty(), "the passage through the foundation is clear: %s" % [in_way])


## A man walks (Waypoints' own test of a step: no step up he can't take, room for his body) from the
## workroom through the body room's door, down the stair along the alley wall into the cellar, all round the
## embalming table (#1857, plan B: one room), through the passage and up the bulkhead into the yard, round to
## the side door's ramp and up it into the workroom again (Sean, #1141: the cellar walkable).
func test_a_man_walks_down_into_the_cellar_and_up_the_bulkhead() -> void:
	var b = lab.building
	var spec: Dictionary = lab.spec
	var space: PhysicsDirectSpaceState3D = b.get_world_3d().direct_space_state
	var g := float(spec.levels.ground.top)
	var c := float(spec.levels.cellar.top)
	var bk: Dictionary = spec.bulkhead
	var bz := (float(bk.z[0]) + float(bk.z[1])) * 0.5
	var yard := float(bk.grade)
	var ramp_z := float(spec.side_ramp.at)
	# [x, the floor he's on (a guess the foot is found from), z]
	var route: Array = [Vector3(5.0, g, 10.0), Vector3(5.0, g, 7.1), Vector3(6.9, g, 7.1), Vector3(8.8, g, 7.1), Vector3(11.34, g, 7.3), Vector3(11.34, g, 7.9),
			Vector3(11.34, c, 11.2), Vector3(9.4, c, 11.2), Vector3(9.4, c, 13.3), Vector3(2.4, c, 13.3), Vector3(2.4, c, 9.7), Vector3(9.4, c, 9.7), Vector3(2.4, c, 9.7),
			Vector3(2.4, c, bz), Vector3(1.2, c, bz), Vector3(0.2, c, bz), Vector3(-0.5, c, bz), Vector3(-float(bk.out) - 0.6, yard, bz),
			Vector3(-float(bk.out) - 0.6, yard, 11.5), Vector3(-float(spec.side_ramp.run) - 1.0, yard + 0.05, ramp_z), Vector3(0.8, g, ramp_z)]
	var names := ["workroom", "the workroom's front", "the body room's door", "the body room", "by the alley wall", "the stair's head",
			"the stair's foot", "past the pump", "behind the table", "the cooling board", "the ice bin", "before the table", "the ice bin",
			"the bulkhead's line", "the passage", "the foundation", "the bulkhead's foot", "the yard", "clear of the shed's corner",
			"the ramp's foot", "workroom"]
	var feet := func(p: Vector3) -> Vector3:
		var at: Vector3 = b.to_global(p)
		var y := Waypoints._foot_height(space, at, at.y + 0.9, at.y - 0.6, [])
		return Vector3(at.x, y, at.z)
	var bad := []
	for i in route.size() - 1:
		var a: Vector3 = route[i]
		var e: Vector3 = route[i + 1]
		var n := maxi(1, ceili(Vector2(a.x, a.z).distance_to(Vector2(e.x, e.z)) / 0.2))
		var prev: Vector3 = feet.call(a)
		for k in range(1, n + 1):
			var here: Vector3 = feet.call(a.lerp(e, float(k) / n))
			if prev.y == -INF or here.y == -INF or not Waypoints._walkable(space, prev, here, []):
				bad.append("%s -> %s at %d/%d (%s to %s)" % [names[i], names[i + 1], k, n, b.to_local(prev).snappedf(0.01), b.to_local(here).snappedf(0.01)])
				break
			prev = here
	var down: Vector3 = b.to_local(feet.call(route[7]))
	check(absf(down.y - c) < 0.05, "down in the cellar on its flags (%.2f)" % down.y)
	check(bad.is_empty(), "walked every stretch: %s" % [bad])


## Sean's room in the embalming cellar (#1897), measured as built (the members and the props): a body on its board
## between two men comes from the hearse down the bulkhead's steps (its slide), through the passage and along the way
## in to abreast of the embalming table in a way 0.9 m wide (0.15 m each side of the 0.6 m board and the men), 1.8 m
## high over its treads and flags; 0.6 m stands clear along both the table's long sides (one side to work at, the
## other the way in); a coffin goes from beside the table to under the trap in a way 0.8 m wide. Fails if any of them
## shrinks (experiments/building_lab/undertaker/replan/walkthrough.py rehearses the same moments in plan).
func test_a_body_is_carried_in_by_the_bulkhead_and_the_table_has_room() -> void:
	var b = lab.building
	var spec: Dictionary = lab.spec
	var space: PhysicsDirectSpaceState3D = b.get_world_3d().direct_space_state
	var c := float(spec.levels.cellar.top)
	var bk: Dictionary = spec.bulkhead
	var bz := (float(bk.z[0]) + float(bk.z[1])) * 0.5
	var table: Dictionary = {}
	for e: Dictionary in spec.dressing.batches.U1:
		if e.id == "embalming_table":
			table = e
	var tx := float(table.at[0])
	var tz := float(table.at[2])
	var trap: Array = []
	for o: Dictionary in spec.floors[0].openings:
		if o.id == "trap":
			trap = o.rect
	var trap_x := (float(trap[0]) + float(trap[2])) * 0.5
	# What a box in the building's axes (centre and size in its space; its bottom `lift` over the treads or flags
	# found under its middle) touches: the world and loose things, not the walkers' ramps.
	var touches := func(at: Vector3, size: Vector3, lift: float) -> Array:
		var g: Vector3 = b.to_global(Vector3(at.x, at.y + 1.0, at.z))
		var foot := Waypoints._foot_height(space, g, g.y + 0.2, g.y - 3.0, [])
		var floor_y: float = b.to_local(Vector3(g.x, foot, g.z)).y if foot != -INF else at.y
		var box := BoxShape3D.new()
		box.size = size
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.collision_mask = Layers.WORLD | Layers.DEBRIS
		q.transform = Transform3D(b.global_transform.basis, b.to_global(Vector3(at.x, floor_y + lift + size.y * 0.5, at.z)))
		var out := []
		for h: Dictionary in space.intersect_shape(q, 8):
			var n: Node = h.collider
			out.append(String(n.name) if not n is StructureMember else String((n as StructureMember).member_id))
		return out
	# A way: slices 0.25 m long along its line, `wide` across, 1.8 m high from 0.1 m over its floor.
	var way := func(name: String, pts: Array, wide: float, ignore: Array) -> Array:
		var bad := []
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var e: Vector3 = pts[i + 1]
			var along := Vector2(e.x - a.x, e.z - a.z)
			var n := maxi(1, ceili(along.length() / 0.25))
			for k in n + 1:
				var p := a.lerp(e, float(k) / n)
				var size := Vector3(0.25, 1.7, wide) if absf(along.x) > absf(along.y) else Vector3(wide, 1.7, 0.25)
				for hit: String in touches.call(p, size, 0.1):
					if not ignore.any(func(s: String) -> bool: return hit.contains(s)):
						bad.append("%s at %s: %s" % [name, p.snappedf(0.01), hit])
		return bad
	var bad := []
	var out := float(bk.out)
	# The body: from the areaway's top, down its steps and the passage, along the way in to the table's far end.
	bad += way.call("the body's way", [Vector3(-out + 0.2, c, bz), Vector3(tx + 1.55, c, bz)], 0.9, ["bulkhead/stair/"])
	# Room to work: 0.6 m clear along both long sides of the table, its length (the table and its pail beneath it apart).
	var half := 0.88
	for side: float in [-1.0, 1.0]:
		for k in 8:
			var x := tx - half + (2.0 * half) * (float(k) + 0.5) / 8.0
			for hit: String in touches.call(Vector3(x, c, tz + side * (0.27 + 0.31)), Vector3(2.0 * half / 8.0, 1.7, 0.6), 0.1):
				if not hit.contains("embalming_table") and not hit.contains("pail"):
					bad.append("the table's %s side at x %.2f: %s" % ["south" if side < 0.0 else "north", x, hit])
	# A coffin: from beside the table along the way in and round to under the trap.
	bad += way.call("the coffin's way", [Vector3(tx, c, bz), Vector3(trap_x, c, bz), Vector3(trap_x, c, (float(trap[1]) + float(trap[3])) * 0.5)], 0.8, [])
	check(bad.is_empty(), "the body's way 0.9 m wide, the table's sides 0.6 m clear, the coffin's way 0.8 m: %s" % [bad.slice(0, 8)])


## #1897 (Sean: "no props floating or through walls"): every prop the spec dresses the building with stays where it is
## put: the standing ones footed (none loose, none dropped, none of their members fallen), the hung ones on their nails or
## hook (the jib over the trap, the cellar's pipe and vent, the lantern over the table), none moved more than 3 cm once the
## building has settled (but a set-down of up to 6 cm onto what's under it, or up out of it). It caught the window's coffins tilted up
## (they went over) and coffins over coffins on the racks (they sank through the bearers onto the lids below).
func test_every_dressed_prop_stays_where_it_is_put() -> void:
	var b: Structure = lab.building
	var at := {}
	for batch: String in b.dressed:
		for id: String in b.dressed[batch]:
			var n: Node3D = b.dressed[batch][id]
			if is_instance_valid(n):
				at[batch + "/" + id] = [n, n.global_position]
	check(at.size() > 90, "the building is dressed (%d props)" % at.size())
	await physics_frames(KitProp.SETTLE_FRAMES * 3 + 60)
	var bad: Array = []
	for k: String in at:
		var n: Node3D = at[k][0]
		if not is_instance_valid(n):
			bad.append("%s gone" % k)
			continue
		# (set down onto what's under it, or up out of it, a few cm, as the game puts any prop down: the hearse on the yard's dirt)
		var d: Vector3 = n.global_position - at[k][1]
		if Vector2(d.x, d.z).length() > 0.03 or absf(d.y) > 0.06:
			bad.append("%s moved %s" % [k, d])
		if n is KitProp and (n as KitProp).loose:
			bad.append("%s loose" % k)
		if n is KitProp:
			for m: StructureMember in (n as KitProp).get_members():
				if m.broken:
					bad.append("%s: %s fell" % [k, m.member_id])
	check(bad.is_empty(), "every dressed prop stays put: %s" % [bad.slice(0, 12)])


## The yard (#1171): the hearse shed stands at its back with its stall, its doors open; the wagon
## gate in the front fence; the side fence on the rising ground.
func test_the_yard_has_its_hearse_shed_and_gate() -> void:
	var b = lab.building
	var sid := String(b.structure_id) + "/"
	var shed := 0
	var stall := 0
	for m: StructureMember in b.get_members():
		var id := String(m.member_id).trim_prefix(sid)
		if id.begins_with("hearse_shed/"):
			shed += 1
			if id.contains("stall"):
				stall += 1
	check(shed > 80, "the hearse shed is members (%d)" % shed)
	check(stall >= 4, "its stall (%d)" % stall)
	check(b.get_member(StringName(sid + "fence/gate_0")) != null, "the wagon gate")


## The cellar's old blood by the building's past (#1187, PastStains): laid from the spec's `past` through
## Blood (dried splats) and FloorMarks (stains soaked in) round the table, its pail, the cooling board,
## down the stair and the carrying path, on the back wall behind the table and in the cooler's melt;
## dark and dry, the same every build, scrubbed off by a mop or a rag, and kept from Blood's cap.
func test_the_cellar_is_stained_by_its_years_of_embalming() -> void:
	var b = lab.building
	var ps := b.get_node_or_null(^"PastStains") as PastStains
	check(ps != null, "the building lays its past")
	if ps == null:
		return
	for i in 10:
		if ps.done:
			break
		await physics_frames(1)
	print("  laid: %s" % [ps.laid])
	check(ps.done, "laid once the building stood in the world")
	check((ps.laid.unplaced as Array).is_empty(), "every stain found its place (%s)" % [ps.laid.unplaced])
	var splats: Array[Decal] = []
	for d in ps.find_children("*", "Decal", false, false).filter(func(x: Node) -> bool: return x.has_meta(&"past")):
		splats.append(d as Decal)
	check(splats.size() >= 30 and splats.size() <= Blood.MAX_SPLATS * 2 / 5, "dried splats, two fifths of Blood's cap at most (%d of %d)" % [splats.size(), Blood.MAX_SPLATS])
	check(int(ps.laid.cells) >= 60, "stains soaked into the flags (%d cells)" % ps.laid.cells)
	check(int(ps.laid.soot) == 1, "soot over the embalming room's smoky lamp")
	# Old: dark and dry (Blood's own drying, years of it), nothing wet to pick up.
	var dark := true
	for d in splats:
		dark = dark and float(d.get_meta(&"age_h", 0.0)) >= PastStains.OLD_HOURS and d.modulate.r < 0.5 and d.has_meta(&"past")
	check(dark, "every splat dried dark")
	var table := (b.dressed.U1 as Dictionary).embalming_table as Node3D
	var pail := (b.dressed.U1 as Dictionary).pail as Node3D
	var flags := float(lab.spec.levels.cellar.top)
	var drain: Vector3 = b.to_global(b.to_local(table.global_position) * Vector3(1, 0, 1) + Vector3(0.75, flags, 0))  # (#1721: the table across the room, its drain west)
	check(Blood.wet_near(drain, 1.0) == 0.0, "none of it wet")
	# Where the work was.
	var where := {"table": 0, "top": 0, "stair": 0, "wall": 0, "board": 0, "path": 0, "ice": 0}
	var board: Vector3 = b.to_local(((b.dressed.U1 as Dictionary).cooling_board as Node3D).global_position)
	var t: Vector3 = b.to_local(table.global_position)
	for d in splats:
		var p: Vector3 = b.to_local(d.global_position)
		var up := d.global_basis.y.normalized().dot(Vector3.UP)
		if up < 0.5:
			where.wall += 1
		elif p.y > flags + 0.1 and p.y < float(lab.spec.levels.ground.top) and p.x > 10.8 and p.z > 8.0 and p.z < 10.9:
			where.stair += 1
		elif p.y > flags + 0.6 and Vector2(p.x - t.x, p.z - t.z).length() < 1.0:
			where.top += 1
		elif Vector2(p.x - t.x, p.z - t.z).length() < 1.4:
			where.table += 1
		elif Vector2(p.x - board.x, p.z - board.z).length() < 1.2:
			where.board += 1
		elif p.x < 3.25 and p.z > 11.1:
			where.ice += 1
		else:
			where.path += 1
	print("  splats by place: %s" % [where])
	for k: String in where:
		check(int(where[k]) >= (1 if k in ["ice", "top"] else 3), "old blood at the %s (%d)" % [k, where[k]])
	var fm := FloorMarks.find(get_tree())
	check(fm != null, "the floor's marks are the world's")
	var at_pail := pail.global_position
	at_pail.y = b.to_global(Vector3(0, flags, 0)).y
	var stain0 := float(fm.mess(at_pail, 0.35).stain)
	check(stain0 > 20.0, "the flags round the pail soaked dark (%.0f ml)" % stain0)
	var melt: Vector3 = b.to_global(Vector3(1.5, flags, 12.7))
	check(float(fm.mess(melt, 0.3).stain) > 0.5, "the cooler's melt run across the flags")
	# The same every build.
	var sig := func(n: Node) -> Array:
		var out := []
		for d in n.find_children("*", "Decal", false, false).filter(func(x: Node) -> bool: return x.has_meta(&"past")):
			out.append([(b.to_local((d as Decal).global_position) * 100.0).round(), roundf(float((d as Decal).get_meta(&"ml")) * 100.0)])
		return out
	var first: Array = sig.call(ps)
	var cells := fm.cells.size()
	b.rebuild()
	await physics_frames(3)
	var again := b.get_node_or_null(^"PastStains") as PastStains
	check(again != null and again != ps and again.done, "a rebuild lays it again")
	if again:
		check(sig.call(again) == first, "the same splats every build (%d)" % first.size())
	check(fm.cells.size() == cells, "the floor's stains laid once a world, not again by a rebuild")
	# Scrubbed: a rag over the drips, a mop with a stain share over the pail's stains.
	table = (b.dressed.U1 as Dictionary).embalming_table as Node3D
	var side: Vector3 = b.to_global(b.to_local(table.global_position) * Vector3(1, 0, 1) + Vector3(0.1, flags, -0.42))
	var before := Blood.amount_near(side, 0.8)
	var got := 0.0
	for i in 6:
		got += float(fm.take(side, 0.8, 1.0).blood)
	check(before > 0.0 and got > 0.0 and Blood.amount_near(side, 0.8) < before * 0.5, "a rag lifts the dried drips (%.1f of %.1f ml)" % [got, before])
	var s1 := float(fm.mess(at_pail, 0.35).stain)
	fm.take(at_pail, 0.35, 1.0, 0.5)
	check(float(fm.mess(at_pail, 0.35).stain) < s1 * 0.6, "scrubbing lifts the soaked stain")
	# Kept from Blood's cap: a gunfight's worth of new blood elsewhere culls the new, not the old.
	var kept := 0
	for d in again.find_children("*", "Decal", false, false).filter(func(x: Node) -> bool: return x.has_meta(&"past")):
		kept += 1
	for i in Blood.MAX_SPLATS + 20:
		Blood.splat(lab, Vector3(60.0 + (i % 20) * 0.3, 0.0, 60.0 + (i / 20) * 0.3), Vector3.UP, 2.0)
	await physics_frames(1)
	var left := 0
	for d in again.find_children("*", "Decal", false, false).filter(func(x: Node) -> bool: return x.has_meta(&"past")):
		if not (d as Node).is_queued_for_deletion():
			left += 1
	check(left == kept, "the cellar's old blood outlasts Blood's cap (%d of %d)" % [left, kept])
	Blood.clear()


## #1707 (Sean, 2026-12-08): the workroom's walls in wide boards of mixed widths, 6-12 in, no two neighbours
## alike, one board a member (SpecBuilding._next_board_w); the body room's wall in them too (#1857).
func test_the_workrooms_boards_are_mixed_widths() -> void:
	var b: Structure = lab.building
	for wall: String in ["alley/in_ground/s1", "body_e/p"]:
		var ws: Array[float] = []
		for i in 40:
			var m := b.get_member(StringName("%s/%s/board/%03d_0" % [b.structure_id, wall, i]))
			if m == null:
				m = b.get_member(StringName("%s/board/%03d_0" % [wall, i]))
			if m:
				var d := [m.size.x, m.size.y, m.size.z]
				d.sort()
				ws.append(d[1])  # (its width: not its thickness, not its height)
		check(ws.size() >= 8, "%s has its boards (%d)" % [wall, ws.size()])
		var levels := {}
		for i in ws.size():
			levels[snappedf(ws[i], 0.005)] = true
			if i > 0 and i < ws.size() - 1:
				check(absf(ws[i] - ws[i - 1]) > 0.01, "%s: neighbours unlike (%s)" % [wall, ws])
		check(levels.size() >= 4, "%s: in several widths (%s)" % [wall, ws])
		# (6-12 in, less the joint's millimetre; a board cut at an opening's side narrower)
		check(ws.filter(func(w: float) -> bool: return w > 0.145 and w < 0.305).size() >= ws.size() * 0.8, "%s: 6-12 in (%s)" % [wall, ws])


## #1794: a window whose drapes are drawn (`drawn`, the share of its sky they keep out) lets that much less into its room
## (RoomLight sizes its opening's spot and the room's fill by `area`): the viewing room's two windows nearly shut, the
## showroom's alley window a third (its blind), its street windows and the workroom's open (#1857: plan B's places).
func test_drawn_drapes_let_in_their_open_share() -> void:
	var seen := {}
	for o: Dictionary in lab.building.light_openings():
		if o.kind != "window":
			continue
		var r: Rect2 = o.rect
		var key := "%s@%.2f" % [o.wall, r.get_center().x]
		seen[key] = float(o.get("area", r.get_area())) / r.get_area()
	print("  window shares: %s" % seen)
	var want := {"front@2.15": 0.15, "front@5.25": 1.0, "front@10.25": 1.0, "left@3.00": 0.15, "left@7.80": 1.0, "right@3.00": 0.7}
	for k: String in want:
		var found := float(seen.get(k, -1.0))
		check(absf(found - float(want[k])) < 0.01, "%s lets in %.2f of its sky (%.2f)" % [k, want[k], found])
