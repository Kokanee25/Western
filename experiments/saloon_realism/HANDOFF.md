# Codex handoff · Salt Creek · The New Occidental

Start on `Kokanee25/Western` branch `experiment/saloon-realism-01`. Read [the review](README.md) and [camera list](VIEWS.md). Sean wants to judge Godot's potential before considering an engine change.

**Realism 06 · Waiting for Sean.** [Run 560](https://github.com/Kokanee25/Western/actions/runs/51715324312) succeeded. [Read the review](REALISM-03-06.md) and open `build/realism36-review/index.html` locally. The approved 60 public stills and measurements are pinned on gpu-renders. All ten sequences passed structural and light restoration. Pixel variation, character contact, live behaviour and exit warnings remain open. The pod was confirmed gone. The shared ledger write failed and $0.0396 is an estimate. Do not retry the completed render. Preserve main, shared assets, the $0.30 ceiling and workflows. Runs 548, 557 and 560 are frozen.

Sean approved lighting and the paid 03–06 comparison. Wait for explicit approval of the 06 result before starting 07–09. Recommend GPT-6.3 Astra XHigh for the next block to judge the interaction of atmospheric light, people and grading in motion. No new paid render or publication is queued.

Keep unchanged daylight, Wick at 17:36 and Balanced at 21:30 on both sides of each comparison. These are paused lab references. The live update path, small differences within control variation, earlier noon anomaly and exit warnings remain open.

## Realism 01 update · Sean's T1 plays every NPC

Use the existing private `sean_metahuman_t1` for every NPC in the saloon, including named characters, staff, performers, card players and roles normally excluded from recasting. Keep the player and first-person arms unchanged. Each NPC keeps an independent identity, job, actions, schedule and AI. The same T1 face and hair wear eight existing outfit variations assigned by ID. This temporary casting applies to the lab process only.

**If a baseline is already running**, keep it in its own output directory. Sync the experiment branch without losing local work before the next launch. Capture both the control and the copy again with T1 in a fresh directory. The previous captures remain useful as lighting references. No change of reasoning level is needed.

- Use the private Studio checkout beside Western or set `STUDIO` to its path. In an authorized Studio runner use the existing private fetch mechanism. Keep all private files in git-ignored storage. Never commit the mesh, textures, private reports or credentials.
- Run `godot --headless --path . -s res://experiments/saloon_realism/tests/test_t1.gd` to check role mapping. This check alone cannot confirm appearance.
- The normal `lab.py record` command now requests T1 and runs `tools/characters/fetch_private.sh sean_metahuman_t1` when needed. For direct live launches, run that fetch first. For the existing GPU request format include `@cast main` for Studio assets. Both launches check the model before opening the scene. Use `--stock` only for a separate diagnostic using normal casting rules.
- Start with `python3 experiments/saloon_realism/lab.py record --quick --tour --out build/realism01/t1-first` on the prepared GPU machine. Use a fresh destination if it already exists. Check the under-stairs and behind-the-bar night frames, then record the full pair and live route. Verify faces, eyes, hat fit, hands on props, seats, instrument contact, collision and movement. A roster lists loaded NPCs, including people outside the camera view.
- Save matched previews and review notes. Both takes must report the same T1 model, mesh hash, looks and per-shot roster. If the asset is missing or a visual fallback appears, report it and leave the T1 check open. Keep the Realism 01 approval stop.

## Mandatory stops and Astra reasoning levels

**Stop after Realism 01, 02, 06, 09, 10 and 11.** Each row below is one work block. Work only within the current approved block. At a stop, wait for Sean's explicit approval before starting the next block, even if the level stays the same. On a new session, check the latest saved review and Sean's instructions for a pending stop. A new session does not count as approval.

| Realism | GPT-6.3 Astra for this block | Stop and show Sean | Recommend for the next block |
|---|---|---|---|
| 01 | High | Fresh matched control and copy, camera tour, walkthrough and baseline verification | XHigh for 02 |
| 02 | XHigh | Day and night lighting comparisons for approval | High for 03–06 |
| 03–06 | High | Timber, furniture, glass, metals and room dressing for approval | XHigh for 07–09 |
| 07–09 | XHigh | Atmosphere, characters and grading in stills and motion for approval | Max or Ultra for 10. Pick one and explain why. |
| 10 | Max or Ultra | Engine changes and verification results, or evidence that no engine changes are needed | XHigh for 11 |
| 11 | XHigh | Final populated saloon, destruction tests, frame times and memory | Finish and wait for Sean's review. No automatic merge. |

### At every stop

1. Save the work, review and selected evidence on `experiment/saloon-realism-01`. Record the current block, what passed, anything outstanding, the next task and recommended level. Mark the review **Waiting for Sean**. Push and verify the commit, or report any save failure.
2. Show Sean the actual matched renders or clips, link the commit and summarize the result. Identify any missing captures or unverified tests. Keep an incomplete block open.
3. Tell Sean which reasoning level to select and why. Ask him to change it if needed and confirm when ready. If the setting is unavailable, suggest the closest available option. Never claim to have changed or verified a setting you cannot see.
4. **End the turn.** Do not start the next block or queue more renders while waiting. Resume only after Sean explicitly approves. If he requests revisions, stay in the current block and show the revised evidence again.

**Stop early** if a specific problem warrants substantially higher reasoning. Follow the same steps, explain the blocker and what you tried, recommend the higher level for that task, and wait for approval. Resume from the saved point in the same block. Recommend returning to the scheduled level once the difficult task is resolved.

Example after a verified baseline

> Realism 01 is saved. Here are the matched views and walkthrough. Please switch GPT-6.3 Astra from High to XHigh for the lighting tests and confirm when you're ready for Realism 02.

## Protect the game

- Use a separate checkout of the experiment branch. Keep all committed changes under `experiments/saloon_realism/`. Save small checkpoints on that branch. Leave main, Claude's branches, workflows, shared assets and approved golden images alone. No PR or merge.
- Keep the full game's functional geometry, damage, fire, breakable props and people. Visual geometry may be rebuilt as described below. The real valley loads the saloon lot. The control uses the original building. In the copy process, a temporary pack redirects only the building JSON, including the cellar reference, to the contents of `variant/saloon_b.json`. The pack appends one newline to verify the mount, and the report records the input file hash. Normal game launches keep the production file.
- Other dependencies are shared read-only on this branch. Duplicate only assets you intend to change under `variant/` and point the copy at them. For a hard-coded dependency, extend the lab-only mount and verify its control hash first. Never overwrite the originals. Keep proprietary cast assets private.
- `lock.json` pins the starting inputs and archived reference files. Keep them fixed. Save new captures in new folders. Keep raw video frames and local caches out of Git. Save selected comparisons and reports under the lab on this branch.
- The prior render predates this fork by 32 commits. Treat it as art reference. A repeatable fresh control plus copy on one GPU is the evidence for this branch.

## Blender rebuilds and gameplay checks

**Sean authorizes Codex to rebuild any saloon asset from scratch in Blender when doing so would improve its appearance, provided every existing function and destruction behaviour is preserved.** This includes props, furniture, working mechanisms, lamps, chandeliers, doors, trim, floorboards and structural members. No separate permission is needed per asset. Keep Realism 01 unchanged for the baseline and work within the approved block and mandatory stops above.

1. **Record what the original does.** Check how the player and NPCs use it, how it moves, what it supports and how it takes damage. Identify its pivots, contact points, collision shapes, attachment points, scripts and independently breakable parts.
2. **Build the replacement in the lab.** Save the editable Blender source or reproducible Blender script and Godot export under `variant/`. Keep the original behaviour and physics wherever possible. Match scale, alignment, collision, mass, joints and interaction points. Keep moving and breakable parts independently controllable. A fractured piece must disappear from the intact mesh and move with its own debris.
3. **Compare the appearance.** Render the original and rebuild in isolation and inside the actual Godot saloon. Use matching cameras and lighting. Check the intact and damaged states up close and from the player's view.
4. **Test the behaviour in Godot.** Repeat the same applicable actions on both versions. Check player and NPC interactions, impacts, bullet damage, breakage, fire, structural support, debris collisions and persistence. For a chair, verify sitting, grabbing, tipping and breaking where supported. For a load-bearing board, remove it and verify that the same dependent pieces lose support.
5. **Accept only verified improvements.** Save matched images, clips or test results and list any differences in the stage review. If a function regresses or a required check cannot run, keep the working original active and the candidate separate until it passes. Never simplify or disable gameplay or destruction to improve a render.

## Run from the repository root

Use the game's Godot 4.7.2 and a prepared Western checkout (native extension, imported project, Python 3 with Pillow, FFmpeg for the tour). Set GODOT to the executable if needed. Use LF line endings. No GPU is required for the first checks.

```sh
git branch --show-current
git status --short
python3 experiments/saloon_realism/lab.py verify
python3 -m unittest discover -s experiments/saloon_realism/tests -v
python3 experiments/saloon_realism/lab.py probe
```

The latest [Realism 01 report](REALISM-01.md) supersedes the earlier minimal-project checks. The full 4.7.2 project, native extension, T1 role mapping, 59-shot headless scene comparison and live headless route ran on both paths. The local GPU ran out of memory. RunPod completed the Vulkan captures. Keep the earlier previews separate. To repeat the scene checks, run `python3 experiments/saloon_realism/lab.py audit --out build/realism01/audit-next` with the private T1 import in place.

### First GPU run

Use a Vulkan display with the project already imported. A Linux worker may need xvfb-run -a before the python3 command. The commands below run on that machine and do not create a remote worker. The existing GPU workflow auto-triggers only on claude/** request pushes. Keep the branch and budget controls intact.

```sh
python3 experiments/saloon_realism/lab.py record --quick --tour --out build/realism01/t1-next
python3 experiments/saloon_realism/lab.py record --out build/realism01/t1-full
```

Record uses independent processes, fixed 60 Hz, 1280 × 720, 30 warm frames and seed 1882. The quick pass covers the seven bar-room images. The full pass covers all 59 images. Each take has its own report. Open index.html in the output folder to move the split or switch to either full image. The optional 12-second camera tour cuts between three 4-second pans at the entrance, under the stairs and behind the bar. It checks lighting stability. A player collision walkthrough is separate.

To rebuild a comparison from an existing pair use the same options with `compare` instead of `record`. If an equivalent pair differs, inspect pose, clock, shadows, camera and warm-up before editing art. Repeat the unchanged pair to measure variation. A low pixel difference alone cannot approve the look.

### Finish Realism 01

1. Check the lead angle against [the reference](archive/bar_room_tables_21.5h.jpg). Confirm the view under the stair stringer, left-side stage, foreground table and far bar. Compare the same cast and hour in both takes. Review all rooms for missing walls, floating furniture and absent lights.
2. Play the entrance → tables → bar → stairs → gallery route in the game. Check door swings, passage around chairs, step height and railing collisions. Record a short first-person clip using the project's dev bridge. Capture tools freeze NPC poses and hide the player, so the camera tour cannot establish playability. Use the live launch below to mount the copy before loading the valley.
3. Save the matched stills, measured differences, actual GPU and engine version, any failures and the walkthrough outcome in a new review on this branch. Confirm the fork diff contains only lab paths. Share the comparison with Sean before promoting a look.

### Playable check

Run from the same prepared checkout in a separate test profile. Omit `--copy` for the control. Use the same clock and input script for each take and quit between them. The live launcher turns off settings autosave. The command below isolates Linux user data too. In a second terminal, the dev bridge can send the opening moves once the game is ready.

```sh
XDG_DATA_HOME="$PWD/build/realism01/test-profile" godot --path . --rendering-driver vulkan -s res://experiments/saloon_realism/capture.gd -- --live --copy --world=valley --dev-bridge
```

```sh
python3 tools/bridge.py "clock off" "time 21.5" "goto saloon" "walk saloon_room" "read player" "read places"
```

The valley exposes `saloon` for the porch. The bridge rejected `goto saloon_porch`. The [verified route](route.txt) starts at that porch, reaches the bar past the chairs, climbs the open stairs and pushes against the gallery rail. Both T1 processes passed the headless checks. See [the run notes](REALISM-01.md) for the six measured positions and remaining visual checks.

For the recorded check, use a new local folder and a fresh process for each side. The example below assumes Bash, the imported T1, FFmpeg with OpenH264, and an active Vulkan display. The 30 m region matches the still camera launcher. Leave the bridge port free. Each run writes the visible first-person window and local foot positions. The player, AI and physics stay live.

```sh
set -e
run="$PWD/build/realism01/t1-live"
mkdir -p "$PWD/build/realism01"
mkdir "$run"
export XDG_DATA_HOME="$run/profile"
lab=experiments/saloon_realism
for side in control copy; do
  flags=()
  if [ "$side" = copy ]; then flags+=(--copy); fi
  "${GODOT:-godot}" --path . --rendering-driver vulkan --audio-driver Dummy --resolution 960x540 \
    --fixed-fps 30 --quit-after 2400 -s "res://$lab/capture.gd" -- --live "${flags[@]}" \
    --world=valley --region=saloon,30 --dev-bridge --bridge-port=18737 \
    --bridge-script="res://$lab/route.txt" --walk-frames="$run/$side" > "$run/$side.log" 2>&1
  ffmpeg -nostdin -v error -framerate 30 -i "$run/$side/%05d.jpg" -an -c:v libopenh264 \
    -b:v 5500k -pix_fmt yuv420p -movflags +faststart "$run/$side.mp4"
done
python3 "$lab/walk.py" "$run/control.log" "$run/copy.log"
```

Inspect both movies and the corresponding `feet.csv` files. Verify the door travel, hands, feet, rail and step contact. A successful position check alone only establishes traversal. To repeat the nonvisual check, replace the display and audio options with `--headless`, omit `--walk-frames` and skip FFmpeg.

## Next experiments

| Stage | Test |
|---|---|
| 02 | Isolate stage footlight spill, daylight bounce, local lamp falloff and shadows. Keep the muted Remington grade fixed. Check the same angle by afternoon and night. |
| 03–05 | Timber grain and worn edges, furniture construction, then glass and metals. Preserve load paths and contact surfaces. |
| 06–08 | Believable room use, smoke and atmosphere, then faces, cloth and hair. Check the view up close. |
| 09–11 | Grade, rendering experiments where needed, then crowds, destruction, frame times and memory. |

Make one change at a time and show the same views before and after. Follow the mandatory stops above.
