extends TestCase
## A standing man's hitboxes are in the physics only when something may meet them (PartsSync,
## sixty-people step 2, #1471): between placings a walking man's parts are left behind where they
## were, and every ball must still meet him where he's drawn (Ballistics places the men along its line
## first). Something that may touch them near him (an awake piece of rubble) has them follow him again.

var world: Node3D
var ballistics: Ballistics
var man: HumanBody
var hits: Array[Dictionary] = []


func before_each() -> void:
	PartsSync.hold = false
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	man = HumanBody.new()
	man.name = "Walker"
	man.position = Vector3(0.0, 0.0, -4.0)
	world.add_child(man)
	hits.clear()
	Events.bullet_hit.connect(_on_hit)
	await physics_frames(3)


func after_each() -> void:
	PartsSync.hold = false
	Events.bullet_hit.disconnect(_on_hit)
	world.queue_free()
	await physics_frames(1)


func _on_hit(info: Dictionary) -> void:
	if info.has("person") or (info.collider is Object and (info.collider as Object).has_meta(&"human_body")):
		hits.append(info)


## Who a plain ray (nobody placed first) meets across x at the height and depth of `at`.
func _raw_ray_meets(at: Vector3) -> Object:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(-3.0, 0.0, 0.0), at + Vector3(3.0, 0.0, 0.0), Layers.BODY_PARTS)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	return null if hit.is_empty() else (hit.collider as Object).get_meta(&"human_body", null)


## Walk him `steps` ticks toward `to`.
func _walk(to: Vector3, steps: int) -> void:
	for i in steps:
		man.walk_to(to, 1.4, 1.0 / 60.0)
		await physics_frames(1)


func test_standing_his_parts_are_parked() -> void:
	check(man.parts_parked, "a man standing alone: his parts parked (moved by the tree no more)")
	var chest := (man.parts[&"chest"] as Node3D).global_position
	check(_raw_ray_meets(chest) == man, "and placed where he stands")


func test_a_ball_meets_a_walking_man_where_he_is_drawn() -> void:
	PartsSync.hold = true
	var left_at := (man.parts[&"abdomen"] as Node3D).global_position
	await _walk(Vector3(4.0, 0.0, -4.0), 60)
	var drawn := (man.parts[&"abdomen"] as Node3D).global_position
	check(drawn.x - left_at.x > 0.8, "he walked across (%.2f m)" % (drawn.x - left_at.x))
	check(man.parts_parked, "his parts parked as he walked")
	check(_raw_ray_meets(Vector3(drawn.x, drawn.y, drawn.z)) != man or _raw_ray_meets(left_at) == man,
			"his parts were left behind in the physics (a plain ray meets him where he was)")
	check(_raw_ray_meets(left_at) == man, "a plain ray still meets him where he was")
	# A ball at where he's drawn, from in front of him, cast at once (before his tick can place him).
	var t: RevolverTuning = load("res://config/revolver.tres")
	var from := Vector3(drawn.x, drawn.y, drawn.z + 2.5)  # (within its first tick's flight)
	var b := ballistics.fire(from, (drawn - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	ballistics.step(b, 1.0 / 60.0)
	check(not hits.is_empty() and hits[0].get("person") == man, "the ball met him (%d hits)" % hits.size())
	if not hits.is_empty():
		var at: Vector3 = hits[0].position
		check(Vector2(at.x - drawn.x, at.y - drawn.y).length() < 0.25,
				"where he's drawn: %.2f m off his belly's line" % Vector2(at.x - drawn.x, at.y - drawn.y).length())
		check(at.z > drawn.z, "on his near side")


func test_his_tick_places_them_as_he_walks() -> void:
	await _walk(Vector3(4.0, 0.0, -4.0), 60)
	await physics_frames(1)
	var drawn := (man.parts[&"chest"] as Node3D).global_position
	var placed := man.parts_placed_at.origin
	check(placed.distance_to(drawn) <= PartsSync.MOVED + 0.05, "placed within %.2f m of where he's drawn (%.2f)" % [PartsSync.MOVED, placed.distance_to(drawn)])


func test_rubble_near_him_has_them_follow_his_pose() -> void:
	check(man.parts_parked, "parked to begin with")
	var rb := RigidBody3D.new()
	rb.collision_layer = Layers.WORLD
	rb.collision_mask = Layers.WORLD | Layers.BODY_PARTS
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 0.3, 0.3)
	cs.shape = box
	rb.add_child(cs)
	world.add_child(rb)
	rb.global_position = man.global_position + Vector3(1.0, 3.0, 0.0)
	PartsSync.toucher(rb)
	await physics_frames(2)
	check(not man.parts_parked, "a piece falling beside him: his parts move with him every tick")
	rb.global_position = Vector3(25.0, 0.5, 25.0)
	rb.freeze = true
	await physics_frames(2)
	check(man.parts_parked, "it gone still far off: parked again")


func test_limp_his_parts_are_his_ragdoll() -> void:
	check(man.parts_parked, "parked standing")
	man.go_limp()
	await physics_frames(2)
	check(not man.parts_parked, "limp: not parked")
	if man.hat_body != null:
		check(man.hat_body.is_transform_notification_enabled(), "his hat follows his head again")
