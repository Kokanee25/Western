# The New Occidental · Millwork and bottles

**Realism 07–09 revision · Waiting for Sean.** Open `build/bar09-c/index.html` in the local lab. Start at dusk, then look at Bar front, Rye bottle and Shelf. Use **Isolate woodwork** to keep the old bottles, then **Isolate bottles** to keep the new bar. The viewer's smooth previews use temporal antialiasing and are separate from the measurements.

## Design

Two 3 m sections meet at the existing join. The customer side has raised panels, narrow flutes, carved supports, brass details and a round foot rail. A rounded oak edge follows the length of the top. Stave seams, uneven varnish, old drink rings and wear along the front break up the reflection. Four back-bar sections carry turned columns, cornices, carved brackets, eight arched mirrors and brass shelf rails. The old scene used the kit member bounds for most of these shapes.

The study reuses the existing bottle locations. Eight profiles supply six variations each. Glass, corks, wax, ceramic, stoppers, liquid levels and labels are separate surfaces. Eleven original trade labels are constructed with vector letterforms, cut borders, weathering and small illustrations. A few round bottles turn away from the camera, and the featured rye faces the customer. The stock remains arranged according to the room plan.

## Construction and checks

The [customer bar](variant/counter_front.gd) and [cabinet](variant/cabinet.gd) read the two Western kit specifications. The upper surface remains at 1.095 m, with the near lamp at (2.5, 1.095, 9.65). Cabinet surfaces remain at 0.99, 1.465 and 1.965 m. All mirror fronts keep the same x coordinate of 0.181 m. The [bottle geometry](variant/bottle_shapes.gd), [glass and contents](variant/barrel_stock.gd) and [labels](variant/labels.gd) are reproducible Godot sources.

The headless integration check verified 83 pivots, bottom heights and nominal bottle envelopes, both front sections, eight coplanar mirrors, mutually exclusive draw states and no new collision objects. The 83 containers comprise 29 amber quarts, 23 flint quarts, ten decanters, six bitters bottles, five flasks, five beer bottles, three case gin bottles and two ginger beers. The separate geometry check covered 48 kit and profile combinations. The existing shot glasses, schooners, actor and lamps remain in the study.

## Matched renders

Godot 4.7.2 Forward+ on Intel UHD Graphics. The sequence at each angle is original, new joinery, new joinery and bottles, then restored original. The same fixed pose, camera, light field, environment and time apply throughout each sequence. A broad fill stands in for light returning from the missing customer room only in the wide front view. One reflection probe is captured per lighting setup and held for each comparison. The planar mirrors update continuously.

[Fixed measurements](passes/bar-local.json) count changes in 1280 × 720 RGB pixels. No temporal preview is included in the pixel counts.

| View | Changed pixels with new woodwork | Additional comparison with new bottles | Reset differences | Largest reset channel error |
|---|---:|---:|---:|---:|
| Night, 21:30 | 586,002 | 154,845 | 0 | 0 |
| Rye, 21:30 | 606,908 | 136,552 | 1 | 1 |
| Shelf, 17:36 | 668,267 | 189,641 | 0 | 0 |
| Dusk, 17:36 | 605,076 | 146,851 | 0 | 0 |
| Bar front, 12:00 | 534,410 | 58,966 | 0 | 0 |

Each comparison counts every pixel where at least one colour channel changed. The woodwork column compares the original with the new bar and original bottles. The next column compares that state with the new bottles installed. The two counts can overlap and include changes to shadows and reflections. Their magnitude alone does not indicate visual quality.

The [rendered revision](https://github.com/Kokanee25/Western/commit/a34d688e6973de1493d6f0f29ddc4d4f697833b9) passed the geometry checks and completed all 25 frames with zero study faults. Across the five reset comparisons only one of 4,608,000 pixels changed, by at most one level out of 255. The viewer controls were exercised with a scripted test. All 25 image targets and both attachments were present. A fresh label sheet matched the original proof byte for byte. Godot again reported seven unreleased texture handles at exit. The cause remains open.

## What to keep

Keep the carved bays and the raised front. Sunlight on the cornice, panel edges and rail shows the depth of the woodwork even from across the room. At dusk the lamp casts a long reflection along the polished oak. At shelf distance the flask, paper cutouts, ceramic ginger beer bottle and waxed rye are especially easy to distinguish.

The first version gave the whiskey a red cast and ran the grain across the counter. The second corrected both and widened the front view. The third joined the two brass rails with a sleeve, closed the exposed ends, varied the turns of the round bottles and strengthened the highlights around the glass rims and bases.

## What remains open

This is a visual replacement in the isolated service set. The stock layout still follows the regular spacing of the plan. The staged window is conspicuous in the left mirror at dusk. The back-bar reflection and the shelf lighting need a full-room check. The glass shader approximates refraction from the screen and the spirit uses a fixed surface. The study did not test carrying, pouring, shattering, collision response, fire or damage. No room scenes, private sources or renders were committed.

The prior [07–09 full-saloon request](REALISM-07-09.md#next-check) does not install this insert. Keep the current study open for review. A future full-saloon comparison needs its own integration and checks before the public launcher is used.

## Reproduce locally

Use the prepared [service study](SERVICE-05.md) project. Copy this revision's lab scripts and shaders into it. Keep the actor file private and write to fresh absolute paths under the ignored build folder. Check available memory and disk before opening the renderer.

```text
godot --headless --path <project> --quit-after 60 -s res://experiments/saloon_realism/tests/bar_study.gd -- --service --mode=check
godot --headless --path <project> --quit-after 32 -s res://experiments/saloon_realism/tests/label_sheet.gd -- <absolute-proof.png>
godot --path <project> --rendering-driver vulkan --fixed-fps 24 --audio-driver Dummy --resolution 1280x720 --quit-after 492 -s res://experiments/saloon_realism/tests/bar_study.gd -- --service --mode=full --actor=<glb> --out=<absolute-folder>
python experiments/saloon_realism/tests/bar_review.py <absolute-folder> <absolute-proof.png>
```

Check both the console and the files. Expect 25 full-size images, the label sheet, measurements and a local HTML viewer. Python needs Pillow. The [checker](tests/bar_review.py) measures absolute RGB differences. Each change must exceed the mean error after reset. Inspect the reset counts and maximum errors separately.
