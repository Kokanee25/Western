# Salt Creek Hotel · Walnut reception desk

One in the lobby. **2.4400 × 1.0700 × 0.7600 m** in X × Y × Z order. +Y up, +Z toward the guest. Centre of footprint at the support plane. The packed Blender file uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | PNGs |
| --- | ---: | ---: | --- |
| 0 | 5,820 | 13 | 3 × 2048² |
| 1 | 2,198 | 13 | 3 × 2048² |

Switch to LOD1 past 10 m. One material. Albedo is sRGB. ORM is linear with red occlusion, green roughness and blue metallic. A linear OpenGL +Y normal supplies small relief. Wear uses colour and roughness.

## Parts and suggested kit

Use `hotel_desk` with `pbr:hotel_desk`. Grain axes are in parentheses.

`plinth` (X), `top` (X), `front_panel` (Y), `side_panel` (Y), `side_panel_right` (Y), `shelf_1` (X), `shelf_2` (X), `standard_1`, `standard_2`, `standard_3`, `standard_4`, `standard_5`, `rail`

Place the top at 1.07 m. Its forward edge is 0.308 m from the origin. Seat the register near X 0, Z 0 and the bell on either side. Use WoodFracture on the marked members. Repeated fields and their applied mouldings belong to front_panel. Detach the brass rail from the five standards before bending. The second side is side_panel_right.

## References and interpretation

The [Clarendon Hotel office photograph, c. 1880, State Archives of Florida PR04017](https://floridamemory.com/items/show/3737) shows a continuous counter, raised fields, deep plinth and projecting brackets. The [Teller House nomination](https://npgallery.nps.gov/GetAsset/a22bf0f5-3ce7-4017-b438-c13404bd7926) places the office in the circulation of a Colorado mining hotel. [American Desk Manufactory, 1883, Nos. 00 and 000](https://archive.org/details/illustratedcatal1883amer/page/n4/mode/1up) gives a period comparison for countertop furniture. The brief takes eight feet from office tables and infers a 42-inch writing height. There is no measured reception desk in these sources.

The four fields, reeded pilasters, carved flowers, rail fittings and clerk's shelves are original. The 24 mm writing top sits above separate bands of moulding. Boot scuffs follow the plinth. Dull patches surround the writing slope and the front lip, with a glass ring left of centre.

Period trade works and historic records are for visual and factual reference only. No source images, third-party art, fonts or logos are included. All mesh and texture work is original to Salt Creek.

Neutral Godot 4.7.2 previews frame the subject at 1, 3 and 10 m with adjusted focal length. Collision and game behaviour remain for integration.
