class_name FolkDayBook
extends RefCounted
## ValleyFolk's day book (#1365, split from valley_folk.gd, moves only): the town's day by the clock.
## Seeing (nobody comes or goes where you can see it), the clock and the calendar, each man's blocks,
## legs and rounds, the step that walks or places everyone (`_step`), the buildings on the book. The
## murder's check and the story's beats (No Law's murder, the morning, the carry, the sheriff's
## scene, the funeral, the dead in the street) and the lines (talk, chat, barks, the room's lines,
## the news) are here too: both run off the clock.

## The town's people it works for: the node others call, which holds the state.
var vf: ValleyFolk


func _init(folk: ValleyFolk) -> void:
	vf = folk


# --- Seen from where you stand (nothing appears or vanishes in view) ---------------------------

## Could you see this point now: in the camera's view, nearer than the book's `seen_m`, nothing of
## the world between? No camera (a lab): never.
func seen(at: Vector3) -> bool:
	var cam := vf.get_viewport().get_camera_3d() if vf.is_inside_tree() else null
	if cam == null:
		return false
	var eye := cam.global_position
	var d := eye.distance_to(at)
	if d > float((vf.data.get("book", {}) as Dictionary).get("seen_m", 120.0)):
		return false
	if d < 1.0:
		return true
	if not cam.is_position_in_frustum(at):
		return false
	var q := PhysicsRayQueryParameters3D.create(eye, at, Layers.WORLD)
	var pl := vf.get_tree().get_first_node_in_group(&"player") as CollisionObject3D
	if pl:
		q.exclude = [pl.get_rid()]
	return vf.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## A man (his feet, his head) or a door (where he'd stand in it) seen.
func seen_man_at(at: Vector3) -> bool:
	return seen(at + Vector3.UP * 0.4) or seen(at + Vector3.UP * 1.6)


## Every body put in the world or taken out of it by the day: [hour, id, "in"|"out", seen, cut]
## (cut: the clock jumped, a load or a sleep: not watched). The nothing-in-view check reads it.
func _log_view(id: StringName, what: String, at: Vector3, cut: bool) -> void:
	vf.view_log.append([snappedf(hour(), 0.01), String(id), what, seen_man_at(at), cut])
	if vf.view_log.size() > 400:
		vf.view_log.pop_front()


# --- The day ----------------------------------------------------------------------------------

## In [from, to) on the clock (past midnight when to < from).
static func in_hours(h: float, hours: Array) -> bool:
	var a := float(hours[0])
	var b := float(hours[1])
	return (h >= a and h < b) if a <= b else (h >= a or h < b)


## Hours since `a` on a 24-hour clock (0 to 24).
static func since(h: float, a: float) -> float:
	return fposmod(h - a, 24.0)


func hour() -> float:
	if vf._clock == null or not is_instance_valid(vf._clock):
		vf._clock = vf.get_parent().find_child("DayCycle", false, false) as DayCycle if vf.get_parent() else null
	return vf._clock.time_of_day if vf._clock else 12.0


## The town's day: the clock's, but a night past midnight (before the calendar's `starts_h`) still
## the day before's.
func town_day() -> int:
	hour()
	var d := vf._clock.day if vf._clock else 1
	return d - 1 if hour() < float((vf.data.get("calendar", {}) as Dictionary).get("starts_h", 5.0)) else d


## The kind of day the town has (`calendar.kinds`, the first that holds; else ordinary): a kind by
## its `date` (the story's calendar's, "1882-07-13"), its `weekday` (Calendar's: 0 Sunday .. 6
## Saturday; day 1 is Saturday 24 June 1882, #1832), `every` days from `first`, and an `if`.
func day_kind(d: int) -> StringName:
	if d < 1:
		return &"ordinary"  # before the game's first day (its first night set back past midnight)
	for k: Dictionary in (vf.data.get("calendar", {}) as Dictionary).get("kinds", []):
		if k.has("date") and Calendar.iso(d) != String(k.date):
			continue
		if k.has("weekday") and Calendar.weekday(d) != int(k.weekday):
			continue
		if k.has("every") and posmod(d - int(k.get("first", 0)), int(k.every)) != 0:
			continue
		if k.has("if") and not story_holds(k.get("if")):
			continue
		return StringName(String(k.id))
	return &"ordinary"


## His blocks on a kind of day (every kind's, if his day is one list), in order of their hours.
## A kind he has no list for runs the kind it's also (`ALSO`: Payday Night is a payday, the
## Fourth's people keep an ordinary day where they've no holiday of their own), then ordinary.
static func blocks_of(p: Dictionary, kind: StringName) -> Array:
	var d: Variant = p.get("day", [])
	if d is Dictionary:
		var k := String(kind)
		while not (d as Dictionary).has(k) and ALSO.has(k):
			k = String(ALSO[k])
		d = (d as Dictionary).get(k, (d as Dictionary).get("ordinary", []))
	return d


## A day kind's fall-back (#1832): Payday Night is a payday (the miner's paid day, a payday's lines),
## the Fourth an ordinary day for a man with no holiday of his own.
const ALSO := {"payday_night": "payday", "fourth": "ordinary"}


## Whether a day of kind `kind` counts as `want` too (a line's `day`: Payday Night is a payday).
static func kind_is(kind: String, want: String) -> bool:
	var k := kind
	for _i in 4:
		if k == want:
			return true
		if not ALSO.has(k):
			return false
		k = String(ALSO[k])
	return false


## The block he's in at `h` (the town's kind of day now, unless `kind`): the last to start at or
## before it, else (before the first) the day's last, run round. With `key`: what makes it this one.
## A block with an `if` (StoryState facts, as the calendar's) counts only while the story holds it,
## else the block before it runs on (#1427: the regulars sit at the cards only once No Law's night
## is over, its chairs Earl's and the stranger's till then).
func block_now(p: Dictionary, h: float, kind := &"") -> Dictionary:
	var b := own_block(p, h, kind)
	if TryWeather.current == null or absf(h - hour()) > 0.01:
		return b
	return TryWeather.current.town.shelter(p, b)  # (`try weather`: out in the rain or the dust, he goes in)


## The block his own day has him in then (`block_now` less the weather).
func own_block(p: Dictionary, h: float, kind := &"") -> Dictionary:
	var bl := blocks_of(p, kind if kind != &"" else day_kind(town_day()))
	if bl.is_empty():
		return {}
	if bl.any(func(b: Dictionary) -> bool: return b.has("if")):
		bl = bl.filter(func(b: Dictionary) -> bool: return not b.has("if") or story_holds(b.get("if")))
		if bl.is_empty():
			return {}
	var best: Dictionary = bl[bl.size() - 1]
	for b: Dictionary in bl:
		if float(b.from) <= h:
			best = b
	if best.has("round"):
		return _leg_block(p, best)
	return best


static func block_key(b: Dictionary) -> String:
	return "%s|%s|%s|%s" % [String(b.get("in", "")), str(b.get("at", "")), String(b.get("do", "")), str(b.get("leg", ""))]


## Someone other than `id` at spot `name`, or on his way to it.
func _spot_taken(name: String, id: StringName) -> bool:
	for o: StringName in vf.people:
		if o == id or not vf.state.get(o) in [&"coming", &"in"]:
			continue
		var op := vf.roster._person(o)
		if op.has("act") or not op.has("day"):
			continue
		var ob := block_now(op, hour())
		if str(ob.get("at", "")) == name:
			return true
	return false


func _leg_block(p: Dictionary, b: Dictionary) -> Dictionary:
	var id := StringName(p.id)
	var legs: Array = b.round
	var base := float(b.from)
	var lg: Dictionary = vf._legs.get(id, {})
	if lg.is_empty() or float(lg.base) != base:
		# Where in the round he is when the block begins: by his seed and the run's, so men sent
		# the same round are spread along it.
		lg = {"base": base, "i": TownScript.seed_of(String(id), "leg:%s:%d" % [base, vf.run_seed]) % legs.size(),
				"until": -1.0, "since": vf._ran, "n": 0}
		vf._legs[id] = lg  # (kept before the look below: another man's block, worked out there, sees this one)
		# One man to a spot (#1194: two started on one): the first leg from his seed's on whose spot
		# nobody else is or is going.
		for k in legs.size():
			var j := (int(lg.i) + k) % legs.size()
			var l: Dictionary = legs[j]
			if not l.has("at") or not _spot_taken(str(l.at), id):
				lg.i = j
				break
	var leg: Dictionary = legs[int(lg.i) % legs.size()]
	var out := {"from": b.from, "do": leg.get("do", b.get("do", "stand")), "leg": int(lg.i)}
	if leg.has("in"):
		out["in"] = leg.in
	else:
		out["at"] = leg.at
	return out


## On a round: there (at his spot, or in at the leg's door) for its stay, then on to the next leg.
## True when he's moved on (his block's key is new).
func _leg_step(id: StringName, p: Dictionary, b: Dictionary) -> bool:
	if not b.has("leg") or not vf._legs.has(id):
		return false
	var lg: Dictionary = vf._legs[id]
	var st: StringName = vf.state.get(id, &"out")
	var there: bool = (b.has("at") and st == &"in") or (b.has("in") and st == &"out"
			and String(vf.book.row(id).get("in", "")) == String(b.in))
	if not there:
		if vf._ran - float(lg.since) < ValleyFolk.LEG_GIVE_UP_S:
			return false
	elif float(lg.until) < 0.0:
		var bl := blocks_of(p, day_kind(town_day()))
		var round: Array = []
		for x: Dictionary in bl:
			if float(x.from) == float(lg.base) and x.has("round"):
				round = x.round
		var leg: Dictionary = round[int(lg.i) % maxi(round.size(), 1)] if not round.is_empty() else {}
		var stay: Array = leg.get("stay", [60.0, 150.0])
		var t := float(TownScript.seed_of(String(id), "stay:%d:%d:%d" % [int(lg.i), int(lg.n), vf.run_seed]) % 1000) / 1000.0
		lg.until = vf._ran + lerpf(float(stay[0]), float(stay[1]), t)
		return false
	elif vf._ran < float(lg.until) and not _talking_alone(id):
		return false
	elif vf.overheard and vf.overheard.busy(id) and vf._ran < float(lg.until) + ValleyFolk.EXCHANGE_HOLD_S:
		return false  # mid-exchange (#1325): he has it out before his round walks him off mid-line
	var round: Array = []
	for x: Dictionary in blocks_of(p, day_kind(town_day())):
		if float(x.from) == float(lg.base) and x.has("round"):
			round = x.round
	var n := maxi(round.size(), 1)
	# The next leg whose spot nobody else holds (one man to a spot); none free: he stays a while yet.
	var next := -1
	for k in range(1, n + 1):
		var j := (int(lg.i) + k) % n
		var leg: Dictionary = round[j] if not round.is_empty() else {}
		if not leg.has("at") or not _spot_taken(String(leg.at), id):
			next = j
			break
	if next < 0 or next == int(lg.i) and n > 1:
		lg.until = vf._ran + 20.0
		return false
	lg.i = next
	lg.n = int(lg.n) + 1
	lg.until = -1.0
	lg.since = vf._ran
	return true


## Sent somewhere to talk and nobody to talk with there for `chat.alone_s` (#1230: the other gone
## in, #1213's gate: "stood there talking to nobody"): his round moves him on.
func _talking_alone(id: StringName) -> bool:
	var man := vf.roster.folk_man(id)
	var c := SpotChore._chore_of(man) if man != null else null
	return c != null and c.kind == &"talk" and c.alone_s > float((vf.data.get("chat", {}) as Dictionary).get("alone_s", 20.0))


func _heard_shot(at: Vector3, _dir: Vector3, _who: Node) -> void:
	vf.overheard.stop_near(at, float(vf.overheard.d.shot_m), "shot", vf._ran)


func _heard_shout(who: Node, _kind: StringName) -> void:
	if who is Node3D and who.is_in_group(&"player"):
		vf.overheard.stop_near((who as Node3D).global_position, float(vf.overheard.d.shout_m), "shout", vf._ran)


func _heard_spoke(who: Node, _text: String) -> void:
	vf.overheard.spoke(who, vf._ran)


## Said on the physics frame (ValleyFolk's drain), through Speech: `opts` its (the tier, the line's key).
func say_soon(man: HumanBody, text: String, opts: Dictionary = {}) -> void:
	var o := opts.duplicate()
	if not o.has("born"):
		o["born"] = Speech.now()
	vf._to_say.append([man, text, o])


func _step(delta: float) -> void:
	vf._ran += delta
	if vf.fetch:
		vf.fetch.step(delta)
	if vf.news:
		vf.news.step(delta)
	_regard_step(delta)
	vf.indoors._answer_step(delta)
	_later_step()
	if vf.overheard:
		vf.overheard.step(vf._ran)
	for id: StringName in vf._going_for.keys():
		vf._going_for[id] += delta
		var man: HumanBody = vf.people.get(id)
		if man == null or not is_instance_valid(man):
			vf.roster._gone(id)
			continue
		var out := vf.roster.way_out(vf.roster._person(id))
		var there := Vector2(man.global_position.x - out.x, man.global_position.z - out.z).length() < ValleyFolk.GONE_AT
		# In at his door (or, stuck on the way, off where he stands) once you can't see him go.
		if (there or vf._going_for[id] > ValleyFolk.GONE_ANYWAY) and not seen_man_at(man.global_position):
			vf.roster._gone(id)
		elif there or float(vf._at_door.get(id, 0.0)) < 0.0:
			_door_step(id, man, out, delta)
		else:
			vf._at_door.erase(id)
	vf._look -= delta
	if vf._look > 0.0 or vf._waiting.is_empty() and vf.people.is_empty() and not _ready_once():
		return
	vf._look = ValleyFolk.LOOK_EVERY
	var h := hour()
	var walk_h := float(vf.data.get("walk_in_h", 0.5))
	# The clock set on further than a walk's window (a load, a sleep, the bridge's `time`), or back:
	# a cut, everyone where his day says, but a man whose block began within the window, who walks
	# (as the clock running into it while you watched).
	var jumped := is_nan(vf._last_hour) or since(h, vf._last_hour) > walk_h
	_news_turn()
	if vf.book:
		vf.book.dark = vf.dark_hours()  # (the windows' lamps by today's real sunset and sunrise, #1832)
	var kind := day_kind(town_day())
	# One truth (#1095): the story has Earl at the undertaker's (a mission started past No Law's night
	# sets it), so his day never brings him back to the cards.
	if not vf.gone_for_good.has(&"earl") and StoryState.get_fact("nolaw.earl", "") == "undertaker" and not vf.roster._person(&"earl").is_empty():
		to_undertaker(&"earl")
	for p: Dictionary in vf.data.people:
		var id := StringName(p.id)
		if p.has("act") or vf.gone_for_good.has(id) or not p.has("day"):
			continue
		var b := block_now(p, h, kind)
		if b.is_empty():
			continue
		if _leg_step(id, p, b):
			b = block_now(p, h, kind)  # on to his round's next leg
		var here: HumanBody = vf.people.get(id)
		if here != null and is_instance_valid(here) and not here.physiology.alive and vf.state.get(id) in [&"coming", &"in", &"going", &"called"]:
			vf.state[id] = &"dead"
			vf._going_for.erase(id)
			vf._going_to.erase(id)
			vf.book.take(id)
		if vf.state.get(id) == &"dead":
			continue
		if vf.state.get(id) == &"act":
			vf.book.take(id)  # an act has him (the funeral's mourners): his day waits till it gives him back
			continue
		if vf.state.get(id) == &"called":
			continue  # called out (the doctor to a man down, FetchHelp): his day waits till he's done
		if not b.has("in") and vf.state.get(id, &"out") == &"out" and vf.kept.has(id) and not vf.indoors._can_come_out(id):
			continue  # laid up indoors (or dead in there): his day waits till he can stand
		var key := block_key(b)
		if vf.kept_out.has(id):
			if vf.kept_out[id] == key:
				continue
			vf.kept_out.erase(id)
		var changed: bool = vf._key.get(id, "") != key
		var first := not vf._key.has(id)
		vf._key[id] = key
		# He walks on to a new block if the clock ran into it, or jumped to just past its start while
		# he was settled (not already on his way somewhere).
		var walk_now: bool = changed and (not jumped or (since(h, float(b.from)) <= walk_h
				and not vf.state.get(id) in [&"coming", &"going"]))
		if first or (jumped and not walk_now):
			vf._due.erase(id)
			_place(p, b)
		elif walk_now or vf._due.has(id):
			if _move(p, b):
				vf._due.erase(id)
			else:
				vf._due[id] = true  # his door's in your view: he waits behind it
		elif b.has("in") and vf.state.get(id) == &"out":
			# On the book: his doing by the hour (asleep, at supper), or his row again once an act's
			# given him back.
			vf.book.put(id, StringName(String(b.in)), StringName(String(b.get("do", "home"))))
		if vf.state.get(id) == &"coming":
			var man: HumanBody = vf.people.get(id)
			if man != null and is_instance_valid(man) and man.global_position.distance_to(vf.roster.post_of(p)[0]) < 1.0:
				vf.state[id] = &"in"
		_stuck_step(id, p)
	vf._last_hour = h
	if vf.lights:
		var also: Array[StringName] = []
		if vf.room and vf.room.lit():
			also.append(StringName(String(vf.room.d.get("lights", "saloon"))))
		if vf.badge:
			also.append_array(vf.badge.job.lamps())  # (a lamp left burning, the round's to find: #2259)
		vf.lights.show_book(vf.book, h, also)
	# A save coming in (#2001): the story's back but the clock is still the fresh valley's noon and the
	# town not yet the save's. No scene starts on it (the sheriff's ran at "12:00" with a cast the load
	# then freed); they're asked on the first look after, on the save's own clock.
	if not SaveGame.load_waits():
		_maybe_bit(h)
		_maybe_murder(h)
		_carry_step()
		_morning_step(h)
		_funeral_step(h)
		_dead_step(h)
	_talk_step()
	_chat_step()


## Going in at his door with you watching (DOOR_SEEN_S): a while for you to look away, then in through
## the doorway (away from Main Street, into the building) and gone, seen or not, as a man going in is.
func _door_step(id: StringName, man: HumanBody, door_at: Vector3, delta: float) -> void:
	var w := float(vf._at_door.get(id, 0.0))
	if w >= 0.0:
		w += delta
		vf._at_door[id] = w
		if w < ValleyFolk.DOOR_SEEN_S:
			return
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		# Main Street's lots face the street (z 0): in is on away from it. A door elsewhere: where he is.
		var inward := Vector3(0.0, 0.0, signf(door_at.z)) if absf(door_at.z) > 4.0 and absf(door_at.z) < 20.0 else Vector3.ZERO
		if brain != null and inward != Vector3.ZERO:
			brain.go_to(door_at + inward * ValleyFolk.DOOR_IN)
		vf._at_door[id] = -0.001
		return
	w -= delta
	vf._at_door[id] = w
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	if -w > ValleyFolk.DOOR_GO or brain == null or man.global_position.distance_to(brain.post) < 0.4:
		vf.roster._gone(id)


## A walking man who's not got on (WALK_STUCK_S): unseen, where he was going at once (coming: at his
## spot; going: in); seen, a fresh route there. A man at his door going in is _door_step's.
func _stuck_step(id: StringName, p: Dictionary) -> void:
	var st: StringName = vf.state.get(id, &"out")
	var man: HumanBody = vf.people.get(id)
	if st == &"in":
		vf._walk_from.erase(id)  # (a walk's wait from his last walk is not this one's)
		_away_step(id, man, p)
		return
	vf._away_from.erase(id)
	if not st in [&"coming", &"going"] or man == null or not is_instance_valid(man) or man.dragged_by != null \
			or man.limp or not man.physiology.alive:
		vf._walk_from.erase(id)
		return
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	if brain == null or brain.held or brain.mood != CivilianBrain.Mood.CALM and brain.mood != CivilianBrain.Mood.SHAKEN \
			or (brain.reaction != null and brain.reaction.stage != Reaction.Stage.NONE) or vf._at_door.has(id) \
			or (st == &"coming" and brain.chore != null and brain.chore.call(&"busy")):  # (there: at his chore)
		vf._walk_from.erase(id)
		return
	var w: Array = vf._walk_from.get(id, [])
	if w.is_empty() or man.global_position.distance_to(w[0]) > 1.0:
		vf._walk_from[id] = [man.global_position, vf._ran]
		return
	if vf._ran - float(w[1]) < ValleyFolk.WALK_STUCK_S:
		return
	vf._walk_from.erase(id)
	if not seen_man_at(man.global_position):
		if st == &"going":
			vf.roster._gone(id)
		else:
			vf.roster._gone(id, true)
			if not p.has("act"):
				vf.roster._bring(p, false)
		return
	brain.reroute()


## A man "in" (at his spot by the book) left far off it once a fright's over (#1213, gate 4 run 4: after
## the shot the liveryman stood 25-28 m from his post for 2.5 min, the storekeeper and the loudmouth 50-80
## m east): his Reaction ended and calm or shaken, not nearer his post by a metre in `WALK_STUCK_S`, he's
## put back unseen, or seen, sent again by a fresh route. (Within `AWAY_M` his chores' own reach.)
func _away_step(id: StringName, man: HumanBody, p: Dictionary) -> void:
	if man == null or not is_instance_valid(man) or man.dragged_by != null or man.limp or not man.physiology.alive:
		vf._away_from.erase(id)
		return
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	if brain == null or brain.held or brain.post == Vector3.INF or vf.answering.has(id) \
			or (brain.chore != null and brain.chore.call(&"busy")) \
			or not brain.mood in [CivilianBrain.Mood.CALM, CivilianBrain.Mood.SHAKEN] \
			or (brain.reaction != null and brain.reaction.stage != Reaction.Stage.NONE):
		vf._away_from.erase(id)
		return
	var d := Vector2(man.global_position.x - brain.post.x, man.global_position.z - brain.post.z).length()
	if d < ValleyFolk.AWAY_M:
		vf._away_from.erase(id)
		return
	var w: Array = vf._away_from.get(id, [])
	if w.is_empty() or d < float(w[0]) - 1.0:
		vf._away_from[id] = [d, vf._ran]
		return
	if vf._ran - float(w[1]) < ValleyFolk.WALK_STUCK_S:
		return
	vf._away_from.erase(id)
	vf.away_fixed.append([Engine.get_physics_frames(), id, snappedf(d, 0.1)])
	if not seen_man_at(man.global_position) and not seen_man_at(brain.post) and not p.has("act"):
		vf.roster._gone(id, true)  # (as a day's walk stuck unseen: brought again, at his spot)
		vf.roster._bring(p, false)
		return
	brain.reroute()
	brain.returning = true


## Harlan as he passes (townsfolk step 9): what each shows him by his regard; the groups he's left.
func _regard_step(delta: float) -> void:
	var p := vf.get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null:
		return
	if vf.regard:
		vf.regard.step(delta, p)
	if vf.barks:
		vf.barks.clear_far(p.global_position, vf._ran)


## Where his block puts him, at once (the clock jumped: nobody's watching it happen).
func _place(p: Dictionary, b: Dictionary) -> void:
	var id := StringName(p.id)
	var st: StringName = vf.state.get(id, &"out")
	var held: HumanBody = vf.people.get(id)
	if held != null and is_instance_valid(held) and held.dragged_by != null:
		return  # carried or dragged (#1081): he stays with whoever has him
	if b.has("in"):
		var place := StringName(String(b.in))
		if st in [&"coming", &"in", &"going"]:
			vf._going_to[id] = [place, StringName(String(b.get("do", "home")))]
			vf.roster._gone(id, true)
		else:
			vf.book.put(id, place, StringName(String(b.get("do", "home"))))
		return
	if st == &"going":
		vf.roster._gone(id, true)  # (back in his block's spot: brought again)
		st = &"out"
	if st == &"out":
		vf.roster._bring(p, false)
	elif st in [&"coming", &"in"]:
		var man: HumanBody = vf.people.get(id)
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain if man else null
		var pf := vf.roster.post_of(p)
		if brain != null and (brain.post.distance_to(pf[0]) > 0.3 or st == &"coming"):
			vf.roster._gone(id, true)  # another spot, or still on his way to it: there at once (the clock's cut)
			vf.roster._bring(p, false)
		elif brain != null:
			vf.roster._new_doing(man, brain, p, b)


## On to his block by walking (the clock ran into it while you watched): out of a door, to a spot or
## in at another door. False while the door he'd come out of is in your view (he waits).
func _move(p: Dictionary, b: Dictionary) -> bool:
	var id := StringName(p.id)
	var st: StringName = vf.state.get(id, &"out")
	if b.has("in"):
		var place := StringName(String(b.in))
		var doing := StringName(String(b.get("do", "home")))
		if st in [&"coming", &"in", &"going"]:
			vf._going_to[id] = [place, doing]
			if st == &"going":
				vf._at_door.erase(id)
				var brain := (vf.people[id] as HumanBody).get_node_or_null(^"Brain") as CivilianBrain
				if brain:
					brain.go_to(vf.roster.door(place, p))
			else:
				vf.roster._send_off(id, true)
			return true
		var at := vf.roster._book_place(p)
		if at == place:
			vf.book.put(id, place, doing)
			return true
		# From one door to another across the street: out of this one when it's not seen.
		if seen_man_at(vf.roster.door(at, p)):
			return false
		vf.roster._bring(p, true, at)
		vf._going_to[id] = [place, doing]
		vf.roster._send_off(id, true)
		return true
	var pf := vf.roster.post_of(p)
	if st in [&"coming", &"in", &"going"]:
		var man: HumanBody = vf.people[id]
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		vf._going_to.erase(id)
		vf._going_for.erase(id)
		vf._at_door.erase(id)
		if brain and brain.post.distance_to(pf[0]) > 0.3:
			vf.roster._stand_up(brain)
			brain.go_to(pf[0], pf[1])
			brain.chores = vf.roster._chores_for(man, p, vf.roster.spot_of(p), StringName(String(b.get("do", "stand"))))
			brain.chore = null  # (else the old one, still set, joins the new list)
			vf.state[id] = &"coming"
		else:
			if st == &"going":
				vf.state[id] = &"coming"
			if brain:
				vf.roster._new_doing(man, brain, p, b)
		return true
	var from := vf.roster._book_place(p)
	if seen_man_at(vf.roster.door(from, p)):
		return false
	vf.roster._bring(p, true, from)
	return true


## Every place anyone's day takes him in at (homes too).
func buildings() -> Array:
	var out := []
	for p: Dictionary in vf.data.people:
		if not p.has("day"):
			continue
		var all: Array = [FolkRoster.home_of(p)]
		var d: Variant = p.day
		for bl: Array in ((d as Dictionary).values() if d is Dictionary else [d]):
			for b: Dictionary in bl:
				for leg: Dictionary in (b.get("round", [b]) as Array):  # (an errand round's doors too)
					if leg.has("in"):
						all.append(StringName(String(leg.in)))
		for x: StringName in all:
			if not out.has(x):
				out.append(x)
	return out


func _ready_once() -> bool:
	return vf.build_ms.has("men")


## Is it time for No Law's murder? The first night (StoryState has no nolaw.murder), Earl sat at the
## table, the Loudmouth's bit not on (#810 step 2), and either you sat at the table with a hand dealt you
## (`you_at_hand`; from `earliest`, once the bit's over, cut or missed: Sean, 2026-11-13, "it waits until
## the player is seated") or, never sat, the clock at its fallback `hour` (to its `until`).
func _maybe_murder(h: float) -> void:
	if not ValleyFolk.murder_auto or vf._murder_data.is_empty() or StoryState.has_fact("nolaw.murder"):
		return
	if vf.murder != null and is_instance_valid(vf.murder):
		if not vf.murder.done:
			return
		# Over before Cody came in (it wrote nothing): freed, and tried again a minute on (#864).
		vf.murder.reset()
		vf.murder = null
		vf._murder_again = Engine.get_physics_frames() + 60 * Engine.physics_ticks_per_second
	if Engine.get_physics_frames() < vf._murder_again:
		return
	if bit_on():
		return  # the Loudmouth's still at it: it waits for him
	var d := vf._murder_data
	var until := float(d.get("until", 2.0))
	var at_hour := in_hours(h, [float(d.get("hour", 22.0)), until])
	# (one hand played with you first: the playtest sat down and Cody came 46 s on, before a hand was played)
	var seated := you_at_hand() and vf._your_hands >= int(d.get("after_hands", 1)) and bit_over() \
			and in_hours(h, [float(d.get("earliest", 20.0)), until])
	if not at_hour and not seated:
		return
	var earl := vf.roster.folk_man(StringName(d.get("cheater", "earl")))
	var chair := vf.props.get("chair_" + String(d.get("chair", "w"))) as KitProp
	if earl == null or chair == null or chair.seated != earl or vf.state.get(StringName(d.get("cheater", "earl"))) != &"in":
		return
	start_murder({"why": "seated" if seated else "hour"})


## The first night's scene for the debug keys (#1985: Ctrl+T's x30 ran past dusk and the scene played
## with Harlan in the street): from `earliest` to `until`, while it's still to come or on.
func story_window() -> Dictionary:
	if not ValleyFolk.murder_auto or vf._murder_data.is_empty() or StoryState.has_fact("nolaw.murder"):
		return {}
	var d := vf._murder_data
	return {"from": float(d.get("earliest", 20.0)), "to": float(d.get("until", 2.0)),
			"why": String(d.get("clock_stop", "the card game's on at the New Occidental"))}


## You sat at the card table with a hand dealt you, under way (cards in your hand, before the next deal).
func you_at_hand() -> bool:
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null
	if p == null or p.seat == null or not p.seat.seated() or vf.cards == null:
		return false
	if not vf.cards.chairs.has(p.seat.chair):
		return false
	return vf.cards.state in [&"deal", &"bet", &"draw", &"showdown"] \
			and vf.cards.seats.any(func(x: Dictionary) -> bool: return String(x.get("id", "")) == CardGame.YOU)


## The Loudmouth's bit going now.
func bit_on() -> bool:
	return vf.bit != null and is_instance_valid(vf.bit) and not vf.bit.done


## The bit's had its night: done, cut or missed (or there's none to wait for).
func bit_over() -> bool:
	return vf._bit_data.is_empty() or String(StoryState.get_fact("nolaw.bit", "")) in ["done", "cut", "missed"]


## The Loudmouth's bit (#810 step 2; config/moments/loudmouth_bit.json): No Law's first night, before
## the murder, from its `hour` once you're in saloon B's bar room and he's in at the bar; its hours past
## with you never in, it's `missed` (the murder needn't wait for it). Never with `murder_auto` off.
func _maybe_bit(h: float) -> void:
	var d := vf._bit_data
	if String(StoryState.get_fact("nolaw.bit", "")) == "on" and not bit_on():
		# On with no bit going (the valley built again mid-bit): it's had its night, and he goes back.
		StoryState.set_fact("nolaw.bit", "missed", town_day(), h)
	if d.is_empty() or not ValleyFolk.murder_auto or vf.room == null or StoryState.has_fact("nolaw.murder") \
			or StoryState.has_fact("nolaw.bit") or bit_on():
		return
	if vf.murder != null and is_instance_valid(vf.murder) and not vf.murder.done:
		return
	var until := float(d.get("until", 21.25))
	if in_hours(h, [until, 5.0]):
		StoryState.set_fact("nolaw.bit", "missed", town_day(), h)
		return
	if not in_hours(h, [float(d.get("hour", 20.5)), until]) or not vf.room.you_in:
		return
	var id := StringName(String(d.get("teller", "loudmouth")))
	var man := vf.roster.folk_man(id)
	if man == null or vf.state.get(id) != &"in" or not vf.room.ins.has(id) or not vf.room.can_do(id):
		return
	start_bit()


## The Loudmouth's bit now (the clock, or the bridge's `moment loudmouth_bit`).
func start_bit(options := {}) -> Moment:
	vf.bit = Moment.start_named(ValleyFolk.BIT, vf.get_parent() as Node3D, null, options)
	return vf.bit


## `-- --mission=no_law` (#1125): the first night set up, the clock at `hour` (before the murder's),
## you in saloon B's bar room by the bar (the set's `you_at`, #1230) facing the card table: off the
## act's ways (on them, the stranger's way in, the scene's hold broke on its first frame). The murder
## then comes by the clock or your hands at the table, as on any first night.
func set_up_no_law(hour: float) -> void:
	if vf._clock == null and vf.get_parent():
		vf._clock = vf.get_parent().find_child("DayCycle", false, false) as DayCycle
	if vf._clock:
		vf._clock.set_time(hour)
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player
	var table := vf.props.get("table") as Node3D
	var you := room_place()
	if p == null or table == null or you == &"":
		return
	var at := vf.places.at(you)
	at.y = vf.roster.floor_under(at.x, at.z, at.y) + 0.1
	p.global_position = at
	p.velocity = Vector3.ZERO
	var to := table.global_position - at
	p.rotation.y = atan2(-to.x, -to.z)


## The saloon room's place you're put or walked to (the set's `you_at`), or &"" if there's none.
func room_place() -> StringName:
	var n := StringName(String((vf.data.get("set", {}) as Dictionary).get("you_at", "")))
	return n if vf.places != null and vf.places.has(n) else &""


## No Law's murder now (the clock, the card game, or the bridge's `moment no_law_murder`).
func start_murder(options := {}) -> Moment:
	vf.murder = Moment.start_named(ValleyFolk.MURDER, vf.get_parent() as Node3D, null, options)
	return vf.murder


# --- No Law's morning after (#796) --------------------------------------------------------------

## The murder done and the clock round to the day: the morning; Earl to the undertaker's once
## you're off him; the dying sheriff's scene from its hour.
func _morning_step(h: float) -> void:
	var md: Dictionary = vf.data.get("morning", {})
	if md.is_empty() or not ValleyFolk.murder_auto:
		return
	if not StoryState.has_fact("nolaw.morning"):
		if StoryState.get_fact("nolaw.murder") != "done" or not in_hours(h, md.get("hours", [5.0, 19.5])):
			return
		_story("nolaw.morning", true)
	if vf.state.get(&"earl") == &"dead" and not vf.gone_for_good.has(&"earl"):
		var earl := vf.roster.folk_man(&"earl")
		# Laid out in the doctor's front room (#1057) he goes to the undertaker's overnight too (#1526: he
		# lay by the door on day 2 when the facts had him at the undertaker's): the doctor's word about
		# him is said at his door (SheriffDies.door_lines). Not off your shoulder (PlayerCarry, #1081):
		# carried or dragged, he's with whoever has him, seen or not.
		var kept: bool = earl != null and earl.dragged_by != null
		if not kept and (earl == null or not _you_see(_body_at(earl), float(md.get("unseen_m", 30.0)))):
			to_undertaker(&"earl")
	if (vf.sheriff_scene == null or not is_instance_valid(vf.sheriff_scene)) and not StoryState.has_fact("nolaw.sheriff") \
			and in_hours(h, [float(md.get("sheriff_from", 7.5)), float((md.get("hours", [5.0, 19.5]) as Array)[1])]):
		start_sheriff_dies()


## Earl's body (any of the dead) taken from where he lies to the undertaker's: out of the world
## for good, and a recorded death (StoryState death.<id>; nolaw.earl = undertaker).
func to_undertaker(id: StringName) -> void:
	vf.gone_for_good[id] = true
	var lay: Dictionary = vf.laid.get(id, {})
	vf.laid.erase(id)
	if lay.get("sheet") != null and is_instance_valid(lay.sheet):
		(lay.sheet as Node).queue_free()
	var man := vf.roster.folk_man(id)
	vf.people.erase(id)
	vf.state[id] = &"buried"
	# (#1984: one who goes through the body's stages is kept at the shop, laid out, not freed)
	if man != null and not (vf.stages != null and vf.stages.take(id, man)):
		man.queue_free()
	elif man == null and vf.stages != null:
		vf.stages.take(id, null)
	if id == &"earl":
		_story("nolaw.earl", "undertaker")
		var md: Dictionary = vf.data.get("morning", {})
		_story("death.earl", earl_death_text(md, String(lay.get("place", "")), String(StoryState.get_fact("nolaw.earl_died", ""))))


## Earl's record by where he really died (#1944: dead in Doc's front room, the morning said "on the way"):
## `earl_death_<where>` (nolaw.earl_died: yard, street, door (#1970: "on the doctor's step"), front_room) if there's one, else
## died on the way (the street, the door) or laid out at the doctor's, the doctor's ("Dead on the way"), else the plain one.
static func earl_death_text(md: Dictionary, laid_place: String, died: String) -> String:
	if died != "" and md.has("earl_death_" + died):
		return String(md["earl_death_" + died])
	if died in ["street", "door"] or (laid_place == "doctor" and died == ""):
		return String(md.get("earl_death_doctor", md.get("earl_death", "Earl, shot.")))
	return String(md.get("earl_death", "Earl, shot."))


# --- What comes due while you ride (RideThere, #1120) ---------------------------------------------

## The story's beats by the clock whose hour comes in the `hours` after `h` on `day`: [{what, hour,
## ride, say}]. Each goes on by its own clock (`ride` "on": polled here, it begins once you're back
## in the world, at once if its hour's come), so riding never skips one; `say` is what you're told on
## arrival (only what Harlan would know: the funeral's hour is the town's news, the murder isn't).
func beats_due(day: int, h: float, hours: float) -> Array:
	var out: Array = []
	if not ValleyFolk.murder_auto:
		return out
	if not vf._murder_data.is_empty() and not StoryState.has_fact("nolaw.murder") and _within(h, hours, float(vf._murder_data.get("hour", 22.0))):
		out.append({"what": "nolaw.murder", "hour": float(vf._murder_data.get("hour", 22.0)), "ride": "on", "say": ""})
	var md: Dictionary = vf.data.get("morning", {})
	if StoryState.get_fact("nolaw.murder") == "done" and not StoryState.has_fact("nolaw.sheriff") \
			and (vf.sheriff_scene == null or not is_instance_valid(vf.sheriff_scene)) and _within(h, hours, float(md.get("sheriff_from", 7.5))):
		out.append({"what": "nolaw.sheriff_dies", "hour": float(md.get("sheriff_from", 7.5)), "ride": "on", "say": ""})
	var fd := vf._funeral_data
	if not fd.is_empty() and StoryState.get_fact("nolaw.sheriff") == "dead" and not StoryState.has_fact("nolaw.funeral") \
			and (vf.funeral == null or not is_instance_valid(vf.funeral)):
		var died := int((StoryState.when.get("nolaw.sheriff", [1, 0.0]) as Array)[0])
		var due := died + int(fd.get("days_after", 1))
		var start := float((fd.get("hours", [10.0, 11.5]) as Array)[0])
		var at := float(due) * 24.0 + start
		var now := float(day) * 24.0 + h
		if at > now and at <= now + hours:
			var mins := roundi(start * 60.0)
			out.append({"what": "nolaw.funeral", "hour": start, "ride": "on",
					"say": "The sheriff's funeral began at %02d:%02d, up at the church." % [mins / 60, mins % 60]})
	return out


## The next thing in the `hours` after `h` a man sat letting the time pass gets up for (PlayerSleep's Z, #1879:
## sat down on the funeral's morning, Z ran to half past seven and the sheriff was buried without him):
## {ahead, till}, {} if there's none. `till` names it when Harlan knows it's coming ("" when it comes for him: Doc's runner).
func wait_stop(day: int, h: float, hours: float) -> Dictionary:
	var best := {}
	var md: Dictionary = vf.data.get("morning", {})
	for b: Dictionary in beats_due(day, h, hours):
		var ahead := fposmod(float(b.hour) - h, 24.0)
		var till := ""
		if String(b.what) == "nolaw.funeral":
			ahead = maxf(ahead - float(md.get("funeral_walk_h", 0.75)), 0.0)
			till = "it's time to go up for the burying"
		elif String(b.what) != "nolaw.sheriff_dies":
			continue
		if best.is_empty() or ahead < float(best.ahead):
			best = {"ahead": ahead, "till": till}
	# Doc's man to hear out (No Justice's camp), from the day after the burying.
	var camp := Missions.act(&"no_justice_camp")
	if ValleyFolk.murder_auto and not camp.is_empty() and Missions.ready(camp, day):
		var from := float((camp.get("hours", [10.5, 18.0]) as Array)[0])
		if from >= h and from - h <= hours and (best.is_empty() or from - h < float(best.ahead)):
			best = {"ahead": from - h, "till": "the middle of the morning"}
	return best


## Does the clock's `hour` come in the `hours` after `h` (round midnight too)?
static func _within(h: float, hours: float, hour: float) -> bool:
	var ahead := fposmod(hour - h, 24.0)
	return ahead > 0.0 and ahead <= hours


# --- The funeral (#868) ---------------------------------------------------------------------------

## The sheriff dead: the day after (`days_after`), in its `hours`, the funeral; before then the
## folk know when (nolaw.funeral_due: tomorrow, today); past it unseen, it's missed.
func _funeral_step(h: float) -> void:
	var fd := vf._funeral_data
	if fd.is_empty() or not ValleyFolk.murder_auto or StoryState.has_fact("nolaw.funeral") or StoryState.get_fact("nolaw.sheriff") != "dead":
		return
	var died := int((StoryState.when.get("nolaw.sheriff", [1, 0.0]) as Array)[0])
	var due := died + int(fd.get("days_after", 1))
	var day := vf._clock.day if vf._clock and is_instance_valid(vf._clock) else 1
	var hours: Array = fd.get("hours", [10.0, 11.5])
	if day == due and h < float(hours[1]):
		_funeral_cue(h)
		_dig_step(fd)
	if vf.funeral != null and is_instance_valid(vf.funeral):
		return
	# The mourners set out `gather_h` before the service (#1526: they walk up, they don't pop in at 10:00).
	var from := float(hours[0]) - float(fd.get("gather_h", 0.0))
	if day < due or (day == due and h < from):
		var when := "today" if day == due else ("tomorrow" if day == due - 1 else "later")
		if StoryState.get_fact("nolaw.funeral_due") != when:
			_story("nolaw.funeral_due", when)
	elif day == due and in_hours(h, [from, float(hours[1])]):
		if StoryState.get_fact("nolaw.funeral_due") != "today":
			_story("nolaw.funeral_due", "today")
		start_funeral({"wait_hour": h < float(hours[0])})
	else:
		start_funeral({"over": true})


## His grave's dug on the day before the mourners come (#1879: the hole, the earth and the spade were suddenly there at
## 08:15 in front of a man stood waiting inside the fence): once you're not by it and can't see it. The funeral takes
## it as it begins; you there since midnight, it digs its own then.
func _dig_step(fd: Dictionary) -> void:
	if not vf.grave_dug.is_empty() or (vf.funeral != null and is_instance_valid(vf.funeral)):
		return
	var g: Array = fd.get("grave", [-104.0, -197.0])
	var at := Vector3(float(g[0]), vf.ground(float(g[0]), float(g[1])), float(g[1]))
	if _by_grave(fd) or vf._you_see(at, float(fd.get("seen_m", 90.0))):
		return
	vf.grave_dug = Funeral.dig(vf.get_parent() as Node3D, vf, at)


## You're up at the graveyard (within `stay_m` of his grave).
func _by_grave(fd: Dictionary) -> bool:
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null
	var g: Array = fd.get("grave", [-104.0, -197.0])
	return p != null and Vector2(p.global_position.x - float(g[0]), p.global_position.z - float(g[1])).length() < float(fd.get("stay_m", 40.0))


## The funeral's hour told on its day (#1630; Cues `funeral`: the playtest missed its window, nobody
## said): from `from_h`, once, a runner's call in town or the word come out to you away from it.
func _funeral_cue(h: float) -> void:
	if Cues.told("funeral") or h < float(Cues.data("funeral").get("from_h", 7.5)):
		return
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null
	if p == null or _by_grave(vf._funeral_data):
		return  # (up there already, #1879: "A boy runs down the street calling it" to a man alone on the hill)
	var town := Vector2(p.global_position.x, p.global_position.z).length() < float(Cues.data("funeral").get("town_m", 220.0))
	Cues.tell(p, "funeral", "in_town" if town else "away", vf._clock)


## The funeral now (the clock, or `-- --mission=funeral`; the bridge's `moment funeral` starts its own).
func start_funeral(options := {}) -> Moment:
	vf.funeral = Moment.start_named(&"funeral", vf.get_parent() as Node3D, null, options)
	return vf.funeral


## The dying sheriff's scene now (the clock, or the bridge's `moment sheriff_dies`).
func start_sheriff_dies(options := {}) -> Moment:
	vf.sheriff_scene = Moment.start_named(&"sheriff_dies", vf.get_parent() as Node3D, null, options)
	return vf.sheriff_scene


func _story(key: String, value: Variant) -> void:
	var c := vf._clock if vf._clock and is_instance_valid(vf._clock) else null
	StoryState.set_fact(key, value, c.day if c else 1, hour())


## A dead man's body's middle (his pelvis, limp).
static func _body_at(man: HumanBody) -> Vector3:
	var pelvis := man.parts.get(&"pelvis") as Node3D
	return pelvis.global_position if pelvis else man.global_position


## You're within `m` of `at` with it in front of you.
func _you_see(at: Vector3, m: float) -> bool:
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player
	if p == null:
		return false
	var to := at - p.global_position
	if to.length() > m:
		return false
	var fwd := p.get_forward()
	fwd.y = 0.0
	to.y = 0.0
	return to.length() < 2.0 or fwd.normalized().dot(to.normalized()) > 0.0


# --- The town's news and its dead (#1051) ---------------------------------------------------------

## The town's day turned (the clock ran or jumped past the calendar's `starts_h`): the news goes
## round overnight (TownNews.overnight), before the new day's kind is read.
func _news_turn() -> void:
	if vf.news == null:
		return
	var td := town_day()
	if vf._news_day >= 0 and td != vf._news_day:
		vf.news.overnight()
	vf._news_day = td


## The clock's hours since the game's first midnight.
func _abs_hours() -> float:
	var d := vf._clock.day if vf._clock and is_instance_valid(vf._clock) else 1
	return float(d) * 24.0 + hour()


## A townsman killed in town doesn't lie in the street (#1051): seen down (anyone holds it in the
## news), the undertaker comes for him within `dead.seen_h` of the clock; unseen, by the next
## morning (`dead.morning_h`). The undertaker walks out to him (called out of his day), and the body
## goes to the undertaker's once you can't see it (`unseen_m`, as Earl's): out of the world for good,
## a recorded death (StoryState death.<id>, the town's word on who did it). No Law's Earl keeps his
## own way (`_morning_step`), and an act's men are the act's.
func _dead_step(h: float) -> void:
	var dd: Dictionary = vf.data.get("dead", {})
	for p: Dictionary in vf.data.people + (vf.happen.strangers.rough.to_bury() if vf.happen != null else []):
		var id := StringName(p.id)
		if id == &"earl" or p.has("act") or not p.has("day") or vf.gone_for_good.has(id) or vf.laid.has(id) or vf.state.get(id) != &"dead":
			continue
		var man := vf.roster.folk_man(id)
		if man == null and TownStrangers.is_one(id):
			to_undertaker(id)  # (a save made with him lying there, #2286: he was taken up in the night)
			continue
		if man == null or man.dragged_by != null:
			continue
		if not vf.dead_out.has(id):
			vf.dead_out[id] = {"since": _abs_hours(), "day": town_day(), "seen": false, "undertaker": false, "sent": 0.0}
		var e: Dictionary = vf.dead_out[id]
		e.seen = e.seen or (vf.news != null and vf.news.known_down(id))
		var due := false
		if e.seen:
			due = _abs_hours() - float(e.since) >= float(dd.get("seen_h", 0.75))
		else:
			due = town_day() > int(e.day) and h >= float(dd.get("morning_h", 6.0))
		if not due:
			continue
		var at := _body_at(man)
		var und := StringName(String(dd.get("undertaker", "undertaker")))
		if not e.undertaker:
			e.undertaker = true
			e.sent = vf._ran
			var u := vf.roster.call_out(und) if und != id else null
			var ub := u.get_node_or_null(^"Brain") as CivilianBrain if u else null
			if ub:
				var to := at - u.global_position
				to.y = 0.0
				ub.go_to(at - to.normalized() * 1.2 if to.length() > 0.1 else at, at)
		var uman := vf.roster.folk_man(und)
		var there: bool = uman == null or vf.state.get(und) != &"called" or Vector2(uman.global_position.x - at.x, uman.global_position.z - at.z).length() < 2.5
		if there and uman != null and not e.get("spoke", false):
			e.spoke = true
			_undertaker_says(und, uman, id)
		if not there and vf._ran - float(e.sent) < float(dd.get("walk_at_most_s", 240.0)):
			continue
		if _you_see(at, float(dd.get("unseen_m", 30.0))):
			continue  # he waits by him till you're off it (nothing vanishes in your view)
		if vf.news:
			vf.news.found(und, id, true, at)  # he's seen him now, whoever else has
		var who: StringName = vf.news.said_did_it(id) if vf.news else &""
		to_undertaker(id)
		vf.dead_out.erase(id)
		var nm := String(p.get("name", String(id)))
		_story("death." + String(id), "%s, %s. Taken to the undertaker's." % [nm, ("shot by " + vf.news.name_of(who)) if who != &"" else "killed in the street, nobody saw by whom"])
		vf.roster.call_over(und)


# --- What the day folk say when you pass (`talk`) -------------------------------------------------

## Does the story hold `cond` ({fact: value | [values] | "*"; "!fact": anything = not set})?
static func story_holds(cond: Dictionary) -> bool:
	for k: String in cond:
		if k.begins_with("_"):
			continue
		if k.begins_with("!"):
			if StoryState.has_fact(k.substr(1)):
				return false
			continue
		if not StoryState.has_fact(k):
			return false
		var want: Variant = cond[k]
		var have: Variant = StoryState.get_fact(k)
		if want is String and want == "*":
			continue
		if want is Array:
			if not (want as Array).has(have):
				return false
		elif typeof(want) != typeof(have) or want != have:
			return false
	return true


## The line the set `set_id` has for now ([entry id, text]), the words in turn; [] if none.
func line_for(set_id: String) -> Array:
	var talk: Dictionary = vf.data.get("talk", {})
	for e: Dictionary in (talk.get("sets", {}) as Dictionary).get(set_id, []):
		if not story_holds(e.get("if", {})):
			continue
		var eid := String(e.id)
		var n := int(vf._said_n.get(eid, 0))
		var words: Array = e.get("words", [])
		if words.is_empty() or (e.get("once", false) and n > 0):
			continue
		return [eid, String(words[n % words.size()])]
	return []


## 0..1 by his id, `what` and the run.
func _jit(id: StringName, what: String) -> float:
	return float(TownScript.seed_of(String(id), "%s:%d" % [what, vf.run_seed]) % 1000) / 1000.0


func _talk_step() -> void:
	var talk: Dictionary = vf.data.get("talk", {})
	if talk.is_empty():
		return
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player
	if p == null:
		return
	for pd: Dictionary in vf.data.people:
		var id := StringName(pd.id)
		var rid: int = vf.news.to_say(id) if vf.news != null and not pd.has("act") else 0
		if not pd.has("says") and rid == 0 and (pd.has("act") or not pd.has("day")):
			continue
		if pd.has("jibes"):
			continue  # the drunk's talk at you is his jibes (TownDrunk)
		var man := vf.roster.folk_man(id)
		if man == null or vf.state.get(id) != &"in" or not man.physiology.is_conscious():
			continue
		if vf.overheard and vf.overheard.busy(id):
			continue  # mid-exchange with another man (#1293): he turns to you by its own rule, or not
		if vf.room != null and vf.room.hushed(man.global_position):
			continue  # (a fight in the room, #2206: nobody tells you the day's news through it)
		# A bark reaches you from a stride or two further (`bark_m`, #1184: the day street's talk was thin);
		# his set's lines and his news, from `near_m`.
		var reach := float(talk.get("near_m", 4.0)) if pd.has("says") or rid != 0 else float(talk.get("bark_m", talk.get("near_m", 4.0)))
		if man.global_position.distance_to(p.global_position) > reach:
			continue
		# His gaps and his first word once you're by him, by his seed and the run's (the gate's fault 4:
		# two noon runs said the same lines at the same seconds): `gap_s` give or take `gap_jitter`.
		var gap := float(talk.get("gap_s", 20.0)) * (1.0 + float(talk.get("gap_jitter", 0.4)) * (2.0 * _jit(id, "gap:%d" % int(vf._said_by.get(id, 0))) - 1.0))
		if not vf._spoke_at.has(id):
			vf._spoke_at[id] = _talk_clock() - gap + float(talk.get("first_s", 8.0)) * _jit(id, "first")
		if _talk_clock() - float(vf._spoke_at[id]) < gap:
			continue
		# What he saw or was told himself first (TownNews: his own version, once), else his set's line
		# (No Law's own, which win where both fit), else a bark (TownBarks, step 9): the most specific
		# of the town's script's lines that fits him, by the limits, one a group as you pass.
		var l := []
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		var calm := TownNews._calm(brain)
		if rid != 0 and not calm:
			rid = 0  # not with trouble on: what he says then is his fright's
		if rid != 0 and vf._ran - float(vf._news_to_you.get(rid, -INF)) < float(talk.get("news_again_s", 600.0)):
			rid = 0  # another's just told you it (gate 3 run 4: nine men told you one shot ten times)
		var day := town_day()
		# Who'd hear him (#1426: nobody hears the same words twice in a town day): his news, if none of
		# them has heard it today and he's not just told an item (one, then a gap: the miner's four in 16 s).
		var who: Array = vf.barks.hearers(String(id)) if vf.barks else []
		var told := vf.news.line_of(id, rid, TownNews.HARLAN) if rid != 0 and vf.news.paced(id) else ""
		if told == "" or (vf.barks and not vf.barks.news_fresh(who, rid, told, day)):
			rid = 0
		if rid != 0:
			l = ["news.%d" % rid, told]
			vf.news.said(id, rid)
			vf.news.began_telling(id)
			vf._news_to_you[rid] = vf._ran
			if vf.barks:
				vf.barks.hear_news(who, rid, told, day)
		elif pd.has("says") and not (vf.barks and vf.barks.blocked(man.global_position, vf._ran, man)):
			# (One at you a group, his set's lines too, #1325: the townsman sat by the storekeeper's wife, she said
			# good day and he said the weather 2.6 s after.)
			l = line_for(String(pd.says))
			if not l.is_empty() and vf.barks and not vf.barks.allowed(String(id), String(l[0]), day, vf._ran):
				l = []  # said today, or another's said it within the minute
			if not l.is_empty() and vf.barks and vf.barks.any_heard(who, TownBarks.key_of(String(l[0]), String(l[1])), day):
				l = []  # one who'd hear it has, today
			if not l.is_empty() and vf.barks:
				vf.barks.mark(String(id), String(l[0]), day, vf._ran)
				vf.barks.hear(who, TownBarks.key_of(String(l[0]), String(l[1])), day)
		# The town's dead (#1747): a word about one taken to the undertaker's these last days, once a man.
		if l.is_empty() and vf.stages and calm and pd.has("day") and not (vf.barks and vf.barks.blocked(man.global_position, vf._ran)) and not _story_on():
			l = vf.stages.mention(id)
		if l.is_empty() and vf.barks and calm and pd.has("day") and not vf.barks.blocked(man.global_position, vf._ran) and not _story_on() and not _room_night(man):
			l = vf.barks.pick("pass", bark_ctx(id, man), day, vf._ran)
		if l.is_empty() or String(l[1]) == "":
			continue
		if vf.barks:
			vf.barks.block(man.global_position, vf._ran, man)  # one line at you a group as you pass (again once you've stood by a while)
		vf._said_n[l[0]] = int(vf._said_n.get(l[0], 0)) + 1
		vf._said_by[id] = int(vf._said_by.get(id, 0)) + 1
		vf._spoke_at[id] = _talk_clock()
		man.face(p.global_position + Vector3.UP * 1.5)
		var o := {"key": String(l[0])}
		if rid != 0:
			o["needs"] = {"knows": "news.%d" % rid}  # (#2078: his own version, what he saw, heard or was told)
		say_soon(man, String(l[1]), o)
		vf.heard.append([String(id), String(l[0]), String(l[1])])


func _chat_step() -> void:
	var c: Dictionary = vf.data.get("chat", {})
	if c.is_empty() or vf.barks == null or _story_on():
		return
	var p := vf.get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null:
		return
	var day := town_day()
	var free: Array = []
	for pd: Dictionary in vf.data.people:
		var id := StringName(pd.id)
		if pd.has("act") or not pd.has("day") or vf.state.get(id) != &"in":
			continue
		var man := vf.roster.folk_man(id)
		if man == null or not man.physiology.is_conscious() or man.global_position.distance_to(p.global_position) > float(c.get("hear_m", 20.0)):
			continue
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		if brain == null or not brain.may_speak() or not TownNews._calm(brain):
			continue
		if String(block_now(pd, hour()).get("do", "")) in ["play", "sleep"] or _room_night(man):
			continue
		if vf.overheard and vf.overheard.busy(id):
			continue
		var gap := float(c.get("gap_s", 45.0)) * (1.0 + float(c.get("jitter", 0.4)) * (2.0 * _jit(id, "chat:%d" % int(vf._said_by.get(id, 0))) - 1.0))
		if vf._ran - float(vf._chat_at.get(id, -INF)) < gap or vf._ran - float(vf._spoke_at.get(id, -INF)) < 6.0:
			continue
		free.append([id, man])
	# Men an exchange could start with now keep for it (#1325: walking the street, two traded a one-liner
	# as you came up and their exchange began as you went on): the one-line chat is for the others.
	var keep := {}
	if vf.overheard and free.size() >= 2 and vf.overheard._near_running() < int(vf.overheard.d.max_at_once):
		var fits := vf.overheard.fitting(vf._ran)
		if not fits.is_empty():
			keep = (fits[0][5] as Dictionary).duplicate()
	for i in free.size():
		for j in range(i + 1, free.size()):
			var a: Array = free[i]
			var b: Array = free[j]
			var am: HumanBody = a[1]
			var bm: HumanBody = b[1]
			if keep.has(a[0]) or keep.has(b[0]):
				continue
			if am.global_position.distance_to(bm.global_position) > float(c.get("chat_m", 4.0)):
				continue
			var key := "%s|%s" % [a[0], b[0]] if String(a[0]) < String(b[0]) else "%s|%s" % [b[0], a[0]]
			if vf._ran - float(vf._pair_at.get(key, -INF)) < float(c.get("pair_gap_s", 120.0)):
				continue
			# The one who's said less lately opens.
			if float(vf._chat_at.get(a[0], -INF)) > float(vf._chat_at.get(b[0], -INF)):
				var t := a
				a = b
				b = t
				am = a[1]
				bm = b[1]
			var l := vf.barks.pick("chat", bark_ctx(a[0], am), day, vf._ran)
			if l.is_empty():
				continue
			vf._pair_at[key] = vf._ran
			vf._chat_at[a[0]] = vf._ran
			vf._chat_at[b[0]] = vf._ran
			vf._said_by[a[0]] = int(vf._said_by.get(a[0], 0)) + 1
			am.face(bm.global_position + Vector3.UP * 1.5)
			bm.face(am.global_position + Vector3.UP * 1.5)
			# Said to each other, not to the room (#1293): it fades with distance and walls as an exchange does.
			if vf.overheard:
				vf.overheard.murmur(am, String(l[1]), bm, {"line": String(l[0])})
			else:
				say_soon(am, String(l[1]), {"key": String(l[0])})
			vf.heard.append([String(a[0]), String(l[0]), String(l[1])])
			var r := vf.barks.pick("chat.reply", bark_ctx(b[0], bm), day, vf._ran)
			if not r.is_empty():
				vf._later.append([vf._ran + float(c.get("reply_s", 2.5)), bm, String(r[1]), am, float(c.get("chat_m", 4.0)) + 2.0, {"key": String(r[0])}])
				vf._spoke_at[b[0]] = vf._ran  # nothing of his own before his answer (gate 3 run 2)
				vf.heard.append([String(b[0]), String(r[0]), String(r[1])])
			return  # one exchange a look


## A story's scene is on (No Law's murder, the funeral, any act holding a man): the town's small talk
## keeps out of it (#1184: the barkeep's "You drinking, or holding my bar up?" before his lines in No Law's night).
## `in_room` (the bar, #1527): only an act whose man is in the saloon's room counts (day 2's deathbed at the
## doctor's, waiting on you, held the barkeep all evening). The bar isn't held by No Law's first night
## before the murder's begun (#1841: since #1830 it waits for you to sit, so the window was the whole
## evening and every E and G was "He's busy"); the Loudmouth's bit doesn't hold him either (not in it).
func _story_on(in_room := false) -> bool:
	for m: Moment in [vf.murder, vf.funeral]:
		if m != null and is_instance_valid(m) and not m.done:
			return true
	# No Law's first night, the murder still to come: its room's talk is the script's (not the bar's).
	if not in_room and ValleyFolk.murder_auto and not vf._murder_data.is_empty() and not StoryState.has_fact("nolaw.murder") \
			and in_hours(hour(), [float(vf._murder_data.get("earliest", 20.0)) - 1.5, float(vf._murder_data.get("until", 2.0))]):
		return true
	if not in_room or vf.room == null:
		# (#1850: the sheriff laid on the doctor's cot from day 1's noon, `taken_in`, is an act's man all
		# afternoon: the town's talk isn't held for him, only for a scene being played.)
		for id: StringName in vf.state:
			if vf.state[id] == &"act" and not vf.taken_in.has(String(id)):
				return true
		return false
	for id: StringName in vf.state:
		if vf.state[id] == &"act":
			var man := vf.roster.folk_man(id)
			if man != null and vf.room.inside(man.global_position):
				return true
	return false


## In the saloon's room at night (19:00 to 03:00): its talk is the room's (SaloonRoom's bits, `room.*`
## lines), not the street's barks or chat (#1184: No Law's night heard the barkeep's chat before his lines).
func _room_night(man: HumanBody) -> bool:
	return vf.room != null and in_hours(hour(), [19.0, 3.0]) and vf.room.inside(man.global_position)


func _later_step() -> void:
	if vf._later.is_empty():
		return
	var keep: Array = []
	for x: Array in vf._later:
		if vf._ran < float(x[0]):
			keep.append(x)
		elif is_instance_valid(x[1]) and (x[1] as Node).is_inside_tree() and (x[1] as HumanBody).physiology.is_conscious():
			# An answer to a man (`x[3]`) still there to hear it (#1230: no reply to one gone in). `x[5]`: Speech's
			# opts (the tier, the line's key), `x[3]` null for a line at nobody.
			var to_man: bool = x.size() > 3 and x[3] != null
			if to_man and (not is_instance_valid(x[3]) or not (x[3] as Node).is_inside_tree()
					or (x[3] as Node3D).global_position.distance_to((x[1] as Node3D).global_position) > float(x[4])):
				continue
			var o: Dictionary = x[5] if x.size() > 5 else {}
			var br := (x[1] as Node).get_node_or_null(^"Brain") as CivilianBrain
			if br == null or br.may_speak():
				if vf.overheard and to_man:
					vf.overheard.murmur(x[1], String(x[2]), x[3] as HumanBody, {"line": String(o.get("key", ""))} if o.has("key") else {})
				else:
					say_soon(x[1], String(x[2]), o)
	vf._later = keep


# --- The barks (townsfolk step 9, TownBarks) -----------------------------------------------------------

## His pools in the town's script, his own first (data `barks.pools`, else `townsman`).
func pools_of(id: StringName) -> Array:
	var pools: Dictionary = (vf.data.get("barks", {}) as Dictionary).get("pools", {})
	return pools.get(String(id), pools.get("_default", ["townsman"]))


## Who'd hear `pid` speak now (TownBarks.hearers_of, #1426): the folk in town and awake within the barks'
## `hear_m` of him, and Harlan (`harlan`) if he is. [] for one not in town.
func hearers_of(pid: String) -> Array:
	var man := vf.roster.folk_man(StringName(pid))
	if man == null or not man.is_inside_tree():
		return []
	var reach := float((vf.data.get("barks", {}) as Dictionary).get("hear_m", 12.0))
	var at := man.global_position
	var out: Array = []
	var p := vf.get_tree().get_first_node_in_group(&"player") as Node3D
	if p != null and p.global_position.distance_to(at) <= reach:
		out.append(String(TownNews.HARLAN))
	for id: StringName in vf.people:
		var m: HumanBody = vf.people[id]
		if m == null or m == man or not is_instance_valid(m) or not m.is_inside_tree() or vf.state.get(id) != &"in":
			continue
		if m.physiology.is_conscious() and m.global_position.distance_to(at) <= reach:
			out.append(String(id))
	return out


## What the picker asks of him (TownBarks.fitting's ctx), now.
func bark_ctx(id: StringName, man: HumanBody) -> Dictionary:
	var p := vf.roster._person(id)
	var b := block_now(p, hour()) if p.has("day") else {}
	var at: Array = []
	for k: String in ["in", "at"]:
		if b.has(k):
			at.append(String(b[k]))
	var sp := vf.roster.spot_of(p) if p.has("day") else {}
	# A spot in a building's own room (`hall`: #1213's `bar_back_day` and `bar_day_*`, #1230's night bar) is that building's
	# (#1240: behind saloon B's bar by day the barkeep lost his bar lines, and noon's street went thin).
	var hall := String(sp.get("hall", ""))
	if sp.has("behind") or sp.has("at_bar") or sp.has("chair") or hall.begins_with("saloon") or String(b.get("in", "")).begins_with("saloon") or String(b.get("at", "")).begins_with("saloon"):
		at.append("saloon")
	if "store" in hall or "store" in String(b.get("in", "")) or "store" in String(b.get("at", "")):
		at.append("store")
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain if man else null
	var o := vf.regard.opinions(id) if vf.regard else {}
	var beaten := days_beaten(id)
	return {"pid": String(id), "laid_out": beaten[0], "laid_you_out": beaten[1], "pools": pools_of(id), "band": String(vf.regard.band_of(o)) if vf.regard else "",
			"view": String(vf.regard.view(id)) if vf.regard else "", "opinion": o, "hour": hour(),
			"day_kind": String(day_kind(town_day())), "spot": String(b.get("do", "")), "at": at,
			"shaken": brain != null and brain.reaction != null and brain.reaction.shaken(),
			# A man shot or killed near him a little while since (#1529): no idle talk (TownBarks `grim`).
			"grim": man != null and vf.news != null and vf.news.grim_near(man.global_position),
			"indoors": hall != "" or b.has("in") or (vf.room != null and man != null and vf.room.inside(man.global_position))}


## Town days since Harlan was last put on the floor by fists (#2231, TryBrawl's news), as `id` holds it: [days (0
## today, -1: he knows of none), the same if it was he who did it].
func days_beaten(id: StringName) -> Array:
	if vf.news != null:
		for i in range(vf.news.records.size() - 1, -1, -1):
			var r: Dictionary = vf.news.records[i]
			if r.whom == TownNews.HARLAN and String(r.get("happen", "")).begins_with("laid_out") and not vf.news.version_of(id, int(r.id)).is_empty():
				var n := town_day() - int(r.day)
				return [n, n if r.who == id else -1]
	return [-1, -1]


## A moment of his asks for a bark (Reaction's stages: `react.<x>`): said on the physics frame if a
## line fits. `extra` adds to his ctx (whom, who_you) and gives the slots. True if he said one.
func bark_for(brain: CivilianBrain, on: String, extra: Dictionary = {}) -> bool:
	if vf.barks == null or brain == null or brain.body == null or not brain.may_speak():
		return false
	var id := brain.body.person_id
	if vf.roster._person(id).is_empty() or vf.roster._person(id).has("act"):
		return false
	var ctx := bark_ctx(id, brain.body)
	ctx.merge(extra, true)
	ctx.erase("to")  # (a node: who it's said to, for Speech, not the picker)
	var l := vf.barks.pick(on, ctx, town_day(), vf._ran, extra.get("slots", {}))
	if l.is_empty():
		return false
	var o := {"tier": Speech.Tier.VIOLENCE if on.begins_with("react.") else Speech.Tier.PLAYER, "key": String(l[0])}
	if extra.get("to") is Node:
		o["to"] = extra.to  # (who it's at: the gunman, for the script's `needs.to`, #2070)
	say_soon(brain.body, String(l[1]), o)
	vf.heard.append([String(id), String(l[0]), String(l[1])])
	return true


## A line of the room's for him (SaloonRoom's bits: `on` room.toast, room.hail, room.leave,
## room.answer, room.glass), picked by the barks' rules and counted as said: [line id, text], or []
## (none fits, he's said it today, another's just said it). The room has him say it.
func room_line(id: StringName, on: String, extra: Dictionary = {}) -> Array:
	var man := vf.roster.folk_man(id)
	if vf.barks == null or man == null:
		return []
	if vf.overheard and vf.overheard.busy(id):
		return []  # mid-exchange with another man (#1293): the room's toast or hail is somebody else's
	var ctx := bark_ctx(id, man)
	ctx.merge(extra, true)
	ctx.erase("to")  # (a node: who it's said to, for Speech, not the picker)
	var l := vf.barks.pick(on, ctx, town_day(), vf._ran, extra.get("slots", {}))
	if not l.is_empty():
		vf.heard.append([String(id), String(l[0]), String(l[1])])
	return l


## What his own news holds of the man down `whom` (by his record): whom known, Harlan firing.
func news_of_down(pid: StringName, whom: StringName) -> Dictionary:
	if vf.news == null or whom == &"":
		return {"whom": false, "who_you": false}
	var r := vf.news._record_of(whom)
	var v := vf.news.version_of(pid, int(r.id)) if not r.is_empty() else {}
	var knows: bool = not v.is_empty() and v.whom == whom
	return {"whom": knows, "who_you": not v.is_empty() and v.who == TownNews.HARLAN,
			"slots": {"whom": _down_name(whom)} if knows else {}}


## The name a man who knows him gives the man down: what the town calls him (BodyStages.called_of, "Mr.
## Peck"), else the news's ("the townsman"): #2003, the undertaker called Lyman Peck "the townsman".
func _down_name(whom: StringName) -> String:
	var c := BodyStages.called_of(String(whom))
	return c if c != "" else vf.news.name_of(whom)


## The undertaker at a body (`_dead_step`): his line, by what his own version holds of the man.
func _undertaker_says(und: StringName, uman: HumanBody, dead: StringName) -> void:
	var b := uman.get_node_or_null(^"Brain") as CivilianBrain
	if b == null:
		return
	var extra := news_of_down(und, dead)
	var p := vf.get_tree().get_first_node_in_group(&"player") as Node3D
	if extra.who_you and (p == null or p.global_position.distance_to(uman.global_position) > 15.0):
		extra.who_you = false  # "Yours, Deputy?" only with you there to hear it
	bark_for(b, "undertaker", extra)


func _talk_clock() -> float:
	return vf._ran


# --- No Law's carry (#1057) --------------------------------------------------------------------------

## The murder's shot fired and Earl still breathing: the carry (NoLawCarry: the barkeep sends you to
## Doc's with him), once, from when the barkeep's said there's nobody to fetch (or it's over).
func _carry_step() -> void:
	if not ValleyFolk.murder_auto or vf.carry_act != null or StoryState.has_fact("nolaw.carried_earl") \
			or not StoryState.get_fact("nolaw.murder") in ["earl", "done"]:
		return
	if not FileAccess.file_exists("res://config/moments/%s.json" % ValleyFolk.CARRY):
		return
	var earl := vf.roster.folk_man(&"earl")
	if earl == null or not earl.physiology.alive:
		return
	var m := vf.murder as NoLawMurder
	if m != null and is_instance_valid(m) and not m.done and not m.fetch_said():
		return
	start_carry()


func start_carry(options := {}) -> Moment:
	vf.carry_act = Moment.start_named(ValleyFolk.CARRY, vf.get_parent() as Node3D, null, options)
	return vf.carry_act
