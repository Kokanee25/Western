class_name MannersAct
extends RefCounted
## What a man's body does about a broken manner (#1274, TownManners): soon after, by his own walk and
## hands, seen if you watch; nothing teleports. One at a time a man; trouble (a fright, a fight in the
## room, a scene taking him) and it's dropped where it is, and he goes back to his post.
## - **stand_over** (Earl, his chair taken): he walks up beside it and stands over whoever's in it, looking
##   down at him; every `wait_s` a word; up out of it, he has his chair back. Given up after `give_up_s`.
## - **guard** (the drifter, Earl's chair after Earl): up from his own chair, round to the back of Earl's,
##   a hand on its back for `guard_s`, back to his seat.
## - **carry_back** (a chair knocked over: its regular, else the barkeep): to where it lies, both hands to
##   it, lifted and carried back to where it stood, set down standing there (KitProp.rebuild: whole, it's
##   a chair again). **carry_out** (the room's furniture broken): the biggest piece carried out the door
##   and put down on the porch.
## - **wipe** (the barkeep, mud tracked in): round the bar to the worst of the prints near where you
##   walked, bent to the boards with his cloth (FloorMarks.take), print by print, `wipe_n` of them.
## - **crowd** (a man's spot at the bar taken): he walks in close beside you (`crowd_m`) and waits; still
##   there after `shove_s`, a hothead (`shove`) shoves you out of it (both hands, a push, a `shove` deed);
##   a mild man turns his shoulder and stands where he is.
## - **put_out** (the barkeep, a man told out of the house for fighting, #2206): round the bar and up to him
##   wherever he's gone in the room (`out_m`), a word there; still in the room `out_wait_s` on, both hands and a
##   shove towards the door (out of a chair first), and after him again; over once he's out of the room, or
##   given up after `out_give_s` with him no nearer the door. The room's trouble doesn't stop it (it's the trouble's answer); real fear does.

var manners: TownManners
var kind := ""
var man: HumanBody
var brain: CivilianBrain
var actor: Node3D
var r: Dictionary
var a: Dictionary
var info: Dictionary
var ok := false
var t := 0.0
var phase := &"go"
var _goal := Vector3.INF
var _walked := 0.0
var _stuck := 0.0
var _side := 0
var _goal_detour := Vector3.INF
var _detour_t := 0.0
var _route: Array[Vector3] = []
var _route_to := Vector3.INF
var _ways := false
var _best_d := INF
## How it ended (TownManners.ended, for the report and tests): done, gave up, trouble, down.
var why := ""
var _said := 0.0
var _pieces: Array[RigidBody3D] = []
var _layers := {}
var _prints: Array[Vector3] = []
var _chair: KitProp


func _init(m: TownManners, k: String, who: HumanBody, by: Node3D, row: Dictionary, ans: Dictionary, inf: Dictionary) -> void:
	manners = m
	kind = k
	man = who
	actor = by
	r = row
	a = ans
	info = inf
	brain = TownManners._brain(man)
	if brain == null or brain.held:
		return
	_chair = info.get("chair") as KitProp
	match kind:
		"stand_over", "guard":
			ok = _chair != null
		"carry_back", "carry_out":
			ok = _chair != null and not _chair.rubble.is_empty()
		"wipe":
			_prints = _find_prints()
			ok = not _prints.is_empty()
		"crowd":
			ok = info.has("spot")
		"set_drink":
			ok = manners.folk.service != null and actor != null
		"put_out":
			ok = actor != null and manners.folk.room != null
	if not ok:
		return
	brain.held = true
	brain.set_meta(&"manners", kind)
	brain.cut_bit()
	for c: RefCounted in brain.chores:
		if c is SitChore and _chair_of(c as SitChore) != null and (c as SitChore).chair.seated == man:
			Seating.stand_up(man, (c as SitChore).chair)
	_goal = _first_goal()


func _n(k: String, dflt: float) -> float:
	return float(manners.d.get(k, dflt))


static func _chair_of(c: SitChore) -> KitProp:
	return c.chair if c.chair != null and is_instance_valid(c.chair) else null


func describe() -> String:
	if kind == "put_out":
		return "%s %s %s %.1f goal %s via %s shoves %d" % [man.person_id if is_instance_valid(man) else &"?", kind, phase, t,
				_goal.snappedf(0.1), _via.map(func(p: Vector3) -> Vector3: return p.snappedf(0.1)), shoves]
	return "%s %s %s %.1f" % [man.person_id if is_instance_valid(man) else &"?", kind, phase, t]


## Each tick: false once it's over (he's let go).
func step(delta: float) -> bool:
	t += delta
	if not is_instance_valid(man) or not man.physiology.is_conscious() or man.limp or brain == null:
		why = "down"
		_end()
		return false
	if _trouble():
		why = "trouble"
		_end()
		return false
	var going := true
	match kind:
		"stand_over":
			going = _stand_over(delta)
		"guard":
			going = _guard(delta)
		"carry_back", "carry_out":
			going = _carry(delta)
		"wipe":
			going = _wipe(delta)
		"crowd":
			going = _crowd(delta)
		"put_out":
			going = _put_out(delta)
		"set_drink":
			going = _set_drink(delta)
	if not going:
		if why == "":
			why = "gave up" if _walked > _n("walk_give_s", 25.0) else "done"
		_end()
	return going


func _trouble() -> bool:
	var room := manners.folk.room
	if kind == "put_out":
		# (#2230: your gun on him as he comes: his hands go up, and he's his own brain's again.)
		return brain.fear > _n("out_fear", 0.7) or actor is Player and brain.gives_up_to(actor)
	# (The room's trouble: not his own shove's, `shoved`.)
	if brain.fear > 0.3 or (room != null and room.since_trouble < 3.0 and not info.get("shoved", false)):
		return true
	return _chair != null and is_instance_valid(_chair) and not SceneHold.live.is_empty() and SceneHold.chair_held(_chair, man)


func _end() -> void:
	_drop_pieces()
	if brain != null and is_instance_valid(brain) and brain.has_meta(&"manners"):
		brain.remove_meta(&"manners")
		brain.held = false
		brain.returning = true
	if is_instance_valid(man):
		man.set_pose(&"stand")
	ok = false


## Walk to `_goal`: true there. Caught, a sidestep one way then the other; past `walk_give_s` it's given up.
func _walk(delta: float, near := 0.15) -> int:
	var was := man.global_position
	var flat := _goal - was
	flat.y = 0.0
	if flat.length() <= near:
		return 1
	# By the town's ways, as his walk home goes (FireFlight.route): a route for each new goal, its points walked
	# in turn, the last the goal. Its straight line can be "clear" over a counter's top: no nearer in
	# `stall_s` and he takes the ways (the named place nearest the goal, then the goal), then sidesteps.
	if _route_to != _goal:
		_route_to = _goal
		_ways = false
		_route = FireFlight.route(brain._places(), man, _goal) if brain._places() != null else [_goal] as Array[Vector3]
		_best_d = INF
	while _route.size() > 1 and Vector2(_route[0].x - was.x, _route[0].z - was.z).length() < 0.35:
		_route.pop_front()
		_best_d = INF
	var to := _route[0] if not _route.is_empty() else _goal
	man.set_pose(&"stand")
	_walked += delta
	if _walked > _n("walk_give_s", 25.0):
		return -1
	if _goal_detour != Vector3.INF:
		_detour_t += delta
		if man.walk_to(_goal_detour, brain.walk_speed, delta) or _detour_t > _n("detour_s", 1.5):
			_goal_detour = Vector3.INF
			_best_d = INF
		return 0
	man.walk_to(to, brain.walk_speed, delta)
	var d := Vector2(to.x - was.x, to.z - was.z).length()
	if d < _best_d - 0.25:
		_best_d = d
		_stuck = 0.0
	else:
		_stuck += delta
	if _stuck > _n("stall_s", 1.5):
		_stuck = 0.0
		_best_d = INF
		if not _ways and _ways_route():
			return 0
		_side += 1
		var fl := to - was
		fl.y = 0.0
		var side := Vector3(-fl.z, 0.0, fl.x).normalized() * (1.0 if _side % 2 == 1 else -1.0)
		_goal_detour = was + side * 0.8
		_detour_t = 0.0
	return 0


## The way by the town's named places: to the one nearest the goal on its floor, then the goal. False if none.
func _ways_route() -> bool:
	_ways = true
	var pl := brain._places()
	if pl == null:
		return false
	var best := &""
	var best_d := 6.0
	for n: StringName in pl.points:
		var at: Vector3 = pl.points[n]
		var dd := Vector2(at.x - _goal.x, at.z - _goal.z).length()
		if absf(at.y - _goal.y) < 0.6 and dd < best_d:
			best_d = dd
			best = n
	if best == &"":
		return false
	var via := pl.route(World.space(man), man.global_position, best, FireFlight.exclude(man))
	if via.is_empty():
		return false
	via.append(_goal)
	_route = via
	return true


func _first_goal() -> Vector3:
	match kind:
		"stand_over":
			# Beside his chair, half a pace out from it on the side nearest him.
			var c := _chair.global_position
			var side := _chair.global_basis.x
			side.y = 0.0
			side = side.normalized()
			if (man.global_position - c).dot(side) < 0.0:
				side = -side
			return c + side * 0.75 + _chair.global_basis.z.normalized() * 0.2
		"guard":
			# Behind it, its back between him and the table.
			var back := -_chair.global_basis.z
			back.y = 0.0
			return _chair.global_position + back.normalized() * 0.65
		"carry_back", "carry_out":
			return _biggest().global_position if _biggest() != null else _chair.global_position
		"wipe":
			return _prints[0]
		"crowd":
			var at: Vector3 = info.spot
			var to := man.global_position - at
			to.y = 0.0
			return at + (to.normalized() if to.length() > 0.1 else Vector3.RIGHT) * _n("crowd_m", 0.6)
	return man.global_position


func _look_at(p: Vector3) -> void:
	man.face(p)
	var life := man.get_node_or_null(^"FaceLife") as FaceLife
	if life != null:
		life.attend_to(p)


func _say(id: String) -> void:
	if not brain.may_speak():
		return
	var seed := TownScript.seed_of(String(man.person_id), "%s:%d" % [id, int(t)])
	var text := TownScript.pick([id], seed, {})
	var barks: TownBarks = manners.folk.barks if manners.folk != null else null
	if barks != null:  # nobody hears the same words twice in a town day (#1426)
		text = barks.words_said(String(man.person_id), id, seed, manners.folk.town_day())
	if text != "":
		brain.say_line(text, {"tier": Speech.Tier.PLAYER, "key": id, "to": actor})
		manners.folk.heard.append([String(man.person_id), id, text])


# --- stand_over -------------------------------------------------------------------------------------------

func _stand_over(delta: float) -> bool:
	if not is_instance_valid(_chair) or _chair.loose or _chair.seated != actor:
		return false  # up out of it (or it's gone): his chair's his again
	if phase == &"go":
		var w := _walk(delta, 0.4)
		if w < 0 and man.global_position.distance_to(_chair.global_position) > 1.4:
			return false
		if w != 0 or _stuck > 0.5 and man.global_position.distance_to(_chair.global_position) < 1.4:
			phase = &"over"  # (there, or as near as the table lets him)
			_said = 0.0
			if String(a.get("line", "")) != "":
				_say(String(a.line))
				manners.folk.heard.append([String(man.person_id), String(a.line), ""])
		return true
	_look_at(actor.global_position + Vector3.UP * 1.1)
	man.set_pose(&"stand")
	_said += delta
	if _said >= _n("wait_s", 14.0):
		_said = 0.0
		_say("manners.earls_chair.wait")
	return t < _n("give_up_s", 120.0)


# --- guard ------------------------------------------------------------------------------------------------

func _guard(delta: float) -> bool:
	if not is_instance_valid(_chair) or _chair.loose:
		return false
	if phase == &"go":
		var w := _walk(delta, 0.25)
		if w < 0:
			return false
		if w == 1:
			phase = &"hand"
			t = 0.0
		return true
	# A hand on its back rail (its top member's middle), his eyes on whoever's in it.
	var top := _chair.global_position + Vector3.UP * 0.95 - _chair.global_basis.z.normalized() * 0.2
	man.reach_to("r", top, Vector3.UP, clampf(t / 0.6, 0.0, 1.0))
	var s: Node = _chair.seated
	_look_at((s as Node3D).global_position + Vector3.UP * 1.1 if s is Node3D else top)
	return t < _n("guard_s", 6.0)


# --- carry_back / carry_out ----------------------------------------------------------------------------------

func _biggest() -> RigidBody3D:
	var best: RigidBody3D = null
	for rb: Variant in _chair.rubble:
		if is_instance_valid(rb) and rb is RigidBody3D and (best == null or (rb as RigidBody3D).mass > best.mass):
			best = rb
	return best


func _carry(delta: float) -> bool:
	if not is_instance_valid(_chair):
		return false
	match phase:
		&"go":
			if not _chair.loose:
				return false  # stood again (someone's put it back)
			var w := _walk(delta, 0.7)
			if w < 0:
				return false
			if w == 1:
				phase = &"lift"
				t = 0.0
			return true
		&"lift":
			var p := _biggest()
			if p == null:
				return false
			_look_at(p.global_position)
			man.reach_to("l", p.global_position + man.global_basis.x * -0.15, Vector3.UP, clampf(t / 0.8, 0.0, 1.0))
			man.reach_to("r", p.global_position + man.global_basis.x * 0.15, Vector3.UP, clampf(t / 0.8, 0.0, 1.0))
			if t >= 1.0:
				_take_up()
				phase = &"carry"
				t = 0.0
				_walked = 0.0
				_goal = _home_point() if kind == "carry_back" else manners.folk.roster.door(&"saloon")
			return true
		&"carry":
			_hold_pieces()
			var w := _walk(delta, 0.6 if kind == "carry_back" else 0.4)
			if w < 0:
				_drop_pieces()
				return false
			if w == 1:
				phase = &"down"
				t = 0.0
			return true
		&"down":
			_hold_pieces()
			if t >= 0.8:
				if kind == "carry_back":
					_stand_chair()
				else:
					_drop_pieces()
				return false
			return true
	return false


func _home_point() -> Vector3:
	var home: Transform3D = info.get("home", _chair.global_transform)
	var to := man.global_position - home.origin
	to.y = 0.0
	return home.origin + (to.normalized() if to.length() > 0.1 else -home.basis.z) * 0.6


## The pieces up in his hands: out of the physics' way (no collision) while he has them.
func _take_up() -> void:
	_pieces.clear()
	if kind == "carry_back":
		for rb: Variant in _chair.rubble:
			if is_instance_valid(rb) and rb is RigidBody3D:
				_pieces.append(rb)
	else:
		var b := _biggest()
		if b != null:
			_pieces.append(b)
	for p: RigidBody3D in _pieces:
		_layers[p.get_instance_id()] = [p.collision_layer, p.collision_mask]
		p.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		p.freeze = true
		p.collision_layer = 0
		p.collision_mask = 0
	var kg := 0.0
	for p: RigidBody3D in _pieces:
		kg += p.mass
	man.burden.carry(kg, &"front")  # leaned into (#1697)


## Each tick he carries them: before him at his hands' height, upright, his hands on them.
func _hold_pieces() -> void:
	if _pieces.is_empty():
		return
	var fwd := -man.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var at := man.global_position + fwd * 0.45 + Vector3.UP * 0.55
	var first := _pieces[0]
	if not is_instance_valid(first):
		return
	var off := at - first.global_position
	for p: RigidBody3D in _pieces:
		if is_instance_valid(p):
			p.global_position += off
	man.reach_to("l", at + man.global_basis.x * -0.2 + Vector3.UP * 0.2, Vector3.UP, 1.0)
	man.reach_to("r", at + man.global_basis.x * 0.2 + Vector3.UP * 0.2, Vector3.UP, 1.0)


func _drop_pieces() -> void:
	if is_instance_valid(man):  # (#1752: put away mid-act, the clock jumped past his day's block)
		man.burden.drop()
	for p: RigidBody3D in _pieces:
		if not is_instance_valid(p):
			continue
		var l: Array = _layers.get(p.get_instance_id(), [p.collision_layer, p.collision_mask])
		p.collision_layer = int(l[0])
		p.collision_mask = int(l[1])
		p.freeze = false
		p.sleeping = false
	_pieces.clear()


## Set down where it stood, standing: the loose pieces gone into it, the chair built again there.
func _stand_chair() -> void:
	var home: Transform3D = info.get("home", _chair.global_transform)
	man.burden.drop()
	for p: RigidBody3D in _pieces:
		if is_instance_valid(p):
			p.queue_free()
	_pieces.clear()
	for rb: Variant in _chair.rubble:
		if is_instance_valid(rb):
			(rb as Node).queue_free()
	_chair.rubble.clear()
	_chair.global_transform = home
	_chair.rebuild()
	_chair.wake()


# --- wipe ---------------------------------------------------------------------------------------------------

## The worst prints near where the walker's been: FloorMarks' cells with dirt within 3 m of him, the
## dirtiest `wipe_n`, nearest the bar first.
func _find_prints() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var marks := FloorMarks.find(man.get_tree())
	if marks == null:
		return out
	var at := actor.global_position
	var best: Array = []
	for k: Vector3i in marks.cells:
		var c: Dictionary = marks.cells[k]
		if float(c.get("dirt", 0.0)) < _n("print_g", 2.0):
			continue
		var p := marks.centre(k)
		p.y = float(c.y)
		if p.distance_to(at) > 3.0 or manners.folk.room != null and not manners.folk.room.inside(p):
			continue
		best.append([float(c.dirt), p])
	best.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	for x: Array in best.slice(0, int(_n("wipe_n", 3.0))):
		out.append(x[1])
	return out


func _wipe(delta: float) -> bool:
	if _prints.is_empty():
		return false
	match phase:
		&"go":
			var w := _walk(delta, 0.55)
			if w < 0:
				return false
			if w == 1:
				phase = &"wipe"
				t = 0.0
			return true
		&"wipe":
			var p := _prints[0]
			_look_at(p)
			man.set_pose(&"crouch")
			man.reach_to("r", p + Vector3.UP * 0.02 + man.global_basis.x * 0.1 * sin(t * 9.0), Vector3.UP, clampf(t / 0.5, 0.0, 1.0))
			var marks := FloorMarks.find(man.get_tree())
			if marks != null:
				marks.take(p, 0.3, 0.6 * delta)
			if t >= _n("wipe_s", 2.5):
				_prints.pop_front()
				if _prints.is_empty():
					return false
				_goal = _prints[0]
				_walked = 0.0
				phase = &"go"
			return true
	return false


# --- crowd -------------------------------------------------------------------------------------------------

func _crowd(delta: float) -> bool:
	var at: Vector3 = info.spot
	if not is_instance_valid(actor) or Vector2(actor.global_position.x - at.x, actor.global_position.z - at.z).length() > 0.6:
		return false  # out of his spot: it's his again
	match phase:
		&"go":
			var w := _walk(delta, 0.15)
			if w < 0:
				return false
			if w == 1:
				phase = &"close"
				t = 0.0
			return true
		&"close":
			_look_at(actor.global_position + Vector3.UP * 1.5)
			man.set_pose(&"stand")
			if t < _n("shove_s", 8.0):
				return true
			if bool(a.get("shove", false)):
				phase = &"shove"
				t = 0.0
				return true
			brain.held = false  # (to show it: a turned shoulder)
			brain.remove_meta(&"manners")
			brain.show_regard(&"turn", actor)
			return false
		&"shove":
			var chest := actor.global_position + Vector3.UP * 1.25
			var k := clampf(t / 0.35, 0.0, 1.0)
			man.reach_to("l", chest + man.global_basis.x * -0.15, -man.global_basis.z, k)
			man.reach_to("r", chest + man.global_basis.x * 0.15, -man.global_basis.z, k)
			if t >= 0.35 and not info.get("shoved", false):
				info["shoved"] = true
				# Aside, out of his spot along the bar (straight away from him, you'd go into the counter).
				var dir := actor.global_position - man.global_position
				dir.y = 0.0
				var to_bar: Vector3 = (info.get("faces", at) as Vector3) - at
				to_bar.y = 0.0
				if to_bar.length() > 0.05:
					to_bar = to_bar.normalized()
					var along := Vector3(-to_bar.z, 0.0, to_bar.x)
					dir = along * (1.0 if dir.dot(along) >= 0.0 else -1.0) - to_bar * 0.3
				dir = dir.normalized()
				if actor is Player:
					(actor as Player).pushed(dir * _n("shove_mps", 3.0))
				elif actor is HumanBody:
					(actor as HumanBody).take_push(chest, dir, 80.0 * _n("shove_mps", 3.0), 0.0, man)
				Events.deed.emit(man, &"shove", actor, man.global_position)
				_say("manners.bar_spot.shove")
			return t < 1.2
	return false


# --- put_out -----------------------------------------------------------------------------------------------

var _all := 0.0
## Shoves given (the report's, the tests').
var shoves := 0


## Where a man put out is shoved: along the town's ways from where he stands to the room's door (the place
## `saloon`), its first point a pace or more off; no places, away from the man shoving.
func _door_dir() -> Vector3:
	var pl := brain._places()
	var from := actor.global_position
	var dir := from - man.global_position
	if pl != null and pl.points.has(&"saloon"):
		var door: Vector3 = pl.points[&"saloon"]
		dir = door - from
		# (Asked for him, from where he stands: his own body's out of the sweep, as the shover's is.)
		var skip := FireFlight.exclude(man)
		if actor is CollisionObject3D:
			skip.append((actor as CollisionObject3D).get_rid())
		var via: Array = pl.route_to_point(World.space(man), from, door, skip)
		for p: Vector3 in via:
			if Vector2(p.x - from.x, p.z - from.z).length() > 0.8:
				dir = p - from
				break
		_via = via
		_left = 0.0
		var at := from
		for p: Vector3 in via:
			_left += Vector2(p.x - at.x, p.z - at.z).length()
			at = p
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.05 else -man.global_basis.z


var _stood_for := Vector3.INF
var _via: Array = []
## Metres still to go to the door by the ways, and the least it's come to (`_put_out`).
var _left := INF
var _least := INF


## Where he stands to put the man out: a pace (`out_m`) from him, behind him as the door lies (the shove's
## then towards it), else the nearest clear floor round from there (45 degrees a time, either way), else his own
## side (at the rail, behind him is the counter's top: he walked at it for `walk_give_s` and gave up).
func _stand_by() -> Vector3:
	var at := actor.global_position
	var own := man.global_position - at
	own.y = 0.0
	var skip := FireFlight.exclude(man)
	if actor is CollisionObject3D:
		skip.append((actor as CollisionObject3D).get_rid())
	var mine := man.get_node_or_null(^"Blocker") as CollisionObject3D
	if mine != null:
		skip.append(mine.get_rid())  # (his own standing body: beside you already, no spot by you ever looked clear, #2230)
	var ball := SphereShape3D.new()
	ball.radius = 0.25
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.exclude = skip
	q.collision_mask = Layers.WORLD | Layers.PEOPLE  # (what stops a walk: the room and the men in it)
	var behind := -_door_dir()
	for deg: float in [0.0, 45.0, -45.0, 90.0, -90.0]:
		var p := at + behind.rotated(Vector3.UP, deg_to_rad(deg)) * _n("out_m", 0.75)
		q.transform = Transform3D(Basis(), p + Vector3.UP * 0.8)
		if manners.folk.room.inside(p) and World.space(man).intersect_shape(q, 1).is_empty():
			return p
	return at + (own.normalized() if own.length() > 0.1 else Vector3.FORWARD) * _n("out_m", 0.75)


func _put_out(delta: float) -> bool:
	var room := manners.folk.room
	if not is_instance_valid(actor) or room == null or not room.inside(actor.global_position):
		why = "out"
		return false  # he's gone: that's all that was asked
	if actor is Player and TownManners.floored(actor as Player):
		why = "floored"
		return false  # (put on the floor by a man's fists, #2231: nobody shoves a man who's out)
	_all += delta
	# (Getting nowhere's what he gives up at: he'd let you be a step short of the door, a man coming in having held you up, #2286.)
	if _left < _least - 1.0:
		_least = _left
		_all = 0.0
	if _all > _n("out_give_s", 45.0):
		why = "gave up"
		return false
	var to := actor.global_position - man.global_position
	to.y = 0.0
	match phase:
		&"go":
			if _stood_for == Vector3.INF or _stood_for.distance_to(actor.global_position) > 0.5:
				_stood_for = actor.global_position
				_goal = _stand_by()
			var w := _walk(delta, 0.2)
			if w < 0:
				why = "gave up"
				return false
			# (Near enough, but not stood between you and the door: his shove would be into himself, #2230.)
			var near := to.length() < _n("out_m", 0.75) + 0.25 and (_door_dir().dot(-to.normalized()) <= 0.3 or _walked > 3.0)
			if w == 1 or near:
				phase = &"close"
				t = 0.0
				_say("manners.barred.go")
				if actor is Player and (actor as Player).give_way != null:
					(actor as Player).give_way.make_way(_door_dir(), man)  # (the room makes way: stepped aside by the shove)
			return true
		&"close":
			_look_at(actor.global_position + Vector3.UP * 1.5)
			man.set_pose(&"stand")
			if to.length() > _n("out_m", 0.75) + 0.9:
				phase = &"go"  # he's moved off: after him
				_walked = 0.0
				_stood_for = Vector3.INF
				return true
			if t >= (_n("out_wait_s", 4.0) if shoves == 0 else _n("out_next_s", 2.0)):
				phase = &"shove"
				t = 0.0
				info["pushed"] = false
			return true
		&"shove":
			var chest := actor.global_position + Vector3.UP * 1.25
			var k := clampf(t / 0.35, 0.0, 1.0)
			man.reach_to("l", chest + man.global_basis.x * -0.15, -man.global_basis.z, k)
			man.reach_to("r", chest + man.global_basis.x * 0.15, -man.global_basis.z, k)
			if t >= 0.35 and not info.get("pushed", false):
				info["pushed"] = true
				shoves += 1
				var dir := _door_dir()
				# Stood in the way of it himself (no clear floor behind you): past him, not into him.
				var at_him := man.global_position - actor.global_position
				at_him.y = 0.0
				at_him = at_him.normalized()
				if dir.dot(at_him) > 0.3:
					var past := dir - at_him * dir.dot(at_him)
					dir = past.normalized() if past.length() > 0.2 else Vector3(-at_him.z, 0.0, at_him.x)
				if actor is Player:
					var pl := actor as Player
					if pl.seat != null and pl.seat.seated():
						pl.seat.stand()
					pl.pushed(dir * _n("out_mps", 3.5))
				elif actor is HumanBody:
					var hb := actor as HumanBody  # (a man the house sees out itself: TownTrouble's `stay`; a shove's weight, PlayerShove's)
					hb.take_push(chest, dir, float(PlayerShove.knock(24.0, 3.0, hb._body_mass(), false).momentum), 0.0, man)
				Events.deed.emit(man, &"shove", actor, man.global_position)
				_say("manners.barred.shove")
			if t >= 1.2:
				phase = &"go"
				_walked = 0.0
				_stood_for = Vector3.INF
			return true
	return false


# --- set_drink -------------------------------------------------------------------------------------------

## The barkeep sets a glass before you unasked: where he stands, his hand down to the bar before you with it
## (as the room's `glass` bit), the glass there at the bottom of the reach (BarService.give_glass).
func _set_drink(_delta: float) -> bool:
	var sv := manners.folk.service
	if not is_instance_valid(actor):
		return false
	if not info.has("at"):
		info["at"] = sv.spot_before(actor)
	var at: Vector3 = info.at
	_look_at(actor.global_position + Vector3.UP * 1.5)
	man.set_pose(&"stand")
	var kk := smoothstep(0.4, 1.2, t) * (1.0 - smoothstep(1.6, 2.4, t))
	man.reach_to("r", at + Vector3.UP * 0.07, Vector3.UP, kk)
	if t >= 1.2 and not info.get("set", false):
		info["set"] = true
		sv.give_glass(at, actor)
	return t < 2.4
