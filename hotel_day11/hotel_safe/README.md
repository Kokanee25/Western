# Salt Creek Hotel · The painted floor safe

0.6730 × 0.9650 × 0.6715 m in X × Y × Z order. +Y up and +Z forward. The origin is at the centre of the base. Blender uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Parts | Maps |
|---|---:|---:|---|
| 0 | 4,512 | 12 | 3 × 1024² |
| 1 | 1,792 | 12 | 3 × 1024² |

Use LOD1 past 10 m. One shared material. Embedded sRGB albedo, linear ORM in occlusion, roughness, metallic order and OpenGL +Y normal for fine relief. Wear affects colour and roughness. Godot 4.7.2 previews use adjusted lenses at 1, 3 and 10 m to the subject.

## Suggested kit

Use `hotel_safe` with `pbr:hotel_safe`. Stand behind reception in the office. Cast shell and wheels stay solid. Swing door and hinge leaves about the right-hand pin. Carry dial and lever with them. Drawer and shelves are separate wooden members. The dial is visual only. Gameplay and collision belong to integration.

`shell`, `cap`, `casters`, `shelf_1` (X), `shelf_2` (X), `drawer` (X), `pull`, `door`, `hinge_pins`, `hinge_leaves`, `dial`, `lever`

Grain axes, where applicable, are shown in parentheses and carried by child empties.

## Evidence and interpretation

[Butler’s 1886 sheet](https://archive.org/details/absoluteprotecti00whbu/page/n0/mode/1up) illustrates the decorated ironwork of the trade. The sheet has no usable dimensions for a floor safe. The [Zani collection’s American parlor safe, c. 1863](https://theantiquesafecollector.com/antiquefloorsafes.html) measures 38 × 26½ × 26½ inches and has a marble cap. This interpretation gives an older safe a repainted hotel landscape, original pinstriping and an exposed dial. The drawer layout and mechanism are artistic choices. Collection photography used only as reference.

The historic publications are public domain and used for visual and dimensional reference only. Original geometry, decoration and maps made for Salt Creek. No third-party assets embedded.
