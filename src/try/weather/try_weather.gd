class_name TryWeather
extends Node3D
## `try weather` (#1825, src/try/weather/README.md): summer thunderstorms, dust storms and the creek in flood.
## The valley's child while the switch is on, and not there at all with it off. What the sky does is the plan's
## (WeatherPlan, from the clock and the town's seed); this asks it, throws the lightning, and hands it on: the
## sky, rain and dust (WeatherSky), the sound (WeatherSound), what the town does and says of it (WeatherTown),
## the creek (WeatherCreek).

## A flash: {at (its foot, or its middle in the cloud), top, ground (it reached the ground), strokes [[s, strength]],
## path (WeatherStrike.path, a ground flash's), m (metres from you), hours, target ({} or the thing struck)}.
signal flashed(f: Dictionary)
## Thunder that's just got to where you stand, from `at`, `m` off.
signal thundered(at: Vector3, m: float)

const TUNING := "res://config/weather.tres"
## The world's state is asked for this often (physics ticks).
const LOOK_EVERY := 6
## The clock on by more than this at a look (h): slept or ridden through, not lived.
const JUMP_H := 0.2

static var current: TryWeather

var tuning: WeatherTuning
var plan: WeatherPlan
var _asked := -1
var valley: ValleyWorld
## The weather now (WeatherPlan.at).
var now := {}
## Water at the fords now (m).
var water := 0.22
## Every stroke on the town so far: {event, hours, at, what, id, h, seen}: what burns when fire's in the valley (#1129).
var strikes: Array[Dictionary] = []
## The clock (WeatherPlan's hours) at the last look; -1 before the first.
var hours := -1.0
var sky: WeatherSky
var sound: WeatherSound
var town: WeatherTown
var creek: WeatherCreek
var _dice := RandomNumberGenerator.new()
var _next_flash := 2.0
var _tick := 0
## Thunder on its way: [when it's here (s), from where, m].
var _coming: Array = []
var _t := 0.0
## The events the test key brought (their ids): the next press takes those away, never the summer's own.
var _keyed: Array[String] = []
## The seed's settled (a save's, or one asked for on the command line): else it follows the town's run.
var _seed_set := false
## Something's been asked for by hand (`force`, `clear`): the plan's no longer only the seed's.
var _by_hand := false


## On the valley while the switch is on (ValleyWorld, once its town's up, and Try's listener): made or taken away.
static func fit(v: ValleyWorld) -> void:
	if v == null or not is_instance_valid(v):
		return
	var have := v.get_node_or_null(^"Weather") as TryWeather
	if Try.on(&"weather") and have == null:
		var w := TryWeather.new()
		w.name = "Weather"
		w.valley = v
		v.add_child(w)
	elif not Try.on(&"weather") and have != null:
		v.remove_child(have)
		have.queue_free()


## Try's listener: the switch flipped mid-game.
static func on_switch(sw: StringName, _on: bool) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if sw == &"weather" and tree != null:
		fit(tree.get_first_node_in_group(&"valley_world") as ValleyWorld)


func _init() -> void:
	tuning = load(TUNING)


func _ready() -> void:
	current = self
	if valley == null:
		valley = get_parent() as ValleyWorld
	var s := valley.folk.run_seed if valley != null and valley.folk != null else 1825
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--weather-seed="):
			s = int(a.substr(15))
			_seed_set = true
	plan = WeatherPlan.new(s, tuning)
	_dice.seed = hash("weather:%d" % s)
	now = plan.at(0.0)
	creek = WeatherCreek.new()
	creek.name = "Creek"
	creek.w = self
	add_child(creek)
	town = WeatherTown.new()
	town.name = "Town"
	town.w = self
	add_child(town)
	if DisplayServer.get_name() != "headless":
		sky = WeatherSky.new()
		sky.name = "Sky"
		sky.w = self
		add_child(sky)
		sound = WeatherSound.new()
		sound.name = "Sound"
		sound.w = self
		add_child(sound)
	Speech.source(&"weather", _speech_weather)
	look()
	# `-- --weather=storm` (or dust): it's on from the start and all day (the bench's).
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--weather="):
			plan.clear()
			force(WeatherPlan.DUST if a.ends_with("dust") else WeatherPlan.STORM, -clock_hours() - 40.0, 200.0, 1.0)


func _exit_tree() -> void:
	if current == self:
		current = null
		SightLight.air_m = INF
		SightLight.flash_lux = 0.0


func clock() -> DayCycle:
	return get_tree().get_first_node_in_group(&"day_cycle") as DayCycle


## The clock now, in the plan's hours.
func clock_hours() -> float:
	var c := clock()
	return WeatherPlan.hours_of(c.day, c.time_of_day) if c != null else maxf(hours, 0.0)


## The test key (Ctrl + ,): a storm a few minutes off, a dust storm, the creek in flood, clear; each in turn.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"weather_next"):
		return
	_asked = (_asked + 1) % 4
	# (Only what the key brought goes: the summer's own storms stay planned, and saved.)
	for id: String in _keyed:
		plan.remove(id)
	_keyed.clear()
	match _asked:
		0:
			_keyed.append(String(force(WeatherPlan.STORM, 0.1, 3.0, 1.0).id))
		1:
			_keyed.append(String(force(WeatherPlan.DUST, 0.05, 1.5, 1.0).id))
		2:
			_keyed.append(String(force(WeatherPlan.STORM, -2.6, 2.0, 1.0).id))
		3:
			look()
	var overlay := get_tree().root.find_child("DebugOverlay", true, false)
	if overlay != null and overlay.has_method(&"toast"):
		overlay.call(&"toast", ["Weather: a thunderstorm coming in", "Weather: a dust storm coming in",
				"Weather: the storm's gone over, the creek's in flood (the fords)", "Weather: clear"][_asked], 4.0)


func _physics_process(delta: float) -> void:
	var t := Prof.start()
	_t += delta
	_tick += 1
	if _tick % LOOK_EVERY == 0:
		look()
	_flash_step(delta)
	for c: Array in _coming.duplicate():
		if _t >= float(c[0]):
			_coming.erase(c)
			thundered.emit(c[1], c[2])
	Prof.stop(&"weather", t)


## Take the clock in: the weather it makes, and any stroke on the town that's come due.
func look() -> void:
	_own_seed()
	var h := clock_hours()
	now = plan.at(h)
	water = plan.creek(h)
	if hours >= 0.0 and h > hours:
		var jumped := h - hours > JUMP_H
		for s: Array in plan.strikes_between(hours, h):
			_strike(String(s[0]), int(s[1]), float(s[2]), jumped)
		if jumped and town != null:
			town.passed(hours, h)  # (slept or ridden through: the town was still in it)
	hours = h
	# (Dust at full is `dust_sight_m`; half as thick, twice as far.)
	SightLight.air_m = tuning.dust_sight_m / float(now.dust) if float(now.dust) > 0.02 else INF


## The summer is the town's run's (ValleyFolk.run_seed). A save made with the switch off has no weather of its own, and
## the town's seed is put back after this was made: the plan's made again from it, so every load of that save has
## the same sky. Never once a save's weather is in, a seed was asked for, or anything was brought on by hand.
func _own_seed() -> void:
	if _seed_set or _by_hand or valley == null or valley.folk == null or valley.folk.run_seed == plan.seed:
		return
	plan = WeatherPlan.new(valley.folk.run_seed, tuning)
	_dice.seed = hash("weather:%d" % plan.seed)
	if town != null:
		town._dice.seed = hash("town:%d" % plan.seed)


## An event asked for (the bridge, a film, a test): breaking `in_hours` from now (minus: under way), `long` hours, `hard` 0..1.
func force(kind: StringName, in_hours := 0.0, long := 0.0, hard := 1.0) -> Dictionary:
	if long <= 0.0:
		long = tuning.dust_hours.y if kind == WeatherPlan.DUST else tuning.night_hours.x
	_by_hand = true
	hours = clock_hours()
	var e := plan.add(kind, hours + in_hours, long, hard)
	look()
	return e


## Nothing planned nor to come (a film's or a test's clear sky): only what's `force`d.
func clear() -> void:
	_by_hand = true
	plan.clear()
	look()


func raining() -> bool:
	return float(now.rain) >= tuning.shelter_mm_h


func dusty() -> bool:
	return float(now.dust) >= tuning.shelter_dust


## The peaks' way from town, flat.
func peaks() -> Vector3:
	var b := deg_to_rad(tuning.peaks_bearing)
	return Vector3(sin(b), 0.0, -cos(b))


func ground(x: float, z: float) -> float:
	return ValleyTerrain.main().height(x, z)


func ears() -> Vector3:
	var e := GameAudio.ears_of(self)
	return e.global_position if e != null else Vector3.UP * 1.6


# --- Lightning ----------------------------------------------------------------------------------------

func _flash_step(delta: float) -> void:
	var l := float(now.lightning)
	if l <= 0.02:
		return
	_next_flash -= delta * l
	if _next_flash > 0.0:
		return
	_next_flash = -log(maxf(_dice.randf(), 1e-4)) * 60.0 / tuning.flashes_a_minute
	# Somewhere round the storm's middle.
	var a := _dice.randf() * TAU
	var off := sqrt(_dice.randf()) * tuning.flash_spread_m
	var mid := peaks() * float(now.cell_m) + Vector3(cos(a), 0.0, sin(a)) * off
	throw(mid, _dice.randf() < tuning.ground_share)


## A flash at (x, z) of `at`: to the ground (or to `target`'s top), or in the cloud over it.
func throw(at: Vector3, to_ground: bool, target := {}) -> Dictionary:
	var base := 1900.0
	var foot := Vector3(at.x, ground(at.x, at.z), at.z)
	if not target.is_empty():
		foot = target.at
	var n := _dice.randi_range(tuning.strokes.x, tuning.strokes.y)
	var strokes := []
	var s := 0.0
	for i in n:
		strokes.append([s, 1.0 if i == 0 else _dice.randf_range(0.35, 0.9)])
		s += _dice.randf_range(tuning.stroke_gap_s.x, tuning.stroke_gap_s.y)
	var top := foot + Vector3(_dice.randfn(0.0, 260.0), base, _dice.randfn(0.0, 260.0))
	var f := {"at": foot if to_ground else top, "top": top, "ground": to_ground, "strokes": strokes, "path": [],
			"hours": hours, "target": target}
	if to_ground:
		f.path = WeatherStrike.path(top, foot, _dice)
	var e := ears()
	f.m = (f.at as Vector3).distance_to(e)
	flashed.emit(f)
	if float(f.m) < tuning.thunder_m:
		_coming.append([_t + float(f.m) / GameAudio.SPEED_OF_SOUND, f.at, f.m])
	return f


## A stroke on the town: what it goes to, written down, told to whoever burns it (Events.lightning_struck; nothing
## does yet: the valley's fire is #1129's), and seen, unless the hours went by asleep.
func _strike(event: String, i: int, at_hours: float, passed: bool) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:strike:%s:%d" % [plan.seed, event, i])
	var a := r.randf() * TAU
	var off := sqrt(r.randf()) * tuning.town_strike_m
	var p := Vector2(cos(a), sin(a)) * off
	var target := WeatherStrike.drawn(p, WeatherStrike.things(get_tree(), p, tuning.town_strike_m * 1.4, ground))
	if target.is_empty():
		target = {"at": Vector3(p.x, ground(p.x, p.y), p.y), "h": 0.0, "what": &"ground", "id": ""}
	strike_on(target, event, at_hours, passed)


func strike_on(target: Dictionary, event: String, at_hours: float, passed := false) -> Dictionary:
	var row := {"event": event, "hours": at_hours, "at": target.at, "what": String(target.what), "id": String(target.id),
			"h": float(target.h), "seen": not passed}
	strikes.append(row)
	print("[weather] struck: %s %s at %s, %.1f m high (day %d, %.2f h)" % [row.what, row.id, row.at, row.h,
			WeatherPlan.day_of(at_hours), fposmod(at_hours, 24.0)])
	if not passed:
		throw(target.at, true, target)
	Events.lightning_struck.emit(target.at, row)
	town.struck(row)
	return row


# --- What else asks -----------------------------------------------------------------------------------

## Speech's `weather` need: "rain", "dust", "thunder", "dry" or "flood" (the creek over its fords), true now.
func _speech_weather(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	match String(want):
		"rain":
			return raining()
		"dust":
			return dusty()
		"thunder":
			return float(now.lightning) > 0.2
		"flood":
			return creek.closed()
		"dry":
			return not raining() and not dusty()
	return false


func report() -> Dictionary:
	var e: Dictionary = now.event
	return {"day": WeatherPlan.day_of(hours), "hour": snappedf(fposmod(hours, 24.0), 0.01), "event": e.get("id", ""),
			"rain_mm_h": snappedf(now.rain, 0.1), "wind": snappedf(now.wind, 0.1), "dust": snappedf(now.dust, 0.01),
			"cover": snappedf(now.cover, 0.01), "cell": snappedf(now.cell, 0.01), "cell_m": snappedf(now.cell_m, 1.0),
			"lightning": snappedf(now.lightning, 0.01), "wet": snappedf(now.wet, 0.01), "ford_m": snappedf(water, 0.01),
			"ford_closed": creek.closed(), "strikes": strikes.size(), "sheltering": town.sheltering(),
			"planned": plan.events.map(func(x: Dictionary) -> String: return "%s day %d %.1f h, %.1f h long, hard %.2f%s" % [
					x.id, WeatherPlan.day_of(x.from), fposmod(x.from, 24.0), float(x.to) - float(x.from), x.hard,
					", floods" if float(x.crest) > 0.0 else ""])}


func save_dict() -> Dictionary:
	return {"plan": plan.save_dict(), "hours": hours, "strikes": HumanBody.plain(strikes.duplicate(true)),
			"dice": _dice.state, "town": town.save_dict()}


func load_dict(d: Dictionary) -> void:
	if d.is_empty():
		return
	_seed_set = true
	plan.load_dict(d.get("plan", {}))
	hours = float(d.get("hours", -1.0))
	strikes.clear()
	for s: Dictionary in d.get("strikes", []):
		strikes.append(s.duplicate(true))
	if d.has("dice"):
		_dice.state = int(d.dice)
	_coming.clear()
	town.load_dict(d.get("town", {}))
	look()
