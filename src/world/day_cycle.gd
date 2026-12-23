class_name DayCycle
extends Node
## The town clock and the sky. A day lasts DayCycleConfig.day_length_seconds of real time
## (45 minutes). The clock runs on the physics tick so it is testable without rendering; the
## visuals (sun, moon, sky colours, fog) follow from the time alone.

@export var config: DayCycleConfig
@export var sun: DirectionalLight3D
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment

## Hours since midnight, 0 <= time_of_day < 24.
var time_of_day := 0.0
var day := 1
var time_scale := 1.0
## The clock stands still (DayCycleConfig.hold_clock): `advance` doesn't move it. time_scale is
## kept, since bleeding and the body's clocks run on it.
var held := false
## The real 1882 sun and moon for the day's date (Calendar, #1832: DayCycleConfig.calendar_sky);
## off (the fixed views, tools/screenshots.gd), the fixed arc it always had and a moon always full.
var calendar_sky := true

var _scale_index := 0
## The last change of speed or hour was the key's (T, 7): the overlay shows it then, never for a
## scene's own change (#1873: "Time running x1.0 (T: faster)" over the opening's end card).
var last_by_key := false
## A fast clock from T: the game hours it's run fast (back to x1 at config.fast_most_hours).
var fast_by_key := false
var fast_hours := 0.0
## Why the key's fast clock last stopped for a story ("" : it didn't), for the toast (#1985).
var stopped_for := ""
var _key_ms := -100000
var _stop_index := -1
var _sky_sent := {}  # sky uniform -> the value last sent (see _send_sky)
var _drift_seconds := 0.0  # real seconds of cloud drift


func _ready() -> void:
	add_to_group(&"day_cycle")
	# The buildings' far-lamp shadow meshes aren't the sun's or the moon's (Layers.VIS_WALLS).
	for l: DirectionalLight3D in [sun, moon]:
		if l:
			l.shadow_caster_mask = Layers.ALL_BUT_WALLS
	if config == null:
		config = DayCycleConfig.new()
	time_of_day = fposmod(config.start_hour, 24.0)
	time_scale = config.debug_time_scales[0] if not config.debug_time_scales.is_empty() else 1.0
	held = config.hold_clock
	calendar_sky = config.calendar_sky
	apply_visuals()


func _exit_tree() -> void:
	SightLight.moon_share = -1.0  # (a scene without this clock doesn't see its last moon)


func _process(delta: float) -> void:
	var t := Prof.start()
	_process_step(delta)
	Prof.stop(&"day_cycle", t)


func _process_step(_delta: float) -> void:
	if Input.is_action_just_pressed(&"debug_time_scale"):
		var now := Time.get_ticks_msec()
		if now - _key_ms >= int(config.key_gap_s * 1000.0):  # (one press, however it bounced: #1873)
			_key_ms = now
			cycle_time_scale()
	if Input.is_action_just_pressed(&"debug_hour"):
		next_hour_stop()


func _physics_process(delta: float) -> void:
	var t := Prof.start()
	_physics_step(delta)
	Prof.stop(&"day_cycle", t)


func _physics_step(delta: float) -> void:
	_drift_seconds += delta
	advance(delta)
	apply_visuals()


## Move the clock on by some real seconds (scaled by the debug multiplier).
func advance(real_seconds: float) -> void:
	if held:
		return
	var hours := real_seconds * time_scale * 24.0 / config.day_length_seconds
	if fast_by_key and time_scale > 1.0:
		var stop := story_stop_within(hours)
		if not stop.is_empty():
			pass_hours(float(stop.ahead))
			stop_for_story(String(stop.why))
			return
	pass_hours(hours)
	if fast_by_key and time_scale > 1.0:
		fast_hours += hours
		if fast_hours >= config.fast_most_hours:
			_scale_index = maxi(config.debug_time_scales.find(1.0), 0)
			_set_scale(1.0, true)


## A story's beat the debug keys never run past (#1985: Ctrl+T's x30 from noon played the night's
## scene without Harlan): the nodes in the group `story_clock` each give their next beat's window,
## `story_window(clock) -> {"from": hour, "to": hour, "why": text}` ({} : none). Within `hours` game hours
## ahead: {"ahead": hours to its start (0 inside its window), "why"}; {} if none is so near.
func story_stop_within(hours: float) -> Dictionary:
	var best := {}
	var best_ahead := hours
	if not is_inside_tree():
		return best
	for n: Node in get_tree().get_nodes_in_group(&"story_clock"):
		if not n.has_method(&"story_window"):
			continue
		var w: Dictionary = n.call(&"story_window", self)
		if w.is_empty():
			continue
		var from := float(w.get("from", 0.0))
		var ahead := 0.0 if FolkDayBook.in_hours(time_of_day, [from, float(w.get("to", from))]) \
				else fposmod(from - time_of_day, 24.0)
		if ahead <= best_ahead:
			best_ahead = ahead
			best = {"ahead": ahead, "why": String(w.get("why", ""))}
	return best


## The key's fast clock back to x1 at a story's start, and the toast says why (#1985).
func stop_for_story(why: String) -> void:
	_scale_index = maxi(config.debug_time_scales.find(1.0), 0)
	stopped_for = why
	_set_scale(1.0, true)


## Move the clock on by game hours, announcing each hour and day it crosses.
func pass_hours(hours: float) -> void:
	Blood.dry(hours)
	if Try.on(&"gore"):
		TryGore.age(hours)
	for fm: Node in get_tree().get_nodes_in_group(&"floor_marks"):
		(fm as FloorMarks).age(hours)  # spills dry and soak in
	var before := int(floor(time_of_day))
	var t := time_of_day + hours
	var crossed := int(floor(t)) - before
	for i in range(1, crossed + 1):
		var hour := (before + i) % 24
		if hour == 0:
			day += 1
			Events.day_started.emit(day)
		Events.hour_changed.emit(hour)
	time_of_day = fposmod(t, 24.0)


## Jump the clock (debug, tests, waking up). Announces the hour so lamps and the like catch up.
func set_time(hour: float) -> void:
	time_of_day = fposmod(hour, 24.0)
	apply_visuals()
	Events.hour_changed.emit(get_hour())


## Run the clock at this speed (lets a held clock go: the soak, the labs and the bridge set a speed
## to have time pass).
func set_time_scale(scale: float) -> void:
	_scale_index = config.debug_time_scales.find(scale)  # (-1 off the list: T's next is its first)
	_set_scale(scale, false)


func _set_scale(scale: float, by_key: bool) -> void:
	time_scale = scale
	held = false
	if scale > 1.0:
		stopped_for = ""
	fast_by_key = by_key and scale > 1.0
	fast_hours = 0.0
	last_by_key = by_key
	Events.time_scale_changed.emit(scale)


## T: held -> x1 -> x30 -> x180 -> held (with hold_clock; without it, round the speeds).
func cycle_time_scale() -> void:
	var scales := config.debug_time_scales
	if scales.is_empty():
		return
	if held:
		_scale_index = 0
	else:
		_scale_index += 1
		if _scale_index >= scales.size():
			_scale_index = 0
			if config.hold_clock:
				time_scale = scales[0]
				fast_by_key = false
				last_by_key = true
				held = true
				Events.time_scale_changed.emit(time_scale)
				return
	_set_scale(scales[_scale_index], true)


## Hold the clock or let it run (Events.time_scale_changed tells the overlay).
func set_held(on: bool) -> void:
	held = on
	last_by_key = false
	Events.time_scale_changed.emit(time_scale)


## The hour key: the next of config.hour_stops (noon, afternoon, golden hour, night).
func next_hour_stop() -> void:
	var stops := config.hour_stops
	if stops.is_empty():
		return
	_stop_index = (_stop_index + 1) % stops.size()
	var stop := story_stop_within(fposmod(float(stops[_stop_index]) - time_of_day, 24.0))
	if not stop.is_empty():
		# Not past a story's start either (#1985): to it, and no further.
		set_time(time_of_day + float(stop.ahead))
		stopped_for = String(stop.why)
		last_by_key = true
		Events.time_scale_changed.emit(time_scale)
		return
	set_time(stops[_stop_index])
	last_by_key = true
	Events.time_scale_changed.emit(time_scale)


## "Time held at 12:00" / "Time x30": the overlay's toast.
func describe_speed() -> String:
	if stopped_for != "" and not held and time_scale <= 1.0:
		return "Time back to x1 at %s: %s" % [get_clock_text(), stopped_for]
	if held:
		return "Time held at %s (Ctrl+T to let it run)" % get_clock_text()
	return "Time running x%s at %s (Ctrl+T: %s)" % [str(time_scale), get_clock_text(),
			"faster" if _scale_index < config.debug_time_scales.size() - 1 else ("hold" if config.hold_clock else "x1")]


func get_hour() -> int:
	return int(floor(time_of_day))


## "17:05" style clock text.
func get_clock_text() -> String:
	var minutes := int(floor(time_of_day * 60.0)) % (24 * 60)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Unit vector from the ground toward the sun. Rises in the east (+X), sets in the west (-X),
## and arcs toward the south (-Z, across the street, so the storefronts get the sun) by the tilt.
func get_sun_direction(hour: float = time_of_day) -> Vector3:
	var h := (sun_hour(hour) / 24.0 - 0.5) * TAU
	var v := Vector3(-sin(h), cos(h) + config.day_bias, 0.0).normalized()
	return v.rotated(Vector3.RIGHT, -deg_to_rad(config.sun_tilt_degrees)).rotated(Vector3.UP, deg_to_rad(config.sun_azimuth_degrees))


## A full moon opposite the sun's hour, on its own arc (`moon_tilt_degrees`; the sun's tilt puts it
## exactly opposite the sun, as it was).
func get_moon_direction(hour: float = time_of_day) -> Vector3:
	var h := (hour / 24.0 - 0.5) * TAU
	var v := Vector3(sin(h), -(cos(h) + config.day_bias), 0.0).normalized()
	return v.rotated(Vector3.RIGHT, deg_to_rad(config.moon_tilt_degrees)).rotated(Vector3.UP, deg_to_rad(config.moon_azimuth_degrees))


## Now, in hours from day 1's midnight (Calendar's time).
func now() -> float:
	return Calendar.at(day, time_of_day)


## The arc's own hours from noon to its setting: where the fixed arc meets the horizon (cos h = -day_bias).
func _half_day() -> float:
	return rad_to_deg(acos(clampf(-config.day_bias, -1.0, 1.0))) / 15.0


## The hour on the fixed arc that puts the sun where the real one is at `hour` today (#1832): the
## real sunrise and sunset fall on the arc's own, noon and the night in step between them, so the
## sky's shape is the one the look was tuned on and only its hours move with the date.
func sun_hour(hour: float = time_of_day) -> float:
	if not calendar_sky:
		return hour
	var a := Calendar.sun_arc(Calendar.at(day, hour))
	if is_nan(a):
		return hour
	var half := _half_day()
	var h := lerpf(12.0 - half, 12.0 + half, a) if a < 1.0 else lerpf(12.0 + half, 36.0 - half, a - 1.0)
	return fposmod(h, 24.0)


## The moon's phase now (0 new, 0.5 full): the real one by the date, else full.
func moon_phase(hour: float = time_of_day) -> float:
	return Calendar.moon_phase(Calendar.at(day, hour)) if calendar_sky else 0.5


## The moon where the real one is (its real rising and setting today on the moon's own arc), else
## the full moon's path, opposite the sun.
func moon_direction(hour: float = time_of_day) -> Vector3:
	if not calendar_sky:
		return get_moon_direction(hour)
	var a := Calendar.moon_arc(Calendar.at(day, hour))
	if is_nan(a):
		return get_moon_direction(hour)
	var half := _half_day()
	return get_moon_direction(lerpf(12.0 + half, 36.0 - half, a) if a < 1.0 else lerpf(12.0 - half, 12.0 + half, a - 1.0))


## The moon's light on the ground as a share of a full moon's high up: its phase's brightness and its
## height (0 under the horizon, by day too: what SightLight counts at night).
func moon_share(hour: float = time_of_day) -> float:
	return SkyModel.moon_brightness(moon_phase(hour)) * smoothstep(-0.01, 0.06, moon_direction(hour).y)


func is_daytime(hour: float = time_of_day) -> bool:
	return get_sun_direction(hour).y > 0.0


## 0 at night, 1 in full day; smooth through dawn and dusk.
func get_daylight(hour: float = time_of_day) -> float:
	return smoothstep(-0.05, 0.2, get_sun_direction(hour).y)


## 0 with the sun under ~18 degrees, 1 from ~48 up (noon is ~55): the high sun's dials.
func get_high_sun(hour: float = time_of_day) -> float:
	return smoothstep(0.3, 0.75, get_sun_direction(hour).y)


## The stars' share: none while the sun is up, all of them once it's ~6 degrees down (they had
## followed daylight, and showed over the golden-hour street with the sun 6 degrees up).
func get_starlight(hour: float = time_of_day) -> float:
	return 1.0 - smoothstep(-0.1, 0.0, get_sun_direction(hour).y)


func apply_visuals() -> void:
	var t := sun_hour() / 24.0
	var sun_dir := get_sun_direction()
	var moon_dir := moon_direction()
	SightLight.moon_share = moon_share() if calendar_sky else -1.0
	var daylight := get_daylight()
	var horizon: Color = config.sky_horizon.sample(t) if config.sky_horizon else Color(0.7, 0.75, 0.8)
	var top: Color = config.sky_top.sample(t) if config.sky_top else Color(0.3, 0.5, 0.8)
	var sun_color: Color = config.sun_color.sample(t) if config.sun_color else Color.WHITE
	# The high sun's own sky (DayCycleConfig "High sun"): paler, the horizon white-hot.
	var high := get_high_sun()
	if high > 0.0:
		var grey := Color(top.get_luminance(), top.get_luminance(), top.get_luminance())
		top = grey.lerp(top, lerpf(1.0, config.sky_high_saturation, high))
		top = top.lerp(horizon, config.sky_high_pale * high)
		horizon = horizon.lerp(config.sky_high_haze, config.sky_high_white * high)

	if sun:
		_aim(sun, sun_dir)
		sun.light_color = sun_color
		sun.light_energy = config.sun_max_energy * smoothstep(-0.02, 0.15, sun_dir.y)
		sun.visible = sun.light_energy > 0.001
	if moon:
		_aim(moon, moon_dir)
		moon.light_color = config.moon_color
		moon.light_energy = config.moon_max_energy * smoothstep(0.0, 0.2, moon_dir.y) * (1.0 - daylight) \
				* (SkyModel.moon_brightness(moon_phase()) if calendar_sky else 1.0)
		moon.visible = moon.light_energy > 0.001
		if is_inside_tree():
			MoonWindows.apply(get_tree(), config, moon.light_energy / maxf(config.moon_max_energy, 0.001))

	if world_environment and world_environment.environment:
		var env := world_environment.environment
		# Golden hour: 1 with the sun low over the horizon, 0 with it high (and at night).
		var golden := (1.0 - smoothstep(0.1, 0.6, sun_dir.y)) * daylight
		var warm := horizon.lerp(sun_color, 0.4)
		# The haze down the street takes the low sun's gold, not the blue overhead.
		env.fog_light_color = horizon.lerp(top, 0.3).lerp(warm * config.fog_low_sun_level, golden)
		# The haze's own low sun: all of it from just over the horizon to ~6 degrees (golden, scaled
		# by daylight, is only ~0.6 there), none at night.
		var low_sun := (1.0 - smoothstep(0.1, 0.6, sun_dir.y)) * smoothstep(-0.05, 0.05, sun_dir.y)
		env.fog_density = config.fog_density * lerpf(1.0, config.fog_low_sun, low_sun) * lerpf(1.0, config.fog_high_sun, high)
		env.volumetric_fog_density = config.volumetric_fog_density * lerpf(1.0, config.volumetric_low_sun, low_sun) \
				* lerpf(1.0, config.volumetric_high_sun, high)
		env.ambient_light_energy = lerpf(config.ambient_energy_night, config.ambient_energy_day, daylight) \
				* lerpf(1.0, config.ambient_low_sun, golden)
		env.ambient_light_color = (warm * config.ambient_warm_level).lerp(config.ambient_day_colour * config.ambient_warm_level * 2.0,
				config.ambient_day_cool * high).lerp(config.ambient_night_colour, config.ambient_night_cool * (1.0 - daylight))
		# (#2132) at night the sky gives ambient_sky_night of the ambient, the rest the night's glow above.
		env.ambient_light_sky_contribution = clampf(lerpf(config.ambient_sky_day, config.ambient_sky_low_sun, golden)
				- (1.0 - config.ambient_sky_night) * (1.0 - daylight), 0.0, 1.0)
		# The painting's golden hour is a dark picture with a bright road and sky: the eye's
		# exposure comes down with the sun.
		env.tonemap_exposure = lerpf(config.exposure_night, lerpf(config.exposure_day, config.exposure_low_sun, golden), daylight)
		for probe in get_tree().get_nodes_in_group(&"interior_ambient"):
			var night: float = probe.get_meta(&"night_ambient", config.interior_ambient_night)
			night *= float(probe.get_meta(&"room_light_scale", 1.0))  # RoomLight's room fill (art; 1 off)
			# A building's own day fill (art's, #829: a spec's `light.day_fill`, its rooms lit by their windows)
			var day_fill: float = probe.get_meta(&"day_ambient", config.interior_ambient_day)
			if probe.has_meta(&"room_fill_night"):
				# RoomLight's fill from the room's own light (art's, docs/briefs/bounce-light.md B2): its lamps by
				# night, and its windows too by day, never under the building's floors.
				night = probe.get_meta(&"room_fill_night")
				day_fill = probe.get_meta(&"room_fill_day")
			(probe as ReflectionProbe).ambient_color_energy = lerpf(night, day_fill, daylight)
		var sky_mat: ShaderMaterial = env.sky.sky_material as ShaderMaterial if env.sky else null
		if sky_mat:
			# Only what's changed visibly (see DayCycleConfig.sky_update_degrees): each send re-lights
			# the sky's radiance.
			var col := config.sky_update_colour
			_send_sky(sky_mat, &"top_color", top, col)
			_send_sky(sky_mat, &"horizon_color", horizon, col)
			_send_sky(sky_mat, &"sun_color", sun_color, col)
			_send_sky(sky_mat, &"sun_dir", sun_dir, deg_to_rad(config.sky_update_degrees))
			_send_sky(sky_mat, &"moon_dir", moon_dir, deg_to_rad(config.sky_update_degrees))
			_send_sky(sky_mat, &"star_strength", config.star_strength * get_starlight(), col)
			_send_sky(sky_mat, &"cloud_drift", _drift_seconds * config.cloud_drift_speed, col)


## Set a sky uniform if it's moved on from what was last sent by more than `by` (a colour: in
## any channel; a direction: the angle in radians; a number: the difference).
func _send_sky(m: ShaderMaterial, name: StringName, value: Variant, by: float) -> void:
	var last: Variant = _sky_sent.get(name)
	if last != null:
		var moved := 0.0
		if value is Color:
			var a: Color = value
			var b: Color = last
			moved = maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))
		elif value is Vector3:
			moved = (value as Vector3).angle_to(last as Vector3)
		else:
			moved = absf(float(value) - float(last))
		if moved <= by:
			return
	_sky_sent[name] = value
	m.set_shader_parameter(name, value)


## Point a directional light so it shines from `toward_light` down onto the ground.
static func _aim(light: DirectionalLight3D, toward_light: Vector3) -> void:
	var up := Vector3.UP if absf(toward_light.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	light.basis = Basis.looking_at(-toward_light, up)
