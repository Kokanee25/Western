# Salt Creek · Bath heater

**1.5240 × 1.5000 × 0.6059 m** in width × height × depth order. Use 1 instance.

| Model | Triangles | Albedo | ORM |
| --- | ---: | ---: | ---: |
| bath_heater.glb | 9,668 | 2048² | 2048² |
| bath_heater_LOD1.glb | 3,924 | 2048² | 2048² |

The Blender file holds editable LOD0 with packed textures. Each GLB uses one material and embeds the supplied sRGB albedo and linear ORM PNGs. ORM stores occlusion in red, roughness in green and metallic in blue. Share the atlas across instances. No collision, cameras, lights, normal map or vertex colours are required.

## Assembly

Metres, +Y up, +Z front in glTF. Origin at floor centre of the base. Blender uses +Z up and −Y front. Wood nodes have grain_axis metadata and a Grain_X, Grain_Y or Grain_Z empty. Importers may append numbers to duplicate names.

`heater`, `fire_door`, `tank`, `stand_l`, `stand_r`, `pipes`.

Rotate fire_door about its left vertical hinge. The tank, heater, stands and pipes are independent. Brass valve geometry is carried by pipes. Leak behavior belongs to the game. These are static meshes with part pivots. No damage, hinge, water or animation scripts are bundled.

## Reference and interpretation

[Kochs 1884, p. 54](https://upload.wikimedia.org/wikipedia/commons/7/7e/Price_list_and_barbers%27_purchasing_guide_of_barbers%27_chairs%2C_furniture%2C_and_barbers%27_supplies_.._%28IA_pricelistbarbers00koch%29.pdf#page=54) lists a 12 × 24 inch furnace and 5 ft × 18 inch galvanized tank. [Kochs 1888, p. 107](https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=111) documents heater variants. The upright heater, horizontal vessel and two ring supports follow the project brief.

The stove case is approximately 0.394 × 0.54 m in plan with a 0.73 m crown. I treated 12 × 24 inches as the nominal internal furnace size. The flue turns into a rear wall socket. Stand ring axes are 1.259 m above the floor. The plate gives no complete assembly drawing for this combination. The two branch ends await room plumbing. A 1.524 × 0.4572 m cylinder encloses about 250 L before wall thickness, agreeing with the listed 66 US gallons. A 360 L gameplay setting would exceed this envelope.

The Kochs catalogues are public domain. They postdate the setting and serve as trade references. Geometry, decoration and texture maps were made for Salt Creek. No external models, photographs, logos or stock textures are included. The neutral Godot previews use camera-to-target distances in metres with framing adjusted for inspection.
