class_name TrainTuning
extends Resource
## The train's dials (docs/briefs/train.md; the train lab, experiments/train_lab/). Every number
## here is PROPOSED until Sean has played it (issue #543): the feel dials he sets are the start
## (0 to 25 km/h), the top speed and the stopping distance from 30 km/h. Values: config/train.tres.
##
## The engine is an 1882 narrow-gauge (3 ft) 2-8-0 Consolidation and tender, as the Denver & Rio
## Grande's class 70 (later C-16): ~16,000 lbf of rated tractive effort (~71 kN), ~25 t on the
## drivers, 37 in drivers. Sources for the numbers are in the brief's "Numbers and where they're
## from": the Davis equation (W. J. Davis, General Electric Review, 1926; the form in AREMA's
## Manual for Railway Engineering), curve resistance at ~0.8 lb/ton per degree of curve, adhesion
## of 0.2-0.3 for dry rail.

@export_group("The engine")
## Rated starting tractive effort, N (the class's 16,000 lbf is ~71 kN; at full regulator and full
## cutoff, before adhesion caps it).
@export var tractive_effort := 71000.0
## Weight on the drivers, kg (the 2-8-0's eight coupled wheels; the pony truck and tender carry the rest).
@export var adhesive_mass := 25000.0
## Rail adhesion (dry rail ~0.25, sanded ~0.3, wet ~0.15). The force the drivers can put down
## before they slip: adhesion x weight on drivers x g.
@export var adhesion := 0.22
## How the steam effort falls with speed: effort x (1 - v / effort_fade_speed) before the power
## cap. Piston speed: the cylinders fill less each stroke as he runs faster. m/s.
@export var effort_fade_speed := 12.5
## The boiler's power at the drawbar, W: the effort can't be more than power / speed.
@export var power := 260000.0
## How fast the regulator (the throttle) follows the engineer's hand: full open from shut, seconds.
## A real regulator is opened by degrees so the drivers don't slip.
@export var regulator_open_time := 8.0
## Steam into the cylinders lags the regulator: the effort follows it with this time constant, s.
@export var steam_lag := 1.5

@export_group("Brakes")
## Full brake as a share of the train's weight (g): the shoes' grip against the mass. Cast iron
## shoes on an 1882 train, braking ~ a third of the weight at a shoe friction of ~0.15.
@export var brake_g := 0.042
## Cast iron shoes grip harder as the wheel slows: the brake force times
## (1 + brake_low_speed_gain x e^(-v / brake_low_speed)). The lurch at the end of a stop.
@export var brake_low_speed_gain := 0.6
@export var brake_low_speed := 2.0
## How long the brakes take to come on and go off (the shoes setting along the train), s.
@export var brake_apply_time := 3.0
@export var brake_release_time := 5.0

@export_group("Resistance (the Davis form)")
## R = m g (davis_a + davis_b v) + davis_c v^2, N. davis_a: journals and rolling (a share of the
## weight), davis_b: flange, s/m, davis_c: air on the train's front and sides, N s^2/m^2.
@export var davis_a := 0.0016
@export var davis_b := 0.00006
@export var davis_c := 4.0
## Curve resistance: an equivalent grade per 1/m of curvature (0.8 lb/ton per degree of curve:
## 0.0004 per degree, and a degree of curve is 1746/R in metres: 0.70 x 1/R).
@export var curve_resistance := 0.70
## Breaking away from a stand takes more than keeping rolling (journals' oil squeezed out):
## an extra share of the weight below `breakaway_speed`, m/s.
@export var breakaway := 0.004
@export var breakaway_speed := 0.3
## Wheels, axles and rods spinning up: the mass a train seems to have over what it weighs.
@export var rotating_share := 0.06

@export_group("The consist")
## The train, front to back (Sean, #552: engine and tender, two ore cars, a boxcar, an express car
## and a coach). Each car: kind, length (m, end to end over the bodies), mass (kg, as it runs:
## loaded), trucks (Vector2: its two trucks, or axle groups, from its front, m). PROPOSED (#551):
##   - engine 9.4 m / 31 t, tender 6.4 m / 24 t loaded (step 1: the D&RG class 70 and its tender);
##   - ore cars 24 ft (7.3 m), ~4 t empty and 10 t of ore: 14 t (the D&RG's narrow-gauge drop-bottom
##     gondolas carried 10 t);
##   - the boxcar 30 ft (9.1 m), ~7 t empty, 5 t of freight: 12 t;
##   - the express car 34 ft (10.4 m), ~10 t, with the strongbox, mail and the guard: 11 t;
##   - the coach 42 ft (12.8 m), ~12 t empty, with twenty aboard: 13.5 t.
@export var consist: Array = [
	{"kind": "engine", "length": 9.4, "mass": 31000.0, "trucks": Vector2(1.4, 6.6)},
	{"kind": "tender", "length": 6.4, "mass": 24000.0, "trucks": Vector2(1.2, 5.2)},
	{"kind": "ore", "length": 7.3, "mass": 14000.0, "trucks": Vector2(1.0, 6.3)},
	{"kind": "ore", "length": 7.3, "mass": 14000.0, "trucks": Vector2(1.0, 6.3)},
	{"kind": "box", "length": 9.1, "mass": 12000.0, "trucks": Vector2(1.3, 7.8)},
	{"kind": "express", "length": 10.4, "mass": 11000.0, "trucks": Vector2(1.5, 8.9)},
	{"kind": "coach", "length": 12.8, "mass": 13500.0, "trucks": Vector2(1.6, 11.2)},
]
## The gap between cars' ends at the middle of the couplers' free play, m.
@export var coupler_gap := 0.6
## The car bodies' sizes as drawn (width, height above the rail), m.
@export var car_width := 2.3
@export var car_height := 3.1

@export_group("Couplers (step 2)")
## Free play in each coupler, m: the link-and-pin's slop. Inside it the cars don't pull or push each
## other; at its ends the draft gear's spring takes it. Slack runs out car by car on a start and
## bunches on a stop. PROPOSED: 65 mm (the plan's 50-75).
@export var coupler_slack := 0.065
## The draft gear's spring past the free play, N/m (3 MN/m: 100 kN squeezes it 33 mm).
@export var draft_stiffness := 3.0e6
## Its damping, as a share of critical for two of the cars on it.
@export var draft_damping := 0.35
## A coupler's slack running out (or bunching) faster than this, m/s, is logged as a bang (step 4's
## clank hangs on it); slower is a nudge, logged too but marked soft.
@export var coupler_bang_speed := 0.15
## The couplers are stiff against a 60 Hz tick: the train steps this many times a tick.
@export var substeps := 6
## The brake comes on car by car down the train (the signal travelling back), s a car: the rear cars
## run in on the front ones, and the slack bunches.
@export var brake_propagation := 0.35

@export_group("The engineer (step 2)")
## How hard he means to brake for a stop, as a share of what full brake would do on that grade at
## that speed: the rest is his margin (the shoes take seconds to set, and longer down the train).
@export var service_brake := 0.6
## How far ahead of the brakes he looks: the seconds the shoes take to set along the train, s.
@export var brake_lead := 2.5
## The last metres: below this speed (m/s) he eases the brake off as he comes onto the mark, so it
## doesn't hold him short, and closes it again for the stand.
@export var creep_speed := 1.2
## He stops with the engine's front within this of the mark, m (the proof: within 1 m).
@export var stop_tolerance := 0.5
## Holding a speed: regulator per m/s he's short of it, and brake per m/s he's over it downhill.
@export var throttle_gain := 0.6
@export var hold_brake_gain := 0.25
## The least time he stands at a stop even when late, s (he still loads; a set dwell can be longer).
@export var dwell_min := 60.0

@export_group("The track")
## Narrow gauge, 3 ft.
@export var gauge := 0.914
@export var tie_spacing := 0.6
@export var tie_size := Vector3(1.83, 0.15, 0.2)
## Rail head width and height (35 lb/yd iron of the time is ~8 cm tall).
@export var rail_size := Vector2(0.06, 0.08)
@export var ballast_top := 2.4
@export var ballast_depth := 0.3
## Rails are 30 ft (9.1 m): the clack timing in step 4.
@export var rail_length := 9.14

@export_group("Breakable track (step 5)")
## A charge that puts this share of what would tear a rail loose into it bends it (less: nothing
## shows); at the whole share it's torn loose. PROPOSED.
@export var rail_bend_share := 0.15
## The most a rail is bowed out at its middle, m. PROPOSED.
@export var rail_bend_max := 0.25
## A charge against a rail cuts it (#658): FM 5-250 (Explosives and Demolitions, 1992) cuts a rail
## 5 in high or less with 1/2 lb of TNT placed against it (more for taller rails). A stick (0.2 kg)
## is just short of it; a bundle cuts. kg of TNT, m from the charge's middle to the iron (a bundle
## tied on: its radius and a hand), and the stretch the cut takes out, m. PROPOSED.
@export var rail_cut_kg := 0.23
@export var rail_cut_reach := 0.12
@export var rail_cut_gap := 0.15
## A rail bowed less than this is passed over (the flanges ride it); more, it derails a train going
## faster than `bent_pass_speed` (m/s). PROPOSED.
@export var bent_passable := 0.03
@export var bent_pass_speed := 2.0
## A run of this many ties gone under a rail is a break (the rail hangs over ~1.8 m: a wheel drops
## through it). PROPOSED.
@export var ties_gone_break := 3

@export_group("The lookout (step 5)")
## How far the engineer picks out a block on the line (a crate, a man, rubble) and a break (a gap in
## a rail, a bowed rail, ties gone), m: (in starlight, in full day); between, by the light's
## logarithm (SightLight.level), as a man is picked out. PROPOSED: by day a crate at ~450 m, a
## broken rail at ~220 m (an engineer watching the line; his own people's 60 m is a man noticed in
## passing).
@export var see_block := Vector2(15.0, 450.0)
@export var see_break := Vector2(8.0, 220.0)
## The headlight (an oil lamp in a big reflector): its light on the line ahead, cd, its beam's half
## angle, degrees, and how dark it is before it counts (daylight). PROPOSED: 2,500 cd shows a break
## at ~60 m and a crate at ~110 m on a starlit night.
@export var headlight_cd := 2500.0
@export var headlight_beam_deg := 8.0
@export var headlight_below_daylight := 0.35
## His eye on the engine (across, up from the deck), m: leaning out of the cab's right side.
@export var lookout_eye := Vector2(1.25, 1.65)
## How long between seeing it and his hands moving, s (seeded, between these).
@export var reaction := Vector2(0.8, 1.6)
## The fireman on the left watches the line between firing: his reach a share of the engineer's,
## and his shout to the engineer this much later. PROPOSED.
@export var fireman_watch := 0.6
@export var fireman_shout := 0.6
## The line ahead looked along for blocks this many cells (4 m each) a tick.
@export var scan_cells := 6

@export_group("The derail (step 5)")
## The wheels on a break faster than this (m/s) leave the rails; slower, they stop on it.
@export var derail_speed := 0.3
## Off the rails, unseen (the 1D train alone: no player near), the train ploughs to a stand at this
## share of g.
@export var plough_g := 0.35
## A block this heavy (kg: a loaded wagon, a pile of rubble, a big timber) struck faster than
## `bent_pass_speed` derails the engine; lighter, the pilot throws it aside. PROPOSED.
@export var block_derail_kg := 1500.0
## The hand-off to rigid bodies (TrainWreck), all PROPOSED:
## the cars' grip on what they slide over off the rails (wheels on ties and ballast, frames ploughing);
@export var wreck_friction := 0.04
## rolling on over the ties off the rails (wheels still turning), and ploughing off the bed
## (`plough_g`, the same as the 1D's), as a share of the car's weight;
@export var roll_g := 0.03
## the engine's leading wheels thrown off across toward the broken side, m/s a m/s it was going;
@export var derail_kick := 0.12
@export var derail_kick_min := 0.6
## a car stopped by more than this (m/s, within 0.15 s) breaks into big sections;
@export var car_break_dv := 6.0
## men riding go limp (thrown) when their car jolts past this (g) or tips past 35 degrees;
@export var thrown_g := 0.8
## a coupler strained this far from where it holds (m) lets go (its pin sheared).
@export var coupler_tears := 0.35
## Two coupled cars folded past this at their coupler (degrees, seen from above) come apart: the
## coupler shears and both cars break into sections (Sean, #620). PROPOSED: the wrecks at 20-40 km/h
## fold 21-28 degrees at their worst coupler; a car on the 120 m bend folds ~5.
@export var jackknife_deg := 20.0
## Off a bridge (#1372, Sean's trial B on #1371): a coupler in the air lets go when the pull on it
## passes this, kN; 0 keeps round 3's rule (A: it holds whatever it takes till the cars are down).
## The figure for B: an 1880s link and pin parts at its pin, a 1 1/4 in wrought-iron pin in double
## shear (2 x 1.23 in^2 x ~36,000 psi, three quarters of wrought iron's ~48,000 psi tensile:
## Kirkaldy's and the U.S. Board's tests of the 1870s) ~88,000 lb, ~390 kN; the link's two legs of
## the same bar break at ~118,000 lb. About 1.3 times a 31 t engine's weight: hung still it holds,
## swung down from the rail end it doesn't. `coupler_air_pull_b` is that figure, for the lab.
@export var coupler_air_pull := 0.0
const coupler_air_pull_b := 390.0

@export_group("The landing (#1383)")
## Off a bridge, an iron car (the engine, the tender) coming down on the ground faster than
## `dig_speed` (m/s, its closing speed at the point that strikes) digs in: the ground gives under it as
## soil does, not as rock. The soil resists a blunt body pushed into it with its bearing pressure and
## its inertia, F = (q + rho v^2 / 2) A (Poncelet's form for a body driven into earth), so it stops in
## d = m / (rho A) ln(1 + rho v^2 / (2 q)), m its mass felt at that point: the crater (`Ground.take`, the
## spoil thrown out as its lip) is dug that deep, and the force acts at the point as it goes in, turning
## the car over its nose by how it struck. PROPOSED, from published figures:
## q, the creek bed's ultimate bearing, kPa: NAVFAC DM-7.02's presumptive allowable bearing for
## loose to medium sand and gravel, 2-3 tons/ft^2 (~200-300 kPa), at its usual safety factor of 3;
@export var soil_bearing_kpa := 800.0
## rho, the wet sand and gravel's density, kg/m^3 (the Wood Handbook's neighbour, any soils text: 1,800-2,100);
@export var soil_density := 1900.0
## A, the face that strikes, m^2: an 1870s 4-4-0's smokebox (~5 ft across) and pilot beam end on,
## its cab's roof or a side as it rolls (all about the same);
@export var dig_area := 2.0
@export var dig_speed := 3.0
## Down on the ground, a car's grip on it (its iron or its boards sliding on sand and gravel, not its
## wheels rolling on ties: `wreck_friction`): Potyondy's (1961) soil-to-steel tests, 0.4-0.6 for sand.
@export var ground_friction := 0.5
## how many craters one car digs at most (its nose, then its cab or side as it folds or rolls over;
## each is ~40-90 ms of the ground's and the people's sight's work in its frames: #1383).
@export var dig_max := 2

@export_group("The pile (#1395)")
## Off a bridge, a car striking another end on (the closing speed at the point, along the striking
## car's length, at its end) faster than `telescope_speed` (m/s) telescopes: its frame rides over the
## other's end sill and goes into its body, as wooden cars did (Ashtabula 1876, Revere 1871: the cars
## "telescoped", one driven a third of its length into the next). One of them must be a car of boards
## (two iron ones don't). The two pass into one another against the crushing of the body that gives,
## `telescope_crush_kn` (its posts, sides and seats shearing as the frame goes through: far under its
## sills' crushing, ~6 MN for four 5 x 8 in pine sills at the Wood Handbook's 58 MPa), so it stops over
## d = m v^2 / (2 F) (m the pair's reduced mass, the train behind pushing through its couplers on top),
## and once stopped they're locked together, one crushed heap. Two coupled cars' coupler goes as it
## starts (its drawbar driven back out of its pocket). PROPOSED: 300 kN takes a coach into a
## standing engine from 10 m/s ~1.5 m on its own, a few metres with the train behind.
@export var telescope_speed := 4.0
@export var telescope_crush_kn := 300.0
## A car telescopes at most this share of the shorter car's length into the other (its frame's end
## comes up against the other's trucks and bolster), then they're locked as they are.
@export var telescope_max := 0.6

@export_group("What breaks (#1399)")
## Off a bridge, each part of the wreck breaks from its own blow (TrainWreck's WreckBreaks): the force
## on it, read as the contacts' impulses and its own inertia over `BLOW_S` (0.05 s: a wooden frame's
## crush to a stop; Jolt stops a body in a tick, which no wreck did), past what holds it. PROPOSED, each
## from a published strength:
## A car of boards splits where its frame's bending passes its sills' and truss rods' moment, kN m:
## four 5 x 10 in sills (TrainModels' underframe) at the Wood Handbook's modulus of rupture for
## longleaf pine dry, 100 MPa (FPL-GTR-282, table 5-3a): 4 x 0.13 x 0.25^2 / 6 x 100 MPa = 540 kN m
## either way; sagging, two 1 3/8 in wrought-iron truss rods (~330 MPa, 2 x 335 kN) 0.5 m under them
## add ~335. A coach's, express car's or boxcar's sides are a truss too (posts, braces, the belt rail and
## plate: an 1870s car body carried itself as two Howe trusses ~2 m deep), `body_truss_knm` more either
## way: a 4 x 6 in pine chord each side top and bottom at ~40 MPa along the grain (the Wood Handbook's
## crushing strength, ~50, less its joints) ~400 kN, 2 m apart, two sides. Across (on its side) the side
## sills work as a pair 2.4 m apart, the floor tying them: 0.0325 m^2 x 100 MPa x 2.4 m ~ 7,800 kN m.
@export var sill_mor_mpa := 100.0
@export var truss_rods_kn := 670.0
@export var body_truss_knm := 1600.0
## A truck is held to its car by the king bolt through the centre plates: a 1 1/2 in wrought-iron bolt
## (~1,140 mm^2), in shear at ~40,000 psi (276 MPa: a machinist's handbook's wrought iron in shear,
## five sixths of its ~48,000 psi tensile) 315 kN, pulled at the root of its thread (three quarters of
## it) at ~48,000 psi 280 kN; pushed into the car it bears on the plate. The truck's mass, kg (an 1870s
## four-wheel truck: its frame ~800, two wheelsets ~750 each).
@export var king_pin_shear_kn := 315.0
@export var king_pin_pull_kn := 280.0
@export var truck_mass := 2300.0
## A wheel comes off its axle when the push along the axle passes its press fit: 1870s practice
## pressed a 33 in cast-iron wheel on at 25-35 tons (~270 kN). A wheel's mass, kg (~550 lb).
@export var wheel_press_kn := 270.0
@export var wheel_mass := 250.0
## The engine's parts, torn off when the force on them (a strike on them, or their own way) passes
## their fastening, kN, and their mass, kg. The stack: its flange's bolts (eight 3/4 in at ~330 MPa,
## half in tension on a ~0.25 m arm, ~95 kN m) against a blow ~1 m up its side, ~90 kN. The dome:
## a ring of studs on a shorter arm, ~150. The cab (wood, bolted to the running boards): ~120.
## The boiler, on its smokebox saddle (sixteen 1 in bolts to the cylinders, in shear at 276 MPa:
## 2.2 MN) and its sliding firebox pads; ~11 t of the 31 with its water.
@export var stack_hold_kn := 90.0
@export var dome_hold_kn := 150.0
@export var cab_hold_kn := 120.0
@export var boiler_hold_kn := 2200.0
@export var stack_mass := 400.0
@export var dome_mass := 300.0
@export var cab_mass := 900.0
@export var boiler_mass := 11000.0
## The boiler's shell splits when what crushes it passes its seam: 3/8 in plate at 45,000 psi (the
## figure 49 CFR 230.24 takes for wrought iron of unknown strength), a riveted seam ~70% of the
## plate, torn over ~1 m either side of the blow: 2 x 0.0095 x 310 MPa x 0.7 x 1 m ~ 4.1 MN.
@export var boiler_split_kn := 4100.0

@export_group("The repair crew (step 5)")
## The railroad's men come this many game hours after the line's damaged (the next day). PROPOSED.
@export var repair_delay_h := 24.0
## How many come, and how long each piece of work takes a man, s: a tie laid, a rail laid (or a
## bent one changed), and clearing what's on the line, a tonne. PROPOSED.
@export var crew_size := 4
@export var tie_s := 40.0
@export var rail_s := 120.0
@export var clear_s_per_t := 30.0

@export_group("Feel (what the lab reports)")
## The proposed ranges Sean is asked about (km/h, s, m).
@export var start_to_25_range := Vector2(20.0, 45.0)
@export var stop_from_30_range := Vector2(70.0, 120.0)
@export var top_speed_range := Vector2(30.0, 45.0)
