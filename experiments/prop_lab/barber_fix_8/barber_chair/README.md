# Salt Creek · Barber chair · 08

Review asset for the Barber & Bathhouse. Combines the worn oxblood mohair of the fitted chair with pierced grips, beaded walnut rails and a sheet-brass foot platform. The new back has eight covered buttons. The rolled seams, compressed arm fronts, worn seat lip, varnish scratches and two scuffed boot paths use a common atlas.

[Chair](previews/chair.jpg) · [Grip](previews/chair_grip.jpg) · [Back](previews/chair_tuft.jpg) · [Footstool](previews/chair_brass.jpg) · [Exploded assembly](previews/assembly_3m.jpg)

## Fit and import

**0.6477 × 1.0541 × 0.914408 m** in X × Y × Z order. Seat height 0.470 m. Metres, +Y up, +Z front in glTF, floor origin at base centre. No collision, cameras, lights or scripts.

| File | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| `barber_chair.glb` | 5,976 | 22 | 3 × 1024² |
| `barber_chair_LOD1.glb` | 2,496 (41.8%) | 22 | Same atlas |

One material. Albedo is sRGB. ORM is linear with R occlusion, G roughness and B metallic. The tangent-space normal is linear OpenGL +Y. Both GLBs include tangents and all three PNGs. The editable LOD0 Blender file packs the same maps. Replace mesh and maps together because the UV layout changed. Use the supplied normal map for the seam and grain relief.

The 22 names, part bounds, origins and grain tags match the existing kit at each LOD. The footstool keeps its outer dimensions while the brass platform replaces the padded step. For damage, turnings stay with their members and the upholstery buttons stay with the back. Move the iron slide, walnut backing and pad together when adjusting the headrest.

## Suggested kit entry

Retain the existing `members` mapping and `pbr:barber_chair`. Each grain axis identifies the Grain_ child and grain_axis metadata along the longest side. Use the prop-space bounds of each named mesh.

| Mesh / ID | Role | Material | Grain | LOD0 | LOD1 |
| --- | --- | --- | --- | ---: | ---: |
| `leg_back_l` | leg | walnut | Y | 196 | 92 |
| `leg_front_l` | leg | walnut | Y | 196 | 92 |
| `base_l` | base | walnut | Z | 60 | 12 |
| `stretcher_l` | rail | walnut | Z | 28 | 12 |
| `leg_back_r` | leg | walnut | Y | 196 | 92 |
| `leg_front_r` | leg | walnut | Y | 196 | 92 |
| `base_r` | base | walnut | Z | 60 | 12 |
| `stretcher_r` | rail | walnut | Z | 28 | 12 |
| `base_front` | base | walnut | X | 28 | 12 |
| `stretcher_front` | rail | walnut | X | 36 | 16 |
| `base_back` | base | walnut | X | 28 | 12 |
| `stretcher_back` | rail | walnut | X | 36 | 16 |
| `cross_pin` | fitting | iron | — | 36 | 16 |
| `base_top` | top | walnut | X | 92 | 60 |
| `seat` | seat | walnut, plush and brass | X | 472 | 216 |
| `back` | frame | walnut, plush and brass | Y | 976 | 368 |
| `arm_l` | rail | walnut, plush and brass | Z | 840 | 352 |
| `arm_r` | rail | walnut, plush and brass | Z | 840 | 352 |
| `footstool` | base | walnut and brass | X | 1184 | 448 |
| `headrest` | fitting | iron and brass | — | 192 | 60 |
| `headrest_frame` | frame | walnut | X | 92 | 60 |
| `headrest_plush` | fitting | plush | — | 164 | 92 |

## References and interpretation

[Smithsonian National Museum of American History, 1981.0740.07](https://americanhistory.si.edu/collections/object/nmah_669927), ca. 1888–93, records walnut, pile fabric and brass, with overall measurements 41½ × 36 × 25½ in. I used these as height, depth and width, respectively. See also [Smithsonian collections record](https://collections.si.edu/search/results.htm?fq=place%3A%22United+States%22&q=%22Hairstyles%22). [Kochs 1884, p. 17](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=17) shows the earlier No. 3 with pierced arm supports and plush. [Kochs 1884, p. 14](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=14) shows the related foot platform.

The museum date range overlaps the late 1880s. It does not establish an 1882 date. The measured envelope is used in place of the brief’s approximate 1.20 m height. The 0.470 m seat, frame sections, oxblood colour, covered buttons, wear, rail profiles, brass sheet, tack pattern and headrest adjustment are interpretations. The frame stands on the floor without anchors.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. The museum reference supplies factual measurements only. No museum images or catalogue prose are reproduced. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot 4.7.2 studio previews use camera-to-target distances in metres with framing adjusted for inspection. The review uses a separate daylight setup. Final colour and highlights need a check in the valley.
