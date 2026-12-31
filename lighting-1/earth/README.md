# Salt Creek · Main Street dirt and wagon tracks

A wagon leaves two tracks 1.55 m apart. On a hard patch one can disappear while the other digs into softer ground. Loose grit collects outside the tracks, especially toward the boardwalks. The lighter earth comes from a mix of dust and exposed stones under the existing light.

## Compare in Godot

Launch the Valley in Godot 4.7 with the Real look. These commands keep the same lighting, painted wood and glass.

| Street | Command from the project root |
| --- | --- |
| New dirt and wheel wear | `godot --path . -- --world=valley --real` |
| Previous ground | `godot --path . -- --world=valley --real --ground=previous` |

The whole experiment still switches off with the backslash key. That also restores the lighting, so use the launch option above for a ground-only comparison.

## What changes

- [wear.png](./wear.png) covers a single 256 × 16 m strip centred on the road. Red holds the relief profile, green the traffic mask, blue the dust and alpha the exposed grit. Each texel spans 3.125 cm. The PNG carries data, so viewing it as an ordinary colour image will make parts look transparent.
- [The street shader](./road.gdshaderinc) uses that profile for the existing parallax, normal and sun shadow calculations. It blends the game's [dirt](https://polyhaven.com/a/dirt) and [rocky trail](https://polyhaven.com/a/rocky_trail) scans from Poly Haven (CC0). Rain, footprints and the darkening of dug ground still run after the soil blend.
- [The material controller](./road.gd) builds a variant of the Valley shader in memory for the two terrain materials. It uses the original road profile outside Main Street. If the expected shader hooks change it skips the pass and logs a warning. The original shader is restored on release. There are no edits to terrain geometry, collision, buildings, lights or gameplay.

The game loads the baked texture directly. To regenerate it offline with NumPy, SciPy and Pillow installed, run `python3 lighting-1/earth/bake.py`. The seed, map bounds and wheel spacing are in [bake.py](./bake.py). Keep lossless import, mipmaps on and alpha border repair off. The texture occupies about 21.3 MiB with mipmaps.

## Checks

[Isolated Godot comparison](./test.jpg) · Both crops use one fixed sun and exposure to show the material without buildings casting shadows.

A clean Godot import preserved every channel of the source map and produced 13 mip levels below the original. Two apply and release cycles in Godot 4.7.2 preserved all 62 existing shader parameters on each material and restored both shader references. The lab uses Forward+ on desktop. Hardware frame time and wet-weather appearance have not been measured in this pass.
