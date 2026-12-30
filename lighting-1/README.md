# Salt Creek · Painted wood and glass

[![Noon at the New Occidental, before and after the material changes](./window.jpg)](./window.jpg)

[All nine before-and-after pairs](./materials.jpg) · [Earlier lighting comparisons](./comparison.jpg) · [Porch and weather fixes](./changes.jpg)

## Try it in the game

Run the Valley world in Godot 4.7 with the Real look. **Press `]` to switch just the materials** while the lighting stays on. Backslash switches the whole lighting experiment off and on. Neither switch changes saved settings. The painted look and the old Town keep their own materials.

| Launch from the repository root | Result |
| --- | --- |
| `godot --path . -- --world=valley --real` | Current lighting, worn paint and glass |
| `godot --path . -- --world=valley --real --materials=off` | Same daylight with the previous timber and glass |
| `godot --path . -- --world=valley --real --lighting=low` | Current paint and lighting, original game glass, no mirror camera |
| `godot --path . -- --world=valley --real --lighting=off` | Original game lighting and materials |

Stand near (12.8, 2.47, −7.1) and look toward (12.08, 2.19, −9.99). Let the texture load, then step sideways. Look for the porch shifting across the panes, the staircase behind them and the difference in sheen between the red paint and exposed wood.

## What changed

The [material bindings](./saloon.gd) cover one ground-floor saloon window bay. They use the [existing saloon map](../surfaces-1/README.md#saloon-map-layout) and the existing geometry. The texture import now generates mipmaps for distance filtering.

* **Wood.** The [wood shader](./paint.gdshader) reads pigment, surface normals, ambient occlusion and roughness. Intact paint has a smoother finish than worn, dusty wood. The 41 pieces include 21 siding sections, 18 trim and sash pieces, and two posts. The second post mirrors the first post’s scan. The siding uses each board’s full length because the bottom 90 cm below deck level are visible from the street.
* **Glass.** The [pane shader](./pane.gdshader) combines the reflected street and the room behind the glass. It calculates front and back reflections from the viewing angle. Waviness bends the reflection. Dust scatters it and picks up light from the scene. The [previous shader](./glass.gdshader) remains available with `]`.
* **Scope and cost.** The bay pieces draw individually after first use. Switching off restores their appearance but does not re-batch them. A damaged board gives way to the game's damage shader. Other buildings retain their previous materials. In the 1 m view, the narrow horizontal change in colour just below the sill is in the existing pigment map. It remains in place as the lighting changes.

## Matched views

The **Before** frames are the original PNG captures of the [preceding lighting pass](https://github.com/Kokanee25/Western/tree/080fc557b3b278b028ea9e926f87a883183e2cfb/lighting-1). The **After** frames use the same main scene, camera poses, runtime lighting, exposure controls, clock and cloud settings. The game simulates between shots, so horses and small details can move. Both sets were captured in Godot 4.7.2 Forward+ at 636 × 452 per frame.

| Distance to target | Target in Valley world coordinates | Direction from target to camera, normalized before use | Vertical field of view |
| --- | --- | --- | --- |
| 1 m | (12.46, 1.62288, −9.987) | (−0.29, 0.09, 1) | 49° |
| 3 m | (12.08, 2.19288, −9.99) | (0.24, 0.095, 1) | 40° |
| 10 m | (11.87, 2.57288, −9.99) | (0.23, 0.035, 1) | 23° |

The clear views use 12:00 and 16:45 on the game clock at 0.16 cloud coverage. The overcast view uses 12:00 at 1.0 coverage. For these captures the game's region filter was set to `--region=saloon,1`, with `--no-folk --no-railway --no-scatter --no-warmup`. The opposite side of the street can show simplified buildings in the reflection. The smaller region is only for the stills. Normal play keeps the full Valley. The images were paired and resized without relighting, retouching or adjusting their contrast.

## Validation

All 48 checks passed in a headless run of the main scene, including the materials switch, texture bindings, full board coverage, lighting restoration, cloud changes, reflection scheduling, board damage, pane breakage and low mode. This host uses software Vulkan (llvmpipe). Gaming GPU performance remains unmeasured.

## Earlier lighting work

[Original game and second lighting pass at noon](./noon.jpg) · [First lighting pass](https://github.com/Kokanee25/Western/tree/d6bcc98f815a8506653f9245d5a00f14b7d35341/lighting-1)

**Porch posts.** The ground light sat so close to the posts that it made the bases look illuminated from below. The two fill lights now sit farther out, have a gentler falloff and contribute diffuse light only. That lighting comparison kept the saloon materials fixed.

**Sunbeams.** The clock writes clear-sky sunlight during physics. The indoor lighting and dust used to read it before the sky accounted for clouds. Now the sky runs first, then the room lighting, then the beams. Under solid daytime cloud, direct sunlight falls to zero while diffuse skylight continues. Nighttime keeps the existing moon lighting.

**Abrupt changes.** A jump in sun direction of about five degrees or a change greater than 0.25 in the blended cloud factor resets fog history for one draw and requests an immediate window reflection. A paused view waits for its next draw. Gradual changes retain temporal smoothing. Disabling the experiment restores the previous update order and fog weight.

### Runtime lighting

* [RuntimeLighting](./lighting.gd) runs in the [main scene](../scenes/main.tscn). It scales the existing physical sky's direct and ambient light before RealSky evaluates them. Clear daylight gets a stronger sun and less uniform fill. The balance eases back with cloud, dust and sunset. The controller also adjusts the sun's shadow cascades, screen-space ambient occlusion, screen-space indirect lighting and AgX contrast. DayCycle and RealLook still own exposure and indoor adaptation. RoomLight still handles rooms and lamps. SDFGI remains optional.
* [Porch lighting](./porch.gd) reads the existing ground-floor front openings of Valley buildings. Up to four pairs of broad spotlights approximate cool skylight and warm reflected ground light. They fade with distance, weather, sun height and indoor adaptation. These lights cast no shadows, so some light can pass through boards. The renderer approximates indirect light without tracing rays through the whole town.
* [Glass](./glass.gd) is limited to the four original panes at `valley_saloon/front/window_808_154`. A shared 336 × 240 off-axis camera reflects the actual scene and sky. It omits the panes and first-person equipment. Between abrupt sky changes, the reflection updates at most 20 times per second in motion and once every 0.4 s when still. The camera stops refreshing behind the window, outside its view, beyond 18 m and at night. The [earlier shader](./glass.gdshader) combines the reflection with the room behind it, using the existing [saloon map](../surfaces-1/README.md) for waviness, grime and edge shading. It assumes this window's +Z orientation.
* Switching off restores the lighting values, pane materials and render layers. The four panes stay separate draw calls after their first use. No meshes are added. Other windows retain their game materials.
