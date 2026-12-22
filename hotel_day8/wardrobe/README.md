# Salt Creek Hotel Â· Walnut wardrobe with a key

One in room 4 and one in the suite bedroom.. **1.400 Ã— 2.290 Ã— 0.560 m** in X Ã— Y Ã— Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) Â· [Side](previews/side_3m.jpg) Â· [Three-quarter](previews/three_quarter_3m.jpg) Â· [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 4,236 | 19 | 3 Ã— 2048Â² |
| 1 | 1,748 | 19 | 3 Ã— 2048Â² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `wardrobe` with `pbr:wardrobe`. Mount both door groups on their outside Y pivots with the escutcheons and inserted key following the leaves. The pull pair travels with the lower drawer along +Z. Split walnut along the marked axes, retain solid brass. Leave clearance for a 0.56 m swing.

Grain directions appear in parentheses. `carcass` (Y), `pilaster_1` (Y), `hinges_0`, `carcass_right` (Y), `pilaster_2` (Y), `hinges_1`, `rear` (Y), `plinth` (X), `floor` (X), `drawer` (X), `drawer_pull_1`, `drawer_pull_2`, `coat_rail` (X), `doors` (Y), `escutcheon_0`, `doors_right` (Y), `escutcheon_1`, `key`, `cornice` (X)

## Sources and interpretation

[Wanamaker, 1887, p. 66, no. 5161a](https://archive.org/details/wanamakersfurnit00john/page/n59/mode/1up) documents black walnut, burl panels and 55 inches across. Height and depth follow the brief’s estimates. The engraved case has two lower fronts. Here a single long drawer meets the brief. The bookmatched figure, rail, lock furniture, key left in place and four floral bosses are original. The paired panels share a pattern but occupy distinct UVs.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
