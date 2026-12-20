class_name TryGaits
extends RefCounted
## `try walks on` (#2091): a man's walk and run from ChatGPT's five walks and five jogs and runs
## (`assets/animations/try_gaits/`, converted by tools/try/convert_gaits.py; made by ChatGPT with
## NVIDIA Kimodo) in place of the library's own pool. Picked by his id's seed, so he always moves the
## same way; a man named in `config/try_gaits.json` has the takes named there (Sean's picks for the
## main cast). The game's own layer plays them (LibraryMotion: the phase by the ground he covers, his
## stride and arm swing a little his own): an armed man keeps the library's gun walk and run, and
## backing, sidestepping, crouching and standing are the library's as before.

const DIR := "try_gaits/"
const MANIFEST := "res://assets/animations/try_gaits/manifest.json"
const PICKS := "res://config/try_gaits.json"

static var _pool := {}   ## base move (walk, run) -> [clip keys]
static var _picks := {}  ## person id -> {walk, run}
static var _loaded := false


## The clips, once, on the main thread, into LibraryMotion's own table (and the native's).
static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST)) if FileAccess.file_exists(MANIFEST) else null
	var clips: Dictionary = (man as Dictionary).get("clips", {}) if man is Dictionary else {}
	for k: String in clips:
		var key := StringName(DIR + k)
		var c := MotionClip.load_clip(key)
		if c == null:
			continue
		LibraryMotion._clips[key] = c
		LibraryMotion._means[key] = LibraryMotion._mean_turns(c)
		LibraryMotion._native_add(key, c)
		var base := StringName(String((clips[k] as Dictionary).get("variant_of", "walk")))
		if not _pool.has(base):
			_pool[base] = []
		(_pool[base] as Array).append(key)
	var picks: Variant = JSON.parse_string(FileAccess.get_file_as_string(PICKS)) if FileAccess.file_exists(PICKS) else null
	if picks is Dictionary:
		_picks = (picks as Dictionary).get("people", {})


## His walk and run: named for him, else by his seed (`h`, LibraryMotion.choose's).
static func choose(lib: LibraryMotion, body: HumanBody, h: int) -> void:
	ensure()
	var named: Dictionary = _picks.get(String(body.person_id), {})
	for base: StringName in _pool:
		var pool: Array = _pool[base]
		if pool.is_empty():
			continue
		# A different part of his seed a move, so his walk doesn't fix his run.
		var pick: StringName = pool[posmod(hash([h, base]), pool.size())]
		var want := StringName(DIR + String(named.get(String(base), "")))
		if pool.has(want):
			pick = want
		lib.own[base] = pick


## Everyone's gait chosen again (the switch turned while they're about).
static func on_switch(switch: StringName, _on: bool) -> void:
	if switch != &"walks":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for p: Node in tree.get_nodes_in_group(&"people"):
		var b := p as HumanBody
		if b != null and b._lib != null:
			b._lib.choose(b)
