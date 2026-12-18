# Salt Creek · Hats and coats

Seven turned maple pegs on stained pine. The same rail serves coats in the shop and clothes in the bath room.

**0.88900 × 0.05398 × 0.07576 m** (width × height × depth). Back centre at the origin, +Y up and +Z out from the wall in glTF. Metres. Blender uses its native Z up.

| Model | Triangles | Shared maps |
| --- | ---: | --- |
| peg_rail.glb | 2948 | 1024² albedo + ORM |
| peg_rail_LOD1.glb | 1076 | Same atlas, 36% of LOD0 triangles |

One material. PNG albedo in sRGB and linear ORM with white occlusion, roughness and metallic in RGB order. Textures packed into the LOD0 Blender source and embedded in both GLBs. Reuse the material across instances. No collision, runtime break logic, cameras or lights in the models.

## Construction

Each peg can snap independently. Grain_Z follows the dominant axis of the slightly upturned pegs.

Parts and grain axes — rail (X), peg_01 (Z), peg_02 (Z), peg_03 (Z), peg_04 (Z), peg_05 (Z), peg_06 (Z), peg_07 (Z), pin_1, pin_2, pin_3, pin_4. Wooden meshes have a local Grain_X, Grain_Y or Grain_Z child in the GLB. Blender auto-numbers duplicate empty names.

## Reference and interpretation

The auction record describes a 35 × 2⅛ inch rail with seven 2¼ inch pegs. The listing does not firmly date this particular rail. A 19th-century precedent supports the form. The 19 mm board, 8° rise, spacing, fasteners and worn finish are chosen details.

[Willis Henry, Two Shaker Peg Rails, PDF p. 37](https://www.willishenryauctions.com/wp-content/uploads/2024/06/SHAK24-Pic-Catalog.pdf#page=37) · [Cowan’s, painted Shaker peg rail](https://www.bidsquare.com/online-auctions/cowans/shaker-peg-rail-with-paint-2214550)

The linked records are factual references only. No reference images, third-party models, fonts or stock textures are included. All geometry and material maps were made for Salt Creek. No external asset licences apply.

## Review

Both GLBs checked in Godot 4.7.2. The 12 neutral studio views show LOD0 at camera-to-target distances of 1, 3 and 10 m. Framing adjusts with distance for inspection.
