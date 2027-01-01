class_name StreetAwning
extends ThinCloth
## A canvas awning on a front (#2305, #2312; art's StreetFront builds it): striped cloth laced along a walk's
## beam, out over iron arms to a front bar, a scalloped valance under it. It hangs on its beam alone.
##
## Whole, it's one still mesh and costs nothing. What can happen to it:
##   - a ball through it leaves its hole for good (`CanvasHoles`);
##   - what lands on it pushes it in and is held, slid off or, heavier than it bears, goes through, slowed: it tears
##     down the weave and across it and the flaps hang (`CanvasSheet`, the garments' solver; worked out only while
##     it moves);
##   - a blast bellies it, tears it, or takes it off its lacing;
##   - flame near it lights it: the burning edge goes out through the weave, each of a few fires on it FireSystem's
##     own (they heat its beam, the boards over it and the next awning as any fire does); water stops it;
##   - its beam gone, it comes down, iron and cloth, and lies where it falls;
##   - all of it is in its building's save.
## A ball, a splash and a save reach it through ThinCloth; the numbers are CanvasTuning's (config/canvas.tres).

const BURNS := 6
const RIPS := 24
const LOOK_EVERY := 0.25
const FLAMES_EVERY := 0.2
const BENDS := 4
## Off where it was made by more than this (m), a square's met where it is, not where it was made.
const ASTRAY := 0.035

## Its make, the awning's own frame (+x along the beam, +z out at the street): the lacing's middle, the front bar's,
## its length, the slope's and the valance's depth, its waves' phase.
var head := Vector3.ZERO
var bar := Vector3.ZERO
var length := 1.0
var slope := 1.0
var valance := 0.26
var phase := 0.0
## The member it hangs on, and what's left of that if it's cut (ids).
var beam: StringName
var holders: Array[StringName] = []

var material: ShaderMaterial
var cloth: MeshInstance3D  # whole, its iron in it
var iron: MeshInstance3D  # the iron alone, once the cloth's come loose
var loose: MeshInstance3D  # the cloth, worked out
var sheet: CanvasSheet
var holes: CanvasHoles
## The weave burnt away: [where it caught (m along, m down), how far out it's gone, burning (1) or out (0)].
var burns: Array[Vector4] = []
var rips := PackedVector4Array()
## Its iron's bends: [where along the front bar (m from its middle), how far down there, how wide each side, how far back].
var bends := PackedVector4Array()
var wet := 0.0
var down := false
var spent := false
var awake := false
var body: RigidBody3D
## The worst tick's share, each kind of work (µs), for the tests and the bench.
var cost := {}

var _flames: Array[Dictionary] = []
var _flames_t := 0.0
var _look_t := 0.0
var _hot := 0.0
var _hold := 0.0
var _still := 0.0
var _up := 0.0
var _astray := PackedInt32Array()
var _astray_t := 0.0
var _box := AABB()
var _frame := Transform3D()
var _area: Area3D
var _on := {}  # what's on it: body -> the side it came from (1 over, -1 under)
var _pressed := {}  # point -> where (world)
var _tears: Array = []  # [weave, joules, how round what did it is (m)] waiting, one a tick
var _water: Array = []
var _squares_at := 0
var _lost := PackedInt32Array()
var _lost_t := 0.0
var _mesh: ArrayMesh
var _colours := PackedColorArray()
var _rng := RandomNumberGenerator.new()
var _bent := PackedVector4Array()  # as far as they've gone yet
var _fell := 0.0  # how fast it was coming down the tick before
var _landed := false


## Hung: its make set, its meshes in. `whole_mesh` its cloth and iron, `iron_mesh` the iron alone.
func hang(s: Node3D, id: String, on: StructureMember, whole_mesh: Mesh, iron_mesh: Mesh, mat: ShaderMaterial) -> void:
	beam = on.member_id
	holders = [beam]
	material = mat
	_rng.seed = hash(String(beam)) + 2312
	cloth = _drawn("Canvas", whole_mesh)
	var as_made := whole_mesh.surface_get_arrays(0)
	cast_points = as_made[Mesh.ARRAY_VERTEX]
	_cast_tris = as_made[Mesh.ARRAY_INDEX]
	_iron_from = _cast_tris.size() - (iron_mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	iron = _drawn("Iron", iron_mesh)
	iron.visible = false
	holes = CanvasHoles.new(Vector2(length, slope + valance))
	material.set_shader_parameter(&"holes", holes.texture)
	material.set_shader_parameter(&"make", Vector3(length, slope, valance))
	material.set_shader_parameter(&"reach", Vector2(head.z, bar.z))
	_make_sheet()
	belongs_to(s, id)


func _drawn(called: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # (StreetFront.shade casts for it)
	add_child(mi)
	return mi


func _make_sheet() -> void:
	var t := CanvasTuning.t()
	var cols := maxi(int(roundf(length / t.cell)), 6) + 1
	var at := PackedVector3Array()
	var weave := PackedVector2Array()
	for j in t.slope_rows + t.valance_rows:
		var v := slope * j / (t.slope_rows - 1) if j < t.slope_rows else slope + valance * (j - t.slope_rows + 1) / t.valance_rows
		for i in cols:
			var x := length * i / (cols - 1)
			at.append(surface(x, v))
			weave.append(Vector2(x, v))
	sheet = CanvasSheet.new(cols, t.slope_rows + t.valance_rows, t.slope_rows - 1, at, weave)


## Where the cloth hangs, whole: `x` m along it, `v` m down it. Between its three arms it bellies, most at the
## slope's middle; the valance falls from the bar in soft folds, deeper toward the hem.
func surface(x: float, v: float) -> Vector3:
	var along := x - length * 0.5
	if v <= slope:
		var s := v / slope
		var belly := 0.5 - 0.5 * cos(x / length * TAU * 2.0)
		var p := head.lerp(bar, s)
		p.y -= sin(s * PI) * (0.055 + 0.05 * belly) + 0.012 * sin(s * 9.0 + along * 5.3 + phase)
		return Vector3(along, p.y, p.z)
	var fall := (v - slope) / valance
	var fold := (0.01 + 0.03 * fall) * (sin(along * 7.3 + phase) + 0.5 * sin(along * 15.1 + phase * 1.7))
	return Vector3(along, bar.y - (v - slope), bar.z + fold)


## How far down the hem is there (m down the cloth): scalloped, a foot a scallop.
func hem(x: float) -> float:
	return slope + valance * (0.7 + 0.3 * sqrt(absf(sin(x * PI / 0.305))))


func _ready() -> void:
	_frame = global_transform
	_box = _bounds()
	if not Events.exploded.is_connected(_on_exploded):
		Events.exploded.connect(_on_exploded)
		Events.doused.connect(_on_doused)
		Events.member_cut.connect(_on_member_cut)
	if down or _area != null:
		return
	_look_t = _rng.randf() * LOOK_EVERY
	_astray_t = _rng.randf() * 0.15
	_area = Area3D.new()
	_area.name = "Over"
	_area.collision_layer = 0
	_area.collision_mask = Layers.WORLD | Layers.DEBRIS | Layers.RAGDOLL | Layers.PEOPLE
	_area.monitorable = false
	var box := BoxShape3D.new()
	box.size = Vector3(length, 0.9, slope)
	var cs := CollisionShape3D.new()
	cs.shape = box
	cs.transform = Transform3D(_slope_basis(), (head + bar) * 0.5) * Transform3D(Basis(), Vector3.UP * 0.15)
	_area.add_child(cs)
	_area.body_entered.connect(_entered)
	_area.body_exited.connect(func(b: Node3D) -> void: _on.erase(b))
	add_child(_area)


## The slope's own frame: y out of its top face, z down it.
func _slope_basis() -> Basis:
	var z := (bar - head).normalized()
	return Basis(Vector3.RIGHT, z.cross(Vector3.RIGHT), z)


func _bounds() -> AABB:
	var b := AABB(global_transform * (head + Vector3.LEFT * length * 0.5), Vector3.ZERO)
	for p: Vector3 in [head + Vector3.RIGHT * length * 0.5, bar + Vector3(-length * 0.5, -valance, 0.06), bar + Vector3(length * 0.5, -valance, 0.06)]:
		b = b.expand(global_transform * p)
	if loose != null:
		b = b.merge(_mesh.get_aabb())
	return b.grow(0.12)


func _physics_process(delta: float) -> void:
	var t := Prof.start()
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t += LOOK_EVERY
		_look()
	if not _on.is_empty():
		_press(delta)
	if alight():
		_burn(delta)
	if awake:
		_work(delta)
	Prof.stop(&"canvas", t)


## The table of holes to the card, at the frame's end.
func _show_holes() -> void:
	if material.get_shader_parameter(&"holed") != true:
		material.set_shader_parameter(&"holed", true)
	set_process(true)


func _process(_delta: float) -> void:
	var u := Time.get_ticks_usec()
	if holes.send():
		_spend(&"send", u)
	set_process(false)


func _spend(what: StringName, since: int) -> void:
	cost[what] = maxi(int(cost.get(what, 0)), Time.get_ticks_usec() - since)


## Now and then: is its beam still there, is there flame by it?
func _look() -> void:
	wet = maxf(wet - LOOK_EVERY * 0.004, 0.0)
	if not down and not held():
		fall()
	if not alight() and not spent:
		_feel_fire()


# --- What holds it -------------------------------------------------------------------------------------

## Its beam, or a piece of it that it's still laced to, stands.
func held() -> bool:
	if structure == null or not is_instance_valid(structure):
		return true
	for id in holders:
		var m: StructureMember = (structure as Structure).members.get(id)  # (resting as a row: nobody's touched it)
		if m == null or not (m.broken or m.consumed):
			return true
	return false


func _on_member_cut(old: Node, pieces: Array) -> void:
	if down or not (old as StructureMember).member_id in holders:
		return
	for m: StructureMember in pieces:
		if is_instance_valid(m) and m.world_aabb().grow(0.04).intersects(AABB(global_transform * head, Vector3.ZERO).grow(length * 0.5)):
			holders.append(m.member_id)


## It comes down: its iron a body, its cloth still laced to that.
func fall() -> void:
	if down:
		return
	down = true
	var u := Time.get_ticks_usec()
	_on.clear()
	_pressed.clear()
	if _area != null:
		_area.queue_free()
		_area = null
	_wake()
	var at := global_transform
	body = RigidBody3D.new()
	body.name = "Fallen%s" % name
	body.collision_layer = Layers.WORLD
	body.collision_mask = Layers.WORLD | Layers.PEOPLE | Layers.BODY_PARTS
	body.mass = 6.0 + 7.0 * length  # (the iron; the cloth's two kilos ride on it)
	body.continuous_cd = true
	body.set_meta(&"ballistic_thickness", 0.0)  # (three thin bars: a ball goes on; its cloth is ThinCloth's)
	body.add_to_group(&"fallen")
	# What it lies on: its arms, and its two bars.
	var lies := [[Vector3(length, 0.04, 0.04), Transform3D(Basis(), bar)], [Vector3(length, 0.04, 0.04), Transform3D(Basis(), head)]]
	for x: float in [-0.5, 0.0, 0.5]:
		lies.append([Vector3(0.04, 0.04, slope), Transform3D(_slope_basis(), (head + bar) * 0.5 + Vector3(x * (length - 0.03), -0.085, 0))])
	for s: Array in lies:
		var box := BoxShape3D.new()
		box.size = s[0]
		var cs := CollisionShape3D.new()
		cs.shape = box
		cs.transform = s[1]
		body.add_child(cs)
	PartsSync.toucher(body)
	var host: Node = structure.get_parent() if is_instance_valid(structure) and structure.get_parent() != null else get_parent()
	host.add_child(body)
	body.global_transform = at
	# One end lets go first: it comes down turning.
	_side = -1.0 if _rng.randf() < 0.5 else 1.0
	body.angular_velocity = at.basis * Vector3(_rng.randf_range(-0.5, 0.9), _side * _rng.randf_range(0.3, 0.8), _side * _rng.randf_range(0.9, 1.7))
	reparent(body, true)
	var t := CanvasTuning.t()
	var off := int(sheet.cols * t.falls_off)
	sheet.slack = maxf(sheet.slack, t.slack_down)
	sheet.unlace(0 if _side < 0.0 else sheet.cols - off, off if _side < 0.0 else sheet.cols - 1)
	sheet.unseam(sheet.cols * 3 / 4 if _side < 0.0 else 0, sheet.cols - 1 if _side < 0.0 else sheet.cols / 4)
	StreetFront.reshade(structure)
	_spend(&"fall", u)


# --- Balls and water ----------------------------------------------------------------------------------

func near(from: Vector3, to: Vector3) -> bool:
	return not spent and (_box.has_point(from) or _box.intersects_segment(from, to) != null)


func take_ball(from: Vector3, to: Vector3, diameter: float) -> float:
	var u := Time.get_ticks_usec()
	var t := CanvasTuning.t()
	var lost := 0.0
	for x: Array in _crossings(from, to):
		# (slantwise it goes through a longer slot; the table keeps round holes, as wide as that's mean)
		holes.add(x[1], diameter * 0.5 * t.hole_share * sqrt(clampf(1.0 / maxf(x[2], 0.1), 1.0, 2.0)))
		lost += t.ball_cost
	if lost > 0.0:
		_show_holes()
	_spend(&"ball", u)
	return lost


func meets(from: Vector3, to: Vector3) -> Vector3:
	var best := Vector3.INF
	for x: Array in _crossings(from, to):
		if best == Vector3.INF or from.distance_squared_to(x[0]) < from.distance_squared_to(best):
			best = x[0]
	return best


## Where a line goes through cloth that's there: [[world, in the weave, how square on], ...]. Where the cloth hangs
## as made, by the two planes it's near; a flap's squares one by one.
func _crossings(from: Vector3, to: Vector3) -> Array:
	var out: Array = []
	var inv := global_transform.affine_inverse()
	var a := inv * from
	var b := inv * to
	var way := (b - a).normalized()
	if not (down and loose != null):
		var z := (bar - head).normalized()
		var n := Vector3.RIGHT.cross(z)
		for side in 2:
			var nn := n if side == 0 else Vector3.BACK
			var o := head if side == 0 else bar
			var da := nn.dot(a - o)
			var db := nn.dot(b - o)
			if absf(da - db) < 1e-6:
				continue
			# The plane, then the cloth's own sag off it there, twice.
			var off := 0.0
			var at := Vector2.ZERO
			var f := 0.0
			var sag := 0.0
			for pass_n in 4:
				f = (da - off) / (da - db)
				var p := a.lerp(b, f)
				at = Vector2(p.x + length * 0.5, z.dot(p - head) if side == 0 else slope + bar.y - p.y)
				if side == 1:
					off = nn.dot(surface(clampf(at.x, 0.0, length), clampf(at.y, slope + 0.001, slope + valance)) - o)
					continue
				# (it sags straight down, so what hangs there is from a little higher up the cloth)
				var v := clampf(at.y + sag * z.y, 0.0, slope)
				sag = head.y + z.y * v - surface(clampf(at.x, 0.0, length), v).y
				at.y += sag * z.y
				off = -sag * nn.y
			if f < 0.0 or f > 1.0 or (side == 0 and at.y > slope) or (side == 1 and at.y < slope) or not there(at):
				continue
			if loose != null and _astray.has(sheet.square_at(at)):
				continue
			out.append([global_transform * a.lerp(b, f), at, absf(way.dot(nn))])
	if loose != null:
		for hit: Array in sheet.meet(_astray, from, to):
			if there(hit[1]):
				out.append([hit[0], hit[1], 0.8])
	return out


## Is there cloth at a place in the weave: on the sheet, over the hem, not shot out, burnt or torn away?
func there(at: Vector2) -> bool:
	if at.x < 0.0 or at.x > length or at.y < 0.0 or at.y > hem(at.x):
		return false
	return not holes.open_at(at) and burnt(at) > 0.0 and not sheet.gone[sheet.square_at(at)]


# --- What lands on it ---------------------------------------------------------------------------------

func _entered(b: Node3D) -> void:
	if b is StaticBody3D or b is AnimatableBody3D or down or spent:
		return
	if not (b is RigidBody3D or (b is CharacterBody3D and b.get(&"velocity") != null)):
		return
	var n := global_basis * _slope_basis().y
	_on[b] = 1 if n.dot(_middle(b) - global_transform * head) > 0.0 else -1


static func _middle(b: Node3D) -> Vector3:
	return b.global_position + (Vector3.UP * 0.9 if b is CharacterBody3D else Vector3.ZERO)


## Half a body's reach along a way `n` (world) from its middle, and round it: (along, round).
static func _half(b: Node3D, n: Vector3) -> Vector2:
	if b is CharacterBody3D:
		return Vector2(absf(n.y) * 0.9 + 0.25 * sqrt(maxf(1.0 - n.y * n.y, 0.0)), 0.28)
	if b.has_meta(&"canvas_half"):
		var box: Vector3 = b.get_meta(&"canvas_half")
		var along := absf(b.global_basis.x.dot(n)) * box.x + absf(b.global_basis.y.dot(n)) * box.y + absf(b.global_basis.z.dot(n)) * box.z
		return Vector2(along, minf(maxf(box.x, box.z), maxf(box.y, minf(box.x, box.z))))
	var bounds := AABB()
	var first := true
	for c in b.get_children():
		var cs := c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var h := Vector3.ONE * 0.1
		if cs.shape is BoxShape3D:
			h = (cs.shape as BoxShape3D).size * 0.5
		elif cs.shape is SphereShape3D:
			h = Vector3.ONE * (cs.shape as SphereShape3D).radius
		elif cs.shape is CapsuleShape3D:
			h = Vector3((cs.shape as CapsuleShape3D).radius, (cs.shape as CapsuleShape3D).height * 0.5, (cs.shape as CapsuleShape3D).radius)
		elif cs.shape is CylinderShape3D:
			h = Vector3((cs.shape as CylinderShape3D).radius, (cs.shape as CylinderShape3D).height * 0.5, (cs.shape as CylinderShape3D).radius)
		elif cs.shape is ConvexPolygonShape3D:
			h = Vector3.ZERO
			for p in (cs.shape as ConvexPolygonShape3D).points:
				h = h.max(p.abs())
		var box := cs.transform * AABB(-h, h * 2.0)
		bounds = box if first else bounds.merge(box)
		first = false
	b.set_meta(&"canvas_half", bounds.position.abs().max(bounds.end.abs()))
	return _half(b, n)


func _press(delta: float) -> void:
	var u := Time.get_ticks_usec()
	var t := CanvasTuning.t()
	var inv := global_transform.affine_inverse()
	var z := (bar - head).normalized()
	var n := _slope_basis().y
	var n_world := (global_basis * n).normalized()
	var load_n := 0.0
	var joules := 0.0
	var where := Vector2.ZERO
	var round_m := 0.0
	var pressed := {}
	for b: Variant in _on.keys():
		if not is_instance_valid(b) or not (b as Node).is_inside_tree():
			_on.erase(b)
			continue
		var side: int = _on[b]
		var rb := b as RigidBody3D
		if rb != null and rb.freeze:
			continue
		var c := inv * _middle(b)
		var at := Vector2(c.x + length * 0.5, z.dot(c - head))
		if at.x < 0.0 or at.x > length or at.y < 0.0 or at.y > slope:
			continue
		var half := _half(b, n_world)
		var sag := n.dot(surface(at.x, at.y) - head.lerp(bar, at.y / slope))
		var off := (n.dot(c - head) - sag) * side  # (its middle over the cloth as it was made)
		var deep := half.x - off
		if deep <= 0.0 or deep > half.x * 2.0:
			continue
		var mass := rb.mass if rb != null else 80.0
		var speed: Vector3 = rb.linear_velocity if rb != null else b.velocity
		var into := -speed.dot(n_world) * side  # (going in, over 0)
		var push := 0.0
		if there(at) and sheet.sound(at):
			push = clampf(minf(t.give, mass * 600.0) * deep + minf(t.drag, mass * 15.0) * into, 0.0, mass * (absf(into) + 1.0) / delta)
			load_n += push
			joules += 0.5 * mass * into * into
			where += at * push
			round_m = maxf(round_m, half.y)
			if mass >= t.seen_kg:
				_dent(pressed, at, half.y, side * (off - half.x), n, n_world)
		elif into > 0.0:
			push = minf(t.rip_drag * minf(mass / 20.0, 1.0), mass * into * 0.5 / delta)
		if push > 0.0:
			if rb != null:
				if not rb.sleeping:
					rb.apply_central_force(n_world * push * side)
			else:
				b.velocity += n_world * side * push / mass * delta
	_hold_down(pressed)
	if load_n > t.strength and _tears.size() < 4:
		_tears.append([where / load_n, joules, round_m])
		_hold_down({})
	if not pressed.is_empty() or not _tears.is_empty():
		_wake()
	_spend(&"press", u)


## The sheet's points under a body, pushed to its face: `by` m off the cloth as made.
func _dent(into: Dictionary, at: Vector2, r: float, by: float, n: Vector3, _n_world: Vector3) -> void:
	var cell := Vector2(length / (sheet.cols - 1), slope / (sheet.bar))
	var mid := Vector2i((at / cell).round())
	var ri := maxi(int(r / cell.x), 0)
	var rj := maxi(int(r / cell.y), 0)
	for j in range(maxi(mid.y - rj, 1), mini(mid.y + rj, sheet.bar - 1) + 1):
		for i in range(maxi(mid.x - ri, 0), mini(mid.x + ri, sheet.cols - 1) + 1):
			var g := j * sheet.cols + i
			into[g] = global_transform * (sheet.rest[g] + n * by)


func _hold_down(pressed: Dictionary) -> void:
	if pressed.is_empty() and _pressed.is_empty():
		return
	if sheet.core != null and not sheet.stale:
		var off := PackedInt32Array()
		for g: int in _pressed:
			if not pressed.has(g):
				off.append(g)
		if not off.is_empty():
			sheet.core.pin(off, false)
			sheet.core.pin(sheet.pins, true)
		var fresh := PackedInt32Array()
		for g: int in pressed:
			if not _pressed.has(g):
				fresh.append(g)
		if not fresh.is_empty():
			sheet.core.pin(fresh, true)
	_pressed = pressed


## It tears at `at` (m along, m down) with `joules` behind it, something `round_m` round going through: down the weave
## and across it both ways, a cross torn out of true, its four flaps left hanging by the lacing and the bar.
func tear(at: Vector2, joules: float, round_m := 0.0) -> void:
	var t := CanvasTuning.t()
	var k := sqrt(clampf(joules / t.hard, 0.0, 1.0))
	var cell := Vector2(length / (sheet.cols - 1), slope / sheet.bar)
	var i := clampi(roundi(at.x / cell.x), 1, sheet.cols - 2)
	var j := clampi(roundi(at.y / cell.y), 1, sheet.bar - 1)
	var reach := t.tear_least.lerp(t.tear_most, k).max(Vector2.ONE * round_m * t.tear_round) / cell
	var cj := maxi(roundi(reach.y), 1)
	var top := maxi(j - cj, 0)
	var foot := mini(j + cj, sheet.bar)
	var edges := PackedInt32Array()
	for jj in range(top, foot):
		edges.append(sheet.edge(i, jj, true))
	_rip(i, top, i, foot)
	var right := clampi(j + _rng.randi_range(-1, 1), maxi(top, 1), mini(foot, sheet.bar - 1))
	var to_left := maxi(i - maxi(roundi(reach.x * _rng.randf_range(0.6, 1.1)), 1), 0)
	var to_right := mini(i + maxi(roundi(reach.x * _rng.randf_range(0.6, 1.1)), 1), sheet.cols - 1)
	for ii in range(to_left, i):
		edges.append(sheet.edge(ii, j, false))
	_rip(to_left, j, i, j)
	for ii in range(i, to_right):
		edges.append(sheet.edge(ii, right, false))
	_rip(i, right, to_right, right)
	_wake()
	sheet.cut(edges)
	# The lacing and the bar's seam go by it, and what's left hangs slack.
	sheet.slack = maxf(sheet.slack, t.slack_torn)
	var gives := roundi(t.pulls * k / cell.x)
	if gives > 0:
		sheet.unlace(i - _rng.randi_range(0, gives), i + _rng.randi_range(0, gives))
		if foot == sheet.bar:
			sheet.unseam(i - _rng.randi_range(0, gives), i + _rng.randi_range(0, gives))
	_show_rips()
	if not down:
		bend(at.x - length * 0.5, lerpf(t.bend_least, t.bend_most, k), t.bend_wide, 0.04 * k)


## Its front bar bent at `x` (m from its middle): `by` m down and `back` in, in a kink `wide` each side, its arms with it.
func bend(x: float, by: float, wide: float, back := 0.0) -> void:
	if bends.size() >= BENDS:
		# (bent as often as is told apart: the nearest goes further)
		var best := 0
		for k in bends.size():
			if absf(bends[k].x - x) < absf(bends[best].x - x):
				best = k
		bends[best] += Vector4(0.0, by * 0.5, 0.0, back * 0.5)
	else:
		bends.append(Vector4(x, by, wide, back))
		_bent.append(Vector4(x, 0.0, wide, 0.0))
	_wake()


## A point of its frame (its own space) where the bends have put it: the head stays, the bar goes all the way.
func bent(p: Vector3) -> Vector3:
	var s := clampf((p.z - head.z) / (bar.z - head.z), 0.0, 1.0)
	s *= s
	if s > 0.0:
		for b in _bent:
			var u := 1.0 - absf(p.x - b.x) / b.z
			if u > 0.0:
				p -= Vector3(0.0, b.y, b.w) * (u * s)
	return p


## The bends gone a little further this tick. True while any has further to go.
func _give() -> bool:
	if _bent == bends:
		return false
	for k in bends.size():
		_bent[k] = bends[k] if _bent[k].distance_squared_to(bends[k]) < 1e-5 else _bent[k].lerp(bends[k], 0.3)
	_show_bends()
	return true


func _show_bends() -> void:
	var table := _bent.duplicate()
	table.resize(BENDS)
	material.set_shader_parameter(&"bends", table)
	material.set_shader_parameter(&"bend_n", _bent.size())
	_cast_bent = PackedVector3Array()


func _rip(i0: int, j0: int, i1: int, j1: int) -> void:
	if rips.size() < RIPS:
		var a := sheet.weave[j0 * sheet.cols + i0]
		var b := sheet.weave[j1 * sheet.cols + i1]
		rips.append(Vector4(a.x, a.y, b.x, b.y))


func _show_rips() -> void:
	var table := rips.duplicate()
	table.resize(RIPS)
	material.set_shader_parameter(&"rips", table)
	material.set_shader_parameter(&"rip_n", rips.size())


func _on_exploded(at: Vector3, kg: float) -> void:
	if spent:
		return
	var near_at := Vector3.ZERO
	var d := INF
	for f: float in [-0.4, 0.0, 0.4]:
		var p := global_transform * ((head + bar) * 0.5 + Vector3.RIGHT * f * length)
		if p.distance_to(at) < d:
			d = p.distance_to(at)
			near_at = p
	var t := CanvasTuning.t()
	var kpa := Blast.overpressure_kpa(kg, maxf(d, 0.3))
	if kpa < t.blast_moves:
		return
	kpa *= Blast.shielding(self, at, near_at)
	if kpa < t.blast_moves:
		return
	_wake()
	# (2.2 kPa s over a square metre of half a kilo would throw it at hundreds of m/s: it spills the wind)
	_gust = (near_at - at).normalized() * minf(kpa * 0.5, 14.0)
	if kpa >= t.blast_tears and not down:
		var mid := (global_transform.affine_inverse() * near_at).x + length * 0.5
		for k in mini(int(kpa / t.blast_tears), 4):
			_tears.append([Vector2(clampf(mid + _rng.randf_range(-0.35, 0.35) * length, 0.1, length - 0.1), slope * _rng.randf_range(0.25, 0.8)), t.hard * _rng.randf_range(0.3, 1.0), 0.0])
	if kpa >= t.blast_strips:
		var from := _rng.randi_range(0, sheet.cols / 3)
		sheet.unlace(from, from + sheet.cols / 2)


var _gust := Vector3.ZERO


# --- Worked out --------------------------------------------------------------------------------------

func _wake() -> void:
	_still = 0.0
	_up = 0.0
	if awake or spent:
		return
	awake = true
	if loose == null:
		_frame = global_transform
		sheet.points = _frame * sheet.points
		loose = _drawn("Loose", null)
		loose.top_level = true
		loose.global_transform = Transform3D.IDENTITY
		_mesh = ArrayMesh.new()
		loose.mesh = _mesh
		material.set_shader_parameter(&"sheet", true)
		cloth.visible = false
		iron.visible = true
		_draw()
	loose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	StreetFront.reshade(structure)


## One awning tears or has its solver made again a tick, whichever asks first.
static var _turn := -1


static func _my_turn() -> bool:
	var now := Engine.get_physics_frames()
	if _turn == now:
		return false
	_turn = now
	return true


func _work(delta: float) -> void:
	_up += delta
	if not _tears.is_empty() and not sheet.stale and _my_turn():
		# One a tick, and the solver made again the next (a blast may tear all three).
		var u0 := Time.get_ticks_usec()
		var next: Array = _tears.pop_front()
		if there(next[0]) and sheet.sound(next[0]):  # (not where it's just torn)
			tear(next[0], next[1], next[2])
		_spend(&"tear", u0)
		return
	if sheet.stale or sheet.core == null:
		if not _my_turn():
			return
		var u1 := Time.get_ticks_usec()
		sheet.make()
		if sheet.core == null:
			_draw()
			_rest()  # (no plugin: torn and burnt all the same, its flaps stiff)
			return
		if not _pressed.is_empty():
			sheet.core.pin(PackedInt32Array(_pressed.keys()), true)
		_spend(&"make", u1)
		return
	var u := Time.get_ticks_usec()
	var now := global_transform
	if down and not _landed and is_instance_valid(body):
		var v := body.linear_velocity.length()
		if _fell - v > 1.2:
			_land()
		_fell = v
	if _give() or now != _frame:
		_frame = now
		var to := PackedVector3Array()
		to.resize(sheet.pins.size())
		for k in sheet.pins.size():
			to[k] = now * bent(sheet.rest[sheet.grid_of[sheet.pins[k]]])
		sheet.core.move_pins(sheet.pins, to)
		_still = 0.0
	if not _pressed.is_empty():
		sheet.core.move_pins(PackedInt32Array(_pressed.keys()), PackedVector3Array(_pressed.values()))
	if _gust != Vector3.ZERO:
		sheet.core.add_velocity(_gust)
		_gust = Vector3.ZERO
	var u1 := Time.get_ticks_usec()
	sheet.core.step(delta)
	sheet.points = sheet.core.points()
	_spend(&"solve", u1)
	if down:
		_lie()
	u1 = Time.get_ticks_usec()
	_draw()
	_spend(&"draw", u1)
	_astray_t -= delta
	if _astray_t <= 0.0:
		_astray_t = 0.15
		var u2 := Time.get_ticks_usec()
		_look_over()
		_spend(&"over", u2)
	_spend(&"step", u)
	var t := CanvasTuning.t()
	_still = _still + delta if float(sheet.core.mean_speed()) < t.rest_speed else 0.0
	if alight() or not _tears.is_empty() or (body != null and not body.sleeping and _up < 30.0):
		return
	if _still >= t.rest_after or (_up >= t.awake_most and _on.is_empty()):
		_rest()


## It hits: the corner it came down on folds and the bar kinks past the middle, away from the ground whichever way up
## it lies; what bowed it before is beaten nearly flat.
func _land() -> void:
	_landed = true
	for k in bends.size():
		bends[k].y *= 0.25
	var up := body.global_basis.inverse() * Vector3.UP
	for hit: Vector3 in [Vector3(_side * length * 0.5, _rng.randf_range(0.2, 0.34), length * 0.45),
			Vector3(-_side * length * _rng.randf_range(0.1, 0.25), _rng.randf_range(0.12, 0.2), length * 0.3)]:
		bend(hit.x, -up.y * hit.y, hit.z, -up.z * hit.y + 0.06)


## Nothing of it under the ground it's fallen on.
func _lie() -> void:
	var f := _floor()
	sheet.core.tune("floor_on", 1.0)
	sheet.core.tune("floor_y", f)


func _floor() -> float:
	if _floor_y == INF or _up < 0.05:
		var q := PhysicsRayQueryParameters3D.create(global_transform * bar + Vector3.UP * 0.2, global_transform * bar + Vector3.DOWN * 12.0, Layers.WORLD)
		q.exclude = [body.get_rid()]
		var hit := Structure.resolve(World.space(self).intersect_ray(q))
		_floor_y = (hit.position as Vector3).y if not hit.is_empty() else -1e4
	return _floor_y


var _floor_y := INF
var _side := 1.0


func _draw() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sheet.points
	if sheet.core != null and not sheet.stale:
		arrays[Mesh.ARRAY_NORMAL] = sheet.core.normals()
	else:
		var out := Transform3D(_frame.basis, Vector3.ZERO) * sheet.rest_normals
		for p in range(out.size(), sheet.points.size()):
			out.append(out[sheet.grid_of[p]])
		arrays[Mesh.ARRAY_NORMAL] = out
	arrays[Mesh.ARRAY_TEX_UV] = sheet.uv
	# (the shader works its marks out itself here, but a mesh laid out as the whole one is drawn by pipelines that are
	# already made: the first tear compiles nothing)
	if _colours.size() != sheet.points.size():
		_colours.resize(sheet.points.size())
		_colours.fill(Color.BLACK)
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_INDEX] = sheet.tris
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Still: nothing more to work out. Whole yet, it's its one mesh again; torn, it stays as it hangs and casts with the
## others (StreetFront.shade).
func _rest() -> void:
	awake = false
	var u := Time.get_ticks_usec()
	_look_over()
	if sheet.cuts.is_empty() and sheet.unlaced.is_empty() and burns.is_empty() and not down and _pressed.is_empty():
		loose.queue_free()
		loose = null
		_mesh = null
		_astray = PackedInt32Array()
		sheet.whole()
		material.set_shader_parameter(&"sheet", false)
		cloth.visible = true
		iron.visible = false
	else:
		loose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	StreetFront.reshade(structure)
	_spend(&"rest", u)


## Which of its squares aren't where they were made (all of them, fallen), and the room it takes up now.
func _look_over() -> void:
	_astray = sheet.moved(_frame, ASTRAY) if not down else sheet.standing()
	_box = _bounds()


# --- Fire --------------------------------------------------------------------------------------------

func alight() -> bool:
	for b in burns:
		if b.w > 0.0:
			return true
	return false


## How far a place in the weave is from being burnt away (m; under 0, it is). The shader's the same sum.
func burnt(at: Vector2) -> float:
	var t := CanvasTuning.t()
	var least := INF
	for b in burns:
		var d := Vector2(at.x - b.x, at.y - b.y)
		d.y /= t.burn_up if d.y < 0.0 else t.burn_down
		least = minf(least, d.length() - b.z)
	return least


## Flame by it long enough lights it, where the flame is.
func _feel_fire() -> void:
	var fire := FireSystem.find(get_tree())
	if fire == null or (fire.active.is_empty() and fire.spills.is_empty()):
		_hot = 0.0
		return
	var t := CanvasTuning.t()
	var best := INF
	var where := Vector2.ZERO
	if int(fire.fire_near(_box.get_center(), _box.size.length() * 0.5 + t.catch_reach).count) > 0:
		for f: float in [0.02, 0.35, 0.65, 0.98]:
			for v: float in [0.02, 0.98]:
				var at := Vector2(f * length, v * slope)
				if not there(at):
					continue
				var p := sheet.place(at) if loose != null else global_transform * surface(at.x, at.y)
				var d := float(fire.fire_near(p, t.catch_reach).distance)
				if d < best:
					best = d
					where = at
	if best > t.catch_reach:
		_hot = maxf(_hot - LOOK_EVERY, 0.0)
		return
	_hot += LOOK_EVERY / (t.wet_slows if wet > 0.05 else 1.0)
	if _hot >= t.catch_seconds:
		ignite(where)


## It catches at `at` (m along, m down).
func ignite(at: Vector2) -> void:
	if spent:
		return
	_hot = 0.0
	if burns.size() >= BURNS:
		var best := 0
		for k in burns.size():
			if Vector2(burns[k].x, burns[k].y).distance_to(at) - burns[k].z < Vector2(burns[best].x, burns[best].y).distance_to(at) - burns[best].z:
				best = k
		burns[best].w = 1.0
	else:
		burns.append(Vector4(at.x, at.y, 0.02, 1.0))
	_flames_t = 0.0
	_wake()
	_show_burns()


func _show_burns() -> void:
	var table := PackedVector4Array(burns)
	table.resize(BURNS)
	material.set_shader_parameter(&"burns", table)
	material.set_shader_parameter(&"burn_n", burns.size())


func _burn(delta: float) -> void:
	var u := Time.get_ticks_usec()
	var t := CanvasTuning.t()
	if not _water.is_empty():
		_quench()
	if _hold > 0.0:
		_hold -= delta
	else:
		for k in burns.size():
			if burns[k].w > 0.0:
				burns[k].z += t.burn_rate * delta
	_show_burns()
	# A share of its squares looked at a tick: those burnt through are gone, and a few times a second what's left
	# is worked out without them.
	for n in 24:
		_squares_at = (_squares_at + 1) % sheet.gone.size()
		if not sheet.gone[_squares_at]:
			var g := (_squares_at / (sheet.cols - 1)) * sheet.cols + _squares_at % (sheet.cols - 1)
			if burnt((sheet.weave[g] + sheet.weave[g + sheet.cols + 1]) * 0.5) < -0.07:
				_lost.append(_squares_at)
	_lost_t -= delta
	if _lost_t <= 0.0 and not _lost.is_empty() and not sheet.stale:
		_lost_t = 0.4
		sheet.lose(_lost.slice(0, 16))
		_lost = _lost.slice(16)
	_spend(&"burn", u)
	_flames_t -= delta
	if _flames_t <= 0.0 and _my_turn():
		_flames_t = FLAMES_EVERY
		u = Time.get_ticks_usec()
		_tend_flames()
		_spend(&"flames", u)


## Its fires kept on the burning edge: each goes to the edge nearest where it was, clear of the others.
func _tend_flames() -> void:
	var t := CanvasTuning.t()
	var edge: Array[Vector2] = []
	for k in burns.size():
		var b := burns[k]
		if b.w <= 0.0:
			continue
		var any := false
		for n in 20:
			var way := Vector2.from_angle(TAU * n / 20.0)
			way.y *= t.burn_up if way.y < 0.0 else t.burn_down
			var at := Vector2(b.x, b.y) + way * (b.z + 0.03)
			if at.x > 0.0 and at.x < length and at.y > 0.0 and at.y < slope + valance * 0.9 and burnt(at) > 0.0:
				edge.append(at)
				any = true
		if not any and b.z > 0.3:
			burns[k].w = 0.0  # (nothing of its edge left to burn)
	var fire := FireSystem.find(get_tree())
	if fire == null:
		_done_burning()
		return
	for f in _flames.duplicate():
		if not fire.spills.has(f.fire):
			_flames.erase(f)
	var kept: Array[Dictionary] = []
	for f: Dictionary in _flames:
		var best := -1
		for k in edge.size():
			if best < 0 or edge[k].distance_squared_to(f.at) < edge[best].distance_squared_to(f.at):
				best = k
		if best < 0:
			fire.end_small_fire(f.fire)
			continue
		f.at = edge[best]
		fire.move_small_fire(f.fire, sheet.place(f.at))
		f.fire.left = 2.0
		kept.append(f)
		edge = edge.filter(func(e: Vector2) -> bool: return e.distance_to(f.at) > t.flame_radius)
	_flames = kept
	# One more at a time (the fire places what's round a new one), where there's edge with none by it.
	if _flames.size() < t.flames and not edge.is_empty():
		var at := edge[_rng.randi() % edge.size()]
		_flames.append({"at": at, "fire": fire.small_fire(sheet.place(at), t.flame_radius, 2.0, t.flame_heat)})
	_done_burning()


func _done_burning() -> void:
	if alight():
		return
	_drop_flames()
	_show_burns()
	if not sheet.gone.has(0) or sheet.gone.count(0) < sheet.cols / 2:
		spent = true
		awake = false
		loose.visible = false
		StreetFront.reshade(structure)


func _drop_flames() -> void:
	var fire := FireSystem.find(get_tree()) if is_inside_tree() else null
	if fire != null:
		for f: Dictionary in _flames:
			fire.end_small_fire(f.fire)
	_flames.clear()


func _on_doused(at: Vector3, litres: float, _put_out: int) -> void:
	if not spent and _box.grow(0.4).has_point(at):
		_water.append(Vector4(at.x, at.y, at.z, litres))
		if not alight():
			wet = minf(wet + litres / (length * slope), 1.0)
			_water.clear()


## What's been thrown on it since the last tick: what lands by a burning edge puts that out, or holds it a while.
func _quench() -> void:
	var t := CanvasTuning.t()
	var got := PackedFloat32Array()
	got.resize(burns.size())
	var inv := global_transform.affine_inverse()
	var z := (bar - head).normalized()
	for w: Vector4 in _water:
		var p := inv * Vector3(w.x, w.y, w.z)
		var at := Vector2(p.x + length * 0.5, z.dot(p - head) if p.z < bar.z - 0.1 else slope + bar.y - p.y)
		wet = minf(wet + w.w / (length * slope), 1.0)
		for k in burns.size():
			var d := at - Vector2(burns[k].x, burns[k].y)
			if burns[k].w > 0.0 and absf(d.length() - burns[k].z) < 0.7:
				got[k] += w.w
				break
	_water.clear()
	for k in burns.size():
		if got[k] <= 0.0:
			continue
		var need := t.quench_litres * minf(TAU * burns[k].z, 2.0 * (slope + valance)) + 0.5
		if got[k] >= need:
			burns[k].w = 0.0
		else:
			_hold = maxf(_hold, got[k] * t.hold_seconds)
	_flames_t = 0.0


func _exit_tree() -> void:
	super()
	if is_queued_for_deletion():
		_drop_flames()


# --- Its save ----------------------------------------------------------------------------------------

func save_dict() -> Dictionary:
	if loose == null and holes.list.is_empty() and burns.is_empty() and not down:
		return {}
	var d := {"holes": Array(holes.list)}
	if loose != null:
		d["sheet"] = sheet.to_dict(_frame)
		d["rips"] = Array(rips)
		d["bends"] = Array(bends)
		d["burns"] = burns.duplicate()
		d["spent"] = spent
	if down and is_instance_valid(body):
		d["lies"] = body.global_transform
	return d


func load_dict(d: Dictionary) -> void:
	for h: Vector3 in d.get("holes", []):
		holes.add(Vector2(h.x, h.y), h.z)
	if not holes.list.is_empty():
		_show_holes()
	if d.has("lies"):
		fall()
		body.global_transform = d.lies
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.sleeping = true
		_landed = true
	if not d.has("sheet"):
		return
	_wake()
	_frame = global_transform
	if not sheet.from_dict(d.sheet, _frame):
		_rest()
		return
	bends = PackedVector4Array(d.get("bends", []))
	_bent = bends.duplicate()
	_show_bends()
	rips = PackedVector4Array(d.get("rips", []))
	_show_rips()
	burns.assign(d.get("burns", []))
	_show_burns()
	sheet.make()
	_draw()
	spent = bool(d.get("spent", false))
	if spent:
		awake = false
		loose.visible = false
		StreetFront.reshade(structure)
	elif not alight():
		_rest()


# --- Its shadow --------------------------------------------------------------------------------------

## Its points as made (the cloth's, then the iron's) for the front's one caster (StreetFront.shade), and the
## triangles of what of that still stands, counted from `base`: all of it, its iron, or none.
func cast_index(base: int) -> PackedInt32Array:
	if _cast_from.get("base") != base:
		var at := PackedInt32Array()
		at.resize(_cast_tris.size())
		for k in at.size():
			at[k] = base + _cast_tris[k]
		_cast_from = {"base": base, "all": at, "iron": at.slice(_iron_from)}
	return _cast_from.all if cloth.visible else _cast_from.iron


## Its loose cloth's triangles, counted from `base` (counted out again only once it's been cut, or it moves up the list).
func loose_index(base: int) -> PackedInt32Array:
	if _loose_from.get("base") != base or _loose_from.get("tris") != sheet.tris:
		var at := sheet.tris.duplicate()
		for k in at.size():
			at[k] += base
		_loose_from = {"base": base, "tris": sheet.tris.duplicate(), "at": at}
	return _loose_from.at


## Its loose cloth casts there too, once it's still: moving, it casts its own.
func loose_casts() -> bool:
	return loose != null and loose.visible and not awake


## Its points as they are for that caster: as made, but for bent iron.
func cast_now() -> PackedVector3Array:
	if _bent.is_empty():
		return cast_points
	if _cast_bent.is_empty():
		_cast_bent = cast_points.duplicate()
		for k in range(_cast_tris[_iron_from], _cast_bent.size()):
			_cast_bent[k] = bent(_cast_bent[k])
	return _cast_bent


var _cast_bent := PackedVector3Array()
var cast_points := PackedVector3Array()
var _cast_tris := PackedInt32Array()
var _cast_from := {}
var _loose_from := {}
var _iron_from := 0
