# Salt Creek Hotel · Gentleman’s armchair

Four placements across the parlour and suite parlour. **0.700 × 1.050 × 0.700 m** in X × Y × Z order. The origin sits at floor centre. +Y up, +Z toward the sitter’s knees. The packed Blender file uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Active maps |
| --- | ---: | ---: | --- |
| 0 | 4,024 | 17 | 3 × 1024² |
| 1 | 1,548 | 17 | 3 × 1024² |

Switch to LOD1 beyond 10 m. Both meshes use one shared atlas material. Albedo is sRGB. ORM is linear with red occlusion, green roughness and blue metallic. The OpenGL +Y normal gives small folds, fringe and incised trim. Wear uses colour and roughness.

## Suggested kit

Use `parlour_armchair` with `pbr:parlour_armchair`. Red plush is embedded for the suite. For the ladies’ parlour swap only the base colour to [parlour_armchair_albedo_green.png](parlour_armchair_albedo_green.png) at the same resolution on both levels. Share that variant across placements. The two colours use identical geometry, UVs, ORM and normals.

Treat the cushion assemblies, sewn buttons and arm pads as cloth. The other members split along the marked axes via WoodFracture. The carvings and mouldings stay with their timber.

`front_rail` (X), `seat`, `legs` (Y), `frame` (Y), `rail_1` (Z), `arms` (Z), `arm_pad_1`, `upright_1` (Y), `back`, `legs_right` (Y), `post_2` (Y), `rail_2` (Z), `arms_right` (Z), `arm_pad_2`, `upright_2` (Y), `lower_rail` (X), `crest` (X)

## References and interpretation

[D. B. H. Power, square-arm suite](https://archive.org/details/dbhpower00dbhp/page/n25/mode/1up) and [plush suite](https://archive.org/details/dbhpower00dbhp/page/n26/mode/1up), c. 1886, show the paired forms and upholstery choices. [Mason, 1881, printed p. 4](https://archive.org/details/illustrated00john/page/n5/mode/1up) shows buttoned backs, crest ornament and turned feet. A [walnut parlour set attributed by its dealer to 1880](https://www.1stdibs.com/furniture/seating/living-room-sets/american-late-victorian-renaissance-revival-parlor-sofa-chair-set/id-f_29370952/) supports the material choice. The dealer date is an attribution.

No dimensions are printed for the gentleman’s chair. The brief scales its width and height to the suite. The frame mesh is the first vertical rear member. The crown profile, rosette, pattern of buttons, worn arm fronts and change of nap on the leading cushion are original. Sizes follow the brief.

Period catalogues are public domain. Dealer photography is reference only. All geometry and textures are original Salt Creek work. No outside images, models or branding are included. Godot 4.7.2 previews use adjusted framing at 1, 3 and 10 m. Collision and behaviour remain for integration.
