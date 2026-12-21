# Salt Creek Hotel · Register and writing slope

One on the lobby counter. **0.7600 × 0.2000 × 0.4600 m** in X × Y × Z order. +Y up, +Z toward the guest. Centre of footprint at the support plane. The packed Blender file uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | PNGs |
| --- | ---: | ---: | --- |
| 0 | 3,160 | 13 | 3 × 1024² |
| 1 | 1,270 | 13 | 3 × 1024² |

Switch to LOD1 past 10 m. One material. Albedo is sRGB. ORM is linear with red occlusion, green roughness and blue metallic. A linear OpenGL +Y normal supplies small relief. Wear uses colour and roughness.

## Parts and suggested kit

Use `hotel_register` with `pbr:hotel_register`. Grain axes are in parentheses.

`box` (X), `hinge_1`, `hinge_2`, `escutcheon`, `lid` (X), `book`, `ink_tray`, `inkwell`, `collar`, `lid_pull`, `pen`, `ferrule`, `nib`

Use WoodFracture for box and lid. The rear pivot is on lid. Attach lid_pull to it and clear the loose objects before lifting. The entire book drops as one cloth object. Group pen, ferrule and nib together. Keep collar with inkwell and attach the hinges and escutcheon to box.

## References and interpretation

[American Desk Manufactory, 1883, Nos. 00 and 000](https://archive.org/details/illustratedcatal1883amer/page/n4/mode/1up) shows a slope with a hinged lid, an enamelled cloth surface, a raised back and a 30-inch option. The [Brimfield Hotel register, 1883, scanned leaves 32–33](https://archive.org/details/brimfieldhotelre1883brim/page/n31/mode/2up) pairs hotel entries with advertising. The brief supplies the depth and height. The 234 leaves are suggested by two uneven page blocks.

The invented advertisements, pen marks, ink stains, leather binding, ribbon, well and nib are original. The left stack represents roughly a third of the volume. The smallest marks suggest handwriting at game distance.

Period trade works and historic records are for visual and factual reference only. No source images, third-party art, fonts or logos are included. All mesh and texture work is original to Salt Creek.

Neutral Godot 4.7.2 previews frame the subject at 1, 3 and 10 m with adjusted focal length. Collision and game behaviour remain for integration.
