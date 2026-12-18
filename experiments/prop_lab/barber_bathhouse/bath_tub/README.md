# Salt Creek · Copper-lined bath

**1.6800 × 0.4826 × 0.6096 m** in width × height × depth order. Use 2 instances.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| bath_tub.glb | 4,378 | 1024² | 1024² |
| bath_tub_LOD1.glb | 1,908 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`side_front` (grain X), `side_back` (grain X), `end_head` (grain Z), `end_foot` (grain Z), `rim` (grain X), `liner`, `cock`.

The side walls, end walls and rim use separate grain-marked groups. The plug travels with the liner. Copper denting and draining need a game-side damage system. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 55](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=55) lists copper tubs and fittings. [Kochs 1888, p. 105](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=109) provides the pine-cased tub reference. The specified 5½ ft × 24 in × 19 in size is used, plus the nail heads.

The head is −X, foot +X. I used 28 mm pine sides, a rounded, sloping sheet-copper interior, turned-over rim, plug and a worn nickel valve. Folds and shell thickness are exaggerated for reliable rendering. The internal profile gives approximately 300 L to the rim. No water is modelled.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
