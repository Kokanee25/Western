# Salt Creek · Main Street at 1080p

[![Morning looking east from the road, past the saloon and jail](./east.png)](./east.png)

| Camera | 10 am | 4:45 pm |
| --- | --- | --- |
| Looking east | [Street and jail](./east.png) | [Street and jail](./east-late.png) |
| Across the road | [Saloon and hitching rail](./across.png) | [Saloon and hitching rail](./across-late.png) |

[Looking back west](./west.png) · [Close to the glass](./glass.png) · [Three comparisons with Bodie](./photographs.jpg)

## Backyard

| Salt Creek · Saloon | Backyard · Greengage |
| --- | --- |
| [![The saloon seen from across the road](./across.png)](./across.png) | [![Greengage storefront by RezAIT00](https://raw.githubusercontent.com/RezAIT00/backyard/1a5aa202c760431a351d35557823845b57432f15/docs/pictures/store_front.jpg)](https://github.com/RezAIT00/backyard/blob/1a5aa202c760431a351d35557823845b57432f15/docs/pictures/store_front.jpg) |

In [RezAIT00’s Greengage view](https://github.com/RezAIT00/backyard/tree/1a5aa202c760431a351d35557823845b57432f15), you can follow the green trim right across the shop, pick out the recessed entrance and see through the glass in shade. At Salt Creek the worn timber around one window stands out, but the finish changes abruptly at the next window. The horses merge with the shaded ground. The sun direction and architecture differ between the two views. For the dirt and timber, the photographs below give a closer reference.

## Three priorities

1. **Unfinished lots dominate the wide views.** Looking west makes the scale of the blank walls obvious. The pale post in the road is a location marker. Both draw the eye before the detailed saloon does. Treat the blocks as unfinished buildings when judging the scene. Surface work on existing walls can reduce the contrast, but it has a limit.
2. **The road looks too uniform.** The long grooves in the east and west views stay sharply defined across broad stretches of even brown. In Bodie, pale compacted earth gives way to loose grit and irregular edges. Break up the tracks with patches of worn dirt, changing their width, depth and roughness along the road. Start here for the largest improvement within a surfaces-only pass.
3. **The porch loses detail in shade.** In the morning view the horses blend into the dark earth, while a strip of the supports beneath the study window catches a bright glow. The 4:45 pm sun picks out the nearest horse again. That frame also shows a bright spot farther along the north sidewalk. Its source is unconfirmed. Check the local bounce across the frontage before increasing the global exposure. A useful check is whether you can follow a rein down to a horse’s chest and still see a dark contact shadow under its hooves, with the sunny road at the same exposure.

## Reflections

| View from the road | View from the porch |
| --- | --- |
| [![Jail and horses in the reflection camera](./across-mirror.png)](./across-mirror.png) | [![Jail, horses and porch beams in the reflection camera](./glass-mirror.png)](./glass-mirror.png) |
| [Finished street view](./across.png) | [Finished glass close-up](./glass.png) |

These are the 336 × 240 images that [the reflection camera](../glass.gd) supplied to the four panes of the window nearest the entrance. The jail's stone wall, barred opening and red door shift behind the porch posts as the camera moves. The wall is much fainter in the finished glass, where the saloon interior shows through. Only this window uses the live reflection in this study.

## Bodie photographs

[![Salt Creek and Bodie side by side, comparing road, timber and glass](./photographs.jpg)](./photographs.jpg)

These later photographs of Bodie, California, show how sunlit dirt, timber and glass read in a surviving Western town. They were resized in full for the comparison sheet. Each photograph retains its own license. None is used in the game.

- [Main Street looking south](https://commons.wikimedia.org/wiki/File:Bodie_Ghost_Town%2C_CA_1999_%286354553607%29.jpg) by inkknife_2000 · [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/)
- [Bodie streets](https://commons.wikimedia.org/wiki/File:Bodie_streets.jpg) by Jon Sullivan · Public domain
- [Boone Store window reflecting the Wheaton & Hollis Hotel](https://commons.wikimedia.org/wiki/File:Bodie_1989_28.jpg) by LBM1948 · [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)

## How the frames were made

These are Godot 4.7.2 Forward+ captures of the [game at 00368a31](https://github.com/Kokanee25/Western/tree/00368a31e949c77ae29910edfde7cc2bac095d7a) on software Vulkan. The capture read the game viewport directly at 1920 × 1080 with a 1.0 render scale. It used the Valley world, Real look, revised lighting, contact shadows and the refined saloon materials. No scenery, geometry, textures or lights were added for this review. The PNGs are unretouched.

The main scene used `--region=34:0,94` for the town, with railway and townsfolk disabled. It kept the terrain, vegetation, boardwalks and street dressing. The render log confirmed all seven detailed Main Street buildings loaded. From west to east on the north side they are the general store, saloon, hotel, doctor's office, barber and undertaker. The jail is on the south side. [The layout](../../config/valley.json) also has ten building lots without building specifications. [ValleyMarkers](../../src/world/valley_markers.gd) supplies plain blocks for those lots. A wide view includes them. Godot also warned that it skipped five interior slat details in the saloon and undertaker buildings.

The first two cameras repeat the earlier Main Street study. The game clock read approximately 10:00 after the world initialized. For the late views the clock was set to 16:45. The cloud coverage was 0.16 throughout. The camera settings below use metres in Valley world coordinates and vertical field of view. The runtime sky and exposure controls stayed on.

| View | Eye | Target | Field of view |
| --- | --- | --- | --- |
| Looking east | (3, 1.85, −0.6) | (28, 3.45, −2.1) | 54° |
| Across the road | (8.4, 1.78, 1.8) | (13.6, 2.16, −9.7) | 42° |
| At the saloon glass | (9.82, 2.45, −6.65) | (11.68, 2.66, −10.1) | 40° |
| Looking west | (25.4, 1.82, −0.6) | (−5, 2.5, −2.8) | 53° |

The two earlier studies used different setups. The [last material study](../finish.jpg) loaded the saloon alone. The earlier street study came from a separate art experiment. This review uses the current runtime branch as it stands. These comparisons cannot isolate a single change in lighting or materials.
