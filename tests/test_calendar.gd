extends TestCase
## The story's calendar (#1832; docs/story/CALENDAR.md plan B, Sean on #2085): day 1 is Saturday 24
## June 1882, a payday; the real 1882 moon and sun over the valley (config/calendar.json's `sky`,
## tools/calendar_sky.py); every Saturday a payday, Payday Night on Thursday 13 July in the new
## moon's dark, the Fourth on day 11. The clock's sky follows it; the people's sight takes the moon.

var clock: DayCycle


func before_each() -> void:
	clock = DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	add_child(clock)
	clock.set_physics_process(false)


func after_each() -> void:
	clock.queue_free()
	await process_frames(1)


func test_day_one_is_saturday_the_24th_of_june_1882() -> void:
	var d := Calendar.date_of(1)
	check_eq([int(d.year), int(d.month), int(d.day)], [1882, 6, 24], "day 1's date")
	check_eq(Calendar.weekday_name(1), "Saturday", "a Saturday")
	check_eq(Calendar.weekday_name(2), "Sunday", "day 2 a Sunday (the sheriff dies; church at ten)")
	check_eq(Calendar.weekday_name(3), "Monday", "day 3 the funeral's Monday")
	check_eq(Calendar.date_text(8), "Saturday, the 1st of July", "day 8 the 1st of July")
	check_eq(Calendar.iso(39), "1882-08-01", "into August")
	check_eq(Calendar.day_of("1882-07-13"), 20, "13 July is day 20")
	check_eq(Calendar.date_text(1), "Saturday, the 24th of June", "the notebook's head")
	check_eq(Calendar.short_date(2), "Sunday the 25th", "an entry's day")
	check_eq(Calendar.ordinal(22), "22nd", "22nd")
	check_eq(Calendar.ordinal(13), "13th", "13th")


func test_every_saturday_is_a_payday_and_payday_night_is_thursday_the_13th() -> void:
	for d in range(1, 120):
		check_eq(Calendar.is_payday(d), Calendar.weekday(d) == 6 or d == 20, "day %d (%s) payday" % [d, Calendar.iso(d)])
	check_eq(String(Calendar.fixed_day(20).get("id", "")), "payday_night", "Payday Night on day 20")
	check_eq(Calendar.weekday_name(20), "Thursday", "a Thursday (the pay on Thursday's train)")


func test_day_eleven_is_the_fourth() -> void:
	check_eq(Calendar.iso(11), "1882-07-04", "day 11's date")
	check_eq(Calendar.weekday_name(11), "Tuesday", "a Tuesday")
	check_eq(String(Calendar.fixed_day(11).get("id", "")), "fourth", "the town's holiday")


func test_the_first_night_a_half_moon_up_till_twenty_five_past_midnight() -> void:
	var p := Calendar.moon_phase(Calendar.at(1, 22.0))
	check(p > 0.25 and p < 0.32, "a waxing moon just past its first quarter at No Law's 22:00 (%.3f)" % p)
	check(Calendar.moon_up(Calendar.at(1, 22.0)), "up at 22:00")
	check(Calendar.moon_up(Calendar.at(2, 0.3)), "up at 00:18")
	check(not Calendar.moon_up(Calendar.at(2, 0.45)), "down by 00:27: the raid on Joe's camp in the dark")
	clock.day = 1
	clock.set_time(22.0)
	check(clock.moon_direction().y > 0.0, "the clock's moon over the horizon at 22:00")
	check(clock.moon_share() > 0.02 and clock.moon_share() < 0.3, "a half moon's light (%.3f)" % clock.moon_share())
	clock.day = 2
	clock.set_time(1.0)
	check(clock.moon_direction().y < 0.0, "and under it at 01:00")
	check_eq(clock.moon_share(), 0.0, "no moonlight then")


func test_the_sun_by_the_date() -> void:
	var s := Calendar.sun_times(1)
	check(absf(s.x - 4.67) < 0.1 and absf(s.y - 19.4) < 0.1, "day 1: up about 04:40, down about 19:24 (%s)" % s)
	var aug := Calendar.sun_times(Calendar.day_of("1882-08-24"))
	check(aug.y < s.y - 0.6 and aug.x > s.x + 0.5, "the days shorter by late August (%s)" % aug)
	clock.day = 1
	for h: float in [5.0, 12.0, 19.0]:
		clock.set_time(h)
		check(clock.is_daytime(), "day 1 %.0f:00 daylight" % h)
	for h: float in [4.4, 19.8, 23.0]:
		check(not clock.is_daytime(h), "day 1 %.1f the sun down" % h)
	# The arc's own noon at the real noon (the sun due south of the town at ~12:03 local mean time).
	check(absf(clock.sun_hour(12.05) - 12.0) < 0.05, "the arc's noon at the real one (%.3f)" % clock.sun_hour(12.05))
	clock.calendar_sky = false
	check_eq(clock.sun_hour(19.0), 19.0, "the fixed views' sky: the fixed arc's hours")
	check(not clock.is_daytime(19.0), "on which 19:00 is after sunset, as it always was")


func test_the_full_moon_payday_and_the_new_moon_s_floor() -> void:
	var full := Calendar.moon_lit(Calendar.at(8, 22.0))
	check(full > 0.97, "1 July's night: a full moon (lit %.3f)" % full)
	check(Calendar.is_payday(8), "and a payday")
	check(Calendar.moon_up(Calendar.at(8, 21.0)), "up by 21:00 (it rises 19:47)")
	for h: float in [19.0, 21.0, 22.0, 23.5]:
		var t := Calendar.at(20, h)
		check(Calendar.moon_lit(t) < 0.03, "13 July %.1f: the new moon (lit %.3f)" % [h, Calendar.moon_lit(t)])
		check(not Calendar.moon_up(t), "13 July %.1f: no moon up (it set 18:07)" % h)
	clock.day = 20
	clock.set_time(22.0)
	check_eq(clock.moon_share(), 0.0, "Payday Night: moonless")
	check_near(SightLight.night_sky_lux(), SightLight.tune().star_lux, 1e-6, "a man's sight: the stars alone")
	clock.day = 8
	clock.set_time(23.0)
	check(SightLight.night_sky_lux() > SightLight.tune().night_lux * 3.0, "under the full moon, a lighter night (%.3f lux)" % SightLight.night_sky_lux())
	clock.calendar_sky = false
	clock.set_time(23.0)
	check_eq(SightLight.night_sky_lux(), SightLight.tune().night_lux, "without the calendar, the old night")


func test_the_walk_five_weeks_on_full_moon_payday() -> void:
	var d := Calendar.day_of("1882-07-29")
	check_eq(Calendar.weekday_name(d), "Saturday", "29 July a Saturday")
	check(Calendar.is_payday(d), "a payday")
	check(Calendar.moon_lit(Calendar.at(d, 22.0)) > 0.97, "under the full moon again")


func test_the_town_s_day_kinds() -> void:
	var also := FolkDayBook.ALSO.duplicate()
	var vf := ValleyFolk.new()
	vf.data = JSON.parse_string(FileAccess.get_file_as_string(ValleyFolk.DATA))
	FolkDayBook.ALSO = (vf.data.calendar.also as Dictionary).duplicate()
	var book := FolkDayBook.new(vf)
	check_eq(String(book.day_kind(1)), "payday", "day 1: payday (No Law on payday night)")
	check_eq(String(book.day_kind(2)), "sunday", "day 2: Sunday")
	check_eq(String(book.day_kind(3)), "ordinary", "day 3: an ordinary Monday")
	check_eq(String(book.day_kind(8)), "payday", "1 July: payday")
	check_eq(String(book.day_kind(11)), "fourth", "day 11: the Fourth")
	check_eq(String(book.day_kind(20)), "payday_night", "13 July: Payday Night")
	check(FolkDayBook.kind_is("payday_night", "payday"), "Payday Night counts as a payday")
	var miner := {"day": {"ordinary": [{"from": 6.0, "do": "a"}], "payday": [{"from": 8.0, "do": "b"}]}}
	check_eq(FolkDayBook.blocks_of(miner, &"payday_night")[0].do, "b", "a man with no Payday Night list keeps his payday's")
	check_eq(FolkDayBook.blocks_of(miner, &"fourth")[0].do, "a", "and his ordinary day on the Fourth")
	vf.free()
	FolkDayBook.ALSO = also
