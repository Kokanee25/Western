class_name FireLook
extends Node3D
## How every fire looks (docs/briefs/flames.md, #2166): the flames, their smoke, embers, shimmer and light.
## One of these draws all of them, in three batches however many burn: the flames and smoke as cards sorted
## far to near (fire_cards.gdshader), the embers (embers.gdshader), the shaking air over the nearest few
## (shimmer.gdshader). It's told what burns and works out the rest:
##
##   var look := FireLook.of(any_node)      # the scene's one, made when first asked for
##   look.set_fire(key, {kind, at, along, height, heat, fuel, facing, smoke, merge})   # and again as it grows
##   look.drop_fire(key)                    # it dies down over a second or two
##
## - `kind` (Kind): the fire it's drawn from: SPILL a pool of burning oil, BOARD licks along a timber,
##   WINDOW out of an opening and up the wall (`facing`: the way out), ROOF a building's worth, FIGURE a man.
## - `at` its foot; `along` half its length as a vector (a rafter, a wall: cards stand along it); `height` how
##   high it stands fully grown (m); `heat` 0 to 1, how grown; `fuel` (Fuel): its smoke's colour, its heat.
## - `smoke`: how much of a column it sends up (0 none: something else draws it), `smoke_top` how high (m).
## - `merge`: a burning member's (FireFX): those near each other burn as one bigger fire, not a card a
##   board, and further off in bigger lumps still: far fires cost less.
## - `follow`: a Node3D it moves with (a man alight). `flames` false: only its smoke (SmokeColumn's).
##
## `lights` true: it lights what's near too, a few real lights shared out to the biggest fires (a fire
## FireSystem lit has FireSystem's lights). Either way they flicker by the sheets' own brightness, frame by
## frame (`level_at`). Its clock is its own (`now`), sent to the shaders, so light and flame keep step.

enum Kind { SPILL, BOARD, WINDOW, ROOF, FIGURE }
enum Fuel { PINE, PAINT, OIL, CLOTH }

const SHEETS := "res://assets/textures/fire/"
const SMOKE_LAYER := 5.0
const FPS := 30.0
## How often what burns is taken stock of, sorted and sent (s). Between, the shaders move everything.
const EVERY := 0.1
## A burning town takes stock less often (its fires change over seconds): this much longer a burning thing (s).
const EVERY_EACH := 0.0003
const TUNING := "res://config/fire_look.tres"

class Fire:
	var kind := 0
	var at := Vector3.ZERO
	var along := Vector3.ZERO
	var height := 1.0
	var heat := 1.0
	var fuel := 0
	var facing := Vector3.ZERO
	var smoke := 0.0
	var sends := 0.0  # a lump's own share of its building's column
	var smoke_top := 6.0
	var merge := false
	var flames := true  # false: only its smoke (SmokeColumn)
	var follow: Node3D
	var follows := false
	var seed_ := 0.0
	var shown := 0.0  # its heat as drawn, easing to `heat`
	var windy := 1.0  # its share of the wind: under a roof, hardly any
	var tried := Vector3.INF  # where that was last looked at
	var dying := false


static var _sheets_meta: Dictionary
static var _cards_mat: ShaderMaterial
static var _embers_mat: ShaderMaterial
static var _shimmer_mat: ShaderMaterial

var tuning: FireLookTuning
var lights := false
## The fire's clock (s of game time).
var now := 0.0

var _fires := {}  # key -> Fire
var _lumps := {}  # cell -> Fire, what merging fires burn as
var _columns := {}  # cell -> Fire, the smoke the lumps there send up between them
var _cards: MultiMeshInstance3D
var _embers: MultiMeshInstance3D
var _shimmer: MultiMeshInstance3D
var _wait := 0.0
var _wind := Vector3.ZERO
var _indoor_wind := 0.05
var _untried: Array[Fire] = []  # to be looked up from, for a roof over them
var _lights: Array[OmniLight3D] = []
var _sun: Array = []  # the scene's directional lights
var _env: Environment
var _light_wait := 0.0


## The scene's fire look: found by its group, else made beside `near`'s scene root (under the same viewport).
static func of(near: Node) -> FireLook:
	var tree := near.get_tree()
	for n in tree.get_nodes_in_group(&"fire_look"):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and n.get_viewport() == near.get_viewport():
			return n
	var look := FireLook.new()
	look.name = "FireLook"
	var parent: Node = near
	while parent.get_parent() != null and not parent.get_parent() is Viewport:
		parent = parent.get_parent()
	parent.add_child(look)
	return look


func _init() -> void:
	add_to_group(&"fire_look")


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	tuning = load(TUNING)
	var smoke: Resource = load("res://config/smoke.tres")
	_wind = smoke.get(&"wind") if smoke else Vector3.ZERO
	_indoor_wind = smoke.get(&"indoor_wind") if smoke else 1.0
	_shimmer = _batch(shimmer_material(), "Shimmer")
	_cards = _batch(cards_material(), "Cards")
	_embers = _batch(embers_material(), "Embers")
	_put_material_dials()


func _batch(mat: ShaderMaterial, called: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 2000, 8000))
	var mi := MultiMeshInstance3D.new()
	mi.name = called
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visible = false
	add_child(mi)
	return mi


static func meta() -> Dictionary:
	if _sheets_meta.is_empty():
		_sheets_meta = JSON.parse_string(FileAccess.get_file_as_string(SHEETS + "fire_sheets.json"))
	return _sheets_meta


static func _type(kind: int) -> Dictionary:
	var m := meta()
	return m.types[m.order[kind]]


static func cards_material() -> ShaderMaterial:
	if _cards_mat == null:
		_cards_mat = ShaderMaterial.new()
		_cards_mat.shader = load("res://src/fire/fire_cards.gdshader")
		_cards_mat.render_priority = 1
		_cards_mat.set_shader_parameter(&"sheets", load(SHEETS + "fire_sheets.png"))
		_cards_mat.set_shader_parameter(&"motion", load(SHEETS + "fire_motion.png"))
		var ranges := PackedFloat32Array()
		for i in Kind.size():
			ranges.append(float(_type(i).mv_range))
		_cards_mat.set_shader_parameter(&"mv_range", ranges)
		_cards_mat.set_shader_parameter(&"rounded", PackedFloat32Array([0.07, 0.02, 0.03, 0.03, 0.01]))
		_cards_mat.set_shader_parameter(&"fps", FPS)
	return _cards_mat


static func embers_material() -> ShaderMaterial:
	if _embers_mat == null:
		_embers_mat = ShaderMaterial.new()
		_embers_mat.shader = load("res://src/fire/embers.gdshader")
		_embers_mat.render_priority = 2
	return _embers_mat


static func shimmer_material() -> ShaderMaterial:
	if _shimmer_mat == null:
		_shimmer_mat = ShaderMaterial.new()
		_shimmer_mat.shader = load("res://src/fire/shimmer.gdshader")
		_shimmer_mat.render_priority = 0
	return _shimmer_mat


func _put_material_dials() -> void:
	var c := cards_material()
	c.set_shader_parameter(&"energy", tuning.flame_energy)
	c.set_shader_parameter(&"flame_of", PackedVector3Array(tuning.flame_colours))
	c.set_shader_parameter(&"smoke_glow", tuning.smoke_glow)
	c.set_shader_parameter(&"room_glow", tuning.smoke_room_glow)
	c.set_shader_parameter(&"body", tuning.flame_body)
	var smokes: Array[Vector4] = []
	for i in Fuel.size():
		var col: Color = tuning.smoke_colours[i].srgb_to_linear()
		smokes.append(Vector4(col.r, col.g, col.b, tuning.smoke_cover[i]))
	c.set_shader_parameter(&"smoke_of", smokes)
	c.set_shader_parameter(&"cooler", PackedFloat32Array(tuning.cooler))
	embers_material().set_shader_parameter(&"energy", tuning.ember_energy)
	for m: ShaderMaterial in [c, embers_material()]:
		m.set_shader_parameter(&"wind", _wind)


# --- What burns -----------------------------------------------------------------------------------

func set_fire(key: Variant, d: Dictionary) -> void:
	var f: Fire = _fires.get(key)
	if f == null:
		f = Fire.new()
		f.seed_ = fposmod(float(hash(key) % 9973) * 0.6180339, 1.0)
		f.shown = float(d.get("shown", 0.0))
		_fires[key] = f
	f.dying = false
	f.kind = d.get("kind", f.kind)
	f.at = d.get("at", f.at)
	f.along = d.get("along", f.along)
	f.height = d.get("height", f.height)
	f.heat = clampf(d.get("heat", f.heat), 0.0, 1.0)
	f.fuel = d.get("fuel", f.fuel)
	f.facing = d.get("facing", f.facing)
	f.smoke = d.get("smoke", f.smoke)
	f.smoke_top = d.get("smoke_top", f.smoke_top)
	f.merge = d.get("merge", f.merge)
	f.flames = d.get("flames", f.flames)
	if d.has("follow"):
		f.follow = d.follow
		f.follows = f.follow != null


func drop_fire(key: Variant) -> void:
	if _fires.has(key):
		(_fires[key] as Fire).dying = true


func has_fire(key: Variant) -> bool:
	return _fires.has(key) and not (_fires[key] as Fire).dying


func fire(key: Variant) -> Fire:
	return _fires.get(key)


func _process(delta: float) -> void:
	if _fires.is_empty() and _lumps.is_empty() and _columns.is_empty():
		if _cards.visible:
			_cards.visible = false
			_embers.visible = false
			_shimmer.visible = false
			for l in _lights:
				l.visible = false
		return
	var t := Prof.start()
	now += delta
	cards_material().set_shader_parameter(&"now", now)
	embers_material().set_shader_parameter(&"now", now)
	shimmer_material().set_shader_parameter(&"now", now)
	# Taking stock is shared out over the frames between: one part a frame, so a street alight never spikes.
	_wait -= delta
	if _part == 0 and _wait <= 0.0:
		var every := EVERY + EVERY_EACH * _fires.size()
		_dt = every - _wait
		_wait = every
		_part = 1
	if _part > 0:
		_do_part(_part, _dt)
		_part = (_part + 1) % (PARTS + 1)
	_flicker()
	Prof.stop(&"fire_look", t)


## Everything as it is now, at once (a still, a test): no easing.
func settle() -> void:
	for f: Fire in _fires.values():
		f.shown = 0.0 if f.dying else f.heat
	_step(0.0)
	for f: Fire in _lumps.values():
		f.shown = f.heat
	_step(0.0)
	_wait = EVERY


func _step(dt: float) -> void:
	for i in PARTS:
		_do_part(i + 1, dt)


const PARTS := 7
var _part := 0
var _dt := 0.0
var _sums := {}
var _buffer := PackedFloat32Array()  # the cards so far, between the two halves of `_draw`
var _drawn: Array[Fire] = []
var _order := PackedVector2Array()  # (minus how far off squared, which of _drawn), far to near

func _do_part(which: int, dt: float) -> void:
	match which:
		1:
			for key: Variant in _fires.keys():
				var f: Fire = _fires[key]
				if f.follows:
					if is_instance_valid(f.follow):
						f.at = f.follow.global_position
					else:
						f.dying = true
				_ease(f, dt)
				if f.dying and f.shown < 0.02:
					_fires.erase(key)
		2:
			_sum(_eye())
		3:
			_merge(dt)
			_drawn.clear()
			for f: Fire in _fires.values():
				if not f.merge:
					_shelter(f)
					_drawn.append(f)
			for f: Fire in _lumps.values():
				_drawn.append(f)
			for f: Fire in _columns.values():
				_drawn.append(f)
		4:
			_draw(_drawn, _eye(), 0)
		5:
			_draw(_drawn, _eye(), 1)
		6:
			_draw_sparks()
		7:
			_light_wait -= dt
			if _light_wait <= 0.0 or dt == 0.0:
				_light_wait = 0.5
				_read_light()
				_place_lights(_drawn, _eye())


func _ease(f: Fire, dt: float) -> void:
	var want := 0.0 if f.dying else f.heat
	f.shown = lerpf(f.shown, want, 1.0 - exp(-dt * (tuning.dies if want < f.shown else tuning.catches)))


## A fire of its own (a spill, a lamp, a man) in a room isn't blown about: looked up in the next physics step, and
## again when it's moved. One out of an opening is outside; a burning building's own smoke is drawn outside it.
func _shelter(f: Fire) -> void:
	if f.at.distance_squared_to(f.tried) < 1.0:
		return
	f.tried = f.at
	_untried.append(f)
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	var gun_smoke: GDScript = load("res://src/effects/gun_smoke.gd")  # (by name it needs the autoloads, which a tool's script hasn't yet)
	for f in _untried:
		f.windy = _indoor_wind if f.facing == Vector3.ZERO and gun_smoke._is_indoors(self, f.at + Vector3.UP * 0.3) else 1.0
	_untried.clear()
	set_physics_process(false)


func _eye() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam else Vector3.ZERO


## Burning members into lumps: those in one cell (by what kind of fire they are) burn as one, as long as they
## reach between them, higher the more of them there are. The cells are bigger the further off.
func _sum(eye: Vector3) -> void:
	var sums := {}  # cell -> [heat, foot, low, high, tallest, count, first Fire, its most smoke]
	_sums = sums
	for f: Fire in _fires.values():
		if not f.merge or f.shown < 0.01:
			continue
		var d := f.at.distance_to(eye)
		var cell := tuning.lump_near if d < tuning.near_m else (tuning.lump_mid if d < tuning.far_m else tuning.lump_far)
		var c := Vector3i((f.at / Vector3(cell, cell * 1.4, cell)).round())
		var key := [c, f.kind, cell, f.facing.round()]
		var s: Array = sums.get(key, [])
		if s.is_empty():
			s = [0.0, Vector3.ZERO, Vector3.INF, -Vector3.INF, 0.0, 0, f, 0.0]
			sums[key] = s
		var ends := f.along.abs()
		s[0] += f.shown
		s[1] += f.at * f.shown
		s[2] = (s[2] as Vector3).min(f.at - ends)
		s[3] = (s[3] as Vector3).max(f.at + ends)
		s[4] = maxf(s[4], f.height * lerpf(0.6, 1.0, f.shown))
		s[5] += 1
		s[7] = maxf(s[7], f.smoke)


func _merge(dt: float) -> void:
	var sums := _sums
	for key: Variant in _lumps.keys():
		if not sums.has(key):
			(_lumps[key] as Fire).dying = true
	for key: Array in sums:
		var s: Array = sums[key]
		var first: Fire = s[6]
		var l: Fire = _lumps.get(key)
		if l == null:
			l = Fire.new()
			l.seed_ = fposmod(float(hash(key[0]) % 9973) * 0.6180339, 1.0)
			_lumps[key] = l
		var span: Vector3 = s[3] - s[2]
		span.y = 0.0
		var foot: Vector3 = s[1] / maxf(s[0], 0.001)
		# Along the way its members spread (the longer of their box's sides).
		var along := Vector3(span.x, 0, 0) if span.x > span.z else Vector3(0, 0, span.z)
		if s[5] == 1:
			along = first.along
			along.y = 0.0
		else:
			along = along * 0.5
		along = along.limit_length(float(key[2]) * 0.9)
		var fresh := l.shown <= 0.0
		var k := 1.0 if fresh or dt == 0.0 else 1.0 - exp(-dt * 1.5)
		l.at = l.at.lerp(foot, k)
		l.along = l.along.lerp(along, k)
		l.height = lerpf(l.height, minf(float(s[4]) * (1.0 + tuning.lump_grows * log(float(s[5]))), tuning.tallest), k)
		l.kind = first.kind
		if l.kind == Kind.BOARD and l.height > tuning.roof_from:
			l.kind = Kind.ROOF
		l.fuel = first.fuel
		l.facing = first.facing
		l.sends = s[7]
		l.heat = clampf(float(s[0]) / float(s[5]) * (0.75 + 0.25 * minf(float(s[5]), 4.0) / 4.0) + 0.05, 0.0, 1.0)
		l.dying = false
	for key: Variant in _lumps.keys():
		var l: Fire = _lumps[key]
		_ease(l, dt)
		if l.dying and l.shown < 0.02:
			_lumps.erase(key)
	_gather_smoke(dt)


## The lumps' smoke: they don't each send up a thread of it, those within a building's reach (`smoke_cell`)
## send up one column between them, as wide as they stand and higher the more of them burn.
func _gather_smoke(dt: float) -> void:
	var cells := {}  # cell -> [weight, foot, low, high, most, first Fire]
	for l: Fire in _lumps.values():
		if l.sends <= 0.0:
			continue
		var c := Vector2i(roundi(l.at.x / tuning.smoke_cell), roundi(l.at.z / tuning.smoke_cell))
		var s: Array = cells.get(c, [])
		if s.is_empty():
			s = [0.0, Vector3.ZERO, Vector3.INF, -Vector3.INF, 0.0, l]
			cells[c] = s
		var w := l.shown * l.height * l.height
		var top := l.at + Vector3.UP * l.height * 0.5
		s[0] += w
		s[1] += top * w
		s[2] = (s[2] as Vector3).min(l.at - l.along.abs())
		s[3] = (s[3] as Vector3).max(l.at + l.along.abs())
		s[4] = maxf(s[4], l.sends)
	for c: Variant in _columns.keys():
		if not cells.has(c):
			(_columns[c] as Fire).dying = true
	for c: Vector2i in cells:
		var s: Array = cells[c]
		var f: Fire = _columns.get(c)
		if f == null:
			f = Fire.new()
			f.seed_ = fposmod(float(hash(c) % 9973) * 0.6180339, 1.0)
			f.flames = false
			_columns[c] = f
		var span: Vector3 = s[3] - s[2]
		span.y = 0.0
		var foot: Vector3 = s[1] / maxf(s[0], 0.001)
		f.at = foot if f.shown <= 0.0 or dt == 0.0 else f.at.lerp(foot, 1.0 - exp(-dt))
		f.along = Vector3(span.length() * 0.5, 0.0, 0.0)
		f.height = 1.0
		f.fuel = (s[5] as Fire).fuel
		f.smoke = 1.0
		f.smoke_top = clampf(3.0 + 3.2 * sqrt(float(s[0])), 3.0, tuning.smoke_highest)
		f.heat = clampf(float(s[4]) * (0.6 + 0.4 * sqrt(float(s[0]))), 0.0, 1.0)
		f.dying = false
	for c: Variant in _columns.keys():
		var f: Fire = _columns[c]
		_ease(f, dt)
		if dt == 0.0:
			f.shown = 0.0 if f.dying else f.heat
		if f.dying and f.shown < 0.02:
			_columns.erase(c)


# --- Drawing --------------------------------------------------------------------------------------

func _draw(fires: Array[Fire], eye: Vector3, half: int) -> void:
	if half == 0:
		_order.clear()
		_buffer.clear()
		for i in fires.size():
			_order.append(Vector2(-fires[i].at.distance_squared_to(eye), i))
		_order.sort()
	var cards := _buffer
	var middle := _order.size() / 2
	for k in range(0 if half == 0 else middle, middle if half == 0 else _order.size()):
		var v := _order[k]
		var f := fires[int(v.y)]
		var far := sqrt(-v.x)
		if f.smoke > 0.0:
			_smoke_cards(cards, f, far)
		if f.flames:
			_flame_cards(cards, f, far, eye)
	if half == 1:
		_send(_cards, cards)


## The embers and the shaking air, nearest fires first (from `_draw`'s order).
func _draw_sparks() -> void:
	var sparks := PackedFloat32Array()
	var shakes := PackedFloat32Array()
	var room := tuning.embers_most
	var shaking := 0
	for k in range(_order.size() - 1, -1, -1):
		var f := _drawn[int(_order[k].y)]
		if not f.flames:
			continue
		var d := sqrt(-_order[k].x)
		var n := mini(_ember_count(f, d), room)
		room -= n
		for i in n:
			_put(sparks, f.at, Vector3(maxf(f.along.length() * 1.6, f.height * 0.25), f.height * 2.6 + 1.0, 1.6 + 1.1 * sqrt(f.height)),
					Vector3(fposmod(f.seed_ + i * 0.7548777, 1.0) * 50.0, tuning.ember_size, f.shown), Vector3.ZERO)
		# The shaking air only over the nearest few.
		if d < tuning.shimmer_m and shaking < tuning.shimmers:
			shaking += 1
			var strong := f.shown * (1.0 - smoothstep(tuning.shimmer_m * 0.6, tuning.shimmer_m, d))
			_put(shakes, f.at + Vector3.UP * f.height * 0.3, Vector3(_width(f) * 1.3 + f.along.length() * 2.0, f.height * 2.0, strong), Vector3(f.seed_, 0, 0), Vector3.ZERO)
		if room <= 0 and (shaking >= tuning.shimmers or d >= tuning.shimmer_m):
			break
	_send(_embers, sparks)
	_send(_shimmer, shakes)


## One instance: the shader's numbers in its transform's columns, its foot the origin (row by row, as a
## MultiMesh's buffer is).
static func _put(out: PackedFloat32Array, at: Vector3, x: Vector3, y: Vector3, z: Vector3) -> void:
	out.append_array(PackedFloat32Array([x.x, y.x, z.x, at.x, x.y, y.y, z.y, at.y, x.z, y.z, z.z, at.z]))


func _send(batch: MultiMeshInstance3D, buffer: PackedFloat32Array) -> void:
	var n := buffer.size() / 12
	batch.visible = n > 0
	if n == 0:
		return
	var mm := batch.multimesh
	if mm.instance_count < n or mm.instance_count > n * 4 + 64:
		mm.instance_count = nearest_po2(maxi(n, 16))
	mm.visible_instance_count = n
	buffer.resize(mm.instance_count * 12)
	mm.buffer = buffer


## One flame's width for its height, as its sheet's shape has it.
static func _width(f: Fire) -> float:
	var s: Array = _type(f.kind).size
	return f.height * float(s[0]) / float(s[1])


func _flame_cards(out: PackedFloat32Array, f: Fire, far: float, eye: Vector3) -> void:
	var grown := lerpf(0.35, 1.0, f.shown) * minf(f.shown * 6.0, 1.0)
	var h := f.height * grown
	var w := _width(f) * lerpf(0.6, 1.0, f.shown)
	var half := f.along.length()
	var n := clampi(ceili(half * 2.0 / maxf(w * tuning.card_step, 0.05)), 1, tuning.cards_near if far < tuning.near_m else (tuning.cards_mid if far < tuning.far_m else 1))
	if n == 1 and half * 2.0 > w:
		w = lerpf(w, half * 2.0, 0.7)  # a far one: one wide card for its row
	var rows := []
	for i in n:
		var k := (i + 0.5) / n * 2.0 - 1.0 if n > 1 else 0.0
		var s := fposmod(f.seed_ + i * 0.381966, 1.0)
		rows.append([f.at + f.along * k * (1.0 - 0.5 / n), h * (0.72 + 0.4 * fposmod(s * 7.13, 1.0)) if n > 1 else h, s])
	# A second one behind the middle of a near fire, so it has some depth to it as you move round it.
	if far < tuning.near_m and f.kind != Kind.WINDOW and f.kind != Kind.FIGURE:
		var back := f.at - eye
		back.y = 0.0
		rows.append([f.at + back.normalized() * w * 0.18, h * 0.86, fposmod(f.seed_ + 0.47, 1.0)])
		if f.kind == Kind.SPILL:  # (a pool of it: its near edge too, low)
			rows.append([f.at - back.normalized() * w * 0.22, h * 0.5, fposmod(f.seed_ + 0.81, 1.0)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).distance_squared_to(eye) > (b[0] as Vector3).distance_squared_to(eye))
	for r: Array in rows:
		_put(out, r[0], Vector3(w, r[1], f.kind), Vector3(f.shown, r[2], f.fuel), Vector3(f.facing.x, f.facing.z, f.windy))


func _smoke_cards(out: PackedFloat32Array, f: Fire, far: float) -> void:
	var strong := f.smoke * f.shown
	if strong < 0.02:
		return
	var wide := clampf(_width(f) * 0.45 + f.along.length() * 0.8, 0.12, 5.0)
	var top := f.smoke_top * lerpf(0.4, 1.0, strong)
	var n := clampi(roundi(lerpf(5.0, tuning.puffs_most, clampf(top / 22.0, 0.0, 1.0))), 4, tuning.puffs_most)
	# Close enough together at its root to be one rope of smoke, not a row of balls.
	n = clampi(ceili(top / (wide * 0.32)), n, tuning.puffs_most)
	if far > tuning.far_m:
		n = ceili(n * 0.6)
	var life := top / tuning.smoke_climbs
	# Buffer order by age: a billow is reborn only when it's faded out, so none ever jumps over another.
	for i in n:
		_put(out, f.at + Vector3.UP * f.height * 0.28, Vector3(wide, f.windy, SMOKE_LAYER), Vector3(minf(strong * 1.3, 1.0), fposmod(f.seed_ * 13.0 + i * 0.6180339, 1.0), f.fuel), Vector3(life, top, float(i) / n))


func _ember_count(f: Fire, far: float) -> int:
	if far > tuning.ember_m or f.kind == Kind.SPILL:
		return 0
	var near := 1.0 - smoothstep(tuning.ember_m * 0.5, tuning.ember_m, far)
	return roundi(tuning.embers_a_metre * (f.height + f.along.length() * 2.0) * f.shown * lerpf(0.3, 1.0, near))


# --- Its light ------------------------------------------------------------------------------------

## How bright a fire's flames are this moment against their mean (about 0.7 to 1.3): its sheet's own
## brightness at the frame it's on.
func level_of(f: Fire) -> float:
	var steps: Array = _type(f.kind).light
	var s := f.seed_
	var t := now * FPS + s * 64.0
	var a := posmod(floori(t), steps.size())
	return lerpf(float(steps[a]), float(steps[(a + 1) % steps.size()]), t - floorf(t))


## The same for the fire nearest `at` (FireSystem's lights); 1 with none within reach.
func level_at(at: Vector3) -> float:
	var best: Fire = null
	var near := 6.0
	for set_: Dictionary in [_lumps, _fires]:
		for f: Fire in set_.values():
			if (set_ == _fires and f.merge) or not f.flames:
				continue
			var d := f.at.distance_to(at)
			if d < near:
				near = d
				best = f
	return level_of(best) if best else 1.0


## The scene's light on the smoke: the sun or the moon, the sky, the haze.
func _read_light() -> void:
	if not is_inside_tree():
		return
	if _sun.is_empty() or not is_instance_valid(_sun[0]):
		_sun = get_viewport().find_children("*", "DirectionalLight3D", true, false)
	var way := Vector3.UP
	var light := Color.BLACK
	var most := 0.0
	for s: Variant in _sun:
		if not is_instance_valid(s) or not (s as Node3D).is_visible_in_tree():
			continue
		var d := s as DirectionalLight3D
		if d.light_energy * d.light_color.get_luminance() > most:
			most = d.light_energy * d.light_color.get_luminance()
			way = d.global_basis.z
			light = d.light_color.srgb_to_linear() * d.light_energy
	var world := get_viewport().find_world_3d()
	var env := world.environment if world else null
	if env == null and world:
		env = world.fallback_environment
	var sky := Color(0.02, 0.02, 0.025)
	var haze := Color(0.02, 0.02, 0.025)
	var thick := 0.0
	if env != null:
		sky = env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
		if env.fog_enabled:
			haze = env.fog_light_color.srgb_to_linear() * env.fog_light_energy
			thick = env.fog_density
	var m := cards_material()
	m.set_shader_parameter(&"sun_way", way.normalized())
	m.set_shader_parameter(&"sun_light", Vector3(light.r, light.g, light.b) * tuning.sun_on_smoke)
	m.set_shader_parameter(&"sky_light", Vector3(sky.r, sky.g, sky.b) * tuning.sky_on_smoke)
	m.set_shader_parameter(&"haze_light", Vector3(haze.r, haze.g, haze.b))
	m.set_shader_parameter(&"haze", thick)


## A few real lights for the biggest fires near you, one for those within reach of each other.
func _place_lights(fires: Array[Fire], eye: Vector3) -> void:
	if not lights:
		return
	var groups: Array = []  # [weight, middle x weight, seed's fire, reach]
	for f in fires:
		if not f.flames:
			continue
		var w := f.height * f.height * f.shown + f.along.length() * f.height
		var joined := false
		var at := f.at + Vector3.UP * f.height * 0.65 + f.facing * 2.2
		for g: Array in groups:
			# (fire out of an opening lights the street, not the room behind it: a light in the wall lights neither)
			if (f.facing == Vector3.ZERO) != ((g[2] as Fire).facing == Vector3.ZERO):
				continue
			var off: Vector3 = (g[1] as Vector3) / float(g[0]) - at
			off.y *= 1.8  # (a floor between)
			if off.length() < maxf(tuning.light_joins, f.height * 1.4):
				g[0] += w
				g[1] += at * w
				if f.height > (g[2] as Fire).height:
					g[2] = f
				joined = true
				break
		if not joined and w > 0.0:
			groups.append([w, at * w, f])
	groups.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) / (30.0 + ((a[1] as Vector3) / float(a[0])).distance_to(eye)) > float(b[0]) / (30.0 + ((b[1] as Vector3) / float(b[0])).distance_to(eye)))
	for i in mini(groups.size(), tuning.lights_most):
		if i >= _lights.size():
			var l := OmniLight3D.new()
			l.light_color = tuning.light_colour
			l.shadow_enabled = i < tuning.lights_shadowed
			l.shadow_blur = 2.0
			l.shadow_normal_bias = 2.0
			add_child(l)
			_lights.append(l)
		var g: Array = groups[i]
		var l := _lights[i]
		l.visible = true
		l.omni_attenuation = tuning.light_falloff
		l.global_position = (g[1] as Vector3) / float(g[0])
		l.omni_range = clampf(5.0 + 3.2 * sqrt(float(g[0])), 5.0, tuning.light_reach)
		# (it stands before its own wall, which would outshine the flame)
		var out := 1.0 if (g[2] as Fire).facing == Vector3.ZERO else tuning.light_outside
		l.set_meta(&"energy", tuning.light_energy * out * clampf(pow(float(g[0]), 0.35), 0.25, 8.0))
		l.set_meta(&"fire", g[2])
	for i in range(groups.size(), _lights.size()):
		_lights[i].visible = false


func _flicker() -> void:
	for l in _lights:
		if l.visible and l.has_meta(&"fire"):
			l.light_energy = float(l.get_meta(&"energy")) * level_of(l.get_meta(&"fire"))


## What it's drawing, for the benches and tests: {fires, cards, embers, shimmers}.
func census() -> Dictionary:
	return {"fires": _fires.size(), "lumps": _lumps.size(),
			"cards": _cards.multimesh.visible_instance_count if _cards.visible else 0,
			"embers": _embers.multimesh.visible_instance_count if _embers.visible else 0,
			"shimmers": _shimmer.multimesh.visible_instance_count if _shimmer.visible else 0,
			"lights": _lights.filter(func(l: OmniLight3D) -> bool: return l.visible).size()}
