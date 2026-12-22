extends SceneTree
## The first house's three layouts (#2190), each built from its spec in the game's own street (its sky, light and
## look) out in the desert where the building lab works, seen from Main Street as it would stand on its lot: set back
## 15 ft behind a picket fence, a plank path to its door. For the comparison only (the yard here is a stand-in: the
## plan says what goes in it, the next step places it in the valley).
## Untyped where it names game classes: -s scripts compile before autoloads.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/building_lab/house/render_lab.gd -- \
##       --out=DIR [--houses=a,b,c] [--views=day,dusk] [--size=960x540]
##
## Minutes a view under lavapipe; never two runs at once.

const ORIGIN := Vector3(-40.0, 0.0, -60.0)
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
	"day": [Vector3(13.2, 1.7, -15.5), Vector3(6.6, 3.1, 2.0), 50.0, 14.5],
	"dusk": [Vector3(1.6, 1.7, -12.5), Vector3(6.6, 3.0, 2.0), 54.0, 19.4],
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
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	(main.get_node(^"DebugOverlay") as CanvasLayer).visible = false
	var street: Node3D = main.get_node(^"GameViewport/TestStreet")
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	var clock = street.get_node(^"DayCycle")
	clock.set_physics_process(false)
	var player = street.get_node(^"Player")
	player.input_enabled = false
	for w in player.weapons:
		w.visible = false
	player.global_position = Vector3(0, -50, 0)
	var at := ORIGIN
	at.y = float(load("res://src/world/town_layout.gd").ground_height(ORIGIN.x, ORIGIN.z))
	var cam := Camera3D.new()
	cam.far = 900.0
	street.add_child(cam)
	cam.current = true
	for key: String in houses:
		var h: Dictionary = HOUSES[key]
		var made: Array[Node] = []
		var b = load("res://src/structures/spec_building.gd").new()
		b.spec_path = "res://experiments/building_lab/house/specs/house_%s.json" % key
		b.name = "House"
		b.structure_id = StringName("house_%s_lab" % key)
		b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(h.turn))), at + Vector3(float(h.x), 0, 0))
		street.add_child(b)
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
			street.add_child(deck)
			made.append(deck)
		var yard = load("res://src/structures/yard_structure.gd").new()
		yard.structure_id = StringName("house_%s_yard" % key)
		yard.pieces = _yard(float(h.door), key == "b")
		yard.position = at
		street.add_child(yard)
		made.append(yard)
		for i in 40:
			await physics_frame
		for v: String in views:
			var view: Array = VIEWS[v]
			clock.set_time(float(view[3]))
			cam.global_position = at + (view[0] as Vector3)
			cam.look_at(at + (view[1] as Vector3), Vector3.UP)
			cam.fov = float(view[2])
			for i in 40:
				await process_frame
			await create_timer(4.0).timeout
			await load("res://src/render/room_light.gd").settle(self)
			for i in 8:
				await process_frame
			var path := "%s/%s_%s.png" % [out_dir, key, v]
			vp.get_texture().get_image().save_png(path)
			print("saved %s" % path)
		for n in made:
			n.queue_free()
		for i in 10:
			await physics_frame
	quit()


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
