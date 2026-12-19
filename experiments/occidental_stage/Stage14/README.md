# Salt Creek · The Surgery

Stage 14 is a standalone Godot 4.8 scene. Open **Play-Stage14.cmd** from this folder. It uses the local engine in `../Gore01/engine` or falls back to `godot.exe` on the path. It reads the existing Western characters, props and textures from `../Kett04Game/assets` or a matching `assets` folder here. The source archive omits the engine, game assets and video files.

The doctor lifts the folded hem from the miner's chest, draws the sheet over his face and opens his hands. The camera keeps moving during the final hold. The scene waits for replay after ten seconds.

| Control | Action |
| --- | --- |
| Space / Right arrow | Pause or resume / step one frame |
| R / S | Replay / toggle slow motion |
| C / I | Switch between cameras / toggle the cloth state and cumulative step count |
| Drag / scroll | Orbit / zoom. Press C to resume the camera path. |
| Esc | Exit |

## Cloth

- The doctor's pinch targets use the thumb and index bones. A two-link arm solve preserves the upper arm and forearm lengths.
- The contact map comes from the posed miner's skinned triangles sampled on a 9 mm grid, plus the table and pillow. A padded envelope supports the cloth at the face, shoulders, clothing and boots.
- A guided 65 by 45 grid feeds material from the gathered end and around the two table edges. Gravity, damping and tension between adjacent points control the drop. The sheet is released at frame 156.
- Once every point has moved less than 0.48 mm per step for 15 consecutive steps, the scene keeps the final ArrayMesh, clears the simulation arrays and contact map, and skips further cloth steps and mesh uploads. The shader has no time-dependent animation.
- This is tailored to a stationary body and this table. Horizontal feed and fold placement are art-directed. There is no general self-collision, full hand collision or live response to moving the body after the hold. The clearance test samples the final drape above the patient and does not certify every point during motion.

## Reproduce

Run `./Render.ps1 -TestOnly` from PowerShell to check the pose, coverage, static hold and controls. Run `./Render.ps1 -OutputDir renders` to repeat the checks, regenerate the intermediate JPEG sequences under `take`, then encode and count both movies. Choose an empty output directory. The encoder uses FFmpeg with libopenh264 and drawtext, FFprobe and Windows Segoe UI Bold.

**The-Surgery.mp4** is the clean view. **The-Surgery-Detail.mp4** follows the hem. Its counter uses one cloth step per frame starting at frame 57, capped at the final step count logged by Godot. The static label starts on the measured sleep frame. The interactive I overlay reads the solver directly.

See `checks.txt` for the render measurements and replay test.
