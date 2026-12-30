class_name FireFX
extends Node
## One burning member's fire, handed to the scene's FireLook to draw (docs/briefs/flames.md, #2166): where it
## stands, how big, how grown, on what. Only the members that show flames have one (FireSystem's
## `max_flames`, the biggest and nearest fires: #434); members near each other burn as one fire there
## (`merge`). The scorch, char and glow of every heated member are drawn by its structure
## (Structure.show_fire). It follows the member: on it while it stands in its batch, on its biggest piece
## once it's broken, so the fire goes with it when it falls.

var member: StructureMember
var look: FireLook

## The fires it has with FireLook: key -> true.
var _keys := {}

## How much taller than FireTuning's tongue a grown fire stands.
const GROW := 1.5
## How far up a standing member's face its fire starts (a share of its height): the flames climb its upper
## part and over its top; below, the boards glow and char (with Sean's OK, 2026-10-22).
const WALL_FOOT := 0.3
## Paint and varnish burn darker than bare pine (FireLook.Fuel).
const PAINTED := ["paint", "trim", "varnish", "sign", "whitewash", "enamel"]


## `smoke` false: a SmokeField and its column draw this member's smoke (FireSystem.smoked).
## `flames` false: it's out (or no longer one shown), and its fire dies down.
func refresh(flames: bool, tuning: FireTuning, smoke := true) -> void:
	if member == null or not is_instance_valid(member):
		queue_free()
		return
	if not flames:
		_clear()
		return
	if look == null or not is_instance_valid(look):
		look = FireLook.of(self)
	var f := fire_of(member, _box(), tuning)
	f.smoke = 0.35 if smoke else 0.0
	_burn(&"own", f)
	if _over_opening():
		_burn(&"opening", opening_fire(member, _box(), tuning))


func _burn(which: StringName, f: Dictionary) -> void:
	var key := [get_instance_id(), which]
	_keys[key] = true
	look.set_fire(key, f)


## Where it stands now, as a box in the world: at rest in its structure's batch the member's own, else its
## biggest drawn piece's.
func _box() -> AABB:
	if member.resting():
		var mi := member.drawn_node()
		return member.global_transform * (mi.transform * mi.get_aabb())
	var best := AABB()
	for p: Array in member.pieces:
		if not is_instance_valid(p[0]):
			continue
		var mi := p[0] as MeshInstance3D
		if mi and mi.is_inside_tree() and mi.get_aabb().get_volume() >= best.get_volume():
			best = mi.global_transform * mi.get_aabb()
	return best if best.has_volume() or best.size != Vector3.ZERO else AABB(member.global_position, Vector3.ZERO)


func _exit_tree() -> void:
	_clear()


func _clear() -> void:
	if look != null and is_instance_valid(look):
		for key: Array in _keys:
			look.drop_fire(key)
	_keys.clear()


## How grown a burning member's fire is: from a tongue's catching height to all of it over
## `growth_seconds`.
static func heat_of(m: StructureMember, tuning: FireTuning) -> float:
	var grown := clampf(m.burn_time / maxf(tuning.growth_seconds, 0.01), 0.0, 1.0) if m.burning else 0.0
	return lerpf(tuning.flame_size_catching.y / tuning.flame_size_alight.y, 1.0, grown)


static func fuel_of(m: StructureMember) -> int:
	var made := String(m.wood) + String(m.look)
	for p: String in PAINTED:
		if made.contains(p):
			return FireLook.Fuel.PAINT
	return FireLook.Fuel.PINE


## A burning member's fire, in FireLook's terms: up the face of a standing member from `WALL_FOOT` and a
## tongue over its top, from along the middle of a sloped one up through the roof, on top of one lying flat.
static func fire_of(m: StructureMember, box: AABB, tuning: FireTuning) -> Dictionary:
	var tongue := tuning.flame_size_alight.y * GROW
	var foot := box.get_center()
	var height := tongue
	# Which way the member runs: its longest side, in the world (a sloped rafter's box is tall, but it isn't
	# standing).
	var s := m.size
	var axis := 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
	var runs := (m.global_basis[axis] as Vector3).normalized()
	var along := runs * s[axis] * 0.5
	var kind := FireLook.Kind.BOARD
	if absf(runs.y) > 0.7 or (absf(runs.y) <= 0.2 and box.size.y > minf(box.size.x, box.size.z) * 2.0 and box.size.y > 0.6):
		foot.y = box.position.y + box.size.y * WALL_FOOT
		height = box.size.y * (1.0 - WALL_FOOT) + tongue * 0.6
	elif absf(runs.y) > 0.2:
		height = box.size.y * 0.5 + tongue
		kind = FireLook.Kind.ROOF
	else:
		foot.y = box.end.y - 0.05
		if m.kind in FireSystem.ROOF_KINDS:
			kind = FireLook.Kind.ROOF
	along.y = 0.0
	return {"kind": kind, "at": foot, "along": along, "height": height, "heat": heat_of(m, tuning), "fuel": fuel_of(m), "merge": true}


## The fire inside pouring out under a burning door or window head, and up the wall over it.
static func opening_fire(m: StructureMember, box: AABB, tuning: FireTuning) -> Dictionary:
	var thin := 0 if box.size.x < box.size.z else 2
	var way := Vector3.ZERO
	way[thin] = 1.0
	var s := m.get_parent() as Node3D
	var from := box.get_center() - (s.global_position if s else Vector3.ZERO)
	if s is Structure and (s as Structure).member_count() > 1:
		from = box.get_center() - _middle(s)
	if from.dot(way) < 0.0:
		way = -way
	var wide := maxf(box.size.x, box.size.z)
	return {"kind": FireLook.Kind.WINDOW, "at": box.get_center() + way * (box.size[thin] * 0.5 + 0.18) + Vector3.DOWN * (box.size.y * 0.5 + 0.35),
			"along": Vector3.ZERO, "height": clampf(wide * 2.1, 1.4, 3.4), "heat": heat_of(m, tuning), "fuel": fuel_of(m), "facing": way, "merge": false}


## A structure's middle, near enough to tell its inside from the street (worked out once).
static func _middle(s: Structure) -> Vector3:
	if s.sleep != null and s.sleep.asleep_n() > 0 and not s.has_meta(&"fire_middle"):
		return s.global_transform * s.bounds().get_center()  # (some of it rows: its box's middle, nobody made)
	if not s.has_meta(&"fire_middle"):
		var sum := Vector3.ZERO
		var members := s.get_members()
		var step := maxi(members.size() / 200, 1)
		var n := 0
		for i in range(0, members.size(), step):
			sum += (members[i] as Node3D).global_position
			n += 1
		s.set_meta(&"fire_middle", sum / maxi(n, 1))
	return s.get_meta(&"fire_middle")


## Is this the head or header over a door or window? The fire inside pours out of the opening's top.
func _over_opening() -> bool:
	var id := String(member.member_id)
	return id.ends_with("/head") or id.ends_with("/header")


static func _particles(amount: int, lifetime: float, mat: Material, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 10, 8))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = ParticleProcessMaterial.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = mat
	p.draw_pass_1 = quad
	return p


## A soft puff of smoke (one still billow of the fire's own, render_sheets.py): the train's stack.
static func _smoke_material() -> StandardMaterial3D:
	if _smoke_mat == null:
		_smoke_mat = _puff_material()
	return _smoke_mat


static func _steam_material() -> StandardMaterial3D:
	if _steam_mat == null:
		_steam_mat = _puff_material()
	return _steam_mat


static var _smoke_mat: StandardMaterial3D
static var _steam_mat: StandardMaterial3D


static func _puff_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load(FireLook.SHEETS + "puff.png")
	return m


## Water on fire: a burst of white steam rising off it, and a hiss. `members` how many it put out.
static func steam(parent: Node, at: Vector3, members: int) -> void:
	var p := _particles(clampi(10 + members * 6, 10, 60), 1.6, _steam_material(), 0.35)
	p.emitting = false  # (made emitting: set again below, `finished` never came, #459)
	p.one_shot = true
	p.explosiveness = 0.85
	var pm := p.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 35.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.8, 0)
	pm.damping_min = 0.6
	pm.damping_max = 1.2
	pm.scale_min = 0.8
	pm.scale_max = 2.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.92, 0.92, 0.9, 0.75))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.8, 0.8, 0.8, 0.0))
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	pm.color_ramp = tex
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	var hiss := AudioStreamPlayer3D.new()
	hiss.stream = SynthSounds.get_sound(&"steam")
	hiss.unit_size = 4.0
	hiss.volume_db = linear_to_db(clampf(0.4 + members * 0.1, 0.4, 1.2))
	p.add_child(hiss)
	hiss.play()


## Burning oil on the floor where a lamp smashed, or (`small`) a rag alight, a hand or two high: a node its
## owner moves and frees; the flames go with it.
static func spill_flames(parent: Node, at: Vector3, radius: float, small := false) -> Spill:
	var s := Spill.new()
	s.radius = radius
	s.small = small
	parent.add_child(s)
	s.global_position = at
	s.light_up()
	return s


class Spill:
	extends Node3D
	var radius := 0.9
	var small := false
	var _look: FireLook

	func light_up() -> void:
		_look = FireLook.of(self)
		_look.set_fire(get_instance_id(), {"kind": FireLook.Kind.BOARD if small else FireLook.Kind.SPILL, "at": global_position,
				"height": clampf(radius * 1.1, 0.12, 2.0) if small else radius * 1.6, "along": Vector3.ZERO, "heat": 1.0,
				"fuel": FireLook.Fuel.CLOTH if small else FireLook.Fuel.OIL, "smoke": 0.15 if small else 0.9, "smoke_top": 1.5 if small else 4.5,
				"follow": self, "shown": 0.25})

	func _exit_tree() -> void:
		if _look != null and is_instance_valid(_look):
			_look.drop_fire(get_instance_id())
