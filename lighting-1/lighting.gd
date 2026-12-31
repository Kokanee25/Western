extends Node
## Valley lighting experiment. Run alongside RealLook, before RealSky computes
## the actual sun, sky and far-land radiance from the current atmosphere.
const Road = preload("res://lighting-1/earth/road.gd")
const Porch = preload("res://lighting-1/porch.gd")
const Saloon = preload("res://lighting-1/saloon.gd")
const Glass = preload("res://lighting-1/glass.gd")
const SHADOWS := {
	"directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
	"directional_shadow_split_1": 0.055, "directional_shadow_split_2": 0.16,
	"directional_shadow_split_3": 0.43, "directional_shadow_blend_splits": true,
	"shadow_bias": 0.045, "shadow_normal_bias": 1.35, "light_angular_distance": 0.55,
}
const CONTACT := {
	"ssao_radius": 0.67, "ssao_intensity": 2.5, "ssao_power": 1.35,
	"ssil_radius": 4.0, "ssil_intensity": 1.35, "tonemap_agx_contrast": 1.42,
}

# Short-range detail complements the local occlusion under the trim. Leave
# the rest of the town and indoor adaptation on their usual settings.
const NEAR := {
	"ssao_radius": 0.24, "ssao_intensity": 3.05, "ssao_detail": 1.25,
	"ssil_radius": 2.8, "ssil_intensity": 1.85,
}

@onready var view: SubViewport = $"../GameViewport"
var enabled := true
var reflections := true
var _clock: DayCycle
var _sky: RealSky
var _env: Environment
var _sun: DirectionalLight3D
var _source: Dictionary
var _original := {}
var _shadows := {}
var _contact := {}
var _road: Road
var _porch: Porch
var _glass: Glass
var _saloon: Saloon
var materials := true
var refined := true
var bounce := true
var _detail := {}
var _amount := 0.0
var _room: RoomLight
var _shafts: SunShafts
var _room_order: int
var _shaft_order: int
var _last_dir := Vector3.ZERO
var _last_cover := 0.0
var _reset_fog := false
var _fog_weight := -1.0


func _ready() -> void:
	process_priority = 100
	var args := OS.get_cmdline_user_args()
	enabled = not "--lighting=off" in args
	materials = not "--materials=off" in args
	refined = not "--finish=previous" in args
	bounce = not "--bounce=off" in args
	reflections = not "--lighting=low" in args


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_BACKSLASH:
		set_enabled(not enabled)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_BRACKETLEFT and enabled:
		bounce = not bounce
		if _glass:
			_glass.invalidate()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_BRACKETRIGHT and enabled:
		if event.shift_pressed:
			refined = not refined
			if _glass:
				_glass.invalidate()
		else:
			materials = not materials
		get_viewport().set_input_as_handled()


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		_release()


func _process(delta: float) -> void:
	if not enabled:
		return
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var sky := get_tree().get_first_node_in_group(&"real_sky") as RealSky
	var world := get_tree().get_first_node_in_group(&"valley_world") as ValleyWorld
	var env := clock.world_environment.environment if clock and clock.world_environment else null
	var cam := view.get_camera_3d()
	if not Settings.real_look or not sky or not sky.is_applied() or not env or not world \
			or not clock.sun or not cam or world.get_viewport() != view:
		_release()
		return
	if _clock != clock or _sky != sky or _env != env or _sun != clock.sun:
		_release()
		_clock = clock
		_sky = sky
		_env = env
		_sun = clock.sun
		_source = sky.cfg.light
		_original = _source.duplicate()
		# DayCycle writes clear light during physics. Read the weather-adjusted
		# values in the two drawing passes, after RealSky and WeatherSky.
		_room = RoomLight.find(get_tree())
		_shafts = SunShafts.find(get_tree())
		if _room:
			_room_order = _room.process_priority
			_room.process_priority = 103
		if _shafts:
			_shaft_order = _shafts.process_priority
			_shafts.process_priority = 104
		_shadows = _apply(_sun, SHADOWS)
		_contact = _apply(_env, CONTACT)
		if not "--ground=previous" in OS.get_cmdline_user_args():
			_road = Road.new()
			_road.apply()
		_porch = Porch.new(view, world.buildings)
		if world.buildings.has("saloon"):
			_saloon = Saloon.new(world.buildings.saloon)
			if reflections:
				_glass = Glass.new(view, world.buildings.saloon)

	var direction := clock.get_sun_direction()
	var height := direction.y
	var day := smoothstep(0.0, 0.18, height)
	var over := smoothstep(0.45, 1.0, sky.coverage)
	var clear := day * (1.0 - over) * (1.0 - sky.murk)
	_source.sun_energy = _original.sun_energy * (1.0 + 0.62 * clear)
	# A solid cloud deck has diffuse skylight but no narrow direct beam.
	_source.overcast_sun = _original.overcast_sun * (1.0 - day * smoothstep(0.78, 1.0, sky.coverage))
	_refresh_history(direction, over)
	_source.ambient_energy = _original.ambient_energy * (1.0 - 0.34 * clear - 0.09 * day)
	var strength := day * (1.0 - 0.7 * sky.gloom) * (1.0 - 0.55 * sky.murk)
	var amount := _porch.proximity(cam.global_position) if bounce else 0.0
	_update_detail(amount)
	_porch.update(cam, delta, strength, direction, over, bounce)
	if _saloon and (materials or reflections or _saloon.atlas):
		_saloon.update(cam.global_position, materials, bounce, refined)
	if _glass and _saloon.atlas:
		_glass.update(cam, delta, env.sky, strength, _saloon.atlas, materials, refined)


func _update_detail(amount: float) -> void:
	if is_equal_approx(amount, _amount):
		return
	_amount = amount
	if amount == 0.0:
		for key: String in _detail:
			# RealLook can restore its own dials before this controller exits.
			if is_equal_approx(_env.get(key), _detail[key].last):
				_env.set(key, _detail[key].base)
		_detail.clear()
		return
	for key: String in NEAR:
		if not _detail.has(key):
			_detail[key] = {"base": _env.get(key)}
		var value := lerpf(_detail[key].base, NEAR[key], amount)
		_detail[key].last = value
		_env.set(key, value)


# Discard a stale volume on a clock jump or abrupt cloud cut. Normal motion
# keeps temporal filtering. A paused render target waits for its next draw.
func _refresh_history(direction: Vector3, over: float) -> void:
	if _last_dir.dot(direction) < 0.996 or absf(over - _last_cover) > 0.25:
		_reset_fog = true
		if _glass:
			_glass.invalidate()
	_last_dir = direction
	_last_cover = over
	if view.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	if _reset_fog and _env.volumetric_fog_enabled and _env.volumetric_fog_temporal_reprojection_enabled:
		if _fog_weight < 0.0:
			_fog_weight = _env.volumetric_fog_temporal_reprojection_amount
		_env.volumetric_fog_temporal_reprojection_amount = 0.0
		_reset_fog = false
	elif _fog_weight >= 0.0:
		_restore_fog()


func _restore_fog() -> void:
	if _fog_weight >= 0.0:
		_env.volumetric_fog_temporal_reprojection_amount = _fog_weight
		_fog_weight = -1.0


func _apply(target: Object, values: Dictionary) -> Dictionary:
	var saved := {}
	for key: String in values:
		saved[key] = target.get(key)
		target.set(key, values[key])
	return saved


func _release() -> void:
	if not _porch:
		return
	_restore_fog()
	_last_dir = Vector3.ZERO
	if is_instance_valid(_room):
		_room.process_priority = _room_order
	if is_instance_valid(_shafts):
		_shafts.process_priority = _shaft_order
	_source.overcast_sun = _original.overcast_sun
	_source.sun_energy = _original.sun_energy
	_source.ambient_energy = _original.ambient_energy
	if is_instance_valid(_sun):
		_apply(_sun, _shadows)
	_update_detail(0.0)
	# RealLook may already have restored some settings on a switch to painted mode.
	for key: String in _contact:
		if is_equal_approx(_env.get(key), CONTACT[key]):
			_env.set(key, _contact[key])
	if _road:
		_road.dispose()
		_road = null
	_porch.dispose()
	_porch = null
	if _glass:
		_glass.dispose()
		_glass = null
	if _saloon:
		_saloon.dispose()
		_saloon = null
	_clock = null
	_sky = null
	_env = null
	_sun = null


func _exit_tree() -> void:
	_release()
