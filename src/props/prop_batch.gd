class_name PropBatch
extends Node3D
## Kit props at rest drawn together (docs/briefs/props-scale.md): each KitProp draws its untouched
## members as one mesh a material (Structure's batches), its dress and a far-lamp shadow, so three
## draws a prop, each again in every shadow pass; a cluttered street is hundreds. Here the resting
## props in each patch of town (CELL) are one mesh a material and one shadow, joined from their own
## batches. The moment anything happens to a prop (a member unbatched: a hole, heat, breaking,
## going loose; it's moved, hidden or freed) it `leave`s: its stretch of the cell's mesh is zeroed
## in place (its vertices one stretch, its triangles only its own: they collapse to a point; no rebuild, no hitch) and its own
## batches show again. A cell is built again only when a prop joins it.
##
## Only materials that look the same in any mesh's space are joined: the texel grid's UV and world
## mappings, the weathering layer only where the mesh doesn't carry it (CUSTOM0/1, read in the
## mesh's space); anything else stays the prop's own. Its shadow is joined all the same (#2105: a
## shadow has no material): the cell's shadow mesh takes it (positions and normals, on its layers,
## culled as its material culls) and the prop's own mesh draws without casting until it leaves,
## when its stretch is zeroed as the rest are. Only where the material can't change the shadow
## (`shadow_cull`): nothing see-through, cut out or moved in its shader. The barber's front was
## ~2,200 draws of his furnishings' own shadows, each in the sun's splits and six window spots.
## The Compatibility renderer picks each object's lights from a short list,
## so a cell spanning a room would be lit differently: there it isn't used (as StaticBatch).

## Patches of town (m): each cell's meshes are culled as one.
const CELL := 20.0
## A range's count where its cell's mesh is the lone prop's own.
const LONE := -1
const TEXEL_SHADERS := ["res://src/render/texel_grid.gdshader", "res://src/render/texel_grid_blocks.gdshader"]

## Vector3i -> {key -> MeshInstance3D}
var _cells := {}
## The prop (a KitProp, a GlassProp or LooseProp) -> {"cell": Vector3i, "parts": [[key, its mesh (a shadow part: its shared shadow copy), Transform3D, its own MeshInstance3D,
## its cast_shadow (it draws, not casting, while joined), or -1 (hidden while joined), that copy's key in `_flats` ("" none)]], "gone"}
var _props := {}
## Vector3i -> {key -> [the prop, first vertex, count] in mesh order}
var _ranges := {}
var _dirty := {}
var _in_cell := {}  # Vector3i -> how many props in it
var _queued := false
## key -> [material or null (the shadow), cast_shadow, layers]
var _keys := {}
## The shadow copies (`_shadow_flat`) of meshes props share, made once a mesh while any joined prop holds
## one: a GlassProp's or LooseProp's model is one mesh for every lamp or bottle of it. (Build 8002: a
## de-indexed copy a part, and cells of them, were 7.7 MB of the hotel's dressing, 0.5 KB a member over
## test_member_memory's 20; a part now holds its own mesh and a cell keeps the index.)
## "<mesh id>|<its vertices>" -> [ArrayMesh, how many parts hold it]
var _flats := {}

## Off (`-- --no-prop-batch`: the bench's before): every prop draws its own.
static var enabled := not "--no-prop-batch" in OS.get_cmdline_user_args()


## The batch for `prop`'s world: a child of the topmost Node3D above it (the street), made the
## first time. Null where it isn't used.
static func for_prop(prop: Node3D) -> PropBatch:
	if not enabled or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return null
	var top: Node3D = null
	var n := prop.get_parent()
	while n is Node3D:
		top = n
		n = n.get_parent()
	if top == null:
		return null
	var b := top.get_node_or_null(^"PropBatch") as PropBatch
	if b == null:
		b = PropBatch.new()
		b.name = "PropBatch"
		top.add_child(b)
	return b


## Join a prop at rest (a KitProp, a GlassProp or LooseProp: anything with `batch_nodes()`, the
## meshes it draws): its own batches hidden, its meshes in its cell's (built at the end of the
## frame, with every other prop joining).
func join(prop: Node3D) -> void:
	if _props.has(prop) or not prop.is_inside_tree():
		return
	var parts := []
	var inv := global_transform.affine_inverse()
	for mi: MeshInstance3D in prop.call(&"batch_nodes"):
		if not mi.mesh is ArrayMesh or not mi.visible or mi.mesh.get_surface_count() == 0 or not _plain(mi):
			continue
		var shadow := mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		var mat := mi.material_override
		if not shadow and not joins(mat, mi.mesh):
			# Drawn by itself; its shadow in the cell's (#2105).
			var cull := shadow_cull(mi)
			if cull < 0:
				continue
			var sk := "s%d|%d" % [cull, mi.layers]
			if not _keys.has(sk):
				_keys[sk] = [_cull_material(cull), GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, mi.layers]
			parts.append([sk, _flat_of(mi.mesh), inv * mi.global_transform, mi, mi.cast_shadow, _flat_key(mi.mesh)])
			continue
		var key := "%d|%d|%d" % [0 if shadow else mat.get_instance_id(), mi.cast_shadow, mi.layers]
		if not _keys.has(key):
			_keys[key] = [null if shadow else mat, mi.cast_shadow, mi.layers]
		parts.append([key, mi.mesh, inv * mi.global_transform, mi, -1, ""])
	if parts.is_empty():
		return
	for p: Array in parts:
		if int(p[4]) < 0:
			(p[3] as MeshInstance3D).visible = false
		else:
			(p[3] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cell := Vector3i((prop.global_position / CELL).floor())
	var gone := leave.bind(prop)
	_props[prop] = {"cell": cell, "parts": parts, "gone": gone}
	_in_cell[cell] = int(_in_cell.get(cell, 0)) + 1
	prop.tree_exiting.connect(gone, CONNECT_ONE_SHOT)
	_dirty[cell] = true
	if not _queued:
		_queued = true
		_rebuild.call_deferred()


## The prop's own batches again, and its stretch of its cell's meshes gone (now).
func leave(prop: Node3D) -> void:
	var e: Dictionary = _props.get(prop, {})
	if e.is_empty():
		return
	_props.erase(prop)
	if prop.tree_exiting.is_connected(e.gone):
		prop.tree_exiting.disconnect(e.gone)
	for p: Array in e.parts:
		_let_go(p[5])
		if is_instance_valid(p[3]):
			if int(p[4]) < 0:
				(p[3] as MeshInstance3D).visible = true
			else:
				(p[3] as MeshInstance3D).cast_shadow = int(p[4]) as GeometryInstance3D.ShadowCastingSetting
	var cell: Vector3i = e.cell
	_in_cell[cell] = int(_in_cell.get(cell, 1)) - 1
	if _in_cell[cell] <= 0:
		_in_cell.erase(cell)
	if _dirty.has(cell):
		return  # not built yet: it's built without it
	if not _in_cell.has(cell):
		# The last of the cell's: nothing left to draw there.
		for mi: Variant in (_cells.get(cell, {}) as Dictionary).values():
			if is_instance_valid(mi):
				(mi as Node).queue_free()
		_cells.erase(cell)
		_ranges.erase(cell)
		return
	var ranges: Dictionary = _ranges.get(cell, {})
	for key: String in ranges.keys():
		var mi: MeshInstance3D = (_cells.get(cell, {}) as Dictionary).get(key)
		var mesh := mi.mesh as ArrayMesh if mi else null
		if mesh == null:
			continue
		if int(ranges[key][0][2]) == LONE:
			if ranges[key][0][0] == prop:
				mi.visible = false
				mi.queue_free()
				(_cells[cell] as Dictionary).erase(key)
				ranges.erase(key)
			continue
		var stride := RenderingServer.mesh_surface_get_format_vertex_stride(mesh.surface_get_format(0), mesh.surface_get_array_len(0))
		for r: Array in ranges[key]:
			if r[0] == prop:
				var zeros := PackedByteArray()
				zeros.resize(int(r[2]) * stride)
				RenderingServer.mesh_surface_update_vertex_region(mesh.get_rid(), 0, int(r[1]) * stride, zeros)


func has(prop: Node3D) -> bool:
	return _props.has(prop)


func prop_count() -> int:
	return _props.size()


## How many meshes it draws (tests, the bench).
func mesh_count() -> int:
	var n := 0
	for cell: Vector3i in _cells:
		n += (_cells[cell] as Dictionary).size()
	return n


## Joined in a cell's mesh: the texel grid's UV and world mappings (weathered only where the mesh
## carries no CUSTOM0: the stains are laid in the mesh's space), or a plain opaque material not
## mapped in its mesh's space.
static func joins(mat: Material, mesh: ArrayMesh) -> bool:
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader == null or not sm.shader.resource_path in TEXEL_SHADERS:
			return false
		if sm.get_shader_parameter(&"use_weather") == true and mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0:
			return false
		return sm.get_shader_parameter(&"mapping") != PixelArt.Mapping.TRIPLANAR
	if mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		return bm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not (bm.uv1_triplanar and not bm.uv1_world_triplanar)
	return false


## How a shadow of `mi` is cast when its material doesn't matter to it (#2105): the face culled as
## its material culls (BaseMaterial3D.CullMode: 0 back, 1 front, 2 none), or -1 where the material
## changes the shadow (see-through, cut out, holed, its vertices moved or set per instance), or
## the node draws in a way a joined mesh wouldn't (faded by distance, an overlay, skinned).
static func shadow_cull(mi: MeshInstance3D) -> int:
	if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or mi.mesh == null \
			or mi.mesh.get_surface_count() != 1 or not _plain(mi):
		return -1
	var mat := mi.material_override
	if mat == null:
		mat = mi.mesh.surface_get_material(0)
	if mat == null or mat.next_pass != null:
		return -1
	var cull := -1
	if mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or bm.blend_mode != BaseMaterial3D.BLEND_MODE_MIX \
				or bm.no_depth_test or bm.grow or bm.use_point_size or bm.use_particle_trails or bm.fixed_size \
				or bm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or bm.depth_draw_mode == BaseMaterial3D.DEPTH_DRAW_DISABLED \
				or bm.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED or bm.proximity_fade_enabled:
			return -1
		cull = bm.cull_mode
	elif mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader == null:
			return -1
		if sm.shader.resource_path in TEXEL_SHADERS:
			# Its one `discard` cuts its holes (`hole_count`); it moves no vertex and culls back faces.
			var holes: Variant = sm.get_shader_parameter(&"hole_count")
			if holes != null and int(holes) > 0:
				return -1
			cull = BaseMaterial3D.CULL_BACK
		else:
			cull = _shader_cull(sm.shader)
	if cull >= 0 and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED:
		cull = BaseMaterial3D.CULL_DISABLED
	return cull


## Drawn plainly: nothing on the node itself that a cell's mesh wouldn't carry (faded, by distance,
## an overlay, its own surface material, skinned).
static func _plain(mi: MeshInstance3D) -> bool:
	if mi.transparency > 0.0 or mi.material_overlay != null or mi.visibility_range_begin > 0.0 \
			or mi.visibility_range_end > 0.0 or mi.skin != null:
		return false
	for k in mi.get_surface_override_material_count():
		if mi.get_surface_override_material(k) != null and mi.material_override == null:
			return false
	return true


static var _shader_culls := {}  # Shader -> its cull, or -1


## A shader's cull (as shadow_cull) if nothing in it changes its shadow: no `discard`, no ALPHA, its
## vertices not moved (VERTEX or POSITION written), drawn opaque with the depth test; -1 else. Read
## from its code, its includes with it.
static func _shader_cull(sh: Shader) -> int:
	if _shader_culls.has(sh):
		return int(_shader_culls[sh])
	var code := _shader_code(sh.code, 0)
	var cull := BaseMaterial3D.CULL_BACK
	var re := RegEx.create_from_string("\\bdiscard\\b|\\bALPHA|\\b(VERTEX|POSITION)\\s*([-+*/]?=)(?!=)|\\b(blend_add|blend_sub|blend_mul|blend_premul_alpha|depth_test_disabled|depth_draw_never|skip_vertex_transform|particle_trails)\\b")
	if code == "" or re.search(code) != null:
		cull = -1
	elif RegEx.create_from_string("\\bcull_disabled\\b").search(code):
		cull = BaseMaterial3D.CULL_DISABLED
	elif RegEx.create_from_string("\\bcull_front\\b").search(code):
		cull = BaseMaterial3D.CULL_FRONT
	_shader_culls[sh] = cull
	return cull


static func _shader_code(code: String, depth: int) -> String:
	var inc := RegEx.create_from_string("#include\\s+\"([^\"]+)\"")
	for m: RegExMatch in inc.search_all(code):
		var path := m.get_string(1)
		var sub := load(path) as ShaderInclude if depth < 4 and ResourceLoader.exists(path) else null
		if sub == null:
			return ""  # (unread: not joined)
		code += "\n" + _shader_code(sub.code, depth + 1)
	return code


static var _culls := {}  # cull -> the shadow meshes' material (null: the default's back faces)


static func _cull_material(cull: int) -> Material:
	if cull == BaseMaterial3D.CULL_BACK:
		return null
	if not _culls.has(cull):
		var m := StandardMaterial3D.new()
		m.cull_mode = cull as BaseMaterial3D.CullMode
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_culls[cull] = m
	return _culls[cull]


static func _flat_key(mesh: ArrayMesh) -> String:
	return "%d|%d" % [mesh.get_instance_id(), mesh.surface_get_array_len(0)]


## The mesh's shadow copy, shared by every part holding that mesh.
func _flat_of(mesh: ArrayMesh) -> ArrayMesh:
	var k := _flat_key(mesh)
	var e: Array = _flats.get(k, [])
	if e.is_empty():
		e = [_shadow_flat(mesh), 0]
		_flats[k] = e
	e[1] = int(e[1]) + 1
	return e[0]


func _let_go(k: String) -> void:
	if k == "":
		return
	var e: Array = _flats.get(k, [])
	if e.is_empty():
		return
	e[1] = int(e[1]) - 1
	if int(e[1]) <= 0:
		_flats.erase(k)


## Its first surface's positions and normals alone (and its index): what a shadow is drawn from.
static func _shadow_flat(mesh: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	var n: Variant = a[Mesh.ARRAY_NORMAL]
	if n is PackedVector3Array and (n as PackedVector3Array).size() == (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		out[Mesh.ARRAY_NORMAL] = n
	if a[Mesh.ARRAY_INDEX] is PackedInt32Array and not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		out[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return m


## The mesh's first surface without its index (each triangle its own three vertices): for a cell's key
## whose parts aren't all indexed (SurfaceTool.append_from can't mix them). Indexed or not, a prop's
## vertices are one stretch of its cell's mesh, its triangles only its own: zeroed, they collapse.
static func _flat(mesh: ArrayMesh) -> ArrayMesh:
	if mesh.surface_get_array_index_len(0) <= 0:
		return mesh
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	st.deindex()
	return st.commit()


func _rebuild() -> void:
	_queued = false
	for cell: Vector3i in _dirty:
		_build(cell)
	_dirty.clear()


func _build(cell: Vector3i) -> void:
	var tools := {}  # key -> SurfaceTool
	var ranges := {}
	var counts := {}
	var indexed := {}  # key -> whether every part's mesh is indexed (then its cell's is too)
	var parts_of := {}  # key -> how many parts it joins
	# A lone part's: nothing to join it to, so the cell draws that very mesh at its place: the same one draw and no copy of it kept
	# (#2178: ChatGPT's props wear a material each, so nearly every one of the hotel's 135 was copied whole).
	var lone := {}  # key -> its part
	for prop: Variant in _props:
		var e: Dictionary = _props[prop]
		if e.cell == cell and is_instance_valid(prop):
			for p: Array in e.parts:
				parts_of[p[0]] = int(parts_of.get(p[0], 0)) + 1
				indexed[p[0]] = bool(indexed.get(p[0], true)) and (p[1] as ArrayMesh).surface_get_array_index_len(0) > 0
	for prop: Variant in _props:
		var e: Dictionary = _props[prop]
		if e.cell != cell or not is_instance_valid(prop):
			continue
		for p: Array in e.parts:
			var key: String = p[0]
			if int(parts_of[key]) == 1 and (p[1] as ArrayMesh).get_surface_count() == 1:
				lone[key] = p
				ranges[key] = [[prop, 0, LONE]]
				continue
			var mesh: ArrayMesh = p[1] if indexed[key] else _flat(p[1])
			var st: SurfaceTool = tools.get(key)
			if st == null:
				st = SurfaceTool.new()
				tools[key] = st
			var n := mesh.surface_get_array_len(0)
			st.append_from(mesh, 0, p[2])
			ranges.get_or_add(key, []).append([prop, int(counts.get(key, 0)), n])
			counts[key] = int(counts.get(key, 0)) + n
	var old: Dictionary = _cells.get(cell, {})
	for key: String in old:
		if not tools.has(key) and not lone.has(key) and is_instance_valid(old[key]):
			(old[key] as Node).queue_free()
	var now := {}
	for key: String in tools.keys() + lone.keys():
		var mi: MeshInstance3D = old.get(key)
		if mi == null or not is_instance_valid(mi):
			mi = MeshInstance3D.new()
			mi.name = "Cell"
			var k: Array = _keys[key]
			mi.material_override = k[0]
			mi.cast_shadow = k[1]
			mi.layers = k[2]
			add_child(mi)
		mi.mesh = lone[key][1] if lone.has(key) else (tools[key] as SurfaceTool).commit()
		mi.transform = lone[key][2] if lone.has(key) else Transform3D.IDENTITY
		now[key] = mi
	if now.is_empty():
		_cells.erase(cell)
		_ranges.erase(cell)
	else:
		_cells[cell] = now
		_ranges[cell] = ranges
