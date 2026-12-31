class_name PlayerCarry
extends Node
## Taking a downed man with you (#1057, No Law: Harlan gets Earl up the street to the doctor's; the
## prologue's sheriff, #1081): a tap of E by a man down (limp or lying, alive, wounded or dead; his
## collar within PlayerTuning.carry_reach and within carry_view_deg of your view) takes him up over
## your right shoulder, a fireman's carry: his belly on your shoulder (that part of his ragdoll held
## there, eased up over carry_lift_s), the rest of him hanging off it on his joints, head and arms down
## your back, legs down your front, clear of the ground. Carried, not dragged (Sean, 2026-11-18): he
## leaves no trail; what he bleeds goes into your coat (`blood_on_you`), not on the street
## (HumanBody.carried: no pool, no smear). While you have him his parts touch only each other, not
## you or the world (a door frame doesn't catch his boots). A tap again lays him down in front of you.
##
## While you have him: a walk at carry_speed (no run, no jump), no gun (PlayerWounds holds your
## hands: busy_why), and E lays him down (or bangs on a door you're at: PlayerKnock has it then). He's
## put down if you're hit, go down, sit, take a ladder, or if he comes up (not down any more). In the
## group `claims_use`, so E here isn't a shove. Held E isn't this (a scene may want it: the sheriff's
## wound).
## Reusable: any act asks `carrying(man)`; `took` and `let_go` say when.

signal took(man: HumanBody)
signal let_go(man: HumanBody, why: StringName)

var player: Player
## The man you have by the collar, or null.
var him: HumanBody
## How much of his blood is on your hands and cuffs (WoundSigns prints, 0 to PRINTS_PER_HAND): the
## most it's come to while you had him. Stays (it doesn't wash off by itself).
var blood_on_you := 0.0
## Metres you've carried him (flat), this time and all told.
var dragged_m := 0.0
var dragged_total_m := 0.0
var _e_held := 0.0  # how long E's been down this press (a tap takes him up or lays him down)
var _lift_t := 0.0  # how far into lifting him (s)
var _lift_from := Transform3D()  # his belly where you took him up from
## The last thing E did here (&"took", &"let_go", &"") and why he was last let go.
var last := &""
var last_why := &""
var _from := Vector3.ZERO
var _wounds_n := 0
const LOOK_EVERY := 0.25
## A man down that a scene wants got up (meta; NoLawCarry's Earl): E takes him even with a glass in hand.
const RESCUE := &"rescue"
var _look_t := 0.0
var _near: HumanBody


## The man down by you as last looked for (a few times a second): for what asks every tick.
func near_man() -> HumanBody:
	return _near if _near != null and is_instance_valid(_near) else null


func _ready() -> void:
	add_to_group(&"claims_use")


## A mission started again in place (#1116: the sheriff's "start again" kept the last run's
## metres and the blood on your coat): put down whoever you had, and none of it carried over.
func start_over() -> void:
	if carrying():
		_drop(&"start_over")
	blood_on_you = 0.0
	dragged_m = 0.0
	dragged_total_m = 0.0
	last = &""
	last_why = &""
	_e_held = 0.0
	_lift_t = 0.0
	_near = null


func carrying(man: HumanBody = null) -> bool:
	if him == null or not is_instance_valid(him):
		return false
	return man == null or man == him


## A man down by you that E would take (his collar in reach, him in front of you), or null.
func man_here() -> HumanBody:
	if player == null or not player.is_inside_tree() or player.is_crawling or player.ladder != null:
		return null
	if player.seat != null and player.seat.seated():
		return null
	# A glass in your hand: E's for it (#1292), but for a man down a scene wants got up (`RESCUE`, #2001:
	# by Earl with a glass, E dropped the glass and only the next took him up).
	var glass := player.drink != null and player.drink.holding()
	var t := player.tuning
	var fwd := player.get_forward()
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best: HumanBody = null
	var best_d := INF
	var was := near_man()
	for n: Node in player.get_tree().get_nodes_in_group(&"people"):
		var m := n as HumanBody
		if m == null or not is_down(m) or (m.dragged_by != null and m.dragged_by != player):
			continue
		if glass and not m.has_meta(RESCUE):
			continue  # (a glass in hand: only the rescue's man has E over it, #2001)
		# Your crosshair on him (looking down at him, #2000: from 1.9 m the hint went and E did nothing), any
		# part of him is before you and he's a step further; the man E was already for is kept a little past
		# where he'd be found, so the hint doesn't come and go at the edge of your reach.
		var aimed := _aimed_at(m)
		var held := m == was
		var d := _grip_m(m, fwd, 180.0 if aimed else t.carry_view_deg + (HOLD_DEG if held else 0.0))
		var reach := t.carry_reach + (AIM_STEP_M if aimed else 0.0) + (HOLD_M if held else 0.0)
		if d > reach or d >= best_d:
			continue
		if not reach_clear(player, m):
			continue
		best = m
		best_d = d
	if best != null and _door_over(best):
		return null
	return best


## How far (flat, m) your hands are from the nearest part of him you'd take hold of that's before you (within
## `view_deg` of `fwd`, or under you within GRIP_UNDER_M), INF if none. Any of them, not only his collar (#1987,
## the #1980 playtest: stood over Kett at his shot thighs, his neck was 1.4 m off or behind you, and E sat you
## in the shack's chair instead).
func _grip_m(m: HumanBody, fwd: Vector3, view_deg: float) -> float:
	var best := INF
	for sid: StringName in GRIP_PARTS:
		var n := m.parts.get(sid) as Node3D
		if n == null:
			continue
		var to := n.global_position - player.global_position
		if absf(to.y) > 1.6:
			continue
		to.y = 0.0
		var d := to.length()
		if d >= best:
			continue
		if d > GRIP_UNDER_M and rad_to_deg(fwd.angle_to(to / d)) > view_deg:
			continue
		best = d
	if best == INF and m.parts.is_empty():
		var to := collar(m) - player.global_position
		to.y = 0.0
		best = to.length()
	return best


## Your crosshair's on him: within AIM_DEG of one of his parts (as at a door, `_door_over`).
func _aimed_at(m: HumanBody) -> bool:
	if player.camera == null:
		return false
	var eye := player.camera.global_position
	var view := -player.camera.global_basis.z
	for sid: StringName in GRIP_PARTS:
		var n := m.parts.get(sid) as Node3D
		if n == null:
			continue
		var to := n.global_position - eye
		if to.length() > 0.01 and rad_to_deg(view.angle_to(to)) < AIM_DEG:
			return true
	return false


## Your crosshair on him, he's this much further in reach (m): a step in to him.
const AIM_STEP_M := 0.6
## The man E's already for is kept this much further (m) and this much wider of your view (degrees).
const HOLD_M := 0.3
const HOLD_DEG := 25.0


## The parts you'd take a man down by (`_grip_m`): his collar, his body, his thighs.
const GRIP_PARTS: Array[StringName] = [&"neck", &"chest", &"abdomen", &"pelvis", &"thigh_l", &"thigh_r"]
## Within this (flat, m) a part's under you, whichever way you face.
const GRIP_UNDER_M := 0.5


## Your hands can get to him: nothing solid (the world's walls, a shut door) between your eye and one of
## the parts you'd take hold of (#1980, the #1975 playtest: E took Kett up through the barred shack's
## siding, the door never kicked). Any of them will do: a man lying against a wall is reached by his chest.
static func reach_clear(p: Player, m: HumanBody) -> bool:
	for sid: StringName in REACH_PARTS:
		var n := m.parts.get(sid) as Node3D
		# (A hand's width over him: the ground he lies on isn't between, a wall still is.)
		if n != null and point_clear(p, n.global_position + Vector3.UP * REACH_OVER_M):
			return true
	return false


## Nothing solid between your eye and `at` (the world's layer).
static func point_clear(p: Player, at: Vector3) -> bool:
	if p == null or not p.is_inside_tree():
		return false
	var eye := p.camera.global_position if p.camera != null else p.global_position + Vector3.UP * 1.5
	var q := PhysicsRayQueryParameters3D.create(eye, at, Layers.WORLD)
	q.exclude = [p.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## How far over a part `reach_clear` aims (m): #1980's first try aimed at the part and the ground under
## a man lying in the dirt was "between" (test_no_justice_loose_ends).
const REACH_OVER_M := 0.3
## The parts `reach_clear` looks for (the collar's and the body's).
const REACH_PARTS: Array[StringName] = [&"neck", &"chest", &"abdomen", &"pelvis", &"head"]


## At a door (PlayerKnock's, worth banging on or not) with a man down by it, E is the man's only
## when your crosshair's on him (#1525: Earl laid just inside the doctor's door took the E meant for a
## knock): within AIM_DEG of one of his parts; otherwise it's the door's.
func _door_over(m: HumanBody) -> bool:
	if player.knock == null or player.camera == null:
		return false
	if player.knock.door_here(true).is_empty():
		return false
	var eye := player.camera.global_position
	var view := -player.camera.global_basis.z
	for n: Variant in m.parts.values():
		var to := (n as Node3D).global_position - eye
		if to.length() > 0.01 and rad_to_deg(view.angle_to(to)) < AIM_DEG:
			return false
	return true


## How near the crosshair a part of him must be for E to be his at a door (degrees).
const AIM_DEG := 20.0


## Down: on the floor (the ragdoll, or lying posed), not getting up, not a man standing.
static func is_down(m: HumanBody) -> bool:
	return m != null and is_instance_valid(m) and m.is_inside_tree() and (m.limp or m.prone) and not m.rising


## Where you take hold of him: his neck (his chest if he has none left).
static func collar(m: HumanBody) -> Vector3:
	for sid: StringName in [&"neck", &"chest"]:
		var n := m.parts.get(sid) as Node3D
		if n != null:
			return n.global_position
	return m.global_position


## A door held open to you with him (#1845: the doctor at his door, waiting for you to bring the sheriff
## in; E there banged on it again instead of letting him down inside): the place's id, or &"". At that
## door E lays him down; PlayerKnock leaves it be while you have him.
var door_open_for := &""


## A scene's E this tick or the last (#1845: a tap on the sheriff's wound took him up): set by the scene
## (`claim_e`) while E's on what it has under your hand; a tap then doesn't take him up or lay him down.
var _e_claim_frame := -10


func claim_e() -> void:
	_e_claim_frame = Engine.get_physics_frames()


func e_claimed() -> bool:
	return Engine.get_physics_frames() - _e_claim_frame <= 1


## E is for this: you have a man (to let him go), or one's down by you.
func claims_use(p: Player) -> bool:
	return p == player and (carrying() or man_here() != null)


## How fast you go with him, a share of your walk (1 without him).
func pace(_wish := Vector3.ZERO) -> float:
	if not carrying() or player == null:
		return 1.0
	return clampf(player.tuning.carry_speed / maxf(player.tuning.walk_speed, 0.1), 0.05, 1.0)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if carrying():
		_hold(delta)
	elif him != null:
		_drop(&"gone")
	# A tap (let go within carry_tap_s): held, E's for something else (a scene's: his wound). Down
	# and up between two ticks (a tap in one slow frame, #1117) it's never seen down: a tap too.
	var tapped := player.input_enabled and _e_held <= 0.0 and Input.is_action_just_pressed(&"interact") \
			and Input.is_action_just_released(&"interact")
	if player.input_enabled and Input.is_action_pressed(&"interact"):
		_e_held += delta
	elif _e_held > 0.0 or tapped:
		var tap := _e_held <= player.tuning.carry_tap_s
		_e_held = 0.0
		if tap and player.input_enabled and not e_claimed():
			use()
			_look_t = 0.0
			return
	# Looked for a few times a second, not every tick (it's a pass over everyone).
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = LOOK_EVERY
	_near = null if carrying() else man_here()
	# The key's hint while it's what E does (#1985, #1850's critic: "E: take him up" showed once for
	# 1.5 s, "E: put him down" went under the doctor's talk, and he couldn't tell he had him): up while
	# a man's down by you, or while you have him (not at a door: E bangs on it then).
	# (#1987: never under a card, when you can't act.)
	if player.wounds == null or e_claimed() or not player.input_enabled:
		return
	if carrying():
		if (player.knock == null or player.knock.door_here().is_empty()) \
				and not (player.doors != null and is_instance_valid(player.doors.aimed) and player.doors.shoulders(player.doors.aimed)):
			player.wounds.hint("E: put him down", 0.6)
	elif _near != null and hint_for(_near):
		player.wounds.hint("E: take him up", 0.6)


## Whether "E: take him up" is offered for `m` (#2010, the #2007 playtest: it showed 4 s as you walked past
## the downed gang before Kett was found). A downed outlaw only once he's yours (bound by you) or the act
## marks him for it (meta `carry_hint`, Kett's); anyone else down (Joe, the town) always. E still takes any
## man down: only the offer is held back.
func hint_for(m: HumanBody) -> bool:
	if m == null:
		return false
	if m.has_meta(&"carry_hint"):
		return bool(m.get_meta(&"carry_hint"))
	var b := m.get_node_or_null(^"Brain") as OutlawBrain
	return b == null or b is CompanionBrain or b.arrested_by == player  # (Joe's brain is an OutlawBrain too)


## What E does here: lay him down (unless you're at a door: PlayerKnock bangs on it), or take the man
## down by you up.
func use() -> StringName:
	if carrying():
		if player.knock != null and not player.knock.door_here().is_empty():
			return &""
		_drop(&"you")
		return last
	var m := man_here()
	if m != null:
		take(m)
		return last
	return &""


## Take `m` up over your shoulder (true if you have him).
func take(m: HumanBody) -> bool:
	if m == null or not is_down(m) or (m.dragged_by != null and m.dragged_by != player):
		return false
	if carrying():
		_drop(&"another")
	if player.drink != null and player.drink.holding():
		player.drink.set_down()  # (the rescue's E, #2001: the glass set down by you, or let fall: its spill and shards kept)
	him = m
	him.dragged_by = player
	_tear_t = 0.0
	_shoulder(m, true)
	dragged_m = 0.0
	_from = player.global_position
	_wounds_n = _wound_count()
	if player.weapon:
		player.weapon.put_away()
	last = &"took"
	_near = null
	if player.wounds:
		player.wounds.unsay("E: take him up")  # (the bind's "He can't walk; E: take him up.": done, #2000)
		player.wounds.hint("E: put him down", 1.5)
	Events.deed.emit(player, &"carry", m, collar(m))
	took.emit(m)
	return true


## Let him go (`why`: you, hit, down, ...).
func drop(why := &"you") -> void:
	if carrying():
		_drop(why)


func _drop(why: StringName) -> void:
	var m := him
	him = null
	if m != null and is_instance_valid(m):
		_shoulder(m, false)
		if m.dragged_by == player:
			m.dragged_by = null
	last = &"let_go"
	last_why = why
	if m != null and is_instance_valid(m):
		let_go.emit(m, why)


## Each tick with him: why you'd lose him, then his belly held over your shoulder, his blood on you.
func _hold(delta: float) -> void:
	var why := _lose_why()
	if why != &"":
		_drop(why)
		return
	him.wake()  # full ticks while you have him (PeopleTick's bands)
	him.dragged_by = player
	var belly := him.parts.get(&"abdomen") as RigidBody3D
	if belly != null and him.limp:
		_lift_t = minf(_lift_t + delta, player.tuning.carry_lift_s)
		var k := _lift_t / maxf(player.tuning.carry_lift_s, 0.01)
		k = k * k * (3.0 - 2.0 * k)
		var to := shoulder_xform()
		belly.global_transform = Transform3D(_lift_from.basis.slerp(to.basis, k).orthonormalized(), _lift_from.origin.lerp(to.origin, k))
		for rb: Variant in him.parts.values():
			if rb is RigidBody3D:
				(rb as RigidBody3D).sleeping = false
	var step := Vector2(player.global_position.x - _from.x, player.global_position.z - _from.z).length()
	dragged_m += step
	dragged_total_m += step
	_from = player.global_position
	var signs := him.signs_now()
	if signs != null:
		# His collar in your hand, his belly on your shoulder: what's on them comes off on you.
		blood_on_you = maxf(blood_on_you, signs.blood_on_me(collar(him), WoundSigns.ON_COLLAR))
		if belly != null:
			blood_on_you = maxf(blood_on_you, signs.blood_on_me(belly.global_position, WoundSigns.ON_COLLAR))


## Where his belly lies over your right shoulder: his head down your back, his front down on you.
func shoulder_xform() -> Transform3D:
	var fwd := player.get_forward()
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP).normalized()
	var t := player.tuning
	var at := player.global_position + Vector3.UP * t.carry_shoulder_up + right * t.carry_shoulder_side + fwd * t.carry_shoulder_fwd
	# His +Y (toward his head) behind you, his front (-Z) down: +Z up.
	var y := -fwd
	var z := Vector3.UP
	return Transform3D(Basis(y.cross(z), y, z), at)


## On (taken up) or off (laid down) your shoulder: his belly held (kinematic) or let go, his parts
## out of the world and off you while you have him, his blood kept off the ground (HumanBody.carried).
func _shoulder(m: HumanBody, on: bool) -> void:
	if on and not m.limp:
		m.go_limp()  # lying posed (prone): the ragdoll, to hang off your shoulder
	m.carried = on
	var belly := m.parts.get(&"abdomen") as RigidBody3D
	if on:
		_lift_t = 0.0
		_lift_from = belly.global_transform if belly else Transform3D()
	for v: Variant in m.parts.values():
		var rb := v as RigidBody3D
		if rb == null:
			continue
		rb.collision_mask = Layers.RAGDOLL if on else Layers.WORLD | Layers.RAGDOLL
		# (Kept on as he's laid down: a limp man never collides with you, HumanBody._through_the_player.)
		player.add_collision_exception_with(rb)
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.sleeping = false
	if belly != null:
		belly.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		belly.freeze = on
	if not on and m.limp and belly != null and player.is_inside_tree():
		# Laid down in front of you: the whole of him lowered there by the same step, to settle.
		var fwd := player.get_forward()
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
		# In front of you if your hands can put him there, else to a side or behind you; with a wall all
		# round, at your feet (#2000: facing the shack's storeroom partition he was laid on its far side).
		var face := fwd
		var put := _put_way(fwd)
		var near_m := 0.0 if put == Vector3.ZERO else -1.0
		fwd = put if put != Vector3.ZERO else fwd
		# Clear of you, all of him: his body hangs down your back as he comes off the shoulder, and
		# with nothing of you to push him (a limp man goes through you, HumanBody._through_the_player)
		# a pelvis set 0.7 m out left his chest inside you, to fold back through you (#1092).
		# Lowered, not dropped on end: over the shoulder he hangs folded at the hips (head down your
		# back, legs down your front), and set down as he hung he stood on his head and feet and
		# toppled for a second or more (#1116: CI's lay 0.48 m up a second on). A quarter turn about
		# the fold's fore-and-aft line lays the fold flat, on his side; he settles from there.
		# Laid out straight on his back (#1872), across in front of you where there's room for him: laid
		# as he hung, the fold turned flat on its side settled as a knot, his legs back over him, an arm
		# under him (Sean's play, 2026-12-10). Only with no room anywhere is the fold laid as it hung.
		var lay := _lay_way(fwd) if near_m < 0.0 else [Vector3.ZERO, 0.0]
		var along: Vector3 = lay[0]
		if along != Vector3.ZERO:
			var up := Vector3.UP
			var rig := Basis(along.cross(-up).normalized(), along, -up)  # his head along `along`, his front up
			var mid := m.anatomy.segment_center(&"pelvis").y
			var at := player.global_position + fwd * (player.tuning.radius + LAY_CLEAR_M + LAY_HALF_W) + along * float(lay[1])
			m.lay_straight(Transform3D(rig, at - along * mid))
			ValleyFolk.move_body(m, Vector3(at.x, player.global_position.y, at.z))
			return
		var pivot := belly.global_position
		var turn := Basis(face, deg_to_rad(LAY_TURN_DEG))
		for v: Variant in m.parts.values():
			var n := v as Node3D
			if n != null:
				var xf := n.global_transform
				n.global_transform = Transform3D(turn * xf.basis, pivot + turn * (xf.origin - pivot))
		var from := ValleyFolk._body_at(m)
		var back := 0.0
		for v: Variant in m.parts.values():
			back = minf(back, ((v as Node3D).global_position - from).dot(fwd))
		var far := maxf(0.7, player.tuning.radius + LAY_CLEAR_M - back) if near_m < 0.0 else near_m
		var to: Vector3
		# All of him on your side of the walls (#2000: in the storeroom's corner, laid as he hung, his head went
		# through its back wall): there, else nearer, else to a side or behind you; with no room, at your feet.
		var spot := _fold_spot(m, from, fwd, far)
		to = spot if spot != Vector3.INF else player.global_position
		ValleyFolk.move_body(m, Vector3(to.x, player.global_position.y, to.z))


## Which way from you he's laid (ZERO: none): `fwd` first, then your sides, then behind you; the first with
## nothing of the world between you and the far side of him laid there, a hand over the floor.
func _put_way(fwd: Vector3) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var right := fwd.cross(Vector3.UP).normalized()
	var from := player.global_position + Vector3.UP * PUT_UP_M
	for d: Vector3 in [fwd, right, -right, -fwd]:
		var far := from + d * (player.tuning.radius + LAY_CLEAR_M + 2.0 * LAY_HALF_W)
		var q := PhysicsRayQueryParameters3D.create(from, far, Layers.WORLD)
		q.exclude = [player.get_rid()]
		if space.intersect_ray(q).is_empty():
			return d
	return Vector3.ZERO


## Where his hips go laid folded (`from` where they are now, his parts as they'll lie about them): along `fwd` out
## to `far`, then nearer, then the other ways; the first with every part of him in sight of you a hand over the
## floor, else the one with the most (#2000: in the storeroom's corner a foot always touches the leaf, and at your
## feet his legs went through the partition); INF if none has any.
func _fold_spot(m: HumanBody, from: Vector3, fwd: Vector3, far: float) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var eye := player.global_position + Vector3.UP * PUT_UP_M
	var right := fwd.cross(Vector3.UP).normalized()
	var best := Vector3.INF
	var best_n := 0
	for d: Vector3 in [fwd, right, -right, -fwd]:
		var at_m := far
		while at_m >= -0.01:
			var to := player.global_position + d * maxf(at_m, 0.0)
			var n := 0
			for v: Variant in m.parts.values():
				var at := (v as Node3D).global_position - from + to
				at.y = eye.y
				var out := at - eye
				at += out.normalized() * FOLD_CLEAR_M if out.length() > 0.01 else Vector3.ZERO  # (its own width past it)
				var q := PhysicsRayQueryParameters3D.create(eye, at, Layers.WORLD)
				q.exclude = [player.get_rid()]
				if space.intersect_ray(q).is_empty():
					n += 1
			if n == m.parts.size():
				return to
			if n > best_n:
				best = to
				best_n = n
			at_m -= 0.05
	return best


## Laid folded, each part clear of the world this far past its middle (m), so none settles into a wall (the
## storeroom's corner is 1.28 m deep, the fold ~1.1 m long).
const FOLD_CLEAR_M := 0.08


## How high over the floor `_put_way` looks (m): his body's height lying, over a sill or a floor board's edge.
const PUT_UP_M := 0.3


## The way his length goes, laid out in front of you (his head that way), and how far along it his hips are slid
## from straight in front of you (m), as [way, slide]: across your view either way, or slanted, the first with a
## man's length clear of walls both ways from where his hips go, slid along it up to LAY_SLIDE_M to find it (#2006:
## in the storeroom, 1.4 m deep, its floor 2.4 m clear along it, he was never laid straight from where you stood a
## hand off its west wall, and folded he went through it); [ZERO, 0] if none.
func _lay_way(fwd: Vector3) -> Array:
	var space := player.get_world_3d().direct_space_state if player.is_inside_tree() else null
	if space == null:
		return [fwd.cross(Vector3.UP).normalized(), 0.0]
	var mid := player.global_position + fwd * (player.tuning.radius + LAY_CLEAR_M + LAY_HALF_W) + Vector3.UP * 0.3
	var right := fwd.cross(Vector3.UP).normalized()
	var reach := LAY_HALF_L + LAY_SLIDE_M
	# Across your view, then turned a little either way (#2006: stood a few degrees off square in the storeroom,
	# across was slanted into its back wall), then slanted, then ahead.
	var ways: Array[Vector3] = [-right, right]
	for deg: float in [15.0, -15.0, 30.0, -30.0]:
		ways.append_array([(-right).rotated(Vector3.UP, deg_to_rad(deg)), right.rotated(Vector3.UP, deg_to_rad(deg))])
	ways.append_array([(fwd - right).normalized(), (fwd + right).normalized(), fwd])
	for d: Vector3 in ways:
		var room := []  # clear along +d (his head's way), then -d (his feet's) (m)
		for k: float in [1.0, -1.0]:
			var q := PhysicsRayQueryParameters3D.create(mid, mid + d * k * reach, Layers.WORLD)
			var hit := space.intersect_ray(q)
			room.append(reach if hit.is_empty() else mid.distance_to(hit.position))
		# Straight in front of you, his length's room each way (LAY_HALF_L); slid, his head's and his feet's own
		# (#2006: the storeroom's floor is 2.08 m clear from its west wall's brace to a sack). The slide s keeps
		# both ends clear: room[0] - s >= head and room[1] + s >= feet; the least that does.
		var head := LAY_HALF_L
		var feet := LAY_HALF_L
		if minf(float(room[0]), float(room[1])) < LAY_HALF_L:
			head = LAY_HEAD_M
			feet = LAY_FEET_M
		var lo := feet - float(room[1])
		var hi := float(room[0]) - head
		if lo > hi:
			continue
		var slide := clampf(0.0, lo, hi)
		if absf(slide) > LAY_SLIDE_M:
			continue
		if slide != 0.0 and not _lay_side_clear(space, mid + d * slide, d):
			continue
		return [d, slide]
	return [Vector3.ZERO, 0.0]


## Slid along his length, his hips' sides clear (his half-width and a hand each way across it).
func _lay_side_clear(space: PhysicsDirectSpaceState3D, at: Vector3, d: Vector3) -> bool:
	var across := d.cross(Vector3.UP).normalized()
	for k: float in [1.0, -1.0]:
		var q := PhysicsRayQueryParameters3D.create(at, at + across * k * (LAY_HALF_W + 0.05), Layers.WORLD)
		if not space.intersect_ray(q).is_empty():
			return false
	return true


## Laid down, his nearest part this far (m) past your capsule.
const LAY_CLEAR_M := 0.15
## Laid out straight (`_lay_way`): his half-width (his hips this far past that), and the room he needs
## clear each way from his hips along his length (m: his feet ~0.95 from them, his head ~0.85).
const LAY_HALF_W := 0.22
const LAY_HALF_L := 1.05
## How far along his length his hips may be slid from in front of you to lay him straight (m: a step).
const LAY_SLIDE_M := 0.9
## Slid to fit, the room his head and his feet need from his hips along his length (m: ~0.85 and ~0.95, and a hand).
const LAY_HEAD_M := 0.92
const LAY_FEET_M := 1.02
## Laid down: the hang's fold turned this far onto his side (degrees about your forward).
const LAY_TURN_DEG := 90.0


## He comes loose only after he's been past carry_tear_m this long (s): a jolt on a step isn't it.
const TEAR_S := 6.0
var _tear_t := 0.0


func _lose_why() -> StringName:
	if not is_down(him):
		return &"up"
	if player.seat != null and player.seat.seated():
		return &"sat"
	if player.ladder != null:
		return &"ladder"
	var w := player.wounds
	if w != null and w.physiology != null:
		if not w.physiology.is_conscious():
			return &"down"
		if _wound_count() > _wounds_n:
			return &"hit"
	var hands := player.global_position + Vector3.UP * player.tuning.carry_hold_up
	if collar(him).distance_to(hands) > player.tuning.carry_tear_m:
		_tear_t += get_physics_process_delta_time()
		if _tear_t > TEAR_S:
			return &"tore"
	else:
		_tear_t = 0.0
	return &""


func _wound_count() -> int:
	var w := player.wounds
	if w == null or w.physiology == null:
		return 0
	return int(w.physiology.wounds)


func report() -> Dictionary:
	var here := man_here()
	return {"carrying": String(him.person_id) if carrying() else "", "dragged_m": snappedf(dragged_m, 0.1),
			"blood_on_you": snappedf(blood_on_you, 0.01), "last": String(last), "why": String(last_why),
			"by_man": String(here.person_id) if here else ""}
