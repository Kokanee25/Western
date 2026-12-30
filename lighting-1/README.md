# Salt Creek · Saloon daylight

[![Porch posts and the first frame after the weather changes](./changes.jpg)](./changes.jpg)

[All nine comparisons](./comparison.jpg) · [Original game and revised lighting at noon](./noon.jpg) · [First pass on GitHub](https://github.com/Kokanee25/Western/tree/d6bcc98f815a8506653f9245d5a00f14b7d35341/lighting-1)

## Try it in the game

Run the project normally in Godot 4.7 with the Valley world and the Real look. On this branch the lighting is on by default. Press **backslash** to switch it off or back on without moving the camera. The switch lasts for this run. The old Town and the painted look keep their own lighting.

| Launch from the repository root | Result |
| --- | --- |
| `godot --path . -- --world=valley --real` | Daylight, porch fill and the saloon reflection |
| `godot --path . -- --world=valley --real --lighting=low` | Daylight and porch fill with the original glass |
| `godot --path . -- --world=valley --real --lighting=off` | Start with the game's original lighting |

## What to look for

Stand in front of the four-pane window of the New Occidental, near world coordinates (12.8, 2.47, −7.1), looking toward (12.08, 2.19, −9.99). Hold the clock and allow the porch light to settle. Check the underside of the sill, the faces of the boards in shadow and the brightness of the interior. Step sideways to see the porch shift in the glass. Walk through the door to check the existing indoor exposure transition.

## What changed in the second pass

**Porch posts.** The ground light sat so close to the posts that it made the bases look illuminated from below. The two fill lights now sit farther out, have a gentler falloff and contribute diffuse light only. The saloon geometry, paint and glass maps are unchanged.

**Sunbeams.** The clock writes clear-sky sunlight during physics. The indoor lighting and dust used to read it before the sky accounted for clouds. Now the sky runs first, then the room lighting, then the beams. Under solid daytime cloud, direct sunlight falls to zero while diffuse skylight continues. Nighttime keeps the existing moon lighting.

**Abrupt changes.** A jump in sun direction of about five degrees or a change greater than 0.25 in the blended cloud factor resets fog history for one draw and requests an immediate window reflection. A paused view waits for its next draw. Gradual changes retain temporal smoothing. Disabling the experiment restores the previous update order and fog weight.

## How it works

* [RuntimeLighting](./lighting.gd) runs in the [main scene](../scenes/main.tscn). It scales the existing physical sky's direct and ambient light before RealSky evaluates them. Clear daylight gets a stronger sun and less uniform fill. The balance eases back with cloud, dust and sunset. The controller also adjusts the sun's shadow cascades, screen-space ambient occlusion, screen-space indirect lighting and AgX contrast. DayCycle and RealLook still own exposure and indoor adaptation. RoomLight still handles rooms and lamps. SDFGI remains optional.
* [Porch lighting](./porch.gd) reads the existing ground-floor front openings of Valley buildings. Up to four pairs of broad spotlights approximate cool skylight and warm reflected ground light. They fade with distance, weather, sun height and indoor adaptation. These lights cast no shadows, so some light can pass through boards. The renderer approximates indirect light without tracing rays through the whole town.
* [Glass](./glass.gd) is limited to the four original panes at `valley_saloon/front/window_808_154`. A shared 336 × 240 off-axis camera reflects the actual scene and sky. It omits the panes and first-person equipment. Between abrupt sky changes, the reflection updates at most 20 times per second in motion and once every 0.4 s when still. The camera stops refreshing behind the window, outside its view, beyond 18 m and at night. The [shader](./glass.gdshader) combines the reflection with the room behind it, using the existing [saloon map](../surfaces-1/README.md) for waviness, grime and edge shading. It assumes this window's +Z orientation.
* Switching off restores the lighting values, pane materials and render layers. The four panes stay separate draw calls after their first use. No meshes are added. Other windows retain their game materials.

## Comparison conditions

The main scene ran in Godot 4.7.2 Forward+ at 636 × 452. “Previous” shows the first lighting pass on this branch. “Revised” shows the second pass. The nine pairs use the original first-pass captures and new renders at the same camera positions, clock settings and cloud coverage. The first-frame weather comparison uses fresh renders of both controllers. The scene keeps simulating between captures, so the horses and small lighting details can move.

| Distance to target | Target in Valley world coordinates | Direction from target to camera, normalized before use | Vertical field of view |
| --- | --- | --- | --- |
| 1 m | (12.46, 1.62288, −9.987) | (−0.29, 0.09, 1) | 49° |
| 3 m | (12.08, 2.19288, −9.99) | (0.24, 0.095, 1) | 40° |
| 10 m | (11.87, 2.57288, −9.99) | (0.23, 0.035, 1) | 23° |

The clear views use 12:00 and 16:45 on the game clock at 0.16 cloud coverage. The overcast view uses 12:00 at 1.0 coverage. For these captures the game's region filter was set to `--region=saloon,1`, with `--no-folk --no-railway --no-scatter --no-warmup`. The opposite side of the street can show simplified buildings in the reflection. The smaller region is only for the stills. Normal play keeps the full Valley. The images were paired and resized without relighting, retouching or adjusting their contrast.

## Validation

The 10 m noon view shows the change at both posts. Values below are median image luma on a 0–255 scale in the original PNG frames before resizing. They describe brightness in the displayed image.

| Sample | Previous | Revised |
| --- | ---: | ---: |
| Left post base | 210 | 145 |
| Left post middle | 145 | 142 |
| Right post base | 183 | 97 |
| Right post middle | 119 | 115 |
| Red siding below window | 37 | 37 |

The post samples are 17 × 16 pixels starting at (155, 387), (155, 216), (595, 410) and (595, 216). The 45 × 65 siding sample starts at (319, 350). Coordinates start at the upper left. The calculation uses 0.2126 R + 0.7152 G + 0.0722 B.

On the first frame of the jump from clear 16:45 to overcast noon, the previous controller still reported sun energy of 0.313 and active shafts. The revised controller reported zero direct sun energy and inactive shafts. Fog history weight was zero for that draw and back to 0.9 on the next one. Both frames show the same 3 m view. The revised capture returned from the 10 m view while the previous one stayed at 3 m. A separate check kept the camera still throughout the weather change.

All 36 checks passed in a headless run of the main scene. They covered the original switch, light budget, pane breakage, indoor and outdoor transitions, overnight lighting, low mode and cleanup. The new checks also cover the first frame of full cloud, a stationary camera and clock, a gradual return to sunlight, and resuming a paused viewport. The reflection requested 190 updates in 600 simulated moving steps at 60 Hz. This checks scheduling. The capture host used software Vulkan (llvmpipe), so gaming GPU performance remains unmeasured.
