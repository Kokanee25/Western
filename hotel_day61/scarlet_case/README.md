# Salt Creek Hotel · Scarlet presentation case

0.2550 × 0.2679 × 0.3042 m in X × Y × Z order. +Y up and +Z forward. The origin is at the centre of the base. Blender uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Parts | Maps |
|---|---:|---:|---|
| 0 | 1,364 | 28 | 3 × 1024² |

One shared material. Embedded sRGB albedo, linear ORM in occlusion, roughness, metallic order and OpenGL +Y normal for fine relief. Wear affects colour and roughness. Godot 4.7.2 previews use adjusted lenses at 1, 3 and 10 m to the subject.

## Suggested kit

Use `scarlet_case` with `pbr:scarlet_case`. Use a single pivot at lid. Rotate all lid_ parts with it by +1.86 radians around X to close. Keep the mirror a GlassProp. The companion fits at (0, 0.013, −0.057) and the French leaflet at (0, 0.015, 0.028). Gameplay and collision belong to integration.

`bottom` (X), `back` (X), `left` (Z), `front` (X), `right` (Z), `pad`, `end_cushion_1`, `end_cushion_3`, `bolster_0`, `bolster_1`, `bolster_2`, `ribbon`, `braid_1`, `braid_3`, `buckle`, `hinge_1`, `hinge_3`, `lid` (X), `lid_rear` (X), `lid_left` (Z), `lid_front` (X), `lid_right` (Z), `lid_lining`, `lid_surround`, `lid_mirror`, `lid_braid_1`, `lid_braid_3`, `lid_clasp`

Grain axes, where applicable, are shown in parentheses and carried by child empties.

## Evidence and interpretation

[Lined case, circa 1860](https://www.sellingantiques.co.uk/1043332/small-antique-lined-jewellery-box-english-keepsake-case-victorian-circa-1860/) gives 255 × 215 × 80 mm closed with a narrow rear bay. [Victorian fitted case account](https://www.irishtimes.com/life-and-style/homes-and-property/fine-art-antiques/yes-yes-yes-it-s-a-victorian-era-irish-sex-toy-1.3053816) informs the scarlet lining, mirror and leather. The dating is broad. The lid is shown open, so the box body defines the origin. New layout, fastenings, finish and proportions of lining. The hinged mirror is an unlit reflective material. Set up reflections during integration.

The linked collections are references only. Catalogue facts and measurements only. No source imagery or fonts are embedded. Original geometry, decoration and maps made for Salt Creek. Only original art is embedded. No third-party files were used. No third-party asset licence applies.
