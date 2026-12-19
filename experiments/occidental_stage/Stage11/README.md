# Walnut coat · Stage 11

**Jacket-Removal.mp4** is the seven-second first fitting on the T1 MetaHuman. The character takes the open lapels, rolls the coat off the shoulders, draws the left wrist free, takes the other cuff and swings the coat to his left.

## Open the live study

Run **Play-Stage11.cmd** or launch this folder with Godot 4.8 in compatibility mode. Press Space to pause, Right to step, S to slow down, R to replay or Escape to exit. Drag horizontally to orbit. C restores the moving camera.

The two source assets stay outside the archive. The loader checks assets/ inside this project first and then the original locations under the Windows user's projects folder.

| File | Local source |
| --- | --- |
| sean_metahuman_t1.glb | CoatReview32/Private |
| Sack-T1.glb | CoatReview33/C |

The loader checks all 57 bind transforms before animating the pair. The character keeps the shirt, vest, hat, trousers and boots. The hair cards under the hat are hidden in this view. The trousers receive a small in-memory adjustment at the hip. The model and jacket files remain unchanged.

## Scope

The jacket uses the original V33 walnut wool, thread and button meshes and textures. The shader uses the arm weights to move each sleeve with the elbows and wrists, guides the fronts around the torso and gathers one cuff at the left hand. A gravity-driven axis swings the loose garment. The capture checks joint compatibility, arm lengths, finite arm coordinates and the expected three meshes with 19,210 total points.

This is an initial choreography and fit study. The shirt experiment's hand collision bake does not transfer to the T1 mesh. Check the lapel grip, compressed underarms, back folds and wrist withdrawal closely. Stretching, garment intersections and approximate finger contact remain possible. The jacket starts open.

To render from the project folder, use Godot 4.8 and FFmpeg with libopenh264 and FFprobe.

```powershell
godot --path . --windowed --resolution 1280x720 --audio-driver Dummy --disable-vsync -- film
.\Encode.ps1 -File Review2.mp4
```
