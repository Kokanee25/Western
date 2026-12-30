class_name StreetMirror
extends ReflectionProbe
## What a front's glass mirrors (#2305, art's StreetGlass makes it): the street it faces. A probe only
## the panes take (its `reflection_mask` is Layers.VIS_GLASS alone), taken from where a man on the walk
## stands (under the porch roof: the panes show its posts, the street and the roof's dark underside) and projected
## onto its box, whose far side stands about where the fronts opposite do. Nothing else is
## lit or reflected by it, and it gives no ambient light.
##
## Taken once, and again when the hour turns (the sun has moved, the lamps are lit) while someone is near
## enough to see the glass; out of sight it waits, and is taken when they come back.

const GROUP := &"street_mirror"
## How near the eye must be for it to be taken again (m): farther off a pane is a few pixels.
const NEAR := 45.0
## How far off it draws what it mirrors (m): the street's width and the fronts opposite, twice over. A take is six
## frames, each longer by what a face draws (on the pod, a 40 ms frame: +17 ms at 90 m, +12 at 45, +8 at 25).
const REACH := 45.0

## Its first takes, in frames after it stands in the tree: a probe is taken as it is made, before the sky is
## lit and the street across is built, and that one is black. Once the world is there, and once more when
## whatever was still coming has come.
var _takes: Array[int] = [12, 240]
var _frame := 0
var _hour := -1
var _stale := false
var _clock: DayCycle


static func make(name: String, centre: Vector3, size: Vector3, eye: Vector3) -> StreetMirror:
	var p := StreetMirror.new()
	p.name = name
	p.position = centre
	p.size = size
	p.origin_offset = eye - centre
	p.box_projection = true
	p.interior = false
	# (no shadows of its own: with them a take draws every lamp's and window light's shadow in reach again, a face
	# a frame: 120 ms frames on the card that draws the street in 33)
	p.enable_shadows = false
	p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	p.max_distance = REACH
	p.blend_distance = 0.0  # (the panes stand at the box's edge: a probe fades out over its last metre otherwise)
	p.reflection_mask = Layers.VIS_GLASS
	# (not the panes themselves; nor what is in the air: the screen's own full-frame passes are on that layer, and
	# drawn into a probe's faces they black it out; nor people: one walking by would stand in the glass an hour)
	p.cull_mask = 0xFFFFF & ~(Layers.VIS_GLASS | Layers.VIS_AIR | Layers.VIS_BODY | Layers.VIS_INSIDE | Layers.VIS_HELD | Layers.VIS_EYES)
	return p


func _ready() -> void:
	add_to_group(GROUP)
	_clock = get_tree().get_first_node_in_group(&"day_cycle") as DayCycle


func _process(_delta: float) -> void:
	_frame += 1
	if not _takes.is_empty() and _frame >= _takes[0]:
		_takes.pop_front()
		_retake()
		return
	if _clock == null or not is_instance_valid(_clock):
		_clock = get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
		return
	var h := int(_clock.get_hour())
	if h != _hour:
		_stale = _hour >= 0
		_hour = h
	if not _stale:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > NEAR:
		return
	_stale = false
	_retake()


## Taken again, a face a frame: a probe set to UPDATE_ONCE is taken anew when one of its numbers changes, and
## spreads its six faces over as many frames (set to UPDATE_ALWAYS and back, it draws all six twice in two
## frames: a hitch). The number moved is its reach, by a centimetre, to and fro.
func take() -> void:
	max_distance = REACH + (0.01 if is_equal_approx(max_distance, REACH) else 0.0)


func _retake() -> void:
	take()
