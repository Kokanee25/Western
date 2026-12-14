# Salt Creek | First-person grip study

**Engineering handoff for #1946 and #1937 · 14 December 2026**

Start with the [V31 contract](../../docs/characters/clothing_interaction_contract.md), [JSON Schema](../../docs/characters/clothing_interaction.schema.json) and [worked sidecar](examples/wool_test.grip.json). The first production decision is whether the generator can emit a stable surface reference and the gather target for one right lapel. Keep other regions optional. A single successful round trip should precede wardrobe rollout.

## What is ready

This experiment runs as a separate Godot project. It has no player hooks, imported production models, global class registrations or changes to the live game. It uses a synthetic stationary wool panel, fixed lapel trim, a shirt insert and a constructed glove. The film shows the output geometry from the Godot CPU reference path, re-lit and smoothed in Blender. The footage tests timing and deformation. Character likeness, glove quality, real-game lighting, skinning and cloth fit remain open.

The shared interface is a **candidate** pending a private export. The Windows CoatLab checkout and its latest review build were unavailable. The reported three materials, 57 joints, 23,420 garment triangles and 14 existing correctives per mesh are intake expectations. This study has one unskinned 22,000-triangle panel and one synthetic gather morph. Its lab adapter deliberately accepts only the generated fixture.

## Investigation

Reviewed Western at c1fabcda and the private Studio documentation. No private source, original test figure or garment data accompanies this experiment.

| Area | Existing implementation | Integration decision |
|---|---|---|
| Hands | HeldHand supplies articulated finger chains, grasp in degrees, thumb posing, pad_in, close_until and surface sampling. PlayerShove and PlayerArmSwing already claim hands. | Use one owner token and a world-space grip. Yield on loss. Keep the independent demo outside player, movement and kick code. The optional pose_hand adapter is uncalibrated. |
| Camera and IK | Camera-relative holds and magnified first-person views can disagree with a surface in the scene. | Solve after the actor pose. Reproject only once. Start with the index pad, then fit thumb and remaining joints against the posed shell. Cache expensive hand fits. The lab uses analytic joint placement on a glove surrogate. |
| Skeleton | HumanBody drives physical parts, shoulder and twist helpers, finger bones and transitions to ragdoll. Studio uses the fuller skin rig. | Use its final poses and bind transforms. Keep skeleton and the 17 physical segments unchanged. The prototype has no live skeleton dependency. |
| Movement and contact | PlayerShove selects contact and calls take_push. HumanBody has stumble, balance, recovery and velocity transfer. | During a hold, let the actor consume residual travel and check clearance. On release pass control back once. Gameplay collision, actor resistance and throws are outside this study. |
| Clothes | PeopleBodies reads surface 0, transforms blend positions and splits by segment. BodyMesh reserves CUSTOM0 for wounds and reuses base normals for morphs. HumanBody._joined passes no shapes. Outer garment lookup works by body segment. | A separate active-garment adapter must retain primitive identity, source remap, normal deltas and all fit weights. Check visibility with a surface test. Never select inner cloth through a visible coat. No loader edits here. |
| Simulation | WornGarment and GarmentHandoff switch a worn mesh into detached cloth. | Keep attached fabric skinned. Restrict work to the active patch on the selected actor. Reuse release signals if a garment is removed. |

## Run the study

Use Godot 4.7.2, Python 3.10+ and jsonschema 4. Optional geometry measurements use NumPy and SciPy. Run in this directory in a checkout that includes docs/characters. The generated test trio stays under private/. Keep actual exports elsewhere.

```sh
python3 make_fixture.py
python3 verify.py
godot --headless --fixed-fps 60 -s test.gd
godot --headless --fixed-fps 60 -s bench.gd
godot
godot -- --manual
```

The last two commands launch the loop and the manual version separately. Hold the left mouse button to close on the single preset point. Move the mouse to pull, then release to open. The reach is deliberately preset. No ray selection or free roaming is claimed.

For an offline reference, run the following on Linux with Blender 4.3 and FFmpeg installed. The recapture uses the exact submitted positions from the CPU path. The review MP4 adds a caption strip and denoising.

```sh
godot --headless -- --record
python3 contact.py
blender -b -t 7 -noaudio -P render.py -- $(seq 0 134)
ffmpeg -framerate 24 -i out/render/%04d.png -an -pix_fmt yuv420p -c:v libx264 -crf 17 out/study.mp4
```

For a real garment, run `python3 validate.py /path/to/stem.grip.json` without the fixture switch. It checks the binary and schema, primitive and corner IDs, basic skin and target slots, frame, masks and stored hashes. It does not prove scale, rig identity, material ordering after import, matching seams, collision safety or correct artwork. Compare the real rig names, inverse binds and driver outputs separately. Never use Python assertions or a debug build as the production admission check.

## Architecture and validation

- **grip.gd** tracks ownership, contact timing, reach, orientation, bounded pull, residual travel, damped follow and recovery. The CPU solver accepts an externally posed triangle. The caller owns visibility, selection and cancellation if the actor changes. A production bridge must latch the instance and LOD and re-evaluate from undeformed positions on each update.
- **panel.gd** reads the fixture's original indices and masks. It evaluates all 4,009 influenced vertices for recording. In interactive mode it samples 28 positions for the triangle and finger contacts. **wool.gdshader** evaluates the visual displacement using static custom attributes and a unique material for the active instance. This prototype uses a pre-sculpted gather, procedural folds and local recovery. Seam and button constraints affect free pull. A lined coat and multiple fit drivers still need adapter tests.
- **study_hand.gd** attaches five targets to fixed panel coordinates through closure. It approximates the fingers with linked sections. The study arm is a procedural placeholder. Do not port its mesh rebuild loop into the game. Reuse HeldHand geometry and calibrate for Harlan's sleeve and shoulder.
- **Validation** passed all ten shuffled preflight cases, reach and visibility checks, exclusive ownership, cancellation, pull limits, event order and return to rest. Every sampled position agreed with the full CPU path over 135 ticks. The first closure crossed the cloth by 6.32 mm. Locking the pad points earlier removed detected crossings in 97 sampled frames, with a minimum sampled Z gap of 0.71 mm. contact.py checks raw glove vertices against nearby panel triangles along the view axis. This excludes continuous collision, triangle-edge intersections, trim, self-contact and render smoothing.
- **Unverified** includes the real production coat, live HeldHand pose, active NPC motion, three-material lining, visible shader compilation on a graphics driver, GPU cost, frame pacing, game-wide tests and the full saloon. A headless run exercises the scene without a hardware graphics backend. Before accepting the GPU path compare it to the CPU recording at multiple pulls and verify normals under moving light.

## Timing and memory

Three sequential headless runs on the CPU workspace, Godot 4.7.2. [Raw counters](headless.json) use microseconds and bytes. Ranges cover the three runs. Each solver test has 150 warm-up ticks and 1,000 samples. The full scene update has 100 warm-up calls and 400 samples. These measure script work per call and omit GPU and display time.

| CPU path | Mean ms | p50 ms | p95 ms | p99 ms |
|---|---:|---:|---:|---:|
| 28 positions, state and hand targets | 0.028–0.032 | 0.025–0.026 | 0.038–0.077 | 0.105–0.159 |
| All 4,009 influenced positions, same targets | 1.309–1.328 | 1.237–1.287 | 1.536–1.640 | 1.878–2.409 |
| Whole headless study update including rebuilding the glove and trim | 1.480–1.635 | 1.414–1.452 | 1.736–3.386 | 2.110–5.428 |

Setup took 8.12–8.29 ms. The first whole-scene update took 8.13–9.61 ms. Loading the fixture and solver increased Godot static memory by 787,004 bytes, with a process high-water mark 3,031,076 bytes above the pre-load reading. The mask file is 48,108 bytes. These exclude VRAM and are not a per-NPC budget. Prepare data outside the contact tick. The interactive solver should run only on the selected actor.

### Full-saloon gate is open

Western's FrameBudget allocates **4.0 ms total for people**. Its Railroad Saloon default is 30 patrons. No full-room result is available. The workspace had selective repository file access, no complete valley checkout or built native plugin, and no GPU. No rented services were used. Do not extrapolate a pass from any isolated number.

In a complete build with tools/setup.sh finished, run `python3 rr_crowd.py` here after generating the fixture. The driver invokes the real tools/perf_bench.gd via a temporary subclass. It runs valley rr_crowd serially, baseline, active, active, baseline with identical flags. The active variant attributes a **single synthetic contact workload** to Prof's cloth bucket within people. It leaves all patrons intact. The adapter passed a syntax and startup check with a stub only. This is a CPU cost screen. Final acceptance requires a real clothed person, the real hand and a rendered run. Compare matched people totals, wall-time tails, GPU time and memory with the same room, seed, native build and settings. A total above 4.0 ms blocks rollout.

## Rights and isolation

All fixture geometry is generated from numerical primitives. No paid character, external model, sound or texture is included. [Godot's MIT license](https://godotengine.org/license/) permits commercial use with its notice when redistributing the engine. Blender is an offline tool. The optional Python packages and FFmpeg are not bundled. Check [Epic's MetaHuman terms](https://www.metahuman.com/license) and the specific garment, texture and bundle purchase records against the planned distribution before asset sign-off. Private asset entitlements could not be verified here.

This branch incorporates the guidance from #1881. Keep the experiment out of the live player and queue until the after-slice review. No production character or game script changed.
