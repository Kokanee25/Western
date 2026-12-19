# The Occidental · Stage 07

## Watching the stocking

- **Stocking-Compare.mp4** runs Stage 06 on the left and Stage 07 on the right at half speed with the same framing and timeline.
- **Stocking-Detail.mp4** tracks the welt from the first grip to the drop at 40% speed. Every simulation tick in that section is included.
- **Stocking-Performance.mp4** shows the leg lift, removal and throw in one continuous shot at normal speed.
- **Stocking-Reverse.mp4** shows the return layer from the opposite side at half speed.
- **Occidental-Stage07.mp4** contains the full silent routine, including the Stage 06 glove performance.

## Live review

Launch **Play-Stage07.cmd**. Press **2** for the stocking and **T** to follow the roll. **P** gives the performance view. Pause with Space and advance a single 60 Hz tick with Right Arrow. Drag the left mouse button to orbit and zoom with the wheel. **G** resets the orbit around the active grip. Live playback speed depends on the computer.

| Key | Action |
| --- | --- |
| 1 / 2 | Restart at glove / jump to stocking |
| C | Cycle cameras |
| S | Normal or one-third speed |
| R / Esc | Restart / exit |

## What changed

**stocking.gd** computes the shape of a single continuous surface with one elastic opening and a closed toe. The embroidered edge lifts first at the pinch, while the far side stays on the thigh. The fold travels along the posed leg and gathers under the pull, leaving room for the welt. At the heel the underside lags, the foot flexes and the fingers pull against the band. As the toes point, the unsupported fabric folds across the foot and sags.

**costume.gd** shapes a replacement lower leg and foot for the Western character, whose original mesh includes footwear. It fits the arch, heel and five toes to the rig in memory. **silk.gdshader** models the appearance of sheer knit with changing density, an opaque overlap, reinforced heel and toe, and a gold diamond border. It uses opaque shading. **drop.gd** drives the loose garment with gravity and length constraints after it clears. The pull and wrinkles are directed by the choreography. Folds can overlap inside the roll.

## Testing and reproduction

Run **Test-Fit.ps1** for the original dancer and the same rig with different limb proportions. **check.out** and **alt.out** contain the results. The dense test samples the stocking at ticks 477 through 722, from the approach to release. CROSS counts garment edges crossing the leg, including the toe cap. LEG counts leg and toe edges crossing the stocking. The simulation also checks the glove, topology, reach, grip, heel pause, final opening and settling after the toss. These tests can miss contact between ticks, self-intersections and contact with the pulling hand. The earlier Western model and game files remain unchanged.

The source package excludes the engine, footage and actor. Use Godot 4.8 and the existing working_girl_s3_talking.glb, working_girl_s3_talking_head.png and working_girl_s3_talking_skin.png in assets/people/ or the neighboring ../Kett04Game/assets/people/ folder. Another character requires calibration of the joint map, limb sections, wrist topology and rest pose.

~~~text
godot --headless --path . --script controls_test.gd
godot --headless --path . -- test dense
godot --headless --path . -- test dense variant
godot --path . --resolution 1280x720 --audio-driver Dummy -- film review test dense
~~~

Use **Encode.ps1** with FFmpeg, FFprobe, libopenh264 and the Segoe UI Bold font on Windows. Choose a fresh output folder. The comparison also uses the existing Stage06/take frames.
