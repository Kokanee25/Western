# Salt Creek Hotel · Pier mirror

Two instances sharing the same atlas, one in the grand hall and one in the parlour. **0.660 × 2.030 × 0.300 m** in X × Y × Z order. Floor origin at the centre of the base, +Y up, +Z front. The packed Blender source uses Blender’s Z-up axes.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg) · [Base](previews/close_3m.jpg)

The gilt has rubbed through to red bole at projecting corners. The white marble has a returned vein and a faint ring on the ledge. A narrow fringe of failed silvering runs along the lower edge of the plate. Mouldings, carved scrolls and turned details stay with their wood. The fine leaf, beading and flutes use a shallow normal map.

| File | Triangles | Parts | Shared maps |
| --- | ---: | ---: | --- |
| `pier_mirror.glb` | 9,108 | 12 | 3 × 2048² |
| `pier_mirror_LOD1.glb` | 3,606 (39.6%) | 12 | Same atlas |

Use LOD1 beyond 10 m. One material with embedded sRGB albedo, linear ORM (occlusion, roughness, metallic) and linear OpenGL +Y tangent normal. Wear is in colour and roughness. The silvered face reflects the environment. Live reflections, collisions, damage and shattering belong to the game.

## Suggested kit

Use `pier_mirror` with `pbr:pier_mirror`. Support the marble `slab` on the gilt pine base. The separate `mirror` is a 0.481 × 1.506 × 0.009 m GlassProp at (0, 1.024, −0.111) m. The frame is split at its joints. Each pine member has a child named Grain_X or Grain_Y and matching `grain_axis` metadata in game space.

| Pine members | Role | Grain |
| --- | --- | --- |
| `frame`, `frame_right` | Left and right stiles with applied moulding | Y |
| `head`, `pediment`, `sill` | Cross members and crest | X |
| `base`, `base_rail`, `base_cap` | Plinth, panelled apron and upper rail | X |
| `pedestal_l`, `pedestal_r` | End blocks | Y |

Godot 4.7.2 adds numeric suffixes to repeated marker names on import. Match the Grain_X or Grain_Y prefix under each member, or read the axis with `part.get_meta("extras")["grain_axis"]`. The GLBs use the exact marker names.

## Reference and interpretation

[C. F. Rice, Wholesale Catalogue of Mirrors, Mouldings, Chicago, 1879, No. 19, pp. 15–16](https://archive.org/details/wholesalecatalog00cfri/page/n18/mode/2up) · [PDF](https://archive.org/download/wholesalecatalog00cfri/wholesalecatalog00cfri.pdf#page=19). The listing specifies a 26 × 80 inch pier and base (0.6604 × 2.032 m), gold leaf, marble and French mirror plate. The plate shows a tall flanked glass, projecting centre block, crest and optional connecting cornice.

The brief treats the nominal size as the complete envelope and supplies the depth, white marble and pine. The standalone design omits the window connection. The slab thickness, plate size, sectional joinery, anthemions, flower bosses, scrolls and wear are interpretations.

The historical catalogue is public domain and used for reference only. All geometry, ornament and textures were made for Salt Creek. No third-party assets or catalogue images are included.

Godot 4.7.2 studio views use camera-to-target distances of 1, 3 and 10 m with framing adjusted for inspection. The close views cover different details. Final hotel lighting and gameplay remain for integration.
