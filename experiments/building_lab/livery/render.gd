extends SceneTree
## The livery's layouts on a plain stage (#2189): flat dirt, a sky, one sun and a flat fill, under the game's own tone
## curve and grade (tools/fire_stage.gd's as_the_game). Each stands on its lot with its corral, trough, rigs and
## horses. For comparing the three only: a look is judged in the valley, once one is placed. Untyped where it names
## game classes (a -s script compiles before the autoloads). Software (lavapipe) is enough.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/building_lab/livery/render.gd -- \
##       [--out=build/livery_renders] [--sites=a,b,c] [--views=corner,inside] [--size=960x540]

const HERE := "res://experiments/building_lab/livery/"
## Each layout's views in site metres: from, to, field of view, and an eye's opening indoors (exposure x). The street view is the same for all three: a man
## across Main Street, near the corner.
const CORNER := [Vector3(23.5, 1.7, -17.0), Vector3(13.4, 2.9, 4.0), 54.0]
const VIEWS := {
	"a": {"corner": CORNER, "inside": [Vector3(11.3, 1.7, 6.6), Vector3(13.7, 1.35, 15.0), 74.0, 3.2]},
	"b": {"corner": CORNER, "inside": [Vector3(21.3, 1.7, 5.9), Vector3(12.0, 1.35, 3.0), 74.0, 3.2]},
	"c": {"corner": CORNER, "inside": [Vector3(12.9, 1.7, 0.6), Vector3(14.6, 1.7, 14.0), 72.0]},
}
## Where the sun stands from the lot: a June evening, north of west, the one time the street front has the sun.
const SUN_FROM := Vector3(-0.7, 0.5, -0.65)

var opts := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opts[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	var out: String = opts.get("out", "build/livery_renders")
	DirAccess.make_dir_recursive_absolute(out)
	var sz := String(opts.get("size", "960x540")).split("x")
	var vp := SubViewport.new()
	vp.size = Vector2i(int(sz[0]), int(sz[1]))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	var env := _light(stage)
	var exposure := env.tonemap_exposure
	_ground(stage)
	var cam := Camera3D.new()
	cam.far = 600.0
	stage.add_child(cam)
	cam.current = true
	for id: String in String(opts.get("sites", "a,b,c")).split(","):
		var lot := Node3D.new()
		stage.add_child(lot)
		_site(lot, id)
		for v: String in String(opts.get("views", "corner,inside")).split(","):
			var view: Array = VIEWS[id][v]
			cam.look_at_from_position(view[0], view[1])
			cam.fov = float(view[2])
			env.tonemap_exposure = exposure * (float(view[3]) if view.size() > 3 else 1.0)
			for i in int(opts.get("settle", "30")):
				await process_frame
			var path := "%s/%s_%s.png" % [out, id, v]
			vp.get_texture().get_image().save_png(path)
			print("saved %s at %.0f s" % [path, Time.get_ticks_msec() / 1000.0])
		lot.queue_free()
		await process_frame
	quit()


func _light(stage: Node3D) -> Environment:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.25, 0.42, 0.62)
	sky.sky_horizon_color = Color(0.72, 0.75, 0.74)
	sky.ground_horizon_color = Color(0.55, 0.47, 0.38)
	sky.ground_bottom_color = Color(0.35, 0.28, 0.21)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR  # (a flat fill, inside as out: no RoomLight here)
	e.ambient_light_color = Color(0.72, 0.74, 0.78)
	e.ambient_light_energy = 0.55
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 3.0
	load("res://tools/fire_stage.gd").as_the_game(e, true)
	var env := WorldEnvironment.new()
	env.environment = e
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	stage.add_child(sun)
	sun.look_at_from_position(SUN_FROM, Vector3.ZERO)
	return e


func _ground(stage: Node3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group(&"ground")
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(400, 1, 400)
	cs.shape = shape
	cs.position.y = -0.5
	body.add_child(cs)
	stage.add_child(body)
	_box(stage, Vector3(400, 0.1, 400), Vector3(13, -0.05, 15), Color(0.52, 0.42, 0.3))


func _site(lot: Node3D, site_id: String) -> void:
	var sites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HERE + "options/sites.json"))
	var site: Dictionary = sites[site_id]
	var barns := {}
	for b: Dictionary in site.buildings:
		var n = load(HERE + "livery_barn.gd").new()
		n.spec_path = HERE + "options/%s.json" % b.spec
		n.structure_id = StringName(b.spec)
		n.position = Vector3(b.at[0], 0, b.at[1])
		n.rotation_degrees.y = float(b.turn)
		lot.add_child(n)
		barns[b.spec] = n
	var c: Dictionary = site.corral
	var corral = load("res://src/structures/corral.gd").new()
	corral.structure_id = &"livery_corral"
	corral.size = Vector2(c.size[0], c.size[1])
	corral.gate_at = float(c.gate_at)
	corral.position = Vector3(c.at[0], 0, c.at[1])
	lot.add_child(corral)
	var k := 0
	for t: Array in site.troughs:
		var tr = load("res://src/structures/water_trough.gd").new()
		tr.structure_id = StringName("livery_trough_%d" % k)
		tr.length = 2.4
		tr.position = Vector3(t[0], 0, t[1])
		lot.add_child(tr)
		k += 1
	for r: Array in site.rigs:
		var p = load("res://src/props/prop_library.gd").spawn(StringName(r[0]))
		p.position = Vector3(r[1], 0, r[2])
		p.rotation_degrees.y = float(r[3])
		lot.add_child(p)
	for h: Array in site.horses:
		_horse(lot, Vector3(h[0], 0, h[1]), float(h[2]) + 180.0, false)
	for s: Array in site.stall_horses:
		var b = barns[s[0]]
		for row: Dictionary in b.spec.barn.stalls:
			if row.id != s[1]:
				continue
			var z := lerpf(row.z[0], row.z[1], (float(s[2]) + 0.5) / float(row.n))
			var x: float = {"west": 1.95, "east": b.width - 1.95, "west_out": -1.95}[row.side]
			_horse(b, Vector3(x, 0.09, z), 0.0 if row.side == "west" else 180.0, false)
	for f: Dictionary in site.fences:
		_fence(lot, Vector3(f.from[0], 0, f.from[1]), Vector3(f.to[0], 0, f.to[1]))
	if site.has("gate"):
		var g: Dictionary = site.gate
		for e: float in [-0.5, 0.5]:
			_box(lot, Vector3(0.22, g.height, 0.22), Vector3(g.at[0] + e * g.width, g.height * 0.5, g.at[1]))
		_box(lot, Vector3(g.width + 0.6, 0.16, 0.16), Vector3(g.at[0], g.height, g.at[1]))
		_sign(lot, g.text, Vector2(4.0, 0.7), Vector3(g.at[0], g.height - 0.45, g.at[1] - 0.12))
	if site_id == "a":
		_sign(lot, "LIVERY", Vector2(6.2, 1.3), Vector3(12.88, 6.3, -0.09))
	if site.has("wall_sign"):
		var w: Dictionary = site.wall_sign
		_sign(lot, w.text, Vector2(4.8, float(w.y[1]) - float(w.y[0])), Vector3(w.at[0], (float(w.y[0]) + float(w.y[1])) * 0.5, w.at[1] - 0.06))


func _horse(at: Node3D, pos: Vector3, yaw: float, tacked: bool) -> void:
	var h = load("res://src/creatures/horse.gd").new()
	h.position = pos
	h.rotation_degrees.y = yaw
	at.add_child(h)
	if tacked:
		return
	for t in h.TACK:
		if h.parts.has(t):
			h.parts[t].visible = false


## A lettered board, for the picture only: the game's own LIVERY board (SignArt) is a small square notice.
func _sign(lot: Node3D, text: String, sz: Vector2, at: Vector3) -> void:
	_box(lot, Vector3(sz.x, sz.y, 0.05), at, Color(0.2, 0.13, 0.09))
	var l := Label3D.new()
	l.text = text
	l.font_size = 128
	l.pixel_size = sz.y * 0.75 / 128.0
	l.outline_size = 0
	l.modulate = Color(0.85, 0.78, 0.62)
	l.shaded = true
	l.position = at + Vector3(0, 0, -0.04)
	l.rotation_degrees.y = 180.0
	lot.add_child(l)


## The street fence and the gate's posts: stand-ins for the picture only (boxes).
func _fence(lot: Node3D, a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var n := maxi(1, roundi(l / 2.4))
	for i in n + 1:
		_box(lot, Vector3(0.14, 1.5, 0.14), a.lerp(b, float(i) / n) + Vector3.UP * 0.75)
	for y: float in [0.5, 0.95, 1.4]:
		var s := Vector3(l, 0.1, 0.05) if absf(b.x - a.x) > absf(b.z - a.z) else Vector3(0.05, 0.1, l)
		_box(lot, s, (a + b) * 0.5 + Vector3.UP * y)


func _box(lot: Node3D, sz: Vector3, at: Vector3, colour := Color(0.33, 0.29, 0.24)) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.95
	mi.material_override = mat
	mi.position = at
	lot.add_child(mi)
