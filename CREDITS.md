# Credits

Everything used under a licence (code, models, sounds, fonts, data) is credited here. Each session
adds its own lines.

## People (the characters session)

- **MakeHuman** base mesh and targets, v1.2.0 (makehumancommunity/makehuman): CC0. Fetched by
  `tools/blender/fetch_makehuman.py` into `build/`; the men in `assets/people/` are made from them.
  Also its face pose units, default skeleton and weights (`poseunits/`, `rigs/`; CC0, fetched by
  `tools/faces/mh_units.py --fetch`): the talking men's mouths, lids and expressions.
- **MediaPipe Face Landmarker** (Google, `face_landmarker.task`): Apache-2.0. Fetched into
  `build/mediapipe/` at run time and used by the tools only (the portrait factory's fit,
  `tools/paint/align.py`); not in the repo or the game.
- **Blender** (`bpy` 5.0.1): GPL, a tool run headless; nothing of it ships.
- **Mantaflow** (Apache-2.0, inside Blender's `bpy` 5.3.1): the fire simulation the flame
  flipbooks are baked from (`tools/blender/fire/`; **OpenCV**, Apache-2.0, finds their motion); only its output, our sheets in
  `assets/textures/fire/`, is in the game.
- **NumPy** (BSD-3), **SciPy** (BSD-3), **Pillow** (MIT-CMU), **scikit-image** (BSD-3): Python libraries the tools use.
- The portrait factory's reference pictures (`docs/concept/style/factory/`): made by Sean in ChatGPT.
- **Hyper3D Rodin** Gen-2.5 (Deemos), through **fal.ai**: paid API generations, output owned by the
  customer with commercial use allowed (as understood; the terms pages couldn't be opened from the
  workspace, shipped on that basis with Sean's OK, 2026-10-21). The meshes and paint of
  `bold_cowboy_s0`, `old_rancher_s1`, `young_drifter_s1`, `hothead_lyle_s1`, `barkeep_s1`, `widow_s1` and
  `sean_s2`, `doctor_s1`, `colter_rider_s1` (and the earlier Rodin men); the horse's shape and paint
  (`assets/creatures/horse/`, 2026-10-24: from Sean's pictures and views drawn from them by Nano
  Banana Pro in the Character Studio, Sean's OK, the game's #340); the saloon's deer head
  (`assets/props/models/deer_head*`, 2026-10-24) and the steer skull (`steer_skull*`, from pictures drawn by
  OpenAI's GPT-5.4 image model through OpenRouter, output owned by the customer). The train's engine and tender paint
  (`assets/train/*_paint.png`, `experiments/train_lab/paint/real_dirty.png`, 2026-11-02: Nano Banana
  Pro, Google's Gemini 3 Pro Image through OpenRouter, repainting the game's own clay layout in the
  Character Studio, Sean's OK, the game's #569/#577), baked onto the models by our own code.
- `bold_cowboy_s0`, `old_rancher_s1`, `young_drifter_s1`, `hothead_lyle_s1`: made by the Character Studio
  (Kokanee25/saltcreek-characters) from pictures by Sean (ChatGPT) and views drawn from them by
  Google's Gemini 3 Pro Image (through OpenRouter); fitted, rigged and written by the Studio's code.
- `barkeep_s1`, `widow_s1`, `sean_s2`, `doctor_s1`, `colter_rider_s1`: made by the Character Studio the same way, their pictures by Sean
  (ChatGPT) or OpenAI's GPT-5.4 Image 2 (through OpenRouter), `sean_s2` from Sean's own photo.

## Materials (the art session)

- **Scanned woods for the material library** (#701; `assets/textures/scans/<id>/`, fetched on GitHub
  by `.github/workflows/scans.yml`, cut to 2048 albedo / 1024 normal / 512 roughness JPEGs): CC0 1.0,
  no credit asked; credited all the same.
  - **Poly Haven** (polyhaven.com, CC0): `black_walnut_veneer_02` (https://polyhaven.com/a/black_walnut_veneer_02), `oak_veneer_01` (https://polyhaven.com/a/oak_veneer_01), `red_oak_veneer` (https://polyhaven.com/a/red_oak_veneer), `sapele_veneer` (https://polyhaven.com/a/sapele_veneer), `rock_surface` (https://polyhaven.com/a/rock_surface), `painted_plaster_wall` (https://polyhaven.com/a/painted_plaster_wall); the stone and lime (#928): `stone_wall` (https://polyhaven.com/a/stone_wall), `old_stone_wall` (https://polyhaven.com/a/old_stone_wall), `white_rough_plaster` (https://polyhaven.com/a/white_rough_plaster), `plaster_stone_wall_02` (https://polyhaven.com/a/plaster_stone_wall_02), with their height maps.
  - **ambientCG** (ambientcg.com, by Lennart Demes, CC0): `Wood009` (https://ambientcg.com/view?id=Wood009), `Wood014` (https://ambientcg.com/view?id=Wood014), `Wood015` (https://ambientcg.com/view?id=Wood015), `Wood047` (https://ambientcg.com/view?id=Wood047), `Wood048` (https://ambientcg.com/view?id=Wood048), `Wood050` (https://ambientcg.com/view?id=Wood050), `Wood051` (https://ambientcg.com/view?id=Wood051), `Wood058` (https://ambientcg.com/view?id=Wood058), `Wood059` (https://ambientcg.com/view?id=Wood059), `Wood061` (https://ambientcg.com/view?id=Wood061), `Wood062` (https://ambientcg.com/view?id=Wood062), `Wood063` (https://ambientcg.com/view?id=Wood063), `Wood081` (https://ambientcg.com/view?id=Wood081), `Wood086` (https://ambientcg.com/view?id=Wood086), `Wood087` (https://ambientcg.com/view?id=Wood087); for the stone and lime (#860, #857): `Rock023`, `Rock030`, `Rock035`, `Plaster001`, `Plaster003`, `PaintedPlaster017` (https://ambientcg.com/view?id=<id>).
- **The valley's ground and scatter** (#891; fetched on GitHub by `.github/workflows/scans.yml`): CC0 1.0
  from **Poly Haven** (polyhaven.com), no credit asked; credited all the same.
  - Ground textures (`assets/textures/scans/<id>/`): `dirt` (https://polyhaven.com/a/dirt), `dry_ground_rocks` (https://polyhaven.com/a/dry_ground_rocks), `withered_grass` (https://polyhaven.com/a/withered_grass), `rocky_trail` (https://polyhaven.com/a/rocky_trail), `mud_cracked_dry_riverbed_002` (https://polyhaven.com/a/mud_cracked_dry_riverbed_002), `cliff_side` (https://polyhaven.com/a/cliff_side).
  - The wear atlas (`assets/textures/wear/wear_atlas.png`, #964) is derived by `tools/textures/wear_atlas.py` from `dirt`, `dry_ground_rocks`, `mud_cracked_dry_riverbed_002` (above) and `white_rough_plaster` (https://polyhaven.com/a/white_rough_plaster), all CC0.
  - Models (`assets/props/scans/<id>/`, glTF at 1k, cut to two levels by `tools/textures/scatter_meshes.gd`): `namaqualand_boulder_03`, `namaqualand_boulder_05`, `rock_07`, `namaqualand_rocks_01`, `namaqualand_stones_01`, `grass_medium_02`, `wild_rooibos_bush`, `dead_tree_trunk_02` (each at https://polyhaven.com/a/<id>; their authors in each `meta.json`).

- **The look bible** (#1746; `docs/concept/look-bible/`, reference only, not in the game): thirteen
  pictures from Wikimedia Commons, all public domain: paintings by Frederic Remington (1861-1909),
  Charles M. Russell (1864-1926) and Albert Bierstadt (1830-1902); survey photographs by Timothy H.
  O'Sullivan, William Henry Jackson and Carleton E. Watkins (1865-1873); an 1880s Trinidad, Colorado
  saloon photograph; a c.1880 tintype (Museum of Photographic Arts, no known copyright restrictions).
  Six daylight photographs from the Library of Congress (#2301; no known restrictions on publication): Creede in
  1892; Kodachromes by Andreas Feininger, John Collier, Jr. and Russell Lee for the US government (1940-1943); two by
  Carol M. Highsmith (2015, Gates Frontiers Fund Colorado Collection within the Carol M. Highsmith Archive).
  Each file's source page and licence are in that folder's README.md and `refs.json`.

## Prop references (the prop lab)

- **Period references for the doctor's props** (#788; `experiments/prop_lab/refs/doctor/`, reference
  only, not in the game): ten photographs and engravings from Wikimedia Commons under public domain,
  CC BY 2.0, CC BY 4.0 (Wellcome Collection, Auckland Museum) and CC BY-SA 3.0/4.0, each file's author,
  source page and licence in that folder's README.md. One (the 1880 Stohlmann, Pfarre & Co.
  catalogue engraving) is tagged "no known copyright restrictions": a US book of 1880, public domain
  by age. Batch D2's (#805, the same folder, its README's rows): ten more from Wikimedia Commons
  (bottles, a Wedgwood mortar, cased and hand balances, a Wooton desk, a doctor's office, chairs) under
  public domain, CC0 (the Met, MAK), CC BY 4.0 (Wellcome Collection) and CC BY-SA 2.0/4.0. Batch D3's
  (#819): one more, a leather doctor's bag (Wellcome Collection, CC BY 4.0). The books' spines (#819,
  `assets/props/models/medical_books_albedo.png`) are set in Liberation Serif as the bottles' labels.

- **Liberation Serif** (Red Hat; SIL Open Font License 1.1), as installed with the workspace's fonts:
  the medicine bottles' printed labels (#805, `tools/blender/props/doctor_d2.py`) are set in it and
  saved as a picture (`assets/props/models/medicine_labels_albedo.png`); the font itself isn't in this
  repo or the game. The booze labels and cask stencils (#1222, `tools/blender/props/booze.py`,
  `assets/props/models/booze_labels_albedo.png`) are set the same way in Liberation Serif and Liberation Sans
  (SIL OFL 1.1) and **GNU FreeSerif** Bold Italic (GNU FreeFont, GPL v3 with the font exception), saved as a
  picture; no font file is in the repo or the game.

- **ChatGPT's saloon chair and card table** (#1940, the in-game test; not in the game): made by ChatGPT,
  2026-12, for Sean (the Character Studio's `inputs/chatgpt_furniture_2026-12-14/`). The chair v2
  (`assets/props/models/saloon_chair_v2*`, `assets/props/kit/saloon_chair_v2.json`) and the square card
  table v3, variant 04, on its 2K pine atlas (`saloon_table_v3_04.glb`, `saloon_table_v3_*.png`,
  `assets/props/kit/saloon_table_v3.json`). Their READMEs: all meshes, maps and previews original to the
  work, no external art, no third-party asset licence. Its revision after the fix note, the oiled set
  (chair v3, table v4, variant 04; `saloon_chair_v3*`, `saloon_table_v4*` and their kit files), made by
  ChatGPT, 2026-12, from the same original work (the Studio's `Props/Furniture/OiledSet/`).
- **ChatGPT's barber & bathhouse props** (#2047): made by ChatGPT, 2026-12-18, for Sean, from the barber's
  plan (Western branch `art/barber-bathhouse-1882`, commit 277e51d6): the pole, cold-water tank, tub, heater,
  price card, four framed pictures (the prints' pictures made with OpenAI's image generation; made-up
  scenes, no brands), razor, hone, shaving mug, strop and The Lark clock (`assets/props/models/<id>*`,
  `assets/props/kit/<id>.json`). Their READMEs (`experiments/prop_lab/barber_bathhouse/<prop>/README.md`):
  all geometry and maps original to the work, no external models, photographs, textures or fonts; period
  catalogues (Kochs 1884, 1888, public domain) and museum records used for facts only. Their fix batch
  (#2055; Western branch `chatgpt/barber-fix-1`, commit a62914c9): the barber chair, dressing case, mug case
  and washstand, made by ChatGPT, 2026-12-18, on the same terms (the chair's size from the Smithsonian's record
  1981.0740.07, facts only).
- **ChatGPT's hotel extras** (#2178): made by ChatGPT, 2026-12, for Sean (Western branches `chatgpt/hotel-day11` to
  `chatgpt/hotel-day61` and `chatgpt/hotel-day51-scandal`, and the second makings on `chatgpt/hotel-fix-<id>`): the 51 props of `experiments/prop_lab/hotel_extras/README.md` and the 173
  of its `days_30_61.md` ("What came in", "The fixes") (`assets/props/models/<id>*`,
  `assets/props/kit/<id>.json`). Their READMEs on those branches: all geometry, decoration and maps original to the work, no
  third-party files, no source pictures or fonts embedded; period catalogues and museum and dealers' records used for facts only
  (each prop's are in `docs/briefs/buildings/hotel-plan.md`). The parlour mantel's iron summer front is ours.

## Motion (the gameplay session)

- **CMU Graphics Lab Motion Capture Database** (mocap.cs.cmu.edu): "free for use in research and
  commercial projects worldwide". The data used in this project was obtained from
  mocap.cs.cmu.edu; the database was created with funding from NSF EIA-0196217. In B. Hahne's 2010
  BVH conversion (cgspeed.com; no further restrictions), fetched by
  `experiments/mocap_walk/fetch.sh` into `build/cmu/`. The walk (35_01) and run (35_17) are
  retargeted onto our rig in `assets/animations/cmu_gait/` (made by `experiments/mocap_walk/`, an experiment, off by default). Since #539 also the library clips in `assets/animations/library/` (a walk, a run, walking
  backwards and sideways, a creeping walk, standing: which take each is in its `manifest.json`),
  by `tools/blender/library_motion.py`, fetched by `tools/blender/fetch_library.sh`.
- **Uthana text-to-motion** (`uthana/text-to-motion-diffusion-v2`, run on Replicate under its
  terms by the Studio, 2026-10-24): the card cheat's four clips in `assets/animations/` (a walk,
  a kick, a draw, standing over a man) were generated from text for this project and retargeted
  onto our rig by `tools/blender/retarget_motion.py`; the generated takes are kept in the Studio
  (`motions/card_cheat/`). Since #539 also the gun moves (a walk and a run with the revolver in
  hand, an aim stance, a reload, a stagger; the Studio's `motions/gun_moves/`, $7.50), in
  `assets/animations/library/` by `tools/blender/library_motion.py`.
- **NVIDIA Kimodo** (trial, #1087; no clip in the game yet): text-to-motion with the
  `Kimodo-SOMA-RP-v1.2` weights under the NVIDIA Open Model License (2025-10-24), which makes the
  model "commercially usable" and says "NVIDIA claims no ownership rights in outputs"; its code is
  Apache-2.0. A clip it makes may ship in the game, credited here as generated (never as captured
  from a person). The weights are never shipped (if they ever were: the licence and the Notice
  "Licensed by NVIDIA Corporation under the NVIDIA Open Model License"). Its prompt reader is
  LLM2Vec on Meta Llama 3 (Meta Llama 3 Community License): Built with Meta Llama 3. The Studio's
  `ledgers/licences.md` has the clauses.
- **Quaternius, Universal Animation Library** (UAL1, the free Standard set; quaternius.com): CC0
  1.0. **Kay Lousberg, KayKit Character Animations 1.1** (Rig_Medium; www.kaylousberg.com): CC0
  1.0. Retargeted onto our rig by `tools/blender/library_motion.py` (issue #529) into
  `assets/animations/library/` (which clip from which pack: its `manifest.json`); the packs
  themselves are fetched into `build/` by `tools/blender/fetch_library.sh` (from GitHub mirrors of
  the itch.io downloads, J-Ponzo/gltf-universal-animation-library and
  GeorgeQLe/assets-kaykit-3d-characters, each with the pack's CC0 licence text) and not kept here.

## ChatGPT's systems on try (the gameplay session, #2091)

Under `src/try/`, each behind a `Try` switch, off unless asked for. Made by ChatGPT for Sean in the private
Character Studio's labs, handed over on its branches and ported by Claude (never merged from them):

- **The Colt's reload hand-over** (`src/try/fps/try_reload.gd`): ChatGPT's "Reload 01" presentation layer
  (`experiment/gun-fighter-handoff`, `experiments/gun_fighter/source/Reload01/animation/Reload01.gd`).
- **The first-person view** (`src/try/fps/`), made by ChatGPT: its playable first-person project
  (`chatgpt/fps-1`): the hands' rig reader (`try_rig.gd`, from `held_hand.gd`), their cloth
  (`rig_cloth.gdshader`), the thumb's return, the reshaped thumb and the sleeve's folds (`gesture.gd`,
  `thumb_skin.gd`, `sleeve.gdshader`). Its hand and arm files are Sean's MetaHuman, kept in the Studio.
- **The bruise that ages** (`src/try/gore/try_gore.gd`): ChatGPT's Gore 08 ramp and colours
  (`experiment/gore10-wipe`: `Gore08/lab/orbit.gd`, `Gore08/tint.txt`); Sean's, all rights reserved.
- **The door kick** (`src/try/doorkick/`, `src/try/try_door_kick.gd`): ChatGPT's "Door Kick 08"
  (`experiment/door-kick`, `DoorKick/DoorKick08/`: boards, sunlight and its shader, timber, weathering,
  plant, contact, and the stage's numbers), all code, no assets.
- **The walks and runs** (`assets/animations/try_gaits/`, converted by `tools/try/convert_gaits.py`):
  ChatGPT's five NPC walks and five jogs and runs (`chatgpt/active-ragdoll-falls`,
  `experiments/chatgpt/active_ragdoll/walks/` and `locomotion/`), generated with NVIDIA
  Kimodo-SOMA-RP-v1.2 and retargeted by ChatGPT. Licensed by NVIDIA Corporation under the NVIDIA Open
  Model License (only the retargeted joint rotations are here; no model, weights or generator).
- **The brawl** (`src/try/brawl/`): made by ChatGPT for Sean (`experiment/brawling`, `BRAWLING.md` and
  `Brawling/project/`: occidental08, stair08, window08, corner08 and rush07; the grip chain `experiment/grip32-handoff`
  to `grip38-chain`): its rules, timings and numbers (the punch, the lapels' grab, the hold's contest, the drive, the
  pin, the place's speeds), ported onto the game's player, arms and HumanBody by Claude; no code or clip copied.
  The jaw punch's reaction (`react.gd`) takes only the peak angles of ChatGPT's BRW-10 target
  (`chatgpt/active-ragdoll-falls`), generated with NVIDIA Kimodo-SOMA-RP-v1.2: licensed by NVIDIA Corporation
  under the NVIDIA Open Model License (no motion data, model or weights here).

## Sounds (the gameplay session)

The train's recorded sounds (train sound 2, #586): cut from these Wikimedia Commons recordings
by `experiments/train_lab/recordings.py` (which part of which file each sound is: its
`recordings.json`) into `assets/audio/train/`; trimmed, filtered and set in level, otherwise
unchanged. The brakes' squeal and grind are still synthesised (`src/audio/train_synth.gd`).

- **"South Australian Railways Garratt 406 starts off"** by SCHolar44, CC0 1.0
  (https://commons.wikimedia.org/wiki/File:South_Australian_Railways_Garratt_406_starts_off.ogg):
  the long and mid exhaust beats, rolling, the engine standing.
- **"Train sounds from Iowa"** by Glaneur de sons, CC BY 3.0
  (https://creativecommons.org/licenses/by/3.0;
  https://commons.wikimedia.org/wiki/File:Train_sounds_from_Iowa_-_Glaneur_de_sons.ogg): the
  chime whistle, the bell, the rail joints, the couplers.
- **"Steam locomotive S06-018, steam release"** by Work With Sounds / Technical Museum of Slovenia,
  CC BY 4.0 (https://creativecommons.org/licenses/by/4.0;
  https://commons.wikimedia.org/wiki/File:WWS_SteamlocomotiveS06-018Steamrelease.ogg): the
  cylinder cocks and the safety valve.

- The dynamite's recorded layers (issue #596; `assets/audio/blast/`, `BlastSounds`): only
  Freesound sounds under **Creative Commons 0**, fetched through Freesound's API by
  `tools/sounds/fetch.py` (each file's id, title, author and page in `assets/audio/blast/sets.json`;
  listed here as they come in, though CC0 asks for no credit). The Sonniss GDC bundles are not
  used while this repo is public: their licence forbids publishing the files as sound effects.
  Freesound's API terms (https://freesound.org/help/tos_api/, read 2026-11-03): the API only, no
  scraping; the fetched pool is an intermediate copy, kept encrypted and deleted once the sets are
  chosen; only the files the game uses are in this repo, under their own CC0.

The dynamite's recordings (#596), Freesound, cut by `experiments/train_lab/recordings.py
--manifest=experiments/sound_lab/blast_recordings.json` (trimmed, filtered, levelled):

- **m-150-020927-24-bit** by boilingsand, CC0 (https://freesound.org/s/49711/): downloaded by hand by Sean from Freesound's CC0-only search (#599). Cut into `assets/audio/blast/s1/crack`.
- **dynamite explosion in the mountain** by felixblume, CC0 (https://freesound.org/s/251401/): downloaded by hand by Sean from Freesound's CC0-only search (#599). Cut into `assets/audio/blast/s1/boom`, `s1/sub`, `s1/roll`.


The fiddler's sound experiment (#790, the sound lab; `experiments/sound_lab/fiddle/`); nothing
of it is in the game yet:

- **VSCO 2 Community Edition** by Versilian Studios (Sam Gossner; the solo violin "LLVln" set),
  CC0 1.0 (https://github.com/sgossner/VSCO-2-CE, commit 4403009; its Readme asks for a credit
  and that the samples aren't sold as they are). The solo violin's sustains (`Arco Vib`) and short
  strokes (`spic`), fetched into `build/` by `experiments/sound_lab/fiddle/fetch.sh`; render A and
  the hybrid C are made from them.
  For the travelling band's cornet and drums (#822): its trumpet (`Brass/Trumpet/sus`, `stac`), bass
  drum (`BDrumNewhit`) and snare (`Snare2-*`), the same way; `band_samples.py`'s render A, the
  listening set's real instruments (nothing of them ships).
- **"Sallie Gooden"** played by A. C. "Eck" Robertson, recorded for Victor in 1922 (Victor 18956),
  public domain in the US (a sound recording published before 1923: its federal protection under
  the Music Modernization Act ended on 1 January 2022; the tune is traditional). From the Internet
  Archive (https://archive.org/details/ACEckRobertsonSallieGoodenVictor18956). The experiment's
  reference only, to compare against: a 20 s excerpt in its results, not in the game.
- The room's crowd under the fiddle heard from outside: the cinematic's generated take
  `sfx_room.mp3` (ElevenLabs sound effects v2 through fal, 2026-10-26; branch `claude/cinematic-saloon`),
  cut into a steady bed by `experiments/sound_lab/fiddle/crowd_bed.py`; a lab stand-in, not in the game.
- **"The Soldier's Joy"**, traditional, as printed in O'Neill's *Music of Ireland* (1903), No. 1642,
  public domain; the ABC transcription from music21's corpus (`oneills1850`; music21 is BSD-3).
- **"Arkansas Traveller"**, traditional, as printed in *Ryan's Mammoth Collection* (1883), public domain;
  the ABC transcription from music21's corpus (`ryansMammoth`), turned into note data by
  `experiments/sound_lab/fiddle/abc_tune.py`.
- **"Devil's Dream"** and **"Turkey in the Straw"** (printed as "Old Zip Coon"), traditional, as printed in
  *Ryan's Mammoth Collection* (1883), public domain; ABC from music21's corpus (`ryansMammoth`).
- **"Oh! Susanna"** (Stephen Foster, 1848), **"Buffalo Gals"** (1844), **"Sailor's Hornpipe"** (the College
  Hornpipe, 18th century) and **"Red River Valley"** (1870s-1890s): public-domain melodies, written out
  for Salt Creek in `experiments/sound_lab/fiddle/tunes/` (our own ABC; the notes of the first three
  checked against the Nottingham Music Database's versions, GPL, which aren't copied or shipped).
- **"Cotton-Eyed Joe"**, traditional (before 1861), public domain: written out for Salt Creek in
  `experiments/sound_lab/fiddle/tunes/` (our own ABC; its notes checked against The Session's setting,
  which isn't copied or shipped).
- **"The Yellow Rose of Texas"** (Firth, Pond & Co., 1858), public domain: written out for Salt Creek in
  `experiments/sound_lab/fiddle/tunes/` (our own ABC; its notes checked against The Session's settings,
  which aren't copied or shipped).

## Fonts (the gameplay session)

- **Cedarville Cursive** (Kimberly Geswein, 2010; SIL Open Font License 1.1, `assets/fonts/OFL-CedarvilleCursive.txt`):
  Harlan's pencil hand in his notebook (#1886, `src/player/notebook_page.gd`). From the google/fonts repository.
- **IM Fell English** and **IM Fell English SC** (Igino Marini, 2010; SIL Open Font License 1.1,
  `assets/fonts/OFL-IMFellEnglish.txt`): the notebook's printed matter (its "Memoranda" heads and the gilt on its board).
