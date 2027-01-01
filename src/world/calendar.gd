class_name Calendar
extends RefCounted
## The story's calendar (#1832; docs/story/CALENDAR.md's plan B, Sean on #2085): the game's day 1 is
## Saturday 24 June 1882 and every day's date, weekday and fixed day follow from it; the real 1882
## sun and moon over the valley, from config/calendar.json's `sky` (tools/calendar_sky.py). The
## game counts days (DayCycle.day) and hours; this turns them into what the town and the sky know.
## A time here is "hours from day 1's midnight": (day - 1) * 24 + hour.

const PATH := "res://config/calendar.json"
## The moon's mean synodic month (days), for a time past the table's quarters.
const SYNODIC := 29.530589

static var _data := {}
static var _start_jd := 0


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		_data = JSON.parse_string(f.get_as_text()) if f else {}
		if _data == null or not (_data is Dictionary):
			_data = {}
		var s := String(_data.get("start", "1882-06-24")).split("-")
		_start_jd = _jd(int(s[0]), int(s[1]), int(s[2]))
	return _data


## The time `hour` on game day `day`, in hours from day 1's midnight.
static func at(day: int, hour: float) -> float:
	return float(day - 1) * 24.0 + hour


# --- The date ------------------------------------------------------------------------------------

## Game day `day`'s date: {year, month (1-12), day (of the month), weekday (0 Sunday .. 6 Saturday)}.
static func date_of(day: int) -> Dictionary:
	data()
	var jd := _start_jd + day - 1
	var d := _from_jd(jd)
	d["weekday"] = posmod(jd + 1, 7)
	return d


## 0 Sunday .. 6 Saturday.
static func weekday(day: int) -> int:
	data()
	return posmod(_start_jd + day - 1 + 1, 7)


static func weekday_name(day: int) -> String:
	return String((data().get("weekdays", []) as Array)[weekday(day)])


## "1882-07-04": the key of `days`.
## (The last one's kept: the town asks the same day's for every man's block, hundreds of times a second, #1326.)
static func iso(day: int) -> String:
	if day != _iso_day or _iso == "":
		var d := date_of(day)
		_iso = "%04d-%02d-%02d" % [d.year, d.month, d.day]
		_iso_day = day
	return _iso


static var _iso_day := 0
static var _iso := ""


## The game day of a date ("1882-07-13" -> 20).
static func day_of(iso_date: String) -> int:
	data()
	var s := iso_date.split("-")
	return _jd(int(s[0]), int(s[1]), int(s[2])) - _start_jd + 1


## "Saturday, the 24th of June" (the notebook's head, #1941's form).
static func date_text(day: int) -> String:
	var d := date_of(day)
	return "%s, the %s of %s" % [weekday_name(day), ordinal(int(d.day)), String((data().get("months", []) as Array)[int(d.month) - 1])]


## "Saturday the 24th" (a notebook entry's day).
static func short_date(day: int) -> String:
	return "%s the %s" % [weekday_name(day), ordinal(int(date_of(day).day))]


## "24th of June 1882".
static func long_date(day: int) -> String:
	var d := date_of(day)
	return "%s of %s %d" % [ordinal(int(d.day)), String((data().get("months", []) as Array)[int(d.month) - 1]), int(d.year)]


static func ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, suffix]


## The town's fixed day on game day `day` ({} : none): {"id", "name"} from `days`.
static func fixed_day(day: int) -> Dictionary:
	return (data().get("days", {}) as Dictionary).get(iso(day), {})


## Every Saturday is a payday (W15), and Payday Night's Thursday (the pay on Thursday's train).
static func is_payday(day: int) -> bool:
	return weekday(day) == int(data().get("payday_weekday", 6)) or String(fixed_day(day).get("id", "")) == "payday_night"


# --- The sun -------------------------------------------------------------------------------------

## Day `day`'s sunrise and sunset by the town's clock (hours), the real ones for its date.
static func sun_times(day: int) -> Vector2:
	var sky: Dictionary = data().get("sky", {})
	var r := _in_day(sky.get("sun_rise", []), day)
	var s := _in_day(sky.get("sun_set", []), day)
	return Vector2(r if not is_nan(r) else 4.7, s if not is_nan(s) else 19.4)


## Where the sun is on its day: 0 at rising, 1 at setting, 1..2 through the night to the next rising.
static func sun_arc(t: float) -> float:
	var sky: Dictionary = data().get("sky", {})
	return _arc(t, sky.get("sun_rise", []), sky.get("sun_set", []))


# --- The moon ------------------------------------------------------------------------------------

## The moon's phase at `t` (0 new, 0.25 first quarter, 0.5 full, 0.75 last quarter): the real
## quarters, the phase even between them; past the table, by the mean month from its last.
static func moon_phase(t: float) -> float:
	var q: Array = (data().get("sky", {}) as Dictionary).get("quarters", [])
	if q.is_empty():
		return 0.5
	if t < float(q[0][0]):
		return fposmod(float(q[0][1]) - (float(q[0][0]) - t) / (SYNODIC * 24.0), 1.0)
	for i in range(q.size() - 1):
		var a: Array = q[i]
		var b: Array = q[i + 1]
		if t < float(b[0]):
			var pb := float(b[1]) if float(b[1]) > float(a[1]) else float(b[1]) + 1.0
			return fposmod(lerpf(float(a[1]), pb, (t - float(a[0])) / (float(b[0]) - float(a[0]))), 1.0)
	var last: Array = q[q.size() - 1]
	return fposmod(float(last[1]) + (t - float(last[0])) / (SYNODIC * 24.0), 1.0)


## The share of the moon's face lit (0 new .. 1 full).
static func moon_lit(t: float) -> float:
	return 0.5 * (1.0 - cos(moon_phase(t) * TAU))


## Where the moon is: 0 at its rising, 1 at its setting (up between), 1..2 down till it rises again.
static func moon_arc(t: float) -> float:
	var sky: Dictionary = data().get("sky", {})
	return _arc(t, sky.get("moon_rise", []), sky.get("moon_set", []))


static func moon_up(t: float) -> bool:
	return moon_arc(t) < 1.0


# --- The workings --------------------------------------------------------------------------------

## 0..1 from the last rising to the setting after it, 1..2 from that setting to the next rising.
## Outside the table: NAN.
static func _arc(t: float, rises: Array, sets: Array) -> float:
	var ri := _last_before(rises, t)
	var si := _last_before(sets, t)
	if ri < 0 or si < 0 or ri + 1 >= rises.size() or si + 1 >= sets.size():
		return NAN
	var r := float(rises[ri])
	var s := float(sets[si])
	if r > s:  # risen since it last set: up
		var next_set := float(sets[si + 1])
		return (t - r) / (next_set - r)
	var next_rise := float(rises[ri + 1])
	return 1.0 + (t - s) / (next_rise - s)


## The index of the last entry at or before `t` (-1: none). The lists are in order.
static func _last_before(a: Array, t: float) -> int:
	var lo := 0
	var hi := a.size() - 1
	var best := -1
	while lo <= hi:
		var mid := (lo + hi) / 2
		if float(a[mid]) <= t:
			best = mid
			lo = mid + 1
		else:
			hi = mid - 1
	return best


## The event on game day `day` (its hour by the clock), NAN if none that day.
static func _in_day(a: Array, day: int) -> float:
	var from := at(day, 0.0)
	var i := _last_before(a, from + 24.0)
	if i >= 0 and float(a[i]) >= from:
		return float(a[i]) - from
	return NAN


## The Julian day number of a Gregorian date (Fliegel and Van Flandern, 1968).
static func _jd(y: int, m: int, d: int) -> int:
	var a := (14 - m) / 12
	var yy := y + 4800 - a
	var mm := m + 12 * a - 3
	return d + (153 * mm + 2) / 5 + 365 * yy + yy / 4 - yy / 100 + yy / 400 - 32045


static func _from_jd(jd: int) -> Dictionary:
	var a := jd + 32044
	var b := (4 * a + 3) / 146097
	var c := a - 146097 * b / 4
	var d := (4 * c + 3) / 1461
	var e := c - 1461 * d / 4
	var m := (5 * e + 2) / 153
	return {"day": e - (153 * m + 2) / 5 + 1, "month": m + 3 - 12 * (m / 10), "year": 100 * b + d - 4800 + m / 10}
