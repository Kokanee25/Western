extends SceneTree
## The first house's three layouts (#2190) on a plain stage: level ground, a plain sky, one low sun (or the evening's
## last light and the house's own lamps), and the game's tone curve and grade (tools/fire_stage.gd's `as_the_game`).
## Each is seen from Main Street as it would stand on its lot: set back 15 ft behind a picket fence, a plank path to its
## door. For comparing the layouts only, never the valley's picture (the yard is a stand-in: the plan says what goes in
## it, the next step places it in the valley). Untyped where it names game classes: -s scripts compile before autoloads.
##
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-driver vulkan \
##       -s res://experiments/building_lab/house/render_lab.gd -- --out=DIR [--houses=a,b,c] [--views=day,dusk] [--size=960x540]

const SUN := Vector3(-38.0, 205.0, 0.0)  # low from the north-west, on the fronts (the valley's sun stands in the north too)
## Its street front's middle over x from its origin, its door, its porch steps' foot (x from the lot's west edge).
const HOUSES := {
	"a": {"x": 2.4, "turn": 0.0, "door": 3.1, "deck": 6.1, "steps": 0.7},
	"b": {"x": 13.41, "turn": -90.0, "door": 8.65, "deck": 0.0, "steps": 0.0},
	"c": {"x": 2.4, "turn": 0.0, "door": 5.35, "deck": 7.32, "steps": 2.95},
}
const LOT_W := 15.24
const SETBACK := 4.572
## Camera [x from the lot's west edge, height, m before the front wall], what it looks at, fov, hour.
const VIEWS := {
	"day": [Vector3(13.2, 1.7, -15.5), Vector3(6.6, 3.1, 2.0), 42.0, 14.5],
	"dusk": [Vector3(1.6, 1.7, -12.5), Vector3(6.6, 3.0, 2.0), 48.0, 19.4],
}

var out_dir := "build/house_renders"
var houses: PackedStringArray = ["a", "b", "c"]
var views: PackedStringArray = ["day", "dusk"]
var size := Vector2i(960, 540)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--houses="):
			houses = a.substr(9).split(",")
		elif a.begins_with("--views="):
			views = a.substr(8).split(",")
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
	vp.positional_shadow_atlas_size = 2048
	root.add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ssao_enabled = true
	var env := WorldEnvironment.new()
	env.environment = e
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	stage.add_child(sun)
	_ground(stage)
	var cam := Camera3D.new()
	cam.far = 400.0
	stage.add_child(cam)
	cam.current = true
	for key: String in houses:
		var h: Dictionary = HOUSES[key]
		var made: Array[Node] = []
		var b = load("res://src/structures/spec_building.gd").new()
		b.spec_path = "res://experiments/building_lab/house/specs/house_%s.json" % key
		b.name = "House"
		b.structure_id = StringName("house_%s_lab" % key)
		b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(h.turn))), Vector3(float(h.x), 0, 0))
		stage.add_child(b)
		made.append(b)
		if float(h.deck) > 0.0:
			# The porch's deck (the farmhouse's way: a Boardwalk under the spec's porch roof).
			var deck = load("res://src/structures/boardwalk.gd").new()
			deck.structure_id = StringName("house_%s_deck" % key)
			deck.length = float(h.deck)
			deck.walk_depth = 1.9
			deck.top = 0.6
			deck.steps = [Vector2(float(h.steps), 1.2)]
			deck.position = b.position
			stage.add_child(deck)
			made.append(deck)
		var yard = load("res://src/structures/yard_structure.gd").new()
		yard.structure_id = StringName("house_%s_yard" % key)
		yard.pieces = _yard(float(h.door), key == "b")
		stage.add_child(yard)
		made.append(yard)
		for i in 20:
			await physics_frame
		for v: String in views:
			var view: Array = VIEWS[v]
			var day := v == "day"
			sm.sky_top_color = Color(0.2, 0.33, 0.52) if day else Color(0.1, 0.16, 0.3)
			sm.sky_horizon_color = Color(0.62, 0.66, 0.68) if day else Color(0.6, 0.45, 0.36)
			sm.ground_horizon_color = Color(0.5, 0.42, 0.33) if day else Color(0.3, 0.24, 0.2)
			sm.ground_bottom_color = Color(0.36, 0.28, 0.2) if day else Color(0.16, 0.13, 0.12)
			e.ambient_light_energy = 0.8 if day else 2.4
			load("res://tools/fire_stage.gd").as_the_game(e, day)
			sun.rotation_degrees = SUN
			sun.visible = day  # (at dusk it's down: the sky and the lamps are all the light)
			sun.light_color = Color(1.0, 0.9, 0.76)
			sun.light_energy = 1.35
			for l in b.find_children("*", "OilLamp", true, false):
				l.set_physics_process(false)  # (no clock here: lit by its hours at the view's)
				l.set_lit(not day and int(view[3]) >= l.lit_from_hour and int(view[3]) < maxi(l.lit_until_hour, l.lit_from_hour + 1))
			cam.look_at_from_position(view[0], view[1], Vector3.UP)
			cam.fov = float(view[2])
			for i in 14:
				await process_frame
			var path := "%s/%s_%s.png" % [out_dir, key, v]
			vp.get_texture().get_image().save_png(path)
			print("saved %s" % path)
		for n in made:
			n.queue_free()
		for i in 5:
			await physics_frame
	quit()


## The stage's floor: dry street earth, level.
func _ground(stage: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(400.0, 0.1, 400.0)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.4, 0.28)
	m.roughness = 0.95
	mi.material_override = m
	mi.position.y = -0.05
	stage.add_child(mi)


## The front yard's stand-in: a 3 1/2 ft picket fence along the front line (its height: `Our Homes and Their
## Adornments`, 1883: no more than 3 1/2 ft before a house), its gate standing open, a plank path to the porch.
func _yard(door: float, step_out: bool) -> Array:
	var p := []
	var z := -SETBACK
	var gate := [door - 0.55, door + 0.55]
	var n := 0
	for run: Array in [[0.05, gate[0]], [gate[1], LOT_W - 0.05]]:
		var a := float(run[0])
		var e := float(run[1])
		var bays := maxi(1, ceili((e - a) / 2.4))
		for i in bays + 1:
			p.append({"id": "fence/post_%d" % n, "kind": "post", "wood": "painted_white", "size": Vector3(0.1, 1.2, 0.1), "at": Vector3(lerpf(a, e, float(i) / bays), 0.55, z)})
			n += 1
		for y in [0.3, 0.85]:
			p.append({"id": "fence/rail_%d_%d" % [int(a * 100), int(y * 100)], "kind": "beam", "wood": "painted_white", "size": Vector3(e - a, 0.09, 0.04), "at": Vector3((a + e) * 0.5, y, z - 0.07)})
		var x := a + 0.1
		while x < e - 0.05:
			p.append({"id": "fence/picket_%d" % int(x * 100), "kind": "board", "wood": "painted_white", "size": Vector3(0.07, 0.98, 0.02), "at": Vector3(x, 0.57, z - 0.1)})
			x += 0.14
	for i in 6:
		p.append({"id": "gate/picket_%d" % i, "kind": "board", "wood": "painted_white", "size": Vector3(0.02, 0.98, 0.07), "at": Vector3(gate[0] + 0.02, 0.57, z + 0.12 + i * 0.16)})
	for y in [0.3, 0.85]:
		p.append({"id": "gate/rail_%d" % int(y * 100), "kind": "beam", "wood": "painted_white", "size": Vector3(0.04, 0.09, 1.0), "at": Vector3(gate[0] + 0.05, y, z + 0.52)})
	var pz := z - 0.3
	var i := 0
	while pz < (-2.5 if not step_out else -2.7):
		p.append({"id": "path/%d" % i, "kind": "sill", "wood": "weathered_pine", "size": Vector3(1.0, 0.04, 0.19), "at": Vector3(door, 0.03, pz)})
		pz += 0.2
		i += 1
	return p
