## The render tools (a valley render's region)

**What a lavapipe render of the valley costs** (#1615, measured 2026-12-06 on a 16 GB, 4-core box): the
whole valley peaks at ~14.5-14.8 GB (resident plus swap) for any one view, the undertaker's cellar,
saloon B's bar room or a street front alike. Godot's own heap is ~2.1 GB and the renderer's textures
and buffers ~3.3 GB; the rest is lavapipe's (the driver's heaps and its compiled pipelines, which
grow with the buildings and their materials). By part, under lavapipe: the valley with nothing in a
region (sky, ground, grey-box blocks, the town's ways) ~4.4 GB; **each spec building ~1.5-2 GB**; the
folk's 28 men ~0.9 GB; the railway and the scatter ~1.7 GB together. Headless (`perf_bench`) the
whole valley is ~2.5 GB: the rest is the software renderer's.

**A region** (`src/world/valley_region.gd`, ValleyRegion): `-- --region=<place>[,radius]` builds only
what stands within `radius` m (default `MARGIN`, 30) of a place: a town lot (`undertaker`, `saloon`:
its building's middle), a valley place (`church`, `harlan_homestead`) or `x:z`; `--region=all` the whole
valley. A thing counts when its middle less its own half-size is within it. Under a region ValleyWorld
leaves out the spec buildings, homesteads, church, cemetery and farmhouse outside it, the railway
unless its line passes through it, Main Street's dressing outside it (ValleyStreetDressing), the town's
boardwalks outside it (ValleyTown: their shapes still answer `surface`/`end_way`, not built), and the
folk's men whose day never comes into it (ValleyFolk `_keep_region`: home, doors, spots). The ground,
its scatter (made by the camera anyway), the sky, the sun and the grey-box blocks stay whole. The
game never sets it (the game's own region loading is after the slice); any tool that loads the
valley takes the flag (the dev bridge: `start --game-args=--world=valley,--region=saloon`). The radius may
follow a `/` (`--region=-100:-195/36`: the bridge splits its game args at commas), and `--region-men=a+b`
(or `all`) keeps those men of the folk whatever their day, for a moment that takes them (#2163: the
funeral's twelve; each man is about half a gigabyte under lavapipe, so name them).

**The building lab's renders use one by default**: each `render_valley.gd` (and saloon B's
`render_frame.gd`, the store's `light_review.gd`, the doctor's `light_views.gd`, the prop lab's
`dress.gd`) calls `ValleyRegion.for_render(lot, cameras)`: the lot's building with 30 m when every
camera asked stands inside its walls (the building's space: x along its front, z back), 60 m
(`OUTSIDE`) when one doesn't. `--region=all` (or any `--region=`) overrides it. `light_recheck.gd`
(several buildings in one run) takes the whole valley unless told. The undertaker's and saloon B's print
a `memory` line after each view (`ValleyRegion.memory_line`: resident and its peak, Godot's, the
renderer's, pipelines); the undertaker's `--dump-light` prints the light as the picture's taken.

**And wait for the lamps**: every lab render now waits, after the clock's 5 s, until RoomLight has no
lamp left to cast (`RoomLight.settle`; a few a physics tick, the whole valley's lamps in one queue).

The peaks (the same views, lavapipe, 1280x720, resident plus swap): the undertaker's ice room 14.5-14.8 GB
whole, **9.4-9.6 GB** in its region (30 m); saloon B's bar room 14.8 GB whole, **11.5 GB** (30 m; 25 m 11.0: the
rest is lavapipe's pipelines, ~20 MB each, so under 10 GB there needs fewer materials, not less valley); the
undertaker's street front 14.5 GB whole, **10.9 GB** at 60 m. Against the whole valley's render of the same views
(`docs/reviews/2026-12-render-region/`: whole | region | difference x6), the goldens' tolerance (mean 1.5, share
0.01): the front 0.20 / 0.002, the bar room 0.10 / 0.0005, the cellar at night 1.33 / 0; **the cellar at noon
fails, mean ~6.0** (max 19, a faint even shift; share 0.002). Its lights, energies and probes are the same; not
the RoomLight queue, the probes, the shadow atlas, the folk or the railway; a 400 m region matches (0.76), so
something of the town 30-400 m away reaches it. Until that's found, judge the cellar's noon on `--region=all`.

**The fixed views are the valley's** (#1753): `tools/screenshots.gd`'s 19 views (Main Street at golden hour,
night and morning; saloon B's front and bar room; the store's front and shop by day and night; the
undertaker's front and showroom; the church's front and nave (the hotel's when it's on its lot, #1227); a man close in
the street and in the bar room) stand in a building's space (`[name, hour, lot, camera, look at, fov,
setup]`, the labs' cameras); a building's views share one load in its region (`for_render`: 60 m with an
outside view), without the folk or the railway (12.5 GB peak; a load ~4 min under lavapipe and a view ~5-6 min, the world drawn only for its last 48 frames: the-visual-checks-in-ci.md "The gate's pace"), in the game's
look (real, grade A). One Godot a building (`golden_check.py --render`); `--only`, `--variants`, `--model`, `--man-dist`, `--global`, `--suffix`,
`--size`, `--region=` are its flags; the old street's trials (mosaic, voxel, probe, fire and outlaw
stagings, shot_match) are retired with it. **The old street is guarded** (`tests/test_old_street_guard.gd`):
a file loading `test_street.tscn`, `TestStreet`, `--world=town` or `TownLayout` that isn't in
`config/old_street_callers.json` fails the build, a listed one that stopped is taken off; the look's judges
(screenshots, golden_check, visual_checks, scene_probe, tour, judge, critic) never may.

**A film of a moment** (#2163; `tools/films/funeral.gd`, its shots `tools/films/funeral.json`): the game's own
funeral staged in the valley at dawn and shot from composed cameras, each shot waiting for its cue in the
moment (the bearers at a mark on the lane, the town gathered, the preacher begun, the box going down) with
nothing drawn between, then a frame every thirtieth of a second with a slow push; the clock held at the
film's hour, the HUD and the grey box's posts hidden, you unseen and stood where the moment's rules need you
(in the yard so that nothing skips to its place, far off so that everything does, by the fence for the
preacher to begin). On the GPU: `@godot ... -s res://tools/films/funeral.gd -- --out=$OUT/funeral
--frames=/tmp/funeral_frames --size=1280x720`, then `@encode`. Here, to compose: `--region=-100:-195/36
--region-men=<the mourners> --place --stills --size=640x360` (a minute to load, nine for five shots' first and
last frames; no undertaker's shop in the region, so the box is the scene's plain one and nothing is carried).
A shot's `from`/`at` are [east, up, south] of the grave. The next moment's film: copy it.

**A building coming down in the valley** (#2326; `tools/films/collapse.gd`, its head says how): a charge, or a corner let go,
then what the game makes of it to its end: structures' ms a tick, the bodies at the most, what's left over its limit or
hanging; drawn, a still at each second asked for (`--region=saloon,24`: software draws it here in ~8 minutes, 8 GB swap).
