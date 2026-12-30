class_name StreetMirror
extends ReflectionProbe
## What a front's glass mirrors (#2305, art's StreetGlass makes it): the street it faces. A probe only
## the panes take (its `reflection_mask` is Layers.VIS_GLASS alone), taken from a point out in the street
## and projected onto its box, whose far side stands about where the fronts opposite do. Nothing else is
## lit or reflected by it, and it gives no ambient light.
##
## Taken once, and again when the hour turns (the sun has moved, the lamps are lit) while someone is near
## enough to see the glass; out of sight it waits, and is taken when they come back.

const GROUP := &"street_mirror"
## How near the eye must be for it to be taken again (m).
const NEAR := 70.0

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
	p.enable_shadows = true
	p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	p.max_distance = 90.0
	p.reflection_mask = Layers.VIS_GLASS
	p.cull_mask = 0xFFFFF & ~Layers.VIS_GLASS
	return p


func _ready() -> void:
	add_to_group(GROUP)
	_clock = get_tree().get_first_node_in_group(&"day_cycle") as DayCycle


func _process(_delta: float) -> void:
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


## UPDATE_ONCE takes a probe again when it changes: always for two frames and back (as RealLook's rooms).
func _retake() -> void:
	update_mode = ReflectionProbe.UPDATE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		update_mode = ReflectionProbe.UPDATE_ONCE
