class_name WeatherWash
extends Node3D
## The store wife's washing (`try weather`, #1825): a line strung across the vacant lot opposite the store, out
## on a dry day from the morning till late afternoon, moving in the wind. With weather coming on she crosses and
## fetches it in, a piece at a time; if she's late it hangs there and gets wet. Nothing goes up or comes down
## where you could see it with nobody at it.

const WHO := &"store_wife"
const LOT := "vacant_s2"
## Her spot at it, in the folk's spots while the weather's there.
const SPOT := "washing_line"
const OUT := Vector2(8.0, 17.0)
const PIECE_S := 2.4
const SHADER := "res://src/try/weather/linen.gdshader"
## Each piece: [width, drop, colour]: sheets, shirts and towels, off-white and a washed-out blue.
const PIECES := [[1.7, 1.25, Color(0.74, 0.71, 0.64)], [0.62, 0.8, Color(0.70, 0.68, 0.62)], [0.62, 0.78, Color(0.42, 0.47, 0.52)],
		[1.6, 1.2, Color(0.72, 0.70, 0.65)], [0.45, 0.6, Color(0.66, 0.60, 0.50)], [0.6, 0.82, Color(0.68, 0.66, 0.6)]]

var w: TryWeather
var up := 0
var _pieces: Array[MeshInstance3D] = []
var _mat: Array[ShaderMaterial] = []
var _next := 0.0
var _look := 0.0
var _sway := 0.0
var _built := false
## The day she took it in, so it isn't hung again the same day.
var _in_on := -1


func _ready() -> void:
	_build()
	if _built:
		(w.town.folk().data.spots as Dictionary)[SPOT] = {"lot": LOT, "at": [4.8, 6.3], "faces": [5.0, 9.0]}


func _exit_tree() -> void:
	if w != null and is_instance_valid(w) and w.town != null and w.town.folk() != null:
		(w.town.folk().data.spots as Dictionary).erase(SPOT)


func _at(a: float, b: float, over := 0.0) -> Vector3:
	return w.town.folk().lot_point(LOT, a, b, over)


## Two posts and a rope between them, a prop pole in the middle, the pieces along it.
func _build() -> void:
	if w.valley.layout.lot(LOT).is_empty():
		return
	_built = true
	var a := _at(1.4, 7.0)
	var b := _at(8.4, 8.2)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.29, 0.22)
	wood.roughness = 0.95
	for p: Vector3 in [a, b]:
		_stick(p, p + Vector3.UP * 2.1, 0.05, wood)
	var top_a := a + Vector3.UP * 2.0
	var top_b := b + Vector3.UP * 2.0
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.5, 0.43, 0.32)
	rope.roughness = 1.0
	var along := top_a.distance_to(top_b)
	var sag := func(t: float) -> Vector3: return top_a.lerp(top_b, t) + Vector3.DOWN * 0.22 * 4.0 * t * (1.0 - t)
	for i in 8:
		_stick(sag.call(i / 8.0), sag.call((i + 1) / 8.0), 0.007, rope)
	var x := 0.45
	for p: Array in PIECES:
		var mid := (x + float(p[0]) * 0.5) / along
		var q := PlaneMesh.new()
		q.orientation = PlaneMesh.FACE_Z
		q.size = Vector2(p[0], p[1])
		q.subdivide_width = 7
		q.subdivide_depth = 9
		q.center_offset = Vector3(0.0, -float(p[1]) * 0.5, 0.0)
		var m := MeshInstance3D.new()
		m.mesh = q
		var sm := ShaderMaterial.new()
		sm.shader = load(SHADER)
		sm.set_shader_parameter(&"colour", p[2])
		sm.set_shader_parameter(&"drop", p[1])
		sm.set_shader_parameter(&"seed", x)
		m.material_override = sm
		var way := (top_b - top_a).normalized()
		m.transform = Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)).orthonormalized(), sag.call(mid))
		m.visible = false
		add_child(m)
		_pieces.append(m)
		_mat.append(sm)
		x += float(p[0]) + 0.22


func _stick(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 1.15
	c.height = a.distance_to(b)
	c.radial_segments = 6
	c.rings = 0
	c.material = mat
	var m := MeshInstance3D.new()
	m.mesh = c
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	add_child(m)


## Weather on its way within the time it takes her.
func coming() -> bool:
	for e: Dictionary in w.plan.events:
		var h := float(e.from) - w.hours
		if h > -0.02 and h < w.tuning.washing_h:
			return true
	return false


## Hers while there's a line to clear (WeatherTown.shelter, before it breaks): over to it; everyone else's own.
func block(p: Dictionary, b: Dictionary) -> Dictionary:
	if StringName(p.id) != WHO or up == 0 or not _built or not coming():
		return b
	return {"from": b.from, "at": SPOT, "do": "work"}


func _process(delta: float) -> void:
	if not _built:
		return
	_sway += delta * (0.6 + float(w.now.wind) * 0.35)
	for i in up:
		_mat[i].set_shader_parameter(&"t", _sway)
		_mat[i].set_shader_parameter(&"wind", clampf(float(w.now.wind) / 14.0, 0.05, 1.3))
		_mat[i].set_shader_parameter(&"wet", clampf(float(w.now.wet), 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if not _built:
		return
	_look -= delta
	_next -= delta
	if _look > 0.0:
		return
	_look = 0.4
	var f := w.town.folk()
	var here := _at(4.8, 6.3)
	var hour := fposmod(w.hours, 24.0)
	var man: HumanBody = f.people.get(WHO)
	if up > 0 and (coming() or w.town.bad()) and man != null and is_instance_valid(man) and man.global_position.distance_to(here) < 2.2:
		if _next <= 0.0:
			_next = PIECE_S
			show_up(up - 1)
			_in_on = WeatherPlan.day_of(w.hours)
		return
	var day := WeatherPlan.day_of(w.hours)
	var out := hour >= OUT.x and hour < OUT.y and _in_on != day and not coming() and not w.town.bad() and float(w.now.wet) < 0.2
	# (Hung or taken in at the ends of the day: out of your sight, or not yet.)
	# Past her hours it's in, whatever the weather: a clock that jumped into a storm at night (a sleep) skipped her
	# taking it in.
	var past := hour < OUT.x or hour >= OUT.y
	if (out and up == 0 or not out and up > 0 and (past or not coming() and not w.town.bad())) and not f.seen_man_at(here):
		show_up(PIECES.size() if out else 0)


func show_up(n: int) -> void:
	up = clampi(n, 0, _pieces.size())
	for i in _pieces.size():
		_pieces[i].visible = i < up
