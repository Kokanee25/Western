# Salt Creek · Barber & Bathhouse

Freestanding barber pole for the boardwalk. Overall **0.4572 wide × 0.4572 deep × 2.1336 m high**. The straight shaft is 0.1524 m across. The box is 0.498 m high and the ball is 0.226 m across.

| File | base | pole | ball | Total triangles | Textures |
| --- | ---: | ---: | ---: | ---: | --- |
| barber_pole.glb | 2,112 | 5,256 | 2,480 | 9,848 | 2048² albedo + 2048² ORM |
| barber_pole_LOD1.glb | 880 | 2,240 | 816 | 3,936 | Same atlas |

Use one LOD at a time. Both GLBs embed the same two PNGs in one material. Albedo is sRGB. Linear ORM stores occlusion in red, roughness in green and metallic in blue. The ochre is paint, so metallic stays zero. No normal map, collision, lights or cameras. The packed Blender file contains the editable high-detail model.

Metres, floor-centre origin, +Y up and +Z front in glTF. Blender uses +Z up and −Y front. Each of the three closed pine pieces carries a child empty named `Grain_Y` in glTF and splits vertically. Blender appends numeric suffixes to duplicate empty names. Godot 4.7.2's GLTFDocument imported the children as `Grain_Y`, `Grain_Y2` and `Grain_Y3`. Read the prefix or use the `grain_axis` entry in each mesh node's extras. The box is one breakable unit with vertical board joints and a solid interior.

### Historical basis

- [Theo. A. Kochs, 1884, p. 52](https://archive.org/details/pricelistbarbers00koch) — 6-inch shaft and 7-foot height per the supplied catalogue notes.
- [Kochs, 1888, p. 98](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=102) — the 6-inch sidewalk pole is 7 feet high. Box model 574 pairs the 18-inch square base with a 4-inch shaft. Its 6-inch version has a 20-inch base and stands 8 feet tall. The catalogue describes cedar. This shop uses the requested combination in pine.
- [Pearl Street, Boulder, Colorado, 1880–90](https://digital.denverlibrary.org/nodes/view/1031473), Denver Public Library Special Collections, X-11686 — period photograph documenting poles beside the boardwalk. The photograph does not establish the paint colours.
- [American barber pole, 1875–1910](https://emuseum.colonialwilliamsburg.org/objects/58574/barber-pole), Colonial Williamsburg, 1964.706.1 — surviving example with red and white spirals, turned rings and a gold-painted ball.

### Interpretation and credits

The turning profiles, stripe pitch, green box, lining, small compass ornament, ochre finish and proportions of the pedestal and finial are original choices. The sunny side fades toward +X. Checks in the ball and chips low on the box suggest three seasons outdoors. The close views use longer lenses to inspect the box at 1 m, the lower turning at 3 m and the ball at 10 m. Distances are from camera to target on the centreline.

All geometry and maps were generated for Salt Creek. No external models, photographs, textures or other artwork are included. The catalogues are public domain. The library lists copyright as unevaluated and the museum retains its collection imagery. Both records are cited for historical facts only. No third-party asset licences apply.
