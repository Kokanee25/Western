extends TestCase
## GameAudio (the sound lab): a sound heard from where it happened. It comes late by the distance
## over the speed of sound, duller the further, rings inside a room, is muffled through a wall (not
## through a man), and outdoors slaps back off a front.

var world: Node3D
var ears: Camera3D


func before_each() -> void:
	# The sounds' holder is the root viewport's, shared by every test in the process: what earlier
	# tests left sounding (a fire's glass, a building's timbers) would count toward this test's
	# crowds (#1161: three checks failed by shard order).
	var holder := get_viewport().get_node_or_null(^"GameAudio")
	if holder != null:
		for c: Node in holder.get_children():
			if c is AudioStreamPlayer3D:
				(c as AudioStreamPlayer3D).stop()
				c.free()
	GameAudio.forget_volley()
	world = Node3D.new()
	add_child(world)
	_box(Vector3(0, -0.5, 0), Vector3(200, 1, 200))  # the ground
	ears = Camera3D.new()
	world.add_child(ears)
	ears.make_current()
	await physics_frames(2)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	b.add_child(shape)
	world.add_child(b)
	b.global_position = at
	return b


func test_it_arrives_late_by_the_distance() -> void:
	ears.global_position = Vector3(0, 1.6, 0)
	var p := GameAudio.play(world, &"report", Vector3(34.3, 1.6, 0))
	check(p != null and not p.playing, "34 m off, it hasn't started yet")
	await physics_frames(int(0.08 * Engine.physics_ticks_per_second))
	check(not p.playing, "nor 0.08 s later")
	await physics_frames(int(0.04 * Engine.physics_ticks_per_second) + 2)
	check(p.playing, "it has by 0.1 s (34.3 m / 343 m/s)")
	var near := GameAudio.play(world, &"report", Vector3(0.5, 1.6, 0))
	check(near.playing, "half a metre off, at once")


func test_the_air_takes_the_highs() -> void:
	check_near(GameAudio.air_cutoff(0.0), 20000.0, 1.0, "nothing lost at the source")
	check(GameAudio.air_cutoff(80.0) < GameAudio.air_cutoff(20.0), "duller at 80 m than at 20")
	check(GameAudio.air_cutoff(20.0) < 15000.0, "and already a little at 20")


func test_inside_a_room_and_through_its_wall() -> void:
	# A room 8 x 8 x 4 with a roof, walls all round.
	_box(Vector3(0, 4.1, 0), Vector3(8.4, 0.2, 8.4))
	_box(Vector3(4.1, 2, 0), Vector3(0.2, 4, 8.4))
	_box(Vector3(-4.1, 2, 0), Vector3(0.2, 4, 8.4))
	_box(Vector3(0, 2, 4.1), Vector3(8.4, 4, 0.2))
	_box(Vector3(0, 2, -4.1), Vector3(8.4, 4, 0.2))
	await physics_frames(2)
	check(GameAudio.inside(world, Vector3(0, 1.5, 0)), "under its roof, walled every way: inside")
	check(not GameAudio.inside(world, Vector3(20, 1.5, 0)), "out in the open: not")
	check(GameAudio.walled(world, Vector3(10, 1.6, 0), Vector3(0, 1.5, 0)), "a wall between the street and the room")
	check(not GameAudio.walled(world, Vector3(2, 1.6, 0), Vector3(0, 1.5, 0)), "none inside it")
	ears.global_position = Vector3(10, 1.6, 0)
	var p := GameAudio.play(world, &"report", Vector3(0, 1.5, 0))
	check_eq(p.bus, &"RoomMuffled", "a shot in the room heard from the street: the room, through its wall")
	ears.global_position = Vector3(2, 1.6, 0)
	p = GameAudio.play(world, &"report", Vector3(0, 1.5, 0))
	check_eq(p.bus, &"Room", "heard inside: the room")


func test_a_man_is_not_a_wall() -> void:
	var man := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	shape.shape = cap
	man.add_child(shape)
	world.add_child(man)
	man.global_position = Vector3(5, 1, 0)
	await physics_frames(2)
	check(not GameAudio.walled(world, Vector3(10, 1.0, 0), Vector3(0, 1.0, 0)), "a man between is looked past")


func test_it_slaps_back_off_a_front() -> void:
	# A front 6 m high, 5 m south of the shot; the ears 10 m east of it.
	_box(Vector3(0, 3, 5.1), Vector3(40, 6, 0.2))
	await physics_frames(2)
	ears.global_position = Vector3(10, 1.6, 0)
	var s := GameAudio.slaps(world, Vector3(0, 1.5, 0))
	check_eq(s.size(), 1, "one front, one slap")
	if s.size() == 1:
		check((s[0].at as Vector3).distance_to(Vector3(0, 1.5, 10.0)) < 0.1, "from the shot mirrored in the front")
	# A post is not a front.
	world.get_child(world.get_child_count() - 1).queue_free()
	_box(Vector3(0, 0.5, 5.0), Vector3(0.2, 1.0, 0.2))
	await physics_frames(2)
	check(GameAudio.slaps(world, Vector3(0, 0.6, 0)).is_empty(), "a post a metre high throws nothing back")


func test_a_charge_thumps_rolls_and_rains_down() -> void:
	BlastSounds.use(0)  # the synthesised blast (the fallback)
	ears.global_position = Vector3(0, 1.6, 0)
	var made: Array[AudioStreamPlayer3D] = []
	var note := func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			made.append(n)
	get_tree().node_added.connect(note)
	GameAudio.blast(world, Vector3(30, 0.2, 0), 0.2)
	get_tree().node_added.disconnect(note)
	var of := func(id: StringName) -> Array:
		return made.filter(func(p: AudioStreamPlayer3D) -> bool: return p.stream == SynthSounds.get_sound(id))
	check(of.call(&"blast").size() >= 1 and of.call(&"blast_roll").size() == 1, "the blast and its roll")
	var debris: Array = of.call(&"impact_dirt") + of.call(&"impact_wood")
	check_eq(debris.size(), GameAudio.t().debris_count, "a stick's worth of clods and splinters")
	check(debris.all(func(p: AudioStreamPlayer3D) -> bool: return not p.playing), "none of it down yet")
	await physics_frames(int(3.0 * Engine.physics_ticks_per_second))
	check(debris.all(func(p: AudioStreamPlayer3D) -> bool: return not is_instance_valid(p) or p.playing),
			"all of it down within 3 s (landed and done, or landing)")
	BlastSounds.use(-1)


## The recorded blast (#596): each layer of the set plays, placed like any sound; the crack is
## full only close, the sub further than the boom; dirt rains down after; with no building near,
## no boards, glass or groan.
func test_a_recorded_charge_plays_its_layers() -> void:
	var rec := {}
	for layer: StringName in BlastSounds.LAYERS:
		rec[layer] = SynthSounds.get_sound(&"thump").duplicate()
	BlastSounds.inject(99, rec)
	BlastSounds.use(99)
	GameAudio.forget_volley()
	check_eq(BlastSounds.active(), 99, "set 99 in play")
	ears.global_position = Vector3(0, 1.6, 0)
	var made: Array[AudioStreamPlayer3D] = []
	var note := func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			made.append(n)
	get_tree().node_added.connect(note)
	GameAudio.blast(world, Vector3(30, 0.2, 0), 0.2)
	get_tree().node_added.disconnect(note)
	BlastSounds.use(-1)
	var of := func(layer: StringName) -> Array:
		return made.filter(func(p: AudioStreamPlayer3D) -> bool: return p.stream == rec[layer])
	for layer: StringName in [&"crack", &"boom", &"sub", &"roll"]:
		check(of.call(layer).size() >= 1, "the %s plays" % layer)
	check(not made.any(func(p: AudioStreamPlayer3D) -> bool: return p.stream == SynthSounds.get_sound(&"blast")),
			"nothing synthesised for the blast itself")
	var crack: AudioStreamPlayer3D = of.call(&"crack")[0]
	var boom: AudioStreamPlayer3D = of.call(&"boom")[0]
	var sub: AudioStreamPlayer3D = of.call(&"sub")[0]
	check(crack.unit_size < boom.unit_size and boom.unit_size < sub.unit_size, "crack close, boom, sub furthest")
	check_eq(of.call(&"debris_dirt").size(), 2, "dirt raining down")
	check(of.call(&"debris_wood").is_empty() and of.call(&"groan").is_empty(), "no building near: no boards, no groan")
	check(not crack.playing, "30 m off: not heard yet (sound's 0.09 s)")


## A wall coming down was 108 sounds at once: of one breaking sound only `limit` play, the
## nearest; past `max_voices` the quietest gives way to a louder one.
func test_a_crowd_keeps_its_loudest() -> void:
	ears.global_position = Vector3(0, 1.6, 0)
	var made: Array[AudioStreamPlayer3D] = []
	for i in 8:
		var p := GameAudio.play(world, &"glass", Vector3(4.0 + i * 3.0, 1.6, 0), {"limit": 4})
		if p:
			made.append(p)
	var live := made.filter(func(p: AudioStreamPlayer3D) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion())
	check_eq(live.size(), 4, "four panes at once, not eight")
	# Nearer ones coming after push out the furthest.
	var near := GameAudio.play(world, &"glass", Vector3(2.0, 1.6, 0), {"limit": 4})
	check(near != null, "a nearer pane is heard")
	var far := GameAudio.play(world, &"glass", Vector3(60.0, 1.6, 0), {"limit": 4})
	check(far == null, "a further one isn't")
	var holder := get_viewport().get_node(^"GameAudio")
	var panes := holder.get_children().filter(func(c: Node) -> bool:
			return c is AudioStreamPlayer3D and not c.is_queued_for_deletion() and (c as AudioStreamPlayer3D).stream == SynthSounds.get_sound(&"glass"))
	check_eq(panes.size(), 4, "still four")
	var furthest := 0.0
	for p: AudioStreamPlayer3D in panes:
		furthest = maxf(furthest, p.global_position.x)
	check(furthest < 14.0, "the four nearest (furthest at %.0f m)" % furthest)


## The game's sets of recordings (assets/audio/blast/sets.json, #596): every file each names
## loads, and each set has at least its boom and roll.
func test_every_recorded_set_loads() -> void:
	var sets := BlastSounds.sets()
	for n: String in sets:
		if not int(n) in [1, 2, 3]:
			continue
		for layer: StringName in BlastSounds.LAYERS:
			for i in BlastSounds.files(int(n), layer).size():
				check(BlastSounds.stream(int(n), layer, i) != null, "set %s's %s %d loads" % [n, layer, i])
		check(BlastSounds.stream(int(n), &"boom") != null and BlastSounds.stream(int(n), &"roll") != null,
				"set %s has a boom and a roll" % n)


## The recorded guns (#1350): set 0 is every gun synthesised; the game's set (100, Sean's picks)
## has the Colt and falls back for the rest; with a set, each gun's near takes play in turn for its
## report and its slaps, its far take for the roll, and a gun or layer it lacks stays synthesised.
func test_a_recorded_gun_plays_its_takes_and_falls_back() -> void:
	GunSounds.use(-1)
	check_eq(GameAudio.t().gun_set, 100, "the game plays Sean's picks")
	check(GunSounds.take(&"report") != null, "the Colt is recorded")
	check(GunSounds.take(&"report_big") == null and GunSounds.take(&"report_rifle") == null,
			"the coach gun and the Winchester not picked yet: synthesised")
	GunSounds.use(0)
	check_eq(GunSounds.active(), 0, "set 0: no recorded set in play")
	check(GunSounds.take(&"report") == null, "nothing recorded with set 0")
	var a := SynthSounds.get_sound(&"thump").duplicate()
	var b := SynthSounds.get_sound(&"thump").duplicate()
	var roll := SynthSounds.get_sound(&"thump").duplicate()
	GunSounds.inject(98, {&"colt": {&"near": [a, b]}, &"winchester": {&"near": [a], &"far": [roll]}})
	GunSounds.use(98)
	ears.global_position = Vector3(0, 1.6, 0)
	var made: Array[AudioStreamPlayer3D] = []
	var note := func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			made.append(n)
	get_tree().node_added.connect(note)
	GameAudio.gunshot(world, Vector3(10, 1.5, 0))
	var first := made.duplicate()
	made.clear()
	GameAudio.gunshot(world, Vector3(10, 1.5, 0))
	var second := made.duplicate()
	made.clear()
	GameAudio.gunshot(world, Vector3(10, 1.5, 0), true)
	var coach := made.duplicate()
	made.clear()
	GameAudio.gunshot(world, Vector3(10, 1.5, 0), false, &"report_rifle", &"rolling_rifle")
	var rifle := made.duplicate()
	get_tree().node_added.disconnect(note)
	GunSounds.use(-1)
	var has := func(list: Array, s: AudioStream) -> bool:
		return list.any(func(p: AudioStreamPlayer3D) -> bool: return p.stream == s)
	check(has.call(first, a) and not has.call(first, SynthSounds.get_sound(&"report")), "the Colt's first take, not the synthesised report")
	check(has.call(first, SynthSounds.get_sound(&"rolling")), "no recorded roll for the Colt: the synthesised roll")
	check(has.call(second, b) and not has.call(second, a), "the next shot the next take")
	check(has.call(coach, SynthSounds.get_sound(&"report_big")) and has.call(coach, SynthSounds.get_sound(&"rolling_big")),
			"the set has no coach gun: it stays synthesised")
	check(has.call(rifle, a) and has.call(rifle, roll), "the Winchester's take and its recorded roll")


## The game's recorded gun sets (assets/audio/guns/sets.json, #1350): every file each names loads,
## sets 1-5 have a near take for all three guns, the rest (one gun's tries, the game's picks) some.
func test_every_recorded_gun_set_loads() -> void:
	var sets := GunSounds.sets()
	check(sets.size() >= 1, "at least one recorded gun set")
	for n: String in sets:
		var guns: Array[StringName] = [&"colt", &"coach_gun", &"winchester"]
		for gun: StringName in guns:
			if int(n) in [1, 2, 3, 4, 5]:
				check(GunSounds.files(int(n), gun, &"near").size() >= 1, "set %s has the %s's report" % [n, gun])
			for layer: StringName in [&"near", &"far"]:
				for f: String in GunSounds.files(int(n), gun, layer):
					check(GunSounds.stream(GunSounds.DIR + f) != null, "set %s's %s loads" % [n, f])


## Charges fired together (#647's bundles on one plunger) are one volley: each its own crack and
## boom, pitched apart so they don't comb into a flange; the sub and the roll once, grown.
func test_charges_fired_together_are_one_volley() -> void:
	var rec := {}
	for layer: StringName in [&"crack", &"boom", &"sub", &"roll"]:
		rec[layer] = SynthSounds.get_sound(&"thump").duplicate()
	BlastSounds.inject(98, rec)
	BlastSounds.use(98)
	GameAudio.forget_volley()
	ears.global_position = Vector3(0, 1.6, 0)
	var made: Array[AudioStreamPlayer3D] = []
	var note := func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			made.append(n)
	get_tree().node_added.connect(note)
	for x: float in [30.0, 36.0, 42.0]:
		GameAudio.blast(world, Vector3(x, 0.2, 0), 1.6)
	get_tree().node_added.disconnect(note)
	BlastSounds.use(-1)
	var of := func(layer: StringName) -> Array:
		return made.filter(func(p: AudioStreamPlayer3D) -> bool: return p.stream == rec[layer])
	check_eq(of.call(&"crack").size(), 3, "three cracks, one a charge")
	check_eq(of.call(&"boom").size(), 3, "three booms")
	check_eq(of.call(&"sub").size(), 1, "one sub for the volley")
	check_eq(of.call(&"roll").size(), 1, "one roll for the volley")
	var pitches := {}
	for p: AudioStreamPlayer3D in of.call(&"boom"):
		pitches[snappedf(p.pitch_scale, 0.001)] = true
	check_eq(pitches.size(), 3, "each boom pitched its own (%s)" % str(pitches.keys()))
	var sub: AudioStreamPlayer3D = of.call(&"sub")[0]
	check(sub.volume_db > GameAudio.t().rec_sub_db + 4.0, "the sub grown by the two that joined (%.1f dB)" % sub.volume_db)
	# A charge well after the volley starts its own.
	await physics_frames(int(GameAudio.t().volley_s * Engine.physics_ticks_per_second) + 5)
	made.clear()
	BlastSounds.use(98)
	get_tree().node_added.connect(note)
	GameAudio.blast(world, Vector3(30, 0.2, 0), 0.2)
	get_tree().node_added.disconnect(note)
	BlastSounds.use(-1)
	check_eq(of.call(&"sub").size(), 1, "a later charge has its own sub")
