class_name SitChore
extends RefCounted
## A chore that sits a townsman in his kit chair (CivilianBrain.chores; Seating): the valley's card
## players (ValleyFolk, #756). Free and near it (REACH), he sits (Seating.sit_step: his weight on the
## seat, so a kick takes the chair and him with it, #204); trouble (not free) or sent off (`wanted`
## false), he gets up and it lets him go. Far off, it leaves him to his brain, which walks him back
## to his post (the chair's spot) by the town's places.

## Near his chair's spot (m): from here the chore has him (walked straight in and sat).
const REACH := 2.0
## His own chair gone, a free one this near (m) is his.
const ANOTHER := 2.0

var man: HumanBody
var chair: KitProp
## False: he's to get up and go (ValleyFolk sends him off at the end of his hours).
var wanted := true
## The chair he was sat in last tick, and whether it went from under him (kicked, broken): once
## he's up again he says so (#773, the cards playtest: Earl stood silent on its pieces).
var _sat_in: KitProp
var _dumped := false
## No nearer his chair for this long (s), something's between: his brain walks him round to it by the
## town's places (`returning`), not straight at it for good (#1832).
const STALL_S := 2.0
var _nearest := INF
var _stall := 0.0


func _init(m: HumanBody, c: KitProp) -> void:
	man = m
	chair = c


func busy() -> bool:
	return chair != null and is_instance_valid(chair) and chair.seated == man


## Sat still, his hands his own: he can tick slowly far from you (PeopleTick's bands), unlike a man
## at the bar cloth or the mop.
func lets_slow() -> bool:
	return true


func step_chore(delta: float, free: bool) -> bool:
	if not is_instance_valid(man):
		return false
	if _sat_in != null and (not is_instance_valid(_sat_in) or _sat_in.loose):
		_dumped = true
	_sat_in = chair if chair != null and is_instance_valid(chair) and chair.seated == man else null
	if _dumped and not man.limp and not man.rising and man.physiology.is_conscious():
		_dumped = false
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		if brain:
			brain.say(&"chair")
	if chair == null or not is_instance_valid(chair) or chair.loose:
		# His chair's gone (kicked to pieces): another free one near takes its place (the playtest's
		# Earl stood on the wreck for minutes), and his post moves to it. Picked even while he isn't
		# free: on his way back his post was the wreck's spot, which he couldn't reach for its pieces
		# (#1230, saloon B: they lie against the wall), and "returning" there kept him from any chair.
		if not wanted or man.limp:
			return false
		# Near his post (the lost chair's spot), so it's one at his own table: from where he walks, the
		# narrower saloon B's sixth table by the corner door's way was nearer (#1644).
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		var near := brain.post if brain != null and brain.post != Vector3.INF else man.global_position
		var other := Seating.free_chair_near(man.get_tree(), near + Vector3.UP * 0.47, ANOTHER, man)
		if other == null:
			return false
		chair = other
		if brain != null:
			brain.post = Seating.spot(other)
			brain.faces = Seating.faces(other)
			brain.reroute()
		if not free:
			return false
	if not free or not wanted or man.limp:
		if chair.seated == man:
			Seating.stand_up(man, chair)
		return false
	if chair.seated != man:
		var flat := man.global_position - Seating.spot(chair)
		flat.y = 0.0
		if flat.length() > REACH or chair.seated != null:
			return false
	if Seating.sit_step(man, chair, delta):
		_nearest = INF
		_stall = 0.0
	else:
		_walk_stall(delta)
	return true


## His last steps to the chair, watched: stalled, back to his brain's walk home by a fresh route.
func _walk_stall(delta: float) -> void:
	if not SceneHold.live.is_empty() and SceneHold.chair_held(chair, man):
		return  # (a scene has his chair: he waits by it, as he did)
	var at := Seating.spot(chair)
	var d := Vector2(man.global_position.x - at.x, man.global_position.z - at.z).length()
	if d < _nearest - 0.05:
		_nearest = d
		_stall = 0.0
		return
	_stall += delta
	if _stall < STALL_S:
		return
	_nearest = INF
	_stall = 0.0
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	if brain != null and brain.post != Vector3.INF:
		brain.returning = true
		brain.reroute()
