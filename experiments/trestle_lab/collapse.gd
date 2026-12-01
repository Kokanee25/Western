extends Node
## The trestle lab's collapse runs (#623): a charge on a bent's posts (or the posts cut outright),
## with or without the train coming on, and what happens: what falls by the support graph, whether
## the deck holds empty, whether the engine's weight finishes it, whether the train goes over, and
## what every drawn frame cost from the charge on against #492's gate (one hitch under ~100 ms at
## Sean's, back over 50 fps within half a second; here x0.65 for his clock, as step 5's derail runs).
##
## `run(spec)` (bridge `trestle_collapse k=v ...`), spec:
##   bent    which bent (its index along the bridge, 1..), or "mid" (the tallest)        mid
##   bents   how many side by side from it (1: one, 2: it and the next)                  1
##   story   which story, from the top (0) or "bottom"                                    bottom
##   posts   all | inner | outer | left | N (the N leftmost)                              all
##   how     stick (charges planted on the posts) | cut (the posts cut outright) | none   stick
##   sticks  sticks of dynamite at each post (a bundle; BlastTuning.tnt_per_stick each)   4
##   at      where up the post the charge sits, m above its foot                          0.6
##   train   none | cross (the train comes on)                                            none
##   when    before (the charge, `wait` s, then the train) | under (the charge as the engine's front
##           comes `lead` m short of the bent)                                            before
##   wait    s between the charge and the train coming on (when=before)                   6
##   lead    m (when=under)                                                               0
##   kmh     the train's speed (held; nobody watches: it's the trap)                     30
##   run_up  m back from the bridge's start it starts                                     250
##   riders  passengers in the coach                                                      0
##   couplers hold (A: round 3's, they hold till the cars are down) | air (B: one in the air lets
##           go past TrainTuning.coupler_air_pull_b) | a pull in kN                       hold
##   secs    s watched after the charge (and after the train's off the rails)            10
##   out     the summary's file (JSON)
##   fresh   1: on a viaduct built afresh (0: as it stands)                              1
##   board   you on this car's front platform as it comes on (-1: not; 6 the coach)       -1
##   rails   none | edges | all: bundles against both rails over the blown bents too (edges: the
##           first and last of them)                                                       none
##   hour    the time of day it runs at (a film's light: 12 lights the gorge's floor)         17.5
##   shots   a folder: the window saved there as PNGs, one every 2 ticks (30 a second at 60) from
##           1.5 s before the train leaves the rails to the end, for a film (#1383: in the valley the
##           movie writer recorded the player's eyes, not the camera)                       (none)
##   stagger physics ticks between one charge and the next (0: all on one tick). The game sets
##           no two off on one tick (each planted stick is lit as it's let go); a tick is the
##           least two hand-lit fuses could differ                                       1

var lab: Node
var frames: PackedFloat64Array = []  # each drawn frame's wall time (ms)
var frame_t: PackedFloat64Array = []  # its time since the run began (s)
var _last_us := 0
var _on := false
var _t0_us := 0
## The frames over 40 ms: {t, ms, top (their biggest systems), rubble, awake}.
var slow: Array = []
var _tr: Trestle
var _shot_n := 0


func _alive() -> int:
	if _tr == null or not is_instance_valid(_tr):
		return 0
	var n := 0
	for rb in _tr.rubble:
		if is_instance_valid(rb):
			n += 1
	return n


func RubbleSleep_awake() -> int:
	if _tr == null or not is_instance_valid(_tr):
		return 0
	var n := 0
	for rb in _tr.rubble:
		if is_instance_valid(rb) and not rb.sleeping and not rb.freeze:
			n += 1
	return n


func _process(_delta: float) -> void:
	if not _on:
		return
	var now := Time.get_ticks_usec()
	Prof.frame(1 << 30, 1e9)  # (this frame's systems, for the slow ones; never rolled)
	if _last_us > 0:
		var ms := float(now - _last_us) / 1000.0
		frames.append(ms)
		# (wall time: the gate's half second is the player's, and the game's clock falls behind it
		# when frames are slow; the run's own steps, `_now`, are the game's)
		frame_t.append(_wall())
		if ms > 40.0:
			var top := {}
			for i in Prof.TOP:
				if Prof.frame_top_names[i] != &"":
					top[String(Prof.frame_top_names[i])] = snappedf(Prof.frame_top_ms[i], 0.1)
			slow.append({"t": snappedf(_now(), 0.01), "ms": snappedf(ms, 0.1), "top": top,
				"physics_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
				"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
				"rubble": _alive(), "awake": RubbleSleep_awake()})
	_last_us = now


## The run's clock: the game's (its physics ticks), so a film drawn slowly under the movie writer
## runs as long as a headless run does; the frames' costs are the wall clock's.
func _now() -> float:
	return float(Engine.get_physics_frames() - _p0) / float(Engine.physics_ticks_per_second)


var _p0 := 0


## Wall seconds since the run began (the frames' times, and the marks the report counts from).
func _wall() -> float:
	return float(Time.get_ticks_usec() - _t0_us) / 1e6


var _fire_wall := -1.0
var _off_wall := -1.0


static func parse(a: Array) -> Dictionary:
	var spec := {"bent": "mid", "bents": 1, "story": "bottom", "posts": "all", "how": "stick", "sticks": 4, "at": 0.6,
		"train": "none", "when": "before", "wait": 6.0, "lead": 0.0, "kmh": 30.0, "run_up": 250.0, "riders": 0, "couplers": "hold",
		"secs": 10.0, "out": "", "fresh": 1, "stagger": 1, "board": -1}
	for w: String in a:
		var kv := w.split("=", true, 1)
		if kv.size() != 2:
			continue
		var v: Variant = kv[1]
		if spec.has(kv[0]) and (spec[kv[0]] is float or spec[kv[0]] is int):
			v = float(kv[1]) if spec[kv[0]] is float else int(kv[1])
		spec[kv[0]] = v
	return spec


## The bents (their dictionaries) a spec names.
static func pick_bents(tr: Trestle, spec: Dictionary) -> Array:
	var i0 := 0
	if str(spec.bent) == "mid":
		var tallest := -1.0
		for i in tr.bents.size():
			if float(tr.bents[i].height) > tallest:
				tallest = float(tr.bents[i].height)
				i0 = i
	else:
		i0 = clampi(int(spec.bent) - 1, 0, tr.bents.size() - 1)
	var out := []
	for k in maxi(1, int(spec.bents)):
		if i0 + k < tr.bents.size():
			out.append(tr.bents[i0 + k])
	return out


## The posts a spec names in a bent.
static func pick_posts(bent: Dictionary, spec: Dictionary) -> Array[StructureMember]:
	var stories: Array = bent.stories
	var out: Array[StructureMember] = []
	if stories.is_empty():
		return out
	var k := stories.size() - 1 if str(spec.story) == "bottom" else clampi(int(spec.story), 0, stories.size() - 1)
	var posts: Array = stories[k].posts
	var n := posts.size()
	var w := str(spec.posts)
	for i in n:
		var keep := false
		match w:
			"all":
				keep = true
			"outer":
				keep = i == 0 or i == n - 1
			"inner":
				keep = i == n / 2 - 1 or i == n / 2
			"left":
				keep = i < n / 2
			_:
				keep = i < int(w)
		if keep:
			out.append(posts[i])
	return out


## Set the charges off (or cut the posts), `stagger` ticks apart. Returns what was done.
func fire(tr: Trestle, spec: Dictionary) -> Dictionary:
	var posts: Array[StructureMember] = []
	for b: Dictionary in pick_bents(tr, spec):
		posts.append_array(pick_posts(b, spec))
	var how := str(spec.how)
	var stick := Blast.t().tnt_per_stick
	var kg := stick * float(spec.sticks)
	var world := tr.get_parent() as Node3D
	var u := Time.get_ticks_usec()
	if how == "cut":
		var pushes: Array[Vector3] = []
		for p in posts:
			pushes.append(Vector3.ZERO)
		tr.break_members(posts, pushes)
	elif how == "stick":
		var spots: Array[Vector3] = []
		for p in posts:
			var foot := p.global_transform * Vector3(0.0, 0.0, -p.size.z * 0.5)
			var up := (p.global_transform.basis.z).normalized()
			# On the post's face toward the line's start (where a man planting it would stand), touching
			# it as E sets it (was 5 cm off, before heavy timber was made tough, #647).
			var face := p.global_transform.basis.y.normalized() * (p.size.y * 0.5 + DynamiteStick.radius_of(int(spec.sticks)) + 0.003)
			spots.append(foot + up * float(spec.at) + face)
		# Bundles against the rails too (#658): on the ties against each rail's outer face over the
		# blown bents (`rails`: edges, the first and last; all, every one), fired with the posts'.
		var rail_at := str(spec.get("rails", "none"))
		if rail_at != "none":
			var bs := pick_bents(tr, spec)
			var over: Array = bs if rail_at == "all" else ([bs[0], bs[bs.size() - 1]] if bs.size() > 1 else bs)
			var t := tr.train_tuning
			for b: Dictionary in over:
				for side in [-1.0, 1.0]:
					var f := tr.line.transform_at(float(b.s))
					var x: float = side * (t.gauge * 0.5 + t.rail_size.x + DynamiteStick.radius_of(int(spec.sticks)) + 0.003)
					spots.append(tr.line.global_transform * (f * Vector3(x, -t.rail_size.y * 0.5, 0.0)))
		var worst := 0.0
		for i in spots.size():
			var u1 := Time.get_ticks_usec()
			Blast.detonate(world, spots[i], kg)
			worst = maxf(worst, float(Time.get_ticks_usec() - u1) / 1000.0)
			if int(spec.stagger) > 0 and i < spots.size() - 1:
				for k in int(spec.stagger):
					await tr.get_tree().physics_frame
		return {"posts": posts.size(), "kg_each": kg, "how": how, "ms": float(Time.get_ticks_usec() - u) / 1000.0,
			"worst_one_ms": snappedf(worst, 0.1), "stagger_ticks": int(spec.stagger)}
	return {"posts": posts.size(), "kg_each": 0.0, "how": how, "ms": float(Time.get_ticks_usec() - u) / 1000.0}


func run(spec: Dictionary) -> Dictionary:
	if int(spec.fresh) == 1 and lab.line and is_instance_valid(lab.line):
		lab.line.free()
		lab.line = null
		lab.driver = &""
	if not spec.has("rails"):
		spec["rails"] = "none"
	var line: TrackLine = lab.ensure_built()
	await settled(lab.trestle())
	var tr: Trestle = lab.trestle()
	var train: Train = lab.train
	var tree := lab.get_tree()
	var clock := tree.root.find_child("DayCycle", true, false) as DayCycle
	if clock:
		clock.set_time(float(spec.get("hour", 17.5)))
		clock.set_time_scale(0.0)
	Prof.on = true
	Prof._sum.clear()
	var bents := pick_bents(tr, spec)
	var bent_s := float(bents[0].s) if not bents.is_empty() else (tr.from_s + tr.to_s) * 0.5
	var crossing := str(spec.train) == "cross"
	var cp := str(spec.couplers)
	train.tuning.coupler_air_pull = 0.0 if cp == "hold" else (TrainTuning.coupler_air_pull_b if cp == "air" else float(cp))
	if crossing:
		train.place(maxf(tr.from_s - float(spec.run_up), train.sim.length + 5.0), 0.0)
		train.sim.set_speed(float(spec.kmh) / 3.6)
		if int(spec.riders) > 0:
			lab.seat_passengers(int(spec.riders))
		if int(spec.board) >= 0:
			await tree.physics_frame
			lab.board(int(spec.board), "front")
			lab.set_view(&"player")
	lab.driver = &"hold" if crossing else &""
	lab.hold_kmh = float(spec.kmh)
	if not crossing:
		train.sim.set_speed(0.0)
	frames.clear()
	frame_t.clear()
	slow.clear()
	_tr = tr
	_last_us = 0
	_t0_us = Time.get_ticks_usec()
	_p0 = Engine.get_physics_frames()
	_fire_wall = -1.0
	_off_wall = -1.0
	_deck_line.clear()
	_on = true
	var fired := {}
	var t_fire := -1.0
	var broken_before := _broken(tr)
	var hold_until := -1.0
	if str(spec.when) == "before" or not crossing:
		# The charge first; the train held back while it settles (it's coming on at `wait`).
		if crossing:
			lab.driver = &""
			train.sim.throttle = 0.0
			train.sim.brake_lever = 1.0
		await tree.physics_frame
		t_fire = _now()
		_fire_wall = _wall()
		fired = await fire(tr, spec)
		hold_until = t_fire + float(spec.wait)
	var t_off := -1.0
	var empty_report := {}
	while true:
		await tree.physics_frame
		var now := _now()
		if crossing and hold_until > 0.0 and now >= hold_until and lab.driver != &"hold":
			empty_report = _state(tr, broken_before)
			lab.driver = &"hold"
			train.sim.brake_lever = 0.0
		if t_fire < 0.0 and train.sim.s >= bent_s - float(spec.lead):
			t_fire = now
			_fire_wall = _wall()
			fired = await fire(tr, spec)
		if t_off < 0.0 and not train.derail.is_empty():
			t_off = now
			_off_wall = _wall()
			_broken_at_off = _broken_ids(tr)
			_flight.clear()
		if t_fire >= 0.0 and now - t_fire <= 8.0 and Engine.get_physics_frames() % 15 == 0:
			_deck_sample(tr, spec, now - t_fire)
		if t_off >= 0.0 and train.wreck != null and now - t_off <= float(spec.secs) and Engine.get_physics_frames() % 6 == 0:
			_trace(tr, train, now - t_off)
		if str(spec.get("shots", "")) != "" and Engine.get_physics_frames() % 2 == 0 and DisplayServer.get_name() != "headless" \
				and ((t_off < 0.0 and crossing and t_fire >= 0.0) or (t_off >= 0.0 and now - t_off <= float(spec.secs))):
			await RenderingServer.frame_post_draw
			var img := lab.get_viewport().get_texture().get_image()
			DirAccess.make_dir_recursive_absolute(str(spec.shots))
			img.save_png("%s/f%05d.png" % [str(spec.shots), _shot_n])
			_shot_n += 1
		var last := maxf(t_fire, t_off)
		if not crossing and t_fire >= 0.0 and now - t_fire > float(spec.secs):
			break
		if crossing and t_off >= 0.0 and now - t_off > float(spec.secs):
			break
		if crossing and t_off < 0.0 and train.sim.s > tr.to_s + train.sim.length + 20.0 and now - last > 2.0:
			break  # it crossed
		if now > 240.0:
			break
	_on = false
	await _probe_contacts(tr)
	var out := summary(spec, tr, train, t_fire, t_off, fired, broken_before, empty_report)
	if train.wreck != null:
		# What broke (#1399): each part torn off, how far it lies from where it came off (along the ground).
		var pieces := []
		for bi in train.wreck.bodies.size():
			var b: Dictionary = train.wreck.bodies[bi]
			var rb := train.wreck.body(bi)
			if rb != null and b.has("torn_at"):
				var d := rb.global_position - (b.torn_at as Vector3)
				pieces.append({"car": int(b.car), "part": String(b.part), "t": snappedf(float(b.t), 0.01),
					"thrown_m": snappedf(Vector2(d.x, d.z).length(), 0.1), "drop_m": snappedf(-d.y, 0.1)})
		out["pieces"] = pieces
		if train.wreck.breaks:
			var bend := {}
			for bi: int in train.wreck.breaks.worst_bend:
				bend[str(train.wreck.bodies[bi].car)] = train.wreck.breaks.worst_bend[bi]
			out["worst_bend"] = bend
		out["engine_rest"] = await _engine_rest(train)
	return out


## How the engine lies at rest and what holds it there (#1399, step 0: the nose-first stick): its pitch,
## the tender's, the coupler between them (its pitch fold against the joint's stop), what it touches
## (the physics' own contacts, where along it), and then the coupler cut: its pitch 4 s after, held by
## that coupler or not.
func _engine_rest(train: Train) -> Dictionary:
	var w := train.wreck
	var e := w.body(0)
	if e == null:
		return {}
	var r := {"pitch": _pitch_of(e), "tilt": snappedf(rad_to_deg(e.global_basis.y.angle_to(Vector3.UP)), 1.0), "frozen": e.freeze}
	var t := w.body(1)
	if t != null:
		r["tender_pitch"] = _pitch_of(t)
	for c: Dictionary in w.couplers:
		if int(c.a) == 0 and is_instance_valid(c.joint):
			var rel := ((w.body(int(c.a)).global_basis.inverse() * w.body(int(c.b)).global_basis)).get_euler()
			r["coupler"] = [int(c.b), snappedf(rad_to_deg(rel.x), 1.0), snappedf(rad_to_deg(rel.y), 1.0), snappedf(rad_to_deg(rel.z), 1.0)]
	RubbleSleep.let_go(e)
	e.contact_monitor = true
	e.max_contacts_reported = 16
	for k in 3:
		await e.get_tree().physics_frame
	var st := PhysicsServer3D.body_get_direct_state(e.get_rid())
	var touch := []
	var l := float(train.sim.cars[0].trucks.x + train.sim.cars[0].trucks.y)
	for k in st.get_contact_count():
		var obj := st.get_contact_collider_object(k)
		var at := e.global_transform.affine_inverse() * st.get_contact_local_position(k)
		touch.append("%s z%.1f y%.1f" % [String((obj as Node).name) if obj is Node else "?", at.z + l * 0.5, at.y])
	r["touch"] = touch
	# Woken (#1399): the engine and everything it touches let go of RubbleSleep's hold, 4 s on.
	var held := 0
	for k in st.get_contact_count():
		var obj := st.get_contact_collider_object(k)
		if obj is RigidBody3D and (obj as RigidBody3D).freeze:
			held += 1
			RubbleSleep.let_go(obj)
	r["touching_frozen"] = held
	if e.freeze:
		RubbleSleep.let_go(e)
	e.sleeping = false
	for k in 240:
		await e.get_tree().physics_frame
	r["woken_pitch"] = _pitch_of(e)
	r["woken_frozen"] = e.freeze
	if r.has("coupler"):
		for c: Dictionary in w.couplers.duplicate():
			if int(c.a) == 0 and is_instance_valid(c.joint):
				(c.joint as Node).queue_free()
		RubbleSleep.let_go(e)
		if t != null:
			RubbleSleep.let_go(t)
		for k in 240:
			await e.get_tree().physics_frame
		r["cut_pitch"] = _pitch_of(e)
		r["cut_tilt"] = snappedf(rad_to_deg(e.global_basis.y.angle_to(Vector3.UP)), 1.0)
	return r


static func _pitch_of(rb: RigidBody3D) -> float:
	return snappedf(rad_to_deg(asin(clampf((-rb.global_basis.z).y, -1.0, 1.0))), 1.0)


## What the rubble still up by the deck really touches (the physics' own contacts, its collision
## exceptions kept): each woken with its contacts reported for a few ticks.
var _touches := {}


func _probe_contacts(tr: Trestle) -> void:
	_touches.clear()
	var inv := tr.line.global_transform.affine_inverse()
	var list: Array[RigidBody3D] = []
	for rb in tr.rubble:
		if not is_instance_valid(rb):
			continue
		var l := inv * rb.global_position
		var ss := tr.line.curve.get_closest_offset(l)
		if l.y > tr.line.point_at(ss).y - 6.0 and ss > tr.from_s + 10.0 and ss < tr.to_s - 10.0:
			list.append(rb)
	for rb in list:
		rb.contact_monitor = true
		rb.max_contacts_reported = 8
		rb.freeze = false
		rb.sleeping = false
	var y0 := {}
	for rb in list:
		y0[rb] = rb.global_position.y
	for k in 30:
		await tr.get_tree().physics_frame
	for rb in list:
		var names := ["dropped %.2f" % (float(y0[rb]) - rb.global_position.y) if is_instance_valid(rb) else "gone"]
		if is_instance_valid(rb):
			names.append("fz%s sl%s g%.1f m%.0f v%.2f tree%s pm%d ci%s lock%s ex%d layer%d mask%d sh%d" % [rb.freeze, rb.sleeping, rb.gravity_scale, rb.mass, rb.linear_velocity.length(), rb.is_inside_tree(), rb.process_mode, rb.custom_integrator, rb.lock_rotation, rb.get_collision_exceptions().size(), rb.collision_layer, rb.collision_mask, rb.get_shape_owners().size()])
		for b in rb.get_colliding_bodies():
			names.append(String((b as StructureMember).member_id) if b is StructureMember else (str(b.get_meta(&"members", []).slice(0, 2)) if b.has_meta(&"members") else String(b.name)))
		_touches[rb] = names


## The flight (#658): every 0.1 s after the hand-off, each whole car's place along the line (s), its
## drop under the rail there (dy), its pitch (nose down is negative), its speed along and down, and
## the couplers still joined.
var _flight: Array = []


func _trace(tr: Trestle, train: Train, t: float) -> void:
	var inv := tr.line.global_transform.affine_inverse()
	var cars := []
	for bi in train.wreck.bodies.size():
		var rb := train.wreck.body(bi)
		if rb == null or train.wreck.bodies[bi].part != "whole":
			continue
		var l := inv * rb.global_position
		var ss := tr.line.curve.get_closest_offset(l)
		var fwd := -rb.global_basis.z
		cars.append([int(train.wreck.bodies[bi].car), snappedf(ss, 0.1), snappedf(l.y - tr.line.point_at(ss).y, 0.1),
			snappedf(rad_to_deg(asin(clampf(fwd.y, -1.0, 1.0))), 1.0), snappedf(Vector2(rb.linear_velocity.x, rb.linear_velocity.z).length(), 0.1),
			snappedf(rb.linear_velocity.y, 0.1), snappedf(rad_to_deg(asin(clampf(rb.global_basis.x.y, -1.0, 1.0))), 1.0),
			snappedf(rad_to_deg(rb.global_basis.y.angle_to(Vector3.UP)), 1.0), snappedf(rb.angular_velocity.length(), 0.1)])
	var under := ""
	var e := train.wreck.body(0)
	if e != null:
		var q := PhysicsRayQueryParameters3D.create(e.global_position + Vector3.UP * 0.5, e.global_position + Vector3.DOWN * 3.0, Layers.WORLD | Layers.DEBRIS, [e.get_rid()])
		var hit := e.get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			var c: Node = hit.collider
			var ms: Array = c.get_meta(&"members", []) if c.has_meta(&"members") else []
			under = "%s %s%s" % [c.name, str(ms.slice(0, 2)) if not ms.is_empty() else "", " F" if c is RigidBody3D and (c as RigidBody3D).freeze else ""]
	var touch := []
	if e != null:
		for b in e.get_colliding_bodies():
			var nm := String((b as StructureMember).member_id).get_slice("/", 1) + "/" + String((b as StructureMember).kind) if b is StructureMember else (str(b.get_meta(&"members", []).slice(0, 1)) + ("H" if b.has_meta(&"hanging_rail") else "") if b.has_meta(&"members") else String(b.name))
			touch.append(nm)
	_flight.append({"t": snappedf(t, 0.01), "cars": cars, "couplers": train.wreck.couplers.size(), "under": under, "touch": touch})


## The flight's numbers: where the deck ended under the engine (the first broken stretch it left
## over), how far forward the engine went before it was down (dy under -20 m), when each car first
## went 3 m under the rail, and the couplers joined when the first car was down.
func flight_report(tr: Trestle, train: Train) -> Dictionary:
	if _flight.is_empty():
		return {}
	var s0 := float(train.derail.get("s", 0.0))
	for c: Array in (_flight[0] as Dictionary).cars:
		if int(c[0]) == 0:
			s0 = float(c[1])  # (the engine's middle at the hand-off)
	var first_down := {}
	var engine_down := {}
	var under := {}
	for f: Dictionary in _flight:
		for c: Array in f.cars:
			if float(c[2]) < -3.0 and not under.has(c[0]):
				under[c[0]] = f.t
			if float(c[2]) < -20.0 and first_down.is_empty():
				first_down = {"t": f.t, "car": c[0], "couplers": f.couplers}
			if int(c[0]) == 0 and float(c[2]) < -20.0 and engine_down.is_empty():
				engine_down = {"t": f.t, "s": c[1], "carried_m": snappedf(float(c[1]) - s0, 0.1)}
	var torn_before := 0
	for e: Dictionary in train.wreck.events:
		if e.what == "coupler torn" and not first_down.is_empty() and float(e.t) < float(first_down.t):
			torn_before += 1
	return {"left_at_s": snappedf(s0, 0.1), "engine_down": engine_down, "first_down": first_down,
		"torn_before_first_down": torn_before, "over_edge_t": under, "trace": _flight.duplicate()}


## The deck over the blown bents after the charge, every 0.25 s: its stringers, caps and ties still
## standing (members), the rubble pieces still within 2 m of the rail there, and the members broken.
var _deck_line: Array = []


func _deck_sample(tr: Trestle, spec: Dictionary, t: float) -> void:
	var bs := pick_bents(tr, spec)
	if bs.is_empty():
		return
	var lo := float(bs[0].s) - 5.0
	var hi := float(bs[bs.size() - 1].s) + 5.0
	var standing := 0
	for d: Dictionary in tr.stringers:
		var m: StructureMember = d.member
		if not m.broken and float(d.b) > lo and float(d.a) < hi:
			standing += 1
	var caps := 0
	for b in bs:
		if not (b.cap as StructureMember).broken:
			caps += 1
	var ties := 0
	for pair: Array in tr.ties:
		if float(pair[1]) > lo and float(pair[1]) < hi and not (pair[0] as StructureMember).broken:
			ties += 1
	var high := 0
	var high_frozen := 0
	var inv := tr.line.global_transform.affine_inverse()
	for rb in tr.rubble:
		if not is_instance_valid(rb):
			continue
		var l := inv * rb.global_position
		var ss := tr.line.curve.get_closest_offset(l) if absf(l.y - tr.line.point_at(clampf(lo, 0.0, tr.line.length)).y) < 8.0 else -1.0
		if ss < lo or ss > hi:
			continue
		if l.y > tr.line.point_at(ss).y - 6.0:
			high += 1
			if rb.freeze:
				high_frozen += 1
	_deck_line.append([snappedf(t, 0.01), standing, caps, ties, high, high_frozen, _broken(tr)])


## The bridge broken before the train left the rails (#1372): its members' ids.
var _broken_at_off := {}


func _broken_ids(tr: Trestle) -> Dictionary:
	var out := {}
	for m in tr.get_members():
		if m.broken:
			out[m.member_id] = true
	return out


## What the train broke on its way down and where it landed (#1372): the bents with nothing broken
## before it left the rails that had members broken after, the bents already hurt that lost more,
## and the stringers and other members broken after, by kind.
func _bents_hit(tr: Trestle, _spec: Dictionary) -> Dictionary:
	if _broken_at_off.is_empty():
		return {}
	var before := {}
	var after := {}
	var kinds := {}
	var re := RegEx.create_from_string("bent(\\d+)")
	for m in tr.get_members():
		var id := String(m.member_id)
		var hit := re.search(id)
		if _broken_at_off.has(m.member_id):
			if hit:
				before[hit.get_string(1)] = true
			continue
		if not m.broken:
			continue
		kinds[String(m.kind)] = int(kinds.get(String(m.kind), 0)) + 1
		if hit:
			after[hit.get_string(1)] = int(after.get(hit.get_string(1), 0)) + 1
	var fresh := []
	var more := []
	for b: String in after:
		(more if before.has(b) else fresh).append(int(b))
	fresh.sort()
	more.sort()
	return {"new_bents": fresh, "hurt_bents_more": more, "broken_after_by_kind": kinds}


## What the train took with it (#658: "maybe taking the timbers with it"): the bridge's pieces that
## ended more than 4 m further along the line than they were framed, by kind.
func carried(tr: Trestle) -> Dictionary:
	var out := {}
	var inv := tr.line.global_transform.affine_inverse()
	for rb in tr.rubble:
		if not is_instance_valid(rb):
			continue
		var ids: Array = rb.get_meta(&"members", [])
		if ids.is_empty():
			continue
		var m := tr.get_member(ids[0])
		if m == null:
			continue
		var was := tr.line.curve.get_closest_offset(m.position)
		var now := tr.line.curve.get_closest_offset(inv * rb.global_position)
		if now - was > 4.0:
			out[String(m.kind)] = int(out.get(String(m.kind), 0)) + 1
	return out


## The rubble still up near the deck over the hole at the end (what a train can stop on): each
## piece's members, kinds, its top and bottom under the rail, frozen or asleep.
func high_rubble(tr: Trestle) -> Array:
	var out := []
	var inv := tr.line.global_transform.affine_inverse()
	for rb in tr.rubble:
		if not is_instance_valid(rb):
			continue
		var ext := Trestle._extent(rb)
		var mid: Vector3 = inv * (ext[2] as Vector3)
		var ss := tr.line.curve.get_closest_offset(mid)
		var rail_y := tr.line.global_transform * tr.line.point_at(ss)
		if float(ext[1]) < rail_y.y - 4.0:
			continue
		var ids: Array = rb.get_meta(&"members", [])
		var kinds := {}
		for id in ids:
			var m := tr.get_member(id)
			if m:
				kinds[String(m.kind)] = int(kinds.get(String(m.kind), 0)) + 1
		var holds := {}
		if ids.size() > 0:
			var shapes: Array = []
			for c in rb.get_children():
				if c is CollisionShape3D:
					shapes.append(c)
			shapes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.y < b.global_position.y)
			var space := rb.get_world_3d().direct_space_state
			for c: CollisionShape3D in shapes:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = c.shape
				q.transform = c.global_transform
				q.margin = 0.04
				q.exclude = [rb.get_rid()]
				q.collision_mask = Layers.WORLD | Layers.DEBRIS
				for hit in space.intersect_shape(q, 6):
					var o: Object = hit.collider
					var nm: String = String((o as StructureMember).member_id) if o is StructureMember else (str((o as Node).get_meta(&"members", []).slice(0, 2)) if (o as Node).has_meta(&"members") else (o as Node).name)
					holds[nm] = int(holds.get(nm, 0)) + 1
		out.append({"touches": _touches.get(rb, []), "holds": holds, "s": snappedf(ss, 0.1), "top": snappedf(float(ext[1]) - rail_y.y, 0.1), "bottom": snappedf(float(ext[0]) - rail_y.y, 0.1),
			"n": ids.size(), "kinds": kinds, "first": str(ids.slice(0, 3)), "frozen": rb.freeze, "asleep": rb.sleeping, "toppled": rb.get_meta(&"toppled", false), "v": snappedf(rb.linear_velocity.length(), 0.1)})
	return out


## Till its first look (or a settle) is done.
func settled(tr: Trestle) -> void:
	var fire := FireSystem.find(tr.get_tree())
	for k in 900:
		await tr.get_tree().physics_frame
		if (fire == null or not fire.settling(tr)) and tr._analysis_valid and (tr.last_analysis == null or tr.last_analysis.left() == 0):
			break
	for k in 30:
		await tr.get_tree().physics_frame


func _broken(tr: Trestle) -> int:
	var n := 0
	for m in tr.get_members():
		if m.broken:
			n += 1
	return n


## What's broken and standing now.
func _state(tr: Trestle, before: int) -> Dictionary:
	var by_kind := {}
	for m in tr.get_members():
		if m.broken:
			by_kind[String(m.kind)] = int(by_kind.get(String(m.kind), 0)) + 1
	var caps := 0
	for b in tr.bents:
		if (b.cap as StructureMember).broken:
			caps += 1
	var rails := 0
	for r: Dictionary in tr.rails:
		if (r.member as StructureMember).broken:
			rails += 1
	return {"broken": _broken(tr) - before, "by_kind": by_kind, "bents_down": caps, "rails_gone": rails,
		"deck_damage": tr.line.state.damage().filter(func(d: Dictionary) -> bool: return float(d.from_s) >= tr.from_s and float(d.to_s) <= tr.to_s).size()}


func summary(spec: Dictionary, tr: Trestle, train: Train, t_fire: float, t_off: float, fired: Dictionary, before: int, empty: Dictionary) -> Dictionary:
	var out := {"spec": spec, "fired": fired, "t_fire": t_fire, "t_off": t_off, "derail": train.derail.duplicate()}
	out["after"] = _state(tr, before)
	if not empty.is_empty():
		out["empty"] = empty
	out["outcome"] = "fell" if not train.derail.is_empty() else ("crossed" if str(spec.train) == "cross" else "no train")
	var rubble := 0
	var awake := 0
	for rb in tr.rubble:
		if is_instance_valid(rb):
			rubble += 1
			if not rb.sleeping and not rb.freeze:
				awake += 1
	out["rubble"] = {"pieces": rubble, "awake_at_end": awake}
	if train.wreck:
		var fell := 0
		var deck_y := tr.line.point_at((tr.from_s + tr.to_s) * 0.5).y
		var fastest := 0.0
		for bi in train.wreck.bodies.size():
			var rb := train.wreck.body(bi)
			if rb == null:
				continue
			var local := tr.line.global_transform.affine_inverse() * rb.global_position
			if local.y < deck_y - 10.0:
				fell += 1
			fastest = maxf(fastest, rb.linear_velocity.length())
		var where := []
		for bi in train.wreck.bodies.size():
			var rb := train.wreck.body(bi)
			if rb == null:
				continue
			var l := tr.line.global_transform.affine_inverse() * rb.global_position
			var ss := tr.line.curve.get_closest_offset(l)
			var under := ""
			var q := PhysicsRayQueryParameters3D.create(rb.global_position + Vector3.UP * 0.5, rb.global_position + Vector3.DOWN * 4.0, Layers.WORLD | Layers.DEBRIS, [rb.get_rid()])
			var hit := rb.get_world_3d().direct_space_state.intersect_ray(q)
			if hit:
				var c: Node = hit.collider
				var ms: Array = c.get_meta(&"members", []) if c.has_meta(&"members") else []
				under = " on %s%s%s" % [c.name, (" " + str(ms.slice(0, 2)) + " (%d)" % ms.size()) if not ms.is_empty() else "", " F" if c is RigidBody3D and (c as RigidBody3D).freeze else (" S" if c is RigidBody3D and (c as RigidBody3D).sleeping else "")]
			where.append("%s/%s s%.1f dy%.1f v%.1f%s%s" % [train.wreck.bodies[bi].car, train.wreck.bodies[bi].part, ss, l.y - tr.line.point_at(ss).y, rb.linear_velocity.length(), " F" if rb.freeze else "", under])
		var gaps := []
		for st: Dictionary in tr.line.state.damage():
			if float(st.from_s) >= tr.from_s and float(st.to_s) <= tr.to_s:
				gaps.append("%s %.1f-%.1f" % [st.kind, float(st.from_s), float(st.to_s)])
		out["wreck"] = {"bodies": train.wreck.bodies.size(), "fell_into_gorge": fell, "events": train.wreck.events.duplicate(), "where": where, "gaps": gaps,
			"bents_s": pick_bents(tr, spec).map(func(b: Dictionary) -> float: return snappedf(float(b.s), 0.1))}
		out["flight"] = flight_report(tr, train)
		out["air_pull_kn"] = train.wreck.max_air_pull.duplicate()
		out["bents_hit"] = _bents_hit(tr, spec)
	out["rail_events"] = tr.rail_events.duplicate()
	out["high_rubble"] = high_rubble(tr)
	out["carried"] = carried(tr)
	out["deck_line"] = _deck_line.duplicate()
	out["hanging"] = tr.hanging.size()
	out["load_cost"] = tr.load_cost.duplicate()
	var from := _fire_wall if _fire_wall >= 0.0 else 0.0
	out["frames"] = frame_report(from)
	var t2 := _off_wall if _off_wall >= 0.0 else -1.0
	if t2 >= 0.0:
		out["frames_fall"] = frame_report(t2)
	out["prof_ms_a_frame"] = _prof(frames.size())
	out["slow_frames"] = slow.duplicate()
	return out


func _prof(n: int) -> Dictionary:
	var out := {}
	for k: StringName in Prof._sum:
		var ms := float(Prof._sum[k]) / 1000.0 / maxf(n, 1)
		if ms > 0.05 and not String(k).begins_with("q_") and not String(k).begins_with("n_"):
			out[String(k)] = snappedf(ms, 0.01)
	return out


## The frames from `from_t` on: the worst, the second worst, how many over 50 and 100 ms, the
## longest slow spell (frames under 50 fps at Sean's, gaps under 0.1 s joined), the gate.
func frame_report(from_t: float) -> Dictionary:
	var worst := 0.0
	var second := 0.0
	var over50 := 0
	var over100 := 0
	var spell := 0.0
	var spell_from := -1.0
	var spell_to := -1.0
	var last_slow := -1.0
	var n := 0
	var sum := 0.0
	var before := 0.0
	var nb := 0
	var worst_t := 0.0
	for i in frames.size():
		var ms := frames[i]
		var t := frame_t[i]
		if t < from_t - 0.05:
			before += ms
			nb += 1
			continue
		n += 1
		sum += ms
		if ms > worst:
			second = worst
			worst = ms
			worst_t = t - from_t
		elif ms > second:
			second = ms
		if ms > 50.0:
			over50 += 1
		if ms > 100.0:
			over100 += 1
		if ms * 0.65 > 20.0:
			last_slow = t - from_t
			if spell_to < 0.0 or t - spell_to > 0.1:
				spell_from = t - ms / 1000.0
			spell_to = t
			spell = maxf(spell, spell_to - spell_from)
	var k := 0.65
	return {"frames": n, "mean_ms": snappedf(sum / maxf(n, 1), 0.01), "before_mean_ms": snappedf(before / maxf(nb, 1), 0.01),
		"worst_ms": snappedf(worst, 0.1), "worst_at_s": snappedf(worst_t, 0.01), "second_ms": snappedf(second, 0.1),
		"over_50": over50, "over_100": over100, "last_under_50fps_s": snappedf(last_slow, 0.01),
		"sean_worst_ms": snappedf(worst * k, 0.1), "slow_spell_s": snappedf(spell, 0.01),
		"gate": "pass" if worst * k < 100.0 and spell < 0.5 else "fail"}
