extends SceneTree
## Every kind of fire on a plain stage, for looking at them quickly while they're made (docs/briefs/flames.md,
## #2166): a floor, a back wall and posts at night or by day, under the real look's tone curve (AgX), each fire
## placed with FireLook as the game places them. For working rounds only: a look is judged, and filmed, in the
## valley (tools/fire_views.gd).
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 -s res://tools/fire_stage.gd -- --out=DIR
##       [--frames=N] [--day] [--only=spill,board,window,roof,figure] [--eye=x,y,z] [--at=x,y,z] [--size=960x540] [--dial=NAME:VALUE,...]
##
## --fixed-fps 30: the fire's clock steps a 30th a frame however slow the drawing, so the frames play as a film.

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


func _run() -> void:
	var out: String = opts.get("out", "build/fire_stage")
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	var sz := String(opts.get("size", "960x540")).split("x")
	vp.size = Vector2i(int(sz[0]), int(sz[1]))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	var day := opts.has("day")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.68) if day else Color(0.012, 0.016, 0.022)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.68, 0.8) if day else Color(0.3, 0.4, 0.5)
	e.ambient_light_energy = 0.5 if day else 0.06
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	e.glow_intensity = 0.4
	env.environment = e
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 50, 0)
	sun.light_color = Color(1.0, 0.93, 0.82) if day else Color(0.6, 0.75, 1.0)
	sun.light_energy = 2.0 if day else 0.06
	sun.shadow_enabled = true
	w.add_child(sun)
	_box(w, Vector3(24, 0.1, 24), Vector3(0, -0.05, 0), Color(0.33, 0.27, 0.2))
	_box(w, Vector3(14, 4.2, 0.12), Vector3(0, 2.1, -2.6), Color(0.42, 0.34, 0.26))
	for x: float in [-3.4, 0.6, 5.2]:
		_box(w, Vector3(0.14, 2.6, 0.14), Vector3(x, 1.3, -0.9), Color(0.36, 0.28, 0.2))
	_box(w, Vector3(2.6, 0.22, 0.3), Vector3(-1.6, 0.11, 0.1), Color(0.38, 0.3, 0.22))
	var look := FireLook.of(w)
	look.lights = true
	for kv: String in String(opts.get("dial", "")).split(",", false):
		look.tuning.set(kv.get_slice(":", 0), float(kv.get_slice(":", 1)))
	look._put_material_dials()
	var K := FireLook.Kind
	var fires := {
		"spill": {"kind": K.SPILL, "at": Vector3(-4.2, 0, 0.6), "height": 1.3, "fuel": FireLook.Fuel.OIL, "smoke": 0.8, "smoke_top": 4.0},
		"board": {"kind": K.BOARD, "at": Vector3(-1.6, 0.22, 0.1), "along": Vector3(1.1, 0, 0), "height": 0.8, "smoke": 0.3, "smoke_top": 3.0},
		"window": {"kind": K.WINDOW, "at": Vector3(1.6, 1.7, -2.35), "height": 2.4, "facing": Vector3(0, 0, 1), "fuel": FireLook.Fuel.PAINT, "smoke": 0.8, "smoke_top": 7.0},
		"figure": {"kind": K.FIGURE, "at": Vector3(3.2, 0, 0.6), "height": 2.5, "fuel": FireLook.Fuel.CLOTH, "smoke": 0.4, "smoke_top": 4.0},
		"roof": {"kind": K.ROOF, "at": Vector3(7.5, 0, -3.5), "along": Vector3(2.5, 0, 0), "height": 4.5, "smoke": 1.0, "smoke_top": 18.0},
	}
	var only := String(opts.get("only", "")).split(",", false)
	for k: String in fires:
		if only.is_empty() or only.has(k):
			fires[k]["heat"] = 1.0
			look.set_fire(k, fires[k])
	var cam := Camera3D.new()
	cam.fov = float(opts.get("fov", "55"))
	w.add_child(cam)
	cam.look_at_from_position(_vec("eye", Vector3(1.2, 1.7, 8.0)), _vec("at", Vector3(1.4, 1.7, 0)))
	cam.current = true
	look.now = float(opts.get("start", "20"))
	await process_frame
	look.settle()
	for i in 3:
		await process_frame
	print("stage: ", look.census())
	for i in int(opts.get("frames", "1")):
		await process_frame
		vp.get_texture().get_image().save_png("%s/f_%04d.png" % [out, i])
	quit()


func _box(w: Node3D, size: Vector3, at: Vector3, colour: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.9
	mi.material_override = m
	mi.position = at
	w.add_child(mi)
