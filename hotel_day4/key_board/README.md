# Salt Creek Hotel · Letters and room keys

One behind reception. Origin centred on the rear plane. Hang with the centre around 1.55 m above the floor. **1.220 × 0.910 × 0.130 m** in X × Y × Z order. +Y up, +Z forward. The packed Blender source uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | PNGs |
| --- | ---: | ---: | --- |
| 0 | 5,944 | 66 | 3 × 1024² |
| 1 | 2,574 | 66 | 3 × 1024² |

Use LOD1 past 10 m. Both levels share the same material. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. A linear OpenGL +Y normal holds shallow decorative relief. Wear uses albedo and roughness.

## Suggested kit

Use `key_board` with `pbr:key_board`. Use WoodFracture on the marked boards. The first top rail, back and shelf are frame, back and shelves. The lower rail, jambs, dividers, headers and other shelves are separate members. Each room has a numbered hook and plated plaque. The 13 loose keys share their room suffixes. Reparent the keys to pickups as needed.

Grain axes appear in parentheses. The parts are `back` (Y), `frame` (X), `sill` (X), `jamb_L` (Y), `jamb_R` (Y), `shelves` (X), `header_1` (X), `shelf_2` (X), `header_2` (X), `shelf_3` (X), `header_3` (X), `divider_01`–`divider_12` (Y), `number_01`–`number_15`, `hook_01`–`hook_15`, `key_01`–`key_15` except 06 and 12.

## Sources and interpretation

[Vajen & New, Illustrated Catalogue of Hardware, 1884, printed p. 195](https://archive.org/details/VajenAndNewCatalogueOfHardware1884/page/n224/mode/1up) shows plated figures, porcelain and plated door numbers. The rectangular moulded plate informed the trim and the contrast of dark numerals on plated metal. [Clarendon Hotel lobby, c. 1880, Florida State Archives PR04017](https://floridamemory.com/items/show/3737) gives the period office setting. I could not verify a clear period photograph of this specific rack design.

The brief infers five columns of eight-inch openings and three tiers. The 204 mm clear bays, three tiers of shallow shelves, reeded frame, brass hooks, individual keys and choice of empty rooms 6 and 12 are my interpretation. Handling has darkened the varnish below the letter slots.

Period publications are public domain and historical photographs are reference only. Original meshes, decoration and textures for Salt Creek. No external artwork or fonts are embedded.

Neutral Godot 4.7.2 views use adjusted focal lengths at 1, 3 and 10 m to the framing target. Collision, fracture and interactions remain for integration.
