class_name SheriffOnRoad
extends Act
## The sheriff on the road (docs/missions/the-sheriff.md; issue #746): the first mission, rough, in
## the valley. Re-timed (#1869): ten in the morning at Harlan's homestead, supply day, a few small
## things to do (the basin, his army trunk, the coffee: `home`); as he sets out down his track a shot
## down the East Road, a real report placed in the world (`_fire_shot`: GameAudio, Events.noise, so
## the look key turns you to it), and the sheriff, standing by his horse where the track meets the
## road, is down gut-shot at `opening_site`, conscious, frightened, the shooter gone. The track is the
## only road to town (valley.json, #1869), so the way to town is the way to him.
## Help him or leave him by a nod or a shake of the head (HeadGesture on your view); press on the
## wound (E held: your hand slows his bleed while it's there; pack_s of it and the wound's packed and
## bound, Physiology.apply_pressure); E by his horse and you take him in: a typed card (leading a
## horse isn't built) with the walk's minutes run on his body; a stand-in doctor takes him at his
## greybox. Or walk off and leave him: a typed card, a freighter finds him later. Either way the
## first story fact: `sheriff.care` (good / poor / left him), with his blood loss
## (`sheriff.blood_loss`) for day 2's last words (no-law). Data: config/moments/the_sheriff.json.
## Stand-ins: the men (the Studio's sean_s3 as the sheriff, doctor_s2), typed lines, the card for
## the walk in, no rifle on his saddle.

## What `sheriff.care` can be (docs/missions/DECISIONS.md).
const GOOD := "good"
const POOR := "poor"
const LEFT := "left him"

var valley: ValleyWorld
var sheriff: HumanBody
var doctor: HumanBody
var horse: Horse
## His body (kept across the card: the same Physiology runs on through the walk in).
var phys: Physiology
var site := Vector3.ZERO
var gesture := HeadGesture.new()
## The slow nod (a deliberate one, a swing a second or two apart): read as well as the plain one
## (#1081). Only the nod: a slow shake is looking round.
var slow_gesture := HeadGesture.new()

## What you've done.
var found := false  ## been within found_m of him
var hailed := false
var asked := false
var answer := ""  ## "", "nod" or "shake" (the last one)
var shook := false  ## shook your head at him at any time, whatever you did after (day 2's "Second time")
var pressed_s := 0.0  ## seconds of your hand on the wound, all told
var pressing := false
var packed := false
var taken := false  ## up on his horse and into town
var shot := false  ## the shot's gone off (#1869: before it he's standing on the road by his horse)
var shot_t := -1.0
var shot_at := Vector3.ZERO  ## where it was fired from
## The morning's jobs done (#1869): chore id -> true.
var chores := {}
var left_him := false
var care := ""
var loss_at_doctor := -1.0
var trip_s := 0.0
var trip_m := 0.0
## Carried to the doctor's over your shoulder (PlayerCarry) and knocked (PlayerKnock): the knocks
## there with him by the door, and whether the doctor came out to him (not the card's way in).
var knocks := 0
var carried_in := false

var _wound_beat := -1.0  # when the nod's line was said (the red shirt follows)
var _said_shot_by := false
var _say_t := 0.0  # when he last said anything
var _ask_t := 0.0
var _retry_hold := 0.0
var _closer_t := -9.0
var _hail_t := -9.0
var _wounds_seen: Array = []  # his wounds as they were on the road (drawn again at the doctor's)
var _end_t := -1.0
## When the sheriff asked you from the cot (#1850, #1874 C).
var _asked_t := -INF
var _knock_t := 0.0
## The direction pass (#1874): his calls for help heard down the road (1.2), how many; the cot's line
## said (1.8: tonight's meeting); carried, when you last got nearer town (1.6: "West, Harlan").
var far_calls := 0
var _far_next := -1.0
var _in_said := 0
var _west_best := INF
var _west_t := 0.0
var _said_picked_up := false
var _e_down := 0.0  # how long E's been held
var _e_on_wound := false  # this press of E began looking at his wound (#1845): it's the wound's
var _carried_next := 0.0
var _talk_rng := RandomNumberGenerator.new()
## Cards and the doctor's beats this many times as long (opts `pace`: the tests run them quicker).
var pace := 1.0


func begin() -> void:
	valley = street as ValleyWorld
	pace = float(opts.get("pace", 1.0))
	read_pace = pace
	again_pace = pace
	set_hour()
	if clock() and bool(data.get("clock_runs", true)):
		# The morning goes on while you're at it, slower than the day's own rate (Sean, #1082: getting
		# him in takes about an hour, not the morning); the day's rate again once it's over (_end).
		clock().set_time_scale(clock_scale())
	StoryState.clear("sheriff.")
	StoryState.mark_checkpoint()  # its restart starts from the story as it is now (#864)
	# The morning's begun, at its hour (#1869: the notebook's supply day waits for it; the critic's run
	# had it written at the clock's noon before this set ten).
	fact("sheriff.morning", true)
	site = _site_point()
	_place_player()
	sheriff = _man(data.sheriff, site, site + _east() * 3.0)  # (facing the stranger who rode up)
	phys = sheriff.physiology
	horse = _horse()
	_horse_place()
	# The morning at home till the shot (#1869); `shot_now` (the bridge, a test): straight to it.
	state = &"wounding" if bool(opts.get("shot_now", false)) else &"home"
	add_to_group(&"claims_use")
	var sg: Dictionary = data.get("slow_nod", {})
	slow_gesture.swing_deg = float(sg.get("swing_deg", 4.0))
	slow_gesture.window_s = float(sg.get("window_s", 8.0))
	_talk_rng.seed = int((data.sheriff as Dictionary).get("seed", 746))
	if valley and valley.folk and not valley.folk.knocked.is_connected(_on_knocked):
		valley.folk.knocked.connect(_on_knocked)
	_note("begin")


## The valley's places (ValleyMarkers), not the old town's.
func places() -> Waypoints:
	return valley.places() if valley else super()


func _layout() -> ValleyLayout:
	return valley.layout if valley and valley.layout else ValleyLayout.main()


## The ground (the greybox's walks where there are some) at x, z.
func _ground(x: float, z: float) -> float:
	if valley and valley.markers:
		return valley.markers.surface(x, z)
	return ValleyTerrain.main().height(x, z)


func _on_ground(c: Vector2) -> Vector3:
	return Vector3(c.x, _ground(c.x, c.y), c.y)


# --- Setting it up --------------------------------------------------------------------------------

## You at Harlan's place (#1869: at the basin on his porch, looking out over the yard; else in the
## yard facing down his track).
func _place_player() -> void:
	var p := player()
	if p == null:
		return
	var spot := home_spot(String((data.get("home", {}) as Dictionary).get("start_at", "")))
	if not spot.is_empty():
		var at: Vector3 = spot.at
		var la: Vector3 = spot.look
		var look := Vector3(at.x - la.x, 0.0, at.z - la.z).normalized()  # (its look is the basin: your back to it, the yard before you)
		p.global_transform = Transform3D(Basis(Vector3.UP, atan2(-look.x, -look.z)), at + Vector3.UP * 0.05)
		p.velocity = Vector3.ZERO
		p.add_look(Vector2(0.0, -p.get_pitch_degrees()), false)
		return
	var l := _layout()
	var home := l.place_at(String(data.get("start", "harlan_homestead")))
	var path := l.road_line(String(data.get("start_toward", "harlan_ford_path")))
	var to := path[1] if path.size() > 1 else home + Vector2(0, -10)
	var dir := (to - home).normalized()
	var at := home + dir * 6.0
	var heading := rad_to_deg(atan2(dir.x, -dir.y))
	p.global_transform = Transform3D(Basis(Vector3.UP, ValleyWorld.yaw_of(heading)), _on_ground(at) + Vector3.UP * 0.05)
	p.velocity = Vector3.ZERO
	p.add_look(Vector2(0.0, -p.get_pitch_degrees()), false)  # level (a restart kept the last look)


# --- The morning at home and the shot (#1869) -------------------------------------------------------

## A use point of Harlan's cabin (config/buildings/harlan_cabin.json `use_points`) in the world:
## {at: where he stands, look: what he faces}; {} if the cabin isn't built (the old town, a test).
func home_spot(id: String) -> Dictionary:
	if id == "" or valley == null or not (valley.get(&"homesteads") is Dictionary):
		return {}
	var h: Node = (valley.homesteads as Dictionary).get(String(data.get("start", "harlan_homestead")))
	if h == null or not is_instance_valid(h) or not (h.get(&"buildings") is Dictionary):
		return {}
	var b: Node3D = (h.buildings as Dictionary).get("cabin")
	if b == null or not is_instance_valid(b) or not b.is_inside_tree():
		return {}
	var room: Node3D = b.get(&"_furnish") if b.get(&"_furnish") is Node3D else b
	for u: Dictionary in (b.get(&"spec") as Dictionary).get("use_points", []):
		if String(u.get("id", "")) != id or not u.has("at"):
			continue
		var at: Array = u.at
		var lk: Array = u.get("look", [at[0], float(at[2]) - 1.0])
		return {"at": room.to_global(Vector3(at[0], at[1], at[2])), "look": room.to_global(Vector3(lk[0], at[1], lk[1]))}
	return {}


## Till the shot: the morning's jobs (E by each, once), and the shot as you set out.
var _home_e := false

func _home_step() -> void:
	var p := player()
	if p == null:
		return
	var hd: Dictionary = data.get("home", {})
	var c := _chore_by(p)
	var e := Input.is_action_pressed(&"interact")
	if not c.is_empty():
		if e and not _home_e:
			_do_chore(c)
		elif not e:
			_hint(String(c.get("hint", "E")), 0.3)
	_home_e = e
	if t <= 0.1:
		return  # (his body built first)
	var home := _layout().place_at(String(data.get("start", "harlan_homestead")))
	var away := Vector2(p.global_position.x, p.global_position.z).distance_to(home)
	if _flat(p.global_position, site) <= float(hd.get("shot_m", 290.0)) or away >= float(hd.get("away_m", 80.0)) \
			or t >= float(hd.get("home_s", 300.0)):
		_fire_shot()


## The chore you're by (not yet done), {} none.
func _chore_by(p: Player) -> Dictionary:
	var hd: Dictionary = data.get("home", {})
	var reach := float(hd.get("reach_m", 1.6))
	for c: Dictionary in hd.get("chores", []):
		if chores.has(String(c.id)):
			continue
		var spot := home_spot(String(c.id))
		if spot.is_empty():
			continue
		var at: Vector3 = spot.at
		if _flat(p.global_position, at) <= reach and absf(p.global_position.y - at.y) < 1.2:
			return c
	return {}


func _do_chore(c: Dictionary) -> void:
	chores[String(c.id)] = true
	var text := String(c.get("line", ""))
	prompt(text, Cues.read_s(text))
	_note("chore: " + String(c.id))


## The shot (#1869): a real report from the stranger in the saddle up the road east of him, heard as
## any shot is (GameAudio's report and its roll, Events.noise at a gunshot's reach: the look key and
## anyone near take it), and the ball in the sheriff's belly; he's down, the stranger gone.
func _fire_shot() -> void:
	if shot:
		return
	shot = true
	shot_t = t
	var sd: Dictionary = data.get("shot", {})
	shot_at = site + _east() * float(sd.get("from_m", 5.0)) + Vector3.UP * float(sd.get("up_m", 2.3))
	GameAudio.gunshot(street, shot_at)
	Events.noise.emit(shot_at, DeedWatch.GUNSHOT, &"gunshot", null)
	if sheriff != null and is_instance_valid(sheriff):
		_wound_him()
	fact("sheriff.shot", true)
	state = &"road"
	_note("the shot")
	var p := player()
	if p:
		Cues.tell(p, "shot", "text", clock())


## Along the East Road at the site, away from town (the way the stranger came and went).
func _east() -> Vector3:
	var along := _road_dir()
	return along if along.x >= 0.0 else -along


## The opening on a straight run, in game hours from its start to the doctor's (#1869: about noon):
## the morning (`home.straight_s`), the walk down the track to him (`speeds.player_walk`), the
## minutes with him (`straight.with_him_s`), the carry in (`straight.carry_mps`) and the doctor's
## take-in (`straight.doctor_s`), all at the opening's clock (`clock_scale`).
static func straight_run_hours(d: Dictionary, track_m: float, road_m: float, walk_mps: float, game_hour_s: float) -> float:
	var hd: Dictionary = d.get("home", {})
	var sr: Dictionary = d.get("straight", {})
	var secs := float(hd.get("straight_s", 60.0)) + track_m / walk_mps + float(sr.get("with_him_s", 90.0)) \
			+ road_m / float(sr.get("carry_mps", 1.2)) + float(sr.get("doctor_s", 90.0))
	return secs * float(d.get("clock_scale", 0.25)) / game_hour_s


## "Ride there" before the shot (#1869: the critic's horse said "something here to see through" with
## nothing yet happened): the walk's the way in today; after it, the act's own word.
func ride_refusal() -> String:
	if state == &"home":
		return String((data.get("home", {}) as Dictionary).get("ride_no", "You'll walk in today."))
	return super()


## The East Road's way at the site (unit, in x/z as a Vector3).
func _road_dir() -> Vector3:
	var line := _layout().road_line("east_road")
	var c := _layout().place_at(String(data.get("site", "opening_site")))
	var best := 0
	var bd := INF
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(c, line[i], line[i + 1])
		if q.distance_to(c) < bd:
			bd = q.distance_to(c)
			best = i
	var d := (line[best + 1] - line[best]).normalized() if line.size() > 1 else Vector2(1, 0)
	return Vector3(d.x, 0.0, d.y)


## Where he lies: the site, a little off the road's middle on the far side from the ford path.
func _site_point() -> Vector3:
	var c := _layout().place_at(String(data.get("site", "opening_site")))
	var along := _road_dir()
	var side := Vector3(-along.z, 0.0, along.x)  # the road's right
	if side.z > 0.0:
		side = -side  # the north side: the ford path comes up from the south
	var p := Vector2(c.x, c.y) + Vector2(side.x, side.z) * float((data.sheriff as Dictionary).get("off_road_m", 1.5))
	return _on_ground(p)


func _man(d: Dictionary, at: Vector3, faces: Vector3) -> HumanBody:
	var m := HumanBody.new()
	m.body_model = StringName(d.get("model", "outlaw"))
	m.person_id = StringName(d.get("id", "man"))
	m.name = String(d.get("name", String(m.person_id)))
	m.rng_seed = int(d.get("seed", 1))
	m.has_gun = false
	m.set_meta(&"answered_by", self)  # (the town doesn't run for Doc over him: this scene has him, FetchHelp.answered)
	m.enter(street, at, HumanBody.yaw_toward(at, faces))
	return m


## His horse, standing off the road with its reins down (on the ground before him).
func _horse() -> Horse:
	if not Horse.available():
		return null
	var hd: Dictionary = data.get("horse", {})
	var along := _road_dir()
	var side := Vector3(-along.z, 0.0, along.x)
	if side.z > 0.0:
		side = -side
	var at := site + side * float(hd.get("off_m", 8.0)) + along * float(hd.get("along_m", 4.0))
	at = _on_ground(Vector2(at.x, at.z))
	var h := Horse.new()
	h.name = "SheriffsHorse"
	h.set_meta(&"not_to_ride", true)  # (#1630: E at him is the scene's, not RideThere's "E: ride somewhere")
	street.add_child(h)
	_stand_horse(h, at, -along)
	return h


## His horse as a place (`sheriffs_horse`, beside him on the road's side, joined to the site), so
## the bridge's `walk` finds him.
func _horse_place() -> void:
	if horse == null or valley == null or valley.markers == null:
		return
	var w := places()
	var by := horse.global_position + (site - horse.global_position).normalized() * 1.6
	w.add(&"sheriffs_horse", _on_ground(Vector2(by.x, by.z)) + Vector3.UP * 0.05)
	var from := StringName(data.get("site", "opening_site"))
	if w.has(from):
		valley.markers.join(from, &"sheriffs_horse")


## A horse at `at` with his head toward `facing`, his reins hanging to the ground before him.
func _stand_horse(h: Horse, at: Vector3, facing: Vector3) -> void:
	# Model space: his head at -X.
	h.global_transform = Transform3D(Basis(Vector3.UP, atan2(facing.z, -facing.x)), at)
	var nose := at + facing.normalized() * 1.6
	h.tie_to(Vector3(nose.x, _ground(nose.x, nose.z) + 0.02, nose.z))


## The ball in his belly (for the hole, the blood on his shirt), then his body as the data has it:
## the gut holed, what he's lost lying there, the wall's weeping bleed and the slow one inside.
## Down where he is, conscious.
func _wound_him() -> void:
	var w: Dictionary = data.get("wound", {})
	var part := sheriff.parts.get(&"abdomen") as Node3D
	if part:
		var dir := (part.global_basis * Vector3.BACK).normalized()
		var at := part.global_transform * Vector3(0.07, -0.03, -0.3)
		sheriff.take_bullet(part, at, dir, 160.0, 0.0057, 0.0165, 4.0)
	sheriff.go_limp()
	sheriff.keep_down = true  # (#1869: fresh-shot, he's lost little; nothing gets a gut-shot man up and walking)
	shape_wound(phys, w)
	if not sheriff.wounds.is_empty():
		(sheriff.wounds[-1] as Dictionary).bleeds = [0]


## His body as the data's wound has it (whatever the ball did): pure, for the tests.
static func shape_wound(p: Physiology, w: Dictionary) -> void:
	p.bleeds.clear()
	p.cut.clear()
	p.broken.clear()
	p.torn.clear()
	p.muscle_damage.clear()
	p.lung_damage.clear()
	p.airway_blood = false
	p.brain_dead = false
	p.torn[&"small_intestine"] = true
	p.gut_seconds = float(w.get("shot_ago_s", 225.0))
	var outer: Dictionary = w.get("outer", {})
	var inner: Dictionary = w.get("inner", {})
	p.bleeds.append({"id": 0, "source": &"flesh", "kind": &"vein", "segment": &"abdomen",
			"rate": float(outer.get("rate", 2.4)), "clots": false, "clot": 1.0, "pressure": false,
			"tourniquet": false, "lost": 0.0, "limit": float(outer.get("limit_ml", 1350.0))})
	p.bleeds.append({"id": 1, "source": &"small_intestine", "kind": &"internal", "segment": &"abdomen",
			"rate": float(inner.get("rate", 0.2)), "clots": false, "clot": 1.0, "pressure": false,
			"tourniquet": false, "lost": 0.0, "limit": float(inner.get("limit_ml", 300.0))})
	p.blood_ml = p.tuning.blood_ml - float(w.get("lost_before_ml", 450.0))
	p.wound_pain = float(w.get("pain", 0.9))
	p.pain = p.wound_pain
	p.adrenaline = 0.15
	p.alive = true


# --- The care, as a rule ---------------------------------------------------------------------------

## `sheriff.care` from what you did: left him if you didn't take him in; good if you packed it and
## he'd lost no more than `good_max` of his blood by the doctor's; poor otherwise.
static func care_for(took_him_in: bool, was_packed: bool, loss: float, good_max: float) -> String:
	if not took_him_in:
		return LEFT
	return GOOD if was_packed and loss <= good_max else POOR


# --- The tick --------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	t += delta
	card_step(delta)
	_retry_step(delta)
	if not done and doctor != null and is_instance_valid(doctor) and not _doc_stand_in:
		var db := doctor.get_node_or_null(^"Brain") as CivilianBrain
		if db:
			db.hush(0.5)  # (his own brain's barks kept off while the scene speaks for him: "Somebody fetch Doc!")
	if done:
		_evening_cue()
		return
	match state:
		&"home":
			_home_step()
		&"wounding":
			if t > 0.1:
				_fire_shot()
		&"road":
			_road_step(delta)
		&"trip":
			if not card_up():
				_at_doctor()
		&"knocked":
			_knocked_step()
		&"doctor":
			_doctor_step()
		&"take_in":
			_take_in_step(delta)
		&"in":
			_in_step()
		&"left":
			if not card_up():
				_end(LEFT)


func _sheriff_at() -> Vector3:
	if sheriff == null or not is_instance_valid(sheriff):
		return site
	var pelvis := sheriff.parts.get(&"pelvis") as Node3D
	return pelvis.global_position if sheriff.limp and pelvis else sheriff.global_position


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _road_step(delta: float) -> void:
	var p := player()
	if p == null or sheriff == null or not is_instance_valid(sheriff):
		return
	if not phys.alive:
		_note("he died on the road")
		_leave(true)
		return
	var dist := _flat(p.global_position, _sheriff_at())
	var dd: Dictionary = data.get("distances", {})
	var band := band_of(phys)
	if not hailed:
		_far_call(p, dist, band)
	if not found and dist < float(dd.get("found_m", 15.0)):
		found = true
		_note("found him")
	if not hailed and dist < float(dd.get("hail_m", 25.0)):
		hailed = true
		_hail_t = t
		_say(line("hail", band))
		# His "Hold it! Who's that?" is a voice placed at him (#1873: a blind player heard it and took
		# five turns to find him): the look key turns you to it if he's off the screen.
		Events.noise.emit(_sheriff_at() + Vector3.UP * 0.4, DeedWatch.SHOUT, &"shout", sheriff)
	var near := dist < float(dd.get("ask_m", 3.5))
	if near and not asked and band != "out" and t - _hail_t > 2.5:
		asked = true
		_ask_t = t
		_say(line("ask", band))
		prompt(String(data.get("ask_prompt", "Nod to help him (look down, up, down), shake your head to leave him (look left, right, left)")), 8.0)
	# Your answer: the view's nod or shake, while you're with him.
	if found and dist < float(dd.get("hail_m", 25.0)):
		var g := gesture.feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), delta)
		var slow := slow_gesture.feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), delta)
		if g == &"" and slow == &"nod":
			g = slow  # (a slow shake is only looking round: not read)
		if g != &"":
			gesture = HeadGesture.new()
			slow_gesture = _slow_gesture()
		# Only a change of answer counts (turning away to leave reads as more shaking).
		if g != &"" and asked and String(g) != answer:
			_answer(String(g), band)
	if asked and answer == "" and near and t - _ask_t > float(data.get("say_gap_s", 14.0)):
		_ask_t = t
		_say(line("ask_again", band))
	if answer == "nod" and not _said_shot_by and t - _wound_beat > 4.0:
		_said_shot_by = true
		_say(line("shot_by", band))
	# Your hand on the wound.
	_press_step(p, delta, band)
	if taken:
		return
	# Said again on a stall (#1874): the wound not pressed after the nod; packed and not got onto his horse.
	_say(again("press", answer == "nod" and pressed_s == 0.0 and not packed and not _have_him(p), band))
	_say(again("horse", packed and not _have_him(p), band))
	if _have_him(p):
		_west_step(p, band)
	_horse_cue(p, dist)
	# Walked off: from found_m out past leave_m.
	if found and dist > float(dd.get("leave_m", 45.0)):
		_say(line("walked_off", band))
		_leave(false)
		return
	if _have_him(p):
		_carried_talk(band)
	elif found and dist < 10.0 and t - _say_t > float(data.get("say_gap_s", 14.0)) * 1.4 and band != "out":
		_say(line("idle", band))


func _answer(g: String, band: String) -> void:
	answer = g
	if g == "shake":
		shook = true
	_note("answer: " + g)
	if g == "nod":
		_wound_beat = t
		_said_shot_by = false
		_say(line("nod", band))
		prompt(String(data.get("nod_prompt", "Hold E on the wound to press it. E by his horse to take him in")) \
				.replace("%d", str(ceili(float((data.get("care", {}) as Dictionary).get("pack_s", 6.0))))), 6.0)  # (the hold's length, #1944)
	else:
		_say(line("shake", band))


func _say(text: String) -> void:
	if text == "" or text == "...":
		return
	_say_t = t
	_line(sheriff, text)
	_note("sheriff: " + text)


# --- What's on screen (#1845) ----------------------------------------------------------------------

## Lines and prompts are said when they happen, each up till it's read (FaceSpeech.read_seconds; a new
## one goes under one still up: PlayerWounds._show). #1845: the sheriff's "That'll hold" went under the
## "Packed and bound" prompt in the same tick, and his "Keep on it" under PlayerCarry's hint.
## `_shown_until`: when what's been said here has been read (the doctor's next line waits for it).
var _shown_until := 0.0


## Someone says it, now; read by `_shown_until`.
func _line(man: Node, text: String) -> void:
	if text == "" or text == "..." or man == null or not is_instance_valid(man):
		return
	speak(man, text)
	_shown_until = maxf(_shown_until, t + FaceSpeech.read_seconds(text) * minf(read_pace, 1.0))
	_note("shown: " + text)


## A prompt, up at least as long as it's read.
func prompt(text: String, seconds := 2.0, hold := false) -> void:
	if text == "":
		return
	super.prompt(text, maxf(seconds, FaceSpeech.read_seconds(text)), hold)
	_note("shown: " + text)


## A key's hint, again and again (kneel by him, E here): only on an empty line, never over what's said.
func _hint(text: String, seconds := 1.5) -> void:
	var p := player()
	if p and p.wounds:
		p.wounds.hint(text, seconds)


## What's been said here has been read (the tests and the doctor's turns).
func said_all() -> bool:
	return t >= _shown_until


## E for this scene: by him (your hand on his wound) or by his horse (taking him in).
func claims_use(p: Player) -> bool:
	if done or p == null:
		return false
	if state == &"home":
		return _chore_by(p) != {}
	if state != &"road":
		return false
	return _by_wound(p) or _by_horse(p)


## His wound within an arm's reach of you kneeling beside him (`press_reach_m`, flat from your body to
## his belly), not over your shoulder.
func _by_wound(p: Player) -> bool:
	if sheriff == null or not is_instance_valid(sheriff) or _have_him(p):
		return false
	var at := _wound_at()
	var reach := float((data.get("care", {}) as Dictionary).get("press_reach_m", 1.5))
	return _flat(p.global_position, at) <= reach and absf(p.global_position.y - at.y) < 1.6


## By his wound and looking at it (#1845: the press read as standing on him, and a tap took him up):
## your view within `press_aim_deg` of his belly. E's then the wound's, held or tapped.
func _looks_at_wound(p: Player) -> bool:
	if not _by_wound(p):
		return false
	if p.camera == null:
		return true
	var eye := p.camera.global_position
	var view := -p.camera.global_basis.z
	var to := _wound_at() - eye
	var aim := float((data.get("care", {}) as Dictionary).get("press_aim_deg", 30.0))
	var off := rad_to_deg(view.angle_to(to))
	# (Nearer his wound than his collar: looking down from standing, the two are a few degrees apart.)
	return to.length() < 0.05 or (off <= aim and off <= rad_to_deg(view.angle_to(PlayerCarry.collar(sheriff) - eye)))


## Where his wound is (his belly).
func _wound_at() -> Vector3:
	var belly := sheriff.parts.get(&"abdomen") as Node3D if sheriff and is_instance_valid(sheriff) else null
	return belly.global_position if belly else _sheriff_at()


func _by_horse(p: Player) -> bool:
	if horse == null or not is_instance_valid(horse):
		return false
	var reach := float((data.get("care", {}) as Dictionary).get("horse_reach_m", 3.0))
	return _flat(p.global_position, horse.global_position) <= reach


var _short_until := 0.0  # (let go too soon: that said, not the plain hint over it)


func _press_step(p: Player, delta: float, band: String) -> void:
	var e := Input.is_action_pressed(&"interact")
	# Over your shoulder your hands are on him, not on his wound (#1081: held E at the doctor's door
	# packed him as you knocked). Kneeling by him and looking at his wound (#1845), E's the wound's:
	# your hand's on it from the moment it's down, held or tapped, and never takes him up (PlayerCarry's
	# tap is claimed); looking elsewhere at him, a tap takes him up and a hold does nothing.
	var have := _have_him(p)
	var aimed := not have and not packed and _looks_at_wound(p)
	if e and _e_down == 0.0:
		_e_on_wound = aimed  # (where the press began decides what it's for)
	_e_down = _e_down + delta if e else 0.0
	var now := e and not have and (_by_wound(p) if pressing else (_e_on_wound and aimed))
	if p.carry and (aimed or now or (e and _e_on_wound)):
		p.carry.claim_e()
	var pack_s := float((data.get("care", {}) as Dictionary).get("pack_s", 6.0))
	if aimed and not e and not pressing and t >= _short_until:
		# (#1944: the playtest held 5 s of 6 and was marked poor: the hold's length said up front)
		_hint(String(data.get("press_hint", "Hold E: press on the wound")).replace("%d", str(ceili(pack_s - pressed_s))), 1.5)
	if now != pressing:
		if pressing and not now and not packed and pressed_s > 0.0:
			_hint(String(data.get("press_short", "Not packed yet: hold E on it %d seconds more")).replace("%d", str(maxi(ceili(pack_s - pressed_s), 1))), 2.5)
			_short_until = t + 2.5
		pressing = now
		if not phys.bleeds.is_empty():
			phys.bleeds[0].hand = now
		_kneel(p, now)
		if now and pressed_s == 0.0:
			_say(line("press", band))
		if now and answer != "nod":
			answer = "nod"  # your hands on his wound are a yes
			_note("answer: nod (pressed the wound)")
	if pressing:
		pressed_s += delta
		_hand_on_wound(p)
		if not packed and pressed_s >= float((data.get("care", {}) as Dictionary).get("pack_s", 6.0)):
			packed = true
			phys.apply_pressure(&"abdomen", true)
			_note("packed and bound")
			_say(line("packed", band))
			prompt("Packed and bound. E by his horse to take him in, or tap E by him to carry him", 4.0)
	_packing_bar(p)
	# By his horse with him down or over your shoulder (#1630: the playtest carried him to it and E there
	# let him down; it was lifting him again by the horse that did it): E puts him across the saddle.
	var tap_s := p.tuning.carry_tap_s if p.tuning else 0.35
	if e and not pressing and (not have or _e_down <= tap_s) and _by_horse(p):
		_take_him_in()
	elif e and not pressing and not have and not packed and _flat(p.global_position, _sheriff_at()) < 5.0 and t - _closer_t > 2.0 \
			and (p.carry == null or p.carry.near_man() != sheriff) and not _by_wound(p):
		_closer_t = t
		_hint("Closer: kneel by him and look at his wound", 1.5)


## Down on a knee by him while your hand's on his wound (#1845), up again after (Player.force_crouch).
func _kneel(p: Player, on: bool) -> void:
	p.kneeling = on
	if on and p.weapon:
		p.weapon.put_away()  # (both hands on him)
	if not on and _hand != null and is_instance_valid(_hand):
		_hand.visible = false


## Your hand on his wound while you press (#1845: "a hand on it"): the painted hand your guns are held
## in (HeldHand), its palm flat on his belly, its fingers along him, under your view.
var _hand: HeldHand


func _hand_on_wound(p: Player) -> void:
	if p.camera == null or not p.is_inside_tree():
		return
	if _hand == null or not is_instance_valid(_hand):
		_hand = HeldHand.new(true)
		_hand.name = "HandOnWound"
		p.camera.add_child(_hand)
		_hand.shoulder = Vector3(0.2, -0.22, 0.1)
		for f: String in HeldHand.FINGERS:
			_hand.grasp(f, 0.12)
	_hand.visible = true
	var at := _wound_at()
	var belly := sheriff.parts.get(&"abdomen") as Node3D
	# Palm (-X in hand space) down onto him, fingers (-Z) across him from your side, the thumb (+Y) toward
	# his head: in the world, then into the camera's space.
	var down := Vector3.DOWN
	var head := (belly.global_basis.y if belly else Vector3.FORWARD)
	head.y = 0.0
	head = head.normalized() if head.length() > 0.01 else Vector3.FORWARD
	var across := at - p.global_position
	across.y = 0.0
	across = across.normalized() if across.length() > 0.01 else -head.cross(Vector3.UP)
	across = (across - head * across.dot(head)).normalized()
	var x := -down
	var z := -across
	var y := z.cross(x).normalized()
	var on := Transform3D(Basis(x, y, z).orthonormalized(), at + Vector3.UP * 0.1 - across * 0.06)
	_hand.global_transform = on


## How far the packing's come while you press (#1845: the 6 s of pressure didn't read): a bar under
## the line, filling to `pack_s`, gone once he's packed or you let go.
var _bar: ProgressBar
var _bar_layer: CanvasLayer


func _packing_bar(p: Player) -> void:
	var short := not pressing and not packed and t < _short_until and pressed_s > 0.0  # (let go too soon: still shown, #1944)
	var show := (pressing or short) and not packed
	if not show and _bar == null:
		return
	if _bar == null:
		_bar_layer = CanvasLayer.new()
		_bar_layer.layer = 80
		add_child(_bar_layer)
		_bar = ProgressBar.new()
		_bar.name = "Packing"
		_bar.show_percentage = false
		_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_bar.custom_minimum_size = Vector2(260, 10)
		_bar.position = Vector2(-130, -150)
		_bar.modulate = Color(0.9, 0.82, 0.68, 0.85)
		_bar_layer.add_child(_bar)
		var label := Label.new()
		label.name = "Words"
		label.text = "Packing the wound"
		label.position = Vector2(0, -24)
		label.add_theme_font_size_override(&"font_size", 16)
		_bar.add_child(label)
	_bar_layer.visible = show
	_bar.max_value = float((data.get("care", {}) as Dictionary).get("pack_s", 6.0))
	_bar.value = pressed_s
	var words := _bar.get_node_or_null(^"Words") as Label
	if words:
		var more := maxi(ceili(_bar.max_value - pressed_s), 1)
		words.text = String(data.get("press_short", "Not packed yet: hold E on it %d seconds more")).replace("%d", str(more)) if short \
				else "Packing the wound: hold E, %d s more" % more


## The packing's share done (the tests, the bar).
func packing() -> float:
	return clampf(pressed_s / maxf(float((data.get("care", {}) as Dictionary).get("pack_s", 6.0)), 0.01), 0.0, 1.0)


# --- Taking him in (the stand-in card) -------------------------------------------------------------

## The road from here to the doctor's (m): the roads' shortest way.
func trip_metres() -> float:
	var doc := _layout()
	var from := Vector2(site.x, site.z)
	var to := _doctor_front()
	var j := ValleyRoads.make(doc).journey(from, Vector2(to.x, to.z))
	return float(j.get("length", from.distance_to(Vector2(to.x, to.z))))


## In front of the doctor's: on Main Street, off his lot's front by `street_off_m`.
func _doctor_front() -> Vector3:
	var l := _layout()
	var lot := String(data.get("doctor_lot", "doctor"))
	var x := 0.0
	var side := "north"
	for s: String in ["north", "south"]:
		for d: Dictionary in l.lots(s):
			if String(d.id) == lot:
				x = float((d.get("walk", {}) as Dictionary).get("door_x", (float(d.x0) + float(d.x1)) * 0.5))
				side = s
	var front := float((l.town().get("main_street", {}) as Dictionary).get("width_between_fronts", 20.1)) * 0.5
	var deep := float((l.town().get("main_street", {}) as Dictionary).get("boardwalk_depth", 2.4))
	var z := (front - deep - float(data.get("street_off_m", 4.0)) + 1.5) * (-1.0 if side == "north" else 1.0)
	return _on_ground(Vector2(x, z))


func _take_him_in() -> void:
	if taken:
		return
	taken = true
	pressing = false
	if not phys.bleeds.is_empty():
		phys.bleeds[0].hand = false
	if player():
		_kneel(player(), false)
	trip_m = trip_metres()
	var tr: Dictionary = data.get("trip", {})
	trip_s = float(tr.get("load_s", 60.0)) + trip_m / float(tr.get("lead_mps", 1.3))
	_note("taken in: %.0f m, %.0f s" % [trip_m, trip_s])
	# (1.6, #1874: his word as he's put across the saddle, on the card the walk in's told on)
	var saddle := line("saddle", band_of(phys))
	var trip_card := String((data.get("cards", {}) as Dictionary).get("trip", "You take him into town.")).replace("%d", str(roundi(trip_s / 60.0)))
	if saddle != "" and saddle != "...":
		_note("sheriff: " + saddle)
		speak(sheriff, saddle)
		trip_card = "\"%s\"\n\n%s" % [saddle, trip_card]
	card(trip_card, 5.0 * pace)
	# The walk in, on his body (your hand's on the reins now, not the wound) and the clock.
	run_body(phys, trip_s)
	_forward_clock(trip_s)
	if is_instance_valid(sheriff):
		_wounds_seen = sheriff.wounds.duplicate(true)
		var you := player()
		if you and you.carry and you.carry.carrying(sheriff):
			you.carry.drop()  # (#1526: not a freed man left over your shoulder at the doctor's)
		sheriff.queue_free()
	sheriff = null
	var p := player()
	if p:
		p.input_enabled = false  # on the road with him till the card's done
	state = &"trip"


## His body run on through `seconds` (the walk in, the wait to be found): a second a step.
static func run_body(p: Physiology, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and p.alive:
		var dt := minf(left, 1.0)
		p.step(dt)
		left -= dt


func _forward_clock(seconds: float) -> void:
	var c := clock()
	if c:
		c.set_time(c.time_of_day + seconds * clock_scale() / phys.tuning.game_hour_seconds)


## How fast the prologue's clock runs, a share of the day's rate (`clock_scale`, #1082).
func clock_scale() -> float:
	return float(data.get("clock_scale", 0.25))


func _day_clock() -> void:
	var c := clock()
	if c and bool(data.get("clock_runs", true)):
		c.set_time_scale(1.0)


## At the doctor's: you, him (laid in the street before the steps), his horse to the livery, the
## doctor come out to him.
func _at_doctor() -> void:
	var front := _doctor_front()
	var to_lot := Vector3(0.0, 0.0, signf(front.z) if front.z != 0.0 else -1.0)
	sheriff = _man(data.sheriff, front, front + Vector3(1, 0, 0))
	sheriff.physiology.from_dict(phys.to_dict())
	phys = sheriff.physiology
	var d := band_of(phys)
	doctor = _call_doctor(_sheriff_at(), front + to_lot * 1.4 + Vector3(0.6, 0, 0))
	var p := player()
	if p:
		var at := front - to_lot * 1.8 + Vector3(-0.5, 0, 0)
		p.global_transform = Transform3D(Basis(Vector3.UP, atan2(-(front - at).x, -(front - at).z)), at + Vector3.UP * 0.05)
		p.velocity = Vector3.ZERO
		p.input_enabled = true
	if horse and is_instance_valid(horse):
		var lv := _lot_front(String(data.get("livery_lot", "livery")))
		_stand_horse(horse, lv, Vector3(0, 0, signf(lv.z) if lv.z != 0.0 else 1.0))
	loss_at_doctor = phys.blood_loss()
	care = care_for(true, packed, loss_at_doctor, float((data.get("care", {}) as Dictionary).get("good_max_loss", 0.3)))
	_record()
	_doc_band = d
	_doc_t = t
	state = &"doctor"
	_claim_hold()


var _doc_band := ""
var _doc_t := 0.0
var _doc_said := 0
## The doctor a stand-in (no town), not the town's.
var _doc_stand_in := false
## The hold at the doctor's (SceneHold, #1069), and whether you broke it.
var hold: SceneHold
var _hold_broken := false
## Getting him in (#1526): seconds at it, seconds he's been out of your view; who got him in (you,
## doctor); handed to the town (its dying_sheriff now); the cot it put in the sick room, if any.
var _in_t := 0.0
var _unseen_t := 0.0
var taken_in_by := &""
var handed_in := false
var _made_cot: Node


func _doctor_step() -> void:
	_doctor_follow()
	if _doc_said == 0 and t - _doc_t > 0.2:
		# His body laid down where they set him: the hole and the blood as on the road, the bandage.
		for w: Dictionary in _wounds_seen:
			sheriff.wounds.append(w)
			sheriff._paint_wound(w)
		if packed:
			phys.treated.emit(&"pressure", &"abdomen")
		sheriff.go_limp()
		sheriff.keep_down = true  # (#1869: the critic saw him up and walking by the steps, then down)
		_doc_said = 1
		_doc_t = t
		return
	if _hold_broken and _doc_said in [1, 2, 3]:
		_doc_said = 4  # (no more words: on to getting him in)
		_to_take_in()
		return
	# He speaks of the wound only once he's beside the man (#1845, Sean: "between the door and the cot, the
	# doctor's distance to the sheriff falls under ~1.5 m before he says anything about the wound"); a
	# doctor who can't get to him (a way blocked) speaks after `doctor_wait_s`, and it's noted.
	var near := doctor_near()
	var waited := t - _doc_t > float(data.get("doctor_wait_s", 20.0)) * maxf(pace, 0.25)
	if _doc_said == 1 and (near or waited) and said_all():
		_doc_said = 2
		if not near:
			_note("the doctor speaks from %.1f m (couldn't get to him)" % doctor_dist())
		_doctor_looks()
		_line(doctor, line("doctor", _doc_band))
		_note("doctor: " + _doc_band)
	elif _doc_said == 2 and said_all() and (near or waited):
		_doc_said = 3
		_doctor_looks()
		_line(doctor, line("doctor_after", care))
	elif _doc_said == 3 and said_all():
		_doc_said = 4
		_to_take_in()


## The doctor's lines said: he's to be got in. He goes ahead to his door and holds it (#1845); the prompt
## says what's yours to do.
func _to_take_in() -> void:
	_in_t = 0.0
	_unseen_t = 0.0
	state = &"take_in"
	_note("-> take_in")
	_doctor_leads()
	_line(doctor, line("bring_in"))  # (1.7, #1874: he goes ahead and says where)
	var ti: Dictionary = data.get("take_in", {})
	var key := "prompt_carried" if _have_him(player()) else "prompt"
	prompt(String(ti.get(key, ti.get("prompt", ""))), float(ti.get("prompt_s", 6.0)))


## The doctor from the sheriff (flat m; INF with no doctor), and whether he's by him (`doctor_near_m`).
func doctor_dist() -> float:
	if doctor == null or not is_instance_valid(doctor) or sheriff == null or not is_instance_valid(sheriff):
		return INF
	return _flat(doctor.global_position, _sheriff_at())


func doctor_near() -> bool:
	return doctor_dist() <= float(data.get("doctor_near_m", 1.5))


## The doctor's eyes on the wound as he speaks of it.
func _doctor_looks() -> void:
	if doctor != null and is_instance_valid(doctor) and sheriff != null and is_instance_valid(sheriff):
		doctor.face(_wound_at())


## Where the doctor goes, kept on the sheriff as he is now (#1845, Sean's play: he walked to where the
## sheriff had lain, crouched over nothing, the sheriff on your shoulder): on the ground, he kneels by
## him (FetchHelp's `tend`); over your shoulder, he stands before you at him. Called each tick till he
## leads the way in; a new spot only once the old's off by `REAIM_M`.
var _doc_leading := false
const REAIM_M := 0.6


func _doctor_follow() -> void:
	if _doc_leading or doctor == null or not is_instance_valid(doctor) or sheriff == null or not is_instance_valid(sheriff):
		return
	var brain := doctor.get_node_or_null(^"Brain") as CivilianBrain
	if brain == null:
		return
	var at := _sheriff_at()
	var p := player()
	var spot := at
	if _have_him(p):
		var from := doctor.global_position - p.global_position
		from.y = 0.0
		var fwd := p.get_forward()
		fwd.y = 0.0
		# Before you, at your right shoulder where he hangs (PlayerCarry.shoulder_xform): near enough to see to him.
		var right := fwd.normalized().cross(Vector3.UP)
		var way := from.normalized() if from.length() > 0.3 else fwd.normalized()
		spot = p.global_position + way * 0.75 + right * 0.25
		brain.rest_pose = &"stand"
	else:
		var from := doctor.global_position - at
		from.y = 0.0
		spot = at + (from.normalized() if from.length() > 0.1 else Vector3.BACK) * 0.85
		brain.rest_pose = &"tend"
	spot.y = at.y if not _have_him(p) else p.global_position.y
	if doctor_target == Vector3.INF or Vector2(spot.x - doctor_target.x, spot.z - doctor_target.z).length() > REAIM_M:
		brain.go_to(spot, at)
		doctor_target = spot


## Where the doctor was last sent (the tests: it's by the sheriff as he is now).
var doctor_target := Vector3.INF


## Ahead of you to his door, holding it: a step in, to the side of the way through, facing out.
func _doctor_leads() -> void:
	if doctor == null or not is_instance_valid(doctor) or _doc_stand_in or valley == null or valley.folk == null:
		return
	var brain := doctor.get_node_or_null(^"Brain") as CivilianBrain
	var place := StringName(String(data.get("doctor_lot", "doctor")))
	var bs: Variant = street.get(&"buildings") if street else null
	var b: Node3D = (bs as Dictionary).get(String(place)) if bs is Dictionary else null
	if brain == null or b == null or not valley.folk.places.has(place):
		return
	var door := valley.folk.places.at(place)
	var into := b.global_basis.z
	into.y = 0.0
	into = into.normalized()
	var side := into.cross(Vector3.UP).normalized()
	var spot := door + into * float(data.get("hold_in_m", 1.4)) + side * float(data.get("hold_side_m", 0.8))
	spot.y = valley.folk.floor_under(spot.x, spot.z, door.y + 1.0)
	_doc_leading = true
	var you := player()
	if you and you.carry:
		you.carry.door_open_for = place  # (E in his doorway lays the sheriff down, not another bang)
	brain.rest_pose = &"stand"
	brain.go_to(spot, door - into * 3.0 + Vector3.UP * 1.5)
	doctor_target = spot
	_note("the doctor leads the way in")


## The scene's hold at the doctor's (SceneHold, #1069): the sheriff where he lies is its mark (the
## town walks round him, not through him), its zone round him. The doctor's not its cast: he comes by his
## own brain (called out of his day) and minds a shot as any townsman. Your shot or hand there breaks
## it: no more words, and he's got in once it's quiet and out of your view.
func _claim_hold() -> void:
	if hold != null and hold.on:
		return
	var at := _sheriff_at()
	hold = SceneHold.claim(self, {"label": &"the_sheriff", "centre": at, "marks": [at],
			"radius": float(data.get("hold_m", 6.0)), "breaks": [&"shot", &"hit"]})
	hold.broken.connect(func(why: StringName) -> void:
		_hold_broken = true
		_note("the doctor's street broken (%s)" % why))


func _release_hold() -> void:
	if hold != null and is_instance_valid(hold):
		hold.release()


## The town's doctor called out of his day to the sheriff at `to` (#1526: one doctor, the town's, not a
## stand-in who stands in the street for days); a stand-in at `stand_in` only with no town.
func _call_doctor(to: Vector3, stand_in: Vector3) -> HumanBody:
	var doc_id := StringName(String((data.get("doctor", {}) as Dictionary).get("folk_id", "doctor")))
	var doc := valley.folk.call_out(doc_id, true) if valley and valley.folk else null  # (out through his door, #1845)
	if doc == null:
		_doc_stand_in = true
		return _man(data.doctor, stand_in, to)
	_doc_stand_in = false
	var brain := doc.get_node_or_null(^"Brain") as CivilianBrain
	if brain:
		if brain.reaction:
			brain.reaction.forget()
		brain.chores = []
		brain.chore = null
	doctor = doc
	doctor_target = Vector3.INF  # (sent by `_doctor_follow`, to the man as he is)
	_doc_leading = false
	_doctor_follow()
	return doc


# --- Taken in (#1526) --------------------------------------------------------------------------------

## His words said, the doctor has him to get inside: "The doctor takes him in" only once he's in. You
## help (E takes him up: carried past the doctor's door and let go, he's in), or the doctor gets him
## in himself: never in your sight (`unseen_s` with him out of your view within `seen_m`), else after
## `help_s` under the end card. The sheriff in, he's the town's (`_hand_in`).
func _take_in_step(delta: float) -> void:
	var ti: Dictionary = data.get("take_in", {})
	var p := player()
	_in_t += delta
	var again_text := again("bring_in", true)  # (1.7: not in yet; the beat's closed as he's in)
	if again_text != "" and doctor != null and is_instance_valid(doctor):
		_line(doctor, again_text)
	if p and p.carry and p.carry.carrying(sheriff):
		return  # (yours to get in)
	var at := _sheriff_at()
	var folk := valley.folk if valley else null
	var place := StringName(String(data.get("doctor_lot", "doctor")))
	if folk and folk.past_door(place, at):
		_taken_inside(&"you")
		return
	var seen := folk != null and folk._you_see(at, float(ti.get("seen_m", 40.0)))
	_unseen_t = 0.0 if seen else _unseen_t + delta
	if _unseen_t >= float(ti.get("unseen_s", 1.5)) or _in_t >= float(ti.get("help_s", 40.0)) * pace:
		_taken_inside(&"doctor")


## He's in. Carried in by you: the doctor turns to you and says his last (`doctor_done`: come back
## tonight), read before the card (#1845: it flashed past as the card went). Then the end card, waiting
## for a key that goes on (never the retry), and under it the road's man handed to the town.
func _taken_inside(by: StringName) -> void:
	taken_in_by = by
	_note("taken in (%s)" % by)
	again_done("bring_in")
	_release_hold()
	state = &"in"
	_in_said = 0
	# (1.8, #1874, Sean's C: the duty: the sheriff's ask is the evening cue's, after the card, #1850.)
	_in_step()


## In (#1874): the doctor's word read (`doctor_done`: leave him with me, look in at
## sundown), then the end card.
func _in_step() -> void:
	if not said_all():
		return
	var p := player()
	if _in_said == 0:
		_in_said = 1
		if doctor != null and is_instance_valid(doctor) and p != null and doctor.physiology.can_speak():
			doctor.face(p.global_position + Vector3.UP * 1.5)
			_line(doctor, line("doctor_done", care))
			return
	if said_all():
		_end_card()


func _end_card() -> void:
	if done:
		return
	var you := player()
	if you and you.carry:
		you.carry.door_open_for = &""
	var cards: Dictionary = data.get("cards", {})
	var end := "end_carried" if carried_in else "end"
	var text := String(cards.get(end, "%s")).replace("%s", care)
	var next := String(data.get("next", ""))  # (#1847's notebook will say it too: one place for it)
	if next != "":
		text += "\n\n" + next
	card(text, 6.0 * pace, true)
	_hand_in()
	_end(care)


## One sheriff (#1526): the road's man becomes the town's dying sheriff (ValleyFolk's act man
## `dying_sheriff`, the same model and seed), laid on the sick room's cot with his own body (what he
## lost, his wound; the bleeding stopped and his gut's clock held: the doctor's work, as SheriffDies
## holds it), so day 2's scene finds him there. Done under the end card or out of your sight. The
## doctor goes back to his day (in at his door: his work). With no town, he stays as he lies.
func _hand_in() -> void:
	var folk := valley.folk if valley else null
	var bs: Variant = street.get(&"buildings") if street else null
	var building: Node3D = (bs as Dictionary).get(String(data.get("doctor_lot", "doctor"))) if bs is Dictionary else null
	if folk == null or building == null or sheriff == null or not is_instance_valid(sheriff):
		return
	var sd: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/sheriff_dies.json"))
	var made: Array[Node] = []
	var cot := SheriffDies.room_cot(building, street, sd if sd is Dictionary else {}, made)
	for n: Node in made:
		n.set_meta(&"road", true)
		_made_cot = n
	var man := folk.take(&"dying_sheriff", cot.global_position, cot.global_position + cot.global_basis.z)
	if man == null:
		_note("no dying_sheriff to hand him to")
		return
	man.physiology.from_dict(phys.to_dict())
	for w: Dictionary in sheriff.wounds:
		man.wounds.append(w)
		man._paint_wound(w)
	man.physiology.bleeds.clear()
	man.physiology.gut_seconds = -1.0
	SheriffDies.lay_on(man, cot)
	folk.taken_in[String(man.person_id)] = {"at": man.global_position, "t": Time.get_ticks_msec()}
	var p := player()
	if p and p.carry and p.carry.carrying(sheriff):
		p.carry.drop(&"laid")
	sheriff.queue_free()
	sheriff = man
	phys = man.physiology
	handed_in = true
	_let_doctor_go()


## The doctor back to his day (the town's: `call_over`), or the stand-in out of the world.
func _let_doctor_go() -> void:
	if doctor == null or not is_instance_valid(doctor):
		return
	if _doc_stand_in:
		doctor.queue_free()
	elif valley and valley.folk:
		valley.folk.call_over(StringName(String((data.get("doctor", {}) as Dictionary).get("folk_id", "doctor"))))
	doctor = null


## A lot's middle on Main Street's ground, just off its front.
func _lot_front(id: String) -> Vector3:
	var l := _layout()
	var front := float((l.town().get("main_street", {}) as Dictionary).get("width_between_fronts", 20.1)) * 0.5
	for s: String in ["north", "south"]:
		for d: Dictionary in l.lots(s):
			if String(d.id) == id:
				var z := (front - 3.0) * (-1.0 if s == "north" else 1.0)
				return _on_ground(Vector2((float(d.x0) + float(d.x1)) * 0.5, z))
	return _on_ground(Vector2.ZERO)


# --- Carried in and knocked (#1081) ----------------------------------------------------------------

## Over your shoulder (#1081, the master chat): his word once as you take him up ("Don't let me lie
## here."), then only a groan or a short word now and then, not his lying-there lines every 20 s.
## Spread out (#1095: eight minutes of the same four mutters): each line of his band once, in a
## shuffled order, before any again; the gaps grow by `grow` with each he's said, so the long carry
## goes quiet; "How far?" (`late`) only once you've carried him `late_m`; a band's lines all said,
## he's silent till he weakens into the next band (its own lines).
func _carried_talk(band: String) -> void:
	var cd: Dictionary = data.get("carried", {})
	if not _said_picked_up:
		_said_picked_up = true
		_carried_next = t + float(cd.get("gap_s", 40.0))
		if band != "out":
			_say(line("picked_up", band))
		return
	if t < _carried_next:
		return
	var gap := float(cd.get("gap_s", 40.0)) * (1.0 + float(cd.get("grow", 0.5)) * carried_said.size())
	_carried_next = t + gap * (0.75 + 0.5 * _talk_rng.randf())
	if band == "out":
		return
	var text := _next_carried_line(band, cd)
	if text != "" and text != "...":
		carried_said.append(text)
		_say(text)


## What he's said over your shoulder, in order (the tests).
var carried_said: Array[String] = []
var _carried_deck: Array = []
var _carried_band := ""


func _next_carried_line(band: String, cd: Dictionary) -> String:
	if band != _carried_band:
		_carried_band = band
		var all: Variant = (data.get("lines", {}) as Dictionary).get("carried", {})
		var pool: Variant = (all as Dictionary).get(band, (all as Dictionary).get("any", [])) if all is Dictionary else []
		_carried_deck = (pool as Array).duplicate() if pool is Array else []
		# (a shuffle by the scene's own seed: the same carry says the same)
		for i in range(_carried_deck.size() - 1, 0, -1):
			var j := _talk_rng.randi() % (i + 1)
			var x: Variant = _carried_deck[i]
			_carried_deck[i] = _carried_deck[j]
			_carried_deck[j] = x
	var far := _have_him(player()) and player().carry.dragged_m >= float(cd.get("late_m", 150.0))
	var late: Array = cd.get("late", [])
	for i in _carried_deck.size():
		var text := String(_carried_deck[i])
		if late.has(text) and not far:
			continue  # (not "How far?" a few steps from where he lay)
		_carried_deck.remove_at(i)
		return text
	return ""


## You have him over your shoulder (PlayerCarry, #1057).
func _have_him(p: Player) -> bool:
	return p != null and p.carry != null and sheriff != null and is_instance_valid(sheriff) and p.carry.carrying(sheriff)


func _slow_gesture() -> HeadGesture:
	var g := HeadGesture.new()
	g.swing_deg = slow_gesture.swing_deg
	g.window_s = slow_gesture.window_s
	return g


## A bang on a door (ValleyFolk.knocked): the doctor's, with the sheriff carried to it, by day as by
## night. The doctor in (the town's book): a voice through the door, and he comes out to him. Out:
## nobody answers, and you're told where he is.
func _on_knocked(place: StringName, inside: Array, by: Node, at: Vector3) -> void:
	if done or not by is Player or place != StringName(String(data.get("doctor_lot", "doctor"))):
		return
	if sheriff == null or not is_instance_valid(sheriff):
		return
	if _flat(_sheriff_at(), at) > float(data.get("door_body_m", 4.5)):
		_note("a knock at the doctor's without the sheriff by it")
		return
	if valley and valley.folk:
		valley.folk.claim_knock()  # his: the town doesn't answer it as well (#1095)
	if state not in [&"road", &"knocked"]:
		return
	knocks += 1
	var doc_id := StringName(String((data.get("doctor", {}) as Dictionary).get("folk_id", "doctor")))
	if not inside.has(doc_id):
		var where := ""
		if valley and valley.folk and valley.folk.book:
			var row: Dictionary = valley.folk.book.row(doc_id)
			where = String(row.get("in", ""))
			if where == "":
				where = String(row.get("at", ""))
		where = where.replace("_", " ")
		_note("knocked (%d): the doctor's out (%s)" % [knocks, where])
		var text := String(data.get("doctor_out", "Nobody answers. The doctor's out: at the %s."))
		prompt(text.replace("%s", where) if where != "" else "Nobody answers.", 4.0)
		return
	_note("knocked (%d): inside %s" % [knocks, inside])
	if state == &"road":
		_knock_t = t
		state = &"knocked"
		var wait := line("door_wait", band_of(phys))
		if wait != "":
			prompt("Doctor, inside: \"%s\"" % wait, 3.0)


func _knocked_step() -> void:
	if t - _knock_t > float(data.get("answer_s", 4.0)) * pace:
		_doctor_out()


## He opens: out of his door to the sheriff where you've laid him (the town's doctor, ValleyFolk;
## a stand-in at his door if the town has none). You let go; he's taken in.
func _doctor_out() -> void:
	taken = true
	carried_in = true
	pressing = false
	if not phys.bleeds.is_empty():
		phys.bleeds[0].hand = false
	var p := player()
	if p:
		_kneel(p, false)
	# (Still on your shoulder, if he was: #1845, the scene let him down for you and you took him up again,
	# and the doctor went to where he'd been put down. He comes to him wherever he is: `_doctor_follow`.)
	if p and p.carry and p.carry.carrying(sheriff):
		trip_m = p.carry.dragged_m
	var to := _sheriff_at()
	doctor = _call_doctor(to, _doctor_front())
	loss_at_doctor = phys.blood_loss()
	care = care_for(true, packed, loss_at_doctor, float((data.get("care", {}) as Dictionary).get("good_max_loss", 0.3)))
	_record()
	_note("the doctor opens: %s" % care)
	_doc_band = band_of(phys)
	_doc_t = t
	_doc_said = 1  # (his body is the one you carried: nothing to lay down again)
	state = &"doctor"
	_claim_hold()


# --- Leaving him -------------------------------------------------------------------------------------

func _leave(died: bool) -> void:
	if left_him:
		return
	left_him = true
	pressing = false
	if not phys.bleeds.is_empty():
		phys.bleeds[0].hand = false
	if player():
		_kneel(player(), false)
	_note("left him" + (" (dead)" if died else ""))
	var found_after := float((data.get("left", {}) as Dictionary).get("found_after_s", 1500.0))
	run_body(phys, found_after)
	loss_at_doctor = phys.blood_loss()
	care = LEFT
	_record()
	card(String((data.get("cards", {}) as Dictionary).get("left", "You leave him.")), 6.0 * pace)
	state = &"left"


func _record() -> void:
	fact("sheriff.care", care)
	fact("sheriff.blood_loss", snappedf(loss_at_doctor, 0.001))
	fact("sheriff.packed", packed)
	fact("sheriff.answer", answer if answer != "" else "none")
	fact("sheriff.shook", shook)


func _end(final_care: String) -> void:
	_end_t = t
	if horse != null and is_instance_valid(horse) and horse.has_meta(&"not_to_ride"):
		horse.remove_meta(&"not_to_ride")  # (the scene's over: a horse like any)
	if final_care == LEFT and is_instance_valid(sheriff):
		sheriff.queue_free()  # carried off by the freighter
		sheriff = null
	if final_care == LEFT:
		card(String((data.get("cards", {}) as Dictionary).get("end_left", "left him")), 5.0 * pace, true)
	_day_clock()
	_finish(&"done")


# --- Direction (#1874; docs/scripts/direction.md) --------------------------------------------------

## 1.2: from the shot till he's hailed you, he calls for help down the road, fainter as he weakens: a
## voice placed at him (Events.noise at a shout's loudness: the look key and anyone near take it), shown
## as heard from afar while you're within `far.heard_m`.
func _far_call(p: Player, dist: float, band: String) -> void:
	var fd: Dictionary = data.get("far", {})
	if not shot or band not in ["clear", "weak", "fading"] or sheriff == null or not is_instance_valid(sheriff):
		return
	if _far_next < 0.0:
		_far_next = shot_t + float(fd.get("first_s", 8.0)) * pace
	if t < _far_next:
		return
	_far_next = t + float(fd.get("every_s", 20.0)) * pace
	var text := line("far", band)
	if text == "" or text == "...":
		return
	far_calls += 1
	_say_t = t
	Events.noise.emit(_sheriff_at() + Vector3.UP * 0.6, float(fd.get("loud", DeedWatch.SHOUT)), &"shout", sheriff)
	if dist < 45.0:
		_line(sheriff, text)  # (near: his subtitle as any line)
	elif dist < float(fd.get("heard_m", 360.0)):
		prompt("A man's voice, down the road: \"%s\"" % text, FaceSpeech.read_seconds(text) + 1.0)
		if p.noise_look:
			p.noise_look.hear(_sheriff_at() + Vector3.UP * 0.6, &"shout")  # (#1873: heard, so the look key has it)
	_note("far call: " + text)


## 1.6: over your shoulder, the way to town: once you've gone `west_s` without getting nearer the
## doctor's by 5 m (led off the wrong way, or stood), "West, Harlan." Once.
func _west_step(p: Player, band: String) -> void:
	var to_doc := _flat(p.global_position, _doctor_front())
	if to_doc < _west_best - 5.0 or _west_best == INF:
		_west_best = to_doc
		_west_t = t
	_say(again("west", t - _west_t > float(data.get("west_s", 30.0)), band))  # (your walk, not the scene's pace)


# --- The cues (#1630; Cues, config/cues.json) -------------------------------------------------------

## His horse is how he goes to town: told once, as you come near it once you've said yes (a nod, or your
## hand on his wound), or take him up.
func _horse_cue(p: Player, dist: float) -> void:
	if Cues.told("horse") or not found or horse == null or not is_instance_valid(horse):
		return
	var have := _have_him(p)
	if have:
		Cues.tell(p, "horse", "carried", clock())
	elif answer == "nod" and _flat(p.global_position, horse.global_position) < float(Cues.data("horse").get("near_m", 6.0)) and dist < 15.0:
		Cues.tell(p, "horse", "text", clock())


## Day 1 over: a word sending you to the saloon tonight (the playtest's 25 minutes with nothing to do),
## once the end card's down: the doctor's if he's by you, else a prompt.
func _evening_cue() -> void:
	if Cues.told("evening") or card_up() or t - _end_t < float(Cues.data("evening").get("after_s", 1.0)) * pace:
		return
	var p := player()
	if p == null or StoryState.has_fact("nolaw.murder"):
		return
	var d := Cues.data("evening")
	# #1874's C (Sean, 2026-12-11; #1850): the sheriff on the cot asks you himself, you by him, before the
	# doctor sends you out; the doctor's word waits `ask_gap_s` after it. Not by him within `ask_window_s`
	# of the card going: the doctor's word alone.
	if _ask_step(p, d):
		return
	var near := float(d.get("doctor_m", 14.0))
	# (Seen, not through the wall of his house: there his word's muffled, and the prompt says it.)
	if not left_him and doctor != null and is_instance_valid(doctor) and doctor.is_inside_tree() and doctor.physiology.can_speak() \
			and valley != null and valley.folk != null and valley.folk._you_see(doctor.global_position, near) \
			and not valley.folk.past_door(StringName(String(data.get("doctor_lot", "doctor"))), doctor.global_position):
		var words := String(d.get("doctor", ""))
		Cues.mark("evening", words, clock())
		speak(doctor, words)
		_note("doctor: " + words)
	else:
		Cues.tell(p, "evening", "alone", clock())


## The sheriff's ask from the cot (`sheriff` words, said once): true while it holds the doctor's word back.
func _ask_step(p: Player, d: Dictionary) -> bool:
	if not d.has("sheriff") or left_him:
		return false
	if StoryState.has_fact("day1.asked"):
		return t - _asked_t < float(d.get("ask_gap_s", 4.0)) * pace
	if t - _end_t > float(d.get("ask_window_s", 8.0)) * pace:
		return false
	if sheriff == null or not is_instance_valid(sheriff) or not handed_in or not sheriff.physiology.alive \
			or not sheriff.physiology.is_conscious() or not sheriff.physiology.can_speak():
		return false
	var flat := Vector2(p.global_position.x - sheriff.global_position.x, p.global_position.z - sheriff.global_position.z).length()
	if flat > float(d.get("sheriff_m", 4.5)):
		return true  # (a moment for you to be by him)
	var words := String(d.sheriff)
	speak(sheriff, words)
	fact("day1.asked", true)
	_asked_t = t
	_note("sheriff: " + words)
	return true


## Start again from dawn (#1845: Sean read the end card after a good take-in, pressed Enter to go on and
## was back at Harlan's): only a lost try is offered it, Enter once it's over with him left on the road
## ("start the opening again" on its card), or Enter held 1.5 s while he's still on the road. Once he's
## in the doctor's hands, no key starts it again.
func _retry_step(delta: float) -> void:
	if not InputMap.has_action(&"mission_retry"):
		return
	if Input.is_action_pressed(&"mission_retry"):
		_retry_hold += delta
		if retry_open() and ((done and t - _end_t > 1.0) or (not done and _retry_hold >= 1.5)):
			_retry_hold = -INF
			restart()
	else:
		_retry_hold = 0.0


## Whether the retry's offered now: a lost try (left him), or still on the road.
func retry_open() -> bool:
	if done:
		return left_him and care == LEFT
	return state == &"road" and not taken


## Take it all back and start again (the same scene, from dawn; the story as it was when it began).
func restart() -> Moment:
	var at := street
	var opts_now := opts
	var p := player()
	if p and p.carry:
		p.carry.start_over()  # (#1116: not the last run's metres and blood on your coat)
	reset()
	StoryState.restore(StoryState.checkpoint)
	return Moment.start_named(&"the_sheriff", at, null, opts_now)


func result() -> Dictionary:
	var r := super()
	r["care"] = care
	r["found"] = found
	r["asked"] = asked
	r["answer"] = answer
	r["pressing"] = pressing
	r["pressed_s"] = snappedf(pressed_s, 0.01)
	r["packed"] = packed
	r["taken"] = taken
	r["knocks"] = knocks
	r["carried_in"] = carried_in
	r["taken_in_by"] = String(taken_in_by)
	r["handed_in"] = handed_in
	r["left"] = left_him
	r["blood_loss"] = snappedf(phys.blood_loss(), 0.001) if phys else -1.0
	r["band"] = band_of(phys) if phys else ""
	r["conscious"] = phys.is_conscious() if phys else false
	r["bleed_ml_s"] = snappedf(phys.total_bleed_rate(), 0.01) if phys else 0.0
	r["loss_at_doctor"] = snappedf(loss_at_doctor, 0.001)
	r["trip_m"] = roundf(trip_m)
	r["trip_s"] = roundf(trip_s)
	var p := player()
	if p:
		r["you_to_him_m"] = snappedf(_flat(p.global_position, _sheriff_at()), 0.1)
		r["you_to_horse_m"] = snappedf(_flat(p.global_position, horse.global_position), 0.1) if horse and is_instance_valid(horse) else -1.0
		r["by_wound"] = _by_wound(p) if state == &"road" else false
		r["by_horse"] = _by_horse(p) if state == &"road" else false
	if horse and is_instance_valid(horse):
		r["horse_at"] = [snappedf(horse.global_position.x, 0.1), snappedf(horse.global_position.z, 0.1)]
	r["sheriff_at"] = [snappedf(_sheriff_at().x, 0.1), snappedf(_sheriff_at().y, 0.1), snappedf(_sheriff_at().z, 0.1)]
	r["story"] = StoryState.to_dict().facts
	r["timeline"] = timeline.slice(-12)
	return r


func reset() -> void:
	if valley and is_instance_valid(valley) and valley.folk and valley.folk.knocked.is_connected(_on_knocked):
		valley.folk.knocked.disconnect(_on_knocked)
	if handed_in and valley and is_instance_valid(valley) and valley.folk and valley.folk.state.get(&"dying_sheriff") == &"act":
		valley.folk.release(&"dying_sheriff")
		sheriff = null
	_let_doctor_go()
	for n in [sheriff, horse, _made_cot, _hand]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	var p := player()
	if p:
		p.input_enabled = true
		p.kneeling = false
		if p.carry:
			p.carry.door_open_for = &""
	_day_clock()
	sheriff = null
	doctor = null
	horse = null
	queue_free()
