# Salt Creek Hotel Â· Marble washstand with end rails

Suite bedroom, by the window.. **0.910 Ã— 0.776 Ã— 0.480 m** in X Ã— Y Ã— Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) Â· [Side](previews/side_3m.jpg) Â· [Three-quarter](previews/three_quarter_3m.jpg) Â· [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 3,516 | 27 | 3 Ã— 1024Â² |
| 1 | 1,352 | 27 | 3 Ã— 1024Â² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `marble_washstand` with `pbr:marble_washstand`. Use the X-grain bars as outriggers. Each Z-grain towel spindle bridges the two bars on its end. Keep the bolts and pulls solid. Swing the two doors on the outer Y pivots with their knobs. Pull the drawer along +Z. Fracture walnut with the grain and split the splash and the top across their slabs.

Grain directions appear in parentheses. `top`, `splash`, `plinth` (X), `rear` (Y), `carcass` (Y), `pilaster_1` (Y), `bars` (X), `bolt_1_1`, `bar_1_2` (X), `bolt_1_2`, `towel_spindle_1` (Z), `doors` (Y), `doors_knob`, `side_right` (Y), `pilaster_2` (Y), `bar_2_1` (X), `bolt_2_1`, `bar_2_2` (X), `bolt_2_2`, `towel_spindle_2` (Z), `doors_right` (Y), `doors_right_knob`, `shelf` (X), `batten_0` (X), `batten_1` (X), `drawer` (X), `drawer_pull_1`

## Sources and interpretation

[Lewisburg chamber sets, pp. 3–16, c. 1880s](https://archive.org/details/catalogueofoakch00lewi/page/n6/mode/2up) show tops through 36 by 19 inches. [Power, black walnut chamber set 56, c. 1886](https://archive.org/details/dbhpower00dbhp/page/n8/mode/1up) shows the stone splash and the combination commode. The brief calls for two hinged leaves instead of extra small drawers. Slab surface at 0.746 m and splash at 0.776 m keep both heights within the requested tolerance. Low splash, turned end fittings, water traces and splayed door feet are original. Basin and pitcher are loose dressing outside the furniture envelope.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
