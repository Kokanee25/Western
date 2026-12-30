extends Node
## Valley lighting experiment. Run alongside RealLook, before RealSky computes
## the actual sun, sky and far-land radiance from the current atmosphere.
const Porch = preload("res://lighting-1/porch.gd")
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
var _porch: Porch
var _glass: Glass


func _ready() -> void:
	process_priority = 100
	var args := OS.get_cmdline_user_args()
	enabled = not "--lighting=off" in args
	reflections = not "--lighting=low" in args


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_BACKSLASH:
		set_enabled(not enabled)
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
		_shadows = _apply(_sun, SHADOWS)
		_contact = _apply(_env, CONTACT)
		_porch = Porch.new(view, world.buildings)
		if reflections and world.buildings.has("saloon"):
			_glass = Glass.new(view, world.buildings.saloon)

	var height := clock.get_sun_direction().y
	var day := smoothstep(0.0, 0.18, height)
	var over := smoothstep(0.45, 1.0, sky.coverage)
	var clear := day * (1.0 - over) * (1.0 - sky.murk)
	_source.sun_energy = _original.sun_energy * (1.0 + 0.62 * clear)
	_source.ambient_energy = _original.ambient_energy * (1.0 - 0.34 * clear - 0.09 * day)
	var strength := day * (1.0 - 0.7 * sky.gloom) * (1.0 - 0.55 * sky.murk)
	_porch.update(cam, delta, strength, height, over)
	if _glass:
		_glass.update(cam, delta, env.sky, strength)


func _apply(target: Object, values: Dictionary) -> Dictionary:
	var saved := {}
	for key: String in values:
		saved[key] = target.get(key)
		target.set(key, values[key])
	return saved


func _release() -> void:
	if not _porch:
		return
	_source.sun_energy = _original.sun_energy
	_source.ambient_energy = _original.ambient_energy
	if is_instance_valid(_sun):
		_apply(_sun, _shadows)
	# RealLook may already have restored some settings on a switch to painted mode.
	for key: String in _contact:
		if is_equal_approx(_env.get(key), CONTACT[key]):
			_env.set(key, _contact[key])
	_porch.dispose()
	_porch = null
	if _glass:
		_glass.dispose()
		_glass = null
	_clock = null
	_sky = null
	_env = null
	_sun = null


func _exit_tree() -> void:
	_release()
