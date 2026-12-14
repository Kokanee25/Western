class_name SynthSounds
## Sounds made in code until there are recorded ones: a black-powder gunshot with its echo off the
## hills, the hammer's two clicks, a dry-fire click, the cylinder's ratchet, the gate, brass.
## Mono 16-bit PCM, generated once and cached. The sound lab's (docs/briefs/sound-lab.md: the
## reports and their roll) are made at HI_RATE, so their tops survive.

const RATE := 22050
const HI_RATE := 44100
## Made at HI_RATE.
const HI := [&"report", &"report_big", &"report_rifle", &"rolling", &"rolling_big", &"rolling_rifle", &"whirr", &"impact_wood", &"impact_dirt",
	&"impact_metal", &"impact_stone", &"glance_wood", &"glance_dirt", &"glance_metal", &"glance_stone", &"blast",
	&"blast_roll", &"fire_crackle", &"fire_roar", &"step_boards_0", &"step_boards_1", &"step_boards_2", &"step_boards_3", &"step_dirt_0", &"step_dirt_1", &"step_dirt_2", &"step_dirt_3", &"step_boards_4", &"step_boards_5", &"step_boards_6", &"step_boards_7", &"step_dirt_4", &"step_dirt_5", &"step_dirt_6", &"step_dirt_7", &"scuff_dirt", &"scuff_boards", &"cloth_0", &"cloth_1", &"cloth_2", &"cloth_3", &"leather_0", &"leather_1", &"leather_2", &"leather_3", &"page_open", &"page_close"]

static var _cache := {}
static var _lock := Mutex.new()
static var _warm_task := -1

## Every sound the game plays, made ahead by `warm_all` (Sean, 2026-10-22: the first shot froze the
## game while its sounds were made: ~1.7 s for all of them on the workspace, the roll alone ~174 ms).
const ALL := [&"gunshot", &"shotgun", &"dynamite", &"fuse", &"match", &"ringing", &"break_open", &"close",
	&"cock", &"dry_fire", &"ratchet", &"gate", &"insert", &"eject", &"glass", &"flesh", &"zip", &"crack",
	&"ricochet", &"timber_crack", &"timber_crash", &"fire", &"splash", &"fill", &"steam", &"report",
	&"report_big", &"rolling", &"rolling_big", &"whirr", &"blast", &"blast_roll", &"fire_crackle",
	&"fire_roar", &"step_boards_0", &"step_boards_1", &"step_boards_2", &"step_boards_3", &"step_dirt_0",
	&"step_dirt_1", &"step_dirt_2", &"step_dirt_3", &"step_boards_4", &"step_boards_5", &"step_boards_6", &"step_boards_7", &"step_dirt_4", &"step_dirt_5", &"step_dirt_6", &"step_dirt_7", &"scuff_dirt", &"scuff_boards", &"cloth_0", &"cloth_1", &"cloth_2", &"cloth_3", &"leather_0", &"leather_1", &"leather_2", &"leather_3", &"impact_wood", &"impact_dirt", &"impact_metal",
	&"impact_stone", &"glance_wood", &"glance_dirt", &"glance_metal", &"glance_stone", &"thump", &"whoosh",
	&"rifle", &"report_rifle", &"rolling_rifle", &"clock_tick", &"case_boards", &"case_dirt", &"body_fall_boards",
	&"body_fall_dirt", &"gun_drop_boards", &"gun_drop_dirt", &"glass_crunch", &"page_open", &"page_close", &"door_kick", &"wood_groan", &"wood_split"]


## Make every sound on a worker thread, so none is made mid-game. A sound asked for before its turn
## is made on the spot as before (same seed, same sound). Call `finish_warm` before quitting.
static func warm_all() -> void:
	if _warm_task >= 0:
		return
	_warm_task = WorkerThreadPool.add_task(func() -> void:
		for id: StringName in ALL:
			_lock.lock()
			var have := _cache.has(id)
			_lock.unlock()
			if not have:
				var wav := _make(id)
				_lock.lock()
				if not _cache.has(id):
					_cache[id] = wav
				_lock.unlock(), true, "SynthSounds.warm_all")  # high priority: a low one can hang the quit (#392, #435)


## Another warm-up's pool task (BlastSounds' recordings), so `warming` and `finish_warm` (and so
## GameQuit) wait for it as for this one's.
static func track(task: int) -> void:
	_more_tasks.append(task)


## `warm_all`'s thread still making sounds (GameQuit waits for it).
static func warming() -> bool:
	for task in _more_tasks:
		if not WorkerThreadPool.is_task_completed(task):
			return true
	return _warm_task >= 0 and not WorkerThreadPool.is_task_completed(_warm_task)


## Wait for `warm_all`'s thread (at quit, or in a test that needs every sound made).
static func finish_warm() -> void:
	if _warm_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_warm_task)
		_warm_task = -2
	for task in _more_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_more_tasks.clear()


## Made already (asking for it won't make it on the spot).
static func made(id: StringName) -> bool:
	_lock.lock()
	var have := _cache.has(id)
	_lock.unlock()
	return have


static func get_sound(id: StringName) -> AudioStreamWAV:
	_lock.lock()
	var wav: AudioStreamWAV = _cache.get(id)
	_lock.unlock()
	if wav == null:
		wav = _make(id)
		_lock.lock()
		if _cache.has(id):
			wav = _cache[id]
		else:
			_cache[id] = wav
		_lock.unlock()
	return wav


static func _make(id: StringName) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	if TrainSynth.is_train(id):
		return _make_train(id, rng)
	var samples: PackedFloat32Array
	match id:
		&"gunshot": samples = _gunshot(rng)
		&"shotgun": samples = _gunshot(rng, 52.0, 0.22, 0.13)
		&"rifle": samples = _gunshot(rng, 62.0, 0.2, 0.12)
		&"dynamite": samples = _blast(rng)
		&"fuse": samples = _fuse(rng)
		&"match": samples = _match(rng)
		&"ringing": samples = _ringing()
		&"break_open": samples = _clicks(rng, [0.0, 0.06], 900.0, 0.55)
		&"close": samples = _clicks(rng, [0.0], 1100.0, 0.7)
		&"cock": samples = _clicks(rng, [0.0, 0.085], 3100.0, 0.5)
		&"dry_fire": samples = _clicks(rng, [0.0], 2400.0, 0.6)
		&"ratchet": samples = _clicks(rng, [0.0, 0.02, 0.04], 4200.0, 0.25)
		&"gate": samples = _clicks(rng, [0.0], 1800.0, 0.35)
		&"insert": samples = _clicks(rng, [0.0, 0.05], 1500.0, 0.3)
		&"eject": samples = _tink(rng)
		&"clock_tick": samples = _clock_tick(rng)
		&"glass": samples = _glass(rng)
		&"flesh": samples = _flesh(rng)
		&"thump": samples = _thump(rng)
		&"whoosh": samples = _whoosh(rng)
		&"zip": samples = _zip(rng)
		&"crack": samples = _crack(rng)
		&"ricochet": samples = _ricochet(rng)
		&"timber_crack": samples = _timber_crack(rng)
		&"door_kick": samples = _door_kick(rng)
		&"wood_groan": samples = _wood_groan(rng)
		&"wood_split": samples = _wood_split(rng)
		&"timber_crash": samples = _timber_crash(rng)
		&"fire": samples = _fire(rng)
		&"splash": samples = _splash(rng)
		&"fill": samples = _fill(rng)
		&"steam": samples = _steam(rng)
		&"report": samples = _report(rng, false)
		&"report_big": samples = _report(rng, true)
		&"report_rifle": samples = _report_rifle(rng)
		&"rolling": samples = _rolling(rng, false)
		&"rolling_big": samples = _rolling(rng, true)
		&"rolling_rifle": samples = _rolling(rng, true)
		&"whirr": samples = _whirr(rng)
		&"blast": samples = _blast_near(rng)
		&"blast_roll": samples = _blast_roll(rng)
		&"fire_crackle": samples = _fire_crackle(rng)
		&"fire_roar": samples = _fire_roar(rng)
		&"step_boards_0", &"step_boards_1", &"step_boards_2", &"step_boards_3", &"step_boards_4", &"step_boards_5", &"step_boards_6", &"step_boards_7":
			samples = _step(rng, true)
		&"step_dirt_0", &"step_dirt_1", &"step_dirt_2", &"step_dirt_3", &"step_dirt_4", &"step_dirt_5", &"step_dirt_6", &"step_dirt_7":
			samples = _step(rng, false)
		&"scuff_dirt", &"scuff_boards": samples = _scuff(rng, id == &"scuff_boards")
		&"cloth_0", &"cloth_1", &"cloth_2", &"cloth_3": samples = _cloth(rng)
		&"leather_0", &"leather_1", &"leather_2", &"leather_3": samples = _leather(rng)
		&"impact_wood", &"impact_dirt", &"impact_metal", &"impact_stone":
			samples = _impact(rng, StringName(String(id).trim_prefix("impact_")))
		&"glance_wood", &"glance_dirt", &"glance_metal", &"glance_stone":
			samples = _glance(rng, StringName(String(id).trim_prefix("glance_")))
		&"laugh_0", &"laugh_1", &"laugh_2": samples = _laugh(rng, int(String(id).right(1)))
		&"cough": samples = _cough(rng)
		&"walla": samples = _walla(rng)
		&"glass_down": samples = _glass_down(rng)
		&"case_boards", &"case_dirt": samples = _case_lands(rng, id == &"case_boards")
		&"body_fall_boards", &"body_fall_dirt": samples = _body_falls(rng, id == &"body_fall_boards")
		&"gun_drop_boards", &"gun_drop_dirt": samples = _gun_lands(rng, id == &"gun_drop_boards")
		&"glass_crunch": samples = _glass_crunch(rng)
		&"page_open", &"page_close": samples = _page(rng, id == &"page_open")
		_: samples = _clicks(rng, [0.0], 2000.0, 0.3)
	var rate := HI_RATE if id in HI else RATE
	var wav := _to_wav(_no_sub_bass(samples, rate), rate)
	if id in [&"fire", &"fuse", &"ringing", &"fire_crackle", &"fire_roar", &"walla"]:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	return wav


## A black-powder shot: `boom_hz` the low thump (a shotgun's is deeper), `boom_decay` and
## `body_decay` how long the thump and the roar last.
## The train's (TrainSynth, train step 4): at its own rate; a loop cleaned of sub-bass as if it had
## been playing (the filter run over it twice, the second pass kept: no step at the seam); a
## one-shot given its lead of silence (TrainSound starts it early, by how late it is).
static func _make_train(id: StringName, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var rec := TrainSynth.recording(id)
	if rec != null:
		return rec
	return make_train_synth(id, rng)


## The train sound made in code (what `_make_train` falls back to without a recording; the lab's
## before).
static func make_train_synth(id: StringName, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var samples := TrainSynth.make(id, rng)
	var rate := TrainSynth.RATE
	var wav: AudioStreamWAV
	if TrainSynth.is_loop(id):
		var twice := samples.duplicate()
		twice.append_array(samples)
		twice = _no_sub_bass(twice, rate)
		samples = twice.slice(samples.size())
		wav = _to_wav(samples, rate)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	else:
		wav = _to_wav(TrainSynth.lead(_no_sub_bass(samples, rate)), rate)
	return wav


## Make `ids` on a worker thread ahead of their first use (the train's sounds, when a train is
## heard: not every game makes them). Waited for at quit as warm_all is.
static var _more_tasks: Array[int] = []


static func warm(ids: Array) -> void:
	_more_tasks.append(WorkerThreadPool.add_task(func() -> void:
		for id: StringName in ids:
			get_sound(id), true, "SynthSounds.warm"))  # high priority (#392, #435)


static func _gunshot(rng: RandomNumberGenerator, boom_hz := 70.0, boom_decay := 0.16, body_decay := 0.09) -> PackedFloat32Array:
	var n := int(RATE * 2.2)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var boom_phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.25
		lp2 += (white - lp2) * 0.04
		var crack := white * exp(-t / 0.006) * 1.0
		var body := lp * exp(-t / body_decay) * 0.9
		# The thump falls in pitch, but never below ~40 Hz (speakers can't play it; it only loads them).
		# The phase is summed from the pitch: sin(2π f(t) t) with a falling f sweeps below f itself
		# (its pitch is f + t f'), which took the shotgun's thump down to 28 Hz.
		boom_phase += TAU * maxf(lerpf(boom_hz, boom_hz * 0.54, minf(t / 0.3, 1.0)), 40.0) / RATE
		var boom := sin(boom_phase) * exp(-t / boom_decay) * 0.7
		var roll := lp2 * exp(-t / 0.7) * 0.5
		out[i] = crack + body + boom + roll
	# Echoes off the valley walls.
	for echo in [[0.42, 0.22], [0.95, 0.12], [1.5, 0.06]]:
		var d := int(echo[0] * RATE)
		var lp3 := 0.0
		for i in range(n - 1, d - 1, -1):
			lp3 += (out[i - d] - lp3) * 0.08
			out[i] += lp3 * echo[1]
	return _normalise(out, 0.95)


## A black-powder report as it leaves the muzzle, heard close (the sound lab, docs/briefs/sound-lab.md):
## the cap's click, the blast's shock (a Friedlander pulse: a sharp rise, a fall through to a long,
## shallow suck back; black powder's is longer and lower than smokeless powder's), the rough rush of
## the gas, and the deep push of a lot of slow-burning powder: more boom than crack. No echo here:
## the room, the fronts and the hills are where it's heard (GameAudio). `big` for the coach gun: a
## bigger bore and three times the powder, so a longer, deeper push. 44.1 kHz.
static func _report(rng: RandomNumberGenerator, big: bool) -> PackedFloat32Array:
	if big:
		return _report_shaped(rng, 0.9, 0.0016, 64.0, 0.10, 0.028, 0.15)
	return _report_shaped(rng, 0.7, 0.0011, 86.0, 0.07, 0.018, 0.10)


## The Winchester's (#734): the Colt's 40 grains of powder, but burnt in a 24" barrel: the gas
## leaves slower and later, the bullet faster (~400 m/s, past the speed of sound), so a sharper
## shock than the coach gun's, and a longer, heavier push than the Colt's.
static func _report_rifle(rng: RandomNumberGenerator) -> PackedFloat32Array:
	return _report_shaped(rng, 0.85, 0.0013, 74.0, 0.09, 0.024, 0.13)


## `seconds` long; the shock's positive phase `t_pos`; the boom's pitch and fall; the gas's and the
## body's decay.
static func _report_shaped(rng: RandomNumberGenerator, seconds: float, t_pos: float, boom_hz: float, boom_tau: float,
		gas_tau: float, body_tau: float) -> PackedFloat32Array:
	var n := int(HI_RATE * seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var slow := 0.0
	var deep := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		var white := rng.randf_range(-1.0, 1.0)
		var cap := white * exp(-t / 0.0005) * 0.3 if t < 0.004 else 0.0
		var s := cap
		var tt := t - 0.0025  # the charge goes a moment after the cap
		lp += (white - lp) * 0.35
		slow += (lp - slow) * 0.05
		deep += (white - deep) * 0.04  # ~300 Hz
		if tt >= 0.0:
			var shock := (1.0 - tt / t_pos) * exp(-1.6 * tt / t_pos)
			var gas := (lp - slow) * exp(-tt / gas_tau) * 1.1
			var body := deep * exp(-tt / body_tau) * minf(tt / 0.004, 1.0) * 3.2
			phase += TAU * lerpf(boom_hz, boom_hz * 0.62, minf(tt / 0.12, 1.0)) / HI_RATE
			var boom := sin(phase) * exp(-tt / boom_tau) * minf(tt / 0.002, 1.0) * 0.75
			s += shock * 0.9 + gas + body + boom
		out[i] = s
	return _normalise(out, 0.95)


## The report as it carries: a low, rolling boom that swells a moment and dies slow, and the hills
## sending it back, softer and duller each time and smeared (a slope of rock and scrub, not a
## mirror). Heard a little up close and most of all far off, where the report's blast has gone.
static func _rolling(rng: RandomNumberGenerator, big: bool) -> PackedFloat32Array:
	var n := int(HI_RATE * 3.4)
	var base := PackedFloat32Array()
	base.resize(n)
	var k := 0.032 if big else 0.045  # ~230 / 320 Hz
	var tau := 0.6 if big else 0.45
	var a := 0.0
	var b := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		a += (rng.randf_range(-1.0, 1.0) - a) * k
		b += (a - b) * k * 2.0
		base[i] = b * minf(t / 0.03, 1.0) * exp(-t / tau)
	var out := base.duplicate()
	for echo: Array in [[0.45, 0.42], [1.0, 0.28], [1.6, 0.17], [2.3, 0.09]]:
		var d := int(float(echo[0]) * HI_RATE)
		var lp := 0.0
		for tap in 3:  # smeared over ~50 ms
			var dd := d + int(tap * 0.025 * HI_RATE)
			var g: float = float(echo[1]) * [0.6, 0.3, 0.15][tap]
			for i in range(dd, n):
				lp += (base[i - dd] - lp) * 0.3
				out[i] += lp * g
	return _normalise(out, 0.9)


## A ball slower than sound going by (a .45 Colt's 270-ish m/s): no snap, a short tearing whirr, the
## air it drags rising fast as it comes and falling in pitch as it goes (Doppler: a source at
## 0.8 of the speed of sound comes in at ~5x its pitch and leaves at ~0.55x).
static func _whirr(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(HI_RATE * 0.22)
	var out := PackedFloat32Array()
	out.resize(n)
	var level_at := 0.05
	var lp := 0.0
	var bp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		var white := rng.randf_range(-1.0, 1.0)
		var f := 3600.0 if t < level_at else lerpf(3600.0, 550.0, minf((t - level_at) / 0.08, 1.0))
		var k := clampf(TAU * f / HI_RATE, 0.01, 0.9)
		lp += (white - lp) * k
		bp += (lp - bp) * k * 0.5
		var band := lp - bp
		phase += TAU * f * 0.5 / HI_RATE
		var env := pow(t / level_at, 3.0) if t < level_at else exp(-(t - level_at) / 0.045)
		out[i] = (band * 1.4 + sin(phase) * 0.25) * env
	return _normalise(out, 0.85)


## What a ball does to what it strikes, by the surface (the sound lab): `wood` a dull thock (the
## board's few low modes) and the tick of splinters, `dirt` a soft thump and the hiss and patter of
## the dirt it throws, `metal` a clank and a ringing ping (a bar's modes: 1, 2.76, 5.40, 8.93 x
## the first), `stone` a hard click and chips.
static func _impact(rng: RandomNumberGenerator, surface: StringName) -> PackedFloat32Array:
	var n := int(HI_RATE * {&"metal": 0.7, &"dirt": 0.5}.get(surface, 0.3))
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var mid := 0.0
	var prev := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.06
		mid += (white - mid) * 0.25
		var hp := white - prev
		prev = white
		var spray := mid - lp  # ~0.4–2 kHz: dirt thrown, not a hiss
		var s := 0.0
		match surface:
			&"wood":
				s = white * exp(-t / 0.0015) * 0.6
				for m: Array in [[190.0, 0.035, 0.7], [430.0, 0.025, 0.5], [780.0, 0.015, 0.35]]:
					s += sin(TAU * float(m[0]) * t) * exp(-t / float(m[1])) * float(m[2])
			&"dirt":
				s = lp * exp(-t / 0.02) * 3.0 + sin(TAU * 105.0 * t) * exp(-t / 0.03) * 0.6
				s += spray * exp(-maxf(t - 0.01, 0.0) / 0.12) * 0.5 * minf(t / 0.01, 1.0)
			&"metal":
				s = white * exp(-t / 0.001) * 0.7
				var f := 1150.0
				for m: Array in [[1.0, 0.35, 0.6], [2.76, 0.2, 0.4], [5.40, 0.12, 0.25], [8.93, 0.07, 0.15]]:
					s += sin(TAU * f * float(m[0]) * t) * exp(-t / float(m[1])) * float(m[2])
			_:  # stone
				s = hp * exp(-t / 0.002) * 0.9 + sin(TAU * 2300.0 * t) * exp(-t / 0.012) * 0.3
		out[i] = s
	# Bits thrown off: splinters, clods, chips, landing over the next moments.
	var bits: int = {&"wood": 5, &"dirt": 9, &"stone": 7}.get(surface, 0)
	for k in bits:
		var start := int(rng.randf_range(0.01, 0.6 if surface == &"dirt" else 0.25) * n)
		var level := rng.randf_range(0.05, 0.25)
		var soft := 0.0
		var dull := 0.15 if surface == &"dirt" else 0.8  # a clod is a dull tap, a chip a tick
		for i in range(start, mini(n, start + int(HI_RATE * 0.006))):
			soft += (rng.randf_range(-1.0, 1.0) - soft) * dull
			out[i] += soft * level * exp(-float(i - start) / (HI_RATE * 0.0015)) * (2.5 if surface == &"dirt" else 1.0)
	return _normalise(out, 0.85)


## A ball glancing off a surface: that surface's strike, then the whine of the ball tumbling away,
## falling in pitch and warbling as it turns over (lower and shorter off dirt, which takes more of it).
static func _glance(rng: RandomNumberGenerator, surface: StringName) -> PackedFloat32Array:
	var hit := _impact(rng, surface)
	var n := int(HI_RATE * 0.6)
	var out := PackedFloat32Array()
	out.resize(n)
	var top := 2400.0 if surface == &"dirt" else (3800.0 if surface == &"metal" else 3300.0)
	var low := 800.0 if surface == &"dirt" else 1300.0
	var tau := 0.12 if surface == &"dirt" else 0.2
	var phase := 0.0
	var warble_hz := rng.randf_range(28.0, 46.0)
	for i in n:
		var t := float(i) / HI_RATE
		phase += TAU * lerpf(top, low, pow(minf(t / 0.5, 1.0), 0.7)) / HI_RATE
		var warble := 0.6 + 0.4 * sin(TAU * warble_hz * t)
		out[i] = sin(phase) * warble * minf(t / 0.012, 1.0) * exp(-t / tau) * 0.55
		if i < hit.size():
			out[i] += hit[i] * (0.6 if surface == &"dirt" else 0.8)
	return _normalise(out, 0.85)


## A charge going off, close (the sound lab): the shock (a Friedlander pulse, its positive phase
## several times a gunshot's), a thump you feel (held above the speakers' 45 Hz floor), the tearing
## of what it throws, and a heavy low roar dying over a second and more. No echo: the roll and the
## slaps are where it's heard (GameAudio.blast).
static func _blast_near(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(HI_RATE * 2.2)
	var out := PackedFloat32Array()
	out.resize(n)
	var t_pos := 0.004
	var deep := 0.0
	var lp := 0.0
	var slow := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		var white := rng.randf_range(-1.0, 1.0)
		deep += (white - deep) * 0.02  # ~140 Hz
		lp += (white - lp) * 0.3
		slow += (lp - slow) * 0.04
		var shock := (1.0 - t / t_pos) * exp(-1.4 * t / t_pos)
		var body := deep * minf(t / 0.005, 1.0) * exp(-t / 0.35) * 5.0
		phase += TAU * lerpf(62.0, 46.0, minf(t / 0.5, 1.0)) / HI_RATE
		var boom := sin(phase) * minf(t / 0.004, 1.0) * exp(-t / 0.42) * 0.9
		var tear := (lp - slow) * exp(-t / 0.08) * 0.8
		out[i] = shock * 1.1 + body + boom + tear
	return _normalise(out, 0.95)


## A charge as it carries: thunder rolling off the hills, longer and deeper than a gun's, five
## times back, each duller and more smeared.
static func _blast_roll(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(HI_RATE * 6.0)
	var base := PackedFloat32Array()
	base.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		a += (rng.randf_range(-1.0, 1.0) - a) * 0.025
		b += (a - b) * 0.05
		base[i] = b * minf(t / 0.05, 1.0) * exp(-t / 1.1)
	var out := base.duplicate()
	for echo: Array in [[0.6, 0.5], [1.3, 0.35], [2.1, 0.22], [3.0, 0.14], [4.0, 0.08]]:
		var d := int(float(echo[0]) * HI_RATE)
		for tap in 3:
			var lp := 0.0
			var dd := d + int(tap * 0.04 * HI_RATE)
			var g: float = float(echo[1]) * [0.6, 0.3, 0.15][tap]
			for i in range(dd, n):
				lp += (base[i - dd] - lp) * 0.25
				out[i] += lp * g
	return _normalise(out, 0.9)


## A fire's crackle (the sound lab): sap pops and snaps of every size, never in a pattern you'd hear
## repeat, over the hiss of burning. Eight seconds, loops.
static func _fire_crackle(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(HI_RATE * 8.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var hp_prev := 0.0
	for i in n:
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.3
		var hiss := lp - hp_prev
		hp_prev += (lp - hp_prev) * 0.05
		var t := float(i) / HI_RATE
		out[i] = hiss * 0.12 * (0.8 + 0.2 * sin(TAU * 0.37 * t) * sin(TAU * 0.11 * t))
	for k in 260:
		var start := rng.randi_range(0, n - int(HI_RATE * 0.03))
		var big := rng.randf() < 0.12
		var level := rng.randf_range(0.4, 1.0) if big else rng.randf_range(0.05, 0.35)
		var tau := (0.004 if big else 0.0012) * HI_RATE
		var ring := rng.randf_range(900.0, 2600.0)
		for i in range(start, mini(n, start + int(tau * 6.0))):
			var j := float(i - start)
			out[i] += (rng.randf_range(-1.0, 1.0) + sin(TAU * ring * j / HI_RATE) * 0.5) * level * exp(-j / tau)
	# Ends where it started, so the loop doesn't click.
	var fade := int(HI_RATE * 0.05)
	for i in fade:
		var w := float(i) / fade
		out[i] = out[i] * w + out[n - fade + i] * (1.0 - w)
	out.resize(n - fade)
	return _normalise(out, 0.7)


## A big fire's roar: the low, surging rush of a building's worth of burning, the draught pulling
## through it. Six seconds, loops.
static func _fire_roar(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(HI_RATE * 6.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := 0.0
	var b := 0.0
	var c := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		var white := rng.randf_range(-1.0, 1.0)
		a += (white - a) * 0.03
		b += (a - b) * 0.08
		c += (white - c) * 0.12
		# Surges: slow swells a second or two long, a whole number of times round the loop.
		var surge := 0.75 + 0.15 * sin(TAU * t / 2.0) + 0.1 * sin(TAU * t / 1.5 + 1.0)
		out[i] = (b * 4.0 + (c - a) * 0.6) * surge
	var fade := int(HI_RATE * 0.1)
	for i in fade:
		var w := float(i) / fade
		out[i] = out[i] * w + out[n - fade + i] * (1.0 - w)
	out.resize(n - fade)
	return _normalise(out, 0.8)


## A footfall (the sound lab): on `boards` the heel's knock and the plank's hollow ring under it; on
## `dirt` a soft crunch of grit and a dull thud. `variant` picks one of a few, so a walk doesn't tick.
static func _step(rng: RandomNumberGenerator, boards: bool) -> PackedFloat32Array:
	# #1936: every take differs (its pitch, length, grain, heel and toe), and dirt is soft: a slow attack,
	# a dull thud and the grit after it, no hard transient (Sean: "remarkably similar", "pronounced, repetitive").
	var n := int(HI_RATE * rng.randf_range(0.2, 0.26))
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var f0 := rng.randf_range(95.0, 150.0)
	var cut := rng.randf_range(0.18, 0.32) if boards else rng.randf_range(0.06, 0.12)
	var grit := rng.randf_range(0.2, 0.55)
	var toe_at := rng.randf_range(0.045, 0.085)  # the toe following the heel
	var toe := rng.randf_range(0.15, 0.5)
	for i in n:
		var t := float(i) / HI_RATE
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * cut
		lp2 += (white - lp2) * 0.03
		var s := 0.0
		if boards:
			var heel := white * exp(-t / 0.0012) * 0.3 + lp * exp(-t / rng.randf_range(0.008, 0.013)) * 0.6
			for m: Array in [[1.0, 0.05, 0.6], [2.3, 0.03, 0.35], [4.4, 0.015, 0.2]]:
				heel += sin(TAU * f0 * float(m[0]) * t) * exp(-t / float(m[1])) * float(m[2]) * 0.8
			var tt := maxf(t - toe_at, 0.0)
			s = heel + (lp * exp(-tt / 0.008) * toe if t > toe_at else 0.0)
		else:
			var rise := minf(t / 0.014, 1.0)
			var thud := sin(TAU * f0 * 0.62 * t) * exp(-t / 0.03) * 0.5 + lp2 * exp(-t / 0.05) * 1.4
			var grains := lp * (1.0 if rng.randf() < grit else 0.18) * exp(-t / 0.06) * 0.7
			var tt := maxf(t - toe_at, 0.0)
			var toe_grit := lp * exp(-tt / 0.03) * toe * 0.6 if t > toe_at else 0.0
			s = (thud + grains + toe_grit) * rise
		out[i] = s
	return _normalise(out, 0.5 if boards else 0.4)


## A sole dragging: a longer, filtered rasp (a scuff on a turn or a stop).
static func _scuff(rng: RandomNumberGenerator, boards: bool) -> PackedFloat32Array:
	var n := int(HI_RATE * rng.randf_range(0.16, 0.24))
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var cut := 0.34 if boards else 0.2
	for i in n:
		var t := float(i) / HI_RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * cut
		var env := minf(t / 0.02, 1.0) * exp(-t / (0.05 if boards else 0.07))
		var grain := 1.0 if rng.randf() < 0.5 else 0.35
		out[i] = lp * env * grain
	return _normalise(out, 0.35)


## Clothing: a coat or trouser rustle, a breath of band-passed noise, no tonal part.
static func _cloth(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(HI_RATE * rng.randf_range(0.14, 0.26))
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var cut := rng.randf_range(0.14, 0.3)
	var swell := rng.randf_range(0.35, 0.6)
	for i in n:
		var t := float(i) / HI_RATE
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * cut
		lp2 += (white - lp2) * 0.02
		var env := sin(PI * clampf(t / (float(n) / HI_RATE), 0.0, 1.0))
		env = pow(env, 1.5)
		var flutter := 0.6 + 0.4 * sin(t * 90.0 * swell)
		out[i] = (lp - lp2) * env * flutter
	return _normalise(out, 0.25)


## Leather: a short creak (a quick falling squeak over a little friction) from a belt, holster or boot.
static func _leather(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(HI_RATE * rng.randf_range(0.1, 0.2))
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var f := rng.randf_range(420.0, 760.0)
	var slide := rng.randf_range(-0.35, 0.25)
	var ph := 0.0
	for i in n:
		var t := float(i) / HI_RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.2
		ph += TAU * f * (1.0 + slide * t * 5.0) / HI_RATE
		var env := minf(t / 0.015, 1.0) * exp(-t / 0.06)
		var squeak := (sin(ph) + 0.4 * sin(ph * 2.01)) * 0.5
		out[i] = (squeak * (0.6 + 0.4 * rng.randf()) + lp * 0.5) * env
	return _normalise(out, 0.2)


## Dynamite: a hard crack, a heavy thump and a long roll back off the hills.
static func _blast(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 3.5)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var boom_phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.18
		lp2 += (white - lp2) * 0.03
		var crack := white * exp(-t / 0.012)
		var body := lp * exp(-t / 0.25) * 1.1
		boom_phase += TAU * lerpf(60.0, 45.0, minf(t / 0.4, 1.0)) / RATE  # summed: see _gunshot
		var boom := sin(boom_phase) * exp(-t / 0.35) * 0.9
		var roll := lp2 * exp(-t / 1.2) * 0.9
		out[i] = crack + body + boom + roll
	for echo in [[0.5, 0.3], [1.1, 0.18], [1.8, 0.1]]:
		var d := int(echo[0] * RATE)
		var lp3 := 0.0
		for i in range(n - 1, d - 1, -1):
			lp3 += (out[i - d] - lp3) * 0.06
			out[i] += lp3 * echo[1]
	return _normalise(out, 0.95)


## A burning fuse: a spitting hiss. Loops.
static func _fuse(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in n:
		var white := rng.randf_range(-1.0, 1.0)
		var hp := white - prev  # thin and high
		prev = white
		var spit := 1.0 + (2.5 if rng.randf() < 0.004 else 0.0)
		out[i] = hp * 0.3 * spit
	return _normalise(out, 0.5)


## A match struck: a scratch and a flare.
static func _match(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.6)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.5
		var scratch := lp * (1.0 if t < 0.12 else 0.0) * 0.8
		var flare := rng.randf_range(-1.0, 1.0) * exp(-(t - 0.12) / 0.15) * 0.5 if t >= 0.12 else 0.0
		out[i] = scratch + flare
	return _normalise(out, 0.6)


## Ringing ears: a high whine with a slow waver. Loops.
static func _ringing() -> PackedFloat32Array:
	var n := RATE * 2
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * 3800.0 * t) * (0.8 + 0.2 * sin(TAU * 0.5 * t)) + sin(TAU * 3812.0 * t) * 0.3
	return _normalise(out, 0.5)


static func _clicks(rng: RandomNumberGenerator, times: Array, ring_hz: float, level: float) -> PackedFloat32Array:
	var n := int(RATE * (float(times.back()) + 0.08))
	var out := PackedFloat32Array()
	out.resize(n)
	for start in times:
		var s := int(float(start) * RATE)
		for i in range(s, mini(n, s + int(RATE * 0.06))):
			var t := float(i - s) / RATE
			out[i] += (rng.randf_range(-1, 1) * exp(-t / 0.0015) + sin(TAU * ring_hz * t) * exp(-t / 0.008) * 0.6) * level
	return out


## A man's laugh, a stand-in till the voiced takes (#807): a run of "ha"s, each a buzz of the voice
## (a pulse train falling in pitch) through two mouth resonances, breath on top; `which` 0-2 the
## kind (a bark of four, a longer roll, a low chuckle). SaloonRoom places it at the man laughing.
static func _laugh(rng: RandomNumberGenerator, which: int) -> PackedFloat32Array:
	var count: int = [5, 8, 4][which % 3]
	var f0: float = [128.0, 142.0, 104.0][which % 3]
	var every: float = [0.19, 0.16, 0.23][which % 3]
	var n := int(RATE * (count * every + 0.25))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	# Two resonators (an open "ah": ~720 and ~1150 Hz), each a two-pole filter.
	var y1 := [0.0, 0.0]
	var y2 := [0.0, 0.0]
	var c1 := _resonator(720.0, 110.0)
	var c2 := _resonator(1150.0, 150.0)
	for i in n:
		var t := float(i) / RATE
		var k := int(t / every)
		var u := (t - k * every) / every
		var on := k < count
		# Each "ha": a breath in front, the voice up quick and off; the run falls away.
		var env := (smoothstep(0.08, 0.3, u) * (1.0 - smoothstep(0.45, 0.8, u)) if on else 0.0) * pow(0.86, k)
		var breath := (1.0 - smoothstep(0.0, 0.22, u) if on else 0.0) * pow(0.9, k)
		var f: float = f0 * (1.22 - 0.05 * k) * (1.0 + 0.1 * (1.0 - u)) * (1.0 + 0.015 * sin(TAU * 5.5 * t))
		phase = fmod(phase + f / RATE, 1.0)
		var src := (2.0 * phase - 1.0) * env + rng.randf_range(-1, 1) * (0.25 * breath + 0.06 * env)
		var a: float = c1[0] * src + c1[1] * y1[0] + c1[2] * y1[1]
		y1[1] = y1[0]
		y1[0] = a
		var b: float = c2[0] * src + c2[1] * y2[0] + c2[2] * y2[1]
		y2[1] = y2[0]
		y2[0] = b
		out[i] = a + 0.6 * b
	return _normalise(out, 0.5)


## A room's talk heard as a bed (#810: "the murmur stays a bed": nobody can tell who's murmuring), a
## stand-in till a recorded walla (the listening board, #807): `voices` men talking at once, each in
## phrases of syllables (a pulse train at his own pitch, falling through the phrase, through two mouth
## resonances that move vowel to vowel, a breath of consonant at some onsets) with pauses between. No
## word in it. Ten seconds, loops (its end cross-faded into its start). RoomMurmur places it at the
## men talking in a room. (The vowels' formants from Peterson & Barney 1952, men's averages.)
static func _walla(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var fade := int(RATE * 0.4)
	var n := int(RATE * 10.0) + fade
	var out := PackedFloat32Array()
	out.resize(n)
	var vowels := [[730.0, 1090.0], [530.0, 1840.0], [270.0, 2290.0], [570.0, 840.0], [440.0, 1020.0],
			[660.0, 1720.0], [490.0, 1350.0], [300.0, 870.0]]
	for v in 7:
		var f0 := rng.randf_range(92.0, 138.0)
		var gain := rng.randf_range(0.45, 1.0)
		var t := rng.randf_range(0.0, 1.2)
		var phase := 0.0
		var y1 := [0.0, 0.0]
		var y2 := [0.0, 0.0]
		var lp := 0.0
		while t < float(n) / RATE:
			var phrase := rng.randf_range(0.9, 2.8)
			var syl := rng.randf_range(0.17, 0.26)
			var count := maxi(2, int(phrase / syl))
			var lift := rng.randf_range(1.05, 1.25)  # a phrase starts up and falls
			var fa: Array = vowels[rng.randi() % vowels.size()]
			for k in count:
				var fb: Array = vowels[rng.randi() % vowels.size()]
				var i0 := int(t * RATE)
				var len := int(syl * rng.randf_range(0.8, 1.2) * RATE)
				var stress := rng.randf_range(0.55, 1.0)
				var fric := rng.randf() < 0.35
				var c1 := _resonator(float(fa[0]), 90.0)
				var c2 := _resonator(float(fa[1]), 130.0)
				var c1b := _resonator(float(fb[0]), 90.0)
				var c2b := _resonator(float(fb[1]), 130.0)
				for j in len:
					var i := i0 + j
					if i >= n:
						break
					var u := float(j) / len
					var env := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.62, 1.0, u)) * stress
					var f := f0 * lerpf(lift, 0.92, float(k) / count) * (1.0 + 0.06 * sin(PI * u))
					phase = fmod(phase + f / RATE, 1.0)
					var src := (2.0 * phase - 1.0) * env
					var hiss := 0.0
					if fric and u < 0.2:
						var w := rng.randf_range(-1.0, 1.0)
						lp += (w - lp) * 0.5
						hiss = (w - lp) * 0.5 * (1.0 - u / 0.2)
					# The vowel glides to the next across the syllable.
					var m := smoothstep(0.3, 1.0, u)
					var a: float = lerpf(float(c1[0]), float(c1b[0]), m) * src + lerpf(float(c1[1]), float(c1b[1]), m) * y1[0] \
							+ lerpf(float(c1[2]), float(c1b[2]), m) * y1[1]
					y1[1] = y1[0]
					y1[0] = a
					var b: float = lerpf(float(c2[0]), float(c2b[0]), m) * src + lerpf(float(c2[1]), float(c2b[1]), m) * y2[0] \
							+ lerpf(float(c2[2]), float(c2b[2]), m) * y2[1]
					y2[1] = y2[0]
					y2[0] = b
					out[i] += (a + 0.5 * b + hiss) * gain
				t += float(len) / RATE
				fa = fb
			t += rng.randf_range(0.25, 1.3)  # a breath, a listen
	for i in fade:
		var w := float(i) / fade
		out[i] = out[i] * w + out[n - fade + i] * (1.0 - w)
	out.resize(n - fade)
	return _normalise(out, 0.5)


## A two-pole resonator's [gain, a1, a2] at `hz`, `bw` wide.
static func _resonator(hz: float, bw: float) -> Array:
	var r := exp(-PI * bw / RATE)
	return [1.0 - r, 2.0 * r * cos(TAU * hz / RATE), -r * r]


## A cough (a stand-in): two bursts of breath, low.
static func _cough(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.55)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := [0.0, 0.0]
	var c := _resonator(520.0, 260.0)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t / 0.05) + (0.7 * exp(-(t - 0.27) / 0.045) if t > 0.27 else 0.0)
		var a: float = c[0] * rng.randf_range(-1, 1) * env + c[1] * y[0] + c[2] * y[1]
		y[1] = y[0]
		y[0] = a
		out[i] = a
	return _normalise(out, 0.45)


## What you hear of other men (C6, #1375), synthesised stand-ins till there are recordings.
## A spent .45 case landing: on `boards` the brass rings and skips (two smaller bounces) over the
## plank's little knock; on dirt one dull tick, the ring choked.
static func _case_lands(rng: RandomNumberGenerator, boards: bool) -> PackedFloat32Array:
	var n := int(RATE * (0.45 if boards else 0.12))
	var out := PackedFloat32Array()
	out.resize(n)
	var hits: Array = [[0.0, 1.0], [0.11, 0.45], [0.19, 0.2]] if boards else [[0.0, 0.6]]
	var ring := 0.05 if boards else 0.006
	for h: Array in hits:
		var s0 := int(float(h[0]) * RATE)
		var f := rng.randf_range(0.97, 1.03)
		for i in range(s0, n):
			var t := float(i - s0) / RATE
			var v := (sin(TAU * 4100.0 * f * t) * 0.5 + sin(TAU * 6700.0 * f * t) * 0.3 + sin(TAU * 9300.0 * f * t) * 0.15) * exp(-t / ring)
			v += rng.randf_range(-1, 1) * exp(-t / 0.0008) * 0.6
			if boards:
				v += sin(TAU * 420.0 * t) * exp(-t / 0.008) * 0.35
			out[i] += v * float(h[1])
	return _normalise(out, 0.5)


## A man going down: the heavy thud of his trunk (falling in pitch), his arms and head landing a
## beat after, his clothes' scuff; on `boards` the floor booms hollow under him and the planks
## rattle, on dirt it's duller and short.
static func _body_falls(rng: RandomNumberGenerator, boards: bool) -> PackedFloat32Array:
	var n := int(RATE * 0.7)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for hit: Array in [[0.0, 1.0], [0.09, 0.45], [0.2, 0.3]]:
		var s0 := int(float(hit[0]) * RATE)
		for i in range(s0, n):
			var t := float(i - s0) / RATE
			lp += (rng.randf_range(-1, 1) - lp) * (0.12 if boards else 0.07)
			var v := sin(TAU * lerpf(90.0, 50.0, minf(t / 0.1, 1.0)) * t) * exp(-t / (0.1 if boards else 0.07))
			v += lp * exp(-t / 0.04) * 1.5
			if boards:
				for m: Array in [[115.0, 0.09, 0.6], [263.0, 0.05, 0.3], [505.0, 0.025, 0.2]]:
					v += sin(TAU * float(m[0]) * t) * exp(-t / float(m[1])) * float(m[2])
			out[i] += v * float(hit[1])
	return _normalise(out, 0.85)


## A revolver landing: the iron's clack and its short ring, the grips' knock, a bounce; on dirt the
## clack is dulled and it stays where it lands.
static func _gun_lands(rng: RandomNumberGenerator, boards: bool) -> PackedFloat32Array:
	var n := int(RATE * 0.4)
	var out := PackedFloat32Array()
	out.resize(n)
	var hits: Array = [[0.0, 1.0], [0.13, 0.4]] if boards else [[0.0, 0.8]]
	var ring := 0.03 if boards else 0.008
	for h: Array in hits:
		var s0 := int(float(h[0]) * RATE)
		for i in range(s0, n):
			var t := float(i - s0) / RATE
			var v := (sin(TAU * 1850.0 * t) * 0.5 + sin(TAU * 2950.0 * t) * 0.35 + sin(TAU * 4400.0 * t) * 0.2) * exp(-t / ring)
			v += rng.randf_range(-1, 1) * exp(-t / 0.002) * 0.7
			v += sin(TAU * (240.0 if boards else 120.0) * t) * exp(-t / 0.02) * 0.5
			out[i] += v * float(h[1])
	return _normalise(out, 0.7)


## Glass underfoot: a boot's weight grinding shards, a scatter of tiny high snaps and grit.
static func _glass_crunch(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.25)
	var out := PackedFloat32Array()
	out.resize(n)
	var hp := 0.0
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1, 1)
		hp = 0.7 * (hp + white - prev)
		prev = white
		out[i] = hp * smoothstep(0.0, 0.01, t) * exp(-t / 0.06) * 0.5
	for k in 18:
		var start := int(rng.randf_range(0.0, 0.15) * RATE)
		var f := rng.randf_range(3500.0, 9500.0)
		var level := rng.randf_range(0.15, 0.4)
		for i in range(start, mini(n, start + int(RATE * 0.02))):
			var t := float(i - start) / RATE
			out[i] += sin(TAU * f * t) * exp(-t / 0.004) * level
	return _normalise(out, 0.6)


## A glass set down on a bar: the knock of the wood and the glass's short ring.
static func _glass_down(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.3)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * 190.0 * t) * exp(-t / 0.02) * 0.8 + rng.randf_range(-1, 1) * exp(-t / 0.003) * 0.5 \
				+ (sin(TAU * 2900.0 * t) + 0.5 * sin(TAU * 4700.0 * t)) * exp(-t / 0.05) * 0.18
	return _normalise(out, 0.45)


static func _tink(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (sin(TAU * 4100.0 * t) * 0.5 + sin(TAU * 6300.0 * t) * 0.3) * exp(-t / 0.07) * 0.4
		out[i] += (sin(TAU * 3900.0 * (t - 0.18)) * 0.3) * exp(-maxf(t - 0.18, 0.0) / 0.05) * (1.0 if t > 0.18 else 0.0) * 0.4
	return out


## A clock's tick (#1030, the prop lab: WallClock): the escapement's pallet letting go a tooth, a tiny
## hard click with a brass ring, and the hollow walnut case answering it low and short.
static func _clock_tick(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.09)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (rng.randf_range(-1, 1) * exp(-t / 0.0008) * 0.7 + sin(TAU * 2650.0 * t) * exp(-t / 0.006) * 0.35
				+ sin(TAU * 5300.0 * t) * exp(-t / 0.003) * 0.12 + sin(TAU * 420.0 * t) * exp(-t / 0.012) * 0.3) * 0.5
	return out


## Breaking glass: a sharp crash, then pieces tinkling down.
## A bucket of water thrown and landing: a rushing slosh, then a slap and the patter of drops.
static func _splash(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 1.1)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.35
		lp2 += (lp - lp2) * 0.5
		var rush := (lp - lp2) * smoothstep(0.0, 0.08, t) * exp(-maxf(t - 0.08, 0.0) / 0.12)
		var slap := white * exp(-maxf(t - 0.28, 0.0) / 0.03) * (1.0 if t >= 0.28 else 0.0) * 0.8
		var patter := (white if rng.randf() < 0.02 else 0.0) * exp(-maxf(t - 0.3, 0.0) / 0.35) * (1.0 if t >= 0.3 else 0.0)
		out[i] = rush * 1.4 + slap + patter
	return _normalise(out, 0.7)


## Dipping a bucket in a trough: a gurgle of water running in.
static func _fill(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.2
		# Bubbles: short rising chirps every so often.
		phase += TAU * (300.0 + 900.0 * fmod(t * 7.0, 1.0)) / RATE
		var bubble := sin(phase) * exp(-fmod(t * 7.0, 1.0) * 6.0) * 0.35
		out[i] = (lp * 0.9 + bubble) * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.7, t)
	return _normalise(out, 0.45)


## Water on hot timber: a hiss that dies away.
static func _steam(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 1.4)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1.0, 1.0)
		var hp := white - prev
		prev = white
		out[i] = hp * exp(-t / 0.45) * (0.7 + 0.3 * sin(t * 37.0))
	return _normalise(out, 0.5)


static func _glass(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 1.3)
	var out := PackedFloat32Array()
	out.resize(n)
	var hp := 0.0
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1, 1)
		hp = 0.6 * (hp + white - prev)
		prev = white
		out[i] = hp * exp(-t / 0.05) * 0.9
	for k in 26:
		var start := int(rng.randf_range(0.02, 1.0) * RATE)
		var f := rng.randf_range(3000.0, 7500.0)
		var level := rng.randf_range(0.1, 0.35)
		for i in range(start, mini(n, start + int(RATE * 0.12))):
			var t := float(i - start) / RATE
			out[i] += sin(TAU * f * t) * exp(-t / 0.025) * level
	return _normalise(out, 0.9)


## A ball striking a body: a dull, wet slap with a low thump under it.
static func _flesh(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.25)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.18
		out[i] = lp * exp(-t / 0.018) * 1.4 + sin(TAU * lerpf(140.0, 70.0, minf(t / 0.08, 1.0)) * t) * exp(-t / 0.05) * 0.8
	return _normalise(out, 0.8)


## A boot or two hands landing on a man (PlayerShove): the dull thud of a body taking it through
## his clothes, lower and longer than a ball's slap, with the cloth's scuff on top.
static func _thump(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.3)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.08
		out[i] = sin(TAU * lerpf(95.0, 55.0, minf(t / 0.12, 1.0)) * t) * exp(-t / 0.07) \
				+ lp * exp(-t / 0.03) * 1.6
	return _normalise(out, 0.8)


## A swing that meets nothing: the air past a sleeve or a trouser leg, swelling and gone.
static func _whoosh(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.28)
	var out := PackedFloat32Array()
	out.resize(n)
	var bp := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.3
		bp += (lp - bp) * 0.25
		out[i] = (lp - bp) * sin(PI * t / 0.28)
	return _normalise(out, 0.4)


## The whiz of a tumbling ball (a ricochet) going by: tearing air coming fast, a tick as it's
## level with you, the pitch falling away behind. (A ball flying true snaps instead: `crack`.)
static func _zip(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.17)
	var out := PackedFloat32Array()
	out.resize(n)
	var bp := 0.0
	var prev := 0.0
	var level_at := 0.045  # level with you
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := rng.randf_range(-1, 1)
		bp = 0.75 * (bp + white - prev)
		prev = white
		# Swelling in fast, dying away slower.
		var env := pow(t / level_at, 2.0) if t < level_at else exp(-(t - level_at) / 0.035)
		phase += TAU * (2600.0 if t < level_at else lerpf(2600.0, 900.0, minf((t - level_at) / 0.06, 1.0))) / RATE
		var tick := exp(-absf(t - level_at) / 0.0015) * (1.0 if t >= level_at else 0.4)
		out[i] = (bp * 0.7 + sin(phase) * 0.45) * env + tick * rng.randf_range(0.6, 1.0) * 0.9
	return _normalise(out, 0.9)


## A ball passing close: the snap. A sharp N (an instant jump up, a straight fall through to as far
## below, an instant jump back), then its slap back off the ground a few milliseconds later and a
## short hiss.
static func _crack(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.09)
	var out := PackedFloat32Array()
	out.resize(n)
	var wave := 8  # samples (~0.36 ms)
	for echo: Array in [[0, 1.0], [int(RATE * 0.004), 0.45], [int(RATE * 0.011), 0.2]]:
		var start: int = echo[0]
		for k in wave:
			if start + k < n:
				out[start + k] += lerpf(1.0, -1.0, float(k) / float(wave - 1)) * float(echo[1])
	var lp := 0.0
	for i in range(wave, n):
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.6
		out[i] += lp * exp(-t / 0.012) * 0.25
	return _normalise(out, 0.95)


## A ball glancing off something: a hard spang where it strikes, then the whine of it tumbling
## away, falling in pitch and warbling as it turns over.
static func _ricochet(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var spang := rng.randf_range(-1, 1) * exp(-t / 0.004) + sin(TAU * 2900.0 * t) * exp(-t / 0.02) * 0.5
		var pitch := lerpf(3400.0, 1300.0, pow(minf(t / 0.45, 1.0), 0.7))
		phase += TAU * pitch / RATE
		var warble := 0.6 + 0.4 * sin(TAU * 38.0 * t)
		var whine := sin(phase) * warble * minf(t / 0.015, 1.0) * exp(-t / 0.18) * 0.7
		out[i] = spang + whine
	return _normalise(out, 0.85)


## Timber giving way: a few sharp splintering cracks and a woody groan under them.
static func _timber_crack(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.7)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in 5:
		var start := int(rng.randf_range(0.0, 0.12 + k * 0.05) * RATE)
		var level := rng.randf_range(0.4, 1.0)
		for i in range(start, mini(n, start + int(RATE * 0.03))):
			var t := float(i - start) / RATE
			out[i] += rng.randf_range(-1, 1) * exp(-t / 0.004) * level
	for i in n:
		var t := float(i) / RATE
		out[i] += sin(TAU * (95.0 + 30.0 * sin(t * 9.0)) * t) * exp(-t / 0.25) * 0.35
	return _normalise(out, 0.85)


## A boot into a shut door (#1882, DoorKick): the leaf's own mass booming low in its frame (a hollow,
## boxy thud: the planks as a drumhead), the heel's hard slap on top, the latch and hinges rattling.
static func _door_kick(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.55)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var f0 := rng.randf_range(62.0, 78.0)
	var f1 := f0 * rng.randf_range(2.6, 2.9)
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.18
		out[i] = sin(TAU * lerpf(f0 * 1.3, f0, minf(t / 0.05, 1.0)) * t) * exp(-t / 0.11) * 1.1 \
				+ sin(TAU * f1 * t) * exp(-t / 0.05) * 0.35 + lp * exp(-t / 0.012) * 1.8
	for k in 3:
		var start := int(rng.randf_range(0.03, 0.14) * RATE)
		var f := rng.randf_range(900.0, 1700.0)
		for i in range(start, mini(n, start + int(RATE * 0.04))):
			var t := float(i - start) / RATE
			out[i] += sin(TAU * f * t) * exp(-t / 0.008) * 0.18
	return _normalise(out, 0.9)


## Wood under a load it won't take long: a bar bending in its brackets, a slow stick-slip creak
## (fibres catching and letting go) over a low groan.
static func _wood_groan(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.8)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var f := rng.randf_range(150.0, 230.0)
	var next := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := minf(t / 0.06, 1.0) * exp(-t / 0.35)
		phase += TAU * f * (1.0 + 0.15 * sin(TAU * 3.0 * t)) / RATE
		out[i] = (sin(phase) + 0.4 * sin(phase * 2.03)) * env * 0.5
		if t >= next:
			next = t + rng.randf_range(0.008, 0.03)
			var len := int(RATE * 0.003)
			for j in range(i, mini(n, i + len)):
				out[j] += rng.randf_range(-1, 1) * env * 0.6
	return _normalise(out, 0.8)


## Wood splitting along its grain: a sharp crack, then a ripping run of fibres tearing, dry and
## fast, dying out down the board.
static func _wood_split(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 0.6)
	var out := PackedFloat32Array()
	out.resize(n)
	var run := rng.randf_range(0.12, 0.3)
	var t_next := 0.0
	for i in n:
		var t := float(i) / RATE
		if t < 0.004:
			out[i] += rng.randf_range(-1, 1) * 1.2
		if t > 0.004 and t < 0.004 + run and t >= t_next:
			t_next = t + rng.randf_range(0.002, 0.012) * (1.0 + t * 4.0)
			var level := rng.randf_range(0.3, 0.9) * (1.0 - (t - 0.004) / run)
			for j in range(i, mini(n, i + int(RATE * 0.004))):
				var tt := float(j - i) / RATE
				out[j] += rng.randf_range(-1, 1) * exp(-tt / 0.0012) * level
		out[i] += sin(TAU * 130.0 * t) * exp(-t / 0.09) * 0.25
	return _normalise(out, 0.9)


## Heavy timber hitting the ground: a deep thump, clatter of boards after it.
static func _timber_crash(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.12
		out[i] = lp * exp(-t / 0.12) * 1.2 + sin(TAU * lerpf(70.0, 45.0, minf(t / 0.2, 1.0)) * t) * exp(-t / 0.15)
	for k in 7:
		var start := int(rng.randf_range(0.05, 0.7) * RATE)
		var f := rng.randf_range(180.0, 420.0)
		for i in range(start, mini(n, start + int(RATE * 0.08))):
			var t := float(i - start) / RATE
			out[i] += (sin(TAU * f * t) * 0.5 + rng.randf_range(-0.5, 0.5)) * exp(-t / 0.02) * 0.4
	return _normalise(out, 0.9)


## A fire going: a low roar with crackles and pops in it. Loops.
static func _fire(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * 3.0)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var white := rng.randf_range(-1, 1)
		lp += (white - lp) * 0.05
		lp2 += (lp - lp2) * 0.3
		var t := float(i) / RATE
		out[i] = lp2 * (0.8 + 0.2 * sin(TAU * 0.7 * t)) * 1.5
	for k in 70:
		var start := rng.randi_range(0, n - 400)
		var level := rng.randf_range(0.2, 0.9)
		for i in range(start, mini(n, start + int(RATE * 0.006))):
			var t := float(i - start) / RATE
			out[i] += rng.randf_range(-1, 1) * exp(-t / 0.0015) * level
	return _normalise(out, 0.6)


## Below this nothing is kept: a monitor's own speaker drops out on deep bass and blanks the
## screen with it (2026-09-29), and nothing small plays it anyway. tests/test_sounds.gd checks.
const LOW_CUT_HZ := 45.0


## A fourth-order Butterworth high-pass at LOW_CUT_HZ (two biquads, Q 0.5412 and 1.3066; RBJ's
## cookbook), run forward, the peak put back where the sound had it.
static func _no_sub_bass(s: PackedFloat32Array, rate := RATE) -> PackedFloat32Array:
	var peak := 0.0
	for v in s:
		peak = maxf(peak, absf(v))
	for q: float in [0.5412, 1.3066]:
		var w := TAU * LOW_CUT_HZ / rate
		var alpha := sin(w) / (2.0 * q)
		var c := cos(w)
		var a0 := 1.0 + alpha
		var b0 := (1.0 + c) * 0.5 / a0
		var b1 := -(1.0 + c) / a0
		var b2 := b0
		var a1 := -2.0 * c / a0
		var a2 := (1.0 - alpha) / a0
		var x1 := 0.0
		var x2 := 0.0
		var y1 := 0.0
		var y2 := 0.0
		for i in s.size():
			var x := s[i]
			var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
			x2 = x1
			x1 = x
			y2 = y1
			y1 = y
			s[i] = y
	var now := 0.0001
	for v in s:
		now = maxf(now, absf(v))
	for i in s.size():
		s[i] *= peak / now
	return s


static func _normalise(s: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var m := 0.0001
	for v in s:
		m = maxf(m, absf(v))
	for i in s.size():
		s[i] = s[i] / m * peak
	return s


static func _to_wav(s: PackedFloat32Array, rate := RATE) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


## Harlan's notebook (#1886): the leaves' dry rustle. Opening: the book drawn out, a leaf slid over
## and laid flat (two soft swells of paper hiss, crinkles in them); shutting: one swell and the
## boards' soft pat. Paper is all top: the hiss is noise with its lows taken off, roughed by sparse
## crinkles, under a slow envelope.
static func _page(rng: RandomNumberGenerator, opening: bool) -> PackedFloat32Array:
	var rate := HI_RATE
	var dur := 0.46 if opening else 0.3
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var swells: Array = [[0.03, 0.16, 0.7], [0.2, 0.18, 1.0]] if opening else [[0.0, 0.16, 0.9]]
	var lp := 0.0
	var lp2 := 0.0
	var crink := 0.0
	for i in n:
		var t := float(i) / rate
		var env := 0.0
		for sw: Array in swells:
			var x := (t - float(sw[0])) / float(sw[1])
			if x > 0.0 and x < 1.0:
				env += float(sw[2]) * sin(PI * x) * sin(PI * x)
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * 0.08
		lp2 += (w - lp2) * 0.6
		var hiss := lp2 - lp  # a band round 2-8 kHz
		if rng.randf() < 0.004 * env:
			crink = rng.randf_range(0.6, 1.0)
		crink *= 0.93
		out[i] = (hiss * (0.6 + 0.4 * rng.randf()) + crink * rng.randf_range(-1.0, 1.0)) * env
	if not opening:  # the boards meeting
		var at := int(rate * 0.17)
		for i in range(at, n):
			var t := float(i - at) / rate
			out[i] += 0.5 * sin(TAU * 140.0 * t) * exp(-t / 0.025)
	return _normalise(out, 0.5)
