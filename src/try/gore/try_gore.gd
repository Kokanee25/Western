class_name TryGore
## ChatGPT's bruise that ages (Gore 08, `experiment/gore10-wipe` in the private Studio: `Gore08/lab/
## orbit.gd`'s ramp and `Gore08/tint.txt`'s colours; made by ChatGPT, Sean's, all rights reserved;
## ported here for #2091 behind `try gore`). Drawing only: the blow, its harm and its record are the
## game's (HumanBody.take_blow, Physiology); this recolours the bruise the game already puts on his
## skin, by the game clock: a red flush at once, blue-black over the first hours (most of it by nine),
## green from the second day, yellow from the third, gone in a week (168 game hours). ChatGPT's ramp
## and colours are kept; its eye-socket shape and swollen lid are fitted to the private head and
## aren't here. The age is the decal's own (not saved: a loaded game's bruises are the game's).
extends RefCounted

const GROUP := &"try_bruises"
## ChatGPT's blow of full strength (its `peak = energy / 42`).
const FULL_J := 42.0
## Game hours between passes over the bruises.
const EVERY := 0.05
## Linear RGB (Gore08/tint.txt): the flush, the bruise (its violet's middle), the green and the yellow.
const FLUSH := Vector3(0.37, 0.061, 0.041)
const VIOLET := Vector3(0.077, 0.0185, 0.0415)
const OLIVE := Vector3(0.101, 0.093, 0.029)
const AMBER := Vector3(0.303, 0.162, 0.018)

static var _owed := 0.0
static var _listening := false


## The game's bruise decal, just made by a blow of `joules`.
static func bruise(d: Decal, joules: float) -> void:
	if d == null:
		return
	if not _listening:
		_listening = true
		Try.listen(_on_switch)
	d.add_to_group(GROUP)
	d.set_meta(&"try_own", d.modulate)
	d.set_meta(&"try_j", joules)
	d.set_meta(&"try_age_h", 0.0)
	_paint(d)


## The clock moved on (DayCycle.pass_hours).
static func age(hours: float) -> void:
	_owed += hours
	if _owed < EVERY:
		return
	var step := _owed
	_owed = 0.0
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group(GROUP):
		var d := n as Decal
		if d:
			d.set_meta(&"try_age_h", float(d.get_meta(&"try_age_h", 0.0)) + step)
			_paint(d)


## ChatGPT's ramp for one blow `hours` old: Vector4(red, purple, olive, amber), each capped as its is.
static func tone(joules: float, hours: float) -> Vector4:
	if hours >= 168.0:
		return Vector4.ZERO
	var peak := joules / FULL_J
	var purple_in := 0.22 * smoothstep(0.08, 0.65, hours) + 0.38 * smoothstep(0.30, 2.1, hours) \
			+ 0.40 * smoothstep(1.15, 9.0, hours)
	var yellow := smoothstep(69.0, 119.0, hours)
	var green := smoothstep(32.0, 83.0, hours)
	var fade := 1.0 - smoothstep(104.0, 168.0, hours)
	var red := peak * (1.0 - smoothstep(0.25, 2.3, hours))
	var purple := peak * purple_in * (1.0 - green)
	var olive := peak * green * (1.0 - yellow)
	var amber := peak * yellow * fade
	return Vector4(minf(0.30, 0.24 * red), minf(0.85, 0.81 * purple), minf(0.48, 0.45 * olive), minf(0.37, 0.34 * amber))


## The colour (linear) and how much of the skin it covers (0-1) for a tone.
static func look(t: Vector4) -> Array:
	var sum := t.x + t.y + t.z + t.w
	if sum <= 0.00001:
		return [VIOLET, 0.0]
	var late := OLIVE.lerp(AMBER, t.w / maxf(0.0001, t.w + t.z))
	var c := (FLUSH * t.x + VIOLET * t.y + late * (t.z + t.w)) / sum
	return [c, clampf(sum / 0.81, 0.0, 1.0)]


static func _paint(d: Decal) -> void:
	var own: Color = d.get_meta(&"try_own", d.modulate)
	var l := look(tone(float(d.get_meta(&"try_j", FULL_J)), float(d.get_meta(&"try_age_h", 0.0))))
	# The game's own tint is its blue-black; the other stages are ChatGPT's colours as a share of its violet.
	var c: Vector3 = l[0]
	var k := Vector3(_srgb(c.x) / _srgb(VIOLET.x), _srgb(c.y) / _srgb(VIOLET.y), _srgb(c.z) / _srgb(VIOLET.z))
	d.modulate = Color(own.r * k.x, own.g * k.y, own.b * k.z, own.a * float(l[1]))


static func _srgb(v: float) -> float:
	return pow(maxf(v, 0.0), 1.0 / 2.2)


static func _on_switch(switch: StringName, on: bool) -> void:
	if switch != &"gore":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group(GROUP):
		var d := n as Decal
		if d == null:
			continue
		if on:
			_paint(d)
		else:
			d.modulate = d.get_meta(&"try_own", d.modulate)
