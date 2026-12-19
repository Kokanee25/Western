# Salt Creek · At the bedside

Stage 15 is a standalone Godot 4.8 animation preview. Run **Play-Stage15.cmd** here. It looks for the engine in `../Gore01/engine` or `godot.exe` on the path. It loads the existing characters, iron cot, props and textures from `../Kett04Game/assets` or an equivalent local `assets` folder. The archive includes source and check results. The game assets, engine and videos stay separate.

| Control | Action |
| --- | --- |
| Space / Right arrow | Pause or resume / single frame |
| R / S | Replay / slow motion |
| C / I | Change view / display state and cumulative cloth steps |
| Drag / scroll | Orbit / zoom. Press C to return to the tracking camera. |
| Esc | Exit |

## Performance and cloth

The doctor takes a step along the far side, lifts the hem at two unequal reach distances, clears the sheriff's face, releases the blanket and lowers his arms. The doctor's arm solve uses posed finger bones as grips. The bone lengths stay fixed and elbow steering is rate limited.

The blanket uses an ordered 65 by 45 grid. The hands control leading edge tilt, spread and travel, with a guided feed along the mattress. Gravity, damping and neighbor tension settle the cloth. A separate smoothing pass rounds the visible folds and checks the height against the posed sheriff. The wool shader anchors the twill, flecks, stitches and bands to the fabric.

Once all points move less than 0.48 mm per frame for 15 successive steps, the final mesh stays in place. Simulation buffers and contact data are released. The camera and doctor continue moving. The cloth resumes only on replay.

The check uses the final visible mesh and a 9 mm height grid from the posed body. Arm clearance uses approximate radii around bone segments near the headboard. These are sampled checks. There is no full hand or cloth self-collision. Moving the patient after the hold would require a new fit.

## Bringing it into No Law

The preview uses the mission's sheriff and doctor models, a scaled iron cot and a staged room. The game mission remains unchanged.

1. Adapt the grip paths and drape to the live cot transform, actual pillow and on-back pose. Preserve the existing HisBlanket node and removal handling in `src/missions/sheriff_dies.gd` or swap the leg cover at the moment the doctor takes hold. Hide the cot's own fixed blanket to avoid a double layer.
2. A suggested timing is after the doctor confirms the death and before he addresses the deputy. Let the doctor approach from his scripted spot. Check space for the widow and player, and keep the face visible through the last line.
3. Save the covered state for re-entry. Respect the existing body removal and interruption paths. Test the different care outcomes, walking away, returning and loading a save.

## Reproduction

Run `./Render.ps1 -TestOnly` in PowerShell for headless checks and replay. Run `./Render.ps1 -OutputDir renders` to regenerate both takes. Use an empty output directory. Rendering replaces intermediate JPEG sequences in `take`. Encoding uses FFmpeg with libopenh264 and drawtext, FFprobe and Windows Segoe UI Bold.

**Bedside.mp4** is the wide take. **Bedside-Detail.mp4** shows the grip and the cumulative step count derived from the logged stop frame and the fixed 30 Hz update. The scene's I overlay reads live cloth state. See `checks.txt` for the two takes and the repeatability check.
