class_name WoodChips
extends RefCounted
## A small handful of wooden chips knocked off where wood tore (#1921: a kicked door's boot and its bar's
## or bracket's break; Sean 2026-12-14: "a couple of chips", never a shower). Thin splinters along the
## grain, not cubes: real bodies that fall and lie where they land, then cost nothing (frozen). Pooled:
## at most `MOST` in the world; past that the oldest is taken up and thrown again (no new nodes).

const MOST := 24
## A splinter's size (m): long, narrow, thin.
const SIZE := Vector3(0.045, 0.012, 0.004)
const SETTLE_S := 2.5

static var _pool: Array[RigidBody3D] = []
static var _next := 0


## `n` chips at `at` (world) thrown out along `dir` (and up a little), drawn in `mat` (the wood's torn
## face: WoodFracture.raw_material), bigger for a break (`big`).
static func spray(parent: Node, at: Vector3, dir: Vector3, n: int, rng: RandomNumberGenerator, big := false, mat: Material = null, speed := 1.0) -> void:
	if parent == null or not parent.is_inside_tree() or n <= 0:
		return
	var live: Array[RigidBody3D] = []
	for c in _pool:
		if is_instance_valid(c):
			live.append(c)
	_pool = live
	var d := dir.normalized() if dir.length() > 0.01 else Vector3.UP
	for i in n:
		var chip := _take(parent)
		var s := SIZE * rng.randf_range(0.7, 1.3) * (1.6 if big else 1.0)
		(chip.get_child(0) as MeshInstance3D).scale = s / SIZE
		((chip.get_child(1) as CollisionShape3D).shape as BoxShape3D).size = s
		if mat:
			(chip.get_child(0) as MeshInstance3D).material_override = mat
		chip.freeze = false
		chip.sleeping = false
		chip.global_transform = Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)),
				at + Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03)))
		var scatter := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1.0), rng.randf_range(-1, 1)) * 0.5
		chip.linear_velocity = (d + scatter).normalized() * rng.randf_range(0.6, 1.8) * speed
		chip.angular_velocity = Vector3(rng.randf_range(-18, 18), rng.randf_range(-18, 18), rng.randf_range(-18, 18))
		chip.set_meta(&"thrown", Engine.get_physics_frames())
		chip.get_tree().create_timer(SETTLE_S, true, true).timeout.connect(_settle.bind(chip, Engine.get_physics_frames()))


## A chip from the pool (a new one while it's short of `MOST`, else the oldest, picked up again).
static func _take(parent: Node) -> RigidBody3D:
	if _pool.size() < MOST:
		var chip := RigidBody3D.new()
		chip.name = "WoodChip"
		chip.add_to_group(&"wood_chips")
		chip.collision_layer = Layers.DEBRIS
		chip.collision_mask = Layers.DEBRIS_MASK
		chip.mass = 0.004
		chip.angular_damp = 1.5
		chip.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		var mi := MeshInstance3D.new()
		mi.mesh = MemberMesh.box(SIZE)
		mi.material_override = ImpactEffects._mat(Color(0.47, 0.39, 0.3))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.add_child(mi)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = SIZE
		cs.shape = box
		chip.add_child(cs)
		parent.add_child(chip)
		_pool.append(chip)
		return chip
	_next = _next % _pool.size()
	var old := _pool[_next]
	_next += 1
	if old.get_parent() != parent:
		old.reparent(parent, false)
	return old


## Landed: it lies where it fell (unless it's been thrown again since).
static func _settle(chip: Variant, thrown: int) -> void:
	if is_instance_valid(chip) and int((chip as RigidBody3D).get_meta(&"thrown", -1)) == thrown:
		(chip as RigidBody3D).set_deferred(&"freeze", true)


static func clear() -> void:
	_pool.clear()
	_next = 0
