extends TestCase
## A wall lamp hangs on something (#2163, the barber's own room): a kit lamp's nail looks 15 cm back for a
## board or a stud (GlassProp), and on a wall with no inside boards it finds nothing between the studs, so
## the lamp drops to the floor when the building is made and burns there: a spot of lit skirting in a black
## room, which reads as a lighting fault and was first tuned as one. Each building listed is built here and
## none of its lamps may have let go.

const Lab := preload("res://experiments/building_lab/lab.gd")

## The buildings checked so far. Still falling, each to be hung with the goldens it moves: saloon B's three (the
## bar's end by the store room's door, the kitchen's, the store room's) and the hotel's three in its cellar.
const SPECS: Array[String] = [
	"res://config/buildings/barber.json",
]


func test_no_wall_lamp_has_let_go() -> void:
	for spec: String in SPECS:
		Lab.spec_path = spec
		var lab: Node3D = Lab.new()
		add_child(lab)
		Lab.spec_path = ""
		await physics_frames(12)
		var b: Structure = lab.building
		var lamps := b.find_children("*", "OilLamp", true, false)
		check(not lamps.is_empty(), "%s has lamps" % spec.get_file())
		var fell: Array[String] = []
		for lamp: Node in lamps:
			var prop := lamp.get_parent()
			while prop != null and prop != b and not prop is GlassProp:
				prop = prop.get_parent()
			if prop is GlassProp and (prop as GlassProp).loose:
				fell.append("%s at %s" % [prop.name, b.to_local((prop as Node3D).global_position).snapped(Vector3.ONE * 0.01)])
		check(fell.is_empty(), "%s: every hung lamp's nail or hook holds (%d lamps): fell %s" % [spec.get_file(), lamps.size(), fell])
		lab.queue_free()
		await physics_frames(2)
