# Characters lane: current state

Branch `claude/characters-…`. **Read the Studio's `docs/PLAYBOOK.md` first** (`Kokanee25/saltcreek-characters`,
attach it). Replace your lines here at the end of a session; no history (that goes in `docs/status/`).
Keep this file under ~10 KB. 
## How men are made
- New men by `tools/characters/RECIPE.md` (Rodin portrait route; skill `new-portrait-man`); another route
  only with Sean's OK. Women and hard faces: from Sean's own pictures (the widow, #414).
- Paid calls run in the Studio on GitHub (a request in its `requests/` on a `claude/studio-*` branch). Ask
  Sean before any training run; give each man's cost before paying (the ledger: `ledger.spent()`).
- Meshy is a second opinion only; Rodin stays.

## What's in the game
- Every Studio man: MakeHuman face grafted (20 blend shapes), `FaceLife`, `FaceSpeech` (talking), skinned
  hands, bandanas; the fuller skeleton (`DeformRig`: 30 finger, 10 deform bones; LAYOUT "src/bodies").
- Motion: `LibraryMotion` (CMU basics, Uthana gun walk/run; clips carry clavicles, #708). Uthana bills ~$0.50
  a prediction.
- No working girl for now (#698).
- MetaHumans (#889): `tools/metahuman_to_game.sh <build>` in the Studio lays one into the git-ignored
  `assets/people/private/` (model `private/<build>`; never committed, #692's licence), three lighter levels cut at
  load, textures at most 2048. Fetched by `fetch_private.sh <build>`; drawn by `HumanBody._mh_material` (dials `mh_skin`, `mh_eye`, `mh_groom_*`).
- **His face (#2127)**, each step with its "before" switch: 1 his skin lights itself (`--mh-skin-light=off`);
  2 wet eyes (`--mh-eye-wet=off`; the lids' shadow and tear line are `<build>_eyes.glb`, made by the Studio's
  `metahuman_eyes.py`, a new MetaHuman needs his own run; the glint is `EyeCatch`); 3 light back from the bar, floor
  and you, and a rim (`FaceLight`, `fill_*`, `rim_*`; `--mh-face-light=off`; slight in the valley); 4 alive: blinks shut fast and open
  slow, eyes about a near face, eyes to whoever talks, his breath in his head (`gaze.tres` `blink_*`, `dart_*`;
  `face_life.tres` `talker_*`, `breath_*`; the film: `tools/characters/face_lab/life_film.txt`). **T1 has only the six
  eye shapes** (no jaw, lips, brows or nostrils): his mouth doesn't move when he talks, and his breath can't part it,
  till a MetaHuman comes with face shapes (#692); 5 hair lit as strands (`mh_hair`, `--mh-hair-light=off`), and his hair
  and scalp there when his hat comes off (`HumanBody.bare_head`; the scalp is `<build>_scalp.glb`, the Studio's
  `metahuman_scalp.py`, a new man needs his own run; its scalp in the Studio's main; no GPU check yet, no pod in 9 tries 2026-12-23: `requests/render/face-hair-r8.txt`). A GPU render with `@cast main` (or a Studio `claude/studio-*`
  branch) has the cast on the pod (render_frame's `talk_*` views). Traps: the
  valley under lavapipe OOMs: judge him on the GPU. Dark patches at his hairline: painted in his head's texture (#2139).
- **The face lab** (#2140, `tools/characters/face_lab/`, README): him as the game draws him, held still, five
  framings, hat on and off, two dial sets on the same frame. Judge by the `door` key (Sean's word, #2156);
  `face_lab.py run --small` (lavapipe) or `gpu --name=` (upload too slow at 20 min: resend, new name). `shape.blink_l=1` holds a face shape. `back_lamp` shows the rim, `face=0` no face light. Next: #2139's faults. Traps: under lavapipe a non-finite light blobs
  his face through the glow (`--small` turns it off); a request's line has no quotes; an `experiments/` script's film is refused (film in the game, by the bridge).
- **Every man is T1** (#2092, Sean 2026-12-19; #1282): `config/private_cast.json` casts `sean_metahuman_t1` (frozen,
  on the Studio's main) as every man (`everyone`), the named cast too (a stand-in for playtesting), one head and
  hair; the women (`keep_models`) and the player kept. Eight `looks`: tints on his own shirt, vest, trousers and
  hat, by id. A fresh
  `fetch_private.sh --cast` lays him in (~75 s). On in debug and local builds, **off in release exports** until
  #1300; Sean's build: the Studio's `private_build.yml` (Actions, "Private build") -> its private release
  `private-build`, T1 laid in and `try fps` on. The public CI fetches only s3 (the hands). ChatGPT's clothing
  comes next, behind `try clothing`. Left: his neck's back, the beard rim; under lavapipe only saloon B in a 20 m region (`cast_valley.gd --draw`).

- **The cast's own faces** (#2130): `docs/casting/sheet.md` (every named person for MetaHuman Creator, the trailers'
  first; `print.html` one page) and `docs/casting/export.md` (Sean's checklist: Creator -> the Studio's private release
  `<id>-mh`; then a session's card, spec, sheet, Sean's word, `frozen/<id>_mh/` on the Studio's main). In the game:
  `private_cast.json` `people.<id>` = `{"build": "<id>_mh"}` plays him once laid in, as himself; till then T1 (a woman her
  own model). Joe, the barkeep and Kett are named.

## Open
- **Mocap cleanup** (#1413; docs/MOCAP.md "Cleaning takes"): `tools/mocap/clean_takes.sh assets/mocap/raw/<date>`
  (Blender retarget, then `mocap_clean.gd` on the game's rig: jitter, contacts, flights, balance, feet and knees
  by IK, cleaned per man) -> `assets/animations/mocap/<date>/`; `film.sh build/mocap/<date>` films before|after.
  Stand-ins for the four mission clips in `tests/mocap/`. The game plays a clean take exactly (#1704); `film.gd
  --measure` finds contacts afresh, so its slide reads a cm or two over the report's.
  Traps: seated takes skip balance (hips < 0.72 legs); a take leaning on a wall or bar needs `"balance": false`.
  **Heels down, soles flat** (#1728, #1739): the retarget levels the foot's line and reads its roll where the
  take stands it flat (`calibrate_soles.py`: a family's fallback); every retargeted clip redone; `MocapClean.soles`
  checks each stance (report, bake, `test_body_builds.gd`); a foot not flat in its capture: `"tiptoe"` in notes.
  `kick_back` lowered to a swipe at the chair legs (`tools/mocap/low_kick.gd`, Sean on #1739); a recorded low kick replaces it.
  Open: walk_angry cleans badly (as on main); the carry stand-in's last 4 frames slide 5 cm. `cmu_gait/` not redone.
- **Builds and loads** (#1697; MOCAP.md "Builds and loads"): `bake_builds.gd` bakes each take per build (thin, stocky,
  heavy); a man plays his card's (`BodyBuilds`; `builds_from_cards.py` when cards change). `LoadLean` leans live (the
  outlaws' drag, the chair carry; not yet #1444's shoulder carry). Trap: the bake reruns the cleanup: pass `--notes`.
- **Video to motion** (#1684; MOCAP.md "Video to motion"): GEM-X (Apache/NVIDIA Open Model, SOMA) runs free on
  the Studio's CPU runner (`video_motion.yml`, 25-45 min a clip); `actor_video.gd` films a known clip and
  `compare_takes.py` measures a model's take against it. SOMA's rig calibration (#1704):
  `calibrate_rig.py` -> `config/mocap_rig_calibration.json`, applied by `retarget_motion.py` (GEM-X 27.0 -> 20.0°). The crowd's CMU list is in MOCAP.md, not imported.
- **First-person hands, option 2: in the game** (#914). `HeldHand` cuts MetaHuman Sean's hands, cuff and coat
  sleeve from `assets/people/private/harlan_fp.glb` (git-ignored; `tools/characters/fetch_fp_hands.sh` builds it
  from the Studio's frozen `sean_metahuman_s3`); else the painted arms. Holds and poses: `config/fp_holds.json`.
  CI's export builds it into Windows/Linux (not web) **only once the `STUDIO_TOKEN` secret is set**.
- **The guns in hand** (#1014, #1019, #1031): `ColtModel`, `view_fov` 54; holds in `config/fp_holds.json`; `MuzzleFlash`
  at the held muzzle; the held steel (`held_grade.py`, `GunParts.HELD_METALLIC`). Pose on `experiments/viewmodel_rig/game_views.gd`.
- **The Colt to top tier** (#1455; the Colt only): review `docs/reviews/2026-12-fp-view.md`, plan `docs/briefs/fp-view.md`
  (six steps; 1-2 done: the reload by Sean's videos, the gun at rest, the index on the rod, the draw on an arc). Poses on
  `experiments/viewmodel_rig/game_views.gd` (`--only=`, `--film=DIR`). Traps: `gpu_render.py run FILE` with FILE at its own
  destination empties it (write it in `build/`); the videos never in the repo; film on the stage, not in town.
- **The look in your hands** (#1557): `fp_arms.py` (cuff, sleeve, skin atlas); in the game `held_cloth.gdshader`,
  `SleeveSway`, `HeldHand.SKIN_SCATTER`. Traps: reimport after every bake; held meshes cast no shadow on each other.
- **Your own shot's smoke** (#1048): `GunSmoke.spawn(..., own=true)`, `SmokeTuning.own_*`.
- **Harlan** (#692; a MetaHuman of his own, not the townsman): waiting on Sean's Unreal re-export with blend shapes
  (`Sean_blendshapes.zip` in the private `sean-metahuman` release).
- A MetaHuman's finger bones point +Y to the tip with the hinge flipped (rest hand ~20° closed):
  `HeldHand._canonical_fingers` reframes them (from #919, closed unmerged; its Studio branch kept).
- Talking face: four men's jaws go back more than down (#247).
- **The townsman's sewn clothes** (Studio, private; its `docs/METAHUMAN.md` "The townsfolk wardrobe"): the shirt
  is cut to his measures (`sewn_shirt_r2`); braces, kerchief and chaps in `sew_extras.py` (`hides: false`: a look
  may leave them off). Store empty in a new container: rebuild what you need (free, ~4-6 min); the Studio's body
  shots need ~11 GB, run them alone (with a build beside them the kernel kills them).
- Proper garments as their own meshes: brief first; not in the slice. The run's planting foot drifts (foot IK).
- **Joe's people's clothes** (#1096): brief `docs/briefs/ute-dress.md` (plain, no beads etc.); waiting on Sean's OK of
  the garment list and the letter, and on the western bundle's upload to match garments.
- **Kimodo** (#1087, #1684; waiting on Sean): crowd variety, solo dances, musicians, the arm-run. Blocked on
  `HF_TOKEN` and `RUNPOD_API_KEY` in the Studio (#1711). Plan: the Studio's `motions/kimodo_crowd/plan.yaml`.
- **The one-picture MetaHuman route** (#1814; the barkeep done, waiting on Sean's Unreal fit, #1816): Studio branch
  `claude/studio-barkeep-metahuman`: `studio portrait` (three card variants, Nano Banana 3, $0.04) -> Sean picks ->
  `head-views` -> `head3d` (spec `head_shape.views`, Rodin $1.60) -> `tools/mh_head_prep.py` (face, scale by the eyes,
  cut, weld, skin evened on the surface) -> `packages/<man>/` with Sean's steps. $1.97 a man. Traps: the sides come
  ~70 degrees; lids are paint, not shape; a texture-space de-light steps at UV islands. Studio ledger $86.28 of $90.
- **The garment handoff** (#895, a lab): `experiments/garment_handoff/`, a worn skinned glove becoming cloth
  as it's drawn off (the core for #874's acts, coats hung up, a torn-shirt bandage). Into the game is
  gameplay's, on Sean's word (README: the part, a native skin shape).
- **The factory men** (`tools/blender/factory.py`, #1843): stand-ins only; don't polish them.

## Traps
- The town's gun_arms bench under lavapipe: ~45 min; move `crash_reports/` aside first (a notice draws over frame 1).
- Bench: `tools/characters/metahuman_bench.py` (~4 h, one game at a time); its `pgrep -f` waits match themselves, use `ps`.
- After a build, `godot --headless --import` first; lab renders via `tools/characters/lab_run.sh`.
- `talking_face.py --pin=no` for loose hair or a short head mesh (the edge pin slashes the chin).
- Judge every change against Sean's pictures and his words.
- One valley-sized Godot at a time (~5 GB each): two and a lab render ran the container out of memory.
- A MetaHuman in a lab: copy the Studio's `frozen/<build>/` into `assets/people/` and list it in
  `.git/info/exclude` (never committed, #692). A skinned mesh added to a man needs his `custom_aabb`; a
  SoftBody3D's mesh needs normals (without them it's drawn scrambled).
- **ChatGPT's walks and runs on try** (#2091, gameplay's `src/try/try_gaits.gd`): ten takes in `assets/animations/try_gaits/`
  behind `try walks on`; a man's gait by his id, or named in `config/try_gaits.json`. Open: Sean's picks for the main
  cast, the chooser by age, build, job and temper, the gait sheet. ChatGPT's clothing isn't in (GPL-marked; a second body).
