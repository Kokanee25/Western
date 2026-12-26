# Realism 05 · Light returned from the bar

**Review the worn lamp with reflected light.** Open `build/service05.html` in the local lab and drag the divider across the reservoir. Choose Worn on the left to isolate the reflection. Choose Out to see what the near lamp contributes to the room. The wide shot, detail view and four-second clip use temporal antialiasing. The slider uses fixed frames.

The polished reservoir loses texture in the brightest patch. The worn finish recovers the grain, but the underside of the bowl turns almost black. Two low, warm lights aimed only at the lamp layer bring out the bowl and seam. I recommend keeping the worn finish and testing the returned light in the actual room. The two small highlights under the seam should merge into a broader reflection. The far lamp also leaves a harsh streak on the wood in the oblique detail.

## What changed

The [service study](tests/service.gd) reads the building’s bar and back-bar positions, kit dimensions, eight arched silvered panes, both oil lamp placements and the second service point. A reflected camera at half resolution supplies the eight coplanar panes. The set draws 84 row props and 16 individual props, with deterministic row variation. Most furniture uses member bounds. The cutouts use the original contours. Other walls, overhead sources and cool fill approximate the surroundings.

The test applies Balanced at 21:30 to the two bar lights. Each has 0.42 energy, 7 m reach and 1.35 falloff. Only the near bar lamp casts shadows. A static reflection probe excludes the lamps and the mirror surfaces. It keeps its initial lighting through extinction, so the off comparison measures direct and simulated returned light with the probe held fixed. No automatic exposure or depth of field.

The [draft driver](variant/draft.gd) samples each flame independently at an absolute time. Its intensity follows the game's oil lamp oscillation. It bends the tip, keeps the wick seated and drives the bulb glow and direct light together. The static shader defaults preserve earlier views. This control runs only in the local test.

## Fixed comparisons

Godot 4.7.2 Forward+ on Intel UHD Graphics produced 12 fixed PNGs at 1280 × 720. At both cameras the polished reset and the relit frame matched their respective references in every RGB pixel. The extra light changed 16,481 pixels across the bar and 62,457 in the close view. The rig restored its initial values.

| Close view | Polished | Worn | Worn + reflected | Out | Relit |
|---|---:|---:|---:|---:|---:|
| Bright pixels on foot and reservoir | 613 | 225 | 225 | 0 | 225 |
| Lower bowl median | 17.57 | 3.77 | 33.62 | 2.84 | 33.62 |
| Counter median | 63.22 | 63.22 | 63.22 | 20.54 | 63.22 |
| Cheek median | 41.31 | 41.31 | 41.31 | 15.95 | 41.31 |

[Measurement script](tests/measure_service.py) defines the rectangles. Bright pixels have all three channels at least 200. Medians use weighted display RGB on a 0–255 scale. These values describe the rendered image. They do not measure physical light output.

## Motion and limits

The four-second H.264 file decoded at 24 fps with 96 frames. Every consecutive frame differed on a four-pixel sampling grid. A warm-core threshold stayed populated throughout the move, with a maximum median displacement of four pixels horizontally and three vertically between frames. At the start, midpoint and end the flame sat on the wick. The beard looks smoother with temporal antialiasing. The mirrors are dark and partly obscured. Reflection alignment throughout the move remains unverified.

The standing figure holds one pose. A small dark gap is visible at the sleeve. This slice does not verify live NPC behaviour, foot contact, full-room lighting or performance in the valley. All 15 existing Python tests and the separate 480-sample lamp check passed. Both captures completed with zero reported study faults. Godot warned about seven texture RIDs at shutdown in both runs. The cause is open. Compare teardown with and without the reflected viewport before longer local runs.

The 03–06 review stays open. Run 560, the public stills, budgets and gameplay are unchanged. Hold 07–09 for Sean’s decision.

## Reproduce locally

Use a prepared, imported project with the same dependencies as [the earlier counter test](LAMPS-05.md). Include the lab variant, lighting rig and test scripts, both bar kits, the bottled drinks and bar glass kits including the decanter, their model atlases and oak maps. Use a fresh ignored output directory for each pass and a local actor path. Keep the media local. Check both available RAM and disk headroom before rendering, since paging can exceed the size of the output.

```text
godot --headless --path <project> --quit-after 6 -s res://experiments/saloon_realism/tests/test_draft.gd
godot --path <project> --rendering-driver vulkan --fixed-fps 24 --audio-driver Dummy --resolution 1280x720 --quit-after 116 -s res://experiments/saloon_realism/tests/service.gd -- --service --mode=verify --actor=<glb> --out=<absolute>/service05-fixed
godot --path <project> --rendering-driver vulkan --fixed-fps 24 --audio-driver Dummy --resolution 1280x720 --quit-after 206 -s res://experiments/saloon_realism/tests/service.gd -- --service --mode=movie --actor=<glb> --out=<absolute>/service05-film
python experiments/saloon_realism/tests/measure_service.py <absolute>/service05-fixed
ffmpeg -n -framerate 24 -f mjpeg -i <absolute>/service05-film/bar.mjpg -an -c:v libopenh264 -b:v 5500k -pix_fmt yuv420p -movflags +faststart <absolute>/service05-film/bar.mp4
```

Copy [the offline viewer template](tests/service.html) to `<absolute>/service05.html` beside the two output directories. The motion pass writes one MJPEG stream capped at 32 MiB. Check for the reset and completion lines in the logs and verify that the encoded clip has all 96 frames.
