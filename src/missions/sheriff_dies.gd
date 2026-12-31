class_name SheriffDies
extends Act
## No Law, beat 5: the sheriff's last day (#796; data config/moments/sheriff_dies.json, its _doc has
## the whole scene). The morning after the murder: the doctor's runner finds you in town, the doctor
## at his door leads you to the sick room, the sheriff on the cot and his wife sat by him. His lines
## by how you cared for him on the road (sheriff.care: good, he's clear; else fading), the oath (your
## nod or shake, HeadGesture; a shake or no answer: "That ain't how it's done, son."), his
## revolver given you (Player.give), and he dies of his gut (Physiology's own death). Then the
## doctor, the acting law, keeps you on as his deputy.
##
## The men are ValleyFolk's act men (`act: sheriff_dies`: built while the valley loads); the cot
## and the wife's chair are kit props put in the sick room for the scene (the doctor's own cot and chair, if
## the props lane has furnished his sick room, is used instead). Lines wait while you're out of
## earshot (`hear_m`); the beats are timed by their length (`cps`).

const GOOD := "good"
const POOR := "poor"
const LEFT := "left"

var folk: ValleyFolk
var building: Node3D
var care := LEFT
## The sheriff's voice: clear (care good) or fading.
var voice := "fading"
var sheriff: HumanBody
var doctor: HumanBody
var wife: HumanBody
var runner: HumanBody
## The road's own sheriff (handed in on day 1), not one taken for the scene (#1526).
var from_road := false
var cot: KitProp
var chair: KitProp
var answer := ""
var held_him := false
var gesture := HeadGesture.new()
var _made: Array[Node] = []
var _lead: Array[Vector3] = []
var _runner_back := -1.0
var _beats: Array = []
var _beat := 0
var _next_t := 0.0
var _wait := &""
var _wait_t := 0.0
var _hold_s := 0.0
var _gave := false
var _followed := false
## On his way in (#1525): how long he's waited for you, when he last called you through, how long
## he's made no headway, how long you've been by the cot before him.
var _lead_wait := 0.0
var _called_t := -INF
var _stuck_t := 0.0
var _cot_t := 0.0
## The scene's hold on its cast (SceneHold, #1069): the doctor, the wife, the runner.
var hold: SceneHold
## Broken (your shot or hand on them): when; the room's beats stop and he goes on his gut's clock.
var _broken_t := -1.0
## After his death (#1526): seconds since; the body gone to the undertaker's; the wife and the doctor
## gone home (out of your sight).
var _after_t := 0.0
var body_gone := false
var _wife_gone := false
var _doctor_gone := false
## From the oath on, a nod or shake counts before its prompt (`_early`, taken when the wait starts).
var _early_from := false
var _early := ""
var state_t := 0.0
## The doctor's said his word by Earl's body (#1057).
var _earl_said := false
## At the door, after his first words: [who, beat, band] still to say, and when (#1060's callbacks).
var _door_q: Array = []
var _door_t := 0.0


func begin() -> void:
	again_pace = clampf(float(opts.get("pace", 1.0)), 0.05, 4.0)
	folk = street.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if street else null
	var bs: Variant = street.get(&"buildings") if street else null
	building = (bs as Dictionary).get(String(data.get("building", "doctor"))) if bs is Dictionary else null
	if folk == null or building == null:
		_note("no folk or no doctor's building")
		_finish(&"no_town")
		return
	care = String(opts.get("care", StoryState.get_fact("sheriff.care", LEFT)))
	if care not in [GOOD, POOR, LEFT]:
		care = LEFT
	voice = "clear" if care == GOOD else "fading"
	folk.sheriff_scene = self
	if opts.get("set_up", false):
		_set_up_morning()
	StoryState.mark_checkpoint()  # the night before it, set up or played (#864)
	fact("nolaw.sheriff", "dying")
	_make_room()
	_make_men()
	_claim_hold()
	add_to_group(&"claims_use")
	_go(&"send")


func _go(s: StringName) -> void:
	state = s
	state_t = 0.0
	_note("-> %s" % s)


# --- Where (the doctor's building's own space) -------------------------------------------------

## A point of the building [x, z] on its ground floor.
func _local(xz: Array, up := 0.0) -> Vector3:
	return building.global_transform * Vector3(float(xz[0]), _floor_y() + up, float(xz[1]))


func _floor_y() -> float:
	return 0.95


func _use_point(n: String) -> Node3D:
	return building.find_child(n, true, false) as Node3D


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Setting it up ------------------------------------------------------------------------------

## `-- --mission=sheriff_dies` / the bridge's set_up: the night's done (Earl to the undertaker's),
## the morning, you on Main Street toward the doctor's, unarmed.
func _set_up_morning() -> void:
	var c := clock()
	if c:
		c.set_time(float(opts.get("hour", data.get("hour", 8.5))))
	var morning := {"nolaw.murder": "done", "nolaw.morning": true, "nolaw.seen_from": "table", "nolaw.earl": "undertaker"}
	for k: String in morning:
		if not StoryState.has_fact(k):
			fact(k, morning[k])
	if not StoryState.has_fact("sheriff.care"):
		fact("sheriff.care", care)
	var p := player()
	if p:
		var start: Array = (data.get("you_start", {}) as Dictionary).get("off", [-14.0, 5.0])
		var door := _local(data.get("door_out", [4.71, -1.2]))
		var at := door + Vector3(float(start[0]), 0.0, float(start[1]))
		at.y = folk.ground(at.x, at.z) + 0.1
		p.global_position = at
		p.velocity = Vector3.ZERO
		var to := door - at
		p.rotation.y = atan2(-to.x, -to.z)
		if not StoryState.has_fact("nolaw.revolver"):
			p.lack(&"revolver")


## The cot (the room's own if it has one, else one put there) and the chair by it.
func _make_room() -> void:
	var made: Array[Node] = []
	cot = room_cot(building, street, data, made)
	for n: Node in made:
		if n.name == "SheriffsCot" and not n.has_meta(&"road"):
			_made.append(n)  # (one the road's hand-in put there is the room's now: left be)
	var bp := _use_point(String(data.get("bedside", "bedside")))
	var chair_at := bp.global_position if bp else _local([2.0, 10.5])
	# The room's own chair by the bed if it has one (#844: the doctor's dressing puts his bentwood at
	# the bedside point), as the cot.
	for s: Node in get_tree().get_nodes_in_group(&"structures"):
		var kp := s as KitProp
		if kp and kp != cot and kp.definition.has("seat") and kp.global_position.distance_to(chair_at) < 0.6:
			chair = kp
			break
	if chair == null:
		chair = PropKit.make(&"chair")
		chair.name = "BedsideChair"
		var to := cot.global_position - chair_at
		to.y = 0.0
		# A chair faces its +z.
		chair.transform = Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), Vector3(chair_at.x, chair_at.y - 0.02, chair_at.z))
		street.add_child(chair)
		_made.append(chair)


## The sick room's cot in the doctor's `building` (#1526: the road's hand-in lays the sheriff on it on
## day 1, this scene finds him there on day 2): the room's own iron cot at the data's `cot` point if
## the props lane has put one, else one made there (appended to `made`), a child of `street`.
static func room_cot(building: Node3D, street: Node3D, d: Dictionary, made: Array[Node] = []) -> KitProp:
	var cp := building.find_child(String(d.get("cot", "cot_1")), true, false) as Node3D
	var cot_at := cp.global_position if cp else building.global_transform * Vector3(0.6, 0.95, 9.8)
	for s: Node in building.get_tree().get_nodes_in_group(&"structures"):
		var kp := s as KitProp
		if kp and is_instance_valid(kp) and not kp.is_queued_for_deletion() and kp.definition.get("id", "") == "iron_cot" \
				and kp.global_position.distance_to(cot_at) < 1.2:
			return kp
	var cot := PropKit.make(&"iron_cot")
	cot.name = "SheriffsCot"
	# The cot's head at its -z; the building's +z runs back: its head toward the room's front.
	cot.transform = Transform3D(building.global_basis, Vector3(cot_at.x, cot_at.y - 0.02, cot_at.z))
	street.add_child(cot)
	made.append(cot)
	return cot


## A man laid on his back in `cot` (HumanBody's `on_back`): his head on its pillow (-z), his length
## down the mattress to its foot (+z), on its top; a blanket of his own over his legs (#1872: his feet
## had been set a hand off its foot rail, and a tall man's head was at the headboard).
static func lay_on(man: HumanBody, cot: KitProp) -> void:
	var b := PropKit.bounds(cot.definition)
	var seat: Dictionary = cot.definition.get("seat", {})
	var top := float((seat.get("at", [0, 0.55, 0]) as Array)[1])
	var pillow_z := b.position.z + 0.2
	for m: Dictionary in cot.definition.get("members", []):
		if m.get("id", "") == "pillow":
			pillow_z = float((m.at as Array)[2])
	# His head's middle over the pillow's: his feet his own height down from it (kept off the foot rail).
	var head_up: float = man.anatomy.segment_center(&"head").y
	var foot_z := minf(pillow_z + head_up, b.end.z - 0.06)
	var foot := cot.global_transform * Vector3(0.0, top, foot_z)
	var head := cot.global_transform * Vector3(0.0, top, foot_z - head_up)
	# Facing his head's way the rig lies head toward his +z: turn him to face his feet.
	man.lay_posed(Transform3D(Basis(Vector3.UP, atan2(-(foot - head).x, -(foot - head).z)), foot), &"on_back")
	_cover_legs(man, cot, top, foot_z)


## A grey blanket over his legs, hips to feet, across the mattress and a hand down its sides (a cloth
## draped as FolkIndoors.sheet_mesh drapes a body's sheet); gone when he's off the cot (limp, or out
## of the world).
static func _cover_legs(man: HumanBody, cot: KitProp, top: float, foot_z: float) -> void:
	var old := cot.get_node_or_null(^"HisBlanket")
	if old:
		old.free()
	var a := man.anatomy
	var pts := PackedVector3Array()
	for sid: StringName in [&"pelvis", &"thigh_l", &"thigh_r", &"shin_l", &"shin_r", &"foot_l", &"foot_r"]:
		var c: Vector3 = a.segment_center(sid)
		# Over him: his legs stand ~0.21 m off the mattress (the rig's 0.13 and their thickness), his toes higher.
		var lift := 0.36 if String(sid).begins_with("foot") else 0.25
		# (The rig's x is his right; lying face up toward his feet, the cot's x is his left.)
		pts.append(cot.global_transform * Vector3(-c.x, top + lift - FolkIndoors.SHEET_PART_R, foot_z - c.y))
		# (And over the gap between his legs: a blanket bridges them, it doesn't sink between.)
		if String(sid).ends_with("_l"):
			pts.append(cot.global_transform * Vector3(0.0, top + lift - 0.03 - FolkIndoors.SHEET_PART_R, foot_z - c.y))
	var from_z := foot_z - a.segment_center(&"pelvis").y
	var z := from_z
	while z <= foot_z + 0.05:
		for x: float in [-BLANKET_HALF_W, BLANKET_HALF_W]:
			pts.append(cot.global_transform * Vector3(x, top + 0.03 - FolkIndoors.SHEET_PART_R, z))
		z += 0.15
	var mi := MeshInstance3D.new()
	mi.name = "HisBlanket"
	mi.mesh = FolkIndoors.sheet_mesh(pts, 0.12, (cot.global_transform * Vector3(0.0, top - 0.15, 0.0)).y, cot.global_basis.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.35, 0.33)  # grey wool, as the cot's own
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	cot.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	man.set_meta(&"blanket", mi.get_instance_id())
	var gone := _blanket_gone.bind(man.get_instance_id())
	if not man.tree_exiting.is_connected(gone):
		man.fell.connect(gone.unbind(1))
		man.tree_exiting.connect(gone)


## His blanket gone (he's off the cot: limp, or out of the world). Laid again (day 2), he has a new one.
static func _blanket_gone(man_id: int) -> void:
	var man := instance_from_id(man_id) as Node
	if man == null or not man.has_meta(&"blanket"):
		return
	var mi := instance_from_id(int(man.get_meta(&"blanket"))) as Node
	man.remove_meta(&"blanket")
	if mi != null and is_instance_valid(mi):
		mi.queue_free()


## The blanket's edge either side of the cot's middle (m): the mattress's, a little in.
const BLANKET_HALF_W := 0.37


func _make_men() -> void:
	var door := _local(data.get("door_out", [4.71, -1.2]))
	var into := _local((data.get("lead", [[4.71, 0.6]]) as Array)[0])
	doctor = folk.take(&"doctor", door, into - (into - door) * 3.0)
	wife = folk.take(&"wife", chair.global_position + chair.global_basis.z * 0.8, cot.global_position)
	if wife:
		wife.global_position = Seating.spot(chair)
		Seating.sit_step(wife, chair, 0.0)
	# One sheriff (#1526): the road's man, handed in to the town on day 1 (SheriffOnRoad._hand_in) and
	# on this cot since, is this scene's; only with no road (its own start, a load) is he taken.
	sheriff = folk.folk_man(&"dying_sheriff")
	from_road = sheriff != null and folk.state.get(&"dying_sheriff") == &"act" and sheriff.physiology.alive
	if not from_road:
		sheriff = folk.take(&"dying_sheriff", cot.global_position, cot.global_position + cot.global_basis.z)
	if sheriff:
		lay_on(sheriff, cot)
		_shape_body()
	for m: HumanBody in [doctor, wife, sheriff]:
		if m == null:
			_note("a man's missing")
	_note("set: the cot, the wife, the doctor at his door; care %s%s" % [care, " (the road's sheriff)" if from_road else ""])


## His body: the road's wound (not bleeding now, the doctor's work), what he'd lost by care, the
## gut's clock held till he goes.
func _shape_body() -> void:
	var phys := sheriff.physiology
	if from_road:
		# His own body from the road (what he lost there, its wound): the doctor's work holds it.
		phys.bleeds.clear()
		phys.gut_seconds = -1.0
		sheriff.set_pose(&"on_back")
		return
	var road: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/the_sheriff.json"))
	SheriffOnRoad.shape_wound(phys, (road as Dictionary).get("wound", {}) if road is Dictionary else {})
	var w: Dictionary = data.get("wound", {})
	phys.bleeds.clear()
	phys.blood_ml = phys.tuning.blood_ml * (1.0 - float((w.get("loss", {}) as Dictionary).get(care, 0.36)))
	phys.wound_pain = float(w.get("pain", 0.7))
	phys.pain = phys.wound_pain
	phys.gut_seconds = -1.0  # held: he goes when the scene says
	# (No ball through him here: a hit knocks a man limp. The wound's dressed, under the blanket.)
	sheriff.set_pose(&"on_back")


# --- The tick ----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	t += delta
	state_t += delta
	card_step(delta)
	if done:
		_runner_step(delta)
		_after_step(delta)
		return
	if _broken_t < 0.0 and _cast_lost():
		_on_hold_broken(&"cast_gone")
	if _broken_t >= 0.0:
		_broken_step()
		return
	for m: Variant in [doctor, wife, sheriff, runner]:
		if is_instance_valid(m):
			(m as HumanBody).wake()
	_hold_poses(delta)
	_runner_step(delta)
	var p := player()
	if p == null:
		return
	if state in [&"send", &"go"] and _at_cot(p):
		# In by yourself before he'd a word with you at his door: he comes in after you (#1525).
		_set_lead()
		_go(&"lead")
		state_t = float(data.get("lead_after_s", 2.5)) + 1.0
		_followed = true
	match state:
		&"send":
			_send_step(p)
		&"go":
			if _flat(p.global_position, doctor.global_position) < float(data.get("door_m", 5.0)):
				doctor.face(p.global_position + Vector3.UP * 1.5)
				var first := line("door", care)
				_say(doctor, first)
				_door_q = door_lines()
				_door_t = t + _gap(first)
				_set_lead()
				_go(&"lead")
		&"lead":
			_door_step()
			_lead_step(p, delta)
			_by_earl(p)
		&"room":
			_room_step(p, delta)


## One of its men freed under it (#2001: a load put the town back after the scene had taken them): the
## scene can't go on with him, so it goes as broken does (he dies on its clock, it ends), never a stall.
func _cast_lost() -> bool:
	for m: Variant in [doctor, wife, sheriff]:
		if typeof(m) == TYPE_OBJECT and not is_instance_valid(m):  # (a freed man reads == null; a null one is TYPE_NIL)
			return true
	return false


func _hold_poses(delta: float) -> void:
	if wife and is_instance_valid(wife) and chair.seated != wife:
		Seating.sit_step(wife, chair, delta)
	elif wife and is_instance_valid(wife):
		wife.set_pose(&"sit_back")
	if sheriff and is_instance_valid(sheriff) and not sheriff.limp:
		sheriff.set_pose(&"on_back")


## The runner from the doctor's door to you, once you're in town; his line; back he goes.
func _send_step(p: Player) -> void:
	var rd: Dictionary = data.get("runner", {})
	var door := _local(data.get("door_out", [4.71, -1.2]))
	if _flat(p.global_position, door) < float(data.get("door_m", 5.0)) + 4.0:
		_go(&"go")  # you came by yourself
		return
	if runner == null:
		if _flat(p.global_position, door) > float(rd.get("in_town_m", 90.0)):
			return  # out of town: he finds you when you're back
		runner = folk.take(StringName(rd.get("id", "runner")), door, p.global_position)
		if runner == null:
			_go(&"go")
			return
		if hold != null and hold.on:
			hold.add_cast(runner)
		state_t = 0.0
		_note("the runner comes for you")
	var d := _flat(runner.global_position, p.global_position)
	if d > float(rd.get("say_m", 3.0)) and state_t < float(rd.get("give_up_s", 50.0)):
		runner.set_pose(&"stand")
		runner.walk_to(p.global_position, float(rd.get("walk_speed", 2.6)), get_physics_process_delta_time())
		return
	runner.face(p.global_position + Vector3.UP * 1.5)
	_say(runner, line("sent_for"))
	prompt(String((data.get("prompts", {}) as Dictionary).get("go", "")), 5.0)
	_runner_back = 0.0
	_go(&"go")


## Back toward the doctor's door and out of the world once you can't see him (or a minute on).
func _runner_step(delta: float) -> void:
	if _runner_back < 0.0 or runner == null or not is_instance_valid(runner):
		return
	_runner_back += delta
	if _runner_back < 2.0:
		return
	var door := _local(data.get("door_out", [4.71, -1.2]))
	var p := player()
	var far := p == null or _flat(p.global_position, runner.global_position) > 25.0
	if (far and not folk._you_see(runner.global_position, 40.0)) or _runner_back > 60.0 or _flat(runner.global_position, door) < 0.6:
		folk.release(StringName((data.get("runner", {}) as Dictionary).get("id", "runner")))
		runner = null
		_runner_back = -1.0
		return
	runner.set_pose(&"stand")
	runner.walk_to(door, 1.3, delta)


## The doctor ahead of you to the sick room, at your pace (#1525): he goes on while you're with him
## (within `follow_m`, or ahead of him on the way) and otherwise stops where he is, in the way, turns
## to you and calls you through (`this_way`, once `call_s` on, again no sooner than `call_again_s`);
## a doctor who makes no headway for `stuck_s` (a body across the hall) steps on to his next point,
## never across the house. You by the cot however you came (led, ahead of him, by the surgery's side
## door): he comes in at a brisker walk and the room's beats start once he's at his place (or
## `room_wait_s` on).
func _lead_step(p: Player, delta: float) -> void:
	var at_cot := _at_cot(p)
	var started := state_t > float(data.get("lead_after_s", 2.5))
	while not _lead.is_empty() and _flat(doctor.global_position, _lead[0]) < 0.3:
		_lead.pop_front()
		_stuck_t = 0.0
	if started and not _lead.is_empty():
		if at_cot or _with_him(p):
			_lead_wait = 0.0
			var was := doctor.global_position
			doctor.set_pose(&"stand")
			doctor.walk_to(_lead[0], float(data.get("doctor_walk", 1.1)) * (1.5 if at_cot else 1.0), delta)
			_stuck_t = _stuck_t + delta if _flat(was, doctor.global_position) < 0.2 * delta else 0.0
			if _stuck_t > float(data.get("stuck_s", 4.0)):
				doctor.global_position = _lead[0]  # over what's in his way, to his next point
				_stuck_t = 0.0
				_note("the doctor stepped past what held him")
		else:
			_lead_wait += delta
			doctor.set_pose(&"stand")
			doctor.face(p.global_position + Vector3.UP * 1.5)
			if _lead_wait > float(data.get("call_s", 3.0)) and t - _called_t > float(data.get("call_again_s", 20.0)) \
					and _flat(p.global_position, doctor.global_position) < float(data.get("call_m", 14.0)):
				_called_t = t
				_say(doctor, line("this_way", care))
				prompt(String((data.get("prompts", {}) as Dictionary).get("follow", "")), 3.0)
	if _lead.is_empty():
		doctor.set_pose(&"stand")
		doctor.face(sheriff.global_position + Vector3.UP * 0.6 if sheriff else cot.global_position)
	# (#1874, 4.3) Not in the back room after his stall: from the inner door, "In here."
	_say(doctor, again("in_here", started and not at_cot))
	if started and state_t > float(data.get("lead_after_s", 2.5)) + 0.5 and not _followed:
		_followed = true
		prompt(String((data.get("prompts", {}) as Dictionary).get("follow", "")), 3.0)
	if not at_cot:
		_cot_t = 0.0
		return
	_cot_t += delta
	if _lead.size() == 1 and _flat(doctor.global_position, _lead[0]) < 1.0:
		_lead.clear()  # by his place (you may be stood on it)
	if not _lead.is_empty() and _cot_t < float(data.get("room_wait_s", 15.0)) and _sees(p, doctor):
		return  # he comes in where you can see him; out of your sight he's at his place
	if not _lead.is_empty():
		doctor.global_position = _lead[_lead.size() - 1]
		_lead.clear()
	_beats = _beat_list()
	_beat = 0
	_next_t = t + 0.8
	_go(&"room")


## You by the cot, in the sick room (its floor, not the yard under its window).
func _at_cot(p: Player) -> bool:
	return _flat(p.global_position, cot.global_position) < float(data.get("bed_m", 3.2)) \
			and absf(p.global_position.y - cot.global_position.y) < 1.5


## Him in your sight: nothing solid on the line from your eyes to his head.
func _sees(p: Player, man: HumanBody) -> bool:
	if man == null or not is_instance_valid(man) or p.camera == null:
		return false
	var from := p.camera.global_position
	var to := man.global_position + Vector3.UP * 1.55
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	var n := hit.collider as Node
	while n != null:
		if n == man:
			return true
		n = n.get_parent()
	return from.distance_to(hit.position) > from.distance_to(to) - 0.4


## You're with him on his way in: close behind, or past him (nearer his place than he is).
func _with_him(p: Player) -> bool:
	if _flat(p.global_position, doctor.global_position) < float(data.get("follow_m", 4.0)):
		return true
	var spot := _lead[_lead.size() - 1]
	return absf(p.global_position.y - doctor.global_position.y) < 1.5 \
			and _flat(p.global_position, spot) < _flat(doctor.global_position, spot)


## His way in from his door, to his place by the cot's foot (the data's `lead`, then `doctor_spot`).
func _set_lead() -> void:
	_lead.clear()
	for ab: Array in data.get("lead", []):
		_lead.append(_local(ab))
	_lead.append(_local(data.get("doctor_spot", [3.3, 10.9])))


## What's said at the door after the doctor's first words, by what you did (docs/scripts/
## sheriff_road.json day2): the doctor's warning if you saw Earl shot (nolaw.seen_from table or
## yard; `door.coat` in its place once Earl can be carried, #1057), and the sheriff from his bed
## if he's clear.
func door_lines() -> Array:
	var q: Array = []
	if String(StoryState.get_fact("nolaw.seen_from", "")) in ["table", "yard"] and StoryState.get_fact("nolaw.carried_earl", "") != "yes":  # ("yes"/"no": bool() of it was a script error, #1390)
		q.append(["doctor", "door_table", "any"])
	if care == GOOD:
		q.append(["sheriff", "heard", "clear"])
	# Earl, carried here and dead at the door or in the front room, went to the undertaker's overnight
	# (#1526): the doctor's word about him at the door, not by a body that isn't there.
	if not _earl_said and String(StoryState.get_fact("nolaw.carried_earl", "")) == "yes" \
			and String(StoryState.get_fact("nolaw.earl_died", "")) in ["door", "front_room"] \
			and folk != null and not folk.laid.has(&"earl"):
		_earl_said = true
		q.push_front(["doctor", "body", "any"])
	return q


func _door_step() -> void:
	if _door_q.is_empty() or t < _door_t:
		return
	var b: Array = _door_q.pop_front()
	var who: HumanBody = {"doctor": doctor, "sheriff": sheriff}[String(b[0])]
	var text := line(String(b[1]), String(b[2]))
	_say(who, text)
	_door_t = t + _gap(text)


func _gap(text: String) -> float:
	return maxf(float(data.get("gap_min_s", 2.6)), float(text.length()) / float(data.get("cps", 13.0)) + 0.8) * _pace()


# --- The room's beats ---------------------------------------------------------------------------

## [who, beat, band] in order, by how you cared for him; `wait` beats are yours (`hold`, `answer`).
func _beat_list() -> Array:
	var b: Array = [["wife", "with_him", "any"]]
	b.append(["wife", "obliged", care] if care != LEFT else ["wife", "freighter", care])
	b.append(["sheriff", "shot_by", voice])
	b.append(["sheriff", "ditch", voice])
	if care != GOOD:
		b.append(["doctor", "where", care])
		b.append(["wait", "hold", ""])
	b.append(["sheriff", "oath", voice])
	b.append(["wait", "answer", ""])
	b.append(["sheriff", "answer", voice])
	b.append(["do", "badge", ""])
	b.append(["sheriff", "for_now", voice])
	b.append(["sheriff", "pistol", voice])
	b.append(["do", "give", ""])
	b.append(["sheriff", "last", voice])
	b.append(["do", "die", ""])
	b.append(["doctor", "gone", "any"])
	b.append(["do", "gone_told", ""])  # (#2001: the notebook writes the death once he's said it)
	b.append(["wife", "sit", "any"])
	b.append(["doctor", "acting", "any"])
	if String(StoryState.get_fact("nolaw.seen_from", "")) == "table":
		b.append(["doctor", "not_enough", "any"])
	# (#1874, 4.6 and 4.7) The funeral's hour and place, said; then sleep.
	b.append(["doctor", "funeral", "any"])
	b.append(["do", "funeral_told", ""])
	b.append(["doctor", "sleep", "any"])
	b.append(["do", "end", ""])
	return b


func _room_step(p: Player, delta: float) -> void:
	var near := _flat(p.global_position, cot.global_position) < float(data.get("hear_m", 7.0))
	if _wait != &"":
		_wait_t += delta
		_wait_step(p, delta, near)
		return
	if _early_from and near and _early == "":
		# The oath's said: a nod or shake from then on counts, before the prompt's up.
		var g := gesture.feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), delta)
		if g != &"":
			_early = String(g)
	if t < _next_t or not near or _beat >= _beats.size():
		return
	var b: Array = _beats[_beat]
	_beat += 1
	match String(b[0]):
		"wait":
			_wait = StringName(b[1])
			_wait_t = 0.0
			if _wait == &"answer" and _early != "":
				_answered(_early)
				return
			if _wait != &"answer" or gesture == null:
				gesture = HeadGesture.new()
			# (The hold's key is a hint kept up by `_hold_hint` while you wait: "Hold E" only once E will
			# work there, "closer" till then: #2001, it showed at 2.9 m and E did nothing.)
			if _wait != &"hold":
				var pr: Dictionary = data.get("prompts", {})
				prompt(String(pr.get(String(b[1]), "")), 12.0)
		"do":
			_do(String(b[1]))
		_:
			var who: Variant = {"wife": wife, "doctor": doctor, "sheriff": sheriff}[String(b[0])]
			var beat := String(b[1])
			if beat == "answer":
				beat = "nod" if answer == "nod" else "shake"
				# He'd had a shake from you on the road too (sheriff.shook): "Second time".
				if answer == "shake" and voice == "clear" and bool(StoryState.get_fact("sheriff.shook", false)):
					beat = "shake_twice"
			var text := line(beat, String(b[2]))
			_say(who, text, wife if beat in TO_HER else null)
			if beat == "oath":
				_early_from = true
				gesture = HeadGesture.new()
			_next_t = t + _gap(text)


## Your part: hold him (E by the cot, `hold_s`), or the nod or shake (no answer in `answer_s`: he
## takes it as a shake).
func _wait_step(p: Player, delta: float, near: bool) -> void:
	match _wait:
		&"hold":
			_hold_hint(p)
			if Input.is_action_pressed(&"interact") and claims_use(p):
				_hold_s += delta
			_say(doctor, again("hold", _hold_s == 0.0))  # (#1874, 4.4: "Hold him, I said!")
			if _hold_s >= float(data.get("hold_s", 2.0)) or _wait_t > float(data.get("hold_wait_s", 12.0)):
				held_him = _hold_s >= float(data.get("hold_s", 2.0))
				fact("nolaw.held_him", held_him)
				_wait = &""
				_next_t = t + 0.6
		&"answer":
			var g := gesture.feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), delta) if near else &""
			if g != &"":
				_answered(String(g))
			elif _wait_t > float(data.get("answer_s", 25.0)):
				_answered("none")


## The hold's key, on the hint's line while it's waited for: what E does from where you stand.
func _hold_hint(p: Player) -> void:
	if p == null or p.wounds == null:
		return
	var pr: Dictionary = data.get("prompts", {})
	p.wounds.hint(String(pr.get("hold" if claims_use(p) else "hold_closer", "")), 0.4)


## E holds him from here (`hold_m`, by the cot's side): the hint's "Hold E" and `claims_use` agree.
func hold_reach(p: Player) -> bool:
	return p != null and cot != null and is_instance_valid(cot) and _flat(p.global_position, cot.global_position) < float(data.get("hold_m_cot", 2.2))


func _answered(g: String) -> void:
	_early_from = false
	answer = g
	_note("answer: " + g)
	fact("nolaw.accepted", g)
	_wait = &""
	_next_t = t + 0.5


## E here: by the cot while he's held down (the bridge's `use` and PlayerShove ask).
## Riding's yours till you're at his door (#1985: Day 2 at home the horse said "Not now: there's something
## here to see through" while the notebook said stay about town): the runner finds you in town, so riding
## in is the way to him; from his word at the door on (led in, the room) you stay for it.
func ride_refusal() -> String:
	if state in [&"send", &"go"]:
		return ""
	return super()


func claims_use(p: Player) -> bool:
	return not done and _wait == &"hold" and hold_reach(p)


## The things done between the lines: the badge, the revolver, his death, the end.
func _do(what: String) -> void:
	var pr: Dictionary = data.get("prompts", {})
	match what:
		"badge":
			fact("nolaw.deputy", true)
			prompt(String(pr.get("badge", "")), 3.5)
			_next_t = t + 2.0
		"give":
			var p := player()
			if p:
				p.give(&"revolver")
			_gave = true
			fact("nolaw.revolver", "given")
			prompt(String(pr.get("pistol", "")), 4.0)
			_next_t = t + 2.5
		"die":
			var phys := sheriff.physiology if is_instance_valid(sheriff) else null
			if phys:
				# His gut's clock run out: the body's own death (Physiology: gut_wound).
				phys.gut_seconds = phys.tuning.gut_death_game_hours * phys.tuning.game_hour_seconds
				phys.step(0.05)
			fact("nolaw.sheriff", "dead")
			fact("death.sheriff", String(data.get("sheriff_death", "The sheriff.")))
			_note("the sheriff dies (%s)" % (String(phys.cause_of_death) if phys else "?"))
			_next_t = t + 3.0
		"gone_told":
			fact("nolaw.gone_told", true)
			_next_t = t + 0.3
		"funeral_told":
			fact("nolaw.funeral_told", true)
			_next_t = t + 0.3
		"end":
			if not StoryState.has_fact("nolaw.gone_told"):
				fact("nolaw.gone_told", true)  # (broken, or his cast gone: dead all the same, the notebook says so)
			fact("nolaw.acting", "doctor")
			_finish(&"done")


## The beats' gaps scaled (`pace` option: the tests run it quicker).
## Earl under his sheet in the front room (No Law's carry, #1057: ValleyFolk.laid): passing him on
## the way in, the doctor's word about the night (`body`), once.
func _by_earl(p: Player) -> void:
	if _earl_said or folk == null or not folk.laid.has(&"earl") or doctor == null or not is_instance_valid(doctor):
		return
	var at: Vector3 = (folk.laid[&"earl"] as Dictionary).get("at", Vector3.INF)
	var earl := folk.folk_man(&"earl")
	if earl != null:
		at = ValleyFolk._body_at(earl)
	if at == Vector3.INF or _flat(p.global_position, at) > float(data.get("earl_m", 2.6)):
		return
	_earl_said = true
	_say(doctor, line("body", care))


func _pace() -> float:
	return clampf(float(opts.get("pace", 1.0)), 0.05, 4.0)


## The beats said to the widow (#2080: the doctor's "He's gone, ma'am", her `to`).
const TO_HER := ["gone"]


func _say(who: Variant, text: String, to: Node = null) -> void:
	if text == "" or not is_instance_valid(who):
		return  # (untyped: a freed man passed here is skipped, not a script error each frame: #2001)
	var man := who as HumanBody
	if not speak(man, text, to):
		_note("%s (not said): %s" % [man.person_id, text])
		return
	_note("%s: %s" % [man.person_id, text])


func result() -> Dictionary:
	var r := {"moment": String(moment_name), "state": String(state), "t": snappedf(t, 0.01), "done": done,
			"care": care, "voice": voice, "answer": answer, "held_him": held_him, "gave": _gave,
			"beat": _beat, "waiting": String(_wait)}
	var p := player()
	if p and cot:
		r["you_to_cot_m"] = snappedf(_flat(p.global_position, cot.global_position), 0.1)
	if p and doctor and is_instance_valid(doctor):
		r["you_to_doctor_m"] = snappedf(_flat(p.global_position, doctor.global_position), 0.1)
	if sheriff and is_instance_valid(sheriff):
		r["sheriff"] = {"alive": sheriff.physiology.alive, "conscious": sheriff.physiology.is_conscious(),
				"loss": snappedf(sheriff.physiology.blood_loss(), 0.001), "pose": String(sheriff.pose), "limp": sheriff.limp,
				"at": [snappedf(sheriff.global_position.x, 0.01), snappedf(sheriff.global_position.y, 0.01), snappedf(sheriff.global_position.z, 0.01)]}
	r["from_road"] = from_road
	r["body_gone"] = body_gone
	r["hold"] = hold.report() if hold != null and is_instance_valid(hold) else {}
	r["story"] = StoryState.to_dict().facts
	r["timeline"] = timeline.slice(-14)
	return r


## The sick room cleared for the funeral (Funeral, #868): his body and the runner out, the cot and
## the chair with them; his wife and the doctor stay in the world for it to take on (not freed:
## a Studio man built again in play is a long frame).
func hand_over() -> void:
	if folk and is_instance_valid(folk):
		if wife and is_instance_valid(wife) and chair and is_instance_valid(chair):
			Seating.stand_up(wife, chair)
		for id: StringName in [&"dying_sheriff", &"runner"]:
			if folk.state.get(id) == &"act":
				folk.release(id)
		if folk.sheriff_scene == self:
			folk.sheriff_scene = null
	for n: Node in _made:
		if is_instance_valid(n):
			n.queue_free()
	queue_free()


# --- The hold (SceneHold, #1069) ---------------------------------------------------------------

## Its quiet zone the doctor's house (centred in it, not on its origin: #1050's cabin fault), its cast
## brainless and walked by the scene. Your ball or your hand on them breaks it (`breaks` shot, hit): a
## gun drawn or you by the cot are the scene's own (the oath's asked with you armed; you hold him).
func _claim_hold() -> void:
	# (Not the dying man: on his back on the cot he's nowhere to go, and no brain to give him.)
	var cast: Array = []
	for m: HumanBody in [doctor, wife]:
		if m != null:
			cast.append(m)
	hold = SceneHold.claim(self, {"label": &"sheriff_dies", "cast": cast,
			"centre": _local(data.get("hold_at", [3.5, 6.0])), "radius": float(data.get("hold_m", 9.0)),
			"breaks": [&"shot", &"hit"], "cast_give_way": false})  # (the lead walks him to his place: #1752)
	hold.broken.connect(_on_hold_broken)


## Broken: the wife and the doctor are their own (they take fright as townsfolk do); his words end,
## and he goes on his gut's clock (`broken_die_s`), the oath unanswered.
func _on_hold_broken(why: StringName) -> void:
	_broken_t = t
	_wait = &""
	fact("nolaw.sheriff_broken", String(why))
	_note("the sick room broken (%s): the wife and the doctor their own" % why)


func _broken_step() -> void:
	if t - _broken_t < float(data.get("broken_die_s", 45.0)) * _pace():
		return
	if StoryState.get_fact("nolaw.sheriff") != "dead":
		_do("die")
	_do("end")


## After he's died (#1526: on day 4 he was still in the bed, his wife beside him): she sits with him
## (`after_min_s`), then, out of your sight, his body's taken to the undertaker's (the box, the grave
## tomorrow) and she goes home; the doctor goes back to his day as soon as you can't see him go.
var _widow_said := false


func _after_step(delta: float) -> void:
	if folk == null or not is_instance_valid(folk) or StoryState.get_fact("nolaw.sheriff") != "dead":
		return
	_after_t += delta
	# (#1874, 4.6's again) The widow, as you go from the room: "Tomorrow at ten."
	var p := player()
	if not _widow_said and p != null and cot != null and is_instance_valid(cot) and wife != null and is_instance_valid(wife) \
			and wife.physiology.can_speak() and _flat(p.global_position, cot.global_position) > float(data.get("hear_m", 7.0)) \
			and _flat(p.global_position, wife.global_position) < float(data.get("widow_m", 12.0)):
		_widow_said = true
		agains.due("widow", true, t, 0.0)
		# (#1879: you slept in Doc's spare bed and she said "Tomorrow" on the morning itself.)
		_say(wife, line("widow_today" if _night_over() else "widow_again"))
	# A night slept or let go by: they've gone their ways in it, and his body with them, whether or not you lay in the
	# next bed (#1879: at six the next morning the three of them were as you'd left them).
	var seen_m := float(data.get("after_seen_m", 25.0)) if not _night_over() else -1.0
	if _night_over():
		_after_t = INF
	if not _doctor_gone and _gone_unseen(doctor, &"doctor", seen_m):
		_doctor_gone = true
		doctor = null
	if _after_t < float(data.get("after_min_s", 60.0)) * _pace():
		return
	if not body_gone and sheriff and is_instance_valid(sheriff) and not folk._you_see(ValleyFolk._body_at(sheriff), seen_m):
		body_gone = true
		sheriff = null
		folk.to_undertaker(&"dying_sheriff")
		fact("nolaw.sheriff_body", "undertaker")
		_note("his body to the undertaker's")
	if body_gone and not _wife_gone:
		if wife and is_instance_valid(wife) and chair and is_instance_valid(chair) and chair.seated == wife \
				and not folk._you_see(wife.global_position, seen_m):
			Seating.stand_up(wife, chair)
		if _gone_unseen(wife, &"wife", seen_m):
			_wife_gone = true
			wife = null
	if body_gone and _wife_gone and _doctor_gone and hold != null and hold.on:
		hold.release()


## Another day than the one he died on.
func _night_over() -> bool:
	var c := clock()
	return c != null and c.day > int((StoryState.when.get("nolaw.sheriff", [c.day, 0.0]) as Array)[0])


## An act's man out of the world back to the folk (a day man to his day), once you can't see him.
func _gone_unseen(who: Variant, id: StringName, seen_m: float) -> bool:
	if not is_instance_valid(who) or folk.state.get(id) != &"act":
		return true
	var man := who as HumanBody
	if folk._you_see(man.global_position, seen_m):
		return false
	if hold != null and man in hold.cast:
		hold.let_out(man)
	folk.give_back(id)
	_note("%s home" % id)
	return true


## Take back its men and props (the bridge, the tests).
func reset() -> void:
	if folk and is_instance_valid(folk):
		for id: StringName in [&"doctor", &"wife", &"dying_sheriff", &"runner"]:
			if folk.state.get(id) == &"act":
				if id == &"wife" and wife and is_instance_valid(wife) and chair and is_instance_valid(chair):
					Seating.stand_up(wife, chair)
				folk.release(id)
		if folk.sheriff_scene == self:
			folk.sheriff_scene = null
	for n: Node in _made:
		if is_instance_valid(n):
			n.queue_free()
	queue_free()
