extends SceneTree
## The bank's layouts (#2187) on a bare lab ground: a plain sky, one sun, the building's own lamps. For comparing the
## layouts only: NOT the game's light or grade, the brick this lab's trial (brick_trial.gdshader), the counter and desks
## plain boxes. Untyped where it names game classes (-s scripts).
##
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-driver vulkan \
##       -s res://experiments/building_lab/bank/render_lab.gd -- --layout=a,b,c --out=DIR [--views=front,room] [--size=960x540]

## view: [camera, looked at (the building's space), fov, light]
const VIEWS := {
	"front": [Vector3(-3.6, 1.6, -13.5), Vector3(5.2, 4.2, 2.0), 52.0, "day"],
	"room": {"a": [Vector3(6.0, 2.85, 0.75), Vector3(2.6, 2.3, 8.0), 74.0, "day"], "b": [Vector3(9.2, 2.85, 0.8), Vector3(5.2, 2.2, 8.0), 74.0, "day"],
		"c": [Vector3(6.9, 2.85, 0.8), Vector3(2.6, 2.3, 8.0), 74.0, "day"]},
	"sight": {"a": [Vector3(4.6, 1.9, -9.0), Vector3(3.9, 2.6, 0.0), 26.0, "night"], "b": [Vector3(3.6, 1.9, -9.0), Vector3(3.4, 2.6, 0.0), 26.0, "night"],
		"c": [Vector3(4.6, 1.9, -9.0), Vector3(3.9, 2.6, 0.0), 26.0, "night"]},
}

var layouts: PackedStringArray = ["a", "b", "c"]
var out_dir := "build/bank_renders"
var only: PackedStringArray = []
var size := Vector2i(960, 540)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--layout="):
			layouts = a.substr(9).split(",")
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.get_node(^"Settings").autosave = false
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = size
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.47, 0.6)
	sm.sky_horizon_color = Color(0.74, 0.74, 0.7)
	sm.ground_bottom_color = Color(0.3, 0.26, 0.2)
	sm.ground_horizon_color = Color(0.6, 0.55, 0.46)
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.9, 0.76)
	sun.rotation_degrees = Vector3(-34.0, 118.0, 0.0)  # (low from the north-west, so the north front shows its relief)
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	for layout: String in layouts:
		var path := "res://experiments/building_lab/bank/layout_%s.json" % layout
		var building = load("res://experiments/building_lab/bank/bank_building.gd").new()
		building.spec_path = path
		building.name = "Bank"
		building.structure_id = StringName("bank_lab_" + layout)
		world.add_child(building)
		world.add_child(_ground(JSON.parse_string(FileAccess.get_file_as_string(path)).lot.ground.plane))
		var leaves: Array = []
		for m in building.get_members():
			if String(m.member_id).contains("/door_"):
				building.unbatch(m)
				leaves.append(m)
		# The windows' daylight in the banking room, by hand (RoomLight is the valley's).
		var fill := OmniLight3D.new()
		fill.position = Vector3(5.0, 3.6, 2.2)
		fill.omni_range = 12.0
		fill.light_color = Color(0.86, 0.9, 1.0)
		building.add_child(fill)
		for i in 20:
			await physics_frame
		for v: String in VIEWS:
			if not only.is_empty() and not only.has(v):
				continue
			var view: Array = VIEWS[v][layout] if VIEWS[v] is Dictionary else VIEWS[v]
			var night: bool = view[3] == "night"
			for m in leaves:
				m.visible = v == "front"  # (left off inside and for the look in at night)
			sun.visible = not night
			env.background_energy_multiplier = 0.03 if night else 1.0
			env.ambient_light_sky_contribution = 1.0
			fill.visible = not night
			fill.light_energy = 1.6 if v == "room" else 0.7
			for lamp in building.lamps:
				lamp.set_physics_process(false)
				lamp.set_process(false)
				# At night only the vault's lamp is left burning (the one that shades).
				lamp.set_lit(night and lamp.casts_shadows)
			cam.position = view[0]
			cam.look_at(view[1], Vector3.UP)
			cam.fov = float(view[2])
			for i in 10:
				await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s_%s.png" % [out_dir, layout, v])
			print("saved %s %s at %d s" % [layout, v, Time.get_ticks_msec() / 1000])
		building.free()
		world.get_child(world.get_child_count() - 1).free()
	quit()


func _ground(pl: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(160.0, 0.2, 160.0)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.44, 0.37, 0.28)
	mat.roughness = 1.0
	mi.material_override = mat
	var b := Basis(Quaternion(Vector3.UP, Vector3(-float(pl[1]), 1.0, -float(pl[2])).normalized()))
	mi.transform = Transform3D(b, Vector3(0.0, float(pl[0]), 0.0) + b * Vector3(0.0, -0.1, 0.0))
	return mi
