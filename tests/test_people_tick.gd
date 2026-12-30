extends TestCase
## PeopleTick (more-cores step 4): the people tick from one place, in the order they came into the
## world, each man's own nodes after him in the order the tree has them; a node's switch is still
## its own; and the first half of their tick on the worker pool is the same game as on one thread.
## Its bands (step 4b): a man far from the player ticks less often, each tick with the time he
## missed, so he walks and bleeds as he would; a man in trouble, or woken, ticks every tick.

var world: Node3D
var log_ticks: Array[String] = []


## A node of a man's with a tick of its own, as his brain, face and senses have: it notes each tick.
class Recorder:
	extends Node
	var out: Array[String]

	func _enter_tree() -> void:
		(get_parent() as HumanBody).add_ticker(self)

	func _exit_tree() -> void:
		(get_parent() as HumanBody).remove_ticker(self)

	func _ready() -> void:
		set_physics_process(true)

	func tick(_delta: float) -> void:
		out.append("%s/%s" % [get_parent().name, name])


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	log_ticks.clear()


func after_each() -> void:
	Settings.library_motion = true  # the game's (a test above may pin it off)
	Settings.people_threads = Settings.PEOPLE_THREADS
	Settings.people_bands = Settings.PEOPLE_BANDS
	HumanBody.flat_skeleton = true
	HumanBody.flat_pose = true
	HumanBody.lean_pose = true
	HumanBody.quiet_fingers = true
	HumanBody.native_pose = true
	PeopleTick.cap_on = true
	PeopleTick.cap_far_on = true
	(load("res://config/people_tick.tres") as PeopleTickTuning).cap_middle = 6  # (the game's, #1735)
	(load("res://config/people_tick.tres") as PeopleTickTuning).full_cap = 6
	(load("res://config/people_tick.tres") as PeopleTickTuning).aim_needs_sights = true  # (the cap's test clears it)
	world.queue_free()
	await physics_frames(2)


func _man(n: String, at: Vector3, seed_value: int) -> HumanBody:
	var man := HumanBody.new()
	man.name = n
	man.rng_seed = seed_value
	man.has_gun = false
	world.add_child(man)
	man.global_position = at
	return man


func _recorder(man: HumanBody, n: String) -> Recorder:
	var r := Recorder.new()
	r.name = n
	r.out = log_ticks
	man.add_child(r)
	return r


func test_people_tick_in_the_order_they_came() -> void:
	var men: Array[HumanBody] = []
	for i in 3:
		men.append(_man("M%d" % i, Vector3(i * 2.0, 0, 0), 11 + i))
	_recorder(men[1], "A")
	_recorder(men[1], "B")
	_recorder(men[0], "A")
	_recorder(men[2], "A")
	await physics_frames(3)
	check(men[0].tick_index < men[1].tick_index and men[1].tick_index < men[2].tick_index,
			"indices in the order they came (%d, %d, %d)" % [men[0].tick_index, men[1].tick_index, men[2].tick_index])
	var tick := men[2].get_child(0, true)
	check(tick is PeopleTick, "PeopleTick stands where the last man in does (his first, internal child)")
	log_ticks.clear()
	await physics_frames(1)
	check_eq(log_ticks, ["M0/A", "M1/A", "M1/B", "M2/A"] as Array[String], "one frame: each man in turn, his nodes in tree order")
	# His index is his for good: out of the world and back, he keeps his place.
	var was := men[0].tick_index
	world.remove_child(men[0])
	world.add_child(men[0])
	log_ticks.clear()
	await physics_frames(1)
	check_eq(men[0].tick_index, was, "kept his index")
	check_eq(log_ticks, ["M0/A", "M1/A", "M1/B", "M2/A"] as Array[String], "still first, though last in the tree now")
	check(men[2].get_child(0, true) is PeopleTick, "the node stays with the last by index")
	# A man added before the frame's ticks ticks in it, as before.
	men[1].queue_free()
	men[2].queue_free()
	men[0].queue_free()
	await physics_frames(2)
	var late := _man("M9", Vector3.ZERO, 19)
	_recorder(late, "A")
	log_ticks.clear()
	await physics_frames(1)
	check_eq(log_ticks, ["M9/A"] as Array[String], "the first man in ticks in the frame he came")


func test_a_switch_off_is_still_his_own() -> void:
	var a := _man("M0", Vector3.ZERO, 21)
	var b := _man("M1", Vector3(2, 0, 0), 22)
	var ra := _recorder(a, "A")
	_recorder(b, "A")
	await physics_frames(2)
	ra.set_physics_process(false)
	b.process_mode = Node.PROCESS_MODE_DISABLED
	log_ticks.clear()
	await physics_frames(2)
	check_eq(log_ticks, [] as Array[String], "physics processing off, or disabled: not ticked")
	ra.set_physics_process(true)
	log_ticks.clear()
	await physics_frames(1)
	check_eq(log_ticks, ["M0/A"] as Array[String], "back on: ticked again")


## Six men, each with a wound that hurts but doesn't drop him (he favours it, his breath goes, his
## blood runs), stepped on the workers and again on one thread: every number the same. Each has his
## senses, so they look at each other (sixty-people step 5): every bone of every skeleton standing
## and what each makes of the others standing the same too.
func _run(threads: bool, shove := false) -> Array:
	Settings.people_threads = threads
	PeopleGrid.invalidate()
	var men: Array[HumanBody] = []
	var senses: Array[Senses] = []
	for i in 6:
		var man := _man("M%d" % i, Vector3((i % 3) * 1.5, 0, 0 if i < 3 else -6.0), 31 + i)
		man.rotation.y = 0.0 if i < 3 else PI  # the front row faces -Z, the back row +Z
		var se := Senses.new()
		se.name = "Senses"
		man.add_child(se)
		senses.append(se)
		men.append(man)
	await physics_frames(2)
	var t: RevolverTuning = load("res://config/revolver.tres")
	var joules := 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity
	for i in men.size():
		var man := men[i]
		var seg: StringName = [&"thigh_r", &"upper_arm_l", &"abdomen", &"forearm_r", &"thigh_l", &"chest"][i]
		var at := (man.parts[seg] as Node3D).global_position + Vector3(0.03, 0, 0)
		var dir := -man.global_basis.z
		man.take_bullet(man.parts[seg], at - dir * 0.15, dir, joules, t.bullet_diameter * 0.5, t.bullet_mass, 5.0)
	men[2].set_pose(&"aim")
	men[4].set_pose(&"crouch")
	await physics_frames(80 if shove else 90)
	if shove:
		# (A shove at the chest of each still standing, ten ticks before the end: their flinches spring.)
		for man in men:
			if not man.limp:
				var chest := (man.parts[&"chest"] as Node3D).global_position
				man._flinch_from(&"chest", chest + man.global_basis.x * 0.15, -man.global_basis.z, 0.3)
		await physics_frames(10)
	var out := []
	for man in men:
		var rots := []
		for sid: StringName in man.pivots:
			rots.append((man.pivots[sid] as Node3D).rotation_degrees)
		var bones := []
		if man.skeleton != null:
			for b in man.skeleton.get_bone_count():
				bones.append(man.skeleton.get_bone_pose(b))
		var seen := []
		for other in men:
			var k: Dictionary = senses[men.find(man)].known.get(other, {})
			seen.append([k.get("awareness", -1.0), k.get("seen", false), k.get("counted", -1.0)])
		var places := []
		for sid: StringName in man.parts:
			places.append((man.parts[sid] as Node3D).global_transform)
		man._pose_unlive()  # (his pose's state back from the native, to read)
		out.append([man.limp, man._pose_now.duplicate(true), man._flinch.duplicate(true), man._favour.duplicate(true),
				man._breath, man.physiology.blood_ml, man.physiology.pain, man.physiology.oxygen, rots, bones, seen, places])
	for man in men:
		man.queue_free()
	await physics_frames(2)
	return out


func test_the_workers_are_the_same_game() -> void:
	var on: Array = await _run(true)
	var off: Array = await _run(false)
	var standing := 0
	var skinned := 0
	var aware := 0
	for i in on.size():
		# (A man down is a ragdoll, and his fall isn't the same twice even on one thread: his bones, what
		# he sees from where his head lies, and how plainly the others see him lying, aren't compared.)
		var what := ["limp", "pose", "flinch", "favour", "breath", "blood", "pain", "oxygen", "joints", "bones", "seen"]
		for j in what.size():
			var a: Variant = on[i][j]
			var b: Variant = off[i][j]
			if (what[j] == "bones" or what[j] == "seen") and on[i][0]:
				continue
			if what[j] == "seen":
				a = (a as Array).duplicate()
				b = (b as Array).duplicate()
				for o in range(on.size() - 1, -1, -1):
					if on[o][0]:
						a.remove_at(o)
						b.remove_at(o)
			check_eq(var_to_str(a), var_to_str(b), "man %d's %s: the same on the workers as on one thread" % [i, what[j]])
		standing += 0 if on[i][0] else 1
		skinned += 1 if (on[i][9] as Array).size() > 17 else 0
		for k: Array in on[i][10]:
			aware += 1 if float(k[0]) > 0.0 else 0
	check(standing >= 4, "most still standing, so their pose was worked out ahead (%d)" % standing)
	check(skinned >= 4, "their skeletons have the deform rig and helpers to work out (%d)" % skinned)
	check(aware >= 6, "they looked at each other and took something in (%d pairs)" % aware)


## Sixty-people step 14 (#1700): the cheaper full tick (`lean_pose`: each joint's flinch kept and changed
## in place, a flinch at rest left alone; `quiet_fingers`: the drawn fingers his skinned hands hide not told
## of their moves) is the same man: the same pose, flinches (six men shot, so springing), joints, bones,
## parts' places and senses as with both off.
func test_a_cheaper_tick_is_the_same_man() -> void:
	Settings.people_threads = false
	HumanBody.lean_pose = true
	HumanBody.quiet_fingers = true
	var on: Array = await _run(false, true)
	HumanBody.lean_pose = false
	HumanBody.quiet_fingers = false
	var off: Array = await _run(false, true)
	var springing := 0
	var what := ["limp", "pose", "flinch", "favour", "breath", "blood", "pain", "oxygen", "joints", "bones", "seen", "places"]
	for i in on.size():
		for j in what.size():
			var a: Variant = on[i][j]
			var b: Variant = off[i][j]
			if on[i][0] and (what[j] == "bones" or what[j] == "seen" or what[j] == "places"):
				continue  # (a man down is a ragdoll: his fall isn't the same twice)
			if what[j] == "seen":  # (nor how plainly the others see him lying)
				a = (a as Array).duplicate()
				b = (b as Array).duplicate()
				for o in range(on.size() - 1, -1, -1):
					if on[o][0]:
						a.remove_at(o)
						b.remove_at(o)
			check_eq(var_to_str(a), var_to_str(b), "man %d's %s: the same with the cheaper tick" % [i, what[j]])
		for f: Array in (on[i][2] as Dictionary).values():
			springing += 1 if f[0] != Vector3.ZERO else 0
	check(springing > 0, "some flinches were still springing back when compared (%d)" % springing)


## Step 15 (#1714): the native pose (PoseCore: the clip's frame, the joint maths and the writes for a man
## wholly on his library clip) is the script's: men standing on their idle, walking to and fro (their
## clips crossing as they turn), one aiming then standing again, one leaning as he talks, one flinched,
## the first halves on the pool; their pose now, flinches, joints, the clip's frame and shares, bones,
## parts' places and senses as with it off, within 1e-4 (f32 maths in another order), and the native did
## the maths of most of their ticks.
func test_the_native_pose_is_the_scripts() -> void:
	if HumanBody.pose_core == null:
		check(true, "no plugin: the script's pose only")
		return
	Settings.library_motion = true
	Settings.people_threads = true
	HumanBody.native_pose = true
	await _run_lib()  # (the first in a process isn't the same as the next: what loads takes its time)
	var on: Array = await _run_lib()
	var runs_on: int = HumanBody._pn_men
	HumanBody.native_pose = false
	var off: Array = await _run_lib()
	check(runs_on > 200, "the native worked out most of their ticks (%d men-ticks)" % runs_on)
	check_eq(HumanBody._pn_men, 0, "and none with it off")
	var what := ["pose", "flinch", "joints", "frame", "shares", "bones", "places", "seen", "breath", "gait"]
	var worst_all := {}
	for i in on.size():
		for j in what.size():
			var worst := _worst(on[i][j], off[i][j])
			worst_all[what[j]] = maxf(worst_all.get(what[j], 0.0), worst)
			check(worst < 1e-4, "man %d's %s: the same with the native pose (worst %s)" % [i, what[j], worst])
	print("  native pose against the script's, worst: %s" % worst_all)


## A far man's tick is eight frames long (0.133 s). His flinch's spring stepped once over that grew by 1.6
## a tick, and half a minute after a seated man far off was bumped his back's joints were at 1e36 degrees,
## then infinite, and his parts NaN (#2208's red: the bank clerk, tests/test_card_play.gd). Stepped in
## thirtieths it dies away; a tick of a frame or two is the one step it always was.
func test_a_far_mans_flinch_dies_away() -> void:
	var f := [Vector3.ZERO, Vector3(40, 0, -25)]
	var most := 0.0
	for i in 240:  # (32 s of a far man's ticks)
		HumanBody._flinch_step(f, 8.0 / 60.0)
		most = maxf(most, (f[0] as Vector3).length())
	check(most < 5.0, "a far man's flinch stays a flinch (%.2f degrees at most)" % most)
	check((f[0] as Vector3).length() < 0.001 and (f[1] as Vector3).length() < 0.001, "and dies away (%s, %s)" % f)
	for frames: int in [1, 2]:
		var dt := frames / 60.0
		var g := [Vector3(1, 2, 3), Vector3(4, 5, 6)]
		var speed: Vector3 = (g[1] as Vector3) + (-(g[0] as Vector3) * 220.0 - (g[1] as Vector3) * 18.0) * dt
		var at: Vector3 = (g[0] as Vector3) + speed * dt
		HumanBody._flinch_step(g, dt)
		check(g[0] == at and g[1] == speed, "a tick of %d frame%s is one step, as ever" % [frames, "" if frames == 1 else "s"])
	# The native steps it the same: a man on the native pose, bumped, ticked as a far man is.
	if HumanBody.pose_core == null:
		return
	Settings.library_motion = true
	HumanBody.native_pose = true
	var man := _man("FarFlinch", Vector3(3, 0, 3), 62)
	await physics_frames(30)
	var chest := (man.parts[&"chest"] as Node3D).global_position
	man._flinch_from(&"chest", chest + man.global_basis.x * 0.15, -man.global_basis.z, 0.3)
	man.tick_every = 8
	var worst := 0.0
	for i in 60 * 20:
		await physics_frames(1)
		for sid: StringName in man.pivots:
			if not (man.pivots[sid] as Node3D).transform.is_finite():
				worst = INF
		man._pose_unlive()
		for sid: StringName in man._flinch:
			worst = maxf(worst, ((man._flinch[sid] as Array)[0] as Vector3).length())
		if worst == INF:
			break
	check(worst < 60.0, "a man bumped and ticked every eighth frame: his flinch never past %.1f degrees in 20 s" % worst)
	man._pose_unlive()
	var left := 0.0
	for sid: StringName in man._flinch:
		left = maxf(left, ((man._flinch[sid] as Array)[0] as Vector3).length())
	check(left < 0.05, "and it's died away (%.4f degrees left)" % left)
	man.queue_free()


## A native man's leans summed from the keys the lists have (`HumanBody.sparse_leans`, sixty-people step 18,
## #1762) against the joint-by-joint sums: the same numbers, -0 and a key that's no joint included, and the
## five men on their clips (one gesturing) end the same, 0.0 apart.
func test_the_sparse_leans_are_the_full_sums() -> void:
	var man := _man("SL", Vector3.ZERO, 61)
	await physics_frames(2)
	var lists := [{&"head": Vector3(0, 10, -0.0), &"no_such_joint": Vector3(1, 1, 1)},
			{&"head": Vector3(0.1, -0.0, 0.3), &"forearm_r": Vector3(20, 0, 5)}, {},
			{&"chest": Vector3(-0.0, -0.0, -0.0)}, {&"chest": Vector3(1e-7, 3, 0), &"head": Vector3(1e8, 0, 0)}]
	var full := PackedVector3Array()
	for sid: StringName in man.pivots:
		var v: Vector3 = (lists[0] as Dictionary).get(sid, Vector3.ZERO)
		for k in range(1, lists.size()):
			v = v + (lists[k] as Dictionary).get(sid, Vector3.ZERO)
		full.append(v)
	var sparse := man._leans_packed(lists)
	check_eq(sparse.size(), full.size(), "a sum for every joint")
	var same := true
	for i in full.size():
		for c in 3:
			# (bit for bit: the sign of a zero too)
			if var_to_bytes(sparse[i][c]) != var_to_bytes(full[i][c]):
				same = false
	check(same, "the same sums, bit for bit (%s against %s)" % [sparse, full])
	man.queue_free()
	if HumanBody.pose_core == null:
		return
	Settings.library_motion = true
	Settings.people_threads = true
	HumanBody.native_pose = true
	HumanBody.sparse_leans = true
	await _run_lib()  # (the first in a process isn't the same as the next)
	var on: Array = await _run_lib()
	HumanBody.sparse_leans = false
	var off: Array = await _run_lib()
	HumanBody.sparse_leans = true
	var worst := 0.0
	for i in on.size():
		for j in on[i].size():
			worst = maxf(worst, _worst(on[i][j], off[i][j]))
	check_eq(worst, 0.0, "the five men end the same either way")


## The look's maths native (`Senses.look_core`, sixty-people step 16) against the script's, over the
## six wounded men of `_run` looking at each other for 1.5 s: what each standing man makes of every
## other standing (his awareness, seen, the time his looks took in) and his bones, exactly the same.
func test_the_native_look_is_the_scripts() -> void:
	if Senses.look_core == null:
		check(true, "no plugin: the script's look only")
		return
	Senses.native_look = true
	await _run(true)  # (the first in a process isn't the same as the next: what loads takes its time)
	var looks_before: int = Senses.look_core.looks
	var on: Array = await _run(true)
	var looks_on: int = int(Senses.look_core.looks) - looks_before
	Senses.native_look = false
	var off: Array = await _run(true)
	Senses.native_look = true
	check(looks_on > 30, "the native looked (%d looks)" % looks_on)
	var aware := 0
	var standing := 0
	for i in on.size():
		if on[i][0]:
			continue  # (a man down is a ragdoll: his fall isn't the same twice)
		standing += 1
		var a: Array = (on[i][10] as Array).duplicate()
		var b: Array = (off[i][10] as Array).duplicate()
		for o in range(on.size() - 1, -1, -1):
			if on[o][0]:  # (nor how plainly the others see him lying)
				a.remove_at(o)
				b.remove_at(o)
		check_eq(var_to_str(a), var_to_str(b), "man %d: what he made of each man, the same" % i)
		check_eq(var_to_str(on[i][9]), var_to_str(off[i][9]), "man %d: his bones, the same" % i)
		for k: Array in a:
			if float(k[0]) > 0.0:
				aware += 1
	check(standing >= 3, "most still standing (%d)" % standing)
	check(aware > 6, "they took each other in (%d pairs aware)" % aware)


## Five men on their clips for 3 s (see above); each's state at the end.
func _run_lib() -> Array:
	PeopleGrid.invalidate()
	HumanBody._pn_men = 0
	var men: Array[HumanBody] = []
	var senses: Array[Senses] = []
	for i in 5:
		var man := _man("L%d" % i, Vector3(i * 1.5, 0, 0 if i < 3 else -5.0), 51 + i)
		var se := Senses.new()
		se.name = "Senses"
		man.add_child(se)
		senses.append(se)
		men.append(man)
	men[3].add_child(Pacer.new())
	var back := Pacer.new()
	back.to = Vector3(-6, 0, -5)
	men[4].add_child(back)
	await physics_frames(40)
	men[1].set_pose(&"aim")
	men[1].aim_pitch = 12.0
	men[2].gesture_offsets = {&"forearm_r": Vector3(20, 0, 5), &"head": Vector3(0, 10, 0)}
	await physics_frames(40)
	men[1].set_pose(&"stand")
	men[0]._flinch_from(&"chest", men[0].global_position + Vector3(0.1, 1.3, -0.3), Vector3(0, 0, 1), 0.4)
	await physics_frames(5)
	men[2].gesture_offsets = {}
	await physics_frames(95)
	var out := []
	for k in men.size():
		var man := men[k]
		var joints := []
		for sid: StringName in man.pivots:
			joints.append((man.pivots[sid] as Node3D).transform)
		var bones := []
		if man.skeleton != null:
			for b in man.skeleton.get_bone_count():
				bones.append(man.skeleton.get_bone_pose(b))
		var places := []
		for sid: StringName in man.parts:
			places.append((man.parts[sid] as Node3D).global_transform)
		var seen := []
		for other in men:
			var kn: Dictionary = senses[k].known.get(other, {})
			seen.append([kn.get("awareness", -1.0), kn.get("seen", false)])
		man._pose_unlive()
		out.append([man._pose_now.duplicate(true), man._flinch.duplicate(true), joints, man._pose_lib.duplicate(),
				man._lib.clav_k.duplicate(), bones, places, seen, man._breath, [man.gait, man._lib.move]])
	for man in men:
		man.queue_free()
	await physics_frames(2)
	return out


## The largest difference between two values of the same shape (INF where the shapes differ).
func _worst(a: Variant, b: Variant) -> float:
	if typeof(a) != typeof(b):
		return INF
	match typeof(a):
		TYPE_FLOAT:
			return absf(float(a) - float(b))
		TYPE_VECTOR3:
			return ((a as Vector3) - (b as Vector3)).length()
		TYPE_QUATERNION:
			var qa: Quaternion = a
			var qb: Quaternion = b
			return minf(Vector4(qa.x - qb.x, qa.y - qb.y, qa.z - qb.z, qa.w - qb.w).length(),
					Vector4(qa.x + qb.x, qa.y + qb.y, qa.z + qb.z, qa.w + qb.w).length())
		TYPE_TRANSFORM3D:
			var ta: Transform3D = a
			var tb: Transform3D = b
			var w := 0.0
			for c in 3:
				w = maxf(w, (ta.basis[c] - tb.basis[c]).length())
			return maxf(w, (ta.origin - tb.origin).length())
		TYPE_ARRAY:
			if (a as Array).size() != (b as Array).size():
				return INF
			var w := 0.0
			for i in (a as Array).size():
				w = maxf(w, _worst(a[i], b[i]))
			return w
		TYPE_DICTIONARY:
			if (a as Dictionary).size() != (b as Dictionary).size():
				return INF
			var w := 0.0
			for k: Variant in a:
				if not (b as Dictionary).has(k):
					return INF
				w = maxf(w, _worst(a[k], b[k]))
			return w
	return 0.0 if a == b else INF


## Step 14: a drawn finger his skinned hand hides isn't told of its moves; shot off, it's shown, told
## again and drawn where it flies.
func test_hidden_fingers_are_quiet_till_one_flies() -> void:
	var man := HumanBody.new()
	man.name = "Doc"
	man.body_model = &"doctor_s2_talking"
	man.has_gun = false
	world.add_child(man)
	await physics_frames(2)
	var hidden := 0
	var told := 0
	for fid: StringName in man.finger_bones:
		for bone: Node3D in man.finger_bones[fid]:
			for c in bone.get_children():
				if c is MeshInstance3D and not (c as MeshInstance3D).visible:
					hidden += 1
					told += 1 if (c as MeshInstance3D).is_transform_notification_enabled() else 0
	check(hidden >= 15, "his skinned hands hide the drawn fingers (%d)" % hidden)
	check_eq(told, 0, "none of the hidden ones is told of its moves")
	var fid: StringName = man.finger_bones.keys()[1]
	var tip: MeshInstance3D = (man.finger_bones[fid][0] as Node3D).get_child(0)
	man.sever_finger(fid, Vector3.RIGHT)
	await physics_frames(10)
	check(tip.visible and tip.is_transform_notification_enabled(), "the finger shot off is shown and told of its moves")
	check(tip.get_parent() != null and tip.get_parent().get_parent() != null, "it went with its knuckle")


## Sixty-people step 5: a man's deform rig and shoulder helpers worked out flat (`_skel_rig_pose`)
## are the bones `DeformRig.pose` and `PeopleBodies.pose_shoulders` set, every one of them, as his
## arms go up, and the clavicles lift the same.
func test_the_flat_skeleton_is_the_same_skeleton() -> void:
	HumanBody.native_rig = false  # (the flat GDScript against the old; the native rig's own test below)
	var man := _man("M0", Vector3.ZERO, 41)
	await physics_frames(2)
	man.set_pose(&"hands_up")
	var dt := 1.0 / 60.0
	for f in 20:
		await physics_frames(1)
		if f % 4 != 3:
			continue
		var lifts: Array[Vector2] = []
		for e in man._deform:
			lifts.append(e.lift)
		HumanBody.flat_skeleton = true
		man._update_skeleton(man._carry_new, dt)
		var flat := []
		for b in man.skeleton.get_bone_count():
			flat.append(man.skeleton.get_bone_pose(b))
		var lifted: Array[Vector2] = []
		for k in man._deform.size():
			lifted.append(man._deform[k].lift)
			man._deform[k].lift = lifts[k]
		HumanBody.flat_skeleton = false
		man._update_skeleton(man._carry_new, dt)
		HumanBody.flat_skeleton = true
		var worst := 0.0
		for b in man.skeleton.get_bone_count():
			var w: Transform3D = man.skeleton.get_bone_pose(b)
			var h: Transform3D = flat[b]
			for c in 4:
				worst = maxf(worst, ((w.basis[c] if c < 3 else w.origin) - (h.basis[c] if c < 3 else h.origin)).length())
		check(worst < 1e-4, "frame %d: every bone as before (worst %f)" % [f, worst])
		for k in man._deform.size():
			check((man._deform[k].lift - lifted[k]).length() < 1e-5, "frame %d: clavicle %d lifted the same" % [f, k])
	check(man._deform.size() == 10, "his skeleton has the deform rig (%d)" % man._deform.size())
	HumanBody.native_rig = true


## Step 5b (#1496): the plugin's RigCore poses the deform rig and shoulder helpers as the flat
## GDScript does, bone for bone within 1e-4 and lift for lift, posed there and then and batched (his
## tick queues him, PeopleTick's one call poses everyone). Without the plugin the flat GDScript is
## the rig (the test above).
func test_the_native_rig_is_the_scripts_rig() -> void:
	if HumanBody.rig_core == null:
		check(not ClassDB.class_exists(&"RigCore") or "--rig-core=script" in OS.get_cmdline_user_args(),
				"no rig_core only without the plugin")
		return
	var plain := _man("M0", Vector3.ZERO, 41)
	var studio := HumanBody.new()  # (a Studio man: his shoulder helpers too)
	studio.name = "Doc"
	studio.body_model = &"doctor_s2_talking"
	studio.has_gun = false
	world.add_child(studio)
	studio.global_position = Vector3(3, 0, 0)
	await physics_frames(2)
	check(plain._deform.size() == 10, "his skeleton has the deform rig (%d)" % plain._deform.size())
	check(studio._deform.size() == 10 and studio._shoulders.size() == 2,
			"the doctor's has the deform rig and two shoulder helpers (%d, %d)" % [studio._deform.size(), studio._shoulders.size()])
	for man: HumanBody in [plain, studio]:
		await _native_rig_matches(man)


## Each fourth frame his bones by rig_core and by the flat script, from the same start (his 17 scrambled
## first, so each side must set them itself: step 5c's native 17): now and batched, from his tick's
## places (`_carry_new`) and from the parts in the tree (`{}`, as limp); the last time with his left
## hand out of the tree (its bone keeps its pose either way).
func _native_rig_matches(man: HumanBody) -> void:
	man.set_pose(&"hands_up")
	var dt := 1.0 / 60.0
	var core: Object = HumanBody.rig_core
	var compared := 0
	var hand: Node3D = man.parts[&"hand_l"]
	var hand_parent: Node = hand.get_parent()
	for f in 24:
		await physics_frames(1)
		if f % 4 != 3:
			continue
		var batched := f % 8 == 7
		var placed: Dictionary = man._carry_new if f < 16 else {}
		if f == 23:
			hand_parent.remove_child(hand)
		# The same lifts on both sides to start.
		var lifts := PackedVector2Array()
		for e in man._deform:
			lifts.append(e.lift)
		HumanBody.native_rig = true
		man._update_skeleton(placed, dt)  # (registers him the first time)
		core.set_lifts(man._rig_id, lifts)
		_scramble_17(man)
		if batched:
			HumanBody.rig_batch_open()
			man._update_skeleton(placed, dt)
			HumanBody.rig_batch_run()
		else:
			man._update_skeleton(placed, dt)
		var native := []
		for b in man.skeleton.get_bone_count():
			native.append(man.skeleton.get_bone_pose(b))
		var nl: PackedVector2Array = core.lifts(man._rig_id)
		for k in man._deform.size():
			man._deform[k].lift = lifts[k]
		HumanBody.native_rig = false
		_scramble_17(man)
		man._update_skeleton(placed, dt)
		HumanBody.native_rig = true
		if f == 23:
			hand_parent.add_child(hand)
			var hb := man._bone_parts.find(&"hand_l")
			check(man.skeleton.get_bone_pose(hb).is_equal_approx(_SCRAMBLED),
					"%s: a part out of the tree leaves its bone as it was" % man.name)
		var worst := 0.0
		for b in man.skeleton.get_bone_count():
			var w: Transform3D = man.skeleton.get_bone_pose(b)
			var h: Transform3D = native[b]
			for c in 4:
				worst = maxf(worst, ((w.basis[c] if c < 3 else w.origin) - (h.basis[c] if c < 3 else h.origin)).length())
		check(worst < 1e-4, "%s, frame %d (%s): every bone as the script's (worst %f)" % [man.name, f, "batched" if batched else "now", worst])
		for k in man._deform.size():
			check((man._deform[k].lift - nl[k]).length() < 1e-5, "%s, frame %d: clavicle %d lifted the same" % [man.name, f, k])
		# The culling box's point: his pelvis in the skeleton's space, as the script reads it.
		var pv: Vector3 = man._skel_rig_native(dt, 1)
		var want := man.skeleton.global_transform.affine_inverse() * (man.parts[&"pelvis"] as Node3D).global_position
		check(pv.distance_to(want) < 1e-5, "%s, frame %d: his pelvis for the culling box (%s, %s)" % [man.name, f, pv, want])
		compared += 1
	check(compared == 6, "%s: compared six times" % man.name)


var _SCRAMBLED := Transform3D(Basis(Vector3(0.3, 0.9, 0.1).normalized(), 0.7), Vector3(0.2, -0.4, 0.9))


## His 17 bones set to one wrong pose.
func _scramble_17(man: HumanBody) -> void:
	for i in man._bone_parts.size():
		man.skeleton.set_bone_pose(i, _SCRAMBLED)


# --- The bands (step 4b) ----------------------------------------------------------------------

## A node of a man's that notes each tick's delta, and (with a target) walks him there, as a brain
## does; `calm` is what it says to `can_slow`, `trouble` to `in_trouble`.
class Walker:
	extends Node
	var deltas: Array[float] = []
	var target := Vector3.INF
	var arrived_at := -1
	var frame := 0
	var calm := true
	var trouble := false

	func _enter_tree() -> void:
		(get_parent() as HumanBody).add_ticker(self)

	func _exit_tree() -> void:
		(get_parent() as HumanBody).remove_ticker(self)

	func _ready() -> void:
		set_physics_process(true)

	func can_slow() -> bool:
		return calm

	func in_trouble() -> bool:
		return trouble

	func tick(delta: float) -> void:
		deltas.append(delta)
		if target != Vector3.INF and arrived_at < 0 and (get_parent() as HumanBody).walk_to(target, 1.2, delta):
			arrived_at = frame


## The player, for the bands: only where he stands (no camera: nobody is in view).
func _player_at(at: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = "PlayerStandIn"
	p.add_to_group(&"player")
	world.add_child(p)
	p.global_position = at
	return p


func _walker(man: HumanBody) -> Walker:
	var w := Walker.new()
	w.name = "Walker"
	man.add_child(w)
	return w


func _sum(a: Array[float]) -> float:
	var t := 0.0
	for d in a:
		t += d
	return t


func test_far_men_tick_less_often_and_are_owed_the_time() -> void:
	_player_at(Vector3.ZERO)
	var near := _man("Near", Vector3(10, 0, 0), 41)
	var mid := _man("Mid", Vector3(40, 0, 0), 42)
	var far := _man("Far", Vector3(100, 0, 0), 43)
	var wn := _walker(near)
	var wm := _walker(mid)
	var wf := _walker(far)
	await physics_frames(4)
	for w in [wn, wm, wf]:
		w.deltas.clear()
	var owed_then := far.tick_owed
	await physics_frames(40)
	check_eq(near.tick_band, 0, "10 m off: near")
	check_eq(mid.tick_band, 1, "40 m off: the middle band")
	check_eq(far.tick_band, 2, "100 m off: far")
	check_eq(wn.deltas.size(), 40, "near: every tick")
	check_eq(wm.deltas.size(), 20, "middle: every 2nd")
	check_eq(wf.deltas.size(), 10, "far: every 4th")
	var step := 1.0 / Engine.physics_ticks_per_second
	check_near(wm.deltas[1], 2.0 * step, 1e-5, "a middle man's tick carries two ticks' time")
	check_near(wf.deltas[1], 4.0 * step, 1e-5, "a far man's carries four")
	check_near(_sum(wf.deltas) + far.tick_owed - owed_then, _sum(wn.deltas), 1e-4, "none of his time lost: what he ticked and what he's owed")
	# Bands off: everyone, every tick, with what they were owed.
	Settings.people_bands = false
	wf.deltas.clear()
	await physics_frames(8)
	check_eq(wf.deltas.size(), 8, "bands off: every tick")
	check_eq(far.tick_owed, 0.0, "and owed nothing")


func test_a_man_on_a_band_edge_doesnt_flicker() -> void:
	_player_at(Vector3.ZERO)
	var man := _man("Edge", Vector3(20, 0, 0), 51)
	_walker(man)
	await physics_frames(2)
	check_eq(man.tick_band, 0, "inside 25 m: near")
	var t: PeopleTickTuning = load("res://config/people_tick.tres")
	man.global_position = Vector3(t.near_m + t.margin_m * 0.5, 0, 0)
	await physics_frames(2)
	check_eq(man.tick_band, 0, "just past the edge, within the margin: still near")
	man.global_position = Vector3(t.near_m + t.margin_m + 0.5, 0, 0)
	await physics_frames(2)
	check_eq(man.tick_band, 1, "past the margin: the middle band")
	man.global_position = Vector3(t.near_m - t.margin_m * 0.5, 0, 0)
	await physics_frames(2)
	check_eq(man.tick_band, 1, "back inside the edge, within the margin: still the middle band")
	man.global_position = Vector3(t.near_m - t.margin_m - 0.5, 0, 0)
	await physics_frames(2)
	check_eq(man.tick_band, 0, "well inside: near again")


func test_a_man_in_trouble_or_woken_ticks_every_tick_and_so_does_his_neighbour() -> void:
	_player_at(Vector3.ZERO)
	var trouble := _man("Trouble", Vector3(100, 0, 0), 61)
	var by := _man("By", Vector3(104, 0, 0), 62)
	var off := _man("Off", Vector3(200, 0, 0), 63)
	var wt := _walker(trouble)
	var wb := _walker(by)
	var wo := _walker(off)
	wt.calm = false  # his brain's in a fight, or fleeing
	wt.trouble = true
	await physics_frames(4)
	for w in [wt, wb, wo]:
		w.deltas.clear()
	await physics_frames(20)
	check_eq(wt.deltas.size(), 20, "a man who can't slow: every tick")
	check_eq(wb.deltas.size(), 20, "a calm man 4 m from him: every tick (near the trouble)")
	check_eq(wo.deltas.size(), 5, "a calm man 100 m from both: every 4th")
	# Woken (he heard a shot, a deed done to him): he ticks the next tick, with what he's owed.
	wo.deltas.clear()
	await physics_frames(1)
	var ticked := wo.deltas.size()
	off.wake()
	await physics_frames(1)
	check_eq(wo.deltas.size(), ticked + 1, "woken: he ticked the next tick")
	# Down (the ragdoll is the engine's): every tick.
	wt.calm = true
	wt.trouble = false
	trouble.go_limp()
	wt.deltas.clear()
	await physics_frames(8)
	check_eq(wt.deltas.size(), 8, "limp: every tick")


## A man walks 12 m, 100 m from the player: he gets there when he would with the bands off, a
## tick or so either way, and his road is the same to the centimetre.
func _walk_far(bands: bool) -> Array:
	Settings.people_bands = bands
	_player_at(Vector3.ZERO)
	var man := _man("Walker%s" % bands, Vector3(100, 0, 0), 71)
	var w := _walker(man)
	await physics_frames(3)
	w.target = Vector3(100, 0, 12)
	var road := []
	for f in 60 * 14:
		w.frame = f
		await physics_frames(1)
		if f % 60 == 0:
			road.append(man.global_position)
	var out := [w.arrived_at, road, man.global_position]
	man.queue_free()
	await physics_frames(2)
	return out


func test_a_far_man_walks_at_the_right_speed() -> void:
	var on: Array = await _walk_far(true)
	var off: Array = await _walk_far(false)
	check(off[0] > 0 and on[0] > 0, "he got there both ways (%d, %d)" % [on[0], off[0]])
	check(absi(on[0] - off[0]) <= 4, "at the same time, within a far man's tick (%d against %d frames)" % [on[0], off[0]])
	var worst := 0.0
	for i in mini(on[1].size(), off[1].size()):
		worst = maxf(worst, (on[1][i] as Vector3).distance_to(off[1][i]))
	check(worst < 0.1, "along the same road, a second at a time (worst %.3f m)" % worst)
	check((on[2] as Vector3).distance_to(off[2]) < 0.05, "and where he stopped")


## Six wounded men 100 m off, stepped with the bands on and off: they bleed, hurt and breathe the
## same (their physiology steps with the time they were owed).
func _bleed(bands: bool) -> Array:
	Settings.people_bands = bands
	_player_at(Vector3.ZERO)
	var men: Array[HumanBody] = []
	for i in 6:
		men.append(_man("B%d" % i, Vector3(100 + i * 1.5, 0, 0), 81 + i))
	await physics_frames(2)
	var t: RevolverTuning = load("res://config/revolver.tres")
	var joules := 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity
	for i in men.size():
		var man := men[i]
		var seg: StringName = [&"thigh_r", &"upper_arm_l", &"abdomen", &"forearm_r", &"thigh_l", &"chest"][i]
		var at := (man.parts[seg] as Node3D).global_position + Vector3(0.03, 0, 0)
		var dir := -man.global_basis.z
		man.take_bullet(man.parts[seg], at - dir * 0.15, dir, joules, t.bullet_diameter * 0.5, t.bullet_mass, 5.0)
	await physics_frames(60 * 6)
	var out := []
	for man in men:
		out.append([man.limp, man.physiology.blood_ml, man.physiology.pain, man.physiology.oxygen, man.tick_band])
		man.queue_free()
	await physics_frames(2)
	return out


func test_a_far_man_bleeds_at_the_right_rate() -> void:
	# On the procedural pose (library clips off, #539): this measures the same wounds near and far (the shots land by his pose).
	Settings.library_motion = false
	var on: Array = await _bleed(true)
	var off: Array = await _bleed(false)
	var slowed := 0
	for i in on.size():
		check_eq(on[i][0], off[i][0], "man %d: down or up the same" % i)
		var lost_off: float = 5000.0 - float(off[i][1])
		check(absf(float(on[i][1]) - float(off[i][1])) <= maxf(2.0, 0.01 * absf(lost_off)),
				"man %d: the same blood (%.1f ml against %.1f)" % [i, on[i][1], off[i][1]])
		check_near(float(on[i][2]), float(off[i][2]), 0.02, "man %d: the same pain" % i)
		slowed += 1 if not on[i][0] else 0
	check(slowed >= 3, "most were standing far off, so slowed (%d)" % slowed)


## The player for the tier by sight (#1482): where he stands, with a camera at his eyes.
class StandIn:
	extends Node3D
	var camera: Camera3D


func _player_looking(at: Vector3, toward: Vector3) -> StandIn:
	var p := StandIn.new()
	p.name = "PlayerWithEyes"
	p.add_to_group(&"player")
	world.add_child(p)
	p.global_position = at
	p.camera = Camera3D.new()
	p.add_child(p.camera)
	p.camera.position = Vector3(0, 1.6, 0)
	p.camera.look_at(toward + Vector3(0, 1.6, 0))
	return p


func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	wall.position = at  # (placed before it's in: the sight's copy takes it where it is)
	world.add_child(wall)


## The tier by sight (sixty-people step 3): a calm man near you that you can't see (through a
## wall, behind you) ticks in the far band; one you see ticks every tick; one right by you does
## (you'd hear him); and a noise (a shot, a shout) wakes an unseen man into a full tick the next
## tick, not at his next far one.
func test_an_unseen_man_ticks_far_and_a_noise_wakes_him_the_next_tick() -> void:
	_player_looking(Vector3.ZERO, Vector3(0, 0, -10))
	var seen := _man("Seen", Vector3(-4, 0, -12), 71)
	var walled := _man("Walled", Vector3(4, 0, -12), 72)
	var behind := _man("Behind", Vector3(0, 0, 12), 73)
	var close := _man("Close", Vector3(0, 0, 3), 74)  # behind you, within earshot
	_wall(Vector3(4, 1.5, -8), Vector3(4, 3, 0.3))  # between you and him: a building's wall
	var walkers := {}
	for man in [seen, walled, behind, close]:
		walkers[man] = _walker(man)
	var senses := Senses.new()
	walled.add_child(senses)
	# The camera placed, the lines drawn, the hold run out (a few ticks over: run after the file's other
	# tests he can still be full at 30, and since step 13 he takes the 4th-frame tier's free frame).
	await physics_frames(36)
	for man in walkers:
		walkers[man].deltas.clear()
	await physics_frames(20)
	check_eq(walkers[seen].deltas.size(), 20, "a near man in view: every tick")
	check_eq(walkers[close].deltas.size(), 20, "a man 3 m behind you: every tick (you'd hear him)")
	check_eq(walkers[walled].deltas.size(), 5, "a near man behind a wall: every 4th, the far band's")
	check_eq(walkers[behind].deltas.size(), 5, "a near man behind you: every 4th")
	check_near(walkers[behind].deltas[1], 4.0 / Engine.physics_ticks_per_second, 1e-5, "with four ticks' time each")
	# Off (the bench's A/B): by distance alone, the two are near again.
	PeopleTick.by_sight = false
	await physics_frames(2)
	walkers[walled].deltas.clear()
	await physics_frames(8)
	PeopleTick.by_sight = true
	check_eq(walkers[walled].deltas.size(), 8, "by distance alone: every tick")
	await physics_frames(int(ceil(0.5 * Engine.physics_ticks_per_second)) + 4)
	# A shot by you: he hears it through the wall and ticks the very next tick, whatever tick of
	# his four it falls on (each of the four tried).
	for k in 4:
		await physics_frames(1)
		var w: Walker = walkers[walled]
		w.deltas.clear()
		check_eq(walled.tick_band, 0, "near by distance")
		Events.noise.emit(Vector3(0, 1.5, 0), 200.0, &"gunshot", null)
		await physics_frames(1)
		check_eq(w.deltas.size(), 1, "woken by the shot: he ticked the next tick (try %d)" % k)
		await physics_frames(4)
	# A shout from behind the wall's far side (someone else's): the same.
	var w2: Walker = walkers[behind]
	await physics_frames(2)
	w2.deltas.clear()
	behind.wake()  # what Senses does on hearing it; the man behind you has none here
	await physics_frames(1)
	check_eq(w2.deltas.size(), 1, "woken: the next tick")


## A man's own tick that walks him to and fro (as a brain would), for the plain writes below.
class Pacer:
	extends Node
	var to := Vector3(6, 0, 0)

	func _enter_tree() -> void:
		(get_parent() as HumanBody).add_ticker(self)

	func _exit_tree() -> void:
		(get_parent() as HumanBody).remove_ticker(self)

	func _ready() -> void:
		set_physics_process(true)

	func tick(delta: float) -> void:
		var man := get_parent() as HumanBody
		if man.walk_to(to, 1.3, delta):
			to = Vector3(-to.x, 0, 0)


## Step 5d (#1515): a man wholly on his library clip has his joints set by the plain path
## (`_pose_writes_lib`) as the general loop (`_pose_writes_joints`) sets them, every joint within 1e-5,
## from the same start: standing on his idle, flinched, leaning, and walking; a plain man and a Studio
## man; with the first halves on the pool and on one thread. And the plain path is what runs.
func test_the_plain_pose_writes_are_the_loops() -> void:
	Settings.library_motion = true
	HumanBody.native_pose = false  # (the script's two paths compared; the native's below)
	var plain := _man("M0", Vector3.ZERO, 41)
	var studio := HumanBody.new()
	studio.name = "Doc"
	studio.body_model = &"doctor_s2_talking"
	studio.has_gun = false
	world.add_child(studio)
	studio.global_position = Vector3(3, 0, 3)
	var walker := _man("W", Vector3(0, 0, -4), 43)
	var pacer := Pacer.new()
	walker.add_child(pacer)
	await physics_frames(30)  # (the library layer comes on over 0.2 s)
	for threads in [true, false]:
		Settings.people_threads = threads
		for man: HumanBody in [plain, studio, walker]:
			check(man._lib != null and man._lib.w >= 1.0, "%s: wholly on his clip (%s)" % [man.name, man._lib.w if man._lib else -1.0])
			check(not man._pose_lib.is_empty(), "%s: the clip has joints of him" % man.name)
			await _plain_writes_match(man, "%s, threads %s" % [man.name, threads])
		# A flinch on the plain man and a lean on the doctor: what's on top of the clip, both ways.
		plain._flinch_from(&"chest", plain.global_position + Vector3(0, 1.3, -0.3), Vector3(0, 0, 1), 0.4)
		studio.pose_offsets = {&"chest": Vector3(6, 0, 3), &"head": Vector3(-4, 8, 0)}
		await physics_frames(2)
		await _plain_writes_match(plain, "flinched, threads %s" % threads)
		await _plain_writes_match(studio, "leaning, threads %s" % threads)
		studio.pose_offsets = {}
	check(walker.gait == &"walk" and walker.move_speed > 0.5, "the walker walked (%s %.2f)" % [walker.gait, walker.move_speed])


## His joints set from the same start (the pivots' transforms and the last-set record) by each path,
## at four ticks; the same writes and every pivot's transform within 1e-5.
func _plain_writes_match(man: HumanBody, what: String) -> void:
	for f in 4:
		await physics_frames(1)
		var start := {}
		for sid: StringName in man.pivots:
			start[sid] = (man.pivots[sid] as Node3D).transform
		var set_before := man._pose_set.duplicate()
		var lib := man._pose_lib
		var lib_w: float = man._lib.w
		if f == 0:
			check(HumanBody.flat_pose and lib_w >= 1.0 and man._mocap_w <= 0.0 and man._clip_w <= 0.0 and man._pose_lib_hit.is_empty()
					and man._injury_w.is_empty(), "%s: the plain path is his in the game" % what)
		var w_plain := man._pose_writes_lib(lib)
		var plain_t := {}
		for sid: StringName in man.pivots:
			plain_t[sid] = (man.pivots[sid] as Node3D).transform
			(man.pivots[sid] as Node3D).transform = start[sid]
		var set_plain := man._pose_set.duplicate()
		man._pose_set = set_before
		var w_loop := man._pose_writes_joints(man._pose_clip, man._pose_played, lib, lib_w, man._pose_lib_hit, man.pose == &"stand")
		check_eq(w_plain, w_loop, "%s, tick %d: the same writes" % [what, f])
		var worst := 0.0
		for sid: StringName in man.pivots:
			var a: Transform3D = plain_t[sid]
			var b: Transform3D = (man.pivots[sid] as Node3D).transform
			for c in 4:
				worst = maxf(worst, ((a.basis[c] if c < 3 else a.origin) - (b.basis[c] if c < 3 else b.origin)).length())
		check(worst < 1e-5, "%s, tick %d: every joint as the loop sets it (worst %f)" % [what, f, worst])
		check_eq(set_plain.size(), man._pose_set.size(), "%s, tick %d: the same joints recorded as set" % [what, f])


## The cap (sixty-people step 12, #1670; Sean's call in #1668; 6 since step 17, #1735, his C on #1731): 20
## calm men near you, all in view, would all tick full; the cap keeps 6 full, the man your sights are on
## and the hurt man among them (the hurt one the farthest), the rest the nearest; the others tick every
## 2nd tick (the middle band's, with the time between; step 13's band past it off here: the test below),
## none far. Woken, a capped man ticks the next tick. Under the cap nothing changes.
func test_the_cap_keeps_six_full_the_aimed_and_the_hurt_among_them() -> void:
	var tn: PeopleTickTuning = load("res://config/people_tick.tres")
	check_eq(tn.full_cap, 6, "the dial: 6")
	PeopleTick.cap_far_on = false  # (step 12's: every capped man every 2nd)
	var needs_sights := tn.aim_needs_sights
	tn.aim_needs_sights = false  # (the stand-in has no gun: aimed is where the camera points)
	_player_looking(Vector3.ZERO, Vector3(0, 0, -10))
	var men: Array[HumanBody] = []
	var walkers := {}
	for i in 19:  # two files either side of where you look, 6 m to 24 m off
		var man := _man("Crowd%d" % i, Vector3(5.0 if i % 2 == 0 else -5.0, 0, -6.0 - i), 300 + i)
		men.append(man)
		walkers[man] = _walker(man)
	var aimed := _man("Aimed", Vector3(0, 0, -15), 399)  # dead ahead, in the middle of the view
	walkers[aimed] = _walker(aimed)
	var hurt: HumanBody = men[18]  # the farthest
	await physics_frames(30)
	hurt.physiology.wounds = 1
	await physics_frames(4)
	for man in walkers:
		walkers[man].deltas.clear()
	await physics_frames(20)
	var full := 0
	for man in walkers:
		var n: int = walkers[man].deltas.size()
		check(n == 20 or n == 10, "%s: every tick or every 2nd, never far (%d)" % [man.name, n])
		if n == 20:
			full += 1
	check_eq(full, 6, "6 of 20 tick full")
	check_eq(walkers[aimed].deltas.size(), 20, "the man your sights are on: full")
	check_eq(walkers[hurt].deltas.size(), 20, "the hurt man, the farthest: full")
	check_eq(walkers[men[0]].deltas.size(), 20, "the nearest: full")
	check_eq(walkers[men[17]].deltas.size(), 10, "the farthest unhurt one: every 2nd")
	check_near(walkers[men[17]].deltas[1], 2.0 / Engine.physics_ticks_per_second, 1e-5, "with two ticks' time each")
	# Woken (a noise, a deed), a capped man ticks the very next tick.
	var w: Walker = walkers[men[16]]
	await physics_frames(1)
	w.deltas.clear()
	men[16].wake()
	await physics_frames(1)
	check_eq(w.deltas.size(), 1, "woken: he ticked the next tick")
	# Off (the bench's A/B): all 20 full.
	PeopleTick.cap_on = false
	await physics_frames(2)
	for man in walkers:
		walkers[man].deltas.clear()
	await physics_frames(8)
	PeopleTick.cap_on = true
	for man in walkers:
		check_eq(walkers[man].deltas.size(), 8, "no cap: %s every tick" % man.name)
	# Under the cap: 5 men, everyone as before (all full).
	for i in range(2, 17):
		walkers.erase(men[i])
		men[i].queue_free()
	await physics_frames(4)
	for man in walkers:
		walkers[man].deltas.clear()
	await physics_frames(12)
	check_eq(walkers.size(), 5, "5 left")
	for man in walkers:
		check_eq(walkers[man].deltas.size(), 12, "under the cap: %s every tick" % man.name)
	tn.aim_needs_sights = needs_sights


## Past the cap (sixty-people step 13, #1694; Sean's call A in #1687): of the men the cap drops, the
## nearest `cap_middle` in your view tick every 2nd and the rest (farther back in view, or out of it)
## every 4th with four ticks' time, each capped man on a frame of his own (Sean's stagger): spread over
## the frames within one of even, kept while he stays. Off (`cap_far_on`, the bench's A/B): step 12's, all
## every 2nd. Under the cap nothing changes (the test above).
func test_past_the_cap_the_nearest_in_view_tick_every_2nd_the_rest_every_4th_staggered() -> void:
	var tn: PeopleTickTuning = load("res://config/people_tick.tres")
	check_eq(tn.cap_middle, 6, "the dial: 6 (#1735; 12 before)")
	var middle := tn.cap_middle
	tn.cap_middle = 4
	tn.full_cap = 12  # (the band past the cap at step 12's cap: 12 full, 4 every 2nd, 6 every 4th)
	_player_looking(Vector3.ZERO, Vector3(0, 0, -10))
	var men: Array[HumanBody] = []
	var walkers := {}
	for i in 20:  # two files either side of where you look, 6 m to 25 m off, all in view
		var man := _man("Crowd%d" % i, Vector3(5.0 if i % 2 == 0 else -5.0, 0, -6.0 - i), 500 + i)
		men.append(man)
		walkers[man] = _walker(man)
	var behind: Array[HumanBody] = []
	for i in 2:  # behind you, within earshot (so not the tier by sight's): out of view
		var man := _man("Behind%d" % i, Vector3(1.5 - 3.0 * i, 0, 3.0 + i), 590 + i)
		behind.append(man)
		walkers[man] = _walker(man)
	await physics_frames(30)
	for man in walkers:
		walkers[man].deltas.clear()
	var phases := {}
	for man in walkers:
		phases[man] = man.tick_phase
	await physics_frames(20)
	for i in 12:
		check_eq(walkers[men[i]].deltas.size(), 20, "the nearest 12 in view, %s: full" % men[i].name)
	var halves := [0, 0]
	for i in range(12, 16):
		check_eq(walkers[men[i]].deltas.size(), 10, "capped, the next 4 in view, %s: every 2nd" % men[i].name)
		check(men[i].tick_phase >= 0, "%s: a frame of his own" % men[i].name)
		halves[(2 - men[i].tick_phase % 2) % 2] += 1
	check_eq(halves, [2, 2], "the 4 every-2nd men, 2 on each frame of two")
	for i in 12:
		check_eq(men[i].tick_phase, -1, "full, %s: no frame of his own" % men[i].name)
	var fourth: Array[HumanBody] = []
	fourth.append_array(men.slice(16))
	fourth.append_array(behind)
	var slots := [0, 0, 0, 0]
	for man in fourth:
		check_eq(walkers[man].deltas.size(), 5, "capped, %s: every 4th" % man.name)
		check_near(walkers[man].deltas[1], 4.0 / Engine.physics_ticks_per_second, 1e-5, "%s: four ticks' time" % man.name)
		check(man.tick_phase >= 0, "%s: a frame of his own" % man.name)
		check_eq(man.tick_phase, phases[man], "%s: he kept it" % man.name)
		slots[(4 - man.tick_phase % 4) % 4] += 1
	check(slots.max() - slots.min() <= 1, "6 men over the four frames within one of even (%s)" % str(slots))
	# Off (the bench's A/B): step 12's cap, every capped man every 2nd, back on his index.
	PeopleTick.cap_far_on = false
	await physics_frames(4)
	for man in walkers:
		walkers[man].deltas.clear()
	await physics_frames(8)
	PeopleTick.cap_far_on = true
	for man in fourth:
		check_eq(walkers[man].deltas.size(), 4, "off: %s every 2nd" % man.name)
		check(man.tick_phase >= 0 and man.tick_phase < 2, "off: %s on a frame of two (%d)" % [man.name, man.tick_phase])
	tn.cap_middle = middle
	tn.full_cap = 6


## One whose hands are at something that only shows (a glass, a deck: `can_slow_unseen`), or who has
## nothing on at all (`can_idle`).
class Settled:
	extends Walker
	var hands_only := false
	var idle := false

	func can_slow() -> bool:
		return calm and not hands_only

	func can_slow_unseen() -> bool:
		return hands_only

	func can_idle() -> bool:
		return idle


## Out of your sight (#2145): a man with nothing on ticks every 8th, one whose hands are at a glass or a
## deck every 2nd, each with the time he missed; in your sight both tick every tick; woken, or in trouble, the
## idle one is back at once.
func test_unseen_the_idle_tick_every_8th_and_the_busy_handed_every_2nd() -> void:
	var tn: PeopleTickTuning = load("res://config/people_tick.tres")
	check_eq(tn.idle_every, 8, "the dial")
	_player_looking(Vector3.ZERO, Vector3(0, 0, -10))
	var by := {}
	for row: Array in [["IdleSeen", Vector3(-3, 0, -9), true], ["HandsSeen", Vector3(3, 0, -9), false],
			["IdleBehind", Vector3(-3, 0, 12), true], ["HandsBehind", Vector3(3, 0, 12), false]]:
		var s := Settled.new()
		s.name = "Settled"
		s.idle = row[2]
		s.hands_only = not row[2]
		_man(row[0], row[1], 800 + by.size()).add_child(s)
		by[row[0]] = s
	await physics_frames(48)
	for k: String in by:
		by[k].deltas.clear()
	await physics_frames(40)
	check_eq(by["IdleSeen"].deltas.size(), 40, "in your sight, nothing on: every tick")
	check_eq(by["HandsSeen"].deltas.size(), 40, "in your sight, his hands at it: every tick")
	check_eq(by["IdleBehind"].deltas.size(), 5, "behind you, nothing on: every 8th")
	check_near(by["IdleBehind"].deltas[1], 8.0 / Engine.physics_ticks_per_second, 1e-5, "with eight ticks' time")
	check_eq(by["HandsBehind"].deltas.size(), 20, "behind you, his hands at it: every 2nd")
	for k in 8:  # woken on any tick of his eight: the next tick he's up
		by["IdleBehind"].deltas.clear()
		(by["IdleBehind"].get_parent() as HumanBody).wake()
		await physics_frames(1)
		check_eq(by["IdleBehind"].deltas.size(), 1, "woken: the next tick (try %d)" % k)
		await physics_frames(3)
	await physics_frames(48)
	by["IdleBehind"].calm = false
	by["IdleBehind"].trouble = true
	await physics_frames(4)  # (asked every 4th tick at the latest)
	by["IdleBehind"].deltas.clear()
	await physics_frames(10)
	check_eq(by["IdleBehind"].deltas.size(), 10, "in trouble: every tick, wherever he is")
