extends SceneTree
## Fire in the valley, on its real buildings (tools/fire_sites.gd, #2166): stills, or a film's frames, in the
## game's own scene and light. How fire's look is judged; tools/fire_stage.gd is for working rounds.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 -s res://tools/fire_views.gd -- \
##       --site=spill|window|roof|street --out=DIR [--size=960x540] [--hour=H] [--frames=N] [--every=K] [--push]
##       [--eye=x,y,z --at=x,y,z --fov=F] [--dial=NAME:VALUE,...] [--try=NAME/DIAL:VALUE,...;NAME/...] [--with=SCRIPT] [--fast-exit]
##
## --try: the still again with each set of FireLookTuning's dials (as <site>_<name>.png; `fires:0` none drawn,
## `grade:0` without the period grade), seconds each where a run is minutes.
## --frames=N: N frames, `--every` K'th of them drawn out (a film); --push: the camera walks to the site's `to`.
## --with=SCRIPT: the same again (as <site>_with.png) with the fires drawn by SCRIPT's
## `static func draw(valley, fires) -> Array[Node]` instead of FireLook, its lights kept: old beside new.
## One site a run, only its part of the valley built. Minutes a run under lavapipe; never two valley games at once.

const Sites := preload("res://tools/fire_sites.gd")

var opts := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opts[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	_run.call_deferred()


func _vec(key: String, or_: Vector3) -> Vector3:
	if not opts.has(key):
		return or_
	var p := String(opts[key]).split_floats(",")
	return Vector3(p[0], p[1], p[2])


func _dial(look: Node, dials: String) -> void:
	for kv: String in dials.split(",", false):
		look.tuning.set(kv.get_slice(":", 0), float(kv.get_slice(":", 1)))
	look._put_material_dials()


func _run() -> void:
	var site: String = opts.get("site", "spill")
	var out: String = opts.get("out", "build/fire_views")
	DirAccess.make_dir_recursive_absolute(out)
	var s: Dictionary = Sites.SITES[site]
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	var region = load("res://src/world/valley_region.gd")
	if not region.from_args():
		region.set_from("-60:0,90" if s.lot == "" else "%s,30" % s.lot)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	var sz := String(opts.get("size", "960x540")).split("x")
	vp.size = Vector2i(int(sz[0]), int(sz[1]))
	# Nothing's drawn till it's all in place: under lavapipe each frame drawn is seconds.
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var valley: Node3D = main.find_child("Valley", true, false)
	var player = valley.get_node_or_null(^"Player")
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
	for n in valley.find_children("*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	for n in vp.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	clock.set_physics_process(false)
	var b: Node3D = valley.get(&"buildings").get(s.lot) if s.lot != "" else null
	var eye := _vec("eye", s.eye)
	var at := _vec("at", s.at)
	var to: Vector3 = s.to
	if b:
		eye = b.to_global(eye)
		at = b.to_global(at)
		to = b.to_global(to)
	var cam := Camera3D.new()
	cam.far = 900.0
	cam.fov = float(opts.get("fov", s.fov))
	valley.add_child(cam)
	cam.look_at_from_position(eye, at)
	cam.current = true
	for i in 40:
		await physics_frame
	clock.set_time(float(opts.get("hour", s.hour)))  # (after the start's own: it sets the clock to dawn)
	var fires := Sites.light(valley, site)
	var look = load("res://src/fire/fire_look.gd").of(valley)
	_dial(look, String(opts.get("dial", "")))
	look.now = 20.0
	# (the look blends to the hour, the lamps' bounces are cast: some frames, then all of the fire at once)
	for i in 60:
		await process_frame
	await create_timer(5.0).timeout
	await load("res://src/render/room_light.gd").settle(self)
	look.settle()
	print("in place after %.0f s" % (Time.get_ticks_msec() / 1000.0))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 4:
		await process_frame
	print("drawn after %.0f s" % (Time.get_ticks_msec() / 1000.0))
	print("%s: %d fires, %s; exposure %.2f" % [site, fires.size(), look.census(), vp.find_world_3d().environment.tonemap_exposure if vp.find_world_3d().environment else 1.0])
	var n := int(opts.get("frames", "1"))
	var every := int(opts.get("every", "1"))
	for i in n:
		if n > 1 and opts.has("push"):
			var k := smoothstep(0.0, 1.0, float(i) / (n - 1))
			cam.look_at_from_position(eye.lerp(to, k), at)
		await process_frame
		if i % every == 0:
			vp.get_texture().get_image().save_png("%s/%s" % [out, site + ".png" if n == 1 else "f_%04d.png" % (i / every)])
	for t: String in String(opts.get("try", "")).split(";", false):
		var was: Resource = look.tuning
		look.tuning = was.duplicate()
		_dial(look, t.get_slice("/", 1))
		look.visible = not t.contains("fires:0")
		if t.contains("grade:0"):
			settings.set_period_grade("none")
		look.settle()
		for i in 4:
			await process_frame
		vp.get_texture().get_image().save_png("%s/%s_%s.png" % [out, site, t.get_slice("/", 0)])
		look.tuning = was
		_dial(look, "")
		look.visible = true
	if opts.has("with"):
		cam.look_at_from_position(eye, at)
		load(String(opts["with"])).draw(valley, fires)
		for batch in look.find_children("*", "MultiMeshInstance3D", true, false):
			batch.layers = 0
		for i in 4:
			await process_frame
		vp.get_texture().get_image().save_png("%s/%s_with.png" % [out, site])
	print(region.memory_line(site))
	if opts.has("fast-exit"):  # (putting the valley away takes minutes under lavapipe)
		OS.kill(OS.get_process_id())
	quit()
