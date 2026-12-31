extends SceneTree
## Memory a member of the hotel's extras costs, beside our chair (#2178; CLAUDE.md: <= 15 KB a member):
## N of each kit prop spawned on a floor and left to come to rest (their resting members' nodes put
## away, as in the game), Godot's static memory before and after. Headless the rendering server is the
## dummy one, which keeps each mesh's arrays in RAM as a GPU keeps them (tools/member_memory.gd), so the
## drawn meshes are in it; textures aren't (their imported sizes are in the README).
##
##   godot --headless -s res://experiments/prop_lab/hotel_extras/memory.gd -- [--n=6] [--part=0/4]

const IDS := [&"chair", &"dining_chair", &"parlour_mantel", &"square_piano", &"china_cabinet", &"tall_clock", &"mantel_clock", &"ore_cabinet",
	&"bedside_cabinet", &"copper_bath", &"hotel_screen", &"hotel_trunk", &"parlour_palm", &"polish_box", &"bed_linen", &"hotel_piano_stool", &"velvet_curtains",
	&"service_annunciator", &"hotel_tariff", &"hotel_safe", &"parlour_rug", &"stair_runner_step", &"hat_case", &"gladstone_bag", &"brass_spittoon",
	&"silver_tea_service", &"napkin_ring", &"wine_goblet", &"silver_castor", &"bracket_lamp"]

var n := 6
var ids: Array = IDS


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--part="):  # i/of: a share of them, to run several at once
			var of := a.substr(7).split("/")
			ids = ids.filter(func(id: StringName) -> bool: return IDS.find(id) % int(of[1]) == int(of[0]))
	_run.call_deferred()


func _run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	root.add_child(ground)
	var PK = load("res://src/props/prop_kit.gd")
	for id: StringName in ids:
		# One first, so what's made once for every copy (the model's parts, the look) isn't counted.
		var first = PK.make(id)
		root.add_child(first)
		first.position = Vector3(-100, 0, -100)
		for i in 30:
			await physics_frame
		var before := OS.get_static_memory_usage()
		var made := []
		for i in n:
			var p = PK.make(id)
			root.add_child(p)
			p.position = Vector3((i % 10) * 3.0, 0.0, float(i / 10) * 3.0 + IDS.find(id) * 6.0)
			made.append(p)
		for i in 90:
			await physics_frame
		var after := OS.get_static_memory_usage()
		var members: int = made[0].get_members().size() if made[0].has_method(&"get_members") else 1
		var resting := made.filter(func(p): return p.get(&"resting")).size()
		var tris := 0
		var vb := 0
		for m in (made[0].get_members() if made[0].has_method(&"get_members") else []):
			var mesh: Mesh = m.drawn_mesh() if m.has_method(&"drawn_mesh") else null
			if mesh:
				for s in mesh.get_surface_count():
					var arr := mesh.surface_get_arrays(s)
					tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arr[Mesh.ARRAY_INDEX] != null else 0
					vb += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var kb := (after - before) / 1024.0
		print("RESULT %s: %d members; %d of %d resting; %.1f KB a prop, %.1f KB a member; drawn %d triangles, %d vertices a prop" % [
				id, members, resting, n, kb / n, kb / n / members, tris, vb])
	quit()
