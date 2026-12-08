class_name BodyBuilds
extends RefCounted
## Body builds (#1697; docs/MOCAP.md "Builds"; config/body_builds.json): a man's build (thin,
## average, stocky, heavy) from his card's `body` (written into the config's `people` by
## tools/mocap/builds_from_cards.py), and its mass. He plays his build's version of a captured clip
## (MotionClip.load_clip(name, build), baked by tools/mocap/bake_builds.gd); LoadLean weighs what he
## carries against his build's mass.

const PATH := "res://config/body_builds.json"

static var _cfg := {}


static func _config() -> Dictionary:
	if _cfg.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_cfg = d if d is Dictionary else {"average": "average", "builds": {}, "people": {}}
	return _cfg


static func average() -> StringName:
	return StringName(_config().get("average", "average"))


## His build by his person id (average when his card gives none).
static func of(person_id: StringName) -> StringName:
	return StringName((_config().get("people", {}) as Dictionary).get(String(person_id), String(average())))


## The build's mass (kg); `fallback` for one that isn't in the config.
static func mass(build: StringName, fallback := 75.0) -> float:
	var b: Variant = (_config().get("builds", {}) as Dictionary).get(String(build))
	return float((b as Dictionary).get("mass_kg", fallback)) if b is Dictionary else fallback


## The build whose version of a clip he plays: empty for the average man (he plays the clip itself).
static func clip_build(person_id: StringName) -> StringName:
	var b := of(person_id)
	return &"" if b == average() else b
