# Salt Creek Hotel · Desk call bell

One on the lobby desk. **0.1016 × 0.078 × 0.1016 m** in X × Y × Z order. +Y up, +Z front and origin at the centre of the footprint on the lowest plane. The packed Blender file uses native Z up.

[Front](previews/front_3m.jpg) · [Side](previews/side_3m.jpg) · [Three-quarter](previews/three_quarter_3m.jpg) · [Detail](previews/close_1m.jpg)

The four-inch nickel gong has a rolled lip above a low, fluted cast-iron foot. Japanning has chipped through the gold hairline. Finger marks dull the shoulder while the plunger is rubbed bright.

| File | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| `call_bell.glb` | 1,480 | 5 | 3 × 1024² |

LOD0 only. One shared material. Albedo is sRGB. ORM is linear with occlusion in red, roughness in green and metallic in blue. The linear OpenGL +Y tangent normal carries shallow relief. Wear uses colour and roughness.

## Suggested kit

Use `call_bell` with `pbr:call_bell` as a loose iron prop. Keep `base`, `pedestal`, `gong` and `hammer` together. The separate `plunger` can travel a few millimetres down local Y. Trigger the ring in game on a press, strike or drop. No sound or script is embedded.

## Sources and interpretation

[Sargent & Co., 1877 hardware catalogue, printed p. 862](https://archive.org/details/sargent-catalog-1877/page/n976/mode/1up) shows two pedestal call bells. The silver-white diameter table immediately above them applies to hand bells. The 101.6 mm gong is therefore the hotel brief’s four-inch choice. The 78 mm overall height, lower foot, nickel finish, pinstripe, plunger and simulated fingerprints are interpretations.

Historical trade publications and patent references where applicable are public domain. Reference use only. Original geometry, textures and decoration for Salt Creek. No third-party art, fonts or brands are embedded.

Tested in a separate Godot 4.7.2 studio. The 1, 3 and 10 m distances are measured to the framing target with the lens adjusted for inspection. Collision and gameplay remain for integration.
