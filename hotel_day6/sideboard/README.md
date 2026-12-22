# Salt Creek Hotel · Dining room sideboard

Two in the dining room. **1.220 × 1.780 × 0.560 m** in X × Y × Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 4,872 | 27 | 3 × 2048² |
| 1 | 1,988 | 27 | 3 × 2048² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `sideboard` with `pbr:sideboard`. Use WoodFracture for the walnut parts. Doors turn at their outer edges. Pair their knobs with the corresponding door. Group pulls by drawer prefix and slide the drawers toward +Z. The slab fractures across and the mirror uses GlassProp. Reflections beyond the environment map are up to the game.

Grain directions appear in parentheses. `carcass` (Y), `right_side` (Y), `plinth` (X), `rear` (Y), `stile_1` (Y), `stile_3` (Y), `shelf` (X), `bearers` (X), `doors` (Y), `doors_knob`, `doors_right` (Y), `doors_right_knob`, `linen_drawer` (X), `linen_drawer_pull_1`, `linen_drawer_pull_2`, `drawer_1` (X), `drawer_1_pull_1`, `drawer_2` (X), `drawer_2_pull_1`, `slab`, `back` (Y), `mirror`, `rack_1` (X), `rack_2` (X), `standard_1` (Y), `standard_3` (Y), `crest` (X)

## Sources and interpretation

[D. B. H. Power, c. 1886, No. 24](https://archive.org/details/dbhpower00dbhp/page/n44/mode/1up) shows a 48-inch case, paired upper drawers, a long linen drawer, cupboard and optional upper mirror. The magnified engraving reads 48 × 76 inches. The supplied brief reads 48 × 70. This model honours the requested 1.78 m height and inferred 22-inch depth.

The dark slab with pale veins, glass rings, turned brackets, floral carving and bright brass handles are original. The lower panel takes a carved motif. The upper glass is a silvered PBR surface.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
