## How we work (CLAUDE.md's detail)

Moved here from CLAUDE.md on 2026-12-15 (#1976, Sean: CLAUDE.md trimmed to ~15 KB, every rule kept as a
short line there, its detail here). CLAUDE.md is the rule; this is the why, the examples and the history.
Read only the heading you need.

### The lanes and their files

- **Art:** shaders, textures and how things are lit and drawn (people included: how skin and cloth take
  light); the world's look, dressing, props; the judge, the critic and the golden images. Its files:
  `src/render/`, `src/bodies/shaders/`, every `*.gdshader`/`*.gdshaderinc`, `src/art/`, `src/props/`,
  `assets/props/`, `assets/textures/`, `tools/textures/`, `tools/blender/voxelise.py`, the art tools in
  `tools/` (`judge.py`, `critic.py`, `golden_check.py`, `side_by_side.py`, `prop_views.gd`,
  `quantise_compare.py`, `voxel_compare.py`, `voxel_export.gd`), `docs/concept/` (but `docs/concept/style/`)
  and `docs/screenshots/`.
- **Characters:** making people, from Sean's picture to a fitted man in the game: the image model and its
  LoRA, Tripo, head repaints, the Blender fit, layered clothing (hats, coats), MakeHuman bodies and their
  garments, painted faces. Its files: `tools/characters/`, `tools/style/`, `docs/concept/style/`,
  `docs/style_test/`, `tools/blender/` (but `voxelise.py`), `tools/faces/`, `tools/paint/`,
  `tools/paint_bake.gd`, `tools/character_lab.gd`, `tools/lab_stage.gd`, `tools/fit_shot.gd`,
  `tools/people_envelope.gd`, `tools/tripo_lab.gd`, `assets/people/`, `src/bodies/body_mesh.gd`,
  `src/bodies/people_bodies.gd`. It asks Sean before any training run and gives the cost of each man before
  Tripo is paid. New men are made by `tools/characters/RECIPE.md` (the Rodin portrait route Sean approved
  2026-10-14; skill `new-portrait-man`); another route only with Sean's OK. Since 2026-10-20 men are made in
  the Character Studio (`Kokanee25/saltcreek-characters`, attach it); its paid calls run on GitHub, not
  with keys in the session: a request file in its `requests/` pushed to a `claude/studio-*` branch (its
  CLAUDE.md, "Keys and paid calls"). Read the Studio's `docs/PLAYBOOK.md` before any character work (the
  chain into the game, `tools/to_game.sh`, and every fault met). The art session judges each new man in
  the shots and says what's off; the characters session fixes him.
- **Gameplay:** everything else (people's minds and bodies, weapons, structures, fire, blast, the town,
  saves, controls, CI).
- **The prop lab** (Sean, 2026-10-21; `docs/briefs/prop-lab.md`): makes each prop end to end, so it may
  edit art's `src/props/` and `assets/props/` as well as the prop kit's structure code, saying so in each
  commit. Changes to the members, fire or blast code go to gameplay.
- **Shared by all three:** `CLAUDE.md`, `DESIGN.md`, `docs/BUILD_NOTES.md`, `project.godot`,
  `src/autoload/settings.gd`, `src/autoload/controls.gd`, `tools/screenshots.gd`. **Shared by art and
  characters:** `.github/workflows/people.yml` (art's jobs: textures, backdrop; characters': the rest).
  Edit only your own lines and entries in them (in `docs/status/`, add entries at the end, in date order).
- Sessions follow `docs/ROADMAP.md`: at most two at a time (up to four in Phases 2 and 3, Sean
  2026-10-21), each on its lane's current step; the phase says which lanes are active.

### Merging and CI

- **Merging** (#1410): pull main first (`git fetch origin main && git merge origin/main`), run the tests
  locally before every push, and merge small and often (one finished, tested piece a PR). CI builds PRs,
  not branch pushes (#504; `[build]` in a commit builds a branch before its PR). Open the PR, then set it
  to merge itself once its "Test and build" is green: `gh api -X PUT
  repos/Kokanee25/Western/pulls/N/ccr/auto_merge -f merge_method=merge` (elsewhere `gh pr merge N --auto
  --merge`; refused while auto-merge is off: then merge by hand on green). `pr_current.yml` merges main
  into a PR whose only conflicts are union files (status, lanes, parts) and comments naming the files on a
  real conflict (with auto-merge set, on its issue too and one line in the session log): settle those and
  push.
- **A PR runs the tests its changes need; main runs them all** (#1234): a core set plus what
  `config/test_map.json` maps from its files (`python3 tools/test_select.py --base=origin/main` shows it);
  after main is merged in, what that push touched plus the mission `canary`. `[full]` in the last commit
  runs everything; a new folder or kind of file does too until a rule maps it.
- **A red main is fixed first** (#1326): `main_red.yml` posts a red's first build (or one cancelled by its time limit) to the session log, and
  the next session fixes it before its own step. The fix's PR says in a line what broke it and why its PR
  was green (replay the shard with `--files=`, `LEAK` lines, `--shuffle=N`); if no check would catch it,
  add one.
- **The nightly** (Sean, 2026-11-28): the day's first gameplay session reads #924 (the nightly) and fixes
  or files what's red before its own step.

### Labs and parts

**Labs measure; parts live in the game** (Sean, 2026-10-21): a lab may build anything to test with, but
what it makes is only done once **promoted** into the game's shared code or assets, where every lab,
building and scene can use it (a lab's railing becomes a railing part in `src/structures/`; an approved
wood goes into the texture factory). **`docs/PARTS.md`** (an index; a file a section in `docs/parts/`)
lists every part: read it before building something new (use or extend what's there, never make a second
one), and update your rows in the merge that promotes one. The test saloon (the Systems Playground) is
built only from parts marked "in the game".

### Sean's checklist (GitHub Issues)

(Sean, 2026-10-21.) When you need a decision only Sean can make, open an issue labelled **`waiting on
Sean`** whose first line is **"Answer in:"** and your session's link (`https://claude.ai/code/session_…`,
as in your commit trailer) and branch, so he knows where to reply; then what to look at, with the sheet,
video or PR linked, and the exact choice instead of only writing it in a status entry. When he answers (a
comment or closing it), act on it and close it with a line saying what you did. His own notes for later
are issues labelled **`idea`**. At the start of every session and before each new step, read the open
`waiting on Sean` issues and their comments: Sean answers there, often from his phone, and any session in
the lane acts on an answer to its lane's issue even if another session asked. Before asking him
something, check the open issues so it isn't asked twice.

### Claiming, the session log and follow-ups

- **Claim your issue first** (Sean, 2026-11-13: two sessions started on one issue): before anything else,
  read your issue's labels. If it has **`in progress`**, stop and tell Sean another session has it (its
  "Started" comment says which). Otherwise add the `in progress` label and comment "Started: <your
  session link>, branch <branch>, <time>". Remove the label when you stop (merged, handed over, or
  waiting on Sean).
- **The session log** (#951, a new one each week; Sean, 2026-11-14): one line when you start (`#N started:
  <link>, branch <b>`), one when you're done (`#N done: PR #P, build B; next: #M` or `next: none`), one if
  you stop or wait (`#N waiting on Sean: #Q` / `#N stopped: <why>`). Post only; never read it back
  (the master chat reads it).
- **Only slice work gets a follow-up** (Sean, 2026-11-14): the slice list is #953. Open a next-step issue
  only for `slice` or `stretch` work (stretch has a fixed session budget there); anything else you find
  gets an `after slice` issue nobody runs now, or a line in your README.

### Ending a step and the handover

- **Stop at the end of your step** (Sean, 2026-10-22). A step's work ends when its PR has auto-merge set
  with the status entry and lane lines in it, or when it can't go on without Sean (a `waiting on Sean`
  issue is open). Then do no more work.
- **The session ends at auto-merge** (Sean, 2026-12-15, #1976; replaces #1550's "the handover waits for the
  merge"): the session no longer stays subscribed waiting for the merge. If the PR goes red or conflicts,
  `pr_red.yml` (a red PR with auto-merge set), `pr_current.yml` (a conflict) and `main_red.yml` (a red main) post it to the session log; the next session in the lane, or the
  master chat, hands it to a session to fix. Why: a break over an hour expires the prompt cache and the
  whole context is written again when the PR's event wakes the session.
- **The handover** (Sean, 2026-11-02): if the work goes on in a new session, end your last message with
  **"Step done: <what>."**, one plain sentence for Sean saying what the next session will do and why, and
  then a **handover prompt** in one fenced block that Sean pastes, unedited, into a fresh session. Its
  first line `#N: <short title>`, the issue it works (Sean, 2026-11-13); its second line the model line;
  its third line (#1550) "START ONLY IF PR #N (the step before) is merged; if it isn't, land it first:
  merge main in, fix its red, push, and wait for it to merge.", a backstop: a session finding its
  predecessor unmerged lands it, never builds on it. It stands alone: the lane and the issue it works
  (#N, read it and its comments first), the branch to start (from `main`), the goal and what done looks
  like, what this session found and where (files, results, the dead ends), the traps, how it's measured,
  and when to stop.
- **A new step gets a new issue** (Sean, 2026-11-02), never the one this session worked: open it, titled
  by what the next session will do, with the plain sentence and the handover prompt as its body, and
  close the finished issue with a line pointing at it. (A step that only continues unfinished work on an
  open issue posts the handover there as a comment, headed "Handover for the next session".) If nothing
  goes on (or it waits on Sean), say so.
- **Keep the issues few** (Sean, 2026-10-31): never open an issue that only points at another issue; one
  open issue a step (the next step's, holding its handover), plus one for a decision only Sean can make
  (`waiting on Sean`); close each issue the moment it's done or answered. Never start the next step in
  the same session.

### Choosing the model

(Sean, 2026-11-11.) Every handover prompt and `next session` issue starts with one line, `Model:
<Sonnet|Opus|Fable> 5.5, effort <low|medium|high>: <why>`, and the lane file to read. Pick by the work,
not the lane:
- **Sonnet, medium:** following a recipe or a written brief (a prop batch, a building through the
  building lab, a lab round of renders and judges, sound content, docs, status, GitHub chores, wiring a
  part that exists).
- **Opus, medium:** a new system or mechanic, a mission step, physics, AI or performance work, a bug whose
  cause isn't known.
- **Opus, high:** only after a medium session got stuck on the same thing.
- **Fable:** whole-story or whole-codebase work, or a fault two sessions couldn't fix; never render-heavy
  loops.

### Helper agents, reviews and judging

- **Helper agents only at milestones** (Sean, 2026-12-15, #1976; a study of Claude Code logs found ~45% of
  tokens went to helper agents): a blind playtest when a chunk is finished, not after every fix; one blind
  critic or judge round, a second only if the first fails; each agent gets a tight brief (the references,
  the renders or the build, the question), never the session's whole context.
- **Two judge rounds, then Sean** (Sean, 2026-11-11): at most two blind judge or critic rounds on one thing
  in a session; then merge what passed or open a `waiting on Sean` issue with the pick.
- **Art merges get a blind critic:** after every art merge, a fresh sub-agent that hasn't seen the work or
  its reasoning gets only the references and the new renders, and lists the five biggest differences a
  viewer would notice, with crops. Saved as `docs/screenshots/judge/<round>/critic.md`; its top three go
  in the status entry.
- **Golden images:** every fixed screenshot view has an approved render; a change beyond a small tolerance
  fails the check. Approving a new look updates the golden image in the same merge.
- **Playtests before Sean:** a build with new gameplay is played first by a playtest agent that hasn't
  read the code (`tools/playtest.md`), and its report (`docs/playtests/<date>.md`) goes with the build.
- **Refactor and adversarial review:** every few weeks a Fable session restructures what has grown messy
  and reviews for what's fragile, slow or untested; it reports before changing anything. It is the only
  Fable review: PRs aren't sent to Fable one by one (Sean, 2026-10-31).

### Working lean, the detail

- Context is the budget: the sessions share one weekly limit, and everything CLAUDE.md loads is paid on
  every turn of every session.
- **Size limits:** keep CLAUDE.md under 30 KB and each lane file under 10 KB: before merging, trim your own
  stale lines (finished work, old traps) if you're over. `tests/test_docs_size.gd` fails the build at
  32 KB and 12 KB.
- **One task per session.** Start a fresh session (or `/clear`) for each piece of work; hand off through
  the status file and your lane's file, not through a long-running session.
- **GPU only where it matters** (Sean, 2026-12-04, #1565): render on software (free) by default;
  `tools/gpu_render.py` only for films, a look's final judged round (the sheet for Sean), and what software
  can't draw (night interiors, lamplight, the sky, materials and lighting). Each GPU job's cost goes in
  your status entry. Cap: `config/gpu_budget.json`.
- **Waiting isn't free:** while a render or run takes minutes, wait in one long blocking command (a
  generous timeout, or a loop that sleeps until the file appears), not by checking every minute. Each
  check resends the whole context, and after a long gap the cache has lapsed and it's paid in full.
- **Read on demand:** DESIGN.md's index then only the sections the task touches; the `docs/layout/` file
  for the system you're in; never a whole status file, the judge's `history.md`, `docs/BUILD_NOTES.md` or
  a brief's history unless asked. Grep for the heading, read the range.
- **Status, at the end of a session:** ONE short entry (a few lines: what merged, the build number, what's
  next) at the end of the newest `docs/status/` file (start a new file when the newest passes ~80 KB,
  named by its period), and replace your own lines in your lane's file (`docs/lanes/`; don't append;
  don't touch other lanes' files; keep it under ~10 KB). Detailed write-ups go in the PR description, a
  brief, or the status entry, never into CLAUDE.md or a lane file.
- **Images are expensive:** downscale a render before viewing it (~800 px wide), view crops rather than
  full frames, compare a few images a session, not dozens; let the judge and the blind critic
  (sub-agents) look at the many.
- **Long output goes to a file** under `build/` (tests, Blender, renders, judge runs, soaks) with only a
  summary printed (`... > build/x.log 2>&1; tail -3 build/x.log`); read the file only when something
  failed, and then only the failing part.
- **Broad searches go to a sub-agent** so only the conclusions come back; the blind critic and the
  playtest are already sub-agents.
- **Say what you read:** when a task needs more than the usual files, say which sections in the PR, so the
  next session can skip them.

### Tech decisions, the why

- **Engine: Godot 4** (latest stable 4.x). Chosen because every script, scene and resource is plain text
  Claude can read and edit, it's free and open source, exports to Windows/Mac/Linux (Steam later), and
  runs headless for automated tests. Pinned at **4.7.2** in `.github/workflows/build.yml`; bump both
  together.
- **Without the native plugin** the valley, `perf_bench` and the bench tools stop with "native plugin not
  built: run tools/setup.sh" and exit 1 (`NativeGuard`; `--no-native` keeps the slow fallbacks, but a
  structure's loads have none since #2330; no web build since #1658).
- **Look:** the realistic look (`RealLook`, #641); the 3D scene renders into a SubViewport scaled to the
  window.
- **AI characters:** called through a small relay server that holds the API key (OpenRouter, so the model
  can be switched). The key never goes in this repo or in the game build. The AI is only called for
  conversation, asynchronously, never inside the frame loop. It only *reads* what the player types or
  says into a deed (DESIGN.md §9); people answer with recorded lines, and the game works without it.
- **Asset pipeline: Blender, run headless by script** (`blender -b --python …`) in the cloud workspace.
  Most props and buildings are built in code (see DESIGN.md §4 and `src/structures/`); Blender is for what
  code does poorly. Scripts live in the repo (`tools/blender/`) so every step is repeatable: bodies and
  faces, garment fitting, body splitting, rigging and mocap retargeting, cleaning AI-generated models,
  glTF export. Framing and timber numbers come from published references (USDA Wood Handbook, period
  carpentry manuals), not Sean.
- **Motion capture:** Sean records on his iPhone following `docs/MOCAP.md`; raw FBX in
  `assets/mocap/raw/`, a headless Blender script retargets and cleans it into `assets/animations/`. Recoil
  and deaths are never recorded: recoil is procedural, deaths are ragdoll.
- **Saving:** only when the player sleeps in a bed. Save files store the difference from the authored
  town (broken members, debris positions, wounds, memories), per person where possible.
- **Tests' rules, by example:** a femoral hit bleeds out in N minutes untreated; a beam with no load path
  collapses; fire spreads to dry siding but not stone.
- **Frame budget:** the valley's measured numbers are in `docs/reviews/2026-11-valley-bench.md` (24
  townsfolk fit). Memory limits from #1259, #1262, #1270.

### The commands, with their notes

```sh
tools/setup.sh                                                # a fresh container: Godot, the native plugin built, the import (run it first)
godot --headless --import                                      # after adding class_name scripts
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd     # all tests (exit 1 on failure)
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --only=player   # one file or method
xvfb-run -a godot --path . --rendering-driver vulkan -s res://tools/screenshots.gd -- --out=/tmp/shots
godot --headless --export-release "Linux" build/linux/SaltCreek.x86_64         # needs export templates
python3 -c "import yaml; yaml.safe_load(open('.github/workflows/build.yml'))"  # before pushing CI edits
python3 tools/judge.py --note="what changed"                   # judge both shots into a new round
python3 tools/critic.py prepare docs/screenshots/judge/<round>  # the blind critic's prompt (an Agent, fresh)
python3 tools/golden_check.py --render [--only=a,b]            # every fixed view against its golden image
python3 tools/golden_check.py --approve --from=DIR [--noise=A,B] # approve new goldens (same merge as the look)
godot --headless --fixed-fps 60 -s res://tools/scene_probe.gd -- --out=PDIR   # scene data for the visual checks
python3 tools/visual_checks.py --from=DIR [--twin=DIR2] --probe=PDIR # blank, missing, flicker, feet, floating, clothes
```

**The dev bridge** (`src/debug/dev_bridge.gd`, `tools/bridge.py`; the full list in
[the-dev-bridge.md](the-dev-bridge.md)): drive the running game from a session or a script, debug builds
only (`-- --dev-bridge`, 127.0.0.1:8737, one command a line, one JSON line back). `python3 tools/bridge.py
start [--size=960x540] [--headless] [--fps=N]` runs the game under xvfb; `stop` quits it; `run FILE` does
both round a file of commands; `help` lists them (e.g. `python3 tools/bridge.py "time 17.6" "goto
street_east" "screenshot /tmp/a.png"`).

### Where things are, the lanes' files and the status files

- `docs/LAYOUT.md` indexes a file a system in `docs/layout/`: the dev bridge, the playtest, the tour video,
  bug reports and crash reports, the soak, feel ranges, the smoke test, the visual checks in CI, the
  render tools (a valley render's region), each `src/` folder (autoload, render and the look panel, main,
  player, world and town layout, structures, fire, bodies, people, creatures, train, missions, save,
  moments, audio, weapons, blast, art, props and the prop kit), the texture factory, characters, the style
  LoRA, tools/blender, the native plugin, tests and CI, and this file.
- The lane files: `docs/lanes/art.md` (the real look, the material library and judges, the buildings in
  mission order), `docs/lanes/gameplay.md` (the missions, free roam, the townsfolk, the valley, benches and
  CI), `docs/lanes/characters.md` (the Studio and recipe, Harlan, faces and motion), `docs/lanes/props.md`
  (the kit and factory), `docs/lanes/sound.md` (GameAudio, the fiddler, voiced lines). Each says what's
  open in it.
- Status files: the newest in `docs/status/` (by date in its name); the lanes' trimmed history of
  2026-11-28 is in `2026-11-24_onward.md`. The full Current state as it stood until 2026-11-11:
  `docs/status/current-state-2026-11-11.md` (only to trace history).
- The build plan's history: earlier work (M0-M4's first steps, the labs, the realistic look) is in
  `docs/status/`. The slice's definition is Gate D (DESIGN.md §12).
