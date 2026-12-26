extends TestCase
## A wall lamp hangs on something (#2163, the barber's own room): a kit lamp's nail looks 15 cm back for a
## board or a stud (GlassProp), and on a wall with no inside boards it finds nothing between the studs, so
## the lamp drops to the floor when the building is made and burns there: a spot of lit skirting in a black
## room, which reads as a lighting fault and was first tuned as one. Each building listed is built here and
## none of its lamps may have let go.

const Lab := preload("res://experiments/building_lab/lab.gd")

## The buildings checked so far (each one's lamps were hung as its lighting pass came to it).
const SPECS: Array[String] = [
	"res://config/buildings/barber.json",
	"res://config/buildings/saloon_b.json",
	"res://config/buildings/hotel.json",
	"res://config/buildings/store.json",
	"res://config/buildings/church.json",
	"res://config/buildings/doctor.json",
]

## Lamps known to fall still, by building, each with why; nothing is added here to pass the test.
## Saloon B's three (the bar's end, the kitchen, the store room) are left where its spec has them: hung on a
## board or a stud each stays up, and a test in its bar room then goes another way (#1752's kind: a lamp that
## no longer falls changes the physics' bodies). With the bar-end lamp hung the barkeep fails to put you out
## after a fight (test_manners_valley: he shoves eleven times and gives up); with the kitchen's and the store
## room's hung, test_card_game fails with one worker thread, as CI runs it (a man doesn't reach a free chair,
## nobody counts you as watching). Where they hang is gameplay's to settle with those tests.
const STILL_FALLS := {"saloon_b.json": ["KitLamp02", "KitLamp06", "KitLamp07"]}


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
			if prop is GlassProp and (prop as GlassProp).loose and not String(prop.name) in (STILL_FALLS.get(spec.get_file(), []) as Array):
				fell.append("%s at %s" % [prop.name, b.to_local((prop as Node3D).global_position).snapped(Vector3.ONE * 0.01)])
		check(fell.is_empty(), "%s: every hung lamp's nail or hook holds (%d lamps): fell %s" % [spec.get_file(), lamps.size(), fell])
		lab.queue_free()
		await physics_frames(2)
