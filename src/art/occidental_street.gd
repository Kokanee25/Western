extends RefCounted
## One bench and a fire bucket station against the New Occidental's wall.
## Positions are metres along the lot and back from the wall, just as in
## valley_street.json. The regular street builder checks every footprint.
const PORCH := [
	{"kit": "plank_bench", "along": 7.7, "out": -0.20},
	{"kit": "water_barrel", "along": 12.25, "out": -0.35, "pile": "fire"},
	{"kit": "tin_pail", "along": 11.69, "out": -0.22, "pile": "fire", "yaw": 13.0},
	{"kit": "broom", "along": 11.0, "out": -0.27, "pile": "fire"},
]
const COATS := [Color(1.16, 0.94, 0.82), Color(0.56, 0.60, 0.67), Color(1.14, 1.17, 1.19)]


static func dress(street) -> void:
	for entry in PORCH:
		street._entry(entry, "saloon")
	# At a rail the horse is built before being positioned. Take the idle
	# phase from the actual stall so three neighbours don't nod in unison.
	var stall := 0
	for horse: Horse in street.horses:
		var p := horse.global_position
		if not horse.tied or not Rect2(10.0, -6.0, 6.0, 2.0).has_point(Vector2(p.x, p.z)):
			continue
		horse._start_idle()
		horse.follow_bones(true)
		horse.tie_to(horse.tie_point)
		for key in [&"coat", &"coat_lod"]:
			var piece := horse.parts.get(key) as MeshInstance3D
			if piece:
				var mat := piece.material_override.duplicate() as ShaderMaterial
				mat.set_shader_parameter(&"tint", COATS[stall % COATS.size()])
				piece.material_override = mat
		stall += 1
