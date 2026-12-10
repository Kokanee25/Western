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
