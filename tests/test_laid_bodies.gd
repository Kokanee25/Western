extends TestCase
## The opening's bodies (#1872): a man let down off your shoulder (a fireman's carry, folded at the
## hips) settles with every ragdoll joint within its limit, in the street and in the doctor's front
## room (Sean's play, 2026-12-10: Earl lay "folded into a knot", his legs back over him, an arm under
## him); and the road's sheriff, handed in, lies on his back IN the sick room's cot (his parts on the
## mattress, his head at the pillow end, his hands below his chest), not a plank tilted up from his heels.

var holder: Node
var valley: ValleyWorld

## A joint this far past its limit (degrees) once he's still is a pose no body makes.
const OVER_DEG := 5.0


func before_each() -> void:
	ValleyFolk.murder_auto = false
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func after_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _doctors() -> Node3D:
	return valley.buildings.get("doctor") as Node3D


## Still: every part of his ragdoll asleep (HumanBody._lie_still), or `max_s` gone.
func _settle(man: HumanBody, max_s := 20.0) -> bool:
	return await wait_until(func() -> bool:
		for v: Variant in man.parts.values():
			var rb := v as RigidBody3D
			if rb != null and not rb.sleeping:
				return false
		return true, int(max_s * 60.0))


## A man at `at` facing `yaw`, down: dead, or alive and out cold (NoLawCarry's Earl), limp.
func _man_down(at: Vector3, yaw: float, dead: bool, seed_n: int) -> HumanBody:
	var man := HumanBody.new()
	man.rng_seed = seed_n
	man.person_id = StringName("laid_%d" % seed_n)
	man.has_gun = false
	man.enter(valley, at, yaw)
	await physics_frames(3)
	man.rise_ok = false
	if dead:
		man.physiology._die(&"gunshot")
		man.go_limp()
		await _settle(man, 8.0)
	else:
		man.physiology.concussion = 1.0e6
		man.go_limp()
		await _settle(man, 8.0)
	return man


## Take him up, walk a few steps and turn with him over your shoulder, and let him down; true when
## he's still. Prints the joints past their limits as he hung and once he lies.
func _carry_and_lay(man: HumanBody, at: Vector3, face: float, what: String) -> Dictionary:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	p.rotation.y = face
	await physics_frames(2)
	check(p.carry.take(man), "%s: taken up (%s)" % [what, p.carry.report()])
	var hung := {}
	for i in 150:
		p.rotation.y = face + sin(i / 30.0) * 0.8  # (turning with him: his legs swing)
		await physics_frames(1)
		for sid: Variant in man.joint_overrun(OVER_DEG):
			hung[sid] = maxf(hung.get(sid, 0.0), man.joint_overrun()[sid])
	p.rotation.y = face
	await physics_frames(10)
	p.carry.drop()
	var still := await _settle(man)
	var lies := man.joint_overrun(OVER_DEG)
	print("    %s: hung past %s; lies past %s; still %s" % [what, hung, lies, still])
	check(still, "%s: still once let down" % what)
	return lies


func test_let_down_in_the_street_every_joint_within_its_limit() -> void:
	var p := _player()
	var at := valley.folk.places.at(&"saloon") + Vector3(0.0, 0.0, 4.0)
	at.y = p.global_position.y
	var hit := valley.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 3.0, Layers.STAND))
	if not hit.is_empty():
		at = hit.position
	for k in 2:
		var man := await _man_down(at + Vector3(1.0, 0.1, 0.0), 0.3 + k, k == 0, 41 + k)
		var lies := await _carry_and_lay(man, at, 1.2 + k, "street, %s" % ("dead" if k == 0 else "out cold"))
		check(lies.is_empty(), "street (%s): every joint within its limit +%d deg (past: %s)" % ["dead" if k == 0 else "out cold", OVER_DEG, lies])
		man.queue_free()
		await physics_frames(3)


func test_let_down_in_the_doctors_front_room_every_joint_within_its_limit() -> void:
	var b := _doctors()
	check(b != null, "the doctor's")
	if b == null:
		return
	var room: Array = valley.folk.data.get("doctor_room", [6.7, 0.95, 2.6])
	var at := b.global_transform * Vector3(float(room[0]) - 1.2, float(room[1]), float(room[2]))
	for k in 2:
		var man := await _man_down(at + b.global_basis.x * 0.9 + Vector3.UP * 0.05, 0.6 + k, k == 0, 51 + k)
		var lies := await _carry_and_lay(man, at, b.global_rotation.y + PI * 0.5, "front room, %s" % ("dead" if k == 0 else "out cold"))
		check(lies.is_empty(), "front room (%s): every joint within its limit +%d deg (past: %s)" % ["dead" if k == 0 else "out cold", OVER_DEG, lies])
		man.queue_free()
		await physics_frames(3)


## The road's sheriff handed in (SheriffOnRoad._hand_in: SheriffDies.room_cot and lay_on): every part of
## him over the cot's mattress and on it (none more than OVER_TICK_M above its top), his head at the
## pillow end, his hands lower than his chest; so on day 2's deathbed (the same cot and lay_on).
const OVER_TICK_M := 0.15


func _cot_and_man() -> Array:
	var b := _doctors()
	var sd: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/sheriff_dies.json"))
	var cot := SheriffDies.room_cot(b, valley, sd if sd is Dictionary else {})
	var man := HumanBody.new()
	man.rng_seed = 61
	man.person_id = &"cot_man"
	man.has_gun = false
	man.enter(valley, cot.global_position + cot.global_basis.z * 2.0, 0.0)
	await physics_frames(3)
	man.physiology.torn[&"small_intestine"] = true  # (the road's gut wound: a standing man hunches over it)
	SheriffDies.lay_on(man, cot)
	await physics_frames(120)
	return [cot, man]


## Each of his parts' middles in the cot's own frame (its head at -z, its top at the seat's height).
static func _in_cot(man: HumanBody, cot: Node3D) -> Dictionary:
	PartsSync.place(man)  # (as a shot places a parked man's hitboxes)
	var out := {}
	for sid: StringName in man.parts:
		out[sid] = cot.global_transform.affine_inverse() * (man.parts[sid] as Node3D).global_position
	return out


func _check_in_cot(man: HumanBody, cot: KitProp, what: String) -> void:
	var b := PropKit.bounds(cot.definition)
	var top := float(((cot.definition.get("seat", {}) as Dictionary).get("at", [0, 0.55, 0]) as Array)[1])
	var at := _in_cot(man, cot)
	var out := []
	var high := []
	for sid: StringName in at:
		var p: Vector3 = at[sid]
		if absf(p.x) > 0.41 or p.z < b.position.z or p.z > b.end.z:
			out.append("%s %s" % [sid, p.snappedf(0.01)])
		if p.y > top + OVER_TICK_M + 0.15 or p.y < top - 0.08:
			high.append("%s %.2f" % [sid, p.y - top])
	print("    %s: head %s, pelvis %s, feet %s %s, hands %s %s" % [what, (at[&"head"] as Vector3).snappedf(0.01),
			(at[&"pelvis"] as Vector3).snappedf(0.01), (at[&"foot_l"] as Vector3).snappedf(0.01),
			(at[&"foot_r"] as Vector3).snappedf(0.01), (at[&"hand_l"] as Vector3).snappedf(0.01), (at[&"hand_r"] as Vector3).snappedf(0.01)])
	check(out.is_empty(), "%s: every part over the mattress (out: %s)" % [what, out])
	check(high.is_empty(), "%s: every part on it, none up off it (%s)" % [what, high])
	var pillow := -0.74
	check(absf((at[&"head"] as Vector3).z - pillow) < 0.2, "%s: his head on the pillow (z %.2f, the pillow's %.2f)" % [what, (at[&"head"] as Vector3).z, pillow])
	check((at[&"foot_l"] as Vector3).z > 0.4 and (at[&"foot_r"] as Vector3).z > 0.4, "%s: his feet at its foot" % what)
	var chest_y := (at[&"chest"] as Vector3).y
	for h: StringName in [&"hand_l", &"hand_r"]:
		check((at[h] as Vector3).y < chest_y, "%s: %s below his chest (%.2f, %.2f)" % [what, h, (at[h] as Vector3).y, chest_y])


func test_handed_in_the_sheriff_lies_in_the_cot() -> void:
	var cm := await _cot_and_man()
	var cot: KitProp = cm[0]
	var man: HumanBody = cm[1]
	check(man.pose == &"on_back" and not man.limp, "on his back, posed")
	_check_in_cot(man, cot, "laid")
	await physics_frames(600)
	_check_in_cot(man, cot, "ten seconds on")
	var blanket := cot.get_node_or_null(^"HisBlanket") as MeshInstance3D
	check(blanket != null and blanket.mesh != null, "a blanket over his legs")
	if blanket:
		# Along the cot (its head at -z): from his hips to past his feet, not up to his chest.
		var inv := cot.global_transform.affine_inverse()
		var z0 := INF
		var z1 := -INF
		for v: Vector3 in (blanket.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var q := inv * (blanket.global_transform * v)
			z0 = minf(z0, q.z)
			z1 = maxf(z1, q.z)
		var feet := inv * (man.parts[&"foot_l"] as Node3D).global_position
		var chest := inv * (man.parts[&"chest"] as Node3D).global_position
		check(feet.z < z1 and feet.z > z0, "it covers his feet (%.2f in %.2f..%.2f)" % [feet.z, z0, z1])
		check(chest.z < z0, "not his chest (%.2f; it starts at %.2f)" % [chest.z, z0])
	man.go_limp()
	await physics_frames(2)
	check(not is_instance_valid(blanket) or blanket.is_queued_for_deletion(), "gone with him off the cot")
