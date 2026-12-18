# Salt Creek · Regulars’ mug case

**0.5842 × 1.0668 × 0.184 m** in X × Y × Z order. LOD0 4,192 triangles. LOD1 1,664 triangles (39.7%). 41 mesh objects. One shared 1024 × 1024 sRGB albedo PNG and one 1024 × 1024 linear ORM PNG (occlusion, roughness, metallic). Maps are embedded in each GLB and packed in the editable LOD0 Blender source.

+Y up and +Z front in glTF. Origin at the centre of the back. Left and right are seen from the front. No collision, cameras, lights or gameplay scripts.

## Assembly

Wall origin at the centre of the back. The case has 20 cubbies. Top and bottom enclose four separate intermediate shelves numbered upwards. Each of the 15 divider positions has distinct front and rear uprights. `divider_1` to `divider_15` are in front, numbered left to right from the lowest row upwards. Add 15 for the corresponding rear strip. The bottom bead is a separate rail. Turned finials and relief stay on the crest, reduced from 2,308 to 880 triangles.

Spacing is 0.138 m horizontally and 0.159 m vertically. First shelf surface at local Y −0.509 m. Keep handles toward the back.

## Suggested kit entry

[Exploded assembly](previews/assembly_3m.jpg) · [Assembled](previews/three_quarter_3m.jpg)

Use `members` with `pbr:mug_case` and drawn bounds. Each row names the member ID and the same mesh part in `mug_case`. Use the prop-space bounding box for size and centre. The axis column identifies the Grain_ child and grain_axis metadata in glTF coordinates. Each tagged member splits along its longest dimension. Treat untagged fittings and stone separately.

| Mesh / ID | Role | Material | Grain | LOD0 | LOD1 |
| --- | --- | --- | --- | ---: | ---: |
| `back` | panel | walnut | Y | 60 | 12 |
| `side_l` | panel | walnut | Y | 336 | 128 |
| `side_r` | panel | walnut | Y | 336 | 128 |
| `bottom_bead` | rail | walnut | X | 60 | 12 |
| `bottom` | base | walnut | X | 120 | 40 |
| `shelf_1` | rail | walnut | X | 120 | 40 |
| `shelf_2` | rail | walnut | X | 120 | 40 |
| `shelf_3` | rail | walnut | X | 120 | 40 |
| `shelf_4` | rail | walnut | X | 120 | 40 |
| `top` | top | walnut | X | 120 | 40 |
| `divider_1` | post | walnut | Y | 60 | 28 |
| `divider_2` | post | walnut | Y | 60 | 28 |
| `divider_3` | post | walnut | Y | 60 | 28 |
| `divider_4` | post | walnut | Y | 60 | 28 |
| `divider_5` | post | walnut | Y | 60 | 28 |
| `divider_6` | post | walnut | Y | 60 | 28 |
| `divider_7` | post | walnut | Y | 60 | 28 |
| `divider_8` | post | walnut | Y | 60 | 28 |
| `divider_9` | post | walnut | Y | 60 | 28 |
| `divider_10` | post | walnut | Y | 60 | 28 |
| `divider_11` | post | walnut | Y | 60 | 28 |
| `divider_12` | post | walnut | Y | 60 | 28 |
| `divider_13` | post | walnut | Y | 60 | 28 |
| `divider_14` | post | walnut | Y | 60 | 28 |
| `divider_15` | post | walnut | Y | 60 | 28 |
| `divider_16` | post | walnut | Y | 60 | 12 |
| `divider_17` | post | walnut | Y | 60 | 12 |
| `divider_18` | post | walnut | Y | 60 | 12 |
| `divider_19` | post | walnut | Y | 60 | 12 |
| `divider_20` | post | walnut | Y | 60 | 12 |
| `divider_21` | post | walnut | Y | 60 | 12 |
| `divider_22` | post | walnut | Y | 60 | 12 |
| `divider_23` | post | walnut | Y | 60 | 12 |
| `divider_24` | post | walnut | Y | 60 | 12 |
| `divider_25` | post | walnut | Y | 60 | 12 |
| `divider_26` | post | walnut | Y | 60 | 12 |
| `divider_27` | post | walnut | Y | 60 | 12 |
| `divider_28` | post | walnut | Y | 60 | 12 |
| `divider_29` | post | walnut | Y | 60 | 12 |
| `divider_30` | post | walnut | Y | 60 | 12 |
| `crest` | frame | walnut | X | 880 | 544 |

## References and interpretation

[Kochs 1884, p. 31](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=31) shows a solid-divider design. [Kochs 1888, p. 60](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=64) describes the 20-hole strip version, 3 ft 6 in × 1 ft 11 in, including the carved top.

I used the printed outer size, front strips and a four-wide, five-high grid. Clear openings are approximately 129 × 148 mm, with about 165 mm behind the front edge. This reconciles the 1888 5¾ × 5 inch openings with the earlier, larger dimensions in the brief. Total depth is 184 mm including the projecting ornament. Finials and incised ornament are original.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
