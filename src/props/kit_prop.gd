class_name KitProp
extends Structure
## A prop from the prop kit (docs/briefs/prop-lab.md): built from its kit file
## (assets/props/kit/<id>.json, read by PropKit) out of members, as the buildings are, so its legs,
## top and rails break, burn and are carved as a building's timber is, by the same code. Being a
## thing that stands on a floor rather than part of a building, it adds four rules of its own:
##
## - **Its footing:** each foot (a grounded member: a leg, a pedestal's foot) stands on whatever is
##   under it when it's placed (the room's floor boards, the ground). When that's broken, burnt or
##   moved from under a foot, the prop falls with it.
## - **Its balance:** it stands while its weight, and a seated man's, is over its feet (the hull of
##   what's left of them). A leg shot or kicked out of a chair with a man on it puts his weight
##   outside the three that are left, and the chair tips: everything left of it goes loose as one
##   body (the structure's own rubble) and falls, with him on it.
## - **Splitting:** a slender member holed past `splits_below` of its section splits (a ball through
##   a 35 mm chair leg takes a third of it; the wood either side of the hole splits along the grain).
##   The rule reads the shared section measure (StructureMember.section_left).
## - **Blows:** a kick, or a blast that doesn't break it, moves it: loose, it slides or tips as the
##   physics has it; held down by a seated man, it holds unless the blow would slide it out from
##   under him; and the member the blow lands on breaks if its share of the blow is more than the
##   wood can take (TimberTuning: the wood's `toughness`, else `impact_toughness`, by its volume).
##
## A seated man: `sit(man)` puts his weight on the seat member (`extra_load`: the shared load
## checks see him), and he loses his seat (goes limp, falling with what's left of the chair) when
## the chair goes loose, its seat goes, or it's knocked out from under him.

## How often its feet look at what's under them (s); the first look waits for the world to settle.
const CHECK_EVERY := 0.25
const SETTLE_FRAMES := 4
## Below the bottom of a foot, how far down it looks for what it stands on (m).
const FOOT_REACH := 0.03
## A nail's reach into the wall behind a hung prop (m): through the panelling into a stud, or
## where the panels leave a gap (the saloon's, either side of its door), the siding behind.
const WALL_REACH := 0.15
## Put down, it settles onto what's under it up to SET_DOWN below its feet (or SET_LIFT into it).
const SET_DOWN := 0.2
const SET_LIFT := 0.08
## A foot's floor counts as gone once it's moved this far (m), as Fittings has it.
const MOVED := 0.05
## Slower than this after a blow or a blast it hardly moves (it'd slide under 2 cm on the floor,
## sqrt(2 x FLOOR_FRICTION x g x 0.02)): it stays where it stands, a fixed thing (m/s).
const LOOSE_FROM := 0.4
## Lifted from under its middle, it leaves its feet past this much (m): less, it drops back on them.
const LIFT_FROM := 0.05
## Its turning weight about an edge, over a point mass's at its centre (its top and feet spread out).
const SPREAD := 1.3
## Wood on a wooden floor (dry, sliding): what a seated man's chair slides against.
const FLOOR_FRICTION := 0.4

var kit_id: StringName
## Which of its kind it is (PropKit.spawn's count): picks a painting's picture, as the drawn ones.
var variant := 0
var definition: Dictionary
## Gone loose (tipped, knocked, its floor gone): what's left of it is rubble, moving on its own.
var loose := false
## It's gone loose (tipped, knocked, its floor gone): what stands on it goes with it (GlassProp).
signal went_loose
## The man sitting on it (a HumanBody), or null.
var seated: Node3D = null
## What it holds (its kit file's "holds" and "contents": a barrel's whiskey), or null.
var contents: PropContents
## A bench that seats several (its kit file's `places`: [{id, at}], #2154): each man's place on it, and the
## weight sat in each (place -> kg on the seat). Such a bench has no `seated` man of its own.
var places: Array[KitPlace] = []
var _place_kg := {}

var _feet := {}  # grounded StructureMember -> [[floor member or null for solid ground, its position]]
var _footed := false
var _frames := 0
var _check_t := 0.0
var _balance_queued := false
var _seat_member: StructureMember
var _seat_point := Vector3.ZERO
var _seat_mass := 0.0


## A kit prop's batches and shadow are the same vertices as the next of its kind's: one mesh for all
## of them (`Structure.shared_mesh`, #2209).
func shares_meshes() -> bool:
	return true


func _ready() -> void:
	blast_first_whole = SLICED_ABOVE  # (settled on the blast's tick: _on_exploded reads what's left)
	if definition.is_empty() and kit_id != &"":
		definition = PropKit.definition(kit_id)
	if definition.has("places"):
		_make_places()  # (its places are the seats)
	elif definition.has("seat"):
		add_to_group(&"kit_seats")  # (Seating asks the seats, not every structure in the valley, #2145)
	super._ready()
	if contents == null:
		contents = PropContents.make(self)
		if contents:
			add_child(contents)
	# One listener for every prop's breaks (#538: ~110 props each hearing each of a stick's ~600
	# breaks was ~0.15 ms a break): by the structure id the member's id starts with.
	var mine: Array = _by_structure.get_or_add(structure_id, [])
	if not mine.has(self):
		mine.append(self)
	if not Events.member_broken.is_connected(_any_member_broken):
		Events.member_broken.connect(_any_member_broken)
	if not Events.exploded.is_connected(_on_exploded):
		Events.exploded.connect(_on_exploded)
	if not Events.bullet_hit.is_connected(_any_bullet_hit):
		Events.bullet_hit.connect(_any_bullet_hit)
	_put_in_carried()
	if definition.has("stove") and get_node_or_null(^"StoveFire") == null:
		# A firebox (#866: the box stove): its glow by the hour, its coals when it goes over.
		var sf := StoveFire.new()
		sf.name = "StoveFire"
		add_child(sf)
	if definition.has("clock") and get_node_or_null(^"WallClock") == null:
		# A clock (#1030, #789): its hands show DayCycle's time, its pendulum swings and ticks.
		var wc := WallClock.new()
		wc.name = "WallClock"
		add_child(wc)


## Every kit prop by its structure id (KitProp ids have no "/": "chair_3").
static var _by_structure := {}


static func _any_member_broken(id: StringName) -> void:
	var props: Variant = _by_structure.get(StringName(String(id).get_slice("/", 0)))
	if props == null:
		return
	for p: Variant in (props as Array).duplicate():
		if is_instance_valid(p):
			(p as KitProp)._on_member_broken(id)
		else:
			(props as Array).erase(p)


func build() -> void:
	_feet.clear()
	_footed = false
	loose = false
	for spec: Dictionary in PropKit.expand(definition):
		var m := add_member(spec.id, StringName(spec.kind), StringName(spec.get("wood", definition.get("wood", "oak"))),
				PropKit.vec(spec.size), PropKit.vec(spec.at), PropKit.basis_of(spec))
		m.set_meta(&"kit", spec)
		if spec.has("solid"):
			# A hollow member (#866: a cast firebox, a stovepipe, a brass tube): the share of its box
			# that's metal, for its weight. StructureMember.weight counts the rest as char (a fifth of
			# its density), so a hollow member weighs at least a fifth of its box.
			m.solid_share = float(spec.solid)
		var mi := m.get_child(0) as MeshInstance3D
		var own_look: String = spec.get("look", definition.get("look", ""))
		PropKit.dress_member(m, spec.get("draw", {}), own_look)
		if own_look == "prop:picture":
			mi.material_override = PropModels.picture(variant)
		# (gameplay's, #2209: a drawn member's mesh is the same vertices in the next prop of its kind, and
		# often in the next member: one mesh for all of them, `Structure.shared_as_made`.)
		if spec.has("draw") and not own_look.begins_with("lib:"):
			mi.mesh = shared_as_made(mi.mesh)
		# Its dress, one layer a look (a barrel stave's four hoops are one mesh), each its own name
		# (two "Dress" children: Godot renames the second, unreadably).
		var looks := {}
		for d: Dictionary in spec.get("dress", []):
			looks.get_or_add(String(d.get("look", "")), []).append(PropKit.draw_mesh(d.draw, m))
		for look: String in looks:
			var layer := MeshInstance3D.new()
			layer.name = "Dress%d" % mi.get_child_count()
			var st := SurfaceTool.new()
			for mesh: Mesh in looks[look]:
				st.append_from(mesh, 0, Transform3D.IDENTITY)
			layer.mesh = shared_as_made(st.commit())  # (gameplay's, #2209: one mesh for every member dressed alike)
			# A "wood:" look's first strip for every layer, as dress_member gives members: one batch a look.
			layer.material_override = PropKit.material(look, 0 if look.begins_with("wood:") else hash(m.member_id))
			# In the member's own space: a library board's mesh is drawn in its board's frame (#805:
			# the frame's half-length offset carried every pull, knob and paper on a `lib:` member
			# off to one end; StructureMember.apply_voxel_mesh puts them back when it's carved).
			layer.transform = mi.transform.affine_inverse()
			mi.add_child(layer)
		m.set_meta(&"closed", m.transform)
	# One connection for the prop, not one a member (gameplay's, #2209: a member something listens to
	# can never rest as a row).
	if not member_hurt.is_connected(_check_split):
		member_hurt.connect(_check_split)
	_hinge_angle.clear()
	var seat: Dictionary = definition.get("seat", {})
	_seat_member = members.get(StringName("%s/%s" % [structure_id, seat.get("member", "")]))
	_seat_point = PropKit.vec(seat.get("at", [0, 0, 0]))


func _physics_step(delta: float) -> void:
	# Standing whole, the structure's own step has nothing to do (no rubble to watch, nothing waiting
	# to break, no sound cooling): skipped, a street of props at rest ticks for almost nothing (#1304).
	if not loose and rubble.is_empty() and _breaking.is_empty() and _sound_cooldown <= 0.0:
		pass
	else:
		super._physics_step(delta)
	if loose:
		return
	if not _footed:
		_frames += 1
		if _frames >= SETTLE_FRAMES:
			_find_footing()
			if _footed and not loose:
				_join_batch()
		return
	_check_t -= delta
	if _check_t > 0.0:
		return
	_check_t = CHECK_EVERY
	if seated and (not is_instance_valid(seated) or seated.get(&"limp")):
		_clear_seat()
	# Hung: it holds while any nail's still in something (its board burnt through, shot out or
	# carried off with the wall, the last nail lets go).
	if hung():
		if not _nail_holds():
			go_loose()
		else:
			_maybe_rest()
		return
	# A foot with nothing under it (its board gone, or over a boardwalk's edge or a gap between its
	# boards as it was put down) isn't a foot: it stands if its weight's over the feet that are left.
	# (Asked again only when what it stands on, what's left of it or what's on it has changed since it
	# last held: a wagon on a slope stands on four of its five feet for ever, and was asked four times
	# a second, #1304.)
	var bare := PackedInt64Array()
	for m: StructureMember in _feet:
		if not m.broken and not _has_footing(m):
			bare.append(m.get_instance_id())
	if bare.is_empty():
		_held_key = []
		_maybe_rest()
		return
	var key := [bare, get_members().size() - _broken_count(), seated, contents.kg() if contents else 0.0]
	if key == _held_key:
		_maybe_rest()
		return
	_check_balance()
	_held_key = [] if loose else key


# --- At rest (`rests`) ----------------------------------------------------------------------------

func _maybe_rest() -> void:
	if not (rests or rest_all) or resting or loose or not _footed or seated != null or _balance_queued \
			or not rubble.is_empty() or not _breaking.is_empty() or _rebuild_queued or _sound_cooldown > 0.0 \
			or not _place_kg.is_empty():
		return
	resting = true
	set_physics_process(false)
	_resting.append(self)
	if not _polling and is_inside_tree():
		_polling = true
		get_tree().physics_frame.connect(_poll_resting)


## Its tick back, its feet looked at on the next one.
func wake() -> void:
	if not resting:
		return
	resting = false
	_resting.erase(self)
	_check_t = 0.0
	set_physics_process(true)


## A fifteenth of the resting props a physics frame (each every quarter second, as CHECK_EVERY): a
## foot whose floor has gone or moved, or whose footing changed since it last held, wakes it.
static func _poll_resting() -> void:
	var n := _resting.size()
	if n == 0:
		return
	var t := Prof.start()
	var each := ceili(n / (CHECK_EVERY * Engine.physics_ticks_per_second))
	for k in mini(each, n):
		_poll_at = (_poll_at + 1) % _resting.size()
		var p := _resting[_poll_at]
		if not is_instance_valid(p) or not p.is_inside_tree():
			_resting.remove_at(_poll_at)
			if _resting.is_empty():
				break
			continue
		if p._footing_changed():
			p.wake()
			if _resting.is_empty():
				break
	Prof.stop(&"structures", t)


## Hung: any nail still in something holds it.
func _nail_holds() -> bool:
	return _feet.keys().any(func(m: StructureMember) -> bool: return not m.broken and _has_footing(m))


## Every kit prop at rest woken, the switch set (`rest_all`; the bench's A/B, #1535).
static func set_rest_all(on: bool) -> void:
	rest_all = on
	if not on:
		for p: KitProp in _resting.duplicate():
			if is_instance_valid(p) and not p.rests:
				p.wake()


func _footing_changed() -> bool:
	if hung():
		return not _nail_holds()  # (its tick's own rule: it goes when no nail's left in anything)
	var bare := PackedInt64Array()
	for m: StructureMember in _feet:
		if not m.broken and not _has_footing(m):
			bare.append(m.get_instance_id())
	if bare.is_empty():
		return not _held_key.is_empty()
	return _held_key.is_empty() or bare != _held_key[0]


func break_member(m: StructureMember, push := Vector3.ZERO) -> Array[StringName]:
	wake()
	return super.break_member(m, push)


func break_members(list: Array[StructureMember], pushes: Array[Vector3], cuts: Array = [], budget: WorkBudget = null) -> Array[StringName]:
	wake()
	return super.break_members(list, pushes, cuts, budget)


## A save holds what's in it too (PropContents: its level, whether it's all gone), and puts it back
## after the members and rubble are (#1315).
func to_dict() -> Dictionary:
	var out := super.to_dict()
	if contents:
		var c := contents.to_dict()
		if not c.is_empty():
			out["contents"] = c
	return out


func from_dict(d: Dictionary) -> int:
	# Loose before its members drop as the rubble they were: each break is going loose (so its
	# contents don't take a stave for a side gone, nor its balance a foot), as in go_loose.
	if d.has("loose"):
		wake()
		loose = true
	var missed := super.from_dict(d)
	if contents:
		contents.restore(d.get("contents", {}))
	return missed


func _exit_tree() -> void:
	# (Its tick back too: put back in a tree, moved or carried, it ticks and rests again from there.)
	wake()


# --- Joints: what each member is fixed to at either end -----------------------------------------

var _ends := {}  # StructureMember -> [ids joined at its one end, ids at its other]
var _put_down := false  # settled onto its floor (_set_down), once
var _held_key: Array = []  # what it stood on, was and held when its balance last held

## May rest (#1304; the valley's street dressing sets it): standing whole and still, with nothing to
## watch, it stops its own physics tick, and one shared look (`_poll_resting`) asks each resting
## prop's feet four times a second, as its own tick did; anything that touches it (a hit, a break, a
## blast, a blow, fire, a man sitting, the ground dug) wakes it at once. Hung on nails it rests too,
## the look asking whether any nail's still in something. Every kit prop may rest (#1535, `rest_all`:
## ~480 props in the valley's rooms each ticked a frame to find nothing to do); `--no-prop-rest`, or
## `set_rest_all(false)`, leaves it to the props that set `rests` (the street's, as before).
var rests := false
static var rest_all := not "--no-prop-rest" in OS.get_cmdline_user_args()
var resting := false
static var _resting: Array[KitProp] = []
static var _poll_at := 0
static var _polling := false
var _nailed := {}  # StructureMember -> [nail points through it (prop space)]: a hung prop's


func infer_supports() -> void:
	super.infer_supports()
	_hang_hinged()
	# Hung on nails (a picture, a mount): what the nails go through is held as if it stood on the
	# ground, and everything else hangs from it.
	_nailed.clear()
	for nail: Variant in definition.get("hangs", {}).get("nails", []):
		var p := PropKit.vec(nail)
		for m in get_members():
			if m.structure_aabb().grow(0.01).has_point(p):
				m.grounded = true
				_nailed.get_or_add(m, []).append(p)
	_ends.clear()
	for m in get_members():
		var a: Array[StringName] = []
		var b: Array[StringName] = []
		var half := m.length() * 0.5
		for id in m.touches():
			var o := get_member(id)
			# Which end: where the other's middle lies along this one (a stretcher's legs, a rail's
			# posts, a spindle's seat and crest).
			var t := (o.transform.origin - m.transform.origin).dot(m.axis())
			if t < -half * 0.5:
				a.append(id)
			elif t > half * 0.5:
				b.append(id)
		if not a.is_empty() and not b.is_empty():
			_ends[m] = [a, b]


## Members fixed at both ends that have lost what held one of them: they hang from the other.
func _hanging() -> Array[StructureMember]:
	var out: Array[StructureMember] = []
	for m: StructureMember in _ends:
		if m.broken or m.grounded:
			continue
		var gone := func(ids: Array) -> bool: return ids.all(func(id: StringName) -> bool: return get_member(id).broken)
		var e: Array = _ends[m]
		if gone.call(e[0]) != gone.call(e[1]):
			out.append(m)
	return out


## Going over, the prop comes down on the free ends of what hangs (a stretcher whose leg's gone,
## a skid under it): each is held only at its joint, which takes BodyImpacts.nailed_moment before it
## tears out; the weight on its free end (half the prop's, and the seated man's) over its length is
## far more for a chair's rails. Those tear out and fall on their own.
func _tear_hanging() -> void:
	var w := mass() * 9.81 + (_seat_member.extra_load if _seat_member and seated else 0.0)
	for m in _hanging():
		if 0.5 * w * m.length() > BodyImpacts.nailed_moment(tuning, m):
			var one: Array[StringName] = [m.member_id]
			_drop(one)


# --- Drawing: its members' dress layers batched with them ----------------------------------------

var _dress := {}  # Material -> MeshInstance3D drawing the dress layers of the batched members


func _batch_all() -> void:
	super._batch_all()
	_batch_dress()


## The custom channels' formats in a surface's format (what `SurfaceTool.commit` passes on).
const CUSTOM_FORMATS := (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)


## Its batches stay meshes (PropBatch joins them with its neighbours' at rest), not board instances.
func _instanced_boards() -> bool:
	return false


func _rebuild_dirty_batches() -> void:
	super._rebuild_dirty_batches()
	_batch_dress()


## The dress layers of every member still in a batch, one mesh per material (a batched member's
## own mesh is hidden, its layers with it); a member drawn on its own draws its own.
func _batch_dress() -> void:
	var groups := {}
	for m: StructureMember in _batched:
		if not is_instance_valid(m) or (m.get_child_count() == 0 and not m.resting()):
			continue
		if m.at_rest_as_row():
			continue  # (nothing hangs on it: one with dress layers keeps its nodes, StructureMember._plain)
		var mi := m.drawn_node()
		for c in mi.get_children():
			if c is MeshInstance3D and c.name.begins_with("Dress"):
				var layer := c as MeshInstance3D
				groups.get_or_add(layer.material_override, []).append([layer.mesh, m.transform * mi.transform * layer.transform])
	for mat: Variant in _dress.keys():
		if not groups.has(mat) and is_instance_valid(_dress[mat]):
			(_dress[mat] as Node).queue_free()
			_dress.erase(mat)
	for mat: Variant in groups:
		var st := SurfaceTool.new()
		var custom := 0  # (the layers' custom channels' formats, as `SurfaceTool.commit` takes them: the last one's)
		for e: Array in groups[mat]:
			st.append_from(e[0], 0, e[1])
			custom = (e[0] as Mesh).surface_get_format(0) & CUSTOM_FORMATS
		var batch: MeshInstance3D = _dress.get(mat)
		if batch == null or not is_instance_valid(batch):
			batch = MeshInstance3D.new()
			batch.name = "DressBatch"
			batch.material_override = mat
			add_child(batch, false, Node.INTERNAL_MODE_BACK)
			_dress[mat] = batch
		# (#2209: the next of its kind's dress is the same vertices: one mesh for all of them, `shared_mesh`.)
		batch.mesh = shared_mesh(st.commit_to_arrays(), custom)


## How many draw calls its untouched members and their dress take.
func batch_count() -> int:
	return super.batch_count() + _dress.size()


## Its own batch meshes (members, dress, the far-lamps' shadow): what PropBatch joins.
func batch_nodes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for d: Dictionary in [_batches, _dress]:
		for mi: Variant in d.values():
			if is_instance_valid(mi):
				out.append(mi)
	if _shadow and is_instance_valid(_shadow):
		out.append(_shadow)
	if _shadow_new and is_instance_valid(_shadow_new):
		out.append(_shadow_new)  # (gameplay's, #2209: the shadow of its batches drawn again since it was built)
	return out


# --- Drawn with its neighbours at rest (PropBatch) -----------------------------------------------

var _prop_batch: PropBatch


func _join_batch() -> void:
	if _prop_batch == null or not is_instance_valid(_prop_batch):
		_prop_batch = PropBatch.for_prop(self)
	if _prop_batch:
		_prop_batch.join(self)
		set_notify_transform(true)


func _leave_batch() -> void:
	if _prop_batch and is_instance_valid(_prop_batch) and _prop_batch.has(self):
		_prop_batch.leave(self)


## In a PropBatch: anything happening to a member, or to it (moved, hidden), and it draws itself.
func unbatch(m: StructureMember, soon := false, aside := false) -> void:
	wake()
	_leave_batch()
	super.unbatch(m, soon, aside)


## Heated or charred: drawn by its own batches, which carry the char (Structure.show_fire).
func show_fire(m: StructureMember, char_amount: float, glow: float) -> void:
	wake()
	_leave_batch()
	super.show_fire(m, char_amount, glow)


func rebuild() -> void:
	_leave_batch()
	super.rebuild()


## Set back up as it was made (#2154: a bench gone over, once nobody's looking): its places can be sat in again.
func stand_again() -> void:
	wake()
	super.stand_again()
	_place_kg.clear()
	for p in places:
		p.loose = false
		p.seated = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_leave_batch()
	elif what == NOTIFICATION_PREDELETE:
		# (out of the listeners' list when freed, not when it leaves the tree: carried, it comes back
		# without a second `_ready`; #1584, review #1582 item 12)
		var mine: Variant = _by_structure.get(structure_id)
		if mine != null:
			(mine as Array).erase(self)
			if (mine as Array).is_empty():
				_by_structure.erase(structure_id)


# --- What it stands on ---------------------------------------------------------------------------

## Each foot's floor: what's in a thin box just under it (the room's members, the ground).
func _find_footing() -> void:
	var space := World.space(self)
	var own: Array[RID] = []
	for m in get_members():
		own.append(m.get_rid())
	if hung():
		_find_nails(space, own)
		return
	# Settled onto its floor once, as it was put down (looking again after the ground's dug, it
	# doesn't sink into the hole: a foot over it has lost its footing).
	if not _put_down:
		if not _set_down(space, own):
			return  # what it stands on is a kit prop still settling itself: next frame
		_put_down = true
	_footed = true
	_feet.clear()
	for m in get_members():
		if not m.grounded or m.broken:
			continue
		var bottom := _bottom_corners(m)
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for c in bottom:
			lo = lo.min(c)
			hi = hi.max(c)
		var q := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(maxf(hi.x - lo.x, 0.01), FOOT_REACH, maxf(hi.z - lo.z, 0.01))
		q.shape = box
		# Under the foot's own bottom (a wagon's felloes stand 1 cm over its origin: on the valley's
		# height field, a surface not a solid, a look under the origin found nothing, #1304).
		q.transform = Transform3D(global_basis, global_transform * Vector3((lo.x + hi.x) * 0.5, lo.y - FOOT_REACH * 0.5 + 0.002, (lo.z + hi.z) * 0.5))
		q.collision_mask = Layers.WORLD
		q.exclude = own
		var under := []
		for hit in space.intersect_shape(q, 16):
			var c: Object = Structure.resolve(hit).collider  # (a resting floor's board made again, #2200)
			if c is StructureMember:
				under.append([c, _floor_place(c)])
			elif c is StaticBody3D and not c.has_meta(&"oil_lamp"):
				under.append([null, Vector3.ZERO])  # the ground, a fixed floor: never goes
		# A foot set down just on the valley's height field (a surface, not a solid: _set_down lands the nearest
		# foot exactly on it) overlaps the box above by 2 mm, and Jolt finds nothing: look again for the ground
		# alone, from the foot's reach under it to 2.5 cm over its bottom (#1905: the undertaker's hearse on the
		# yard's fall, its touching wheels unfooted, went loose as the valley loaded).
		if under.is_empty():
			var deep := BoxShape3D.new()
			deep.size = Vector3(box.size.x, FOOT_REACH + 0.025, box.size.z)
			q.shape = deep
			q.transform = Transform3D(global_basis, global_transform * Vector3((lo.x + hi.x) * 0.5, lo.y + (0.025 - FOOT_REACH) * 0.5, (lo.z + hi.z) * 0.5))
			for hit in space.intersect_shape(q, 16):
				var c: Object = hit.collider
				if c is StaticBody3D and not c is StructureMember and not c.has_meta(&"oil_lamp"):
					under.append([null, Vector3.ZERO])
					break
		_feet[m] = under
	# Nothing at all under any foot: it was put down in the air.
	if not _feet.is_empty() and _feet.values().all(func(u: Array) -> bool: return u.is_empty()):
		go_loose()


## Hung on nails (its file's "hangs"), not stood on feet.
func hung() -> bool:
	return definition.has("hangs")


## What each nail goes into behind it (the wall's boards and studs, up to WALL_REACH back): its
## "feet". Nothing behind any nail: it was hung on air, and falls.
func _find_nails(space: PhysicsDirectSpaceState3D, own: Array[RID]) -> void:
	_footed = true
	_feet.clear()
	for m: StructureMember in _nailed:
		var into := []
		for p: Vector3 in _nailed[m]:
			var q := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.03, 0.03, WALL_REACH)
			q.shape = box
			q.transform = Transform3D(global_basis, global_transform * Vector3(p.x, p.y, -WALL_REACH * 0.5 + 0.005))
			q.collision_mask = Layers.WORLD
			q.exclude = own
			for hit in space.intersect_shape(q, 8):
				var c: Object = Structure.resolve(hit).collider
				if c is StructureMember:
					into.append([c, _floor_place(c)])
				elif c is StaticBody3D and not c.has_meta(&"oil_lamp"):
					into.append([null, Vector3.ZERO])
		_feet[m] = into
	if _feet.values().all(func(u: Array) -> bool: return u.is_empty()):
		go_loose()


## Down onto what's under its feet, or up out of it, as it would settle (a placement is a few
## centimetres out: a boardwalk's top, a crate stacked on another), up to SET_DOWN. False while
## what it would stand on is another kit prop that hasn't settled yet (a stack settles bottom up).
func _set_down(space: PhysicsDirectSpaceState3D, own: Array[RID]) -> bool:
	var drop := INF
	for m in get_members():
		if not m.grounded or m.broken:
			continue
		var c := Vector3.ZERO
		for p in _bottom_corners(m):
			c += p * 0.25
		var from := global_transform * (c + Vector3(0, SET_LIFT, 0))
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -SET_LIFT - SET_DOWN, 0), Layers.WORLD, own)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.collider.has_meta(&"oil_lamp"):
			continue
		if hit.collider is StructureMember:
			var under := (hit.collider as Node).get_parent()
			if under is KitProp and under != self and not (under as KitProp)._footed and not (under as KitProp).loose:
				return false
		drop = minf(drop, from.y - SET_LIFT - (hit.position as Vector3).y)
	if drop != INF and absf(drop) > 0.002:
		global_position.y -= drop
		Sight.changed(self, true)  # its members moved with it (the server has them next frame)
	return true


## The ground near it was dug (Ground): its feet look again for what's under them (a foot left over
## a hole has lost its footing, and it goes loose). Its own rule in place of a building's.
func _on_ground_changed(area: Rect2) -> void:
	if loose or not _footed or not is_inside_tree():
		return
	if area.grow(0.5).has_point(Vector2(global_position.x, global_position.z)):
		wake()
		_footed = false
		_frames = SETTLE_FRAMES - 1


func _has_footing(m: StructureMember) -> bool:
	var under: Array = _feet.get(m, [])
	if under.is_empty():
		return false
	for e: Array in under:
		var f: Variant = e[0]
		if f == null:
			return true
		if is_instance_valid(f) and not (f as StructureMember).broken and not (f as StructureMember).consumed \
				and _floor_place(f).distance_to(e[1]) < MOVED:
			return true
	return false


## Footed where it is, its feet not looked for: something carries it (a coach on its road, driven by
## CoachDrive: on a Jolt height field a foot a few mm under the surface finds nothing, #794).
func keep_footed() -> void:
	_put_down = true
	_footed = true
	_feet.clear()


## Where a floor member is, to tell whether it's moved from under a foot: in the world, or, for a
## floor of what carries this prop (the coach's under its strongbox; a building's under its props),
## in the carrier's space: a driven coach moves its floor and its strongbox together (it dropped it
## in the first quarter second, #794); a building that stands still reads as the world.
func _floor_place(f: StructureMember) -> Vector3:
	var s := f.get_parent()
	while s != null and not s is Structure:
		s = s.get_parent()
	return (s as Node3D).to_local(f.global_position) if s != null and s.is_ancestor_of(self) else f.global_position


## The four lowest corners of a member (structure space): its footprint.
static func _bottom_corners(m: StructureMember) -> Array[Vector3]:
	var all: Array[Vector3] = []
	var h := m.size * 0.5
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				all.append(m.transform * Vector3(h.x * sx, h.y * sy, h.z * sz))
	all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	return all.slice(0, 4)


# --- Balance -------------------------------------------------------------------------------------

func _on_member_broken(id: StringName) -> void:
	# (Every prop hears every break: the cheap test first.)
	if loose or not members.has(id) or not String(id).begins_with(String(structure_id) + "/"):
		return
	wake()
	if _seat_member and id == _seat_member.member_id:
		_unseat()
	if not _balance_queued:
		_balance_queued = true
		_check_balance.call_deferred()


## Mass of what's left standing and what's in it (kg).
func mass() -> float:
	var kg := contents.kg() if contents else 0.0
	for m in get_members():
		if not m.broken:
			kg += m.weight(tuning) / 9.81
	return kg


## Where its weight (and his) comes down (structure space), and how much (N).
func centre_of_weight() -> Vector4:
	var sum := Vector3.ZERO
	var w := 0.0
	for m in get_members():
		if m.broken:
			continue
		var mw := m.weight(tuning)
		sum += m.transform.origin * mw
		w += mw
	if seated and _seat_member and not _seat_member.broken:
		sum += _seat_point * _seat_member.extra_load
		w += _seat_member.extra_load
	for p: KitPlace in _place_kg:
		var pw := float(_place_kg[p]) * 9.81
		sum += p.at * pw
		w += pw
	if contents and not contents.released:
		sum += contents.centre() * contents.kg() * 9.81
		w += contents.kg() * 9.81
	return Vector4(sum.x / maxf(w, 1e-6), sum.y / maxf(w, 1e-6), sum.z / maxf(w, 1e-6), w)


func _broken_count() -> int:
	var n := 0
	for m in get_members():
		if m.broken:
			n += 1
	return n


## The hull of what's left of its feet (structure space, x and z), anticlockwise.
func footprint() -> PackedVector2Array:
	var pts: Array[Vector2] = []
	for m in get_members():
		if m.grounded and not m.broken and (not _footed or _has_footing(m)):
			for c in _bottom_corners(m):
				pts.append(Vector2(c.x, c.z))
	return PropKit.hull(pts)


## Over its feet, or falling. The structure has already settled (what lost its load path fell).
func _check_balance() -> void:
	_balance_queued = false
	if loose or not is_inside_tree():
		return
	var t := Prof.start()
	_balance_now()
	Prof.stop(&"kit_balance", t)


func _balance_now() -> void:
	var left := get_members().filter(func(m: StructureMember) -> bool: return not m.broken)
	if left.is_empty():
		loose = true
		_unseat()
		if contents:
			contents.release()
		return
	if hung():
		return  # it hangs from its nails (whatever's left on them: _physics_step)
	var hull := footprint()
	var c := centre_of_weight()
	# A seated man sways (a few centimetres: breathing, reaching, flinching at the shot): a balance
	# closer to the edge than that doesn't hold him. Wood alone doesn't sway.
	var sway := float(definition.get("seat", {}).get("sway", 0.0)) if seated or not _place_kg.is_empty() else 0.0
	if hull.size() < 3 or not PropKit.inside(hull, Vector2(c.x, c.z), sway):
		go_loose()


# --- Going loose ---------------------------------------------------------------------------------

## Everything left of it becomes one moving body (or as many as aren't touching), with
## `velocity`; `impulse` at `at` (world) given on top, as a blow would. A seated man loses his seat.
func go_loose(velocity := Vector3.ZERO, impulse := Vector3.ZERO, at := Vector3.INF) -> Array[RigidBody3D]:
	var made: Array[RigidBody3D] = []
	if loose:
		return made
	wake()
	_tear_hanging()
	loose = true
	var ids: Array[StringName] = []
	for m in get_members():
		if not m.broken:
			ids.append(m.member_id)
	var before := rubble.size()
	if not ids.is_empty():
		_drop(ids)
	for i in range(before, rubble.size()):
		if is_instance_valid(rubble[i]):
			made.append(rubble[i])
	# What it holds goes into its body first (its weight with it), so a blow moves the two of them;
	# let go instead (a side out), the blow, reckoned with it in, moves only what's left.
	if contents:
		var with_it := mass()
		contents.on_loose(made)
		if contents.released and impulse != Vector3.ZERO:
			impulse *= _mass_of(made) / maxf(with_it, 0.1)
	for rb in made:
		rb.linear_velocity = velocity
		if impulse != Vector3.ZERO:
			var point := at if at != Vector3.INF else rb.global_position
			rb.apply_impulse(impulse, point - rb.global_position)
	went_loose.emit()
	_drop_fittings(made)
	_unseat()
	for p in places:
		p.loose = true
		p._unseat()
	return made


static func _mass_of(bodies: Array[RigidBody3D]) -> float:
	var kg := 0.0
	for rb in bodies:
		if is_instance_valid(rb):
			kg += rb.mass
	return kg


## What stood on it alone (a lamp, a bottle: Fittings' items) comes down with it now, not at
## Fittings' next look: left there a moment, it's a fixed thing the table rises into.
func _drop_fittings(bodies: Array[RigidBody3D]) -> void:
	var f := get_tree().get_first_node_in_group(&"fittings") as Fittings
	if f == null:
		return
	# Only what its own members hold (Fittings' index, in its order) can be all its.
	for item: Dictionary in f.items_on_any(get_members()):
		if item.down or (item.members as Array).is_empty():
			continue
		var mine := (item.members as Array).all(func(e: Array) -> bool:
				return is_instance_valid(e[0]) and members.has((e[0] as StructureMember).member_id))
		if mine and (item.on as Array).all(func(o: Dictionary) -> bool: return o.down):
			f.call(&"drop", item)
			# A lamp's hitbox stays a fixed body inside its fallen lamp (Fittings): what's left of the
			# prop mustn't meet it as an immovable box.
			for b: Variant in item.get("bodies", []):
				# (Valid first: `is` on a freed body is an error, and a smashed lamp's may be gone.)
				if is_instance_valid(b) and b is StaticBody3D:
					for rb in bodies:
						if is_instance_valid(rb):
							rb.add_collision_exception_with(b)


# --- Splitting -----------------------------------------------------------------------------------

## A slender member holed past its `splits_below` splits where it's weakest.
func _check_split(m: StructureMember) -> void:
	wake()
	if m.broken or not collapses:
		return
	var spec: Dictionary = m.get_meta(&"kit", {})
	var below := float(spec.get("splits_below", definition.get("splits_below", 0.0)))
	if below <= 0.0:
		return
	if m.section_left(tuning) < below:
		break_member.call_deferred(m)


# --- Blows ---------------------------------------------------------------------------------------

## What the wood of `m` takes before it breaks under a blow (J): its toughness over the stretch of
## it that bends, its kit spec's `blow_span` (a leg's length below the seat: the back posts run up
## past the seat, and the back above it doesn't take a kick at the foot), else all of it.
func toughness_of(m: StructureMember) -> float:
	var spec: Dictionary = m.get_meta(&"kit", {})
	var span := minf(float(spec.get("blow_span", m.length())), m.length())
	var cs := m.cross_section()
	return float(tuning.wood(m.wood).get("toughness", tuning.impact_toughness)) * cs.x * cs.y * span


## A blow (a kick, a stamp, a shove) of `impulse` (N·s, the momentum it brings) at `at` (world) on
## `m`, from something of `blow_mass` kg moving at impulse/blow_mass (a kicking leg, ~8 kg). The
## two meet and move on together (an inelastic knock): the energy lost in it goes into the boot and
## the wood (`blow_wood_share` of it, the kit file's, to the wood); more than the member can take
## and it breaks, and the boot goes on into the next member in its way with what's left; else what
## it struck moves with what's left of the momentum. Returns &"broke",
## &"moved" or &"held".
func take_blow(m: StructureMember, at: Vector3, impulse: Vector3, blow_mass := 8.0) -> StringName:
	if m == null or m.broken or impulse.length() < 1e-4:
		return &"held"
	wake()
	var load_kg := _seat_mass if seated else 0.0
	var big_m := mass() + load_kg
	var v_in := impulse.length() / blow_mass
	var reduced := blow_mass * big_m / (blow_mass + big_m)
	var lost := 0.5 * reduced * v_in * v_in
	var to_wood := lost * float(definition.get("blow_wood_share", 0.5))
	var result := &"moved"
	if to_wood > toughness_of(m):
		# It breaks; the broken piece goes off at the boot's speed, and the rest of the blow's
		# momentum still goes into what's left (and him on it).
		break_member(m, impulse.normalized() * minf(v_in, 8.0))
		result = &"broke"
		if loose:
			return result
		# The boot goes on through with what breaking it didn't take (the wood's toughness, its share
		# of the energy lost), into the next member in its way (a sweep along a chair's back legs).
		var left_j := 0.5 * blow_mass * v_in * v_in - toughness_of(m) / maxf(float(definition.get("blow_wood_share", 0.5)), 0.05)
		var next := _next_in_line(at, impulse.normalized(), m)
		if left_j > 0.0 and next.size() == 2:
			take_blow(next[0], next[1], impulse.normalized() * sqrt(2.0 * left_j / blow_mass) * blow_mass, blow_mass)
			return result
		big_m = mass() + load_kg
	else:
		# Short of breaking it, the blow stays in the wood as cracks along its grain, a board split (#1921:
		# WoodFracture.blow, a kick's and a man landing on it the same).
		WoodFracture.blow(m, at, impulse.normalized(), to_wood, toughness_of(m))
	# From below (a knee coming up under a card table's rim as its man goes over backwards off his
	# kicked chair, #1248): it lifts that side about its far feet against its weight, and drops back
	# on them unless it's lifted over. The level part is the slope of what was struck from under (the
	# rim's underside), not a shove: it threw the table over in 3 of 8 of No Law's kicks.
	if impulse.y > Vector2(impulse.x, impulse.z).length() and not hung() and not lifted_over(at, impulse.y, blow_mass):
		return result if result == &"broke" else &"held"
	var v := impulse / (blow_mass + big_m)
	if seated:
		# His weight holds it to the floor: does it slide far enough to leave him?
		var slide := v.length() * v.length() / (2.0 * FLOOR_FRICTION * 9.81)
		if slide < float(definition.get("seat", {}).get("hold", 0.05)):
			return result if result == &"broke" else &"held"
	elif v.length() < LOOSE_FROM:
		return result if result == &"broke" else &"held"
	go_loose(Vector3.ZERO, v * mass(), at)
	return result


## A man landing on top of it (BodyImpacts._kit_land, #1962): `on` the members he came down on, each
## with the impulse it took from him; `joules` the work of stopping him on it so far this landing
## (summed over the stop, his weight behind every part on it); `impulse` all it took (N·s, down),
## bearing at `at` (world); `him` kg. Unlike a knock (`take_blow`) it can't move off under him: the floor
## holds it. So what stopping him costs goes into his flesh and its wood, through the members he's on and down every tier of what carries them to the floor
## (`load_path`). The member furthest past what its wood takes (`toughness_of`) breaks, and he goes
## on through; once he's still on it (`settled`), what it took short of that stays as cracks along the
## grain, a board split its length (WoodFracture.blow: the card table's top board split, its baize
## torn over it, #1954). His weight and its bearing outside its feet, it goes over under him. Returns
## {result: &"broke" | &"moved" | &"held", member: what broke, held: the share of the stop it really
## took (its wood's over what it was given: the rest goes back to him)}. Its wood's share of the work is
## TimberTuning.body_land_wood_share (a body's soft; a boot's is `blow_wood_share`).
func take_landing(on: Dictionary, at: Vector3, joules: float, impulse: Vector3, him := 75.0, settled := false) -> Dictionary:
	var out := {"result": &"held", "member": null, "held": 1.0}
	if loose or joules <= 0.0:
		return out
	wake()
	var to_wood := joules * tuning.body_land_wood_share
	var load := load_path(on, at)
	var worst: StructureMember = null
	var most := 0.0
	for m: StructureMember in load:
		var r := to_wood * float(load[m]) / maxf(toughness_of(m), 1e-3)
		if r > most:
			most = r
			worst = m
	if most > 1.0 and worst != null:
		# (Pushed down and out from under him, at the speed he's still coming at.)
		var v_down := impulse.length() / maxf(him, 1.0)
		var out_dir := worst.global_position - at
		out_dir.y = 0.0
		break_member(worst, (Vector3.DOWN + out_dir.normalized() * 0.5) * minf(v_down, 4.0))
		out.result = &"broke"
		out.member = worst
		out.held = 1.0 / most
		return out
	if settled:
		for m: StructureMember in load:
			if m.broken:
				continue
			# A board he came down on splits along its grain long before it breaks across (`board_cleave`).
			var cap := toughness_of(m)
			if on.has(m) and _lies_flat(m):
				cap *= tuning.board_cleave
			WoodFracture.blow(m, _nearest_on(m, at), Vector3.DOWN, minf(to_wood * float(load[m]), cap * LAND_MOST), cap)
		return out
	# Over its edge: his weight so far (what it took from him) and its own, over the stop, bear outside
	# its feet.
	var hull := footprint()
	if hull.size() < 3 or hung():
		return out
	var kg := mass()
	var cw := centre_of_weight()
	var its := kg * 9.81 * LAND_STILL_ITS
	var la := to_local(at)
	var c := (Vector2(la.x, la.z) * impulse.length() + Vector2(cw.x, cw.z) * its) / maxf(impulse.length() + its, 1e-3)
	if not PropKit.inside(hull, c):
		go_loose()
		out.result = &"moved"
	return out


## The most of a member's capacity a landing that didn't break it cracks it by (a split board is split).
const LAND_MOST := 1.2
## How long its own weight counts against his, bearing outside its feet (s: about a landing's stop).
const LAND_STILL_ITS := 0.15


## What carries the members he landed on (`on`: member -> the impulse it took) down to the floor
## (#1962): member -> its share of his load. Those he's on share it by what each took; each passes its
## share on to what it rests on, shared by nearness to `at` (world, in plan: 1 / (distance +
## LOAD_NEAR)), and so on down to what stands on the floor: each tier carries the whole of it (the
## same force goes down through every tier).
const LOAD_NEAR := 0.15


func load_path(on: Dictionary, at: Vector3) -> Dictionary:
	var total := 0.0
	var tier := {}
	for m: Variant in on:
		if is_instance_valid(m) and not (m as StructureMember).broken and members.has((m as StructureMember).member_id):
			tier[m] = float(on[m])
			total += float(on[m])
	var load := {}
	if total <= 0.0:
		return load
	for m: Variant in tier:
		tier[m] = float(tier[m]) / total
		load[m] = tier[m]
	for depth in 5:
		var next := {}
		for t: StructureMember in tier:
			if t.grounded:
				continue
			var under: Array[StructureMember] = []
			var w: Array[float] = []
			var sum := 0.0
			for id: StringName in t.rests_on():
				var o := get_member(id)
				if o == null or o.broken:
					continue
				var p := _nearest_on(o, at)
				var k := 1.0 / (Vector2(p.x - at.x, p.z - at.z).length() + LOAD_NEAR)
				under.append(o)
				w.append(k)
				sum += k
			for i in under.size():
				next[under[i]] = float(next.get(under[i], 0.0)) + float(tier[t]) * w[i] / sum
		if next.is_empty():
			break
		for o: StructureMember in next:
			load[o] = float(load.get(o, 0.0)) + float(next[o])
		tier = next
	return load


## A board lying flat (its thin way up): a tabletop's, a seat; not a chair's back or its posts.
static func _lies_flat(m: StructureMember) -> bool:
	if not WoodFracture.board(m):
		return false
	var thin := m.global_basis[WoodFracture.frame(m.size).z]
	return absf(thin.normalized().y) > 0.7


## The point of `m`'s box nearest `at` (world).
static func _nearest_on(m: StructureMember, at: Vector3) -> Vector3:
	var box := m.world_aabb()
	return at.clamp(box.position, box.end)


## A blow of `up` N·s straight up at `at` (world), from something of `blow_mass` kg: does it lift
## it over its far feet? It turns about the edge of its footprint furthest from the blow (its centre's
## side), as a rigid body (I about that edge ~ M (a² + h²), a little more for its spread), and goes
## over if what the blow gives it is more than raising its centre over that edge takes. Struck under
## its middle, it rises whole and goes loose once it would leave its feet by LIFT_FROM.
func lifted_over(at: Vector3, up: float, blow_mass: float) -> bool:
	var hull := footprint()
	var c4 := centre_of_weight()
	var kg := c4.w / 9.81
	if hull.size() < 3 or kg <= 0.0:
		return true
	var c := Vector2(c4.x, c4.z)
	var hit3 := to_local(at)
	var u := c - Vector2(hit3.x, hit3.z)
	if u.length() < 0.05:
		var v_whole := up / (blow_mass + kg)
		return v_whole * v_whole / (2.0 * 9.81) > LIFT_FROM
	var arm := u.length()
	u = u.normalized()
	var a := 0.0
	for p: Vector2 in hull:
		a = maxf(a, (p - c).dot(u))
	var h := maxf(c4.y, 0.05)
	var rise := sqrt(a * a + h * h) - h
	var r := arm + a
	var m_eff := kg * (a * a + h * h) * SPREAD / maxf(r * r, 0.01)
	var v := up / (blow_mass + m_eff)
	return 0.5 * m_eff * v * v > kg * 9.81 * rise


## The next of its standing members a blow going `dir` from `at` meets (within its size), and where:
## [member, point], or [] (what it broke is rubble now, and left out).
func _next_in_line(at: Vector3, dir: Vector3, after: StructureMember) -> Array:
	var space := World.space(self)
	var reach := PropKit.bounds(definition).size.length()
	var q := PhysicsRayQueryParameters3D.create(at, at + dir * reach, Layers.WORLD)
	var skip: Array[RID] = [after.get_rid()]
	for rb in rubble:
		if is_instance_valid(rb):
			skip.append((rb as RigidBody3D).get_rid())
	for i in 4:
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return []
		var c: Object = hit.collider
		if c is StructureMember and members.has((c as StructureMember).member_id) and not (c as StructureMember).broken:
			return [c, hit.position]
		if not (c is CollisionObject3D):
			return []
		skip.append((c as CollisionObject3D).get_rid())
	return []


## A blast that didn't break it throws what's left: each member pushed by the blast on the face it
## turns to the charge (Blast.face_impulse: the reflected impulse over that face, as Blast breaks
## members by), at that member, away from the charge, less what the prop's own members in between
## take (Blast.shielding). A table's top catches it underneath and goes over; a chair goes flying.
func _on_exploded(at: Vector3, kg: float) -> void:
	if loose or not is_inside_tree():
		return
	wake()
	await get_tree().physics_frame  # after the blast's own breaking has settled
	# (Its breaking spread over the ticks after, #647: once it's done, as before it was on one.)
	for k in 12:
		if not Structure.any_breaking():
			break
		await get_tree().physics_frame
	# (Every prop in the town hears every blast: out of reach, done. This runs as `physics_frame`
	# is emitted, before any system's tick, so it's timed here: `kit_blast`.)
	if loose or not is_inside_tree() or global_position.distance_to(at) > Blast.reach(kg) + 2.0:
		return
	var t := Prof.start()
	# (Not a SpawnQueue job: thrown a few ticks late, behind a stick's shards, props flew into a
	# changed building and three sticks brought down 450 members, not main's 240: #538.)
	_blast_push(at, kg)
	Prof.stop(&"kit_blast", t)


var _faces_sum := 0.0
var _faces_of := -1


## Every member's broadest side by its length together (m²), as built (`_blast_push`'s bound).
func _faces() -> float:
	if _faces_of != get_members().size():
		_faces_sum = 0.0
		for m in get_members():
			var cs := m.cross_section()
			_faces_sum += maxf(cs.x, cs.y) * m.length()
		_faces_of = get_members().size()
	return _faces_sum


func _blast_push(at: Vector3, kg: float) -> void:
	if loose or not is_inside_tree():
		return
	# The most any of it could take, all its faces at its nearest point to the charge, short of
	# moving it: done, before its members are walked (#538, round 5: most of the ~100 props a
	# stick reaches; the blast's push only falls off with distance, so this can't stop one moving).
	var r := maxf(bounds_distance(at), 0.02)
	var kgs := mass()
	if Blast.impulse(kg, r) * Blast.reflection(Blast.overpressure_kpa(kg, r)) * _faces() / maxf(kgs, 0.1) < LOOSE_FROM:
		return
	var left: Array[StructureMember] = []
	for m in get_members():
		if not m.broken:
			left.append(m)
	if left.is_empty():
		return
	# The most it could be pushed (every face as near and square as its nearest point, nothing in
	# between) short of moving it: it doesn't, and its faces needn't be walked (#538: a prop's
	# faces and rays were ~0.2 ms a member, for the dozens a stick reaches and doesn't move).
	var most := 0.0
	for m in left:
		most += Blast.most_face_impulse(m, at, kg)
	if most / maxf(kgs, 0.1) < LOOSE_FROM:
		return
	var pushes := {}  # member -> its push (N·s)
	var total := Vector3.ZERO
	for m in left:
		var j := Blast.face_impulse(m, at, kg)
		if j <= 0.0:
			continue
		var push := (m.global_position - at).normalized() * j * Blast.shielding(self, at, m.global_position, [m.get_rid()])
		if hung():
			push = _off_the_wall(push)
		pushes[m] = push
		total += push
	if total.length() / maxf(kgs, 0.1) < LOOSE_FROM:
		return
	# No faster than Blast throws anything.
	var scale := minf(1.0, Blast.t().max_throw * kgs / total.length())
	var at_m := {}
	for m: StructureMember in pushes:
		at_m[m.member_id] = m.global_position
	var bodies := go_loose()
	# (The shards and pieces waiting make way, #538: by its members, each a mesh and a shape moved
	# into its body, as a shard is a body made, not by its bodies, a dozen members one of them.)
	var cost := 0
	for rb in bodies:
		cost += (rb.get_meta(&"members", []) as Array).size()
	SpawnQueue.spent(self, cost)
	# What actually moves: what it held may have run out as it went (a full barrel blown open).
	if contents and contents.released:
		scale = minf(1.0, Blast.t().max_throw * maxf(_mass_of(bodies), 0.1) / total.length())
	set_meta(&"blast_push", total * scale)
	# Pushed once the new body is in the physics world (given in the frame it's made, half of it
	# was lost).
	await get_tree().physics_frame
	for rb in bodies:
		if not is_instance_valid(rb):
			continue
		for id: StringName in rb.get_meta(&"members", []):
			var m := get_member(id)
			if pushes.has(m):
				rb.apply_impulse(pushes[m] * scale, at_m[id] - rb.global_position)


## What of a push can take a hung prop off its nails: out from the wall and up (the wall takes
## what drives it in, the nails what drives it down).
func _off_the_wall(push: Vector3) -> Vector3:
	var local := global_basis.inverse() * push
	local.z = maxf(local.z, 0.0)
	local.y = maxf(local.y, 0.0)
	return global_basis * local


# --- A seated man --------------------------------------------------------------------------------

## Sit `man` (a HumanBody) on its seat: his weight (all but what his feet take: the seat's `share`)
## goes on the seat member, where the load checks and its balance see it. False if it has no seat
## or it's taken, loose or broken.
func sit(man: Node3D) -> bool:
	if loose or _seat_member == null or _seat_member.broken or (seated and seated != man):
		return false
	wake()
	seated = man
	_seat_mass = kg_of(man) * float(definition.get("seat", {}).get("share", 0.75))
	_seat_member.extra_load = _seat_mass * 9.81
	mark_dirty(_seat_member.member_id)
	if man.has_signal(&"fell") and not man.is_connected(&"fell", _on_seated_fell):
		man.connect(&"fell", _on_seated_fell)
	settle_soon()
	_check_balance.call_deferred()
	return true


## What a man weighs (kg): his own say, else his parts', else a man's.
static func kg_of(man: Node3D) -> float:
	var kg := float(man.get(&"total_mass")) if man.get(&"total_mass") != null else 0.0
	var parts: Variant = man.get(&"parts")
	if kg <= 0.0 and parts is Dictionary:
		for sid: StringName in parts:
			kg += float((parts[sid] as Node).get_meta(&"mass", 0.0))
	return kg if kg > 0.0 else 80.0


# --- A bench for several (#2154) ------------------------------------------------------------------

func _make_places() -> void:
	for p in places:
		if is_instance_valid(p):
			p.queue_free()
	places.clear()
	_place_kg.clear()
	for d: Dictionary in definition.places:
		var p := KitPlace.new(self, StringName(String(d.id)), PropKit.vec(d.at))
		p.name = "Place_%s" % d.id
		p.kit_id = kit_id
		add_child(p)
		p.position = Vector3(p.at.x, 0.0, 0.0)
		places.append(p)


func place(id: StringName) -> KitPlace:
	for p in places:
		if p.place_id == id:
			return p
	return null


## `kg` of a man sat in place `p` (0: he's up): his share on the seat there, and whether the bench still
## holds. False: it can't be sat on.
func place_load(p: KitPlace, kg: float) -> bool:
	if kg > 0.0 and (loose or _seat_member == null or _seat_member.broken):
		return false
	wake()
	if kg > 0.0:
		_place_kg[p] = kg * float(definition.get("seat", {}).get("share", 0.75))
	else:
		_place_kg.erase(p)
	if _seat_member == null or not is_instance_valid(_seat_member) or loose:
		return true
	var on := 0.0
	for q: KitPlace in _place_kg:
		on += float(_place_kg[q])
	_seat_member.extra_load = on * 9.81
	mark_dirty(_seat_member.member_id)
	if kg > 0.0:
		settle_soon()
		_look_at_joints.call_deferred()
	return true


## What a joint short of its brace bears (kg): the weights on the seat shared between its two ends by the
## lever (each end's legs carry more the nearer a man sits to them), and its half of the wood.
func joint_load(j: Dictionary) -> float:
	var x := float(j.x)
	var far := float(j.far_x)
	var on := (mass() - (contents.kg() if contents else 0.0)) * 0.5
	for p: KitPlace in _place_kg:
		on += float(_place_kg[p]) * clampf((p.at.x - far) / (x - far), 0.0, 1.2)
	return on


## The kit file's `joints` ([{legs: [ids], x, far_x (the legs' own and the other end's), holds_kg}]): legs
## with no brace to keep them square stand till more than `holds_kg` comes down on them, then fold under it;
## with its feet gone from that end the bench's own balance does the rest (_check_balance).
func _look_at_joints() -> void:
	if loose or not is_inside_tree():
		return
	for j: Dictionary in definition.get("joints", []):
		if joint_load(j) <= float(j.holds_kg):
			continue
		var gone: Array[StringName] = []
		for id: String in j.legs:
			var m := members.get(StringName("%s/%s" % [structure_id, id])) as StructureMember
			if m != null and not m.broken:
				gone.append(m.member_id)
		if not gone.is_empty():
			_drop(gone)
	_check_balance()


## He gets up (his brain's doing): his weight comes off.
func leave() -> void:
	_clear_seat()


## The seat point in the world (where his weight sits).
func seat_position() -> Vector3:
	return global_transform * _seat_point


func _on_seated_fell(_conscious: bool) -> void:
	_clear_seat()


func _clear_seat() -> void:
	if seated and is_instance_valid(seated) and seated.is_connected(&"fell", _on_seated_fell):
		seated.disconnect(&"fell", _on_seated_fell)
	seated = null
	_seat_mass = 0.0
	if _seat_member and is_instance_valid(_seat_member):
		_seat_member.extra_load = 0.0
		mark_dirty(_seat_member.member_id)


## The chair's gone from under him: he goes down with it (limp, as any man who loses his footing;
## conscious, his muscles still hold him a moment).
func _unseat() -> void:
	var man := seated
	_clear_seat()
	if man and is_instance_valid(man) and not man.get(&"limp") and man.has_method(&"go_limp"):
		man.call(&"go_limp")
		# Awake, he throws out his arms as he goes (HumanBody.brace; gameplay's).
		if man.has_method(&"brace"):
			man.call(&"brace")



# --- Hinges: doors and lids that open (the Baron's coach, its strongbox; #782) --------------------

## A kit file's "hinges": {name: {"members": [ids], "axis": [[x, y, z], [x, y, z]] (prop space: the
## line it turns about), "open": degrees (signed, about the axis from its first point to its
## second: fully open), "on": [ids] (what its hinges are fixed to: it hangs on them, at any angle,
## and falls with them), "locked_by": [ids] (shut while every one of these is whole, until
## `unlock`ed: a padlock, a hasp; break one and it opens)}}. Its members are turned about the line,
## drawn on their own while it isn't shut.
var _hinge_angle := {}  # name -> degrees open now (absent: shut)
var _unlocked := {}  # name -> true: its key turned


func hinge_names() -> Array:
	return (definition.get("hinges", {}) as Dictionary).keys()


## Shut and held: every member in its "locked_by" whole and no key turned.
func is_locked(hinge: String) -> bool:
	var h: Dictionary = definition.get("hinges", {}).get(hinge, {})
	var by: Array = h.get("locked_by", [])
	if by.is_empty() or _unlocked.has(hinge):
		return false
	for id: String in by:
		var m := _kit_member(id)
		if m == null or m.broken:
			return false
	return true


## The key turned (taken off a guard): it opens from now on.
func unlock(hinge: String) -> void:
	_unlocked[hinge] = true


## How far open, 0 (shut) to 1 (its "open" angle).
func hinge_open(hinge: String) -> float:
	var h: Dictionary = definition.get("hinges", {}).get(hinge, {})
	var full := float(h.get("open", 90.0))
	return float(_hinge_angle.get(hinge, 0.0)) / full if absf(full) > 0.001 else 0.0


## Opens it `amount` of the way (0 shuts it). False if it can't: no such hinge, locked, or the
## prop's gone loose (rubble now, whatever its doors were). What's broken of it stays where it fell.
func open_hinge(hinge: String, amount := 1.0) -> bool:
	var h: Dictionary = definition.get("hinges", {}).get(hinge, {})
	if h.is_empty() or loose or (amount > 0.0 and is_locked(hinge)):
		return false
	var deg := float(h.get("open", 90.0)) * clampf(amount, 0.0, 1.0)
	var a := PropKit.vec(h.axis[0])
	var b := PropKit.vec(h.axis[1])
	var about := Transform3D(Basis(), a) * Transform3D(Basis((b - a).normalized(), deg_to_rad(deg)), Vector3.ZERO) \
			* Transform3D(Basis(), -a)
	var moved := false
	for id: String in h.get("members", []):
		var m := _kit_member(id)
		if m == null or m.broken or not m.has_meta(&"closed"):
			continue
		unbatch(m)
		m.transform = about * (m.get_meta(&"closed") as Transform3D)
		moved = true
	if absf(deg) < 0.001:
		_hinge_angle.erase(hinge)
	else:
		_hinge_angle[hinge] = deg
	if moved:
		infer_supports()
	return true


## Each hinged member hangs on what its hinges are fixed to, whatever its angle (an open door
## touches nothing under it).
func _hang_hinged() -> void:
	var hinges: Dictionary = definition.get("hinges", {})
	for hinge: String in hinges:
		var h: Dictionary = hinges[hinge]
		var axis_mid := (PropKit.vec(h.axis[0]) + PropKit.vec(h.axis[1])) * 0.5
		# Open, it hangs on its hinges alone (its box still touches the sill at the hinge's corner);
		# shut, it stands in its frame as well.
		if _hinge_angle.has(hinge):
			var own := {}
			for id: String in h.get("members", []) + h.get("on", []):
				var k := _kit_member(id)
				if k:
					own[k.member_id] = true
			for id: String in h.get("members", []):
				var m := _kit_member(id)
				if m == null:
					continue
				for s: StringName in m.rests_on().duplicate():
					if not own.has(s):
						m.stop_resting_on(s)
						var o := get_member(s)
						if o:
							o.no_longer_holds(m.member_id)
		for on_id: String in h.get("on", []):
			var o := _kit_member(on_id)
			if o == null:
				continue
			for id: String in h.get("members", []):
				var m := _kit_member(id)
				if m == null or m.rests_on().has(o.member_id):
					continue
				m.rest_on(o, axis_mid, AABB(axis_mid - Vector3.ONE * 0.02, Vector3.ONE * 0.04))


func _kit_member(id: String) -> StructureMember:
	return members.get(StringName("%s/%s" % [structure_id, id]))


# --- Shot apart: a padlock, a trace hook ----------------------------------------------------------

## A member whose kit entry has "shot_breaks": J breaks when a ball strikes it with that much (iron
## isn't carved, so it never splits by `splits_below`: a padlock shot off, a trace hook).
static func _any_bullet_hit(info: Dictionary) -> void:
	var id: StringName = info.get("member_id", &"")
	if id == &"":
		return
	var props: Variant = _by_structure.get(StringName(String(id).get_slice("/", 0)))
	if props == null:
		return
	for p: Variant in props:
		if not is_instance_valid(p):
			continue
		var prop := p as KitProp
		var m := prop.get_member(id)
		if m == null or m.broken or not m.has_meta(&"kit"):
			continue
		var need: Variant = (m.get_meta(&"kit") as Dictionary).get("shot_breaks")
		if need != null and float(info.get("energy_before", 0.0)) >= float(need):
			prop.break_member(m, (info.get("direction", Vector3.ZERO) as Vector3) * 2.0)


# --- What it carries: kit props inside it (the coach's strongbox) ---------------------------------

## A kit file's "carries": [{"id": a kit id, "name", "at": [x, y, z], "yaw": degrees}]: each put in
## as a kit prop of its own, a child of this one, standing on what's under it (the coach's floor):
## it moves with it, and when what it stands on goes it falls, as any kit prop on a floor does.
func _put_in_carried() -> void:
	for c: Dictionary in definition.get("carries", []):
		var nm := String(c.get("name", c.id)).to_pascal_case()
		if has_node(NodePath(nm)):
			continue
		var p := PropKit.spawn(StringName(c.id))
		p.name = nm
		p.position = PropKit.vec(c.get("at", [0, 0, 0]))
		p.rotation.y = deg_to_rad(float(c.get("yaw", 0.0)))
		add_child(p)


## A carried kit prop by its name ("strongbox"), or null.
func carried(nm: String) -> KitProp:
	return get_node_or_null(NodePath(nm.to_pascal_case())) as KitProp
