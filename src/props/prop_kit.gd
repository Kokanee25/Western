class_name PropKit
## The prop kit (docs/briefs/prop-lab.md; docs/PARTS.md "Props"): every prop defined once, as data,
## one file per prop in assets/props/kit/<id>.json, built by one builder (KitProp). A kit file:
##
##   {"id", "kind": "members", "replaces": the PropLibrary prop it stands in for, "in_game": true
##    once PropLibrary hands it out in that prop's place (its look passed),
##    "fixture": true for one new to the game (the bar) that replaces no drawn prop,
##    "wood": the timber (TimberTuning), "look": the drawn material (below),
##    "splits_below": the share of a member's section left below which a holed member splits,
##    "blow_wood_share": how much of a blow's lost energy goes into the wood,
##    "seat": {"member", "at" (where his weight comes down), "share" (of his weight), "hold" (m)},
##    "holds": its inside, {"from", "to" (heights), "radius": [at the ends, at the middle]};
##    "contents": what's in it, {"liquid", "litres" | "full": true, "flammable", "colour"}
##    (PropContents: its weight, level, leaks),
##    "like": another kit file's id, its keys taken and these laid over them,
##    "hinges": doors and lids that open, "carries": kit props inside it (KitProp, its "Hinges" and
##    "What it carries"), a member's "shot_breaks" (J: a ball that hard breaks it),
##    "members": [{"id", "kind", "size", "at", "rot" (degrees, XYZ), "wood", "look",
##                 "splits_below", "blow_span" (the length of it a blow bends), "draw", "repeat"}]}
##
## Positions in the prop's own space: origin at the bottom centre, facing +Z (as PropLibrary's).
## "repeat": {"count", "step": [x, y, z]} lays copies along a line; {"count", "radius", "start"}
## round the Y axis (each turned with its place); "%d" in the id takes the copy's number.
## "look": "prop:<name>" (PropModels' materials: dark_wood, mid_wood, felt, staves, barrel_head,
## weathered, hide, hide_dark, hide_pale, antler, gilt, picture (a landscape, one of two), burl, ivory,
## ebony, brass, iron, plate_iron (the coach's armour), mirror; the factory's straw, canvas, burlap, leather, bone, dung, glass_eye), or
## "wood:<name>" (the texture factory's woods, WoodMaterials), or "model:<name>" (a model's own
## painted texture on its UVs: assets/props/models/<name>_paint.png, PropModels.model_paint; the deer
## head from Rodin), or "pbr:<model>" (metal the gun way: the model's baked albedo and ORM,
## metallic, PropModels.pbr), or "lib:<entry>/<age>[/top|/front]" (the material library's woods, #721: the
## member drawn as a library board, dress_lib; boxes only; `front` a drawer's front, its pulls worn
## round under a furniture entry's finish, #825: pulls at its quarters over 0.6 m, else its middle), or "glass:<colour>" (a bottle's tinted
## glass, see-through: aqua, amber, cobalt, clear, green; PropModels.tinted_glass, #805). Without it, the member's wood's.
## "draw": how the member is drawn when it isn't a plain box (its collision is always its box):
##   {"shape": "lathe", "profile": [[r, y], ...], "segments", "grain_up", "at", "rot"}: turned about
##    the prop's Y (or an axis through "at", turned by "rot": a wheel's hub, across the wagon);
##   {"shape": "sweep", "profile": [[r, y], ...], "from", "to" (degrees), "segments", "grain_up",
##    "caps", "at", "rot"}: part of one ("caps": its cut ends closed, the profile a closed outline: a
##    stave; "at"/"rot" as the lathe's: a wheel's felloe and tyre, a wagon's canvas);
##   {"shape": "boxes", "boxes": [{"size", "at", "rot"} | {"from", "to", "thick"}]}: boxes and sticks;
##   {"shape": "disc", "radius", "segments", "above"}: the member's box cut round to the circle about
##   Y ("above": instead a layer that thick laid on its top: a table's baize);
##   {"shape": "profile" | "panel" | "cut", ...}: interior woodwork (art's Profiles; woodwork_mesh);
##   {"shape": "mesh", "model", "part", "at", "rot"}: a part of a model made in Blender (`model_part`),
##    in the prop's space (moved and turned as a lathe's: one sack laid three times in a stack): a
##    mount's head, a sack (docs/briefs/prop-factory.md).
## "dress": [{"look", "draw"}]: layers drawn on the member (glued, painted: not members of their
## own), going wherever the member goes; untouched, batched with it (KitProp).
## Profiles and radii are in the prop's space; the mesh is laid into the member's own.

const DIR := "res://assets/props/kit/"
## The factory's Blender models (tools/blender/props/).
const MODELS_DIR := "res://assets/props/models/"

static var _defs := {}
static var _made := {}
static var _model_parts := {}
## A bench's stand-ins (#1940, perf_bench's --stand-in): a kit prop spawned as `id` built from another kit
## file's definition, its id kept (every chair in the valley ChatGPT's, to cost a full saloon of them).
static var stand_ins := {}


static func path_of(id: StringName) -> String:
	return DIR + String(id) + ".json"


static func has(id: StringName) -> bool:
	return _defs.has(id) or FileAccess.file_exists(path_of(id))


static func definition(id: StringName) -> Dictionary:
	if not _defs.has(id):
		var f := FileAccess.open(path_of(id), FileAccess.READ)
		assert(f != null, "No kit file for %s" % id)
		var parsed: Variant = JSON.parse_string(f.get_as_text()) if f else null
		var def: Dictionary = parsed if parsed is Dictionary else {}
		# "like": another kit file's prop with these keys over it (a barrel of whiskey is the barrel
		# with its contents).
		if def.has("like"):
			var base := definition(StringName(def.like)).duplicate(true)
			base.merge(def, true)
			base.erase("like")
			def = base
		_defs[id] = def
	return _defs[id]


## Every prop in the kit.
static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json"):
			out.append(StringName(f.get_basename()))
	return out


## A kit prop, not yet in the tree: put it where it goes (its origin on the floor) and add it.
## Each gets its own structure id (its members' ids start with it) unless given one.
static func spawn(id: StringName, structure_id := &"") -> KitProp:
	var p := KitProp.new()
	p.kit_id = id
	p.definition = definition(stand_ins.get(id, id))
	var n: int = _made.get(id, 0)
	_made[id] = n + 1
	p.variant = n
	p.structure_id = structure_id if structure_id != &"" else StringName("%s_%d" % [id, n])
	p.name = String(p.structure_id).to_pascal_case()
	p.build_seed = hash(p.structure_id)
	return p


## A fixture fitted to the box it's to fill (`size`: a counter as long as the room, shelves as
## high as the wall), not yet in the tree; `changes` by member id: a spec's keys to replace (a
## counter's top in another wood), or null to leave it out (a counter's end against the wall);
## `extra`: more member specs, in the fitted prop's space (a telegraph desk's key, a cage on a
## counter).
static func spawn_fitted(id: StringName, structure_id: StringName, size: Vector3, changes := {}, extra: Array = []) -> KitProp:
	var p := spawn(id, structure_id)
	var def := fit(definition(id), size)
	var specs: Array = []
	for spec: Dictionary in def.members:
		if changes.has(spec.id):
			if changes[spec.id] == null:
				continue
			spec.merge(changes[spec.id], true)
		specs.append(spec)
	specs.append_array(extra)
	def.members = specs
	p.definition = def
	return p


## The kit file's members laid out to fill `size` (the box its members fill, in its own space),
## nine-slice: along each axis, a member spanning most of the box (80%: a counter's front, a
## shelf, a table's legs up its height) stretches with it, keeping its ends' insets; one at an
## edge (within 15%: an end, a leg, an upright, a counter's front behind its top's overhang) keeps
## its inset from that edge; one between
## keeps its share of the way across (a middle shelf). The box keeps the origin where it had it
## (a kit prop's bottom centre; a trough's end). Members are axis-aligned; `repeat`s are laid out.
static func fit(def: Dictionary, size: Vector3) -> Dictionary:
	var out := def.duplicate(true)
	var box := bounds(def)
	var specs: Array = []
	for spec: Dictionary in expand(def):
		var at := vec(spec.at)
		var sz := vec(spec.size)
		for a in 3:
			var lo := box.position[a]
			var n := maxf(box.size[a], 0.0001)
			var hi := lo + n
			var new_lo := lo / n * size[a]  # the origin keeps its share of the box
			var new_hi := new_lo + size[a]
			var m_lo := at[a] - sz[a] * 0.5
			var m_hi := at[a] + sz[a] * 0.5
			if m_hi - m_lo >= 0.8 * n:
				m_lo = new_lo + (m_lo - lo)
				m_hi = new_hi - (hi - m_hi)
				sz[a] = m_hi - m_lo
				at[a] = (m_lo + m_hi) * 0.5
			elif m_lo - lo <= 0.15 * n:
				at[a] += new_lo - lo
			elif hi - m_hi <= 0.15 * n:
				at[a] += new_hi - hi
			else:
				at[a] = new_lo + (at[a] - lo) / n * size[a]
		var s := spec.duplicate(true)
		s.at = _arr(at)
		s.size = _arr(sz)
		specs.append(s)
	out.members = specs
	return out


## A prop of any kind from its kit file, not yet in the tree: a KitProp ("members"), a GlassProp
## ("shatters"; its variant, the bottle's glass and label, counted per prop), a LooseProp ("loose":
## the spittoon, the tin cup), a ClothProp ("cloth":
## the bar rag), a MopProp ("mop") or a MopBucket ("bucket").
static func make(id: StringName) -> Node3D:
	var def := definition(id)
	if String(def.get("kind", "members")) in ["shatters", "loose"]:
		var g: GlassProp = LooseProp.new() if def.kind == "loose" else GlassProp.new()
		g.kit_id = id
		g.definition = def
		var n: int = _made.get(id, 0)
		_made[id] = n + 1
		g.variant = n
		g.name = "%s%d" % [String(id).to_pascal_case(), n]
		return g
	if String(def.get("kind", "members")) == "mop":
		var mop := MopProp.new()
		mop.kit_id = id
		mop.definition = def
		mop.name = String(id).to_pascal_case()
		return mop
	if String(def.get("kind", "members")) == "bucket":
		var bucket := MopBucket.new()
		bucket.kit_id = id
		bucket.definition = def
		bucket.name = String(id).to_pascal_case()
		return bucket
	if String(def.get("kind", "members")) == "cloth":
		var c := ClothProp.new()
		c.kit_id = id
		c.definition = def
		var n: int = _made.get(id, 0)
		_made[id] = n + 1
		c.rng_seed = hash([id, n])
		c.name = "%s%d" % [String(id).to_pascal_case(), n]
		return c
	return spawn(id)


## The member specs with every "repeat" laid out.
static func expand(def: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in def.get("members", []):
		var rep: Dictionary = spec.get("repeat", {})
		if rep.is_empty():
			out.append(spec)
			continue
		for i in int(rep.count):
			var s := spec.duplicate(true)
			s.erase("repeat")
			s.id = String(spec.id) % i if String(spec.id).contains("%d") else "%s%d" % [spec.id, i]
			var at := vec(spec.at)
			if rep.has("radius"):
				var a := deg_to_rad(float(rep.get("start", 0.0)) + 360.0 * i / float(rep.count))
				var b := Basis(Vector3.UP, a)
				s.at = _arr(b * (at + Vector3(0, 0, float(rep.radius))))
				var rot := vec(spec.get("rot", [0, 0, 0]))
				s.rot = [rot.x, rot.y + rad_to_deg(a), rot.z]
				# A sweep's angles run from +X toward +Z; turning about Y by `a` runs the other way.
				var draws: Array = [s.get("draw", {})]
				for d: Dictionary in s.get("dress", []):
					draws.append(d.get("draw", {}))
				for d: Dictionary in draws:
					if d.get("shape") == "sweep":
						d.from = float(d.from) - rad_to_deg(a)
						d.to = float(d.to) - rad_to_deg(a)
			else:
				s.at = _arr(at + vec(rep.get("step", [0, 0, 0])) * i)
			out.append(s)
	return out


## Its members' boxes together, in its own space.
static func bounds(def: Dictionary) -> AABB:
	if def.get("drawn_bounds", false):
		# Laid out as the drawn prop is (a deer head's antlers are drawn, not members): its box.
		var size := PropLibrary.size_of(StringName(def.get("replaces", def.get("id", ""))))
		if PropLibrary.definition(StringName(def.get("replaces", ""))).get("anchor", "floor") == "wall":
			return AABB(Vector3(-size.x * 0.5, -size.y * 0.5, 0.0), size)
		return AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	if not def.has("members"):
		# A glass prop: its size, standing on its bottom centre.
		var size := vec(def.get("size", [0.1, 0.3, 0.1]))
		return AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	var box := AABB()
	var first := true
	for spec in expand(def):
		var b := Transform3D(basis_of(spec), vec(spec.at)) * AABB(-vec(spec.size) * 0.5, vec(spec.size))
		box = b if first else box.merge(b)
		first = false
	return box


static func vec(a: Variant) -> Vector3:
	if a is Vector3:
		return a
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


static func _arr(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func basis_of(spec: Dictionary) -> Basis:
	var r := vec(spec.get("rot", [0, 0, 0]))
	return Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))


## The drawn material a look names (see the top).
static func material(look: String, variant: int) -> Material:
	var parts := look.split(":")
	if parts.size() == 2 and parts[0] == "wood":
		return WoodMaterials.get_material(StringName(parts[1]), variant)
	if parts.size() == 2 and parts[0] == "model":
		return PropModels.model_paint(parts[1])
	if parts.size() == 2 and parts[0] == "pbr":
		return PropModels.pbr(parts[1])
	if parts[0] == "lib":
		return lib_material(look)
	if parts.size() == 2 and parts[0] == "glass":
		return PropModels.tinted_glass(parts[1])
	# A chimney whose flame isn't the table lamp's: "prop:chimney_glass@<flame's height in its model>"
	# (#879: the hanging lamp's at 0.33 glowed below its glass).
	if parts.size() == 2 and parts[1].begins_with("chimney_glass@"):
		return PropModels.chimney_glass_at(float(parts[1].get_slice("@", 1)))
	match parts[parts.size() - 1]:
		"dark_wood":
			return PropModels.dark_wood()
		"mid_wood":
			return PropModels.mid_wood()
		"felt":
			return PropModels.felt()
		"staves":
			return PropModels.staves()
		"barrel_head":
			return PropModels.barrel_head()
		"hide":
			return PropModels.hide()
		"hide_dark":
			return PropModels.hide_dark()
		"hide_pale":
			return PropModels.hide_pale()
		"antler":
			return PropModels.antler()
		"gilt":
			return PropModels.gilt()
		"picture":
			return PropModels.picture(variant)
		"burl":
			return PropModels.burl()
		"ivory":
			return PropModels.ivory()
		"ebony":
			return PropModels.ebony()
		"weathered":
			return PropModels.weathered()
		"brass":
			return PropModels.brass()
		"iron":
			return PropModels.iron()
		"tin":
			return PropModels.tin()
		"plate_iron":
			return PropModels.plate_iron()
		"mirror":
			return PropModels.mirror()
		"straw":
			return PropModels.straw()
		"canvas":
			return PropModels.canvas()
		"burlap":
			return PropModels.burlap()
		"leather":
			return PropModels.leather()
		"bone":
			return PropModels.bone()
		"dung":
			return PropModels.dung()
		"glass_eye":
			return PropModels.glass_eye()
		"chimney_glass":
			return PropModels.chimney_glass()
	push_warning("PropKit: unknown look %s" % look)
	return PropModels.mid_wood()


## Draws a member as the kit draws its own, in a look ("wood:<name>", "prop:<name>"): for any
## Structure's members, so a building's wainscot, casings, chamfered posts and cornices are members
## (they break, burn, are carved and fall) drawn as woodwork. Call it as the member is added, before
## the structure batches its meshes. A "wood:" look draws its first strip for every member (its
## drawn woodwork starts each at its own place along it), so a structure keeps one batch a look.
static func dress_member(m: StructureMember, draw: Dictionary, look := "") -> void:
	var mi := m.get_child(0) as MeshInstance3D
	if look.begins_with("lib:"):
		# A member that keeps its profile (meta `draw`: a railing's handrail, #873) keeps it in a library wood.
		if draw.is_empty() and m.has_meta(&"draw"):
			draw = m.get_meta(&"draw")
		var shape := String(draw.get("shape", "box")) if not draw.is_empty() else "box"
		if shape != "box" and shape != "cut" and shape != "profile":
			push_warning("PropKit: %s: a library wood draws boards, boards cut to an outline and boards run to a profile only (its \"draw\" left out)" % m.member_id)
		dress_lib(m, look, draw if shape == "cut" or shape == "profile" else {})
		return
	if look != "":
		mi.material_override = material(look, 0 if look.begins_with("wood:") else hash(m.member_id))
	if not draw.is_empty():
		mi.mesh = draw_mesh(draw, m)


# --- The material library's woods on kit members (docs/briefs/prop-factory.md, #788) ------------

## The ages a library look names (`lib:<entry>/<age>`), as the doctor's builder reads them (#765).
const LIB_AGES := {"new": 0.0, "few": 0.5, "old": 1.0}
static var _lib_mats := {}


## A look's parts: "lib:<entry>/<age>[/<role>]" -> [entry, age, role]. The role (the library
## shader's CUSTOM2.w, its use, #825 and #901): 1 `top`, a worked or leaned-on top (rings and elbow wear
## where it's varnished); 2 `front`, a drawer's front (hands round its pulls, under a furniture entry);
## 3 `door` a door's leaf; 4 `tread`; 5 `walk`; 6 `kick` (boots' scuffs: a bar's foot); 7 `bar` a bar's
## top (its front rubbed, burns, rings, initials); 8 `seat` a chair's seat; 9 `grip` (polished by hands:
## a chair's crest); else 0. (wear_layers.gdshaderinc has what each draws.)
const LIB_ROLES := {"top": 1.0, "front": 2.0, "door": 3.0, "tread": 4.0, "walk": 5.0, "kick": 6.0,
		"bar": 7.0, "seat": 8.0, "grip": 9.0}
## Furniture's use and knocks (#901) where a prop's library wood doesn't set its own: kit props share
## one material an entry and age across every building, so a middling, much-used piece's.
## (Dents and cuts off, `dings` 0, until the judges like them: Sean 2026-11-14, #901.)
const LIB_USE := {"use_wear": 0.7, "dings": 0.0}


static func lib_parts(look: String) -> Array:
	var p := look.trim_prefix("lib:").split("/")
	var role := 0.0
	if p.size() > 2:
		role = float(LIB_ROLES.get(p[2], 0.0))
	return [p[0], p[1] if p.size() > 1 else "few", role]


## The library's shader for a prop's wood (MaterialLibrary.apply at the entry's age, as a building's
## boards), one material an entry and age for every prop: a room's furniture batches by it. Indoors:
## no sun-fade, water streaks or grime from the ground (its world height isn't known when it's made).
static func lib_material(look: String) -> ShaderMaterial:
	var lp := lib_parts(look)
	var key := "%s/%s" % [lp[0], lp[1]]
	if _lib_mats.has(key):
		return _lib_mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/render/scan_wood.gdshader")
	var e := MaterialLibrary.entry(String(lp[0]))
	if e.is_empty():
		push_warning("PropKit: no library entry %s" % lp[0])
	for k: String in LIB_USE:
		mat.set_shader_parameter(k, float(LIB_USE[k]))
	MaterialLibrary.apply(mat, e, float(LIB_AGES.get(String(lp[1]), 0.5)), &"wall")
	mat.set_shader_parameter(&"sun_fade", 0.0)
	mat.set_shader_parameter(&"streaks", 0.0)
	mat.set_shader_parameter(&"grime", 0.0)
	mat.set_shader_parameter(&"wall_top", 1000.0)
	mat.resource_name = "lib_" + key
	_lib_mats[key] = mat
	return mat


## A member drawn as a library board: its box as a board in its own frame (X its longest side, Y the
## next, Z through it, the shader's layout), the board's seed from its id, as the doctor's builder
## draws a wall's boards (#765). Structure batches such boards by the way they face (meta
## `board_frame`).
static func dress_lib(m: StructureMember, look: String, cut := {}) -> void:
	var mi := m.get_child(0) as MeshInstance3D
	var lp := lib_parts(look)
	var e := MaterialLibrary.resolved(MaterialLibrary.entry(String(lp[0])))
	var cls: Dictionary = SamplePanel.CLASSES.get(StringName(e.get("wood_class", "common")), SamplePanel.CLASSES[&"common"])
	var ai: int = maxi(0, ["new", "few", "old"].find(String(lp[1])))
	# Furniture is joined and stays true: a tenth of a wall board's warp.
	var warp := float(cls.warp[ai]) * float(e.get("warp_scale", 1.0)) * 0.1
	var s := m.size
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return s[a] > s[b])
	var ex := Vector3.ZERO
	ex[order[0]] = 1.0
	var ey := Vector3.ZERO
	ey[order[1]] = 1.0
	var ez := ex.cross(ey)
	var length: float = s[order[0]]
	var rng := hash(m.member_id)
	var frame := Transform3D(Basis(ex, ey, ez), -ex * length * 0.5)
	if cut.is_empty():
		mi.mesh = board_mesh(length, s[order[1]], s[order[2]], float(rng % 100000) / 100000.0, warp, Vector2.ZERO, -1000.0, float(lp[2]))
	elif String(cut.get("shape", "")) == "profile":
		mi.mesh = lib_profile_mesh(cut, m.size, frame, float(rng % 100000) / 100000.0, Vector3(length, s[order[1]], s[order[2]]), warp, -1000.0, float(lp[2]))
	else:
		mi.mesh = lib_cut_mesh(cut, m, frame, float(rng % 100000) / 100000.0, Vector3(length, s[order[1]], s[order[2]]), warp)
	mi.transform = frame
	mi.material_override = lib_material(look)


## A board's mesh in the library shader's own layout (scan_wood.gdshader's header: X along 0..L,
## Y across, Z through; CUSTOM0 seed, x / L, 2y / W, face; CUSTOM1 L, W, T, warp; CUSTOM2 nails,
## their place, ground y, role), a grid of ~0.4 m along it, its arrays kept on it
## (MemberMesh.arrays_of: the batch merges them without a read back) and marked `board_frame` for
## Structure's batching. The doctor's builder's (#765), shared here so props and buildings draw
## their boards one way.
static func board_mesh(length: float, width: float, thick: float, seed: float, warp: float, nails: Vector2, ground_y: float, role := 0.0,
		segments := 0) -> ArrayMesh:
	var arrays := board_arrays(length, width, thick, seed, warp, nails, ground_y, role, segments)
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
	mesh.custom_aabb = AABB(Vector3(-0.02, -width * 0.5 - 0.02, -thick * 0.5 - 0.02), Vector3(length + 0.04, width + 0.04, thick + 0.04))
	mesh.set_meta(&"arrays", arrays)
	mesh.set_meta(&"board_frame", true)
	return mesh


## `board_mesh`'s arrays, no mesh made of them (`strips_mesh` joins several).
static func board_arrays(length: float, width: float, thick: float, seed: float, warp: float, nails: Vector2, ground_y: float, role := 0.0,
		segments := 0) -> Array:
	var nx := segments if segments > 0 else board_segments(length)
	var hw := width * 0.5
	var ht := thick * 0.5
	# Six faces, each a grid: along the board s, across it t (the two long faces two strips wide, the
	# edges and the ends one). Written out in place with no call a vertex (#2326: a floor coming down
	# makes hundreds of boards' own meshes), the same floats as working each out from s and t.
	var n_of := PackedInt32Array([nx, nx, nx, nx, 1, 1])
	var m_of := PackedInt32Array([2, 2, 1, 1, 1, 1])
	var total := (nx + 1) * 10 + 8
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var idx := PackedInt32Array()
	v.resize(total)
	n.resize(total)
	uv.resize(total)
	c0.resize(total * 4)
	idx.resize(nx * 36 + 12)
	var at := 0
	var c := 0
	var k := 0
	for f in 6:
		var nu := n_of[f]
		var nv := m_of[f]
		var normal: Vector3 = _BOARD_NORMALS[f]
		var base := at
		for j in nv + 1:
			var t := float(j) / nv
			for i in nu + 1:
				var s := float(i) / nu
				var p: Vector3
				var w: Vector2
				match f:
					0:
						p = Vector3(s * length, (t * 2.0 - 1.0) * hw, ht)
						w = Vector2(p.x, p.y)
					1:
						p = Vector3((1.0 - s) * length, (t * 2.0 - 1.0) * hw, -ht)
						w = Vector2(p.x, p.y)
					2:
						p = Vector3((1.0 - s) * length, hw, (t * 2.0 - 1.0) * ht)
						w = Vector2(p.x, p.z)
					3:
						p = Vector3(s * length, -hw, (t * 2.0 - 1.0) * ht)
						w = Vector2(p.x, p.z)
					4:
						p = Vector3(0.0, (1.0 - s * 2.0) * hw, (t * 2.0 - 1.0) * ht)
						w = Vector2(p.y, p.z)
					_:
						p = Vector3(length, (s * 2.0 - 1.0) * hw, (t * 2.0 - 1.0) * ht)
						w = Vector2(p.y, p.z)
				v[at] = p
				n[at] = normal
				uv[at] = w
				c0[c] = seed
				c0[c + 1] = clampf(p.x / length, 0.0, 1.0)
				c0[c + 2] = clampf(p.y / maxf(hw, 0.001), -1.0, 1.0)
				c0[c + 3] = _BOARD_FACES[f]
				c += 4
				at += 1
		for j in nv:
			for i in nu:
				var a := base + j * (nu + 1) + i
				idx[k] = a
				idx[k + 1] = a + nu + 1
				idx[k + 2] = a + 1
				idx[k + 3] = a + 1
				idx[k + 4] = a + nu + 1
				idx[k + 5] = a + nu + 2
				k += 6
	var c1 := Structure._repeated(Vector4(length, width, thick, warp), total)
	var c2 := Structure._repeated(Vector4(nails.x, nails.y, ground_y, role), total)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	arrays[Mesh.ARRAY_CUSTOM2] = c2
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


## Which way each face of `board_mesh` looks, and its kind (CUSTOM0.w: 0 a long face, 2 an edge, 1 an end).
const _BOARD_NORMALS: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT]
const _BOARD_FACES: Array[float] = [0.0, 0.0, 2.0, 2.0, 1.0, 1.0]


## How many lengths a board's long faces are cut into (its bow and twist bend at them): board_mesh's.
static func board_segments(length: float) -> int:
	return clampi(ceili(length / 0.4), 2, 14)


## A board one metre each way (#1262, Structure's board instances): board_mesh's vertices for `segments`
## lengths with its length, width and thickness 1, its CUSTOM1 (-1, -1, -1, 0) marking it for
## scan_wood.gdshader, which scales it by each instance's own (INSTANCE_CUSTOM: L, W, T, seed; COLOR:
## warp, nails, ground y) and works out its UV from that, as board_mesh would have made them. One mesh
## per (segments, role), made once.
static var _unit_boards := {}


static func unit_board(segments: int, role := 0.0) -> ArrayMesh:
	var key := Vector2(segments, role)
	_shared_lock.lock()
	var mesh: ArrayMesh = _unit_boards.get(key)
	if mesh == null:
		var arrays: Array = board_mesh(1.0, 1.0, 1.0, 0.0, 0.0, Vector2.ZERO, 0.0, role, segments).get_meta(&"arrays")
		var n: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var c1 := PackedFloat32Array()
		for i in n:
			c1.append_array([-1.0, -1.0, -1.0, 0.0])
		arrays[Mesh.ARRAY_CUSTOM1] = c1
		var white := PackedColorArray()
		white.resize(n)
		white.fill(Color.WHITE)  # (the instance's colour is multiplied into COLOR: here by exactly 1)
		arrays[Mesh.ARRAY_COLOR] = white
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
		_unit_boards[key] = mesh
	_shared_lock.unlock()
	return mesh


## Where each of a shared strips mesh's strips sits across it (its centre's y), from its widths.
static func strip_centres(width: float, widths: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var y := -width * 0.5
	for wi: float in widths:
		out.append(y + wi * 0.5)
		y += wi
	return out


## Boards shared by their shape (#1246; docs/reviews/2026-11-building-bodies.md: a board's own mesh
## was 26.5 KB, ~60% of a member, and 37,000 boards across the valley came in ~4,000 shapes). A
## building's plain boards take one mesh per (length, width, thickness, role), its seed, warp and
## nails 0; the board's own (seed, warp, nails, nail place) and ground y ride on its node (metas
## `board`, `board_ground`). In a batch, Structure's merge writes them into each board's vertices
## (CUSTOM0.x, CUSTOM1, CUSTOM2: what board_mesh would have put there, float for float), so the
## shader draws every board as before; a board drawn on its own (unbatched: hit, burning, falling)
## gets its own mesh back first (own_board). Kept by weak reference: a shape no board uses is freed.
static var _shared_boards := {}
static var _shared_lock := Mutex.new()


static func shared_board(mi: MeshInstance3D, length: float, width: float, thick: float, seed: float, warp: float,
		nails: Vector2, ground_y: float, role := 0.0) -> void:
	var key := [length, width, thick, role]
	_shared_lock.lock()
	var ref: WeakRef = _shared_boards.get(key)
	var mesh: ArrayMesh = ref.get_ref() if ref else null
	if mesh == null:
		mesh = board_mesh(length, width, thick, 0.0, 0.0, Vector2.ZERO, 0.0, role)
		mesh.set_meta(&"board_shared", key)
		if _shared_boards.size() > 8192:  # (shapes nothing uses any more, gone)
			for k: Array in _shared_boards.keys():
				if (_shared_boards[k] as WeakRef).get_ref() == null:
					_shared_boards.erase(k)
		_shared_boards[key] = weakref(mesh)
	_shared_lock.unlock()
	mi.mesh = mesh
	mi.set_meta(&"board", Vector4(seed, warp, nails.x, nails.y))
	mi.set_meta(&"board_ground", ground_y)


## A shared board's own values for the batch's merge: [seed, CUSTOM1, CUSTOM2] (board_mesh's layout),
## or null for any other mesh. Shared strips (#1259, `shared_strips`): [each strip's seed
## (PackedFloat32Array), Vector4(0, 0, 0, warp), CUSTOM2, each strip's vertex count], the strips' own
## lengths, widths and thicknesses kept in the mesh.
static func board_values(mi: MeshInstance3D) -> Variant:
	if mi == null or mi.mesh == null:
		return null
	if mi.mesh.has_meta(&"strips_shared"):
		var w: Vector4 = mi.get_meta(&"board", Vector4.ZERO)
		var seeds := PackedFloat32Array()
		var rng: int = mi.get_meta(&"strips_rng", 0)
		for i in (mi.mesh.get_meta(&"strip_widths") as Array).size():
			seeds.append(strip_seed(rng, i))
		return [seeds, Vector4(0.0, 0.0, 0.0, w.y), Vector4(w.z, w.w, float(mi.get_meta(&"board_ground", 0.0)), 0.0),
				mi.mesh.get_meta(&"strip_counts")]
	if not mi.mesh.has_meta(&"board_shared"):
		return null
	var k: Array = mi.mesh.get_meta(&"board_shared")
	var b: Vector4 = mi.get_meta(&"board", Vector4.ZERO)
	return [b.x, Vector4(k[0], k[1], k[2], b.y), Vector4(b.z, b.w, float(mi.get_meta(&"board_ground", 0.0)), k[3])]


## A shared board given its own mesh (board_mesh's, as it was before #1246), to be drawn on its own.
static func own_board(mi: MeshInstance3D) -> void:
	if mi == null or mi.mesh == null:
		return
	if mi.mesh.has_meta(&"strips_shared"):
		var sk: Array = mi.mesh.get_meta(&"strips_shared")
		var w: Vector4 = mi.get_meta(&"board", Vector4.ZERO)
		mi.mesh = strips_mesh(sk[0], sk[1], sk[2], sk[3], mi.get_meta(&"strips_rng", 0), w.y, Vector2(w.z, w.w),
				float(mi.get_meta(&"board_ground", 0.0)), sk[4] if sk.size() > 4 else PackedFloat32Array())
		mi.remove_meta(&"board")
		mi.remove_meta(&"board_ground")
		mi.remove_meta(&"strips_rng")
		return
	if not mi.mesh.has_meta(&"board_shared"):
		return
	var k: Array = mi.mesh.get_meta(&"board_shared")
	var b: Vector4 = mi.get_meta(&"board", Vector4.ZERO)
	mi.mesh = board_mesh(k[0], k[1], k[2], b.x, b.y, Vector2(b.z, b.w), float(mi.get_meta(&"board_ground", 0.0)), k[3])
	mi.remove_meta(&"board")
	mi.remove_meta(&"board_ground")


# --- strips: a member drawn as several boards side by side (#826; shared by shape, #1259) ---------

## Strips shared by their shape (#1259, the hotel's memory: its ~4,100 inside wall and ceiling members
## were each a strips mesh of its own, ~150 vertices and their arrays, about 10 KB a member). One
## mesh per (length, width, thickness, strip), its strips' seeds, warp, nails and ground at zero; each
## member's own on its node (`board`: Vector4(0, warp, nails), `board_ground`, `strips_rng`), written
## into the batch by Structure's merge float for float as `strips_mesh` would have made them.
static var _shared_strips := {}


static func shared_strips(mi: MeshInstance3D, length: float, width: float, thick: float, strip: float, rng: int, warp: float,
		nails: Vector2, ground_y: float, widths := PackedFloat32Array()) -> void:
	# (#1707: a mixed member's own board widths, `mixed_boards`: a few shapes, the cache keyed on them)
	var key := [length, width, thick, strip, widths]
	_shared_lock.lock()
	var ref: WeakRef = _shared_strips.get(key)
	var mesh: ArrayMesh = ref.get_ref() if ref else null
	if mesh == null:
		mesh = strips_mesh(length, width, thick, strip, 0, 0.0, Vector2.ZERO, 0.0, widths)
		mesh.set_meta(&"strips_shared", key)
		if _shared_strips.size() > 8192:
			for k: Array in _shared_strips.keys():
				if (_shared_strips[k] as WeakRef).get_ref() == null:
					_shared_strips.erase(k)
		_shared_strips[key] = weakref(mesh)
	_shared_lock.unlock()
	mi.mesh = mesh
	mi.set_meta(&"board", Vector4(0.0, warp, nails.x, nails.y))
	mi.set_meta(&"board_ground", ground_y)
	mi.set_meta(&"strips_rng", rng)


## How many widths mixed boards come in (#1707): a few shapes for the shared meshes (#1259), not one a member.
const MIX_LEVELS := 6


## The next member's boards along a run (#1707, Sean 2026-12-08: period rough-sawn stock of mixed widths, 6-12 in,
## so a wall, a gable or a ceiling doesn't read as one board repeated): a member `bw` wide as judged (#826) is as
## many boards as the entry's `board_mix` mean comes nearest, each one of MIX_LEVELS widths across the mix, picked
## by `key` (a column's pieces round an opening line up) and never the width of the board before (`prev[0]`, the
## run's last level); one board is as wide as its level (the member with it), two or more come to `bw` (the last
## takes up the rest), so the floors carry what they did and the members are as many. Without a mix, [bw].
static func mixed_boards(bw: float, mix: Vector2, key: String, prev: Array) -> PackedFloat32Array:
	if mix.y <= 0.0:
		return PackedFloat32Array([bw])
	var out := PackedFloat32Array()
	var n := maxi(1, roundi(bw / ((mix.x + mix.y) * 0.5)))
	for j in n:
		var h := hash(key + "/" + str(j))
		var lv := posmod(h, MIX_LEVELS)
		if n > 1:
			# (A member of several: the narrower half's three widths, then the rest wide: three splits a shape,
			# never a neighbour alike. Six were 0.5 KB a hotel member over main's, at #1259's cap.)
			lv = posmod(h, MIX_LEVELS / 2)
			if j > 0:
				lv = (int(prev[0]) + 1 + posmod(h, MIX_LEVELS / 2 - 1)) % (MIX_LEVELS / 2)
		elif int(prev[0]) >= 0:
			lv = (int(prev[0]) + 1 + posmod(h, MIX_LEVELS - 1)) % MIX_LEVELS
		var w := lerpf(mix.x, mix.y, float(lv) / float(MIX_LEVELS - 1))
		if n > 1 and j == n - 1:
			# (Two or more: the last takes up the rest, the member as wide as judged, so its shape is shared as
			# before: the hotel's members 1.5 KB each heavier otherwise.)
			w = bw - _sum_w(out)
			lv = clampi(roundi((w - mix.x) / maxf(mix.y - mix.x, 0.001) * float(MIX_LEVELS - 1)), 0, MIX_LEVELS - 1)
		prev[0] = lv
		out.append(w)
	return out


static func _sum_w(ws: PackedFloat32Array) -> float:
	var t := 0.0
	for w in ws:
		t += w
	return t


## The seed of a member's strip `i` (its member's `rng`, the hash of its id).
static func strip_seed(rng: int, i: int) -> float:
	return float(hash(rng + i * 7919) % 100000) / 100000.0


## A member drawn as boards `strip` wide side by side across its width (#826: a wall cut 27 cm a
## member, drawn as the three 9 cm beaded boards its paint was judged at), the last one ripped to
## what's left; each a library board of its own (its own seed, grain, bead and nails), one mesh in
## the board frame (`board_mesh`'s), so it batches as one board does. Its strips' widths
## (`strip_widths`) and vertex counts (`strip_counts`) kept on it. (Moved from SpecBuilding, #1259.)
static func strips_mesh(length: float, width: float, thick: float, strip: float, rng: int, warp: float, nails: Vector2, ground_y: float,
		given := PackedFloat32Array()) -> ArrayMesh:
	var widths: Array[float] = []
	var left := width
	while left > 0.0005:
		# (#1707: a mixed member's boards as `given`, the last ripped to fit, as judged boards are)
		var w := minf(given[widths.size()] if widths.size() < given.size() else strip, left)
		if left - w < 0.03 and widths.size() > 0 and left - w > 0.0005:
			w = left  # (no sliver: the last board takes it)
		widths.append(w)
		left -= w
	var parts: Array = []
	var y := -width * 0.5
	for i in widths.size():
		var wi: float = widths[i]
		var arr: Array = board_arrays(length, wi, thick, strip_seed(rng, i), warp, nails, ground_y)
		parts.append([arr, y + wi * 0.5])
		y += wi
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var counts := PackedInt32Array()
	for p: Array in parts:
		var a: Array = p[0]
		var off := Vector3(0.0, float(p[1]), 0.0)
		var base := v.size()
		v.append_array(Transform3D(Basis.IDENTITY, off) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		counts.append(v.size() - base)
		n.append_array(a[Mesh.ARRAY_NORMAL])
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		c0.append_array(a[Mesh.ARRAY_CUSTOM0])
		c1.append_array(a[Mesh.ARRAY_CUSTOM1])
		c2.append_array(a[Mesh.ARRAY_CUSTOM2])
		for k: int in a[Mesh.ARRAY_INDEX]:
			idx.append(base + k)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_CUSTOM0] = c0
	out[Mesh.ARRAY_CUSTOM1] = c1
	out[Mesh.ARRAY_CUSTOM2] = c2
	out[Mesh.ARRAY_INDEX] = idx
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, fmt)
	mesh.custom_aabb = AABB(Vector3(-0.02, -width * 0.5 - 0.02, -thick * 0.5 - 0.02), Vector3(length + 0.04, width + 0.04, thick + 0.04))
	mesh.set_meta(&"arrays", out)
	mesh.set_meta(&"board_frame", true)
	mesh.set_meta(&"strip_widths", widths)
	mesh.set_meta(&"strip_counts", counts)
	return mesh


## A library board cut to an outline (#805: a roll-top desk's S-curved sides; a bracket, a crest):
## the kit's "cut" draw ({"outline", "plane"}, as woodwork_mesh's) made in the member's own space,
## then laid into the board's frame (`frame`: the board's X along the member's longest side, as
## dress_lib lays a plain board) with the library shader's attributes worked out at each corner
## (board_mesh's layout: its broad faces 0, its ends 1, its edges 2), so it takes the same grain,
## wear and batch as the boards round it.
static func lib_cut_mesh(draw: Dictionary, m: StructureMember, frame: Transform3D, seed: float, dims: Vector3, warp: float) -> ArrayMesh:
	var cut := woodwork_mesh(draw, m)
	var src := cut.surface_get_arrays(0)
	var to_board := frame.affine_inverse()
	var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var length := dims.x
	var hw := dims.y * 0.5
	for i in verts.size():
		var p := to_board * verts[i]
		var nb := (to_board.basis * norms[i]).normalized()
		var a := nb.abs()
		var face := 0.0 if a.z >= a.x and a.z >= a.y else (2.0 if a.y >= a.x else 1.0)
		v.append(p)
		n.append(nb)
		uv.append(Vector2(p.x, p.y) if face == 0.0 else (Vector2(p.y, p.z) if face == 1.0 else Vector2(p.x, p.z)))
		c0.append_array([seed, clampf(p.x / length, 0.0, 1.0), clampf(p.y / maxf(hw, 0.001), -1.0, 1.0), face])
		c1.append_array([length, dims.y, dims.z, warp])
		c2.append_array([0.0, 0.0, -1000.0, 10.0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	arrays[Mesh.ARRAY_CUSTOM2] = c2
	arrays[Mesh.ARRAY_INDEX] = src[Mesh.ARRAY_INDEX]
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
	mesh.custom_aabb = AABB(Vector3(-0.02, -hw - 0.02, -dims.z * 0.5 - 0.02), Vector3(length + 0.04, dims.y + 0.04, dims.z + 0.04))
	mesh.set_meta(&"arrays", arrays)
	mesh.set_meta(&"board_frame", true)
	return mesh


## A library board run to a profile (#873, Sean 2026-11-12: handrails "nice rounded wood ... rounded
## top flat bottom"; any kit "profile" draw: Profiles' handrail, rounded, chamfered, ogee, ...): the
## profile extruded along the member's `along` as woodwork_mesh lays it, smooth within each of its runs
## and hard where they meet, laid into the board's frame (`frame`, as dress_lib lays a plain board).
## Every side is one long face (face 0) whose across runs round the outline (UV y the distance round
## it, centred, so the scan's grain wraps the rail without a seam but under its foot; the board's
## "width" in CUSTOM1 the outline's length), the ends end grain (face 1); role + 10 marks it shaped, so
## the shader keeps its normals and doesn't ease it as a box (it's shaped already).
## `size` the member's box (in its own space, where the draw's axes are named).
static func lib_profile_mesh(draw: Dictionary, size: Vector3, frame: Transform3D, seed: float, dims: Vector3, warp: float,
		ground_y := -1000.0, role := 0.0) -> ArrayMesh:
	var along := String(draw.get("along", "x"))
	var up := String(draw.get("up", "y"))
	var across := String(draw.get("across", ""))
	if across == "":
		for k in ["x", "y", "z"]:
			if k != along.trim_prefix("-") and k != up.trim_prefix("-"):
				across = k
	# Drawn past its box (#2305: a sill's nose, a head's cap; what a ball hits is the box still): `grow`
	# one way along each axis of the member (signed), `longer` at both ends of its run.
	var grow: Vector3 = draw.get("grow", Vector3.ZERO)
	size += grow.abs() + _axis(along).abs() * float(draw.get("longer", 0.0))
	var ext := func(name: String) -> float:
		var ax := _axis(name).abs()
		return size.x * ax.x + size.y * ax.y + size.z * ax.z
	var args: Array = [ext.call(across), ext.call(up)]
	var plain_args := args.duplicate()
	args.append_array(draw.get("args", []))
	var runs: Array = Profiles.by_name(String(draw.profile), args)
	var run_len: float = ext.call(along)
	var to_board := frame.affine_inverse()
	var sec := Basis(_axis(along), _axis(across), _axis(up))
	var off := grow * 0.5
	var at := func(x: float, q: Vector2) -> Vector3: return to_board * (sec * Vector3(x, q.x, q.y) + off)
	# The profile stopped short of its ends (#2305: a post's chamfers stop above its foot and under its
	# beam): `stops` {foot, head, ease, args}: the plain shape (the profile at `args`, the same points)
	# for `foot` from its start and `head` from its end, eased into the profile over `ease`.
	var stops: Dictionary = draw.get("stops", {})
	var plain: Array = runs
	var cuts: Array = [[-run_len * 0.5, 1.0], [run_len * 0.5, 1.0]]
	if not stops.is_empty():
		plain_args.append_array(stops.get("args", []))
		plain = Profiles.by_name(String(draw.profile), plain_args)
		var ease := float(stops.get("ease", 0.05))
		var a := -run_len * 0.5 + float(stops.get("foot", 0.0))
		var b := run_len * 0.5 - float(stops.get("head", 0.0))
		if b - a > ease * 2.0 + 0.01:
			cuts = [[-run_len * 0.5, 0.0], [a, 0.0], [a + ease, 1.0], [b - ease, 1.0], [b, 0.0], [run_len * 0.5, 0.0]]
	var perim := 0.0
	for run in runs:
		var r: PackedVector2Array = run
		for i in r.size() - 1:
			perim += r[i].distance_to(r[i + 1])
	var length := dims.x
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var add := func(p: Vector3, nn: Vector3, face: float, u: Vector2, across01: float) -> void:
		v.append(p)
		n.append(nn)
		uv.append(u)
		c0.append_array([seed, clampf(p.x / length, 0.0, 1.0), clampf(across01, -1.0, 1.0), face])
		c1.append_array([length, perim, dims.z, warp])
		c2.append_array([0.0, 0.0, ground_y, role + 10.0])
	var s := 0.0
	var x0 := -run_len * 0.5
	var x1 := run_len * 0.5
	var nc := cuts.size()
	for ri in runs.size():
		var r: PackedVector2Array = runs[ri]
		var rp: PackedVector2Array = plain[ri]
		# Each point's normal: the mean of its two segments' within the run (smooth), its own at the ends.
		var seg_n := []
		var seg_p := []
		for i in r.size() - 1:
			var d := r[i + 1] - r[i]
			seg_n.append(Vector2(d.y, -d.x).normalized())
			var dp := rp[i + 1] - rp[i]
			seg_p.append(Vector2(dp.y, -dp.x).normalized() if dp.length() > 1e-5 else seg_n[i])
		var base := v.size()
		for i in r.size():
			if i > 0:
				s += r[i - 1].distance_to(r[i])
			var q: Vector2 = (seg_n[maxi(i - 1, 0)] + seg_n[mini(i, seg_n.size() - 1)]).normalized()
			var qp: Vector2 = (seg_p[maxi(i - 1, 0)] + seg_p[mini(i, seg_p.size() - 1)]).normalized()
			var yy := s - perim * 0.5
			for c: Array in cuts:
				var k := float(c[1])
				var qq := qp.lerp(q, k).normalized()
				var nn := (to_board.basis * (sec * Vector3(0.0, qq.x, qq.y))).normalized()
				var p: Vector3 = at.call(float(c[0]), rp[i].lerp(r[i], k))
				add.call(p, nn, 0.0, Vector2(p.x, yy), yy / maxf(perim * 0.5, 1e-4))
		for i in r.size() - 1:
			for j in nc - 1:
				var a0 := base + i * nc + j
				idx.append_array([a0, a0 + 1, a0 + nc + 1, a0, a0 + nc + 1, a0 + nc])
	# The ends: the outline's polygon at each, in end grain.
	var ring := Profiles.outline(plain)
	var tri := Geometry2D.triangulate_polygon(ring)
	for e in [[x0, -1.0], [x1, 1.0]]:
		var nn := (to_board.basis * (sec * Vector3(float(e[1]), 0.0, 0.0))).normalized()
		var base := v.size()
		for q in ring:
			var p: Vector3 = at.call(float(e[0]), q)
			add.call(p, nn, 1.0, Vector2(p.y, p.z), p.y / maxf(dims.y * 0.5, 1e-4))
		for k in tri:
			idx.append(base + k)
	# Wound to face the normals (the profile's own way round decides it, as Profiles.to_mesh does).
	for k in range(0, idx.size(), 3):
		var pa := v[idx[k]]
		var face_n := (v[idx[k + 1]] - pa).cross(v[idx[k + 2]] - pa)
		if face_n.dot(n[idx[k]] + n[idx[k + 1]] + n[idx[k + 2]]) > 0.0:
			var t := idx[k + 1]
			idx[k + 1] = idx[k + 2]
			idx[k + 2] = t
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	arrays[Mesh.ARRAY_CUSTOM2] = c2
	arrays[Mesh.ARRAY_INDEX] = idx
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
	var hw := dims.y * 0.5
	var pad := 0.02 + grow.length() + float(draw.get("longer", 0.0))
	mesh.custom_aabb = AABB(Vector3(-pad, -hw - pad, -dims.z * 0.5 - pad), Vector3(length + pad * 2.0, dims.y + pad * 2.0, dims.z + pad * 2.0))
	mesh.set_meta(&"arrays", arrays)
	mesh.set_meta(&"board_frame", true)
	return mesh


## Boxes in the prop's space, one mesh: each {"size", "at", "rot"}, or a stick {"from", "to",
## "thick"} (an antler's tines), as PropModels draws them.
static func boxes(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	for b: Dictionary in list:
		var xf: Transform3D
		var size: Vector3
		if b.has("from"):
			var a := vec(b.from)
			var d := vec(b.to) - a
			size = Vector3(float(b.thick), float(b.thick), d.length())
			xf = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.FORWARD), a + d * 0.5)
		else:
			size = vec(b.size)
			xf = Transform3D(basis_of(b), vec(b.at))
		st.append_from(MemberMesh.box(size), 0, xf)
	return st.commit()


## A member's drawn mesh from its "draw" (in the prop's space), laid into the member's own space.
static func draw_mesh(draw: Dictionary, m: StructureMember) -> Mesh:
	var src: Mesh
	match String(draw.get("shape", "box")):
		"lathe":
			src = _placed(PropModels.lathe(_profile(draw.profile), int(draw.get("segments", 12)), bool(draw.get("grain_up", false))), draw)
		"sweep":
			src = _placed(sweep(_profile(draw.profile), deg_to_rad(float(draw.from)), deg_to_rad(float(draw.to)), int(draw.get("segments", 6)),
					bool(draw.get("grain_up", false)), bool(draw.get("caps", false))), draw)
		"disc":
			src = disc_cut(float(draw.radius), int(draw.get("segments", 32)), m, float(draw.get("above", 0.0)))
		"boxes":
			src = boxes(draw.boxes)
		"mesh":
			src = model_part(String(draw.model), String(draw.get("part", "")))
			if src == null:
				return MemberMesh.box(m.size)
			src = _placed(src, draw)
		"profile", "panel", "cut":
			# The woodwork's shapes (art's Profiles), made in the member's own space.
			return woodwork_mesh(draw, m)
		_:
			return MemberMesh.box(m.size)
	# Indexed, as MemberMesh's boxes are: a structure's batch (SurfaceTool.append_from) keeps the
	# first mesh's indices, and a mesh without any merged after an indexed one draws nothing.
	var st := SurfaceTool.new()
	st.append_from(src, 0, Transform3D.IDENTITY if draw.get("shape") == "disc" else m.transform.affine_inverse())
	st.index()
	return st.commit()


## A lathe or sweep turned about its own axis somewhere else: "rot" (degrees, XYZ) turns the prop's
## Y onto that axis (90 about X: a wheel's, across a wagon), "at" moves it there (a candle holder
## beside a piano's music desk; a wheel's hub).
static func _placed(src: Mesh, draw: Dictionary) -> Mesh:
	if not draw.has("at") and not draw.has("rot"):
		return src
	var moved := SurfaceTool.new()
	moved.append_from(src, 0, Transform3D(basis_of(draw), vec(draw.get("at", [0, 0, 0]))))
	return moved.commit()


## A part of a model made in Blender (docs/briefs/prop-factory.md: tools/blender/props/<model>.py ->
## assets/props/models/<model>.glb), in the prop's space: the mesh of its object named `part` (every
## mesh in it if ""), with the object's place in the model. Null if there's no such model or part.
static func model_part(model: String, part: String) -> Mesh:
	var key := model + "/" + part
	if _model_parts.has(key):
		return _model_parts[key]
	var path := MODELS_DIR + model + ".glb"
	var mesh: ArrayMesh = null
	if ResourceLoader.exists(path):
		var scene := (load(path) as PackedScene).instantiate()
		var st := SurfaceTool.new()
		var found := false
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			if part != "" and String(mi.name) != part:
				continue
			var xf := Transform3D.IDENTITY
			var n: Node = mi
			while n != scene and n is Node3D:
				xf = (n as Node3D).transform * xf
				n = n.get_parent()
			for surface in mi.mesh.get_surface_count():
				st.append_from(mi.mesh, surface, xf)
			found = true
		scene.free()
		if found:
			mesh = st.commit()
	if mesh == null:
		push_warning("PropKit: no model part %s" % key)
	_model_parts[key] = mesh
	return mesh


## The member's own axes by name ("x", "-z"...).
static func _axis(name: String) -> Vector3:
	var v := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}[name.trim_prefix("-")] as Vector3
	return -v if name.begins_with("-") else v


## The size of the member's box along an axis.
static func _extent(m: StructureMember, name: String) -> float:
	var a := _axis(name).abs()
	return m.size.x * a.x + m.size.y * a.y + m.size.z * a.z


## A member drawn as interior woodwork (docs/briefs/interior-woodwork.md; Profiles), in its own
## space, its box filled:
##   {"shape": "profile", "profile": "bar_top" | "chamfered" | "rounded" | "handrail" | "ogee" |
##    "beaded" | "rect", "along": its length's axis, "up": the section's y, "across": its x (signed:
##    "-z" turns the section's front to -Z), "args": the profile's numbers past its width and
##    thickness (a chamfer, a radius, rounded corners)}: a moulding run along the member;
##   {"shape": "panel", "out": the axis the field stands proud along, "bevel"}: a raised panel, its
##    other two axes in the member's order (x then y, or x then z...);
##   {"shape": "cut", "outline": [[a, b], ...], "plane": two axes ("zy": a along z, b along y)}: a
##    board cut to the outline (brackets, a crest), as thick as the member across the plane.
## Its strip's place from the member's id, so a batch of them doesn't repeat.
static func woodwork_mesh(draw: Dictionary, m: StructureMember) -> Mesh:
	var u0 := float(posmod(hash(String(m.member_id)), 199)) / 100.0
	match String(draw.shape):
		"profile":
			var along := String(draw.get("along", "x"))
			var up := String(draw.get("up", "y"))
			var across := String(draw.get("across", ""))
			if across == "":
				for n in ["x", "y", "z"]:
					if n != along.trim_prefix("-") and n != up.trim_prefix("-"):
						across = n
			var args: Array = [_extent(m, across), _extent(m, up)]
			args.append_array(draw.get("args", []))
			var runs: Array = Profiles.by_name(String(draw.profile), args)
			return Profiles.to_mesh(Profiles.extrude_tris(runs, _extent(m, along), u0),
					Transform3D(Basis(_axis(along), _axis(across), _axis(up)), Vector3.ZERO))
		"panel":
			var out := String(draw.get("out", "z"))
			var axes := ["x", "y", "z"].filter(func(n: String) -> bool: return n != out.trim_prefix("-"))
			var t := _extent(m, out)
			return Profiles.to_mesh(Profiles.panel_tris(_extent(m, axes[0]), _extent(m, axes[1]), t, float(draw.get("bevel", 0.05)), u0),
					Transform3D(Basis(_axis(axes[0]), _axis(axes[1]), _axis(out)), -_axis(out) * t * 0.5))
		"cut":
			var plane := String(draw.get("plane", "xy"))
			var a := String(plane[0])
			var b := String(plane[1])
			var n := ["x", "y", "z"].filter(func(k: String) -> bool: return k != a and k != b)[0] as String
			var shape := _profile(draw.outline)
			return Profiles.to_mesh(Profiles.cut_tris(shape, _extent(m, n), u0), Transform3D(Basis(_axis(a), _axis(b), _axis(n)), Vector3.ZERO))
	return MemberMesh.box(m.size)


static func _profile(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


## Part of a turned shape: the profile ([r, y]) swept about Y from angle `a0` to `a1` (radians,
## from +X toward +Z, as PropModels.lathe), smooth round it, UVs in metres (u round, v down the
## profile; `grain_up`: the other way, so a stave's grain runs up it), its cut ends left open (the
## rim's neighbours meet them) or, with `caps`, closed with the profile (a stave, seen when its
## neighbour's been shot out).
static func sweep(profile: PackedVector2Array, a0: float, a1: float, segments: int, grain_up := false, caps := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := [0.0]
	for i in range(1, profile.size()):
		along.append(along[i - 1] + profile[i].distance_to(profile[i - 1]))
	var r_mean := 0.0
	for p in profile:
		r_mean += p.x
	r_mean /= profile.size()
	# Outward is to the right of the way the profile runs when it runs anticlockwise round its
	# cross-section (r right, y up); a profile run clockwise (the rim's) has it on the left.
	var area := 0.0
	for i in profile.size():
		area += profile[i].cross(profile[(i + 1) % profile.size()])
	var side := 1.0 if area >= 0.0 else -1.0
	for i in profile.size() - 1:
		var p0 := profile[i]
		var p1 := profile[i + 1]
		var d := p1 - p0
		var n2 := Vector2(d.y, -d.x).normalized() * side  # the band's outward normal in (r, y)
		for s in segments:
			var t0 := lerpf(a0, a1, float(s) / segments)
			var t1 := lerpf(a0, a1, float(s + 1) / segments)
			var verts: Array[Vector3] = []
			var norms: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for c in [[t0, p0, along[i]], [t1, p0, along[i]], [t1, p1, along[i + 1]], [t0, p1, along[i + 1]]]:
				var t: float = c[0]
				var p: Vector2 = c[1]
				verts.append(Vector3(cos(t) * p.x, p.y, sin(t) * p.x))
				norms.append(Vector3(cos(t) * n2.x, n2.y, sin(t) * n2.x).normalized())
				uvs.append(Vector2(float(c[2]), t * r_mean) if grain_up else Vector2(t * r_mean, float(c[2])))
			_quad(st, verts, norms, uvs)
	if caps:
		var outline := profile.duplicate()
		if outline.size() > 3 and outline[0].is_equal_approx(outline[outline.size() - 1]):
			outline.remove_at(outline.size() - 1)
		var tris := Geometry2D.triangulate_polygon(outline)
		for end in [[a0, -1.0], [a1, 1.0]]:
			var t: float = end[0]
			# The cut face looks round the circle, back at a0 and on at a1.
			var n := Vector3(-sin(t), 0.0, cos(t)) * float(end[1])
			for i in range(0, tris.size(), 3):
				var v: Array[Vector3] = []
				for k in 3:
					var p := outline[tris[i + k]]
					v.append(Vector3(cos(t) * p.x, p.y, sin(t) * p.x))
				if (v[1] - v[0]).cross(v[2] - v[0]).dot(n) > 0.0:
					v = [v[0], v[2], v[1]]
				for q in v:
					st.set_normal(n)
					var p2 := Vector2(Vector2(q.x, q.z).length(), q.y)
					st.set_uv(Vector2(p2.y, p2.x) if grain_up else p2)
					st.add_vertex(q)
	return st.commit()


## A quad (four corners in order round it) as two triangles, wound as Godot's front faces are
## (clockwise as seen: the right-hand normal points away from the outward one), as PropModels'.
static func _quad(st: SurfaceTool, verts: Array[Vector3], norms: Array[Vector3], uvs: Array[Vector2]) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	var face := (verts[1] - verts[0]).cross(verts[2] - verts[0])
	if face.length_squared() < 1e-14:
		face = (verts[2] - verts[0]).cross(verts[3] - verts[0])
	if face.dot(norms[0] + norms[2]) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for k in order:
		st.set_normal(norms[k])
		st.set_uv(uvs[k])
		st.add_vertex(verts[k])


## The member's box cut round to a circle of `radius` about the prop's Y axis (a round top's
## boards, its baize): its top and bottom faces clipped to the circle, its sides the circle's arc
## and whatever of the box's own sides is left. In the member's own space, UVs in metres.
static func disc_cut(radius: float, segments: int, m: StructureMember, above := 0.0) -> ArrayMesh:
	var h := m.size * 0.5
	# A layer on its top (`above` thick) rather than the member itself: drawn about its own middle,
	# lifted onto the top by the caller's transform.
	var lift := 0.0
	if above > 0.0:
		lift = h.y + above * 0.5
		h.y = above * 0.5
	var inv := m.transform.affine_inverse()
	var poly := PackedVector2Array()
	for s in segments:
		var a := TAU * s / segments
		var p := inv * Vector3(cos(a) * radius, 0.0, sin(a) * radius)
		poly.append(Vector2(p.x, p.z))
	var rect := PackedVector2Array([Vector2(-h.x, -h.z), Vector2(h.x, -h.z), Vector2(h.x, h.z), Vector2(-h.x, h.z)])
	var cut := Geometry2D.intersect_polygons(poly, rect)
	var outline: PackedVector2Array = cut[0] if not cut.is_empty() else rect
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(outline)
	for face in [1.0, -1.0]:
		var n := Vector3(0, face, 0)
		for i in range(0, tris.size(), 3):
			var v: Array[Vector3] = []
			for k in 3:
				var p := outline[tris[i + k]]
				v.append(Vector3(p.x, h.y * face + lift, p.y))
			if (v[1] - v[0]).cross(v[2] - v[0]).dot(n) > 0.0:
				v = [v[0], v[2], v[1]]
			for q in v:
				st.set_normal(n)
				st.set_uv(Vector2(q.x, q.z))
				st.add_vertex(q)
	# Sides: each edge of the outline, facing out from its middle.
	var mid := Vector2.ZERO
	for p in outline:
		mid += p
	mid /= maxf(outline.size(), 1)
	var run := 0.0
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var e := b - a
		var n2 := Vector2(e.y, -e.x).normalized()
		if n2.dot((a + b) * 0.5 - mid) < 0.0:
			n2 = -n2
		var n := Vector3(n2.x, 0.0, n2.y)
		var span := e.length()
		_quad(st, [Vector3(a.x, lift - h.y, a.y), Vector3(b.x, lift - h.y, b.y), Vector3(b.x, lift + h.y, b.y), Vector3(a.x, lift + h.y, a.y)],
				[n, n, n, n], [Vector2(run, 0), Vector2(run + span, 0), Vector2(run + span, h.y * 2.0), Vector2(run, h.y * 2.0)])
		run += span
	return st.commit()


## Convex hull (Andrew's monotone chain), anticlockwise in x/y.
static func hull(points: Array[Vector2]) -> PackedVector2Array:
	var pts := points.duplicate()
	pts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	if pts.size() < 3:
		return PackedVector2Array(pts)
	var lower: Array[Vector2] = []
	for p: Vector2 in pts:
		while lower.size() >= 2 and (lower[-1] - lower[-2]).cross(p - lower[-2]) <= 0.0:
			lower.pop_back()
		lower.append(p)
	var upper: Array[Vector2] = []
	for i in range(pts.size() - 1, -1, -1):
		var p: Vector2 = pts[i]
		while upper.size() >= 2 and (upper[-1] - upper[-2]).cross(p - upper[-2]) <= 0.0:
			upper.pop_back()
		upper.append(p)
	lower.pop_back()
	upper.pop_back()
	return PackedVector2Array(lower + upper)


## Inside an anticlockwise convex polygon by at least `margin` (on the edge counts, with none).
static func inside(poly: PackedVector2Array, p: Vector2, margin := 0.0) -> bool:
	if poly.size() < 3:
		return false
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if (b - a).normalized().cross(p - a) < margin - 1e-6:
			return false
	return true
