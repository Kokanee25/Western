# Salt Creek · Portable washstand

**0.762 × 1.01645 × 0.51501 m** in X × Y × Z order. LOD0 5,792 triangles. LOD1 2,326 triangles (40.2%). 19 mesh objects. One shared 1024 × 1024 sRGB albedo PNG and one 1024 × 1024 linear ORM PNG (occlusion, roughness, metallic). Maps are embedded in each GLB and packed in the editable LOD0 Blender source.

+Y up and +Z front in glTF. Origin on the floor at base centre. Left and right are seen from the front. No collision, cameras, lights or gameplay scripts.

## Assembly

The two side panels, posts, bottom, back, tank shelf and front rails break separately. The four rails around the basin retain the clear bore. `top_frame` is the front member, with separate left, right and back members. The door including its frame and hardware stays together. Rotate it about Y on the original left hinge. Its width exceeds its height, so the tag is Grain_X. Keep the cock and plumbing on the tinned tank. Treat the slab and splash as stone and the basin as ironstone.

## Suggested kit entry

[Exploded assembly](previews/assembly_3m.jpg) · [Assembled](previews/three_quarter_3m.jpg)

Use `members` with `pbr:barber_washstand` and drawn bounds. Each row names the member ID and the same mesh part in `barber_washstand`. Use the prop-space bounding box for size and centre. The axis column identifies the Grain_ child and grain_axis metadata in glTF coordinates. Each tagged member splits along its longest dimension. Treat untagged fittings and stone separately.

| Mesh / ID | Role | Material | Grain | LOD0 | LOD1 |
| --- | --- | --- | --- | ---: | ---: |
| `bottom` | base | walnut | X | 180 | 36 |
| `back` | panel | walnut | X | 60 | 12 |
| `top_frame_back` | frame | walnut | X | 120 | 24 |
| `top_frame_l` | frame | walnut | Z | 120 | 24 |
| `top_frame` | frame | walnut | X | 120 | 24 |
| `top_frame_r` | frame | walnut | Z | 120 | 24 |
| `side_l` | panel | walnut | Y | 60 | 12 |
| `post_l` | post | walnut | Y | 468 | 124 |
| `side_r` | panel | walnut | Y | 60 | 12 |
| `post_r` | post | walnut | Y | 468 | 124 |
| `apron` | rail | walnut | X | 60 | 12 |
| `rail_top` | rail | walnut | X | 60 | 12 |
| `rail_bottom` | rail | walnut | X | 60 | 12 |
| `shelf_1` | rail | walnut | X | 60 | 12 |
| `door` | panel | walnut | X | 528 | 258 |
| `slab_top` | top | marble | — | 728 | 392 |
| `splash` | fitting | marble | — | 124 | 60 |
| `basin` | fitting | ironstone | — | 900 | 476 |
| `tank` | fitting | tinned copper | — | 1496 | 676 |

## References and interpretation

[Kochs 1884, p. 43](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=43) shows the $35 one-bowl portable fixture with tank. [Kochs 1884, p. 56](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=56) gives a 20 × 30 inch, 1¼ inch marble slab, 14 inch bowl and 8 inch back. [Kochs 1888, p. 63](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=67) provides the 40 inch work-stand height used as a proxy.

To fit the requested overall height, the tinned reservoir is inside the lower cabinet. The portable engraving shows an upper enclosure. This model needs a game-side water supply for pressure. The slab has a true circular opening. The splash rises 0.2032 m and the counter is 0.81325 m above the floor. The valve, pipe routing and finish are interpretations.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
