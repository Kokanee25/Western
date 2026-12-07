# Motion capture guide

Sean records motions on his iPhone; Claude turns them into game animations. This file is the shot
list, the recording rules and the pipeline. See DESIGN.md §7 ("Bodies in motion") for how recorded
animation hands over to the active ragdoll.

## Tools

- **Move One** (Move AI) — iPhone app, single-camera markerless capture.
- **Rokoko Vision** — browser-based: upload a phone video, download the animation (free tier).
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
   Uthana's skeletons are read by name), the still ends trimmed → `build/mocap/<date>/raw/<take>.json`.
2. **Clean** (headless Godot, `tools/mocap/mocap_clean.gd`, on the game's own rig, so what it fixes is
   what the game plays): jitter off by a speed-adaptive filter (a still hand smoothed hard, a draw or a
   blow keeps its speed); the feet's contacts found; a **physics filter** (a "flight" too flat for a body
   in the air becomes a step; a stood man whose centre of mass stays outside his feet longer than a
   stumble is moved back over them; seated takes skip it); then the **feet locked** (a standing foot's
   heel or toe held where it went down, its heading held, its sole on the floor; the hips lowered where
   the leg can't reach) → `assets/animations/mocap/<date>/<take>.json`, which `HumanBody.play_clip`
   plays as `mocap/<date>/<take>`.
3. **Report**: one line a take (slide, under the floor, jitter, snap, off balance; before → after) and
   `build/mocap/<date>/report.json`. It exits 1 if a take still slides over 5 cm or sinks over 1 cm:
   look at that take's film.

**A take's own notes** (`notes.json` beside the takes, optional): `{"knock_door_01": {"balance": false}}`
when he leans on something (a wall, the bar: his hands hold him, so the balance filter mustn't); also
`"seated": true`, `"cut": [from_s, to_s]` (keep part of a long take), `"trim": 0` (keep its still ends),
`"take": "file.fbx"` (several clips cut from one file), `"rest": "file"` (a file of the same character
for a source without its rest pose), `"strike": "foot_r", "event": "strike:auto"` (a kick's mark),
`"credit"`, `"skip": true`, and `"dials": {...}` to change any of `config/mocap_clean.json` for that take.

Dials: `config/mocap_clean.json`. Test: `tests/test_mocap_clean.gd` (a seeded clip with sliding, sunk,
shaking feet and a fast arm swing comes out locked, on the floor, smooth and as fast). Then pick the
best take of each move as before (`assets/animations/README.md`) and name it into the game.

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
