# Salt Creek · Dressing case No. 4

**1.232 × 2.1715 × 0.381 m** in X × Y × Z order. LOD0 9,722 triangles. LOD1 3,750 triangles (38.6%). 46 mesh objects. One shared 2048 × 2048 sRGB albedo PNG and one 2048 × 2048 linear ORM PNG (occlusion, roughness, metallic). Maps are embedded in each GLB and packed in the editable LOD0 Blender source.

+Y up and +Z front in glTF. Origin on the floor at base centre. Left and right are seen from the front. No collision, cameras, lights or gameplay scripts.

## Assembly

Counter 0.8615 m high. The upper ledges are at 1.0785 m. The arched apron is `plinth`. The left bottom and knee-space partition use `bottom` and `divider`. Their right partners have the suffix `_r`. Each pedestal has three further horizontal boards, numbered from below. `rail_top` supports the counter. `frame_rail_top` is the distinct top member of the mirror frame. Each side compartment breaks into its own posts, back, rails and trim.

Pull either intact drawer along +Z. The full box is deeper than its 0.263 m front is wide, so both use Grain_Z. The doors retain their outer pivots and turn −90° on the left and +90° on the right about Y. Hardware stays with the moving part.

`slab_c` is the continuous worktop. `slab_l` and `slab_r` are the raised side slabs. Fracture each as stone. Two closed 0.2286 × 1.016 × 0.008 m panes meet at X = 0 within the original 18 × 40 inch opening. Give `mirror_l` and `mirror_r` independent glass breakage. Suggested kit overrides for both are kind = glass and look = prop:mirror, following the saloon back bar. Both sample the same dark silvering and edge loss across the original atlas. The game supplies reflection and shattering.

## Suggested kit entry

[Exploded assembly](previews/assembly_3m.jpg) · [Assembled](previews/three_quarter_3m.jpg)

Use `members` with `pbr:dressing_case` and drawn bounds. Each row names the member ID and the same mesh part in `dressing_case`. Use the prop-space bounding box for size and centre. The axis column identifies the Grain_ child and grain_axis metadata in glTF coordinates. Each tagged member splits along its longest dimension. Treat untagged fittings and stone separately.

| Mesh / ID | Role | Material | Grain | LOD0 | LOD1 |
| --- | --- | --- | --- | ---: | ---: |
| `back` | panel | walnut | X | 44 | 20 |
| `foot_l` | base | walnut | Z | 264 | 60 |
| `divider` | panel | walnut | Y | 212 | 56 |
| `side_l` | panel | walnut | Y | 212 | 56 |
| `bottom` | base | walnut | Z | 44 | 20 |
| `shelf_l_1` | rail | walnut | Z | 44 | 20 |
| `shelf_l_2` | rail | walnut | Z | 44 | 20 |
| `shelf_l_3` | rail | walnut | Z | 44 | 20 |
| `runner_l` | rail | walnut | X | 44 | 20 |
| `foot_r` | base | walnut | Z | 264 | 60 |
| `divider_r` | panel | walnut | Y | 212 | 56 |
| `side_r` | panel | walnut | Y | 212 | 56 |
| `bottom_r` | base | walnut | Z | 44 | 20 |
| `shelf_r_1` | rail | walnut | Z | 44 | 20 |
| `shelf_r_2` | rail | walnut | Z | 44 | 20 |
| `shelf_r_3` | rail | walnut | Z | 44 | 20 |
| `runner_r` | rail | walnut | X | 44 | 20 |
| `plinth` | rail | walnut | X | 286 | 146 |
| `rail_top` | rail | walnut | X | 44 | 20 |
| `drawer_l` | panel | walnut | Z | 948 | 372 |
| `drawer_r` | panel | walnut | Z | 948 | 372 |
| `door_l` | panel | walnut | Y | 968 | 348 |
| `door_r` | panel | walnut | Y | 968 | 348 |
| `slab_c` | top | marble | — | 160 | 28 |
| `slab_l` | top | marble | — | 72 | 20 |
| `slab_r` | top | marble | — | 72 | 20 |
| `frame_back` | panel | walnut | Y | 44 | 20 |
| `post_l` | post | walnut | Y | 752 | 344 |
| `compartment_l_inner` | post | walnut | Y | 44 | 20 |
| `compartment_l_outer` | post | walnut | Y | 44 | 20 |
| `compartment_l_back` | panel | walnut | X | 140 | 36 |
| `compartment_l_rail` | rail | walnut | X | 44 | 20 |
| `compartment_l_bottom` | base | walnut | X | 44 | 20 |
| `compartment_l_trim` | rail | walnut | X | 44 | 20 |
| `post_r` | post | walnut | Y | 752 | 344 |
| `compartment_r_inner` | post | walnut | Y | 44 | 20 |
| `compartment_r_outer` | post | walnut | Y | 44 | 20 |
| `compartment_r_back` | panel | walnut | X | 140 | 36 |
| `compartment_r_rail` | rail | walnut | X | 44 | 20 |
| `compartment_r_bottom` | base | walnut | X | 44 | 20 |
| `compartment_r_trim` | rail | walnut | X | 44 | 20 |
| `rail_bottom` | rail | walnut | X | 92 | 36 |
| `frame_rail_top` | rail | walnut | X | 92 | 36 |
| `mirror_l` | fitting | glass | — | 34 | 22 |
| `mirror_r` | fitting | glass | — | 34 | 22 |
| `cornice` | top | walnut | X | 876 | 416 |

## References and interpretation

- [Kochs, 1884, p. 26, No. 4](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=26) and [Library of Congress catalogue record](https://www.loc.gov/item/ca10002603/). The $40 model has black walnut veneer, engraved decoration, gilt trim, French plate and three pieces of Italian marble. The engraving shows a central arch, twin pedestals, raised wings and a medallion crest. It prints **7 ft 11½ in × 4 ft ½ in** (2.4257 × 1.2319 m). This asset keeps the printed width and mirror size and shortens the surround and cabinet to meet the requested 2.17 m height. The catalogue dates two years after the story.
- [Kochs, 1888, p. 63, work-stand No. 1](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=67). The 15-inch top depth is a proxy for the unlisted case depth.

The slab arrangement, thicknesses, shelf spacing, turned wooden pulls with gilt finish and door mechanics are interpretations. So are the veneer figure, geometric decoration, rubbed varnish, kick marks, lather haze, bottle rings and chipped marble corners. Both historical catalogues are public domain. All geometry and textures were made for Salt Creek. No third-party artwork or scans are embedded.
