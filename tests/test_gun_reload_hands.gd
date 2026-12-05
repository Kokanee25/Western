extends TestCase
## The Colt's reload in your hands (#1455, from Sean's reference reloads): the gate open, the gun is
## in the left hand and the right is off the grip at the gate; it goes forward to the ejector rod for
## each empty and its pinch carries each round in; shut, the right hand is back on the grip where it
## was and the left is gone. The mechanism (RevolverState) and its times aren't this test's: the hands
## only follow it. Run with the painted arms' holds and the MetaHuman's (CI has no private hands).

var cam: Camera3D
var vm: RevolverViewmodel


func after_each() -> void:
	HeldHand.metahuman_holds = false
	HeldHand.use_private = not OS.get_cmdline_user_args().has("--painted-arms")
	HeldHand.reset()
	if cam:
		cam.queue_free()
		cam = null
	await physics_frames(2)


func _gun(metahuman: bool) -> void:
	HeldHand.use_private = false
	HeldHand.metahuman_holds = metahuman
	HeldHand.reset()
	cam = Camera3D.new()
	add_child(cam)
	# The spent cases' world (the viewmodel finds it by its group).
	var b := Ballistics.new()
	b.add_to_group(&"ballistics")
	cam.add_child(b)
	vm = RevolverViewmodel.new()
	vm.needs_captured_mouse = false
	vm.steady_hands = true
	cam.add_child(vm)
	vm.set_process(false)
	vm.set_physics_process(false)
	vm.selected = false
	for i in vm.state.chambers.size():
		vm.state.chambers[i] = RevolverState.Chamber.SPENT
	_step(0.5)


func _step(seconds: float) -> void:
	for i in int(round(seconds * 60.0)):
		vm._process(1.0 / 60.0)


## The right hand's pinch (between its thumb's and index's tips), in the gun model's space.
func _pinch_at() -> Vector3:
	var p: Array = RevolverViewmodel._pinch(vm.hand.held)
	return vm.model.global_transform.affine_inverse() * (vm.hand.held.global_transform * (p[0] as Vector3))


func _reload_hands(metahuman: bool) -> void:
	await _gun(metahuman)
	var who := "MetaHuman holds" if metahuman else "painted holds"
	var grip_at: Transform3D = vm.hand.held.transform
	check(not vm.left_hand.visible, "%s: no left hand before the reload" % who)
	vm.reload_press()   # the gate
	_step(0.7)
	check(vm.state.gate_open and vm.left_hand.visible, "%s: the gate open, the left hand has the gun" % who)
	check(vm._left_pivot.position.length() < 0.001, "%s: the left hand is on the grip, not on its way" % who)
	var gate: Vector3 = vm.model.gate_point.position
	check(vm.hand.held.transform.origin.distance_to(grip_at.origin) > 0.03, "%s: the right hand is off the grip" % who)
	# Between touches it waits drawn back from the gate, clear of the gun.
	var away := _pinch_at().distance_to(gate)
	# 10 to 15 cm right of it (Sean's viewing notes, #1566).
	check(away > 0.05 and away < 0.17, "%s: its pinch waits by the gate, drawn back (%.3f m)" % [who, away])
	check(vm._round.visible, "%s: a round in its fingers" % who)
	vm.reload_press()   # eject
	_step(vm.tuning.eject_time * 0.45)
	var rod: Node3D = vm.model.parts.get("Ejector")
	var head: Vector3 = vm.model.global_transform.affine_inverse() * (rod.global_transform * RevolverViewmodel.ROD_HEAD)
	var tip: Vector3 = vm.model.global_transform.affine_inverse() * (vm.hand.held.global_transform * (RevolverViewmodel._pinch(vm.hand.held)[2] as Vector3))
	check(tip.distance_to(head) < 0.02, "%s: ejecting, the index's pad is on the rod's head (%.3f m)" % [who, tip.distance_to(head)])
	check(vm._ejector > 0.5, "%s: and the rod is pushed back (%.2f)" % [who, vm._ejector])
	check(not vm._round.visible, "%s: no round in the fingers while the rod's worked" % who)
	_step(vm.tuning.eject_time * 0.6)
	check(vm._ejector < 0.01, "%s: the rod's home again" % who)
	vm.reload_press()   # insert
	_step(0.03)
	check(vm._round.visible, "%s: the round is in the fingers as it goes in" % who)
	_step(vm.tuning.insert_time * (RevolverViewmodel.PUSH_HOME - 0.04) - 0.03)
	check(_pinch_at().distance_to(gate) < 0.05, "%s: pushing, its pinch is at the gate (%.3f m)" % [who, _pinch_at().distance_to(gate)])
	check(vm._load_pivot.position.distance_to(gate) < 0.008, "%s: pushed, the round's base is at the gate" % who)
	_step(0.6)
	check_eq(vm.state.chambers.count(RevolverState.Chamber.LOADED), 1, "%s: one round in" % who)
	vm.cock_press()     # shut
	_step(1.0)
	check(not vm.state.gate_open and not vm.left_hand.visible, "%s: shut, the left hand's gone" % who)
	check(vm.hand.held.transform.is_equal_approx(grip_at), "%s: and the right hand's back on the grip where it was" % who)
	check(not vm._round.visible, "%s: nothing left in the fingers" % who)


func test_reload_hands_painted() -> void:
	await _reload_hands(false)


func test_reload_hands_metahuman_holds() -> void:
	await _reload_hands(true)


## Two paces (Sean, 2026-12-04): calm, a chamber's work takes `calm_pace` times as long; hurried
## (and with no player, as here) the tuned times.
func test_reload_two_paces() -> void:
	await _gun(false)
	check_eq(vm.state.pace, 1.0, "no player: the hurried pace")
	vm.reload_press()   # the gate
	vm.hurry_forced = 0
	_step(0.7)
	check_eq(vm.state.pace, vm.tuning.calm_pace, "held calm: the calm pace")
	vm.reload_press()   # eject
	check(absf(vm.state.busy - vm.tuning.eject_time * vm.tuning.calm_pace) < 0.02, "calm, the rod takes %.2f s (%.2f)" % [vm.tuning.eject_time * vm.tuning.calm_pace, vm.state.busy])
	_step(vm.tuning.eject_time * vm.tuning.calm_pace + 0.05)
	vm.hurry_forced = 1
	_step(0.4)
	vm.reload_press()   # insert
	check(absf(vm.state.busy - vm.tuning.insert_time) < 0.02, "hurried, the round takes the tuned %.2f s (%.2f)" % [vm.tuning.insert_time, vm.state.busy])


## The loading hands close onto the Colt's steel (#1466): its baked contact grid still matches the gun
## (else run tools/bake_contact.gd), and the left hand's fingers rest on it, not in the air.
func test_contact_grid_baked_and_touched() -> void:
	var m := ColtModel.new()
	m.held = true
	add_child(m)
	await physics_frames(1)
	var fresh := ContactGrid.build(m, ["HeldRound", "LoadPivot"])
	var baked := ContactGrid.load_baked(ContactGrid.baked_path("colt_saa"))
	check(baked != null, "the Colt's contact grid is baked")
	if baked:
		check(fresh.packed() == baked.packed(), "the bake matches the gun (%d cells, baked %d): run tools/bake_contact.gd" % [fresh.size(), baked.size()])
	m.queue_free()
	await _gun(false)
	var to_gun: Transform3D = vm.model.global_transform.affine_inverse()
	var steel := ContactGrid.of(vm.model, "colt_saa")
	for f: String in ["index", "middle", "ring", "little"]:
		check(steel.touches(vm.left_hand.finger_skin(f, to_gun, 1)), "the left %s finger rests on the steel" % f)


## Sean's spec (#1566): through the hand-off both hands are on the gun together for about
## `HANDOFF_OVERLAP`: the left has it before the right lets go, and shut, the right is back on the
## grip before the left lets go. Sampled each frame: the left's place and the right's share off.
func test_handoff_overlap() -> void:
	await _gun(false)
	var grip_at: Transform3D = vm.hand.held.transform
	vm.reload_press()   # the gate
	var both := 0.0
	var left_on_first := true
	for i in 42:
		_step(1.0 / 60.0)
		var left_on := vm._l_closed >= 0.99
		var right_on := vm.hand._load <= 0.0
		if right_on and left_on:
			both += 1.0 / 60.0
		if not right_on and not left_on:
			left_on_first = false
	check(left_on_first, "opening, the right never leaves before the left has the gun")
	check(both > 0.04 and both < 0.14, "opening, both hands on the gun together %.2f s (about %.2f)" % [both, RevolverViewmodel.HANDOFF_OVERLAP])
	_step(0.5)
	vm.cock_press()     # shut
	both = 0.0
	var right_first := true
	for i in 42:
		_step(1.0 / 60.0)
		var left_on := vm._l_closed >= 0.99 and vm.left_hand.visible
		var right_on := vm.hand._load <= 0.0
		if right_on and left_on:
			both += 1.0 / 60.0
		if not right_on and not left_on:
			right_first = false
	check(right_first, "shut, the left never lets go before the right is back on the grip")
	check(both > 0.04 and both < 0.14, "shut, both hands on the gun together %.2f s" % both)
	_step(0.6)
	check(vm.hand.held.transform.is_equal_approx(grip_at), "and the right hand's back where it was")


## The gun's attitude through the reload (#1566): the muzzle tipped up while the rod works, down a
## little while a round goes in; and the gun stays turned to the gate after shutting till the hands
## have changed over.
func test_reload_attitude() -> void:
	await _gun(false)
	vm.reload_press()   # the gate
	_step(0.7)
	vm.reload_press()   # eject
	_step(vm.tuning.eject_time * 0.5)
	var up: float = vm._tip
	check(up > RevolverViewmodel.LOAD_TIP.x * 0.8, "ejecting, the muzzle's tipped up (%.1f degrees)" % up)
	_step(vm.tuning.eject_time * 0.6)
	vm.reload_press()   # insert
	_step(vm.tuning.insert_time * 0.7)
	var down: float = vm._tip
	check(down < 0.0 and up - down > 10.0, "loading, it's down a little (%.1f degrees, from %.1f)" % [down, up])
	_step(0.6)
	var loading_rot: Vector3 = vm._pose_rot
	vm.cock_press()     # shut
	_step(0.1)
	check(vm._pose_rot.distance_to(loading_rot) < 3.0, "just shut, the gun's still turned to the gate while the hands change over")
	_step(1.2)
	check(absf(vm._tip) < 0.5, "shut, the tip's gone (%.2f)" % vm._tip)
	check(vm._pose_rot.distance_to(vm._poses[RevolverViewmodel.Pose.HIP][1]) < 1.0, "and the gun's back at the hip")


## The cock's wrist (#1566): it dips as the thumb takes the spur, more with a little roll at full
## cock, and settles back to rest on its spring (overshooting a little) once the thumb's off.
func test_cock_dip_returns() -> void:
	await _gun(false)
	for i in vm.state.chambers.size():
		vm.state.chambers[i] = RevolverState.Chamber.LOADED
	check(vm._cock_tilt.length() < 0.01, "at rest, no dip")
	vm.cock_press()
	var most := Vector2.ZERO
	var t := 0.0
	var cock := vm.tuning.cock_time
	var on_spur := 0.0
	while t < cock + RevolverViewmodel.COCK_HOLD:
		_step(1.0 / 60.0)
		t += 1.0 / 60.0
		if t <= 0.5 * cock:
			on_spur = vm._cock_tilt.x
		most = Vector2(maxf(most.x, vm._cock_tilt.x), maxf(most.y, vm._cock_tilt.y))
	var dial: Vector3 = RevolverViewmodel.COCK_TILT
	check(on_spur > dial.x * 0.4, "the thumb on the spur, the wrist's dipping by the hammer's half way (%.2f degrees)" % on_spur)
	check(most.x > dial.y * 0.8 and most.y > dial.z * 0.6, "at full cock it's dipped %.2f and rolled %.2f degrees (%.1f, %.1f)" % [most.x, most.y, dial.y, dial.z])
	var under := 0.0
	for i in 60:
		_step(1.0 / 60.0)
		under = minf(under, vm._cock_tilt.x)
	check(under < 0.0, "let go, it springs past rest (%.2f)" % under)
	_step(1.0)
	check(vm._cock_tilt.length() < 0.05, "and settles back to rest (%.3f)" % vm._cock_tilt.length())


## Sean's four reload hand notes (#1572), with both sets of holds.
## 1. The pinch: both pads (not the tips) on the case as the round goes in, a case's half width from its
## line, the round held by its rim; the spare fingers curled into the palm, not splayed.
func test_pinch_pads_on_the_case() -> void:
	for metahuman: bool in [false, true]:
		await _gun(metahuman)
		var who := "MetaHuman holds" if metahuman else "painted holds"
		vm.reload_press()   # the gate
		_step(0.7)
		vm.reload_press()   # eject
		_step(vm.tuning.eject_time + 0.1)
		vm.reload_press()   # insert
		_step(vm.tuning.insert_time * RevolverViewmodel.PUSH_FROM + 0.02)
		check(vm._round.visible, "%s: a round in the fingers" % who)
		var rt: Transform3D = vm._round.global_transform
		var inv := rt.affine_inverse()
		var h: HeldHand = vm.hand.held
		for f: String in ["index", "thumb"]:
			var p: Vector3 = inv * h.pad_in(f, Transform3D.IDENTITY)
			var off := Vector2(p.x, p.y).length() - RevolverViewmodel.CASE_W * 0.5
			check(absf(off) < 0.004, "%s: the %s's pad on the case (%.1f mm off its skin)" % [who, f, off * 1000.0])
			check(p.z < 0.0 and p.z > -0.015, "%s: by the rim (%.1f mm along it)" % [who, -p.z * 1000.0])
		for f: String in ["middle", "ring", "little"]:
			check(float(vm._r_load_grip[f]) >= RevolverViewmodel.R_SPARE_BEND.x, "%s: the %s curled round the spares (%.0f)" % [who, f, vm._r_load_grip[f]])
		after_each()
		await physics_frames(2)


## 2. The rod: the pushing index bent at its middle joint (about 30 degrees, a push, not a point), its
## pad on the rod's head.
func test_rod_finger_bent() -> void:
	await _gun(true)
	vm.reload_press()
	_step(0.7)
	vm.reload_press()   # eject
	_step(vm.tuning.eject_time * 0.45)
	var b: Array = vm.hand.held.fingers["index"]
	var bend := absf(rad_to_deg((b[1] as Node3D).rotation.z)) + float(vm.hand.held._rest_curl.get(b[1], 0.0))
	check(bend > 20.0 and bend < 45.0, "the index's middle joint bent %.0f degrees (about %.0f)" % [bend, RevolverViewmodel.ROD_INDEX])
	var rod: Node3D = vm.model.parts.get("Ejector")
	var to_gun: Transform3D = vm.model.global_transform.affine_inverse()
	var head: Vector3 = to_gun * (rod.global_transform * RevolverViewmodel.ROD_HEAD)
	var pad := vm.hand.held.pad_in("index", to_gun)
	check(pad.distance_to(head) < 0.02, "and its pad on the rod's head (%.3f m)" % pad.distance_to(head))


## 3. The left hand's wrap: the middle and ring round the front of the frame, bent well past straight
## (L_WRAP_MIN), the index along the guard; all touching the steel, none on the trigger.
func test_left_wrap() -> void:
	for metahuman: bool in [false, true]:
		await _gun(metahuman)
		var who := "MetaHuman holds" if metahuman else "painted holds"
		vm.reload_press()
		_step(0.7)
		var steel := ContactGrid.of(vm.model, "colt_saa")
		var to_gun: Transform3D = vm.model.global_transform.affine_inverse()
		for f: String in ["index", "middle", "ring"]:
			var bend := float(vm._l_grip[f][0]) + float(vm._l_grip[f][1])
			if f != "index":
				check(bend > 30.0, "%s: the left %s wrapped (%.0f degrees)" % [who, f, bend])
			check(steel.touches(vm.left_hand.finger_skin(f, to_gun, 1)), "%s: the left %s touching the steel" % [who, f])
		# The trigger blade's box (its mesh, the gun's space), a little grown: no left finger in it.
		var trigger: Node3D = vm.model.parts.get("Trigger")
		check(trigger != null, "the Colt has its trigger")
		if trigger:
			var box := AABB()
			var first := true
			for mi: MeshInstance3D in trigger.find_children("*", "MeshInstance3D", true, false) + ([trigger] if trigger is MeshInstance3D else []):
				var ab := mi.get_aabb()
				for i in 8:
					var p := to_gun * (mi.global_transform * ab.get_endpoint(i))
					box = AABB(p, Vector3.ZERO) if first else box.expand(p)
					first = false
			box = box.grow(0.002)
			var inside := 0
			for f: String in ["index", "middle", "ring", "little"]:
				for p in vm.left_hand.finger_skin(f, to_gun, 1):
					if box.has_point(p):
						inside += 1
			check(not first and inside == 0, "%s: no left finger on the trigger (%d points)" % [who, inside])
		after_each()
		await physics_frames(2)


## 4. The regrip: shutting, the right hand's fingers are closed on the grip before the left lets go
## (they lead the hand: by FINGERS_LEAD of its way back); opening, in the pinch by then too.
func test_right_fingers_lead() -> void:
	await _gun(false)
	vm.reload_press()
	var late := 0
	for i in 42:
		_step(1.0 / 60.0)
		if vm.hand._load >= HandModel.FINGERS_LEAD and vm.hand._fingers < 1.0:
			late += 1
	check(late == 0, "opening, the fingers in the pinch by %.0f%% of the way out (%d frames late)" % [HandModel.FINGERS_LEAD * 100.0, late])
	_step(0.5)
	vm.cock_press()     # shut
	late = 0
	var seated_when_left_opens := -1.0
	for i in 60:
		_step(1.0 / 60.0)
		if vm.hand._load > 0.0 and 1.0 - vm.hand._load >= HandModel.FINGERS_LEAD and vm.hand._fingers > 0.0:
			late += 1
		if seated_when_left_opens < 0.0 and vm._l_closed < 0.99 and vm.left_hand.visible:
			seated_when_left_opens = vm.hand._fingers
	check(late == 0, "shut, the fingers on the grip by %.0f%% of the way back (%d frames late)" % [HandModel.FINGERS_LEAD * 100.0, late])
	check(seated_when_left_opens == 0.0, "and seated before the left lets go (%.2f)" % seated_when_left_opens)
