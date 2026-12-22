# Salt Creek Hotel · Fifteen-room mechanical annunciator

0.7290 × 0.6860 × 0.1450 m in X × Y × Z order. +Y up and +Z forward. The origin is at the centre of the back. Blender uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Parts | Maps |
|---|---:|---:|---|
| 0 | 5,452 | 44 | 3 × 1024² |
| 1 | 2,136 | 44 | 3 × 1024² |

Use LOD1 past 10 m. One shared material. Embedded sRGB albedo, linear ORM in occlusion, roughness, metallic order and OpenGL +Y normal for fine relief. Wear affects colour and roughness. Godot 4.7.2 previews use adjusted lenses at 1, 3 and 10 m to the subject.

## Suggested kit

Use `service_annunciator` with `pbr:service_annunciator`. Wall behind the desk. The 15 independent red-tipped pointers turn about local Z. Bind the hammer to the call and clear the flags at the desk. GlassProp front. The pull wires and bell logic belong to the room, with no electric supply implied. Gameplay and collision belong to integration.

`back` (Y), `face`, `stile_0` (Y), `rail_0` (X), `bead_0` (Y), `stile_1` (Y), `rail_1` (X), `bead_1` (Y), `head` (X), `gong`, `hammer`, `lintel` (X), `number_01`, `flag_01`, `number_02`, `flag_02`, `number_03`, `flag_03`, `number_04`, `flag_04`, `number_05`, `flag_05`, `number_06`, `flag_06`, `number_07`, `flag_07`, `number_08`, `flag_08`, `number_09`, `flag_09`, `number_10`, `flag_10`, `number_11`, `flag_11`, `number_12`, `flag_12`, `number_13`, `flag_13`, `number_14`, `flag_14`, `number_15`, `flag_15`, `glass`, `catch`

Grain axes, where applicable, are shown in parentheses and carried by child empties.

## Evidence and interpretation

[Ostrander, 1882, p. 19](https://archive.org/details/w.-r.-ostrander-co-1882/page/n18/mode/1up) lists a mechanical annunciator and alarm gongs including six inches. [Page 21](https://archive.org/details/w.-r.-ostrander-co-1882/page/n20/mode/1up) informs the grid only. I used a 152.4 mm gong and estimated the housing proportions from the illustrations, adapted to five columns of three rooms. Pointer layout, red tips and dial lettering are original.

The historic publications are public domain and used for visual and dimensional reference only. Original geometry, decoration and maps made for Salt Creek. No third-party assets embedded.
