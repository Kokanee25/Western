# The Occidental · Stage 12 · Walnut wool

**Walnut-Performance.mp4** runs the full jacket removal at normal speed. **Walnut-Compare.mp4** pairs the Stage 11 sleeve and the Stage 12 revision at half speed. The view follows the right elbow in both takes. **Walnut-Elbow.mp4** shows the new close-up on its own.

The GitHub checkout stores the baked motion in seven parts under `motion/`. The Windows launcher restores the cache on first use. For direct Godot playback or analysis, run `../Restore-Motion.ps1` in PowerShell from this folder first.

## Live inspection

Run **Play-Stage12.cmd** on Windows or open this project in Godot 4.8. C switches between the performance and elbow cameras. Left drag orbits, the wheel zooms, Space pauses and Right advances 1/30 second. S slows playback, R replays and Escape exits. Use the arrow at the lapel pull and the shrug to see how the folds gather.

Keep wool.bin beside project.godot. The project streams two poses at a time and interpolates them for live playback. The file is specific to the V33 cut, its vertex order and this motion. The source models and engine are separate. The Windows launcher uses the sibling Gore01 engine or Godot on PATH.

| Required model | Original location under the current user's projects folder |
| --- | --- |
| sean_metahuman_t1.glb | CoatReview32/Private |
| Sack-T1.glb | CoatReview33/C |

Alternatively put the two GLBs in assets/ inside this project. The loader compares all 57 bind transforms. The original shirt and skin remain visible. The trouser fit and the hair card settings under the hat carry over from Stage 11.

## Fit

Stage 12 adjusts the arm path before the lapel pull. Parallel transport keeps a consistent orientation along each sleeve. Elbow angle and sleeve travel drive local compression folds. The hem follows the moving shoulders with a delay. The wool shell uses its edge lengths to limit stretching. Each pose derives elbow clearance from the actual posed skin and shirt. A second pass damps rapid motion and restores contact clearance. This is a guided bake for one take. It is not a general garment simulator.

**baseline.csv** and **corrected.csv** record intersecting triangle pairs for each side at the 211 output frames. The reference uses a CPU reconstruction of the earlier vertex shader and the original movement. The corrected test reads the playback data. It checks the three coat sections against shirt and skin triangles with a vertex within 105 mm of either elbow. Counts refer to triangle pairs, not the size of a visible hole. The test excludes between-frame motion, other body regions and cloth self-contact. Local stretching and tight folds can still appear as the shoulders and cuffs come free.

## Rebuild

From this folder in PowerShell run **.\Bake.ps1 -Audit** to regenerate the cache and both reports. Use **-Python** to select a Python interpreter with NumPy and Blender's bpy. The local coat-runtime environment is the default. Allow space for intermediate geometry in work/. Run **.\Render.ps1 -OutputDir Review2** to render the three shots and encode the MP4s. Encoding uses FFmpeg with libopenh264 and drawtext, FFprobe and Segoe UI Bold. Choose an unused folder for the MP4 files.

The project loads the original models locally. The archive omits the two GLBs, engine and video files.

The delivered elbow check found overlaps in 139 of 211 original poses and none of the 211 revised poses. Some points on the folded shoulder move abruptly as the sleeve rolls off, especially near three seconds. Check this transition in the moving shot as well as the stills.
