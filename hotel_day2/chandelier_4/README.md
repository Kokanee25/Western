# Salt Creek Hotel · Four-light kerosene chandelier

Four instances across the dining room, gallery and lobby. **0.86 × 1.45 × 0.86 m** in X × Y × Z order. +Y up, +Z front and origin at the centre of the footprint on the lowest plane. The packed Blender file uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

The hook carries four alternating chain links above a turned stem. Each bent arm supports a chased brass fount, a wick adjuster, open etched globe and sooted chimney. There are nineteen cut-glass drops. One is missing from the front gallery. The lamp is supplied unlit.

All parts share a single RGBA albedo atlas. The glass uses fractional opacity and the metal has full opacity. The shared material uses glTF BLEND. Check transparent draw order under the final room lighting, particularly when viewed through multiple globes.

| File | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| `chandelier_4.glb` | 5,982 | 47 | 3 × 1024² |
| `chandelier_4_LOD1.glb` | 2,404 (40.2%) | 47 | 3 × 1024² |

Use LOD1 beyond 10 m with the same atlas. One shared material. Albedo is sRGB. ORM is linear with occlusion in red, roughness in green and metallic in blue. The linear OpenGL +Y tangent normal carries shallow relief. Wear uses colour and roughness.

## Suggested kit

Use `chandelier_4` with `pbr:chandelier_4`. Position the ceiling canopy at Y 1.450 m above the origin. Keep `ceiling_hook` fixed, suspend `chain`, `stem` and `hub`, and release the lower assembly on a hit. The suffixes 1–4 run +X, +Z, −X, −Z. Each lamp centre is 0.312 m from the stem. Put kerosene flame effects above the burners at about Y 0.425 m. Use GlassProp for each `globe_*`, `chimney_*` and `prism_*`. The brass bends. Use the game’s spill and fire logic on the four founts.

## Sources and interpretation

[Cornelius & Sons, 1876](https://archive.org/details/cornelius-sons-1876), for hanging proportions and globe ornament only. The source is a gas fitting catalogue. The brief selects a 57 × 34 inch envelope. [American Belgian Lamp Co., 1890, pp. 5–8 and 43–49](https://archive.org/details/catalogue00amer/page/n9/mode/2up) informs the shape and scale of the fount and chimney only. This reference is eight years later than the setting. [US patent 233433, October 19, 1880](https://patents.google.com/patent/US233433A/en) documents a contemporary kerosene chandelier. Its internal oil circuit is not reproduced. The four independent founts, trellis etching, missing prism and wear are design choices.

Historical trade publications and patent references where applicable are public domain. Reference use only. Original geometry, textures and decoration for Salt Creek. No third-party art, fonts or brands are embedded.

Tested in a separate Godot 4.7.2 studio. The 1, 3 and 10 m distances are measured to the framing target with the lens adjusted for inspection. Collision and gameplay remain for integration.
