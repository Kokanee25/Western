# Salt Creek · Cold-water tank

**1.0864 × 1.2192 × 1.0864 m** in width × height × depth order. Use 1 instance.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| cold_water_tank.glb | 5,580 | 1024² | 1024² |
| cold_water_tank_LOD1.glb | 2,504 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

stave_01–stave_28 (grain Y), `bottom` (grain X), `hoops`, `lid` (grain X), `cock`.

stave_01 through stave_28 are separate solids. Raise lid along Y. The bottom, hoops and cock remain separate. There is no fluid simulation. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 55](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=55) lists a 200 US gallon pine tank with iron hoops, 3 ft 7 in across and 4 ft tall. 200 US gallons is approximately 757 L.

I used 28 tapered staves, about 42 mm radial thickness, six hoops, a seven-board top and a diagonal brass cock. The lime line sits near 1.09 m. The internal taper and bottom position put the nominal fill near 757 L. The taper, fixture position, cover and stain patterns are inferred.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
