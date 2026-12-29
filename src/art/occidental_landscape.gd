extends RefCounted
## Dry washes along the East Road. Use the valley's existing scanned species,
## material fades and lower-detail meshes. No trees or collision bodies.
const EDGE := Rect2(130, -67, 96, 134)
# Clumps per 100 square metres, maximum clump size, reach, scale range and clearance.
const PLANTS := {
	"grass": [40, 6, 0.58, 1.65, 3.3, 0.45],
	"grasstwo": [17, 4, 0.46, 1.1, 2.0, 0.55],
	"grassfar": [10, 4, 0.76, 1.45, 2.7, 0.75],
	"sage": [6, 3, 1.8, 1.2, 2.55, 1.55],
	"rocks": [2, 3, 0.92, 1.0, 3.2, 0.9],
}


static func samples(kind: String, cell: Rect2, art: ValleyGroundArt) -> Array[Vector4]:
	var out: Array[Vector4] = []
	if not PLANTS.has(kind) or not EDGE.intersects(cell):
		return out
	var area := EDGE.intersection(cell)
	var rule: Array = PLANTS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([188207, kind, cell.position])
	var cover := FastNoiseLite.new()
	cover.seed = 1882
	cover.frequency = 0.095
	cover.fractal_octaves = 3
	for i in roundi(area.get_area() * rule[0] / 100.0):
		var centre := area.position + area.size * Vector2(rng.randf(), rng.randf())
		var field := cover.get_noise_2dv(centre)
		# Stones show through on bare knolls. Grass and sage share sheltered pockets.
		var chance := smoothstep(-0.42, 0.36, -field if kind == "rocks" else field)
		chance *= 1.0 - smoothstep(177.0, EDGE.end.x, centre.x)
		chance *= 1.0 - smoothstep(42.0, EDGE.end.y, absf(centre.y))
		if rng.randf() > chance:
			continue
		for j in rng.randi_range(1, rule[1]):
			var p := centre + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, rule[2])
			if not area.has_point(p) or art.kept_clear(p.x, p.y, rule[5]) or art.water_at(p.x, p.y) < 2.0:
				continue
			var scale := rng.randf_range(rule[3], rule[4])
			out.append(Vector4(p.x, p.y, scale, rng.randf() * TAU))
	return out
