# Salt Creek · Main Street dirt and wagon tracks

A wagon leaves two tracks 1.55 m apart. On a hard patch one can disappear while the other digs into softer ground. Loose grit collects outside the tracks, especially toward the boardwalks. The lighter earth comes from a mix of dust and exposed stones under the existing light.

## Before and after

[![Morning and late afternoon on Main Street with the two ground treatments](./compare.jpg)](./compare.jpg)

| Native 1920 × 1080 | Before | After |
| --- | --- | --- |
| East, 10 am | [Original](../street/east.png) | [New ground](./east.png) |
| West, 10 am | [Original](../street/west.png) | [New ground](./west.png) |
| East, 4:45 pm | [Original](../street/east-late.png) | [New ground](./east-late.png) |

The [earlier street study](../street/README.md#how-the-frames-were-made) provides the originals and camera coordinates. Both runs used the same lens, viewport, weather, lighting settings and town region, including all seven detailed buildings. The railway and townsfolk were disabled. These are separate runs, so the horses and exposure can vary slightly. The PNGs come straight from Godot. The comparison sheet includes the same 896 × 312 pixel area at native scale from each morning east view.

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

The [short comparison](./morning.jpg) uses the first east frame from each run. The full gallery uses the second frame at each camera, as in the original study. The west view was taken about four game seconds earlier on the new run. The location marker and blank building lots are part of the original town.

The full scene ran on software Vulkan with [this version of the ground shader](https://github.com/Kokanee25/Western/blob/4012023a6e24aeebfee36d140740a0551cdbec02/lighting-1/earth/road.gdshaderinc). During capture the shader was simplified to share one call to the existing terrain function. A separate 896 × 504 Godot test of the two shader versions produced identical PNGs. Full street frames took several minutes each on this machine.

[Isolated Godot comparison](./test.jpg) · Both crops use one fixed sun and exposure to show the material without buildings casting shadows.

A clean Godot import preserved every channel of the source map and produced 13 mip levels below the original. Two apply and release cycles in Godot 4.7.2 preserved all 62 existing shader parameters on each material and restored both shader references. The lab uses Forward+ on desktop. Hardware frame time and wet-weather appearance have not been measured in this pass.
