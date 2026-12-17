class_name ShotHoles
extends RefCounted
## The holes Harlan shoots in the saloon's walls, and what the room makes of them (#1495; #1274's row 10, "a
## bullet hole you put in the saloon: a regular points at it and tells it wrong"; DESIGN §2 pillar 6). Data:
## `room.hole` of config/valley_folk.json (its `_doc` the dials). ValleyFolk owns one (`folk.holes`).
##
## - **The hole** (Events.bullet_hit, a wall's member, the ball Harlan's, in the room within `margin_m`):
##   a TownNews record (`hole`), with the man it was fired at (`whom`: the nearest within `whom_m` of the
##   ball's line) and the room's `keeper` (whose wall it is). The hole itself is the structure's (StructureMember
##   .add_hole, kept in the save with the building).
## - **Noticed only if sensed**: the men who saw him fire hold it (`saw`, TownNews.hole); a man in the room who
##   later sees the hole (within `see_m`, in front of him, nothing between: one ray) holds it `found`, nothing
##   known but the hole. Looked for once a second with the room (SaloonRoom.step), only by men who lack it.
## - **Answered by who he is**: the keeper, once he holds Harlan as the man who did it (saw it, or told so),
##   keeps it against him (TownRegard `holed_wall`, done to him). From the next evening (`from_hour`, a day
##   after the hole's), with Harlan in the room, a regular within `hear_m` of him who holds it and is free
##   (SaloonRoom.can_do), the hole within `tell_m` of him (across the room: #1679), points at it and tells it (`point` bit: his eyes and his hand to the hole, then to Harlan): what he
##   didn't see he makes up (TownNews.guess: who of `guess_who`, at whom of `guess_whom`, `nights` back), and
##   what he was told may have gone wrong on the way (TownNews' wrong slots). One telling a hole a night; a man
##   who knows it was Harlan is picked last (he'd say it to his face: the ".you" line), the keeper's own ".mine".
## - **It sticks**: the record and every version are TownNews' (saved, kept overnight: `saw` and `found` aren't
##   only told); what's told and charged here is saved too (`save_dict`).

var folk: ValleyFolk
var d: Dictionary = {}
## rid -> the town day it was last told in the room.
var told := {}
## "pid:rid" -> true: the keeper's regard taken for it.
var charged := {}
## Every telling: {rid, by, line, text, day, wrong, how}.
var log: Array = []
## The ball the last hole was made by (Ballistics' `ball`): its next hits are the same hole.
var _last_ball := 0


func _init(f: ValleyFolk = null, data: Dictionary = {}) -> void:
	folk = f
	d = data
	Events.bullet_hit.connect(_on_hit)


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


func _on_hit(info: Dictionary) -> void:
	if d.is_empty() or folk == null or folk.news == null or folk.room == null:
		return
	var member := info.get("collider") as StructureMember
	var shooter: Variant = info.get("shooter")
	if member == null or member.kind == &"glass" or not (shooter is Player):
		return
	var at: Vector3 = info.position
	if not folk.room.inside(at, _n("margin_m", 0.6)):
		return
	var harlan := shooter as Node3D
	# One ball, one hole as the room tells it (#2020's run: a ball through a wall's inside board and on into
	# the siding behind it was two holes, as it got there or not with the room's state that evening).
	var ball := int(info.get("ball", 0))
	if ball != 0 and ball == _last_ball:
		return
	_last_ball = ball
	var r := folk.news.hole(harlan, at, info.get("normal", Vector3.UP), _fired_at(harlan, at), StringName(info.get("member_id", &"")))
	r["keeper"] = String(d.get("keeper", ""))


## The man nearest the ball's line from Harlan to the hole, within `whom_m` of it (not past the hole), or &"".
func _fired_at(harlan: Node3D, at: Vector3) -> StringName:
	var from := harlan.global_position + Vector3.UP * 1.4
	var best := &""
	var best_d := _n("whom_m", 1.2)
	for pid: StringName in folk.people:
		var man: HumanBody = folk.people[pid]
		if man == null or not is_instance_valid(man) or not man.is_inside_tree():
			continue
		var p := man.global_position + Vector3.UP * 1.2
		var seg := at - from
		var k := clampf((p - from).dot(seg) / maxf(seg.length_squared(), 1e-6), 0.0, 1.0)
		var dd := p.distance_to(from + seg * k)
		if k > 0.05 and dd < best_d:
			best_d = dd
			best = pid
	return best


## Once a second with the room (SaloonRoom.step, the room open with men in and Harlan near): who sees a hole,
## the keeper's regard, and the telling.
func room_step(room: SaloonRoom, p: Node3D) -> void:
	if d.is_empty() or folk.news == null:
		return
	for r: Dictionary in folk.news.holes():
		if not room.inside(r.at as Vector3, _n("margin_m", 0.6)):
			continue
		var rid := int(r.id)
		for id: StringName in room.ins:
			if folk.news.version_of(id, rid).is_empty() and sees_hole(id, r):
				folk.news.found_hole(id, rid)
		_charge(r, p)
		_tell(room, r, p)


## Does `id` see the hole of `r` now: within `see_m`, before his face (`front`), nothing between (one ray)?
func sees_hole(id: StringName, r: Dictionary) -> bool:
	var man := folk.folk_man(id)
	if man == null or not man.physiology.is_conscious() or not man.parts.has(&"head"):
		return false
	var eye := (man.parts[&"head"] as Node3D).global_position
	var at: Vector3 = r.at
	var to := at - eye
	if to.length() > _n("see_m", 7.0):
		return false
	var fwd := -man.global_basis.z
	if Vector2(fwd.x, fwd.z).normalized().dot(Vector2(to.x, to.z).normalized()) < _n("front", 0.2):
		return false
	var space := man.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(eye, at + (r.n as Vector3).normalized() * 0.05)
	q.exclude = _rids(man)
	var hit := space.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(at) < 0.25


static func _rids(man: HumanBody) -> Array[RID]:
	var out: Array[RID] = []
	for c: Node in man.find_children("*", "CollisionObject3D", true, false):
		out.append((c as CollisionObject3D).get_rid())
	return out


## The keeper, once he holds Harlan as the man who shot his wall: `holed_wall`, done to him (once a hole).
func _charge(r: Dictionary, p: Node3D) -> void:
	var keeper := StringName(String(r.get("keeper", "")))
	var key := "%s:%d" % [keeper, int(r.id)]
	if keeper == &"" or charged.has(key) or folk.regard == null:
		return
	var v := folk.news.version_of(keeper, int(r.id))
	var man := folk.folk_man(keeper)
	if v.is_empty() or v.who != TownNews.HARLAN or man == null:
		return
	charged[key] = true
	folk.regard.saw_harlan("holed_wall", r.at, p, man, [], true)


## From the next evening, Harlan in the room by it: a regular points at the hole and tells it (once a night).
## `why` what last held it back (the bench's).
var why := ""
func _tell(room: SaloonRoom, r: Dictionary, p: Node3D) -> void:
	var rid := int(r.id)
	var day := folk.town_day()
	why = "you out of the room" if not room.you_in else ("the same day" if int(r.day) >= day else \
			("told tonight" if int(told.get(rid, -1)) == day else ("a story's on" if folk._story_on() else "")))
	if why == "" and not ValleyFolk.in_hours(folk.hour(), [_n("from_hour", 17.0), _n("to_hour", 3.0)]):
		why = "not the evening"
	if why == "" and room.since_trouble < _n("calm_s", 60.0):
		why = "trouble lately"
	# (Not "you by it": the room's men point across it. #1679: stood at the bar 14 m off, nobody told it.)
	if why != "":
		return
	var teller := _teller(room, r, p)
	if teller == &"":
		why = "nobody free who holds it near"
		return
	var v := folk.news.version_of(teller, rid)
	fill(teller, rid)
	var text := folk.news.line_of(teller, rid, TownNews.HARLAN)
	if text == "":
		return
	told[rid] = day
	folk.news.said(teller, rid)
	var hole: Vector3 = r.at
	room._give(teller, {"what": &"point", "for": _n("for_s", 4.5), "point": hole, "point_s": _n("point_s", 1.8), "look": p,
			"say": text, "line": "news.hole", "say_at": _n("say_at", 0.5)}, ["you"])
	log.append({"rid": rid, "by": String(teller), "text": text, "day": day, "wrong": String(v.wrong), "how": String(v.how),
			"who": String(v.who), "whom": String(v.whom), "night": int(v.get("day", TownNews.NO_DAY))})


## What `pid` doesn't know of hole `rid`'s story he makes up as he tells it (TownNews.guess by the data's names).
func fill(pid: StringName, rid: int) -> void:
	var v := folk.news.version_of(pid, rid)
	if not v.is_empty() and (v.who == &"" or v.whom == &"" or int(v.get("day", TownNews.NO_DAY)) == TownNews.NO_DAY):
		folk.news.guess(pid, rid, d.get("guess_who", []), d.get("guess_whom", []), d.get("nights", [2, 4]))


## Who tells it: of the men in the room free to, holding it, within `tell_m` of the hole and `hear_m` of you,
## the nearest to you; one who knows it was you, or the keeper, only if no other has it.
func _teller(room: SaloonRoom, r: Dictionary, p: Node3D) -> StringName:
	var best := &""
	var best_s := INF
	for id: StringName in room.ins:
		var v := folk.news.version_of(id, int(r.id))
		var man := folk.folk_man(id)
		if v.is_empty() or man == null or not room.can_do(id):
			continue
		if man.global_position.distance_to(r.at as Vector3) > _n("tell_m", 9.0) \
				or man.global_position.distance_to(p.global_position) > _n("hear_m", 7.0):
			continue
		var s := man.global_position.distance_to(p.global_position)
		if v.who == TownNews.HARLAN or String(id) == String(r.get("keeper", "")):
			s += 100.0
		if s < best_s:
			best_s = s
			best = id
	return best


func save_dict() -> Dictionary:
	return {"told": told.duplicate(), "charged": charged.duplicate()}


func load_dict(s: Dictionary) -> void:
	told = {}
	for k: Variant in s.get("told", {}):
		told[int(k)] = int(s.told[k])
	charged = (s.get("charged", {}) as Dictionary).duplicate()
