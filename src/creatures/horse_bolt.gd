class_name HorseBolt
extends Node
## A tied horse that's had enough (#2154, Main Street's quirks): starting at a shot by him he hauls back on his
## reins. A sound rail holds him and he stands down again; one that gives comes with him, and he wheels and trots
## off down the street with it banging along behind, till he's gone far enough to have forgotten why.
##
## - **The rail's a body of its own** (HitchingRail.pull's rubble) and he's a weight of his own: between them only
##   the reins, slack till they're their length apart and then a stiff spring (REIN_K, REIN_C) pulling each the
##   other's way, on the rail at the knot and on him at the bit. It drags, swings, catches and turns over by
##   itself; what it catches on slows him. Held fast one way he tries the other; held both ways, the reins part.
## - **He goes where there's room:** `probes` ways off his heading, a sphere cast along each every LOOK_EVERY, the
##   clearest nearest the way he wants; toward somebody close he turns off or stops. Who he does brush is shoved.
## - His legs are HorseGait's; seen or not he goes the same.
##
## Numbers: config/quirks.json `bolt`.

## The rail's given: he's off with it.
signal away
## He's stood again (gone far enough, or the rail held).
signal done

enum { PULL, BACK, GO, STOP, HELD }

const G := 9.81
const LOOK_EVERY := 0.1
## The ways he looks off the one he wants (rad).
const PROBES := [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.5, -1.5]
## Two leather reins: the pull a metre past their length (N/m), and the give in it (N s/m).
const REIN_K := 9000.0
const REIN_C := 260.0

var horse: Horse
var rail: HitchingRail
## The rail once it's come away, and where on it he's tied (its own space).
var dragging: RigidBody3D
var knot := Vector3.ZERO
var d := {}  # config/quirks.json `bolt`
## Which way along the street he goes (x: -1 or 1), and the street's middle he keeps to (z).
var way := 1.0
var middle_z := 0.0
## Where he stood tied, and what's gone since: how far (m), how long (s).
var from := Transform3D.IDENTITY
var gone_m := 0.0
var t := 0.0
var state := PULL
var speed := 0.0
## What he's hauling against now (N): the reins'.
var tension := 0.0

var _look := 0.0
var _heading := 0.0
var _back := 0.0
var _shape := SphereShape3D.new()
var _own: Array[RID] = []


## `h`, tied at `r`, hauls back from a bang at `bang`: he goes with the rail if it gives.
static func start(h: Horse, r: HitchingRail, bang: Vector3, data: Dictionary, mid_z: float) -> HorseBolt:
	var b := HorseBolt.new()
	b.name = "Bolt"
	b.horse = h
	b.rail = r
	b.d = data
	b.middle_z = mid_z
	b.way = 1.0 if h.global_position.x >= bang.x else -1.0
	b.from = h.global_transform
	h.add_child(b)
	return b


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


func _ready() -> void:
	_shape.radius = 0.55
	horse.shy(1.0, horse.global_position + Vector3(-way, 0.0, 0.0))
	horse.set_meta(&"not_to_ride", true)
	horse.set_process(true)
	horse.set_physics_process(true)
	# (Moved each tick by what drives him, not teleported: what he touches is pushed at his own speed.)
	PhysicsServer3D.body_set_mode(horse.body.get_rid(), PhysicsServer3D.BODY_MODE_KINEMATIC)
	_heading = _yaw()


## Which way he's facing (rad about up; his head's at his own -X).
func _yaw() -> float:
	var f := -horse.global_basis.x
	return atan2(f.z, f.x)


func _fwd() -> Vector3:
	return Vector3(cos(_heading), 0.0, sin(_heading))


func _physics_process(delta: float) -> void:
	var t0 := Prof.start()
	_step(delta)
	Prof.stop(&"horses", t0)


func _step(delta: float) -> void:
	t += delta
	if horse.gait == null:
		if t < _n("start_s", 0.35):
			return  # (his head's going up: Horse.shy)
		horse.gait = HorseGait.new()
	match state:
		PULL:
			# Back on the reins.
			speed = move_toward(speed, -_n("back_ms", 2.4), 9.0 * delta)
			if _taut():
				_haul()
		HELD:
			# It held: forward again to where he stood, and still.
			var home := (from.origin - horse.global_position).dot(_fwd())
			speed = move_toward(speed, 0.8 if home > 0.05 else 0.0, 4.0 * delta)
			if home <= 0.05 and absf(speed) < 0.05:
				_finish()
				return
		BACK:
			_back += absf(speed) * delta
			speed = move_toward(speed, -_n("back_ms", 2.4), 6.0 * delta)
			if _back > _n("back_m", 2.6) or _blocked(-_fwd(), 1.6):
				state = GO
		GO:
			_steer(delta)
			if gone_m >= _n("gone_m", 65.0) or t > _n("at_most_s", 40.0):
				state = STOP
		STOP:
			_turn_to(_heading, delta)
			speed = move_toward(speed, 0.0, 1.6 * delta)
			if absf(speed) < 0.03 and t > 1.0:
				_finish()
				return
	_drag(delta)
	_move(delta)


## The reins at their length, bit to knot.
func _taut() -> bool:
	return _bit().distance_to(horse.tie_point) >= Horse.REIN_LENGTH


func _bit() -> Vector3:
	var b := horse.bits()
	return (b[0] + b[1]) * 0.5


## All he has on the rail: it gives, or it holds him.
func _haul() -> void:
	var x := rail.to_local(horse.tie_point).x if is_instance_valid(rail) else 0.0
	tension = _n("haul_n", 5000.0)
	dragging = rail.pull(x, tension) if is_instance_valid(rail) else null
	if dragging == null:
		speed = 0.0
		state = HELD
		return
	knot = dragging.global_transform.affine_inverse() * horse.tie_point
	_own = [dragging.get_rid(), horse.body.get_rid()]
	# What he hauled with till it gave goes into the rail.
	dragging.apply_impulse((_bit() - horse.tie_point).normalized() * _n("snap_ns", 90.0), horse.tie_point - dragging.global_position)
	state = BACK
	away.emit()


## The reins between him and the rail: the pull on the one, and what it takes off the other's way.
func _drag(delta: float) -> void:
	if dragging == null or not is_instance_valid(dragging):
		return
	var tie := dragging.global_transform * knot
	var bit := _bit()
	var gap := bit - tie
	var out := gap.length()
	horse.tie_point = tie
	tension = 0.0
	if out <= Horse.REIN_LENGTH:
		return
	var dir := gap / out
	var arm := tie - dragging.global_transform * dragging.center_of_mass
	var v_tie := dragging.linear_velocity + dragging.angular_velocity.cross(arm)
	var apart := (_fwd() * speed - v_tie).dot(dir)
	tension = clampf(REIN_K * (out - Horse.REIN_LENGTH) + REIN_C * apart, 0.0, _n("reins_hold_n", 4000.0))
	dragging.sleeping = false
	dragging.apply_force(dir * tension, tie - dragging.global_position)
	speed -= tension * maxf(dir.dot(_fwd()) * signf(speed), 0.0) * signf(speed) / _n("horse_kg", 450.0) * delta


func _steer(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		var at := horse.global_position
		# Down the street, drifting to its middle.
		var want := atan2(clampf((middle_z - at.z) * 0.12, -0.5, 0.5), way)
		var best := INF
		var pick := want
		var room := 0.0
		for off: float in PROBES:
			var a := want + off
			var clear := _clear(Vector3(cos(a), 0.0, sin(a)), 7.0)
			var cost := absf(off) + (7.0 - clear) * 0.6
			if cost < best:
				best = cost
				pick = a
				room = clear
		_want = pick
		_room = room
	_turn_to(_want, delta)
	# Off his heading he only turns; with room ahead he goes.
	var off_way := absf(wrapf(_want - _heading, -PI, PI))
	var go := _n("trot_ms", 3.4) * clampf((_clear_ahead() - 1.2) / 2.5, 0.0, 1.0) * lerpf(1.0, 0.25, clampf(off_way / 1.5, 0.0, 1.0))
	speed = move_toward(speed, go, (3.0 if go > speed else 6.0) * delta)
	gone_m += maxf(speed, 0.0) * delta
	# What he drags caught on something (the next horse, a wagon) and him leaning on it, turned the way he means to
	# go: he tries the other way, and caught both ways the leather parts.
	var leaning := speed < 0.5 and tension > 0.0
	if leaning and off_way < 0.5:
		_held_s += delta
	elif not leaning:
		_held_s = maxf(_held_s - 2.0 * delta, 0.0)
	if _held_s > _n("caught_s", 1.2):
		_held_s = 0.0
		_look = 0.0
		way = -way
		_caught += 1
		if _caught > int(_n("ways_caught", 2)):
			_part()


## His reins part: he goes on without the rail.
func _part() -> void:
	dragging = null
	parted = true
	tension = 0.0
	_own = [horse.body.get_rid()]
	horse.untie()


var _want := 0.0
## How long he's leant on a rail that doesn't come (s).
var _held_s := 0.0
## How often what he drags has caught, him turned the way he meant to go.
var _caught := 0
## The leather gave: he's loose, with no rail.
var parted := false
var _room := 7.0


func _clear_ahead() -> float:
	return _room if absf(wrapf(_want - _heading, -PI, PI)) < 0.5 else maxf(_room, 2.0)


func _turn_to(yaw: float, delta: float) -> void:
	var off := wrapf(yaw - _heading, -PI, PI)
	var rate := clampf(off * 3.0, -_n("turn_rad_s", 1.5), _n("turn_rad_s", 1.5))
	_heading = wrapf(_heading + rate * delta, -PI, PI)
	horse.gait.turning = -rate


## How far he could go that way (m, at most `far`) before his chest met something: he's looking from it.
func _clear(dir: Vector3, far: float) -> float:
	var space := World.space(self)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform = Transform3D(Basis(), horse.global_position + Vector3.UP * 1.05)
	q.motion = dir * (far + 1.4)
	q.collision_mask = Layers.WORLD | Layers.PEOPLE
	q.exclude = _own
	var hit := space.cast_motion(q)
	return maxf(hit[0] * (far + 1.4) - 1.4, 0.0) if not hit.is_empty() else far


func _blocked(dir: Vector3, far: float) -> bool:
	return _clear(dir, far) < 0.3


func _move(delta: float) -> void:
	var at := horse.global_position + _fwd() * speed * delta
	# On what's under him: the ground's height at his middle, his feet following it over a step's time.
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 1.5, Layers.WORLD, _own)
	var hit := World.space(self).intersect_ray(q)
	if not hit.is_empty() and absf((hit.position as Vector3).y - at.y) < 0.35:
		at.y = lerpf(at.y, (hit.position as Vector3).y, minf(delta * 8.0, 1.0))
	horse.global_transform = Transform3D(Basis(Vector3.UP, PI - _heading), at)
	horse.gait.speed = speed
	horse.gait.step(delta)
	if absf(speed) > 1.0:
		_brush()


## Who he runs into is knocked aside by his shoulder.
func _brush() -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform = Transform3D(Basis(), horse.global_position + Vector3.UP * 1.05 + _fwd() * signf(speed) * 1.0)
	q.collision_mask = Layers.WORLD | Layers.PEOPLE
	q.exclude = _own
	for h: Dictionary in World.space(self).intersect_shape(q, 4):
		var c := h.collider as Node
		var man := _man_of(c)
		var side := _fwd().cross(Vector3.UP)
		if c is Player:
			(c as Player).pushed((_fwd() * signf(speed) + side * 0.5) * absf(speed) * 0.7)
		elif man != null and not _shoved.has(man):
			_shoved[man] = true
			man.take_push(horse.global_position + Vector3.UP * 1.1 + _fwd(), _fwd() * signf(speed) + side * 0.6, _n("shoulder_ns", 160.0), 0.0, horse)


var _shoved := {}


static func _man_of(n: Node) -> HumanBody:
	while n != null and not n is HumanBody:
		n = n.get_parent()
	return n as HumanBody


func _finish() -> void:
	set_physics_process(false)
	horse.gait = null
	horse.skeleton.reset_bone_poses()
	horse.follow_bones(true)
	PhysicsServer3D.body_set_mode(horse.body.get_rid(), PhysicsServer3D.BODY_MODE_STATIC)
	speed = 0.0
	if state == HELD:
		horse.global_transform = from
		horse.remove_meta(&"not_to_ride")
	done.emit()
	queue_free()
