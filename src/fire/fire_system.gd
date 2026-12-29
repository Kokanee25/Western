class_name FireSystem
extends Node3D
## Fire, across every structure in the world. Each member has a temperature; a burning member heats
## what it touches and, less, what's near it (most above, flames climb; little below), and across
## the gap to the next building. Heat soaks into a member according to its thickness, so dry boards
## catch in seconds and heavy timbers take a long time; hot things cool back towards the air.
## Past the ignition point wood burns; stone and glass never do (glass cracks and falls out).
## Burning timber chars from every face: it gets lighter and loses strength (StructureMember
## counts only the sound wood), so the building's loads, checked every second, bring it down;
## boards burn away to nothing. Rubble keeps burning where it falls.
## The rules run on a fixed tick (config/fire.tres) and are tested headless; FireFX draws them.

@export var tuning: FireTuning

## StructureMember -> true: everything hot or burning (the only ones the rules need to visit).
var active := {}
## Burning spilt lamp oil: {position, radius, left, fx}.
var spills: Array[Dictionary] = []
## Wood a blast scorched, catching when its seconds are up: member -> seconds left.
var smouldering := {}

## The members the fire has met, each its slot: their temperatures, water, char and burn times,
## what each heats and how hard, worked out a tick at a time (more-cores step 8). The native
## plugin's `FireCore` where it's here (`-- --fire-core=script` the GDScript one), else
## FireCoreScript: the same rules, the same numbers.
var _core: Object
var _members: Array = []  # slot -> member
var _structures: Array = []  # a member's structure, by the index its slot carries (for the bands)
var _structure_index := {}
## Fire in play: a lit lamp smashed (a ball, a fall, a blast) throws down its oil burning
## (OilLamp.smash), the one thing in the game that starts a fire on its own (dynamite lights nothing,
## #449; a rag, a barrel's oil and spilt lamp oil only catch from a fire already there). Off since
## Sean, 2026-10-31 (#458: "remove fire from the game for now ... get the explosions fun and working
## great then think about the fire"); `-- --fire` turns it back on. The fire itself is untouched:
## the debug key, the bridge's `ignite`, the screenshot views, the benches and the tests light it.
static var in_play := "--fire" in OS.get_cmdline_user_args()
static var native_core := ClassDB.class_exists(&"FireCore") and not "--fire-core=script" in OS.get_cmdline_user_args()
var _grid := {}  # Vector3i -> Array[StructureMember]
var _grid_age := INF
var _grid_frame := -1  # the physics frame it was last brought up to date
var _accum := 0.0
var _settle_accum := 0.0
var _fx_accum := 0.0
# A tick spread over the frames until the next one: the members still to visit, and those to drop.
var _tick_keys: Array = []
var _tick_at := 0
var _tick_gone: Array[StructureMember] = []
var _tick_dt := 0.0
## The buildings' load checks and a blast's settles, a slice a frame (its own node since #1128, so
## the valley, with no fire, slices them too): run from this tick (`_physics_step`), as it was.
var settles := SettleQueue.new()
# Members whose grid cells are fixed (standing in a structure that doesn't move).
var _placed := {}
## The grid kept up to date by what changed (`_rebuild_grid`): each structure's members walked so
## far, each member's structure (its place in the group) and index, members by id, and the ids of
## those broken or burnt away since the last rebuild.
var _walked := {}
var _where := {}
var _by_id := {}
var _gone: Array[StringName] = []
## Standing members' world boxes, from when they were placed (they don't move while standing).
var _box := {}
## Structures with members at rest as rows (#2200) that the fire has come near: only their members that
## heat could reach are made and placed (`_place_resting`, which says what's kept here), the rest stay rows. A structure nothing hot
## is near isn't walked at all (walking one, `get_members()`, makes it whole: a lamp lit in one saloon
## made every resting building in the valley whole on that tick, #2209).
var _partly := {}
## A resting structure's members are placed this many of the fire's `reach` ahead of anything hot, and
## the grid is looked at again this often (s) while there's one. Heat goes one `reach` from what burns,
## and a member takes seconds to go from first warmed to alight (nine at the least, at the tuning's
## 30 degrees a second in contact), so whatever it could heat when it catches is placed long before.
const PLACE_AHEAD := 2.0
const PARTLY_EVERY := 0.5
## In play, a burnt-away board's building goes on the settle queue (checked a slice a frame) rather
## than settling at the end of every frame a board goes.
var _spreading := false
var _rubble := {}  # broken member -> the cells it was put in last time
var _fx := {}  # member -> FireFX
var _flaming := {}  # member -> true: those showing flames (up to tuning.max_flames)
var _fx_keys: Array = []  # this half second's members to bring up to date, and how far through
var _fx_at := 0
const FX_EVERY := 0.5
var _lights: Array[OmniLight3D] = []
## The smoke round each burning building (SmokeField), and each building's box.
var _smoke: Array[SmokeField] = []
var _building_box := {}

const CELL := 2.0

## Far from the player the fire's rules run coarser (more-cores step 5; PeopleTick's bands for
## people, step 4b): a member of a structure within `tuning.near_m` of him is visited every tick,
## to `far_m` every `middle_every`th, further every `far_every`th, each on its own phase (its id)
## and given the time since its last visit, so it burns, chars and heats what's near it at the same
## rate, in bigger steps; a far burning building checks its loads as seldom. Chosen by distance
## only (the structure's box from the player), and only in play: `step()` (tests, tools) and a
## world with no player run everything every tick. `-- --fire-bands=off` is the before.
static var bands := not "--fire-bands=off" in OS.get_cmdline_user_args()
var _ticks := 0
var _settles := 0
var _eye := Vector3.INF  # the player at this tick's start (INF: everything near)
var _band_of := {}  # structure -> its band this tick (1, middle_every or far_every)
var _band_tick := -1
var _bands := PackedInt32Array()  # each of `_structures`' band this tick
var _bands_tick := -1


func _init() -> void:
	settles.name = &"SettleQueue"
	settles.driver = self
	add_child(settles)


func _ready() -> void:
	add_to_group(&"fire_system")
	if tuning == null:
		tuning = load("res://config/fire.tres")
	Events.member_broken.connect(_on_member_broken)


func _get_core() -> Object:
	if _core == null:
		_core = ClassDB.instantiate(&"FireCore") if native_core else FireCoreScript.new()
		_tune_core()
	return _core


## The core's rules' numbers from `tuning` (each tick: a test may change them).
func _tune_core() -> void:
	if tuning == null:
		tuning = load("res://config/fire.tres")
	for k: String in ["ignition_temperature", "ambient_temperature", "glass_cracks_at", "cooling",
			"growth_seconds", "char_rate", "ash_thickness", "water_per_degree", "evaporation", "far_every",
			"reach", "contact_heating", "radiant_heating", "downward", "sideways", "flame_height"]:
		_core.tune(k, float(tuning.get(k)))


## Its slot in the core, given one the first time the fire meets it (its numbers move there).
func _slot(m: StructureMember) -> int:
	var core := _get_core()
	if m.fire_core == core:
		return m.fire_slot
	var flags := FireCoreScript.F_ACTIVE if active.has(m) else 0
	if m.burning:
		flags |= FireCoreScript.F_BURNING
	if m.consumed:
		flags |= FireCoreScript.F_CONSUMED
	if m.broken:
		flags |= FireCoreScript.F_BROKEN
	if flammable(m):
		flags |= FireCoreScript.F_FLAMMABLE
	if m.wood == &"glass":
		flags |= FireCoreScript.F_GLASS
	var si := -1
	var st := m.get_parent() as Structure
	if st:
		si = int(_structure_index.get(st, -1))
		if si < 0:
			si = _structures.size()
			_structures.append(st)
			_structure_index[st] = si
	# Read through its old home (its own fields, or another fire's core) before it moves.
	var s: int = core.add(m.temperature, m.wet, m.char_depth, m.burn_time, flags, m.size, hash(m.member_id), si)
	m.fire_core = core
	m.fire_slot = s
	_members.append(m)
	core.set_box(s, _aabb(m))
	return s


## On the fire's list (it's hot, wet, or burning): its rules run on it each tick.
func _activate(m: StructureMember) -> void:
	active[m] = true
	_get_core().set_flag(_slot(m), FireCoreScript.F_ACTIVE, true)


static func find(tree: SceneTree) -> FireSystem:
	return tree.get_first_node_in_group(&"fire_system") as FireSystem if tree else null


func flammable(m: StructureMember) -> bool:
	return not m.wood in tuning.fireproof and not m.is_masonry()


## Set a member alight (a match, a torch, the debug key).
func ignite(m: StructureMember) -> void:
	if m == null or m.consumed:
		return
	_activate(m)
	m.temperature = maxf(m.temperature, tuning.ignition_temperature + 80.0)
	if flammable(m) and not m.burning:
		m.burning = true
		m.burn_time = 0.0
		_burning_frame = -1


## Set a member alight `seconds` from now: a blast's flash scorches dry wood and it catches a moment
## later, out of the dust, not in the flash (dynamite makes no fireball).
func ignite_after(m: StructureMember, seconds: float) -> void:
	if m == null or m.consumed or m.burning:
		return
	smouldering[m] = minf(smouldering.get(m, INF), seconds)


## A lamp smashes: burning oil splashes round `at` and heats whatever's there for a while.
func spill(at: Vector3) -> void:
	var fx := FireFX.spill_flames(self, at, tuning.spill_radius)
	spills.append({"position": at, "radius": tuning.spill_radius, "left": tuning.spill_seconds, "fx": fx})
	_grid_age = INF


## Something small and loose alight (a rag): a burning patch like spilt oil's, `heating` times as
## hot, that whoever owns it moves with it (set the entry's "position"; its "fx" follows) and ends
## (`end_small_fire`) when it's burnt away or put out. It heats what's round it, scorches people
## and counts in fire_near like a spill.
func small_fire(at: Vector3, radius: float, seconds: float, heating := 1.0) -> Dictionary:
	var fx := FireFX.spill_flames(self, at, radius, true)  # (flames its own size: a rag's are a hand or two high)
	var entry := {"position": at, "radius": radius, "left": seconds, "fx": fx, "heating": heating, "small": true}
	spills.append(entry)
	_grid_age = INF
	return entry


## Moves a small fire's flames to where it is now.
func move_small_fire(entry: Dictionary, at: Vector3) -> void:
	entry.position = at
	if is_instance_valid(entry.get("fx")):
		(entry.fx as Node3D).global_position = at


func end_small_fire(entry: Dictionary) -> void:
	if is_instance_valid(entry.get("fx")):
		(entry.fx as Node).queue_free()
	spills.erase(entry)


## The fire's lights now (RoomLight counts those in a room in its fill, #1629).
func lights() -> Array[OmniLight3D]:
	return _lights


func burning_members() -> Array[StructureMember]:
	var out: Array[StructureMember] = []
	for m: StructureMember in active:
		if is_instance_valid(m) and m.burning:
			out.append(m)
	return out


## What's burning within `radius` of `at`, for people deciding to get clear: {count, at (the
## nearest burning point, Vector3.INF if none), distance}. Asked of the core, which has every
## member's box (a standing one's from when it was placed, rubble's as it lay at the grid's last
## rebuild, at most 2 s ago): cheap enough for every townsman a couple of times a second however
## far he looks (a loop of the 2,500 burning members of a whole saloon in GDScript was ~5 ms a
## frame of looks, more-cores step 8).
func fire_near(at: Vector3, radius: float) -> Dictionary:
	var out := {"count": 0, "at": Vector3.INF, "distance": INF}
	if active.is_empty() and spills.is_empty():
		return out
	var t := Prof.start()
	if _core != null:
		var r: Array = _core.burning_near(at, radius)
		out.count = int(r[0])
		if out.count > 0:
			out.at = r[1]
			out.distance = float(r[2])
	for sp in spills:
		var d: float = maxf((sp.position as Vector3).distance_to(at) - sp.radius, 0.0)
		if d <= radius:
			out.count += 1
			if d < out.distance:
				out.distance = d
				out.at = sp.position
	Prof.stop(&"fire_near", t)
	return out


## The burning members, in the fire's order, taken at most once a physics frame (again after
## anything catches): for the smoke fields' sources (SmokeField._emit).
var _burning_now: Array = []
var _burning_frame := -1


func burning_now() -> Array:
	var frame := Engine.get_physics_frames()
	if frame != _burning_frame:
		_burning_frame = frame
		_burning_now.clear()
		_burning_in.clear()
		for m: Variant in active:
			if is_instance_valid(m) and (m as StructureMember).burning and not (m as StructureMember).consumed:
				_burning_now.append(m)
				(_burning_in.get_or_add((m as Node).get_parent(), []) as Array).append(m)
	return _burning_now


## The member in a slot of the core (null if it's gone).
func member_of_slot(s: int) -> Variant:
	return _members[s] if s >= 0 and s < _members.size() else null


## The same, by what they're part of (a structure -> its burning members, in the fire's order): a
## smoke field reads only its own buildings'.
func burning_in(structure: Node) -> Array:
	burning_now()
	return _burning_in.get(structure, [])


var _burning_in := {}


## Where it's burning, seen from above: the `MAP_CELL` m squares (Vector2i) any burning member or
## spill covers, at any height. Made at most every `MAP_EVERY` s and shared, for everyone working
## out a way clear of it at once (FireFlight).
const MAP_CELL := 2.0
const MAP_EVERY := 0.5
var _map := {}
var _map_at := -INF


func burning_map() -> Dictionary:
	var now := float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second  # game time
	if now - _map_at < MAP_EVERY and now >= _map_at:
		return _map
	_map_at = now
	_map = {}
	for m: StructureMember in active:
		if not is_instance_valid(m) or not m.burning or m.consumed:
			continue
		var box := _aabb(m)
		var lo := Vector2i(floori(box.position.x / MAP_CELL), floori(box.position.z / MAP_CELL))
		var hi := Vector2i(floori(box.end.x / MAP_CELL), floori(box.end.z / MAP_CELL))
		for x in range(lo.x, hi.x + 1):
			for z in range(lo.y, hi.y + 1):
				_map[Vector2i(x, z)] = true
	for sp in spills:
		var c: Vector3 = sp.position
		_map[Vector2i(floori(c.x / MAP_CELL), floori(c.z / MAP_CELL))] = true
	return _map


## In play a tick's work is spread over the frames until the next one (a burning town is ~80 ms
## a tick on one core; all at once it was a hitch four times a second), in the same order as
## `step()`, so it comes out the same. The buildings check their loads one a frame.
func _physics_process(delta: float) -> void:
	var t := Prof.start()
	_physics_step(delta)
	Prof.stop(&"fire", t)


func _physics_step(delta: float) -> void:
	var t_tick := Prof.start()
	_spreading = true
	_accum += delta
	var frames := maxi(1, roundi(tuning.tick / maxf(delta, 0.001)))
	if _tick_at < _tick_keys.size():
		# Behind (a long frame): finish this tick now; else this frame's share.
		var share := _tick_keys.size() - _tick_at if _accum >= tuning.tick else ceili(float(_tick_keys.size()) / frames)
		_visit(_tick_keys, _tick_at, mini(_tick_at + share, _tick_keys.size()), _tick_dt, _tick_gone)
		_tick_at += share
		if _tick_at >= _tick_keys.size():
			_tick_keys = []
			_finish(_tick_dt, _tick_gone, true)
	while _accum >= tuning.tick and _tick_keys.is_empty():
		_accum -= tuning.tick
		_eye = _player_at()
		_begin(tuning.tick)
		_tick_dt = tuning.tick
		_tick_keys = active.keys()
		_tick_at = 0
		_tick_gone = []
		if _tick_keys.is_empty() or _accum >= tuning.tick:
			_visit(_tick_keys, 0, _tick_keys.size(), _tick_dt, _tick_gone)
			_tick_keys = []
			_finish(_tick_dt, _tick_gone, true)
	_spreading = false
	Prof.stop(&"fire_tick", t_tick)
	var t_loads := Prof.start()
	settles.check_loads()
	Prof.stop(&"fire_loads", t_loads)
	var t_fx := Prof.start()
	_fx_accum += delta
	if _fx_accum >= FX_EVERY:
		_fx_accum = 0.0
		_update_fx()
	_refresh_fx(maxi(1, roundi(FX_EVERY / maxf(delta, 0.001))))
	_flicker(delta)
	Prof.stop(&"fire_fx", t_fx)


## Run the fire forward by `dt` seconds, all at once.
func step(dt: float) -> void:
	_eye = Vector3.INF
	_begin(dt)
	var gone: Array[StructureMember] = []
	var keys := active.keys()
	_visit(keys, 0, keys.size(), dt, gone)
	_finish(dt, gone, false)


## A tick's start: the grid kept up to date, spilt oil.
func _begin(dt: float) -> void:
	var t_begin := Prof.start()
	_ticks += 1
	if _core != null:
		_tune_core()
	_grid_age += dt
	for m: StructureMember in smouldering.keys():
		smouldering[m] -= dt
		if not is_instance_valid(m):
			smouldering.erase(m)
		elif smouldering[m] <= 0.0:
			smouldering.erase(m)
			ignite(m)
	# Only while there's something for it to find round (nothing heated or burning, no spill: a
	# gunfight's town is ~0.2 ms a frame of placing every member every 2 s, for nothing). The first
	# tick with something to do places them all, up to date.
	if _grid_age > (PARTLY_EVERY if not _partly.is_empty() else 2.0) and not (active.is_empty() and spills.is_empty()):
		var t_grid := Prof.start()
		_rebuild_grid()
		Prof.stop(&"fire_grid", t_grid)
	# Spilt oil heats what's round it.
	for sp in spills.duplicate():
		sp.left -= dt
		if sp.left <= 0.0:
			if is_instance_valid(sp.fx):
				(sp.fx as Node).queue_free()
			spills.erase(sp)
			continue
		var at: Vector3 = sp.position
		var r: float = sp.radius
		for m in _query(AABB(at - Vector3.ONE * r, Vector3.ONE * r * 2.0)):
			var gap := _gap(AABB(at - Vector3(r, 0.05, r), Vector3(r * 2.0, 0.6, r * 2.0)), m.world_aabb())
			if gap <= 0.05:
				_heat(m, tuning.spill_heating * float(sp.get("heating", 1.0)) * dt)
	Prof.stop(&"fire_begin", t_begin)


## Members `keys[from..to)` heat, burn, cool; what's done with goes on `gone`. The rules run in
## the core (natively where the plugin is: a burning saloon's 2,500 members were ~12 ms a frame
## of GDScript here), what each burning one heats made from the core's grid when it's due; what
## they say the scene must do comes back as events, done here in order: a member burnt away, one
## catching, a pane cracking, one done with, one newly hot.
func _visit(keys: Array, from: int, to: int, tick_dt: float, gone: Array[StructureMember]) -> void:
	var t_visit := Prof.start()
	var core := _get_core()
	var slots := PackedInt32Array()
	slots.resize(to - from)
	for i in range(from, to):
		var m: Variant = keys[i]
		slots[i - from] = _slot(m) if is_instance_valid(m) else -1
	var banded := _eye != Vector3.INF
	var bands := _structure_bands() if banded else PackedInt32Array()
	var ev: PackedInt32Array = core.visit(slots, tick_dt, banded, _ticks, bands)
	for k in range(0, ev.size(), 2):
		var w := ev[k + 1]
		match ev[k]:
			FireCoreScript.EV_GONE:
				gone.append(keys[from + w])
			FireCoreScript.EV_CONSUME:
				_consume(keys[from + w])
				gone.append(keys[from + w])
			FireCoreScript.EV_IGNITE:
				(keys[from + w] as StructureMember).burning = true  # (the core has it alight already)
				_burning_frame = -1
			FireCoreScript.EV_GLASS:
				var m: StructureMember = keys[from + w]
				if not m.broken:
					m.shatter(m.global_position, Vector3.DOWN)
			FireCoreScript.EV_ACTIVATE:
				var o: Variant = _members[w]
				if is_instance_valid(o):
					active[o] = true
	Prof.stop(&"fire_visit", t_visit)


## A tick's end: drop what's done with, scorch people, and now and then have the burning
## buildings check their loads (`spread`: one a frame from here, not all now).
func _finish(dt: float, gone: Array[StructureMember], spread: bool) -> void:
	var t_finish := Prof.start()
	var core := _get_core()
	for m: Variant in gone:
		active.erase(m)
		if is_instance_valid(m) and (m as StructureMember).fire_core == core:
			core.forget((m as StructureMember).fire_slot)  # its list of what it heats, its last visit
	core.age_near(dt)
	_scorch_people(dt)
	_settle_accum += dt
	if _settle_accum >= tuning.settle_every:
		_settle_accum = 0.0
		var structures := {}
		for m: StructureMember in active:
			if is_instance_valid(m) and m.burning and not m.broken and m.get_parent() is Structure:
				structures[m.get_parent()] = true
				(m.get_parent() as Structure).mark_dirty(m.member_id)  # charred: lighter and weaker
		_settles += 1
		for s: Structure in structures:
			if _eye != Vector3.INF and _settles % _band_of_structure(s) != 0:
				continue  # far off: it looks at its loads every so many times (its charring waits, marked)
			if not spread:
				s.settle()
			else:
				settles.queue_again(s)
	if active.is_empty() and spills.is_empty() and smouldering.is_empty() and not _members.is_empty():
		_go_cold()
	Prof.stop(&"fire_finish", t_finish)


## Nothing is hot, wet, burning or smouldering any more: the fire lets go of everything it holds. Each
## member it met takes its numbers back (its char and what it's burnt; the few degrees it was dropped
## at are gone, as nothing was cooling it any more) and gives up its slot, and the grid and the core go
## with them: the next fire places what's near it afresh, in the same order. (#2209: a member kept its
## slot for good, and the grid gives one to everything it places, so after the first fire nothing it
## had placed could ever rest as a row again: MemberRows.can_sleep.)
func _go_cold() -> void:
	for o: Variant in _members:
		if not is_instance_valid(o):
			continue
		var m: StructureMember = o
		if m.fire_core != _core or m.fire_slot < 0:
			continue
		var char_depth := m.char_depth
		var burn_time := m.burn_time
		var wet := m.wet
		m.fire_slot = -1
		m.fire_core = null
		m.temperature = tuning.ambient_temperature
		m.char_depth = char_depth
		m.burn_time = burn_time
		m.wet = wet
	_core = null
	_members = []
	_structures = []
	_structure_index.clear()
	_grid.clear()
	_grid_age = INF
	_placed.clear()
	_walked.clear()
	_where.clear()
	_by_id.clear()
	_gone.clear()
	_box.clear()
	_rubble.clear()
	_partly.clear()
	_band_of.clear()
	_bands = PackedInt32Array()


## The player, if there's one and the bands are on (else INF: everything ticks as near).
func _player_at() -> Vector3:
	if not bands or not is_inside_tree():
		return Vector3.INF
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	return p.global_position if p else Vector3.INF


## Each structure the core knows (by its members' slots) and its band this tick.
func _structure_bands() -> PackedInt32Array:
	if _bands_tick == _ticks and _bands.size() == _structures.size():
		return _bands
	_bands_tick = _ticks
	_bands.resize(_structures.size())
	for i in _structures.size():
		var st: Variant = _structures[i]
		_bands[i] = _band_of_structure(st) if is_instance_valid(st) else 1
	return _bands


func _band_of_structure(s: Structure) -> int:
	if _band_tick != _ticks:
		_band_tick = _ticks
		_band_of.clear()
	var b: Variant = _band_of.get(s)
	if b == null:
		var box := _box_of(s)
		var d := _eye.distance_to(_eye.clamp(box.position, box.end))
		b = 1 if d <= tuning.near_m else (tuning.middle_every if d <= tuning.far_m else tuning.far_every)
		_band_of[s] = b
	return b


## The structures' check on a worker, not finished (GameQuit waits for it).
func check_running() -> bool:
	return settles.check_running()


## A building to look at when there's time (SettleQueue.queue_check).
func queue_check(s: Structure) -> void:
	settles.queue_check(s)


## Asked to settle and not done yet (SettleQueue.settling).
func settling(s: Structure) -> bool:
	return settles.settling(s)


## A building's loads worked out a slice a frame (SettleQueue.queue_settle).
func queue_settle(s: Structure) -> bool:
	return settles.queue_settle(s)


## The load checks skip physics frame `tick` (SettleQueue.sit_out).
func sit_out(tick := -1) -> void:
	settles.sit_out(tick)


## Anyone standing in or right next to the flames gets burnt.
func _scorch_people(dt: float) -> void:
	if (_core == null or _core.burning_count() == 0) and spills.is_empty():
		return
	var t_scorch := Prof.start()
	var people := get_tree().get_nodes_in_group(&"people") + get_tree().get_nodes_in_group(&"player")
	for p: Node in people:
		if not p is Node3D:
			continue
		var body := AABB((p as Node3D).global_position + Vector3(-0.25, 0.0, -0.25), Vector3(0.5, 1.8, 0.5))
		var reach := body.grow(tuning.scorch_reach)
		var heat := 0.0
		# What's burning near him, from the grid (a burning town is thousands of members; rubble is
		# placed in the grid where it lay at the last rebuild, at most 2 s ago).
		for m in _query(reach):
			if not m.burning:
				continue
			var box := _aabb(m)
			if not reach.intersects(box):
				continue  # further than scorch_reach on some axis
			var gap := _gap(body, box)
			if gap < tuning.scorch_reach:
				heat += (1.0 - gap / tuning.scorch_reach) * clampf(m.burn_time / tuning.growth_seconds, 0.2, 1.0)
		for sp in spills:
			var gap := _gap(body, AABB(sp.position - Vector3(sp.radius, 0.0, sp.radius), Vector3(sp.radius * 2.0, 0.5, sp.radius * 2.0)))
			if gap < tuning.scorch_reach:
				heat += 1.0 - gap / tuning.scorch_reach
		if heat > 0.0:
			Events.scorched.emit(p, minf(heat, 4.0) * tuning.scorch_rate * dt)
	Prof.stop(&"fire_scorch", t_scorch)


## Heat soaks into a member in proportion to how thin it is: `amount` is °C for a 1 cm member.
## (The core's `heat`, which the tick's visit uses too: wet, the heat goes into drying it, and it
## gets no hotter than boiling till it's dry.)
func _heat(m: StructureMember, amount: float) -> void:
	active[m] = true
	_get_core().heat(_slot(m), amount)


## Water thrown at `at` (a bucket's worth comes down as a few splashes): shared among the members
## within `radius` by how near each is. A burning one with enough (`quench_litres` a square metre of
## its broadest face) goes out, steaming, and keeps what's left over as wet; with less, its fire is
## knocked back (it burns as if just lit). Others are cooled to boiling at most and soak it up. Burning
## lamp oil isn't put out by water (it floats, and goes on burning). Returns how many it put out.
func douse(at: Vector3, radius: float, litres: float) -> int:
	if is_inside_tree() and get_tree().has_group(&"occidental_awnings"):
		get_tree().call_group(&"occidental_awnings", &"canvas_water", get_world_3d(), at, radius, litres)
	# Up to date for water thrown now (once a frame: a bucket comes down as many splashes).
	var wetted := AABB(at - Vector3.ONE * radius, Vector3.ONE * radius * 2.0)
	if _grid_frame != Engine.get_physics_frames() or _resting_near(wetted):
		_rebuild_grid(wetted)  # (a resting building the water lands on has those members made and placed)
	var hit: Array[StructureMember] = []
	var weights: Array[float] = []
	var total := 0.0
	var point := AABB(at, Vector3.ZERO)
	for m in _query(AABB(at - Vector3.ONE * radius, Vector3.ONE * radius * 2.0)):
		if m.consumed:
			continue
		var gap := _gap(point, _aabb(m))
		if gap > radius:
			continue
		var w := maxf(1.0 - gap / radius, 0.2)
		hit.append(m)
		weights.append(w)
		total += w
	var put_out := 0
	for i in hit.size():
		var m := hit[i]
		var water := litres * weights[i] / total
		_activate(m)
		if m.burning:
			var need := tuning.quench_litres * _broadest_face(m)
			if water >= need:
				m.burning = false
				m.burn_time = 0.0
				m.temperature = minf(m.temperature, 100.0)
				m.wet += water - need
				put_out += 1
			else:
				m.burn_time *= 1.0 - water / need
		else:
			m.temperature = minf(m.temperature, 100.0)
			m.wet += water
	if put_out > 0:
		FireFX.steam(self, at, put_out)
		_fx_accum = FX_EVERY  # the flames go at once, not at the next half second
	Events.doused.emit(at, litres, put_out)
	return put_out


static func _broadest_face(m: StructureMember) -> float:
	var s := [m.size.x, m.size.y, m.size.z]
	s.sort()
	return s[1] * s[2]


## Burnt away: nothing left of it.
func _consume(m: StructureMember) -> void:
	if m.get_parent() is Structure:
		(m.get_parent() as Structure).unbatch(m, true)
	m.consumed = true
	m.burning = false
	var was_standing := not m.broken
	m.broken = true
	if m.get_parent() is Structure:
		(m.get_parent() as Structure).mark_dirty(m.member_id)
	var fx: Variant = _fx.get(m)
	if is_instance_valid(fx):
		(fx as Node).queue_free()
	_fx.erase(m)
	for p: Array in m.pieces:
		for o: Variant in p:
			# A piece may be gone already (freed with its rubble): check before it's typed.
			if is_instance_valid(o):
				var n := o as Node
				var body := n.get_parent()
				n.queue_free()
				# Rubble with nothing solid left goes too (it'd fall through the ground), whatever
				# else hangs on it.
				if body is RigidBody3D and not Structure.has_solid_shape(body):
					body.queue_free.call_deferred()
	m.pieces = []
	Events.member_broken.emit(m.member_id)
	if was_standing and m.get_parent() is Structure:
		var s := m.get_parent() as Structure
		if not _spreading:
			s.settle_soon()
		else:
			# (The one being checked too: that check began before it went, so it's looked at again
			# after, #454's rule; it was left till the fire's next look.)
			settles.queue_again(s)


# --- Who's near whom ----------------------------------------------------------------------------

## Standing members don't move: they're placed once and stay until they break or burn away.
## Rubble moves, so it's placed afresh each time. Kept up to date by what changed, not by walking
## every member (the spec saloon's 5,150 were ~30 ms every 2 s, more-cores step 5): a structure's
## members are only ever added at its end (`_walked`), and whatever breaks or burns away says so
## (`Events.member_broken`, `_gone`). What's placed goes in the order the full walk placed it (the
## structures in the group's order, each one's members in its order), so the cells list the same
## members in the same order and the fire comes out as it did.
func _rebuild_grid(also: Variant = null) -> void:
	_grid_age = 0.0
	_grid_frame = Engine.get_physics_frames()
	var todo := {}  # member -> true: to place (again) this time
	var hot: Variant = null  # (what's hot now, worked out if a resting structure asks)
	# Standing members that broke or burnt away since: out of their cells (broken ones go back in as
	# rubble, where they are now).
	for id: StringName in _gone:
		var m: Variant = _by_id.get(id)
		if m == null or not _placed.has(m):
			continue
		if is_instance_valid(m) and not (m as StructureMember).consumed and not (m as StructureMember).broken:
			continue
		_unplace(m, _placed[m])
		_box.erase(m)
		_placed.erase(m)
		if is_instance_valid(m) and not (m as StructureMember).consumed:
			todo[m] = true
	_gone.clear()
	# Rubble lying still keeps its place; what's moved (or burnt away) is placed again.
	for m: Variant in _rubble.keys():
		if is_instance_valid(m) and not (m as StructureMember).consumed and _lying_still(m):
			continue
		_unplace(m, _rubble[m])
		_rubble.erase(m)
		if is_instance_valid(m) and not (m as StructureMember).consumed:
			todo[m] = true
	# What's been added to each structure since (a new building, the pieces a cut board leaves).
	for st: Variant in _partly.keys():
		if not is_instance_valid(st):
			_partly.erase(st)
	var order := {}  # structure -> its place in the group, for the walk's order
	var structures := get_tree().get_nodes_in_group(&"structures")
	for si in structures.size():
		var st := structures[si] as Structure
		if st == null:
			continue
		order[st] = si
		if st.sleep != null and st.sleep.asleep_n() > 0:
			if hot == null:
				hot = _hot_boxes(also)
			_place_resting(st, si, hot, todo)
			continue
		var was_partly := _partly.erase(st)  # (whole again since: what's still to place is found by the member)
		var all := st.get_members()
		for i in range(0 if was_partly else int(_walked.get(st, 0)), all.size()):
			var m := all[i]
			if was_partly and _where.has(m):
				continue
			_where[m] = Vector2i(si, i)
			_by_id[m.member_id] = m
			if not m.consumed:
				todo[m] = true
		_walked[st] = all.size()
	var place: Array = []
	for m: StructureMember in todo:
		if not m.get_parent() in order:
			continue  # its structure's gone from the world: the walk wouldn't have found it
		var w: Vector2i = _where[m]
		place.append([int(order[m.get_parent()]), w.y, m])
	place.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for e: Array in place:
		var m: StructureMember = e[2]
		var b := m.world_aabb()
		var lo := (b.position / CELL).floor()
		var hi := (b.end / CELL).floor()
		var cells: Array[Vector3i] = []
		for x in range(int(lo.x), int(hi.x) + 1):
			for y in range(int(lo.y), int(hi.y) + 1):
				for z in range(int(lo.z), int(hi.z) + 1):
					var c := Vector3i(x, y, z)
					_grid.get_or_add(c, []).append(m)
					cells.append(c)
		if m.broken:
			_rubble[m] = cells
		else:
			_placed[m] = cells
			_box[m] = b
		_get_core().place(_slot(m), b)  # the core's grid, the same cells in the same order


## What's hot now, in the world: a box a structure round its members on the fire's list (hot, wet or
## burning), one a spill, and `also` (water being thrown).
func _hot_boxes(also: Variant = null) -> Array[AABB]:
	var by := {}
	for m: Variant in active:
		if not is_instance_valid(m):
			continue
		var b := _aabb(m)
		var p: Node = (m as Node).get_parent()
		by[p] = (by[p] as AABB).merge(b) if by.has(p) else b
	var out: Array[AABB] = []
	out.assign(by.values())
	for sp in spills:
		var r: float = sp.radius
		out.append(AABB((sp.position as Vector3) - Vector3.ONE * r, Vector3.ONE * r * 2.0))
	if also is AABB:
		out.append(also)
	return out


## A structure with members at rest as rows: those in the cells that anything hot comes within
## `PLACE_AHEAD` reaches of are made, and its members that near (made now, or nodes already) are put on
## `todo` to be placed, in the order its build made them. Nothing near it: it's not walked and nobody
## is made. `_partly` keeps its members that are nodes but not placed yet, each with its box, so a
## later look reads only those (and nothing at all if neither it nor what's hot has changed).
func _place_resting(st: Structure, si: int, hot: Array[AABB], todo: Dictionary) -> void:
	var ahead := tuning.reach * PLACE_AHEAD
	var box := (st.global_transform * st.bounds()).grow(ahead)
	var near: Array[AABB] = []
	for h in hot:
		if box.intersects(h):
			near.append(h.grow(ahead))
	if near.is_empty():
		return
	var rec: Array = _partly.get(st, [])
	var known: bool = not rec.is_empty() and rec[0] == st.sleep.wakes and rec[1] == st.members.size()
	if known and near == rec[3]:
		return
	var made: Array = []
	for h in near:
		st.sleep.wake_in(h, made)
	var waiting: Dictionary = rec[2] if known else {}
	if known:
		for m: StructureMember in made:
			waiting[m] = m.world_aabb()
	else:
		for m: StructureMember in st.members.values():
			if not _where.has(m):
				waiting[m] = m.world_aabb()
	var table: MemberRows = st.sleep.rows
	for m: Variant in waiting.keys():
		if not is_instance_valid(m):
			waiting.erase(m)  # (at rest again, or gone, since)
			continue
		var b: AABB = waiting[m]
		var reached := false
		for h in near:
			if h.intersects(b):
				reached = true
				break
		if not reached:
			continue
		waiting.erase(m)
		# (Its place in the build's order: its row's number, as a whole walk's index is; one added since, after.)
		var i: int = table.row_of.get(m.member_id, -1)
		_where[m] = Vector2i(si, i if i >= 0 else table.size() + st.sleep.extras.find(m))
		_by_id[m.member_id] = m
		if not m.consumed:
			todo[m] = true
	_partly[st] = [st.sleep.wakes, st.members.size(), waiting, near]


## Whether a structure with members at rest comes near `box` (water thrown at a building the fire
## hasn't placed).
func _resting_near(box: AABB) -> bool:
	for st: Node in get_tree().get_nodes_in_group(&"structures"):
		var s := st as Structure
		if s == null or s.sleep == null or s.sleep.asleep_n() == 0 or not (s.global_transform * s.bounds()).intersects(box):
			continue
		# (Not if the last look placed everything there and nothing of it has been made or rested since.)
		var rec: Array = _partly.get(s, [])
		var placed := false
		if not rec.is_empty() and rec[0] == s.sleep.wakes and rec[1] == s.members.size():
			for h: AABB in rec[3]:
				if h.encloses(box):
					placed = true
					break
		if not placed:
			return true
	return false


func _unplace(m: Variant, cells: Array) -> void:
	if is_instance_valid(m) and (m as StructureMember).fire_core == _core and _core != null:
		_core.unplace((m as StructureMember).fire_slot)  # (a freed one left it when it went)
	for c: Vector3i in cells:
		var list: Array = _grid.get(c, [])
		list.erase(m)
		if list.is_empty():
			_grid.erase(c)


func _on_member_broken(id: StringName) -> void:
	if _by_id.has(id):
		_gone.append(id)


## Every piece of it at rest (asleep, frozen, or not loose at all).
static func _lying_still(m: StructureMember) -> bool:
	for p: Array in m.pieces:
		if not is_instance_valid(p[0]):
			continue
		var body: Variant = (p[0] as Node).get_parent()
		if body == null:
			body = (p[0] as Node).get_meta(&"rest_body", null)  # (lying in its cell: RubbleRest keeps its mesh aside)
		if body is RigidBody3D and not ((body as RigidBody3D).sleeping or (body as RigidBody3D).freeze):
			return false
	return true


func _query(box: AABB) -> Array[StructureMember]:
	var out: Array[StructureMember] = []
	var seen := {}
	var lo := (box.position / CELL).floor()
	var hi := (box.end / CELL).floor()
	for x in range(int(lo.x), int(hi.x) + 1):
		for y in range(int(lo.y), int(hi.y) + 1):
			for z in range(int(lo.z), int(hi.z) + 1):
				for m: StructureMember in _grid.get(Vector3i(x, y, z), []):
					if not seen.has(m) and is_instance_valid(m):
						seen[m] = true
						out.append(m)
	return out


## What a burning member heats, and how hard, is the core's (`make_near`, over its grid: touching
## at full strength, near things less with distance; up full, sideways less, down least; made
## again while it moves every 2 s, standing every 30 s, each a little later by its id).


## Where a member is: kept for standing ones, worked out for rubble.
func _aabb(m: StructureMember) -> AABB:
	return _box[m] if not m.broken and _box.has(m) else m.world_aabb()


static func _gap(a: AABB, b: AABB) -> float:
	var d := Vector3.ZERO
	for i in 3:
		d[i] = maxf(0.0, maxf(b.position[i] - a.end[i], a.position[i] - b.end[i]))
	return d.length()


# --- Drawing it -----------------------------------------------------------------------------------

## Metres nearer a member over an opening or in a roof counts, choosing which show flames.
const FLAME_FIRST := 6.0
const ROOF_KINDS := [&"rafter", &"roof_board", &"ridge"]


static func _flames_first(m: StructureMember) -> bool:
	var id := String(m.member_id)
	return m.kind in ROOF_KINDS or id.ends_with("/head") or id.ends_with("/header")


## Every half second: which burning members show flames (those that had them keep them while
## they burn, so flames don't hop about a burning town; free ones go to the burning members nearest
## you, the roof's and the openings' first), and where the fire's lights go. The members' looks are then brought up to date a slice a
## frame over the half second (`_refresh_fx`), not all on one frame.
func _update_fx() -> void:
	var burning := _longest_burning()
	var still := {}
	for m: Variant in _flaming:
		if is_instance_valid(m) and (m as StructureMember).burning and still.size() < tuning.max_flames:
			still[m] = true
	_flaming = still
	if _flaming.size() < tuning.max_flames:
		var cam := get_viewport().get_camera_3d() if get_viewport() else null
		var eye := cam.global_position if cam else Vector3.ZERO
		var by_distance := PackedVector2Array()  # (distance, index): sorted natively
		for i in burning.size():
			if not _flaming.has(burning[i]):
				var d := burning[i].global_position.distance_to(eye) if cam else float(i)
				# The roof and what's over a door or window first: fire through the roof and out of
				# the openings, not one more board up a wall (the art session, with Sean's OK).
				d -= FLAME_FIRST if _flames_first(burning[i]) else 0.0
				by_distance.append(Vector2(d, i))
		by_distance.sort()
		for v in by_distance:
			if _flaming.size() >= tuning.max_flames:
				break
			_flaming[burning[int(v.y)]] = true
	# Only the members showing flames have a FireFX (#434): the rest's go (their char stays, drawn
	# by their structure).
	for m: Variant in _fx.keys():
		if not _flaming.has(m):
			var fx: Variant = _fx[m]
			if is_instance_valid(fx):
				(fx as FireFX).queue_free()
			_fx.erase(m)
	_fx_keys = active.keys()
	_fx_at = 0
	_place_lights(burning)
	_place_smoke(burning)


## The burning members, longest-burning first (sorted natively: a burning town is thousands).
func _longest_burning() -> Array[StructureMember]:
	var all := burning_members()
	var slots := PackedInt32Array()
	slots.resize(all.size())
	for i in all.size():
		slots[i] = _slot(all[i])
	var times: PackedFloat64Array = _get_core().burn_times(slots)
	var keys := PackedVector2Array()
	keys.resize(all.size())
	for i in all.size():
		keys[i] = Vector2(-times[i], i)
	keys.sort()
	var out: Array[StructureMember] = []
	out.resize(all.size())
	for i in keys.size():
		out[i] = all[int(keys[i].y)]
	return out


## A share of the members' looks (char, glow, flames) each frame. Char and glow are drawn by the
## member's structure (in its batch while it stands: #434); a FireFX only for those showing flames.
func _refresh_fx(frames: int) -> void:
	var to := mini(_fx_at + ceili(float(_fx_keys.size()) / maxi(frames, 1)), _fx_keys.size())
	for i in range(_fx_at, to):
		var o: Variant = _fx_keys[i]
		if not is_instance_valid(o):
			continue
		var m := o as StructureMember
		_show_char(m)
		var flames := _flaming.has(m)
		var fx: Variant = _fx.get(m)
		if not is_instance_valid(fx):
			fx = null
		if flames and fx == null:
			fx = FireFX.new()
			fx.member = m
			add_child(fx)
			_fx[m] = fx
		if fx != null:
			(fx as FireFX).refresh(flames, tuning, not smoked(m))
	_fx_at = to


## Its scorch and char, and the glow of its burning front, to its structure to draw.
func _show_char(m: StructureMember) -> void:
	var s := m.get_parent() as Structure
	if s == null or not (m.temperature > 120.0 or m.char_depth > 0.0 or s.has_fire_look(m)):
		return
	var half := maxf(minf(m.size.x, minf(m.size.y, m.size.z)) * 0.5, 0.001)
	var scorch := clampf((m.temperature - 120.0) / 400.0, 0.0, 0.25)
	var glow := clampf(m.burn_time / tuning.growth_seconds, 0.2, 1.0) if m.burning else 0.0
	s.show_fire(m, clampf(maxf(m.char_depth / half, scorch), 0.0, 1.0), glow)


## Smoke that knows the buildings (SmokeField, docs/briefs/smoke.md): a field round each building
## that's burning, up to `smoke_fields`; members outside one (rubble in the street, a building
## past the limit, no native plugin) keep their particle smoke.
func _place_smoke(burning: Array[StructureMember]) -> void:
	_smoke = _smoke.filter(func(f: Variant) -> bool: return is_instance_valid(f) and not f.is_queued_for_deletion())
	if not SmokeField.available():
		return
	for m in burning:
		if _smoke.size() >= tuning.smoke_fields:
			return
		var s := m.get_parent() as Structure
		if s == null or m.broken or smoked(m):
			continue
		_smoke.append(SmokeField.around(self, _box_of(s), s))


## Is this member's smoke drawn by a field?
func smoked(m: StructureMember) -> bool:
	for f in _smoke:
		if is_instance_valid(f) and f.covers(m.global_position):
			return true
	return false


## The smoke at a point (0 clear, 1 thick), from whichever field holds it.
func smoke_at(at: Vector3) -> float:
	var most := 0.0
	for f in _smoke:
		if is_instance_valid(f) and f.covers(at):
			most = maxf(most, f.density_at(at))
	return most


func _box_of(s: Structure) -> AABB:
	if _building_box.has(s):
		return _building_box[s]
	var b := AABB()
	var first := true
	if s.sleep != null and s.sleep.asleep_n() > 0:
		# Members at rest as rows: each row's box read from the table (the same box its member would
		# give), nobody made.
		var table: MemberRows = s.sleep.rows
		var xf := s.global_transform
		for row in table.size():
			var a: AABB
			if table.asleep[row] == 1:
				a = table.world_box(row, xf)
			else:
				var m: StructureMember = s.members.get(table.ids[row])
				if m == null or m.broken or m.consumed:
					continue
				a = m.world_aabb()
			b = a if first else b.merge(a)
			first = false
		for m in s.sleep.extras:
			if is_instance_valid(m) and not m.broken and not m.consumed:
				b = m.world_aabb() if first else b.merge(m.world_aabb())
				first = false
		_building_box[s] = b
		return b
	for m: StructureMember in s.get_members():
		if m.broken or m.consumed:
			continue
		var a := m.world_aabb()
		b = a if first else b.merge(a)
		first = false
	_building_box[s] = b
	return b


## A handful of lights where the fire is biggest, not one per burning board.
func _place_lights(burning: Array[StructureMember]) -> void:
	var spots: Array[Vector3] = []
	var sizes: Array[int] = []
	for m in burning:
		var c := _aabb(m).get_center()
		var joined := false
		for i in spots.size():
			if spots[i].distance_to(c) < 3.5:
				sizes[i] += 1
				joined = true
				break
		if not joined and spots.size() < tuning.max_lights:
			spots.append(c)
			sizes.append(1)
	for sp in spills:
		if spots.size() < tuning.max_lights:
			spots.append(sp.position + Vector3.UP * 0.4)
			sizes.append(3)
	# Each light keeps to its own fire: a lit light takes the new spot nearest where it was (within
	# a cluster's reach); only lights whose fire has gone move, so they don't jump about the town.
	var placed_spots: Array[Vector3] = []
	var placed_sizes: Array[int] = []
	placed_spots.resize(spots.size())
	placed_sizes.resize(spots.size())
	var taken := {}
	var slot_of := {}  # spot index -> light index
	for i in mini(_lights.size(), spots.size()):
		var l := _lights[i]
		if not l.visible:
			continue
		var best := -1
		var best_d := 3.5
		for j in spots.size():
			if taken.has(j):
				continue
			var d := (spots[j] + Vector3.UP * 0.5).distance_to(l.global_position)
			if d < best_d:
				best_d = d
				best = j
		if best >= 0:
			taken[best] = true
			slot_of[i] = best
	var free_spots: Array[int] = []
	for j in spots.size():
		if not taken.has(j):
			free_spots.append(j)
	for i in spots.size():
		var j: int = slot_of[i] if slot_of.has(i) else free_spots.pop_front()
		placed_spots[i] = spots[j]
		placed_sizes[i] = sizes[j]
	spots = placed_spots
	sizes = placed_sizes
	while _lights.size() < spots.size():
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.22)
		l.omni_attenuation = 1.4
		l.shadow_enabled = _lights.is_empty()
		add_child(l)
		var crackle := AudioStreamPlayer3D.new()
		crackle.stream = SynthSounds.get_sound(&"fire_crackle" if GameAudio.enabled() else &"fire")
		crackle.unit_size = 6.0
		crackle.autoplay = true
		l.add_child(crackle)
		if GameAudio.enabled():
			# The sound lab: no two fires in step (pitch and where in the loop they start), and a big
			# one roars under its crackle.
			crackle.pitch_scale = 0.9 + 0.2 * fmod(_lights.size() * 0.618, 1.0)
			var roar := AudioStreamPlayer3D.new()
			roar.name = "Roar"
			roar.stream = SynthSounds.get_sound(&"fire_roar")
			roar.unit_size = 10.0
			roar.pitch_scale = 0.95 + 0.1 * fmod(_lights.size() * 0.382, 1.0)
			l.add_child(roar)
		_lights.append(l)
	for i in _lights.size():
		var l := _lights[i]
		l.visible = i < spots.size()
		var crackle := l.get_child(0) as AudioStreamPlayer3D
		if i < spots.size():
			l.global_position = spots[i] + Vector3.UP * 0.5
			l.omni_range = clampf(4.0 + sizes[i] * 0.6, 4.0, 14.0)
			l.set_meta(&"energy", clampf(1.0 + sizes[i] * 0.25, 1.0, 5.0))
			if crackle and not crackle.playing:
				crackle.play(fmod(i * 2.3, 7.0) if GameAudio.enabled() else 0.0)
			if crackle:
				crackle.volume_db = linear_to_db(clampf(0.3 + sizes[i] * 0.08, 0.3, 1.6))
				GameAudio.replace_loop(crackle)
			var roar := l.get_node_or_null(^"Roar") as AudioStreamPlayer3D
			if roar:
				# Past a few members alight it roars, louder the more.
				var loud := clampf((sizes[i] - 3.0) * 0.08, 0.0, 1.4)
				if loud > 0.0:
					roar.volume_db = linear_to_db(loud)
					if not roar.playing:
						roar.play(fmod(i * 1.7, 5.0))
					GameAudio.replace_loop(roar)
				elif roar.playing:
					roar.stop()
		elif crackle:
			crackle.stop()
			var roar := l.get_node_or_null(^"Roar") as AudioStreamPlayer3D
			if roar:
				roar.stop()


## In step with the flames (FireLook.level_at: its sheets' own brightness, frame by frame).
func _flicker(_delta: float) -> void:
	var look: FireLook = null
	for l in _lights:
		if l.visible:
			if look == null:
				look = FireLook.of(self)
			var e: float = l.get_meta(&"energy", 1.0)
			l.light_energy = e * look.level_at(l.global_position)
