extends SceneTree
## Main Street's five quirks filmed in the valley (#2154), a short clip of each for Sean: the game's own TownQuirks
## doing them, the men stood where their day has them by the clock. A film's tool, not the game's.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/films/quirks.gd -- \
##       --clip=barrel|rail|bench|coffin|payday --region=bakery,18 --out=DIR [--size=960x540] [--fps=15] [--stills] [--skip=N]
##
## A session's own box holds a region (docs/layout/the-render-tools.md): bakery,18; saloon,26; jail,18; undertaker,18;
## general_store,20. Frames go to DIR/<clip>/00000.png at --fps of the game's time, nothing drawn between them, for
## ffmpeg; DIR/<clip>.json has each line said and its frame. `--stills` saves a frame a second.
## Untyped where it names the game's classes: -s scripts compile before the autoloads exist.

## clip: the day, the hour, who's where ([spot, do]), where you stand (off the thing, east/up/south; you're unseen).
const CLIPS := {
	"barrel": {"day": 5, "hour": 9.5, "men": {"baker": ["bakery_walk", "stand"], "townsman": ["barrel_look", "peer"]}},
	"rail": {"day": 5, "hour": 15.0, "men": {"rancher": ["saloon_walk", "stand"], "drifter": ["saloon_porch", "lean"]}},
	"bench": {"day": 5, "hour": 11.5, "men": {"town_drunk": ["jail_bench_e", "doze"], "drifter": ["jail_bench_w", "sit"], "loudmouth": ["jail_walk", "stand"]}},
	"coffin": {"day": 5, "hour": 10.0, "men": {"undertaker": ["undertaker_walk", "work"], "loudmouth": ["coffin_lean", "lean_on"]}},
	"payday": {"day": 8, "hour": 17.7, "men": {"storekeeper": ["store_walk", "stand"]}},
}

var clip := "barrel"
var out_dir := "build/quirks"
var size := Vector2i(960, 540)
var fps := 15
var stills := false
## The first N shots played but not drawn (a later one to draw again): --skip=N.
var skip := 0
var shots := 0
var warmed := false

var vp: SubViewport
var valley: Node3D
var cam: Camera3D
var clock: Node
var player: Node3D
var folk: Node
var q: RefCounted
var events: Node
var frame := 0
var said: Array = []
var from := Vector3.ZERO
var at := Vector3.ZERO
var follow: Node3D
var _drawn := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var v := a.substr(k.length() + 1)
		match k:
			"--clip": clip = v
			"--out": out_dir = v
			"--size": size = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
			"--fps": fps = int(v)
			"--stills": stills = true
			"--skip": skip = int(v)
	_run.call_deferred()


func say(what: String) -> void:
	print("RESULT %.0fs %s" % [Time.get_ticks_msec() / 1000.0, what])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("%s/%s" % [out_dir, clip])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/people/valley_folk.gd").murder_auto = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	vp = main.get_node(^"GameViewport")
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	valley = main.find_child("Valley", true, false)
	player = valley.get_node_or_null(^"Player")
	clock = valley.find_child("DayCycle", true, false)
	folk = get_first_node_in_group(&"valley_folk")
	events = root.get_node(^"Events")
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.fov = 48.0
	valley.add_child(cam)
	cam.current = true
	var c: Dictionary = CLIPS[clip]
	# The clip's men at their places all day, everybody else at home (each man is half a gigabyte drawn here).
	for p: Dictionary in folk.data.people:
		var id := String(p.id)
		if (c.men as Dictionary).has(id):
			p["day"] = [{"from": 0.0, "at": c.men[id][0], "do": c.men[id][1]}]
		elif p.has("day"):
			p["day"] = [{"from": 0.0, "in": p.get("home", "hotel"), "do": "home"}]
	folk._legs.clear()
	player.set_physics_process(false)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	player.visible = false
	for w in player.get(&"weapons"):
		w.visible = false
	player.global_position = Vector3(400.0, 40.0, 400.0)  # (far off: nobody's seen put at his place)
	cam.global_position = Vector3(400.0, 80.0, 400.0)
	clock.day = int(c.day)
	clock.set_time(float(c.hour))
	clock.set_physics_process(false)
	await _ticks(5)
	folk._look = 0.0
	await _ticks(60 * 3)
	# (Drawn, the game's own start sets the clock back to its morning after the first frames.)
	clock.day = int(c.day)
	clock.set_time(float(c.hour))
	folk._look = 0.0
	await _ticks(60 * 6)
	say("day %d, %.2f h" % [clock.day, clock.get("hour") if clock.get("hour") != null else -1.0])
	for n in main.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	for n in valley.find_children("*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	q = folk.quirks
	q.find()
	events.spoke.connect(func(who: Node, text: String) -> void:
		said.append({"frame": frame, "who": String(who.get(&"person_id")) if who.get(&"person_id") != null else "", "text": text})
		say("frame %d: %s" % [frame, text]))
	say("%s: the day set, %d men out" % [clip, folk.people.size()])
	await call("_" + clip)
	FileAccess.open("%s/%s.json" % [out_dir, clip], FileAccess.WRITE).store_string(JSON.stringify({"frames": frame, "fps": fps, "said": said}, " "))
	say("done: %d frames" % frame)
	quit()


func _ticks(n: int) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in n:
		await physics_frame


func _view(f: Vector3, t: Vector3, fov := 48.0) -> void:
	from = f
	at = t
	cam.fov = fov
	cam.global_position = f
	cam.look_at(t, Vector3.UP)


## You, unseen, stood there.
func _you(p: Vector3) -> void:
	player.global_position = p


## `secs` of it drawn, the camera easing to `to_from`/`to_at` if they're given, or kept on `follow`. `hooks`: {seconds:
## a call}, made when the clip gets there.
func _shoot(secs: float, to_from: Variant = null, to_at: Variant = null, hooks := {}) -> void:
	var n := int(secs * fps)
	var step := 60 / fps
	shots += 1
	var drawn := shots > skip
	if not drawn:
		pass
	elif not warmed:
		warmed = true
		# The first frames compile their shaders and fill the light's history.
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 6:
			await process_frame
		say("warm")
	else:
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 3:
			await process_frame
	var done := {}
	for i in n:
		var t := float(i) / fps
		for h: float in hooks:
			if t >= h and not done.has(h):
				done[h] = true
				(hooks[h] as Callable).call()
		await _ticks(step - 1)
		if follow != null and is_instance_valid(follow):
			at = at.lerp(follow.global_position + Vector3.UP * 1.1, 0.25)
		var k := smoothstep(0.0, 1.0, float(i) / maxf(n - 1.0, 1.0))
		cam.global_position = from if to_from == null else from.lerp(to_from, k)
		cam.look_at(at if to_at == null else at.lerp(to_at, k), Vector3.UP)
		if drawn and (not stills or i % fps == 0):
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s/%05d.png" % [out_dir, clip, frame])
		else:
			await physics_frame
		frame += 1
	say("shot to frame %d" % frame)


func _barrel() -> void:
	var b: Vector3 = q.barrel.global_position
	q._at.clear()
	_you(b + Vector3(9.0, 0.0, 9.0))
	_view(b + Vector3(-2.8, 1.6, 4.2), b + Vector3(-2.6, 0.95, -0.6), 48.0)
	await _shoot(7.0, b + Vector3(-1.9, 1.6, 3.9), b + Vector3(-1.7, 0.95, -0.6))
	_view(b + Vector3(-0.25, 2.0, 0.75), b + Vector3(0.0, 0.45, 0.0), 44.0)
	await _shoot(3.0, b + Vector3(-0.15, 1.75, 0.5))


func _coffin() -> void:
	var b: Vector3 = q.coffin.global_position
	_you(b + Vector3(9.0, 0.0, 9.0))
	_view(b + Vector3(-1.0, 1.75, 3.4), b + Vector3(-1.2, 0.6, -0.3), 54.0)
	await _shoot(8.0, b + Vector3(-0.75, 1.65, 3.2))


func _bench() -> void:
	var b: Vector3 = q.bench.global_position
	var seat: Vector3 = q.bench.place(&"east").seat_position()
	var man = folk.folk_man(&"drifter")
	# First Sarge by himself: the other two along the walk.
	_you(seat + Vector3(-0.3, -0.4, -1.25))
	_view(b + Vector3(-0.9, 1.25, -3.3), seat + Vector3(-0.3, 0.45, 0.0), 44.0)
	await _shoot(5.0)
	_you(b + Vector3(-10.0, 0.0, -8.0))
	_view(b + Vector3(2.0, 1.35, -3.8), b + Vector3(0.0, 0.6, 0.0), 46.0)
	var other = folk.folk_man(&"loudmouth")
	var mid = q.bench.place(&"middle")
	var sit = load("res://src/people/sit_chore.gd").new(other, mid)
	var brain = other.get_node(^"Brain")
	other.global_position = Vector3(mid.seat_position().x, man.global_position.y + 0.06, mid.seat_position().z - 0.34)
	other.reset_physics_interpolation()
	say("west %s, east %s" % [q.bench.place(&"west").seated == man, q.bench.place(&"east").seated])
	brain.chores = [sit]
	brain.post = load("res://src/people/seating.gd").spot(mid)
	brain.faces = load("res://src/people/seating.gd").faces(mid)
	brain.returning = false
	await _shoot(8.0)


func _rail() -> void:
	var r: Vector3 = q.rail.to_global(Vector3(2.7, 0.0, 0.0))
	_you(r + Vector3(-9.0, 0.0, 9.0))
	_view(r + Vector3(-5.5, 1.8, 10.5), r + Vector3(-0.5, 1.0, 0.0), 50.0)
	var bang := func() -> void: events.shot_fired.emit(r + Vector3(7.0, 1.2, 5.0), Vector3.UP, player)
	var chase := func() -> void: follow = q.bolted
	await _shoot(9.0, null, null, {1.0: bang, 2.6: chase})
	follow = null
	# His owner, out to look (nothing drawn till he's there).
	for i in 60 * 60:
		await physics_frame
		if String(q.owner.get("step", "")) == "look":
			break
	_view(r + Vector3(-4.2, 1.6, 4.6), r + Vector3(-1.9, 0.9, -0.6), 50.0)
	await _shoot(7.0)


func _payday() -> void:
	var pd: RefCounted = q.payday
	var h: Node3D = pd.dock_horse()
	for i in 60 * 40:  # (drawn, the street's still being laid while the clock runs)
		if h != null:
			break
		await physics_frame
		h = pd.dock_horse()
	if h == null:
		for e: Dictionary in pd.rule().late:
			say("no horse at the dock: on %s, into %.2f, %s stands %s" % [pd.on_now(), pd._into(), e, pd.stand_for(q.street(), e)])
		return
	# An hour on, what he leaves.
	clock.set_time(18.25)
	await _ticks(60 * 2)
	h = pd.dock_horse()
	var p := h.global_position
	_you(p + Vector3(8.0, 0.0, 8.0))
	_view(p + Vector3(3.9, 1.7, 4.3), p + Vector3(0.6, 1.2, -1.0), 54.0)
	await _shoot(7.0, p + Vector3(3.2, 1.7, 4.4))
	# Monday.
	_you(Vector3(400.0, 40.0, 400.0))
	cam.global_position = Vector3(400.0, 80.0, 400.0)
	clock.day = 10
	clock.set_time(8.5)
	await _ticks(60)
	var pile: Dictionary = pd.dung_at("general_store")[0]
	var at_pile := Vector3(pile.x, pile.y, pile.z)
	for i in 60 * 60:
		await physics_frame
		if pd.sweeping.has("chore") and pd.sweeping.chore.busy():
			break
	_you(at_pile + Vector3(8.0, -1.0, 8.0))
	_view(at_pile + Vector3(2.4, 1.0, 3.4), at_pile + Vector3(0.0, 0.5, 0.0), 48.0)
	await _shoot(9.0)
