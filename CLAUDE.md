# CLAUDE.md — working notes for Salt Creek (the Western)

Read **DESIGN.md's index** (the top of the file) first, then only the sections the task touches:
DESIGN.md is the source of truth for what the game is. Concept art is in `docs/concept/`. This
file is how we work, a rule a line; each rule's detail, examples and history are in
**`docs/layout/how-we-work.md`** (headings named below as "→ heading"), the per-system detail in
`docs/LAYOUT.md`, and the history in `docs/status/`.

## Who and how

- Sean directs; Claude builds. Sean works shifts and plays/reviews in short sessions, often from his
  phone, and tests builds on PC. Keep each session's work self-contained: leave the game runnable, and
  before finishing add one short entry to the newest `docs/status/` file and update your own lines
  in your lane's file (`docs/lanes/`).
- Tone of the game: grounded and gritty, with humour. When in doubt, systems over scripts.
- Decisions already made are in DESIGN.md. Don't reopen them without asking; open questions are
  listed in DESIGN.md §13.

## How we work

- **Sessions follow `docs/ROADMAP.md`:** at most two at a time (up to four in Phases 2 and 3), each on its
  lane's current step; the phase says which lanes are active. The lanes (each one's files → "The lanes and
  their files"):
  - **Art:** how things are lit and drawn (people's skin and cloth included), the world's look, dressing,
    props; the judge, the critic and the golden images.
  - **Characters:** making people, from Sean's picture to a fitted man in the game. It asks Sean before any
    training run and gives the cost of each man before Tripo is paid. New men by
    `tools/characters/RECIPE.md` (skill `new-portrait-man`), another route only with Sean's OK; made in the
    Character Studio (`Kokanee25/saltcreek-characters`), its paid calls run on GitHub; read its
    `docs/PLAYBOOK.md` before any character work. Art judges each new man; characters fixes him.
  - **Gameplay:** everything else (people's minds and bodies, weapons, structures, fire, blast, the town,
    saves, controls, CI).
  - **The prop lab** (`docs/briefs/prop-lab.md`): each prop end to end; may edit art's `src/props/`,
    `assets/props/` and the prop kit's structure code, saying so in each commit; members, fire and blast
    code go to gameplay.
  - Shared files (listed there): edit only your own lines and entries; in `docs/status/`, add entries at the
    end, in date order.
- **Each works on its own branch** (`claude/art-…`, `claude/characters-…` or `claude/gameplay-…`),
  never on `main`.
- **Merging** (#1410): pull main first, run the tests locally before every push, merge small and often (one
  finished, tested piece a PR). CI builds PRs, not branch pushes (`[build]` builds a branch). Open the PR and
  set auto-merge (`gh api -X PUT repos/Kokanee25/Western/pulls/N/ccr/auto_merge -f merge_method=merge`; if
  refused, merge by hand on green); settle a real conflict `pr_current.yml` names and push (→ "Merging and CI").
- **A PR runs the tests its changes need; main runs them all** (#1234; `config/test_map.json`,
  `python3 tools/test_select.py --base=origin/main`); `[full]` in the last commit runs everything.
- **A red main is fixed first** (#1326): the next session fixes a red `main_red.yml` posted before its own
  step; the fix's PR says what broke it and why its PR was green, and adds a check if none would catch it.
- **Never edit the other session's files without saying so**: in the commit message and in your status
  entry, naming the file and why. If it's more than a line or two, ask Sean first.
- **A brief per big job:** before anything larger than a day, write `docs/briefs/<name>.md` (goal,
  references, what done looks like, how it's judged). The current one for both sessions is
  `docs/briefs/review-tools.md`.
- **Labs measure; parts live in the game** (Sean, 2026-10-21): what a lab makes is done only once
  **promoted** into the game's shared code or assets. **`docs/PARTS.md`** lists every part: read it before
  building something new (use or extend, never make a second one), and update your rows in the merge that
  promotes one. The test saloon is built only from parts marked "in the game".
- **ChatGPT's props** (Sean, #2030, #2047): a building's furnishings start from its plan (`tools/props/building_plan.py`),
  never a hand-made list; ChatGPT hands over on a `chatgpt/<what>` branch and never merges; every batch gets the review
  in `docs/briefs/chatgpt-assets.md` before any of it goes in.
- **Sean's checklist is GitHub Issues**: a decision only Sean can make is an issue labelled **`waiting on
  Sean`**, first line **"Answer in:"** your session link and branch, then what to look at and the exact
  choice. Act on his answer and close it with a line. His notes are **`idea`** issues. **Read the open
  `waiting on Sean` issues at the start of every session and before each new step**; act on an answer to
  your lane's issue even if another session asked; check before asking twice (→ "Sean's checklist").
- **No copied code** from other engines, games or repos; ideas from papers, talks and docs are fine, with
  the source in a comment. Anything licensed is credited in `CREDITS.md`; nothing whose licence forbids
  redistribution goes in this repo while it's public.
- **Frame budget:** every system has one (below); the frame fits 60 fps on one 3.25 GHz core with headroom.
  A merge that pushes a system over isn't done until it's back under. **Performance never fakes the game**
  (Sean, 2026-10-25): cut waste, go native or wide, spread work over frames or simplify what's unseen; never
  fake what the player sees or does. If a fix would, ask Sean.
- **Art merges get a blind critic**, **golden images** gate every fixed view, **playtests come before Sean**,
  and a **Fable refactor and review** runs every few weeks (the only Fable review) (→ "Helper agents,
  reviews and judging").
- **Motion:** people move by mocap; breathing, idles, flinches, aim and recoil are procedural, driven by
  dials (tunable numbers), not keyframes.

### Frame budget (ms at 60 fps on one 3.25 GHz core)

Budgets live in `config/frame_budget.tres` (`FrameBudget`); `tools/perf_bench.gd` prints every scene
against them. People 4.0, physics 2.0, structures 1.0, fire and effects 2.0, render CPU 4.0, everything
else 1.0: **≤ 14 ms**. Memory: ≤ 15 KB a member; the valley ≤ 4,096 MB peak (→ "Tech decisions, the why").

## Tech decisions (the why → "Tech decisions, the why")

- **Engine: Godot 4** (4.7.2, pinned in `.github/workflows/build.yml`; bump both together).
- **Language: GDScript** by default; Rust in the native plugin (`addons/saltcreek_native/`) only for a
  measured performance hotspot, and ask first. Without the plugin the valley and benches exit 1
  (`tools/setup.sh` builds it).
- **Target: PC / big screen**, keyboard + mouse and controller. First person only.
- **Look:** the realistic look (`RealLook`, #641).
- **AI characters:** through a relay server that holds the key (OpenRouter); **the key never goes in this
  repo or the build**; only for conversation, async, never in the frame loop; it only reads the player's
  words into a deed (DESIGN.md §9); the game works without it.
- **Asset pipeline: Blender, headless by script** (`tools/blender/`), for what code does poorly; most props
  and buildings are built in code. Framing and timber numbers come from published references, not Sean.
- **Motion capture:** Sean records on his iPhone (`docs/MOCAP.md`); retargeted headless into
  `assets/animations/`. Recoil and deaths are never recorded.
- **External asset APIs** (Meshy, image models, voice): keys as environment secrets, never in the repo.
- **Saving:** only when the player sleeps in a bed; saves store the difference from the authored town.

## Architecture guidelines

- Systems talk through small, explicit interfaces (signals / an event bus).
- Everything that should persist has an ID and a serialisable state.
- Simulation (bodies, fire, structures, schedules) runs on fixed timesteps, testable without rendering.
- Tunable numbers (bleed rates, burn rates, bone strengths, day length) live in data resources, not code.
- Anatomy, fire and structures deterministic enough to test: seedable randomness.
- **Every line is true when it's said** (#2056): nothing speaks round `Speech.say` (no other emit of
  `Events.spoke`/`overheard`), and a new line goes in with its conditions (`needs`) and its tier (LAYOUT "src/people").

## Testing

- Unit/system tests run headless (`tests/run_tests.gd`); every system gets tests for its rules.
- Visual checks compare fixed views against golden images. When real-GPU rendering isn't available, say so
  rather than guessing.
- Sean reviews on PC. Tell him exactly what to try in each build.

## Build plan

**The plan is `docs/ROADMAP.md`: phases, steps, gates and the ▶ Now marker. Work only on your lane's current
step there.** Now (Sean, 2026-11-26): the vertical slice of the opening in the valley (the list is #953), **with no
fixed date: it is done when its list is done**. The three missions and **free roam** (one evening in town worth
playing with no mission running) come first; the cloth solver and the dancer's act go last.

## Working lean

Context is the budget: the sessions share one weekly limit (→ "Working lean, the detail").

- **Claim your issue first:** if it has **`in progress`**, stop and tell Sean; otherwise add the label and
  comment "Started: <session link>, branch <branch>, <time>"; remove it when you stop.
- **Post to the session log** (#951, a new one each week): one line at start, done, or stop/wait; post only,
  never read it back (→ "Claiming, the session log and follow-ups").
- **Only slice work gets a follow-up** (#953): a next-step issue only for `slice` or `stretch` work; anything
  else an `after slice` issue or a line in your README.
- **Size limits:** CLAUDE.md under 30 KB, each lane file under 10 KB; trim your own stale lines before
  merging (`tests/test_docs_size.gd` fails at 32 KB and 12 KB).
- **One task per session**; hand off through the status file and your lane's file.
- **Stop at the end of your step:** when its PR has auto-merge set with the status entry and lane lines in
  it, or it can't go on without Sean (a `waiting on Sean` issue is open). Then do no more work.
- **The session ends at auto-merge** (Sean, 2026-12-15, #1976; replaces #1550's wait for the merge): don't
  stay subscribed to the PR. A red or conflicting PR is posted to the session log by `pr_red.yml`, `pr_current.yml` and
  `main_red.yml` (main); the next session in the lane, or the master chat, hands it to a session to fix.
- **The handover:** if the work goes on, end with **"Step done: <what>."**, one plain sentence for Sean, and a
  handover prompt in one fenced block: line 1 `#N: <short title>`, line 2 the model line, line 3 "START ONLY
  IF PR #N (the step before) is merged; if it isn't, land it first: merge main in, fix its red, push, and
  wait for it to merge." It stands alone (→ "Ending a step and the handover").
- **A new step gets a new issue** holding the sentence and the prompt; close the finished one pointing at
  it (continuing work: a "Handover for the next session" comment). If nothing goes on, say so.
- **Keep the issues few:** one open issue a step plus one `waiting on Sean`; never one that only points at
  another; close each the moment it's done. Never start the next step in the same session.
- **The cheapest model that will do it:** every handover prompt and `next session` issue starts with
  `Model: <Sonnet|Opus|Fable> 5.5, effort <low|medium|high>: <why>` and the lane file to read; pick by the
  work, not the lane (→ "Choosing the model").
- **Helper agents only at milestones** (Sean, 2026-12-15, #1976): a blind playtest when a chunk is finished,
  not after every fix; one blind critic or judge round, a second only if the first fails (never more than
  two, then Sean); each agent gets a tight brief (the references, the renders or the build, the question),
  never the session's whole context.
- Films and videos for Sean are shot in the valley, never the old street or a lab's ground (Sean, 2026-12-12).
- **GPU only where it matters** (#1565): software by default; `tools/gpu_render.py` only for films, a look's
  final judged round and what software can't draw; each job's cost in your status entry; cap
  `config/gpu_budget.json`.
- **Waiting isn't free:** wait in one long blocking command, not by checking every minute.
- **Read on demand:** DESIGN.md's index, then only the sections and the `docs/layout/` file you need; never a
  whole status file, the judge's `history.md`, `docs/BUILD_NOTES.md` or a brief's history unless asked.
- **Status, at the end of a session:** ONE short entry at the end of the newest `docs/status/` file (a new
  file past ~80 KB) and replace your own lines in your lane's file; detail goes in the PR, a brief or the
  status entry, never into CLAUDE.md or a lane file.
- **Layout changes** go in the system's file in `docs/layout/`; a new subsystem gets its line in
  `docs/LAYOUT.md`.
- **Images are expensive:** downscale (~800 px wide), view crops, a few a session; sub-agents look at many.
- **Long output goes to a file** under `build/`, a summary printed; read only the failing part.
- **Broad searches go to a sub-agent.** **Say what you read** in the PR when it's more than the usual files.

## Commands and layout

Godot **4.7.2**. **The nightly:** the day's first gameplay session reads #924 and fixes or files what's red
before its own step. Each command's note, and the dev bridge (`tools/bridge.py`, debug builds, `--
--dev-bridge`), are in → "The commands, with their notes".

```sh
tools/setup.sh                    # first, in a fresh container
godot --headless --import
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd [-- --only=player]
xvfb-run -a godot --path . --rendering-driver vulkan -s res://tools/screenshots.gd -- --out=/tmp/shots
godot --headless --export-release "Linux" build/linux/SaltCreek.x86_64
python3 -c "import yaml; yaml.safe_load(open('.github/workflows/build.yml'))"
python3 tools/judge.py --note="what changed"
python3 tools/critic.py prepare docs/screenshots/judge/<round>
python3 tools/golden_check.py --render [--only=a,b] | --approve --from=DIR [--noise=A,B]
godot --headless --fixed-fps 60 -s res://tools/scene_probe.gd -- --out=PDIR
python3 tools/visual_checks.py --from=DIR [--twin=DIR2] --probe=PDIR
python3 tools/bridge.py start [--size=960x540] [--headless] [--fps=N] | stop | run FILE | help
```

**Where things are:** `docs/LAYOUT.md` indexes a file a system in `docs/layout/`; `grep -l` the heading,
read the one you need.

## Current state (each lane keeps its own file)

**Read your lane's file at the start** (the session prompt names it) and replace your lines in it at the end,
keeping it under ~10 KB: where things stand, what's open, the traps. No history in these files. The lanes:
`docs/lanes/art.md`, `gameplay.md`, `characters.md`, `props.md`, `sound.md`. Latest status: the end of the
newest file in `docs/status/`. DESIGN.md's backlog (§11) and the prompt library (`docs/prompts/`) are frozen
until Sean names one.
