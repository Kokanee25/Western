# The Occidental · Stage 09

## Pearl buttons

Start with **Pearl-Buttons.mp4** for the full performance. **Pearl-Detail.mp4** plays the first 4.73 seconds at half speed, including every simulation step. **Pearl-Compare.mp4** runs the previous blouse on the left and the new one on the right with the same start time. Each version has its own timing and camera.

The dancer braces each pearl with her right hand while her left hand works the opposite edge. A short pull makes the facing rise, the loop clears the pearl, then the next fastened button holds the fabric together. Watch the change in pace and her glance up between the second and third buttons. The two cuffs follow separate grips behind her back before the blouse swings free.

## Live review

Run **Play-Stage09.cmd** or launch this project in Godot 4.8. The blouse repeats by default. The original corset, trim and hair belong to the character. The earlier Stage 08 folder is unchanged.

| Input | Action |
| --- | --- |
| C | Toggle the close-up and performance views, leaving manual orbit |
| Space / Right arrow | Pause or resume / step one simulation tick |
| Left drag / wheel | Orbit / zoom |
| S / R | Toggle slow motion / replay |
| 1 / 2 | Loop the blouse / pullover |
| A / Escape | Alternate takes / exit |

## Setup and review

The Windows launcher uses the sibling Gore01 engine or godot.exe on PATH. Place the existing working_girl_s3_talking.glb, working_girl_s3_talking_head.png and working_girl_s3_talking_skin.png under assets/people/ in this project or in ../Kett04Game/assets/people/. Use the actual model and images from Western. The source ZIP excludes the engine, actor and review media.

Run the following commands in PowerShell from Stage09. Rendering regenerates the JPEG sequences in take/. Encoding uses FFmpeg with libopenh264, drawtext, FFprobe and Segoe UI Bold. The comparison also needs ../Stage08/Blouse.mp4. Use a fresh output directory each time.

```powershell
.\Test-Stage09.ps1
.\Test-Stage09.ps1 -Render
.\Encode.ps1 -OutputDir Review2
```

## What the checks mean

**shirt.gd** builds five cords, each stitched to the free edge. A timed curve guides each loop around the cap. The fitted torso uses a separate tension and recoil curve for each row. The shoulders shed asymmetrically and a constrained chain carries the loose cloth after the last cuff passes the wrist. **stage.gd** drives the hand poses, finger curls and glances. **silk.gdshader** draws the stitches and braid on the moving surface.

The full 60 Hz test checks the closed and released edges of each fastening, hand targets, both cuff anchors, arm lengths, wrist motion, connected topology, finite coordinates and minimum height. The loop-side measurement is from the grip proxy to the seam where the loop is sewn. The button measurement is from the other proxy to the pearl center. These are approximate contacts. The animation uses guided cloth deformation, and fingers, cuffs, hair or bunched folds can still intersect. Another character needs its own fit pass.
