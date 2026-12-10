extends TestCase
## Material layers M3 (#964; docs/briefs/material-layers.md): the wear atlas is one tileable RGBA texture with
## mipmaps, on every library material; a floor's worn path, dirt and dust come from the plan map alone (no map, no
## path: Sean, 2026-12-09), and FL1 draws them with layers 3, 4 and 7 (wl_floor); FN1 carries its pores and rays.

const INC := "res://src/render/wear_layers.gdshaderinc"
const SHADER := "res://src/render/scan_wood.gdshader"


func _text(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_as_text() if f else ""


func test_the_atlas_is_one_tileable_rgba_texture_with_mipmaps() -> void:
	var tex := MaterialLibrary.wear_atlas()
	check(tex != null, "the wear atlas loads")
	if tex == null:
		return
	var img := tex.get_image()
	check(img.get_width() == 1024 and img.get_height() == 1024, "1024 square (%dx%d)" % [img.get_width(), img.get_height()])
	check(img.has_mipmaps(), "it has mipmaps (its .import: mipmaps/generate=true)")
	if img.is_compressed():
		img.decompress()
	# Tileable: its opposite edges are as alike as two neighbouring columns inside it.
	var w := img.get_width()
	var seam := 0.0
	var inner := 0.0
	for j in range(0, w, 8):
		var a := img.get_pixel(w - 1, j)
		var b := img.get_pixel(0, j)
		var c := img.get_pixel(w / 2, j)
		var d := img.get_pixel(w / 2 + 1, j)
		seam += absf(a.r - b.r) + absf(a.a - b.a)
		inner += absf(c.r - d.r) + absf(c.a - d.a)
	check(seam < inner * 2.0 + 1.0, "its left and right edges meet (seam %.2f, inside %.2f)" % [seam, inner])


func test_every_library_material_gets_the_atlas() -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load(SHADER)
	MaterialLibrary.apply(sm, MaterialLibrary.entry("floor_fir_worn"), 1.0, &"floor")
	check(sm.get_shader_parameter(&"wear_atlas") != null, "FL1 has the wear atlas")


func test_fn1_has_its_pores_and_rays() -> void:
	var e: Dictionary = MaterialLibrary.entry("furniture_oak")
	check(float(e.get("pores", 0.0)) > 0.0, "FN1 draws pores")
	check(float(e.get("ray_fleck", 0.0)) > 0.0, "FN1 draws ray fleck")
	var sm := ShaderMaterial.new()
	sm.shader = load(SHADER)
	MaterialLibrary.apply(sm, e, 1.0, &"board")
	check(float(sm.get_shader_parameter(&"pores")) > 0.0, "the material takes its pores")


func test_no_map_no_path_and_the_floor_draws_layers_three_four_seven() -> void:
	var inc := _text(INC)
	var sh := _text(SHADER)
	# The path without a plan map was a guessed patchy wear (0.3 everywhere); now nothing.
	# (The old guess and wash stay only as `--wear-m3=off`'s before, behind `wear_m3`.)
	check(inc.contains("vec2 tm = wear_m3 ? vec2(0.0) : vec2(0.3, 0.0);"), "no plan map: no worn path (but the before's)")
	check(inc.contains("float wl_floor("), "wl_floor: layers 3, 4 and 7 on a floor")
	check(sh.contains("wl_floor(col, nrm, rough"), "scan_wood draws a traffic floor's top with wl_floor")
	# The old milky lift is gone.
	check(sh.contains("} else if (!wear_m3 && traffic > 0.0") and sh.count("wl_traffic_before(") == 1, "the pale wash is drawn only as the before")


func test_the_floors_wear_reads_only_the_plan_map() -> void:
	# #1760's footfall drops into the plan map's R and G with no art change: the floor's and furniture's M3 layers
	# place nothing by the doors, the stoves, the lamps, the room's shape or the height bands.
	var inc := _text(INC)
	for fn in ["float wl_floor(", "float wl_floor_m3(", "float wl_furniture_dust(", "float wl_furniture_hands(", "vec2 wl_traffic("]:
		var a := inc.find(fn)
		check(a >= 0, "%s is there" % fn)
		var body := inc.substr(a, inc.find("\n}\n", a) - a)
		for placed in ["wear_open", "wear_source", "wl_door", "wl_plume", "wl_soot", "wl_bands", "wl_sill", "wear_leak", "wear_ceiling_y", "wear_ground_y"]:
			check(not body.contains(placed), "%s reads only the plan map, not %s" % [fn.trim_suffix("("), placed])


func test_the_walked_path_is_dull_and_the_oil_a_broken_satin() -> void:
	# #1790 (Sean, 2026-12-10: the dull-where-walked sheen matters more than a darker path): wl_floor gives the floor's
	# roughness whole (past FL1's rough_min 0.9), a satin oil broken by board and atlas off the path, dead matte on it;
	# the sheen it returns falls on the path and under dust. `--wear-floors=m3` draws M3's floor as merged (the before).
	var inc := _text(INC)
	var sh := _text(SHADER)
	var a := inc.find("float wl_floor(")
	var body := inc.substr(a, inc.find("\n}\n", a) - a)
	check(body.contains("out float froug"), "wl_floor gives the floor's roughness")
	check(body.contains("sheen *= 1.0 - 0.85 * max(s, 0.9 * p);"), "the path's sheen dulled over the whole lane")
	check(body.contains("float r_path = mix(0.98, 0.92, hard);"), "the path dead matte")
	check(body.contains("a3.g") and body.contains("(bk - 0.5)"), "the oil's roughness broken by the atlas and by board")
	check(body.contains("return wl_floor_m3("), "the before is M3's floor")
	check(sh.contains("if (floor_rough >= 0.0) {\n\t\tROUGHNESS = floor_rough;"), "scan_wood takes the floor's roughness")
	check(inc.contains("uniform bool wear_floor_b = true;"), "the shader draws the stronger floors when asked")
	check(MaterialLibrary.floors_look() in ["m3", "r1", "r2", "r3"], "the floors' look is one of M3, rounds 1, 2 and 3")
	check(String(WearContext.dials().get("floors", "")) == "m3", "M3's floors stay the game's until Sean picks (#1790)")
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	MaterialLibrary.apply(m, MaterialLibrary.entry("floor_fir_worn"), 0.5, &"floor")
	check(m.get_shader_parameter(&"wear_floor_b") == (MaterialLibrary.floors_look() != "m3"), "the library sets the look")


func test_nothing_finer_than_a_pixel_draws_dashes() -> void:
	# #1790: the critic's dashes on the drawer edges: FN1's pore rows and the arrises' worn bands fade to their mean
	# once they're under a pixel or two, and the hands' wear on furniture is read from the plan map alone.
	var inc := _text(INC)
	var sh := _text(SHADER)
	check(inc.contains("float under = smoothstep(0.45, 1.0, max(fw.y / pitch, fw.x / cl));"), "the pores fade under a pixel")
	check(sh.contains("smoothstep(0.8, 2.5, ew / fwm.y)"), "a long face's arris band fades under two pixels")
	check(sh.contains("smoothstep(0.8, 2.5, 0.006 / fwm.y)"), "an edge face's arris band fades under two pixels")
	check(sh.contains("float hands = wl_furniture_hands(v_world);"), "furniture's hands from the plan map")
	check(sh.contains("reveal = 1.0 - smoothstep(1.5, 5.0, v_thick / max(fw_my, 1e-6));"), "a drawer's thin edge face a shadowed reveal")
	var a := inc.find("float wl_floor(")
	var body := inc.substr(a, inc.find("\n}\n", a) - a)
	check(body.contains("float pc = mix(p, smoothstep(") and body.contains("clamp(pc * "), "the scour's colour on the trodden core only, the dullness on the whole lane")


func test_the_floors_read_the_baked_footfall() -> void:
	# #1760 (PR #1779): the ground floor's footfall map fills the plan's R, and its G is the room edges where it's 0;
	# the traffic floor's material carries that plan, so the M3 layers draw the town's real feet.
	const Lab := preload("res://experiments/building_lab/lab.gd")
	for path in ["res://config/buildings/undertaker.json", "res://config/buildings/saloon_b.json"]:
		Lab.spec_path = path
		var lab: Node3D = Lab.new()
		add_child(lab)
		Lab.spec_path = ""
		await physics_frames(3)
		var b = lab.building
		var c: WearContext = b.get(&"wear_context")
		check(c != null and c.footfall, "%s: its plan is the baked footfall" % path.get_file())
		var feet := Footfall.feet_of(path)
		var floor_mat: ShaderMaterial = null
		for k: String in (b.get(&"_lib_mats") as Dictionary):
			var m: ShaderMaterial = b.get(&"_lib_mats")[k]
			if k.contains("/floor") and float(m.get_shader_parameter(&"traffic")) > 0.0:
				floor_mat = m
				break
		check(floor_mat != null, "%s: a traffic floor" % path.get_file())
		if floor_mat == null or feet == null or c == null:
			lab.queue_free()
			continue
		check(bool(floor_mat.get_shader_parameter(&"has_traffic_map")), "%s: the floor has the plan map" % path.get_file())
		check(floor_mat.get_shader_parameter(&"traffic_map") == c.plan_texture(), "%s: the floor's map is the context's plan" % path.get_file())
		# The plan's R is the footfall, cell for cell; where feet are, no wall dust (G).
		var worst := 0.0
		var walked := 0
		for j in range(0, mini(feet.get_height(), c.plan.get_height()), 3):
			for i in range(0, mini(feet.get_width(), c.plan.get_width()), 3):
				var f := feet.get_pixel(i, j).r
				var p := c.plan.get_pixel(i, j)
				worst = maxf(worst, absf(p.r - f))
				if f > 0.5:
					walked += 1
					check(p.g <= (1.0 - f) + 0.02, "%s: no wall dust where men walk (%d, %d)" % [path.get_file(), i, j])
		check(worst < 0.02, "%s: R is the footfall (worst %.3f)" % [path.get_file(), worst])
		check(walked > 10, "%s: the footfall has walked cells (%d)" % [path.get_file(), walked])
		lab.queue_free()
		await physics_frames(2)


func test_round_three_every_board_its_own_tone_and_no_flake_dashes() -> void:
	# #1818 (`--wear-floors=r3`): each board its own tone (a few darker, a few paler, the odd replaced one), soft along
	# it, its sheen and its share of the path's wear its own; the lane halfway between rounds 1 and 2; the oak's ray
	# flakes at their mean before they're a pixel or two high (the drawers' rails' dashes at 5 m).
	var inc := _text(INC)
	var a := inc.find("float wl_floor(")
	var body := inc.substr(a, inc.find("\n}\n", a) - a)
	check(body.contains("float along, out float froug"), "wl_floor knows where along its board it is")
	check(body.contains("if (wear_floor_r3) {") and body.contains("bt *= 0.7 + 0.6 * soft;"), "each board's tone, soft along it")
	check(body.contains("* bwear, 0.0, 1.0);"), "each board its own share of the path's wear")
	check(body.contains("r_oil += 0.35 * bt") and body.contains("- 1.2 * bt"), "each board its own sheen")
	check(inc.contains("fade = smoothstep(0.25, 0.7, px);"), "the oak's flakes at their mean under a pixel and a half")
	check(inc.contains("smoothstep(0.045, 0.08, width)"), "no flakes on a rail or stile under 6 cm")
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	var e: Dictionary = MaterialLibrary.entry("floor_fir_worn")
	MaterialLibrary.apply(m, e, 0.5, &"floor")
	var fl := MaterialLibrary.floors_look()
	check(bool(m.get_shader_parameter(&"wear_floor_r3")) == (fl == "r3"), "the library sets round 3")
	if fl == "r3":
		check(is_equal_approx(float(m.get_shader_parameter(&"wear_floor_core")), 0.5), "round 3's lane halfway between rounds 1 and 2")
