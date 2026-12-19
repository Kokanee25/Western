class_name FarmhouseMission
extends Node
## The farmhouse hostage rescue (issue #520): the gang holds the rancher in his own house out east
## of town (Farmhouse); you get in and get him out.
##
## How it starts, without debug commands: the blacksmith by the livery (where you start) tells you
## when you walk up to him, if the gang hasn't ridden into town yet; or after a try that failed,
## Enter starts it again from the edge of town (`start_on_load`, GameReset). Dev ways in: the
## bridge's `farm_start`, `-- --mission=farmhouse`.
##
## In the valley (G6, #731: the farmhouse on the widow's pad; no TownLife, so no blacksmith and no
## riders to take): it starts when you first come within `VALLEY_REACH` of the house (the gang's
## there, holding the rancher, when you get there), by `farm_start` or `-- --mission=farmhouse`
## (you on the slope before the house: Farmhouse.start_place), or Enter after a lost try. The gang's
## men are made as TownLife makes its riders (TownLife.make_rider) and find their way by the farm's
## own places (`places()`).
##
## Started, the gang's riders (TownLife.take_riders: they don't ride into town) and two more are
## at their posts in the house (OutlawBrain.hold: they keep to it), the rancher tied to a chair in
## the bedroom (HostageBrain). The alarm (a man sees you, hears a shot or glass or timber go, a
## blast, a ball into one of them) starts the fight; a blast near the house is a breach: they turn
## to it and one goes to cover it. The guard puts his gun on the rancher when it goes badly, and
## kills him if you're in the house and he's had enough (the dials: config/farmhouse.tres). E held
## by the rancher cuts him loose; he follows you. Won: he's out and safe and nobody's still
## fighting. Lost: he's dead, or you're down. Either way a line on screen; lost, Enter (Start on a
## controller) tries again, never Space or A, the jump (#668).

enum State {IDLE, TELLING, ON, WON, LOST}

const START_ARG := "--mission=farmhouse"
## In the valley it starts when you come this near the house (m): the widow's lane's foot is ~95 m
## off, the East Road's descent from Bridge B ~200 m.
const VALLEY_REACH := 300.0
## A failed try's Enter: the game started again (GameReset) with the mission on from the edge of town.
static var start_on_load := false

var tuning: FarmhouseTuning
var state := State.IDLE
## Seconds since it started; the alarm's, the threat's and the rescue's times on it (-1: not yet).
var t := 0.0
var alarm_t := -1.0
var threat_t := -1.0
var execute_t := -1.0
## When the guard gave you his last word (you in the house, him out of patience); -1 if not now.
var ultimatum_t := -1.0
var freed_t := -1.0
var breach_t := -1.0
## A blast at the house before any alarm (the surprise assault, issue #537): when; -1 if not.
var surprise_t := -1.0
## After a surprise, when the first of them knew where you were (saw or heard you); -1 if not yet.
var found_t := -1.0
var end_t := -1.0
var outcome := &""
var why := ""
## What happened, in order: [t, what] (the scripted runs read it).
var timeline: Array = []
## Counted for the scripted runs (issue #565): their shots from inside the house at you outside it,
## and all of theirs; each man quitting [t, id, "gives up"/"runs", why].
var shots_out := 0
var shots_men := 0
var quits: Array = []

var men: Array[HumanBody] = []
var brains: Array[OutlawBrain] = []
## Each man's spec (FarmhouseTuning.men) by his person_id.
var specs := {}
var guard: OutlawBrain
## The men fought as one (their spots by where you are: HouseDefence).
var defence: HouseDefence
## The men outside on their beats before the alarm (issue #565; FarmhouseTuning.rovers), in
## `brains` too; each one's beat: brain -> {stops (each [world point, pause, look]), i, wait}.
var rovers: Array[OutlawBrain] = []
var _beat := {}
## The rovers that have fallen back into the house (HouseDefence has them then), and those hit
## (a rover hit outside falls back).
var _fell_back := {}
var _rover_hit := {}
## The house's men hold a hostage with nowhere to run (issue #565): more nerve
## (FarmhouseTuning.house_nerve) and they hold on past it (OutlawBrain.hold's `cornered`).
## `--farm-cornered=off` is the lab's before.
var cornered := not "--farm-cornered=off" in OS.get_cmdline_user_args()
## The first rover to see you before the alarm, and where his beat had him (the scripted runs).
var rover_found := ""
var hostage: HumanBody
var hostage_brain: HostageBrain

## Before the alarm, now and then one of them says something (they're bored; it carries).
const IDLE := {
	&"brody": ["Keep your eyes on that road.", "Nobody comes in here. Nobody.", "Quit your fidgeting, old man."],
	&"lyle": ["How long we sitting here, Brody?", "I could use a drink.", "Somebody's coming, I'd say. Somebody always comes."],
	&"dutch": ["Quiet out there.", "Wind's getting up.", "Dust on the road. No, nothing."],
	&"kid": ["Hot as hell on this porch.", "You reckon they'll send the law?", "Ain't nobody out there."],
	&"hollis": ["Coffee's cold.", "Smells like horse in here.", "Back's clear."],
	&"pike": ["Nothing out back.", "Walking this yard all damn day.", "Hills are quiet."],
	&"wes": ["Road's empty.", "Nobody's coming.", "Spell me on this, somebody."],
}
var _idle_in := 12.0
var _rng := RandomNumberGenerator.new()
var _tell_t := 0.0
var _hailed := false
var _hiss_said := -99.0
var _holding := false
var _idle_t := 0.0
## Who fired last, and when (a ball into the rancher: whose it likely was).
var _last_shooter: Node = null
var _last_shot_t := -9.0
var _free_hold := 0.0
var _prompt := 0.0
var _player: Player
## The farm's own places in the valley (G6; `places()`).
var _farm_places: Waypoints


func _ready() -> void:
	add_to_group(&"farmhouse_mission")
	add_to_group(&"claims_use")
	add_to_group(&"ride_check")  # RideThere (#1120): not while the gang has the house
	if tuning == null:
		tuning = load("res://config/farmhouse.tres")
	Events.exploded.connect(_on_exploded)
	Events.shot_fired.connect(func(o: Vector3, _d: Vector3, shooter: Node) -> void:
		_last_shooter = shooter
		_last_shot_t = t
		_count_shot(o, shooter))
	if start_on_load or START_ARG in OS.get_cmdline_user_args():
		start_on_load = false
		_begin_when_ready.call_deferred(true)
	else:
		_hold_the_gang.call_deferred()


## In the game itself (not the dev bridge's, the tests' or the tools'): the gang waits out at the
## farm while the blacksmith's word is to be had (they'd ride into town at 45 s, and with them in
## town the mission's gone): till you've heard him, or ten minutes.
func _hold_the_gang() -> void:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != "res://scenes/main.tscn" or "--dev-bridge" in OS.get_cmdline_user_args():
		return
	var town := _town()
	if town:
		town.hold_gang = true
		_holding = true


static func of(tree: SceneTree) -> FarmhouseMission:
	return tree.get_first_node_in_group(&"farmhouse_mission") as FarmhouseMission


## Once the street's people are in (TownLife spawns them deferred), start it.
func _begin_when_ready(place_player: bool) -> void:
	for i in 10:
		await get_tree().physics_frame
	begin(place_player)


## The gang's riders as TownLife would have them waiting (their bodies, seeds and colours), for the
## valley's farmhouse (G6): there's no TownLife there. {id: HumanBody}
func _valley_riders() -> Dictionary:
	var out := {}
	for i in TownLife.GANG.size():
		var man := TownLife.make_rider(i)
		out[StringName(TownLife.GANG[i].id)] = man
	return out


func _town() -> TownLife:
	return get_tree().get_first_node_in_group(&"town_life") as TownLife


## Where the men (and the rancher, and the scripted player) find their way: the town's places; in
## the valley the farm's own (Farmhouse.add_valley_places on a Waypoints of their own: the valley's
## run to a thousand across 4 km, and every route searches them all; the men keep to the house and
## its yard).
func places() -> Waypoints:
	var town := _town()
	if town:
		return town.places
	if _farm_places == null:
		_farm_places = Waypoints.new()
		Farmhouse.add_valley_places(_farm_places, &"", Callable())
	return _farm_places


func player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	return _player


# --- Starting it ---------------------------------------------------------------------------------

## The men to their posts, the rancher into his chair; with `place_player`, you at the edge of town
## on the road east, looking out to the farm.
func begin(place_player := false) -> void:
	if state in [State.ON, State.WON, State.LOST]:
		return
	var house := Farmhouse.of(get_tree())
	var town := _town()
	if house == null or (town == null and not Farmhouse.in_valley()):
		push_warning("FarmhouseMission: no farmhouse or no town")
		return
	state = State.ON
	t = 0.0
	_rng.seed = 520
	StoryState.mark_checkpoint()  # its retry starts from the story as it is now (#864)
	_note("started")
	var street := house.get_parent()
	# The range's man stands by the road east, between the town and the farm: he'd have it out with
	# you on the way (a man walking by with his gun out). Not while the gang's at the farm.
	var range_spawn := street.get_node_or_null(^"OutlawSpawn") as OutlawSpawner
	# (Standing: a man you've already put down stays where he lies, #562.)
	if range_spawn and range_spawn.outlaw and is_instance_valid(range_spawn.outlaw) and not range_spawn.outlaw.limp:
		range_spawn.outlaw.queue_free()
	var riders := town.take_riders() if town else _valley_riders()
	var ids: Array[StringName] = []
	for m: Dictionary in tuning.men:
		ids.append(StringName(m.id))
	for i in tuning.men.size():
		var m: Dictionary = tuning.men[i]
		var id := StringName(m.id)
		specs[id] = m
		var man: HumanBody = riders.get(id)
		riders.erase(id)
		if man == null or not is_instance_valid(man):
			man = HumanBody.new()
			man.name = String(id).capitalize()
			man.person_id = id
			man.rng_seed = 520 + i
			man.body_model = StringName(m.get("model", "outlaw"))
		man.masked = bool(m.get("masked", false))
		var brain := OutlawBrain.new()
		brain.name = "Brain"
		brain.temper = float(m.get("temper", 0.5))
		brain.nerve = float(m.get("nerve", 0.6)) + (tuning.house_nerve if cornered else 0.0)
		brain.proud = bool(m.get("proud", false))
		brain.leads = bool(m.get("leads", false))
		var friends: Array[StringName] = []
		for other in ids:
			if other != id:
				friends.append(other)
		brain.friends = friends
		brain.places = places()
		var post := Farmhouse.use_point(String(m.post))
		var room := String(m.get("hold", "house"))
		brain.hold = {"inside": inside_bedroom if room == "bedroom" else inside, "post": post[0], "look": post[1], "cornered": cornered,
				"floor_fight": cornered and tuning.house_floor_fight}
		brain.agenda = [{"do": &"post"}]
		man.add_child(brain)
		man.move_child(brain, 0)
		man.enter(street, post[0], HumanBody.yaw_toward(post[0], post[1]))
		men.append(man)
		brains.append(brain)
		if room == "bedroom":
			guard = brain
		_watch(man, brain)
	_rovers_out(street, ids)
	for left: HumanBody in riders.values():
		if is_instance_valid(left) and not left.is_inside_tree():
			left.free()
	_hostage(street, town)
	for b in brains:
		b.hold.spare = [hostage]
	defence = HouseDefence.new()
	defence.name = "HouseDefence"
	add_child(defence)
	var in_house: Array[OutlawBrain] = []
	in_house.assign(brains.filter(func(b: OutlawBrain) -> bool: return not b in rovers))
	defence.setup(load("res://src/structures/spec_building.gd").load_spec(Farmhouse.SPEC), in_house, guard, player())
	defence.eyes = rovers.duplicate()
	if place_player:
		var p := player()
		if p:
			var at := places().at(Farmhouse.start_place())
			p.global_position = at + Vector3.UP * 0.05
			var to := Farmhouse.at(Vector3(4.5, 0.0, 2.6)) - at
			p.rotation.y = atan2(-to.x, -to.z)
	_say(tuning_line("intro"), 10.0, true)


## The rovers (FarmhouseTuning.rovers): outlaws held to the yard (OutlawBrain.hold, its `inside`
## the yard round the house), at the first stop of their beats; the mission walks them round it
## (`_beat_step`) by moving the post they keep.
func _rovers_out(street: Node, ids: Array[StringName]) -> void:
	var all := ids.duplicate()
	if "--farm-rovers=0" in OS.get_cmdline_user_args():
		return  # the lab's before (issue #565)
	for r: Dictionary in tuning.rovers:
		all.append(StringName(r.id))
	for i in tuning.rovers.size():
		var r: Dictionary = tuning.rovers[i]
		var id := StringName(r.id)
		var stops: Array = []
		for st: Dictionary in tuning.beats.get(String(r.get("beat", "")), []):
			if not places().has(StringName(st.at)):
				continue
			var at := places().at(StringName(st.at))
			var lk: Array = st.get("look", [4.5, -30.0])
			stops.append([at, float(st.get("pause", 4.0)), Farmhouse.on_ground(float(lk[0]), float(lk[1])) + Vector3.UP * 1.5, st.get("quiet", [])])
		if stops.is_empty():
			push_warning("FarmhouseMission: rover %s has no beat" % id)
			continue
		specs[id] = r
		var man := HumanBody.new()
		man.name = String(id).capitalize()
		man.person_id = id
		man.rng_seed = 540 + i
		man.body_model = StringName(r.get("model", "outlaw"))
		man.masked = bool(r.get("masked", false))
		var brain := OutlawBrain.new()
		brain.name = "Brain"
		brain.temper = float(r.get("temper", 0.5))
		brain.nerve = float(r.get("nerve", 0.6))
		var friends: Array[StringName] = []
		for other: StringName in all:
			if other != id:
				friends.append(other)
		brain.friends = friends
		brain.places = places()
		var k := int(r.get("start", 0)) % stops.size()
		brain.hold = {"inside": in_yard, "post": stops[k][0], "look": stops[k][2]}
		brain.agenda = [{"do": &"post"}]
		man.add_child(brain)
		man.move_child(brain, 0)
		var from: Vector3 = stops[k][0]
		man.enter(street, from, HumanBody.yaw_toward(from, stops[k][2]))
		men.append(man)
		brains.append(brain)
		rovers.append(brain)
		_beat[brain] = {"stops": stops, "i": k, "wait": float(stops[k][1])}
		_watch(man, brain)
		man.hit.connect(func(_info: Dictionary) -> void: _rover_hit[brain] = true)
	# The house's men count the rovers among their friends (the crew: callouts, help).
	for b in brains:
		if not b in rovers:
			for r in rovers:
				if not r.body.person_id in b.friends:
					b.friends.append(r.body.person_id)


## A rover on his beat within a step of where a sound was heard (it's him; Senses places a sound
## roughly: 0.12 of its distance).
func _a_rover_by(at: Vector3) -> bool:
	for b: OutlawBrain in rovers:
		if _able(b) and b.mood == OutlawBrain.Mood.CALM and Vector2(b.body.global_position.x - at.x, b.body.global_position.z - at.z).length() < 2.5:
			return true
	return false


## The yard round the house (a rover's ground outside it: `yard_reach` of its middle, not in it).
func in_yard(p: Vector3) -> bool:
	return not inside(p) and p.distance_to(Farmhouse.at(Vector3(4.5, 0.0, 3.8))) < tuning.yard_reach


## Before the alarm: each rover at a stop of his beat waits out its pause watching what it looks
## at (glancing about: OutlawBrain._keep_post), then on to the next. Not while he's been sent to
## look at something (`_looking`) or warned you off.
func _beat_step(delta: float) -> void:
	if alarm_t >= 0.0:
		return
	for b: OutlawBrain in rovers:
		if not _able(b) or b.mood != OutlawBrain.Mood.CALM or b == _looking or b.hold.get("warned", false):
			continue
		var st: Dictionary = _beat[b]
		var stop: Array = st.stops[st.i]
		var to: Vector3 = stop[0] - b.body.global_position
		if Vector2(to.x, to.z).length() > 0.8:
			continue
		st.wait -= delta
		if st.wait > 0.0:
			continue
		st.i = (int(st.i) + 1) % (st.stops as Array).size()
		var next: Array = st.stops[st.i]
		st.wait = float(next[1])
		b.hold.post = next[0]
		b.hold.look = next[2]


## Where a rover's beat has him (the scripted player times his way in by it): the stop he's at or
## walking to, whether he's there, and the side of the house he's on.
func rover_stop(b: OutlawBrain) -> Dictionary:
	var st: Dictionary = _beat.get(b, {})
	if st.is_empty():
		return {}
	var stop: Array = st.stops[st.i]
	var to: Vector3 = stop[0] - b.body.global_position
	return {"i": st.i, "there": Vector2(to.x, to.z).length() <= 0.8, "place": HouseDefence.place_of(b.body.global_position), "quiet": stop[3]}


## The alarm, for a rover: back into the house if he's nearer its door than you are to him (he'll
## be in before you can stop him), else into cover in the yard to fight you there.
func _rover_alarm(b: OutlawBrain) -> void:
	if _fell_back.has(b) or not _able(b):
		return
	var p := player()
	var door := _nearest_door(b.body.global_position)
	var d_door := b.body.global_position.distance_to(door[0])
	var d_you := b.body.global_position.distance_to(p.global_position) if p else INF
	if (p and inside(p.global_position)) or d_door < d_you * tuning.rover_fall_back:
		_rover_in(b, "the alarm, %.0f m from the door, you %.0f m off" % [d_door, d_you])
	else:
		b.hold.post = b.body.global_position
		if p:
			b.hold.look = p.global_position + Vector3.UP * 1.0
		_note("%s takes cover in the yard" % b.body.name)


## The nearer of the house's two doors to `at`: [the doorway, the use point inside he holds].
func _nearest_door(at: Vector3) -> Array:
	var front := places().at(&"farm_door")
	var back := places().at(&"farm_back_door")
	return [front, "inside_door"] if at.distance_to(front) <= at.distance_to(back) else [back, "kitchen"]


## A rover falls back into the house: held to it from now, his post inside the nearer door, and
## the squad has him (HouseDefence gives him a spot).
func _rover_in(b: OutlawBrain, why: String) -> void:
	_fell_back[b] = true
	var door := _nearest_door(b.body.global_position)
	var pt := Farmhouse.use_point(String(door[1]))
	b.hold.inside = inside
	b.hold.cornered = cornered  # in the house with the rest: nowhere to run now
	b.hold.floor_fight = cornered and tuning.house_floor_fight
	if not pt.is_empty():
		b.hold.post = pt[0]
		b.hold.look = pt[1]
	b.give_order({})
	if defence and not b in defence.brains:
		defence.brains.append(b)
		defence.eyes.erase(b)
	Speech.say(b.body, ["Inside! Get inside!", "I'm coming in! Cover me!", "Back to the house!"][_rng.randi() % 3], {"tier": Speech.Tier.VIOLENCE, "key": "farm.inside"})
	_note("%s falls back to the house (%s)" % [b.body.name, why])


## After the alarm: a rover still outside falls back once you're in the house, or he's been hit.
func _rovers_step() -> void:
	if alarm_t < 0.0:
		return
	var p := player()
	for b: OutlawBrain in rovers:
		if _fell_back.has(b) or not _able(b):
			continue
		if p and inside(p.global_position):
			_rover_in(b, "you're in the house")
		elif _rover_hit.get(b, false):
			_rover_in(b, "hit")


func tuning_line(kind: String) -> String:
	match kind:
		"intro":
			var n := tuning.men.size()
			var out := rovers.size()
			return "The gang's holding the rancher at his place, east along the road. %s of them in the house%s. Get him out alive." % [
					["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven"][mini(n, 7)],
					"" if out == 0 else (", and %s walking the yard" % ["", "one", "two", "three", "four"][mini(out, 4)])]
		"won":
			return "The rancher's out, and alive."
		"lost_hostage":
			return "The rancher's dead."
		"lost_you":
			return "You went down. The rancher's still out there with them."
	return ""


## The rancher (the town's, taken from in front of the livery) tied into the bedroom's chair.
func _hostage(street: Node, town: TownLife) -> void:
	if town != null and town.rancher != null and is_instance_valid(town.rancher):
		town.rancher.queue_free()
	var seat := Farmhouse.use_point("hostage")
	var chair := Seating.free_chair_near(get_tree(), seat[0], 1.2)
	hostage = HumanBody.new()
	hostage.name = "Rancher"
	hostage.person_id = &"rancher"
	hostage.rng_seed = 109
	hostage.body_model = &"mexican_rancher_s1_talking"
	hostage.has_gun = false
	hostage_brain = HostageBrain.new()
	hostage_brain.name = "Brain"
	hostage_brain.tuning = tuning
	hostage_brain.captors = brains
	hostage.add_child(hostage_brain)
	var at: Vector3 = Seating.spot(chair) if chair else seat[0]
	var faces: Vector3 = Seating.faces(chair) if chair else seat[1]
	hostage.enter(street, at, HumanBody.yaw_toward(at, faces))
	hostage.set_pose(&"sit_back")
	hostage.died.connect(func(cause: StringName) -> void:
		_note("the rancher dead (%s)" % cause)
		_hostage_died())
	hostage.hit.connect(func(info: Dictionary) -> void:
		var by: Variant = info.get("shooter", _last_shooter if t - _last_shot_t < 0.6 else null)
		_note("the rancher hit (%s, %s)" % [info.get("kind", &"bullet"), ("by " + (by as Node).name) if by is Node and is_instance_valid(by) else "?"]))
	hostage_brain.freed.connect(func() -> void:
		freed_t = t
		_note("the rancher cut loose")
		_say("He's loose. Get him out of the house and well away from it.", 6.0)
		# Loose and gone from his chair: the guard's back to the fight (he can't hold a running man).
		if guard != null and is_instance_valid(guard):
			guard.menace = null
			guard.menace_fire = false)
	if chair:
		# Posed sitting first, his weight on the seat a moment on (as the chair lab sits its men).
		_tie.call_deferred(chair)


func _tie(chair: KitProp) -> void:
	for i in 20:
		await get_tree().physics_frame
	if is_instance_valid(hostage) and is_instance_valid(chair):
		chair.sit(hostage)
		hostage_brain.tie_to(chair)


## What each man sees, hears and takes raises the alarm.
func _watch(man: HumanBody, brain: OutlawBrain) -> void:
	man.hit.connect(func(info: Dictionary) -> void:
		var at: Vector3 = info.get("position", man.global_position)
		var p := player()
		_alarm_soon(brain, p.global_position if p and info.get("shooter") == p else at, "%s hit" % man.name))
	man.died.connect(func(_c: StringName) -> void: _note("%s dead" % man.name))
	brain.mood_changed.connect(func(mood: OutlawBrain.Mood) -> void:
		if state != State.ON or not mood in [OutlawBrain.Mood.SURRENDERED, OutlawBrain.Mood.FLEEING]:
			return
		var how := "gives up" if mood == OutlawBrain.Mood.SURRENDERED else "runs"
		quits.append([snappedf(t, 0.01), String(man.person_id), how, brain.decision, man.limp or man.prone])
		_note("%s %s (%s)" % [man.name, how, brain.decision]))
	man.fell.connect(func(conscious: bool) -> void: _note("%s down%s" % [man.name, "" if conscious else ", out"]))
	# The senses are made in the brain's _ready.
	(func() -> void:
		if not is_instance_valid(brain) or brain.senses == null:
			return
		brain.senses.spotted.connect(func(who: Node3D) -> void:
			if who is Player:
				_seen(brain, who as Player))
		brain.senses.heard.connect(func(at: Vector3, kind: StringName, who: Node) -> void:
			_heard(brain, at, kind, who))).call_deferred()


const LOUD := [&"gunshot", &"blast", &"glass", &"timber", &"crash", &"scuffle"]


func _heard(brain: OutlawBrain, at: Vector3, kind: StringName, _who: Node) -> void:
	if state != State.ON:
		return
	if kind in LOUD:
		_alarm_soon(brain, at, "%s heard %s" % [brain.body.name, kind])
	elif kind == &"fuse" and alarm_t < 0.0:
		# A hiss he can't place: he turns to it and wonders (the blast is the alarm).
		brain.glance(at + Vector3.UP * 0.5, 5.0)
		if t - _hiss_said > 6.0:
			_hiss_said = t
			Speech.say(brain.body, ["What's that hissing?", "You hear that? Something's hissing.", "Hey— what's that?"][_rng.randi() % 3], {"tier": Speech.Tier.VIOLENCE, "key": "farm.hiss"})
	elif alarm_t < 0.0:
		if kind != &"speech" and _a_rover_by(at):
			return  # Pike's own boots on his beat (issue #565)
		# A step, a voice: he turns to it (and may see you); the nearest of them goes to the window on
		# that side for a look.
		brain.glance(at + Vector3.UP * 1.0, 4.0)
		if kind != &"speech":
			_look_out(at)


## Seen. A man walking up with his gun put away, a way off, gets a warning first (they take their
## windows, guns on him); one with his gun out, or close, or coming on after it, is the alarm.
var warned_t := -1.0
var _warn_from := INF


func _seen(by: OutlawBrain, p: Player) -> void:
	if state != State.ON or alarm_t >= 0.0:
		return
	var d := p.global_position.distance_to(Farmhouse.at(Vector3(4.5, 0.0, 3.8)))
	var armed := p.weapon != null and p.weapon.drawn and not p.weapon is DynamiteViewmodel
	if by in rovers and rover_found == "":
		var where := rover_stop(by)
		rover_found = "%s saw you at %.1f s (his beat's stop %d, %s; you %s)" % [by.body.name, t, int(where.get("i", -1)), where.get("place", ""), HouseDefence.place_of(p.global_position)]
		_note(rover_found)
	if armed or d < tuning.warn_close or FarmhouseMission.inside(p.global_position):
		_alarm(by, p.global_position, "%s saw you" % by.body.name)
		return
	if warned_t < 0.0:
		warned_t = t
		_warn_from = d
		_note("%s warns you off" % by.body.name)
		Speech.say(by.body, ["That's far enough, mister! Turn around!", "Hold it right there! Walk away, friend!", "You're on private land. Keep walking!"][_rng.randi() % 3], {"tier": Speech.Tier.SCENE, "key": "farm.warn_off"})
		# To the windows on your side, watching you (not shooting: not yet).
		if defence:
			var side := HouseDefence.place_of(p.global_position)
			var given := 0
			for id in defence.plans.get(side, []):
				var sp: Dictionary = defence.spots.get(id, {})
				if sp.is_empty() or not sp.get("window", false):
					continue
				var best: OutlawBrain = null
				var best_d := INF
				for b in brains:
					if b == guard or b in rovers or not _able(b) or b.mood != OutlawBrain.Mood.CALM or b.hold.get("warned", false):
						continue
					var bd := b.body.global_position.distance_to(sp.world)
					if bd < best_d:
						best = b
						best_d = bd
				if best:
					best.hold.warned = true
					best.hold.post_was = best.hold.post
					best.hold.look_was = best.hold.look
					best.hold.post = sp.world
					best.hold.look = p.global_position + Vector3.UP * 1.0
					given += 1
				if given >= 2:
					break


## While you've been warned off: coming on, drawing, or hanging about it's the alarm; gone far
## enough off, they stand down.
func _warning_step() -> void:
	if warned_t < 0.0 or alarm_t >= 0.0:
		return
	var p := player()
	if p == null:
		return
	var d := p.global_position.distance_to(Farmhouse.at(Vector3(4.5, 0.0, 3.8)))
	var armed := p.weapon != null and p.weapon.drawn and not p.weapon is DynamiteViewmodel
	var seen := brains.any(func(b: OutlawBrain) -> bool: return _able_calm(b) and b.senses.sees(p))
	if seen and (armed or d < tuning.warn_close or (t - warned_t > tuning.warn_seconds and d < _warn_from + 5.0)):
		var by: OutlawBrain = null
		for b in brains:
			if _able_calm(b) and b.senses.sees(p):
				by = b
				break
		_alarm(by, p.global_position, "you came on after the warning" if not armed else "you drew on them")
		return
	if d > tuning.warn_far:
		warned_t = -1.0
		_note("you walked off; they stand down")
		for b in brains:
			if b.hold.get("warned", false):
				b.hold.post = b.hold.post_was
				b.hold.look = b.hold.look_was
				b.hold.erase("warned")


## One of theirs fired: from inside the house at you outside it, or not (issue #565).
func _count_shot(origin: Vector3, shooter: Node) -> void:
	if state != State.ON or shooter == null or not shooter is HumanBody or not (shooter as HumanBody).person_id in specs:
		return
	shots_men += 1
	var p := player()
	if p and inside(origin) and not inside(p.global_position):
		shots_out += 1


func _able_calm(b: OutlawBrain) -> bool:
	return is_instance_valid(b) and is_instance_valid(b.body) and b.body.physiology.alive and b.body.physiology.is_conscious() and not b.body.limp


## Something heard outside before the alarm: the nearest calm man to a window on that side goes
## and looks out of it a while (says so), then back to his post. Not more often than every 8 s.
var _look_out_t := -99.0
var _looking: OutlawBrain = null
var _looking_post := {}


func _look_out(at: Vector3) -> void:
	if t - _look_out_t < 8.0 or defence == null:
		return
	var side := HouseDefence.place_of(at)
	var window := ""
	for id in defence.plans.get(side, []):
		if (defence.spots.get(id, {}) as Dictionary).get("window", false):
			window = id
			break
	if window == "":
		return
	var sp: Dictionary = defence.spots[window]
	var best: OutlawBrain = null
	var best_d := INF
	for b in brains:
		if b == guard or b in rovers or not _able(b) or b.mood != OutlawBrain.Mood.CALM or b == _looking:
			continue
		var d := b.body.global_position.distance_to(sp.world)
		if d < best_d:
			best = b
			best_d = d
	if best == null or best_d > 9.0:
		return
	_look_out_t = t
	_back_to_post()
	_looking = best
	_looking_post = {"post": best.hold.post, "look": best.hold.look, "until": t + 9.0}
	best.hold.post = sp.world
	best.hold.look = at + Vector3.UP * 1.0
	Speech.say(best.body, ["Heard something.", "Hold on. Something out there.", "You hear that?"][_rng.randi() % 3], {"tier": Speech.Tier.VIOLENCE, "key": "farm.heard"})
	_note("%s goes to the %s to look" % [best.body.name, window.replace("_", " ")])


func _back_to_post() -> void:
	if _looking != null and is_instance_valid(_looking) and not _looking_post.is_empty():
		_looking.hold.post = _looking_post.post
		_looking.hold.look = _looking_post.look
	_looking = null
	_looking_post = {}


## A man hit, or a loud sound, is the alarm on the mission's next tick, not at once: a blast hits
## them and breaks timber before it's announced (Blast.detonate: Events.exploded last), and a
## blast before any alarm is a surprise (`_surprised`), not "Hollis heard timber" with you placed.
var _pending := []


func _alarm_soon(by: OutlawBrain, at: Vector3, what: String) -> void:
	if state == State.ON and alarm_t < 0.0 and _pending.is_empty():
		_pending = [by, at, what]


## The alarm: everyone in it, told where (as near as the one who raised it knows).
func _alarm(by: OutlawBrain, at: Vector3, what: String) -> void:
	if state != State.ON or alarm_t >= 0.0:
		return
	alarm_t = t
	_note("the alarm: " + what)
	for b in brains:
		if is_instance_valid(b):
			b.hold.erase("warned")
	var p := player()
	if p == null:
		return
	if by != null and is_instance_valid(by):
		by.callout(&"spotted", p, at)
	for b in brains:
		if not is_instance_valid(b) or not b.body.physiology.alive:
			continue
		b.senses.note(p, at, 0.5 if b == by else tuning.heard_error)
		b.quiet_start = b != by  # one of them says it; the rest just go to it
		b.relations.provoke(p)
		_to_alarm_post(b)
		if b in rovers:
			_rover_alarm(b)


## The man outside: in, to his place at a window (his spec's `alarm_post`).
func _to_alarm_post(b: OutlawBrain) -> void:
	var m: Dictionary = specs.get(b.body.person_id, {})
	var alarm_post := String(m.get("alarm_post", ""))
	if alarm_post != "":
		var pt := Farmhouse.use_point(alarm_post)
		if not pt.is_empty():
			b.hold.post = pt[0]
			b.hold.look = pt[1]


func _on_exploded(at: Vector3, _kg: float) -> void:
	if state != State.ON:
		return
	var house := Farmhouse.of(get_tree())
	var centre := Farmhouse.at(Vector3(4.5, 1.0, 3.8))
	if house == null or at.distance_to(centre) > tuning.breach_reach:
		return
	breach_t = t
	if alarm_t < 0.0:
		_surprised(at)
		return
	_note("a blast at the house")
	_alarm(null, at, "the blast")
	# They turn to it, and a man goes to a spot with a line on the hole (HouseDefence).
	var p := player()
	for b in brains:
		if _able(b) and p:
			b.senses.note(p, at, 1.0)
	if defence:
		defence.breach(at)


## The surprise assault (issue #537, Sean): a stick set on a wall without them knowing, and the
## wall going up is the first they know of you. It's the alarm (the guard's clock starts here), but
## they're caught cold: dazed `caught_cold` s (OutlawBrain.stunned, on top of what the blast did to
## each), and nobody knows where you are, only where the blast was (HouseDefence turns them to the
## hole); nobody calls where you are (`HouseDefence.quiet`) till one of them sees you or you fire
## (`_found_step`).
func _surprised(at: Vector3) -> void:
	surprise_t = t
	alarm_t = t
	_pending = []  # what the blast itself did (hit them, broke timber) isn't them finding you
	_note("a blast at the house: the alarm, caught cold")
	_back_to_post()
	var p := player()
	for b in brains:
		if not is_instance_valid(b) or not b.body.physiology.alive:
			continue
		b.hold.erase("warned")
		_to_alarm_post(b)
		if p == null:
			continue
		b.senses.note(p, at, tuning.heard_error)
		b.caught_cold(p, tuning.caught_cold * _rng.randf_range(0.8, 1.2))
		if b in rovers:
			_rover_alarm(b)
	if defence:
		defence.quiet = true
		defence.breach(at)


func _able(b: OutlawBrain) -> bool:
	return is_instance_valid(b) and is_instance_valid(b.body) and b.body.physiology.alive and b.body.physiology.is_conscious() \
			and not b.body.limp and not b.mood in [OutlawBrain.Mood.SURRENDERED, OutlawBrain.Mood.FLEEING, OutlawBrain.Mood.DOWN, OutlawBrain.Mood.DEAD]


## Out of it: dead, down, given up, run off or gone.
func _out(b: OutlawBrain) -> bool:
	if not is_instance_valid(b) or not is_instance_valid(b.body) or not b.body.is_inside_tree():
		return true
	if not _able(b):
		return true
	return b.body.global_position.distance_to(Farmhouse.at(Vector3(4.5, 0.0, 3.8))) > 40.0


func men_out() -> int:
	return brains.filter(func(b: OutlawBrain) -> bool: return _out(b)).size()


# --- The house ----------------------------------------------------------------------------------

## In the house (its rooms, the lean-to's kitchen, the loft), in the world.
static func inside(p: Vector3) -> bool:
	var l := Farmhouse.origin().affine_inverse() * p
	if l.y < -0.5 or l.y > 8.0:
		return false
	return (l.x > 0.05 and l.x < 8.95 and l.z > 0.05 and l.z < 5.15) or (l.x > 0.05 and l.x < 5.55 and l.z > 5.15 and l.z < 7.55)


## In the bedroom (the guard's room).
static func inside_bedroom(p: Vector3) -> bool:
	var l := Farmhouse.origin().affine_inverse() * p
	return l.y > -0.5 and l.y < 3.0 and l.x > 5.65 and l.x < 8.95 and l.z > 0.1 and l.z < 5.1


## Clear of the house by `m` (its walls, the lean-to's).
static func clear_of_house(p: Vector3, m: float) -> bool:
	var l := Farmhouse.origin().affine_inverse() * p
	var main := l.x < -m or l.x > 9.0 + m or l.z < -m or l.z > 5.2 + m
	var lean := l.x < -m or l.x > 5.6 + m or l.z < 5.2 - m or l.z > 7.6 + m
	return main and lean


# --- Each tick -------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			_offer(delta)
			_idle_t += delta
			if _holding and _idle_t > 600.0:
				_holding = false
				var town := _town()
				if town:
					town.hold_gang = false
		State.TELLING:
			_telling(delta)
		State.ON:
			t += delta
			if not _pending.is_empty():
				var a := _pending
				_pending = []
				_alarm(a[0], a[1], a[2])
			_idle_talk(delta)
			_beat_step(delta)
			_rovers_step()
			_warning_step()
			_rancher_calls(delta)
			if _looking != null and t > float(_looking_post.get("until", INF)):
				_back_to_post()
			_found_step()
			_guard_step()
			_rescue_step(delta)
			_check_end()
		State.LOST:
			# Enter or Start (not ui_accept: Space and A are the jump, #668; Back + Start is the look panel)
			if Input.is_action_just_pressed(&"mission_retry") and not Input.is_action_pressed(&"debug_overlay"):
				retry()


func _guard_step() -> void:
	if guard == null or not _able(guard) or hostage == null or not is_instance_valid(hostage) or not hostage.physiology.alive:
		return
	if alarm_t < 0.0:
		return
	var others := brains.filter(func(b: OutlawBrain) -> bool: return b != guard)
	var down := others.filter(func(b: OutlawBrain) -> bool: return _out(b)).size()
	var last := down >= others.size()
	var p := player()
	var player_in := p != null and inside(p.global_position)
	var had_enough := last or t - alarm_t >= tuning.shoot_after_alarm
	if threat_t < 0.0 and (last or down >= tuning.bad_fight_down or (player_in and had_enough)):
		threat_t = t
		guard.menace = hostage
		_note("the guard puts his gun on the rancher" + (" (the last man)" if last else ""))
	# His last word: once you're in the house and he's had enough, he tells you (again) and gives you
	# `threat_seconds` from then, not from when he first drew on him (the blast that took two of
	# his friends): back out of the house and the count starts over.
	if threat_t >= 0.0 and execute_t < 0.0:
		if player_in and had_enough:
			if ultimatum_t < 0.0:
				ultimatum_t = t
				if t - threat_t > 0.5:
					guard.warn_again()
				_note("the guard's last word")
		elif ultimatum_t >= 0.0:
			ultimatum_t = -1.0
			_note("you backed off")
	if ultimatum_t >= 0.0 and execute_t < 0.0 and t - ultimatum_t >= tuning.threat_seconds:
		execute_t = t
		guard.menace_shots = tuning.execute_shots
		guard.menace_fire = true
		_note("the guard shoots the rancher")


## After a surprise: found once one of them sees you or you fire (the scripted runs: how long they
## were lost); then they call where you are again.
func _found_step() -> void:
	if surprise_t < 0.0 or found_t >= 0.0:
		return
	var p := player()
	var by := ""
	if _last_shooter == p and _last_shot_t > surprise_t:
		by = "you fired"
	for b in brains:
		if by == "" and _able(b) and b.senses and b.senses.sees(p):
			by = "%s sees you" % b.body.name
	if by != "":
		found_t = t
		_note("found: " + by)
		if defence:
			defence.quiet = false


## Before the alarm: a word now and then from a man at his post.
func _idle_talk(delta: float) -> void:
	if alarm_t >= 0.0 or brains.is_empty():
		return
	_idle_in -= delta
	if _idle_in > 0.0:
		return
	_idle_in = _rng.randf_range(18.0, 40.0)
	var b: OutlawBrain = brains[_rng.randi() % brains.size()]
	if not _able(b) or b.mood != OutlawBrain.Mood.CALM:
		return
	var said: Array = IDLE.get(b.body.person_id, [])
	if not said.is_empty():
		Speech.say(b.body, said[_rng.randi() % said.size()], {"tier": Speech.Tier.AMBIENT, "key": "farm.idle"})  # heard as speech (DeedWatch)


## You in the house and him still tied and awake: he calls out where he is now and then (a
## blast's dust, the fight: you'd not know otherwise).
var _call_t := 0.0


func _rancher_calls(delta: float) -> void:
	_call_t -= delta
	if _call_t > 0.0 or hostage_brain == null or not is_instance_valid(hostage) or not hostage_brain.tied:
		return
	if not hostage.physiology.alive or not hostage.physiology.is_conscious():
		return
	var p := player()
	if p and inside(p.global_position):
		_call_t = 7.0
		hostage_brain.say(&"help")


## Where the rancher is (his chest: knocked down, out cold, his body's root can be a way off).
func hostage_at() -> Vector3:
	var chest := hostage.parts.get(&"chest") as Node3D if hostage.parts else null
	return chest.global_position if chest else hostage.global_position


## E is for the rancher by him: held, it cuts him loose; out cold and loose, held, you drag him
## by the collar.
## "Ride there" (#1120): not while it's on (the gang has the rancher; you're in it).
func ride_refusal(_p: Player) -> String:
	return "Not now: the gang has the rancher at the farmhouse." if state == State.ON else ""


func claims_use(p: Player) -> bool:
	if state != State.ON or hostage_brain == null or not is_instance_valid(hostage) or not hostage.physiology.alive:
		return false
	if not (hostage_brain.tied or hostage.limp):
		return false
	# By any of him in reach (out cold he may lie anyhow: his head under the boards, his legs by you).
	for part: StringName in [&"chest", &"pelvis", &"head", &"thigh_l", &"thigh_r"]:
		var n := hostage.parts.get(part) as Node3D if hostage.parts else null
		if n == null:
			continue
		var at := n.global_position
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= tuning.free_reach \
				and absf(p.global_position.y + 0.9 - at.y) < 1.7:
			return true
	return false


func _rescue_step(delta: float) -> void:
	var p := player()
	if p == null or not claims_use(p):
		_free_hold = 0.0
		if hostage != null and is_instance_valid(hostage) and hostage.dragged_by == p:
			hostage.dragged_by = null
		return
	_prompt -= delta
	if not hostage_brain.tied:
		# Loose and out cold: by the collar while E's held, backing out with him.
		if Input.is_action_pressed(&"interact"):
			hostage.dragged_by = p
			var back := p.global_basis.z
			back.y = 0.0
			hostage.drag_toward(p.global_position + back.normalized() * 0.2 + Vector3.UP * 0.4, delta)
			if _prompt <= 0.0:
				_prompt = 0.5
				_say("Dragging him...", 0.6)
		else:
			hostage.dragged_by = null
			if _prompt <= 0.0:
				_prompt = 0.5
				_say("He's out cold. Hold E to drag him", 0.6)
		return
	if Input.is_action_pressed(&"interact"):
		_free_hold += delta
		if _prompt <= 0.0:
			_prompt = 0.5
			_say("Cutting the ropes...", 0.6)
		if _free_hold >= tuning.free_hold:
			_free_hold = 0.0
			hostage_brain.free_by(p)
	else:
		_free_hold = 0.0
		if _prompt <= 0.0:
			_prompt = 0.5
			_say("Hold E to cut him loose", 0.6)


func _check_end() -> void:
	var p := player()
	if p and not p.wounds.physiology.is_conscious():
		_lose(&"you_down", tuning_line("lost_you"))
		return
	if hostage == null or not is_instance_valid(hostage):
		return
	if hostage_brain.tied or not hostage.physiology.alive:
		return
	if not clear_of_house(hostage.global_position, tuning.safe_from_house):
		return
	# Nobody still fighting: no man still in it who knows where you are (one holed up in the house
	# who's lost you this long isn't: you've got the rancher clear of him). Or he's well away (out of
	# their reach: whoever's left in the house can have it).
	var away := hostage.global_position.distance_to(Farmhouse.at(Vector3(4.5, 0.0, 3.8))) > tuning.safe_away
	for b in brains:
		if not away and not _out(b) and b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING] and b.senses.since_known(p) < 10.0:
			return
	state = State.WON
	end_t = t
	outcome = &"won"
	_note("won")
	hostage_brain.safe = true
	hostage_brain.say(&"safe")
	_say(tuning_line("won"), 10.0, true)


func _hostage_died() -> void:
	if state == State.ON:
		_lose(&"hostage_dead", tuning_line("lost_hostage"))


func _lose(what: StringName, line: String) -> void:
	state = State.LOST
	end_t = t
	outcome = what
	why = line
	_note("lost: %s" % what)
	_say(line + "  (Enter: try again)", 12.0, true)
	_hold_line.call_deferred(line)


## The line stays up (over the doctor's waking words) till you take it.
func _hold_line(line: String) -> void:
	for i in 40:
		await get_tree().create_timer(1.0).timeout
		if state != State.LOST:
			return
		_say(line + "  (Enter: try again)", 1.5, true)


## Again from the start: the game started over (GameReset.retry: the story as it was when the
## mission began), the mission on from the edge of town.
func retry() -> void:
	start_on_load = true
	GameReset.retry(get_tree(), "the farmhouse's retry")


# --- The blacksmith tells you -------------------------------------------------------------------

## Walk up to the blacksmith by the livery before the gang's come into town, and he tells you. In
## the valley: come within VALLEY_REACH of the widow's and it's on (the gang's there before you).
func _offer(_delta: float) -> void:
	if Engine.get_physics_frames() % 15 != 0:
		return
	var town := _town()
	var p := player()
	if town == null and p != null and Farmhouse.in_valley():
		if p.global_position.distance_to(Farmhouse.at(Farmhouse.MIDDLE)) < VALLEY_REACH:
			begin(false)
		return
	if town == null or p == null or town.blacksmith == null or not is_instance_valid(town.blacksmith):
		return
	var b := town.blacksmith
	if not b.physiology.alive or not b.physiology.is_conscious() or town.gang_came():
		return
	var d := p.global_position.distance_to(b.global_position)
	if d < 14.0 and not _hailed:
		# He's been watching for someone: he calls you over.
		_hailed = true
		Speech.say(b, "You there! A word, mister. Over here.", {"tier": Speech.Tier.SCENE, "key": "farm.hail"})
	if d > 3.0:
		return
	state = State.TELLING
	_tell_t = 0.0
	Speech.say(b, "You're the one with the spring claim? Listen. They've got the rancher out at his place, east along the road.", {"tier": Speech.Tier.SCENE, "key": "farm.tell"})


func _telling(delta: float) -> void:
	var town := _town()
	var b: HumanBody = town.blacksmith if town else null
	_tell_t += delta
	if b and is_instance_valid(b):
		var p := player()
		if p:
			b.face(p.global_position + Vector3.UP * 1.5)
	if _tell_t >= 5.0 and _tell_t - delta < 5.0 and b and is_instance_valid(b):
		Speech.say(b, "Brody's bunch. Sheriff's in no shape to go. If you're going, go now, before they do for him.", {"tier": Speech.Tier.SCENE, "key": "farm.tell"})
	if _tell_t >= 10.0:
		state = State.IDLE
		begin(false)


# --- Telling ------------------------------------------------------------------------------------

func _say(text: String, seconds: float, hold := false) -> void:
	var p := player()
	if p and p.wounds and text != "":
		p.wounds.say(text, seconds, hold)


func _note(what: String) -> void:
	timeline.append([snappedf(t, 0.01), what])


## What it came to (the scripted runs, the bridge's `farm_state`).
func result() -> Dictionary:
	var out := {"state": State.keys()[state], "outcome": String(outcome), "t": snappedf(t, 0.01),
			"alarm": snappedf(alarm_t, 0.01), "breach": snappedf(breach_t, 0.01), "surprise": snappedf(surprise_t, 0.01), "found": snappedf(found_t, 0.01), "threat": snappedf(threat_t, 0.01),
			"executed": snappedf(execute_t, 0.01), "freed": snappedf(freed_t, 0.01), "end": snappedf(end_t, 0.01),
			"men_out": men_out(), "men": brains.size(), "timeline": timeline,
			"shots_out": shots_out, "shots_men": shots_men, "quits": quits, "rover_found": rover_found,
			"rovers": rovers.map(func(b: OutlawBrain) -> String: return String(b.body.person_id) if is_instance_valid(b) and is_instance_valid(b.body) else "")}
	out.hostage_alive = hostage != null and is_instance_valid(hostage) and hostage.physiology.alive
	var p := player()
	out.player_down = p != null and not p.wounds.physiology.is_conscious()
	if p:
		out.player_how = p.wounds.physiology.describe()
	var ms := []
	for b in brains:
		if not is_instance_valid(b) or not is_instance_valid(b.body):
			ms.append({"gone": true})
			continue
		ms.append({"id": String(b.body.person_id), "mood": OutlawBrain.Mood.keys()[b.mood], "alive": b.body.physiology.alive,
				"tactic": OutlawBrain.Tactic.keys()[b.tactic], "inside": inside(b.body.global_position),
				"order": String(b.order.get("id", "")), "at": HouseDefence.place_of(b.body.global_position),
				"stunned": snappedf(b.stunned, 0.1), "stance": Relations.Stance.keys()[b.relations.stance(p)] if p else "", "decision": b.decision, "knows": snappedf(minf(b.senses.since_known(p), 999.0), 0.1) if p and b.senses else 999.0})
	out.where = defence.where if defence else ""
	out.men_state = ms
	return out
