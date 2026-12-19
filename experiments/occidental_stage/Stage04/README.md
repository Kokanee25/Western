# The Occidental · Stage 04

Open **Glove-Compare.mp4** to see the pull at 0.4× speed. Stage 03 is on the left and Stage 04 on the right. The view changes from the audience to the overhead angle, with identical timing and framing across the pair. **Occidental-Stage04.mp4** shows the full silent performance at normal speed. **Play-Stage04.cmd** runs it locally.

## Glove fit

Stage 03 enlarged an entire ellipse to clear the thumb. Stage 04 samples the outline of the posed hand at closely spaced slices. It fits the fabric along 32 directions, preserving space for the knuckles only where needed. The pinched edge lifts locally so the pulling hand can stay clear. As the material passes the fingertips, it folds flat along the palm and sags under its own weight. The folded fingers follow the same curve. The stocking movement is unchanged.

The caliper check samples 40 poses from 2.5 to 3.8 seconds, one per review frame. At each row of sleeve vertices, it projects the row onto a plane perpendicular to the forearm. It records the widest pair of opposite points, the average of those widths across rows, and the largest projected row area. These measurements describe the mesh, independent of camera framing. They are neither volume measurements nor a guarantee against clipping.

| Peak across all samples | Stage 03 | Stage 04 |
| --- | ---: | ---: |
| Width of the turned sleeve | 185.5 mm | 144.8 mm |
| Projected section area | 198.1 cm² | 74.8 cm² |

See glove-measurements.csv for the individual samples. baseline.out uses the Stage 03 geometry with the same caliper code, and size.out records Stage 04. The corrected pinch increases the width above the first trial with the tighter cuff. It also preserves the minimum hand separation check.

| Key | Action |
| --- | --- |
| 1 / 2 | Restart at glove / jump to stocking |
| C | Cycle edited, wide, hand, leg and reverse views |
| Space | Pause or resume |
| S | Normal or one-third speed |
| R / Esc | Restart / exit |

## How the fabric turns

- Each garment has a fixed triangle layout with 32 vertices around its opening. Its gold border uses coordinates fixed to the fabric. Bare skin remains on the character throughout the pull.
- **hand.gd** samples the rig's posed arm and welds a copy of the hand. **wrap.gd** stitches that hand to the last row of the sleeve. The stocking ends at a closed toe. Both retain their vertices and connections through the throw.
- During removal, a moving bend turns the material back over the fitted layer. The pinched side advances first. The maximum lead relative to the far side is 6 cm on the glove and 9.8 cm on the stocking. The arm cuff starts just below the elbow for this test.
- **stage.gd** positions the thumb and index finger on the moving cuff, tucks the presented thumb, and changes the leg lift as the garment reaches the heel. **costume.gd** uses a rounded path through the knee shared by the leg and stocking.
- Once clear, the gathered garment relaxes onto the simulated spine in **drop.gd** and falls with gravity, joint collisions and floor friction. Its mesh stops rebuilding at rest.

## Scope and checks

The fold is directed by the choreography. This is an experiment in garment geometry and fit. It does not simulate full fabric tension, fabric self-collision or crowd contact. The glove bunches over the palm, and the finger portion folds into the sleeve as it clears. The fit at the finger webs is approximate and some finger triangles still intersect the skin. The Studio model has baked footwear. The lower left leg is reconstructed in memory. The original character, Stage 01, Stage 02 and the game are untouched.

**Test-Fit.ps1** runs the original dancer and a version of that rig with different limb lengths and shoulder spacing. The two logs are **check.out** and **alt.out**. The test runs a 60 Hz routine. It checks connectivity, boundary edges, reach, opposing hand sample clearance, finite simulation, release and rest. At selected poses it casts garment edges against posed skin triangles in centimetres. A ray through a known triangle checks that detection works.

For each CROSS line the three counts cover the sleeve or stocking surface, the joining seam or toe cap, and the hand mesh including fingers. The pass criteria require zero in the first two columns. The third is diagnostic and still records contacts. These samples cannot guarantee continuous clearance between frames, detect all triangle intersections, or measure collision with the pulling hand.

## Reproduction

The source archive excludes the model, video and engine. Use the same three Western files as Stage 02 in this project's `assets/people/` or the neighboring `../Kett04Game/assets/people/` folder.

- working_girl_s3_talking.glb
- working_girl_s3_talking_head.png
- working_girl_s3_talking_skin.png

The dimensions and mappings in **dancer.json** are specific to the Western Studio rig. A different skeleton, mesh layout, hand topology or rest orientation will need calibration. A MetaHuman has not been tested.

From the project folder with Godot 4.8 on PATH, the full reproduction commands are

```text
godot --headless --path . -- test
godot --headless --path . -- test variant
godot --path . --resolution 1280x720 --audio-driver Dummy -- film
godot --path . --resolution 1280x720 --audio-driver Dummy -- film clip reverse glove
godot --headless --path . -- test gauge
```

Run **Encode.ps1** under PowerShell on Windows with FFmpeg, libopenh264, drawtext and Segoe UI Bold available. It expects a clean output directory and leaves existing videos intact. The comparison also needs the original Stage03/take image sequences beside the Stage04 folder.
