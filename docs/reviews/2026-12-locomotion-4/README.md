# Locomotion round 4: the unarmed A/B/C/D comparison (#1961)

Four films of one unarmed route, numbered 1-4 in a shuffled order (the key, number to preset, is in
`experiments/locomotion/round4_key.json`: don't open it until you've picked). No hands, no weapon, the same FOV, time
(10:00), graphics and audio. Production movement is untouched: every preset is a JSON of dials
(`experiments/locomotion/presets/`) applied for one run by the bridge's `loco_preset`, and every new dial defaults to round 3.

- **A control:** round 3 exactly (an empty preset).
- **B ground friction and responsiveness** (physical movement only): walk 2.0 m/s, jog target 4.0, sprint 6.0; `ground_decel` 11, a new
  `decel_run` 22 (the boots take speed off harder the faster you go: 0 keeps one rate), `run_build` 8.0, `reverse_decel` 20, `turn_grip` 24,
  `step_walk` 0.8 (2.5 steps a second at the walk: round 3's 2.8 would be 2.0 at the new speed).
- **C physical weight and ground contact** (the camera/procedural side only, round 3's speeds): `head_keeps_bob` 0.80, `head_keeps_side` 0.75,
  `head_keeps_roll` 0.45, `thud_mult` 1.55, `foot_hz_mult` 1.0, `foot_damping_add` 0.08, plus new `foot_asym` 0.08 (right foot 8% heavier, left 8%
  lighter, by the step count: deterministic), and the stairs' dials below.
- **D:** B and C exactly combined.

**Stairs** (C and D). The outside stair's treads are a ramp to the physics (the player climbs a smooth rise, `motion.stepped` fires only for a
real step up), so a ramp never compressed per step. Now, past `grade_from`, each footfall's contact is `stair_thud` x flat's (1.3), a descent's
`stair_down_mult` x more (1.35), and the head's bob over a step `stair_bob` more (0.9: the climb's rhythm). The step-up compression from round 3
(`step_up_dip`) still covers real steps. A test checks a climb's steps are felt more than flat and a descent's more than a climb's. The headless
route showed no snapping on the stair (the player went up and came down to the same level).

## Measured (headless, 60 Hz, flat floor, rested; `tools/locomotion_measure.gd`)

See `table.md`. Baseline A matches round 3's 1.95 m / 0.67 s sprint stop. B and D: the walking stop is 0.17 m (target 0.15-0.25), the sprint stop
1.06 m (1.0-1.2) in 0.43 s (target 0.35-0.40: distance and time can't both land with a deceleration that eases between a walk's and a run's; the
distance won), 95% of a sprint in 0.70 s (0.65-0.75). A winded run sags in the game (PlayerComposure), so a long sprint ends under 6 m/s in every preset.

**Compounding in D** (checked): the braking nod comes from B's harder decel (most pitch 1.53 deg against 1.15, under `tilt_max`); C's
camera dials add head travel (vertical +2 to +5 mm, lateral +6 mm) and a touch of roll (0.15 deg). No deviation from the combined settings was
needed. C's `foot_hz_mult` 1.0 and lower damping didn't move the footfall-to-low timing (the contact path decides it: 17 ms at a walk).

**Not done / by eye:** the audio is unchanged in all four (round 3's). The 4-film GPU cost and the films' own findings are below.

## Films and cost

Estimate before rendering: $0.60-0.70 (round 3's films ran $0.13-0.18 each). Actual: film 2 $0.15, film 3 $0.10, film 4 $0.10, film 1's first pod
$0.03 (no graphics queue on the pod), so $0.38 spent. **Film 1's retry (`locomotion-1961-1r`) was refused: the Runpod balance is under $0.50**
(the runner's floor; Sean adds credit in the Runpod console). Films 2, 3 and 4 are on the `gpu-renders` branch (`locomotion-1961-N/film.mp4`).
Once credit is added, re-push `requests/render/locomotion-1961-1r.txt` under a new name (the runner takes only requests a commit adds or changes).
The side-by-side needs all four, so it waits for film 1.

**Observed:** the walking segments of the two slower-walk presets take longer on the stairs (scaled by 2.8/2.0); every film completes the same route.
**Branch:** not merged: nothing goes into production movement until Sean's review. The new dials default to round 3, so merging the branch alone changes nothing.

**Film 1, after the credit was added:** three more pods failed, none of it the film: no free GPU of any allowed type (nothing spent), a slow upload that
passed 20 minutes ($0.08), and a pod whose Vulkan had no surface extension ($0.03). Film 1 is still missing; total spent on this round about $0.49.
