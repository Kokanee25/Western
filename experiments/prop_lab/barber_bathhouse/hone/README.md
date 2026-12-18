# Salt Creek · Green water hone

**0.2096 × 0.0300 × 0.0500 m** in width × height × depth order. Use 1 instance.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| hone.glb | 912 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`box` (grain X), `stone`.

Use box and stone as a single solid article for gameplay. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 78](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=78) lists green water hones including 8¼ inches. I used that length for the boxed footprint.

The 50 mm width, 30 mm height, 1.6 mm wear depression, pine box construction and colour of the stone are interpretations. The visible stone is shortened to clear the ends of the box.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
