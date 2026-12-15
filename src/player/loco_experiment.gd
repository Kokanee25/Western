class_name LocoExperiment
extends RefCounted
## Round 4's four unarmed movements, switchable in the game itself (#1961, docs/reviews/2026-12-locomotion-4/): Ctrl+6
## (test keys) goes to blind number 1, 2, 3, 4 and round again, each number one of the presets in
## experiments/locomotion/presets/ in the shuffled order of round4_key.json (the same numbers as the films), with
## nothing on screen about which is which. Each switch puts every dial the presets touch back to the game's own, then sets
## the preset's, in memory only: config/ is never written, and a restart is the game's own movement again.
## Not for use with the movement-preset key (Ctrl+9), which overwrites the speeds.

const DIR := "res://experiments/locomotion/presets/"
const KEY := "res://experiments/locomotion/round4_key.json"

## Where the cycle is (0: the game's own, not yet pressed).
static var number := 0
## The game's own value of every dial a preset touches, taken the first time.
static var _own := {"player": {}, "loco": {}}


static func _preset(name: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + name + ".json"))
	return d if d is Dictionary else {"player": {}, "loco": {}}


## The preset named by this blind number (1-4), or "" if the key file is missing.
static func name_of(n: int) -> String:
	if not FileAccess.file_exists(KEY):
		return ""
	var d = JSON.parse_string(FileAccess.get_file_as_string(KEY))
	return String((d.get("key", {}) as Dictionary).get(str(n), "")) if d is Dictionary else ""


## Every dial any preset touches, remembered at its own value before the first change.
static func _remember(player: Player) -> void:
	if not (_own.player as Dictionary).is_empty():
		return
	for name in ["control", "b", "c", "d"]:
		var d := _preset(name)
		for n: String in (d.get("player", {}) as Dictionary):
			_own.player[n] = player.tuning.get(n)
		for n: String in (d.get("loco", {}) as Dictionary):
			_own.loco[n] = LocomotionTuning.current().get(n)


## Put the game's own dials back, then set `preset`'s. Returns the dials set.
static func apply(player: Player, preset: String) -> int:
	_remember(player)
	if player.tuning.resource_path != "":
		player.tuning = player.tuning.duplicate()  # not the shared config
	for n: String in _own.player:
		player.tuning.set(n, _own.player[n])
	for n: String in _own.loco:
		LocomotionTuning.current().set(n, _own.loco[n])
	var d := _preset(preset)
	var count := 0
	for n: String in (d.get("player", {}) as Dictionary):
		player.tuning.set(n, float(d.player[n]))
		count += 1
	for n: String in (d.get("loco", {}) as Dictionary):
		LocomotionTuning.current().set(n, float(d.loco[n]))
		count += 1
	return count


## The next blind number's movement; says only its number.
static func next(player: Player) -> int:
	var n := number % 4 + 1
	var preset := name_of(n)
	if preset == "":
		return 0
	apply(player, preset)
	number = n
	var overlay := player.get_tree().root.find_child("DebugOverlay", true, false)
	if overlay and overlay.has_method("toast"):
		overlay.call("toast", "Movement %d of 4   Ctrl+6 for the next" % n)
	return n
