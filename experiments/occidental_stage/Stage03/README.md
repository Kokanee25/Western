# The Occidental · Stage 03

Open **Two-Angles-Stage03.mp4** first. The left side follows the audience camera. The right side looks down over the arm, then across the leg. Both show the same motion at half speed. Follow the gold trim from the original cuff to the hand. The brighter fabric behind it is the turned lining.

**Occidental-Stage03.mp4** shows the complete silent routine at normal speed. **Play-Stage03.cmd** opens the interactive scene on Sean's machine using the local Godot 4.8 engine.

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
godot --path . --resolution 1280x720 --audio-driver Dummy -- film clip reverse
```

Run **Encode.ps1** under PowerShell on Windows with FFmpeg, libopenh264, drawtext and Segoe UI Bold available. It expects a clean output directory for the two MP4s and leaves existing videos intact.
