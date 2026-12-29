class_name RealLook
extends Node
## The real look (docs/briefs/red-dead.md R0, Sean 2026-11-04: realistic, in Red Dead's
## direction): the game drawn as a realistic renderer draws it, behind a switch
## (`Settings.real_look`: the look panel N, `--real` for a run, `--look=config/looks/real.json`,
## the screenshots' `--variants=config/looks/real.json`). The painted look stays the default and
## is untouched: this node changes what's drawn while the switch is on and puts it back when it
## goes off, with no reload, so one run can render both.
##
## On, it:
## - recompiles the world's shaders (SHADERS) with REAL_LOOK defined (src/render/real_look.gdshaderinc):
##   their textures filtered, mipmapped and anisotropic, no texel squares, no light per texel, the
##   members' seams as soft grooves with rounded edges, relief from the textures (until R2's maps),
##   people lit by the engine's own light rather than painted;
## - turns the texel grid's globals off (Settings.tile_globals: squares, ragged, mosaic, seams);
## - anti-aliases the game viewport (FSR2 at native scale: sharper than Godot's TAA, which left the
##   frame soft in R0's renders; 16x anisotropic; `view.*` dials) and draws it to the window filtered
##   when it isn't native;
## - sets the environment's realistic dials (config/looks/real_dials.json: AgX, SSIL, volumetric
##   fog; SDFGI off since #643: its cascades scrolling as you walk were a long frame every metre or
##   so) through LookPreset, every one put back when it goes off;
## - exposure by a camera-attributes multiplier (DayCycle keeps setting the tonemap's own), lower by
##   day than at night (real.exposure, blended by LightLooks);
## - SDFGI, when the look panel turns it on, outdoors only: a ray up from the camera four times a second, its energy eased to
##   `sdfgi_indoor` under a roof (0: indoors the light is RoomLight's, on for good since B4, #1638) and `sdfgi_outdoor` out;
## - StandardMaterial3Ds' and decals' nearest filtering made linear (and back), including what's
##   added while it's on;
## - every building's interior probe (`interior_ambient`) taken again when the room's light changes
##   (RoomReflections.state: lamps lit or out, the sun up or down) and when it comes on: taken once
##   at the build (noon), its reflections put a grey-blue daylight sheen on the floor and bar at
##   night under the real look's specular (R1);
## - the lamps hung over a room (OilLamp meta `lamp_group` "hung") lit as a shaded lamp is (R1):
##   their tin shade casts a shadow and the lamp casts shadows, so the shade darkens the ceiling
##   over it and the light falls in a pool on the floor, the chairs and tables shadowed in it;
##   their energy and reach multiplied by `hung_energy` and `hung_reach` (each frame, after
##   OilLamp's flicker has set it: the flicker read back from the light).

const SHADERS := [
	"res://src/render/texel_grid.gdshader", "res://src/render/texel_grid_blocks.gdshader",
	"res://src/structures/member_holes.gdshader", "res://src/structures/member_holes_blocks.gdshader",
	"res://src/world/ground.gdshader",
	"res://src/bodies/shaders/body_skin.gdshader", "res://src/bodies/shaders/body_skin_double.gdshader",
	"res://src/bodies/shaders/body_inside.gdshader", "res://src/bodies/shaders/body_organ.gdshader",
]
const DIALS_PATH := "res://config/looks/real_dials.json"
const DEFINE := "#define REAL_LOOK"
const ROOF_CHECK := 0.25
const ROOF_REACH := 30.0

## The real look's own dials (look addresses `real.<dial>`): exposure (a multiplier on DayCycle's;
## LightLooks blends it by the sun from real_light.json, x1.05 by day to x1.4 at night, #641),
## relief / groove / specular (the shaders' globals, real_look.gdshaderinc), SDFGI's energy
## outdoors and under a roof. `exposure_indoor` (#1053, Sean's pick A on #1052): inside a building by
## day the eye adapts, so the exposure eases from `exposure` toward it over `indoor_ease` seconds,
## blended by daylight (night unchanged); the street keeps `exposure` (x1.05, Sean 2026-11-08).
## (1.7 -> 2.8, #1639: Sean's daylight workshop reference, rooms bright with the door's sun rolled off by AgX and the glow.)
## `ssao_light_indoor` (#1502): inside a building the ambient occlusion darkens the lamps' and windows'
## light too, not only the fill (the environment's `ssao_light_affect`, real_dials.json's 0 outside): a
## cellar's fill is low, so with the AO on the fill alone its props met the floor with no contact shadow.
static var dials := {
	"exposure": 1.05, "relief": 0.004, "groove": 0.003, "specular": 0.35,
	"sdfgi_outdoor": 1.0, "sdfgi_indoor": 0.0, "hung_energy": 1.0, "hung_reach": 1.0,
	"exposure_indoor": 2.8, "indoor_ease": 1.0, "ssao_light_indoor": 0.4,
}
## The hung lamps' meshes that cast a shadow under the real look (the tin shade over the flame).
const HUNG_CASTERS := [&"Shade", &"ShadeUnder"]
## A hung lamp's shadow only with the camera this near (from the street a room's lamps' shadows were
## most of the frame's draws: OilLamp's own far rule).
const HUNG_SHADOW_REACH := 14.0
## Whether the world's shaders are compiled for the real look now.
static var shaders_real := false
static var _original_code := {}

var _applied := false
## What each address real_dials.json sets read before it set them (put back when it goes off).
var _before := {}
var _view_before := {}
var _attributes: CameraAttributesPractical
var _env_attributes_before: CameraAttributes
var _since_roof := 1.0
var _under_roof := false
## Inside a building (under a roof and in its interior's box), and how far the eye has adapted to it.
var _indoors := false
var _adapted := 0.0
## That, for whoever draws the open air (RealSky's low-sun dust: the street's haze isn't in a room): 0 out of
## doors, 1 once the eye is inside a building, easing as the eye does.
static var indoors := 0.0
var _checked_at := Vector3.INF
var _sdfgi := 1.0
## real_dials.json's values as last applied (the outdoor AO share, `_ease_ssao`).
var _dial_values := {}
var _pending: Array[Node] = []
var _room_state := -1
## The hung lamps made shaded: lamp -> the light energy this last wrote.
var _hung := {}
## What the frame asks after, found once and kept while it's in the tree (#1584, review #1582 item 3:
## a find_child down the whole tree twice a frame, the clock's group twice, the lamps' group once):
## looked for again only when gone (a reload, the valley built in the street's place), at most once
## every `FIND_AGAIN` frames.
var _we: WorldEnvironment
var _clock: DayCycle
var _study_light := "--occidental-light" in OS.get_cmdline_user_args()
var _street_share := 0.0
var _found_at := -1000
const FIND_AGAIN := 30
## The hung lamps are looked for in their group when an OilLamp comes into the tree (its light is
## made in its _ready: looked for the frame after), when the look comes on, and every `LAMPS_AGAIN`
## frames besides; between, the ones held are walked.
var _lamps_dirty := true
var _lamps_at := -1000
const LAMPS_AGAIN := 60


func _ready() -> void:
	add_to_group(&"real_look")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aa="):
			aa = a.substr(5) if a.substr(5) in ["taa", "smaa"] else "fsr2"
		elif a.begins_with("--soft-shadows="):
			soft_shadows = clampi(int(a.substr(15)), 0, 5)
	process_priority = 100  # after DayCycle and the light looks have set this frame's light
	# Our own sky, its light, clouds and the valley's far land (#918), while the real look is on.
	if RealSky.enabled:
		var sky := RealSky.new()
		sky.name = "RealSky"
		add_child(sky)
	# Clear air round the lamps' flames (#2176: the fog's flash by a lamp).
	var air := LampAir.new()
	air.name = "LampAir"
	add_child(air)
	# At once when the switch moves (a preset's later values, view.* say, then go over it).
	Settings.changed.connect(_sync)
	_sync.call_deferred()


## Key 0: FSR2 <-> TAA, live, under the real look (Sean's test on his PC, #721).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_aa") and Settings.real_look:
		set_aa("taa" if aa == "fsr2" else "fsr2")
		var overlay := get_tree().root.find_child("DebugOverlay", true, false)
		if overlay and overlay.has_method("toast"):
			overlay.toast("Anti-aliasing: %s   (0 switches)" % ("TAA" if aa == "taa" else "FSR2"))


## Sets the real look's anti-aliasing now (and for later switches of the look).
func set_aa(mode: String) -> void:
	var reset_spatial := aa == "smaa" and mode != "smaa"
	aa = mode
	var vp := viewport()
	if vp == null or not _applied:
		return
	var vals: Dictionary = AA_TAA if aa == "taa" else {"scaling_3d_mode": VIEW_REAL["scaling_3d_mode"], "use_taa": VIEW_REAL["use_taa"]}
	if reset_spatial:
		vp.msaa_3d = VIEW_REAL.msaa_3d
		vp.screen_space_aa = VIEW_REAL.screen_space_aa
	if aa == "smaa":
		vals = preload("res://src/art/occidental_light.gd").AA_DETAIL
	for k: String in vals:
		vp.set(k, vals[k])


func _exit_tree() -> void:
	OilLamp.eye = 1.0
	indoors = 0.0
	if Settings.changed.is_connected(_sync):
		Settings.changed.disconnect(_sync)


func _sync() -> void:
	if is_inside_tree() and Settings.real_look != _applied:
		_set_applied(Settings.real_look)


func _process(delta: float) -> void:
	_sync()
	if not _applied:
		return
	if not _pending.is_empty():
		var batch := _pending.slice(0, 64)
		_pending = _pending.slice(64)
		for n in batch:
			if is_instance_valid(n):
				_filters(n, true)
	_find()
	_ease_sdfgi(delta)
	_ease_exposure(delta)
	_ease_ssao()
	_retake_probes()
	_hung_lamps()


func _physics_process(delta: float) -> void:
	if not _applied:
		return
	_since_roof += delta
	if _since_roof < ROOF_CHECK:
		return
	_since_roof = 0.0
	var cam := _camera()
	# (the camera's world: the game's 3D is in its SubViewport, not this node's root viewport, #1053)
	var space := World.space(cam) if cam else null
	if cam == null or space == null:
		return
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * ROOF_REACH, Layers.WORLD)
	_under_roof = not space.intersect_ray(q).is_empty()
	_indoors = _under_roof and inside_building(get_tree(), from)
	# A cut (a teleport, a shot's camera): the eye there at once, not easing across the cut.
	if from.distance_to(_checked_at) > 3.0:
		_adapted = 1.0 if _indoors else 0.0
	_checked_at = from


## Whether a point is inside a building: in an interior's box (FalseFrontBuilding's InteriorAmbient
## probe, the walls' inner faces and up to the ridge). A porch roof over the walk isn't one.
static func inside_building(tree: SceneTree, at: Vector3) -> bool:
	for probe: Node in tree.get_nodes_in_group(&"interior_ambient"):
		var p := probe as ReflectionProbe
		if p == null or not p.is_inside_tree():
			continue
		var d := (p.global_transform.affine_inverse() * at).abs() - p.size * 0.5
		if d.x <= 0.0 and d.y <= 0.0 and d.z <= 0.0:
			return true
	return false


## The eye adapting indoors by day (#1053): the exposure eased toward `exposure_indoor` over
## `indoor_ease` seconds inside a building, scaled by daylight, so the night's is as it was.
func _ease_exposure(delta: float) -> void:
	if _attributes == null:
		return
	var ease := maxf(float(dials.indoor_ease), 0.01)
	_adapted = move_toward(_adapted, 1.0 if _indoors else 0.0, delta / ease)
	indoors = _adapted
	var day := _clock.get_daylight() if _clock else 0.0
	var base := float(dials.exposure)
	if _study_light:
		var eye := _camera()
		_street_share = 0.0
		if eye and _clock and _clock.get_parent().is_in_group(&"valley_world"):
			var study = preload("res://src/art/occidental_light.gd")
			_street_share = study.share(eye.global_position, _clock.get_sun_direction().y)
			base *= study.exposure(_street_share)
	var want := lerpf(base, indoor_eye(base, float(dials.exposure_indoor), _clock), _adapted * clampf(day, 0.0, 1.0))
	if not is_equal_approx(_attributes.exposure_multiplier, want):
		_attributes.exposure_multiplier = want
	OilLamp.eye = lamp_eye(base, want, _clock)


## How far the eye opens indoors by day: `exposure_indoor`, less what DayCycle's tonemap is over the day's own
## (#2163: the low sun's exposure, `exposure_low_sun` over `exposure_day`, is the street's golden hour; inside it
## lifted a room the low sun was already pouring into). Never under the street's.
static func indoor_eye(base: float, indoor: float, clock: DayCycle) -> float:
	if clock == null or clock.config == null or clock.world_environment == null or clock.world_environment.environment == null:
		return maxf(base, indoor)
	var over := clock.config.exposure_day / maxf(clock.world_environment.environment.tonemap_exposure, 0.001)
	return maxf(base, indoor * minf(over, 1.0))


## A lamp's drawn light against the eye (#2163, saloon B at golden hour: its 26 lamps lit at five under the day's
## indoor exposure washed the bar room out, median 48%, no darks): what the night's exposure is of this moment's
## (this look's multiplier x DayCycle's tonemap exposure), never over 1. A lamp is then as bright to the eye by
## day as it is by night (in life it is weaker: the eye is less open), and daylight is what the eye opened for.
static func lamp_eye(base: float, now: float, clock: DayCycle) -> float:
	if clock == null or clock.config == null:
		return clampf(base / maxf(now, 0.001), 0.0, 1.0)
	var env := clock.world_environment.environment if clock.world_environment else null
	var tonemap := env.tonemap_exposure if env else clock.config.exposure_night
	return clampf(base * clock.config.exposure_night / maxf(now * tonemap, 0.001), 0.0, 1.0)


## The game's 3D viewport (Main's GameViewport), or null.
func viewport() -> SubViewport:
	var p := get_parent()
	return p.get_node_or_null(^"GameViewport") as SubViewport if p else null


func _camera() -> Camera3D:
	var vp := viewport()
	return vp.get_camera_3d() if vp else get_viewport().get_camera_3d()


func _set_applied(on: bool) -> void:
	_applied = on
	if not on:
		OilLamp.eye = 1.0
		indoors = 0.0
	swap_shaders(on)
	_globals(on)
	_view(on)
	_environment(on)
	RenderingServer.decals_set_filter(RenderingServer.DECAL_FILTER_LINEAR_MIPMAPS_ANISOTROPIC if on
			else int(ProjectSettings.get_setting("rendering/textures/decals/filter", 0)) as RenderingServer.DecalFilter)
	# The lamps' and the windows' shadows soft-edged under the real look (#2176): the project's are hard (the
	# old look's squares), so a window's light threw its door frame's shadow razor-edged across a wall with no
	# source in sight. A light with a size (RoomLight's day windows) spreads its edge by how far it falls. The
	# sun's stay hard: a desert sun's are.
	RenderingServer.positional_soft_shadow_filter_set_quality((soft_shadows if on
			else int(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality", 0))) as RenderingServer.ShadowQuality)
	_filters(get_tree().root, on)
	var tree := get_tree()
	if on and not tree.node_added.is_connected(_added):
		tree.node_added.connect(_added)
	elif not on and tree.node_added.is_connected(_added):
		tree.node_added.disconnect(_added)
		_pending.clear()
	_find_soon()
	_sdfgi = -1.0  # snap to where the camera is, not ease from the last value
	_room_state = -1  # the interior probes taken again in the light they're in now
	if not on:
		_unshade_hung()
	print("[real look] %s" % ("on" if on else "off"))


## The world's shaders recompiled with REAL_LOOK defined (on) or as written (off). Every material
## using them follows: the same Shader resource, new code.
static func swap_shaders(on: bool) -> void:
	if on == shaders_real:
		return
	shaders_real = on
	for path: String in SHADERS:
		if not ResourceLoader.exists(path):
			continue
		var s := load(path) as Shader
		if not _original_code.has(path):
			_original_code[path] = s.code
		var code: String = _original_code[path]
		s.code = _with_define(code) if on else code


static func _with_define(code: String) -> String:
	var at := code.find("shader_type")
	if at < 0:
		return DEFINE + "\n" + code
	var eol := code.find("\n", at)
	return code.substr(0, eol + 1) + DEFINE + "\n" + code.substr(eol + 1)


func _globals(on: bool) -> void:
	Settings.apply_tile_globals()
	RenderingServer.global_shader_parameter_set(&"real_relief", float(dials.relief) if on else 0.0)
	RenderingServer.global_shader_parameter_set(&"real_groove", float(dials.groove))
	RenderingServer.global_shader_parameter_set(&"real_specular", float(dials.specular))


## The viewport's anti-aliasing and filtering (view.* dials), and the window's blow-up filtered.
## FSR2 at scale 1 is its temporal anti-aliasing alone (no upscale); a lower `view.scaling_3d_scale`
## makes it upscale. It takes the place of TAA and MSAA (R0's renders: TAA + MSAA 2x read soft).
const VIEW_REAL := {
	"msaa_3d": Viewport.MSAA_DISABLED, "use_taa": false, "screen_space_aa": Viewport.SCREEN_SPACE_AA_DISABLED,
	"anisotropic_filtering_level": Viewport.ANISOTROPY_16X, "use_debanding": true,
	"scaling_3d_mode": Viewport.SCALING_3D_MODE_FSR2, "scaling_3d_scale": 1.0, "fsr_sharpness": 0.2,
}
## The detail lab adds --aa=smaa (4x MSAA and SMAA). Key 0 returns to FSR2.
## The anti-aliasing under the real look: "fsr2" (the default, VIEW_REAL's) or "taa" (Godot's TAA, no
## upscaler). Sean's test (#721, 2026-11-09): under lavapipe FSR2 at native scale anti-aliased almost
## nothing (a 1 m old board's pixel noise 11.8, TAA 3.1); on his PC, key 0 (`debug_aa`) switches it
## live, `--aa=fsr2|taa` for a run. Sean, 2026-12-21 (#2126): FSR2 stays the default; on the GPU it
## kept the MetaHuman's beard strands and skin 25-60% sharper than TAA (requests/render/mh-aa-compare-2126.txt).
const AA_TAA := {"scaling_3d_mode": Viewport.SCALING_3D_MODE_BILINEAR, "use_taa": true}
static var aa := "fsr2"
## The lamps' and windows' shadow filter under the real look (RenderingServer.ShadowQuality; 0 hard, the old
## look's; `--soft-shadows=N` for a run): low, a few taps, the temporal filter smoothing them (#2176).
static var soft_shadows: int = RenderingServer.SHADOW_QUALITY_SOFT_LOW


func _view(on: bool) -> void:
	var vp := viewport()
	if vp == null:
		return
	if on:
		for k: String in VIEW_REAL:
			if not _view_before.has(k):
				_view_before[k] = vp.get(k)
			vp.set(k, VIEW_REAL[k])
		if aa != "fsr2":
			set_aa(aa)
	else:
		for k: String in _view_before:
			vp.set(k, _view_before[k])
		_view_before.clear()
	var screen := get_parent().get_node_or_null(^"Screen") as TextureRect
	if screen:
		screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if on else CanvasItem.TEXTURE_FILTER_NEAREST


func _environment(on: bool) -> void:
	var tree := get_tree()
	var preset := LookPreset.load_file(DIALS_PATH)
	var values: Dictionary = preset.get("values", {})
	_dial_values = values
	if on:
		for a: String in values:
			if not _before.has(a):
				var v: Variant = LookPreset.get_value(tree, a)
				if v != null:
					_before[a] = v
		LookPreset.apply(tree, preset)
	else:
		for a: String in _before:
			LookPreset.set_value(tree, a, _before[a])
		_before.clear()
	var we := tree.root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we == null:
		return
	if on:
		_env_attributes_before = we.camera_attributes
		_attributes = CameraAttributesPractical.new()
		_attributes.exposure_multiplier = float(dials.exposure)
		we.camera_attributes = _attributes
	elif _attributes != null:
		we.camera_attributes = _env_attributes_before
		_attributes = null


## The environment and the clock, kept (`_we`, `_clock`); looked for only once one's gone or missing.
func _find() -> void:
	var we_ok := _we != null and is_instance_valid(_we) and _we.is_inside_tree()
	var clock_ok := _clock != null and is_instance_valid(_clock) and _clock.is_inside_tree()
	if we_ok and clock_ok:
		return
	if not we_ok:
		_we = null
	if not clock_ok:
		_clock = null
	var f := Engine.get_process_frames()
	if f - _found_at < FIND_AGAIN:
		return
	_found_at = f
	var tree := get_tree()
	if _we == null:
		_we = tree.root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if _clock == null:
		_clock = tree.get_first_node_in_group(&"day_cycle") as DayCycle


## Look for them again at the next frame (the look switched, the scene changed under it).
func _find_soon() -> void:
	_we = null
	_clock = null
	_found_at = -1000
	_lamps_dirty = true


func _env() -> Environment:
	return _we.environment if _we else null


func _ease_sdfgi(delta: float) -> void:
	var env := _env()
	if env == null or not env.sdfgi_enabled:
		return
	var want: float = dials.sdfgi_indoor if _under_roof else dials.sdfgi_outdoor
	_sdfgi = want if _sdfgi < 0.0 else move_toward(_sdfgi, want, delta * 2.0)
	if not is_equal_approx(env.sdfgi_energy, _sdfgi):
		env.sdfgi_energy = _sdfgi


## The AO's share of the direct light: `ssao_light_indoor` inside a building, real_dials.json's own outside,
## following the eye's adapting (`_adapted`, the same ease), by day and by night.
func _ease_ssao() -> void:
	var env := _env()
	if env == null or not env.ssao_enabled:
		return
	var out := float(_dial_values.get("env.ssao_light_affect", 0.0))
	if _study_light:
		out = lerpf(out, 0.2, _street_share)
	var want := lerpf(out, float(dials.ssao_light_indoor), _adapted)
	if not is_equal_approx(env.ssao_light_affect, want):
		env.ssao_light_affect = want


## The interior probes taken again when the room's light changes (and when the look comes on).
func _retake_probes() -> void:
	if _clock == null:
		return
	var s := RoomReflections.state(_clock.get_hour())
	if s == _room_state:
		return
	_room_state = s
	for p in get_tree().get_nodes_in_group(&"interior_ambient"):
		if p is ReflectionProbe:
			_retake(p as ReflectionProbe)


## UPDATE_ONCE takes a probe again when it changes: always for two frames and back, a frame after
## the lamps' own hour_changed has lit them (as RoomReflections.retake).
func _retake(p: ReflectionProbe) -> void:
	await get_tree().process_frame
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	p.update_mode = ReflectionProbe.UPDATE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(p) and p.is_inside_tree():
		p.update_mode = ReflectionProbe.UPDATE_ONCE


## The hung lamps shaded (shadows from their tin shade) and their light multiplied, every frame
## after OilLamp's flicker. New lamps are found in the `oil_lamps` group.
func _hung_lamps() -> void:
	var f := Engine.get_process_frames()
	if _lamps_dirty or f - _lamps_at >= LAMPS_AGAIN:
		_lamps_dirty = false
		_lamps_at = f
		_shade_new_lamps()
	if _hung.is_empty():
		return
	var cam := _camera()
	var gone := false
	for lamp: Variant in _hung:
		if not is_instance_valid(lamp):
			gone = true
			continue
		if (lamp as OilLamp)._light == null or not (lamp as OilLamp).is_inside_tree():
			continue
		_hung_lamp(lamp as OilLamp, cam)
	if gone:
		for lamp: Variant in _hung.keys():
			if not is_instance_valid(lamp):
				_hung.erase(lamp)


## Hung lamps in the group not held yet: their shades made to cast, their light's shadow noted.
func _shade_new_lamps() -> void:
	for n in get_tree().get_nodes_in_group(&"oil_lamps"):
		var lamp := n as OilLamp
		if lamp == null or _hung.has(lamp) or lamp.get_meta(&"lamp_group", &"") != &"hung" or lamp._light == null:
			continue
		_hung[lamp] = -1.0
		lamp._light.set_meta(&"real_shadow_before", lamp._light.shadow_enabled)
		var root := lamp.get_parent()
		for c: StringName in HUNG_CASTERS:
			var mi := root.get_node_or_null(NodePath(String(c))) as MeshInstance3D if root else null
			if mi:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _hung_lamp(lamp: OilLamp, cam: Camera3D) -> void:
	var light := lamp._light
	var near := cam != null and cam.global_position.distance_to(light.global_position) < HUNG_SHADOW_REACH
	if light.shadow_enabled != near:
		light.shadow_enabled = near
	var reach := lamp.light_range * float(dials.hung_reach)
	if light.omni_range != reach:  # (on change only: a range write redraws its shadow, review B4)
		light.omni_range = reach
	# OilLamp sets energy x flicker (not every frame under the render thread): what it set is
	# read back only when it isn't what this wrote last.
	var e := light.light_energy
	if e != float(_hung[lamp]) and lamp.energy > 0.0:
		var w := e * float(dials.hung_energy)
		light.light_energy = w
		_hung[lamp] = w


func _unshade_hung() -> void:
	for lamp: Variant in _hung.keys():
		if not is_instance_valid(lamp):
			continue
		var l := lamp as OilLamp
		var light := l._light
		if light:
			light.shadow_enabled = bool(light.get_meta(&"real_shadow_before", false))
			light.omni_range = l.light_range
			light.light_energy = l.energy
		var root := l.get_parent()
		for c: StringName in HUNG_CASTERS:
			var mi := root.get_node_or_null(NodePath(String(c))) as MeshInstance3D if root else null
			if mi:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hung.clear()


## A look address `real.<dial>`: set and read (LookPreset).
static func set_dial(tree: SceneTree, key: String, v: Variant) -> bool:
	if not dials.has(key):
		return false
	dials[key] = float(v)
	var node := tree.get_first_node_in_group(&"real_look") as RealLook
	if node and node._applied:
		node._globals(true)
		if node._attributes:
			node._ease_exposure(0.0)  # (the indoor eye's, over the day's: #1053)
	return true


static func get_dial(key: String) -> Variant:
	return dials.get(key)


## A look address `view.<prop>`: the game viewport's own properties (msaa_3d, use_taa,
## scaling_3d_mode, scaling_3d_scale, fsr_sharpness...).
static func view(tree: SceneTree) -> Viewport:
	var node := tree.get_first_node_in_group(&"real_look") as RealLook
	var vp: Viewport = node.viewport() if node else null
	if vp == null:
		# No main scene (the street on its own, the tests): the viewport the street draws in.
		var we := tree.root.find_child("WorldEnvironment", true, false)
		vp = we.get_viewport() if we else null
	return vp


## Nearest filtering on every StandardMaterial3D under `root` made its linear, anisotropic
## equivalent (on) or put back (off). The originals are kept on each material.
func _filters(root: Node, on: bool) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is GeometryInstance3D:
			_fix_instance(n as GeometryInstance3D, on)


func _fix_instance(gi: GeometryInstance3D, on: bool) -> void:
	_fix_material(gi.material_override, on)
	if gi is MeshInstance3D:
		var mi := gi as MeshInstance3D
		for i in mi.get_surface_override_material_count():
			_fix_material(mi.get_surface_override_material(i), on)
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				_fix_material(mi.mesh.surface_get_material(i), on)
	elif gi is SpriteBase3D:
		var sp := gi as SpriteBase3D
		var nearest := sp.texture_filter in [BaseMaterial3D.TEXTURE_FILTER_NEAREST, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS,
				BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC]
		if on and nearest and not sp.has_meta(&"real_filter_before"):
			sp.set_meta(&"real_filter_before", sp.texture_filter)
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		elif not on and sp.has_meta(&"real_filter_before"):
			sp.texture_filter = sp.get_meta(&"real_filter_before")
			sp.remove_meta(&"real_filter_before")


static func _fix_material(m: Material, on: bool) -> void:
	var b := m as BaseMaterial3D
	if b == null:
		return
	var f := b.texture_filter
	if on:
		var nearest := f == BaseMaterial3D.TEXTURE_FILTER_NEAREST or f == BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS \
				or f == BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
		if nearest and not b.has_meta(&"real_filter_before"):
			b.set_meta(&"real_filter_before", f)
			b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif b.has_meta(&"real_filter_before"):
		b.texture_filter = b.get_meta(&"real_filter_before")
		b.remove_meta(&"real_filter_before")
	if b.next_pass:
		_fix_material(b.next_pass, on)


func _added(n: Node) -> void:
	if n is OilLamp:
		_lamps_dirty = true  # (its light is made in its _ready: the next frame finds it)
	elif n is WorldEnvironment or n is DayCycle:
		_find_soon()
	if n is GeometryInstance3D:
		_pending.append(n)
