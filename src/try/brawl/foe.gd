class_name TryBrawlFoe
extends RefCounted
## `try brawl` (#2141): one man in a fist fight with you. The brawl takes him off his own brain while it
## lasts (CivilianBrain.held, the game's own way a scene holds a man: his senses still take it all in, his
## brain has him again from where he stands when it lets go), and gives him back when it's over: he's
## down, he's had enough, or you've walked off.
##
## His side is his mind's (port: ChatGPT's lab gave its man none): his will to fight from his temper, nerve and
## drink, less his fear of you (TownTrouble.mind_of where the valley's folk know him), worn down by every blow
## he takes. Over `fights_at` he swings (the lab's drill 03 swing: wind to 0.78 s, drive from 1.04, done by
## 1.29) and, hot enough, takes you by the shirt; between, he covers up; under, he backs off and goes. Held,
## he fights your hold by the lab's contest (resistance/contest.gd). A blow's harm is the game's
## (HumanBody.take_blow: the bruise, the nose, the concussion that drops him); his head and trunk take it
## by ChatGPT's BRW-10 jaw punch (TryBrawlReact), laid on his pose.

var man: HumanBody
var brain: CivilianBrain
## His, if he's one of the strangers (`brain` is null then): it leaves his body to the brawl while `fists`.
var outlaw: OutlawBrain
var player: Player
var brawl: TryBrawl
## What his will is now (0..1) and what the fight's numbers made him (`mind`).
var will := 0.5
var mind := {}
## How strong he is against you (1: a man your size, unhurt, sober).
var strength := 1.0
## &"square" (facing you, fists), &"cover", &"backing", &"down", &"done".
var state := &"square"
## His swing: seconds into it (<0: none), and till the next.
var swing_t := -1.0
var next_swing := 1.2
## His guard (0..1) and how long he keeps it up.
var cover := 0.0
var cover_s := 0.0
## His grip on you (s left, <=0 none) and how far you've got out of it.
var holds_you := 0.0
var _escape := 0.0
var _his_swung := false
var _grab_in := 0.0
## Your hold on him: the contest (resistance/contest.gd).
var pressure := 0.0
var _pv := 0.0
var slip := 0.0
var _held_t := 0.0
var need_up := false
var _away := 0.0
var _was_held := false
var _folk: ValleyFolk
var _folk_was := &""
var _rng := RandomNumberGenerator.new()
var blows := 0
## How long there's been no fight in him (s: backing off, or on the floor); 0 while he's in it (#2231).
var quit_s := 0.0
## The fight's two quiet ends (#2206, the long run: a fight you were losing, or had stopped, never ended): his
## blows on you since your last on him, and how long since you last went at him (a punch thrown, a hold).
var unanswered := 0
var quiet := 0.0
## He's seen your haymaker coming (decided once a wind) and has his arms up for it.
var _reads_it := false
var _backed := 0.0
var _wind_seen := false
## Put down hurt: the fight ended with him on the floor (the room's "down" line, the log).
var laid_out := false
## Lines said this fight (a line once).
var said := {}


## May the brawl fight `m`? A townsman on his feet, awake, not a scene's (its cast is its own), or one of the
## strangers with no gun in his hand (#2286, TownStrangers); never Joe
## (#1937, "Joe is never a joke and never a prop") and not Kett here (No Justice's brawl is #2098's).
static func may_fight(m: HumanBody) -> bool:
	if m == null or not is_instance_valid(m) or not m.is_inside_tree() or not m.physiology.alive:
		return false
	if m.person_id in [&"joe", &"kett"] or m.carried or m.dragged_by != null:
		return false
	var o := m.get_node_or_null(^"Brain") as OutlawBrain
	if o != null and TownStrangers.is_one(m.person_id):
		return o.mood == OutlawBrain.Mood.CALM and (m.held_gun == null or m.gun_holstered) and not o.held and not o.fists
	var b := m.get_node_or_null(^"Brain") as CivilianBrain
	if b == null or b.held:
		return false  # an outlaw, Joe, a man a scene holds: not the brawl's
	if SceneHold.answers_for(&"arrest", m):
		return false
	return true


func _init(m: HumanBody, p: Player, owner: TryBrawl) -> void:
	man = m
	player = p
	brawl = owner
	brain = m.get_node_or_null(^"Brain") as CivilianBrain
	outlaw = m.get_node_or_null(^"Brain") as OutlawBrain
	_rng.seed = hash(String(m.person_id)) ^ 0x2141
	_take()


func _take() -> void:
	if brain != null and not brain.held:
		brain.held = true
		_was_held = true
	if outlaw != null:
		outlaw.fists = true
		outlaw.fists_won = false
	_folk = player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if player.is_inside_tree() else null
	if _folk != null and _folk.state.get(man.person_id) == &"in":
		_folk.state[man.person_id] = &"called"
		_folk_was = &"in"
	mind = _mind()
	var f: Dictionary = TryBrawl.cfg("foe").fight
	will = clampf(float(f.temper) * float(mind.temper) + float(f.nerve) * float(mind.nerve) \
			+ (float(f.drunk) if bool(mind.drunk) else 0.0) + float(f.fear) * float(mind.fear) \
			+ float(f.noise) * (_rng.randf() * 2.0 - 1.0), 0.0, 1.0)
	var arms := minf(man.physiology.muscle_strength("arm", "r"), man.physiology.muscle_strength("arm", "l"))
	strength = man._body_mass() / 80.0 * arms * (0.85 if bool(mind.drunk) else 1.0)
	var fo := TryBrawl.cfg("foe")
	next_swing = _rng.randf_range(float(fo.swing_every[0]), float(fo.swing_every[1])) * 0.6
	_grab_in = float(fo.grab_every) * _rng.randf_range(0.6, 1.2)
	state = &"square" if will >= float(fo.covers_at) else &"backing"


## His mind's inputs: the town's where it knows him (TownTrouble.mind_of), else his brain's dials.
func _mind() -> Dictionary:
	if _folk != null and _folk.happen != null and _folk.happen.trouble != null and (_folk.people.has(man.person_id) or outlaw != null):
		return _folk.happen.trouble.mind_of(man.person_id, {})
	var d: Dictionary = brain.dials if brain != null else {}
	return {"nerve": float(d.get("nerve", 0.5)), "temper": float(d.get("temper", 1.0 - float(d.get("duty", 0.5)))),
			"drunk": man.has_meta(&"drunk") and bool(man.get_meta(&"drunk")), "fear": 0.0}


## The fight's over for him: his brain has him again from where he stands.
func release() -> void:
	if _was_held and brain != null and is_instance_valid(brain):
		brain.held = false
	_was_held = false
	if outlaw != null and is_instance_valid(outlaw):
		outlaw.fists = false
	if _folk != null and is_instance_valid(_folk) and _folk_was == &"in" and _folk.state.get(man.person_id) == &"called":
		_folk.state[man.person_id] = &"in"
		_folk._due[man.person_id] = true
	_folk_was = &""
	state = &"done"


func fights() -> bool:
	return will >= float(TryBrawl.cfg("foe").fights_at)


## A blow landed on him (`joules` on the part, `hard`: a haymaker), from `dir`.
func took(joules: float, hard: bool, side: float) -> void:
	blows += 1
	unanswered = 0
	quiet = 0.0
	var fo := TryBrawl.cfg("foe")
	will = clampf(will + float(fo.per_hard if hard else fo.per_blow), 0.0, 1.0)
	TryBrawlReact.took(man, joules, side)
	swing_t = -1.0  # (it takes the swing out of him)
	next_swing = maxf(next_swing, 0.6)
	# The lab's counter (contest.gd): a punch landed while you hold him resets his fight and he covers.
	if brawl.holding_man() == man:
		_held_t = 0.0
		pressure *= 0.3
		cover_s = float(TryBrawl.cfg("contest").cover_s)
	elif not fights():
		cover_s = float(TryBrawl.cfg("contest").cover_s)
	if will < float(fo.covers_at) and state != &"down":
		state = &"backing"


func step(delta: float) -> void:
	quit_s = quit_s + delta if state in [&"backing", &"down"] else 0.0
	if man == null or not is_instance_valid(man) or not man.physiology.alive:
		state = &"done"
		return
	if outlaw != null and outlaw.mood != OutlawBrain.Mood.CALM and not man.limp:
		state = &"done"  # (given up, run, or gone for his gun: it's no fist fight now)
		holds_you = 0.0
		return
	if man.limp or man.rising:
		state = &"down"
		holds_you = 0.0
		swing_t = -1.0
		# Put down hurt (knocked cold, or too hurt to bounce up: not `rise_ok`'s unhurt fall), the fight's over
		# for him and his own brain has him again: it gets him up when he can stand, or has him call for help
		# (#2206: held by the brawl, the loudmouth lay awake on the saloon floor for an hour of the clock).
		if man.limp and not man.rise_ok:
			laid_out = true
			state = &"done"
		return
	if state == &"down":
		# Up again: it took something out of him.
		will = clampf(will - 0.25, 0.0, 1.0)
		state = &"square" if will >= float(TryBrawl.cfg("foe").covers_at) else &"backing"
	if not man.physiology.is_conscious():
		return
	var fo := TryBrawl.cfg("foe")
	var to_you := player.global_position - man.global_position
	to_you.y = 0.0
	var d := to_you.length()
	# Walked off and left him: it's over.
	_away = _away + delta if d > float(fo.give_up_m) else 0.0
	if _away > float(fo.give_up_s):
		state = &"done"
		return
	var held := brawl.gripping(man)
	if not held and man.stumbling <= 0.0:
		man.face(player.global_position + Vector3.UP * 1.5)
	# The quiet ends (#2206). You've stopped going at him (no punch thrown his way, no hold): a man who'd had
	# enough steps off after `let_be_s`; a man still fighting who has landed `point_blows` on you unanswered, or
	# swung at your guard for `point_s`, has made his point and leaves it there.
	quiet = 0.0 if held or brawl.winding() or brawl.punching() else quiet + delta
	if state == &"square" and holds_you <= 0.0 and swing_t < 0.0:
		if not fights() and quiet >= float(fo.get("let_be_s", 3.0)):
			state = &"backing"
		elif fights() and (unanswered >= int(fo.get("point_blows", 3)) or quiet >= float(fo.get("point_s", 12.0))):
			if outlaw != null:
				outlaw.fists_won = true
			brawl.say_once(self, "point")
			brawl.log.append(["made_his_point", man.person_id, unanswered])
			state = &"done"
			return
	cover_s = maxf(cover_s - delta, 0.0)
	# A wound haymaker is there to be seen (#2206: it put every man down in one, a 1.1 s fight): a man still
	# fighting, on his feet and not mid-swing reads it by his nerve, once a wind, and gets his arms up in its way.
	var wind := brawl.winding()
	if wind and not _wind_seen:
		# (staggered by the jab before it, he's half as likely to: the jab sets it up)
		_reads_it = fights() and swing_t < 0.0 and not held \
				and _rng.randf() < clampf(float(fo.get("reads_hay", 0.3)) + float(fo.get("reads_nerve", 0.5)) * float(mind.get("nerve", 0.5)), 0.0, 0.95) \
				* (float(fo.get("reads_staggered", 0.5)) if man.stumbling > 0.0 else 1.0)
	elif not wind and not brawl.punching():
		_reads_it = false
	_wind_seen = wind
	var want_cover := cover_s > 0.0 or _reads_it or (state != &"backing" and not fights() and wind)
	var cs: Dictionary = TryBrawl.cfg("fists")
	cover = move_toward(cover, 1.0 if want_cover else 0.0, delta / float(cs.cover_s if want_cover else cs.uncover_s))
	if cover > 0.01:
		_cover_hands()
	if held:
		_contest(delta)
		_cuff_hands()
	else:
		pressure = 0.0
		slip = maxf(slip - delta, 0.0)
		_held_t = 0.0
	if holds_you > 0.0:
		_hold_you(delta)
		return
	match state:
		&"backing":
			# Had enough: a step or two off, and then his own brain has him (his fear of you takes him off).
			# (`back_s` at the most, #2206: backed against the bar he never got his two metres, and stood in the
			# fight for half a minute more)
			_backed = _backed + delta if not held else 0.0
			if d < 2.2 and man.stumbling <= 0.0 and not held and _backed < float(fo.get("back_s", 2.5)):
				man.walk_to(man.global_position - to_you.normalized() * 1.0, 1.4, delta, false)
			elif not held:
				state = &"done"
		&"square":
			if fights() and (not held or brawl.one_hand()):
				_square(delta, d, held)


## Squared up and fighting: in to reach, and a swing when he's ready; hot enough, he grabs you.
func _square(delta: float, d: float, held: bool) -> void:
	var fo := TryBrawl.cfg("foe")
	if not held and swing_t < 0.0 and d > float(fo.reach_m) and man.stumbling <= 0.0:
		man.walk_to(player.global_position, float(fo.close_speed), delta, true)
	if swing_t >= 0.0:
		_swing(delta)
		return
	next_swing -= delta * (1.3 if bool(mind.get("drunk", false)) else 1.0)
	_grab_in -= delta
	if d <= float(fo.reach_m) + 0.1 and next_swing <= 0.0 and cover_s <= 0.0:
		if not held and float(mind.get("temper", 0.0)) >= float(fo.grab_temper) and _grab_in <= 0.0 \
				and brawl.holding_man() == null and brawl.held_by == null:
			_grab_you()
			return
		swing_t = 0.0
		_his_swung = false
		brawl.say_once(self, "swing")


## His swing (defense.gd's drill 03): wind his right back, drive it at your head; it lands at `swing_drive`
## unless your guard's up (cover: crouch) and in its way.
func _swing(delta: float) -> void:
	var fo := TryBrawl.cfg("foe")
	swing_t += delta
	var head := player.camera.global_position if player.camera else player.global_position + Vector3.UP * 1.6
	var sh := man.global_transform * Vector3(-0.2, 1.42, 0.12)
	var k := 0.0
	var at := sh
	if swing_t < float(fo.swing_wind):
		k = smoothstep(0.0, float(fo.swing_wind), swing_t) * 0.7
		at = man.global_transform * Vector3(-0.28, 1.45, 0.25)
	elif swing_t < float(fo.swing_drive):
		var u := (swing_t - float(fo.swing_wind)) / (float(fo.swing_drive) - float(fo.swing_wind))
		k = 0.7 + 0.3 * u
		at = (man.global_transform * Vector3(-0.28, 1.45, 0.25)).lerp(head, smoothstep(0.0, 1.0, u))
	else:
		k = 1.0 - smoothstep(float(fo.swing_drive), float(fo.swing_end), swing_t)
		at = head
	man.reach_to("r", at, (head - sh).normalized(), k)
	if not _his_swung and swing_t >= float(fo.swing_drive):
		_his_swung = true
		var d := player.global_position.distance_to(man.global_position)
		if d <= float(fo.reach_m) + 0.25:
			brawl.hit_by(self, brawl.guard >= float(fo.guard))
	if swing_t >= float(fo.swing_end):
		swing_t = -1.0
		next_swing = _rng.randf_range(float(fo.swing_every[0]), float(fo.swing_every[1])) \
				* lerpf(1.2, 0.7, float(mind.get("temper", 0.5)))


## He takes you by the shirt: you're slowed, he swings with his other hand, then shoves you off. The same grab
## (both fists) breaks it.
func _grab_you() -> void:
	holds_you = float(TryBrawl.cfg("foe").his_hold_s)
	_escape = 0.0
	_grab_in = float(TryBrawl.cfg("foe").grab_every)
	brawl.held_by = self
	brawl.say_once(self, "grabs")
	Events.deed.emit(man, &"shove", player, player.global_position + Vector3.UP * 1.3)


func _hold_you(delta: float) -> void:
	holds_you -= delta
	var chest := player.global_position + Vector3.UP * 1.25
	man.reach_to("l", chest + man.global_basis.x * -0.08, (man.global_position - chest).normalized(), 1.0)
	man.face(player.global_position + Vector3.UP * 1.5)
	if holds_you <= 0.0:
		_let_you_go(true)


## You twisting free (both fists while he has you): `you` your strength.
func escape_press(you: float) -> bool:
	if holds_you <= 0.0:
		return false
	_escape += float(TryBrawl.cfg("foe").escape) * you / maxf(strength, 0.3)
	if _escape >= 1.0:
		_let_you_go(false)
		return true
	return false


func _let_you_go(shove: bool) -> void:
	holds_you = 0.0
	if brawl.held_by == self:
		brawl.held_by = null
	if shove:
		var dir := player.global_position - man.global_position
		dir.y = 0.0
		player.pushed(dir.normalized() * float(TryBrawl.cfg("foe").swing_push) * 1.5)
		Events.deed.emit(man, &"shove", player, player.global_position + Vector3.UP * 1.3)
	else:
		brawl.say_once(self, "broke_free")


## Your hold on him (resistance/contest.gd): his effort in two pulses after `wants_s`, through a spring;
## past the threshold (one hand's, or both's) his slip builds, your second hand heals it; at 1 he's free.
func _contest(delta: float) -> void:
	var c := TryBrawl.cfg("contest")
	_held_t += delta
	var effort := 0.0
	if _held_t >= float(c.wants_s) and state != &"down":
		var t := fmod(_held_t, float(c.cycle_s))
		for p: Array in c.pulses:
			if t >= float(p[0]) and t <= float(p[1]):
				effort = float(p[2])
		# The lab's GAINS by profile; here by his will and strength (a man who's had enough still fights a hold
		# to get away, at half).
		effort *= lerpf(0.5, 1.0, will) * strength * (1.0 - 0.6 * cover)
	_pv += (float(c.k) * (effort - pressure) - float(c.damping) * _pv) * delta
	pressure = clampf(pressure + _pv * delta, 0.0, 2.0)
	var two := not brawl.one_hand()
	var load := pressure * (1.07 + float(c.second_hand) * (1.0 if two else 0.0))
	var thr := float(c.two_hands if two else c.one_hand)
	if load > thr:
		slip += float(c.slip) * delta
	else:
		slip = maxf(slip - float(c.heal) * delta, 0.0)
	if two:
		slip = maxf(slip - float(c.heal_two) * delta, 0.0)
	if slip >= 1.0:
		slip = 0.0
		pressure = 0.0
		_held_t = 0.0
		need_up = true
		brawl.broke_hold(self)


## His hands to your wrists as you hold him (rush07/struggle.gd: he reaches for your cuffs).
func _cuff_hands() -> void:
	if player.camera == null:
		return
	var cam := player.camera.global_transform
	for side: String in ["r", "l"]:
		if side == "r" and swing_t >= 0.0:
			continue
		var s := 1.0 if side == "l" else -1.0  # (his left goes to your right wrist)
		var at := cam * Vector3(0.12 * s, -0.3, -0.42)
		man.reach_to(side, at, (man.global_position + Vector3.UP * 1.2 - at).normalized(), lerpf(0.4, 0.9, pressure))


## Covering up: both forearms up at his temples (the falls data's `cover`: guard at the temples).
func _cover_hands() -> void:
	var t := man.global_transform
	for side: String in ["r", "l"]:
		if side == "r" and swing_t >= 0.0:
			continue
		var x := -0.09 if side == "r" else 0.09
		man.reach_to(side, t * Vector3(x, 1.62, -0.16), t.basis * Vector3(0, 0, -1), cover)
