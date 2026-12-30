extends RefCounted
## Five cottonwood habits on the existing street trunks. The first two
## are trained away from the saloon. Others can spread out over open lots.
const Trees := preload("res://src/art/valley_trees.gd")
# Reach, height above fork, direction of the missing or broken leader.
const HABITS := [Vector3(3.85, 7.35, 0.0), Vector3(4.35, 6.55, 3.1),
	Vector3(4.55, 5.65, 1.1), Vector3(3.28, 8.18, -2.4), Vector3(4.13, 6.8, -0.65)]
const FORK := Vector3(-0.07, 2.55, 0.05)
const LEADER := Vector3(-0.22, 3.5, 0.15)
var afternoon := "--occidental-afternoon" in OS.get_cmdline_user_args()
var buds := RandomNumberGenerator.new()
var vertex := 0
var rng := RandomNumberGenerator.new()
var wood := SurfaceTool.new()
var leaves := SurfaceTool.new()


## Play supplies the two shapes already built by the grove. The fixed
## comparison replaces earlier trees in place after capturing its control.
static func dress(group: Node3D, builder, shapes := {}) -> void:
	var serial := 0
	for tree: StaticBody3D in group.find_children("*", "StaticBody3D", true, false):
		var bark := tree.get_node_or_null("Bark") as MeshInstance3D
		var blades := tree.get_node_or_null("Leaves") as MeshInstance3D
		if not bark or not blades:
			continue
		var kind := 2 + serial % 3
		if tree.get_parent() == group:
			kind = 0 if tree.name == &"Cottonwood0" else 1
		else:
			serial += 1
		if not shapes.has(kind):
			shapes[kind] = builder.crown(kind)
		bark.mesh = shapes[kind][0]
		blades.mesh = shapes[kind][1]
		blades.material_override.set_shader_parameter(&"branch_light", true)
		blades.material_override.set_shader_parameter(&"cottonwood", "--occidental-afternoon" in OS.get_cmdline_user_args())


func build(builder, kind: int, wild := false) -> Array:
	rng.seed = 186200 + kind * 741
	buds.seed = 8617 + kind * 117
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder._trunk(wood, FORK, kind)
	var habit: Vector3 = HABITS[kind]
	for i in 13:
		var bearing := i * 2.39996 + kind * 1.7 + rng.randf_range(-0.25, 0.25)
		var dir := Vector3(cos(bearing), 0, sin(bearing))
		var side := dir.cross(Vector3.UP)
		var high := i < 5
		var offset := (12 - i) / 12.0
		var base := FORK + LEADER * offset
		if wild:
			# Wind has shifted the leader and opened gaps between fans.
			base += LEADER * sin(2.84 * i + kind) * 0.034
		if afternoon:
			# Uneven intervals and longer secondary forks interrupt the
			# regular tiers without shifting the trunk or its collision.
			base += LEADER * (0.053 * sin(1.76 * i - kind))
		var broken := absf(angle_difference(bearing, habit.z)) < 0.50
		var run := habit.x * rng.randf_range(0.64, 1.1) * (0.51 if high else 1.0)
		var rise := habit.y * (rng.randf_range(0.72, 1.0) if high else rng.randf_range(0.26, 0.61))
		# Reach away from the balcony before forking. One low, ageing
		# scaffold on the open side can sag under the weight of the twigs.
		var end := _clear(FORK + dir * run + Vector3.UP * rise, kind)
		if wild:
			var lean := Vector3(0.62, sin(i * 1.42 + kind) * 0.74, -0.33)
			end = _clear(end + lean + dir * sin(4.51 * i + kind) * 0.69, kind)
		var bend := side * rng.randf_range(-0.61, 0.61) * (1.6 if wild else 1.0)
		var elbow := base.lerp(end, 0.42) + bend + Vector3.UP * (0.6 if high else 0.19)
		var wrist := elbow.lerp(end, 0.63) - bend * 0.51 - Vector3.UP * 0.27
		if wild:
			if afternoon:
				elbow += side * (0.34 * cos(3.1 * kind + i)) + Vector3.UP * (0.36 * sin(i * 1.32))
				wrist += Vector3.UP * (0.51 * cos(i * 2.54 - kind))
			elbow = _clear(elbow, kind)
			wrist = _clear(wrist, kind)
			# Lower, partly dead wood in the gaps below the main fans.
			if i >= 6 and i % 2 == kind % 2 and not broken:
				var joint := _clear(elbow + side * 0.63 + dir * 0.48 - Vector3.UP * 0.24, kind)
				_bough(elbow, joint, 0.061, 0.031, -dir * 0.11)
				for n in 4:
					var branch := _clear(joint + side * (0.39 + 0.16 * n) + dir * (n - 1) * 0.41
							+ Vector3.UP * (0.44 * sin(n + kind)), kind)
					Trees._limb(wood, joint, branch, 0.025, 0.004, 5, 1, true)
					if n != 1:
						_spray(joint, branch, 0.68, Color("839246").srgb_to_linear(), kind, true)
		_bough(base, elbow, 0.133, 0.085, side * 0.085 - Vector3.UP * 0.13)
		if broken:
			var snag := elbow.lerp(wrist, 0.59)
			_bough(elbow, snag, 0.089, 0.022, side * 0.074)
			Trees._limb(wood, snag, snag + side * 0.08 + Vector3.UP * 0.23, 0.024, 0.002, 5, 1, true)
			continue
		_bough(elbow, wrist, 0.093, 0.045, -side * 0.081 + Vector3.UP * 0.117)
		Trees._limb(wood, wrist, end, 0.047, 0.018, 6, 1, true)
		var tone := Color("38522c").lerp(Color("91a24b"), rng.randf()).srgb_to_linear()
		for j in 8:
			var from := elbow.lerp(wrist, (j + 1) * 0.25) if j < 4 else wrist.lerp(end, (j - 3) * 0.25)
			var lateral := side * (1.0 if j % 2 else -1.0)
			var twig := _clear(from + lateral * rng.randf_range(0.36, 1.34) + dir * 0.42
					+ Vector3.UP * rng.randf_range(-0.32 if j == 0 else 0.26, 1.6), kind)
			Trees._limb(wood, from, twig, 0.032, 0.009, 5, 1, true)
			var reach := rng.randf_range(0.54, 1.15)
			for k in 6:
				var axis := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4 + i)
				var root := from.lerp(twig, 0.38 + k * 0.12)
				var tip := _clear(root + (axis * 0.68 + Vector3.UP * rng.randf_range(-0.42, 0.95)) * reach, kind)
				Trees._limb(wood, root, tip, 0.012, 0.003, 3, 1, true)
				_spray(root, tip, reach, tone, kind, wild)
	return [wood.commit(), leaves.commit()]


## Curved limbs with a flared collar, dark furrows and a gentler taper
## toward the twig. The same profile goes through all rings of a branch.
func _bough(a: Vector3, b: Vector3, start: float, finish: float, curve: Vector3) -> void:
	const SIDES := 12
	const STEPS := 6
	var run := b - a
	var axis := run.normalized()
	var across := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.92 else Vector3.RIGHT).normalized()
	var up := axis.cross(across)
	var previous := []
	var bow := curve.limit_length(run.length() * 0.13)
	for k in STEPS + 1:
		var t := float(k) / STEPS
		var at := a.lerp(b, t) + bow * (4.0 * t * (1.0 - t))
		var r := lerpf(start, finish, t) * (1.0 + 0.26 * exp(-t * 11.0))
		var ring := []
		for j in SIDES:
			var angle := TAU * j / SIDES
			var dir := across * cos(angle) + up * sin(angle)
			var flute := cos(angle * 5.0 + a.y + t * 1.72)
			var end := at + dir * r * (1.0 + flute * 0.076)
			var shade := (0.61 + flute * 0.19) * lerpf(0.46, 1.0, smoothstep(0.0, 0.45, t))
			ring.append([end, dir, Color(shade, shade, shade), Vector2(angle / TAU, t * run.length())])
		if k > 0:
			for j in SIDES:
				var next := (j + 1) % SIDES
				for vertex: Array in [previous[j], ring[next], previous[next], previous[j], ring[j], ring[next]]:
					wood.set_color(vertex[2])
					wood.set_normal(vertex[1])
					wood.set_uv(vertex[3])
					wood.add_vertex(vertex[0])
		previous = ring
	wood.set_color(Color.WHITE)


static func _clear(p: Vector3, kind: int) -> Vector3:
	if kind == 0 and p.x > 0.25:
		p.x = 0.25 + 0.55 * tanh((p.x - 0.25) / 0.55)
	elif kind == 1 and p.x < -0.6:
		p.x = -0.6 - 0.77 * tanh((-p.x - 0.6) / 0.77)
	p.y = maxf(3.62, p.y)
	return p


## Separate sprays leave daylight through the forks. Each leaf folds
## around a midrib, dark at its stem and translucent at its tip.
func _spray(root: Vector3, tip: Vector3, reach: float, tint: Color, kind: int, wild := false) -> void:
	if afternoon:
		_shoots(root, tip, reach, tint, kind)
		return
	var size := rng.randf_range(0.32, 0.65) * reach
	var colour := tint.lerp(Color("bbbf68").srgb_to_linear(), rng.randf_range(0.0, 0.28))
	var count := 52
	if wild:
		count = rng.randi_range(24, 76)
		size *= lerpf(0.52, 1.06, count / 76.0)
	for i in count:
		var aim := Vector3.RIGHT.rotated(Vector3.UP, i * 2.39996)
		var out := aim * sqrt(rng.randf()) + Vector3.UP * rng.randf_range(-0.72, 0.89)
		var p := _clear(root.lerp(tip, rng.randf_range(0.35, 1.26)) + out * size, kind)
		if wild:
			# Three clusters per spray, with a drooping outer tip.
			var along := 0.54 + 0.25 * (i % 3)
			var centre := root.lerp(tip, along) - Vector3.UP * size * pow(along, 3.0) * 0.57
			p = _clear(centre + out * size * 0.83, kind)
		var axis := (aim + Vector3.UP * rng.randf_range(-1.6, 0.51)).normalized()
		var length := rng.randf_range(0.051, 0.109)
		var width := aim.cross(Vector3.UP).rotated(axis, rng.randf_range(-1.0, 1.0)) * length * 0.69
		var normal := (out + Vector3.UP * 0.86).normalized()
		var dye := colour * rng.randf_range(0.48, 1.13) * clampf(p.y / 9.0, 0.46, 1.0)
		var phase := rng.randf() * TAU
		var a := p - axis * length
		var b := p + axis * length
		var rib := p + normal * length * 0.24
		for sign_side: float in [-1.0, 1.0]:
			var edge := p + width * sign_side - axis * length * 0.31
			leaves.set_normal((normal + width.normalized() * sign_side * 0.28).normalized())
			for v: Vector3 in [a, edge, rib, rib, edge, b]:
				leaves.set_color(dye * (0.68 if v == a else 1.0))
				leaves.set_uv(Vector2(0.83 if v == b else 0.36, phase))
				leaves.add_vertex(v)


## Each stem carries alternate leaves from its collar to its tip. Use a
## separate random stream so changing leaf detail keeps the same limbs.
func _shoots(root: Vector3, tip: Vector3, reach: float, tint: Color, kind: int) -> void:
	var base := buds.randf() * TAU
	var colour := tint.lerp(Color("abc657").srgb_to_linear(), buds.randf_range(0.09, 0.41))
	for j in buds.randi_range(4, 7):
		var start := root.lerp(tip, 0.23 + j * 0.123)
		var out := Vector3.RIGHT.rotated(Vector3.UP, base + j * 2.4)
		var end := _clear(start + (out + Vector3.UP * buds.randf_range(-0.89, 0.98))
				* buds.randf_range(0.29, 0.74) * reach, kind)
		Trees._limb(wood, start, end, 0.005, 0.001, 3, 1, true)
		var count := buds.randi_range(6, 10)
		for i in count:
			var t := (i + 1.0) / count
			var angle := (0.56 if i % 2 else -0.56) + buds.randf_range(-0.6, 0.6)
			var dir := out.rotated(Vector3.UP, angle) + Vector3.UP * buds.randf_range(-1.36, 0.63)
			var dye := colour * buds.randf_range(0.7, 1.13) * (0.64 + 0.42 * t)
			_leaf(start.lerp(end, t), dir.normalized(), dye)


## Fold a broad shoulder down to a narrow drip tip. The stem
## vertex has zero wind weight, so it stays attached in a gust.
func _leaf(stem: Vector3, axis: Vector3, dye: Color) -> void:
	var span := buds.randf_range(0.117, 0.205)
	var along := axis * span
	var across := axis.cross(Vector3.UP).normalized().rotated(axis, buds.randf_range(-1.08, 1.08))
	var normal := across.cross(axis).normalized()
	var width := across * span * buds.randf_range(0.31, 0.43)
	var phase := buds.randf() * TAU
	var points := [Vector2(0.4, 0), Vector2.ZERO, Vector2(0.13, 0.74), Vector2(0.34, 1),
			Vector2(0.64, 0.66), Vector2(1, 0), Vector2(0.62, -0.64), Vector2(0.35, -1), Vector2(0.14, -0.77)]
	for p: Vector2 in points:
		var fold := absf(p.y) * 0.14 + p.x * p.x * 0.17
		leaves.set_color(dye * (0.68 + 0.4 * p.x))
		leaves.set_normal((normal + across * p.y * 0.34 + axis * (p.x * 0.29)).normalized())
		leaves.set_uv(Vector2(0.39 * p.x, phase))
		leaves.add_vertex(stem + along * p.x + width * p.y - normal * span * fold)
	for i in range(1, 9):
		leaves.add_index(vertex)
		leaves.add_index(vertex + i)
		leaves.add_index(vertex + 1 + i % 8)
	vertex += 9
