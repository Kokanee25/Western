class_name PlayerArmSwing
extends Node
## Your arms running with nothing in your hands (#1885): the fists swing up into the bottom corners
## of the view with each stride, one forward as the other goes back, and drop out of sight as you
## slow to a walk. Procedural, from dials (config/gun_carry.json "hands"): Studio hands (HeldHand),
## as the shove's; built the first time you run empty-handed.

var player: Player
## How much the arms show (0 none .. 1 a full run), eased.
var amount := 0.0
var _arms: Node3D
var _hands: Array[HeldHand] = []
var _d := {}

## Where each fist hangs (camera space, the right's; the left's mirrored) at the back of its swing.
const HANG := Vector3(0.28, -0.3, -0.28)


func _ready() -> void:
	_d = GunCarry.data(&"hands")


func _num(key: String, fallback: float) -> float:
	return float(_d.get(key, fallback))


## Nothing in your hands to carry: no gun out, nothing held, not sat, not shoving or kicking.
func empty_handed() -> bool:
	if player == null:
		return false
	var w := player.weapon
	if w != null and w.selected and not w.is_put_away():
		return false
	if player.motion.seated or player.is_crawling:
		return false
	if player.shove and player.shove.move != &"":
		return false
	if player.carry and player.carry.carrying():
		return false
	return true


func _process(delta: float) -> void:
	if player == null:
		return
	var t := player.tuning
	var run_k := clampf(inverse_lerp(t.walk_speed, t.run_speed, player.get_horizontal_speed()), 0.0, 1.0)
	var want := run_k if empty_handed() and player.is_on_floor() else 0.0
	amount = move_toward(amount, want, delta * 3.0)
	if amount <= 0.0:
		if _arms and _arms.visible:
			_arms.visible = false
			_arms.process_mode = Node.PROCESS_MODE_DISABLED  # the hands' posing stops with them
		return
	if _arms == null:
		_build()
	if not _arms.visible:
		_arms.visible = true
		_arms.process_mode = Node.PROCESS_MODE_INHERIT
	var show := smoothstep(0.0, 1.0, amount)
	var phase := sin(PI * player.motion.steps)
	for h in _hands:
		var side := 1.0 if h.right else -1.0
		var f := side * phase  # 1: this fist at the front of its swing
		var fwd := (f + 1.0) * 0.5
		h.position = Vector3(HANG.x * side, HANG.y + _num("swing_up", 0.1) * fwd - (1.0 - show) * 0.3,
				HANG.z - _num("swing_out", 0.16) * f)
		h.rotation_degrees = Vector3(-35.0 + _num("swing_deg", 18.0) * f, 8.0 * side, 0.0)


func _build() -> void:
	_arms = Node3D.new()
	_arms.name = "RunningArms"
	player.camera.add_child(_arms)
	for right in [true, false]:
		var h := HeldHand.new(right)
		h.name = "Right" if right else "Left"
		_arms.add_child(h)
		h.shoulder = ShotgunViewmodel.SHOULDER_R if right else ShotgunViewmodel.SHOULDER_L
		h.elbow_pole = ShotgunViewmodel.ELBOW_POLE_R if right else ShotgunViewmodel.ELBOW_POLE_L
		# Loose fists: the fingers curled.
		for f: String in HeldHand.FINGERS:
			h.grasp(f, 75.0, 0.0)
		_hands.append(h)
	for mi in _arms.find_children("*", "MeshInstance3D", true, false):
		Layers.hold(mi as MeshInstance3D)
