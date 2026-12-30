# Salt Creek · Runtime lighting 01

[![Noon window before and after](./noon.jpg)](./noon.jpg)

[Open the matched saloon comparison](./comparison.jpg)

Run the project normally in Godot 4.7 with the Valley world and the Real look. On this branch the lighting is on by default. Press **backslash** to switch it off or back on without moving the camera. The switch lasts for this run. The old Town and the painted look keep their own lighting.

| Launch from the repository root | Result |
| --- | --- |
| `godot --path . -- --world=valley --real` | Daylight, porch fill and the saloon reflection |
| `godot --path . -- --world=valley --real --lighting=low` | Daylight and porch fill with the original glass |
| `godot --path . -- --world=valley --real --lighting=off` | Start with the game's original lighting |

## What to look for

Stand in front of the four-pane window of the New Occidental, near world coordinates (12.8, 2.47, −7.1), looking toward (12.08, 2.19, −9.99). Hold the clock and allow the porch light to settle. Check the underside of the sill, the faces of the boards in shadow and the brightness of the interior. Step sideways to see the porch shift in the glass. Walk through the door to check the existing indoor exposure transition.

## How it works

* [RuntimeLighting](./lighting.gd) runs in the [main scene](../scenes/main.tscn). It scales the existing physical sky's direct and ambient light before RealSky evaluates them. Clear daylight gets a stronger sun and less uniform fill. The balance eases back with cloud, dust and sunset. The controller also adjusts the sun's shadow cascades, screen-space ambient occlusion, screen-space indirect lighting and AgX contrast. DayCycle and RealLook still own exposure and indoor adaptation. RoomLight still handles rooms and lamps. SDFGI remains optional.
* [Porch lighting](./porch.gd) reads the existing ground-floor front openings of Valley buildings. Up to four pairs of broad spotlights approximate cool skylight and warm reflected ground light. They fade with distance, weather, sun height and indoor adaptation. These lights cast no shadows, so some light can pass through boards. The renderer approximates indirect light without tracing rays through the whole town.
* [Glass](./glass.gd) is limited to the four original panes at `valley_saloon/front/window_808_154`. A shared 336 × 240 off-axis camera reflects the actual scene and sky. It omits the panes and first-person equipment. Updates are capped at 20 per second in motion and one every 0.4 s when still. The camera stops refreshing behind the window, outside its view, beyond 18 m and at night. The [shader](./glass.gdshader) combines the reflection with the room behind it, using the existing [saloon map](../surfaces-1/README.md) for waviness, grime and edge shading. It assumes this window's +Z orientation.
* Switching off restores the lighting values, pane materials and render layers. The four panes stay separate draw calls after their first use. No meshes are added. Other windows retain their game materials.

## Comparison conditions

These frames come from the game's main scene in Godot 4.7.2 Forward+ at 636 × 452. Within each row the two views share a camera, world geometry, base materials, clock setting, cloud coverage and exposure controls. Running the scene between frames lets small changes through. For example, the afternoon exposure read 0.96326 and 0.96340. The right side switches on the whole experiment, including the four-pane glass shader. Both sides use the in-game timber and paint. The temporary scanned timber from the earlier texture study is absent.

| Distance to target | Target in Valley world coordinates | Direction from target to camera, normalized before use | Vertical field of view |
| --- | --- | --- | --- |
| 1 m | (12.46, 1.62288, −9.987) | (−0.29, 0.09, 1) | 49° |
| 3 m | (12.08, 2.19288, −9.99) | (0.24, 0.095, 1) | 40° |
| 10 m | (11.87, 2.57288, −9.99) | (0.23, 0.035, 1) | 23° |

The clear views use 12:00 and 16:45 on the game clock at 0.16 cloud coverage. The overcast view uses 12:00 at 1.0 coverage. For these captures the game's region filter was set to `--region=saloon,1`, with `--no-folk --no-railway --no-scatter --no-warmup`. The opposite side of the street can show simplified buildings in the reflection. The smaller region is only for the stills. Normal play keeps the full Valley. The images were paired and resized without relighting, retouching or adjusting their contrast.

At 3 m in the overcast pair, the original frame still shows strong indoor light shafts just after the change from late afternoon. Treat that row as a check on the window and siding. The interior did not settle equally in the two frames.

At 10 m, look at the bottom of the porch posts. The current local fill can make those patches too bright. The window also changes back to standard glass at its distance limit and uses standard glass while its texture loads. This pass targets daylight on the existing frontage. It does not implement Unreal's Lumen.

## Validation

A headless run of the main scene checked the keyboard switch, four live panes, light budget, sun and sky balance, reflection refresh limits, walking inside, facing away, distance, cloud cover, midnight, switching off, low mode and a shattered pane. All 19 checks passed. The reflection requested 190 updates in 600 simulated moving steps at 60 Hz. This measures scheduling only. The capture host used CPU Vulkan (llvmpipe), so gaming GPU performance remains unmeasured.
