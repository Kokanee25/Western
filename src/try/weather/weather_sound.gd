class_name WeatherSound
extends Node
## The storm's sound (`try weather`, #1825). Thunder is made for each flash from its own channel: every length of it
## lets off a pressure wave at once, and what you hear is them arriving in the order of their distance (after Few 1969,
## and Ribner & Roy 1982's sum of N-waves over a crooked channel), so a near stroke cracks and tears and a far one
## only rolls, and how long it goes on is how much further its far end is than its near. The air takes the high
## notes with distance; the hills send it back. Rain and wind are loops, dulled under a roof.

const RATE := 22050
## Loudness: full at this distance, falling by the inverse of it.
const LOUD_M := 450.0
const LOOP_S := 6.0
const RAIN_DB := -9.0
const ROOF_DB := -7.0
const WIND_DB := -11.0

var w: TryWeather
var _rain: AudioStreamPlayer
var _roof: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _tasks: Array[int] = []
## Thunder whose time has come, played the frame its sound's made: [task, {wav}, the flash, its nearest metres].
var _due: Array = []
var _made := {}
var _under := 0.0
var _look := 0.0
var _inside := false
var _roofed := false


func _ready() -> void:
	w.flashed.connect(_on_flash)
	_tasks.append(WorkerThreadPool.add_task(_make_loops, true, "WeatherSound loops"))


func _exit_tree() -> void:
	for t: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()


func _make_loops() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1825
	for k: String in ["rain", "roof", "wind"]:
		var s := PackedFloat32Array()
		var n := int(LOOP_S * RATE)
		var tail := RATE / 2
		s.resize(n + tail)
		var lo := 0.0
		var lo2 := 0.0
		var drop := 0.0
		var hz := 300.0
		for i in s.size():
			var x := r.randf() * 2.0 - 1.0
			match k:
				"rain":  # the hiss of it on open ground, and the nearer drops
					lo += (x - lo) * 0.62
					lo2 += (lo - lo2) * 0.10
					if r.randf() < 0.004:
						drop = r.randf_range(0.2, 0.8)
					drop *= 0.985
					s[i] = (lo - lo2) * 0.8 + x * drop * 0.35
				"roof":  # on shakes and iron over your head: a low drumming
					lo += (x - lo) * 0.16
					lo2 += (lo - lo2) * 0.012
					if r.randf() < 0.012:
						drop = r.randf_range(0.3, 1.0)
						hz = r.randf_range(140.0, 420.0)
					drop *= 0.991
					s[i] = (lo - lo2) * 1.5 + sin(TAU * hz * i / RATE) * drop * 0.16
				_:  # wind: a band of noise that wanders in pitch and strength
					var g := 0.5 + 0.5 * sin(TAU * i / n * 2.0) * sin(TAU * i / n * 5.0 + 1.0)
					lo += (x - lo) * (0.02 + 0.05 * g)
					lo2 += (lo - lo2) * 0.006
					s[i] = (lo - lo2) * (0.6 + 1.2 * g) * 4.0
		# The end run into the beginning, so the loop has no seam.
		for i in tail:
			var a := float(i) / tail
			s[i] = s[i] * sqrt(a) + s[n + i] * sqrt(1.0 - a)
		s.resize(n)
		var wav := SynthSounds._to_wav(SynthSounds._normalise(s, 0.8), RATE)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
		_made[k] = wav


func _physics_process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	var e := w.ears()
	_inside = GameAudio.inside(w, e)
	_roofed = _inside or not World.space(self).intersect_ray(
			PhysicsRayQueryParameters3D.create(e, e + Vector3.UP * 9.0, Layers.WORLD)).is_empty()


func _process(delta: float) -> void:
	_thunder_due()
	if _rain == null:
		if _tasks.is_empty() or not WorkerThreadPool.is_task_completed(_tasks[0]):
			return
		_rain = _loop("rain")
		_roof = _loop("roof")
		_wind = _loop("wind")
	_under = move_toward(_under, 1.0 if _inside else 0.45 if _roofed else 0.0, delta * 2.5)
	var hard := clampf(float(w.now.rain) / 40.0, 0.0, 1.0)
	var blow := clampf((float(w.now.wind) - 3.0) / 15.0, 0.0, 1.0)
	var muffled := &"Muffled" if _inside else &"Master"
	_loudness(_rain, pow(hard, 0.45) * lerpf(1.0, 0.35, _under), RAIN_DB, muffled)
	_loudness(_roof, pow(hard, 0.5) * _under, ROOF_DB, &"Master")
	_loudness(_wind, blow * lerpf(1.0, 0.5, _under), WIND_DB, muffled)


func _loop(k: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = k.capitalize()
	p.stream = _made[k]
	p.volume_db = -80.0
	add_child(p)
	return p


func _loudness(p: AudioStreamPlayer, level: float, db: float, bus: StringName) -> void:
	if level < 0.004:
		if p.playing:
			p.stop()
		return
	p.volume_db = db + linear_to_db(level)
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
	if not p.playing:
		p.play()


# --- Thunder ------------------------------------------------------------------------------------------

func _on_flash(f: Dictionary) -> void:
	if float(f.m) > w.tuning.thunder_m or not GameAudio.enabled():
		return
	var e := w.ears()
	var r := RandomNumberGenerator.new()
	r.seed = hash(f.at)
	var channel: PackedVector3Array
	if f.ground:
		channel = (f.path as Array)[0]
	else:
		# In the cloud: a few kilometres of it, near level.
		var a := r.randf() * TAU
		var way := Vector3(cos(a), r.randf_range(-0.1, 0.1), sin(a)) * r.randf_range(1500.0, 4000.0)
		channel = (WeatherStrike.path((f.at as Vector3) - way * 0.5, (f.at as Vector3) + way * 0.5, r) as Array)[0]
	var near := INF
	for p: Vector3 in channel:
		near = minf(near, p.distance_to(e))
	var out := {}
	var t0 := Time.get_ticks_msec()
	var id := WorkerThreadPool.add_task(func() -> void:
		out["wav"] = thunder(channel, f.strokes, e, near, r.randi()), true, "WeatherSound thunder")
	_tasks.append(id)
	# It's here when the nearest of the channel's sound is. Making it takes a fifth of a second or so on its thread
	# (measured, #1825's review): a stroke nearer than that in sound's time is heard as soon as it's made, a few
	# frames late, and the game never waits on it.
	get_tree().create_timer(maxf(near / GameAudio.SPEED_OF_SOUND, 0.05), false, true).timeout.connect(func() -> void:
		if is_inside_tree():
			_due.append([id, out, f, near]))
	if Time.get_ticks_msec() - t0 > 50:
		push_warning("[weather] thunder queued slowly")


## Each thunder that's due and made: played.
func _thunder_due() -> void:
	for d: Array in _due.duplicate():
		if not WorkerThreadPool.is_task_completed(d[0]):
			continue
		_due.erase(d)
		WorkerThreadPool.wait_for_task_completion(d[0])  # (done: this only gives the task back)
		_tasks.erase(d[0])
		var at: Vector3 = (d[2] as Dictionary).at
		var near := float(d[3])
		var way := (at - w.ears()).normalized()
		GameAudio.play(w, &"thunder", w.ears() + way * 30.0, {"stream": (d[1] as Dictionary).wav, "unit_size": 60.0, "delay": false,
				"volume_db": 2.0 - 20.0 * maxf(log(near / LOUD_M) / log(10.0), -0.35), "panning": 0.6})


## The pressure at `ears` from `channel` let off at each of `strokes`, from the first of it to arrive.
static func thunder(channel: PackedVector3Array, strokes: Array, ears: Vector3, near: float, seed: int) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var far := 0.0
	for p: Vector3 in channel:
		far = maxf(far, p.distance_to(ears))
	var spread := (far - near) / GameAudio.SPEED_OF_SOUND
	var n := int(minf(spread + 4.5, 14.0) * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for k: Array in strokes:
		for i in channel.size() - 1:
			var mid := (channel[i] + channel[i + 1]) * 0.5
			var d := mid.distance_to(ears)
			var long := channel[i].distance_to(channel[i + 1])
			# Loudest from a length square on to you.
			var across := 1.0 - absf((channel[i + 1] - channel[i]).normalized().dot((mid - ears).normalized()))
			var a := float(k[1]) * long * (0.15 + 0.85 * across) / maxf(d, 20.0) * r.randf_range(0.5, 1.5)
			var at := int(((d - near) / GameAudio.SPEED_OF_SOUND + float(k[0])) * RATE)
			# Its wave: up sharp, down through to as far below, and back (longer the further it's come).
			var m := int(RATE * (0.006 + 0.012 * r.randf() + d * 1.2e-6))
			for j in m:
				if at + j >= n:
					break
				s[at + j] += a * (1.0 - 2.0 * float(j) / m)
	# The air's losses, then the hills' answers, each later and duller.
	var cut := clampf(TAU * (90.0 + 5200.0 * exp(-near / 900.0)) / RATE, 0.02, 1.0)
	var lo := 0.0
	var lo2 := 0.0
	for i in n:
		lo += (s[i] - lo) * cut
		lo2 += (lo - lo2) * minf(cut * 1.6, 1.0)
		s[i] = lo2
	for h: Array in [[0.55, 0.45, 0.10], [1.3, 0.34, 0.06], [2.4, 0.22, 0.045]]:
		var back := int(float(h[0]) * r.randf_range(0.85, 1.2) * RATE)
		lo = 0.0
		for i in range(n - 1, back - 1, -1):
			s[i] += s[i - back] * float(h[1])
	# Nothing left at the end of it.
	for i in RATE:
		s[n - 1 - i] *= float(i) / RATE
	return SynthSounds._to_wav(SynthSounds._normalise(s, 0.95), RATE)
