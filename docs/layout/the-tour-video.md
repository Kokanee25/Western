## The tour video

**The tour video** (`tools/tour.gd`, `.github/workflows/tour.yml`, `tools/tour_page.py`): a fixed
30-second camera path through the valley (#1753; saloon B's region, 60 m): down Main Street at golden
hour, up to saloon B and in through its door (its leaves set aside), across the bar room while night
falls, out into the street at night, `PATH` in the script. `tour.yml` runs once a day at 05:11 UTC (and by hand) on the latest green
build on main, unless that build's video is already kept (#504; it ran after every build): Movie Maker
under xvfb and lavapipe (`--render=854x480 --light`: 3D at 854x480 scaled to 1280x720, no
volumetric haze or SSAO; the valley's slower than the old street's ~15 minutes: up to 150 allowed), ffmpeg (from frame 3, CRF
30, ~10 MB), the video kept on the `tour` release as `build-<N>.mp4`, and Pages deployed with
`/tour/` (the phone page: the latest, and links to the seven before it on the `tour` release; only
the latest film goes on Pages, #1458) and a root index linking the tour and the latest Release. Pages is
the tour's alone since #1658 (no web build): it keeps the last tour's site until the next. Preview a moment of it here:
`... -s res://tools/tour.gd -- --render=854x480 --light --start=20 --frames=3`.

**Playthroughs** (#1855; `tools/playthrough.py`, `tools/playthroughs/<chunk>/`, `.github/workflows/playthrough.yml`):
on demand only (GitHub app: Actions → "Playthrough video" → Run workflow; the chunk and 1-3 runs). It calls
`render.yml` (`workflow_call`, `play: "CHUNK RUNS"`), which writes a request of `@play` lines and runs them on one
GPU pod one after the other (never two games): the bot plays each run's script with a player's controls (walk,
look, press, key E, nod; no teleport after its first `@beat`), filmed by Movie Maker to an AVI with the game's
sound, then 960x540 H.264 with its captions burned in (beats white top left, the bot's notes amber top centre:
stuck walks, refusals, slow or missing `@expect`s, lines too short to read, long walks with nothing on screen).
The films and their `summary.json` go on the `playthrough` release (`play-<run>-<chunk>-<i>.*`); the tour page
shows the newest four above the tour (and lists eight more), both workflows building the page the same way.
The run's cost and the link go as a comment on #1855; the GPU cap refuses the pod first if it could pass it.
A new chunk: a folder with `1_*.txt`..., tried dry first (`play SCRIPT --out=build/pt --no-movie --headless`).
