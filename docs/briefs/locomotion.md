# Locomotion: seven layers, the base excellent with no arms (#1927)

Sean's design direction (2026-12-14, word for word in #1927) is the spec: exceptionally polished
first-person movement from our own systems; holstered arms optional, so the movement must look and feel
excellent with every first-person arm hidden; seven layers developed and judged on their own; no
exaggerated camera to cover weak arms, no bigger amplitudes for their own sake: natural timing,
believable inertia, smooth transitions and how the layers fit together. Three films with the same inputs
and camera decide whether the holstered arms stay: **A** no arms, **B** holstered arms, **C** carried guns.

Phase 1 (#1911, PR #1919) built the torso under a steady head (`PlayerTorso`, `config/locomotion.tres`).
This brief is phase 2 onward.

## What the benchmarks do (in our words; never their code or assets)

From public gameplay footage, talks and articles about the two games, as a player sees them:

- **Hunt: Showdown.** Heavy and deliberate. The walk is slow and the camera almost still: a soft rise and
  fall you feel more than see, no roll worth naming. A sprint builds over a step or two and dies over a
  step or two; you can't turn on a coin at speed. The weight is sold by timing, not size: the low of each
  step lands with the footstep, and the footsteps are loud, distinct by surface and never the same twice
  running (they're gameplay: everyone hears them). Stairs and boards boom hollow; a stop from a sprint
  plants a foot you hear.
- **Battlefield 1.** Quicker, but every change of pace is animated: into and out of a sprint the body
  takes a beat; a hard stop dips the view and settles it; landings compress and recover with a little
  overshoot. The camera stays readable at a sprint because its motion is low (a few centimetres) and the
  horizon barely rolls; the rhythm comes from the arms and gun, which we must not lean on (A has none).
- **Both:** the head is stabilised (a man's eyes hold the horizon); what moves is translation timed to
  the feet, a small lag of the body behind a turn, and inertia at the changes. Nothing snaps, nothing
  floats, nothing loops mechanically (a perfect sine reads as a machine).

## The layers: what excellent means, and how each is judged

Every layer has numbers a test holds (so a later change can't quietly break it) and a look judged in the
films. Tests keep rules; they never pass a layer on quality.

1. **Movement physics and responsiveness** (`Player._momentum`, `PlayerTuning` "Speed"). Excellent: the
   first step answers the key at once (a push off, not a ramp), speed arrives on a curve that eases into
   its top instead of hitting a ceiling, and nothing about it feels like ice or glue. Judged: time to 90%
   of walk and run, stop time and distance from each, the turn at speed (numbers in the PR, before and
   after); the film's starts.
2. **Gait, stride timing and weight transfer** (`PlayerMotion.steps`, the footfall clock). Excellent:
   a believable cadence for each pace, the weight going over the planted foot once a stride, a first
   step that comes quickly, and a stop that ends on a foot (the trailing foot comes down beside the
   other), never frozen mid-stride. Walking and running are different gaits, not one scaled: walking the
   body is lowest as the heel strikes; running it is lowest mid-stance, a moment after, and highest in
   flight. Judged: steps a second at each pace against published gait data; the last footfall of a stop.
3. **Camera and head stabilisation** (`PlayerMotion.head_pos/head_turn`). Excellent: each footfall's
   contact shape (a quick compression, a slower recovery, the side shift to the planted foot) carried to
   the eyes through a neck that softens it; the horizon held (≤ 0.3° roll at a straight run, a test);
   no motion that isn't caused by the body. Judged: the head's path over a stride (plotted in the PR);
   the films at walk and sprint.
4. **Acceleration, braking and directional momentum.** Excellent: a push off leans in; a hard stop
   plants, the head carries on a few centimetres and nods, then settles back once; a reversal plants
   and pushes; a corner at speed leans in and the body lags the turn. Judged: the stop's and reversal's
   head paths; the films' stops and corners.
5. **Terrain response and footstep synchronisation.** Excellent: every footstep sound lands on its
   footfall (the frame the foot comes down), takes vary with no immediate repeats, a hard stop's plant
   is heard, stairs give a footfall a tread or two (never three treads a step), slopes and steps up
   ease the eyes instead of jolting them, and landings compress with the fall. Judged: the films' sound
   against the picture (frame-checked at the stop and on the stair); the noise people hear, unchanged.
6. **First-person torso and arms** (`PlayerTorso`, `PlayerArmSwing`). The virtual torso stays where it
   helps. Holstered arms' visibility is a dial each for walk, jog and sprint (`arms_walk`, `arms_jog`,
   `arms_sprint`); film A has them at 0. Excellent: the arms add to a base that's already right, never
   carry it. Judged in B against A. (The hands' look is art's; their motion is ours.)
7. **Secondary movement of carried equipment** (`GunCarry`, `PlayerMotion.hand_pos/hand_turn`).
   Excellent: the gun has its own mass, lagging the body, settling after a stop, its turn on the shot's
   line (never faked). Judged in C against A.

## The paces

The speeds are Sean's (#304: walk 2.8 m/s, run 6.0, unchanged without his word). **Jog** has no key of
its own yet: here it is the band between them (about 3.6-4.8 m/s), which a pad reaches with the run held
and the stick part-pushed, the run passes through as it builds and dies, and a blown man's run sags
towards. The gait, the head and the arms' dials key off the speed, so a jog is its own gait wherever it
comes from. Whether a keyboard gets a jog (a toggle at ~4.2 m/s, the held run a sprint) is Sean's call,
asked with film A.

## The films

The valley at 10:00, no townsfolk, 60 fps, 1280x720, the same camera settings and the same commands for
A, B and C (`experiments/locomotion/film_2_*.txt`; only the arms' dials and the weapon differ); under
~50 game seconds each (a pod draws ~2 frames a second and stops at 60 minutes); synchronised sound (the
movie writer's WAV, muxed by the runner); normal speed. Walk, jog, sprint, sudden stops, direction
changes, corners, saloon B's outside stair, uneven ground off Main Street. In `docs/reviews/2026-12-locomotion-2/`
(each under ~20 MB) and sent to Sean.

Judging: my own look at the key moments (the stop, the corner, the stair: a few frames, downscaled),
then a blind critic sub-agent given only the frames, these benchmarks described, and the question "what
reads as weightless, robotic or wrong?". At most two critic rounds a thing, then Sean. The PR says
plainly what still looks wrong.

## Rules kept

Speeds unchanged without Sean (#304). Every change to stopping (time, distance), step rate and the
footsteps' noise (NPC hearing counts on it) is reported in the PR. Input stays responsive. The gun's turn
stays on the shot's line. Deterministic (no unseeded randomness in the motion). Per-frame player work
stays cheap (#1911's motion step: 17 µs; perf_bench).

## Sessions

(#1936, done: Sean's review of films A, B, C: weight in the base, 8-take footsteps with scuffs, cloth and leather, B's sprinting arms, C's sprint carry 35% nearer the walk's; films `experiments/locomotion/film_3_*.txt`. Next: Sean's eye, then any second pass.)

1. **This one (#1927):** this brief; layers 1-5 first pass on the base; the arms' visibility dials;
   films A, B and C on the new base (B and C still phase 1's arms and guns); critic; Sean's eye on A.
2. **Next:** Sean's word on A (and the jog key); layers 1-5 second pass (what the critic and Sean found:
   likely the stair pace and slopes); layer 6 (the torso and arms) judged in B against A.
3. **Then:** layer 7 (the carried guns) judged in C; the final A, B and C; Sean decides whether the
   holstered arms stay. Done when he has.
