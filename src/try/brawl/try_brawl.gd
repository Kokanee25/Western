class_name TryBrawl
extends Node
## `try brawl` (#2141, Sean 2026-12-21): ChatGPT's brawl (Studio `experiment/brawling` through Brawl 08D, its
## grip chain `grip32`-`grip38`, its fight reactions on `chatgpt/active-ragdoll-falls`) on the game's own
## player, arms and men, on the game's own buttons. Off unless `Try.on(&"brawl")`: off, none of this is made
## and PlayerShove, the carry and the town's fist fight are the game's as they were.
##
## ChatGPT's lab was choreography: two posed skeletons on one fixed lane, every speed a hand-written curve
## (no physics at all). What came is its rules and numbers (brawl.json, each with its file): the grab's timing,
## the hold's contest, the drive's speeds, the pin's, and the speeds at which a rail, a table, the bar, a window
## or a stair's edge takes him. The bodies are the game's: a standing man is the game's posed man, held in
## front of you and walked by your drive (HumanBody._slide: walls stop him); a throw puts him off his feet as
## the game's ragdoll (go_limp), and what he hits breaks by the building's own code (BodyImpacts, Structure).
##
## The buttons (the mapping proposed on #2091; Controls untouched: every one is an action the game has):
## - **Fists up**: your gun holstered and your hands empty, a man you may fight in front of you.
## - **Punch**: `fire` (left mouse, right trigger) your right, `aim` (right mouse, left trigger) your left.
##   A tap jabs; held, it winds a haymaker, thrown when you let go.
## - **Grab**: both held together take his lapels; let one go and that hand's free to punch, the other keeps
##   him; let go of both and he's free.
## - **Holding him**: your feet drive him (forward), drag him (back), steer him (sideways), at the lab's paces;
##   what's behind him decides it (a wall pins him, the bar or a rail or a window or a stair's head at speed
##   takes him over or through). `jump` (Space, the pad's A) or `shove` (V, LB): moving, a throw the way you're
##   going; still, the game's own shove (PlayerShove) and you let go.
## - **Cover**: crouch (hold Ctrl, or C/B) brings your fists up to your temples: his swing lands on your arms.
## - **He has you**: both fists twist you out of it.

const CFG_PATH := "res://src/try/brawl/brawl.json"
const LINES_PATH := "res://src/try/brawl/lines.json"

## The fight's key hint (the keyboard's names, as the game's other hints).
const HINT := "Left click: jab, hold: haymaker · Right click: left hand · Both: grab · Ctrl: cover"

## Your head's had most of what it'll take (#2231).
const HEAD_GOING := "Your head's swimming. Cover up (Ctrl): another good one will put you down."

static var _cfg := {}
static var _lines := {}

var player: Player
var arms: TryBrawlArms
## Fists up (0..1) and the guard at your temples (0..1).
var up := 0.0
var guard := 0.0
## The man you'd fight now (in reach and in front), refreshed every few ticks.
var near: HumanBody
## Every man in a fight with you: instance id -> TryBrawlFoe.
var foes := {}
## Men whose fight with you ended with them done for (backed off, laid out): instance id -> the brawl's seconds then.
var _quit := {}
var _t := 0.0
## A townsman holding you (TryBrawlFoe), or null.
var held_by: TryBrawlFoe
## Your hold on a man: {man, foe, t, hands: [right, left], secure, pinned, energy, way, wound}; {} none.
var grip := {}
## Each button [right = fire, left = aim]: held, how long, part of a grab.
var _btn := [{"down": false, "t": 0.0, "both": false}, {"down": false, "t": 0.0, "both": false}]
## Each hand's punch: {kind, t, wind, struck}; {} none.
var _punch := [{}, {}]
var _linger := 0.0
var _scan := 0
## A man thrown, watched till he lands: {man, t}.
var _flight := {}
## His blows on your head this while (joules, ebbing: brawl.json `floor`, #2231); told it's near.
var head_j := 0.0
var _head_told := false
## What happened, for the tests and the lab: [kind, ...] in order.
var log: Array = []
var _rng := RandomNumberGenerator.new()
## The fight's room lines said (barkeep, crowd), by its start.
var _room_said := {}


static func cfg(section: String) -> Dictionary:
	if _cfg.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(CFG_PATH))
		_cfg = j if j is Dictionary else {"_": true}
	return _cfg.get(section, {})


## On `player` while the switch is on (Player._arm, and Try's listener when it changes): made or taken away.
static func fit(p: Player) -> void:
	if p == null or not is_instance_valid(p):
		return
	var have := p.get_node_or_null(^"Brawl") as TryBrawl
	if Try.on(&"brawl") and have == null:
		var b := TryBrawl.new()
		b.name = "Brawl"
		b.player = p
		p.add_child(b)
		p.brawl = b
	elif not Try.on(&"brawl") and have != null:
		have.end_all()
		p.brawl = null
		have.queue_free()


## Try's listener: the switch flipped mid-game.
static func on_switch(sw: StringName, _on: bool) -> void:
	if sw != &"brawl":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for p in tree.get_nodes_in_group(&"player"):
		if p is Player:
			fit(p as Player)


func _ready() -> void:
	_rng.seed = 2141
	arms = TryBrawlArms.new()
	if player.camera:
		player.camera.add_child(arms)


func _exit_tree() -> void:
	end_all()
	if arms and is_instance_valid(arms):
		arms.queue_free()


# --- What the game asks -------------------------------------------------------------------------------

## Your hands are the brawl's now (the running arms stand down; the shove's while you hold a man).
func hands_up() -> bool:
	return up > 0.01 or not grip.is_empty()


func holding_man() -> HumanBody:
	return grip.get("man") as HumanBody if not grip.is_empty() and grip.get("secure", false) else null


## Your hands on `m` or going to him (the grab's reach counts: he can't walk out of it).
func gripping(m: HumanBody) -> bool:
	return not grip.is_empty() and grip.man == m


func holding() -> bool:
	return not grip.is_empty()


func one_hand() -> bool:
	return not grip.is_empty() and not (bool(grip.hands[0]) and bool(grip.hands[1]))


## Winding a haymaker (a man who won't fight covers when he sees it coming).
## A punch of yours in the air.
func punching() -> bool:
	return not _punch[0].is_empty() or not _punch[1].is_empty()


func winding() -> bool:
	for i in 2:
		if bool(_btn[i].down) and not bool(_btn[i].both) and float(_btn[i].t) > float(cfg("punch").tap_s):
			return true
	return false


## Your pace on your feet as a share of your walk (Player's speed): holding a man you go at the lab's drive,
## drag and steer; pinned against him you can't go on; held by him, you're slowed.
func pace(wish: Vector3) -> float:
	if held_by != null:
		return 0.35
	if grip.is_empty() or not grip.get("secure", false):
		return 1.0
	var d := cfg("drive")
	var fwd := _flat_look()
	var w := Vector3(wish.x, 0.0, wish.z)
	if w.length() < 0.05:
		return 1.0
	var along := w.normalized().dot(fwd)
	var run := player.is_running or bool(grip.get("wound", false))
	var want := float(d.run if run else d.walk) if along > 0.3 else (float(d.drag) if along < -0.3 else float(d.steer))
	if along > 0.3 and bool(grip.get("pinned", false)):
		want = 0.0  # (his back on the wall: you can't go on)
	var base := player.tuning.run_speed if player.is_running else player.tuning.walk_speed
	return clampf(want / maxf(base, 0.1), 0.0, 1.0)


## Space is the throw while you hold a man (not a jump).
func owns_jump() -> bool:
	return holding() and bool(grip.get("secure", false))


## V is the brawl's while you hold a man (the throw, or the game's shove after you let go).
func owns_shove() -> bool:
	return holding()


# --- The tick -----------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var t := Prof.start()
	_tick(delta)
	Prof.stop(&"player", t)  # (the people's budget: the player's own)


func _tick(delta: float) -> void:
	head_j = maxf(head_j - float(cfg("floor").ebb_j_s) * delta, 0.0)
	if head_j <= 0.0:
		_head_told = false
	var free := _hands_free()
	if not free and holding():
		_let_go(&"hands")
	_scan -= 1
	if _scan <= 0:
		_scan = 6
		near = _find_near()
	var busy: bool = not foes.is_empty() or holding() or not _punch[0].is_empty() or not _punch[1].is_empty()
	if free and (near != null or busy):
		_linger = float(cfg("fists").linger_s)
	else:
		_linger = maxf(_linger - delta, 0.0)
	var want := 1.0 if free and _linger > 0.0 else 0.0
	up = move_toward(up, want, delta / float(cfg("fists").up_s))
	var cover := player.is_crouching and up > 0.5 and not holding()
	var cs := cfg("fists")
	guard = move_toward(guard, 1.0 if cover else 0.0, delta / float(cs.cover_s if cover else cs.uncover_s))
	if up > 0.5 or holding() or held_by != null:
		_buttons(delta)
	for i in 2:
		_step_punch(i, delta)
	if holding():
		_step_grip(delta)
	_step_flight(delta)
	_step_foes(delta)
	_draw_arms()


## Nothing in your hands, a gun or a glass or the cards: the brawl's not for then.
func _hands_free() -> bool:
	var w := player.weapon
	if not _awake():
		return false
	if w != null and w.selected and not w.is_put_away():
		return false
	if player.motion.seated or player.is_crawling:
		return false
	if player.carry and player.carry.carrying():
		return false
	if player.drink and player.drink.holding():
		return false
	if player.shove and player.shove.move != &"" and not holding():
		return false
	return true


func _awake() -> bool:
	return player.wounds == null or player.wounds.physiology.is_conscious()


## The man in front of you within `near_m` and `cone_deg` you may fight, or one you're fighting.
func _find_near() -> HumanBody:
	var f := cfg("fists")
	var fwd := _flat_look()
	var best: HumanBody = null
	var best_d := float(f.near_m)
	for n in player.get_tree().get_nodes_in_group(&"people"):
		var m := n as HumanBody
		if m == null or m.limp or not m.physiology.is_conscious():
			continue
		var to := m.global_position - player.global_position
		if absf(to.y) > 1.2:
			continue
		to.y = 0.0
		var d := to.length()
		if d > best_d or d < 0.05:
			continue
		if rad_to_deg(fwd.angle_to(to / d)) > float(f.cone_deg):
			continue
		if not foes.has(m.get_instance_id()) and not TryBrawlFoe.may_fight(m):
			continue
		best = m
		best_d = d
	return best


# --- The buttons ---------------------------------------------------------------------------------------

func _buttons(delta: float) -> void:
	var on := [false, false]
	if player.input_enabled:
		on = [Input.is_action_pressed(&"fire"), Input.is_action_pressed(&"aim")]
	for i in 2:
		var b: Dictionary = _btn[i]
		var o := 1 - i
		if on[i] and not b.down:
			b.down = true
			b.t = 0.0
			b.both = false
			if not holding() and bool(_btn[o].down) and not bool(_btn[o].both) and _punch[o].is_empty():
				# Both together: his lapels (or, with him holding you, twisting out of it).
				b.both = true
				_btn[o].both = true
				if held_by != null:
					_escape()
				else:
					_grab()
		elif on[i] and b.down:
			b.t = float(b.t) + delta
		elif not on[i] and b.down:
			b.down = false
			if bool(b.both):
				b.both = false
				if holding():
					_hand_off(i)
			elif not (holding() and bool(grip.hands[i])):
				_throw_punch(i, float(b.t))


# --- Punches --------------------------------------------------------------------------------------------

## Let go of a button: a jab (a tap) or a haymaker (held, wound by how long).
func _throw_punch(i: int, held: float) -> void:
	if not _punch[i].is_empty():
		return
	var pc := cfg("punch")
	var hay := held > float(pc.tap_s)
	var wind := clampf((held - float(pc.tap_s)) / maxf(float(pc.wind_full_s) - float(pc.tap_s), 0.01), 0.0, 1.0) if hay else 0.0
	_punch[i] = {"kind": &"haymaker" if hay else &"jab", "t": 0.0, "wind": wind, "struck": false}
	guard = 0.0
	log.append(["punch", &"haymaker" if hay else &"jab", i])


func _step_punch(i: int, delta: float) -> void:
	var p: Dictionary = _punch[i]
	if p.is_empty():
		return
	var pc: Dictionary = cfg("punch")[String(p.kind)]
	p.t = float(p.t) + delta
	if not bool(p.struck) and float(p.t) >= float(pc.hit_at):
		p.struck = true
		_strike(i, p)
	if float(p.t) >= float(pc.time):
		_punch[i] = {}


## The moment it lands: what the fist meets along your look.
func _strike(i: int, p: Dictionary) -> void:
	var pc := cfg("punch")
	var cam := player.camera
	var fwd := -cam.global_basis.z
	var flat := _flat_look()
	var hit := _cast(cam.global_position, fwd, float(pc.reach_m))
	var hay := StringName(p.kind) == &"haymaker"
	var kc: Dictionary = pc[String(p.kind)]
	var arm := 1.0
	var phys := player.wounds.physiology if player.wounds else null
	if phys:
		arm = phys.muscle_strength("arm", "r" if i == 0 else "l") if phys.can_hold("r" if i == 0 else "l") else 0.0
	var w := float(p.wind)
	var m_e := (float(kc.mass) + (float(kc.get("wind_mass", 0.0)) * w)) * (1.0 if i == 0 else float(pc.lead))
	var v := (float(kc.speed) + float(kc.get("wind_speed", 0.0)) * w) * arm
	p.at = Vector3.INF
	if hit.is_empty():
		GameAudio.play(player, &"whoosh", cam.global_position + flat * 0.5, {"volume_db": -12.0, "delay": false})
		if hay:
			player.pushed(flat * float(pc.miss_stumble) * (0.5 + w))
		log.append(["miss", i])
		return
	var c: Object = hit.collider
	var at: Vector3 = hit.point
	p.at = at
	var man: Variant = c.get_meta(&"human_body") if c is Node and (c as Node).has_meta(&"human_body") else null
	if man is HumanBody and (foes.has((man as HumanBody).get_instance_id()) or TryBrawlFoe.may_fight(man as HumanBody)):
		_land(man as HumanBody, c as Node3D, at, flat, m_e, v, i, hay)
	elif man is HumanBody:
		log.append(["pulled", i])  # (Joe, a man a scene has: you pull it)
	else:
		GameAudio.play(player, &"impact_wood", at, {"volume_db": -8.0})
		player.motion.thump(0.12)
		log.append(["knuckles", i])


## The town's word of a man hit when he'd quit.
func _beat_on(man: HumanBody, at: Vector3) -> void:
	var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf != null and vf.news != null and not vf.news.beaten(player, man, at).is_empty():
		log.append(["beat_on", man.person_id])


## A fist on a man: the harm's the game's (take_blow: a bruise, a nosebleed, a concussion past 45 J that puts
## him down), a haymaker's weight a stagger (take_push), his head snapped back by BRW-10.
func _land(man: HumanBody, part: Node3D, at: Vector3, flat: Vector3, m_e: float, v: float, i: int, hay: bool) -> void:
	var pc := cfg("punch")
	var joules := 0.5 * m_e * v * v
	var k := PlayerShove.knock(m_e, v, man._body_mass(), false)
	var mom := float(k.momentum)
	var foe := engage(man)
	_fist_on(man, player)
	if had_quit(foe):
		_beat_on(man, at)
	var harm := man.take_blow(part, joules, at, flat, mom)
	if not man.limp and mom / man._body_mass() > float(pc.stagger_at) and man.stumbling <= 0.0 and holding_man() != man:
		man.take_push(at, flat, mom, 0.0, player)
	foe.took(joules, hay, 1.0 if i == 0 else -1.0)
	Events.deed.emit(player, &"hit_fist", man, at)
	Events.noise.emit(at, 8.0, &"scuffle", player)
	GameAudio.play(player, &"thump", at, {"volume_db": -4.0 if hay else -9.0})
	player.motion.thump(minf(mom * 0.012, 0.3))
	log.append(["landed", &"haymaker" if hay else &"jab", man.person_id, String(man.segment_at(at)), joules, harm])
	if foe.fights() and _rng.randf() < 0.35:
		say_once(foe, "hit")
	elif not foe.fights():
		say_once(foe, "covers")


## The first thing a ball a fist's width meets along your look within `reach` (from your middle): {collider,
## point} or {} (PlayerShove's own cast: the same parts sync first).
func _cast(from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var space := World.space(player)
	var shape := SphereShape3D.new()
	shape.radius = 0.06
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	var length := reach + 0.3
	q.motion = dir * length
	q.collision_mask = Layers.WORLD | Layers.BODY_PARTS
	q.exclude = [player.get_rid()]
	PartsSync.along(from, from + dir * length, PartsSync.REACH + 0.06)
	var frac := space.cast_motion(q)
	if frac[1] >= 1.0:
		return {}
	q.transform = Transform3D(Basis.IDENTITY, from + dir * length * frac[1])
	q.motion = Vector3.ZERO
	var rest := space.get_rest_info(q)
	if rest.is_empty():
		return {}
	var point: Vector3 = rest.point
	if Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length() > reach + 0.1:
		return {}
	return {"collider": instance_from_id(rest.collider_id), "point": point}


# --- The grab, the hold, the drive -----------------------------------------------------------------------

func _grab() -> void:
	var g := cfg("grab")
	var m := near
	if m == null or m.limp:
		log.append(["grab_miss"])
		return
	var to := m.global_position - player.global_position
	to.y = 0.0
	if to.length() > float(g.reach_m) + HumanBody.WALK_RADIUS:
		log.append(["grab_miss"])
		return
	var foe := engage(m)
	if foe.need_up:
		foe.need_up = false
	grip = {"man": m, "foe": foe, "t": 0.0, "hands": [true, true], "secure": false, "pinned": false,
			"energy": 0.0, "way": 0.0, "wound": false, "gap": 0.0, "seen": {}}
	if m._blocker != null:
		player.add_collision_exception_with(m._blocker)
	log.append(["grab", m.person_id])
	Events.deed.emit(player, &"shove", m, m.global_position + Vector3.UP * 1.3)
	say_once(foe, "grabbed")


## Let one button go while holding: that hand's free; both gone, he's free.
func _hand_off(i: int) -> void:
	grip.hands[i] = false
	if not bool(grip.hands[0]) and not bool(grip.hands[1]):
		_let_go(&"you")


func _let_go(why: StringName) -> void:
	if grip.is_empty():
		return
	var m := grip.man as HumanBody
	if m != null and is_instance_valid(m):
		if m._blocker != null and is_instance_valid(m._blocker):
			player.remove_collision_exception_with(m._blocker)
		# Let go off a pin he's had enough of: he slides down the wall (corner08/pin.gd).
		var pn := cfg("pin")
		var e := float(grip.energy)
		if why == &"you" and bool(grip.pinned) and smoothstep(float(pn.slide_from), float(pn.slide_to), e) > 0.5 and not m.limp:
			m.go_limp()
			m.brace()
			log.append(["slid_down", m.person_id])
	log.append(["let_go", why])
	grip = {}
	for b: Dictionary in _btn:
		b.both = false


## He's got out of your hold (the lab's contest): your hands knocked off.
func broke_hold(foe: TryBrawlFoe) -> void:
	if grip.is_empty() or grip.foe != foe:
		return
	var away := player.global_position - foe.man.global_position
	away.y = 0.0
	player.pushed(away.normalized() * float(cfg("contest").push_off))
	_let_go(&"broke")
	say_once(foe, "broke_free")


func _step_grip(delta: float) -> void:
	var g := cfg("grab")
	var m := grip.man as HumanBody
	if m == null or not is_instance_valid(m) or m.limp or not m.physiology.is_conscious():
		_let_go(&"down")
		return
	grip.t = float(grip.t) + delta
	var k := clampf(float(grip.t) / float(g.time), 0.0, 1.0)
	var flat := _flat_look()
	var to := m.global_position - player.global_position
	to.y = 0.0
	if to.length() > float(g.lost_m):
		_let_go(&"lost")
		return
	if not bool(grip.secure):
		if k >= float(g.secure):
			grip.secure = true
			log.append(["held", m.person_id])
		return
	var space_pressed := player.input_enabled and (Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"shove"))
	var v := maxf(Vector2(player.velocity.x, player.velocity.z).dot(Vector2(flat.x, flat.z)), 0.0)
	if space_pressed:
		_throw_or_shove(m, flat, v)
		return
	# Where he's held: an arm's length ahead of you, facing you.
	var want := player.global_position + flat * float(g.hold_m) - m.global_position
	want.y = 0.0
	var dc := cfg("drive")
	# (Standing still, what's at his back is looked at every other tick: it's where it was.)
	var seen: Dictionary = grip.seen if v < 0.05 and (grip.get("seen", {}) as Dictionary).has("kind") and Engine.get_physics_frames() % 2 == 1 \
			else TryBrawlPlace.behind(m, flat, float(dc.probe_m) + v * 0.15)
	grip.seen = seen
	var touching := StringName(seen.kind) != &"clear" and float(seen.get("gap", 1.0)) <= maxf(want.dot(flat), 0.0) + 0.04
	if want.dot(flat) > 0.0 and touching and StringName(seen.kind) != &"clear":
		var out := TryBrawlPlace.outcome(seen, v)
		match StringName(out.do):
			&"over":
				_launch(m, flat * maxf(v, float(cfg("place").over)) * 1.05 + Vector3.UP * float(out.get("lift", 0.0)), seen, out)
				_let_go(&"over")
				return
			&"pin":
				_pin(m, seen, v)
				want -= flat * maxf(want.dot(flat) - float(seen.gap), 0.0)
			_:
				want -= flat * maxf(want.dot(flat) - float(seen.gap), 0.0)
	elif not touching:
		if bool(grip.pinned) and float(grip.get("gap", 0.0)) > float(cfg("pin").rest_gap) * 0.34:
			grip.wound = true  # (drawn off the wall: the next drive is a run at it, corner08)
		grip.pinned = false
		grip.gap = float(seen.get("gap", 1.0))
	var moved := m._slide(want)
	m._snap_to_ground()
	m.face(player.global_position + Vector3.UP * 1.5)
	m.gait = &"walk"
	m.move_speed = moved.length() / maxf(delta, 1e-4)
	m._moved_this_tick = true
	# Run backwards across open floor past what his feet can give (rush07: 1.43 m of backpedal), he's over.
	if v >= float(dc.floor_falls_at) and StringName(seen.kind) == &"clear":
		grip.way = float(grip.way) + v * delta
		if float(grip.way) >= float(dc.floor_falls_m):
			_launch(m, flat * v * 0.8, {"kind": &"clear"}, {"do": &"over"})
			_let_go(&"floor")
			return
	else:
		grip.way = maxf(float(grip.way) - delta, 0.0)


## Driven into something that holds (corner08/pin.gd): his back hits it by your speed, and he stays there
## while you lean on him; S draws him off, W runs him back at it (a second hit only past `again`).
func _pin(m: HumanBody, seen: Dictionary, v: float) -> void:
	var pn := cfg("pin")
	var first := not bool(grip.pinned)
	grip.pinned = true
	if not first and not bool(grip.wound):
		return
	if not first and v < float(pn.again):
		grip.wound = false
		return
	grip.wound = false
	var f := clampf((v - float(pn.v0)) / float(pn.span), float(pn.least), 1.0)
	grip.energy = minf(float(pn.energy_max), float(grip.energy) + 0.93 * f * f)
	var back := m.parts.get(&"chest") as Node3D
	var at := back.global_position + _flat_look() * 0.15 if back else m.global_position + Vector3.UP * 1.3
	var j := float(pn.back_j) * f * f
	_fist_on(m, player)
	var harm := m.take_blow(back, j, at, _flat_look(), m._body_mass() * v * 0.3) if back else PackedStringArray()
	(grip.foe as TryBrawlFoe).took(j * 0.5, f >= float(pn.light), 0.0)
	Events.noise.emit(at, 10.0, &"crash", player)
	GameAudio.play(player, &"impact_wood", at, {"volume_db": -3.0})
	player.motion.thump(0.12 + 0.2 * f)
	if StringName(seen.kind) == &"window" and f >= 0.6:
		TryBrawlPlace.give_way(seen, _flat_look() * 20.0)
	log.append(["pin", StringName(seen.kind), f, harm])


## Space (or V) holding him: going, you throw him the way you're going; still, you shove him off (the game's).
func _throw_or_shove(m: HumanBody, flat: Vector3, v: float) -> void:
	var th := cfg("throw")
	if v >= float(th.least):
		var speed := maxf(v * float(th.carry), float(th.floor))
		var seen := TryBrawlPlace.behind(m, flat, 0.8)
		var out := TryBrawlPlace.outcome(seen, speed) if float(seen.get("gap", 9.0)) < 0.6 else {"do": &"none"}
		var lift := float(out.get("lift", th.lift)) if StringName(out.do) == &"over" else float(th.lift)
		_launch(m, flat * speed + Vector3.UP * lift, seen, out)
		log.append(["throw", speed])
		_let_go(&"thrown")
	else:
		_let_go(&"shove")
		if player.shove:
			player.shove.wants = &"shove"  # (the game's own: PlayerShove.knock, take_push)
		log.append(["shove_off"])


## Off his feet as the game's ragdoll at `vel` (the lab's rule was the place's; here what he hits takes the
## rest: the building's own BodyImpacts, a window's panes broken first as he goes through).
func _launch(m: HumanBody, vel: Vector3, seen: Dictionary, out: Dictionary) -> void:
	if bool(out.get("breaks", false)):
		var broke := TryBrawlPlace.give_way(seen, vel * m._body_mass() * 0.2)
		log.append(["broke", StringName(seen.kind), broke.size(), broke.slice(0, 4)])
	var flat := Vector3(vel.x, 0.0, vel.z)
	m.go_limp(vel)
	# Over a bar or a rail his top goes first: the parts turned back about his feet, by height (HumanBody._tip's way).
	if StringName(seen.get("kind", &"")) in [&"bar", &"rail", &"window", &"low"] and flat.length() > 0.1:
		var feet := m.global_position
		for rb: Variant in m.parts.values():
			if rb is RigidBody3D:
				var h := maxf((rb as RigidBody3D).global_position.y - feet.y, 0.0)
				(rb as RigidBody3D).linear_velocity += flat.normalized() * h * 0.9
	m.brace()
	m.set_meta(&"last_hit_by", player)
	Events.deed.emit(player, &"shove", m, m.global_position + Vector3.UP * 1.2)
	Events.noise.emit(m.global_position, 12.0, &"crash", player)
	GameAudio.play(player, &"thump", m.global_position, {"volume_db": -2.0})
	player.motion.thump(0.2)
	_flight = {"man": m, "t": 0.0}
	log.append(["launched", StringName(seen.get("kind", &"clear")), vel.length(), m.person_id])


## A thrown man in the air: a window or a rail he meets at speed gives (the panes and bars, the cap) before he
## reaches it, as the building's own pieces (BodyImpacts takes the timber he lands on).
func _step_flight(delta: float) -> void:
	if _flight.is_empty():
		return
	var m := _flight.man as HumanBody
	_flight.t = float(_flight.t) + delta
	if m == null or not is_instance_valid(m) or float(_flight.t) > float(cfg("place").flight_s):
		_flight = {}
		return
	var chest := m.parts.get(&"chest") as RigidBody3D
	if chest == null:
		return
	var vel := chest.linear_velocity
	var flat := Vector3(vel.x, 0.0, vel.z)
	if flat.length() < 0.6:
		return
	var seen := TryBrawlPlace.kind_of_at(m, chest.global_position, flat.normalized(), 0.3 + flat.length() * delta * 2.0)
	var p := cfg("place")
	if StringName(seen.kind) == &"window" and flat.length() >= 1.0 or StringName(seen.kind) == &"rail" and flat.length() >= float(p.rail_over):
		var broke := TryBrawlPlace.give_way(seen, vel * m._body_mass() * 0.2)
		if not broke.is_empty():
			log.append(["broke", StringName(seen.kind), broke.size()])
			_flight = {}


# --- The men ------------------------------------------------------------------------------------------

## `m` in a fight with you (made so if he isn't): the room hears it once.
func engage(m: HumanBody) -> TryBrawlFoe:
	var id := m.get_instance_id()
	if foes.has(id):
		return foes[id]
	var f := TryBrawlFoe.new(m, player, self)
	foes[id] = f
	log.append(["engaged", m.person_id, f.will])
	if foes.size() == 1:
		_room_said.clear()
		_room_lines(m)
		_friend_joins(m)
		# What to press, once a fight (#2206: nothing on the screen said, and the guard is a key nobody'd guess).
		if player.wounds != null:
			player.wounds.hint(HINT, 5.0)
	return f


## No fight left in him, and none for `after_quit_s` now: a blow on him is a beating (#2231, TownNews.beaten).
func had_quit(f: TryBrawlFoe) -> bool:
	var after := float(cfg("foe").get("after_quit_s", 1.0))
	var at: float = _quit.get(f.man.get_instance_id(), INF)
	return f.quit_s >= after or (_t - at >= after and _t - at < float(cfg("foe").get("quit_keeps_s", 30.0)))


func _step_foes(delta: float) -> void:
	_t += delta
	for id: int in foes.keys():
		var f: TryBrawlFoe = foes[id]
		f.step(delta)
		if f.swing_t >= 0.0 or f.holds_you > 0.0:
			_quit.erase(id)  # he's in it again: it's a fight
		if foes.is_empty():
			return  # (he put you down: the fight's over for every man in it, #2231)
		if (f.state == &"down" or f.laid_out) and not _room_said.has("down"):
			_room_said["down"] = true
			_room_say("down", f.man)
		if f.laid_out:
			log.append(["laid_out", f.man.person_id, f.blows])
		if f.state == &"done":
			if holding() and grip.man == f.man:
				_let_go(&"done")
			if held_by == f:
				held_by = null
			if is_instance_valid(f.man):
				if f.laid_out or f.quit_s > 0.0:
					_quit[id] = _t
				else:
					_quit.erase(id)
			f.release()
			foes.erase(id)
			log.append(["over", f.man.person_id if is_instance_valid(f.man) else &""])


## His swing lands (`blocked`: on your guard).
func hit_by(foe: TryBrawlFoe, blocked: bool) -> void:
	var fo := cfg("foe")
	var dir := player.global_position - foe.man.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else -_flat_look()
	var at := player.camera.global_position if player.camera else player.global_position + Vector3.UP * 1.6
	if blocked:
		player.motion.thump(0.08)
		player.pushed(dir * float(fo.swing_push) * 0.4)
		GameAudio.play(player, &"thump", at, {"volume_db": -10.0})
		log.append(["blocked", foe.man.person_id])
		return
	player.pushed(dir * float(fo.swing_push))
	var joules := minf(float(fo.swing_j) * foe.strength, float(cfg("floor").blow_most_j))
	if player.wounds:
		player.wounds.physiology.blow(&"head", joules, _rng)
		player.wounds.say("He hits you.", 1.5)
	foe.unanswered += 1
	player.add_look(Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-4.0, 2.0)))
	player.motion.thump(0.25)
	Events.deed.emit(foe.man, &"hit_fist", player, at)
	Events.noise.emit(at, 8.0, &"scuffle", foe.man)
	GameAudio.play(player, &"thump", at, {"volume_db": -4.0})
	log.append(["hit_you", foe.man.person_id])
	_head_takes(foe, joules)


# --- You, put down (#2231) --------------------------------------------------------------------------------

## His blow on your head adds up with the others: told as it nears, down at `down_j`.
func _head_takes(foe: TryBrawlFoe, joules: float) -> void:
	if player.wounds == null or not player.wounds.physiology.alive:
		return
	var fl := cfg("floor")
	head_j += joules
	if head_j >= float(fl.down_j) or not _awake():
		_put_down(foe)
	elif head_j >= float(fl.warn_j) and not _head_told:
		_head_told = true
		player.wounds.say(HEAD_GOING, 3.0, false, true)  # (pinned: the room's talk pushed it off in 1.5 s)


## `foe` puts you on the floor: the fight's over for every man in it, he's had what he wants of your purse, the
## room's seen it (the town's news), and you come round a while on (PlayerWounds.floor_wake).
func _put_down(foe: TryBrawlFoe) -> void:
	var fl := cfg("floor")
	var man := foe.man
	var vf := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	say_once(foe, "point")
	var took := _purse_taken(foe, vf)
	var w := player.wounds
	# (Under till PlayerWounds brings you round: it clears it.)
	w.physiology.concussion = maxf(w.physiology.concussion, 600.0)
	var who := vf.news.name_of(man.person_id) if vf != null and vf.news != null else "the man you fought"
	var lines: Array = ["%s put you down." % TownNews._cap(who)]
	if took > 0:
		lines.append("Your purse is %s lighter." % PlayerPurse.money(took))
	var out := _put_out_at(vf)
	w.floor_wake = {"at": out, "where": "on the floor where you fell" if _under_roof(vf) else "where you fell",
			"hours": float(fl.hours), "hours_words": "half an hour" if is_equal_approx(float(fl.hours), 0.5) else "a while", "lines": lines}
	if out != Vector3.INF:
		w.floor_wake.where = "on the walk outside, where they've put you"
	_news_of_it(vf, man, took)
	if vf != null and vf.happen != null:
		vf.happen.tomorrow.even(man.person_id)  # (they're even: he's nothing to come back for, #2256)
	head_j = 0.0
	_head_told = false
	log.append(["put_down", man.person_id, took, out != Vector3.INF])
	end_all()


## What he takes off you: a share by his duty, in whole nickels (all you have, if that's less).
func _purse_taken(foe: TryBrawlFoe, vf: ValleyFolk) -> int:
	if player.purse == null or player.purse.cents <= 0:
		return 0
	var fl := cfg("floor")
	var duty := float((foe.brain.dials if foe.brain != null else {}).get("duty", 0.5))
	var step := maxi(int(fl.takes_round_c), 1)
	var c := int(ceilf(player.purse.cents * lerpf(float(fl.takes[0]), float(fl.takes[1]), clampf(duty, 0.0, 1.0)) / step)) * step
	c = mini(c, player.purse.cents)
	if not player.purse.pay(c, &"put_down"):
		return 0
	if vf != null and vf.happen != null and vf.happen.money != null:
		vf.happen.money.from_harlan(foe.man.person_id, c, "off_harlan")
	return c


static func _in_house(vf: ValleyFolk, at: Vector3) -> bool:
	return vf != null and vf.room != null and vf.room.inside(at)


func _under_roof(vf: ValleyFolk) -> bool:
	return _in_house(vf, player.global_position)


## Out on the walk by the saloon's door, if you went down in its room and the barkeep's on his feet to have you put
## there; INF: you lie where you fell.
func _put_out_at(vf: ValleyFolk) -> Vector3:
	if not _under_roof(vf) or vf.places == null or not vf.places.points.has(&"saloon"):
		return Vector3.INF
	var keep := vf.folk_man(BarService.BARKEEP)
	if keep == null or keep.limp or not keep.physiology.is_conscious() 			or keep.global_position.distance_to(player.global_position) > float(cfg("floor").house_m):
		return Vector3.INF
	return vf.places.points[&"saloon"]


## The town's news of it, held by those who saw (TownNews.happen, a happening with you the man it was done to):
## `laid_out`, or `laid_out_robbed` where he had your purse. The man himself holds it too (else the talk tells him of
## his own deed), but with nobody's name to it: its words are a watcher's, and he's not one to say who.
func _news_of_it(vf: ValleyFolk, man: HumanBody, took: int) -> void:
	if vf == null or vf.news == null:
		return
	var news := vf.news
	var r := news.happen(&"laid_out_robbed" if took > 0 else &"laid_out", man, null, player.global_position,
			"his purse", [], [man, player], player)
	r.whom = TownNews.HARLAN
	for pid: StringName in news.versions:
		var v := news.version_of(pid, int(r.id))
		if not v.is_empty():
			v.whom = TownNews.HARLAN
	var own := news._happen_version(man.person_id, r, &"")
	own.whom = TownNews.HARLAN
	news.said(man.person_id, int(r.id))  # (nor to your face: what he has to say to you is room.beaten's)


## Both fists while he holds you: twisting out of it, by your arms against his strength.
func _escape() -> void:
	var you := 1.0
	var phys := player.wounds.physiology if player.wounds else null
	if phys:
		you = (phys.muscle_strength("arm", "r") + phys.muscle_strength("arm", "l")) * 0.5
	if held_by != null and held_by.escape_press(you):
		log.append(["escaped"])


func end_all() -> void:
	_let_go(&"off")
	for f: TryBrawlFoe in foes.values():
		f.release()
	foes.clear()
	held_by = null


# --- Lines ----------------------------------------------------------------------------------------------

static func lines() -> Dictionary:
	if _lines.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(LINES_PATH))
		_lines = (j as Dictionary).get("lines", {}) if j is Dictionary else {"_": {}}
	return _lines


## The man you're fighting says his `kind` line, once a fight, through Speech (its gate: him there, awake).
func say_once(foe: TryBrawlFoe, kind: String) -> bool:
	if foe.said.has(kind):
		return false
	foe.said[kind] = true
	return _say(foe.man, kind, player)


func _say(who: HumanBody, kind: String, to: Node) -> bool:
	var l: Dictionary = lines().get(kind, {})
	var words: Array = l.get("words", [])
	if who == null or not is_instance_valid(who) or words.is_empty():
		return false
	var text := String(words[_rng.randi() % words.size()])
	var opts := {"tier": Speech.Tier.VIOLENCE, "key": "brawl." + kind, "needs": {"to": {"alive": true}}}
	if to != null:
		opts["to"] = to
	else:
		opts.erase("needs")
	var ok := Speech.say(who, text, opts)
	if ok:
		log.append(["said", kind, who.person_id])
	return ok


## The room: the barman calls across (a `counter` man within 14 m), a man in it eggs it on.
func _room_lines(m: HumanBody) -> void:
	var vf := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf == null:
		return
	for pid: StringName in vf.people:
		var bm := vf.folk_man(pid)
		if bm == null or bm == m or not bm.physiology.is_conscious():
			continue
		var b := vf.block_now(vf._person(pid), vf.hour())
		if String(b.get("do", "")) == "counter" and bm.global_position.distance_to(m.global_position) <= 14.0:
			_room_said["barkeep"] = _say(bm, "barkeep", player)
			break
	_room_say("crowd", m)


## The nearest free man in the room (not in the fight) says `kind`.
func _room_say(kind: String, m: HumanBody) -> void:
	if _room_said.get(kind, false) == true and kind != "down":
		return
	var vf := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf == null or vf.happen == null:
		return
	var best: HumanBody = null
	var best_d := 12.0
	for pid: StringName in vf.people:
		var bm := vf.folk_man(pid)
		if bm == null or bm == m or foes.has(bm.get_instance_id()) or not vf.happen.is_free(pid):
			continue
		var d := bm.global_position.distance_to(m.global_position)
		if d < best_d:
			best = bm
			best_d = d
	if best != null:
		_room_said[kind] = _say(best, kind, null)


## His friend (a `friend` or `family` tie on the cards) close by, with the nerve for it, joins in on his side.
func _friend_joins(m: HumanBody) -> void:
	var vf := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf == null or vf.happen == null:
		return
	var fo := cfg("foe")
	if TownStrangers.is_one(m.person_id):
		for o: HumanBody in vf.happen.strangers.rough.mates(m, float(fo.friend_m)):
			if TryBrawlFoe.may_fight(o):
				var of := engage(o)
				of.will = maxf(of.will, float(fo.fights_at) + 0.1)
				_say(o, "friend", player)
				log.append(["friend", o.person_id])
				return
		return
	for pid: StringName in vf.people:
		var fm := vf.folk_man(pid)
		if fm == null or fm == m or fm.global_position.distance_to(m.global_position) > float(fo.friend_m):
			continue
		if not vf.happen.tie(pid, m.person_id) in ["friend", "family"] or not vf.happen.is_free(pid):
			continue
		if float(ValleyFolk.dials_of(vf._person(pid)).get("nerve", 0.5)) < 0.4 or not TryBrawlFoe.may_fight(fm):
			continue
		var f := engage(fm)
		f.will = maxf(f.will, float(fo.fights_at) + 0.1)
		_say(fm, "friend", player)
		log.append(["friend", pid])
		return


# --- The town's own fist fight, with the switch on (TownTrouble.punch, _at_harlan) ------------------------

## The man about to be struck knows it's a fist (CivilianBrain.fist_from: his cry is a struck man's, #2206).
static func _fist_on(m: HumanBody, by: Node) -> void:
	var brain := m.get_node_or_null(^"Brain") as CivilianBrain
	if brain != null:
		brain.fist_from(by)


## A townsman's fist at another's head (TownTrouble.punch): the brawl's blow (take_blow: the bruise, the nose,
## the concussion), his swing and the other's head snapped back (TryBrawlReact); `down` past his catch.
static func town_punch(m: HumanBody, at_man: HumanBody, down: bool, pd: Dictionary, down_extra: float) -> void:
	var dir := at_man.global_position - m.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var at := at_man.global_position + Vector3.UP * 1.6 - dir * 0.1
	var head := at_man.parts.get(&"head") as Node3D
	if head == null:
		return
	var mass := float(pd.get("mass", 4.0))
	var speed := float(pd.get("speed", 7.0))
	var k := PlayerShove.knock(mass, speed, at_man._body_mass(), false)
	var mom := float(k.momentum)
	var joules := float(pd.get("joules", 45.0))
	TryBrawlReact.swing(m, at_man)
	_fist_on(at_man, m)
	at_man.take_blow(head, joules, at, dir, mom)
	TryBrawlReact.took(at_man, joules, -1.0)
	if down and not at_man.limp:
		mom = maxf(mom, at_man._body_mass() * (at_man.catch_speed() + down_extra))
		at_man.take_push(at, dir, mom, 0.0, m)
	m.face(at_man.global_position + Vector3.UP * 1.5)


## A townsman swings at you (TownTrouble._at_harlan): with the brawl, it's a fight: he squares up and swings by
## the lab's timing (your guard can take it). True if it's taken here.
static func town_at_harlan(m: HumanBody, p: Node3D) -> bool:
	if not p is Player or (p as Player).brawl == null:
		return false
	var b := (p as Player).brawl as TryBrawl
	if not b._awake():
		return true  # (you're down: he leaves it)
	if m.get_node_or_null(^"Brain") as CivilianBrain == null and not TownStrangers.is_one(m.person_id):
		return false
	var f := b.engage(m)
	f.will = maxf(f.will, float(cfg("foe").fights_at) + 0.05)
	f.swing_t = 0.0
	return true


func _flat_look() -> Vector3:
	var f := -player.camera.global_basis.z if player.camera else player.get_forward()
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else player.get_forward()


# --- The arms -------------------------------------------------------------------------------------------

func _draw_arms() -> void:
	if arms == null:
		return
	var shove_busy := player.shove != null and player.shove.move != &""
	arms.up = 0.0 if shove_busy and not holding() else up
	arms.cover = guard
	var pc := cfg("punch")
	for i in 2:
		var p: Dictionary = _punch[i]
		var b: Dictionary = _btn[i]
		arms.wind[i] = smoothstep(float(pc.tap_s), float(pc.wind_full_s), float(b.t)) if bool(b.down) and not bool(b.both) \
				and not (holding() and bool(grip.hands[i])) else 0.0
		if p.is_empty():
			arms.punch_k[i] = 0.0
		else:
			var kc: Dictionary = pc[String(p.kind)]
			var t := float(p.t)
			var hit := float(kc.hit_at)
			arms.punch_k[i] = smoothstep(0.0, hit, t) if t < hit else 1.0 - smoothstep(hit + 0.04, float(kc.time), t)
			arms.hook(i, float(p.wind))
			var to := Vector3(0.05 * (1.0 if i == 0 else -1.0), -0.08, -float(pc.reach_m) * 0.78)
			if p.get("at", Vector3.INF) != Vector3.INF and player.camera:
				to = player.camera.global_transform.affine_inverse() * (p.at as Vector3)
			arms.punch_to[i] = to
		if holding() and bool(grip.hands[i]):
			var m := grip.man as HumanBody
			var chest := (m.parts.get(&"chest") as Node3D).global_position if m.parts.has(&"chest") else m.global_position + Vector3.UP * 1.3
			var side := m.global_basis.x * (0.09 if i == 0 else -0.09)
			var lapel := chest + side + Vector3.UP * 0.1 - _flat_look() * 0.12
			arms.grip_at[i] = player.camera.global_transform.affine_inverse() * lapel if player.camera else Vector3.ZERO
			arms.grip_k[i] = clampf(float(grip.t) / float(cfg("grab").time), 0.0, 1.0)
		else:
			arms.grip_k[i] = move_toward(float(arms.grip_k[i]), 0.0, get_physics_process_delta_time() / float(cfg("grab").let_go_s))
	arms.pose()
