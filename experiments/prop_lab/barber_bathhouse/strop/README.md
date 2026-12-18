# Salt Creek · Hanging strop

**0.0575 × 0.6904 × 0.0190 m** in width × height × depth order. Use 2 instances.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| strop.glb | 2,360 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`leather`, `canvas`, `handle`, `swivel`.

The top mounting point is about 0.67 m above the grip end. Both strip pivots lie at the upper clamp. The handle and swivel are independent. Attach a constraint or cloth solution in game for swinging. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Flagstaff Hill Maritime Museum and Village, 3720](https://victoriancollections.net.au/items/58b8ccb4d0ceee1c508d75fb) records a 69 × 5.75 × 2 cm hanging strop with swivel, catalogued as early 19th century. [Kochs 1884, p. 78](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=78) lists a leather and canvas double strop.

The museum example has two leather faces. This version uses the specified canvas reverse, brass, slightly bowed strips and a shaped leather grip. The longer measured example takes precedence over the 60 cm estimate.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. The museum reference supplies factual measurements only. No museum images or catalogue prose are reproduced. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
