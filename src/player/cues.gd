class_name Cues
extends RefCounted
## The slice's cues (#1630; the whole-slice playtest of 2026-12-03, row 5 "say what's next and which
## key"): one line, once a game, at each moment a first-time player got lost at: the funeral's hour,
## the saloon on day 1's evening, G for the law, a kick at the shack's barred door, the sheriff's horse.
## The lines are config/cues.json's (PROPOSED). Told once: the StoryState fact `cue.<id>` (saved with the
## story; a fresh start wipes it). Shown the game's own way, a prompt (PlayerWounds.say), or a man's word.

const DATA := "res://config/cues.json"

static var _data := {}
## What was told this run ([id, text]), for the tests and the bridge.
static var told_log: Array = []


## How long a line must stay up to be read (#1847, Sean: every card and line stays till it can be
## read, never gone before): 3 s to see it's there, and a reading's time a word (ScreenText's
## 0.33 s, about 180 words a minute from a standing start).
static func read_s(text: String) -> float:
	return 3.0 + 0.33 * float(text.split(" ", false).size())


static func data(id: String) -> Dictionary:
	if _data.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_data = (d as Dictionary).get("cues", {}) if d is Dictionary else {}
	return _data.get(id, {})


static func told(id: String) -> bool:
	return StoryState.has_fact("cue." + id)


## Marked told (the fact), with its day and hour if a clock's given.
static func mark(id: String, text: String, clock: DayCycle = null) -> void:
	var day := clock.day if clock != null and is_instance_valid(clock) else 1
	var hour := clock.time_of_day if clock != null and is_instance_valid(clock) else -1.0
	StoryState.set_fact("cue." + id, true, day, hour)
	told_log.append([id, text])


## Show cue `id`'s line `key` to `p` (a prompt), once a game. True if shown now.
static func tell(p: Player, id: String, key := "text", clock: DayCycle = null) -> bool:
	if told(id) or p == null or p.wounds == null:
		return false
	var d := data(id)
	var text := String(d.get(key, ""))
	if text == "":
		return false
	mark(id, text, clock)
	p.wounds.say(text, maxf(float(d.get("seconds", 5.0)), read_s(text)), true)
	return true
