# Realism 05 · Lamp revision

**Local comparison ready · Waiting for Sean.** Sean flagged the lamps in [run 560](REALISM-03-06.md). Keep the 03–06 material block open. The original 560 stills and approved room lighting are frozen. No further RunPod request was submitted.

## Counter study with worn brass

Open `build/counter05/index.html` locally. Use A for polished brass and B for the worn finish. S restores the split view. Start with the night close-up, then look from behind the bar and across the counter. The other four views repeat the test at dusk. Both finishes use the same wick, lamp dimensions, camera, lights, exposure and standing subject at each position.

I recommend the worn finish for the next in-room test. Narrow lines of light stay on the raised edges. The previous hotspot hid the shape of the reservoir, and the new surface shows wear on the foot and discolouration around the joint. The dark bottom of the reservoir still loses detail from across the counter. The silhouette of the chimney is clearer from the aisle. Its reflections are approximate and the flame is static.

This is a local Godot 4.7.2 Forward+ test on Intel UHD Graphics. The counter, window and shelves form a partial set, with Western props and one locally supplied standing actor. A probe samples reflections once per lighting setup and excludes the lamp itself. Far depth of field blurred the transparent chimney at the depth of the distant shelves, so both comparisons leave it off. The set uses its own lights. Its dusk and night settings do not reproduce the valley sky or the approved time-of-day presets.

### Measurements

The fixed run produced 24 PNGs at 1280 × 720. All eight resets reproduced the polished version byte for byte. All eight worn versions differed. The viewer contains a separate set of 24 images with temporal antialiasing. Mean absolute reset differences there range from 0.330 to 0.540 on the 0–255 RGB scale. Use the fixed set for material measurements. The smoother set shows the effect of temporal history on the beard and fine clothing detail.

| Fixed close-up region | Polished | Worn | Reset |
|---|---:|---:|---:|
| Night brass | 851 | 102 | 851 |
| Dusk brass | 903 | 102 | 903 |
| Night glass | 12 | 9 | 12 |
| Dusk glass | 17 | 9 | 17 |

Brass counts pixels with all channels at least 200 in (437, 461, 652, 686). Glass uses 245 in (458, 34, 622, 388). Coordinates start at the top left and exclude the right and bottom edges. The brass count measures bright highlights, not sensor clipping.

In a **separate radius test** on the polished lamp, changing only the apparent radii of the set lights to zero reduced near-white pixels in the chimney region from 4,926 to 16. The test uses (333, 280, 426, 491) and the 245 threshold. This explains the excessive glare in the first local setup. It does not establish the cause of glare in run 560. Both finishes above use the same zero radii.

### Reproduce the counter comparison

Use a prepared project with a locally supplied GLB. Keep sources, PNGs, hashes and the viewer outside version control. The script loads the actor into memory. Give each run a fresh absolute path under the ignored build directory.

```text
godot --path . --rendering-driver vulkan --fixed-fps 30 --audio-driver Dummy --resolution 1280x720 -s res://experiments/saloon_realism/tests/counter_light.gd -- --service --mode=verify --actor=<glb> --out=<verify>
godot --path . --rendering-driver vulkan --fixed-fps 30 --audio-driver Dummy --resolution 1280x720 -s res://experiments/saloon_realism/tests/counter_light.gd -- --service --mode=full --actor=<glb> --out=<full>
python experiments/saloon_realism/materials/counter_review.py <full> <verify>
```

Use `--mode=radius` with a separate output folder for the source-size diagnostic. Compare large and point. The third image also reduces the specular contribution.

### Wall and hanging lamps

Open `build/lamps05-pressed/index.html` locally for the kit views. The hanging lamps, reflector and green shade retain their meshes and source textures. The optional study adds patchy oxidation on pressed brass, darker frames and a worn enamel edge. It applies the finish to the drawing nodes only and restores the saved material references on removal. The controls compare the earlier kit with the complete lamp study. Off removes the flame and switches off the test light. To reproduce, add `--handled` to both lamp commands below after the argument separator.

The optional finish is off by default. With `--handled`, the valley comparison selects the finish after installing the study fixtures. It draws the kit surfaces on temporary nodes sharing the existing meshes. This leaves the original material references intact throughout the test, as required by the room's material checks. The valley script passed the parser. No new valley render was requested.

All 15 lab tests passed. The local browser exercised 32 counter comparisons across both reference settings. All 36 embedded images in the two viewers matched their PNGs. The 12 default lamp renders matched the previous study byte for byte. The four kit views also matched before and after moving the worn surfaces to temporary nodes. The kit test checks material identity while the study is active, then checks both visibility and materials after removal.

The full populated room, motion, interactions and runtime cost remain open. The next check is the revised lamp under the actual room lights. Keep Realism 06 open pending Sean's approval before 07–09. The handoff recommends XHigh for judging atmosphere, people and grading together in motion.

## Earlier lamp study

Open `build/lamps05/index.html` locally for the first revision. The bar view gives the working distance. The third view shows a hanging lamp, a wall reflector and the green shaded hanging lamp.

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
