class_name GunSounds
## The guns' reports from recordings (#1350; Sean, 2026-11-28: gunshots mixed from real
## recordings the way the dynamite's were). A set (`assets/audio/guns/sets.json`; every file's
## source and licence in CREDITS.md) gives each gun its takes:
##   near   the report, close (a shot plays the next take in turn, so a string of shots varies);
##   far    the roll that carries (missing: the synthesised roll still plays).
## GameAudio.gunshot asks for the gun its synthesised id stands for (`report` the Colt,
## `report_big` the coach gun, `report_rifle` the Winchester) and plays the synthesised id when the
## set has no take: the game never goes quiet. `SoundTuning.gun_set` picks the set (0: the
## synthesised guns, the default until Sean picks by ear); `-- --gun-set=N` overrides it (the
## sound lab). Only what plays changes: Events.noise (what men hear) is GameAudio's caller's.

const DIR := "res://assets/audio/guns/"
const GUN_OF := {&"report": &"colt", &"report_big": &"coach_gun", &"report_rifle": &"winchester",
		&"rolling": &"colt", &"rolling_big": &"coach_gun", &"rolling_rifle": &"winchester"}

static var _sets := {}
static var _loaded := false
static var _streams := {}
static var _turn := {}
static var _lock := Mutex.new()
static var _override := -2


## The set in play: 0 for the synthesised guns.
static func active() -> int:
	if _override == -2:
		_override = -1
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--gun-set="):
				_override = int(a.get_slice("=", 1))
	var n := _override if _override >= 0 else GameAudio.t().gun_set
	return n if n > 0 and _set_of(n).size() > 0 else 0


## For tests and the lab: play set `n` from now on (-1: back to the dials).
static func use(n: int) -> void:
	_override = n
	_turn = {}


## The gun a synthesised report or roll id stands for (&"" if none).
static func gun_of(id: StringName) -> StringName:
	return GUN_OF.get(id, &"")


## The files of `gun`'s `layer` in set `n` (paths under DIR), [] if none.
static func files(n: int, gun: StringName, layer: StringName) -> Array:
	var guns: Dictionary = _set_of(n).get("guns", {})
	return (guns.get(String(gun), {}) as Dictionary).get(String(layer), [])


## The recording to play for the synthesised `id` now, from the set in play: null when no set is
## in play, the id is no gun's, or the set has no take of it (GameAudio then plays `id` itself).
static func take(id: StringName) -> AudioStream:
	var n := active()
	var gun := gun_of(id)
	if n == 0 or gun == &"":
		return null
	var layer := &"far" if String(id).begins_with("rolling") else &"near"
	var f := files(n, gun, layer)
	if f.is_empty():
		return null
	var key := "%s/%s" % [gun, layer]
	var i: int = _turn.get(key, 0)
	_turn[key] = i + 1
	return stream(DIR + String(f[posmod(i, f.size())]))


static func stream(path: String) -> AudioStream:
	_lock.lock()
	var have := _streams.has(path)
	var s: AudioStream = _streams.get(path)
	_lock.unlock()
	if not have:  # not warmed (a test, a lab run): loaded on the spot
		s = load(path) if ResourceLoader.exists(path) else null
		_lock.lock()
		_streams[path] = s
		_lock.unlock()
	return s


## Load the set in play's files on a worker at the start (tracked by SynthSounds, as the blast's).
static func warm() -> void:
	var n := active()
	if n == 0:
		return
	var paths: Array[String] = []
	for gun: String in (_set_of(n).get("guns", {}) as Dictionary):
		for layer: StringName in [&"near", &"far"]:
			for f: String in files(n, StringName(gun), layer):
				paths.append(DIR + f)
	SynthSounds.track(WorkerThreadPool.add_task(func() -> void:
		for path in paths:
			var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
			_lock.lock()
			if not _streams.has(path):
				_streams[path] = s
			_lock.unlock(), true, "GunSounds.warm"))


## For tests: set `n` made of these streams ({gun: {layer: [AudioStream]}}), without files.
static func inject(n: int, guns: Dictionary) -> void:
	_load()
	var names := {}
	for gun: StringName in guns:
		names[String(gun)] = {}
		for layer: StringName in guns[gun]:
			var list := []
			for i in (guns[gun][layer] as Array).size():
				var path := "test_%d_%s_%s_%d" % [n, gun, layer, i]
				list.append(path)
				_lock.lock()
				_streams[DIR + path] = guns[gun][layer][i]
				_lock.unlock()
			names[String(gun)][String(layer)] = list
	_sets[str(n)] = {"name": "test", "guns": names}


static func sets() -> Dictionary:
	_load()
	return _sets


static func _set_of(n: int) -> Dictionary:
	_load()
	return _sets.get(str(n), {})


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var path := DIR + "sets.json"
	if not FileAccess.file_exists(path):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary:
		_sets = d.get("sets", {})
