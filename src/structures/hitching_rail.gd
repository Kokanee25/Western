class_name HitchingRail
extends Structure
## Two posts and a rail. Runs along +X from the origin. The rail cracks under a kick (#1921: WoodFracture).

@export var length := 2.4
@export var height := 1.05


func build() -> void:
	for i in 2:
		var x := 0.06 if i == 0 else length - 0.06
		add_member("post%d" % i, &"post", &"framing", Vector3(0.12, height, 0.12), Vector3(x, height * 0.5, 0.0))
	var rail := add_member("rail", &"beam", &"weathered_pine", Vector3(length + 0.1, 0.09, 0.09), Vector3(length * 0.5, height + 0.045, 0.0))
	# A boot short of breaking it cracks it along its grain (#1921, WoodFracture): by this much of the
	# share of its capacity the kick came to (a kick at half of it: a crack, a hand or two long).
	if rail:
		rail.set_meta(&"kicks_crack", 1.8)
