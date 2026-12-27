class_name TownMemory
extends Node
## Members only where they're needed (#2200): the valley's buildings' members kept as rows while nobody is
## near and nothing has touched them, and made nodes again as you come near (StructureSleep does the
## work; this decides when, and spends the tick's share of structures' 1.0 ms on it).
##
## A building wakes, a slice a tick, once you're within `wake_m` of its bounds, or it has asked to be
## whole (`StructureSleep.want_whole`: a settle with no analysis to bring up to date): the pieces within
## `near_m` of you first, in every building, then the rest, nearest first: never more than the tick's
## share, wherever you've just been put (a scene's start, a ride's end: what's round you is solid and
## whole to a ball or a hand meanwhile, a board at a time). It rests again once you're `release_m` off, it has been still `hold_s` and it's quiet
## (`Structure.quiet`: nothing breaking, settling, burning or being drawn again). Whatever touches a
## resting building meanwhile gets the members it needs made on the spot (`Structure.member_at`,
## `get_member`), so nothing ever acts on a building that isn't there: a ball from across the valley
## holes its board, and the settle that follows works out the few dozen members under it.
##
## The numbers are data: config/town_memory.json. Off with `-- --no-town-memory` (every building whole,
## as before: the bench's before and after).

const CONFIG := "res://config/town_memory.json"
static var on := not "--no-town-memory" in OS.get_cmdline_user_args()

var wake_m := 45.0
var release_m := 60.0
var near_m := 15.0
var hold_s := 8.0
## A member something touched or looked at on its own (a light's ray, a foot) stays a node this long: a
## day, since a room's light looks at the same boards every time it's worked out. (One it finds at rest
## it reads as a row, and doesn't make: #2262.)
var touched_hold_s := 86400.0
var wake_ms := 0.35
var wake_units := 10
var rest_ms := 0.25
## The tick's share while a building with a settle waiting on it is made whole.
var settle_ms := 2.0
var settle_units := 60
var rest_units := 6
## Where you'll be before there's a player to ask (the valley's start: the crossroads).
var start := Vector3.ZERO

var _all: Array[Structure] = []
var _far_since := {}  # structure -> when it was last seen to be past `release_m`, having been nearer
var _rested := {}  # structure -> its sleep's `wakes` when its last rest pass ended
var _resting: Structure
var _pins := {}
var _player: Node3D
## Buildings that have never been analysed, waiting to be made whole for it one at a time when there's
## nothing nearer to wake (a resting building with an analysis settles a far shot by an update, on the
## spot; one without is made whole first, a slice a tick).
var _to_warm: Array[Structure] = []
var _warming: Structure
## Members made again and let go so far, and the longest a tick's share took (ms): the bench reads them.
var woken := 0
var rested := 0
var worst_ms := 0.0
## What the first analyses of buildings rested in the load took, in all (ms of the load).
var warmed_ms := 0.0
var last_ms := 0.0
var worst_wake_ms := 0.0
var worst_rest_ms := 0.0
## The longest a building's first analysis or its waiting settle took to begin, once it was whole.
var worst_whole_ms := 0.0
var _idle := false
## With `StructureSleep.timing` on (the run tool's `--stages`): each tick over `slow_over_ms`, what it
## was doing and where its time went: {"ms", "what", "stages": {stage: µs}, "cpu_us", "queued_us",
## "switches", "new_pages"} (the last four the thread's own time on a core, its time waiting for one, how
## often it was taken off and the pages of memory it touched for the first time, Linux only).
var slow_over_ms := 1.0
var slow_ticks: Array = []
# The pins of the building about to rest, gathered a slice a tick (`StructureSleep.pins_some`).
var _pin_nodes: Array = []
var _pin_i := 0


func _init() -> void:
	var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG)) if FileAccess.file_exists(CONFIG) else null
	if cfg is Dictionary:
		for k: String in ["wake_m", "release_m", "near_m", "hold_s", "touched_hold_s", "wake_ms", "rest_ms", "settle_ms"]:
			if (cfg as Dictionary).has(k):
				set(k, float(cfg[k]))
		for k: String in ["wake_units", "rest_units", "settle_units"]:
			if (cfg as Dictionary).has(k):
				set(k, int(cfg[k]))
	release_m = maxf(release_m, wake_m + 1.0)


func _ready() -> void:
	add_to_group(&"town_memory")
	process_physics_priority = 20  # (after the structures' own tick: what they broke this tick is seen)


static func find(tree: SceneTree) -> TownMemory:
	return tree.get_first_node_in_group(&"town_memory") as TownMemory if tree != null else null


## Where you are (the player; before there is one, `start`).
func focus() -> Vector3:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D if is_inside_tree() else null
	return _player.global_position if _player != null and _player.is_inside_tree() else start


## `st` is this one's to wake and rest from here. `rest_now` (a load): if it's past `release_m` of where
## you start, it rests at once, before the next building is made (the load's peak is one building's
## members, not the town's).
func add(st: Structure, rest_now := false) -> void:
	if not on or st == null or _all.has(st):
		return
	if st.sleep == null:
		st.sleep = StructureSleep.new(st)
	st.sleep.manager = self
	st.sleep.touched_hold_s = touched_hold_s
	_all.append(st)
	if rest_now and st.bounds_distance(focus()) > release_m and st.quiet():
		# Its first analysis before it rests (in the load): what it found stays with the rows, and no
		# tick in play has to make the building whole to find it (26 buildings' turns at that were
		# two minutes of making and resting, and the peak with them).
		var t0 := Time.get_ticks_usec()
		st.warm_now()
		warmed_ms += (Time.get_ticks_usec() - t0) / 1000.0
		st.sleep.sleep_now(StructureSleep.pins_of(st))
		rested += st.sleep.asleep_n()
		_rested[st] = st.sleep.wakes
		if st.collapses and not st.analysed():
			_to_warm.append(st)


func _physics_process(_delta: float) -> void:
	if _all.is_empty():
		return
	var timing := StructureSleep.timing
	var sched0 := _sched() if timing else PackedInt64Array()
	if timing:
		StructureSleep.stage_us.clear()
	var t0 := Time.get_ticks_usec()
	var prof := Prof.start()
	var at := focus()
	var now := World.now()
	var waking: Array = []
	var alive := true
	for st in _all:
		if not is_instance_valid(st):
			alive = false
			continue
		var sl := st.sleep
		var d := st.bounds_distance(at)
		if d <= wake_m or sl.want_whole:
			_far_since.erase(st)
			if not sl.whole():
				waking.append([-1.0 if sl.want_settle else d, st.get_instance_id()])
			elif sl.want_whole:
				_whole(st)  # (made whole by something else meanwhile)
		elif d >= release_m:
			if not _far_since.has(st):
				_far_since[st] = now
		elif sl.sleeping() and st == _resting:
			pass  # (between the two: a pass under way goes on; none begins)
	if not alive:
		_all = _all.filter(func(s: Variant) -> bool: return is_instance_valid(s))
	var t_lap := StructureSleep.lap(&"keeper.scan", t0)
	if not waking.is_empty():
		waking.sort()
		# (A building with a settle waiting on it, a far one something has just broken a board of, is
		# wanted now: the bigger share, as a settle's own slices are.)
		var urgent := false
		for e: Array in waking:
			urgent = urgent or (instance_from_id(e[1]) as Structure).sleep.want_settle
		var budget := WorkBudget.new(settle_ms if urgent else wake_ms, settle_units if urgent else wake_units)
		# What's right by you first, in every building in range; then the rest, the nearest building first.
		for reach: float in [near_m, INF]:
			for e: Array in waking:
				var st := instance_from_id(e[1]) as Structure
				if budget.over():
					break
				if st.sleep.whole() or (reach < INF and e[0] > near_m):
					continue
				var before := st.sleep.asleep_n()
				if st == _resting:
					_resting = null
					_pin_nodes = []
				var done := st.sleep.wake_some(budget, at, reach)
				woken += before - st.sleep.asleep_n()
				if done:
					var t1 := Time.get_ticks_usec()
					_whole(st)
					worst_whole_ms = maxf(worst_whole_ms, (StructureSleep.lap(&"keeper.whole", t1) - t1) / 1000.0)
		_idle = false
		last_ms = (StructureSleep.lap(&"keeper.wake", t_lap) - t0) / 1000.0
		worst_wake_ms = maxf(worst_wake_ms, last_ms)
	else:
		_rest_some(now)
		t_lap = StructureSleep.lap(&"keeper.rest", t_lap)
		_warm_next()
		last_ms = (StructureSleep.lap(&"keeper.warm", t_lap) - t0) / 1000.0
		worst_rest_ms = maxf(worst_rest_ms, last_ms)
	worst_ms = maxf(worst_ms, last_ms)
	if timing and last_ms > slow_over_ms and slow_ticks.size() < 64:
		var sched1 := _sched()
		slow_ticks.append({"ms": last_ms, "what": "waking" if not waking.is_empty() else "resting", "tick": Engine.get_physics_frames(),
				"stages": StructureSleep.stage_us.duplicate(), "cpu_us": (sched1[0] - sched0[0]) / 1000, "queued_us": (sched1[1] - sched0[1]) / 1000,
				"switches": sched1[2] - sched0[2], "new_pages": sched1[3] - sched0[3]})
	Prof.stop(&"town_memory", prof)


# This thread's time on a core and waiting for one (ns) and how many times it's been put on one
# (Linux's /proc/thread-self/schedstat; zeros elsewhere).
static func _sched() -> PackedInt64Array:
	var out := PackedInt64Array([0, 0, 0, 0])
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if f != null:
		var parts := f.get_line().split(" ", false)
		for i in mini(parts.size(), 3):
			out[i] = int(parts[i])
	# (and the pages it has touched for the first time: the tenth number of its stat line, after the name)
	f = FileAccess.open("/proc/thread-self/stat", FileAccess.READ)
	if f != null:
		var parts := f.get_line().get_slice(") ", 1).split(" ", false)
		if parts.size() > 7:
			out[3] = int(parts[7])
	return out


## Nothing left to wake or to rest as things stand (a measure waits for this).
func settled() -> bool:
	return _idle


# A building all nodes again: what it was woken for, done.
func _whole(st: Structure) -> void:
	var sl := st.sleep
	var settle := sl.want_settle
	sl.want_whole = false
	sl.want_settle = false
	_to_warm.erase(st)
	if st == _warming:
		_warming = null
	if settle:
		st.settle_soon()
	elif not st.analysed():
		st.warm_analysis()  # (on a worker, a slice a frame: it isn't quiet, and doesn't rest, till it's in)


# Some more of one far, still, quiet building's members let go.
func _rest_some(now: float) -> void:
	if _resting != null and (not is_instance_valid(_resting) or not _far_since.has(_resting)):
		_resting = null
	if _resting == null:
		var waiting := false
		for st in _all:
			if not is_instance_valid(st) or not _far_since.has(st):
				continue
			var sl := st.sleep
			if _rested.get(st, -1) == sl.wakes and not sl.sleeping():
				continue  # (nothing of it made since its last pass)
			waiting = true
			if now - maxf(_far_since[st], sl.last_wake) < hold_s or not st.quiet():
				continue
			_resting = st
			_pins = {}
			var t_pin := Time.get_ticks_usec()
			_pin_nodes = StructureSleep.pin_nodes(get_tree())
			StructureSleep.lap(&"rest.pin_nodes", t_pin)
			_pin_i = 0
			# (The list is this tick's work, 0.2 ms for the valley's 700 structures and its glass; with the
			# first slice of pins after it the tick's share was 0.7 ms. The pins begin on the next.)
			_idle = false
			return
		_idle = not waiting
	if _resting == null:
		return
	var st := _resting
	var budget := WorkBudget.new(rest_ms, rest_units)
	var t0 := Time.get_ticks_usec()
	if not _pin_nodes.is_empty():
		_pin_i = StructureSleep.pins_some(_pin_nodes, _pin_i, _pins, budget, st)
		t0 = StructureSleep.lap(&"rest.pins", t0)
		if _pin_i < _pin_nodes.size():
			return
		_pin_nodes = []
		StructureSleep.pins_tail(st, _pins)
		StructureSleep.lap(&"rest.pins_tail", t0)
		return  # (the pass starts on the next tick)
	var is_quiet := st.quiet()
	t0 = StructureSleep.lap(&"rest.quiet", t0)
	if not is_quiet:
		# (touched since the pass began: what's gone stays gone, the rest another time)
		st.sleep.stop_sleeping()
		_resting = null
		return
	var before := st.sleep.asleep_n()
	var done := st.sleep.sleep_some(budget, _pins)
	rested += st.sleep.asleep_n() - before
	if done:
		_rested[st] = st.sleep.wakes
		_resting = null
		_pins = {}


# Nothing nearer to wake: the next never-analysed building is asked to be whole (its analysis follows,
# `_whole`), one at a time.
func _warm_next() -> void:
	if _warming != null and is_instance_valid(_warming) and not _warming.analysed():
		_idle = false
		return
	_warming = null
	while not _to_warm.is_empty():
		var st: Structure = _to_warm.pop_front()
		if not is_instance_valid(st) or st.analysed():
			continue
		if st.sleep.whole():
			st.warm_analysis()
		else:
			st.sleep.want_whole = true
		_warming = st
		_idle = false
		return


## How many of its buildings' members are rows now, and how many there are.
func counts() -> Vector2i:
	var asleep := 0
	var total := 0
	for st in _all:
		if is_instance_valid(st):
			asleep += st.sleep.asleep_n()
			total += st.member_count()
	return Vector2i(asleep, total)
