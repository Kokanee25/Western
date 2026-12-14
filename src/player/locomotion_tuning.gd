class_name LocomotionTuning
extends Resource
## The dials of how Harlan's upper body moves under a steady head (#1911, phase 1): the torso that
## carries the shoulders, the arms swinging empty-handed, the gun riding the torso, and how much of the
## body's bob and roll the head keeps. Animation only: speeds, stopping, timing, collision, noise and
## aim are PlayerTuning's and the game's, untouched. Edit config/locomotion.tres, not code.
## PlayerMotion.steps is the clock everything here keeps time by (a footfall each whole step).

const PATH := "res://config/locomotion.tres"

static var _loaded: LocomotionTuning


## The file's dials (the defaults below if it's missing).
static func current() -> LocomotionTuning:
	if _loaded == null:
		_loaded = load(PATH) as LocomotionTuning if ResourceLoader.exists(PATH) else null
		if _loaded == null:
			_loaded = LocomotionTuning.new()
	return _loaded


@export_group("Steady head")
## How much of the body's stride the head keeps (0: the head rides level, the body moves under it;
## 1: the head goes with the body, as before #1911): up and down, side to side, and the roll.
## What the head doesn't keep shows in the hands and the gun instead. The comfort setting `view_bob`
## still scales what's kept.
@export_range(0.0, 1.0) var head_keeps_bob := 0.75
@export_range(0.0, 1.0) var head_keeps_side := 0.5
@export_range(0.0, 1.0) var head_keeps_roll := 0.35
## The horizon's limit at a straight run (degrees of roll either way): a test holds the head to it.
@export var horizon_limit := 0.3

@export_group("Torso")
## Shoulders turning against the stride, the right forward as the left foot goes forward (degrees each
## way: at a walk, at a full run).
@export var twist_walk := 2.0
@export var twist_run := 5.0
## The chest's weight over the planted foot, side to side once a stride (m each way at a full run).
@export var weight_shift := 0.012
## The chest dropping as each foot takes the weight (m/s kicked onto its spring, at a full run), and
## that spring (Hz, damping): softer and slower than the head's.
@export var footfall_sink := 0.09
@export var chest_hz := 3.0
@export var chest_damping := 0.55
## Leaning into a push off and rising back against a stop (degrees per m/s², the most), its spring:
## under-damped a touch, so a hard stop rocks the shoulders back once and settles.
@export var lean_per_accel := 0.9
@export var lean_max := 6.0
@export var lean_hz := 1.6
@export var lean_damping := 0.55
## The torso lagging a turn of the view: degrees of twist per 100°/s of turn, and the most.
@export var turn_lag := 1.5
@export var turn_lag_max := 4.0
## The twist's spring: the shoulders answer the stride a beat after the hips (Hz, damping).
@export var twist_hz := 3.2
@export var twist_damping := 0.6
## Half the width between the shoulders (m): how far a degree of twist moves a shoulder forward.
@export var shoulder_half_width := 0.2

@export_group("Arms, empty-handed")
## How far each fist swings forward and back from where it hangs (m at a full run), how far it rises at
## the front (m), and how far it comes in towards the middle near the front (m).
@export var swing_reach := 0.13
@export var swing_rise := 0.12
@export var swing_inward := 0.025
## The elbow bending as the fist comes forward (the fist drawn this far back towards the shoulder at
## the front of the swing, m): a straighter arm behind, a bent one in front.
@export var elbow_flex := 0.05
## The fist's height peak trails its forward travel by this long (s); the wrist trails the forearm on a
## spring this quick (Hz) and loose (damping), turning this far (degrees) at the ends of the swing.
@export var rise_delay := 0.04
@export var wrist_hz := 6.0
@export var wrist_damping := 0.5
@export var wrist_deg := 14.0
## The forearm's pitch through the swing (degrees each way).
@export var swing_deg := 18.0
## The arm's spring (Hz, damping): how it follows the shoulder.
@export var arm_hz := 5.0
@export var arm_damping := 0.55
## The left arm is the lesser: its swing this share smaller and this share of a stride late (one
## stride = two steps), so the two aren't mirror images.
@export var left_reach_less := 0.12
@export var left_phase_late := 0.035
## The ends of the swing linger: 0 a plain sine, 1 a long hang at each end.
@export_range(0.0, 1.0) var swing_ease := 0.35
## After a stop: how long (s) the swing takes to die away, and how long the last fist stays in sight
## after you've slowed out of a run (s), easing down.
@export var settle_s := 0.6
@export var linger_s := 0.2
## How fast the arms come into sight as you speed up (share a second).
@export var show_rate := 3.0

@export_group("A gun in your hands")
## The torso's movement under the steady head carried to the gun (1 = all of it), and the twist's turn
## of the gun (degrees of yaw per degree of twist: it goes on the shot's line, never faked).
@export var gun_rides_torso := 0.6
@export var gun_twist := 0.15
## The Colt in one hand at a walk and a run: its stride pitch as one wave a stride (share of the
## carry's swing) with a small accent on each step (share), in place of a bounce on every step.
@export var pistol_wave := 0.22
@export var pistol_accent := 0.12
