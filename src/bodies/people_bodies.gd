class_name PeopleBodies
## The bodies made from MakeHuman by tools/blender/make_people.py (assets/people/<id>.glb): a real
## man's skin and head, fitted to our skeleton and the body envelope, skinned to our 17 bones.
## `build()` gives HumanBody the same thing BodyMesh.build() does — {bones, rests, shapes} with
## every shape cut into a piece per body part — with the generated skin, head and clothes (shirt,
## trousers, vest, draped coat, tie) in place of the lofted ones, plus `textures`: each generated
## garment's baked pixel texture (assets/people/<id>_<garment>.png). What the model doesn't have
## (boots, belts, hat) still comes from BodyMesh, fitted to the same envelope. With no generated
## body (or `model` empty), it's BodyMesh as before.

## A MetaHuman's maps beyond the GLB's own, by name (#2127: HumanBody._mh_material's hooks).
const MH_EXTRA_MAPS: Array[String] = ["cavity", "wrinkle_a", "wrinkle_mask_a", "wrinkle_b", "wrinkle_mask_b"]
## A MetaHuman's eyes' two overlay meshes (#2127): Unreal's own, laid in beside his GLB as <model>_eyes.glb
## by the Studio (its studio/routes/metahuman_eyes.py), the lids' shadow and the tear line. HumanBody draws
## them with their own shaders only; a man without the file has neither.
const MH_EYE_OVERLAYS: Array[String] = ["eyeshade", "tearline"]
## A dressed MetaHuman's scalp (#2127 step 5, #2133): the skin the Studio took away under his hat, laid in
## as <model>_scalp.glb (its studio/routes/metahuman_scalp.py). It's drawn as his head is and only when he
## goes without the hat: under one it would come through the crown at his lighter levels.
const SCALP := "scalp"
const PATH := "res://assets/people/%s.glb"
## Each generated garment's baked pixel texture.
const TEXTURE_PATH := "res://assets/people/%s_%s.png"
## The "quantise once" set: a whole man's <id>_skin_smooth.png / <id>_head_smooth.png
## (tools/blender/fit_tripo.py --smooth: no squares, no palette) where they exist. Off by default.
static var smooth_paint := false
## A Studio man's shoulder helpers (issue #388). His fit blends his chest into his upper arm over
## his deltoid, and linear blend skinning turned 150 degrees (hands up) folds that blend in: his
## upper arm went thin from the shoulder to halfway down (0.63 of its width a fifth of the way, the
## doctor). Each shoulder gets a helper bone turned this share of the way from his chest to his
## upper arm about the shoulder joint (as his collarbone and shoulder blade take part of a raised
## arm), and each vertex's chest/upper arm blend is spread chest -> helper -> upper arm, so none
## blends across more than the larger part of the turn. Measured by tools/characters/arm_measure.py
## (tools/characters/arm_dump.gd). 0: off.
static var shoulder_share := 0.35
## What make_people.py did for him (and what it measured, like his skin tone).
const REPORT_PATH := "res://assets/people/%s.json"
## His painted textures (tools/paint_bake.gd + tools/paint/finish.py, or
## rodin_portrait_build.write_painted): per shape, the texture <id>_paint_<shape>.png and the rect
## of the shape's UVs it covers; and his own `look` (the painted mode's values), if he has one.
const PAINT_PATH := "res://assets/people/%s_paint.json"
## Garments an outfit turns on or off (the rest of a generated body is always worn).
const OUTFIT_KEYS := ["shirt", "vest", "coat", "trousers", "boots", "bandana", "hat"]

static var _cache := {}
## Each generated head's hat fit (BodyMesh.build's `hat_fit`), measured when it's loaded.
static var _hat_fits := {}
## Where the hat's band sits: this far above his eyes (the eyes are where the face painter puts
## them, EYE_HEIGHT), low on the brow so the brim shades them, as in the painting.
const BAND_ABOVE_EYES := 0.045
const EYE_HEIGHT := 1.655


static func has_model(model: StringName) -> bool:
	return model != &"" and ResourceLoader.exists(PATH % glb_of(model))


## A lighter level of a man (#889, the MetaHumans at town scale): his report says `lod` = {of: the
## model whose GLB he is drawn from, keep: shape -> share of its triangles kept (Godot's own mesh
## simplifier, ImporterMesh.generate_lods), cards: shape -> one groom card in N kept, drop: shapes
## left out}. The level's own report is a copy of the man's (his proportions, eyes, skeleton), with
## `textures_from` naming the man's textures. Written by the Studio (tools/metahuman_to_game.sh).
static func glb_of(model: StringName) -> StringName:
	var lod: Variant = report(model).get("lod")
	return StringName(lod.get("of", model)) if lod is Dictionary else model


static func build(anatomy: Anatomy, outfit: Dictionary, model: StringName) -> Dictionary:
	if not has_model(model):
		return BodyMesh.build(anatomy, outfit)
	var generated := _load(anatomy, model)
	if generated.is_empty():
		return BodyMesh.build(anatomy, outfit)
	# Boots, belts and the hat are still BodyMesh's; the hat is fitted to this man's own head.
	# A model that comes dressed ("whole" in his report: a Tripo man, tools/blender/fit_tripo.py)
	# wears nothing of BodyMesh's.
	var data := BodyMesh.build(anatomy, outfit, _hat_fits.get(model, {}))
	var shapes: Dictionary = (data.shapes as Dictionary).duplicate()
	var whole := _is_whole(model)
	# BodyMesh's lofts are the shared anatomy's shape: a man with his own proportions (#696) wears
	# only what his model has.
	if not anatomy.maps.is_empty() and not whole:
		push_warning("PeopleBodies: %s has his own proportions but isn't whole: BodyMesh's clothes left off" % model)
	# What a whole man may still wear of BodyMesh's (his report's `wears`: a MetaHuman's hat, #889,
	# so his repeats don't read as clones), and what of his own goes under it (`under_hat`: his hair
	# cards would come through the crown).
	var info := report(model)
	var hatted := false
	if whole or not anatomy.maps.is_empty():
		var wears: Array = info.get("wears", [])
		for k: String in shapes.keys():
			if not k in wears:
				shapes.erase(k)
		hatted = shapes.has("hat")
	# A man with his own hat (a MetaHuman dressed in the bundle's, #1282) wears it, not BodyMesh's,
	# when his outfit has a hat, and goes bareheaded (his hair showing) when it hasn't.
	var own_hat := whole and generated.has("hat")
	if own_hat:
		for k: String in ["hat", "hat_brim", "hat_band"]:
			shapes.erase(k)
		hatted = bool(outfit.get("hat", false))
	# A man with his own tie doesn't also wear the old lofted bandana (it floats off his neck).
	if generated.has("cravat"):
		shapes.erase("bandana")
	var textures := {}
	var under_hat: Array[String] = []
	for k: String in generated:
		if k == "fingers" or k.begins_with("_"):
			continue
		# His bandanas (tools/faces/bandana.py): the one over his face when he's masked, else the one
		# at his neck if he wears a bandana; never both.
		if k == "bandana_mask" and not outfit.get("mask", false):
			continue
		if k == "bandana" and (outfit.get("mask", false) or not outfit.get("bandana", false)):
			continue
		# His own hat's brim and band go with his hat: a man not wearing one wears neither.
		if k in ["hat_brim", "hat_band"] and not shapes.has("hat") and not whole:
			continue
		if hatted and (k == SCALP or k in info.get("under_hat", [])):
			# Under his hat: made with him, not drawn till it's off (HumanBody.bare_head).
			under_hat.append(k)
		if own_hat and k == "hat" and not hatted:
			continue
		# What a cast man goes without (config/private_cast.json `off`: his beard, his mustache).
		if k in outfit.get("off", []):
			continue
		# His own skin and head always; a garment only if this outfit has it (a man without a coat
		# on doesn't get the model's coat), and anything BodyMesh doesn't make (the tie). A whole
		# man wears every piece his model came with (his own coat and hat, fitted as pieces).
		if k in ["skin", "head"] or shapes.has(k) or not k in OUTFIT_KEYS or whole:
			shapes[k] = generated[k]
			var png := TEXTURE_PATH % [_textures_of(model, k), k]
			if smooth_paint and ResourceLoader.exists(TEXTURE_PATH % [model, k + "_smooth"]):
				png = TEXTURE_PATH % [model, k + "_smooth"]
			if ResourceLoader.exists(png):
				textures[k] = load(png)
	var face := TEXTURE_PATH % [model, "face"]
	if ResourceLoader.exists(face):
		textures["face"] = load(face)
	var ao := TEXTURE_PATH % [model, "head_ao"]
	if ResourceLoader.exists(ao):
		textures["head_ao"] = load(ao)
	var out := {"bones": data.bones, "rests": data.rests, "shapes": shapes, "model": model, "textures": textures,
			"whole": whole, "under_hat": under_hat}
	# A MetaHuman (#2108): his maps for the Studio's skin, eyes and grooms (HumanBody._mh_material),
	# his skin's pores and his grooms' flow maps laid in beside his GLB by the Studio.
	if is_metahuman(model):
		var maps := {}
		var own_maps: Dictionary = generated.get("_maps", {})
		for k: String in shapes:
			var m := {}
			if own_maps.has(k):
				m = (own_maps[k] as Dictionary).duplicate()
			var flow := TEXTURE_PATH % [_textures_of(model, "flow_" + k), "flow_" + k]
			if ResourceLoader.exists(flow):
				m["flow"] = load(flow)
			# #2109's export (#2127): a cavity map and Unreal's wrinkle maps and masks, laid beside his
			# GLB as <name>_<shape> (none yet: the skin's hooks wait for them).
			for extra: String in MH_EXTRA_MAPS:
				var path := TEXTURE_PATH % [_textures_of(model, extra + "_" + k), extra + "_" + k]
				if ResourceLoader.exists(path):
					m[extra] = load(path)
			maps[k] = m
		var pores := TEXTURE_PATH % [_textures_of(model, "skin_pores"), "skin_pores"]
		if ResourceLoader.exists(pores):
			out["pores"] = load(pores)
		out["mh_maps"] = maps
	# His own fingers, a mesh a finger bone (HumanBody._own_fingers), if he was fitted with them.
	if generated.has("fingers"):
		out["fingers"] = generated.fingers
	# Painted from the painting: per shape, a texture, the UV rect it covers and how many texels a
	# side make one of its squares (the face: three, so its eyes can be drawn finer).
	var paint := {}
	var paint_squares := {}
	if FileAccess.file_exists(PAINT_PATH % model):
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PAINT_PATH % model))
		if p is Dictionary:
			# His own painted look (the painted mode's values), over HumanBody.paint_look's.
			var own := {}
			for k: String in ((p as Dictionary).get("look", {}) as Dictionary):
				own[StringName(k)] = float(p.look[k])
			out["paint_look"] = own
			for shape: String in ((p as Dictionary).get("shapes", {}) as Dictionary):
				var png := TEXTURE_PATH % [model, "paint_" + shape]
				if shapes.has(shape) and ResourceLoader.exists(png):
					textures["paint_" + shape] = load(png)
					var r: Array = p.shapes[shape].uv_rect
					paint[shape] = Vector4(r[0], r[1], r[2], r[3])
					paint_squares[shape] = float(p.shapes[shape].get("texels_per_square", 1))
	out["paint"] = paint
	out["paint_squares"] = paint_squares
	# His skinned hands' finger bones (tools/blender/fit_tripo.py skinned_hands): each one's rest.
	# Every man has the finger bones in his skeleton (#696); a man whose skin isn't weighted to them
	# has them at the anatomy's fingers (HumanBody._add_finger_bones), drawn fingers on his hands.
	out["finger_bone_names"] = finger_bone_names()
	if info.has("finger_bones"):
		out["finger_bones"] = info.finger_bones
	out["skeleton"] = generated.get("_skeleton", {})
	var tone: Variant = skin_tone_of(model)
	if tone is Color:
		out["skin_tone"] = tone
	var bind := _shoulder_bind(model, anatomy)
	if bind >= 0:
		out["shoulders"] = {"bind": bind, "share": shoulder_share,
				"pivots": [anatomy.segments[&"upper_arm_r"].a, anatomy.segments[&"upper_arm_l"].a]}
	return out


## Where his shoulder helpers' binds are (after the anatomy's bones, the finger bones and the
## deform bones, DeformRig), or -1 for a man without them (shoulder_share 0, not the Studio's, his
## model weighted to its own clavicles, or an anatomy not loaded).
static func _shoulder_bind(model: StringName, anatomy: Anatomy) -> int:
	var info := report(model)
	if shoulder_share <= 0.0 or not String(info.get("made_by", "")).contains("Character Studio"):
		return -1
	if bool((info.get("skeleton", {}) as Dictionary).get("clavicle", false)) if info.get("skeleton") is Dictionary else false:
		return -1
	for sid: StringName in [&"chest", &"upper_arm_r", &"upper_arm_l"]:
		if not anatomy.segments.has(sid):
			return -1
	return DeformRig.first_bind(anatomy) + DeformRig.NAMES.size()


## Each vertex blended between his chest and an upper arm (f of the way to the arm) blended instead
## between the chest and that side's helper (f under the share) or the helper and the arm: the same
## two slots of its four, the same total.
static func _spread_shoulders(bones: PackedInt32Array, weights: PackedFloat32Array, index: Dictionary, bind: int) -> void:
	var chest: int = index[&"chest"]
	var arms := [int(index[&"upper_arm_r"]), int(index[&"upper_arm_l"])]
	var s := shoulder_share
	for v in bones.size() / 4:
		var c := -1
		for k in 4:
			if bones[v * 4 + k] == chest and weights[v * 4 + k] > 0.0:
				c = v * 4 + k
		if c < 0:
			continue
		for side in 2:
			var u := -1
			for k in 4:
				if bones[v * 4 + k] == arms[side] and weights[v * 4 + k] > 0.0:
					u = v * 4 + k
			if u < 0:
				continue
			var pair := weights[c] + weights[u]
			var f := weights[u] / pair
			if f < s:
				weights[c] = pair * (1.0 - f / s)
				bones[u] = bind + side
				weights[u] = pair * f / s
			else:
				bones[c] = bind + side
				weights[c] = pair * (1.0 - f) / (1.0 - s)
				weights[u] = pair * (f - s) / (1.0 - s)
			break


## One shoulder helper: its bone, the chest's and the arm's, and the numbers its pose takes.
class ShoulderBone:
	var bone: int
	var chest: int
	var arm: int
	var pivot: Vector3
	var rest: Transform3D
	var chest_unrest: Transform3D
	var arm_unrest: Transform3D
	var share: float


## His shoulder helpers (`data.shoulders`, from build()), added to his skeleton and skin after his
## finger bones; [] for a man without them. Pose them each tick with pose_shoulders.
static func add_shoulders(skeleton: Skeleton3D, skin: Skin, data: Dictionary, bone_parts: Array) -> Array[ShoulderBone]:
	var out: Array[ShoulderBone] = []
	var sh: Dictionary = data.get("shoulders", {})
	if sh.is_empty():
		return out
	# His pieces' helper weights name these binds: a finger rig cut short would have moved them.
	if skin.get_bind_count() != int(sh.bind):
		push_error("PeopleBodies: %s's shoulder helpers expect bind %d, his skin has %d" % [data.model, sh.bind, skin.get_bind_count()])
		return out
	var chest := bone_parts.find(&"chest")
	for k in 2:
		var e := ShoulderBone.new()
		# From his clavicle (DeformRig, posed before these) where his skeleton has one: the helper
		# then carries the shoulder girdle's rise into the blend, not his chest's.
		var clav := skeleton.find_bone("clavicle_" + ("r" if k == 0 else "l"))
		e.pivot = sh.pivots[k]
		e.rest = Transform3D(Basis.IDENTITY, e.pivot)
		e.bone = skeleton.get_bone_count()
		skeleton.add_bone("shoulder_" + ("r" if k == 0 else "l"))
		skeleton.set_bone_rest(e.bone, e.rest)
		skin.add_bind(e.bone, e.rest.affine_inverse())
		e.chest = clav if clav >= 0 else chest
		e.arm = bone_parts.find(&"upper_arm_r" if k == 0 else &"upper_arm_l")
		e.chest_unrest = skeleton.get_bone_rest(e.chest).affine_inverse()
		e.arm_unrest = skeleton.get_bone_rest(e.arm).affine_inverse()
		e.share = float(sh.share)
		out.append(e)
	return out


## Each helper turned its share of the way from his chest's (or clavicle's) move to his upper arm's,
## about the shoulder joint (his chest, clavicles and arms are root bones: their poses are in the
## skeleton's space).
static func pose_shoulders(skeleton: Skeleton3D, rig: Array[ShoulderBone]) -> void:
	for e in rig:
		skeleton.set_bone_pose(e.bone, shoulder_pose(e, skeleton.get_bone_pose(e.chest), skeleton.get_bone_pose(e.arm)))


## One helper's pose from his chest's (or clavicle's) pose and his upper arm's. HumanBody's flat rig
## (`_skel_rig_pose`, sixty-people step 5) has the same maths inline: change both.
static func shoulder_pose(e: ShoulderBone, chest_pose: Transform3D, arm_pose: Transform3D) -> Transform3D:
	var mc := chest_pose * e.chest_unrest
	var rel := mc.affine_inverse() * (arm_pose * e.arm_unrest)
	var b := Basis(Quaternion.IDENTITY.slerp(rel.basis.get_rotation_quaternion(), e.share))
	var part := Transform3D(b, e.pivot + (rel * e.pivot - e.pivot) * e.share - b * e.pivot)
	return mc * part * e.rest


## Whose texture a shape wears: his own, or (a copy made by tools/faces/talking_face.py, whose
## report says "textures_from") the man he was copied from, for what the copy didn't change.
static func _textures_of(model: StringName, shape: String) -> StringName:
	if ResourceLoader.exists(TEXTURE_PATH % [model, shape]):
		return model
	return StringName(report(model).get("textures_from", model))


## Whether the model is a MetaHuman laid in by the Character Studio (#889, tools/metahuman_to_game.sh
## writes his report's `game`): drawn with the Studio's skin, eyes and grooms (#2108).
static func is_metahuman(model: StringName) -> bool:
	var g: Variant = report(model).get("game")
	return g is Dictionary and String(g.get("from", "")).contains("metahuman_to_game")


## Whether the model comes dressed (his report says "whole": clothes, hat and all in his skin).
static func _is_whole(model: StringName) -> bool:
	return bool(report(model).get("whole", false))


## The model's report (assets/people/<model>.json: "whole", "eyes", "eye_gain", ...), or {}.
## Read once and kept (read-only) until the file changes: a man's build asks for it a dozen times
## (has_model, his levels, HumanBody's face, eyes and cuts), and parsing it each time slowed every
## man's set-up.
static var _reports := {}


## His model's skin tone (its report's `skin_tone`), or null if it gives none. HumanBody takes it
## before his parts are built: his hands make and cache his skin's texture (#1843).
static func skin_tone_of(model: StringName) -> Variant:
	if not has_model(model):
		return null
	var t: Array = report(model).get("skin_tone", [])
	return Color(t[0], t[1], t[2]) if t.size() >= 3 else null


static func report(model: StringName) -> Dictionary:
	var path := REPORT_PATH % model
	if not FileAccess.file_exists(path):
		return {}
	var stamp := FileAccess.get_modified_time(path)
	var kept: Variant = _reports.get(path)
	if kept is Array and kept[0] == stamp:
		return kept[1]
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out: Dictionary = info if info is Dictionary else {}
	out.make_read_only()
	_reports[path] = [stamp, out]
	return out


## The generated shapes ("skin", "head"), cut into pieces per bone. Cached per model and bone
## order (an anatomy not loaded, `Anatomy.new()`, has none: its pieces all land on bone 0, and
## cached by model alone they were every later man's: his head skinned to his pelvis).
static func _load(anatomy: Anatomy, model: StringName) -> Dictionary:
	var order := anatomy.segment_order()
	var key := "%s|%d|%s" % [model, hash(order), shoulder_share]
	if _cache.has(key):
		return _cache[key]
	var scene := load(PATH % glb_of(model)) as PackedScene
	var lod: Dictionary = report(model).get("lod", {}) if report(model).get("lod") is Dictionary else {}
	var out := {}
	if scene == null:
		_cache[key] = out
		return out
	var root := scene.instantiate()
	var index := {}
	for i in order.size():
		index[order[i]] = i
	# A skinned hand's finger bones come after the anatomy's (HumanBody adds them to its skeleton
	# in this order) and are cut into their hand's piece.
	var piece_of := {}
	var names := finger_bone_names()
	for k in names.size():
		index[StringName(names[k])] = order.size() + k
		piece_of[order.size() + k] = index.get(StringName("hand_" + String(names[k]).split("_")[2]), 0)
	# The deform bones (DeformRig, #696) after them, each cut into its segment's piece.
	var deform := DeformRig.bind_index(anatomy)
	for n: StringName in deform:
		index[n] = deform[n]
		piece_of[deform[n]] = index.get(DeformRig.PART_OF[n], 0)
	var centres := {}
	for i in order.size():
		centres[i] = anatomy.segment_center(order[i])
	var helper_bind := _shoulder_bind(model, anatomy)
	# Read every mesh first: whether his model has weights of its own for the deform bones (and his
	# fingers) is the whole model's, not a mesh's.
	var meshes := []
	var own := {"clavicle": false, "twist": false, "fingers": false}
	var found := root.find_children("*", "MeshInstance3D", true, false)
	var overlays: Array[Node] = []
	for beside: String in ["_eyes", "_" + SCALP]:
		if ResourceLoader.exists(PATH % (glb_of(model) + beside)):
			overlays.append((load(PATH % (glb_of(model) + beside)) as PackedScene).instantiate())
			found.append_array(overlays.back().find_children("*", "MeshInstance3D", true, false))
	for mi: MeshInstance3D in found:
		var shape := String(mi.name).to_lower().trim_prefix("body_").trim_prefix("cloth_")
		if mi.mesh == null:
			continue
		if shape.begins_with("finger_"):
			_own_finger(out, shape, mi)
			continue
		if shape in lod.get("drop", []):
			continue
		# The mesh's bone numbers are the skin's binds; ours are the anatomy's segment order.
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var remap := PackedInt32Array()
		if mi.skin:
			for b in mi.skin.get_bind_count():
				var name := mi.skin.get_bind_name(b)
				if name == &"" and skel:
					name = skel.get_bone_name(mi.skin.get_bind_bone(b))
				remap.append(index.get(StringName(name), 0))
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var xf := mi.global_transform if mi.is_inside_tree() else _to_root(mi)
		for i in verts.size():
			verts[i] = xf * verts[i]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in normals.size():
			normals[i] = (xf.basis * normals[i]).normalized()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		if uvs.size() != verts.size():
			uvs.resize(verts.size())
		var src_bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var src_weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := src_bones.size() / maxi(verts.size(), 1)
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(verts.size() * 4)
		weights.resize(verts.size() * 4)
		for v in verts.size():
			# Keep the four strongest, renormalised (the pieces take four).
			var pairs := []
			for k in per:
				var w := src_weights[v * per + k]
				if w > 0.0:
					var b := src_bones[v * per + k]
					pairs.append([remap[b] if b < remap.size() else b, w])
			pairs.sort_custom(func(a: Array, c: Array) -> bool: return a[1] > c[1])
			var total := 0.0
			for k in mini(4, pairs.size()):
				total += float(pairs[k][1])
			for k in 4:
				if k < pairs.size() and total > 0.0:
					bones[v * 4 + k] = pairs[k][0]
					weights[v * 4 + k] = float(pairs[k][1]) / total
		var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if (lod.get("cards", {}) as Dictionary).has(shape):
			tris = thin_cards(tris, verts.size(), int(lod.cards[shape]))
		# (His scalp as his head: the simplifier leaves an open edge as it is, so the two still meet.)
		var keep_as := "head" if shape == SCALP else shape
		if (lod.get("keep", {}) as Dictionary).has(keep_as):
			tris = simplified(verts, normals, uvs, tris, float(lod.keep[keep_as]))
		var has := DeformRig.has_own(bones, weights, anatomy)
		own.clavicle = own.clavicle or has.clavicle
		own.twist = own.twist or has.twist
		for i in bones.size():
			if weights[i] > 0.0 and bones[i] >= order.size() and bones[i] < order.size() + names.size():
				own.fingers = true
				break
		meshes.append([mi, shape, verts, normals, uvs, bones, weights, tris, xf])
		# A MetaHuman's own maps for the Studio's materials (#2108, HumanBody._mh_material): his
		# normal map and SRMF (glTF's metallic-roughness texture: R specular, G roughness, kept so by
		# the Studio's route), as Godot imported them with his GLB.
		var gm := mi.get_active_material(0) as StandardMaterial3D
		if gm != null and (gm.normal_texture != null or gm.roughness_texture != null):
			(out.get_or_add("_maps", {}) as Dictionary)[shape] = {"normal": gm.normal_texture, "srmf": gm.roughness_texture}
	for m: Array in meshes:
		var mi: MeshInstance3D = m[0]
		var shape: String = m[1]
		var verts: PackedVector3Array = m[2]
		var normals: PackedVector3Array = m[3]
		var uvs: PackedVector2Array = m[4]
		var bones: PackedInt32Array = m[5]
		var weights: PackedFloat32Array = m[6]
		var tris: PackedInt32Array = m[7]
		var xf: Transform3D = m[8]
		# His face's expressions (tools/faces/talking_face.py), carried into his pieces: each the
		# whole mesh's vertices in that expression.
		var blends := {}
		var am := mi.mesh as ArrayMesh
		if am != null and am.get_blend_shape_count() > 0:
			var bs := am.surface_get_blend_shape_arrays(0)
			for k in am.get_blend_shape_count():
				var bv: PackedVector3Array = (bs[k] as Array)[Mesh.ARRAY_VERTEX]
				for i in bv.size():
					bv[i] = xf * bv[i]
				blends[am.get_blend_shape_name(k)] = bv
		# His shoulder blends spread over his shoulder helpers, his chest's over his clavicles and his
		# limbs' along their twist bones where his model has none of its own (DeformRig.spread); his
		# pieces still cut by his own weights.
		var sb := bones.duplicate()
		var sw := weights.duplicate()
		if helper_bind >= 0:
			_spread_shoulders(sb, sw, index, helper_bind)
		if not own.clavicle or not own.twist:
			DeformRig.spread(verts, sb, sw, anatomy, not own.clavicle, not own.twist)
		# His eyes' vertex colours (the lids' shadow, the tear line's rim: the Studio's mh_face.py).
		var cols := PackedColorArray()
		if shape == "eyes" and mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != null:
			cols = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		out[shape] = BodyMesh.split_pieces(verts, normals, uvs, sb, sw, tris, centres, piece_of, blends, bones, weights, cols)
		if shape == "head":
			_hat_fits[model] = hat_fit(verts)
	root.free()
	for o in overlays:
		o.free()
	out["_skeleton"] = own
	_cache[key] = out
	return out


## The triangles of a mesh simplified to about `keep` of them (a lighter level, `lod.keep`): Godot's
## own simplifier (ImporterMesh.generate_lods, meshoptimizer: a chain of levels each about half the
## last), the level nearest the share asked for. The vertices stay as they are (the pieces keep only
## those a triangle uses), so his weights, UVs and blend shapes carry over untouched.
static func simplified(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array,
		tris: PackedInt32Array, keep: float) -> PackedInt32Array:
	if keep >= 1.0 or tris.size() < 3:
		return tris
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = tris
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(25.0, 60.0, [])
	var want := keep * tris.size()
	var best := tris
	for k in im.get_surface_lod_count(0):
		var idx := im.get_surface_lod_indices(0, k)
		if absf(idx.size() - want) < absf(best.size() - want):
			best = idx
	return best


## One groom card in `every` kept (a lighter level's `lod.cards`): a card is a piece of the mesh not
## joined to any other (MetaHuman's cards are strips of a few quads), found by the vertices its
## triangles share. Fewer, the same cards: a thinner beard, not a different one.
static func thin_cards(tris: PackedInt32Array, nverts: int, every: int) -> PackedInt32Array:
	if every <= 1:
		return tris
	var parent := PackedInt32Array()
	parent.resize(nverts)
	for i in nverts:
		parent[i] = i
	for t in range(0, tris.size(), 3):
		var a := _root(parent, tris[t])
		for j in [1, 2]:
			var b := _root(parent, tris[t + j])
			if a != b:
				parent[b] = a
	var card := {}  # a card's root -> its number, in the order the cards come
	var out := PackedInt32Array()
	for t in range(0, tris.size(), 3):
		var r := _root(parent, tris[t])
		if not card.has(r):
			card[r] = card.size()
		if int(card[r]) % every == 0:
			out.append_array([tris[t], tris[t + 1], tris[t + 2]])
	return out


## The root of a vertex's card (union-find, halving the path as it goes; packed arrays are passed
## by reference).
static func _root(parent: PackedInt32Array, x: int) -> int:
	while parent[x] != x:
		parent[x] = parent[parent[x]]
		x = parent[x]
	return x


## A skinned hand's finger bones, in the order the skeleton has them after the anatomy's: right
## hand then left, thumb to little finger, knuckle out (tools/blender/mh_hand.py finger_bone_names).
static func finger_bone_names() -> Array:
	var out := []
	for side in ["r", "l"]:
		for f in ["thumb", "index", "middle", "ring", "little"]:
			for b in 3:
				out.append("finger_%s_%s_%d" % [f, side, b])
	return out


## The finger bones' rests at the anatomy's fingers (a man whose model has none of its own: the
## drawn fingers' joints, HumanBody._build_hand's bones), in the report's form: name -> {origin,
## basis (rows: the bone's x, y, z; +Y back up the finger, as HumanBody._along)}.
static func anatomy_finger_bones(anatomy: Anatomy) -> Dictionary:
	var out := {}
	var lengths := [0.0, 0.42, 0.75]
	for name: String in finger_bone_names():
		var bits := name.split("_")   # finger, <finger>, <side>, <bone>
		var st := anatomy.structure(StringName("%s_%s" % [bits[1], bits[2]]))
		if st.is_empty():
			return {}
		var a: Vector3 = st.a
		var b: Vector3 = st.b
		var o := a + (b - a) * float(lengths[int(bits[3])])
		# HumanBody._along (not named: a `-s` script compiles this before the autoloads it needs).
		var y := (a - b).normalized()
		var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
		var x := ref.cross(y).normalized()
		var basis := Basis(x, y, x.cross(y).normalized())
		out[name] = {"origin": [o.x, o.y, o.z], "basis": [[basis.x.x, basis.x.y, basis.x.z],
				[basis.y.x, basis.y.y, basis.y.z], [basis.z.x, basis.z.y, basis.z.z]]}
	return out


## One bone's piece of his own finger (tools/blender/fit_tripo.py own_fingers: a plain mesh in the
## rest pose named finger_<finger>_<side>_<bone>), into out.fingers[finger id][bone] for
## HumanBody to hang on that finger bone.
static func _own_finger(out: Dictionary, shape: String, mi: MeshInstance3D) -> void:
	var parts := shape.trim_prefix("finger_").rsplit("_", true, 1)
	if parts.size() != 2 or not parts[1].is_valid_int():
		return
	var xf := mi.global_transform if mi.is_inside_tree() else _to_root(mi)
	var src := mi.mesh.surface_get_arrays(0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] = xf * verts[i]
	var normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	for i in normals.size():
		normals[i] = (xf.basis * normals[i]).normalized()
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = src[Mesh.ARRAY_TEX_UV]
	arrays[Mesh.ARRAY_INDEX] = src[Mesh.ARRAY_INDEX]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var fingers: Dictionary = out.get_or_add("fingers", {})
	var bones: Array = fingers.get_or_add(parts[0], [null, null, null])
	var b := int(parts[1])
	if b >= 0 and b < bones.size():
		bones[b] = mesh


## Where a hat's band goes round this head: the middle of the head a little above the brow, and how
## wide and deep the head is there and anywhere above it (the crown has to clear it all).
static func hat_fit(head: PackedVector3Array) -> Dictionary:
	var band_y := EYE_HEIGHT + BAND_ABOVE_EYES
	var lo := Vector3(INF, 0.0, INF)
	var hi := Vector3(-INF, 0.0, -INF)
	for p in head:
		if p.y >= band_y - 0.005:
			lo = Vector3(minf(lo.x, p.x), 0.0, minf(lo.z, p.z))
			hi = Vector3(maxf(hi.x, p.x), 0.0, maxf(hi.z, p.z))
	if lo.x == INF:
		return {}
	return {"band": Vector3((lo.x + hi.x) * 0.5, band_y, (lo.z + hi.z) * 0.5),
			"half_width": (hi.x - lo.x) * 0.5, "half_depth": (hi.z - lo.z) * 0.5}


## A node's transform relative to the scene root, before it's in a tree.
static func _to_root(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D and p.get_parent() != null:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


# --- Private men cast (#933, #1282) -------------------------------------------------------------

const CAST_PATH := "res://config/private_cast.json"
static var _cast: Variant = null
## Off while the tests run (tests/run_tests.gd): their men are made as they say.
static var cast_suspended := false
## The shapes a cast man's tints go on (config/private_cast.json `looks`): each key is a shape of his
## model (`skin` takes his head too).
const CAST_TINTS := ["hat", "vest", "shirt", "trousers", "skin", "braces", "kerchief", "chaps"]


static func _cast_data() -> Dictionary:
	if _cast == null:
		_cast = {}
		var f := FileAccess.open(CAST_PATH, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			_cast = d if d is Dictionary else {}
	return _cast


## Is the cast on in this build? `on` for debug and local builds; a release export also needs
## `release` (off until the release encryption, #1176: the private build for Sean sets it, the
## public releases never carry the private files anyway).
static func cast_on() -> bool:
	var c := _cast_data()
	if cast_suspended or String(c.get("build", "")) == "" or not bool(c.get("on", true)):
		return false
	return OS.is_debug_build() or bool(c.get("release", false))


## How a person is cast (#1282): his own entry in `people`, else, with `everyone`, one of `looks`
## picked by his id (the same man the same look every time), unless his model is one the cast keeps
## (`keep_models`: the women, by the start of their model's name) or he's in `keep_people`. {} when
## he isn't cast. A person's own MetaHuman (#2130: an entry with a `build` and no `look`, e.g.
## `"joe": {"build": "joe_mh"}`) plays him once that build is laid in, as himself (no look over him);
## until then he's cast as if he had no entry (T1 for a man, his own model for a woman), so naming a
## person's build before Sean exports him changes nothing.
static func cast_of(person: StringName, model: StringName) -> Dictionary:
	var c := _cast_data()
	var who: Variant = (c.get("people", {}) as Dictionary).get(String(person))
	if who is Dictionary and _own_build(who as Dictionary):
		if _laid_in(String((who as Dictionary).build), (who as Dictionary).get("level", c.get("near", "lod1"))):
			return (who as Dictionary).duplicate()
		who = null
	if who is Dictionary:
		return _with_look(who as Dictionary, person)
	if not _by_everyone(person, model):
		return {}
	# With no looks (#2092 may drop them) he's still cast: the cast's own man as he is.
	return _with_look({"build": String(c.build)} if (c.get("looks", []) as Array).is_empty() else {}, person)


## Whether `everyone` casts this person as the cast's own man (T1): not the player, not the women.
static func _by_everyone(person: StringName, model: StringName) -> bool:
	var c := _cast_data()
	if not bool(c.get("everyone", false)) or String(person) in c.get("keep_people", []):
		return false
	for k: String in c.get("keep_models", []):
		if String(model).begins_with(k):
			return false
	return true


## A person's entry that names his own MetaHuman (#2130): a `build`, and no `look` of the townsman's.
static func _own_build(who: Dictionary) -> bool:
	return who.has("build") and not who.has("look")


## The private model of `build` at `level` ("" for his full model).
static func _cast_level(build: String, level: String) -> StringName:
	return StringName("private/%s_%s" % [build, level] if level != "" else "private/%s" % build)


static func _laid_in(build: String, level: Variant) -> bool:
	return has_model(_cast_level(build, String(level)))


## A person's entry over his look (`look`: an index into `looks`, else one picked by his id).
static func _with_look(who: Dictionary, person: StringName) -> Dictionary:
	var looks: Array = _cast_data().get("looks", [])
	if looks.is_empty():
		return who
	var i := int(who.get("look", absi(hash(String(person))) % looks.size()))
	var out: Dictionary = (looks[clampi(i, 0, looks.size() - 1)] as Dictionary).duplicate()
	out.merge(who, true)
	return out


## The model a person is played by: the private man's level config/private_cast.json gives him,
## when the cast is on and that level is laid in (tools/characters/fetch_private.sh), else his own
## `model`.
static func cast_model(person: StringName, model: StringName) -> StringName:
	if String(model).begins_with("private/") or not cast_on():
		return model
	var who := cast_of(person, model)
	if who.is_empty():
		return model
	var c := _cast_data()
	var level := String(who.get("level", c.get("near", "lod1")))
	# A look may name its own build (#1404: the working man's and the cowboy's outfits are two builds of the
	# same man); without it laid in he wears the cast's `build`, else his own model.
	for b: String in [String(who.get("build", c.build)), String(c.build)]:
		var m := _cast_level(b, level)
		if has_model(m):
			return m
	return model


## Re-dress a man cast by cast_model: his hat (`hat`: a tint on his own hat, or BodyMesh's hat's
## colour on a man without one; [0,0,0,0] for none, his hair shows), the tints on his own shapes
## (CAST_TINTS) and the shapes he goes without (`off`: his beard, his mustache), so the same face
## many times doesn't read as clones. Nothing for a man playing his own model.
static func cast_dress(man: Node3D, person: StringName) -> void:
	if not String(man.get(&"body_model")).begins_with("private/"):
		return
	var who := cast_of(person, &"")
	if who.is_empty():
		return
	if who.has("hat"):
		man.set(&"hat_color", _rgba(who.hat))
	man.set(&"cast_off", (who.get("off", []) as Array).duplicate())
	var tints := {}
	for k: String in CAST_TINTS:
		if who.has(k) and not (k == "hat" and _rgba(who.hat).a <= 0.0):
			tints[k] = _rgba(who[k])
	if tints.is_empty():
		return
	man.ready.connect(func() -> void:
		var meshes: Dictionary = man.get(&"skin_meshes")
		# BodyMesh's hat (with its brim) takes his hat_color already: the tint is for his own hat.
		var bodymesh_hat := false
		for key: String in meshes:
			bodymesh_hat = bodymesh_hat or key.begins_with("hat_brim/")
		if bodymesh_hat:
			tints.erase("hat")
		for key: String in meshes:
			var shape := key.get_slice("/", 0)
			var k := "skin" if shape in ["head", SCALP] else shape
			var mat = (meshes[key] as MeshInstance3D).material_override
			if tints.has(k) and mat is ShaderMaterial:
				var t: Color = tints[k]
				if shape in ["head", SCALP]:
					t = Color(t.r, t.g, t.b, 1.0)
				(mat as ShaderMaterial).set_shader_parameter(&"tint", t), CONNECT_ONE_SHOT)


static func _rgba(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]) if a.size() > 3 else 1.0)
