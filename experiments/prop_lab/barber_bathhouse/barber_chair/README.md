# Salt Creek · Barber chair

**0.6477 × 1.0541 × 0.914408 m** in X × Y × Z order. LOD0 5,916 triangles. LOD1 2,722 triangles (46.0%). 22 mesh objects. One shared 1024 × 1024 sRGB albedo PNG and one 1024 × 1024 linear ORM PNG (occlusion, roughness, metallic). Maps are embedded in each GLB and packed in the editable LOD0 Blender source.

+Y up and +Z front in glTF. Origin on the floor at base centre. Left and right are seen from the front. No collision, cameras, lights or gameplay scripts.

## Assembly

The Smithsonian envelope and 0.470 m seat height are unchanged. The chair has an open stand with four shaped legs. The four original side and end rails become `base_front`, `base_back`, `base_l` and `base_r`. The original lower seat board becomes `base_top`. The four legs, four lower stretchers and iron cross pin are independent. Turned ornaments stay with their legs. The seat, back, arms and footstool retain their names.

`headrest` is the iron slide and adjuster. `headrest_frame` is a fitted walnut backing board. `headrest_plush` is the original worn pad. Move all three together along Y when adjusting height. For damage, send only the walnut backing through the wood splitter. The added backing uses spare atlas space.

## Suggested kit entry

[Exploded assembly](previews/assembly_3m.jpg) · [Assembled](previews/three_quarter_3m.jpg)

Use `members` with `pbr:barber_chair` and drawn bounds. Each row names the member ID and the same mesh part in `barber_chair`. Use the prop-space bounding box for size and centre. The axis column identifies the Grain_ child and grain_axis metadata in glTF coordinates. Each tagged member splits along its longest dimension. Treat untagged fittings and stone separately.

| Mesh / ID | Role | Material | Grain | LOD0 | LOD1 |
| --- | --- | --- | --- | ---: | ---: |
| `leg_back_l` | leg | walnut | Y | 248 | 128 |
| `leg_front_l` | leg | walnut | Y | 248 | 128 |
| `base_l` | base | walnut | Z | 60 | 12 |
| `stretcher_l` | rail | walnut | Z | 60 | 12 |
| `leg_back_r` | leg | walnut | Y | 248 | 128 |
| `leg_front_r` | leg | walnut | Y | 248 | 128 |
| `base_r` | base | walnut | Z | 60 | 12 |
| `stretcher_r` | rail | walnut | Z | 60 | 12 |
| `base_front` | base | walnut | X | 60 | 12 |
| `stretcher_front` | rail | walnut | X | 36 | 16 |
| `base_back` | base | walnut | X | 60 | 12 |
| `stretcher_back` | rail | walnut | X | 36 | 16 |
| `cross_pin` | fitting | iron | — | 36 | 16 |
| `base_top` | top | walnut | X | 92 | 60 |
| `seat` | seat | walnut | X | 504 | 280 |
| `back` | frame | walnut | Y | 672 | 368 |
| `arm_l` | rail | walnut | Z | 720 | 316 |
| `arm_r` | rail | walnut | Z | 720 | 316 |
| `footstool` | base | walnut | X | 1124 | 452 |
| `headrest` | fitting | iron and brass | — | 368 | 146 |
| `headrest_frame` | frame | walnut | X | 92 | 60 |
| `headrest_plush` | fitting | plush | — | 164 | 92 |

## References and interpretation

[Smithsonian National Museum of American History, 1981.0740.07](https://americanhistory.si.edu/collections/object/nmah_669927), ca. 1888–93, records walnut, pile fabric and brass, with overall measurements 41½ × 36 × 25½ in. I used these as height, depth and width, respectively. See also [Smithsonian collections record](https://collections.si.edu/search/results.htm?fq=place%3A%22United+States%22&q=%22Hairstyles%22). [Kochs 1884, p. 17](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=17) shows the earlier No. 3 with pierced arm supports and plush. [Kochs 1884, p. 14](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=14) shows the related foot platform.

The museum date range overlaps the late 1880s. It does not establish an 1882 date. The measured envelope is used in place of the brief’s approximate 1.20 m height. The 0.470 m seat, frame sections, crimson mohair wear, brass sheet, tack pattern and headrest adjustment are interpretations. The frame stands on the floor without anchors.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. The museum reference supplies factual measurements only. No museum images or catalogue prose are reproduced. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
