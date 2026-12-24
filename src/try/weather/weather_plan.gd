class_name WeatherPlan
extends RefCounted
## What the sky will do (#1825), from a seed: each storm and dust storm with its hours, its strength and
## its strikes, made in order from the first day that may have one. The weather at a moment is worked out
## from the events and the clock alone (`at`), so a night slept through, a ride or a load lands in the
## right weather with nothing to simulate; the save keeps the seed and the events.
## Times are hours from day 1's midnight: (day - 1) * 24 + hour.

const STORM := &"storm"
const DUST := &"dust"

var seed := 0
var t: WeatherTuning
## Every event so far, in the order of their hours: {id, kind, from, to, hard (0..1), night, crest (m the
## creek rises, 0 none), strikes: [hours]}.
var events: Array[Dictionary] = []
## Planned up to this day, and the next day each kind may come.
var _planned := 0
var _next_storm := 0.0
var _next_dust := 0.0
var _made := 0


func _init(from_seed := 0, tuning: WeatherTuning = null) -> void:
	seed = from_seed
	t = tuning if tuning != null else WeatherTuning.new()
	var r := _dice("first")
	_next_storm = t.first_day + floorf(r.randf_range(0.0, t.storm_gap_days.x))
	_next_dust = t.first_day + floorf(r.randf_range(1.0, t.dust_gap_days.y - 1.0))


## The dice for one thing, the same whenever it's asked.
func _dice(what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s" % [seed, what])
	return r


static func hours_of(day: int, hour: float) -> float:
	return (day - 1) * 24.0 + hour


static func day_of(hours: float) -> int:
	return int(floor(hours / 24.0)) + 1


## Plan every day up to `day`.
func plan_to(day: int) -> void:
	while _planned < day:
		_planned += 1
		var r := _dice("day:%d" % _planned)
		if _planned >= _next_storm:
			_storm(_planned, r)
			var gap := r.randf_range(t.storm_gap_days.x, t.storm_gap_days.y)
			_next_storm = _planned + maxf(gap * (t.monsoon_share if _planned >= t.monsoon_day else 1.0), 1.0)
			# (one kind a day)
			_next_dust = maxf(_next_dust, _planned + 1.0)
		elif _planned >= _next_dust:
			var h := r.randf_range(t.dust_start.x, t.dust_start.y)
			add(DUST, hours_of(_planned, h), r.randf_range(t.dust_hours.x, t.dust_hours.y), r.randf_range(0.6, 1.0))
			_next_dust = _planned + r.randf_range(t.dust_gap_days.x, t.dust_gap_days.y)


func _storm(day: int, r: RandomNumberGenerator) -> void:
	var night := r.randf() < t.night_share
	var start := t.night_start if night else t.day_start
	var long := t.night_hours if night else t.day_hours
	add(STORM, hours_of(day, r.randf_range(start.x, start.y)), r.randf_range(long.x, long.y), r.randf_range(0.25, 1.0))


## An event (the plan's, or one asked for: the bridge, a film, a test).
func add(kind: StringName, from: float, hours: float, hard: float) -> Dictionary:
	_made += 1
	var e := {"id": "%s%d" % [kind, _made], "kind": kind, "from": from, "to": from + hours, "hard": clampf(hard, 0.0, 1.0),
			"night": fposmod(from, 24.0) >= 19.0 or fposmod(from, 24.0) < 5.0, "crest": 0.0, "strikes": []}
	if kind == STORM:
		if e.hard >= t.flood_from:
			e.crest = lerpf(t.flood_adds_m.x, t.flood_adds_m.y, inverse_lerp(t.flood_from, 1.0, e.hard))
		var r := _dice("strikes:" + String(e.id))
		# None from a weak one; each somewhere in the storm's worst.
		var n := int(round(lerpf(t.town_strikes.x, t.town_strikes.y, clampf((e.hard - 0.3) / 0.5, 0.0, 1.0))))
		for i in n:
			(e.strikes as Array).append(lerpf(e.from, e.to, r.randf_range(0.25, 0.7)))
		(e.strikes as Array).sort()
	events.append(e)
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.from < b.from)
	return e


## Nothing on nor to come: only what's `add`ed after (a film's, a test's).
func clear() -> void:
	events.clear()
	_next_storm = INF
	_next_dust = INF


## One event taken out (the test key's own): the rest, and what's to come, as they were.
func remove(id: String) -> void:
	for i in events.size():
		if events[i].id == id:
			events.remove_at(i)
			return


func event(id: String) -> Dictionary:
	for e: Dictionary in events:
		if e.id == id:
			return e
	return {}


## The weather at `now`: {event (the one on, or {}), cover (the cloud over town 0..1), cell (how far it has
## built over the peaks 0..1), cell_m (its middle, metres short of town on the peaks' side, past it minus),
## rain (mm/h), wind (m/s), dust (0..1), lightning (0..1 of the hardest), wet (the ground, 0..1)}.
func at(now: float) -> Dictionary:
	plan_to(day_of(now) + 1)
	var out := {"event": {}, "cover": t.cover_clear, "cell": 0.0, "cell_m": t.starts_m, "rain": 0.0, "wind": t.wind_calm,
			"dust": 0.0, "lightning": 0.0, "wet": 0.0}
	for e: Dictionary in events:
		if now < float(e.from) - t.build_hours:
			break
		if now > float(e.to) + maxf(t.clear_hours, t.dry_hours * 5.0):
			continue
		if e.kind == DUST:
			_dust_at(e, now, out)
		else:
			_storm_at(e, now, out)
	return out


func _storm_at(e: Dictionary, now: float, out: Dictionary) -> void:
	var from := float(e.from)
	var to := float(e.to)
	var hard := float(e.hard)
	var long := to - from
	# Its share of the way through: 0 as it breaks, 1 as it's done.
	var s := (now - from) / long
	# Built over the peaks through the hours before, over the town as it breaks, off past it and thinning after.
	var build := smoothstep(from - t.build_hours, from - 0.3, now)
	var gone := smoothstep(to, to + t.clear_hours, now)
	if build * (1.0 - gone) > float(out.cell):
		out.cell = build * (1.0 - gone)
	var over := smoothstep(from - 0.7, from + 0.05, now) * (1.0 - gone)
	out.cover = maxf(out.cover, lerpf(t.cover_clear, t.cover_storm, over))
	if s > -t.build_hours / long and now < to + t.clear_hours:
		out.cell_m = lerpf(t.starts_m, 0.0, smoothstep(-0.9 / long, 0.4, s)) if s < 0.4 \
				else lerpf(0.0, -t.ends_m, clampf((s - 0.4) / 0.9, 0.0, 1.0))
	# The gust front runs ahead of the rain; the rain comes on hard, then trails off.
	var gust := smoothstep(from - 0.12, from + 0.02, now) * (1.0 - smoothstep(0.35, 1.0, s))
	out.wind = maxf(out.wind, lerpf(t.wind_calm, t.wind_storm * lerpf(0.6, 1.0, hard), gust))
	if s >= 0.0 and s <= 1.0:
		out.event = e
		var fall := smoothstep(0.0, 0.12, s) * lerpf(1.0, 0.0, smoothstep(0.45, 1.0, s))
		out.rain = maxf(out.rain, lerpf(t.rain_mm_h.x, t.rain_mm_h.y, hard) * fall)
	# Seen flickering in the cloud for a while before it's here, and after it's past.
	out.lightning = maxf(out.lightning, lerpf(0.3, 1.0, hard) * smoothstep(from - 0.8, from + 0.1 * long, now)
			* (1.0 - smoothstep(from + 0.8 * long, to + 0.6, now)))
	if s > 0.0:
		var soaked := smoothstep(0.0, 0.2, s)
		out.wet = maxf(out.wet, soaked if s <= 0.75 else exp(-(now - from - 0.75 * long) / t.dry_hours))


func _dust_at(e: Dictionary, now: float, out: Dictionary) -> void:
	var from := float(e.from)
	var to := float(e.to)
	# A wall of it, in minutes; then it blows itself out.
	var on := smoothstep(from, from + 0.12, now) * (1.0 - smoothstep(to - 0.3, to, now))
	if on <= 0.0:
		return
	out.event = e
	out.dust = maxf(out.dust, on * float(e.hard))
	out.wind = maxf(out.wind, lerpf(t.wind_calm, t.wind_dust, on))


## The water at the fords (m) at `now`: low water and what each flood has left in it (up in half an hour once
## it comes down, falling for hours).
func creek(now: float) -> float:
	plan_to(day_of(now) + 1)
	var over := 0.0
	for e: Dictionary in events:
		if float(e.crest) <= 0.0:
			continue
		var h := now - (float(e.from) + (float(e.to) - float(e.from)) * 0.4 + t.flood_lag_h)
		if h <= 0.0:
			continue
		over = maxf(over, float(e.crest) * (smoothstep(0.0, t.flood_rise_h, h) if h < t.flood_rise_h
				else exp(-(h - t.flood_rise_h) / t.flood_fall_h)))
	return t.low_water_m + over


## The strikes on the town due after `since` and by `now`: [[event id, its index, hours]].
func strikes_between(since: float, now: float) -> Array:
	var out := []
	for e: Dictionary in events:
		for i in (e.strikes as Array).size():
			var h := float(e.strikes[i])
			if h > since and h <= now:
				out.append([String(e.id), i, h])
	return out


func save_dict() -> Dictionary:
	return {"seed": seed, "events": events.duplicate(true), "planned": _planned, "next_storm": _next_storm,
			"next_dust": _next_dust, "made": _made}


func load_dict(d: Dictionary) -> void:
	seed = int(d.get("seed", seed))
	events.clear()
	for e: Dictionary in d.get("events", []):
		events.append(e.duplicate(true))
	_planned = int(d.get("planned", 0))
	_next_storm = float(d.get("next_storm", _next_storm))
	_next_dust = float(d.get("next_dust", _next_dust))
	_made = int(d.get("made", events.size()))
