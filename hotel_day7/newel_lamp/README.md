# Salt Creek Hotel Â· The stair bearer

Two lamps on the grand stair. Seat the round base on a newel cap. **0.400 Ã— 1.100 Ã— 0.400 m** in X Ã— Y Ã— Z order. Floor centre at the origin, +Y up and +Z forward. Native Blender Z up in the packed source.

[Front](previews/front_3m.jpg) Â· [Side](previews/side_3m.jpg) Â· [Three-quarter](previews/three_quarter_3m.jpg) Â· [Detail](previews/close_1m.jpg)

| LOD | Triangles | Meshes | Maps |
| --- | ---: | ---: | --- |
| 0 | 5,636 | 6 | 3 Ã— 1024Â² |
| 1 | 2,148 | 6 | 3 Ã— 1024Â² |

Switch to LOD1 beyond 10 m. One material and one atlas set for both levels. Albedo is sRGB. Linear ORM uses red occlusion, green roughness and blue metallic. The OpenGL +Y normal carries relief. Wear uses albedo and roughness.

## Suggested kit

Use `newel_lamp` with `pbr:newel_lamp`. Fix base to the post. Treat figure as solid bronzed spelter. Brass font, burner and gallery are distinct. The shade uses GlassProp. Use the kerosene spill response if dislodged. The flame belongs above the burner near Y 0.85 m. Check glass alpha against nearby transparencies.

Grain directions appear in parentheses. `base`, `figure`, `font`, `burner`, `gallery`, `shade`

## Sources and interpretation

[American Belgian Lamp Co., 1890, pp. 5–8](https://archive.org/details/catalogue00amer/page/n9/mode/2up) informs the oil fount only. [American figural newel light NPL 010812-1, c. 1880](https://www.antiquelight.com/Table%26NewelLampsB.html) establishes the period of sculptural stair fittings. A [classical female newel figure described in the Montecito Journal](https://www.montecitojournal.net/2025/03/11/newel-post-gas-lighting-fixture/) provides a second subject reference. The historical gas fittings inform the sculpture alone.

The height is the brief’s estimate. The robed bearer, high bun, twin raised arms, ornamented hem, burnished bronze and frosted etched shade are original. The 1890 supplier postdates the setting by eight years.

Public-domain trade works used for reference only. All geometry, textures and decoration are original to Salt Creek. No third-party art or fonts are embedded. The Godot 4.7.2 studio uses variable focal lengths at 1, 3 and 10 m to the target. Collision, fracture and gameplay remain for integration.
