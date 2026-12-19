# The Occidental · Stage 05

## Watch and inspect

Glove-Detail.mp4 follows the hands from just before the pinch through the release. It plays each 60 Hz simulation frame at one-third speed. Glove-Compare.mp4 pairs Stage 04 on the left with Stage 05 on the right, first from the audience and then from above. Occidental-Stage05.mp4 shows the full silent performance at normal speed.

Run Play-Stage05.cmd for the live version. Press **G**, then **S** for a slow view of the hands. Pause with **Space**. Drag with the left mouse button to orbit and use the wheel to change the distance. The camera follows the hands during the glove action. It can enter the body or set at extreme angles. Press **G** to recenter. Live playback speed depends on the machine.

| Key | Action |
| --- | --- |
| Right arrow | Pause and advance one 60 Hz step |
| 1 / 2 | Restart at the glove / jump to the stocking |
| C | Cycle edited, wide, hand, leg, reverse and orbit views |
| S | Toggle normal and one-third speed |
| R / Esc | Restart / exit |

## The pull

The glove has one open cuff and a continuous wrist seam. The gold edge travels with the fabric. The fingers are fitted to the weighted hand vertices in the existing Western model. The presented hand opens its knuckles slightly and brings the thumb in at two joints. Each finger of the glove uses its own measured reach and direction. The shorter fingers start relaxing as they come free. The outer sleeve turns back over the hand while the glove fingers gather inside it. Narrow pleats run toward the pinch. The empty fabric twists and sags, then settles onto a simulated chain for the flick and fall. The stocking choreography is unchanged. The 40-pose comparison in glove-measurements.csv covers 2.5 to 3.8 seconds. The maximum transverse width was 144.78 mm in Stage 04 and 143.87 mm in Stage 05. The peak projected area rose from 74.83 to 78.85 square cm as the glove made room for the knuckles.

- **hand.gd** samples the posed skin. A path through the middle finger keeps the polar origin away from the finger webs.
- **wrap.gd** transfers the sewn angular order to the neighboring palm rings. It checks local fabric edges against the skin and moves trapped patches toward the supporting contour. **silk.gdshader** adjusts sheen and lining color through the turn.
- **stage.gd** controls the hand positions, release, cameras, replay and test sampling. **costume.gd** averages split hand normals in memory. The original model and older stages are unchanged.
- **drop.gd** simulates the free garment with gravity, length constraints, joint obstacles and floor friction.

## Fit checks and limits

Run Test-Fit.ps1 with the local Godot 4.8 console build. It checks the dancer and a second set of proportions made by changing the same rig in memory. The original and altered logs are check.out and alt.out. Dense mode checks glove edges against the presented arm and hand from tick 0 through 229 inclusive, and tests the stocking at 14 poses. Each CROSS line counts sleeve, joining seam and finger hits in order. The last column checks a known intersection as a positive control. Each SKIN line reports the reverse test, casting skin edges against glove faces. Any detected hit in either direction fails the dense test. The solver rechecks each local correction. If two lifts leave the fabric trapped at the start of the turn, the glove fingers move onto their shared support contour together on the third pass. The reverse test checks only the presented arm and hand. The routine also checks topology, hand separation at joint samples, reach, grip alignment, release and rest.

These are discrete edge casts against posed skin triangles. They can miss contact between poses, fully enclosed patches and contact with the pulling hand outside the joint samples. The stocking is checked only in the garment-to-skin direction. The peel is choreographed and the folds are guided. Cloth can overlap itself inside the roll. It does not solve full fabric self-collision. The separate boot and lower leg limitations from the previous stage remain.

## Reproduce

The archive excludes the engine, video and original model. Place working_girl_s3_talking.glb, working_girl_s3_talking_head.png and working_girl_s3_talking_skin.png in assets/people/ or the neighboring ../Kett04Game/assets/people/ folder. The included dancer.json describes this particular rig. Another character needs its own joint mapping, bind orientation, proportions and wrist topology checked.

With Godot 4.8 on PATH, run these commands from the project folder.

~~~text
godot --headless --path . -- test dense
godot --headless --path . -- test dense variant
godot --headless --path . --script controls_test.gd
godot --path . --resolution 1280x720 --audio-driver Dummy -- film review test dense
~~~

CALIPER in the dense logs samples opposing sleeve vertices perpendicular to the forearm. Its widths are in mm and projected areas in square cm. Encode.ps1 expects FFmpeg with libopenh264, drawtext and the Windows Segoe UI Bold font. Start with a clean output folder. The comparison also needs the original Stage04/take sequences.
