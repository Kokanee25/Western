extends TestCase
## The real sky (#918): SkyModel's atmosphere gives a sun white at noon, gold low and gone under the
## horizon, a blue sky overhead and a dark one at night; the moon's phase by date; RealSky puts our
## sky in under the real look and the painted one back off, lights the world from it, and draws
## its clouds; the valley's far land.

var model: SkyModel


func before_each() -> void:
	model = SkyModel.new()


func test_the_table_matches_the_march() -> void:
	for mu: float in [1.0, 0.5, 0.1, 0.02]:
		var r := model.radius_at()
		var exact := model.transmittance_exact(r, mu)
		var read := model.transmittance(r, mu)
		check((exact - read).length() < 0.03 + exact.length() * 0.05,
				"mu %.2f: the table %s near the march %s" % [mu, read, exact])


func test_the_sun_is_white_high_gold_low_and_out_below() -> void:
	var noon := model.light_at(Vector3(0.0, 0.85, -0.53).normalized())
	var low := model.light_at(Vector3(-0.99, 0.06, 0.0).normalized())
	var under := model.light_at(Vector3(-0.99, -0.05, 0.0).normalized())
	check(noon.z / noon.x > 0.75, "noon's sun near white (blue/red %.2f)" % (noon.z / noon.x))
	check(low.z / low.x < 0.45 and low.y / low.x < 0.8, "a low sun gold to orange (%s)" % low)
	check(SkyModel.luminance(low) < SkyModel.luminance(noon) * 0.6, "and dimmer")
	check(under.length() < 1e-4, "none once the sun is under the horizon (%s)" % under)


func test_the_sky_is_blue_overhead_by_day_and_dark_at_night() -> void:
	var sun := Vector3(0.0, 0.8, -0.6).normalized()
	var zen := model.radiance(Vector3.UP, sun)
	check(zen.z > zen.x * 1.6 and zen.z > zen.y, "the zenith blue at noon (%s)" % zen)
	var hor := model.radiance(Vector3(0.0, 0.03, 1.0).normalized(), sun)
	check(SkyModel.luminance(hor) > SkyModel.luminance(zen), "the horizon paler and brighter than the zenith")
	var night := model.radiance(Vector3.UP, Vector3(0.0, -0.5, 0.86).normalized())
	check(SkyModel.luminance(night) < SkyModel.luminance(zen) * 0.002, "the night sky near black without the moon")
	# The blue hour: with the sun 4 degrees down the zenith is still blue (ozone), not grey or red.
	var dusk := model.radiance(Vector3.UP, Vector3(-0.997, -0.07, 0.0).normalized())
	check(dusk.z > dusk.x, "the zenith blue at twilight (%s)" % dusk)


## The twilight (#2163, the street's dusk): the sky's own sun is the true one while it is up and sinks
## `twilight_stretch` as fast under the horizon, on its bearing; with the game's dial the zenith half an hour after
## sunset (the sun 6 degrees down) is still several times the night's glow, by 12 down it is near it, and from 18
## down the sky's sun is the true one (the night as it was).
func test_the_twilight_outlasts_the_sunset() -> void:
	var up := Vector3(-0.9, 0.3, -0.3).normalized()
	check(RealSky.twilight_sun(up, 0.3).is_equal_approx(up), "the true sun while it is up")
	var down := Vector3(-0.98, -0.105, -0.12).normalized()
	check(RealSky.twilight_sun(down, 1.0).is_equal_approx(down), "and under the horizon with the dial at 1")
	var sky := RealSky.twilight_sun(down, 0.3)
	check(absf(asin(sky.y) - asin(down.y) * 0.3) < 1e-4, "the sky's sun sinks 0.3 as fast (%.2f degrees down for %.2f)"
			% [-rad_to_deg(asin(sky.y)), -rad_to_deg(asin(down.y))])
	check(absf(atan2(sky.z, sky.x) - atan2(down.z, down.x)) < 1e-4 and absf(sky.length() - 1.0) < 1e-5, "on the sun's own bearing")
	var cfg: Dictionary = RealSky.load_config().sky
	var stretch := float(cfg.twilight_stretch)
	check(stretch < 0.5, "the game's twilight is stretched (%.2f)" % stretch)
	for k: String in ["turbidity", "altitude", "multi", "gain"]:
		model.set(k, float(cfg[k]))
	var g: Array = cfg.night_glow
	var glow := SkyModel.luminance(Vector3(g[0], g[1], g[2]))
	var zenith := func(degrees: float) -> float:
		var r := deg_to_rad(degrees)
		return SkyModel.luminance(model.radiance(Vector3.UP, RealSky.twilight_sun(Vector3(-cos(r), sin(r), 0.0), stretch), 16))
	var sunset: float = zenith.call(0.0)
	var civil: float = zenith.call(-6.0)
	var nautical: float = zenith.call(-12.0)
	check(civil > glow * 3.0 and civil < sunset, "the sun 6 degrees down: the zenith %.4f, over 3 times the night's glow %.4f, under sunset's %.4f"
			% [civil, glow, sunset])
	check(nautical < glow * 2.0 and nautical < civil * 0.4, "12 down: %.4f, come to the night's level" % nautical)
	check(zenith.call(-18.0) < glow * 0.5, "18 down: gone into the night (%.5f)" % zenith.call(-18.0))
	var night := Vector3(-0.8, -0.5, -0.33).normalized()
	check(RealSky.twilight_sun(night, stretch).is_equal_approx(night), "the night's sun is the true one (18 degrees down and more)")
	var was := 0.0
	for d in range(1, 40):  # (never back up: the sky's sun goes down as the true one does)
		var r := deg_to_rad(float(d) * 0.5)
		var now := -asin(RealSky.twilight_sun(Vector3(-cos(r), -sin(r), 0.0), stretch).y)
		check(now > was, "%.1f degrees down: the sky's sun lower than half a degree before (%.3f)" % [d * 0.5, rad_to_deg(now)])
		was = now


## The eye opens for the failing daylight (#2163): 1 with the sun well up, the dial's from the horizon down.
func test_the_eye_opens_as_the_sun_goes_down() -> void:
	check(is_equal_approx(RealSky.twilight_eye(0.5, 2.0, 0.12), 1.0), "1 at noon")
	check(is_equal_approx(RealSky.twilight_eye(0.12, 2.0, 0.12), 1.0), "1 with the sun 7 degrees up")
	check(is_equal_approx(RealSky.twilight_eye(0.0, 2.0, 0.12), 2.0), "the dial's at the horizon")
	check(is_equal_approx(RealSky.twilight_eye(-0.3, 2.0, 0.12), 2.0), "and under it")
	var mid := RealSky.twilight_eye(0.06, 2.0, 0.12)
	check(mid > 1.2 and mid < 1.8, "between on the way down (%.2f)" % mid)
	check(is_equal_approx(RealSky.twilight_eye(0.0, 1.0, 0.12), 1.0), "off at 1")
	check(is_equal_approx(RealSky.twilight_eye(0.0, 2.0, 0.12, 3.0), 2.0), "with a dusk's dial: the horizon's at the horizon")
	check(is_equal_approx(RealSky.twilight_eye(-RealSky.TWILIGHT_EYE_DUSK, 2.0, 0.12, 3.0), 3.0), "the dusk's from 4 degrees under")
	var under := RealSky.twilight_eye(-0.035, 2.0, 0.12, 3.0)
	check(under > 2.2 and under < 2.8, "between on the way (%.2f)" % under)
	var sky: Dictionary = RealSky.load_config().sky
	check(float(sky.twilight_eye) > 1.2 and float(sky.twilight_eye_dusk) >= float(sky.twilight_eye),
			"the game's eye opens at sunset (%s) and no less for the dusk (%s)" % [sky.twilight_eye, sky.twilight_eye_dusk])


## The blue hour (#2163): single scattering's twilight is rose, then maroon; away from the afterglow it goes to a
## soft grey-blue at its own brightness, and the afterglow, low on the sun's side, keeps its gold.
func test_the_blue_hour_cools_the_twilight_but_not_the_afterglow() -> void:
	var sun := Vector3(-0.9993, -0.0366, 0.0)  # (the sky's sun 2 degrees down, due west)
	var rose := Vector3(0.0091, 0.0063, 0.0103)
	var up := RealSky.twilight_tint(rose, Vector3.UP, sun, 1.0)
	check(up.z > up.y and up.y > up.x, "overhead: blue over green over red (%s)" % up)
	check(absf(SkyModel.luminance(up) - SkyModel.luminance(rose)) < SkyModel.luminance(rose) * 0.01, "as bright as it was")
	var gold := Vector3(0.22, 0.09, 0.03)
	var west := RealSky.twilight_tint(gold, Vector3(-0.9986, 0.0523, 0.0), sun, 1.0)
	check((west - gold).length() < gold.length() * 0.05, "the afterglow, low toward the sun, keeps its gold (%s)" % west)
	var east := RealSky.twilight_tint(rose, Vector3(0.9986, 0.0523, 0.0), sun, 1.0)
	check(east.z > east.x, "the horizon away from it goes blue (%s)" % east)
	var half := RealSky.twilight_tint(rose, Vector3.UP, Vector3(-0.99996, -0.00875, 0.0), 1.0)
	check(half.x > up.x and half.x < rose.x, "half way with the sky's sun half a degree down (red %.4f)" % half.x)
	check(RealSky.twilight_tint(rose, Vector3.UP, Vector3(-0.9, 0.3, 0.0).normalized(), 1.0).is_equal_approx(rose), "none while the sun is up")
	check(RealSky.twilight_tint(rose, Vector3.UP, sun, 0.0).is_equal_approx(rose), "none with the dial at 0")
	check(float(RealSky.load_config().sky.twilight_blue) > 0.3, "the game's dusk has it (%s)" % RealSky.load_config().sky.twilight_blue)


func test_low_and_away_from_a_setting_sun_the_sky_is_not_gold() -> void:
	# (#2163, the blind critic's sheet 5: a gold band on the east horizon at sunset read as a second sunrise)
	var sun := Vector3(-0.99985, 0.0175, 0.0)  # (a degree up, due west)
	var gold := Vector3(0.22, 0.15, 0.05)
	var east := RealSky.twilight_tint(gold, Vector3(0.9986, 0.0523, 0.0), sun, 0.7)
	check(east.z / east.x > 2.0 * gold.z / gold.x, "low in the east it has lost its gold (%s)" % east)
	check(absf(SkyModel.luminance(east) - SkyModel.luminance(gold)) < SkyModel.luminance(gold) * 0.01, "as bright as it was")
	var west := RealSky.twilight_tint(gold, Vector3(-0.9986, 0.0523, 0.0), sun, 0.7)
	check(west.is_equal_approx(gold), "the sun's own side keeps it (%s)" % west)
	check(RealSky.twilight_tint(gold, Vector3.UP, sun, 0.7).is_equal_approx(gold), "and overhead is as it was")
	# (the critic's second round: still a yellow glow opposite the sun with the sun 4 degrees up)
	var last := RealSky.twilight_tint(gold, Vector3(0.9986, 0.0523, 0.0), Vector3(-0.9976, 0.07, 0.0), 0.7)
	check(last.z / last.x > 1.5 * gold.z / gold.x and last.z / last.x < east.z / east.x, "some of it gone with the sun 4 degrees up (%s)" % last)
	var high := Vector3(-0.9877, 0.1564, 0.0)  # (9 degrees up)
	check(RealSky.twilight_tint(gold, Vector3(0.9986, 0.0523, 0.0), high, 0.7).is_equal_approx(gold), "none with the sun 9 degrees up")


func test_the_ground_takes_the_twilight_skys_fill() -> void:
	# (#2163, the bible's rule 11: under a lit dusk sky the road drew at the black floor)
	check(is_equal_approx(RealSky.twilight_fill(0.2, 12.0), 1.0), "none with the sun well up")
	check(is_equal_approx(RealSky.twilight_fill(0.165, 12.0), 1.0), "none in the golden hour (the sun 9.5 degrees up)")
	var last := RealSky.twilight_fill(0.07, 12.0)
	# (the critic's second round: the street brightened when the sun went behind the hills)
	check(last > 5.0 and last < 8.0, "half of it with the sun 4 degrees up: the street does not brighten as the sun goes (%.1f)" % last)
	check(is_equal_approx(RealSky.twilight_fill(0.0, 12.0), 12.0), "all of it with the sun on the horizon")
	check(is_equal_approx(RealSky.twilight_fill(-0.05, 12.0), 12.0), "and 13 minutes after sunset (the sun 3 degrees under)")
	var deep := RealSky.twilight_fill(-0.13, 12.0)
	check(deep > 4.0 and deep < 9.0, "about half half an hour after it, coming down with the sky (%.1f)" % deep)
	check(is_equal_approx(RealSky.twilight_fill(-0.21, 12.0), 1.0), "none at the twilight's end (12 under): the walls drew brighter than the sky")
	check(is_equal_approx(RealSky.twilight_fill(-0.35, 12.0), 1.0), "the night's own fill is as it was")
	check(is_equal_approx(RealSky.twilight_fill(-0.1, 1.0), 1.0), "off at 1")
	check(float(RealSky.load_config().sky.twilight_fill) > 1.5, "the game's dusk has it (%s)" % RealSky.load_config().sky.twilight_fill)
	# (#2163, the low sun: from 8 degrees up the fill was six times the sky's own with the sun 4 degrees up, and the
	# sun's long shadows on the road drowned in it)
	var from := float(RealSky.load_config().sky.twilight_fill_from)
	check(from > 0.0 and from <= 0.14, "the game's comes in with the sun under 8 degrees (%.3f)" % from)
	check(is_equal_approx(RealSky.twilight_fill(from, 12.0, from), 1.0), "none where it starts")
	check(is_equal_approx(RealSky.twilight_fill(0.0, 12.0, from), 12.0), "all of it with the sun on the horizon, wherever it starts")
	check(RealSky.twilight_fill(0.07, 12.0, 0.035) < RealSky.twilight_fill(0.07, 12.0, 0.14), "a later start leaves the last sun its shadows")


func test_the_low_sun_has_dust_in_the_air() -> void:
	# (#2163, the bible's rules 6 and 9; the street's second critic: no dust into a low sun, the evening as the dawn)
	check(is_equal_approx(RealSky.low_sun_dust(0.07, 19.0, 0.4), 1.0), "all of it with the sun 4 degrees up of an evening")
	check(is_equal_approx(RealSky.low_sun_dust(0.07, 5.1, 0.4), 0.4), "the dawn's share of it at dawn: the night has laid the day's dust")
	check(is_equal_approx(RealSky.low_sun_dust(0.5, 16.0, 0.4), 0.0), "none with the sun high")
	check(is_equal_approx(RealSky.low_sun_dust(0.29, 17.0, 0.4), 0.0), "none at five, the sun 17 degrees up: the day's air is clear to the hills (#2301)")
	check(is_equal_approx(RealSky.low_sun_dust(-0.12, 20.0, 0.4), 0.0), "none once the sun is 6 degrees under: nothing lights it")
	var golden := RealSky.low_sun_dust(0.165, 18.5, 0.4)
	check(golden > 0.5 and golden < 1.0, "most of it in the golden hour (%.2f)" % golden)
	check(RealSky.low_sun_dust(0.0, 19.4, 0.4) > RealSky.low_sun_dust(-0.05, 19.6, 0.4), "going as the sun goes under")
	var light: Dictionary = RealSky.load_config().light
	check(float(light.dust_low_sun) > 0.0 and float(light.dust_low_sun) < 0.01, "the game has it, and a street is still seen through it (%s a metre)" % light.dust_low_sun)
	check(float(light.dust_dawn) < 1.0, "and its dawn is clearer than its evening (%s)" % light.dust_dawn)


func test_the_first_stars_out_are_the_brightest() -> void:
	# (#2163, the street's second critic: too many stars half an hour after sunset)
	check(is_equal_approx(RealSky.stars_out(1.0, 2.0), 1.0), "all of them in the dark")
	check(is_equal_approx(RealSky.stars_out(0.0, 2.0), 0.0), "none before the first")
	check(RealSky.stars_out(0.3, 2.0) < 0.12, "a tenth of them with a third of their light out (%.2f)" % RealSky.stars_out(0.3, 2.0))
	check(is_equal_approx(RealSky.stars_out(0.3, 1.0), 0.3), "at 1, with their light")
	check(float(RealSky.load_config().sky.stars_few) > 1.0, "the game's come out the brightest first (%s)" % RealSky.load_config().sky.stars_few)
	var shader := FileAccess.get_file_as_string("res://src/render/real_sky.gdshader")
	check(shader.contains("uniform float star_out"), "the sky's shader is told how many")


func test_the_stars_wait_for_the_dark() -> void:
	var sky: Dictionary = RealSky.load_config().sky
	var first := float(sky.stars_first)
	var all := float(sky.stars_all)
	check(is_equal_approx(RealSky.star_fade(-0.052, first, all), 0.0), "none with the sun 3 degrees under (a bright dusk sky)")
	var some := RealSky.star_fade(-0.13, first, all)
	check(some > 0.0 and some < 0.3, "the first few half an hour after sunset (%.2f)" % some)
	check(is_equal_approx(RealSky.star_fade(-0.26, first, all), 1.0), "all of them by the twilight's end")
	check(is_equal_approx(RealSky.star_fade(-0.1, -0.03, -0.2), 1.0 - smoothstep(-0.2, -0.03, -0.1)), "the old fade with the old numbers")


func test_the_far_lands_haze_is_by_bearing() -> void:
	# (#2163, the bible's rule 9: a turquoise peak away from the dawn sun, a teal band under it)
	check(is_equal_approx(RealSky.haze_even(0.5), 0.0), "by day the air scatters in the short waves first (blue hills)")
	check(is_equal_approx(RealSky.haze_even(0.0), 1.0), "with the sun on the horizon it takes the horizon's colour evenly")
	check(is_equal_approx(RealSky.haze_even(-0.2), 1.0), "and under it")
	var mid := RealSky.haze_even(0.07)
	check(mid > 0.5 and mid < 1.0, "most of the way with the sun 4 degrees up (%.2f)" % mid)
	var code := FileAccess.get_file_as_string("res://src/render/far_land.gdshader")
	for u: String in ["haze_sun", "sun_bearing", "haze_even"]:
		check(code.contains("uniform") and code.contains(u), "the far land's shader takes %s" % u)


func test_the_moon_by_date() -> void:
	check(absf(SkyModel.moon_phase(1, 12.0) - 0.5) < 0.001, "day 1 at noon is the full moon (every shot so far)")
	check(absf(SkyModel.moon_hour_lag(SkyModel.moon_phase(1, 12.0))) < 0.05, "and it rides where it always did")
	var quarter := SkyModel.moon_phase(1 + 7, 12.0)
	check(quarter > 0.7 and quarter < 0.8, "a week on, the last quarter (%.2f)" % quarter)
	check(SkyModel.moon_brightness(0.5) > 0.99, "full is full")
	var q := SkyModel.moon_brightness(0.75)
	check(q > 0.06 and q < 0.15, "a quarter moon gives about a tenth of full's light (Allen: %.3f)" % q)
	check(SkyModel.moon_brightness(0.0) < 0.001, "new gives none")
	var md := Vector3(0.0, 0.5, 0.86).normalized()
	var sd := Vector3(0.3, -0.6, -0.7).normalized()
	check(SkyModel.moon_lit_from(md, sd, 0.5).dot(-md) > 0.999, "full: lit from behind the eye")
	var lit := SkyModel.moon_lit_from(md, sd, 0.75)
	check(absf(lit.dot(md)) < 0.05, "a quarter: lit from the side")


func test_the_stars_turn_round_the_pole() -> void:
	var pole := SkyModel.pole(Vector3(0.0, 0.8, -0.6), 35.0)
	check(pole.z > 0.0 and absf(pole.y - sin(deg_to_rad(35.0))) < 1e-4, "the pole away from the noon sun, the latitude up")
	var b := SkyModel.star_basis(pole, 1, 0.0) * Vector3.RIGHT
	var c := SkyModel.star_basis(pole, 1, 6.0) * Vector3.RIGHT
	check(absf(b.angle_to(c) - deg_to_rad(90.0)) < deg_to_rad(15.0), "a quarter turn in six hours")


func test_real_sky_swaps_the_sky_and_lights_the_world() -> void:
	Settings.autosave = false
	var was := Settings.real_look
	Settings.real_look = false
	RealLook.swap_shaders(false)
	var holder := Node.new()
	add_child(holder)
	var street: Node = load("res://scenes/test_street.tscn").instantiate()
	holder.add_child(street)
	var sky := RealSky.new()
	holder.add_child(sky)
	await process_frames(3)
	var dc := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var env := dc.world_environment.environment
	var painted := env.sky.sky_material
	check(not sky.is_applied(), "off under the painted look")
	Settings.real_look = true
	await process_frames(3)
	check(sky.is_applied(), "on under the real look")
	check((env.sky.sky_material as ShaderMaterial).shader.resource_path == RealSky.SKY_SHADER, "our sky in place")
	check(street.find_child("RealClouds", true, false) != null, "the clouds drawn")
	# (each frame DayCycle's physics tick sets its own light and RealSky's _process then sets the
	# sky's over it, before the frame is drawn; a test awaiting a frame wakes between the two)
	dc.set_time(12.0)
	await process_frames(2)
	sky.update(0.0)
	var noon_e := dc.sun.light_energy
	var noon_c := dc.sun.light_color
	var noon_haze := env.fog_density
	# (a low sun by the date's own sunset, 19:24 on day 1, #1832: at 18:12 the June sun's still well up)
	dc.set_time(Calendar.sun_times(dc.day).y - 0.2)
	await process_frames(2)
	sky.update(0.0)
	var low_c := dc.sun.light_color
	check(low_c.b / low_c.r < noon_c.b / noon_c.r - 0.2, "the sun's colour from the air: warmer low (%s, noon %s)" % [low_c, noon_c])
	check(dc.sun.light_energy < noon_e, "and fainter")
	# (#2163) The low sun's dust is the street's: the fog takes the sky's colour whatever stands behind it, so in
	# a room it was a pale veil on the far wall.
	var low_haze := env.fog_density
	check(low_haze > noon_haze + 0.002, "the street's haze is dust with the sun low (%s a metre, noon %s)" % [low_haze, noon_haze])
	check(env.fog_sun_scatter > 0.0, "lit toward the sun")
	RealLook.indoors = 1.0
	sky.update(0.0)
	check(is_equal_approx(env.fog_density, noon_haze), "none of it once the eye is in a room (%s)" % env.fog_density)
	check(is_zero_approx(env.fog_sun_scatter), "nor its glow")
	RealLook.indoors = 0.0
	sky.update(0.0)
	dc.set_time(12.0)
	sky.set_coverage(1.0)
	await process_frames(2)
	sky.update(0.0)
	check(dc.sun.light_energy < noon_e * 0.3, "overcast dims the sun (%.2f of %.2f)" % [dc.sun.light_energy, noon_e])
	sky.set_coverage(0.3)
	Settings.real_look = false
	await process_frames(3)
	check(not sky.is_applied() and env.sky.sky_material == painted, "the painted sky back off")
	check(street.find_child("RealClouds", true, false) == null or not is_instance_valid(street.find_child("RealClouds", true, false))
			or street.find_child("RealClouds", true, false).is_queued_for_deletion(), "the clouds gone")
	holder.queue_free()
	await process_frames(2)
	Settings.real_look = was


## The sunlit street's light in the shade by day (#2301): what the engine makes of day_fill's three numbers is the
## sky's own share, less the fifth given up, and the thrown light whole; and with none thrown nothing is new at night.
func test_the_day_s_fill_carries_the_thrown_light() -> void:
	var thrown := Vector3(0.16, 0.15, 0.13)
	var f := RealSky.day_fill(1.0, Color(0.5, 0.6, 0.7), 1.0, thrown)
	check_near(f[0], 0.8, 0.001, "a fifth of the sky's share carries it")
	var lin := (f[1] as Color).srgb_to_linear()
	var flat := Vector3(lin.r, lin.g, lin.b) * float(f[2]) * (1.0 - float(f[0]))
	check(flat.distance_to(thrown) < 0.002, "the thrown light arrives whole (%s)" % flat)
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/looks/real_sky.json"))
	check(float(cfg.light.get("bounce_day", 0.0)) > 0.0, "it is on in the game")


func test_far_land_rises_to_the_ranges() -> void:
	var t := ValleyTerrain.main()
	if not t.is_loaded():
		check(false, "the valley's bake loads")
		return
	var fl := FarLand.new()
	fl._noises()
	var west := fl.land_height(t, -22000.0, -6000.0)  # bearing ~285, 23 km: the La Plata
	var notch := fl.land_height(t, -22000.0, 0.0)  # due west down Main Street
	var south := fl.land_height(t, 0.0, 9000.0)
	check(west > 700.0, "the La Plata stand high to the west-north-west (%.0f m)" % west)
	check(notch < west * 0.7, "the sunset notch lower due west (%.0f m)" % notch)
	check(south < 600.0, "the mesa country south stays low (%.0f m)" % south)
	check(fl.land_height(t, 0.0, 0.0) < t.height(0.0, 0.0) - 10.0, "inside the bake the ranges' mesh lies under the bake's")
	check(FarLand.bearing_window(270.0, 266.0, 274.0, 4.0) > 0.99 and FarLand.bearing_window(90.0, 266.0, 274.0, 4.0) < 0.01,
			"bearing windows wrap")
	check(FarLand.bearing_window(10.0, 335.0, 60.0, 5.0) > 0.99, "across north too")
	fl.free()


func test_far_land_paints_the_bake_back_to_front() -> void:
	var t := ValleyTerrain.main()
	if not t.is_loaded():
		return
	var fl := FarLand.new()
	fl._bake_arrays = FarLand.bake_arrays(t)
	var r := t.rect()
	fl._bake_nx = int(r.size.x / FarLand.BAKE_STEP) + 1
	fl._bake_nz = int(r.size.y / FarLand.BAKE_STEP) + 1
	fl._bake_mesh = ArrayMesh.new()
	var at := Vector3(1120.0, 0.0, 180.0)
	fl._sort_bake(at)
	var arrays := fl._bake_mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var first := Vector2(v[idx[0]].x - at.x, v[idx[0]].z - at.z).length()
	var last := Vector2(v[idx[idx.size() - 6]].x - at.x, v[idx[idx.size() - 6]].z - at.z).length()
	check(first > 2000.0 and last < 60.0, "the far quads first (%.0f m), the nearest last (%.0f m)" % [first, last])
	check(fl.sort_ms < 400.0, "sorted in %.0f ms" % fl.sort_ms)
	fl.free()


func test_far_land_is_coloured_below_the_snow() -> void:
	var t := ValleyTerrain.main()
	if not t.is_loaded():
		return
	var fl := FarLand.new()
	var mesh := fl.ring_mesh(t)
	var arrays := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var low := Color(0, 0, 0)
	var n := 0
	var white := 0
	for k in range(0, v.size(), 37):
		if v[k].y < 600.0:
			low += c[k]
			n += 1
			if c[k].r > 0.85 and c[k].g > 0.85:
				white += 1
	low /= maxf(n, 1)
	print("far land low colour %s over %d, white %d" % [low, n, white])
	check(low.r < 0.7 and white < n / 20, "below the snow line it's desert and timber (mean %s, %d of %d white)" % [low, white, n])
	fl.free()
