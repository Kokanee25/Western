# Salt Creek Hotel Â· Italian marble bureau and swing glass

Suite bedroom, facing away from room 4.. **1.170 Ã— 1.730 Ã— 0.560 m** in X Ã— Y Ã— Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) Â· [Side](previews/side_3m.jpg) Â· [Three-quarter](previews/three_quarter_3m.jpg) Â· [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 4,744 | 30 | 3 Ã— 1024Â² |
| 1 | 2,028 | 30 | 3 Ã— 1024Â² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `marble_dresser` with `pbr:marble_dresser`. Slide each drawer with its bright brass pulls towards +Z. The glass, frame and crown share the horizontal pivot at Y 1.284 m and Z −0.176 m. Keep the standards fixed. Use GlassProp on the glass with scene reflections. Break marble across the slab, split walnut along its grain.

Grain directions appear in parentheses. `carcass` (Y), `pilaster_1` (Y), `heel_1` (Y), `side_right` (Y), `pilaster_2` (Y), `heel_2` (Y), `plinth` (X), `rear` (Y), `runner_1` (X), `drawers` (X), `drawers_pull_1`, `drawers_pull_2`, `runner_2` (X), `drawer_2` (X), `drawer_2_pull_1`, `drawer_2_pull_2`, `runner_3` (X), `drawer_3` (X), `drawer_3_pull_1`, `drawer_3_pull_2`, `runner_4` (X), `top`, `gallery` (X), `standards` (Y), `pivot_1`, `standard_right` (Y), `pivot_2`, `glass`, `frame` (Y), `crown` (X)

## Sources and interpretation

[D. B. H. Power, set 56, c. 1886](https://archive.org/details/dbhpower00dbhp/page/n8/mode/1up) documents a 5 ft 8 in bureau, 24 by 20 inch glass, burl panels, brass pulls and Italian marble. [Lewisburg chamber sets, pp. 3–16, c. 1880s](https://archive.org/details/catalogueofoakch00lewi/page/n6/mode/2up) inform the slab envelope up to 46 by 22 inches. The plate is 609.6 by 508 mm in landscape orientation. The pivot finials, centre crown, warm veins and twin lamp-foot traces are original.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
