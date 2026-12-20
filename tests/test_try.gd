extends TestCase
## The try-out switches (#2091, `Try`): ChatGPT's systems under `src/try/`, each in the game's place
## only while its switch is on. Off (the default) the game is as it was: these check that, and that
## each switch on loads, plays and ends with the game's own outcome (the reload's hands home, the
## barred door kicked in by the game's own DoorKick).

var cam: Camera3D
var vm: RevolverViewmodel
var holder: Node


func after_each() -> void:
	Try.all_off()
	HeldHand.metahuman_holds = false
	HeldHand.use_private = not OS.get_cmdline_user_args().has("--painted-arms")
	HeldHand.reset()
	if cam:
		cam.queue_free()
		cam = null
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p:
		p.input_enabled = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
	StoryState.clear()
	await physics_frames(3)


func test_every_switch_is_off_unless_asked() -> void:
	for k: StringName in Try.SWITCHES:
		check(not Try.on(k), "%s is off by default" % k)
	check(not Try.any(), "none on")
	check(not Try.set_on(&"no_such", true, false), "an unknown switch is refused")
	var heard := []
	var l := func(n: StringName, on: bool) -> void: heard.append([n, on])
	Try.listen(l)
	check(Try.set_on(&"fps", true, false) and Try.on(&"fps"), "a switch goes on")
	check_eq(heard, [[&"fps", true]], "its listeners hear it")
	Try.all_off()
	check(not Try.on(&"fps"), "and off again")
	Try._listeners.erase(l)


func test_the_options_have_a_box_a_switch() -> void:
	var panel := OptionsPanel.new()
	add_child(panel)
	await physics_frames(2)
	for k: StringName in Try.SWITCHES:
		var box := panel.find_child("Try_" + String(k), true, false) as CheckBox
		check(box != null and not box.button_pressed, "a box for %s, unticked" % k)
	panel.queue_free()


func _gun() -> void:
	HeldHand.use_private = false
	HeldHand.metahuman_holds = false
	HeldHand.reset()
	cam = Camera3D.new()
	add_child(cam)
	var b := Ballistics.new()
	b.add_to_group(&"ballistics")
	cam.add_child(b)
	vm = RevolverViewmodel.new()
	vm.needs_captured_mouse = false
	vm.steady_hands = true
	cam.add_child(vm)
	vm.set_process(false)
	vm.set_physics_process(false)
	vm.selected = false
	for i in vm.state.chambers.size():
		vm.state.chambers[i] = RevolverState.Chamber.SPENT
	_step(0.5)


func _step(seconds: float) -> void:
	for i in int(round(seconds * 60.0)):
		vm._process(1.0 / 60.0)


## The hand-over's poses at each frame till the gate's open: [left pivot, right elbow].
func _hand_over() -> Array:
	var out := []
	vm.reload_press()
	for i in 60:
		vm._process(1.0 / 60.0)
		out.append([vm._left_pivot.position, vm.hand.held.elbow_drop])
	return out


func test_fps_the_reloads_hand_over_is_chatgpts_and_ends_where_the_games_does() -> void:
	_gun()
	var own := _hand_over()
	var own_end: Transform3D = vm.hand.held.transform
	check(vm._try_reload == null, "off: the layer isn't made")
	cam.queue_free()
	await physics_frames(2)
	Try.set_on(&"fps", true, false)
	_gun()
	var tried := _hand_over()
	check(vm._try_reload != null, "on: the layer's there")
	var moved := 0.0
	var elbow := 0.0
	for i in own.size():
		moved = maxf(moved, (own[i][0] as Vector3).distance_to(tried[i][0]))
		elbow = maxf(elbow, (own[i][1] as Vector3).distance_to(tried[i][1]))
	check(moved > 0.02, "the left hand comes in on another path (%.3f m off the game's)" % moved)
	check(elbow > 0.01, "the elbows swing (%.3f m)" % elbow)
	_step(0.3)
	check(vm.state.gate_open and vm.left_hand.visible, "the gate's open, the left hand has the gun")
	check(vm._left_pivot.position.length() < 0.001, "held, the left hand is where the game holds it")
	check(vm.hand.held.transform.is_equal_approx(own_end) or vm.hand.held.transform.origin.distance_to(own_end.origin) < 0.02,
			"and the right where the game's waits")
	# The loading itself is the game's: the rounds go in and the gate shuts as ever.
	for i in 40:
		if not vm.state.gate_open:
			break
		vm.reload_press()
		_step(0.6)
	_step(1.0)
	check(not vm.state.gate_open and not vm.left_hand.visible, "shut: the left hand gone")
	check(vm.state.chambers.count(RevolverState.Chamber.LOADED) >= 5, "loaded by the game's own steps (%s)" % [vm.state.chambers])
	# Turned off mid-game, the layer lets go.
	Try.set_on(&"fps", false, false)
	_step(0.1)
	check(vm._try_reload == null, "off again: the layer's dropped")


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _start() -> NoJusticeCabin:
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	var valley: Node = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	return Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25}) as NoJusticeCabin


func _kick(m: NoJusticeCabin) -> void:
	var p := _player()
	var door := m.hideout._shack_door(0.0)
	var at := m.hideout._shack_door(0.75)
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var to := door + Vector3.UP * 0.8 - at
	p.rotation.y = atan2(-to.x, -to.z)
	p.add_look(Vector2(0.0, -8.0 - p.get_pitch_degrees()))
	await physics_frames(2)
	var was := m.kicks
	Input.action_press(&"kick")
	await physics_frames(2)
	Input.action_release(&"kick")
	await wait_until(func() -> bool: return m.kicks > was or p.shove.move == &"", 120)
	await wait_until(func() -> bool: return p.shove.move == &"", 160)
	await physics_frames(20)


func test_doorkick_the_boards_buckle_and_the_games_bar_still_gives() -> void:
	Try.set_on(&"doorkick", true, false)
	var m := await _start()
	check(m != null and not m.done, "the cabin starts")
	if m == null:
		return
	var w := m.get_node_or_null("TryDoorKick") as TryDoorKick
	check(w != null, "the mission has its watcher")
	var p := _player()
	p.global_position = m.hideout._shack_door(0.75) + Vector3.UP * 0.1
	await physics_frames(4)
	check(w._up and w.leaf != null and w.leaf == m._leaf, "near the door, the layer's on its leaf")
	if not w._up:
		return
	var tuning_was: ShoveTuning = w.plant.old_tuning if w.plant else null
	check_eq(int(w.leaf.kick.cfg.get("crack_most", -1)), 0, "the uprights don't crack (ChatGPT's numbers on this leaf)")
	var seams := [float(w.boards.profile(0.76).seams_mm[2])]
	var cost: Array[float] = []
	for k in 200:   # the shapes built ahead, one a frame
		if w._warm:
			break
		await physics_frames(1)
	check(w._warm, "the bent shapes are built before the first kick")
	for i in 9:
		if m.door_open():
			break
		await _kick(m)
		if not m.door_open():
			seams.append(float(w.boards.profile(0.76).seams_mm[2]))
		for k in 5:
			var t := Time.get_ticks_usec()
			w._process(1.0 / 60.0)
			cost.append((Time.get_ticks_usec() - t) / 1000.0)
	check(m.door_open() and m.forced_by == "kick", "kicked in (%d kicks, by %s)" % [m.kicks, m.forced_by])
	check(m.kicks >= 4 and m.kicks <= 7, "in four to seven kicks, as the game's door (%d)" % m.kicks)
	check(w.leaf.kick.how.get("hold") == "bar" and w.leaf.kick.how.get("bar") in ["snapped", "dropped"],
			"the game's bar gave: snapped or out of its brackets (%s)" % [w.leaf.kick.how])
	var widened := seams.size() >= 3
	for i in range(1, seams.size()):
		widened = widened and seams[i] > seams[i - 1]
	check(widened and seams[0] < 4.0 and seams[-1] > 12.0, "the seam by the boot opens with each kick (%s mm)" % [seams])
	for pl: Dictionary in w.leaf.kick.planks:
		check(is_instance_valid(pl.m) and not pl.m.broken and not WoodFracture.cracked(pl.m), "an upright is whole")
	cost.sort()
	var mid: float = cost[cost.size() / 2]
	check(mid < 0.5 and cost[-1] < 1.5, "the layer's frame: %.2f ms the middle one, %.2f the worst" % [mid, cost[-1]])
	print("try doorkick: %d kicks, seams %s mm, layer %.2f ms a frame (worst %.2f)" % [m.kicks, seams, mid, cost[-1]])
	# Off: the game's own numbers and your kick's own timing are back.
	Try.set_on(&"doorkick", false, false)
	await physics_frames(3)
	check(not w._up, "off: the layer's down")
	check(tuning_was == null or p.shove.tuning == tuning_was, "your kick's timing is the game's again")


func test_doorkick_off_the_door_is_the_games() -> void:
	var m := await _start()
	if m == null:
		check(false, "the cabin starts")
		return
	var w := m.get_node_or_null("TryDoorKick") as TryDoorKick
	_player().global_position = m.hideout._shack_door(0.75) + Vector3.UP * 0.1
	await physics_frames(6)
	check(w != null and not w._up and w.world == null, "off: the watcher made nothing")
	for i in 9:
		if m.door_open():
			break
		await _kick(m)
	check(m.door_open() and m.forced_by == "kick", "the game's door gives as ever (%d kicks)" % m.kicks)
	check(m._leaf != null and int(m._leaf.kick.cfg.get("crack_most", 1)) != 0, "with the game's own numbers")


func _ground() -> Node3D:
	var world := Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	return world


func _man(world: Node3D, id: String, at: Vector3) -> HumanBody:
	var m := HumanBody.new()
	m.has_gun = false
	m.person_id = StringName(id)
	world.add_child(m)
	m.global_position = at
	return m


func test_walks_each_man_his_own_gait_from_chatgpts_takes() -> void:
	var was: bool = Settings.library_motion
	Settings.library_motion = true
	holder = _ground()
	await physics_frames(2)
	Try.set_on(&"walks", true, false)
	var men: Array[HumanBody] = []
	for i in 8:
		men.append(_man(holder, "try_walker_%d" % i, Vector3(i * 1.5 - 6.0, 0.05, 0.0)))
	await physics_frames(3)
	var walks := {}
	var foot_low := INF
	var foot_high := -INF
	for k in 150:
		for m in men:
			m.walk_to(m.global_position + Vector3(0, 0, -20), 1.4, 1.0 / 60.0)
		await physics_frames(1)
		if k > 40:
			for m in men:
				for side: StringName in [&"foot_l", &"foot_r"]:
					var f: Node3D = m.visuals.get(side) if "visuals" in m else null
					if f != null:
						foot_low = minf(foot_low, f.global_position.y)
						foot_high = maxf(foot_high, f.global_position.y)
	for m in men:
		check(m._lib != null and String(m._lib.move).begins_with("try_gaits/walk_"), "%s walks one of ChatGPT's walks (%s)" % [m.person_id, m._lib.move if m._lib else &""])
		check(not m.limp and not m.prone, "%s is on his feet" % m.person_id)
		check(m.global_position.z < -1.5, "%s covered ground (%.1f m)" % [m.person_id, -m.global_position.z])
		if m._lib:
			walks[m._lib.move] = true
	check(walks.size() >= 3, "eight men, at least three different walks (%d: %s)" % [walks.size(), walks.keys()])
	if foot_low < INF:
		check(foot_low > -0.08 and foot_high < 0.6, "their boots stay by the ground (%.2f to %.2f m)" % [foot_low, foot_high])
	var first: StringName = men[0]._lib.move
	for k in 90:
		for m in men:
			m.walk_to(m.global_position + Vector3(0, 0, -20), 3.6, 1.0 / 60.0)
		await physics_frames(1)
	var runs := {}
	for m in men:
		check(m._lib != null and String(m._lib.move).begins_with("try_gaits/run_"), "%s runs one of ChatGPT's runs (%s)" % [m.person_id, m._lib.move if m._lib else &""])
		check(not m.limp and not m.prone, "%s still up at a run" % m.person_id)
		if m._lib:
			runs[m._lib.move] = true
	check(runs.size() >= 2, "more than one run among them (%s)" % [runs.keys()])
	# The same man, the same walk: made again, he picks what he picked.
	var again := _man(holder, "try_walker_0", Vector3(8.0, 0.05, 0.0))
	await physics_frames(3)
	check_eq(again._lib.own.get(&"walk"), men[0]._lib.own.get(&"walk"), "a man's walk is his id's, every time")
	check_eq(men[0]._lib.own.get(&"walk"), first, "(the walk he walked)")
	# A gun out is the library's gun walk still; the switch off, the library's own pool.
	Try.set_on(&"walks", false, false)
	await physics_frames(2)
	for m in men:
		check(not String(m._lib.own.get(&"walk", &"walk")).begins_with("try_gaits/"), "off: %s is back on the library's walk" % m.person_id)
	Settings.library_motion = was


func test_walks_the_takes_load_whole() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TryGaits.MANIFEST))
	var clips: Dictionary = d.get("clips", {})
	check_eq(clips.size(), 10, "five walks, five runs")
	check(String(d.get("credit", "")).contains("NVIDIA Open Model License"), "the manifest carries the licence line")
	for k: String in clips:
		var c := MotionClip.load_clip(StringName(TryGaits.DIR + k))
		check(c != null and c.loop and c.kind == &"gait" and c.frames.size() > 15, "%s loads as a looped gait" % k)
		if c == null:
			continue
		check(c.stride > 1.0 and c.stride < 2.6, "%s has a stride (%.2f m)" % [k, c.stride])
		var first: Dictionary = c.frames[0]
		var last: Dictionary = c.frames[-1]
		check_eq(first.size(), 15, "%s: fifteen joints (the head's left to his pose)" % k)
		var seam := 0.0
		for sid: StringName in first:
			seam = maxf(seam, (first[sid] as Quaternion).angle_to(last[sid]))
		check(seam < 0.001, "%s closes on its first frame" % k)
		# Knees bend one way only, as the game's rig's (the conversion's check).
		for fr: Dictionary in c.frames:
			for sid: StringName in [&"shin_l", &"shin_r"]:
				if (fr[sid] as Quaternion).x >= 0.06:
					check(false, "%s: a knee never bends forward" % k)


## The thumb's middle joint each frame for `seconds` after the hammer's thumbed back.
func _thumb_after_cocking(seconds: float) -> Array:
	var out := []
	vm.cock_press()
	for i in int(seconds * 60.0):
		vm._physics_process(1.0 / 60.0)
		vm._process(1.0 / 60.0)
		out.append((vm.hand.held.fingers["thumb"][1] as Node3D).quaternion)
	return out


func test_fps_the_thumb_comes_off_the_hammer_on_chatgpts_path_and_ends_at_the_games() -> void:
	_gun()
	_step(0.2)
	var own := _thumb_after_cocking(1.5)
	check(vm.state.hammer == RevolverState.Hammer.FULL_COCK, "the game's own hammer is back")
	cam.queue_free()
	await physics_frames(2)
	Try.set_on(&"fps", true, false)
	_gun()
	_step(0.2)
	var tried := _thumb_after_cocking(1.5)
	check(vm._try_gesture != null, "on: the gesture's there")
	var off := 0.0
	for i in own.size():
		off = maxf(off, rad_to_deg((own[i] as Quaternion).angle_to(tried[i])))
	check(off > 3.0, "the thumb takes another path back (%.1f degrees off the game's at most)" % off)
	check(rad_to_deg((own[-1] as Quaternion).angle_to(tried[-1])) < 0.5, "and rests where the game rests it")
	check(vm._try_gesture.clock < 0.0, "the path has run out")
	check(vm.state.hammer == RevolverState.Hammer.FULL_COCK, "the mechanism is the game's either way")
	Try.set_on(&"fps", false, false)


func test_fps_the_thumbs_reshape_moves_only_the_thumbs_skin() -> void:
	# A stand-in arm: a ring of points round the last thumb bone, and a few on the hand.
	var names := ["forearm_r", "hand_r", "finger_thumb_r_0", "finger_thumb_r_1", "finger_thumb_r_2"]
	var rest := Transform3D(Basis.from_euler(Vector3(0.3, 0.2, -0.4)), Vector3(-0.04, 0.02, 0.01))
	var rests := {"finger_thumb_r_2": rest}
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in 24:
		var a := TAU * i / 8.0
		var out := Vector3(cos(a), 0.0, sin(a))
		verts.append(rest * (out * 0.009 + Vector3(0.0, -0.004 - 0.006 * (i / 8), 0.0)))
		norms.append(rest.basis * out)
		bones.append_array([4, 3, 0, 0])
		weights.append_array([0.8, 0.2, 0.0, 0.0])
	for i in 6:
		verts.append(Vector3(0.01 * i, 0.0, 0.08))
		norms.append(Vector3.UP)
		bones.append_array([1, 0, 0, 0])
		weights.append_array([1.0, 0.0, 0.0, 0.0])
	var idx := PackedInt32Array()
	for i in 10:
		idx.append_array([i * 3 % 30, (i * 3 + 1) % 30, (i * 3 + 2) % 30])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var made := TryThumb.reshaped(mesh, names, rests, "r")
	check(made != mesh, "a new mesh")
	check(TryThumb.reshaped(mesh, names, rests, "r") == made, "made once")
	var got: PackedVector3Array = made.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var w: PackedFloat32Array = made.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
	var kept: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var moved := 0.0
	var slimmer := 0
	for i in 24:
		moved = maxf(moved, got[i].distance_to(verts[i]))
		var before: Vector3 = rest.affine_inverse() * verts[i]
		var after: Vector3 = rest.affine_inverse() * got[i]
		if absf(after.x) <= absf(before.x) + 0.00001:
			slimmer += 1
		check(absf(w[4 * i] + w[4 * i + 1] - 1.0) < 0.01 or i > 0, "the thumb's weights still add up")
	check(moved > 0.0005 and moved < 0.006, "the thumb's skin is reshaped by millimetres (%.1f mm at most)" % (moved * 1000.0))
	check_eq(slimmer, 24, "slimmer across, every point")
	var hand_moved := 0.0
	for i in range(24, 30):
		hand_moved = maxf(hand_moved, got[i].distance_to(verts[i]))
	check(hand_moved < 0.000001, "the hand's skin is left alone")
	check(kept[0].is_equal_approx(verts[0]), "and the shared mesh is as it was")
	check(TryThumb.reshaped(mesh, ["hand_r"], {}, "r") == mesh, "a hand with no thumb bones is handed back")
	var cloth := ShaderMaterial.new()
	cloth.shader = load(HeldHand.CLOTH_SHADER) as Shader
	var folded := TrySleeve.folded(cloth, true)
	check(folded != cloth and folded.shader.resource_path == TrySleeve.SHADER, "the sleeve's folds: the try shader on a copy")
	check(folded.get_shader_parameter("linen") == true, "a cuff's folds are the linen's")


func _bruises(m: HumanBody) -> Array:
	var out := []
	for d: Node in m.find_children("*", "Decal", true, false):
		if d.is_in_group(TryGore.GROUP):
			out.append(d)
	return out


func test_gore_the_games_bruise_ages_through_chatgpts_colours_and_is_gone_in_a_week() -> void:
	holder = _ground()
	await physics_frames(2)
	# Off: the blow is the game's and so is its bruise.
	var plain := _man(holder, "try_plain", Vector3(0, 0, 0))
	await physics_frames(3)
	var harm_off := plain.take_blow(null, 40.0, plain.global_position + Vector3(0.0, 1.2, 0.12))
	check(_bruises(plain).is_empty(), "off: no bruise is ours")
	var wounds_off: int = plain.physiology.wounds
	# On: the same blow, the same harm and record; only the bruise's colour is ChatGPT's.
	Try.set_on(&"gore", true, false)
	var m := _man(holder, "try_bruised", Vector3(3, 0, 0))
	await physics_frames(3)
	var harm_on := m.take_blow(null, 40.0, m.global_position + Vector3(0.0, 1.2, 0.12))
	check_eq(Array(harm_on), Array(harm_off), "the blow's harm is the game's either way")
	check_eq(m.physiology.wounds, wounds_off, "and so is its record")
	var marks := _bruises(m)
	check_eq(marks.size(), 1, "one bruise for one blow")
	if marks.is_empty():
		Try.set_on(&"gore", false, false)
		return
	var d := marks[0] as Decal
	var own: Color = d.get_meta(&"try_own")
	check(d.modulate.r > d.modulate.b and d.modulate.a < own.a, "at once: a red flush, faint (%s)" % d.modulate)
	var seen := {}
	for stage: Array in [[9.0, "blue-black"], [80.0, "green"], [110.0, "yellow"], [170.0, "gone"]]:
		TryGore.age(float(stage[0]) - float(d.get_meta(&"try_age_h")))
		seen[stage[1]] = d.modulate
	var dark: Color = seen["blue-black"]
	check(dark.b > dark.g and dark.a > 0.9 * own.a, "by nine hours it's blue-black and full (%s)" % dark)
	check((seen["green"] as Color).g > (seen["green"] as Color).b and (seen["green"] as Color).g > dark.g, "green on the fourth day (%s)" % seen["green"])
	check((seen["yellow"] as Color).r > (seen["yellow"] as Color).b * 2.0 and (seen["yellow"] as Color).a < dark.a, "yellow and fading on the fifth")
	check((seen["gone"] as Color).a < 0.001, "gone in a week")
	# ChatGPT's ramp, as its lab has it: a full blow's purple by nine hours, nothing at 168.
	check(absf(TryGore.tone(42.0, 9.0).y - 0.81) < 0.001 and TryGore.tone(42.0, 168.0) == Vector4.ZERO, "the ramp's numbers are ChatGPT's")
	Try.set_on(&"gore", false, false)
	check(d.modulate == own, "off again: the bruise is the game's colour")
