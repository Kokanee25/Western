# Salt Creek · Dressing case No. 4 · Revision 2

Place two instances of the same asset in the Barber & Bathhouse, one behind each chair. **1.232 m wide × 0.381 m deep × 2.1715 m high**. Counter height 0.8615 m. Mirror 0.4572 × 1.016 m. The raised ledges are 1.0785 m above the floor.

| Model | Triangles | Albedo and ORM |
| --- | ---: | --- |
| dressing_case.glb | 9,698 | 2048 × 2048 each |
| dressing_case_LOD1.glb | 3,726 | Same atlas, 38.4% of LOD0 geometry |

Revision 2 deepens the walnut brown and varies the varnish at the drawer and door pulls. Worn gilt exposes wood in small patches. Broken bottle rings, wiped lather and cloudy marks interrupt the honed marble. The high-detail model adds shallow nicks along drawer lips, lower mouldings and the front edge of the worktop. Both levels use the same dimensions and pivots as the first version.

Each GLB embeds the two supplied PNGs. One shared material uses sRGB albedo and linear ORM with occlusion, roughness and metallic in the red, green and blue channels. The mirror has a smooth metallic surface with patches of missing silver near the edges. The scene supplies its reflections. A live reflection of the customer would require a separate game-side mirror setup. No collision, cameras, lights, baked reflections, animation or damage scripts are included.

## Placement and interaction

The glTF origin is on the floor at centre, +Y up, +Z front. Left and right are as viewed from the front. The editable Blender scene contains LOD0 with packed textures, +Z up and −Y front.

| Object | Use | Grain |
| --- | --- | --- |
| base | Walnut cabinet, arched apron and shelves | Y |
| drawer_l, drawer_r | Pull forward on +Z, tested at 0.21 m extension | X |
| door_l, door_r | Outer hinge pivots. Open around Y by −90° on the left and +90° on the right | Y |
| slab_top | Three disconnected solid marble pieces in one named mesh. Separate by connectivity for individual fractures | Stone |
| frame | Walnut surround and side compartments | Y |
| mirror | Separate silvered plate for shattering | Glass |
| cornice | Moulded crown and crest | X |

Each wood node has a Grain_X or Grain_Y child and grain_axis metadata. Blender and Godot may suffix duplicate marker names. The two panels on each door move together. The pulls and gilt details belong to the corresponding walnut parts. The preview set includes an extra open view to inspect the interior.

## Documentation and interpretation

- [Kochs, 1884, p. 26, No. 4](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=26) and [Library of Congress catalogue record](https://www.loc.gov/item/ca10002603/). The $40 model has black walnut veneer, engraved decoration, gilt trim, French plate and three pieces of Italian marble. The engraving shows a central arch, twin pedestals, raised wings and a medallion crest. It prints **7 ft 11½ in × 4 ft ½ in** (2.4257 × 1.2319 m). This asset keeps the printed width and mirror size and shortens the surround and cabinet to meet the requested 2.17 m height. The catalogue dates two years after the story.
- [Kochs, 1888, p. 63, work-stand No. 1](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=67). The 15-inch top depth is a proxy for the unlisted case depth.

The slab arrangement, thicknesses, shelf spacing, turned wooden pulls with gilt finish and door mechanics are interpretations. So are the veneer figure, geometric decoration, rubbed varnish, kick marks, lather haze, bottle rings and chipped marble corners. Both historical catalogues are public domain. All geometry and textures were made for Salt Creek. No third-party artwork or scans are embedded.
