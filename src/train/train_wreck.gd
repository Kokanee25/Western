class_name TrainWreck
extends RefCounted
## A train off the rails (train step 5, #616; docs/briefs/train.md): the hand-off from the 1D train
## on its curve to Jolt rigid bodies, as animation hands off to the ragdoll.
##
##   - Each car becomes a RigidBody3D with its own shapes (TrainCars: decks, shells, the wheels, the
##     pilot) and its model, its mass the car's, going at the speed the 1D train had it, the way
##     its car pointed (and turning as the bend turned it): momentum handed over, not made up.
##   - The couplers become joints with their free play (`coupler_slack` along, a little across) and
##     loose in yaw, so the cars behind run in on the front, pile up and jackknife; a coupler
##     strained past `coupler_tears` (its pins sheared) lets go.
##   - The engine's leading wheels drop off the end of the broken rail toward that side (a nudge of
##     `derail_kick` m/s a m/s it was going, across): past that it's the physics, the ballast's
##     shoulder and the fill. At walking pace it lurches off and tips into the ballast; at speed, a
##     wreck.
##   - Two cars folded past `jackknife_deg` at their coupler come apart (Sean, #620): the coupler
##     shears and both break into sections, a tick apart.
##   - A car stopped harder than `car_break_dv` (m/s inside BREAK_WINDOW) breaks into big sections:
##     its front half, its back half and its roof (a shell's), each its own body with its share of
##     the shapes and the model (TrainModels.car_section), never every board. Off a bridge (#1399)
##     it splits instead where its sills break, and trucks, wheels and the engine's stack, dome, cab
##     and boiler come off by their own blows (WreckBreaks).
##   - Men riding (the engineer, the passengers) ride on in their places till their car jolts past
##     `thrown_g` or tips past THROWN_TILT: then they go limp, moving on as they were (HumanBody.
##     go_limp carries each part's own speed) while the car stops under them: thrown by their own
##     bodies, not a script.
##   - What's left lies as rubble does everywhere: in the `rubble` group, frozen by RubbleSleep once
##     it's still and nothing near has moved, let go on a blow or a blast.
##
## `to_dict` keeps it by the route's places (each body's transform in the line's frame at its
## section and distance along it), `TrainWreck.restore` lays it again on a line built from the
## same route or a re-laid one.

const BREAK_WINDOW := 0.15
const THROWN_TILT := 35.0
## The first moments of the hand-off are the bodies settling onto the track (a few cm): no jolt
## is read before this, s.
const SETTLE_S := 0.15
## A wreck body this far under its line has gone through the ground (the deepest gorge is ~70 m).
const LOST_BELOW := 150.0
## Beyond its length a car reaches this much (m) across and up from its middle line, for what's
## held still in its way (RubbleSleep.clear_way: a car's half width, ~1.5, and up to its roof).
const CLEAR_SIDE := 3.0


## Body i as a RigidBody3D, or null once it's gone (a car broken into sections).
func body(i: int) -> RigidBody3D:
	var o: Variant = bodies[i].body
	return o as RigidBody3D if is_instance_valid(o) and not (o as Node).is_queued_for_deletion() else null


## A wreck body: a train car's, or a section of one.
const GROUP := &"train_wreck"

var train: Train
var tuning: TrainTuning
## Bodies: [{body: RigidBody3D, car (index), kind, part ("whole", "front", "back", "roof")}].
var bodies: Array[Dictionary] = []
## Couplers still holding: [{joint, a, b (indices into bodies), at_a, at_b (anchors in each body's frame)}].
var couplers: Array[Dictionary] = []
## Riders still riding: [{man, body (index)}].
var riders: Array[Dictionary] = []
## What happened, in order: {t, what, car, ...} (couplers torn, cars broken, men thrown).
var events: Array[Dictionary] = []
var time := 0.0
## Each body's speed a little while ago, for its jolt: body index -> [[t, velocity], ...].
var _hist := {}
var _rng := RandomNumberGenerator.new()
var _limp_tick := -1
## The couplers' play in pitch, degrees (loose off a bridge: `start`).
var _pitch := 15.0
## Bodies whose riders the jolt has thrown (index -> [g, tilt] when it did): the rest go a tick apart.
var _jolted := {}
## The most each coupler (by the body in front of it) has folded, degrees (for the lab).
var max_fold := {}
## The most pull each coupler (by the body in front of it) took with a car of it in the air, kN (#1372).
var max_air_pull := {}
## Off a bridge (kind `fell`, #658): each body's height on the rails at the hand-off, and whether
## it's landed (a jolt past `LAND_G` once it's a metre under it). Till the first car is down, and
## while either car at a coupler is in the air (under the rails and not yet down), that coupler
## holds whatever it folds or pulls (the derail's jackknife rule is for the flat):
## the cars go over the edge one by one on their couplers like a chain, and come apart only where
## they land (the jolt, the joint's strain after it).
var fell := false
var _y0 := {}
var landed := {}
const LAND_G := 3.0

## Cars waiting to break up (indices into bodies): a jackknife's two, a tick apart.
var _to_break: Array[int] = []
## Off a bridge, what breaks from its own blow (#1399): frames at their sills, trucks, wheels, the
## engine's stack, dome, cab and boiler.
var breaks: WreckBreaks
## The cars of boards, which break into sections (the engine and tender are iron: they don't).
const BREAKS: Array[StringName] = [&"ore", &"box", &"express", &"coach"]


func _init(t: Train) -> void:
	train = t
	tuning = t.tuning
	_rng.seed = hash(Vector2i(int(t.sim.s * 100.0), int(t.sim.time * 60.0)))


func _host() -> Node3D:
	return train.track.get_parent() as Node3D if train.track.get_parent() is Node3D else train.track


func _physics_mat() -> PhysicsMaterial:
	var m := PhysicsMaterial.new()
	m.friction = tuning.wreck_friction
	m.bounce = 0.02
	return m


## Hand the train over to the bodies, moving as the 1D train had it.
func start(what: Dictionary) -> void:
	var sim := train.sim
	var view := train.view
	var host := _host()
	var mat := _physics_mat()
	# The drawn cars and trucks where the solids are now (#1399): far from the player the view isn't
	# placed every frame (Train._process), nor its solids every tick: the wreck took the drawn trucks over
	# as last drawn, 300 m back (its own blows read them as thrown at 500 m/s).
	view.place(1.0)
	if train.far:
		# (Only far: placed by hand every tick near, teleporting them again jolted the train going over the
		# end, test_the_train_goes_over_the_end_coupled 1 in 6 short of its 6 m, main build #5934.)
		view.place_solids(true)
	for i in sim.cars.size():
		var solid := view.solids[i]
		var car: Dictionary = sim.cars[i]
		var rb := _body(host, solid.global_transform, float(car.mass), mat, "%sWreck" % String(car.name).capitalize())
		# Its shapes and ladders, and the riders on it: what was the solid's is the body's.
		for c in solid.get_children():
			if c is CollisionShape3D or c is Ladder:
				c.reparent(rb, true)
			elif c is HumanBody:
				c.reparent(rb, true)
				riders.append({"man": c, "body": i})
				_ride(c as HumanBody, rb, true)
		# The drawn car and its trucks.
		view.bodies[i].reparent(rb, true)
		for w in 2:
			view.trucks[i * 2 + w].reparent(rb, true)
		rb.set_meta(&"train_car", i)
		rb.set_meta(&"surface", solid.get_meta(&"surface", &"wood"))
		rb.set_meta(&"wreck_part", "whole")
		_centre_low(rb, car)
		# Its speed along the way it pointed, and the bend's turn.
		var fwd := -solid.global_basis.z
		var mid := float(sim.x[i]) - float(car.length) * 0.5
		var k := train.track.curvature_at(mid)
		rb.linear_velocity = fwd * float(sim.vel[i])
		rb.angular_velocity = solid.global_basis.y * float(sim.vel[i]) * k
		rb.set_meta(&"wreck_i", bodies.size())
		bodies.append({"body": rb, "car": i, "kind": car.kind, "part": "whole"})
		solid.collision_layer = 0
		solid.queue_free()
	view.solids.clear()
	# Off a bridge (the deck gone from under it) a car hangs from its coupler: link and pin takes a
	# pull, not a bending moment, so it swings free in pitch and its weight drags the rest over the
	# edge (held at step 5's 15 degrees, the cars on the deck held a 31 t engine out over a 19 m
	# hole like a beam: the trestle lab, #623).
	fell = StringName(what.get("kind", "")) == &"fell"
	_pitch = 70.0 if fell else 15.0
	if fell:
		breaks = WreckBreaks.new(self)
	for i in bodies.size():
		_y0[i] = (bodies[i].body as RigidBody3D).global_position.y
		if fell:
			# Off a bridge it strikes what's left of it on the way down (#1372).
			var rb := bodies[i].body as RigidBody3D
			rb.contact_monitor = true
			# (every wheel and the frame on the ground: what breaks reads them all, #1399)
			rb.max_contacts_reported = 96
	for j in sim.cars.size() - 1:
		_couple(j, j + 1)
	if StringName(what.get("kind", "")) == &"fell":
		# The deck gone from under it (a bridge): nothing throws it across; what's over the gap falls.
		events.append({"t": 0.0, "what": "fell", "kmh": absf(float(sim.vel[0])) * 3.6, "car": int(what.get("car", -1))})
		sim.set_speed(0.0)
		return
	# The engine's leading wheels off the end of the broken rail: across toward that side, its nose down.
	var e := body(0)
	var side := float(what.get("side", 0))
	if side == 0.0:
		side = -1.0 if _rng.randf() < 0.5 else 1.0
	var speed := absf(float(sim.vel[0]))
	var across := clampf(speed * tuning.derail_kick, tuning.derail_kick_min, 3.0)
	var nose := e.global_transform * Vector3(0.0, 0.5, -float(sim.cars[0].length) * 0.5)
	e.apply_impulse(e.global_basis.x * side * across * e.mass, nose - e.global_position)
	events.append({"t": 0.0, "what": "derailed", "kmh": speed * 3.6, "side": side})
	sim.set_speed(0.0)


func _body(host: Node3D, at: Transform3D, mass: float, mat: PhysicsMaterial, nm: String) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.name = nm
	rb.mass = mass
	rb.physics_material_override = mat
	rb.collision_layer = Layers.WORLD
	rb.collision_mask = Layers.WORLD | Layers.DEBRIS
	rb.continuous_cd = true
	rb.can_sleep = true
	rb.add_to_group(&"rubble")
	rb.add_to_group(GROUP)
	host.add_child(rb)
	rb.global_transform = at
	return rb


## Its weight low, where a car's is (the frame, the trucks, the boiler on the engine).
func _centre_low(rb: RigidBody3D, car: Dictionary) -> void:
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	var h := 1.5 if car.kind in [&"engine"] else (1.2 if car.kind == &"tender" else 0.9)
	rb.center_of_mass = Vector3(0.0, h, 0.0)


## The coupler between bodies a and b (car j and j + 1) as a joint at the middle of their gap.
func _couple(a: int, b: int) -> void:
	var ra := bodies[a].body as RigidBody3D
	var rbb := bodies[b].body as RigidBody3D
	var ca: Dictionary = train.sim.cars[bodies[a].car]
	var cb: Dictionary = train.sim.cars[bodies[b].car]
	var mid_a: float = (ca.trucks.x + ca.trucks.y) * 0.5
	var mid_b: float = (cb.trucks.x + cb.trucks.y) * 0.5
	var y := 0.8  # the drawheads' height
	var back_a := ra.global_transform * Vector3(0.0, y, float(ca.length) - mid_a)
	var front_b := rbb.global_transform * Vector3(0.0, y, -mid_b)
	_join(a, b, (back_a + front_b) * 0.5)


## The coupler's joint between bodies a (ahead) and b at `at` (world): link and pin, its free play
## along, loose in yaw (#616; and again on a broken car's section, #1395).
func _join(a: int, b: int, at: Vector3) -> void:
	var ra := bodies[a].body as RigidBody3D
	var rbb := bodies[b].body as RigidBody3D
	var j := Generic6DOFJoint3D.new()
	j.name = "Coupler%d" % a
	_host().add_child(j)
	j.global_transform = Transform3D(ra.global_basis, at)
	var half := tuning.coupler_slack * 0.5
	j.set_flag_x(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
	j.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
	j.set_flag_z(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
	j.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -0.03)
	j.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, 0.03)
	j.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -0.03)
	j.set_param_y(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, 0.03)
	j.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, -half)
	j.set_param_z(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, half)
	# Link and pin: it turns freely in yaw (the jackknife), a little in pitch and roll.
	for ax in [[j.set_flag_x, j.set_param_x, _pitch], [j.set_flag_y, j.set_param_y, 75.0], [j.set_flag_z, j.set_param_z, 25.0]]:
		(ax[0] as Callable).call(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
		(ax[1] as Callable).call(Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, deg_to_rad(-float(ax[2])))
		(ax[1] as Callable).call(Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, deg_to_rad(float(ax[2])))
	j.exclude_nodes_from_collision = false  # their ends bang together as they bunch
	j.node_a = j.get_path_to(ra)
	j.node_b = j.get_path_to(rbb)
	couplers.append({"joint": j, "a": a, "b": b, "at_a": ra.global_transform.affine_inverse() * at,
		"at_b": rbb.global_transform.affine_inverse() * at})


func tick(delta: float) -> void:
	time += delta
	if not _lips.is_empty() and Engine.get_physics_frames() >= int(_lips[0].tick):
		_lay_lip(_lips.pop_front())
	_couplers()
	_crush(delta)
	_unjam()
	# (Each body's speed from the tick before, as it was before this tick's contacts, for the pile's
	# reading of what two cars brought into each other: _v_last is overwritten body by body below.)
	_v_tick = _v_last.duplicate()
	_w_tick = _w_last.duplicate()
	if fell:
		# (All read before any car's own jolt is: one struck end on mustn't break on the tick it telescopes.)
		for i in bodies.size():
			var rb := body(i)
			if rb != null:
				_telescopes(i, rb)
	for i in bodies.size():
		var rb := body(i)
		if rb == null:
			continue
		if not rb.freeze and rb.global_position.y < train.track.to_global(Vector3(0.0, train.track.lowest - LOST_BELOW, 0.0)).y:
			# Through the ground somehow (a thin section at speed): falling for ever costs the
			# physics every tick (Structure's rubble the same).
			rb.freeze = true
			rb.visible = false
			events.append({"t": time, "what": "lost", "body": i})
			continue
		if breaks:
			breaks.read(i, rb)
		var ends := _ends(i)
		RubbleSleep.clear_way(rb, maxf(absf(ends.x), absf(ends.y)) + CLEAR_SIDE)  # (#1595: what's held in its way)
		_plough(rb)
		if fell:
			_strikes(i, rb)
			if bodies[i].kind in [&"engine", &"tender"] and rb.mass > 4000.0:
				_soil(i, rb, delta)
		_v_last[i] = rb.linear_velocity
		_w_last[i] = rb.angular_velocity
		var h: Array = _hist.get_or_add(i, [])
		h.append([time, rb.linear_velocity])
		while h.size() > 2 and float(h[1][0]) < time - BREAK_WINDOW:
			h.pop_front()
		var dv: Vector3 = rb.linear_velocity - (h[0][1] as Vector3)
		var span := maxf(time - float(h[0][0]), delta)
		var jolt := dv.length() / span / 9.81
		if fell and not landed.has(i) and _y0.has(i) and rb.global_position.y < float(_y0[i]) - 1.0 and jolt > LAND_G and _near_bed(rb):
			landed[i] = time
			_on_the_ground(rb)
			events.append({"t": time, "what": "landed", "car": int(bodies[i].car), "g": snappedf(jolt, 0.1)})
		var tilt := rad_to_deg(rb.global_basis.y.angle_to(Vector3.UP))
		_throw_riders(i, jolt, tilt)
		# (Off a bridge a car's frame breaks where its sills do: WreckBreaks.)
		if not fell and bodies[i].part == "whole" and dv.length() > tuning.car_break_dv and bodies[i].kind in BREAKS and not telescoped.has(i):
			_break_car(i, dv.length())
	if breaks:
		breaks.tick()
	# Cars a jackknife broke, one a tick (a car's sections are three models built: ~a frame's share).
	while not _to_break.is_empty():
		var j: int = _to_break.pop_front()
		if j < bodies.size() and bodies[j].part == "whole" and bodies[j].kind in BREAKS and body(j) != null and not telescoped.has(j):
			_break_car(j, 0.0, "jackknife")
			break


## Off the rails a car's wheels still roll over the ties (its grip, `wreck_friction`, is the
## wheels' on what they meet), but off the bed it ploughs: a drag of up to `plough_g` of its
## weight, against its going, as far as it's out past the ballast's top, pulled at its bottom (so
## a car running off the shoulder digs in and goes over).
func _plough(rb: RigidBody3D) -> void:
	if rb.freeze or rb.sleeping:
		return
	var v := rb.linear_velocity
	v.y = 0.0
	var speed := v.length()
	if speed < 0.05:
		return
	var line := train.track
	var local := line.global_transform.affine_inverse() * rb.global_position
	if local.y < line.lowest - 2.5:
		return  # well under the line (fallen off a bridge): nothing to plough
	var s := line.curve.get_closest_offset(local)
	var p := line.point_at(s)
	if local.y < p.y - 2.5 or (line.on_crossing(s) and local.y < p.y + 4.0 and _off_deck(line, s, local)):
		return  # falling, or off a bridge's deck: nothing under its wheels to plough
	var off := Vector2(local.x - p.x, local.z - p.z).length()
	var out := clampf((off - tuning.ballast_top * 0.5 + 0.6) / 1.0, 0.0, 1.0)
	var g := tuning.roll_g + (tuning.plough_g - tuning.roll_g) * out
	var f := -v / speed * minf(g * rb.mass * 9.81, rb.mass * speed / get_physics_dt())
	# (At its wheels' height under its middle: offset from the body's origin, the world's way round.)
	rb.apply_force(f, rb.global_basis * Vector3(rb.center_of_mass.x, 0.2, rb.center_of_mass.z))


## Off the sides of a bridge's deck (past its ties' ends).
func _off_deck(line: TrackLine, s: float, local: Vector3) -> bool:
	var p := line.point_at(s)
	return Vector2(local.x - p.x, local.z - p.z).length() > tuning.tie_size.x * 0.5 + 0.3


func get_physics_dt() -> float:
	return 1.0 / Engine.physics_ticks_per_second


## A coupler pulled past `coupler_tears` from where it holds (its pins sheared, its link bent) lets go.
func _couplers() -> void:
	for k in range(couplers.size() - 1, -1, -1):
		var c: Dictionary = couplers[k]
		var ra := body(c.a)
		var rbb := body(c.b)
		var gone := ra == null or rbb == null or not is_instance_valid(c.joint)
		var why := "gone"
		if not gone:
			# Jackknifed (Sean, #620: "if they're jackknifing make them come apart"): folded past
			# `jackknife_deg` at the coupler, its pin shears and both cars break up there.
			var fold := _fold(ra, rbb)
			max_fold[c.a] = maxf(float(max_fold.get(c.a, 0.0)), fold)
			if fell and (landed.is_empty() or in_air(int(c.a)) or in_air(int(c.b))):
				# Trial B (#1372): with `coupler_air_pull` set, a coupler with a car in the air lets go
				# when the pull on it passes that (its pin shears), and the car flies on free.
				var pull := _air_pull(int(c.a), int(c.b))
				max_air_pull[c.a] = maxf(float(max_air_pull.get(c.a, 0.0)), snappedf(pull / 1000.0, 1.0))
				if tuning.coupler_air_pull <= 0.0 or pull <= tuning.coupler_air_pull * 1000.0:
					continue
				gone = true
				why = "pulled in the air"
				events.append({"t": time, "what": "coupler pulled", "kn": snappedf(pull / 1000.0, 1.0), "between": [bodies[c.a].car, bodies[c.b].car]})
				if is_instance_valid(c.joint):
					(c.joint as Node).queue_free()
				couplers.remove_at(k)
				events.append({"t": time, "what": "coupler torn", "why": why, "between": [bodies[c.a].car, bodies[c.b].car]})
				continue  # going over it holds (till the first car's down, and in the air): they come apart where they land
			if fold > tuning.jackknife_deg:
				gone = true
				why = "jackknife"
				for side in [c.a, c.b]:
					if not _to_break.has(side):
						_to_break.append(side)
			else:
				var pa: Vector3 = ra.global_transform * (c.at_a as Vector3)
				var pb: Vector3 = rbb.global_transform * (c.at_b as Vector3)
				gone = pa.distance_to(pb) > tuning.coupler_tears
				why = "strained"
		if gone:
			if is_instance_valid(c.joint):
				(c.joint as Node).queue_free()
			couplers.remove_at(k)
			events.append({"t": time, "what": "coupler torn", "why": why, "between": [bodies[c.a].car, bodies[c.b].car]})


## The pull on the coupler between bodies a and b, N, by a car of it in the air (#1372): what acts
## on that car besides its weight, m (a - g), its acceleration over the last `PULL_WINDOW` s. In the
## air nothing else holds it (a bent it strikes on the way down counts too: that tears a coupler as
## well). Both in the air, the lesser (the other may be striking something).
func _air_pull(a: int, b: int) -> float:
	var out := -1.0
	for i in [a, b]:
		if not in_air(i):
			continue
		var h: Array = _hist.get(i, [])
		var rb := body(i)
		if h.size() < 2 or rb == null:
			continue
		var k := h.size() - 1
		while k > 0 and float(h[h.size() - 1][0]) - float(h[k - 1][0]) <= PULL_WINDOW:
			k -= 1
		var span := float(h[h.size() - 1][0]) - float(h[k][0])
		if span <= 0.0:
			continue
		var acc: Vector3 = ((h[h.size() - 1][1] as Vector3) - (h[k][1] as Vector3)) / span
		var f := rb.mass * (acc - Vector3.DOWN * 9.81).length()
		out = f if out < 0.0 else minf(out, f)
	return maxf(out, 0.0)


const PULL_WINDOW := 0.05


## Off a bridge, a car in the air (or just landing) striking a member of the bridge breaks it as the
## bridge's own falling timber does (Structure._on_rubble_hit: what its point of contact brings into
## the blow, `Structure.strike`, past the wood's `impact_toughness` a cubic metre of the member).
## Without it the far edge of a hole was a wall to the engine (#1372: the stringers lying on the
## standing cap, 2 m under the deck, stopped a 31 t engine from 14 m/s dead), and nothing it fell
## on broke. Only the bridge's members (a Trestle's), only off a bridge (kind `fell`).
## Read every tick while it's in the air (a first touch is often a graze, and a car then grinds
## into the member with no new contact to report).
func _strikes(i: int, rb: RigidBody3D) -> void:
	if not _y0.has(i) or rb.sleeping:
		return
	var st := PhysicsServer3D.body_get_direct_state(rb.get_rid())
	if st == null:
		return
	for c in st.get_contact_count():
		var o := st.get_contact_collider_object(c)
		if o is RigidBody3D and (o as RigidBody3D).freeze:
			RubbleSleep.let_go(o, " (the train)")  # (held still, it'd hold the train up like the ground)
	if rb.global_position.y > float(_y0[i]) - 1.0 or (landed.has(i) and time - float(landed[i]) > 0.3):
		return  # on the deck still, or down and settling
	var seen := {}
	for c in st.get_contact_count():
		var o := st.get_contact_collider_object(c)
		if o is StructureMember and not seen.has(o) and (o as StructureMember).get_parent() is Trestle:
			seen[o] = true
			_strike(i, rb, o as StructureMember)


func _strike(i: int, rb: RigidBody3D, hit: StructureMember) -> void:
	var tr := hit.get_parent() as Trestle
	if hit.broken:
		return
	var v: Vector3 = _v_last.get(i, rb.linear_velocity)
	if v.length() < tr.tuning.harmless_speed:
		return
	var whole := 0.5 * rb.mass * v.length_squared()
	var energy := Structure.struck_energy(rb, hit, v, whole)
	var takes := tr.tuning.impact_toughness * hit.volume()
	if energy > takes:
		events.append({"t": time, "what": "struck", "car": int(bodies[i].car), "member": String(hit.member_id).get_slice("/", 1) + "/" + String(hit.kind), "kj": snappedf(energy / 1000.0, 1.0)})
		# It goes through: the member took only what breaks it, the rest goes back to the car (as
		# BodyImpacts._give_back does for a man thrown through a railing); the solver had stopped it
		# against the member as if it were the ground.
		var k := sqrt(maxf(1.0 - takes / maxf(whole, 1.0), 0.0))
		_through(i, tr, hit, v * k, _w_last.get(i, rb.angular_velocity))


## Down on the bed (#1399): within LAND_OVER_BED m of the ground under it, where a Ground reaches (else
## anywhere: the lab's gorge). A jolt higher up is the bridge's timber struck on the way down: counted as
## landed, the cars split at their couplers' jackknife in the air (Sean on #1399's GPU film: "all the cars are
## breaking apart mid fall").
func _near_bed(rb: RigidBody3D) -> bool:
	var g := Ground.of(rb.get_tree())
	if g == null or not _ground_has(g, rb.global_position):
		return true
	return rb.global_position.y - g.height_at(rb.global_position.x, rb.global_position.z) < LAND_OVER_BED


const LAND_OVER_BED := 4.0


## The landing (#1383): an iron car off a bridge coming down on the ground digs in. The soil gives
## as soil does (TrainTuning's landing group: F = (q + rho v^2 / 2) A at the point that strikes), not
## as the rock Jolt's contact makes of it: the crater is dug just ahead of the point (`Ground.take`,
## its spoil thrown out as the lip), the speed the solver took in its rigid stop given back, and the
## soil's force acting at the point while it's in the ground, so the car stops over the crater's depth
## and turns over its nose by how it struck (folds onto its back, rolls, or ploughs on), sliding on the
## way it was going with what's left. Where there's no Ground under it (the lab's gorge), nothing.
## Body index -> {p (the point, in the body's frame), top (the ground's surface there, y), until, a (m^2)}.
var _digging := {}
## Body index -> the craters it's dug: [{at, depth, radius, v, m3, t}].
var craters := {}
## Craters' lips still to lay, a heap at a time: [{at, bank, r, tick}].
var _lips: Array[Dictionary] = []
const LIP_HEAPS := 2
## Ticks after the dig its lip starts, and between heaps.
const LIP_AFTER := 20
const LIP_EVERY := 20


func _soil(i: int, rb: RigidBody3D, delta: float) -> void:
	if rb.freeze or rb.global_position.y > float(_y0.get(i, INF)) - 3.0:
		return
	var dig: Variant = _digging.get(i)
	if dig != null:
		_soil_force(i, rb, dig, delta)
	var made: Array = craters.get(i, [])
	if not made.is_empty() and time - float(made[-1].t) < 3.0:
		# Pressed into a dug tile's height field it'd be held between it and the earth's column under it
		# and thrown out at speed (Ground.rescue, as Structure does its rubble): one landing ran 34 m/s.
		var g := Ground.of(rb.get_tree())
		if g:
			g.rescue(rb)
	if made.size() >= tuning.dig_max:
		return
	# The point of it nearest the ground going down: its lowest by its shapes, against the speed it
	# comes down at there (this tick's, or the one before if the solver's stopped it already).
	var com := rb.global_transform * rb.center_of_mass
	var v_now := rb.linear_velocity
	var w_now := rb.angular_velocity
	var v_was: Vector3 = _v_last.get(i, v_now)
	var w_was: Vector3 = _w_last.get(i, w_now)
	var low := Vector3.INF
	for w in _low_points_of(rb):
		if w.y < low.y:
			low = w
	if low == Vector3.INF:
		return
	var r := low - com
	var close_now := -(v_now + w_now.cross(r)).y
	var close_was := -(v_was + w_was.cross(r)).y
	var closing := maxf(close_now, close_was)
	if closing < tuning.dig_speed:
		return
	# The ground's own surface under it (a ray would stop on the timber lying on it), where a Ground
	# reaches (the valley's bake, the town's 2 km; not the lab's gorge).
	var ground := Ground.of(rb.get_tree())
	if ground == null or not _ground_has(ground, low):
		return
	var top := ground.height_at(low.x, low.z)
	# (Up to a timber's depth over it: what lies on the bed under it is driven into it, the crater
	# opening under that too.)
	if low.y - top > closing * delta * 2.5 + 1.0:
		return
	var at := Vector3(low.x, top, low.z)
	for c: Dictionary in made:
		if (c.at as Vector3).distance_to(at) < 1.5:
			return  # (still in the crater it dug)
	# The stopped tick undone: what it brought into the ground, given back (the soil takes it now).
	var v: Vector3 = v_now
	var w: Vector3 = w_now
	if close_was > close_now:
		v = v_was
		w = w_was
		rb.linear_velocity = v
		rb.angular_velocity = w
	var m := _mass_at(rb, r, Vector3.UP)
	var depth := _dig_depth(m, closing)
	depth = minf(depth, ground.tuning.earth_depth)  # (the hardpan under the earth: Ground.take's floor)
	if depth < 0.15:
		return  # (a knock: the ground takes it as ground)
	var radius := sqrt(tuning.dig_area / PI) + depth * 0.6
	var t_dig := Prof.start()
	var bank := ground.take(at, radius, depth)
	var take_ms := (Time.get_ticks_usec() - t_dig) / 1000.0
	Prof.stop(&"wreck_dig", t_dig)
	# Half the earth it pushes aside is pressed into the ground round it (a blunt body driven into soil
	# compacts it, as a blast's crater keeps its `crater_packed` share); the rest is heaved out as the
	# lip (it comes up loose: Ground.put swells it), in LIP_HEAPS heaps round it from just outside the
	# rim, near the angle it lies at, a quarter second apart once the landing's first blows are over:
	# laid steep against the rim in one edit, Ground's slump spent 1-2 s in a frame, and every edit of
	# the ground is ~80 ms of the people's sight taking its tiles again the frame after (the landing
	# runs, #1383). Lips: [{at, bank, r, tick}].
	var spin := _rng.randf() * TAU
	var next := maxi(Engine.get_physics_frames() + LIP_AFTER, int(_lips[-1].tick) + LIP_EVERY if not _lips.is_empty() else 0)
	for k in LIP_HEAPS:
		var a := spin + TAU * k / LIP_HEAPS
		# (each wholly outside the rim, from 1.3 radii out: one reaching over it slid into the crater,
		# Ground's slump 300-650 ms a heap; a heap of this much this wide lies at ~25 degrees)
		var c := at + Vector3(cos(a), 0.0, sin(a)) * radius * 2.3
		_lips.append({"at": c, "bank": bank * 0.5 / LIP_HEAPS, "r": radius, "tick": next + k * LIP_EVERY})
	RubbleSleep.disturbed(rb, at, radius * 2.0)
	made.append({"at": at, "depth": depth, "radius": radius, "v": closing, "m3": bank, "t": time})
	craters[i] = made
	_digging[i] = {"p": rb.global_transform.affine_inverse() * low, "top": at.y + 0.1, "until": time + 1.5}
	events.append({"t": time, "what": "dug in", "car": int(bodies[i].car), "v": snappedf(closing, 0.1),
		"depth_m": snappedf(depth, 0.01), "radius_m": snappedf(radius, 0.01), "m3": snappedf(bank, 0.1),
		"mass_t": snappedf(m / 1000.0, 0.1), "take_ms": snappedf(take_ms, 0.1)})


func _lay_lip(lip: Dictionary) -> void:
	var ground := Ground.of(train.track.get_tree()) if train.track.is_inside_tree() else null
	if ground == null:
		return
	var t_lip := Prof.start()
	var at: Vector3 = lip.at
	at.y = ground.height_at(at.x, at.z)
	ground.put(at, float(lip.bank), float(lip.r))
	Prof.stop(&"wreck_dig", t_lip)


## The soil's resistance at the point that dug in, while it's in the ground: (q + rho v^2 / 2) A against
## the point's going, never more than stops it this tick.
func _soil_force(i: int, rb: RigidBody3D, dig: Dictionary, delta: float) -> void:
	var w := rb.global_transform * (dig.p as Vector3)
	if time > float(dig.until) or w.y > float(dig.top):
		if time > float(dig.until) or w.y > float(dig.top) + 1.0:
			_digging.erase(i)
		return
	var com := rb.global_transform * rb.center_of_mass
	var r := w - com
	var vp := rb.linear_velocity + rb.angular_velocity.cross(r)
	var speed := vp.length()
	if speed < 0.05 or vp.y >= 0.0:
		# (#1399) Soil resists a body driven into it; it doesn't pull it back. Coming up or out (the
		# nose lifting over the crater's rim as the engine topples), nothing holds it: before, this
		# held the nose against any going for 1.5 s, a pin the engine turned about as on concrete.
		return
	var dir := -vp / speed
	var f := (tuning.soil_bearing_kpa * 1000.0 + 0.5 * tuning.soil_density * speed * speed) * tuning.dig_area
	f = minf(f, _mass_at(rb, r, dir) * speed / delta)
	rb.apply_force(dir * f, w - rb.global_position)


## Down (#1383): what it slides on now is the ground, at `ground_friction`, not its wheels on the ties.
func _on_the_ground(rb: RigidBody3D) -> void:
	var m := PhysicsMaterial.new()
	m.friction = tuning.ground_friction
	m.bounce = 0.02
	rb.physics_material_override = m


## Whether `g` reaches out to `p` (world): the valley's bake, or the town's ground to its reach.
static func _ground_has(g: Ground, p: Vector3) -> bool:
	if g.terrain:
		return g.terrain.rect().has_point(Vector2(p.x, p.z))
	return absf(p.x - g.global_position.x) < g.tuning.reach_half and absf(p.z - g.global_position.z) < g.tuning.reach_half


## How deep (m) a body felt as `m` kg at its point goes into the soil from `v` m/s: Poncelet's
## m v dv/dx = -(q + rho v^2 / 2) A, integrated.
func _dig_depth(m: float, v: float) -> float:
	var q := tuning.soil_bearing_kpa * 1000.0
	var rho := tuning.soil_density
	return m / (rho * tuning.dig_area) * log(1.0 + rho * v * v / (2.0 * q))


## The mass a push along `n` at `r` (from its centre of mass) feels: 1 / (1/m + (r x n) . I^-1 (r x n)).
func _mass_at(rb: RigidBody3D, r: Vector3, n: Vector3) -> float:
	var st := PhysicsServer3D.body_get_direct_state(rb.get_rid())
	if st == null:
		return rb.mass
	var rn := r.cross(n)
	return 1.0 / (1.0 / rb.mass + rn.dot(st.inverse_inertia_tensor * rn))


## Its shapes' points that could touch the ground first, in the world (Ground's, and a cylinder's rims).
static func _low_points_of(rb: RigidBody3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var xf := rb.global_transform
	for o: int in rb.get_shape_owners():
		if rb.is_shape_owner_disabled(o):
			continue
		var sxf := xf * rb.shape_owner_get_transform(o)
		for k in rb.shape_owner_get_shape_count(o):
			var s := rb.shape_owner_get_shape(o, k)
			var pts: Array[Vector3] = []
			if s is CylinderShape3D:
				var c := s as CylinderShape3D
				for y in [-c.height * 0.5, c.height * 0.5]:
					for d: Vector3 in [Vector3(c.radius, 0, 0), Vector3(-c.radius, 0, 0), Vector3(0, 0, c.radius), Vector3(0, 0, -c.radius)]:
						pts.append(Vector3(0.0, y, 0.0) + d)
			else:
				pts = Ground._low_points(s)
			for p in pts:
				out.append(sxf * p)
	return out


## Each body's velocity at the end of the tick before (what it brings into a contact).
var _v_last := {}
var _w_last := {}
var _v_tick := {}
var _w_tick := {}


func _through(i: int, tr: Trestle, hit: StructureMember, v: Vector3, w: Vector3) -> void:
	if is_instance_valid(tr) and is_instance_valid(hit) and not hit.broken:
		tr.break_member(hit, v * 0.3)
	var rb := body(i)
	if rb != null:
		rb.linear_velocity = v
		rb.angular_velocity = w


## Off a bridge, under the rails and not yet down (#658).
func in_air(i: int) -> bool:
	var rb := body(i)
	if rb == null or not fell or landed.has(i) or not _y0.has(i):
		return false
	return rb.global_position.y < float(_y0[i]) - 1.0


## How far two cars are folded at their coupler, degrees: the angle between their lines seen from above.
static func _fold(a: RigidBody3D, b: RigidBody3D) -> float:
	var fa := -a.global_basis.z
	var fb := -b.global_basis.z
	fa.y = 0.0
	fb.y = 0.0
	if fa.length() < 0.1 or fb.length() < 0.1:
		return 0.0  # one stood on its end: not a fold
	return rad_to_deg(fa.angle_to(fb))


## A rider's parts (posed, kinematic: his seat holds him) don't push his own car about while he
## rides it; thrown, they're bodies like any other in it.
func _ride(man: HumanBody, rb: RigidBody3D, on: bool) -> void:
	for seg in man.parts:
		var part := man.parts[seg] as PhysicsBody3D
		if part == null or not is_instance_valid(part):
			continue
		if on:
			rb.add_collision_exception_with(part)
		else:
			rb.remove_collision_exception_with(part)


func _throw_riders(i: int, jolt: float, tilt: float) -> void:
	if time < SETTLE_S:
		return
	if jolt >= tuning.thrown_g or tilt >= THROWN_TILT:
		if not _jolted.has(i):
			_jolted[i] = [jolt, tilt]
	if not _jolted.has(i):
		return
	jolt = _jolted[i][0]
	tilt = _jolted[i][1]
	for k in range(riders.size() - 1, -1, -1):
		var r: Dictionary = riders[k]
		if int(r.body) != i:
			continue
		var man := r.man as HumanBody
		if not is_instance_valid(man):
			riders.remove_at(k)
			continue
		# One man a tick goes limp (a ragdoll made is ~30 ms here: seven at once were a 215 ms
		# frame); the rest a tick or two later, as their car keeps jolting them.
		if _limp_tick == Engine.get_physics_frames():
			continue
		_limp_tick = Engine.get_physics_frames()
		riders.remove_at(k)
		man.remove_meta(&"train_rides")
		var rb := body(i)
		if rb:
			_ride(man, rb, false)
		man.go_limp()
		man.reparent(_host(), true)
		events.append({"t": time, "what": "thrown", "who": String(man.person_id), "car": bodies[i].car,
			"g": jolt, "tilt": tilt})


## The pile (#1395): off a bridge, a car striking another end on telescopes (TrainTuning's pile group):
## its frame rides over the other's end and goes into its body against the crushing of the one that
## gives, `telescope_crush_kn`, till they've stopped against each other (or it's gone `telescope_max`
## of the shorter's length in), then they're locked as one crushed heap. Jolt's contact made each car
## rock to the other: the one behind stopped on the one ahead in a tick and broke into sections there.
## Pairs going in: [{a (the striking body), b, n (world, along a's length toward the end that struck),
## went (m), t, v}]; the bodies in a pair or a heap: index -> the others' indices.
var _scoping: Array[Dictionary] = []
var telescoped := {}
## The locks of the heaps: [{joint, a, b}].
var _heaps: Array[Dictionary] = []
const TELESCOPE_END := 1.5  # (m from its end along it: the end sill and platform)
const TELESCOPE_S := 2.0  # (the most a crush lasts, s)
const TELESCOPE_IN := 0.1  # (m: less is a knock, and they part again)
## (m: stopped less far into each other than this, they're jammed, not locked: they part again too. A car
## coming down end first on one lying on the bed stopped 0.13 m in, was welded to it as it went on falling
## and turning, and swung it about as one stiff body (Sean, #1399's GPU film). This far, its frame is past
## the other's end sill (0.22 m) and well onto its platform (0.9 m), among its posts and seats. PROPOSED.)
const TELESCOPE_LOCK := 0.5


func _telescopes(i: int, rb: RigidBody3D) -> void:
	if rb.sleeping or rb.freeze or not String(bodies[i].part) in ["whole", "front", "back"]:
		return  # (a roof, a broken car's ghost, a part torn off: nothing to telescope)
	var st := PhysicsServer3D.body_get_direct_state(rb.get_rid())
	if st == null:
		return
	for c in st.get_contact_count():
		var o := st.get_contact_collider_object(c)
		if not (o is RigidBody3D) or not (o as Node).is_in_group(GROUP) or not (o as Node).has_meta(&"wreck_i"):
			continue
		var j := int((o as Node).get_meta(&"wreck_i"))
		if j == i or body(j) == null or not String(bodies[j].part) in ["whole", "front", "back", "roof"] or bodies[j].car == bodies[i].car or j in telescoped.get(i, []):
			continue
		if not (bodies[i].kind in BREAKS or bodies[j].kind in BREAKS):
			continue  # two iron cars don't telescope
		if in_air(i) and in_air(j):
			continue  # (bunching on their couplers going over: A holds them; they telescope where they land)
		var ob := o as RigidBody3D
		var p := st.get_contact_local_position(c)
		var lp := rb.global_transform.affine_inverse() * p
		var ends := _ends(i)
		var e := Vector3.ZERO
		if lp.z < ends.x + TELESCOPE_END:
			e = -rb.global_basis.z
		elif lp.z > ends.y - TELESCOPE_END:
			e = rb.global_basis.z
		else:
			continue  # struck along its side: a blow, not a telescoping
		var va: Vector3 = _v_tick.get(i, rb.linear_velocity) + (_w_tick.get(i, rb.angular_velocity) as Vector3).cross(p - rb.global_transform * rb.center_of_mass)
		var vb: Vector3 = _v_tick.get(j, ob.linear_velocity) + (_w_tick.get(j, ob.angular_velocity) as Vector3).cross(p - ob.global_transform * ob.center_of_mass)
		var rel := va - vb
		var closing := rel.dot(e)
		if closing < tuning.telescope_speed or closing < 0.7 * rel.length():
			continue
		_telescope(i, j, e, closing, p)
		return


## Body i's ends along its length, in its frame (z: the front, the back): its car's, or its section's.
func _ends(i: int) -> Vector2:
	var car: Dictionary = train.sim.cars[bodies[i].car]
	var mid: float = (car.trucks.x + car.trucks.y) * 0.5
	var l: float = car.length
	var cut: float = bodies[i].get("cut", l * 0.5)
	match String(bodies[i].part):
		"front":
			return Vector2(-mid, cut - mid)
		"back":
			return Vector2(cut - mid, l - mid)
	return Vector2(-mid, l - mid)


func _telescope(a: int, b: int, n: Vector3, v: float, at: Vector3) -> void:
	var ra := body(a)
	var rbb := body(b)
	# The tick the solver stopped them on, undone (the crush takes it now), and they pass into each other.
	for k: int in [a, b]:
		var r := body(k)
		if r.freeze:
			RubbleSleep.let_go(r, " (telescoped)")
		r.sleeping = false
		r.linear_velocity = _v_tick.get(k, r.linear_velocity)
		r.angular_velocity = _w_tick.get(k, r.angular_velocity)
	ra.add_collision_exception_with(rbb)
	rbb.add_collision_exception_with(ra)
	(telescoped.get_or_add(a, []) as Array).append(b)
	(telescoped.get_or_add(b, []) as Array).append(a)
	# As far as a frame goes: `telescope_max` of the shorter of its length and what it's driven into
	# measured along the blow (a car lying across, an engine on its side: their depth, not their length).
	var la: float = float(train.sim.cars[bodies[a].car].length)
	var most := tuning.telescope_max * minf(la, _extent(rbb, n))
	# (n and the point where they meet kept in a's frame: the crush acts there, against the end's own
	# going, so a car pivoting onto the other as it falls is read at its end, not its middle.)
	_scoping.append({"a": a, "b": b, "n": ra.global_basis.inverse() * n, "p": ra.global_transform.affine_inverse() * at,
		"went": 0.0, "t": time, "v": v, "most": most, "deep": false})


## Gone `TELESCOPE_IN` into each other, it's a telescoping: logged, and a coupler between them goes (its
## drawbar driven back out of its pocket). Short of that it was a knock: `_crush` parts them again.
func _telescoping(sc: Dictionary) -> void:
	sc.deep = true
	var a := int(sc.a)
	var b := int(sc.b)
	events.append({"t": float(sc.t), "what": "telescoping", "car": int(bodies[a].car), "part": String(bodies[a].part),
		"into": int(bodies[b].car), "into_part": String(bodies[b].part), "v": snappedf(float(sc.v), 0.1)})
	for k in range(couplers.size() - 1, -1, -1):
		var c: Dictionary = couplers[k]
		if (int(c.a) == a and int(c.b) == b) or (int(c.a) == b and int(c.b) == a):
			if is_instance_valid(c.joint):
				(c.joint as Node).queue_free()
			couplers.remove_at(k)
			events.append({"t": time, "what": "coupler torn", "why": "telescoped", "between": [bodies[c.a].car, bodies[c.b].car]})


## A knock, not a telescoping: their contact on again (they're under `TELESCOPE_IN` into each other: the
## solver parts them gently).
## Jammed pairs going their own ways: [a, b, since]. Their contact comes back once their boxes are
## apart, or after 3 s whatever.
var _jams: Array[Array] = []


func _unjam() -> void:
	for k in range(_jams.size() - 1, -1, -1):
		var j: Array = _jams[k]
		var ra := body(j[0])
		var rbb := body(j[1])
		if ra == null or rbb == null:
			_jams.remove_at(k)
			continue
		var apart := not _box(ra).intersects(_box(rbb))
		if apart or time - float(j[2]) > 3.0:
			_part(int(j[0]), int(j[1]))
			_jams.remove_at(k)


static func _box(rb: RigidBody3D) -> AABB:
	var out := AABB()
	var first := true
	for c in rb.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape:
			var b := (c as CollisionShape3D).global_transform * (c as CollisionShape3D).shape.get_debug_mesh().get_aabb()
			out = b if first else out.merge(b)
			first = false
	return out


func _part(a: int, b: int) -> void:
	for pair in [[a, b], [b, a]]:
		var r := body(pair[0])
		var o := body(pair[1])
		if r and o:
			r.remove_collision_exception_with(o)
		var l: Array = telescoped.get(pair[0], [])
		l.erase(pair[1])
		if l.is_empty():
			telescoped.erase(pair[0])


## The pairs telescoping: the crush against their going into each other, till they've stopped or gone
## as far as a frame goes; then locked.
func _crush(delta: float) -> void:
	for k in range(_scoping.size() - 1, -1, -1):
		var sc: Dictionary = _scoping[k]
		var ra := body(sc.a)
		var rbb := body(sc.b)
		if ra == null or rbb == null:
			_scoping.remove_at(k)
			continue
		var n: Vector3 = ra.global_basis * (sc.n as Vector3)
		var p: Vector3 = ra.global_transform * (sc.p as Vector3)
		var vr := (_point_v(ra, p) - _point_v(rbb, p)).dot(n)
		if not sc.deep and float(sc.went) >= TELESCOPE_IN:
			_telescoping(sc)
		if vr < 0.3 or float(sc.went) >= float(sc.most) or time - float(sc.t) > TELESCOPE_S:
			_scoping.remove_at(k)
			if not sc.deep:
				_part(int(sc.a), int(sc.b))
				continue
			if float(sc.went) < TELESCOPE_LOCK:
				# Jammed end to end, not locked: logged, the coupler gone (at TELESCOPE_IN); they go their
				# own ways, passing through each other till they're clear (`_unjam`: their contact back on
				# while 0.3 m into each other threw them apart).
				_jams.append([int(sc.a), int(sc.b), time])
				events.append({"t": time, "what": "jammed", "car": int(bodies[sc.a].car), "into": int(bodies[sc.b].car),
					"m": snappedf(float(sc.went), 0.01), "v": sc.v})
				continue
			_lock(int(sc.a), int(sc.b))
			events.append({"t": time, "what": "telescoped", "car": int(bodies[sc.a].car), "into": int(bodies[sc.b].car),
				"m": snappedf(float(sc.went), 0.01), "s": snappedf(time - float(sc.t), 0.01), "v": sc.v})
			continue
		var ma := _mass_at(ra, p - ra.global_transform * ra.center_of_mass, n)
		var mb := INF if rbb.freeze else _mass_at(rbb, p - rbb.global_transform * rbb.center_of_mass, n)
		var mu := 1.0 / (1.0 / ma + 1.0 / mb)
		var f := minf(tuning.telescope_crush_kn * 1000.0, mu * vr / delta)
		ra.apply_force(-n * f, p - ra.global_position)
		if not rbb.freeze:
			rbb.sleeping = false
			rbb.apply_force(n * f, p - rbb.global_position)
		sc.went = float(sc.went) + vr * delta


## A body's velocity at `p` (world).
static func _point_v(rb: RigidBody3D, p: Vector3) -> Vector3:
	return rb.linear_velocity + rb.angular_velocity.cross(p - rb.global_transform * rb.center_of_mass)


## How deep body `rb` is along `n` (world), m: its shapes' points' spread.
static func _extent(rb: RigidBody3D, n: Vector3) -> float:
	var lo := INF
	var hi := -INF
	for p in _low_points_of(rb):
		lo = minf(lo, p.dot(n))
		hi = maxf(hi, p.dot(n))
	return hi - lo if hi > lo else 1.0


## Two cars telescoped, locked as they lie (one crushed heap; their own contact off between them).
func _lock(a: int, b: int) -> void:
	var ra := body(a)
	var rbb := body(b)
	if ra == null or rbb == null:
		return
	var j := Generic6DOFJoint3D.new()  # (every axis held at nought: a weld)
	j.name = "Heap%d_%d" % [a, b]
	_host().add_child(j)
	j.global_transform = Transform3D(ra.global_basis, (ra.global_position + rbb.global_position) * 0.5)
	j.node_a = j.get_path_to(ra)
	j.node_b = j.get_path_to(rbb)
	_heaps.append({"joint": j, "a": a, "b": b})


## A car stopped hard breaks into its front half, back half and (a shell's) roof: each a body of
## its own with the shapes and the boards in it, the car's speed and spin, its share of the mass.
func _break_car(i: int, dv: float, why := "stopped hard", at_u := NAN) -> void:
	var rb := body(i)
	if rb == null or telescoped.has(i):
		return  # (a telescoped car is one crushed heap with the other: what breaks it is a later step's)
	var ci: int = bodies[i].car
	var car: Dictionary = train.sim.cars[ci]
	var mid: float = (car.trucks.x + car.trucks.y) * 0.5
	var l: float = car.length
	var shell: bool = car.kind in [&"coach", &"express", &"box"]
	var roof_y := TrainCars.DECK + (2.0 if car.kind == &"box" else 2.25)
	# Across where it broke (its sills' break, WreckBreaks), or at its middle (a jackknife's).
	var cut := l * 0.5 if is_nan(at_u) else at_u
	var parts := [["front", -INF, cut, -INF, roof_y], ["back", cut, INF, -INF, roof_y]]
	if shell:
		parts.append(["roof", -INF, INF, roof_y, INF])
	var mat := rb.physics_material_override
	var made: Array[RigidBody3D] = []
	for p: Array in parts:
		var share := (cut if p[0] == "front" else l - cut) / l
		var nb := _body(_host(), rb.global_transform, rb.mass * (0.12 if p[0] == "roof" else (0.88 if shell else 1.0) * share), mat,
			"%s%s" % [rb.name, String(p[0]).capitalize()])
		nb.set_meta(&"train_car", ci)
		nb.set_meta(&"surface", rb.get_meta(&"surface", &"wood"))
		nb.set_meta(&"wreck_part", p[0])
		nb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		nb.center_of_mass = Vector3(0.0, roof_y if p[0] == "roof" else 0.9, (((maxf(float(p[1]), 0.0) + minf(float(p[2]), l)) * 0.5) - mid))
		nb.linear_velocity = rb.linear_velocity
		nb.angular_velocity = rb.angular_velocity
		var model: Node3D = TrainModels.car_section(car, tuning, float(p[1]), float(p[2]), float(p[3]), float(p[4]))
		nb.add_child(model)
		made.append(nb)
	# The shapes and whatever rides it go where their middle is.
	for c in rb.get_children():
		var local: Vector3 = (c as Node3D).position if c is Node3D else Vector3.ZERO
		if c is HumanBody:
			local = rb.global_transform.affine_inverse() * (c as HumanBody).global_position
		var u := local.z + mid
		var k := 0 if u < cut else 1
		if shell and local.y >= roof_y - 0.05 and c is CollisionShape3D:
			k = 2
		if c is CollisionShape3D or c is Ladder or c is HumanBody:
			c.reparent(made[k], true)
		elif c is Node3D and String(c.name).contains("Truck"):
			c.reparent(made[k], true)
	# The car's own drawn body goes (its sections are drawn now).
	for c in rb.get_children():
		c.queue_free()
	var base := bodies.size()
	for k in made.size():
		made[k].set_meta(&"wreck_i", bodies.size())
		bodies.append({"body": made[k], "car": ci, "kind": car.kind, "part": parts[k][0], "cut": cut})
	# Couplers to it go to the section at that end (its draft gear stays with its end sill, #1395):
	# the train behind still pulls and pushes on what's ahead through it. Before, they went with the
	# car, and the train came loose at the first car that broke.
	var keep: Array[Dictionary] = []
	for c: Dictionary in couplers:
		if int(c.a) != i and int(c.b) != i:
			keep.append(c)
			continue
		if is_instance_valid(c.joint):
			(c.joint as Node).queue_free()
		var mine: Vector3 = c.at_a if int(c.a) == i else c.at_b
		var at: Vector3 = rb.global_transform * mine
		var sec := base + (0 if mine.z + mid < cut else 1)
		keep.append({"rejoin": true, "a": sec if int(c.a) == i else int(c.a), "b": sec if int(c.b) == i else int(c.b), "at": at})
	couplers.clear()
	for c: Dictionary in keep:
		if c.get("rejoin", false):
			_join(int(c.a), int(c.b), c.at as Vector3)
		else:
			couplers.append(c)
	for r: Dictionary in riders:
		if int(r.body) == i and is_instance_valid(r.man):
			var at := (r.man as Node3D).get_parent()
			for k in made.size():
				if at == made[k]:
					r.body = base + k
	bodies[i].part = "broken"
	rb.remove_from_group(&"rubble")
	rb.queue_free()
	events.append({"t": time, "what": "car broken", "car": ci, "dv": dv, "why": why})


## Every wreck body as the route's places: {car, part, key (its section and distance), local (its
## transform in the line's frame there: [origin, basis rows])}.
func to_dict() -> Dictionary:
	var out := []
	var line := train.track
	var at := {}
	for i in bodies.size():
		var b: Dictionary = bodies[i]
		var rb := body(i)
		if rb == null or b.part == "broken":
			continue
		at[i] = out.size()
		var in_line := line.global_transform.affine_inverse() * rb.global_transform
		var s := _nearest_s(in_line.origin)
		var local := line.transform_at(s).affine_inverse() * in_line
		var e := {"car": int(b.car), "part": String(b.part), "key": line.key_of(s), "local": _xf(local)}
		for k: String in ["cut", "lost", "with", "side"]:  # (where a car split; what was torn off it, #1399)
			if b.has(k):
				e[k] = b[k]
		out.append(e)
	# The telescoped heaps, by their places in `bodies` here (#1395): laid again into each other.
	var heaps := []
	for h: Dictionary in _heaps:
		if at.has(h.a) and at.has(h.b):
			heaps.append([at[h.a], at[h.b]])
	return {"bodies": out, "derail": train.derail.duplicate(), "heaps": heaps}


func _nearest_s(p: Vector3) -> float:
	var line := train.track
	return line.curve.get_closest_offset(p)


static func _xf(t: Transform3D) -> Array:
	return [t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.y, t.basis.x.z,
		t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z]


static func _from_xf(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8]), Vector3(a[9], a[10], a[11])), Vector3(a[0], a[1], a[2]))


## Lay a saved wreck on `t`'s line (built from the same route, or a re-laid one with the same
## sections): every body where the save had it in the line's frame at its section and distance,
## asleep (frozen as rubble that's lain still). The train's solids are its bodies from then on.
static func restore(t: Train, d: Dictionary) -> TrainWreck:
	var w := TrainWreck.new(t)
	var line := t.track
	var view := t.view
	var host := w._host()
	var mat := w._physics_mat()
	var whole := {}
	var at_out := {}
	var saved: Array = d.get("bodies", [])
	for bi in saved.size():
		var b: Dictionary = saved[bi]
		var s := line.s_of(b.key)
		if is_nan(s):
			continue
		var at := line.global_transform * line.transform_at(s) * _from_xf(b.local)
		var ci := int(b.car)
		var car: Dictionary = t.sim.cars[ci]
		var rb := w._body(host, at, float(car.mass), mat, "%sWreck%s" % [String(car.name).capitalize(), String(b.part).capitalize()])
		rb.set_meta(&"train_car", ci)
		rb.set_meta(&"wreck_part", b.part)
		w._centre_low(rb, car)
		if b.part == "whole":
			var solid := view.solids[ci]
			for c in solid.get_children():
				if c is CollisionShape3D or c is Ladder:
					c.reparent(rb, false)
			var frame := view.car_transform(ci)
			for k in 2:
				var truck := view.trucks[ci * 2 + k]
				var local := frame.affine_inverse() * truck.transform
				truck.reparent(rb, false)
				truck.transform = local
			view.bodies[ci].reparent(rb, false)
			view.bodies[ci].transform = Transform3D.IDENTITY
			whole[ci] = true
			WreckBreaks.restore_lost(rb, b, t)
		elif not String(b.part) in ["front", "back", "roof"]:
			WreckBreaks.restore_piece(rb, b, t)  # (a part torn off, #1399)
		else:
			# A section: its shapes again from the car's list, its boards.
			var mid: float = (car.trucks.x + car.trucks.y) * 0.5
			var l: float = car.length
			var roof_y := TrainCars.DECK + (2.0 if car.kind == &"box" else 2.25)
			var cut: float = b.get("cut", l * 0.5)
			var r: Vector4 = {"front": Vector4(-INF, cut, -INF, roof_y), "back": Vector4(cut, INF, -INF, roof_y),
				"roof": Vector4(-INF, INF, roof_y, INF)}[b.part]
			rb.add_child(TrainModels.car_section(car, t.tuning, r.x, r.y, r.z, r.w))
			for sh: Dictionary in TrainCars.shapes(car, t.tuning):
				if not sh.get("solid", false) or sh.has("ladder") or sh.has("hull"):
					continue
				var u: float = float((sh.at as Vector3).z) + mid
				var y: float = float((sh.at as Vector3).y)
				if u >= r.x and u < r.y and y >= r.z and y < r.w:
					view._solid_shape_into(rb, sh)
		rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		rb.freeze = true
		rb.set_meta(&"wreck_i", w.bodies.size())
		w.bodies.append({"body": rb, "car": ci, "kind": car.kind, "part": b.part})
		for k: String in ["cut", "lost", "with", "side"]:
			if b.has(k):
				w.bodies[-1][k] = b[k]
		at_out[bi] = w.bodies.size() - 1
	# Telescoped heaps lie in each other again (their contact off, locked).
	for h: Array in d.get("heaps", []):
		if at_out.has(int(h[0])) and at_out.has(int(h[1])):
			var a: int = at_out[int(h[0])]
			var bb: int = at_out[int(h[1])]
			w.body(a).add_collision_exception_with(w.body(bb))
			w.body(bb).add_collision_exception_with(w.body(a))
			(w.telescoped.get_or_add(a, []) as Array).append(bb)
			(w.telescoped.get_or_add(bb, []) as Array).append(a)
			w._lock(a, bb)
	# Cars not in the wreck (sections only, or not saved): gone from the line.
	for i in view.solids.size():
		view.solids[i].queue_free()
		if not whole.has(i):
			view.bodies[i].queue_free()
	for i in view.trucks.size():
		if not whole.has(i / 2):
			view.trucks[i].queue_free()
	view.solids.clear()
	t.derail = d.get("derail", {"numeric": false})
	t.wreck = w
	t.sim.set_speed(0.0)
	return w
