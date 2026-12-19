# The Occidental · Stage 13 · Shoulder roll

Start with **Walnut-Compare.mp4**. Both sides use the same T1 performance, V33 cut and shoulder camera. The left side shows Stage 12 and the right shows Stage 13. The comparison and **Walnut-Shoulder.mp4** play frames 35–133 at 40% speed. **Walnut-Performance.mp4** shows the full take at 30 fps.

The GitHub checkout stores the baked motion in seven parts under `motion/`. The Windows launcher restores the cache on first use. For direct Godot playback or analysis, run `../Restore-Motion.ps1` in PowerShell from this folder first.

## Live review

Launch **Play-Stage13.cmd** or open this folder in Godot 4.8. Press C for the shoulder view, Space to pause, Right to advance one tick, S to slow down, R to replay and Escape to exit. Left drag orbits and the wheel zooms. Press C again to leave manual orbit.

Keep wool.bin beside project.godot. This motion is specific to the meshes and vertex order in the two local model files. The archive includes the baked jacket motion, scripts and reports. It omits the GLBs, engine, intermediate geometry and MP4s.

| Model | Original folder inside the user's projects directory |
| --- | --- |
| sean_metahuman_t1.glb | CoatReview32/Private |
| Sack-T1.glb | CoatReview33/C |

The launcher tries the sibling Gore01 engine and then godot.exe on PATH. The loader accepts the two GLBs in the project's assets/ folder or in their original locations. It checks all 57 binds. The original shirt, skin, vest and coat files remain unchanged.

## The fit

The lapels spread before the jacket descends. The collar and sleeve heads follow curved paths around the upper arms. The two shoulders release at slightly different times. The solver uses the skinned shirt, vest and body to build a clearance surface at each pose. It then smooths the motion of the folds across time and adjacent wool vertices and restores elbow clearance. The result is a guided animation baked for this take.

## Verification

before.csv and after.csv count triangle intersections at all 211 output times. For each joint the test selects underlayer triangles with a vertex within 145 mm of the shoulder or 105 mm of the elbow. The jacket includes wool, stitches and buttons. The expanded elbow test includes the vest. Stage 12's original elbow test covered only skin and shirt.

| Poses with a detected intersection | Stage 12 | Stage 13 |
| --- | ---: | ---: |
| Either shoulder | 74 | 0 |
| Either elbow | 6 | 0 |

midpoint.csv covers 66 additional times between frames 48 and 114 during the shrug. The test poses the character at each half frame and interpolates the two jacket samples as in live playback. None of these checks found an intersection in either shoulder or elbow region.

The largest change between consecutive vertex steps during the shrug fell from 290.60 mm to 19.56 mm. report.py uses the second difference of positions centred on frames 52–115. This is a measure of abrupt motion. It does not measure the depth of a collision.

The whole-garment counts in check.txt include intersections outside these joint regions. Some are internal to overlapping layers. The hands, cuffs, lower panels and underlying outfit can still clip. The test does not cover self-contact or prove continuous clearance at every possible playback time.

## Rebuild

The standalone take runs from the supplied motion cache and local GLBs. To regenerate the cache or render the comparison, keep the original Stage12 directory alongside Stage13. The original wool.bin supplies the base motion and the left side of the review.

Run **.\Bake.ps1 -Audit** in PowerShell from Stage13. Use **-Python** to point to an interpreter with NumPy and Blender's bpy. The default is the local coat-runtime environment. Run **.\Render.ps1 -OutputDir Review2** to rerender and encode into a fresh directory. FFmpeg with libopenh264 and drawtext, FFprobe and Segoe UI Bold are used for encoding.
