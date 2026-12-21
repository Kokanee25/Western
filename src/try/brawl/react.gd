class_name TryBrawlReact
extends Node
## `try brawl` (#2141): a man's body answering a fist, laid on his pose while it lasts, then gone (a node on
## the man, freed when it's done). Two kinds:
## - **took** a blow: ChatGPT's BRW-10 jaw punch (Studio chatgpt/active-ragdoll-falls, BRW-10/face-take-2.json,
##   its preferred take): the chin thrown up and back (neck 17.5 deg at 0.2 s, 19 at the peak, the head 8 on
##   it), the trunk going with it (abdomen 10 at 0.5 s), eased out by 1.4 s; a hook turns the head away from
##   the fist. Scaled by the blow (brawl.json `reaction`). ChatGPT's file is joint targets for an active
##   ragdoll the game hasn't got standing (HumanBody's standing man is posed; its muscles are a limp man's),
##   so its peaks come in as `pose_offsets` on his pose, the blow itself (the bruise, the knock, going
##   down) the game's own (take_blow, take_push).
## - **swing**: his right fist drawn back and thrown at `target` (the town's own fist fight, TownTrouble.punch,
##   with the switch on), by HumanBody.reach_to renewed each tick.

var man: HumanBody
var kind := &"took"
var t := 0.0
var k := 1.0
var turn := 0.0
var target: Node3D
var _offsets := {}


## `man` takes a blow of `joules`; `side` +1 from his left (your right fist), -1 his right, 0 straight.
static func took(m: HumanBody, joules: float, side: float) -> void:
	if m == null or not is_instance_valid(m) or m.limp:
		return
	var r := TryBrawl.cfg("reaction")
	var n := m.get_node_or_null(^"BrawlTook") as TryBrawlReact
	if n == null:
		n = TryBrawlReact.new()
		n.name = "BrawlTook"
		n.man = m
		m.add_child(n)
	n.t = 0.0
	n.k = clampf(joules / float(r.full_j), 0.2, 1.4)
	n.turn = side


## `m` throws his right at `at_man`'s head.
static func swing(m: HumanBody, at_man: Node3D) -> void:
	if m == null or not is_instance_valid(m) or m.limp:
		return
	var n := m.get_node_or_null(^"BrawlSwing") as TryBrawlReact
	if n == null:
		n = TryBrawlReact.new()
		n.name = "BrawlSwing"
		n.man = m
		n.kind = &"swing"
		m.add_child(n)
	n.t = 0.0
	n.target = at_man


func _physics_process(delta: float) -> void:
	if man == null or not is_instance_valid(man):
		queue_free()
		return
	t += delta
	if kind == &"swing":
		_swing()
	else:
		_took()


func _took() -> void:
	var r := TryBrawl.cfg("reaction")
	if t >= float(r.time) or man.limp:
		_done()
		return
	var peak := float(r.peak_s)
	var e := smoothstep(0.0, peak, t) if t < peak else 1.0 - smoothstep(peak, float(r.time), t)
	var a := k * e
	var tw := turn * float(r.turn) * a
	_offset(&"neck", Vector3(float(r.neck) * a, tw * 0.6, 0.0))
	_offset(&"head", Vector3(float(r.head) * a, tw * 0.4, 0.0))
	_offset(&"chest", Vector3(float(r.chest) * a * 0.7, 0.0, 0.0))
	_offset(&"abdomen", Vector3(float(r.abdomen) * a * smoothstep(0.1, 0.5, t), 0.0, 0.0))


## The town's swing: the lab's drill-03 timing squeezed to the town's instant blow (TownTrouble lands it as it
## starts): the fist out to his head in 0.12 s, back over 0.4.
func _swing() -> void:
	if t >= 0.55 or man.limp or target == null or not is_instance_valid(target):
		_done()
		return
	var head := target.global_position + Vector3.UP * 1.55
	var k2 := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.15, 0.55, t))
	var sh := man.global_transform * Vector3(-0.2, 1.42, 0.12)
	man.reach_to("r", head, (head - sh).normalized(), k2)


func _offset(seg: StringName, v: Vector3) -> void:
	if not _offsets.has(seg):
		_offsets[seg] = man.pose_offsets.get(seg, Vector3.ZERO)
	man.pose_offsets[seg] = (_offsets[seg] as Vector3) + v


func _done() -> void:
	if man != null and is_instance_valid(man):
		for seg: StringName in _offsets:
			var was: Vector3 = _offsets[seg]
			if was == Vector3.ZERO:
				man.pose_offsets.erase(seg)
			else:
				man.pose_offsets[seg] = was
	_offsets.clear()
	queue_free()
