class_name FaceLife
extends Node
## A talking man's face alive in the game (Sean, 2026-10-22: "make them look around and blink and
## react"): what he looks at, and how his face answers what happens to him. The looking (eyes first,
## the head after) and the blinks are his FaceGaze's; this chooses the target and sets his
## expression shapes (tools/faces/talking_face.py: brows_up, brows_down, squint, scowl).
##
## What he looks at: whoever his brain is fighting; else a sound he's just started at; else the
## people his Senses see, weighed by how near, the player, moving, just seen, and less the longer
## he's looked (he holds a look a while, then may glance off at nothing); whoever starts talking near
## him draws his eyes in a moment, seen or only heard, and holds them better than a silent man (he looks
## off more while he talks himself); with nobody about, his
## eyes wander ahead; a deed can have him watch his work (`attend_to`). His face: a start at a shot (brows up, a blink), his pain as a grimace as it
## arrives, wide eyes and quick blinks when afraid, his eyes narrowed aiming; out cold his lids
## close, dead they settle part shut and his eyes go still. His breath shows at his head and, breathing
## hard, at his mouth (`_breathe`). Numbers in config/face_life.tres.
##
## HumanBody adds one to a man whose model has a talking face (its report's "facerig"); further
## from the camera than near_camera it rests (nobody can see his eyes there).

const EXPRESSIONS := [&"brows_up", &"brows_down", &"squint", &"scowl", &"smile", &"smile_l", &"smile_r"]
## The noises that start him (Events.noise kinds); any other he hears only draws a look.
const STARTLING := [&"gunshot", &"glass", &"timber"]
## Off for a whole run: the fixed screenshot views hold every face at rest (their golden images).
static var enabled := true

var body: HumanBody
var tuning: FaceLifeTuning
var gaze: FaceGaze
## Stepped on its tick (PeopleTick: a fixed step, so a run plays the same twice); off: call step().
var auto := true
## Where the camera is for the near_camera rest (null: the viewport's camera; none: always near).
var camera: Node3D

var _brain: Node
var _senses: Senses
var _catch: EyeCatch              # the glint in a MetaHuman's eyes (#2127); null on any other man
var _light: FaceLight            # and the light his face gets back from the bar, the floor and you (step 3)
var _faces: Array[MeshInstance3D] = []
var _index := []                 # per face, per EXPRESSIONS entry: its blend shape (-1: none)
var _drive := []                 # and by expression, what's been sent: FaceGaze.drive_of, FaceGaze.send
var _sent := PackedFloat32Array()
var _resend_in := 0.0
var _w := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]    # the expressions' weights now (EXPRESSIONS' order)
## How a line is said, on his face (#1316, LineGesture: config/delivery.json's `face`): shape -> 0..1,
## renewed every tick it's wanted (`set_tone`). EXPRESSIONS' shapes mix with his own (the larger
## wins); any other name is the hook for a face with more shapes (the MetaHuman's, #692: jawForward,
## eyeWide, mouthFrown, noseSneer...): set on his mesh if it has a shape of that name, else nothing.
var _tone := {}
var _tone_frame := -10
var _extra := {}                  # other shape name -> [[face index, blend shape]] (found once)
var _extra_w := {}                # other shape name -> its weight now
var _who: Node3D                  # whom he's looking at (null: a point)
var _whom: Node3D                 # ... the person that is (null: not a person's face)
var _said := {}                   # who -> his clock when their line ends (Events.spoke, overheard)
var _aside := {}                  # who -> that line was said to another man, not the room (overheard)
var _speech: FaceSpeech
var _point := Vector3.ZERO        # the point he's looking at when nobody
var _hold := 0.0                  # seconds left on this look
var _startled := 0.0              # seconds left looking at what started him
var _startle := 0.0               # 0..1, his start fading
var _pick_in := 0.0
var _looked := {}                 # who -> seconds looked at lately (boredom)
var _first := {}                  # who -> his clock when first seen
var _clock := 0.0
var _lids := 0.0
var _rng := RandomNumberGenerator.new()
## A point a deed has him watching (his work: the bar under the cloth he's wiping), renewed every
## tick it's wanted (`attend_to`); a start and a fight still take his eyes off it.
## A laugh or a grin on him, 0-1 (set each tick by whoever has him laughing: CivilianBrain's bits;
## it fades by itself): his eyes creased, his brows a little up.
var mirth := 0.0
var _attend := Vector3.INF
var _attend_frame := -10
var _attend_over := false  ## ... even in a fight or a start (a man looking at his own wound)


func _ready() -> void:
	set_physics_process(true)  # its switch (PeopleTick ticks it while on)
	if tuning == null:
		tuning = load("res://config/face_life.tres")
	if body == null and get_parent() is HumanBody:
		body = get_parent()
	_rng.seed = hash(["face_life", body.rng_seed if body else 0])
	if gaze == null:
		gaze = FaceGaze.new()
		gaze.name = "Gaze"
		gaze.body = body
		gaze.auto = false
		gaze.rng_seed = hash(["gaze", body.rng_seed if body else 0])
		add_child(gaze)
	_find_faces()
	if body and PeopleBodies.is_metahuman(body.body_model):
		_catch = EyeCatch.new()
		_catch.tuning = tuning
		_light = FaceLight.new()
		_light.tuning = tuning
	_pick_in = _rng.randf_range(0.0, tuning.pick_every)
	_point = _ahead(Vector2.ZERO)
	Events.exploded.connect(_on_exploded)
	Events.near_miss.connect(_on_near_miss)
	Events.spoke.connect(_on_spoke)
	Events.overheard.connect(_on_overheard)


## Ticked by PeopleTick after his body, in his order (HumanBody.add_ticker); the engine calls no
## _physics_process here, and physics processing on is its switch, as before.
func _enter_tree() -> void:
	var man := get_parent() as HumanBody
	if man:
		man.add_ticker(self)


func _exit_tree() -> void:
	var man := get_parent() as HumanBody
	if man:
		man.remove_ticker(self)
	_dark()


## No light of his own now (far off, dead, out of the world): the glint, the fill and the rim.
func _dark() -> void:
	if _catch:
		_catch.rest()
		_light.rest()


func tick(delta: float) -> void:
	if auto and enabled:
		var t := Prof.start()
		step(delta)
		Prof.stop(&"faces", t)  # (People: the faces' timer; untimed till #1323, it was in "else")


## Does he have a face to drive (a talking model's look shapes)?
func has_face() -> bool:
	return gaze != null and gaze.has_face()


func _find_faces() -> void:
	_faces.clear()
	_index.clear()
	if body == null:
		return
	for c in body.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var am := mi.mesh as ArrayMesh
		if am == null or am.get_blend_shape_count() == 0:
			continue
		var ids := []
		for s: StringName in EXPRESSIONS:
			ids.append(mi.find_blend_shape_by_name(s))
		_faces.append(mi)
		_index.append(ids)
	_drive = FaceGaze.drive_of(_faces, _index, EXPRESSIONS.size())
	_sent.resize(EXPRESSIONS.size())
	_sent.fill(-1.0)


func step(delta: float) -> void:
	if body == null or not has_face() or not body.parts.has(&"head"):
		return
	_clock += delta
	var p := body.physiology
	if not p.alive or not p.is_conscious():
		# Dead, his lids settle part shut and his eyes stop; out cold, they close.
		gaze.active = false
		gaze.blink_rate = 0.0
		var lids := tuning.dead_lids if not p.alive else tuning.out_lids
		_lids = move_toward(_lids, lids, delta / maxf(tuning.lids_time, 0.01))
		gaze.lids = _lids
		_express([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], delta)
		gaze.step(delta)
		_dark()   # his eyes dull
		return
	_lids = move_toward(_lids, 0.0, delta / maxf(tuning.lids_time, 0.01))
	gaze.lids = _lids
	gaze.active = true
	if not _near():
		_dark()
		return
	_hook_senses()
	var fear := clampf(float(_brain.get("fear")) if _brain != null and "fear" in _brain else 0.0, 0.0, 1.0)
	_hold -= delta
	_startled -= delta
	_startle = maxf(_startle - delta / maxf(tuning.startle_fade, 0.01), 0.0)
	if is_instance_valid(_who):
		_looked[_who] = float(_looked.get(_who, 0.0)) + delta
	for w: Variant in _looked.keys():
		if is_instance_valid(w) and w != _who:
			_looked[w] = maxf(float(_looked[w]) - delta * 0.5, 0.0)
	_pick_in -= delta
	if _pick_in <= 0.0:
		_pick_in = tuning.pick_every
		_pick(fear)
	if not is_instance_valid(_who):
		_who = null   # (gone: he looks at the point he had till his next pick)
	if attending() and (_attend_over or _startled <= 0.0 and not _fighting()):
		_who = null   # at his work: his eyes on it
		_point = _attend
	if _who == null or not is_instance_valid(_whom):
		_whom = null
	gaze.target = _who
	gaze.target_point = _point
	gaze.on_face = _whom != null
	gaze.face_talking = _whom != null and talking(_whom)
	_breathe(delta)
	var aiming := body.pose == &"aim" or body.pose == &"crouch_aim" or body.pose == &"prone_aim"
	gaze.head = not aiming
	gaze.blink_rate = lerpf(1.0, tuning.fear_blink, fear)
	var hurt := clampf(p.felt_pain() / maxf(p.tuning.pain_faint, 0.01), 0.0, 1.0) * tuning.pain_grimace
	var up := maxf(tuning.startle_brows * _startle, tuning.fear_brows * fear) * (1.0 - hurt)
	up = maxf(up, 0.25 * mirth * (1.0 - hurt))
	var goal := [up, hurt, maxf(maxf(hurt * 0.7, tuning.aim_squint if aiming else 0.0), 0.8 * mirth), hurt,
			0.85 * mirth * (1.0 - hurt), 0.0, 0.0]
	if toned():
		# A line's tone over his own face: each shape the larger of the two (pain still shows through).
		for i in EXPRESSIONS.size():
			goal[i] = maxf(float(goal[i]), float(_tone.get(EXPRESSIONS[i], 0.0)) * (1.0 - hurt * 0.5))
	_express(goal, delta)
	_express_extra(delta)
	mirth = maxf(mirth - delta * 3.0, 0.0)
	gaze.step(delta)
	if _catch:
		var cam := _camera()
		if cam:
			var eyes := gaze.eyes_at()
			if cam.global_basis.z.dot(eyes - cam.global_position) < 0.0:
				var front := -(body.parts[&"head"] as Node3D).global_basis.z.normalized()
				_catch.step(body, eyes, front, cam.global_position, delta)
				_light.step(body, eyes, front, cam.global_position, delta)
			else:
				_dark()   # behind the camera he's not drawn: no light to look for


func _express(goal: Array, delta: float) -> void:
	var k := 1.0 - exp(-delta / maxf(tuning.ease_time, 0.001))
	_resend_in -= delta
	if _resend_in <= 0.0:
		_resend_in = FaceGaze.RESEND
		_sent.fill(-1.0)
	for i in _w.size():
		_w[i] = lerpf(_w[i], goal[i], k)
		FaceGaze.send(_drive[i], _sent, i, clampf(_w[i], 0.0, 1.0))
	if body and body.has_wrinkles():
		var w := expression()
		w.merge(_extra_w)
		body.set_wrinkles(w)


## A line's tone on his face this tick (shape -> 0..1; see `_tone`). Call it every tick it's wanted.
func set_tone(shapes: Dictionary) -> void:
	_tone = shapes
	_tone_frame = Engine.get_physics_frames()


func toned() -> bool:
	return Engine.get_physics_frames() - _tone_frame <= 2


## The tone's shapes the face hasn't among EXPRESSIONS (the MetaHuman's, #692), where his mesh has them.
func _express_extra(delta: float) -> void:
	var want := _tone if toned() else {}
	if want.is_empty() and _extra_w.is_empty():
		return
	var k := 1.0 - exp(-delta / maxf(tuning.ease_time, 0.001))
	for n: Variant in want:
		if not EXPRESSIONS.has(n) and not _extra.has(n):
			var found := []
			for f in _faces.size():
				var i := _faces[f].find_blend_shape_by_name(StringName(n))
				if i >= 0:
					found.append([f, i])
			_extra[n] = found
	for n: Variant in _extra:
		var w := lerpf(float(_extra_w.get(n, 0.0)), float(want.get(n, 0.0)), k)
		for fi: Array in _extra[n]:
			_faces[int(fi[0])].set_blend_shape_value(int(fi[1]), clampf(w, 0.0, 1.0))
		if w < 0.001 and not want.has(n):
			_extra_w.erase(n)
		else:
			_extra_w[n] = w


## The expressions' weights now (EXPRESSIONS: brows_up, brows_down, squint, scowl, smile, smile_l, smile_r).
func expression() -> Dictionary:
	var out := {}
	for i in EXPRESSIONS.size():
		out[EXPRESSIONS[i]] = _w[i]
	return out


## His eyes on `point` this tick, for whatever he's doing (WipeBar: the cloth under his hand). Call
## it every tick he's to keep watching it; stop, and his eyes are his own again. `over_all`: even in
## a fight and just started (OutlawBrain's wince: his eyes on his wound).
func attend_to(point: Vector3, over_all := false) -> void:
	_attend = point
	_attend_frame = Engine.get_physics_frames()
	_attend_over = over_all


func attending() -> bool:
	return Engine.get_physics_frames() - _attend_frame <= 2


## Whom he's looking at (null: a point, `looking_at_point()`).
func looking_at() -> Node3D:
	return _who


func looking_at_point() -> Vector3:
	return _who.global_position if _who != null and is_instance_valid(_who) else _point


func _camera() -> Node3D:
	if camera == null and is_inside_tree():
		return get_viewport().get_camera_3d()
	return camera


func _near() -> bool:
	var cam := _camera()
	return cam == null or cam.global_position.distance_to(body.global_position) <= tuning.near_camera


func _hook_senses() -> void:
	if _brain == null:
		_brain = body.get_node_or_null(^"Brain")
	if _senses == null and _brain != null and _brain.get("senses") is Senses:
		_senses = _brain.get("senses")
		_senses.heard.connect(_on_heard)


func _pick(fear: float) -> void:
	# Fighting: on his man (the brain's target), whatever else.
	var foe: Variant = _brain.get("target") if _brain != null and "target" in _brain else null
	if is_instance_valid(foe) and foe is Node3D and _fighting():
		_look_at(foe)
		_hold = 0.5
		return
	if _startled > 0.0 or _hold > 0.0:
		return
	for d: Dictionary in [_looked, _first, _said, _aside]:
		for w: Variant in d.keys():
			if not is_instance_valid(w):
				d.erase(w)
	var best: Node3D = null
	var best_score := -INF
	# Whoever he sees, and whoever he hears talking near him (behind him too: he turns to a voice).
	var about := {}
	if _senses != null:
		for who: Variant in _senses.known.keys():
			if is_instance_valid(who) and _senses.sees(who):
				about[who] = true
	for who: Variant in _said.keys():
		if _clock < float(_said[who]):
			about[who] = true
		else:
			_said.erase(who)
	for who: Variant in about:
		if not (who is Node3D) or who == body or not (who as Node3D).is_inside_tree():
			continue   # (a man given back to wait is out of the world, #1167)
		var n := who as Node3D
		if n is HumanBody and not (n as HumanBody).physiology.alive:
			continue
		if not _first.has(n):
			_first[n] = _clock
		var d := n.global_position.distance_to(body.global_position)
		var talks := talking(n) and d <= tuning.talker_range
		if d > tuning.interest_range or not (talks or (_senses != null and _senses.sees(n))):
			continue
		var score := (tuning.interest_range - d) / tuning.interest_range * 2.0
		if n.is_in_group(&"player"):
			score += tuning.player_bonus
		if _clock - float(_first[n]) < 2.0:
			score += tuning.new_bonus
		if _moving(n):
			score += tuning.moving_bonus
		if talks:
			# (Nearer voices pull harder: the card table's talk across the room doesn't take a barkeep's eyes
			# off the man at his bar; a word said to another man pulls less than one said to the room.)
			score += tuning.talker_bonus * (1.0 - d / tuning.talker_range) * (tuning.talker_aside if _aside.get(n, false) else 1.0)
		score -= tuning.bored_per_second * float(_looked.get(n, 0.0)) * (tuning.talker_bored if talks else 1.0)
		score += _rng.randf() * 0.5
		if score > best_score:
			best_score = score
			best = n
	var hold := _rng.randf_range(tuning.hold.x, tuning.hold.y) * lerpf(1.0, tuning.fear_hold, fear)
	# Nobody worth it now (he's looked his fill), or a glance off at nothing as a hold ends.
	# (Argyle & Cook, Gaze and Mutual Gaze, 1976: a listener looks at the speaker most of the time, about
	# three quarters; the speaker at his listener well under half.)
	var away := tuning.glance_away
	if best != null and talking(best):
		away *= tuning.listening_glance
	elif talking(body):
		away *= tuning.speaking_glance
	var glancing := best != null and (best_score < tuning.nothing_score + _rng.randf() * 0.5
			or (_who != null and _rng.randf() < away))
	if best == null or glancing:
		_who = null
		var spread := 1.0 + fear
		_point = _ahead(Vector2(_rng.randf_range(-1, 1) * tuning.wander_yaw * spread,
				_rng.randf_range(-1, 1) * tuning.wander_pitch))
		_hold = _rng.randf_range(tuning.glance.x, tuning.glance.y) if glancing \
				else _rng.randf_range(tuning.wander_every.x, tuning.wander_every.y) * lerpf(1.0, tuning.fear_hold, fear)
		return
	_look_at(best)
	_hold = hold


func _fighting() -> bool:
	if not is_instance_valid(_brain):
		_brain = null   # (his mind taken away under him: a body laid out, a man handed to a scene)
		return false
	if _brain is OutlawBrain:
		var m: int = (_brain as OutlawBrain).mood
		return m == OutlawBrain.Mood.FIGHTING or m == OutlawBrain.Mood.RELOADING
	return false


func _moving(n: Node3D) -> bool:
	if n is CharacterBody3D:
		return (n as CharacterBody3D).velocity.length() > 0.5
	if n is HumanBody:
		return (n as HumanBody).pose == &"walk" or (n as HumanBody).pose == &"run"
	return false


func _look_at(n: Node3D) -> void:
	_who = _face_of(n)
	_whom = n if (n is HumanBody or n is Player or n is Camera3D) else null   # (a camera: your eyes)


## Is `who` saying a line now (as he heard it begin: Events.spoke, overheard)?
func talking(who: Node) -> bool:
	return _clock < float(_said.get(who, -INF))


## His breath in his face (#2127 step 4), in step with his chest (HumanBody.breath_now): his head lifts a
## little as he breathes in, more the harder he breathes; breathing hard (shock, a lung holed) his mouth
## parts with each breath in, on a face that has the mouth's shapes (FaceSpeech's; T1 has none yet).
func _breathe(delta: float) -> void:
	var b := body.breath_now()
	var hard := clampf(b.y - 1.0, 0.0, tuning.breath_hard_most)
	gaze.breath = b.x * tuning.breath_head * (1.0 + hard)
	if _speech == null:
		_speech = body.get_node_or_null(^"FaceSpeech") as FaceSpeech
	if _speech != null:
		var part := hard * (0.5 + 0.5 * b.x)
		_speech.rest_part = Vector2(tuning.breath_jaw, tuning.breath_lips) * part


## What to look at on someone: his head (a man's head part; the player's camera, his eyes).
func _face_of(n: Node3D) -> Node3D:
	if n is HumanBody and (n as HumanBody).parts.has(&"head"):
		return (n as HumanBody).parts[&"head"]
	if n is Player:
		return (n as Player).camera
	return n


## A point 5 m out from his eyes, `deg` (left +, up +) off where his body faces.
func _ahead(deg: Vector2) -> Vector3:
	if body == null:
		return Vector3.ZERO
	var y := deg_to_rad(deg.x)
	var x := deg_to_rad(deg.y)
	var d := Vector3(-sin(y) * cos(x), sin(x), -cos(y) * cos(x))
	var eye := body.global_position + Vector3.UP * 1.62
	if body.parts.has(&"head"):
		eye = (body.parts[&"head"] as Node3D).global_position
	return eye + body.global_transform.basis * d * 5.0


func _start(at: Vector3, who: Node) -> void:
	_startle = 1.0
	gaze.blink()
	if is_instance_valid(who) and who is Node3D and who != body:
		_look_at(who)
	else:
		_who = null
		_point = at + Vector3.UP * 1.2
	_startled = _rng.randf_range(tuning.startle_look.x, tuning.startle_look.y)
	_hold = _startled


func _awake() -> bool:
	# (In the world: a rider waiting to come in, TownLife's, hears the town's events out of it.)
	return enabled and body != null and is_instance_valid(body) and body.is_inside_tree() and body.physiology.is_conscious()


func _on_heard(at: Vector3, kind: StringName, who: Node) -> void:
	if not _awake() or (_brain != null and _fighting()):
		return
	if kind in STARTLING and at.distance_to(body.global_position) <= tuning.startle_range:
		_start(at, who)
	elif _hold <= 0.0 and _startled <= 0.0:
		# A quieter sound: a look that way, no start.
		if is_instance_valid(who) and who is Node3D and who != body:
			_look_at(who)
		else:
			_who = null
			_point = at + Vector3.UP * 1.0
		_hold = _rng.randf_range(tuning.glance.x, tuning.glance.y)


func _on_exploded(at: Vector3, _kg: float) -> void:
	if _awake() and at.distance_to(body.global_position) <= tuning.startle_range * 2.0:
		_start(at, null)


func _on_near_miss(person: Node, shooter: Node, _distance: float, at: Vector3, _speed: float, _tumbling: bool) -> void:
	if person == body and _awake():
		_start(at, shooter)


func _on_spoke(speaker: Node, text: String) -> void:
	_hears(speaker, text)


func _on_overheard(speaker: Node, text: String, _info: Dictionary) -> void:
	_hears(speaker, text, true)


## Someone begins a line: he knows they're talking for as long as it takes to say, and, said to the room
## from close by (`talker_turn_range`), his eyes are free to go to them in a moment (a start, a fight and
## his own hold on a foe aside).
func _hears(speaker: Node, text: String, aside := false) -> void:
	if not (speaker is Node3D) or not _awake():
		return
	_said[speaker] = _clock + Speech.seconds_of(text)
	_aside[speaker] = aside
	# (Only a voice close by breaks the look he's holding; one further off waits for his next look.)
	if speaker == body or aside or _startled > 0.0 or _fighting() \
			or (speaker as Node3D).global_position.distance_to(body.global_position) > tuning.talker_turn_range:
		return
	var soon := _rng.randf_range(tuning.talker_turn.x, tuning.talker_turn.y)
	_hold = minf(_hold, soon)
	_pick_in = minf(_pick_in, soon + 0.001)
