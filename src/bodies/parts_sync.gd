class_name PartsSync
## A standing man's hitboxes in the physics only when something may meet them (sixty-people step 2,
## #1471). Each standing man has ~17 parts (`HumanBody._new_part`: AnimatableBody3D on BODY_PARTS)
## and a hat; moved with his pose every tick, ~1,000 kinematic bodies at +56 were most of the physics
## step and the scene tree's transform flush after the physics scripts.
##
## Now his parts are **parked**: the tree no longer sends their moves (`set_notify_transform(false)`)
## and they're **placed** (taken out of the space, set and put back: Jolt has them there at once, where
## a kinematic body's `body_set_state` only arrives at the next step) when:
## - a line or a sphere is about to be cast on BODY_PARTS near him (`along`, `within`: a ball,
##   a ray asking who's in the way, a blast, the train's look ahead): every ball meets the pose drawn;
## - his chest has moved MOVED or turned TURNED since they were last placed, or STALE ticks have
##   passed (what nothing told us of meets him near where he's drawn).
## And they're **live** (moved by the tree every tick, as before) while something that collides with
## them is near: an awake piece of rubble, a falling fitting, a rolling log, a thrown glass, a cloth or a
## mop's head (`toucher`), or the player within NEAR_PLAYER; and while he's getting up, stumbling or
## crawling. Limp, his parts are rigid bodies and none of this applies.

const MOVED := 0.15  ## m his chest has gone from where his parts were placed: placed again
const TURNED := 0.25  ## rad his chest has turned
const STALE := 30  ## ticks at most between placings, standing
const REACH := 1.3  ## m around his line (feet to head) that a cast must come within: an arm out, a hat's brim
const HEIGHT := 2.0  ## m of his line, from his feet
const NEAR_PLAYER := 2.5  ## m: your hands, your boot, what you hold
const TOUCHER_REACH := 2.5  ## m a toucher reaches past its middle
const TOUCHER_AHEAD := 0.4  ## s of a moving toucher's speed added to its reach

## Off: every standing man's parts move with his pose every tick (as before #1471; the bench's ablation).
static var enabled := true
## Tests only: a parked man's tick doesn't place his parts again (his walk with them left behind).
static var hold := false
static var _parked: Array[HumanBody] = []
static var _touchers: Array = []  ## [Node3D, reach]
static var _awake: Array = []  ## this tick's [where, reach] of what may meet a man's parts
static var _awake_at := -1


## Something that collides with men's standing parts (a rubble body, a falling fitting, a thrown
## glass, a cloth): men within `reach` of it (more as it moves) move theirs every tick while it's awake.
static func toucher(n: Node3D, reach := TOUCHER_REACH) -> void:
	_touchers.append([n, reach])


## Before a line from `from` to `to` is cast on BODY_PARTS: every parked man near it placed.
static func along(from: Vector3, to: Vector3, reach := REACH) -> void:
	if _parked.is_empty():
		return
	for man in _parked:
		if not is_instance_valid(man):
			continue
		var foot := man.global_position
		var pts := Geometry3D.get_closest_points_between_segments(from, to, foot, foot + Vector3.UP * HEIGHT)
		if (pts[0] as Vector3).distance_squared_to(pts[1]) <= reach * reach:
			place(man)


## Before a sphere (or a box) around `at` of `radius` is asked for BODY_PARTS: every parked man in it placed.
static func within(at: Vector3, radius: float) -> void:
	if _parked.is_empty():
		return
	for man in _parked:
		if not is_instance_valid(man):
			continue
		var foot := man.global_position
		var p := Geometry3D.get_closest_point_to_segment(at, foot, foot + Vector3.UP * HEIGHT)
		if p.distance_to(at) <= radius + REACH:
			place(man)


## His tick's end (HumanBody, after his pose and `_track_carry`): parked, placed or live.
static func step(man: HumanBody) -> void:
	if man.limp or not enabled:
		if man.parts_parked:
			unpark(man)
		return
	if _wants_live(man):
		if man.parts_parked:
			unpark(man)
		return
	if not man.parts_parked:
		_park(man)
		place(man)
		return
	if hold:
		return
	var chest := man.parts.get(&"chest") as Node3D
	if chest == null:
		return
	var now := chest.global_transform
	var was := man.parts_placed_at
	if Engine.get_physics_frames() - man.parts_placed_tick >= STALE \
			or now.origin.distance_squared_to(was.origin) > MOVED * MOVED \
			or now.basis.z.normalized().dot(was.basis.z.normalized()) < cos(TURNED):
		place(man)


## His parts (and hat) where he's drawn now, in the physics at once. Once a tick at most.
static func place(man: HumanBody) -> void:
	var f := Engine.get_physics_frames()
	if man.parts_placed_tick == f:
		return
	man.parts_placed_tick = f
	for sid: StringName in man.parts:
		var b := man.parts[sid] as AnimatableBody3D
		if b != null:
			_teleport(b)
	if man.hat_body != null:
		_teleport(man.hat_body)
	var chest := man.parts.get(&"chest") as Node3D
	if chest != null:
		man.parts_placed_at = chest.global_transform


## Back to moving with his pose every tick (live, limp, or gone).
static func unpark(man: HumanBody) -> void:
	man.parts_parked = false
	_parked.erase(man)
	for b in _bodies(man):
		b.set_notify_transform(true)
	if not man.limp and man.is_inside_tree():
		man.parts_placed_tick = -1
		place(man)


## He's left the scene: forgotten.
static func forget(man: HumanBody) -> void:
	_parked.erase(man)


## A part made while he's parked (getting up builds them anew): parked with the rest.
static func adopt(man: HumanBody, b: CollisionObject3D) -> void:
	if man.parts_parked:
		b.set_notify_transform(false)


static func _park(man: HumanBody) -> void:
	man.parts_parked = true
	_parked.append(man)
	for b in _bodies(man):
		b.set_notify_transform(false)


static func _bodies(man: HumanBody) -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	for sid: StringName in man.parts:
		var b := man.parts[sid] as AnimatableBody3D
		if b != null and is_instance_valid(b):
			out.append(b)
	if man.hat_body != null and is_instance_valid(man.hat_body):
		out.append(man.hat_body)
	return out


## Out of its space, set, and back: a kinematic body's transform set in place reaches Jolt at the next
## step (it's moved there over the step); this way a ray cast this tick finds it where it's drawn.
static func _teleport(b: CollisionObject3D) -> void:
	if not b.is_inside_tree():
		return
	var rid := b.get_rid()
	var space := PhysicsServer3D.body_get_space(rid)
	if not space.is_valid():
		return
	PhysicsServer3D.body_set_space(rid, RID())
	PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM, b.global_transform)
	PhysicsServer3D.body_set_space(rid, space)


static func _wants_live(man: HumanBody) -> bool:
	if man.rising or man.prone or man.stumbling > 0.0:
		return true
	var near := _awake_now(man)
	if near.is_empty():
		return false
	var mid := man.global_position + Vector3.UP * (HEIGHT * 0.5)
	for a: Array in near:
		var r: float = a[1] + HEIGHT * 0.5
		if mid.distance_squared_to(a[0]) <= r * r:
			return true
	return false


## What may meet a man's parts this tick: the awake touchers and the player. Worked out once a tick.
static func _awake_now(man: HumanBody) -> Array:
	var f := Engine.get_physics_frames()
	if f == _awake_at:
		return _awake
	_awake_at = f
	_awake = []
	var keep := []
	for t: Array in _touchers:
		var n: Variant = t[0]
		if not is_instance_valid(n):
			continue
		keep.append(t)
		var node := n as Node3D
		if not node.is_inside_tree():
			continue
		var reach: float = t[1]
		var rb := node as RigidBody3D
		if rb != null:
			if rb.sleeping or rb.freeze:
				continue
			reach += rb.linear_velocity.length() * TOUCHER_AHEAD
		_awake.append([node.global_position, reach])
	_touchers = keep
	var player := man.get_tree().get_first_node_in_group(&"player") as Node3D if man.is_inside_tree() else null
	if player != null:
		_awake.append([player.global_position + Vector3.UP * 1.0, NEAR_PLAYER])
	return _awake
