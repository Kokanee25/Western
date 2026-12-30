extends RefCounted
## Daylight at the saloon. RealSky supplies a fresh sun, fog and sky fill each
## frame. Keep the other settings so leaving the street restores them exactly.
const CENTRE := Vector2(12.0, -7.5)
const FILTER := "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"
const CONTACT := {"ssao_radius": 0.48, "ssao_intensity": 2.6,
	"ssil_radius": 3.6, "ssil_intensity": 1.6}
const FRONT := {"ssao_radius": 0.92, "ssao_intensity": 4.25, "ssao_power": 1.8,
	"ssao_light_affect": 0.48, "ssil_radius": 2.8, "ssil_intensity": 0.95}
# Spatial coverage for the fine leaves, rails and wires. No history is
# needed when the study jumps from one camera to the next.
const AA_DETAIL := {"scaling_3d_mode": Viewport.SCALING_3D_MODE_BILINEAR, "use_taa": false,
	"msaa_3d": Viewport.MSAA_4X, "screen_space_aa": Viewport.SCREEN_SPACE_AA_SMAA}
var afternoon := "--occidental-afternoon" in OS.get_cmdline_user_args()
var foothills := "--occidental-foothills" in OS.get_cmdline_user_args()
var detail := "--occidental-detail" in OS.get_cmdline_user_args()
var horizon := "--occidental-horizon" in OS.get_cmdline_user_args()
var _splits := {}
var frontage := "--occidental-frontage" in OS.get_cmdline_user_args()
const SURFACE := {"ssao_radius": 0.68, "ssao_intensity": 3.1, "ssao_power": 1.45,
	"ssao_light_affect": 0.30, "ssil_radius": 4.6, "ssil_intensity": 1.95}
var surface := "--occidental-surface" in OS.get_cmdline_user_args()
var canopy := "--occidental-canopy" in OS.get_cmdline_user_args()
var block := "--occidental-block" in OS.get_cmdline_user_args()
var bounce := "--occidental-bounce" in OS.get_cmdline_user_args()
const BOUNCE := {"sdfgi_cascades": 4, "sdfgi_min_cell_size": 0.25,
	"sdfgi_use_occlusion": true, "sdfgi_read_sky_light": true, "sdfgi_bounce_feedback": 0.35,
	"sdfgi_enabled": true}
var _bias := Vector2.ZERO
var _env: Environment
var _sun: DirectionalLight3D
var _original := {}
var _rays := Vector2.ZERO


static func share(at: Vector3, sun_height: float) -> float:
	var street := 1.0 - smoothstep(14.0, 32.0, Vector2(at.x, at.z).distance_to(CENTRE))
	var outside := smoothstep(-13.0, -9.5, at.z)
	return street * outside * smoothstep(0.06, 0.34, sun_height)


static func exposure(weight: float) -> float:
	return lerpf(1.0, 1.08, weight)


func apply(env: Environment, sun: DirectionalLight3D, weight: float) -> void:
	if env != _env or sun != _sun or weight <= 0.0:
		restore()
	if weight <= 0.0:
		return
	var settings := FRONT if frontage else CONTACT
	if not _env:
		_env = env
		_bias = Vector2(sun.shadow_bias, sun.shadow_normal_bias)
		_sun = sun
		_rays = Vector2(sun.light_angular_distance, sun.shadow_blur)
		for key in settings:
			_original[key] = env.get(key)
		if bounce:
			for key in BOUNCE:
				_original[key] = env.get(key)
				env.set(key, BOUNCE[key])
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	for key in settings:
		env.set(key, lerpf(_original[key], settings[key], weight))
	if frontage:
		if canopy:
			canopy_light(env, sun, weight)
			if surface:
				surface_fill(env, weight)
		elif block:
			street_haze(env, weight)
		# RealSky sets direct and ambient energy anew before each call.
		# Let the sky fill under the overhang fall away from the sunlit street.
		sun.light_angular_distance = lerpf(_rays.x, 0.65, weight)
		sun.shadow_blur = lerpf(_rays.y, 1.15, weight)
		sun.shadow_bias = lerpf(_bias.x, 0.022, weight)
		sun.shadow_normal_bias = lerpf(_bias.y, 0.48, weight)
		sun.light_energy *= 1.0 + 0.29 * weight
		env.ambient_light_energy *= 1.0 - 0.36 * weight
		if horizon:
			street_depth(env, sun, weight)
			if detail:
				daylight(env, sun, weight)
				if foothills:
					raking_light(env, sun, weight)
					if afternoon:
						road_fill(sun, weight)
		return
	sun.light_angular_distance = lerpf(_rays.x, 0.85, weight)
	sun.shadow_blur = lerpf(_rays.y, 1.4, weight)
	sun.light_color *= Color.WHITE.lerp(Color(1.0, 0.95, 0.89), weight)
	env.ambient_light_energy *= 1.0 + 0.1 * weight
	env.fog_density += 0.0007 * weight
	env.fog_light_color = env.fog_light_color.lerp(Color("e1c39d"), 0.65 * weight)


## Keep the weather and a thin layer of road dust. Less warm scatter at
## short distances lets skylight colour the shade under the crowns.
static func canopy_light(env: Environment, sun: DirectionalLight3D, weight: float) -> void:
	env.fog_density += 0.00068 * weight
	env.ambient_light_color = env.ambient_light_color.lerp(Color("accbf5"), 0.48 * weight)
	env.ambient_light_energy *= 1.0 + 0.25 * weight
	sun.light_color = sun.light_color.lerp(Color("fff4e4"), 0.32 * weight)
	sun.light_energy *= 1.0 + 0.12 * weight


## SSIL transfers colour between visible surfaces. Open up the sky fill
## as well so shadow detail survives when the bright road leaves the frame.
## The keys are a subset of FRONT, which apply saves and restore resets.
static func surface_fill(env: Environment, weight: float) -> void:
	for key in SURFACE:
		env.set(key, lerpf(env.get(key), SURFACE[key], weight))
	env.ambient_light_energy *= 1.0 + 0.67 * weight
	env.ambient_light_color = env.ambient_light_color.lerp(Color("c6dbff"), 0.38 * weight)


## RealSky supplies the underlying weather again on each tick. The far
## mountains have their own aerial perspective, independent of scene fog.
static func street_haze(env: Environment, weight: float) -> void:
	env.fog_density += 0.0024 * weight
	env.fog_light_color = env.fog_light_color.lerp(Color("edd3af"), 0.44 * weight)


## Space the cascades around the first two trees. A tighter first split
## anchors thin rails and grass, while the last reaches beyond the crossing.
## RealSky refreshes fog from the weather before each call.
func street_depth(env: Environment, sun: DirectionalLight3D, weight: float) -> void:
	if _splits.is_empty():
		for key in ["directional_shadow_split_1", "directional_shadow_split_2",
				"directional_shadow_split_3", "directional_shadow_max_distance", "directional_shadow_blend_splits"]:
			_splits[key] = sun.get(key)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	sun.directional_shadow_max_distance = lerpf(_splits.directional_shadow_max_distance, 82.0, weight)
	sun.directional_shadow_split_1 = lerpf(_splits.directional_shadow_split_1, 0.088, weight)
	sun.directional_shadow_split_2 = lerpf(_splits.directional_shadow_split_2, 0.23, weight)
	sun.directional_shadow_split_3 = lerpf(_splits.directional_shadow_split_3, 0.49, weight)
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = lerpf(_bias.x, 0.018, weight)
	sun.shadow_normal_bias = lerpf(_bias.y, 0.36, weight)
	sun.light_angular_distance = lerpf(_rays.x, 0.54, weight)
	sun.shadow_blur = lerpf(_rays.y, 1.32, weight)
	env.fog_density += 0.00165 * weight
	env.fog_light_color = env.fog_light_color.lerp(Color("e4ceaf"), weight * 0.44)


## Leave more blue skylight in the shadow and less dust at eye level.
## RealSky supplies new light and fog values each frame. Only the local
## contribution to the fog changes, so storm fog stays in place.
static func daylight(env: Environment, sun: DirectionalLight3D, weight: float) -> void:
	env.fog_density = maxf(0.0, env.fog_density - 0.00112 * weight)
	env.ambient_light_color = env.ambient_light_color.lerp(Color("b4d2fc"), 0.56 * weight)
	env.ambient_light_energy *= 1.0 - 0.12 * weight
	sun.light_energy *= 1.0 + 0.14 * weight
	sun.light_color = sun.light_color.lerp(Color("ffe2b7"), 0.38 * weight)
	env.ssao_radius = lerpf(env.ssao_radius, 0.46, weight)
	env.ssao_intensity = lerpf(env.ssao_intensity, 3.85, weight)
	env.ssil_radius = lerpf(env.ssil_radius, 2.65, weight)


## Warmer reflected dirt light under the porch. Keep the contact radius
## short so it darkens the plank joints without dimming entire walls.
## These settings are already saved by FRONT and street_depth.
static func raking_light(env: Environment, sun: DirectionalLight3D, weight: float) -> void:
	sun.light_angular_distance = lerpf(sun.light_angular_distance, 0.92, weight)
	sun.shadow_blur = lerpf(sun.shadow_blur, 1.57, weight)
	sun.shadow_normal_bias = lerpf(sun.shadow_normal_bias, 0.27, weight)
	env.ssao_radius = lerpf(env.ssao_radius, 0.34, weight)
	env.ssao_intensity = lerpf(env.ssao_intensity, 4.7, weight)
	env.ssao_light_affect = lerpf(env.ssao_light_affect, 0.46, weight)
	env.ssil_radius = lerpf(env.ssil_radius, 3.85, weight)
	env.ssil_intensity = lerpf(env.ssil_intensity, 2.85, weight)
	env.ambient_light_color = env.ambient_light_color.lerp(Color("ffdfba"), 0.32 * weight)
	env.ambient_light_energy *= 1.0 + 0.17 * weight
	sun.light_energy *= 1.0 - 0.075 * weight
	env.fog_density += 0.0017 * weight
	env.fog_light_color = env.fog_light_color.lerp(Color("c6d0db"), 0.63 * weight)


## Wide lobes approximate daylight reflected from the strip of sunlit
## road. No second set of highlights, shadows or light in the fog.
static func place_fill(saloon: Node3D) -> void:
	for x: float in [6.8, 9.9, 13.0, 16.1, 19.2]:
		var light := SpotLight3D.new()
		light.name = "RoadFill%d" % roundi(x)
		light.add_to_group(&"occidental_road_fill")
		light.light_energy = 0.0
		light.light_specular = 0.0
		light.light_volumetric_fog_energy = 0.0
		light.light_indirect_energy = 0.0
		light.light_color = Color("ffebcf")
		light.spot_attenuation = 0.52
		light.spot_range = 8.6
		light.spot_angle = 54.0
		light.spot_angle_attenuation = 1.4
		saloon.add_child(light)
		light.global_position = Vector3(x, 0.71, -6.54)
		light.look_at(Vector3(x, 2.54, -10.2))


static func road_fill(sun: DirectionalLight3D, weight: float) -> void:
	if not sun.is_inside_tree():
		return
	var energy := 0.46 * weight * sun.light_energy if sun.is_visible_in_tree() else 0.0
	for light: SpotLight3D in sun.get_tree().get_nodes_in_group(&"occidental_road_fill"):
		if light.get_world_3d() == sun.get_world_3d():
			light.light_energy = energy


func restore(restore_environment := true) -> void:
	if not _env:
		return
	if restore_environment:
		for key in _original:
			_env.set(key, _original[key])
	if is_instance_valid(_sun):
		if afternoon:
			road_fill(_sun, 0.0)
		for key in _splits:
			_sun.set(key, _splits[key])
		_sun.light_angular_distance = _rays.x
		_sun.shadow_blur = _rays.y
		if frontage:
			_sun.shadow_bias = _bias.x
			_sun.shadow_normal_bias = _bias.y
	RenderingServer.directional_soft_shadow_filter_set_quality(
			int(ProjectSettings.get_setting(FILTER, 0)) as RenderingServer.ShadowQuality)
	_env = null
	_sun = null
	_original.clear()
	_splits.clear()
