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
