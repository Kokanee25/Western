## CI

- CI (`build.yml`, since #504): every push to `main`, every pull request (opened and each push
  to it) and a branch push whose last commit message says `[build]` run the tests and the native
  plugin; any other branch push gets a run with every job skipped (no minutes). Pushes to `main`
  also export Windows/Mac/Linux to a Release (notes from `docs/BUILD_NOTES.md` — update it each
  milestone) and the web build to GitHub Pages. A `[build]` push and its open PR share a
  concurrency group, so only one of them builds. Trap: `[build]` anywhere in the last commit's
  message counts, its body too (so a message that only mentions it builds).
- The nightlies (tour 05:11, visual 06:43, soak 09:17 UTC) each start with a one-minute `pick` or
  `changed` job and skip when main hasn't changed since their last finished run (the tour: when
  the latest green build's video is already on the `tour` release). A skipped night shows green
  with "unchanged" in its summary; the last real result is the run before it. By hand they always
  run.
  The tests are a matrix of eight jobs, `test (K/8)` (#1015, #1220; ~100 min in one job before), each
  running `--shard=K/N` of the chosen files (see "Which tests a run needs"); `export` needs them all. Refresh `config/test_times.json` with
  `tools/test_times.py` when one shard's "Run tests" runs well over the others; change the matrix
  list and `test_map.json`'s shard counts together. Each shard restores main's newest `.godot` import from the cache
  (`godot-import-<version>-<hash of the .import files>`, saved by main's shard 1 when that's new;
  PRs only read it; an asset edited in place is reimported from the last), so the import takes
  seconds, not ~10 min; it builds the plugin itself (rust-cache) and skips the plugin's Rust tests,
  which the `native` job's Linux leg runs.
  The test job fails if Godot's import writes any `.import` file that isn't committed as it
  writes them ("Import files committed"): run `godot --headless --import` and commit them.
- **Which tests a run needs** (#1234): the `select` job runs `tools/test_select.py`. Main and by hand:
  all, 8 shards. A PR: `config/test_map.json`'s `core` plus, per changed file, the rules its path
  matches (globs; `except`; `{x}` captures, `@group`s, `"all"`, `[]`), the tests naming it (its
  `res://` path or class_name) and a changed test itself; a file no rule matches runs all. Shards:
  the table's seconds / `per_shard_seconds`, at most `max_shards`; matrix jobs past that only echo
  (names stay `test (K/8)`). On a push to an open PR whose previous head had a green run
  (`--since`): what the push changed in the PR's own files, plus the PR's tests main's files also
  touch, plus the `canary` group if main's files hold code (#1326). The `canary` (the whole mission
  runs and the save) also rides every building, structure, blast, body, prop, people's-look and
  plugin rule. The runner takes the list as `--files=` (before `--shard`). `--check` (in the job and
  `test_test_map.gd`) fails on a pattern matching no test; `--replay=N` puts main's last N merges
  through the map with estimated minutes (table x1.5 + 4 min setup). Trap: a test that moves into the
  valley belongs in the `valley` or `missions` group, or valley changes stop running it.
- **A lab's film on a runner** (`lab_film.yml`, `tools/lab_film.py`; #973): a `claude/` branch push whose
  last commit changes `experiments/<lab>/film/request.txt` (dev bridge commands, plus `@start`, `@stop`,
  `@encode`, `@still`, `@godot`) builds the native plugin, renders under software Vulkan and commits
  `film/out/` (mp4s, stills, `replies.jsonl`; a `.gdignore` keeps Godot off it) back to the branch, ~15
  min plus the film (~4 min a 7 s angle at 960x540). For workspaces that can't build the plugin (crates.io
  blocked) or fetch CI's artifacts (their host blocked). Its push builds nothing; pull before pushing again.
- **The GPU runner** (`render.yml`, `tools/gpu_render.py`, `tools/gpu/`; #1411): real-GPU shots, films and
  frame numbers. `python3 tools/gpu_render.py shots|golden|film|bench|run|probe ...` on a `claude/` branch writes
  `requests/render/<name>.txt` (`tools/lab_film.py`'s format: `$OUT`, `@shots`, `@golden`, `@godot`, `@start`...,
  `@post N`), pushes it and waits; the runner builds and packs the game, `runpod_job.py` makes a Runpod pod for the
  job alone (first with capacity of RTX 2000 Ada, Sean's Shadow card, A4000, ..., ~$0.25/h), copies the game over
  SSH with a key made for the job (the pod holds no secrets), runs `pod_job.sh` (NVIDIA Vulkan on Xvfb), copies
  back, terminates the pod and checks it's gone; results committed to `requests/render/out/<name>/` (JPEGs 960
  wide, films, `replies.jsonl` with each command's seconds, `job.json` with minutes and cost), full PNGs in the
  run's artifact, a comment on `@post`'s issue (else the branch's PR). Refuses once the month's pods cost $9
  (`MONTH_CAP`). Locked down: push to this repo's `claude/` branches or by hand only, never `pull_request`, so
  forks can't reach `RUNPOD_API_KEY`. A run: ~10 min building and packing (3.3 GB), ~1-2 min upload, then the job.
  Trap: a request whose text didn't change doesn't run (the push's diff picks them); `xvfb-run -a` takes :99, so the
  job's own screen is :42.
- **Auto-merge, keeping PRs current, the red-main alarm** (#1410). A session sets its PR to merge itself
  on green (`gh api -X PUT repos/Kokanee25/Western/pulls/N/ccr/auto_merge -f merge_method=merge`); main's
  protection requires `test (1/8)`..`test (8/8)` and both `native (...)` legs, not `select` (a plain push's
  run reports it "skipped", which counts as passing), not up to date (#1424: Sean's two settings).
  `pr_current.yml` + `tools/pr_current.py`: on a push to main and a PR's opening (`pull_request_target`, main's
  copy, same-repo `claude/` only), each PR GitHub says won't merge gets main merged in when only `UNION`
  files conflict (status, lanes, PARTS, parts; kept in step with `.gitattributes`, checked by `--self-test`),
  pushed, and `build.yml` dispatched with `since=` the old head (a GITHUB_TOKEN push starts no workflow;
  with `since` the dispatch picks tests as a PR push would, without it everything). A real conflict: one
  comment naming the files (`<!-- pr-current: files -->`, again only when they change). PRs that merge are
  left alone; PRs untouched 14 days skipped. Traps: a merge that brings in a workflow change can't be pushed
  by GITHUB_TOKEN (it comments "push refused"); a shallow clone fails as "unrelated histories" (`--dry-run`
  locally needs `git fetch --shallow-since=...` of main and the branches). `main_red.yml` + `tools/main_red.py`:
  on main's "Test and build" failing (`workflow_run`), one line (build, commit, failing jobs and step,
  link) to the newest open "Session log" issue (else #951), only when main's previous finished build wasn't
  red. Each tries itself as a dry run in a PR that changes it (the run's summary).
- **The Pages size** (#1458): GitHub refuses a Pages upload over 1 GB; the web build reached 1.42 GB
  unseen. `tools/pages_size.py` runs after each Pages upload (build.yml's export, tour.yml) and fails over
  900 MB on disk (~785 MB uploaded; build 6005: 861 MB on disk, 750 uploaded), listing the biggest files and the pack by source folder (`tools/pck_sizes.py
  build/web/index-N.pck` does the same locally on `godot --headless --export-pack "Web" X.pck`). Kept
  small by the Web preset alone (export_presets.cfg; desktop exports keep everything): no mobile
  (ASTC/ETC2) texture copies, no lab output (`experiments/*/sheet|results|refs`), no material-lab
  candidate sets (`assets/textures/mlab_*`), no scans the game never names (the art tools' catalogue
  picks), no gun lab, review sheets or lab baselines, no men no config or script names (bold_cowboy's
  layered/body/whole/rodin trials, stranger2, stranger_layered; #1515's fix, 924 → ~870 MB); only the latest tour film. To cut more: superseded men in `assets/people` (s1 beside s2...).
