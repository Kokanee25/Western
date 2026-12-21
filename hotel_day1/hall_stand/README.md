# Salt Creek Hotel · Hall stand

One in the lobby. **1.070 × 2.130 × 0.460 m** in X × Y × Z order. Floor origin at the centre of the base, +Y up, +Z front. The packed Blender source uses Blender’s Z-up axes.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg) · [Base](previews/close_3m.jpg)

A pair of open umbrella cages drains into removable pans. Look for ferrule strikes and copper salts in the bowls, a slightly sprung right belt hook, and a sunrise over two peaks on the crest. The lacquer thins where a hat or coat slips over the return. The longitudinal flutes use both shaped sections and a shallow normal map.

| File | Triangles | Parts | Shared maps |
| --- | ---: | ---: | --- |
| `hall_stand.glb` | 9,974 | 39 | 3 × 2048² |
| `hall_stand_LOD1.glb` | 3,860 (38.7%) | 39 | Same atlas |

Use LOD1 beyond 10 m. One material with embedded sRGB albedo, linear ORM (occlusion, roughness, metallic) and linear OpenGL +Y tangent normal. Wear is in colour and roughness. The silvered face reflects the environment. Live reflections, collisions, damage and shattering belong to the game.

## Suggested kit

Use `hall_stand` with `pbr:hall_stand`. Anchor on `plinth`. Treat the brass fittings as bendable metal. Each hook, side post, rail assembly, pan and cage can release separately. The left and right suffixes are from the front. The six hook roots sit at Y 1.915, 1.607 and 1.039 m. Outer hook pairs are at X ±0.398 m and belt hooks at ±0.268 m. The centred `mirror` is a separate 0.328 × 0.820 × 0.009 m GlassProp at (0, 1.478, −0.122) m.

Release the plate independently of the brass. Keep the spun collars with their uprights and the turned ends with their hooks.

## Reference and interpretation

[Matthews & Willard, Price List of Art Brass Goods, 1886, No. 11, scan 13](https://archive.org/details/pricelistofartbr00matt/page/n12/mode/1up) · [PDF](https://archive.org/download/pricelistofartbr00matt/pricelistofartbr00matt.pdf#page=13). The standing illustration is just before printed p. 6 in this copy. Printed pp. 6–7 show a hanging rack and an easel. The standing entry gives 7 ft by 3½ ft (2.1336 × 1.0668 m), corrugated brass and French plate. The arch, paired pans, medallions and open lower grille follow the engraving. The source is four years after the setting.

Depth, rounding and lacquer follow the hotel brief. The bends, plate size, basket ribs, crest device, base border and wear are original design decisions. No hats or belt are attached.

The historical catalogue is public domain and used for reference only. All geometry, ornament and textures were made for Salt Creek. No third-party assets or catalogue images are included.

Godot 4.7.2 studio views use camera-to-target distances of 1, 3 and 10 m with framing adjusted for inspection. The close views cover different details. Final hotel lighting and gameplay remain for integration.
