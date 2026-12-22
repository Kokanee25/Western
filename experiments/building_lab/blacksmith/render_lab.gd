extends SceneTree
## The blacksmith's three layouts (#2188) on a plain stage: level ground, a plain sky, one low sun, and the game's own
## tone curve and grade (tools/fire_stage.gd's `as_the_game`). For comparing the layouts only, never the valley's picture.
## Every layout stands on the same spot, one shown at a time; its made-up earth floor, ramp and plank step and the
## stand-ins for its props (the spec's `fittings`) are plain boxes. Untyped where it names game classes.
##
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --rendering-driver vulkan \
##       -s res://experiments/building_lab/blacksmith/render_lab.gd -- --out=DIR [--views=a_front,c_front] [--size=960x540]

const DIR := "res://experiments/building_lab/blacksmith/"
const SUN := Vector3(-34.0, 208.0, 0.0)  # low in the north-west, so the fronts are lit (the valley's stands in the north too)
const PARTS := {"a": ["layout_a"], "b": ["layout_b"], "c": ["layout_c", "layout_c_office"]}
## view: [layout, eye, target (the lot's own x along, y up, z back from its front), fov]
const VIEWS := {
	"a_front": ["a", Vector3(11.4, 1.7, -9.5), Vector3(12.8, 2.5, 3.0), 62.0],
	"b_front": ["b", Vector3(11.4, 1.7, -9.5), Vector3(12.8, 2.5, 3.0), 62.0],
	"c_front": ["c", Vector3(11.4, 1.7, -9.5), Vector3(12.8, 2.5, 3.0), 62.0],
	"a_in": ["a", Vector3(12.5, 1.95, 0.9), Vector3(13.3, 1.3, 7.6), 70.0],
}
const COLOURS := {"stone": Color(0.36, 0.33, 0.3), "iron": Color(0.09, 0.09, 0.1), "wood": Color(0.3, 0.2, 0.12), "leather": Color(0.2, 0.11, 0.06)}

var out_dir := "build/blacksmith_renders"
var only: PackedStringArray = []
var size := Vector2i(960, 540)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	_run.call_deferred()


func _box(parent: Node3D, at: Vector3, s: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	parent.add_child(mi)


## One layout on the lot: its buildings, the earth floor made up under them, the walk's pieces, the stand-ins.
func _layout(street: Node3D, key: String, at: Vector3) -> Node3D:
	var lot := Node3D.new()
	lot.name = "Layout_" + key
	lot.position = at
	street.add_child(lot)
	var earth := Color(0.33, 0.25, 0.17)
	for n: String in PARTS[key]:
		var b = load("res://src/structures/spec_building.gd").new()
		b.spec_path = DIR + n + ".json"
		b.name = n
		b.structure_id = StringName(n)
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + n + ".json"))
		var place := Vector3(float(spec.lot.place[0]), 0.0, float(spec.lot.place[1]))
		b.position = place
		lot.add_child(b)
		var top := Node3D.new()
		top.position = place
		lot.add_child(top)
		var w := float(spec.lot.width)
		var d := float(spec.lot.depth)
		if (spec.lot as Dictionary).has("ground"):
			_box(top, Vector3(w * 0.5, -0.06, d * 0.5), Vector3(w - 0.02, 0.48, d - 0.02), earth)
			for o: Dictionary in spec.get("outbuildings", []):
				var r: Array = o.rect
				_box(top, Vector3((float(r[0]) + float(r[2])) * 0.5, -0.06, (float(r[1]) + float(r[3])) * 0.5), Vector3(float(r[2]) - float(r[0]) + 0.3, 0.44, float(r[3]) - float(r[1]) + 0.3), earth)
		var walk: Dictionary = spec.get("walk", {})
		var back := place.z
		if walk.has("ramp"):
			# From the street up to the earth floor: 1 in 13 over the walk's depth, level on to a door set back.
			var x := (float(walk.ramp[0]) + float(walk.ramp[1])) * 0.5
			var rw := float(walk.ramp[1]) - float(walk.ramp[0])
			var run := 2.4
			_box(top, Vector3(x, -0.04, -run * 0.5), Vector3(rw, 0.26, run + 0.05), earth, Vector3(-atan2(0.18, run), 0.0, 0.0))
		if walk.has("plank"):
			var x0 := float(walk.plank[0])
			var x1 := float(walk.plank[1])
			for k in 12:
				_box(top, Vector3((x0 + x1) * 0.5, 0.275, -back - 0.1 - k * 0.2), Vector3(x1 - x0, 0.05, 0.192), Color(0.4, 0.33, 0.25).darkened(0.05 * (k % 3)))
			for k in 3:
				_box(top, Vector3(lerpf(x0 + 0.1, x1 - 0.1, k * 0.5), 0.12, -back - 1.2), Vector3(0.1, 0.24, 2.3), Color(0.25, 0.19, 0.13))
		for f: Dictionary in spec.get("fittings", []):
			var s: Array = f.size
			_box(top, Vector3(float(f.at[0]), float(f.y) + float(s[2]) * 0.5, float(f.at[1])), Vector3(float(s[0]), float(s[2]), float(s[1])), COLOURS[f.wood])
			if f.id == "forge":
				var coal := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.2
				sm.height = 0.16
				coal.mesh = sm
				var hot := StandardMaterial3D.new()
				hot.albedo_color = Color(0.1, 0.03, 0.01)
				hot.emission_enabled = true
				hot.emission = Color(1.0, 0.36, 0.08)
				hot.emission_energy_multiplier = 5.0
				coal.material_override = hot
				coal.position = Vector3(float(f.at[0]), float(f.y) + float(s[2]) + 0.03, float(f.at[1]))
				top.add_child(coal)
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.5, 0.2)
				l.light_energy = 2.6
				l.omni_range = 7.0
				l.shadow_enabled = true
				l.position = coal.position + Vector3(0.0, 0.35, -0.35)
				top.add_child(l)
	return lot


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.positional_shadow_atlas_size = 2048
	root.add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.2, 0.33, 0.52)
	sm.sky_horizon_color = Color(0.62, 0.66, 0.68)
	sm.ground_horizon_color = Color(0.5, 0.42, 0.33)
	sm.ground_bottom_color = Color(0.36, 0.28, 0.2)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.ssao_enabled = true
	load("res://tools/fire_stage.gd").as_the_game(e, true)
	var env := WorldEnvironment.new()
	env.environment = e
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN
	sun.light_color = Color(1.0, 0.9, 0.76)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	stage.add_child(sun)
	_box(stage, Vector3(12.0, -0.05, 0.0), Vector3(400.0, 0.1, 400.0), Color(0.5, 0.4, 0.28))
	var cam := Camera3D.new()
	cam.near = 0.2
	cam.far = 400.0
	stage.add_child(cam)
	cam.current = true
	var shown := ""
	var lot: Node3D = null
	for v: String in VIEWS:
		if not only.is_empty() and not only.has(v):
			continue
		var view: Array = VIEWS[v]
		if view[0] != shown:
			if lot:
				lot.queue_free()
			lot = _layout(stage, view[0], Vector3.ZERO)
			shown = view[0]
			for i in 20:
				await physics_frame
		cam.look_at_from_position(view[1], view[2])
		cam.fov = float(view[3])
		e.tonemap_exposure = 2.6 if v.ends_with("_in") else 1.05  # (an eye used to the dark: no bounce light on this stage)
		for i in 12:
			await process_frame
		var path := "%s/%s.png" % [out_dir, v]
		vp.get_texture().get_image().save_png(path)
		print("saved %s" % path)
	quit()
