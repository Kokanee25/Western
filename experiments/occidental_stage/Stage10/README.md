# The Occidental · Stage 10

Watch **Pearl-Detail.mp4** at half speed to see the five button releases. **Pearl-Buttons.mp4** is the complete performance at normal speed. **Pearl-Compare.mp4** pairs Stage 09 on the left with Stage 10 on the right.

## Live review

Run **Play-Stage10.cmd**. Press C to toggle the close-up, Space to pause, Right to step one tick, S for slow motion or R to replay. Drag to orbit and use the wheel to zoom. Keys 1 and 2 select the blouse and pullover. A alternates them. Escape exits.

The launcher uses the sibling Gore01 Godot 4.8 installation or godot.exe on PATH. Provide the original working_girl_s3_talking.glb, working_girl_s3_talking_head.png and working_girl_s3_talking_skin.png in assets/people/ or ../Kett04Game/assets/people/. The model, engine and videos are excluded from the source archive.

## Contact pass

The original timing and fabric remain, with a new wrist path and a local fold correction at the left cuff. At each 60 Hz pose the arm solver applies the baked chest-space offset and solves for the elbow again. The hands separate during the first reach. The curve fades out after five seconds. These adjustments are specific to this take and rig.

The offline pass skins the triangles weighted to each hand and its fingers, then tests the two hands against one another, the moving cloth and the stitched cords. The caps and bases use triangulated spheres at the rendered sizes. **before.csv** and **after.csv** count overlapping triangle pairs by tick from 0 through 300. **after-grip.csv** lists distances at the five release cues in metres. The right hand is nearest the cord in front of the pearl. The other hand braces the fabric beside the loop. The cue gap in blouse.out measures the original animation target before wrist clearance. Use the CSVs for the mesh measurements.

Checks cover the first five seconds at discrete times. They exclude later sleeve withdrawal, individual fingers on the same hand, body-to-garment and cloth self-contact. Contacts between ticks and slight gaps around the grip are possible. The Blender BVH uses a bounding region around each hand to select nearby triangles.

## Reproduce

From Stage10 in PowerShell run **.\Test-Stage10.ps1** for the rig tests or add **-Render** for both blouse camera passes. **.\Encode.ps1 -OutputDir Review2** needs FFmpeg, FFprobe, libopenh264, drawtext and Segoe UI Bold. The comparison uses ../Stage09/Pearl-Buttons.mp4.

**.\Check-Contact.ps1** regenerates the geometry and after report using Godot and a Python environment with bpy and numpy. Use **-Python** to specify that interpreter. Add **-Rebake** only when replacing the clearance curve and original baseline. A detailed check creates about 90 MB of intermediate geometry per pass in work/. Regenerate the curve when changing the actor, timing, hand geometry or shirt pattern.
