# Salt Creek · Folding razor

**0.1670 × 0.0233 × 0.0131 m** in width × height × depth order. Use 4 instances.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| razor.glb | 1,400 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`scales`, `blade`.

Supplied folded. Rotate blade around local Z through −180° to open. Keep the blade between the scales when closing. For a razor lying flat, roll the whole asset around X. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 79](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=79) lists the 6/8 inch blade. [Science Museum Group, A602720 Pt2](https://collection.sciencemuseumgroup.org.uk/objects/co147312/cut-throat-razor) records a Sheffield razor dated 1870–1910 with a 73 mm blade and 167 mm folded length. [A610608](https://collection.sciencemuseumgroup.org.uk/objects/co147079/cut-throat-razor) documents horn scales.

The first record has a 20 mm blade and bone scales. This version has the specified 19.05 mm height and horn. I retained the 73 mm blade and 167 mm closed envelope. The curve of the tang, hollow grind, pin spacing, open length and surface wear are interpretations.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Science Museum Group measurements and object data are CC0. No collection images were used. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
