class_name DoorSounds
extends RefCounted
## A kicked door's sound in layers (#1921 phase 5; Sean's brief, #1914: "cloth/leather, low thump, sharp
## crack, loose board, debris"), all on the contact frame, and the hold giving way: the crack, then the
## bang as the leaf hits what's behind it, then its rebound and settle.
##
## Each layer plays Sean's own recordings when they're in `assets/audio/door/` (named by the list asked
## of him on #1921, "Sounds for the door": `1_kick_*`, `2_bar_snap_*`, `3_bang_*`, `4_settle_*`,
## `5_strain_*`, `6_nails_*`, `7_moves_*`, `8_chips_*`; credited in CREDITS.md), one take drawn a time.
## Until then a layer that has a door's own synthesised sound (SynthSounds: door_kick, wood_groan,
## wood_split, timber_crack, timber_crash) plays that; one that has none stays silent, never a stand-in
## (`missing` lists them: the PR and the `waiting on Sean` issue say which).

const DIR := "res://assets/audio/door/"
## layer -> [the recordings' prefix, the synthesised sound to use till then (&"" silent)]
const LAYERS := {
	&"thump": ["1_kick", &"door_kick"],
	&"snap": ["2_bar_snap", &"wood_split"],
	&"bang": ["3_bang", &"timber_crash"],
	&"settle": ["4_settle", &""],
	&"strain": ["5_strain", &"wood_groan"],
	&"nails": ["6_nails", &""],
	&"moves": ["7_moves", &""],
	&"chips": ["8_chips", &""],
	&"crack": ["", &"wood_split"],
}

static var _takes := {}  # prefix -> [AudioStream]


## Sean's takes for `prefix` (loaded once).
static func takes(prefix: String) -> Array:
	if prefix == "":
		return []
	if _takes.is_empty():
		_takes[""] = []
		if DirAccess.dir_exists_absolute(DIR):
			for f in ResourceLoader.list_directory(DIR):
				var ext := f.get_extension().to_lower()
				if ext in ["wav", "ogg", "mp3"]:
					var s: AudioStream = load(DIR + f)
					if s:
						var key := f.get_basename()
						for p: String in LAYERS.values().map(func(e: Array) -> String: return e[0]):
							if p != "" and key.begins_with(p):
								if not _takes.has(p):
									_takes[p] = []
								(_takes[p] as Array).append(s)
	return _takes.get(prefix, [])


## The layers with neither a recording nor a door's own synthesised sound (silent till Sean records them).
static func missing() -> Array[StringName]:
	var out: Array[StringName] = []
	for layer: StringName in LAYERS:
		var e: Array = LAYERS[layer]
		if takes(e[0]).is_empty() and e[1] == &"":
			out.append(layer)
	return out


## One layer at `at`: a take of Sean's if there is one, else its synthesised sound, else nothing.
static func layer(host: Node, which: StringName, at: Vector3, o: Dictionary, rng: RandomNumberGenerator) -> AudioStreamPlayer3D:
	if not GameAudio.enabled() or not LAYERS.has(which):
		return null
	var e: Array = LAYERS[which]
	var t := takes(e[0])
	if not t.is_empty():
		o = o.duplicate()
		o.stream = t[rng.randi() % t.size()]
		return GameAudio.play(host, which, at, o)
	if e[1] == &"":
		return null
	return GameAudio.play(host, e[1], at, o)


## A kick on a door that holds (`k` its worth, `hold` how far the hold's gone, `tore` a crack opened):
## your own movement, the leaf's thump and rattle in its frame, the hold straining, a crack's split.
static func kick(host: Node, at: Vector3, hold_at: Vector3, k: float, hold: float, tore: bool, rng: RandomNumberGenerator) -> void:
	var kk := clampf(k, 0.0, 1.0)
	layer(host, &"moves", at, {"volume_db": -10.0, "delay": false}, rng)
	layer(host, &"thump", at, {"volume_db": lerpf(-4.0, 2.0, kk), "pitch": rng.randf_range(0.9, 1.08)}, rng)
	if hold > 0.25:
		layer(host, &"strain", hold_at, {"volume_db": lerpf(-14.0, -1.0, clampf(hold, 0.0, 1.0)),
				"pitch": rng.randf_range(0.85, 1.1) - hold * 0.15, "after": 0.03}, rng)
	if tore:
		layer(host, &"crack", at, {"volume_db": -8.0 + hold * 4.0, "pitch": rng.randf_range(0.95, 1.2), "after": 0.02}, rng)
		layer(host, &"chips", at, {"volume_db": -12.0, "after": 0.25}, rng)


## The hold giving way at `at`: the bar's snap, or the bracket's or the keeper's nails tearing out.
static func give_way(host: Node, at: Vector3, kind: StringName) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	layer(host, &"snap" if kind == &"bar" else &"nails", at, {"volume_db": 5.0}, rng)
	if kind != &"bar" or takes("2_bar_snap").is_empty():
		layer(host, &"snap", at, {"volume_db": 2.0 if kind == &"bar" else -2.0, "pitch": 0.9}, rng)
	layer(host, &"chips", at, {"volume_db": -8.0, "after": 0.3}, rng)


## The leaf hitting what's behind it at `dps` (the bang), then rebounding and settling.
static func bang(host: Node, at: Vector3, dps: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at) ^ 77
	var hard := clampf(absf(dps) / 400.0, 0.2, 1.2)
	layer(host, &"bang", at, {"volume_db": lerpf(-6.0, 3.0, clampf(hard, 0.0, 1.0))}, rng)
	layer(host, &"settle", at, {"volume_db": -6.0, "after": 0.35}, rng)
