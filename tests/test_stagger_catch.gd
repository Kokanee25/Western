extends TestCase
## One shove, different support. Exercise the real prop and PeopleTick paths.

const PUSH := 71.68 # 0.896 m/s on the stock 80 kg body, just above its standing limit
var room: Node3D
var man: HumanBody


func before_each() -> void:
	room = Node3D.new()
	add_child(room)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 1, 30)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	room.add_child(ground)
	man = HumanBody.new()
	man.has_gun = false
	room.add_child(man)


func after_each() -> void:
	Input.action_release(&"shove")
	room.queue_free()
	await physics_frames(2)


func _table(x := -0.84, height := 0.96) -> KitProp:
	var table := PropKit.spawn_fitted(&"table", &"balance_desk", Vector3(0.92, height, 1.2))
	table.position = Vector3(x, 0, 0.25)
	room.add_child(table)
	return table


func _push(amount := PUSH) -> StringName:
	return man.take_push((man.parts.chest as Node3D).global_position, Vector3.BACK, amount)


func test_fixed_table_holds_a_marginal_shove() -> void:
	_table()
	await physics_frames(16)
	var start := (man.parts.pelvis as Node3D).global_position.y
	check_eq(_push(), &"stagger", "the table buys a reach")
	var hand: Variant = man._stumble.get("catch")
	if hand == null:
		check(false, "a free hand takes the near side")
		return
	await physics_frames(5)
	check(not hand.contact and hand._held == 0.0, "no load before he touches")
	check(hand.weight == 0.0, "the shove precedes the reach")
	await physics_frames(21)
	check(hand.contact and hand.gap <= 0.012 and hand.side == "l", "his left palm lands")
	await physics_frames(10)
	check((man.parts.pelvis as Node3D).global_position.y < start - 0.02, "he takes the weight")
	await physics_frames(80)
	check(not man.limp and man.stumbling == 0.0 and man._stumble_lean.is_empty(), "recovers and releases")
	check(man._reach.is_empty(), "no chore reach left behind")


func test_same_shove_table_32_cm_farther_away() -> void:
	_table(-1.16)
	await physics_frames(16)
	check_eq(_push(), &"down", "no support")
	check(man.limp and man.parts.pelvis is RigidBody3D and man.rise_ok, "his own ragdoll can get up")
	await physics_frames(75)
	check((man.parts.pelvis as Node3D).global_position.y < 0.45, "lands on the floor")
	await physics_frames(525)
	check(not man.limp and not man.rising, "normal get-up finishes")


func test_ordinary_height_and_mirrored_hand() -> void:
	_table(0.84, 0.76)
	await physics_frames(16)
	_push()
	await physics_frames(26)
	var hand: Variant = man._stumble.get("catch")
	check(hand != null and hand.side == "r" and hand.contact, "right hand can reach a lower tabletop")


func test_removed_support_goes_to_the_ragdoll() -> void:
	var desk := _table()
	await physics_frames(16)
	_push()
	await physics_frames(14)
	check(not man.limp and man._stumble.has("catch"), "the reach is in progress")
	desk.queue_free()
	await physics_frames(6)
	check(man.limp and man.parts.chest is RigidBody3D, "no reaction from deleted wood")
	check(man._stumble.is_empty() and man._stumble_lean.is_empty(), "no stale catch")


func test_existing_reach_owns_the_hand() -> void:
	_table()
	await physics_frames(16)
	man.reach_to("l", Vector3(-0.2, 1.1, -0.25))
	check_eq(_push(), &"down", "the catch cannot take over a busy hand")


func test_no_save_for_a_hard_push() -> void:
	_table()
	await physics_frames(16)
	check_eq(_push(145.0), &"down", "hard falls stay immediate")
	check(man.limp, "under physics")


func test_rail_support_and_second_push() -> void:
	var rail := Structure.new()
	rail.structure_id = &"porch_edge"
	rail.collapses = false
	room.add_child(rail)
	Railing.build(rail, "side", Vector3(-0.55, 0, -0.65), Vector3(-0.55, 0, 1.1))
	await physics_frames(16)
	_push()
	await physics_frames(35)
	var hand: Variant = man._stumble.get("catch")
	check(hand != null and hand.contact, "contact on a handrail span")
	_push(145.0)
	check(man.limp and man._stumble.is_empty() and man.stumbling == 0.0, "no brace survives go_limp")


func test_low_post_fingers_go_down() -> void:
	var frame := Structure.new()
	frame.structure_id = &"jamb"
	frame.collapses = false
	room.add_child(frame)
	frame.add_member("opening/post", &"post", &"framing", Vector3(0.14, 2.3, 0.14), Vector3(-0.5, 1.15, 0.4))
	await physics_frames(16)
	_push()
	await physics_frames(26)
	var hand: Variant = man._stumble.get("catch")
	check(hand != null and hand.contact and man.palm("l").y < 0.96, "low brace")
	check(man.palm("l").y < (man.pivots.hand_l as Node3D).global_position.y, "palm below the wrist")


func test_player_shove_braces_with_other_townspeople() -> void:
	# One ordinary V input per man, no direct calls to take_push. Face the player.
	var player: Player = load("res://scenes/player.tscn").instantiate()
	player.position = Vector3(0, 0, 0.85)
	room.add_child(player)
	_table().position.z = -0.25
	for model: StringName in [&"old_rancher_s1", &"barkeep_s2_talking"]:
		man.queue_free()
		await physics_frames(3)
		man = HumanBody.new()
		man.body_model = model
		man.has_gun = false
		man.rotation.y = PI
		room.add_child(man)
		await physics_frames(20)
		Input.action_press(&"shove")
		await physics_frames(2)
		Input.action_release(&"shove")
		var braced := false
		for tick in 65:
			await physics_frames(1)
			var hand: Variant = man._stumble.get("catch")
			if hand != null and hand.contact:
				braced = true
		check(braced and not man.limp, "%s can brace after a player's shove" % model)
		await physics_frames(40)
		check(man.stumbling == 0.0, "released after the shove")


func test_his_weight_comes_back_up_before_he_lets_go() -> void:
	_table()
	await physics_frames(20)
	var hips := man.parts.pelvis as Node3D
	var trailing := man.pivots.foot_r as Node3D
	var lead := man.pivots.foot_l as Node3D
	var planted := trailing.global_position
	var start := lead.global_position
	_push()
	var hand: Variant = man._stumble.get("catch")
	if hand == null:
		check(false, "no brace")
		return
	var first_tick := -1
	var landed := INF
	var bottom := INF
	var last := INF
	var drift := 0.0
	var step := 0.0
	var lift := 0.0
	for tick in 70:
		await physics_frames(1)
		if tick < 21:
			drift = maxf(drift, trailing.global_position.distance_to(planted))
			lift = maxf(lift, lead.global_position.y - start.y)
		if hand.contact:
			var h := hips.global_position.y
			if not is_finite(landed):
				first_tick = tick
				landed = h
			bottom = minf(bottom, h)
			last = h
			step = maxf(step, lead.global_position.z - start.z)
		elif is_finite(landed):
			break
	check(first_tick >= 16 and first_tick <= 25, "the reflex has a delay then a flight")
	check(hand._settled, "the second boot supports him before he releases")
	check(landed - bottom >= 0.08, "he yields after the palm lands")
	check(last - bottom >= 0.07 and not hand.contact, "he pushes up before release")
	check(drift < 0.02, "his supporting boot stays planted during the step")
	check(step > 0.13 and lift > 0.03, "other boot steps back and clears the floor")


func test_lighter_shove_needs_less_support() -> void:
	_table()
	await physics_frames(20)
	_push(52.0)
	var hand: Variant = man._stumble.get("catch")
	if hand == null:
		check(false, "a light shove still finds the top")
		return
	var peak := 0.0
	var frames := 0
	for tick in 90:
		await physics_frames(1)
		if hand.contact:
			peak = maxf(peak, hand._compression)
			frames += 1
		elif frames > 0:
			break
	check(peak > 0.1 and peak < 0.55, "the arm only takes the remaining speed")
	check(frames > 8 and frames < 30, "a light catch unloads early")
	check(hand._settled and not man.limp, "his feet bring him back")


func test_captured_reaction_only_turns_the_upper_body_and_free_arm() -> void:
	_table()
	await physics_frames(20)
	_push()
	var hand: Variant = man._stumble.get("catch")
	if hand == null or hand._recoil_clip == null:
		check(false, "a backward brace can use the CMU reaction")
		return
	var clip: MotionClip = hand._recoil_clip
	check(clip.frames.size() == 30 and clip.root.is_empty() and clip.hips.is_empty(), "no captured root or hip travel")
	for sid in clip.frames[0]:
		check(sid in [&"chest", &"neck", &"upper_arm_r", &"forearm_r", &"hand_r"], "no leg or bracing-arm channel")
	await physics_frames(24)
	var twist: Vector3 = man._stumble_lean.get(&"hand_r", Vector3.ZERO)
	check(twist.length() > 1.0 and not man._stumble_lean.has(&"hand_l"), "only the free wrist borrows the take")
	check(hand.contact and hand.gap <= 0.012, "the live palm stays planted")
	await physics_frames(64)
	check(man.stumbling == 0.0 and man._stumble_lean.is_empty(), "the pose layer releases cleanly")


func test_mirrored_recoil_leaves_right_palm_in_charge() -> void:
	_table(0.84)
	await physics_frames(20)
	_push()
	await physics_frames(26)
	var hand: Variant = man._stumble.get("catch")
	var twist: Vector3 = man._stumble_lean.get(&"hand_l", Vector3.ZERO)
	check(hand != null and hand.contact and hand.side == "r", "the right palm takes the load")
	check(twist.length() > 1.0 and not man._stumble_lean.has(&"hand_r"), "the captured wrist follows the free left arm")


func test_brace_without_motion_library_still_recovers() -> void:
	var previous := Settings.library_motion
	Settings.library_motion = false
	_table()
	await physics_frames(20)
	_push()
	await physics_frames(27)
	var hand: Variant = man._stumble.get("catch")
	check(hand != null and hand._recoil_clip == null and hand.contact, "the procedural catch works alone")
	await physics_frames(70)
	check(not man.limp and man.stumbling == 0.0, "released without a motion clip")
	Settings.library_motion = previous


func _side_rail(x: float) -> Structure:
	var rail := Structure.new()
	rail.structure_id = &"gallery_side"
	rail.collapses = false
	room.add_child(rail)
	Railing.build(rail, "side", Vector3(x, 0, -0.65), Vector3(x, 0, 1.1))
	return rail


func test_near_rail_wrist_reverses_before_loading() -> void:
	_side_rail(-0.44)
	await physics_frames(20)
	_push()
	var hand: Variant = man._stumble.get("catch")
	if hand == null:
		check(false, "the near rail is available")
		return
	var foot := man.pivots.foot_r as Node3D
	var start := foot.global_position
	var furthest := 0.0
	for tick in 33:
		await physics_frames(1)
		furthest = minf(furthest, man.palm("l").x)
	check(furthest < -0.49, "palm sweeps past the outside edge")
	check(not hand.contact and hand.grip == 0.0 and hand._load == 0.0, "no support on the first pass")
	check(absf(float(man._stumble.speed) - (PUSH / man._body_mass() - 0.55 * man.STAGGER_BRAKE)) < 0.025, "only foot braking")
	await physics_frames(20)
	check(hand.contact and hand.gap <= 0.012 and hand.grip > 0.8, "the grip closes after the return")
	check(foot.global_position.x > start.x + 0.065, "trailing boot widens the stance")
	await physics_frames(100)
	check(not man.limp and man.stumbling == 0.0 and man._rail_grip == 0.0, "grip ends after the gather")


func test_rail_correction_mirrors_and_releases_on_interruption() -> void:
	_side_rail(0.44)
	await physics_frames(20)
	_push()
	var hand: Variant = man._stumble.get("catch")
	await physics_frames(30)
	check(hand != null and hand.side == "r" and not hand.contact and man.palm("r").x > 0.48, "right overshoot")
	await physics_frames(24)
	check(hand != null and hand.contact and man._rail_grip < -0.8, "right grip")
	_push(145.0)
	await physics_frames(3)
	check(man.limp and man._rail_grip == 0.0, "ragdoll releases the temporary grip")


func test_far_rail_runs_out_of_time_without_braking() -> void:
	_side_rail(-0.65)
	await physics_frames(20)
	check_eq(_push(), &"stagger", "he tries for the far rail")
	var hand: Variant = man._stumble.get("catch")
	await physics_frames(34)
	check(not man.limp and man.palm("l").x < -0.48, "he reaches before falling")
	await physics_frames(21)
	check(hand != null and hand.failed and hand._held == 0.0 and hand.grip == 0.0, "no phantom support")
	check(man.limp and man._stumble.is_empty(), "the usual ragdoll takes over")


func test_light_push_can_land_on_same_near_cap_directly() -> void:
	_side_rail(-0.44)
	await physics_frames(20)
	_push(52.0)
	var hand: Variant = man._stumble.get("catch")
	await physics_frames(34)
	check(hand != null and hand.contact and hand._correction == 0.0, "low speed allows accurate placement")


func test_rail_reach_and_weight_transfer_have_separate_timing() -> void:
	_side_rail(-0.44)
	await physics_frames(20)
	_push()
	var hand: Variant = man._stumble.get("catch")
	if hand == null:
		check(false, "the near rail is available")
		return
	var last := man.palm("l")
	var fastest := 0.0
	var planted := Vector3.ZERO
	var drift := 0.0
	var landed := -1
	var held := 0
	var bottom := INF
	var bottom_tick := -1
	for tick in 125:
		await physics_frames(1)
		var palm := man.palm("l")
		if landed < 0:
			fastest = maxf(fastest, last.distance_to(palm) * 60.0)
		last = palm
		if hand.contact:
			var foot := (man.parts.foot_l as Node3D).global_position
			if landed < 0:
				landed = tick
				planted = foot
			held += 1
			drift = maxf(drift, foot.distance_to(planted))
			var y := (man.parts.pelvis as Node3D).global_position.y
			if y < bottom:
				bottom = y
				bottom_tick = tick
	check(landed >= 35 and landed <= 47, "he reaches, then corrects the grip")
	check(fastest < 4.6, "no wrist snap during the sweep")
	check(held >= 54 and held < 78, "he takes weight and pushes back before release")
	check(bottom_tick - landed >= 8 and bottom_tick - landed <= 19, "the legs absorb load after contact")
	check(drift < 0.007, "the planted boot stays under him")
