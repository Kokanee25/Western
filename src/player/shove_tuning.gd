class_name ShoveTuning
extends Resource
## The player's shove and kick (PlayerShove; issue #479): one key, a tap a two-handed shove, held
## and let go a front kick. What each gives a man is an inelastic knock (the two meet and move on
## together, as KitProp.take_blow has it): the part of you behind the hands or the boot (its
## effective mass, a share of you) at its speed, into him; p = m M / (m + M) * v, his speed after
## p / M, and HumanBody.take_push decides from that (down past what he can catch with a step).
## Nothing is scaled up for the look of it.
##
## Sources (numbers from abstracts; the papers' hosts are outside the cloud session's network):
## - A front kick's foot at up to 10.4 +/- 0.8 m/s (taekwon-do athletes, front snap kick); a push
##   kick drives the hips through and lands slower and longer (Vagner et al. 2021, Arch Budo 17:
##   impulse and impact time grow with core training).
## - Effective mass of a kick: turning kick ~20% of the body's mass, side kick ~73% (Applied
##   Sciences, 2024); the push kick, hips driven in behind a straight leg, sits between: 0.35.
## - Against a fixed force plate a soldier's front kick is 154 N*s (cadets, Sports 2024, 12:205)
##   to 360 N*s (boots vs barefoot, 2018); a free man moves off the boot, so he gets less: ~145.
## - Pushing: CCOHS (after Eastman Kodak's tables) puts a standing whole-body push at 225 N to
##   keep up; a shove is a short hard one, ~280 N over ~0.2 s by these numbers (55 N*s).

## Your weight (kg), with the gun belt and boots.
@export var mass := 80.0

@export_group("Shove")
## How far the hands reach from your middle (m), and how high they land (above your feet).
@export var shove_reach := 0.75
@export var shove_height := 1.3
## The hands' speed at him (m/s: arms thrown out and a lean into it) and the share of you behind
## them; one hand (the other on a gun) puts this share of two behind it.
@export var shove_speed := 3.0
@export var shove_mass_share := 0.3
@export var shove_one_hand := 0.6
## The move: the hands land this far into it (s), and it's over at the end.
@export var shove_hit_at := 0.12
@export var shove_time := 0.35

@export_group("Kick")
## How far the boot reaches from your middle (m), and how high it lands on a standing man.
@export var kick_reach := 1.0
@export var kick_height := 1.0
## The boot's speed at him (m/s) and the share of you behind it.
@export var kick_speed := 7.0
@export var kick_mass_share := 0.35
## The kick's beat (#1882; Sean, 2026-12-11: "weight behind the kick, not a leg that flies out in
## front of you"): the knee comes up and you lean back (`kick_windup` s), then drive into it, the boot
## landing at `kick_hit_at`; the leg's back down at kick_time; then you're off balance a moment (s),
## moving at kick_pace of your speed, and can't kick again for `kick_again` s. A kick into a front
## kick's time: ~0.2-0.3 s chamber, ~0.1 s extension (taekwon-do front kick timings, Pieter & Pieter).
## #1914 (Sean's brief): wind-up 0.28, contact 0.365, done 0.82 (a readable chamber, an explosive drive).
## #1954 (Sean, 2026-12-15, on the film's slow-motion takes: "maybe the kick just needs to be slowed down"):
## the beat slowed to read as they did: a long, heavy chamber (0.4), a drive of 0.13 s (the boot still at
## its kick_speed as it lands: its energy is the same), done at 1.08.
@export var kick_windup := 0.4
@export var kick_hit_at := 0.53
@export var kick_time := 1.08
## The leg's beat (#1914): drawn up to `kick_chamber_thigh` degrees (the knee into the bottom of your view),
## driven out on an accelerating curve (out = x^`kick_drive_power` of the drive: fastest at the contact, never
## easing into it), giving back `kick_recoil` of its reach over `kick_recoil_time` s off what it hit, then the
## knee drawn back up over `kick_rechamber` s before the foot goes down. The hips drive in behind the boot up
## to `kick_hip_reach` m more to meet what it's aimed at (the boot lands on the door, never short in the air).
@export var kick_chamber_thigh := 95.0
@export var kick_drive_power := 2.8
@export var kick_recoil := 0.2
@export var kick_recoil_time := 0.07
@export var kick_rechamber := 0.26
@export var kick_hip_reach := 0.2
@export var kick_recover := 0.45
@export var kick_pace := 0.3
@export var kick_again := 0.12
## Kicking on a stair, this chance you lose your footing (and the kick goes nowhere), down on the
## tread for slip_time (s).
@export var stair_slip := 0.35
@export var slip_time := 1.0
## Kicking something that doesn't give (a wall, a post): your foot stops dead on it and takes its
## own energy (the boot and foot, kg; your knee and hip give for the rest of the leg).
@export var foot_mass := 1.2

@export_group("Feel")
## The kick felt from your eyes (#1882): leaned back on the wind-up (m back, m up, degrees up), the
## lunge into it (m forward standing, more by m a m/s of your own way along it, at most), the dip.
@export var windup_back := 0.11
@export var windup_up := 0.04
@export var windup_tip := 5.0
## ... and the view drops this far (degrees) on the wind-up to watch the knee come up (#1914).
@export var windup_look := 10.0
@export var lunge := 0.24
@export var lunge_per_mps := 0.045
@export var lunge_most := 0.42
@export var lunge_dip := 0.1
## On contact: held this long (s, the kick's own motion only: the world goes on), more the harder it
## stopped you; the view jarred back (m) and shaken (degrees) by how hard; a pad's rumble.
## (#1914: 45-55 ms, one a kick; #1954: 70-100 ms, the weight felt landing.)
@export var hit_stop := 0.07
@export var hit_stop_hard := 0.03
@export var jar_back := 0.09
@export var shake_deg := 1.6
## The camera's beat at the contact (#1921 phase 4; Sean, 2026-12-14: "more convincing body weight"): the jar
## springs back at `jar_hz` with `jar_damping` (under 1: a small rebound forward, then a damped return); the
## head nods down (deg/s on its spring, by how hard) as the boot stops and the body comes on over it, and
## sinks (m/s) as your weight comes down onto the planted leg. A door that gives way lurches you on (m/s
## forward, deg/s down) after it. Never the eye into what you kicked (the lunge's room), and the jolts by the
## comfort setting `view_kick`.
@export var jar_hz := 3.4
@export var jar_damping := 0.5
@export var contact_nod := 100.0
@export var contact_sink := 0.8
@export var give_lurch := 2.6
@export var give_nod := 90.0
@export var rumble := 0.8
## After: a half step back off something solid (m/s), a stumble on into a kick at nothing (m/s,
## degrees of roll), and from a run the lunge carries you on a step (m/s, a share of your way).
@export var step_back := 1.1
@export var stumble := 1.3
@export var stumble_roll := 5.0
@export var carry_on := 0.55
## The eyes' jolt as it lands (m/s of the head's dip spring, per N*s given) and the most.
@export var thump_per_ns := 0.004
@export var thump_max := 0.6

static var _t: ShoveTuning


static func t() -> ShoveTuning:
	if _t == null:
		_t = load("res://config/shove.tres") as ShoveTuning
		if _t == null:
			_t = ShoveTuning.new()
	return _t
