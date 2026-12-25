# The New Occidental · Materials and furnishing

**Local tests passed · Populated saloon review pending** · [Approved lighting](REALISM-02.md) · [Handoff](HANDOFF.md) · [Local measurements](materials/bench.json)

The clearest improvement at the card table is the difference between the soft green cloth and the polished wood. The worn double border follows the table edge. At the counter the darker grain keeps the book distinct from the bar. The first lamp test made the whole chimney look solid. Narrowing the bright area to the flame lets the wall grain show through the upper glass. The bright centre and the sharp, orange bands on the simplified lamp base still need a check against the actual fixtures.

These are two **isolated Godot tests** using local lights, simplified surfaces, Western's oak scans and prop meshes. They establish how the shaders render and reset. The real room, approved lighting and T1 cast have yet to be tested together in this block.

## Local results

Godot 4.7.2 stable ran Forward+ on Intel UHD Graphics with Vulkan and 4× MSAA. Each camera, light and exposure stayed fixed through the sequence. Both reset PNGs were byte-for-byte identical to the corresponding original. The eleven 1152 × 648 PNGs and portable viewer stay in the local build folder.

| Scene | 03 Timber | 04 Furniture | 05 Glass and brass | 06 Dressing | All changes vs original | Reset vs original |
|---|---:|---:|---:|---:|---:|---:|
| Card table | 0.928 | 6.885 | 0.097 | 2.692 | 10.304 | 0.000 |
| Service counter | 4.362 | — | 1.132 | 2.172 | 7.096 | 0.000 |

Values are the mean absolute RGB difference across the entire image on a 0–255 scale. Each numbered column compares against the preceding step. A large change can mean more screen coverage. It does not measure artistic quality. The bar skips the chair and table step. The table keeps a beer bottle throughout so the glass change can be seen before the cards arrive. In the valley that bottle joins the dressing at 06.

The local kit test checks the bottom of each displayed prop against its intended support within 1 mm. It caught a double height offset in the first test setup. The static layout test checks all ten proposed kit placements against the surface boundaries, one another and reserved lamps, drinks, deck and chips. The local bar close-up covers one end of the counter. Two further drinks are outside that study. The eight loose cards and eighteen loose chips are visual staging only.

The fourteen lab tests passed, including missing images, failed resets, mismatched lighting, changed cast and private data exclusion. The browser check decoded both scenes and exercised eighteen reference comparisons, the slider and A/S/B keys. Tests of the sixty-frame export and viewer use generated inputs. No full-room render is claimed.

## Reproduce the local comparison

Run from a prepared project root with an imported asset library, Godot 4.7.2 and Python with Pillow. Use a fresh absolute output folder in place of `<out>` in both runs.

```text
godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution 1152x648 -s res://experiments/saloon_realism/tests/test_finishes.gd -- --out=<out>
godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution 1152x648 -s res://experiments/saloon_realism/tests/test_finishes.gd -- --out=<out> --service
python experiments/saloon_realism/materials/compare.py --bench <out>
python -m unittest discover -s experiments/saloon_realism/tests
```

Open `index.html` from the output folder. Compare with the original for the cumulative result or select the previous step to isolate one change. The viewer embeds the complete images and works offline.

## Populated saloon test plan

Keep the real valley, building, T1 outfits, people and seven room views. Use the original lights at noon and 16:00, the isolated Wick test at 17:36 and Balanced at 21:30. Hold the light state while comparing each step. Keep a final reset to detect unintended changes.

| Step | Inspect | Preserve |
|---|---|---|
| 03 | Board grain, surface relief, seams, worn edges and the bar under a lamp | Existing scanned textures, geometry and load paths |
| 04 | Oak chairs, table rim and green baize at the near table | Seat coordinates, separate frangible members and original contact surfaces |
| 05 | Bottle edges, lamp fittings and brass under grazing light | Flame state, existing glass walls and shatter behaviour |
| 06 | Evidence of a game in progress and work behind the bar | Existing props, open routes and player and NPC interactions |

The lead table is at local X 9.1, Z 10.55. Its deck and chips already occupy the centre. The working bar has two sections, a top at 1.095 m above the floor and separate glass, bottle and lamp placements. The table's five top boards and eight rim sections can break independently. The chair seat is a separate member. Preserve the original meshes, shapes and scripts and use reversible visual trials before any decision about gameplay integration.

The [capture script](materials/take.gd) adds two near-table views and a night counter view to the seven room views. Each camera records the unchanged copy, four cumulative steps and a final reset. Verify the same T1 roster, pose of the camera, lighting, draw overrides, original members and collision shapes. Examine reset variation before attributing small differences to a shader. The [export](materials/measure36.py) measures 1280 × 720 PNGs and keeps the private report on the runner. Build the comparison with `python experiments/saloon_realism/materials/compare.py <realism36>` on the verified public result folder.

Sean authorized the dedicated launcher and public results slot for 60 comparison stills and aggregate measurements. [Run 560](https://github.com/Kokanee25/Western/actions/runs/51715324312) accepted [request 46f2f16](https://github.com/Kokanee25/Western/commit/46f2f16d72462574806b5c760e11d82c59c05543). The $0.30 hourly ceiling, $44 monthly cap, six Community GPU choices and workflow are unchanged. Keep private reports, raw frames, models and videos out of the review. Check the latest attempt and the job record before any retry.

For a clean checkout of the results, verify the job and export the local viewer outside that checkout with the following command.

```text
python experiments/saloon_realism/materials/review36.py <checkout>/saloon-realism-01-t1 560 46f2f16d72462574806b5c760e11d82c59c05543 <out>
```

Check sight lines, lamp clipping, glass edges, hands, seats and drinks in the actual room. These paused trials cannot certify live contact, collisions, furniture breakage, support, shattering, fire, persistence or performance. Keep the working originals in the game. Do not start 07 until Sean reviews the renders and approves the next block.
