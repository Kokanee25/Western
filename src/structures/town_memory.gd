class_name TownMemory
extends Node
## Members only where they're needed (#2200): the valley's buildings' members kept as rows while nobody is
## near and nothing has touched them, and made nodes again as you come near (StructureSleep does the
## work; this decides when, and spends the tick's share of structures' 1.0 ms on it).
##
## A building wakes, a slice a tick and its nearest first, once you're within `wake_m` of its bounds, or
## it has asked to be whole (`StructureSleep.want_whole`: a settle with no analysis to bring up to date);
## one within `near_m` that still isn't whole is made whole at once (a ride's end, a load: you're standing
## in it). It rests again once you're `release_m` off, it has been still `hold_s` and it's quiet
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
var near_m := 12.0
var hold_s := 8.0
var wake_ms := 0.35
var wake_units := 24
var rest_ms := 0.25
var rest_units := 40
## Where you'll be before there's a player to ask (the valley's start: the crossroads).
var start := Vector3.ZERO

var _all: Array[Structure] = []
var _far_since := {}  # structure -> when it was last seen to be past `release_m`, having been nearer
var _rested := {}  # structure -> its sleep's `wakes` when its last rest pass ended
var _resting: Structure
var _pins := {}
var _player: Node3D
## Members made again and let go so far, and the longest a tick's share took (ms): the bench reads them.
var woken := 0
var rested := 0
var worst_ms := 0.0
## Members made at once because you were on top of them (`near_m`): none at a walk or a run.
var near_made := 0
var last_ms := 0.0
var _idle := false


func _init() -> void:
	var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG)) if FileAccess.file_exists(CONFIG) else null
	if cfg is Dictionary:
		for k: String in ["wake_m", "release_m", "near_m", "hold_s", "wake_ms", "rest_ms"]:
			if (cfg as Dictionary).has(k):
				set(k, float(cfg[k]))
		for k: String in ["wake_units", "rest_units"]:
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
	_all.append(st)
	if rest_now and st.bounds_distance(focus()) > release_m and st.quiet():
		st.sleep.sleep_now(StructureSleep.pins_of(st))
		rested += st.sleep.asleep_n()
		_rested[st] = st.sleep.wakes


func _physics_process(_delta: float) -> void:
	if _all.is_empty():
		return
	var t0 := Time.get_ticks_usec()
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
				waking.append([d, st.get_instance_id()])
		elif d >= release_m:
			if not _far_since.has(st):
				_far_since[st] = now
		elif sl.sleeping() and st == _resting:
			pass  # (between the two: a pass under way goes on; none begins)
	if not alive:
		_all = _all.filter(func(s: Variant) -> bool: return is_instance_valid(s))
	if not waking.is_empty():
		waking.sort()
		var budget := WorkBudget.new(wake_ms, wake_units)
		for e: Array in waking:
			var st := instance_from_id(e[1]) as Structure
			var before := st.sleep.asleep_n()
			if st == _resting:
				_resting = null
			# What's right by you is made now, whatever it costs (a ride's end, a load: you're standing in
			# it; at a walk or a run the slices keep ahead of you, and this finds nothing). Then the rest
			# a slice a tick, the pieces nearest you first.
			if e[0] <= near_m:
				near_made += st.sleep.wake_within(at, near_m)
			var done := st.sleep.wake_some(budget, at)
			woken += before - st.sleep.asleep_n()
			if done:
				_whole(st)
			elif budget.over():
				break
		_idle = false
	else:
		_rest_some(now)
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0
	worst_ms = maxf(worst_ms, last_ms)


## Nothing left to wake or to rest as things stand (a measure waits for this).
func settled() -> bool:
	return _idle


# A building all nodes again: what it was woken for, done.
func _whole(st: Structure) -> void:
	var sl := st.sleep
	var settle := sl.want_settle
	sl.want_whole = false
	sl.want_settle = false
	if settle:
		st.settle_soon()
	elif not st.analysed():
		st.first_look()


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
			_pins = StructureSleep.pins_of(st)
			break
		_idle = not waiting
	if _resting == null:
		return
	var st := _resting
	if not st.quiet():
		# (touched since the pass began: what's gone stays gone, the rest another time)
		st.sleep.stop_sleeping()
		_resting = null
		return
	var before := st.sleep.asleep_n()
	var done := st.sleep.sleep_some(WorkBudget.new(rest_ms, rest_units), _pins)
	rested += st.sleep.asleep_n() - before
	if done:
		_rested[st] = st.sleep.wakes
		_resting = null
		_pins = {}


## How many of its buildings' members are rows now, and how many there are.
func counts() -> Vector2i:
	var asleep := 0
	var total := 0
	for st in _all:
		if is_instance_valid(st):
			asleep += st.sleep.asleep_n()
			total += st.member_count()
	return Vector2i(asleep, total)
