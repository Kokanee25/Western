class_name CompanionBrain
extends OutlawBrain
## A man on your side: Joe, the only full companion (DESIGN.md; No Justice step 1, #843). The gang's
## own brain, variant D with the trial's fixes (the gunfight lab's "D+"), turned round:
## - he walks with you at a sensible distance, behind and to one side, and waits when told (G with
##   him in the middle of your view: `told`), or comes;
## - your fights are his: whoever shoots at you, draws on you, or you shoot at, he fights; and the men
##   who fight you fight him (OutlawBrain `_start_fight`'s `allies_of`);
## - he takes cover and fights as they do, but never gives up or runs: past his nerve he goes to ground;
## - he calls what he sees (a man you can't see, one loading, one going round, one down), in short
##   lines in his own voice (`config/companion_joe.json`), subtitled;
## - he doesn't take your man: not the one in your sights, nor one you've just hit, unless that man's
##   on him; and he steps out of your line of fire;
## - he can't die of an ordinary wound (`Physiology.spared`): a killing wound puts him down, out
##   cold while the fight's on, and he comes to and gets up after it. The rope turns `spared` off.
## Your deeds are never against him: a gun on him, a shout, a stray ball are a friend's.

const DATA := "res://config/companion_joe.json"
## The men who fight you take on your companions this near them (m).
const ALLY_REACH := 60.0
## A fight is on while a man this near (m) is fighting.
const FIGHT_NEAR := 80.0
## "D+": variant D and the trial fixes (experiments/gunfight_lab/play.gd TRIAL).
const PLUS := [&"pain_fight", &"floor_fight", &"odds", &"flinch"]

## Who he follows and fights for (the player).
var leader: Node3D
## Told to wait: where he waits (INF: following).
var wait_at := Vector3.INF
var data := {}
var tune := {}
## What a lab reads (the gunfight lab's `joe=1`): seconds in your line of fire, how often he held fire
## on your man, his calls, how often he stepped out of your line.
var stats := {"line_s": 0.0, "held_fire": 0, "calls": 0, "line_steps": 0, "downs": 0, "out_cold_s": 0.0}

var _side := 1.0  # which side of you he walks (+1 right)
var _line_t := 0.0
var _line_step := 0.0
var _line_to := Vector3.INF
var _called := {}  # kind -> {who: time}
var _call_at := -99.0
var _fight_seen := false  # there's been a fight since he was last calm
var _fight_check := 0.0
var _fight_on := false
var _calm_t := 0.0
var _down_hard := false  # out cold from a wound that would have killed him
var _spared_seen := 0
var _spared_set := false
var _yours_hit := {}  # man -> when you last hit him
var _yours_shot := {}  # man -> when you last shot at him
var _you_fired := -INF  # when you last fired
var _line_fails := 0  # steps aside that left him still in your line
var _tend_t := 0.0  # this bout of tending his wound (s)
var _tend_end := -99.0
var _brain_said := {}  # the gang brain's moments: kind -> when he last said it
var _prone_up := 0.0  # getting up off his belly after the fight (s left kneeling)
var _said_cant_stand := false
## The direction pass (#1874, 6.8): his leg hit and he's said "Tie it off": not dressed `leg_again_s`
## later (data), "Harlan. My leg." Once (Stalls).
var leg_stalls := Stalls.new()
var _leg_hit := false
var _said_up := true  # (set false when he goes down)
var _stuck_t := 0.0
var _go_last := Vector3.INF
var _way: Array[Vector3] = []
## (`held`, OutlawBrain's: a scene walks him while it's quiet, SceneHold; in a fight he's his own man.)
## In the cowboy's hat and neckerchief (S12, No Justice step 2; his look is the Studio's).
var costume := false
## Your balls at him (#1116, the chaos playtest: shot twice by you at 2 m, he stood `calm`): each one
## near him (`you_near_m`) or in him, he ducks (`duck_s`) and tells you to stop; `you_turn_after` of
## them inside `you_window_s` and he's done telling you: `turned`, he fights you as any man would.
## Held by a scene or not (a held man isn't deaf to a gun).
var turned := false
var _from_you: Array[float] = []
## How much each of your balls counts toward `you_turn_after` (#1524: a near miss 1, a ball in him
## `you_hit_weight`), in step with `_from_you`.
var _from_you_w: Array[float] = []
## Your last shot (#1524, the hideout: Joe turned on you for balls you fired at Kett's men): when, and
## whether its line went by a man in the fight (then a ball of it in or by Joe is a stray, not one at him).
var _your_shot_t := -INF
var _your_shot_at_them := false
var _duck_t := 0.0
## Scenes turn this off while they need him where he stands (#1848: the cabin's knife at Kett); on, you
## walking at him has him step out of your way (`_give_way_step`), held by a scene or not.
var give_way := true
var _give_t := 0.0  # you walking at him (s)
var _give_to := Vector3.INF
var _give_left := 0.0
var _give_last := Vector3.INF
var _turn_wait := 0.0
var _turning := false
## The man his fury's for (#1887, the hideout's stand-off let go: Kett, the red shirt): his to shoot, gun or
## no gun, for one shot (`fury_shots` counts them); then a man like any other (an unarmed one isn't his).
var fury: Node3D = null
var fury_shots := 0


static var _shared := {}


static func load_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA))


func _init() -> void:
	data = load_data()
	tune = (data.tuning as Dictionary).duplicate()
	_lab_tune(tune)
	variant = Variant.D
	nerve = float(tune.nerve)
	temper = float(tune.temper)
	seconds_between_shots = float(tune.seconds_between_shots)


func _ready() -> void:
	super._ready()
	careful = true  # (with the law: he holds fire for anyone in his line, #1116)
	body.add_to_group(&"companions")
	if leader:
		relations.friend_nodes = [leader]
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	body.hit.connect(_on_my_hit)
	Events.person_fell.connect(func(who: Node, _c: bool) -> void: _enemy_out(who, &"down"))
	Events.person_died.connect(func(who: Node, _c: StringName) -> void: _enemy_out(who, &"down"))
	Events.person_surrendered.connect(func(who: Node) -> void: _enemy_out(who, &"quit"))
	Events.bullet_hit.connect(_on_any_hit)
	Events.shot_fired.connect(_on_shot_fired)


## Follow this man and fight for him.
func follow_man(who: Node3D) -> void:
	leader = who
	if relations:
		relations.friend_nodes = [who]


# --- Bringing him in ---------------------------------------------------------------------------

## The stand-in's body until the Studio makes Joe (his own clothes and the cowboy costume, #843).
const STAND_IN := &"miner_s4_talking"


## `-- --joe`: Joe beside you from the start (the town or the valley), to walk and fight with.
static func maybe_start(main_node: Node) -> void:
	if not "--joe" in OS.get_cmdline_user_args():
		return
	_start_when_ready.call_deferred(main_node)


static func _start_when_ready(main_node: Node) -> void:
	var tree := main_node.get_tree()
	for i in 600:
		var p := tree.get_first_node_in_group(&"player") as Player
		if p != null and p.is_inside_tree() and p.get_parent() != null:
			for j in 30:
				await tree.physics_frame  # the world settles under you first
			spawn_beside(p)
			return
		await tree.physics_frame


## Joe brought in beside you (2.2 m to your right, a pace back), following you. Returns him.
static func spawn_beside(p: Player, model := STAND_IN) -> HumanBody:
	var town := p.get_parent().get_node_or_null(^"TownLife") as TownLife
	var at := p.global_position + p.global_transform.basis * Vector3(2.2, 0.0, 0.8)
	return make_joe(p.get_parent(), at, p.rotation.y, p, town.places if town else null, model)


## Joe into `parent` at `at` facing `yaw`, following `leader` (a scene's: `held` to hold him there).
static func make_joe(parent: Node, at: Vector3, yaw: float, leader: Node3D, ways: Waypoints = null,
		model := STAND_IN, hold_him := false) -> HumanBody:
	var man := HumanBody.new()
	man.name = "Joe"
	man.person_id = &"joe"
	man.body_model = model
	man.shirt_color = Color(0.55, 0.5, 0.4)
	var b := CompanionBrain.new()
	b.name = "Brain"
	b.follow_man(leader)
	b.held = hold_him
	if ways != null:
		b.places = ways
	man.add_child(b)
	man.enter(parent, at, yaw)
	return man


## The gunfight lab's trials (#859): `-- --joe-tune=key:value+key:value` sets his tuning's numbers
## for this game (a fight's run: `run.py --game-args=--joe-tune=yours_after_shot:3`).
static func _lab_tune(into: Dictionary) -> void:
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--joe-tune="):
			continue
		for kv: String in a.get_slice("=", 1).split("+", false):
			if kv.contains(":"):
				into[kv.get_slice(":", 0)] = float(kv.get_slice(":", 1))


# --- Who's with whom --------------------------------------------------------------------------

## The man's companions, or a companion's man and the others with him: whoever is in a fight with
## `who` is in it with them too.
static func allies_of(who: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if who == null or not is_instance_valid(who) or not who.is_inside_tree():
		return out
	var lead: Node = who
	var mine := who.get_node_or_null(^"Brain") as CompanionBrain if who is HumanBody else null
	if mine != null:
		lead = mine.leader
		if lead != null and is_instance_valid(lead):
			out.append(lead as Node3D)
	if lead == null or not is_instance_valid(lead):
		return out
	for n: Node in who.get_tree().get_nodes_in_group(&"companions"):
		var b := n.get_node_or_null(^"Brain") as CompanionBrain
		if n != who and b != null and b.leader == lead and (n as HumanBody).physiology.alive:
			out.append(n as Node3D)
	return out


## The companion in the middle of your view (within reach), nearer than anyone else there: who a
## word from you is for. Null if none.
static func in_view(player: Player, reach := -1.0, deg := -1.0) -> CompanionBrain:
	if player == null or not player.is_inside_tree():
		return null
	if _shared.is_empty():
		_shared = load_data()
	reach = float(_shared.tuning.order_reach) if reach < 0.0 else reach
	deg = float(_shared.tuning.order_deg) if deg < 0.0 else deg
	var cam := player.camera
	var fwd := -cam.global_transform.basis.z
	var best: CompanionBrain = null
	var best_d := INF
	for n: Node in player.get_tree().get_nodes_in_group(&"people"):
		var h := n as HumanBody
		if h == null or not h.physiology.is_conscious():
			continue
		var to := h.global_position + Vector3.UP * 1.2 - cam.global_position
		var d := to.length()
		if d > reach or rad_to_deg(fwd.angle_to(to)) > deg or d >= best_d:
			continue
		best_d = d
		best = h.get_node_or_null(^"Brain") as CompanionBrain
	return best


## A word from you (the shout key with him in view): wait here, or come on. Returns what you said.
func told(by: Node3D) -> String:
	if by != leader or held:
		return ""
	if wait_at == Vector3.INF:
		wait_at = body.global_position
		_say_line(&"wait", true)
		return "\"Wait here.\""
	wait_at = Vector3.INF
	_say_line(&"come", true)
	return "\"Come on.\""


# --- Never against you ------------------------------------------------------------------------

func _provoked(by: Node, close := true, hit := false) -> void:
	if by == leader and not turned:
		return
	super._provoked(by, close, hit)


func _on_deed(actor: Node, kind: StringName, deed_target: Node, at: Vector3) -> void:
	if actor == leader and not turned:
		if kind == &"shoot_at":
			_you_fired = _now
		if kind == &"shoot_at" and deed_target is Node and deed_target != body:
			_yours_shot[deed_target] = _now
		if kind in [&"shoot_at", &"hit", &"kill"] and deed_target is HumanBody and deed_target != body \
				and _armed_man(deed_target) and body.physiology.is_conscious():
			relations.side_with(deed_target)  # you started it: it's his fight
			senses.note(deed_target, (deed_target as Node3D).global_position, 1.0)
		elif kind == &"aim_at" and deed_target == body and _now - _call_at > 8.0 and mood == Mood.CALM:
			_say_line(&"not_me")
		return
	super._on_deed(actor, kind, deed_target, at)
	if deed_target == leader and kind in [&"shoot_at", &"hit", &"kill"] and _armed_man(actor):
		relations.side_with(actor)  # whoever shoots at you, he fights


func _on_spotted(who: Node3D) -> void:
	if who == leader and not turned:
		return
	super._on_spotted(who)


func _on_shouted(speaker: Node, kind: StringName) -> void:
	if speaker == leader:
		return  # "Drop it!" is to them, not to him
	super._on_shouted(speaker, kind)


func _update_aimed_at(_delta: float) -> void:
	_aimed_at = 0.0  # your gun on him frightens him not at all


## A man with a fighting brain and a gun (not a townsman your stray ball went near, not one of yours).
func _armed_man(who: Node) -> bool:
	if not _enemy_kind(who) or who == body:
		return false
	var b := Crew.brain_of(who)
	return b != null and (who as HumanBody).held_gun != null and (who as HumanBody).physiology.is_conscious()


## Someone the player's in a fight with (not another companion, not the player).
func _enemy_kind(who: Node) -> bool:
	if who == null or not is_instance_valid(who) or who == leader or not who is HumanBody:
		return false
	return not ((who as Node).get_node_or_null(^"Brain") is CompanionBrain)


# --- How he fights ----------------------------------------------------------------------------

func _has(fix: StringName) -> bool:
	return fix in OutlawBrain.D_FIXES or fix in PLUS


## Never gives up, never runs: past his nerve he goes to ground where he is, takes stock and is back
## in it (the gang's `odds`, held).
func _surrender() -> void:
	_go_to_ground("past his nerve: down behind something, not giving up")


func _start_fleeing() -> void:
	_go_to_ground("past his nerve: not running off and leaving you")


func _go_to_ground(why: String) -> void:
	_decide("go to ground", why)
	fear = minf(fear, nerve * 0.6)
	fright = 0.0
	_hold_break = 6.0
	if not body.prone and not body.limp:
		body.set_pose(&"crouch")
		tactic = Tactic.OPEN
		_cover_search = 0.0


## His wound: not on his knees in the open while it's on, unless it's pumping, and then a bout at
## most `TEND_FIGHT` s (the playtest: three minutes tending in the open with Brody shooting).
const TEND_FIGHT := 12.0
const TEND_AGAIN := 20.0
const TEND_FAST := 3.0


func _wants_to_tend() -> bool:
	if _now - _tend_end < TEND_AGAIN:
		return false
	if _fight_on and body.physiology.total_bleed_rate() < float(tune.get("tend_fast", TEND_FAST)):
		return false
	return super._wants_to_tend()


func _tend(delta: float) -> void:
	_tend_t += delta
	if _fight_on and _tend_t > TEND_FIGHT:
		_release_pressure()
		_tend_end = _now
		_tend_t = 0.0
		_set_mood(Mood.FIGHTING)
		tactic = Tactic.OPEN
		_cover_search = 0.0
		_decide("back in it", "tended %.0f s; it'll hold" % TEND_FIGHT)
		return
	super._tend(delta)
	if mood != Mood.TENDING:
		_tend_end = _now
		_tend_t = 0.0


func _after_fight() -> void:
	_stand_and_fight = false
	duel_with = null
	_stop_rescue()
	covering = 0.0
	rage = 0.0
	agenda.clear()


func _can_go_about() -> bool:
	return false


## Your black-out's hours don't send him off about a day of his own: he's with you, where he was (#1284:
## the cabin's Joe went with his walking places, the act still on). Turned on you, he's gone (#1125, JoeLost).
func _gone_after_hours() -> bool:
	return turned


## Who he fights: the one pressing him hardest, the one on him first, never the man in your sights or
## the one you've just hit unless that man is on him.
func _pick_fight(delta: float) -> void:
	if turned and leader != null and is_instance_valid(leader):
		if _done_with(leader):
			# You're down (#1524: he put three more into you after you'd blacked out): it's done.
			if target == leader:
				target = null
			if mood != Mood.CALM:
				_set_mood(Mood.CALM)
				tactic = Tactic.OPEN
			return
		if target != leader:
			_start_fight(leader)
		return
	_retarget -= delta
	var t := _find_target()
	if t != null and _done_with(t):
		relations.stand_down(t)
		target = null
		t = null
	if t != null and _retarget > 0.0:
		return
	_retarget = 1.0
	var best: Node = null
	var best_p := -INF
	for who in relations.entries.keys():
		if not is_instance_valid(who) or who == leader or relations.stance(who) != Relations.Stance.FIGHT or _done_with(who):
			continue
		if not _armed_man(who) and not _on_me(who) and not (who == fury and is_instance_valid(fury)):
			continue  # (a man with no gun and no fight in him isn't his to shoot; his fury's man is, #1887)
		var p: float = relations.entries[who].pressure + (1.0 if senses.sees(who) else 0.0) + (1.0 if who == t else 0.0) \
				+ (1.5 if _on_me(who) else 0.0) - (3.0 if yours(who) and not _on_me(who) else 1.0 if in_your_sights(who) else 0.0) \
				+ (float(tune.get("on_you_pick", 0.0)) if _on_you(who) else 0.0)
		if p > best_p:
			best = who
			best_p = p
	if best != null:
		_start_fight(best)
	elif t == null and mood != Mood.CALM:
		_set_mood(Mood.CALM)
		tactic = Tactic.OPEN
		_after_fight()


## His shot draws that man's eye: the man he shoots at minds him more (so they take him on too:
## "outlaws shoot at him too", not only at you).
func _fire_at(point: Vector3, t: Node3D) -> void:
	super._fire_at(point, t)
	if t == fury and t != null:
		fury_shots += 1
		fury = null  # (#1887: the one shot he couldn't hold; after it the red shirt's unarmed, not his)
	var b := Crew.brain_of(t)
	if b != null and not b is CompanionBrain:
		var e := b.relations.entry(body)
		e.pressure = minf(float(e.pressure) + float(tune.get("draw_eye", DRAW_EYE)), float(tune.get("draw_eye_max", DRAW_EYE_MAX)))


## How much more a man minds Joe for each shot Joe puts at him, and at most (Relations' pressure: a
## fight is 1.0 up; the man who shot at him first stands at 1.5).
const DRAW_EYE := 1.5
const DRAW_EYE_MAX := 4.0


func _can_shoot_at(t: Node3D) -> bool:
	if _done_with(t):
		return false  # (#1524: never into a man who's down, you least of all)
	if yours(t) and not _on_me(t):
		stats.held_fire += 1
		return false
	return super._can_shoot_at(t)


## That man is yours to finish: you've hit him in the last few seconds, or he's hurt and in your
## sights. (A whole man in your sights Joe will still shoot at: keeping his head down is help, not
## taking him from you; he'd rather another, `_pick_fight`.)
func yours(who: Node) -> bool:
	if who == null or not is_instance_valid(who) or not who is Node3D:
		return false
	if _now - float(_yours_hit.get(who, -INF)) < float(tune.yours_after_hit) \
			or _now - float(_yours_shot.get(who, -INF)) < float(tune.yours_after_shot):
		return true  # the man you're firing at, or have just hit
	var h := who as HumanBody
	return h != null and (h.physiology.wounds > 0 or h.limp or h.prone) and in_your_sights(who)


## In your sights: your gun out and pointed within `yours_aim_deg` of him.
func in_your_sights(who: Node) -> bool:
	if who == null or not is_instance_valid(who) or not who is Node3D:
		return false
	var p := leader as Player
	if p == null or not _gun_out(p):
		return false
	var cam := p.camera
	var to := (who as Node3D).global_position + Vector3.UP * 1.2 - cam.global_position
	return rad_to_deg((-cam.global_transform.basis.z).angle_to(to)) < float(tune.yours_aim_deg)


## That man's on you: his fight is with you (Joe covers you: he takes on the men shooting at you).
func _on_you(who: Node) -> bool:
	var b := Crew.brain_of(who)
	return b != null and leader != null and b.target == leader


func _on_me(who: Node) -> bool:
	var b := Crew.brain_of(who)
	return b != null and b.target == body


static func _gun_out(p: Player) -> bool:
	var w := p.weapon
	return w != null and w.armed and w.selected and w.drawn


func _on_any_hit(info: Dictionary) -> void:
	var person: Variant = info.get("person")
	var shooter: Variant = info.get("shooter")
	if shooter == leader and person != null and person != body and person is Node:
		_yours_hit[person] = _now
	elif person is PlayerWounds and (person as PlayerWounds).player == leader and shooter != null \
			and shooter != body and senses and senses.sees(leader):
		_call(&"you_hit", null, 10.0)
	elif person == body and shooter == leader and body.physiology.is_conscious():
		_your_ball(true, info)


func _on_near_miss(person: Node, shooter: Node, distance: float, at: Vector3, speed: float, tumbling: bool) -> void:
	super._on_near_miss(person, shooter, distance, at, speed, tumbling)
	if person == body and shooter == leader and distance < float(tune.get("you_near_m", 1.5)):
		_your_ball(false)


## Your shot (#1524): note whether it went at a man in the fight, so a ball of it by Joe is read as
## the stray it is.
func _on_shot_fired(origin: Vector3, dir: Vector3, shooter: Node) -> void:
	if shooter != leader or leader == null or not is_inside_tree():
		return
	_your_shot_t = _now
	_your_shot_at_them = _line_by_a_foe(origin, dir)


## Did a shot from `origin` along `dir` go by a man in the fight (one fighting you or Joe, or one
## you're fighting): within the deed's "shot at" distance of him, as DeedWatch reads it?
func _line_by_a_foe(origin: Vector3, dir: Vector3) -> bool:
	var d := dir.normalized()
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		if n == body or not _enemy_kind(n) or not (n as HumanBody).physiology.is_conscious():
			continue
		var b := Crew.brain_of(n)
		if b == null or b is CompanionBrain:
			continue
		var fighting := b.mood in [Mood.FIGHTING, Mood.RELOADING] or b.target == leader or b.target == body \
				or relations.stance(n) == Relations.Stance.FIGHT
		if not fighting:
			continue
		var at := (n as Node3D).global_position + Vector3.UP * 1.2
		var along := (at - origin).dot(d)
		if along < 0.0 or along > DeedWatch.SHOT_RANGE:
			continue
		# (DeedWatch's 2.2 m, or ~3.5 degrees off him at range: your aim at 45 m is that loose)
		if (origin + d * along).distance_to(at) < maxf(DeedWatch.SHOT_AT_WITHIN, along * 0.06):
			return true
	return false


## A fight he's in with you: the men about are fighting, or he is.
func in_a_shared_fight() -> bool:
	return _fight_on or mood in [Mood.FIGHTING, Mood.RELOADING]


## Was your ball (in him or by him) one you fired at him: not one fired at a man in the fight, and
## not a near miss while the two of you are fighting side by side (#1524)?
func _at_him(hit: bool) -> bool:
	if _now - _your_shot_t < float(tune.get("your_shot_s", 1.5)) and _your_shot_at_them:
		return false  # fired at one of them: a stray
	return hit or not in_a_shared_fight()


## Your ball in him (`hit`) or close by him: down out of it, and a word; keep on and he answers.
## Only the balls you fire at him count toward that (#1524): a stray in a shared fight gets a word
## ("Watch it.") and he ducks, never turns. A ball in him counts `you_hit_weight` (twice on purpose
## turns him); one by him 1.
func _your_ball(hit: bool, info := {}) -> void:
	if not body.physiology.is_conscious() or turned:
		return
	# Your ball in him said as a hurt (#2083, the #2065 playtest: "Careful. I am on your side." straight after your
	# ball in his chest read as if he didn't mind): `your_shot`, and in the trunk or putting him down `your_shot_bad`.
	var yours := &"your_shot_bad" if hit and hit_kind(info) == &"hit_bad" else &"your_shot"
	if not _at_him(hit):
		# (No ducking where he stands: that held him in your line, ball after ball, at the hideout.
		# Out of it, now, by the widest margin.)
		_call(yours if hit else &"watch", self, 4.0)
		_decide("stray", "your ball %s him, fired at %s" % ["in" if hit else "by", "one of them" if _your_shot_at_them else "the fight"])
		if in_your_line():
			_line_t = maxf(_line_t, float(tune.line_grace))
		return
	_duck_t = float(tune.get("duck_s", 2.0))
	_from_you.append(_now)
	_from_you_w.append(float(tune.get("you_hit_weight", 1.5)) if hit else 1.0)
	var window := float(tune.get("you_window_s", 20.0))
	while not _from_you.is_empty() and _now - _from_you[0] > window:
		_from_you.pop_front()
		_from_you_w.pop_front()
	var weight := 0.0
	for w in _from_you_w:
		weight += w
	if weight >= float(tune.get("you_turn_after", 3)) - 0.001:
		_turn_on_you()
	else:
		_say_line(yours if hit else &"stop", _from_you.size() == 1)


## Enough: he fights you (the scene's hold on him off: a held man still answers a gun).
func _turn_on_you() -> void:
	turned = true
	held = false
	_duck_t = 0.0
	_say_line(&"turn", true)
	_decide("fight", "you kept shooting at him: %d balls in %.0f s" % [_from_you.size(), float(tune.get("you_window_s", 20.0))])
	relations.friend_nodes.erase(leader)
	relations.side_with(leader)
	_start_fight(leader)


## A ball in him: `hit` ("Hit. I am all right.") only for a limb with him still up; in the trunk, head or neck, or down
## or going down, `hit_bad` (#2041, the #2027 playtest: "Hit. I am all right." as he fell with a ball in his chest).
func hit_kind(info: Dictionary) -> StringName:
	var seg := String(info.get("segment", ""))
	var trunk := seg in ["head", "neck", "chest", "abdomen", "pelvis"] or seg.begins_with("chest") or seg.begins_with("abdomen")
	var down := body.limp or body.prone or not body.physiology.is_conscious() or not body.physiology.can_stand() \
			or body.physiology.shock() > 0.5
	return &"hit_bad" if trunk or down else &"hit"


func _on_my_hit(info: Dictionary) -> void:
	if info.get("shooter") != leader and info.get("kind", &"bullet") in [&"bullet", &"graze", &"pellet"]:
		var leg := String(info.get("segment", "")).contains("thigh") or String(info.get("segment", "")).contains("shin")
		_call(&"down_leg" if leg and not body.physiology.can_stand() else hit_kind(info), null, 5.0)
		if leg:
			_leg_hit = true


# --- His tick ---------------------------------------------------------------------------------

func _physics_step(delta: float) -> void:
	var p := body.physiology
	if not _spared_set:
		_spared_set = true
		p.spared = true  # (his body makes its physiology after the brain's ready)
	_fight_check -= delta
	if _fight_check <= 0.0:
		_fight_check = 0.5
		_fight_on = _a_fight_on()
		if _leg_hit and leg_stalls.due("leg", leg_open(), _now, float(tune.get("leg_again_s", 15.0))):
			_say_line(&"leg_again", true)
	if p.spared_times > _spared_seen:
		_spared_seen = p.spared_times
		_down_hard = true
		_said_up = false
		stats.downs += 1
		_decide("down", "a wound that would have killed him (%s): out cold while it's on" % p.spared_cause)
	if _down_hard:
		stats.out_cold_s += delta
		if _fight_on:
			p.concussion = maxf(p.concussion, 1.0)  # he lies there till it's over
		elif p.is_conscious():
			_down_hard = false
			_say_line(&"come_to", true)
	if _fight_on:
		_fight_seen = true
		_calm_t = 0.0
	else:
		_calm_t += delta
	if mood != Mood.TENDING:
		_tend_t = 0.0
	if _duck_t > 0.0 and not turned and not body.limp and not body.prone and p.is_conscious():
		_duck_t -= delta
		body.set_pose(&"duck")  # (down out of your line, whatever the scene had him doing)
		return
	_watch_line(delta)
	if p.is_conscious():
		_watch_fight()
	if p.alive and p.is_conscious() and (_tended or not _fight_on and _calm_t > 2.0) and (body.limp or body.prone):
		_get_back_up(delta)
		return
	if not body.limp and not body.prone:
		_tended = false
	if _line_step > 0.0 and not body.limp and not body.prone and p.is_conscious() and body.stumbling <= 0.0:
		_step_out_of_line(delta)
		return
	if p.is_conscious() and _give_way_step(delta):
		return
	super._physics_step(delta)


# --- A man's turn, and giving way (#1848) -------------------------------------------------------

## Turn to `point` as a man does: his eyes and head at once (FaceLife's gaze), his feet after, once it's
## more than `turn_deadband_deg` off his front for `turn_delay_s`, at `turn_dps`, till he's square to
## it. Call it each tick it's wanted (a scene's, or his own standing by you). (Sean, 2026-12-10: his back
## was always to you: standing by you he faced where you looked, and the scenes snapped him round.)
func turn_toward(point: Vector3, delta: float) -> void:
	if body.limp or body.prone or body.rising:
		return
	var life := body.get_node_or_null(^"FaceLife") as FaceLife
	if life != null:
		life.attend_to(point)
	var to := point - body.global_position
	if Vector2(to.x, to.z).length() < 0.05:
		return
	var off := wrapf(HumanBody.yaw_toward(body.global_position, point) - body.global_rotation.y, -PI, PI)
	var a := absf(off)
	if a > deg_to_rad(float(tune.get("turn_deadband_deg", 25.0))):
		_turn_wait += delta
	elif not _turning:
		_turn_wait = 0.0
	if _turn_wait > float(tune.get("turn_delay_s", 0.35)):
		_turning = true
	if not _turning:
		return
	var step := deg_to_rad(float(tune.get("turn_dps", 170.0))) * delta
	body.global_rotation.y = wrapf(body.global_rotation.y + clampf(off, -step, step), -PI, PI)
	if a <= step:
		_turning = false
		_turn_wait = 0.0


## How far his front is off `point` (degrees, flat): the tests' measure.
func off_facing(point: Vector3) -> float:
	var off := wrapf(HumanBody.yaw_toward(body.global_position, point) - body.global_rotation.y, -PI, PI)
	return absf(rad_to_deg(off))


## Stepping out of your way now (scenes leave his feet alone meanwhile).
func giving_way() -> bool:
	return _give_left > 0.0


## You walking at him (within `give_m`, at `give_speed` or more, him within `give_lane_m` of your way,
## for `give_after_s`): he steps out of it, to the clear side of your way, else on ahead and aside
## (a doorway: through it before you). Not in a fight, nor while a scene turns `give_way` off. True
## while he's at it.
func _give_way_step(delta: float) -> bool:
	if _give_left > 0.0:
		_give_left -= delta
		body.set_pose(&"stand")
		if body.walk_to(_give_to, walk_speed * 1.3, delta) or _give_left <= 0.0:
			_give_left = 0.0
		return true
	var you := leader as CharacterBody3D
	if not give_way or you == null or _fight_on or mood != Mood.CALM or body.limp or body.prone or body.rising \
			or not body.physiology.can_stand():
		_give_t = 0.0
		return false
	var v := Vector2(you.velocity.x, you.velocity.z)
	var rel := Vector2(body.global_position.x - you.global_position.x, body.global_position.z - you.global_position.z)
	var d := rel.length()
	if v.length() < float(tune.get("give_speed", 0.5)) or d > float(tune.get("give_m", 2.2)) or d < 0.05:
		_give_t = 0.0
		_give_last = Vector3.INF
		return false
	var dir := v.normalized()
	# (Walking on ahead of you, out the door you're making for, he's no more in your way: #1848.)
	var his := Vector2.ZERO
	if _give_last != Vector3.INF and delta > 0.0:
		his = Vector2(body.global_position.x - _give_last.x, body.global_position.z - _give_last.z) / delta
	_give_last = body.global_position
	if rel.dot(dir) <= 0.0 or absf(rel.cross(dir)) > float(tune.get("give_lane_m", 0.75)) or his.dot(dir) > 0.5:
		_give_t = 0.0
		return false
	_give_t += delta
	if _give_t < float(tune.get("give_after_s", 0.25)):
		return false
	_give_t = 0.0
	_give_to = _give_spot(Vector3(dir.x, 0.0, dir.y), rel.cross(dir))
	_give_left = float(tune.get("give_s", 2.5))
	_decide("gives way", "you walking at him")
	return true


## Where he steps to: the side of your way he's already on, else the other, else on ahead of you and
## aside; the first his body clears (a ray at his knees and his chest, from him to a little past it).
func _give_spot(dir: Vector3, side_now: float) -> Vector3:
	var step := float(tune.get("give_step_m", 1.3))
	var perp := Vector3(-dir.z, 0.0, dir.x)  # (your way's left: rel.cross(dir) > 0 is that side)
	var first := 1.0 if side_now >= 0.0 else -1.0
	var at := body.global_position
	var tries: Array[Vector3] = [at + perp * first * step, at - perp * first * step,
			at + dir * 1.8 + perp * first * 0.9, at + dir * 1.8 - perp * first * 0.9, at + dir * 2.4]
	for to: Vector3 in tries:
		if _clear_to(at, to):
			return to
	return tries[0]


func _clear_to(from: Vector3, to: Vector3) -> bool:
	var space := World.space(body)
	if space == null:
		return true
	var ex := _exclude(leader)
	var past := to + (to - from).normalized() * 0.35
	for h: float in [0.45, 1.3]:
		var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * h, past + Vector3.UP * h)
		q.exclude = ex
		if not space.intersect_ray(q).is_empty():
			return false
	return true


## Is there a fight on near him: a man (not one of yours) fighting, with a gun out?
func _a_fight_on() -> bool:
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		var b := n.get_node_or_null(^"Brain") as OutlawBrain
		if b == null or b is CompanionBrain or not (n as HumanBody).physiology.is_conscious():
			continue
		if b.mood in [Mood.FIGHTING, Mood.RELOADING] and (n as Node3D).global_position.distance_to(body.global_position) < FIGHT_NEAR:
			return true
	return false


## A leg wound of his bleeding and not yet dressed (pressed and bound, or a tourniquet).
func leg_open() -> bool:
	for b: Dictionary in body.physiology.bleeds:
		var seg := String(b.get("segment", ""))
		if (seg.contains("thigh") or seg.contains("shin")) and not b.get("pressure", false) and not b.get("tourniquet", false) \
				and float(b.get("rate", 0.0)) > 0.0 and body.physiology.alive:
			return true
	return false


## Up after it's over: off the ground if his legs will have him; else he says so.
## Your first aid in the fight (#1966: the hideout's held E by his wound): he's brought round (out cold
## only while it's on, `_down_hard`) and gets up if his legs hold him, fight or no fight.
func tended() -> void:
	_down_hard = false
	body.physiology.concussion = 0.0
	_tended = true
	_said_cant_stand = false


var _tended := false


func _get_back_up(delta: float) -> void:
	if body.limp:
		if body.physiology.can_stand():
			if not body.rising and not _said_up:
				_said_up = true
				_say_line(&"up", true)
			body.get_up()
		elif not _said_cant_stand:
			_said_cant_stand = true
			_said_up = false  # (once he's up he says he can walk: your first aid, #1116)
			_say_line(&"cant_stand", true)
		return
	# On his belly (fought from the floor): to a knee, then up.
	if not body.physiology.can_stand():
		if not _said_cant_stand:
			_said_cant_stand = true
			_say_line(&"cant_stand", true)
		return
	if _prone_up <= 0.0:
		_prone_up = 1.2
		body.set_pose(&"kneel")
		return
	_prone_up -= delta
	if _prone_up <= 0.0:
		body.prone = false
		body.set_pose(&"stand")


# --- Your line of fire ------------------------------------------------------------------------

## His cover is never in front of your gun: the search turns down spots in your line (the gang's
## `inside`, Cover.search's spot filter, which a house's holders use for "only inside").
func _seek_cover(eye: Vector3, bias_from: Vector3, max_travel := 11.0, new_angle := 3.0, why := "") -> void:
	var had := _search
	super._seek_cover(eye, bias_from, max_travel, new_angle, why)
	if _search != null and _search != had and hold.is_empty():
		_search._ctx["inside"] = func(at: Vector3) -> bool: return not _spot_in_your_line(at)


## Would a man standing there be in your line of fire, as you look now (or along the way you face
## with your gun away: you'll draw where you look)?
func _spot_in_your_line(at: Vector3) -> bool:
	var p := leader as Player
	if p == null or not is_instance_valid(p):
		return false
	var cam := p.camera
	var fwd := -cam.global_transform.basis.z
	var v := at + Vector3.UP * 1.2 - cam.global_position
	var along := v.dot(fwd)
	if along < 0.5 or along > _line_reach():
		return false
	return (v - fwd * along).length() < _line_width() * 1.5


## How wide and far your line of fire is to him: wider and longer in a fight (#1524: at 0.9 m he
## stood by your line at the hideout and your strays went by him at 1-1.5 m, `you_near_m`).
func _line_width() -> float:
	return float(tune.get("line_width_fight", tune.line_width)) if in_a_shared_fight() else float(tune.line_width)


func _line_reach() -> float:
	return float(tune.get("line_reach_fight", tune.line_reach)) if in_a_shared_fight() else float(tune.line_reach)

## How far off your line of fire his chest is, signed (+ your right), or INF if he isn't in front of
## your gun (or it's away).
func line_offset() -> float:
	var p := leader as Player
	if p == null or not _gun_out(p) or not body.parts.has(&"chest"):
		return INF
	var cam := p.camera
	var fwd := -cam.global_transform.basis.z
	var v := (body.parts[&"chest"] as Node3D).global_position - cam.global_position
	var along := v.dot(fwd)
	if along < 0.5 or along > _line_reach():
		return INF
	var off := v - fwd * along
	var right := cam.global_transform.basis.x
	var lateral := off.length()
	if lateral > _line_width() * 2.0:
		return INF
	return lateral * (1.0 if off.dot(right) >= 0.0 else -1.0)


func in_your_line() -> bool:
	var o := line_offset()
	return o != INF and absf(o) < _line_width()


func _watch_line(delta: float) -> void:
	# Held by a scene, he stays where it puts him: a gun on him there is a thing you're saying to him
	# (No Justice's cabin, #966: drawing on him with the knife out), not a line of fire to leave.
	if held and not _fight_on:
		_line_t = 0.0
		_line_step = 0.0
		return
	if not body.physiology.is_conscious() or body.limp:
		_line_t = 0.0
		return
	if in_your_line():
		_line_t += delta
		stats.line_s += delta
		# While you're shooting he doesn't wait to see if your gun moves on: out at once.
		var grace := float(tune.line_grace)
		if _now - _you_fired < float(tune.get("firing_s", 3.0)):
			grace = float(tune.get("line_grace_firing", grace))
		if _line_t > grace and _line_step <= 0.0 and not body.prone:
			# Out of it, sideways, the way he's already off it.
			var p := leader as Player
			var right := p.camera.global_transform.basis.x
			right.y = 0.0
			var o := line_offset()
			var side := signf(o) if absf(o) > 0.05 else _side
			if _line_fails >= 1 and float(tune.get("line_run", 1.0)) > 0.0:
				# Stepping aside didn't do it (a wall, or you keep turning his way): to your side,
				# where your gun never points.
				_line_to = p.global_position + right.normalized() * side * 2.0 + p.global_transform.basis.z * 0.5
			else:
				# (clear of the line by a margin, however wide it is now)
				var step := maxf(float(tune.line_step), _line_width() - absf(o) + 0.8)
				_line_to = body.global_position + right.normalized() * side * step
			_line_step = 1.5 if _line_fails == 0 else 4.0
			stats.line_steps += 1
			_decide("out of your line", "in front of your gun %.1f s" % _line_t)
	else:
		_line_t = 0.0


func _step_out_of_line(delta: float) -> void:
	_line_step -= delta
	if not in_your_line() and (body.global_position.distance_to(_line_to) < 0.6 or _line_fails == 0):
		_line_step = 0.0
		_line_fails = 0
		return
	var arrived := body.walk_to(_line_to, run_speed, delta, false)
	var t := _find_target()
	if t != null:
		body.face(_eye_of(t))
	if arrived or _line_step <= 0.0:
		_line_fails = _line_fails + 1 if in_your_line() else 0
		_line_step = 0.0
		if tactic in [Tactic.HIDDEN, Tactic.PEEKING, Tactic.MOVING]:
			tactic = Tactic.OPEN
			_cover_search = 0.0


# --- With you when it's quiet -------------------------------------------------------------------

## Calm: if something's on the ladder (a man drawing on you), he squares up to it as any man would;
## otherwise he walks with you, or waits where he was told.
func _social(delta: float) -> void:
	var who := relations.focus()
	if who != null and who != leader and relations.stance(who) >= Relations.Stance.WARY:
		super._social(delta)
		return
	if held:
		return  # the scene has him
	_reload_quietly(delta)
	if _fight_seen and _calm_t > float(tune.after_fight):
		_fight_seen = false
		_say_line(&"over")
	if not body.gun_holstered and _calm_t > float(tune.holster_after) and body.held_gun != null:
		body.holster_gun()
	if leader == null or not is_instance_valid(leader):
		body.set_pose(&"stand")
		return
	if wait_at != Vector3.INF:
		if body.global_position.distance_to(wait_at) > 1.0:
			_go(wait_at, walk_speed, delta)
		else:
			body.set_pose(&"stand")
			turn_toward(_eyes_of(leader), delta)
		return
	var d := _flat(body.global_position, leader.global_position)
	var spot := follow_spot()
	if d > float(tune.follow_far) or (_way.size() > 0 and d > float(tune.follow_near)):
		_go(spot, follow_speed(d), delta)
	else:
		_way.clear()
		_stuck_t = 0.0
		body.set_pose(&"stand")
		# By you, he faces you (#1848: he faced where you looked, ten metres on from you, so with you
		# looking at him his back was to you), turning as a man does.
		turn_toward(_eyes_of(leader), delta)


## His pace after you, by how far off you are and how fast you're going (#1530's playtest: 110 m behind
## after a 470 m run, his walk 1.75 m/s to your 2.8, his run 3.8 to your 6): your own pace and a
## little more for each metre past `follow_far`, at least his walk (or his run past `run_beyond`),
## at most `pace_max` (a man's hard run, kept up as long as you keep yours).
func follow_speed(d: float) -> float:
	var yours := 0.0
	if leader is CharacterBody3D:
		var v := (leader as CharacterBody3D).velocity
		yours = Vector2(v.x, v.z).length()
	var least := run_speed if d > float(tune.run_beyond) else walk_speed * 1.25
	var want := yours + float(tune.get("pace_gain", 0.3)) * maxf(d - float(tune.follow_far), 0.0)
	return clampf(want, least, maxf(float(tune.get("pace_max", 6.6)), least))


## Where he walks: behind you and to his side of you.
func follow_spot() -> Vector3:
	var back := leader.global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var right := Vector3.UP.cross(back).normalized()  # (+X when he faces -Z: your right)
	return leader.global_position + back * float(tune.follow_back) + right * _side * float(tune.follow_side)


func _go(to: Vector3, speed: float, delta: float) -> void:
	body.set_pose(&"stand")
	if _go_last != Vector3.INF and _flat(body.global_position, _go_last) < speed * delta * 0.2:
		_stuck_t += delta
	else:
		_stuck_t = maxf(_stuck_t - delta, 0.0)
	_go_last = body.global_position
	if _stuck_t > 1.5 and places != null and _way.is_empty():
		# Something in the way: round it by the town's ways.
		_way = places.route_to_point(World.space(body), body.global_position, to, _exclude())
		_stuck_t = 0.0
	if not _way.is_empty():
		if body.walk_to(_way[0], speed, delta):
			_way.pop_front()
		return
	body.walk_to(to, speed, delta)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- What he calls ----------------------------------------------------------------------------

## In a fight, what he sees that you might not: a man you aren't looking at, one loading.
func _watch_fight() -> void:
	if not _fight_on or leader == null or not is_instance_valid(leader) or body.limp:
		return
	for who in relations.entries.keys():
		if not is_instance_valid(who) or who == leader or relations.stance(who) != Relations.Stance.FIGHT or _done_with(who):
			continue
		if not senses.sees(who):
			continue
		var b := Crew.brain_of(who)
		if b != null and b.mood == Mood.RELOADING:
			_call(&"reloading", who, 12.0)
		var where := _where(who as Node3D)
		if where != &"" and where != &"ahead":
			_call(StringName("spotted_" + String(where)), who, 15.0)


## Which way a man is from you, as you look: &"ahead", &"left", &"right", &"behind", &"high".
func _where(who: Node3D) -> StringName:
	var p := leader as Player
	if p == null:
		return &""
	var cam := p.camera
	var to := who.global_position + Vector3.UP * 1.2 - cam.global_position
	if to.y > 3.0 and to.length() < 40.0:
		return &"high"
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	var flat := Vector3(to.x, 0.0, to.z)
	var ang := rad_to_deg(fwd.signed_angle_to(flat, Vector3.UP))
	if absf(ang) < 35.0:
		return &"ahead"
	if absf(ang) > 120.0:
		return &"behind"
	return &"left" if ang > 0.0 else &"right"


func _on_callout(speaker: Node, kind: StringName, about: Node, at: Vector3) -> void:
	super._on_callout(speaker, kind, about, at)
	# One of them shouting he's going round: Joe knows what that means.
	if kind == &"flank" and _enemy_kind(speaker) and relations.stance(speaker) == Relations.Stance.FIGHT \
			and body.physiology.is_conscious() and (speaker as Node3D).global_position.distance_to(body.global_position) < Crew.EARSHOT:
		var w := _where(speaker as Node3D)
		if w in [&"left", &"right", &"behind"]:
			_call(&"flanking", speaker, 15.0, {"side": "to the left" if w == &"left" else "to the right" if w == &"right" else "behind us"})


func _enemy_out(who: Node, how: StringName) -> void:
	if who == body or not _enemy_kind(who) or relations.stance(who) != Relations.Stance.FIGHT \
			or not body.physiology.is_conscious() or not senses.sees(who):
		return
	if how == &"down" and quit_already(who):
		return  # (#1865: a man who'd given up bled out and Joe called "That one is down.": a kill he never made. The act says it.)
	_call(how, who, 600.0)


## Given up (hands up, or lying with them up): out of the fight, not a man to call down.
static func quit_already(who: Node) -> bool:
	var b := Crew.brain_of(who) if who is HumanBody else null
	return b is OutlawBrain and (b as OutlawBrain).mood == OutlawBrain.Mood.SURRENDERED


## A call: each kind about each man once in `every` s, and nothing on top of his last word.
func _call(kind: StringName, about: Node, every: float, fmt := {}) -> void:
	var by: Dictionary = _called.get(kind, {})
	if _now - float(by.get(about, -INF)) < every or _now - _call_at < float(tune.call_gap):
		return
	by[about] = _now
	_called[kind] = by
	if _say_line(kind, false, fmt):
		stats.calls += 1


func _say_line(kind: StringName, force := false, fmt := {}) -> bool:
	var lines: Array = (data.lines as Dictionary).get(String(kind), [])
	var p := body.physiology
	if lines.is_empty() or not p.can_speak():
		return false
	if not force and _now - _call_at < float(tune.call_gap):
		return false
	_call_at = _now
	_said_at = _now
	return Speech.say(body, String(lines[_rng.randi() % lines.size()]).format(fmt), {"tier": Speech.Tier.VIOLENCE, "key": "joe." + String(kind)})


## A moment of the gang brain's he's said is let pass this long before he says it again (s).
const BRAIN_AGAIN := 25.0


## The gang brain's own moments (`say`), his way: only the few in `brain_lines`.
func say(kind: StringName, _about_name := "", force := false, _to: Node = null) -> void:
	var lines: Array = (data.brain_lines as Dictionary).get(String(kind), [])
	if lines.is_empty() or not body.physiology.can_speak():
		return
	if not force and (not can_say() or _now - _call_at < float(tune.call_gap)):
		return
	if _now - float(_brain_said.get(kind, -INF)) < BRAIN_AGAIN:
		return  # (the playtest: "Where did he go?" every 5 s)
	_brain_said[kind] = _now
	_call_at = _now
	_said_at = _now
	Speech.say(body, String(lines[_rng.randi() % lines.size()]), {"tier": Speech.Tier.VIOLENCE, "key": "joe." + String(kind)})


## Your eyes (the camera), or a man's head.
static func _eyes_of(who: Node3D) -> Vector3:
	if who is Player and (who as Player).camera != null:
		return (who as Player).camera.global_position
	return who.global_position + Vector3.UP * 1.6
