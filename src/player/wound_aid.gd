class_name WoundAid
extends RefCounted
## Your hands on a downed man's wound (#1980, the #1975 playtest: E held at Kett's thigh for 28 s and
## nothing on the screen, 21 -> 17.8 ml/s, "I could not tell whether my hands did anything"). An act
## that lets you tend a man makes one for him and calls `step` each tick; what it returns is what the
## screen should say:
## - &"pressing": the first tick of a hold past a tap (a tap is PlayerCarry's: take him up) at his worst
##   outside bleed, reached (PlayerCarry.point_clear: not through a wall): pressure on it from here on;
## - &"bound": pressed `aid_s` in all (holds add up): the act binds him (Physiology.bind_up) and says so;
## - &"inside": a hold by him with nothing outside to press, while he bleeds inside: your hands can't
##   stop it (once a hold);
## - &"no_help": pressed SLOWS_CHECK_S this hold and his outside bleed not down to SLOWS_SHARE of what it was
##   (#2083, the #2065 playtest: 0.72 -> 0.71 ml/s under "Pressing on his wound..." and nothing more said), once.
## Letting go takes your hands off: what isn't bound bleeds on (#1966).

var man: HumanBody
## Seconds of this hold (E down by him).
var held_s := 0.0
## Seconds pressed toward a bind, every hold together.
var pressed_s := 0.0
## What this hold's said already.
var told := &""
var _last_frame := -10
var _rate_at_press := 0.0
var _press_s := 0.0


func _init(m: HumanBody) -> void:
	man = m


## His worst outside bleed not bound up ({} if none).
static func worst_open(ph: Physiology) -> Dictionary:
	var worst: Dictionary = {}
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") != &"internal" and not b.get(&"bandaged", false) \
				and (worst.is_empty() or ph.bleed_rate(b) > ph.bleed_rate(worst)):
			worst = b
	return worst


## The part his worst open outside bleed's on (&"" if none).
func wound() -> StringName:
	var w := worst_open(man.physiology)
	return StringName(w.segment) if not w.is_empty() else &""


## Bleeding inside, and nothing open outside where a hand can press.
func only_inside() -> bool:
	return wound() == &"" and inside_rate() > INSIDE_MLS


## What he loses inside (ml/s): the bleeds no hand reaches.
func inside_rate() -> float:
	var ph := man.physiology
	var r := 0.0
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") == &"internal":
			r += ph.bleed_rate(b)
	return r


## Something for your hands: an open outside bleed, or bleeding inside (to be told so).
func needs_hands() -> bool:
	return man != null and is_instance_valid(man) and man.physiology.alive and (wound() != &"" or only_inside())


## Under this rate (ml/s) he isn't bleeding to speak of.
const INSIDE_MLS := 0.05
## Under this rate (ml/s) outside, his bleeding's stopped (#2083, the #2065 playtest: "The bleeding's stopped." at
## 0.56 ml/s, the blood still falling; Joe's 14 ml/s bind clotted to 0.03 in 45 s).
const STOPPED_MLS := 0.15
## Pressing this long (s) a hold and the bleed not down to this share of what it was: your hands aren't stopping it.
const SLOWS_CHECK_S := 3.0
const SLOWS_SHARE := 0.75


## What he loses outside (ml/s): the bleeds a hand can reach.
static func outside_rate(ph: Physiology) -> float:
	var r := 0.0
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") != &"internal":
			r += ph.bleed_rate(b)
	return r


## The words as he's bound (#2083): stopped, still bleeding outside, or bleeding inside: `prompts`' kett_bound,
## kett_bound_still, kett_bound_not_enough.
func bound_key() -> String:
	if outside_rate(man.physiology) > STOPPED_MLS:
		return "kett_bound_still"
	if inside_rate() > INSIDE_MLS:
		return "kett_bound_not_enough"
	return "kett_bound"


## Where your hands go: his worst open wound, else (bleeding inside) his belly, else nowhere (ZERO).
func at() -> Vector3:
	var seg := wound()
	if seg == &"" and only_inside():
		seg = &"abdomen"
	if seg == &"":
		return Vector3.ZERO
	var n := man.parts.get(seg) as Node3D
	return n.global_position if n != null else man.global_position


## You're by it, `reach_m` flat and nothing solid between.
func by_him(p: Player, reach_m: float) -> bool:
	if man == null or not is_instance_valid(man) or not man.physiology.alive:
		return false
	var a := at()
	if a == Vector3.ZERO:
		return false
	var d := Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length()
	return d <= reach_m and absf(p.global_position.y - a.y) < 2.0 and PlayerCarry.reach_clear(p, man)


## One tick of E: see the class's note.
func step(p: Player, delta: float, reach_m: float, aid_s: float) -> StringName:
	# Not stepped last tick (nothing for your hands then): whatever this is, it's a new hold.
	var frame := Engine.get_physics_frames()
	if frame - _last_frame > 1:
		held_s = 0.0
		told = &""
	_last_frame = frame
	var tap_s := p.tuning.carry_tap_s if p.tuning else 0.35
	var holding := p.input_enabled and Input.is_action_pressed(&"interact") and by_him(p, reach_m) \
			and (p.carry == null or not p.carry.carrying())
	if not holding:
		if held_s > tap_s:
			hands_off()
		held_s = 0.0
		told = &""
		return &""
	held_s += delta
	if held_s <= tap_s:
		return &""
	var seg := wound()
	if seg == &"":
		if told == &"" and only_inside():
			told = &"inside"
			return &"inside"
		return &""
	if told == &"":
		_rate_at_press = outside_rate(man.physiology)
		_press_s = 0.0
	man.physiology.apply_pressure(seg)
	pressed_s += delta
	_press_s += delta
	if told == &"pressing" and _press_s >= SLOWS_CHECK_S and _rate_at_press > STOPPED_MLS \
			and outside_rate(man.physiology) > _rate_at_press * SLOWS_SHARE:
		told = &"no_help"
		return &"no_help"
	if pressed_s >= aid_s:
		pressed_s = 0.0
		held_s = -INF  # (one bind a hold: let go and hold again for another)
		told = &"bound"
		return &"bound"
	if told == &"":
		told = &"pressing"
		return &"pressing"
	return &""


## Your hands off him: what isn't bound bleeds on.
func hands_off() -> void:
	if man == null or not is_instance_valid(man):
		return
	for b: Dictionary in man.physiology.bleeds:
		if not b.get(&"bandaged", false):
			b.pressure = false


## Every outside bleed of his bound up (Physiology.bind_up): the parts bound.
func bind() -> Array[StringName]:
	var ph := man.physiology
	var segs: Array[StringName] = []
	for b: Dictionary in ph.bleeds:
		var s := StringName(b.segment)
		if b.get("kind", &"ooze") != &"internal" and not s in segs:
			segs.append(s)
	for s: StringName in segs:
		ph.bind_up(s)
	held_s = -INF
	return segs
