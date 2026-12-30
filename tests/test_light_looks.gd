extends TestCase
## The light pass's looks (issue #318): the grade's lookup leaves colours alone at strength 0, pulls
## oranges toward grey more than blues, cools the shadows and warms the light; each look file sets
## only addresses LookPreset knows; 8 cycles today / A / B / C and today puts back what it read.


func test_the_grade() -> void:
	var off := LightGrade.DEFAULTS.duplicate()
	var c := Color(0.8, 0.45, 0.2)
	check(LightGrade.grade(c, off).is_equal_approx(c), "strength 0 leaves a colour alone")
	var d := LightGrade.DEFAULTS.duplicate()
	d.strength = 1.0
	d.orange_pull = 0.5
	var orange := LightGrade.grade(Color(0.8, 0.45, 0.2), d)
	var blue := LightGrade.grade(Color(0.2, 0.4, 0.8), d)
	check(orange.s < 0.75 * Color(0.8, 0.45, 0.2).s, "an orange pulled toward grey (%.2f)" % orange.s)
	check(blue.s > 0.95 * Color(0.2, 0.4, 0.8).s, "a blue left (%.2f)" % blue.s)
	d.orange_pull = 0.0
	d.shadow_amount = 1.0
	d.highlight_amount = 1.0
	var shade := LightGrade.grade(Color(0.12, 0.12, 0.12), d)
	var light := LightGrade.grade(Color(0.9, 0.9, 0.9), d)
	check(shade.b > shade.r, "the shadows cool")
	check(light.r > light.b, "the light warm")
	var lut := LightGrade.build(d)
	check_eq(lut.get_width(), LightGrade.SIZE, "a %d-cube lookup" % LightGrade.SIZE)


## The film grain is noise however long the game has run (#2163: its float hash ran out of bits as the shader's
## TIME grew: vertical stripes 9.7 pixels apart from about 15 seconds after the game started, one flat value from a
## minute, which darkened the mid tones by the grain's strength). LightFinish.grain_noise is the shader's hash.
func test_the_grain_is_noise_whatever_the_clock_says() -> void:
	var side := 160
	var last := PackedFloat64Array()
	for frame: int in [0, 1, 24 * 20, 24 * 60, 24 * 3600 - 1]:
		var v := PackedFloat64Array()
		v.resize(side * side)
		var sum := 0.0
		var sq := 0.0
		var cols := PackedFloat64Array()
		cols.resize(side)
		var rows := PackedFloat64Array()
		rows.resize(side)
		var seen := {}
		for y in side:
			for x in side:
				var n := LightFinish.grain_noise(x + 400, y + 300, frame)
				v[y * side + x] = n
				sum += n
				sq += n * n
				cols[x] += n / side
				rows[y] += n / side
				seen[n] = true
		var count := float(side * side)
		var mean := sum / count
		var sd := sqrt(sq / count - mean * mean)
		var col_sd := 0.0
		var row_sd := 0.0
		for i in side:
			col_sd += pow(cols[i] - mean, 2.0) / side
			row_sd += pow(rows[i] - mean, 2.0) / side
		# Beside its neighbour to the right, the one below, and itself a frame before.
		var right := 0.0
		var below := 0.0
		var before := 0.0
		for y in side - 1:
			for x in side - 1:
				var d := v[y * side + x] - mean
				right += d * (v[y * side + x + 1] - mean)
				below += d * (v[(y + 1) * side + x] - mean)
				if not last.is_empty():
					before += d * (last[y * side + x] - 0.5)
		var pairs := float((side - 1) * (side - 1)) * sd * sd
		print("  frame %d: mean %.4f, spread %.4f, columns %.4f, rows %.4f, beside %.4f, below %.4f, the frame before %.4f, %d values" % [
				frame, mean, sd, sqrt(col_sd), sqrt(row_sd), right / pairs, below / pairs, before / pairs, seen.size()])
		check(absf(mean - 0.5) < 0.01 and absf(sd - 0.2887) < 0.01, "frame %d: even over 0..1 (mean %.3f, spread %.3f)" % [frame, mean, sd])
		# (Even noise's column means spread 0.2887 / sqrt(160) = 0.023; stripes spread ten times that.)
		check(sqrt(col_sd) < 0.04 and sqrt(row_sd) < 0.04, "frame %d: no stripes (columns %.3f, rows %.3f)" % [frame, sqrt(col_sd), sqrt(row_sd)])
		check(absf(right / pairs) < 0.03 and absf(below / pairs) < 0.03 and absf(before / pairs) < 0.03,
				"frame %d: nothing of its neighbour or of the frame before in a pixel" % frame)
		check(seen.size() > int(count * 0.99), "frame %d: every pixel its own value (%d of %d)" % [frame, seen.size(), int(count)])
		last = v
	# The shader carries the same hash, and not the float one.
	var code: String = LightFinish.SHADER.code
	for part: String in ["2654435769u", "3144134277u", "3084996963u", "h ^= h >> 15u", "h ^= h >> 13u", "h ^= h >> 16u", "16777216.0"]:
		check(code.contains(part), "the shader's grain_noise has `%s`" % part)
	check(not code.contains("443.897"), "the float hash is gone from the shader")
	check(LightFinish.DEFAULTS.has("mid_dip") and code.contains("uniform float mid_dip"), "the mid tones' dip is a dial of its own")


func test_each_look_sets_known_addresses() -> void:
	var groups := ["day", "sky", "ground", "env", "grade", "finish", "lamps", "building", "global"]
	for f: String in LightLooks.FILES:
		var preset := LookPreset.load_file(f)
		check(not preset.is_empty(), "%s reads" % f)
		for a: String in preset.get("values", {}):
			check(a.get_slice(".", 0) in groups, "%s: %s is a look address" % [f, a])
			var key := a.get_slice(".", 1)
			if a.begins_with("grade."):
				check(LightGrade.DEFAULTS.has(key), "%s: grade.%s is a dial" % [f, key])
			elif a.begins_with("finish."):
				check(LightFinish.DEFAULTS.has(key), "%s: finish.%s is a dial" % [f, key])
			elif a.begins_with("day."):
				check(key in DayCycleConfig.new(), "%s: day.%s is in DayCycleConfig" % [f, key])


func test_the_key_cycles_and_today_puts_back() -> void:
	check(InputMap.has_action(&"light_look"), "8 is bound")
	# The painted look's light (the real look's own is test_the_real_look_has_its_own_light).
	var was_real := Settings.real_look
	Settings.real_look = false
	# A test that ran the main scene leaves the game's light in the statics: start from none.
	LightGrade.dials = LightGrade.DEFAULTS.duplicate()
	LightFinish.dials = LightFinish.DEFAULTS.duplicate()
	LookPreset.defaults.clear()
	var street: Node3D = load("res://scenes/test_street.tscn").instantiate()
	street.get_node(^"TownLife").set(&"gang_arrives", 99999.0)
	add_child(street)
	await physics_frames(3)
	var before: float = LookPreset.get_value(get_tree(), "day.exposure_day")
	LightLooks.pick(get_tree(), 3)
	var b := LookPreset.load_file(LightLooks.FILES[1])
	check_near(LookPreset.get_value(get_tree(), "day.exposure_day"), b.values["day.exposure_day"], 0.001, "B's noon exposure")
	check_near(LightGrade.dials.strength, b.values["grade.strength"], 0.001, "B's grade")
	check(LookPreset.environment(get_tree()).adjustment_enabled, "the grade on the environment")
	LightLooks.pick(get_tree(), 1)
	check_near(LookPreset.get_value(get_tree(), "day.exposure_day"), before, 0.001, "today's exposure back")
	check_eq(LightGrade.dials.strength, 0.0, "no grade")
	check(not LookPreset.environment(get_tree()).adjustment_enabled, "the environment's adjustment off again")
	# The game's light (Sean, #321): B by day, C at night, blended as the sun goes down.
	var c := LookPreset.load_file(LightLooks.FILES[2])
	var clock := street.get_node(^"DayCycle") as DayCycle
	clock.set_time(12.0)
	LightLooks.pick(get_tree(), 0)
	check_eq(LightLooks.night_share(get_tree()), 0.0, "noon is all day")
	check_near(LookPreset.get_value(get_tree(), "lamps.saloon_hanging.energy"), b.values["lamps.saloon_hanging.energy"], 0.001, "noon: B's dials")
	clock.set_time(21.5)
	check_eq(LightLooks.night_share(get_tree()), 1.0, "21:30 is all night")
	LightLooks.blend(get_tree(), LightLooks.night_share(get_tree()))
	check_near(LookPreset.get_value(get_tree(), "lamps.saloon_hanging.energy"), c.values["lamps.saloon_hanging.energy"], 0.001, "night: C's")
	# The game's own night over C's (light pass round 3, #412): its night_values win.
	var night_values: Dictionary = LookPreset.load_file(LightLooks.GAME).get("night_values", {})
	check_near(LookPreset.get_value(get_tree(), "grade.contrast"), night_values.get("grade.contrast", c.values["grade.contrast"]), 0.001, "and the night's grade")
	check_near(LookPreset.get_value(get_tree(), "grade.shadow_amount"), c.values["grade.shadow_amount"], 0.001, "C's where the game's night doesn't say")
	var mid: float = LightLooks.mix(b.values["day.exposure_day"], c.values["day.exposure_day"], 0.5)
	LightLooks.blend(get_tree(), 0.5)
	check_near(LookPreset.get_value(get_tree(), "day.exposure_day"), mid, 0.001, "half way down, half each")
	check_eq(LookPreset.get_value(get_tree(), "sky.cloud_scale"), b.values["sky.cloud_scale"], "the sky's dials stay day's")
	# The game's own low sun over B's (light pass round 4): day's at every share.
	var day_values: Dictionary = LookPreset.load_file(LightLooks.GAME).get("day_values", {})
	check(day_values.has("day.ambient_low_sun"), "the game's low sun sets the golden hour's fill")
	check_near(LookPreset.get_value(get_tree(), "day.ambient_low_sun"), day_values["day.ambient_low_sun"], 0.001, "the low sun's dials stay day's")
	check("day.ambient_low_sun" in LightLooks.addresses(), "and today's puts them back")
	LightLooks.pick(get_tree(), 1)
	LightLooks.current = 0
	street.free()
	LookPreset.defaults.clear()
	Settings.real_look = was_real
	await process_frames(1)


## The real look's own light (docs/briefs/red-dead.md R1): config/looks/real_light.json goes over
## the game's night and day only while Settings.real_look is on; the painted look's numbers stay.
func test_the_real_look_has_its_own_light() -> void:
	var real := LookPreset.load_file(LightLooks.REAL)
	var real_night: Dictionary = real.get("night_values", {})
	check(not real_night.is_empty(), "the real look's night reads")
	var groups := ["day", "sky", "ground", "env", "grade", "finish", "lamps", "building", "global", "room", "real"]
	for a: String in real_night.keys() + (real.get("day_values", {}) as Dictionary).keys():
		check(a.get_slice(".", 0) in groups, "real_light.json: %s is a look address" % a)
		check(a in LightLooks.addresses(), "and today's puts %s back" % a)
	LightGrade.dials = LightGrade.DEFAULTS.duplicate()
	LightFinish.dials = LightFinish.DEFAULTS.duplicate()
	LookPreset.defaults.clear()
	var was := Settings.real_look
	var was_grade := Settings.period_grade
	Settings.period_grade = ""  # the real light alone (grade A lays its own fill over it)
	var street: Node3D = load("res://scenes/test_street.tscn").instantiate()
	street.get_node(^"TownLife").set(&"gang_arrives", 99999.0)
	add_child(street)
	await physics_frames(3)
	(street.get_node(^"DayCycle") as DayCycle).set_time(21.5)
	var game_night: Dictionary = LookPreset.load_file(LightLooks.GAME).get("night_values", {})
	const A := "building.saloon.night_ambient"
	check(real_night.has(A) and game_night.has(A), "both say the saloon's night fill")
	Settings.real_look = false
	LightLooks.pick(get_tree(), 0)
	check_near(LookPreset.get_value(get_tree(), A), game_night[A], 0.001, "painted: light pass round 3's fill")
	Settings.real_look = true
	LightLooks.pick(get_tree(), 0)
	check_near(LookPreset.get_value(get_tree(), A), real_night[A], 0.001, "real: its own")
	Settings.real_look = false
	LightLooks.pick(get_tree(), 0)
	check_near(LookPreset.get_value(get_tree(), A), game_night[A], 0.001, "painted again: put back")
	Settings.real_look = was
	Settings.period_grade = was_grade
	LightLooks.pick(get_tree(), 1)
	LightLooks.current = 0
	street.free()
	LookPreset.defaults.clear()
	await process_frames(1)


## #491: the dusk blend stalled the game ~160 ms at Sean's each step (every ~2.4 s): each of its
## dials searched the whole tree for the lamps and buildings, and each grade step built a lookup.
## Now they're found by their groups and every step's lookup is built when the look is picked.
func test_the_dusk_blend_is_quick() -> void:
	LightGrade.dials = LightGrade.DEFAULTS.duplicate()
	LightFinish.dials = LightFinish.DEFAULTS.duplicate()
	LookPreset.defaults.clear()
	var street: Node3D = load("res://scenes/test_street.tscn").instantiate()
	street.get_node(^"TownLife").set(&"gang_arrives", 99999.0)
	add_child(street)
	await physics_frames(3)
	var tree := get_tree()
	# The groups find what the tree's search found.
	var searched := tree.root.find_children("*", "OilLamp", true, false)
	check(not searched.is_empty(), "the street has lamps")
	check_eq(LookPreset._lamps(tree, "all").size(), searched.size(), "every lamp by its group")
	check_eq(LookPreset._clock(tree), tree.root.find_child("DayCycle", true, false), "the clock by its group")
	for n in tree.root.find_children("*", "FalseFrontBuilding", true, false):
		check_eq(LookPreset._building(tree, String(n.get(&"structure_id"))), n, "%s by its group" % n.get(&"structure_id"))
	LightLooks.pick(tree, 0)
	var built := LightGrade._cache.size()
	var steps := LightLooks.grade_steps()
	var worst := 0.0
	for i in steps + 1:
		var lut_before := LightGrade._lut
		var t0 := Time.get_ticks_usec()
		LightLooks.blend(tree, float(i) / steps)
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		check_eq(LightGrade._cache.size(), built, "step %d: its lookup was built at the pick" % i)
		if i > 0:
			check(LightGrade._lut != lut_before, "step %d: a lookup of its own" % i)
	# Was ~360 ms here; ~3-5 now. Generous for a busy runner.
	check(worst < 60.0, "a blend step takes %.1f ms" % worst)
	LightLooks.pick(tree, 1)
	LightLooks.current = 0
	street.free()
	LookPreset.defaults.clear()
	await process_frames(1)


## The real look's exposure (#641, Sean 2026-11-08: daytime washed out under a high sun): R0's x1.4
## kept for the night, lower by day for the whole scene, blended by the sun between.
func test_the_real_looks_exposure_is_lower_by_day() -> void:
	var real := LookPreset.load_file(LightLooks.REAL)
	var day: float = (real.get("day_values", {}) as Dictionary).get("real.exposure", -1.0)
	var night: float = (real.get("night_values", {}) as Dictionary).get("real.exposure", -1.0)
	check(day >= 1.0 and day <= 1.1, "by day x1.0-1.1 (%.2f)" % day)
	check_near(night, 1.4, 0.001, "at night R0's x1.4: the saloon unchanged")
	var was := Settings.real_look
	Settings.real_look = true
	check_near(LightLooks.blended(get_tree(), 0.0, "real.")["real.exposure"], day, 0.001, "noon")
	var dusk: float = LightLooks.blended(get_tree(), 0.5, "real.")["real.exposure"]
	check(dusk > day and dusk < night, "between at dusk (%.2f)" % dusk)
	check_near(LightLooks.blended(get_tree(), 1.0, "real.")["real.exposure"], night, 0.001, "night")
	Settings.real_look = false
	check(not LightLooks.blended(get_tree(), 0.0, "real.").has("real.exposure"), "the painted look doesn't set it")
	Settings.real_look = was


## The period grades (#1746): the new dials leave a colour alone at their "off" values; a lifted
## black leans to its tint; the white rolls off smoothly to paper and never turns down; blues greyed.
func test_the_period_grade_dials() -> void:
	var d := LightGrade.DEFAULTS.duplicate()
	d.strength = 1.0
	for c: Color in [Color(0.02, 0.03, 0.05), Color(0.5, 0.4, 0.3), Color(0.95, 0.97, 0.99)]:
		check(LightGrade.grade(c, d).is_equal_approx(c), "the new dials off leave %s alone" % c)
	d.black = 0.04
	d.black_tint = Color(1.0, 0.85, 0.7)
	var black := LightGrade.grade(Color.BLACK, d)
	check(black.r > black.g and black.g > black.b, "a lifted black is brown, not grey (%s)" % black)
	check(black.r < 0.07, "and lifted only a touch (%.3f)" % black.r)
	d.black = 0.0
	d.white = 0.92
	d.white_knee = 0.75
	check_near(LightGrade.grade(Color.WHITE, d).r, 0.92, 0.01, "white reaches paper, not 1")
	check_near(LightGrade.grade(Color(0.5, 0.5, 0.5), d).r, 0.5, 0.001, "mid grey untouched")
	var last := 0.0
	for i in 101:
		var y := LightGrade.grade(Color(i / 100.0, i / 100.0, i / 100.0), d).r
		check(y >= last - 0.0001, "the shoulder never turns down (%d)" % i)
		last = y
	d.white = 1.0
	d.blue_pull = 0.6
	var sky := Color(0.35, 0.55, 0.9)
	check(LightGrade.grade(sky, d).s < 0.7 * sky.s, "a screen blue greyed")
	d.blue_tint = Color(0.88, 0.98, 1.14)
	var aged := LightGrade.grade(sky, d)
	check(aged.b > aged.r and aged.s < 0.7 * sky.s, "pulled toward a pale aged blue, not grey (%s)" % aged)
	d.blue_lift = 0.3
	check(LightGrade.grade(sky, d).v > aged.v, "and paler with blue_lift")
	d.blue_tint = Color.WHITE
	d.blue_lift = 0.0
	var wood := Color(0.6, 0.4, 0.25)
	check(LightGrade.grade(wood, d).is_equal_approx(wood), "the wood's colour kept")


## Grade A dialled back (#1801): the orange pull strong in the shade and mids and A's own in the
## highlights (orange_pull_hi), reaching a dark red-brown's low chroma (orange_chroma); unset, as before.
func test_the_orange_pull_spares_the_highlights() -> void:
	var d := LightGrade.DEFAULTS.duplicate()
	d.strength = 1.0
	d.orange_pull = 0.6
	var dark := Color(0.16, 0.07, 0.045)  # the bar room's shade (hue ~13)
	var lamp := Color(0.98, 0.78, 0.5)  # a lamp's gold on the wall
	var before_lamp := LightGrade.grade(lamp, d)
	d.orange_pull_hi = 0.6
	check(LightGrade.grade(lamp, d).is_equal_approx(before_lamp), "orange_pull_hi at the pull's own: no change")
	d.orange_pull_hi = 0.1
	var kept := LightGrade.grade(lamp, d)
	check(kept.r - kept.b > before_lamp.r - before_lamp.b + 0.05, "the highlights keep their gold")
	var chroma := func(c: Color) -> float: return c.r - c.b
	var weak: float = chroma.call(LightGrade.grade(dark, d))
	d.orange_hue = 18.0
	d.orange_chroma = 0.1
	var strong: float = chroma.call(LightGrade.grade(dark, d))
	check(strong < weak * 0.75, "a dark red-brown pulled once the hue and chroma reach it (%.3f -> %.3f)" % [weak, strong])
	var soft := LookPreset.load_file(LightLooks.grade_path("remington_soft"))
	var a := LookPreset.load_file(LightLooks.grade_path("remington"))
	check(float(soft.night_values["grade.black"]) < float(a.night_values["grade.black"]), "the dialled-back A's black lift lower")
	check(float(soft.night_values["grade.shadow_amount"]) < float(a.night_values["grade.shadow_amount"]), "and its shade less orange")


## A flame's own orange, stronger than any lit wood's, is left alone (#2166: pulled, a fire went grey-mauve); lit
## pine, a man's face and the bar room's shade are graded just as they were.
func test_the_grade_spares_a_flames_orange() -> void:
	var file := LookPreset.load_file(LightLooks.grade_path("remington_soft"))
	for part in ["day_values", "night_values"]:
		var d := LightGrade.DEFAULTS.duplicate()
		for from: Dictionary in [file["values"], file[part]]:
			for a: String in from:
				if a.begins_with("grade."):
					d[a.trim_prefix("grade.")] = Color(from[a][0], from[a][1], from[a][2]) if from[a] is Array else from[a]
		var was := d.duplicate()
		was.orange_keep = 0.0
		var flame := Color(0.92, 0.42, 0.06)
		var kept := LightGrade.grade(flame, d)
		var pulled := LightGrade.grade(flame, was)
		check(kept.s > 0.8 and kept.s > pulled.s + 0.1, "%s: a flame stays orange (%.2f, was %.2f)" % [part, kept.s, pulled.s])
		for c: Color in [Color(0.62, 0.4, 0.2), Color(0.8, 0.58, 0.42), Color(0.16, 0.07, 0.045), Color(0.98, 0.78, 0.5)]:
			check(LightGrade.grade(c, d).is_equal_approx(LightGrade.grade(c, was)), "%s: %s as it was" % [part, c])


## Each period grade's file sets only addresses LookPreset knows, every one put back by today's,
## and the default is the look bible's day rule (#2301).
func test_the_period_grade_files() -> void:
	check_eq(Settings.DEFAULT_PERIOD_GRADE, "daylight", "true daylight by day (Sean, #2301: realism first)")
	var day := LookPreset.load_file(LightLooks.grade_path("daylight"))
	var soft := LookPreset.load_file(LightLooks.grade_path("remington_soft"))
	check_eq(day.night_values, soft.night_values, "its night is the one Sean approved (#1804), to the number")
	check_eq(day.values, soft.values, "and so are the values both ends share")
	var groups := ["grade", "finish", "building", "room", "lamps", "real", "day", "env"]
	var all := LightLooks.addresses()
	for g: String in LightLooks.GRADES:
		var f := LookPreset.load_file(LightLooks.grade_path(g))
		check(not f.is_empty(), "grade_%s.json reads" % g)
		for part in ["values", "day_values", "night_values"]:
			for a: String in f.get(part, {}):
				check(a.get_slice(".", 0) in groups, "%s: %s is a look address" % [g, a])
				check(a in all, "and today's puts %s back" % a)
				var key := a.get_slice(".", 1)
				if a.begins_with("grade."):
					check(LightGrade.DEFAULTS.has(key), "%s: grade.%s is a dial" % [g, key])
				elif a.begins_with("finish."):
					check(LightFinish.DEFAULTS.has(key), "%s: finish.%s is a dial" % [g, key])


## A period grade picked under the real look reaches the grade's dials and the street's lookup, by
## day and by night, and none puts the game's back (#1746).
func test_a_period_grade_is_laid_over_the_real_light() -> void:
	LightGrade.dials = LightGrade.DEFAULTS.duplicate()
	LightFinish.dials = LightFinish.DEFAULTS.duplicate()
	LookPreset.defaults.clear()
	var was := Settings.real_look
	var was_grade := Settings.period_grade
	var street: Node3D = load("res://scenes/test_street.tscn").instantiate()
	street.get_node(^"TownLife").set(&"gang_arrives", 99999.0)
	add_child(street)
	await physics_frames(3)
	Settings.real_look = true
	var albumen := LookPreset.load_file(LightLooks.grade_path("albumen"))
	for hour in [12.0, 21.5]:
		(street.get_node(^"DayCycle") as DayCycle).set_time(hour)
		Settings.period_grade = ""
		LightLooks.pick(get_tree(), 0)
		var before := float(LightGrade.dials.saturation)
		Settings.period_grade = "albumen"
		LightLooks.pick(get_tree(), 0)
		check_near(float(LightGrade.dials.saturation), float(albumen.values["grade.saturation"]), 0.01,
				"%d h: the grade's saturation (%.2f before)" % [hour, before])
		check_near(float(LightGrade.dials.white), float(albumen.values["grade.white"]), 0.01, "and its paper white")
		var env := LookPreset.environment(get_tree())
		check(env == null or env.adjustment_enabled, "the street's lookup on")
		Settings.period_grade = ""
		LightLooks.pick(get_tree(), 0)
		check_near(float(LightGrade.dials.saturation), before, 0.01, "none: the game's back")
		check_near(float(LightGrade.dials.white), 1.0, 0.001, "and no paper white")
	Settings.real_look = was
	Settings.period_grade = was_grade
	LightLooks.pick(get_tree(), 1)
	LightLooks.current = 0
	street.free()
	LookPreset.defaults.clear()
	await process_frames(1)
