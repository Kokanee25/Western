extends TestCase
## The hotel on its valley lot (#1220 the build, #2081 on its lot): built from its spec in place of the block,
## its floor at its walk's top, on its pad (the lot dug level at the street edge under the main block and the
## kitchen wing), the gallery over the walk on its posts; saloon B beside it with the drift's door in its
## cellar wall. A man walks from Main Street up the walk's flight, through the main doors, across the lobby,
## up the imperial stair to the gallery and into the upper hall, and out of a front room onto the open deck
## over the street. Its cellar and the drift aren't dug in the valley yet (hotel.json `cellar._dig`: a dig in
## this ground chunk re-cuts the collision under the saloon yard's card set); they're walked in the lab
## (tests/test_building_hotel.gd).

var holder: Node
var valley: ValleyWorld
var _murder_was := ValleyFolk.murder_auto


func before_each() -> void:
	ValleyFolk.murder_auto = false
	if holder != null:
		return
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was


func _hotel() -> Node3D:
	return valley.buildings.get("hotel") as Node3D


func test_the_hotel_stands_on_its_lot_on_its_pad() -> void:
	var b := _hotel()
	check(b != null, "the hotel is built on its lot")
	if b == null:
		return
	var spec: Dictionary = b.spec
	var floor_w: float = (b.global_transform * Vector3(0, float(spec.levels.ground.top), 0)).y
	print("  floor at world %.2f; building y %.2f" % [floor_w, b.global_position.y])
	check(absf(b.global_position.y - float(spec.lot.at[1])) < 0.06, "its y the street edge's ground, as its spec says (%.2f)" % b.global_position.y)
	check(absf(b.global_position.x - float(spec.lot.at[0])) < 0.01 and absf(b.global_position.z - float(spec.lot.at[2])) < 0.01,
			"its east corner where its spec puts it (%s)" % b.global_position)
	var g := valley.get_node(^"Ground") as Ground
	# The pad: the ground round and under the building at its y (the bake rose 0.5-0.6 m to the main block's
	# back wall and about 1.5 m to the wing's).
	for p: Vector2 in [Vector2(6.0, 15.6), Vector2(-0.4, 6.0), Vector2(12.0, 14.0), Vector2(24.6, 12.0), Vector2(6.0, 22.0), Vector2(12.0, 22.3)]:
		var w: Vector3 = b.global_transform * Vector3(p.x, 0, p.y)
		check(absf(g.height_at(w.x, w.z) - b.global_position.y) < 0.08, "the pad level with the street edge at %s (%.2f)" % [p, g.height_at(w.x, w.z)])
	# The walk under the gallery: its posts stand at the walk's street edge, its deck 16 ft over the street.
	var sid := String(b.get(&"structure_id")) + "/"
	var post: StructureMember = b.get_member(StringName(sid + "street/post/0"))
	check(post != null and absf(post.global_position.y - (b.global_position.y + post.size.y * 0.5)) < 0.05, "the gallery's posts stand on the street edge's ground")
	check(not bool((spec.cellar as Dictionary).get("dig", false)), "its cellar waits to be dug (cellar._dig)")
	var sb := valley.buildings.get("saloon") as Node3D
	check(sb != null and not (sb.spec as Dictionary).get("foundation_passages", []).is_empty(), "saloon B has the drift's door in its cellar wall")
	# Between saloon B and the doctor's, clear of both.
	var doc := valley.buildings.get("doctor") as Node3D
	check(sb != null and doc != null and b.global_position.x < doc.global_position.x and b.global_position.x - float(spec.lot.width) > sb.global_position.x,
			"between saloon B and the doctor's")


## Walks `route` (building-space points, each on a floor, a step or a stair's line) in 0.2 m steps on the
## walkers' floor: [] if a man gets along every stretch, else where he's stopped.
func _walk(b: Node3D, route: Array, names: Array) -> Array:
	var space: PhysicsDirectSpaceState3D = b.get_world_3d().direct_space_state
	var feet := func(p: Vector3) -> Vector3:
		var at: Vector3 = b.to_global(p)
		var y := Waypoints._foot_height(space, at, at.y + 0.6, at.y - 0.6, [])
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
	return bad


func _stair(spec: Dictionary, id: String) -> Dictionary:
	for st: Dictionary in spec.stairs:
		if st.id == id:
			return st
	return {}


func test_a_man_walks_in_from_the_street_and_up_to_the_gallery() -> void:
	var b := _hotel()
	if b == null:
		check(false, "the hotel is built on its lot")
		return
	var spec: Dictionary = b.spec
	var g := float(spec.levels.ground.top)
	var u := float(spec.levels.upper.top)
	# The main doors: the walk's door_x in building space (a north-side lot's x runs west from its east corner).
	var dx: float = b.to_local(Vector3(53.004, b.global_position.y, b.global_position.z)).x
	var c: Dictionary = _stair(spec, "grand")
	var r: Dictionary = _stair(spec, "grand_e")
	var land := float(c.to)
	var cx := float(c.head[0]) + float(c.width) * 0.5
	var foot_z := float(c.head[1]) - (float(c.risers) - 1.0) * float(c.going)
	var rx := float(r.head[0]) + float(r.width) * 0.5
	var r_foot := float(r.head[1]) + (float(r.risers) - 1.0) * float(r.going)
	var route: Array = [Vector3(dx, 0.0, -4.0), Vector3(dx, g, -0.6), Vector3(dx, g, 1.0), Vector3(cx, g, 5.5), Vector3(cx, g, foot_z - 0.5),
			Vector3(cx, land, float(c.head[1]) + 0.3), Vector3(cx, land, r_foot + 0.6), Vector3(rx, land, r_foot + 0.6),
			Vector3(rx, u, float(r.head[1]) - 0.15), Vector3(rx, u, 9.1), Vector3(cx, u, 9.1), Vector3(cx, u, 7.2), Vector3(20.0, u, 7.0)]
	var names := ["Main Street", "the walk at the doors", "the lobby's door", "the lobby", "the stair's foot", "the half landing",
			"the landing's middle", "the east return's foot", "the gallery", "off the stair", "the gallery's middle",
			"through the upper arch", "the upper hall"]
	var bad := _walk(b, route, names)
	check(bad.is_empty(), "in from the street, up the imperial stair and into the upper hall: %s" % [bad])
