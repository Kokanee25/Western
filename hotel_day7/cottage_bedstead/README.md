# Salt Creek Hotel Â· Cottage bedstead

Six placements across the landlady’s room and rooms 1–5. **1.320 Ã— 1.500 Ã— 1.980 m** in X Ã— Y Ã— Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) Â· [Side](previews/side_3m.jpg) Â· [Three-quarter](previews/three_quarter_3m.jpg) Â· [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 5,952 | 22 | 3 Ã— 2048Â² |
| 1 | 2,424 | 22 | 3 Ã— 2048Â² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `cottage_bedstead` with `pbr:cottage_bedstead`. Use WoodFracture on the marked ash and pine members. The bed faces the foot end. Treat the ticking mattress as a loose cloth body. Leave the slats independent under it.

Grain directions appear in parentheses. `headboard_left` (Y), `headboard_right` (Y), `headboard` (Y), `crest` (X), `footboard_left` (Y), `footboard_right` (Y), `footboard` (Y), `foot_cap` (X), `rails` (Z), `rail_right` (Z), `slats` (X), `slat_02` (X), `slat_03` (X), `slat_04` (X), `slat_05` (X), `slat_06` (X), `slat_07` (X), `slat_08` (X), `slat_09` (X), `slat_10` (X), `slat_11` (X), `mattress`

## Sources and interpretation

[Collin, Arnold & Sisson, 1883, printed pp. 11–12](https://archive.org/details/revisedcatalogue00coll/page/n14/mode/2up) gives full-size beds a 50-inch slat measure. The plain boarded bed and its shaped head informed the silhouette. The brief sets the height at 1.50 m, slightly above the 4 ft 10 in example.

The panel layout, paired moulded caps, turned posts, varnished ash finish, chipped feet, eleven slats and pinstriped ticking are original choices.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
