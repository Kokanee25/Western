class_name StructureMember
extends StaticBody3D
## One real piece of a building: a sill, post, stud, plate, rafter, board... The M3 structure
## system breaks, burns and drops these individually, so each has a stable ID, a kind, a wood
## and the IDs of the members it rests on (its supports).

## A member can only rest on members of a lower tier. Grounded kinds (tier <= 1) can also rest
## on the ground itself.
const TIERS := {
	&"sill": 0,
	## A railroad tie in its ballast (TrackChunk, the train's track): it rests on the bed, and a
	## blast can splinter it (it's not bedded on a footing as a sill is: Blast._bedded).
	&"tie": 0,
	## An iron rail spiked to the ties: it bends or tears loose whole, never snaps (TrackChunk).
	&"rail": 1,
	&"post": 1,
	&"joist": 1,
	&"stud": 2,
	&"floor_board": 2,
	&"plate": 3,
	&"beam": 3,
	&"header": 3,
	&"ledger": 3,
	&"furniture_frame": 3,
	&"rafter": 4,
	&"cripple": 4,
	&"board": 5,
	&"roof_board": 5,
	&"ridge": 5,
	&"furniture_top": 5,
	&"trim": 6,
	## A railing's balusters (Railing): they stand on the floor or the treads, the rail on them.
	&"baluster": 5,
	&"glass": 6,
	&"door": 6,
	## The timber viaduct's (Trestle, the trestle lab #623): the stone pier a bent stands on, the
	## mud and intermediate sills, the cap, sway and longitudinal braces, girts, stringers, guard
	## timbers. Its links are set from the bents, not searched: these tiers are for anything that
	## asks (a cut piece relinked).
	&"pier": 0,
	&"bent_sill": 1,
	&"cap": 2,
	&"girt": 2,
	&"brace": 2,
	&"stringer": 3,
	&"guard": 5,
}

@export var member_id: StringName
@export var kind: StringName
@export var wood: StringName
@export var size := Vector3.ONE
## The wood it's drawn in, if not its own (art, Sean 2026-10-26, #405: an inside floor drawn in the
## interior wood): its mesh takes that wood's look, while `wood` still decides how it bears,
## breaks, burns and stops a ball. Empty: drawn in `wood`.
@export var look: StringName:
	set(value):
		look = value
		var meshes: Array = get_children().filter(func(c): return c is MeshInstance3D)
		if resting():
			meshes.append(drawn_node())
		for mi in meshes:
			(mi as MeshInstance3D).material_override = WoodMaterials.get_material(drawn_wood(), hash(member_id))

## Emitted when something damages the member (a bullet hole), after its structure is told
## (`_report_damage`): the structure re-checks its loads.
signal damaged

## Its spec building's band (SpecBuilding: the support ladder in bands); -1 when not in one. A var,
## not a meta: a meta on every member was ~0.6 KB a member (#1270).
var band := -1

## Weight resting on this member that isn't a member (goods on a shelf, a man on the porch), N.
@export var extra_load := 0.0
## Weights resting on it at points along it (a train's axles on a rail: the trestle lab, #623):
## Vector2(t along its length from its middle, N) each. Counted with `extra_load`; a lying member
## bends under each where it is (`extra_load` bears at its middle).
var extra_points := PackedVector2Array()

## Its links in the support graph: what it touches, what it rests on, what rests on it. As built, its
## row (an int) in its structure's packed SupportGraph (#2121); once its links change, or in a
## structure that frames its own (a trestle's, a track's, a wall's), lists of its own [touches, rests
## on, holds up, bearings]; null: none. Read by `touches`, `rests_on`, `holds_up`, `bearing_*`;
## changed by `clear_links`, `note_touch`, `rest_on`, `forget_link`, `stop_resting_on`.
var _links: Variant = null
enum {_TOUCH, _REST, _HOLD, _BEAR}
var grounded := false
## Order supports come in: tier, then height (set by Structure.infer_supports).
var stack_key := 0.0
## What's drawn and solid for this member: [MeshInstance3D, CollisionShape3D] pairs. One while it
## stands; when it snaps, one per piece (they move into rubble but stay this member's).
var pieces: Array = _NO_PIECES
## StructuralAnalysis's note of what doesn't change while it stands (axis, where it bears on its
## supports); not saved.
var analysis_cache: Dictionary = _NO_CACHE

# Fire (FireSystem runs it): degrees C, alight or not, how deep the char has gone from each face
# (m), how long it's been alight, and whether it's burnt away to nothing.
## Once the fire has met it, its temperature, water, char and burn time live in the fire's core
## (FireSystem's `_core`: the native FireCore, or FireCoreScript), slot `fire_slot`, where the
## fire's tick works them out (more-cores step 8); these read and write them there.
## (Each keeps its value in its own storage until then: a script var is ~80 B a member, #1270.)
var temperature := 20.0:
	get: return fire_core.temperature(fire_slot) if fire_slot >= 0 else temperature
	set(v):
		if fire_slot >= 0:
			fire_core.set_temperature(fire_slot, v)
		else:
			temperature = v
var burning := false:
	set(v):
		burning = v
		if fire_slot >= 0:
			fire_core.set_flag(fire_slot, FireCoreScript.F_BURNING, v)
var char_depth := 0.0:
	get: return fire_core.char_depth(fire_slot) if fire_slot >= 0 else char_depth
	set(v):
		if fire_slot >= 0:
			fire_core.set_char_depth(fire_slot, v)
		else:
			char_depth = v
var burn_time := 0.0:
	get: return fire_core.burn_time(fire_slot) if fire_slot >= 0 else burn_time
	set(v):
		if fire_slot >= 0:
			fire_core.set_burn_time(fire_slot, v)
		else:
			burn_time = v
var consumed := false:
	set(v):
		consumed = v
		if fire_slot >= 0:
			fire_core.set_flag(fire_slot, FireCoreScript.F_CONSUMED, v)
## Litres of water soaked into it (a bucket thrown on it): while it's wet, heat goes into drying it
## and it gets no hotter than boiling (FireSystem._heat). Dries in the air and the heat.
var wet := 0.0:
	get: return fire_core.wet(fire_slot) if fire_slot >= 0 else wet
	set(v):
		if fire_slot >= 0:
			fire_core.set_wet(fire_slot, v)
		else:
			wet = v
## The fire's core and this member's slot in it (-1: the fire hasn't met it).
var fire_core: Object = null
var fire_slot := -1
## Bullet holes, in member space: {entry: Vector3, exit: Vector3, through: bool, radius: float}.
## Kept for saving (the difference from the authored town) and drawn by member_holes.gdshader.
var holes: Array[Dictionary] = _NO_HOLES
## Broken members are gone from the world (a shattered pane). Saved.
var broken := false:
	set(v):
		broken = v
		if fire_slot >= 0:
			fire_core.set_flag(fire_slot, FireCoreScript.F_BROKEN, v)

const MAX_DRAWN_HOLES := 16
const HOLE_SHADER := preload("res://src/structures/member_holes.gdshader")

## Its voxels (the native plugin's VoxelMember), made the first time it's hit when the plugin is
## here and voxel damage is on (config/voxel_damage.tres): holes are carved out of it, the carved
## mesh and collision built on the plugin's worker threads, and what's left of the section read
## from it. Null until then, and always where there's no plugin (holes are drawn by the shader).
var voxels: Object = null
## From the voxels: Vector2(share of the section left at its weakest place, where that is along
## its length); and the share of its wood still there.
var voxel_section := Vector2(1.0, 0.0):
	get:
		if voxel_section.x < 0.0:
			var depth := maxf(cross_section().x, cross_section().y)
			voxel_section = voxels.section(axis_index(), depth * voxel_damage_tuning().window_of_depth)
		return voxel_section
var solid_share := 1.0
## `voxel_section` when it's been carved since it was last worked out (a charge's nine pellets: worked
## out once, when the structure next asks).
const _SECTION_STALE := Vector2(-1.0, 0.0)

static var voxel_tuning: VoxelDamageTuning
static var _fresh := {}
## Chips lying about, oldest first (untyped: a chip may be freed with its world).
static var _chips: Array = []

## At rest (drawn in its structure's batch, nothing yet happened to it) a member can be its body
## alone (docs/briefs/props-scale.md): its mesh and shape nodes are taken out of the tree and kept
## here, the shape held on the body as a shape owner, so a kit prop of a hundred members is a
## hundred nodes, not three hundred. Anything that touches it (`realise`) puts them back as built.
## [its mesh node, its shape node, the shape owner]; null when not.
var _rest_nodes: Variant = null
## At rest with plain nodes, not even them (#1262: a MeshInstance3D and a CollisionShape3D kept aside were
## 4.4 KB a member on the hotel): what they were, [mesh, material, transform, metas ([name, value,
## ...]), and what's nearly always the same, one array shared by all alike (`_alike`, #2121): mesh's
## name, visible, cast_shadow, layers, shape's name; the shape owner], made into nodes again only when
## something asks for them (`drawn_node`, `realise`, `take_parts`). Its batch reads it as data
## (`drawn_mesh`, `drawn_meta`, ...). Untyped: null when not.
var _rest_data = null
enum {_R_MESH, _R_MATERIAL, _R_PLACE, _R_METAS, _R_ALIKE, _R_OWNER}
static var _alike := {}
static var _NO_METAS: Array = _read_only([])
## Whether resting members' nodes are freed (the switch for a before/after, tests).
static var free_at_rest := not "--keep-rest-nodes" in OS.get_cmdline_user_args()
const _PLAIN_METAS: Array[StringName] = [&"board", &"board_ground", &"strips_rng"]

## Shared empties, read-only, for what most members never fill (an empty container is ~0.1-0.15 KB a
## member, #1270): whatever fills one gives the member its own first (`holes`, `pieces` below;
## `analysis_cache` is only ever replaced whole).
static var _NO_PIECES: Array = _read_only([])
static var _NO_CACHE: Dictionary = _read_only({})
static var _NO_HOLES: Array[Dictionary] = _no_holes()


static func _read_only(c: Variant) -> Variant:
	c.make_read_only()
	return c


static func _no_holes() -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	a.make_read_only()
	return a


## Its analysis's note forgotten (moved, relinked: StructuralAnalysis.geometry_of works it out again).
func forget_analysis() -> void:
	analysis_cache = _NO_CACHE


## Its holes, its own to add to.
func _own_holes() -> void:
	if holes.is_read_only():
		holes = []


## Its pieces, its own to add to.
func own_pieces() -> void:
	if pieces.is_read_only():
		pieces = []


# --- Its links in the support graph (`_links`) --------------------------------------------------
# The lists handed out are to read, never to change: a row's is made for the asking, one of its own is the
# live one.

static var _NO_IDS: Array[StringName] = _no_ids()


static func _no_ids() -> Array[StringName]:
	var a: Array[StringName] = []
	a.make_read_only()
	return a


func _graph() -> SupportGraph:
	return (get_parent() as Structure).support_graph


## Every member it touches, above or below (for what falls together, and rafter pairs).
func touches() -> Array[StringName]:
	if _links is Array:
		return _links[_TOUCH]
	if _links == null:
		return _NO_IDS
	var g := _graph()
	return g.names(g.touch, g.touch_at, _links)


## What it rests on (its supports), in the order the graph found them.
func rests_on() -> Array[StringName]:
	if _links is Array:
		return _links[_REST]
	if _links == null:
		return _NO_IDS
	var g := _graph()
	return g.names(g.rest, g.rest_at, _links)


## The members resting on it (the other way up), for what a change to it reaches:
## StructuralAnalysis.begin_update.
func holds_up() -> Array[StringName]:
	if _links is Array:
		return _links[_HOLD]
	if _links == null:
		return _NO_IDS
	var g := _graph()
	return g.names(g.hold, g.hold_at, _links)


## Where it bears on its `k`th support (structure space), for how the load comes down.
func bearing_point(k: int) -> Vector3:
	if _links is Array:
		return (_links[_BEAR] as PackedVector3Array)[k * 3]
	return bearing_box(k).get_center()


## The contact region with its `k`th support (structure space): a member lying along another bears
## on the whole length of it. A size under nothing (`size.x < 0`): only the point is known.
func bearing_box(k: int) -> AABB:
	if _links is Array:
		var b: PackedVector3Array = _links[_BEAR]
		return AABB(b[k * 3 + 1], b[k * 3 + 2])
	var g := _graph()
	var at := (g.rest_at[_links] + k) * 2
	return AABB(g.boxes[at], g.boxes[at + 1])


## Where it bears on each of its supports, in their order.
func bearing_points() -> PackedVector3Array:
	var out := PackedVector3Array()
	if _links == null:
		return out
	if _links is Array:
		var b: PackedVector3Array = _links[_BEAR]
		out.resize(b.size() / 3)
		for k in out.size():
			out[k] = b[k * 3]
		return out
	var g := _graph()
	var from := g.rest_at[_links]
	out.resize(g.rest_at[_links + 1] - from)
	for k in out.size():
		out[k] = AABB(g.boxes[(from + k) * 2], g.boxes[(from + k) * 2 + 1]).get_center()
	return out


## None at all (the graph's about to be worked out again).
func clear_links() -> void:
	_links = null


## Its links in lists of its own, to change.
func _own_links() -> Array:
	if not _links is Array:
		var bear := PackedVector3Array()
		var points := bearing_points()
		for k in points.size():
			var box := bearing_box(k)
			bear.append_array([points[k], box.position, box.size])
		_links = [touches().duplicate(), rests_on().duplicate(), holds_up().duplicate(), bear]
	return _links


func note_touch(id: StringName) -> void:
	(_own_links()[_TOUCH] as Array[StringName]).append(id)


const POINT_ONLY := AABB(Vector3.ZERO, Vector3(-1.0, -1.0, -1.0))


## It rests on `other`, bearing at `point` (over `box`, where that's known), and `other` holds it up.
## (Not that they touch: `note_touch`, each way.)
func rest_on(other: StructureMember, point: Vector3, box := POINT_ONLY) -> void:
	var own := _own_links()
	(own[_REST] as Array[StringName]).append(other.member_id)
	var bear: PackedVector3Array = own[_BEAR]
	bear.append_array([point, box.position, box.size])
	own[_BEAR] = bear
	(other._own_links()[_HOLD] as Array[StringName]).append(member_id)


## It no longer rests on `id`. (`id`'s own list: `no_longer_holds`.)
func stop_resting_on(id: StringName) -> void:
	var k := rests_on().find(id)
	if k < 0:
		return
	var own := _own_links()
	(own[_REST] as Array[StringName]).remove_at(k)
	var bear: PackedVector3Array = own[_BEAR]
	for i in 3:
		bear.remove_at(k * 3)
	own[_BEAR] = bear


func no_longer_holds(id: StringName) -> void:
	if holds_up().has(id):
		(_own_links()[_HOLD] as Array[StringName]).erase(id)


## `id` is gone from what it touches and rests on.
func forget_link(id: StringName) -> void:
	if touches().has(id):
		(_own_links()[_TOUCH] as Array[StringName]).erase(id)
	stop_resting_on(id)


## Something damaged it: its structure told first (it unbatches it and re-checks its loads: a direct
## call, as two bound connections a member were ~1.2 KB, #1270), then whatever listens to `damaged`.
func _report_damage() -> void:
	var s := get_parent() as Structure
	if s != null:
		s.member_damaged(self)
	damaged.emit()


## The wood its mesh is drawn in: its `look`, else its own.
func drawn_wood() -> StringName:
	return look if look != &"" else wood


## Its mesh node, in the tree or kept aside at rest (what its structure batches).
func drawn_node() -> MeshInstance3D:
	if _rest_data != null:
		_unpack()
	return _rest_nodes[0] if _rest_nodes != null else get_child(0) as MeshInstance3D


func resting() -> bool:
	return _rest_nodes != null or _rest_data != null


## At rest with its nodes freed (`_rest_data`).
func at_rest_as_row() -> bool:
	return _rest_data != null


## The nodes it keeps out of the tree at rest: its mesh and shape when they're kept aside, none when
## they were freed and kept as data (`rest(true)`, #1262). The soak's orphan rule counts these (#924).
func held_nodes() -> int:
	return 2 if _rest_nodes != null else 0


## What its mesh node draws and how it's placed, read without making the node at rest (its batch).
func drawn_mesh() -> Mesh:
	if _rest_data != null:
		var kept: Variant = _rest_data[_R_MESH]
		return (kept as MeshRecipe).mesh() if kept is MeshRecipe else kept
	var mi := drawn_node()
	return mi.mesh if mi else null


## What its mesh is made from, if it's a shared board's or shared strips' (MeshRecipe, #2209): read
## without making the mesh a resting member in an instanced batch has let go. Null for any other mesh.
func drawn_recipe() -> MeshRecipe:
	if _rest_data != null:
		var kept: Variant = _rest_data[_R_MESH]
		return kept if kept is MeshRecipe else MeshRecipe.of(kept)
	var mi := drawn_node()
	return MeshRecipe.of(mi.mesh) if mi else null


func drawn_material() -> Material:
	if _rest_data != null:
		return _rest_data[_R_MATERIAL]
	var mi := drawn_node()
	return mi.material_override if mi else null


func drawn_transform() -> Transform3D:
	if _rest_data != null:
		return _rest_data[_R_PLACE]
	var mi := drawn_node()
	return mi.transform if mi else Transform3D()


func drawn_meta(name: StringName, default: Variant = null) -> Variant:
	if _rest_data != null:
		var metas: Array = _rest_data[_R_METAS]
		for i in range(0, metas.size(), 2):
			if metas[i] == name:
				return metas[i + 1]
		return default
	var mi := drawn_node()
	return mi.get_meta(name, default) if mi else default


## Take its mesh and shape nodes out of the tree (the structure has it in a batch): the body keeps
## the shape. Only as built: child 0 its mesh, child 1 its shape. `free_nodes` (and plain nodes, as built
## and the member's only piece): the nodes freed, what they were kept as data (`_rest_data`).
## `by_recipe` (it's drawn as instances of a unit board: Structure's `_batch_inst`): a shared board's
## mesh isn't kept either, only what it's made from (MeshRecipe, #2209).
func rest(free_nodes := false, by_recipe := false) -> void:
	if resting() or get_child_count() < 2:
		return
	var mi := get_child(0) as MeshInstance3D
	var cs := get_child(1) as CollisionShape3D
	if mi == null or cs == null or cs.shape == null:
		return
	remove_child(mi)
	remove_child(cs)
	var owner_id := create_shape_owner(self)
	shape_owner_add_shape(owner_id, cs.shape)
	shape_owner_set_transform(owner_id, cs.transform)
	shape_owner_set_disabled(owner_id, cs.disabled)
	if free_nodes and free_at_rest and _plain(mi, cs):
		var metas := _NO_METAS
		var names := mi.get_meta_list()
		if not names.is_empty():
			metas = []
			metas.resize(names.size() * 2)
			for i in names.size():
				metas[i * 2] = names[i]
				metas[i * 2 + 1] = mi.get_meta(names[i])
		var alike := [_given_name(mi), mi.visible, mi.cast_shadow, mi.layers, _given_name(cs)]
		var recipe: MeshRecipe = MeshRecipe.of(mi.mesh) if by_recipe else null
		_rest_data = [recipe if recipe != null else mi.mesh, mi.material_override, mi.transform, metas,
				_alike.get_or_add(alike, alike), owner_id]
		pieces = _NO_PIECES
		mi.free()
		cs.free()
		return
	_rest_nodes = [mi, cs, owner_id]


## Nodes it can make again from data alone: as built, nothing on them but their mesh, material, place
## and the boards' metas, and the member's only piece.
func _plain(mi: MeshInstance3D, cs: CollisionShape3D) -> bool:
	if pieces.size() != 1 or (pieces[0] as Array).size() != 2 or pieces[0][0] != mi or pieces[0][1] != cs:
		return false
	if mi.get_child_count() > 0 or cs.get_child_count() > 0 or mi.material_overlay != null or mi.skeleton != NodePath("") \
			or mi.transparency != 0.0 or mi.extra_cull_margin != 0.0 or mi.visibility_range_end != 0.0 \
			or mi.gi_mode != GeometryInstance3D.GI_MODE_STATIC or not cs.get_meta_list().is_empty() \
			or _wired(mi) or _wired(cs):
		return false
	if mi.mesh:
		for i in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(i) != null:
				return false
	for k: StringName in mi.get_meta_list():
		if not k in _PLAIN_METAS:
			return false
	return true


## A node's name if it was given one: &"" for the engine's own ("@MeshInstance3D@123", a different one
## every node, #2121), which the node made again gets anew.
static func _given_name(n: Node) -> StringName:
	return &"" if String(n.name).begins_with("@") else n.name


## Something else (a node) has a signal of its own connected to `n`: it'd hold the freed node (its
## own mesh's and material's `changed` are the engine's).
static func _wired(n: Node) -> bool:
	for c: Dictionary in n.get_incoming_connections():
		if (c.signal as Signal).get_object() is Node:
			return true
	return false


## Drawn on its own from now: its mesh node's mesh its own, not its shape's (PropKit.own_board, #1246).
## At rest by a recipe (#2209) the shape's mesh isn't made first only to be put aside: own_board reads
## the shape from a stand-in.
func own_mesh() -> void:
	if _rest_data != null:
		_unpack(true)
	PropKit.own_board(drawn_node())


## Its nodes made again from what they were (still aside: at rest), the member's piece again.
## `to_own`: for `own_mesh` alone (a shared board's mesh may be the recipe's stand-in).
func _unpack(to_own := false) -> void:
	var d: Array = _rest_data
	_rest_data = null
	var mi := MeshInstance3D.new()
	var alike: Array = d[_R_ALIKE]
	if alike[0] != &"":
		mi.name = alike[0]
	var kept: Variant = d[_R_MESH]
	if kept is MeshRecipe:
		mi.mesh = (kept as MeshRecipe).shape_only() if to_own else (kept as MeshRecipe).mesh()
	else:
		mi.mesh = kept
	mi.material_override = d[_R_MATERIAL]
	mi.transform = d[_R_PLACE]
	mi.visible = alike[1]
	mi.cast_shadow = alike[2]
	mi.layers = alike[3]
	var metas: Array = d[_R_METAS]
	for i in range(0, metas.size(), 2):
		mi.set_meta(metas[i], metas[i + 1])
	var cs := CollisionShape3D.new()
	if alike[4] != &"":
		cs.name = alike[4]
	var owner_id: int = d[_R_OWNER]
	cs.shape = shape_owner_get_shape(owner_id, 0)
	cs.transform = shape_owner_get_transform(owner_id)
	cs.disabled = is_shape_owner_disabled(owner_id)
	_rest_nodes = [mi, cs, owner_id]
	pieces = [[mi, cs]]


## Its mesh and shape nodes back in the tree, where they were (child 0 and 1), before anything
## reads or changes them.
func realise() -> void:
	if _rest_data != null:
		_unpack()
	if _rest_nodes == null:
		return
	var mi: MeshInstance3D = _rest_nodes[0]
	var cs: CollisionShape3D = _rest_nodes[1]
	remove_shape_owner(_rest_nodes[2])
	_rest_nodes = null
	add_child(mi)
	move_child(mi, 0)
	add_child(cs)
	move_child(cs, 1)


## Its mesh and shape nodes out of the tree, for a body of its own (it's going loose,
## Structure._drop), in the order they hang under it (its mesh, its shape, then any others), each
## with its transform as it is under the member. At rest, the pair kept aside as they are: put back
## under the member only to be moved again was a kit prop's going loose twice over (#538).
func take_parts() -> Array[Node3D]:
	if _rest_data != null:
		_unpack()
	var out: Array[Node3D] = []
	if _rest_nodes != null:
		out.append(_rest_nodes[0])
		out.append(_rest_nodes[1])
		remove_shape_owner(_rest_nodes[2])
		_rest_nodes = null
	for c in get_children():
		if c is MeshInstance3D or c is CollisionShape3D:
			out.append(c as Node3D)
	for c in out:
		if c.get_parent() == self:
			remove_child(c)
	return out


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if fire_slot >= 0:
		fire_core.release(fire_slot)  # nothing heats it now, nothing it heats
	if _rest_nodes != null:
		(_rest_nodes[0] as Node).free()
		(_rest_nodes[1] as Node).free()


static func tier_of(member_kind: StringName) -> int:
	return TIERS.get(member_kind, 5)


# --- Geometry for the structural checks (structure space) --------------------------------------

func axis_index() -> int:
	var a := 0
	for i in 3:
		if size[i] > size[a]:
			a = i
	return a


## `axis_index` for a size with no member (a resting row's: LoadRecord.take_row, MemberRows.axis_of).
## The same rule, kept beside it; tests/test_town_memory.gd holds a row's record to its member's.
static func axis_index_of(sz: Vector3) -> int:
	var a := 0
	for i in 3:
		if sz[i] > sz[a]:
			a = i
	return a


## Unit vector along the member's length.
func axis() -> Vector3:
	return transform.basis[axis_index()].normalized()


func length() -> float:
	return size[axis_index()]


## Stands up (post, stud, upright board) rather than lies (beam, joist, rafter).
func is_upright() -> bool:
	return absf(axis().y) > 0.7


## Vector2(breadth, depth) of the cross-section, depth being the side nearest vertical (what
## resists bending under gravity).
func cross_section() -> Vector2:
	return cross_section_of(transform.basis, size, char_depth)


## `cross_section` of a member of this basis and size, charred `charred` deep (a resting row's too).
static func cross_section_of(basis: Basis, sz: Vector3, charred: float) -> Vector2:
	var ai := axis_index_of(sz)
	var others: Array[int] = []
	for i in 3:
		if i != ai:
			others.append(i)
	var d0 := absf(basis[others[0]].normalized().y)
	var d1 := absf(basis[others[1]].normalized().y)
	var deep := others[0] if d0 >= d1 else others[1]
	var broad := others[1] if deep == others[0] else others[0]
	# Char has no strength: what's left is the sound wood inside it.
	var burnt := charred * 2.0
	return Vector2(maxf(sz[broad] - burnt, 0.001), maxf(sz[deep] - burnt, 0.001))


## Thinnest side of the sound wood left (m).
func thickness() -> float:
	var t := INF
	for i in 3:
		t = minf(t, size[i] - char_depth * 2.0)
	return maxf(t, 0.0)


func volume() -> float:
	return size.x * size.y * size.z


func weight(tuning: TimberTuning) -> float:
	if consumed:
		return 0.0
	return weight_of(size, wood, char_depth, solid_share, tuning)


## The weight (N) of a member of this size and wood, charred `charred` deep, `share` of it still there
## (a resting row's too: nothing charred, all of it there).
static func weight_of(sz: Vector3, of_wood: StringName, charred: float, share: float, tuning: TimberTuning) -> float:
	var c := charred * 2.0
	var sound := maxf(sz.x - c, 0.0) * maxf(sz.y - c, 0.0) * maxf(sz.z - c, 0.0) * share
	# Char weighs about a fifth of the wood it was.
	return (sound + (sz.x * sz.y * sz.z - sound) * 0.2) * density_of(of_wood, tuning) * 9.81


## kg/m³: masonry's from materials.json (MasonryMaterials), the rest TimberTuning's.
func density(tuning: TimberTuning) -> float:
	return density_of(wood, tuning)


static func density_of(of_wood: StringName, tuning: TimberTuning) -> float:
	if of_wood != MasonryMaterials.OLD_STONE and MasonryMaterials.is_masonry(of_wood):
		return MasonryMaterials.density(of_wood)
	return float(tuning.wood(of_wood).density)


## Stone, brick or adobe (MasonryMaterials.is_masonry): never burns, carves as stone, rings and
## throws stone dust. The one test the game asks.
func is_masonry() -> bool:
	return MasonryMaterials.is_masonry(wood)


## Where it is in the world now (it may be lying in the street as rubble).
func world_aabb() -> AABB:
	if _rest_data != null and is_inside_tree():
		var kept: Variant = _rest_data[_R_MESH]
		var mesh_box: AABB = (kept as MeshRecipe).aabb if kept is MeshRecipe else ((kept as Mesh).get_aabb() if kept != null else AABB())
		return global_transform * (_rest_data[_R_PLACE] as Transform3D) * mesh_box
	if _rest_nodes != null and is_inside_tree():
		var kept: MeshInstance3D = _rest_nodes[0]
		return global_transform * kept.transform * kept.get_aabb()
	var box := AABB()
	var first := true
	for p: Array in pieces:
		# A piece that's burnt away is a freed object: check before casting (casting a freed
		# object is a script error, and fires asked this of every burning member, every tick).
		if not is_instance_valid(p[0]):
			continue
		var mi := p[0] as MeshInstance3D
		if mi == null:
			continue
		var xf: Transform3D
		if mi.is_inside_tree():
			xf = mi.global_transform
		else:
			# Lying in its cell (RubbleRest keeps its mesh aside): where its body is.
			var rb: Variant = mi.get_meta(&"rest_body", null)
			if not is_instance_valid(rb) or not (rb as Node3D).is_inside_tree():
				continue
			xf = (rb as Node3D).global_transform * mi.transform
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first and is_inside_tree():
		box = get_parent_node_3d().global_transform * structure_aabb() if get_parent_node_3d() else AABB(global_position, Vector3.ZERO)
	return box


## Share of the section still there after bullet holes (1 = sound). Voxelised: the weakest
## place's solid share, what's gone counting `hole_weakening` times over as drawn holes do (the
## stress gathers round a notch).
func section_left(tuning: TimberTuning) -> float:
	if voxels != null:
		return clampf(1.0 - (1.0 - voxel_section.x) * tuning.hole_weakening, 0.02, 1.0)
	var ai := axis_index()
	var lost := 0.0
	for h in holes:
		var e: Vector3 = h.entry
		var x: Vector3 = h.exit
		var through := x - e
		# The hole's width comes out of the side it didn't go through. A blind hole went in
		# through the thin side.
		var others: Array[int] = []
		for i in 3:
			if i != ai:
				others.append(i)
		var across := others[0] if size[others[0]] <= size[others[1]] else others[1]
		if through.length() > 1e-5:
			across = others[0] if absf(through[others[0]]) >= absf(through[others[1]]) else others[1]
		var side := -1
		for i in 3:
			if i != ai and i != across:
				side = i
		var fraction: float = float(h.radius) * 2.0 * tuning.hole_weakening / maxf(size[side], 0.001)
		lost += fraction * (1.0 if h.through else 0.5)
	return clampf(1.0 - lost, 0.02, 1.0)


## Where along the member (t from its middle) it's weakest: its worst hole, else `default`.
func weakest_t(default := 0.0) -> float:
	if voxels != null:
		return voxel_section.y if voxel_section.x < 1.0 else default
	if holes.is_empty():
		return default
	var ai := axis_index()
	return float((holes[holes.size() - 1].entry as Vector3)[ai])


## Bounds in the owning structure's space.
func structure_aabb() -> AABB:
	return transform * AABB(-size * 0.5, size)


## How far a straight line entering this member at `entry` (world) along `direction` travels
## inside it before coming out the other side.
func exit_distance(entry: Vector3, direction: Vector3) -> float:
	var inv := global_transform.affine_inverse()
	var p := inv * entry
	var d := (inv.basis * direction).normalized()
	var h := size * 0.5
	var t_exit := INF
	for a in 3:
		if absf(d[a]) > 1e-6:
			var bound := h[a] if d[a] > 0.0 else -h[a]
			t_exit = minf(t_exit, (bound - p[a]) / d[a])
	return maxf(t_exit, 0.0)


## Record a bullet hole. `exit` is where it came out (world), or null if it stopped inside.
## Voxelised, it's carved: a channel of `radius` (a blind one is a pit at `entry`).
func add_hole(entry: Vector3, exit: Variant, radius: float) -> void:
	realise()
	if _use_voxels():
		var to: Vector3 = exit if exit != null else entry
		carve_hit(entry, to, exit != null, (to - entry).normalized(), radius, 0.0, 0.0)
		return
	var inv := global_transform.affine_inverse()
	var local_entry := inv * entry
	var through := exit != null
	var local_exit: Vector3 = inv * (exit as Vector3) if through else local_entry
	_own_holes()
	holes.append({"entry": local_entry, "exit": local_exit, "through": through, "radius": radius})
	_draw_holes()
	_report_damage()


func _draw_holes() -> void:
	if voxels != null:
		return  # carved for real
	realise()
	var mi := get_child(0) as MeshInstance3D
	if mi == null:
		return
	var mat := mi.material_override as ShaderMaterial
	if mat == null:
		return  # only timber on the texel grid gets drawn holes (not glass)
	if not PixelArt.is_hole_shader(mat.shader):
		if not PixelArt.is_grid_shader(mat.shader):
			return
		mat = PixelArt.hole_material(mat)
		mi.material_override = mat
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var first := maxi(0, holes.size() - MAX_DRAWN_HOLES)
	for i in range(first, holes.size()):
		var h: Dictionary = holes[i]
		var e: Vector3 = h.entry
		var x: Vector3 = h.exit
		a.append(Vector4(e.x, e.y, e.z, h.radius))
		b.append(Vector4(x.x, x.y, x.z, 1.0 if h.through else 0.0))
	while a.size() < MAX_DRAWN_HOLES:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
	mat.set_shader_parameter(&"hole_count", mini(holes.size(), MAX_DRAWN_HOLES))
	mat.set_shader_parameter(&"hole_a", a)
	mat.set_shader_parameter(&"hole_b", b)


## Glass: the pane breaks into shards that fall (and stay), with the sound of it. The member is
## then broken: no longer drawn or solid. `spare`: bodies the shards don't cut (a man whose own gun
## hand broke it, #607: they go on with his arm, away from him).
func shatter(at: Vector3, direction: Vector3, seed := 0, spare: Array[RID] = []) -> void:
	if broken:
		return
	realise()
	broken = true
	if get_parent() is Structure:
		(get_parent() as Structure).mark_dirty(member_id)
	if not get_parent() is Structure or (get_parent() as Structure).first_this_tick(&"glass"):
		Events.noise.emit(at, 40.0, &"glass", null)  # (once a tick a building, as its timber, #538)
	var mi := get_child(0) as MeshInstance3D
	var cs := get_child(1) as CollisionShape3D
	if mi:
		mi.visible = false
	if cs:
		cs.set_deferred(&"disabled", true)
		Sight.changed(self, true)  # gone from sight with its shape, at the frame's end
	var host := get_parent().get_parent() if get_parent() and get_parent().get_parent() else get_parent()
	# The shards themselves are made as the tick has room (SpawnQueue: a blast's dozens of panes
	# were ~0.1 s of its frame); a ball's one pane, at once.
	SpawnQueue.run(self, _make_shards.bind(at, direction, seed, host), shard_count(), SpawnQueue.LATER)
	# The shards cut whoever's close.
	var excl: Array[RID] = [get_rid()]
	excl.append_array(spare)
	GlassCuts.spray(host as Node3D if host is Node3D else null, at, direction, size.x * size.y, hash(member_id) + seed, excl)
	# (As many panes a tick a building as can sound at once: the rest weren't heard anyway, #538.)
	var sounds := not get_parent() is Structure or (get_parent() as Structure).under_this_tick(&"glass", GameAudio.t().breaking_limit)
	if sounds and GameAudio.enabled():
		GameAudio.play(host, &"glass", at, {"unit_size": 6.0, "limit": GameAudio.t().breaking_limit})
	elif sounds:
		var snd := AudioStreamPlayer3D.new()
		snd.stream = SynthSounds.get_sound(&"glass")
		snd.unit_size = 6.0
		host.add_child(snd)
		snd.global_position = at
		snd.play()
		snd.finished.connect(snd.queue_free)
	Events.member_broken.emit(member_id)


## How many shards a pane breaks into.
func shard_count() -> int:
	return clampi(int(size.x * size.y * 30.0), 8, 26)


## The shards of a shattered pane, falling from where it stood (its own seeded dice: the same
## pane breaks the same way whenever they're made).
func _make_shards(at: Vector3, direction: Vector3, seed: int, host: Node) -> void:
	if not is_inside_tree() or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(member_id) + seed
	var local_hit := global_transform.affine_inverse() * at
	for i in shard_count():
		var shard := RigidBody3D.new()
		shard.name = "GlassShard"
		shard.mass = 0.04
		shard.add_to_group(&"glass_shards")
		shard.collision_layer = Layers.DEBRIS
		shard.collision_mask = Layers.DEBRIS_MASK
		var w := rng.randf_range(0.03, 0.12)
		var h := rng.randf_range(0.03, 0.14)
		var t := maxf(size.z, 0.004)
		var cshape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(w, h, t)
		cshape.shape = box
		shard.add_child(cshape)
		var smi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(w, h, t)
		smi.mesh = mesh
		smi.material_override = WoodMaterials.glass()
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.add_child(smi)
		host.add_child(shard)
		RubbleRest.watch(shard)
		var local := Vector3(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.5, 0.5) * size.y, 0.0)
		shard.global_transform = Transform3D(global_transform.basis.rotated(global_transform.basis.z, rng.randf() * TAU), global_transform * local)
		# Pieces near the hit fly with the bullet; the rest mostly drop.
		var near := 1.0 - clampf(local.distance_to(Vector3(local_hit.x, local_hit.y, 0.0)) / maxf(size.x, 0.1), 0.0, 1.0)
		shard.linear_velocity = direction * rng.randf_range(0.5, 3.0) * near + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.4, 0.4))
		shard.angular_velocity = Vector3(rng.randf_range(-8, 8), rng.randf_range(-8, 8), rng.randf_range(-8, 8))


func to_dict() -> Dictionary:
	return {
		"broken": broken,
		"holes": holes.map(func(h: Dictionary) -> Dictionary: return {
				"entry": [h.entry.x, h.entry.y, h.entry.z], "exit": [h.exit.x, h.exit.y, h.exit.z],
				"through": h.through, "radius": h.radius, "spall": h.get("spall", 0.0)}),
		"id": String(member_id),
		"char": char_depth,
		"burning": burning,
		"consumed": consumed,
		"kind": String(kind),
		"wood": String(wood),
		"size": [size.x, size.y, size.z],
		"supported_by": rests_on().map(func(s: StringName) -> String: return String(s)),
	}


# --- Voxel damage (docs/DESTRUCTION_BRIEF.md step 2) -------------------------------------------

static func voxel_damage_tuning() -> VoxelDamageTuning:
	if voxel_tuning == null:
		voxel_tuning = load("res://config/voxel_damage.tres")
	return voxel_tuning


## The plugin's here and voxel damage is on.
static func voxels_available() -> bool:
	return voxel_damage_tuning().enabled and ClassDB.class_exists(&"VoxelMember")


## Carved rather than drawn: anything but glass and iron (a ball flattens on it), still standing where it was built (a broken
## member's pieces have gone their own way).
func _use_voxels() -> bool:
	if voxels != null:
		return not broken
	return kind != &"glass" and wood != &"iron" and not broken and voxels_available()


func _make_voxels() -> bool:
	if voxels != null:
		return true
	if not _use_voxels():
		return false
	var t := voxel_damage_tuning()
	voxels = ClassDB.instantiate(&"VoxelMember")
	voxels.setup(size, t.cells_per_metre, t.max_voxels, is_masonry())
	return true


## The stretches of solid a line meets going through it from `from` (world) along `direction`:
## [enter, exit, ...] distances from `from`. Not voxelised, the box: [0, its exit].
func solid_runs(from: Vector3, direction: Vector3) -> PackedFloat32Array:
	var through := exit_distance(from, direction)
	if voxels == null:
		return PackedFloat32Array([0.0, through])
	var inv := global_transform.affine_inverse()
	return voxels.runs(inv * from, (inv.basis * direction).normalized(), through + 0.01)


## A projectile's hit (world): it went in at `entry` and came out (`through`) or stopped at `to`,
## `radius` its own, `joules` what it spent in the wood, `blast` the muzzle blast it brought.
## Voxelised: the channel, and the spall that energy tears out round it, carved now (in the order
## hits come, so a charge's pellets meet each other's holes); the mesh and collision follow from
## the worker threads; chips thrown. Not: a drawn hole, as before.
func carve_hit(entry: Vector3, to: Vector3, through: bool, direction: Vector3, radius: float, joules: float, blast: float) -> void:
	realise()
	if not _make_voxels():
		add_hole(entry, to if through else null, radius)
		return
	var t := voxel_damage_tuning()
	var inv := global_transform.affine_inverse()
	var local_entry := inv * entry
	var local_to := inv * to
	var spall := (joules * t.spall_share + blast * t.blast_share) / t.spall_cost(wood) * 1e-6
	var seed := _carve_local(local_entry, local_to, through, radius, spall)
	if seed != 0:
		_throw_chips(direction, seed)
	_report_damage()


## The carving itself, in the member's own space: the hole on its record, the channel and its spall
## out of the voxels with the seed its place in the record gives (so a save's holes, carved again
## in their order, leave the same wood). Returns the seed if anything came out, else 0.
func _carve_local(local_entry: Vector3, local_to: Vector3, through: bool, radius: float, spall: float) -> int:
	var t := voxel_damage_tuning()
	var seed := hash(member_id) + holes.size() * 7919
	_own_holes()
	holes.append({"entry": local_entry, "exit": local_to, "through": through, "radius": radius, "spall": spall})
	var removed: int = voxels.carve(local_entry, local_to, radius * t.channel_scale, spall, seed, t.ragged, t.flare,
			-1 if is_masonry() else axis_index(), t.grain_split, t.island_max, t.chips_per_hit)
	if removed <= 0:
		return 0
	voxel_section = _SECTION_STALE
	solid_share = float(voxels.solid()) / maxf(float(voxels.total()), 1.0)
	voxels.start_mesh()
	VoxelWorks.watch(self)
	return seed if seed != 0 else 1


## A save's holes (`to_dict`'s) made again in the member as authored: carved in their order where
## it's voxelised, drawn where it isn't. No chips.
func restore_holes(list: Array) -> void:
	if list.is_empty() or not holes.is_empty():
		return
	realise()
	var carved := _use_voxels() and _make_voxels()
	for h: Dictionary in list:
		var e: Array = h.entry
		var x: Array = h.exit
		var entry := Vector3(e[0], e[1], e[2])
		var exit := Vector3(x[0], x[1], x[2])
		if carved:
			_carve_local(entry, exit, bool(h.through), float(h.radius), float(h.get("spall", 0.0)))
		else:
			_own_holes()
			holes.append({"entry": entry, "exit": exit, "through": bool(h.through), "radius": float(h.radius)})
	if not carved:
		_draw_holes()
	_report_damage()


## The worker's mesh: drawn and solid as carved. The outside is the member's own mesh as built, in its
## own material and texture, with what's carved cut out of it (CarvedSkin, #2020: the carver's box in
## WoodMaterials' wood was a different plank); the carved faces are raw wood, drawn in the board's frame.
func apply_voxel_mesh(m: Array) -> void:
	realise()
	if m.size() < 3 or has_meta(&"snapped") or consumed or pieces.is_empty() or not is_instance_valid(pieces[0][0]):
		return
	var mi := pieces[0][0] as MeshInstance3D
	# What it was built as, kept on its node from the first carve: [mesh, its place in the member].
	if not mi.has_meta(&"carve_src"):
		PropKit.own_board(mi)  # (a shared board's own mesh first, #1246)
		mi.set_meta(&"carve_src", [mi.mesh, mi.transform])
	var src: Array = mi.get_meta(&"carve_src")
	var skin: ArrayMesh = null
	if not (m[0] as Array).is_empty() or not (m[1] as Array).is_empty():
		skin = CarvedSkin.cut(src[0], src[1], m[0], m[1], size, voxels)
	if skin != null:
		mi.mesh = skin
		mi.transform = src[1]
		# Its dress layers (baize glued on, KitProp #805) holed with it: a piece over carved wood goes.
		for c in mi.get_children():
			if c is MeshInstance3D and String(c.name).begins_with("Dress") and (c as MeshInstance3D).mesh != null:
				var d := c as MeshInstance3D
				if not d.has_meta(&"carve_src"):
					d.set_meta(&"carve_src", [d.mesh, d.transform])
				var ds: Array = d.get_meta(&"carve_src")
				var cut_dress := CarvedSkin.cut(ds[0], src[1] * (ds[1] as Transform3D), m[0], m[1], size, voxels, true)
				if cut_dress != null:
					d.mesh = cut_dress
	else:
		# (No mesh of its own it can cut: the carver's box, in its wood, as before #2020.)
		var frame := mi.transform
		mi.transform = Transform3D()
		if mi.mesh and mi.mesh.has_meta(&"board_frame"):
			mi.material_override = WoodMaterials.get_material(drawn_wood(), hash(member_id))
			for c in mi.get_children():  # (its dress layers stay where they were: KitProp, #805)
				if c is Node3D and String(c.name).begins_with("Dress"):
					(c as Node3D).transform = frame * (c as Node3D).transform
		mi.mesh = MemberMesh.made(m[0]) if not (m[0] as Array).is_empty() else ArrayMesh.new()
	var inner := mi.get_node_or_null(^"Carved") as MeshInstance3D
	if inner == null:
		inner = MeshInstance3D.new()
		inner.name = "Carved"
		inner.material_override = _fresh_material()
		mi.add_child(inner)
	# The hole's faces as a board: the library board's own frame and values (they bend with its warp),
	# else the member's box as one (CarvedSkin.box_frame).
	var lib := (src[0] as Mesh) != null and (src[0] as Mesh).has_meta(&"board_frame") and skin != null
	var frame: Transform3D = src[1] if lib else CarvedSkin.box_frame(size)
	inner.transform = mi.transform.affine_inverse() * frame
	var carved := ArrayMesh.new()
	if not (m[1] as Array).is_empty():
		var board: Array = CarvedSkin.board_of(MemberMesh.arrays_of(src[0])) if lib else []
		carved.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, CarvedSkin.inner(m[1], frame, size, board), [], {}, CarvedSkin.INNER_FORMAT)
	inner.mesh = carved
	# Standing, it's solid as carved (a channel lets a ball through); as rubble it keeps its box
	# (a moving body can't be a concave shape).
	if not broken and is_instance_valid(pieces[0][1]):
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(m[2])
		(pieces[0][1] as CollisionShape3D).shape = shape
		Sight.changed(self)  # sight sees through the hole as the ball does


## `dim` (0-1): darkened by that much (#1921: a crack's torn faces, in its own shadow and never as bright as
## a clean saw cut; WoodFracture's `fresh_dim`). Wood (#2020): raw wood in the realistic look, the library
## shader's `raw_cut` from the member's own library material, else its wood's (CarvedSkin.raw_material).
## Stone: art's colour (`VoxelDamageTuning.fresh_stone`) on the texel grid, as before.
func _fresh_material(dim := 0.0) -> Material:
	if not is_masonry():
		return CarvedSkin.raw_material(_lib_look(), dim)
	var key := "%s|%.2f" % [wood, dim] if dim > 0.0 else String(wood)
	if not _fresh.has(key):
		var t := voxel_damage_tuning()
		var base := t.fresh_stone
		if dim > 0.0:
			base = base.darkened(dim)
		var mat := PixelArt.material(_fresh_texture(base, false, hash(wood)))
		# Cube faces far smaller than a texel: light each where it is (texel_grid.gdshaderinc).
		mat.set_shader_parameter(&"cube_faces", true)
		_fresh[key] = mat
	return _fresh[key]


## The library material its raw wood is drawn from: its own when it's drawn by the library's shader
## (a library board, a kit prop's lib: look), else its wood's nearest (CarvedSkin.lib_for).
func _lib_look() -> ShaderMaterial:
	var mat: Material = drawn_material() if resting() or get_child_count() > 0 else null
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader == Structure.WOOD_SHADER:
		return mat as ShaderMaterial
	return CarvedSkin.lib_for(drawn_wood())


## Fresh-cut wood (or stone): a small tile of close shades, grain running along u for wood. Made
## here, small, at the first carve (PixelArt.wood paints a big one in script: ~25 ms, a hitch).
static func _fresh_texture(base: Color, grain: bool, seed: int) -> ImageTexture:
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var rows := PackedFloat32Array()
	for y in n:
		rows.append(rng.randf_range(-1.0, 1.0))
	for y in n:
		for x in n:
			var v := rng.randf_range(-1.0, 1.0) * 0.35 + (rows[y] * 0.65 if grain else rng.randf_range(-1.0, 1.0) * 0.65)
			img.set_pixel(x, y, base.lightened(v * 0.12) if v > 0.0 else base.darkened(-v * 0.18))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## (Untyped: the chip may be gone by then, the oldest freed or the world cleared.)
static func _settle_chip(chip: Variant) -> void:
	if is_instance_valid(chip):
		(chip as RigidBody3D).freeze = true


## Chips of what went: the biggest lumps, thrown out of the exit along the shot (some back out of
## the entry), lying about afterwards (the oldest go once there are too many).
func _throw_chips(direction: Vector3, seed: int) -> void:
	var t := voxel_damage_tuning()
	var host := get_parent().get_parent() if get_parent() and get_parent().get_parent() else get_parent()
	if host == null or not host.is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cell: float = voxels.cell_volume()
	var ai := axis_index()
	var rho := MasonryMaterials.density(wood) if is_masonry() else 480.0
	for c: Vector4 in voxels.chunks():
		if c.w < t.chip_min_voxels:
			continue
		var side := pow(c.w * cell, 1.0 / 3.0)
		var dims := Vector3.ONE * side * 0.7
		if not is_masonry():
			dims[ai] = side * 2.2  # splinters run along the grain
		dims = dims.clampf(0.004, 0.12)
		var chip := RigidBody3D.new()
		chip.name = "Chip"
		chip.add_to_group(&"wood_chips")
		chip.collision_layer = Layers.DEBRIS
		chip.collision_mask = Layers.DEBRIS_MASK
		chip.mass = maxf(dims.x * dims.y * dims.z * rho, 0.002)
		# It starts inside this member's box (the hole it came out of): free of it, or the physics
		# shoves it out of the solid it's in, now and then at hundreds of m/s, off the map.
		chip.add_collision_exception_with(self)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = dims
		cs.shape = box
		chip.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = MemberMesh.box(dims)
		mi.material_override = _fresh_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.add_child(mi)
		host.add_child(chip)
		chip.global_transform = Transform3D(global_basis, global_transform * Vector3(c.x, c.y, c.z))
		var back := rng.randf() < 0.25
		var speed := rng.randf_range(t.chip_speed.x, t.chip_speed.y)
		var scatter := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1), rng.randf_range(-1, 1)) * 0.45
		chip.linear_velocity = ((-direction if back else direction) + scatter).normalized() * speed * (0.5 if back else 1.0)
		chip.angular_velocity = Vector3(rng.randf_range(-20, 20), rng.randf_range(-20, 20), rng.randf_range(-20, 20))
		chip.angular_damp = 1.5
		# Landed, it lies where it fell and costs the physics nothing.
		chip.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		chip.get_tree().create_timer(t.chip_settle, true, true).timeout.connect(_settle_chip.bind(chip))
		_chips.append(chip)
	_chips = _chips.filter(func(c: Variant) -> bool: return is_instance_valid(c))
	while _chips.size() > t.max_chips:
		var old: Variant = _chips.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()
