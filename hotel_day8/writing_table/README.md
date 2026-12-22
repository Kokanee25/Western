# Salt Creek Hotel Â· Writing table with eight drawers

Suite parlour, near the French doors.. **1.220 Ã— 0.760 Ã— 0.690 m** in X Ã— Y Ã— Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) Â· [Side](previews/side_3m.jpg) Â· [Three-quarter](previews/three_quarter_3m.jpg) Â· [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 3,728 | 35 | 3 Ã— 1024Â² |
| 1 | 1,536 | 35 | 3 Ã— 1024Â² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `writing_table` with `pbr:writing_table`. Attach the baize to the top. Slide the centre and each of seven side drawers towards +Z with its own solid pull. Fracture walnut on the indicated axes. Keep the writing surface free for the S7 letter, which belongs to the story scene.

Grain directions appear in parentheses. `top` (X), `cloth`, `modesty` (X), `sill` (X), `foot_0` (X), `back_0` (Y), `pedestals` (Y), `side_0_2` (Y), `runner_0_0` (X), `drawers` (X), `drawers_pull_1`, `runner_0_1` (X), `file_0_1` (X), `file_0_1_pull_1`, `runner_0_2` (X), `file_0_2` (X), `file_0_2_pull_1`, `foot_1` (X), `back_1` (Y), `side_1_0` (Y), `side_1_2` (Y), `runner_1_0` (X), `file_1_0` (X), `file_1_0_pull_1`, `runner_1_1` (X), `file_1_1` (X), `file_1_1_pull_1`, `runner_1_2` (X), `file_1_2` (X), `file_1_2_pull_1`, `runner_1_3` (X), `file_1_3` (X), `file_1_3_pull_1`, `centre` (X), `centre_pull_1`

## Sources and interpretation

[D. B. H. Power, desk no. 2, c. 1886](https://archive.org/details/dbhpower00dbhp/page/n44/mode/1up) specifies 48 by 27 inches, walnut or other timber, cloth or enamel, a central drawer and seven flanking drawers including a deep book drawer. The 0.76 m height follows the brief. Green baize, turned brass pulls, ink spatter and a cigar scar on the near edge are my choices. Knee opening about 0.52 m across and 0.61 m high.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
