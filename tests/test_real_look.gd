extends TestCase
## The real look (RealLook, Settings.real_look; docs/briefs/red-dead.md R0): on, the world's shaders
## are recompiled with REAL_LOOK, the texel grid's globals are off and the environment takes the
## realistic dials; off, every one of them is as it was. The real look is the default (#641).

var holder: Node
var real: RealLook
var was_real := false


func before_each() -> void:
	Settings.autosave = false
	was_real = Settings.real_look
	Settings.real_look = false
	# A main scene an earlier test freed with the real look on (the default) left the shared shaders
	# real, as a scene reload in the game does for the next scene's RealLook: start from the painted.
	RealLook.swap_shaders(false)
	holder = Node.new()
	add_child(holder)
	holder.add_child(load("res://scenes/test_street.tscn").instantiate())
	real = RealLook.new()
	holder.add_child(real)
	await process_frames(3)


func after_each() -> void:
	Settings.set_real_look(false)
	await process_frames(2)
	LookPreset.defaults.clear()
	holder.queue_free()
	await process_frames(2)
	# Put back only once this test's RealLook is gone: with the real look the default, it would
	# turn the shaders on again as it went.
	Settings.real_look = was_real
	Settings.apply_tile_globals()


func test_the_real_look_is_the_default() -> void:
	var fresh: Object = load("res://src/autoload/settings.gd").new()
	check(fresh.real_look, "a first run starts in the real look")
	check(fresh.LOOK_VERSION >= 7, "a settings file from before the default moved is moved to it once")
	fresh.free()


func test_off_the_shaders_are_the_painted_looks() -> void:
	check(not RealLook.shaders_real, "the world's shaders are the painted look's while it's off")
	var code: String = (load("res://src/render/texel_grid.gdshader") as Shader).code
	check(not code.contains(RealLook.DEFINE), "the texel grid's code as written")


func test_on_recompiles_the_shaders_and_off_puts_them_back() -> void:
	var before := {}
	for p: String in RealLook.SHADERS:
		before[p] = (load(p) as Shader).code
	Settings.set_real_look(true)
	await process_frames(2)
	for p: String in RealLook.SHADERS:
		var code: String = (load(p) as Shader).code
		var at := code.find(RealLook.DEFINE)
		check(at > code.find("shader_type"), "%s: REAL_LOOK defined after its shader_type" % p)
	var g := Settings.tile_globals()
	check(g[&"min_square_px"] == 0.0 and g[&"tile_light"] == 0.0 and g[&"seam_px"] == 0.0,
			"no squares, no light per texel, no painted seams: %s" % [g])
	check(not Settings.mosaic_active() and not Settings.probe_active(), "no screen mosaic")
	Settings.set_real_look(false)
	await process_frames(2)
	for p: String in RealLook.SHADERS:
		check((load(p) as Shader).code == before[p], "%s back as written" % p)


func test_the_environment_takes_the_dials_and_gets_them_back() -> void:
	var env := LookPreset.environment(get_tree())
	var tone := env.tonemap_mode
	var ssil := env.ssil_enabled
	Settings.set_real_look(true)
	await process_frames(2)
	check(env.tonemap_mode == Environment.TONE_MAPPER_AGX, "AgX under the real look")
	check(env.ssil_enabled, "SSIL on")
	check(not env.sdfgi_enabled, "SDFGI off (#643: its cascades scrolling as you walk hitch the frame)")
	var we := get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	check(we.camera_attributes is CameraAttributesPractical, "an exposure multiplier")
	Settings.set_real_look(false)
	await process_frames(2)
	check(env.tonemap_mode == tone and env.ssil_enabled == ssil, "the painted look's tonemap and SSIL back")
	check(we.camera_attributes == null or not (we.camera_attributes is CameraAttributesPractical), "no multiplier")


func test_nearest_materials_are_filtered_and_put_back() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mi.material_override = m
	holder.add_child(mi)
	Settings.set_real_look(true)
	await process_frames(2)
	check(m.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "drawn smooth")
	check(PixelArt.texture_filter() == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,
			"what's made while it's on is smooth too")
	var late := MeshInstance3D.new()
	late.mesh = BoxMesh.new()
	var m2 := StandardMaterial3D.new()
	m2.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	late.material_override = m2
	holder.add_child(late)
	await process_frames(2)
	check(m2.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC, "and what's added after")
	Settings.set_real_look(false)
	await process_frames(2)
	check(m.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS, "back to nearest")
	check(m2.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "both")


func test_its_dials_are_look_addresses() -> void:
	check(LookPreset.get_value(get_tree(), "real.exposure") != null, "real.exposure")
	check(LookPreset.get_value(get_tree(), "view.msaa_3d") != null, "view.msaa_3d")
	check(LookPreset.set_value(get_tree(), "real.relief", 0.008), "real.relief settable")
	check(is_equal_approx(float(RealLook.dials.relief), 0.008), "and set")
	RealLook.dials.relief = 0.004


## R1: a lamp hung over a room (meta lamp_group "hung") is shaded under the real look: its tin
## shade casts a shadow and the lamp casts shadows (with the camera near), its light multiplied by
## real.hung_energy after OilLamp's flicker; off, all as it was.
func test_hung_lamps_are_shaded_and_put_back() -> void:
	var root := Node3D.new()
	holder.add_child(root)
	var lamp := OilLamp.new()
	lamp.set_meta(&"lamp_group", &"hung")
	lamp.casts_shadows = false
	lamp.lit_from_hour = 0
	lamp.lit_until_hour = 24
	root.add_child(lamp)
	var shade := MeshInstance3D.new()
	shade.name = "Shade"
	shade.mesh = BoxMesh.new()
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shade)
	var cam := Camera3D.new()
	holder.add_child(cam)
	cam.current = true
	await process_frames(2)
	var light: OmniLight3D = lamp._light
	check(not light.shadow_enabled, "no shadow in the painted look")
	var was := float(RealLook.dials.hung_energy)
	RealLook.dials.hung_energy = 2.0
	Settings.set_real_look(true)
	# (a lamp draws its flicker every FLICKER_FRAMES frames: one more than that, so it has drawn once with the
	# eye the look set. At three, with a clock by day in the tree, one run in three read the light it drew
	# before the look went on against the eye after: 2.80, #2246's red.)
	await process_frames(OilLamp.FLICKER_FRAMES + 1)
	check(light.shadow_enabled, "the lamp casts shadows, the camera near")
	check(shade.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "and its shade casts one")
	# (over the eye's share of a lamp's drawn light, #2163: under 1 by day)
	var ratio := light.light_energy / maxf(lamp.energy * OilLamp.eye, 0.0001)
	check(ratio > 1.8 and ratio < 2.2, "its light x hung_energy over the flicker (%.2f)" % ratio)
	await process_frames(3)
	ratio = light.light_energy / maxf(lamp.energy * OilLamp.eye, 0.0001)
	check(ratio < 2.2, "not compounding frame on frame (%.2f)" % ratio)
	Settings.set_real_look(false)
	await process_frames(2)
	RealLook.dials.hung_energy = was
	check(not light.shadow_enabled, "no shadow again")
	check(shade.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the shade casts none")
	check(light.light_energy < lamp.energy * 1.2, "its own energy back")


## Sean's anti-aliasing test (#721): key 0 / --aa= switches the real look's FSR2 and TAA live, and the
## look's default stays FSR2.
func test_the_anti_aliasing_switches_between_fsr2_and_taa() -> void:
	var vp := SubViewport.new()
	vp.name = "GameViewport"
	holder.add_child(vp)
	RealLook.aa = "fsr2"
	Settings.set_real_look(true)
	await process_frames(2)
	check(vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and not vp.use_taa, "FSR2 by default")
	real.set_aa("taa")
	check(vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and vp.use_taa, "TAA, no upscaler")
	real.set_aa("fsr2")
	check(vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and not vp.use_taa, "FSR2 again")
	real.set_aa("taa")
	Settings.set_real_look(false)
	await process_frames(2)
	check(not vp.use_taa, "the painted look's own settings back")
	RealLook.aa = "fsr2"
	check(InputMap.has_action(&"debug_aa"), "key 0 is bound")


func test_a_lamp_lit_by_day_is_no_brighter_for_the_eye_having_opened() -> void:
	# (#2163) Saloon B at golden hour: its lamps lit at five under the day's indoor exposure washed the room out.
	var clock := DayCycle.new()
	clock.config = DayCycleConfig.new()
	var night := clock.config.exposure_night
	check(is_equal_approx(RealLook.lamp_eye(1.05, 1.05, null), 1.0), "with no clock and the eye as it was, a lamp's light is its own")
	check(is_equal_approx(RealLook.lamp_eye(1.05, 2.8, null), 1.05 / 2.8), "the eye opened indoors, its light is divided back")
	# With the day's clock: the night's exposure over this moment's (no environment: the night's tonemap stands in).
	check(is_equal_approx(RealLook.lamp_eye(1.05, 1.05, clock), 1.0), "at night's exposure it's 1")
	check(RealLook.lamp_eye(1.05, 2.8, clock) < 0.4, "by day indoors it's well under a half")
	check(RealLook.lamp_eye(2.0, 1.0, clock) <= 1.0, "never over 1")
	check(night > 0.0, "the night's exposure is set")
	clock.free()


func test_the_streets_low_sun_exposure_stays_in_the_street() -> void:
	# (#2163) Inside by day the eye opens to `exposure_indoor`; the low sun's tonemap exposure is the street's.
	check(is_equal_approx(RealLook.indoor_eye(1.05, 2.8, null), 2.8), "with no clock, the dial")
	check(is_equal_approx(RealLook.indoor_eye(3.0, 2.8, null), 3.0), "never under the street's")
	var clock := DayCycle.new()
	clock.config = DayCycleConfig.new()
	clock.config.exposure_day = 0.9
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	clock.world_environment = we
	we.environment.tonemap_exposure = 0.9
	check(is_equal_approx(RealLook.indoor_eye(1.05, 2.8, clock), 2.8), "at the day's exposure, the dial")
	we.environment.tonemap_exposure = 1.2
	check(is_equal_approx(RealLook.indoor_eye(1.05, 2.8, clock), 2.1), "the low sun's a third over the day's: the eye opens three quarters as far")
	we.environment.tonemap_exposure = 0.74
	check(is_equal_approx(RealLook.indoor_eye(1.05, 2.8, clock), 2.8), "and never further than the dial")
	we.free()
	clock.free()



func test_detail_filters_reset_on_switch_and_restore_the_viewport() -> void:
	var vp := SubViewport.new()
	vp.name = "GameViewport"
	vp.msaa_3d = Viewport.MSAA_2X
	holder.add_child(vp)
	var original := RealLook.aa
	real.set_aa("smaa")
	Settings.set_real_look(true)
	await process_frames(2)
	check_eq(vp.msaa_3d, Viewport.MSAA_4X, "four coverage samples")
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_SMAA, "filter thin wires")
	check(vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and not vp.use_taa,
			"no temporal history for the detail pass")
	real.set_aa("fsr2")
	check_eq(vp.msaa_3d, Viewport.MSAA_DISABLED, "FSR2 takes over from MSAA")
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED, "no second filter on FSR2")
	real.set_aa("smaa")
	Settings.set_real_look(false)
	await process_frames(2)
	check_eq(vp.msaa_3d, Viewport.MSAA_2X, "previous coverage restored")
	check_eq(vp.screen_space_aa, Viewport.SCREEN_SPACE_AA_DISABLED, "previous filter restored")
	RealLook.aa = original
