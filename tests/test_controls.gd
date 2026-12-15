extends TestCase
## The controls (#1868, Sean 2026-12-11): one key a verb. E only interacts, F kicks, V shoves; the
## test keys are off the bare letters; every prompt names a key that does what it says; and holding
## look_noise turns the view toward a loud sound you couldn't see (PlayerNoiseLook).

var world: Node3D
var player: Player


func before_each() -> void:
	world = Node3D.new()
	world.name = "Arena"
	get_tree().root.add_child(world)
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	b.add_child(shape)
	world.add_child(b)
	b.position = Vector3(0, -0.5, 0)


func after_each() -> void:
	for a: StringName in [&"look_noise", &"interact", &"shove", &"kick"]:
		Input.action_release(a)
	world.queue_free()
	await physics_frames(2)


func _player() -> void:
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	await physics_frames(10)


## The plain keys (no Ctrl) bound to each action.
func _keys(action: StringName) -> Array:
	var out := []
	for e in InputMap.action_get_events(action):
		var k := e as InputEventKey
		if k != null and not k.ctrl_pressed:
			out.append(k.physical_keycode)
	return out


func test_one_key_one_verb() -> void:
	check_eq(_keys(&"interact"), [KEY_E], "E is interact")
	check_eq(_keys(&"kick"), [KEY_F], "F kicks")
	check_eq(_keys(&"shove"), [KEY_V], "V shoves")
	check_eq(_keys(&"look_noise"), [KEY_TAB], "Tab looks toward a noise")
	# Nothing else on E, F or V (#1868: E meant three things).
	for action in InputMap.get_actions():
		if String(action).begins_with("ui_") or action in [&"interact", &"kick", &"shove"]:
			continue
		for k: int in _keys(action):
			check(k not in [KEY_E, KEY_F, KEY_V], "%s isn't on E, F or V" % action)
	# Nor one pad button for two of the player's verbs.
	var seen := {}
	for action in InputMap.get_actions():
		if String(action).begins_with("ui_"):
			continue
		for e in InputMap.action_get_events(action):
			var b := e as InputEventJoypadButton
			if b != null:
				check(not seen.has(b.button_index), "pad button %d: %s and %s" % [b.button_index, seen.get(b.button_index), action])
				seen[b.button_index] = action


func test_the_test_keys_are_off_the_bare_letters() -> void:
	var player_letters := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_C, KEY_E, KEY_F, KEY_V, KEY_Q, KEY_R, KEY_H,
			KEY_B, KEY_G, KEY_J]
	for action in InputMap.get_actions():
		var name := String(action)
		if not (name.begins_with("debug_") or name.begins_with("gunfight_") or action in [&"light_look",
				&"look_panel", &"movement_preset", &"reset_game"]):
			continue
		for e in InputMap.action_get_events(action):
			var k := e as InputEventKey
			if k == null:
				continue
			var letter := k.physical_keycode >= KEY_A and k.physical_keycode <= KEY_Z
			var digit := k.physical_keycode >= KEY_0 and k.physical_keycode <= KEY_9
			var bare := not k.ctrl_pressed
			check(not (bare and (letter or digit or k.physical_keycode in [KEY_BACKSPACE, KEY_SEMICOLON])),
					"%s isn't a bare %s" % [action, OS.get_keycode_string(k.physical_keycode)])
			check(not k.ctrl_pressed or k.physical_keycode not in player_letters, "%s: Ctrl + a player's key" % action)
	# And F1's help lists them.
	var help: String = load("res://src/debug/debug_overlay.gd").HELP
	for words: String in ["Kick: F", "Shove: V", "hold Tab", "Test keys with Ctrl", "K break", "9 movement"]:
		check(help.contains(words), "F1's help says %s" % words)


## Every prompt that names a key in the way the game's prompts do ("E: sit", "hold E", "Kick it: F",
## "(F)") names one bound to a player's action, and a kick or a shove is never said to be E.
func test_no_prompt_names_a_key_that_doesnt_do_it() -> void:
	var bound := {}
	for action in InputMap.get_actions():
		if String(action).begins_with("ui_"):
			continue
		for k: int in _keys(action):
			bound[k] = action
	var re := RegEx.create_from_string(
			"(?:^|[\"·(,]\\s*|\\b(?:[Hh]old|[Tt]ap|[Pp]ress)\\s)([A-Z])(?=(?::\\s|\\)|\\s(?:by|at|on|to)\\b))")
	var strings := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var files: Array[String] = []
	_files("res://src", ".gd", files)
	_files("res://config", ".json", files)
	var named := 0
	for path in files:
		if path.contains("/debug/"):
			continue  # (the bridge's own help names commands, not keys)
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var line := lines[i]
			if line.strip_edges().begins_with("#") or line.contains("\"_"):
				continue  # comments, and a config's notes (`_doc`)
			for s in strings.search_all(line):
				var text := s.get_string(1)
				for m in re.search_all(text):
					var key := OS.find_keycode_from_string(m.get_string(1))
					named += 1
					check(bound.has(key), "%s:%d names %s, bound to nothing: \"%s\"" % [path, i + 1, m.get_string(1), text.left(80)])
				var lower := text.to_lower()
				if (lower.contains("kick") or lower.contains("shove")) and (text.contains("hold E") or text.contains("Hold E")
						or text.contains("tap E") or text.contains("(E")):
					check(false, "%s:%d says E kicks or shoves: \"%s\"" % [path, i + 1, text.left(80)])
	check(named > 20, "the prompts were found (%d)" % named)


func _files(dir: String, ext: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_files(dir.path_join(d), ext, out)


# --- Looking toward a noise ------------------------------------------------------------------------

func _yaw_off(at: Vector3) -> float:
	var to := at - player.camera.global_position
	var fwd := -player.camera.global_basis.z
	return rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z)))


func test_held_the_view_turns_toward_a_shot_fired_behind_you() -> void:
	await _player()
	var shooter := Node3D.new()
	world.add_child(shooter)
	var behind := player.global_position + player.global_basis.z * 30.0 + player.global_basis.x * 6.0 + Vector3.UP * 1.4
	shooter.global_position = behind
	var before := absf(_yaw_off(behind))
	check(before > 150.0, "it's behind you (%.0f deg off)" % before)
	Events.shot_fired.emit(behind, Vector3.FORWARD, shooter)
	await physics_frames(2)
	check(player.noise_look.has_target(), "heard and kept (%s)" % player.noise_look.kind)
	# Not held: the view stays where it is (never on its own).
	await physics_frames(60)
	check_near(absf(_yaw_off(behind)), before, 0.5, "no key, no turn")
	# Held: it turns there, then closes in a little.
	Input.action_press(&"look_noise")
	await physics_frames(int(2.0 * 60.0))
	var after := absf(_yaw_off(behind))
	check(after < 6.0, "turned toward the shot (%.1f deg off)" % after)
	check(player.noise_look.zoom < 0.95, "and a slight zoom (%.2f)" % player.noise_look.zoom)
	Input.action_release(&"look_noise")
	await physics_frames(90)
	check_near(player.noise_look.zoom, 1.0, 0.01, "let go: the zoom goes")
	# Control back: turned away, it stays turned away.
	player.add_look(Vector2(90.0, 0.0))
	var away := _yaw_off(behind)
	await physics_frames(30)
	check_near(_yaw_off(behind), away, 0.5, "the view's yours again")


func test_what_you_see_or_make_or_hardly_hear_isnt_kept() -> void:
	await _player()
	var look := player.noise_look
	var ahead := player.camera.global_position - player.global_basis.z * 20.0
	Events.noise.emit(ahead, DeedWatch.GUNSHOT, &"gunshot", null)
	check(not look.has_target(), "a shot in front of you, in the open: seen")
	var behind := player.global_position + player.global_basis.z * 10.0
	Events.noise.emit(behind, DeedWatch.SPEECH, &"speech", null)
	check(not look.has_target(), "talk isn't loud enough")
	Events.noise.emit(behind, DeedWatch.GUNSHOT, &"gunshot", player)
	check(not look.has_target(), "your own shot")
	Events.noise.emit(player.global_position + player.global_basis.z * 200.0, DeedWatch.SHOUT, &"shout", null)
	check(not look.has_target(), "a shout too far off to hear")
	Events.noise.emit(behind, DeedWatch.SHOUT, &"shout", null)
	check(look.has_target(), "a shout behind you")
	await physics_frames(int((look.tuning.remember_s + 0.5) * 60.0))
	check(not look.has_target(), "forgotten after a few seconds")
	Input.action_press(&"look_noise")
	var yaw := player.global_rotation.y
	await physics_frames(30)
	check_near(player.global_rotation.y, yaw, 0.001, "nothing to look toward: the key does nothing")


func test_a_wall_in_the_way_hides_it_in_front_of_you() -> void:
	await _player()
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 4, 0.3)
	shape.shape = box
	wall.add_child(shape)
	world.add_child(wall)
	wall.global_position = player.global_position - player.global_basis.z * 4.0 + Vector3.UP * 2.0
	await physics_frames(3)
	Events.noise.emit(player.camera.global_position - player.global_basis.z * 12.0, DeedWatch.GUNSHOT, &"gunshot", null)
	check(player.noise_look.has_target(), "a shot behind the wall ahead: heard, not seen")


## #1873: a blind player looking for a map pressed M and the game went down. In a release build (the
## test keys off: Controls.set_debug_keys(false)) no test key has a key on it, and Ctrl + every
## letter and F2-F11 sets off none of their actions; the actions are still there for the code.
func test_a_release_build_has_no_test_keys() -> void:
	var was: bool = Controls.debug_keys
	Controls.set_debug_keys(false)
	var actions: Array[StringName] = Controls.debug_actions()
	check(actions.size() >= 20 and &"debug_blocks" in actions and &"debug_time_scale" in actions, "the test keys are known (%d)" % actions.size())
	for action in actions:
		check(InputMap.has_action(action), "%s is still an action" % action)
		for e in InputMap.action_get_events(action):
			check(not (e is InputEventKey), "%s has no key in a release build" % action)
	var fired := []
	var keys: Array = range(KEY_A, KEY_Z + 1) + [KEY_0, KEY_7, KEY_8, KEY_9, KEY_SEMICOLON, KEY_BACKSPACE]
	for k: int in keys:
		for ctrl in [true, false]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k as Key
			ev.ctrl_pressed = ctrl
			ev.pressed = true
			for action in actions:
				if InputMap.event_is_action(ev, action):
					fired.append("%s%s: %s" % ["Ctrl+" if ctrl else "", OS.get_keycode_string(k), action])
	for k: int in range(KEY_F2, KEY_F11 + 1):
		var ev := InputEventKey.new()
		ev.physical_keycode = k as Key
		ev.pressed = true
		for action in actions:
			if InputMap.event_is_action(ev, action):
				fired.append("%s: %s" % [OS.get_keycode_string(k), action])
	check(fired.is_empty(), "no key sets off a test key's action: %s" % [fired])
	Controls.set_debug_keys(was)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_M
	ev.ctrl_pressed = true
	check(InputMap.event_is_action(ev, &"debug_blocks") == was, "and back as they were")
	# And in a debug build, Ctrl+M and Ctrl+I (each a whole scene's reload) do nothing under the real look.
	var real: bool = Settings.real_look
	Settings.real_look = true
	check(not load("res://src/main/main.gd").old_look_key_reloads(), "under the real look Ctrl+M reloads nothing")
	Settings.real_look = real


## #1873: "Closer: kneel by his wound" was up 0.35 s and 1.25 s, pushed off by the lines after it. A
## line is up at least its floor (1.5 s, more for more words), even asked for less; pressed for room by
## newer lines it stays at least 1.5 s, and they wait till then.
func test_a_line_stays_up_long_enough_to_read() -> void:
	await _player()
	var w := player.wounds
	var short := "Closer: kneel by his wound"
	check(PlayerWounds.floor_s(short) >= 1.5, "a short line's floor %.2f s" % PlayerWounds.floor_s(short))
	check(PlayerWounds.floor_s("one") >= 1.5, "never under 1.5 s")
	check(PlayerWounds.floor_s(short + " and then hold E on it till it's packed") > PlayerWounds.floor_s(short), "longer for more words")
	w.hint(short, 0.3)
	var up := 0.0
	var seen := {}
	# Four more lines straight after it: the screen holds three; the first isn't pushed off.
	for i in 4:
		w.say("Line %d, said straight after." % i, 0.5)
	var t := 0.0
	while t < 12.0 and (seen.size() < 4 or w._message.text.contains(short)):
		if w._message.text.contains(short):
			up = t
		for i in 4:
			if w._message.text.contains("Line %d," % i):
				seen[i] = true
		await physics_frames(1)
		t += 1.0 / Engine.physics_ticks_per_second
	# Pressed for room it gives way at the least time, not before (its longer floor is kept while
	# there's room: below).
	check(up >= PlayerWounds.MIN_LINE_S - 0.05, "the hint up %.2f s pressed (least %.2f)" % [up, PlayerWounds.MIN_LINE_S])
	check_eq(seen.size(), 4, "each line after it was shown in its turn")
	w.clear_lines()
	var long := short + " and then hold E on it till it's packed"
	w.say(long, 0.3)
	up = 0.0
	t = 0.0
	while t < 12.0 and w._message.text.contains(long):
		up = t
		await physics_frames(1)
		t += 1.0 / Engine.physics_ticks_per_second
	check(up >= PlayerWounds.floor_s(long) - 0.05, "a line alone up %.2f s (its floor %.2f)" % [up, PlayerWounds.floor_s(long)])
	w.clear_lines()
