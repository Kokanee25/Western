class_name PlayerShove
extends Node
## Your shove and kick (issue #479; Sean, 2026-10-28: "put bad men over and through furniture,
## over rails and down stairs"). A two-handed shove, quick and at arm's length; a front kick,
## slower and harder, and a moment off
## balance after. Both with a gun in hand: with the revolver up the shove is your left hand alone.
## Since #1868 (Sean, 2026-12-11: "E is interact") each has its own key: V the shove (the pad's left
## shoulder), F the kick (the right stick's click). E is only ever `interact`.
##
## Nothing canned: what it gives is worked out as a knock between the part of you behind it and
## what it lands on (ShoveTuning), and the rest is theirs: a man takes it by HumanBody.take_push
## (over if it's more than he can catch with a step, else a stagger back that goes over whatever's
## behind him), a kit prop by KitProp.take_blow (it breaks, slides or holds), a loose thing by its
## own, a wall or a post holds and your foot takes the stop. A miss is a miss. A hurt leg kicks
## weakly or not at all; a kick on a stair may cost you your footing. Laying hands on a man is a
## deed (Events.deed: `shove`, `kick`, and kicking a man who's down, `kick_down`).

## Each one's outcome, as it lands (the lab, the tests): {move, what (&"man", &"prop", &"wall",
## &"thing", &"miss", &"slip", &"cant"), result, momentum, speed, at, ...}.
signal landed(info: Dictionary)

var player: Player
var tuning: ShoveTuning
## The move under way (&"shove", &"kick"), and how far into it (s); &"" when you're free.
var move := &""
var t := 0.0
## The last one's outcome (`landed`).
var last := {}
## How many moves have come to something (landed, missed, couldn't): `last` alone can't say a new one
## came (#1116: two misses are the same Dictionary, so the bridge called the second "busy").
var told := 0
## The lab and the bridge: start this move next tick as if the key had done it.
var wants := &""

var _struck := false
var _one_hand := false
var _with_held := false  ## the shove's with the shotgun (or the bucket) in both hands
var _speed := 0.0  ## the boot's or hands' own speed this move (a hurt leg's less)
var _recover := 0.0  ## s off balance left after a kick
var _slipped := 0.0  ## s down on a stair after losing your footing
var _rng := RandomNumberGenerator.new()
## The kick's weight (#1882): the hit-stop left (s), how hard the last contact stopped you (0 it gave
## all the way, 1 held fast), this kick's lunge (m) and your way along it as it started (m/s), the
## jar back (a spring, m), the shake (degrees, dying), the stumble's roll, the wait before another.
var _stop := 0.0
var _stopped := false
var _hard := 0.0
var _lunge := 0.0
## How far the view may lunge before it meets what's in front (m): never through a door you're against.
var _room := 99.0
## How far ahead of your hips the kicking boot can go before it meets something (m, flat, from your
## middle): the leg bends against a door rather than going through it (PlayerBody.kick_leg).
var leg_room := 99.0
var _fwd := 0.0
var _jar := PlayerMotion.Spring.new()
var _roll := PlayerMotion.Spring.new()
var _nod := PlayerMotion.Spring.new()  ## the head's nod at the contact (deg)
var _sink := PlayerMotion.Spring.new()  ## your weight coming down onto the planted leg (m)
var _shake := 0.0
var _again := 0.0
## What's in your hands for this kick: &"" none, &"pistol" (one hand free), &"long" (both on it).
var _held_kind := &""
## The kick's phases as they came (the tests: wind-up, drive, contact, recovery), and the hit-stops held.
var phases: Array[StringName] = []
var hit_stops := 0
## The camera's furthest lunge this kick (m forward), for the tests and the bridge.
var lunge_seen := 0.0
var _arms: Node3D
var _hands: Array[HeldHand] = []

## Your hands as they go out (camera space): from low and close to out at arm's length.
const HAND_FROM := Vector3(0.17, -0.42, -0.2)
const HAND_TO := Vector3(0.16, -0.17, -0.6)
## ... and the gun in both hands pushed out this far (m).
const HELD_OUT := 0.3


func _ready() -> void:
	if tuning == null:
		tuning = ShoveTuning.t()
	_rng.seed = 479


## How fast you can move now (a share of your pace): off balance after a kick, down after a slip.
func pace() -> float:
	if _slipped > 0.0:
		return 0.2
	if move == &"kick" and not _struck and _fwd > 1.0:
		return 1.0  # (from a run your body carries on into it: the lunge)
	if move == &"kick" or _recover > 0.0:
		return tuning.kick_pace
	return 1.0


## Down on the tread after losing your footing.
func slipped() -> bool:
	return _slipped > 0.0


## The view dipped as you kick (degrees, down): you look down your leg at him as it comes up, so
## you see it go in.
const KICK_LOOK := 15.0


## Where the kick's beat is: &"windup", &"drive", &"contact" (held), &"recovery", or &"".
func phase() -> StringName:
	if move != &"kick":
		return &""
	if _stop > 0.0:
		return &"contact"
	if t < tuning.kick_windup:
		return &"windup"
	if t < tuning.kick_hit_at:
		return &"drive"
	return &"recovery"


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## The kick's own move of your eyes (head space, m: x right, y up, z back): leaned back on the
## wind-up, lunged forward and dipped as the boot drives, jarred back off what it hit, eased back.
func view_offset() -> Vector3:
	var off := Vector3(0.0, _sink.x, _jar.x)
	if move != &"kick":
		return off
	var tu := tuning
	var w := maxf(tu.kick_windup, 0.01)
	var h := maxf(tu.kick_hit_at, w + 0.01)
	if t < w:
		var s := _ease(t / w)
		off += Vector3(0.0, tu.windup_up * s, tu.windup_back * s)
	elif t < h:
		# The body drives in with the leg (#1914): on the leg's own accelerating curve, the hips behind the boot.
		var s := lerpf(_ease((t - w) / (h - w)), drive(t), 0.6)
		off += Vector3(0.0, lerpf(tu.windup_up, -tu.lunge_dip, s), lerpf(tu.windup_back, -minf(_lunge, _room), s))
	else:
		var s := _ease((t - h) / maxf(tu.kick_time - h, 0.01))
		off += Vector3(0.0, lerpf(-tu.lunge_dip, 0.0, s), lerpf(-minf(_lunge, _room), 0.0, s))
	# Never the eye into what it kicked (#1921): the jar's rebound and a lurch stop short of it.
	off.z = maxf(off.z, -_room)
	return off


## Your eyes where they'd be without the kick's lean and lunge (the reach is measured from them: a
## running kick's lunge took the view through the door you were against, and the boot found nothing).
func _eye() -> Vector3:
	return player.camera.global_position - player.global_basis * view_offset()


## The room ahead of the boot (m, from your middle): cast level at the kick's height along your look.
func _leg_room() -> float:
	var look := -player.camera.global_basis.z
	var flat := Vector3(look.x, 0.0, look.z).normalized()
	var from := player.global_position + Vector3.UP * tuning.kick_height
	var q := PhysicsRayQueryParameters3D.create(from, from + flat * 1.6, Layers.WORLD, [player.get_rid()])
	var hit := World.space(player).intersect_ray(q)
	return 99.0 if hit.is_empty() else from.distance_to(hit.position)


## The room ahead for the lunge (m), cast from your eyes along your look while the leg drives in.
func _lunge_room() -> float:
	var fwd := -player.camera.global_basis.z
	var from := _eye()
	var q := PhysicsRayQueryParameters3D.create(from, from + fwd * (_lunge + 0.3), Layers.WORLD, [player.get_rid()])
	var hit := World.space(player).intersect_ray(q)
	return 99.0 if hit.is_empty() else maxf(from.distance_to(hit.position) - 0.22, 0.0)


## The view's pitch from the kick (degrees, up): tipped back on the wind-up, down your leg as it goes
## in, back up as it comes down; and the contact's shake.
func view_pitch() -> float:
	var shake := _shake * sin(World.now() * 97.0) + _nod.x
	if move != &"kick":
		return shake
	var tu := tuning
	var w := maxf(tu.kick_windup, 0.01)
	var h := maxf(tu.kick_hit_at, w + 0.01)
	var p := 0.0
	var wound := tu.windup_tip - tu.windup_look  # (leaned back, watching the knee come up: #1914)
	if t < w:
		p = wound * _ease(t / w)
	elif t < h:
		p = lerpf(wound, -KICK_LOOK, _ease((t - w) / (h - w)))
	else:
		p = lerpf(-KICK_LOOK, 0.0, _ease((t - h) / maxf(tu.kick_time - h, 0.01)))
	return p + shake


## The view's roll from the kick (degrees, left): the shake, and a stumble on after a kick at nothing.
func view_roll() -> float:
	return _roll.x + _shake * 0.6 * sin(World.now() * 71.0 + 1.3)


## Your kicking leg (PlayerBody): drawn up (x, 0-1) on the wind-up, out straight (y, 0-1) as it
## drives in (#1914: accelerating to the contact, `drive`), held there through the contact, giving back
## off it, the knee drawn back up, and the foot down.
func leg() -> Vector2:
	if move != &"kick":
		return Vector2.ZERO
	var tu := tuning
	var w := maxf(tu.kick_windup, 0.01)
	var h := maxf(tu.kick_hit_at, w + 0.01)
	var up := _ease(t / w)
	var out := drive(t)
	if t >= h:
		var r := t - h
		var rt := maxf(tu.kick_recoil_time, 0.01)
		var rc := maxf(tu.kick_rechamber, 0.01)
		if r < rt:
			out = 1.0 - tu.kick_recoil * _ease(r / rt)
		else:
			out = (1.0 - tu.kick_recoil) * (1.0 - _ease((r - rt) / rc))
		# The foot goes down once the knee's on its way back.
		var down_from := rt + rc * 0.5
		up = 1.0 - _ease((r - down_from) / maxf(tu.kick_time - h - down_from, 0.01))
	return Vector2(up, out)


## How far out the boot's drive is at `at` s into the kick (0-1): x^power over the drive, so it's
## fastest as it lands (#1914: "the boot decelerates visually into contact").
func drive(at: float) -> float:
	var w := tuning.kick_windup
	var h := maxf(tuning.kick_hit_at, w + 0.01)
	return pow(clampf((at - w) / (h - w), 0.0, 1.0), tuning.kick_drive_power)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_slipped = maxf(_slipped - delta, 0.0)
	_recover = maxf(_recover - delta, 0.0)
	_again = maxf(_again - delta, 0.0)
	_jar.step(0.0, delta, tuning.jar_hz, tuning.jar_damping)
	_roll.step(0.0, delta, 2.2, 0.8)
	_nod.step(0.0, delta, 3.2, 0.45)
	_sink.step(0.0, delta, 2.6, 0.6)
	_shake *= exp(-delta * 14.0)
	if move == &"" and _slipped <= 0.0 and _again <= 0.0:
		if wants != &"":
			_start(wants)
			wants = &""
		elif player.input_enabled:
			# Their own keys (#1868): V shoves, F kicks, each on the press. E is never either.
			if Input.is_action_just_pressed(&"kick"):
				_start(&"kick")
			elif Input.is_action_just_pressed(&"shove") and not (player.brawl and player.brawl.owns_shove()):
				_start(&"shove")  # (holding a man with `try brawl` on, V is its throw: TryBrawl)
	if move != &"":
		if _stop > 0.0:
			_stop -= delta  # (held on contact: the kick's own motion, not the world)
		else:
			t += delta
		var hit_at := tuning.kick_hit_at if move == &"kick" else tuning.shove_hit_at
		if move == &"kick" and not _struck:
			_room = minf(_room, _lunge_room())
		elif move == &"kick":
			_room = _lunge_room()  # (after the contact: a door that gave way lets you on after it)
		if move == &"kick":
			leg_room = _leg_room()
		if not _struck and t >= hit_at:
			_struck = true
			_strike()
		var ph := phase()
		if ph != &"" and (phases.is_empty() or phases.back() != ph):
			phases.append(ph)
		if move == &"kick":
			lunge_seen = maxf(lunge_seen, -view_offset().z)
		if t >= (tuning.kick_time if move == &"kick" else tuning.shove_time):
			if move == &"kick":
				_recover = tuning.kick_recover
				_again = tuning.kick_again
			move = &""
	_show_hands()


func _start(kind: StringName) -> void:
	var p := player.wounds.physiology if player.wounds else null
	_one_hand = false
	_with_held = false
	if kind == &"kick":
		# The leg you kick with and the one you stand on.
		if p and (not p.leg_ok("r") or not p.leg_ok("l") or p.legs_paralysed()):
			_tell({"move": kind, "what": &"cant"}, "Your leg won't take a kick.")
			return
		_speed = tuning.kick_speed * (p.muscle_strength("leg", "r") if p else 1.0)
		# Your own way into it (the lunge: a running kick carries you further into it, and lands harder).
		var look := -player.camera.global_basis.z if player.camera else player.get_forward()
		var flat := Vector3(look.x, 0.0, look.z).normalized()
		_fwd = maxf(player.velocity.dot(flat), 0.0)
		_lunge = minf(tuning.lunge + tuning.lunge_per_mps * _fwd, tuning.lunge_most)
		var w := player.weapon
		var held := w != null and w.selected and w.drawn and not w.is_put_away()
		_held_kind = (&"pistol" if (w is RevolverViewmodel or w is DynamiteViewmodel) else &"long") if held else &""
		phases.clear()
		lunge_seen = 0.0
		_room = 99.0
		_stop = 0.0
		if _on_stair() and _rng.randf() < tuning.stair_slip:
			_slipped = tuning.slip_time
			player.motion.thump(tuning.thump_max)
			_tell({"move": kind, "what": &"slip"}, "Your boot goes out from under you on the stair.")
			return
	else:
		var w := player.weapon
		var held := w != null and w.selected and w.drawn and not w.is_put_away()
		_one_hand = held and (w is RevolverViewmodel or w is DynamiteViewmodel)
		# The shotgun or a bucket in both hands: you shove with it held across you.
		_with_held = held and not _one_hand
		var arms := 0.0
		if p:
			var left := p.muscle_strength("arm", "l") if p.can_hold("l") else 0.0
			var right := p.muscle_strength("arm", "r") if p.can_hold("r") else 0.0
			# One hand free (the other on the gun): the free one, or the gun hand if that's all you
			# have; both, their mean.
			arms = (left if left > 0.05 else right) if _one_hand else (left + right) * 0.5
		else:
			arms = 1.0
		if arms <= 0.05:
			_tell({"move": kind, "what": &"cant"}, "You've no arm to shove with.")
			return
		_speed = tuning.shove_speed * arms
	move = kind
	t = 0.0
	_struck = false
	_stopped = false


func _tell(info: Dictionary, words := "") -> void:
	last = info
	told += 1
	if words != "" and player.wounds:
		player.wounds.say(words, 2.0)
	landed.emit(info)


## On a stair's walking ramp (Layers.WALK, under its treads).
func _on_stair() -> bool:
	var q := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 0.3, player.global_position + Vector3.DOWN * 0.3, Layers.WALK)
	return not World.space(player).intersect_ray(q).is_empty()


## The moment it lands: what's there, and what it does.
func _strike() -> void:
	var tu := tuning
	var kick := move == &"kick"
	var cam := player.camera
	var fwd := -cam.global_basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	flat = flat.normalized() if flat.length() > 0.01 else player.get_forward()
	var reach := tu.kick_reach if kick else tu.shove_reach
	var share := (tu.kick_mass_share if kick else tu.shove_mass_share) * (tu.shove_one_hand if _one_hand else 1.0)
	var m_e := tu.mass * share
	# Your own way along it adds to the hands' or boot's speed (a shove on the run is harder).
	# ... and a kick's lunge carries the run you came in with into the boot (#1882, Sean 2026-12-13: "your
	# own speed goes into the boot"): the body's way at the kick's start, kept through the drive.
	var body := maxf(player.velocity.dot(flat), 0.0)
	if kick:
		body = maxf(body, _fwd)
	var v := _speed + body
	var hit := _find(_eye() if kick else cam.global_position, fwd, reach)
	if hit.is_empty() and kick:
		# Looking low at a door's foot from a stride off, the look's line runs past the reach while the
		# boot, driven out level at its own height, lands on it (#1882's playtest: "nothing within reach").
		# (From 0.3 m behind your middle it reaches as far as a kick may land, reach + 0.15 (`_find`); from 0.45
		# it fell 3 cm short, and a door that had given a little at the first kick was missed by the next, #1921.)
		hit = _find(player.global_position + Vector3.UP * tu.kick_height - flat * 0.3, flat, reach)
	var info := {"move": move, "speed": v, "mass": m_e, "one_hand": _one_hand}
	if hit.is_empty():
		info.what = &"miss"
		GameAudio.play(player, &"whoosh", cam.global_position + flat * 0.5, {"volume_db": -10.0, "delay": false})
		if kick:
			player.motion.thump(0.15)
			# Nothing there to stop you: you stumble on after it.
			player.pushed(flat * (tu.stumble + _fwd * tu.carry_on))
			_roll.kick(-tu.stumble_roll * 9.0 * (1.0 if _rng.randf() < 0.5 else -1.0))
			info.stumbled = true
		_tell(info)
		return
	var c: Object = Structure.resolve(hit).collider
	var at: Vector3 = hit.point
	info.at = at
	var man: Variant = c.get_meta(&"human_body") if c and c.has_meta(&"human_body") else null
	if man is HumanBody:
		_on_man(man as HumanBody, c, at, flat, kick, m_e, v, info)
	elif c is StructureMember:
		_on_member(c as StructureMember, at, flat, kick, m_e, v, info)
	elif c and ((c.has_meta(&"glass_prop") and c.get_meta(&"glass_prop") is GlassProp) or c is RigidBody3D):
		var gp: Variant = c.get_meta(&"glass_prop") if c.has_meta(&"glass_prop") else null
		if gp is LooseProp:
			info.result = (gp as LooseProp).take_blow(at, flat * m_e * v, m_e)
		elif gp is GlassProp:
			# A bottle, a lamp: next to the boot or the hands it weighs nothing, and goes on at their
			# speed, or breaks if that's past what its glass takes.
			var g := gp as GlassProp
			if v >= float(g.definition.get("breaks_at", 3.0)):
				g.shatter(at, flat)
				info.result = &"broke"
			else:
				g.wake(flat * v)
				info.result = &"moved"
		else:
			var rb := c as RigidBody3D
			var mu := m_e * rb.mass / (m_e + rb.mass)
			RubbleRest.let_go(rb)  # (lying in its cell: its own again before it moves)
			rb.apply_impulse(flat * mu * v, at - rb.global_position)
			info.result = &"moved"
		info.what = &"thing"
		info.momentum = m_e * v
		GameAudio.play(player, &"impact_wood", at, {"volume_db": -6.0})
		player.motion.thump(0.15)
		_tell(info)
	else:
		info.what = &"wall"
		_held_fast(at, kick, v, info)


## What a kick now would land on, as `_strike` finds it ({collider, point}, or {} for a miss): a prompt for a
## kick names what the boot would meet, not what the crosshair's near (#2011: "F: kick the door" up while the
## kicks landed on its jamb).
func kick_would_hit() -> Dictionary:
	var tu := tuning
	if tu == null or player.camera == null:
		return {}
	var fwd := -player.camera.global_basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	flat = flat.normalized() if flat.length() > 0.01 else player.get_forward()
	var hit := _find(_eye(), fwd, tu.kick_reach)
	if hit.is_empty():
		hit = _find(player.global_position + Vector3.UP * tu.kick_height - flat * 0.3, flat, tu.kick_reach)
	return hit


## What `m_e` kg of you at `v` m/s gives something of `big_m` kg it meets and moves on with (an
## inelastic knock): its momentum (N*s), and for a kick the energy that is to the part it lands on
## (a shove's is a push and harms nothing). The lab works out its pushes here too.
static func knock(m_e: float, v: float, big_m: float, kick: bool) -> Dictionary:
	var p := m_e * big_m / (m_e + big_m) * v
	return {"momentum": p, "joules": 0.5 * p * p / big_m if kick else 0.0}


## The first thing a sphere a hand's width sent out along your look meets, within reach of your
## middle: {collider, point}, or {}.
func _find(from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var space := World.space(player)
	var shape := SphereShape3D.new()
	shape.radius = 0.12
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	# From the eyes: they're a little ahead of your middle, and the reach is measured from it.
	var length := reach + 0.45
	q.motion = dir * length
	q.collision_mask = Layers.WORLD | Layers.BODY_PARTS
	q.exclude = [player.get_rid()]
	PartsSync.along(from, from + dir * length, PartsSync.REACH + 0.12)
	var frac := space.cast_motion(q)
	if OS.has_environment("SHOVE_DEBUG"):
		print("shove cast from %s dir %s len %.2f -> %s" % [from, dir, length, frac])
	if frac[1] >= 1.0:
		return {}
	q.transform = Transform3D(Basis.IDENTITY, from + dir * length * frac[1])
	q.motion = Vector3.ZERO
	var rest := space.get_rest_info(q)
	if rest.is_empty():
		return {}
	var point: Vector3 = rest.point
	var mid := player.global_position
	if Vector2(point.x - mid.x, point.z - mid.z).length() > reach + 0.15:
		return {}
	return {"collider": instance_from_id(rest.collider_id), "point": point}


func _on_man(man: HumanBody, part: Object, at: Vector3, flat: Vector3, kick: bool, m_e: float, v: float, info: Dictionary) -> void:
	var tu := tuning
	var dir := flat
	var big_m: float
	if man.limp:
		# On the floor: the boot goes in forward and down, into the part it meets.
		dir = (flat + Vector3.DOWN * 0.4).normalized()
		big_m = float((part as Node).get_meta(&"mass", 10.0)) if part is Node else 10.0
	else:
		# Standing: the hands land on his chest, the boot in his belly, on the skin toward you.
		var seg := &"abdomen" if kick else &"chest"
		var p3 := man.parts.get(seg) as Node3D
		if p3:
			var y := man.global_position.y + (tu.kick_height if kick else tu.shove_height)
			at = Vector3(p3.global_position.x, minf(maxf(y, man.global_position.y + 0.8), p3.global_position.y + 0.15), p3.global_position.z) - flat * 0.12
		big_m = man._body_mass()
	var k := knock(m_e, v, big_m, kick)
	var p: float = k.momentum
	var joules: float = k.joules
	var was_down := man.limp
	var result := man.take_push(at, dir, p, joules, player)
	info.merge({"what": &"man", "who": man.person_id, "result": result, "momentum": p, "joules": joules,
			"his_speed": p / big_m, "catch": man.catch_speed() if not was_down else 0.0, "down_before": was_down,
			"at": at}, true)
	Events.deed.emit(player, (&"kick_down" if was_down else &"kick") if kick else &"shove", man, at)
	Events.noise.emit(at, 8.0, &"scuffle", player)
	GameAudio.play(player, &"thump", at, {"volume_db": -2.0 if kick else -8.0})
	player.motion.thump(minf(p * tu.thump_per_ns, tu.thump_max))
	if kick:
		_contact(0.35, flat)  # (a man gives under it)
	_tell(info)


func _on_member(m: StructureMember, at: Vector3, flat: Vector3, kick: bool, m_e: float, v: float, info: Dictionary) -> void:
	var s := m.get_parent()
	info.member = String(m.member_id)
	if s is KitProp:
		info.what = &"prop"
		info.momentum = m_e * v
		info.result = (s as KitProp).take_blow(m, at, flat * m_e * v, m_e)
		GameAudio.play(player, &"impact_wood", at, {"volume_db": -4.0})
		Events.noise.emit(at, 10.0, &"crash", player)
		if info.result != &"held":
			# Knocked over or broken, the prop itself the deed's target (#1677: a chair's answers are
			# TownManners' chair rows; nobody's "My glass!" for it): who did it is known (TownManners._who_did).
			Events.deed.emit(player, &"damage", s, at)
		player.motion.thump(minf(m_e * v * tuning.thump_per_ns * 0.5, tuning.thump_max))
		_tell(info)
		return
	info.what = &"wall"
	var e := 0.5 * m_e * v * v
	var leaf := door_leaf_of(m)
	if kick and leaf != null and m.kind != &"glass":
		_on_door(leaf, at, flat, e, info)
		return
	if s is Structure and m.kind == &"glass":
		(s as Structure).break_member(m, flat * v)
		info.result = &"broke"
		# Heard and seen (#1213: the store's door glass broke and nobody turned).
		Events.noise.emit(at, 14.0, &"crash", player)
		Events.deed.emit(player, &"damage", m, at)  # (what broke: its keeper's words fit it, #1677)
		_tell(info)
		return
	if kick and s is Structure and e > BodyImpacts.capacity(s as Structure, m):
		# More than it can take: a boot through a rail or a board.
		(s as Structure).break_member(m, flat * v * 0.3)
		info.result = &"broke"
		info.joules = e
		GameAudio.play(player, &"timber_crack", at, {"volume_db": -4.0})
		Events.noise.emit(at, 14.0, &"crash", player)
		Events.deed.emit(player, &"damage", m, at)
		player.motion.thump(0.3)
		_contact(0.25, flat)
		_tell(info)
		return
	if kick and s is Structure and WoodFracture.takes(m):
		# Wood made to crack (#1921, WoodFracture.blow: a hitching rail; a kit prop's own take_blow does it):
		# short of breaking it, the kick stays in it as cracks along its grain where the boot landed.
		var r := WoodFracture.blow(m, at, flat, e, BodyImpacts.capacity(s as Structure, m))
		if not r.is_empty():
			info.cracks = r
	_held_fast(at, kick, v, info)


## The door a member hangs in (a town's leaf, Doors; or one a mission hung itself: meta `door_leaf`).
func door_leaf_of(m: StructureMember) -> DoorLeaf:
	if m.has_meta(&"door_leaf"):
		return m.get_meta(&"door_leaf") as DoorLeaf
	var doors := Doors.find(get_tree())
	return doors.leaf_of(m) if doors else null


## A kick on a door (#1882): the door takes it (DoorKick) and shows it; you feel how much it gave. A
## barred door jars you back off it; the one that bursts lets your leg on through it.
func _on_door(leaf: DoorLeaf, at: Vector3, flat: Vector3, e: float, info: Dictionary) -> void:
	var doors := Doors.find(get_tree())
	var boot_y := player.global_position.y + tuning.kick_height
	var r: Dictionary
	if doors and doors.leaf_of(leaf.members[0] if not leaf.members.is_empty() else null) == leaf:
		r = doors.kicked(leaf, at, flat, e, boot_y, player)
	else:
		r = DoorKick.of(leaf).take(at, flat, e, boot_y, player) if leaf.is_shut() or (leaf.kick and leaf.kick.burst) else {"stage": &"swung"}
	info.door = r
	info.leaf = leaf
	info.joules = e
	info.momentum = sqrt(2.0 * e * tuning.mass * tuning.kick_mass_share)
	var stage := StringName(r.get("stage", &"held"))
	# (a door already in, or swinging free, gives no "held": the playtest's kicks after the burst said so)
	info.result = &"burst" if stage == &"burst" else (&"open" if stage in [&"open", &"swung"] else (&"gave" if stage in [&"gave", &"split"] else &"held"))
	match stage:
		&"burst":
			_contact(0.2, flat)
			# It gives way: the weight you put behind the boot carries you on after it (a lurch, then caught).
			_jar.kick(-tuning.give_lurch * Settings.view_kick)
			_nod.kick(-tuning.give_nod * Settings.view_kick)
			if _fwd > 0.5:
				player.pushed(flat * _fwd * tuning.carry_on)
		&"swung", &"open":
			_contact(0.1, flat)
		_:
			# How far it's gone tells in the jar: a fresh barred door stops you dead; a door about to
			# go gives under the boot.
			var hold := float(r.get("hold", 0.0))
			_contact(clampf(0.95 - 0.45 * hold, 0.35, 0.95), flat)
	_tell(info)


## The contact felt (#1882): held a beat (the hit-stop, longer the harder), jarred back and shaken by
## how hard it stopped you, a pad's rumble, and off something solid a half step back.
func _contact(hard: float, flat: Vector3) -> void:
	if _stopped:
		return  # (one hit-stop a move, #1914: never stacked)
	_stopped = true
	_hard = hard
	var tu := tuning
	_stop = tu.hit_stop + tu.hit_stop_hard * hard
	hit_stops += 1
	var vk := Settings.view_kick
	_jar.kick(tu.jar_back * hard * 30.0 * vk)
	_shake = tu.shake_deg * hard * vk
	if move == &"kick":
		_nod.kick(-tu.contact_nod * hard * vk)
		_sink.kick(-tu.contact_sink * (0.4 + 0.6 * hard) * vk)
	if hard > 0.5:
		player.pushed(-flat * tu.step_back * (hard - 0.3))
	for pad: int in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, 0.2 + 0.3 * hard, tu.rumble * hard, 0.1 + 0.12 * hard)


## It didn't give (a wall, a post, the bar): the boot stops dead on it, and your foot takes the
## stop (the rest of your leg gives at the knee and hip); hands just meet it.
func _held_fast(at: Vector3, kick: bool, v: float, info: Dictionary) -> void:
	info.result = &"held"
	GameAudio.play(player, &"impact_wood", at, {"volume_db": -6.0 if kick else -14.0})
	if kick and _gives_a_little(at, info):
		# A door that gives a little to each kick (the cabin's barred door, #1111): it takes the
		# blow, not your foot; whoever claims it counts it (`landed`).
		info.result = &"gave"
		player.motion.thump(tuning.thump_max * 0.6)
		_contact(0.8, _flat_look())
		_tell(info)
		return
	if kick:
		_contact(1.0, _flat_look())
		var j := 0.5 * tuning.foot_mass * v * v
		info.joules = j
		var harm := player.wounds.physiology.blow(&"foot_r", j, _rng) if player.wounds else PackedStringArray()
		info.harm = harm
		player.motion.thump(tuning.thump_max)
		if player.wounds:
			player.wounds.say("It doesn't give. Your foot does%s." % (": " + ", ".join(harm) if not harm.is_empty() else ""), 2.5)
	else:
		player.motion.thump(0.1)
	_tell(info)


func _flat_look() -> Vector3:
	var f := -player.camera.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else player.get_forward()


## Something in the group `takes_kicks` says this kick, at `at`, lands on a thing that gives a
## little each time (a barred door working loose) rather than one that stops the boot dead.
func _gives_a_little(at: Vector3, info: Dictionary) -> bool:
	for n in get_tree().get_nodes_in_group(&"takes_kicks"):
		if n.has_method(&"takes_kick") and n.call(&"takes_kick", player, at, info):
			return true
	return false


## Your hands going out for a shove (a Studio man's own, as on the guns: HeldHand), the left alone
## when the revolver's up; with the shotgun in both hands, the gun goes out instead.
func _show_hands() -> void:
	if move == &"kick" and _held_kind != &"long":
		_balance_arms()
		return
	var out := 0.0
	if move == &"shove":
		var tu := tuning
		out = clampf(t / maxf(tu.shove_hit_at, 0.01), 0.0, 1.0) if t < tu.shove_hit_at \
				else clampf(1.0 - (t - tu.shove_hit_at) / maxf(tu.shove_time - tu.shove_hit_at, 0.01), 0.0, 1.0)
	player.motion.push_out = HELD_OUT * out if _with_held else 0.0
	if out <= 0.0 or _with_held:
		if _arms:
			_arms.visible = false
		return
	if _arms == null:
		_build_hands()
	_arms.visible = true
	var k := out * out * (3.0 - 2.0 * out)
	for h in _hands:
		var side := 1.0 if h.right else -1.0
		h.visible = not (_one_hand and h.right)
		h.position = Vector3(HAND_FROM.x * side, HAND_FROM.y, HAND_FROM.z).lerp(Vector3(HAND_TO.x * side, HAND_TO.y, HAND_TO.z), k)


## Kicking with a hand or two free (#1882; Sean: "the arms swing for balance"): the free arms go out
## and back against the leg (the left out wide at the frame's edge, the right back past your hip), the
## revolver's hand stays on it (GunCarry pulls it in). Out with the leg, back as it comes down.
const BALANCE_L := Vector3(-0.42, -0.3, -0.36)
const BALANCE_R := Vector3(0.38, -0.5, -0.05)


func _balance_arms() -> void:
	var l := leg()
	var k := _ease(maxf(l.x * 0.6, l.y))
	if k <= 0.01:
		if _arms:
			_arms.visible = false
		return
	if _arms == null:
		_build_hands()
	_arms.visible = true
	for h in _hands:
		var side := 1.0 if h.right else -1.0
		h.visible = not (_held_kind == &"pistol" and h.right)
		var from := Vector3(HAND_FROM.x * side, HAND_FROM.y - 0.1, HAND_FROM.z)
		h.position = from.lerp(BALANCE_R if h.right else BALANCE_L, k)


func _build_hands() -> void:
	_arms = Node3D.new()
	_arms.name = "ShoveHands"
	player.camera.add_child(_arms)
	for right in [true, false]:
		var h := HeldHand.new(right)
		h.name = "Right" if right else "Left"
		# Palm out ahead of you, fingers up, thumbs in (hand space: palm -X for the right hand, +X
		# for the left; fingers -Z).
		h.basis = Basis(Vector3(0, 0, 1 if right else -1), Vector3(-1 if right else 1, 0, 0), Vector3(0, -1, 0))
		_arms.add_child(h)
		h.shoulder = ShotgunViewmodel.SHOULDER_R if right else ShotgunViewmodel.SHOULDER_L
		h.elbow_pole = ShotgunViewmodel.ELBOW_POLE_R if right else ShotgunViewmodel.ELBOW_POLE_L
		for f: String in HeldHand.FINGERS:
			h.grasp(f, 0.1, 0.2)
		_hands.append(h)
	for mi in _arms.find_children("*", "MeshInstance3D", true, false):
		Layers.hold(mi as MeshInstance3D)
