class_name WeatherTown
extends Node3D
## What the town does about the weather (`try weather`, #1825). His day's his own (FolkDayBook): while it rains
## or blows, a man whose block has him out in the open has another instead (`shelter`, asked at the end of
## `block_now`): in where he is, a place in the saloon, a roof to stand under, or the nearest door; when it's
## done his own block's back and he walks on to it. He's walked there as to any block, only quicker. The washing
## comes in before it (WeatherWash); horses start at thunder when it gets to them (Horse.shy); blood on open
## ground washes out; and what each man was in, he holds as news (TownNews.weather) and tells the next day. A storm
## the clock jumped over (you slept through it) is held all the same by the men whose day had them up (`passed`).

const LINES := "res://src/try/weather/lines.json"
const HURRY := 1.9
## Never to the saloon for shelter: they'd sooner stand in a doorway.
const NOT_SALOON: Array[StringName] = [&"store_wife", &"landlady", &"churchman", &"doctor", &"undertaker"]
## Places in the saloon for men in out of the rain, each a different stretch of floor or bar: [spot, doing].
const ROOM := [["bar_day_2", "drink"], ["bar_day_3", "drink"], ["bar_day_1", "drink"], ["bar_far", "drink"], ["bar_day_4", "drink"],
		["room_talk_a", "talk"], ["room_talk_b", "talk"], ["room_talk_c", "talk"], ["room_bar_end", "stand"]]
## Spots that are the same few feet of bar as another.
const SAME := {"bar_near": "bar_day_1", "bar_south": "bar_day_2", "bar_north": "bar_day_3", "bar_door_end": "bar_day_4"}
## A roof this far from a man will do him (m).
const PORCH_M := 45.0
## A stroke's thing seen from this far with a clear line (m).
const STRIKE_SEEN_M := 160.0
## Blood washed out: a pass this often (s), taking this share.
const WASH_EVERY := 4.0
const WASH_SHARE := 0.12

static var _lines := {}

var w: TryWeather
var wash: WeatherWash
## Man -> {event, was (his own block's key), block}: what he's doing about this one.
var _doing := {}
## Spot -> true (a roof over it); looked at once, on the physics frame.
var _roofed := {}
var _hurried: Array[StringName] = []
## Each hurried man's own pace, to give back (a mission's may not be the plain walk).
var _pace_was := {}
## Who was out under the sky at some time in it: "<event>" -> {pid: true}.
var _out := {}
## Events told of already, by who: "<event>" -> {pid: true}.
var _held := {}
## Its record in the town's news: event (or "<event>.flood") -> rid.
var _rids := {}
var _said_at := {}
var _look := 0.0
var _wash_t := 0.0
var _dice := RandomNumberGenerator.new()


static func lines() -> Dictionary:
	if _lines.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(LINES))
		_lines = j if j is Dictionary else {"_": true}
	return _lines


func _ready() -> void:
	_dice.seed = hash("town:%d" % w.plan.seed)
	w.thundered.connect(_on_thunder)
	if folk() != null:
		wash = WeatherWash.new()
		wash.name = "Washing"
		wash.w = w
		add_child(wash)


## Gone with the switch (or the world): nobody's left hurrying.
func _exit_tree() -> void:
	if w == null or not is_instance_valid(w) or w.valley == null or not is_instance_valid(w.valley) or folk() == null:
		return
	for pid: StringName in _hurried:
		_pace_back(pid)
	_hurried.clear()


func folk() -> ValleyFolk:
	return w.valley.folk if w.valley != null else null


func _physics_process(delta: float) -> void:
	_look -= delta
	_wash_t -= delta
	if _look > 0.0:
		return
	_look = 0.5
	var t := Prof.start()
	if _roofed.is_empty():
		_look_up()
	if _wash_t <= 0.0:
		_wash_t = WASH_EVERY
		if float(w.now.rain) >= w.tuning.wash_mm_h:
			_wash_blood()
	if folk() != null:
		_hurry_step()
		_witness_step()
		_talk_step()
	Prof.stop(&"weather_town", t)


# --- Out of it ----------------------------------------------------------------------------------------

func bad() -> bool:
	return w.raining() or w.dusty()


## His block `b` (his day's own), or what he does instead while the weather's on him.
func shelter(p: Dictionary, b: Dictionary) -> Dictionary:
	if b.is_empty() or not b.has("at") or not bad():
		if wash != null and not bad() and not b.is_empty():
			return wash.block(p, b)  # (from her dinner or the counter too)
		return b
	var pid := StringName(p.id)
	var f := folk()
	var sp := f.roster.spot(b.at)
	if not sp.has("lot"):
		return b  # under a roof already (a bar, a chair in a room)
	var dust := w.dusty()
	var name := str(b.at)
	if not dust and _roofed.get(name, false):
		return b  # he's on a porch: he watches it come down
	var event := String((w.now.event as Dictionary).get("id", ""))
	var was := FolkDayBook.block_key(b)
	var d: Dictionary = _doing.get(pid, {})
	# The one place for the whole of it, whatever his round would have had him do meanwhile.
	if not d.is_empty() and d.event == event:
		return d.block
	var block := _choose(pid, b, dust, event)
	_doing[pid] = {"event": event, "was": was, "block": block}
	return block


func _choose(pid: StringName, b: Dictionary, dust: bool, event: String) -> Dictionary:
	var f := folk()
	var out := {"from": b.from}
	var row: Dictionary = f.book.row(pid)
	var in_now := String(row.get("in", ""))
	if in_now != "" and not in_now.contains("@") and f.state.get(pid, &"out") == &"out":
		return out.merged({"in": in_now, "do": "home"})  # indoors: he stays there
	var dice := float(TownScript.seed_of(String(pid), "weather:%s:%d" % [event, w.plan.seed]) % 1000) / 1000.0
	if not pid in NOT_SALOON and dice < w.tuning.saloon_share and (f.hour() >= 10.0 or f.hour() < 3.0):
		for s: Array in ROOM:
			if _free(String(s[0]), pid):
				return out.merged({"at": s[0], "do": s[1]})
	var man: HumanBody = f.people.get(pid)
	var here: Vector3 = man.global_position if man != null and is_instance_valid(man) else f.roster.spot_point(f.roster.spot(b.at))[0]
	if not dust:
		var best := ""
		var best_m := PORCH_M
		for name: String in _roofed:
			if not _roofed[name] or not _free(name, pid):
				continue
			var m := (f.roster.spot_point(f.roster.spot(name))[0] as Vector3).distance_to(here)
			if m < best_m:
				best_m = m
				best = name
		if best != "":
			return out.merged({"at": best, "do": "stand"})
	return out.merged({"in": _door_by(here), "do": "home"})


## Nobody's block is `name` (nor the same stretch of bar), and nobody else has taken it for this.
func _free(name: String, pid: StringName) -> bool:
	var f := folk()
	var mine := String(SAME.get(name, name))
	for o: Dictionary in f.data.people:
		var id := StringName(o.id)
		if id == pid or o.has("act") or not o.has("day"):
			continue
		var at := ""
		if _doing.has(id) and bad() and _doing[id].event == (w.now.event as Dictionary).get("id", ""):
			at = str((_doing[id].block as Dictionary).get("at", ""))
		else:
			at = str(f.daybook.own_block(o, f.hour()).get("at", ""))
		if String(SAME.get(at, at)) == mine:
			return false
	return true


## The building whose door's nearest `at`: one the town's day goes in and out of.
func _door_by(at: Vector3) -> String:
	var f := folk()
	var best := "saloon"
	var best_m := INF
	for id: String in ["saloon", "general_store", "hotel", "livery", "blacksmith", "doctor", "undertaker"]:
		var m := f.door(StringName(id)).distance_to(at)
		if m < best_m:
			best_m = m
			best = id
	return best


## Which of the town's spots have a roof over them (as it's built, looked at once).
func _look_up() -> void:
	var f := folk()
	if f == null or not f.is_inside_tree():
		return
	var space := World.space(self)
	var spots: Dictionary = f.data.get("spots", {})
	for name: String in spots:
		if spots[name] is Dictionary and (spots[name] as Dictionary).has("lot"):
			var at: Vector3 = f.roster.spot_point(spots[name])[0] + Vector3.UP * 1.9
			_roofed[name] = not space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * 9.0, Layers.WORLD)).is_empty()
	_roofed["_"] = false


## Men on their way out of it step out; back to their own pace once there, or once it's over.
func _hurry_step() -> void:
	var f := folk()
	var now_in: Array[StringName] = []
	if bad():
		for pid: StringName in _doing:
			if f.state.get(pid) in [&"coming", &"going"] and _doing[pid].event == (w.now.event as Dictionary).get("id", ""):
				now_in.append(pid)
	for pid: StringName in now_in:
		if not pid in _hurried:
			_pace(pid)
			_caught(pid)
	for pid: StringName in _hurried:
		if not pid in now_in:
			_pace_back(pid)
	_hurried = now_in


func _brain(pid: StringName) -> CivilianBrain:
	var man: HumanBody = folk().people.get(pid)
	return man.get_node_or_null(^"Brain") as CivilianBrain if man != null and is_instance_valid(man) else null


func _pace(pid: StringName) -> void:
	var br := _brain(pid)
	if br != null:
		_pace_was[pid] = br.walk_speed
		br.walk_speed = HURRY


## His own pace again, unless something else has set it since.
func _pace_back(pid: StringName) -> void:
	var br := _brain(pid)
	if br != null and is_equal_approx(br.walk_speed, HURRY):
		br.walk_speed = float(_pace_was.get(pid, CivilianBrain.WALK))
	_pace_was.erase(pid)


func sheltering() -> int:
	if not bad():
		return 0
	var event := String((w.now.event as Dictionary).get("id", ""))
	return _doing.values().filter(func(d: Dictionary) -> bool: return d.event == event).size()


# --- What each man was in, and says of it -------------------------------------------------------------

## Every townsman awake while a storm's over the town or the dust is in it holds that; one who was out in it,
## that he was; one out of town while the creek's over its fords, the creek.
func _witness_step() -> void:
	var f := folk()
	if f.news == null:
		return
	if bad():
		var e: Dictionary = w.now.event
		if e.is_empty():
			return
		var verb := &"dust" if e.kind == WeatherPlan.DUST else &"storm"
		_hold(String(e.id), verb, "", func(pid: StringName, row: Dictionary) -> bool:
			return _awake(pid, row) and not String(row.get("in", "")).contains("@"))
	if w.creek.closed() and not w.creek.fords.is_empty():
		_hold("flood%d" % WeatherPlan.day_of(w.hours), &"flood", "the ford", func(pid: StringName, row: Dictionary) -> bool:
			return String(row.get("in", "")).contains("@") and _awake(pid, row))


func _hold(key: String, verb: StringName, over: String, who: Callable) -> void:
	var f := folk()
	var held: Dictionary = _held.get(key, {})
	var was_out: Dictionary = _out.get(key, {})
	for p: Dictionary in f.data.people:
		var pid := StringName(p.id)
		if was_out.has(pid) or p.has("act") or not p.has("day") or f.gone_for_good.has(pid) or f.state.get(pid) == &"dead":
			continue
		# Out in it: under no roof at any look while it's on, not only at its first drop (a man who ran ten yards to
		# the bar then wasn't "wet to the hide"; one who walked the street in it after was).
		var man: HumanBody = f.people.get(pid)
		var out := verb != &"flood" and man != null and is_instance_valid(man) and man.is_inside_tree() and _under_sky(man)
		if held.has(pid):
			if out:
				was_out[pid] = true
				_out[key] = was_out
				f.news.weather_to(pid, int(_rids[key]), true)
			continue
		if not bool(who.call(pid, f.book.row(pid))):
			continue
		if not _rids.has(key):
			_rids[key] = f.news.weather(verb, w.creek.near_town() if verb == &"flood" else Vector3.ZERO, over)
		held[pid] = true
		_held[key] = held
		if out:
			was_out[pid] = true
			_out[key] = was_out
		f.news.weather_to(pid, int(_rids[key]), out)


## The clock went from `from` to `to` (WeatherPlan's hours) in one step: you slept or rode through it. The storm or
## the dust that was on meanwhile is held by every man whose own day had him up and in town as it broke (out in it,
## if his day had him at an open spot then), under the hour it was, so the next day's talk is as if you'd been
## awake; and the rain's taken the blood off the open ground.
func passed(from: float, to: float) -> void:
	var f := folk()
	var rained := false
	for e: Dictionary in w.plan.events:
		var a := maxf(float(e.from), from)
		if a >= minf(float(e.to), to):
			continue
		rained = rained or e.kind == WeatherPlan.STORM
		if f == null or f.news == null:
			continue
		var key := String(e.id)
		var held: Dictionary = _held.get(key, {})
		var hour := fposmod(a, 24.0)
		for p: Dictionary in f.data.people:
			var pid := StringName(p.id)
			if held.has(pid) or p.has("act") or not p.has("day") or f.gone_for_good.has(pid) or f.state.get(pid) == &"dead":
				continue
			var b := f.daybook.own_block(p, hour)
			if b.is_empty() or String(b.get("do", "")) in ["sleep", "away"] or String(b.get("in", "")).contains("@"):
				continue
			if not _rids.has(key):
				_rids[key] = f.news.weather(&"dust" if e.kind == WeatherPlan.DUST else &"storm", Vector3.ZERO, "",
						WeatherPlan.day_of(a), hour)
			held[pid] = true
			_held[key] = held
			var out: bool = b.has("at") and f.roster.spot(b.at).has("lot") and not _roofed.get(str(b.at), false)
			if out:
				var was_out: Dictionary = _out.get(key, {})
				was_out[pid] = true
				_out[key] = was_out
			f.news.weather_to(pid, int(_rids[key]), out)
	if rained:
		# (An hour of it, live, is a score of passes: dried marks give up a quarter a pass.)
		for _pass in 14:
			_wash_blood(1.0)


func _awake(pid: StringName, row: Dictionary) -> bool:
	var man: HumanBody = folk().people.get(pid)
	if man != null and is_instance_valid(man):
		return man.physiology.is_conscious()
	return String(row.get("do", "")) != "sleep"


## The sky's over him (SightLight's own look at it).
func _open_over(man: HumanBody) -> bool:
	return SightLight.open_sky(man)


## Nothing over his head: the rain's on him (a porch's open sides give SightLight most of the sky, and he's dry).
func _under_sky(man: HumanBody) -> bool:
	var up := man.global_position + Vector3.UP * 1.9
	return World.space(self).intersect_ray(PhysicsRayQueryParameters3D.create(up, up + Vector3.UP * 9.0, Layers.WORLD)).is_empty()


## A stroke on the town (TryWeather): held by whoever's out where he could see what it hit.
func struck(row: Dictionary) -> void:
	var f := folk()
	if f == null or f.news == null or not row.seen:
		return
	var at: Vector3 = row.at
	var rid := 0
	for pid: StringName in f.people:
		var man: HumanBody = f.people[pid]
		if man == null or not is_instance_valid(man) or not man.is_inside_tree() or not man.physiology.is_conscious() \
				or man.global_position.distance_to(at) > STRIKE_SEEN_M or not _open_over(man) or f._person(pid).has("act"):
			continue
		var from := man.global_position + Vector3.UP * 1.6
		var hit := World.space(self).intersect_ray(PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * 0.5, Layers.WORLD))
		if not hit.is_empty() and (hit.position as Vector3).distance_to(at) > 4.0:
			continue
		if rid == 0:
			rid = f.news.weather(&"strike", at, thing_name(row))
		f.news.weather_to(pid, rid, true)


## What was hit, as a man would say it.
func thing_name(row: Dictionary) -> String:
	match String(row.what):
		"tree":
			return "a tree"
		"ground":
			return "the ground"
	var names: Dictionary = lines().get("things", {})
	for k: String in names:
		if String(row.id).contains(k):
			return String(names[k])
	return "a roof"


## His own words for a version of it (TownNews.line_of): the day it was, whether he was out in it, or was told.
static func words(pid: StringName, v: Dictionary, today: int) -> String:
	var said: Dictionary = lines().get("news", {})
	var key := String(v.weather)
	if v.how == &"told":
		key += ".told"
	elif v.get("out", false):
		key += ".out"
	var list: Array = said.get(key, said.get(String(v.weather), []))
	if v.weather == &"strike" and String(v.where) == "":
		list = said.get("strike.lost", list)  # (told on and gone wrong: he's lost what it hit)
	if list.is_empty():
		return ""
	var when := when_of(int(v.day), float(v.hour), today)
	var over := String(v.get("over", ""))
	var text := String(list[TownScript.seed_of(String(pid), "weather:%s:%d" % [v.weather, int(v.day)]) % list.size()])
	text = text.format({"when": when, "When": when.left(1).to_upper() + when.substr(1), "over": over,
			"Over": over.left(1).to_upper() + over.substr(1)})
	return text


static func when_of(day: int, hour: float, today: int) -> String:
	var night := hour >= 19.0 or hour < 5.0
	match today - (day - 1 if hour < 5.0 else day):
		0:
			return "tonight" if night else "today"
		1:
			return "last night" if night else "yesterday"
	return "the other night" if night else "the other day"


## One caught out says so as he goes, if you're by to hear it.
func _caught(pid: StringName) -> void:
	_bark(pid, "caught.dust" if w.dusty() else "caught.rain", 14.0, 9.0)


## Now and then, someone near you on what's outside, or on that last one.
func _talk_step() -> void:
	if not bad() or _dice.randf() > 0.02:
		return
	var f := folk()
	for pid: StringName in f.people:
		var man: HumanBody = f.people[pid]
		if man != null and is_instance_valid(man) and man.is_inside_tree() and f.state.get(pid) == &"in" and not _open_over(man):
			if _bark(pid, "in.dust" if w.dusty() else "in.rain", 9.0, 40.0):
				return


func _bark(pid: StringName, kind: String, near: float, gap: float) -> bool:
	var f := folk()
	var man: HumanBody = f.people.get(pid)
	var you := get_tree().get_first_node_in_group(&"player") as Node3D
	if man == null or not is_instance_valid(man) or you == null or you.global_position.distance_to(man.global_position) > near \
			or w._t - float(_said_at.get(kind, -INF)) < gap:
		return false
	var row: Dictionary = (lines().get("said", {}) as Dictionary).get(kind, {})
	var list: Array = row.get("lines", [])
	if list.is_empty():
		return false
	_said_at[kind] = w._t
	f.say_soon(man, String(list[_dice.randi() % list.size()]), {"key": "weather." + kind, "needs": row.get("needs", {}),
			"tier": Speech.Tier.AMBIENT})
	return true


# --- Horses, and the ground ---------------------------------------------------------------------------

## Thunder that's got here: every horse hears it (its loudness by how far off it was).
func _on_thunder(at: Vector3, m: float) -> void:
	if m > w.tuning.shy_m:
		return
	var hard := clampf(inverse_lerp(w.tuning.shy_m, w.tuning.shy_hard_m, m), 0.15, 1.0)
	for n: Node in get_tree().get_nodes_in_group(&"horses"):
		if n is Horse and (n as Horse).is_inside_tree():
			(n as Horse).shy(hard, at)
	if m < 500.0 and folk() != null:
		for pid: StringName in folk().people:
			if _bark(pid, "thunder", 9.0, 30.0):
				return


## Rain hard enough to run on open ground takes the blood off it: the tracks and stains go.
func _wash_blood(share := WASH_SHARE) -> void:
	var space := World.space(self)
	for d: Node in get_tree().get_nodes_in_group(&"blood_splats"):
		var s := d as Node3D
		if s == null or not s.is_inside_tree() or s.is_queued_for_deletion():
			continue
		var up := s.global_position + Vector3.UP * 0.2
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(up, up + Vector3.UP * 9.0, Layers.WORLD)).is_empty():
			Blood.take(self, s.global_position, 0.05, share)


# --- Saved --------------------------------------------------------------------------------------------

func save_dict() -> Dictionary:
	return {"doing": HumanBody.plain(_doing.duplicate(true)), "held": _held.duplicate(true), "rids": _rids.duplicate(),
			"out": _out.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	_doing = (d.get("doing", {}) as Dictionary).duplicate(true)
	_held = (d.get("held", {}) as Dictionary).duplicate(true)
	_rids = (d.get("rids", {}) as Dictionary).duplicate()
	_out = (d.get("out", {}) as Dictionary).duplicate(true)
