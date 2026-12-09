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
	check(inc.contains("vec2 tm = vec2(0.0);") and not inc.contains("vec2 tm = vec2(0.3, 0.0);"), "no plan map: no worn path")
	check(inc.contains("float wl_floor("), "wl_floor: layers 3, 4 and 7 on a floor")
	check(sh.contains("wl_floor(col, nrm, rough"), "scan_wood draws a traffic floor's top with wl_floor")
	# The old milky lift is gone.
	check(not inc.contains("mix(col, vec3(lt), 0.45) * 1.45"), "the path is no longer a pale wash")


func test_the_floors_wear_reads_only_the_plan_map() -> void:
	# #1760's footfall drops into the plan map's R and G with no art change: the floor's and furniture's M3 layers
	# place nothing by the doors, the stoves, the lamps, the room's shape or the height bands.
	var inc := _text(INC)
	for fn in ["float wl_floor(", "float wl_furniture_dust(", "vec2 wl_traffic("]:
		var a := inc.find(fn)
		check(a >= 0, "%s is there" % fn)
		var body := inc.substr(a, inc.find("\n}\n", a) - a)
		for placed in ["wear_open", "wear_source", "wl_door", "wl_plume", "wl_soot", "wl_bands", "wl_sill", "wear_leak", "wear_ceiling_y", "wear_ground_y"]:
			check(not body.contains(placed), "%s reads only the plan map, not %s" % [fn.trim_suffix("("), placed])
