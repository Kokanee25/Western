extends TestCase
## One revolver ball into a boardwalk (#1459): it holes a plank or a post and the walk stands. The
## playtest of saloon B saw one ball bring down 45-70 members of a valley walk three times in eight
## fights: the walks didn't stand as built by their own analysis (an awning's posts on the planks
## and its ledger on nothing, joists joined between posts, posts on rising ground not on it, a post's
## two edges taken as two supports for tipping), and the ball's hole was only the first thing to set
## an analysis going. A walk as the valley builds one: on posts over ground that rises under it, a
## rail, an awning, a flight to the street.

var world: Node3D
var ballistics: Ballistics
var walk: Boardwalk
var broke: Array[StringName] = []


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	_build_walk(false)
	broke.clear()
	Events.member_broken.connect(_on_broken)
	await physics_frames(2)


func _build_walk(porch: bool) -> void:
	walk = Boardwalk.new()
	walk.occidental_wood = porch
	walk.structure_id = &"shotwalk"
	walk.length = 16.4
	walk.walk_depth = 2.4
	walk.top = 0.95
	walk.on_posts = true
	walk.rail = true
	walk.awning = 2.8
	walk.steps = [Vector2(8.0, 1.5)]
	walk.max_riser = true
	# The ground under it rises 0.25 m along it and 0.1 m toward the building (the side walk's).
	walk.ground_at = func(x: float, z: float) -> float: return x * 0.015 - (z + 2.4) * 0.04
	world.add_child(walk)


func after_each() -> void:
	Events.member_broken.disconnect(_on_broken)
	world.queue_free()
	await physics_frames(1)


func _on_broken(id: StringName) -> void:
	broke.append(id)


func _fire_at(m: StructureMember, from_offset: Vector3) -> Ballistics.Bullet:
	var t: RevolverTuning = load("res://config/revolver.tres")
	var aim := m.global_position
	var from := aim + from_offset
	return ballistics.fire(from, (aim - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)


func _first(prefix: String, upright := false) -> StructureMember:
	for m in walk.get_members():
		if String(m.member_id).begins_with("shotwalk/" + prefix) and (not upright or m.is_upright()):
			return m
	return null


func test_a_walk_on_posts_with_an_awning_stands_as_built() -> void:
	var a := StructuralAnalysis.new().analyse(walk)
	check(a.overloaded().is_empty(), "nothing overloaded as built: %s" % [a.overloaded().slice(0, 4)])
	check(a.falling.is_empty(), "nothing without a load path: %s" % [a.falling.slice(0, 4)])
	check_eq(walk.settle().size(), 0, "settled untouched, nothing comes down")
	var ledger := _first("awning/ledger")
	check(ledger != null and ledger.grounded, "the awning's ledger is held by the building it's nailed to")
	for m in walk.get_members():
		if m.kind == &"post":
			check(m.grounded, "%s stands on the ground" % m.member_id)
	# Every joist butts to the next over a post: each bears on two at least.
	for m in walk.get_members():
		if String(m.member_id).contains("/joist/"):
			var posts := m.rests_on().filter(func(id: StringName) -> bool: return String(id).contains("/post/"))
			check(posts.size() >= 2, "%s on two posts or more (%d)" % [m.member_id, posts.size()])


func test_a_ball_through_a_post_holes_it_and_the_walk_stands() -> void:
	var post := _first("post/0_3")
	check(post != null, "a street-side post under the walk")
	var b := _fire_at(post, Vector3(0.3, 0.2, -6.0))
	await wait_until(func() -> bool: return not b.alive, 60)
	await physics_frames(60)
	check(post.holes.size() >= 1, "the post's holed")
	check(not post.broken, "a .45 ball doesn't cut a 12 cm post (section left %.2f)" % post.section_left(walk.tuning))
	check(broke.is_empty(), "nothing else came down: %s" % [broke.slice(0, 6)])


func test_a_ball_through_an_awning_post_and_a_plank_leaves_the_walk_up() -> void:
	var apost := _first("awning/post2")
	var b := _fire_at(apost, Vector3(0.5, 0.0, -6.0))
	await wait_until(func() -> bool: return not b.alive, 60)
	var plank := _first("plank/020")
	var b2 := _fire_at(plank, Vector3(1.0, 2.5, -4.0))
	await wait_until(func() -> bool: return not b2.alive, 60)
	await physics_frames(60)
	check(apost.holes.size() >= 1 and not apost.broken, "the awning post holed, standing")
	check(plank.holes.size() >= 1, "the plank holed")
	check(broke.size() <= 1, "at most the plank itself gave (%d: %s)" % [broke.size(), broke.slice(0, 6)])


func test_occidental_wood_keeps_the_ramp_supports_and_damage() -> void:
	var before := {}
	for m in walk.get_members():
		before[m.member_id] = [m.size, m.transform, m.rests_on()]
	var ramp := walk.get_node("StepRamp") as StaticBody3D
	var slope := ramp.transform
	var box := (ramp.get_child(0) as CollisionShape3D).shape as BoxShape3D
	check(not _first("plank/020").drawn_mesh().has_meta(&"board_frame"), "plain walk by default")
	walk.free()
	_build_walk(true)
	await physics_frames(2)
	ramp = walk.get_node("StepRamp") as StaticBody3D
	check_eq(ramp.transform, slope, "same walking slope")
	check_eq(((ramp.get_child(0) as CollisionShape3D).shape as BoxShape3D).size, box.size, "same ramp")
	check_eq(walk.member_count(), before.size(), "no extra damageable bodies")
	for m in walk.get_members():
		check_eq([m.size, m.transform, m.rests_on()], before[m.member_id], String(m.member_id))
	var step := _first("step/0_1")
	var drawn := step.drawn_transform() * step.drawn_mesh().get_aabb()
	check(drawn.size.is_equal_approx(step.size) and drawn.get_center().is_zero_approx(), "tread inside step box")
	var plank := _first("plank/020")
	for m: StructureMember in [plank, step, _first("fascia"), _first("post/0_3")]:
		check(m.drawn_mesh().has_meta(&"board_frame"), "scanned boards on " + String(m.member_id))
	var shot := _fire_at(plank, Vector3(1.0, 2.5, -4.0))
	await wait_until(func() -> bool: return not shot.alive, 60)
	await physics_frames(60)
	check(plank.holes.size() >= 1, "the dressed plank takes the hit")
	check(broke.size() <= 1, "the rest of the walk stays up")


func test_only_the_saloon_gets_the_porch_finish() -> void:
	# Resolve the real lots outside the tree so the rest of town needn't build.
	var town := ValleyTown.new()
	town.layout = ValleyLayout.main()
	town.terrain = ValleyTerrain.main()
	town.occidental_wood = true
	town._find_walks()
	town._build_walks()
	var changed: Array[String] = []
	for lot in town.walks:
		if lot.node.occidental_wood:
			changed.append(lot.id)
	check_eq(changed, ["saloon"], "only the saloon receives the wood treatment")
	town.free()


func test_threshold_tread_wears_inside_the_original_step() -> void:
	var wood := preload("res://src/art/occidental_wood.gd")
	var size := Vector3(1.8, 0.29, 0.30)
	var original := wood._step(size, 0.25, 0.1)
	var worn := wood._step(size, 0.25, 0.1, true)
	var a := original.get_aabb().grow(0.0001)
	check(a.encloses(worn.get_aabb()), "worn step stays inside its collision")
	check(worn.surface_get_array_len(0) > original.surface_get_array_len(0), "subdivided lip")
	check(worn.has_meta(&"board_frame"), "damageable board")


func test_patina_step_courses_stay_under_the_cap() -> void:
	var wood := preload("res://src/art/occidental_wood.gd")
	for size in [Vector3(1.8, 0.865, 0.3), Vector3(2.4, 0.1, 0.3), Vector3(2.4, 0.878, 0.3)]:
		var plain := wood._step(size, 0.42, 0.15, true)
		var built := wood._step(size, 0.42, 0.15, true, true)
		check(plain.get_aabb().grow(0.0001).encloses(built.get_aabb()), "inside step")
		check(built.has_meta(&"board_frame"), "one damageable step")
		if size.y > 0.5:
			check(built.surface_get_array_len(0) > plain.surface_get_array_len(0), "several courses")


func test_relief_chips_make_a_closed_bevel_inside_the_step() -> void:
	const Wood := preload("res://src/art/occidental_wood.gd")
	var size := Vector3(1.8, 0.29, 0.30)
	var original := Wood._step(size, 0.42, 0.0, true, true)
	var chipped := Wood._step(size, 0.42, 0.0, true, true, true)
	check(chipped.has_meta(&"board_frame"), "still one damageable board frame")
	check(AABB(Vector3(0, -0.15, -0.145), Vector3(size.x, size.z, size.y)).grow(0.0001).encloses(chipped.get_aabb()), "inside step")
	var a := chipped.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	check(v.size() > original.surface_get_array_len(0), "finer lip")
	var bevels := 0
	var corners := {}
	for i in v.size():
		var key := Vector3i((v[i] * 10000).round())
		corners[key] = int(corners.get(key, 0)) + 1
		if n[i].y > 0.1 and n[i].z > 0.1:
			bevels += 1
	check(bevels > 180, "the bevel has its own normals")
	var attached := true
	for i in v.size():
		if n[i].y > 0.1 and n[i].z > 0.1:
			attached = attached and corners[Vector3i((v[i] * 10000).round())] >= 2
	check(attached, "every bevel vertex meets the cap or its front face")
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var sound := true
	for i in range(0, idx.size(), 3):
		var p := v[idx[i]]
		var area := (v[idx[i+1]] - p).cross(v[idx[i+2]] - p)
		sound = sound and area.length_squared() > 1e-15
	check(sound, "no collapsed faces where the cut runs out")
