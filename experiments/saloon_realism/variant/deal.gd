extends RefCounted
## The existing playing-card and chip meshes, posed for a paused visual test only.
## The table and all of its breakable members remain the game's own.
const Cards := preload("res://src/props/playing_cards.gd")
const TABLE := Vector3(9.1, 0.761, 10.55)
const FILE := "res://experiments/saloon_realism/variant/dressing.json"


static func entries() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(FILE)) as Array


static func chip() -> ArrayMesh:
	# The source disc's faces point inwards under Godot's clockwise culling.
	# Correct just the triangle order in a local mesh. Preserve the shared source.
	var original := Cards.chip_mesh()
	var arrays := original.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices := PackedInt32Array()
	for i in range(0, pos.size(), 3):
		var cross_product := (pos[i+1]-pos[i]).cross(pos[i+2]-pos[i])
		if cross_product.dot(normals[i]) > 0.0:
			indices.append_array([i,i+2,i+1])
		else:
			indices.append_array([i,i+1,i+2])
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.surface_set_material(0, original.surface_get_material(0))
	return result


static func loose_hand(parent: Node3D, center: Vector3) -> int:
	var count := 0
	# Fan the nearer hand over five thin layers. The far hand is face down.
	for hand in [[0.090, 0.340, 11.0, [8, 34, 20, 46, 12]], [-0.026, -0.346, 186.0, [52,52,52]]]:
		var faces: Array = hand[3]
		var turn := Basis(Vector3.UP, deg_to_rad(float(hand[2])))
		for i in faces.size():
			var step := float(i) - (faces.size()-1) * 0.5
			var card := MeshInstance3D.new()
			card.mesh = Cards.card_mesh()
			card.position = center + Vector3(hand[0], 0.00065 + i * 0.00123, hand[1]) + turn * Vector3(step*0.030,0,step*step*0.003)
			card.basis = turn * Basis(Vector3.UP, deg_to_rad(-step*12.0))
			parent.add_child(card)
			card.set_instance_shader_parameter("card", float(faces[i]))
			count += 1
	var pot := MultiMesh.new()
	pot.transform_format = MultiMesh.TRANSFORM_3D
	pot.use_colors = true
	pot.mesh = chip()
	var stacks := [[-0.037,0.041,5,1],[0.009,0.023,3,2],[-0.026,-0.012,7,0],[0.058,0.073,1,0],[0.061,-0.017,2,1]]
	pot.instance_count = 18
	var index := 0
	for stack: Array in stacks:
		for j in stack[2]:
			var at := center + Vector3(stack[0]+0.0008*sin(j*3.0), Cards.CHIP_H * (j+0.5), stack[1])
			pot.set_instance_transform(index,Transform3D(Basis(Vector3.UP, j*1.8), at))
			pot.set_instance_color(index,Cards.CHIP_COLOURS[stack[3]])
			index += 1
	var chips := MultiMeshInstance3D.new()
	chips.multimesh = pot
	parent.add_child(chips)
	return count + index


static func arrange(building: Node3D) -> Node3D:
	# Only used while the tree is paused. Retain the kit props' actual behaviours,
	# but do not run physics or let this temporary arrangement into a save.
	var tray := Node3D.new()
	tray.name = "Deal06"
	building.add_child(tray)
	var floor_y: float = building.get("floor_top")
	var factory: Variant = load("res://src/props/prop_dressing.gd")
	var placed: Dictionary = factory.place(tray, entries(), floor_y, "saloon_realism06")
	tray.set_meta("placed", placed.size())
	tray.set_meta("pieces", loose_hand(tray, TABLE + Vector3.UP * floor_y))
	return tray
