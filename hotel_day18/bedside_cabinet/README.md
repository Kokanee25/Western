# Salt Creek Hotel · Walnut night cupboard

0.4100 × 0.8600 × 0.4170 m in X × Y × Z order. +Y up and +Z forward. The origin is at the centre of the base. Blender uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Parts | Maps |
|---|---:|---:|---|
| 0 | 4,436 | 20 | 3 × 1024² |
| 1 | 1,660 | 20 | 3 × 1024² |

Use LOD1 past 10 m. One shared material. Embedded sRGB albedo, linear ORM in occlusion, roughness, metallic order and OpenGL +Y normal for fine relief. Wear affects colour and roughness. Godot 4.7.2 previews use adjusted lenses at 1, 3 and 10 m to the subject.

## Suggested kit

Use `bedside_cabinet` with `pbr:bedside_cabinet`. Place one either side of the bed. The door swings on its left Y pivot with its knob. Pull the drawer and upper knob together along +Z. Separate marble top. Gameplay and collision belong to integration.

`side_1` (Y), `leg_11` (Y), `leg_13` (Y), `pilaster_1` (Y), `side_3` (Y), `leg_31` (Y), `leg_33` (Y), `pilaster_3` (Y), `back` (Y), `shelf_0` (X), `shelf_1` (X), `shelf_2` (X), `shelf_3` (X), `door` (Y), `drawer` (X), `pull_735`, `pull_498`, `hinges`, `frieze` (X), `marble`

Grain axes, where applicable, are shown in parentheses and carried by child empties.

## Evidence and interpretation

[Measured French walnut pair, c. 1870](https://belvoir.co/antique/antique-pair-walnut-marble-bedside-nightstand-cupboards-c-1870/) gives 86 × 41 × 41 cm. [Power chamber furniture, c. 1886](https://archive.org/details/dbhpower00dbhp/page/n6/mode/1up) informs the American finish. I chose the profiles of the four turnings, door mouldings, shelf and pulls.

The historic publications are public domain and used for visual and dimensional reference only. Original geometry, decoration and maps made for Salt Creek. No third-party assets embedded.
