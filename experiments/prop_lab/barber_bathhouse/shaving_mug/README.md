# Salt Creek · Shaving mug

**0.0960 × 0.0900 × 0.1358 m** in width × height × depth order. Use 16 instances.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| shaving_mug.glb | 1,484 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`cup`, `soap`.

cup includes the handle and gilding. soap is separate. Letter the blank oval on the +Z face using the game’s per-customer system. The shared atlas stays unlettered. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 58](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=58) documents medium mugs, gilt lettering and placement opposite the handle. The supplied p. 77 reference shows clippers in this scan. [Kochs 1888, p. 116](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=120) lists gold bands and wreaths.

I used a 96 mm cup diameter and 90 mm height. The handle increases total depth to about 136 mm, which fits the case facing backward. The oval, fine glaze checks, soap ring and worn cake are original interpretations.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
