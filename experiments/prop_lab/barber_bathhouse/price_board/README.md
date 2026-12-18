# Salt Creek · Shave & bath rates

The two prices are the shop’s own. Check the ten-cent shave and twenty-five-cent bath from the customer’s side of the counter.

**0.35820 × 0.19310 × 0.02070 m** (width × height × depth). Back centre at the origin, +Y up and +Z out from the wall in glTF. Metres. Blender uses its native Z up.

| Model | Triangles | Shared maps |
| --- | ---: | --- |
| price_board.glb | 732 | 1024² albedo + ORM |
| price_board_LOD1.glb | 268 | Same atlas, 37% of LOD0 triangles |

One material. PNG albedo in sRGB and linear ORM with white occlusion, roughness and metallic in RGB order. Textures packed into the LOD0 Blender source and embedded in both GLBs. Reuse the material across instances. No collision, runtime break logic, cameras or lights in the models.

## Construction

The lettering is painted into the board atlas using custom-drawn strokes. Rails, board and corner pins separate.

Parts and grain axes — board (X), top (X), right (Y), bottom (X), left (Y), pin_1, pin_2, pin_3, pin_4. Wooden meshes have a local Grain_X, Grain_Y or Grain_Z child in the GLB. Blender auto-numbers duplicate empty names.

## Reference and interpretation

Kochs lists black bath signs with gilt text on page 195, but gives no dimensions. I used the adjacent 13-inch painted wooden pointing sign for the panel width and half that width for height. The 14 mm frame, single painted face, lettering and layout are shop-specific.

[Theo. A. Kochs, Illustrated Catalogue of Barbers’ Supplies, 1888, p. 195](https://archive.org/details/illustratedcatal03koch/page/195/mode/1up)

The linked records are factual references only. No reference images, third-party models, fonts or stock textures are included. All geometry and material maps were made for Salt Creek. No external asset licences apply.

## Review

Both GLBs checked in Godot 4.7.2. The 12 neutral studio views show LOD0 at camera-to-target distances of 1, 3 and 10 m. Framing adjusts with distance for inspection.
