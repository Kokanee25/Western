# NPC balance · 09A heavy recovery study

Run `godot res://experiments/kick_shove/balance_09.tscn` after import. Select a shove with 1, 2 or 3. F mirrors the impact and R repeats it. The older lab remains available to compare 08B and 08C.

| Key | Reference actor | Steps | Travel | Stagger |
| --- | --- | --- | --- | --- |
| 1 | Light · 38 N·s | One short step | 11.63 cm | 0.92 s |
| 2 | Medium · 60 N·s | Two, same as 08C | 28.67 cm | 1.45 s |
| 3 | Heavy · 63 N·s | Two short steps and a wide third | 50.53 cm | 2.03 s |

The existing push logic still decides whether the actor can stay upright and whether a support is available. For eligible open-floor steps the incoming speed divided by the current recovery limit selects a response. Below 74% one foot stays anchored. Above 95% the first plant is short, braking decreases, and the trailing leg passes the first before the last plant. The middle range retains the 08C path. For this actor the fall threshold is 64 N·s, so the 3 N·s gap between medium and heavy is intentional. The thresholds need testing with varied body mass, injuries and nearby geometry before production.

The original 09 heavy take looked too controlled. In 09A, the first two steps fall short of stopping the hips. The third leg folds as it lands out wide. The free hand reaches down without attaching to the floor. The head turns back toward the partner later. Hip drop increased from 18.74 cm to 35.96 cm in the reference capture with identical root travel at all 195 ticks. The light and medium captures match version 09 byte for byte.

Use the three-case smoke scene and the regression command below for verification. The 60 N·s capture matches 08C byte for byte over 195 ticks. The tests count boot returns, mirror the third step, interrupt the stumble and verify a 66 N·s push still results in a fall.

```sh
godot --headless --fixed-fps 60 res://experiments/kick_shove/balance_09.tscn -- --smoke --pose-core=script
```

## Previous lab · 08C

The open-floor test is the reference for the next animation pass. It applies a single backward shove. The character shifts weight to the catching leg and keeps the resulting stance until the next movement or interruption.

## Replay

From the project root in a Godot 4 checkout, import once and start the scene.

```sh
godot --headless --editor --import
godot res://experiments/kick_shove/balance_08.tscn
```

R replays the shove. F switches the impact side. B switches between the 08B control and the new 08C shoulder, head and hand motion. M switches to the older 07A response and back to 08C. The separate support lab in `balance_06.tscn` has eight cases on keys 1–8.

## What to preserve

The collision root controls travel. The hips shift over the planted leg without dragging the foot back to the idle position. The passive stance releases when the actor moves. The other hand remains available for an existing interaction. The idle leg solves still need a crowd performance check.

The reference run at 60 Hz travelled 28.67 cm in a 1.45 s stagger. The sideways hip range was 11.34 cm. The first boot held its position through recovery. These are measurements of the recorded pose, not ground reaction forces.

## Validate changes

```sh
godot --headless --fixed-fps 60 res://experiments/kick_shove/balance_08.tscn -- --smoke --pose-core=script
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --files=test_stagger_catch.gd,test_kick_shove.gd,test_library_motion.gd,test_get_up.gd,test_falls.gd,test_barkeep_rag.gd --shuffle=818
```

08C passed the smoke scene and 80 targeted tests on Godot 4.8. The B control reproduced the 08B capture byte for byte. Pelvis and leg transforms match across all 195 ticks of the paired captures. In 08C the shoulders unwind later and the near hand stays forward briefly while the stance settles. The head looks toward an estimated source based on the shove direction. This does not track a moving partner or animate the eyes. Keep comparison renders and private character art out of the public game tree.
