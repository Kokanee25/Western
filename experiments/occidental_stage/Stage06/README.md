# The Occidental · Stage 06

## Watching the performance

Open **Glove-Performance.mp4** first. A single moving camera holds the performer and her hands together from the opening to the follow-through. It plays all 391 samples of the first 6.5 seconds at half speed.

- **Occidental-Stage06.mp4** is the full silent routine in real time.
- **Glove-Detail.mp4** follows the grip through the release at one-third speed.
- **Glove-Reverse.mp4** shows the same action from above at half speed.

## Live review

Launch **Play-Stage06.cmd**. Choose **P** for the performance camera or **G** to inspect the glove. Press Space to pause, then drag with the left mouse button, zoom with the wheel or advance a simulation frame with Right Arrow. Use G to reset the orbit after moving too close. Live playback speed depends on the machine.

| Key | Action |
| --- | --- |
| 1 / 2 | Restart at the glove / jump to the stocking |
| C | Cycle edited, wide, hand, leg, reverse, orbit and performance views |
| S | Toggle normal and one-third speed |
| R / Esc | Restart / exit |

## Choreography

The glove travels on a second clock in **performance.gd**. At 3.30 s it eases into a catch. From 3.50 to 3.60 s its progress along the hand holds steady while the fingers maintain their grip and the wrists and shoulders move. By 3.80 s the pull has returned to full speed. The catch adds 0.30 s. The stocking choreography follows at its original pace.

The performance uses the character's eleven existing facial controls. The eyes move ahead of the head. An asymmetric smile develops across the catch. The palm opens as the last fingertip clears and the opposite wrist turns through the toss. **stage.gd** iterates the arm pose to reduce wrist bend while keeping the pinch at the cuff. **drop.gd** handles the falling garment.

The original rig and materials are loaded at runtime. **hand.gd** fits the posed palm and individual digits. **wrap.gd** turns the sleeve, transports the sewn wrist and lifts trapped areas. The gold trim follows the same material throughout the pull. The guided folds can overlap inside the rolled glove. The project does not model full fabric self-collision.

## Checks

**Test-Fit.ps1** exercises the original dancer and an in-memory copy with altered proportions. The included logs are check.out and alt.out. Dense mode tests the glove at ticks 0 through 247, including the added catch. CROSS counts sleeve, seam and glove finger edges crossing the skin. SKIN checks the opposite direction. The control ray should hit a known face once per pose. The stocking is sampled at 14 poses in the garment-to-skin direction. Tests also check the hold, pinch tracking, arm reach, joint samples, mesh connectivity, finite simulation and rest. Edge casts cannot rule out fully enclosed patches, collisions between sampled poses or overlap with the gripping hand outside the joint samples.

## Reproduction

Use Godot 4.8 and the same Western rig. The source archive excludes the model, engine and video. Place working_girl_s3_talking.glb, working_girl_s3_talking_head.png and working_girl_s3_talking_skin.png in assets/people/ or the neighboring ../Kett04Game/assets/people/ folder. Other characters need their wrist topology, joints, rest pose and facial controls checked.

~~~text
godot --headless --path . --script controls_test.gd
godot --headless --path . -- test dense
godot --headless --path . -- test dense variant
godot --path . --resolution 1280x720 --audio-driver Dummy -- film review test dense
~~~

Run Encode.ps1 with FFmpeg, FFprobe and libopenh264 available. Use a fresh output folder to preserve existing movies.
