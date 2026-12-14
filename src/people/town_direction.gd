class_name TownDirection
extends RefCounted
## What the town says to send Harlan on, outside any one act's scene (the direction pass, #1874;
## docs/scripts/direction.md; data config/town_direction.json): the foreman's man on the boardwalk on
## day 1 and on the saloon's walk from the lamps' hour (1.9, 2.9: Sean's C, the hook), the barkeep
## closing up when Earl wasn't carried (3.7), the doctor's "go to bed" (3.6's again), the barkeep's
## morning word (4.1) and the doctor's word after a missed funeral (5.3). Each once, by the story's facts
## (StoryState); the again-lines on a stall (Stalls). Run by ValleyFolk on the physics frame.

const HOOK := &"hook_man"

var vf: ValleyFolk
var data := {}
## What's been said, in order: [beat, text] (the tests, the runs).
var said: Array = []
var stalls := Stalls.new()
var _t := 0.0
var _tick := 0.0
var _hook_state := &""  # "", "boardwalk", "going", "walk"
var _hook_t := 0.0
var _walk_said_day := -1


func _init(folk: ValleyFolk, d: Dictionary) -> void:
	vf = folk
	data = d


static func load_data() -> Dictionary:
	var path := "res://config/town_direction.json"
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


func _player() -> Player:
	return vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _sec(k: String) -> Dictionary:
	return data.get(k, {})


## A scene is speaking (an act running, or its card up): the town keeps quiet.
func _scene_on() -> bool:
	for m: Node in vf.get_tree().get_nodes_in_group(&"moment"):
		if m is Act and ((m as Act).card_up() or (m is SheriffOnRoad and not (m as Act).done)):
			return true
	return false


func _fact(k: String) -> Variant:
	return StoryState.get_fact(k, null)


## A fact as a string ("" if it isn't set).
func _fs(k: String) -> String:
	return str(StoryState.get_fact(k, ""))


func _put_fact(k: String, v: Variant) -> void:
	StoryState.set_fact(k, v, vf.town_day(), vf.hour())


func _say(man: Node, beat: String, text: String) -> void:
	if text == "" or man == null or not is_instance_valid(man):
		return
	said.append([beat, text])
	Events.spoke.emit(man, text)


func _can_talk(man: HumanBody) -> bool:
	return man != null and is_instance_valid(man) and man.physiology != null and man.physiology.alive \
			and man.physiology.is_conscious() and not man.limp


func step(delta: float) -> void:
	_t += delta
	_tick += delta
	if _tick < float(data.get("every_s", 0.25)):
		return
	var dt := _tick
	_tick = 0.0
	var p := _player()
	if p == null or _scene_on():
		return
	_hook_step(p, dt)
	_sundown_step(p)
	_closing_step(p)
	_bed_step(p)
	_morning_step(p)
	_missed_step(p)


# --- The foreman's man (1.9, 2.9) -------------------------------------------------------------------

func _hook_step(p: Player, dt: float) -> void:
	var hd := _sec("hook")
	if hd.is_empty() or vf.roster._person(HOOK).is_empty():
		return
	var man := vf.people.get(HOOK) as HumanBody
	var murder := StoryState.has_fact("nolaw.murder")
	match _hook_state:
		&"":
			if murder:
				return
			if StoryState.has_fact("sheriff.care") and not StoryState.has_fact("nolaw.asked") and _boardwalk_here(p, hd):
				_hook_up(p, hd)
			elif StoryState.has_fact("sheriff.care") and _walk_hour(hd):
				_walk_up(hd)
		&"boardwalk":
			_hook_t += dt
			if _hook_t > 1.0 and not StoryState.has_fact("nolaw.asked"):
				var left := _fs("sheriff.care") == SheriffOnRoad.LEFT
				if _can_talk(man):
					man.face(p.global_position + Vector3.UP * 1.5)
					_say(man, "hook.boardwalk", String(hd.get("boardwalk_left" if left else "boardwalk", "")))
				_put_fact("nolaw.asked", true)
				_hook_t = 0.0
				_hook_state = &"going"
		&"going":
			_hook_t += dt
			if man == null or not is_instance_valid(man) or (_hook_t > 6.0 and not vf.seen(man.global_position)) or _hook_t > float(hd.get("go_s", 25.0)):
				vf.release(HOOK)
				_hook_state = &""
		&"walk":
			if man == null or not is_instance_valid(man) or murder or not _walk_hour(hd):
				if man == null or not is_instance_valid(man) or not vf.seen(man.global_position) or murder:
					vf.release(HOOK)
					_hook_state = &""
				return
			var day := vf.town_day()
			if _walk_said_day != day and _flat(p.global_position, man.global_position) < float(hd.get("say_m", 7.0)) and _can_talk(man):
				_walk_said_day = day
				var first := int((StoryState.when.get("sheriff.care", [day]) as Array)[0])
				man.face(p.global_position + Vector3.UP * 1.5)
				_say(man, "hook.walk", String(hd.get("walk_again" if day > first else "walk", "")))
				_put_fact("nolaw.hook_walk", day)


## Day 1, the sheriff's scene over: out of the doctor's (taken in), or into Main Street (left him).
func _boardwalk_here(p: Player, hd: Dictionary) -> bool:
	if vf.town_day() != int((StoryState.when.get("sheriff.care", [vf.town_day()]) as Array)[0]):
		return false
	var at := p.global_position
	if _fs("sheriff.care") == SheriffOnRoad.LEFT:
		return absf(at.z) < float(hd.get("street_z_m", 12.0)) and absf(at.x) < float(hd.get("street_x_m", 150.0))
	var door := vf.door(&"doctor")
	return door != Vector3.ZERO and not vf.past_door(&"doctor", at) and _flat(at, door) < float(hd.get("door_m", 9.0))


func _walk_hour(hd: Dictionary) -> bool:
	return FolkDayBook.in_hours(vf.hour(), [float(hd.get("walk_h", 18.75)), float(hd.get("until_h", 2.0))])


## He steps up beside you on the walk: `step_m` along the street from you, the side you aren't looking.
func _hook_up(p: Player, hd: Dictionary) -> void:
	var step := float(hd.get("step_m", 3.5))
	var look := -p.global_basis.z
	var side := Vector3(-1.0 if look.x > 0.0 else 1.0, 0.0, 0.0)
	var at := p.global_position + side * step
	at.y = vf.floor_under(at.x, at.z, p.global_position.y)
	var man := vf.take(HOOK, at, p.global_position)
	if man == null:
		return
	_hook_state = &"boardwalk"
	_hook_t = 0.0


func _walk_up(hd: Dictionary) -> void:
	var wa: Array = hd.get("walk_at", [6.2, -1.7])
	var at := vf.lot_point("saloon", float(wa[0]), float(wa[1]))
	if vf.seen(at):
		return  # (he's there when you come: never put there in your sight)
	var man := vf.take(HOOK, at, at + Vector3(0.0, 0.0, 1.0 if at.z < 0.0 else -1.0))
	if man != null:
		_hook_state = &"walk"


# --- The doctor's at sundown (2.8) -------------------------------------------------------------------

var _sundown: Array = []
var _sundown_next := 0.0


func _sundown_step(p: Player) -> void:
	var sd := _sec("sundown")
	var care := _fs("sheriff.care") if StoryState.has_fact("sheriff.care") else ""
	if sd.is_empty() or care == "":
		return
	var doc := vf.folk_man(&"doctor")
	if not _sundown.is_empty():
		if _t < _sundown_next or not _can_talk(doc):
			return
		var text := String(_sundown.pop_front())
		_say(doc, "sundown", text)
		_sundown_next = _t + FaceSpeech.read_seconds(text) + float(sd.get("gap_s", 0.8))
		return
	if StoryState.has_fact("sheriff.sundown") or StoryState.has_fact("nolaw.murder") \
			or vf.town_day() != int((StoryState.when.get("sheriff.care", [vf.town_day()]) as Array)[0]) \
			or not FolkDayBook.in_hours(vf.hour(), [float(sd.get("from_h", 17.5)), 23.5]):
		return
	var door := vf.door(&"doctor")
	var at := p.global_position
	var by_door := vf.past_door(&"doctor", at) or (door != Vector3.ZERO and _flat(at, door) < float(sd.get("door_m", 4.0)))
	if not by_door or not _can_talk(doc) or _flat(doc.global_position, at) > float(sd.get("say_m", 7.0)):
		return
	_put_fact("sheriff.sundown", true)
	doc.face(at + Vector3.UP * 1.5)
	_sundown = [String(sd.get("good" if care == "good" else "poor", "")), String(sd.get("ball", "")), String(sd.get("go", ""))]
	_sundown_next = _t


# --- The night's end (3.6, 3.7), the morning (4.1), the funeral missed (5.3) ------------------------

func _in_saloon(p: Player) -> bool:
	return vf.past_door(&"saloon", p.global_position)


func _night() -> bool:
	return not StoryState.has_fact("nolaw.morning")


## 3.7: Earl not carried to the doctor's; the barkeep closes up.
func _closing_step(p: Player) -> void:
	var cd := _sec("closing")
	var how := _fs("nolaw.murder") if StoryState.has_fact("nolaw.murder") else ""
	if cd.is_empty() or how in ["", "begun", "earl"] or _fs("nolaw.earl") == "doctor's" \
			or StoryState.get_fact("nolaw.carried_earl", "") == "yes" or not _night():
		return
	var bk := vf.folk_man(&"barkeep")
	var inside := _in_saloon(p)
	if not stalls.was_said("closing.first") and inside and _can_talk(bk) and _flat(bk.global_position, p.global_position) < float(cd.get("say_m", 8.0)):
		stalls.due("closing.first", true, _t, 0.0)
		_say(bk, "closing", String(cd.get("line", "")))
		return
	if stalls.was_said("closing.first") and stalls.due("closing", inside, _t, float(cd.get("again_s", 45.0))) and _can_talk(bk):
		_say(bk, "closing_again", String(cd.get("again", "")))


## 3.6's again: Earl at the doctor's, and you still about his door.
func _bed_step(p: Player) -> void:
	var bd := _sec("bed")
	if bd.is_empty() or _fs("nolaw.earl") != "doctor's" or not _night():
		return
	var door := vf.door(&"doctor")
	var near := door != Vector3.ZERO and _flat(p.global_position, door) < float(bd.get("near_m", 25.0))
	if stalls.due("bed", near, _t, float(bd.get("again_s", 60.0))):
		var doc := vf.folk_man(&"doctor")
		var text := String(bd.get("line", ""))
		if _can_talk(doc) and _flat(doc.global_position, p.global_position) < 15.0:
			_say(doc, "bed", text)
		else:
			said.append(["bed", text])
			var w := p.wounds
			if w:
				w.say("Doctor, from his door: \"%s\"" % text, FaceSpeech.read_seconds(text))


## 4.1: the morning after, before the doctor sends: the barkeep, as you come down.
func _morning_step(p: Player) -> void:
	var md := _sec("morning")
	if md.is_empty() or not StoryState.has_fact("nolaw.morning") or StoryState.has_fact("nolaw.sheriff") or stalls.was_said("morning"):
		return
	var bk := vf.folk_man(&"barkeep")
	if _in_saloon(p) and _can_talk(bk) and _flat(bk.global_position, p.global_position) < float(md.get("say_m", 8.0)):
		stalls.due("morning", true, _t, 0.0)
		_say(bk, "morning", String(md.get("line", "")))


## 5.3: missed the funeral (or out of the doctor's hearing at it): that evening his word comes by a townsman.
func _missed_step(p: Player) -> void:
	var md := _sec("missed")
	if md.is_empty() or not StoryState.has_fact("nolaw.funeral") or StoryState.has_fact("nolaw.doc_word") \
			or stalls.was_said("missed") or StoryState.has_fact("nojustice.met"):
		return
	if not FolkDayBook.in_hours(vf.hour(), md.get("hours", [16.0, 22.0])):
		return
	var best: HumanBody = null
	var best_d := float(md.get("speaker_m", 9.0))
	for m: Variant in vf.people.values():
		if m is HumanBody and is_instance_valid(m) and _can_talk(m) and String((m as HumanBody).person_id) != String(HOOK):
			var d := (m as HumanBody).global_position.distance_to(p.global_position)
			if d < best_d:
				best = m
				best_d = d
	if best != null:
		stalls.due("missed", true, _t, 0.0)
		_say(best, "missed", String(md.get("line", "")))
		_put_fact("nolaw.doc_word", "townsman")
