extends TestCase
## The opening re-timed (#1869; docs/missions/the-sheriff.md, config/moments/the_sheriff.json): ten in
## the morning at Harlan's homestead with a few small things to do, the shot down the East Road as he
## sets out (a real report placed in the world: heard, and the look key's to turn to), the sheriff on
## the one road to town (Sean, 2026-12-11: the homestead's single track joins the East Road), and town
## by about noon on a straight run.

const DATA := "res://config/moments/the_sheriff.json"

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	Notebook.forced = true  # (its entries written as in play: a test's run has no --mission)


func after_each() -> void:
	Input.action_release(&"look_noise")
	Notebook.forced = null
	StoryState.clear()
	Input.action_release(&"interact")
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA))


func _start() -> SheriffOnRoad:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var m := Moment.start_named(&"the_sheriff", valley, null, {"pace": 0.1}) as SheriffOnRoad
	await physics_frames(10)
	return m


func _put(p: Player, at: Vector3, facing: Vector3) -> void:
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var to := facing - at
	p.rotation.y = atan2(-to.x, -to.z)


## The point `m` metres along a polyline from its start.
func _along(line: PackedVector2Array, m: float) -> Vector2:
	var left := m
	for i in line.size() - 1:
		var seg := line[i].distance_to(line[i + 1])
		if left <= seg:
			return line[i].lerp(line[i + 1], left / seg)
		left -= seg
	return line[-1]


func _near_line(line: PackedVector2Array, c: Vector2) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(c, line[i], line[i + 1]).distance_to(c))
	return best


## Sean, 2026-12-11: one road. The shortest way from Harlan's door to town passes him, and no road
## leaves the homestead but his track.
func test_the_sheriff_is_on_the_one_road_to_town() -> void:
	var l := ValleyLayout.main()
	var home := l.place_at("harlan_homestead")
	var site := l.place_at("opening_site")
	var j := ValleyRoads.make(l).journey(home, l.place_at("town"))
	check(not j.is_empty(), "a way by road from his place to town")
	if j.is_empty():
		return
	var near := _near_line(j.points, site)
	check(near < 10.0, "the shortest walk to town passes within 10 m of the sheriff (%.1f m; by %s)" % [near, j.roads])
	check_eq(String(j.roads[0]) if not j.roads.is_empty() else "", "harlan_ford_path", "out by his track")
	var out: Array[String] = []
	for r: Dictionary in l.data.get("roads", []):
		var line := l.road_line(String(r.id))
		if line.size() > 1 and (line[0].distance_to(home) < 30.0 or line[-1].distance_to(home) < 30.0):
			out.append(String(r.id))
	check_eq(out, ["harlan_ford_path"] as Array[String], "his track is the only road from his place")


## A straight run (a minute's jobs at home, the walk down, the minutes with him, the carry in, the
## doctor) lands at the doctor's about noon (#1869: the afternoon is day 1's supply run).
func test_town_by_about_noon_on_a_straight_run() -> void:
	var d := _data()
	var l := ValleyLayout.main()
	var roads := ValleyRoads.make(l)
	var home := l.place_at("harlan_homestead")
	var site := l.place_at("opening_site")
	var track := float(roads.journey(home, site).get("length", 0.0))
	var town := float(roads.journey(site, l.place_at("town")).get("length", 0.0))
	check(track > 250.0 and town > 300.0, "the legs measured (%.0f m down the track, %.0f m in)" % [track, town])
	var walk := (load("res://config/movement/middle.tres") as PlayerTuning).walk_speed
	var hour_s := Physiology.new().tuning.game_hour_seconds
	var at := float(d.hour) + SheriffOnRoad.straight_run_hours(d, track, town, walk, hour_s)
	check(at > 11.6 and at < 12.4, "at the doctor's about noon (%02d:%02d)" % [int(at), int(fmod(at, 1.0) * 60.0)])
	check(float(d.hour) >= 9.5 and float(d.hour) <= 10.5, "the morning starts mid-morning (%.2f)" % float(d.hour))


func test_ten_in_the_morning_at_home_and_the_sheriff_standing_on_the_road() -> void:
	var m := await _start()
	check(m != null, "the scene starts in the valley")
	if m == null:
		return
	var p := m.player()
	var home := ValleyLayout.main().place_at("harlan_homestead")
	check(Vector2(p.global_position.x, p.global_position.z).distance_to(home) < 20.0, "you start at your place")
	check(not m.home_spot("wash").is_empty(), "his cabin's basin is there")
	check_near(m.clock().time_of_day, float(_data().hour), 0.05, "at ten")
	check_eq(String(m.state), "home", "at home: no shot yet")
	check(not m.shot and m.sheriff != null and not m.sheriff.limp, "the sheriff's up, on the road")
	check(m.horse != null and m.horse.global_position.distance_to(m.site) < 12.0, "his horse by him")
	check(await wait_until(func() -> bool: return StoryState.has_fact("note.home"), 60 * 2), "his shopping list in the notebook")
	var w: Array = StoryState.when.get("note.home", [1, -1.0])
	check(absf(float(w[1]) - float(_data().hour)) < 0.1, "written at ten, not the clock's noon before the act set it (%.2f)" % float(w[1]))
	check(not StoryState.has_fact("note.road"), "nothing about a shot yet")
	await physics_frames(60 * 3)
	check(not m.sheriff.limp, "still standing a few seconds on (%s)" % m.state)


func test_the_morning_s_jobs() -> void:
	var m := await _start()
	var p := m.player()
	var shown: Array[String] = []
	p.wounds.shown.connect(func(text: String) -> void: shown.append(text))
	for id: String in ["wash", "trunk", "stove"]:
		var spot := m.home_spot(id)
		check(not spot.is_empty(), "%s's in the cabin" % id)
		if spot.is_empty():
			continue
		_put(p, spot.at, spot.look)
		await physics_frames(3)
		check(m.claims_use(p), "E by the %s is the job's" % id)
		Input.action_press(&"interact")
		await physics_frames(2)
		Input.action_release(&"interact")
		await physics_frames(2)
		check(m.chores.has(id), "%s done" % id)
	check(shown.any(func(x: String) -> bool: return x.contains("coffee")), "the coffee's line (%s)" % [shown])
	check_eq(String(m.state), "home", "jobs don't fire the shot")


func test_the_shot_heard_from_the_track() -> void:
	var m := await _start()
	var p := m.player()
	var l := ValleyLayout.main()
	var track := l.road_line("harlan_ford_path")
	var shot_m := float((_data().home as Dictionary).shot_m)
	# Down your track till you're in its reach (set out for town), looking down it.
	var at := Vector2.ZERO
	for i in 40:
		at = _along(track, 20.0 + i * 5.0)
		if Vector2(m.site.x, m.site.z).distance_to(at) <= shot_m - 2.0:
			break
	var ground := m._ground(at.x, at.y)
	var away := Vector3(at.x - (m.site.x - at.x), ground + 1.6, at.y - (m.site.z - at.y))
	_put(p, Vector3(at.x, ground, at.y), away)  # (your back to it: heard, not seen)
	check(await wait_until(func() -> bool: return m.shot, 30), "the shot as you set out (%s)" % m.state)
	await physics_frames(5)
	check(m.shot_at.distance_to(m.site) < 8.0, "fired on the East Road by him")
	var heard := Vector2(m.shot_at.x, m.shot_at.z).distance_to(at)
	check(heard < DeedWatch.GUNSHOT, "inside a shot's reach (%.0f m)" % heard)
	check(p.noise_look.has_target() and p.noise_look.at.distance_to(m.shot_at) < 1.0 and p.noise_look.kind == &"gunshot",
		"the look key has it to turn to (%s, %s)" % [p.noise_look.heard, p.noise_look.kind])
	check(Cues.told("shot"), "told where it came from")
	await physics_frames(60 * 10)
	check(p.noise_look.has_target(), "still there to turn to 10 s on, the cue read (#1869's critic held Tab after it)")
	var off := func() -> float:
		var to := m.shot_at - p.camera.global_position
		return rad_to_deg(Vector2(-p.camera.global_basis.z.x, -p.camera.global_basis.z.z).angle_to(Vector2(to.x, to.z)))
	var before := absf(off.call())
	Input.action_press(&"look_noise")
	await physics_frames(60 * 3)
	var held := absf(off.call())
	Input.action_release(&"look_noise")
	check(before > 120.0 and held < 15.0, "Tab held: the view turns to it (%.0f deg off, then %.0f)" % [before, held])
	check(StoryState.get_fact("sheriff.shot") == true, "the story knows")
	check(await wait_until(func() -> bool: return StoryState.has_fact("note.road"), 60 * 2), "the notebook: go and see")
	await physics_frames(30)
	check(m.sheriff.limp and m.phys.is_conscious(), "he's down, and with it")
	check(m.phys.total_bleed_rate() > 1.0, "bleeding fresh (%.2f ml/s)" % m.phys.total_bleed_rate())
	check(m.phys.blood_loss() < 0.08, "fresh shot: little lost yet (%.3f)" % m.phys.blood_loss())
	check_eq(String(m.state), "road", "on the road now")


func test_lingering_at_home_the_shot_comes_anyway() -> void:
	var m := await _start()
	(m.data.home as Dictionary).home_s = 1.0
	check(await wait_until(func() -> bool: return m.shot, 60 * 3), "after a while at home, the shot")
	check(m.player().global_position.distance_to(m.site) > 250.0, "heard from home")


## The end card at the doctor's ("any key: go on", #1845) goes with a key: the blind critic's run (#1869)
## pressed Space, Enter, E and W at it and it stayed.
func test_the_end_card_goes_on_a_key() -> void:
	var m := await _start()
	var p := m.player()
	_put(p, m._sheriff_at() + Vector3(1.0, 0, 0.6), m._sheriff_at())
	check(await wait_until(func() -> bool: return m.asked, 60 * 8), "he asks")
	_put(p, m.horse.global_position + Vector3(1.5, 0, 0), m.horse.global_position)
	await physics_frames(2)
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	check(m.taken, "E by his horse: taken in")
	check(await wait_until(func() -> bool: return m.done, 60 * 60), "the doctor takes him (%s)" % m.state)
	check(await wait_until(func() -> bool: return m._card_hint != null and m._card_hint.visible, 60 * 20), "the end card waits for a key")
	await physics_frames(70)
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = down
		Input.parse_input_event(ev)
		await physics_frames(3)
	check(not m.card_up(), "Space: it goes (%s)" % [m.timeline.slice(-3)])


## As in the game (#1869): an act in a bare SubViewport (main.tscn's GameViewport gets no input events)
## still has its waiting card put away by a key: the window's input reaches it.
func test_a_card_in_the_game_s_viewport_goes_on_a_key() -> void:
	holder = Node.new()
	add_child(holder)
	var vp := SubViewport.new()
	holder.add_child(vp)
	var act := Act.new()
	vp.add_child(act)
	act.card("A card.", 0.1, true)
	for i in 90:
		act.card_step(1.0 / 60.0)
		await physics_frames(1)
	check(act.card_up(), "up, waiting for a key")
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = down
		Input.parse_input_event(ev)
		await physics_frames(2)
	check(not act.card_up() and act.card_keyed, "Space: it goes")
