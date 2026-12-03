class_name TableCheat
extends RefCounted
## Your cheat at the card table, and who catches it (#1483, DESIGN §2 pillar 6; CardGame `you_cheat`,
## data config/card_game.json `you_cheat`; tests/test_card_you_cheat.gd). The rules alone, no scene: how
## likely a man is to see a card come off the bottom or out of a palm, and how hard he answers it.
##
## Seen only through his own eyes, never by magic (`chance`): he has to see you at all (Senses.sees, the
## caller's), and then it goes by where his eyes are (the angle from where he's looking to your hands:
## sure inside `look_full_deg`, nothing past `look_none_deg`), the light on you (lux, from `lux_none` to
## `lux_full`, on a log scale, as eyes take light), how near he is (`near_m` .. `far_m`), how sharp he is
## (`eye`, his `men` row) and how much drink is in him (`his_drink`), how well the cheat is hidden (the
## form's `hide`) and how much drink is in you (`your_drink`: a drunk man's hands are clumsy).
##
## Answered by who he is (`rung`): his temper and nerve, the stakes (the pot against `stakes_pot`), how
## the town's regard has him with you (warmth softens it), and whether he's caught you before; the
## score picks a rung of the ladder (`ANSWERS`): a hard look, a word, his hand thrown in, the pot taken
## back, called a cheat out loud, a hand on his gun. The gun only for a man whose temper is past
## `gun.temper` with `gun.pot` or more in the pot: no killing over a hand unless his temper and the
## stakes take it there.

const ANSWERS: Array[StringName] = [&"look", &"word", &"throw_in", &"pot_back", &"called", &"gun"]


static func _f(d: Dictionary, k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


## 0..1 from `x` between `lo` (0) and `hi` (1).
static func _ramp(x: float, lo: float, hi: float) -> float:
	if hi == lo:
		return 1.0 if x >= hi else 0.0
	return clampf((x - lo) / (hi - lo), 0.0, 1.0)


## How much a man's eyes are on your hands, 0..1, from the angle (degrees) between where he's looking
## and them.
static func look(d: Dictionary, deg: float) -> float:
	return 1.0 - _ramp(deg, _f(d, "look_full_deg", 30.0), _f(d, "look_none_deg", 95.0))


## How well the light on you shows your hands, 0..1 (lux, on a log scale).
static func light(d: Dictionary, lux: float) -> float:
	var lo := log(maxf(_f(d, "lux_none", 0.5), 0.001))
	var hi := log(maxf(_f(d, "lux_full", 30.0), 0.002))
	return _ramp(log(maxf(lux, 0.0001)), lo, hi)


## The chance he sees it: 0 if anything rules it out. `eye` and `his_drink` are his (0..1), `your_drink`
## how far you are toward drunk (0 sober, 1 drunk), `form` the cheat's (`forms`).
static func chance(d: Dictionary, form: String, deg: float, lux: float, dist: float, eye: float, his_drink: float, your_drink: float) -> float:
	var hide := clampf(_f((d.get("forms", {}) as Dictionary).get(form, {}), "hide", 0.7), 0.0, 1.0)
	hide = clampf(hide - _f(d, "your_drink", 0.5) * clampf(your_drink, 0.0, 1.5), 0.0, 1.0)
	var near := 1.0 - _ramp(dist, _f(d, "near_m", 2.5), _f(d, "far_m", 9.0))
	var sharp := clampf(eye, 0.0, 1.0) * (1.0 - _f(d, "his_drink", 0.7) * clampf(his_drink, 0.0, 1.0))
	return clampf(_f(d, "notice", 1.0) * look(d, deg) * light(d, lux) * near * sharp * (1.0 - hide), 0.0, 1.0)


## How hard he answers, 0..1 before the ladder: temper and nerve, the stakes, warmth toward you (the
## town's regard, -1..1) and the times he's caught you before.
static func score(d: Dictionary, temper: float, nerve: float, pot: int, warmth: float, before: int) -> float:
	var a: Dictionary = d.get("answer", {})
	var stakes := clampf(float(pot) / maxf(_f(a, "stakes_pot", 12.0), 1.0), 0.0, 1.5)
	return _f(a, "temper", 0.5) * temper + _f(a, "nerve", 0.25) * nerve + _f(a, "stakes", 0.3) * stakes \
			- _f(a, "warm", 0.3) * warmth + _f(a, "again", 0.25) * float(before)


## His rung (an index into ANSWERS) for that score; the gun only past `gun.temper` and `gun.pot`.
static func rung(d: Dictionary, s: float, temper: float, pot: int) -> int:
	var rungs: Array = (d.get("answer", {}) as Dictionary).get("rungs", [0.0, 0.15, 0.3, 0.45, 0.6, 0.8])
	var r := 0
	for i in rungs.size():
		if s >= float(rungs[i]):
			r = i
	var g: Dictionary = d.get("gun", {})
	if r >= ANSWERS.find(&"gun") and (temper < _f(g, "temper", 0.75) or pot < int(g.get("pot", 10))):
		r = ANSWERS.find(&"called")
	return mini(r, ANSWERS.size() - 1)
