class_name PlayerArmSwing
extends Node
## Your arms running with nothing in your hands (#1885): the fists swing up into the bottom corners
## of the view with each stride, one forward as the other goes back, and drop out of sight as you
## slow to a walk. Since #1911 the swing is the torso's (PlayerTorso: shoulders that turn, a curved
## path, the elbow and wrist trailing, the left arm the lesser, a follow-through after a stop; dials in
## config/locomotion.tres); this poses Studio hands (HeldHand) there, as the shove's, built the first
## time you run empty-handed.

var player: Player
## How much the arms show (0 none .. 1 a full run), eased.
var amount := 0.0
var _arms: Node3D
var _hands: Array[HeldHand] = []
var _linger := 0.0

## Where each fist hangs (camera space, the right's; the left's mirrored) at the back of its swing.
const HANG := Vector3(0.28, -0.285, -0.265)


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
	if player.brawl and player.brawl.hands_up():
		return false  # (`try brawl`: your fists are up)
	return true


func _process(delta: float) -> void:
	if player == null:
		return
	var t := player.tuning
	var k := player.motion.loco
	# How much shows at this pace: a dial each for walk, jog and sprint (#1927: the arms are optional).
	var pace := k.arms_at(t, player.get_horizontal_speed())
	var free := empty_handed()
	# In sight as you run; slowing out of a run the last fist stays a moment (`linger_s`) as the swing
	# dies, then eases down; something else wanting the hands (a gun drawn, a shove) takes them at once.
	if free and player.is_on_floor() and pace > 0.0:
		_linger = k.linger_s
	else:
		_linger = maxf(_linger - delta, 0.0)
	var want := pace if free and player.is_on_floor() else 0.0
	if not free:
		amount = 0.0
	elif want >= amount:
		amount = move_toward(amount, want, delta * k.show_rate)
	elif _linger <= 0.0:
		amount = move_toward(amount, want, delta * k.show_rate)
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
	pose(_hands, player.motion.torso, smoothstep(0.0, 1.0, amount))


## Each fist where the torso has it (PlayerTorso.arm_pos/arm_rot, [right, left]), dropped out of sight
## by `show` (0 gone .. 1 in sight). Static, for the posing tools.
static func pose(hands: Array[HeldHand], torso: PlayerTorso, show: float) -> void:
	for h in hands:
		var side := 1.0 if h.right else -1.0
		var i := 0 if h.right else 1
		h.position = Vector3(HANG.x * side, HANG.y - (1.0 - show) * 0.3, HANG.z) + torso.arm_pos[i]
		var r := torso.arm_rot[i]
		h.rotation_degrees = Vector3(-35.0 + r.x, 8.0 * side + r.y, r.z)
		var sh := ShotgunViewmodel.SHOULDER_R if h.right else ShotgunViewmodel.SHOULDER_L
		h.shoulder = sh + torso.shoulder(h.right)
		# Loosely curled fingers (#1936): the index least, the little most, the fist opening a touch as it
		# comes forward and closing as it goes back; the left a little looser than the right.
		var k := LocomotionTuning.current()
		var open := torso.fist[i] * (k.curl_open if torso.fist[i] > 0.0 else k.curl_close)
		var loose := 0.0 if h.right else 4.0
		h.grasp("index", k.curl_index - open - loose, 4.0)
		h.grasp("middle", k.curl_middle - open - loose)
		h.grasp("ring", k.curl_ring - open * 0.8 - loose)
		h.grasp("little", k.curl_little - open * 0.6 - loose)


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
		# Loose fists: the fingers curled (pose() sets them each frame).
		_hands.append(h)
	for mi in _arms.find_children("*", "MeshInstance3D", true, false):
		Layers.hold(mi as MeshInstance3D)
