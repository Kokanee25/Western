# The Occidental · Stage 01

A seated costume routine for the Western character rig, based on the Saloon B act in [#874](https://github.com/Kokanee25/Western/issues/874#issuecomment-6853219841) and the [December handoff](https://github.com/Kokanee25/Western/issues/1038#issuecomment-7599176097).

## Watch and play

Open **Occidental-Stage01.mp4** for the silent review or double-click **Play-Stage01.cmd** on this computer. The scene loops at normal speed. The prerecorded review uses the same camera cuts and simulation as the live scene.

| Key | Action |
| --- | --- |
| 1 | Replay from the glove |
| 2 | Jump to the stocking setup |
| Space | Pause or resume |
| S | Switch between one-third and normal speed |
| C | Cycle between the edited view, wide view, glove view and stocking view |
| R | Restart |
| Esc | Exit |

## Running elsewhere

Use Godot 4.8 with the compatibility renderer. The launcher looks for the local Gore01 engine, then godot.exe on PATH. The standalone project loads the existing Western character directly from the neighboring Kett04Game folder. Alternatively, copy the following three files from a Western checkout into `assets/people/` inside the stage project. The small source archive excludes them.

- working_girl_s3_talking.glb
- working_girl_s3_talking_head.png
- working_girl_s3_talking_skin.png

Open project.godot in Godot or run the following commands from the project folder with Godot and FFmpeg on PATH.

```text
godot --headless --path . -- test
godot --path . --resolution 1280x720 --audio-driver Dummy -- film
ffmpeg -framerate 30 -i take/f%04d.jpg -c:v libopenh264 -b:v 5500k -pix_fmt yuv420p -movflags +faststart Occidental-Stage01.mp4
```

## How it works

- **stage.gd** controls the seated pose, gaze, joint targets, fingertip grip, pauses, throws, bow and camera cuts. Motion uses fixed 60 Hz steps. The video records every second step.
- **costume.gd** fits the glove to the rig's skinned hand. The existing character has clothing and footwear painted and modeled into one mesh. The scene cuts away the left lower leg in memory, builds a new knee, calf, foot and toes, and advances the stocking's edge along that surface. The original asset stays intact.
- **silk.gd** runs a lightweight position-based simulation of a folded garment. The hand holds the cuff and a second point follows the moving edge. As the cloth clears the limb, that point is released with its existing motion. The hand then lets go with a flick. Limb capsules and floor friction guide the fall. The simulation sleeps after settling.
- **theatre.gd** builds the stage, chair, curtains and lighting.

The headless test runs the whole routine and checks reach, thumb and index joint spacing, finite cloth coordinates, floor height, motion at release, segment stretch and rest. These checks do not detect every visual intersection.

## Scope

This standalone Godot experiment uses the Studio rig. Its dimensions, fitted material and pose targets are specific to that model. The fitted layer and the loose garment are separate representations. The loose cloth uses a folded tube with a simulated centerline and simplified finger shapes. It can intersect itself or nearby surfaces. Only the performing leg has a removable stocking. The other leg retains its original costume and boot. There is no saloon event trigger, gameplay NPC interaction or change to Western's native cloth solver.
