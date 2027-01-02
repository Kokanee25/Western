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
## mesh's space); anything else stays the prop's own. Every shadow is joined, whatever its material (#2105,
## #2220: a shadow has none): a cell's props cast one mesh of their corners alone, for the sun, each window, the lamps
## near and far; the meshes drawn cast nothing until their prop leaves. Only where the material can't
## change the shadow (`shadow_cull`): nothing see-through, cut out or moved in its shader. By material, the furnishings
## of saloon B's bar room were 30 draws in each of its twenty windows' shadows.
## The scanned wood (scan_wood.gdshader) is bowed and grained along each board in its own mesh's space,
## so a prop drew it a mesh a way its boards lie (a counter four). In a cell each vertex carries its board's
## turn (CUSTOM3, a quaternion) and the shader works in that: one mesh a wood (#2220: the store's, saloon's
## and church's 264 draws are 31).
## A prop in a building is in that storey's cell, not its patch of town's: a room's furnishings are
## hidden with it (WallOccluders), and the street's aren't drawn for them.
## The Compatibility renderer picks each object's lights from a short list,
## so a cell spanning a room would be lit differently: there it isn't used (as StaticBatch).

## Patches of town (m): each cell's meshes are culled as one.
const CELL := 20.0
const SCAN_SHADER := "res://src/render/scan_wood.gdshader"
## What a scan wood board's mesh carries (PropKit.board_mesh): its own place in CUSTOM0 to 2, as floats.
const BOARD := Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2
const BOARD_FLOATS := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
## Keys whose meshes are put together here and not by SurfaceTool: boards ("w") and shadows ("s").
const BY_HAND := ["w", "s"]
## Cells in a building: y from here, by storey (a patch of town's are its own place).
const INDOORS := 1000
const TEXEL_SHADERS := ["res://src/render/texel_grid.gdshader", "res://src/render/texel_grid_blocks.gdshader"]

## Vector3i -> {key -> MeshInstance3D}
var _cells := {}
## The prop (a KitProp, a GlassProp or LooseProp) -> {"cell": Vector3i, "parts": [[key ("" none: nothing of it in the
## cell's meshes), its mesh, Transform3D, its own MeshInstance3D (null: a shadow beside a part already listed),
## its cast_shadow (it draws, not casting, while joined), or -1 (hidden while joined)]], "gone"}
var _props := {}
## Vector3i -> {key -> [the prop, first vertex, count] in mesh order}
var _ranges := {}
var _dirty := {}
var _in_cell := {}  # Vector3i -> how many props in it
var _queued := false
var _inside := PackedInt64Array()  # the buildings with cells, in order (a cell's x)
## key -> [material or null (the shadow), cast_shadow, layers]
var _keys := {}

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
	var shadows := []  # [cull, layers, mesh, transform]
	var far: Array[MeshInstance3D] = []
	var covered := true  # every shadow it casts is in the cell's
	var inv := global_transform.affine_inverse()
	for mi: MeshInstance3D in prop.call(&"batch_nodes"):
		if not mi.mesh is ArrayMesh or not mi.visible or mi.mesh.get_surface_count() == 0 or not _plain(mi):
			covered = covered and (not mi.visible or mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			continue
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			far.append(mi)
			continue
		var at := inv * mi.global_transform
		var mat := mi.material_override
		var cull := shadow_cull(mi)
		if cull >= 0:
			shadows.append([cull, mi.layers, mi.mesh, at])
		elif mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			covered = false
		var boards := joins_boards(mat, mi.mesh) and is_rigid(at.basis)
		if boards or joins(mat, mi.mesh):
			var casts := int(mi.cast_shadow) if cull < 0 else 0
			var key := "%s%d|%d|%d" % ["w" if boards else "", mat.get_instance_id(), casts, mi.layers]
			if not _keys.has(key):
				_keys[key] = [mat, casts, mi.layers]
			parts.append([key, mi.mesh, at, mi, -1])
		elif cull >= 0:
			parts.append(["", null, at, mi, mi.cast_shadow])  # (drawn by itself; its shadow in the cell's)
	# A kit prop's own far lamps' shadow mesh is the same wood again: where all it casts is in the cell's shadow, that
	# one serves the far lamps too.
	var walls := Layers.VIS_WALLS if covered and not far.is_empty() else 0
	for e: Array in shadows:
		parts.append([_shadow_key(e[0], int(e[1]) | walls), e[2], e[3], null, 0])
	for mi in far:
		parts.append(["" if walls else _shadow_key(BaseMaterial3D.CULL_BACK, mi.layers), mi.mesh, inv * mi.global_transform, mi, -1])
	if parts.is_empty():
		return
	for p: Array in parts:
		if p[3] == null:
			continue
		if int(p[4]) < 0:
			(p[3] as MeshInstance3D).visible = false
		else:
			(p[3] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cell := cell_of(prop)
	var gone := leave.bind(prop)
	_props[prop] = {"cell": cell, "parts": parts, "gone": gone}
	_in_cell[cell] = int(_in_cell.get(cell, 0)) + 1
	prop.tree_exiting.connect(gone, CONNECT_ONE_SHOT)
	_dirty[cell] = true
	if not _queued:
		_queued = true
		_rebuild.call_deferred()


## The cell a prop is drawn in: its storey of the building it stands in, or its patch of town.
func cell_of(prop: Node3D) -> Vector3i:
	var at := prop.global_position
	var n := prop.get_parent()
	while n is Node3D:
		var b := n as FalseFrontBuilding
		if b:
			var p := b.global_transform.affine_inverse() * at
			if p.x > 0.0 and p.x < b.width and p.z > 0.0 and p.z < b.depth:
				var i := _inside.find(b.get_instance_id())
				if i < 0:
					i = _inside.size()
					_inside.append(b.get_instance_id())
				var storey := 0
				var levels: Variant = b.get(&"spec").get("levels") if b.get(&"spec") is Dictionary else null
				if levels is Dictionary:
					for l: Variant in (levels as Dictionary).values():
						if l is Dictionary and l.has("top") and p.y > float(l.top) - 0.1:
							storey += 1
				return Vector3i(i, INDOORS + storey, 0)
			break
		n = n.get_parent()
	return Vector3i((at / CELL).floor())


## The prop's own batches again, and its stretch of its cell's meshes gone (now).
func leave(prop: Node3D) -> void:
	var e: Dictionary = _props.get(prop, {})
	if e.is_empty():
		return
	_props.erase(prop)
	if prop.tree_exiting.is_connected(e.gone):
		prop.tree_exiting.disconnect(e.gone)
	for p: Array in e.parts:
		if p[3] != null and is_instance_valid(p[3]):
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
	for key: String in ranges:
		var mi: MeshInstance3D = (_cells.get(cell, {}) as Dictionary).get(key)
		var mesh := mi.mesh as ArrayMesh if mi else null
		if mesh == null:
			continue
		var stride := RenderingServer.mesh_surface_get_format_vertex_stride(mesh.surface_get_format(0), mesh.surface_get_array_len(0))
		for r: Array in ranges[key]:
			if r[0] == prop:
				var zeros := PackedByteArray()
				zeros.resize(int(r[2]) * stride)
				RenderingServer.mesh_surface_update_vertex_region(mesh.get_rid(), 0, int(r[1]) * stride, zeros)
				if key.begins_with("w"):
					# A board's corners are moved by what they carry (its bow): that gone too, they meet at the point.
					var wide := RenderingServer.mesh_surface_get_format_attribute_stride(mesh.surface_get_format(0), mesh.surface_get_array_len(0))
					zeros.resize(0)
					zeros.resize(int(r[2]) * wide)
					RenderingServer.mesh_surface_update_attribute_region(mesh.get_rid(), 0, int(r[1]) * wide, zeros)


## What it draws in a building (RoomShadows).
func cells_in(b: Node3D) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	var i := _inside.find(b.get_instance_id())
	if i >= 0:
		for cell: Vector3i in _cells:
			if cell.y >= INDOORS and cell.x == i:
				for mi: Variant in (_cells[cell] as Dictionary).values():
					if is_instance_valid(mi):
						out.append(mi)
	return out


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


## Joined with its boards' turns carried (`_boards`): the scanned wood on boards that carry their own place,
## not a cut's raw face nor siding whose joints are drawn shut (both read the vertex in the mesh's space).
static func joins_boards(mat: Material, mesh: ArrayMesh) -> bool:
	var sm := mat as ShaderMaterial
	if sm == null or sm.shader == null or sm.shader.resource_path != SCAN_SHADER or sm.next_pass != null or mesh.get_surface_count() != 1:
		return false
	var f := mesh.surface_get_format(0)
	if f & BOARD != BOARD or f & BOARD_FLOATS != BOARD_FLOATS or f & Mesh.ARRAY_FORMAT_CUSTOM3 or mesh.surface_get_array_index_len(0) <= 0:
		return false
	var close: Variant = sm.get_shader_parameter(&"joint_close")
	return sm.get_shader_parameter(&"raw_cut") != true and (close == null or float(close) == 0.0)


## Turned and moved only: neither scaled nor mirrored.
static func is_rigid(b: Basis) -> bool:
	return absf(b.determinant() - 1.0) < 0.001 and b.is_conformal() and absf(b.x.length() - 1.0) < 0.001


## Boards' meshes [mesh, transform] as one, each vertex with its board's turn.
static func _boards(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var c: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var index := PackedInt32Array()
	var flags := 0
	for p: Array in parts:
		flags |= (p[0] as ArrayMesh).surface_get_format(0)
	for p: Array in parts:
		var a := (p[0] as ArrayMesh).surface_get_arrays(0)
		var xf: Transform3D = p[1]
		var base := v.size()
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := pv.size()
		v.append_array(xf * pv)
		nr.append_array(Transform3D(xf.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		if flags & Mesh.ARRAY_FORMAT_TEX_UV2:
			if a[Mesh.ARRAY_TEX_UV2] is PackedVector2Array:
				uv2.append_array(a[Mesh.ARRAY_TEX_UV2])
			uv2.resize(base + n)
		if flags & Mesh.ARRAY_FORMAT_COLOR:
			if a[Mesh.ARRAY_COLOR] is PackedColorArray:
				col.append_array(a[Mesh.ARRAY_COLOR])
			else:
				var white := PackedColorArray()
				white.resize(n)
				white.fill(Color.WHITE)
				col.append_array(white)
		for i in 3:
			c[i].append_array(a[Mesh.ARRAY_CUSTOM0 + i])
		var q := xf.basis.orthonormalized().get_rotation_quaternion()
		var turn := PackedFloat32Array([q.x, q.y, q.z, q.w])
		while turn.size() < n * 4:
			turn.append_array(turn)
		turn.resize(n * 4)
		c[3].append_array(turn)
		for i: int in a[Mesh.ARRAY_INDEX]:
			index.append(i + base)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = nr
	out[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		out[Mesh.ARRAY_TEX_UV2] = uv2
	if not col.is_empty():
		out[Mesh.ARRAY_COLOR] = col
	for i in 4:
		out[Mesh.ARRAY_CUSTOM0 + i] = c[i]
	out[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {},
			BOARD_FLOATS | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT))
	return m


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
		if sm.shader.resource_path == SCAN_SHADER:
			# (It bows each board a few millimetres: under what a shadow shows.)
			cull = BaseMaterial3D.CULL_BACK if joins_boards(mat, mi.mesh) else -1
		elif sm.shader.resource_path in TEXEL_SHADERS:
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


func _shadow_key(cull: int, on_layers: int) -> String:
	var key := "s%d|%d" % [cull, on_layers]
	if not _keys.has(key):
		_keys[key] = [_cull_material(cull), GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, on_layers]
	return key


## Meshes [mesh, transform] as one shadow: their corners and triangles alone.
static func _shadows(parts: Array) -> ArrayMesh:
	var read := {}  # mesh -> [its corners, its index] (every glass of a kind is one mesh)
	var v := PackedVector3Array()
	var index := PackedInt32Array()
	for p: Array in parts:
		if not read.has(p[0]):
			var a := (p[0] as ArrayMesh).surface_get_arrays(0)
			var own := PackedInt32Array()
			if a[Mesh.ARRAY_INDEX] is PackedInt32Array:
				own = a[Mesh.ARRAY_INDEX]
			if own.is_empty():
				own = PackedInt32Array(range((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
			read[p[0]] = [a[Mesh.ARRAY_VERTEX], own]
		var m: Array = read[p[0]]
		var base := v.size()
		v.append_array((p[1] as Transform3D) * (m[0] as PackedVector3Array))
		for i: int in m[1]:
			index.append(i + base)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return mesh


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
	var boards := {}  # key -> [[mesh, transform]] (`_boards`, `_shadows`)
	var ranges := {}
	var counts := {}
	var indexed := {}  # key -> whether every part's mesh is indexed (then its cell's is too)
	for prop: Variant in _props:
		var e: Dictionary = _props[prop]
		if e.cell == cell and is_instance_valid(prop):
			for p: Array in e.parts:
				if p[0] == "" or String(p[0])[0] in BY_HAND:
					continue
				indexed[p[0]] = bool(indexed.get(p[0], true)) and (p[1] as ArrayMesh).surface_get_array_index_len(0) > 0
	for prop: Variant in _props:
		var e: Dictionary = _props[prop]
		if e.cell != cell or not is_instance_valid(prop):
			continue
		for p: Array in e.parts:
			var key: String = p[0]
			if key == "":
				continue
			if key[0] in BY_HAND:
				boards.get_or_add(key, []).append([p[1], p[2]])
				var held := (p[1] as ArrayMesh).surface_get_array_len(0)
				ranges.get_or_add(key, []).append([prop, int(counts.get(key, 0)), held])
				counts[key] = int(counts.get(key, 0)) + held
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
	tools.merge(boards)
	for key: String in old:
		if not tools.has(key) and is_instance_valid(old[key]):
			(old[key] as Node).queue_free()
	var now := {}
	for key: String in tools:
		var mi: MeshInstance3D = old.get(key)
		if mi == null or not is_instance_valid(mi):
			mi = MeshInstance3D.new()
			mi.name = "Cell"
			var k: Array = _keys[key]
			mi.material_override = k[0]
			mi.cast_shadow = k[1]
			mi.layers = k[2]
			add_child(mi)
		if key[0] in BY_HAND:
			mi.mesh = _boards(tools[key]) if key[0] == "w" else _shadows(tools[key])
		else:
			mi.mesh = (tools[key] as SurfaceTool).commit()
		now[key] = mi
	if now.is_empty():
		_cells.erase(cell)
		_ranges.erase(cell)
	else:
		_cells[cell] = now
		_ranges[cell] = ranges
