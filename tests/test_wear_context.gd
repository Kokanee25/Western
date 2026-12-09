extends TestCase
## The wear context (#1631, material layers M1; src/render/wear_context.gd): built with each spec building,
## its sources are where its lamps and stoves are, its openings are `light_openings`, its plan map is seeded
## (the same every build) and its R and G are the floors' traffic map, unchanged; SunShafts' dust reads it
## with dust_of's formula (#1576) unchanged for every building; and it is on the building's own materials.

const Lab := preload("res://experiments/building_lab/lab.gd")
const UNDERTAKER := "res://config/buildings/undertaker.json"
const SALOON_B := "res://config/buildings/saloon_b.json"


func _build(path: String) -> Node3D:
	Lab.spec_path = path
	var lab := Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	return lab


func test_sources_are_where_the_lamps_and_stoves_are() -> void:
	for path in [UNDERTAKER, SALOON_B]:
		var lab: Node3D = await _build(path)
		var b: FalseFrontBuilding = lab.building
		var c: WearContext = b.get(&"wear_context")
		check(c != null, "%s: built with its context" % path.get_file())
		check(c.sources.size() > 0 and c.sources.size() <= WearContext.MAX_SOURCES, "%s: 1 to 8 sources (%d)" % [path.get_file(), c.sources.size()])
		var lamps: Array = b.get(&"lamps")
		var near := 0
		for lamp: Node3D in lamps:
			var p := WearContext._local(b, lamp)
			for s: Vector4 in c.sources:
				if p.distance_to(Vector3(s.x, s.y, s.z)) < WearContext.SOURCE_MERGE + 0.01:
					near += 1
					break
		if c.sources.size() < WearContext.MAX_SOURCES:
			check(near == lamps.size(), "%s: every lamp is a source or by one (%d of %d)" % [path.get_file(), near, lamps.size()])
		else:
			check(near >= WearContext.MAX_SOURCES / 2, "%s: the sources are lamps' and stoves' (%d lamps by one)" % [path.get_file(), near])
		# The undertaker's two stoves (his cookstove, the glue stove) are sources at full smoke.
		if path == UNDERTAKER:
			for at: Vector3 in [Vector3(5.6, 0.0, 14.6), Vector3(8.9, 0.0, 11.3)]:
				var found := false
				for s: Vector4 in c.sources:
					found = found or (Vector2(s.x, s.z).distance_to(Vector2(at.x, at.z)) < 0.05 and s.w >= 1.0)
				check(found, "the undertaker's stove at %s is a source" % at)
		lab.queue_free()
		await physics_frames(2)


func test_openings_match_light_openings() -> void:
	var lab: Node3D = await _build(UNDERTAKER)
	var b: FalseFrontBuilding = lab.building
	var c: WearContext = b.get(&"wear_context")
	var lo: Array = b.call(&"light_openings")
	check(c.openings.size() == mini(lo.size(), WearContext.MAX_OPENINGS), "one opening each (%d of %d)" % [c.openings.size(), lo.size()])
	for i in c.openings.size():
		var o: Dictionary = c.openings[i]
		var src: Dictionary = lo[i]
		var r: Rect2 = src.rect
		var w: Dictionary = src.get("frame", RoomLight._wall_frame(b, StringName(src.wall)))
		var want: Vector3 = (w.origin as Vector3) + (w.along as Vector3).normalized() * (r.position.x + r.size.x * 0.5) + Vector3.UP * r.position.y
		check((o.at as Vector3).distance_to(want) < 0.001, "opening %d at its rect's foot (%s, %s)" % [i, o.at, want])
		check(is_equal_approx(float(o.half) * 2.0, r.size.x) and is_equal_approx(float(o.height), r.size.y), "opening %d its size" % i)
		check(o.kind == StringName(src.kind), "opening %d its kind" % i)
	lab.queue_free()
	await physics_frames(2)


func test_the_plan_map_is_seeded_and_keeps_the_traffic() -> void:
	var lab: Node3D = await _build(UNDERTAKER)
	var b: FalseFrontBuilding = lab.building
	var c: WearContext = b.get(&"wear_context")
	check(c.plan != null and c.plan.get_format() == Image.FORMAT_RGBA8, "a plan map, RGBA8")
	var again := WearContext.build(b)
	check(again.plan.get_data() == c.plan.get_data(), "built again it is the same map")
	var tw: Dictionary = b.call(&"traffic_ways")
	# (Its feet are the town's footfall since #1760: the undertaker's floor is baked.)
	var feet := Footfall.feet_of(String(b.get(&"spec_path")))
	check(feet != null and c.footfall, "the undertaker's feet are Footfall's bake, not the guess")
	var tm := MaterialLibrary.traffic_image(tw.size, tw.ways, tw.rooms, WearContext.PLAN_PX, 0.75, 0.5, feet)
	check(tm.get_size() == c.plan.get_size(), "the size of the traffic map")
	var diff := 0
	var damp := 0
	for j in tm.get_height():
		for i in tm.get_width():
			var a := tm.get_pixel(i, j)
			var p := c.plan.get_pixel(i, j)
			if absf(a.r - p.r) > 0.003 or absf(a.g - p.g) > 0.003:
				diff += 1
			if p.b > 0.05:
				damp += 1
	check(diff == 0, "R and G are the traffic map's, with the baked feet (%d texels differ)" % diff)
	check(damp > 20, "damp inside the doors and under the windows (%d texels)" % damp)
	# On the building's own materials: the plan, the sources and openings, the dust.
	var mats: Dictionary = b.get(&"_lib_mats")
	check(not mats.is_empty(), "library materials")
	for m: ShaderMaterial in mats.values():
		check(m.get_shader_parameter(&"wear_source_count") == c.sources.size(), "the sources on %s" % m.resource_name)
		check(m.get_shader_parameter(&"wear_opening_count") == c.openings.size(), "the openings on it")
		check(is_equal_approx(float(m.get_shader_parameter(&"wear_dust")), c.dust), "its dust")
		check(int(m.get_shader_parameter(&"wear_debug")) == 0, "no debug view")
	lab.queue_free()
	await physics_frames(2)


## dust_of's formula as #1576 wrote it, for every building's spec: the context keeps it.
func test_dust_is_dust_ofs_unchanged() -> void:
	var tn := SunShafts.tune()
	var dir := DirAccess.open("res://config/buildings")
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var node := SpecLike.new()
		node.spec = JSON.parse_string(FileAccess.get_file_as_string("res://config/buildings/" + f))
		var use: Dictionary = node.spec.get("use", {})
		var age := clampf(float(use.years) / tn.dust_full_years, 0.0, 1.0) if use.has("years") else tn.dust_unknown_age
		var clean := clampf(float(use.get("clean", 0.0)), 0.0, 1.0)
		var want := clampf(lerpf(tn.dust_floor, 1.0, age) * (1.0 - 0.85 * clean), 0.0, 1.0)
		check(is_equal_approx(SunShafts.dust_of(node), want), "%s: dust %.3f as before (%.3f)" % [f, SunShafts.dust_of(node), want])
		node.free()
		n += 1
	check(n >= 8, "every building's spec (%d)" % n)
	# A built one, aged by BuildingAge where it is, else by its years.
	var lab: Node3D = await _build(UNDERTAKER)
	var b: FalseFrontBuilding = lab.building
	var use: Dictionary = (b.get(&"spec") as Dictionary).use
	var wr := BuildingAge.wear(b)
	var age := wr if wr > 0.0 else clampf(float(use.years) / tn.dust_full_years, 0.0, 1.0)
	var want := clampf(lerpf(tn.dust_floor, 1.0, age) * (1.0 - 0.85 * float(use.clean)), 0.0, 1.0)
	check(is_equal_approx(SunShafts.dust_of(b), want), "the undertaker's built: %.3f (%.3f)" % [SunShafts.dust_of(b), want])
	lab.queue_free()
	await physics_frames(2)


class SpecLike:
	extends Node
	var spec := {}


## Layers 4-6 (#1556 M2): only the rooms' walls and ceilings take them (their own copies), the use and age are
## on them, and an old building's roof leaks are seeded (the same every build), inside its plan, under its roof.
func test_walls_inside_take_layers_four_to_six() -> void:
	check(WearContext.inside_finish("inside") and WearContext.inside_finish("inside_work") and WearContext.inside_finish("ceiling"),
			"the inside finishes are inside")
	check(WearContext.inside_finish("floor") and WearContext.inside_finish("timber"), "an upper floor's underside and the joists are")
	check(not WearContext.inside_finish("exterior") and not WearContext.inside_finish("trim") and not WearContext.inside_finish("framing"),
			"the outside, the trim and the framing aren't")
	var lab: Node3D = await _build(UNDERTAKER)
	var b: FalseFrontBuilding = lab.building
	var c: WearContext = b.get(&"wear_context")
	var ins := 0
	var outs := 0
	for k: String in b.get(&"_lib_mats"):
		var m: ShaderMaterial = b.get(&"_lib_mats")[k]
		var v := float(m.get_shader_parameter(&"wear_inside"))
		if k.ends_with("/in"):
			ins += 1
			check(v == 1.0, "%s draws the layers" % k)
			check(is_equal_approx(float(m.get_shader_parameter(&"wear_clean")), float(c.use.clean)), "%s: its clean" % k)
		else:
			outs += 1
			check(v == 0.0, "%s draws none" % k)
	check(ins > 0 and outs > 0, "inside and outside copies (%d, %d)" % [ins, outs])
	# The undertaker is twenty years old: his roof leaks, the same leaks every build.
	check(c.leaks.size() > 0 and c.leaks.size() <= 4, "an old roof leaks (%d)" % c.leaks.size())
	for l: Vector4 in c.leaks:
		check(l.x > 0.0 and l.x < c.plan_size.x and l.z > 0.0 and l.z < c.plan_size.y, "a leak inside the plan %s" % l)
		check(is_equal_approx(l.y, b.wall_height), "under the roof")
	var again := WearContext.build(b)
	check(again.leaks == c.leaks, "seeded")
	lab.queue_free()
	await physics_frames(2)
