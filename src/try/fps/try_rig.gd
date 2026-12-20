class_name TryRig
## `try fps on` (#2091): your hands and arms as ChatGPT's playable first-person project builds them
## (the private Studio's `chatgpt/fps-1`, b7c2041, `fps/src/weapons/held_hand.gd` `source()`; made by
## ChatGPT, ported here, its numbers kept): Harlan's V31-G MetaHuman hand and forearm, already cut in
## hand space, a `.rig` a side (rest geometry, inverse binds, weights, UVs, normals and triangles for
## the hand, the cuff and its trim, the sleeve and its trim; 17 bones), dressed in ChatGPT's own
## materials (its painted skin, its linen cuff and wool sleeve on `rig_cloth.gdshader`).
##
## The files are Sean's MetaHuman, so private (#692): never in this repo. They're fetched from the
## Studio's main into the git-ignored `DIR` (tools/characters/fetch_private.sh --fps-rig); without
## them the switch keeps the game's own hands. HeldHand asks `source(side)` in place of its own cut
## when `in_use()`; the dictionary has the same keys as `HeldHand.source`'s, so everything else
## (the holds, the grip solves, the poses, the thumb, the sway) is the game's.

const DIR := "res://assets/people/private/try_fps/"
const SKIN := "harlan_fp_fp_skin_base.png"
const LINEN := "harlan_fp_linen_albedo.png"
const WOOL := "harlan_fp_wool_albedo.png"
## Where the files are read from (DIR; a test points it at a stand-in rig).
static var dir := DIR
const CLOTH_SHADER := "res://src/try/fps/rig_cloth.gdshader"
## The five skinned surfaces, in the file's order: his skin, the cuff's trim, the cuff, the sleeve,
## the sleeve's trim.
const SURFACES := ["Arm", "FpCuffs", "FpCuffs1", "FpSleeves", "FpSleeves1"]
## The trims' colour and metal (ChatGPT's: a worn brown with a sheen).
const TRIM := Color("886340")

static var _sources := {}


## The rig's files are here (fetched from the Studio).
static func available() -> bool:
	return FileAccess.file_exists(dir + "right.rig") and FileAccess.file_exists(dir + "left.rig")


## The hands are ChatGPT's: the switch is on and its files are here and read (a broken file: the
## game's own hands).
static func in_use() -> bool:
	return Try.on(&"fps") and available() and not source("r").is_empty() and not source("l").is_empty()


## Forgets the loaded hands (HeldHand.reset).
static func reset() -> void:
	_sources.clear()


## One side's hand ("r" or "l"), in HeldHand.source's shape: names, rests, rest_curl, skin, parts
## (each {name, mesh, material, sways, try}), mesh and material (his skin), points (his skin's
## vertices by bone), triangles, forearm_dir. Empty if the file can't be read.
static func source(side: String) -> Dictionary:
	if _sources.has(side):
		return _sources[side]
	var out := {}
	_sources[side] = out
	var file := FileAccess.open(dir + ("right" if side == "r" else "left") + ".rig", FileAccess.READ)
	if file == null:
		return out
	var names: Array = ["forearm_" + side, "hand_" + side]
	for f: String in HeldHand.FINGERS + ["thumb"]:
		for i in 3:
			names.append("finger_%s_%s_%d" % [f, side, i])
	var rests := {}
	var skin := Skin.new()
	for i in names.size():
		var b := file.get_buffer(48).to_vector3_array()
		var inverse := Transform3D(b[0], b[1], b[2], b[3])
		skin.add_bind(i, inverse)
		rests[names[i]] = inverse.affine_inverse().orthonormalized()
	var points := {}
	var parts := []
	# The rests are already in the painted men's finger frames; this only measures each bone's curl.
	var curl := HeldHand._canonical_fingers(rests.duplicate(), side)
	var along: Vector3 = ((rests[names[0]] as Transform3D).origin - (rests[names[1]] as Transform3D).origin).normalized()
	var wrist: Vector3 = (rests[names[1]] as Transform3D).origin
	var count := 0
	for slot in SURFACES.size():
		var n := file.get_32()
		var ni := file.get_32()
		if n <= 0 or file.get_position() + n * 68 + ni * 4 > file.get_length():
			return _broken(side)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var vertices := file.get_buffer(12 * n).to_vector3_array()
		a[Mesh.ARRAY_VERTEX] = vertices
		a[Mesh.ARRAY_NORMAL] = file.get_buffer(12 * n).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = file.get_buffer(8 * n).to_vector2_array()
		var joints := file.get_buffer(16 * n).to_int32_array()
		var weights := file.get_buffer(16 * n).to_float32_array()
		file.get_buffer(4 * n)  # an alpha a vertex, unused by ChatGPT's project too
		a[Mesh.ARRAY_BONES] = joints
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = file.get_buffer(4 * ni).to_int32_array()
		count += ni / 3
		var colors := PackedColorArray()
		for v in n:
			if slot == 0:
				var best := v * 4
				for j in range(1, 4):
					if weights[4 * v + j] > weights[best]:
						best = 4 * v + j
				var key: String = names[joints[best]]
				var pts: PackedVector3Array = points.get(key, PackedVector3Array())
				pts.append(vertices[v])
				points[key] = pts
			else:
				# How far each point of the cloth swings (the sway's weight, in the colour's alpha):
				# none at the wrist, most a hand's width up the forearm, less towards the elbow.
				var z: float = (vertices[v] - wrist).dot(along)
				var weight := smoothstep(0.012, 0.05, z) * (1.0 - 0.80 * smoothstep(0.05, 0.25, z))
				colors.append(Color(1, 1, 1, weight if slot >= 3 else 0.18))
		if slot > 0:
			a[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		parts.append({"name": SURFACES[slot], "mesh": mesh, "material": _material(slot),
				"sways": slot >= 2, "try": true})
	if file.get_position() != file.get_length():
		return _broken(side)
	out.merge({"skin": skin, "rests": rests, "names": names, "mesh": parts[0].mesh,
			"material": parts[0].material, "parts": parts, "points": points, "rest_curl": curl,
			"triangles": count, "forearm_dir": along})
	return out


static func _broken(side: String) -> Dictionary:
	push_warning("TryRig: %s.rig isn't the format ChatGPT's project writes: the game's hands instead" % side)
	_sources[side] = {}
	return {}


## ChatGPT's materials: his skin painted, the cuff (linen) and sleeve (wool) on the folds' cloth
## shader, the trims a worn metal.
static func _material(slot: int) -> Material:
	if slot == 2 or slot == 3:
		var cloth := ShaderMaterial.new()
		cloth.shader = load(CLOTH_SHADER) as Shader
		var tex := dir + (LINEN if slot == 2 else WOOL)
		if ResourceLoader.exists(tex):
			cloth.set_shader_parameter(&"fabric", load(tex))
		cloth.set_shader_parameter(&"linen", slot == 2)
		return cloth
	var std := StandardMaterial3D.new()
	std.roughness = 0.75
	if slot == 0:
		if ResourceLoader.exists(dir + SKIN):
			std.albedo_texture = load(dir + SKIN) as Texture2D
		std.albedo_color = HeldHand.SKIN_TINT
		std.metallic_specular = 0.29
	else:
		std.albedo_color = TRIM
		std.metallic = 0.61
	return std
