# The New Occidental · Shelves and mirrors

**Realism 07–09 revision · Waiting for Sean.** Open `build/stock09-a/index.html` in the local lab. Start at **Dusk**, use **Compare** and drag across the left mirror. Try **Window** for a closer look through the sash. On **Shelf**, select **Bottles only**. Use **Before** and **After** for a full view of each side.

## Controlled changes

This study starts with the [rebuilt counter and bottles](BAR-09.md). The millwork, actor, lighting, exposure, camera pose, lamps and drinkware stay fixed within each sequence. The earlier service, shelf, dusk and bar front cameras return. The fifth angle looks directly at the reflected window at 17:36.

1. **Earlier bar** uses the rebuilt woodwork and bottles at their kit pivots, the original half-resolution planar reflection and the flat window panel.
2. **Bottles only** [rearranges the upper stock](variant/shelf_dressing.gd). All sixteen shelves used to hold five bottles each. The new rows hold three to seven. Loose groups near the brass rails leave space in front of the reserve stock. These are reversible visual transforms in the study. The three unshelved bottles keep their transforms.
3. **Mirrors only** compares step 2 to the same arrangement with a [modeled return wall and street](variant/return_room.gd), [time-dependent shading](variant/street.gdshader) and [worn silver](variant/tarnish.gdshader). One reflected camera serves all eight mirrors. It renders at 1280 × 720 here, up from 640 × 360. A small softening filter and a highlight rolloff temper the bright window. This comparison measures those changes together.
4. **Reset check** restores the earlier bottle transforms, observer size, masks and silver shader. **Smooth previews** are separate temporal renders of the earlier and revised bar. The numbers below use only the four fixed states.

The return wall and street occupy a separate draw layer. The main camera and frozen reflection probe exclude it. The observer omits the old wall planks, bright pane and floating shadow bars during the revision. The mullions, room lighting and light blockers remain in the direct view. The tables use plan positions and the two hanging shades coincide with the local overhead sources. The porch, storefronts and ridge are original study geometry. Their colours approximate light at the three hours. They stand in for the missing valley in this isolated set.

## Checks

[Rendered revision](https://github.com/Kokanee25/Western/commit/749a65f2b83a44d120bb748ce10029389b8d0c56) · [Geometry](passes/stock-geometry.json) · [Fixed measurements](passes/stock-measurements.json)

Godot 4.7.2 Forward+ on Intel UHD Graphics produced all 30 captures at 1280 × 720. All 80 shelf bottles retained their heights. Conservative bounding circles around the meshes, including paper and stoppers, left at least 18.02 mm between bottles and 20 mm to the modeled shelf limits. The camera test projected three points on the mirror plane for every capture. The largest horizontal-flip alignment error was 0.000325 pixels rounded up. This is a projection check, separate from the optical distortion in the shader.

| Camera | Mean bottle change | Mean mirror change | Reset pixels changed | Peak reset error | Mean difference from previous run |
|---|---:|---:|---:|---:|---:|
| Night, 21:30 | 3.1774 | 1.2923 | 2 | 3 | 0.002058 |
| Shelf, 17:36 | 5.2722 | 2.0950 | 0 | 0 | 0.000657 |
| Dusk, 17:36 | 3.9937 | 4.9486 | 0 | 0 | 0.001400 |
| Window, 17:36 | 5.9061 | 15.0671 | 0 | 0 | New camera |
| Bar front, 12:00 | 1.3965 | 2.1024 | 6 | 2 | 0.000399 |

Means are absolute RGB channel differences on a 0–255 scale. Reset compares each earlier frame to the same scene after removing both treatments. Eight of 4,608,000 pixels differed. The final column compares the new controls with the earlier bar09-c fixed rebuilds. Those runs differ in 12,302 pixels. In 12,294 of them, no channel differed by more than one level. One night pixel at (248, 307) differed by six. The source of these small cross-run differences remains open.

In the dusk crop from (144, 174) to (282, 329), excluding the right and bottom edges, the mean display luma fell from 129.29 to 55.40 after changing the reflection. The share above 160 fell from 51.58% to 0.38%. The peak stayed at 209. The bottle arrangement is identical in those two frames. The crop includes mullions, bottles and a shelf, so it measures their combined appearance. The threshold summarizes bright area and is not a clipping test.

The 17-test suite passed. A scripted viewer check exercised all five angles and five modes, including the comparison slider, 30 image paths and both reports. Godot completed the capture with zero study faults and again warned of seven unreleased texture handles at exit. That warning remains unresolved.

## Visual review

Keep the gaps between groups and the lower window brightness. The dusk bartender holds attention better and the upper shelves break up the repetition in the noon wide shot. The first trial put the rye in front of the ginger beer label and repeated the same simple painting in every bay. The final version moves the bottles apart and varies the reflected pictures. The direct window angle still reveals a simplified exterior. The reflected room is very dark at night, and the row of identical beer glasses is conspicuous. The motion of these reflections, actual full-room performance, bottle interactions, fire and breakage remain untested.

## Repeat locally

Use the [service project](SERVICE-05.md) with this revision's scripts, shaders, kit specifications and textures. Keep the actor file and renders private and use fresh paths under the ignored build directory. Check available memory and disk first. Godot 4.7.2 Forward+ and Python with Pillow were used here.

```text
godot --headless --path <project> --quit-after 60 -s res://experiments/saloon_realism/tests/stock_study.gd -- --service --mode=check
godot --path <project> --rendering-driver vulkan --audio-driver Dummy --resolution 1280x720 --fixed-fps 24 --quit-after 565 -s res://experiments/saloon_realism/tests/stock_study.gd -- --service --mode=full --actor=<glb> --out=<absolute-folder>
python experiments/saloon_realism/tests/stock_review.py <absolute-folder> --reference <bar09-c-folder>
```

The optional reference directory supplies the four earlier controls. The [review script](tests/stock_review.py) validates 30 images and copies the [offline viewer](tests/stock_review.html). Inspect the Godot log and the geometry and pixel reports. A change exceeding reset variation alone does not establish visual quality.

## Next

Keep Realism 07–09 open for review. The earlier full-room runner does not install the rebuilt bar or this staging. The next test should use the real room, saloon lights and actual surroundings, with the revised bottle positions reconciled with the functional props. Confirm any public capture set before using the launcher. Hold Realism 10 until the remaining room evidence and approval. Max is the recommended level then for deciding whether the remaining problems require engine work.
