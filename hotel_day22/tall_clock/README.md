# Salt Creek Hotel · Walnut tall-case clock

0.5240 × 2.2100 × 0.2890 m in X × Y × Z order. +Y up and +Z forward. The origin is at the centre of the base. Blender uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Parts | Maps |
|---|---:|---:|---|
| 0 | 6,356 | 43 | 3 × 2048² |
| 1 | 2,636 | 43 | 3 × 2048² |

Use LOD1 past 10 m. One shared material. Embedded sRGB albedo, linear ORM in occlusion, roughness, metallic order and OpenGL +Y normal for fine relief. Wear affects colour and roughness. Godot 4.7.2 previews use adjusted lenses at 1, 3 and 10 m to the subject.

## Suggested kit

Use `tall_clock` with `pbr:tall_clock`. Use against the stair wall. Hour, Minute and Collet rest at XII with independent Z pivots. Pendulum swings about Z at 1.531 m, with a 0.731 m drop. Link the knob, window and rails to the door. Both glass pieces are separate. Claude supplies timing and hit behaviour. Gameplay and collision belong to integration.

`back` (Y), `plinth` (X), `base` (Y), `side_0` (Y), `jamb_0` (Y), `hood_side_0` (Y), `column_0` (Y), `hood_trim_0`, `weight_0`, `side_1` (Y), `jamb_1` (Y), `hood_side_1` (Y), `column_1` (Y), `hood_trim_1`, `weight_1`, `rail_0` (X), `rail_1` (X), `rail_2` (X), `rail_3` (X), `rail_4` (X), `rail_5` (X), `rail_6` (X), `rail_7` (X), `pediment` (X), `crest` (X), `door` (Y), `door_rail_0` (X), `door_rail_1` (X), `window`, `knob`, `pendulum`, `pediment_button`, `turned_bead_0` (Y), `spandrel_0`, `turned_bead_1` (Y), `spandrel_1`, `dial_board` (Y), `bezel`, `Dial`, `Hour`, `Minute`, `Collet`, `Glass`

Grain axes, where applicable, are shown in parentheses and carried by child empties.

## Evidence and interpretation

[Met, 8145, American tall clock](https://www.metmuseum.org/art/collection/search/8145) supplies an older walnut case size of 2210 × 524 × 289 mm. An heirloom with a new cornice, shortened swing and tall glazed door. The dial is newly drawn. Functional binding is pending integration.

The linked collections are references only. Catalogue facts and measurements only. No source imagery or fonts are embedded. Original geometry, decoration and maps made for Salt Creek. Only original art is embedded. No third-party files were used.
