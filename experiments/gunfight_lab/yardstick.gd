extends SceneTree
## The machine's yardstick for saloon B's gate (#1867): a fixed piece of work, none of the game's code,
## timed on the machine the fights run on (run.py, before each fight), so the gate's scale says how
## fast the machine is, not how cheap the game's people have got. The calm second it replaces as the
## scale was the game's own people: a merge that made them cheaper shrank the gate for every frame
## (GitHub's calm went 3.3 -> 2.2 ms over a few merges while its fights' ordinary frames stayed ~17 ms,
## the gate 25-40 ms). The work: script maths and containers as a brain's tick does them, and rays
## and sweeps into a fixed room as senses and cover ask them, in the engine the game runs on.
##
##     godot --headless -s res://experiments/gunfight_lab/yardstick.gd -- [--reps=9] [--out=FILE]
##
## Prints (and writes to --out) {"ms": median rep ms, "reps": [...]}. Same work every time: change it
## and the gate's yardstick_ref_ms (gate.json) must be measured again on the workspace.

const REPS := 9
const LOOPS := 2500
const RAYS := 400

var _space: RID
var _boxes: Array[RID] = []


func _init() -> void:
	var reps := REPS
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--reps="):
			reps = int(a.get_slice("=", 1))
		elif a.begins_with("--out="):
			out = a.get_slice("=", 1)
	_room()
	_work()  # once to warm
	var times: Array[float] = []
	for i in reps:
		var t := Time.get_ticks_usec()
		_work()
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	var sorted := times.duplicate()
	sorted.sort()
	var res := {"ms": snappedf(sorted[sorted.size() / 2], 0.001), "reps": times.map(func(x: float) -> float: return snappedf(x, 0.001))}
	print(JSON.stringify(res))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res))
	for b in _boxes:
		PhysicsServer3D.free_rid(b)
	PhysicsServer3D.free_rid(_space)
	quit()


## A room of fixed boxes (walls, posts, tables) in a space of its own.
func _room() -> void:
	_space = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(_space, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1867
	for i in 60:
		var shape := PhysicsServer3D.box_shape_create()
		PhysicsServer3D.shape_set_data(shape, Vector3(rng.randf_range(0.1, 2.0), rng.randf_range(0.5, 2.0), rng.randf_range(0.1, 2.0)))
		var b := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(b, shape)
		PhysicsServer3D.body_set_space(b, _space)
		PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM,
				Transform3D(Basis(), Vector3(rng.randf_range(-12, 12), 1.0, rng.randf_range(-12, 12))))
		_boxes.append(b)
		_boxes.append(shape)


func _work() -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var acc := 0
	# A brain's kind of script: vectors, a dictionary of who's who, an array sorted, strings made.
	var known := {}
	var seen: Array[Vector3] = []
	for i in LOOPS:
		var p := Vector3(rng.randf_range(-20, 20), 0.0, rng.randf_range(-20, 20))
		var d := (p - Vector3(1, 0, 2)).normalized()
		var a := d.angle_to(Vector3.FORWARD) + p.length() * 0.01
		known[i % 97] = {"at": p, "dir": d, "a": a, "seen": i}
		seen.append(p.rotated(Vector3.UP, a))
		if seen.size() > 64:
			seen.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.x < y.x)
			seen.resize(32)
		acc += int(a * 10.0) + ("%s %d" % [str(i % 7), i]).length()
	# Senses and cover: rays and sweeps into the room.
	var space := PhysicsServer3D.space_get_direct_state(_space)
	var q := PhysicsRayQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = sphere
	for i in RAYS:
		var from := Vector3(rng.randf_range(-12, 12), 1.6, rng.randf_range(-12, 12))
		var to := Vector3(rng.randf_range(-12, 12), 1.0, rng.randf_range(-12, 12))
		q.from = from
		q.to = to
		acc += space.intersect_ray(q).size()
		if i % 4 == 0:
			sq.transform = Transform3D(Basis(), from)
			sq.motion = (to - from) * Vector3(1, 0, 1)
			acc += int(space.cast_motion(sq)[0] * 10.0)
	return acc
