class_name Structure
extends Node3D
## A building (or boardwalk, trough, rail) made of individual members. Subclasses describe what to
## build in build(); the structure then works out what rests on what (the support graph) from the
## members' positions and kinds.
##
## It stands or falls by StructuralAnalysis: when a member is damaged or broken, the loads are
## worked out again; anything overloaded snaps (in two, where it was weakest) and anything left
## without a load path falls. Members still nailed together fall together as one piece and break
## up when they land hard; falling timber breaks what it lands on. Rubble stays where it ends up.

## Members whose bottom is within this of y = 0 (structure space) rest on the ground.
const GROUND_EPSILON := 0.02
## Members closer than this are in contact (nailed, resting, bolted).
const CONTACT_EPSILON := 0.012

@export var structure_id: StringName = &"structure"
## Seed for any variation in the build (board gaps, tints), so rebuilding is identical.
@export var build_seed := 1
## False for fixtures that hold still whatever happens (test rigs): holes, but no breaking.
@export var collapses := true
## Draw untouched members together: one mesh per material for the whole structure (a building is
## hundreds of boards, and a draw call each, times every shadow pass, was too many for a street
## of them). A member leaves the batch for good the moment anything happens to it (a hole, heat,
## breaking): its own mesh shows again and the batch is rebuilt without it.
@export var batch_meshes := true
## Members drawn in a batch are their bodies alone till something happens to them
## (StructureMember.rest: their mesh and shape nodes out of the tree): a building's or a kit
## prop's hundred members are a hundred nodes, not three hundred (docs/briefs/props-scale.md).
@export var rest_batched := true
## Off for every structure (`-- --no-member-rest`: the bench's before).
static var members_rest := not "--no-member-rest" in OS.get_cmdline_user_args()
## How long it has stood (years): 0 as built. Older, it shows it (BuildingAge: sagging, leaning,
## boards gone and patched, worn steps), the same way every load.
@export var age_years := 0.0

## StringName -> StructureMember
var members := {}

## Its members that are nodes, in build order: all of them, unless some are rows (`sleep`, #2200).
var _order: Array[StructureMember] = []:
	get:
		if sleep != null and sleep.order_stale:
			sleep.fix_order()
		return _order
## Its members going to rows and coming back (StructureSleep; null: it never has). Whatever needs a
## member gets it made again: `get_member`, `get_members`, `member_at`.
var sleep: StructureSleep
## Below this a fallen piece has gone through the ground and is removed (Structure._physics_step).
const LOST_BELOW := -5.0
## Rubble below this (world y) has gone through the ground (a viaduct over a gorge lowers it).
var lost_below := LOST_BELOW
## Each awake piece of rubble is looked at every this many ticks for having gone under the dug
## ground (Ground.rescue, #584).
const RESCUE_TICKS := 15
## A piece of rubble faster than this has been thrown by the physics, not by anything in the game
## (a blast throws at most BlastTuning.max_throw, 25 m/s; a fall from the roof ~12): Sean's
## farmhouse log (#624) had pieces 2.7 km away. It's slowed to this and said once; one gone to a
## non-number is removed (Jolt in a release build doesn't check them).
const RUNAWAY_SPEED := 60.0
static var runaways := 0
## A cut leaves no end shorter than this (m): it goes with the stretch.
const CUT_MIN_PIECE := 0.15
## The stretch a cut tears out flies in pieces about this long (m).
const CUT_CHUNK := 0.3
## Fallen pieces (RigidBody3D), still in the world.
var rubble: Array[RigidBody3D] = []
## What falls loose weighs where its members do (centre of weight and inertia from each member's
## own weight, `_weigh_by_members`), not evenly through its shapes: set on a coach going over (the
## heist, #770), where heavy plates high up decide it.
var mass_by_members := false
## A fallen piece of several members comes apart when it lands hard (`_on_rubble_hit`): a wall's
## boards, a chair. Off for what's built to take a jolt whole (a coach going over, #770: its body
## stays a body, what's struck hard enough still breaks by its own toughness).
var breaks_up := true
var tuning: TimberTuning
## The last analysis of it, kept and brought up to date for what's changed since (start_analysis);
## F3 and tests read it.
var last_analysis: StructuralAnalysis
## Members changed since last_analysis (id -> true): broken, holed, charred, loaded, added, or the
## ground gone from under them. `start_analysis` works these out again, and what their loads reach.
var _dirty := {}
## Members an update works out again without going down to their supports (StructuralAnalysis.
## begin_update's `stop`): empty but while a Trestle's train loads move along its deck.
var closure_stop := {}
## last_analysis is of this support graph (false once the graph is worked out anew).
var _analysis_valid := false
## Analyses carried over and brought up to date (StructuralAnalysis.begin_update); off, every one
## is done from the top (`-- --full-analysis`: the before for the blast-freeze lab, and the check).
static var incremental := not "--full-analysis" in OS.get_cmdline_user_args()
## A settle that has run this long (ms) on one frame hands the rest to the SettleQueue's slices
## (settle_soon): a blast's collapse unfolds over a few frames, not one long one (issue #374).
const SETTLE_FRAME_MS := 6.0
## Under World.deterministic a settle's budget is members analysed, this many a millisecond of it
## (about what a millisecond analyses here: the spec saloon's 5,150 in ~340 ms, measured
## 2026-10-27 by the blast-freeze lab's `bf_analyse`; it was 30, from ~170 ms).
const MEMBERS_A_MS := 15
## A building of more members than this has its first analysis done a slice a frame once it's
## built (the fire's routine look), so the first thing to break it finds one to carry over. A
## smaller one with none yet has it a slice a frame when a blast breaks it (`settle(...,
## first_sliced)`), if it's more than a budgeted settle's frame analyses (Main Street's store had
## its whole first analysis, ~100 ms, on a stick's frame, #538); one break settles it at once (a
## post shot out: the porch comes down on that frame, as test_street's F11 and test_loads ask).
const SLICED_ABOVE := 1500
## A blast's first analysis of a building is done on its frame only if it has no more members than
## this: the rest go a slice a frame. A boardwalk's 57-73 members, their planks on many joists, were
## ~10 ms each here on the street's second stick (~200 µs a member, the estimate's 15 a ms being the
## saloon's), on a frame already well over budget (#538). Not a kit prop's (`blast_first_whole`):
## its push, the tick after, reads what's left of it once the blast's breaking has settled.
const BLAST_FIRST_WHOLE := 24
var blast_first_whole := BLAST_FIRST_WHOLE
## A budgeted settle with more changed members than this waiting (a blast's cuts and panes on top
## of a fire's charring) leaves them all to the SettleQueue's slices, not the frame that broke them.
const SETTLE_DIRTY_NOW := 48
## An analysis in progress with more members than this still to do isn't finished on a budgeted
## settle's frame either.
const SLICE_LEFT := 300
## What falls in one round, at most (members; whole clumps): the rest the next round, so a floor
## of hundreds coming down is a few frames' rubble, not one frame's.
const DROP_PER_ROUND := 40
## What hangs is taken loose this many members a tick by the settle queue (`loosen`) before it falls.
const LOOSEN_A_TICK := 12
## A big clump more at a time, so it's never left hanging longer than this many ticks (the barber's, all
## 2,398 of it at once, was most of a second on one frame; 12 a tick, it hung for three seconds).
const LOOSEN_WITHIN := 40
var _settle_pending := false
var _sound_cooldown := 0.0
var _heard := {}  # what -> the tick it was last heard (first_this_tick)
var _heard_n := {}  # what -> Vector2i(tick, how many so far that tick) (under_this_tick)
## While break_members runs: the cuts' wakes, done together at its end (else null).
var _wakes: Variant = null
## A blast's breaking past its tick's budget (#647: a bundle on Main Street was ~100 ms of cuts on
## its own tick here): what's left, nearest first, broken BREAK_FRAME_MS a tick after, then the
## one settle. [[member, push, cut], ...]; empty when none waits.
var _breaking: Array = []
var _broke_some := false  # (timber among what's broken since the last settle of a blast's)
## Each tick after a blast's: this long (ms) of its breaking (under World.deterministic,
## BROKEN_A_MS members a millisecond of it: a cut is ~0.25 ms here).
const BREAK_FRAME_MS := 12.0
const BROKEN_A_MS := 4
var _rng := RandomNumberGenerator.new()
var _shape_cache := {}
## A batch is one material's members, or a piece of them ([Material, piece]: see BATCH_PIECE).
## Batch -> MeshInstance3D drawing its members.
var _batches := {}
## StructureMember -> the batch it's drawn in.
var _batched := {}
## Batch -> the members in it (the other way round, so a rebuild reads its own, not all).
var _batch_members := {}
## Batch -> its mesh arrays, kept for the shadow mesh (merged off the main thread).
var _batch_arrays := {}
## Batch -> the frame its boards are merged and drawn in, for boards drawn by the material
## library's shader (a mesh with meta `board_frame`, #765): that shader reads each board's own
## axes from the node it's drawn by and its seed and shape from per-vertex channels (CUSTOM0-2),
## so such boards batch only with boards facing the same way, merged in their own frame.
var _batch_axes := {}
var _batch_dirty := {}
## Batch -> the ids of members that have left it since it was last drawn (`unbatch`). Only they come
## out of what draws it, where they are, when that needs none of its other members (#2209: a ball into
## a resting wall made its piece's members again, up to 512 of them, to draw the piece without one
## board): an instanced batch moves its last instances into the board's place (`_inst_less`), a merged
## one with members at rest collapses the board's stretch of vertices (`_merged_less`). Anything else
## (`_batch_whole`: a member added, a look that wants places; a merged piece that's all nodes) is drawn
## again from its list, as before.
var _batch_gone := {}
var _batch_whole := {}
## Instanced batch drawn again since the build -> [its instances as its MultiMesh has them (20 floats
## each), each instance's member's id]. Only these keep a copy: an untouched batch's instances are the
## rendering server's alone.
var _inst_live := {}
## Merged batch with members at rest -> [each member's id in the order its mesh has them (&"" once its
## stretch is collapsed), each one's first vertex (one more entry than members)]: read from its list the
## first time one of them leaves (`_merged_note`).
var _merged_at := {}
## Counted for tests and measures: batches drawn again from every member they have, and members taken
## out of one in place.
static var batch_remakes := 0
static var batch_edits := 0
## Batch -> [segments, role] for boards and strips shared by their shape (PropKit.shared_board,
## shared_strips) drawn by the library shader: drawn as instances of one board a metre each way
## (PropKit.unit_board; #1262), each board's place, size, seed, warp, nails and ground its instance's,
## not their vertices copied into a mesh (11.7 KB a member on the hotel, its batches and their
## shadow's). A piece holds up to INST_PIECE members, near ones together; its node a MultiMeshInstance3D.
var _batch_inst := {}
const INST_PIECE := 512
## Instanced batch -> its boards' boxes for the far lamps' shadow (12 floats a board: a transform
## scaled to the board, a unit box's), and the box round them; one shadow-only MultiMesh of them all.
var _inst_shadow := {}
var _inst_box := {}
var _inst_shadow_node: MultiMeshInstance3D
var _inst_shadow_queued := false
## The instanced batches' shadows joined (#2118): in the sun's splits and every lamp's pass each batch
## cast on its own (the barber's 76, ~600 draws on his front). scan_wood moves a board's vertices by
## its instance's data and three dials alone (`warp_gain`, `joint_close`; `raw_cut` turns its normals),
## so batches of one board shape whose materials agree on those cast as one shadow-only MultiMesh of
## their instances, drawn by one of their own materials: the same vertices, the same shadow. The
## batches draw without casting. A board that leaves its batch has its rows in the copy zeroed the
## frame its own mesh shows (a stale shadow would fake; never a rebuild, #2105's trap); one coming back
## to rest (a door's leaf) is written back; a batch taking a board the copy never had casts its own
## again. Off (`-- --no-wood-shadows`, `join_wood_shadows`): each batch casts its own.
static var wood_shadows := not "--no-wood-shadows" in OS.get_cmdline_user_args()
## Group (String: shape and dials) -> {"node": MultiMeshInstance3D, "buf": its instances (20 floats each, a
## copy kept here: changed in place, sent whole), "box": AABB}.
var _wood_shadows := {}
## Instanced batch -> its group, while the group casts for it (its node casts nothing).
var _wood_group_of := {}
## Joined batch -> its members' rows in its group's buffer, as built: [their instance ids (PackedInt64Array),
## each one's first instance (PackedInt32Array), how many (PackedInt32Array; negative once zeroed)]. (A
## dictionary of a member each was 3.5 MB of the hotel's 15,697.)
var _wood_rows := {}
var _wood_dirty := {}
var _wood_queued := false
var _wood_off := false
## While _batch_all builds: instanced batch -> [its instances' buffer, {member: Vector2i(first, count)}].
var _wood_collect: Variant = null
const WOOD_SHADER := preload("res://src/render/scan_wood.gdshader")
static var _unit_box: BoxMesh
## The shadow mesh (every batch merged) is built on a worker thread, at most every
## SHADOW_REBUILD_GAP: a far lamp's shadow of a fallen board lingers that long at most (it was
## 60 ms on the main thread for the spec saloon, every frame something broke, 2026-10-25).
const SHADOW_REBUILD_GAP := 1.0
## The shadow mesh is made again this long (s) after the first change that asks for it at the soonest.
const SHADOW_FIRST_WAIT := 0.3
var _shadow_timed := false
var _shadow_task := -1
var _shadow_wanted := false
var _shadow_last := -INF
var _shadow_result: Array = []
## One shadow-only mesh of every batched member, for far lamps' shadows alone (Layers.VIS_WALLS):
## the batches are a material each (each wood's board strips, ~45 on the saloon), and a far lamp
## drew all of them in each of its shadow passes. The sun and near lamps still take theirs from
## the batches (from one merged mesh the sun's shadow came out a little different on thin edges
## near the camera).
var _shadow: MeshInstance3D
## Where each batch's vertices sit in the built shadow (`_shadow`, merged of every batch at the build):
## key -> Vector2i(first vertex, how many). A batch drawn again since has its stretch collapsed there
## (`_shadow_zero`) and casts from `_shadow_new`, merged of those batches alone: only they keep their
## arrays (`_batch_arrays`), not the whole building's (#2209: 1 to 2 KB a member, kept for a merge that
## an untouched building never runs again).
var _shadow_ranges := {}
## Batches drawn again (or gone) since the built shadow, their stretch of it still to collapse.
var _shadow_gone := {}
var _shadow_going: Array = []
var _shadow_new: MeshInstance3D
var _by_stack: Array[StructureMember] = []  # see by_stack()
var _show_after := {}  # members unbatched `soon`: shown when their batch is rebuilt
var _hide_after := {}  # members batched after the build (a cut's ends): hidden when their batch has them
var _rebuild_queued := false
var _rebuild_timed := false
var _panes: Array[StructureMember] = []
var _panes_of := -1  # _order.size() when _panes was made
## Every member's box, in its own space, together (`bounds`): made as it's built, kept up to date
## as members are added (a cut's ends), made again when one's taken out (BuildingAge). A blast asks
## it before walking a structure's panes, and a kit prop before its members (#538, round 5).
var _bounds := AABB()
var _bounds_ok := false
var _ground: Ground  # (_dug_ground)
## How far a member may have moved from where it was built (m): a door swung, a board sagged.
const BOUNDS_SPARE := 1.5
var _last_rebuild := -INF
## The fire takes members out of a burning building's batches one at a time; rebuilding a batch
## (every member of that material in the building) each time it did was a long frame.
const BATCH_REBUILD_GAP := 0.5
## Batches are rebuilt until this much of a drawn frame's main thread (ms) is spent, every
## structure's together; the rest wait a frame (a fallen board's copy stands in its batch that frame
## longer: a collapse dirtied a dozen materials a frame, 65 ms, 2026-10-25). It was each structure's
## own 6 ms on each physics tick, 90-163 ms a frame for seconds after a stick under the catch-up
## (Sean's F12 reports, #459); a piece's mesh is now merged on a worker (`_merge_members`) and only
## made into a mesh here.
const BATCH_FRAME_MS := 3.0
## Under World.deterministic, the members rebuilt a frame instead (~25 us each).
const BATCH_FRAME_MEMBERS := 240
static var _batch_frame := -1
static var _batch_frame_us := 0
static var _batch_frame_units := 0
## Batch -> how many times it's been made dirty (a job's result is stale if it's changed since).
var _batch_gen := {}
## The batches being merged on a worker: [[key, gen, members, fire]], their arrays in _batch_out.
var _batch_job: Array = []
var _batch_out: Array = []
var _batch_task := -1
## A material's members are batched in pieces of at most this many, near ones together (in the
## order of 2 m cells along a Morton curve): a ball into one board rebuilt the material's batch for
## the whole building, 683 members of the spec saloon's, ~20 ms on the physics frame every shot
## (Sean's per-shot hitch, #385). A kit prop or a small building's material is one piece still.
const BATCH_PIECE := 64
const BATCH_CELL := 2.0
## The fire's look on its members (FireSystem: scorch and char, the glow of a burning front):
## StructureMember -> Vector2(char_amount, glow). A member still in a batch is drawn charred by
## its batch (#434: a saloon burning whole was 2,500 members each drawn on its own, 18,000 draws):
## a batch with any of them has each vertex's member's place (CUSTOM2) and the char_batch overlay,
## its `looks` that place's. One drawn on its own (broken, holed, cut) has a char_overlay, shared by
## every member whose look is in the same step (CHAR_STEPS, GLOW_STEPS: instance uniforms ran out
## on a town's charred rubble, 4,096 under the Compatibility renderer).
var _fire_look := {}
var _fire_mats := {}  # batch -> its char_batch ShaderMaterial (built with places)
var _looks := {}  # batch (one with places) -> each place's look, as sent
var _slot := {}  # StructureMember in a batch with places -> its place
var _looks_dirty := {}
var _looks_queued := false
const CHAR_BATCH := preload("res://src/fire/char_batch.gdshader")
const CHAR_OVERLAY := preload("res://src/fire/char_overlay.gdshader")
static var _char_overlays := {}  # Vector2i(char step, glow step) -> ShaderMaterial
const CHAR_STEPS := 32
const GLOW_STEPS := 8


func _ready() -> void:
	add_to_group(&"structures")
	# Lost that far below where it stands, if it stands below the town's ground (the valley's widow's
	# pad is 8 m down, G6): the town's, all at or over Y 0, keep LOST_BELOW.
	if lost_below == LOST_BELOW:
		lost_below = minf(LOST_BELOW, global_position.y + LOST_BELOW)
	tuning = StructuralAnalysis.load_tuning()
	rebuild()
	Events.ground_changed.connect(_on_ground_changed)
	if _order.size() > SLICED_ABOVE:
		# A big building's first analysis now, a slice a frame (the fire's routine look), so the
		# first thing to break it finds one to carry over, not every member to work out.
		_first_look.call_deferred()


func _first_look() -> void:
	if not is_inside_tree() or _analysis_valid or (sleep != null and not sleep.whole()):
		return  # (resting: its first analysis when it's whole, TownMemory)
	var q := SettleQueue.find(get_tree())
	if q:
		q.queue_check(self)


## Its first analysis asked for now (TownMemory, once a building that rested unanalysed is whole).
func first_look() -> void:
	if member_count() > SLICED_ABOVE:
		_first_look()


## Has it an analysis to bring up to date (`start_analysis`), or would the next be from the top?
func analysed() -> bool:
	return _analysis_valid and last_analysis != null


func _notification(what: int) -> void:
	# A shadow mesh still building on a worker writes to this object when it's done: not after it's gone.
	if what == NOTIFICATION_PREDELETE and _shadow_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_shadow_task)
		_shadow_task = -1
	# Nor its analysis or its batches on a worker (issue #392: every task of ours waited for before it's freed).
	if what == NOTIFICATION_PREDELETE:
		wait_analysis()
		if _batch_task >= 0:
			WorkerThreadPool.wait_for_task_completion(_batch_task)
			_batch_task = -1


## The ground was dug (Ground, docs/briefs/dig-ground.md): a member standing on it (a post, a sill)
## whose bottom has lost the earth at all its corners and its middle is held up by the ground no
## more, and what stands on it settles.
func _on_ground_changed(area: Rect2) -> void:
	if not is_inside_tree():
		return
	var g := Ground.of(get_tree())
	if g == null:
		return
	# Nowhere near it: every building in the valley walked its members for each edit, ~55 ms a crater
	# (the trestle's landing runs, #1383).
	var c := area.get_center()
	if not may_reach(Vector3(c.x, g.height_at(c.x, c.y), c.y), area.size.length() * 0.5 + g.tuning.earth_depth + 1.0):
		return
	var lost := false
	for m: StructureMember in get_members():
		if not m.grounded or m.broken or m.has_meta(&"held"):
			continue  # (held: by another structure, not the ground)
		var box := m.world_aabb()
		var foot := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		if not area.intersects(foot, true):
			continue
		var held := false
		for p: Vector2 in [foot.position, Vector2(foot.end.x, foot.position.y), foot.end, Vector2(foot.position.x, foot.end.y), foot.get_center()]:
			if g.height_at(p.x, p.y) > box.position.y - g.tuning.undercut:
				held = true
				break
		if not held:
			m.grounded = false
			mark_dirty(m.member_id)
			lost = true
	if lost:
		settle_soon()


func rebuild() -> void:
	if sleep != null:
		sleep.drop()  # (its rows and cells with it: built again, it's whole)
	_clear_batches()
	_fire_look.clear()
	for m: StructureMember in members.values():
		m.free()
	members.clear()
	_order.clear()
	_panes_of = -1
	_bounds_ok = false
	_rng.seed = build_seed
	build()
	BuildingAge.alter(self)  # what the years broke and replaced: the graph is worked out with it
	infer_supports()
	BuildingAge.settle_in(self)  # how it has settled: a look, after the graph
	bounds()  # (now, not on the first blast's frame: ~10 ms for the street's ~10,000 members)
	_before_batch()
	_batch_all()


## Put up again as it was built, what had come off it cleared away (#2154: a hitching rail or a bench set right
## while nobody's looking).
func stand_again() -> void:
	for rb in rubble:
		if is_instance_valid(rb):
			rb.queue_free()
	rubble = []
	rebuild()


## Anything to stand as it will be drawn before the batch is made (a building's doors, #1883).
func _before_batch() -> void:
	pass


## Override: add members with add_member().
func build() -> void:
	pass


func member_count() -> int:
	if sleep != null and sleep.rows != null:
		return members.size() + sleep.asleep_n()  # (nodes and rows: no need of them in order)
	return _order.size()


## The member of that id: made again if it's a row (#2200).
func get_member(id: StringName) -> StructureMember:
	var m: StructureMember = members.get(id)
	if m == null and sleep != null and sleep.asleep_n() > 0:
		return sleep.wake_id(id)
	return m


## Every member, in build order. One with members resting as rows is made whole for it, at once: a long
## frame on a big building (counted: StructureSleep.whole_wakes). Ask for less where less will do:
## `get_member`, `member_at`, `awake_members`, `members_of_kind`.
func get_members() -> Array[StructureMember]:
	if sleep != null and sleep.asleep_n() > 0:
		sleep.wake_all(&"get_members")
	return _order


## Its members that are nodes now, in build order: all of them unless some rest as rows, which nothing
## has happened to (what's hit, cut, charred, moving or held is always a node). Makes none.
func awake_members() -> Array[StructureMember]:
	return _order


## Each member whose id holds `part`, as [id, its box in the structure's space], in build order: read
## from the rows of those resting, none made (the sun's shafts ask for a house's siding every look).
func boxes_with(part: String) -> Array:
	var out: Array = []
	if sleep == null or sleep.asleep_n() == 0:
		for m in _order:
			if String(m.member_id).contains(part):
				out.append([m.member_id, m.structure_aabb()])
		return out
	var rows := sleep.rows
	for row in rows.size():
		var id := rows.ids[row]
		if not String(id).contains(part):
			continue
		if rows.asleep[row] == 1:
			out.append([id, rows.box_of(row)])
		elif members.has(id):
			out.append([id, (members[id] as StructureMember).structure_aabb()])
	for m in sleep.extras:
		if is_instance_valid(m) and String(m.member_id).contains(part):
			out.append([m.member_id, m.structure_aabb()])
	return out


## Make it whole now if some of it rests as rows (a blast in reach: it breaks what the physics finds,
## in the order it finds them).
func wake_whole(why: StringName) -> void:
	if sleep != null and sleep.asleep_n() > 0:
		sleep.wake_all(why)


func members_of_kind(kind: StringName) -> Array[StructureMember]:
	if sleep != null and sleep.asleep_n() > 0:
		for row in sleep.rows.asleep_of_kind(kind):
			sleep.wake_row(row)
	return _order.filter(func(m: StructureMember) -> bool: return m.kind == kind)


## The member a query hit (`collider`, and its `shape`): the collider itself, or, where that's a cell
## standing for members resting as rows (StructureCell), that shape's member made again. What isn't a
## member comes back as it is.
static func member_at(collider: Object, shape: int) -> Object:
	if collider is StructureCell:
		var c := collider as StructureCell
		var m := c.structure.sleep.wake_row(c.row_at(shape)) if c.structure != null and c.structure.sleep != null else null
		return m if m != null else collider
	return collider


## As `member_at` for what hit without saying which shape (a body's `body_entered`): the resting member
## nearest `at` (world).
static func member_near(collider: Object, at: Vector3) -> Object:
	if collider is StructureCell:
		var c := collider as StructureCell
		if c.structure == null or c.structure.sleep == null or c.structure.sleep.rows == null:
			return collider
		var m := c.structure.sleep.wake_row(c.row_near(at, c.structure.sleep.rows))
		return m if m != null else collider
	return collider


## A query's hit (a ray's or a shape's dictionary) with its collider the member, where it found a
## resting one's cell: `member_at` on it, in place. Returns it.
static func resolve(hit: Dictionary) -> Dictionary:
	var c: Variant = hit.get("collider")
	if c is StructureCell:
		var m := member_at(c, int(hit.get("shape", -1)))
		if m is StructureMember:
			# (the hit is the member's now, its body's id too: a caller that carries on past it leaves
			# out the one board, not the cell's every board)
			hit["collider"] = m
			hit["collider_id"] = m.get_instance_id()
			hit["rid"] = (m as StructureMember).get_rid()
			hit["shape"] = 0
	elif c is StructureMember:
		var s := (c as StructureMember).get_parent() as Structure
		if s != null and s.sleep != null:
			s.sleep.note_touched(c)  # (what a light looks at stays a node: it looks there every time)
	return hit


## A query's hit for something that only looks (a room's light): where it found a resting member's cell,
## the row it rests as too, for the looker to read (#2262: no member is made): `rows` (the MemberRows),
## `row` and `structure`; its collider is still the cell. A member that's a node is as the ray found it,
## and stays one a while. Returns it.
static func look(hit: Dictionary) -> Dictionary:
	var c: Variant = hit.get("collider")
	if c is StructureCell:
		var cell := c as StructureCell
		var sl := cell.structure.sleep if cell.structure != null else null
		var row := cell.row_at(int(hit.get("shape", -1)))
		if row < 0 or sl == null or sl.rows == null:
			return hit
		if sl.rows.asleep[row] == 0:
			c = sl.wake_row(row)  # (a node already, its cell not gone yet: it's the member's)
			if c != null:
				hit["collider"] = c
				hit["rid"] = (c as StructureMember).get_rid()
		else:
			sl.note_looked(row)
			hit["structure"] = cell.structure
			hit["rows"] = sl.rows
			hit["row"] = row
	if c is StructureMember:
		var s := (c as StructureMember).get_parent() as Structure
		if s != null and s.sleep != null:
			s.sleep.note_touched(c)
	return hit


## The body to leave out to carry on past a `look`'s hit: the one board's, not its cell's every board
## (it's made a node for it: the few boards a ray goes on past, a counter under a window).
static func body_of(hit: Dictionary) -> RID:
	if hit.has("row") and is_instance_valid(hit.structure):
		var m := (hit.structure as Structure).sleep.wake_row(hit.row)
		if m != null:
			return m.get_rid()
	return hit.rid


## The kind and wood of what a query hit, where it's a member or a resting one's cell (no member is
## made: a footstep's sound, a look at what's underfoot); [&"", &""] for anything else.
static func surface_at(collider: Object, shape: int) -> Array[StringName]:
	if collider is StructureMember:
		return [(collider as StructureMember).kind, (collider as StructureMember).drawn_wood()]
	if collider is StructureCell:
		var c := collider as StructureCell
		var row := c.row_at(shape)
		if row >= 0 and c.structure != null and c.structure.sleep != null and c.structure.sleep.rows != null:
			return [c.structure.sleep.rows.kind_of(row), c.structure.sleep.rows.drawn_wood_of(row)]
	return [&"", &""]


## Nothing of it is breaking, settling, burning or being drawn again, and its last analysis is done:
## it may rest (TownMemory).
func quiet() -> bool:
	return unquiet() == &""


## What it's still doing (`quiet`'s reason, for a measure's table); &"" when nothing.
func unquiet() -> StringName:
	if _settle_pending or not _breaking.is_empty():
		return &"breaking"
	if not _dirty.is_empty():
		return &"changed members to settle"
	if not _batch_dirty.is_empty() or _batch_task >= 0 or not _show_after.is_empty() or not _hide_after.is_empty():
		return &"batches being drawn again"
	if not _fire_look.is_empty():
		return &"fire"
	if _letting_go > 0:
		return &"letting its analysis's records go"
	if last_analysis != null and (last_analysis.busy() or last_analysis.left() > 0):
		return &"analysis running"
	if is_inside_tree():
		var q := SettleQueue.find(get_tree())
		if q != null and q.has(self):
			return &"in the settle queue"
	return &""


## Every member's box together, in its own space (nothing yet: an empty box).
func bounds() -> AABB:
	if not _bounds_ok:
		_bounds = AABB()
		var first := true
		for m in _order:
			var box := m.transform * AABB(-m.size * 0.5, m.size)
			_bounds = box if first else _bounds.merge(box)
			first = false
		if sleep != null and sleep.asleep_n() > 0:
			for row in sleep.rows.size():
				if sleep.rows.asleep[row] == 1:
					_bounds = sleep.rows.box_of(row) if first else _bounds.merge(sleep.rows.box_of(row))
					first = false
		_bounds_ok = true
	return _bounds


## Whether any member could come within `radius` of `at` (world): its bounds that near. A scaled
## structure says yes (its own space isn't the world's in metres).
func may_reach(at: Vector3, radius: float) -> bool:
	if member_count() == 0:
		return false
	var b := bounds()
	var basis := global_basis
	if not basis.is_conformal() or absf(basis.x.length() - 1.0) > 1e-3:
		return true
	var local := global_transform.affine_inverse() * at
	# (With room to spare: a member moved since, a door swung, a board sagged, stays in.)
	return local.clamp(b.position, b.end).distance_to(local) <= radius + BOUNDS_SPARE


## How far `at` (world) is from its bounds, its members as built (0 inside, or scaled).
func bounds_distance(at: Vector3) -> float:
	if member_count() == 0:
		return INF
	var b := bounds()
	var basis := global_basis
	if not basis.is_conformal() or absf(basis.x.length() - 1.0) > 1e-3:
		return 0.0
	var local := global_transform.affine_inverse() * at
	return local.clamp(b.position, b.end).distance_to(local)


## Its panes, kept (a blast looks at glass much further out than at timber: Blast.gather).
func panes() -> Array[StructureMember]:
	if _panes_of != member_count():
		_panes = members_of_kind(&"glass")  # (a pane is never a row: none made for this)
		_panes_of = member_count()
	return _panes


## Add one member: an axis-aligned box of `size` centred at `center` (structure space),
## optionally rotated by `basis`. `id_path` is local to this structure, e.g. "front/stud/03".
func add_member(id_path: String, kind: StringName, wood: StringName, size: Vector3, center: Vector3, basis := Basis()) -> StructureMember:
	var id := StringName("%s/%s" % [structure_id, id_path])
	assert(not members.has(id), "Duplicate member id %s" % id)
	var m := StructureMember.new()
	m.name = id_path.validate_node_name().replace("/", "_")
	m.member_id = id
	m.kind = kind
	m.wood = wood
	m.size = size
	m.transform = Transform3D(basis, center)

	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	mi.material_override = WoodMaterials.get_material(wood, hash(id))
	m.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = _box_shape(size)
	m.add_child(cs)

	add_child(m)
	m.pieces = [[mi, cs]]
	members[id] = m
	_order.append(m)
	if sleep != null:
		sleep.note_added(m)
	if _bounds_ok:
		_bounds = _bounds.merge(m.transform * AABB(-size * 0.5, size))
	if _panes_of == member_count() - 1:
		# Kept up to date (a cut's ends made every blast re-filter all of them: #538).
		_panes_of = member_count()
		if kind == &"glass":
			_panes.append(m)
	return m


## Take a member out again before the support graph is worked out (BuildingAge: a board long gone).
func remove_built(m: StructureMember) -> void:
	wake_whole(&"remove_built")
	invalidate_analysis()
	if _batched.has(m):
		_wood_zero(m, _batched[m])
	members.erase(m.member_id)
	_order.erase(m)
	_panes_of = -1
	_bounds_ok = false
	m.free()


## Work out supports from geometry: a member rests on every lower-tier member it touches.
func infer_supports() -> void:
	infer_from_geometry()


## The support graph from the members' boxes (Structure's and SpecBuilding's, #1239). A member
## touches every member whose box its own (grown by CONTACT_EPSILON) overlaps, and rests on each one
## of those in a lower tier (`_tier`), or of its own tier lying wholly beneath it: the same kind only
## where `_stacks_by_kind` (timbers in a pile; a pane on its sash's trim, #826). Each member, in build
## order, takes its neighbours in build order too, so `rests_on`, `touches` and `holds_up`
## come out in exactly the order trying every pair did (StructuralAnalysis, the settle and the blast
## read them in order). The pairs come from a sweep over the boxes (`near_lists`); the rules are
## tested here, per pair, from each member's tier and kind worked out once.
var support_graph: SupportGraph  ## the packed graph it leaves (each member's row its `_links`, #2121)


func infer_from_geometry() -> void:
	wake_whole(&"supports")
	invalidate_analysis()
	_by_stack.clear()
	var n := _order.size()
	var boxes: Array[AABB] = []
	boxes.resize(n)
	var tiers := PackedInt32Array()
	tiers.resize(n)
	var kinds: Array[StringName] = []
	kinds.resize(n)
	var ids: Array[StringName] = []
	ids.resize(n)
	var tilted := PackedByteArray()
	tilted.resize(n)
	var obbs: Array[PackedVector3Array] = []
	obbs.resize(n)
	for i in n:
		var m := _order[i]
		boxes[i] = m.structure_aabb()
		tiers[i] = _tier(m)
		kinds[i] = m.kind
		ids[i] = m.member_id
		tilted[i] = 1 if _tilted_test and _tilted(m) else 0
		if _tilted_test:
			obbs[i] = _obb(m)
	var near := near_lists(boxes, CONTACT_EPSILON)
	var eps := CONTACT_EPSILON
	var by_kind := _stacks_by_kind
	var g := SupportGraph.new()
	var touch := PackedInt32Array()
	var rest := PackedInt32Array()
	var contacts := PackedVector3Array()
	g.touch_at.resize(n + 1)
	g.rest_at.resize(n + 1)
	for i in n:
		var m := _order[i]
		m.clear_links()
		m.forget_analysis()
		var box := boxes[i]
		_place_in_stack(m, box)
		var grown := box.grow(eps)
		var tier := tiers[i]
		var kind := kinds[i]
		var top := box.position.y + eps
		var under := box.position.y - eps
		for j in near[i]:
			var other_box := boxes[j]
			if not grown.intersects(other_box):
				continue
			# In a common-rafter roof a tilted member's box is far bigger than it is (a rafter's
			# spans the loft): it touches only what its oriented box truly meets.
			if (tilted[i] or tilted[j]) and not _obbs_meet(obbs[i], obbs[j]):
				continue
			touch.append(j)
			var other_tier := tiers[j]
			if other_tier < tier or (other_tier == tier and other_box.end.y <= top and other_box.position.y < under \
					and (not by_kind or _same_stack(kind, kinds[j]))):
				rest.append(j)
				var contact := grown.intersection(other_box)
				contacts.append(contact.position)
				contacts.append(contact.size)
		g.touch_at[i + 1] = touch.size()
		g.rest_at[i + 1] = rest.size()
	g.touch = touch
	g.rest = rest
	g.boxes = contacts
	g.close(ids)
	support_graph = g
	for i in n:
		_order[i]._links = i


## One pair of infer_from_geometry's (the same rules, for `_relink`'s few): `m` notes the touch, and
## rests on `other` if that's a lower tier, or its own tier wholly beneath it.
func _link(m: StructureMember, box: AABB, other: StructureMember, other_box: AABB) -> void:
	var grown := box.grow(CONTACT_EPSILON)
	if not grown.intersects(other_box):
		return
	if _tilted_test and (_tilted(m) or _tilted(other)) and not _boxes_meet(m, other):
		return
	m.note_touch(other.member_id)
	var tier := _tier(m)
	var other_tier := _tier(other)
	if other_tier < tier or (other_tier == tier and other_box.end.y <= box.position.y + CONTACT_EPSILON \
			and other_box.position.y < box.position.y - CONTACT_EPSILON \
			and (not _stacks_by_kind or _same_stack(m.kind, other.kind))):
		var contact := grown.intersection(other_box)
		m.rest_on(other, contact.get_center(), contact)


## Where kinds stack only on their own (`_stacks_by_kind`): a pane rests on its sash's rail and bars
## as one trim on another (SashWindow, #826).
static func _same_stack(kind: StringName, other_kind: StringName) -> bool:
	return other_kind == kind or (kind == &"glass" and other_kind == &"trim")


## A member's rung on the support ladder (StructureMember's tiers; SpecBuilding adds its bands).
func _tier(m: StructureMember) -> int:
	return StructureMember.tier_of(m.kind)


## Whether a member rests on one of its own tier beneath it only when they're the same kind.
var _stacks_by_kind := false
## Whether tilted members touch only what their oriented boxes meet (SpecBuilding's rafters).
var _tilted_test := false


static func _tilted(m: StructureMember) -> bool:
	var b := m.transform.basis
	return absf(b.x.y) > 0.01 or absf(b.y.x) > 0.01 or absf(b.y.z) > 0.01 or absf(b.z.y) > 0.01


## Whether two members' oriented boxes overlap (within the contact distance), by the separating
## axes of both boxes' faces (6 of the 15: enough for timber meeting timber).
static func _boxes_meet(a: StructureMember, b: StructureMember) -> bool:
	var fa := _obb(a)
	var fb := _obb(b)
	return _obbs_meet(fa, fb)


## A member's oriented box for `_obbs_meet`: its three axes (unit), its half size with and without
## the contact distance, its centre (structure space).
static func _obb(m: StructureMember) -> PackedVector3Array:
	var t := m.transform
	return PackedVector3Array([t.basis[0].normalized(), t.basis[1].normalized(), t.basis[2].normalized(),
			m.size * 0.5 + Vector3.ONE * CONTACT_EPSILON, m.size * 0.5, t.origin])


static func _obbs_meet(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	var d := b[5] - a[5]
	# a's faces, a grown by the contact distance; then b's, b grown.
	for k in 2:
		var p := a if k == 0 else b
		var q := b if k == 0 else a
		var h1 := p[3]
		var h2 := q[4]
		for i in 3:
			var ax := p[i]
			var r2 := absf(ax.dot(q[0])) * h2.x + absf(ax.dot(q[1])) * h2.y + absf(ax.dot(q[2])) * h2.z
			if absf(ax.dot(d)) > h1[i] + r2:
				return false
	return true


## For each box, the others (their indices, ascending) whose box comes within `reach` of it: every
## pair `box.grow(reach).intersects(other)` holds for, and perhaps a few that miss by a hair (the
## caller tests each). The native plugin's `BoxPairs` when it's there; else a sweep in script.
## Neither keeps a box as its own neighbour.
static func near_lists(boxes: Array[AABB], reach: float) -> Array[PackedInt32Array]:
	var n := boxes.size()
	# (A little over the reach, so float rounding never drops a pair the exact test would keep.)
	var slack := reach + 0.001
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	lo.resize(n)
	hi.resize(n)
	for i in n:
		lo[i] = boxes[i].position
		hi[i] = boxes[i].end
	if native_pairs and n > 1:
		var core: Object = ClassDB.instantiate(&"BoxPairs")
		var flat: PackedInt32Array = core.near(lo, hi, slack)
		var lists: Array[PackedInt32Array] = []
		lists.resize(n)
		# `flat` is CSR: n + 1 offsets, then the neighbours.
		for i in n:
			lists[i] = flat.slice(n + 1 + flat[i], n + 1 + flat[i + 1])
		return lists
	return _near_lists_script(lo, hi, slack)


## Whether `near_lists` uses the native plugin (tests turn it off to check the script's sweep).
static var native_pairs := ClassDB.class_exists(&"BoxPairs")


## The script's sweep: the boxes sorted along the axis they overlap least on, each one paired with
## those after it that start before it ends there, then checked on the other two axes.
static func _near_lists_script(lo: PackedVector3Array, hi: PackedVector3Array, slack: float) -> Array[PackedInt32Array]:
	var n := lo.size()
	var lists: Array[PackedInt32Array] = []
	lists.resize(n)
	if n == 0:
		return lists
	var axis := _sweep_axis(lo, hi)
	var b := (axis + 1) % 3
	var c := (axis + 2) % 3
	var keys: Array[Vector2] = []
	keys.resize(n)
	for i in n:
		keys[i] = Vector2(lo[i][axis], i)
	keys.sort()
	var order := PackedInt32Array()
	order.resize(n)
	var a0 := PackedFloat64Array()
	a0.resize(n)
	for k in n:
		order[k] = int(keys[k].y)
		a0[k] = lo[order[k]][axis]
	for k in n:
		var i := order[k]
		var li := lo[i]
		var hi_i := hi[i]
		var stop := hi_i[axis] + slack
		var bl := li[b] - slack
		var bh := hi_i[b] + slack
		var cl := li[c] - slack
		var ch := hi_i[c] + slack
		for q in range(k + 1, n):
			if a0[q] > stop:
				break
			var j := order[q]
			var lj := lo[j]
			var hj := hi[j]
			if lj[b] <= bh and hj[b] >= bl and lj[c] <= ch and hj[c] >= cl:
				lists[i].append(j)
				lists[j].append(i)
	for i in n:
		lists[i].sort()
	return lists


## The axis the boxes overlap least along: their summed lengths over the whole span, smallest.
static func _sweep_axis(lo: PackedVector3Array, hi: PackedVector3Array) -> int:
	var sum := Vector3.ZERO
	var mn := lo[0]
	var mx := hi[0]
	for i in lo.size():
		sum += hi[i] - lo[i]
		mn = mn.min(lo[i])
		mx = mx.max(hi[i])
	var span := (mx - mn).max(Vector3.ONE * 0.001)
	var d := sum / span
	return 0 if d.x <= d.y and d.x <= d.z else (1 if d.y <= d.z else 2)


## Where a member sits in the stack (its tier, then its height), and whether it's on the ground.
func _place_in_stack(m: StructureMember, box: AABB) -> void:
	var tier := StructureMember.tier_of(m.kind)
	m.grounded = tier <= 1 and box.position.y <= GROUND_EPSILON
	m.stack_key = tier * 100.0 + box.position.y


## True if a chain of supports leads from this member down to the ground.
func has_load_path(id: StringName, broken := {}) -> bool:
	return not id in members_without_load_path(broken)


## Every member that would fall if the members in `broken` (id -> true) were gone. Supports
## always come earlier in stack order (lower tier, or the same kind lower down), so one pass
## settles it.
func members_without_load_path(broken := {}) -> Array[StringName]:
	var sorted := by_stack()
	var falling: Array[StringName] = []
	# Who's held, by its row in the support graph (nearly every member's links are the graph's own: its
	# supports read as rows, no list of names made; #2324: the names were 28 ms of saloon B's 43 of
	# setting-up), and by name for one with links of its own (a cut's ends, a hinged lid).
	var g := support_graph
	var held_row := PackedByteArray()
	if g != null:
		held_row.resize(g.ids.size())
	var held_own := {}
	var none_own := true
	var none_broken := broken.is_empty()
	for m: StructureMember in sorted:
		if not none_broken and broken.has(m.member_id):
			continue
		var ok := m.grounded
		var links: Variant = m._links
		if links is int:
			var row: int = links
			if not ok:
				for k in range(g.rest_at[row], g.rest_at[row + 1]):
					var j := g.rest[k]
					if held_row[j] == 1 or (not none_own and held_own.has(g.ids[j])):
						ok = true
						break
			if ok:
				held_row[row] = 1
			else:
				falling.append(m.member_id)
			continue
		if not ok:
			for s in m.rests_on():
				var sm: StructureMember = members.get(s)
				if held_own.has(s) or (sm != null and sm._links is int and held_row[sm._links] == 1):
					ok = true
					break
		if ok:
			held_own[m.member_id] = true
			none_own = false
		else:
			falling.append(m.member_id)
	return falling


## The members bottom-up (stack order, which never changes once built): sorted once, kept.
func by_stack() -> Array[StructureMember]:
	wake_whole(&"by_stack")
	if _by_stack.size() != _order.size():
		_by_stack = _order.duplicate()
		_by_stack.sort_custom(func(a: StructureMember, b: StructureMember) -> bool: return a.stack_key < b.stack_key)
	return _by_stack


# --- Drawing members together ---------------------------------------------------------------------

func _batch_all() -> void:
	_clear_batches()
	if not batch_meshes:
		for m in _order:
			if m.resting() or m.get_child_count() > 0:
				m.own_mesh()  # (drawn on its own: its own mesh, #1246)
		return
	var groups := {}
	for m in _order:
		var mi := m.drawn_node()
		# Glass stays its own (see-through, no shadow); so does anything already hidden (a sign
		# member under its painted board) or drawn its own way.
		if mi == null or not mi.visible or m.kind == &"glass" or mi.material_override == null \
				or mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or mi.material_overlay != null:
			PropKit.own_board(mi)
			continue
		var mat := mi.material_override
		var gk: Variant = mat
		var ig: Variant = _inst_group(m)
		var frame: Variant = null if ig != null else _frame_of(m, mi)
		if ig != null:
			gk = [mat, &"inst", ig[0], ig[1]]
		elif frame != null:
			gk = [mat, var_to_str(frame)]
		if not groups.has(gk):
			groups[gk] = []
		(groups[gk] as Array).append(m)
		mi.visible = false
	var next := {}
	for gk in groups:
		var mat: Material = gk[0] if gk is Array else gk
		var inst: bool = gk is Array and gk.size() == 4
		var pieces := _batch_pieces(groups[gk], INST_PIECE if inst else BATCH_PIECE)
		for i in pieces.size():
			var key := [mat, int(next.get(mat, 0))]
			next[mat] = int(next.get(mat, 0)) + 1
			_batch_members[key] = pieces[i]
			if inst:
				_batch_inst[key] = [gk[2], gk[3]]
			elif gk is Array:
				_batch_axes[key] = str_to_var(gk[1])
			for m: StructureMember in pieces[i]:
				_batched[m] = key
	# Unbatched members (holed, burning) are walls to a far lamp too (OilLamp).
	for m in _order:
		var own := m.get_child(0) as MeshInstance3D
		if own:
			own.layers |= Layers.VIS_WALLS
	_wood_collect = {}
	for key in _batch_members:
		_build_batch(key)
	_join_wood_shadows()
	_build_shadow()
	_set_inst_shadow()
	if rest_batched and members_rest:
		for m: StructureMember in _batched:
			m.rest(_frees_rest_nodes(), _batch_inst.has(_batched[m]))


## One material's members in pieces of at most BATCH_PIECE, each piece near together: sorted by
## their 2 m cell's place on a Morton curve (then as built), and cut in runs.
static func _batch_pieces(members: Array, piece := BATCH_PIECE) -> Array:
	if members.size() <= piece:
		return [members]
	var low := Vector3.INF
	for m: StructureMember in members:
		low = low.min(m.transform.origin)
	var keyed: Array = []
	for i in members.size():
		var c := ((members[i] as StructureMember).transform.origin - low) / BATCH_CELL
		keyed.append([_morton(int(c.x), int(c.y), int(c.z)), i])
	keyed.sort()  # (by cell, then the order they were built in: the same every time)
	var out: Array = []
	var n := ceili(members.size() / float(piece))
	var each := ceili(members.size() / float(n))  # even pieces, not 64, 64, ..., 3
	for k in range(0, keyed.size(), each):
		out.append(keyed.slice(k, k + each).map(func(e: Array) -> StructureMember: return members[e[1]]))
	return out


## Three cell indices (each under 1024) interleaved bit by bit: near cells, near numbers.
static func _morton(x: int, y: int, z: int) -> int:
	var out := 0
	for b in 10:
		out |= ((x >> b) & 1) << (3 * b) | ((y >> b) & 1) << (3 * b + 1) | ((z >> b) & 1) << (3 * b + 2)
	return out


func _build_batch(key: Array) -> void:
	var list: Array = _batch_members.get(key, [])
	if _batch_inst.has(key):
		_apply_instances(key, list)
		return
	var fire := _any_fire(list)
	if list.is_empty():
		_apply_batch(key, list, [], false)
		return
	if _batch_axes.has(key):
		var inputs: Variant = _member_inputs(list, _batch_axes[key])
		if inputs != null:
			_apply_batch(key, list, _merge_members(inputs, false), false, inputs)
			return
	var st := SurfaceTool.new()
	var counts := PackedInt32Array()
	for m: StructureMember in list:
		var mi := m.drawn_node()
		PropKit.own_board(mi)  # (append_from takes the mesh as it is: a shared board's own first, #1246)
		st.append_from(mi.mesh, 0, m.transform * mi.transform)
		if fire:
			counts.append(mi.mesh.surface_get_array_len(0))
	var arrays := st.commit_to_arrays()
	if fire:
		var places := _places(arrays, counts)
		if places.is_empty():
			fire = false
		else:
			arrays[Mesh.ARRAY_CUSTOM2] = places
	_apply_batch(key, list, arrays, fire)


func _any_fire(list: Array) -> bool:
	for m: StructureMember in list:
		if _fire_look.has(m):
			return true
	return false


## A batch's mesh made from its arrays (worked out here or on a worker) for `list`, its members as
## they were then; nothing left of it if `list` is empty.
func _apply_batch(key: Array, list: Array, arrays: Array, fire: bool, inputs: Variant = null) -> void:
	var mat: Material = key[0]
	var old: MeshInstance3D = _batches.get(key)
	_merged_at.erase(key)  # (a new mesh: where its members' vertices are is read again when it's wanted)
	if _shadow_ranges.has(key):
		_shadow_gone[key] = true
	if list.is_empty() or arrays.is_empty():
		if old:
			old.queue_free()
		_batches.erase(key)
		_batch_arrays.erase(key)
		_batch_axes.erase(key)
		_fire_mats.erase(key)
		_looks.erase(key)
		return
	var flags := 0
	var frame: Variant = _batch_axes.get(key)
	if frame != null:
		fire = false  # (its CUSTOM2 is the boards': the char is drawn on members out of the batch)
		for c in 3:
			if arrays[Mesh.ARRAY_CUSTOM0 + c] != null:
				flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	elif fire:
		flags = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
	# What the shadow is merged from (`_merge_batches`): a board batch's members' own arrays (shared by
	# shape) and where each sits, not a copy of its vertices (#1259: the copies were ~4 KB a member).
	_batch_arrays[key] = _shadow_part(arrays) if frame == null or inputs == null else _shadow_source(inputs, frame)
	var mesh := shared_mesh(arrays, flags) if shares_meshes() else null
	if mesh == null:
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	if old == null:
		old = MeshInstance3D.new()
		old.name = "Batch"
		old.material_override = mat
		if mat.has_meta(&"no_shadow"):  # (#2305, art's: a front's drawn joinery, SpecBuilding._lib_material)
			old.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(old, false, Node.INTERNAL_MODE_BACK)
		_batches[key] = old
	old.mesh = mesh
	old.transform = Transform3D(frame as Basis, Vector3.ZERO) if frame != null else Transform3D()
	if fire:
		if not _fire_mats.has(key):
			var cm := ShaderMaterial.new()
			cm.shader = CHAR_BATCH
			cm.set_shader_parameter(&"texels_per_meter", PixelArt.texels_per_meter)
			_fire_mats[key] = cm
		var looks := PackedVector2Array()
		looks.resize(BATCH_PIECE)
		for i in list.size():
			if _batched.get(list[i]) == key:  # (not one unbatched since the job began)
				_slot[list[i]] = i
			looks[i] = _fire_look.get(list[i], Vector2.ZERO)
		_looks[key] = looks
		old.material_overlay = _fire_mats[key]
		(_fire_mats[key] as ShaderMaterial).set_shader_parameter(&"looks", looks)
	else:
		_fire_mats.erase(key)
		_looks.erase(key)
		old.material_overlay = null


## Each vertex's member's place in the batch (CUSTOM2.x), from how many vertices each member's mesh
## gave it; empty if the batch's vertices aren't those (they always are: append_from keeps them).
static func _places(arrays: Array, counts: PackedInt32Array) -> PackedFloat32Array:
	var n: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var places := PackedFloat32Array()
	places.resize(n)
	var at := 0
	for i in counts.size():
		if at + counts[i] > n:
			push_warning("Structure: a batch's vertices aren't its members' (%d > %d)" % [at + counts[i], n])
			return PackedFloat32Array()
		for v in range(at, at + counts[i]):
			places[v] = float(i)
		at += counts[i]
	if at != n:
		push_warning("Structure: a batch's vertices aren't its members' (%d of %d)" % [at, n])
		return PackedFloat32Array()
	return places


## The fire's look on a member (FireSystem: `char_amount` 0 sound to 1 charred through, `glow` its
## burning front's, 0 when out): drawn by its batch while it's in one, else over its own meshes.
func show_fire(m: StructureMember, char_amount: float, glow: float) -> void:
	var v := Vector2(snappedf(char_amount, 0.01), snappedf(glow, 0.01))
	if _fire_look.has(m) and _fire_look[m] == v:
		return
	_fire_look[m] = v
	var key: Variant = _batched.get(m)
	if key == null:
		_own_fire_look(m)
	elif not _fire_mats.has(key):
		# Its batch was drawn without places: again, with them (a piece of 64 members at most).
		_dirty_batch(key)
		if not _rebuild_queued:
			_rebuild_queued = true
			_rebuild_dirty_batches.call_deferred()
	else:
		var looks: PackedVector2Array = _looks[key]
		looks[_slot[m]] = v
		_looks[key] = looks
		if not _looks_dirty.has(key):
			_looks_dirty[key] = true
			if not _looks_queued:
				_looks_queued = true
				_send_dirty_looks.call_deferred()


func has_fire_look(m: StructureMember) -> bool:
	return _fire_look.has(m)


func fire_look(m: StructureMember) -> Vector2:
	return _fire_look.get(m, Vector2.ZERO)


## The batches whose looks changed this frame send them, once each.
func _send_dirty_looks() -> void:
	var t := Prof.start()
	_looks_queued = false
	for key: Array in _looks_dirty:
		if _fire_mats.has(key):
			(_fire_mats[key] as ShaderMaterial).set_shader_parameter(&"looks", _looks[key])
	_looks_dirty.clear()
	Prof.stop(&"char_looks", t)


## A member drawn on its own: the char overlay of its look's step over each of its meshes.
func _own_fire_look(m: StructureMember) -> void:
	if not _fire_look.has(m):
		return
	RubbleRest.touch(m)
	var mat := char_material(_fire_look[m])
	for p: Array in m.pieces:
		if not is_instance_valid(p[0]):
			continue
		var mi := p[0] as MeshInstance3D
		if mi and mi.material_overlay != mat:
			mi.material_overlay = mat


## The char overlay for a look (char_amount, glow), its step's: made once and shared.
static func char_material(look: Vector2) -> ShaderMaterial:
	var step := Vector2i(roundi(clampf(look.x, 0.0, 1.0) * CHAR_STEPS), roundi(clampf(look.y, 0.0, 1.0) * GLOW_STEPS))
	if look.y > 0.0:
		step.y = maxi(step.y, 1)  # alight: some glow, however little
	var mat: ShaderMaterial = _char_overlays.get(step)
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = CHAR_OVERLAY
		mat.set_shader_parameter(&"texels_per_meter", PixelArt.texels_per_meter)
		mat.set_shader_parameter(&"char_amount", float(step.x) / CHAR_STEPS)
		mat.set_shader_parameter(&"glow", float(step.y) / GLOW_STEPS)
		_char_overlays[step] = mat
	return mat


## Draw this member on its own from now on (something's happened to it). `soon` (the fire's
## heating, a member at a time all over a burning building): its batch is rebuilt without it at
## most every BATCH_REBUILD_GAP, and it's shown then, not drawn twice meanwhile. `aside`: its nodes
## left aside if it's resting (they're taken for a body of its own next: StructureMember.take_parts).
func unbatch(m: StructureMember, soon := false, aside := false) -> void:
	RubbleRest.touch(m)  # (its pieces lying at rest in a cell are their bodies' own again)
	if m.resting() or m.get_child_count() > 0:
		m.own_mesh()  # (drawn on its own from now: its own mesh, not its shape's, #1246; before its nodes go back in)
	if not aside:
		m.realise()
	if not _batched.has(m):
		return
	var key: Array = _batched[m]
	_batched.erase(m)
	_slot.erase(m)
	_hide_after.erase(m)
	var list := _batch_members.get(key, []) as Array
	_merged_note(key, list)  # (where each member's vertices are, before the list closes up)
	list.erase(m)
	_batch_less(key, m.member_id)
	_own_fire_look(m)  # charred, it stays charred
	var mi := m.drawn_node()
	if not soon:
		_wood_zero(m, key)  # (its own mesh casts from now; `soon`: when it's shown, _show_rebuilt)
	if soon:
		_show_after[m] = key
		if not _rebuild_timed and not _rebuild_queued and is_inside_tree():
			_rebuild_timed = true
			var wait := maxf(_last_rebuild + BATCH_REBUILD_GAP - World.now(), 0.0)
			get_tree().create_timer(wait, true, true).timeout.connect(_rebuild_dirty_batches)
		return
	if mi:
		mi.visible = true
	if not _rebuild_queued:
		_rebuild_queued = true
		_rebuild_dirty_batches.call_deferred()


## A member made after the build (a cut's ends) into a batch of its material with room (a new
## piece if none has), drawn on its own till that batch is drawn with it (#459: a blast's cut boards
## were each a draw of their own for good).
func _batch_new(m: StructureMember) -> void:
	if not batch_meshes or _batch_members.is_empty() or _batched.has(m):
		return
	var mi := m.drawn_node()
	if mi == null or not mi.visible or m.kind == &"glass" or mi.material_override == null \
			or mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or mi.material_overlay != null:
		return
	var mat := mi.material_override
	var ig: Variant = _inst_group(m)
	var frame: Variant = null if ig != null else _frame_of(m, mi)
	var key: Variant = null
	var next := 0
	for k: Array in _batch_members:
		if k[0] == mat:
			next = maxi(next, int(k[1]) + 1)
			if key == null and (_batch_members[k] as Array).size() < (INST_PIECE if ig != null else BATCH_PIECE) \
					and _batch_axes.get(k) == frame and _batch_inst.get(k) == ig:
				key = k
	if key == null:
		key = [mat, next]
		_batch_members[key] = []
		if ig != null:
			_batch_inst[key] = ig
		elif frame != null:
			_batch_axes[key] = frame
	if _wood_group_of.has(key) and _wood_row(m, key) < 0:
		_wood_leave(key)  # (a board the joined shadow never had: its batch casts its own again)
	(_batch_members[key] as Array).append(m)
	_batched[m] = key
	_hide_after[m] = key
	_dirty_batch(key)
	if not _rebuild_queued:
		_rebuild_queued = true
		_rebuild_dirty_batches.call_deferred()


## A batch to be drawn again from its list, whole.
func _dirty_batch(key: Array) -> void:
	_batch_whole[key] = true
	if sleep != null and not _batch_inst.has(key):
		# A merge reads its members' nodes: the piece's that rest as rows, made. (An instanced batch reads a
		# row where it's written down: `_board_rows`.)
		sleep.wake_key(key)
	_batch_dirty[key] = true
	_batch_gen[key] = int(_batch_gen.get(key, 0)) + 1


## A member has left batch `key` (`unbatch`): drawn again without it, its other members left as they are.
func _batch_less(key: Array, id: StringName) -> void:
	(_batch_gone.get_or_add(key, []) as Array).append(id)
	_batch_dirty[key] = true
	_batch_gen[key] = int(_batch_gen.get(key, 0)) + 1


## The dirty batches again, within the drawn frame's budget (every structure's together): each
## piece's members gathered here, merged on a worker, made into its mesh when that's done.
func _rebuild_dirty_batches() -> void:
	_rebuild_queued = false
	_rebuild_timed = false
	if not is_inside_tree() or _batch_dirty.is_empty():
		if _batch_task < 0:
			_show_rebuilt()
		return
	if _batch_task >= 0:
		_rebuild_next_frame()  # (one job at a time: the rest when it's in)
		return
	var frame := Engine.get_process_frames()
	if frame != _batch_frame:
		_batch_frame = frame
		_batch_frame_us = 0
		_batch_frame_units = 0
	var t := Prof.start()
	var t0 := Time.get_ticks_usec()
	var job: Array = []
	for key: Array in _batch_dirty.keys():
		if _batch_over(t0):
			break
		var gone: Array = _batch_gone.get(key, [])
		_batch_gone.erase(key)
		if not _batch_whole.erase(key) and not gone.is_empty() and _batch_take_out(key, gone):
			_batch_dirty.erase(key)
			_show_rebuilt(key)
			continue
		if sleep != null and not _batch_inst.has(key):
			sleep.wake_key(key)  # (a merged piece drawn again without a member, with no way to do it in place)
		_merged_at.erase(key)
		var list: Array = (_batch_members.get(key, []) as Array).duplicate()
		_batch_frame_units += list.size()
		_batch_dirty.erase(key)
		batch_remakes += 1
		if _batch_inst.has(key):
			_apply_instances(key, list)  # (no merge: its instances' data, here)
			_show_rebuilt(key)
			continue
		var inputs: Variant = null if list.is_empty() else _member_inputs(list, _batch_axes.get(key))
		if inputs == null:
			_build_batch(key)  # (nothing left of it, or members the merge doesn't take: here)
			_show_rebuilt(key)
			continue
		job.append([key, int(_batch_gen.get(key, 0)), list, _any_fire(list), inputs])
	_batch_frame_us += Time.get_ticks_usec() - t0
	if not job.is_empty():
		_batch_job = job
		if World.deterministic or GameQuit.quitting:
			# The same frame for frame: done now, on this thread.
			_batch_out = _merge_job(job)
			_batch_done()
		else:
			_batch_task = WorkerThreadPool.add_task(func() -> void:
				_batch_out = _merge_job(job)
				_batch_done.call_deferred(), true, "structure batches")  # high priority: a low one can hang the quit (#392, #435)
	Prof.stop(&"batches", t)
	if not _batch_dirty.is_empty():
		_rebuild_next_frame()
	_last_rebuild = World.now()


func _batch_over(t0: int) -> bool:
	if World.deterministic:
		return _batch_frame_units > BATCH_FRAME_MEMBERS
	return (_batch_frame_us + Time.get_ticks_usec() - t0) / 1000.0 > BATCH_FRAME_MS


## The rest later: the structure's own tick picks a queued rebuild up (`_physics_process`), once a
## job on a worker is in and the drawn frame's budget allows (a continuation on a signal was lost
## for a cell of RubbleRest's in a bench run and never came: here a lost one would leave its
## batches stale for good).
func _rebuild_next_frame() -> void:
	_rebuild_queued = true


## Each member's mesh arrays (read once a mesh) and where it sits; null if they don't all carry
## the channels the merge takes (it falls back to the SurfaceTool's, here).
func _member_inputs(list: Array, frame: Variant = null) -> Variant:
	var out: Array = []
	var shape := -1
	var into := Transform3D(frame as Basis, Vector3.ZERO).affine_inverse() if frame != null else Transform3D()
	for m: StructureMember in list:
		var mi := m.drawn_node()
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			return null
		# Kept on the mesh from its making (no read back, #626; the worker mustn't ask the rendering
		# server). A static cache of them here kept every mesh it had seen alive, up to 20,000 (#1259).
		var arrays: Array = MemberMesh.arrays_of(mi.mesh)
		var has := _channels(arrays)
		if has < 0 or (shape >= 0 and has != shape):
			return null
		shape = has
		out.append([arrays, into * m.transform * mi.transform, PropKit.board_values(mi)])
	return out


## A board drawn by the material library's shader: the frame it's drawn in (its mesh's axes in the
## structure, snapped), or null for any other member's mesh.
static func _frame_of(m: StructureMember, mi: MeshInstance3D) -> Variant:
	if mi.mesh == null or not mi.mesh.has_meta(&"board_frame"):
		return null
	var b := (m.transform.basis * mi.transform.basis).orthonormalized()
	for i in 3:
		b[i] = Vector3(snappedf(b[i].x, 0.001), snappedf(b[i].y, 0.001), snappedf(b[i].z, 0.001))
	return b


## Which of the merge's channels the arrays carry (a bit each), or -1 if they carry one it doesn't
## take (custom channels, bones).
static func _channels(arrays: Array) -> int:
	if arrays.size() < Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_VERTEX] == null:
		return -1
	for slot: int in [Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if arrays[slot] != null:
			return -1
	var has := 0
	for slot: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX,
			Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]:
		if arrays[slot] != null:
			has |= 1 << slot
	return has


## A job's batches merged (on a worker: pure data, no rendering calls).
static func _merge_job(job: Array) -> Array:
	var out: Array = []
	for j: Array in job:
		out.append(_merge_members(j[4], j[3]))
	return out


## Members' arrays one after another in the batch's space, as the SurfaceTool's append_from makes
## them (an index if they have one; each member's vertex count for its places when `fire`).
static func _merge_members(inputs: Array, fire: bool) -> Array:
	var first: Array = inputs[0][0]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	var counts := PackedInt32Array()
	var cu0 := PackedFloat32Array()
	var cu1 := PackedFloat32Array()
	var cu2 := PackedFloat32Array()
	var indexed: bool = first[Mesh.ARRAY_INDEX] != null
	for inp: Array in inputs:
		var a: Array = inp[0]
		var xf: Transform3D = inp[1]
		# A shared board's own seed, shape and nails (#1246, PropKit.shared_board): [seed, CUSTOM1, CUSTOM2].
		var own: Variant = inp[2] if inp.size() > 2 else null
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var base := verts.size()
		verts.append_array(xf * v)
		if first[Mesh.ARRAY_NORMAL] != null:
			var n: PackedVector3Array = Transform3D(xf.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
			for i in n.size():
				n[i] = n[i].normalized()
			normals.append_array(n)
		if first[Mesh.ARRAY_TANGENT] != null:
			var tin: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			var tout := PackedFloat32Array()
			tout.resize(tin.size())
			for i in range(0, tin.size(), 4):
				var tv := (xf.basis * Vector3(tin[i], tin[i + 1], tin[i + 2])).normalized()
				tout[i] = tv.x
				tout[i + 1] = tv.y
				tout[i + 2] = tv.z
				tout[i + 3] = tin[i + 3]
			tangents.append_array(tout)
		if first[Mesh.ARRAY_COLOR] != null:
			colors.append_array(a[Mesh.ARRAY_COLOR])
		if first[Mesh.ARRAY_TEX_UV] != null:
			uvs.append_array(a[Mesh.ARRAY_TEX_UV])
		if first[Mesh.ARRAY_TEX_UV2] != null:
			uv2s.append_array(a[Mesh.ARRAY_TEX_UV2])
		if own != null and own[0] is PackedFloat32Array:
			# Shared strips (#1259, PropKit.shared_strips): each strip's seed, the member's warp, nails and
			# ground in; each strip's own length, width and thickness as its shape has them.
			var c0_at := cu0.size()
			cu0.append_array(a[Mesh.ARRAY_CUSTOM0])
			var seeds: PackedFloat32Array = own[0]
			var counts_of: PackedInt32Array = own[3]
			var at := c0_at
			for k in seeds.size():
				for i in counts_of[k]:
					cu0[at] = seeds[k]
					at += 4
			var c1_at := cu1.size()
			cu1.append_array(a[Mesh.ARRAY_CUSTOM1])
			var warp: float = (own[1] as Vector4).w
			for i in range(c1_at + 3, cu1.size(), 4):
				cu1[i] = warp
			cu2.append_array(_repeated(own[2], v.size()))
		elif own != null:
			# Its shape's channels with its own values in: board_mesh's, float for float.
			var c0_at := cu0.size()
			cu0.append_array(a[Mesh.ARRAY_CUSTOM0])
			var seed: float = own[0]
			for i in range(c0_at, cu0.size(), 4):
				cu0[i] = seed
			cu1.append_array(_repeated(own[1], v.size()))
			cu2.append_array(_repeated(own[2], v.size()))
		else:
			if first[Mesh.ARRAY_CUSTOM0] != null:
				cu0.append_array(a[Mesh.ARRAY_CUSTOM0])
			if first[Mesh.ARRAY_CUSTOM1] != null:
				cu1.append_array(a[Mesh.ARRAY_CUSTOM1])
			if first[Mesh.ARRAY_CUSTOM2] != null:
				cu2.append_array(a[Mesh.ARRAY_CUSTOM2])
		if indexed:
			for i: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				indices.append(i + base)
		counts.append(v.size())
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if first[Mesh.ARRAY_NORMAL] != null:
		arrays[Mesh.ARRAY_NORMAL] = normals
	if first[Mesh.ARRAY_TANGENT] != null:
		arrays[Mesh.ARRAY_TANGENT] = tangents
	if first[Mesh.ARRAY_COLOR] != null:
		arrays[Mesh.ARRAY_COLOR] = colors
	if first[Mesh.ARRAY_TEX_UV] != null:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	if first[Mesh.ARRAY_TEX_UV2] != null:
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	if indexed:
		arrays[Mesh.ARRAY_INDEX] = indices
	if first[Mesh.ARRAY_CUSTOM0] != null:
		arrays[Mesh.ARRAY_CUSTOM0] = cu0
	if first[Mesh.ARRAY_CUSTOM1] != null:
		arrays[Mesh.ARRAY_CUSTOM1] = cu1
	if first[Mesh.ARRAY_CUSTOM2] != null:
		arrays[Mesh.ARRAY_CUSTOM2] = cu2
	if fire and arrays[Mesh.ARRAY_CUSTOM2] == null:
		arrays[Mesh.ARRAY_CUSTOM2] = _places(arrays, counts)
	return arrays


## `v` n times over, as floats (a channel the same at every vertex of a board).
static func _repeated(v: Vector4, n: int) -> PackedFloat32Array:
	var q := PackedVector4Array()
	q.resize(n)
	q.fill(v)
	return q.to_byte_array().to_float32_array()


## A job's batches in: each made into its mesh (as its members were when the job began; a batch
## changed since is left dirty and its members unbatched meanwhile not shown yet).
func _batch_done() -> void:
	if _batch_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_batch_task)
	_batch_task = -1
	var job := _batch_job
	var out := _batch_out
	_batch_job = []
	_batch_out = []
	if not is_inside_tree() or job.size() != out.size():
		return
	var t := Prof.start()
	for i in job.size():
		var j: Array = job[i]
		var arrays: Array = out[i]
		var fire: bool = j[3]
		if fire and (arrays[Mesh.ARRAY_CUSTOM2] as PackedFloat32Array).is_empty():
			fire = false  # (the vertices weren't its members': drawn without places)
			arrays[Mesh.ARRAY_CUSTOM2] = null
		_apply_batch(j[0], j[2], arrays, fire, j[4])
		# The batch may have changed again since the job began (a second shot into the wall while the
		# first's merge was out): the mesh just applied draws the members the job took, so a member is
		# shown or hidden by whether it's among them, not by whether the batch is up to date. (Held
		# till the batch was current, a board unbatched before the job was drawn by neither for as
		# long as the next job took: #2209, ChatGPT's review of #2221.)
		_show_rebuilt(j[0], null if int(_batch_gen.get(j[0], 0)) == int(j[1]) else j[2])
	Prof.stop(&"batches", t)
	_shadow_soon()
	if not _batch_dirty.is_empty():
		_rebuild_next_frame()


## A batch merge on a worker, not finished yet (GameQuit waits for it).
func batches_running() -> bool:
	return _batch_task >= 0 and not WorkerThreadPool.is_task_completed(_batch_task)


## Members unbatched `soon` shown now their batch is drawn without them (`key`; all with no key:
## nothing left to rebuild). `drawn`: the members the mesh just applied was merged from, when the
## batch has changed again since (null: it's current).
func _show_rebuilt(key: Variant = null, drawn: Variant = null) -> void:
	for m: Variant in _hide_after.keys():
		if key != null and _hide_after[m] != key:
			continue
		if drawn != null and not (drawn as Array).has(m):
			continue  # (back in its batch since the job that drew this mesh began: it's not in it yet)
		_hide_after.erase(m)
		if is_instance_valid(m) and _batched.has(m) and (m as StructureMember).get_child_count() > 0:
			var own := (m as StructureMember).get_child(0) as MeshInstance3D
			if own:
				own.visible = false
			_wood_back(m, _batched[m])
			if rest_batched and members_rest:
				(m as StructureMember).rest(_frees_rest_nodes(), _batch_inst.has(_batched[m]))
	for m: Variant in _show_after.keys():
		if key != null and _show_after[m] != key:
			continue
		if drawn != null and (drawn as Array).has(m):
			continue  # (out of its batch since the job began: this mesh still draws it)
		var was: Array = _show_after[m]
		_show_after.erase(m)
		if is_instance_valid(m):
			_wood_zero(m, was)
		if is_instance_valid(m) and (m as StructureMember).get_child_count() > 0:
			var mi := (m as StructureMember).get_child(0) as MeshInstance3D
			if mi and not (m as StructureMember).consumed:
				mi.visible = true


## A framed batch's vertices and normals in the structure's space (the shadow's merge takes every
## batch as sitting at the structure's origin).
static func _in_structure(arrays: Array, frame: Basis) -> Array:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var xf := Transform3D(frame, Vector3.ZERO)
	out[Mesh.ARRAY_VERTEX] = xf * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	if arrays[Mesh.ARRAY_NORMAL] != null:
		out[Mesh.ARRAY_NORMAL] = xf * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	out[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	return out


## What the shadow's merge reads of a batch's arrays (`_merge_batches`): its vertices, normals and
## index, the same packed arrays (nothing copied). Its tangents, colours, UVs and custom channels were
## kept with them and never read again (#2209: two bytes of every three kept).
static func _shadow_part(arrays: Array) -> Array:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
		out[slot] = arrays[slot]
	return out


## A board batch's shadow source (#1259): each member's arrays and its place in the structure (the
## batch's frame and its place in that), not its vertices.
static func _shadow_source(inputs: Array, frame: Basis) -> Dictionary:
	var arrays: Array = []
	var xfs: Array[Transform3D] = []
	var into := Transform3D(frame, Vector3.ZERO)
	for inp: Array in inputs:
		arrays.append(inp[0])
		xfs.append(into * (inp[1] as Transform3D))
	return {"arrays": arrays, "xfs": xfs}


## The shadow mesh now, on this thread (the build; tests).
func _build_shadow() -> void:
	var spans: Array = []
	_set_shadow(_merge_batches(_batch_arrays.values(), spans))
	# Where each batch's stretch is; the arrays themselves aren't kept (a batch drawn again brings its own).
	_shadow_ranges.clear()
	_shadow_gone.clear()
	var keys := _batch_arrays.keys()
	for i in keys.size():
		_shadow_ranges[keys[i]] = spans[i]
	_batch_arrays.clear()
	_set_shadow_new(null)


## One set of mesh arrays of them all (vertices, normals, indices; empty for none). Pure data, no
## rendering calls: runs on a worker (a worker asking the rendering server for a mesh's arrays
## waits on the main thread, which deadlocks the moment the main thread waits on the worker).
## The batches sit at the structure's origin, so their vertices need no moving.
## `spans` (if given) gets each part's stretch of the vertices, a Vector2i(first, how many) a part.
static func _merge_batches(parts: Array, spans: Variant = null) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for part: Variant in parts:
		if spans != null and not (spans as Array).is_empty():
			var last: Vector2i = (spans as Array)[-1]
			(spans as Array)[-1] = Vector2i(last.x, verts.size() - last.x)
		if spans != null:
			(spans as Array).append(Vector2i(verts.size(), 0))
		if part is Dictionary:
			_merge_shadow_source(part, verts, normals, indices)
			continue
		var arrays: Array = part
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n: Variant = arrays[Mesh.ARRAY_NORMAL]
		var idx: Variant = arrays[Mesh.ARRAY_INDEX]
		var base := verts.size()
		verts.append_array(v)
		if n is PackedVector3Array:
			normals.append_array(n)
		if idx is PackedInt32Array:
			for i: int in idx:
				indices.append(i + base)
		else:
			for i in v.size():
				indices.append(base + i)
	if spans != null and not (spans as Array).is_empty():
		var last: Vector2i = (spans as Array)[-1]
		(spans as Array)[-1] = Vector2i(last.x, verts.size() - last.x)
	if verts.is_empty():
		return []
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	if normals.size() == verts.size():
		out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_INDEX] = indices
	return out


## A board batch's members (`_shadow_source`) into the shadow's arrays: each member's own vertices
## put where it sits, as the batch has them (its normals turned with it; its basis is a turn, so they
## stay unit).
static func _merge_shadow_source(src: Dictionary, verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> void:
	var arrays: Array = src.arrays
	var xfs: Array[Transform3D] = src.xfs
	for i in arrays.size():
		var a: Array = arrays[i]
		var xf := xfs[i]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var base := verts.size()
		verts.append_array(xf * v)
		var n: Variant = a[Mesh.ARRAY_NORMAL]
		if n is PackedVector3Array:
			normals.append_array(Transform3D(xf.basis, Vector3.ZERO) * (n as PackedVector3Array))
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		if idx is PackedInt32Array:
			for k: int in idx:
				indices.append(k + base)
		else:
			for k in v.size():
				indices.append(base + k)


func _set_shadow(arrays: Array) -> void:
	_set_shadow_mesh(_shadow_mesh(arrays, shares_meshes()))


## Whether its batch and shadow meshes are asked for by what they hold (`shared_mesh`): a kit prop's are
## (every chair's batch is the same vertices as the next chair's); a building's are its own.
func shares_meshes() -> bool:
	return false


## The mesh of these arrays, one for every structure that asks for the same (#2209: the planned town's
## 1,128 kit props held 3,714 batch, shadow and dress meshes, 321 MB of arrays, of which 96 MB were
## distinct). By their bytes' MD5 and the format flags; held weakly, so the last prop to let go frees
## it. Never changed in place: `_own_mesh` first.
static var _shared_meshes := {}
static var shared_made := 0
static var shared_found := 0
static var shared_us := 0  # (what the asking took, its hashing: tools/town_memory_run.gd prints it for the run in)
static var shared_copied := 0  # (shared meshes copied to be changed in place, and what that took)
static var shared_copy_us := 0


static func shared_mesh(arrays: Array, flags: int) -> ArrayMesh:
	var t0 := Time.get_ticks_usec()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(var_to_bytes(arrays))
	var key := "%s|%d" % [ctx.finish().hex_encode(), flags]
	var w: WeakRef = _shared_meshes.get(key)
	var mesh := w.get_ref() as ArrayMesh if w != null else null
	shared_us += Time.get_ticks_usec() - t0
	if mesh != null:
		shared_found += 1
		return mesh
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	mesh.set_meta(&"shared_flags", flags)
	shared_made += 1
	_sweep_shared()
	_shared_meshes[key] = weakref(mesh)
	return mesh


## A mesh just made, or the one already made that holds the same (#2209: a kit member's own drawn mesh
## and its dress layers; the valley's 757 props held 5,800 of them, 114 MB of arrays, 62 MB distinct).
## Only a plain one-surface mesh with nothing kept on it but its arrays (a library board's, drawn from
## its member's own seed, is its member's alone and is left out). Shared as `shared_mesh`'s are: held
## weakly, never changed in place (`_own_mesh` first).
static func shared_as_made(mesh: Mesh) -> Mesh:
	var am := mesh as ArrayMesh
	if am == null or am.get_surface_count() != 1 or am.surface_get_material(0) != null or am.get_blend_shape_count() > 0:
		return mesh
	if am.has_meta(&"shared_flags"):
		return am
	for meta in am.get_meta_list():
		if meta != &"arrays":
			return mesh
	var t0 := Time.get_ticks_usec()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(var_to_bytes(am.get_meta(&"arrays") if am.has_meta(&"arrays") else am.surface_get_arrays(0)))
	var format := am.surface_get_format(0)
	var key := "made|%s|%d|%d" % [ctx.finish().hex_encode(), format, am.surface_get_primitive_type(0)]
	var w: WeakRef = _shared_meshes.get(key)
	var found := w.get_ref() as ArrayMesh if w != null else null
	shared_us += Time.get_ticks_usec() - t0
	if found != null:
		shared_found += 1
		return found
	am.set_meta(&"shared_flags", format)
	shared_made += 1
	_sweep_shared()
	_shared_meshes[key] = weakref(am)
	return am


static func _sweep_shared() -> void:
	if _shared_meshes.size() >= 64 and _shared_meshes.size() % 64 == 0:
		for k: String in _shared_meshes.keys():
			if (_shared_meshes[k] as WeakRef).get_ref() == null:
				_shared_meshes.erase(k)


## `node`'s mesh to change in place: its own. One it shares (`shared_mesh`) is copied first, so the
## other props that draw it are left as they are.
static func _own_mesh(node: MeshInstance3D) -> ArrayMesh:
	var mesh := node.mesh as ArrayMesh if node != null else null
	if mesh == null or not mesh.has_meta(&"shared_flags") or mesh.get_surface_count() == 0:
		return mesh
	var t0 := Time.get_ticks_usec()
	var own := mesh.duplicate() as ArrayMesh  # (its surfaces as they're stored: made again from its arrays, its normals came back a bit off)
	own.remove_meta(&"shared_flags")
	node.mesh = own
	shared_copied += 1
	shared_copy_us += Time.get_ticks_usec() - t0
	return own


## The shadow mesh of merged arrays (null for none), on the main thread: made on a worker, the
## main thread used it before the rendering server had set it up (#538 tried it; the suite's
## barrel test caught it). ~30 ms here for the spec saloon, once a second while it changes.
static func _shadow_mesh(arrays: Array, shared := false) -> ArrayMesh:
	if arrays.is_empty():
		return null
	if shared:
		return shared_mesh(arrays, 0)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _set_shadow_mesh(mesh: ArrayMesh) -> void:
	if mesh == null:
		if _shadow and is_instance_valid(_shadow):
			_shadow.queue_free()
		_shadow = null
		return
	if _shadow == null or not is_instance_valid(_shadow):
		_shadow = MeshInstance3D.new()
		_shadow.name = "Shadow"
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_shadow.layers = Layers.VIS_WALLS
		add_child(_shadow, false, Node.INTERNAL_MODE_BACK)
	_shadow.mesh = mesh


## The shadow of the batches drawn again since the build (null: none).
func _set_shadow_new(mesh: ArrayMesh) -> void:
	if mesh == null:
		if _shadow_new and is_instance_valid(_shadow_new):
			_shadow_new.queue_free()
		_shadow_new = null
		return
	if _shadow_new == null or not is_instance_valid(_shadow_new):
		_shadow_new = MeshInstance3D.new()
		_shadow_new.name = "ShadowNew"
		_shadow_new.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_shadow_new.layers = Layers.VIS_WALLS
		add_child(_shadow_new, false, Node.INTERNAL_MODE_BACK)
	_shadow_new.mesh = mesh


## A batch's stretch of the built shadow collapsed in place (its vertices to one point: its triangles
## are only its own, so they draw nothing; no mesh made, as PropBatch and RubbleRest do theirs).
func _shadow_zero(key: Array) -> void:
	var span: Variant = _shadow_ranges.get(key)
	_shadow_ranges.erase(key)
	if span == null:
		return
	_shadow_collapse((span as Vector2i).x, (span as Vector2i).y)
	if _shadow_ranges.is_empty() and _shadow != null and is_instance_valid(_shadow):
		_shadow.queue_free()  # (nothing of the built shadow left)
		_shadow = null


## `n` vertices of the built shadow from `first` collapsed in place (a batch's stretch, or one member's of it).
func _shadow_collapse(first: int, n: int) -> void:
	if n <= 0 or _shadow == null or not is_instance_valid(_shadow):
		return
	var mesh := _own_mesh(_shadow)
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var stride := RenderingServer.mesh_surface_get_format_vertex_stride(mesh.surface_get_format(0), mesh.surface_get_array_len(0))
	var zeros := PackedByteArray()
	zeros.resize(n * stride)
	RenderingServer.mesh_surface_update_vertex_region(mesh.get_rid(), 0, first * stride, zeros)


## The shadow mesh again, soon: on a worker thread, one at a time, at most every
## SHADOW_REBUILD_GAP; asked again meanwhile, once more when that's done.
func _shadow_soon() -> void:
	_shadow_wanted = true
	if _shadow_task >= 0 or not is_inside_tree() or GameQuit.quitting:
		return
	if _shadow_timed:
		return  # (one timer at a time: a blast asks hundreds of times)
	# Never at once: a break comes with more on its heels (a stick's ~70 members, then the bodies it
	# throws), and the mesh made on the main thread (~30 ms for the spec saloon) landed on the
	# blast's next frame (#538). SHADOW_FIRST_WAIT later, it takes them all.
	var wait := maxf(_shadow_last + SHADOW_REBUILD_GAP - World.now(), SHADOW_FIRST_WAIT)
	_shadow_timed = true
	get_tree().create_timer(wait, true, true).timeout.connect(func() -> void:
		_shadow_timed = false
		_shadow_start())


func _shadow_start() -> void:
	if _shadow_task >= 0 or not _shadow_wanted or not is_inside_tree() or GameQuit.quitting:
		return
	_shadow_wanted = false
	_shadow_last = World.now()
	var parts := _batch_arrays.values()  # the arrays themselves are never changed, only replaced
	_shadow_going = _shadow_gone.keys()  # (the batches this merge has anew: their old stretches go when it's in)
	_shadow_gone.clear()
	_shadow_task = WorkerThreadPool.add_task(func() -> void:
		_shadow_result = _merge_batches(parts)
		_shadow_done.call_deferred(), true, "structure shadow mesh")  # high priority: a low one can hang the quit (#392, #435)


## A shadow merge on a worker, not finished yet (GameQuit waits for it).
func shadow_running() -> bool:
	return _shadow_task >= 0 and not WorkerThreadPool.is_task_completed(_shadow_task)


func _shadow_done() -> void:
	var t := Prof.start()
	if _shadow_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_shadow_task)
	_shadow_task = -1
	if not is_inside_tree():
		Prof.stop(&"shadow_set", t)
		return
	# The batches drawn again since the build cast from their own merge; their stretches of the built
	# shadow go at the same moment.
	for key: Array in _shadow_going:
		_shadow_zero(key)
	_shadow_going = []
	_set_shadow_new(_shadow_mesh(_shadow_result, shares_meshes()))
	Prof.stop(&"shadow_set", t)
	_shadow_result = []
	if _shadow_wanted:
		_shadow_soon()


func _clear_batches() -> void:
	wake_whole(&"batches")
	if _shadow_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_shadow_task)
		_shadow_task = -1
	if _batch_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_batch_task)
		_batch_task = -1
	_batch_job = []
	_batch_out = []
	_shadow_wanted = false
	if _shadow and is_instance_valid(_shadow):
		_shadow.free()
	_shadow = null
	if _shadow_new and is_instance_valid(_shadow_new):
		_shadow_new.free()
	_shadow_new = null
	_shadow_ranges.clear()
	_shadow_gone.clear()
	_shadow_going = []
	for key in _batches:
		var mi: Node = _batches[key]
		if is_instance_valid(mi):
			mi.free()
	_batches.clear()
	_batch_inst.clear()
	_inst_shadow.clear()
	_inst_box.clear()
	if _inst_shadow_node and is_instance_valid(_inst_shadow_node):
		_inst_shadow_node.free()
	_inst_shadow_node = null
	for g: String in _wood_shadows:
		if is_instance_valid(_wood_shadows[g].node):
			(_wood_shadows[g].node as Node).free()
	_wood_shadows.clear()
	_wood_group_of.clear()
	_wood_rows.clear()
	_wood_dirty.clear()
	_wood_collect = null
	_batched.clear()
	_batch_members.clear()
	_batch_arrays.clear()
	_batch_axes.clear()
	_batch_dirty.clear()
	_batch_gone.clear()
	_batch_whole.clear()
	_inst_live.clear()
	_merged_at.clear()
	_show_after.clear()
	_hide_after.clear()
	_fire_mats.clear()
	_looks.clear()
	_slot.clear()
	_looks_dirty.clear()


# --- Boards drawn as instances (#1262) ---------------------------------------------------------

## Whether its resting members' mesh and shape nodes are freed, kept as data (#1262: 4.4 KB a member).
func _frees_rest_nodes() -> bool:
	return true


## Whether its shared boards are drawn as instances (a kit prop's batches are joined into its
## neighbours' meshes at rest, PropBatch: they stay meshes).
func _instanced_boards() -> bool:
	return true


## The instanced batch a member goes in ([segments, role]), or null: a board or strips
## shared by shape (PropKit.shared_board, shared_strips) drawn by the library shader.
func _inst_group(m: StructureMember) -> Variant:
	if not _instanced_boards():
		return null
	# (Read as what its mesh is made from: a resting member's shared mesh isn't kept, MeshRecipe.)
	var recipe := m.drawn_recipe()
	if recipe == null:
		return null
	var mat := m.drawn_material() as ShaderMaterial
	if mat == null or mat.shader != WOOD_SHADER:
		return null
	return [PropKit.board_segments(recipe.length()), recipe.role()]


## An instanced batch drawn as its members are now: each board (each strip of a strips member) an
## instance of the unit board, its own transform, (warp, nails, ground) its colour and (L, W, T, seed)
## its custom data, as scan_wood.gdshader reads them; nothing left of it if `list` is empty.
func _apply_instances(key: Array, list: Array) -> void:
	var node: MultiMeshInstance3D = _batches.get(key)
	_batch_arrays.erase(key)
	if _shadow_ranges.has(key):
		_shadow_gone[key] = true
	_fire_mats.erase(key)
	_looks.erase(key)
	var buf := PackedFloat32Array()
	var shadow := PackedFloat32Array()
	var n := 0
	var bounds := [Vector3.INF, -Vector3.INF]
	var ranges := {}  # member -> Vector2i(its first instance, how many)
	var building := _wood_collect is Dictionary
	var ids: Array[StringName] = []  # (each instance's member: kept once it's drawn again, `_inst_live`)
	for e: Variant in list:
		var k := _board_rows(e, buf, shadow, bounds)
		if k < 0:
			(e as StructureMember).drawn_node().visible = true
		elif k > 0:
			if building:
				ranges[e] = Vector2i(n, k)
			else:
				var id: StringName = sleep.rows.ids[e] if e is int else (e as StructureMember).member_id
				for i in k:
					ids.append(id)
			n += k
	var lo: Vector3 = bounds[0]
	var hi: Vector3 = bounds[1]
	if n == 0:
		_inst_none(key)
		return
	if building:
		_inst_live.erase(key)
	else:
		_inst_live[key] = [buf, ids]
	var ig: Array = _batch_inst[key]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = PropKit.unit_board(ig[0], ig[1])
	mm.instance_count = n
	mm.buffer = buf
	var box := AABB(lo, hi - lo)
	mm.custom_aabb = box
	if node == null:
		node = MultiMeshInstance3D.new()
		node.name = "Batch"
		node.material_override = key[0]
		add_child(node, false, Node.INTERNAL_MODE_BACK)
		_batches[key] = node
	node.multimesh = mm
	_inst_shadow[key] = shadow
	_inst_box[key] = box
	if _wood_collect is Dictionary:
		_wood_collect[key] = [buf, ranges]
	_inst_shadow_soon()


## Nothing left of an instanced batch.
func _inst_none(key: Array) -> void:
	var node: Node = _batches.get(key)
	if node:
		node.queue_free()
	_batches.erase(key)
	_inst_live.erase(key)
	_inst_shadow.erase(key)
	_inst_box.erase(key)
	_wood_group_of.erase(key)
	_wood_rows.erase(key)
	_inst_shadow_soon()


## The members `gone` (ids) out of what draws batch `key`, in place: false if it can't be done without
## reading the batch's other members (it's drawn again from its list then).
func _batch_take_out(key: Array, gone: Array) -> bool:
	return _inst_less(key, gone) if _batch_inst.has(key) else _merged_less(key, gone)


## An instanced batch drawn without the members `gone`: for each of their instances the last one is
## moved into its place and the count comes down by one, in the far lamps' boxes too. Needs the batch's
## own copy of its instances (`_inst_live`: it has one once it's been drawn again from its list).
func _inst_less(key: Array, gone: Array) -> bool:
	var live: Variant = _inst_live.get(key)
	var node := _batches.get(key) as MultiMeshInstance3D
	if live == null or node == null or node.multimesh == null:
		return false
	var buf: PackedFloat32Array = live[0]
	var ids: Array[StringName] = live[1]
	var shadow: PackedFloat32Array = _inst_shadow.get(key, PackedFloat32Array())
	live[0] = PackedFloat32Array()  # (their only holders while they're written: no copy of the whole on write)
	_inst_shadow[key] = PackedFloat32Array()
	var n := ids.size()
	if shadow.size() != n * 12 or buf.size() != n * 20:
		_inst_live.erase(key)
		_inst_shadow[key] = shadow
		return false
	for id: StringName in gone:
		var i := ids.find(id)
		if i >= 0:
			batch_edits += 1
		while i >= 0:
			n -= 1
			if i != n:
				for f in 20:
					buf[i * 20 + f] = buf[n * 20 + f]
				for f in 12:
					shadow[i * 12 + f] = shadow[n * 12 + f]
				ids[i] = ids[n]
			ids.resize(n)
			i = ids.find(id, i)
	if n == 0:
		_inst_none(key)
		return true
	buf.resize(n * 20)
	shadow.resize(n * 12)
	live[0] = buf
	_inst_shadow[key] = shadow
	node.multimesh.instance_count = n
	node.multimesh.buffer = buf
	_inst_shadow_soon()
	return true


## Where each member's vertices are in merged batch `key`'s mesh, read from its list as it stands (`list`,
## before a member leaves it) the first time that's wanted: only for a piece with members at rest as rows
## (one that's all nodes is merged again on a worker, as ever), whose mesh is its list's (not waiting to be
## drawn again), each member's stretch as long as its own mesh's.
func _merged_note(key: Array, list: Array) -> void:
	if sleep == null or sleep.rows == null or _merged_at.has(key) or _batch_inst.has(key) or _batch_dirty.has(key) \
			or _fire_mats.has(key) or _batch_task >= 0:
		return
	var resting := false
	for e: Variant in list:
		if e is int:
			resting = true
			break
	var node := _batches.get(key) as MeshInstance3D
	var mesh := node.mesh as ArrayMesh if node else null
	if not resting or mesh == null or mesh.get_surface_count() == 0:
		return
	var ids: Array[StringName] = []
	var firsts := PackedInt32Array()
	var at := 0
	var table := sleep.rows
	for e: Variant in list:
		var part: ArrayMesh
		if e is int:
			ids.append(table.ids[e])
			part = table.mesh_of(e) as ArrayMesh
		else:
			ids.append((e as StructureMember).member_id)
			part = (e as StructureMember).drawn_mesh() as ArrayMesh
		if part == null or part.get_surface_count() == 0:
			return
		firsts.append(at)
		at += part.surface_get_array_len(0)
	firsts.append(at)
	if at == mesh.surface_get_array_len(0):
		_merged_at[key] = [ids, firsts]


## A merged batch drawn without the members `gone`: each one's stretch of the mesh's vertices collapsed
## to a point where it is (its triangles are only its own, so they draw nothing; no mesh made, no member
## read), and its shadow's the same: in the built shadow if the batch still casts from it, else out of the
## arrays the next shadow is merged from.
func _merged_less(key: Array, gone: Array) -> bool:
	var at: Variant = _merged_at.get(key)
	var node := _batches.get(key) as MeshInstance3D
	var mesh := node.mesh as ArrayMesh if node else null
	if at == null or mesh == null or (_batch_members.get(key, []) as Array).is_empty():
		return false
	mesh = _own_mesh(node)
	var ids: Array[StringName] = at[0]
	var firsts: PackedInt32Array = at[1]
	var stride := RenderingServer.mesh_surface_get_format_vertex_stride(mesh.surface_get_format(0), mesh.surface_get_array_len(0))
	var again := _batch_arrays.has(key)  # (drawn again since the build: it casts from `_shadow_new`'s merge)
	var built: Variant = null if again or _shadow_gone.has(key) or _shadow_going.has(key) else _shadow_ranges.get(key)
	for id: StringName in gone:
		var i := ids.find(id)
		if i < 0:
			continue  # (not in the mesh that's drawn: nothing of it to take out)
		ids[i] = &""
		var first := firsts[i]
		var n := firsts[i + 1] - first
		batch_edits += 1
		if n <= 0:
			continue
		var zeros := PackedByteArray()
		zeros.resize(n * stride)
		RenderingServer.mesh_surface_update_vertex_region(mesh.get_rid(), 0, first * stride, zeros)
		if built != null:
			_shadow_collapse((built as Vector2i).x + first, n)
		elif again:
			_shadow_less(key, i, first, n)
	return true


## Member `i`'s vertices (`n` from `first`) out of what the next shadow is merged from for batch `key`
## (`_batch_arrays`): a new entry in the old one's place, never the old one changed (a merge on a worker
## may be reading it).
func _shadow_less(key: Array, i: int, first: int, n: int) -> void:
	var part: Variant = _batch_arrays[key]
	if part is Dictionary:
		var arrays: Array = (part.arrays as Array).duplicate()
		if i < arrays.size():
			var none: Array = []
			none.resize(Mesh.ARRAY_MAX)
			none[Mesh.ARRAY_VERTEX] = PackedVector3Array()
			arrays[i] = none
		_batch_arrays[key] = {"arrays": arrays, "xfs": part.xfs}
	else:
		var arrays: Array = (part as Array).duplicate()
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in range(first, mini(first + n, v.size())):
			v[j] = Vector3.ZERO
		arrays[Mesh.ARRAY_VERTEX] = v
		_batch_arrays[key] = arrays
	_shadow_soon()


## A member's boards as instances (20 floats each into `buf`: a 3x4 transform by rows, the colour, the
## custom data; the far lamps' box of each into `shadow`, 12 floats) and their bounds into `box` ([lo, hi]):
## how many, or -1 if it isn't a shared board.
func _board_rows(e: Variant, buf: PackedFloat32Array, shadow: PackedFloat32Array, box: Array) -> int:
	# Read as data: a resting member's nodes are freed (StructureMember._rest_data), not made again here,
	# nor its shared mesh (MeshRecipe, #2209: its shape is all a row of instances needs). A member at rest
	# as a row (`e` its row, as its batch's list has it) is read where it's written down, nothing made.
	var recipe: MeshRecipe
	var xf: Transform3D
	var b: Vector4
	var ground := 0.0
	var rng := 0
	if e is int:
		var table := sleep.rows
		recipe = table.recipe_of(e)
		if recipe == null:
			return 0
		xf = table.transform_of(e) * table.mesh_place(e)
		b = table.rest_meta(e, &"board", Vector4.ZERO)
		ground = float(table.rest_meta(e, &"board_ground", 0.0))
		if not recipe.strips.is_empty():
			rng = table.rest_meta(e, &"strips_rng", 0)
	else:
		var m: StructureMember = e
		recipe = m.drawn_recipe()
		if recipe == null:
			if m.drawn_mesh() == null:
				return 0
			push_warning("Structure: %s in an instanced batch isn't a shared board" % m.member_id)
			return -1
		xf = m.transform * m.drawn_transform()
		b = m.drawn_meta(&"board", Vector4.ZERO)
		ground = float(m.drawn_meta(&"board_ground", 0.0))
		if not recipe.strips.is_empty():
			rng = m.drawn_meta(&"strips_rng", 0)
	var look := Vector4(b.y, b.z, b.w, ground)
	var boards: Array = []  # [transform, size, seed]
	if not recipe.strips.is_empty():
		var sk: Array = recipe.strips
		var widths: Array = recipe.strip_widths
		var ys := PropKit.strip_centres(sk[1], widths)
		for i in widths.size():
			boards.append([xf.translated_local(Vector3(0.0, ys[i], 0.0)), Vector3(sk[0], widths[i], sk[2]), PropKit.strip_seed(rng, i)])
	else:
		var k: Array = recipe.board
		boards.append([xf, Vector3(k[0], k[1], k[2]), b.x])
	for bd: Array in boards:
		var at: Transform3D = bd[0]
		var size: Vector3 = bd[1]
		var bs := at.basis
		buf.append_array([bs.x.x, bs.y.x, bs.z.x, at.origin.x, bs.x.y, bs.y.y, bs.z.y, at.origin.y,
				bs.x.z, bs.y.z, bs.z.z, at.origin.z, look.x, look.y, look.z, look.w, size.x, size.y, size.z, bd[2]])
		# The far lamps' shadow: a unit box (centred) scaled to the board, its middle where the board's is.
		var c := at * Vector3(size.x * 0.5, 0.0, 0.0)
		var sx := bs.x * size.x
		var sy := bs.y * size.y
		var sz := bs.z * size.z
		shadow.append_array([sx.x, sy.x, sz.x, c.x, sx.y, sy.y, sz.y, c.y, sx.z, sy.z, sz.z, c.z])
		var half := (sx.abs() + sy.abs() + sz.abs()) * 0.5 + Vector3(0.03, 0.03, 0.03)  # (and its warp)
		box[0] = (box[0] as Vector3).min(c - half)
		box[1] = (box[1] as Vector3).max(c + half)
	return boards.size()


func _inst_shadow_soon() -> void:
	if _inst_shadow_queued or not is_inside_tree():
		return
	_inst_shadow_queued = true
	_set_inst_shadow.call_deferred()


## The far lamps' shadow of every instanced board (Layers.VIS_WALLS, as `_shadow` is of the rest):
## one unit box a board, one draw.
func _set_inst_shadow() -> void:
	_inst_shadow_queued = false
	var all := PackedFloat32Array()
	var box := AABB()
	for k: Array in _inst_shadow:
		all.append_array(_inst_shadow[k])
		box = _inst_box[k] if box.size == Vector3.ZERO else box.merge(_inst_box[k])
	if all.is_empty():
		if _inst_shadow_node and is_instance_valid(_inst_shadow_node):
			_inst_shadow_node.queue_free()
		_inst_shadow_node = null
		return
	if _unit_box == null:
		_unit_box = BoxMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _unit_box
	mm.instance_count = all.size() / 12
	mm.buffer = all
	mm.custom_aabb = box
	if _inst_shadow_node == null or not is_instance_valid(_inst_shadow_node):
		_inst_shadow_node = MultiMeshInstance3D.new()
		_inst_shadow_node.name = "BoardShadow"
		_inst_shadow_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_inst_shadow_node.layers = Layers.VIS_WALLS
		add_child(_inst_shadow_node, false, Node.INTERNAL_MODE_BACK)
	_inst_shadow_node.multimesh = mm


# --- The instanced batches' shadows joined (#2118; see `wood_shadows`) ------------------------

## The groups made as the batches are built: each group of two or more batches one shadow-only
## MultiMesh of their instances, each batch drawn without casting.
func _join_wood_shadows() -> void:
	var parts: Dictionary = _wood_collect if _wood_collect is Dictionary else {}
	_wood_collect = null
	if not wood_shadows or parts.is_empty():
		return
	var by := {}  # group -> [batch keys], as built
	for key: Array in parts:
		var g := _wood_group(key)
		if g != "":
			by.get_or_add(g, []).append(key)
	for g: String in by:
		var keys: Array = by[g]
		if keys.size() < 2:
			continue  # (one batch: it casts its own, nothing to join)
		var buf := PackedFloat32Array()
		var box := AABB()
		for key: Array in keys:
			var part: Array = parts[key]
			var base := buf.size() / 20
			buf.append_array(part[0])
			var ranges: Dictionary = part[1]
			var ids := PackedInt64Array()
			var firsts := PackedInt32Array()
			var counts := PackedInt32Array()
			for m: StructureMember in ranges:
				var r: Vector2i = ranges[m]
				ids.append(m.get_instance_id())
				firsts.append(base + r.x)
				counts.append(r.y)
			_wood_rows[key] = [ids, firsts, counts]
			box = _inst_box[key] if box.size == Vector3.ZERO else box.merge(_inst_box[key])
			_wood_group_of[key] = g
			(_batches[key] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var first := _batches[keys[0]] as MultiMeshInstance3D
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = first.multimesh.mesh
		mm.instance_count = buf.size() / 20
		mm.buffer = buf
		mm.custom_aabb = box
		var node := MultiMeshInstance3D.new()
		node.name = "WoodShadow"
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.layers = first.layers
		node.material_override = keys[0][0]  # (one of their own: the same vertex stage)
		node.multimesh = mm
		add_child(node, false, Node.INTERNAL_MODE_BACK)
		_wood_shadows[g] = {"node": node, "buf": buf, "box": box}
	if _wood_off:
		join_wood_shadows(false)  # (rebuilt while off: still off)


## An instanced batch's group: its board's shape, the dials scan_wood's vertex stage reads and its
## layers; "" if its material may cast otherwise (a next pass).
func _wood_group(key: Array) -> String:
	var mat := key[0] as ShaderMaterial
	var node := _batches.get(key) as MultiMeshInstance3D
	if mat == null or mat.shader != WOOD_SHADER or mat.next_pass != null or node == null:
		return ""
	var ig: Array = _batch_inst[key]
	return "%s|%s|%s|%s|%s|%d" % [ig[0], ig[1], _wood_dial(mat, &"warp_gain"), _wood_dial(mat, &"joint_close"),
			_wood_dial(mat, &"raw_cut"), node.layers]


static func _wood_dial(mat: ShaderMaterial, dial: StringName) -> Variant:
	var v: Variant = mat.get_shader_parameter(dial)
	return v if v != null else RenderingServer.shader_get_parameter_default(WOOD_SHADER.get_rid(), dial)


## Where the member's rows are in its joined batch `key`'s (`_wood_rows`), or -1.
func _wood_row(m: StructureMember, key: Variant) -> int:
	var rows: Variant = _wood_rows.get(key)
	return -1 if rows == null else (rows[0] as PackedInt64Array).find(m.get_instance_id())


## The member's boards out of its batch's (`key`) joined shadow (its own mesh casts now): its rows
## zeroed, so its instances shrink to a point; sent before this frame is drawn.
func _wood_zero(m: StructureMember, key: Variant) -> void:
	var i := _wood_row(m, key)
	if i < 0:
		return
	var rows: Array = _wood_rows[key]
	var counts: PackedInt32Array = rows[2]
	if counts[i] <= 0:
		return
	_wood_fill(_wood_group_of[key], (rows[1] as PackedInt32Array)[i], counts[i], PackedFloat32Array())
	counts[i] = -counts[i]
	rows[2] = counts


## `n` instances from `first` of group `g` set to `rows` (zeroed if it's empty).
func _wood_fill(g: String, first: int, n: int, rows: PackedFloat32Array) -> void:
	var e: Dictionary = _wood_shadows[g]
	var buf: PackedFloat32Array = e.buf
	e.buf = PackedFloat32Array()  # (its only holder while it's written: no copy of the whole on write)
	var at := first * 20
	if rows.is_empty():
		for i in range(at, at + n * 20):
			buf[i] = 0.0
	else:
		for i in rows.size():
			buf[at + i] = rows[i]
	e.buf = buf
	_wood_changed(g)


## The member drawn by its batch again (`key`; a board come to rest): its boards where they are now
## written back into its rows, or, if it has none there, its batch casts its own again.
func _wood_back(m: StructureMember, key: Variant) -> void:
	if not _wood_group_of.has(key):
		return
	var i := _wood_row(m, key)
	var boards := PackedFloat32Array()
	var bounds := [Vector3.INF, -Vector3.INF]
	var k := _board_rows(m, boards, PackedFloat32Array(), bounds)
	var rows: Array = _wood_rows.get(key, [])
	if i < 0 or k <= 0 or k != absi((rows[2] as PackedInt32Array)[i]):
		_wood_leave(key)
		return
	var g: String = _wood_group_of[key]
	_wood_fill(g, (rows[1] as PackedInt32Array)[i], k, boards)
	var counts: PackedInt32Array = rows[2]
	counts[i] = k
	rows[2] = counts
	var e: Dictionary = _wood_shadows[g]
	var box: AABB = e.box
	var grown := box.merge(AABB(bounds[0], (bounds[1] as Vector3) - (bounds[0] as Vector3)))
	if grown != box:
		e.box = grown
		(e.node as MultiMeshInstance3D).multimesh.custom_aabb = grown


## The batch casts its own again: every row of it still in the group's shadow zeroed (its members',
## and those of members it still draws till its rebuild).
func _wood_leave(key: Array) -> void:
	if not _wood_group_of.has(key):
		return
	var g: String = _wood_group_of[key]
	var rows: Array = _wood_rows.get(key, [])
	if not rows.is_empty():
		var firsts: PackedInt32Array = rows[1]
		var counts: PackedInt32Array = rows[2]
		for i in counts.size():
			if counts[i] > 0:
				_wood_fill(g, firsts[i], counts[i], PackedFloat32Array())
	_wood_group_of.erase(key)
	_wood_rows.erase(key)
	var node := _batches.get(key) as GeometryInstance3D
	if node and not _wood_off:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _wood_changed(g: String) -> void:
	_wood_dirty[g] = true
	if not _wood_queued:
		_wood_queued = true
		_wood_send.call_deferred()


## The changed groups' instances sent, once each, before the frame's drawn.
func _wood_send() -> void:
	_wood_queued = false
	for g: String in _wood_dirty:
		var e: Dictionary = _wood_shadows.get(g, {})
		if not e.is_empty() and is_instance_valid(e.node):
			(e.node as MultiMeshInstance3D).multimesh.buffer = e.buf
	_wood_dirty.clear()


## Join (on) or not (each batch casting its own): the A/B's switch (render_valley.gd --shadow-ab).
func join_wood_shadows(on: bool) -> void:
	_wood_off = not on
	for g: String in _wood_shadows:
		if is_instance_valid(_wood_shadows[g].node):
			(_wood_shadows[g].node as Node3D).visible = on
	for key: Array in _wood_group_of:
		var node := _batches.get(key) as GeometryInstance3D
		if node:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## How many joined wood shadows it casts, and how many batches cast through them (tests, the census).
func wood_shadow_count() -> Vector2i:
	return Vector2i(_wood_shadows.size(), _wood_group_of.size())


## How many draw calls its intact members take (tests, F3).
func batch_count() -> int:
	return _batches.size()


# --- Standing and falling -----------------------------------------------------------------------

## One of its members was damaged (after the structure's own handling, before the member's `damaged`):
## one signal a structure with the member in hand, for whoever watches every member of it (a kit prop's
## split, a barrel's leak). A connection a member (`m.damaged.connect(f.bind(m))`) is ~0.6 KB a member
## and keeps each one a node for good (MemberRows.can_sleep: "listened to", #2209).
signal member_hurt(m: StructureMember)

## One of its members was damaged (StructureMember._report_damage, before its `damaged` signal): out of
## its batch, and its loads checked again.
func member_damaged(m: StructureMember) -> void:
	unbatch(m)
	mark_dirty(m.member_id)
	settle_soon()
	member_hurt.emit(m)


## A member whose loads or strength changed since the last analysis (broken, holed, charred, a man
## on it, new from a cut, the ground gone under it): the next analysis works it, and what its
## load reaches, out again. Whatever breaks a member says so here (or the building stands wrong
## until the fire's next full check).
func mark_dirty(id: StringName) -> void:
	_dirty[id] = true
	_record_stale[id] = true


## Each member's LoadRecord (what the analysis reads of it), id -> record, taken again when it's
## been marked dirty since, or for an analysis from the top (`_record_round`): more-cores step 8.
var _records := {}
var _record_stale := {}
var _record_round := 0
## Analyses begun on it so far (FireSystem knows another has been since its own: a blast's settle).
var analysis_epoch := 0


## Its record as it stands (taken again if it's changed since the last).
func load_record(m: StructureMember) -> LoadRecord:
	var r: LoadRecord = _records.get(m.member_id)
	if r == null or r.taken_in != _record_round or _record_stale.has(m.member_id):
		if r == null:
			r = LoadRecord.new()
			_records[m.member_id] = r
		r.take(m, tuning, self)
		r.taken_in = _record_round
		_record_stale.erase(m.member_id)
	return r


## A member's record by its id: its node's (`load_record`), or, where it rests as a row, taken from the
## row with no member made (LoadRecord.take_row, #2209); null for one that's gone. Kept and taken again
## by the same rules either way: a record taken from a row is the member's own when it's made a node.
func record_of(id: StringName) -> LoadRecord:
	var m: StructureMember = members.get(id)
	if m != null:
		return load_record(m) if is_instance_valid(m) else null
	var row := sleep.rows.resting(id) if sleep != null and sleep.rows != null else -1
	if row < 0:
		return null
	if not _records_from_rows():
		return load_record(sleep.wake_row(row))
	var r: LoadRecord = _records.get(id)
	if r == null or r.taken_in != _record_round or _record_stale.has(id):
		if r == null:
			r = LoadRecord.new()
			_records[id] = r
		r.take_row(sleep.rows, row, tuning, self)
		r.taken_in = _record_round
		_record_stale.erase(id)
	return r


## The members whose record the native analysis holds (LoadCore; StructuralAnalysis._hand reads a
## member straight off its node or its row and hands it over), id -> the record round it was handed
## in. Kept and let go by `_records`' own rules: handed again when it's been marked dirty since, or
## for an analysis from the top.
var _records_core := {}


## Whether the native analysis's record of `id` still stands (`_records`' rule).
func record_held(id: StringName) -> bool:
	return _records_core.get(id, -1) == _record_round and not _record_stale.has(id)


## Member `id` has just been handed to the native analysis as it stands.
func record_read(id: StringName) -> void:
	_records_core[id] = _record_round
	_record_stale.erase(id)
	_records.erase(id)  # (a script record of it from before isn't it any more)


## Whether a resting row says all its record needs (a masonry structure's reads its wall by the member).
func _records_from_rows() -> bool:
	return true


## Every record to take again (an analysis from the top: anything changed without saying so is
## caught there).
func records_all_stale() -> void:
	_record_round += 1


## An analysis of it on a worker (FireSystem's) finished before anything else touches it.
func wait_analysis() -> void:
	if last_analysis != null:
		last_analysis.wait()


## The graph is new (built, or worked out again): the next analysis starts from the top.
func invalidate_analysis() -> void:
	wait_analysis()
	_analysis_valid = false
	_loosening = []
	_loose_clumps = []
	_taken = {}
	_dirty.clear()
	_records.clear()
	_records_core.clear()
	_record_stale.clear()


## An analysis of it as it stands, begun (`advance` to finish it, as FireSystem does a slice a
## frame): the last one brought up to date for what's changed since (a few dozen members), or
## from the top when there's no last one, the graph is new, `full` is asked, most of it changed,
## or `incremental` is off.
func start_analysis(full := false) -> StructuralAnalysis:
	wait_analysis()
	analysis_epoch += 1
	if not full and incremental and _analysis_valid and last_analysis != null \
			and _dirty.size() * 3 < member_count() and last_analysis.begin_update(self, _dirty, closure_stop):
		_dirty.clear()
		return last_analysis
	var t := Prof.start()
	var a := StructuralAnalysis.new(tuning)
	a.begin(self)
	Prof.stop(&"analysis_full_begin", t)
	last_analysis = a
	_analysis_valid = true
	_dirty.clear()
	return a



## Its first analysis, from the top, a slice a frame on a worker (WARM_SLICE members' records copied
## here, let go as they're done: #2121): so
## the first settle asked of it (a shot through a member) is an update of this one, not every
## member on that frame. A world without a SettleQueue settles whole on one frame: the valley's
## saloon's 7,600 members were a 0.9 s hitch on the gunfight's first broken member (#881). Awaited:
## done when it is, or once another analysis has taken it over (a settle does what's left itself).
## Deterministic: whole, on the tick it's asked.
const WARM_SLICE := 1500


func warm_analysis() -> void:
	if not collapses or not is_inside_tree() or (_analysis_valid and last_analysis != null):
		return
	var a := start_analysis(true)
	var epoch := analysis_epoch
	while a.left() > 0:
		a.prepare(WARM_SLICE)
		a.run_async()
		if World.deterministic:
			a.wait()
		while a.running():
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			if analysis_epoch != epoch:
				return
		a.wait()
		a.let_go_of_done()
		_records.clear()
		_records_core.clear()
	_geometry_let_go = true


## The first analysis now, all of it, on this call (a building made far from the start, during the
## load: TownMemory rests it straight after, so no later tick has to make it whole to analyse it).
## The same slices as `warm_analysis`, each waited for.
func warm_now() -> void:
	if not collapses or not is_inside_tree() or (_analysis_valid and last_analysis != null):
		return
	var a := start_analysis(true)
	while a.left() > 0:
		a.prepare(WARM_SLICE)
		a.run_async()
		a.wait()
		a.let_go_of_done()
		_records.clear()
		_records_core.clear()
	_geometry_let_go = true


## A finished analysis's working copies let go when it was of most of the building (#2121: the valley's
## first analyses kept a record, ~5 KB, and a geometry note, ~2 KB, for every member of every
## building). What it found stays, and an update takes again the few dozen records it needs; the
## ones updates have taken are kept (under RECORDS_KEPT). The geometry goes only the first time: a
## building analysed from the top again is burning or coming down, and works from it.
const RECORDS_KEPT := 512
var _geometry_let_go := false


func let_go_of_records() -> void:
	if last_analysis == null or last_analysis.busy() or last_analysis.left() > 0 \
			or _records.size() + _records_core.size() <= RECORDS_KEPT:
		return
	last_analysis.let_go()
	var old := _records.values()
	_records = {}
	_records_core = {}
	_record_stale.clear()
	var geometry := not _geometry_let_go
	_geometry_let_go = true
	_let_go_slowly(old, geometry)


## The records freed, and every member's geometry note with `geometry`, a few a tick: the saloon's
## 7,600 at once were ~85 ms of one frame. Another analysis begun meanwhile: it needs the notes, so
## what's left of them stay.
const LET_GO_A_TICK := 100
var _letting_go := 0


func _let_go_slowly(records: Array, geometry: bool) -> void:
	var epoch := analysis_epoch
	var i := 0
	_letting_go += 1  # (it doesn't rest meanwhile: `quiet`)
	while not records.is_empty() or geometry:
		records.resize(maxi(records.size() - LET_GO_A_TICK, 0))
		if geometry and analysis_epoch == epoch:
			for k in range(i, mini(i + LET_GO_A_TICK, _order.size())):
				_order[k].forget_analysis()
			i += LET_GO_A_TICK
		if i >= _order.size() or analysis_epoch != epoch:
			geometry = false
		if not is_inside_tree():
			break
		await get_tree().physics_frame
	_letting_go -= 1


## Settle soon, once however many times it's asked: in a world with a SettleQueue (a FireSystem's, the valley's) it works
## through it a slice of the building a frame (a big collapse was seconds on one frame); else at
## the end of this frame.
func settle_soon() -> void:
	if _wake_to_settle():
		return
	var q := SettleQueue.find(get_tree()) if is_inside_tree() else null
	if q and q.queue_settle(self):
		return
	if not _settle_pending:
		_settle_pending = true
		settle.call_deferred()


## Work out the loads again and let whatever can't stand break or fall, until it's stable.
## Returns the ids that broke or fell. Past `budget_ms` on this frame (under World.deterministic,
## its MEMBERS_A_MS members analysed), a SettleQueue in the world takes the rest a slice a frame (its
## queue), so a big collapse costs a few frames, never one long one; without one (tests, the labs'
## stands) it runs to the end.
func settle(budget_ms := INF, first_sliced := false) -> Array[StringName]:
	wait_analysis()
	_settle_pending = false
	var changed: Array[StringName] = []
	if not collapses or not is_inside_tree():
		return changed
	if budget_ms < INF and _wake_to_settle():
		return changed
	var budget: WorkBudget = WorkBudget.new(budget_ms, int(budget_ms * MEMBERS_A_MS)) if budget_ms < INF else null
	var first_over := SLICED_ABOVE if not first_sliced else mini(int(budget_ms * MEMBERS_A_MS), blast_first_whole)
	if budget_ms < INF and ((not _analysis_valid and member_count() > first_over) \
			or (_analysis_valid and last_analysis != null and last_analysis.left() > SLICE_LEFT) \
			or _dirty.size() > SETTLE_DIRTY_NOW or _settling_sliced()):
		# No analysis of it yet and it's big (the first is every member), one in progress a slice a
		# frame with much still to do (the fire's routine look), many changed members waiting, or
		# it's coming down a slice a frame already (a blast's settle, handed on: a piece of it
		# landing on a joist was a whole round on the frame after a stick, #538): a slice a frame
		# for this too.
		var q := SettleQueue.find(get_tree())
		if q and q.queue_settle(self):
			return changed
	while true:  # (each round breaks something, so it ends)
		var t_a := Prof.start()
		var a := start_analysis()
		if budget:
			budget.spend(a.left() + 1)
		a.advance(a.left())
		Prof.stop(&"settle_analyse", t_a)
		if budget and a.falling.size() > DROP_PER_ROUND:
			# A floor or more with nothing under it: taken loose a few members a tick (`loosen`), not all
			# of it on this frame.
			var q := SettleQueue.find(get_tree())
			if q and q.queue_settle(self):
				break
		var t_r := Prof.start()
		var more := apply_round(a, changed)
		Prof.stop(&"settle_apply", t_r)
		if not more:
			break
		if budget and budget.over():
			var q := SettleQueue.find(get_tree())
			if q and q.queue_settle(self):
				break
	return changed


## Some of it rests as rows and it has no analysis to bring up to date (the next is of every member):
## whoever wakes it (TownMemory) is asked to make it whole a slice a tick and settle it then. True if
## so (nothing done now). With an analysis, the update makes the few dozen members it reads itself.
func _wake_to_settle() -> bool:
	if sleep == null or sleep.asleep_n() == 0 or analysed() or sleep.manager == null or not collapses:
		return false
	sleep.want_whole = true
	sleep.want_settle = true
	return true


## The settle queue settling it already, a slice a frame (SettleQueue.settling).
func _settling_sliced() -> bool:
	var q := SettleQueue.find(get_tree())
	return q != null and q.settling(self)


## One round of settling from an analysis of it as it stands: the worst overloaded member snaps, and
## what has no load path falls. (What hangs is out of the sums already, so its falling now and not once
## nothing's over changes nothing that snaps: before #2326 it waited for that, in the air.) `sliced`
## (the settle queue): what hangs is taken loose first, a few members a tick (`loosen`), and falls a
## clump at a time as each is. True if something did (another round is due). FireSystem
## runs a burning building's rounds this way, an analysis spread over frames.
func apply_round(a: StructuralAnalysis, changed: Array[StringName] = [], sliced := false) -> bool:
	a.wait()
	wait_analysis()
	last_analysis = a
	var worst := a.worst_over()
	if worst != &"" and _gives_way(a, changed):
		return true  # (masonry: MasonryStructure)
	var wakes := _wakes == null
	if wakes:
		_wakes = []  # (the round's, all at once at its end)
	if worst != &"":
		# The worst goes first; the rest may be fine once the loads find new paths.
		var t_s := Prof.start()
		_snap(get_member(worst), a.critical_t_of(worst))
		Prof.stop(&"settle_snap", t_s)
		changed.append(worst)
	var fell := not a.falling.is_empty() and _let_fall(a.falling, changed, sliced)
	if wakes:
		var t_w := Prof.start()
		_wake_near_all(_wakes)
		_wakes = null
		Prof.stop(&"settle_wake", t_w)
	return worst != &"" or fell


## A round's share of what hangs falls (`apply_round`). True if some did, or is being taken loose for it
## (false if what's said to hang is nothing that can fall: a round that did nothing isn't done again).
func _let_fall(falling: Array[StringName], changed: Array[StringName], sliced: bool) -> bool:
	if not sliced:
		var fallen := _drop(falling, DROP_PER_ROUND)
		changed.append_array(fallen)
		return not fallen.is_empty()
	if _loose_clumps.is_empty() and _loosening.is_empty():
		loosen()
		if _loose_clumps.is_empty() and _loosening.is_empty():
			return false
	var n := 0
	while n < DROP_PER_ROUND and not _loose_clumps.is_empty():
		var clump: Array[StringName] = _loose_clumps.pop_front()
		for id in clump:
			_taken.erase(id)
		var standing := clump.filter(_hangs)
		var t := Prof.start()
		if standing.size() == clump.size():
			_drop_clump(clump)
		else:
			standing = _drop(standing)  # (some of it shot, or struck by what fell before it: what still holds together)
		Prof.stop(&"settle_drop", t)
		changed.append_array(standing)
		n += standing.size()
	return true


## What hangs with nothing under it, on its way down: the clump being taken loose and how many of it
## have been, the ones that are and wait for their round, and every member of either.
var _loosening: Array[StringName] = []
var _loosened := 0
var _loose_clumps: Array = []
var _taken := {}


## A tick's share of what hangs (LOOSEN_A_TICK, or more of a big clump) taken out of their batches, each drawn on its own from now
## where it stands (most of what a member's falling costs, ~0.1 ms here: its own mesh made), so a whole
## floor's clump goes on its tick without all that on it. How many it took. (The settle queue, on the
## ticks between a collapse's rounds.)
func loosen() -> int:
	if last_analysis == null or last_analysis.falling.is_empty():
		return 0
	var done := 0
	var count := maxi(LOOSEN_A_TICK, ceili(_loosening.size() / float(LOOSEN_WITHIN)))
	var t := Prof.start()
	while done < count:
		if _loosening.is_empty():
			_loosening = _next_clump()
			_loosened = 0
			if _loosening.is_empty():
				break
			count = maxi(count, ceili(_loosening.size() / float(LOOSEN_WITHIN)))
		while done < count and _loosened < _loosening.size():
			var m := get_member(_loosening[_loosened])
			_loosened += 1
			if m != null and not m.broken and (_batched.has(m) or m.resting()):
				unbatch(m)
				done += 1
		if _loosened >= _loosening.size():
			_loose_clumps.append(_loosening)
			_loosening = []
	Prof.stop(&"settle_loosen", t)
	return done


## The first of what hangs not on its way down yet, and everything hanging that it holds on to.
func _next_clump() -> Array[StringName]:
	var out: Array[StringName] = []
	for start in last_analysis.falling:
		if _taken.has(start) or not _hangs(start):
			continue
		var stack: Array[StringName] = [start]
		_taken[start] = true
		while not stack.is_empty():
			var id: StringName = stack.pop_back()
			out.append(id)
			for n in _clump_with(id):
				if not _taken.has(n) and _hangs(n):
					_taken[n] = true
					stack.append(n)
		break
	return out


## Found with nothing under it, and not fallen yet.
func _hangs(id: StringName) -> bool:
	if not last_analysis.is_gone(id):
		return false
	var m := get_member(id)
	return m != null and not m.broken


## Overloaded members that give way other than by snapping (masonry falls whole, all at once:
## MasonryStructure). True if some did; `changed` gets what fell.
func _gives_way(_a: StructuralAnalysis, _changed: Array[StringName]) -> bool:
	return false


## A falling member's shape as it goes loose (`cs`, already on its body): as built here; masonry
## sheds its share of the mortar (MasonryStructure).
func _loose_shape(_m: StructureMember, _cs: CollisionShape3D) -> void:
	pass


## What falls with a member that falls: what it touches (a building's timbers, nailed). Masonry:
## what it's still mortared to (MasonryStructure).
func _clump_with(id: StringName) -> Array[StringName]:
	return get_member(id).touches()


## Break a member outright (an axe, dynamite, the debug key): it falls and the rest settles.
func break_member(m: StructureMember, push := Vector3.ZERO) -> Array[StringName]:
	if m == null or m.broken or not is_instance_valid(m) or not collapses:
		return []
	if m.kind == &"glass":
		m.shatter(m.global_position, push.normalized() if push.length() > 0.01 else Vector3.DOWN)
		return [m.member_id]
	_snap(m, m.weakest_t(), push)
	var out: Array[StringName] = [m.member_id]
	out.append_array(settle(SETTLE_FRAME_MS))
	return out


## Break several members at once (a blast), each thrown by its own push, then settle once. A
## member with a stretch in `cuts` (Vector2(t0, t1), or null) has that stretch cut out instead.
##
## With a `budget` (a blast's tick), what doesn't fit in it waits, in the order given (the blast's:
## nearest first), and is broken BREAK_FRAME_MS a tick on the ticks after, the settle after the
## last (`breaking()`): the same members, what's furthest a few ticks later (its shock is there
## ~60 ms after a 20 m reach anyway). Returns what broke now.
func break_members(list: Array[StructureMember], pushes: Array[Vector3], cuts: Array = [], budget: WorkBudget = null) -> Array[StringName]:
	var out: Array[StringName] = []
	if not collapses:
		return out
	var todo := []
	for i in list.size():
		todo.append([list[i], pushes[i] if i < pushes.size() else Vector3.ZERO, cuts[i] if i < cuts.size() else null])
	if not _breaking.is_empty() or (budget and budget.over()):
		_breaking.append_array(todo)  # (behind what already waits: one settle at the end of it all)
		_now_breaking[self] = true
		return out
	return _break_some(todo, budget)


## Is a blast's breaking still under way (a slice a tick)?
func breaking() -> bool:
	return not _breaking.is_empty()


## Is any building's? (A kit prop's push waits for it: what shields it is what's still standing.)
static func any_breaking() -> bool:
	for st: Variant in _now_breaking.keys():
		if is_instance_valid(st) and not (st as Structure)._breaking.is_empty():
			return true
		_now_breaking.erase(st)
	return false


static var _now_breaking := {}


## The next tick's share of what a blast left.
func _break_waiting() -> void:
	# One budget a tick for every building's (a bundle's breaking is in three or four).
	var tick := Engine.get_physics_frames()
	if _tick_budget == null or _tick_budget_at != tick:
		_tick_budget = WorkBudget.new(BREAK_FRAME_MS, int(BREAK_FRAME_MS * BROKEN_A_MS))
		_tick_budget_at = tick
	if _tick_budget.over():
		return
	var todo := _breaking
	_breaking = []
	var t := Prof.start()
	_break_some(todo, _tick_budget)
	Prof.stop(&"blast_break_after", t)


static var _tick_budget: WorkBudget
static var _tick_budget_at := -1


func _break_some(todo: Array, budget: WorkBudget) -> Array[StringName]:
	var out: Array[StringName] = []
	var structural := false
	_wakes = []
	for i in todo.size():
		if budget and i > 0 and budget.over():
			_breaking = todo.slice(i)
			_now_breaking[self] = true
			break
		var m: StructureMember = todo[i][0]
		if m == null or not is_instance_valid(m) or m.broken:
			continue
		if budget:
			budget.spend()
		var push: Vector3 = todo[i][1]
		var cut: Variant = todo[i][2]
		var t_b := Prof.start()
		if m.kind == &"glass":
			m.shatter(m.global_position, push.normalized() if push.length() > 0.01 else Vector3.DOWN)
			Prof.stop(&"blast_glass", t_b)
		elif cut is Vector2:
			cut_member(m, (cut as Vector2).x, (cut as Vector2).y, push)
			Prof.stop(&"blast_cut", t_b)
		else:
			# Where the blast hit it, if it says; else where it's weakest.
			_snap(m, float(m.get_meta(&"blast_t", m.weakest_t())), push)
			Prof.stop(&"blast_snap", t_b)
		out.append(m.member_id)
		structural = structural or m.kind != &"glass"
	_wake_near_all(_wakes)
	_wakes = null
	if structural:
		_broke_some = true
	if not _breaking.is_empty():
		return out
	structural = _broke_some
	_broke_some = false
	# Panes carry nothing: a building that only lost glass doesn't need its loads worked out again
	# (a whole building's analysis, ~0.1 s for the saloon, for a window across the street).
	if structural:
		var t_s := Prof.start()
		out.append_array(settle(SETTLE_FRAME_MS, true))
		Prof.stop(&"blast_settle", t_s)
	return out


## Cut the stretch `t0`..`t1` (along it, from its middle) out of a member, as a charge tears a
## hole in a board: the stretch flies as short pieces (thrown by `push`), and what's left either
## side stays in the frame as a member of its own (`<id>/a`, `<id>/b`), resting on whatever held
## that part of it. An end shorter than CUT_MIN_PIECE goes with the stretch. The member itself is
## broken (its record: `cut` meta, `to_dict`'s "cuts"). Returns the pieces left standing.
func cut_member(m: StructureMember, t0: float, t1: float, push := Vector3.ZERO, quiet := false) -> Array[StructureMember]:
	var left: Array[StructureMember] = []
	if m == null or not is_instance_valid(m) or m.broken or m.consumed:
		return left
	var length := m.length()
	var half := length * 0.5
	var lo := clampf(minf(t0, t1), -half, half)
	t1 = clampf(maxf(t0, t1), -half, half)
	t0 = lo
	if t0 - -half < CUT_MIN_PIECE:
		t0 = -half
	if half - t1 < CUT_MIN_PIECE:
		t1 = half
	var t_u := Prof.start()
	unbatch(m)
	Prof.stop(&"cut_unbatch", t_u)
	m.broken = true
	mark_dirty(m.member_id)
	m.set_meta(&"cut", Vector2(t0, t1))
	for c in m.get_children():
		if c is MeshInstance3D or c is CollisionShape3D:
			c.queue_free()
	m.pieces = []
	var ai := m.axis_index()
	var t_e := Prof.start()
	var base := String(m.member_id).trim_prefix(String(structure_id) + "/")
	for side in 2:
		var a := -half if side == 0 else t1
		var b := t0 if side == 0 else half
		if b - a < CUT_MIN_PIECE:
			continue
		var size := m.size
		size[ai] = b - a
		var offset := Vector3.ZERO
		offset[ai] = (a + b) * 0.5
		var p := add_member("%s/%s" % [base, "a" if side == 0 else "b"], m.kind, m.wood, size, m.transform * offset, m.transform.basis)
		p.set_meta(&"cut_from", m.member_id)
		if m.look != &"":
			p.look = m.look
		_batch_new(p)
		mark_dirty(p.member_id)
		p.temperature = m.temperature
		p.char_depth = m.char_depth
		p.wet = m.wet
		left.append(p)
	Prof.stop(&"cut_ends", t_e)
	var t_l := Prof.start()
	_relink(m, left)
	Prof.stop(&"cut_relink", t_l)
	var t_c := Prof.start()
	m.set_meta(&"cut_pieces", left)
	if quiet:
		# A save's cut made again (`from_dict`): the pieces stand, nothing flies or sounds.
		Events.member_broken.emit(m.member_id)
		Events.member_cut.emit(m, left)
		return left
	# The stretch, in pieces about a hand-span long, thrown: their dice thrown now (as they always
	# were, so they fly the same), the bodies made as the tick has room (SpawnQueue, #538).
	var n := maxi(1, ceili((t1 - t0) / CUT_CHUNK))
	var throws: Array = []
	for k in n:
		var spread := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 1.0), _rng.randf_range(-1, 1)) * 0.25
		var v := push * _rng.randf_range(0.6, 1.1) + spread * push.length()
		var w := Vector3(_rng.randf_range(-12, 12), _rng.randf_range(-12, 12), _rng.randf_range(-12, 12))
		throws.append([v, w])
	SpawnQueue.run(self, _make_chunks.bind(m, m.global_transform, t0, t1, throws, length + 2.0, Engine.get_physics_frames()), n)
	Prof.stop(&"cut_chunks", t_c)
	var t_w := Prof.start()
	if _wakes is Array:
		_wakes.append([m.global_position, length + 2.0])  # (break_members wakes them all at once)
	else:
		_wake_near(m.global_position, length + 2.0)
	_play(&"timber_crack", m.global_position)
	Prof.stop(&"cut_wake", t_w)
	var t_s := Prof.start()
	Events.member_broken.emit(m.member_id)
	Events.member_cut.emit(m, left)
	Prof.stop(&"cut_signals", t_s)
	return left


## A cut stretch's flying pieces (cut_member): `throws` their velocities and spins, one each,
## `place` where the member was. Woken round it after, as for any break.
func _make_chunks(m: StructureMember, place: Transform3D, t0: float, t1: float, throws: Array, wake: float, tick: int) -> void:
	if not is_inside_tree() or not is_instance_valid(m):
		return
	var length := m.length()
	var ai := m.axis_index()
	var n := throws.size()
	for k in n:
		var ca := t0 + (t1 - t0) * k / n
		var cb := t0 + (t1 - t0) * (k + 1) / n
		var size := m.size
		size[ai] = cb - ca
		var offset := Vector3.ZERO
		offset[ai] = (ca + cb) * 0.5
		var rb := _new_rubble([m.member_id])
		rb.global_transform = place * Transform3D(Basis(), offset)
		var mi := MeshInstance3D.new()
		mi.mesh = MemberMesh.box(size)
		mi.material_override = WoodMaterials.get_material(m.drawn_wood(), hash(m.member_id) + k)
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.shape = _box_shape(size)
		rb.add_child(cs)
		rb.mass = maxf(m.weight(tuning) / 9.81 * (cb - ca) / length, 0.05)
		# Short pieces are small debris (you walk through them), as wood chips are.
		if maxf(size.x, maxf(size.y, size.z)) < Fittings.SMALL:
			rb.collision_layer = Layers.DEBRIS
			rb.collision_mask = Layers.WORLD if "--lab-debris-solo" in _lab_args else Layers.DEBRIS_MASK
		rb.linear_velocity = throws[k][0]
		rb.angular_velocity = throws[k][1]
		rb.set_meta(&"start_v", rb.linear_velocity)
	if tick != Engine.get_physics_frames():
		_rewake.call_deferred(place.origin, wake)  # made after the cut's own wake: theirs


## The pieces left of `old` take its place in the support graph: each touches, rests on and holds
## up whichever of `old`'s neighbours its own box meets (the rules of infer_supports, worked for
## them alone: the whole building's would be thousands of box tests).
func _relink(old: StructureMember, pieces: Array[StructureMember]) -> void:
	var boxes := {}
	for p in pieces:
		boxes[p] = p.structure_aabb()
		_place_in_stack(p, boxes[p])
	for id: StringName in old.touches():
		var o := get_member(id)
		if o == null:
			continue
		var obox := o.structure_aabb()
		o.forget_link(old.member_id)
		o.forget_analysis()
		for p in pieces:
			_link(p, boxes[p], o, obox)
			_link(o, obox, p, boxes[p])
		# What it rests on has changed: its record's taken again (#2326: a joist left on its post's stub was worked
		# out without it, and stood at three times its limit).
		mark_dirty(o.member_id)
	_by_stack.clear()


## An overloaded member snaps at `t` along its length into two falling pieces (short ones just
## fall whole).
func _snap(m: StructureMember, t: float, push := Vector3.ZERO) -> void:
	unbatch(m)
	m.broken = true
	mark_dirty(m.member_id)
	var length := m.length()
	var ai := m.axis_index()
	var mi: MeshInstance3D = null
	var cs: CollisionShape3D = null
	for c in m.get_children():
		if c is MeshInstance3D and mi == null:
			mi = c
		elif c is CollisionShape3D and cs == null:
			cs = c
	if mi == null or cs == null or m.consumed:
		return  # burnt away already: nothing left to fall (the soak found one snapped after)
	var new_pieces: Array = []
	if length < 0.4 or absf(t) > length * 0.5 - 0.1:
		if cs.disabled:
			# A shattered pane: nothing solid to fall (a body with no shape falls through the ground).
			mi.queue_free()
			return
		var rb := _new_rubble([m.member_id])
		rb.global_transform = m.global_transform
		if not cs.shape is BoxShape3D:
			cs.shape = _box_shape(m.size)  # carved (concave): a moving body takes its box
		mi.reparent(rb, true)
		cs.reparent(rb, true)
		rb.mass = maxf(m.weight(tuning) / 9.81, 0.3)
		rb.linear_velocity = push
	else:
		var cut := t + length * 0.5  # from the member's start
		for side in 2:
			var piece_len := cut if side == 0 else length - cut
			var piece_size := m.size
			piece_size[ai] = piece_len
			var offset := Vector3.ZERO
			offset[ai] = (-length * 0.5 + piece_len * 0.5) if side == 0 else (length * 0.5 - piece_len * 0.5)
			var rb := _new_rubble([m.member_id])
			rb.global_transform = m.global_transform * Transform3D(Basis(), offset)
			var kick := Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1)).normalized()
			if m.is_upright() and side == 1:
				# The top of a snapped post kicks out past the stump and topples.
				var width := minf(m.cross_section().x, m.cross_section().y)
				rb.global_position += kick * width * 0.7 + Vector3.UP * 0.01
				rb.global_basis = Basis(Vector3(kick.z, 0.0, -kick.x), deg_to_rad(10.0)) * rb.global_basis
			var pmi := MeshInstance3D.new()
			pmi.mesh = MemberMesh.box(piece_size)
			pmi.material_override = WoodMaterials.get_material(m.drawn_wood(), hash(m.member_id))
			rb.add_child(pmi)
			var pcs := CollisionShape3D.new()
			pcs.shape = _box_shape(piece_size)
			rb.add_child(pcs)
			new_pieces.append([pmi, pcs])
			rb.mass = maxf(m.weight(tuning) / 9.81 * piece_len / length, 0.2)
			# The two halves fold down about the break, never tidily: a snapped post doesn't stay
			# stacked on its own stump.
			kick *= 0.6
			rb.linear_velocity = push + kick * (0.3 if side == 0 else 1.0)
			rb.angular_velocity = m.global_basis.x.cross(Vector3.UP) * (0.4 if side == 0 else -0.4) \
					+ Vector3(kick.z, 0.0, -kick.x) * 1.5
			rb.set_meta(&"start_v", rb.linear_velocity)
		mi.queue_free()
		cs.queue_free()
		m.pieces = new_pieces
		m.set_meta(&"snapped", true)
		_own_fire_look(m)
	if _wakes is Array:
		_wakes.append([m.global_position, m.length() + 2.0])  # (break_members wakes them all at once, as a cut's)
	else:
		_wake_near(m.global_position, m.length() + 2.0)
	_play(&"timber_crack", m.global_position)
	Events.member_broken.emit(m.member_id)


## Members with nothing holding them up fall; those still touching each other fall together as
## one piece. Up to `at_most` members (whole clumps; every one by default): the ids that fell.
func _drop(ids: Array[StringName], at_most := 0) -> Array[StringName]:
	var fallen: Array[StringName] = []
	var left := {}
	for id in ids:
		left[id] = true
	while not left.is_empty():
		if at_most > 0 and fallen.size() >= at_most:
			break
		var start: StringName = left.keys()[0]
		var clump: Array[StringName] = []
		var stack: Array[StringName] = [start]
		left.erase(start)
		while not stack.is_empty():
			var id: StringName = stack.pop_back()
			clump.append(id)
			for n in _clump_with(id):
				if left.has(n):
					left.erase(n)
					stack.append(n)
		fallen.append_array(clump)
		_drop_clump(clump)
	return fallen


## One clump (`_drop`, `_let_fall`) goes loose as one piece.
func _drop_clump(clump: Array[StringName]) -> void:
	# Made up whole before it goes in (its shapes and meshes in it as it enters the world, not
	# each one added to a body already there: a kit prop's ~20 members, #538).
	var rb := _new_rubble(clump, false)
	var first := get_member(clump[0])
	var at := Transform3D(Basis(), first.global_position)
	var host := _rubble_host() as Node3D
	rb.transform = host.global_transform.affine_inverse() * at if host else at
	var to_rb := at.affine_inverse()
	var mass := 0.0
	var spread: Array = []  # (mass_by_members: each member's [kg, centre, basis, size] in the body's space)
	for id in clump:
		var m := get_member(id)
		unbatch(m, false, true)
		m.broken = true
		mark_dirty(id)
		mass += m.weight(tuning) / 9.81
		if mass_by_members:
			var in_rb := to_rb * m.global_transform
			spread.append([m.weight(tuning) / 9.81, in_rb.origin, in_rb.basis, m.size])
		# Its mesh and shape into the body where they are (as reparent(rb, true) put them).
		var at_m := m.global_transform
		for c in m.take_parts():
			c.transform = to_rb * (at_m * c.transform)
			c.set_meta(&"member", id)  # (whose it is in the body: Dents finds a plate's mesh and shape)
			rb.add_child(c)
			if c is CollisionShape3D:
				_loose_shape(m, c as CollisionShape3D)  # (masonry: the stone without its mortar)
			if c is CollisionShape3D and not (c as CollisionShape3D).shape is BoxShape3D:
				# Carved (concave): a moving body takes its box, as in _snap, or it falls
				# through the ground (a blasted sign, the nightly soak, 2026-10-13).
				(c as CollisionShape3D).shape = _box_shape(m.size)
	_enter_rubble(rb)
	for id in clump:
		Events.member_broken.emit(id)
	if not has_solid_shape(rb):
		# Only shattered glass or burnt-away members: no shape to land with (it'd fall for ever).
		rubble.erase(rb)
		rb.queue_free()
		return
	rb.mass = maxf(mass, 0.3)
	if mass_by_members and spread.size() > 1:
		_weigh_by_members(rb, spread)
	if _wakes is Array:
		_wakes.append([rb.global_position, 6.0])
	else:
		_wake_near(rb.global_position, 6.0)


## A body's centre of weight and its turning inertia from its members' own weights (heavy iron
## plates high on a coach of pine and oak), not from its shapes' volumes as the physics would have
## them (Jolt spreads a body's mass evenly through its shapes). Each member a solid box; the
## inertia about the centre by the parallel axis rule, its diagonal in the body's axes (the body
## turned square to the structure: a kit prop standing as built).
func _weigh_by_members(rb: RigidBody3D, spread: Array) -> void:
	var total := 0.0
	var com := Vector3.ZERO
	for e: Array in spread:
		total += float(e[0])
		com += (e[1] as Vector3) * float(e[0])
	if total <= 0.0:
		return
	com /= total
	var ix := 0.0
	var iy := 0.0
	var iz := 0.0
	for e: Array in spread:
		var kg := float(e[0])
		var sz: Vector3 = e[3]
		var b: Basis = (e[2] as Basis).orthonormalized()
		var own := Vector3(sz.y * sz.y + sz.z * sz.z, sz.x * sz.x + sz.z * sz.z, sz.x * sz.x + sz.y * sz.y) * kg / 12.0
		# The box's tensor turned into the body's axes: R diag(own) R^T, its diagonal.
		for axis in 3:
			var row := Vector3(b.x[axis], b.y[axis], b.z[axis])
			var v := row.x * row.x * own.x + row.y * row.y * own.y + row.z * row.z * own.z
			if axis == 0:
				ix += v
			elif axis == 1:
				iy += v
			else:
				iz += v
		var d := (e[1] as Vector3) - com
		ix += kg * (d.y * d.y + d.z * d.z)
		iy += kg * (d.x * d.x + d.z * d.z)
		iz += kg * (d.x * d.x + d.y * d.y)
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = com
	rb.inertia = Vector3(ix, iy, iz)


## Rubble asleep near something that just gave way wakes up (it may have been resting on it).
func _wake_near(at: Vector3, radius: float) -> void:
	RubbleSleep.disturbed(self, at, radius)
	for rb in rubble:
		if is_instance_valid(rb) and rb.global_position.distance_to(at) < radius:
			rb.sleeping = false
	_rewake.call_deferred(at, radius)


## Rubble asleep near any of several spots (`spheres`: [at, radius]) wakes, in one pass over it
## (a blast's 31 cuts were 31 passes over every piece of rubble, and as many again deferred, #538).
func _wake_near_all(spheres: Array) -> void:
	if spheres.is_empty():
		return
	for sp: Array in spheres:
		RubbleSleep.disturbed(self, sp[0], float(sp[1]))
	for rb in rubble:
		if is_instance_valid(rb) and _near_any(rb.global_position, spheres):
			rb.sleeping = false
	_rewake_all.call_deferred(spheres)


static func _near_any(p: Vector3, spheres: Array) -> bool:
	for sp: Array in spheres:
		if p.distance_to(sp[0]) < float(sp[1]):
			return true
	return false


func _rewake_all(spheres: Array) -> void:
	for rb in rubble:
		if is_instance_valid(rb) and _near_any(rb.global_position, spheres):
			rb.sleeping = false
			var v: Vector3 = rb.get_meta(&"start_v", Vector3.ZERO)
			if v != Vector3.ZERO and rb.linear_velocity.is_zero_approx():
				rb.linear_velocity = v
			rb.remove_meta(&"start_v")


func _rewake(at: Vector3, radius: float) -> void:
	for rb in rubble:
		if is_instance_valid(rb) and rb.global_position.distance_to(at) < radius:
			rb.sleeping = false
			var v: Vector3 = rb.get_meta(&"start_v", Vector3.ZERO)
			if v != Vector3.ZERO and rb.linear_velocity.is_zero_approx():
				rb.linear_velocity = v
			rb.remove_meta(&"start_v")


## Has this body a shape left to land with? Not a shattered pane's (disabled) nor one going this
## frame (a member burnt away as it fell: the nightly soak, 2026-10-13, found a sign falling
## through the ground with nothing left to hold it up).
static func has_solid_shape(body: Node) -> bool:
	return body.get_children().any(func(c: Node) -> bool:
		return c is CollisionShape3D and not (c as CollisionShape3D).disabled and not c.is_queued_for_deletion())


## `enter`: into the world now (else it's made up first: _enter_rubble).
static var _rubble_material: PhysicsMaterial


## A piece reports what it touches (its `body_entered`: _on_rubble_hit) only while it's moving fast
## enough to matter: faster than this share of the tuning's harmless_speed, on; slower than
## REPORT_OFF of it, off (#626). Jolt's bodies that report contacts lose its manifold reduction
## (Godot's JoltBody3D), so every face against a face is a contact of its own: the farmhouse's
## collapse spent ~26 ms of Jolt's step a tick on ~500 pieces settling, and its piles jostled longer
## before they slept. Over a dug tile too (#642: a crater's ~150 pieces reporting for good were ~30
## ms of the step a tick under Sean's two sticks): Ground.rescue finds a slow piece caught under the
## field by its points, not its contacts.
const REPORT_ON := 0.5
const REPORT_OFF := 0.35
const REPORTED := 4

## The collapse-cost lab's switches (#626; measuring only): `-- --rubble-ccd=off` no piece swept,
## `-- --rubble-contacts=off` no piece reports what it touches, `-- --rubble-contacts=always` every
## piece does, as before #626.
static var _lab_args := OS.get_cmdline_user_args()
static var lab_ccd := not "--rubble-ccd=off" in _lab_args
static var lab_contacts := not "--rubble-contacts=off" in _lab_args
static var lab_contacts_always := "--rubble-contacts=always" in _lab_args


func _new_rubble(ids: Array[StringName], enter := true) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.name = "Rubble"
	rb.collision_layer = Layers.WORLD
	rb.collision_mask = Layers.WORLD | Layers.PEOPLE | Layers.BODY_PARTS
	rb.contact_monitor = lab_contacts
	rb.max_contacts_reported = REPORTED if lab_contacts else 0  # (a new piece is falling: _report)
	rb.continuous_cd = lab_ccd
	rb.set_meta(&"members", ids)
	if _rubble_material == null:
		_rubble_material = PhysicsMaterial.new()
		_rubble_material.friction = 0.8
		_rubble_material.bounce = 0.05
	rb.physics_material_override = _rubble_material  # (one for all: nothing changes it after)
	rb.add_to_group(&"rubble")
	if enter:
		_enter_rubble(rb)
	return rb


## Where a piece of it's put when it falls (its parent, else itself).
func _rubble_host() -> Node:
	return get_parent() if get_parent() else self


## A new piece into the world, one of its rubble.
func _enter_rubble(rb: RigidBody3D) -> void:
	_rubble_host().add_child(rb)
	rb.body_entered.connect(_on_rubble_hit.bind(rb))
	rubble.append(rb)
	RubbleRest.watch(rb)
	PartsSync.toucher(rb)  # (men near it awake move their parts with them: #1471)
	RubbleSleep.for_node(rb)  # (the piles it lands in put to sleep once they've stopped, #585)


func _physics_process(delta: float) -> void:
	var t := Prof.start()
	_physics_step(delta)
	Prof.stop(&"structures", t)
	if _rebuild_queued and not _rebuild_timed and _batch_task < 0 and not _batch_dirty.is_empty():
		_rebuild_dirty_batches()  # (within the drawn frame's budget, every structure's together)


func _physics_step(delta: float) -> void:
	if not _breaking.is_empty():
		_break_waiting()
	_sound_cooldown = maxf(_sound_cooldown - delta, 0.0)
	var lost: Array[RigidBody3D] = []
	var ground := _dug_ground()
	var tick := Engine.get_physics_frames()
	var on2 := tuning.harmless_speed * REPORT_ON
	on2 *= on2
	var off2 := tuning.harmless_speed * REPORT_OFF
	off2 *= off2
	var gated := lab_contacts and not lab_contacts_always
	for rb in rubble:
		if is_instance_valid(rb) and not rb.sleeping:
			var v := rb.linear_velocity
			if gated and v.length_squared() <= off2 and rb.max_contacts_reported == 0:
				# Awake and barely moving, its contacts not reported: no landing of its to read its speed for
				# (`_on_rubble_hit`), only whether it's still over the ground, a share of them a tick (#2326: a
				# long fall keeps hundreds awake, lying there).
				if (tick + rb.get_instance_id()) % RESCUE_TICKS == 0:
					if rb.global_position.y < lost_below:
						lost.append(rb)
					elif ground:
						ground.rescue(rb)
				continue
			if v.length_squared() > RUNAWAY_SPEED * RUNAWAY_SPEED:
				v = _runaway(rb, v, lost)
			rb.set_meta(&"v", v)
			rb.set_meta(&"w", rb.angular_velocity)
			if gated and not rb.freeze and not rb.has_meta(&"dent_watch"):  # (Dents.Watch reads its contacts)
				_report(rb, v.length_squared(), on2, off2, tick)
			if rb.global_position.y < lost_below:
				lost.append(rb)
			elif ground and (tick + rb.get_instance_id()) % RESCUE_TICKS == 0:
				ground.rescue(rb)
	for rb in lost:
		# Gone through the ground somehow: a piece falling for ever costs the physics every frame.
		push_warning("rubble %s fell through the ground at %s; removed" % [rb.get_meta(&"members", []), rb.global_position])
		rubble.erase(rb)
		rb.queue_free()


## A piece thrown by the physics (RUNAWAY_SPEED): slowed, or lost if it's gone to a non-number.
func _runaway(rb: RigidBody3D, v: Vector3, lost: Array[RigidBody3D]) -> Vector3:
	runaways += 1
	var p := rb.global_position
	var bad := not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z) and is_finite(p.x) and is_finite(p.y) and is_finite(p.z))
	if runaways <= 5:
		push_warning("rubble %s thrown at %.0f m/s at %s by the physics: %s (#624)" % [rb.get_meta(&"members", []),
				v.length(), p, "removed (not a number)" if bad else "slowed to %.0f" % RUNAWAY_SPEED])
	if bad:
		if not lost.has(rb):
			lost.append(rb)
		return Vector3.ZERO
	v = v.normalized() * RUNAWAY_SPEED
	rb.linear_velocity = v
	rb.angular_velocity = rb.angular_velocity.limit_length(50.0)
	return v


## Its contacts reported while it's fast, not while it settles (REPORT_ON).
## Changing it wakes the body (Godot's JoltBody3D), so it's only changed on an awake one, and with
## a gap between on and off so a piece at the line doesn't flicker. Turned on, its first reports
## are what it already touched: `_on_rubble_hit` lets them pass (`reports_from`).
func _report(rb: RigidBody3D, speed2: float, on2: float, off2: float, tick: int) -> void:
	var reporting := rb.max_contacts_reported > 0
	var want := reporting
	if speed2 > on2:
		want = true
	elif speed2 < off2:
		want = false
	if want == reporting:
		return
	rb.max_contacts_reported = REPORTED if want else 0
	if want:
		rb.set_meta(&"reports_from", tick)


## The ground, if any of it's been dug (its dug tiles are a height field a piece can be pressed
## through, Ground.rescue); null where it hasn't, or there's none.
func _dug_ground() -> Ground:
	if _ground == null or not is_instance_valid(_ground):
		if not is_inside_tree():
			return null
		_ground = Ground.of(get_tree())
		if _ground == null:
			return null
	return _ground if not _ground.tiles.is_empty() else null


## How long (physics frames) the pieces a man's blow broke off spare him (`broken_by`, set by HumanBody's
## clip blow): long enough for a piece leaving with his boot to clear his leg.
const BREAKER_SPARED_FRAMES := 30


## Falling timber lands on something: hard enough and it breaks what it hits; a piece of several
## members breaks up.
func _on_rubble_hit(other: Node, rb: RigidBody3D) -> void:
	if not is_instance_valid(rb):
		return
	var v: Vector3 = rb.get_meta(&"v", rb.linear_velocity)
	var speed := v.length()
	if speed < tuning.harmless_speed:
		return
	if Engine.get_physics_frames() - int(rb.get_meta(&"reports_from", -10)) <= 1:
		return  # (just turned on: what it was already touching, not a landing: _report)
	if other is RigidBody3D:
		RubbleSleep.let_go(other, " (landed on)")  # (a piece held still that this lands on: its own again, #585)
	if other is StructureCell:
		other = member_near(other, rb.global_position) as Node  # (a resting building's board: made again, #2200)
	var energy := 0.5 * rb.mass * speed * speed
	if other.has_meta(&"human_body") and energy > 5.0:
		# Timber coming down on someone: once per piece per person.
		var person: Object = other.get_meta(&"human_body")
		var hurt: Array = rb.get_meta(&"hurt", [])
		# A man getting up: what he's lying among is shoved aside by his own body as it's stood up (a
		# rig moved by hand, at any speed), not falling on him. Earl among his chair's pieces took its
		# 9 kg seat as a 3,900 J blow to the belly each time he rose, and never got up (#834, #875).
		if person.get(&"rising") == true:
			return
		# Going away from him, it isn't striking him: a piece he walked into and shoved on (#1248: Earl,
		# up among the card table's pieces, broke a hand and a foot on the pedestal he pushed along).
		var toward := (other as Node3D).global_position - rb.global_position
		var away := toward.length() > 0.001 and v.dot(toward.normalized()) < 0.0
		# The man whose boot just broke it: the piece leaves at his boot's speed, against his own leg
		# (No Law's kicked chair: Cody went down to his own kick's spindle, #887). Spared a moment.
		var by: Array = get_meta(&"broken_by", [])
		if by.size() == 2 and by[0] == person and Engine.get_physics_frames() - int(by[1]) <= BREAKER_SPARED_FRAMES:
			hurt.append(person)
			rb.set_meta(&"hurt", hurt)
		if not away and not hurt.has(person):
			# What it brings into him where it touches, as for a member (`strike`): a board flung along
			# past his legs isn't a blow of all it carries (#1364: the hideout's kicked door, a 7.7 kg
			# board thrown up beside Joe's feet at 7 m/s and grazing his capsule, broke his foot with
			# its whole 210 J, and the scene waited on him for good).
			var st := strike(rb, other, v, energy)
			var j: float = st[0]
			if j > 5.0:
				hurt.append(person)
				rb.set_meta(&"hurt", hurt)
				person.call_deferred(&"take_blow", other, j, st[2], v.normalized(), sqrt(2.0 * float(st[1]) * j))
	if other is StructureMember and not (other as StructureMember).broken:
		var hit := other as StructureMember
		var struck := struck_energy(rb, hit, v, energy)
		if struck > tuning.impact_toughness * hit.volume():
			var owner_structure := hit.get_parent() as Structure
			if owner_structure:
				owner_structure.break_member.call_deferred(hit, v * 0.3)
	if energy > 300.0 and _sound_cooldown <= 0.0:
		_sound_cooldown = 0.25
		_play(&"timber_crash", rb.global_position)
		ImpactEffects.burst(get_parent(), rb.global_position, Vector3.UP, Color(0.66, 0.56, 0.44), 18, 1.4, 0.07)
	var ids: Array = rb.get_meta(&"members", [])
	if breaks_up and ids.size() > 1 and speed > tuning.break_up_speed:
		_break_up.call_deferred(rb)


## What a falling piece gives the member it strikes: not all it carries, but what its point of
## contact brings into the struck face, ½·m_eff·vₙ² (the impulse of a rigid body striking at a
## point: m_eff = 1/(1/m + (r×n)·I⁻¹(r×n)), r from its centre of mass to the contact, n the contact's
## normal, vₙ the speed of that point along n; Mirtich & Canny, "Impulse-based simulation of rigid
## bodies", 1995). A floor's whole bay of boards (#1357: 264 kg, 7 m by 3 m) coming down flat and
## catching its edge on a post's top or the next bay's board ends strikes them with what its edge
## brings, ~50 kg's worth at 4 m/s, not all 264 kg's 2,000 J: counted whole, whether it caught them
## at speed (whatever the solver's order gave) brought down the next bay through the post. A piece
## glancing past along a face brings nothing into it. `whole` (½·m·v², all it carries) where the
## engine has no contact with it to read (it can't be more).
static func struck_energy(rb: RigidBody3D, other: Node, v: Vector3, whole: float) -> float:
	return strike(rb, other, v, whole)[0]


## `struck_energy`'s whole working: [the energy it brings (J), the mass it strikes with (m_eff, kg),
## where (the centre of its contacts with `other`)]. The speed is taken against `other`'s own where
## it moves (a man's animated limb), and never counts for more than the piece's ½·m·v² (a limb
## moving into a resting board isn't the board's blow). Where the engine has no contact to read:
## [whole, its mass, its centre].
static func strike(rb: RigidBody3D, other: Node, v: Vector3, whole: float) -> Array:
	var st := PhysicsServer3D.body_get_direct_state(rb.get_rid())
	if st == null or rb.mass <= 0.0:
		return [whole, rb.mass, rb.global_position]
	var id := other.get_instance_id()
	var w: Vector3 = rb.get_meta(&"w", rb.angular_velocity)
	var com := rb.global_position + st.center_of_mass
	var inv_i := st.inverse_inertia
	var axes := st.principal_inertia_axes.orthonormalized()
	# Where it touches the member, all its points together (a flat landing across a joist is one
	# blow through near its centre of mass, not four corners' worth).
	var at := Vector3.ZERO
	var n := Vector3.ZERO
	var count := 0
	for i in st.get_contact_count():
		if st.get_contact_collider_id(i) != id:
			continue
		var ni := st.get_contact_local_normal(i)
		if n.dot(ni) < 0.0:
			ni = -ni
		n += ni
		at += st.get_contact_local_position(i)
		count += 1
	if count == 0 or n.length_squared() < 0.01:
		return [whole, rb.mass, rb.global_position]
	n = n.normalized()
	var r := at / count - com
	var vp := v + w.cross(r)
	if other is CollisionObject3D and not other is RigidBody3D:
		# (a falling member or a limp man's part is a RigidBody: its own speed is the solver's, after
		# the hit; an animated limb's is how it's being moved)
		var ost := PhysicsServer3D.body_get_direct_state((other as CollisionObject3D).get_rid())
		if ost:
			vp -= ost.get_velocity_at_local_position(com + r - (other as Node3D).global_position)
	var vn := vp.dot(n)
	# (r×n) on its principal axes, through its inverse inertia about them.
	var rn := axes.transposed() * r.cross(n)
	var k := 1.0 / rb.mass + rn.x * rn.x * inv_i.x + rn.y * rn.y * inv_i.y + rn.z * rn.z * inv_i.z
	var best := 0.5 * vn * vn / k
	return [minf(best, whole), 1.0 / k, com + r]


## A fallen piece of several members comes apart into separate members.
func _break_up(rb: RigidBody3D) -> void:
	if not is_instance_valid(rb) or rb.get_meta(&"broken_up", false):
		return
	var rest := RubbleRest.for_node(rb)
	if rest:
		rest.release(rb)
	rb.set_meta(&"broken_up", true)
	var v := rb.linear_velocity
	var w := rb.angular_velocity
	var meshes: Array[MeshInstance3D] = []
	var shapes: Array[CollisionShape3D] = []
	for c in rb.get_children():
		if c is MeshInstance3D:
			meshes.append(c)
		elif c is CollisionShape3D:
			shapes.append(c)
	var ids: Array = rb.get_meta(&"members", [])
	for i in mini(meshes.size(), shapes.size()):
		var id: StringName = ids[i] if i < ids.size() else &""
		var piece := _new_rubble([id])
		piece.global_transform = shapes[i].global_transform
		meshes[i].reparent(piece, true)
		shapes[i].reparent(piece, true)
		var m := get_member(id)
		piece.mass = maxf(m.weight(tuning) / 9.81, 0.3) if m else 1.0
		piece.linear_velocity = v + w.cross(piece.global_position - rb.global_position)
		piece.angular_velocity = w
	rubble.erase(rb)
	rb.queue_free()


## True the first time `what` is asked this physics tick (a noise heard once a tick a building).
func first_this_tick(what: StringName) -> bool:
	var tick := Engine.get_physics_frames()
	if int(_heard.get(what, -1)) == tick:
		return false
	_heard[what] = tick
	return true


## Fewer than `n` of `what` so far this tick (and one more counted).
func under_this_tick(what: StringName, n: int) -> bool:
	var tick := Engine.get_physics_frames()
	var seen: Vector2i = _heard_n.get(what, Vector2i(-1, 0))
	seen = Vector2i(tick, 1) if seen.x != tick else Vector2i(tick, seen.y + 1)
	_heard_n[what] = seen
	return seen.y <= n


func _play(id: StringName, at: Vector3) -> void:
	if not is_inside_tree():
		return
	# Heard once a tick a building (a stick's 31 holed boards were 31 noises, a ray each for
	# everyone in earshot, #538): what's heard is that timber broke there.
	if first_this_tick(&"timber"):
		Events.noise.emit(at, 60.0, &"timber", null)
	# As many of a sound a tick a building as can sound at once (GameAudio's voice limit): a stick's
	# ~30 cuts were 30 players made, sorted against the rest and placed by rays, to be dropped (#538).
	if not under_this_tick(id, GameAudio.t().breaking_limit):
		return
	if GameAudio.enabled():
		GameAudio.play(self, id, at, {"unit_size": 10.0, "limit": GameAudio.t().breaking_limit})
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = SynthSounds.get_sound(id)
	p.unit_size = 10.0
	add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)


## What's changed from the authored building: broken members, their holes, where the rubble lies.
func to_dict() -> Dictionary:
	var broken_ids: Array[String] = []
	var holes := {}
	for m in _order:
		if m.broken:
			broken_ids.append(String(m.member_id))
		if not m.holes.is_empty():
			holes[String(m.member_id)] = m.to_dict().holes
	var pieces := []
	for rb in rubble:
		if is_instance_valid(rb):
			var t := rb.global_transform
			var piece := {"members": (rb.get_meta(&"members", []) as Array).map(func(x): return String(x)),
					"origin": [t.origin.x, t.origin.y, t.origin.z],
					"basis": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z]}
			# A part of one member (half of a snapped board, a short piece of a cut stretch): its length.
			if piece.members.size() == 1:
				var m := get_member(StringName(piece.members[0]))
				for c in rb.get_children():
					if m != null and c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
						var along: float = ((c as CollisionShape3D).shape as BoxShape3D).size[m.axis_index()]
						if along < m.length() - 0.005:
							piece["len"] = along
						break
			pieces.append(piece)
	# Members a stretch was cut out of: the cut (along it, from its middle) remakes its pieces.
	var cuts := {}
	for m in _order:
		if m.has_meta(&"cut"):
			var c: Vector2 = m.get_meta(&"cut")
			cuts[String(m.member_id)] = [c.x, c.y]
	# What the fire's done to each: [char depth, wet, burnt away, alight] (only those it's touched).
	var fire := {}
	for m in _order:
		if m.char_depth > 0.0 or m.wet > 0.0 or m.consumed or m.burning:
			fire[String(m.member_id)] = [m.char_depth, m.wet, m.consumed, m.burning]
	var out := {"id": String(structure_id), "broken": broken_ids, "holes": holes, "rubble": pieces, "cuts": cuts,
			"fire": fire, "dents": Dents.state(self), "cracks": WoodFracture.state(self),
			"cloths": ThinCloth.state(self)}  # (#2312, art's: its awnings)
	if get(&"loose") == true:
		out["loose"] = true  # (a kit prop knocked over: KitProp.go_loose)
	return out


## Might anything have happened to it since it was built (one quick pass; `to_dict` and `untouched`
## say for sure)? A save asks every structure in the valley this, and most say no.
func maybe_changed() -> bool:
	if not rubble.is_empty() or get(&"loose") == true or ThinCloth.changed(self):
		return true
	for m in _order:
		if m.broken or m.consumed or m.burning or m.fire_slot >= 0 or m.char_depth > 0.0 or m.wet > 0.0 \
				or not m.holes.is_empty() or m.has_meta(&"cut") or m.has_meta(&"dents") or m.has_meta(&"dent_torn") or m.has_meta(WoodFracture.META):
			return true
	return false


## Is `d` (`to_dict`'s) a structure as authored: nothing a save need keep?
static func untouched(d: Dictionary) -> bool:
	for k: String in ["broken", "holes", "rubble", "cuts", "fire", "dents", "cracks", "cloths"]:
		if not (d.get(k, {}) as Variant).is_empty():
			return false
	return not d.has("loose")


## A save put back on the structure as authored (SaveGame, #1138; the trestle's `restore_dict` was
## the first of it): the cut members cut again, the holes carved again in their order, each saved
## piece of rubble made of its members where it lay, asleep; the members broken and gone (burnt
## away, or their pieces lost) taken out; the char and the dents back. Nothing thrown, no chips, no
## sound; a snapped member's halves and a cut stretch's short pieces each where they lay. Returns
## how many of its members it couldn't find.
func from_dict(d: Dictionary) -> int:
	var missed := 0
	# Cuts first: the rest may name the pieces (`<id>/a`) only a cut makes.
	var cuts: Dictionary = d.get("cuts", {})
	var ids := cuts.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return a.length() < b.length())  # (a piece's own cut after its parent's)
	var holes: Dictionary = d.get("holes", {})
	for id: String in ids:
		var m := get_member(StringName(id))
		if m == null:
			missed += 1
			continue
		if holes.has(id):
			m.restore_holes(holes[id])  # (shot through, then cut: its record as it was)
		var c: Array = cuts[id]
		cut_member(m, float(c[0]), float(c[1]), Vector3.ZERO, true)
	for id: String in holes:
		var m := get_member(StringName(id))
		if m == null:
			missed += 1
		else:
			m.restore_holes(holes[id])
	# Carved all the way now (the workers waited for): what's laid next lies in the hollows, not
	# on a board whole till its mesh comes (a dead man's hand was lifted out of one on loading).
	var works := {}
	for id: String in holes:
		var m := get_member(StringName(id))
		var w := m.get_parent().get_node_or_null(^"VoxelWorks") as VoxelWorks if m != null and m.get_parent() != null else null
		if w != null and not works.has(w):
			works[w] = true
			w.finish()
	var fire: Dictionary = d.get("fire", {})
	var gone: Array[StringName] = []
	for id: String in fire:
		var m := get_member(StringName(id))
		if m == null:
			missed += 1
			continue
		var f: Array = fire[id]
		m.char_depth = float(f[0])
		m.wet = float(f[1])
		if float(f[0]) > 0.0:
			show_fire(m, clampf(m.char_depth / maxf(m.thickness() * 0.5, 0.001), 0.0, 1.0), 0.0)
		if bool(f[2]) and not m.broken:
			gone.append(m.member_id)
	var placed := {}
	var laid: Array = []  # [body, transform]
	for p: Dictionary in d.get("rubble", []):
		var o: Array = p.origin
		var b: Array = p.basis
		var t := Transform3D(Basis(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8])), Vector3(o[0], o[1], o[2]))
		if p.has("len"):
			var whole := get_member(StringName(String(p.members[0])))
			if whole == null:
				missed += 1
			elif not gone.has(whole.member_id):
				placed[whole.member_id] = true
				laid.append([_lay_piece(whole, float(p.len), t), t])
			continue
		var clump: Array[StringName] = []
		for path: Variant in p.members:
			var id := StringName(String(path))
			var m := get_member(id)
			if m == null:
				missed += 1
			elif not placed.has(id) and not m.broken and not gone.has(id):
				placed[id] = true
				clump.append(id)
		if clump.is_empty():
			continue
		var before := rubble.size()
		_drop(clump)
		for k in range(before, rubble.size()):
			var rb := rubble[k]
			if is_instance_valid(rb):
				rb.global_transform = t
				rb.linear_velocity = Vector3.ZERO
				rb.angular_velocity = Vector3.ZERO
				rb.set_meta(&"broken_up", true)
				rb.sleeping = true
				laid.append([rb, t])
	for path: Variant in d.get("broken", []):
		var id := StringName(String(path))
		var m := get_member(id)
		if m == null:
			missed += 1
		elif not m.broken and not placed.has(id) and not gone.has(id):
			gone.append(id)
	if not gone.is_empty():
		var before := rubble.size()
		_drop(gone)
		for k in range(rubble.size() - 1, before - 1, -1):
			var rb := rubble[k]
			rubble.remove_at(k)
			if is_instance_valid(rb):
				rb.queue_free()
	for id: String in fire:
		var m := get_member(StringName(id))
		if m != null and bool((fire[id] as Array)[2]):
			m.consumed = true
	if d.has("loose"):
		set(&"loose", true)
	Dents.restore(self, d.get("dents", {}))
	WoodFracture.restore(self, d.get("cracks", {}))
	ThinCloth.restore(self, d.get("cloths", {}))  # (#2312, art's)
	invalidate_analysis()
	settle_soon()
	# (`_drop` wakes what's near and wakes it again a frame on: laid back where they lay, asleep.)
	_lay_asleep.call_deferred(laid)
	return missed


## A part of a member (`along` long: a snapped board's half, a cut stretch's short piece) made as
## rubble at `t`, still: a save's (`from_dict`). The member itself is broken by the first of them.
func _lay_piece(m: StructureMember, along: float, t: Transform3D) -> RigidBody3D:
	if not m.broken:
		unbatch(m)
		m.broken = true
		mark_dirty(m.member_id)
		for c in m.get_children():
			if c is MeshInstance3D or c is CollisionShape3D:
				c.queue_free()
		m.pieces = []
		m.set_meta(&"snapped", true)
		Events.member_broken.emit(m.member_id)
	var size := m.size
	size[m.axis_index()] = along
	var rb := _new_rubble([m.member_id])
	rb.global_transform = t
	var pmi := MeshInstance3D.new()
	pmi.mesh = MemberMesh.box(size)
	pmi.material_override = WoodMaterials.get_material(m.drawn_wood(), hash(m.member_id))
	rb.add_child(pmi)
	var pcs := CollisionShape3D.new()
	pcs.shape = _box_shape(size)
	rb.add_child(pcs)
	if m.has_meta(&"snapped"):
		m.own_pieces()
		m.pieces.append([pmi, pcs])
	rb.mass = maxf(m.weight(tuning) / 9.81 * along / maxf(m.length(), 0.01), 0.05)
	if maxf(size.x, maxf(size.y, size.z)) < Fittings.SMALL:
		rb.collision_layer = Layers.DEBRIS  # (a short piece: small debris, as `_make_chunks` has it)
		rb.collision_mask = Layers.DEBRIS_MASK
	rb.set_meta(&"broken_up", true)
	rb.sleeping = true
	return rb


func _lay_asleep(laid: Array) -> void:
	for pair: Array in laid:
		var rb := pair[0] as RigidBody3D
		if is_instance_valid(rb):
			rb.global_transform = pair[1]
			rb.linear_velocity = Vector3.ZERO
			rb.angular_velocity = Vector3.ZERO
			rb.sleeping = true


func rand_range(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


func chance(p: float) -> bool:
	return _rng.randf() < p


func _box_mesh(size: Vector3) -> Mesh:
	return MemberMesh.box(size)


func _box_shape(size: Vector3) -> BoxShape3D:
	var key := size.snappedf(0.001)
	if not _shape_cache.has(key):
		var shape := BoxShape3D.new()
		shape.size = size
		_shape_cache[key] = shape
	return _shape_cache[key]
