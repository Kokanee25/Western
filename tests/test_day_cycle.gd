extends TestCase
## The day lasts 45 real minutes, the sun rises in the east and sets in the west, hours and days
## are announced on the event bus, the debug key speeds time up, and lamps light at dusk.

var clock: DayCycle
var hours: Array[int] = []
var days: Array[int] = []


func before_each() -> void:
	clock = DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	add_child(clock)
	clock.set_physics_process(false)
	clock.held = false  # these tests run the clock (test_the_clock_starts_held_at_noon: the hold)
	hours.clear()
	days.clear()
	Events.hour_changed.connect(_on_hour)
	Events.day_started.connect(_on_day)


func after_each() -> void:
	Events.hour_changed.disconnect(_on_hour)
	Events.day_started.disconnect(_on_day)
	clock.queue_free()
	await process_frames(1)


func _on_hour(h: int) -> void:
	hours.append(h)


func _on_day(d: int) -> void:
	days.append(d)


func test_day_is_45_minutes() -> void:
	check_near(clock.config.day_length_seconds, 45.0 * 60.0, 0.001, "config says 45 minutes")
	clock.set_time(12.0)
	hours.clear()
	for i in 2700:
		clock.advance(1.0)
	check_near(clock.time_of_day, 12.0, 0.0001, "back to noon after 2700 real seconds")
	check_eq(clock.day, 2, "one day passed")
	check_eq(hours.size(), 24, "24 hours announced")
	check_eq(days, [2] as Array[int], "day 2 announced once")


func test_an_hour_is_112_and_a_half_seconds() -> void:
	clock.set_time(9.0)
	check_eq(hours, [9] as Array[int], "jumping the clock announces the hour")
	hours.clear()
	clock.advance(112.5)
	check_near(clock.time_of_day, 10.0, 0.0001, "one in-game hour")
	check_eq(hours, [10] as Array[int], "hour 10 announced")
	check_eq(clock.get_clock_text(), "10:00", "clock text")


func test_runs_on_the_physics_tick() -> void:
	clock.set_time(8.0)
	clock.set_physics_process(true)
	await physics_frames(60)
	clock.set_physics_process(false)
	var expected := 8.0 + 60.0 / Engine.physics_ticks_per_second * 24.0 / 2700.0
	check_near(clock.time_of_day, expected, 24.0 / 2700.0 / 30.0, "one real second of clock time")


## Sean, 2026-10-23: "daytime stays daytime": the game starts at noon with the clock standing still;
## T lets it run, then faster, then holds it again; 7 jumps between noon, afternoon, golden hour and
## night. Held, the clock stands still but time_scale doesn't drop to 0 (bleeding runs on it).
func test_the_clock_starts_held_at_noon() -> void:
	var c := DayCycle.new()
	c.config = load("res://config/day_cycle.tres")
	add_child(c)
	c.set_physics_process(false)
	check_eq(c.get_clock_text(), "12:00", "the day starts at noon")
	check(c.held, "with the clock held")
	c.advance(600.0)
	check_eq(c.get_clock_text(), "12:00", "ten real minutes later it's still noon")
	check_eq(c.time_scale, 1.0, "time_scale stays 1 (the body's clocks run on it)")
	c.cycle_time_scale()
	check(not c.held and c.time_scale == 1.0, "T lets it run at 1x")
	c.advance(112.5)
	check_eq(c.get_clock_text(), "13:00", "an hour on")
	for i in c.config.debug_time_scales.size() - 1:
		c.cycle_time_scale()
	check(c.time_scale > 1.0 and not c.held, "T again: faster")
	c.cycle_time_scale()
	check(c.held, "past the fastest, T holds it again")
	c.set_time_scale(30.0)
	check(not c.held, "setting a speed (the soak, the labs, the bridge) lets it run")
	var stops: Array[String] = []
	for i in c.config.hour_stops.size() + 1:
		c.next_hour_stop()
		stops.append(c.get_clock_text())
	check_eq(stops, ["12:00", "15:30", "17:36", "21:30", "12:00"] as Array[String], "7: noon, afternoon, golden hour, night, round")
	c.queue_free()


func test_debug_time_scale() -> void:
	clock.config = clock.config.duplicate()
	clock.config.fast_most_hours = 48.0  # (a whole day at speed: the fall back to x1 is its own test)
	check_eq(clock.time_scale, 1.0, "starts at normal speed")
	clock.cycle_time_scale()
	check(clock.time_scale > 1.0, "debug key speeds time up")
	var start := clock.time_of_day
	clock.advance(clock.config.day_length_seconds / clock.time_scale)
	check_near(clock.time_of_day, start, 0.0001, "a whole day passes %sx faster" % clock.time_scale)
	for i in clock.config.debug_time_scales.size() - 1:
		clock.cycle_time_scale()
	check_eq(clock.time_scale, 1.0, "cycles back to normal")


func test_debug_key_cycles_speed() -> void:
	clock.set_process(true)
	Input.action_press(&"debug_time_scale")
	await process_frames(2)
	Input.action_release(&"debug_time_scale")
	check(clock.time_scale > 1.0, "T speeds time up")


func test_sun_path() -> void:
	check(clock.get_sun_direction(12.0).y > 0.7, "sun high at noon")
	check(clock.get_sun_direction(0.0).y < -0.5, "sun below the horizon at midnight")
	check(clock.get_sun_direction(6.5).x > 0.5 and clock.is_daytime(6.5), "morning sun in the east (+X)")
	check(clock.get_sun_direction(18.0).x < -0.5 and clock.is_daytime(18.0), "evening sun in the west (-X)")
	check(not clock.is_daytime(4.0) and not clock.is_daytime(21.0), "dark before dawn and after dusk")
	check(clock.get_sun_direction(12.0).z < -0.3, "noon sun leans south (-Z), onto the storefronts")
	check(clock.get_moon_direction(0.0).y > 0.15, "moon up at midnight")


func test_lights_follow_the_sun() -> void:
	var sun := DirectionalLight3D.new()
	var moon := DirectionalLight3D.new()
	add_child(sun)
	add_child(moon)
	clock.sun = sun
	clock.moon = moon
	clock.set_time(12.0)
	check_near(sun.light_energy, clock.config.sun_max_energy, 0.01, "full sun at noon")
	check(sun.visible and not moon.visible, "sun on, moon off at noon")
	check(-sun.global_transform.basis.z.y < -0.7, "sunlight shines downward")
	clock.set_time(0.0)
	check(not sun.visible and not moon.visible, "day 1's midnight: sun off, and no moon (the night before's set at 23:54, #1832)")
	clock.day = 8
	clock.set_time(0.0)
	check(not sun.visible and moon.visible, "1 July's midnight, a full moon: moon on, sun off")
	clock.day = 1
	sun.queue_free()
	moon.queue_free()


func test_lamps_light_at_dusk() -> void:
	clock.set_time(17.9)
	var lamp := OilLamp.new()
	add_child(lamp)
	check(not lamp.lit, "lamp out in the afternoon")
	clock.advance(0.2 / 24.0 * 2700.0)
	check(lamp.lit, "lamp lit after 18:00")
	check(lamp.should_be_lit(23) and lamp.should_be_lit(3), "lit through the night")
	check(not lamp.should_be_lit(7) and not lamp.should_be_lit(12), "out in the day")
	clock.set_time(12.0)
	check(not lamp.lit, "jumping to noon puts it out")
	clock.set_time(22.5)
	check(lamp.lit, "jumping to night lights it")
	lamp.queue_free()


## The sky is told about the sun, moon and colours only when they've moved on visibly: each time
## it's told, its lighting (the ambient and reflections of everything under it) is redone, and
## telling it every tick made every sky-lit surface flicker.
func test_the_sky_hears_of_changes_not_every_tick() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.sky = Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/world/sky.gdshader")
	env.environment.sky.sky_material = mat
	add_child(env)
	clock.world_environment = env
	clock.set_time(16.0)
	var sent: Vector3 = mat.get_shader_parameter(&"sun_dir")
	check(sent.is_equal_approx(clock.get_sun_direction()), "set_time tells the sky where the sun is")
	var changes := 0
	var last := sent
	for i in 60:  # a second of ticks at 1x: the sun moves ~0.13 degrees
		clock._physics_step(1.0 / 60.0)
		var now: Vector3 = mat.get_shader_parameter(&"sun_dir")
		if not now.is_equal_approx(last):
			changes += 1
			last = now
	check_eq(changes, 0, "a second of ticks: nothing sent")
	for i in 60 * 8:  # eight seconds: past the step
		clock._physics_step(1.0 / 60.0)
	var later: Vector3 = mat.get_shader_parameter(&"sun_dir")
	check(rad_to_deg(later.angle_to(clock.get_sun_direction())) <= clock.config.sky_update_degrees + 0.001,
			"but it keeps up within the step (%.2f°)" % rad_to_deg(later.angle_to(clock.get_sun_direction())))
	check(not later.is_equal_approx(sent), "and does move on")
	clock.set_time(21.0)
	check((mat.get_shader_parameter(&"sun_dir") as Vector3).is_equal_approx(clock.get_sun_direction()), "a jump in time is sent at once")
	env.queue_free()


## Both playtests and the art session saw stars over the golden-hour street (17:54, the sun 6
## degrees up): none while the sun's up, all of them at midnight.
func test_no_stars_while_the_sun_is_up() -> void:
	for h in [12.0, 17.6, 17.9]:
		check(clock.get_sun_direction(h).y > 0.0, "the sun's up at %.1f" % h)
		check_eq(clock.get_starlight(h), 0.0, "no stars at %.1f" % h)
	check_near(clock.get_starlight(0.0), 1.0, 0.001, "all of them at midnight")


## #1873: a blind player's Ctrl+T raced from Day 1 to Day 12. A fast clock from the key runs at most
## fast_most_hours game hours and is back at x1; a scene's own speed (the opening's x0.25, its x1 at
## the end) puts T's cycle where it is and shows no test toast; the overlay's toast is the key's only.
func test_a_fast_clock_from_the_key_comes_back_to_x1() -> void:
	clock.cycle_time_scale()
	check(clock.time_scale > 1.0 and clock.fast_by_key and clock.last_by_key, "T: fast, by the key")
	var day0 := clock.day
	var most := clock.config.fast_most_hours
	# A long while unwatched (a minute of real time at a time, as an agent's turn): no race.
	for i in 60:
		clock.advance(60.0)
	check_eq(clock.time_scale, 1.0, "back at x1 after %s game hours" % most)
	check(not clock.fast_by_key, "no longer fast")
	var hours_run := (clock.day - day0) * 24.0
	check(hours_run <= 48.0, "an hour of real time at most a day or two on, not eleven (%s h)" % hours_run)


func test_a_scene_s_speed_isn_t_the_key_s() -> void:
	clock.set_time_scale(0.25)
	check(not clock.last_by_key, "a scene's speed: no test toast")
	clock.set_time_scale(1.0)
	check(not clock.last_by_key and not clock.fast_by_key, "x1 by the scene")
	clock.cycle_time_scale()
	check_eq(clock.time_scale, clock.config.debug_time_scales[1], "T from a scene's x1 goes to the next speed, not round from where it was")
	clock.set_time_scale(0.25)
	clock.cycle_time_scale()
	check_eq(clock.time_scale, clock.config.debug_time_scales[0], "from a speed off the list, T's first")
