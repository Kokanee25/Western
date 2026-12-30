class_name TownSilences
extends RefCounted
## One good line where there was none (#2233). TownMoments writes down what happened in front of people and
## what was said to it; when a beat has gone by and nobody's spoken, the best-placed one who saw it does:
## a line of the town's script picked by TownBarks (`on` "silence.<kind>"), said through Speech.say.
##
## Never on top of talk (but `over`: a gun out, the doctor's work and a door are said through the room's chatter): a moment that's met a line is left alone, one line a moment, `gap_s` between any two
## of these, and each kind again no sooner than its `again_s`. Never into a scene's silence (a mission's, the
## murder's evening, a man a scene holds). What it can't say truly it doesn't: the picker's `if` (its `saw`
## tags are the moment's own: `tags`), and Speech's need `moment`: it's still so as he opens his mouth (the
## man still out cold, the gun still in your hand, you still at the door).
##
## A knock at a shut door is answered through it (a DoorVoice: no body, the door stays barred), by someone the
## book has in there. Data: config/valley_folk.json's `silences`.

## After your shot there's nothing to say about the gun for this long (s): a silence that's right.
const FIRED_S := 180.0
const DIALS := {"gap_s": 8.0, "you_m": 12.0, "busy_m": 9.0, "speaker_m": 12.0}

## Behind the door: where the words come from, and whose they are (Speech reads `person_id`).
class DoorVoice extends Node3D:
	var person_id := &""

var vf: ValleyFolk
var data := {}
## Off: nobody speaks to one (the bridge's `lr_silences off`, for the town as it was).
var on := true
## The last lines it had said: {id, key, by, kind, t}.
var log: Array[Dictionary] = []
var _last_t := -INF
var _again := {}
var _doors := {}


func _init(folk: ValleyFolk = null, d: Dictionary = {}) -> void:
	vf = folk
	data = d
	if vf != null:
		Speech.source(&"moment", speech_moment)


func _dial(k: String) -> float:
	return float(data.get(k, DIALS[k]))


## What `kind` asks ({} for one that's left silent).
func rule(kind: String) -> Dictionary:
	return (data.get("kinds", {}) as Dictionary).get(kind, {})


## Each open moment nobody's spoken to, its beat gone by (twice a second, TownMoments.step).
func step(open: Array[Dictionary]) -> void:
	if not on:
		return
	for m: Dictionary in open:
		if m.line != "" or m.get("tried", false):
			continue
		var r := rule(m.kind)
		if r.is_empty():
			m.tried = true
			continue
		if vf._ran - float(m.t) < float(r.get("after", 2.5)):
			continue
		if vf._ran - _last_t < _dial("gap_s") or vf._ran - float(_again.get(_kind_of(m), -INF)) < float(r.get("again_s", 60.0)):
			continue
		if scene_on(m.at) or (not r.get("over", false) and _talk_by(m.at)):
			continue
		if speak(m, r):
			return


static func _kind_of(m: Dictionary) -> String:
	return "%s|%s" % [m.kind, m.sub]


## A story's evening or scene is on, or a scene's holding someone by it: its silences are its own.
func scene_on(at: Vector3) -> bool:
	if vf._story_on() or vf._story_on(true):
		return true
	for id: StringName in vf.people:
		var man := vf.folk_man(id)
		if man != null and man.is_inside_tree() and SceneHold.holding(man) != null and Speech.at_of(man).distance_to(at) < 30.0:
			return true
	return false


## Somebody's mid-line near it already.
func _talk_by(at: Vector3) -> bool:
	for id: StringName in vf.people:
		var man := vf.folk_man(id)
		if man != null and man.is_inside_tree() and Speech.speaking(man) and Speech.at_of(man).distance_to(at) < _dial("busy_m"):
			return true
	return false


## The first of those who saw it with a line for it says it. True if one did.
func speak(m: Dictionary, r: Dictionary) -> bool:
	if m.kind == "knock":
		return _through_door(m, r)
	var ids: Array = (m.seers as Array).duplicate()
	for k: String in ["whom", "who"]:  # (`first`: the one it's about has it himself, the doctor at his work)
		if String(r.get("first", "")) == k and String(m[k]) != "":
			ids = [m[k]] + ids
	if r.get("only", false):
		ids = ids.slice(0, 1)
	for id: String in ids:
		var man := vf.folk_man(StringName(id))
		if man == null or not _free(man, r) or man.global_position.distance_to(m.at) > float(r.get("speaker_m", _dial("speaker_m"))):
			continue
		var l := pick(id, man, m)
		if l.is_empty():
			continue
		if _say(man, l, m, r):
			return true
	return false


## Awake, on his feet as himself, nobody's scene's, not mid-exchange, and calm unless `r` says his nerves may be up.
func _free(man: HumanBody, r: Dictionary) -> bool:
	var b := man.get_node_or_null(^"Brain") as CivilianBrain
	if b == null or not b.may_speak() or Speech.speaking(man) or Speech.in_scene(man) or man.limp:
		return false
	if vf.overheard != null and vf.overheard.busy(man.person_id):
		return false
	return bool(r.get("shaken", false)) or TownNews._calm(b)


## His line for it: [id, text], or [].
func pick(id: String, man: HumanBody, m: Dictionary) -> Array:
	if vf.barks == null or vf.roster._person(StringName(id)).is_empty():
		return []
	var ctx := vf.bark_ctx(StringName(id), man)
	ctx["saw"] = tags(m, id)
	ctx.erase("grim")  # (it's no idle talk: it's about what he's looking at)
	var whom := String(m.whom)
	var name := vf.daybook._down_name(StringName(whom)) if whom != "" and whom != String(TownNews.HARLAN) and vf.people.has(StringName(whom)) else ""
	return vf.barks.pick("silence." + String(m.kind), ctx, vf.town_day(), vf._ran, {"whom": name} if name != "" else {})


func _say(man: Node, l: Array, m: Dictionary, r: Dictionary) -> bool:
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player
	var tier := Speech.TIER_NAMES.find(String(r.get("tier", "happening")))
	var ok := Speech.say(man, String(l[1]), {"tier": maxi(tier, 0), "key": String(l[0]), "moment": m, "to": p})
	if not ok:
		return false
	if man is HumanBody and p != null and String(m.who) == String(TownNews.HARLAN) and m.kind != "met":  # (he's walking: he says it going by)
		(man as HumanBody).face(p.global_position + Vector3.UP * 1.5)
	_last_t = vf._ran
	_again[_kind_of(m)] = vf._ran
	m.tried = true
	log.append({"kind": m.kind, "sub": m.sub, "key": String(l[0]), "by": id_of(man), "text": String(l[1]), "t": vf._ran})
	if log.size() > 200:
		log.pop_front()
	vf.heard.append([id_of(man), String(l[0]), String(l[1])])
	return true


static func id_of(n: Node) -> String:
	return Speech._id_of(n)


## What a line's `saw` may ask of a moment, as `id` saw it: "you" (your doing) or "them"; its `sub`; "gun" your
## gun's out; "badge"; "him:<id>" who it was done to, "by:<id>" who did it; "asleep" he's in his bed; "late" past ten;
## "bleeding" the man it's about is bleeding; "out" he's out cold; "your_work" it was you who put him there.
func tags(m: Dictionary, id: String) -> Array:
	var out: Array = ["you" if String(m.who) == String(TownNews.HARLAN) else "them", "him:" + String(m.whom), "by:" + String(m.who)]
	if String(m.sub) != "":
		out.append(String(m.sub))
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null
	if p != null and p.drink != null and p.drink.gun_out():
		out.append("gun")
	if StoryState.has_fact("nolaw.deputy"):
		out.append("badge")
	if String(vf.book.row(StringName(id)).get("do", "")) == "sleep":
		out.append("asleep")
	var him: Node = m.get("down") if is_instance_valid(m.get("down")) else vf.folk_man(StringName(String(m.whom)))
	if him is HumanBody and (him as HumanBody).physiology != null and not (him as HumanBody).physiology.bleeds.is_empty():  # (not `wounds`: a fist's bruise is one)
		out.append("bleeding")
	if him is HumanBody and (him as HumanBody).physiology != null and not (him as HumanBody).physiology.is_conscious():
		out.append("out")
	if vf.moments != null and vf.moments.did_it(String(m.whom)) == String(TownNews.HARLAN):
		out.append("your_work")
	if vf.hour() >= 22.0 or vf.hour() < 5.0:
		out.append("late")
	return out


# --- Is it still so? -------------------------------------------------------------------------------------

## Speech's `moment`: the moment the line's about is still so (`want` false never is).
func speech_moment(want: Variant, _speaker: Node, opts: Dictionary) -> bool:
	return opts.get("moment") is Dictionary and still(opts.moment) == bool(want)


func still(m: Dictionary) -> bool:
	if vf == null or vf._ran - float(m.t) > 30.0:
		return false
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player
	match String(m.kind):
		"laid_out", "still_down":
			var man := vf.folk_man(StringName(String(m.whom)))
			return man != null and man.physiology.alive and not man.physiology.is_conscious()
		"doctor":
			var him: Variant = m.get("down")
			return him != null and is_instance_valid(him) and (him as HumanBody).physiology.alive
		"come_round":
			var man := vf.folk_man(StringName(String(m.whom)))
			return man != null and man.physiology.alive and man.physiology.is_conscious()
		"beaten_goes":
			var man := vf.folk_man(StringName(String(m.who)))
			return man != null and man.physiology.alive and man.physiology.is_conscious()
		"died":
			var man := vf.folk_man(StringName(String(m.whom)))
			return man != null and not man.physiology.alive
		"gun_drawn", "gun_kept_out", "gun_aimed":
			return _by(p, m.at, 14.0) and p.drink != null and p.drink.gun_out() and not _fired(m.at)
		"gun_put_up":
			return _by(p, m.at, 14.0) and p.drink != null and not p.drink.gun_out() and not _fired(m.at)
		"knock":
			return _by(p, m.at, 7.0)
		"met":
			var man := vf.folk_man(StringName(String(m.whom)))
			return man != null and p != null and man.global_position.distance_to(p.global_position) < 7.0 and man.physiology.is_conscious()
		"came_in":
			return p != null and vf.room != null and vf.room.inside(p.global_position)
		"put_out":
			return p != null and vf.room != null and not vf.room.inside(p.global_position)
		"arrest", "jailed", "jailed_drunk", "let_go", "looked_away", "sober":
			return _by(p, m.at, 20.0)
	return true


## A shot let off about here in the last `FIRED_S`: nobody has a word to say about a gun that's gone off.
func _fired(at: Vector3) -> bool:
	return vf._ran - vf.moments.fired_t < FIRED_S and vf.moments.fired_at.distance_to(at) < 30.0


static func _by(p: Player, at: Vector3, within: float) -> bool:
	return p != null and p.is_inside_tree() and p.global_position.distance_to(at) <= within


# --- Through a shut door ---------------------------------------------------------------------------------

## The one in there likeliest to come to the door: its keeper, the house's own, then whoever's up. Asleep last.
func _through_door(m: Dictionary, r: Dictionary) -> bool:
	var place := StringName(String(m.whom))
	if String(m.sub) != "shut, somebody in":
		m.tried = true  # (nobody in: nobody answers. Open: the keeper's coming, FolkIndoors._shop_answers)
		return false
	var you := vf.get_tree().get_first_node_in_group(&"player") as Player
	if place == FolkRoster.home_of(vf.roster._person(FetchHelp.DOCTOR)) and vf.indoors.hurt_by_door(place, you) != null:
		m.tried = true  # (a hurt man at the doctor's: he's coming, FetchHelp.at_door)
		return false
	var own: Array = (r.get("doors", {}) as Dictionary).get(String(place), [])
	var found: Array = []
	for id: StringName in vf.book.inside(place):
		var pd := vf.roster._person(id)
		if pd.is_empty() or pd.has("act") or vf.coming_to_door.has(id):
			continue
		var at := own.find(String(id))
		found.append([at if at >= 0 else (20 if FolkRoster.home_of(pd) == place else 40), String(id)])
	found.sort()
	for x: Array in found:
		if int(x[0]) >= 40:
			continue  # (in somebody else's house on an errand: not his to answer)
		var ctx := _book_ctx(StringName(x[1]))
		ctx["saw"] = tags(m, x[1])
		var l := vf.barks.pick("silence.knock", ctx, vf.town_day(), vf._ran)
		if l.is_empty():
			continue
		if _say(_voice_at(place, StringName(x[1]), m.at), l, m, r):
			return true
	return false


## What the picker's told of someone with no body here (as ValleyFolk.bark_ctx tells it of one with).
func _book_ctx(id: StringName) -> Dictionary:
	var o := vf.regard.opinions(id) if vf.regard else {}
	return {"pid": String(id), "pools": vf.daybook.pools_of(id), "band": String(vf.regard.band_of(o)) if vf.regard else "",
			"opinion": o, "hour": vf.hour(), "day_kind": String(vf.day_kind(vf.town_day())), "at": [String(vf.book.row(id).get("in", ""))],
			"spot": String(vf.book.row(id).get("do", "")), "indoors": true, "hearers": [String(TownNews.HARLAN)]}


func _voice_at(place: StringName, id: StringName, at: Vector3) -> DoorVoice:
	var v: DoorVoice = _doors.get(place)
	if v == null or not is_instance_valid(v):
		v = DoorVoice.new()
		v.name = "DoorVoice_%s" % place
		vf.add_child(v)
		_doors[place] = v
	v.person_id = id
	v.global_position = at
	return v
