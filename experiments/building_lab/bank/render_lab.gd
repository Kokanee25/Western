extends SceneTree
## The bank's layouts (#2187) in the game's street scene's sky, light and look, out in the desert (as
## railroad_saloon/render_lab.gd), faced as on their lot. For comparing the layouts only: the brick is this lab's trial
## (brick_trial.gdshader), the counter and desks plain boxes. Untyped where it names game classes (-s scripts).
##
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-driver vulkan \
##       -s res://experiments/building_lab/bank/render_lab.gd -- --layout=a,b,c --out=DIR [--views=front,room] [--size=960x540]

const ORIGIN := Vector3(-40.0, 0.0, -60.0)
## view: [camera, looked at (the building's space), fov, hour]
const VIEWS := {
	"front": [Vector3(-3.6, 1.6, -13.5), Vector3(5.2, 3.6, 2.0), 50.0, 17.0],
	"room": {"a": [Vector3(6.0, 2.85, 0.75), Vector3(2.6, 2.3, 8.0), 74.0, 11.0], "b": [Vector3(9.2, 2.85, 0.8), Vector3(5.2, 2.2, 8.0), 74.0, 11.0],
		"c": [Vector3(6.9, 2.85, 0.8), Vector3(2.6, 2.3, 8.0), 74.0, 11.0]},
	"sight": {"a": [Vector3(4.6, 1.9, -9.0), Vector3(3.9, 2.6, 0.0), 26.0, 21.0], "b": [Vector3(3.6, 1.9, -9.0), Vector3(3.4, 2.6, 0.0), 26.0, 21.0],
		"c": [Vector3(4.6, 1.9, -9.0), Vector3(3.9, 2.6, 0.0), 26.0, 21.0]},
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
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.get_node(^"DebugOverlay").visible = false
	var street = main.get_node(^"GameViewport/TestStreet")
	var vp = main.get_node(^"GameViewport")
	vp.size = size
	var clock = street.get_node(^"DayCycle")
	clock.set_physics_process(false)
	var player = street.get_node(^"Player")
	player.input_enabled = false
	for w in player.weapons:
		w.visible = false
	player.global_position = Vector3(0, -50, 0)
	var at := ORIGIN
	at.y = float(load("res://src/world/town_layout.gd").ground_height(ORIGIN.x, ORIGIN.z)) + 0.02
	var frame := Transform3D(Basis(), at)
	var cam := Camera3D.new()
	cam.far = 900.0
	street.add_child(cam)
	cam.current = true
	print("street up at %d s" % (Time.get_ticks_msec() / 1000))
	for layout: String in layouts:
		var building = load("res://experiments/building_lab/bank/bank_building.gd").new()
		building.spec_path = "res://experiments/building_lab/bank/layout_%s.json" % layout
		building.name = "Bank"
		building.structure_id = StringName("bank_lab_" + layout)
		building.transform = frame
		street.add_child(building)
		var leaves: Array = []
		for m in building.get_members():
			if String(m.member_id).contains("/door_"):
				building.unbatch(m)
				leaves.append(m)
		for i in 30:
			await physics_frame
		for v: String in VIEWS:
			if not only.is_empty() and not only.has(v):
				continue
			var view: Array = VIEWS[v][layout] if VIEWS[v] is Dictionary else VIEWS[v]
			for m in leaves:
				m.visible = v == "front"  # (open leaves; left off inside and for the look in at night)
			clock.set_time(float(view[3]))
			cam.global_position = frame * (view[0] as Vector3)
			cam.look_at(frame * (view[1] as Vector3), Vector3.UP)
			cam.fov = float(view[2])
			for i in 24:
				await process_frame
			await load("res://src/render/room_light.gd").settle(self, 60)
			for i in 6:
				await process_frame
			vp.get_texture().get_image().save_png("%s/%s_%s.png" % [out_dir, layout, v])
			print("saved %s %s at %d s" % [layout, v, Time.get_ticks_msec() / 1000])
		building.queue_free()
		await process_frame
	quit()
