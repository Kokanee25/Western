extends TestCase
## The player's shove and kick (PlayerShove, issue #479) and a man taking a push (HumanBody.
## take_push): a shove staggers him and he catches it; a kick puts him down; a wounded man goes
## down to a shove; a rail or a step behind him takes his feet; V shoves, F kicks, E is
## neither (#1868); a kick at a wall hurts your foot; a kick is a deed.

var world: Node3D
var player: Player


func before_each() -> void:
	world = Node3D.new()
	world.name = "Arena"
	get_tree().root.add_child(world)
	_box(Vector3(40, 1, 40), Vector3(0, -0.5, 0))


func after_each() -> void:
	for a: StringName in [&"shove", &"kick", &"interact"]:
		Input.action_release(a)
	world.queue_free()
	await physics_frames(2)


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	b.add_child(shape)
	b.position = at
	world.add_child(b)
	return b


## A man standing at `at`, facing -Z (his back to a player at the origin).
func _man(at := Vector3(0, 0, -1.0)) -> HumanBody:
	var man := HumanBody.new()
	man.position = at
	world.add_child(man)
	return man


func _chest(man: HumanBody) -> Vector3:
	return (man.parts[&"chest"] as Node3D).global_position


func test_a_shove_staggers_him_and_he_catches_it() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(10)
	var start := man.global_position
	var r := man.take_push(_chest(man) + Vector3(0, 0, -0.12), Vector3(0, 0, 1), 55.0)
	check_eq(r, &"stagger", "55 N*s at his chest (0.69 m/s) staggers him")
	await physics_frames(90)
	check(not man.limp, "and he stays on his feet")
	var moved := man.global_position.z - start.z
	check(moved > 0.1 and moved < 0.6, "pushed back %.2f m along it" % moved)
	check(man.stumbling == 0.0, "the stagger's over")


func test_a_kick_puts_him_down_and_he_gets_up() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(10)
	var r := man.take_push(_chest(man) + Vector3(0, -0.3, -0.12), Vector3(0, 0, 1), 145.0, 130.0)
	check_eq(r, &"down", "145 N*s (1.8 m/s) is past any step")
	check(man.limp and man.rise_ok, "down, unhurt past knowing it")
	await physics_frames(60)
	var pelvis := (man.parts[&"pelvis"] as Node3D).global_position
	check(pelvis.z > 0.2, "he went over along the kick (hips %.2f m)" % pelvis.z)


func test_a_wounded_man_goes_down_to_a_shove() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(10)
	var whole := man.catch_speed()
	for id: StringName in man.physiology._muscles("leg", "r"):
		man.physiology.muscle_damage[id] = 0.9
	check(man.catch_speed() < whole * 0.6, "a torn thigh: he catches %.2f m/s, not %.2f" % [man.catch_speed(), whole])
	var r := man.take_push(_chest(man), Vector3(0, 0, 1), 55.0)
	check_eq(r, &"down", "the shove that staggers a whole man puts him over")


func test_a_rail_at_his_hips_stops_a_shove_not_a_kick() -> void:
	var man := _man(Vector3.ZERO)
	_box(Vector3(3, 0.06, 0.08), Vector3(0, 0.95, 0.45))  # a fixed rail at his hip, half a metre behind
	await physics_frames(10)
	var r := man.take_push(_chest(man), Vector3(0, 0, 1), 55.0)
	check_eq(r, &"stagger", "the shove alone he'd catch")
	await physics_frames(60)
	check(not man.limp, "and the rail stops him on his feet")
	var man2 := _man(Vector3(4, 0, 0))
	_box(Vector3(3, 0.06, 0.08), Vector3(4, 0.95, 0.45))
	await physics_frames(10)
	man2.take_push(_chest(man2) + Vector3(0, -0.3, 0), Vector3(0, 0, 1), 145.0, 130.0)
	await physics_frames(90)
	# (Over it or not is the rail's: the game's break under him, the lab's gallery runs; this one's
	# fixed, and he slumps against it.)
	check(man2.limp, "a kick puts him down against it")


func test_a_seat_behind_his_knees_takes_him_down() -> void:
	var man := _man(Vector3.ZERO)
	_box(Vector3(1.2, 0.45, 0.4), Vector3(0, 0.225, 0.5))  # a fixed bench behind him
	await physics_frames(10)
	man.take_push(_chest(man), Vector3(0, 0, 1), 55.0)
	await physics_frames(40)
	check(man.limp, "backing into it, it takes his legs and he goes down over it")


func test_a_step_down_behind_him_takes_his_feet() -> void:
	# He stands at the edge of a porch 0.3 m up.
	_box(Vector3(4, 0.3, 2), Vector3(0, 0.15, -0.8))
	var man := _man(Vector3(0, 0.3, 0.08))
	await physics_frames(20)
	var r := man.take_push(_chest(man), Vector3(0, 0, 1), 55.0)
	check_eq(r, &"stagger", "a shove")
	await physics_frames(60)
	check(man.limp, "stepping back off the edge he can't catch it")


func _player() -> void:
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	await physics_frames(10)


func test_v_shoves_f_kicks_and_e_is_neither() -> void:
	await _player()
	var man := _man(Vector3(0, 0, -0.85))
	man.global_rotation.y = 0.0
	await physics_frames(10)
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	# E (interact), tapped and held: never a shove or a kick (#1868, Sean: "E is interact").
	for frames: int in [2, 40]:
		Input.action_press(&"interact")
		await physics_frames(frames)
		Input.action_release(&"interact")
		await physics_frames(30)
		check_eq(player.shove.move, &"", "E held %d ticks is no move" % frames)
	check(got.is_empty(), "E laid no hand on him: %s" % [got])
	# V: the shove.
	Input.action_press(&"shove")
	await physics_frames(2)
	Input.action_release(&"shove")
	await physics_frames(30)
	check(got.size() == 1 and got[0].move == &"shove", "V is a shove: %s" % [got])
	if got.size() == 1:
		check_eq(got[0].what, &"man", "it lands on him")
		check(float(got[0].momentum) > 40.0 and float(got[0].momentum) < 70.0, "two hands: %.0f N*s" % float(got[0].momentum))
	await physics_frames(90)
	man.global_position = Vector3(0, 0, -1.05)
	await physics_frames(5)
	# F: the kick, on the press.
	Input.action_press(&"kick")
	await physics_frames(2)
	Input.action_release(&"kick")
	await physics_frames(40)
	check(got.size() == 2 and got[-1].move == &"kick", "F is a kick: %s" % [got.back() if got.size() > 1 else null])
	if got.size() == 2:
		check(got[-1].result == &"down" and man.limp, "the kick puts him down (%s)" % got[-1].get("result"))


func test_a_miss_is_a_miss() -> void:
	await _player()
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	player.shove.wants = &"kick"
	await physics_frames(45)  # (#1954: the boot lands at 0.53 s)
	check(got.size() == 1 and got[0].what == &"miss", "nothing there: %s" % [got])


func test_a_kick_at_a_wall_hurts_your_foot() -> void:
	await _player()
	_box(Vector3(4, 3, 0.3), Vector3(0, 1.5, -0.9))
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	var pain := player.wounds.physiology.wound_pain
	player.shove.wants = &"kick"
	await physics_frames(45)  # (#1954: the boot lands at 0.53 s)
	check(got.size() == 1 and got[0].result == &"held", "the wall holds: %s" % [got])
	check(player.wounds.physiology.wound_pain > pain, "and your foot feels it")
	check(player.wounds.physiology.broken.is_empty(), "a little: nothing broken")


func test_a_hurt_leg_wont_kick() -> void:
	await _player()
	for id: StringName in player.wounds.physiology._muscles("leg", "r"):
		player.wounds.physiology.muscle_damage[id] = 1.0
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	player.shove.wants = &"kick"
	await physics_frames(45)  # (#1954: the boot lands at 0.53 s)
	var weak: bool = got.size() == 1 and (got[0].what == &"cant" or float(got[0].get("speed", 99.0)) < player.shove.tuning.kick_speed * 0.5)
	check(weak, "a torn thigh kicks weakly or not at all: %s" % [got])


func test_a_kick_is_a_deed() -> void:
	await _player()
	var man := _man(Vector3(0, 0, -1.05))
	await physics_frames(10)
	var deeds: Array = []
	var on := func(actor: Node, kind: StringName, target: Node, _at: Vector3) -> void:
		if actor == player:
			deeds.append([kind, target])
	Events.deed.connect(on)
	player.shove.wants = &"kick"
	await physics_frames(30)
	player.shove.wants = &"kick"
	await physics_frames(40)
	Events.deed.disconnect(on)
	# (standing that close is a deed too, `crowd`, while the knee comes up: #1882's wind-up)
	check(deeds.any(func(d: Array) -> bool: return d[0] == &"kick" and d[1] == man), "kicking him is a deed: %s" % [deeds])


func test_a_kick_on_a_stair_can_cost_your_footing() -> void:
	# A stair's walking ramp (Layers.WALK) under you.
	var ramp := _box(Vector3(2, 0.1, 2), Vector3(0, -0.05, 0))
	ramp.collision_layer = Layers.WALK
	await _player()
	var sure := player.shove.tuning.duplicate() as ShoveTuning
	sure.stair_slip = 1.0
	player.shove.tuning = sure
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	player.shove.wants = &"kick"
	await physics_frames(5)
	check(got.size() == 1 and got[0].what == &"slip", "on the stair the kick costs your footing: %s" % [got])
	check(player.shove.slipped(), "and you're down on the tread a moment")


## The kick's beat (#1882; Sean, 2026-12-11: "weight behind the kick"): the knee up and a lean back,
## the drive forward into it, held on contact (the hit-stop), then the recovery; the view goes back,
## forward 20-40 cm, and off something solid it jars you back a half step.
func test_a_kick_has_its_beat() -> void:
	await _player()
	_box(Vector3(4, 3, 0.3), Vector3(0, 1.5, -1.05))
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	player.shove.wants = &"kick"
	var back := 0.0
	var fwd := 0.0
	var held := 0
	for i in 80:
		await physics_frames(1)
		var o := player.shove.view_offset()
		if player.shove.phase() == &"windup":
			back = maxf(back, o.z)
		fwd = maxf(fwd, -o.z)
		held += 1 if player.shove.phase() == &"contact" else 0
	var ph := player.shove.phases
	print("  phases %s; back %.3f, forward %.3f m; held %d frames; %s" % [ph, back, fwd, held, got])
	var want: Array[StringName] = [&"windup", &"drive", &"contact", &"recovery"]
	check(ph == want, "wind-up, drive, contact, recovery: %s" % [ph])
	check(back > 0.02, "you lean back as the knee comes up (%.3f m)" % back)
	check(fwd >= 0.18 and fwd <= 0.45, "you lunge into it (%.2f m forward)" % fwd)
	check(held >= 3 and held <= 8, "a few frames held on contact (%d)" % held)
	check(player.shove.hit_stops == 1, "one hit-stop")
	check(got.size() == 1 and got[0].result == &"held", "the wall holds: %s" % [got])


func test_a_running_kick_lunges_further_and_lands_harder() -> void:
	await _player()
	var standing := {}
	var running := {}
	for run in [false, true]:
		var man := _man(Vector3(0, 0, -1.05))
		await physics_frames(10)
		var got: Array[Dictionary] = []
		var on := func(i: Dictionary) -> void: got.append(i)
		player.shove.landed.connect(on)
		if run:
			player.velocity = -player.global_basis.z * 4.5
		player.shove._start(&"kick")
		await physics_frames(45)
		player.shove.landed.disconnect(on)
		var r := {"lunge": player.shove.lunge_seen, "speed": float(got[0].get("speed", 0.0)) if got.size() > 0 else 0.0,
				"momentum": float(got[0].get("momentum", 0.0)) if got.size() > 0 else 0.0}
		if run:
			running = r
		else:
			standing = r
		man.queue_free()
		player.global_position = Vector3.ZERO
		player.velocity = Vector3.ZERO
		await physics_frames(30)
	print("  standing %s; running %s" % [standing, running])
	check(float(running.lunge) > float(standing.lunge) + 0.05, "from a run the view goes further into it (%.2f against %.2f m)" % [running.lunge, standing.lunge])
	check(float(running.momentum) > float(standing.momentum) * 1.2, "and the boot lands with more behind it (%.0f against %.0f N*s)" % [running.momentum, standing.momentum])


## #1882's film: run hard at a door you're nearly against and kick, and the lunge carried the view
## through it, the reach was cast from past it, and the boot found nothing.
func test_a_running_kick_up_against_a_wall_still_lands() -> void:
	await _player()
	_box(Vector3(4, 3, 0.1), Vector3(0, 1.5, -0.55))  # its face 0.5 m in front of you
	await physics_frames(5)
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	player.velocity = -player.global_basis.z * 5.0
	player.shove._start(&"kick")
	var eye_most := 99.0
	for i in 45:
		await physics_frames(1)
		eye_most = minf(eye_most, player.camera.global_position.z + 0.5)
	check(got.size() == 1 and got[0].what != &"miss", "the boot lands on it: %s" % [got])
	check(eye_most > 0.05, "the view stops short of the wall (%.2f m off it at the closest)" % eye_most)


func test_a_kick_at_nothing_stumbles_on() -> void:
	await _player()
	var got: Array[Dictionary] = []
	player.shove.landed.connect(func(i: Dictionary) -> void: got.append(i))
	player.shove.wants = &"kick"
	await physics_frames(40)
	check(got.size() == 1 and got[0].what == &"miss" and got[0].get("stumbled", false), "into air you stumble on after it: %s" % [got])
	check(player.push_v.length() > 0.3, "carried on a step (%.2f m/s)" % player.push_v.length())
	check(player.shove.hit_stops == 0, "nothing to hold on")


## The boot meets the door's face on the contact frame (#1914): no air between them, and not through it.
## The wall stands at three distances a kick reaches; the toe is measured on the frame the kick lands.
func test_the_boot_meets_what_it_kicks() -> void:
	await _player()
	for face: float in [0.7, 0.85, 1.0]:
		var wall := _box(Vector3(4, 3, 0.1), Vector3(0, 1.5, -face - 0.05))
		player.global_position = Vector3.ZERO
		player.velocity = Vector3.ZERO
		await physics_frames(5)
		var gap := INF
		var got: Array = []
		var on := func(i: Dictionary) -> void: got.append(i)
		player.shove.landed.connect(on)
		var stops := player.shove.hit_stops
		player.shove._start(&"kick")
		for i in 40:
			await physics_frames(1)
			if not got.is_empty():
				# (the frame it lands, once that frame's pose is drawn: the leg's posed with its reach)
				await process_frames(1)
				var l := player.body.legs[1] if player.body.legs.size() > 1 else null
				if l:
					l.pose()
					var boot := player.body.global_transform * (player.body._hips.transform * l.boot())
					var toe := boot + (-player.global_basis.z) * PlayerBody.KICK_TOE
					gap = toe.z + face  # (+: short of the face, -: into it)
				break
		player.shove.landed.disconnect(on)
		print("  the wall %.2f m ahead: the toe %.1f cm short of its face on the contact frame" % [face, gap * 100.0])
		check(not got.is_empty(), "the kick lands on the wall %.2f m ahead" % face)
		check(absf(gap) <= 0.03, "the boot meets the wall %.2f m ahead (%.1f cm %s)" % [face, absf(gap) * 100.0, "short" if gap > 0 else "in"])
		check(player.shove.hit_stops - stops == 1, "one hit-stop a kick (%d)" % (player.shove.hit_stops - stops))
		wall.queue_free()
		await physics_frames(50)


## The drive accelerates into the contact (#1914: "the boot decelerates visually into contact"): the boot
## covers more ground each frame of the drive, the last the most.
func test_the_drive_is_fastest_at_the_contact() -> void:
	await _player()
	var s := player.shove
	var tu := s.tuning
	var steps: Array[float] = []
	var dt := 1.0 / 60.0
	var at := tu.kick_windup
	while at + dt <= tu.kick_hit_at + 1e-4:
		steps.append(s.drive(at + dt) - s.drive(at))
		at += dt
	print("  the drive a frame: %s" % [steps])
	for i in range(1, steps.size()):
		check(steps[i] > steps[i - 1], "frame %d of the drive is faster than the one before (%s)" % [i, steps])
	# #1954 (Sean: "maybe the kick just needs to be slowed down"): a long chamber, a short drive, a heavy finish.
	check(is_equal_approx(tu.kick_windup, 0.4) and is_equal_approx(tu.kick_hit_at, 0.53) and is_equal_approx(tu.kick_time, 1.08),
			"the slowed beat: wind-up 0.4, contact 0.53, done 1.08")
	check(tu.kick_hit_at - tu.kick_windup <= 0.15, "the drive stays a drive (%.2f s): the boot lands at its speed" % (tu.kick_hit_at - tu.kick_windup))
	var stop := tu.hit_stop + tu.hit_stop_hard
	check(tu.hit_stop >= 0.06 - 1e-4 and stop <= 0.11 + 1e-4, "the hit-stop 60-110 ms (%.0f-%.0f)" % [tu.hit_stop * 1000.0, stop * 1000.0])


## The camera's beat after the contact (#1921 phase 4): the jar back off it, a small rebound, a nod down
## and your weight sinking onto the planted leg, all back to nothing by the end; never the eye into the
## wall; the jolts by the comfort setting `view_kick` (0: none of them).
func test_the_contact_jars_nods_rebounds_and_settles() -> void:
	var was := Settings.view_kick
	var seen := {}
	for vk in [1.0, 0.0]:
		Settings.view_kick = vk
		await _player()
		_box(Vector3(4, 3, 0.3), Vector3(0, 1.5, -1.05))
		player.shove.wants = &"kick"
		var r := {"nod": 0.0, "sink": 0.0, "back": 0.0, "rebound": 0.0, "eye": 99.0}
		var after := false
		for i in 120:
			await physics_frames(1)
			var s := player.shove
			if s.phase() == &"contact":
				after = true
			if after:
				r.nod = minf(r.nod, s._nod.x)
				r.sink = minf(r.sink, s._sink.x)
				r.back = maxf(r.back, s._jar.x)
				if r.back > 0.0:
					r.rebound = minf(r.rebound, s._jar.x)
			r.eye = minf(r.eye, player.camera.global_position.z + 0.9)
		r.end = Vector3(player.shove._nod.x, player.shove._sink.x, player.shove._jar.x).length()
		seen[vk] = r
		print("  view_kick %.0f: %s" % [vk, r])
		player.queue_free()
		await physics_frames(2)
	Settings.view_kick = was
	var on: Dictionary = seen[1.0]
	var off: Dictionary = seen[0.0]
	check(on.back > 0.005 and on.nod < -0.5 and on.sink < -0.005, "jarred back, a nod down, the weight sinks: %s" % [on])
	check(on.rebound < 0.0 and -on.rebound < on.back * 0.5, "a small rebound past rest (%.3f of %.3f m)" % [on.rebound, on.back])
	check(on.end < 0.002, "all settled by the end (%.4f)" % on.end)
	check(on.eye > 0.05, "the eye never into the wall (%.2f m off its face)" % on.eye)
	check(absf(off.nod) < 0.001 and absf(off.sink) < 0.001 and off.back < 0.001, "View kick 0: no jolt (%s)" % [off])



func test_open_floor_recovery_plants_one_boot_before_the_other() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(32)
	var support := (man.pivots.foot_r as Node3D).global_position
	var lead := man.pivots.foot_l as Node3D
	var ankle := lead.global_position
	var height := (man.parts.pelvis as Node3D).global_position.y
	check_eq(man.take_push(_chest(man) + Vector3(-0.06, 0.03, -0.12), Vector3.BACK, 60.0), &"stagger", "recoverable shove")
	var step: Variant = man._stumble.get("step")
	if step == null or step._clip == null:
		check(false, "standing man has a backward step capture")
		return
	check(not man._stumble.has("catch") and step.lead == "l", "no hand catch")
	check(step._clip.root.is_empty() and step._clip.frames.size() == 43, "no captured root path")
	await physics_frames(20)
	check(lead.global_position.y > ankle.y + 0.045, "first boot lifts")
	check((man.pivots.foot_r as Node3D).global_position.distance_to(support) < 0.01, "other ankle stays planted")
	await physics_frames(17)
	var plant := lead.global_position
	check(plant.z - ankle.z > 0.30, "first step reaches beyond his travel")
	check((man.parts.pelvis as Node3D).global_position.y < height - 0.065, "his knees take weight")
	await physics_frames(10)
	check(lead.global_position.distance_to(plant) < 0.01, "the first boot carries him")
	check((man.pivots.foot_r as Node3D).global_position.y > support.y + 0.03, "second boot lifts")
	await physics_frames(48)
	check(man.stumbling == 0.0 and not man.limp and man._stumble_lean.is_empty(), "back in his stance")
	check(absf(man.global_position.z - 0.286) < 0.01, "shove determines travel")


func test_recovery_reverses_with_hit_side_and_yields_to_ragdoll() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(20)
	man.take_push(_chest(man) + Vector3(0.09, 0, 0), Vector3.BACK, 56.0)
	var step: Variant = man._stumble.get("step")
	await physics_frames(20)
	check(step != null and step.lead == "r", "right side steps first")
	check((man.pivots.foot_r as Node3D).global_position.y > (man.pivots.foot_l as Node3D).global_position.y + 0.02, "right boot is up")
	man.take_push(_chest(man), Vector3.BACK, 110.0)
	check(man.limp and man._stumble.is_empty() and man._stumble_lean.is_empty(), "a second impact takes over")


func test_open_step_leaves_a_busy_arm_free_of_counter_swing() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(18)
	man.take_push(_chest(man), Vector3.BACK, 55.0)
	for tick in 18:
		man.reach_to("l", Vector3(-0.23, 1.14, -0.28))
		await physics_frames(1)
	check(man._stumble.has("step") and not man._stumble_lean.has(&"upper_arm_l"), "the reach owns that arm")


func test_open_floor_fallback_without_library() -> void:
	var previous := Settings.library_motion
	Settings.library_motion = false
	var man := _man(Vector3.ZERO)
	await physics_frames(20)
	man.take_push(_chest(man), Vector3.BACK, 55.0)
	var step: Variant = man._stumble.get("step")
	check(step != null and step._clip == null, "no motion clip")
	await physics_frames(95)
	Settings.library_motion = previous
	check(not man.limp and man.stumbling == 0.0 and man.position.z > 0.2, "fallback completes")


func test_open_floor_hit_arm_folds_before_the_balance_arm() -> void:
	var a := _man(Vector3(-2, 0, 0))
	var b := _man(Vector3(2, 0, 0))
	await physics_frames(26)
	a.take_push(_chest(a) + Vector3(-0.07, 0.03, -0.12), Vector3.BACK, 60.0)
	b.take_push(_chest(b) + Vector3(0.07, 0.03, -0.12), Vector3.BACK, 60.0)
	await physics_frames(12)
	for man: HumanBody in [a, b]:
		var near := "l" if man == a else "r"
		var far := "r" if man == a else "l"
		var fold: Vector3 = man._stumble_lean.get("forearm_" + near, Vector3.ZERO)
		var other: Vector3 = man._stumble_lean.get("forearm_" + far, Vector3.ZERO)
		check(fold.x > other.x + 10.0, "elbow folds first on " + near)
		check(absf(other.x) < 5.0, "opposite arm waits")
	await physics_frames(23)
	for man: HumanBody in [a, b]:
		var far := "r" if man == a else "l"
		var open: Vector3 = man._stumble_lean.get("upper_arm_" + far, Vector3.ZERO)
		check(absf(open.z) > 20.0, "far arm now counters the lean")
	await physics_frames(55)
	for man: HumanBody in [a, b]:
		check(not man.limp and man.stumbling == 0.0 and man._stumble_lean.is_empty(), "no stale offsets")


func test_stagger_support_holds_until_move() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(32)
	man.take_push(_chest(man) + Vector3(-0.06, 0.03, -0.12), Vector3.BACK, 60.0)
	await physics_frames(36)
	var anchor := (man.pivots.foot_l as Node3D).global_position
	var belt := (man.parts.pelvis as Node3D).global_position
	check(belt.x < -0.035, "mass crosses onto stepping leg")
	await physics_frames(25)
	var trail := (man.pivots.foot_r as Node3D).global_position
	for tick in 64:
		await physics_frames(1)
		check((man.pivots.foot_l as Node3D).global_position.distance_to(anchor) < 0.012, "first plant holds")
		check((man.pivots.foot_r as Node3D).global_position.distance_to(trail) < 0.012, "second plant holds")
	check(man.stumbling == 0.0 and man._step_stance != null, "free to act while planted")
	check(man._step_shift.is_zero_approx(), "no accumulated sideways drift")
	for tick in 14:
		man.walk_to(Vector3(0, 0, -3), 1.0, 1.0 / 60.0)
		await physics_frames(1)
	check(man._step_stance == null, "walking takes over")


func test_open_floor_looks_up_before_straightening() -> void:
	var a := _man(Vector3(-2, 0, 0))
	var b := _man(Vector3(2, 0, 0))
	await physics_frames(40)
	for man: HumanBody in [a, b]:
		var x := -0.058 if man == a else 0.058
		man.take_push(_chest(man) + Vector3(x, 0.032, -0.12), Vector3.BACK, 60.0)
	await physics_frames(46)
	for man: HumanBody in [a, b]:
		var face := -(man.pivots.head as Node3D).global_basis.z
		var front := -(man.pivots.chest as Node3D).global_basis.z
		check(face.y > front.y + 0.25, "head comes up while the chest is folded")
		check(face.dot(Vector3.FORWARD) > 0.93, "faces the source on either side")
	await physics_frames(45)
	for man: HumanBody in [a, b]:
		check(man.stumbling == 0.0 and man._stumble_lean.is_empty(), "settling does not lock out movement")
	await physics_frames(44)
	for man: HumanBody in [a, b]:
		var face := -(man.pivots.head as Node3D).global_basis.z
		var front := -(man.pivots.chest as Node3D).global_basis.z
		check(absf(face.y - front.y) < 0.16, "temporary head correction is gone")


func test_balance_09_open_floor_step_counts_and_limits() -> void:
	var men := [_man(Vector3(-4, 0, 0)), _man(Vector3.ZERO), _man(Vector3(4, 0, 0))]
	var over := _man(Vector3(8, 0, 0))
	await physics_frames(40)
	var starts := []
	for i in 3:
		var man: HumanBody = men[i]
		starts.append([(man.pivots.foot_l as Node3D).global_position.y, (man.pivots.foot_r as Node3D).global_position.y])
		var point := _chest(man) + Vector3(-0.058, 0.032, -0.12)
		check_eq(man.take_push(point, Vector3.BACK, [38.0, 60.0, 63.0][i]), &"stagger", "recoverable")
	check_eq(over.take_push(_chest(over), Vector3.BACK, 66.0), &"down", "existing fall threshold holds")
	var contacts := [[0, 0], [0, 0], [0, 0]]
	var lifted := [[false, false], [false, false], [false, false]]
	var ended := [0, 0, 0]
	for frame in 132:
		await physics_frames(1)
		for i in 3:
			var man: HumanBody = men[i]
			if man.stumbling == 0 and ended[i] == 0:
				ended[i] = frame + 1
			for j in 2:
				var boot := man.pivots["foot_l" if j == 0 else "foot_r"] as Node3D
				var y: float = boot.global_position.y - starts[i][j]
				if y > 0.028:
					lifted[i][j] = true
				elif y < 0.009 and lifted[i][j]:
					contacts[i][j] += 1
					lifted[i][j] = false
	for i in 3:
		var man: HumanBody = men[i]
		check(not man.limp and man.stumbling == 0 and man._stumble_lean.is_empty(), "recovers cleanly")
		check(contacts[i] == [[1, 0], [1, 1], [2, 1]][i], "separate plants for trial %d, got %s" % [i, str(contacts[i])])
		check(absf(man.position.z - [0.116, 0.287, 0.505][i]) < 0.012, "travel matches effort")
	check(ended[0] > 0 and ended[0] < ended[1] and ended[1] < ended[2], "recovery times follow load")


func test_balance_09_mirrored_scramble_can_be_interrupted() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(40)
	var left := man.pivots.foot_l as Node3D
	var right := man.pivots.foot_r as Node3D
	var start_l := left.global_position
	var start_r := right.global_position
	man.take_push(_chest(man) + Vector3(0.058, 0.032, -0.12), Vector3.BACK, 63.0)
	# Sample the whole short first step. The idle ankles start at different heights.
	var peak := 0.0
	var drift := 0.0
	for frame in 17:
		await physics_frames(1)
		peak = maxf(peak, right.global_position.y - start_r.y)
		drift = maxf(drift, left.global_position.distance_to(start_l))
	check(peak > 0.055 and drift < 0.01, "mirrored first step lifts the right boot and anchors the left")
	await physics_frames(34)
	man.take_push(_chest(man), Vector3.BACK, 110.0)
	check(man.limp and man._stumble.is_empty() and man._step_stance == null, "fall owns the pose during third step")


func test_scramble_loses_support_then_recovers_on_wide_step() -> void:
	var man := _man(Vector3.ZERO)
	await physics_frames(40)
	var hip := man.parts.pelvis as Node3D
	var hand := man.parts.hand_l as Node3D
	var boot := man.pivots.foot_l as Node3D
	var trail := man.pivots.foot_r as Node3D
	var before := hip.global_position
	var wrist := hand.global_position
	man.take_push(_chest(man) + Vector3(-0.058, 0.032, -0.12), Vector3.BACK, 63.0)
	await physics_frames(41)
	check(hip.global_position.z > trail.global_position.z, "hips pass the support while the third step is in flight")
	await physics_frames(23)
	check(hip.global_position.y < before.y - 0.30, "leg folds under load")
	check(hand.global_position.y < wrist.y - 0.32, "free hand reaches down")
	check(boot.global_position.z > hip.global_position.z + 0.10, "last boot gets behind the hips")
	var anchor := boot.global_position
	await physics_frames(64)
	check(boot.global_position.distance_to(anchor) < 0.012, "last boot stays planted as hips rise")
	check(not man.limp and man.stumbling == 0 and hip.global_position.y > before.y - 0.14, "back on his feet")
