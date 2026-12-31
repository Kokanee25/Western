class_name InteriorFillPart
extends ReflectionProbe
## A part of a house's indoor fill (#2305, art's; SpecBuilding._corner_outside): where one box can't be the house's
## inside (a corner entrance's porch is cut out of it), the house's own probe (`InteriorAmbient`) keeps most of it and
## these cover the rest. A part takes the house's fill as DayCycle and RoomLight set it, every frame after them, so
## the parts and the house are one fill; where two overlap a point takes their mean, the same colour.
## In the group `interior_part`: RealLook counts their boxes as indoors and retakes them with the rooms' light.

const GROUP := &"interior_part"

var of: ReflectionProbe


func _ready() -> void:
	add_to_group(GROUP)
	process_priority = 200  # after DayCycle, RoomLight and RealLook have set the house's


func _process(_delta: float) -> void:
	if not is_instance_valid(of):
		return
	if ambient_color != of.ambient_color:
		ambient_color = of.ambient_color
	if ambient_color_energy != of.ambient_color_energy:
		ambient_color_energy = of.ambient_color_energy
	if intensity != of.intensity:
		intensity = of.intensity
	if visible != of.visible:
		visible = of.visible


## A part of `house` with its box (the building's space): `turn` its angle about Y.
static func make(house: ReflectionProbe, name: String, centre: Vector3, size: Vector3, blend: float, turn := 0.0) -> InteriorFillPart:
	var p := InteriorFillPart.new()
	p.name = name
	p.of = house
	p.size = size
	p.position = centre
	p.rotation.y = turn
	p.interior = true
	p.box_projection = house.box_projection
	p.intensity = house.intensity
	p.blend_distance = blend
	p.ambient_mode = house.ambient_mode
	p.ambient_color = house.ambient_color
	p.ambient_color_energy = house.ambient_color_energy
	p.update_mode = house.update_mode
	return p
