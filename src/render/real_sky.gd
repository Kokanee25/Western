class_name RealSky
extends Node
## The real look's sky and the light it gives (#918; docs/LAYOUT.md "src/render" "The real sky").
## RealLook's child. While the real look is on, it:
## - puts our own physically based sky (src/render/real_sky.gdshader, SkyModel's numbers) in place
##   of the painted one on the world's Sky, and puts the painted one back when it goes off;
## - lights the world from that sky after DayCycle has set its own light (process_priority 101,
##   after DayCycle's tick and RealLook's): the sun's colour and energy are what the air leaves of
##   it at the town's altitude (low, it goes gold then red then out, the Earth's shadow), the
##   ambient is the sky's own radiance (the engine reads it from the sky; overcast greys it), the
##   fog takes the horizon's colour, the moon shines by its phase (day 1 full: every shot made so
##   far keeps its moon) from where that phase puts it, and the stars turn round the pole;
## - draws the clouds (src/render/cloud_layer.gdshader): one sheet drifting on the wind, lit by
##   the sun at its own height, `coverage` 0 clear .. 1 overcast (set_coverage, for weather), which
##   also dims the sun and greys the sky's light below;
## - in the valley, the far land (FarLand: the bake past the far plane and the ranges beyond it),
##   with the fog thinned so it shows (`light.fog_far`).
## Dials: config/looks/real_sky.json; the sky shader's uniforms are LookPreset's `sky.<uniform>`
## while it is on (`sky.coverage` the clouds' coverage).

const CONFIG := "res://config/looks/real_sky.json"
const SKY_SHADER := "res://src/render/real_sky.gdshader"
const CLOUD_SHADER := "res://src/render/cloud_layer.gdshader"
## Big enough that the dome and far land are never culled (they draw at the far plane themselves).
const HUGE := AABB(Vector3(-100000, -20000, -100000), Vector3(200000, 60000, 200000))
## The sky is sent a value only when it has moved this much (each send re-lights its radiance, as
## DayCycleConfig.sky_update_degrees says).
const SEND_DEGREES := 0.3
const SEND_AMOUNT := 0.003
## A light's height (its direction's y) before the air's share of it is read again: 0.01 degrees, two or three
## frames of the clock at x1.
const AIR_STEP := 0.00017
## The hours the stars turn before their frame is worked out again (0.075 degrees: a quarter of SEND_DEGREES).
const STAR_STEP_H := 0.005
## The twilight (twilight_sun): the sky's sun sinks slowly till the true one is this far under the horizon (the end
## of nautical twilight), and is the true sun again from this far (the end of astronomical twilight). Radians.
const TWILIGHT_HOLDS := 0.2094
const TWILIGHT_ENDS := 0.3142
## The eye is fully open for the dusk (twilight_eye's `dusk`) from the sun this far under the horizon (its
## direction's height: 4 degrees).
const TWILIGHT_EYE_DUSK := 0.07
## The blue hour's colour (twilight_tint; the shader's `twilight_colour`), of luminance 1: bluer than it is to be
## seen, since the grade lays its gold on the brightest thing in the frame, which at dusk is the sky (through grade
## A this draws a soft grey-blue, never vivid; the model's own rose drew maroon).
const TWILIGHT_COLOUR := Vector3(0.88, 1.0, 1.4)
## The sun's height (its direction's y: 8 degrees up) from which the light starts to be the twilight's: the
## ground's fill and the tint away from the sun come in from here, whole by the time the sun is on the horizon
## (#2163: from 4 degrees up the street brightened as the sun went behind the hills, the road being near black
## in its last light).
const TWILIGHT_FROM := 0.14
## The transparent pass's order at the back (sorting depth from the camera, larger first): LightFinish's
## full-screen quad (1000: it lays the screen as it was before the pass over the frame), the clouds,
## the far land; everything else nearer than the far plane comes after.
const SORT_CLOUDS := 950.0
const SORT_FAR_LAND := 900.0
## `-- --painted-sky`: the real look under the painted sky, as before #918.
static var enabled := not "--painted-sky" in OS.get_cmdline_user_args()

var model := SkyModel.new()
var cfg := {}
## The clouds' coverage now (0 clear .. 1 overcast) and where it's going.
var coverage := 0.3
var _coverage_to := 0.3
var _coverage_rate := 0.0
var _coverage_written := -1.0
var _applied := false
var _dc: DayCycle
var _env: Environment
var _sky: Sky
var _painted: Material
var _mat: ShaderMaterial
var _clouds: MeshInstance3D
var _cloud_mat: ShaderMaterial
var _far: FarLand
var _wind := Vector2.ZERO
var _sent := {}
var _cloud_sent := {}
var _star_key := Vector3.INF
## what -> [the light's height, metres up, its transmittance]
var _air_kept := {}
var _env_before := {}
var _shadow_before := 1.0
var _fog_key := Vector4(9, 9, 9, 9)
var _fog := Color(0.6, 0.65, 0.72)
var _fog_energy := 1.0
var _zenith := Vector3(0.2, 0.3, 0.5)
var _horizon_rad := Vector3(0.6, 0.65, 0.7)
## The weather's hand on the sky (`try weather`, #1825: WeatherSky sets them; all nothing with it off): the storm's
## head building (0..1) and where (metres from town, x and z), how thick the cloud overhead is past overcast, the dust in
## the air and its colour.
var cell := 0.0
var cell_off := Vector2.ZERO
var gloom := 0.0
var murk := 0.0
var murk_colour := Color(0.66, 0.47, 0.29)
## The sky's light under a storm at night: the moon's and the storm's own far flicker spread through it, cool and grey-green.
const NIGHT_STORM := Vector3(0.080, 0.118, 0.126)
var _flash_was := 0.0
var _day := 1.0
## How far the eye is open for the day's light now (twilight_eye): on the sun's and the sky's light, not the lamps'.
var _eye := 1.0


## Lightning in or under the cloud: where (metres from town), how bright (the sun's energy), its colour.
func flash(at: Vector2, power: float, colour: Color) -> void:
	if _cloud_mat == null or (power <= 0.0 and _flash_was <= 0.0):
		return
	_flash_was = power
	_cloud_mat.set_shader_parameter(&"flash", Vector3(colour.r, colour.g, colour.b) * power)
	_cloud_mat.set_shader_parameter(&"flash_at", at)


## The light the dust in the air hands on: the sky's, as it is now.
func murk_light() -> Vector3:
	var was := murk
	murk = 1.0  # (brown from the first of it, however thin)
	var g := _overcast_grey(1.0)
	murk = was
	return g


## The sky its own again.
func weather_off() -> void:
	flash(Vector2.ZERO, 0.0, Color.WHITE)
	cell = 0.0
	gloom = 0.0
	murk = 0.0
	set_coverage(_dial("clouds", "coverage", 0.3))


func _ready() -> void:
	add_to_group(&"real_sky")
	process_priority = 101
	cfg = load_config()
	_apply_model_dials()
	coverage = float(_section("clouds").get("coverage", 0.3))
	_coverage_to = coverage


static func load_config() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	return d if d is Dictionary else {}


func _section(name: String) -> Dictionary:
	var s: Variant = cfg.get(name, {})
	return s if s is Dictionary else {}


func _dial(section: String, key: String, default: float) -> float:
	return float(_section(section).get(key, default))


func _apply_model_dials() -> void:
	var s := _section("sky")
	model.turbidity = float(s.get("turbidity", model.turbidity))
	model.mie_g = float(s.get("mie_g", model.mie_g))
	model.altitude = float(s.get("altitude", model.altitude))
	model.multi = float(s.get("multi", model.multi))
	model.gain = float(s.get("gain", model.gain))


## Coverage to `to` over `seconds` of real time (0: at once). A weather system's handle.
func set_coverage(to: float, seconds := 0.0) -> void:
	_coverage_to = clampf(to, 0.0, 1.0)
	if seconds <= 0.0:
		coverage = _coverage_to
		_coverage_rate = 0.0
		if _mat:
			_mat.set_shader_parameter(&"coverage", coverage)
			_coverage_written = coverage
	else:
		_coverage_rate = absf(_coverage_to - coverage) / seconds


func is_applied() -> bool:
	return _applied


func _process(delta: float) -> void:
	var t := Prof.start()
	_step(delta)
	Prof.stop(&"real_sky", t)


func _step(delta: float) -> void:
	var dc := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var env: Environment = dc.world_environment.environment if dc and dc.world_environment else null
	var want := Settings.real_look and dc != null and env != null and env.sky != null
	if _applied and (not want or dc != _dc or env != _env or not is_instance_valid(_dc)):
		_detach()
	if want and not _applied:
		_attach(dc, env)
	if _applied:
		update(delta)


func _attach(dc: DayCycle, env: Environment) -> void:
	_dc = dc
	_env = env
	_sky = env.sky
	_painted = _sky.sky_material
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load(SKY_SHADER)
	_mat.set_shader_parameter(&"transmittance_lut", model.lut_texture())
	var s := _section("sky")
	for k: String in ["turbidity", "mie_g", "altitude", "multi", "gain", "sun_radius", "sun_bright", "moon_radius", "twilight_blue"]:
		if s.has(k):
			_mat.set_shader_parameter(StringName(k), float(s[k]))
	if s.has("night_glow"):
		var g: Array = s.night_glow
		_mat.set_shader_parameter(&"night_glow", Vector3(g[0], g[1], g[2]))
	_mat.set_shader_parameter(&"milky_way", float(s.get("milky_way", 1.0)))
	_mat.set_shader_parameter(&"coverage", coverage)
	_coverage_written = coverage
	_sky.sky_material = _mat
	_sent.clear()
	_air_kept.clear()
	_fog_key = Vector4(9, 9, 9, 9)
	for k: String in ["fog_aerial_perspective", "fog_light_energy", "fog_sun_scatter"]:
		_env_before[k] = env.get(k)
	_shadow_before = dc.sun.shadow_opacity if dc.sun else 1.0
	_make_clouds(dc.get_parent())
	var valley := get_tree().get_first_node_in_group(&"valley_world") as Node3D
	if valley and FarLand.enabled:
		_far = FarLand.new()
		valley.add_child(_far)
	_applied = true
	update(0.0)
	print("[real sky] on")


func _detach() -> void:
	_applied = false
	if is_instance_valid(_sky) and _sky.sky_material == _mat:
		_sky.sky_material = _painted
	if is_instance_valid(_dc):
		# DayCycle sends its sky only what's changed: have it send the painted sky everything again.
		_dc.set(&"_sky_sent", {})
		_dc.apply_visuals()
	if _env:
		for k: String in _env_before:
			_env.set(k, _env_before[k])
	_env_before.clear()
	if is_instance_valid(_dc) and _dc.sun:
		_dc.sun.shadow_opacity = _shadow_before
	if is_instance_valid(_clouds):
		_clouds.queue_free()
	if is_instance_valid(_far):
		_far.queue_free()
	_clouds = null
	_far = null
	_dc = null
	_env = null
	_sky = null
	print("[real sky] off")


func _make_clouds(parent: Node) -> void:
	if parent == null:
		return
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 5
	noise.frequency = 0.008
	noise.seed = 918
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	tex.normalize = true
	_cloud_mat = ShaderMaterial.new()
	_cloud_sent.clear()
	_cloud_mat.shader = load(CLOUD_SHADER)
	_cloud_mat.set_shader_parameter(&"shape_noise", tex)
	_cloud_mat.set_shader_parameter(&"height", _dial("clouds", "height", 2600.0))
	_cloud_mat.set_shader_parameter(&"thickness", _dial("clouds", "thickness", 4.0))
	_cloud_mat.set_shader_parameter(&"scale", _dial("clouds", "scale", 14000.0))
	_cloud_mat.set_shader_parameter(&"detail_scale", _dial("clouds", "detail_scale", 3500.0))
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 2.0
	dome.radial_segments = 32
	dome.rings = 16
	_clouds = MeshInstance3D.new()
	_clouds.name = "RealClouds"
	_clouds.mesh = dome
	_clouds.material_override = _cloud_mat
	_clouds.custom_aabb = HUGE
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# Drawn after LightFinish's quad (SORT_CLOUDS): sorted by their far-off box they came before it
	# and it wiped them out.
	_clouds.sorting_use_aabb_center = false
	_clouds.sorting_offset = -SORT_CLOUDS
	parent.add_child(_clouds)


## This frame's light from the sky (after DayCycle's tick).
func update(delta: float) -> void:
	if _coverage_rate > 0.0:
		coverage = move_toward(coverage, _coverage_to, _coverage_rate * delta)
		if is_equal_approx(coverage, _coverage_to):
			_coverage_rate = 0.0
		_mat.set_shader_parameter(&"coverage", coverage)
		_coverage_written = coverage
	else:
		var c: Variant = _mat.get_shader_parameter(&"coverage")  # a look's `sky.coverage`
		if c != null and not is_equal_approx(float(c), _coverage_written):
			coverage = clampf(float(c), 0.0, 1.0)
			_coverage_to = coverage
	_coverage_written = coverage
	# (Each section looked up once a frame, not each dial: LookPreset sets them under us.)
	var lights := _section("light")
	var skies := _section("sky")
	var dc := _dc
	var hour := dc.time_of_day
	var sun_dir := dc.get_sun_direction()
	# The sky's own sun (the twilight, below): the true one while it is up.
	var sky_dir := twilight_sun(sun_dir, float(skies.get("twilight_stretch", 1.0)))
	_eye = twilight_eye(sun_dir.y, float(skies.get("twilight_eye", 1.0)), float(skies.get("twilight_eye_from", 0.12)),
			float(skies.get("twilight_eye_dusk", -1.0)))
	# The real moon by the date (#1832), else the look's: full on `full_day`, its hour trailing by phase.
	var phase := dc.moon_phase(hour) if dc.calendar_sky else SkyModel.moon_phase(dc.day, hour, _dial("moon", "full_day", 1.0))
	var moon_dir := dc.moon_direction(hour) if dc.calendar_sky else dc.get_moon_direction(hour - SkyModel.moon_hour_lag(phase))
	var over := maxf(smoothstep(0.45, 1.0, coverage), murk)  # (dust shuts the sky as cloud does)
	var t_zen := SkyModel.luminance(_air(&"zenith", Vector3.UP))
	var t_sun := _air(&"sun", sun_dir)
	var t_moon := _air(&"moon", moon_dir)
	var bright := SkyModel.moon_brightness(phase)
	var daylight := dc.get_daylight()
	_day = daylight
	# (A storm's cloud takes most of what overcast leaves of the sun, and all of the moon's beam: that comes back spread
	# through the whole cloud, NIGHT_STORM, so the dark has shapes in it and no moon's shadows.)
	var thick := lerpf(1.0, 0.3, gloom) * lerpf(1.0, 0.45, murk)
	# The sun: what the air leaves of it.
	if dc.sun:
		var e := float(lights.get("sun_energy", 1.6)) * SkyModel.luminance(t_sun) / t_zen \
				* smoothstep(-0.012, 0.02, sun_dir.y) * lerpf(1.0, float(lights.get("overcast_sun", 0.12)), over) * thick * _eye
		dc.sun.light_color = _colour(t_sun) if murk <= 0.0 else _colour(t_sun).lerp(murk_colour, murk * 0.7)
		dc.sun.light_energy = e
		dc.sun.visible = e > 0.001
		# Under cloud the sun's light is spread: its shadows fade.
		dc.sun.shadow_opacity = lerpf(1.0, 0.2, over)
	if dc.moon:
		DayCycle._aim(dc.moon, moon_dir)
		var me := float(lights.get("moon_energy", 0.45)) * bright * SkyModel.luminance(t_moon) / t_zen \
				* smoothstep(-0.01, 0.06, moon_dir.y) * (1.0 - daylight) * lerpf(1.0, 0.2, over) * (1.0 - gloom) * lerpf(1.0, 0.45, murk)
		dc.moon.light_energy = me
		dc.moon.visible = me > 0.001
	# The sky.
	var moon_sky := float(skies.get("moon_sky", 0.0045)) * bright
	_send(&"sky_sun", sky_dir, true)
	_send(&"sun_light", _eye)
	_send(&"sky_moon", moon_dir, true)
	_send(&"moon_lit_dir", SkyModel.moon_lit_from(moon_dir, sun_dir, phase), true)
	_send(&"moon_light", moon_sky)
	# The moon's disk: bright against the night, pale against the day's sky.
	_send(&"moon_bright", float(skies.get("moon_bright", 2.5)) * lerpf(1.0, float(skies.get("moon_day", 0.06)), daylight))
	_send(&"sun_tint", t_sun)
	# (the eye's moon is near white even low: the air's red softened)
	_send(&"moon_tint", Vector3(sqrt(t_moon.x), sqrt(t_moon.y), sqrt(t_moon.z)))
	# The stars: the brightest first as their light comes out (stars_out); with `stars_few` 1 all together, as before.
	var out := star_fade(sun_dir.y, float(skies.get("stars_first", -0.03)), float(skies.get("stars_all", -0.2)))
	var few := float(skies.get("stars_few", 1.0))
	var stars := float(skies.get("stars", 1.6)) * (out if few <= 1.0 else minf(out * 4.0, 1.0)) \
			* lerpf(1.0, 0.5, bright * smoothstep(0.0, 0.2, moon_dir.y))
	_send(&"star_light", stars)
	_send(&"star_out", stars_out(out, few) if few > 1.0 else 1.0)
	if stars > 0.0:
		var turn_key := Vector3(snappedf(hour, STAR_STEP_H), dc.day, dc.config.sun_tilt_degrees)
		if turn_key != _star_key or not _sent.has(&"star_frame"):
			_star_key = turn_key
			var pole := SkyModel.pole(dc.get_sun_direction(12.0), dc.config.sun_tilt_degrees)
			var frame := _equatorial(pole)
			var turned := Basis(pole, -(hour / 24.0 + dc.day / 365.2422) * TAU * 1.0027379) * frame
			_send(&"star_frame", turned.transposed())
	_send(&"overcast", over)
	var cam := get_viewport().get_camera_3d()
	if cam:
		# (a uniform, not the sky shader's POSITION: a sky that reads POSITION is re-lit whenever the
		# camera moves)
		_send(&"eye_height", snappedf(cam.global_position.y, 25.0))
	# The horizon's colour for the fog, and the zenith's for the clouds: worked out on the CPU only
	# when the lights have moved.
	var key := Vector4(sky_dir.y, sky_dir.x, moon_dir.y + moon_sky * 10.0, over + gloom * 3.0 + murk * 9.0)
	if key.distance_to(_fog_key) > 0.004:
		_fog_key = key
		_horizon_colours(sky_dir, moon_dir, moon_sky, over)
	_send(&"overcast_color", _overcast_grey(over))
	if _env:
		_env.fog_light_color = _fog
		_env.fog_light_energy = _fog_energy
		var thin := float(lights.get("fog_far", 0.006)) if is_instance_valid(_far) else float(lights.get("fog", 0.5))
		# The low sun's dust (low_sun_dust): the street's haze thicker, and lit toward the sun in the sun's colour.
		# Never in a room (RealLook.indoors): the fog takes the sky's colour whatever stands behind it, and over a
		# dim room's ten metres that was a pale veil on its far wall.
		var dust := low_sun_dust(sun_dir.y, hour, float(lights.get("dust_dawn", 1.0))) * (1.0 - over) * (1.0 - RealLook.indoors)
		_env.fog_density = dc.config.fog_density * thin + float(lights.get("dust_low_sun", 0.0)) * dust
		_env.fog_sun_scatter = float(lights.get("dust_sun_scatter", 0.0)) * dust
		_env.fog_aerial_perspective = float(lights.get("aerial_perspective", 1.0))
		# (#2132, the bible's rule 8) by night the sky gives DayCycle's ambient_sky_night of the ambient (its own
		# radiance is near black between the stars: the street read as murk), the rest the horizon's colour
		# taken ambient_night_cool toward the night sky's faint blue-grey glow. 1 and 0 as before.
		var night := 1.0 - daylight
		var sky_share := clampf(float(lights.get("ambient_sky", 1.0)) - (1.0 - dc.config.ambient_sky_night) * night, 0.0, 1.0)
		# (#2132, rule 5: a low sun's long shadows "the rest in warm dark") the sky's fill x `ambient_low_sun` with the
		# sun low (DayCycle's golden: all of it from the horizon to ~6 degrees, none from ~35 up or at night).
		var golden := (1.0 - smoothstep(0.1, 0.6, sun_dir.y)) * daylight
		_env.ambient_light_sky_contribution = sky_share
		# (#2163) under the twilight the fill is times `sky.twilight_fill` (twilight_fill).
		_env.ambient_light_energy = float(lights.get("ambient_energy", 1.0)) \
				* lerpf(1.0, float(lights.get("ambient_low_sun", 1.0)), golden) \
				* twilight_fill(sun_dir.y, float(skies.get("twilight_fill", 1.0)), float(skies.get("twilight_fill_from", TWILIGHT_FROM)))
		_env.ambient_light_color = _fog.lerp(dc.config.ambient_night_colour, dc.config.ambient_night_cool * night)
		# (#2301, the bible's day rules) with the sun up, the light the sunlit street and the fronts across it throw into
		# a porch's shade: the sky's radiance alone hasn't got it, and the shade read near black.
		var thrown := float(lights.get("bounce_day", 0.0)) * maxf(daylight - golden, 0.0) * (1.0 - over)
		if thrown > 0.0:
			var tint: Array = lights.get("bounce_tint", [1.0, 0.96, 0.9])
			var fill := day_fill(sky_share, _env.ambient_light_color, _env.ambient_light_energy,
					Vector3(tint[0], tint[1], tint[2]) * thrown * float(lights.get("sun_energy", 1.0)))
			_env.ambient_light_sky_contribution = fill[0]
			_env.ambient_light_color = fill[1]
			_env.ambient_light_energy = fill[2]
	_clouds_update(delta, sky_dir, moon_dir, bright, lights)
	if is_instance_valid(_far):
		# The far land's light: the sun's (or the moon's) as the engine's lights have it now.
		var sun_on := dc.sun != null and dc.sun.visible
		var lc: Color = dc.sun.light_color if sun_on else (dc.moon.light_color if dc.moon else Color.BLACK)
		var le: float = dc.sun.light_energy if sun_on else (dc.moon.light_energy if dc.moon and dc.moon.visible else 0.0)
		var ll := lc.srgb_to_linear()
		FarLand.set_light(sun_dir if sun_on else moon_dir, Vector3(ll.r, ll.g, ll.b) * le, _zenith, _horizon_rad)


## The sun the sky is lit by (#2163, the street's dusk): the true sun while it is up; under the horizon it sinks
## `stretch` as fast (config/looks/real_sky.json `sky.twilight_stretch`; 1 = the true sun) till the true one is
## TWILIGHT_HOLDS down, and is the true one again from TWILIGHT_ENDS (the night is the night it was). The real
## air's twilight falls 200 times between sunset and the sun 6 degrees down, and the eye opens with it; the game's
## night is not that far under its day (the night sky's glow is an 80th of noon's zenith), so on the true sun the
## sky was at its night's level 4 degrees down, a quarter of an hour after sunset, and the street black under it.
## At 0.3 the same fall takes till the sun is 12 degrees down (the end of nautical twilight, 50 minutes after
## sunset in June): the afterglow, the sky's light on the street and the clouds' last colour go down slowly, as
## they are seen to. The sun's own light, its disk, the stars and the moon keep the true sun.
static func twilight_sun(sun_dir: Vector3, stretch: float) -> Vector3:
	if sun_dir.y >= 0.0 or stretch >= 1.0:
		return sun_dir
	var flat := Vector2(sun_dir.x, sun_dir.z)
	if flat.length_squared() < 1e-8:
		return sun_dir
	var down := -asin(clampf(sun_dir.y, -1.0, 0.0))
	down *= lerpf(maxf(stretch, 0.0), 1.0, smoothstep(TWILIGHT_HOLDS, TWILIGHT_ENDS, down))
	flat = flat.normalized() * cos(down)
	return Vector3(flat.x, -sin(down), flat.y)


## The blue hour (#2163; the sky shader's `twilight_blue`, which this copies for the fog, the clouds and the far
## land): with the sky's sun under the horizon, the sun's scattered light `rad` toward `d` goes toward
## TWILIGHT_COLOUR at its own brightness, but for the afterglow, low on the sun's side: `blue` of the way from the
## sky's sun a degree down (the true one 3), all of it from 2.5 down (the true one 8). Single scattering leaves the
## twilight sky rose, then maroon. Low and away from the sun it starts sooner, `blue` of the way by the time the sun
## is on the horizon from none at TWILIGHT_FROM (the earth's shadow rising): single scattering left a gold band
## there, which read as a second sun about to rise.
static func twilight_tint(rad: Vector3, d: Vector3, sun_dir: Vector3, blue: float) -> Vector3:
	if blue <= 0.0 or sun_dir.y >= TWILIGHT_FROM:
		return rad
	var tw := (1.0 - smoothstep(-0.0175, 0.0, sun_dir.y)) * lerpf(1.0, blue, smoothstep(-0.045, -0.0175, sun_dir.y))
	var side := (Vector2(d.x, d.z) + Vector2(1e-6, 1e-6)).normalized().dot((Vector2(sun_dir.x, sun_dir.z) + Vector2(1e-6, 1e-6)).normalized())
	var low := 1.0 - smoothstep(0.02, 0.4, d.y)
	var glow := smoothstep(0.2, 0.9, side) * low
	var anti := smoothstep(0.2, 0.9, -side) * low * (1.0 - smoothstep(0.0, TWILIGHT_FROM, sun_dir.y)) * blue
	return rad.lerp(TWILIGHT_COLOUR * SkyModel.luminance(rad), maxf(tw * (1.0 - glow), anti))


## How far the eye is open for the day's own light (#2163; `sky.twilight_eye`, 1 = shut off): 1 with the sun over
## `from` (its direction's height: 0.12 is 7 degrees up), `open` at the horizon, `dusk` from TWILIGHT_EYE_DUSK
## under it (`sky.twilight_eye_dusk`; under 0: `open`), smooth between. The sun's light, the sky's and what the
## clouds and the haze take of them are times this; lamps, fires, the moon and the stars are not (it is the eye's
## opening for daylight as it fails, laid on the light and not on the camera, so a lamp is as bright at dusk as at
## night and a room's own light is untouched). At 1 the street at sunset drew a fifth as bright as an hour before
## it, and near black at the sun's last light.
static func twilight_eye(sun_y: float, open: float, from: float, dusk := -1.0) -> float:
	var under := open if dusk < 0.0 else lerpf(dusk, open, smoothstep(-TWILIGHT_EYE_DUSK, 0.0, sun_y))
	return lerpf(under, 1.0, smoothstep(0.0, maxf(from, 0.001), sun_y))


## The day's fill with `thrown` (linear light) from the sunlit ground added: [the sky's share, the flat part's colour, its
## energy]. The engine gives sky x share + flat x (1 - share), and never scales the sky's part by the energy, so
## a little of the sky's share is given up (THROWN_SHARE) to carry it.
const THROWN_SHARE := 0.2

static func day_fill(sky_share: float, colour: Color, energy: float, thrown: Vector3) -> Array:
	var share := sky_share * (1.0 - THROWN_SHARE)
	var was := colour.srgb_to_linear()
	var flat := (Vector3(was.r, was.g, was.b) * energy * (1.0 - sky_share) + thrown) / (1.0 - share)
	var top := maxf(maxf(flat.x, maxf(flat.y, flat.z)), 1e-6)
	return [share, Color(flat.x / top, flat.y / top, flat.z / top).linear_to_srgb(), top]


## The sky's fill on the ground under the twilight (#2163, the bible's rule 11: the darks hold their shapes;
## `sky.twilight_fill`, 1 = off): by day the look keeps the shade deep beside the sun; with the sun down there is no
## sun to set it against, the sky is the only light and the eye takes the ground under it as its mid-tone. `fill`
## times the ambient (the sky's share and the night's set colour, which stands here for the dusk sky's cool light:
## the sky's own share is a fifth of it by then) from TWILIGHT_FROM, half with the sun 4 degrees up (its light on
## the road is by then a fifth of the sky's), all of it with the sun between the horizon and
## 3 degrees under, then down with the sky to nothing at 12 under, where the twilight ends: the night's own fill is
## as it was. At 1 the road under a lit dusk sky drew at the black floor; held to 12 under, the walls at the
## twilight's end drew four times as bright as the sky over them.
static func twilight_fill(sun_y: float, fill: float, from := TWILIGHT_FROM) -> float:
	var k := (1.0 - smoothstep(0.0, maxf(from, 0.001), sun_y)) * smoothstep(-sin(TWILIGHT_HOLDS), -0.0523, sun_y)
	return lerpf(1.0, fill, k)


## The low sun's dust in the air (#2163, the bible's rules 6 and 9: "dust in the air where the sun crosses it, the
## colour of the sun", "distance pales to a warm haze on the ground"): 0 to 1, how much of `light.dust_low_sun`
## the street's haze has. All of it with the sun from the horizon to 6 degrees up, none from 16 degrees (a high
## sun lights the dust from above and the eye looks across it: the day is clear; #2301: from 24 it whitened the valley past a kilometre at five) or once the sun is 6
## degrees under (nothing lights it). `dawn` is the morning's share of the evening's: the night lays the day's
## dust, and wheels, hooves and the wind raise it again by mid-afternoon. It is the street's: `update` takes it
## away as the eye goes indoors.
static func low_sun_dust(sun_y: float, hour: float, dawn: float) -> float:
	var low := (1.0 - smoothstep(0.1, 0.27, sun_y)) * smoothstep(-0.1, 0.0, sun_y)
	return low * lerpf(dawn, 1.0, smoothstep(6.0, 15.0, fposmod(hour, 24.0)))


## The share of the stars that are out (0 to 1, the brightest first) when `out` of their light is (star_fade):
## `out` to the power `few` (`sky.stars_few`). At 1 they all came out together, faint, so half an hour after sunset
## the dusk sky stood full of stars (the street's second critic); the eye finds the evening's first few at the
## end of civil twilight and the faint ones only in the dark.
static func stars_out(out: float, few: float) -> float:
	return pow(clampf(out, 0.0, 1.0), maxf(few, 1.0))


## How much of the stars is out (0 to 1) with the sun at this height: none till it is `first` under the horizon,
## all from `all` (`sky.stars_first`, `sky.stars_all`: the sun's direction's height). They came out from 2 degrees
## under, which was right for a sky that went black at sunset; under the long twilight (#2163) they stood in a
## bright dusk sky, where the eye sees none.
static func star_fade(sun_y: float, first: float, all: float) -> float:
	return 1.0 - smoothstep(minf(all, first - 0.001), first, sun_y)


## (`sun_dir`: the sky's sun, twilight_sun.)
func _clouds_update(delta: float, sun_dir: Vector3, moon_dir: Vector3, bright: float, lights: Dictionary) -> void:
	if _cloud_mat == null or not is_instance_valid(_clouds):
		return
	var cam := _clouds.get_viewport().get_camera_3d()
	if cam:
		_clouds.global_position = cam.global_position
	var clouds := _section("clouds")
	var w: Array = clouds.get("wind", [6.0, -2.5])
	_wind += Vector2(w[0], w[1]) * delta * float(clouds.get("time_scale", 6.0))
	_wind = Vector2(fposmod(_wind.x, 207000.0), fposmod(_wind.y, 207000.0))
	var h := float(clouds.get("height", 2600.0))
	# The sun lights the clouds till it's well under their horizon; then the moon.
	var sun_w := smoothstep(-0.12, -0.04, sun_dir.y)
	# (lit as at a third of its height: the low sun's gold on the clouds, which a judge missed)
	var lit_sun := _air(&"cloud_sun", sun_dir, h * 0.3) * float(lights.get("sun_energy", 1.6)) * 0.75 * _eye
	var mc := _dc.config.moon_color
	var lit_moon := _air(&"cloud_moon", moon_dir, h) * Vector3(mc.r, mc.g, mc.b) * float(lights.get("moon_energy", 0.45)) * bright * 0.5 \
			* smoothstep(-0.02, 0.05, moon_dir.y)
	var light_dir := sun_dir if sun_w > 0.5 or moon_dir.y < 0.0 else moon_dir
	var light := lit_sun * sun_w + lit_moon * (1.0 - sun_w) * (1.0 - gloom * 0.85)
	var ground := _air(&"sun", sun_dir) * maxf(sun_dir.y, 0.0) * 0.12 * _eye + Vector3.ONE * 0.002
	_cloud_mat.set_shader_parameter(&"wind_offset", _wind)
	_send_cloud(&"coverage", coverage)
	_send_cloud(&"light_dir", light_dir)
	_send_cloud(&"light_color", light)
	_send_cloud(&"sky_light", _zenith.lerp(_horizon_rad, 0.4))
	_send_cloud(&"ground_light", ground)
	_send_cloud(&"cell", cell)
	_send_cloud(&"cell_off", cell_off)
	_send_cloud(&"gloom", gloom)
	_send_cloud(&"veil", murk)


## A cloud uniform, sent only when it's another value (#2169: all but the wind stand still with the clock).
func _send_cloud(name: StringName, value: Variant) -> void:
	if _cloud_sent.get(name) != value:
		_cloud_sent[name] = value
		_cloud_mat.set_shader_parameter(name, value)


## What the air leaves of the light from `dir`, `height` metres up (SkyModel.light_at), kept for each `what` till
## its light has climbed or sunk AIR_STEP (#2169: eight reads of the table a light, five lights a frame).
func _air(what: StringName, dir: Vector3, height := 0.0) -> Vector3:
	var kept: Array = _air_kept.get(what, [])
	if not kept.is_empty() and absf(float(kept[0]) - dir.y) < AIR_STEP and kept[1] == height:
		return kept[2]
	var t := model.light_at(dir, height)
	_air_kept[what] = [dir.y, height, t]
	return t


## The sky's colour low round the horizon (four bearings, 3 degrees up) and overhead, from the
## model, for the fog and the clouds.
func _horizon_colours(sun_dir: Vector3, moon_dir: Vector3, moon_sky: float, over: float) -> void:
	var sum := Vector3.ZERO
	var moon_part := Vector3.ZERO
	var blue := _dial("sky", "twilight_blue", 0.0)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var d := Vector3(cos(a) * 0.9986, 0.0523, sin(a) * 0.9986)
		var by_moon := model.radiance(d, moon_dir, 8) * moon_sky
		moon_part += by_moon
		sum += twilight_tint(model.radiance(d, sun_dir, 10), d, sun_dir, blue) * _eye + by_moon
	sum /= 4.0
	moon_part /= 4.0
	_zenith = twilight_tint(model.radiance(Vector3.UP, sun_dir, 10), Vector3.UP, sun_dir, blue) * _eye \
			+ model.radiance(Vector3.UP, moon_dir, 8) * moon_sky
	var g := _overcast_grey(over)
	sum = sum.lerp(g, over)
	_zenith = _zenith.lerp(g, over)
	_horizon_rad = sum
	# (#2163, the bible's rule 9) the far land's haze by bearing: the glow low on the sun's side is that side's
	# alone. (Its share in the mean round the horizon made the hills away from a low sun turquoise.)
	var bearing := Vector2(sun_dir.x, sun_dir.z)
	bearing = bearing.normalized() if bearing.length_squared() > 1e-8 else Vector2.RIGHT
	# (Four more of the model's sums each time the lights have moved, 0.5 ms on that frame: the moon's share is
	# the mean the loop above has already.)
	var toward := (_horizon_at(bearing, sun_dir, blue) + moon_part).lerp(g, over)
	var away := ((_horizon_at(-bearing, sun_dir, blue) + _horizon_at(bearing.orthogonal(), sun_dir, blue)
			+ _horizon_at(-bearing.orthogonal(), sun_dir, blue)) / 3.0 + moon_part).lerp(g, over)
	# (In dust the far land's gone into the sky's own brown.)
	if murk > 0.0:
		toward = toward.lerp(_overcast_grey(over), murk)
		away = away.lerp(_overcast_grey(over), murk)
	# (`light.far_haze`, `light.far_even`, #2301: the day's hills crisp and blue-grey, not a flat sea blue.)
	var dials := _section("light")
	FarLand.set_haze(away, float(dials.get("far_haze", 1.6)) * (1.0 + 2.5 * over + 4.0 * gloom + 400.0 * murk), toward, bearing, maxf(haze_even(sun_dir.y), float(dials.get("far_even", 0.0))))
	var m := maxf(maxf(sum.x, sum.y), maxf(sum.z, 1e-5))
	_fog_energy = clampf(m, 0.0, 4.0)
	_fog = Color(sum.x / m, sum.y / m, sum.z / m).linear_to_srgb()


## How evenly the far land's air takes the horizon's colour (FarLand.set_haze's `even`): 0 with the sky's sun over
## 14 degrees up, 1 on the horizon and under it. A low sun's light has lost its blue on the way to the air between
## here and the hills, so that air no longer scatters in the short waves first (a turquoise peak at dawn).
static func haze_even(sun_y: float) -> float:
	return 1.0 - smoothstep(0.0, 0.25, sun_y)


## The sun's share of the sky's radiance 3 degrees up on this bearing (a unit vector on the ground), as
## _horizon_colours sums it.
func _horizon_at(bearing: Vector2, sun_dir: Vector3, blue: float) -> Vector3:
	var d := Vector3(bearing.x * 0.9986, 0.0523, bearing.y * 0.9986)
	return twilight_tint(model.radiance(d, sun_dir, 10), d, sun_dir, blue) * _eye


## An overcast sky's grey: the clear sky's brightness at this hour, spread even.
func _overcast_grey(over: float) -> Vector3:
	if over <= 0.0:
		return Vector3(0.5, 0.5, 0.5)
	var l := SkyModel.luminance(_zenith) * _dial("light", "overcast_bright", 2.2)
	var g := Vector3(l * 0.97, l, l * 1.04)
	if gloom > 0.0:
		g *= lerpf(1.0, 0.55, gloom * _day)
		g = g.lerp(NIGHT_STORM, gloom * (1.0 - _day))
	if murk > 0.0:  # (the brown the dust gives back of what light gets into it)
		var c := murk_colour.srgb_to_linear()
		g = g.lerp(Vector3(c.r, c.g, c.b) * l * 2.9, murk)
	return g


## The equatorial frame: y the pole, x and z in the celestial equator.
static func _equatorial(pole: Vector3) -> Basis:
	var x := pole.cross(Vector3.UP)
	if x.length_squared() < 1e-6:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(pole).normalized()
	return Basis(x, pole, z)


## A light's colour from what the air leaves of white (normalised, sRGB).
static func _colour(t: Vector3) -> Color:
	var m := maxf(maxf(t.x, t.y), maxf(t.z, 1e-6))
	return Color(t.x / m, t.y / m, t.z / m).linear_to_srgb()


## Send the sky a uniform if it has moved on from what was last sent: a direction (`dir`) by
## SEND_DEGREES, a colour by SEND_AMOUNT in any channel, a frame by its axes' turn, a number by
## SEND_AMOUNT of itself.
func _send(name: StringName, value: Variant, dir := false) -> void:
	var last: Variant = _sent.get(name)
	if last != null:
		if value is Vector3:
			var a: Vector3 = value
			var b: Vector3 = last
			if dir and a.angle_to(b) <= deg_to_rad(SEND_DEGREES):
				return
			if not dir and maxf(maxf(absf(a.x - b.x), absf(a.y - b.y)), absf(a.z - b.z)) <= SEND_AMOUNT * maxf(maxf(b.x, maxf(b.y, b.z)), 0.01):
				return
		elif value is Basis:
			var a: Basis = value
			var b: Basis = last
			if a.x.angle_to(b.x) + a.y.angle_to(b.y) < deg_to_rad(SEND_DEGREES):
				return
		elif absf(float(value) - float(last)) <= SEND_AMOUNT * maxf(absf(float(last)), 0.01):
			return
	_sent[name] = value
	_mat.set_shader_parameter(name, value)
