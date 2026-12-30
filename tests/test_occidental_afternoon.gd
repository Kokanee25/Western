extends TestCase
## The afternoon study keeps the reflected light local to its own world,
## and leaves the foot of each cottonwood leaf on its stem in wind.
const Light := preload("res://src/art/occidental_light.gd")
const Crowns := preload("res://src/art/occidental_crowns.gd")


func test_road_light_tracks_the_sun_and_fades_out_with_the_study() -> void:
	var sun := DirectionalLight3D.new()
	add_child(sun)
	var porch := Node3D.new()
	add_child(porch)
	Light.place_fill(porch)
	var other := SubViewport.new()
	other.own_world_3d = true
	add_child(other)
	var elsewhere := Node3D.new()
	other.add_child(elsewhere)
	Light.place_fill(elsewhere)
	var study := Light.new()
	study.frontage = true
	study.horizon = true
	study.detail = true
	study.foothills = true
	study.afternoon = true
	var env := Environment.new()
	sun.light_energy = 2.5
	study.apply(env, sun, 1.0)
	var first := porch.get_child(0) as SpotLight3D
	var full := first.light_energy
	check(full > 0.0, "sunlit road contributes light")
	for source: SpotLight3D in porch.get_children():
		check_eq(source.light_energy, full, "same strip of sunlight")
		check_eq(source.light_specular, 0.0, "no duplicate reflections")
		check(not source.shadow_enabled, "no competing hard shadows")
	check_eq(elsewhere.get_child(0).light_energy, 0.0, "another viewport is independent")
	Light.road_fill(sun, 0.5)
	check_near(first.light_energy, full * 0.5, 0.0001, "fades at the edge of the study")
	sun.hide()
	Light.road_fill(sun, 1.0)
	check_eq(first.light_energy, 0.0, "no sunlight at night")
	sun.show()
	Light.road_fill(sun, 1.0)
	study.restore()
	check_eq(first.light_energy, 0.0, "leaving the study resets the fill")
	other.free()
	porch.free()
	sun.free()


func test_cottonwood_leaves_have_a_fixed_stem_and_flexible_tip() -> void:
	var crown := Crowns.new()
	crown.leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	crown.buds.seed = 41
	var start := Vector3(0.8, 4.3, -0.7)
	crown._leaf(start, Vector3.RIGHT, Color.WHITE)
	crown._leaf(start, Vector3.FORWARD, Color.WHITE)
	var mesh := crown.leaves.commit()
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in [0, 9]:
		check(points[i + 1].is_equal_approx(start), "base on the stem")
		check_eq(uv[i + 1].x, 0.0, "zero wind at the base")
		check(uv[i + 5].x > uv[i].x, "tip bends further than the centre")
	for j in range(0, indices.size(), 3):
		var a := points[indices[j]]
		var b := points[indices[j + 1]]
		var c := points[indices[j + 2]]
		check((b - a).cross(c - a).length() > 0.00001, "each face has area")
		check(a.distance_to(b) < 0.2 and a.distance_to(c) < 0.2, "faces stay within one leaf")
