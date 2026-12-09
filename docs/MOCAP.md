# Motion capture guide

Sean records motions on his iPhone; Claude turns them into game animations. This file is the shot
list, the recording rules and the pipeline. See DESIGN.md §7 ("Bodies in motion") for how recorded
animation hands over to the active ragdoll.

## Tools

- **Move One** (Move AI) — iPhone app, single-camera markerless capture.
- **Rokoko Vision** — browser-based: upload a phone video, download the animation (free tier).
- **GEM-X** (NVIDIA, open) — phone video to motion on the Studio's CPU runner, free; see "Video to motion".
- Faces (later): the iPhone's Face ID camera with a face-capture app for talking characters.
- Prices and features change; check the current ones.

## Recording rules

- Phone on a tripod or propped up (never handheld), **whole body in frame**, good light, plain
  background, fitted clothes.
- **One action per clip**, a few seconds each; **2–3 takes** of each, keep the best.
- Walk, run, crouch-run and crawl: keep going in a straight line for several steps so there's a clean
  loop in the middle.
- **Props:** a toy or replica gun **weighted close to the real thing** (Colt single action ≈ 2.5 lb,
  lever-action rifle 7–9 lb) — a light toy makes motion look light. A blue training gun works. Never a
  real firearm. Film indoors or somewhere private.
- **Don't record recoil** — it's procedural (DESIGN.md "Recoil"). Record the stance and the settle
  between shots with a mimed kick; only the posture is used.
- **Falls and "getting shot":** onto a mattress. Deaths aren't recorded at all — the ragdoll does those.
- **Your own recordings are fine to commit** (the repo is public). **Mixamo downloads are not** —
  their licence doesn't allow redistributing the files; use them only if the repo goes private.
- Fingers are the weakest part of phone capture; hand poses (grip, cocking, bandaging) are finished in
  code.
- **Adults play adults** (children move differently — bouncier gait, different balance — and it shows
  on adult characters). **Sean's kids play the town's children.**

## Naming and where files go

- Name: `<action>_<variant>_<take>`, e.g. `gut_shot_stagger_front_01.fbx`, `walk_normal_02.fbx`.
- Put raw exports in `assets/mocap/raw/`. Keep the best take per action; delete the rest before
  committing (FBX files are large).
- Pipeline (Claude): raw FBX (or a generated glTF: Uthana's text-to-motion through the Studio,
  `motions/`) → `tools/blender/retarget_motion.py` (headless Blender; the glTF read by
  `gltf_motion.py`) retargets to the game's 17 segments, trims, holds the planted foot, marks a
  strike → `assets/animations/<name>.json` (what `HumanBody.play_clip` plays, `MotionClip`) and
  `<name>.glb` (our rig, for the record) → the game. Which take became which clip and why:
  `assets/animations/README.md` and the retarget's `takes.json`. Loops (walks) are played looped
  and steered by whoever plays them; a clip's turning is in its pelvis, the node never turns with it.
  First used 2026-10-24 for the card cheat (`config/moments/card_cheat.json`).

## Cleaning takes (the mocap week and after; #1413)

**Sean:** put the day's takes (Rokoko Vision or Move One FBX, as exported) in `assets/mocap/raw/<date>/`,
e.g. `assets/mocap/raw/2026-12-14/`, named by the shot list (`knock_door_01.fbx`). Commit them on a
branch (or drop them in the Studio if they're big; nothing paid or licensed goes in this public repo).
That's all: a session does the rest.

**A session:** one command (needs the game's `tools/setup.sh` and the Studio's for Blender's bpy venv):

```sh
tools/mocap/clean_takes.sh assets/mocap/raw/2026-12-14            # every take: retarget, clean, report
tools/mocap/film.sh build/mocap/2026-12-14 [--only=knock_door_01]  # before | after on the game's men, mp4
```

1. **Retarget** (Blender, `tools/mocap/retarget_takes.py`): each take onto our 17 segments as captured
   (`tools/blender/retarget_motion.py`'s bone matching; Rokoko's, Move's, Mixamo's, CMU's, SMPL's and
   Uthana's skeletons are read by name), the still ends trimmed → `build/mocap/<date>/raw/<take>.json`. The foot (#1728):
   the source's ankle-to-toe-joint line slopes down in its rest (Mixamo ~30°, CMU ~13-20°) while our
   foot's line is its level sole, so the source's line is levelled before it's matched (a rest stands
   on flat soles): his heel is down where the capture's is. Its roll about that line (Sean, #1739: CMU's
   rests put the soles 6-27° onto their outside edges) is read from the take where it stands a foot flat
   and taken out (`level_soles_of`; a take that never does, its rig family's: `calibrate_soles.py`;
   `"level_soles": false` in notes keeps the source's).
2. **Clean** (headless Godot, `tools/mocap/mocap_clean.gd`, on the game's own rig, so what it fixes is
   what the game plays): jitter off by a speed-adaptive filter (a still hand smoothed hard, a draw or a
   blow keeps its speed); the feet's contacts found; a **physics filter** (a "flight" too flat for a body
   in the air becomes a step; a stood man whose centre of mass stays outside his feet longer than a
   stumble is moved back over them, never further than the standing legs can follow; seated takes skip
   it); then the **feet locked** (the whole take first settled onto the floor by its standing soles'
   median height; a standing foot's heel or toe held where it went down, its heading held, its sole on
   the floor; the hips lowered where the leg can't reach). **The knees** (Sean, #1683: never a leg worse
   than its capture): the knee keeps the capture's own direction where it's bent, and a nearly straight
   one points over the foot; holding a lock may bend a knee at most 20 degrees past the capture (the
   `knee` dials): past that the hips rise a little, and only then the foot slides. It cleans for the
   man the game's people are (the MetaHuman townsman's own proportions when he's laid in,
   `tools/characters/fetch_private.sh`; `--model=shared` for the shared anatomy) → `assets/animations/mocap/<date>/<take>.json`, which `HumanBody.play_clip`
   plays as `mocap/<date>/<take>`.
3. **Report**: one line a take (slide, under the floor, jitter, snap, off balance; before → after; and
   heels down: each stance's sole within `contact.flat_deg` of flat, along and across, between heel strike and heel rise,
   #1728) and
   `build/mocap/<date>/report.json` (also each take's knees: `knee_extra_bend_deg`, `knee_turned_deg`,
   `knee_let_slide_m`, `floor_raised_m`). It exits 1 if a take still slides over 5 cm, sinks over 1 cm or stands on tiptoe where its capture doesn't:
   look at that take's film.

**A take's own notes** (`notes.json` beside the takes, optional): `{"knock_door_01": {"balance": false}}`
when he leans on something (a wall, the bar: his hands hold him, so the balance filter mustn't); also
`"seated": true`, `"tiptoe": "l"|"r"|true` (a foot the capture truly stands on its toes, #1728), `"cut": [from_s, to_s]` (keep part of a long take), `"trim": 0` (keep its still ends),
`"take": "file.fbx"` (several clips cut from one file), `"rest": "file"` (a file of the same character
for a source without its rest pose), `"strike": "foot_r", "event": "strike:auto"` (a kick's mark),
`"credit"`, `"skip": true`, and `"dials": {...}` to change any of `config/mocap_clean.json` for that take.

**A kick kept low** (Sean, #1739: "a swipe or low kick to the chair legs", not a ninja kick):
`godot --headless -s res://tools/mocap/low_kick.gd -- --clip=FILE.json [--side=r] [--top=0.25]` lowers a
kick's swing (`MocapClean.low_kick`: the ankle's rise scaled to `top`, its timing and line across the
floor kept, the knee opened by the leg's reach) and measures its marks again (strike, reach, height).
Run on `kick_back` (Uthana's swung to 1.1 m): it now strikes the back legs, the boot under the seat.
A recorded kick from the mocap week replaces it; check it the same (`test_a_kick_kept_low`).

Dials: `config/mocap_clean.json`. Test: `tests/test_mocap_clean.gd` (a seeded clip with sliding, sunk,
shaking feet and a fast arm swing comes out locked, on the floor, smooth and as fast; the game plays a
cleaned take with its heels and toes within 3 mm of the clean pass's, #1704). `film.gd --measure`'s slide
counts the standing frames found afresh on the clip, so it can read a centimetre or two over the report's;
the clip's own figure by that rule is printed beside it (the game's should equal it). Then pick the
best take of each move as before (`assets/animations/README.md`) and name it into the game.

## Builds and loads (#1697)

**One recording, men who don't move alike.** `clean_takes.sh` ends by baking every clean take for each body
build (`tools/mocap/bake_builds.gd` -> `mocap_build.gd`, dials `config/body_builds.json`): thin 60 kg, average
75 (the clean take itself), stocky 88, heavy 105. On the cleanup's rig: each foot set out by half the build's
extra thigh girth, the captured side sway widened with his mass and carried toward the standing foot, a
harder landing (a hip dip at each heel strike), double support and starts/stops slowed by his mass (heavier
gait: wider steps, longer double support, Spyropoulos et al. 1991; acceleration as mass^-1/3); then the
cleanup again (feet relocked, floor, balance and heels checked; exit 1 if a build slides, sinks, loses balance or goes on tiptoe).
Written beside the take as `<take>@<build>.json`; numbers per build in `build/mocap/<date>/builds.json`.
A man plays his build's version (`MotionClip.load_clip(name, build)`, his card's `body` word:
`BodyBuilds`, the map written by `python3 tools/mocap/builds_from_cards.py` after the cards change).
Memory: ~57 KB a clip-second a build, loaded only when a man of that build first plays it.
Film: `tools/mocap/builds_film.gd --clean=DIR --out=DIR` (the four side by side, then a live carry).

**Loads, live** (`LoadLean`, `HumanBody.burden`, dials `config/load_lean.json`): `burden.carry(kg, &"front"|
&"shoulder"|&"back"|&"drag")`, `burden.drop()`. He leans so his and the load's centre of mass stay over his feet
(a drag's pull acts as a load ahead), his knees give, his steps shorten and his pace drops by the load over his
build's mass; carrying tires him, and tired and hurt feel heavier. Wired: the outlaws' drag, the townsfolk's
chair carry. A captured carry says its load in its JSON (`"load_kg"`): the layer leans only past that.

## Video to motion: the open models (#1684)

Measured 2026-12-07; the comparison and Sean's pick of route are on #1684's `waiting on Sean` issue.

**Licences** (code, weights and body model each; SMPL and anything trained only for research is out):

| model | verdict |
|---|---|
| **NVIDIA GEM-X** | **usable**: code Apache-2.0, weights NVIDIA Open Model License (outputs ours, commercial use allowed), body model SOMA-X Apache-2.0. Its default person detector is trained on HumanArt (non-commercial data), so we run Megvii's COCO YOLOX-S (Apache-2.0) instead |
| GVHMR, WHAM, TRAM, PromptHMR, 4DHumans, VideoPose3D, MotionBERT | out: SMPL or non-commercial code or weights |
| NVIDIA GENMO | out: NVIDIA non-commercial licence |
| Apple CoMotion | out: research-only weights |
| Meta SAM 3D Body | single images only (no motion over time) |
| MediaPipe Pose | Apache, but its 3D is not world-grounded (no root path, no floor) |
| Rokoko Vision (free tier) | a service: its export terms weren't readable from here; Sean's account decides |

**GEM-X, how it runs:** the Studio's `tools/video_motion/run_gem.py`, on GitHub's CPU runners
(`.github/workflows/video_motion.yml`: put `<name>.mp4` in the Studio's `motions/video/in/` on a
`claude/studio-*` branch; it commits `motions/video/out/<name>/raw.bvh` and `post.bvh` back). It needs no
key and no GPU, and costs nothing beyond the private repo's Actions minutes. It is slow, though: 25–45 minutes a
clip of 4–9 s (most of it the 2D keypoint pass), four clips at once. The BVH is SOMA's skeleton, which
`retarget_motion.py` reads as its "soma" rig, and `clean_takes.sh` takes it like any take. Sean's
videos stay in the Studio (private).

**How it's measured:** `tools/mocap/actor_video.gd` films one of the game's men playing a known
clip as a phone on a tripod would; GEM-X's take of that video is compared with the clip itself
(`tools/mocap/compare_takes.py`: each segment's turn error, again with a steady per-rig offset
taken out, the heading, the root path and the hip height). A rendered man is not Sean in his yard,
so the numbers rank models; they don't promise his takes.

**GEM-X's results** (2026-12-07; its `post.bvh`, our clean pass on the MetaHuman's proportions; the film
and `gemx_compare.json` are in the Studio's `motions/video/films/`):

| take | turn error, mean / p90, each joint's steady offset out | arms / legs / spine | heading off | root path off | standing feet slide, cleaned |
|---|---|---|---|---|---|
| carry | 12.5° / 25.6° | 17° / 9° / 11° | 5° | 0.24 m | 1.16 → 0.02 m |
| deal (seated) | 7.3° / 16.9° | 13° / 3° / 6° | 16° | 0.12 m | 0.37 → 0 m |
| kick | 9.2° / 17.5° | 13° / 9° / 6° | 14° | 0.24 m | 0.87 → 0.01 m |
| knock (stand-in) | 8.7° / 24.4° | 18° / 3° / 4° | 53° | 0.11 m | 0.56 → 1.7 m: its hips drift off planted feet, which the lock can't hold |

Without the steady offset taken out every take is 24-29° off. Part of that offset repeats from take
to take (the left upper arm's twist ~45-55° in three of four, the neck ~25°: SOMA's rest against the game's, a one-off calibration
before the week); part doesn't (the head's pitch, the forearm's twist: the model's own steady error).
**The rig's calibration** (#1704): `tools/mocap/calibrate_rig.py` finds each segment's steady turn in
the pelvis's frame per take and keeps a segment only if calibrating it from the other takes lowers the
held-out take's error: the neck, head, both upper arms and both hands (the legs' and forearms' turns
differ take to take: the model's). Written to `config/mocap_rig_calibration.json` (`soma`: GEM-X and
Kimodo), which `retarget_motion.py` takes out of every SOMA take (`retarget_takes.py --no-calibration`
to measure without it; a take's notes `"calibrate": false`). Joint error without steady offsets:
24.7-28.8° (mean 27.0°) -> 18.8-23.0° (mean 20.0°; 21.8° with each take held out of its own
calibration): carry 19.5°, deal 18.8°, kick 18.8°, knock 23.0°. The rest is GEM-X's own error on
each take (arms 25-32°, mostly the forearms' twist), which no rig calibration removes. Recalibrate
with Sean's own takes of known moves if a week's takes look off.
The fingers aren't measured (the game's hands are procedural).

**FreeMoCap (2–3 phones):** not measured. It needs the phones' videos synchronised and a printed
ChArUco board filmed for calibration each session. Its software is AGPL (its outputs are ours) and
its default tracker is MediaPipe: 33 landmarks as positions, no joint twist and no hands or feet worth
having, so it would still need fitting to a skeleton. It would beat one phone on depth (a lunge
toward the camera, a turn), but at the cost of a rig of tripods, a board and a sync clap for every
take. For a week of 60+ takes in a yard, one phone plus GEM-X (or Rokoko) is the simpler route.
Revisit only if the one-phone takes fail on depth.

## The crowd's library list (#1684; not imported yet)

The townsfolk's everyday motion from the **CMU database** (credited in `CREDITS.md`: "free for use in research and
commercial projects"; B. Hahne's BVH, fetched by `tools/blender/fetch_library.sh`;
index `cmu-mocap-index-text.txt` in github.com/una-dinosauria/cmu-mocap). Each goes through `clean_takes.sh` like
Sean's (`"cut"` in notes.json for a long take; `"balance": false` where he leans on something; `"seated": true`).
Where Kimodo is to make the same move (#1653: crowd variety, dances, the musicians), the two are judged side by side.

| Use | Takes (CMU id: what it is) |
|---|---|
| Standing, waiting | 141_20 waiting; 40_10, 40_11 wait for bus; 56_07 yawn, stretch (cut); 141_13, 143_30 stretch and yawn |
| Sitting (chair, bench) | 114_05 sitting in chair; 113_15, 143_18 sit down and get up; 86_09 sit, look around, stand; 13_04 stool, chin in hand; 14_30 ankle on knee, hand on chin; 13_05 fidget |
| Bar stool | 13_01-03, 14_27-28, 15_10 sit on a high stool, stand up; 141_17 sit on stool |
| Drinking | 80_28 drinking and smoking; 79_33 chug a beer; 80_29 chugging; 80_40 from a bottle; 62_12 hard day's drink; 79_41 sipping coffee |
| Leaning on the bar | 22_18, 23_18 stare down, leaning with hands on a high stool (the bar's height; `"balance": false`) |
| Talking | 18_08, 19_08 explain with hand gestures (both sides of one talk); 18_10-11, 19_10-11 quarrel; 80_48 arguing; 80_14 teaching; 22_21 pounds the stool, points |
| Reactions (#1622) | 79_70, 80_44, 13_14-16 laughing; 79_73 scared; 79_74 upset; 79_71 sad; 79_68 cold, 80_41-42 freezing; 111_25, 141_21 shrug; 13_27 point; 111_37, 141_16 wave |
| Walk styles | 91_10 slow; 91_13 sad; 91_14 depressed; 91_21 achy; 91_24 hurt leg; 91_26 hurt stomach; 91_18 careful, looking around; 142_07 elderly man; 142_14 rushed; 91_33 macho; 77_19-24 limping (91_09 drunk and 82_09 confident are in) |
| Chores | 79_01, 80_71 chopping wood; 79_04, 80_05 digging; 79_55, 80_61, 143_28 sweeping; 86_12 drag, sweep, dustpan; 80_50 cleaning a window; 80_22 putting on a hat; 80_15 putting on a coat; 80_06 paying; 79_16 buying; 79_12, 80_24 eating |
| Music (body only, #1618) | 79_17, 80_36 violin (the fiddler's stance and sway); 79_19, 80_70 piano; 79_18, 80_13 drums |
| Getting up (after the ragdoll) | 114_02, 114_11 up from lying down; 77_16-18 lying down, getting up, careful ready pose |

Two-man takes in CMU (18/19, 22/23: both people of one scene) are the library's answer for some couples' moves
(a hand on a shoulder, a drink passed, pulling a man up: 22_01-02). Dances: CMU has nothing of the period (93's
Charleston is 1920s): the jig, reel and stage act are Kimodo's (Studio `motions/kimodo_crowd/plan.yaml`) or Sean's.

**Other libraries checked and refused for a commercial game:** LAFAN1 (Ubisoft, CC BY-NC-ND), the Bandai Namco
motion sets (CC BY-NC), AMASS, HumanML3D and anything on SMPL (non-commercial), Mixamo (no redistributing the files
in a public repo). Quaternius' and KayKit's CC0 packs are allowed but cartoon (gone since #539). 100STYLE (walk
styles) is said to be CC BY 4.0: confirm its licence before taking any.

## Shot list

### Batch 1 — M2, bodies and gunfights (~10)
1. `idle_stand` — standing, weight shifting
2. `walk_normal`, `run_normal` — straight lines, for loops
3. `draw_aim_holster` — draw the revolver, aim, holster
4. `hit_stagger_front`, `hit_stagger_side` — hit, catching yourself
5. `leg_buckle` — leg gives out, down to one knee
6. `gut_shot_stagger` — doubled over, staggering to cover
7. `crawl_wounded` — dragging yourself along
8. `surrender_hands_up`
9. `beg_kneeling` — cowering, begging on your knees
10. `flee_panic` — running away in a panic

### Batch 1b — combat moves for enemies (~8)
`crouch_run`, `peek_over_cover`, `lean_out_corner`, `blind_fire_over_cover`, `dive_to_cover`,
`reload_crouched`, `drag_wounded_friend`, `fire_and_recover` (posture only)

### Batch 1c — moving with a weapon (~12)
Each weapon state needs its own movement set (people move differently with a rifle in hand). Use the
weighted prop.
- **Rifle:** `rifle_walk`, `rifle_run`, `rifle_crouch_walk`, `rifle_ready_carry` (held low across the
  body), `rifle_turn_in_place`
- **Pistol drawn:** `pistol_walk`, `pistol_crouch_walk`, `pistol_turn_in_place`
- **Empty hands:** `crouch_walk`, `turn_in_place`

### Batch 1d — touching the world (~6, finished by IK)
Don't record one clip per object: the game uses **inverse kinematics** to put the hand exactly on the
real rail, barrel or doorframe. Record general reaches so the body's lean, reach and weight shift are
real:
`reach_rest_hand_waist`, `reach_rest_hand_chest`, `reach_rest_hand_head` (rail, counter, doorframe),
`lean_one_hand_catch_breath`, `crouch_hand_on_cover` (barrel/trough), `steady_self_stumbling`,
`push_off_cover_to_run`

### Batch 1e — agility and hand switches (~8)
- `corner_hand_plant_turn_left`, `corner_hand_plant_turn_right` — running at speed, plant a hand on
  a corner and swing round (IK puts the hand on the real corner; triggered automatically on a sharp
  turn near a corner at a run; gives a tighter turn without losing speed; not with a wounded arm).
- `pistol_switch_to_weak_hand`, `pistol_switch_to_strong_hand` — pass the pistol between hands
  (shooting around a left-hand corner; carrying on after a broken arm or lost trigger finger).
- `pistol_weak_hand_aim_idle`, `pistol_weak_hand_walk`
- `rifle_switch_shoulder_left`, `rifle_switch_shoulder_right` — move the stock to the other shoulder.

### Batch 2 — first aid (~8)
`pressure_on_wound`, `tourniquet_thigh`, `bandage_arm`, `splint_leg`, `drag_by_collar`,
`carry_over_shoulder`, `pour_whiskey_on_wound`, `check_pulse_breathing`

### Batch 3 — town life (~12–15)
`lean_bar_drink`, `sit_cards`, `talk_calm`, `talk_agitated`, `tip_hat`, `point`, `sweep_boardwalk`,
`carry_bucket`, `shovel`, `hammer`, `lead_horse`, `sleep_in_bed`, `wake_up`

### Batch 3b — talking gestures (12; #1316)
A man's lines move his face and body (`LineGesture`, `config/delivery.json`): today each gesture is
procedural, and one of these recorded replaces it where it fits (stood, both hands free). Each is **one
gesture on one spoken line**, said aloud as you do it so the clip's beat can be found: the beat is the
word in capitals (Claude marks it as the clip's `beat` from the sound). Stood still, feet planted, facing
the phone, 3-4 seconds; 2 takes each. Don't act the face: only the body is used.
1. `talk_fist_bar` (angry): "You **never** paid me." the right fist comes down on a bar-high surface on "never".
2. `talk_jab` (angry): "I'm telling **you**, mister." a finger jabbed forward twice.
3. `talk_laugh_knee` (laughing): a laugh after "and the mule walked **in**!" bent over, a slap on your thigh.
4. `talk_mock_wave` (mocking): "Oh, **sure** you did." a flap of the hand, waving it off.
5. `talk_step_back` (scared): "Somebody's **out** there." half a step back, hands coming up.
6. `talk_aside` (sly): "I never saw a **thing**." a glance and turn of the head aside, a small smile.
7. `talk_head_down` (sad): "She was a **good** woman." head down, a slow breath out.
8. `talk_thumbs_vest` (proud): "Built every board **myself**." thumbs in the vest or belt, chest out.
9. `talk_open_hands` (pleading): "Please, I got **children**." both hands out, palms up.
10. `talk_beat_hand` (calm): "Coffee's on, if you **want** it." an easy hand beat on the word.
11. `talk_shrug` (calm): "Who **knows**." a shrug, palms half up.
12. `talk_point_away` (calm): "Went up the **creek** road." a point off to the side with the head after it.

### Batch 4 — the kids (~6–8)
`kid_run_chase`, `kid_play`, `kid_peek_corner`, `kid_hide_behind_adult`, `kid_wave`, `kid_scared_walk`

### Batch 5 — later
Fistfights (punches, blocks, taking hits), climbing, mounting and dismounting a horse, dynamite
(light the fuse, throw, run).

Free libraries (Mixamo, the CMU library) fill generic gaps; Sean's recordings are for the moves that
make this game different.
