extends TestCase
## The dev bridge (src/debug/dev_bridge.gd): commands over a local socket, one JSON line back each,
## in order, and the game does what they say.

const TEST_PORT := 18737

var holder: Node
var street: Node3D
var bridge: DevBridge


func before_each() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	street = load("res://scenes/test_street.tscn").instantiate()
	holder.add_child(street)
	await process_frames(3)
	bridge = DevBridge.new()
	bridge.main = holder
	bridge.port = TEST_PORT
	bridge.labs_dir = "res://tests/labs"
	holder.add_child(bridge)
	await process_frames(2)


func after_each() -> void:
	Settings.autosave = false
	holder.queue_free()
	await process_frames(2)


## Send lines, wait for one answer each.
func _ask(lines: Array[String], timeout_frames := 60 * 30) -> Array[Dictionary]:
	var peer := StreamPeerTCP.new()
	peer.connect_to_host("127.0.0.1", TEST_PORT)
	for i in 60:
		peer.poll()
		if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			break
		await process_frames(1)
	peer.put_data(("\n".join(lines) + "\n").to_utf8_buffer())
	var text := ""
	var out: Array[Dictionary] = []
	for i in timeout_frames:
		await process_frames(1)
		peer.poll()
		var n: int = peer.get_available_bytes()
		if n > 0:
			text += peer.get_utf8_string(n)
		while "\n" in text:
			out.append(JSON.parse_string(text.get_slice("\n", 0)))
			text = text.substr(text.find("\n") + 1)
		if out.size() >= lines.size():
			break
	peer.disconnect_from_host()
	return out


func test_without_the_flag_there_is_no_bridge() -> void:
	check(DevBridge.maybe_start(holder) == null, "the game doesn't open a port unless asked")


func test_commands_answer_in_order_and_move_you() -> void:
	var replies := await _ask(["ping", "goto 3 0.1 -9 90", "read player", "nonsense", "time 17.5", "wait 0.5"])
	check_eq(replies.size(), 6, "one answer a command")
	check(replies[0].ok, "ping")
	var player: Player = street.get_node(^"Player")
	check(player.global_position.distance_to(Vector3(3, 0, -9)) < 0.3, "goto put you there (%s)" % player.global_position)
	check_eq(int(replies[1].facing), 90, "facing east")
	check_eq(replies[2].player.weapon, "revolver put away, 5 loaded, 24 on the belt, hammer down", "read player says what's in your hands")
	check(not replies[3].ok and "no such command" in String(replies[3].error), "a bad command says so")
	check_eq(replies[4].clock, "17:30", "time sets the clock")
	check(float(replies[5].t) - float(replies[4].t) >= 0.49, "wait lets game time pass (%.2f s)" % (float(replies[5].t) - float(replies[4].t)))


## #1855: `read frame` says the frames drawn, a film's clock under Movie Maker (tools/playthrough.py).
## (Headless nothing is drawn, so here it's only there and Godot's own count.)
func test_read_frame_says_frames_drawn() -> void:
	var replies := await _ask(["read frame"])
	check_eq(replies.size(), 1, "one answer")
	check(replies[0].frame.has("drawn"), "read frame has drawn: %s" % [replies[0].frame])
	check(int(replies[0].frame.drawn) <= Engine.get_frames_drawn(), "Godot's count of frames drawn")


## #1853: the critic's eyes and its relay's pause, over the socket.
func test_read_screen_and_pause() -> void:
	var player: Player = street.get_node(^"Player")
	var size := get_tree().root.size
	get_tree().root.size = Vector2i(960, 540)  # (headless, the window is a few pixels)
	player.wounds.say("Packed and bound.", 3.0, true)
	var replies := await _ask(["wait 0.3", "read screen", "pause on", "read screen", "pause off"])
	get_tree().root.size = size
	check_eq(replies.size(), 5, "one answer a command")
	var lines: Array = replies[1].screen.text
	# (#1845: lines stack under what's still being read, so the prompt may share its label with a man's call)
	check(lines.any(func(e: Dictionary) -> bool: return String(e.text).split("\n").has("Packed and bound.")), "the prompt is on screen: %s" % [lines])
	check(replies[2].paused and get_tree().paused == false, "pause answered (and was let go after)")
	check(float(replies[3].screen.t) - float(replies[2].screen_t) < 0.05, "no screen time passes paused")


func test_walk_draw_and_shoot() -> void:
	var replies := await _ask(["goto street_mid", "walk saloon_porch", "weapon revolver", "turn 180", "shoot 1", "events 50"])
	check(replies[1].arrived, "walked round to the saloon's porch (%s)" % str(replies[1].at))
	check(replies[2].ok and String(replies[2].weapon).begins_with("revolver in hand"), "drew the revolver")
	check_eq(int(replies[4].fired), 1, "one shot")
	check(replies[5].events.any(func(e: Dictionary) -> bool: return e.text == "you fired"), "and the log has it")


## `walk X Z` routes as `walk PLACE` does: from the street into the store's aisle, up its steps and
## through its door (straight at it, it walked into the store's front; the D+ playtest's walks
## stopped on chairs and posts).
func test_walk_to_a_point_routes_round_what_is_in_the_way() -> void:
	# Inside the store, between its door and its aisle: straight from the street is its front wall.
	var inside := bridge._places().at(&"store_door").lerp(bridge._places().at(&"store_aisle"), 0.45)
	var replies := await _ask(["goto street_mid", "walk %.2f %.2f" % [inside.x, inside.z]], 60 * 60)
	check(replies[1].arrived, "walked into the store (%s)" % str(replies[1]))
	check(int(replies[1].get("legs", 0)) > 1, "by a route, not straight (%s legs)" % replies[1].get("legs"))


## A run ends where it was sent, not 1.1-1.4 m on (the second D+ playtest slid on after "arrived"),
## and it answers once you've stopped.
func test_a_run_stops_where_it_was_sent() -> void:
	var to := bridge._places().at(&"street_mid") + Vector3(9.0, 0.0, 0.0)
	var replies := await _ask(["goto street_mid", "walk %.2f %.2f run" % [to.x, to.z], "wait 1", "read player"], 60 * 60)
	check(replies[1].arrived, "ran there (%s)" % str(replies[1]))
	var at := Vector3(float(replies[1].at[0]), 0.0, float(replies[1].at[2]))
	var flat := Vector2(at.x - to.x, at.z - to.z).length()
	check(flat < 0.7, "and stopped there (%.2f m off)" % flat)
	var player: Player = street.get_node(^"Player")
	check(player.global_position.distance_to(Vector3(at.x, player.global_position.y, at.z)) < 0.1, "and stays (%s)" % player.global_position)
	check(replies[1].has("crouching"), "it says whether you're crouched")


## A broken gun arm: the gun won't come out, and you're told why (the second D+ playtest's `weapon
## revolver` answered ok: false and nothing more).
func test_a_gun_you_cant_hold_says_why() -> void:
	var player: Player = street.get_node(^"Player")
	player.wounds.physiology.broken[&"humerus_r"] = true
	var replies := await _ask(["weapon revolver", "shoot 1", "events 10"])
	check(not replies[0].ok, "it doesn't come out")
	check(String(replies[0].get("why", "")).contains("broken upper arm"), "and says why (%s)" % str(replies[0]))
	check(String(replies[1].get("why", "")).contains("broken upper arm"), "shoot says why too (%s)" % str(replies[1]))
	check(replies[2].events.any(func(e: Dictionary) -> bool: return e.kind == "screen" and "can't hold the gun" in String(e.text)),
			"and the screen's line is in the events (%s)" % str(replies[2].events))


## `look PERSON [PART]` faces that part of him and says what's in the line and what of him you can
## see (#595: the D+ playtest's sights were on posts while the gang aimed at its head).
func test_look_at_a_man_says_what_you_can_see_of_him() -> void:
	var man := HumanBody.new()
	man.person_id = &"looked_at"
	street.add_child(man)
	var player: Player = street.get_node(^"Player")
	var spot := bridge._places().at(&"street_mid")
	man.global_position = spot + Vector3(6.0, 0.0, 0.0)
	await process_frames(3)
	var replies := await _ask(["goto street_mid", "look looked_at head", "look looked_at elbow"])
	check(replies[1].has("clear_to") and "head" in replies[1].clear_to, "his head's in plain view (%s)" % str(replies[1]))
	check(not replies[1].has("in_the_way"), "nothing in the way")
	check(player.camera.global_basis.z.dot(((man.parts[&"head"] as Node3D).global_position - player.camera.global_position).normalized()) < -0.99,
			"facing his head")
	check(not replies[2].ok, "a part he hasn't says so")
	# What's in the line says whether a ball gets through it, as Ballistics charges it: a board yes,
	# a post no (the third playtest's balls went through batwings `look` called "in the way").
	var says := {}
	for m: StructureMember in street.find_children("*", "StructureMember", true, false):
		if m.kind == &"glass" or says.size() >= 40:
			continue
		var c := (m as Node3D).global_position
		var from := c + Vector3(0.0, 0.0, 3.0)
		var q := PhysicsRayQueryParameters3D.create(from, c)
		q.exclude = [player.get_rid()]
		var hit := street.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.collider == m:
			var line := bridge._ball_through(m, hit.position, Vector3(0, 0, -1))
			says[line.begins_with("a ball goes through")] = line
	check(says.has(true) and says.has(false), "some it goes through, some stop it: %s" % str(says))


## Your "Drop it!" goes in the log (the D+ playtest's shouts read as doing nothing).
func test_a_shout_is_in_the_log() -> void:
	var replies := await _ask(["weapon revolver", "press shout", "events 5"])
	check(replies[2].events.any(func(e: Dictionary) -> bool: return e.kind == "shout" and "Drop it" in String(e.text)),
			"the shout is in the events (%s)" % str(replies[2].events))


func test_a_look_value_set_and_read_back() -> void:
	var replies := await _ask(["set env.glow_intensity 0.5", "get env.glow_intensity", "set day.exposure_night 0.6", "set settings.no_such_thing 1"])
	check(replies[0].ok and is_equal_approx(float(replies[1].value), 0.5), "an environment value set and read back")
	check(replies[2].ok and is_equal_approx(float((street.find_child("DayCycle", true, false) as DayCycle).config.exposure_night), 0.6),
			"a day cycle value set")
	check(not replies[3].ok, "a name that isn't there says so")


func test_a_lab_adds_its_own_commands() -> void:
	var replies := await _ask(["echo three gunmen", "later 0.5", "ping", "count", "help", "events 5"])
	check_eq(String(replies[0].get("said", "")), "three gunmen", "echo_lab's command answered from its own folder")
	check(float(replies[1].t) - float(replies[0].t) >= 0.49 and is_equal_approx(float(replies[1].waited), 0.5),
			"a lab's command can take game time")
	check(replies[2].ok, "a lab can't take the bridge's own ping")
	check_eq(int(replies[3].get("count", 0)), 3, "a second lab's command")
	check(replies[4].commands.any(func(l: String) -> bool: return l.begins_with("echo WORDS") and "(echo_lab)" in l),
			"help lists a lab's commands and whose they are")
	var labs: Dictionary = replies[4].labs
	check_eq(labs.echo_lab.commands, ["echo", "later"], "echo_lab's ping refused")
	check_eq(labs.greedy_lab.refused, ["echo", "ghost"], "greedy_lab's echo (taken) and ghost (no method) refused")
	check(String(labs.not_a_lab).begins_with("not loaded"), "a bridge.gd that isn't a BridgeLab is skipped")
	check(replies[5].events.any(func(e: Dictionary) -> bool: return e.kind == "echo"), "a lab writes to the event log")


func test_the_real_labs_load() -> void:
	# Every experiments/*/bridge.gd loads and keeps its commands (nothing refused).
	var b := DevBridge.new()
	b.main = holder
	b.port = TEST_PORT + 1
	holder.add_child(b)
	await process_frames(2)
	for lab: String in b._labs:
		check(b._labs[lab] is Array, "%s's commands all added (%s)" % [lab, b._labs[lab]])


## #607: `press reload` with no cartridges left answered fine and left "0 loaded", and with the gun
## put away too: now it says why, as the screen does.
func test_a_reload_that_does_nothing_says_why() -> void:
	var player: Player = street.get_node(^"Player")
	var replies := await _ask(["weapon revolver", "wait 1"])
	var gun := player.revolver()
	gun.state.belt = 0
	for i in gun.state.chambers.size():
		gun.state.chambers[i] = RevolverState.Chamber.EMPTY
	replies = await _ask(["press reload", "press holster", "wait 1", "press reload"])
	check(String(replies[0].get("why", "")).contains("out of cartridges"), "out of cartridges (%s)" % str(replies[0]))
	check(String(replies[3].get("why", "")).contains("put away"), "the gun put away (%s)" % str(replies[3]))


## #607: crouched behind the bar `look` said the line was clear and the shots went into its frieze:
## the ball leaves the barrel, a hand's width under your eye from the hip. `look` says what the
## barrel's line meets when it isn't what your eye's does.
func test_look_says_what_the_barrels_line_meets() -> void:
	var man := HumanBody.new()
	man.person_id = &"looked_at"
	street.add_child(man)
	var player: Player = street.get_node(^"Player")
	var spot := bridge._places().at(&"street_mid")
	man.global_position = spot + Vector3(6.0, 0.0, 0.0)
	await process_frames(3)
	var replies := await _ask(["goto street_mid", "weapon revolver", "wait 1", "look looked_at head"])
	var eye := player.camera.global_position
	# A rail across the line, its top just under your eye: the eye clears it, the barrel doesn't.
	var rail := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.1, 0.2, 3.0)
	cs.shape = bs
	rail.add_child(cs)
	street.add_child(rail)
	rail.global_position = eye + (Vector3(man.global_position.x, eye.y, man.global_position.z) - eye).normalized() * 1.0 + Vector3(0, -0.13, 0)
	await process_frames(3)
	replies = await _ask(["look looked_at head"])
	check(not replies[0].has("in_the_way"), "your eye's line is clear (%s)" % str(replies[0]))
	check(replies[0].has("from_the_barrel") and not String(replies[0].from_the_barrel).begins_with("clear"),
			"and the barrel's isn't (%s)" % str(replies[0]))


## A kick at nothing, and again: each answers what it did (#1116, the chaos playtest: the second miss
## was the same Dictionary as the first, so the bridge called it "busy" for as long as you missed).
func test_a_kick_after_a_miss_answers() -> void:
	var replies := await _ask(["goto 3 0.1 -9 90", "kick", "wait 3", "kick", "wait 3", "kick", "shove"])
	for i: int in [1, 3, 5, 6]:
		check(replies[i].get("ok", true) != false and String(replies[i].get("did", "")) != "",
				"%s answers what it did (%s)" % [["", "the kick", "", "the second", "", "the third", "a shove after"][i], replies[i]])


## The breaker's watch (#1167, the town gate's unreproduced "214 members broke"): a big break is
## logged with the last shot before it and where you stood.
func test_a_big_break_names_its_breaker() -> void:
	await _ask(["weapon revolver", "shoot 1"])
	for i in DevBridge.BIG_BREAK:
		Events.member_broken.emit(StringName("watch_test/m%d" % i))
	var replies := await _ask(["events 10"])
	var big: Array = replies[0].events.filter(func(e: Dictionary) -> bool: return e.kind == "big_break")
	check_eq(big.size(), 1, "one big_break line (%s)" % str(replies[0].events))
	if big.size() == 1:
		check("the last shot" in String(big[0].text) and "you at" in String(big[0].text), "with the shot and you (%s)" % big[0].text)


## #1865 (the hideout's retry, Enter: the bridge went with the scene, ~15 s with nothing listening):
## the game's bridge outlives a reload. Its scene gone, a ping is answered at once and other commands
## wait on the same connection; the new scene's main rebinds it and they're answered there.
func test_a_reload_keeps_the_connection() -> void:
	# The game's bridge lives under the root, not the scene: here, under the test, its main the scene.
	var b := DevBridge.new()
	b.main = holder
	b.port = TEST_PORT + 1
	b.labs_dir = "res://tests/labs"
	add_child(b)
	await process_frames(2)
	var peer := StreamPeerTCP.new()
	peer.connect_to_host("127.0.0.1", TEST_PORT + 1)
	var up := await wait_until(func() -> bool:
		peer.poll()
		return peer.get_status() == StreamPeerTCP.STATUS_CONNECTED, 60)
	check(up, "connected")
	await process_frames(2)
	# The scene goes (the reload frees it); the bridge stays.
	holder.queue_free()
	await process_frames(2)
	check(b.between_scenes(), "between scenes")
	peer.put_data("read player\nping\n".to_utf8_buffer())
	var text := [""]
	var read := func() -> Array:
		peer.poll()
		var n: int = peer.get_available_bytes()
		if n > 0:
			text[0] += peer.get_utf8_string(n)
		return Array(String(text[0]).split("\n", false)).map(func(l: String) -> Variant: return JSON.parse_string(l))
	var pinged := await wait_until(func() -> bool: return read.call().size() >= 1, 60)
	var got: Array = read.call()
	check(pinged and got[0].cmd == "ping" and got[0].get("loading", false), "the ping's answered at once, loading (%s)" % [got])
	check(peer.get_status() == StreamPeerTCP.STATUS_CONNECTED, "the connection's still open")
	# The new scene.
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	street = load("res://scenes/test_street.tscn").instantiate()
	holder.add_child(street)
	await process_frames(3)
	b.rebind(holder)
	var answered := await wait_until(func() -> bool: return read.call().size() >= 2, 60 * 10)
	got = read.call()
	check(answered and got[1].cmd == "read player" and got[1].ok, "the command sent meanwhile is answered in the new scene (%s)" % [got])
	check(b.player != null and b.player.is_inside_tree(), "the new scene's player")
	peer.disconnect_from_host()
	b.queue_free()
	await process_frames(2)


func test_a_headless_run_is_sized_as_asked() -> void:
	check_eq(DevBridge.headless_size(PackedStringArray(["--resolution", "1280x720"])), Vector2i(1280, 720), "--resolution W x H")
	check_eq(DevBridge.headless_size(PackedStringArray(["--resolution=800x600"])), Vector2i(800, 600), "--resolution=")
	check_eq(DevBridge.headless_size(PackedStringArray([])), Vector2i(960, 540), "the player's 960x540 by default")
