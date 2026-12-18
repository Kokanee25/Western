# Salt Creek · Barber chair

**0.6477 × 1.0541 × 0.9144 m** in width × height × depth order. Use 2 instances.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| barber_chair.glb | 5,824 | 1024² | 1024² |
| barber_chair_LOD1.glb | 2,662 | 1024² | 1024² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`base` (grain Y), `seat` (grain X), `back` (grain Y), `arm_l` (grain Z), `arm_r` (grain Z), `headrest`, `footstool` (grain X).

Translate headrest along +Y for adjustment. Walnut groups have grain markers. The upholstery, nails and brass facing travel with their named parts. Separate the sheet by connectivity for a dent effect. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Smithsonian National Museum of American History, 1981.0740.07](https://americanhistory.si.edu/collections/object/nmah_669927), ca. 1888–93, records walnut, pile fabric and brass, with overall measurements 41½ × 36 × 25½ in. I used these as height, depth and width, respectively. See also [Smithsonian collections record](https://collections.si.edu/search/results.htm?fq=place%3A%22United+States%22&q=%22Hairstyles%22). [Kochs 1884, p. 17](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=17) shows the earlier No. 3 with pierced arm supports and plush. [Kochs 1884, p. 14](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=14) shows the related foot platform.

The museum date range overlaps the late 1880s. It does not establish an 1882 date. The measured envelope is used in place of the brief’s approximate 1.20 m height. The 0.470 m seat, frame sections, crimson mohair wear, brass sheet, tack pattern and headrest adjustment are interpretations. The frame stands on the floor without anchors.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. The museum reference supplies factual measurements only. No museum images or catalogue prose are reproduced. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
