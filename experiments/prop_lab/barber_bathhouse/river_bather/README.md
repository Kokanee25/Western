# Salt Creek · The River Bather

The private bath gets the smallest picture. An adult woman sits at the river’s edge, seen from behind, with linen across her lap.

**0.30700 × 0.38700 × 0.01878 m** (width × height × depth). Back centre at the origin, +Y up and +Z out from the wall in glTF. Metres. Blender uses its native Z up.

| Model | Triangles | Shared maps |
| --- | ---: | --- |
| river_bather.glb | 824 | 1024² albedo + ORM |
| river_bather_LOD1.glb | 328 | Same atlas, 40% of LOD0 triangles |

One material. PNG albedo in sRGB and linear ORM with white occlusion, roughness and metallic in RGB order. Textures packed into the LOD0 Blender source and embedded in both GLBs. Reuse the material across instances. No collision, runtime break logic, cameras or lights in the models.

## Construction

Four mitred rails, wood backing, separate mounted paper and brass pins. Unglazed. The artwork is an original AI-generated insert made with OpenAI image generation for Salt Creek.

Parts and grain axes — top (X), right (Y), bottom (X), left (Y), back (X), sheet, pin_1, pin_2, pin_3, pin_4. Wooden meshes have a local Grain_X, Grain_Y or Grain_Z child in the GLB. Blender auto-numbers duplicate empty names.

## Reference and interpretation

The Chicago catalogue records a 263 × 343 mm sheet for a period etching. This new composition uses a 202 × 303 mm opening and a narrow 22 mm stained frame. The lightly foxed margins and the owner’s choice of subject are fictional.

[Art Institute of Chicago, Manet, Seated Nude, 1858–60, catalogue 1](https://publications.artic.edu/manet/reader/manetart/section/140027)

The linked records are factual references only. No reference images, third-party models, fonts or stock textures are included. All geometry and material maps were made for Salt Creek. No external asset licences apply.

## Review

Both GLBs checked in Godot 4.7.2. The 12 neutral studio views show LOD0 at camera-to-target distances of 1, 3 and 10 m. Framing adjusts with distance for inspection.
