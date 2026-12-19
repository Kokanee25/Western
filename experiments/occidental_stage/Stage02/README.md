# The Occidental · Stage 02

A Godot 4.8 experiment for the [Saloon B act](https://github.com/Kokanee25/Western/issues/874#issuecomment-6853219841). The seated performer pulls off a long glove and a stocking, releases each with a flick and bows. This standalone scene is based on the [December cloth handoff](https://github.com/Kokanee25/Western/issues/1038#issuecomment-7599176097).

## Watch or play

- **Occidental-Stage02.mp4** plays the full 15.7-second sequence.
- **Compare-Stage02.mp4** shows both pulls at half speed with the original on the left. The cameras differ slightly between versions.
- **Play-Stage02.cmd** starts the live local project using the adjacent Gore01 engine or godot.exe on PATH. The demo loops.

| Key | Action |
| --- | --- |
| 1 / 2 | Replay glove / jump to stocking |
| Space | Pause or resume |
| S | Normal or one-third speed |
| C | Cycle edited, wide, hand and leg cameras |
| R / Esc | Restart / close |

## What now follows the body

**fit.gd** measures the posed rest skeleton and weighted body vertices in metres. A reference to the source skin's inverse bind matrices keeps the garment in the same coordinate system as the character. The routine measures the shoulder, elbow, wrist, fingers, hips, knee and ankle. It estimates hand and foot length and captures 48 sections along the glove.

**costume.gd** draws the fitted layer and gathered edge. The original GLB has a boot and stocking permanently modeled into its leg. This demo replaces the lower left leg in memory. A reference leg and toe pattern scales to the thigh, shin, calf and foot. The right boot stays on. The final performer should use her own bare leg and foot if available.

**stage.gd** solves the arms with the measured segment lengths. A second pass positions the wrist using the posed thumb and index joints. The loose material attaches there. The pulling palm swings around the gloved fingers. The leg action pauses near the knee and heel. The stage, seat, cameras and expressive gestures are still authored for this act.

**silk.gd** uses a chain of 22 constrained segments inside a folded cloth surface. A second attachment follows the moving cuff until clear of the limb. The garment swings from the fingers until the throw. Floor friction and body capsules control the fall. The cloth stops updating after settling. This is a lightweight approximation. The fitted and hanging layers are separate, with no triangle-level self-collision or crowd interaction. Small overlaps, simplified fingers and some seams are still visible in close-up.

## Bringing in a future character

The source archive excludes model files, engine binaries, captures and videos. The default profile reads Western's `working_girl_s3_talking.glb`, `working_girl_s3_talking_head.png` and `working_girl_s3_talking_skin.png` under `assets/people/` in this project, falling back to the adjacent `../Kett04Game/assets/people/`.

For another compatible Studio GLB, duplicate **dancer.json** and point `actor` at the new filename stem. Keep the head and body texture suffixes. Set `body_mesh` to the skinned mesh name. Use `bone_map` to map canonical names to actual bone names. An example entry is `"forearm_l": "lowerarm_l"`. Unlisted names pass through unchanged.

| Profile setting | Meaning |
| --- | --- |
| arm_cuff_above_elbow | Fraction of upper arm above the elbow |
| garter_fraction | Distance down the thigh as a fraction of hip-to-knee length |
| foot_scale | Multiplier on the forward extent of the boot, used to estimate the bare foot |
| leg_color | Hex color for the replacement leg |
| fit_ease_mm | Fitted fabric clearance in millimetres |

Use a metre-scale, Y-up, negative-Z-facing character in the Studio arms-down rest pose. This version expects identity body and skeleton transforms, one skeleton, a single indexed skinned body surface, and the named joints in fit.gd including three segments per digit. Extra clothing meshes are hidden. A skeleton with different finger axes, twist chains, multiple skin surfaces, or a different rest pose may need an adapter. A MetaHuman transfer has not been tested.

## Reproduce the checks

From this folder with Godot 4.8 and FFmpeg on PATH, run the following commands. The measurement command can also accept `profile=res://another.json`.

```text
godot --headless --path . -- test measure profile=res://dancer.json
godot --headless --path . -- test
godot --headless --path . -- test variant
godot --path . --resolution 1280x720 --audio-driver Dummy -- film
```

**Test-Fit.ps1** runs both full tests with the local engine. **Encode.ps1** creates the review and, if Stage 01 is adjacent, the comparison. Use a clean output folder when encoding. Existing movies are preserved.

The variant changes the same rig in memory. Upper arms grow 8%, forearms shorten 6%, thighs grow 6%, shins shorten 6%, and shoulder spacing narrows 4%. Every run simulates 941 steps at 60 Hz. See check.out and alt.out for measurements, including the distance from the weighted thumb/index anchor to its target during a full grip, distance between samples on opposite hands, limb length error, cloth movement in the frame of release, floor height, and settling. Joint distances are proxies and cannot guarantee mesh clearance. The original model, Stage 01 and the Western game remain unchanged.
