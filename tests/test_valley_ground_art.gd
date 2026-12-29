extends TestCase
## The valley's ground drawn real and its scatter (#891, art's: ValleyGroundArt, ValleyScatter): the
## ground map baked from this valley.json, what it says at known places (Main Street, a wagon road, the
## creek, a pad, a town lot, the rail bed), the material made, and the scatter: nothing on a road, a
## pad, a lot or the rail bed; the same every run; boulders and trunks in a body a cell; quick to make.

var world: Node3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func test_the_map_is_baked_from_this_valley_json() -> void:
	var art := ValleyGroundArt.main()
	check(art.ready, "the ground map is there (godot --headless -s res://tools/textures/valley_ground_map.gd)")
	var t := ValleyTerrain.main()
	check_eq(Vector2i(art.width, art.depth), Vector2i(t.width, t.depth), "on the bake's grid")
	check_eq(art.valley_json_sha256, String(t.meta.get("valley_json_sha256", "")),
		"baked over the same valley.json as the heights (re-bake: tools/textures/valley_ground_map.gd)")


func test_the_map_knows_the_roads_and_the_town() -> void:
	var art := ValleyGroundArt.main()
	var ms := art.road_at(0.0, 0.0)
	check_eq(int(ms.class), ValleyGroundArt.MAIN_STREET, "Main Street at the crossroads")
	check_near(float(ms.half), 10.05, 0.01, "its half width to the fronts")
	var off := art.road_at(-60.0, 6.0)
	check_eq(int(off.class), ValleyGroundArt.MAIN_STREET, "Main Street west of the crossroads")
	check_near(absf(float(off.across)), 6.0, 0.01, "6 m across its middle")
	# The East Road between its bends (130, 0) -> (300, 40): a wagon road 5 m wide.
	var er := art.road_at(215.0, 20.0)
	check_eq(int(er.class), ValleyGroundArt.WAGON, "the East Road is a wagon road")
	check(absf(float(er.across)) < 1.0, "on its middle (%.2f m)" % float(er.across))
	check(art.off_road(215.0, 20.0) < 0.0, "inside it")
	check(art.off_road(215.0, 60.0) == INF or art.off_road(215.0, 60.0) > 5.0, "40 m off it, clear of it")
	check(art.flags_at(0.0, 30.0).lot, "a town lot behind the south fronts")
	check(art.flags_at(432.0, 470.0).pad, "Harlan's homestead's pad")
	check(art.kept_clear(0.0, 0.0), "nothing grows in Main Street")
	check(art.kept_clear(0.0, 30.0), "nor on a town lot")
	# The creek: somewhere along its line the map is at its bed.
	var line := ValleyLayout.main().water_line("creek")
	var mid := line[line.size() / 2]
	check(art.water_at(mid.x, mid.y) < 2.0, "the creek's line is at its bed (%.1f m)" % art.water_at(mid.x, mid.y))
	check(art.water_at(-1800.0, -1300.0) > 30.0, "the north-west corner is far from water")


func test_the_material_has_its_scans() -> void:
	var art := ValleyGroundArt.main()
	for m: ShaderMaterial in [art.material, art.tile_material]:
		check(m != null and m.shader != null, "a material with its shader")
		for layer in ["dirt", "dry", "grass", "trail", "mud", "rock"]:
			check(m.get_shader_parameter(StringName(layer + "_albedo")) is Texture2D, "%s's albedo" % layer)
			check(m.get_shader_parameter(StringName(layer + "_normal")) is Texture2D, "%s's normal" % layer)
			check(float(m.get_shader_parameter(StringName(layer + "_m"))) > 0.5, "%s's metres a tile" % layer)
	check(art.tile_material.get_shader_parameter(&"dug_tile") == true, "the dug tiles' own")


func _scatter() -> ValleyScatter:
	var s := ValleyScatter.new()
	s.setup(ValleyTerrain.main(), ValleyGroundArt.main(), load("res://config/valley_scatter.tres"))
	world.add_child(s)
	return s


## Every instance's place (world xz) and species, as the cells keep them.
func _instances(s: ValleyScatter) -> Array:
	var out := []
	for cell: Node3D in s.get_children():
		for p: Vector3 in cell.get_meta(&"points", PackedVector3Array()):
			out.append([String(cell.name).get_slice("_", 0), p])
	return out


func test_the_scatter_keeps_off_roads_pads_and_lots() -> void:
	var s := _scatter()
	var art := ValleyGroundArt.main()
	var u := Time.get_ticks_msec()
	# The sheriff's road by the opening site, and Harlan's place.
	s.make_all_round(Vector3(480.0, 0.0, 120.0))
	var ms := Time.get_ticks_msec() - u
	var all := _instances(s)
	check(all.size() > 200, "something grows round the opening site (%d)" % all.size())
	var bad := 0
	# The streets' stones and clods lie in the roads by their rule (`on_road`, #962).
	var in_road := {}
	for d: Dictionary in (load("res://config/valley_scatter.tres") as ValleyScatterTuning).species:
		if d.has("on_road"):
			in_road[String(d.name)] = true
	for it: Array in all:
		var p: Vector3 = it[1]
		if in_road.has(it[0]):
			continue
		var f := art.flags_at(p.x, p.z)
		if art.off_road(p.x, p.z) < 0.0 or f.pad or f.lot or f.rail:
			bad += 1
			if bad < 6:
				print("  on the way: %s at %s off_road %.2f %s" % [it[0], p, art.off_road(p.x, p.z), f])
	check_eq(bad, 0, "none on a road, a pad, a lot or the rail bed")
	check(ms < 20000, "made round a place in %d ms" % ms)
	print("  scatter round the opening site: %d instances, %d cells in %d ms, %s" % [all.size(), s.cells_made, ms, s.placed])


func test_stones_and_clods_lie_in_the_street() -> void:
	var s := _scatter()
	var art := ValleyGroundArt.main()
	s.make_all_round(Vector3(10.0, 0.0, 0.0))
	var n := 0
	var off := 0
	for it: Array in _instances(s):
		if it[0] != "pebbles" and it[0] != "clods":
			continue
		n += 1
		var p: Vector3 = it[1]
		if art.off_road(p.x, p.z) > 0.0 or art.flags_at(p.x, p.z).pad:
			off += 1
	check(n > 20, "stones and clods in the town's streets (%d)" % n)
	check_eq(off, 0, "all inside a road")


func test_the_scatter_is_the_same_every_run() -> void:
	var a := _scatter()
	a.make_all_round(Vector3(-1100.0, 0.0, 1030.0))
	var first := _instances(a)
	a.queue_free()
	await physics_frames(1)
	var b := _scatter()
	b.make_all_round(Vector3(-1100.0, 0.0, 1030.0))
	var second := _instances(b)
	check_eq(second.size(), first.size(), "as many")
	var same := true
	for i in mini(first.size(), second.size()):
		if not (first[i][1] as Vector3).is_equal_approx(second[i][1]):
			same = false
			break
	check(same, "in the same places")


func test_bodies_are_few() -> void:
	var s := _scatter()
	s.make_all_round(Vector3(-1100.0, 0.0, 1030.0))
	var bodies := 0
	var shapes := 0
	for cell: Node3D in s.get_children():
		for c in cell.get_children():
			if c is StaticBody3D:
				bodies += 1
				shapes += (c as StaticBody3D).get_shape_owners().size()
	check(bodies <= 250, "a body a cell at most (%d bodies, %d shapes)" % [bodies, shapes])
	check(shapes > 0, "the trunks and boulders can be stood behind")


func test_the_scatter_frees_what_it_leaves() -> void:
	var s := _scatter()
	s.make_all_round(Vector3(480.0, 0.0, 120.0))
	var n := s.get_child_count()
	s.make_all_round(Vector3(-1500.0, 0.0, -1000.0))
	await physics_frames(1)
	check(s.get_child_count() <= n + 400, "the cells left behind are freed (%d then %d)" % [n, s.get_child_count()])
	var far := 0
	for cell: Node3D in s.get_children():
		if not cell.is_queued_for_deletion() and Vector2(cell.position.x, cell.position.z).distance_to(Vector2(480, 120)) < 300.0:
			far += 1
	check_eq(far, 0, "none left round the first place")


func test_occidental_verge_only_adds_detail_beside_the_walk() -> void:
	var control := _scatter()
	control.occidental_verge = false
	var trial := _scatter()
	trial.occidental_verge = true
	var added := {}
	for s: ValleyScatter in [control, trial]:
		for species: ValleyScatter.Species in s._species:
			if species.d.name in ["pebbles", "grasstwo"]:
				s._make(Vector3i(species.index, 0, -1))
				s._make(Vector3i(species.index, -1, -1))
	for cell: Node3D in trial.get_children():
		var other := control.get_node(NodePath(cell.name))
		var before: PackedVector3Array = other.get_meta(&"points")
		var after: PackedVector3Array = cell.get_meta(&"points")
		check_eq(after.slice(0, before.size()), before, "the original scatter stays put")
		var new_instances := 0
		for i in range(other.get_child_count(), cell.get_child_count()):
			var batch := cell.get_child(i) as MultiMeshInstance3D
			check(batch != null, "detail adds no collision body")
			if batch:
				check_eq(batch.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
						"each extra batch casts a shadow")
				new_instances += batch.multimesh.instance_count
		check_eq(new_instances, after.size() - before.size(), "one draw instance per extra point")
		for p: Vector3 in after.slice(before.size()):
			check(p.x > 5.16 and p.x < 20.34 and p.z > -7.65 and p.z < -6.2, "inside saloon verge")
			check(absf(p.x - 8.9) > 1.4, "nothing in front of the steps")
			var kind := String(cell.name).get_slice("_", 0)
			added[kind] = added.get(kind, 0) + 1
	check(added.get("pebbles", 0) >= 80 and added.get("grasstwo", 0) >= 20, "both scans placed")
	print("  Occidental verge: ", added)


func test_occidental_gravel_is_stable_across_streaming_cells() -> void:
	const Verge := preload("res://src/art/occidental_verge.gd")
	var all := Verge.road_samples(Verge.ROAD)
	check_eq(all, Verge.road_samples(Verge.ROAD), "same gravel after revisiting town")
	check(all.size() > 900 and all.size() < 2400, "bounded number of stones")
	var remaining := {}
	for sample in all:
		remaining[sample] = true
		check(sample.y >= -5.5 or absf(sample.x - 8.9) >= 1.45, "step approach clear")
	for x in range(-1, 2):
		for z in range(-1, 1):
			var cell := Rect2(x * 32, z * 32, 32, 32)
			for sample in Verge.road_samples(cell):
				check(remaining.erase(sample), "each stone belongs to a single cell")
	check(remaining.is_empty(), "cell seams lose no gravel")
	check(Verge.road_samples(Rect2(64, 0, 32, 32)).is_empty(), "outside the trial")
	print("  Occidental road stones: ", all.size())


func test_occidental_road_only_adds_visual_detail() -> void:
	var control := _scatter()
	var trial := _scatter()
	var enabled := "--occidental-road" in OS.get_cmdline_user_args()
	check_eq(control.occidental_road, enabled, "gravel switch")
	for mat: ShaderMaterial in [control.art.material, control.art.tile_material]:
		check_eq(mat.get_shader_parameter(&"occidental_road"), enabled, "surface switch")
	control.occidental_road = false
	trial.occidental_road = true
	for s: ValleyScatter in [control, trial]:
		for species: ValleyScatter.Species in s._species:
			if species.d.name == "pebbles":
				s._make(Vector3i(species.index, 0, -1))
	var before := control.get_node("pebbles_0_-1")
	var after := trial.get_node("pebbles_0_-1")
	var old: PackedVector3Array = before.get_meta(&"points")
	var points: PackedVector3Array = after.get_meta(&"points")
	check_eq(points.slice(0, old.size()), old, "base scatter unchanged")
	var count := 0
	for i in range(before.get_child_count(), after.get_child_count()):
		var batch := after.get_child(i) as MultiMeshInstance3D
		check(batch != null, "no collision bodies")
		if batch:
			count += batch.multimesh.instance_count
	check(count > 0 and count == points.size() - old.size(), "one instance per stone")


func test_occidental_landscape_repeats_and_keeps_the_east_road_clear() -> void:
	const Scrub := preload("res://src/art/occidental_landscape.gd")
	var s := _scatter()
	var enabled := "--occidental-landscape" in OS.get_cmdline_user_args()
	check_eq(s.occidental_landscape, enabled, "landscape flag")
	for mat: ShaderMaterial in [s.art.material, s.art.tile_material]:
		check_eq(mat.get_shader_parameter(&"occidental_landscape"), enabled, "ground flag")
	s.occidental_landscape = true
	for species: ValleyScatter.Species in s._species:
		var kind := String(species.d.name)
		if not Scrub.PLANTS.has(kind):
			continue
		var side := float(species.d.cell)
		var cx := floori(145.0 / side)
		var cell := Rect2(cx * side, -side, side, side)
		var samples := Scrub.samples(kind, cell, s.art)
		check_eq(samples, Scrub.samples(kind, cell, s.art), "same %s on return" % kind)
		check(Scrub.samples(kind, Rect2(0, 0, side, side), s.art).is_empty(), "none in town")
		for p in samples:
			check(cell.has_point(Vector2(p.x, p.y)), "belongs to the streamed cell")
			check(not s.art.kept_clear(p.x, p.y, Scrub.PLANTS[kind][5]), "outside roads, lots and pads")
			check(s.art.water_at(p.x, p.y) >= 2.0, "dry ground")
		var key := Vector3i(species.index, cx, -1)
		s._make(key)
		var node := s._cells[key] as Node3D
		var points: PackedVector3Array = node.get_meta(&"points")
		check(not samples.is_empty() and points.size() >= samples.size(), "placed %s" % kind)
		for child in node.get_children():
			check(child is MultiMeshInstance3D, "no new bodies")
	print("  East Road cell counts ", s.placed)


func test_frontage_letters_follow_the_glass_and_leave_other_lots_alone() -> void:
	var frontage := preload("res://src/art/occidental_frontage.gd")
	var shared := SashWindow.pane_material()
	var local := {}
	var words := []
	for column in [1, 0]:
		var pane := MeshInstance3D.new()
		world.add_child(pane)
		pane.material_override = shared
		frontage._glaze(pane, "side/window_353_170/lower/pane%d_0" % column, local)
		check(pane.material_override != shared, "saloon has its own glass")
		var letters := pane.get_node("Lettering") as Label3D
		words.append(letters.text)
		check(letters.is_visible_in_tree(), "visible on the pane")
		pane.hide()
		check(not letters.is_visible_in_tree(), "gone with the pane")
	check_eq(words, ["ROOMS", "TO LET"], "read from the side walk")
	check_eq(local.size(), 1, "same size shares a local copy")
	check(shared.get_shader_parameter(&"frontage") != true, "other buildings untouched")


func test_frontage_keeps_the_original_trunk_collision_and_independent_leaf_meshes() -> void:
	var test_grove := preload("res://src/art/occidental_grove.gd").new()
	test_grove.frontage = false
	var before := test_grove.plant(world, null)
	test_grove.frontage = true
	var after := test_grove.plant(world, null)
	for name in ["Cottonwood0", "Cottonwood1"]:
		var original := before.get_node(name) as StaticBody3D
		var tree := after.get_node(name) as StaticBody3D
		check_eq(tree.position, original.position, "trunk placement")
		var shape := (tree.get_child(0) as CollisionShape3D).shape as CylinderShape3D
		var old := (original.get_child(0) as CollisionShape3D).shape as CylinderShape3D
		check_eq(Vector2(shape.radius, shape.height), Vector2(old.radius, old.height), "trunk collider")
		var bark := tree.get_node("Bark") as MeshInstance3D
		var arrays := bark.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var reversed := 0
		for i in range(0, vertices.size(), 3):
			var a := vertices[i + 1] - vertices[i]
			var b := vertices[i + 2] - vertices[i]
			if b.cross(a).dot(normals[i] + normals[i + 1] + normals[i + 2]) < 0.0:
				reversed += 1
		check_eq(reversed, 0, "trunk and limbs both face out")
		var canopy := tree.get_node("Leaves") as MeshInstance3D
		check(canopy.mesh != original.get_node("Leaves").mesh, "separate leaves")
		check(canopy.get_aabb().position.y > 3.0, "leaves above riders")


func test_occidental_grove_keeps_the_steps_open_and_repeats_the_wind() -> void:
	var study := preload("res://src/art/occidental_grove.gd").new()
	var grove := study.plant(world, null)
	check_eq(grove.get_child_count(), 4, "two trees, bunchgrass and road dust")
	for i in study.SITES.size():
		var tree := grove.get_node("Cottonwood%d" % i) as StaticBody3D
		var p := tree.position
		check_near(p.y, ValleyTerrain.main().height(p.x, p.z), 0.001, "root at terrain height")
		check(tree.get_child(0) is CollisionShape3D, "trunk is solid")
		var crown := tree.get_node("Leaves") as MeshInstance3D
		check(crown.get_aabb().position.y > 3.0, "branches clear riders")
		check(crown.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "leaves cast shadows")
	var grass := grove.get_node("Bunchgrass") as MeshInstance3D
	var clear := true
	for p: Vector3 in grass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if p.x > 7.8 and p.x < 10.0:
			clear = false
			break
	check(clear, "the flight and its approach stay clear")
	study.freeze(0.5)
	for material in study.materials:
		check_eq(material.get_shader_parameter(&"study_time"), 0.5, "one wind clock")
	var again := preload("res://src/art/occidental_grove.gd").new().plant(world, null)
	for part in ["Cottonwood0/Leaves", "Cottonwood1/Leaves", "Bunchgrass", "RoadDust"]:
		check_eq(grove.get_node(part).get_aabb(), again.get_node(part).get_aabb(), "same seeded shape")


func test_occidental_street_keeps_the_walk_open_and_the_horses_distinct() -> void:
	ValleyRegion.set_to(Vector2(12.0, -7.5), 0.5, "saloon steps")
	var town := ValleyTown.new()
	world.add_child(town)
	var street := ValleyStreetDressing.new()
	street.town = town
	street.places = Waypoints.new()
	town.add_ways(street.places)
	world.add_child(street)
	var trial := preload("res://src/art/occidental_street.gd")
	if not "--occidental-street" in OS.get_cmdline_user_args():
		check(not street.summary().by.has("plank_bench"), "no bench by default")
		trial.dress(street)
	ValleyRegion.off()
	check(street.skipped.is_empty(), "clear of paths and other street props: %s" % [street.skipped])
	var by: Dictionary = street.summary().by
	for entry in trial.PORCH:
		check_eq(by.get(entry.kit, 0), 1, "one %s on the walk" % entry.kit)
	if not Horse.available():
		return
	var phases := {}
	var coats := {}
	for horse: Horse in street.horses:
		var p := horse.global_position
		if horse.tied and p.z < 0.0 and p.x > 10.0 and p.x < 16.0:
			phases[horse.animation.current_animation_position] = true
			var near := horse.parts[&"coat"] as MeshInstance3D
			var far := horse.parts[&"coat_lod"] as MeshInstance3D
			var tint = near.material_override.get_shader_parameter(&"tint")
			check_eq(tint, far.material_override.get_shader_parameter(&"tint"), "same coat at a distance")
			check(near.material_override != Horse.material(Horse.COAT), "shared horse material stays intact")
			coats[tint] = true
	check_eq(phases.size(), 3, "each horse starts at a different point in the idle")
	check_eq(coats.size(), 3, "three coats at the saloon rail")


func test_east_block_keeps_the_wagon_lane_and_door_paths_open() -> void:
	var study := preload("res://src/art/occidental_block.gd")
	ValleyRegion.set_to(Vector2(30, -4), 39.0, "east block")
	var town := ValleyTown.new()
	world.add_child(town)
	var street := ValleyStreetDressing.new()
	street.town = town
	street.places = Waypoints.new()
	town.add_ways(street.places)
	world.add_child(street)
	var before := street.made.size()
	study._line(world, street)
	for entry in study.LOADS:
		street._entry(entry, "street")
	for p: Vector2 in study.TREELINE:
		check(study._site(street, p, 0.32, "cottonwood").is_finite(), "room for tree at %s" % p)
	ValleyRegion.off()
	check(street.skipped.is_empty(), "no rejected placements %s" % [street.skipped])
	check_eq(street.made.size() - before, 14, "all freight and stores")
	check_eq(world.find_children("Telegraph*", "StaticBody3D", false, false).size(), 4, "four pole bodies")
	var wire := world.get_node("Wires") as MeshInstance3D
	check(wire.get_aabb().position.y > 5.2, "wire clears the covered wagon")
	for i in range(before, street.made.size()):
		check(absf(street.made[i].at.z) > 5.0, "nothing stacked in the wheel tracks")


func test_east_block_canvas_and_chaff_are_visual_only() -> void:
	var study := preload("res://src/art/occidental_block.gd")
	var canopy := study._canvas()
	var bounds := canopy.get_aabb()
	check(bounds.size.x < 3.0 and bounds.position.y > -1.0, "inside one street bay and above the rider")
	check(bounds.size.z > 1.2, "projects over the boardwalk")
	study._litter(world)
	var litter := world.get_node("Chaff") as MeshInstance3D
	check(litter.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no chaff shadow draw")
	check(world.find_children("*", "CollisionObject3D", true, false).is_empty(), "no loose blockers")


func test_canopy_crossing_has_clear_tracks_and_independent_trunk_shapes() -> void:
	var study := preload("res://src/art/occidental_canopy.gd")
	ValleyRegion.set_to(Vector2(30, -4), 39.0, "east block")
	var town := ValleyTown.new()
	world.add_child(town)
	var street := ValleyStreetDressing.new()
	street.town = town
	street.places = Waypoints.new()
	town.add_ways(street.places)
	world.add_child(street)
	var grove := preload("res://src/art/occidental_grove.gd").new().plant(world, null)
	var block := Node3D.new()
	block.name = "EastBlock"
	grove.add_child(block)
	study.dress(grove, street)
	study.dress(grove, street)
	ValleyRegion.off()
	check_eq(block.get_child_count(), 1, "one canopy")
	check(street.skipped.is_empty(), "trunks off the ways and clear of the teams %s" % [street.skipped])
	var group := block.get_node("Canopy")
	check_eq(group.find_children("*", "CollisionShape3D", true, false).size(), study.SITES.size(),
			"one collider per trunk and none in the grass")
	var original := grove.get_node("Cottonwood1").get_child(0) as CollisionShape3D
	check_near(original.shape.radius, 0.26, 0.001, "shared source stays the same size")
	for i in study.SITES.size():
		var tree := group.get_node("Crossing%d" % i) as StaticBody3D
		var hit := tree.get_child(0) as CollisionShape3D
		check_near(hit.shape.radius, 0.26 * study.SITES[i].z, 0.001, "radius follows the tree")
		check(absf(tree.position.z) > 5.5, "clear wheel tracks")
		check_eq(tree.get_node("Leaves").material_override, grove.get_node("Cottonwood0/Leaves").material_override,
				"one wind clock")
	var plants := group.find_children("*", "MultiMeshInstance3D", false, false)
	check_eq(plants.size(), 5, "two sage meshes, three grasses")
	# The headless renderer returns identity for every MultiMesh transform.
	# Check the same seeded placements before they reach the renderer.
	var rng := RandomNumberGenerator.new()
	rng.seed = 188204
	var patches := study.POCKETS.duplicate()
	for site: Vector4 in study.SITES:
		patches.append(study.root_patch(site))
	for node: MultiMeshInstance3D in plants:
		var batch := node.multimesh
		var centre := batch.mesh.get_aabb().get_center()
		var points := study.samples(batch.mesh, patches, node.name.begins_with("wild_"), rng)
		check_eq(points.size(), batch.instance_count, "repeatable planting")
		var clear := true
		for xf: Transform3D in points:
			var p := xf * Vector3(centre.x, 0, centre.z)
			if absf(p.z) < 5.09 or absf(p.x) < 2.69:
				clear = false
		check(clear, "keep both wagon lanes clear of grass and sage")


func test_surface_ground_follows_the_flag_for_land_and_dug_tiles() -> void:
	var art := ValleyGroundArt.main()
	for mat: ShaderMaterial in [art.material, art.tile_material]:
		check_eq(mat.get_shader_parameter(&"occidental_surface"), "--occidental-surface" in OS.get_cmdline_user_args(),
				"same ground on both sides of the tile seam")
		for layer in ["mud", "dry"]:
			check(mat.get_shader_parameter(StringName(layer + "_rough")) is Texture2D, "roughness for " + layer)


func test_surface_trough_keeps_the_water_and_the_original_damageable_members() -> void:
	var trough := WaterTrough.new()
	trough.structure_id = &"surface_trough"
	trough.position.y = 0.31
	trough.length = 2.4
	trough.rests = true
	world.add_child(trough)
	var water := trough.get_node("Water") as MeshInstance3D
	var level := water.global_position
	var boards := trough.get_members().duplicate()
	check(boards.size() > 4, "built the trough")
	preload("res://src/art/occidental_surface.gd")._trough(trough)
	check_eq(trough.get_members(), boards, "same bodies")
	check_eq(water.global_position, level, "water height preserved")
	check(trough.is_in_group(&"water_source"), "bucket source kept")
	for m: StructureMember in boards:
		var mat := m.drawn_material() as ShaderMaterial
		check_near(mat.get_shader_parameter(&"trough_base"), 0.31, 0.001, "damp line relative to the trough")
		var box := m.drawn_transform() * m.drawn_mesh().get_aabb()
		check(AABB(-m.size * 0.5, m.size).grow(0.001).encloses(box), "mesh fits its member")


func test_relief_follows_the_drawn_grid_and_leaves_a_hole_open() -> void:
	const Relief := preload("res://src/art/occidental_relief.gd")
	var land := ValleyGround.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for j in 4:
		for i in 4:
			v.append(Vector3(2*i, float(i*j), 2*j))
			n.append(Vector3.UP)
			c.append(Color.WHITE)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	var idx := land._grid_index(3, 3, {Vector2i(1, 1): true})
	a[Mesh.ARRAY_INDEX] = idx
	land.free()
	var mat := ShaderMaterial.new()
	mat.shader = load(ValleyGroundArt.SHADER)
	Relief.enable(mat)
	var refine: Callable = mat.get_meta(&"refine_ground")
	refine.call(a, Vector3(192,0,0), 3, 3)
	check_eq(a[Mesh.ARRAY_VERTEX].size(), 16, "distant mesh unchanged")
	refine.call(a, Vector3(8,0,-6), 3, 3)
	check_eq(a[Mesh.ARRAY_INDEX].size(), idx.size() * Relief.DIVISIONS * Relief.DIVISIONS, "eight quads refined")
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var weights: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var clear := true
	var seam := true
	var moved := false
	for i in range(16, points.size()):
		var p := points[i]
		var edge := maxf(absf(p.x - 3.0), absf(p.z - 3.0))
		clear = clear and edge >= 1.0
		if edge == 1.0 or edge == 3.0:
			seam = seam and weights[i].x == 0.0
		moved = moved or weights[i].x == 1.0
	check(clear, "hole stays clear")
	check(seam, "mesh matches both the dig and the coarse grid")
	check(moved, "only the interior receives displacement")
	check_eq(points[16 + (Relief.DIVISIONS + 2) * (Relief.DIVISIONS / 2)].y, 0.0, "original diagonal")
	check_eq(points.size(), 16 + 8 * (Relief.DIVISIONS + 1) * (Relief.DIVISIONS + 1), "local refinement only")
	check_eq(idx.size(), 48, "shared index untouched")


func test_relief_low_plants_repeat_and_keep_the_paths_clear() -> void:
	const Plants := preload("res://src/art/occidental_meadow.gd")
	var first := Plants.meadow(ValleyTerrain.main()).surface_get_arrays(0)
	var second := Plants.meadow(ValleyTerrain.main()).surface_get_arrays(0)
	check(first[Mesh.ARRAY_VERTEX] == second[Mesh.ARRAY_VERTEX], "same plants at the same sites")
	var clear := true
	var town := ValleyTown.new()
	town.layout = ValleyLayout.main()
	town.terrain = ValleyTerrain.main()
	town._find_walks()
	var lot: Dictionary = town.walks.filter(func(w): return w.id == "saloon")[0]
	town.free()
	var roots := 0
	var tips := 0
	var points: PackedVector3Array = first[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = first[Mesh.ARRAY_TEX_UV]
	for i in points.size():
		var p := points[i]
		# Worst-case excursion from occidental_wind.gdshader, including rustle.
		var bend := uv[i].x * (1.0 + 0.35 + 0.28)
		var margin := 0.20 if uv[i].x == 0.0 else 0.02
		var from_edge := absf(p.x - float(lot.door)) - float(lot.door_w) * 0.5
		clear = clear and absf(p.z) - 0.036 * bend > 5.0
		clear = clear and (p.z > 0.0 or from_edge - 0.098 * bend > margin)
		if uv[i].x == 0.0:
			roots += 1
		elif uv[i].x > 0.5:
			tips += 1
	check(clear, "clear of the cart path and actual stair edges even in a gust")
	check(roots > 0 and tips > 0, "fixed roots and flexible seed heads")


func test_horizon_shares_five_crowns_and_leaves_the_trunks_in_place() -> void:
	var maker := preload("res://src/art/occidental_grove.gd").new()
	maker.frontage = true
	var grove := maker.plant(world, null)
	var row := Node3D.new()
	grove.add_child(row)
	for i in 6:
		var copy := grove.get_node("Cottonwood%d" % (i % 2)).duplicate() as StaticBody3D
		row.add_child(copy)
		copy.position.x += 4.0 * i
	var trunks := {}
	for tree: StaticBody3D in grove.find_children("*", "StaticBody3D", true, false):
		trunks[tree] = [tree.global_transform, tree.get_child(0).shape]
	maker.freeze(0.5)
	preload("res://src/art/occidental_crowns.gd").dress(grove, maker)
	var crowns := {}
	var outlines := {}
	for tree: StaticBody3D in trunks:
		check_eq([tree.global_transform, tree.get_child(0).shape], trunks[tree], "trunk and collision unchanged")
		var leaves := tree.get_node("Leaves") as MeshInstance3D
		var bounds := leaves.get_aabb()
		crowns[leaves.mesh] = true
		outlines[bounds] = true
		check(bounds.position.y > 3.0, "room under the crown")
		check_eq(leaves.material_override.get_shader_parameter(&"study_time"), 0.5, "same wind clock")
		check(leaves.material_override.get_shader_parameter(&"branch_light") == true, "two-sided foliage lighting")
		if tree.name == &"Cottonwood0" and tree.get_parent() == grove:
			check(bounds.end.x < 1.0, "west tree reaches away from the balcony")
	check_eq(crowns.size(), 5, "copies reuse the three open shapes")
	check_eq(outlines.size(), 5, "the five silhouettes differ")


func test_shopfront_keeps_each_pane_and_trim_on_its_own_member() -> void:
	var house := Structure.new()
	house.structure_id = &"test_shopfront"
	world.add_child(house)
	var probe := ReflectionProbe.new()
	probe.name = "StreetReflections"
	house.add_child(probe)
	var jamb := house.add_member("front/trim_808_154/jamb0", &"trim", &"dark_trim",
			Vector3(0.1, 2.5, 0.02), Vector3(1, 2, 0))
	var size := Vector3(0.832, 1.103, 0.003)
	var id := "front/window_808_154/upper/pane1_0"
	var member := house.add_member(id, &"glass", &"glass", size, Vector3(0, 2, 0))
	SashWindow.dress_pane(member)
	var pane := member.drawn_node()
	var shared := pane.material_override
	preload("res://src/art/occidental_frontage.gd")._glaze(pane, id, {})
	preload("res://src/art/occidental_threshold.gd").new()._windows(house)
	var street := ValleyStreetDressing.new()
	var shop := preload("res://src/art/occidental_shopfront.gd").new()
	shop.dress(house, street)
	shop.dress(house, street)
	street.free()
	check_eq(house.member_count(), 2, "no extra collision or damage members")
	check_eq(house.panes(), [member], "pane can still be shattered")
	check_eq(shared, SashWindow.pane_material(size * 0.5), "library unchanged")
	check_eq(pane.material_override.shader, preload("res://src/art/occidental_glass.gdshader"), "local glass")
	check_eq(pane.material_override.get_shader_parameter(&"half_size"), size * 0.5, "putty follows pane size")
	check_eq(jamb.find_children("Casing*", "", false, false).size(), 1, "one casing per support")
	var bill := pane.get_node("WindowBill") as Node3D
	check_eq(bill.find_children("*", "Label3D", true, false).size(), 5, "printed notice")
	pane.hide()
	check(not bill.is_visible_in_tree(), "paper disappears with the pane")
	check(jamb.get_node("Casing/BillOfFare").is_visible_in_tree(), "menu stays with the jamb")


func test_shopfront_bench_draws_its_seat_under_the_tools() -> void:
	var bench := PropKit.spawn(&"plank_bench")
	world.add_child(bench)
	var top := bench.get_member("%s/top" % bench.structure_id)
	var at := top.global_position
	for i in 2:
		preload("res://src/art/occidental_shopfront.gd")._align_seat(bench)
		var seat := top.drawn_node()
		var box := seat.transform * seat.get_aabb()
		check_near(box.position.y, -0.5 * top.size.y, 0.0001, "plank meets the legs")
		check_near(box.end.y, 0.5 * top.size.y, 0.003, "worn surface supports the saw")
		check_eq(top.global_position, at, "collision stays in place")


func test_foothills_fills_the_distance_without_adding_obstacles() -> void:
	var maker := preload("res://src/art/occidental_grove.gd").new()
	var grove := maker.plant(world, null)
	var scene := preload("res://src/art/occidental_foothills.gd").new()
	var grass := grove.get_node("Bunchgrass") as MeshInstance3D
	maker.freeze(0.5)
	scene.plant(grove)
	scene.plant(grove)
	var land := grove.get_node("Foothills")
	check_eq(grove.find_children("Foothills*", "", false, false).size(), 1, "one set per block")
	check(land.find_children("*", "CollisionObject3D", true, false).is_empty(), "no new collision")
	var rise := land.get_node("RollingGround") as MeshInstance3D
	var walls := land.get_node("Outbuildings") as MeshInstance3D
	check(rise.get_aabb().size.y > 30.0 and walls.get_aabb().size.y > 10.0, "folds and wind pumps")
	check_eq(scene._rise(Vector2(22, -7)), 0.0, "no lift beneath the street")
	check_eq(scene._rise(Vector2(224, 0)), 0.0, "open East Road")
	for site: Vector2 in scene.PASTURES:
		check(not scene.art.kept_clear(site.x, site.y, 9.0), "farm clear of roads and other lots")
	var stands := 0
	for layer: GeometryInstance3D in land.get_children():
		check_eq(layer.custom_aabb.get_center(), Vector3.ZERO, "ranges measured from town")
		check(layer.visibility_range_end <= 75.0, "distant scenery stays in the town study")
		if layer is MultiMeshInstance3D and "_trunk_" in String(layer.name):
			stands += layer.multimesh.instance_count
	check(stands > 200, "cottonwoods and pines on the slopes")
	var oats := grove.get_node("WildOats") as MeshInstance3D
	check_eq(oats.material_override, grass.material_override, "shared wind clock")
	check_eq(oats.material_override.get_shader_parameter(&"study_time"), 0.5, "frozen wind for stills")
	check(oats.material_override.get_shader_parameter(&"foothills") == true, "gusts enabled")
	check(oats.mesh.surface_get_array_len(0) > 35000, "scattered stems")


func test_foothills_cottonwood_keeps_the_walk_and_balcony_clear() -> void:
	var maker := preload("res://src/art/occidental_grove.gd").new()
	maker.frontage = true
	maker.foothills = true
	var west := maker.crown(0)
	var east := maker.crown(1)
	var blades: AABB = west[1].get_aabb()
	check(blades.end.x < 1.0 and east[1].get_aabb().position.x > -1.6, "balcony clearance")
	check(blades.position.y > 3.0 and east[1].get_aabb().position.y > 3.0, "walk clearance")
	check_eq(maker.crown(0)[1].get_aabb(), blades, "same seed and branch habit")
	maker.foothills = false
	check(maker.crown(0)[1].get_aabb() != blades, "earlier crown stays available")
