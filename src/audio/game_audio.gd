class_name GameAudio
## Where a sound is heard from (the sound lab, docs/briefs/sound-lab.md): a sound is played where it
## happened and reaches the ears as it would. It arrives late by the distance over the speed of
## sound; the air takes its highs the further it goes; inside a building it rings in the room (the
## Room bus); a wall between muffles it (Muffled); outdoors it slaps back off the nearest fronts. All
## worked out once, when the sound starts, from where the ears are then (the current
## AudioListener3D, else the camera).
##
## `--old-sound` puts the gunshots back as they were before the lab (one sample, placed only by
## distance): the lab's "before", from the same build.

const SPEED_OF_SOUND := 343.0  ## m/s at 20 °C
## Inside: a roof within this overhead and a wall every way within ROOM_REACH.
const ROOF_REACH := 9.0
const ROOM_REACH := 22.0
## Reflections: the fronts within this of the source.
const SLAP_REACH := 35.0
## The ears are this much nearer than the source before a wall between counts (the shooter's own
## gun is never behind his hat brim).
const WALL_MARGIN := 0.4
## A wall is wider than this each side of the line to a sound (a post or a pipe isn't): see `walled`.
const SIDE_M := 0.4

static var _tuning: SoundTuning
static var _on := true
static var _checked := false
static var _buses_made := false


static func enabled() -> bool:
	if not _checked:
		_checked = true
		_on = not ("--old-sound" in OS.get_cmdline_user_args())
	return _on


## The dials (config/sound.tres).
static func t() -> SoundTuning:
	if _tuning == null:
		_tuning = load("res://config/sound.tres")
	return _tuning


## A gun going off at `at`: the report (its blast, close), the roll of it (the boom that carries,
## and the hills sending it back), and outdoors the slap off the fronts. `big` for the coach gun.
static func gunshot(host: Node, at: Vector3, big := false, near_id := &"", far_id := &"") -> void:
	var near := near_id if near_id != &"" else (&"report_big" if big else &"report")
	var far := far_id if far_id != &"" else (&"rolling_big" if big else &"rolling")
	var k := t()
	var heard := play(host, near, at, {"unit_size": k.report_unit_size, "volume_db": k.report_db, "max_db": k.report_db})
	play(host, far, at, {"unit_size": k.roll_unit_size, "volume_db": k.roll_db, "max_db": k.roll_max_db, "panning": 0.5})
	if heard and not heard.get_meta(&"inside", false):
		for s: Dictionary in slaps(host, at):
			play(host, near, s.at, {"unit_size": k.report_unit_size, "volume_db": k.report_db + k.slap_db,
					"max_db": k.report_db + k.slap_db, "walls": false})


## A charge of `kg` going off at `at`: the blast (full within a few metres, more for a bigger
## charge), its roll off the hills, outdoors the slap off the fronts, and what it threw coming down
## round it over the next seconds (clods and splinters, each placed and late by its own distance).
static func blast(host: Node, at: Vector3, kg: float) -> void:
	var k := t()
	var size := pow(maxf(kg, 0.01) / 0.2, 1.0 / 3.0)
	var rec_set := BlastSounds.active()
	if rec_set > 0:
		_blast_recorded(host, at, size, rec_set)
		return
	var heard := play(host, &"blast", at, {"unit_size": k.blast_unit_size * size, "volume_db": 6.0, "max_db": 6.0})
	play(host, &"blast_roll", at, {"unit_size": k.blast_roll_unit_size * size, "volume_db": k.blast_roll_db,
			"max_db": k.blast_roll_max_db, "panning": 0.4})
	if heard and not heard.get_meta(&"inside", false):
		for s: Dictionary in slaps(host, at):
			play(host, &"blast", s.at, {"unit_size": k.blast_unit_size * size, "volume_db": 6.0 + k.slap_db,
					"max_db": 6.0 + k.slap_db, "walls": false})
	var holder := _holder(host)
	if holder == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(at.round()))
	for i in int(round(k.debris_count * size)):
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.5, 9.0) * size
		var where := at + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var id := &"impact_wood" if i % 3 == 2 else &"impact_dirt"
		var db := rng.randf_range(-16.0, -6.0)
		play(holder, id, where, {"volume_db": db, "normal": Vector3.UP, "after": rng.randf_range(0.5, 2.8)})


## The blast from a set of recordings (BlastSounds): crack, boom and sub at the charge, the roll
## off the hills, outdoors the boom slapping back off the fronts; then what it threw pattering down
## round it (dirt always; boards and glass with a building near), and the nearest building's
## timbers groaning as it settles. Which take of each layer plays is by where it went off, so a
## seeded run sounds the same twice.
static func _blast_recorded(host: Node, at: Vector3, size: float, rec_set: int) -> void:
	var k := t()
	var take := absi(hash(Vector3i(at.round())))
	var rec := func(layer: StringName, i := 0) -> AudioStream: return BlastSounds.stream(rec_set, layer, take + i)
	# Charges fired together (bundles on one plunger, #647) are one volley: the same recording from
	# a few metres apart lands a few ms apart and combs into a hollow flange, not a bigger bang. So
	# each charge keeps its own crack and boom, each pitched apart (a stick never sounds the same
	# twice either), while the sub and the roll play once and grow (one bigger thunder).
	var join := _join_volley(at)
	var pitch: float = [1.0, 0.93, 1.07, 0.88, 1.12][mini(join, 4)] * (0.97 + 0.06 * float(take % 101) / 100.0)
	var boom: AudioStream = rec.call(&"boom")
	var heard := play(host, &"blast", at, {"stream": boom, "unit_size": k.blast_unit_size * size,
			"volume_db": k.rec_boom_db, "max_db": k.rec_boom_db, "pitch": pitch})
	if rec.call(&"crack"):
		play(host, &"blast", at, {"stream": rec.call(&"crack"), "unit_size": k.rec_crack_unit_size * size,
				"volume_db": k.rec_crack_db, "max_db": k.rec_crack_db, "pitch": pitch})
	if join > 0:
		for key: String in ["sub", "roll"]:
			var p: Variant = _volley.get(key)
			if is_instance_valid(p) and int(_volley.n) <= k.volley_grow_max:
				(p as AudioStreamPlayer3D).volume_db += k.volley_db
				(p as AudioStreamPlayer3D).max_db += k.volley_db
	else:
		if rec.call(&"sub"):
			_volley.sub = play(host, &"blast", at, {"stream": rec.call(&"sub"), "unit_size": k.rec_sub_unit_size * size,
					"volume_db": k.rec_sub_db, "max_db": k.rec_sub_db, "panning": 0.2, "pitch": pitch})
		_volley.roll = play(host, &"blast_roll", at, {"stream": rec.call(&"roll"), "unit_size": k.blast_roll_unit_size * size,
				"volume_db": k.rec_roll_db, "max_db": k.rec_roll_max_db, "panning": 0.4, "pitch": pitch})
	if heard and join == 0 and not heard.get_meta(&"inside", false):
		for s: Dictionary in slaps(host, at):
			play(host, &"blast", s.at, {"stream": boom, "unit_size": k.blast_unit_size * size,
					"volume_db": k.rec_boom_db + k.slap_db, "max_db": k.rec_boom_db + k.slap_db, "walls": false})
	var holder := _holder(host)
	if holder == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = take
	var near := _nearest_structure(holder, at, k.rec_groan_reach)
	var layers: Array[StringName] = [&"debris_dirt", &"debris_dirt"]
	if near.size() > 0 and near.d < k.rec_wood_reach:
		layers.append_array([&"debris_wood", &"debris_glass"])
	for i in layers.size():
		var s: AudioStream = rec.call(layers[i], i)
		if s == null:
			continue
		var a := rng.randf() * TAU
		var where := at + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(1.0, 5.0) * size
		play(holder, layers[i], where, {"stream": s, "volume_db": k.rec_debris_db + rng.randf_range(-3.0, 0.0),
				"unit_size": 6.0, "normal": Vector3.UP, "after": rng.randf_range(0.25, 0.7)})
	if near.size() > 0 and join == 0 and rec.call(&"groan"):
		play(holder, &"groan", near.at, {"stream": rec.call(&"groan"), "unit_size": 10.0 * size,
				"volume_db": k.rec_groan_db, "max_db": k.rec_groan_db, "after": rng.randf_range(0.8, 1.6)})


## The volley a charge going off at `at` now belongs to: 0 if it starts one, else how many went
## before it (within SoundTuning.volley_s of the first, on the physics clock, and volley_m of it).
static var _volley := {}


## For tests: the next charge starts a volley of its own.
static func forget_volley() -> void:
	_volley = {}


static func _join_volley(at: Vector3) -> int:
	var k := t()
	var now := Engine.get_physics_frames()
	if not _volley.is_empty() and now - int(_volley.frame) <= int(round(k.volley_s * Engine.physics_ticks_per_second)) \
			and (_volley.at as Vector3).distance_to(at) <= k.volley_m:
		_volley.n = int(_volley.n) + 1
		return int(_volley.n) - 1
	_volley = {"frame": now, "at": at, "n": 1}
	return 0


## The structure nearest `at` within `reach` (by its bounds): {at: its nearest point, d}, else {}.
static func _nearest_structure(holder: Node, at: Vector3, reach: float) -> Dictionary:
	var best := {}
	for n: Node in holder.get_tree().get_nodes_in_group(&"structures"):
		var st := n as Structure
		if st == null or not st.is_inside_tree():
			continue
		var b := st.bounds()
		var p := at.clamp(b.position, b.end)
		var d := p.distance_to(at)
		if d < reach and (best.is_empty() or d < float(best.d)):
			best = {"at": p, "d": d}
	return best


## Play `id` at `at` as heard from the ears. `o`: unit_size (6), volume_db (0), max_db (3),
## panning (1), pitch (1: its pitch_scale), stream (a recording to play in place of the synthesised `id`), delay (true: distance / the speed of sound; an image source is already the reflected
## path's length away), after (seconds more before it starts), walls (true: the room and the walls by
## where it is), normal (the face a sound made on a surface came off).
static func play(host: Node, id: StringName, at: Vector3, o := {}) -> AudioStreamPlayer3D:
	if host == null or not host.is_inside_tree():
		return null
	var holder := _holder(host)
	if holder == null:
		return null
	_make_buses()
	var ears := ears_of(host)
	var d := ears.global_position.distance_to(at) if ears else 0.0
	var p := AudioStreamPlayer3D.new()
	var rec: AudioStream = o.get("stream")
	p.stream = rec if rec else SynthSounds.get_sound(id)
	p.unit_size = float(o.get("unit_size", 6.0))
	p.volume_db = float(o.get("volume_db", 0.0))
	p.max_db = float(o.get("max_db", 3.0))
	if ears and not _room_for(holder, p, at, ears.global_position, int(o.get("limit", 0))):
		p.free()
		return null
	p.panning_strength = float(o.get("panning", 1.0))
	p.pitch_scale = float(o.get("pitch", 1.0))
	p.attenuation_filter_cutoff_hz = air_cutoff(d)
	if bool(o.get("walls", true)) and ears:
		place(p, holder, at, ears.global_position, o.get("normal", Vector3.ZERO))
	holder.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	var delay := (d / SPEED_OF_SOUND if bool(o.get("delay", true)) else 0.0) + float(o.get("after", 0.0))
	if delay < 0.5 / Engine.physics_ticks_per_second:
		p.play()
	else:
		# Straight to its own play(): a sound freed before its time (the voice limit) takes the
		# connection with it.
		holder.get_tree().create_timer(delay, false, true).timeout.connect(p.play)
	return p


## Put `p` on the bus for where it is and where the ears are: Room inside, Muffled with a wall
## between (RoomMuffled both). A sound made on a surface (a ball striking it) is judged from a hand's
## breadth off it along `normal`, or the surface itself would be the wall.
static func place(p: AudioStreamPlayer3D, holder: Node3D, at: Vector3, ears: Vector3, normal := Vector3.ZERO) -> void:
	var kind := room(holder, at)
	var blocked := walled(holder, ears, at + normal * 0.25)
	p.set_meta(&"inside", kind != &"")
	p.set_meta(&"walled", blocked)
	p.bus = bus_for(kind, blocked)


## The bus for a sound in a room of `kind` (`room`: "", small, big), with a wall between or not:
## Room / RoomSmall inside, Muffled with a wall between, RoomMuffled / RoomSmallMuffled both.
static func bus_for(kind: StringName, blocked: bool) -> StringName:
	_make_buses()
	match kind:
		&"small": return &"RoomSmallMuffled" if blocked else &"RoomSmall"
		&"big": return &"RoomMuffled" if blocked else &"Room"
	return &"Muffled" if blocked else &"Master"


## A looping sound that stays (a fire): placed again as it or the ears move (no delay; it goes on).
static func replace_loop(p: AudioStreamPlayer3D) -> void:
	if not GameAudio.enabled() or not p.is_inside_tree():
		return
	var ears := ears_of(p)
	if ears:
		place(p, p, p.global_position, ears.global_position)
		p.attenuation_filter_cutoff_hz = air_cutoff(ears.global_position.distance_to(p.global_position))


## Room for one more (the sound lab: a wall coming down was 108 sounds at once, the same two over
## and over, and ~1.8 ms of mixing at Sean's): at most `max_voices` placed sounds at once (playing or
## on their way), and at most `limit` of this one. When full, the quietest at the ears gives way,
## or the new one isn't played if it's the quietest.
static func _room_for(holder: Node, p: AudioStreamPlayer3D, at: Vector3, ears: Vector3, limit: int) -> bool:
	var mine := _level(p.unit_size, p.volume_db, p.max_db, at.distance_to(ears))
	var all := holder.get_children().filter(func(c: Node) -> bool:
			return c is AudioStreamPlayer3D and not c.is_queued_for_deletion())
	if limit > 0:
		var same := all.filter(func(c: Node) -> bool: return (c as AudioStreamPlayer3D).stream == p.stream)
		if not _make_room(same, limit, mine, ears):
			return false
		all = all.filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	return _make_room(all, t().max_voices, mine, ears)


## Under `cap` in `crowd`, or the quietest at the ears stopped for a louder newcomer.
static func _make_room(crowd: Array, cap: int, mine: float, ears: Vector3) -> bool:
	if crowd.size() < cap:
		return true
	var quietest: AudioStreamPlayer3D = null
	var low := INF
	for c: Node in crowd:
		var q := c as AudioStreamPlayer3D
		var l := _level(q.unit_size, q.volume_db, q.max_db, q.global_position.distance_to(ears))
		if l < low:
			low = l
			quietest = q
	if quietest == null or mine <= low:
		return false
	quietest.stop()
	quietest.queue_free()
	return true


## Godot's inverse-distance level of a placed sound at the ears (dB).
static func _level(unit_size: float, volume_db: float, max_db: float, d: float) -> float:
	return minf(linear_to_db(unit_size / maxf(d, 0.01)) + volume_db, max_db)


## How loud a placed sound is at `ears` (dB): Godot's inverse distance and its volume, less the wall's
## `wall_db` on a muffled bus (the wall's low pass and the air's high shelf not counted). What the
## tests measure a sound by as you walk to it (#810: the saloon's talk building down the street).
static func heard_db(p: AudioStreamPlayer3D, ears: Vector3) -> float:
	var l := _level(p.unit_size, p.volume_db, p.max_db, p.global_position.distance_to(ears))
	return l + (t().wall_db if String(p.bus).ends_with("Muffled") else 0.0)


## The ears: the current AudioListener3D of the host's viewport, else its camera.
static func ears_of(host: Node) -> Node3D:
	var vp := host.get_viewport()
	if vp == null:
		return null
	var l := vp.get_audio_listener_3d()
	return l if l else vp.get_camera_3d()


## The corner of the air's high shelf for a sound `d` metres off.
## (ISO 9613-1's absorption climbs steeply above ~2 kHz.)
static func air_cutoff(d: float) -> float:
	return clampf(20000.0 / (1.0 + d / t().air_metres), 1500.0, 20000.0)


## Under a roof with walls round: a roof overhead and a wall every way (a porch's roof with the
## street open in front isn't a room).
static func inside(world: Node3D, at: Vector3) -> bool:
	return room(world, at) != &""


## The room a sound at `at` rings in (C6, #1375): "" outdoors (no roof, or a way out within
## ROOM_REACH), else "small" (a cell, an office, a shack: wall to wall under
## SoundTuning.small_room_m2 by the same four rays) or "big" (a bar room, a store).
static func room(world: Node3D, at: Vector3) -> StringName:
	var space := World.space(world)
	var from := at + Vector3.UP * 0.1
	if _ray(space, from, from + Vector3.UP * ROOF_REACH).is_empty():
		return &""
	var d := []
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var hit := _ray(space, from, from + dir * ROOM_REACH)
		if hit.is_empty():
			return &""
		d.append(from.distance_to(hit.position))
	return &"small" if (float(d[0]) + float(d[1])) * (float(d[2]) + float(d[3])) < t().small_room_m2 else &"big"


## Something solid between the ears and the sound (more than a hand's breadth short of it), and
## wide: a wall, not a post, a stove pipe or a lamp's bracket (#810: the bar room's stove pipe muffled
## the whole room from its doorway). Sound bends round a thing narrower than its long waves, so the
## line is walled only if the lines to `SIDE_M` either side of the sound are blocked too.
## `exclude`: bodies looked past (a moving source's own: the train's cars).
static func walled(world: Node3D, ears: Vector3, at: Vector3, exclude: Array[RID] = []) -> bool:
	if ears.distance_to(at) < WALL_MARGIN * 2.0:
		return false
	var space := World.space(world)
	if not _blocked(space, ears, at, exclude):
		return false
	var side := (at - ears).cross(Vector3.UP).normalized() * SIDE_M
	if side == Vector3.ZERO:
		return true
	return _blocked(space, ears, at + side, exclude) and _blocked(space, ears, at - side, exclude)


static func _blocked(space: PhysicsDirectSpaceState3D, ears: Vector3, at: Vector3, exclude: Array[RID]) -> bool:
	var hit := _ray(space, ears, at, exclude)
	return not hit.is_empty() and (hit.position as Vector3).distance_to(at) > WALL_MARGIN


## The two strongest reflections of a sound at `at` off the fronts round it, as image sources (the
## source mirrored in each wall's plane: heard from there, it comes the reflected path's length
## late and from the wall's side). A wall is something that's still there a metre higher (not a
## post or a rail).
static func slaps(host: Node, at: Vector3) -> Array:
	var holder := _holder(host)
	var ears := ears_of(host)
	if holder == null or ears == null:
		return []
	var space := World.space(holder)
	var direct := ears.global_position.distance_to(at)
	var found := []
	for i in 8:
		var a := TAU * i / 8.0
		var dir := Vector3(sin(a), 0.0, cos(a))
		var hit := _wall(space, at, dir)
		if hit.is_empty():
			continue
		var n := Vector3((hit.normal as Vector3).x, 0.0, (hit.normal as Vector3).z).normalized()
		if n == Vector3.ZERO:
			continue
		var image := at - 2.0 * (at - (hit.position as Vector3)).dot(n) * n
		var path := image.distance_to(ears.global_position)
		if path < direct + 3.0:
			continue  # it'd come with the sound itself
		if found.any(func(f: Dictionary) -> bool: return (f.at as Vector3).distance_to(image) < 2.0):
			continue
		found.append({"at": image, "path": path})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.path < y.path)
	return found.slice(0, 2)


## A wall `dir` of `at`: of three rays a metre apart in height, the nearest that another agrees with
## to within a stride (so not a post or a rail, and not the back of a room through an open door).
static func _wall(space: PhysicsDirectSpaceState3D, at: Vector3, dir: Vector3) -> Dictionary:
	var hits := []
	for h: float in [0.0, 1.0, 2.0]:
		var from := at + Vector3.UP * h
		var hit := _ray(space, from, from + dir * SLAP_REACH)
		if not hit.is_empty():
			hit["d"] = from.distance_to(hit.position)
			hit.position = (hit.position as Vector3) - Vector3.UP * h
			hits.append(hit)
	hits.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.d < y.d)
	for i in hits.size() - 1:
		if float(hits[i + 1].d) - float(hits[i].d) < 1.5:
			return hits[i]
	return {}


## The first solid thing on the line: buildings, the ground, fixed props; not people (the player's
## capsule is on WORLD) or loose things, which are looked past.
static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	q.exclude = exclude
	for i in 4:
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.collider is StaticBody3D:
			return hit
		q.exclude = q.exclude + [hit.rid]
	return {}


## Where the sounds go: a node in the host's 3D world (made once).
static func _holder(host: Node) -> Node3D:
	var vp := host.get_viewport()
	if vp == null:
		return null
	var h := vp.get_node_or_null(^"GameAudio") as Node3D
	if h == null:
		h = Node3D.new()
		h.name = "GameAudio"
		vp.add_child(h)
	return h


## The buses, made once beside Master (which keeps the ears' filter and the speakers' guard):
## Room (a big timber room, a bar room: a damped reverb), RoomSmall (a cell or an office: short and
## close), Muffled (through a wall: the highs gone and a little quieter) and RoomMuffled /
## RoomSmallMuffled (a room heard through its wall).
static func _make_buses() -> void:
	if _buses_made:
		return
	_buses_made = true
	for name: StringName in [&"Room", &"Muffled", &"RoomMuffled", &"RoomSmall", &"RoomSmallMuffled"]:
		if AudioServer.get_bus_index(name) >= 0:
			continue
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, &"Master")
		if name != &"Muffled":
			AudioServer.add_bus_effect(i, _room(String(name).begins_with("RoomSmall")))
		if name != &"Room" and name != &"RoomSmall":
			var wall := AudioEffectLowPassFilter.new()
			wall.cutoff_hz = t().wall_cutoff_hz
			wall.resonance = 0.5
			AudioServer.add_bus_effect(i, wall)
			var quieter := AudioEffectAmplify.new()
			quieter.volume_db = t().wall_db
			AudioServer.add_bus_effect(i, quieter)


static func _room(small := false) -> AudioEffectReverb:
	var k := t()
	var r := AudioEffectReverb.new()
	r.room_size = k.small_room_size if small else k.room_size
	r.damping = k.small_room_damping if small else k.room_damping
	r.spread = 0.5 if small else 0.7
	r.hipass = 0.1
	r.predelay_msec = 4.0 if small else 12.0
	r.predelay_feedback = 0.1 if small else 0.2
	r.dry = 1.0
	r.wet = k.small_room_wet if small else k.room_wet
	return r
