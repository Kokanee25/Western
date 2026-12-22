## src/train (the train)

The train, built in the train lab (`experiments/train_lab/`, its README; brief
`docs/briefs/train.md`, plan #542). Step 1 (#543): `TrainTuning` (`config/train.tres`, every dial
proposed), `TrainSim` (the train in one dimension: `s` its front along the line, `v`; tractive
effort the least of steam, power and adhesion; Davis, curve and breakaway resistance; the grade
under each car by its weight; brakes over seconds, harder as the wheels slow; deterministic),
`TrackLine` (plan and profile to a `Curve3D`; `grade_at`, `curvature_at`, `transform_at`; rails,
ties as a MultiMesh a 100 m chunk, ballast and fill, the fill and ballast colliding), `TrainView`
(boxes on two trucks a car, the body the chord between its trucks) and `Train` (the sim on the
physics tick, the cars drawn at the interpolated distance; `cost` counters). Nothing is in the
town yet: the lab lays its test line out on the flat south of town (9 in a build; bridge
`train_lab`).

Step 2 (#551): `TrainSim` has each car its own mass on the line (`x[i]`, `vel[i]`; `s`/`v` are the
engine's), joined by couplers with free play (`coupler_slack`) and a draft gear's spring-damper
past it, stepped `substeps` a tick; brakes come on car by car (`brake_propagation`); every
slack-out and bunch is an event (`take_events`, `Train.coupler`). The consist is data
(`TrainTuning.consist`: the six cars). `TrainRoute` reads a route file (plan, profile, **named
marks**) into a `TrackLine` (`mark_s(name)`, `along()`); the bed is two-sided (kit props find their
footing on it). `TrainCars` lists each car's boxes (walkable stand-ins: decks with lips, the
coach's and express car's shells with doorways, the boxcar's and tender's steps with a ramp over
them, the cab open at the gangway, the pilot's wedge), drawn and solid alike: `TrainView.solids`
(an `AnimatableBody3D` a car on `Layers.WORLD`, meta `train_car`, `surface`) placed on the tick;
`Train.rider` drawn without interpolation while he stands on a car (`car_under`); `Train._strike`
knocks a standing kit prop loose and shoves or strikes a man in a moving car's way (`struck`).
`TrainTimetable` (stops by mark, dwell, times given or measured from the line: `fill`, `measure`,
`scheduled_at`) and `TrainEngineer` (drives by regulator, brake and reverser: holds the speed that
keeps time, brakes for the mark from the 1D stopping distance, creeps or sets back, a late start
made up within `max_kmh` and `dwell_min`; dead, nobody drives; `rows`, `stop_log`).

Step 3 (#542): the models. `EngineModel` (`assets/train/engine.glb` by
`experiments/train_lab/blender/engine.py`; its numbers `engine_rig.json`): the glb's nodes moved
by `roll(s)` (drivers s / r, side rods on the pins, main rods pin to crosshead), exhaust beats
four a turn (`emit_particle` puffs, `beats`), cylinder cocks below `COCKS_BELOW`, the stack's
smoke, the headlight (`set_night`). `TrainModels`: the glb parts dressed by material name
(`dress`: PixelArt metals and woods mapped in their own space), the cars of boards
(`MemberMesh` boards in `WoodMaterials`, merged a material a car), `truck` (arch bars, wheelsets
turned by `roll_truck`), `seats` (the coach's benches). `TrainView.models` (on) draws them over
`TrainCars`' solids, which stay the walk path; the boxcar is shut and climbed by a `Ladder`
(`src/structures/ladder.gd`, the player's `_ladder_step`) at each end. The lab's
`train_passengers N` seats the Studio's men in the coach.

The paint (#577): the engine and tender are drawn in Sean's pick E (the Studio's realistic
working-dirty repaint, `experiments/train_lab/paint/real_dirty.png`) baked onto their own UVs:
`engine.py` unwraps every node of a car into one atlas (moving parts too), `paint_views.py` lays out
the clay views the painting was made over (`layout.json`), `paint_bake.py` projects the painting
back from each orthographic panel (z-buffered, registered to the painted silhouette, weighted by
dot(normal, toward)^2, sampled 1.2 cm inside) into `assets/train/engine_paint.png` and
`tender_paint.png` (2048, BC7, mipmapped). `TrainModels.painted(car)` lays an atlas on in the texel
grid (a texel a square, as `PropModels.model_paint`); `dress(mi, paint)` gives it every surface but
the lamp and the glass.

Step 4 (#571): the sound. `TrainSound` (a child of `Train`, `sound`; dials `TrainSoundTuning`,
`config/train_sound.tres`, proposed) is ticked after the sim's step with its coupler events and
times every one-shot from the sim to the sub-tick: an exhaust beat each quarter turn of the drivers
(as `EngineModel.roll` counts them: `train_chuff_long|mid|short_N` by the beats a second, louder by
`TrainSim.steam`, each of the four its own level and pitch; the cocks' burst below `COCKS_BELOW`), a
clack each axle over a rail joint (the engine's pony and four drivers from `engine_rig.json`, two
axles a truck under the rest), a bang or bump each coupler event, a bell strike every
`bell_period`. Each is queued at its moment plus distance / 343 m/s, Doppler-pitched (`doppler`),
and started on the drawn frame that's due, skipped into its `TrainSynth.LEAD` of silence by how
late it is, so it's heard on its moment at any frame rate (the sound's pools: exhaust, clack,
clank, bell; the oldest gives way). Loops held by the drawn frame on their car: rumble (by speed),
squeal and grind (by `car_brake` and speed), the cocks' hiss, simmer, the safety valve (lifts after
`valve_after` s standing with the regulator shut), the whistle (`blow("--o-")`, `whistle(held)`).
Its bus (walls) from GameAudio a few times a second. Without ears nothing is made or played. The
sounds: recordings in `assets/audio/train/<id>.wav` where there is one (#586: cut from Wikimedia
Commons by `experiments/train_lab/recordings.py` and its `recordings.json`, mono 16-bit PCM at
44.1 kHz, imported uncompressed; `TrainSynth.recording`), else `src/audio/train_synth.gd`
(`TrainSynth`, synthesised; the brakes' squeal and grind, and every one with `-- --train-synth`);
SynthSounds makes `train_*`, loops seamless, `SynthSounds.warm(TrainSynth.WARM)` the first time a
train is heard. Prof timer
`train_sound`. The lab: `train_whistle`, `train_bell`, `train_valve`, `train_sound`,
`train_caption`, `train_cam side S OFF`; the cab's H (whistle) and B (bell).

Step 5 (#616): the track breaks. `TrackLine.chunks` are `TrackChunk`s (a `Structure` a ~100 m of
whole rails; member kinds `tie`, tier 0, and `rail`, tier 1, in `StructureMember.TIERS`; links set
from the line, not searched: `infer_supports`; a rail tears loose whole or bends, never snaps:
`break_members`/`tear_loose`/`bend`, `Blast.rail_share`; ties left out of `Blast._bedded`),
`TrackLine.state` a `TrackState` (broken / bent / blocked stretches keyed by the route's section id
and distance: `TrainRoute.sections`, `TrackLine.sections`, `key_of`, `s_of`; `scan` for blocks;
`to_dict`/`from_dict`), `TrackLine.repair` a `TrackRepair` (the crew: `repair_delay_h`, clears,
relays chunks, `mended`). `Train`: solid wheels (`TrainCars.axles`) and `_run_over`, `lookout` (a
`TrainLookout`: `Sight.see` from the cab, `SightLight` light and the headlight, a seeded reaction;
`TrainEngineer.lookout` brakes on its alarm), `_check_rails`/`leave_rails`/`derailed` (numeric
off screen: `physical`, `TrainSim.plough`), `wreck` a `TrainWreck` (cars as rigid bodies, coupler
joints, riders thrown by their car's jolt, cars broken into sections by `TrainModels.car_section`;
`to_dict`/`restore`). Prof timer `train` includes the lookout (`cost.lookout_us`). The lab:
`train_derail`, `train_save`, `train_load`, `train_repair`, `train_next`; `derail_runs.py`.

The trestle lab (#623; `experiments/trestle_lab/` README, brief `docs/briefs/trestle.md`): a route's
`"crossings"` (`TrainRoute.crossings`, `TrackLine.crossings`) are built as `Trestle`s (`src/train/
trestle.gd`, a `TrackChunk`: its ties and rails the line's; `TrackLine.trestles`, `trestle_at`,
`on_crossing`: no ballast or fill under it), a timber viaduct from the ground under each panel
point (`line.ground_y`): stone piers, mud sills, stories of posts counted down from the cap (outer
posts battered, plumb inner and middle lines), intermediate sills, X sway braces, girts and
longitudinal braces bent to bent, two-panel stringers in two chords a rail (joints broken), stone
abutments, guard timbers; dials `TrestleTuning` (`config/trestle.tres`, proposed). Links set as
framed (`_framed`, `infer_supports`; stack order by depth to the ground). The train's weight
(`carry`, every `load_every` ticks): each axle's share straight onto the stringer chords under its
rail (`StructureMember.extra_points`), only in the weakened panels (`only_weak`, `_weak_panels`:
next to a bent with anything damaged, or over a damaged stringer; a sound deck can't fail under
the engine: `test_a_sound_deck_carries_the_train_anywhere`), settled at once round by round
(`_settle_load`; through the fire's queue it would throw its job away every update), not going
down into intact bents (`Structure.closure_stop`, `StructuralAnalysis.begin_update(..., stop)`);
the wreck's cars on the deck weigh on it too. `Train._check_bridge`: any truck over a broken
stretch on a bridge leaves the rails (kind `fell`: `TrainWreck` gives no derail kick, and doesn't
plough in the air or off the deck), its couplers loose in pitch (a car hangs from its coupler).
The rails over a hole (#658, `bear` every tick from `Train`, the 1D train's axles or the wreck's
trucks, `wheels`): a wheel past what the iron carries from its standing ties (`rail_moment`, a beam's
or a cantilever's moment) tears it off (`gives`); a rail with every tie gone hangs on PinJoints at its
joints (`_hang`, `hanging`) and lets go when the pull of what's on it passes `joint_pull`; only a
charge against a rail cuts it (`TrackChunk.cut_rail`, `rail_cut_*`: FM 5-250). A bent's member
falling drags its girts and long braces off the next bent (`_tear_framing`); what falls clumps by
layer (`_clump_with`: ties and guards, each stringer, the bents, each rail) and never touches the
standing members that rested on it (`_off_the_spikes`); `rail_events` logs it. A tie whose deck falls
with a rail still over it hangs from the rails on its spikes, a rope ladder (#1372: `_spiking`, `_spike`,
`spikes`; re-pinned to a rail's body as it goes, `_spikes_to`, or a cut rail's length, `_rail_spikes_broken`),
and draws when what holds it pulls past `spike_pull` a spike (`_draw_spikes`, the Wood Handbook's
withdrawal); a hanging rail struck, or loaded through its ties, past its joints' `joint_pull` lets go (`_struck`). Off a bridge the
couplers hold till the first car's down and while a car's in the air (`TrainWreck.in_air`, `landed`),
unless `TrainTuning.coupler_air_pull` (0, A) is set (B, Sean's trial on #1371: 390 kN, a link and pin's
pin), when one with a car in the air lets go past that pull (`_air_pull`); and a car in the air striking
a member of the bridge breaks it past its `impact_toughness` and carries on with the rest (`_strikes`). The landing (#1383):
an iron car (engine, tender) coming down on a Ground faster than `dig_speed` digs in (`_soil`): the soil gives as
Poncelet's F = (q + rho v^2 / 2) A (`soil_bearing_kpa`, `soil_density`, `dig_area`), the crater dug to its depth
(`_dig_depth`, at most the hardpan) just ahead of the point that strikes (by the ground's own height: a ray stops on
the timber lying there), the solver's rigid stop given back and the soil's force applied there while it's in the
ground (`_soil_force`), so it stops over the depth and turns over its nose; half the earth heaved out as a lip in
`LIP_HEAPS` heaps outside the rim, a third of a second on (`_lips`, `_lay_lip`); at most `dig_max` craters a car,
each `Ground.rescue`d for 3 s. Down, a car slides at `ground_friction` (`_on_the_ground`). No Ground there (the lab's
gorge line): no crater. The pile (#1395): a broken car's couplers go to its section at that end (`_join`; they went
with it before). A car striking another end on (within `TELESCOPE_END` of its end, closing along it past
`telescope_speed`, one of them of boards) telescopes (`_telescopes`, read for every body before any jolt): their contact
off, the solver's stop given back, `telescope_crush_kn` at the point against the end's going (`_crush`) till it's
stopped or gone `telescope_max` of its length or the other's depth along the blow (`_extent`); then welded as one heap
(`_lock`, `_heaps`, kept in a save as `heaps`). Under `TELESCOPE_IN` it was a knock: they part (`_part`). Past it, a
coupler between them goes (`_telescoping`). Not two cars both in the air. A telescoped car isn't broken further.
Falling pieces of it fall 2 cm smaller (framed face to face they wedged), a tall one is tipped over across the line
`fold_after` s after it starts to fall (`_topple`, a model: it would stand on its stubs), and they
break up into sections of at most `section_members` (`_break_up`); its rubble isn't "lost" till 10
m under the gorge's floor (`Structure.lost_below`). `save_dict`/`restore_dict` keep its wreck by member path and the
crossing's frame, its cuts (a cut rail's lengths again, `TrackChunk.restore_rail_cut`, so TrackState reads the
gap only), the hanging rails' pins and the ties' spikes (in their bodies' frames), and what RubbleSleep held still. Lab bridge: `trestle_lab`, `trestle_cost`, `trestle_collapse`, `trestle_matrix`.
What breaks (#1399, `WreckBreaks`, off a bridge; TrainTuning's "What breaks" group, each figure cited there): every body's
contacts and speeds over `BLOW_S` (0.05 s); its contacts' forces from its change of momentum and spin (Newton, Euler:
Jolt's contact impulses read ~170x a resting engine's weight, so they aren't used), shared as pushes along the contact
normals, none pulling (`_forces`, `_pushes`), only for a blow past twice its weight. A whole car of boards splits where
its frame's bending (`_moments`, a free beam under those forces and its own inertia) passes its sills' and truss rods'
(and a shell's side trusses', `body_truss_knm`) hold, at that point (`_break_car(..., at_u)`, the sections' `cut`); the
dv rule stays for derails on the ground. A truck goes at its king bolt (`king_pin_*`: its mass's pull and the wheels'
contacts, shear and pull together) as a body with its wheels and a frame box; a thrown truck's wheel comes off its axle
past `wheel_press_kn` along the axle (`TrainModels.lose_wheel`, `lone_wheel`). The engine's stack, dome, cab (tagged
`part` in TrainCars) and boiler (with what's still on it) go past their `*_hold_kn`, each taking its triangles of the
model (`cut_model`, by `region`); its shell splits (an event, `boiler_split` meta) past `boiler_split_kn`. One part built
a tick (`_queue`); a part and its body pass through each other `APART_S`. Saved: a section's `cut`, a body's `lost`, a
boiler's `with`, a wheel's `side` (`restore_lost`, `restore_piece`). RubbleSleep leaves the wreck's bodies to Jolt (#1399:
it held the engine balanced on its nose); the soil resists a nose going in, never pulls it back out (`_soil_force`).

**What the train costs far off** (#2160, saloon B at night, the train creeping in ~140 m away): `TrainView` keeps a car's
place till its trucks move (`_place_of`: the tick's and the drawn one's) and its solids stand once the train has
(`place_solids`, `_stood`); `Train.draw_step` (half a pixel at its nearest car, `ValleyRailway._check_far`) leaves it as drawn
while no car's come that far; `TrackState.scan` looks at its cells in one box first (`_run_clear`) and at each only when something's
in it; `TrainSound` holds its loops every other frame unless you're by the train (`Train.by_the_train`), its one-shots on
their own frame always; `Trestle.carry` rests with the train off it. The sim's sums are the same to the bit.
