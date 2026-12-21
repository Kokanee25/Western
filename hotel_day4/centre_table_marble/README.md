# Salt Creek Hotel · Oval marble centre table

Two placements in the parlour and suite parlour. Origin at floor centre. **0.790 × 0.710 × 0.610 m** in X × Y × Z order. +Y up, +Z forward. The packed Blender source uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | PNGs |
| --- | ---: | ---: | --- |
| 0 | 5,532 | 7 | 3 × 1024² |
| 1 | 2,210 | 7 | 3 × 1024² |

Use LOD1 past 10 m. Both levels share the same material. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. A linear OpenGL +Y normal holds shallow decorative relief. Wear uses albedo and roughness.

## Suggested kit

Use `centre_table_marble` with `pbr:centre_table_marble`. Use WoodFracture for pedestal, apron and each radial leg. The first support is feet. The others use numbered suffixes. Each rosette and raised rib stays with its leg. Treat top as independent stone with a transverse fracture.

Grain axes appear in parentheses. The parts are `top`, `apron` (X), `pedestal` (Y), `feet` (X), `feet_2` (X), `feet_3` (X), `feet_4` (X).

## Sources and interpretation

[Cooper & Hall, 1873, printed p. 26, No. 20](https://archive.org/details/cataloguepriceli00coop/page/n31/mode/1up) lists a 24 × 31-inch oval, 28-inch height and 2-inch frame. [Nos. 30 and 31](https://archive.org/details/cataloguepriceli00coop/page/n36/mode/1up) show rosettes and curved supports. [John F. Mason, 1881, printed p. 16](https://archive.org/details/illustrated00john/page/n17/mode/1up) illustrates a marble top on ornamented walnut. Its 33-inch slab is a finish reference only.

The model rounds the first dimensions as specified. A 24 mm honed marble slab over a 51 mm oval apron, the particular pedestal turns, knee scrolls, worn toes, hairline veining and two faint glass rings are original choices.

Period publications are public domain and historical photographs are reference only. Original meshes, decoration and textures for Salt Creek. No external artwork or fonts are embedded.

Neutral Godot 4.7.2 views use adjusted focal lengths at 1, 3 and 10 m to the framing target. Collision, fracture and interactions remain for integration.
