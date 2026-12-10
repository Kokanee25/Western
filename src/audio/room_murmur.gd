class_name RoomMurmur
extends Node3D
## The murmur of a room full of men (#810, the first night's arrival; Sean: "the murmur stays a bed:
## the far, mixed hum of a crowded room. Nobody can tell who's murmuring, so a bed is right there").
## SaloonRoom owns one for saloon B's bar room; data `room.murmur` of config/valley_folk.json.
##
## Not a fade and not from the air: the bed is placed where the talk is. The men talking now (in the
## room, calm, not playing, mouths not shut by you coming in cold) are put in up to `groups`
## groups by where they are (the bar's men, a table's), and one loop plays at each group's middle at head height, as
## loud as that many men talking (`db` + 10 log10 men) and louder as the room livens (`mood_db`
## from the room's mood 0 to 1: a lively room talks over itself). GameAudio places each loop again
## every `replace_s` (Room inside, Muffled through the boards from the street, the air's highs by
## distance), so it builds down the street as you walk to it and is all round you once through the
## door. Trouble: the room's mood falls as each man takes it in (SaloonRoom's hush), and a man who
## isn't calm stops talking, so the bed falls with them; it eases back as they do (`ease_db_s`, down
## `fall_db_s`). Every distinct sound (a laugh, a cough, a toast) is a man's own (SaloonRoom's bits).
##
## The stand-in loop is SynthSounds' `walla` (no words); a recorded walla is #807's (the listening board).

var room: SaloonRoom
var d: Dictionary = {}
## One loop a group: {sound: AudioStreamPlayer3D, men: [id], db: target dB (SILENT when none)}.
var groups: Array = []
var _acc := 0.0
var _placed_acc := 0.0

const SILENT_DB := -80.0


func _init(r: SaloonRoom = null, data: Dictionary = {}) -> void:
	room = r
	d = data
	name = "RoomMurmur"


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


func _ready() -> void:
	# (Made on a worker thread, SaloonRoom's warm; each loop takes it once it's made: no hitch.)
	var count := int(_n("groups", 3))
	for i in count:
		var p := AudioStreamPlayer3D.new()
		p.name = "Bed_%d" % i
		p.unit_size = _n("unit_size", 3.0)
		p.max_db = _n("max_db", 3.0)
		p.volume_db = SILENT_DB
		# Each a little off the others (a different place in the loop, a shade of pitch), so three
		# groups aren't one voice thrice.
		p.pitch_scale = 1.0 + 0.03 * (i - 1)
		p.top_level = true
		add_child(p)
		groups.append({"sound": p, "men": [], "db": SILENT_DB, "at": Vector3.INF})


## Every frame from SaloonRoom.step (after its look round); places and levels the loops.
func step(delta: float) -> void:
	if room == null:
		return
	_acc += delta
	_placed_acc += delta
	var every := _n("replace_s", 0.25)
	if _acc >= every:
		_acc = 0.0
		_regroup()
	_level(delta)
	if _placed_acc >= every:
		_placed_acc = 0.0
		for g: Dictionary in groups:
			var p: AudioStreamPlayer3D = g.sound
			if p.playing:
				GameAudio.replace_loop(p)


## The men talking now: in the room, calm, at his chore or sat, not one of the band, mouth not shut.
func talkers() -> Array[StringName]:
	var out: Array[StringName] = []
	if room == null or not room.open():
		return out
	for id: StringName in room.ins:
		if room.folk._person(id).has("plays"):
			continue
		var b := room._brain(id)
		if not SaloonRoom.is_calm(b) or b.quiet > 0.0:
			continue  # (looking at trouble, or his mouth shut as you came in cold)
		out.append(id)
	return out


## The talkers in groups by where they are (as many groups as there are men for, `men_a_group` a
## group, up to `groups`: the bar's men, a table's): seeded far apart, then each man to his nearest
## and each group's middle again, a few times (k-means; Lloyd 1982). Each loop at its group's middle
## at head height; its target level by its men and the mood.
func _regroup() -> void:
	var at_of := {}
	for id: StringName in talkers():
		var man := room.folk.folk_man(id)
		if man != null:
			at_of[id] = man.global_position
	var ids: Array = at_of.keys()
	ids.sort()  # (the same groups from the same room, whatever order the men were seen in)
	var k := clampi(ceili(float(ids.size()) / int(_n("men_a_group", 3))), 0, groups.size())
	var mids: Array[Vector3] = []
	if k > 0:
		mids.append(at_of[ids[0]])
	while mids.size() < k:
		var far := -1.0
		var pick := Vector3.ZERO
		for id: StringName in ids:
			var near := INF
			for c: Vector3 in mids:
				near = minf(near, (at_of[id] as Vector3).distance_squared_to(c))
			if near > far:
				far = near
				pick = at_of[id]
		mids.append(pick)
	var of: Array = []
	for pass_ in 4:
		of = []
		for c in k:
			of.append([])
		for id: StringName in ids:
			var best := 0
			for c in k:
				if (at_of[id] as Vector3).distance_squared_to(mids[c]) < (at_of[id] as Vector3).distance_squared_to(mids[best]):
					best = c
			of[best].append(id)
		for c in k:
			if not (of[c] as Array).is_empty():
				var sum := Vector3.ZERO
				for id: StringName in of[c]:
					sum += at_of[id]
				mids[c] = sum / (of[c] as Array).size()
	var md: Array = d.get("mood_db", [-12.0, 0.0])
	var mood_db := lerpf(float(md[0]), float(md[1]), clampf(room.mood, 0.0, 1.0))
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		g.men = of[gi] if gi < k else []
		if (g.men as Array).is_empty() or room.mood < _n("under", 0.05):
			g.db = SILENT_DB
			continue
		g.at = mids[gi] + Vector3.UP * _n("head_y", 1.5)
		g.db = _n("db", -14.0) + 10.0 * log(float((g.men as Array).size())) / log(10.0) + mood_db
		(g.sound as AudioStreamPlayer3D).global_position = g.at


## Each loop eased toward its target (down faster than up: a room hushes quicker than it gets going);
## stopped once it's silent, started (a little under its level, then up) when it has men again.
func _level(delta: float) -> void:
	for gi in groups.size():
		var g: Dictionary = groups[gi]
		var p: AudioStreamPlayer3D = g.sound
		var want: float = g.db
		if not p.playing:
			if p.stream == null and GameAudio.enabled() and SynthSounds.made(&"walla"):
				p.stream = SynthSounds.get_sound(&"walla")
			if want <= SILENT_DB + 1.0 or p.stream == null or not p.is_inside_tree():
				continue
			p.volume_db = want - _n("start_under_db", 12.0)
			GameAudio.replace_loop(p)
			p.play(fmod(gi * 3.3, maxf(p.stream.get_length() - 0.1, 0.1)))
			continue
		var rate := _n("fall_db_s", 30.0) if want < p.volume_db else _n("ease_db_s", 6.0)
		p.volume_db = move_toward(p.volume_db, want, rate * delta)
		if want <= SILENT_DB + 1.0 and p.volume_db <= _n("off_db", -50.0):
			p.stop()
			p.volume_db = SILENT_DB


## The bed's level at `ears` (dB, the loops' levels summed by power): Godot's inverse distance and
## the wall's drop when a loop's on a muffled bus. What the tests measure down the street.
func heard_db(ears: Vector3) -> float:
	var power := 0.0
	for g: Dictionary in groups:
		var p: AudioStreamPlayer3D = g.sound
		if not p.playing or p.volume_db <= SILENT_DB + 1.0:
			continue
		power += db_to_linear(GameAudio.heard_db(p, ears)) ** 2
	return linear_to_db(sqrt(power)) if power > 0.0 else SILENT_DB


## For the bridge's `read room`: each loop's men, level, bus and place; the bed at your ears.
func report() -> Dictionary:
	var ears := GameAudio.ears_of(self)
	var out := {"talking": talkers().size(), "at_you_db": snappedf(heard_db(ears.global_position), 0.1) if ears else -80.0}
	out["groups"] = groups.map(func(g: Dictionary) -> Dictionary:
		var p: AudioStreamPlayer3D = g.sound
		return {"men": (g.men as Array).map(func(i: StringName) -> String: return String(i)), "playing": p.playing,
				"db": snappedf(p.volume_db, 0.1), "bus": String(p.bus), "at": p.global_position.snapped(Vector3.ONE * 0.01)})
	return out
