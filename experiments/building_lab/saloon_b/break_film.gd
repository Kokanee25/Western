extends SceneTree
## Saloon B's back wall shot through, blown out, then burning, at night, the room's light following
## (#1629, docs/briefs/bounce-light.md B3): the valley as render_frame.gd loads it, a camera in the store
## room facing its back wall (its door, and the wall the charges open beside it); each frame saved (the film) and timed: its wall time (the save left out),
## RoomLight's own (Prof), the house's fill, its enclosure and the fire's share of its light, to
## frames.csv. Prints the median frame, the frames over 1.25x it and RoomLight's part in each.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 \
##       -s res://experiments/building_lab/saloon_b/break_film.gd -- --out=DIR [--frames=DIR] [--size=1280x720] [--secs=24] [--no-frames]
##
## --frames: where the frames go (OUT/frames unless given; the GPU runner's outside its out folder, so only
## the film is kept). --no-frames: timed only, nothing saved (the bench's). The valley has no fire
## (FireSystem.in_play): the film adds one, as the building lab does.
## Untyped where it names the game's classes: -s scripts compile before the autoloads exist.

const HOUR := 21.5
## The store room (x 0.1-6.05, z 13.46-21.85 in the building's space, the floor at 0.95): from its front
## corner by the door, facing the back wall and the side wall's corner.
const CAMERA := Vector3(4.7, 2.45, 14.0)
const LOOK := Vector3(3.2, 1.9, 21.9)
## When (s): the shots, the charge, the fire.
const SHOTS := [3.0, 3.6, 4.2]
const BLAST := 8.0
const FIRE := 12.5

var out_dir := "build/saloon_b_break_film"
var frames_dir := ""
var size := Vector2i(1280, 720)
var secs := 24.0
var frames := true


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
		elif a.begins_with("--frames="):
			frames_dir = a.substr(9)
		elif a == "--no-frames":
			frames = false
	_run.call_deferred()


func _run() -> void:
	if frames_dir == "":
		frames_dir = out_dir + "/frames"
	DirAccess.make_dir_recursive_absolute(out_dir)
	DirAccess.make_dir_recursive_absolute(frames_dir)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	var valley: Node3D = main.find_child("Valley", true, false)
	var player = valley.get_node_or_null(^"Player")
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
	var b: Node3D = valley.get(&"buildings").get("saloon")
	if b == null:
		push_error("no saloon built in the valley")
		quit(1)
		return
	for n in valley.find_children("L_*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
		clock.set_time(HOUR)
	var cam := Camera3D.new()
	cam.name = "FilmCamera"
	cam.far = 900.0
	cam.fov = 72.0
	valley.add_child(cam)
	cam.current = true
	cam.global_position = b.to_global(CAMERA)
	cam.look_at(b.to_global(LOOK), Vector3.UP)
	for i in 90:
		await physics_frame
	# The missions table starts the sheriff's road at dawn once the valley's up (on the GPU pod after the
	# set_time above): the hour put back, held, and the captions hidden.
	for n in vp.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	if clock:
		clock.set_time(HOUR)
	for i in 60:
		await process_frame
	var Prof = load("res://src/debug/prof.gd")
	Prof.set(&"on", true)
	var rl = get_first_node_in_group(&"room_light")
	var zone = _house(rl, b)
	# The valley has no fire (FireSystem.in_play: out of the game for now): this film's own, as the lab's.
	var fire = get_first_node_in_group(&"fire_system")
	if fire == null:
		fire = load("res://src/fire/fire_system.gd").new()
		fire.name = "FireSystem"
		valley.add_child(fire)
		for i in 10:
			await physics_frame
	var ballistics = valley.find_child("Ballistics", true, false)
	var back: float = b.get(&"depth")
	var vp_rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var csv := FileAccess.open(out_dir + "/frames.csv", FileAccess.WRITE)
	csv.store_line("frame,t,wall_ms,room_light_ms,render_cpu_ms,fill,probe,enclosure,fire_flux,lamp_flux,event")
	var n := int(secs * 30.0)
	var shots := SHOTS.duplicate()
	var blasted := false
	var lit := false
	var walls: Array[float] = []
	var rls: Array[float] = []
	var events := {}
	var was := Time.get_ticks_usec()
	var rl_was := int(Prof.get(&"_sum").get(&"room_light", 0))
	for f in n:
		if clock and absf(clock.get(&"time_of_day") - HOUR) > 0.1:
			clock.set_time(HOUR)
			print("RESULT the clock put back at frame %d" % f)
		var t := f / 30.0
		var ev := ""
		if not shots.is_empty() and t >= float(shots[0]):
			shots.pop_front()
			ev = "shot"
			_shoot(b, ballistics, back)
		elif not blasted and t >= BLAST:
			blasted = true
			ev = "blast"
			_blast(valley, b, back)
		elif not lit and t >= FIRE:
			lit = true
			ev = "fire"
			_light(b, fire, back)
		await process_frame
		var now := Time.get_ticks_usec()
		var rl_now := int(Prof.get(&"_sum").get(&"room_light", 0))
		var wall := (now - was) / 1000.0
		var rl_ms := (rl_now - rl_was) / 1000.0
		rl_was = rl_now
		walls.append(wall)
		rls.append(rl_ms)
		if ev != "":
			events[f] = ev
		var cpu := RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu()
		var probe := zone.probe as ReflectionProbe if zone else null
		csv.store_line("%d,%.3f,%.2f,%.3f,%.2f,%.4f,%.4f,%.3f,%.2f,%.2f,%s" % [f, t, wall, rl_ms, cpu,
				zone.night if zone else -1.0, probe.ambient_color_energy if probe else -1.0, zone.enclosure if zone else -1.0,
				float(zone.get(&"fire_flux") if zone and zone.get(&"fire_flux") != null else 0.0), zone.lamp_flux if zone else 0.0, ev])
		if frames:
			vp.get_texture().get_image().save_png("%s/%04d.png" % [frames_dir, f])
		was = Time.get_ticks_usec()  # (the save left out)
	csv.close()
	print("RESULT fire lights: ", fire.lights().map(func(l): return [l.visible, b.to_local(l.global_position)]) if fire else "none", " burning ", fire.burning_members().size() if fire else 0)
	_report(walls, rls, events)
	quit()


func _house(rl: Node, b: Node3D) -> Object:
	if rl == null or not rl.get(&"_rooms").has(b):
		return null
	for z in rl.get(&"_rooms")[b].zones:
		if z.probe.name == &"InteriorAmbient":
			return z
	return null


## A coach gun's charge into the back wall from inside, a metre off, and the boards it opened knocked through.
func _shoot(b: Node3D, ballistics: Node, back: float) -> void:
	var at := b.to_global(Vector3(4.6, 1.9, back - 1.2))
	var dir := (b.to_global(Vector3(4.6, 1.85, back + 1.0)) - at).normalized()
	if ballistics:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1629 + int(Time.get_ticks_msec())
		var empty: Array[RID] = []
		ballistics.fire_charge(at, dir, 12, deg_to_rad(3.0), 400.0, 0.0035, 0.0084, empty, rng, 2.0, 1.5)
	# The ragged patch the charges make (a third of the wall's boards there), so the hole is there to see.
	var patch := Rect2(4.2, 1.6, 0.8, 0.7)  # (the store room's back door is x 2.4-3.6)
	_break_in(b, &"back", patch, Vector3.BACK * 3.0)


## A charge outside the back wall, by the store room.
func _blast(valley: Node3D, b: Node3D, back: float) -> void:
	var Blast = load("res://src/blast/blast.gd")
	Blast.call(&"detonate", valley, b.to_global(Vector3(4.4, 1.4, back + 0.6)), 1.5)


## The store room's back wall what's left of it and its floor by it alight.
func _light(b: Node3D, fire: Node, back: float) -> void:
	if fire == null:
		return
	var lit := 0
	for m in b.get_members():
		if m.broken or m.consumed:
			continue
		var c: Vector3 = m.position
		var near_back: bool = c.x > 0.0 and c.x < 6.2 and absf(c.z - back) < 2.2 and c.y > 0.6 and c.y < 4.5
		if near_back:
			fire.ignite(m)
			lit += 1
	print("RESULT fire: %d members lit; depth %.2f" % [lit, back])


func _break_in(b: Node3D, wall: StringName, rect: Rect2, push: Vector3) -> void:
	var RoomLight = load("res://src/render/room_light.gd")
	var list := []
	var pushes: Array[Vector3] = []
	for m in b.get_members():
		if m.broken:
			continue
		var found: Dictionary = RoomLight.wall_patch(b, m.transform * AABB(-m.size * 0.5, m.size))
		if found.get("wall", &"") == wall and (found.rect as Rect2).intersects(rect) and m.kind != &"sill" and m.kind != &"plate":
			list.append(m)
			pushes.append(b.global_transform.basis * push)
	print("RESULT break %s %s: %d members" % [wall, rect, list.size()])
	if not list.is_empty():
		# (typed as break_members wants: StructureMember can't be named here)
		var typed := Array([], TYPE_OBJECT, StringName(list[0].get_class()), list[0].get_script())
		typed.assign(list)
		b.break_members(typed, pushes)


func _report(walls: Array[float], rls: Array[float], events: Dictionary) -> void:
	var s := walls.duplicate()
	s.sort()
	var med: float = s[s.size() / 2]
	var r := rls.duplicate()
	r.sort()
	var over := 0
	var by_rl := 0
	var lines: PackedStringArray = []
	for i in walls.size():
		if walls[i] > med * 1.25:
			over += 1
			# RoomLight's part: what the frame would have been without it is still over?
			if walls[i] - rls[i] <= med * 1.25:
				by_rl += 1
			if lines.size() < 30:
				lines.append("  frame %d: %.2f ms (x%.2f), RoomLight %.3f ms%s" % [i, walls[i], walls[i] / med, rls[i],
						" (" + str(events[i]) + ")" if events.has(i) else ""])
	var head := "RESULT median frame %.2f ms; %d frames over 1.25x, %d of them by RoomLight; RoomLight median %.3f ms, worst %.3f ms" % [
			med, over, by_rl, r[r.size() / 2], r[r.size() - 1]]
	print(head)
	for l in lines:
		print(l)
	FileAccess.open(out_dir + "/frames.txt", FileAccess.WRITE).store_string(head + "\n" + "\n".join(lines) + "\n")
