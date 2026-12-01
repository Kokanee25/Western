# Characters lane: current state

Branch `claude/characters-…`. **Read the Studio's `docs/PLAYBOOK.md` first** (`Kokanee25/saltcreek-characters`,
attach it). Replace your lines here at the end of a session; no history (that goes in `docs/status/`).
Keep this file under ~10 KB. Full history to 2026-11-11: `docs/status/current-state-2026-11-11.md` "Characters".

## How men are made
- New men by `tools/characters/RECIPE.md` (Rodin portrait route; skill `new-portrait-man`); another route
  only with Sean's OK. Women and hard faces: from Sean's own pictures (the widow, #414).
- Paid calls run in the Studio on GitHub (a request in its `requests/` on a `claude/studio-*` branch). Ask
  Sean before any training run; give each man's cost before paying. Studio ledger ~$68 of $75 (check it).
- Meshy is a second opinion only; Rodin stays.

## What's in the game
- Every Studio man: MakeHuman face grafted (20 blend shapes), `FaceLife`, `FaceSpeech` (talking), skinned
  hands, bandanas; the fuller skeleton (`DeformRig`: 30 finger, 10 deform bones; LAYOUT "src/bodies").
- Motion: `LibraryMotion` (CMU basics, Uthana gun walk/run; clips carry clavicles, #708). Uthana bills ~$0.50
  a prediction.
- No working girl for now (#698).
- MetaHumans (#889): `tools/metahuman_to_game.sh <build>` in the Studio lays one into the git-ignored
  `assets/people/private/` (model `private/<build>`; never committed, #692's licence) with three lighter
  levels cut at load (`<build>_lod1..3`), the grooms' alpha cut, textures at most 2048. Fetched by
  `tools/characters/fetch_private.sh <build>` (a frozen GLB over 100 MB is in `.glb.part0/1`).
- **The MetaHuman townsman** (NOT Harlan, Sean 2026-11-26; #1282, #1404): `config/private_cast.json` casts him as
  every man (`everyone`) but the women and the player. **The wardrobe** (#1404): two builds, `sean_metahuman_k1`
  (the working man: the shirt cut to his measures with sleeves rolled, braces, sewn trousers) and `c1` (the
  cowboy: our vest, kerchief, chaps), and eight `looks` over them (six `outfit`s): a look's `build` when it's laid
  in, else the cast's `build` (t1, frozen); tints (`braces`, `kerchief`, `chaps` too) and `off`. Picked by id, the
  same every day. k1 and c1 aren't frozen until Sean's word (the #1404 waiting-on-Sean issue);
  `fetch_private.sh --cast` lays in every build the cast names and skips an unfrozen one. On in debug and local
  builds, **off in release exports** until #1300. Sean's build with the cast: the Studio's `private_build.yml`
  (default `cast`) -> its private release `private-build`. The public CI fetches only s3 (for the hands).
  Bench (valley, 15 townsfolk, headless): load peak 3,467 MB with the wardrobe (3,448 with t1 alone); night
  people 6.0-6.4 ms against 5.5-5.8 with t1 alone on this workspace (cause not found; both over 4.0 here).
  Left: the Meshy hat (#1343) not in the game yet; the trousers sewn or the bundle's (Sean's pick); his neck's
  back, the beard rim; saloon B's wide shots run lavapipe out of memory (close views draw, on Vulkan at 960x540).

## Open
- **First-person hands, option 2: in the game** (#914). `HeldHand` cuts MetaHuman Sean's hands, cuff and coat
  sleeve from `assets/people/private/harlan_fp.glb` (git-ignored; `tools/characters/fetch_fp_hands.sh` builds it
  from the Studio's frozen `sean_metahuman_s3`); else the painted arms. Holds and poses: `config/fp_holds.json`.
  CI's export builds it into Windows/Linux (not web) **only once the `STUDIO_TOKEN` secret is set**.
- **The guns in hand** (#1014, #1019, #1031): the approved Colt (`ColtModel`), `view_fov` 54; holds and poses
  in `config/fp_holds.json` (aimed: `*.aim_turn` about the front sight, `*.aim_cant`; reloads: `colt.loading`,
  `colt.l_load*` the left hand at the gate, `win73.loading`); `MuzzleFlash` at the held muzzle; the held steel
  (`held_grade.py` albedo and `--orm`, `GunParts.HELD_METALLIC`, the glint in `WeaponViewmodel`). Pose on
  `experiments/viewmodel_rig/game_views.gd`. Judge 2026-11-17_fp_fps2_r2: cheap indie; passes: the reloads, the
  grip, the lever, the Colt's steel by day. Left (waiting on Sean, see the lane's open issue): the aimed framing
  (two judges pulled opposite ways), the rifle's flat receiver (gun lab, #1049).
- **Your own shot's smoke** (#1048): `GunSmoke.spawn(..., own=true)` from the three viewmodels waits out the
  flash (`SmokeTuning.own_*`: 0.07 s, then all puffs at once, 25 cm out, dirty white). The 50 ms cream blob is
  gone. Judge r2 (`2026-11-18_own_smoke_r2`): the flash is a small spark (MuzzleFlash, art's), night smoke by
  the stage's lamp glows cream-yellow, the cloud is a disc round the muzzle. `game_views.gd` steps the smoke
  by hand and puts the world's flash light out at 0.07 s; `--fog` for the valley's haze.
  No Hunt pictures reachable from a session: the judge works from memory.
- **Harlan** (#692; a MetaHuman of his own, not the townsman): waiting on Sean's Unreal re-export with blend shapes
  (`Sean_blendshapes.zip` in the private `sean-metahuman` release).
- A MetaHuman's finger bones point +Y to the tip with the hinge flipped (rest hand ~20° closed):
  `HeldHand._canonical_fingers` reframes them (from #919, closed unmerged; its Studio branch kept).
- Talking face: four men's jaws go back more than down (#247).
- **Our own clothes, the bundle's way** (#1188; Sean, #1195: one more round, #1198). The Studio's `docs/BUNDLE_ANATOMY.md` (how
  the bought clothes are built: a shell with closed edges, details painted, buttons modelled; b1/b3's missing backs
  are the `_Optimized` meshes). Our vest `sew_vest.py` (Hecklinger 1883), build `sean_metahuman_w10`: builds and
  holds, but the critic ranked it below w8's and the bundle's (cut too deep and narrow for his figure). Next: recut
  to his own measures (#1198); if
  it beats the others: shirt and trousers the same way. Harlan keeps w8's vest until then.
- Trap: the bundle's licence (no AI): only words about its meshes in this repo; pictures and numbers in the Studio.
- **The townsman's sewn clothes** (Studio, private; its `docs/METAHUMAN.md` "The townsfolk wardrobe"): the shirt
  is cut to his measures (`sewn_shirt_r2`); braces, kerchief and chaps in `sew_extras.py` (`hides: false`: a look
  may leave them off). Store empty in a new container: rebuild what you need (free, ~4-6 min); the Studio's body
  shots need ~11 GB, run them alone (with a build beside them the kernel kills them).
- Proper garments (shirt, waistcoat, trousers as their own meshes): brief first; not in the slice.
- The run's planting foot drifts (foot IK).
- **Joe's people's clothes** (#1096): brief `docs/briefs/ute-dress.md` (plain, no beads etc.); waiting on Sean's OK of
  the garment list and the letter, and on the western bundle's upload to match garments.
- **Kimodo** (#1087, NVIDIA text-to-motion; waiting on Sean): outputs may ship (Open Model License). Its text
  encoder is Meta's gated Llama-3-8B (Sean's HF access + an `HF_TOKEN` secret); a GPU (~17 GB, or <3 GB with the
  encoder on a ~20 GB-RAM CPU). Chain proven at $0 on NVIDIA's demo output: `kimodo_convert --bvh_standard_tpose`
  (the default rest bends the knees and wrecks the clavicles) → `retarget_motion.py` (`RIGS["soma"]`). The four
  clips' prompts: the Studio's `motions/kimodo_trial/plan.yaml`.
- **The garment handoff** (#895, a lab): `experiments/garment_handoff/`, a worn skinned glove becoming cloth
  as it's drawn off (the core for #874's acts, coats hung up, a torn-shirt bandage). Into the game is
  gameplay's, on Sean's word (README: the part, a native skin shape).

## Traps
- The town's gun_arms bench under lavapipe: ~45 min; move `crash_reports/` aside first (a notice draws over frame 1).
- Bench: `tools/characters/metahuman_bench.py` (~4 h, one game at a time); its `pgrep -f` waits match themselves, use `ps`.
- After a build, `godot --headless --import` first; lab renders via `tools/characters/lab_run.sh`.
- `talking_face.py --pin=no` for loose hair or a short head mesh (the edge pin slashes the chin).
- Judge every change against Sean's pictures and his words.
- A MetaHuman in a lab: copy the Studio's `frozen/<build>/` into `assets/people/` and list it in
  `.git/info/exclude` (never committed, #692). A skinned mesh added to a man needs his `custom_aabb`; a
  SoftBody3D's mesh needs normals (without them it's drawn scrambled).
