# The Lark · Salt Creek Barber & Bathhouse

The new kit ID is `barber_clock`. This supersedes the static barber’s clock locally for review. Leave the New Occidental’s `wall_clock` intact. No game scripts are replaced.

## Install in the game

The kit definition, model, maps and import settings are already in assets/props in this checkout. Import with Godot 4.7.2. The game needs its existing PropKit, KitProp, DayCycle, WallClock, structural members and sound system. Place one instance using the kit. The bare GLB is an authoring rest pose.

```gdscript
var clock = PropKit.spawn(&"barber_clock")
clock.position = Vector3(0, 1.865, 0.002)
add_child(clock)
```

This example uses the study wall at Z = 0, front facing +Z. Use the wall’s local transform in the level. Both nail points need supporting wall geometry on the WORLD layer. Lowering the origin to floor height would bury the pendulum. Do not also place a static mesh.

## Build

0.42545 × 0.59690 × 0.11430 m (W × H × D). glTF +Y up, +Z front. Origin at back centre. Packed Blender LOD0 source, 29 meshes. The standalone files have no collision or lights. The kit creates the round dial pane and lower rectangular glass separately using the game’s glass material, plus the structural members the game needs for damage.

| Mesh | Triangles | Maps |
| --- | ---: | --- |
| barber_clock.glb | 3,924 | 1024² sRGB albedo, 1024² linear ORM |
| barber_clock_LOD1.glb | 1,496 | same atlas, 38.1% of full detail |

The live kit uses LOD0. LOD1 is supplied for optional distant rendering. Each wooden mesh has a grain marker. Structural collision follows the game’s box members, including approximate corners on the octagon and circular glass. Moulding, bezel, winding square and dial ride the dial board. A broken case can release the glass, rails and pendulum box. The service slip travels with the lower back.

## Mechanism and checks

Hour and Minute start at XII. Seconds has a separate centre. The four pendulum parts swing 4.2° to either side on a 1.106 s period derived from 0.304 m effective length. The local tick has a 6 m hearing limit. Town hours and minutes use DayCycle. The seconds pointer follows the mechanical beat in real seconds. The stock script stops the clock upon a hit within the works, dial board break or fall. It preserves the time on an intact dial.

Tested via a temporary resource overlay with the existing game snapshot in Godot 4.7.2. To repeat after import from the project root, run `godot --headless --path . --script <absolute-path-to-check_barber_clock.gd> -- .`. The test mounts three clocks on a temporary wall. It checks simulated hits and calls the actual member break and fall routines. It does not fire a weapon.

The 12 neutral views use adjusted framing at 1, 3 and 10 m. Shop images show the posed model on the temporary set. previews/runtime.jpg shows the game kit. The review movie stays local. In-game distance mixing was not auditioned.

## Evidence and authorship

[The Henry Ford, Drop Octagon Type Wall Clock, 00.50.194](https://www.thehenryford.org/collections/explore/artifact/166687) records a 16¾ × 23½ × 4½ inch wood and metal example dated 1871–1900. [W. A. Rogers, Standing Rock barber shop, 1879](https://www.loc.gov/item/90712202/) supplies shop context. Reference facts only. No historical illustration or commercial artwork is embedded.

The Lark name, bird ornament, hand-drawn lettering, oxblood seconds pointer, winding details, sunburst bob, finish and June 1882 service slip are fictional design choices. The date presumes the pictured visit takes place after that service. All geometry and graphic materials are original to this asset. No third-party assets or fonts. Review-only shop furniture comes from the earlier Salt Creek build. The clock contract and preview tick come from the user’s existing Salt Creek project and remain project material.
