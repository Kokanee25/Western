## Characters by image-to-3D (tools/characters)

- **Private people: MetaHumans** (#889): the Character Studio's `tools/metahuman_to_game.sh <build>`
  lays a MetaHuman into the git-ignored `assets/people/private/` (never committed: the licence, #692);
  his model is `private/<build>`, his lighter levels `private/<build>_lod1..3` (reports only:
  `PeopleBodies.glb_of`, `simplified`, `thin_cards` cut them from his GLB at load). His report's
  `alpha_cut` (the grooms' coverage, `body_skin`'s `alpha_cut`), `wears` (BodyMesh's hat on a whole
  man) and `under_hat` (his hair: hidden till the hat's off). `tools/characters/private_people.gd` builds each level as the game does;
  `tools/characters/metahuman_bench.py` is the valley bench with him as the townsfolk
  (perf_bench `--folk-model=`, `--folk-far-model=`, `--folk-dress`; the cast's build, T1, or `--model=`);
  `tools/characters/cast_valley.gd` counts who plays every man in the valley (noon street, saloon B at night)
  and, `--draw`, pictures them (lavapipe: one view, a 20 m region; #2092). Report:
  `docs/reviews/2026-11-metahumans-town.md`. **The fetch** (#933): `tools/characters/fetch_private.sh
  [build]` runs the Studio's own lay step from `../saltcreek-characters` or a sparse clone with
  `STUDIO_TOKEN` (CI's export job, beside Harlan's hands; nothing without it), his PNGs imported with
  mipmaps (#2108: without them his strands speckled). A GPU render request with `@cast <Studio branch>`
  lays the cast in on the pod (render.yml; their frozen builds are on the Studio's branches). **The cast**:
  `config/private_cast.json` (who, his level, hat and vest tint; `on`), asked by `ValleyFolk._make`
  through `PeopleBodies.cast_model`/`cast_dress`; a man not laid in keeps his Studio man.
  A person's own MetaHuman (#2130): `people.<id>.build` (no `look`), played once laid in, as himself; till then
  cast as if unnamed (T1, a woman her own model); `fetch_private.sh --cast` fetches each. Casting: `docs/casting/`.
  **The face lab** (#2140, `tools/characters/face_lab/`, README there): the cast's man built by HumanBody under
  RealLook and FSR2 on a small stage (the valley scene's sky and clock, saloon B's lamps, RoomLight's bounce),
  held still, at five framings (0.5 m to 6 m) and six lights, hat on and off; `--runs=` dial sets side by side
  on the same frame; `face_lab.py run --small` (lavapipe) or `gpu --name=` (one pod), a contact sheet each.
- **Characters by image-to-3D** (`tools/characters/`, step 4 of the art plan; People workflow
  input `characters`): `paint_full_length.py` paints each man in `characters.json` full length
  in an A-pose, clean (Tripo wants a smooth picture; the squares are made last). **The fal
  route** (the default with `FAL_KEY` and the style LoRA; `--via=openrouter` is the first route,
  FLUX.2 [max] with the painting's man as reference): FLUX Kontext with the LoRA (`FAL_EDITOR`,
  default `fal-ai/flux-kontext-lora`, `SCALE` 0.25: at 0.5 it painted the coat in blocks) redraws
  him from the full-length painting there (its mosaic smoothed away first, `smoothed()`) or
  the concept painting's man (`--from=painting`, or a new man), then his left side, back and
  right side from that front → `assets/people/tripo/<id>_full.png`, `<id>_left/_back/_right.png`
  and `<id>_turn.png` (the four in a row); `--dry-run` runs it on a stand-in editor. `tripo.py`
  uploads the four as Tripo's multi-view input (`multiview_to_model`, front/left/back/right; the
  front alone is `image_to_model`) and asks for a textured model, then a rigged one → `<id>.glb`
  (+ `_mesh.glb`, every answer in `_tripo.json`, which starts with a hash of each picture: a
  model is made again when its pictures change, or with `--again`); the folder is `.gdignore`d
  (pipeline inputs, not game assets). People workflow: `style: characters` paints only (look
  before Tripo is paid); `characters: <ids>` paints then runs Tripo (`repaint` repaints and
  models again). Needs the repo secrets `FAL_KEY` and `TRIPO_API_KEY`; the client ran against the
  live API on 2026-10-02 (People run 17).
  **His head in the style** (`tools/characters/head_paint.py`, People workflow `style: head`):
  Tripo's face comes out smooth (his pictures had to be), so the head is painted after: `guides`
  cuts the head off the mesh above the collar (`HEAD_FROM`) and renders it from six orthographic
  views in Tripo's own colours, lit (numpy, no Godot or Blender: `<id>_head_<view>_guide.png`);
  `paint` has FLUX dev's image-to-image with the style LoRA at full scale repaint each view
  (`FAL_HEAD_EDITOR` default `fal-ai/flux-lora/image-to-image`, `STRENGTH` 0.68: the head stays
  where and how it is, the LoRA draws the painting's man in his squares; FLUX Kontext with the
  LoRA was tried first and painted a front-facing oil portrait for every view); `bake` projects
  every painted view back through its camera into the mesh's UV space (depth-tested, the view
  facing a texel squarest wins, weights³), fills what no view saw, cuts the head to squares of
  `SQUARE_M` 5 mm on him and `COLOURS` 28 → `<id>_color.png`, Tripo's texture with the head
  repainted; `docs/screenshots/tripo/<id>_head_views.png` is guides over paintings.
  **The fit** (`tools/blender/fit_tripo.py`, bpy; the People workflow's people job runs it after
  `make_people.py`): a person in `people.json` with `"source": "tripo"` is fitted from
  `assets/people/tripo/<id>.glb` instead of MakeHuman: his one mesh into our body space, each
  limb warped joint to joint from Tripo's rig onto ours (`JOINTS`, the same warp as
  `make_people.Person.warp`; the trunk and neck stretched to our joints, the head at his own
  proportions scaled by his hips to ours), no envelope fit (he wears a coat; his widths are his),
  the coat's skirt hung from the hips (`SKIRT_RADIUS`, `BETWEEN_LEGS`: a skirt on the thighs
  stretched into a flap when he sat), fingers cut at the knuckles, BodyMesh's joint blends
  (`Person.weights`), the head (above `HEAD_FROM`) and the body as `body_head` / `body_skin`
  decimated in Blender (`HEAD_TRIS` 2200, `TRI_BUDGET` 5500) → `assets/people/<id>.glb` with
  Tripo's UVs; his texture (the repainted `_color.png` where there is one) in squares of
  `SQUARE_TEXELS` 4 (~5.6 mm), one texel a square → `<id>_skin.png` + `<id>_head.png`
  (`PeopleBodies` lays them on by UV as baked garments); `<id>.json` says `"whole": true`, and
  `PeopleBodies` then puts nothing of BodyMesh's on him (he comes dressed, hat and boots too).
  **Layers** (docs/DESTRUCTION_BRIEF.md part 5, since 2026-10-04): a person's `model` is his
  Tripo body painted bare-headed and coatless (`characters.json`: a `from` entry is redrawn from
  that character's finished front with `change` saying what to take off, `hatless` fixes the
  turnaround's words) and his `pieces` {shape: character id} are garments painted alone as
  ghost-mannequin pictures (`item`: Tripo models them unrigged, `<id>.glb` is the mesh);
  `fit_tripo.py` scales and places each piece by landmarks in his Tripo space (`Piece.place`: the
  coat's shoulder line onto his shoulders at `PIECE_MARGIN`, the hat's brim onto his head's band
  at `HAT_BAND` of the way from jaw to crown), carries it through the body's own warp
  (`warp_points`), skins it by the same tables (the coat's skirt from the hips, the hat all head)
  and exports it as `body_<shape>` in his glb (`PIECE_TRIS`) with `<id>_<shape>.png`;
  `PeopleBodies` wears every piece a whole man came with, so the hat is its own mesh (gameplay's
  hat-shot-off needs that) and the coat can come off. A bare-headed man's head cut is
  `HEAD_FROM_NECK` of the way from his neck joint to his jaw. **State (2026-10-04):** the hat
  works (`stranger_layered`: body + hat); the coat piece does not yet. A Tripo garment is a
  double shell (its lining 1–3 cm in: `_drop_lining`), at an ordinary man's girth on a broad
  man, and no landmark registration put it cleanly over him (inside his skin, or torn by the
  clearance push, `_clear_body`); `Piece.as_shell` (the coat as an offset shell of his own body,
  its look by nearest-point UV from the Tripo coat, cut where that coat has no cloth) fits by
  construction but its UVs smear across the atlas's islands and its coverage test fails where
  the Tripo coat sits inside him. Next for the coat: bake the Tripo coat's colour onto the shell
  (per-vertex colour from the nearest coat point at full resolution, the shell unwrapped in
  Blender and baked to its own texture, then decimated), the way `clothes.py` bakes garments.
  `stranger` stays the whole man meanwhile.
  **The Rodin route** (since 2026-10-06: `stranger2`, `stranger2s`): `tools/characters/rodin.py`
  (Rodin Gen-2.5 on fal, `fal-ai/hyper3d/rodin/v2.5`, $1.60 a man; `--dry-run` against
  `rodin_standin.py`) builds a man from his four pictures, no rig, into
  `tripo/test/<id>_rodin.glb` (the model test's folder; one who goes in the game moves to
  `tripo/`). `people.json` `"source": "rodin"`, `"rodin": <glb>`: `fit_tripo.py` finds his
  joints from his shape (`find_joints`) and fits him as a Tripo man; with his face found
  (`<rodin>_face.json`) his shoulders go onto ours and all of him above them is scaled so his
  drawn eyes land on the anatomy's (`EYES_RULE`, the report's `eyes`; `people.json` `tris` gives
  him his own triangle budget). `tools/characters/stylise.py` makes a stylised copy (`"stylise":
  {"from": ...}`: brow, jaw, moustache, eyes and hands pushed, his skin's fine detail smoothed).
  `head_paint.py` paints a man with `body` words in `characters.json` whole (six head views, six
  body views; `head.frame` and `bust` set his face's square count), and its bake can keep the
  painter's squares (`bake.squares` false, `flatten`, `view_power`), cut them into cells in his
  body's space (`bake.cells`: 8 mm on his head, 9 below, 2.7 round his eyes), take the painted
  light out of his skin (`bake.skin`) and draw his eyes over the painter's from MediaPipe's
  landmarks (`bake.eyes`). `people.json` `eye_gain` goes into his report (the art session's
  `body_skin` gives his drawn whites that much more light).
  `ShotMatch.model` picks the seated man's body (`tools/screenshots.gd --model=stranger`,
  `character_lab.gd --model=`; set at run time: naming ShotMatch in a `-s` tool script compiles
  the game's scripts before the autoloads exist).
  `tools/tripo_lab.gd --out=DIR [--id= --yaw= --fill= --height=]` loads a Tripo glb at run time
  (GLTFDocument: the folder is unimported), lays `<id>_color.png` over his material where it
  exists, stands him where the painting's man sits in the character lab's light and writes the
  shot view, four orbit views and a contact sheet (`docs/screenshots/tripo/<id>_lab.png`), and
  his head close beside the painting's man's (`<id>_head.png`): the judge before the Blender fit. `tripo.py --dry-run` runs
  the whole client (upload, both tasks, waiting, downloads, the log) against a stand-in Tripo on
  this machine (`tripo_standin.py`: answers as the v2 API, objects to anything the real one would
  refuse) into a scratch folder: no key, no .env, no network; `--balance` checks a real key and
  spends nothing. The workflow runs both before the real call.

- **The Rodin portrait route (the approved look, 2026-10-14): `tools/characters/RECIPE.md`**, the
  whole recipe for a new man (Sean's pictures and the ChatGPT prompt, his `portrait.json` entry
  and `fidelity` settings, the commands, what good looks like, traps, going back to the bookmark branch
  `look/portrait-men-2026-10-14`). `rodin_portrait.py` (paint, build), `style_shape.py` (the
  shape fitted to the portraits, relief), `style_probe.py` / `style_compare.py` (measured against
  the portraits, framed as each), `render_man.sh` (build, renders, sheet).
- **The portrait factory** (`tools/characters/portrait.py`, `docs/briefs/portrait-factory.md`;
  men in `assets/people/portrait.json`): a man's face from four plain pictures projected onto the
  character factory's shared base head (`tools/blender/factory.py`, one UV layout cached as
  `build/portrait/layout.json`). `fit`: MediaPipe's landmarks found once on a render of the plain
  head (`landmark_map`, so each is a point on the mesh) and on his front; his profiles' outlines
  (skin rows only) and ears; MakeHuman's face and ear targets (90-odd signed parameters, the kink
  at 0 smoothed; three build targets, `BUILD`) and each picture's camera (scale, offset, a small
  turn) solved together by scipy least squares (soft L1, `ROBUST_M`: plain squares stalled on stray
  outline rows; restarted while it helps) → `build/portrait/<id>_fit.json` and `_fit.jpg` (the head over each picture).
  `paint`: every texel takes the squarest picture that sees it (depth-tested, `SEAM` feathering
  only; a picture only paints what lands inside its outline), ears only from their own side, each picture's shading fitted to normals and divided
  out, highlights clipped, pores smoothed (`SMOOTH_M`), collar colours under the jaw made skin;
  iris (colour from MediaPipe's iris points), whites, pupil, glint, lid lines and nostrils
  stamped; then squares once, last (`SQUARE_M` 4 mm, `FINE_M` 2 mm round the eyes and mouth,
  medians, a palette per region, each square the nearest of all their colours) → `<id>_head.png`. His hair is a shell (`hull_depth`: the
  visual hull of the four outlines along the normals, scalp/sides/back and moustache only,
  `UNDER_HAT_M` above the hat band) with its own projected texture `<id>_hair.png` on the same
  layout. `build` (`portrait_build.py`, bpy): factory_build's man with these →
  `assets/people/<id>_portrait.glb`. `portrait_sheet.py` makes Sean's sheet (style | plain | game,
  saloon, crops) from `people_lineup.gd --head [--hatless]` and `screenshots.gd --model=`.

### The talking face (tools/faces; brief `docs/briefs/face-rig.md`)

A Rodin man's head given lips that part, a mouth, teeth, tongue, eyelids and 15 expressions as
blend shapes (19: speech, blinks, brows, smiles, eye turns), all from MakeHuman's CC0 data. `mh_units.py`: MakeHuman's 59 face pose units
(`face-poseunits.bvh` on its `default` skeleton, `default_weights.mhw`) posed by plain skinning
about the base mesh's own joints → `build/faces/mh_units.npz`. `talking_face.py --man= --out=`:
MediaPipe's landmarks on both faces, a thin-plate warp, the skin pulled onto his (moustache and
brows come along; not near the eyes, `EYE_FADE`), his face cut out and MakeHuman's stitched in,
his paint copied texel by texel (lids from outside his painted eye), teeth set back behind his
lips; `EXPRESSIONS` (units and amounts) → `assets/people/<out>.glb` (one head mesh, sparse
morph targets), `<out>_head.png` (his + the face's), `<out>.json` (`facerig`, `textures_from`).
The patch's outer edge is pinned onto his skin (2026-10-23, `docs/briefs/face-seam.md`: unpinned
it sat up to 27 mm off and the stitch stood as a step); the run prints and `facerig.patch` keeps
`edge_unpinned_mm` and `edge_mm_max`. `hole_count.py DIR --map=OUT`: background showing through
inside him on the face lab's frames, with magenta maps (hat brims and hair gaps count too).
In the game the shapes ride `PeopleBodies._load` → `BodyMesh.split_pieces` onto `Head_head`.
`face_lab.gd` (via `lab_run.sh`): him as the game builds him; `--mode=sheet` each expression,
`--mode=take` a take frame by frame; `face_sheet.py` the sheet. `arkit_take.py`: a Live Link
Face CSV (+ .mov's sound, lined up by its timecode), his resting face taken off (`neutral`: the
quiet before he speaks) → `take.json` by `MAP` (52 → 20).
`take_video.sh`: close and game-size side by side, with sound (and the performer's .mov if given). `synth_take.py`: a stand-in take
spoken by espeak-ng (for testing without one). What Sean records: `docs/FACE_TAKES.md`. `readability.py`: how much of his face each
expression changes at 1080p, 2 m (the lab holds him still for the sheet; `rest2` checks it).
Gaze: `src/bodies/face_gaze.gd` (`FaceGaze`, a child of his HumanBody: a target node or point;
his look shapes carry the first `eye_range` degrees measured in his head's frame as it is, so the
eyes lead and hold while `pose_offsets[&"head"]` (x up, y to his left) catches up; blinks, small
flicks) with its numbers in `config/gaze.tres` (`GazeTuning`). Proved by `face_lab.gd --mode=gaze`
(a marker on `GAZE_PATH`; `--check` prints the head's turn) and `gaze_video.sh`.
Alive (2026-10-22): `src/bodies/face_life.gd` (`FaceLife`; HumanBody adds one to a man whose report
has `facerig`, `face_life` off for the face lab's sheets) owns his FaceGaze and picks its target:
his brain's man when fighting, a sound he started at, else whom his Senses see (near, the player,
moving, new; boredom, glances off), else a wander ahead; and sets brows_up (a start, fear),
brows_down/squint/scowl (`felt_pain`, no wince on the hit), a squint aiming, lids out cold and part
shut dead (FaceGaze's `lids`, `blink_rate`, `head`, `blink()`). Numbers in `config/face_life.tres`
(`FaceLifeTuning`); rests past `near_camera`; `FaceLife.enabled` off in `screenshots.gd` (the
goldens' faces at rest; `--face-life` on). `face_lab.gd --mode=life`: `LIFE_BEATS`, a stand-in
brain, real Senses. `neck_seam.py` (run by `talking_face.py`): the face's stitch bound alike on both
sides (the face's copy took head 1.0, his head's some neck: the jaw tore as his head turned), and a
talking head drawn double-sided (slivers in the stitch turn edge-on).
Life, #2127 step 4 (2026-12-22): a blink shuts faster than it opens (`FaceGaze.blink_shape`; `blink_shut`,
`blink_held`, now and then a second, `blink_double`); on a face within `dart_near` his eyes go eye to eye
to mouth (`dart_spot`, `on_face` and `face_talking` set by FaceLife; `dart_*`). Whoever starts a line
within `talker_range` draws his eyes, seen or only heard, harder the nearer (`FaceLife._hears` on
`Events.spoke`/`overheard`, `talking(who)`; `talker_*`, `talker_turn_range`, `talker_aside`, `listening_glance`,
`speaking_glance`). His breath: his head lifts with his chest
(`HumanBody.breath_now`, `FaceGaze.breath`, `breath_head`) and, breathing hard, his mouth parts
(`FaceSpeech.rest_part`, `breath_jaw`, `breath_lips`: only on a face with the mouth's shapes; T1 has the six
eye shapes alone). Filmed at the valley's bar by the dev bridge: `tools/characters/face_lab/life_film.txt`
(`gpu_render.py film`). Headless, `render_frame.gd --views=talk_bar --film=DIR` prints where he looks as you talk,
a man at his side, you again (no pictures; the film guard refuses a lab script's frames).
Talking (2026-10-22, brief `docs/briefs/talking.md`): `src/bodies/face_speech.gd` (`FaceSpeech`,
HumanBody adds one beside FaceLife) says his `Events.spoke` lines with the mouth shapes (jaw_open,
aa, lips_apart, ee, oo, fv, mbp; FaceLife and FaceGaze own the rest): `plan()` letters → sounds
(`_letters`/`_vowel` rules, `WORDS` for the worst-spelled, no-vowel groans and chokes) → classes
(`VISEMES`: weights, pull, reach, length) timed at ~155 wpm with stress, pauses at punctuation,
"!" bigger, "..." smaller; `_blend` the dominance blend (Cohen and Massaro); a nod on each phrase's
last stressed word through `FaceGaze.nod`. A recording: `say(text, {"audio": wav})` / `"loudness"`
(`loudness()`, `fit()`: the plan warped onto the voiced stretches, the mouth opened by loudness) or
`{"phonemes": [[s, e, "AH1"]]}` (`plan_phonemes`, ARPAbet). `subtitle_seconds()` is how long
PlayerWounds shows a line. Numbers: `config/speech.tres` (`SpeechTuning`). Prof timer `faces`
(People). `mask_jaw.py` (run by `bandana.py`): the mask gets the seven shapes (the skin's motion
where it lies on him, settled between, and a puff of breath over his mouth). Tools: `speech_dump.gd`
+ `speech_check.py` (the rules against espeak-ng), `speech_bench.gd` (cost), `talk_audio.py` (an
espeak-ng stand-in recording and its phonemes), `face_lab.gd --mode=talk` + `talk_video.sh` (the film).
Lines with the face and body (#1316): `src/people/delivery.gd` (`Delivery`: the tags calm, angry, laughing,
mocking, scared, sly, sad, low, proud, pleading; a script note read as one, `tag_of_note`; the `*` beat mark,
`strip_beat`; `remember`/`of`: a line said, under its final text) and `config/delivery.json` (each tag's `face`,
`beat` stress/end/start, `gestures` by posture, `with`, `listen` to/others; the gestures as `keys` about the beat
or the line, `osc`, `hand`, `look`, `walk`: joint turns only, stopped when his posture changes; `recorded`: the MotionClip slot, docs/MOCAP.md Batch 3b).
TownScript gives a line's `tag` (town.json, written by `tools/delivery_tags.py`) to `Delivery` as it's picked.
`src/bodies/line_gesture.gd` (`LineGesture`, on every HumanBody; a ticker only while it plays): on his
Events.spoke/overheard the tag's face (`FaceLife.set_tone`: smile, smile_l/r added to FaceLife's shapes; other
names are the MetaHuman's hook, set where his mesh has them) and gestures in `HumanBody.gesture_offsets` (added
over pose_offsets and the chores', never instead), the beat from FaceSpeech's plan (`words` times, `nods`); a
busy hand (`HumanBody.hand_busy`: a reach this tick, the gun, a wound, a clip, the poses with arms) is left be
(the other hand, mirrored, or head and body); walking (`gait`) head and face only; the listeners (an exchange's
cast, else men within `listen_m`) `hear` it a beat later; a `steady` man neither answers nor is scared. Off:
`LineGesture.enabled` (screenshots.gd with FaceLife's). Tests `tests/test_line_gesture.gd`; bench and the
before/after sheet `experiments/line_gestures/` (README).

A whole dressed man (the two tests, 2026-10-19): `fit_tripo.py` with people.json `"bare": true`
fits a hatless whole man at his true height (`bare_shares`, hips `HIP_OVER_CROTCH` over his
crotch, arms and legs by his shape `limb_sides`, weights smoothed across the limb seams
`smooth_seams`); `whole_man.py` puts the approved game head (`heads/<head>_mesh.npz`) on him at his
collar and his own hat as three pieces (`heads/<head>_hat.npz`). `works_check.gd`: the pose check,
a ragdoll fall, the hat shot off, a wound, and every triangle's stretch (`--ref=` another man's
`works.json`, judged by sheet area; `--share=` the shoulder helpers). `arm_dump.gd` +
`arm_measure.py`: a man's skin, weights and bone moves in each pose, and his raised upper arm's
width kept (`arm_poses.gd --share=` the pictures; `docs/style_test/raised-arms-2026-10-26/`).
`men_bench.gd`: perf_bench's calm street with N copies of
one man. `two_tests_renders.sh` / `two_tests_sheet.py`: the sheet's renders and layout.
