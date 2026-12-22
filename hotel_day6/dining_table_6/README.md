# Salt Creek Hotel · Oval extension table

Six in the dining room. **1.830 × 0.740 × 1.120 m** in X × Y × Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 5,808 | 11 | 3 × 2048² |
| 1 | 2,288 | 11 | 3 × 2048² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `dining_table_6` with `pbr:dining_table_6`. Use WoodFracture for the rigid ash members. The top is one fracture member with leaf seams. Lift cloth as an independent solid linen shell. Couple the six place_setting instances to it in game when pulled. Place dishes on the upper plane at 0.740 m.

Grain directions appear in parentheses. `top` (X), `cloth`, `rails` (X), `end_1` (Z), `end_3` (Z), `runners` (X), `legs` (Y), `legs_2` (Y), `legs_3` (Y), `legs_4` (Y), `legs_5` (Y)

## Sources and interpretation

[Collin, Arnold & Sisson, 1883, No. 31 engraving](https://archive.org/details/revisedcatalogue00coll/page/n28/mode/1up) and [printed p. 27](https://archive.org/details/revisedcatalogue00coll/page/n30/mode/1up) give an oval 44-inch bed, 15-inch leaf and six-foot length option. [Mason, 1881, printed p. 16](https://archive.org/details/illustrated00john/page/n17/mode/1up) corroborates the extension sizes. The 29-inch height is inferred in the brief.

The table is shown extended. The 24 mm ash top, centre support, turned profile, woven border, pleats and small gravy spill are original interpretations. The folds flare towards the hem, leaving the turned toes just visible.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
