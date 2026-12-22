class_name SmokeColumn
extends Node3D
## A burning building's smoke over its roofline (docs/briefs/flames.md, #2166): the simulated smoke
## (SmokeField) can't be drawn against the sky, so above the roof this puts up a column of the scene's
## FireLook's billows, lit by the sun or moon, the sky and the fire under it. Each SmokeField that can draw
## makes one (`over`). Twice a second it looks at the building's burning members: the column stands over
## where they burn, as wide as they spread, as tall and thick as there are of them, in the colour their
## fuel gives it, and leans with the wind; it eases toward that, and fades out when the fire's out.

## How often it looks at the fire (s).
const LOOK_EVERY := 0.5
## Burning members for a full column.
const FULL := 30.0
## How fast it eases toward what the fire asks for (a share a second).
const EASE := 0.6
## No column until the fire has grown this much: burning members, each counted by how far it has
## grown (its burn time over `growth_seconds`, the flames' own clock). A fire just caught (a smashed
## lamp's oil, boards a blast lit) has no smoke over the roof yet; its column stood over the false
## front a second after the blast as a dark blot against the sky.
const GROWN_BEFORE := 1.0
## Grown this much when first seen, the column is there at once (a building already well alight);
## less, it eases in as the fire grows.
const GROWN_AT_ONCE := 3.0

var field: SmokeField
var _top := 0.0
var _look_at: FireLook
var _painted := 0.0  # the share of what burns that's painted
var _look := 0.0
var _want := Vector4.ZERO  # x, z of its foot, its width, its strength
var _have := Vector4.ZERO
var _started := false
var _grown := 0.0


## A column over `f`'s building, made its child.
static func over(f: SmokeField) -> SmokeColumn:
	var c := SmokeColumn.new()
	c.field = f
	c.name = "SmokeColumn"
	f.add_child(c)
	return c


func _ready() -> void:
	top_level = true
	_top = _roofline()
	visible = false


func _exit_tree() -> void:
	if _look_at != null and is_instance_valid(_look_at):
		_look_at.drop_fire(get_instance_id())


## How much smoke it's sending up now (0 none, 1 a building well alight).
func strength() -> float:
	return _have.w if visible else 0.0


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		_want = _from_fire()
		if not _started and _want.w > 0.0:
			# The first look sets it at once if the fire's already well alight; a young one eases in.
			_have = _want if _grown >= GROWN_AT_ONCE else Vector4(_want.x, _want.y, _want.z, 0.0)
			_started = true
	var k := clampf(EASE * delta, 0.0, 1.0)
	# Where it stands follows the fire quickly; how much there is, slowly.
	_have = Vector4(lerpf(_have.x, _want.x, k * 2.0), lerpf(_have.y, _want.y, k * 2.0),
			lerpf(_have.z, _want.z, k), lerpf(_have.w, _want.w, k))
	visible = _have.w > 0.02
	if _look_at == null or not is_instance_valid(_look_at):
		_look_at = FireLook.of(self)
	if not visible:
		_look_at.drop_fire(get_instance_id())
		return
	global_position = Vector3(_have.x, _top, _have.y)
	_look_at.set_fire(get_instance_id(), {"kind": FireLook.Kind.ROOF, "flames": false, "at": global_position, "along": Vector3(_have.z * 0.4, 0, 0),
			"height": 1.0 + _have.z * 0.3, "heat": _have.w, "shown": _have.w, "smoke": 1.0, "smoke_top": 9.0 + 19.0 * _have.w,
			"fuel": FireLook.Fuel.PAINT if _painted > 0.4 else FireLook.Fuel.PINE})


## Where the building's fire is (x, z), how far it spreads (the column's width) and how much
## of it there is (0 to 1).
func _from_fire() -> Vector4:
	if field == null or not is_instance_valid(field.structure) or field.fire == null:
		return Vector4(_have.x, _have.y, _have.z, 0.0)
	var n := 0
	var painted := 0
	var sum := Vector2.ZERO
	var sum2 := Vector2.ZERO
	var growth := maxf(field.fire.tuning.growth_seconds, 0.01)
	_grown = 0.0
	for m in field.fire.burning_members():
		if m.get_parent() != field.structure:
			continue
		var p := m.global_position
		sum += Vector2(p.x, p.z)
		sum2 += Vector2(p.x * p.x, p.z * p.z)
		n += 1
		painted += 1 if FireFX.fuel_of(m) == FireLook.Fuel.PAINT else 0
		_grown += clampf(m.burn_time / growth, 0.0, 1.0)
	if n == 0 or _grown < GROWN_BEFORE:
		return Vector4(_have.x, _have.y, _have.z, 0.0)
	_painted = float(painted) / n
	var mean := sum / n
	var spread := (sum2 / n - mean * mean).max(Vector2.ZERO)
	var width := clampf(1.6 * sqrt(maxf(spread.x, spread.y)) + 1.0, 1.0, 8.0)
	return Vector4(mean.x, mean.y, width, clampf(sqrt(n / FULL), 0.15, 1.0))


## The building's roofline: the top of what still stands of it.
func _roofline() -> float:
	var top := -INF
	if field != null and is_instance_valid(field.structure):
		for m: StructureMember in field.structure.get_members():
			if not m.broken and not m.consumed:
				top = maxf(top, m.world_aabb().end.y)
	return top if top > -INF else field.box().end.y - field.tuning.smoke_above
