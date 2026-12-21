# Salt Creek Hotel · Kitchen range

One in the hotel kitchen. **2.13 × 0.87662 × 0.81 m** in X × Y × Z order. +Y up, +Z front and origin at the centre of the footprint on the lowest plane. The packed Blender file uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

Ten independently seated stove lids, an oven behind a side-hinged door, a warming closet and a reservoir with a brass draw-off. Black lead has worn away in circles round the lids. Grease streaks the front and rust collects at the fill lid. The oven casting repeats the hall stand’s mountain sunrise.

The hob lids reach 0.860 m. The reservoir grip brings the maximum to 0.87662 m. The six iron sections are `firebox`, `ash_pit`, `oven`, `hot_closet`, `reservoir` and `store`. The removable cooking lids sit over three pairs of 203.2 mm holes and one pair each of 177.8 and 152.4 mm. The oven mouth is 508 mm wide, with about 508 mm of usable depth. Its height is an interpretation.

| File | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| `hotel_range.glb` | 9,988 | 27 | 3 × 2048² |
| `hotel_range_LOD1.glb` | 4,192 (42.0%) | 27 | 3 × 2048² |

Use LOD1 beyond 10 m with the same atlas. One shared material. Albedo is sRGB. ORM is linear with occlusion in red, roughness in green and metallic in blue. The linear OpenGL +Y tangent normal carries shallow relief. Wear uses colour and roughness.

## Suggested kit

Use `hotel_range` with `pbr:hotel_range`. Keep the iron sections dentable. The four small doors and two main doors pivot about local Y, the fill lid about local X. The feed, ash, draft and coal doors are dressing over solid sections. The oven and warming closet include interiors. Use `lid_01` through `lid_10` for the cooking plates and `draw_off` for the tap. Join the room’s breakaway stovepipe to `flue_collar` at (−0.372, 0.859, −0.321) m. Route coal spills and ignition through the game. The room-specific overhead pipe is excluded from the range envelope.

## Sources and interpretation

[Abendroth Bros., Catalogue 38, pp. 20–21, assembled and sectional cuts](https://archive.org/details/CatalogueNo.38CatalogueOfStovesAndRangesForEitherWoodOrCoal/page/n21/mode/2up), c. 1880. The entry documents the ten hole diameters, 20 × 20 inch oven, hot closet, 20 US gallon reservoir and shipment in six sections. The overall size comes from the hotel brief. The handle, decorative castings, foot profiles, lid arrangement and placement of the outlet are original interpretations. The tank represents the catalogue capacity externally. No liquid simulation is included.

Historical trade publications and patent references where applicable are public domain. Reference use only. Original geometry, textures and decoration for Salt Creek. No third-party art, fonts or brands are embedded.

Tested in a separate Godot 4.7.2 studio. The 1, 3 and 10 m distances are measured to the framing target with the lens adjusted for inspection. Collision and gameplay remain for integration.
