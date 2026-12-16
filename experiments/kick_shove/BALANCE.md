# NPC balance · 08B

The open-floor test is the reference for the next animation pass. It applies a single backward shove. The character shifts weight to the catching leg and keeps the resulting stance until the next movement or interruption.

## Replay

From the project root in a Godot 4 checkout, import once and start the scene.

```sh
godot --headless --editor --import
godot res://experiments/kick_shove/balance_08.tscn
```

R replays the shove. F switches the impact side. M toggles between 08B and the earlier 07A response. The separate support lab in `balance_06.tscn` has eight cases on keys 1–8.

## What to preserve

The collision root controls travel. The hips shift over the planted leg without dragging the foot back to the idle position. The passive stance releases when the actor moves. The other hand remains available for an existing interaction. The idle leg solves still need a crowd performance check.

The reference run at 60 Hz travelled 28.67 cm in a 1.45 s stagger. The sideways hip range was 11.34 cm. The first boot held its position through recovery. These are measurements of the recorded pose, not ground reaction forces.

## Validate changes

```sh
godot --headless --fixed-fps 60 res://experiments/kick_shove/balance_08.tscn -- --smoke --pose-core=script
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --files=test_stagger_catch.gd,test_kick_shove.gd,test_library_motion.gd,test_get_up.gd,test_falls.gd,test_barkeep_rag.gd --shuffle=818
```

The original 08B handoff passed the smoke scene and 79 targeted tests on Godot 4.8. The next suggested experiment keeps the feet and hip transfer fixed and varies the head, chest and arm recovery. Keep comparison renders and private character art out of the public game tree.
