## CI

- CI (`build.yml`, since #504): every push to `main`, every pull request (opened and each push
  to it) and a branch push whose last commit message says `[build]` run the tests and the native
  plugin; any other branch push gets a run with every job skipped (no minutes). Pushes to `main`
  also export Windows/Linux to a Release (notes from `docs/BUILD_NOTES.md` — update it each
  milestone); no web build (#1658). A `[build]` push and its open PR share a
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
- **Films only in the valley** (#1882; Sean, 2026-12-12): `tools/film_world.py` refuses a film started off the valley,
  on a lab's set (`*_lab` commands, `@godot -s experiments/...`), or a command file without `# film: valley`; asked by
  `gpu_render.py` (film and filmed `run`) and `lab_film.py`; `test_old_street_guard.gd` holds `experiments/*/film.txt` to it.
- **The GPU runner** (`render.yml`, `tools/gpu_render.py`, `tools/gpu/`; #1411): real-GPU shots, films and
  frame numbers. `python3 tools/gpu_render.py shots|golden|film|bench|run|probe ...` on a `claude/` branch writes
  `requests/render/<name>.txt` (`tools/lab_film.py`'s format: `$OUT`, `@shots`, `@golden`, `@godot`, `@start`...,
  `@post N`), pushes it and waits; the runner builds and packs the game, `runpod_job.py` makes a Runpod pod for the
  job alone (first with capacity of RTX 2000 Ada, Sean's Shadow card, A4000, ..., ~$0.25/h; none free, it waits
  `CARD_WAIT_MIN`, and a pod with no graphics driver is swapped before the game's sent, #1879), copies the game over
  SSH with a key made for the job (the pod holds no secrets), runs `pod_job.sh` (NVIDIA Vulkan on Xvfb), copies
  back, terminates the pod and checks it's gone; results published to `<name>/` on the orphan branch `gpu-renders`
  (JPEGs 960 wide, films, `replies.jsonl` with each command's seconds, logs, `job.json` with minutes and cost),
  never to the `claude/` branch or main (#1583: 220 MB had reached main, `job.json` with the account's balance and
  logs with the pods' SSH addresses); `wait` copies them into the git-ignored `requests/render/out/<name>/`. Full
  PNGs in the run's artifact (a session can't download artifacts: their host is blocked), a comment on `@post`'s
  issue (else the branch's PR). Public, so `job.json` keeps costs and timings only (`PUBLIC_JOB`) and every log
  and error goes through `runpod_job.scrub` (IPs, `root@host`, Runpod proxy hosts); nothing prints the balance.
  Locked down: push to this repo's `claude/` branches or by hand only, never `pull_request`, so
  forks can't reach `RUNPOD_API_KEY`; request names only `requests/render/[A-Za-z0-9._-]+.txt`, read from a file
  line by line, never pasted into a script; `STUDIO_TOKEN` only in the Studio checkout (#1583). A run: ~10 min building and packing (3.3 GB), ~1-2 min upload, then the job.
  The plugin for the pod is built in `ubuntu:22.04` (the pod's `runpod/base:...-ubuntu2204`, glibc 2.35) and refused
  if it needs more (#1732: linked on ubuntu-latest = 26.04 it needed GLIBC_2.43 once #1714 called libm; even 24.04's
  needs 2.39). build.yml's Linux `native` leg (the release's .so) likewise: players need glibc 2.35+.
  Trap: a request whose text didn't change doesn't run (the push's diff picks them); `xvfb-run -a` takes :99, so the
  job's own screen is :42.
  **When** (Sean, 2026-12-04, #1565): software rendering (free) by default; the GPU only for (a) films, (b) the final
  judged round of a look (the sheet that goes to Sean), (c) shots software can't draw properly: night interiors,
  lamplight, the sky, materials and lighting work. Working rounds stay on software. Each GPU job's cost goes in the
  session's status entry. `golden` needs `--only=` (or `--all`).
  **The budget** (`config/gpu_budget.json`, main's copy read by every run): `month_cap_usd` ($30, Sean's one setting);
  a job is refused (`job.json` `refused`, said in the comment) when Runpod's billed month plus a worst case for each
  running pod of ours and for itself (`max_rate_per_hour` x its minutes, $0.30) would pass it, or when billing can't
  be read. Why the old $9 cap let ~$1.15 past it (Dec 4): it only asked "billed < cap now", and billing lags minutes
  while runs on other branches go at once; and stale branches' render.yml took `out/<name>/*.txt` logs as requests,
  9-15 pods a push (96 pods that day, $5.01). Now at most `max_requests_per_run` (4) a run, only
  `requests/render/<name>.txt`, only the budget's cards under the max rate (cheapest with capacity first: A4000,
  A4500, A5000, 2000 Ada, 4000 Ada, 3090 community; the 4090 at $0.89/h is gone). At `warn_at` (75%): one line to
  the session log and one `waiting on Sean` issue "GPU spend <month>" (updated, not repeated).
  **The ledger:** `ledger.csv` on the orphan branch `gpu-ledger`, a row a job (when, run, branch, request, `@post`
  issue, GPU, rate, minutes, cost, refused); `python3 tools/gpu/ledger.py show [--month=YYYY-MM]` sums it by branch
  and issue. A typical job: ~7 min of pod, $0.03 (Dec 4's median); its worst case was the 4090's $0.73, now $0.30.
- **Auto-merge, keeping PRs current, the red-main alarm** (#1410). A session sets its PR to merge itself
  on green (`gh api -X PUT repos/Kokanee25/Western/pulls/N/ccr/auto_merge -f merge_method=merge`); main's
  protection requires `test (1/8)`..`test (8/8)` and both `native (...)` legs, not `select` (a plain push's
  run reports it "skipped", which counts as passing), not up to date (#1424: Sean's two settings).
  `pr_current.yml` + `tools/pr_current.py`: on a push to main and every half hour (`schedule`, for a PR that
  opens conflicted; #1592: GitHub blocks `pull_request_target` on public repos since 2026-12-02, every run a
  `startup_failure`), main's copy, same-repo `claude/` only, each PR GitHub says won't merge whose only
  conflicts are `UNION` files (status, lanes, PARTS, parts; kept in step with `.gitattributes`, checked by
  `--self-test`) gets main merged in; with auto-merge set (#1976: its session has ended) it's pushed with the secret
  `PR_BOT_TOKEN`, so the PR's build runs as for any push and auto-merge lands it, and the PR gets one line
  (`<!-- pr-current: pushed -->`). Without that secret, or without auto-merge, it comments (`<!-- pr-current: union@HEAD -->`; with auto-merge, the issue
  and session log too) asking the session to merge main in: a push made with GITHUB_TOKEN gets the PR's
  `pull_request` run held at `action_required`, and since about 2026-12-05 a held run keeps auto-merge from firing
  even with the required checks green on a dispatched run (#1599, #1602; deleting the held run doesn't free it).
  A real conflict: one
  comment naming the files (`<!-- pr-current: files -->`, again only when they change). PRs that merge are
  left alone; PRs untouched 14 days skipped. Traps: a merge that brings in a workflow change can't be pushed
  without the token's Workflows permission (it comments "push refused"); a shallow clone fails as "unrelated histories" (`--dry-run`
  locally needs `git fetch --shallow-since=...` of main and the branches). `main_red.yml` + `tools/main_red.py`:
  on main's "Test and build" failing (`workflow_run`), one line (build, commit, failing jobs and step,
  link) to the newest open "Session log" issue (else #951), only when main's previous finished build wasn't
  red. Each tries itself as a dry run in a PR that changes it (the run's summary), in its own `dry-run` job with
  a read-only token: a PR's code never runs with a write token (#1583); the live jobs check out main.
  `pr_red.yml` + `tools/pr_red.py` (the stranded-PR alarm) watch a PR's own builds and those started by hand on a
  `claude/` branch (`workflow_dispatch`: a session's `since=` builds; `watched()`, #1583), and every half hour
  sweep (`--sweep`, #1592) the PRs with auto-merge set: a build held at `action_required`, or required checks
  (`REQUIRED`, mirrors main's protection, which the token can't read) green 30+ min without merging, gets the
  same comments, once per head commit and reason.
- **Workflow security** (#1582, #1583): every workflow sets top-level `permissions:` (none, or the least) and each
  job asks for what it needs; `workflow_dispatch` inputs, file names and step outputs reach scripts through `env:`,
  never `${{ }}` inside `run:`; tokens never in a URL (`gh auth setup-git`); third-party actions pinned by SHA
  (`dtolnay/rust-toolchain`, `Swatinem/rust-cache`, `softprops/action-gh-release`; bump the SHA and its comment
  together); `set -o pipefail` (or `shell: bash`) where a `| tee` would hide a failure.
- **Pages** (#1658, Sean 2026-12-06): no web build since #1658 (it wasn't the game: no real look, no native
  plugin; and its 1 GB Pages ceiling turned main red, #1458). Pages holds only what `tour.yml` deploys: the root
  index (the tour and the latest Release) and `/tour/` (`tools/tour_page.py --root`), ~10 MB. `pages_size.py` went
  with it; `tools/pck_sizes.py` (a .pck by source folder) stays for any pack. The Web preset stays in
  `export_presets.cfg`, unused (its exclude_filter is no longer kept up).
