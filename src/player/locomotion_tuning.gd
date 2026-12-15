class_name LocomotionTuning
extends Resource
## The dials of how Harlan's upper body moves under a steady head (#1911, phase 1): the torso that
## carries the shoulders, the arms swinging empty-handed, the gun riding the torso, and how much of the
## body's bob and roll the head keeps; and since #1927 (docs/briefs/locomotion.md) the gait's clock, the
## head's contact path, a stop's inertia, the steps on stairs and the arms' visibility by pace. Speeds and
## the momentum's rates are PlayerTuning's. Edit config/locomotion.tres, not code.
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

@export_group("Gait (layers 2-5, #1927)")
## Setting off from still, the first foot comes down this share of a step on (a short first step).
@export_range(0.0, 0.95) var first_step := 0.5
## Stopping, the step you were in finishes (the trailing foot set down) at this many steps a second;
## barely begun (under this share of a step) it's taken back instead, with no footfall.
@export var settle_rate := 3.0
@export_range(0.0, 0.9) var settle_back := 0.2
## How long (s) the gait's strength takes to die away after the pace drops: the last step plays out.
@export var gait_fade_s := 0.25
## A stop from faster than this (m/s) ends on a plant: a harder dip and a heavier footfall. The pace a
## stop braked from is the fastest you were lately, falling off this many m/s a second.
@export var plant_from := 3.6
@export var plant_dip := 1.0
@export var brake_memory := 3.0
## Slowing faster than this (m/s²) is braking: the next foot down is the plant.
@export var plant_brake := 4.0
## The head's path over a step (shares of a step after the footfall): walking lowest just after the heel
## strikes and highest over the planted foot; running lowest mid-stance and highest in flight.
@export_range(0.0, 1.0) var walk_low := 0.06
@export_range(0.0, 1.0) var walk_high := 0.56
@export_range(0.0, 1.0) var run_low := 0.24
@export_range(0.0, 1.0) var run_high := 0.72
## The side shift over the planted foot at a full run, a share of the walk's (the feet land nearer the line).
@export var run_side := 0.8
## A stop carries the head on, a push off leaves it back (m per m/s² of the change, the most), on a
## spring (Hz, damping); a stop nods the head (degrees per m/s² of braking; a push off's pitch is
## PlayerTuning's accel_tilt).
@export var surge := 0.003
@export var surge_max := 0.035
@export var surge_hz := 2.2
@export var surge_damping := 0.6
## A push off leaves the head back only this share as much (the body leans into it); a stop's carry
## is half at a walk, all of it from a run.
@export var surge_push := 0.2
@export var brake_nod := 0.08
## Stairs and slopes: from this rise over the way (m/m) the steps shorten, to `stair_step` (m: two
## treads) at `grade_full`, never quicker than `max_cadence` steps a second.
@export var grade_from := 0.12
@export var grade_full := 0.5
@export var stair_step := 0.55
@export var max_cadence := 3.6

@export_group("Weight (#1936)")
## A foot taking the weight: the head's drop on contact is this many times the step's thud (PlayerTuning
## step_thud), on its own spring this share as quick as the landing's (lower: a longer compression) and
## this much more damped (a gentler recovery, no rebound). The peak-to-peak bob is unchanged.
@export var thud_mult := 1.3
@export var foot_hz_mult := 0.8
@export var foot_damping_add := 0.15
## Setting off: the weight goes forward onto the front foot (the head drops this much, m/s kicked, and
## pitches down a touch more: degrees per m/s of the push's pace) as the first step goes.
@export var push_dip := 0.15
## Easing to a stop: the last foot down takes the weight (m/s kicked, by the pace you braked from).
@export var stop_dip := 0.8
## A reversal or a strafe change carries the head on the old way (m per m/s² of the change, the most),
## on the surge's spring.
@export var lateral_carry := 0.0012
@export var lateral_max := 0.014
## Stepping up (a boardwalk's edge): the eyes' drop on the lift as the body takes the weight (m/s kicked
## per m risen) and a slope's change gives the view a nod (degrees kicked per unit of grade change).
@export var step_up_dip := 4.0
@export var slope_nod := 14.0

@export_group("Round 4 experiments (#1961; 0 and 1 keep round 3)")
## The left and right foot land a little differently, deterministically: the right this share heavier, the
## left this share lighter (0: alike).
@export var foot_asym := 0.0
## Stairs and slopes (past `grade_from`): each step's contact is this many times a flat step's (1: as flat),
## a descent's firmer again by `stair_down_mult`, and the head's bob over each step this much more (the climb's rhythm).
@export var stair_thud := 1.0
@export var stair_down_mult := 1.0
@export var stair_bob := 0.0

@export_group("Paces")
## The jog (no key of its own: the band between the walk and the run, docs/briefs/locomotion.md): the
## pace it's centred on (m/s), for the dials that go by walk, jog and sprint.
@export var jog_speed := 4.2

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
@export var left_reach_less := 0.2
@export var left_phase_late := 0.05
## The ends of the swing linger: 0 a plain sine, 1 a long hang at each end.
@export_range(0.0, 1.0) var swing_ease := 0.35
## After a stop: how long (s) the swing takes to die away, and how long the last fist stays in sight
## after you've slowed out of a run (s), easing down.
@export var settle_s := 0.6
@export var linger_s := 0.2
## How fast the arms come into sight as you speed up (share a second).
@export var show_rate := 3.0
## How much of the empty arms shows (0 hidden .. 1 in full) at a walk, a jog and a sprint (#1927: they're
## optional; film A has all three at 0); between the paces it goes by speed.
@export_range(0.0, 1.0) var arms_walk := 0.0
@export_range(0.0, 1.0) var arms_jog := 0.45
@export_range(0.0, 1.0) var arms_sprint := 1.0


## How much of the arms shows at this speed (m/s), by the three dials.
func arms_at(t: PlayerTuning, speed: float) -> float:
	var walk := maxf(t.walk_speed, 0.01)
	if speed <= walk:
		return arms_walk * smoothstep(0.0, 1.0, speed / walk)
	if speed <= jog_speed:
		return lerpf(arms_walk, arms_jog, inverse_lerp(walk, jog_speed, speed))
	return lerpf(arms_jog, arms_sprint, clampf(inverse_lerp(jog_speed, t.run_speed, speed), 0.0, 1.0))

@export_group("Arms, the sprint's refinement (#1936)")
## The forearm rolls through the stride (degrees each way, a quarter stride behind the swing), the elbow
## stands out this far behind (m), the fist swings on an arc from the shoulder (m it rises towards either
## end), and each fist's reach wanders by this share over a few strides (never the same twice, never
## mirrored).
@export var wrist_roll := 16.0
@export var elbow_out := 0.03
@export var swing_arc := 0.025
@export var swing_vary := 0.15
## The fingers: loosely curled (degrees at the knuckle, index to little; the fist opens this much at the
## front of the swing and closes this much at the back), the index lead, per hand.
@export var curl_index := 48.0
@export var curl_middle := 62.0
@export var curl_ring := 72.0
@export var curl_little := 82.0
@export var curl_open := 9.0
@export var curl_close := 5.0

@export_group("A gun in your hands")
## The torso's movement under the steady head carried to the gun (1 = all of it), and the twist's turn
## of the gun (degrees of yaw per degree of twist: it goes on the shot's line, never faked).
@export var gun_rides_torso := 0.6
@export var gun_twist := 0.15
## The Colt in one hand at a walk and a run: its stride pitch as one wave a stride (share of the
## carry's swing) with a small accent on each step (share), in place of a bounce on every step.
@export var pistol_wave := 0.22
@export var pistol_accent := 0.12
