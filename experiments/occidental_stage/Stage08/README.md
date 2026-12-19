# The Occidental · Stage 08

Watch **Both.mp4** to compare the two takes at normal speed. The pullover ends first and holds its last pose for 1.6 seconds. **Blouse.mp4** and **Pullover.mp4** are the individual 1280 × 720 shots at 30 frames per second.

## Live review

Launch **Play-Stage08.cmd**. The routines alternate automatically.

| Input | Action |
| --- | --- |
| 1 / 2 | Loop the ivory blouse / teal pullover |
| A | Resume alternating after the current take |
| R | Restart this take |
| S | Toggle slow motion |
| Space / Right arrow | Pause or resume / step one 60 Hz tick |
| Left drag / wheel | Orbit / zoom, including while paused |
| C | Leave manual orbit and toggle the front and performance cameras |
| Escape | Quit |

## What to look for

- The blouse opens one pearl at a time. Around 4.8 seconds the shoulders roll back. The camera moves around to catch the first wrist coming free and the opposite hand taking the last cuff. The hand at the finish holds the garment by that cuff.
- The pullover has a continuous neck and hem. At 1.2 seconds both hands gather the lower edge. The edge rises first, then the cuffs advance over the elbows. Around 4.7 seconds the hem is above the hair. She brings the garment forward, releases one corner and lets it swing.
- Her original corset and white shoulder trim are part of the underlying character. This separate shirt study leaves the Stage 07 glove and stocking performance intact.

## Fit and motion

The project uses the existing GLB skeleton, hand bones and facial shapes. Each shirt is one connected surface. The sleeve roots share vertices with the armhole edges. The front of the blouse has two independent edges, while the pullover wraps continuously. The gold or bronze trim, weave and seams come from silk.gdshader.

The motion is guided. The arm solver targets each grip, torso sections follow fitted profiles and sleeve rings travel along the posed arm. A chain of 16 segments under gravity controls the final swing. The choreography and garment measurements are tuned to this dancer. A different rig will need bone mapping and another fit pass on the torso, hair, sleeves and hands. The motion can still show intersections or stretching, particularly where the cloth bunches behind the shoulders, around the fingers and during the overhead lift. There is no general cloth collision or self-collision solver.

## Reproduce the review

Use Godot 4.8 on Windows. The launcher looks for the sibling Gore01/engine installation and falls back to godot.exe on PATH. The local model files are working_girl_s3_talking.glb, working_girl_s3_talking_head.png and working_girl_s3_talking_skin.png under ../Kett04Game/assets/people/ or this project's assets/people/. The source archive excludes the engine, assets, videos and intermediate frames.

Run these commands in PowerShell from Stage08. The render command regenerates the review frames under take/. Encoding needs FFmpeg with libopenh264 and drawtext, FFprobe and Segoe UI Bold. Choose a fresh output directory for each encode.

```powershell
.\Test-Stage08.ps1
.\Test-Stage08.ps1 -Render
.\Encode.ps1 -OutputDir Review2
```

The tests exercise the controls and both timelines. They check mesh connectivity and borders, finite positions, floor clearance, arm lengths, wrist movement, grip accuracy, the five pearl contacts and the carried cuff. For the pullover they also measure the highest clearance of the lowest hem point above the posed head and hair using the head mesh in its bone frame. That measurement covers the top of the lift only. It does not certify collision-free passage along the face or hair.
