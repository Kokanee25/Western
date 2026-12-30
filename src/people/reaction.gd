class_name Reaction
extends RefCounted
## A townsman's reaction to trouble, in four stages (townsfolk step 5, #982; docs/briefs/townsfolk.md
## §4 "Reactions that read as real"): one small state machine, the same for every stimulus (a shot
## heard or seen, a blast, a gun drawn near him, a man down), owned by his CivilianBrain.
##
## 1. **Start**: once the thing reaches him (a sound's travel, GameAudio.SPEED_OF_SOUND) and a beat
##    more by his nerve and how far off it was: hands stop, he goes wary, his eyes go to it. Each
##    man's start has a physics frame of its own (`_claim`), so a street reacts as a wave out from
##    the shot, never all on one frame.
## 2. **Look** (0.5-2 s): he turns to where he *thinks* it was (Senses' guess, wrong through walls)
##    and reads it: is the shooter in sight now, is there a man down?
## 3. **Decide**, by his dials (ValleyFolk.dials_of: nerve, nosy, duty) against the fear of it:
##    flee (to a door on his ways: `CivilianBrain.refuges`), hide (cower where he is), gawk (to a
##    ring at a distance, the gawk ring round a man down), watch (where he stands), help (to the man
##    down, down beside him), run for help (step 6, #1040: the one runner an event, FetchHelp: to the
##    doctor, or from the badge on to Harlan; he says it on arrival), back away (a gun drawn), or
##    carry on (work stops for a breath).
## 4. **Come back**: once nothing new has reached him for a calm time (20-90 s, longer with low
##    nerve) he stands, looks round, and goes back to his spot, where its chore takes him again
##    (SpotChore). He stays **shaken** an hour of the clock: he starts sooner at the next one and
##    it frightens him more.
##
## He acts only on what he sensed: the brain hands in Senses' `heard` (the guess, the maker only if
## seen) and what he saw done, never a noise's true place.

enum Stage { NONE, START, LOOK, ACT, BACK }

## The stimuli: how frightening up close (`fear`), falling to 15% of that at `reach` m and beyond.
const STIMULI := {
	&"shot": {"fear": 1.0, "reach": 40.0},  # heard, the shooter unseen
	&"shot_seen": {"fear": 1.3, "reach": 60.0},  # the shooter seen as he fired
	&"at_me": {"fear": 2.0, "reach": 1000.0},  # a shot at him, a ball past his ear
	&"blast": {"fear": 1.5, "reach": 90.0},
	&"gun": {"fear": 0.7, "reach": 9.0},  # a gun drawn near him, not fired (CivilianBrain.GUN_SEEN)
	&"down": {"fear": 0.6, "reach": 20.0},  # a man fallen in his sight
	&"hush": {"fear": 0.5, "reach": 15.0},  # the room's gone quiet round him (SaloonRoom: a man who `ducks`)
}
## A man who ducks (dials `ducks`: the piano player, Sean #276) stays down this long after it's quiet.
const DUCK_CALM := 25.0
## Start: this long after it reached him (s): 0.15 for the jumpiest, +0.15 by nerve, +0.2 by how
## far off it was (full at `START_FAR` m). Shaken, the nerve part is shorter.
const START_SOONEST := 0.15
const START_NERVE := 0.15
const START_DISTANCE := 0.2
const START_FAR := 60.0
const SHAKEN_START := 0.5
## Look: this long (s), shorter when it's frightening.
const LOOK_FOR := Vector2(0.5, 2.0)
## The calm time before he comes back (s): `CALM_HIDE` + `CALM_HIDE_NERVE` x (1 - nerve) after a
## fright, `CALM_WATCH` + `CALM_WATCH_NOSY` x nosy after watching.
const CALM_HIDE := 20.0
const CALM_HIDE_NERVE := 70.0
const CALM_WATCH := 20.0
const CALM_WATCH_NOSY := 40.0
## A gun drawn and put away (or out of his sight): this long and it's over.
const CALM_GUN := 6.0
## Carrying on: work stops for this breath (s).
const BREATH := Vector2(1.5, 3.0)
## Coming back: the look round first (s).
const LOOK_ROUND := Vector2(2.0, 3.5)
## Shaken this long, in hours of the town's clock (or `SHAKEN_SECONDS` with no clock).
const SHAKEN_HOURS := 1.0
const SHAKEN_SECONDS := 112.5
const SHAKEN_FEAR := 0.15
## Where they stand to watch: from a shot, at least this far (m); the gawk ring round a man down.
const WATCH_SHOT := 15.0
const GAWK_RING := Vector2(5.0, 8.0)
## A sound unseen: the nosy and the dutiful walk at most this far toward it (to a door, a corner).
const TOWARD_AT_MOST := 14.0
## A blast: the nosy come only after this long (s).
const BLAST_NOSY_AFTER := 60.0
## Fleeing: to a refuge no further than this (m); backing away from a drawn gun: this far.
const REFUGE_REACH := 45.0
const BACK_AWAY := 5.0
const RUN := 3.4
const WALK := 1.2
const HURRY := 2.6
## Sent somewhere this lately (s, CivilianBrain.go_to: an act's errand, his day's next spot) and not
## there yet: he may hide or run, but doesn't walk off to look or help.
const ERRAND := 60.0
## Help: only if no shot's been heard this long (s): the shooter has gone.
const SHOOTER_GONE := 3.0
## A runner's target that moves (the doctor on his walk, Harlan) looked at again every (s), and
## followed when it's gone this far (m) from where he's running to.
const RUN_LOOK := 1.0
const RUN_RETARGET := 3.0
## A shot heard within this long (s) is in what the runner tells.
const SHOT_TOLD := 120.0

var brain: CivilianBrain
var body: HumanBody
var stage := Stage.NONE
## What he's reacting to (a STIMULI key), where he thinks it was, and who (only if he saw him).
var kind := &""
var at := Vector3.INF
var who: Node3D
## How far it was when it reached him (m), and its fear for him.
var distance := 0.0
var fear := 0.0
## What he decided (&"flee", &"hide", &"gawk", &"watch", &"help", &"run", &"back_away", &"carry_on").
var choice := &""
## The frames: when it reached him (heard) and when his start came (for the reactions row).
var sensed_frame := -1
var start_frame := -1
## Seconds since anything new reached him.
var quiet := 0.0
## A man down he saw (for the gawk ring and help), and when (his senses' clock).
var down: Node3D
## A man he saw hit and fall further off than `down`'s reach (to `DOWN_FAR`): only for running for
## help (the brief's "a man hit: sight"), not the gawk ring.
var far_down: Node3D
const DOWN_FAR := 60.0
## The man he'd run for help for (down, else far_down).
var patient: HumanBody
## The town's clock hour he came back at (shaken for SHAKEN_HOURS after), or -1.
var shaken_since := -1.0
var _shaken_s := 0.0

var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _look_for := 0.0
var _calm_need := 0.0
var _target := Vector3.INF
var _route: Array[Vector3] = []
var _way_ask: Waypoints.WayAsk = null  # `_go`'s way being asked, a piece a tick (#1604)
var _speed := WALK
var _stuck := 0.0
var _last := Vector3.INF
var _arrived := false
var _detours := 0
var _wait := 0.0
var _said := false
var _day: Node
## Running for help (choice &"run"): FetchHelp's errand ({to, at, man}), told yet, the man down
## breathing when he left, and the last shot he heard (frame); a would-be runner held by shots still
## going (`_run_later`) tries again once they've stopped.
var errand := {}
var told := false
var _breathing := true
var _shot_frame := -100000
## When he set off running for help (#1677: a shot into the wall heard on the way became "Man shot").
var _off_frame := -100000
var _run_later := false
var _run_look := 0.0

## Every man's start frame claimed (frame -> true), so no two start on the same one.
static var _claimed := {}
static var _claimed_low := 0


func _init(b: CivilianBrain) -> void:
	brain = b
	body = b.body
	_rng.seed = (body.rng_seed if body else 0) * 31 + 7


func active() -> bool:
	return stage != Stage.NONE


func moving() -> bool:
	return stage == Stage.ACT and not _arrived and _target != Vector3.INF


func shaken() -> bool:
	if shaken_since < 0.0:
		return false
	var day := _clock()
	if day != null:
		var h := fposmod(float(day.get(&"time_of_day")) - shaken_since, 24.0)
		if h < SHAKEN_HOURS:
			return true
	elif _shaken_s > 0.0:
		return true
	shaken_since = -1.0
	return false


## Something reached him: `k` (a STIMULI key) at `where` (his guess), by `by` (only if he saw him).
func sense(k: StringName, where: Vector3, by: Node3D = null) -> void:
	if not STIMULI.has(k) or where == Vector3.INF or not body.physiology.is_conscious():
		return
	var d := body.global_position.distance_to(where)
	var f := _fear_of(k, d)
	if k in [&"shot", &"shot_seen", &"at_me"]:
		_shot_frame = Engine.get_physics_frames()
	if k == &"down" and by != null:
		down = by
	if stage != Stage.NONE:
		quiet = 0.0
		if f <= fear and not (k == &"shot_seen" and kind == &"shot"):
			return  # no worse than what he's at: it keeps him at it longer
		var was_scared := fear > _nerve()
		kind = k
		at = where
		who = by if by != null else who
		distance = d
		fear = f
		if stage == Stage.ACT and not was_scared and fear > _nerve():
			# Worse than he took it for: he looks again, quickly, and decides again.
			_enter(Stage.LOOK)
			_look_for = LOOK_FOR.x
		return
	kind = k
	at = where
	who = by
	distance = d
	fear = f
	choice = &""
	quiet = 0.0
	_said = false
	sensed_frame = Engine.get_physics_frames()
	# It reaches him after the sound's travel (heard: the guess is near enough the truth; seen, the
	# same, light being quicker but the start no slower), then his own start.
	var after := d / GameAudio.SPEED_OF_SOUND + start_after(_nerve(), d, shaken())
	start_frame = _claim(sensed_frame + maxi(1, ceili(after * Engine.physics_ticks_per_second)))
	stage = Stage.START
	_t = 0.0
	brain.mood = CivilianBrain.Mood.ALARMED
	body.wake()


## His start's delay after it reached him (s): by nerve, by distance, sooner shaken.
static func start_after(nerve: float, d: float, is_shaken := false) -> float:
	var n := START_NERVE * clampf(nerve, 0.0, 1.0) * (SHAKEN_START if is_shaken else 1.0)
	return START_SOONEST + n + START_DISTANCE * clampf(d / START_FAR, 0.0, 1.0)


## The first free frame from `frame` on.
static func _claim(frame: int) -> int:
	var now := Engine.get_physics_frames()
	if now - _claimed_low > 600:
		for f: int in _claimed.keys():
			if f < now:
				_claimed.erase(f)
		_claimed_low = now
	while _claimed.has(frame):
		frame += 1
	_claimed[frame] = true
	return frame


func _fear_of(k: StringName, d: float) -> float:
	var s: Dictionary = STIMULI[k]
	var fall := 0.15 + 0.85 * clampf(1.0 - d / float(s.reach), 0.0, 1.0)
	return float(s.fear) * fall + (SHAKEN_FEAR if shaken() else 0.0)


func _nerve() -> float:
	return float(brain.dials.get("nerve", 0.5))


func _nosy() -> float:
	return float(brain.dials.get("nosy", 0.5))


func _duty() -> float:
	return float(brain.dials.get("duty", 0.5))


## Over in a moment (hours went by; he's been sent elsewhere): no come-back walk, shaken if it got
## that far.
func drop(keep_shaken := true) -> void:
	if stage == Stage.NONE:
		return
	if keep_shaken and stage in [Stage.ACT, Stage.BACK]:
		_mark_shaken()
	_give_up_run()
	far_down = null
	stage = Stage.NONE
	_route.clear()
	_way_ask = null
	_target = Vector3.INF
	if brain.mood in [CivilianBrain.Mood.ALARMED, CivilianBrain.Mood.WATCHING, CivilianBrain.Mood.RUNNING, CivilianBrain.Mood.COWERING]:
		brain.mood = CivilianBrain.Mood.SHAKEN


func forget() -> void:
	drop(false)
	far_down = null
	patient = null
	shaken_since = -1.0
	_shaken_s = 0.0


## His tick: true while the reaction has him (his chore stopped, his feet and pose its).
func step(delta: float) -> bool:
	if _shaken_s > 0.0:
		_shaken_s -= delta
	if stage == Stage.NONE:
		return false
	_t += delta
	quiet += delta
	match stage:
		Stage.START:
			if Engine.get_physics_frames() < start_frame:
				return true  # it hasn't reached him (or he hasn't taken it in): as he was, but held
			if _t < 0.0:
				return true
			_enter(Stage.LOOK)
			_look_for = lerpf(LOOK_FOR.x, LOOK_FOR.y, _rng.randf()) * (0.5 if fear > 1.0 else 1.0)
			if kind == &"shot" and fear <= _nerve():
				_bark("react.shot_far")  # heard, not seen: he says so (a frightened man cries out instead)
			body.set_pose(&"wary")
			_attend(at)
		Stage.LOOK:
			body.set_pose(&"wary")
			body.face(_look_point())
			_attend(_look_point())
			if _t >= _look_for:
				_read()
				_decide()
				_enter(Stage.ACT)
		Stage.ACT:
			if choice == &"run" and not told:
				if _run_step(delta):
					return true
			elif _run_later:
				if _try_run():
					return true
				if not _run_later and choice != &"help" and _duty() >= 0.6 and _duty() >= _nosy() and _may_help():
					_help()  # another's gone for help: he goes to the man
			_act(delta)
			if quiet >= _calm_need and choice == &"carry_on":
				_end()  # a breath, and back to it
				brain.mood = CivilianBrain.Mood.CALM
				return false
			if quiet >= _calm_need:
				_enter(Stage.BACK)
				_wait = lerpf(LOOK_ROUND.x, LOOK_ROUND.y, _rng.randf())
		Stage.BACK:
			brain.mood = CivilianBrain.Mood.SHAKEN
			body.set_pose(&"stand")
			# A look round first: toward it, then away.
			var p := _look_point()
			var y := deg_to_rad(50.0 * sin(_t * 1.7))
			body.face(body.global_position + (p - body.global_position).rotated(Vector3.UP, y))
			if _t >= _wait:
				if choice in [&"hide", &"flee"]:
					# Who fired, if he saw (#1213: "Is he gone?" with the man 6 m off): to his face, or of him.
					var by := brain.saw_shooter()
					var on := "react.back"
					if by != null:
						# (Its words are of a man with a gun, #2230: not of two at their fists.)
						on = "react.back.you" if brain._to_his_face(by) else ("react.back.saw" if Speech.holds(&"shots", 300, body) else "react.back")
					if brain._gun_on_me() or not _bark(on):
						brain.say_relief()  # (a gun on him: a covered man's line, never "Is he gone?", #1529)
				# Come back to himself, a man down he saw and nobody gone for help: he goes now.
				if choice != &"run" and _try_run():
					_enter(Stage.ACT)
					return true
				_end()
				return false
	return true


func _end() -> void:
	_mark_shaken()
	_give_up_run()
	far_down = null
	# Back to his spot whatever he chose, if he's off it (#1184: a man who'd backed off to watch a shot
	# from a distance was left standing in the street, 24.8 m from his post, for the rest of the night).
	if brain.post != Vector3.INF and body.global_position.distance_to(brain.post) > 0.5:
		brain.returning = true
	stage = Stage.NONE
	_route.clear()
	_way_ask = null
	_target = Vector3.INF


func _enter(s: Stage) -> void:
	stage = s
	_t = 0.0


func _look_point() -> Vector3:
	if who != null and is_instance_valid(who) and brain.senses != null and brain.senses.sees(who):
		return who.global_position + Vector3.UP * 1.3
	return at + Vector3.UP * 0.5 if at.y < body.global_position.y + 0.5 else at


func _attend(p: Vector3) -> void:
	var life := body.get_node_or_null(^"FaceLife") as FaceLife
	if life:
		life.attend_to(p)


## The look: what can he make out now? The shooter in sight; a man down he saw.
func _read() -> void:
	if brain.senses == null:
		return
	if kind == &"shot" and who != null and is_instance_valid(who) and brain.senses.sees(who):
		kind = &"shot_seen"
		fear = maxf(fear, _fear_of(kind, distance))
	# (Valid first, never `down != null`: a freed man equals null, and `is` on him is a script error.)
	if not is_instance_valid(down) or body.global_position.distance_to(down.global_position) > float(STIMULI[&"down"].reach) * 1.5:
		down = null
	# Back on his feet: no man down any more (#1677: Earl, up in 7 s, still a man down for the next fright).
	if down is HumanBody and _up(down as HumanBody):
		down = null
	if not is_instance_valid(far_down) or (far_down is HumanBody and _up(far_down as HumanBody)):
		far_down = null


static func _up(m: HumanBody) -> bool:
	return is_instance_valid(m) and m.physiology.alive and not m.limp and not m.prone


## The choice, by his dials against the fear (the brief's table, §4).
## A steady man's remark by what it was (`react.steady.<this>`).
const STEADY_ON := {&"shot": &"shot", &"shot_seen": &"shot", &"at_me": &"shot", &"blast": &"blast", &"down": &"down",
		&"gun": &"shot", &"hush": &"brawl", &"shove": &"brawl"}


func _decide() -> void:
	if not is_instance_valid(who):
		who = null  # (ridden off, or taken up, since he last looked)
	var nerve := _nerve()
	var nosy := _nosy()
	var duty := _duty()
	var scared := fear > nerve
	var shots_lately := brain.senses != null and not brain.senses.last_sound([&"gunshot"], SHOOTER_GONE).is_empty()
	_target = Vector3.INF
	_route.clear()
	_way_ask = null
	_arrived = false
	_wait = 0.0
	_speed = WALK
	_run_later = false
	errand = {}
	told = false
	_calm_need = CALM_WATCH + CALM_WATCH_NOSY * nosy
	if brain.steady():
		# Nerves of steel (#1312): whatever it is, he carries on as he was, and may say so.
		choice = &"carry_on"
		_calm_need = lerpf(BREATH.x, BREATH.y, _rng.randf())
		brain._steady_says("react.steady." + String(STEADY_ON.get(kind, &"shot")))
		var refuge := _refuge() if brain.hurt and body.physiology.can_stand() else Vector3.INF
		if refuge != Vector3.INF:
			choice = &"back_away"  # hit, he takes himself in to a door, at a walk: he doesn't hurry about it
			_go(refuge, WALK)
		return
	if float(brain.dials.get("ducks", 0.0)) > 0.0 and (scared or kind == &"hush") and not brain.hurt:
		# The piano player: stops and ducks where he is, and comes up when it's been quiet a while.
		choice = &"hide"
		_calm_need = DUCK_CALM
	elif kind == &"hush":
		choice = &"watch"
		_calm_need = CALM_GUN
	elif kind == &"gun":
		choice = &"back_away" if scared else &"watch"
		_bark("react.gun", {"who_you": who is Player, "to": who})
		_calm_need = CALM_GUN
		if scared:
			var away := body.global_position - at
			away.y = 0.0
			_go(body.global_position + (away.normalized() if away.length() > 0.1 else -body.global_basis.z) * BACK_AWAY, WALK)
	elif scared:
		_calm_need = CALM_HIDE + CALM_HIDE_NERVE * (1.0 - nerve)
		var refuge := _refuge()
		# (Hurt, #1116: he goes for it at a walk if he can't run, not cowering where he was shot.)
		var can_go := body.physiology.can_run() or brain.hurt and body.physiology.can_stand()
		if refuge != Vector3.INF and can_go and kind != &"down":
			choice = &"flee"
			_go(refuge, RUN if body.physiology.can_run() else WALK)
			if kind == &"blast":
				_wait = 2.5  # flat first, then runs from it
		elif kind == &"down":
			choice = &"carry_on"  # stops, turns away
			_calm_need = lerpf(BREATH.x, BREATH.y, _rng.randf()) * 2.0
		else:
			choice = &"hide"
		if choice in [&"flee", &"hide"]:
			if choice != &"flee" or not _bark("react.flee"):
				brain.say(&"cower")
	elif _runner_kind() and not shots_lately and not _on_errand() and _try_run():
		pass  # off for help (the one runner)
	elif down != null and duty >= 0.6 and duty >= nosy and not shots_lately and body.physiology.can_run() and _may_help():
		_help()
	elif down != null and nosy >= 0.5:
		choice = &"gawk"
		_go(_ring(down.global_position, GAWK_RING.x, GAWK_RING.y), WALK)
	elif kind != &"down" and (nosy >= 0.5 or duty >= 0.7):
		choice = &"gawk"
		var near := WATCH_SHOT if kind in [&"shot_seen", &"blast", &"at_me"] else 8.0
		if kind == &"blast" and duty < 0.7:
			_wait = BLAST_NOSY_AFTER
			_calm_need = maxf(_calm_need, BLAST_NOSY_AFTER + CALM_WATCH)
		if kind == &"blast" and duty >= 0.7:
			near = 8.0
			_speed = HURRY
		var d := body.global_position.distance_to(at)
		if d > near:
			# Toward it, but only so far (to a door, a corner): never all the way.
			var r := maxf(near, d - TOWARD_AT_MOST)
			_go(_ring(at, r, r + 1.5), WALK * (0.8 if duty > nosy else 1.0) if _speed == WALK else _speed)
		else:
			choice = &"watch"
			if kind in [&"shot_seen", &"at_me"] and d < near:
				_go(_ring(at, near, near + 2.0), WALK)  # back off to watch from a distance
	else:
		choice = &"carry_on"
		_calm_need = lerpf(BREATH.x, BREATH.y, _rng.randf())
	if choice == &"gawk" and _target == Vector3.INF:
		choice = &"watch"
	if choice in [&"gawk", &"help", &"back_away"] and _on_errand():
		choice = &"watch"
		_target = Vector3.INF
		_route.clear()
		_way_ask = null
	# Would have run but for the shots still going: once they stop, he may yet.
	_run_later = choice != &"run" and choice in [&"watch", &"gawk", &"carry_on", &"help"] and _runner_kind() and shots_lately


# --- Running for help (step 6) ------------------------------------------------------------------------

## Could he be the runner: calm, dutiful, able, not the doctor, a man down he saw, someone to run to?
func _runner_kind() -> bool:
	if brain.fetch == null:
		return false
	var m: Node3D = down if down != null and is_instance_valid(down) else (far_down if far_down != null and is_instance_valid(far_down) else null)
	patient = m as HumanBody
	return patient != null and (fear <= _nerve() or stage == Stage.BACK) and _duty() >= FetchHelp.RUNNER_DUTY and body.physiology.can_run() \
			and not FetchHelp.is_doctor(body)


## Did he see this man down (near or far)?
func saw_down(man: Node3D) -> bool:
	return man != null and (down == man or far_down == man)


## Does his news have a shot in it: one he knew of before he set off, lately (#1677: a shot into the wall
## heard on his way became "Man shot" for a man tipped out of his chair).
func shot_news() -> bool:
	return _shot_frame <= _off_frame and Engine.get_physics_frames() - _shot_frame < int(SHOT_TOLD * Engine.physics_ticks_per_second)


## Off for help if there's someone to run to and he's the one (FetchHelp.claim): true if he's off.
func _try_run() -> bool:
	_run_later = false
	if not _runner_kind() or _on_errand():
		return false
	if brain.senses != null and not brain.senses.last_sound([&"gunshot"], SHOOTER_GONE).is_empty():
		_run_later = true
		return false
	var man := patient
	var e := brain.fetch.errand_for(man)
	if e.is_empty() or not brain.fetch.claim(man, brain):
		return false
	choice = &"run"
	errand = e
	told = false
	_off_frame = Engine.get_physics_frames()
	_breathing = man.physiology.alive
	_calm_need = INF
	_run_look = RUN_LOOK
	_go(_errand_point(), RUN, true)
	brain.fetch.running(man, StringName(e.to), _route_length())
	brain.say_line(brain.fetch.off_line(StringName(e.to), String(man.person_id)), {"tier": Speech.Tier.VIOLENCE, "key": "fetch.off"})
	return true


## Where he's running: the man himself if he's out and (for Harlan) in sight, else the door or
## the place he was last seen.
func _errand_point() -> Vector3:
	# (Untyped: the book can put the doctor away while he's run for, and a freed man won't go in a typed one, #2233.)
	var it: Variant = errand.get("man")
	var who_to: Node3D = it if is_instance_valid(it) else null
	if who_to != null:
		if errand.to == &"doctor" or (brain.senses != null and brain.senses.sees(who_to)):
			return who_to.global_position
	return errand.at


func _route_length() -> float:
	var m := 0.0
	var from := body.global_position
	for p: Vector3 in _route:
		m += from.distance_to(p)
		from = p
	return m


## The run: on to him, following him if he moves; there, he tells it. False when he's told it (the
## act takes him on from there: he watches, then comes back).
func _run_step(delta: float) -> bool:
	var man := patient if patient != null and is_instance_valid(patient) else null
	if man == null:
		_give_up_run()
		choice = &"watch"
		_calm_need = CALM_WATCH
		return false
	_run_look -= delta
	if _run_look <= 0.0:
		_run_look = RUN_LOOK
		var p := _errand_point()
		if p.distance_to(_target) > RUN_RETARGET:
			_go(p, RUN)
	var to_point := _errand_point()
	var near := Vector2(body.global_position.x - to_point.x, body.global_position.z - to_point.z).length() < FetchHelp.ARRIVE
	if near or _arrived:
		if errand.to == &"harlan" and not near:
			# Not where he was seen, nor in sight: the doctor, the acting law, then.
			var doc := brain.fetch.doctor_errand()
			if not doc.is_empty():
				errand = doc
				errand["to"] = &"doctor"
				brain.fetch.running(man, &"doctor", _route_length())
				_go(_errand_point(), RUN)
				return true
		told = true
		var shot := shot_news()
		body.set_pose(&"stand")
		var it: Variant = errand.get("man")
		body.face((it as Node3D).global_position + Vector3.UP * 1.5 if is_instance_valid(it) else to_point)
		brain.fetch.arrived(man, brain, StringName(errand.to), shot, _breathing)
		_target = Vector3.INF
		_route.clear()
		_way_ask = null
		_arrived = true
		quiet = 0.0
		_calm_need = CALM_WATCH
		return false
	_act(delta)
	return true


## Dropping a run he hadn't finished: the event's free for another.
func _give_up_run() -> void:
	if choice == &"run" and not told and brain.fetch != null and patient != null and is_instance_valid(patient):
		brain.fetch.gave_up(patient, brain)


## The man down is one to go to and call the doctor for: alive, and not a scene's to answer
## (FetchHelp.wants_help, #1248: not a dead man, nor Earl while No Law's carry has the room's answer).
func _may_help() -> bool:
	var man := down as HumanBody if down != null and is_instance_valid(down) else null
	if man == null:
		return false
	if brain.fetch != null:
		return brain.fetch.wants_help(man)
	return man.physiology.alive


## To the man down, down beside him.
func _help() -> void:
	if not _may_help() or not body.physiology.can_run():
		return
	choice = &"help"
	_calm_need = CALM_WATCH + CALM_WATCH_NOSY * _nosy()
	var from := body.global_position - down.global_position
	from.y = 0.0
	_go(down.global_position + (from.normalized() if from.length() > 0.1 else Vector3.FORWARD) * 0.9, HURRY)
	if not _bark("react.doc"):
		brain.say(&"help")


## A refuge this near the saloon's room (m) is its own door (its place stands on the walk outside it).
const ROOM_DOOR := 3.0


## Where he'd run: the nearest of his refuges (his door, the store, the saloon) that isn't toward
## it, within REFUGE_REACH.
func _refuge() -> Vector3:
	var me := body.global_position
	var threat := at
	if who != null and is_instance_valid(who) and brain.senses != null and brain.senses.sees(who):
		threat = who.global_position
	var best := Vector3.INF
	var best_d := REFUGE_REACH
	# In the saloon's room, its own door's no refuge: he's indoors already (#1248: the barkeep, the
	# storekeeper, the miner and Earl ran to saloon B's door and cowered in it, and you with Earl on
	# your shoulder were held there).
	var room: SaloonRoom = brain.fetch.folk.room if brain.fetch != null and brain.fetch.folk != null and is_instance_valid(brain.fetch.folk) else null
	var indoors := room != null and room.inside(me)
	for r: Vector3 in brain.refuges:
		var d := me.distance_to(r)
		if d >= best_d:
			continue
		if indoors and room.inside(r, ROOM_DOOR):
			continue
		# Not by way of it: the way there passes no nearer the threat than most of his distance now.
		var a := Vector2(me.x, me.z)
		var b := Vector2(r.x, r.z)
		var c := Vector2(threat.x, threat.z)
		var on := Geometry2D.get_closest_point_to_segment(c, a, b)
		if on.distance_to(c) < a.distance_to(c) * 0.6:
			continue
		best_d = d
		best = r
	return best


## A point on a ring of `lo`..`hi` m round `c`, on his side of it, a little to one side.
func _ring(c: Vector3, lo: float, hi: float) -> Vector3:
	var from := body.global_position - c
	from.y = 0.0
	if from.length() < 0.1:
		from = Vector3.FORWARD
	var dir := from.normalized().rotated(Vector3.UP, deg_to_rad(_rng.randf_range(-25.0, 25.0)))
	var p := c + dir * _rng.randf_range(lo, hi)
	p.y = body.global_position.y
	return p


func _on_errand() -> bool:
	var since := float(Engine.get_physics_frames() - brain.sent_frame) / Engine.physics_ticks_per_second
	return since < ERRAND and brain.post != Vector3.INF and body.global_position.distance_to(brain.post) > 1.0


## Off to `point`. By the town's places when it's further than a step, the way asked a piece a tick
## under the shared budget (`Waypoints.WayAsk.step_shared`; #1604: whole, a crowd's townsfolk running
## at the first shots were 10-12 ms of one tick): till it's found he keeps on the way he was on (none,
## and he stands those ticks, as a man taking it in). `now`: the way at once (its length is wanted).
func _go(point: Vector3, speed: float, now := false) -> void:
	_target = point
	_speed = speed
	_way_ask = null
	if brain.places != null and body.global_position.distance_to(point) > 1.5:
		if Waypoints.spread and not now:
			_way_ask = FireFlight.route_ask(brain.places, body, point)
			if _way_ask != null and not _way_ask.step_shared():
				_stuck = 0.0
				_arrived = false
				return
			_route = FireFlight.route_found(_way_ask, point)
			_way_ask = null
		else:
			_route = FireFlight.route(brain.places, body, point)
	else:
		_route.clear()
		_way_ask = null
		_route.append(point)
	_stuck = 0.0
	_detours = 0
	_last = body.global_position
	_arrived = false


## The way `_go` is asking stepped; found, he takes it.
func _step_way() -> void:
	if _way_ask == null or not _way_ask.step_shared():
		return
	_route = FireFlight.route_found(_way_ask, _target)
	_way_ask = null
	_stuck = 0.0
	_detours = 0
	_last = body.global_position


func _act(delta: float) -> void:
	var p := _look_point()
	if _wait > 0.0:
		_wait -= delta
		if choice == &"flee":
			brain.mood = CivilianBrain.Mood.COWERING
			body.set_pose(&"cower")
		else:
			brain.mood = CivilianBrain.Mood.WATCHING
			body.set_pose(&"stand")
			body.face(p)
		return
	if not _arrived and _target != Vector3.INF:
		_step_way()
		if not body.physiology.can_stand():
			_arrived = true
		elif _route.is_empty():
			body.set_pose(&"stand")  # his way still being asked, and none before it
			body.face(p)
			return
		else:
			brain.mood = CivilianBrain.Mood.RUNNING if _speed > 2.4 else CivilianBrain.Mood.WATCHING
			body.set_pose(&"stand")
			var there := body.walk_to(_route[0], _speed, delta)
			if body.global_position.distance_to(_last) < 0.01 * 60.0 * delta:
				_stuck += delta
			else:
				_stuck = maxf(_stuck - delta, 0.0)
			_last = body.global_position
			if not there and _stuck > 1.0 and _detours < 4:
				# Caught on something (a rail, a trough, a porch's edge): a sidestep round it, one way
				# then the other, as running from a fire (the playtest: men who ran 2-8 m and cowered
				# in the open, caught on the way to their door).
				var to := _route[0] - body.global_position
				to.y = 0.0
				var side := Vector3(-to.z, 0.0, to.x).normalized() * (1.0 if _detours % 2 == 0 else -1.0)
				_route.push_front(body.global_position + side * 1.2 * (1.0 + floorf(_detours / 2.0)) + to.normalized() * 0.3)
				_detours += 1
				_stuck = 0.0
			elif there or _stuck > 2.0:
				_route.pop_front()
				_stuck = 0.0
				if there:
					_detours = 0
				if _route.is_empty() and _way_ask == null:
					_arrived = true
			if choice == &"back_away":
				body.face(p)  # backs off, his eyes on the gun
			return
	match choice:
		&"flee", &"hide":
			brain.mood = CivilianBrain.Mood.COWERING
			body.set_pose(&"cower")
		&"help":
			brain.mood = CivilianBrain.Mood.WATCHING
			if down != null and is_instance_valid(down):
				body.face(down.global_position)
			body.set_pose(&"tend")
		&"run":
			brain.mood = CivilianBrain.Mood.WATCHING
			body.set_pose(&"stand")  # told: he stands by the man he told
		&"carry_on":
			brain.mood = CivilianBrain.Mood.WATCHING
			body.set_pose(&"stand")
			if kind == &"down":
				body.face(body.global_position * 2.0 - p)  # turns away from it
			else:
				body.face(p)
		_:
			brain.mood = CivilianBrain.Mood.WATCHING
			body.set_pose(&"stand")
			body.face(down.global_position + Vector3.UP * 0.3 if down != null and is_instance_valid(down) else p)
			if choice == &"gawk" and not _said and _arrived:
				_said = true
				var dm := down as HumanBody if down != null and is_instance_valid(down) else null
				if dm == null:
					brain.say(&"gawk_shot")  # nobody down that he knows of: no "Is he dead?"
				elif not _bark("react.ring", _news_of(dm)):
					brain.say(&"gawk")


## A bark for this stage (TownBarks via his brain's `bark`, ValleyFolk.bark_for): true if he said one.
func _bark(on: String, extra: Dictionary = {}) -> bool:
	return brain.bark.is_valid() and brain.may_speak() and bool(brain.bark.call(brain, on, extra))


## What his own news holds of `man` down (whom known, Harlan firing), for the ring's lines.
func _news_of(man: HumanBody) -> Dictionary:
	var f := brain.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if brain.is_inside_tree() else null
	if f == null or man == null:
		return {"whom": false}
	return f.news_of_down(body.person_id, man.person_id)


func _mark_shaken() -> void:
	var day := _clock()
	shaken_since = float(day.get(&"time_of_day")) if day != null else 0.0
	_shaken_s = SHAKEN_SECONDS


func _clock() -> Node:
	if _day == null or not is_instance_valid(_day):
		_day = body.get_tree().get_first_node_in_group(&"day_cycle") if body.is_inside_tree() else null
	return _day


func describe() -> String:
	if stage == Stage.NONE:
		return "shaken" if shaken() else ""
	return "%s %s at %.0f m (fear %.2f)%s%s" % [String(Stage.keys()[stage]).to_lower(), kind, distance, fear,
			(": " + String(choice)) if choice != &"" else "",
			(" for %s%s" % [errand.get("to", ""), ", told" if told else ""]) if choice == &"run" else ""]
