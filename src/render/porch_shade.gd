class_name PorchShade
extends ReflectionProbe
## The shade under a roof that stands in the open (#2305, art's; Sean's answer on #2311: the wall under the porch
## about a third as bright as the same wall in the sun, as the photographs have it). The sky's fill is the same
## everywhere out of doors: a wall under a two-storey porch drew a tenth darker than the wall over the balcony. A
## real one sees a strip of low sky and the street under the roof's edge, and no more.
##
## A box of the day's and the night's fill: inside it things take `under` of the open fill, eased back to the open
## fill over `blend` metres at its faces (so the box stands `blend` into the wall behind and into the deck over it,
## where nothing is seen). It draws nothing and mirrors nothing (`intensity` 0, no layers taken: the sky's own
## sheen stays), casts nothing, and is never on the street's glass (`VIS_GLASS`: the panes have their own mirror).
## Not a room: RealLook's eye stays the street's. Its fill follows the environment's every frame, after RealSky.

const GROUP := &"porch_shade"

## The share of the open fill that reaches under the roof.
var under := 0.3

var _we: WorldEnvironment
var _look := 0


func _ready() -> void:
	add_to_group(GROUP)
	process_priority = 200  # after DayCycle and RealSky have set the day's fill
	_follow()


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	if not is_instance_valid(_we) or not _we.is_inside_tree():
		_we = null
		_look -= 1
		if _look > 0:
			return
		_look = 30  # (a frame in thirty while there is none: a find through the whole tree)
		_we = get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	take(_we.environment if _we else null)


## The box's fill set from `env`: `under` of its open fill.
func take(env: Environment) -> void:
	var fill := open_fill(env) * under
	var top := maxf(maxf(fill.x, maxf(fill.y, fill.z)), 1e-6)
	var colour := Color(fill.x / top, fill.y / top, fill.z / top).linear_to_srgb()
	if not colour.is_equal_approx(ambient_color):
		ambient_color = colour
	if not is_equal_approx(top, ambient_color_energy):
		ambient_color_energy = top


## The open fill as one colour (linear): the environment's flat part, and for the sky's part the air's colour low
## at the horizon (the fog's light, which RealSky sets from the sky it draws): the strip of sky a wall under a roof
## sees. (The engine scales the flat part by the fill's energy and never the sky's part: RealSky.day_fill.)
static func open_fill(env: Environment) -> Vector3:
	if env == null:
		return Vector3.ZERO
	var flat := env.ambient_light_color.srgb_to_linear()
	var low := env.fog_light_color.srgb_to_linear()
	var sky := clampf(env.ambient_light_sky_contribution, 0.0, 1.0) if env.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR else 0.0
	return Vector3(flat.r, flat.g, flat.b) * env.ambient_light_energy * (1.0 - sky) + Vector3(low.r, low.g, low.b) * env.fog_light_energy * sky


## A porch's shade: the box from `low` to `high` (the building's space, the faces where the shade is whole:
## the wall's face, the deck's underside, the posts' line), `turn` degrees about Y at its middle.
static func make(name: String, low: Vector3, high: Vector3, under: float, blend: float, turn := 0.0) -> PorchShade:
	var p := PorchShade.new()
	p.name = name
	p.under = under
	p.size = (high - low).abs() + Vector3.ONE * blend * 2.0
	p.position = (low + high) * 0.5
	p.rotation_degrees.y = turn
	p.interior = false
	p.box_projection = false
	p.intensity = 0.0
	p.blend_distance = blend
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	p.cull_mask = 0
	p.enable_shadows = false
	p.max_distance = 1.0
	p.reflection_mask = 0xFFFFF & ~Layers.VIS_GLASS
	return p
