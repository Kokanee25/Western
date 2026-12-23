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

## (Gameplay's, #2209, Sean's word: the duplicates first.) A joined kit prop's own batches are hidden,
## holding the same vertices its cell draws: far from you they're let go (`let_go`) and made again from
## its members the moment it leaves, or as you come near (`take_back`; TownMemory steps `far_some`).
## Vector3i -> how many of the cell's props have theirs let go. Such a cell isn't built again (it has
## no meshes to build from): a prop that comes to rest there waits (`_waiting`), drawing itself, and
## joins when the cell's props have theirs back.
var _let_go_in := {}
var _waiting := {}  # the prop -> its cell
var _by_cell := {}  # Vector3i -> the props joined there
var _far_done := {}  # the cells with nothing left to let go, as they stand
var _near_cell := Vector3i(1 << 30, 0, 0)
var _near_look := 0
var _far_at := Vector3.ZERO  # where you were and how far counts as far, at TownMemory's last step
var _far_m := 0.0
## Props let go and taken back so far (the measure reads them).
var let_go_n := 0
var taken_back_n := 0

## Off (`-- --no-prop-batch`: the bench's before): every prop draws its own.
static var enabled := not "--no-prop-batch" in OS.get_cmdline_user_args()


## The batch for `prop`'s world: a child of the topmost Node3D above it (the street), made the
## first time. Null where it isn't used.
func _enter_tree() -> void:
	add_to_group(&"prop_batches")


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
	var at := Vector3i((prop.global_position / CELL).floor())
	if int(_let_go_in.get(at, 0)) > 0:
		# Its cell can't be built again yet (#2209): it draws itself till the cell's props have theirs back.
		if not _waiting.has(prop):
			_waiting[prop] = at
			prop.tree_exiting.connect(_stop_waiting.bind(prop), CONNECT_ONE_SHOT)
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
	(_by_cell.get_or_add(cell, []) as Array).append(prop)
	_far_done.erase(cell)
	prop.tree_exiting.connect(gone, CONNECT_ONE_SHOT)
	_dirty[cell] = true
	if not _queued:
		_queued = true
		_rebuild.call_deferred()


## The prop's own batches again, and its stretch of its cell's meshes gone (now).
func _stop_waiting(prop: Node3D) -> void:
	_waiting.erase(prop)


func leave(prop: Node3D) -> void:
	if _waiting.erase(prop) and prop.tree_exiting.is_connected(_stop_waiting):
		prop.tree_exiting.disconnect(_stop_waiting)
	var e: Dictionary = _props.get(prop, {})
	if e.is_empty():
		return
	_props.erase(prop)
	if prop.tree_exiting.is_connected(e.gone):
		prop.tree_exiting.disconnect(e.gone)
	var mine: Variant = _by_cell.get(e.cell)
	if mine != null:
		(mine as Array).erase(prop)
		if (mine as Array).is_empty():
			_by_cell.erase(e.cell)
			_far_done.erase(e.cell)
	if e.get("let_go", false):
		# Its own batches first, from its members (#2209): now, if it's staying (touched, moved); at the
		# end of the frame if it's leaving the tree (freed with its world: nothing is made; carried off:
		# it has them by then).
		_thaw(e.cell)
		if prop.is_inside_tree() and not prop.is_queued_for_deletion() and not _exiting(prop):
			prop.call(&"batches_again")
		else:
			prop.call_deferred(&"batches_again")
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


func has(prop: Node3D) -> bool:
	return _props.has(prop) or _waiting.has(prop)


# Whether `prop` is being freed with something above it.
static func _exiting(prop: Node) -> bool:
	var n := prop
	while n != null:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


## A joined kit prop's own hidden batches let go (#2209): its cell holds the same vertices. Only what
## the prop can make again (`batches_again`), and only once its cell is built. Whether it did.
func let_go(prop: Node3D) -> bool:
	var e: Dictionary = _props.get(prop, {})
	if e.is_empty() or e.get("let_go", false) or _dirty.has(e.cell) or not prop.has_method(&"batches_let_go"):
		return false
	var mine := false
	for p: Array in e.parts:
		mine = mine or (int(p[4]) < 0 and is_instance_valid(p[3]))
	if not mine or not prop.call(&"batches_let_go"):
		return false
	for p: Array in e.parts:
		if int(p[4]) < 0 and is_instance_valid(p[3]):
			p[1] = null
			(p[3] as MeshInstance3D).mesh = null
	e.let_go = true
	_let_go_in[e.cell] = int(_let_go_in.get(e.cell, 0)) + 1
	let_go_n += 1
	return true


## Its own batches made again, still hidden (you've come near: touched, it shows them with nothing to make).
func take_back(prop: Node3D) -> void:
	var e: Dictionary = _props.get(prop, {})
	if e.is_empty() or not e.get("let_go", false):
		return
	e.let_go = false
	prop.call(&"batches_again")
	for p: Array in e.parts:
		if p[1] == null and is_instance_valid(p[3]):
			p[1] = (p[3] as MeshInstance3D).mesh
	taken_back_n += 1
	_far_done.erase(e.cell)
	_thaw(e.cell)


# One fewer of the cell's props let go: at none, the props that waited to join it do.
func _thaw(cell: Vector3i) -> void:
	_let_go_in[cell] = int(_let_go_in.get(cell, 1)) - 1
	if int(_let_go_in[cell]) > 0:
		return
	_let_go_in.erase(cell)
	for prop: Variant in _waiting.keys():
		if _waiting[prop] == cell:
			_waiting.erase(prop)
			if is_instance_valid(prop) and (prop as Node3D).is_inside_tree():
				if (prop as Node3D).tree_exiting.is_connected(_stop_waiting):
					(prop as Node3D).tree_exiting.disconnect(_stop_waiting)
				join(prop)


## How far `at` (the world's) is from a cell's box.
static func cell_distance(cell: Vector3i, at: Vector3) -> float:
	var lo := Vector3(cell) * CELL
	return at.clamp(lo, lo + Vector3.ONE * CELL).distance_to(at)


## A step of letting go and taking back (#2209; TownMemory's tick): the nearest cell within `near_m` of
## `at` with props let go takes them back (only if `take`: the dearer half, for a tick with nothing else
## to do); else the cells past `far_m` let their props' own batches go; while `budget` lasts (a unit a
## member made again, a unit a prop let go). A cell with nothing left to
## let go isn't looked at again till a prop joins it or takes its own back, and the cells are looked
## over for one come near every tenth step: a town at rest costs a tick a few lookups.
## Whether there's more to do as things stand.
func far_some(at: Vector3, near_m: float, far_m: float, budget: WorkBudget, take := true) -> bool:
	var more := false
	_far_at = at
	_far_m = far_m
	_near_look -= 1
	if _near_look <= 0 and not _let_go_in.has(_near_cell):
		_near_look = 10
		var best := INF
		for cell: Vector3i in _let_go_in:
			var d := cell_distance(cell, at)
			if d <= near_m and d < best:
				best = d
				_near_cell = cell
		if best == INF and not _waiting.is_empty():
			# No cell to take back for your coming: one a prop waits to join has its props' own back, is
			# built again with it, and lets them go again (`_rebuild`).
			for prop: Variant in _waiting:
				if _let_go_in.has(_waiting[prop]):
					_near_cell = _waiting[prop]
					break
	if _let_go_in.has(_near_cell):
		if not take:
			more = true  # (on a tick with nothing else to do)
		else:
			for prop: Node3D in (_by_cell.get(_near_cell, []) as Array).duplicate():
				if budget.over():
					return true
				if (_props[prop] as Dictionary).get("let_go", false):
					take_back(prop)
					budget.spend(int(prop.call(&"member_count")))
			if _let_go_in.has(_near_cell):
				return true
	# (A prop waiting to join a cell is work left: the cell's turn comes, above.)
	more = more or not _waiting.is_empty()
	if _far_done.size() >= _by_cell.size():
		return more
	for cell: Vector3i in _by_cell:
		if _far_done.has(cell):
			continue
		if _dirty.has(cell):
			more = true  # (built at the end of this frame)
			continue
		if cell_distance(cell, at) <= far_m:
			continue
		for prop: Node3D in _by_cell[cell]:
			if not (_props[prop] as Dictionary).get("let_go", false) and let_go(prop):
				budget.spend()
				if budget.over():
					return true
		_far_done[cell] = true
	return more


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
	var built := _dirty.keys()
	for cell: Vector3i in built:
		_build(cell)
	_dirty.clear()
	# A cell built far from you lets its props' own batches go at once (#2209): in the load the next
	# cell is built in the room that gives back, not on top of it.
	if _far_m > 0.0:
		for cell: Vector3i in built:
			if cell_distance(cell, _far_at) > _far_m:
				for prop: Node3D in _by_cell.get(cell, []):
					let_go(prop)
				_far_done[cell] = true


func _build(cell: Vector3i) -> void:
	var tools := {}  # key -> SurfaceTool
	var ranges := {}
	var counts := {}
	var indexed := {}  # key -> whether every part's mesh is indexed (then its cell's is too)
	for prop: Variant in _props:
		var e: Dictionary = _props[prop]
		if e.cell == cell and is_instance_valid(prop):
			for p: Array in e.parts:
				if p[1] != null:
					indexed[p[0]] = bool(indexed.get(p[0], true)) and (p[1] as ArrayMesh).surface_get_array_index_len(0) > 0
	for prop: Variant in _props:
		var e: Dictionary = _props[prop]
		if e.cell != cell or not is_instance_valid(prop):
			continue
		for p: Array in e.parts:
			if p[1] == null:
				continue  # (let go, #2209: a cell with such a prop isn't built again; kept safe all the same)
			var key: String = p[0]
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
		mi.mesh = (tools[key] as SurfaceTool).commit()
		now[key] = mi
	if now.is_empty():
		_cells.erase(cell)
		_ranges.erase(cell)
	else:
		_cells[cell] = now
		_ranges[cell] = ranges
