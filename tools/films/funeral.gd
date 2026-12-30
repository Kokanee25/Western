extends SceneTree
## The funeral at dawn, filmed (#2163; hero film 3 of #2132's list): the sheriff's funeral on the cemetery hill
## in the valley (src/missions/funeral.gd, the game's own moment: the town's mourners, the coffin from the
## undertaker's, the preacher's words, the box lowered), staged at dawn for the film only (the game's is at ten:
## Sean's call 16 on #2250) and shot from cameras composed against the look bible: figures dark against the dawn,
## long shadows, the sun's dust. A film's tool, not the game's.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/films/funeral.gd -- \
##       --out=DIR [--size=1280x720] [--hour=5.1] [--shots=wide,prayer] [--stills] [--place] [--warm=10]
##       [--plan=tools/films/funeral.json] [--frames=DIR]
##
## The whole valley (the GPU runner): the moment as the game runs it, you on Church Lane below the church, so
## the bearers fetch the coffin at the undertaker's door and carry it up the lane on their shoulders with the
## town walking up (the `carry` shot is taken as they pass its mark), then the graveside shots through the
## service. Frames go to DIR/frames/00000.png on (30 a second of the game's time: two 60 Hz frames each),
## for `@encode DIR/frames DIR/funeral.mp4 30` (`--frames=` puts them elsewhere), a still of each shot's middle
## beside them; report.json says what was shot and when.
##
## A session's own box holds only a region of the valley, and the men are the heavy part (twelve mourners: 13 GB
## under lavapipe). For composing there:
##   ... -- --region=-100:-195/36 --region-men=wife+doctor+preacher+baron+foreman+townsman+loudmouth+undertaker+barkeep+miner+rancher+drifter \
##       --place --stills --size=640x360 --out=build/funeral
## `--place` stands the mourners at their places at once (you far off: the moment puts a man at his spot when
## you'd see neither him nor it; in a region the lane's walk stalls and the undertaker's shop is not there, so the
## box is the scene's plain one). `--stills` saves each shot's first and last frame only (DIR/<shot>_a.png, _b.png).
##
## The plan (tools/films/funeral.json): the shots in order, each {name, secs, from, at, fov, to_from, to_at, to_fov,
## cue}: `from`/`at` are [east, up, south] of the grave's middle on the ground (`"ground": true`: up is over the
## ground under that point, for a camera off the yard's level pad), the `to_` ones where a slow push ends. Cues:
## `carry` (the bearers within `within` m of `mark` on their way up), `gathered` (the coffin down, the mourners
## at their places), `service` (the preacher's begun), `lowering` (the box going down), `after` (it is down).
## Untyped where it names the game's classes: -s scripts compile before the autoloads exist.

var out_dir := "build/funeral"
var size := Vector2i(1280, 720)
var hour := 5.1
var only: PackedStringArray = []
var stills := false
var place := false
var warm := 10
var plan_path := "res://tools/films/funeral.json"
var frames_dir := ""

var plan := {}
var vp: SubViewport
var valley: Node3D
var cam: Camera3D
var clock: Node
var player: Node3D
var folk: Node
var moment: Node
var frame := 0
var report := {"shots": [], "notes": []}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var v := a.substr(k.length() + 1)
		match k:
			"--out": out_dir = v
			"--size": size = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
			"--hour": hour = float(v)
			"--shots": only = v.split(",")
			"--stills": stills = true
			"--place": place = true
			"--warm": warm = int(v)
			"--plan": plan_path = v
			"--frames": frames_dir = v
	_run.call_deferred()


func say(what: String) -> void:
	print("RESULT %.0fs %s" % [Time.get_ticks_msec() / 1000.0, what])
	(report.notes as Array).append("%.0fs %s" % [Time.get_ticks_msec() / 1000.0, what])


func _run() -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string(plan_path))
	if frames_dir == "":
		frames_dir = out_dir + "/frames"
	DirAccess.make_dir_recursive_absolute(out_dir)
	DirAccess.make_dir_recursive_absolute(frames_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	vp = main.get_node(^"GameViewport")
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	valley = main.find_child("Valley", true, false)
	player = valley.get_node_or_null(^"Player")
	clock = valley.find_child("DayCycle", true, false)
	cam = Camera3D.new()
	cam.name = "FilmCamera"
	cam.far = 4000.0
	valley.add_child(cam)
	cam.current = true
	await _tick(90)
	# Nothing of the grey box or the screen's own in the picture: the place posts and their names, the HUD.
	for n in main.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	for n in valley.find_children("*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	folk = get_first_node_in_group(&"valley_folk")
	if folk == null:
		say("no folk in this valley: nothing to film")
		quit(1)
		return
	# The clock stood at the film's hour for the whole of it (the game's day is 45 minutes: a walk up the lane
	# would be an hour of sun).
	clock.set_physics_process(false)
	# `wait_hour`: the gathering waits for the service's hour (ten: never, on this clock), so the coffin is carried
	# the whole way up and nobody is hurried; the `service` cue lets it begin.
	moment = load("res://src/moments/moment.gd").start_named(&"funeral", valley, valley.get_node_or_null(^"TownLife"), {"set_up": "1", "hour": str(hour), "wait_hour": true})
	if moment == null:
		say("the funeral did not start")
		quit(1)
		return
	clock.set_time(hour)
	if player:
		player.set_physics_process(false)
		player.set_process_input(false)
		player.set_process_unhandled_input(false)
		player.visible = false
		for w in player.get(&"weapons"):
			w.visible = false
	var g: Vector3 = moment.grave
	say("the funeral at %.2f h, the grave at (%.1f, %.1f, %.1f), %d mourners" % [hour, g.x, g.y, g.z, moment.men.size()])
	if place:
		_you_far()
	else:
		_you_in_the_yard()
	for sh: Dictionary in plan.shots:  # (the ground under each camera, for composing one off the pad)
		var f := _at(sh.from, true)
		var t := _at(sh.at, true)
		print("ground %s: from %.2f, at %.2f (the pad %.2f)" % [sh.name, f.y - float(sh.from[1]), t.y - float(sh.at[1]), g.y])
	for shot: Dictionary in plan.shots:
		if not only.is_empty() and not only.has(String(shot.name)):
			continue
		var ok: bool = await _cue(shot)
		if not ok:
			say("shot %s: its cue never came, left out" % shot.name)
			continue
		await _shoot(shot)
	report["frames"] = frame
	report["hour"] = hour
	report["gpu"] = RenderingServer.get_video_adapter_name()
	FileAccess.open(out_dir + "/report.json", FileAccess.WRITE).store_string(JSON.stringify(report, " "))
	say("done: %d frames" % frame)
	quit()


func _tick(ticks: int) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in ticks:
		await physics_frame


## You (unseen, unmoving) where the moment's rules need you: far off, so the mourners and the coffin are simply
## at their places; or by the south fence, near enough for the preacher to begin and too far to be spoken to.
func _you_far() -> void:
	if player:
		player.global_position = Vector3(400.0, 40.0, 400.0)


## In the yard's south-west corner, facing the grave: it and the lane's top are in your view, so nothing is
## skipped to its place (the coffin is carried the whole way, the town walks up).
func _you_in_the_yard() -> void:
	if player:
		var g: Vector3 = moment.grave
		player.global_position = g + Vector3(-9.0, 0.1, 9.5)
		player.rotation.y = atan2(-9.0, 9.5)


func _you_near() -> void:
	if player:
		var g: Vector3 = moment.grave
		player.global_position = g + Vector3(6.0, 0.1, 12.5)


## A plan's point: [east, up, south] of the grave's middle on the ground.
func _at(p: Array, on_ground: bool) -> Vector3:
	var g: Vector3 = moment.grave
	var x := g.x + float(p[0])
	var z := g.z + float(p[2])
	return Vector3(x, (folk.ground(x, z) if on_ground else g.y) + float(p[1]), z)


func _stayers_there() -> bool:
	return moment._stayers_there() and (moment.carry == null or moment.carry.done())


## Waits (nothing drawn) for a shot's moment in the funeral; false if it never comes.
func _cue(shot: Dictionary) -> bool:
	var cue := String(shot.get("cue", ""))
	var cap := int(float(shot.get("cap_s", 240.0)) * 60.0)
	match cue:
		"carry":
			if moment.carry == null or place:
				return stills  # (no bearers here: the lane's own frame, for composing)
			var mark := _at(shot.mark, true)
			var within := float(shot.get("within", 12.0))
			for i in cap:
				await physics_frame
				var c: Variant = moment.carry
				if c.state == &"carry" and c.lead != null and Vector2(c.lead.global_position.x - mark.x, c.lead.global_position.z - mark.z).length() < within:
					say("carry: the bearers at the mark after %.0f s" % (i / 60.0))
					return true
				if c.done():
					return false
				if i % 1800 == 0 and c.lead != null:
					say("carry: %s, the leader at (%.0f, %.0f)" % [c.state, c.lead.global_position.x, c.lead.global_position.z])
			return false
		"gathered":
			for i in cap:
				await physics_frame
				if moment.state != &"gather" or _stayers_there() and i > 120:
					break
			if not _stayers_there() and moment.state == &"gather":
				# Not up the hill in time (or a region's stalled walk): you look away, and they are there.
				say("gathered: not there after %.0f s, placed" % (cap / 60.0))
				_you_far()
				await _tick(240)
			_you_far()
			await _tick(360)  # (the last of them to their places, heads bowed)
			say("gathered: %d mourners, the coffin %s" % [moment.men.size(), "carried up" if moment.carry != null and moment.carry.borne else "set there"])
			return true
		"service":
			moment.opts["wait_hour"] = false
			_you_near()
			for i in cap:
				await physics_frame
				if moment.state == &"service":
					say("service: begun after %.1f s" % (i / 60.0))
					return true
			return false
		"lowering":
			moment.opts["wait_hour"] = false
			_you_near()
			for i in cap:
				await physics_frame
				if moment._lower >= 0.0:
					return true
			return false
		"after":
			for i in cap:
				await physics_frame
				if moment._lower < 0.0 and moment.state == &"service":
					break
			return true
	return true


func _look(from: Vector3, at: Vector3, fov: float) -> void:
	cam.global_position = from
	cam.look_at(at, Vector3.UP)
	cam.fov = fov


## One shot: the camera from its first place to its last over `secs`, a frame saved every thirtieth of a second.
func _shoot(shot: Dictionary) -> void:
	var on_ground := bool(shot.get("ground", false))
	var f0 := _at(shot.from, on_ground)
	var a0 := _at(shot.at, on_ground)
	var f1 := _at(shot.get("to_from", shot.from), on_ground)
	var a1 := _at(shot.get("to_at", shot.at), on_ground)
	var v0 := float(shot.get("fov", 40.0))
	var v1 := float(shot.get("to_fov", v0))
	var n := int(float(shot.get("secs", 6.0)) * 30.0)
	_look(f0, a0, v0)
	# A cut: the frame's history (the fog's, the shadows', the anti-aliasing's) is the last shot's. A few drawn
	# and thrown away.
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in warm:
		await process_frame
	var first := frame
	if stills:
		vp.get_texture().get_image().save_png("%s/%s_a.png" % [out_dir, shot.name])
		await _tick(n * 2)
		_look(f1, a1, v1)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in warm:
			await process_frame
		vp.get_texture().get_image().save_png("%s/%s_b.png" % [out_dir, shot.name])
		frame += n
	else:
		for i in n:
			var k := float(i) / maxf(n - 1.0, 1.0)
			_look(f0.lerp(f1, k), a0.lerp(a1, k), lerpf(v0, v1, k))
			await process_frame
			await process_frame
			var img := vp.get_texture().get_image()
			img.save_png("%s/%05d.png" % [frames_dir, frame])
			if i == n / 2:
				img.save_png("%s/%s_mid.png" % [out_dir, shot.name])  # (a still of each shot, for the sheet and the critic)
			frame += 1
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	(report.shots as Array).append({"name": shot.name, "first": first, "frames": n, "state": String(moment.state), "t": moment.t})
	say("shot %s: frames %d to %d (%s)" % [shot.name, first, frame - 1, moment.state])
