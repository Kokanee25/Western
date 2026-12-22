class_name RevolverViewmodel
extends WeaponViewmodel
## The revolver in your hand. Reads the controls, runs the mechanism (RevolverState), animates
## every moving part and the hand, and fires real bullets through Ballistics with smoke, flash,
## spent brass and sound. Sits under the player's camera.
##
## Controls: fire (LMB / RT) squeezes the trigger; cock (Q, mouse wheel down, RB) thumbs the hammer;
## aim (RMB / LT) raises the sights; reload (R / X) opens the gate and works round the cylinder
## (hold to keep going; press again when full to close); holster (H / LB).

enum Pose { HIP, AIM, LOADING }

## Where the gun hangs under the camera ([metres, degrees]): at the hip, low in the right of the view
## with its line into the screen's centre; turned up to the gate to load: the barrel steeply up and the
## frame rolled left so the open gate and the rims face the eye in the middle of the view (#1566, Sean's
## viewing notes; leaned back from near vertical to 48 degrees, so rounds still drop in, with LOAD_TIP's
## nods up to eject and down to load on top). Aimed is `_aim_pose()`.
const POSES := {
	Pose.HIP: [Vector3(0.12, -0.12, -0.38), Vector3(3.0, 3.0, -8.0)],
	Pose.LOADING: [Vector3(0.0, -0.07, -0.3), Vector3(48.0, -26.0, 40.0)],
}
## How far ahead of the eye the rear sight sits, aimed (metres).
const AIM_RELIEF := 0.55
## The aimed gun's cant about the line of sight (degrees; positive tops it to the left).
const AIM_CANT := 0.0
## The aimed gun turned about its front sight ([yaw, pitch] degrees; positive yaw swings the rear to the
## left, positive pitch drops it): the gun's side and top in view, the front blade still centred.
const AIM_TURN := Vector2.ZERO
## Harlan's cut-off forearm aimed (HeldHand.elbow_drop, from the shoulder in the camera's space): the
## arm out, so the sleeve drops steeply out of the view's bottom instead of running back into the lens.
const AIM_ELBOW := Vector3(0.0, -0.35, -0.3)
const HOLSTER_POS := Vector3(0.22, -0.55, -0.12)
## The draw on an arc (#1546), not a straight line: the gun comes up out of the holster muzzle down,
## near the body (through `DRAW_VIA`, the arc's bend: a quadratic curve's control point, camera
## space, m), and only over the draw's second half swings its muzzle up from `HOLSTER_ROT` (degrees:
## pitch down, a little canted) and pushes out to its pose. Hold keys colt.draw_via, colt.holster_rot.
const DRAW_VIA := Vector3(0.2, -0.3, -0.22)
const HOLSTER_ROT := Vector3(-60.0, 8.0, -15.0)
## The muzzle comes up between these shares of the draw.
const DRAW_TURN := Vector2(0.1, 0.8)
## The hand's small start at a dead trigger (m, camera space): down and back.
const DEAD_START := Vector3(0.0, -0.004, 0.006)
## Up close to a wall (or a person) the gun comes back to the chest, muzzle up, instead of
## pushing through: a compressed high ready.
const TUCK_POS := Vector3(0.15, -0.26, -0.14)
const TUCK_ROT := Vector3(55.0, 22.0, -25.0)
## The viewmodel's own field of view (WeaponViewmodel.view_fov): the gun drawn as a 54 degree camera
## would draw it, bigger and with less stretch than the world's 75.
const VIEW_FOV := 54.0
## Loading (#1455, from Sean's three reference reloads): the gun goes into the left hand, which holds it
## by the grip as the right did (its mirror), the thumb up by the cylinder to turn it; the right hand
## comes off the grip to the gate: it pushes the ejector rod, then thumbs each round in between its
## thumb and index finger. Shut, the gun goes back to the right hand.
## The left hand's place on the grip, off the right's mirrored ([metres, degrees], the gun's space):
## where it takes the gun as the hand-off starts.
const L_HOLD := [Vector3.ZERO, Vector3.ZERO]
## Loading, it holds the gun by the grip and frame (#1466, Sean's reload videos), not the right's grip
## mirrored nor cradled under the frame (the blind critic: "a hand laid on the gun, not holding it"):
## the palm on the grip's left panel, the fingers round its front onto the right panel, low and clear
## of the gate, the thumb up the left by the hammer and the cylinder. [its index knuckle (the gun's
## space, m), the fingers' line, the palm's facing]; its fingers close until they touch the steel,
## then curl at the tips till those touch too (HeldHand.close_until, wrap_tip).
const L_CRADLE := [Vector3(-0.03, -0.018, 0.005), Vector3(0.2, -0.3, -1.0), Vector3(1.0, 0.2, 0.0)]
## Each finger's bends before its touch counts (#1572, Sean: the index, middle and ring wrapped round
## the front of the guard and frame; the MetaHuman index met the guard's side at 4 degrees and stayed
## nearly straight, the fingers splayed in the air): [the grasp's, then its two outer joints' more]
## (degrees). The middle, ring and little close round the front strap below the guard. The index's
## knuckle is behind the trigger, so any curl of it crosses the guard's opening (the blind critic saw
## it in the bow): it lies along the bow's left side, clear (a wrap round the bow's front needs the
## hold's index further forward: Sean's call). Hold key colt.l_wrap_min.
const L_WRAP_MIN := {"index": [0.0, 0.0], "middle": [40.0, 0.0], "ring": [40.0, 0.0], "little": [35.0, 0.0]}
## Its thumb's tip on the cylinder's top left by the hammer (the gun's space, m), and further forward as it
## rolls the cylinder round (clockwise from behind: its left side goes up). The thumb's root is
## turned to bring the tip there (HeldHand.reach_thumb), then its bends close until it touches.
const L_THUMB_TIP := Vector3(-0.016, 0.05, -0.03)
const L_THUMB_TURN_TIP := Vector3(-0.02, 0.052, -0.04)
## Where it comes in from, and goes back to (the camera's space, from its place on the gun): from the
## left, along the gun's side (#1566, Sean's viewing notes), not up from below.
const L_FROM := Vector3(-0.11, -0.05, 0.04)
## It comes in with its fingers flat along the gun's left side and closes on the steel only over the
## last `L_CLOSE` of its arrival; leaving, it opens flat first, fingers splayed (`L_SPLAY`, degrees a
## finger, towards the thumb positive), then peels away to the left: never a fist in the air.
const L_CLOSE := 0.4
const L_SPLAY := {"index": 6.0, "middle": 0.0, "ring": -6.0, "little": -12.0}
## The right hand at the gate: where its pinch (between the thumb's and index's tips) holds the round,
## from the round's base (the gun's space), the wrist's line from the hand, and the side of the round
## the thumb's tip is on, the index's opposite it (both in the camera's space: from the right, the
## thumb on top, so the palm's to the eye and the round shows between the fingers). The pinch is on the
## case by its rim (#1572: the first is along the round's axis, forward of its base), its pads a case's
## width apart (`_close_loading_fingers`) and its line turned square across the round.
const R_LOAD := [Vector3(0.0, 0.0, -0.005), Vector3(0.8, -0.4, 0.45), Vector3(0.6, 0.8, 0.0)]
const R_LOAD_GRIP := {"index": 52.0, "middle": 75.0, "ring": 85.0, "little": 88.0}
const R_LOAD_THUMB := [Vector3(-15.0, -30.0, -15.0), 10.0, 10.0]
## Loading, its middle, ring and little fingers curl round spare rounds held in the palm (#1466): a
## bundle `[offset, radius]` (m) from the middle finger's knuckle in the hand's space (towards the palm
## -X, back towards the wrist +Z), each finger closed until it touches it.
const R_SPARE := [Vector3(-0.022, -0.01, 0.024), 0.009]
## The case's width (m): the pads hold it between them.
const CASE_W := 0.0116
## The most the hand rolls about its pinch to lay the round across the index (degrees).
const PINCH_ROLL := 40.0
## The spare fingers' bends round them (#1572): loose, at least the first, at most the second.
const R_SPARE_BEND := Vector2(50.0, 85.0)
## The index finger's pad on the ejector rod's head: this far in front of it (m, the gun's -Z).
const ROD_PAD := 0.007
## Pushing the rod the index opens to this bend (degrees, its middle joint; the others follow
## HeldHand.GRASP) so its pad shows on the rod's head, not tucked under the curl (#1546), yet bent as a
## finger that pushes, not one that points (#1572, Sean: about 30 at the middle joint); and the hand
## turns this much about that tip ([pitch, yaw, roll] degrees, the viewmodel's space) to lay the finger along the
## rod. Hold keys colt.r_rod_index, colt.r_rod_turn.
const ROD_INDEX := 30.0
const ROD_TURN := Vector3(0.0, 30.0, 0.0)
## The cut-off forearms' ends while loading (HeldHand.elbow_drop, from each shoulder, camera space):
## out to each side, so the sleeves leave by the view's lower corners, not across the middle.
const R_ELBOW_LOAD := Vector3(0.12, -0.45, 0.0)
const L_ELBOW_LOAD := Vector3(-0.12, -0.45, 0.0)
## How far behind the gate the round's base sits before it's pushed in (m), and the push's time (s).
const ROUND_BACK := 0.03
## A round's going in, as shares of `insert_time`: the hand at the gate with it by `PUSH_FROM`,
## the round home by `PUSH_HOME`.
const PUSH_FROM := 0.3
const PUSH_HOME := 0.7
## The ejector rod's head (the thumb piece under the barrel), from the rod's rear tip (the gun's space, m).
const ROD_HEAD := Vector3(0.006, -0.006, -0.07)
## The hand-off's time each way (s): the left hand on by its first part, the right off by its last.
const HANDOFF_TIME := 0.4
## Both hands on the gun together through the hand-off, each way (s, #1566, Sean's spec): the left
## has it before the right lets go; shut, the right is back on the grip before the left lets go.
## Hold key colt.handoff_overlap.
const HANDOFF_OVERLAP := 0.08
## Shut, the gun stays turned to the gate till the right hand's on the grip and the left has opened
## and started away (Sean's viewing notes, #1566): it rolls back below this share of the hand-off.
const RETURN_AT := 0.25
## How fast the gun turns to the gate and back (the pose's approach, a second).
const TURN_RATE := 5.0
## The gun's attitude while the rod works and while rounds go in (#1566, Sean's spec: the muzzle up to
## eject, down to load), in degrees of pitch on top of the loading pose ([eject, load]), and the
## blend's time between them (s). Hold keys colt.load_tip, colt.tip_time.
const LOAD_TIP := Vector2(10.0, -14.0)
const TIP_TIME := 0.18
## Each rod push and each round seated nods the gun, muzzle down (degrees at its peak: [rod, round]),
## on the hands' give. Hold key colt.load_nod.
const LOAD_NOD := Vector2(2.5, 2.5)
## Between touches the loading hand draws back along its wrist's line, clear of the gun, so the
## cylinder and the round just seated show (as the best do it: Red Dead Redemption 2's Cattleman).
## It springs back past its place a little and settles (`PARK_SPRING`: an ease out with this much
## overshoot, 0 none; #1566).
const PARK_BACK := 0.09
const PARK_SPRING := 1.2
## And out to the right (the camera's space, m), clear of the left hand's fingers under the frame.
const PARK_SIDE := Vector3(0.06, 0.02, 0.0)
const PARK_TIME := 0.16
## Cocking: the share of `cock_time` the thumb takes to reach the spur before the hammer moves, how
## long it stays on the cocked hammer, and how long it takes to come off.
const COCK_REACH := 0.3
const COCK_HOLD := 0.04
const COCK_RELEASE := 0.16
## The cock's wrist (#1566, Sean's spec): the gun dips as the thumb takes the spur, further by full
## cock with a little roll, held while the thumb's on, then settles back on a spring (overshoot and
## all). [dip on the spur, dip at full cock, roll at full cock (to the right)] degrees; the spring's
## [rate (radians a second), damping ratio]. Hold keys colt.cock_tilt, colt.cock_spring.
const COCK_TILT := Vector3(2.0, 3.5, 2.0)
const COCK_SPRING := Vector2(22.0, 0.4)
## The give's spring (radians a second, damping ratio) and its nudges: [degrees a second (pitch up,
## yaw left, roll), metres a second]. Aimed, they're cut to `GIVE_AIMED` so the sights stay close.
const GIVE_RATE := 15.0
const GIVE_DAMP := 0.42
const GIVE_AIMED := 0.35
const GIVE_POSE := 3.5        # of the pose's change, a second, when the pose changes
const GIVE_POSE_MAX := 60.0   # degrees a second at most
const COCK_DIP := Vector3(0.0, -0.1, 0.06)
const CLICK_ROLL := Vector3(-22.0, 0.0, 18.0)
const INSERT_ROLL := Vector3(0.0, 0.0, 12.0)
const INSERT_DIP := Vector3(0.0, -0.06, -0.12)
const EJECT_DIP := Vector3(0.0, -0.03, 0.14)
const TURN_ROLL := Vector3(0.0, 0.0, -24.0)

@export var tuning: RevolverTuning

## A squeeze that couldn't drop the hammer (not cocked, the gate open): the trigger's dead under
## the finger, a small click and the hand's small start (#1443). Counted for tests and the lab.
signal dead_trigger
var dead_pulls := 0
## A squeeze kept (s left) till the gun's ready: it fires the moment it is (`tuning.trigger_buffer`).
var _press_left := 0.0
var _dead := 0.0

var state: RevolverState

## The approved Colt (#693, #1014): the gun lab's script-built SAA (ColtModel).
var model: ColtModel
var hand: HandModel
## The left hand, there only while the gate's open: it holds the gun (#1455). The round is in the
## right hand's fingers, at `_load_pivot` (the gate, riding in with each push).
var left_hand: HeldHand
var _left_pivot: Node3D
## `try fps on`'s hand-over layer (TryReload, #2091); null with the switch off.
var _try_reload: TryReload
var _try_gesture: TryGesture
var _load_pivot: Node3D
var _round: Node3D
var _load_k := 0.0
var _push := 0.0
## The ejector's stroke (1 just started .. 0 done) and the left thumb's turn of the cylinder.
var _eject := 0.0
var _flick := 0.0
var _park := 0.0
## The reload's pace: hurried (a fight) or calm. -1 the game decides (`_hurried`); 0 and 1 hold it
## calm or hurried (the lab, a test).
var hurry_forced := -1
var _since_shot := 1000.0
var _pace_check := 0.0
var _r_load: Array = R_LOAD
var _r_load_grip: Dictionary = R_LOAD_GRIP
var _r_load_thumb: Array = R_LOAD_THUMB
var _r_pinch := Vector3.ZERO
var _r_pinch_line := Vector3.UP
var _r_index_dir := Vector3.FORWARD
## The hands' contact solve (`_build_loading_hand`), by hands and holds: done once a session.
static var _solved := {}
var _r_index_tip := Vector3.ZERO
var _r_rod_tip := Vector3.ZERO
var _rod_index := ROD_INDEX
var _rod_turn := Basis.IDENTITY
var _park_side := PARK_SIDE
var _r_basis := Basis.IDENTITY
var _l_thumb: Array = []
var _l_thumb_turn: Array = []
var _r_elbow_load := R_ELBOW_LOAD

var _hammer := 0.0
var _cyl := 0.0
var _gate := 0.0
var _trigger := 0.0
var _thumb := 0.0
## Seconds since the thumb went for the hammer (-1: it's off it). The thumb reaches the spur over
## the cock's first `COCK_REACH`, the hammer comes back under it over the rest, then it lets go.
var _cock_t := -1.0
## The hands' give (#1455's weight): a spring laid over the pose, shown only (the ball's line is the
## sway's and the kick's). Changing pose, cocking and each of the reload's touches nudge it; it
## overshoots a little and settles. Degrees and metres, and their speeds.
var _give_rot := Vector3.ZERO
var _give_rot_v := Vector3.ZERO
var _give_pos := Vector3.ZERO
var _give_pos_v := Vector3.ZERO
var _last_pose := -1
var _ejector := 0.0
var _reload_held := 0.0
var _finger_off := 1.0
var _aim_k := 0.0
var _aim_elbow := AIM_ELBOW
## The poses for the hands you have: `POSES`, or Harlan's first-person hands' own (HeldHand.hold:
## `colt.hip`, `colt.aim`, `colt.loading` in config/fp_holds.json).
var _poses := POSES
var _draw_via := DRAW_VIA
var _holster_rot := HOLSTER_ROT
## The reload's attitude and the cock's wrist (#1566): the tip (degrees of pitch) and its target, the
## cock's [dip, roll] (degrees) on its spring, and their dials.
var _tip := 0.0
var _turning_back := 0.0
var _cock_tilt := Vector2.ZERO
var _cock_tilt_v := Vector2.ZERO
var _cock_tilt_dial := COCK_TILT
var _cock_spring := COCK_SPRING
var _load_tip := LOAD_TIP
var _tip_time := TIP_TIME
var _load_nod := LOAD_NOD
var _overlap := HANDOFF_OVERLAP
## The left hand's solved grip ({finger: [bend, tip]}) and how closed it is now (0 flat .. 1 on).
var _l_grip: Dictionary = {}
var _l_closed := -1.0


## The flash at the muzzle as you see it (#1019).
var flash: MuzzleFlash


func _ready() -> void:
	add_to_group(&"revolver")
	if tuning == null:
		tuning = load("res://config/revolver.tres")
	state = RevolverState.new(tuning, hash(get_path()))
	_rng.seed = 45
	view_fov = VIEW_FOV
	model = ColtModel.new()
	model.held = true
	model.name = "Revolver"
	add_child(model)
	flash = MuzzleFlash.new(1.0)
	model.muzzle.add_child(flash)
	hand = HandModel.new()
	hand.name = "Hand"
	add_child(hand)
	_build_loading_hand()
	carry = GunCarry.new(&"pistol")
	_poses = {Pose.HIP: HeldHand.hold("colt.hip", POSES[Pose.HIP]), Pose.AIM: _aim_pose(),
			Pose.LOADING: HeldHand.hold("colt.loading", POSES[Pose.LOADING])}
	_aim_elbow = HeldHand.hold("colt.elbow_aim", AIM_ELBOW)
	_draw_via = HeldHand.hold("colt.draw_via", DRAW_VIA)
	_holster_rot = HeldHand.hold("colt.holster_rot", HOLSTER_ROT)
	_cock_tilt_dial = HeldHand.hold("colt.cock_tilt", COCK_TILT)
	_cock_spring = HeldHand.hold("colt.cock_spring", COCK_SPRING)
	_load_tip = HeldHand.hold("colt.load_tip", LOAD_TIP)
	_tip_time = HeldHand.hold("colt.tip_time", TIP_TIME)
	_load_nod = HeldHand.hold("colt.load_nod", LOAD_NOD)
	_overlap = HeldHand.hold("colt.handoff_overlap", HANDOFF_OVERLAP)
	_pose_pos = _poses[Pose.HIP][0]
	_pose_rot = _poses[Pose.HIP][1]
	_setup_common()
	for id in [&"gunshot", &"cock", &"dry_fire", &"ratchet", &"gate", &"insert", &"eject"]:
		_add_sound(id, id == &"gunshot")
	state.cocked.connect(func() -> void:
		if _try_gesture:
			_try_gesture.start()
		_play(&"cock")
		_cock_t = 0.0
		_nudge(Vector3.ZERO, COCK_DIP))
	state.fired.connect(_on_fired)
	state.clicked.connect(func() -> void: _play(&"dry_fire"))
	# The dead trigger: the hammer's own click, small and high (the finger against a locked trigger).
	_add_sound(&"dry_fire", false, &"dead_trigger")
	var dead_click := _sounds[&"dead_trigger"] as AudioStreamPlayer3D
	dead_click.pitch_scale = 1.7
	dead_click.volume_db = -16.0
	state.misfired.connect(func() -> void: _play(&"dry_fire"))
	state.gate_changed.connect(func(_open: bool) -> void: _play(&"gate"))
	state.cylinder_turned.connect(func() -> void:
		if state.gate_open:
			_play(&"ratchet")
			_flick = 1.0
			_nudge(TURN_ROLL, Vector3.ZERO))
	state.ejected.connect(_on_ejected)
	state.inserted.connect(func() -> void: _push = 1.0)
	_apply_pose(1.0)
	_muzzle_local = model.transform * model.to_local(model.muzzle.global_position) if model.is_inside_tree() else Vector3(0, 0.02, -0.3)
	_warm_up.call_deferred()


## The hands for loading (#1455): the left one that takes the gun, on a pivot it comes up on, and
## the round at the gate that the right hand's pinch holds.
func _build_loading_hand() -> void:
	_load_pivot = Node3D.new()
	_load_pivot.name = "LoadPivot"
	_load_pivot.position = model.gate_point.position
	model.add_child(_load_pivot)
	var case_len := 0.033
	_round = Node3D.new()
	_round.name = "HeldRound"
	_load_pivot.add_child(_round)
	GunParts.tube(_round, "Case", 0.0058, case_len, Vector3(0, 0, -case_len * 0.5), GunParts.brass(), 10).set_meta(&"own_paint", true)
	GunParts.tube(_round, "Bullet", 0.0053, 0.012, Vector3(0, 0, -case_len - 0.005), GunParts.lead(), 10).set_meta(&"own_paint", true)
	_round.visible = false
	# The steel the fingers close onto: the gun's own mesh as small cubes (ContactGrid), built once.
	var steel := ContactGrid.of(model, "colt_saa", ["HeldRound", "LoadPivot"])
	var to_gun := model.global_transform.affine_inverse() if model.is_inside_tree() else Transform3D.IDENTITY
	var on_steel := func(pts: PackedVector3Array) -> bool: return steel.touches(pts)
	var trigger_box := _trigger_box(to_gun)
	# The left hand cradling the frame (L_CRADLE): the gun across its palm.
	var cradle: Array = HeldHand.hold("colt.l_cradle", L_CRADLE)
	_left_pivot = Node3D.new()
	_left_pivot.name = "LeftPivot"
	add_child(_left_pivot)
	left_hand = HeldHand.new(false)
	left_hand.name = "LeftHand"
	var z := -(cradle[1] as Vector3).normalized()
	var x := (cradle[2] as Vector3) - z * (cradle[2] as Vector3).dot(z)
	x = x.normalized()
	left_hand.transform = model.transform * Transform3D(Basis(x, z.cross(x), z), cradle[0])
	_left_pivot.add_child(left_hand)
	left_hand.build()
	left_hand.aim_forearm(Vector3(-HandModel.FOREARM.x, HandModel.FOREARM.y, HandModel.FOREARM.z))
	left_hand.shoulder = ShotgunViewmodel.SHOULDER_L
	left_hand.elbow_pole = ShotgunViewmodel.ELBOW_POLE_L
	left_hand.elbow_drop = HeldHand.hold("colt.l_elbow_load", L_ELBOW_LOAD)
	_r_load = HeldHand.hold("colt.r_load", R_LOAD)
	_r_load_grip = (HeldHand.hold("colt.r_load_grip", R_LOAD_GRIP) as Dictionary).duplicate()
	_r_load_thumb = HeldHand.hold("colt.r_load_thumb", R_LOAD_THUMB)
	_r_elbow_load = HeldHand.hold("colt.r_elbow_load", R_ELBOW_LOAD)
	_park_side = HeldHand.hold("colt.r_park_side", PARK_SIDE)
	var l_tip: Vector3 = HeldHand.hold("colt.l_thumb_tip", L_THUMB_TIP)
	var l_turn_tip: Vector3 = HeldHand.hold("colt.l_thumb_turn_tip", L_THUMB_TURN_TIP)
	# Solved once for these hands and holds (a tenth to a third of a second), then kept.
	var wrap_min: Dictionary = HeldHand.hold("colt.l_wrap_min", L_WRAP_MIN)
	var key := var_to_str([HeldHand.metahuman() or HeldHand.metahuman_holds, HeldHand.use_private, TryRig.in_use(), cradle, wrap_min,
			l_tip, l_turn_tip, _r_load_grip, _r_load_thumb, HeldHand.hold("colt.r_spare", R_SPARE)])
	var solved: Dictionary = _solved.get(key, {})
	if solved.is_empty():
		# The thumb turned to bring its tip to the cylinder's left, then its bends closed until it
		# touches; the turning thumb the same. It's left at rest for the fingers' closing.
		solved["l_thumb_turn"] = _close_thumb(left_hand, left_hand.reach_thumb(l_turn_tip, to_gun, 15.0, 10.0), on_steel, to_gun)
		solved["l_thumb"] = _close_thumb(left_hand, left_hand.reach_thumb(l_tip, to_gun, 15.0, 10.0), on_steel, to_gun)
		var l_grip := {}
		for f: String in ["index", "middle", "ring", "little"]:
			var least: Array = wrap_min.get(f, [0.0, 0.0])
			var got := left_hand.close_until(f, on_steel, to_gun, float(least[0]), 110.0)
			var e := left_hand.wrap_tip(f, on_steel, to_gun, got, 60.0, float(least[1]))
			# Never on the trigger nor inside the guard (#1572): the wrap would cross the bow's opening.
			var g: Array = HeldHand.GRASP
			while e > 0.0 and _on_trigger(left_hand.finger_skin(f, to_gun, 1), trigger_box):
				e = maxf(e - HeldHand.CLOSE_STEP * 2.0, 0.0)
				left_hand.curl(f, [got * float(g[0]), got * float(g[1]) + e, got * float(g[2]) + e])
			l_grip[f] = [got, e]
		solved["l_grip"] = l_grip
		# The right hand's pinch and spare fingers, at the gate.
		hand.set_loading(1.0, hand.held.transform, _r_load_grip, _r_load_thumb)
		_close_loading_fingers()
		solved["r_load_grip"] = _r_load_grip.duplicate()
		solved["r_load_thumb"] = _r_load_thumb.duplicate()
		_solved[key] = solved
		if OS.get_cmdline_user_args().has("--fit-log"):
			print("FIT ", solved)
	_l_thumb = solved["l_thumb"]
	_l_thumb_turn = solved["l_thumb_turn"]
	_l_grip = solved["l_grip"]
	_l_closed = -1.0
	_close_left(1.0)
	left_hand.thumb_pose(_l_thumb[0], _l_thumb[1], _l_thumb[2])
	left_hand.visible = false
	# The right hand's pinch: its fingers put as they'll be at the gate, measured, and put back.
	_r_load_grip = (solved["r_load_grip"] as Dictionary).duplicate()
	_r_load_thumb = (solved["r_load_thumb"] as Array).duplicate()
	hand.set_loading(1.0, hand.held.transform, _r_load_grip, _r_load_thumb)
	var pinch := _pinch(hand.held)
	_r_pinch = pinch[0]
	_r_pinch_line = pinch[1]
	var ib: Array = hand.held.fingers.get("index", [])
	if not ib.is_empty():
		var last := ib[-1] as Node3D
		_r_index_dir = (hand.held.global_basis.inverse() * (last.global_basis * hand.held.tip_dir(last))).normalized()
	_r_index_tip = pinch[2]
	# The index straightened for the rod, and its tip measured there.
	_rod_index = HeldHand.hold("colt.r_rod_index", ROD_INDEX)
	var rt: Vector3 = HeldHand.hold("colt.r_rod_turn", ROD_TURN)
	_rod_turn = Basis.from_euler(rt * (PI / 180.0))
	var rod_grip := _r_load_grip.duplicate()
	rod_grip["index"] = _rod_index
	hand.set_loading(1.0, hand.held.transform, rod_grip, _r_load_thumb)
	_r_rod_tip = _pinch(hand.held)[2]
	# The hand turned so its wrist runs back along `_r_load[1]` and its pinch lies across the round as
	# near as that leaves it, the thumb's tip to `_r_load[2]`'s side (both as the eye sees them).
	_r_basis = _frame(_r_load[1], _r_load[2]) * _frame(Vector3.BACK, pinch[1]).inverse()
	hand.set_loading(0.0, hand.held.transform, _r_load_grip, _r_load_thumb)


## The trigger guard's opening (the gun's space, m: inside the bow, below the frame, from the bow's
## front to the front strap; measured from the Colt's TriggerGuard mesh, #1572): no left finger in it.
const BOW_OPENING := AABB(Vector3(-0.0087, -0.031, -0.042), Vector3(0.0174, 0.022, 0.042))


## The trigger blade's box in the gun's space (`to_gun`), grown by a couple of millimetres, with the
## guard's opening round it (BOW_OPENING): where no left finger goes.
func _trigger_box(to_gun: Transform3D) -> AABB:
	var trigger: Node3D = model.parts.get("Trigger")
	var box := AABB()
	if trigger == null:
		return box
	var first := true
	for mi: MeshInstance3D in trigger.find_children("*", "MeshInstance3D", true, false) + ([trigger] if trigger is MeshInstance3D else []):
		var ab := mi.get_aabb()
		for i in 8:
			var p := to_gun * (mi.global_transform * ab.get_endpoint(i))
			box = AABB(p, Vector3.ZERO) if first else box.expand(p)
			first = false
	return BOW_OPENING.merge(box.grow(0.002)) if not first else BOW_OPENING


static func _on_trigger(pts: PackedVector3Array, box: AABB) -> bool:
	if box.size == Vector3.ZERO:
		return false
	for p in pts:
		if box.has_point(p):
			return true
	return false


## The left hand's fingers `k` closed on the steel (1, as solved) or open flat and splayed (0, #1566).
func _close_left(k: float) -> void:
	if is_equal_approx(k, _l_closed):
		return
	_l_closed = k
	var g: Array = HeldHand.GRASP
	for f: String in _l_grip:
		var b: float = float(_l_grip[f][0]) * k
		var e: float = float(_l_grip[f][1]) * k
		left_hand.curl(f, [b * float(g[0]), b * float(g[1]) + e, b * float(g[2]) + e])
		var bones: Array = left_hand.fingers.get(f, [])
		if not bones.is_empty():
			(bones[0] as Node3D).rotation.x = deg_to_rad(float(L_SPLAY.get(f, 0.0)) * (1.0 - k))


## A thumb's pose with its bends closed until its skin touches (`touch`): its root kept.
static func _close_thumb(h: HeldHand, pose: Array, touch: Callable, space: Transform3D) -> Array:
	var root: Vector3 = pose[0]
	var b2_share := float(pose[2]) / maxf(float(pose[1]), 1.0) if float(pose[1]) > 1.0 else 0.8
	var bend := h.close_until("thumb", touch, space, float(pose[1]), 70.0,
			func(a: float) -> void: h.thumb_pose(root, a, a * b2_share))
	if bend >= 70.0:
		# Never reached the steel: it stays as it reached.
		h.thumb_pose(root, float(pose[1]), float(pose[2]))
		return pose
	return [root, bend, bend * b2_share]


## The loading hand's fingers by contact (#1466): the index closed on the thumb until their pads are a
## case's width apart, both on the round (#1572), the other three round the spare rounds in the palm
## (R_SPARE). Where a finger never gets there its hold stays.
func _close_loading_fingers() -> void:
	var h := hand.held
	var to_hand := h.global_transform.affine_inverse()
	if not (h.fingers.get("index", []) as Array).is_empty() and not (h.fingers.get("thumb", []) as Array).is_empty():
		# The thumb's pad brought opposite the index's (at its hold's bend), a case's width off it:
		# without that the nearly straight thumb lies out of the index's way and they never meet.
		h.grasp("index", float(_r_load_grip["index"]))
		# Each pad's idea of the case's middle (half a case along the way it faces) brought together:
		# the pads face each other across the round.
		var target := h.pad_in("index", to_hand) + h.pad_facing("index", to_hand) * CASE_W * 0.5
		_r_load_thumb = h.reach_thumb(target, to_hand, float(_r_load_thumb[1]), float(_r_load_thumb[2]),
				func() -> Vector3: return h.pad_in("thumb", to_hand) + h.pad_facing("thumb", to_hand) * CASE_W * 0.5)
		var thumb_pad := h.pad_in("thumb", to_hand)
		var pads_on := func(_pts: PackedVector3Array) -> bool:
			return h.pad_in("index", to_hand).distance_to(thumb_pad) <= CASE_W
		var got := h.close_until("index", pads_on, to_hand, 10.0, 95.0)
		if got < 95.0:
			_r_load_grip["index"] = got
		else:
			h.grasp("index", float(_r_load_grip["index"]))
	var spare: Array = HeldHand.hold("colt.r_spare", R_SPARE)
	var mb: Array = h.fingers.get("middle", [])
	if mb.is_empty():
		return
	var centre: Vector3 = to_hand * (mb[0] as Node3D).global_position + (spare[0] as Vector3)
	var r := float(spare[1])
	var round_touch := func(pts: PackedVector3Array) -> bool:
		for p in pts:
			if Vector2(p.x - centre.x, p.z - centre.z).length() < r:
				return true
		return false
	for f: String in ["middle", "ring", "little"]:
		_r_load_grip[f] = h.close_until(f, round_touch, to_hand, R_SPARE_BEND.x, R_SPARE_BEND.y)


## A hand's pinch, in the hand's own space: where its thumb's and index's pads meet (their midpoint, a
## little back from the tips on the palm side, #1572: the tips left the round floating by the thumb)
## and the line across it, from the index's pad to the thumb's.
static func _pinch(h: HeldHand) -> Array:
	var inv := h.global_transform.affine_inverse()
	var pads: Array[Vector3] = []
	for f: String in ["index", "thumb"]:
		if (h.fingers.get(f, []) as Array).is_empty():
			return [Vector3(0.0, 0.0, -0.09), Vector3.UP, Vector3(0.0, 0.0, -0.09)]
		pads.append(h.pad_in(f, inv))
	return [(pads[0] + pads[1]) * 0.5, pads[1] - pads[0], pads[0]]


## A frame from two lines: X along `a`, Y towards `b`.
static func _frame(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## Down the sights, from the Colt's own markers (as the Winchester's): the rear notch and the front
## blade on your line of sight, the notch `AIM_RELIEF` ahead of the eye (an arm out, the elbow a
## little bent: one-handed, the gun is held well out).
func _aim_pose() -> Array:
	var rear := model.marker("SightRear")
	var front := model.marker("SightFront")
	var b := Basis.looking_at((front - rear).normalized(), Vector3.UP).inverse()
	var relief: float = HeldHand.hold("colt.eye_relief", AIM_RELIEF)
	# Canted a little about the line of sight (the sights stay on it): the cylinder's side to the eye.
	var cant := Basis(Vector3.BACK, deg_to_rad(float(HeldHand.hold("colt.aim_cant", AIM_CANT))))
	var pos := cant * (-(b * rear) + Vector3(0.0, 0.0, -relief))
	var t := Transform3D(cant * b, pos)
	# Turned and dropped about the front sight (#1031): the front blade stays on the screen's centre and
	# the rear comes off the line of sight, so you look a little down the gun's side and top, as a
	# first-person shooter frames an aimed gun, not dead end-on (`colt.aim_turn`: [yaw, pitch] degrees).
	var turn: Vector2 = HeldHand.hold("colt.aim_turn", AIM_TURN)
	var f := t * front
	var r := Basis.from_euler(Vector3(deg_to_rad(turn.y), deg_to_rad(turn.x), 0.0))
	t = Transform3D(r, f - r * f) * t
	return [t.origin, t.basis.get_euler() * (180.0 / PI)]


func _warm_up() -> void:
	var cam := get_parent() as Camera3D
	if cam and is_inside_tree() and DisplayServer.get_name() != "headless":
		GunSmoke.warm_up(_ballistics().get_parent() as Node3D, cam)


func _process(delta: float) -> void:
	state.tick(delta)
	_kept_press(delta)
	if _can_act():
		_read_controls(delta)
	_animate(delta)


## A squeeze kept from just before the gun was ready: it goes off as soon as the hammer's back and
## the hand's free; if it isn't by the end of the buffer, the trigger was dead after all.
func _kept_press(delta: float) -> void:
	if _press_left <= 0.0:
		return
	if not drawn or hands_busy or arm_disabled or state.gate_open:
		_press_left = 0.0
		return
	if state.ready() and state.hammer == RevolverState.Hammer.FULL_COCK:
		_press_left = 0.0
		_trigger = 1.0
		state.pull_trigger()
		return
	_press_left -= delta
	if _press_left <= 0.0:
		_dead_pull()


func _read_controls(delta: float) -> void:
	if hands_busy or arm_disabled:
		if drawn:
			toggle_holster()
		aiming = false
		return
	if Input.is_action_just_pressed(&"holster"):
		toggle_holster()
	if not drawn or _draw < 0.9:
		aiming = false
		return
	aiming = Input.is_action_pressed(&"aim") and not state.gate_open and _action_ok(&"aim")
	if Input.is_action_just_pressed(&"reload"):
		_reload_held = 0.0
		reload_press()
	elif Input.is_action_pressed(&"reload"):
		_reload_held += delta
		# Held, it keeps working round the cylinder and shuts the gate when it's done, but never
		# opens it again: a held key used to shut and reopen the gate over and over, and a let-go
		# left the hammer at half cock (the D+ playtest).
		if _reload_held > 0.3 and state.ready() and state.gate_open:
			reload_press()
	if Input.is_action_just_pressed(&"cock"):
		cock_press()
	if Settings.auto_cock and state.hammer == RevolverState.Hammer.DOWN and not state.gate_open and state.ready():
		state.cock()


## The trigger is read in the physics tick (#1443): the ball leaves in the tick the squeeze is read,
## not a frame later (read in _process it waited for the next tick: two from a press, the lab found).
func _physics_process(delta: float) -> void:
	super(delta)
	if not _can_act() or hands_busy or arm_disabled or not drawn or _draw < 0.9:
		return
	if Input.is_action_just_pressed(&"fire") and _action_ok(&"fire"):
		pull_trigger()


func cock_press() -> void:
	if state.gate_open:
		state.close_gate()
	else:
		state.cock()


func reload_press() -> void:
	if not state.reload_step():
		state.close_gate()


## Empty (a shot that's a click: reload), or out of cartridges: none on the belt, and none left in
## the cylinder (or some, but none to load).
func _why_not(action: StringName) -> String:
	if state == null:
		return ""
	var loaded := state.chambers.count(RevolverState.Chamber.LOADED)
	if state.belt > 0:
		return "it's empty: reload" if loaded == 0 and action in [&"fire", &"cock"] else ""
	if loaded == 0 and action in [&"fire", &"reload", &"cock"]:
		return "you're out of cartridges"
	if action == &"reload" and not state.chambers.has(RevolverState.Chamber.SPENT) and not state.chambers.has(RevolverState.Chamber.DUD):
		return "you've no cartridges left to load (%d in the gun)" % loaded
	return ""


## Squeeze the trigger. Cocked and ready, the shot leaves in the next physics tick (`_in_tick`);
## nearly ready, the squeeze is kept (`_kept_press`); otherwise the trigger's dead (`_dead_pull`).
func pull_trigger() -> RevolverState.Shot:
	# Carried low on the move (#1885): the squeeze waits for the gun to come up.
	if _waits_to_raise():
		return RevolverState.Shot.NONE
	_trigger = 1.0
	var shot := state.pull_trigger()
	if shot != RevolverState.Shot.NONE:
		_press_left = 0.0
	elif _ready_within(tuning.trigger_buffer):
		_press_left = tuning.trigger_buffer
	else:
		_dead_pull()
	return shot


## Will a squeeze drop the hammer within `seconds`, with nothing more from you (the hammer at full
## cock, or about to be by the auto-cock)?
func _ready_within(seconds: float) -> bool:
	if state.gate_open:
		return false
	if state.hammer == RevolverState.Hammer.FULL_COCK:
		return state.busy <= seconds
	return Settings.auto_cock and state.hammer == RevolverState.Hammer.DOWN and state.busy + tuning.cock_time <= seconds


func _raised_shot() -> void:
	pull_trigger()


func _working() -> bool:
	return state.gate_open or _load_k > 0.0


func _dead_pull() -> void:
	dead_pulls += 1
	_dead = 1.0
	_play(&"dead_trigger")
	dead_trigger.emit()


func toggle_holster() -> void:
	drawn = not drawn
	if not drawn and state.gate_open:
		state.line_up()
		state.gate_open = false
		state.hammer = RevolverState.Hammer.DOWN
	elif not drawn and state.hammer == RevolverState.Hammer.FULL_COCK:
		# Let down before it goes in the holster (#633: put away, it still read "hammer cocked").
		state.hammer = RevolverState.Hammer.DOWN
		_press_left = 0.0
	if _player and _player.body:
		_player.body.set_gun_holstered(not drawn)


func put_away() -> void:
	aiming = false
	if drawn:
		toggle_holster()


func take_out() -> void:
	if not drawn:
		toggle_holster()


func _on_fired() -> void:
	_since_shot = 0.0
	# Hurried from the shot on, not from the next pace check (that waits for the gun to be ready, so a
	# reload pressed just after it kept the calm pace from before the shot: test_gun_range, #1536's red).
	if hurry_forced < 0:
		state.pace = 1.0
	_in_tick(_fire)


func _fire() -> void:
	var line := _shot_line(model.muzzle.global_position)
	var origin: Vector3 = line[0]
	var dir: Vector3 = line[1]
	var exclude: Array[RID] = line[2]
	var ballistics := _ballistics()
	var bullet := ballistics.fire(origin, dir, tuning.muzzle_velocity, tuning.bullet_mass, tuning.bullet_diameter, exclude)
	bullet.form = tuning.form_factor
	bullet.shooter = _player
	var world := ballistics.get_parent()
	GunSmoke.spawn(world, origin, dir, 1.0, true)  # your own shot (#1048)
	# Your own gun: its light up and out from the muzzle (on it, it burned the barrel white) and no
	# world puff over the held flash (#1031).
	ImpactEffects.muzzle_flash(world, origin + dir * 0.15 + Vector3.UP * 0.1, false)
	flash.fire()
	if GameAudio.enabled():
		GameAudio.gunshot(self, origin)
	else:
		_play(&"gunshot")
	Events.shot_fired.emit(origin, dir, _player)
	_kick_shot(tuning)
	_unsettle()


func _load() -> Dictionary:
	return {"speed": tuning.muzzle_velocity, "mass": tuning.bullet_mass, "diameter": tuning.bullet_diameter,
			"form": tuning.form_factor, "zero": tuning.zero_distance}


func _on_ejected(_chamber_state: int) -> void:
	_play(&"eject")
	_eject = 1.0
	_nudge(Vector3.ZERO, EJECT_DIP)
	var at := model.gate_point.global_position
	var push := model.global_transform.basis.x * 0.9 + Vector3(0, -0.4, 0)
	# The cases fall once the rod's pushed (eject_time's 55%). The timer outlives a gun freed before
	# then (a test, a scene changed), so the world is held weakly: a lambda's captured node that's
	# been freed is an error when it's called, before any is_instance_valid (#1464's shard 1 red).
	var world: WeakRef = weakref(_ballistics().get_parent())
	get_tree().create_timer(tuning.eject_time * state.pace * 0.55).timeout.connect(func() -> void:
		var w: Node = world.get_ref()
		if w and is_instance_valid(w):
			ImpactEffects.spent_case(w, at, push))


func _animate(delta: float) -> void:
	_draw = move_toward(_draw, 1.0 if drawn else 0.0, delta / tuning.draw_time)
	visible = _draw > 0.02
	if _put_by(delta) and not state.gate_open:
		_since_shot += delta
		_animate_camera(delta, tuning.aim_fov)
		return
	# Shut, it stays turned to the gate till the hands have changed over (RETURN_AT).
	var pose := Pose.LOADING if state.gate_open or _load_k > RETURN_AT else (Pose.AIM if aiming else Pose.HIP)
	# Handing the gun over (either way) it travels with the hands, not ahead of them.
	# Turning to the gate and back (#1566) takes about half a second, not a beat (the blind critic).
	var k := 1.0 - exp(-delta * (TURN_RATE if pose == Pose.LOADING or _load_k > 0.0 or _turning_back > 0.0 else 12.0))
	_turning_back = maxf(_turning_back - delta, 0.0)
	if pose != _last_pose:
		if _last_pose == Pose.LOADING:
			_turning_back = 0.4
		if _last_pose >= 0:
			# Capped (#1566): turning the gun up to the gate is a big change, and a push in proportion
			# threw it past the pose in a frame.
			_nudge((((_poses[pose][1] as Vector3) - _pose_rot) * GIVE_POSE).limit_length(GIVE_POSE_MAX),
					((_poses[pose][0] as Vector3) - _pose_pos) * GIVE_POSE)
		_last_pose = pose
	_step_give(delta)
	_pose_pos = _pose_pos.lerp(_poses[pose][0], k)
	# Turned on the shortest way (#1566): the euler angles lerped one by one swung the big turn to the
	# gate through the muzzle end-on to the eye for a frame or two.
	_pose_rot = _turned(_pose_rot, _poses[pose][1], k)
	kick.step(delta)
	flash.step(delta)
	tuck = lerpf(tuck, _tuck_target, 1.0 - exp(-delta * (tuning.tuck_in_rate if _tuck_target > tuck else tuning.tuck_out_rate)))
	_dead = move_toward(_dead, 0.0, delta * 6.0)
	_step_carry(delta)
	_update_sway(delta)
	_apply_pose(_draw)

	var hammer_target: float = _hammer_angle(state.hammer)
	var cock_time := maxf(tuning.cock_time, 0.01)
	if _cock_t >= 0.0:
		_cock_t += delta
	if hammer_target < _hammer:
		_hammer = hammer_target
		_cock_t = -1.0   # it fell: the thumb's off it
	elif _cock_t >= 0.0 and hammer_target > _hammer:
		# Thumbed back: it waits for the thumb, then comes with it, home by `cock_time` as before.
		var was := _hammer
		_hammer = maxf(_hammer, hammer_target * smoothstep(COCK_REACH * cock_time, cock_time, _cock_t))
		if _hammer >= hammer_target and was < hammer_target:
			_nudge(CLICK_ROLL, Vector3.ZERO)
	else:
		_hammer = move_toward(_hammer, hammer_target, delta * model.notch("full") / cock_time)
	_trigger = move_toward(_trigger, 0.0, delta * 5.0)
	model.hammer(_hammer, _trigger)
	# Chamber k under the hammer is the cylinder turned -60k; with the gate open, the chamber worked
	# on sits behind the gate instead.
	var cyl_target := model.gate_turn(state.under_hammer) if state.gate_open else -60.0 * state.under_hammer
	_cyl = rad_to_deg(lerp_angle(deg_to_rad(_cyl), deg_to_rad(cyl_target), 1.0 - exp(-delta * 18.0)))
	model.cylinder(_cyl)
	_gate = move_toward(_gate, 1.0 if state.gate_open else 0.0, delta * 5.0)
	model.gate(_gate)
	# The trigger finger lies along the frame until you aim or fire (#1014).
	_finger_off = move_toward(_finger_off, 0.0 if aiming or _trigger > 0.0 else 1.0, delta * 6.0)
	hand.set_trigger(_trigger, _finger_off)
	_aim_k = move_toward(_aim_k, 1.0 if pose == Pose.AIM else 0.0, delta * 6.0)
	hand.held.elbow_drop = HeldHand.FP_ELBOW_DROP.lerp(_aim_elbow, smoothstep(0.0, 1.0, _aim_k)) \
			.lerp(_r_elbow_load, smoothstep(0.0, 1.0, _load_k))
	if _cock_t >= 0.0 and _cock_t < cock_time + COCK_HOLD:
		_thumb = move_toward(_thumb, 1.0, delta / (COCK_REACH * cock_time))
	else:
		_thumb = move_toward(_thumb, 0.0, delta / COCK_RELEASE)
		if _thumb <= 0.0:
			_cock_t = -1.0
	hand.set_thumb(smoothstep(0.0, 1.0, _thumb), _hammer)
	_step_cock_tilt(delta, cock_time)
	_animate_loading(delta)
	# `try fps on` (#2091): ChatGPT's layers over the frame's poses (the hand-over, the thumb's return).
	if Try.on(&"fps") and is_inside_tree():
		if _try_reload == null:
			_try_reload = TryReload.new()
			_try_gesture = TryGesture.new()
		_try_reload.apply_pose(self, _left_pivot, left_hand, hand.held, _load_k, not state.gate_open,
				get_viewport().get_camera_3d())
		_try_gesture.blend(self, _try_reload, delta)
	model.ejector(_ejector)
	# The round being pushed in is the one in the fingers till it's home: its chamber shows empty.
	if _push > 1.0 - PUSH_HOME and state.gate_open:
		var shown := state.chambers.duplicate()
		shown[state.under_hammer] = RevolverState.Chamber.EMPTY
		model.show_chambers(shown)
	else:
		model.show_chambers(state.chambers)

	_animate_camera(delta, tuning.aim_fov)


## The reload's hands (#1455). The gate opening, the left hand comes up from the lower left and takes
## the grip, then the right lets go and goes to the gate. Each empty (`ejected`): the right hand goes
## forward to the rod's head, pushes it back and lets it spring home. Each round (`inserted`): its
## pinch carries the round into the chamber. Each turn: the left thumb rolls the cylinder a click.
## Shut, the right hand takes the grip again and the left drops away.
func _animate_loading(delta: float) -> void:
	# `try fps on` (#2091): ChatGPT's hand-over layer; what it moved last frame is put back first.
	if _try_reload:
		_try_reload.restore()
		_try_gesture.restore()
		if not Try.on(&"fps"):
			_try_reload = null
			_try_gesture = null
	# The pace, set between a chamber's steps so one step keeps the pace it began at.
	_since_shot += delta
	_pace_check -= delta
	if _pace_check <= 0.0 and state.ready():
		_pace_check = 0.3
		state.pace = 1.0 if _hurried() else maxf(tuning.calm_pace, 1.0)
	_load_k = move_toward(_load_k, 1.0 if state.gate_open else 0.0, delta / HANDOFF_TIME)
	# A round going in, over `insert_time`: the hand comes to the gate with it (the first
	# `PUSH_FROM`), pushes it home (to `PUSH_HOME`: the click, the gun's give), and stays a moment.
	var was := 1.0 - _push
	_push = move_toward(_push, 0.0, delta / maxf(tuning.insert_time * state.pace, 0.01))
	var ui := 1.0 - _push
	if was < PUSH_HOME and ui >= PUSH_HOME and was > 0.0:
		_play(&"insert")
		_nudge(INSERT_ROLL + Vector3(-_nod_rate(_load_nod.y), 0.0, 0.0), INSERT_DIP)
	_eject = move_toward(_eject, 0.0, delta / maxf(tuning.eject_time * state.pace, 0.01))
	_flick = move_toward(_flick, 0.0, delta / maxf(tuning.turn_time * state.pace * 1.5, 0.01))
	var shown := _load_k > 0.01
	left_hand.visible = shown
	left_hand.set_process(shown)
	if not shown and not hand._load > 0.0:
		_round.visible = false
		_ejector = 0.0
		return
	# Both hands on it together for `_overlap` (#1566): the left on by the hand-off's first part, the
	# right off the grip over its last, the same share each; shut, the same backwards.
	var span := 0.5 * (1.0 - clampf(_overlap / HANDOFF_TIME, 0.0, 0.9))
	var on := smoothstep(0.0, span, _load_k)
	var off := smoothstep(1.0 - span, 1.0, _load_k)
	# It comes in flat from the left and closes as it arrives; leaving, opens, then peels away.
	var arrive := smoothstep(0.0, 1.0 - L_CLOSE * 0.5, on)
	var closed := smoothstep(1.0 - L_CLOSE, 1.0, on)
	_left_pivot.position = transform.basis.inverse() * (L_FROM * (1.0 - arrive))
	_close_left(closed)
	var fl := sin(_flick * PI)
	left_hand.thumb_pose((_l_thumb[0] as Vector3).lerp(_l_thumb_turn[0], fl), lerpf(_l_thumb[1], _l_thumb_turn[1], fl) * closed,
			lerpf(_l_thumb[2], _l_thumb_turn[2], fl) * closed)
	# The gun's attitude (#1566): its muzzle up while the rod works (or a spent case waits at the gate),
	# down a little while rounds go in, blended over `_tip_time`; level again shut.
	var tip_to := 0.0
	if state.gate_open:
		var c: int = state.chambers[state.under_hammer]
		var spent := c == RevolverState.Chamber.SPENT or c == RevolverState.Chamber.DUD
		tip_to = _load_tip.x if _eject > 0.0 or (spent and _push <= 0.0) else _load_tip.y
	_tip = lerpf(_tip, tip_to, 1.0 - exp(-delta * 3.0 / maxf(_tip_time, 0.01)))
	# The ejector's stroke: the hand out to the rod's head, the rod pushed back, let go, the hand back.
	var u := 1.0 - _eject if _eject > 0.0 else 1.0
	var reach := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.7, 1.0, u))
	var rod_was := _ejector
	_ejector = smoothstep(0.25, 0.55, u) * (1.0 - smoothstep(0.6, 0.8, u))
	if rod_was < 0.5 and _ejector >= 0.5:
		_nudge(Vector3(-_nod_rate(_load_nod.x), 0.0, 0.0), Vector3.ZERO)   # the rod pushed: a nod
	# The push carries hand and round forward into the gate.
	var push := smoothstep(PUSH_FROM, PUSH_HOME, ui) if _push > 0.0 else 0.0
	_load_pivot.position = model.gate_point.position + Vector3(0.0, 0.0, ROUND_BACK * (1.0 - push))
	# The right hand: its pinch on the round's base at the gate, or on the rod's head.
	var at_gate: Vector3 = model.transform * (_load_pivot.position + (_r_load[0] as Vector3))
	var rod: Node3D = model.parts.get("Ejector")
	var mb := transform.basis.orthonormalized().inverse() * _r_basis
	# Turned so its pinch lies square across the round (#1572): both pads on the case, not one.
	var axis := (model.transform.basis * Vector3.FORWARD).normalized()
	var line := mb * _r_pinch_line
	var square := line - axis * line.dot(axis)
	if square.length() > 0.001 and line.length() > 0.001:
		mb = Basis(Quaternion(line.normalized(), square.normalized())) * mb
		# And rolled about that line so the round lies across the index's last bone, not along it (the
		# blind critic, #1572: its rim sank into the finger's middle joint); at most PINCH_ROLL degrees.
		var l := square.normalized()
		var d := mb * _r_index_dir
		d -= l * d.dot(l)
		if d.length() > 0.001:
			d = d.normalized()
			var want := l.cross(axis).normalized()
			if d.dot(want) < 0.0:
				want = -want
			var roll := clampf(d.signed_angle_to(want, l), -deg_to_rad(PINCH_ROLL), deg_to_rad(PINCH_ROLL))
			mb = Basis(l, roll) * mb
	var at_rod := at_gate
	if rod and is_inside_tree():
		# The index's pad just in front of the rod's head (the pinch is put where that leaves it).
		at_rod = global_transform.affine_inverse() * (rod.global_transform * ROD_HEAD) \
				+ model.transform.basis * Vector3(0.0, 0.0, -ROD_PAD) - _rod_turn * mb * (_r_rod_tip - _r_pinch)
	if _eject > 0.0 or not state.gate_open:
		_park = move_toward(_park, 0.0, delta / PARK_TIME)
	elif _push > 0.0:
		_park = minf(_park, 1.0 - smoothstep(0.0, PUSH_FROM, ui))
	else:
		_park = move_toward(_park, 1.0, delta / PARK_TIME)
	var back: Vector3 = transform.basis.orthonormalized().inverse() * ((_r_load[1] as Vector3).normalized() * PARK_BACK + _park_side)
	var pinch_at := at_gate.lerp(at_rod, reach) + back * _park_ease(_park)
	# On the rod the index straightens and the hand turns about its tip (ROD_INDEX, ROD_TURN).
	var grip := _r_load_grip
	var hb := mb
	if reach > 0.0:
		grip = _r_load_grip.duplicate()
		grip["index"] = lerpf(float(_r_load_grip["index"]), _rod_index, reach)
		hb = Basis.IDENTITY.slerp(_rod_turn, reach) * mb
	hand.set_loading(off, Transform3D(hb, pinch_at - hb * _r_pinch), grip, _r_load_thumb)
	# A round in the fingers when there's one to load: not while the rod's worked (it's in the palm),
	# nor once it's home in its chamber (till the hand's back for the next).
	var any := state.belt > 0 and (state.chambers.has(RevolverState.Chamber.SPENT) \
			or state.chambers.has(RevolverState.Chamber.EMPTY) or state.chambers.has(RevolverState.Chamber.DUD))
	_round.visible = off > 0.9 and reach < 0.05 and (_push > 1.0 - PUSH_HOME or (_push <= 0.0 and any))
	# Drawn back, the round goes with the fingers.
	_round.position = model.transform.basis.inverse() * (back * _park_ease(_park))


## The parked hand's place (0 at the gate .. 1 drawn back): an ease out that springs past its place
## by a little and settles (PARK_SPRING), as a hand that's just let go of a round.
static func _park_ease(p: float) -> float:
	var x := clampf(p, 0.0, 1.0) - 1.0
	return 1.0 + (PARK_SPRING + 1.0) * x * x * x + PARK_SPRING * x * x


## The give's speed (degrees a second) that peaks at `deg`: a damped spring's peak from a push is the
## push over its rate, cut by its damping's overshoot.
static func _nod_rate(deg: float) -> float:
	var z := clampf(GIVE_DAMP, 0.05, 0.95)
	var w := sqrt(1.0 - z * z)
	return deg * GIVE_RATE / exp(-z / w * atan2(w, z))


## The cock's wrist (#1566): its target follows the thumb (the dip on the spur, then more and a roll
## with the hammer back to full cock), held while the thumb's on; a spring follows it, so it settles
## with an overshoot once the thumb's off. Aimed, cut to GIVE_AIMED.
func _step_cock_tilt(delta: float, cock_time: float) -> void:
	var to := Vector2.ZERO
	if _cock_t >= 0.0 and _cock_t < cock_time + COCK_HOLD:
		var on_spur := smoothstep(0.0, COCK_REACH * cock_time, _cock_t)
		var back := clampf(_hammer / maxf(model.notch("full"), 0.01), 0.0, 1.0)
		to = Vector2(lerpf(_cock_tilt_dial.x * on_spur, _cock_tilt_dial.y, back), _cock_tilt_dial.z * back)
		to *= GIVE_AIMED if aiming else 1.0
	var w := _cock_spring.x
	var n := maxi(int(ceil(delta * 120.0)), 1)
	var dt := delta / n
	for i in n:
		_cock_tilt_v += (w * w * (to - _cock_tilt) - 2.0 * _cock_spring.y * w * _cock_tilt_v) * dt
		_cock_tilt += _cock_tilt_v * dt


## Is the reload hurried? Someone's after you (the player's own check, as for sleeping), or you
## fired in the last `hurry_after_shot` seconds. With no player (a test, a lab) it's hurried: the
## tuned times.
func _hurried() -> bool:
	if hurry_forced >= 0:
		return hurry_forced == 1
	if _player == null or _player.sleep == null:
		return true
	return _since_shot < tuning.hurry_after_shot or _player.sleep.hostile_near() != ""


## A push on the hands' give: `rot` degrees a second (pitch up, yaw left, roll), `pos` metres a second.
func _nudge(rot: Vector3, pos: Vector3) -> void:
	var s := GIVE_AIMED if aiming else 1.0
	_give_rot_v += rot * s
	_give_pos_v += pos * s


func _step_give(delta: float) -> void:
	var n := maxi(int(ceil(delta * 120.0)), 1)
	var dt := delta / n
	for i in n:
		_give_rot_v += (-GIVE_RATE * GIVE_RATE * _give_rot - 2.0 * GIVE_DAMP * GIVE_RATE * _give_rot_v) * dt
		_give_rot += _give_rot_v * dt
		_give_pos_v += (-GIVE_RATE * GIVE_RATE * _give_pos - 2.0 * GIVE_DAMP * GIVE_RATE * _give_pos_v) * dt
		_give_pos += _give_pos_v * dt


func _hammer_angle(h: int) -> float:
	match h:
		RevolverState.Hammer.HALF_COCK:
			return model.notch("half")
		RevolverState.Hammer.FULL_COCK:
			return model.notch("full")
	return 0.0


func _apply_pose(drawn_amount: float) -> void:
	var t := smoothstep(0.0, 1.0, tuck)
	# The dead trigger's start: the hand jerks a few millimetres down and back and settles (its place
	# only, never its line: the ball goes by the sway and kick).
	var start := sin(_dead * PI) * DEAD_START
	var pos := draw_arc(HOLSTER_POS, _draw_via, _pose_pos.lerp(TUCK_POS, t), drawn_amount) \
			+ Vector3(0.0, kick.back * 0.2, kick.back) + _body_pos() * drawn_amount + (start + _give_pos) * drawn_amount \
			+ _carry_pos() * (1.0 - t) * drawn_amount
	var held := _pose_rot.lerp(TUCK_ROT, t) + _carry_rot() * (1.0 - t)
	var rot := _holster_rot.lerp(held, smoothstep(DRAW_TURN.x, DRAW_TURN.y, drawn_amount)) \
			+ Vector3(kick.pitch, -kick.yaw, -kick.roll) * (1.0 - t) \
			+ _sway_rotation() * (1.0 - t) * (0.0 if state.gate_open else 1.0) + _give_rot * (1.0 - t) \
			+ Vector3(_tip - _cock_tilt.x, 0.0, -_cock_tilt.y) * (1.0 - t)
	_set_view(pos, rot)


## `from` turned `k` of the way to `to` (both euler degrees), the shortest way round.
static func _turned(from: Vector3, to: Vector3, k: float) -> Vector3:
	var q := Quaternion.from_euler(from * (PI / 180.0)).slerp(Quaternion.from_euler(to * (PI / 180.0)), k)
	return q.get_euler() * (180.0 / PI)


## Where the drawn gun is, `d` of the way out (0 holstered .. 1 drawn): on a quadratic curve from the
## holster through `via` to its pose (#1546): up first, out second; quick out of the leather and slowing
## into the pose (an ease out), so the part you see isn't a pop (the blind critic, round 1).
static func draw_arc(from: Vector3, via: Vector3, to: Vector3, d: float) -> Vector3:
	var e := 1.0 - clampf(d, 0.0, 1.0)
	var s := 1.0 - e * e * e
	return from * ((1.0 - s) * (1.0 - s)) + via * (2.0 * (1.0 - s) * s) + to * (s * s)
