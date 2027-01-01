class_name PlayerGiveWay
extends Node
## Never stuck behind a man (#1939, Sean 2026-12-14: "you never get stuck by a person standing in front of you
## like in a door way or in the saloon"). Three things, as people do it; numbers in `config/give_way.json`:
##   - **They give way.** A man ahead in your path (a doorway, between tables, at the bar) steps aside after his
##     reaction: to the side he's already on, the other if that has no room, else back along your way (out of a
##     doorway, into the room). A drunk, a busy man and a man in a crowd are slower; a hostile man never does.
##     He's held there (`HumanBody.give_way_hold`: his own walk waits) till you're by, then his day has him back.
##     A man walking on his way isn't stopped for it (his walk's sweep slides round you as yours does round him,
##     and a brain's route never stalls on it); once he stands, he's asked like any other.
##   - **You squeeze past.** Walking into a man you slide round him at a reduced pace, not a dead stop: your walk
##     into him turned along him (the side you're on). Both of you give a little: he looks round, a cloth's brush,
##     a small bump on your view. The world's collision still has you both (never through a wall).
##   - **A gentle push** when he won't or can't move: held forward into him with no headway, a hand on his
##     shoulder (not V's shove, PlayerShove): he stumbles a step aside (HumanBody.take_push, a stagger that his
##     own sweep stops at a wall) and grumbles (TownBarks `give_way.nudge`). Done often it's rude: a small deed.
##     Never a hostile man's: that's a confrontation, not a crowd.
## Only the player's own tick drives it (one PeopleGrid look a tick, a few casts while a man's in the way).

var player: Player
var d: Dictionary = {}
## The men giving way now: man -> {t (s; below 0 still reacting), way (your heading when asked), spot (where he
## steps to, INF till chosen), side}.
var aside: Dictionary = {}
## The man you're pressed against, and how long you've had no headway into him.
var contact: HumanBody
var _side := 0.0
var _stuck_t := 0.0
## Nudges given (times, s) for the rude count, and each man's last (instance id -> s).
var _nudges: Array[float] = []
var _nudged_at := {}
var _brushed_at := {}
var _now := 0.0
## What happened, for the tests and the bridge: counts and the last nudge.
var stats := {"asked": 0, "squeezed": 0, "nudged": 0, "rude": 0, "refused": 0}
## Its own cost: microseconds spent and ticks counted (the packed bar's test holds the mean under a ceiling).
var cost_us := 0
var cost_ticks := 0
## Of it: the people grid's look (its gather, if first in the frame), and the men's own walks aside (people's).
var grid_us := 0
var walk_us := 0
## Each tick's own cost (µs, less the men's walks and the grid's look), kept only while `profile` is on (tests).
var profile := false
var own_ticks := PackedInt32Array()
var _tick_own := 0
signal nudged(man: HumanBody, rude: bool)
## The dials read every tick, taken from `d` once (`_ready`, `retune`).
var _see_m := 2.4
var _lane_m := 0.8
var _contact_m := 0.08
var _past_m := 0.5
var _hold_s := 5.0
var _again_m := 1.3
var _moves_most := 4.0
var _walking_mps := 0.4
var _squeeze_pace := 0.6
var _stuck_mps := 0.3
var _nudge_after_s := 0.6


func _ready() -> void:
	d = _load()
	retune()
	process_physics_priority = -1  # (the men stepping aside move before your own step)


## The men stepping aside move every tick, whatever you're doing (sat, on a ladder: they're let go as ever).
func _physics_process(delta: float) -> void:
	if profile and cost_ticks > 0:
		own_ticks.append(_tick_own)
	_tick_own = 0
	var t0 := Time.get_ticks_usec()
	var w0 := walk_us
	_now += delta
	_drive(delta)
	var dt := Time.get_ticks_usec() - t0
	cost_us += dt
	_tick_own += dt - (walk_us - w0)
	cost_ticks += 1


func _exit_tree() -> void:
	for m: Variant in aside.keys():
		if is_instance_valid(m):
			_let_go(m)
	aside.clear()


static func _load() -> Dictionary:
	var f := FileAccess.open("res://config/give_way.json", FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


## Take the dials read every tick from `d` again (after a test or the bridge changes it).
func retune() -> void:
	_see_m = _n("see_m", 2.4)
	_lane_m = _n("lane_m", 0.8)
	_contact_m = _n("contact_m", 0.08)
	_past_m = _n("past_m", 0.5)
	_hold_s = _n("hold_s", 5.0)
	_again_m = _n("again_m", 1.3)
	_moves_most = _n("moves_most", 4.0)
	_walking_mps = _n("walking_mps", 0.4)
	_squeeze_pace = _n("squeeze_pace", 0.6)
	_stuck_mps = _n("stuck_mps", 0.3)
	_nudge_after_s = _n("nudge_after_s", 0.6)


## Your walk this tick (`wish`, flat, its length your stick: 1 a full walk) as it goes past the men in your way:
## turned along a man you're pressed against, and slowed. Called by Player._physics_step before the pace.
func steer(wish: Vector3, delta: float) -> Vector3:
	var t0 := Time.get_ticks_usec()
	var g0 := grid_us
	var out := _steer(wish, delta)
	var dt := Time.get_ticks_usec() - t0
	cost_us += dt
	_tick_own += dt - (grid_us - g0)
	return out


func _steer(wish: Vector3, delta: float) -> Vector3:
	var flat := Vector3(wish.x, 0.0, wish.z)
	if flat.length() < 0.1 or player == null or not player.is_on_floor() or player.ladder != null:
		_stuck_t = 0.0
		_gap_t = 0.0
		_drop_gap()
		contact = null
		return wish
	var wished := flat.normalized()
	var way := wished
	var me := player.global_position
	# On your way round to a gap, it's the leg you're walking that a man's in the way of (Kett stood at the end of the
	# shack's open leaf, the one way round it: touching him threw the way round away, and you walked back into the
	# pocket behind the leaf, over and over: main's red of 2026-12-25).
	var on_leg := false
	if _gap_to != Vector3.INF and wished.dot(_gap_way_at) >= GAP_SAME_WAY and _gap_t <= GAP_MOST_S:
		var leg := Vector3(_gap_to.x - me.x, 0.0, _gap_to.z - me.z)
		if leg.length() > GAP_THERE_M:
			on_leg = true
			way = leg.normalized()
	var r_me: float = player.tuning.radius if player.tuning else 0.3
	var see := _see_m
	var lane := _lane_m
	var touch := _contact_m
	var near_man: HumanBody = null
	var near_d := INF
	var tg := Time.get_ticks_usec()
	var near_list := PeopleGrid.near(player.get_tree(), me, see)
	grid_us += Time.get_ticks_usec() - tg  # (the frame's gather, when this is its first look: Senses' in the game)
	for i: int in near_list:
		var man := PeopleGrid.people[i] as HumanBody
		if man == null:
			continue
		# Where he is first (cheap), then whether he's on his feet (his body's state).
		var off := man.global_position - me
		off.y = 0.0
		var dist := off.length()
		if dist < 0.02 or dist > see:
			continue
		var along := off.dot(way)
		var lateral := (off - way * along).length()
		if along <= 0.0 or lateral > lane or not upright(man):
			continue
		if not aside.has(man):
			_ask(man, way)
		if dist < r_me + BLOCKER_R + touch and dist < near_d:
			near_man = man
			near_d = dist
	if near_man == null:
		contact = null
		_stuck_t = 0.0
		return _to_gap(wish, wished, flat.length(), delta)
	if not on_leg:
		_drop_gap()
	if near_man != contact:
		contact = near_man
		_stuck_t = 0.0
		_side = 0.0
		_flipped = false
		_brush(near_man)
	var n := near_man.global_position - me
	n.y = 0.0
	n = n.normalized()
	var into := way.dot(n)
	if into < 0.2:
		return _to_gap(wish, wished, flat.length(), delta) if on_leg else wish  # glancing: the slide has it
	if on_leg:
		_gap_t += delta
		_gap_stall = 0.0  # (a man's in it, not the leg blocked)
	if _side == 0.0:
		_side = _pick_side(near_man, way, n)
	var tangent := Vector3(-n.z, 0.0, n.x) * _side
	var turned := (way - n * into) + tangent * into
	stats.squeezed += 1
	# No headway into him (a doorway he fills, a crowd's wall): after a beat, a hand on his shoulder.
	if player.get_horizontal_speed() < _stuck_mps:
		_stuck_t += delta
	else:
		_stuck_t = maxf(_stuck_t - delta, 0.0)
	# Pinned between him and the world going round him on the side he's stepped to himself (Joe's brain steps him:
	# #1987, you followed him into the shack's corner), the other side with room: that side, once. (A man who hasn't
	# moved, in a narrow way, is the gentle push's.)
	if _stuck_t >= _nudge_after_s * 0.5 and not _flipped and _on_the_world() and _moved_my_way(near_man, tangent) \
			and _through(player.global_transform, -tangent.normalized() * 0.5, false):
		_flipped = true
		_side = -_side
	if _stuck_t >= _nudge_after_s:
		_stuck_t = 0.0
		# Nowhere for him to go, and none your way past him on this side: round him by the other, if that's open (Kett
		# stood at one side of the shack's doorway, you held between him and its wall, the rest of the doorway clear).
		if not nudge(near_man, way) and _through(player.global_transform, -tangent.normalized() * 0.5, false):
			_side = -_side
	return turned.normalized() * flat.length() * _squeeze_pace


## Pressed against a wall (or the broken door's leaf or pieces) with a way through a short step off (a doorway
## you're not lined up on: #1987, the #1980 playtest's ~30 s in the shack's door, out only "by lining up on the
## door's middle"): no headway for `gap_after_s`, you step to where the way through starts (back off the wall if
## need be, then along it, within `gap_m`), and your walk carries you on through. None near: the wall stops you as
## ever (looked for again once you've moved `GAP_AGAIN_M` or turned).
func _to_gap(wish: Vector3, way: Vector3, stick: float, delta: float) -> Vector3:
	var me := player.global_position
	# Headway by where you've got to, not your speed: wedged in a corner the slide has you moving and you don't.
	var step := Vector3(me.x - _gap_from.x, 0.0, me.z - _gap_from.z)
	var moved := step.length() / maxf(delta, 0.001)
	# Square to what stops you, sliding off along it isn't headway: only the way you're going counts (#2000: at
	# the kicked front leaf's end you slid along it into the pocket on its hinge side).
	if player.is_on_wall() and player.get_wall_normal().dot(way) < -GAP_SQUARE_ON:
		if step.dot(way) < GAP_ALONG_SHARE * step.length():
			moved = 0.0
	_gap_from = me
	if _gap_to != Vector3.INF:
		var to := _gap_to - me
		to.y = 0.0
		_gap_t += delta
		if way.dot(_gap_way_at) < GAP_SAME_WAY or _gap_t > GAP_MOST_S:
			_drop_gap()
			_gap_again = false
			_gap_t = 0.0
			return wish
		# Going back to look the other side: that look's under way as you walk, and you wait for it there (#2334).
		if _gap_look != null and _gap_look.tall != _tall():
			_gap_look = null  # (crouched or down since: looked for again from there)
		if _gap_look != null:
			_look_on(_gap_look, _look_budget())
			if not _gap_look.done and to.length() < GAP_THERE_M:
				_gap_stall = 0.0
				return wish
		# Stopped on a leg (#1752: a bunk's thin leg the look's sweep slipped past, in one order of the physics'
		# bodies and not another): back to where you looked from, and look again with that side left out, so
		# both sides are always tried, whatever the order.
		_gap_stall = _gap_stall + delta if step.dot(to.normalized()) < _stuck_mps * delta else 0.0
		if _gap_stall > GAP_STALL_S:
			_gap_stall = 0.0
			_gap_legs.clear()
			if _gap_again:
				_drop_gap()
				_gap_again = false
				_gap_t = 0.0
				return wish
			_gap_again = true
			_gap_to = _gap_origin
			_gap_look = _new_look(Transform3D(player.global_basis, _gap_origin), way, _gap_sgn)
			to = _gap_to - me
			to.y = 0.0
		if to.length() < GAP_THERE_M:
			# There: on to the next leg (back off the wall, then along it), or your walk takes you through.
			if _gap_legs.is_empty() and _gap_again:
				if _gap_look == null:
					_gap_look = _new_look(Transform3D(player.global_basis, _gap_origin), way, _gap_sgn)
					_look_on(_gap_look, _look_budget())
				if not _gap_look.done:
					_gap_stall = 0.0
					return wish
				_gap_again = false
				_gap_legs = _gap_look.legs
				_gap_sgn = _gap_look.sgn if not _gap_legs.is_empty() else _gap_sgn
				_gap_look = null
			if _gap_legs.is_empty():
				_drop_gap()
				_gap_t = 0.0
				return wish
			_gap_to = _gap_legs.pop_front()
			_gap_stall = 0.0
			to = _gap_to - me
			to.y = 0.0
		return to.normalized() * stick
	var free := not player.is_on_wall() or player.get_wall_normal().dot(way) > _n("gap_square", 0.2) or moved >= _stuck_mps
	# A look for the way through under way (#2334): on with it, unless you've gone from there, turned, or crouched or got
	# down (flat, you go in under the walk that stopped you: a look begun crouched took you back from it).
	if _gap_look != null:
		if Vector2(me.x - _gap_look.from.origin.x, me.z - _gap_look.from.origin.z).length() < GAP_AGAIN_M \
				and way.dot(_gap_look.way) >= GAP_SAME_WAY and _gap_look.tall == _tall():
			_gap_look.t += delta
			_look_on(_gap_look, _look_budget())
			if _gap_look.done and free and not _gap_look.legs.is_empty():
				_gap_look = null  # (nothing holds you now: no way round wanted)
				return wish
			_look_done()
			return wish
		_gap_look = null
	if free:
		_gap_t = 0.0
		return wish
	_gap_t += delta
	if _gap_t < _n("gap_after_s", 0.15):
		return wish
	_gap_t = 0.0
	# None found here and still held: looked for again after `gap_again_s`, further to each side (#2212: behind the
	# kicked leaf, a hand deeper in its pocket than `gap_m` reaches round, one look gave up and held you there).
	var held := Vector2(me.x - _gap_none_at.x, me.z - _gap_none_at.z).length() < GAP_AGAIN_M and way.dot(_gap_way_at) > 0.9
	if held:
		_gap_held_s += _n("gap_after_s", 0.15)
		if _gap_held_s < _n("gap_again_s", 0.6):
			return wish
	_gap_held_s = 0.0
	_gap_way_at = way
	_gap_origin = me
	_gap_again = false
	_gap_most = _n("gap_wide_m", 1.35) if held else _n("gap_m", 0.75)
	_gap_look = _new_look(player.global_transform, way)
	_look_on(_gap_look, _look_budget())
	_look_done()
	return wish


## The look from where you're held, if it's finished: the way round taken, or none there (and how long that took
## counts to `gap_again_s`, so the next one comes when it did when a look was all one tick's).
func _look_done() -> void:
	if not _gap_look.done:
		return
	if not _gap_look.legs.is_empty():
		_gap_stall = 0.0
		_gap_sgn = _gap_look.sgn
		_gap_to = _gap_look.legs.pop_front()
		_gap_legs = _gap_look.legs
		_gap_none_at = Vector3.INF
	else:
		_gap_none_at = _gap_look.from.origin
		_gap_held_s = _gap_look.t
	_gap_look = null


## The way round (and a look for one) let go.
func _drop_gap() -> void:
	_gap_to = Vector3.INF
	_gap_legs.clear()
	_gap_look = null


## The way to where the way through the wall before you starts ([]: none within `gap_m` along it): a hand or two
## back off it (pressed to it, in a bay between its studs, by a bracket or behind a leaf, a step along it touches
## them), a step along it clear, and from there clear on past where you stood (GAP_ON_M): the points to walk to, back then along
## (straight at the second from the wall, behind a leaf you'd walk into the leaf). The nearest first. Boxed in
## behind an open leaf on its hinge side (#2000: the storeroom's corner where Kett hides, the leaf to your side,
## the partition before you), the way round is back past the leaf's end: as far back as `GAP_BACK_MOST_M`.
func _gap_spot(way: Vector3, skip := 0.0) -> Array[Vector3]:
	var k := _new_look(player.global_transform, way, skip)
	_look_on(k, null)
	if not k.legs.is_empty():
		_gap_sgn = k.sgn
	return k.legs


## One look for the way through, as far as it's got. Held at a wall with no way round it's up to ~460 sweeps: all in one
## tick they were a 20-50 ms frame every `gap_again_s` you pushed on (#2334: saloon B's fight, the player in cover by the
## west wall), so a look goes on over as many ticks as it needs, `gap_look_ms` of each (`_look_budget`), the same
## sweeps in the same order.
class GapLook:
	extends RefCounted
	var from: Transform3D  # (where you stood)
	var way: Vector3
	var most: float  # (m to each side)
	var xf: Transform3D  # (backed off to here)
	var backs := 0  # (steps back taken)
	var at := INF  # (m to the side, next)
	var right := true  # (the side asked next)
	var open := {1.0: false, -1.0: false}  # (a side stops at its first step that isn't clear)
	var skip := 0.0  # (a side left out)
	var legs: Array[Vector3] = []  # (found: the points to walk to)
	var sgn := 0.0  # (found: its side)
	var done := false
	var t := 0.0  # (s since it began)
	var tall := 0.0  # (your height then: crouched or flat, it's another look)


var _gap_look: GapLook
## Sweeps made (`_through`), for the budget's count and the tests.
var sweeps := 0


func _new_look(from: Transform3D, way: Vector3, skip := 0.0) -> GapLook:
	var k := GapLook.new()
	k.from = from
	k.xf = from
	k.way = way
	k.skip = skip
	k.tall = _tall()
	k.most = _gap_most if _gap_most > 0.0 else _n("gap_m", 0.75)
	return k


func _tall() -> float:
	var cap := player.collision.shape as CapsuleShape3D if player.collision else null
	return cap.height if cap != null else 0.0


func _look_budget() -> WorkBudget:
	return WorkBudget.new(_n("gap_look_ms", 1.5), int(_n("gap_look_sweeps", 12.0)))


## On with a look till it's done or this tick's budget is (null: to its end).
func _look_on(k: GapLook, budget: WorkBudget) -> void:
	while not k.done:
		var s0 := sweeps
		if k.at > k.most + 0.01 or not (k.open[1.0] or k.open[-1.0]):
			_look_back(k)
		else:
			_look_aside(k)
		if budget != null:
			budget.spend(sweeps - s0)
			if budget.over():
				return


## Backed off a step, slid along what's there as your walk would be (#2212: a slanted leg behind you stopped the look
## before it began, and held you there).
func _look_back(k: GapLook) -> void:
	if k.backs >= roundi(GAP_BACK_MOST_M / GAP_BACK_STEP_M):
		k.done = true
		return
	k.backs += 1
	var step := -k.way * GAP_BACK_STEP_M
	if not _through(k.xf, step):
		var n := Vector3(_hit_n.x, 0.0, _hit_n.z).normalized()
		step = step.slide(n) + n * GAP_OFF_M
		if step.dot(-k.way) < GAP_BACK_STEP_M * 0.25 or not _through(k.xf, step):
			k.done = true
			return
	k.xf = k.xf.translated(step)
	k.open = {1.0: k.skip != 1.0, -1.0: k.skip != -1.0}
	k.at = GAP_STEP_M
	k.right = true


## A step to one side from there, and if it's clear, on past where you stood.
func _look_aside(k: GapLook) -> void:
	var s := 1.0 if k.right else -1.0
	var off := Vector3(-k.way.z, 0.0, k.way.x) * s * k.at
	if k.open[s]:
		if not _through(k.xf, off):
			k.open[s] = false
		elif _through(k.xf.translated(off), k.way * ((k.from.origin - k.xf.origin).dot(k.way) + GAP_ON_M)):
			k.sgn = s
			k.legs = [k.xf.origin, k.xf.origin + off] as Array[Vector3]
			k.done = true
			return
	if not k.right:
		k.at += GAP_STEP_M
	k.right = not k.right


## A step `aside` from `xf` clear, and from there a metre on along `way`.
func _goes_on(xf: Transform3D, aside: Vector3, way: Vector3) -> bool:
	return _through(xf, aside) and _through(xf.translated(aside), way * SQUEEZE_ON_M)


const SQUEEZE_ON_M := 1.0


## `on` from `xf` is clear of what's fixed (walls, studs, a bracket): loose pieces lying about (the broken door's, its
## rubble: your walk steps over or shoves them) and, `past_men`, men (asked to give way once they're in your way)
## don't count.
func _through(xf: Transform3D, on: Vector3, past_men := true) -> bool:
	var q := PhysicsTestMotionParameters3D.new()
	q.from = xf
	q.motion = on
	q.margin = player.safe_margin
	# What's loose and touching you to begin with is left out first: a sweep that starts in anything meets nothing after
	# (Jolt's), so with a bit of the broken door underfoot it read clear through the shack's leaf and its wall, and the
	# look walked you into them over and over (main's red of 2026-12-25).
	var ex: Array[RID] = _touching(xf, past_men)
	for i in 4:
		q.exclude_bodies = ex
		sweeps += 1
		var r := PhysicsTestMotionResult3D.new()
		if not PhysicsServer3D.body_test_motion(player.get_rid(), q, r):
			return true
		var c := r.get_collider()
		var co := c as CollisionObject3D
		# A loose piece (a RigidBody3D, frozen asleep or not) or a man (his blocker: he's asked to give way once
		# he's in your way) isn't a wall; walls, studs and a hung leaf are StaticBody3D of the world.
		if co == null or not (c is RigidBody3D or past_men and co.get_parent() is HumanBody):
			_hit_n = r.get_collision_normal()
			return false
		ex.append(co.get_rid())
	return false


## What isn't fixed that you'd touch stood at `xf`: loose pieces, and men too with `men`.
func _touching(xf: Transform3D, men: bool) -> Array[RID]:
	var out: Array[RID] = []
	var cs := player.collision
	if cs == null or cs.shape == null:
		return out
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cs.shape
	q.transform = xf * cs.transform
	q.margin = TOUCH_M
	q.collision_mask = player.collision_mask
	q.exclude = [player.get_rid()]
	for hit in World.space(player).intersect_shape(q, 16):
		var co := hit.collider as CollisionObject3D
		if co != null and (co is RigidBody3D or men and co.get_parent() is HumanBody):
			out.append(co.get_rid())
	return out


const TOUCH_M := 0.02
var _hit_n := Vector3.ZERO  # (what `_through` last stopped on: its face)
var _gap_t := 0.0
var _gap_from := Vector3.ZERO
var _gap_to := Vector3.INF
var _gap_way_at := Vector3.ZERO
const GAP_AGAIN_M := 0.1
## Still going the way the look (or the way round) was for: this much of it along yours (the cosine).
const GAP_SAME_WAY := 0.7
var _gap_none_at := Vector3.INF
var _gap_held_s := 0.0  # (held at `_gap_none_at` since the last look there)
var _gap_most := 0.0  # (how far to a side this way was looked for; 0: `gap_m`)
var _gap_legs: Array[Vector3] = []
var _gap_origin := Vector3.INF  # (where you looked from)
var _gap_sgn := 0.0  # (the side the way found is on)
var _gap_again := false  # (stopped on a leg: back to where you looked from, to look the other side)
var _gap_stall := 0.0
## No headway along a leg this long (s): it's blocked.
const GAP_STALL_S := 0.3
## Backed off the wall in these steps (m), as far as GAP_BACK_MOST_M (an open leaf's length and a man's width).
const GAP_BACK_STEP_M := 0.1
const GAP_BACK_MOST_M := 1.3
const GAP_STEP_M := 0.15
const GAP_OFF_M := 0.004  # (slid, held this far off the face it's sliding on)
## Square on (your way within ~37 degrees of the wall's face square): a slide less than GAP_ALONG_SHARE of it along
## your way counts as no headway (`_to_gap`).
const GAP_SQUARE_ON := 0.8
const GAP_ALONG_SHARE := 0.6
## From the way's start, clear this far (m) past where you stood: through, not into the pocket behind a leaf
## (#2000: 0.45 m on found the kicked front leaf's hinge side "a way through", and walked you into it; #1761: so did
## 0.95 m, stood off the leaf's end by a hand on a piece of the broken door: that pocket's 0.9 m deep).
const GAP_ON_M := 1.05
const GAP_THERE_M := 0.08
const GAP_MOST_S := 5.0


## Your walk's against something of the world now (not a man's blocker).
func _on_the_world() -> bool:
	for k in player.get_slide_collision_count():
		var c := player.get_slide_collision(k).get_collider() as Node
		if c != null and not c.get_parent() is HumanBody and absf(player.get_slide_collision(k).get_normal().y) < 0.5:
			return true
	return false


var _flipped := false


## He's moved `MOVED_M` or more along `side` since he was asked (the way you're going round him).
func _moved_my_way(man: HumanBody, side: Vector3) -> bool:
	var from: Vector3 = (aside.get(man, {}) as Dictionary).get("from", Vector3.INF)
	if from == Vector3.INF:
		return false
	return (man.global_position - from).dot(side.normalized()) > MOVED_M


const MOVED_M := 0.3


## The man's blocker's radius (HumanBody._new_blocker).
const BLOCKER_R := 0.28


## On his feet and himself: a man who can step aside or be squeezed past (not down, sat, staggering or held
## out of it by his act: meta `no_give_way`).
static func upright(man: HumanBody) -> bool:
	if not is_instance_valid(man) or man.limp or man.rising or man.prone or man.stumbling > 0.0:
		return false
	if String(man.pose).begins_with("sit") or man.get_meta(&"no_give_way", false):
		return false
	# (A man out or off his legs is already limp or prone: his body's flags, not physiology's sums each tick.)
	return man.physiology != null and man.physiology.alive


## Hostile to you: he stands his ground (meta `hostile`, or his brain's stance at a warning or past it).
func hostile(man: HumanBody) -> bool:
	if man.has_meta(&"hostile"):
		return bool(man.get_meta(&"hostile"))
	var ob := man.get_node_or_null(^"Brain") as OutlawBrain
	if ob != null and ob.relations != null and ob.relations.stance(player) >= Relations.Stance.WARNING:
		return true
	return false


## Drunk (meta `drunk`, else the town's law's reading of his day: TownLaw.drunk).
func drunk(man: HumanBody) -> bool:
	if man.has_meta(&"drunk"):
		return bool(man.get_meta(&"drunk"))
	var folk := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if player.is_inside_tree() else null
	return folk != null and folk.law != null and folk.law.drunk(man)


## Busy: a bit in hand, a chore that has him, held by a scene, or one of the gang's (his own business).
static func busy(man: HumanBody) -> bool:
	if man.has_meta(&"busy"):
		return bool(man.get_meta(&"busy"))
	var cb := man.get_node_or_null(^"Brain") as CivilianBrain
	if cb != null:
		return cb.held or not cb.bit.is_empty() or (cb.chore != null and cb.chore.has_method(&"busy") and cb.chore.busy())
	return man.get_node_or_null(^"Brain") is OutlawBrain


## How long till he moves (s): his reaction, slower drunk, busy or hemmed in.
func react_s(man: HumanBody) -> float:
	var s := _n("react_s", 0.2)
	if drunk(man):
		s += _n("drunk_s", 0.9)
	if busy(man):
		s += _n("busy_s", 0.5)
	var crowd := 0
	for i: int in PeopleGrid.near(player.get_tree(), man.global_position, _n("crowd_m", 1.2)):
		var o := PeopleGrid.people[i]
		if o != man and o is HumanBody:
			crowd += 1
	return s + _n("crowd_s", 0.15) * mini(crowd, int(_n("crowd_most", 6.0)))


## The men stood along `way` from you asked aside, but `but`: you're being put out through them (MannersAct `put_out`,
## #2230: fifteen shoves moved you two metres and a half, the full room's men a wall behind you).
func make_way(way: Vector3, but: HumanBody = null) -> void:
	way.y = 0.0
	if way.length() < 0.1 or player == null:
		return
	way = way.normalized()
	for i: int in PeopleGrid.near(player.get_tree(), player.global_position, _see_m):
		var man := PeopleGrid.people[i] as HumanBody
		if man == null or man == but or aside.has(man) or not upright(man):
			continue
		var off := man.global_position - player.global_position
		off.y = 0.0
		var along := off.dot(way)
		if along > 0.0 and (off - way * along).length() <= _lane_m:
			_ask(man, way)


func _ask(man: HumanBody, way: Vector3) -> void:
	# (A scene's man it walks to his places itself, #1752: he stands, gone round, as a hostile man is.)
	if hostile(man) or SceneHold.keeps_place(man):
		stats.refused += 1
		aside[man] = {"t": -INF, "way": way, "spot": Vector3.INF, "refused": true, "pace": 0.0}
		return
	stats.asked += 1
	var pace := _n("step_mps", 1.3) * (_n("drunk_pace", 0.6) if drunk(man) else 1.0)
	aside[man] = {"t": -react_s(man), "way": way, "spot": Vector3.INF, "refused": false, "pace": pace, "from": man.global_position}


## The men stepping aside, this tick: each walks to his spot once his reaction's done (his own walk held), and is
## let go once you're by him or it's been `hold_s`.
func _drive(delta: float) -> void:
	if aside.is_empty():
		return
	var me := player.global_position if player != null else Vector3.ZERO
	for man: Variant in aside.keys():
		var e: Dictionary = aside[man]
		if not is_instance_valid(man):
			aside.erase(man)
			continue
		var m := man as HumanBody
		var rel := m.global_position - me
		rel.y = 0.0
		var way: Vector3 = e.way
		var past := rel.dot(way) < -_past_m
		var gone := rel.length() > _see_m + 1.5
		e.t += delta
		if past or gone or e.t > _hold_s or not upright(m) and m.stumbling <= 0.0:
			_let_go(m)
			continue
		if e.refused or e.t < 0.0 or m.stumbling > 0.0:
			continue
		if not m.give_way_hold and m.move_speed > _walking_mps:
			e.t = 0.0  # on his way somewhere (his sweep slides round you, you round him): not stopped for it
			continue
		if not m.give_way_hold:
			m.give_way_hold = true
			_spot(m, e, me)
			_look(m, 1.6)
		var spot: Vector3 = e.spot
		if spot == Vector3.INF:
			# (No room found for him from there: you've moved since, so looked for again.)
			if e.get("none", false) and e.t >= float(e.get("look_at", 0.0)) and rel.length() < _again_m:
				_spot(m, e, me)
			continue
		m.give_way_go = true
		var tw := Time.get_ticks_usec()
		var there := m.walk_to(spot, float(e.pace), delta, false)
		walk_us += Time.get_ticks_usec() - tw
		if there:
			e.spot = Vector3.INF  # there: he stands
			# Still in your way (backed out of a doorway only to its end, a crowd behind him): again from here,
			# a side free now, or further back.
			if rel.length() < _again_m and int(e.get("moves", 0)) < int(_moves_most):
				e.moves = int(e.get("moves", 0)) + 1
				_spot(m, e, me)
		m.give_way_go = false
		if e.spot == Vector3.INF:
			_turn_side_on(m, way)


func _let_go(m: HumanBody) -> void:
	if is_instance_valid(m):
		m.give_way_hold = false
		m.give_way_go = false
	aside.erase(m)


## Where he steps to (#1939; #1752: a man in a doorway must always give way, whatever order the physics found
## its bodies in): both sides `aside_m` measured, the one with room (both: the roomier, his own side on a near
## tie), else both diagonals back the same way, else `back_m` straight back along your way (out of a doorway past
## its frame, or into the room), else whichever of those has the most room past `least_m`. Never toward you: you
## aren't in his room's way (a shoulder touching yours closed both sides before), only the line toward you is
## left out. No room at all: he turns side-on.
func _spot(m: HumanBody, e: Dictionary, me: Vector3) -> void:
	e["none"] = false
	var way: Vector3 = e.way
	var rel := m.global_position - me
	rel.y = 0.0
	var side := Vector3(-way.z, 0.0, way.x)
	if side.dot(rel) < 0.0:
		side = -side
	var a := _n("aside_m", 0.65)
	var back := _n("back_m", 1.1)
	var best := Vector3.ZERO
	var best_got := _n("least_m", 0.3)
	for pair: Array in [[[side, a], [-side, a]], [[(side + way).normalized(), a * 1.2], [(way - side).normalized(), a * 1.2]], [[way, back]]]:
		var pick := Vector3.ZERO
		var pick_got := 0.0
		for c: Array in pair:
			var dir: Vector3 = c[0]
			var want: float = c[1]
			var got := room(m, dir, want)
			if got > best_got + 0.01:
				best = dir
				best_got = got
			# (both measured: the roomier with enough; his own side, first, on a near tie)
			if got >= want * 0.85 and got > pick_got + 0.05:
				pick = dir
				pick_got = got
		if pick != Vector3.ZERO:
			e.spot = m.global_position + pick * pick_got
			return
	e.spot = m.global_position + best * best_got if best != Vector3.ZERO else Vector3.INF
	e["none"] = best == Vector3.ZERO
	e["look_at"] = float(e.t) + LOOK_AGAIN_S


const LOOK_AGAIN_S := 0.5


## How far he could step along `dir` (up to `want` m) before his walk's sweep meets something (a wall, a man,
## you), from where he stands.
func room(m: HumanBody, dir: Vector3, want: float) -> float:
	var space := World.space(m)
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = HumanBody.WALK_RADIUS
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, m.global_position + Vector3.UP * 0.75)
	q.motion = dir * want
	q.collision_mask = Layers.STAND | Layers.PEOPLE
	var ex: Array[RID] = []
	var blk := m.get_node_or_null(^"Blocker") as CollisionObject3D
	if blk != null:
		ex.append(blk.get_rid())
	# You aren't in his way out of yours (#1752): stood shoulder to shoulder, his sweep started touching you
	# and both sides read no room. Only a step toward you is refused.
	if player != null and is_instance_valid(player):
		var to_me := player.global_position - m.global_position
		to_me.y = 0.0
		if to_me.length() > 0.01 and dir.dot(to_me.normalized()) > 0.85:
			return 0.0
		ex.append(player.get_rid())
	q.exclude = ex
	var frac := space.cast_motion(q)
	return want * frac[0]


func _turn_side_on(m: HumanBody, way: Vector3) -> void:
	# His shoulder to your line, as a man flattens to let you by.
	var f := -m.global_basis.z
	f.y = 0.0
	var s := Vector3(-way.z, 0.0, way.x)
	if f.dot(s) < 0.0:
		s = -s
	var want := atan2(-s.x, -s.z)
	var now := m.global_rotation.y
	if absf(angle_difference(now, want)) > deg_to_rad(3.0):  # (turned, he's left be: a turn moves his whole rig)
		m.global_rotation.y = lerp_angle(now, want, 0.2)


## Round him by the side you're on; dead on, the side with more room for you.
func _pick_side(man: HumanBody, way: Vector3, n: Vector3) -> float:
	var t := Vector3(-n.z, 0.0, n.x)
	# He's stepping aside to one side (to his spot, or his own way: Joe's brain steps him), round him by the other
	# (#1987: in the shack's doorway you both went left, and you were pinned between him and the wall).
	var e: Dictionary = aside.get(man, {})
	var spot: Vector3 = e.get("spot", Vector3.INF)
	var from: Vector3 = e.get("from", Vector3.INF)
	var going := spot - man.global_position if spot != Vector3.INF else (man.global_position - from if from != Vector3.INF else Vector3.ZERO)
	going.y = 0.0
	if going.length() > 0.1:
		var his := going.dot(t)
		if absf(his) > 0.1:
			var s0 := -1.0 if his > 0.0 else 1.0
			if _goes_on(player.global_transform, t * s0 * 0.5, way) or not _goes_on(player.global_transform, -t * s0 * 0.5, way):
				return s0
	var lat := (man.global_position - player.global_position)
	lat.y = 0.0
	var cross := way.cross(lat).y
	var xf := player.global_transform
	if absf(cross) > 0.06:
		# Round him on the side away from him, unless that's a wall and the other isn't (#1987: in the shack's
		# doorway the squeeze turned you into its jamb).
		# Round him where the way goes on: a step aside clear and a metre on from there (#1987: round Joe on the
		# hinge side of the kicked door's leaf put you behind it).
		var s := -1.0 if cross > 0.0 else 1.0
		if not _goes_on(xf, t * s * 0.5, way) and _goes_on(xf, -t * s * 0.5, way):
			s = -s
		return s
	var l := 0.0 if player.test_move(xf, t * 0.5) else 1.0
	var r := 0.0 if player.test_move(xf, -t * 0.5) else 1.0
	return 1.0 if l >= r else -1.0


## Brushed past: he looks round at you; a cloth's brush; a small bump on your view. Once a man in `brush_gap_s`.
func _brush(man: HumanBody) -> void:
	var id := man.get_instance_id()
	if _now - float(_brushed_at.get(id, -INF)) < _n("brush_gap_s", 2.0):
		return
	_brushed_at[id] = _now
	_look(man, 1.4)
	if player.motion != null:
		player.motion.thump(0.12)
	GameAudio.play(player, StringName("cloth_%d" % (randi() % 4)), man.global_position + Vector3.UP * 1.1,
			{"volume_db": _n("brush_db", -16.0)})


## A hand on his shoulder: he stumbles a step the way that has room and grumbles; the `rude_after`-th in
## `rude_window_s` is a small deed. Not a hostile man's (his ground's his), not one nudged `nudge_gap_s` ago.
func nudge(man: HumanBody, way: Vector3) -> bool:
	if hostile(man) or not upright(man):
		return false
	var id := man.get_instance_id()
	if _now - float(_nudged_at.get(id, -INF)) < _n("nudge_gap_s", 1.5):
		return false
	var e: Dictionary = aside.get(man, {})
	var rel := man.global_position - player.global_position
	rel.y = 0.0
	var side := Vector3(-way.z, 0.0, way.x)
	if side.dot(rel) < 0.0:
		side = -side
	var best := Vector3.ZERO
	var best_room := 0.12
	for dir: Vector3 in [side, (side + way).normalized(), -side, (way - side).normalized(), way]:
		var got := room(man, dir, 0.5)
		if got > best_room + 0.05:
			best = dir
			best_room = got
	if best == Vector3.ZERO:
		return false  # nowhere for him to go
	_nudged_at[id] = _now
	var v := minf(_n("nudge_mps", 0.5), man.catch_speed() * 0.7)
	var chest := man.parts.get(&"chest") as Node3D
	var at := chest.global_position if chest else man.global_position + Vector3.UP * 1.3
	man.take_push(at, best, man._body_mass() * v, 0.0, player)
	if not e.is_empty() and not bool(e.refused):
		e.t = maxf(float(e.t), 0.0)  # after it, he goes on stepping aside
		e.spot = Vector3.INF
		man.give_way_hold = false  # chosen again from where he stumbled to
	_nudges.append(_now)
	while not _nudges.is_empty() and _now - _nudges[0] > _n("rude_window_s", 90.0):
		_nudges.remove_at(0)
	var rude := _nudges.size() >= int(_n("rude_after", 3.0))
	stats.nudged += 1
	if rude:
		stats.rude += 1
		Events.deed.emit(player, &"rude", man, at)
		var folk := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
		if folk != null and folk.regard != null and man.person_id != &"":
			folk.regard.minded(man.person_id, "manners_jostle")
	GameAudio.play(player, StringName("cloth_%d" % (randi() % 4)), at, {"volume_db": _n("brush_db", -16.0) + 4.0})
	_look(man, 2.5)
	var cb := man.get_node_or_null(^"Brain") as CivilianBrain
	if cb != null and cb.bark.is_valid():
		cb.bark.call(cb, "give_way.rude" if rude else "give_way.nudge", {"to": player})
	nudged.emit(man, rude)
	return true


## He looks round at you (a townsman's brain shows it; another's, nothing).
func _look(man: HumanBody, seconds: float) -> void:
	var cb := man.get_node_or_null(^"Brain") as CivilianBrain
	if cb != null and not cb.held and cb.bit.is_empty() and cb.showing.is_empty():
		cb.show_look(player.global_position + Vector3.UP * 1.5, player, seconds)


func describe() -> String:
	return "aside %d, contact %s, %s" % [aside.size(), contact.person_id if contact else "-", str(stats)]
