# Salt Creek · Portable washstand

**0.7620 × 1.0165 × 0.5150 m** in width × height × depth order. Use 1 instance.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| barber_washstand.glb | 5,792 | 1024² | 1024² |
| barber_washstand_LOD1.glb | 2,326 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`cabinet` (grain Y), `door` (grain Y), `slab_top`, `splash`, `basin`, `tank`.

Rotate door around Y at the outer left hinge. The cock travels with tank. Basin, marble top and splash are three separate closed meshes. The tank geometry is a visual proxy for the water system. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 43](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=43) shows the $35 one-bowl portable fixture with tank. [Kochs 1884, p. 56](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=56) gives a 20 × 30 inch, 1¼ inch marble slab, 14 inch bowl and 8 inch back. [Kochs 1888, p. 63](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=67) provides the 40 inch work-stand height used as a proxy.

To fit the requested overall height, the tinned reservoir is inside the lower cabinet. The portable engraving shows an upper enclosure. This model needs a game-side water supply for pressure. The slab has a true circular opening. The splash rises 0.2032 m and the counter is 0.81325 m above the floor. The valve, pipe routing and finish are interpretations.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
