# Realism 05 · Lamp revision

**Local comparison ready · Waiting for Sean.** Sean flagged the lamps in [run 560](REALISM-03-06.md). Keep the 03–06 material block open. The original 560 stills and approved room lighting are frozen. No further RunPod request was submitted.

Open `build/lamps05/index.html` locally. Start at the counter close-up and switch A and B to compare the lit lamps. The bar view gives the working distance. The third view shows a hanging lamp, a wall reflector and the green shaded hanging lamp. Off turns the test light off as well as removing the flame. Reset restores the first lit comparison.

## What changed

The table lamp in the game has a coarsely textured metal foot, collar, four straight prongs and a glass shader that also draws the flame. Where the game draws a separate flame, its own mesh can overlap the painted one. On several kit lamps the parent draws the glass while its OilLamp child drives the light with its model hidden.

- The counter study uses a 140 mm foot and 380 mm total height. The new turned shapes include a rolled foot, oil reservoir, filler cap, perforated burner gallery, chimney clips, adjustment spindle and wheel.
- The new flame sits on the wick. The clear chimney has a formed lip, changing thickness in silhouette, warm reflected light and a small screen-space distortion. The lamp's light energy is fixed for both lit comparisons.
- The hanging and wall studies retain the existing Western models and atlases for the body, mounting hardware and shades. Each gets a wick seat aligned with its burner. The reflector and inner shade have separate finishes. The wall and hanging lamps have different reservoir diameters and heights. A test now catches a ring drawn at the wrong height.
- The comparison uses temporary drawing nodes. Its contact shading checks for a nearby surface. It restores the original mesh visibility and removes the new nodes before the simulation resumes. The scripts leave the shared models and original light, collision and gameplay scripts alone.

## Results and limits

Godot 4.7.2 Forward+ ran locally on Intel UHD Graphics through Vulkan. The 12 full-size images are 1280 × 720. All three resets match the original PNGs byte for byte. The browser exercised eighteen comparisons across both choices of reference. All fifteen lab tests passed, including a three-state export with synthetic data and rejection of a changed cast.

The measured region is specified as left, top, right, bottom in pixels. The right and bottom edges are excluded. Each count includes pixels where all three 8-bit RGB channels are at least 245.

| Region | Earlier lit test | Revised lit test | Off | Reset |
|---|---:|---:|---:|---:|
| Counter chimney, close-up (691, 36, 870, 412) | 2,683 | 31 | 8 | 2,683 |
| Counter chimney, bar view (1093, 240, 1223, 472) | 758 | 14 | 3 | 758 |
| Wall reflector (520, 410, 649, 538) | 1,679 | 5 | 1 | 1,679 |

The reduction in bright area makes the flame edge and the wick easier to distinguish. Brass still looks freshly polished in direct light. The test counter uses the simplified earlier lab lamp as its A image. Both sides use local lights and a small test room. The hanging and wall comparisons use the actual kit models. The in-room [run 560 counter](https://github.com/Kokanee25/Western/blob/fbe00bae60955e57aea055a65525632111bd1316/saloon-realism-01-t1/realism36/dressed/service_21.5h.jpg) is a separate reference.

The [valley comparison script](materials/lamp_take.gd) passed Godot's parser. It has yet to run with the T1 cast. It captures the 06 arrangement, the revised lamps and the restored 06 arrangement at each camera. The [request template](materials/lamp_request.txt) points to a fresh directory. Its [separate exporter](materials/lamp_export.py) checks the cast and scene before exporting only thirty stills and aggregate measurements. Wait for Sean's authorization before launching or publishing another round.

Check the actual saloon at night and in daylight before deciding on the new finish. Check the lamp against the patrons, wall, shaded fixtures and bar reflections. Screen-space refraction can omit other transparent objects. Live switching, pickup, breakage, shards, ignition, light response in motion, memory and performance remain unverified. Keep the candidate isolated.

## Reproduce the local renders

Use a prepared Western project with Godot 4.7.2, Python and Pillow. Use the same fresh absolute output directory in all three commands.

```text
godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution 1280x720 -s res://experiments/saloon_realism/tests/test_lamps.gd -- --service --out=<out>
godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution 1280x720 -s res://experiments/saloon_realism/tests/test_lamps.gd -- --service --kit --out=<out>
python experiments/saloon_realism/materials/lamp_review.py <out>
```

The viewer and image hashes go in the output directory. Keep the PNGs and viewer local.
