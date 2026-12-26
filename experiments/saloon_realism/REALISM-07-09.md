# Realism 07–09 · At the counter

**Waiting for Sean.** Local stills and motion are ready. The full-saloon check is outstanding. Sean approved continuing after 06. The earlier stop in the handoff is historical. Keep 07–09 open until the room evidence and Sean's review are complete.

Open `build/realism79-b/index.html` locally. Try **Portrait**, compare 06 and 09, then use **Motion** to watch the two synchronized four-second approaches. The right-hand menu includes a separate temporal preview for each view. [Fixed measurements](passes/local79.json) come from [the second local capture](https://github.com/Kokanee25/Western/commit/2de3e2b69098a2275e42aad79988d3f429b9e022). All images and clips stay outside Git.

## Visual judgment

Keep the thinner haze, the brim correction and the shift of attention. In the first attempt the smoke lifted too much of the wood out of shadow. In the second, the 21:30 median at the bar was 23.52 instead of 40.2 on a 255-point scale. The brass still reads clearly against the shelves. The glass and beard look steadier with temporal antialiasing, though it softens the eyes in motion.

At about 1.25 seconds the bartender blinks, then raises his gaze. The hat stays clear of the hair in the revised front and side views. There is still a dark opening beside the collar and the sleeve seam looks drawn on. The glassware repeats too evenly. The broad window shadow across the waist in daylight needs work. Keep the background blur for the close portrait only. Test less blur before using it for a free camera.

| Cumulative stage | Intervention |
|---|---|
| 06 | Repeatable control using the isolated service set, worn lamps, counter reflection and a standing subject. The local window and key are shared by both sides at each hour. |
| 07 | Building-local fog with a rising smoke layer and drifting illuminated dust. The lights and exposure stay fixed within the sequence. |
| 08 | Skin, eyes, beard, hair and clothing treatments. The local subject adds posture, breathing, eye movement, blinking, a brim mask and an eye reflection. |
| 09 | Display curve, saturation and edge falloff. The local camera pulls focus only after leaving the lamp. |
| Reset | Remove the treatments, restore the pose and compare every RGB pixel against the control before enabling temporal antialiasing. |

## Fixed results

Godot 4.7.2 Forward+ on Intel UHD Graphics. Four angles, five fixed frames and one temporal preview per angle at 1280 × 720. The counter slice uses the building's layout, simplified furniture and a staged window. Daylight and dusk are approximations. The reference in this test is the new local control, separate from the older valley imagery in run 560.

| View | Median 06 → 09 | Dark area 06 → 09 | Mean change 06 → 09 | Reset pixels changed | Mean reset error |
|---|---:|---:|---:|---:|---:|
| Bar, 21:30 | 11.81 → 23.52 | 61.93% → 44.25% | 9.269 | 0 | 0 |
| Portrait, 21:30 | 9.28 → 15.68 | 74.60% → 58.81% | 11.346 | 0 | 0 |
| Dusk, 17:36 | 22.06 → 29.66 | 48.28% → 36.20% | 6.974 | 585 | 0.0007964 |
| Day, 12:00 | 18.47 → 25.54 | 52.06% → 44.10% | 8.432 | 89 | 0.0000958 |

Dark means display luma below 20.4. Changes are mean absolute RGB channel differences on 0–255. Dusk has 34 pixels with a channel changing by more than five on reset and one channel differs by 82. Day has two such pixels and a maximum of seven. The changed pixels cluster around shelf details and glass. The cause remains open. The final grade kept all channels below 255 by design. This does not establish that lost highlights were recovered.

Both H.264 files decoded at 24 fps with 96 frames apiece. Every consecutive frame differed on a four-pixel sampling grid. Frames from the blink, head lift and last pose were inspected. The move and lamp signal are the same in both clips. The pose is an isolated animation test. Live NPC motion, contacts, schedules, full-room reflections and performance remain unverified.

The 15 existing Python tests passed. Separate Godot checks covered three environment restores and a monotone grade. The scene reported zero study faults and seven leaked texture RIDs at shutdown. A small separate reflection diagnostic stopped responding after its checks and was stopped. It did not establish the cause. Revisit renderer shutdown before long batches.

## Next check

The [full-scene runner](passes/take.gd) and [request](passes/request.txt) are prepared. The dedicated launcher automatically publishes results. Wait for Sean's approval of the 50 public stills and aggregate measurements before launching. No new paid job was submitted. Preserve the original budget controls and frozen runs. Keep the two clips local.

The full comparison uses ten paused views, the approved day, Wick and Balanced lighting, with matched camera, structure, light and cast checks. It applies supported character material changes while keeping the game's own posing. The service-set eye light, hair plane, simulated counter reflection, window and portrait focus remain local. [Export](passes/measure.py) limits outputs to five stills per camera and two aggregate JSON files. The mock capture, parser and synthetic export checks are preparation only. Check run status, cost, termination, ledger, rendered differences and the published set before declaring room verification complete.

Stay at 07–09. After approval, recommend **Max for Realism 10** to separate engine issues from scene and material defects using matched evidence. Do not begin engine work automatically.

## Repeat the local study

Use the prepared [service study](SERVICE-05.md) project with the lab scripts and shader files in place. Point the actor argument to the local source and use a fresh ignored folder. Check available memory and disk first. The renderer keeps the four comparisons and capped MJPEG streams in that folder. Remove the temporary streams only after verifying the encoded clips.

```text
godot --path <project> --rendering-driver vulkan --fixed-fps 24 --audio-driver Dummy --resolution 1280x720 --quit-after 665 -s res://experiments/saloon_realism/tests/take79.gd -- --service --mode=pair --actor=<glb> --out=<absolute-folder>
ffmpeg -n -framerate 24 -f mjpeg -i <absolute-folder>/06.mjpg -an -c:v libopenh264 -b:v 7200k -pix_fmt yuv420p -movflags +faststart <absolute-folder>/06.mp4
ffmpeg -n -framerate 24 -f mjpeg -i <absolute-folder>/09.mjpg -an -c:v libopenh264 -b:v 7200k -pix_fmt yuv420p -movflags +faststart <absolute-folder>/09.mp4
python experiments/saloon_realism/tests/review79.py <absolute-folder>
```
