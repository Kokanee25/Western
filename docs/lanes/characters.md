# Characters lane: current state

Branch `claude/characters-…`. **Read the Studio's `docs/PLAYBOOK.md` first** (`Kokanee25/saltcreek-characters`,
attach it). Replace your lines here at the end of a session; no history (that goes in `docs/status/`).
Keep this file under ~10 KB. Full history to 2026-11-11: `docs/status/current-state-2026-11-11.md` "Characters".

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
  `assets/people/private/` (model `private/<build>`; never committed, #692's licence) with three lighter
  levels cut at load (`<build>_lod1..3`), textures at most 2048 (mipmapped). Fetched by
  `tools/characters/fetch_private.sh <build>` (a frozen GLB over 100 MB is in `.glb.part0/1`). Drawn with
  the Studio's skin, eyes and grooms (#2108: `body_skin.gdshaderinc`'s MH path, `HumanBody._mh_material`,
  dials `mh_skin`, `mh_eye`, `mh_groom_*`; #2126's tries lost two blind rounds, dials left at #2108's,
  see the dials' notes); a GPU render with `@cast claude/studio-barkeep-metahuman`
  has the cast on the pod (render_frame `street_sun`: a hatted man in full sun). Traps: the valley under
  lavapipe OOMs here even without the cast: judge him on the GPU, iterate in `art_lab.gd --id=private/<build>`;
  lavapipe on 4 cores deadlocks on the first frame unless a git-ignored `override.cfg` raises
  `[threading] worker_pool/max_threads=16`. A hatless man's hair-band: #2133.
- **The MetaHuman townsman** (NOT Harlan, Sean 2026-11-26; #1282, #1404): `config/private_cast.json` casts him as
  every man (`everyone`) but the women and the player. **The wardrobe** (#1404): two builds, `sean_metahuman_k1`
  (the working man: the shirt cut to his measures with sleeves rolled, braces, sewn trousers) and `c1` (the
  cowboy: our vest, kerchief, chaps), and eight `looks` over them (six `outfit`s): a look's `build` when it's laid
  in, else the cast's `build` (t1, frozen); tints (`braces`, `kerchief`, `chaps` too) and `off`. Picked by id, the
  same every day. k1 and c1 aren't frozen until Sean's word (the #1404 waiting-on-Sean issue);
  `fetch_private.sh --cast` lays in every build the cast names and skips an unfrozen one. On in debug and local
  builds, **off in release exports** until #1300. Sean's build with the cast: the Studio's `private_build.yml`
  (default `cast`) -> its private release `private-build`. The public CI fetches only s3 (for the hands).
  Left: the Meshy hat (#1343) not in the game yet; the trousers sewn or the bundle's (Sean's pick); his neck's back.
  dials `mh_skin`); a GPU render with `@cast claude/studio-barkeep-metahuman` has the cast on the pod.
  Trap: the valley with the cast under lavapipe needs ~14 GB (OOM here): judge him on the GPU.
- **Every man is T1** (#2092, Sean 2026-12-19; #1282): `config/private_cast.json` casts `sean_metahuman_t1` (frozen,
  on the Studio's main) as every man (`everyone`), the named cast too (a stand-in for playtesting), one head and
  hair; the women (`keep_models`) and the player kept. Eight `looks`: tints on his own shirt, vest, trousers and
  hat, by id. k1, c1 and the other experimental builds are out of the cast (their branches kept). A fresh
  `fetch_private.sh --cast` lays him in (~75 s). On in debug and local builds, **off in release exports** until
  #1300; Sean's build: the Studio's `private_build.yml` (Actions, "Private build") -> its private release
  `private-build`, T1 laid in and `try fps` on. The public CI fetches only s3 (the hands). ChatGPT's clothing
  comes next, behind `try clothing`. Left: his neck's back, the beard rim; under lavapipe only saloon B in a 20 m region (`cast_valley.gd --draw`).

- **The cast's own faces** (#2130): `docs/casting/sheet.md` (every named person for MetaHuman Creator, the trailers'
  first; `print.html` one page) and `docs/casting/export.md` (Sean's checklist: Creator -> the Studio's private release
  `<id>-mh`; then a session's card, spec, sheet, Sean's word, `frozen/<id>_mh/` on the Studio's main). In the game:
  `private_cast.json` `people.<id>` = `{"build": "<id>_mh"}` plays him once laid in, as himself; till then T1 (a woman her
  own model). Joe, the barkeep and Kett are named. `test_two_metahumans_side_by_side` loads two laid-in builds (skips without).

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

- **The factory men** (`tools/blender/factory.py`, #1843): stand-ins only (Sean, 2026-12-12); don't polish them.

## Traps
- The town's gun_arms bench under lavapipe: ~45 min; move `crash_reports/` aside first (a notice draws over frame 1).
- Bench: `tools/characters/metahuman_bench.py` (~4 h, one game at a time); its `pgrep -f` waits match themselves, use `ps`.
- After a build, `godot --headless --import` first; lab renders via `tools/characters/lab_run.sh`.
- `talking_face.py --pin=no` for loose hair or a short head mesh (the edge pin slashes the chin).
- Judge every change against Sean's pictures and his words.
- A MetaHuman in a lab: copy the Studio's `frozen/<build>/` into `assets/people/` and list it in
  `.git/info/exclude` (never committed, #692). A skinned mesh added to a man needs his `custom_aabb`; a
  SoftBody3D's mesh needs normals (without them it's drawn scrambled).
- **ChatGPT's walks and runs on try** (#2091, gameplay's `src/try/try_gaits.gd`): ten takes in `assets/animations/try_gaits/`
  behind `try walks on`; a man's gait by his id, or named in `config/try_gaits.json`. Open: Sean's picks for the main
  cast, the chooser by age, build, job and temper, the gait sheet. ChatGPT's clothing isn't in (GPL-marked; a second body).
