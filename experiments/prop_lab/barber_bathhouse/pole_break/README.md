# Salt Creek | Barber pole destruction test

Open project.godot in Godot 4.7.2 and press F5. The first run plays all three tests and leaves the final debris on the boardwalk. This is a standalone prototype. No change to the original prop or main game is required.

| Control | Action |
| --- | --- |
| 1 | Select the close-up. Click the striped section to place hits. |
| 2 | Apply a lateral impulse to a fresh pole. |
| 3 | Trigger a full breakup on a fresh pole. |
| R | Restart the selected test. |
| Space | Replay all tests. |
| S | Toggle half speed. |
| Esc | Exit. |

## What is being tested

- Bullet strikes leave up to six surface marks and eject tapered slivers. The holes are shader effects. No penetration or projectile simulation is included.
- Side impact applies an impulse to the complete sign. The position of the descending ball triggers a neck fracture just above the deck. The base with its stump, striped shaft and ball inherit the rigid body's motion. An additional separation impulse frees the ball. The hit represents a body collision. There is no character in the test.
- Full break is a deliberately severe, scripted stress test. It releases four split lengths of shaft, the ball, twelve side boards, two mouldings and chips. The heel stays on the lid. The fracture lines are prepared in advance. Gravity, bounce, sliding, rolling and contacts run in Jolt at a target 120 steps per simulated second. This does not calculate wood stress or generate arbitrary cracks.
- Masses, forces, surface response and the breaking trigger are artistic tuning values. Collision proxies belong only to the test. The review movie uses half speed during the two big breaks.

## Project contents

The intact model in intact.bin is the original Salt Creek barber_pole.glb with a different extension for direct runtime loading. splits.bin holds the pre-cut meshes with exterior UVs fitted to the same atlas. pine.bin and timber.bin are original PNGs for break faces and the test set. The PCM files contain original nonmusical impact and wood sounds. No external game assets or music are required. The test storefront is temporary scenery.

shop.gd loads the visuals, sounds and stage. test.gd handles the controls, damage states and physics. For a desktop export include *.bin and *.pcm in the non-resource file filters. The editor playtest loads them directly.
