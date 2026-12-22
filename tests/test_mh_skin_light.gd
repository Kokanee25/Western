extends TestCase
## A MetaHuman's skin's own light (#2127; body_skin.gdshaderinc's light() under MH_SKIN_LIGHT): its
## pre-integrated diffuse table (tools/characters/skin_lut.py), the dials HumanBody hands the shader,
## the judge's before (Godot's own light) and the wrinkles' weights from his face's shapes. (The
## MetaHuman himself is private, never in this repo: these test the pieces without him.)

const LUT := "res://src/bodies/shaders/skin_preintegrated.png"


func _lut() -> Image:
	var img := (load(LUT) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	return img


func test_the_table_is_the_cosine_on_flat_skin_and_red_round_a_tight_curve() -> void:
	var img := _lut()
	check_eq(img.get_size(), Vector2i(128, 64), "N.L across, curvature down")
	# Stored as sqrt(D): flat skin (the top row) is the plain clamped cosine.
	for x in [0, 32, 64, 96, 127]:
		var ndl := float(x) / 127.0 * 2.0 - 1.0
		check_near(img.get_pixel(x, 0).r, sqrt(maxf(ndl, 0.0)), 0.02, "flat skin at N.L %.2f is the cosine" % ndl)
	# The tightest curve (an ear's rim): just past the terminator red leads, then green, then blue.
	var c := img.get_pixel(60, 63)
	check(c.r > c.g and c.g > c.b and c.r > 0.15, "red light past the terminator round a tight curve: %s" % c)
	check(img.get_pixel(60, 0).r < 0.01, "none past it on flat skin")


func test_every_skin_dial_is_a_uniform_of_both_skin_shaders() -> void:
	for path in ["res://src/bodies/shaders/body_skin_mh.gdshader", "res://src/bodies/shaders/body_skin_mh_double.gdshader"]:
		var names := []
		for u: Dictionary in (load(path) as Shader).get_shader_uniform_list():
			names.append(StringName(u.name))
		if names.is_empty():
			# The headless renderer may not parse shaders: read the include's own declarations.
			names = _declared("res://src/bodies/shaders/body_skin.gdshaderinc")
		for k: StringName in HumanBody.MH_SKIN_DIALS:
			check(names.has(k), "%s has %s" % [path.get_file(), k])
			check(HumanBody.mh_skin.has(k), "HumanBody.mh_skin has %s" % k)
		for k in [&"skin_lut", &"has_lut", &"cavity_tex", &"wrinkle_a", &"wrinkle_b"]:
			check(names.has(k), "%s has %s" % [path.get_file(), k])


func test_the_skin_has_its_own_light_and_the_before_has_godots() -> void:
	var own := FileAccess.get_file_as_string("res://src/bodies/shaders/body_skin_mh.gdshader")
	var engine := FileAccess.get_file_as_string("res://src/bodies/shaders/body_skin_mh_engine.gdshader")
	check("#define MH_SKIN_LIGHT" in own, "the game's MetaHuman skin lights itself")
	check(not "MH_SKIN_LIGHT" in engine, "the judge's before is Godot's own light")
	var inc := FileAccess.get_file_as_string("res://src/bodies/shaders/body_skin.gdshaderinc")
	check("#ifdef MH_SKIN_LIGHT\n// A MetaHuman's skin's own light" in inc, "light() is under MH_SKIN_LIGHT alone")
	check(float(HumanBody.mh_skin[&"light"]) > 0.0, "on by default")


func test_wrinkles_follow_the_face_shapes_by_region() -> void:
	var body := HumanBody.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://src/bodies/shaders/body_skin_mh.gdshader")
	check(not body.has_wrinkles(), "no wrinkle maps, nothing to drive")
	body.set_wrinkles({&"brows_up": 1.0})  # nothing to set: no error
	body._mh_wrinkled.append(m)
	body.set_wrinkles({&"brows_up": 0.5, &"scowl": 0.8, &"brows_down": 0.3, &"smile_l": 0.4})
	check_eq(m.get_shader_parameter(&"wrinkle_a"), Vector4(0.5, 0.8, 0.0, 0.8), "forehead, brows (the larger), eyes, nose")
	check_eq(m.get_shader_parameter(&"wrinkle_b"), Vector4(0.4, 0.0, 0.0, 0.0), "the smile lines")
	body.set_wrinkles({})
	check_eq(m.get_shader_parameter(&"wrinkle_a"), Vector4.ZERO, "eased back flat with the face")
	body.free()


func test_the_extra_maps_are_named_as_the_shader_reads_them() -> void:
	for k: String in PeopleBodies.MH_EXTRA_MAPS:
		# HumanBody._mh_material: cavity -> cavity_tex, wrinkle_a -> wrinkle_tex_a, masks by their own names.
		var param := "cavity_tex" if k == "cavity" else (k if "mask" in k else k.replace("wrinkle_", "wrinkle_tex_"))
		check(_declared("res://src/bodies/shaders/body_skin.gdshaderinc").has(StringName(param)), "the shader reads %s as %s" % [k, param])


func _declared(path: String) -> Array:
	var out := []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var l := line.strip_edges()
		if l.begins_with("uniform "):
			var head := l.split(":")[0].split("=")[0].strip_edges().trim_suffix(";")
			out.append(StringName(head.get_slice(" ", head.get_slice_count(" ") - 1)))
	return out
