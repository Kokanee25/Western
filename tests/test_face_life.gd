extends TestCase
## FaceLife: a talking man's look and his face answering what happens to him (src/bodies/
## face_life.gd). Each test steps him by hand, a fixed step at a time.

const MAN := &"bold_cowboy_talking"
const DT := 1.0 / 60.0


## A brain's few fields FaceLife reads (fear, senses, target), without a brain's behaviour.
class FakeBrain extends Node:
	var fear := 0.0
	var senses: Senses
	var target: Node3D


func _man(id: StringName, at := Vector3.ZERO, model := MAN) -> HumanBody:
	var him := HumanBody.new()
	him.body_model = model
	him.person_id = id
	add_child(him)
	him.global_position = at
	return him


## Him with a FakeBrain and Senses his life reads, its own stepping off.
func _alive(id: StringName) -> Array:
	var him := _man(id)
	var brain := FakeBrain.new()
	brain.name = "Brain"
	var senses := Senses.new()
	senses.body = him
	senses.process_mode = Node.PROCESS_MODE_DISABLED   # what he sees is set by hand here
	brain.senses = senses
	him.add_child(brain)
	him.add_child(senses)
	await physics_frames(2)
	var life := him.get_node(^"FaceLife") as FaceLife
	life.auto = false
	return [him, life, brain]


func _steps(life: FaceLife, seconds: float) -> void:
	for i in int(seconds / DT):
		life.step(DT)


func _shape(him: HumanBody, s: StringName) -> float:
	var head := him.skin_meshes.get("head/head") as MeshInstance3D
	return head.get_blend_shape_value(head.find_blend_shape_by_name(s))


func _sees(senses: Senses, who: Node3D) -> void:
	senses.known[who] = {"seen": true, "awareness": 1.0, "last_pos": who.global_position, "last_time": 0.0,
			"heard_pos": Vector3.INF, "heard_time": -INF}


func test_a_talking_man_comes_alive_and_a_plain_one_doesnt() -> void:
	var him := _man(&"life_talking")
	var plain := _man(&"life_plain", Vector3(3, 0, 0), &"outlaw")
	await physics_frames(2)
	var life := him.get_node_or_null(^"FaceLife") as FaceLife
	check(life != null and life.has_face(), "the talking man has a FaceLife on his face")
	check(plain.get_node_or_null(^"FaceLife") == null, "the plain man has none")
	him.queue_free()
	plain.queue_free()


func test_he_looks_at_the_man_he_sees() -> void:
	var r: Array = await _alive(&"life_looker")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	var other := _man(&"life_other", Vector3(-2.0, 0, -2.5), &"outlaw")   # ahead, to his left (he faces -Z)
	await physics_frames(2)
	_sees((r[2] as FakeBrain).senses, other)
	_steps(life, 0.6)
	check(life.looking_at() == other.parts[&"head"], "he looks at the man he sees, at his head (%s)" % life.looking_at())
	check(_shape(him, &"look_left") > 0.2 or (him.pose_offsets.get(&"head", Vector3.ZERO) as Vector3).y > 5.0,
			"his eyes or head turn to his left (look_left %.2f, head %s)" % [_shape(him, &"look_left"), him.pose_offsets.get(&"head")])
	# He doesn't stare for ever: in 20 seconds he looks away at least once.
	var away := false
	for i in int(20.0 / DT):
		life.step(DT)
		away = away or life.looking_at() != other.parts[&"head"]
	check(away, "he looks away now and then")
	other.queue_free()
	him.queue_free()


func test_a_shot_starts_him_and_he_looks_to_it() -> void:
	var r: Array = await _alive(&"life_startle")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	_steps(life, 0.5)
	var at := him.global_position + Vector3(8, 0, 0)   # to his right
	(r[2] as FakeBrain).senses.heard.emit(at, &"gunshot", null)
	_steps(life, 0.15)
	var e := life.expression()
	check(e.brows_up > 0.4, "his brows go up (%.2f)" % e.brows_up)
	check(life.looking_at() == null and life.looking_at_point().distance_to(at) < 1.5, "he looks to the shot")
	check(_shape(him, &"look_right") > 0.2 or (him.pose_offsets[&"head"] as Vector3).y < -3.0, "to his right")
	_steps(life, 3.0)
	check(life.expression().brows_up < 0.1, "and his start passes (%.2f)" % life.expression().brows_up)
	him.queue_free()


func test_a_ball_past_his_head_turns_him_to_the_shooter() -> void:
	var r: Array = await _alive(&"life_near_miss")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	var shooter := _man(&"life_shooter", Vector3(4, 0, -6), &"outlaw")
	await physics_frames(2)
	Events.near_miss.emit(him, shooter, 0.3, him.global_position + Vector3(0, 1.7, 0), 250.0, false)
	_steps(life, 0.1)
	check(life.looking_at() == shooter.parts[&"head"], "he looks at the man who shot past him")
	check(life.expression().brows_up > 0.3, "with a start")
	shooter.queue_free()
	him.queue_free()


func test_his_pain_shows_on_his_face() -> void:
	var r: Array = await _alive(&"life_pain")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	_steps(life, 0.5)
	check(life.expression().scowl < 0.05, "no grimace unhurt")
	him.physiology.pain = 1.2
	him.physiology.adrenaline = 0.0
	_steps(life, 1.0)
	var e := life.expression()
	check(e.scowl > 0.3 and e.brows_down > 0.3 and e.squint > 0.2, "a grimace (%s)" % e)
	check(_shape(him, &"scowl") > 0.3, "drawn on his face")
	him.queue_free()


func test_afraid_his_eyes_go_wide_and_he_blinks_more() -> void:
	var r: Array = await _alive(&"life_fear")
	var life: FaceLife = r[1]
	(r[2] as FakeBrain).fear = 1.0
	_steps(life, 0.5)
	check_near(life.expression().brows_up, life.tuning.fear_brows, 0.05, "his brows up with fear")
	check_near(life.gaze.blink_rate, life.tuning.fear_blink, 0.01, "he blinks more often")
	(r[0] as HumanBody).queue_free()


func test_dead_his_lids_settle_part_shut_and_his_eyes_still() -> void:
	var r: Array = await _alive(&"life_dead")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	_steps(life, 0.5)
	him.physiology.alive = false
	_steps(life, 1.5)
	var lid := _shape(him, &"blink_l")
	check_near(lid, life.tuning.dead_lids, 0.05, "his lids part shut (%.2f)" % lid)
	var lo := 1.0
	var hi := 0.0
	for i in int(6.0 / DT):
		life.step(DT)
		lo = minf(lo, _shape(him, &"blink_l"))
		hi = maxf(hi, _shape(him, &"blink_l"))
	check(hi - lo < 0.01, "and he doesn't blink (%.2f..%.2f)" % [lo, hi])
	check(_shape(him, &"look_left") < 0.05 and _shape(him, &"look_right") < 0.05, "his eyes still, ahead")
	him.queue_free()


func test_far_from_the_camera_his_face_rests() -> void:
	var r: Array = await _alive(&"life_far")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	var cam := Node3D.new()
	add_child(cam)
	cam.global_position = him.global_position + Vector3(0, 1.6, life.tuning.near_camera + 10.0)
	life.camera = cam
	var other := _man(&"life_far_other", Vector3(-2.0, 0, -2.5), &"outlaw")
	await physics_frames(2)
	_sees((r[2] as FakeBrain).senses, other)
	var before := _shape(him, &"look_left")
	_steps(life, 1.0)
	check(life.looking_at() == null, "he picks nobody to look at out there")
	check(_shape(him, &"look_left") == before, "and his eyes aren't driven")
	cam.queue_free()
	other.queue_free()
	him.queue_free()


func test_a_man_he_saw_who_is_gone_doesnt_trouble_him() -> void:
	# (test_dynamite: a man freed while still in his Senses' knowledge.)
	var r: Array = await _alive(&"life_gone")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	var other := _man(&"life_gone_other", Vector3(-2.0, 0, -2.5), &"outlaw")
	await physics_frames(2)
	_sees((r[2] as FakeBrain).senses, other)
	_steps(life, 1.0)
	other.free()
	_steps(life, 5.0)
	check(life.looking_at() == null or is_instance_valid(life.looking_at()), "he looks at nobody who's gone")
	him.queue_free()


## A weight goes to his meshes only when it has moved (every mesh times every shape a tick was most of a
## still face's cost), and a small one still comes all the way back to nothing.
func test_a_shape_is_sent_only_when_it_moves() -> void:
	var mesh := ArrayMesh.new()
	mesh.add_blend_shape(&"blink_l")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
	shape[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [shape])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	var faces: Array[MeshInstance3D] = [mi]
	var drive := FaceGaze.drive_of(faces, [[0, -1]], 2)
	check_eq(drive[1].size(), 0, "a shape the mesh hasn't got drives nothing")
	var sent := PackedFloat32Array([-1.0, -1.0])
	FaceGaze.send(drive[0], sent, 0, 0.4)
	check(is_equal_approx(mi.get_blend_shape_value(0), 0.4) and is_equal_approx(sent[0], 0.4), "a new weight is sent and kept")
	mi.set_blend_shape_value(0, 0.9)
	FaceGaze.send(drive[0], sent, 0, 0.4002)
	check(is_equal_approx(mi.get_blend_shape_value(0), 0.9), "one that hasn't moved isn't sent again")
	FaceGaze.send(drive[0], sent, 0, 0.0003)
	FaceGaze.send(drive[0], sent, 0, 0.0)
	check(mi.get_blend_shape_value(0) == 0.0, "and it comes all the way back to nothing")


## (#2127 step 4) A man behind him says something: he's heard, not seen, and his eyes go to him.
func test_whoever_starts_talking_draws_his_eyes() -> void:
	var r: Array = await _alive(&"life_hears")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	var quiet := _man(&"life_quiet", Vector3(0.5, 0, -2.5))   # in front of him, seen, silent
	var talker := _man(&"life_talker", Vector3(-1.0, 0, 3.0))   # behind him, unseen
	await physics_frames(2)
	_sees((r[2] as FakeBrain).senses, quiet)
	_steps(life, 1.0)
	check(not life.talking(talker), "nobody's talking yet")
	check(life.looking_at() != talker.parts[&"head"], "he isn't looking behind him")
	Events.spoke.emit(talker, "Well now, that is a long enough thing for a man to be saying")
	check(life.talking(talker), "he hears the line begin")
	_steps(life, life.tuning.talker_turn.y + life.tuning.pick_every + 0.1)
	check(life.looking_at() == talker.parts[&"head"], "his eyes go to the man talking, though he can't see him")
	check(life.gaze.on_face and life.gaze.face_talking, "and go about a talking face")
	_steps(life, Speech.seconds_of("Well now, that is a long enough thing for a man to be saying") + 0.5)
	check(not life.talking(talker), "the line done, he's not talking")
	# His mind taken from him (a man laid out, a scene's): a line near him is no trouble.
	(r[2] as FakeBrain).free()
	Events.spoke.emit(talker, "And another word for a man with nothing behind his eyes")
	_steps(life, 0.5)
	# Too far to hear: no turn.
	var far := _man(&"life_far_talker", Vector3(0, 0, life.tuning.talker_range + 4.0))
	await physics_frames(2)
	Events.spoke.emit(far, "Nobody over there will be hearing a word of this from me")
	_steps(life, 1.5)
	check(life.looking_at() != far.parts[&"head"], "a line out of earshot doesn't turn him")
	for n: Node in [him, quiet, talker, far]:
		n.queue_free()


## The film's fault (face-life-r3): the card table's talk across the room had the barkeep's head round to it
## while you stood at his bar. A man close in front of him keeps most of his look; a voice beside him still gets it.
func test_talk_across_the_room_doesnt_take_him_off_the_man_before_him() -> void:
	var r: Array = await _alive(&"life_barkeep")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	var you := _man(&"life_you", Vector3(0, 0, -2.1))
	you.add_to_group(&"player")
	var cards := _man(&"life_cards", Vector3(-3.5, 0, -5.5))   # 6.5 m off, seen
	await physics_frames(2)
	_sees((r[2] as FakeBrain).senses, you)
	_sees((r[2] as FakeBrain).senses, cards)
	var on_you := 0
	var on_cards := 0
	var n := int(24.0 / DT)
	for i in n:
		if i % int(4.0 / DT) == 0:
			Events.spoke.emit(cards, "I will see that and raise you two bits more")
		life.step(DT)
		on_you += int(life.looking_at() == you.parts[&"head"])
		on_cards += int(life.looking_at() == cards.parts[&"head"])
	check(on_you > on_cards * 2, "he looks at you far more than at the table's talk (%d against %d of %d)" % [on_you, on_cards, n])
	check(on_you > n * 0.4, "and at you a good share of the time (%d of %d)" % [on_you, n])
	for x: Node in [him, you, cards]:
		x.queue_free()


func test_a_blink_shuts_faster_than_it_opens() -> void:
	var t: GazeTuning = load("res://config/gaze.tres")
	check_near(FaceGaze.blink_shape(0.0, t.blink_shut, t.blink_held), 0.0, 0.001, "open at its start")
	check_near(FaceGaze.blink_shape(1.0, t.blink_shut, t.blink_held), 0.0, 0.001, "open at its end")
	check_near(FaceGaze.blink_shape(t.blink_shut + t.blink_held * 0.5, t.blink_shut, t.blink_held), 1.0, 0.001, "shut in between")
	check(t.blink_shut < (1.0 - t.blink_shut - t.blink_held) * 0.75, "the lids shut faster than they open")
	var last := 0.0
	var turns := 0
	var rising := true
	for i in 101:
		var v := FaceGaze.blink_shape(i / 100.0, t.blink_shut, t.blink_held)
		if rising and v < last - 1e-6:
			rising = false
			turns += 1
		elif not rising and v > last + 1e-6:
			turns += 1
		last = v
	check(turns == 1, "down once and up once")


## On a face near him his eyes go from eye to eye to mouth; across the room they hold still (but for the flicks).
func test_his_eyes_go_about_a_near_face() -> void:
	var spread := []
	for dist: float in [1.0, 6.0]:
		var him := _man(StringName("life_darts_%d" % int(dist)))
		await physics_frames(2)
		var life := him.get_node(^"FaceLife") as FaceLife
		life.auto = false
		life.process_mode = Node.PROCESS_MODE_DISABLED
		var g := life.gaze
		g.blinks = false
		g.target = null
		g.target_point = g.eyes_at() + him.global_transform.basis * Vector3(0, 0, -dist)
		g.on_face = true
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for i in 600:
			g.step(DT)
			if i > 30:
				lo = lo.min(g.looking())
				hi = hi.max(g.looking())
		spread.append(hi - lo)
		him.queue_free()
	var t: GazeTuning = load("res://config/gaze.tres")
	var eyes := 2.0 * rad_to_deg(t.dart_eye)   # one eye to the other at a metre
	check(spread[0].x > eyes * 0.8 and spread[0].x < eyes + 4.0 * t.micro, "his eyes go from eye to eye at a metre (%.2f of %.2f deg)" % [spread[0].x, eyes])
	check(spread[0].y > rad_to_deg(t.dart_mouth_drop) * 0.8, "and down to the mouth (%.2f deg)" % spread[0].y)
	check(spread[1].x < 4.0 * t.micro, "across the room they hold (%.2f deg)" % spread[1].x)


## His breath: his head lifts with his chest; breathing hard, his mouth parts.
func test_his_breath_shows_in_his_face() -> void:
	var r: Array = await _alive(&"life_breath")
	var him: HumanBody = r[0]
	var life: FaceLife = r[1]
	check_near(him.breath_now().y, 1.0, 0.001, "at rest he breathes easy")
	var lo := INF
	var hi := -INF
	var part := 0.0
	for i in 300:
		await physics_frames(1)
		life.step(DT)
		lo = minf(lo, life.gaze.breath)
		hi = maxf(hi, life.gaze.breath)
		part = maxf(part, _shape(him, &"jaw_open"))
	check(hi > life.tuning.breath_head * 0.8 and lo < -life.tuning.breath_head * 0.8, "his head rises and falls with his breath (%.2f..%.2f)" % [lo, hi])
	check(hi <= life.tuning.breath_head + 0.001, "and no further at rest")
	check_near(part, 0.0, 0.001, "his mouth shut at rest")
	var pt := him.physiology.tuning   # (blood lost, half way into shock: no wound, so nothing else happens)
	him.physiology.blood_ml = pt.blood_ml * (1.0 - 0.5 * (pt.shock_at_loss * 0.5 + pt.unconscious_at_loss))
	check(him.breath_now().y > 1.2 and him.physiology.is_conscious(), "in shock he breathes hard")
	for i in 300:
		await physics_frames(1)
		life.step(DT)
		(him.get_node(^"FaceSpeech") as FaceSpeech).step(DT)
		part = maxf(part, _shape(him, &"jaw_open"))
	check(part > 0.01, "and his mouth parts with it (%.3f)" % part)
	him.queue_free()
