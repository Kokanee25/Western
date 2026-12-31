class_name HumanBody
extends Node3D
## A person's body in the world: segments built from the anatomy (config/anatomy.json), each a
## hitbox with its own low-poly, pixel-textured mesh, hands finger by finger (three bones each),
## layered clothes, and the Physiology underneath. Bullets trace through the hidden anatomy
## (`take_bullet`); wounds are painted where they went in and out and the blood spreads as he
## bleeds. When he can't stand he goes limp into a physics ragdoll; fingers and dropped guns
## fall as their own rigid bodies.
## Rest pose: facing -Z, feet at the origin, his right is +X. Keep the node unscaled.

signal hit(info: Dictionary)
signal fell(conscious: bool)
signal died(cause: StringName)
## A landing from height that counted (issue #759): `last_fall`'s {kind, speed, joules, blows, harm}.
signal fell_from(fall: Dictionary)

## Joint rotations per pose (degrees). A hanging limb swings forward with +X; the trunk and head
## lean back with +X (forward with -X). The rig drops so the lower foot stays on the ground.
## `clavicle_r`/`clavicle_l` (not joints: the deform rig's, DeformRig): the pose's own shoulder lift
## over what the arms drive, [rise, forward, unused] degrees.
const POSES := {
	&"stand": {&"upper_arm_r": Vector3(0, 0, 7), &"upper_arm_l": Vector3(0, 0, -7),
			&"forearm_r": Vector3(12, 0, 0), &"forearm_l": Vector3(12, 0, 0)},
	# Stood at a graveside (Funeral, #868): his head bowed, his hands together before him.
	&"mourn": {&"upper_arm_r": Vector3(6, 0, -6), &"upper_arm_l": Vector3(6, 0, 6),
			&"forearm_r": Vector3(26, 38, 0), &"forearm_l": Vector3(26, -38, 0),
			&"chest": Vector3(-4, 0, 0), &"head": Vector3(-18, 0, 0)},
	&"aim": {&"upper_arm_r": Vector3(84, 10, 0), &"forearm_r": Vector3(4, 0, 0),
			&"upper_arm_l": Vector3(0, 0, -7), &"forearm_l": Vector3(12, 0, 0), &"chest": Vector3(0, 8, 0)},
	# Giving up (#694, Sean): upper arms out at shoulder height a little forward of his sides,
	# elbows bent ~100 degrees, hands at head height with the palms to you, chest and head a touch
	# back. Each arm's three turns solved from those directions (the upper arm's YXZ turn so the
	# elbow's hinge lies across the arm and forearm; the forearm a pure bend; the palm turned at the
	# wrist, the hand bent back a little). He gets there by HANDS_UP_KEYS, not a blend.
	&"hands_up": {&"upper_arm_r": Vector3(80, 22, 90), &"forearm_r": Vector3(98, 0, 0), &"hand_r": Vector3(0, 19, 15),
			&"upper_arm_l": Vector3(80, -22, -90), &"forearm_l": Vector3(98, 0, 0), &"hand_l": Vector3(0, -19, -15),
			&"chest": Vector3(4, 0, 0), &"head": Vector3(6, 0, 0),
			# The shoulders up a little more than the raised arms alone take them (#696; Sean, #692:
			# "clavicles lifted a little"): [rise, forward] degrees over DeformRig's drive.
			&"clavicle_r": Vector3(5, 0, 0), &"clavicle_l": Vector3(5, 0, 0)},
	# Under arrest: hands bound behind his back, head down a little.
	&"hands_bound": {&"upper_arm_r": Vector3(-35, 0, 0), &"forearm_r": Vector3(40, 40, 0),
			&"upper_arm_l": Vector3(-35, 0, 0), &"forearm_l": Vector3(40, -40, 0), &"head": Vector3(-6, 0, 0)},
	&"clutch": {&"upper_arm_r": Vector3(18, 0, -16), &"forearm_r": Vector3(100, 0, 0),
			&"upper_arm_l": Vector3(18, 0, 16), &"forearm_l": Vector3(100, 0, 0),
			&"chest": Vector3(-18, 0, 0), &"head": Vector3(-10, 0, 0)},
	# Watching someone: square on, gun hand hanging by the holster.
	&"wary": {&"upper_arm_r": Vector3(-4, 0, 14), &"forearm_r": Vector3(18, 0, 0),
			&"upper_arm_l": Vector3(0, 0, -9), &"forearm_l": Vector3(14, 0, 0), &"chest": Vector3(0, -6, 0)},
	# Down on his heels behind something low, gun held ready.
	&"crouch": {&"thigh_r": Vector3(95, 0, 8), &"thigh_l": Vector3(95, 0, -8), &"shin_r": Vector3(-125, 0, 0),
			&"shin_l": Vector3(-125, 0, 0), &"foot_r": Vector3(30, 0, 0), &"foot_l": Vector3(30, 0, 0),
			&"abdomen": Vector3(-10, 0, 0), &"chest": Vector3(-15, 0, 0), &"head": Vector3(15, 0, 0),
			&"upper_arm_r": Vector3(30, 0, 4), &"forearm_r": Vector3(60, 0, 0),
			&"upper_arm_l": Vector3(22, 0, 14), &"forearm_l": Vector3(95, 0, 0)},
	# Crouched and shooting over it.
	&"crouch_aim": {&"thigh_r": Vector3(95, 0, 8), &"thigh_l": Vector3(95, 0, -8), &"shin_r": Vector3(-125, 0, 0),
			&"shin_l": Vector3(-125, 0, 0), &"foot_r": Vector3(30, 0, 0), &"foot_l": Vector3(30, 0, 0),
			&"chest": Vector3(-4, 8, 0), &"head": Vector3(4, 0, 0),
			&"upper_arm_r": Vector3(84, 10, 0), &"forearm_r": Vector3(4, 0, 0),
			&"upper_arm_l": Vector3(20, 0, 12), &"forearm_l": Vector3(95, 0, 0)},
	# Hunched right down, head in: rounds cracking over.
	&"duck": {&"thigh_r": Vector3(105, 0, 10), &"thigh_l": Vector3(105, 0, -10), &"shin_r": Vector3(-140, 0, 0),
			&"shin_l": Vector3(-140, 0, 0), &"foot_r": Vector3(35, 0, 0), &"foot_l": Vector3(35, 0, 0),
			&"abdomen": Vector3(-20, 0, 0), &"chest": Vector3(-30, 0, 0), &"head": Vector3(-5, 0, 0),
			&"upper_arm_r": Vector3(35, 0, -10), &"forearm_r": Vector3(100, 0, 0),
			&"upper_arm_l": Vector3(35, 0, 14), &"forearm_l": Vector3(105, 0, 0)},
	# Hit and still up (OutlawBrain's wince): hunched over it, head down to it, the gun arm let down.
	&"wince": {&"abdomen": Vector3(-10, 0, 0), &"chest": Vector3(-16, 0, 0), &"head": Vector3(-22, 0, 0),
			&"upper_arm_r": Vector3(16, 0, -6), &"forearm_r": Vector3(45, 0, 0),
			&"upper_arm_l": Vector3(12, 0, 10), &"forearm_l": Vector3(70, 0, 0)},
	# Crouched, pressing on a wound.
	&"tend": {&"thigh_r": Vector3(95, 0, 8), &"thigh_l": Vector3(95, 0, -8), &"shin_r": Vector3(-125, 0, 0),
			&"shin_l": Vector3(-125, 0, 0), &"foot_r": Vector3(30, 0, 0), &"foot_l": Vector3(30, 0, 0),
			&"abdomen": Vector3(-15, 0, 0), &"chest": Vector3(-25, 0, 0), &"head": Vector3(-15, 0, 0),
			&"upper_arm_r": Vector3(30, 0, -18), &"forearm_r": Vector3(100, 0, 0),
			&"upper_arm_l": Vector3(30, 0, 18), &"forearm_l": Vector3(100, 0, 0)},
	# Cowering: hunched, arms over his head.
	&"cower": {&"thigh_r": Vector3(40, 0, 6), &"thigh_l": Vector3(40, 0, -6), &"shin_r": Vector3(-70, 0, 0),
			&"shin_l": Vector3(-70, 0, 0), &"abdomen": Vector3(-15, 0, 0), &"chest": Vector3(-25, 0, 0),
			&"head": Vector3(-20, 0, 0), &"upper_arm_r": Vector3(140, 0, -30), &"forearm_r": Vector3(110, 0, 0),
			&"upper_arm_l": Vector3(140, 0, 30), &"forearm_l": Vector3(110, 0, 0)},
	# Sat at a table: knees bent square, leaning in on his forearms (the rig drops till his feet
	# are on the floor, so the chair takes his weight).
	&"sit": {&"thigh_r": Vector3(88, 0, 6), &"thigh_l": Vector3(84, 0, -8), &"shin_r": Vector3(-82, 0, 0),
			&"shin_l": Vector3(-92, 0, 0), &"foot_r": Vector3(-4, 0, 0), &"foot_l": Vector3(2, 0, 0),
			&"abdomen": Vector3(-8, 0, 0), &"chest": Vector3(-12, 0, 0), &"head": Vector3(6, 0, 0),
			&"upper_arm_r": Vector3(40, 0, -4), &"forearm_r": Vector3(80, 0, 0),
			&"upper_arm_l": Vector3(34, -20, 16), &"forearm_l": Vector3(88, 0, 0)},
	# A kick: his right leg swung forward and low (a chair's legs, a man on the floor), the sole first,
	# his left knee soft under him, leaning back off it, his arms out a little for his balance.
	&"kick": {&"thigh_r": Vector3(55, 0, 0), &"shin_r": Vector3(-14, 0, 0), &"foot_r": Vector3(-22, 0, 0),
			&"thigh_l": Vector3(8, 0, 0), &"shin_l": Vector3(-12, 0, 0), &"abdomen": Vector3(6, 0, 0),
			&"chest": Vector3(4, 0, 0), &"upper_arm_r": Vector3(-10, 0, 24), &"upper_arm_l": Vector3(10, 0, -28),
			&"forearm_r": Vector3(20, 0, 0), &"forearm_l": Vector3(20, 0, 0)},
	# Sat back in his chair: shoulders back against its back, head level, hands in his lap (Sean,
	# 2026-10-21: his weight over the back of the seat, so when the chair's back legs go he goes
	# over with it).
	&"sit_back": {&"thigh_r": Vector3(88, 0, 6), &"thigh_l": Vector3(84, 0, -8), &"shin_r": Vector3(-82, 0, 0),
			&"shin_l": Vector3(-92, 0, 0), &"foot_r": Vector3(-4, 0, 0), &"foot_l": Vector3(2, 0, 0),
			&"abdomen": Vector3(6, 0, 0), &"chest": Vector3(12, 0, 0), &"neck": Vector3(-6, 0, 0),
			&"head": Vector3(-8, 0, 0),
			&"upper_arm_r": Vector3(24, 0, -6), &"forearm_r": Vector3(62, 0, 0),
			&"upper_arm_l": Vector3(24, 0, 6), &"forearm_l": Vector3(62, 0, 0)},
	# Leaning in over the table on his forearms, shoulders hunched, head up to look at you (the
	# painting's man).
	&"sit_lean": {&"thigh_r": Vector3(88, 0, 6), &"thigh_l": Vector3(84, 0, -8), &"shin_r": Vector3(-82, 0, 0),
			&"shin_l": Vector3(-92, 0, 0), &"foot_r": Vector3(-4, 0, 0), &"foot_l": Vector3(2, 0, 0),
			&"abdomen": Vector3(-16, 0, 0), &"chest": Vector3(-20, 0, 0), &"neck": Vector3(10, 0, 0),
			&"head": Vector3(14, 0, 0),
			&"upper_arm_r": Vector3(88, 6, 18), &"forearm_r": Vector3(98, 86, 0), &"hand_r": Vector3(-12, 0, 12),
			&"upper_arm_l": Vector3(40, 0, -8), &"forearm_l": Vector3(60, 0, 0)},
	# Arms out at someone: a shove, a grab at his collar.
	&"shove": {&"upper_arm_r": Vector3(80, 0, -6), &"forearm_r": Vector3(10, 0, 0),
			&"upper_arm_l": Vector3(80, 0, 6), &"forearm_l": Vector3(10, 0, 0), &"chest": Vector3(-8, 0, 0)},
	# On his belly (the rig is laid flat): arms forward, head up.
	&"prone": {&"upper_arm_r": Vector3(150, 0, 12), &"forearm_r": Vector3(25, 0, 0),
			&"upper_arm_l": Vector3(150, 0, -12), &"forearm_l": Vector3(25, 0, 0), &"head": Vector3(55, 0, 0)},
	# On his back in a bed (No Law's dying sheriff on the doctor's cot, #796): the rig laid face up,
	# his head toward his own +z (put him with his feet at the bed's foot, facing along it to its
	# foot), arms down by his sides, his head a little up on the pillow. His arms a little back and out
	# (forward is up, lying): they rest on the mattress beside him (#1872: forward and bent at the
	# elbow, his hands stood a hand and a half off it).
	&"on_back": {&"upper_arm_r": Vector3(-14, 0, 8), &"forearm_r": Vector3(8, 0, 0),
			&"upper_arm_l": Vector3(-14, 0, -8), &"forearm_l": Vector3(8, 0, 0), &"neck": Vector3(-16, 0, 0),
			&"head": Vector3(-12, 0, 0)},
	&"lie": {&"upper_arm_r": Vector3(165, 0, 20), &"forearm_r": Vector3(60, 0, 0),
			&"upper_arm_l": Vector3(165, 0, -20), &"forearm_l": Vector3(60, 0, 0), &"head": Vector3(20, 0, 0)},
	# Bent over, walking backwards, both hands down on a man's collar, dragging him.
	&"drag": {&"abdomen": Vector3(-15, 0, 0), &"chest": Vector3(-30, 0, 0), &"head": Vector3(20, 0, 0),
			&"upper_arm_r": Vector3(60, 0, 8), &"forearm_r": Vector3(10, 0, 0),
			&"upper_arm_l": Vector3(60, 0, -8), &"forearm_l": Vector3(10, 0, 0),
			&"thigh_r": Vector3(25, 0, 4), &"thigh_l": Vector3(25, 0, -4), &"shin_r": Vector3(-35, 0, 0),
			&"shin_l": Vector3(-35, 0, 0)},
	&"prone_aim": {&"upper_arm_r": Vector3(172, 0, 4), &"forearm_r": Vector3(0, 0, 0),
			&"upper_arm_l": Vector3(140, 0, -25), &"forearm_l": Vector3(45, 0, 0), &"head": Vector3(60, 0, 0)},
	# Getting up (`get_up`; the rig is turned as each stage has it). On his back, arms by his sides:
	&"lie_back": {&"upper_arm_r": Vector3(0, 0, 14), &"upper_arm_l": Vector3(0, 0, -14),
			&"forearm_r": Vector3(10, 0, 0), &"forearm_l": Vector3(10, 0, 0)},
	# ... sat up on the ground, legs out and knees up a little, leaning on his hands behind him:
	&"sit_ground": {&"thigh_r": Vector3(80, 0, 6), &"thigh_l": Vector3(80, 0, -6), &"shin_r": Vector3(-35, 0, 0),
			&"shin_l": Vector3(-25, 0, 0), &"abdomen": Vector3(-8, 0, 0), &"chest": Vector3(-6, 0, 0),
			&"upper_arm_r": Vector3(-42, 0, 14), &"upper_arm_l": Vector3(-42, 0, -14),
			&"forearm_r": Vector3(0, 0, 0), &"forearm_l": Vector3(0, 0, 0)},
	# ... or face down, pushed up onto his hands and knees (the rig face-down: the thighs and arms
	# hang straight down from him, the shins lie back along the ground, his head comes up):
	# ... still sitting, his left leg drawn in under him and the right knee up, a hand behind him:
	&"sit_tuck": {&"thigh_r": Vector3(85, 0, 10), &"thigh_l": Vector3(70, 0, -25), &"shin_r": Vector3(-110, 0, 0),
			&"shin_l": Vector3(-145, 0, 0), &"foot_r": Vector3(25, 0, 0), &"foot_l": Vector3(-30, 0, 0),
			&"abdomen": Vector3(-14, 0, 0), &"chest": Vector3(-10, 0, 0),
			&"upper_arm_r": Vector3(-30, 0, 20), &"upper_arm_l": Vector3(20, 0, -20),
			&"forearm_r": Vector3(0, 0, 0), &"forearm_l": Vector3(20, 0, 0)},
	# ... up on his knees (thighs upright, shins back along the ground), a hand out on the ground:
	&"kneel": {&"thigh_r": Vector3(5, 0, 12), &"thigh_l": Vector3(5, 0, -12), &"shin_r": Vector3(-95, 0, 0),
			&"shin_l": Vector3(-95, 0, 0), &"foot_r": Vector3(-50, 0, 0), &"foot_l": Vector3(-50, 0, 0),
			&"abdomen": Vector3(-15, 0, 0), &"chest": Vector3(-10, 0, 0), &"head": Vector3(10, 0, 0),
			&"upper_arm_r": Vector3(40, 0, 12), &"upper_arm_l": Vector3(30, 0, -10),
			&"forearm_r": Vector3(10, 0, 0), &"forearm_l": Vector3(20, 0, 0)},
	# ... his right foot brought up under him, the left knee still down, his hand on his knee:
	&"kneel_up": {&"thigh_r": Vector3(80, 0, 8), &"thigh_l": Vector3(0, 0, -6), &"shin_r": Vector3(-85, 0, 0),
			&"shin_l": Vector3(-95, 0, 0), &"foot_r": Vector3(5, 0, 0), &"foot_l": Vector3(-50, 0, 0),
			&"abdomen": Vector3(-18, 0, 0), &"chest": Vector3(-12, 0, 0), &"head": Vector3(12, 0, 0),
			&"upper_arm_r": Vector3(40, 0, 6), &"upper_arm_l": Vector3(20, 0, -10),
			&"forearm_r": Vector3(30, 0, 0), &"forearm_l": Vector3(20, 0, 0)},
	# ... then up off his heels, bent over with his hands on his knees, before he straightens:
	&"hands_knees": {&"thigh_r": Vector3(50, 0, 6), &"thigh_l": Vector3(50, 0, -6), &"shin_r": Vector3(-55, 0, 0),
			&"shin_l": Vector3(-55, 0, 0), &"foot_r": Vector3(8, 0, 0), &"foot_l": Vector3(8, 0, 0),
			&"abdomen": Vector3(-25, 0, 0), &"chest": Vector3(-20, 0, 0), &"head": Vector3(25, 0, 0),
			&"upper_arm_r": Vector3(45, 0, 10), &"upper_arm_l": Vector3(45, 0, -10),
			&"forearm_r": Vector3(15, 0, 0), &"forearm_l": Vector3(15, 0, 0)},
	&"all_fours": {&"thigh_r": Vector3(90, 0, 12), &"thigh_l": Vector3(90, 0, -12), &"shin_r": Vector3(-90, 0, 0),
			&"shin_l": Vector3(-90, 0, 0), &"foot_r": Vector3(-40, 0, 0), &"foot_l": Vector3(-40, 0, 0),
			&"upper_arm_r": Vector3(90, 0, 6), &"upper_arm_l": Vector3(90, 0, -6),
			&"forearm_r": Vector3(5, 0, 0), &"forearm_l": Vector3(5, 0, 0), &"neck": Vector3(20, 0, 0),
			&"head": Vector3(15, 0, 0)},
	# Bladed behind a narrow post, the gun across his body (issue #531): each man's own, worked out
	# from his dials (PostPose, `take_post`), in `post_pose`; this entry only names it.
	&"post": {},
}
## How his hands come up (#694, Sean: "forward and out together, elbows bending early, hands
## leading; quick, with a small overshoot and settle; not one joint turning in a flat plane"):
## [seconds, the arms' turns] from wherever they were, each joint slerped key to key, then the
## pose's own turns (POSES hands_up) at HANDS_UP_TIME. Keys solved as the pose was: early, forearms
## already bent and up in front; mid, upper arms forward and out halfway, hands at his chin;
## over, a little higher and wider than the pose. Time runs on an ease-out to the overshoot.
const HANDS_UP_KEYS := [
	[0.11, {&"upper_arm_r": Vector3(19, 0, 7), &"forearm_r": Vector3(88, 0, 0), &"hand_r": Vector3(0, -7, 0),
			&"upper_arm_l": Vector3(19, 0, -7), &"forearm_l": Vector3(88, 0, 0), &"hand_l": Vector3(0, 7, 0)}],
	[0.24, {&"upper_arm_r": Vector3(42, -8, 25), &"forearm_r": Vector3(107, 0, 0), &"hand_r": Vector3(0, 33, 5),
			&"upper_arm_l": Vector3(42, 8, -25), &"forearm_l": Vector3(107, 0, 0), &"hand_l": Vector3(0, -33, -5)}],
	[0.40, {&"upper_arm_r": Vector3(81, 90, 163), &"forearm_r": Vector3(86, 0, 0), &"hand_r": Vector3(0, 13, 18),
			&"upper_arm_l": Vector3(81, -90, -163), &"forearm_l": Vector3(86, 0, 0), &"hand_l": Vector3(0, -13, -18)}],
]
## A landing's speed past what his drop gives (m/s): shoved or thrown down off the edge (`_step_fall`).
const FALL_PUSH_SLACK := 3.0
const HANDS_UP_TIME := 0.58
## Letting them down again (any pose after hands_up): the arms slerped to the new pose this long,
## so the down path is the shortest turn, not the Euler numbers' (which swing them out and over).
const HANDS_DOWN_TIME := 0.5
const _HANDS_UP_JOINTS: Array[StringName] = [&"upper_arm_r", &"forearm_r", &"hand_r",
		&"upper_arm_l", &"forearm_l", &"hand_l"]
## Poses lying down (the rig is turned face-down). "lie" is lying flat by choice (behind something
## low), and he can get up again; "prone" is down because his legs have gone.
const PRONE_POSES := [&"prone", &"prone_aim"]

## Cone-twist limits at each segment's joint to its parent: [swing, twist] degrees.
const JOINT_LIMITS := {
	&"abdomen": [20, 12], &"chest": [22, 12], &"neck": [30, 25], &"head": [35, 30],
	&"upper_arm": [80, 40], &"forearm": [70, 10], &"hand": [55, 20],
	&"thigh": [60, 20], &"shin": [70, 5], &"foot": [30, 5],
}
## Cones centred on the joint's anatomical middle rather than the pose he went limp in, [the middle
## as the poses' x (degrees from standing: + is forward for the hip, back for the spine), span]: the
## hip flexes to 120 and extends to 20, the low back bends 38 forward and 14 back, the chest 34 and
## 18 (normal ranges: American Academy of Orthopaedic Surgeons). Centred on his standing pose, his
## hip went 60 back and his spine 42 with it: pushed over backwards on planted feet he arched into
## a bridge on his head and heels (experiments/physics_lab, N_blow_beam_chest, 2026-10-21).
const CONE_CENTRE := {&"thigh": [50.0, 70.0], &"abdomen": [-12.0, 26.0], &"chest": [-8.0, 26.0]}
## segment -> {"centre": the child's direction at the cone's middle, in the parent's frame, "span",
## "turn": the child's turn in the parent there, "axis": its own axis in its frame} (for the lab)
var cone_frames := {}
const FINGERS := ["thumb", "index", "middle", "ring", "little"]
## Each part's share of the body's mass, after the cadaver measurements in D. A. Winter,
## "Biomechanics and Motor Control of Human Movement" (table 4.1, from Dempster 1955); head and neck
## split as de Leva (1996). Weighing the parts by their capsules' volume made the trunk 70% of him
## and a foot 0.8% (real: 50% and 1.45%), and Jolt couldn't hold a 25 kg chest to a third of a
## kilo of hand or a man to a 0.7 kg foot: the feet and head overran their joints on landing.
const MASS_SHARE := {
	&"pelvis": 0.142, &"abdomen": 0.139, &"chest": 0.216, &"neck": 0.012, &"head": 0.069,
	&"upper_arm": 0.028, &"forearm": 0.016, &"hand": 0.006,
	&"thigh": 0.100, &"shin": 0.0465, &"foot": 0.0145,
}

@export var person_id := &"outlaw"
@export var rng_seed := 1
@export var skin_tone := Color(0.72, 0.52, 0.4)
@export var shirt_color := Color(0.66, 0.6, 0.5)
## Alpha 0 = no vest / no coat.
@export var vest_color := Color(0.22, 0.17, 0.13)
@export var coat_color := Color(0.4, 0.33, 0.25, 0.0)
@export var trousers_color := Color(0.3, 0.27, 0.23)
## Alpha 0: no hat.
@export var hat_color := Color(0.18, 0.14, 0.11)
## Alpha 0 = no bandana.
@export var bandana_color := Color(0.55, 0.12, 0.1)
## His bandana pulled up over his nose and mouth (a Studio man's `cloth_bandana_mask`,
## tools/faces/bandana.py), in place of the one at his neck.
@export var masked := false
## The shapes of his model he goes without, when he's cast as a private man (PeopleBodies.cast_dress,
## config/private_cast.json `off`: a beard, a mustache).
var cast_off: Array = []
## A talking face (his model's report has a "facerig") comes alive: FaceLife, his look and his
## expressions. Off where something else drives his face (the face lab's sheets and takes).
@export var face_life := true
## Face and hair: see PeopleArt.face (tone comes from skin_tone).
@export var look := {"hair": Color(0.22, 0.15, 0.09), "moustache": &"walrus", "beard": &"stubble", "age": 0.4, "brows": 0.7}
@export var has_gun := true
## Which generated body he has (assets/people/<id>.glb, from tools/blender/make_people.py); empty
## or missing = the code-lofted BodyMesh.
@export var body_model := &"outlaw"
## Wear the model's painted and baked textures (the painting's man). Off, he wears the code-painted
## cloth in his own colours and his own painted face on the same body: the townsfolk, who are not
## all the one man (docs/ART_REVIEW.md §6).
@export var use_paint := true
## Starts with it in the holster (a man minding his own business); the brain draws it.
@export var start_holstered := true
@export var total_mass := 80.0

var anatomy: Anatomy
var physiology: Physiology
## His place in the people's order (PeopleTick): given the first time he enters the world, kept.
var tick_index := -1
## His own nodes PeopleTick ticks after him, in tree order (his brain, face, senses: add_ticker).
var _tickers: Array[Node] = []
var _tickers_sorted := true
## The tickers as his tick walks them: a copy, made again only when one comes or goes (a copy a
## tick a man was one of the street's allocations, #881), so one that leaves mid-tick is still
## walked past as before.
var _tickers_run: Array[Node] = []
var _tickers_changed := true
## Those of them that say whether he may tick slowly, and whether he's in trouble (PeopleTick's bands).
var _slow_says: Array[Node] = []
var _trouble_says: Array[Node] = []
var _rest_says: Array[Node] = []
var _idle_says: Array[Node] = []
## His tick band (PeopleTick, step 4b): 0 near (every tick), 1 middle, 2 far, by his distance with
## a margin each way; what he's owed of the ticks he was left out of (s), and this tick's delta
## (the tick's own and what he was owed). Woken (`wake`): he ticks next tick whatever his band.
var tick_band := 0
## How often he ticks now (1 every tick, 2, 4: his band, nearer if seen; Senses looks as often).
var tick_every := 1
## His frame of the two or four while the cap has him at every 2nd, or he ticks every 4th (capped, far
## or out of sight; sixty-people step 13, #1694): given when he joins that tier (the frame with the
## fewest men due) and kept while he stays; -1 the rest of the time (he ticks on his `tick_index`).
var tick_phase := -1
var tick_owed := 0.0
var tick_dt := 0.0
var woken := false
## Calm, and not within the near band of anyone in trouble (PeopleTick sets it each tick; false
## with no player or the bands off): his senses look at another calm man every
## `PeopleTickTuning.calm_look_every`th look (Senses; #881).
var tick_calm := false
## What `can_slow` last said for a man slowed and when (`own_ticks`; PeopleTick, #2145).
var slow_said := false
var slow_said_at := -1
## The tier by sight (PeopleTick; sixty-people step 3): the physics tick he was last seen by the
## player, whether he was in the camera's view last tick, and his last line from the camera (clear).
var seen_tick := -1000000
var sight_view := false
var sight_clear := false
var parts := {}  ## segment -> the physics body carrying it (AnimatableBody3D, RigidBody3D when limp)
## Standing, his parts (and hat) out of the tree's moves, placed in the physics when something may meet
## them (PartsSync, #1471): when, and where his chest was.
var parts_parked := false
var parts_placed_tick := -1
var parts_placed_at := Transform3D()
var pivots := {}  ## segment -> joint pivot (while standing)
var visuals := {}  ## segment -> Node3D holding its meshes and decals
var fingers := {}  ## finger id -> knuckle pivot
var finger_bones := {}  ## finger id -> Array[Node3D], knuckle to tip
## Garments, outer to inner: {id, covers: Array[StringName], resistance (J), color, holes: []}.
var garments: Array[Dictionary] = []
## {segment, entry, exit (segment-local or null), lodged, hits, bleeds, garments, stain (Decal)}
var wounds: Array[Dictionary] = []
var limp := false
## A drop under his feet further than this (m) and he falls rather than steps down: further than
## the snap to the ground ever followed.
const DROP_FALLS := 1.0
## Walking, the most he rises in one step (m): a stair's riser and some (walks' treads are 0.2 at most,
## config/valley.json `riser_max`); more is in his way (walk_to).
const STEP_UP_MAX := 0.35


## Risen more than STEP_UP_MAX since `was`, and that far above the ground he last stood level on (back up
## to it is a step: a man sunk in a hollow comes out).
func _climbed(was: Vector3) -> bool:
	return _stood and global_position.y - was.y > STEP_UP_MAX and global_position.y - _level_y > STEP_UP_MAX
## Ground steeper than this (the up of its face: ~50 degrees) he can't walk down, and going on down
## it more than STEEP_DROP (m) below where he last stood level he falls.
const STEEP_UP := 0.64
const STEEP_DROP := 0.5
var _stood := false  # the last snap found ground under him
var _level_y := 0.0  # where he last stood on ground he could walk
## Limp: what he breaks being thrown into timber (a railing).
var _impacts: BodyImpacts
## Seconds left on his feet after a ball that drops him caught him on the move (_knocked): his
## stride carries him on, slowing, as he folds round it, then he goes down. Brains leave him be.
var stumbling := 0.0
var pose := &"stand"
## Staged scenes' touch on top of whatever pose he's in: segment -> extra rotation (degrees, same
## axes as POSES), e.g. {&"head": Vector3(0, 12, -10)} to turn his head to you and tip it.
var pose_offsets := {}
## A line's gestures (#1316, LineGesture): segment -> degrees on top of pose_offsets and whatever his
## chore or bit lays there (added, never written over: a nod over his wiping lean, not instead of it).
var gesture_offsets := {}
## The "post" pose's joints for him (PostPose.make from his dials, `take_post`).
var post_pose := {}
var _post_made := 0
var aim_pitch := 0.0
var held_gun: Node3D
var gun_holstered := false
const DRAW_TIME := 0.5
## Shapes drawn from both sides: single sheets (open garments, the brim, the band, the hair shell,
## whose faces point inward).
const DOUBLE_SIDED := ["vest", "coat", "trousers", "gun_belt", "belt", "bandana", "bandana_mask", "hat_brim", "hat_band", "cravat", "shirt", "hair", "apron"]
## How a painted texture (tools/paint_bake.gd) is shown (body_skin.gdshaderinc): self_lit of it glows
## as painted, light and all; the rest is lit by the scene's lamps × paint_gain (so he still darkens
## in shadow and warms by a fire), wrapped round him (paint_wrap) as the shading is painted in, no
## light making him more than paint_limit × painted (light_steps: how many steps the light takes
## across him, 0 smooth). Tuned in the character lab so he matches the painting under its light.
## A static so the lab can try others.
## The hybrid finish (docs/ART_REVIEW.md §6, tools/paint/finish.py HYBRID): his textures are the
## model's flat-lit painting of him and the scene's light does the shading: nothing self-lit, no
## steps, ambient on, the light not eased off till well past painted. (The old look, tuned to the
## painting's own pixels: self_lit 0.35, paint_gain 4.0, paint_wrap 0.9, paint_limit 1.3,
## light_steps 4, paint_ambient 0.)
static var paint_look := {&"self_lit": 0.0, &"paint_gain": 2.2, &"paint_wrap": 0.3, &"paint_limit": 4.0,
		&"light_steps": 0.0, &"paint_ambient": 1.0}
var _draw_left := 0.0
var time_scale := 1.0

var _rig: Node3D
var _blocker: StaticBody3D
var _rng := RandomNumberGenerator.new()
var _flinch := {}  ## segment -> [offset degrees, velocity]
var _stumble := {}  ## the ball that's taking him down: segment, where on it, direction, momentum
var _stumble_lean := {}  ## segment -> degrees he's folded by as he stumbles (on top of the pose)
var _legs_gone := false  ## the stumble ended because his legs gave: no column, his knees go first
var _favour := {}  ## region ("leg_r", "arm_l", "body"...) -> [how much he favours it 0..1, its rate]
var _favour_lean := {}  ## segment -> degrees the wounds' consequence bends him by (on top of the pose)
## What he carries or drags, leaned into (#1697, LoadLean: `burden.carry(kg, &"shoulder")`, `burden.drop()`):
## its lean goes on with the wounds', its pace with favour_pace, its shorter steps in his gait.
var burden := LoadLean.new()
var _pose_now := {}  ## segment -> current pose rotation (degrees), blending to the target
## His arms on their way up or down (HANDS_UP_KEYS): 0 none, 1 up, 2 down; its time; the arms'
## turns it started from (segment -> Quaternion); the pose last tick (to see him enter or leave it).
var _hands_track := 0
var _hands_t := 0.0
var _hands_from := {}
var _hands_was := &"stand"
var _breath := 0.0
## What his wounds show round him as time goes (blood from his ears, mouth, nose, drips, prints).
var signs: WoundSigns
var _velocity_now := Vector3.ZERO
var _chest_was := Vector3.INF
var _rids: Array[RID] = []
var _face_mats: Array[ShaderMaterial] = []
var _mh_wrinkled: Array[ShaderMaterial] = []   # his MetaHuman head's, with wrinkle maps (#2127)
var _pallor_in := 0.0
var _bands: Array[Dictionary] = []  ## the dressings on him: {mi, segment}
var _was_alive := true
## How each part was moving the last tick he stood (m/s and rad/s, from its script-driven pose and
## his walking): what he carries into the fall when he goes limp (go_limp), so a running man
## pitches on along his run instead of stopping dead (experiments/physics_lab, fault 2). Worked
## out only then (_carry_velocities), from his parts' transforms the last two ticks he stood.
var _carry_last := {}  ## segment -> its global transform the tick before _carry_new's
var _carry_new := {}  ## segment -> its global transform at the end of the last tick he stood
var _carry_dt := 0.0  ## that tick's length
## Faster than this in one tick is a teleport (placed, spawned, snapped), not movement.
const CARRY_MAX_SPEED := 12.0
const CARRY_MAX_SPIN := 25.0
var _was_conscious := true
var _cough_in := 3.0
## Wound openings per segment: [{at (segment-centred), energy (J), radius (m)}].
var openings := {}
var xray := false
## Moving: how fast (m/s) and how (&"walk", &"run", &"limp", &"crawl"; &"" standing still).
var move_speed := 0.0
var gait := &""
## Down on the ground but still moving (legs gone, not knocked out): posed, not a ragdoll.
var prone := false
## Someone has him by the collar and is dragging him (a friend getting him out of the line of fire).
var dragged_by: Node3D
## Carried over someone's shoulder (PlayerCarry): off the ground, so he bleeds into the carrier's
## coat, not onto it (no pool under him, no smear; the pool where he lay stays there).
var carried := false
var _gait_phase := 0.0
## Experiment (Sean, 2026-10-17: "let's just experiment with it"): walking and running by motion
## capture (experiments/mocap_walk/: a CMU walk and run retargeted onto this rig) in place of the
## swinging sines of _gait_overlay. Off unless something turns it on (the lab's --mocap, the dev
## bridge's "mocap on").
static var mocap_gait := false
static var _mocap_clips := {}  ## gait -> {stride (m), frames: [{segment: Quaternion}]}, loaded once
var _mocap_w := 0.0  ## how far the clip has him: eases in as he sets off, out as he stops
var _mocap_last := {}  ## the clip he was last on (to ease out of)
var _mocap_hips := -1.0  ## his hip joints' height above the ground in the clip now, in leg lengths (-1: none)
## A clip of motion he's playing (MotionClip; play_clip): its targets lead his pose while it
## plays, on top of whatever physics and his wounds do to him.
signal clip_done(clip_name: StringName)
signal clip_event(clip_name: StringName, event: String)
signal clip_struck(member: Node, result: StringName, speed: float)  ## a swung part met a kit prop's member at speed (m/s): broke, moved or held
var _clip: MotionClip
var _clip_t := 0.0
var _clip_w := 0.0  ## how far the clip has him (eases in and out, as the gait clip does)
var _clip_speed := 1.0
var _clip_loop := false
var _clip_last := {}  ## its last frame (to ease out of)
var _clip_hips := -1.0
var _clip_checked := Vector3.ZERO  ## where a cast last put him on the clip's travel (#1704)
var _clip_at := Vector3.ZERO  ## where the clip's travel left him last tick
var _clip_hold := 0.0  ## s the clip stands where it is: his boot stopped on something that held
var _clip_opts := {}  ## "travel": false (he stays put; whoever plays it moves him)
var _clip_struck := {}  ## StructureMember -> true: struck once this clip
var _clip_part_was := {}  ## striking part -> its global transform last tick
const CLIP_CHECK_M := 0.005  ## a played clip's slow travel is cast once it adds up to this (m, #1704)
const CLIP_BLOW_MASS := 8.0  ## kg behind a kicking boot (the chair lab's: a leg's share of him)
## His own way of walking (WalkStyles, config/walks.json): a clip played looped while he walks,
## its rate following his speed, his walking doing the moving. Empty: the swinging gait.
var walk_clip := &""
var _walk_clip_on := false
## Library clips (LibraryMotion, issue #529; `Settings.library_motion`): the walks, runs, stances and
## small hits from Quaternius' and KayKit's libraries, by his own state. Null while it's off.
var _lib: LibraryMotion
var _pose_lib := {}
var _pose_lib_hit := {}
## His travel this tick in his own frame (x his right, -z ahead; m/s): which way his feet go.
var lib_travel := Vector3.ZERO
const CLIP_STRIKE_SPEED := 1.5  ## m/s: slower than this a boot strikes nothing
var _rest_foot_y := 0.0
var _moved_this_tick := false
## Whole ticks of walking left over when a slowed tick (PeopleTick's bands) got him to his point
## early: the next tick's `walk_to` walks them, as he'd have walked on at every tick. Always none
## at one tick a tick; dropped if he doesn't walk on the next tick.
var _walk_spare := 0.0
var _pool: Decal
var _pool_ml := 0.0
var _day_cycle: Node
## The generated body (BodyMesh): one skeleton, a bone per segment, following the hitboxes.
var skeleton: Skeleton3D
## The hat he's wearing, as its own thin hitbox on his head (`Layers.HATS`, meta `hat_of`): a ball
## through it takes it off (`take_hat_shot`), and it lands as a thing of its own (group `hats`).
## Null with no hat, or once it's off.
var hat_body: AnimatableBody3D
var hat_off := false
## The hat's shapes (BodyMesh's or the generated body's) and what a felt hat stops of a ball (J).
const HAT_SHAPES := ["hat", "hat_brim", "hat_band"]
## What's under a MetaHuman's hat (his hair, his scalp: PeopleBodies `under_hat`), hidden while he wears it.
var _under_hat: Array[MeshInstance3D] = []
var _bareheaded := false
const HAT_RESISTANCE := 6.0
var skin_meshes := {}  ## "shape/segment" ("skin/chest", "shirt/upper_arm_r", "hat/head"...) -> MeshInstance3D
var segment_pieces := {}  ## segment -> Array of its generated MeshInstance3Ds (skin and clothes)
var _rigid_meshes := {}  ## MeshInstance3D -> the piece's rigid mesh (swapped in when a limb comes off)
## shape -> one MeshInstance3D drawing all its pieces while he's whole (one draw, not one a
## segment); the pieces stay, hidden, and come back for good at his first opening or lost limb.
var _merged := {}
var _bone_parts: Array[StringName] = []


func _enter_tree() -> void:
	PeopleTick.join(self)


func _exit_tree() -> void:
	_pose_unlive()
	PeopleTick.leave(self)
	PartsSync.forget(self)
	if _rig_id >= 0:
		rig_core.remove(_rig_id)
		_rig_id = -1


## One of his nodes with a tick of its own (`tick(delta)`), ticked after him by PeopleTick.
func add_ticker(n: Node) -> void:
	if not _tickers.has(n):
		_tickers.append(n)
		_tickers_sorted = false
		_tickers_changed = true
		if n.has_method(&"can_slow"):
			_slow_says.append(n)
		if n.has_method(&"in_trouble"):
			_trouble_says.append(n)
		if n.has_method(&"can_rest"):
			_rest_says.append(n)
		if n.has_method(&"can_idle"):
			_idle_says.append(n)


func remove_ticker(n: Node) -> void:
	_tickers.erase(n)
	_tickers_changed = true
	_slow_says.erase(n)
	_trouble_says.erase(n)
	_rest_says.erase(n)
	_idle_says.erase(n)


## Something to react to (a noise he heard, a deed done to him): he ticks next tick, whatever his
## band (PeopleTick, step 4b).
func wake() -> void:
	woken = true
	if resting:
		end_rest()


# --- At rest (sixty-people step 4, #1486) ------------------------------------------------------

## Lying limp and still (`can_rest`): PeopleTick ticks him only every `PeopleTickTuning.rest_every`th
## tick, with the time he was owed (he bleeds, dies, stiffens at the right rate), and his bones stop
## following the ragdoll (it's asleep: they'd be put where they are). Anything that touches him ends
## it there and then (`wake`: a ball, a push, a blast, fire, a hand on him) or by the next tick
## (PeopleTick asks `can_rest` every tick: a piece of him woken in the physics, dragged, carried).
var resting := false
## Ticks in a row PeopleTick has found him able to rest (he rests past `rest_after`).
var rest_still := 0


## May he rest? Limp and lying still: not getting up, held, dragged or carried; nothing of his fall
## still going (its tone, his brace, a throw, a landing, a dying hand, pieces apart or let through);
## every piece of him asleep in the physics (Jolt's own sleep: nothing pushes him); not about to get
## up of himself; and each of his nodes that says (`can_rest`) agrees.
func can_rest() -> bool:
	return rest_reason() == &""


## Why he can't rest (the first of `can_rest`'s rules he fails; &"" when he can): for the bench's counts.
func rest_reason() -> StringName:
	if not limp:
		return &"up"
	if rising or carried or dragged_by != null or woken:
		return &"held"
	if _dying_on or _thrown_t >= 0.0 or _brace_t >= 0.0 or _fall_t >= 0.0 or not _fall_v.is_empty() \
			or not _tone.is_empty():
		return &"falling"
	if not _apart.is_empty() or not _spared.is_empty():
		return &"apart"
	if rise_ok and physiology.alive and not keep_down:
		return &"rising"  # an unhurt fall: he gets up in a moment
	for rb: Variant in parts.values():
		if rb is RigidBody3D and is_instance_valid(rb) and not (rb as RigidBody3D).sleeping:
			return &"moving"
	for n: Node in _rest_says:
		if is_instance_valid(n) and not n.call(&"can_rest"):
			return &"node"
	return &""


## Lying, he's still when no piece of him strays more than STILL_MOVE (its turn counted at STILL_REACH
## from its middle) over STILL_SPAN: his ragdoll is put to sleep then (`_lie_still`). Jolt's own test
## (every piece of the island within 1.5 cm for 0.5 s at once) missed a slumped man whose pieces crept
## ~2 cm a second, jittering, for over 16 s (#1676: CI's numbers); at rest he'd lie where he was.
const STILL_MOVE := 0.03
const STILL_REACH := 0.15
const STILL_SPAN := 1.0
var _still_from := {}  ## segment -> its Transform3D when the still window began
var _still_for := 0.0


func _lie_still(delta: float) -> void:
	if rest_reason() != &"moving":
		_still_from.clear()
		return
	var moved := _still_from.is_empty()
	if not moved:
		for sid: StringName in _still_from:
			var rb := parts.get(sid) as RigidBody3D
			if rb == null or not is_instance_valid(rb):
				continue
			var was: Transform3D = _still_from[sid]
			var now := rb.global_transform
			var turn := (was.basis.get_rotation_quaternion().inverse() * now.basis.get_rotation_quaternion()).get_angle()
			if now.origin.distance_to(was.origin) + minf(turn, TAU - turn) * STILL_REACH > STILL_MOVE:
				moved = true
				break
	if moved:
		_still_from.clear()
		for sid: StringName in parts:
			var rb := parts[sid] as RigidBody3D
			if rb != null and is_instance_valid(rb):
				_still_from[sid] = rb.global_transform
		_still_for = 0.0
		return
	_still_for += delta
	if _still_for < STILL_SPAN:
		return
	for sid: StringName in parts:
		var rb := parts[sid] as RigidBody3D
		if rb != null and is_instance_valid(rb):
			rb.sleeping = true
	_still_from.clear()


## PeopleTick: he's at rest from this tick.
func begin_rest() -> void:
	resting = true
	set_process(false)  # his bones stay where the sleeping ragdoll has them


## He's touched (or PeopleTick found him so): his bones follow the ragdoll again, this frame.
func end_rest() -> void:
	resting = false
	if limp:
		set_process(true)


## May PeopleTick tick him less often while he's far off (step 4b)? Only on his feet and going
## about his business: never down (the ragdoll, crawling), stumbling, getting up, dragged, on a
## clip other than his walk; and only while each of his nodes that says (`can_slow`: his brain
## when he's in trouble, fighting, fleeing, tending, rescuing, at a chore) agrees.
func can_slow() -> bool:
	if limp or prone or rising or stumbling > 0.0 or dragged_by != null:
		return false
	if _clip != null and _clip.name != walk_clip:
		return false
	for n: Node in _slow_says:
		if not n.call(&"can_slow"):
			return false
	return true


## Kept from slowing only by his hands' work, which nothing but your eye needs every tick (his nodes'
## `can_slow_unseen`: a glass, a deck, the fiddle; never the mop or the bar cloth, whose work is in the
## physics): he may tick at the middle band while you can't see him (PeopleTick, #2145).
func can_slow_unseen() -> bool:
	if limp or prone or rising or stumbling > 0.0 or dragged_by != null:
		return false
	if _clip != null and _clip.name != walk_clip:
		return false
	for n: Node in _slow_says:
		if not n.call(&"can_slow") and not (n.has_method(&"can_slow_unseen") and n.call(&"can_slow_unseen")):
			return false
	return true


## Nothing on at all (PeopleTick's `idle_every`): still on his feet or his seat, his hands at nothing,
## and a brain that says so (`can_idle`).
func can_idle() -> bool:
	if _idle_says.is_empty() or move_speed > 0.0 or not _reach.is_empty() or not _grab.is_empty() or physiology.wounds > 0 \
			or not physiology.bleeds.is_empty():
		return false
	for n: Node in _idle_says:
		if not n.call(&"can_idle"):
			return false
	return true


## Why he can't slow, for PeopleTick's counts (#495): his body's (`down`, `rising`, `stumbling`,
## `dragged`, `clip`) or the first of his nodes' `slow_reason` (his brain's: `fleeing`, `fear`...);
## &"" when he can.
func slow_reason() -> StringName:
	if limp or prone:
		return &"down"
	if rising:
		return &"rising"
	if stumbling > 0.0:
		return &"stumbling"
	if dragged_by != null:
		return &"dragged"
	if _clip != null and _clip.name != walk_clip:
		return &"clip"
	for n: Node in _slow_says:
		if not n.call(&"can_slow"):
			return n.call(&"slow_reason") if n.has_method(&"slow_reason") else &"brain"
	return &""


## Is he in trouble (a fight, running, hands up, getting down: his brain's `in_trouble`)? Then
## whoever's near him ticks every tick too (PeopleTick's bands: near a fight is near).
func in_trouble() -> bool:
	for n: Node in _trouble_says:
		if n.call(&"in_trouble"):
			return true
	return false


func _ready() -> void:
	set_physics_process(true)  # his switch: PeopleTick ticks him while it's on (people_tick)
	if walk_clip == &"":
		walk_clip = WalkStyles.clip_for(person_id, body_model)
	_lib_switch()
	hit.connect(func(info: Dictionary) -> void:
		if _lib != null:
			_lib.on_hit(self, info))
	add_to_group(&"people")
	Events.ground_changed.connect(_on_ground_changed)
	_rng.seed = rng_seed
	# Played by a private man when the cast is on and he's laid in (#933, #1282:
	# config/private_cast.json, any man, however he was made), re-dressed so he isn't a clone.
	var cast := PeopleBodies.cast_model(person_id, body_model)
	if cast != body_model:
		body_model = cast
		PeopleBodies.cast_dress(self, person_id)
	# His own proportions if his model has them (#696: the Studio's men with their own bone lengths;
	# the hitboxes, the ragdoll and what's inside go with him), else everyone's.
	anatomy = Anatomy.for_model(body_model)
	physiology = Physiology.new(null, anatomy)
	physiology.roll_rng.seed = hash(["physiology", rng_seed])  # people's seeds run 501, 502...: their first draws would agree
	physiology.treated.connect(_bind_wound)
	physiology.warm()  # its shared lists filled here, not by the workers (PeopleTick)
	_dress()
	_build()
	if face_life and PeopleBodies.report(body_model).has("facerig"):
		var life := FaceLife.new()
		life.name = "FaceLife"
		add_child(life)
	if PeopleBodies.report(body_model).has("facerig"):
		var speech := FaceSpeech.new()   # his mouth saying his lines (Events.spoke)
		speech.name = "FaceSpeech"
		add_child(speech)
	var gest := LineGesture.new()   # his lines' face and gestures (#1316; a ticker only while one plays)
	gest.name = "LineGesture"
	add_child(gest)
	if has_gun:
		_give_gun()
	_use_wound_materials()
	BodyInterior.warm_up(get_tree())
	Settings.changed.connect(_on_settings_changed)
	_apply_pose(0.0, true)
	set_process(false)  # (his bones follow on his tick while he stands; _process only when limp)
	Events.scorched.connect(func(who: Node, amount: float) -> void:
		if who == self:
			physiology.burn(amount)
			burn_marks(amount))
	if xray_all:
		set_xray(true)


func _dress() -> void:
	var torso: Array[StringName] = [&"chest", &"abdomen"]
	var arms: Array[StringName] = [&"upper_arm_r", &"upper_arm_l", &"forearm_r", &"forearm_l"]
	var legs: Array[StringName] = [&"thigh_r", &"thigh_l", &"shin_r", &"shin_l"]
	if coat_color.a > 0.0:
		garments.append({"id": &"coat", "covers": torso + arms + [&"pelvis", &"thigh_r", &"thigh_l"] as Array[StringName], "resistance": 6.0, "color": coat_color, "holes": []})
	if vest_color.a > 0.0:
		garments.append({"id": &"vest", "covers": torso, "resistance": 3.0, "color": vest_color, "holes": []})
	garments.append({"id": &"shirt", "covers": torso + arms, "resistance": 1.0, "color": shirt_color, "holes": []})
	garments.append({"id": &"boots", "covers": [&"foot_r", &"foot_l"] as Array[StringName], "resistance": 15.0, "color": Color(0.2, 0.13, 0.08), "holes": []})
	garments.append({"id": &"trousers", "covers": [&"pelvis"] + legs as Array[StringName], "resistance": 2.0, "color": trousers_color, "holes": []})
	garments.append({"id": &"long_johns", "covers": torso + arms + legs + [&"pelvis"] as Array[StringName], "resistance": 0.5, "color": Color(0.8, 0.74, 0.64), "holes": []})


## The outermost garment on a segment, or {} for bare skin.
func outer_garment(segment: StringName) -> Dictionary:
	for g in garments:
		if g.covers.has(segment):
			return g
	return {}


func _material_for(segment: StringName) -> StandardMaterial3D:
	var g := outer_garment(segment)
	if g.is_empty():
		return _skin()
	return GunParts.cloth("%s:%s" % [person_id, g.id], g.color)


func _skin() -> StandardMaterial3D:
	return GunParts.material("skin:%s" % person_id, PixelArt.skin("skin:%s" % person_id, skin_tone, 81 + rng_seed), 0.0, 0.7)


# --- Building ----------------------------------------------------------------------------------

func _build() -> void:
	# His model's skin tone before his hands are made: _build_hand makes and caches his skin by his
	# id, and a man without his own skin texture (the factory men) kept the default tone (#1843).
	var tone: Variant = PeopleBodies.skin_tone_of(body_model)
	if tone is Color:
		skin_tone = tone
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	# Each part's share of him: the published segment masses (MASS_SHARE), or for a part not in
	# the table its capsules' volume at the body's mean density.
	var volumes := {}
	var total_v := 0.0
	for sid: StringName in anatomy.segments:
		var v := 0.0
		for c: Array in anatomy.segments[sid].capsules:
			var r: float = c[2]
			v += PI * r * r * (((c[1] as Vector3) - (c[0] as Vector3)).length() + 4.0 / 3.0 * r)
		volumes[sid] = v
		total_v += v
	var shares := {}
	var total := 0.0
	for sid: StringName in anatomy.segments:
		var key := StringName(String(sid).trim_suffix("_r").trim_suffix("_l"))
		shares[sid] = MASS_SHARE.get(key, volumes[sid] / total_v)
		total += shares[sid]
	for sid: StringName in anatomy.segment_order():
		var s: Dictionary = anatomy.segments[sid]
		var parent: StringName = s.parent
		var pivot := Node3D.new()
		pivot.name = String(sid)
		var rest := _pivot_rest(sid)
		if parent == &"":
			_rig.add_child(pivot)
			pivot.position = rest
		else:
			(pivots[parent] as Node3D).add_child(pivot)
			pivot.position = rest - _pivot_rest(parent)
		pivots[sid] = pivot
		var part := _new_part(sid, pivot, rest, total_mass * shares[sid] / total)
		var center := anatomy.segment_center(sid)
		for i in s.capsules.size():
			var c: Array = s.capsules[i]
			var shape := CollisionShape3D.new()
			shape.name = "Shape%d" % i
			var cap := CapsuleShape3D.new()
			cap.radius = c[2]
			cap.height = ((c[1] as Vector3) - (c[0] as Vector3)).length() + 2.0 * float(c[2])
			shape.shape = cap
			shape.basis = _along((c[1] as Vector3) - (c[0] as Vector3))
			shape.position = ((c[0] as Vector3) + (c[1] as Vector3)) * 0.5 - center
			part.add_child(shape)
		parts[sid] = part
		_parts_made += 1
		var vis := Node3D.new()
		vis.name = "Visual"
		part.add_child(vis)
		visuals[sid] = vis
		_build_visual(sid, vis)
	_build_skin()
	_build_hat_box()
	_new_blocker()


## A standing part: the animated body carrying segment `sid` under its pivot.
func _new_part(sid: StringName, pivot: Node3D, rest: Vector3, mass: float) -> AnimatableBody3D:
	var part := AnimatableBody3D.new()
	part.name = "Part"
	part.sync_to_physics = false
	part.collision_layer = Layers.BODY_PARTS
	part.collision_mask = 0
	part.set_meta(&"human_body", self)
	part.set_meta(&"segment", sid)
	part.set_meta(&"mass", mass)
	pivot.add_child(part)
	part.position = anatomy.segment_center(sid) - rest
	PartsSync.adopt(self, part)
	return part


## The capsule that keeps the player out of him (see _set_blocker).
func _new_blocker() -> void:
	_blocker = StaticBody3D.new()
	_blocker.name = "Blocker"
	_blocker.set_meta(&"human_body", self)
	_blocker.collision_layer = Layers.PEOPLE
	_blocker.collision_mask = 0
	var bs := CollisionShape3D.new()
	var bc := CapsuleShape3D.new()
	bc.radius = 0.28
	bc.height = anatomy.height
	bs.shape = bc
	bs.position.y = anatomy.height * 0.5
	_blocker.add_child(bs)
	add_child(_blocker)


## The worn hat's hitbox, fitted to its meshes: a flat disc for the brim and a cylinder for the
## crown, on his head part (so it follows every pose and the ragdoll).
func _build_hat_box() -> void:
	var box := _hat_box()
	if box.size == Vector3.ZERO:
		return
	hat_body = AnimatableBody3D.new()
	hat_body.name = "Hat"
	hat_body.sync_to_physics = false
	hat_body.collision_layer = Layers.HATS
	hat_body.collision_mask = 0
	hat_body.set_meta(&"hat_of", self)
	(parts[&"head"] as Node3D).add_child(hat_body)
	PartsSync.adopt(self, hat_body)
	hat_body.position = box.get_center()
	var brim := CollisionShape3D.new()
	brim.name = "Brim"
	var bc := CylinderShape3D.new()
	bc.radius = maxf(box.size.x, box.size.z) * 0.5
	bc.height = 0.02
	brim.shape = bc
	brim.position.y = -box.size.y * 0.5 + 0.02
	hat_body.add_child(brim)
	var crown := CollisionShape3D.new()
	crown.name = "Crown"
	var cc := CylinderShape3D.new()
	cc.radius = minf(box.size.x, box.size.z) * 0.36
	cc.height = maxf(box.size.y - 0.02, 0.04)
	crown.shape = cc
	crown.position.y = 0.01
	hat_body.add_child(crown)


## The worn hat's pieces (rest space, as skinned to his head).
func _hat_pieces() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for key: String in skin_meshes:
		if key.get_slice("/", 0) in HAT_SHAPES:
			out.append(skin_meshes[key])
	return out


## The worn hat's bounds in his head part's space (zero if he has none).
func _hat_box() -> AABB:
	var pieces := _hat_pieces()
	if pieces.is_empty() or skeleton == null or skeleton.find_bone("head") < 0:
		return AABB()
	var to_head := skeleton.get_bone_rest(skeleton.find_bone("head")).affine_inverse()
	var box := AABB()
	var first := true
	for mi in pieces:
		var b := to_head * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## A ball through his hat (world `at`, along `dir`, carrying `energy` J, fired by `shooter`): the
## hat's off, flying with the ball's push, and he knows it. Returns the energy the ball keeps.
func take_hat_shot(at: Vector3, dir: Vector3, energy: float, shooter: Node, mass := 0.0165) -> float:
	if hat_off or hat_body == null:
		return energy
	var speed := sqrt(2.0 * energy / maxf(mass, 0.001))
	# A felt hat weighs ~120 g; the ball gives it a share of its momentum and it flips off.
	var push := clampf(mass * speed * 0.15 / 0.12, 1.5, 6.0)
	knock_hat_off(dir.normalized() * push + Vector3.UP * 1.2, at)
	Events.hat_shot.emit(self, shooter, at)
	if shooter:
		Events.deed.emit(shooter, &"shoot_at", self, at)
	return maxf(energy - HAT_RESISTANCE, 0.0)


## Down and his hat meets the ground (or anything solid): it's pushed off his head and goes its own
## way with what his head was doing. Kept on as part of his head, its brim went 7-11 cm into the
## floor as he lay (experiments/physics_lab, the Studio's men, 2026-10-21).
func _hat_meets_ground() -> void:
	var head := parts.get(&"head") as RigidBody3D
	if head == null or head.sleeping:
		return
	var space := World.space(self)
	for c in hat_body.get_children():
		if not c is CollisionShape3D:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = (c as CollisionShape3D).shape
		q.transform = (c as CollisionShape3D).global_transform
		q.collision_mask = Layers.WORLD
		Prof.count(&"q_body")
		if not space.intersect_shape(q, 1).is_empty():
			var hat := knock_hat_off(head.linear_velocity)
			if hat:
				hat.angular_velocity = head.angular_velocity
			return


## His hat's off his head, however it went (shot, knocked, held at a grave): what was under it shows,
## his hair and his scalp (#2133); `off` false, it's back on. A MetaHuman's; every other man's head is
## whole under his hat.
func bare_head(off := true) -> void:
	_bareheaded = off
	var gone := parts.get(&"head") == null or not (parts[&"head"] as Node3D).visible  # (his head shot away)
	for mi in _under_hat:
		mi.visible = off and not gone


## Take the hat off his head and let it fall (or fly) as a thing of its own, holed where `at` is.
func knock_hat_off(velocity := Vector3.ZERO, at := Vector3.INF) -> RigidBody3D:
	if hat_off or hat_body == null:
		return null
	hat_off = true
	var head := parts[&"head"] as Node3D
	var box := _hat_box()
	var rest_to_world := head.global_transform * skeleton.get_bone_rest(skeleton.find_bone("head")).affine_inverse()
	var hat := RigidBody3D.new()
	hat.name = "HatOf_%s" % name
	hat.add_to_group(&"hats")
	hat.set_meta(&"hat_of", self)
	hat.collision_layer = Layers.DEBRIS
	hat.collision_mask = Layers.DEBRIS_MASK
	hat.mass = 0.12
	hat.linear_damp = 0.6
	hat.angular_damp = 1.5
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(box.size.x, maxf(box.size.y * 0.6, 0.04), box.size.z)
	cs.shape = shape
	hat.add_child(cs)
	var host := get_parent() if get_parent() else self
	host.add_child(hat)
	hat.global_transform = Transform3D(head.global_basis, head.global_transform * box.get_center())
	for mi in _hat_pieces():
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = mi.material_override
		hat.add_child(copy)
		copy.global_transform = rest_to_world
		mi.visible = false
	# Hidden for good: nothing shows the worn hat again (the merged shapes are its pieces' too).
	for key: String in skin_meshes.keys():
		if key.get_slice("/", 0) in HAT_SHAPES:
			skin_meshes.erase(key)
	for shape_name: String in _merged.keys():
		if shape_name in HAT_SHAPES:
			(_merged[shape_name] as MeshInstance3D).visible = false
	bare_head()
	if at != Vector3.INF:
		hat.set_meta(&"hole", hat.to_local(at))
	hat.linear_velocity = velocity
	hat.angular_velocity = Vector3(velocity.z, 0.0, -velocity.x) * 2.0 + Vector3.UP * 4.0
	hat_body.queue_free()
	hat_body = null
	return hat


## Where a segment turns about, in the rest pose: the joint with its parent.
func _pivot_rest(sid: StringName) -> Vector3:
	var s: Dictionary = anatomy.segments[sid]
	if s.parent == &"":
		return anatomy.segment_center(sid)
	if String(sid).begins_with("foot"):
		return anatomy.segments[s.parent].b
	return s.a


## A basis whose Y axis points along `axis`.
static func _along(axis: Vector3) -> Basis:
	var y := axis.normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


func _build_visual(sid: StringName, vis: Node3D) -> void:
	if String(sid).begins_with("hand"):
		_build_hand(sid, vis, anatomy.segment_center(sid))


## The skin and clothes (the generated body if there is one, else BodyMesh) skinned to a skeleton whose bones follow the parts.
func _build_skin() -> void:
	var outfit := {"shirt": true, "vest": vest_color.a > 0.0, "coat": coat_color.a > 0.0, "trousers": true,
			"boots": true, "gun_belt": has_gun, "bandana": bandana_color.a > 0.0, "hat": hat_color.a > 0.0,
			"hair": look.get("hair_long", false), "mask": masked, "off": cast_off}
	var data := PeopleBodies.build(anatomy, outfit, body_model)
	if data.has("skin_tone"):
		skin_tone = data.skin_tone
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton"
	add_child(skeleton)
	var skin := Skin.new()
	var rests: Array[Transform3D] = data.rests
	for i in data.bones.size():
		var sid: StringName = data.bones[i]
		skeleton.add_bone(String(sid))
		skeleton.set_bone_rest(i, rests[i])
		skin.add_bind(i, rests[i].affine_inverse())
		_bone_parts.append(sid)
	_add_finger_bones(data, skin, rests)
	_deform = DeformRig.add(skeleton, skin, anatomy, _bone_parts)
	_shoulders = PeopleBodies.add_shoulders(skeleton, skin, data, _bone_parts)
	skeleton.reset_bone_poses()
	var f := look.duplicate()
	f["tone"] = skin_tone
	f["seed"] = rng_seed
	if data.get("textures", {}).has("head_ao"):
		f["ao"] = (data.textures.head_ao as Texture2D).get_image()
	if data.get("textures", {}).has("face") and use_paint:
		f["portrait"] = (data.textures.face as Texture2D).get_image()
	var skin_mat := PeopleArt.material("skin:%s" % person_id, PeopleArt.skin(person_id, skin_tone, 81 + rng_seed), 0.7)
	var mats := {
		"skin": skin_mat,
		"head": PeopleArt.face_material("face:%s" % person_id, PeopleArt.face(person_id, f)),
		"shirt": _cloth("shirt", shirt_color, &"plain"),
		"vest": _cloth("vest", vest_color, &"wool", false),
		"coat": _cloth("coat", coat_color, &"wool", false),
		"trousers": _cloth("trousers", trousers_color, &"wool", false),
		"cravat": _cloth("cravat", Color(0.08, 0.06, 0.05), &"plain", false),
		"boots": _cloth("boots", Color(0.2, 0.13, 0.08), &"leather"),
		"gun_belt": PeopleArt.material("gunbelt:%s" % person_id, PeopleArt.cartridge_belt(person_id, Color(0.34, 0.21, 0.11), rng_seed), 0.7, false),
		"belt": _cloth("belt", Color(0.16, 0.1, 0.06), &"leather", false),
		"holster": _cloth("holster", Color(0.38, 0.24, 0.12), &"leather"),
		"bandana": _cloth("bandana", bandana_color, &"plain", false),
		"hat": _cloth("hat", hat_color, &"felt"),
		"hat_brim": _cloth("hat", hat_color, &"felt", false),
		"hat_band": _cloth("hatband", hat_color.darkened(0.55), &"leather", false),
		"hair": _cloth("hair", look.get("hair", Color(0.22, 0.15, 0.09)), &"felt", false),
	}
	var baked: Dictionary = data.get("textures", {}) if use_paint else {}
	var paint: Dictionary = data.get("paint", {}) if use_paint else {}
	var talking := PeopleBodies.report(body_model).has("facerig")
	var cuts: Dictionary = PeopleBodies.report(body_model).get("alpha_cut", {})
	for shape: String in data.shapes:
		if shape in PeopleBodies.MH_EYE_OVERLAYS and not (mh_studio_materials and _mh_wet() and data.has("mh_maps")):
			continue  # (#2127) nothing but their own shaders can draw his eyes' overlays
		var base: StandardMaterial3D = mats.get(shape, skin_mat)
		# His scalp is his head's skin, off the same maps (PeopleBodies.SCALP).
		var skin_of := "head" if shape == PeopleBodies.SCALP else shape
		if baked.has(skin_of):
			base = _baked_cloth(skin_of, baked[skin_of])
		if paint.has(shape):
			base = _baked_cloth("paint_" + shape, baked["paint_" + shape])
		var pieces: Dictionary = data.shapes[shape]
		for b: int in pieces:
			var sid: StringName = data.bones[b]
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [shape.to_pascal_case(), sid]
			mi.mesh = pieces[b][0]
			_rigid_meshes[mi] = pieces[b][1]
			# A talking head (tools/faces/talking_face.py) is drawn from both sides: its new face's
			# stitch has slivers that turn edge-on as his head turns (FaceLife), and would show gaps.
			var two_sided: bool = DOUBLE_SIDED.has(shape) or cuts.has(shape) or (shape == "head" and talking)
			var mh := _mh_material(skin_of, base, data, two_sided, cuts)
			mi.material_override = mh if mh != null else _piece_material(base, two_sided)
			if baked.has(shape):
				# His own painted texture (the Studio's Rodin men) carries its own shading: the light
				# smooth on it, not cut into the old look's four flat steps, which carved their faces
				# into hard patches in the sun (Sean, 2026-10-25), as paint_look already does.
				(mi.material_override as ShaderMaterial).set_shader_parameter(&"light_steps", 0.0)
			if paint.has(shape):
				(mi.material_override as ShaderMaterial).set_shader_parameter(&"uv_rect", paint[shape])
				(mi.material_override as ShaderMaterial).set_shader_parameter(&"square_texels",
						float(data.get("paint_squares", {}).get(shape, 1.0)))
				var own_look: Dictionary = data.get("paint_look", {})
				for k: StringName in paint_look:
					(mi.material_override as ShaderMaterial).set_shader_parameter(k, own_look.get(k, paint_look[k]))
				for k: StringName in own_look:
					if not paint_look.has(k):
						(mi.material_override as ShaderMaterial).set_shader_parameter(k, own_look[k])
			if shape == "head" and sid == &"head":
				_wet_eyes(mi.material_override as ShaderMaterial)
			if cuts.has(shape):  # a groom's cards (a MetaHuman's, #889): its coverage cut
				(mi.material_override as ShaderMaterial).set_shader_parameter(&"alpha_cut", float(cuts[shape]))
			mi.layers = Layers.VIS_BODY
			if mh != null and shape == "eyes":
				# (#2127) His eyes on their own render layer too, so a catchlight light can light them alone.
				mi.layers |= Layers.VIS_EYES
			elif shape in PeopleBodies.MH_EYE_OVERLAYS:
				# Off the body's layer: a blood decal painted on a shadow or a shine isn't blood.
				mi.layers = Layers.VIS_EYES
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = _cull_box
			skeleton.add_child(mi)
			mi.skin = skin
			mi.skeleton = NodePath("..")
			skin_meshes["%s/%s" % [shape, sid]] = mi
			(segment_pieces.get_or_add(sid, []) as Array).append(mi)
			if shape in data.get("under_hat", []):
				_under_hat.append(mi)
				mi.visible = false
	_own_fingers(data)
	if skinned_fingers or (bool(data.get("whole", false)) and not data.has("fingers")):
		# His skinned hands draw his fingers; the drawn ones only fly when one is shot off. A whole
		# man's own hands are in his skin (the Character Studio's men): the drawn fingers would be
		# a second hand on his, so they're hidden too (until the Studio skins his fingers).
		for fid: StringName in finger_bones:
			for bone: Node3D in finger_bones[fid]:
				for c in bone.get_children():
					if c is MeshInstance3D:
						(c as MeshInstance3D).visible = false
						if quiet_fingers:
							(c as MeshInstance3D).set_notify_transform(false)
	_merge_pieces(skin)
	_update_skeleton()


## Each shape drawn as one mesh while he's whole: the same triangles, skin and material as its
## pieces, so he looks the same. Not the head (the wet eyes are placed in the head piece's own
## space, which its other pieces don't share).
func _merge_pieces(skin: Skin) -> void:
	var by_shape := {}
	for key: String in skin_meshes:
		if skin_meshes[key] in _under_hat:
			continue
		(by_shape.get_or_add(key.get_slice("/", 0), []) as Array).append(skin_meshes[key])
	for shape: String in by_shape:
		var pieces: Array = by_shape[shape]
		if shape == "head" or pieces.size() < 2:
			continue
		var mesh := _joined(pieces)
		if mesh == null:
			continue
		var first := pieces[0] as MeshInstance3D
		var mi := MeshInstance3D.new()
		mi.name = "%s_whole" % shape.to_pascal_case()
		mi.mesh = mesh
		mi.material_override = first.material_override
		mi.layers = first.layers
		mi.custom_aabb = first.custom_aabb
		skeleton.add_child(mi)
		mi.skin = skin
		mi.skeleton = NodePath("..")
		for p: MeshInstance3D in pieces:
			p.visible = false
		_merged[shape] = mi


## The pieces' single surfaces as one (they share a format: BodyMesh.split_pieces cut them from
## one mesh); null if they don't.
static func _joined(pieces: Array) -> ArrayMesh:
	var fmt := -1
	var out: Array = []
	var count := 0
	for mi: MeshInstance3D in pieces:
		var mesh := mi.mesh as ArrayMesh
		if mesh == null or mesh.get_surface_count() != 1:
			return null
		if fmt == -1:
			fmt = mesh.surface_get_format(0)
		elif mesh.surface_get_format(0) != fmt:
			return null
		var a := mesh.surface_get_arrays(0)
		var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if out.is_empty():
			out = a
		else:
			for i in Mesh.ARRAY_MAX:
				if a[i] == null:
					continue
				if i == Mesh.ARRAY_INDEX:
					var idx: PackedInt32Array = a[i]
					for k in idx.size():
						idx[k] += count
					a[i] = idx
				out[i].append_array(a[i])
		count += n
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	for shift in [Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT, Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT]:
		flags |= Mesh.ARRAY_FORMAT_CUSTOM_MASK << shift
	var joined := ArrayMesh.new()
	joined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, fmt & flags)
	return joined


## From here on each piece draws for itself (an opening is in one segment's own space; a lost
## limb's pieces stop skinning across the joint).
func _unmerge() -> void:
	if _merged.is_empty():
		return
	for mi: MeshInstance3D in _merged.values():
		mi.queue_free()
	_merged.clear()
	for mi: MeshInstance3D in skin_meshes.values():
		mi.visible = _bareheaded or not mi in _under_hat
		mi.custom_aabb = _cull_box


## The wound shader for a generated piece: textured by its UVs, opened by rest positions (CUSTOM0).
func _piece_material(base: StandardMaterial3D, double_sided: bool) -> ShaderMaterial:
	var m := BodyInterior.skin_material(base)
	if double_sided:
		m.shader = BodyInterior.SKIN_DOUBLE_SHADER
	m.set_shader_parameter(&"use_uv", true)
	m.set_shader_parameter(&"use_custom_pos", true)
	m.set_shader_parameter(&"uv_scale", base.uv1_scale.x)
	m.set_shader_parameter(&"shade_tint", PixelArt.SHADE_TINT)  # the surface-blocks look (art)
	return m


const MH_SKIN_SHADER := preload("res://src/bodies/shaders/body_skin_mh.gdshader")
const MH_SKIN_DOUBLE_SHADER := preload("res://src/bodies/shaders/body_skin_mh_double.gdshader")
const MH_EYE_SHADER := preload("res://src/bodies/shaders/body_eye_mh.gdshader")
## (#2127) The eye with its own light, the cornea refracting; _ENGINE_ is the judge's before (mh_eye "wet" 0).
const MH_EYE_ENGINE_SHADER := preload("res://src/bodies/shaders/body_eye_mh_engine.gdshader")
const MH_EYESHADE_SHADER := preload("res://src/bodies/shaders/body_eyeshade_mh.gdshader")
const MH_TEARLINE_SHADER := preload("res://src/bodies/shaders/body_tearline_mh.gdshader")
const MH_GROOM_SHADER := preload("res://src/bodies/shaders/body_groom_mh.gdshader")
## A MetaHuman's skin as the Studio draws it (its mh_rig.gd, #2108): the pores ~a millimetre across
## (his head's map ~0.2 mm a texel, his body's ~1 mm), Godot's skin scattering at the Studio's.
## Off: a MetaHuman drawn as before #2108 (the judge's before: `--mh=off` after the `--`).
static var mh_studio_materials := not ("--mh=off" in OS.get_cmdline_user_args())
static var mh_skin := {&"pore_tile_head": 24.0, &"pore_tile_body": 110.0, &"pore_strength": 0.35,
		&"spec_scale": 1.0, &"sss": 0.55, &"trans_depth": 0.35, &"trans_boost": 0.0,
		&"light": 0.0 if "--mh-skin-light=off" in OS.get_cmdline_user_args() else 1.0, &"curve_scale": 1.5, &"blur_r": 0.35, &"blur_g": 0.3, &"lobe_sharp": 0.65,
		&"lobe_broad": 1.3, &"lobe_mix": 0.25, &"toksvig": 1.0, &"cavity_strength": 1.0}
## (trans_boost 0: under a hat brim's shadow the transmittance bled red at his brow, the lab of #2108.)
## (#2127) His skin's own light (body_skin.gdshaderinc light(), MH_SKIN_LIGHT; "light" 0, or
## `--mh-skin-light=off` after the `--`: Godot's own, the judge's before): the diffuse pre-integrated over his curvature (curve_scale x the measured; red's
## and green's normals blur_r/_g of the way to the unbumped surface), two specular lobes (roughness
## x lobe_sharp and x lobe_broad, lobe_mix the sharp one's share), the pores' spread widening the
## highlight (toksvig) and a cavity map's occlusion (cavity_strength, once #2109 brings one).
## (step 3: curve_scale 4 -> 1.5, blur_r 0.8 -> 0.35, blur_g 0.45 -> 0.3: the red its normals carried past the
## terminator stood as a crimson patch down his nose's dark side and in his eye's corner; umber now.)
const SKIN_LUT := preload("res://src/bodies/shaders/skin_preintegrated.png")
const MH_SKIN_ENGINE_SHADER := preload("res://src/bodies/shaders/body_skin_mh_engine.gdshader")
const MH_SKIN_DOUBLE_ENGINE_SHADER := preload("res://src/bodies/shaders/body_skin_mh_double_engine.gdshader")
const MH_SKIN_DIALS: Array[StringName] = [&"pore_strength", &"spec_scale", &"sss", &"trans_depth",
		&"trans_boost", &"curve_scale", &"blur_r", &"blur_g", &"lobe_sharp", &"lobe_broad", &"lobe_mix",
		&"toksvig", &"cavity_strength"]
## A groom's coverage × this (brows and lashes are thin strands at half coverage: blended as they
## are they faded to nothing a metre off).
static var mh_groom_density := {"brows": 1.6, "lashes": 1.5}
## (#2126) Each groom's strands read this many mip levels softer (+) or sharper (-), and below what
## |N·V| a card seen edge-on fades (body_skin.gdshaderinc groom_soften, groom_edge); none by default.
## Tried and judged blind on the GPU (docs/screenshots/judge/2026-12-21_mh_eyes_r1, _r2): the beard
## softened 1.25 read the same as none at 960 px, and 2.0 with edge 0.4 blurred his jaw where none
## breaks into strands; the brows sharpened -1.5 read the same.
static var mh_groom_soften := {}
static var mh_groom_edge := {}
## (#2127 step 5) His hair's, beard's and brows' own light (body_skin.gdshaderinc light(), MH_GROOM_LIGHT;
## "light" 0, or `--mh-hair-light=off` after the `--`: Godot's one highlight, the judge's before): the
## strands' two bands, hair_tilt apart (the first towards the root, the second, the hair's own colour,
## towards the tip), how rough each is and how strong (hair_sheen, hair_second), and his beard's share of that.
static var mh_hair := {&"light": 0.0 if "--mh-hair-light=off" in OS.get_cmdline_user_args() else 1.0,
		&"hair_tilt": 0.035, &"hair_rough": 0.5, &"hair_rough_second": 0.6, &"hair_sheen": 1.0, &"hair_second": 1.6, &"beard": 0.5}
const MH_BEARD: Array[String] = ["beard", "mustache"]
const MH_HAIR_DIALS: Array[StringName] = [&"hair_tilt", &"hair_rough", &"hair_rough_second", &"hair_sheen", &"hair_second"]
const MH_GROOM_ENGINE_SHADER := preload("res://src/bodies/shaders/body_groom_mh_engine.gdshader")
## His eyes (#2126): the sclera's roughness under the tear film, the cornea's clearcoat (amount,
## roughness) and how dark the lids' shadow gets on the whites; #2108's values. Tried and judged
## worse (the rounds above): the sclera at 0.3 dulled the lamp's catchlight; the coat at 1.0/0.03
## over a 0.07 sclera smeared it (likely: the coat's highlight sub-pixel, spread by FSR2), where
## #2108's is a crisp point.
static var mh_eye := {&"cornea_coat": 0.4, &"cornea_roughness": 0.08, &"sclera_roughness": 0.1,
		&"lid_shadow": 0.75, &"lid_shadow_shell": 0.3,
		&"wet": 0.0 if "--mh-eye-wet=off" in OS.get_cmdline_user_args() else 1.0,
		&"cornea_ior": 1.336, &"chamber_depth": 0.06, &"limbal": 0.55, &"limbal_width": 0.22,
		&"iris_concave": 0.45, &"iris_gain": 1.5, &"sclera_wrap": 0.2,
		&"shade_upper": 0.8, &"shade_upper_reach": 0.55, &"shade_lower": 0.35, &"shade_lower_reach": 0.3,
		&"shade_corner": 0.6, &"shade_corner_reach": 0.2, &"tear_gloss": 0.24, &"tear_roughness": 0.32, &"tear_corner": 0.12,
		&"tear_broken": 0.75}
## (#2127 step 2) His wet eyes ("wet" 0, or `--mh-eye-wet=off` after the `--`: as before it, the judge's):
## the cornea bends what's seen through it (cornea_ior, the iris chamber_depth under it in UV: his own
## eyes measured) over a dished iris (iris_concave, iris_gain x its dark map), the limbal ring (limbal, limbal_width of the iris);
## and, where his model has Unreal's overlay meshes (the Studio's <build>_eyes.glb), the lids' shadow over
## the eye (shade_*) with the shadow baked on the eyeball eased to lid_shadow_shell, and the tear line.
const MH_EYE_DIALS := {
	"eyes": [&"cornea_coat", &"cornea_roughness", &"sclera_roughness", &"lid_shadow", &"cornea_ior",
			&"chamber_depth", &"limbal", &"limbal_width", &"iris_concave", &"iris_gain", &"sclera_wrap"],
	"eyeshade": [&"shade_upper", &"shade_upper_reach", &"shade_lower", &"shade_lower_reach",
			&"shade_corner", &"shade_corner_reach"],
	"tearline": [&"tear_gloss", &"tear_roughness", &"tear_corner", &"tear_broken"],
}


static func _mh_wet() -> bool:
	return float(mh_eye.get(&"wet", 1.0)) > 0.0


## A MetaHuman's piece with the Character Studio's material (#2108; body_skin.gdshaderinc's MetaHuman
## path, so his wounds, pallor and gore are every man's): his skin and head (SRMF, his normal map and
## the pores, subsurface scattering), his eyes (the iris through the cornea, the lids' shadow) and his
## grooms (coverage blended, the strands' sheen along his flow maps). Null for his clothes and teeth
## and for any man not a MetaHuman (PeopleBodies.is_metahuman): those keep _piece_material.
func _mh_material(shape: String, base: StandardMaterial3D, data: Dictionary, double_sided: bool, cuts: Dictionary) -> ShaderMaterial:
	if not data.has("mh_maps") or not mh_studio_materials:
		return null
	var maps: Dictionary = (data.mh_maps as Dictionary).get(shape, {})
	var shader: Shader
	var skin := shape == "skin" or shape == "head"
	if skin and float(mh_skin.get(&"light", 1.0)) <= 0.0:
		shader = MH_SKIN_DOUBLE_ENGINE_SHADER if double_sided else MH_SKIN_ENGINE_SHADER
	elif skin:
		shader = MH_SKIN_DOUBLE_SHADER if double_sided else MH_SKIN_SHADER
	elif shape == "eyes":
		shader = MH_EYE_SHADER if _mh_wet() else MH_EYE_ENGINE_SHADER
	elif shape == "eyeshade":
		shader = MH_EYESHADE_SHADER
	elif shape == "tearline":
		shader = MH_TEARLINE_SHADER
	elif cuts.has(shape):
		shader = MH_GROOM_SHADER if float(mh_hair.get(&"light", 1.0)) > 0.0 else MH_GROOM_ENGINE_SHADER
	else:
		return null
	var m := ShaderMaterial.new()
	m.shader = shader
	if shape in PeopleBodies.MH_EYE_OVERLAYS:
		# (#2127) His eyes' overlays: their own dials and his wounds, no texture. Drawn before the lashes
		# and brows (blended too), the lids' shadow under the tears' shine.
		m.set_shader_parameter(&"reduced_gore", Settings.reduced_gore)
		m.set_shader_parameter(&"use_custom_pos", true)
		for k: StringName in MH_EYE_DIALS[shape]:
			m.set_shader_parameter(k, mh_eye[k])
		m.render_priority = -2 if shape == "eyeshade" else -1
		return m
	m.set_shader_parameter(&"albedo_tex", base.albedo_texture)
	m.set_shader_parameter(&"tint", base.albedo_color)
	m.set_shader_parameter(&"uv_scale", base.uv1_scale.x)
	m.set_shader_parameter(&"roughness_value", base.roughness)
	m.set_shader_parameter(&"reduced_gore", Settings.reduced_gore)
	m.set_shader_parameter(&"use_uv", true)
	m.set_shader_parameter(&"use_custom_pos", true)
	if maps.get("normal") is Texture2D:
		m.set_shader_parameter(&"normal_tex", maps.normal)
		m.set_shader_parameter(&"has_normal", true)
	if skin:
		if maps.get("srmf") is Texture2D:
			m.set_shader_parameter(&"srmf_tex", maps.srmf)
			m.set_shader_parameter(&"has_srmf", true)
		if data.get("pores") is Texture2D:
			m.set_shader_parameter(&"pore_tex", data.pores)
			m.set_shader_parameter(&"has_pores", true)
		m.set_shader_parameter(&"pore_tile", mh_skin[&"pore_tile_head" if shape == "head" else &"pore_tile_body"])
		for k: StringName in MH_SKIN_DIALS:
			m.set_shader_parameter(k, mh_skin[k])
		m.set_shader_parameter(&"skin_lut", SKIN_LUT)
		m.set_shader_parameter(&"has_lut", true)
		if maps.get("cavity") is Texture2D:
			m.set_shader_parameter(&"cavity_tex", maps.cavity)
			m.set_shader_parameter(&"has_cavity", true)
		if shape == "head" and maps.get("wrinkle_a") is Texture2D:
			# Unreal's wrinkle maps and their region masks (#2109's export): driven by set_wrinkles.
			for k: String in ["wrinkle_tex_a", "wrinkle_mask_a", "wrinkle_tex_b", "wrinkle_mask_b"]:
				var key := k.replace("_tex", "")
				if maps.get(key) is Texture2D:
					m.set_shader_parameter(StringName(k), maps[key])
			m.set_shader_parameter(&"has_wrinkles", true)
			_mh_wrinkled.append(m)
	elif shape == "eyes":
		for k: StringName in MH_EYE_DIALS.eyes:
			m.set_shader_parameter(k, mh_eye[k])
		if _mh_wet() and (data.shapes as Dictionary).has("eyeshade"):
			# The shell shades the eye now, and stays with the lids as it turns: less baked on the eyeball.
			m.set_shader_parameter(&"lid_shadow", mh_eye[&"lid_shadow_shell"])
	elif shader == MH_GROOM_SHADER or shader == MH_GROOM_ENGINE_SHADER:
		for k: StringName in MH_HAIR_DIALS:
			# (his beard and mustache weaker: as strong as his hair they went blond under a lamp)
			var less := float(mh_hair[&"beard"]) if shape in MH_BEARD and k in [&"hair_sheen", &"hair_second"] else 1.0
			m.set_shader_parameter(k, float(mh_hair[k]) * less)
		m.set_shader_parameter(&"groom_density", float(mh_groom_density.get(shape, 1.0)))
		m.set_shader_parameter(&"groom_soften", float(mh_groom_soften.get(shape, 0.0)))
		m.set_shader_parameter(&"groom_edge", float(mh_groom_edge.get(shape, 0.0)))
		if maps.get("flow") is Texture2D:
			m.set_shader_parameter(&"flow_tex", maps.flow)
			m.set_shader_parameter(&"has_flow", true)
	return m


## Which of his face's shapes wrinkle each region of Unreal's two wrinkle masks (#2127): a region's
## weight is the largest of its shapes'. Placeholders on FaceLife's own expressions until #2109's
## export names MetaHuman's (browRaiseIn, browDown, eyeSquint, noseWrinkle, mouthSmile...).
static var mh_wrinkle_drive := {
	&"wrinkle_a": [[&"brows_up"], [&"brows_down", &"scowl"], [&"squint", &"smile"], [&"scowl"]],
	&"wrinkle_b": [[&"smile", &"smile_l", &"smile_r"], [], [], []],
}


func has_wrinkles() -> bool:
	return not _mh_wrinkled.is_empty()


## His wrinkles from his face's shapes now (name -> 0..1; FaceLife each tick), by mh_wrinkle_drive.
func set_wrinkles(shapes: Dictionary) -> void:
	if _mh_wrinkled.is_empty():
		return
	for param: StringName in mh_wrinkle_drive:
		var regions: Array = mh_wrinkle_drive[param]
		var v := Vector4.ZERO
		for r in mini(regions.size(), 4):
			var top := 0.0
			for n: StringName in regions[r]:
				top = maxf(top, float(shapes.get(n, 0.0)))
			v[r] = clampf(top, 0.0, 1.0)
		for m in _mh_wrinkled:
			m.set_shader_parameter(param, v)


## Glossy eyeballs on the head piece (the shader's rest positions are head-centred).
func _wet_eyes(m: ShaderMaterial) -> void:
	_face_mats.append(m)
	var centre := anatomy.segment_center(&"head")
	var r := anatomy.structure(&"eye_r")
	var l := anatomy.structure(&"eye_l")
	if r.is_empty() or l.is_empty():
		return
	m.set_shader_parameter(&"eye_r_pos", (r.a as Vector3) - centre)
	m.set_shader_parameter(&"eye_l_pos", (l.a as Vector3) - centre)
	# The eyeball and a hair of the lids round it.
	m.set_shader_parameter(&"eye_radius", float(r.radius) + 0.002)
	# His painted whites brightened as his model's report asks (the characters session's men).
	m.set_shader_parameter(&"eye_gain", float(PeopleBodies.report(body_model).get("eye_gain", 1.0)))
	# His face weathered and stern as his model's report asks (body_skin.gdshaderinc face_*; the
	# art session's, 2026-10-13).
	var face: Variant = PeopleBodies.report(body_model).get("weathered", {})
	if not face is Dictionary:
		face = {}
	var skin: Array = face.get("skin", [1.0, 1.0, 1.0])
	m.set_shader_parameter(&"face_skin", Vector3(skin[0], skin[1], skin[2]))
	for k in ["brows", "frown", "sockets", "whites"]:
		m.set_shader_parameter(StringName("face_" + k), float(face.get(k, 0.0)))


## Every mesh showing a body part: the generated skin and clothes pieces, and whatever hangs on
## its visual node (fingers, the gun, the inside once it's opened).
func body_meshes(segment: StringName) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi in segment_pieces.get(segment, []):
		out.append(mi)
	var vis: Node3D = visuals.get(segment)
	if vis:
		for mi in vis.find_children("*", "MeshInstance3D", true, false):
			out.append(mi as MeshInstance3D)
	return out


## After an amputation nothing may stretch across the lost joint: the lost limb's pieces and the
## stump's follow their own parts only. The rest of him goes on skinned across his joints (all of
## him going rigid opened every seam as he lay: a flap of shoulder by his head, a gap at the neck;
## experiments/body_lab, the check's stumps). With no segment, every piece.
func _stop_skinning_across_joints(segment := &"") -> void:
	_unmerge()
	var which: Array[StringName] = []
	if segment != &"":
		which = anatomy.segments_below(segment)
		which.append(anatomy.segments[segment].parent)
	for sid: StringName in segment_pieces:
		if segment != &"" and not which.has(sid):
			continue
		for mi: MeshInstance3D in segment_pieces[sid]:
			if is_instance_valid(mi) and _rigid_meshes.has(mi):
				mi.mesh = _rigid_meshes[mi]


## A generated garment's own baked pixel texture (UVs 0..1 over it, not metres).
func _baked_cloth(what: String, tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "%s:%s:baked" % [body_model, what]
	m.albedo_texture = tex
	m.texture_filter = PixelArt.texture_filter()
	m.roughness = 0.95
	m.uv1_scale = Vector3.ONE
	return m


func _cloth(what: String, colour: Color, style: StringName, cull_back := true) -> StandardMaterial3D:
	var key := "%s:%s" % [person_id, what]
	return PeopleArt.material(key, PeopleArt.cloth(key, colour, rng_seed * 7 + what.length(), style), 0.95, cull_back)


## Bones follow the parts (hitboxes while standing, ragdoll pieces when limp). `placed`: the
## parts' global transforms already read this tick (segment -> Transform3D; _track_carry's).
func _update_skeleton(placed := {}, dt := 0.0) -> void:
	if skeleton == null:
		return
	var rig_native := flat_skeleton and native_rig and rig_core != null
	# Native (step 5c): his 17 bones set by rig_core from his parts' places at his queue (the same
	# places as `placed`: _track_carry read them just now), then his rig. Else (no plugin, not
	# registered) the 17 here, and his rig flat.
	if rig_native and native_bones:
		var pelvis := _skel_rig_native(dt, 2 if placed.is_empty() else 1)
		if not is_nan(pelvis.x):
			_pose_fingers()
			if limp or is_inf(pelvis.x):
				_keep_in_cull_box(skeleton.global_transform.affine_inverse())
			else:
				_keep_in_cull_box(Transform3D.IDENTITY, pelvis)
			return
	var inv := skeleton.global_transform.affine_inverse()
	var flat := flat_skeleton
	if flat and _skel_poses.size() != skeleton.get_bone_count():
		_skel_poses.resize(skeleton.get_bone_count())
	for i in _bone_parts.size():
		var sid := _bone_parts[i]
		var pose: Transform3D
		if placed.has(sid):
			pose = inv * (placed[sid] as Transform3D)
		else:
			var part: Node3D = parts.get(sid)
			if part != null and is_instance_valid(part) and part.is_inside_tree():
				pose = inv * part.global_transform
			else:
				if flat:
					_skel_poses[i] = skeleton.get_bone_pose(i)  # not moved: the rig reads it as it is
				continue
		skeleton.set_bone_pose(i, pose)
		if flat:
			_skel_poses[i] = pose
	if rig_native and not native_bones and not is_nan(_skel_rig_native(dt, 0).x):
		pass  # (the A/B's before: the 17 here, the rig native)
	elif flat:
		_skel_rig_pose(dt)
	else:
		_pose_deform(dt)
		PeopleBodies.pose_shoulders(skeleton, _shoulders)
	_pose_fingers()
	_keep_in_cull_box(inv)


# --- His deform rig and shoulder helpers, flat (sixty-people step 5) ---------------------------

## The A/B switch (perf_bench `--flat-ab`): on, the deform rig's and shoulder helpers' poses are
## worked out flat (`_skel_rig_pose`) from the 17 bones' poses as he just set them; off, as before
## (`DeformRig.pose`, `PeopleBodies.pose_shoulders`: each bone's pose read back from the skeleton,
## the maths through a script's functions). The same bones either way (tests/test_people_tick.gd).
static var flat_skeleton := true
## Bone index -> its pose this tick: the 17 as set, those of the rig worked out from them.
var _skel_poses: Array[Transform3D] = []
## The deform rig (DeformRig.Bone) and the shoulder helpers (PeopleBodies.ShoulderBone) as his own
## packed arrays (`_skel_rig`, taken once and again if his rig changes), so the maths is a flat run
## of his own members and locals, with no other object's fields read and no script function called.
## (Flat, it's about half the time; it was written for the worker pool, where a script's calls and
## other objects' fields take a shared name's count, and Transform3D and Basis values the engine's
## shared allocator, on every worker at once: four workers ran it slower than one. docs/briefs/
## sixty-people.md step 5.)
var _skel_rig_n := -1
var _dr_bone := PackedInt32Array()
var _dr_kind := PackedInt32Array()
var _dr_side := PackedInt32Array()
var _dr_parent := PackedInt32Array()
var _dr_child := PackedInt32Array()
var _dr_pivot := PackedVector3Array()
var _dr_axis := PackedVector3Array()
var _dr_hang := PackedVector3Array()
var _dr_share := PackedFloat32Array()
var _dr_rest: Array[Transform3D] = []
var _dr_punrest: Array[Transform3D] = []
var _dr_cunrest: Array[Transform3D] = []
var _sh_bone := PackedInt32Array()
var _sh_chest := PackedInt32Array()
var _sh_arm := PackedInt32Array()
var _sh_pivot := PackedVector3Array()
var _sh_share := PackedFloat32Array()
var _sh_rest: Array[Transform3D] = []
var _sh_cunrest: Array[Transform3D] = []
var _sh_aunrest: Array[Transform3D] = []
## A shoulder helper's chest bone that neither the 17 nor the rig sets (read from the skeleton).
var _sh_read := PackedInt32Array()
## The tuning's clavicle numbers, taken once a physics frame for everyone (SkeletonTuning:
## clav_blend, clav_raise_from, clav_rise_per_deg, clav_drop_max, clav_rise_max,
## clav_forward_per_reach, clav_back_per_deg, clav_back_max, clav_forward_max).
static var _skel_tn := PackedFloat32Array()
static var _skel_tn_frame := -1


## The rig's numbers into his packed arrays.
func _skel_rig() -> void:
	_skel_rig_n = _deform.size() * 100 + _shoulders.size()
	for arr: Variant in [_dr_bone, _dr_kind, _dr_side, _dr_parent, _dr_child, _dr_pivot, _dr_axis, _dr_hang,
			_dr_share, _dr_rest, _dr_punrest, _dr_cunrest, _sh_bone, _sh_chest, _sh_arm, _sh_pivot,
			_sh_share, _sh_rest, _sh_cunrest, _sh_aunrest, _sh_read]:
		arr.clear()
	for e in _deform:
		_dr_bone.append(e.bone)
		_dr_kind.append(e.kind)
		_dr_side.append(e.side)
		_dr_parent.append(e.parent)
		_dr_child.append(e.child)
		_dr_pivot.append(e.pivot)
		_dr_axis.append(e.axis)
		_dr_hang.append(e.hang)
		_dr_share.append(e.share)
		_dr_rest.append(e.rest)
		_dr_punrest.append(e.parent_unrest)
		_dr_cunrest.append(e.child_unrest)
	for e in _shoulders:
		_sh_bone.append(e.bone)
		_sh_chest.append(e.chest)
		_sh_arm.append(e.arm)
		_sh_pivot.append(e.pivot)
		_sh_share.append(e.share)
		_sh_rest.append(e.rest)
		_sh_cunrest.append(e.chest_unrest)
		_sh_aunrest.append(e.arm_unrest)
		if e.chest >= _bone_parts.size() and not _dr_bone.has(e.chest):
			_sh_read.append(e.chest)


## The clavicle numbers of the tuning, taken once a physics frame (`_skel_tn`).
static func skel_tuning() -> PackedFloat32Array:
	var f := Engine.get_physics_frames()
	if f != _skel_tn_frame or _skel_tn.is_empty():
		_skel_tn_frame = f
		var t := SkeletonTuning.shared()
		_skel_tn = PackedFloat32Array([t.clav_blend, t.clav_raise_from, t.clav_rise_per_deg, t.clav_drop_max,
				t.clav_rise_max, t.clav_forward_per_reach, t.clav_back_per_deg, t.clav_back_max, t.clav_forward_max])
	return _skel_tn


# --- His rig, native (sixty-people step 5b, #1496) ----------------------------------------------

## The plugin's RigCore (rig.rs): every man's deform rig and shoulder helpers, the maths of
## `_skel_rig_pose` in Rust. Without the plugin (the web build) or with `--rig-core=script`, null,
## and the flat GDScript does it.
static var rig_core: Object = ClassDB.instantiate(&"RigCore") \
		if ClassDB.class_exists(&"RigCore") and not "--rig-core=script" in OS.get_cmdline_user_args() else null
## The A/B switch (perf_bench `--rig-ab`): on, the rig native (with `flat_skeleton`); off, flat GDScript.
static var native_rig := true
## The A/B switch (perf_bench `--bones-ab`, step 5c): on, his 17 bones set by rig_core too; off, by
## the loop in `_update_skeleton` (the rig still native).
static var native_bones := true
## Step 5d (#1515): a man wholly on his library clip (most standing and walking men) has his joints set
## by the plain path, `_pose_writes_lib`: the same sets as the general loop, which stays for everyone
## else and for the A/B (`perf_bench --pose-ab`).
static var flat_pose := true
## Step 14 (#1700): the A/B switches of a full man's tick made cheaper. `quiet_fingers` (perf_bench
## `--quiet-fingers-ab`): a drawn finger his skinned hand hides isn't told when it moves (30 a man, each
## move a notification and the renderer's transform; shown again when it flies, placed then).
static var quiet_fingers := true
## `lean_pose` (`--lean-pose-ab`): his pose maths keeps each joint's flinch entry and changes it in place,
## and leaves a flinch at rest alone (it made a new list and wrote it back, every joint every tick).
static var lean_pose := true
## Step 18 (#1762, `--sparse-leans-ab`): what's on top of a native man's pose (his leans: the head
## turned to look, a gesture, a stumble, favouring) summed from the keys the lists have (most lean only
## the head), not 4-5 gets for each of the 17 joints: on the workers, his job's leans; on the main
## thread, his writes'. The same sums, in the same order (`_leans_packed`).
static var sparse_leans := true
## While PeopleTick runs everyone's tick (`rig_batch_open`), a standing man is only queued, and
## PeopleTick poses every queued man's rig in one call after the last tick (`rig_batch_run`). Else
## (limp, a test, a pose set outside the tick) his rig is posed there and then.
static var _rig_batch := false
## His id in rig_core (-1: not registered); his rig's `_skel_rig_n` when he was; `_parts_made` when
## his parts were given it (`set_parts`).
var _rig_id := -1
var _rig_n := -1
var _rig_parts := -1
## Counts each time his parts are made anew (built, limp, up again): rig_core is given them again.
var _parts_made := 0


static func rig_batch_open() -> void:
	_rig_batch = rig_core != null


## Every queued man's rig posed and set (PeopleTick, after everyone's tick).
static func rig_batch_run() -> void:
	_rig_batch = false
	if rig_core != null:
		rig_core.run(DeformRig.on, skel_tuning())


## Him registered with rig_core (again when his rig has changed): his packed arrays.
func _rig_register() -> void:
	if _skel_rig_n != _deform.size() * 100 + _shoulders.size():
		_skel_rig()
	if _rig_id >= 0:
		rig_core.remove(_rig_id)
	var dr_i := PackedInt32Array()
	var dr_f := PackedFloat32Array()
	var lifts := PackedVector2Array()
	for k in _dr_bone.size():
		dr_i.append_array([_dr_bone[k], _dr_kind[k], _dr_side[k], _dr_parent[k], _dr_child[k]])
		var p := _dr_pivot[k]
		var a := _dr_axis[k]
		var h := _dr_hang[k]
		dr_f.append_array([p.x, p.y, p.z, a.x, a.y, a.z, h.x, h.y, h.z, _dr_share[k]])
		for t: Transform3D in [_dr_rest[k], _dr_punrest[k], _dr_cunrest[k]]:
			dr_f.append_array(_twelve(t))
		lifts.append(_deform[k].lift)
	var sh_i := PackedInt32Array()
	var sh_f := PackedFloat32Array()
	for k in _sh_bone.size():
		sh_i.append_array([_sh_bone[k], _sh_chest[k], _sh_arm[k]])
		var p := _sh_pivot[k]
		sh_f.append_array([p.x, p.y, p.z, _sh_share[k]])
		for t: Transform3D in [_sh_rest[k], _sh_cunrest[k], _sh_aunrest[k]]:
			sh_f.append_array(_twelve(t))
	_rig_id = rig_core.add(skeleton, dr_i, dr_f, sh_i, sh_f, lifts)
	_rig_n = _skel_rig_n
	_rig_parts = -1
	if _rig_id < 0:
		push_error("%s: rig_core refused his rig" % name)


## A transform as rig.rs takes it: its basis' rows, then its origin.
static func _twelve(t: Transform3D) -> PackedFloat32Array:
	var b := t.basis
	return PackedFloat32Array([b.x.x, b.y.x, b.z.x, b.x.y, b.y.y, b.z.y, b.x.z, b.y.z, b.z.z,
			t.origin.x, t.origin.y, t.origin.z])


## His 17 bones set by rig_core now (`bones`: RigCore.queue's 1, from his tick's places, or 2, only
## parts in the tree) and his rig's poses queued for PeopleTick's one call, or posed now
## (`_rig_batch`). His pelvis in the skeleton's space (RigCore.queue: +INF, work it out), or NaN if
## rig_core hasn't him (nothing set: the script does it all).
func _skel_rig_native(dt: float, bones: int) -> Vector3:
	if _rig_id < 0 or _rig_n != _deform.size() * 100 + _shoulders.size():
		_rig_register()
		if _rig_id < 0:
			return Vector3(NAN, NAN, NAN)
	if _rig_parts != _parts_made:
		var nodes := []
		for sid in _bone_parts:
			var part: Variant = parts.get(sid)
			nodes.append(part if part is Node3D and is_instance_valid(part) else null)
		rig_core.set_parts(_rig_id, nodes, _bone_parts.find(&"pelvis"))
		_rig_parts = _parts_made
	var drive := PackedFloat32Array()
	if DeformRig.on and not _deform.is_empty():
		var d := _deform_drive()
		var ex: Array = d[0]
		var cq: Array = d[1]
		var cw: Array = d[2]
		var q0: Quaternion = cq[0] if cq[0] is Quaternion else Quaternion.IDENTITY
		var q1: Quaternion = cq[1] if cq[1] is Quaternion else Quaternion.IDENTITY
		var w0 := float(cw[0]) if cq[0] is Quaternion else 0.0
		var w1 := float(cw[1]) if cq[1] is Quaternion else 0.0
		var e0: Vector2 = ex[0]
		var e1: Vector2 = ex[1]
		if e0 != Vector2.ZERO or e1 != Vector2.ZERO or w0 != 0.0 or w1 != 0.0:
			drive = PackedFloat32Array([e0.x, e0.y, e1.x, e1.y, q0.x, q0.y, q0.z, q0.w, q1.x, q1.y, q1.z, q1.w, w0, w1])
	var pelvis: Vector3 = rig_core.queue(_rig_id, dt, drive, bones)
	if is_nan(pelvis.x):
		return pelvis
	if not _rig_batch:
		rig_core.run(DeformRig.on, skel_tuning())
	return pelvis


## The deform rig's poses and the shoulder helpers', set, from the 17 in `_skel_poses`: the maths
## of `DeformRig.bone_pose` (with `twist_of`, `clavicle_turn`) and `PeopleBodies.shoulder_pose`,
## inline (change both). A clavicle's lift (the rig's one state) stays on his DeformRig.Bone.
func _skel_rig_pose(dt: float) -> void:
	if _skel_rig_n != _deform.size() * 100 + _shoulders.size():
		_skel_rig()
	var tn := skel_tuning()
	var on := DeformRig.on
	var extra := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	var clip: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var clip_w := PackedFloat32Array([0.0, 0.0])
	if on and not _deform.is_empty():
		var d := _deform_drive()
		for k in 2:
			extra[k] = d[0][k]
			if d[1][k] is Quaternion:
				clip[k] = d[1][k]
				clip_w[k] = float(d[2][k])
	for k in _dr_bone.size():
		var mp := _skel_poses[_dr_parent[k]] * _dr_punrest[k]
		var mc := _skel_poses[_dr_child[k]] * _dr_cunrest[k]
		var kind := _dr_kind[k]
		var pose_k: Transform3D
		if not on:
			pose_k = (mc if kind == 1 else mp) * _dr_rest[k]
		else:
			var rel := (mp.basis.inverse() * mc.basis).get_rotation_quaternion()
			var turn: Quaternion
			if kind == 0:
				var side := _dr_side[k]
				var e := _deform[k]
				var want := extra[side] if side < 2 else Vector2.ZERO
				var lift := want if dt <= 0.0 else e.lift.lerp(want, clampf(dt * tn[0], 0.0, 1.0))
				e.lift = lift
				# (`DeformRig.clavicle_turn`.)
				var arm := rel * _dr_hang[k]
				var raise := rad_to_deg(acos(clampf(-arm.y, -1.0, 1.0)))
				var past := maxf(0.0, raise - tn[1])
				var rise := clampf(past * tn[2] + lift.x, -tn[3], tn[4])
				var fwd := clampf(-arm.z * tn[5] - past * tn[6] + lift.y, -tn[7], tn[8])
				var axis := _dr_axis[k]
				var up_axis := axis.cross(Vector3.UP).normalized()
				var fwd_axis := axis.cross(Vector3.FORWARD).normalized()
				turn = Quaternion(fwd_axis, deg_to_rad(fwd)) * Quaternion(up_axis, deg_to_rad(rise))
				var cw := clip_w[side] if side < 2 else 0.0
				if cw > 0.0:
					turn = turn.slerp(clip[side], clampf(cw, 0.0, 1.0))
			else:
				# (`DeformRig.twist_of`.)
				var axis := _dr_axis[k]
				var v := Vector3(rel.x, rel.y, rel.z)
				var p := axis * v.dot(axis)
				var tw := Quaternion(p.x, p.y, p.z, rel.w)
				if tw.length_squared() < 1e-12:
					tw = Quaternion.IDENTITY
				else:
					tw = tw.normalized()
					if tw.w < 0.0:
						tw = -tw
				var share := _dr_share[k]
				turn = (rel * tw.inverse()) * Quaternion.IDENTITY.slerp(tw, share) if kind == 1 \
						else Quaternion.IDENTITY.slerp(tw, share)
			var b := Basis(turn)
			var pivot := _dr_pivot[k]
			pose_k = (mp * Transform3D(b, pivot - b * pivot)) * _dr_rest[k]
		_skel_poses[_dr_bone[k]] = pose_k
		skeleton.set_bone_pose(_dr_bone[k], pose_k)
	for c in _sh_read:
		_skel_poses[c] = skeleton.get_bone_pose(c)
	for k in _sh_bone.size():
		# (`PeopleBodies.shoulder_pose`.)
		var mc := _skel_poses[_sh_chest[k]] * _sh_cunrest[k]
		var rel := mc.affine_inverse() * (_skel_poses[_sh_arm[k]] * _sh_aunrest[k])
		var share := _sh_share[k]
		var b := Basis(Quaternion.IDENTITY.slerp(rel.basis.get_rotation_quaternion(), share))
		var pivot := _sh_pivot[k]
		var part := Transform3D(b, pivot + (rel * pivot - pivot) * share - b * pivot)
		var pose_k := mc * part * _sh_rest[k]
		_skel_poses[_sh_bone[k]] = pose_k
		skeleton.set_bone_pose(_sh_bone[k], pose_k)


## His skin's culling box (each skin mesh's custom_aabb, in the skeleton's space, which is his
## root's): the renderer draws the skin only while this box is on screen. Standing, his parts are
## posed about his root and CULL_BOX holds them; limp, the ragdoll takes them where it goes (a
## blast's throw, his stride carried on, down a slope or a stair, dragged off) while the root stays
## where he fell, so the box follows them (#562: a body thrown 14 m wasn't drawn looking straight at
## it with where he fell behind the camera).
const CULL_BOX := AABB(Vector3(-3, -2, -3), Vector3(6, 5, 6))
## Past his parts' centres (a limb's half, a hat), and the room the box is given each time it's moved.
const CULL_MARGIN := 0.6
const CULL_ROOM := 2.0
var _cull_box := CULL_BOX


## Moves the box when a part is outside it: every part while he's limp (each frame), else his
## pelvis (each tick: a man got up away from where he fell, a crawl).
## `pelvis`: his pelvis in the skeleton's space when it's known (RigCore.queue's, standing), else
## read from his parts with `inv`.
func _keep_in_cull_box(inv: Transform3D, pelvis := Vector3.INF) -> void:
	var inside := _cull_box.grow(-CULL_MARGIN)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var out := false
	if pelvis != Vector3.INF:
		out = not inside.has_point(pelvis)
		lo = pelvis
		hi = pelvis
	else:
		for sid: StringName in (parts.keys() if limp else [&"pelvis"]):
			var part: Node3D = parts.get(sid)
			if part == null or not is_instance_valid(part) or not part.is_inside_tree():
				continue
			var p := inv * part.global_position
			out = out or not inside.has_point(p)
			lo = lo.min(p)
			hi = hi.max(p)
	if not out:
		return
	if not limp:
		# Only the pelvis was asked: the box goes back round him as he stands, about it.
		lo = Vector3(lo.x, 0.0, lo.z) + CULL_BOX.position
		hi = lo + CULL_BOX.size
	_cull_box = AABB(lo, hi - lo).grow(CULL_MARGIN + CULL_ROOM)
	for mi: Node in skeleton.get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).custom_aabb.size != Vector3.ZERO:
			(mi as MeshInstance3D).custom_aabb = _cull_box


## A skinned hand's finger bones (the characters session's skinned hands,
## docs/briefs/skinned-hands.md): after the anatomy's, each resting at his model's own finger
## joint (its report's finger_bones); the finger nodes still curl, grip and come off, and each
## bone takes its node's bend about its own joint (_pose_fingers). Each hangs from the bone before
## it in the skeleton (the knuckle from the hand), so it's set only when its finger bends. None
## for other models.
var _finger_rig: Array[FingerBone] = []
## A Studio man's shoulder helpers (PeopleBodies.shoulder_share), posed after his bones.
var _shoulders: Array[PeopleBodies.ShoulderBone] = []
## The fuller skeleton's deform bones (DeformRig, #696): clavicles and twist bones, posed after his
## 17 bones from them, before the shoulder helpers. Shape the skin only.
var _deform: Array[DeformRig.Bone] = []
## Whether his skin is weighted to his finger bones (a skinned hand: the Studio's men's report
## `finger_bones`, or his model's own weights): then the drawn fingers are hidden. Every man has the
## finger bones in his skeleton (#696); without skinned hands nothing of his skin follows them.
var skinned_fingers := false


## The deform bones from his 17 as posed: the pose's own clavicle lift (POSES' clavicle_r/l keys,
## [rise, forward, -] degrees) and a clip's clavicle channel, if it has one, over the drive from his
## arms: the library layer's (#715; with its weight, the side's crossing share and his upper arm's
## injury hold, as his arm takes it) under a played clip's (with its weight, as the joints); none of
## it while he's limp (the arms' drive still is).
func _pose_deform(dt: float) -> void:
	if _deform.is_empty():
		return
	var d := _deform_drive()
	DeformRig.pose(skeleton, _deform, d[0], d[1], 0.0, dt, null, d[2])


## What drives his clavicles this tick, [extra lift a side, a clip's turn a side, its weight a
## side], from his pose and clips (his own data only: the skeleton's half on a worker reads it).
## DeformRig.CLAVICLES' arms, in its order.
const CLAVICLE_ARMS: Array[StringName] = [&"upper_arm_r", &"upper_arm_l"]


func _deform_drive() -> Array:
	var target: Dictionary = POSES.get(pose, {}) if not limp else {}
	var extra := [Vector2.ZERO, Vector2.ZERO]
	for k in 2:
		var v: Variant = target.get(DeformRig.CLAVICLES[k])
		if v is Vector3:
			extra[k] = Vector2((v as Vector3).x, (v as Vector3).y)
	var clip := [null, null]
	var ws := [0.0, 0.0]
	if not limp:
		var cw := clampf(_clip_w, 0.0, 1.0)
		var lw := _lib.w if _lib != null and not _pose_lib.is_empty() else 0.0
		for k in 2:
			var cid: StringName = DeformRig.CLAVICLES[k]
			var pq: Variant = _pose_played.get(cid) if cw > 0.0 else null
			var lq: Variant = _pose_lib.get(cid) if lw > 0.0 else null
			var lk := 0.0
			if lq != null:
				lk = lw * float(_lib.clav_k.get(cid, 1.0)) * (1.0 - clampf(float(_injury_w.get(CLAVICLE_ARMS[k], 0.0)), 0.0, 1.0))
			if pq != null and lk > 0.0:
				# Both: the library's under the played clip's, as the joints are layered.
				clip[k] = (lq as Quaternion).slerp(pq, cw)
				ws[k] = lk + (1.0 - lk) * cw
			elif pq != null:
				clip[k] = pq
				ws[k] = cw
			elif lk > 0.0:
				# The played clip leads his arm without a channel: the drive takes it back as it comes on.
				clip[k] = lq
				ws[k] = lk * (1.0 - cw)
	return [extra, clip, ws]


## One skinned finger bone: what it follows and the numbers its bend takes, worked out once (a
## string test and a Dictionary walk a bone a frame were ~1 ms of the people's frame; more-cores
## step 2); set only when the finger node's angle changes.
class FingerBone:
	var bone: int
	var parent: int
	var local: Transform3D  ## its rest on its parent bone's
	var fid: StringName
	var k: int
	var thumb: bool
	var sx: float  ## the side's sign
	var rest: float  ## the relaxed bend (radians)
	var gain: float  ## the fist's gain on the node's angle
	var z := NAN  ## the finger node's angle it was last set for (INF: shot off)
	var open := false  ## whether it was last set for open hands (hands up)


func _add_finger_bones(data: Dictionary, skin: Skin, rests: Array[Transform3D]) -> void:
	var fb: Dictionary = data.get("finger_bones", {})
	skinned_fingers = not fb.is_empty() or bool((data.get("skeleton", {}) as Dictionary).get("fingers", false))
	if fb.is_empty():
		# Every man's skeleton has them (#696): at the anatomy's fingers, for a skin not weighted to them.
		fb = PeopleBodies.anatomy_finger_bones(anatomy)
	if fb.is_empty():
		return
	var last := {}
	var rest_of := {}  ## bone -> its rest in the skeleton's space
	var anat_fb := PeopleBodies.anatomy_finger_bones(anatomy)
	# A model whose hands are already curled at rest (a MetaHuman's) takes less of the relaxed curl
	# (its report's `finger_rest_curl`, 0..1; the Rodin men's straight fingers all of it).
	var relax := float(PeopleBodies.report(body_model).get("finger_rest_curl", 1.0))
	for name: String in data.get("finger_bone_names", PeopleBodies.finger_bone_names()):
		if not fb.has(name) and not anat_fb.has(name):
			return
		var r: Dictionary = fb[name] if fb.has(name) else anat_fb[name]
		var o: Array = r.origin
		var b: Array = r.basis
		var rest := Transform3D(Basis(Vector3(b[0][0], b[0][1], b[0][2]), Vector3(b[1][0], b[1][1], b[1][2]),
				Vector3(b[2][0], b[2][1], b[2][2])), Vector3(o[0], o[1], o[2]))
		var i := skeleton.get_bone_count()
		skeleton.add_bone(name)
		skin.add_bind(i, rest.affine_inverse())
		var bits := name.split("_")   # finger, <finger>, <side>, <bone>
		var fid := StringName("%s_%s" % [bits[1], bits[2]])
		var k := int(bits[3])
		var parent := _bone_parts.find(StringName("hand_" + bits[2])) if k == 0 else int(last[fid])
		var parent_rest: Transform3D = rests[parent] if k == 0 else rest_of[parent]
		rest_of[i] = rest
		var e := FingerBone.new()
		e.bone = i
		e.parent = parent
		e.local = parent_rest.affine_inverse() * rest
		skeleton.set_bone_parent(i, parent)
		skeleton.set_bone_rest(i, e.local)
		e.fid = fid
		e.k = k
		e.thumb = bits[1] == "thumb"
		e.sx = -1.0 if bits[2] == "r" else 1.0
		e.rest = deg_to_rad((RELAXED_THUMB if e.thumb else RELAXED_BEND)[k]) * relax
		e.gain = (FIST_GAIN_THUMB if e.thumb else FIST_GAIN)[k]
		_finger_rig.append(e)
		last[fid] = i


## A skinned hand at rest is a little curled, as a hand hangs (the drawn fingers hung dead straight;
## his paintings' hands curl): each joint bent at least this much (degrees, knuckle out); the
## game's own curl takes over past it.
const RELAXED_BEND := [28.0, 38.0, 24.0]
const RELAXED_THUMB := [10.0, 20.0, 14.0]
## A skinned hand's joints bend this many times the finger node's angle (curl_hand's full curl,
## 55/80/60 degrees, is a loose claw on a whole hand; a fist is ~90/100/65).
const FIST_GAIN := [1.6, 1.25, 1.1]
const FIST_GAIN_THUMB := [1.7, 1.5, 1.2]
## A skinned thumb folds across the fist, not only towards the palm: its bend leans this far
## (degrees) from the fingers' axis onto the bone's X, that way (THUMB_ACROSS_SIGN).
const THUMB_ACROSS := 45.0
const THUMB_ACROSS_SIGN := -1.0


## A finger node turned or came off since the skinned fingers were last set (curl_hand,
## sever_finger), and whether they were set for open hands.
var _fingers_dirty := true
var _fingers_open := false


## Hands up, the relaxed curl is only this share of itself: the hands open, fingers loose (Sean,
## #692: "palms forward, fingers loose and slightly spread"), not a claw.
const OPEN_HANDS_CURL := 0.2


func _pose_fingers() -> void:
	var open := pose == &"hands_up" and not limp
	# Nothing to do till a finger node turns (curl_hand) or comes off, or his hands go up or down:
	# 30 bones' reads a man a tick were ~0.6 ms of the street's 25 townsfolk (#881).
	if not _fingers_dirty and open == _fingers_open:
		return
	_fingers_dirty = false
	_fingers_open = open
	for e: FingerBone in _finger_rig:
		var gone := not fingers.has(e.fid)
		var z: float = INF if gone else (finger_bones[e.fid][e.k] as Node3D).rotation.z
		if z == e.z and open == e.open:
			continue
		e.z = z
		e.open = open
		var pose: Transform3D = e.local
		if gone:
			pose = pose.scaled_local(Vector3.ONE * 0.001)   # shot off: shrunk to nothing at the knuckle
		else:
			pose = pose * Transform3D(_finger_bend(e, z, OPEN_HANDS_CURL if open else 1.0), Vector3.ZERO)
		skeleton.set_bone_pose(e.bone, pose)


## A finger bone's bend for its node's angle `z`: the fist's gain, at least the relaxed curl, a
## thumb's leaning across the fist.
static func _finger_bend(e: FingerBone, z: float, relaxed := 1.0) -> Basis:
	var angle := z * e.gain
	if absf(angle) < e.rest * relaxed:
		angle = e.sx * e.rest * relaxed
	if e.thumb:
		var lean := deg_to_rad(THUMB_ACROSS)
		return Basis(Vector3(0, 0, 1), angle * cos(lean)) * Basis(Vector3(1, 0, 0), THUMB_ACROSS_SIGN * absf(angle) * sin(lean))
	return Basis(Vector3(0, 0, 1), angle)


## Only while he's limp (go_limp turns it on): the ragdoll moves in the physics step, after the
## ticks, so his bones follow it here. Standing, they follow the pose on his tick (people_tick).
func _process(delta: float) -> void:
	var t := Prof.start()
	_process_step(delta)
	Prof.stop(&"people_skeleton", t)


func _process_step(_delta: float) -> void:
	if limp:
		_update_skeleton({}, _delta)


## The hand: palm, then each finger as three bones from its knuckle, following the anatomy.
func _build_hand(sid: StringName, vis: Node3D, center: Vector3) -> void:
	var side := String(sid).right(1)
	var skin := PeopleArt.material("skin:%s" % person_id, PeopleArt.skin(person_id, skin_tone, 81 + rng_seed), 0.7)
	for f: String in FINGERS:
		var fid := StringName("%s_%s" % [f, side])
		var st := anatomy.structure(fid)
		if st.is_empty():
			continue
		var knuckle := Node3D.new()
		knuckle.name = f.capitalize()
		knuckle.position = st.a - center
		knuckle.basis = _along(st.a - st.b)  # +Y back up the finger, so bones hang along -Y
		vis.add_child(knuckle)
		var length: float = (st.b - st.a).length()
		var bones: Array[Node3D] = []
		var parent: Node3D = knuckle
		var lengths := [0.42, 0.33, 0.25]
		for i in 3:
			var bone := Node3D.new()
			bone.name = "Bone%d" % i
			if i > 0:
				bone.position = Vector3(0, -length * lengths[i - 1], 0)
			parent.add_child(bone)
			var l: float = length * lengths[i]
			var w := 0.017 if f != "thumb" else 0.019
			var mi := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.height = l + w * 0.4  # overlap into the next bone so bent knuckles stay closed
			bm.top_radius = w * 0.5 * (1.0 - 0.1 * i)
			bm.bottom_radius = w * 0.5 * (0.9 - 0.1 * i) * (0.85 if i == 2 else 1.0)
			bm.radial_segments = 6
			bm.rings = 1
			mi.mesh = bm
			mi.material_override = skin
			mi.layers = Layers.VIS_BODY
			# A finger's shadow is a pixel or two; thirty of them a man were the most of his
			# shadow draw calls, in every lamp's six faces and the sun's cascades.
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(0, -l * 0.5, 0)
			bone.add_child(mi)
			bones.append(bone)
			parent = bone
		fingers[fid] = knuckle
		finger_bones[fid] = bones
		_curled.clear()


## His own fingers in place of the drawn ones, if his model has them (PeopleBodies: the
## characters session's fit_tripo own_fingers): each bone's piece of his hand, made in the rest
## pose, hung on that bone in his skin's material. They curl, take wounds and come off as the drawn
## ones did (the same bones and nodes).
func _own_fingers(data: Dictionary) -> void:
	var own: Dictionary = data.get("fingers", {})
	if own.is_empty():
		return
	var mat: ShaderMaterial = null
	for key: String in skin_meshes:
		if key.begins_with("skin/"):
			mat = ((skin_meshes[key] as MeshInstance3D).material_override as ShaderMaterial).duplicate() as ShaderMaterial
			break
	if mat == null:
		return
	mat.set_shader_parameter(&"use_custom_pos", false)
	for fid: StringName in finger_bones:
		var meshes: Array = own.get(String(fid), [])
		if meshes.size() != 3 or meshes.has(null):
			continue
		var center := anatomy.segment_center(StringName("hand_" + String(fid).right(1)))
		var rest: Transform3D = (fingers[fid] as Node3D).transform
		var bones: Array = finger_bones[fid]
		for i in 3:
			var bone := bones[i] as Node3D
			rest = rest * Transform3D(Basis.IDENTITY, bone.position)  # the bone at rest, uncurled
			var mi := bone.get_child(0) as MeshInstance3D
			mi.mesh = meshes[i]
			mi.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, -center)
			mi.material_override = mat


## side -> how far its fingers are curled now (`curl_hand`; none till they're made).
var _curled := {}


## Curl a hand's fingers (0 open, 1 fist) about the palm side.
func curl_hand(side: String, amount: float) -> void:
	if _curled.get(side) == amount:
		return  # (as it is: a chore asks each tick, #2145)
	_curled[side] = amount
	_fingers_dirty = true
	var sx := -1.0 if side == "r" else 1.0
	for f: String in FINGERS:
		var fid := StringName("%s_%s" % [f, side])
		if not finger_bones.has(fid):
			continue
		var bones: Array = finger_bones[fid]
		var k := 0.6 if f == "thumb" else 1.0
		for i in bones.size():
			(bones[i] as Node3D).rotation_degrees.z = sx * amount * k * [55.0, 80.0, 60.0][i]


func _give_gun() -> void:
	var gun := RevolverModel.new()
	gun.name = "Revolver"
	var vis: Node3D = visuals[&"hand_r"]
	vis.add_child(gun)
	gun.position = anatomy.rest_point(&"hand_r", Vector3(0.232, 0.765, -0.05)) - anatomy.segment_center(&"hand_r")
	gun.rotation_degrees = Vector3(-90, 0, 0)
	held_gun = gun
	curl_hand("r", 0.85)
	if start_holstered:
		holster_gun(true)


## Put the gun in its holster on his right hip (or, `now`, without the half second it takes).
func holster_gun(now := false) -> void:
	if held_gun == null or gun_holstered:
		return
	gun_holstered = true
	_draw_left = 0.0 if now else DRAW_TIME
	var vis: Node3D = visuals[&"pelvis"]
	held_gun.reparent(vis, false)
	held_gun.position = anatomy.rest_point(&"pelvis", Vector3(0.2, 0.9, 0.02)) - anatomy.segment_center(&"pelvis")
	held_gun.rotation_degrees = Vector3(-96, 0, 0)
	_gun_shadow(false)
	curl_hand("r", 0.25)


## A holstered revolver (45 parts) casts no shadow of its own: it's inside his.
func _gun_shadow(on: bool) -> void:
	if held_gun == null:
		return
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for g in held_gun.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = mode


## Draw it: in his hand, ready to fire in half a second.
func draw_gun() -> void:
	if held_gun == null or not gun_holstered or not physiology.can_hold("r"):
		return
	gun_holstered = false
	_draw_left = DRAW_TIME
	var vis: Node3D = visuals[&"hand_r"]
	held_gun.reparent(vis, false)
	held_gun.position = anatomy.rest_point(&"hand_r", Vector3(0.232, 0.765, -0.05)) - anatomy.segment_center(&"hand_r")
	held_gun.rotation_degrees = Vector3(-90, 0, 0)
	_gun_shadow(true)
	curl_hand("r", 0.85)


## Gun out and up, able to shoot.
func gun_ready() -> bool:
	return held_gun != null and not gun_holstered and _draw_left <= 0.0


func _box(parent: Node3D, n: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := GunParts.box(parent, n, size, pos, GunParts.cloth("%s:%s" % [person_id, n.to_lower()], color))
	mi.layers = Layers.VIS_BODY
	return mi


func _cylinder(parent: Node3D, n: String, radius: float, h: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := GunParts.tube(parent, n, radius, h, pos, GunParts.cloth("%s:%s" % [person_id, n.to_lower()], color), 10, Vector3.ZERO)
	mi.layers = Layers.VIS_BODY
	return mi


# --- Living ------------------------------------------------------------------------------------

## His tick and then his nodes', from PeopleTick, in the order the tree had them: each only while
## its physics processing is on and it can process (paused, disabled), as the engine asked.
func people_tick(delta: float) -> void:
	if not _tickers_sorted:
		_tickers.sort_custom(func(a: Node, b: Node) -> bool: return b.is_greater_than(a))
		_tickers_sorted = true
		_tickers_changed = true
	if _tickers_changed:
		_tickers_run = _tickers.duplicate()
		_tickers_changed = false
	if is_physics_processing() and can_process():
		_tick(delta)
	for n: Node in _tickers_run:
		if is_instance_valid(n) and n.is_inside_tree() and n.is_physics_processing() and n.can_process():
			n.call(&"tick", delta)


func _tick(delta: float) -> void:
	own_ticks += 1
	var t := Prof.start()
	_physics_step(delta)
	Prof.stop(&"people_body", t)
	if not limp:
		# His bones after his pose, from the parts' places _track_carry has just read.
		t = Prof.start()
		_update_skeleton(_carry_new if delta > 0.0 else {}, delta)
		Prof.stop(&"people_skeleton", t)


func _physics_step(delta: float) -> void:
	# The first half done ahead this tick (PeopleTick: `prepare`), taken once.
	var ahead := _prepared
	var pose_ahead := ahead and _prep_pose
	_prepared = false
	_prep_pose = false
	var scale_now := _prep_scale if ahead else _time_scale_now()
	if not ahead:
		physiology.step(delta * scale_now)
	_update_stains(delta * scale_now)
	signs_now().step(delta * scale_now)
	_after_step(delta, delta * scale_now)
	var chest_now := (parts[&"chest"] as Node3D).global_position if parts.has(&"chest") else global_position
	_velocity_now = (chest_now - _chest_was) / maxf(delta, 1e-4) if _chest_was != Vector3.INF else Vector3.ZERO
	_chest_was = chest_now
	if stumbling > 0.0 and not limp:
		_stumble_on(delta)
	if not limp:
		if not pose_ahead:
			_favour_step(delta)
		_apply_pose(delta, false, pose_ahead)
		if stumbling > 0.0:
			pass  # he's going down already
		elif not physiology.can_stand() and not prone and not rising and pose != &"on_back":
			# (Laid on his back in a bed he stays there, alive or dead: No Law's sheriff, #796.)
			if _can_crawl():
				go_prone()
			else:
				go_limp()
		elif prone and not _can_crawl():
			go_limp()
	if not _moved_this_tick:
		_walk_spare = 0.0
		move_speed = move_toward(move_speed, 0.0, delta * 6.0)
		lib_travel = Vector3.ZERO
		if move_speed < 0.05:
			gait = &""
		if _walk_clip_on and move_speed < 0.3:
			_walk_clip_on = false  # he's stopping: off the walk, back to his pose
			if _clip != null and _clip.name == walk_clip:
				stop_clip()
	_moved_this_tick = false
	if not limp:
		_track_carry(delta)
	PartsSync.step(self)
	_draw_left = maxf(_draw_left - delta, 0.0)
	if held_gun != null and not gun_holstered and not physiology.can_hold("r"):
		drop_gun()
	if limp:
		if hat_body != null:
			_hat_meets_ground()
		_step_brace(delta)
		_step_thrown(delta)
		_step_fall(delta)
		_rise_watch(delta)
		_unspare(delta)
		_step_tone(delta)
		_step_dying(delta)
		_lie_still(delta)
		if _impacts:
			_impacts.step(delta)
		if not _apart.is_empty():
			_rejoin_apart()
	if limp or prone:
		_update_pool(delta)  # down, limp or not, he bleeds into a pool under him
	_cough(delta)
	var conscious := physiology.is_conscious()
	if _was_alive and not physiology.alive:
		_was_alive = false
		died.emit(physiology.cause_of_death)
		Events.person_died.emit(self, physiology.cause_of_death)
	_was_conscious = conscious


func _time_scale_now() -> float:
	if _day_cycle == null and is_inside_tree():
		_day_cycle = get_tree().get_first_node_in_group(&"day_cycle")
	return _day_cycle.time_scale if _day_cycle != null else time_scale


# --- His tick in two halves (PeopleTick: more-cores step 4) -------------------------------------

## The tick's first half done ahead (`prepare`): his physiology stepped, and with `_prep_pose` his
## favouring and his pose's maths too; the rest of his tick (`_physics_step`) applies them.
var _prepared := false
var _prep_pose := false
var _prep_scale := 1.0
## How long his `prepare` took (us; PeopleTick sums them against the phase's wall time).
var prep_us := 0


## On the main thread before `prepare` (PeopleTick's first phase): what the half needs from the
## scene (the day's time scale), and whether his pose can be worked out ahead: standing on no clip
## or capture, not stumbling or getting up (those move him or ask the physics as the pose goes).
## False: nothing to do ahead (he's done all in his tick, as before).
func begin_prepare() -> bool:
	if _prepared:
		return false  # the last one never got its tick (switched off since): it's still to apply
	_prep_scale = _time_scale_now()
	_prep_pose = not limp and not rising and stumbling <= 0.0 and _clip == null and _clip_w <= 0.0 \
			and not mocap_gait and _mocap_w <= 0.0
	if _pn_id >= 0 and (pose != _hands_was or not _pn_batching):
		_pose_unlive()  # (his hands' way up or down starts from his pose now; the switch off)
	return true


## The tick's pure half, his own data only (safe on a worker: no node, no physics, no signal, no
## Prof, no shared state written): his physiology, then, standing, his favouring and his pose's
## maths. In the order his tick did them, ahead of the stains and signs, which read neither.
func prepare(delta: float, timed := false) -> void:
	var t0 := Time.get_ticks_usec() if timed else 0
	physiology.step(delta * _prep_scale)
	if _prep_pose:
		_favour_step(delta)
		_pose_maths(delta, false, _pn_batching)
	_prepared = true
	if timed:
		prep_us = Time.get_ticks_usec() - t0


## Where each part is at the end of this tick, for its velocity should he go limp (the standing
## parts are moved by script, so the engine knows no velocity for them). Kept as transforms and
## turned into velocities only when he falls: 17 parts' sums a man a tick were most of this.
func _track_carry(delta: float) -> void:
	if delta <= 0.0:
		return
	# The two kept and swapped, not a new one a tick (#881): last tick's places become the ones before.
	var now := _carry_last
	_carry_last = _carry_new
	now.clear()
	for sid: StringName in parts:
		var n: Variant = parts[sid]
		if is_instance_valid(n):
			now[sid] = (n as Node3D).global_transform
	_carry_new = now
	_carry_dt = delta


## Each part's velocity the last tick he stood ([segment -> m/s, segment -> rad/s]), from where it
## was the tick before: both empty if any part moved faster than a man can (a teleport).
func _carry_velocities() -> Array[Dictionary]:
	var v := {}
	var w := {}
	for sid: StringName in _carry_new:
		if not _carry_last.has(sid):
			continue
		var now: Transform3D = _carry_new[sid]
		var was: Transform3D = _carry_last[sid]
		var lv: Vector3 = (now.origin - was.origin) / _carry_dt
		if lv.length() > CARRY_MAX_SPEED:
			return [{}, {}]
		var q := now.basis.orthonormalized().get_rotation_quaternion()
		var dq := q * was.basis.orthonormalized().get_rotation_quaternion().inverse()
		if dq.w < 0.0:
			dq = -dq
		var angle := dq.get_angle()
		v[sid] = lv
		w[sid] = (dq.get_axis() * angle / _carry_dt).limit_length(CARRY_MAX_SPIN) if angle > 1e-6 else Vector3.ZERO
	return [v, w]


func set_pose(p: StringName) -> void:
	if not POSES.has(p):
		return
	if rising:
		_pose_after = p
		return
	if prone and not p in PRONE_POSES:
		p = &"prone_aim" if p == &"aim" or p == &"crouch_aim" else &"prone"
	pose = p


## Legs gone but still with it: down on his belly, able to crawl and shoot.
func _can_crawl() -> bool:
	var p := physiology
	return p.is_conscious() and p.shock() < 0.8 and (p.can_hold("r") or p.can_hold("l")) and not p.arms_paralysed()


func go_prone() -> void:
	if prone or limp:
		return
	prone = true
	set_pose(&"prone")
	fell.emit(true)
	Events.person_fell.emit(self, true)


# --- Getting up -------------------------------------------------------------------------------

## Knocked off his feet and not hurt past it (a shove, his chair gone: `brace`), he lies a moment and
## gets up again (Sean, 2026-10-22). The ragdoll becomes the standing rig where it lies (each joint
## taking the angle it lies at, so nothing jumps), and he rises through the stages a man does: on his
## back he sits up; face down he pushes up onto his hands and knees; then he gets his feet under him
## and stands. Each stage blends his pose (as any pose change) and the rig's lie; his lowest point is
## kept on the ground. Not after a wound: a man shot stays down (his brain and the falls decide).
signal got_up
## He lies this long at least (s) ...
const RISE_AFTER := 1.6
## ... and still this long (every part slower than RISE_STILL_SPEED, m/s) before he starts.
const RISE_STILL := 0.6
const RISE_STILL_SPEED := 0.3
## The stages: pose, the rig's turn (degrees: +90 x on his back, -90 face down), seconds, and how
## far ahead of where his hips lay he is by the stage's end (m: he gets his feet under him, so he
## crouches over them, not where his hips were).
const RISE_BACK := [[&"lie_back", Vector3(90, 0, 0), 0.5, 0.0], [&"sit_ground", Vector3.ZERO, 1.1, 0.0],
		[&"sit_tuck", Vector3.ZERO, 0.8, 0.1], [&"kneel_up", Vector3.ZERO, 1.0, 0.45], [&"hands_knees", Vector3.ZERO, 0.7, 0.5],
		[&"stand", Vector3.ZERO, 0.9, 0.5]]
const RISE_FRONT := [[&"prone", Vector3(-90, 0, 0), 0.3, 0.0], [&"all_fours", Vector3(-90, 0, 0), 0.8, 0.0],
		[&"kneel", Vector3.ZERO, 1.0, -0.35], [&"kneel_up", Vector3.ZERO, 0.8, -0.35], [&"hands_knees", Vector3.ZERO, 0.7, -0.3],
		[&"stand", Vector3.ZERO, 0.9, -0.3]]
## Shot down and still with it, he comes to on his belly to fight from the floor (`come_to_ground`,
## OutlawBrain's `floor_fight`): face down he gathers himself where he lies; on his back he sits up
## and turns over onto his front.
const COME_TO_FRONT := [[&"prone", Vector3(-90, 0, 0), 0.6, 0.0]]
const COME_TO_BACK := [[&"lie_back", Vector3(90, 0, 0), 0.5, 0.0], [&"sit_ground", Vector3.ZERO, 1.1, 0.0],
		[&"prone", Vector3(-90, 0, 0), 0.9, 0.0]]
## He may get up (set by `brace`: an unhurt fall); cleared as he goes limp.
var rise_ok := false
## A scene wants him down where he is (Earl at the card table): no brain gets him up (#1116).
var keep_down := false
var _rise_to_prone := false  ## the stages end on his belly (come_to_ground), not on his feet
## Getting up now: the rig is the stages', not _place_rig's.
var rising := false
var _down_t := 0.0
var _still_t := 0.0
var _rise_stages: Array = []
var _rise_i := 0
var _rise_t := 0.0
var _rise_from := Transform3D.IDENTITY  ## the rig (in him) as the stage began
var _rise_pose_from := {}  ## his pose as the stage began: each stage's pose moves with its lie
var _rise_k := 0.0  ## how far through the stage (0-1, eased)
var _pose_after := &"stand"  ## what he was told to do while rising


## Lying limp: is it time to get up?
func _rise_watch(delta: float) -> void:
	if not physiology.alive:
		return
	_down_t += delta
	var still := true
	for rb: Variant in parts.values():
		if rb is RigidBody3D and is_instance_valid(rb) and (rb as RigidBody3D).linear_velocity.length() > RISE_STILL_SPEED:
			still = false
			break
	_still_t = _still_t + delta if still else 0.0
	# Not while someone has him (carried over a shoulder or dragged, #1081: still on your shoulder
	# while you stood, he got up off it).
	if rise_ok and _down_t >= RISE_AFTER and _still_t >= RISE_STILL and physiology.can_stand() and physiology.shock() < 0.3 \
			and physiology.severed_segments.is_empty() and dragged_by == null:
		get_up()


## Get up off the ground now (limp, alive, his legs his own).
func get_up() -> void:
	if not limp or rising or not physiology.can_stand() or not physiology.severed_segments.is_empty() \
			or dragged_by != null:
		return
	_rise(RISE_BACK, RISE_FRONT, false)


## Lying limp, shot, he's come to: he can (conscious, a hand to crawl and shoot with) and he's lain
## still long enough (RISE_AFTER, RISE_STILL). He comes to on his belly, down where he is (prone),
## where his brain fights from (OutlawBrain's `floor_fight`). False if he can't yet.
func come_to_ground() -> bool:
	if not limp or rising or not physiology.alive or not _can_crawl() or not physiology.severed_segments.is_empty() \
			or _down_t < RISE_AFTER or _still_t < RISE_STILL:
		return false
	_rise(COME_TO_BACK, COME_TO_FRONT, true)
	return true


func _rise(back: Array, front: Array, to_prone: bool) -> void:
	var pelvis := parts.get(&"pelvis") as RigidBody3D
	var chest := parts.get(&"chest") as RigidBody3D
	if pelvis == null or chest == null:
		return
	var on_back := (-chest.global_basis.z).y > 0.0
	# On his back he'll sit up facing his feet; face down he comes up facing where his head is.
	var to := (((parts[&"foot_l"] as Node3D).global_position + (parts[&"foot_r"] as Node3D).global_position) * 0.5
			if on_back else (parts[&"head"] as Node3D).global_position) - pelvis.global_position
	to.y = 0.0
	if to.length() < 0.05:
		to = Vector3(0, 0, -1)
	# Each joint's angle as he lies (the poses' degrees: a ragdoll joint's rest is its pose).
	var rel := {}
	for sid: StringName in anatomy.segments:
		var parent: StringName = anatomy.segments[sid].parent
		if parent == &"" or not parts.has(parent):
			continue
		var pb := (parts[parent] as Node3D).global_basis.orthonormalized()
		rel[sid] = (pb.inverse() * (parts[sid] as Node3D).global_basis.orthonormalized()).get_euler() * (180.0 / PI)
	var lie := pelvis.global_transform.orthonormalized()
	var ground := _ground_y(pelvis.global_position)
	global_transform = Transform3D(Basis.looking_at(to.normalized(), Vector3.UP), Vector3(lie.origin.x, ground, lie.origin.z))
	_rebuild_rig()
	_spare_rubble(lie.origin)
	_pose_now = rel
	_pose_now[&"pelvis"] = Vector3.ZERO
	# The rig set so his pelvis is where the ragdoll's lay (its part sits at the segment's centre).
	_rig.global_transform = lie * Transform3D(Basis(), -anatomy.segment_center(&"pelvis"))
	rising = true
	_rise_to_prone = to_prone
	_rise_stages = back if on_back else front
	_rise_i = -1
	_next_stage()


func _next_stage() -> void:
	_rise_i += 1
	_rise_t = 0.0
	_rise_k = 0.0
	_rise_from = _rig.transform
	_rise_pose_from = _pose_now.duplicate()
	if _rise_i >= _rise_stages.size():
		rising = false
		# Where he's got to is where he stands: the rig's offset handed to him.
		var off := Vector3(_rig.position.x, 0.0, _rig.position.z)
		global_position += global_basis * off
		if _rise_to_prone:
			# On his belly: the rig stays laid face down (as _place_rig keeps it for prone).
			_rig.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0.0, 0.0)), Vector3(0.0, _rig.position.y, 0.0))
			prone = true
			pose = &"prone"
			return
		_rig.transform = Transform3D(Basis(), Vector3(0.0, _rig.position.y, 0.0))
		pose = _pose_after
		got_up.emit()
		return
	pose = _rise_stages[_rise_i][0]


## While rising, after the pose is applied: the rig turns and slides toward the stage's lie, and his
## lowest point is put on the ground.
func _rise_step(delta: float) -> void:
	var st: Array = _rise_stages[_rise_i]
	var k := _rise_k
	var goal := Basis.from_euler((st[1] as Vector3) * (PI / 180.0))
	var b := Basis(_rise_from.basis.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), k))
	var o := _rise_from.origin
	# Ahead is his -z.
	_rig.transform = Transform3D(b, Vector3(lerpf(o.x, 0.0, k), _rig.position.y, lerpf(o.z, -float(st[3]), k)))
	_rig.position.y += global_position.y - _lowest_point()
	_set_blocker(st[1] != Vector3.ZERO)
	if _rise_t >= float(st[2]):
		_next_stage()


## Loose pieces lying about him (a chair's he went over with, timber) stop colliding with his rising
## body: his animated parts are put where the ragdoll lay, among or in them, and the engine flung
## them out at him (5 kJ: Structure._on_rubble_hit broke his shin as he got up).
const SPARE_RADIUS := 2.5
## Shapes a look of the space gives, and how many looks at most (4,096 shapes within 2.5 m of him).
const SPARE_A_LOOK := 128
const SPARE_LOOKS := 32
## The pieces let through him (`_spare_rubble`). Knocked down again as he rises, the ragdoll that
## takes the rig's place is let through them too (`_spare_ragdoll`): its parts are put where the
## rig's were, in among them, and the engine shoved the pieces out at him (eight blows of 8 to 36 J
## on Earl's thigh, pelvis and shin from his own chair's, three ticks after he'd got up: he never
## stood again, #834). Each is the ragdoll's to meet again once it's clear of him (`_unspare`).
var _spared: Array[RigidBody3D] = []
## How often (s) lying limp he looks whether those pieces are clear of him yet.
const UNSPARE_EVERY := 0.25
var _unspare_t := 0.0


func _spare_rubble(at: Vector3) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = SPARE_RADIUS
	q.shape = ball
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = Layers.WORLD
	Prof.count(&"q_body")
	_spared.clear()
	# Every loose piece in reach, however much that stands is in reach too: the query gives 64 shapes
	# at most, and a building's standing members filled it before the chair's pieces were counted
	# (the saloon's wall by the yard's card table: Earl's own chair broke his thigh, 3.8 kJ, as he
	# got up, #925). What isn't a loose piece is left out of the next look till a look comes back short.
	var space := World.space(self)
	var seen: Array[RID] = []
	for look in SPARE_LOOKS:
		q.exclude = seen
		var hits := space.intersect_shape(q, SPARE_A_LOOK)
		for hit: Dictionary in hits:
			if not seen.has(hit.rid):
				seen.append(hit.rid)
			var rb := hit.collider as RigidBody3D
			if rb == null or _spared.has(rb):
				continue
			for part: Variant in parts.values():
				rb.add_collision_exception_with(part as Node)
			rb.add_collision_exception_with(_blocker)
			_spared.append(rb)
		if hits.size() < SPARE_A_LOOK:
			break


## Gone limp: the player walks through him (Layers.BODY_PARTS), so he isn't shoved by the player either.
## The player's capsule is on WORLD, which a ragdoll lands on: a kinematic capsule stood on a dead
## man's legs pressed them into the ground, and stepped off, they sprang apart at 30-45 m/s and flung
## the kicked-in door's pieces into your head (No Justice's cabin: out cold, woken in town, Joe let go
## with you 2 km off; #1092). Men's own capsules (PEOPLE) already pass through him.
func _through_the_player(bodies: Dictionary) -> void:
	if not is_inside_tree():
		return
	for p: Node in get_tree().get_nodes_in_group(&"player"):
		if p is PhysicsBody3D:
			for rb: RigidBody3D in bodies.values():
				rb.add_collision_exception_with(p)


## Gone limp: the pieces let through the rig he had (`_spare_rubble`) and in him now let through the
## ragdoll too (a man down again as he gets up among them), till they're clear (`_unspare`).
func _spare_ragdoll(bodies: Dictionary, rig: Array) -> void:
	var kept: Array[RigidBody3D] = []
	if _spared.is_empty():
		return
	# (The rig's parts keep their shapes' copies till they're freed: what's in him is what's in them.)
	var space := World.space(self)
	for rb in _spared:
		if not is_instance_valid(rb):
			continue
		var in_him := _in_him(rb, space)
		_unspare_from(rb, rig)  # (the rig's going: nothing left let through a freed body)
		if not in_him:
			continue
		for part: Variant in bodies.values():
			rb.add_collision_exception_with(part as Node)
		kept.append(rb)
	_spared = kept
	_unspare_t = 0.0


## This piece no longer let through these parts of him.
static func _unspare_from(rb: RigidBody3D, from: Array) -> void:
	for part: Variant in from:
		if is_instance_valid(part):
			rb.remove_collision_exception_with(part as Node)


## Lying limp: each piece let through him that's no longer in any part of him is his to meet again.
func _unspare(delta: float) -> void:
	if _spared.is_empty():
		return
	_unspare_t += delta
	if _unspare_t < UNSPARE_EVERY:
		return
	_unspare_t = 0.0
	var space := World.space(self)
	var kept: Array[RigidBody3D] = []
	for rb in _spared:
		if not is_instance_valid(rb):
			continue
		if _in_him(rb, space):
			kept.append(rb)
			continue
		_unspare_from(rb, parts.values())
	_spared = kept


## Does any of this piece's shapes overlap a part of him?
func _in_him(rb: RigidBody3D, space: PhysicsDirectSpaceState3D) -> bool:
	var rid := rb.get_rid()
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = Layers.BODY_PARTS
	q.margin = 0.02
	for i in PhysicsServer3D.body_get_shape_count(rid):
		q.shape_rid = PhysicsServer3D.body_get_shape(rid, i)
		q.transform = rb.global_transform * PhysicsServer3D.body_get_shape_transform(rid, i)
		Prof.count(&"q_body")
		for hit: Dictionary in space.intersect_shape(q, 16):
			var c := hit.collider as Node
			if c != null and c.has_meta(&"human_body") and c.get_meta(&"human_body") == self:  # (a null default still errors when it's missing)
				return true
	return false


## The lowest point of him (world y): each capsule's lower end.
func _lowest_point() -> float:
	var low := INF
	for sid: StringName in parts:
		for c in (parts[sid] as Node).get_children():
			var cs := c as CollisionShape3D
			if cs == null or not (cs.shape is CapsuleShape3D):
				continue
			var cap := cs.shape as CapsuleShape3D
			var half := maxf(cap.height * 0.5 - cap.radius, 0.0)
			var xf := cs.global_transform
			var axis := xf.basis.y.normalized() * half
			low = minf(low, minf((xf.origin + axis).y, (xf.origin - axis).y) - cap.radius)
	return low if low < INF else global_position.y


## The ground under a point (world y): what he stands on.
func _ground_y(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 3.0, Layers.STAND)
	q.exclude = _own_rids()
	Prof.count(&"q_body")
	var hit := World.space(self).intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else at.y - 0.15


## The limp body made the standing rig again where it lies (go_limp, backwards): pivots and animated
## parts, each ragdoll body's shapes, meshes and decals moved back onto its part, the joints and
## bodies freed.
func _rebuild_rig() -> void:
	_pose_unlive()
	var old := parts.duplicate()
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	pivots.clear()
	_pivot_at.clear()
	for sid: StringName in anatomy.segment_order():
		var parent: StringName = anatomy.segments[sid].parent
		var pivot := Node3D.new()
		pivot.name = String(sid)
		var rest := _pivot_rest(sid)
		if parent == &"":
			_rig.add_child(pivot)
			pivot.position = rest
		else:
			(pivots[parent] as Node3D).add_child(pivot)
			pivot.position = rest - _pivot_rest(parent)
		pivots[sid] = pivot
		var rb := old[sid] as Node3D
		var part := _new_part(sid, pivot, rest, float(rb.get_meta(&"mass", 5.0)))
		for c in rb.get_children():
			c.reparent(part, false)
		parts[sid] = part
		_parts_made += 1
	for c in get_children():
		if c is Joint3D:
			c.queue_free()
	for rb in _spared:
		if is_instance_valid(rb):
			_unspare_from(rb, old.values())  # (`_spare_rubble` lets them through the new rig)
	for sid: StringName in old:
		(old[sid] as Node).queue_free()
	_impacts = null
	_tone.clear()
	_tone_when.clear()
	_end_dying()
	_apart.clear()
	cone_frames.clear()
	joint_frames.clear()
	_brace_t = -1.0
	_new_blocker()
	limp = false
	rise_ok = false
	set_process(false)


## Stepping aside for the player (PlayerGiveWay, #1939): while held, only its own walk (`give_way_go`) moves him.
var give_way_hold := false
var give_way_go := false


## Walk (or run, or crawl) towards a point on the ground, this tick. Stops short of walls and
## people; slides along them; climbs a step up to a boardwalk. Returns true on arrival.
func walk_to(target: Vector3, speed: float, delta: float, facing := true) -> bool:
	if limp or rising or (stumbling > 0.0 and not _stumble.get("steering", false)):
		return false
	if give_way_hold and not give_way_go:
		return false  # stepped aside for the player (PlayerGiveWay, #1939): his own walk waits till he's by
	if not SceneHold.live.is_empty():
		target = SceneHold.steer(self, target)  # a scene's quiet zone: off its marks, chairs, actors (#1050)
	var to := target - global_position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.1:
		return true
	var p := physiology
	var how := &"run" if speed > 2.4 else &"walk"
	# Hurt legs slow him and make him limp; a leg or a body he's favouring slows him as it comes on.
	var legs := minf(p.leg_power("r"), p.leg_power("l"))
	speed *= lerpf(0.4, 1.0, legs) * (1.0 - p.shock() * 0.5) * favour_pace()
	if (legs < 0.75 or maxf(favouring(&"leg_r"), favouring(&"leg_l")) > FAVOUR_LIMP) and not prone:
		how = &"limp"
		speed = minf(speed, 1.3)
	if prone:
		how = &"crawl"
		speed = minf(speed, 0.35)
	var dir := to / dist
	delta += _walk_spare
	_walk_spare = 0.0
	var step := minf(speed * delta, dist)
	var tick := 1.0 / Engine.physics_ticks_per_second
	if delta > tick * 1.5 and speed > 0.0:
		# A slowed tick (PeopleTick's bands: four in one): he walks the ticks' steps he'd have
		# walked one at a time, and if he'd have been there (within 0.1 m) before they're out, he
		# stops where that step put him and the ticks left over are the next point's.
		var per := speed * tick
		var ticks := roundi(delta / tick)
		var need := floori((dist - 0.1) / per) + 1
		if need < ticks:
			step = minf(need * per, dist)
			_walk_spare = (ticks - need) * tick
	var was := global_position
	var moved := _slide(dir * step)
	if facing and moved.length() > 0.001:
		var look := global_position + (moved if not prone else dir)
		var fwd := look - global_position
		global_rotation.y = atan2(-fwd.x, -fwd.z)
	_snap_to_ground()
	if _climbed(was):
		# More than a stair's riser up in one step, above the ground he last stood level on, is something in his
		# way, not a step (#1325: the snap's ray takes anything within half a metre above as ground, and the
		# loudmouth walked up a freight wagon's wheel, bed and load in four steps, off its top and down in the
		# street: "a man down by the bakery"). He tries round it to either side, else stops there.
		global_position = was
		moved = Vector3.ZERO
		for turn: float in [deg_to_rad(60.0), deg_to_rad(-60.0)]:
			var side := _slide(dir.rotated(Vector3.UP, turn) * step)
			_snap_to_ground()
			if not _climbed(was):
				moved = side
				break
			global_position = was
	gait = how
	move_speed = moved.length() / maxf(delta, 1e-4)
	lib_travel = global_basis.inverse() * moved / maxf(delta, 1e-4)
	_moved_this_tick = true
	_walk_clip_step(how, move_speed)
	var left := target - global_position
	left.y = 0.0
	return left.length() < 0.1 or (dist < 0.4 and moved.length() < 0.001)


## His own walk clip while he walks (not limping, crawling or on another clip): started as he
## sets off, its rate his speed over the clip's, let go as he stops (the gait's sines take a
## limp; a run too, until there's a run clip).
func _walk_clip_step(how: StringName, speed_now: float) -> void:
	# On the library clips, crouched he goes on the crouch walk, not his own upright walk.
	var crouched_lib := _lib != null and (pose == &"crouch" or pose == &"crouch_aim")
	if walk_clip == &"" or how != &"walk" or crouched_lib:
		if _walk_clip_on and _clip != null and _clip.name == walk_clip:
			stop_clip()
		_walk_clip_on = false
		return
	if _clip != null and _clip.name != walk_clip:
		return  # busy with another clip (a kick, a draw): it has him
	var c := MotionClip.load_clip(walk_clip, BodyBuilds.clip_build(person_id))
	if c == null or c.length() <= 0.0:
		return
	var travel := c.root_at(c.length()) - c.root_at(0.0)
	travel.y = 0.0
	var clip_speed := travel.length() / c.length()
	var rate := clampf(speed_now / maxf(clip_speed, 0.3), 0.6, 1.6)
	if _clip == null:
		play_clip(walk_clip, rate, true, {"travel": false})
		_walk_clip_on = true
	else:
		_clip_speed = rate


## Pulled along by the collar towards `holder` (the hands of whoever's dragging him), this tick.
## Lying posed (prone): his head follows the hands and the rest of him trails behind, sliding over
## the ground and along anything in the way. A rag doll: hauled by the chest, the rest following
## on its joints.
func drag_toward(holder: Vector3, delta: float) -> void:
	if limp:
		var chest := parts.get(&"chest") as RigidBody3D
		if chest == null:
			return
		var to := holder + Vector3.UP * 0.3 - chest.global_position
		var d := to.length()
		if d > 0.4:
			var want := to / d * clampf((d - 0.4) * 5.0, 0.0, 2.5)
			want.y = chest.linear_velocity.y if to.y < 0.0 else minf(want.y, 0.8)
			chest.linear_velocity = chest.linear_velocity.lerp(want, clampf(delta * 12.0, 0.0, 1.0))
			chest.sleeping = false
			# Hauled by the collar his whole trunk comes along and his legs trail: towing the chest
			# alone, his legs and hips (half of him, weighed as a man's) held it where it was.
			var flat := Vector3(want.x, 0.0, want.z)
			for sid: StringName in [&"abdomen", &"pelvis"]:
				var rb := parts.get(sid) as RigidBody3D
				if rb:
					var v := rb.linear_velocity
					rb.linear_velocity = v.lerp(Vector3(flat.x, v.y, flat.z), clampf(delta * 12.0, 0.0, 1.0))
					rb.sleeping = false
		return
	# Prone: he lies from his feet (here) forward to his head, ~1.75 m.
	var to := holder - global_position
	to.y = 0.0
	var d := to.length()
	if d < 0.01:
		return
	var dir := to / d
	global_rotation.y = atan2(-dir.x, -dir.z)
	var length := anatomy.height + 0.1
	if d > length:
		_slide(dir * minf(d - length, 0.1))
		_snap_to_ground()


## Move by `motion` (flat), stopping at and sliding along whatever's in the way. Motion under
## `least` (m) isn't cast (a played clip's slow path is cast down to a hundredth of a mm, #1704).
## His walk's sweep: a ball this big (m) at his middle (#924: a brain asking where he can step asks with it).
const WALK_RADIUS := 0.26


func _slide(motion: Vector3, least := 0.0005) -> Vector3:
	var space := World.space(self)
	var shape := SphereShape3D.new()
	shape.radius = WALK_RADIUS
	var exclude: Array[RID] = []
	if _blocker and is_instance_valid(_blocker):
		exclude.append(_blocker.get_rid())
	var total := Vector3.ZERO
	var left := motion
	for attempt in 3:
		if left.length() < least:
			break
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform = Transform3D(Basis.IDENTITY, global_position + total + Vector3.UP * (0.35 if prone else 0.75))
		q.motion = left
		q.collision_mask = Layers.STAND | Layers.PEOPLE
		q.exclude = exclude
		Prof.count(&"q_walk")
		var frac := space.cast_motion(q)
		if frac[0] <= 0.0 and frac[1] <= 0.0:
			# Started a hair inside something (a corner he was slid into): no motion can be cast
			# from there at all, so he'd stand stuck for good. Step out along its normal first.
			q.motion = Vector3.ZERO
			Prof.count(&"q_walk")
			var inside := space.get_rest_info(q)
			if inside.is_empty():
				break
			var out: Vector3 = inside.normal
			out.y = 0.0
			if out.length() < 0.01:
				break
			total += out.normalized() * 0.03
			continue
		var safe := left * frac[0]
		total += safe
		if frac[0] >= 1.0:
			break
		# Blocked: slide along it.
		q.transform = Transform3D(Basis.IDENTITY, global_position + total + Vector3.UP * (0.35 if prone else 0.75) + left.normalized() * 0.02)
		q.motion = Vector3.ZERO
		Prof.count(&"q_walk")
		var rest := space.get_rest_info(q)
		if rest.is_empty():
			break
		var n: Vector3 = rest.normal
		n.y = 0.0
		if n.length() < 0.01:
			break
		n = n.normalized()
		left = (left - safe)
		left -= n * left.dot(n)
	if total.length() < 0.0005 and motion.length() > 0.0005:
		# Caught on a corner (a trough's, a rail's end) where sliding along one face runs into the
		# other: try heading off a little to either side, the way that gets furthest.
		var best := Vector3.ZERO
		for deg in [45.0, -45.0, 90.0, -90.0]:
			var turned := motion.rotated(Vector3.UP, deg_to_rad(deg)) * cos(deg_to_rad(deg) * 0.5)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = shape
			q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (0.35 if prone else 0.75))
			q.motion = turned
			q.collision_mask = Layers.STAND | Layers.PEOPLE
			q.exclude = exclude
			Prof.count(&"q_walk")
			var got: Vector3 = turned * space.cast_motion(q)[0]
			if got.length() > best.length():
				best = got
		total = best
	global_position += total
	return total


## Keep his feet on whatever's under him (a boardwalk step up, a slope). A foot is wider than the
## gap between a walk's planks or a floor's boards: a ray down the middle and one a few centimetres
## off it each way, the highest wins (one ray fell through a crack, and off a raised walk he couldn't
## step back up).
func _snap_to_ground() -> void:
	var space := World.space(self)
	var best := -INF
	var best_up := 1.0
	for off: Vector3 in [Vector3.ZERO, Vector3(-0.06, 0, 0), Vector3(0.06, 0, 0), Vector3(0, 0, -0.06), Vector3(0, 0, 0.06)]:
		var hit := _ground_ray(space, global_position + off, 1.0)
		if not hit.is_empty() and _furniture_above(hit):
			continue
		if not hit.is_empty() and (hit.position as Vector3).y > best:
			best = (hit.position as Vector3).y
			best_up = (hit.normal as Vector3).y
	if best == -INF and _stood:
		# Nothing within a metre: standing on something a moment ago, he looks further down, for a
		# hole dug under him or an edge he's walked off (the dig-able ground,
		# docs/briefs/dig-ground.md). Not yet stood (just placed, up in the air to drop onto his
		# spot), he waits as he always has.
		var hit := _ground_ray(space, global_position, DROP_FALLS + 2.5)
		if not hit.is_empty() and not _furniture_above(hit):
			best = (hit.position as Vector3).y
			best_up = (hit.normal as Vector3).y
	if best == -INF:
		return
	# The ground's gone from under him further than a step down, or he's walked on down a slope too
	# steep to walk, deeper than a step below where he last stood level (into a dug hole, not a
	# stick's shallow crater): he goes in.
	if _stood and (global_position.y - best > DROP_FALLS or (best_up < STEEP_UP and best < _level_y - STEEP_DROP)):
		_stood = false
		# Not mid-tick (it takes his parts out of the pose), and not deferred either: that runs after the
		# physics frame, where with physics on its own thread his new parts' state can't be read. The
		# next physics tick, before anyone ticks.
		get_tree().physics_frame.connect(go_limp.bind(Vector3.ZERO), CONNECT_ONE_SHOT)
		return
	global_position.y = best
	if not _stood or best_up >= STEEP_UP:
		_level_y = best
	_stood = true


## A piece of furniture (a KitProp's member: a chair's seat, a table's top) more than a stair's riser above
## his feet: in his way, never ground to step up on (#2056's PR: the miner, walking to the card table past a
## chair, rose 0.47 m onto its seat in one frame; `_climbed` lets a flat top pass, its level becoming his).
func _furniture_above(hit: Dictionary) -> bool:
	return _stood and (hit.position as Vector3).y - global_position.y > STEP_UP_MAX \
			and hit.collider is Node and (hit.collider as Node).get_parent() is KitProp


func _ground_ray(space: PhysicsDirectSpaceState3D, at: Vector3, reach: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * reach, Layers.STAND)
	if _blocker and is_instance_valid(_blocker):
		q.exclude = [_blocker.get_rid()]
	Prof.count(&"q_walk")
	return space.intersect_ray(q)


## The ground near him was dug or laid on (Ground): a man standing there finds it again, and goes
## in if it's gone from under him.
func _on_ground_changed(area: Rect2) -> void:
	if limp or not _stood or not is_inside_tree():
		return
	if area.grow(0.3).has_point(Vector2(global_position.x, global_position.z)):
		_snap_to_ground()


## Into the scene where he's to stand (`at`, world space), facing `yaw`: placed before he's
## added, because his limbs are kinematic bodies, and moved there after they'd sweep from the
## parent's origin in one step and fling what lay in the way (a stud in the street went off at
## 500 m/s when the gang rode in: the nightly soak, 2026-10-13).
func enter(parent: Node, at: Vector3, yaw := 0.0) -> void:
	var where := Transform3D(Basis(Vector3.UP, yaw), at)
	if parent is Node3D and parent.is_inside_tree():
		where = (parent as Node3D).global_transform.affine_inverse() * where
	transform = where
	parent.add_child(self)


## The yaw that faces from `from` towards `point` (as face() turns him).
static func yaw_toward(from: Vector3, point: Vector3) -> float:
	var to := point - from
	return atan2(-to.x, -to.z) if Vector2(to.x, to.z).length() > 0.01 else 0.0


## Turn to face a point and, in the aim pose, raise the gun arm to it.
func face(point: Vector3) -> void:
	if rising:
		return
	if limp:
		return
	var to := point - global_position
	to.y = 0.0
	if to.length() > 0.01:
		var yaw := atan2(-to.x, -to.z)
		# (Facing it already: not turned again, which told every part under him he'd moved, #2145.)
		if absf(angle_difference(global_rotation.y, yaw)) > 1e-5:
			global_rotation.y = yaw
	var shoulder := (pivots[&"upper_arm_r"] as Node3D).global_position
	var d := point - shoulder
	aim_pitch = rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))


## Blade himself behind a narrow post against `threat` (issue #531): side-on, the threat at his
## left, the gun across his body (PostPose; `dials` his own numbers, by default drawn from his
## seed). Turns him; face() would turn him square again. Returns the dials used.
func take_post(threat: Vector3, dials := {}) -> Dictionary:
	if rising or limp or prone:
		return {}
	var d := dials if not dials.is_empty() else PostPose.dials(rng_seed)
	global_rotation.y = PostPose.yaw(global_position, threat, d)
	# The joints don't hang on where the threat is (the turn's his yaw): worked out once for his dials.
	if post_pose.is_empty() or d.hash() != _post_made:
		post_pose = PostPose.make(self, d)
		_post_made = d.hash()
	pose = &"post"
	return d


## `ahead`: its maths done already this tick (`prepare`).
func _apply_pose(delta: float, snap := false, ahead := false) -> void:
	if not ahead:
		_pose_maths(delta, snap)
	_pose_writes(delta, snap)


## His pose's maths for this tick, his own data only (no node, no physics, no signal while he's on
## no clip; PeopleTick runs it on a worker then, `prepare`): each joint's goal, the blends, the
## flinch springs, his breath, into `_rots` (degrees, in `pivots`' order). A clip's turns go to
## `_pose_clip` / `_pose_played` for the writes.
func _pose_maths(delta: float, snap: bool, worker := false) -> void:
	_pn_job = false
	_pn_defer = false
	if not worker:
		_pose_unlive()
	_breath += delta * breath_rate()
	var target: Dictionary = POSES[pose] if pose != &"post" else post_pose
	var blend := 1.0 if snap else clampf(delta * 6.0, 0.0, 1.0)
	if rising:
		_rise_t += delta
		_rise_k = smoothstep(0.0, 1.0, clampf(_rise_t / float(_rise_stages[_rise_i][2]), 0.0, 1.0))
	_pose_clip = _mocap_now(delta)
	_pose_played = _clip_now(delta)
	var lc: MotionClip = _lib.plan(self, delta) if _lib != null else null
	_pose_lib_hit = _lib.hit_now(delta) if _lib != null else {}
	var overlay := _gait_overlay(delta) if _pose_clip.is_empty() and _mocap_w <= 0.0 and _clip_w <= 0.0 \
			and (_lib == null or _lib.w <= 0.0) else {}
	_injury_targets()
	# (Asked of every joint every tick: only the lists with something in them.)
	var injured := not _injury_now.is_empty() or not _injury_w.is_empty()
	var leans := not overlay.is_empty() or not pose_offsets.is_empty() or not _stumble_lean.is_empty() or not _favour_lean.is_empty() \
			or not gesture_offsets.is_empty()
	var track := _hands_goals(delta, snap, target)
	if worker and (_pn_id >= 0 or _pose_native_ok(lc, snap, injured, track)):
		# Step 15 (#1714): the rest on the main thread after the workers, natively
		# (`pose_batch_run`), or in script once the native has handed him back.
		_pn_clip = lc
		_pn_delta = delta
		_pn_target = target
		_pn_blend = blend
		_pn_overlay = overlay
		_pn_injured = injured
		_pn_leans = leans
		_pn_track = track
		if _pose_native_ok(lc, snap, injured, track):
			_pose_native_job(lc, delta, blend, overlay, leans)
		else:
			_pn_defer = true
		return
	_pose_lib = _lib.frame(lc) if _lib != null else {}
	_pose_joints(delta, target, blend, overlay, injured, leans, track)


## The longest step a flinch's spring is taken in (s). Stepped once over a far man's tick (8 frames,
## 0.133 s: PeopleTick) it grew instead of dying away (stiffness 220, damping 18: it gains past 0.082 s
## a step, x1.6 a tick at 0.133), so a far man who flinched (a seated man bumped) had his back's joints
## at 1e36 degrees within half a minute, then infinity, and his parts' transforms were NaN from there
## (#2208's red: the bank clerk, `tests/test_card_play.gd`). Ticks of a thirtieth or less take one step
## as they always did; `pose.rs` steps its flinches the same.
const FLINCH_STEP := 1.0 / 30.0


## A flinch's spring `delta` on (`f`: [its offset, its speed], changed in place).
static func _flinch_step(f: Array, delta: float) -> void:
	var n := maxi(1, ceili(delta / FLINCH_STEP - 0.001))
	var h := delta / n
	for step in n:
		f[1] += (-f[0] * 220.0 - f[1] * 18.0) * h
		f[0] += f[1] * h


## `_pose_maths`' per-joint loop: each joint's goal, the blends, the flinch springs, his breath, into
## `_rots` (degrees, in `pivots`' order).
func _pose_joints(delta: float, target: Dictionary, blend: float, overlay: Dictionary, injured: bool, leans: bool,
		track: Dictionary) -> void:
	_rots.resize(pivots.size())
	var i := 0
	for sid: StringName in pivots:
		var tracked := track.has(sid)
		var goal: Vector3 = track[sid] if tracked else target.get(sid, Vector3.ZERO)
		if leans:
			goal += overlay.get(sid, Vector3.ZERO) + pose_offsets.get(sid, Vector3.ZERO) + gesture_offsets.get(sid, Vector3.ZERO) \
					+ _stumble_lean.get(sid, Vector3.ZERO) + _favour_lean.get(sid, Vector3.ZERO)
		if injured:
			goal = _injured(sid, goal, delta)
		if sid == &"upper_arm_r" and (pose == &"aim" or pose == &"crouch_aim"):
			goal.x += aim_pitch
		var now: Vector3 = _pose_now.get(sid, goal)
		if tracked:
			now = goal  # the track is the path: followed, not blended to
		else:
			now = now.lerp(goal, blend) if not rising else (_rise_pose_from.get(sid, now) as Vector3).lerp(goal, _rise_k)
		_pose_now[sid] = now
		var f: Array
		if lean_pose:
			# (`lean_pose`: his entry made once and changed in place; a flinch at rest stays at rest.)
			var fv: Variant = _flinch.get(sid)
			if fv == null:
				f = [Vector3.ZERO, Vector3.ZERO]
				if delta > 0.0:
					_flinch[sid] = f
			else:
				f = fv
				if delta > 0.0 and (f[0] != Vector3.ZERO or f[1] != Vector3.ZERO):
					_flinch_step(f, delta)
		else:
			f = _flinch.get(sid, [Vector3.ZERO, Vector3.ZERO])
			if delta > 0.0:
				# A damped spring pulls the flinch back to the pose.
				_flinch_step(f, delta)
				_flinch[sid] = f
		var rot: Vector3 = now + f[0]
		if sid == &"chest":
			var shock := physiology.shock()
			var gasp := 2.5 if shock > AGONAL_SHOCK else 1.0
			rot.x += sin(_breath * 1.6) * 1.2 * gasp * (1.0 + shock * 2.0 + (1.0 - physiology.breath_capacity()) * 1.5)
		_rots[i] = rot
		i += 1


## The arms' goals this tick while his hands go up or come down (HANDS_UP_KEYS), segment -> turn
## (degrees), or {} (the pose's own goals then, blended as any pose's). Entering hands_up starts the
## way up from where his arms are; leaving it, the way down to the new pose. His own data only
## (runs in `_pose_maths`, on a worker under PeopleTick).
func _hands_goals(delta: float, snap: bool, target: Dictionary) -> Dictionary:
	if pose != _hands_was:
		var up := pose == &"hands_up"
		_hands_track = 0
		if not snap and not rising and (up or _hands_was == &"hands_up"):
			_hands_track = 1 if up else 2
			_hands_t = 0.0
			_hands_from.clear()
			for sid in _HANDS_UP_JOINTS:
				var was: Vector3 = _pose_now.get(sid, (POSES[_hands_was] as Dictionary).get(sid, Vector3.ZERO)
						if POSES.has(_hands_was) else Vector3.ZERO)
				_hands_from[sid] = _quat_deg(was)
		_hands_was = pose
	if _hands_track == 0 or snap or rising:
		_hands_track = 0
		return {}
	_hands_t += delta
	var end := HANDS_UP_TIME if _hands_track == 1 else HANDS_DOWN_TIME
	if _hands_t >= end:
		_hands_track = 0
		return {}  # the pose's own turns from here (their numbers, not a quaternion's other branch)
	var out := {}
	if _hands_track == 2:
		var k := smoothstep(0.0, 1.0, _hands_t / end)
		for sid in _HANDS_UP_JOINTS:
			var to := _quat_deg(target.get(sid, Vector3.ZERO))
			out[sid] = _deg_quat((_hands_from[sid] as Quaternion).slerp(to, k))
		return out
	# Up: an ease-out to the overshoot (quick off the mark, slowing into it), then a smooth settle.
	var over_t: float = HANDS_UP_KEYS[-1][0]
	var t := _hands_t
	if t < over_t:
		var x := t / over_t
		t = over_t * (1.0 - (1.0 - x) * (1.0 - x))
	var a_t := 0.0
	var b_t := end
	var b_i := HANDS_UP_KEYS.size()
	for j in HANDS_UP_KEYS.size():
		if t < float(HANDS_UP_KEYS[j][0]):
			b_i = j
			b_t = HANDS_UP_KEYS[j][0]
			break
		a_t = HANDS_UP_KEYS[j][0]
	var f := clampf((t - a_t) / maxf(b_t - a_t, 1e-4), 0.0, 1.0)
	if b_i == HANDS_UP_KEYS.size():
		f = smoothstep(0.0, 1.0, f)
	for sid in _HANDS_UP_JOINTS:
		var qa: Quaternion = _hands_from[sid] if b_i == 0 else _quat_deg(HANDS_UP_KEYS[b_i - 1][1][sid])
		var qb := _quat_deg(target.get(sid, Vector3.ZERO) if b_i == HANDS_UP_KEYS.size() else HANDS_UP_KEYS[b_i][1][sid])
		out[sid] = _deg_quat(qa.slerp(qb, f))
	return out


static func _quat_deg(d: Vector3) -> Quaternion:
	return Quaternion.from_euler(d * (PI / 180.0))


static func _deg_quat(q: Quaternion) -> Vector3:
	return q.get_euler() * (180.0 / PI)


## The pose's writes, on the main thread: each joint turned to its `_rots` (or its clip's turn),
## then the rig, the hands and the rest of the tick's pose work.
func _pose_writes(delta: float, snap: bool) -> void:
	var clip := _pose_clip
	var played := _pose_played
	var lib := _pose_lib
	var lib_w := _lib.w if _lib != null else 0.0
	var lib_hit := _pose_lib_hit
	# The clip has his legs and hips always; the rest of him only standing easy (aiming, his hands
	# up or bound, clutching a wound, the pose has his arms and back).
	var all_of_him := pose == &"stand"
	var writes := 0
	if _pn_job and _pn_id >= 0:
		# Step 15: worked out natively after the workers; his joints set there too.
		_pn_job = false
		var r: Array = pose_core.write(_pn_id, _pose_lean_now())
		_pose_lib = r[0]
		_lib.clav_k = r[1]
		writes = r[2]
	elif flat_pose and lib_w >= 1.0 and _mocap_w <= 0.0 and _clip_w <= 0.0 and lib_hit.is_empty() and _injury_w.is_empty():
		writes = _pose_writes_lib(lib)
	else:
		writes = _pose_writes_joints(clip, played, lib, lib_w, lib_hit, all_of_him)
	Prof.count(&"q_writes", writes)
	_pose_writes_after(delta, snap)


## `_pose_writes`' joints for a man wholly on his library clip (step 5d, #1515): no mocap, played clip,
## hit or wound's hold, so each joint the clip has is set to its turn (with what's on top of the pose on
## top of it, in the same order) and the others to the pose's, set only if they moved, as ever. Asks
## nothing per joint that can't apply (the clips' and the wound's lists, the slerp at full weight).
func _pose_writes_lib(lib: Dictionary) -> int:
	var leans := not pose_offsets.is_empty() or not gesture_offsets.is_empty() or not _stumble_lean.is_empty() \
			or not _favour_lean.is_empty()
	var writes := 0
	var i := 0
	for sid: StringName in pivots:
		var rot := _rots[i]
		i += 1
		var pv := pivots[sid] as Node3D
		var lq: Variant = lib.get(sid)
		if lq != null:
			_pose_set[sid] = _NOT_SET
			var lx: Vector3 = (_flinch.get(sid, _NO_FLINCH) as Array)[0]
			if leans:
				lx = lx + pose_offsets.get(sid, Vector3.ZERO) + gesture_offsets.get(sid, Vector3.ZERO) \
						+ _stumble_lean.get(sid, Vector3.ZERO) + _favour_lean.get(sid, Vector3.ZERO)
			pv.quaternion = lq if lx == Vector3.ZERO else (lq as Quaternion) * Quaternion.from_euler(lx * (PI / 180.0))
			writes += 1
			continue
		var was: Array = _pose_set.get(sid, _NOT_SET)
		if was[0] != rot or was[1] != pv.transform:
			pv.rotation_degrees = rot
			writes += 1
			_pose_set[sid] = [rot, pv.transform]
	return writes


## `_pose_writes`' joints in general: any layer (mocap, a played clip, the library's at part weight, a
## hit) over the pose, joint by joint.
func _pose_writes_joints(clip: Dictionary, played: Dictionary, lib: Dictionary, lib_w: float, lib_hit: Dictionary,
		all_of_him: bool) -> int:
	var writes := 0
	var i := 0
	for sid: StringName in pivots:
		var rot := _rots[i]
		i += 1
		var pv := pivots[sid] as Node3D
		var mocap_here := _mocap_w > 0.0 and clip.has(sid) and (all_of_him or _MOCAP_ALWAYS.has(String(sid).trim_suffix("_r").trim_suffix("_l")))
		var clip_here := _clip_w > 0.0 and played.has(sid)
		# A joint his wound has (a cut nerve's dropped wrist, a hurt leg's hold) goes to the wound as
		# its hold comes on (`_injury_w`, 0..1: no snap from the clip to the pose).
		var lib_j := lib_w * (1.0 - clampf(float(_injury_w.get(sid, 0.0)), 0.0, 1.0))
		var lib_here := lib_j > 0.0 and lib.has(sid)
		var hit_here := lib_hit.has(sid)
		# Set only if it moved: each set is a transform change down the joint's subtree into its
		# parts' physics state, and a man standing easy moves little but his chest once his pose
		# has settled. Exactly as last set, and nothing else (a hand to a wound, a clip) has turned
		# the joint since: setting it again would change nothing. (Within a hundredth of a degree
		# was tried: 19 of the physics lab's 151 falls went another way.)
		var was: Array = _pose_set.get(sid, _NOT_SET)
		var layered := mocap_here or clip_here or lib_here or hit_here
		# The library clip wholly has the joint: its turn is set alone (the pose's under it would be
		# written for nothing).
		var lib_only := lib_here and lib_j >= 1.0 and not (mocap_here or clip_here)
		if lib_only:
			_pose_set[sid] = _NOT_SET
		elif layered or was[0] != rot or was[1] != pv.transform:
			pv.rotation_degrees = rot
			writes += 1
			_pose_set[sid] = [rot, pv.transform] if not layered else _NOT_SET
		if lib_here:
			# The library clip under any played one (a kick, his own walk lead over it), what's on
			# top of any pose on top of it, as the played clip's.
			var lf: Vector3 = (_flinch.get(sid, _NO_FLINCH) as Array)[0]
			var lx: Vector3 = lf + pose_offsets.get(sid, Vector3.ZERO) + gesture_offsets.get(sid, Vector3.ZERO) + _stumble_lean.get(sid, Vector3.ZERO) \
					+ _favour_lean.get(sid, Vector3.ZERO)
			var lq: Quaternion = lib[sid] if lx == Vector3.ZERO else (lib[sid] as Quaternion) * Quaternion.from_euler(lx * (PI / 180.0))
			pv.quaternion = lq if lib_only else pv.quaternion.slerp(lq, lib_j)
			writes += 1
		if mocap_here or clip_here:
			# The clip's turn, with what's on top of any pose (a flinch, a staged touch, his fold
			# as he stumbles, the lean his wounds give him) on top of it. The played clip leads
			# every joint it has.
			var flinch: Vector3 = (_flinch.get(sid, _NO_FLINCH) as Array)[0]
			var extra: Vector3 = (flinch + pose_offsets.get(sid, Vector3.ZERO) + gesture_offsets.get(sid, Vector3.ZERO) + _stumble_lean.get(sid, Vector3.ZERO)
					+ _favour_lean.get(sid, Vector3.ZERO)) * (PI / 180.0)
			if mocap_here:
				pv.quaternion = pv.quaternion.slerp((clip[sid] as Quaternion) * Quaternion.from_euler(extra), _mocap_w)
				writes += 1
			if clip_here:
				pv.quaternion = pv.quaternion.slerp((played[sid] as Quaternion) * Quaternion.from_euler(extra), _clip_w)
				writes += 1
	if not lib_hit.is_empty():
		# A small hit on top of all of it (LibraryMotion.hit_now): each joint turned by the clip's.
		for sid: StringName in lib_hit:
			var hp := pivots.get(sid) as Node3D
			if hp:
				hp.quaternion = hp.quaternion * (lib_hit[sid] as Quaternion)
				writes += 1
	return writes


## The rest of `_pose_writes` after the joints: the rig, the hands and the tick's other pose work.
func _pose_writes_after(delta: float, snap: bool) -> void:
	_lib_switch()
	_place_rig(delta, snap)
	if _clip_w > 0.0:
		_clip_strikes(delta)
	_reach_step()
	_grab_step(delta)
	_sling_step(delta)
	if gait == &"crawl" or _crawl_w > 0.0:
		_crawl_hands(delta)
	if held_gun != null and not gun_holstered:
		curl_hand("r", 0.85)


# --- His pose native (sixty-people step 15, #1714) ----------------------------------------------

## The plugin's PoseCore (pose.rs): for a man wholly on his library clip, his clip's frame (the sample,
## his arm swing, the crossing, the clavicles), `_pose_joints`' loop and `_pose_writes_lib`'s sets, in
## Rust; the same maths as the script's. His choices stay in script on the workers (`LibraryMotion.plan`),
## the maths run for every such man in one call after them (`pose_batch_run`), his writes in his tick.
## Null without the plugin or with `--pose-core=script`: the script does it all.
static var pose_core: Object = ClassDB.instantiate(&"PoseCore") \
		if ClassDB.class_exists(&"PoseCore") and not "--pose-core=script" in OS.get_cmdline_user_args() else null
## The A/B switch (perf_bench `--native-pose-ab`): on, the native pose; off, the script's.
static var native_pose := true
## Each pose's index in pose_core (its goals registered once, on the main thread).
static var _pose_ids := {}
## While PeopleTick's workers run the first halves (`pose_batch_open`): a man's pose maths that the
## native does, or that need it to hand him back first, wait for `pose_batch_run`.
static var _pn_batching := false
## Men whose maths the native did, all told (the tests, the bench).
static var _pn_men := 0
static var _NO_LEANS := PackedVector3Array()  ## (never changed: an empty one, shared)
## His id in pose_core while it has his pose's state (-1: the script has it). Script that reads or
## changes his pose now, flinches, joints' records or clip frames takes them back first (`_pose_unlive`).
var _pn_id := -1
## This tick: his maths queued for the native (`_pn_job`), or left for the main thread in script
## (`_pn_defer`); the plan they go on.
var _pn_job := false
var _pn_defer := false
var _pn_args := PackedFloat64Array()
var _pn_lean_goals := PackedVector3Array()
var _pn_clip: MotionClip
var _pn_delta := 0.0
var _pn_target := {}
var _pn_blend := 0.0
var _pn_overlay := {}
var _pn_injured := false
var _pn_leans := false
var _pn_track := {}
## His pivots' channels in the clips (LibraryMotion.ALL's order), worked out once; empty: a pivot
## the clips don't know (the native never has him).
var _pn_chans := PackedInt32Array()


static func pose_batch_open() -> void:
	_pn_batching = pose_core != null and native_pose
	if _pn_batching and _pose_ids.is_empty():
		for p: StringName in POSES:
			var goals := PackedVector3Array()
			var t: Dictionary = POSES[p]
			for sid: StringName in LibraryMotion.ALL:
				goals.append(t.get(sid, Vector3.ZERO))
			_pose_ids[p] = pose_core.add_pose(goals)


## After the workers (PeopleTick): each man whose maths waited, worked out: natively in one call, or in
## script once the native has handed him back.
static func pose_batch_run(batch: Array[HumanBody]) -> void:
	if not _pn_batching:
		return
	_pn_batching = false
	var queued := false
	for man: HumanBody in batch:
		if man._pn_job:
			if man._pose_native_queue():
				queued = true
			else:
				man._pose_rest()
		elif man._pn_defer:
			man._pose_rest()
	if queued:
		_pn_men += pose_core.run()


## Whether the native can work out his pose this tick: wholly on his library clip (the writes' plain
## path, `_pose_writes_lib`), nothing else on his joints (no mocap, played clip, hit, wound, his hands
## on their way up or down, getting up), a pose with fixed goals.
func _pose_native_ok(lc: MotionClip, snap: bool, injured: bool, track: Dictionary) -> bool:
	return native_pose and _pn_batching and flat_pose and lean_pose and lc != null and not snap and not rising \
			and _lib.w >= 1.0 and _mocap_w <= 0.0 and _clip_w <= 0.0 and _pose_clip.is_empty() and _pose_played.is_empty() \
			and _pose_lib_hit.is_empty() and not injured and track.is_empty() and _injury_w.is_empty() \
			and _pose_ids.has(pose) and LibraryMotion._native.has(_lib.move) and _pose_chans_ok()


func _pose_chans_ok() -> bool:
	if _pn_chans.size() != pivots.size():
		_pn_chans.clear()
		for sid: StringName in pivots:
			_pn_chans.append(LibraryMotion.ALL.find(sid))
	return not _pn_chans.has(-1)


## His tick for the native (pose.rs `Job`), on the worker: the plan's numbers and his leans.
func _pose_native_job(lc: MotionClip, delta: float, blend: float, overlay: Dictionary, leans: bool) -> void:
	var shock := physiology.shock()
	var gasp := 2.5 if shock > AGONAL_SHOCK else 1.0
	var chest := sin(_breath * 1.6) * 1.2 * gasp * (1.0 + shock * 2.0 + (1.0 - physiology.breath_capacity()) * 1.5)
	var aim := aim_pitch if pose == &"aim" or pose == &"crouch_aim" else 0.0
	_pn_args = PackedFloat64Array([LibraryMotion._native[_lib.move], _lib._at, LibraryMotion.mask_bits(_lib._mask), _lib.arm_k,
			1.0 if absf(_lib.arm_k - 1.0) > 0.01 else 0.0, _lib._xf, 1.0 if _lib.switched else 0.0, delta, blend,
			_pose_ids[pose], aim, chest])
	_pn_lean_goals = _NO_LEANS
	if leans and sparse_leans:
		_pn_lean_goals = _leans_packed([overlay, pose_offsets, gesture_offsets, _stumble_lean, _favour_lean])
	elif leans:
		_pn_lean_goals = PackedVector3Array()
		for sid: StringName in pivots:
			_pn_lean_goals.append(overlay.get(sid, Vector3.ZERO) + pose_offsets.get(sid, Vector3.ZERO)
					+ gesture_offsets.get(sid, Vector3.ZERO) + _stumble_lean.get(sid, Vector3.ZERO) + _favour_lean.get(sid, Vector3.ZERO))
	_pn_job = true


## His job queued (the native given his state first if it hasn't it). False: the script's, then.
func _pose_native_queue() -> bool:
	if _pn_id < 0:
		var sids := []
		var nodes := []
		for sid: StringName in pivots:
			sids.append(sid)
			nodes.append(pivots[sid])
		_pn_id = pose_core.enter(sids, _pn_chans, nodes, _pose_now, _flinch, _pose_set, _lib._last, _lib._from)
	if _pn_id >= 0 and pose_core.queue(_pn_id, _pn_args, _pn_lean_goals):
		_lib.switched = false  # the native has crossed from its own last frame
		return true
	_pn_job = false
	return false


## The rest of his maths in script on the main thread (the native handed him back first).
func _pose_rest() -> void:
	_pn_job = false
	_pn_defer = false
	_pose_unlive()
	_pose_lib = _lib.frame(_pn_clip) if _lib != null else {}
	_pose_joints(_pn_delta, _pn_target, _pn_blend, _pn_overlay, _pn_injured, _pn_leans, _pn_track)


## His pose's state back from the native, if it has it: his pose now, flinches, the joints' records,
## the clip's last frames and shares, and its last maths (`_rots`, `_pose_lib`) for writes still to come.
func _pose_unlive() -> void:
	if _pn_id < 0:
		return
	var st: Dictionary = pose_core.leave(_pn_id)
	_pn_id = -1
	if st.is_empty():
		return
	_pose_now.merge(st.now, true)
	_flinch.merge(st.flinch, true)
	_pose_set.merge(st.set, true)
	if _lib != null:
		_lib._last = st.last
		_lib._from = st.from
		_lib.clav_k = st.clav_k
		if _lib.switched:
			_lib._from = _lib._last.duplicate()  # the plan crossed while the native had his last frame
	if st.ran:
		_rots = st.rots
		_pose_lib = st.frame


## What's on top of his pose now, each joint (`pivots`' order) for the native's writes; empty: nothing.
func _pose_lean_now() -> PackedVector3Array:
	if pose_offsets.is_empty() and gesture_offsets.is_empty() and _stumble_lean.is_empty() and _favour_lean.is_empty():
		return _NO_LEANS
	if sparse_leans:
		return _leans_packed([pose_offsets, gesture_offsets, _stumble_lean, _favour_lean])
	var out := PackedVector3Array()
	for sid: StringName in pivots:
		out.append(pose_offsets.get(sid, Vector3.ZERO) + gesture_offsets.get(sid, Vector3.ZERO)
				+ _stumble_lean.get(sid, Vector3.ZERO) + _favour_lean.get(sid, Vector3.ZERO))
	return out


## Each joint's place in `pivots`' order (built from it when empty; cleared when the joints are made again).
var _pivot_at := {}


## The lists' entries summed joint by joint, in `pivots`' order, from the keys they have (step 18, #1762):
## the same as `a.get(sid, ZERO) + b.get(sid, ZERO) + ...` for each joint, left to right (a joint a list
## lacks adds nothing: x + 0 is x, and the first sum's ZERO + a gives what a.get + 0 gave, -0 included).
## A key that's no joint is left out, as there. His own data only: safe on a worker.
func _leans_packed(lists: Array) -> PackedVector3Array:
	if _pivot_at.size() != pivots.size():
		_pivot_at.clear()
		var n := 0
		for sid: StringName in pivots:
			_pivot_at[sid] = n
			n += 1
	var out := PackedVector3Array()
	out.resize(pivots.size())  # (zeros)
	for d: Dictionary in lists:
		for sid: Variant in d:
			var i: int = _pivot_at.get(sid, -1)
			if i >= 0:
				out[i] += d[sid]
	return out


const _MOCAP_ALWAYS := ["pelvis", "thigh", "shin", "foot"]
## Each pivot as _apply_pose last set it: [its rotation (degrees), its transform after].
var _pose_set := {}
const _NOT_SET := [Vector3.INF, Transform3D()]
const _NO_FLINCH := [Vector3.ZERO, Vector3.ZERO]
## The tick's pose from _pose_maths, for _pose_writes: each joint's turn (degrees, `pivots`' order)
## and a clip's turns.
var _rots := PackedVector3Array()
var _pose_clip := {}
var _pose_played := {}


## This tick's frame of the walk or run clip (segment -> Quaternion, blended between the clip's
## samples by where he is in his stride), or {} when there's none (not walking or running, the
## experiment off). Its phase goes with the ground he covers, a stride per the clip's stride
## (scaled to his legs), so his planted foot stays planted whatever his speed.
func _mocap_now(delta: float) -> Dictionary:
	var c := {}
	if mocap_gait and (gait == &"walk" or gait == &"run") and move_speed >= 0.05:
		c = _mocap_clip(gait)
	if not c.is_empty():
		_mocap_last = c
		_mocap_w = move_toward(_mocap_w, 1.0, delta * 5.0)
		var ph0 := _gait_phase
		_gait_phase = fmod(_gait_phase + delta * move_speed / float(c.stride) * TAU, TAU)
		if Footfall.on:
			_footfall(ph0)
	else:
		_mocap_w = move_toward(_mocap_w, 0.0, delta * 5.0)
		c = _mocap_last if _mocap_w > 0.0 else {}
	if c.is_empty():
		return {}
	var frames: Array = c.frames
	var at := _gait_phase / TAU * frames.size()
	var i0 := int(at) % frames.size()
	var i1 := (i0 + 1) % frames.size()
	var k := at - floorf(at)
	var out := {}
	for sid: StringName in frames[i0]:
		out[sid] = (frames[i0][sid] as Quaternion).slerp(frames[i1][sid], k)
	var hh: Array = c.hip_height
	_mocap_hips = lerpf(hh[i0], hh[i1], k) if hh.size() == frames.size() else -1.0
	return out


static func _mocap_clip(g: StringName) -> Dictionary:
	if not _mocap_clips.has(g):
		var clip := {}
		var path := "res://assets/animations/cmu_gait/%s.json" % g
		if FileAccess.file_exists(path):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			var frames := []
			for fr: Dictionary in d.frames:
				var q := {}
				for key: String in fr:
					var a: Array = fr[key]
					q[StringName(key)] = Quaternion(a[0], a[1], a[2], a[3]).normalized()
				frames.append(q)
			clip = {"stride": float(d.stride_m), "frames": frames, "hip_height": d.get("hip_height", [])}
		_mocap_clips[g] = clip
	return _mocap_clips[g]


## Play a clip of motion (assets/animations/<name>.json, MotionClip) as the targets his pose
## follows: its turns lead every joint it has, its travel moves him through the same sliding and
## grounding as walking, and physics wins where they fight (a wall stops the travel, a chair leg
## his boot meets takes the blow, a ball that drops him ends the clip). Returns its length in
## seconds (0: no such clip). `clip_done` when it ends (not looping); `clip_event` at its marks.
func play_clip(clip_name: StringName, speed := 1.0, loop := false, opts := {}) -> float:
	var c := MotionClip.load_clip(clip_name, BodyBuilds.clip_build(person_id))  # his build's version (#1697)
	if c == null or limp:
		return 0.0
	_clip = c
	_clip_opts = opts
	_clip_t = 0.0
	_clip_speed = maxf(speed, 0.01)
	_clip_loop = loop
	_clip_hold = 0.0
	_clip_struck.clear()
	_clip_part_was.clear()
	_clip_hips = -1.0
	_clip_checked = global_position
	_clip_at = global_position
	return c.length()


## Let the clip go (he eases back to his pose over a fifth of a second).
func stop_clip() -> void:
	_clip = null
	_clip_hold = 0.0


func clip_playing() -> bool:
	return _clip != null


func clip_name() -> StringName:
	return _clip.name if _clip != null else &""


## How far into the clip he is (s).
func clip_time() -> float:
	return _clip_t if _clip != null else 0.0


## This tick's frame of the played clip (segment -> Quaternion), its time advanced and its travel
## walked, or {} when there's none and he's eased off the last one.
func _clip_now(delta: float) -> Dictionary:
	if _clip == null:
		_clip_w = move_toward(_clip_w, 0.0, delta * 5.0)
		return _clip_last if _clip_w > 0.0 else {}
	var c := _clip
	var t0 := _clip_t
	if _clip_hold > 0.0:
		_clip_hold -= delta
	else:
		_clip_t += delta * _clip_speed
	var len := c.length()
	var ended := _clip_t >= len
	if ended and _clip_loop and len > 0.0:
		_clip_t = fmod(_clip_t, len)
		ended = false
	var t1 := minf(_clip_t, len)
	_clip_w = move_toward(_clip_w, 1.0, delta * 5.0)
	# His travel this tick, in the clip's frame (the way he faced as it began: the clip plays in
	# that frame, his turning in it carried by his pelvis's turn, so the node never turns with
	# the clip), walked as a step is (stopped by walls and people; then his feet on whatever's
	# under him). All of it from the first tick, not eased in (#1704: the clip's feet stand where
	# its root puts them, so travel lost to the ease slid them, the carry's 5 cm), however slow
	# (walking's _slide skips under half a mm a tick: the knock's sway was never walked). A slow
	# tick (a sway, a seated man's shift) moves him as it is, and the slow path is cast once it
	# adds up to CLIP_CHECK_M, so no wall is crept through (a cast and five rays a tick for every
	# card player's sway was over the table's budget).
	var d := c.root_at(t1) - c.root_at(t0) if t1 >= t0 else c.root_at(t1) + (c.root_at(len) - c.root_at(t0))
	d.y = 0.0
	if not rising and not prone and not (stumbling > 0.0) and d.length() > 1e-6 and _clip_opts.get("travel", true):
		var step := global_basis * d
		if global_position.distance_to(_clip_at) > 1e-4:
			_clip_checked = global_position  # something else moved him (and cast its own way)
		var from := global_position
		var to := from + step
		if step.length() < 0.0005 and to.distance_to(_clip_checked) < CLIP_CHECK_M:
			global_position = to
		else:
			global_position = _clip_checked
			_slide(to - _clip_checked, 1e-5)
			_snap_to_ground()
			_clip_checked = global_position
		_clip_at = global_position
		var moved := Vector3(global_position.x - from.x, 0.0, global_position.z - from.z)
		move_speed = moved.length() / maxf(delta, 1e-4)
		gait = &"walk" if move_speed >= 0.05 else gait
		_moved_this_tick = true
	_clip_hips = c.hips_at(t1)
	_clip_last = c.sample(t1)
	for ev: String in c.events_between(t0, t1):
		clip_event.emit(c.name, ev)
	if ended:
		var n := c.name
		_clip = null
		clip_done.emit(n)
	return _clip_last


## A part the clip swings (a kicking boot) meets what's in its way: a kit prop's member takes the
## blow of its speed and the leg's share of him (KitProp.take_blow: it breaks, moves or holds), once
## each. Held, the boot stops on it a moment (the clip stands) rather than passing through.
func _clip_strikes(delta: float) -> void:
	var c := _clip if _clip != null else null
	if c == null or c.strikes.is_empty() or delta <= 0.0:
		return
	var space := World.space(self)
	for sid: StringName in c.strikes:
		var part := parts.get(sid) as CollisionObject3D
		if part == null:
			continue
		var now := part.global_transform
		var was: Variant = _clip_part_was.get(sid)
		_clip_part_was[sid] = now
		if was == null:
			continue
		var v := (now.origin - (was as Transform3D).origin) / delta
		if v.length() < CLIP_STRIKE_SPEED:
			continue
		var shape := part.get_child(0) as CollisionShape3D
		if shape == null or shape.shape == null:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape.shape
		q.collision_mask = Layers.WORLD
		q.exclude = _own_rids()
		# A boot at 7 m/s moves 12 cm a tick, more than a chair leg is thick: its sweep is tested at
		# a few points between where it was and where it is.
		var hits: Array[Dictionary] = []
		var local := part.global_transform.affine_inverse() * shape.global_transform
		for k in range(1, 5):
			q.transform = (was as Transform3D).interpolate_with(now, k / 4.0) * local
			Prof.count(&"q_body")
			for hit: Dictionary in space.intersect_shape(q, 4):
				hits.append(hit)
			if not hits.is_empty():
				break
		for hit: Dictionary in hits:
			var m := Structure.resolve(hit).get("collider") as StructureMember
			if m == null or m.broken or _clip_struck.has(m):
				continue
			var s := m.get_parent()
			if s == null or not s.has_method(&"take_blow"):
				continue
			_clip_struck[m] = true
			var at := m.global_transform.origin
			Prof.count(&"q_body")
			var pairs := space.collide_shape(q, 1)
			if pairs.size() >= 2:
				at = pairs[1]
			var result: StringName = s.call(&"take_blow", m, at, v * CLIP_BLOW_MASS, CLIP_BLOW_MASS)
			if result == &"broke":
				# The piece his boot broke goes off at his boot's speed, against his own leg: not a
				# blow on him (Structure._on_rubble_hit spares the man who broke it, a moment).
				s.set_meta(&"broken_by", [self, Engine.get_physics_frames()])
			clip_struck.emit(m, result, v.length())
			# The boot's energy went into what it met, and the clip's follow-through is off: a part
			# moved by script would plough on through the chair and the man in it, throwing him as
			# a wall would. Held, the boot stands on the wood a moment; broke or moved, he eases
			# back off the kick (the chair and the man are physics' from here).
			if result == &"held":
				_clip_hold = maxf(_clip_hold, 0.15)
			else:
				stop_clip()
				return


## Swinging legs and arms while he moves: a walk, a run, a limp favouring the bad leg, a crawl.
## His stride on the swinging gait (m a stride): by his gait, shortened by what he carries.
func gait_stride() -> float:
	return float({&"walk": 1.3, &"run": 2.2, &"limp": 0.9, &"crawl": 0.5}.get(gait, 1.3)) * burden.step_scale()


## A foot down (#1760, Footfall's recorder, on only for a recording run): each half turn of his stride's
## phase, the foot on that side, half a stance off his line.
func _footfall(ph0: float) -> void:
	if floori(_gait_phase / PI) != floori(ph0 / PI):
		Footfall.plant_world(global_position + global_basis.x * (0.11 if _gait_phase < PI else -0.11))


func _gait_overlay(delta: float) -> Dictionary:
	var out := {}
	if gait == &"" or move_speed < 0.05:
		return out
	var stride := gait_stride()
	var ph0 := _gait_phase
	_gait_phase = fmod(_gait_phase + delta * move_speed / stride * TAU, TAU)
	if Footfall.on:
		_footfall(ph0)
	var s := sin(_gait_phase)
	var c := cos(_gait_phase)
	var aiming := pose == &"aim" or pose == &"crouch_aim" or pose == &"prone_aim"
	match gait:
		&"crawl":
			# (His arms: _crawl_hands puts them down on the floor. Swung, they went through it.)
			out[&"thigh_r"] = Vector3(-maxf(s, 0.0) * 20.0, 0, 10)
			out[&"thigh_l"] = Vector3(-maxf(-s, 0.0) * 20.0, 0, -10)
			out[&"shin_r"] = Vector3(-maxf(s, 0.0) * 50.0, 0, 0)
			out[&"shin_l"] = Vector3(-maxf(-s, 0.0) * 50.0, 0, 0)
		_:
			var run := gait == &"run"
			var short := burden.step_scale()  # a load shortens his steps (#1697)
			var amp_t := (40.0 if run else 22.0) * short
			var amp_s := (75.0 if run else 38.0) * lerpf(1.0, short, 0.5)
			var amp_a := 32.0 if run else 14.0
			var bad_r := gait == &"limp" and physiology.leg_power("r") - favouring(&"leg_r") \
					<= physiology.leg_power("l") - favouring(&"leg_l")
			# A leg he favours takes a shorter stride as it comes on; limping, the bad one a third.
			var k_r := 0.35 if gait == &"limp" and bad_r else lerpf(1.0, 0.5, favouring(&"leg_r"))
			var k_l := 0.35 if gait == &"limp" and not bad_r else lerpf(1.0, 0.5, favouring(&"leg_l"))
			out[&"thigh_r"] = Vector3(s * amp_t * k_r, 0, 0)
			out[&"thigh_l"] = Vector3(-s * amp_t * k_l, 0, 0)
			out[&"shin_r"] = Vector3(-maxf(c, 0.0) * amp_s * k_r, 0, 0)
			out[&"shin_l"] = Vector3(-maxf(-c, 0.0) * amp_s * k_l, 0, 0)
			if not aiming and pose != &"hands_bound":
				# A hurt arm is held, not swung.
				out[&"upper_arm_r"] = Vector3(-s * amp_a * (1.0 - favouring(&"arm_r")), 0, 0)
				out[&"upper_arm_l"] = Vector3(s * amp_a * (1.0 - favouring(&"arm_l")), 0, 0)
			if run:
				out[&"chest"] = Vector3(-12.0, 0, 0)
			if gait == &"limp":
				out[&"chest"] = Vector3(-6.0, 0, 8.0 * (1.0 if bad_r else -1.0) * absf(s))
	return out


## His bones' lengths, worked out once (#2145: his anatomy's his for good; asked several times a tick):
## leg (x: hip to ankle, `_leg_length`; y: his ankle's rest over his hip's); arm, side -> [shoulder to elbow,
## elbow to wrist].
var _legs_m := Vector2.ZERO
var _arms_m := {}


func _arm_m(side: String) -> Array:
	var m: Variant = _arms_m.get(side)
	if m == null:
		var elbow := _pivot_rest(StringName("forearm_" + side))
		m = [(elbow - _pivot_rest(StringName("upper_arm_" + side))).length(),
				(_pivot_rest(StringName("hand_" + side)) - elbow).length()]
		_arms_m[side] = m
	return m


## The rig's height and tilt: lowered so the lower foot is on the ground, or laid face-down.
func _place_rig(delta: float, snap: bool) -> void:
	if rising:
		_rise_step(delta)
		return
	var k := 1.0 if snap else clampf(delta * 8.0, 0.0, 1.0)
	if prone or pose == &"lie":
		_rig.rotation.x = lerp_angle(_rig.rotation.x, deg_to_rad(-90.0), clampf(delta * 3.0, 0.0, 1.0) if not snap else 1.0)
		_rig.position.y = lerpf(_rig.position.y, 0.16, k)
		_set_blocker(true)
		return
	if pose == &"on_back":
		_rig.rotation.x = deg_to_rad(90.0)
		_rig.position.y = 0.13
		_set_blocker(true)
		return
	_rig.rotation.x = 0.0
	if _rest_foot_y == 0.0:
		_rest_foot_y = _foot_height()
	var drop := _rest_foot_y - _foot_height() + _rig.position.y
	if _legs_m == Vector2.ZERO:
		_legs_m = Vector2(_leg_length(), _pivot_rest(&"foot_l").y - _pivot_rest(&"thigh_l").y)
	var leg_m := _legs_m.x
	var ankle_hip := _legs_m.y
	if _mocap_w > 0.0 and _mocap_hips >= 0.0:
		# On the clip his hips ride as the capture's did (a run leaves the ground: grounding his
		# lower foot dragged it along through the flight). Standing straight that's a leg length
		# above his ankles' rest: the rig where it stands.
		drop = lerpf(drop, _mocap_hips * leg_m + ankle_hip, _mocap_w)
	if _lib != null and _lib.w > 0.0 and _lib.hips >= 0.0 and _clip_w <= 0.0:
		# The library clip's hips, as the capture's: a crouch's down low, a run's off the ground.
		drop = lerpf(drop, _lib.hips * leg_m + ankle_hip, _lib.w)
	if _clip_w > 0.0 and _clip_hips >= 0.0:
		drop = lerpf(drop, _clip_hips * leg_m + ankle_hip, _clip_w)
		# The clip's hips as it has them, not trailing them (#1704: the smoothing is for his feet
		# finding the ground; a clip's height is already smooth, and its feet are set by it).
		k = lerpf(k, 1.0, _clip_w)
	_rig.position.y = lerpf(_rig.position.y, drop, k)
	_set_blocker(false)


## Library clips on or off as `Settings.library_motion` says (on the main thread: the clips load
## here, before any worker reads them).
func _lib_switch() -> void:
	var on: bool = Settings.library_motion
	if on != (_lib != null):
		_pose_unlive()
	if on and _lib == null:
		LibraryMotion.preload_clips()
		_lib = LibraryMotion.new()
		_lib.choose(self)
	elif not on and _lib != null:
		_lib = null
		_pose_lib = {}
		_pose_lib_hit = {}


## Thigh and shin (m).
func leg_length() -> float:
	return _leg_length()


func _leg_length() -> float:
	var t: Dictionary = anatomy.segments[&"thigh_l"]
	var s: Dictionary = anatomy.segments[&"shin_l"]
	return ((t.b as Vector3) - (t.a as Vector3)).length() + ((s.b as Vector3) - (s.a as Vector3)).length()


func _foot_height() -> float:
	var lowest := INF
	for sid: StringName in [&"foot_r", &"foot_l"]:
		var pv := pivots.get(sid) as Node3D
		if pv:
			lowest = minf(lowest, to_local(pv.global_position).y)
	return lowest if lowest < INF else 0.0


## His drawn fingers that his skinned hands hide told of their moves (`quiet` false) or not (A/Bs: the
## bench, the fight lab).
func quiet_hidden_fingers(quiet: bool) -> void:
	for fid: StringName in finger_bones:
		for bone: Node3D in finger_bones[fid]:
			for c in bone.get_children():
				if c is MeshInstance3D and not (c as MeshInstance3D).visible:
					(c as MeshInstance3D).set_notify_transform(not quiet)


## A drawn piece that was hidden and quiet (`quiet_fingers`) shown: told of its moves again, and its
## transform given to the renderer now.
static func _show_quiet(mi: MeshInstance3D) -> void:
	mi.visible = true
	if not mi.is_transform_notification_enabled():
		mi.set_notify_transform(true)
		RenderingServer.instance_set_transform(mi.get_instance(), mi.global_transform)


## The capsule that stops the player walking through him: upright, or lying along him.
func _set_blocker(lying: bool) -> void:
	if _blocker == null or not is_instance_valid(_blocker):
		return
	var bs := _blocker.get_child(0) as CollisionShape3D
	if lying:
		bs.position = Vector3(0, 0.18, -0.85)
		bs.rotation_degrees = Vector3(90, 0, 0)
	else:
		var h := clampf(anatomy.height + _rig.position.y, 0.9, anatomy.height)
		var at := Vector3(0, h * 0.5, 0)
		# (Stood still, it's where it was: 2 mm of his breath's rise is nothing to walk into, #2145.)
		if absf(bs.position.y - at.y) > 0.002 or bs.position.z != 0.0:
			bs.position = at
			bs.rotation_degrees = Vector3.ZERO


## How fast he breathes against a man at rest (about 15 a minute): faster short of breath (a lung
## holed or collapsing) and in shock (ATLS: 20-30 a minute in class II, over 35 in class IV).
func breath_rate() -> float:
	var p := physiology
	if not p.alive:
		return 0.0
	if p.blood_ml >= p.tuning.blood_ml and p.lung_damage.is_empty() and not p.airway_blood:
		return 1.0  # (nothing lost, nothing holed: what the sum below gives, #2145)
	if p.shock() > AGONAL_SHOCK:
		return 0.35  # the last of it: slow, deep gasps
	return 1.0 + (1.0 - p.breath_capacity()) * 1.2 + p.shock() * 1.0


## Seconds a breath takes now.
func breath_period() -> float:
	return TAU / 1.6 / maxf(breath_rate(), 0.1)


## His breath now, for his face (FaceLife, #2127 step 4): x from -1 (out) to 1 (in), in step with his
## chest; y how hard he's breathing (1 at rest; the chest's own sum: shock, a lung holed, the last gasps).
func breath_now() -> Vector2:
	var p := physiology
	if not p.alive:
		return Vector2.ZERO
	var shock := p.shock()
	return Vector2(sin(_breath * 1.6),
			(2.5 if shock > AGONAL_SHOCK else 1.0) * (1.0 + shock * 2.0 + (1.0 - p.breath_capacity()) * 1.5))


## His WoundSigns, made the first time it's wanted.
func signs_now() -> WoundSigns:
	if signs == null:
		signs = WoundSigns.new()
		signs.name = "WoundSigns"
		signs.body = self
		signs._rng.seed = hash(["signs", rng_seed])
		add_child(signs)
	return signs


## How fast he's going (his chest's speed, m/s, world).
func velocity_now() -> Vector3:
	return _velocity_now


## His own parts' bodies (for rays that mustn't stop on him).
func _own_rids() -> Array[RID]:
	if _rids.size() != parts.size():
		_rids.clear()
		for sid: StringName in parts:
			_rids.append((parts[sid] as CollisionObject3D).get_rid())
	return _rids


## What a wound does to how he holds himself, on top of the pose (the gore lab, Gray's Anatomy):
## the radial nerve cut, the wrist drops (he can't lift his hand); a broken forearm bone, the
## forearm and the arm hang; a broken kneecap, the knee won't bend (he walks stiff-legged on
## it); the gut torn, he walks hunched over it (on top of the falls' favouring).
const WRIST_DROP := 55.0
const GUT_HUNCH := {&"abdomen": Vector3(-12, 0, 0), &"chest": Vector3(-6, 0, 0), &"neck": Vector3(-4, 0, 0)}


## Each comes on as the hurt does, over a second or two (the falls' FAVOUR_RATE), not as a jerk.
const INJURY_ONSET := 1.5
var _injury_w := {}  ## segment -> how far its injury's hold has come on (0..1)


func _injured(sid: StringName, goal: Vector3, delta: float) -> Vector3:
	var t: Variant = _injury_now.get(sid)
	if t == null:
		if not _injury_w.is_empty():
			_injury_w.erase(sid)
		return goal
	var want: Vector3 = (Vector3.ZERO if t[0] else goal) + (t[1] as Vector3)
	if want == goal:
		_injury_w.erase(sid)
		return goal
	var w: float = minf(float(_injury_w.get(sid, 0.0)) + delta / INJURY_ONSET, 1.0)
	_injury_w[sid] = w
	return goal.lerp(want, smoothstep(0.0, 1.0, w))


## What his injuries do to each joint this tick, worked out once for all of them (_injured is
## asked for every joint every tick): segment -> [the pose replaced (it hangs, it won't bend),
## what's added to it]. Empty for a man with nothing wrong (most men, most of the time).
var _injury_now := {}


func _injury_targets() -> void:
	_injury_now.clear()
	var p := physiology
	if limp or (p.cut.is_empty() and p.broken.is_empty() and p.torn.is_empty()):
		return
	for side: String in ["r", "l"]:
		if p.cut.has(StringName("radial_nerve_" + side)):
			_injury_now[StringName("hand_" + side)] = [false, Vector3(0, 0, -WRIST_DROP if side == "r" else WRIST_DROP)]
		if (p.broken.has(StringName("radius_" + side)) or p.broken.has(StringName("ulna_" + side)) \
				or p.broken.has(StringName("humerus_" + side))) and (_grab.is_empty() or _grab.side != side) and not slung.has(side):
			# It hangs at his side.
			_injury_now[StringName("forearm_" + side)] = [true, Vector3.ZERO]
			_injury_now[StringName("upper_arm_" + side)] = [true, Vector3.ZERO]
		if p.broken.has(StringName("patella_" + side)):
			_injury_now[StringName("shin_" + side)] = [true, Vector3.ZERO]  # the knee won't bend
	# (Lying in a bed, the mattress holds his trunk: a standing man's hunch over a gut wound sat him up
	# off it, his head a foot over the pillow, #1872.)
	if (p.torn.has(&"stomach") or p.torn.has(&"small_intestine") or p.torn.has(&"large_intestine")) and pose != &"on_back":
		for sid: StringName in GUT_HUNCH:
			var t: Array = _injury_now.get(sid, [false, Vector3.ZERO])
			_injury_now[sid] = [t[0], (t[1] as Vector3) + (GUT_HUNCH[sid] as Vector3)]


## Near the end, in deep shock, his breathing turns to slow gasps (agonal breathing).
const AGONAL_SHOCK := 0.92


# --- After the wound: dressings, the limb off, healing (the gore lab, part E) -----------------

## A wound bound up (Physiology.treated): a bandage round the limb or the body at the wound, red
## through where it still bleeds; a belt above for a tourniquet; a broken arm in a sling across
## him; a broken leg splinted with two sticks.
func _bind_wound(how: StringName, seg: StringName) -> void:
	var vis: Node3D = visuals.get(seg)
	if vis == null or anatomy.segments[seg].capsules.is_empty():
		return
	var cap: Array = anatomy.segments[seg].capsules[0]
	var center := anatomy.segment_center(seg)
	var a: Vector3 = (cap[0] as Vector3) - center
	var b: Vector3 = (cap[1] as Vector3) - center
	var r := _limb_radius(seg, b - a, float(cap[2]))
	var at := (a + b) * 0.5
	if how == &"pressure":
		for w: Dictionary in wounds:
			if w.segment == seg and w.entry != null:
				var t := clampf(((w.entry as Vector3) - a).dot(b - a) / maxf((b - a).length_squared(), 1e-6), 0.0, 1.0)
				at = a.lerp(b, t)
	else:
		at = a.lerp(b, 0.2)  # high up the limb, toward the body
	var mi := MeshInstance3D.new()
	mi.name = "Bandage" if how == &"pressure" else "Tourniquet"
	var band := CylinderMesh.new()
	band.top_radius = r * 1.06
	band.bottom_radius = r * 1.06
	band.height = 0.08 if how == &"pressure" else 0.035
	band.radial_segments = 12
	band.rings = 1
	mi.mesh = band
	var m := StandardMaterial3D.new()
	m.albedo_texture = PixelArt.blood("bandage" if how == &"pressure" else "sling", 83, false, 32)
	m.roughness = 0.95
	mi.material_override = m
	mi.layers = Layers.VIS_BODY
	mi.basis = _along(b - a)
	mi.position = at
	vis.add_child(mi)
	_bands.append({"mi": mi, "segment": seg})
	var s := String(seg)
	var side := s.right(1)
	if (s.begins_with("forearm") or s.begins_with("upper_arm")) and (physiology.broken.has(StringName("humerus_" + side)) \
			or physiology.broken.has(StringName("radius_" + side)) or physiology.broken.has(StringName("ulna_" + side))):
		slung[side] = true
	if (s.begins_with("thigh") or s.begins_with("shin")) and (physiology.broken.has(StringName("femur_" + side)) \
			or physiology.broken.has(StringName("tibia_" + side))):
		for k in 2:
			var stick := MeshInstance3D.new()
			stick.name = "Splint"
			var box := BoxMesh.new()
			box.size = Vector3(0.025, (b - a).length() * 1.1, 0.012)
			stick.mesh = box
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.5, 0.38, 0.25)
			stick.material_override = wood
			stick.layers = Layers.VIS_BODY
			var basis := _along(b - a)
			stick.basis = basis
			stick.position = (a + b) * 0.5 + basis.x * (r * 1.2) * (1.0 if k == 0 else -1.0)
			vis.add_child(stick)


## How thick a limb is round its middle: his own clothed mesh's (a Studio man's thigh in his
## trousers is wider than the anatomy's), else the anatomy's capsule.
func _limb_radius(seg: StringName, axis: Vector3, fallback: float) -> float:
	var best := 0.0
	for mi: MeshInstance3D in segment_pieces.get(seg, []):
		var m: Mesh = _rigid_meshes.get(mi, null)
		if m == null:
			continue
		var box := m.get_aabb()
		var ax := axis.normalized()
		# Half its width across the limb (the box's extent off the axis, averaged).
		var w := 0.0
		var n := 0
		for k in 3:
			var e := Vector3.ZERO
			e[k] = 1.0
			if absf(e.dot(ax)) < 0.7:
				w += box.size[k] * 0.5
				n += 1
		if n > 0:
			best = maxf(best, w / n)
	return best if best > fallback * 0.8 and best < fallback * 3.0 else fallback


## Which arms ("r"/"l") are in a sling: held across him, not hanging.
var slung := {}
## Where a slung hand rests: across the front of him, under the other breast (his own space).
const SLING_HAND := Vector3(0.07, 1.13, -0.2)


## Where his palm is as drawn: a Studio man's skinned hand (its skeleton's `hand_r`/`hand_l`
## bone, a few centimetres on toward the fingers) sits apart from the physics hand while he stands.
func drawn_hand(side: String) -> Vector3:
	if skeleton != null and is_instance_valid(skeleton):
		var i := skeleton.find_bone("hand_" + side)
		if i >= 0:
			var t := skeleton.global_transform * skeleton.get_bone_global_pose(i)
			return t.origin + t.basis.y.normalized() * 0.04
	return (parts[StringName("hand_" + side)] as Node3D).global_position


## Crawling, each hand goes down flat on the floor ahead of his shoulder and stays where it's put
## while he pulls himself up to it, then comes up and reaches on (half his stride down, half
## reaching, the hands in turn). Where it goes down is where its print is (WoundSigns).
const CRAWL_REACH := 0.32  ## m ahead of his shoulder a hand goes down
const CRAWL_WIDE := 0.06  ## m outside it
const CRAWL_LIFT := 0.06  ## m a reaching hand comes up off the floor
const CRAWL_EASE := 0.3  ## s for his arms to come to it, or off it when he stops
var _crawl_plant := {}  ## side -> where that hand went down last (world)
var _crawl_down := {}  ## side -> whether it's down now
var _crawl_w := 0.0


func _crawl_hands(delta: float) -> void:
	var crawling := gait == &"crawl" and prone and not limp and not rising and move_speed >= 0.05 and pose != &"prone_aim"
	_crawl_w = move_toward(_crawl_w, 1.0 if crawling else 0.0, delta / CRAWL_EASE)
	if _crawl_w <= 0.0:
		_crawl_plant.clear()
		_crawl_down.clear()
		return
	var fwd := -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 1e-4 else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP)
	var k := smoothstep(0.0, 1.0, _crawl_w)
	for side: String in ["r", "l"]:
		if not _hand_free(side) and not (side == "r" and held_gun != null):
			continue
		var up := pivots.get(StringName("upper_arm_" + side)) as Node3D
		if up == null:
			continue
		var sx := 1.0 if side == "r" else -1.0
		var u := fmod(_gait_phase / TAU + (0.0 if side == "r" else 0.5), 1.0)
		var ahead := up.global_position + fwd * CRAWL_REACH + right * sx * CRAWL_WIDE
		ahead.y = global_position.y
		var down := u < 0.5
		if down and not _crawl_down.get(side, false) or not _crawl_plant.has(side):
			_crawl_plant[side] = ahead  # it goes down
		_crawl_down[side] = down
		var at: Vector3 = _crawl_plant[side]
		if not down:
			var t := (u - 0.5) * 2.0
			at = at.lerp(ahead, smoothstep(0.0, 1.0, t)) + Vector3.UP * sin(t * PI) * CRAWL_LIFT
		# Elbows out and up, not down through the floor.
		var pole := right * sx * 0.7 + Vector3.UP * 0.5 - fwd * 0.3
		_arm_to(side, at, Vector3.UP, k, &"", pole)


func _sling_step(delta: float) -> void:
	for side: String in slung:
		_sling_cloth(side)
		if limp or (not _grab.is_empty() and _grab.side == side):
			continue
		var key := StringName("sling_" + side)
		var w: float = minf(float(_injury_w.get(key, 0.0)) + delta / INJURY_ONSET, 1.0)
		_injury_w[key] = w
		var sx := 1.0 if side == "r" else -1.0
		_arm_to(side, global_transform * Vector3(-sx * SLING_HAND.x, SLING_HAND.y, SLING_HAND.z), Vector3.UP, smoothstep(0.0, 1.0, w), _grab.get("seg", &""))


## The sling itself (a folded kerchief, the Medical and Surgical History's "triangular bandage"):
## a cradle round the forearm and a strap from it up over the other side of his neck, drawn where
## the arm is each tick.
var _sling_parts := {}  ## side -> {"cradle", "strap"}
const SLING_STRAP_W := 0.07


func _sling_cloth(side: String) -> void:
	var fa_sid := StringName("forearm_" + side)
	var fa_vis: Node3D = visuals.get(fa_sid)
	var chest_vis: Node3D = visuals.get(&"chest")
	var parts_now: Dictionary = _sling_parts.get(side, {})
	if fa_vis == null or chest_vis == null or physiology.severed_segments.has(fa_sid):
		var gone: Variant = parts_now.get("strap")
		if gone != null and is_instance_valid(gone):
			(gone as Node3D).visible = false
		return
	if parts_now.is_empty():
		var m := StandardMaterial3D.new()
		m.albedo_texture = PixelArt.blood("sling", 83, false, 32)
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var cap: Array = anatomy.segments[fa_sid].capsules[0] if not anatomy.segments[fa_sid].capsules.is_empty() else []
		var c := anatomy.segment_center(fa_sid)
		var a: Vector3 = (cap[0] as Vector3) - c if cap.size() > 0 else Vector3.ZERO
		var b: Vector3 = (cap[1] as Vector3) - c if cap.size() > 0 else Vector3.DOWN * 0.25
		var cradle := MeshInstance3D.new()
		cradle.name = "Sling"
		var cyl := CylinderMesh.new()
		var r := _limb_radius(fa_sid, b - a, float(cap[2]) if cap.size() > 2 else 0.04)
		cyl.top_radius = r * 1.15
		cyl.bottom_radius = r * 1.25
		cyl.height = (b - a).length() * 0.7
		cyl.radial_segments = 12
		cyl.rings = 1
		cradle.mesh = cyl
		cradle.material_override = m
		cradle.layers = Layers.VIS_BODY
		cradle.basis = _along(b - a)
		cradle.position = (a + b) * 0.5
		fa_vis.add_child(cradle)
		var strap := MeshInstance3D.new()
		strap.name = "SlingStrap"
		var box := BoxMesh.new()
		box.size = Vector3(SLING_STRAP_W, 1.0, 0.006)
		strap.mesh = box
		strap.material_override = m
		strap.layers = Layers.VIS_BODY
		chest_vis.add_child(strap)
		parts_now = {"cradle": cradle, "strap": strap}
		_sling_parts[side] = parts_now
	var cradle_mi := parts_now.cradle as MeshInstance3D
	var strap_mi := parts_now.strap as MeshInstance3D
	if not is_instance_valid(cradle_mi) or not is_instance_valid(strap_mi):
		return
	# From the cradle's top edge (his side of it, toward the elbow's far end) up to the other side
	# of his neck, at the root of it, where a sling's knot sits.
	var sx := 1.0 if side == "r" else -1.0
	# (On his front at the root of the neck: forward is -z in the anatomy's rest space.)
	var neck_rest := anatomy.segment_center(&"neck") + Vector3(-sx * 0.06, -0.05, -0.08)
	var top := chest_vis.global_transform * (neck_rest - anatomy.segment_center(&"chest"))
	var low := cradle_mi.global_position
	var span := top - low
	if span.length() < 0.05:
		return
	var y := span.normalized()
	# Flat against his front: the strap's face toward where he faces.
	var fwd := -chest_vis.global_basis.z
	var x := y.cross(fwd)
	if x.length() < 0.1:
		x = chest_vis.global_basis.x
	x = x.normalized()
	var z := x.cross(y).normalized()
	# (Out in front of his chest by the cloth's thickness, so it lies over his shirt.)
	strap_mi.global_transform = Transform3D(Basis(x, y * span.length(), z), (top + low) * 0.5 + z * 0.06)


## The doctor takes a limb off above where it's gone bad (or smashed): a flap closed over the
## bone with stitches (the Medical and Surgical History's flap operation), the vessels tied, the
## limb gone with what festered in it.
func amputate(segment: StringName) -> void:
	if physiology.severed_segments.has(segment):
		return
	var parent: StringName = anatomy.segments[segment].parent
	var joint := get_node_or_null(NodePath("Joint_%s" % segment)) as Node3D
	# (Standing, he has no joint bodies: the joint's rest place in his parent part.)
	var at: Vector3 = joint.global_position if joint else \
			(parts[parent] as Node3D).global_transform * (_pivot_rest(segment) - anatomy.segment_center(parent))
	var limb := parts[segment] as Node3D
	var down := limb.global_position - at
	var first := physiology.bleeds.size()
	physiology.sever(segment)
	# Tied off: the stump oozes, no more.
	for i in range(first, physiology.bleeds.size()):
		physiology.bleeds[i].rate = 0.05
		physiology.bleeds[i].kind = &"ooze"
	for sid in anatomy.segments_below(segment) + [segment]:
		physiology.infections.erase(sid)
	if physiology.fever() <= 0.0:
		physiology.gangrene_hours = 0.0
	_stop_skinning_across_joints(segment)
	if joint:
		joint.queue_free()
	for sid in anatomy.segments_below(segment):
		var rb := parts.get(sid) as Node3D
		if rb:
			rb.visible = false
			if rb is CollisionObject3D:
				(rb as CollisionObject3D).collision_layer = 0
				(rb as CollisionObject3D).collision_mask = 0
			for mi in segment_pieces.get(sid, []):
				(mi as MeshInstance3D).visible = false
	_stump_face(parent, at, down, float(anatomy.segments[segment].radius) * 1.2, &"stump_sewn")
	wounds.append({"segment": parent, "part": segment, "entry": parts[parent].global_transform.affine_inverse() * at,
			"exit": null, "lodged": false, "hits": [], "bleeds": range(first, physiology.bleeds.size()),
			"garments": [], "stain": null, "kind": &"amputated", "dir": down.normalized()})
	if segment.begins_with("hand") or segment.begins_with("forearm") or segment.begins_with("upper_arm"):
		if held_gun and String(segment).ends_with("_r"):
			drop_gun()


## A wound heals over days when it hasn't gone bad: it stops bleeding and closes to a scar, which
## he keeps (Wound.healed, in to_dict). What it did to him under the skin (a muscle torn, a bone
## that set crooked) stays: he favours an old leg wound for good.
const HEAL_GAME_DAYS := 12.0


func _heal(game_dt: float) -> void:
	var day := 24.0 * physiology.tuning.game_hour_seconds
	for w: Dictionary in wounds:
		if w.get("healed", false) or w.kind in [&"blast", &"severed", &"amputated"]:
			continue
		w.age = float(w.get("age", 0.0)) + game_dt
		if float(w.age) < HEAL_GAME_DAYS * day or physiology.infection(w.segment) > 0.0:
			continue
		w.healed = true
		for i: int in w.get("bleeds", []):
			if i < physiology.bleeds.size():
				physiology.bleeds[i].rate = 0.0
		for d: Variant in w.get("marks", []):
			if is_instance_valid(d):
				(d as Node).queue_free()
		w.marks = []
		w.stain = null
		var vis: Node3D = visuals.get(w.segment)
		if vis == null:
			continue
		for hole: Variant in [w.entry, w.exit]:
			if hole != null:
				var line: bool = w.kind == &"slash" or w.kind == &"cut" or w.kind == &"graze"
				var scar := _decal(vis, w.segment, hole, 0.035, PixelArt.blood("scar_line" if line else "scar", 87, false, 32))
				scar.name = "Scar"
				if line and w.get("stop") != null:
					var a: Vector3 = hole
					var b: Vector3 = w.stop
					var n := scar.basis.y
					var z := (b - a) - n * (b - a).dot(n)
					if z.length() > 0.005:
						z = z.normalized()
						scar.basis = Basis(n.cross(z), n, z)
						scar.position = (a + b) * 0.5
						scar.size = Vector3(0.02, 0.06, maxf(a.distance_to(b), 0.04) * 1.1)


func _after_step(real_dt: float, game_dt: float) -> void:
	if not physiology.alive and _face_mats.is_empty():
		return
	_heal(game_dt)
	_pallor_in -= real_dt
	if _pallor_in <= 0.0:
		_pallor_in = 0.5
		# Grey and waxy in shock, and the more so dead (ATLS: pale, cool, clammy skin).
		var p := physiology
		var pallor := clampf(p.shock() * 0.8 + (0.0 if p.alive else 0.5), 0.0, 1.0)
		for m in _face_mats:
			m.set_shader_parameter(&"pallor", pallor)
		# A bandage that's still bleeding through shows it.
		for band: Dictionary in _bands:
			var mi := band.mi as MeshInstance3D
			if not is_instance_valid(mi) or mi.name != "Bandage":
				continue
			var wet := false
			for b: Dictionary in p.bleeds:
				if b.segment == band.segment and p.bleed_rate(b) > 0.15:
					wet = true
			(mi.material_override as StandardMaterial3D).albedo_texture = PixelArt.blood("bandage_soaked" if wet else "bandage", 83, false, 32)


## Blood in the windpipe or a holed lung: he coughs it up, now and then.
func _cough(delta: float) -> void:
	var p := physiology
	if not p.alive or not (p.airway_blood or not p.lung_damage.is_empty()):
		return
	_cough_in -= delta
	if _cough_in > 0.0:
		return
	_cough_in = _rng.randf_range(2.5, 6.0) if p.airway_blood else _rng.randf_range(5.0, 11.0)
	var head: Node3D = parts[&"head"]
	var mouth := head.global_transform * (anatomy.rest_point(&"head", Vector3(0, 1.58, -0.1)) - anatomy.segment_center(&"head"))
	var fwd := -head.global_basis.z
	# From a holed lung it comes up frothy and bright, pink with air (ATLS).
	Blood.burst(get_parent(), mouth, fwd + Vector3.UP * 0.2, 10, 1.6, WoundSigns.FROTH if not p.lung_damage.is_empty() else Blood.ARTERIAL)
	Blood.throw(get_parent() as Node3D, mouth, fwd * 1.6, 3.0)
	_flinch_from(&"chest", mouth, -fwd, 0.02)


## Throw the hit segment and the ones above it back from the bullet.
## Hit and still on his feet: no flinch or wince (Sean, 2026-10-18), but you see what the wound does
## to him, coming on as a hurt would (Sean, 2026-10-21: "make it the wound's consequence, at a
## believable speed"; a reaction "tooooo fast" before). How much he favours each part of him: the
## muscle the ball tore there (at once) and that part's share of his pain (which arrives over
## seconds: Physiology.pain_onset). A leg: he takes his weight off it and walks short on it; an
## arm: his gun hand sags out of his aim, the other arm's held in; the body: he guards it, bent
## a little round it, and goes slower. Degrees at full (the poses' axes: + x is forward for a limb
## and back for the spine; + z moves a right limb out and bends the spine to his left).
const FAVOUR_LEG := {&"thigh": Vector3(12, 0, 0), &"shin": Vector3(-26, 0, 0), &"foot": Vector3(10, 0, 0)}
## ... and his trunk leans this far toward the good leg (z, sign by the side).
const FAVOUR_LEG_LEAN := {&"abdomen": 5.0, &"chest": 4.0}
const FAVOUR_GUN_ARM_SAG := Vector3(-20, 0, 0)  ## upper_arm_r when aiming
const FAVOUR_ARM_HELD := {&"upper_arm": Vector3(10, 0, -5), &"forearm": Vector3(40, 0, 0)}
const FAVOUR_BODY := {&"abdomen": Vector3(-7, 0, 4), &"chest": Vector3(-6, 0, 3), &"neck": Vector3(-3, 0, 0)}
## How it comes on: a critically damped spring this many radians a second (90% in ~1.2 s, a gentle
## start, no snap).
const FAVOUR_RATE := 3.2
## How much it slows him at full: a leg he favours, a body hit.
const FAVOUR_PACE_LEG := 0.35
const FAVOUR_PACE_BODY := 0.3
## Favouring a leg this much, he limps.
const FAVOUR_LIMP := 0.6
## Per unit of a muscle torn there (Physiology.muscle_damage; a ball through one tears ~0.5).
const FAVOUR_PER_TEAR := 1.4
## A part's share of his pain at which he favours it fully (pain in Physiology's units: a ball
## through a muscle is ~0.4, pain_disabling 0.9).
const FAVOUR_FULL_PAIN := 0.6


func favouring(region: StringName) -> float:
	return float((_favour.get(region, [0.0, 0.0]) as Array)[0])


## How fast he can go for what he's favouring (1 = as he was).
func favour_pace() -> float:
	return (1.0 - FAVOUR_PACE_LEG * maxf(favouring(&"leg_r"), favouring(&"leg_l"))) \
			* (1.0 - FAVOUR_PACE_BODY * favouring(&"body")) * burden.pace()


func _favour_region(seg: StringName) -> StringName:
	var s := String(seg)
	for limb in ["thigh", "shin", "foot"]:
		if s.begins_with(limb):
			return StringName("leg" + s.right(2))
	for limb in ["upper_arm", "forearm", "hand"]:
		if s.begins_with(limb):
			return StringName("arm" + s.right(2))
	if seg in [&"chest", &"abdomen", &"pelvis"]:
		return &"body"
	return &""


func _favour_step(delta: float) -> void:
	if wounds.is_empty() and _favour.is_empty() and burden.idle():
		return
	# Each region's share of his wounds (a graze or a pellet counts for less).
	var share := {}
	var total := 0.0
	for w: Dictionary in wounds:
		var r := _favour_region(w.get("segment", &""))
		if r == &"":
			continue
		var k := 0.35 if w.get("kind", &"") in [&"graze", &"pellet"] else 1.0
		share[r] = float(share.get(r, 0.0)) + k
		total += k
	var felt := physiology.felt_pain()
	for r: StringName in [&"leg_r", &"leg_l", &"arm_r", &"arm_l", &"body"]:
		var target := 0.0
		var hurts := 0.0
		if total > 0.0 and share.has(r):
			hurts = felt * float(share[r]) / total / FAVOUR_FULL_PAIN
		# The worst torn muscle there: a torn thigh won't take his weight from the first step.
		var side := String(r).right(1)
		var groups: Array = ["leg"] if String(r).begins_with("leg") else (["arm", "grip"] if String(r).begins_with("arm") else [])
		for g: String in groups:
			for id: StringName in physiology._muscles(g, side):
				target = maxf(target, float(physiology.muscle_damage.get(id, 0.0)) * FAVOUR_PER_TEAR)
		target = clampf(target + hurts, 0.0, 1.0)
		var f: Array = _favour.get(r, [0.0, 0.0])
		if target <= 0.0 and f[0] <= 0.001 and absf(f[1]) < 0.001:
			_favour.erase(r)
			continue
		f[1] += (FAVOUR_RATE * FAVOUR_RATE * (target - f[0]) - 2.0 * FAVOUR_RATE * f[1]) * delta
		f[0] = clampf(f[0] + f[1] * delta, 0.0, 1.0)
		_favour[r] = f
	_favour_lean.clear()
	var aiming := pose == &"aim" or pose == &"crouch_aim"
	var standing := gait == &"" or move_speed < 0.3
	for side in ["r", "l"]:
		var sign_z := 1.0 if side == "r" else -1.0
		var leg := favouring(StringName("leg_" + side))
		if leg > 0.0 and standing and not pose in [&"crouch", &"crouch_aim", &"sit", &"sit_back", &"sit_lean", &"duck", &"tend", &"cower"]:
			# Standing: the knee eases off and the weight goes on the other leg.
			for key: StringName in FAVOUR_LEG:
				_add_favour(StringName(String(key) + "_" + side), FAVOUR_LEG[key] * leg)
			for key: StringName in FAVOUR_LEG_LEAN:
				# + z bends him to his left: off a right leg is toward his left.
				_add_favour(key, Vector3(0, 0, FAVOUR_LEG_LEAN[key] * sign_z * leg))
		var arm := favouring(StringName("arm_" + side))
		if arm > 0.0:
			if side == "r" and aiming:
				_add_favour(&"upper_arm_r", FAVOUR_GUN_ARM_SAG * arm)
			elif pose in [&"stand", &"wary", &"aim", &"crouch", &"crouch_aim"]:
				for key: StringName in FAVOUR_ARM_HELD:
					var d: Vector3 = FAVOUR_ARM_HELD[key]
					_add_favour(StringName(String(key) + "_" + side), Vector3(d.x, d.y, d.z * sign_z) * arm)
	var body := favouring(&"body")
	if body > 0.0:
		# Bent toward the side the wounds are on (the poses' + z is his left).
		var lean := 0.0
		for w: Dictionary in wounds:
			if _favour_region(w.get("segment", &"")) == &"body" and w.get("entry") is Vector3:
				lean -= signf((w.entry as Vector3).x)
		lean = clampf(lean, -1.0, 1.0)
		for key: StringName in FAVOUR_BODY:
			var d: Vector3 = FAVOUR_BODY[key]
			_add_favour(key, Vector3(d.x, d.y, d.z * lean) * body)
	if not burden.idle():
		# What he carries (#1697): hurt feels it heavier; a played clip has his legs (and its own load).
		var hurt := clampf(physiology.felt_pain() / FAVOUR_FULL_PAIN, 0.0, 1.0) * 0.5 + physiology.shock()
		burden.step(delta, BodyBuilds.mass(BodyBuilds.of(person_id), total_mass), hurt,
				_clip.load_kg if _clip != null else 0.0, _clip == null and _clip_w <= 0.0)
		for key: StringName in burden.leans:
			_add_favour(key, burden.leans[key])


func _add_favour(sid: StringName, d: Vector3) -> void:
	_favour_lean[sid] = (_favour_lean.get(sid, Vector3.ZERO) as Vector3) + d


func _flinch_from(segment: StringName, at: Vector3, dir: Vector3, momentum: float) -> void:
	_pose_unlive()
	var sid := segment
	var k := 900.0 * momentum
	while sid != &"" and pivots.has(sid):
		var pivot: Node3D = pivots[sid]
		var axis_world := (at - pivot.global_position).cross(dir)
		var axis := pivot.global_basis.inverse() * axis_world
		var f: Array = _flinch.get(sid, [Vector3.ZERO, Vector3.ZERO])
		f[1] += Vector3(axis.x, axis.y, axis.z) * k
		_flinch[sid] = f
		k *= 0.6
		sid = anatomy.segments[sid].parent


# --- A hand to the wound -----------------------------------------------------------------------

## Hit and still on his feet, he puts a free hand over the hole: the throat, a side, his belly, a
## thigh, the other arm. Not a flinch (Sean, 2026-10-18: no flinch or wince for a ball that doesn't
## drop him) but after a beat, as a man does who has just found he's hit, and held while it bleeds or
## hurts. Procedural, by two-bone IK on the arm after the pose: the hole is wherever the ball went,
## which no clip can know (Sean, 2026-10-21). Measured in experiments/body_lab (`grab`).
const GRAB_DELAY := 0.3  ## s before he reaches: he's only just found it
const GRAB_REACH := 0.55  ## s to get his hand there
const GRAB_LET_GO := 1.2  ## s to let it fall away
const GRAB_HOLD_BLEED := 0.15  ## ml/s still coming from it: he holds on
const GRAB_HOLD_PAIN := 0.3  ## felt pain: he holds on
const GRAB_PALM := 0.075  ## m from the wrist to the middle of the palm, laid over the hole
const GRAB_OFF_SKIN := 0.03  ## m the palm's middle stands off the skin (the hand's own thickness)
## Poses in which a hand can go to a wound (not his hands up or bound, not lying, not dragging).
const GRAB_POSES := [&"stand", &"aim", &"wary", &"crouch", &"crouch_aim", &"duck", &"clutch", &"tend", &"shove", &"wince"]
var _grab := {}  ## {wound, seg, at (part-local), side, t, w}
## Off: no hand goes to a wound (the body lab's A/B, `--no-grab`).
static var hand_to_wound := true


## A new wound: if it's bleeding worse than the one he's holding (or he holds none), it's the one
## his hand goes to, by the side it's on, or the hand that's free.
func _reach_for(w: Dictionary) -> void:
	# Not for a graze: it stings, he doesn't hold it (Sean, 2026-10-21: "no grab on a graze").
	if not hand_to_wound or limp or prone or w.kind in [&"blast", &"severed", &"graze"]:
		return
	if not _grab.is_empty() and _wound_bleed(_grab.wound) >= _wound_bleed(w):
		return
	var seg: StringName = w.segment
	var at: Vector3 = w.entry
	# The way out, if that's the hole on his front (a ball from behind).
	if w.exit != null and _skin_normal(seg, w.exit).z < _skin_normal(seg, at).z:
		at = w.exit
	var side := _grab_hand(seg, at)
	if side == "":
		return
	var keep: float = _grab.get("w", 0.0) if _grab.get("side", "") == side else 0.0
	if not _grab.is_empty():
		_hand_press(_grab.wound, false)
	_grab = {"wound": w, "seg": seg, "at": at, "side": side, "t": 0.0, "w": keep}


## Which hand ("r"/"l", or "" if neither): not the arm that's hit, not the gun hand, not a broken
## or lost one; the one on the wound's side first.
func _grab_hand(seg: StringName, at: Vector3) -> String:
	var s := String(seg)
	var on_arm := s.begins_with("upper_arm") or s.begins_with("forearm") or s.begins_with("hand")
	var first := "r" if (anatomy.segment_center(seg) + at).x > 0.0 else "l"
	if on_arm:
		first = "l" if s.ends_with("_r") else "r"
	for side in [first, "l" if first == "r" else "r"]:
		if on_arm and s.ends_with("_" + side):
			continue
		if _hand_free(side):
			return side
	return ""


func _hand_free(side: String) -> bool:
	var p := physiology
	if p.arms_paralysed():
		return false
	if side == "r" and held_gun != null and not gun_holstered:
		return false
	if p.severed_segments.is_empty() and p.broken.is_empty():
		return true  # (nothing gone or broken: no names to look up)
	for part in [&"upper_arm_", &"forearm_", &"hand_"]:
		if p.severed_segments.has(StringName(part + side)):
			return false
	for bone in [&"humerus_", &"radius_", &"ulna_", &"clavicle_"]:
		if p.broken.has(StringName(bone + side)):
			return false
	return true


## How much a hand is pressed over this point (world): 0 none, 1 his palm right on it (the
## blood wells out between his fingers rather than spurting: BloodJet).
func hand_over(point: Vector3) -> float:
	if _grab.is_empty() or limp:
		return 0.0
	var palm := (parts[StringName("hand_" + _grab.side)] as Node3D).global_position
	return float(_grab.w) * clampf(1.0 - (palm.distance_to(point) - 0.05) / 0.05, 0.0, 1.0)


## What a wound bleeds now, as if no hand were on it (so holding it doesn't make him let go).
func _wound_bleed(w: Dictionary) -> float:
	var r := 0.0
	for i: int in w.get("bleeds", []):
		if i < physiology.bleeds.size():
			var b: Dictionary = physiology.bleeds[i]
			var rate := physiology.bleed_rate(b)
			if b.get("hand", false) and not b.pressure and not b.tourniquet:
				rate /= physiology.tuning.pressure_factor
			r += rate
	return r


## His palm clamped over a wound holds its bleeding back (the outside ones: not what bleeds inside
## him) while it's there; lifted, it spurts again.
const GRAB_PRESSES := 0.9  ## the hand's this far there (its weight) before it presses


func _hand_press(w: Dictionary, on: bool) -> void:
	for i: int in w.get("bleeds", []):
		if i < physiology.bleeds.size() and physiology.bleeds[i].kind != &"internal":
			physiology.bleeds[i].hand = on


func _grab_step(delta: float) -> void:
	if _grab.is_empty():
		return
	var g := _grab
	g.t += delta
	var side: String = g.side
	var holding: bool = physiology.is_conscious() and pose in GRAB_POSES and stumbling <= 0.0 and _hand_free(side) \
			and parts.has(g.seg) and (_wound_bleed(g.wound) > GRAB_HOLD_BLEED or physiology.felt_pain() > GRAB_HOLD_PAIN)
	var goal := 1.0 if holding and g.t >= GRAB_DELAY else 0.0
	g.w = move_toward(g.w, goal, delta / (GRAB_REACH if goal > g.w else GRAB_LET_GO))
	_hand_press(g.wound, g.w >= GRAB_PRESSES)
	if g.w <= 0.0 and goal == 0.0 and g.t >= GRAB_DELAY:
		_grab.clear()
		return
	var k := smoothstep(0.0, 1.0, g.w)
	# A shot hand or forearm: he brings it in to the front of his belly and holds it with the other.
	var hurt := ""
	if String(g.seg).begins_with("hand") or String(g.seg).begins_with("forearm"):
		hurt = String(g.seg).right(1)
		var hx := 1.0 if hurt == "r" else -1.0
		_arm_to(hurt, global_transform * Vector3(hx * 0.05, 1.02, -0.24), Vector3.UP, k, g.seg)
	var part := parts[g.seg] as Node3D
	var at: Vector3 = part.global_transform * (g.at as Vector3)
	if not g.has("n"):
		g.n = _skin_normal(g.seg, g.at)  # (the same each tick: worked out once)
	var n := (part.global_basis * (g.n as Vector3)).normalized()
	if not _arm_to(side, at, n, k, g.seg) and hurt == "":
		_hand_press(g.wound, false)
		_grab.clear()  # out of his reach (a shin, standing): he leaves it
		return
	if side == "r" and held_gun != null and not gun_holstered:
		return
	var curl := lerpf(0.15, 0.4, k)
	if absf(curl - float(g.get("curl", -1.0))) > 0.02:
		g.curl = curl
		curl_hand(side, curl)


## Where a deed has put his hands this tick (WipeBar: on the bar top, at his shoulder, round a
## glass): side -> {at, n, k, frame}. Laid by the same IK as a hand to a wound (`_arm_to`), after
## the pose and before the wound's (a hand going to a wound wins, from wherever this put it); a
## reach nobody renewed since the last tick lets the arm go back to the pose. `frame` is his own
## tick (`own_ticks`), not the engine's: ticking every 4th (a band), a chore renewing it each of his
## ticks keeps his hand there (#1486).
var _reach := {}
## His ticks so far (his body's: one each `_tick`, whatever his band).
var own_ticks := 0


## Put his hand on `side` at `at` (world: the middle of the palm), palm toward `-n` (a bar top's
## normal: palm down on it), `k` of the way from the pose (0..1; ease it). Call it every tick he's
## to keep it there. False if it's out of his reach (the arm goes as far as it can).
func reach_to(side: String, at: Vector3, n := Vector3.UP, k := 1.0) -> bool:
	_reach[side] = {"at": at, "n": n.normalized(), "k": clampf(k, 0.0, 1.0), "frame": own_ticks}
	return can_reach(side, at)


## Whether the middle of his palm on `side` could be put at `at` from where he stands.
func can_reach(side: String, at: Vector3) -> bool:
	var up := pivots.get(StringName("upper_arm_" + side)) as Node3D
	if up == null or limp:
		return false
	return up.global_position.distance_to(at) <= _arm_length(side) + GRAB_PALM


## Shoulder to wrist (m).
func _arm_length(side: String) -> float:
	var m := _arm_m(side)
	return float(m[0]) + float(m[1])


## The middle of his palm on `side` (world), where he holds things.
func palm(side: String) -> Vector3:
	var hand := parts.get(StringName("hand_" + side)) as Node3D
	return hand.global_position if hand else global_position


## The hand on `side` is pressed on a wound (his own): the blood coming out under it now (ml/s,
## held back as it is by the press), by how far the hand is there. 0 if it's on none.
func wound_under_hand(side: String) -> float:
	if _grab.is_empty() or _grab.side != side or limp:
		return 0.0
	var r := 0.0
	for i: int in _grab.wound.get("bleeds", []):
		if i < physiology.bleeds.size() and physiology.bleeds[i].kind != &"internal":
			r += physiology.bleed_rate(physiology.bleeds[i])
	return r * float(_grab.w)


## The hand going to (or holding) a wound, "r"/"l", or "" if neither.
func grab_side() -> String:
	return "" if _grab.is_empty() else String(_grab.side)


## The poses whose arms are the pose's business (a gun up, hands up or bound, clutching himself).
const HANDS_POSES := [&"aim", &"crouch_aim", &"prone_aim", &"hands_up", &"hands_bound", &"clutch", &"wince", &"duck"]


## Is the hand on `side` ("r"/"l") about something (#1316: a line's gesture leaves it be)? A chore's
## reach renewed this tick or last (a glass, the cloth, his cards, the fiddle), a hand to a wound, the
## gun out in his right, a clip or the mocap leading his arms, carried or limp, or a pose that has them.
func hand_busy(side: String) -> bool:
	if limp or carried or _clip != null or pose in HANDS_POSES:
		return true
	var r: Variant = _reach.get(side)
	if r != null and own_ticks - int((r as Dictionary).frame) <= 2 and float((r as Dictionary).k) > 0.05:
		return true
	if grab_side() == side or _dying.has(side):
		return true
	return side == "r" and held_gun != null and not gun_holstered


func _reach_step() -> void:
	if _reach.is_empty():
		return
	var now := own_ticks
	for side: String in _reach.keys():
		var r: Dictionary = _reach[side]
		if now - int(r.frame) > 1 or prone or not _hand_free(side):
			_reach.erase(side)
			continue
		# (A hand going to a wound of his takes it on from here: _grab_step blends from where this
		# leaves the arm, so it doesn't drop to the pose first.)
		var at: Vector3 = r.at
		# Out of reach, as far toward it as the arm goes (not the pose for a tick, then back).
		var sh := (pivots[StringName("upper_arm_" + side)] as Node3D).global_position
		var most := _arm_length(side) + GRAB_PALM - 0.02
		if sh.distance_to(at) > most:
			at = sh + (at - sh).normalized() * most
		# `at` is the palm's middle; _arm_to lays the palm's middle GRAB_OFF_SKIN off the point.
		_arm_to(side, at - (r.n as Vector3) * GRAB_OFF_SKIN, r.n, r.k)


## Lay the hand on `side` over the point `at` (world, skin normal `n`), by `k` of the way from the
## pose: two-bone IK on the shoulder and elbow, the elbow out and down, then the hand turned to lie
## across the hole palm in. False if it's out of his reach. `on_seg`: the part of him it's on, if any
## (his neck and trunk take the hand more level).
func _arm_to(side: String, at: Vector3, n: Vector3, k: float, on_seg := &"", pole_hint := Vector3.ZERO) -> bool:
	var up := pivots.get(StringName("upper_arm_" + side)) as Node3D
	var fa := pivots.get(StringName("forearm_" + side)) as Node3D
	var hd := pivots.get(StringName("hand_" + side)) as Node3D
	if up == null or fa == null or hd == null:
		return false
	var hand_sid := StringName("hand_" + side)
	var arm_m := _arm_m(side)
	var l1: float = arm_m[0]
	var l2: float = arm_m[1]
	var sh := up.global_position
	# The hand lies across the hole the way the arm comes to it, along the skin; on his neck and
	# trunk more level than that (fingers round the side of the neck, not up over his chin).
	var along := at - sh
	var high: bool = on_seg in [&"neck", &"head"]
	if high:
		# Up from in front, his fingers round the side of his neck toward the back, elbow down.
		along = global_basis * Vector3(0, 0.3, 1)
	elif on_seg in [&"chest", &"abdomen", &"pelvis"]:
		along = global_basis.inverse() * along
		along.y *= 0.25
		along = global_basis * along
	along = (along - n * along.dot(n))
	along = along.normalized() if along.length() > 1e-4 else Vector3.DOWN
	var wrist := at + n * GRAB_OFF_SKIN - along * GRAB_PALM
	var to := wrist - sh
	if to.length() > l1 + l2 + 0.1:
		return false
	var d := clampf(to.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.005)
	var dir := to.normalized()
	var sx := 1.0 if side == "r" else -1.0
	var pole := global_basis.x * sx * 0.6 + Vector3.DOWN * 0.4 + global_basis.z * 0.3
	if high:
		pole = -global_basis.z * 0.5 + Vector3.DOWN * 0.6 + global_basis.x * sx * 0.2
	if pole_hint != Vector3.ZERO:
		pole = pole_hint
	pole = (pole - dir * pole.dot(dir)).normalized()
	var a := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var elbow := sh + dir * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var wrist_at := sh + dir * d
	# Worked out on the joints' world frames, then each set once (setting them as it goes made the
	# engine work out every part under them each time).
	var b_up := up.global_basis
	var b_fa := fa.global_basis
	var b_hd := hd.global_basis
	var e0 := fa.global_position
	var w0 := hd.global_position
	var q1 := Quaternion((e0 - sh).normalized(), (elbow - sh).normalized())
	var e1 := sh + q1 * (e0 - sh)
	var w1 := e1 + q1 * (w0 - e0)
	var q2 := Quaternion((w1 - e1).normalized(), (wrist_at - e1).normalized())
	var up_ik := Basis(q1) * b_up
	var fa_ik := Basis(q2 * q1) * b_fa
	var hd_ik := Basis(q2 * q1) * b_hd
	var seg: Dictionary = anatomy.segments[hand_sid]
	var axis := ((seg.b as Vector3) - (seg.a as Vector3)).normalized()
	hd_ik = Basis(Quaternion((hd_ik * axis).normalized(), along)) * hd_ik
	# Palm in, onto him (at rest the palms face in: -x on the right hand, +x on the left).
	var palm := hd_ik * Vector3(-sx, 0, 0)
	var want := -n - along * (-n).dot(along)
	var have := palm - along * palm.dot(along)
	if want.length() > 1e-4 and have.length() > 1e-4:
		hd_ik = Basis(along, have.normalized().signed_angle_to(want.normalized(), along)) * hd_ik
	up.global_basis = Basis(b_up.get_rotation_quaternion().slerp(up_ik.get_rotation_quaternion(), k))
	fa.global_basis = Basis(b_fa.get_rotation_quaternion().slerp(fa_ik.get_rotation_quaternion(), k))
	hd.global_basis = Basis(b_hd.get_rotation_quaternion().slerp(hd_ik.get_rotation_quaternion(), k))
	return true


# --- Being shot --------------------------------------------------------------------------------

## A bullet reached a body part's hitbox. Traces it through the anatomy under the clothes; returns
## {segment, exit (world Vector3 or null), energy_out, hits, wound}. `blast` is the muzzle blast it
## brings (joules; Ballistics works it out from the range, or it's a revolver's from `travelled`).
## Anything lighter than 6 g is a buckshot pellet.
func take_bullet(collider: Node3D, pos: Vector3, dir: Vector3, energy: float, bullet_radius: float, mass := 0.0165, travelled := 99.0, blast := -1.0, projectile := &"") -> Dictionary:
	wake()  # touched: ticks next tick, at rest or far off (#1486)
	var seg: StringName = collider.get_meta(&"segment")
	var xf := collider.global_transform
	var center := anatomy.segment_center(seg)
	var inv := xf.affine_inverse()
	var d := (inv.basis * dir).normalized()
	var o := inv * pos + center - d * 0.01
	var holed: Array[StringName] = []
	for g in garments:
		if g.covers.has(seg):
			energy -= g.resistance
			g.holes.append({"segment": seg, "at": o - center})
			holed.append(g.id)
	energy = maxf(energy, 0.0)
	# His skin where the line goes in and comes out, unless that's inside another of his parts (his
	# segments overlap at the joints: a ball from his belly into his chest crosses no skin). #1459.
	var skin_in := 0.0
	var skin_out := 0.0
	var span := anatomy.skin_span(seg, o, d)
	if span.x < INF and projectile == &"":  # (a ball: a blast's splinter or gravel keeps its own tuning)
		var toll := Anatomy.skin_joules(bullet_radius)
		skin_in = 0.0 if _in_other_part(seg, xf * (o + d * maxf(span.x, 0.0) - center)) else toll
		skin_out = 0.0 if _in_other_part(seg, xf * (o + d * span.y - center)) else toll
	var tr := anatomy.trace(seg, o, d, energy, bullet_radius, _rng, 0, [], skin_in, skin_out)
	if tr.get("spent", false):
		# Too slow to break his skin: it bruises him and drops (a ball spent in the man before him).
		return {"segment": &"", "exit": null, "energy_out": 0.0, "spent": true}
	var bleeds := physiology.apply_trace(tr)
	var wound := {"segment": seg, "entry": tr.entry - center,
			"exit": (tr.exit - center) if tr.exit != null else null, "lodged": tr.exit == null,
			"hits": tr.hits.map(func(h: Dictionary) -> Dictionary: return {"id": h.id, "effect": h.effect}),
			"stop": (tr.stop - center) if tr.stop != null else null,
			"bleeds": bleeds, "garments": holed, "stain": null,
			"kind": &"graze" if tr.graze else (projectile if projectile != &"" else (&"pellet" if mass < PELLET_MASS else &"bullet")), "dir": d,
			"exits": (tr.exits as Array).map(func(e: Vector3) -> Vector3: return e - center),
			"flattened": tr.flattened, "split": tr.split, "skipped": tr.skipped,
			"radius": bullet_radius, "contact": travelled < CONTACT_RANGE}
	# A ball through his clothes carries a plug of them in with it (the Medical and Surgical History:
	# cloth was the commonest thing taken out of a wound); one that stays in him keeps it.
	if not holed.is_empty() and not tr.graze and _chance(tr.entry, 7) < (CLOTH_IN_LODGED if wound.lodged else CLOTH_IN_THROUGH):
		wound.cloth = holed[0]
	# A wound with cloth in it festers; a clean one sometimes does (Physiology.contaminate).
	if not tr.graze and (wound.has("cloth") or _chance(tr.entry, 17) < FESTER_CLEAN_CHANCE):
		physiology.contaminate(seg, wound.has("cloth"))
	# Fired within about a metre: burnt powder and soot round the hole (`powder`, how far off).
	if travelled < POWDER_RANGE and mass >= PELLET_MASS and not tr.graze:
		wound.powder = maxf(travelled, 0.001)
	wounds.append(wound)
	_paint_wound(wound)
	# A scalp wound above the eyes bleeds freely and runs into the eye on that side.
	if seg == &"head" and tr.graze and (tr.entry as Vector3).y > 1.65:
		physiology.blood_in_eye[&"r" if (tr.entry as Vector3).x > 0.0 else &"l"] = Physiology.SCALP_BLIND_SECONDS
	for h: Dictionary in tr.hits:
		if h.effect == &"severed":
			if h.kind == &"appendage":
				shoot_off(h.id, dir)
			else:
				sever_finger(h.id, dir)
	var deposited := maxf(energy - tr.energy_out, 0.0)
	# A heavy ball or close buckshot that breaks the lower jaw can carry it away.
	if seg == &"head" and not physiology.jaw_gone and tr.hits.any(func(h: Dictionary) -> bool: return h.id == &"jaw" and h.effect == &"broken") \
			and (deposited + maxf(blast, 0.0)) >= JAW_AWAY_J:
		jaw_away(dir)
	# Where it tore the skin open. A single ball doesn't: its way in is a neat hole its own width,
	# its way out a slit or star little bigger (DiMaio, Gunshot Wounds; the marks show them, sized by
	# the ball in _paint_wound_marks). Buckshot does, its pellets' holes running into one ragged
	# hole within a metre or two, and so does a blast (Blast's own openings).
	var pellet := mass < PELLET_MASS
	var at_entry := deposited * (0.25 if tr.exit != null else 0.6) if pellet else 0.0
	if blast < 0.0:
		blast = 300.0 if travelled < 0.3 else 120.0 * maxf(1.5 - travelled, 0.0)
	# (A pistol's gas on him shows as the contact wound's star and soot, not a torn crater.)
	at_entry += blast if pellet else 0.0
	if not tr.graze and at_entry > 0.0:
		open_wound(seg, tr.entry - center, at_entry, dir, &"gore_exit" if travelled < CONTACT_RANGE else &"gore_crater")
	if not tr.graze:
		if tr.exit != null and pellet:
			open_wound(seg, tr.exit - center, deposited * 0.75 * (1.6 if tr.flattened else 1.0), dir, &"gore_exit")
	var severe := false
	for h: Dictionary in tr.hits:
		if h.effect == &"broken" or (h.kind == &"organ") or (h.kind == &"artery"):
			severe = true
	# The momentum the ball leaves in him: what it came in with less what it went on with
	# (a .45 ball stopped in him is 4.5 N*s: a man's speed changes by 6 cm/s, it doesn't throw him).
	var given := maxf(mass, 0.001) * (sqrt(2.0 * energy / maxf(mass, 0.001)) - sqrt(2.0 * tr.energy_out / maxf(mass, 0.001)))
	var knocked := not limp and _knocked_down(seg, deposited, severe, _small_wound(wound.kind))
	if not knocked:
		_reach_for(wound)
	if knocked:
		_knocked(seg, pos, dir, given)
	elif limp and parts.get(seg) is RigidBody3D:
		# (The part hit may be the standing one he left this tick: the push goes to his body.)
		var rb := parts[seg] as RigidBody3D
		rb.apply_impulse(dir * given, pos - rb.global_position)
	elif stumbling > 0.0:
		# Hit again as he stumbles: that's him down now.
		_fall_now()
	# Hit and still on his feet: nothing from the ball itself (its push moves a man a few
	# centimetres). The flinch kicked him 50 degrees back in a twentieth of a second, and a wince
	# in its place still read as a twitch (Sean: "just get rid of these winces"); what the wound
	# does to him is his pain, his blood and his brain's.
	var exit_world: Variant = xf * (tr.exit - center) if tr.exit != null else null
	if exit_world != null and get_parent() is Node3D:
		# The spray out of the exit wound spatters whatever's behind him.
		var big := seg == &"head"
		Blood.spray(get_parent() as Node3D, exit_world, dir, 40.0 if big else 12.0, 9 if big else 4, _rng)
	var info := {"person": self, "person_id": person_id, "segment": seg, "hits": wound.hits,
			"position": pos, "direction": dir, "exit": exit_world, "lodged": wound.lodged,
			"deposited": deposited, "severe": severe, "knocked_down": knocked, "kind": wound.kind}
	hit.emit(info)
	Events.body_hit.emit(info)
	if xray:
		set_xray(true)
	# A ball that skipped off a bone or split leaves on its own line.
	var dir_out: Variant = (xf.basis * (tr.out_dir as Vector3)).normalized() if tr.has("out_dir") else null
	return {"segment": seg, "exit": exit_world, "energy_out": tr.energy_out, "hits": tr.hits, "wound": wound, "dir_out": dir_out}


## Is a world point inside one of his parts other than `seg` (as he's posed now)?
func _in_other_part(seg: StringName, p: Vector3) -> bool:
	for sid: StringName in parts:
		if sid == seg or not is_instance_valid(parts[sid]):
			continue
		var local := (parts[sid] as Node3D).global_transform.affine_inverse() * p + anatomy.segment_center(sid)
		for c: Array in anatomy.segments[sid].capsules:
			var a: Vector3 = c[0]
			var ab: Vector3 = (c[1] as Vector3) - a
			var t := clampf((local - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
			if local.distance_to(a + ab * t) < float(c[2]) - 0.002:
				return true
	return false


## Does the hit itself put him down? A heavy ball dumping its energy in the trunk often does.
## A ball that drops him. Standing, he goes down where he is, curling round it (_hunch). On the
## move and still with it, he doesn't drop dead in his tracks: his stride carries him on a step or
## so, slowing, as he flinches and folds round it, and then his legs go (Sean, 2026-10-16: the
## walking stumble). A leg wound gives under him sooner; the head or neck, no stumble. `given` is
## the ball's momentum (N*s) on the part it hit.
const STUMBLE_FROM := 0.8  ## m/s: slower than this he drops where he is
## How he folds round a ball in his front as he stumbles, reached in STUMBLE_FOLD_IN (degrees, the
## poses' axes; z toward the wound's side).
const STUMBLE_FOLD := {&"abdomen": Vector3(-20, 0, 8), &"chest": Vector3(-16, 0, 6), &"neck": Vector3(-6, 0, 0),
		&"head": Vector3(-10, 0, 0)}
const STUMBLE_FOLD_IN := 0.2
## Issue #446 (Sean, 2026-10-28: "if a guy is running and gets killed his body keeps moving"),
## on in the game since #471 (Sean on the films, #468: "Love em"): the stumble keeps his speed (it
## braked him to 0.6), and when something solid stands in his way within a step (a chair, a table,
## a rail, a banister, a wall) his legs go there and then, so he goes into it with all he had rather
## than being steered along it by `_slide` and dropping beside it. Nothing's added to him: the
## ragdoll keeps what he carried.
const KEEP_STRIDE_GAME := true
static var keep_stride := KEEP_STRIDE_GAME
## What's "in his way" (`_way_blocked`): a sphere this big at these heights over his feet (the
## seat of a chair or a table's top; a rail, a banister or a chair's back; low steps and the floor
## under neither), cast along his heading this far past his walking sphere: half a step at his
## speed, within these bounds (m). A whole step out (0.9 m at a run) his legs went under him short of
## a card table and he knelt into its foot with nothing left (Sean, 2026-10-28: "that table doesn't
## move or flip"); half a step, his trunk is still going when it meets it and the table goes over.
const STRIDE_PROBE_R := 0.2
const STRIDE_PROBE_UP := [0.6, 1.0]
const STRIDE_STEP_S := 0.12
const STRIDE_STEP_MIN := 0.2
const STRIDE_STEP_MAX := 0.45


func _knocked(seg: StringName, pos: Vector3, dir: Vector3, given: float) -> void:
	var s := String(seg)
	var leg := s.begins_with("thigh") or s.begins_with("shin")
	if move_speed > STUMBLE_FROM and gait in [&"walk", &"run"] and physiology.is_conscious() \
			and not seg in [&"head", &"neck"] and parts.has(seg):
		# About a step: a walk's ~0.6 s, a run's ~0.35 (cadence rises with speed); a shot leg
		# takes no more weight than it must.
		var t := (0.25 if leg else 0.7 / sqrt(move_speed)) * _rng.randf_range(0.8, 1.2)
		stumbling = t
		var chest := parts[&"chest"] as Node3D
		_stumble = {"seg": seg, "at": (parts[seg] as Node3D).global_transform.affine_inverse() * pos,
				"dir": dir, "given": given, "speed": move_speed, "time": t, "heading": -global_basis.z,
				"front": dir.dot(-global_basis.z) < 0.3 and not leg,
				"left": -signf((pos - chest.global_position).dot(chest.global_basis.x))}
		# No flinch back from the ball: his reaction is folding round it (STUMBLE_FOLD). The
		# standing man's flinch threw his chest back 45 degrees in a twentieth of a second (Sean:
		# "too quickly pushed back before falling"); even an eighth of it, 4 degrees, jumped his
		# head back in a single tick ("still too much of a super fast backwards jerk").
		return
	go_limp()
	var rb := parts.get(seg) as RigidBody3D
	if rb:
		rb.apply_impulse(dir * given, pos - rb.global_position)
	_hunch(seg, pos, dir)


func _stumble_on(delta: float) -> void:
	if _stumble.get("stagger", false):
		_stagger_on(delta)
		return
	stumbling -= delta
	var k := clampf(1.0 - stumbling / float(_stumble.time), 0.0, 1.0)
	# Folding round a wound in his front as he goes (at once: it's a flinch that stays); his stride
	# dying under him.
	if _stumble.front:
		var fold := clampf((float(_stumble.time) - stumbling) / STUMBLE_FOLD_IN, 0.0, 1.0)
		for sid: StringName in STUMBLE_FOLD:
			var d: Vector3 = STUMBLE_FOLD[sid]
			_stumble_lean[sid] = Vector3(d.x, 0.0, d.z * float(_stumble.left)) * fold
	var heading: Vector3 = _stumble.heading
	if keep_stride and _way_blocked(heading, float(_stumble.speed)):
		_fall_now()
		return
	_stumble.steering = true
	walk_to(global_position + heading * 2.0, float(_stumble.speed) * (1.0 if keep_stride else lerpf(1.0, 0.6, k)), delta)
	_stumble.steering = false
	if stumbling <= 0.0:
		_fall_now()


## Something solid ahead within a step (`keep_stride`): a chair, table, rail, banister or wall,
## not a man (he'd bowl into him standing) nor the walkers' ramps (Layers.WALK).
func _way_blocked(heading: Vector3, speed: float) -> bool:
	var dir := Vector3(heading.x, 0.0, heading.z)
	if dir.length() < 0.01:
		return false
	dir = dir.normalized()
	var reach := 0.26 - STRIDE_PROBE_R + clampf(speed * STRIDE_STEP_S, STRIDE_STEP_MIN, STRIDE_STEP_MAX)
	var space := World.space(self)
	var shape := SphereShape3D.new()
	shape.radius = STRIDE_PROBE_R
	var exclude: Array[RID] = []
	if _blocker and is_instance_valid(_blocker):
		exclude.append(_blocker.get_rid())
	for up: float in STRIDE_PROBE_UP:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * up)
		q.motion = dir * reach
		q.collision_mask = Layers.WORLD
		q.exclude = exclude
		Prof.count(&"q_walk")
		if space.cast_motion(q)[1] < 1.0:
			return true
	return false


func _fall_now() -> void:
	stumbling = 0.0
	_stumble_lean.clear()
	if limp or _stumble.is_empty():
		return
	var seg: StringName = _stumble.seg
	_legs_gone = true
	go_limp()
	var rb := parts.get(seg) as RigidBody3D
	if rb:
		var at := rb.global_transform * (_stumble.at as Vector3)
		rb.apply_impulse((_stumble.dir as Vector3) * float(_stumble.given), at - rb.global_position)
		_hunch(seg, at, _stumble.dir)
	_stumble.clear()


func _knocked_down(seg: StringName, deposited: float, severe: bool, pellet := false) -> bool:
	var s := String(seg)
	if not (seg in [&"chest", &"abdomen", &"pelvis", &"head", &"neck"] or s.begins_with("thigh")):
		return false
	var t := physiology.tuning
	var chance := maxf(deposited - t.knockdown_energy, 0.0) / 100.0 * t.knockdown_per_100j
	if severe:
		chance += t.knockdown_severe
	if pellet:
		# One pellet of a charge: each gets its own roll, so each counts for a share.
		chance *= t.knockdown_pellet_share
	return _rng.randf() < minf(chance, t.knockdown_max)


## A glass cut: a shard flying at `pos` along `dir` slices `depth` metres into whatever part it
## hits; `embedded` leaves the shard in the wound for the doctor.
func take_cut(collider: Node3D, pos: Vector3, dir: Vector3, depth: float, embedded := false) -> Dictionary:
	var seg: StringName = collider.get_meta(&"segment", &"")
	if seg == &"":
		seg = segment_at(pos)
		collider = parts[seg]
	var xf := collider.global_transform
	var center := anatomy.segment_center(seg)
	var inv := xf.affine_inverse()
	var d := (inv.basis * dir).normalized()
	var o := inv * pos + center - d * 0.02
	var tr := anatomy.trace(seg, o, d, depth * 100.0 * anatomy.flesh_resistance, 0.002, _rng)
	tr.cut = true
	tr.glass = true  # (a scratch, not a wound he's hurt by: Physiology.scratches)
	var bleeds := physiology.apply_trace(tr)
	var wound := {"segment": seg, "entry": tr.entry - center, "exit": null, "lodged": embedded,
			"stop": (tr.stop - center) if tr.stop != null else tr.entry - center,
			"hits": tr.hits.map(func(h: Dictionary) -> Dictionary: return {"id": h.id, "effect": h.effect}),
			"bleeds": bleeds, "garments": [], "stain": null, "kind": &"cut", "dir": d, "embedded": embedded}
	wounds.append(wound)
	_paint_wound(wound)
	_flinch_from(seg, pos, dir, 0.3)
	var info := {"person": self, "person_id": person_id, "segment": seg, "hits": wound.hits,
			"position": pos, "direction": dir, "exit": null, "lodged": embedded, "kind": &"cut"}
	hit.emit(info)
	Events.body_hit.emit(info)
	return wound


## A knife (the gore lab; DiMaio's sharp-force wounds): a stab goes in narrow and deep along `dir`
## (`depth` metres of blade), cutting what it reaches but stopped by bone; a slash is drawn across
## him from `pos` along `along` for `length` metres, `depth` deep, and gapes, the skin and muscle
## pulled apart across its line. Returns the wound.
func take_knife(collider: Node3D, pos: Vector3, dir: Vector3, stab := true, depth := 0.1, along := Vector3.ZERO, length := 0.12) -> Dictionary:
	var seg: StringName = collider.get_meta(&"segment", &"")
	if seg == &"":
		seg = segment_at(pos)
		collider = parts[seg]
	var xf := collider.global_transform
	var center := anatomy.segment_center(seg)
	var inv := xf.affine_inverse()
	var d := (inv.basis * dir).normalized()
	var per_m := 100.0 * anatomy.flesh_resistance
	var tr: Dictionary
	if stab:
		tr = anatomy.trace(seg, inv * pos + center - d * 0.02, d, depth * per_m, 0.004, _rng)
	else:
		# Down the line of the cut, a few blade-depths in from the skin.
		var a := (inv.basis * along).normalized()
		var start := inv * pos + center
		tr = {}
		for i in 5:
			var at: Vector3 = start + a * length * (float(i) / 4.0)
			var one := anatomy.trace(seg, at - d * 0.02, d, depth * per_m, 0.002, _rng)
			if tr.is_empty():
				tr = one
			else:
				for h: Dictionary in one.hits:
					if not tr.hits.any(func(x: Dictionary) -> bool: return x.id == h.id):
						tr.hits.append(h)
				tr.stop = one.entry
		tr.cut = true
		tr.track_cm = length * 100.0
	var bleeds := physiology.apply_trace(tr)
	var wound := {"segment": seg, "entry": tr.entry - center, "exit": null, "lodged": false,
			"stop": (tr.stop - center) if tr.stop != null else tr.entry - center,
			"hits": tr.hits.map(func(h: Dictionary) -> Dictionary: return {"id": h.id, "effect": h.effect}),
			"bleeds": bleeds, "garments": [], "stain": null, "kind": &"stab" if stab else &"slash", "dir": d}
	wounds.append(wound)
	_paint_wound(wound)
	if stab:
		open_wound(seg, tr.entry - center, 150.0, dir, &"")
	if not _knocked_down(seg, 0.0, false, false):
		_reach_for(wound)
	var info := {"person": self, "person_id": person_id, "segment": seg, "hits": wound.hits,
			"position": pos, "direction": dir, "exit": null, "lodged": false, "kind": wound.kind}
	hit.emit(info)
	Events.body_hit.emit(info)
	return wound


## Something left standing in a wound: a shard of window glass, a splinter of wood off a blast,
## sticking out of him along the way it went in.
func _stuck_in(w: Dictionary, glass: bool) -> void:
	var vis: Node3D = visuals.get(w.segment)
	if vis == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Shard" if glass else "Splinter"
	var box := BoxMesh.new()
	var length := 0.03 + _chance(w.entry, 11) * 0.04
	box.size = Vector3(0.03, 0.004, length * 1.3) if glass else Vector3(0.006, 0.006, length * 1.6)
	mi.mesh = box
	var m := StandardMaterial3D.new()
	if glass:
		# Window glass seen edge-on is green; it catches the light.
		m.albedo_color = Color(0.72, 0.86, 0.8, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic_specular = 1.0
		m.rim_enabled = true
		m.rim = 0.6
	else:
		m.albedo_color = Color(0.55, 0.4, 0.26)
		m.roughness = 0.9
	mi.material_override = m
	mi.layers = Layers.VIS_BODY
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Half in him, half out, back along the way it came.
	var out := -(w.dir as Vector3).normalized()
	var b := _along(out)
	mi.basis = Basis(b.x, b.z, b.y) * Basis(Vector3.BACK, _spin(w.entry))
	mi.position = (w.entry as Vector3) + out * box.size.z * 0.3
	vis.add_child(mi)


## Burns on him (fire, a blast's flash): the bare skin facing it reddens, blisters and chars, and
## his clothes there scorch and burn onto him. `amount` as Physiology.burn takes it; `from` is
## where the heat came from (Vector3.INF: all round, a fire he's in).
const BURN_MARKS_MAX := 10
var _burn_marks := 0


func burn_marks(amount: float, from := Vector3.INF) -> void:
	wake()  # touched: ticks next tick, at rest or far off (#1486)
	if amount <= 0.0 or _burn_marks >= BURN_MARKS_MAX:
		return
	var n := clampi(int(ceil(amount * 3.0)), 1, BURN_MARKS_MAX - _burn_marks)
	var bare := [&"hand_r", &"hand_l", &"head", &"forearm_r", &"forearm_l", &"neck"]
	var clothed := [&"chest", &"abdomen", &"upper_arm_r", &"upper_arm_l", &"thigh_r", &"thigh_l"]
	for i in n:
		var pool: Array = bare if i % 2 == 0 else clothed
		var sid: StringName = pool[(_burn_marks + i * 3) % pool.size()]
		var part := parts.get(sid) as Node3D
		var vis: Node3D = visuals.get(sid)
		if part == null or vis == null:
			continue
		var toward := Vector3.FORWARD
		if from != Vector3.INF:
			toward = (part.global_basis.inverse() * (from - part.global_position)).normalized()
		var r := float(anatomy.segments[sid].radius)
		var local := toward * r + Vector3(0, (_chance(Vector3(i, 0, 0) + part.global_position, 13) - 0.5) * r, 0)
		var key := "burn" if pool == bare else "charred"
		var d := _decal(vis, sid, local, 0.07 if key == "burn" else 0.1, PixelArt.blood(key, 81, false, 32))
		d.name = "Burn"
		d.basis = d.basis * Basis(Vector3.UP, _spin(local + part.global_position))
	_burn_marks += n
	# Hair singes before skin burns (a flash scorches the hair, brows and lashes on the side toward
	# it: the burns literature's "singed nasal hair and eyebrows"): his hair at the temple facing it.
	if amount >= SINGE_AT and not _singed:
		var head := parts.get(&"head") as Node3D
		var vis: Node3D = visuals.get(&"head")
		if head and vis:
			_singed = true
			var toward := Vector3.FORWARD
			if from != Vector3.INF:
				toward = head.global_basis.inverse() * (from - head.global_position)
			toward.y = 0.0
			toward = toward.normalized() if toward.length() > 0.01 else Vector3.FORWARD
			var r := float(anatomy.segments[&"head"].radius)
			var d := _decal(vis, &"head", toward * r * 0.9 + Vector3(0, r * 0.45, 0), 0.11, PixelArt.blood("charred", 81, false, 32))
			d.name = "Singed"
			d.modulate = Color(0.55, 0.45, 0.4)

const SINGE_AT := 0.5
var _singed := false


## Hit by something heavy (falling timber, a fall): bruises, broken bones, a burst spleen or a
## cracked skull by the energy of it. A standing man hit hard enough goes down.
func take_blow(collider: Node3D, joules: float, point: Vector3, dir := Vector3.DOWN, momentum := -1.0) -> PackedStringArray:
	var seg: StringName = collider.get_meta(&"segment", &"") if collider else &""
	if seg == &"":
		seg = segment_at(point)
	var harm := physiology.blow(seg, joules, _rng)
	var part: Node3D = parts.get(seg)
	if part and joules > 20.0:
		var local := part.global_transform.affine_inverse() * point + anatomy.segment_center(seg)
		var s: Dictionary = anatomy.segments[seg]
		# The bruise comes up on the skin nearest the blow.
		var c := anatomy.segment_center(seg)
		var axis_pt: Vector3 = s.a.lerp(s.b, clampf((local - s.a).dot(s.b - s.a) / maxf((s.b - s.a).length_squared(), 1e-6), 0.0, 1.0))
		var skin := axis_pt + (local - axis_pt).normalized() * float(s.radius) if (local - axis_pt).length() > 0.001 else axis_pt
		var bruise := _decal(visuals[seg], seg, skin - c, clampf(joules / 1500.0, 0.05, 0.18), PixelArt.blood("bruise", 29, false, 16))
		bruise.modulate = Color(0.35, 0.22, 0.4)
		if Try.on(&"gore"):
			TryGore.bruise(bruise, joules)  # `try gore on` (#2091): ChatGPT's bruise ages by the clock
	# What the blow can give him: the momentum a piece of that weight leaves in a man of his when
	# they meet and move on together (p * M / (m + M), m from its energy and momentum: m = p^2/2E),
	# never more than it had. Unknown, as from a 20 kg piece with that energy.
	var p := momentum if momentum >= 0.0 else sqrt(2.0 * 20.0 * joules)
	var m := p * p / (2.0 * maxf(joules, 1e-3))
	var body := _body_mass()
	var given := p * body / (m + body)
	# It puts him down if it shoves him faster than a man can catch with a step (as a blast does:
	# BlastTuning.knockdown_speed); anything less, what it does to him (a knock on the head, a leg
	# broken) decides, as his physiology would (Sean, 2026-10-21: a fall comes from the injury).
	if not limp and given / body > Blast.t().knockdown_speed:
		go_limp()
		var rb := parts.get(seg) as RigidBody3D
		if rb:
			rb.apply_impulse(dir * given, point - rb.global_position)
		# Knocked off his feet, not hurt past knowing it: he throws out his arms (`brace`).
		brace()
	elif not limp:
		_flinch_from(seg, point, dir, joules * 0.002)
	var info := {"person": self, "person_id": person_id, "segment": seg, "hits": [], "position": point,
			"direction": dir, "exit": null, "lodged": false, "kind": &"blow", "harm": harm, "joules": joules}
	hit.emit(info)
	Events.body_hit.emit(info)
	return harm


# --- Pushed: a shove, a kick ------------------------------------------------------------------

## Pushed by hands or a boot (PlayerShove; issue #479): `momentum` N*s given him at `point` along
## `dir` (the pusher works out how much: his arms' or leg's mass and speed), `joules` what the blow
## itself does to the part it lands on. More than he can catch with a step (`catch_speed`: the
## blast's knockdown speed, less on a hurt leg or in shock) and he goes over where he stands, turning
## about his feet (`_tip`). Less, and he staggers back with it, braking as his steps take it out
## (`_stagger_on`); whatever stops him on the way (a rail at his hip, a chair's seat behind his knees,
## a table, the top of a stair) he goes over, carrying what he had left. Already down, it moves the
## part it lands on. Returns &"down", &"stagger" or &"moved".
## The stagger's braking (m/s²): a shove's 0.7 m/s is taken out over about a step back, ~0.25 m in
## ~0.7 s (a man's backward recovery steps; numbers to try in experiments/kick_shove).
const STAGGER_BRAKE := 1.0
## ... below this (m/s) he's caught it.
const STAGGER_DONE := 0.05
## ... his feet dropping this far below where it began (m: under a stair's riser) and he's gone off
## the edge backwards: a man can't catch himself stepping back off a step he can't see.
const STAGGER_DROP := 0.12
## ... and his trunk rocked by it (degrees at his catch speed; the poses' axes: + x is back).
const STAGGER_LEAN := 14.0
## The least he can catch with a step however hurt (a share of the knockdown speed), and how much
## shock takes off it.
const CATCH_HURT_MIN := 0.3
const CATCH_SHOCK := 0.5


## How fast a push can move him and still be caught with a step (m/s).
func catch_speed() -> float:
	var p := physiology
	var legs := 1.0
	for side in ["r", "l"]:
		legs = minf(legs, p.muscle_strength("leg", side) * (1.0 - favouring(StringName("leg_" + side))))
	if not p.can_stand():
		legs = 0.0
	return Blast.t().knockdown_speed * lerpf(CATCH_HURT_MIN, 1.0, clampf(legs, 0.0, 1.0)) * (1.0 - CATCH_SHOCK * p.shock())


func take_push(point: Vector3, dir: Vector3, momentum: float, joules := 0.0, by: Node = null) -> StringName:
	wake()  # touched: ticks next tick, at rest or far off (#1486)
	var flat := Vector3(dir.x, 0.0, dir.z)
	dir = dir.normalized()
	var seg := segment_at(point)
	var harm := physiology.blow(seg, joules, _rng) if joules > 0.0 else PackedStringArray()
	if by != null:
		set_meta(&"last_hit_by", by)
	var result := &"moved"
	if limp:
		var rb := parts.get(seg) as RigidBody3D
		if rb:
			rb.apply_impulse(dir * momentum, point - rb.global_position)
			rb.sleeping = false
	else:
		var speed := momentum / _body_mass()
		var sat := String(pose).begins_with("sit")
		if speed > catch_speed() or prone or rising or flat.length() < 0.2:
			go_limp()
			_tip(dir, momentum, point)
			brace()
			result = &"down"
		elif sat:
			_flinch_from(seg, point, dir, momentum * 0.002)
		else:
			# A stagger is a stumble that ends on his feet (`_stagger_on`): brains leave him be the same.
			flat = flat.normalized()
			var local := global_basis.inverse() * flat
			stumbling = 10.0
			_stumble = {"stagger": true, "seg": seg, "at": (parts[seg] as Node3D).global_transform.affine_inverse() * point,
					"dir": flat, "given": 0.0, "speed": speed, "from_y": global_position.y,
					"lean": Vector3(local.z, 0.0, -local.x) * STAGGER_LEAN}
			result = &"stagger"
	var info := {"person": self, "person_id": person_id, "segment": seg, "hits": [], "position": point,
			"direction": dir, "exit": null, "lodged": false, "kind": &"blow", "harm": harm, "joules": joules,
			"pushed": result, "momentum": momentum, "shooter": by}
	hit.emit(info)
	Events.body_hit.emit(info)
	return result


## Gone over from a push: he turns about his feet as a body does given `momentum` at `point` (the
## angular impulse about his feet over his moment of inertia there, each part by its own mass and
## height), on top of whatever he was doing. His feet stay where they are; the higher it lands, the
## more of it turns him and the less moves him.
func _tip(dir: Vector3, momentum: float, point: Vector3) -> void:
	var feet := global_position
	var axis := Vector3.UP.cross(Vector3(dir.x, 0.0, dir.z))
	var lever := maxf(point.y - feet.y, 0.1)
	var inertia := 0.0
	for rb: Variant in parts.values():
		if rb is RigidBody3D:
			var h := maxf((rb as RigidBody3D).global_position.y - feet.y, 0.0)
			inertia += (rb as RigidBody3D).mass * h * h
	if inertia < 1e-3 or axis.length() < 1e-3:
		var any := parts.get(&"chest") as RigidBody3D
		if any:
			any.apply_impulse(dir * momentum)
		return
	axis = axis.normalized()
	var w := momentum * lever / inertia
	for rb: Variant in parts.values():
		if rb is RigidBody3D:
			var body := rb as RigidBody3D
			var h := maxf(body.global_position.y - feet.y, 0.0)
			# v = w x r, r straight up from his feet: along the push, by height.
			body.linear_velocity += Vector3(dir.x, 0.0, dir.z).normalized() * w * h
			body.angular_velocity += axis * w
			body.sleeping = false


## Staggering back from a push (`take_push`): his feet carry him along it, slowing; something in
## his way or the ground gone from under his heels and he's over.
func _stagger_on(delta: float) -> void:
	var v := float(_stumble.speed)
	var dir: Vector3 = _stumble.dir
	var k := clampf(v / maxf(catch_speed(), 0.1), 0.0, 1.0)
	for sid: StringName in [&"abdomen", &"chest"]:
		_stumble_lean[sid] = (_stumble.lean as Vector3) * k * (0.4 if sid == &"abdomen" else 0.6)
	var way := _stagger_way(dir, v)
	if way == &"over" or float(_stumble.from_y) - global_position.y > STAGGER_DROP:
		_stagger_down()
		return
	var want := dir * v * delta if way == &"clear" else Vector3.ZERO
	var moved := _slide(want)
	_snap_to_ground()
	if way == &"stop" or (want.length() > 1e-4 and moved.length() < want.length() * 0.5):
		# Against something fixed at his hips or above (a rail, the bar, a wall): it stops him there,
		# on his feet.
		_stumble.speed = 0.0
	gait = &"walk"
	move_speed = moved.length() / maxf(delta, 1e-4)
	_moved_this_tick = true
	_stumble.speed = v - STAGGER_BRAKE * delta
	if float(_stumble.speed) <= STAGGER_DONE or limp:
		stumbling = 0.0
		_stumble.clear()
		_stumble_lean.clear()


## What's at his back as he staggers (within the step he's taking, as `_way_blocked` looks):
## &"clear"; &"over" if it'll take him over (low, under his hips: a chair's seat behind his knees, a
## stool, a step up behind his heels; or light enough to go with him, a kit prop under
## STAGGER_CARRIES of his weight: a chair, a card table); &"stop" if it's fixed at his hips or above
## (a rail, the bar, a wall, a heavy prop), which holds him up.
## A kit prop this many times his weight or more holds him; lighter, it goes with him.
const STAGGER_CARRIES := 3.0
## Over his feet (m): what's in his way at or above this is at his hips.
const STAGGER_HIPS := 0.85


func _stagger_way(heading: Vector3, speed: float) -> StringName:
	var dir := Vector3(heading.x, 0.0, heading.z).normalized()
	var reach := 0.26 - STRIDE_PROBE_R + clampf(speed * STRIDE_STEP_S, STRIDE_STEP_MIN, STRIDE_STEP_MAX)
	var space := World.space(self)
	var shape := SphereShape3D.new()
	shape.radius = STRIDE_PROBE_R
	var exclude: Array[RID] = []
	if _blocker and is_instance_valid(_blocker):
		exclude.append(_blocker.get_rid())
	var low := false
	for up: float in STRIDE_PROBE_UP:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * up)
		q.motion = dir * reach
		q.collision_mask = Layers.WORLD
		q.exclude = exclude
		Prof.count(&"q_walk")
		var frac := space.cast_motion(q)
		if frac[1] >= 1.0:
			continue
		q.transform.origin += q.motion * frac[1]
		q.motion = Vector3.ZERO
		Prof.count(&"q_walk")
		var rest := space.get_rest_info(q)
		if rest.is_empty():
			continue
		var c := instance_from_id(rest.collider_id)
		var kit := (c as Node).get_parent() as KitProp if c is StructureMember else null
		if c is RigidBody3D or (kit != null and kit.mass() < STAGGER_CARRIES * _body_mass()):
			return &"over"
		if (rest.point as Vector3).y - global_position.y >= STAGGER_HIPS:
			return &"stop"
		low = true
	return &"over" if low else &"clear"


func _stagger_down() -> void:
	stumbling = 0.0
	_stumble.clear()
	_stumble_lean.clear()
	go_limp()
	brace()


## Which part of him is at a world point (for a standing man, by height and side).
func segment_at(point: Vector3) -> StringName:
	var best := &"chest"
	var best_d := INF
	for sid: StringName in parts:
		var part := parts[sid] as Node3D
		if part == null or not is_instance_valid(part):
			continue
		var local := part.global_transform.affine_inverse() * point + anatomy.segment_center(sid)
		for c: Array in anatomy.segments[sid].capsules:
			var a: Vector3 = c[0]
			var ab: Vector3 = (c[1] as Vector3) - a
			var t := clampf((local - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
			var dist := local.distance_to(a + ab * t) - float(c[2])
			if dist < best_d:
				best_d = dist
				best = sid
	return best


## The normal of a segment's skin at a point (segment-local): from the capsule whose surface
## the point is on (the one it's least inside of).
func _skin_normal(seg: StringName, local: Vector3) -> Vector3:
	var center := anatomy.segment_center(seg)
	var best := -INF
	var normal := Vector3.UP
	for c: Array in anatomy.segments[seg].capsules:
		var a: Vector3 = (c[0] as Vector3) - center
		var ab: Vector3 = (c[1] as Vector3) - (c[0] as Vector3)
		var t := clampf((local - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var n := local - (a + ab * t)
		var out: float = n.length() - float(c[2])
		if out > best and n.length() > 1e-5:
			best = out
			normal = n.normalized()
	return normal


func _paint_wound(w: Dictionary) -> void:
	var vis: Node3D = visuals[w.segment]
	var had := vis.get_child_count()
	_paint_wound_marks(w, vis)
	# What was laid on him for it, so it can go when it heals.
	var marks := []
	for i in range(had, vis.get_child_count()):
		if vis.get_child(i) is Decal:
			marks.append(vis.get_child(i))
	w.marks = marks


func _paint_wound_marks(w: Dictionary, vis: Node3D) -> void:
	var seed := wounds.size() * 13 + rng_seed
	if w.kind == &"graze" or w.kind == &"cut":
		# A furrow or a slice: a bloody line along the way it went, no hole.
		var a: Vector3 = w.entry
		var b: Vector3 = w.exit if w.exit != null else (w.stop if w.stop != null else a)
		var length := maxf(a.distance_to(b), 0.03 if w.kind == &"cut" else 0.05)
		var mid := (a + b) * 0.5
		var along: Vector3 = w.dir
		var line := _decal(vis, w.segment, mid, 0.02 if w.kind == &"graze" else 0.01, PixelArt.blood("furrow", 17, true, 16))
		var n := line.basis.y
		var z := (along - n * along.dot(n)).normalized()
		if z.length() > 0.1:
			line.basis = Basis(n.cross(z), n, z)
		line.size = Vector3(0.022 if w.kind == &"graze" else 0.009, 0.06, length)
		w.stain = _decal(vis, w.segment, mid, 0.03, PixelArt.blood("stain%d" % (seed % 4), seed % 4, false, 32))
		_add_jet(vis, w, mid, 1.0)
		if w.get("embedded", false):
			_stuck_in(w, true)
		return
	if w.kind == &"slash":
		# The knife's cut gapes along its line (the painted gash, laid lengthwise).
		var a: Vector3 = w.entry
		var b: Vector3 = w.stop
		var gash := _decal(vis, w.segment, (a + b) * 0.5, 0.03, PixelArt.blood("gore_gash" if not Settings.reduced_gore else "furrow", 19, true, 16))
		var n := gash.basis.y
		var z := (b - a) - n * (b - a).dot(n)
		if z.length() > 0.005:
			z = z.normalized()
			gash.basis = Basis(n.cross(z), n, z)
		gash.size = Vector3(0.035, 0.06, maxf(a.distance_to(b), 0.04) * 1.15)
		w.stain = _decal(vis, w.segment, (a + b) * 0.5, 0.04, PixelArt.blood("stain%d" % (seed % 4), seed % 4, false, 32))
		(w.stain as Node).add_to_group(&"blood_drying")
		_add_jet(vis, w, (a + b) * 0.5, 1.0)
		return
	var pellet := _small_wound(w.kind)
	if w.kind == &"stab":
		_decal(vis, w.segment, w.entry, 0.014, PixelArt.blood("furrow", 5, true, 16))
	else:
		_hole_mark(w, vis, w.entry, "wound_contact" if w.get("contact", false) else "wound_entry")
	if w.kind == &"splinter" and w.lodged:
		_stuck_in(w, false)
	elif pellet and w.lodged:
		# A pellet from further off lodges just under the skin: a dark lump round its hole.
		_decal(vis, w.segment, w.entry, 0.03, PixelArt.blood("bruise", 23, false, 16))
	if w.get("powder", 0.0) > 0.0:
		# Fired close: soot and burnt powder tattooed round the hole, wider and fainter the further
		# off (black powder's reaches about a metre: DiMaio).
		var spread: float = 0.04 + float(w.powder) * 0.16
		var soot := _decal(vis, w.segment, w.entry, spread, PixelArt.blood("powder", 29, false, 32))
		soot.modulate.a = clampf(1.0 - float(w.powder) / POWDER_RANGE * 0.7, 0.3, 1.0)
		if float(w.powder) < SCORCH_RANGE and not (w.get("garments", []) as Array).is_empty():
			# Closer still, the flash scorches the cloth round the hole.
			_decal(vis, w.segment, w.entry, 0.05, PixelArt.blood("scorched", 31, false, 32))
	w.stain = _decal(vis, w.segment, w.entry, 0.03 if pellet else 0.04, PixelArt.blood("stain%d" % (seed % 4), seed % 4, false, 32))
	(w.stain as Node).add_to_group(&"blood_drying")
	if w.exit != null:
		# A ball that flattened on bone tears a bigger hole out.
		_hole_mark(w, vis, w.exit, "wound_exit_torn" if w.get("flattened", false) else "wound_exit")
	# A split ball's other way out: half of it, a smaller hole.
	for i in range(1, (w.get("exits", []) as Array).size()):
		_hole_mark(w, vis, w.exits[i], "wound_exit", 0.7)
	var through: bool = w.exit != null
	_add_jet(vis, w, w.entry, 0.5 if through else 1.0)
	if through:
		_add_jet(vis, w, w.exit, 0.5)


## Buckshot and blast splinters: many small holes at once.
static func _small_wound(kind: StringName) -> bool:
	return kind == &"pellet" or kind == &"splinter" or kind == &"gravel"


func _add_jet(vis: Node3D, w: Dictionary, local: Vector3, share: float) -> void:
	if w.bleeds.is_empty():
		return
	if _small_wound(w.kind):
		# Buckshot holes close together bleed as one: a pellet's bleeding joins a nearby pellet
		# wound's stream rather than starting its own (nine jets from one shot is a fountain).
		for other: Node in vis.get_children():
			if other is BloodJet and other.has_meta(&"pellets") and (other as Node3D).position.distance_to(local) < PELLET_JET_MERGE:
				var j := other as BloodJet
				for id: int in w.bleeds:
					if not j.bleed_ids.has(id):
						j.bleed_ids.append(id)
				w.get_or_add("jets", []).append(j)
				return
	var jet := BloodJet.new()
	if _small_wound(w.kind):
		jet.set_meta(&"pellets", true)
		jet.bleed_ids = (w.bleeds as Array).duplicate()
	jet.name = "BloodJet"
	jet.body = self
	if not jet.has_meta(&"pellets"):
		jet.bleed_ids = w.bleeds
	jet.share = share
	jet.position = local
	jet.basis = _along(_skin_normal(w.segment, local))
	vis.add_child(jet)
	w.get_or_add("jets", []).append(jet)


## A bullet hole's painted mark (paint_blood.py "wounds3"), drawn so its hole is as wide as the
## forensic texts give it against the ball's own width (DiMaio, Gunshot Wounds; Knight's Forensic
## Pathology): an entry from a distance a little under it (the skin stretches and closes back,
## its thin scraped collar round that), a slow ball's exit a little over, one that flattened on
## bone about twice, a contact shot's star of tears two and a half times.
const HOLE_TO_BALL := {"wound_entry": 0.9, "wound_exit": 1.3, "wound_exit_torn": 2.2, "wound_contact": 2.5}
## How wide the hole is in each painted patch (its share of the patch, measured on run 112's cut
## textures: the dark hole of an entry or a contact wound, the torn region of an exit).
const HOLE_SHARE := {"wound_entry": 0.32, "wound_exit": 0.58, "wound_exit_torn": 0.69, "wound_contact": 0.45}
## A ball's radius when a wound doesn't say (the .45's, 11.4 mm across).
const BALL_RADIUS := 0.0057


func _hole_mark(w: Dictionary, vis: Node3D, at: Vector3, key: String, k := 1.0) -> Decal:
	var ball: float = 2.0 * float(w.get("radius", BALL_RADIUS))
	var size: float = ball * float(HOLE_TO_BALL[key]) * k / float(HOLE_SHARE[key])
	var d := _decal(vis, w.segment, at, size, PixelArt.blood(key, 9, true, 16))
	if key != "wound_entry" and key != "wound_contact":
		# (Exits aren't round: turned about the hole by where it is, never from his dice.)
		d.basis = d.basis * Basis(Vector3.UP, _spin(at))
	return d


func _decal(parent: Node3D, seg: StringName, local: Vector3, size: float, tex: Texture2D) -> Decal:
	var d := Decal.new()
	d.texture_albedo = tex
	d.cull_mask = Layers.VIS_BODY
	d.size = Vector3(size, 0.08, size)
	d.upper_fade = 0.0
	d.lower_fade = 0.0
	var n := _skin_normal(seg, local)
	d.basis = _along(n)
	d.position = local
	parent.add_child(d)
	return d


## Blood soaks outward from each wound as it bleeds.
## Blood soaks out through cloth along the threads for minutes after it gets there (blood on cotton
## spread for 2-5 minutes, NIJ grant report 248671): the patch creeps out to what's bled, this many
## seconds to get most of the way.
const STAIN_WICK := 40.0
## What a wound's stain covers: the share of what it bleeds that soaks into his clothes (the rest
## runs off, drips and pools), spread at what shirting and wool hold, ~0.05 ml a cm2 (0.5 l a m2,
## as a film this deep; cotton takes up a few times its own weight: ~150 g/m2 shirting), and the
## widest it gets (his front, side to side: a big one runs onto his sleeves and trousers).
const STAIN_SOAK := 0.5
const STAIN_FILM := 0.0005
const STAIN_MAX := 0.75


func _update_stains(dt: float) -> void:
	var k := 1.0 - exp(-dt / STAIN_WICK)
	for w in wounds:
		var was: Variant = w.stain
		if was == null or not is_instance_valid(was):
			continue
		var stain := was as Decal
		var ml := physiology.blood_lost_from(w.bleeds)
		# Across the cloth it soaks into: its share of what's come out over the patch that holds it.
		var target := clampf(2.0 * sqrt(ml * STAIN_SOAK * 1e-6 / STAIN_FILM / PI), 0.04, STAIN_MAX)
		var s: float = w.get("stain_size", 0.04)
		s += (target - s) * k
		w.stain_size = s
		if not w.has("stain_at"):
			_stain_runs_down(w, stain)
		# Drawn out and set lower as it grows: blood runs down the cloth from the hole, it doesn't
		# climb (a neck wound's soaks the shirt front, not his jaw).
		stain.size = Vector3(s, 0.08 + s * 0.3, s * 1.25)
		stain.position = w.stain_at + stain.basis.z.normalized() * s * STAIN_RUN


## How far a stain's middle sits below its hole, in stain widths.
const STAIN_RUN := 0.4


## Turns a new stain so its long side runs down him as he stands when it starts (it keeps that way
## after: a soak doesn't move on the cloth when he falls).
func _stain_runs_down(w: Dictionary, stain: Decal) -> void:
	w.stain_at = stain.position
	var parent := stain.get_parent() as Node3D
	if parent == null or not parent.is_inside_tree():
		return
	var n := stain.basis.y.normalized()
	var down := parent.global_basis.inverse() * Vector3.DOWN
	var z := down - n * down.dot(n)
	if z.length() < 0.2:
		return  # the cloth lies flat: it spreads round the hole
	z = z.normalized()
	stain.basis = Basis(n.cross(z), n, z)


## A pool spreads on the ground under him while he lies bleeding.
## A mop over the pool under him: `share` of it taken up (it grows again while he bleeds).
func mop_pool(share: float) -> void:
	_pool_ml *= clampf(1.0 - share, 0.0, 1.0)
	if _pool == null:
		return
	if _pool_ml < 1.0:
		_pool.queue_free()
		_pool = null
		_pool_ml = 0.0
		return
	var r := clampf(sqrt(_pool_ml * 1e-6 / 0.002 / PI), 0.05, 1.1)
	_pool.size = Vector3(r * 2.0, POOL_DEPTH, r * 2.0)


## `dt`: his tick's time (with what a band or rest left him owed; #1486).
func _update_pool(dt: float) -> void:
	if carried:
		if _pool != null:
			_pool = null  # left where he lay (top_level: it stays put); a new one where he's laid down
			_pool_ml = 0.0
		return
	if not physiology.alive and physiology.total_bleed_rate() < 0.01:
		return
	var rate := physiology.total_bleed_rate()
	if rate <= 0.05 and _pool == null:
		return
	_pool_ml += rate * dt * (_day_cycle.time_scale if _day_cycle else time_scale)
	var chest: Node3D = parts[&"abdomen"]
	if _pool == null:
		_pool = Decal.new()
		_pool.name = "BloodPool"
		_pool.texture_albedo = PixelArt.blood("pool", 21, false, 32)
		_pool.cull_mask = Layers.WORLD
		_pool.modulate = Color(0.75, 0.7, 0.7)
		_pool.top_level = true
		_pool.add_to_group(&"blood_drying")
		add_child(_pool)
	var r := clampf(sqrt(_pool_ml * 1e-6 / 0.002 / PI), 0.05, 1.1)
	var at := chest.global_position
	_pool.global_position = Vector3(at.x, _pool_floor(at) + POOL_DEPTH * 0.25, at.z)
	_pool.global_rotation = Vector3.ZERO
	_pool.size = Vector3(r * 2.0, POOL_DEPTH, r * 2.0)
	_soak_in_pool(r, dt)


## The pool's box (m tall), laid on the floor under him (#669): it paints what lies within 15 cm
## above the floor or tread he's on and 5 cm into it, not the air round him (a 1 m box centred on
## his belly painted a stair's risers and rail, and the gun in your hands as you stood by him).
const POOL_DEPTH := 0.2
const POOL_FLOOR_EVERY := 0.5  ## s between looks for the floor while he lies still
const POOL_FLOOR_MOVED := 0.1  ## m: moved this far, the floor is looked for again at once
var _pool_floor_y := NAN
var _pool_floor_from := Vector3.INF
var _pool_floor_in := 0.0


## The floor under his belly (world y): the first of the world's surfaces down from it, looked for
## every POOL_FLOOR_EVERY s or when he's moved; not found, 15 cm under his belly (a man lies so).
func _pool_floor(at: Vector3) -> float:
	_pool_floor_in -= get_physics_process_delta_time()
	if not is_nan(_pool_floor_y) and _pool_floor_in > 0.0 and at.distance_to(_pool_floor_from) < POOL_FLOOR_MOVED:
		return _pool_floor_y
	_pool_floor_in = POOL_FLOOR_EVERY
	_pool_floor_from = at
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.1, at + Vector3.DOWN * 1.2, Layers.WORLD)
	q.exclude = _own_rids()
	Prof.count(&"q_pool")
	var hit := World.space(self).intersect_ray(q)
	_pool_floor_y = (hit.position as Vector3).y if not hit.is_empty() else at.y - 0.15
	return _pool_floor_y


## Lying in his blood, his clothes take it up from below: each part of him resting in the pool gets
## a soak on its underside, growing with the pool, and it stays on the cloth if he's moved.
const POOL_SOAK_PARTS: Array[StringName] = [&"chest", &"abdomen", &"pelvis", &"neck", &"head",
		&"upper_arm_r", &"forearm_r", &"upper_arm_l", &"forearm_l", &"thigh_r", &"shin_r", &"thigh_l", &"shin_l"]
const POOL_SOAK_EVERY := 0.5  ## s between looks
const POOL_SOAK_REACH := 0.06  ## m: a part this close to the floor past its own radius lies in it
const POOL_SOAK_TRUNK_WIDE := 1.6  ## his trunk's half-width side to side, in its middle capsule's radii
const POOL_SOAK_LIMB_UP := 2.2  ## how high up a limb's cloth it reaches, in its radii (right round)
const POOL_SOAK_TRUNK_UP := 1.0  ## and up his trunk and head (to about the middle: a man on his back keeps a clean front and face)
var _pool_soaks := {}  ## segment -> its soak (Decal)
var _pool_soak_in := 0.0


func _soak_in_pool(r: float, dt: float) -> void:
	_pool_soak_in -= dt
	if _pool_soak_in > 0.0 or not (limp or prone) or _pool == null:
		return
	_pool_soak_in = POOL_SOAK_EVERY
	var centre := _pool.global_position
	var q := PhysicsRayQueryParameters3D.create(centre, centre + Vector3.DOWN * 0.6, Layers.WORLD)
	q.exclude = _own_rids()
	Prof.count(&"q_pool")
	var hit := World.space(self).intersect_ray(q)
	if hit.is_empty():
		return
	var floor_y: float = hit.position.y
	for sid in POOL_SOAK_PARTS:
		var part := parts.get(sid) as Node3D
		var vis := visuals.get(sid) as Node3D
		if part == null or vis == null or not anatomy.segments.has(sid):
			continue
		var rad := float(anatomy.segments[sid].radius)
		var p := part.global_position
		var flat := Vector2(p.x - centre.x, p.z - centre.z).length()
		var trunk := sid in [&"chest", &"abdomen", &"pelvis"]
		# The trunk is wider than its middle capsule (side to side): on his side it sits that much higher.
		if flat > r or p.y - floor_y > rad * (POOL_SOAK_TRUNK_WIDE if trunk else 1.0) + POOL_SOAK_REACH:
			continue
		# Wider the further into the pool it lies, up to its whole length; up its sides as cloth
		# wicks (a limb's sleeve or leg right round, the trunk to about its middle).
		var seg: Dictionary = anatomy.segments[sid]
		var length := ((seg.a as Vector3) - (seg.b as Vector3)).length() + rad * 2.0
		var size := clampf((r - flat) * 2.0 + rad, rad * 2.0, maxf(length, rad * 2.0))
		var up := rad * (POOL_SOAK_TRUNK_UP if trunk or sid in [&"neck", &"head"] else POOL_SOAK_LIMB_UP) + POOL_SOAK_REACH
		var d: Decal = _pool_soaks.get(sid)
		if d == null or not is_instance_valid(d):
			d = _decal(vis, sid, vis.to_local(Vector3(p.x, floor_y, p.z)), size, PixelArt.blood("pool1", 23, false, 32))
			d.modulate = Color(0.75, 0.68, 0.68)
			d.add_to_group(&"blood_drying")
			_pool_soaks[sid] = d
		# Only ever grows: the cloth stays soaked.
		d.size = Vector3(maxf(size, d.size.x), maxf(up * 2.0, d.size.y), maxf(size, d.size.z))


func sever_finger(fid: StringName, dir: Vector3) -> void:
	var knuckle: Node3D = fingers.get(fid)
	if knuckle == null:
		return
	fingers.erase(fid)
	_fingers_dirty = true
	var rb := RigidBody3D.new()
	rb.name = "Finger_%s" % fid
	rb.mass = 0.02
	rb.collision_layer = Layers.BODY_PARTS
	rb.collision_mask = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.018, 0.07, 0.018)
	shape.shape = box
	shape.position = Vector3(0, -0.035, 0)
	var world := get_parent()
	world.add_child(rb)
	rb.global_transform = knuckle.global_transform
	rb.add_child(shape)
	knuckle.reparent(rb, true)
	# A skinned hand hid the drawn finger: it's the one that flies (told of its moves again, and
	# placed where it is now: hidden, it wasn't told).
	for mi in knuckle.find_children("*", "MeshInstance3D", true, false):
		_show_quiet(mi as MeshInstance3D)
	rb.add_to_group(&"severed_parts")
	rb.apply_impulse(dir * 0.08 + Vector3(0, 0.05, 0))
	# The stump bleeds.
	_decal(visuals[&"hand_" + String(fid).right(1)], StringName("hand_" + String(fid).right(1)),
			knuckle.position, 0.03, PixelArt.blood("wound_entry", 5, true, 16))


## An ear or the nose shot off (the gore lab): the skin cut away where it was (the wound shader's
## opening, raw underneath), and the piece thrown off along the ball's way.
const PART_HOLE := {&"ear_r": 0.024, &"ear_l": 0.024, &"nose": 0.021}


func shoot_off(id: StringName, dir: Vector3) -> void:
	var st := anatomy.structure(id)
	if st.is_empty() or (_shot_off as Dictionary).has(id):
		return
	_shot_off[id] = true
	var center := anatomy.segment_center(&"head")
	var at: Vector3 = ((st.a as Vector3) + (st.b as Vector3)) * 0.5 - center
	# A hole of the part's size (open_wound's radius goes with the square root of its energy).
	var r: float = PART_HOLE.get(id, 0.02)
	# The torn root it leaves (tools/textures/paint_blood.py "face", by Gemini).
	var ear := String(id).begins_with("ear")
	open_wound(&"head", at, pow(r / OPEN_PER_SQRT_JOULE, 2.0) + 1.0, dir, &"ear_torn" if ear else &"nose_gone")
	var head := parts[&"head"] as Node3D
	var world := get_parent() as Node3D
	if world == null:
		return
	var rb := RigidBody3D.new()
	rb.name = "Ear" if ear else "Nose"
	rb.mass = 0.02
	rb.collision_layer = 0
	rb.collision_mask = Layers.WORLD
	var box := BoxShape3D.new()
	box.size = Vector3(0.012, 0.06, 0.035) if rb.name == "Ear" else Vector3(0.03, 0.04, 0.025)
	var shape := CollisionShape3D.new()
	shape.shape = box
	rb.add_child(shape)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.5, 0.42)
	m.albedo_texture = PixelArt.blood("ear_piece" if ear else "wound_exit", 9, true, 16)
	if ear:
		m.albedo_color = Color.WHITE
	mi.material_override = m
	rb.add_child(mi)
	rb.add_to_group(&"severed_parts")
	world.add_child(rb)
	rb.global_position = head.global_transform * at
	rb.linear_velocity = dir.normalized() * 3.0 + Vector3.UP * 0.8
	rb.angular_velocity = Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9), _rng.randf_range(-9, 9))
	Blood.burst(world, rb.global_position, dir, 10, 2.0)
	Blood.throw(world, rb.global_position, dir * 2.0, 0.6, _own_rids())

var _shot_off := {}


## The lower jaw carried away (a heavy ball or buckshot close: what deposits this much in it). The
## Medical and Surgical History's "shot away" jaws: the chin and the jaw torn off, the bone thrown,
## no speech, blood running back into his throat, the face's arteries open.
const JAW_AWAY_J := 300.0


func jaw_away(dir: Vector3) -> void:
	if physiology.jaw_gone:
		return
	physiology.jaw_gone = true
	physiology.jaw_broken = true
	physiology.broken[&"jaw"] = true
	physiology.airway_blood = true
	physiology._add_bleed(&"facial_artery", &"head", 4.0, &"artery")
	var st := anatomy.structure(&"jaw")
	var center := anatomy.segment_center(&"head")
	var chin: Vector3 = ((st.a as Vector3) + (st.b as Vector3)) * 0.5 - center + Vector3(0, -0.012, -0.02)
	# Past DESTROY_ENERGY: the region torn away and the bone in it thrown out (_smash_bone).
	var o := open_wound(&"head", chin, DESTROY_ENERGY + 400.0, dir, &"jaw_gone")
	# The torn edge on what's left of his chin and cheeks, not up over his eyes.
	var edge: Variant = o.get("gore")
	if edge != null and is_instance_valid(edge):
		(edge as Decal).size *= 0.6
		(edge as Decal).position += Vector3(0, -0.02, 0)


## The gun he dropped, where it lies (null: he has it, never had one, or it's gone).
var dropped_gun: RigidBody3D


func drop_gun() -> void:
	if held_gun == null:
		return
	_gun_shadow(true)
	var gun := held_gun
	held_gun = null
	var rb := RigidBody3D.new()
	rb.name = "DroppedGun"
	rb.mass = 1.1
	rb.collision_layer = Layers.DEBRIS
	rb.collision_mask = Layers.DEBRIS_MASK
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.04, 0.13, 0.3)
	shape.shape = box
	shape.position = Vector3(0, 0.0, -0.1)
	get_parent().add_child(rb)
	rb.global_transform = gun.global_transform
	rb.add_child(shape)
	gun.reparent(rb, true)
	rb.add_to_group(&"dropped_guns")
	dropped_gun = rb
	curl_hand("r", 0.2)


# --- Falling -----------------------------------------------------------------------------------

## Let go: every segment becomes a rigid body joined to its parent, and physics takes over. Each
## part keeps the velocity it had (a running man falls on along his run); `push` is added to all
## of them (a blast's wind). A hit's own push goes on the part it hit, after (take_bullet).
func go_limp(push := Vector3.ZERO) -> void:
	_pose_unlive()
	if limp:
		return
	if parts_parked:
		PartsSync.unpark(self)  # (the hat goes with his head's rigid body: moved by the tree again)
	limp = true
	set_process(true)
	rising = false
	rise_ok = false
	if _lib != null:
		_lib.let_go()
	_clip = null  # the ragdoll has him now: whatever he was playing, physics won
	_clip_w = 0.0
	_down_t = 0.0
	_still_t = 0.0
	var holding := {}
	if not _grab.is_empty():
		if tone_style == &"dying" and float(_grab.w) >= GRAB_PRESSES:
			holding = _grab.duplicate()  # he keeps it there as he goes (`_start_dying`)
		else:
			_hand_press(_grab.wound, false)  # his hand falls away from it as he goes
		_grab.clear()
	_impacts = BodyImpacts.new()
	var conscious := physiology.is_conscious()
	var joint_at := {}
	for sid: StringName in pivots:
		joint_at[sid] = (pivots[sid] as Node3D).global_position
	var bodies := {}
	var rig := parts.values()
	for sid: StringName in anatomy.segments:
		var part: Node3D = parts[sid]
		var rb := RigidBody3D.new()
		rb.name = "Rag_%s" % sid
		# His parts collide with each other (Layers.RAGDOLL), his hands too: with the parts weighed
		# as a man's (MASS_SHARE) a hand resting on him settles; left out, it lay inside his thigh.
		rb.collision_layer = Layers.BODY_PARTS | Layers.RAGDOLL
		rb.collision_mask = Layers.WORLD | Layers.RAGDOLL
		rb.mass = part.get_meta(&"mass", 5.0)
		# The head and hands are small and land fast (he topples whole now): swept, so they stop
		# on the ground rather than in it.
		rb.continuous_cd = sid == &"head" or sid == &"hand_l" or sid == &"hand_r"
		rb.linear_damp = 0.2
		# Wrists and ankles: light ends on a joint that soft tissue damps; at 2 a hand or foot lying
		# still on the ground kept turning (~2 rad/s) and he never came to rest.
		rb.angular_damp = 6.0 if String(sid).begins_with("hand") or String(sid).begins_with("foot") else 2.0
		rb.set_meta(&"human_body", self)
		rb.set_meta(&"segment", sid)
		rb.set_meta(&"mass", rb.mass)
		var pm := PhysicsMaterial.new()
		pm.friction = 0.9
		pm.bounce = 0.0
		rb.physics_material_override = pm
		add_child(rb)
		# What he's thrown into (BodyImpacts): a railing breaks under him as under falling timber.
		_impacts.watch(rb)
		rb.global_transform = part.global_transform
		for c in part.get_children():
			# The new body isn't in the space until the physics server next steps: a ball flown this
			# tick (a blast's gravel, the rest of a charge) would pass through him. The standing part
			# keeps a copy of its shapes until it's freed with the rig (experiments/body_lab, same_tick).
			if c is CollisionShape3D:
				part.add_child(c.duplicate())
			c.reparent(rb, true)
		bodies[sid] = rb
		parts[sid] = rb
		_parts_made += 1
	_scale_inertia(bodies)
	_spare_ragdoll(bodies, rig)
	_through_the_player(bodies)
	for sid: StringName in anatomy.segments:
		var parent: StringName = anatomy.segments[sid].parent
		if parent == &"":
			continue
		var key0 := StringName(String(sid).trim_suffix("_r").trim_suffix("_l"))
		if key0 == &"shin" or key0 == &"forearm":
			_hinge(sid, parent, bodies, joint_at[sid])
			continue
		var j := ConeTwistJoint3D.new()
		j.name = "Joint_%s" % sid
		add_child(j)
		var key := StringName(String(sid).trim_suffix("_r").trim_suffix("_l"))
		var lim: Array = JOINT_LIMITS.get(key, [30, 10])
		var child := bodies[sid] as RigidBody3D
		var now := child.global_transform
		var span := float(lim[0])
		if CONE_CENTRE.has(key):
			# Centred on the joint's anatomical middle, not the pose he went limp in: the child is
			# set there about the pivot for the moment the joint is made (Godot takes both frames
			# from where the bodies are), and put back. The span takes in his pose if it's outside.
			var c: Array = CONE_CENTRE[key]
			var pb := (bodies[parent] as Node3D).global_basis.orthonormalized()
			var centre := pb * Basis(Vector3.RIGHT, deg_to_rad(float(c[0])))
			var pivot: Vector3 = joint_at[sid]
			var local: Vector3 = now.basis.orthonormalized().inverse() * (now.origin - pivot)
			var dir_now: Vector3 = now.origin - pivot
			var dir_centre: Vector3 = centre * local
			span = maxf(float(c[1]), rad_to_deg(dir_now.angle_to(dir_centre)) + 3.0)
			cone_frames[sid] = {"centre": pb.inverse() * dir_centre.normalized(), "span": span,
					"turn": Quaternion(Vector3.RIGHT, deg_to_rad(float(c[0]))), "axis": local.normalized()}
			child.global_transform = Transform3D(centre, pivot + dir_centre)
		var child_dir: Vector3 = child.global_position - joint_at[sid]
		var basis := _along(child_dir)
		j.global_transform = Transform3D(Basis(basis.y, basis.z, basis.x), joint_at[sid])
		j.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(span))
		j.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(lim[1]))
		j.node_a = j.get_path_to(bodies[parent])
		j.node_b = j.get_path_to(child)
		_keep_frame(sid, parent, bodies, j.global_transform, &"cone", span, 0.0)
		child.global_transform = now
	_keep_apart(bodies)
	_start_tone(bodies, conscious, joint_at)
	_start_dying(holding, joint_at)
	# Each part goes on as it was moving (walking, running, flinching), plus `push`: a blast's
	# wind, the same on all of him. Nothing scripted on top (there was a shove of the chest and a
	# random kick: experiments/physics_lab/README.md, baseline).
	# His legs go on at his hips' speed and the foot he stands on stays put: the procedural gait's
	# swing isn't a real stride (it floats the stance foot and skates the other along the ground
	# at 5-7 m/s), and handed to the fall it threw his legs out ahead and sat him down. A real
	# stance foot is still, and that leg turns about it. What the ground takes is the stance leg's
	# share and the gait's swing: a runner at 3.5 m/s keeps 93% (279 -> 260 N*s), and the rest of
	# him all of his. Real strides will come with mocap.
	var space := World.space(self)
	var carry := _carry_velocities()
	var carry_v: Dictionary = carry[0]
	var carry_w: Dictionary = carry[1]
	var hips: Vector3 = carry_v.get(&"pelvis", Vector3.ZERO)
	var side := _stance_side(bodies)
	var foot: RigidBody3D = bodies.get(StringName("foot" + side))
	var planted := foot != null and _on_ground(space, foot)
	var hip_y: float = (bodies[&"pelvis"] as Node3D).global_position.y if bodies.has(&"pelvis") else 1.0
	# The stance leg turns as one about its ankle, carrying the hips at their speed: v = w x r with
	# r straight up from the ankle, so w = up x v / height.
	var leg_h := maxf(hip_y - foot.global_position.y, 0.1) if planted else 1.0
	var hips_flat := Vector3(hips.x, 0.0, hips.z)
	var leg_w := Vector3.UP.cross(hips_flat) / leg_h
	for sid: StringName in bodies:
		var rb: RigidBody3D = bodies[sid]
		var v: Vector3 = (carry_v.get(sid, Vector3.ZERO) as Vector3)
		var w: Vector3 = carry_w.get(sid, Vector3.ZERO)
		var leg := String(sid).begins_with("thigh") or String(sid).begins_with("shin") or String(sid).begins_with("foot")
		if leg:
			v = hips
			w = Vector3.ZERO
			if planted and String(sid).ends_with(side):
				var up := clampf((rb.global_position.y - foot.global_position.y) / leg_h, 0.0, 1.0)
				v = hips_flat * up + Vector3(0.0, minf(hips.y, 0.0), 0.0)
				w = leg_w
		rb.linear_velocity = v + push
		rb.angular_velocity = w
	_rig.queue_free()
	pivots.clear()
	_pivot_at.clear()
	_blocker.queue_free()
	if _restoring:
		return  # (a save's man laid as he lay: nobody falls, nobody sees one fall)
	fell.emit(conscious)
	Events.person_fell.emit(self, conscious)


## The light links' inertia, scaled up this many times (their mass is left as it is): a third-of-a-
## kilo hand, a 1 kg neck between a 17 kg chest and a 5.5 kg head and a 1.2 kg foot are too light for
## Jolt to hold on their joints as the heavy parts land: the head and neck swung 15-19 deg past
## their limits, the feet 17 (experiments/physics_lab, 2026-10-21). A common ragdoll practice
## (raising small bodies' inertia for joint stability, as PhysX's articulation guidance has it); it
## slows their own turning a little, not his fall.
const INERTIA_SCALE := {&"neck": 4.0, &"hand": 3.0, &"foot": 3.0}


func _scale_inertia(bodies: Dictionary) -> void:
	for sid: StringName in bodies:
		var key := StringName(String(sid).trim_suffix("_r").trim_suffix("_l"))
		if not INERTIA_SCALE.has(key):
			continue
		var rb: RigidBody3D = bodies[sid]
		var st := PhysicsServer3D.body_get_direct_state(rb.get_rid())
		if st == null:
			continue
		var inv := st.inverse_inertia
		rb.inertia = Vector3(1.0 / maxf(inv.x, 1e-9), 1.0 / maxf(inv.y, 1e-9), 1.0 / maxf(inv.z, 1e-9)) * float(INERTIA_SCALE[key])


## His own parts collide (Layers.RAGDOLL), but not a part and its parent, two parts on one
## joint, or any pair already touching as he goes limp (a crouch's chest on his thighs): Jolt
## would throw those apart.
## A pair only resting on each other (a hand on his thigh, a forearm against his chest) collides as
## any other: left out, sat at a table his forearm went on into his chest as he went down
## (experiments/physics_lab, M_seated_ball, 2026-10-21). One sunk deeper into the other than Jolt
## can ease apart (a crouch's chest on his thighs) is left out until they've come apart.
func _keep_apart(bodies: Dictionary) -> void:
	_apart.clear()
	var ids: Array = bodies.keys()
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var a: StringName = ids[i]
			var b: StringName = ids[k]
			var pa: StringName = anatomy.segments[a].parent
			var pb: StringName = anatomy.segments[b].parent
			if pa == b or pb == a or (pa != &"" and pa == pb):
				(bodies[a] as RigidBody3D).add_collision_exception_with(bodies[b])
			else:
				var deep := _overlap_depth(bodies[a], bodies[b])
				if deep > TOUCH_DEEP:
					(bodies[a] as RigidBody3D).add_collision_exception_with(bodies[b])
					_apart.append([bodies[a], bodies[b], deep])


var _apart: Array = []  ## [RigidBody3D, RigidBody3D, depth as he went]: left out for now


## A pair left out collides again once it's come apart, or as soon as it sinks further into itself
## than it began (by TOUCH_SINK: Jolt eases that much back out gently).
func _rejoin_apart() -> void:
	for i in range(_apart.size() - 1, -1, -1):
		var a := _apart[i][0] as RigidBody3D
		var b := _apart[i][1] as RigidBody3D
		if not is_instance_valid(a) or not is_instance_valid(b):
			_apart.remove_at(i)
			continue
		var deep := _overlap_depth(a, b)
		if deep < -TOUCH_SLACK or deep > float(_apart[i][2]) + TOUCH_SINK:
			a.remove_collision_exception_with(b)
			_apart.remove_at(i)


## How deep two parts' capsules are in each other (m; negative: the gap between them).
func _overlap_depth(a: RigidBody3D, b: RigidBody3D) -> float:
	var best := -INF
	for ca in a.get_children():
		if not (ca is CollisionShape3D and (ca as CollisionShape3D).shape is CapsuleShape3D):
			continue
		for cb in b.get_children():
			if not (cb is CollisionShape3D and (cb as CollisionShape3D).shape is CapsuleShape3D):
				continue
			var sa := (ca as CollisionShape3D).shape as CapsuleShape3D
			var sb := (cb as CollisionShape3D).shape as CapsuleShape3D
			var xa := a.global_transform * (ca as CollisionShape3D).transform
			var xb := b.global_transform * (cb as CollisionShape3D).transform
			var ha := sa.height * 0.5 - sa.radius
			var hb := sb.height * 0.5 - sb.radius
			var pts := Geometry3D.get_closest_points_between_segments(xa * Vector3(0, -ha, 0), xa * Vector3(0, ha, 0),
					xb * Vector3(0, -hb, 0), xb * Vector3(0, hb, 0))
			best = maxf(best, sa.radius + sb.radius - pts[0].distance_to(pts[1]))
	return best


## Muscle tone as he goes: each joint is held toward the pose he went limp in, the hold fading
## away over TONE_FADE seconds, so he crumples and topples rather than folding flat at the knees
## like a puppet with its strings cut (experiments/physics_lab, fault 1). Stiffness per joint in
## N*m/rad at full tone, about what holds that joint's share of him up; a man still conscious
## keeps more of it a little longer. Tunable in TONE.
const TONE := {
	&"abdomen": 130.0, &"chest": 110.0, &"neck": 60.0, &"head": 30.0,
	&"upper_arm": 30.0, &"forearm": 15.0, &"hand": 3.0,
	&"thigh": 160.0, &"shin": 100.0, &"foot": 60.0,
}
const TONE_START := 0.55
const TONE_START_CONSCIOUS := 0.7
const TONE_FADE := 0.35
const TONE_FADE_CONSCIOUS := 0.6
## Killed outright (a ball through the brain): his tone goes in this long.
const TONE_FADE_DEAD := 0.15
## ... and for that moment the leg he stands on holds this many times harder: a man's weight on a
## near-straight leg is carried down the bones, not by the muscle, so the planted leg props him up
## for an instant and a runner pitches forward over it. Without it, killed running, his knees
## folded on the first tick: he dropped into a kneel and slid on it (experiments/physics_lab,
## group J, 2026-10-16).
const TONE_STANCE := 6.0
## A foot this much higher than the other is off the ground: he's on one leg (a walk's swing foot
## clears it by 2-3 cm).
const SINGLE_SUPPORT := 0.015
## His knees' share of their tone when a stumble ends in his legs going (they buckle first).
const LEGS_GONE := 0.3
const TONE_UNTIL := 1.5
## Damping: seconds' worth of the stiffness, on the joint's relative spin.
const TONE_DAMP := 0.06
const TOUCH_SLACK := 0.01
## Sunk this far into each other as he goes, a pair is left out (Jolt would throw them apart) ...
const TOUCH_DEEP := 0.015
## ... until it's sunk this much further.
const TOUCH_SINK := 0.02
## The most of a part's inertia a step's tone may act on (explicit springs go unstable past ~1).
const TONE_STEP_SHARE := 0.25


## How hard the pair is to turn against each other about `axis` through the joint at `joint`
## (kg*m^2): each part's inertia about that axis through the joint (its own about its centre, plus
## its mass times its centre's distance from the axis squared), the two in series. 0 until the
## physics knows them (or with no axis). Taken about each part's own centre, as it once was, a
## thigh read an eighth of what swinging it at the hip is: the cap held the hips to a fifth of
## their tone and, with the parts weighed as a man's, he folded double.
func _tone_inertia(a: RigidBody3D, b: RigidBody3D, axis: Vector3, joint: Vector3) -> float:
	if axis.length_squared() < 0.5:
		return 0.0
	var inv := 0.0
	for rb in [a, b]:
		var st := PhysicsServer3D.body_get_direct_state((rb as RigidBody3D).get_rid())
		if st == null or st.inverse_mass <= 0.0:
			return 0.0
		var i_com := 1.0 / maxf(axis.dot(st.inverse_inertia_tensor * axis), 1e-9)
		var arm := (st.transform.origin + st.center_of_mass - joint).cross(axis)
		inv += 1.0 / (i_com + arm.length_squared() / st.inverse_mass)
	return 1.0 / inv if inv > 0.0 else 0.0

var _tone: Array = []  ## [child, parent, rest rotation (child in parent), stiffness, joint (in child)]
var _tone_t := 0.0
var _tone_start := 0.0
var _tone_fade := 1.0

## How his tone lets go (experiments/physics_lab `tone`, issue #442; Sean, 2026-10-27: "I don't want
## people flying around but I don't want every death to be a drop dead rag doll"). "": all of him at
## once, TONE_FADE (the game's). &"fade": a region at a time, each holding a moment and then going
## over its own time, in a dying man's order: his legs first (he buckles and goes down onto a knee),
## his trunk and neck after (he folds as he goes), his arms last. No more force than before: the
## same stiffness for longer, toward the pose he went in. &"dying": the fade, and what he still does
## as he goes (`_start_dying`). The game's was `dying` for a build (2668) and is "" again (Sean,
## 2026-10-28, on the videos: "I like the before more - the bodies tended to move a bit more and fall
## into shit and down stairs": the fade folds him where he stands). The lab's `--tone=` tries them.
const TONE_GAME := &""
static var tone_style := TONE_GAME
## Each region's [hold from, hold to, fade from, fade to] (s): drawn per man (his own seed), the
## hold at full TONE_START, then a smooth fall to nothing over the fade.
const TONE_REGIONS := {
	&"legs": [0.02, 0.08, 0.3, 0.5],
	&"trunk": [0.15, 0.3, 0.6, 1.0],
	&"neck": [0.2, 0.35, 0.7, 1.1],
	&"arms": [0.3, 0.5, 0.9, 1.4],
}
## One leg gives before the other by this much (s, drawn): he goes onto one knee and over that
## side, not down into an even squat (experiments/physics_lab/results/2026-10-21_faint: the judges'
## shared fault was "every joint at once, both legs alike").
const TONE_LEG_LAG := [0.15, 0.35]
## ... and the first one buckles: its knee and hip pulled this far into a bend (degrees, the poses'
## axes, as FAVOUR_LEG) as it goes, the other's this share of it. A standing man's knees are near
## straight and carry him on the bone: let go evenly, he stood like a post for half a second and
## then sank into a squat (the faint's judges: "a controlled crouch, not legs giving way").
const TONE_BUCKLE := {&"thigh": Vector3(18, 0, 0), &"shin": Vector3(-40, 0, 0)}
const TONE_BUCKLE_OTHER := 0.35
## Now and then (this share of men) his trunk goes before his legs: he folds at the waist first.
const TONE_TRUNK_FIRST := 0.2
## Each man's stiffness, this much either side of TONE's.
const TONE_SPREAD := 0.15
## Killed outright, every region's times are this share (he still doesn't drop like a sack); awake,
## this many times longer (he fights it).
const TONE_DEAD_SCALE := 0.45
const TONE_CONSCIOUS_SCALE := 1.3
## The leg he stands on as a post (TONE_STANCE): only for this instant, smoothly, whatever the style.
const TONE_POST_FADE := 0.35
var _tone_when: Array = []  ## per _tone entry: Vector2(hold, fade) (s) under &"fade"
var _tone_index := {}  ## segment -> its _tone entry
var _tone_buckle := {}  ## _tone entry -> the buckle laid on its target (TONE_BUCKLE)
var _tone_until := TONE_UNTIL


func _start_tone(bodies: Dictionary, conscious: bool, joint_at: Dictionary) -> void:
	_tone.clear()
	_tone_t = 0.0
	var dead := not physiology.alive
	# Killed outright he keeps his tone for an instant too (muscle doesn't go slack the moment the
	# brain does). Dead, or alive on one foot, the leg he stands on holds like a post for it:
	# TONE_STANCE (see there).
	_tone_start = TONE_START if dead else (TONE_START_CONSCIOUS if conscious else TONE_START)
	_tone_fade = TONE_FADE_DEAD if dead else (TONE_FADE_CONSCIOUS if conscious else TONE_FADE)
	if _tone_start <= 0.0:
		return
	var stance := _stance_side(bodies)
	# The column: dead, or on one foot (walking, running: the other's lifted, even a couple of
	# centimetres; standing, both legs share him).
	var column := dead
	if bodies.has(&"foot_l") and bodies.has(&"foot_r"):
		column = column or absf((bodies[&"foot_l"] as Node3D).global_position.y - (bodies[&"foot_r"] as Node3D).global_position.y) > SINGLE_SUPPORT
	# At the end of a stumble his legs are what gave: they fold first.
	column = column and not _legs_gone
	_tone_when.clear()
	_tone_index.clear()
	_tone_buckle.clear()
	_tone_until = TONE_UNTIL
	var when := _tone_regions(dead, conscious) if tone_style in [&"fade", &"dying"] else {}
	for sid: StringName in bodies:
		var parent: StringName = anatomy.segments[sid].parent
		if parent == &"":
			continue
		var child := bodies[sid] as RigidBody3D
		var up := bodies[parent] as RigidBody3D
		var rest := (up.global_basis.orthonormalized().inverse() * child.global_basis.orthonormalized()).get_rotation_quaternion()
		var key := StringName(String(sid).trim_suffix("_r").trim_suffix("_l"))
		var k := float(TONE.get(key, 30.0))
		var post := column and String(sid).ends_with(stance) and (key == &"shin" or key == &"thigh")
		if post:
			k *= TONE_STANCE
		elif _legs_gone and key == &"shin":
			k *= LEGS_GONE
		_tone_index[sid] = _tone.size()
		_tone.append([child, up, rest, k * float(when.get(&"stiff", 1.0)), child.global_transform.affine_inverse() * (joint_at[sid] as Vector3)])
		if not when.is_empty():
			if not post and not column and not _legs_gone and TONE_BUCKLE.has(key):
				var d: Vector3 = TONE_BUCKLE[key] * (1.0 if String(sid).ends_with(String(when[&"first"])) else TONE_BUCKLE_OTHER)
				var last: Array = _tone[-1]
				var q := Basis.from_euler(d * (PI / 180.0)).get_rotation_quaternion()
				last[2] = q * (last[2] as Quaternion)
				_tone_buckle[_tone.size() - 1] = q
			var w: Vector2 = Vector2(0.0, TONE_POST_FADE) if post else when.get(sid, when.get(_tone_region(key), Vector2(0.0, TONE_FADE)))
			_tone_when.append(w)
			_tone_until = maxf(_tone_until, w.x + w.y)


static func _tone_region(key: StringName) -> StringName:
	match key:
		&"thigh", &"shin", &"foot":
			return &"legs"
		&"abdomen", &"chest":
			return &"trunk"
		&"neck", &"head":
			return &"neck"
	return &"arms"


## This man's way of letting go (&"fade"): each region's Vector2(hold, fade) drawn from his own seed
## (the same man goes the same way every time; nothing else's draws move), each leg its own, and
## "stiff" his share of TONE.
func _tone_regions(dead: bool, conscious: bool) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["tone", rng_seed])
	var scale := TONE_DEAD_SCALE if dead else (TONE_CONSCIOUS_SCALE if conscious else 1.0)
	var out := {&"stiff": r.randf_range(1.0 - TONE_SPREAD, 1.0 + TONE_SPREAD)}
	for region: StringName in TONE_REGIONS:
		var t: Array = TONE_REGIONS[region]
		out[region] = Vector2(r.randf_range(t[0], t[1]), r.randf_range(t[2], t[3])) * scale
	if r.randf() < TONE_TRUNK_FIRST:
		var legs: Vector2 = out[&"legs"]
		out[&"legs"] = out[&"trunk"]
		out[&"trunk"] = legs
	# One leg first: which, and by how much.
	var first := "_r" if r.randf() < 0.5 else "_l"
	out[&"first"] = first
	var lag := r.randf_range(TONE_LEG_LAG[0], TONE_LEG_LAG[1]) * scale
	var legs_now: Vector2 = out[&"legs"]
	if _legs_gone:
		# At the end of a stumble his legs are what gave: both go now, at once.
		legs_now = Vector2(0.0, legs_now.y / scale)
		lag = 0.0
	for side in ["_r", "_l"]:
		var w := legs_now if side == first else legs_now + Vector2(lag, 0.0)
		for part in ["thigh", "shin", "foot"]:
			out[StringName(part + side)] = w
	return out


## Hit and going down alive: his muscles pull him round the wound for the moment they still hold
## (the tone's target, not a push: they're his own forces, so he's no faster for it). A ball in the
## belly or chest doubles him over and bends him toward it; one in the back arches him away from
## it; a leg hit gives way under him. Dead, he does none of it. Degrees from the pose he went down
## in (the poses' sign: forward is -x, his left +z).
const HUNCH := {&"abdomen": Vector3(-22, 0, 10), &"chest": Vector3(-18, 0, 8), &"neck": Vector3(-10, 0, 0),
		&"head": Vector3(-8, 0, 0)}
const HUNCH_BACK := {&"abdomen": Vector3(6, 0, 8), &"chest": Vector3(5, 0, 6), &"neck": Vector3(4, 0, 0),
		&"head": Vector3(6, 0, 0)}


func _hunch(seg: StringName, at: Vector3, dir: Vector3) -> void:
	if _tone.is_empty() or not physiology.alive:
		return
	_dying_wound(seg, at)
	var s := String(seg)
	if s.begins_with("thigh") or s.begins_with("shin"):
		var side := s.right(2)
		for j: Array in _tone:
			var sid := String((j[0] as Node).get_meta(&"segment", &""))
			if sid == "thigh" + side or sid == "shin" + side:
				j[3] = 0.0
		_shot_leg_first(side)
		return
	if not seg in [&"chest", &"abdomen", &"pelvis"]:
		return
	# Toward the wound's side: + bends him to his left (the sign of the poses' z).
	var chest := parts[&"chest"] as Node3D
	var left := -signf((at - chest.global_position).dot(chest.global_basis.x))
	# From behind: the ball going the way he faces (his front is -z).
	var shape: Dictionary = HUNCH_BACK if dir.dot(-chest.global_basis.z) > 0.3 else HUNCH
	for j: Array in _tone:
		var sid: StringName = (j[0] as Node).get_meta(&"segment", &"")
		if not shape.has(sid):
			continue
		var d: Vector3 = shape[sid]
		var bend := Basis.from_euler(Vector3(deg_to_rad(d.x), 0.0, deg_to_rad(d.z * left)))
		j[2] = bend.get_rotation_quaternion() * (j[2] as Quaternion)


## The fade's legs (`_start_tone`), when a leg is shot: that one is the leg that goes, so the other
## loses its buckle and holds the longer of the two legs' times.
func _shot_leg_first(side: String) -> void:
	if _tone_when.size() != _tone.size():
		return
	var other := "_l" if side == "_r" else "_r"
	var later := Vector2.ZERO
	for part in ["thigh", "shin", "foot"]:
		for sd in [side, other]:
			var i: int = _tone_index.get(StringName(part + sd), -1)
			if i >= 0:
				var w: Vector2 = _tone_when[i]
				if w.x + w.y > later.x + later.y:
					later = w
	for part in ["thigh", "shin", "foot"]:
		var i: int = _tone_index.get(StringName(part + other), -1)
		if i < 0:
			continue
		if _tone_buckle.has(i):
			var j: Array = _tone[i]
			j[2] = (_tone_buckle[i] as Quaternion).inverse() * (j[2] as Quaternion)
			_tone_buckle.erase(i)
		_tone_when[i] = later


## Awake and going over with nothing hurting him (his chair gone from under him, a shove): his arms
## go out and his chin tucks in, for the moment his muscles still answer him (Sean, 2026-10-22; the
## chair's blind critic: "a man taken by surprise would flail, grab the seat, tuck his chin"). The
## protective reactions of a fall: thrown backwards, the arms fling forward and out (the
## counterbalance) and the chin tucks to spare the back of the head; pitched forward, the arms reach
## ahead to take the ground and the head comes up. Tone targets, as `_hunch`: the pose his joints
## are pulled toward, held BRACE_TONE times harder and fading over BRACE_FADE, not a push. Degrees
## as the poses' (forward is -x for the trunk and neck, +x for an arm; + z takes his right arm out).
const BRACE_BACK := {&"upper_arm": Vector3(55, 0, 60), &"forearm": Vector3(25, 0, 0),
		&"neck": Vector3(-25, 0, 0), &"head": Vector3(-15, 0, 0)}
const BRACE_FRONT := {&"upper_arm": Vector3(80, 0, 18), &"forearm": Vector3(15, 0, 0),
		&"neck": Vector3(15, 0, 0), &"head": Vector3(10, 0, 0)}
## ... and his trunk curls a little toward his knees as he goes back (degrees added to its pose).
const BRACE_CURL := {&"abdomen": Vector3(-8, 0, 0), &"chest": Vector3(-8, 0, 0)}
const BRACE_TONE := 2.5
const BRACE_FADE := 0.9
## He reads which way he's going this soon after he loses his footing (s), or as soon after that
## as his chest is moving this fast (m/s), giving up after BRACE_WAIT.
const BRACE_AFTER := 0.05
const BRACE_SPEED := 0.15
const BRACE_WAIT := 0.4
var _brace_t := -1.0
var _brace_k := BRACE_TONE  ## this brace's hold (thrown out cold: less, `_thrown`)
var _brace_fade := BRACE_FADE  ## ... and how long it holds (thrown: his time in the air too)
var _brace_tuck := false  ## thrown: his knees come up too (THROWN_TUCK)


## Brace for the fall he's starting (call as or after he goes limp; asleep, dead or already down,
## nothing).
func brace() -> void:
	if not limp or not physiology.alive or not physiology.is_conscious():
		return
	# Not hurt past knowing it: he'll get up again once he's still (`get_up`). (Before the tone's
	# looked at: knocked down again as he was getting up, his joints have none yet, and he lay
	# there for good: Earl in his chair's pieces, #834.)
	rise_ok = true
	if _tone.is_empty():
		return
	_brace_t = 0.0
	_brace_k = BRACE_TONE
	_brace_fade = BRACE_FADE
	_brace_tuck = false


func _step_brace(delta: float) -> void:
	if _brace_t < 0.0:
		return
	_brace_t += delta
	var chest := parts.get(&"chest") as RigidBody3D
	if chest == null or not is_instance_valid(chest) or _tone.is_empty():
		_brace_t = -1.0
		return
	var v := chest.linear_velocity
	v.y = 0.0
	if _brace_t < BRACE_AFTER or (v.length() < BRACE_SPEED and _brace_t < BRACE_WAIT):
		return
	_brace_t = -1.0
	# Which way he's going, against the way his chest faces (its front is -z).
	var front := -chest.global_basis.z
	front.y = 0.0
	var back := v.length() < BRACE_SPEED or v.dot(front) <= 0.0
	var shape: Dictionary = BRACE_BACK if back else BRACE_FRONT
	for j: Array in _tone:
		var sid := String((j[0] as Node).get_meta(&"segment", &""))
		var key := StringName(sid.trim_suffix("_r").trim_suffix("_l"))
		var d: Vector3
		if shape.has(key):
			d = shape[key]
			if sid.ends_with("_l"):
				d.z = -d.z
			var q := Basis.from_euler(d * (PI / 180.0)).get_rotation_quaternion()
			if key == &"upper_arm":
				# The arm swung to where those angles point it, by the shortest turn from hanging
				# down: two Euler angles together also twist it about its own length (51 degrees on
				# the left, past its 40: the lab's twist_past_limit).
				q = Quaternion(Vector3.DOWN, q * Vector3.DOWN)
			j[2] = q
		elif back and BRACE_CURL.has(key):
			d = BRACE_CURL[key]
			j[2] = Basis.from_euler(d * (PI / 180.0)).get_rotation_quaternion() * (j[2] as Quaternion)
		elif _brace_tuck and THROWN_TUCK.has(key):
			d = THROWN_TUCK[key]
			j[2] = Basis.from_euler(d * (PI / 180.0)).get_rotation_quaternion() * (j[2] as Quaternion)
		else:
			continue
		j[3] = float(j[3]) * _brace_k
		if j.size() < 6:
			j.append(_brace_fade)


# --- Going down (tone_style &"dying") -----------------------------------------------------------

## What a man still does while his tone goes (issue #442): the hand he held a wound with stays on
## it (or a free one goes to a fresh hole in his trunk), a free hand goes out to a rail, table, bar
## or wall within his reach, and his arms come up in front of him before his chest or face meets
## the ground. Small, not a performance, and his own: the hand drawn toward its place with the same
## pull back on him (nothing from outside), as strong as that arm's tone still is and none once
## it's gone. Dead, none of it; out cold, only the arms, weaker.
const DYING_REACH := 0.75  ## m from his shoulder: a rail, table or wall this near he puts a hand to
const DYING_ABOVE := 0.45  ## m over his feet: lower than this it's the floor, nothing to hold
const DYING_HAND_K := 80.0  ## N/m: the hand's pull toward its place
const DYING_HAND_MAX := 20.0  ## N: the most an arm pulls with as he goes
const DYING_HAND_DAMP := 10.0  ## N per m/s of the hand's speed against the place
const DYING_FIND := 0.2  ## s before a hand goes to a fresh wound (he's only just found it)
const DYING_GRAB_AT := 0.1  ## s before a hand goes out to something beside him
const DYING_LET_GO := 0.05  ## m past his arm's length from it, he lets it go
const DYING_ARM_HOLD := 1.4  ## an arm on a wound or a rail goes this many times slower
## His arms come up in front of him (BRACE_FRONT's arms) as he pitches forward: his chest facing at
## least this far down, coming down this fast (m/s), this near the ground (m); held again at this
## many times their tone for DYING_ARMS_FOR s, then fading over DYING_ARMS_FADE.
const DYING_FACE_DOWN := 0.3
const DYING_FALL_SPEED := 0.6
const DYING_ARMS_NEAR := 0.9
const DYING_ARMS_TONE := 1.2
const DYING_ARMS_OUT_COLD := 0.6  ## ... this share of it, unconscious
const DYING_ARMS_FOR := 0.15
const DYING_ARMS_FADE := 0.35
var _dying := {}  ## side -> {seg (&"" for the world), at (in the part, or world), n, from, wound, pressed}
var _dying_on := false  ## he's going down under &"fade", alive
var _dying_arms := true  ## his arms have come forward this fall (or won't)
var _dying_t := 0.0


func _start_dying(holding: Dictionary, joint_at: Dictionary) -> void:
	_end_dying()
	_dying_t = 0.0
	if tone_style != &"dying" or _tone_when.size() != _tone.size() or _tone.is_empty() or not physiology.alive:
		return
	_dying_on = true
	_dying_arms = false
	if not holding.is_empty() and parts.has(holding.seg):
		_dying_hand(String(holding.side), holding.seg, holding.at, 0.0, holding.wound)
	if not physiology.is_conscious():
		return
	# Something beside him to put a hand to: the nearest of the world, not the floor, to a shoulder.
	var space := World.space(self)
	if space == null:
		return
	var feet := INF
	for f in [&"foot_l", &"foot_r"]:
		if parts.has(f):
			feet = minf(feet, (parts[f] as Node3D).global_position.y)
	var ball := SphereShape3D.new()
	ball.radius = DYING_REACH
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = Layers.WORLD
	var best := INF
	var pick := ""
	var at := Vector3.ZERO
	for side in ["r", "l"]:
		var sh := StringName("upper_arm_" + side)
		if _dying.has(side) or not joint_at.has(sh) or not _hand_free(side):
			continue
		var shoulder: Vector3 = joint_at[sh]
		q.transform = Transform3D(Basis.IDENTITY, shoulder)
		Prof.count(&"q_body")
		var info := space.get_rest_info(q)
		if info.is_empty():
			continue
		var p: Vector3 = info.point
		var d := p.distance_to(shoulder)
		if p.y - feet < DYING_ABOVE or d >= best:
			continue
		best = d
		pick = side
		at = p + (shoulder - p).normalized() * 0.05  # the palm's own thickness off it
	if pick != "":
		_dying_hand(pick, &"", at, DYING_GRAB_AT, {})


## A ball in his trunk as he goes down (`_hunch`): a free hand finds the hole.
func _dying_wound(seg: StringName, at: Vector3) -> void:
	if not _dying_on or not physiology.is_conscious():
		return
	if not seg in [&"chest", &"abdomen", &"pelvis", &"neck"] or not parts.has(seg):
		return
	for side: String in _dying:
		if not (_dying[side].wound as Dictionary).is_empty():
			return  # he's holding one already
	var local := (parts[seg] as Node3D).global_transform.affine_inverse() * at
	if _skin_normal(seg, local).z > 0.3:
		return  # in his back: out of his reach
	var side := _grab_hand(seg, local)
	if _dying.has(side):
		var other := "l" if side == "r" else "r"
		side = other if not _dying.has(other) and _hand_free(other) else ""
	if side == "":
		return
	var w: Dictionary = wounds.back() if not wounds.is_empty() and wounds.back().segment == seg else {}
	_dying_hand(side, seg, local, DYING_FIND, w)


func _dying_hand(side: String, seg: StringName, at: Vector3, from: float, wound: Dictionary) -> void:
	_drop_dying(side)
	var n := _skin_normal(seg, at) if seg != &"" else Vector3.ZERO
	_dying[side] = {"seg": seg, "at": at, "n": n, "from": from, "wound": wound, "pressed": false}
	# That arm holds on longer than the other.
	for part in ["upper_arm_", "forearm_", "hand_"]:
		var i: int = _tone_index.get(StringName(part + side), -1)
		if i >= 0:
			var w: Vector2 = _tone_when[i]
			_tone_when[i] = Vector2(w.x, w.y * DYING_ARM_HOLD)
			_tone_until = maxf(_tone_until, w.x + w.y * DYING_ARM_HOLD)


func _drop_dying(side: String) -> void:
	if not _dying.has(side):
		return
	var d: Dictionary = _dying[side]
	if d.pressed:
		_hand_press(d.wound, false)
	_dying.erase(side)


func _end_dying() -> void:
	for side: String in _dying.keys():
		_drop_dying(side)
	_dying_arms = true
	_dying_on = false


## How much of its tone the joint above `sid` has left (0..1 of what it started with).
func _tone_left(sid: StringName) -> float:
	var i: int = _tone_index.get(sid, -1)
	if i < 0 or i >= _tone_when.size() or _tone.is_empty():
		return 0.0
	var w: Vector2 = _tone_when[i]
	return 1.0 - smoothstep(w.x, w.x + w.y, _tone_t)


func _step_dying(delta: float) -> void:
	if not _dying_on:
		return
	if _tone.is_empty():
		_end_dying()
		return
	_dying_t += delta
	for side: String in _dying.keys():
		var d: Dictionary = _dying[side]
		var hand := parts.get(StringName("hand_" + side)) as RigidBody3D
		var left := _tone_left(StringName("upper_arm_" + side))
		var on := parts.get(d.seg if d.seg != &"" else &"chest") as RigidBody3D
		if hand == null or on == null or not is_instance_valid(hand) or not is_instance_valid(on) or left <= 0.0 \
				or physiology.severed_segments.has(StringName("hand_" + side)):
			_drop_dying(side)
			continue
		if _dying_t < float(d.from):
			continue
		var target: Vector3 = d.at
		var back_at := (parts.get(StringName("upper_arm_" + side), on) as Node3D).global_position
		if d.seg == &"" and back_at.distance_to(target) > _arm_length(side) + DYING_LET_GO:
			# He's gone past it: the hand comes away rather than hold his arm up after it (the blind
			# judge: "both arms raised straight like a mannequin, one stays sticking up").
			_drop_dying(side)
			continue
		var v_rel := hand.linear_velocity
		if d.seg != &"":
			target = on.global_transform * ((d.at as Vector3) + (d.n as Vector3) * GRAB_OFF_SKIN)
			back_at = target
			v_rel -= on.linear_velocity + on.angular_velocity.cross(target - on.global_position)
		var f := ((target - hand.global_position) * DYING_HAND_K - v_rel * DYING_HAND_DAMP).limit_length(DYING_HAND_MAX) * left
		hand.apply_central_force(f)
		on.apply_force(-f, back_at - on.global_position)
		var there := hand.global_position.distance_to(target) < 0.1
		if not (d.wound as Dictionary).is_empty() and there != bool(d.pressed):
			d.pressed = there
			_hand_press(d.wound, there)
	if _dying_arms or _dying_t < 0.1 or not physiology.alive:
		_dying_arms = _dying_arms or not physiology.alive
		return
	var chest := parts.get(&"chest") as RigidBody3D
	if chest == null or not is_instance_valid(chest) or chest.linear_velocity.y > -DYING_FALL_SPEED \
			or (-chest.global_basis.z).y > -DYING_FACE_DOWN:
		return
	if chest.global_position.y - _ground_y(chest.global_position) > DYING_ARMS_NEAR:
		return
	_dying_arms = true
	# His arms up in front of him to take it: BRACE_FRONT's arms, held again for a moment.
	var mult := DYING_ARMS_TONE if physiology.is_conscious() else DYING_ARMS_TONE * DYING_ARMS_OUT_COLD
	for side in ["_r", "_l"]:
		if _dying.has(side.right(1)):
			continue  # that hand's busy
		for key: StringName in [&"upper_arm", &"forearm"]:
			var i: int = _tone_index.get(StringName(String(key) + side), -1)
			if i < 0:
				continue
			var j: Array = _tone[i]
			var e: Vector3 = BRACE_FRONT[key]
			if side == "_l":
				e.z = -e.z
			var q := Basis.from_euler(e * (PI / 180.0)).get_rotation_quaternion()
			if key == &"upper_arm":
				q = Quaternion(Vector3.DOWN, q * Vector3.DOWN)  # (as `_step_brace`: no twist)
			j[2] = q
			j[3] = float(j[3]) * mult
			_tone_when[i] = Vector2(_tone_t + DYING_ARMS_FOR, DYING_ARMS_FADE)
			_tone_until = maxf(_tone_until, _tone_t + DYING_ARMS_FOR + DYING_ARMS_FADE)


func _step_tone(delta: float) -> void:
	if _tone.is_empty():
		return
	_tone_t += delta
	if _tone_t > _tone_until:
		_tone.clear()
		_tone_when.clear()
		return
	var share := _tone_start * exp(-_tone_t / _tone_fade)
	var regions := _tone_when.size() == _tone.size()
	for i in _tone.size():
		var j: Array = _tone[i]
		# A braced joint (`brace`) holds on longer than the rest of him.
		var held := share
		if j.size() >= 6:
			held = _tone_start * exp(-_tone_t / float(j[5]))
		elif regions:
			var w: Vector2 = _tone_when[i]
			held = _tone_start * (1.0 - smoothstep(w.x, w.x + w.y, _tone_t))
			if held <= 0.0:
				continue  # this joint's let go: no spring left on it
		var child := j[0] as RigidBody3D
		var up := j[1] as RigidBody3D
		if not is_instance_valid(child) or not is_instance_valid(up) 				or physiology.severed_segments.has(child.get_meta(&"segment", &"")):
			continue
		var pb := up.global_basis.orthonormalized()
		var now := (pb.inverse() * child.global_basis.orthonormalized()).get_rotation_quaternion()
		var err := (j[2] as Quaternion) * now.inverse()
		if err.w < 0.0:
			err = -err
		var angle := err.get_angle()
		var axis := pb * err.get_axis() if angle > 1e-5 else Vector3.ZERO
		# Stiffness and damping held under what one physics step can take for the lighter of the two
		# parts (a hand's or the neck's inertia is tiny: uncapped, they spun 45 degrees a tick).
		var rel_w := child.angular_velocity - up.angular_velocity
		var at: Vector3 = child.global_transform * (j[4] as Vector3)
		var k := minf(j[3] * held, TONE_STEP_SHARE * _tone_inertia(child, up, axis, at) / (delta * delta))
		var c := minf(k * TONE_DAMP, TONE_STEP_SHARE * _tone_inertia(child, up, rel_w.normalized(), at) / delta)
		if is_nan(k) or is_nan(c):
			continue
		var torque := axis * angle * k - rel_w * c
		child.apply_torque(torque)
		up.apply_torque(-torque)


# --- Blasts ------------------------------------------------------------------------------------

const LIMBS := [["hand", "forearm", "upper_arm"], ["foot", "shin", "thigh"]]


## Caught by a charge of `kg` TNT going off at `at`: the pressure at each part of him (reflected
## off the side turned to it, less behind a wall), then ears, lungs and head, burns in the fireball, parts torn open, limbs torn off at
## the joint, and thrown down by the blast wind.
func take_blast(at: Vector3, kg: float, _held := false) -> Dictionary:
	wake()  # touched: ticks next tick, at rest or far off (#1486)
	var bt := Blast.t()
	var kpa := {}
	var exclude: Array[RID] = []
	for sid: StringName in parts:
		exclude.append((parts[sid] as CollisionObject3D).get_rid())
	if _blocker and is_instance_valid(_blocker):
		exclude.append(_blocker.get_rid())
	var chest: Vector3 = (parts[&"chest"] as Node3D).global_position
	var shield := Blast.shielding(get_parent() as Node3D, at, chest, exclude)
	for sid: StringName in parts:
		var part := parts[sid] as Node3D
		if part == null or not is_instance_valid(part) or physiology.severed_segments.has(sid):
			continue
		# The side of the part turned to it takes the reflected pressure (#220).
		kpa[sid] = Blast.reflected_kpa(Blast.overpressure_kpa(kg, _distance_to_part(sid, at)) * shield)
	var wind := Blast.overpressure_kpa(kg, _distance_to_part(&"chest", at)) * shield
	var harm := physiology.blast_injury(kpa.get(&"head", 0.0), kpa.get(&"chest", 0.0), kpa.get(&"head", 0.0), bt, _rng)
	if chest.distance_to(at) < Blast.fireball_radius(kg):
		physiology.burn(bt.burn_in_fireball)
		burn_marks(bt.burn_in_fireball, at)
		harm.append("burnt")
	# Torn open where the pressure was worst.
	for sid: StringName in kpa:
		var p: float = kpa[sid]
		if p > bt.open_kpa:
			var part := parts[sid] as Node3D
			var local := part.global_transform.affine_inverse() * at
			var toward := local.normalized() if local.length() > 0.001 else Vector3.FORWARD
			var skin := toward * float(anatomy.segments[sid].radius)
			open_wound(sid, skin, minf((p - bt.open_kpa) * bt.open_joules_per_kpa, 3000.0), (part.global_position - at).normalized(), &"gore_blast", true)
	# Limbs: the most of each arm and leg the blast can take.
	var torn_off: Array[StringName] = []
	for side in ["r", "l"]:
		for chain: Array in LIMBS:
			var take := &""
			for kind: String in chain:
				var sid := StringName(kind + "_" + side)
				if kpa.get(sid, 0.0) > float(bt.sever_kpa.get(kind, INF)):
					take = sid
			if take != &"":
				torn_off.append(take)
	var dir := (chest - at).normalized()
	var r := maxf(chest.distance_to(at), 0.05)
	var speed := Blast.impulse(kg, r) * shield * 0.7 * bt.throw_factor / maxf(_body_mass(), 1.0)
	# Along the blast's own way out from the charge: no lift added (near the ground the reflected
	# wave runs along it, and a charge lower than his chest already pushes him up and away).
	var push := dir * minf(speed, bt.max_throw)
	# Thrown up and back (issue #596 step 3b; none at blast_lift 0): the arc and his turn in it.
	var throw := _blast_lift(at, kg, chest, dir, shield, bt)
	var lift: Vector3 = throw[1]
	push = (push + lift).limit_length(bt.max_throw)
	var down: bool = wind > bt.knockdown_kpa or push.length() > bt.knockdown_speed or not torn_off.is_empty()
	if down:
		harm.append("thrown off his feet")
		# The blast that throws a man takes his hat: a light thing with a wide brim, it goes faster
		# than he does (experiments/body_lab: it stayed on every man thrown down).
		knock_hat_off(push * 1.5 + Vector3.UP * 1.5)
	if down and not limp:
		go_limp(push)
		if lift.length() > bt.knockdown_speed:
			_thrown(throw[0], lift)
	elif limp:
		for sid: StringName in parts:
			var rb := parts[sid] as RigidBody3D
			if rb:
				rb.linear_velocity += (push - lift) * clampf(kpa.get(sid, 0.0) / maxf(kpa.get(&"chest", 1.0), 1.0), 0.3, 3.0) + lift
		if lift.length() > bt.knockdown_speed:
			_turn_whole(throw[0])
	else:
		_flinch_from(&"chest", chest, dir, speed * 2.0)
	for sid in torn_off:
		sever_limb(sid, _limb_throw(sid, at, kg, shield, bt) - push)
		harm.append("%s torn off" % _place(sid))
	var info := {"person": self, "person_id": person_id, "segment": &"chest", "hits": [], "position": chest,
			"direction": dir, "exit": null, "lodged": false, "kind": &"blast", "harm": harm,
			"kpa": kpa.get(&"chest", 0.0), "knocked_down": down, "lift": lift.length()}
	# Only what it did to him is a wound and a hit: a blast that only rattles him (everyone in its
	# reach, ~18 m for a stick on the ground) leaves none, and his fright is OutlawBrain's own
	# (Events.exploded). Each was logged "hit (chest)" for every townsperson in the street (#488).
	if harm.is_empty():
		return info
	var w := {"segment": &"chest", "entry": Vector3.ZERO, "exit": null, "lodged": false, "hits": [],
			"bleeds": [], "garments": [], "stain": null, "kind": &"blast", "dir": dir, "harm": harm,
			"kpa": kpa.get(&"chest", 0.0)}
	wounds.append(w)
	hit.emit(info)
	Events.body_hit.emit(info)
	return info


## A limb torn off by the blast: the push its own face takes for its weight (a forearm has far more
## face to its weight than a man has), in place of the whole man's push. As take_blast's for him:
## impulse per area x the face turned to it x throw_factor, over the limb's mass.
func _limb_throw(segment: StringName, at: Vector3, kg: float, shield: float, bt: BlastTuning) -> Vector3:
	var area := 0.0
	var mass := 0.0
	var centre := Vector3.ZERO
	for sid: StringName in anatomy.segments_below(segment):
		var part := parts.get(sid) as Node3D
		if part == null:
			continue
		mass += float(part.get_meta(&"mass", 1.0))
		centre += part.global_position * float(part.get_meta(&"mass", 1.0))
		for c: Array in anatomy.segments[sid].capsules:
			var r: float = c[2]
			area += 2.0 * r * (((c[1] as Vector3) - (c[0] as Vector3)).length() + 2.0 * r)
	if mass <= 0.0:
		return Vector3.ZERO
	centre /= mass
	var r := maxf(centre.distance_to(at), 0.05)
	var speed := Blast.impulse(kg, r) * shield * area * bt.throw_factor / mass
	return (centre - at).normalized() * minf(speed, bt.max_throw)


# --- Thrown through the air (issue #596 step 3b) ------------------------------------------------

## A blast close to him throws him up and back in an arc, on top of the real push (Sean's taste:
## BlastTuning.blast_lift, 0 the real push alone). Returns [his turn in the air (rad/s), the lift
## (m/s, the same on all of him)]. Away from the charge along the ground, and up by lift_angle
## when the charge is well under his chest (none up from one over him); straight under him, back
## the way he faces. His turn is drawn from his own seed and where the blast was, on dice of its
## own: the same blast throws him the same way, and nothing else he draws moves.
func _blast_lift(at: Vector3, kg: float, chest: Vector3, dir: Vector3, shield: float, bt: BlastTuning) -> Array:
	if bt.blast_lift <= 0.0:
		return [Vector3.ZERO, Vector3.ZERO]
	var r := maxf(chest.distance_to(at), 0.05)
	var share := Blast.lift_share(kg, r) * shield * bt.blast_lift
	var speed := share * bt.lift_speed
	if speed < 0.05:
		return [Vector3.ZERO, Vector3.ZERO]
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.2:
		var c := parts.get(&"chest") as Node3D
		flat = c.global_basis.z if c else Vector3.BACK  # his back (his front is -z)
		flat.y = 0.0
	flat = flat.normalized() if flat.length() > 1e-4 else Vector3.BACK
	var below := clampf((chest.y - at.y) / r, -1.0, 1.0)
	var up := clampf(0.25 + 1.5 * below, 0.0, 1.0)
	var a := deg_to_rad(bt.lift_angle)
	var way := (flat * cos(a) + Vector3.UP * sin(a) * up).normalized()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(["thrown", rng_seed, Vector3i((at * 1000.0).round())])
	# Head going away from the charge, feet coming up after it: (up x flat) x up = flat.
	var tumble := bt.lift_tumble * minf(share, 1.0) * dice.randf_range(1.0 - bt.lift_tumble_spread, 1.0 + bt.lift_tumble_spread)
	var twist := bt.lift_twist * minf(share, 1.0) * dice.randf_range(-1.0, 1.0)
	return [Vector3.UP.cross(flat) * tumble + Vector3.UP * twist, way * speed]


## Thrown (as he goes limp, `take_blast`): his turn in the air, his arms out and knees up for as
## long as he's flying (an active ragdoll, not a sack: his own tone, `_step_brace`), and his
## landing watched (`_step_thrown`).
const THROWN_TUCK := {&"thigh": Vector3(35, 0, 0), &"shin": Vector3(-55, 0, 0)}
## Out cold or knocked senseless he still stiffens as he goes (the startle of the blast): this
## share of the brace's hold. Sean's taste: a limp sack in the air read as a doll.
const THROWN_OUT_COLD := 0.5
var _thrown_t := -1.0  ## s since he was thrown (-1: not flying)
var _thrown_v := {}  ## RigidBody3D -> its velocity last tick
var _thrown_hit := {}  ## parts already hurt landing


func _thrown(spin: Vector3, lift: Vector3) -> void:
	_turn_whole(spin)
	_thrown_t = 0.0
	_thrown_v.clear()
	_thrown_hit.clear()
	for sid: StringName in parts:
		var rb := parts[sid] as RigidBody3D
		if rb:
			_thrown_v[rb] = rb.linear_velocity
	if not physiology.alive or _tone.is_empty():
		return  # dead, he goes as a dead man does
	# His time in the air, about: up and back down to where he started.
	var flight := clampf(2.0 * maxf(lift.y, 0.0) / 9.8, 0.0, 1.2)
	_brace_t = 0.0
	_brace_k = BRACE_TONE * (1.0 if physiology.is_conscious() else THROWN_OUT_COLD)
	_brace_fade = BRACE_FADE + flight
	_brace_tuck = true
	_tone_until = maxf(_tone_until, BRACE_AFTER + 2.0 * _brace_fade)
	if physiology.is_conscious():
		rise_ok = true  # not hurt past knowing it: he gets up once he's still (`get_up`)


## His whole body turning at `spin` (rad/s) about where his weight is: each part's velocity as a
## rigid body's at that point, so where his weight goes is the throw's alone.
func _turn_whole(spin: Vector3) -> void:
	if spin.length() < 1e-3:
		return
	var com := Vector3.ZERO
	var m := 0.0
	for sid: StringName in parts:
		var rb := parts[sid] as RigidBody3D
		if rb:
			com += rb.global_position * rb.mass
			m += rb.mass
	if m <= 0.0:
		return
	com /= m
	for sid: StringName in parts:
		var rb := parts[sid] as RigidBody3D
		if rb:
			rb.linear_velocity += spin.cross(rb.global_position - com)
			rb.angular_velocity += spin


## While he's flying and landing: a part that stops much harder than gravity would takes the blow
## of it, once (BlastTuning land_*).
func _step_thrown(delta: float) -> void:
	if _thrown_t < 0.0:
		return
	var bt := Blast.t()
	_thrown_t += delta
	if _thrown_t > bt.land_watch:
		_thrown_t = -1.0
		_thrown_v.clear()
		_thrown_hit.clear()
		return
	var g := 9.8 * delta
	for rb: RigidBody3D in _thrown_v.keys():
		if not is_instance_valid(rb):
			_thrown_v.erase(rb)
			continue
		var was: Vector3 = _thrown_v[rb]
		var now := rb.linear_velocity
		_thrown_v[rb] = now
		if _thrown_hit.has(rb) or _thrown_t < 0.1:
			continue
		var dv := ((was + Vector3.DOWN * g) - now).length()
		if dv < bt.land_dv:
			continue
		var joules := 0.5 * rb.mass * dv * dv * bt.land_share
		if joules < 20.0:
			continue
		_thrown_hit[rb] = true
		if physiology.severed_segments.has(rb.get_meta(&"segment", &"")):
			continue  # a limb the blast took: not his to feel
		take_blow(rb, joules, rb.global_position, was.normalized() if was.length() > 0.01 else Vector3.DOWN, rb.mass * dv)


## A fall from height (issue #759; Sean's table on #762; Falls, config/falls.tres): watched while
## his middle comes down faster than a man falling over where he stands; the landing, once a part
## stops hard and his middle was coming down past `min_speed`, lasts `window`, and its energy (his
## weight and that speed, less what he still has after: through a roof he keeps most of it) is
## shared out over the parts that stopped (Falls.share_out) as blows (`take_blow`), with the load
## up his spine from the first parts down (Physiology.axial). Any limp man, whatever put him over
## the edge. How he falls is the ragdoll's own: only the landing's harm is added here.
var _fall_v := {}  ## RigidBody3D -> its velocity last tick, while he's coming down fast
var _fall_t := -1.0  ## s into a landing (-1: none)
var _fall_in := 0.0  ## his middle's speed down as the landing began (m/s)
var _fall_kind := &""
## The parts down first: those that stopped with their undersides within this (m) of the lowest.
const FALL_FIRST_BAND := 0.15
var _fall_top := -INF  ## the height his middle would reach from where it last went slow (m)
var _fall_stop := {}  ## RigidBody3D -> momentum it lost in the landing (N*s)
var _fall_first := {}  ## RigidBody3D -> momentum it lost on the landing's first tick (N*s): down first
## The last landing that counted, for the labs and tests: {kind, speed, joules, harm, blows}.
var last_fall := {}


func _step_fall(delta: float) -> void:
	var pelvis := parts.get(&"pelvis") as RigidBody3D
	if pelvis == null:
		return
	var ft := Falls.t()
	var vy := pelvis.linear_velocity.y
	var down := -vy
	if _fall_t < 0.0 and down < ft.min_speed * 0.8 and not _fall_v.has(pelvis):
		# Not coming down fast: where his fall would start from (the top of his arc going up).
		_fall_top = pelvis.global_position.y + (vy * vy / 19.6 if vy > 0.0 else 0.0)
		return
	var g := Vector3.DOWN * 9.8 * delta
	var was_down := -(_fall_v.get(pelvis, pelvis.linear_velocity) as Vector3).y
	var stopped := {}  ## RigidBody3D -> how much it stopped this tick (m/s)
	for sid: StringName in parts:
		var rb := parts[sid] as RigidBody3D
		if rb == null:
			continue
		var now := rb.linear_velocity
		if _fall_v.has(rb):
			var stop := ((_fall_v[rb] as Vector3) + g - now).length()
			if stop >= ft.land_dv:
				stopped[rb] = stop
				if _fall_t >= 0.0:
					_fall_stop[rb] = float(_fall_stop.get(rb, 0.0)) + rb.mass * stop
		_fall_v[rb] = now
	if _fall_t < 0.0:
		if stopped.is_empty():
			if down < ft.min_speed * 0.8:
				_fall_v.clear()  # slowed without landing hard (slid to a stop): done
			return
		var drop := _fall_top - pelvis.global_position.y
		var fell := sqrt(maxf(2.0 * 9.8 * drop, 0.0)) if drop > 0.0 and drop < 1e4 else 0.0
		# No faster than the drop he's had could make him (and a push's few m/s more): a one-tick
		# jolt of the ragdoll lying where he lay isn't a fall (#778: the sheriff, left on the road).
		var v_in := maxf(minf(was_down, fell + FALL_PUSH_SLACK), fell)
		if v_in < ft.min_speed:
			if down < ft.min_speed * 0.8:
				_fall_v.clear()
			return  # a touch on the way down, too slow to count: still watching
		# The landing begins.
		_fall_t = 0.0
		_fall_in = v_in
		_fall_stop.clear()
		_fall_first.clear()
		var first: Array = []
		var heights := {}
		# Down first: the lowest of those that stopped (the joints pass a stop up the whole chain
		# in the same tick, so at speed every part stops at once; only the ones near the ground hit it).
		var low := INF
		var under := {}
		for rb: RigidBody3D in stopped:
			under[rb] = rb.global_position.y - float(anatomy.segments[rb.get_meta(&"segment", &"pelvis")].radius)
			low = minf(low, under[rb])
		for rb: RigidBody3D in stopped:
			var sid: StringName = rb.get_meta(&"segment", &"")
			_fall_stop[rb] = rb.mass * float(stopped[rb])
			if float(under[rb]) > low + FALL_FIRST_BAND:
				continue
			_fall_first[rb] = rb.mass * float(stopped[rb])
			first.append(sid)
			heights[sid] = rb.global_position.y
		_fall_kind = Falls.landing_kind(first, pelvis.global_position.y, heights)
		return
	_fall_t += delta
	if _fall_t < ft.window:
		return
	# Over: the blows.
	var joules := Falls.hurt_energy(_body_mass(), _fall_in, down, ft) * (ft.feet_soften if _fall_kind == &"feet" else 1.0)
	var blows := Falls.share_out(joules, _fall_stop, _fall_first, ft, _fall_kind)
	var harm: PackedStringArray = []
	var given := {}
	var lead_j := 0.0
	for rb: RigidBody3D in blows:
		var j := float(blows[rb])
		var sid := String(rb.get_meta(&"segment", &""))
		if _fall_first.has(rb) and (sid == "head" or sid == "neck"):
			lead_j += j
		if j < ft.least_blow or not is_instance_valid(rb):
			continue
		if physiology.severed_segments.has(StringName(sid)):
			continue
		given[sid] = snappedf(j, 0.1)
		harm.append_array(take_blow(rb, j, rb.global_position, Vector3.DOWN, rb.mass * _fall_in))
	if _fall_kind == &"feet":
		# Up the legs into the pelvis and the low back.
		var pelvis_j := joules * ft.spine_share
		if pelvis_j >= ft.least_blow:
			given["pelvis_load"] = snappedf(pelvis_j, 0.1)
			harm.append_array(take_blow(pelvis, pelvis_j, pelvis.global_position, Vector3.DOWN, pelvis.mass * _fall_in))
		harm.append_array(physiology.axial(&"spine", pelvis_j, _rng))
	elif _fall_kind == &"head":
		harm.append_array(physiology.axial(&"neck", lead_j * ft.neck_share, _rng))
	var whole := joules / maxf(ft.injury_share, 1e-6)  # (feet first, softened already)
	harm.append_array(physiology.axial(&"aorta", whole, _rng))
	last_fall = {"kind": _fall_kind, "speed": snappedf(_fall_in, 0.01), "out": snappedf(down, 0.01),
			"joules": snappedf(joules, 0.1), "blows": given, "harm": harm, "alive": physiology.alive}
	fell_from.emit(last_fall)
	# The blast's landing watch is done with too: this landing was it.
	_thrown_t = -1.0
	_thrown_v.clear()
	_thrown_hit.clear()
	_fall_t = -1.0
	_fall_v.clear()
	_fall_stop.clear()
	_fall_first.clear()
	# Going on (through a roof): his next fall is from here, at the speed he still has.
	_fall_top = pelvis.global_position.y + down * down / 19.6


func _body_mass() -> float:
	var m := 0.0
	for sid: StringName in parts:
		m += float((parts[sid] as Node).get_meta(&"mass", 5.0))
	return m


## Distance from a point to a body part's skin (nearest capsule surface).
func _distance_to_part(sid: StringName, point: Vector3) -> float:
	var part := parts[sid] as Node3D
	var local := part.global_transform.affine_inverse() * point + anatomy.segment_center(sid)
	var best := INF
	for c: Array in anatomy.segments[sid].capsules:
		var a: Vector3 = c[0]
		var ab: Vector3 = (c[1] as Vector3) - a
		var t := clampf((local - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		best = minf(best, local.distance_to(a + ab * t) - float(c[2]))
	return maxf(best, 0.02)


## Tear a limb off at the joint above `segment` (it and everything below it go): he goes down, the
## joint lets go, the stump opens and bleeds hard, and the limb goes on with `push` (m/s, over
## what the rest of him has: what tore it off gives it).
func sever_limb(segment: StringName, push := Vector3.ZERO) -> void:
	wake()  # touched: ticks next tick, at rest or far off (#1486)
	if physiology.severed_segments.has(segment):
		return
	if not limp:
		go_limp()
	var parent: StringName = anatomy.segments[segment].parent
	var joint := get_node_or_null(NodePath("Joint_%s" % segment)) as Node3D
	var at: Vector3 = joint.global_position if joint else (parts[segment] as Node3D).global_position
	var first := physiology.bleeds.size()
	physiology.sever(segment)
	_stop_skinning_across_joints(segment)
	if joint:
		joint.queue_free()
	for sid in anatomy.segments_below(segment):
		var rb := parts.get(sid) as RigidBody3D
		if rb:
			# Its own push and no more: no spin thrown in (it turns as the joint lets go of it).
			rb.linear_velocity += push
	# The stump and the torn end of the limb.
	var parent_part := parts[parent] as Node3D
	var limb_part := parts[segment] as Node3D
	var stump := open_wound(parent, parent_part.global_transform.affine_inverse() * at, 2200.0, Vector3.ZERO, &"")
	var end := open_wound(segment, limb_part.global_transform.affine_inverse() * at, 2200.0, Vector3.ZERO, &"")
	# The cut faces, across the stump and the torn end of the limb.
	var down := limb_part.global_position - at
	_stump_face(parent, at, down, stump.radius, _stump_look(parent, segment))
	_stump_face(segment, at, -down, end.radius, &"stump_torn" if _spin(Vector3(0.3, 0.0, 0.0) + at) < PI else _stump_look(segment, segment))
	var w := {"segment": parent, "part": segment, "entry": parent_part.global_transform.affine_inverse() * at,
			"exit": null, "lodged": false, "hits": [], "bleeds": range(first, physiology.bleeds.size()),
			"garments": [], "stain": null, "kind": &"severed", "dir": push.normalized()}
	wounds.append(w)
	_add_jet(visuals[parent], w, w.entry, 1.0)
	if get_parent() is Node3D:
		Blood.burst(get_parent(), at, push.normalized(), 16, 3.0)
		Blood.spray(get_parent() as Node3D, at, push.normalized(), 60.0, 8, _rng)
	if segment.begins_with("hand") or segment.begins_with("forearm") or segment.begins_with("upper_arm"):
		if held_gun and String(segment).ends_with("_r"):
			drop_gun()


## Knees and elbows are hinges: a knee only bends back, an elbow only forward, however he falls.
## The limits are measured from how bent the joint is as he goes limp.
const KNEE_BEND := 150.0
const ELBOW_BEND := 150.0


## A foot whose middle is this near the ground under it is down on it (standing, ~5 cm).
const PLANTED_WITHIN := 0.12


func _on_ground(space: PhysicsDirectSpaceState3D, rb: RigidBody3D) -> bool:
	var at := rb.global_position
	Prof.count(&"q_body")
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * PLANTED_WITHIN, Layers.STAND))
	return not hit.is_empty()


## The side he's standing on ("_l" or "_r"): his lower foot.
static func _stance_side(bodies: Dictionary) -> String:
	if not bodies.has(&"foot_l") or not bodies.has(&"foot_r"):
		return "_l"
	return "_r" if (bodies[&"foot_r"] as Node3D).global_position.y < (bodies[&"foot_l"] as Node3D).global_position.y else "_l"


func _hinge(sid: StringName, parent: StringName, bodies: Dictionary, at: Vector3) -> void:
	var j := HingeJoint3D.new()
	j.name = "Joint_%s" % sid
	add_child(j)
	# The hinge turns about its Z: lay that along his right (the parent's X), Y down the limb.
	var right := (bodies[parent] as Node3D).global_basis.x.normalized()
	var down := ((bodies[sid] as Node3D).global_position - at).normalized()
	down = (down - right * down.dot(right)).normalized()
	j.global_transform = Transform3D(Basis(down.cross(right), down, right), at)
	j.node_a = j.get_path_to(bodies[parent])
	j.node_b = j.get_path_to(bodies[sid])
	var now: float = (_pose_now.get(sid, Vector3.ZERO) as Vector3).x
	var lower := 0.0
	var upper := 0.0
	# The hinge's angle runs opposite to the poses' X (measured from where the joint is now).
	if String(sid).begins_with("shin"):
		# A knee bends with -X in the poses: from straight to fully bent.
		lower = now
		upper = KNEE_BEND + now
	else:
		lower = now - ELBOW_BEND
		upper = now
	j.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
	j.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(lower))
	j.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(upper))
	_keep_frame(sid, parent, bodies, j.global_transform, &"hinge", lower, upper)


## Each ragdoll joint's frame in its parent and its child as it was made, and its limits (#1872):
## sid -> {"parent", "a", "b" (the joint's basis in each), "kind" (cone: "lo" its swing span;
## hinge: "lo".."hi" its angle about Z, degrees)}. Measured by `joint_overrun`.
var joint_frames := {}


func _keep_frame(sid: StringName, parent: StringName, bodies: Dictionary, at: Transform3D, kind: StringName, lo: float, hi: float) -> void:
	var pa := (bodies[parent] as Node3D).global_basis.orthonormalized()
	var pb := (bodies[sid] as Node3D).global_basis.orthonormalized()
	joint_frames[sid] = {"parent": parent, "a": pa.inverse() * at.basis.orthonormalized(),
			"b": pb.inverse() * at.basis.orthonormalized(), "kind": kind, "lo": lo, "hi": hi}


## His pose taken at once, rig and all (`set_pose` waits for his next tick, which a man far off or at
## rest may not have soon: laid in a cot, he stood at its foot till then, #1872).
func pose_now(p: StringName) -> void:
	set_pose(p)
	if limp or rising:
		return
	_apply_pose(0.0, true)
	wake()


## Laid down in pose `p` at `xf`, whatever he was doing (#1879: the sheriff, limp on the floor by his cot, spoke his
## last words from under it: posing a limp man does nothing): off the ragdoll, the rise or the stumble first.
func lay_posed(xf: Transform3D, p: StringName) -> void:
	if limp:
		_rebuild_rig()
	elif rising:
		_rig.transform = Transform3D.IDENTITY
	rising = false
	prone = false
	stumbling = 0.0
	global_transform = xf
	pose_now(p)


## His ragdoll laid out straight (#1872): every part where the standing rig has it at rest (legs straight,
## arms by his sides), under `rig` (his feet at its origin, his head along its +Y, his front its -Z), at
## rest. A man let down off a shoulder: laid as he hung, folded double at the hips with his trunk down
## your back, the fold lay on its side and settled as a knot (Sean's play, 2026-12-10), every joint at
## its limit and nothing to unfold him. The rest pose is inside every joint's limits as made.
func lay_straight(rig: Transform3D) -> void:
	if not limp:
		return
	for sid: StringName in parts:
		var rb := parts[sid] as RigidBody3D
		if rb == null:
			continue
		rb.global_transform = rig * Transform3D(Basis.IDENTITY, anatomy.segment_center(sid))
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.sleeping = false
	_still_from.clear()


## How far (degrees) each of his ragdoll's joints is past its limit now: a cone's swing (the angle
## between the joint's X axis held by the parent and by the child) over its span, a hinge's angle
## about its Z outside its range. Only the joints past it (by more than `over`). Limp men only.
func joint_overrun(over := 0.0) -> Dictionary:
	var out := {}
	for sid: StringName in joint_frames:
		var f: Dictionary = joint_frames[sid]
		var pa := parts.get(f.parent) as Node3D
		var pb := parts.get(sid) as Node3D
		if pa == null or pb == null:
			continue
		var fa: Basis = pa.global_basis.orthonormalized() * (f.a as Basis)
		var fb: Basis = pb.global_basis.orthonormalized() * (f.b as Basis)
		var past := 0.0
		if f.kind == &"cone":
			past = rad_to_deg(fa.x.angle_to(fb.x)) - float(f.lo)
		else:
			var ang := rad_to_deg(fb.y.signed_angle_to(fa.y, fa.z))  # (Jolt's hinge angle: the child about the parent's Z)
			past = maxf(float(f.lo) - ang, ang - float(f.hi))
		if past > over:
			out[sid] = snappedf(past, 0.1)
	return out


# --- Openings: bad wounds show what's inside --------------------------------------------------

## A torn opening this big shows at the first; energy piles up where hits land close together.
const OPEN_MIN_RADIUS := 0.018
const OPEN_PER_SQRT_JOULE := 0.0013
const OPEN_MERGE := 0.06
## An opening with this much energy in it has destroyed the region: the bone in it is smashed and
## thrown out as fragments (point-blank buckshot, a blast; a single ball never gets there).
const DESTROY_ENERGY := 1000.0
const MAX_FRAGMENTS := 40
## Below this, buckshot is a pellet (the ball of a .45 is 16.5 g).
const PELLET_MASS := 0.006
## Pellet wounds this close share one blood stream.
const PELLET_JET_MERGE := 0.07

var _fragments := 0


func _use_wound_materials() -> void:
	for sid: StringName in visuals:
		for mi: MeshInstance3D in (visuals[sid] as Node3D).find_children("*", "MeshInstance3D", true, false):
			if mi.layers == Layers.VIS_BODY and mi.material_override is StandardMaterial3D:
				mi.material_override = BodyInterior.skin_material(mi.material_override as StandardMaterial3D)


func _on_settings_changed() -> void:
	for sid: StringName in openings:
		_apply_openings(sid)


## Tear the body open at a point (segment-centred rest space) with `energy` joules of damage:
## bullets dumping their energy, a blast, point-blank buckshot. Close hits add up; past
## DESTROY_ENERGY the region is destroyed and the bone in it flies out along `dir` (world).
## `look` is the painted torn edge laid round it once it opens (`_gore_edge`), none for a stump's.
func open_wound(segment: StringName, at: Vector3, energy: float, dir := Vector3.ZERO, look := &"gore_crater", soon := false) -> Dictionary:
	wake()  # touched: ticks next tick, at rest or far off (#1486)
	var list: Array = openings.get_or_add(segment, [])
	var o: Dictionary = {}
	for existing: Dictionary in list:
		if (existing.at as Vector3).distance_to(at) < OPEN_MERGE:
			o = existing
			break
	if o.is_empty():
		o = {"at": at, "energy": 0.0, "radius": 0.0}
		list.append(o)
	var old_at: Vector3 = o.at
	var old_radius: float = o.radius if o.get("destroyed", false) else 0.0
	var total: float = o.energy + energy
	o.at = (o.at as Vector3).lerp(at, energy / maxf(total, 0.001))
	o.energy = total
	var cap: float = float(anatomy.segments[segment].radius) * 1.2
	o.radius = minf(OPEN_PER_SQRT_JOULE * sqrt(total), cap)
	if o.radius >= OPEN_MIN_RADIUS:
		if soon:
			_apply_openings_soon(segment)
		else:
			_apply_openings(segment)
		_gore_edge(segment, o, look)
	if total >= DESTROY_ENERGY:
		o.destroyed = true
		_smash_bone(segment, o.at, o.radius, old_at, old_radius, dir)
	return o


## The bone that was inside a destroyed opening and isn't now: broken in the anatomy, and thrown
## out as fragments (rigid pieces that stay where they land).
func _smash_bone(segment: StringName, at: Vector3, radius: float, old_at: Vector3, old_radius: float, dir: Vector3) -> void:
	var center := anatomy.segment_center(segment)
	var gone: Array[Vector3] = []
	for st: Dictionary in anatomy.by_segment.get(segment, []):
		if st.kind != &"bone":
			continue
		var pts := BodyInterior.bone_points(st)
		var hit := false
		for p: Vector3 in pts:
			var local := p - center
			if local.distance_to(at) < radius:
				hit = true
				if old_radius <= 0.0 or local.distance_to(old_at) >= old_radius:
					gone.append(local)
		if hit and not physiology.broken.has(st.id):
			physiology.break_bone(st.id)
	var part: Node3D = parts.get(segment)
	var world := get_parent() as Node3D
	if part == null or world == null or gone.is_empty():
		return
	var fly := dir.normalized() if dir.length() > 0.01 else -part.global_basis.z
	var every := maxi(1, gone.size() / 8)
	for i in range(0, gone.size(), every):
		if _fragments >= MAX_FRAGMENTS:
			break
		_fragments += 1
		var from: Vector3 = part.global_transform * gone[i]
		var out := (from - part.global_transform * at).normalized()
		var v := fly * _rng.randf_range(1.5, 5.0) + out * _rng.randf_range(0.5, 2.5) + Vector3.UP * _rng.randf_range(0.0, 1.5)
		ImpactEffects.bone_fragment(world, from, v, _rng)


## The same, from a world point on one of the body's parts.
func open_wound_at(collider: Node3D, point: Vector3, energy: float) -> Dictionary:
	var seg: StringName = collider.get_meta(&"segment", &"") if collider else &""
	if seg == &"":
		seg = segment_at(point)
	var part: Node3D = parts[seg]
	return open_wound(seg, part.global_transform.affine_inverse() * point, energy)


## The painted torn edge round an opening (tools/textures/paint_blood.py "gore", by Gemini): a
## shotgun's crater, a burst exit, a blast's peppering. Laid on the skin and clothes round the hole
## (the insides show in the hole itself) and grown with it. None with reduced gore.
const UPRIGHT_LOOKS := [&"ear_torn", &"nose_gone", &"jaw_gone"]


func _gore_edge(segment: StringName, o: Dictionary, look: StringName) -> void:
	if look == &"" or Settings.reduced_gore:
		return
	var vis: Node3D = visuals.get(segment)
	if vis == null:
		return
	var d: Decal = o.get("gore")
	if d == null or not is_instance_valid(d):
		d = _decal(vis, segment, o.at, 0.05, PixelArt.blood(String(look), 61, true, 32))
		d.name = "Gore"
		o.gore = d
		if UPRIGHT_LOOKS.has(look):
			# A face's wound painted the right way up: its top toward the top of his head.
			var n := d.basis.y.normalized()
			var z := Vector3.DOWN - n * Vector3.DOWN.dot(n)
			if z.length() > 0.2:
				z = z.normalized()
				d.basis = Basis(n.cross(z), n, z)
		else:
			# Turned about the hole by where it is, so two of the same look don't match (not from
			# his dice: a look mustn't change how a fight goes).
			d.basis = d.basis * Basis(Vector3.UP, _spin(o.at))
	d.position = o.at
	var side: float = o.radius * GORE_EDGE
	d.size = Vector3(side, 0.08, side)


## How often a ball carries cloth into him: staying in him, and going through (the way out takes
## some of it with it).
## How close a shot leaves burnt powder round its hole (m), and how close is a contact shot whose
## gas tears the hole open in a star (DiMaio).
const POWDER_RANGE := 0.9
const CONTACT_RANGE := 0.05
const SCORCH_RANGE := 0.3
const FESTER_CLEAN_CHANCE := 0.3
const CLOTH_IN_LODGED := 0.7
const CLOTH_IN_THROUGH := 0.35


## A roll (0..1) from where a wound is and what it's for (`salt`): the same wound, the same roll,
## and not from his dice (a wound's look and what it carried mustn't change how a fight goes).
func _chance(p: Vector3, salt: int) -> float:
	return float(posmod(hash([p.snapped(Vector3.ONE * 0.0005), salt, rng_seed]), 10007)) / 10007.0


## An angle (0..TAU) from a point, for turning a painted mark: the same point, the same turn.
static func _spin(p: Vector3) -> float:
	return float(posmod(hash(p.snapped(Vector3.ONE * 0.001)), 10007)) / 10007.0 * TAU


## How wide a wound's painted edge is, in opening radii (the painted wound's own hole is about a
## third of its picture: it falls in the opening, where there's no skin to take it).
const GORE_EDGE := 3.0


## Which painted section a limb shows where it's cut through (the bones in it: Gray's Anatomy).
static func _stump_look(sid: StringName, severed: StringName) -> StringName:
	var s := String(sid)
	if s.begins_with("forearm") or s.begins_with("shin") or s.begins_with("hand") or s.begins_with("foot"):
		return &"stump_pair"
	if s.begins_with("thigh"):
		return &"stump_leg"
	if s.begins_with("upper_arm"):
		return &"stump_arm"
	# The trunk's side of a whole arm or leg off: the limb's top in section.
	return &"stump_leg" if String(severed).begins_with("thigh") else &"stump_arm"


## A painted cut face across a limb where it was torn through (tools/textures/paint_blood.py
## "stumps", by Gemini): a disc at the plane where the opening leaves the skin, as wide as the limb
## there, facing out along `out` (world). The bone and muscle that stand proud of it are the insides
## (BodyInterior). With reduced gore, the plain opening.
func _stump_face(segment: StringName, at: Vector3, out: Vector3, opening: float, look: StringName) -> void:
	if Settings.reduced_gore or out.length() < 0.001:
		return
	var vis: Node3D = visuals.get(segment)
	var part := parts.get(segment) as Node3D
	if vis == null or part == null:
		return
	var local := part.global_transform.affine_inverse() * at
	var axis := (part.global_basis.inverse() * out).normalized()
	# The limb's radius at the cut: the nearest of its capsules.
	var r := 0.04
	var best := INF
	var p := local + anatomy.segment_center(segment)
	for c: Array in anatomy.segments[segment].capsules:
		var a: Vector3 = c[0]
		var ab: Vector3 = (c[1] as Vector3) - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var off := p.distance_to(a + ab * t) - float(c[2])
		if off < best:
			best = off
			r = float(c[2])
	var mi := MeshInstance3D.new()
	mi.name = "StumpFace"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * r * 2.0 * STUMP_FACE_FILL
	mi.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_texture = PixelArt.blood(String(look), 67, true, 32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.3  # wet
	mi.material_override = m
	mi.layers = Layers.VIS_BODY
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The quad faces its +Z: along the limb, out of the cut; turned at random about it.
	var b := _along(axis)
	mi.basis = Basis(b.z, b.x, b.y) * Basis(Vector3.BACK, _spin(local))
	var back := sqrt(maxf(opening * opening - r * r, 0.0))
	mi.position = local - axis * back
	vis.add_child(mi)


## How much of its square a painted section fills (its picture is cropped with a little margin).
const STUMP_FACE_FILL := 1.0


func is_open(segment: StringName) -> bool:
	for o: Dictionary in openings.get(segment, []):
		if o.radius >= OPEN_MIN_RADIUS:
			return true
	return false


## Its insides built and shown a few ticks on (a blast's: what the charge tore open is in his
## wounds now; the meshes of it, ~8 ms a man, aren't on the stick's own frame: #538, round 5).
func _apply_openings_soon(segment: StringName) -> void:
	if not is_inside_tree():
		_apply_openings(segment)
		return
	if _openings_soon.is_empty():
		get_tree().create_timer(OPENINGS_AFTER, true, true).timeout.connect(_apply_openings_now)
	_openings_soon[segment] = true


func _apply_openings_now() -> void:
	var due := _openings_soon.keys()
	_openings_soon.clear()
	for sid: StringName in due:
		_apply_openings(sid)


var _openings_soon := {}  # segment -> true: its insides to build (`_apply_openings_soon`)
const OPENINGS_AFTER := 0.04


func _apply_openings(segment: StringName) -> void:
	var vis: Node3D = visuals.get(segment)
	if vis == null:
		return
	var list: Array[Vector4] = []
	for o: Dictionary in openings.get(segment, []):
		if o.radius >= OPEN_MIN_RADIUS:
			var at: Vector3 = o.at
			list.append(Vector4(at.x, at.y, at.z, o.radius))
	if list.is_empty():
		return
	if vis.get_node_or_null(^"Inside") == null:
		BodyInterior.build(segment, vis, anatomy)
	BodyInterior.apply(vis, list, Settings.reduced_gore)
	# The generated skin and clothes: openings are already in the part's rest space.
	_unmerge()
	var arr := PackedVector4Array(list)
	while arr.size() < BodyInterior.MAX_OPENINGS:
		arr.append(Vector4.ZERO)
	for mi: MeshInstance3D in segment_pieces.get(segment, []):
		var m := mi.material_override as ShaderMaterial
		m.set_shader_parameter(&"wound_count", mini(list.size(), BodyInterior.MAX_OPENINGS))
		m.set_shader_parameter(&"wounds", arr)
		m.set_shader_parameter(&"reduced_gore", Settings.reduced_gore)


# --- X-ray (debug, F10) -------------------------------------------------------------------------

const XRAY_COLOURS := {
	&"bone": Color(0.95, 0.92, 0.8, 0.95), &"finger": Color(0.95, 0.92, 0.8, 0.95),
	&"artery": Color(0.95, 0.12, 0.1, 0.95), &"vein": Color(0.25, 0.38, 0.95, 0.95),
	&"organ": Color(0.9, 0.5, 0.6, 0.75), &"muscle": Color(0.7, 0.25, 0.22, 0.2),
	&"nerve": Color(1.0, 0.9, 0.25, 0.95),
}
const XRAY_ORDER := {&"muscle": 0, &"organ": 1, &"bone": 2, &"finger": 2, &"vein": 3, &"artery": 3, &"nerve": 4}

## Everyone new comes in with X-ray on if it's on.
static var xray_all := false
static var _xray_mats := {}


## See through the skin and clothes to the anatomy: bones, arteries (red), veins (blue), organs,
## muscles (faint), nerves (yellow). Anything damaged shows orange; each ball's track is a line.
func set_xray(on: bool) -> void:
	xray = on
	for mi: MeshInstance3D in skin_meshes.values() + _merged.values():
		mi.transparency = 0.88 if on else 0.0
	for sid: StringName in visuals:
		var vis: Node3D = visuals[sid]
		var old := vis.get_node_or_null(^"XRay")
		if old:
			old.free()
		for mi in vis.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).transparency = 0.88 if on else 0.0
		if held_gun:
			for mi in held_gun.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).transparency = 0.0
		if not on:
			continue
		var root := Node3D.new()
		root.name = "XRay"
		vis.add_child(root)
		var center := anatomy.segment_center(sid)
		for st: Dictionary in anatomy.by_segment.get(sid, []):
			if st.kind == &"finger" and physiology.lost_fingers.has(st.id):
				continue
			var damaged: bool = physiology.broken.has(st.id) or physiology.cut.has(st.id) \
					or physiology.torn.has(st.id) or physiology.muscle_damage.has(st.id)
			var shell: bool = st.get(&"shell", 0.0) > 0.0
			var colour: Color = XRAY_COLOURS.get(st.kind, Color.WHITE)
			if shell:
				colour.a = 0.22
			if damaged:
				colour = Color(1.0, 0.6, 0.05, 0.3 if shell else 0.95)
			var mi := MeshInstance3D.new()
			var length: float = ((st.b as Vector3) - (st.a as Vector3)).length()
			if length < 0.001:
				var sm := SphereMesh.new()
				sm.radius = st.radius
				sm.height = st.radius * 2.0
				sm.radial_segments = 10
				sm.rings = 5
				mi.mesh = sm
			else:
				var cm := CapsuleMesh.new()
				cm.radius = st.radius
				cm.height = length + st.radius * 2.0
				cm.radial_segments = 8
				cm.rings = 1
				mi.mesh = cm
				mi.basis = _along((st.b as Vector3) - (st.a as Vector3))
			mi.position = ((st.a as Vector3) + (st.b as Vector3)) * 0.5 - center
			mi.material_override = _xray_material(colour, int(XRAY_ORDER.get(st.kind, 1)) + (5 if damaged else 0))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		for w in wounds:
			if w.segment != sid:
				continue
			var end: Variant = w.exit if w.exit != null else w.stop
			if end == null:
				continue
			var a: Vector3 = w.entry
			var b: Vector3 = end
			var line := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.003
			cyl.bottom_radius = 0.003
			cyl.height = maxf(a.distance_to(b), 0.005)
			cyl.radial_segments = 4
			line.mesh = cyl
			line.basis = _along(b - a)
			line.position = (a + b) * 0.5
			line.material_override = _xray_material(Color(1.0, 1.0, 0.4, 1.0), 12)
			root.add_child(line)


static func _xray_material(colour: Color, order: int) -> StandardMaterial3D:
	var key := "%s/%d" % [colour.to_html(), order]
	if not _xray_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = colour
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true
		m.render_priority = order
		_xray_mats[key] = m
	return _xray_mats[key]


# --- Saving and describing ---------------------------------------------------------------------

func describe_wounds() -> PackedStringArray:
	var out: PackedStringArray = []
	var groups := {}  # [kind, segment] -> [wounds]
	for w in wounds:
		var kind: StringName = w.get("kind", &"bullet")
		if _small_wound(kind):
			groups.get_or_add([kind, w.segment], []).append(w)
			continue
		if kind == &"severed":
			out.append("%s: torn off at the joint, the stump bleeding" % _place(w.get("part", w.segment)))
			continue
		if kind == &"blast":
			if not (w.harm as PackedStringArray).is_empty():
				out.append("blast: %s" % ", ".join(w.harm))
			continue
		out.append("%s: %s" % [_place(w.segment), _describe_one(w)])
	# Buckshot and splinters: one line per part, however many.
	for key: Array in groups:
		var list: Array = groups[key]
		var seg: StringName = key[1]
		var lodged := list.filter(func(w: Dictionary) -> bool: return w.lodged).size()
		var what: PackedStringArray = []
		for w: Dictionary in list:
			for x in _hit_words(w):
				if not what.has(x):
					what.append(x)
		var how := ""
		if key[0] == &"pellet":
			how = "buckshot, %d pellet%s" % [list.size(), "s" if list.size() > 1 else ""]
		elif key[0] == &"gravel":
			how = "gravel and grit from a blast, %d" % list.size()
		else:
			how = "blast splinters, %d" % list.size()
		if lodged > 0:
			how += ", %d still in" % lodged
		out.append("%s: %s%s" % [_place(seg), how, (" — " + ", ".join(what)) if not what.is_empty() else ""])
	for seg: StringName in openings:
		for o: Dictionary in openings[seg]:
			if o.get("destroyed", false):
				out.append("%s: torn wide open, the bone smashed" % _place(seg))
				break
	return out


func _place(seg: StringName) -> String:
	return String(seg).replace("_r", " (right)").replace("_l", " (left)").replace("_", " ")


func _describe_one(w: Dictionary) -> String:
	var what := _hit_words(w)
	var how := "through and through" if not w.lodged else "no exit, ball still in"
	match w.get("kind", &"bullet"):
		&"graze":
			how = "a graze, a bloody furrow"
		&"cut":
			how = "glass cut" + (", a shard still in it" if w.get("embedded", false) else "")
		&"stab":
			how = "a stab wound, narrow and deep"
		&"slash":
			how = "a knife cut, gaping"
		&"splinter":
			how = "a splinter" + (", still in him" if w.lodged else "")
		&"amputated":
			how = "the %s taken off by the doctor, the stump sewn" % _place(w.get("part", w.segment))
	if w.get("powder", false):
		how += ", powder-burnt (fired close)"
	return "%s%s" % [how, (" — " + ", ".join(what)) if not what.is_empty() else ""]


func _hit_words(w: Dictionary) -> PackedStringArray:
	var what: PackedStringArray = []
	for h: Dictionary in w.hits:
		match h.effect:
			&"broken":
				what.append("%s broken" % String(h.id).get_slice("_", 0))
			&"stopped":
				what.append("ball lodged against the %s" % String(h.id).get_slice("_", 0))
			&"cut":
				what.append("%s artery cut" % String(h.id).get_slice("_", 0))
			&"torn":
				what.append("%s torn" % String(h.id).get_slice("_", 0))
			&"severed":
				var part := String(h.id).get_slice("_", 0)
				what.append(("%s off" if part in ["ear", "nose"] else "%s finger off") % part)
	if w.get("cloth", &"") != &"":
		what.append("a plug of his %s carried in" % String(w.cloth))
	return what


func to_dict() -> Dictionary:
	var ws := []
	for w in wounds:
		ws.append({"segment": w.segment, "entry": w.entry, "exit": w.exit, "lodged": w.lodged,
				"hits": w.hits, "bleeds": w.bleeds, "garments": w.garments,
				"kind": w.get("kind", &"bullet"), "embedded": w.get("embedded", false),
				"part": w.get("part", &""), "harm": w.get("harm", PackedStringArray()),
				"cloth": w.get("cloth", &""), "flattened": w.get("flattened", false),
				"healed": w.get("healed", false), "age": w.get("age", 0.0)})
	var gs := {}
	for g in garments:
		gs[g.id] = g.holes.duplicate(true)
	var ops := {}
	for sid: StringName in openings:
		ops[String(sid)] = (openings[sid] as Array).map(func(o: Dictionary) -> Dictionary:
			return {"at": [o.at.x, o.at.y, o.at.z], "energy": o.energy, "radius": o.radius})
	return {"person_id": person_id, "tick_index": tick_index, "physiology": physiology.to_dict(), "wounds": ws, "openings": ops,
			"garment_holes": gs, "limp": limp, "gun_dropped": has_gun and held_gun == null}


# --- Saved (SaveGame, #1138) -------------------------------------------------------------------

## A value with nothing of the scene in it (a wound's decals, a node): what a save can keep.
static func plain(v: Variant) -> Variant:
	# (By type, not `is`: a node since freed, a body the undertaker took, is still an Object here,
	# and `is` on one is an error.)
	if typeof(v) == TYPE_OBJECT:
		return null
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			if typeof(k) != TYPE_OBJECT and typeof(v[k]) != TYPE_OBJECT:
				out[k] = plain(v[k])
		return out
	if v is Array:
		var out := []
		for x: Variant in v:
			if typeof(x) != TYPE_OBJECT:
				out.append(plain(x))
		return out
	return v


## What a save keeps of him: his body's state, each wound whole (what paints it as well as what it
## did), where he stands or, limp, how each part of him lies; and what he's made of, so a dead man
## no roster makes again can still lie where he fell (`made`).
func save_dict() -> Dictionary:
	var ws := []
	for w in wounds:
		var c: Dictionary = plain(w)
		c.erase("stain")
		c.erase("marks")
		ws.append(c)
	var gs := {}
	for g in garments:
		gs[g.id] = g.holes.duplicate(true)
	var lie := {}
	if limp:
		for sid: StringName in parts:
			if is_instance_valid(parts[sid]):
				lie[sid] = (parts[sid] as Node3D).global_transform
	# Which of his parts are let through each other as he lies (`_keep_apart`), and how deep.
	var apart := []
	for pair: Array in _apart:
		if is_instance_valid(pair[0]) and is_instance_valid(pair[1]):
			apart.append([(pair[0] as Node).get_meta(&"segment"), (pair[1] as Node).get_meta(&"segment"), pair[2]])
	return {"person_id": person_id, "physiology": physiology.to_dict(), "wounds": ws, "openings": plain(openings), "apart": apart,
			"garment_holes": gs, "limp": limp, "gun_dropped": has_gun and held_gun == null,
			"at": global_transform, "lie": lie, "pose": pose, "prone": prone,
			"gun_at": dropped_gun.global_transform if dropped_gun != null and is_instance_valid(dropped_gun) else null,
			"made": {"name": String(name), "body_model": body_model, "rng_seed": rng_seed, "has_gun": has_gun,
				"skin_tone": skin_tone, "shirt_color": shirt_color, "vest_color": vest_color, "coat_color": coat_color,
				"trousers_color": trousers_color, "hat_color": hat_color, "bandana_color": bandana_color,
				"masked": masked, "use_paint": use_paint, "total_mass": total_mass}}


## A man as his roster or `made_from` makes him, not yet in the world: a save's dead with no one
## else to make them.
static func made_from(d: Dictionary) -> HumanBody:
	var man := HumanBody.new()
	man.person_id = d.person_id
	var made: Dictionary = d.get("made", {})
	for k: String in made:
		man.set(k, made[k])
	return man


## A save's man put back on him as made (in the world, unhurt): where he was, his body's state, his
## wounds on him again (painted, opened, bound; no blood thrown, nothing heard, no death told: he
## was dead already), and, limp, lying as he lay.
func load_dict(d: Dictionary) -> void:
	_restoring = true
	_load(d)
	_restoring = false


## True while a save's being put on him (`load_dict`).
var _restoring := false


func _load(d: Dictionary) -> void:
	global_transform = d.at
	physiology.from_dict(d.physiology)
	_was_alive = physiology.alive
	for g in garments:
		if d.garment_holes.has(g.id):
			g.holes = (d.garment_holes[g.id] as Array).duplicate(true)
	openings = (d.openings as Dictionary).duplicate(true)
	for sid: StringName in openings:
		_apply_openings(sid)
	wounds.clear()
	for saved: Dictionary in d.wounds:
		var w := saved.duplicate(true)
		w["stain"] = null
		wounds.append(w)
		# (A blast's wound is never painted as it's made (take_blast): painted here it came back with a stop and a
		# stain it never had: #1325, men by the store when test_save_game's charge went off.)
		if w.get("kind", &"") in [&"severed", &"amputated", &"blast"] or w.get("entry") == null or not w.has("dir") or not visuals.has(w.segment):
			continue
		if not w.has("stop"):
			w["stop"] = null
		_paint_wound(w)
	if d.gun_dropped and held_gun != null:
		drop_gun()
		if d.get("gun_at") != null and dropped_gun != null:
			dropped_gun.global_transform = d.gun_at  # (where it fell, not under his hand as he's made)
			dropped_gun.sleeping = true
		elif dropped_gun != null:
			dropped_gun.queue_free()  # (picked up or lost since)
			dropped_gun = null
	if d.limp:
		# Posed as he lay before he's let go: a ragdoll's joints take their limits from the pose he
		# goes limp in, and let go standing, an arm lying bent was pushed to where a standing man's
		# elbow allows (his hand lifted off the boards as you loaded).
		_pose_as(d.lie)
		go_limp()
		_tone.clear()  # (no last moment of muscle holding him as he stood: he's lain here a while)
		_lie_as(d.lie)
		# The same pairs of his parts let through each other as when he was saved, no others
		# (worked out afresh, a forearm he lay propped on was let through and he sank onto it).
		for pair: Array in _apart:
			(pair[0] as RigidBody3D).remove_collision_exception_with(pair[1])
		_apart.clear()
		for pair: Array in d.get("apart", []):
			var pa := parts.get(pair[0]) as RigidBody3D
			var pb := parts.get(pair[1]) as RigidBody3D
			if pa and pb:
				pa.add_collision_exception_with(pb)
				_apart.append([pa, pb, pair[2]])
		# (Going limp wakes him and hands on what he was doing: laid again a frame on, asleep.)
		_lie_again(d.lie)
	elif d.prone:
		go_prone()
	elif pose != d.pose:
		set_pose(d.pose)
	# Limbs off: the joint let go, the cut faces drawn (the limb lies where its parts were saved; a
	# doctor's amputation has none).
	for w in wounds:
		var seg: StringName = w.get("part", &"")
		if not w.get("kind", &"") in [&"severed", &"amputated"] or not anatomy.segments.has(seg):
			continue
		var parent: StringName = w.segment
		var at: Vector3 = (parts[parent] as Node3D).global_transform * (w.entry as Vector3)
		var down := (parts[seg] as Node3D).global_position - at
		_stop_skinning_across_joints(seg)
		var joint := get_node_or_null(NodePath("Joint_%s" % seg))
		if joint:
			joint.queue_free()
		var r := float(anatomy.segments[seg].radius) * 1.2
		if w.kind == &"amputated":
			for sid in anatomy.segments_below(seg):
				var rb := parts.get(sid) as Node3D
				if rb:
					rb.visible = false
					if rb is CollisionObject3D:
						(rb as CollisionObject3D).collision_layer = 0
						(rb as CollisionObject3D).collision_mask = 0
					for mi in segment_pieces.get(sid, []):
						(mi as MeshInstance3D).visible = false
			_stump_face(parent, at, down, r, &"stump_sewn")
		else:
			_stump_face(parent, at, down, r, _stump_look(parent, seg))
			_stump_face(seg, at, -down, r, _stump_look(seg, seg))
	# What was bound on him: the belt above, the bandage, the splint.
	var bound := {}
	for b: Dictionary in physiology.bleeds:
		var how := &"tourniquet" if b.get("tourniquet", false) else (&"pressure" if b.get("bandaged", false) else &"")
		if how != &"" and not bound.has([how, b.segment]):
			bound[[how, b.segment]] = true
			_bind_wound(how, b.segment)


## Every part of him where a save had it, still and asleep.
func _lie_as(lie: Dictionary) -> void:
	for sid: StringName in lie:
		var rb := parts.get(sid) as RigidBody3D
		if rb and is_instance_valid(rb):
			rb.global_transform = lie[sid]
			rb.linear_velocity = Vector3.ZERO
			rb.angular_velocity = Vector3.ZERO
			rb.sleeping = true


## The standing rig put in the pose a save's man lay in (each joint's angle as he lay; `_rise` reads
## the same off a ragdoll to get him up).
func _pose_as(lie: Dictionary) -> void:
	_pose_unlive()
	if limp or not lie.has(&"pelvis") or _rig == null:
		return
	_rig.global_transform = (lie[&"pelvis"] as Transform3D).orthonormalized() * Transform3D(Basis(), -anatomy.segment_center(&"pelvis"))
	for sid: StringName in anatomy.segment_order():
		var parent: StringName = anatomy.segments[sid].parent
		if parent == &"" or not lie.has(sid) or not lie.has(parent) or not pivots.has(sid):
			continue
		var rel := (lie[parent] as Transform3D).basis.orthonormalized().inverse() * (lie[sid] as Transform3D).basis.orthonormalized()
		(pivots[sid] as Node3D).basis = rel
		var deg := rel.get_euler() * (180.0 / PI)
		# A knee's or an elbow's bend is the angle between the two bones as they lie (its hinge's
		# limits are counted from it; off an Euler angle a knee was free to fold backwards and he
		# sank on it): a knee bends with -X, an elbow with +X.
		var hinge := String(sid).begins_with("shin") or String(sid).begins_with("forearm")
		if hinge and not anatomy.segments[sid].capsules.is_empty() and not anatomy.segments[parent].capsules.is_empty():
			var pc: Array = anatomy.segments[parent].capsules[0]
			var cc: Array = anatomy.segments[sid].capsules[0]
			var p_rest := ((pc[1] as Vector3) - (pc[0] as Vector3)).normalized()
			var c_rest := ((cc[1] as Vector3) - (cc[0] as Vector3)).normalized()
			var bend := rad_to_deg(((lie[parent] as Transform3D).basis.orthonormalized() * p_rest).angle_to((lie[sid] as Transform3D).basis.orthonormalized() * c_rest)) \
					- rad_to_deg(p_rest.angle_to(c_rest))
			deg.x = -clampf(bend, 0.0, KNEE_BEND) if String(sid).begins_with("shin") else clampf(bend, 0.0, ELBOW_BEND)
		_pose_now[sid] = deg


## The ragdoll's bodies are in the physics world a step after they're made, awake: laid again once
## they are, and asleep this time, so nothing of him moves till something touches him.
func _lie_again(lie: Dictionary) -> void:
	await get_tree().physics_frame
	if not is_inside_tree() or not limp:
		return
	_lie_as(lie)
	# (Moving a body wakes it at the next step, whatever it was told: put to sleep once more, unmoved.)
	for i in 2:
		await get_tree().physics_frame
		if not is_inside_tree() or not limp:
			return
		for sid: StringName in lie:
			var rb := parts.get(sid) as RigidBody3D
			if rb and is_instance_valid(rb):
				rb.linear_velocity = Vector3.ZERO
				rb.angular_velocity = Vector3.ZERO
				rb.sleeping = true
