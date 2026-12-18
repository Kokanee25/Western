# Salt Creek · Regulars’ mug case

**0.5842 × 1.0668 × 0.1840 m** in width × height × depth order. Use 1 instance.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| mug_case.glb | 5,620 | 1024² | 1024² |
| mug_case_LOD1.glb | 1,926 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at centre of the back. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`carcass` (grain Y), `shelves` (grain X), `crest` (grain X).

Wall origin at centre of back, front +Z. Mug seats are 0.138 m apart horizontally and 0.159 m vertically. First shelf surface is at local Y −0.509 m. Keep handles facing the back. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 31](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=31) shows a solid-divider design. [Kochs 1888, p. 60](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=64) describes the 20-hole strip version, 3 ft 6 in × 1 ft 11 in, including the carved top.

I used the printed outer size, front strips and a four-wide, five-high grid. Clear openings are approximately 129 × 148 mm, with about 165 mm behind the front edge. This reconciles the 1888 5¾ × 5 inch openings with the earlier, larger dimensions in the brief. Total depth is 184 mm including the projecting ornament. Finials and incised ornament are original.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
