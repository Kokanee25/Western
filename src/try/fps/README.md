# `try fps`: ChatGPT's first-person view (#2091)

Made by ChatGPT for Sean (the private Studio's `chatgpt/fps-1`, b7c2041, a playable Godot 4.7.2 project);
ported by Claude. Off unless `Try.on(&"fps")` (options' "Try" box, the bridge's `try fps on`, `-- --try=fps`,
or a build's `try.cfg`). Off, nothing here runs and the game is as it was.

## What it is

ChatGPT's project is the game's own first-person code at 1df253d (the camera, PlayerMotion, the Colt's
draw, aim, fire, mechanism, carry and recoil, unchanged but for stubs) plus these, which are what's here:

| File | What | From `fps-1` |
| --- | --- | --- |
| `try_rig.gd` (`TryRig`) | Your hands and arms: Harlan's V31-G MetaHuman hand and forearm pre-cut by ChatGPT, a `.rig` a side, in its own materials | `held_hand.gd` `source()` |
| `rig_cloth.gdshader` | Their cuff (linen) and sleeve (wool): its fabric, the forearm's ridges that deepen as the arm moves | `sleeve.gdshader` |
| `try_reload.gd` (`TryReload`) | The reload's two hand-overs (Reload 01): the gun dips and rolls, the left comes in low and wide, the right peels off, the elbows swing | `handoff.gd` |
| `try_gesture.gd` (`TryGesture`) | First Person 16's thumb leaving the hammer after cocking; the forearms trailing the wrist; the sleeve eased in | `gesture.gd` |
| `try_thumb.gd` (`TryThumb`) | Harlan's right thumb reshaped | `thumb_skin.gd` |
| `try_sleeve.gd` + `sleeve_folds.gdshader` (`TrySleeve`) | The folds on the game's own sleeve (when the rig isn't here) | `sleeve.gdshader` |

Left in the Studio: its practice yard (`range.gd`), its stub player and lab keys (H, R, Space, F, E, T,
F1, F5), its noise sounds (`foley.gd`). The game's walk, camera and bindings are kept.

## The interface

**The game calls in:**
- `HeldHand.source(side)` → `TryRig.source(side)` when `TryRig.in_use()` (switch on and the files
  fetched); `HeldHand.metahuman()` is true then (the MetaHuman holds in `config/fp_holds.json`);
  `HeldHand.reset()` → `TryRig.reset()`.
- `HeldHand.build()` → `TryThumb.reshaped(mesh, names, rests, side)` on the right arm, and
  `TrySleeve.folded(material, cuff)` on the game's own sleeves (the rig's come in their own cloth).
- `RevolverViewmodel._animate_loading` → `TryReload.restore()` / `TryGesture.restore()` before the
  game's pose; `_animate` → `TryReload.apply_pose(...)` and `TryGesture.blend(...)` after it;
  the hammer thumbed back → `TryGesture.start()`.
- `SleeveSway` → `TrySleeve.sways_by_material(material)`: a try shader takes `sway` as a material
  uniform (no instance uniforms, #1270).

**It calls in the game:** `HeldHand` (its bones, fingers, `_pose`, `elbow_drop`, `FINGERS`,
`SKIN_TINT`, `_canonical_fingers`), `RevolverViewmodel`'s pose state (`_load_k`, `_left_pivot`,
`left_hand`, `hand.held`, `view_scale()`, `tuning.cock_time`, `drawn`, `basis`), `Try.on`.

**It never touches:** the gun's state (rounds, the cylinder, the hammer, the shot: `RevolverState`,
`Ballistics`), damage and recoil, the wounds (a hurt arm's wobble is `extra_spread`, set by
`PlayerWounds`, drawn by the game's sway), the controls (it reads no input: `test_fps_its_folder_reads_no_input`),
Speech, the save. These are the game's with the switch on.

## Private files

`.rig` files and their three textures are Sean's MetaHuman: never in this repo (#692). They're on
the Studio's main in `frozen/harlan_fp_rig/` and fetched into the git-ignored
`assets/people/private/try_fps/` by `tools/characters/fetch_private.sh --fps-rig` (CI does it for the
Windows and Linux builds). Without them `try fps` keeps the game's own hands with ChatGPT's layers.

## How ChatGPT updates it

1. ChatGPT works in a copy of Western on Godot 4.7.2, on a `chatgpt/fps-<n>` branch, and edits only
   this folder and its own `experiments/chatgpt/` (docs/briefs/chatgpt-assets.md's hand-over rule). New
   hands: the same file names and format, on a Studio branch, never in Western.
2. A Claude session (Sonnet is enough): `git diff origin/main..chatgpt/fps-<n> -- src/try/fps`; anything
   outside the folder is refused or ported by hand. New rig files go to the Studio's
   `frozen/harlan_fp_rig/` by a Studio PR.
3. Tests with it off and on: `godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --only=try`
   (and `--only=gun_reload_hands`); with the private files fetched, the hands tests run on the real rig.
4. Review: the feel in Sean's build, the frame (`test_fps_with_chatgpts_hands...` checks the Colt's
   frame), the rules above; then merge it as a normal PR.
