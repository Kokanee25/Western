class_name LoudmouthBit
extends Act
## The Loudmouth's bit on No Law's first night (#810 step 2; Sean 2026-11-13; CANON P15, S6; data
## config/moments/loudmouth_bit.json, its _doc the dials). Started by ValleyFolk (FolkDayBook._maybe_bit)
## from its hour once you're in saloon B's bar room; the bridge's `moment loudmouth_bit` too.
##
## - **Up**: StoryState nolaw.bit = on, and his own day (valley_folk.json: the `bit_corner` block, if
##   nolaw.bit = on) walks him from the bar to the bar room's piano corner by the folk's ways. Not the
##   stage (#902): it's upstairs in the dance hall and nobody in the bar room can see it.
## - **The bit**: the room's floor is his (`SaloonRoom.held_by`: no other bits handed out) and the band
##   stops for him (Band.hush). Each beat a line of the town's script (scene `bit`, PROPOSED, text only)
##   from his own mouth with a teller's bit (`tell`); then the room answers through its director
##   (`SaloonRoom.answer_joke`): only men who can see him laugh, grin, groan or heckle; the sheriff's
##   friends won't laugh at that one.
## - **Cut**: trouble in the room (the hush), the murder begun, or he's hurt: his sulk line and back to
##   the bar; nolaw.bit = cut. Done: nolaw.bit = done, back to the bar the same way.
## No Law's murder waits for it (FolkDayBook._maybe_murder).

var folk: ValleyFolk
var room: SaloonRoom
var teller: StringName
var man: HumanBody
## What was said: [t, line id, words].
var said: Array = []
## The room's answers to each joke (SaloonRoom.answer_joke's).
var answers: Array = []
var why := ""
var _beat := 0
var _next := 0.0
var _arrived := -1.0
var _band_t := 0.0


func begin() -> void:
	folk = street.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if street else null
	teller = StringName(String(data.get("teller", "loudmouth")))
	man = folk.folk_man(teller) if folk else null
	room = folk.room if folk else null
	if folk == null or room == null or man == null or not man.physiology.alive:
		why = "no folk, no room or no %s" % teller
		_note(why)
		_finish(&"none")
		return
	folk.bit = self
	fact("nolaw.bit", "on")
	state = &"walk"
	_note("-> walk")


## His place by the piano (his day's `bit_corner` block, while nolaw.bit is on).
func spot() -> Vector3:
	return folk.roster.post_of(folk.roster._person(teller))[0]


func _physics_process(delta: float) -> void:
	if done:
		return
	t += delta
	man = folk.folk_man(teller)
	if man == null or not man.physiology.is_conscious() or man.limp:
		_cut("he's down or gone")
		return
	if folk.murder != null and is_instance_valid(folk.murder) and not folk.murder.done:
		_cut("the murder's begun")
		return
	# Trouble in the room since he got up: the hush cuts him off.
	if room.since_trouble + 0.25 < t:
		_cut("trouble in the room")
		return
	match state:
		&"walk":
			if folk.state.get(teller) == &"in" and man.global_position.distance_to(spot()) < 1.0:
				if _arrived < 0.0:
					_arrived = t
				if t - _arrived >= float(data.get("settle_s", 1.2)):
					state = &"bit"
					room.held_by = &"bit"
					_next = t
					_note("-> bit")
			elif t > float(data.get("walk_s", 45.0)):
				why = "never got to his corner in %ss" % data.get("walk_s", 45.0)
				_end(&"missed", "missed")
		&"bit":
			_band_t -= delta
			if _band_t <= 0.0:
				_band_t = 1.0
				if folk.band != null and is_instance_valid(folk.band):
					folk.band.hush(&"bit")  # (kept hushed while he talks; it starts again on its own after)
			if t >= _next:
				_beat_step()


func _beat_step() -> void:
	var beats: Array = data.get("beats", [])
	if _beat >= beats.size():
		_end(&"done", "done")
		return
	var b: Dictionary = beats[_beat]
	var id := String(b.get("line", ""))
	var text := TownScript.pick([id], TownScript.seed_of(String(teller), id))
	if text == "":
		_beat += 1
		return
	var length := float(data.get("words_s", 0.33)) * text.split(" ", false).size() + 0.6
	var ok := room.act_bit(teller, {"what": &"tell", "for": length, "say": text, "say_at": 0.15, "line": id})
	if not ok:
		# Not free to tell it this tick (a bit still on him): a moment on, and he gives up after a while.
		_next = t + 0.5
		if t - float(said[-1][0] if not said.is_empty() else _arrived) > 12.0 + length:
			_cut("couldn't get a word in")
		return
	said.append([snappedf(t, 0.01), id, text])
	_note("says %s" % id)
	_beat += 1
	var kind := StringName(String(b.get("answer", "joke")))
	# The room answers once his last word's out (scheduled now, at that moment, through the director).
	var at := length - 0.3
	get_tree().create_timer(at, false, true).timeout.connect(func() -> void:
		if done or room == null:
			return
		var got := room.answer_joke(teller, id, kind, float(b.get("pull", 0.5)), data.get("answer", {}),
				data.get("friends", []), float(data.get("see_m", 13.0)))
		answers.append_array(got)
		_note("%s: %d answer" % [id, got.size()]))
	_next = t + length + float(b.get("after_s", 2.0))


func _cut(reason: String) -> void:
	if done:
		return
	why = reason
	if state == &"walk" and _arrived < 0.0 and said.is_empty():
		_end(&"cut", "cut")  # (not begun: no sulk, he just goes back)
		return
	var text := TownScript.pick(["bit.cut"], TownScript.seed_of(String(teller), "bit.cut"))
	if man != null and is_instance_valid(man) and man.physiology.is_conscious():
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		# His sulk only if he's himself: a gun out has him begging, not muttering (the playtest heard both at once).
		if brain != null:
			brain.cut_bit()
			if SaloonRoom.is_calm(brain) and brain.fear < 0.1:
				brain.say_line(text, {"tier": Speech.Tier.HAPPENING, "key": "bit.cut"})
				said.append([snappedf(t, 0.01), "bit.cut", text])
	_end(&"cut", "cut")


func _end(final_state: StringName, value: String) -> void:
	if room != null and room.held_by == &"bit":
		room.held_by = &""
	fact("nolaw.bit", value)
	_note("-> %s (%s)" % [final_state, why])
	_finish(final_state)


func reset() -> void:
	if room != null and room.held_by == &"bit":
		room.held_by = &""
	if folk != null and folk.bit == self:
		folk.bit = null
	queue_free()


func result() -> Dictionary:
	var r := super.result()
	r.merge({"why": why, "beat": _beat, "said": said, "answers": answers.size(),
			"laughs": answers.filter(func(a: Dictionary) -> bool: return a.what == "laugh").size(),
			"timeline": timeline})
	return r
