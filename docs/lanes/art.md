# Art lane: current state

Branch `claude/art-…`; files in CLAUDE.md "How we work". Replace your lines at the end of a session; no
history (`docs/status/`, the PR). Keep under 10 KB (a test fails the build over 12).

## Where the look stands
- **Realistic, graded like the period** (Sean 2026-12-08, #1746: not toward RDR2; the look bible
  `docs/concept/look-bible/`). Period grades A Remington, B albumen, C Bierstadt (`config/looks/grade_*.json`,
  `Settings.period_grade`, `--grade=`). **A (Remington, strong) is the game's look** (Sean 2026-12-09, #1758): brown-black
  darks with detail, a pale aged-blue sky (`grade.blue_tint`, `blue_lift`), vignette, grain; `--grade=none` for before.
  **A dialled back with its colour is the default** (Sean 2026-12-10, #1804: "not just a sepia filter"; `grade_remington_soft`,
  grade=4 in saloon B's variants), with RoomLight's night openings (`opening_night_tilt`, `opening_night_sky`). The moon:
  A + B (Sean, #1804): the moon's arc raised (`config/day_cycle.tres` moon_tilt -30, was -79.3) and the windows' share 1.4; its dust shafts at `moon_gain` 4 (#1831), no gaps' by the moon (#1838); their strength: Sean's on #1842.
  Traps: lavapipe goldens draw a black sky; a lab run's first variant renders darker: compare the rest.
  Render grades in the valley: saloon B's `render_frame.gd` `grade=0..4`, the church's `render_valley.gd -- --grade=NAME`.
  Day exposure blended by the sun (`config/looks/real_light.json`). SDFGI off (#643).
- **Material library** (`config/material_library.json`, `SamplePanel`, `scan_wood.gdshader`; LAYOUT
  "src/render"): passing woods R1, C1, F2; the approved paints, `floor_fir_worn` FL1 (#825), `furniture_oak` FN1 and
  `furniture_painted_pine` FN2 are the library's (each with its ages); `furniture_walnut` FN3 parked. Buildings take finishes by name.
- **Our own sky** (#918; LAYOUT "src/render" "The real sky"): `RealSky`, dials `config/looks/real_sky.json`. Weather (#947) after the slice.
- **The look audit** (#2132; `critic.py bible`): merged. Trap: under the real look `RealSky` sets the ambient (DayCycle's dials don't reach it).
- **The light, the Fable pass** (#2163): RoomLight by day (#2176; `shadow_set`: the shadow atlas holds 64; a part-shut opening is lit where it is open), shafts through bullet holes; the rig `tools/lighting_bakeoff/`. Each building's **lighting plan** is in its plan (`lighting.plan`; cinematography.md §4): saloon B's, the barber's, the hotel's and the store's done (Sean's sheet #2250): each passes the critic's day narrowly, fails its night (no moonlight indoors: #1842). **Next**: the church, doctor's, street, films. Traps: a shut door gives no daylight; a lamp that casts no shadow lights through floors and walls; a house has one fill (a cellar's own only with `light.cellar_fill`); a dressing lamp's `light` is a height; goldens only at CI's pace (a faster load moves clouds); a wall lamp falls where its nail finds no board (`test_wall_lamps_hang.gd`; saloon B's three stay fallen: hung, a bar-room test turns; one worker thread, as CI); nothing hangs across a window (`test_window_clear.gd`).
- **Over budget:** saloon B at night (#1799, GPU: bar room 4.36, gallery 4.60 at Sean's); the undertaker's embalming_shelves 9.6-11.8 (GPU).
- **Goldens stale on main** (69 of 84 fail; the gun's pose): re-approve view by view, never in a blanket.
- **Judges decide** (Sean, #721): materials judge (`tools/material_judge.py`,
  `docs/concept/judge/MATERIAL.md`): a swatch passes at "game" or better with no tile tell. Cheap judge
  (`critic.py cheap`, `--refs=<Studio>/references`) for whole views. Judges vary about a grade run to run.

- **Fire** (#2166; `docs/briefs/flames.md`, LAYOUT "src/fire"): `FireLook` draws everything alight in three batches, from our own
  Mantaflow library (`tools/blender/fire/`); dials `config/fire_look.tres`. Look: `tools/fire_stage.gd` (20 s a picture), then
  `tools/fire_views.gd` in the valley. Traps: the grade turns a flame mauve, straw or brown outside a narrow band (`flame_colours`; `grade.orange_keep` spares flame);
  RoomLight's `charred_albedo` copies the char's colours. Ready but unused: `Kind.FIGURE` (no man burns in the game yet).

## Open
- **Main Street dressed** (#1304): `ValleyStreetDressing` (`config/valley_street.json`); width on #1307.
- **Buildings in mission order** (#765): the doctor's, the jail (#811) and the store's steps 1-3 (#858; its cellar 5.4 ms
  over; the rear wing and brackets are Sean's) done; each building's README in `experiments/building_lab/<name>/`.
- **The church** (#1203, `church/` README r7): open truss nave. Open: #1217 (ceiling), #1202 q2 (pews).
- **The hotel** (#1220, #1226, #2081; `hotel/` README): on lot 10 (15.7k members, cap 16k), walked to the gallery; plan and ChatGPT package (#2081; Sean sends it in ~5 days, 2026-12-20); quirks kept: ninth step, weeping chandelier, proud board; kit-dressed: porch, lobby, room 6 (the rest out for memory); `valley_peak_mb` back at 4,096, `kb_per_member_held` 17.5 (#2121). Next: the critic's night porch lamp, room light, cornice; ChatGPT's batch. Trap: fronts render in 40 m (lavapipe, 15 GB); prop sheets import lossless headless unless set (BC7).
- **The bank** (#2187; `bank/` README): three lab layouts built and checked (A 1.9k, B 1.9k, C 2.8k members), plan and ChatGPT package on A; waits on Sean's pick. Then: a library brick, `stone.gd`'s gaps (README), and memory (~31-46 MB; 11 spare).
- **The Railroad Saloon, THE SILVER SPIKE** (#1285, #1286; `railroad_saloon/` README): built, on its lot, tested; its crowd is over the people budget (~2.5x) and the fall's worst frame over 100 ms (gameplay's). Not dressed: #1222.
- **Harlan's homestead** (#1126, #1160, `homestead/` README): look pass 1 merged (R3, R4 unapproved). Left: golden light, thinner pines, chimney courses, yard props.
- **The line shack** (#1250, PR #1267; `line_shack/` README): in No Justice from its spec. Not built: patches, shutter, guys.
- **The undertaker's** (#1174, `undertaker/` README): **plan B dressed and blind-reviewed** (#1857, #1864, #1897; leftovers #1904, after slice); `replan/` (walker, film, dress check). Painted letters: `tools/textures/painted_letters.py` (free). Traps: a dressing `tilt` leaves a kit prop's footing on its old bottom (`stood_up`); racks one coffin a column; door-kind members don't carry each other (load path).
- **The barber's** (#2049, #2105, #2118, `barber/` README): on lot 13, dressed. Front 5,155 draws, 4.08-4.30 ms at Sean's,
  shop 3,334 (README "The wood's shadows joined"; `Structure.wood_shadows`, `--shadow-ab-wood`). Traps: a PropBatch cell
  builds whole (~250 ms): a late join hitches; `Stair.build`'s posts short on a sloped stringer; no shadows on a lamp lit
  all day; a fresh container needs `apt-get install mesa-vulkan-drivers` (else OpenGL); a view ~50 min a process.
- **The blacksmith & farrier** (#2188, lot 15; `blacksmith/` README): research, three layouts in the lab, the plan and ChatGPT package
  done; waits on Sean's pick, then its own spec and the lot. Any of them needs ~25 MB and its props; the valley has ~11 MB left. Traps: an earth
  floor has no member under it (a partition or a log wall's leaf there needs a girder or the buck); a partition stops 0.27 m under `levels.upper.top`.
- **The livery** (#2189; `livery/` README): three layouts, plan and package made, waiting on Sean's pick (#2197); placing it needs 32-40 MB found
  first (#2121). Its barn builder (`livery_barn.gd`) is lab only until then.
- **Stone and lime from scans** (#928, #1522; LAYOUT "Stone and lime"): S1, PL1 new/few/old, PL2 new/few approved; PL2 old after
  slice. Traps: judge on the GPU runner; a sine hash on a lattice differs across triangles on the GPU (use `hi()`); never give
  `gpu_render.py run` the requests/render/<name>.txt itself (it empties it).
- **The valley's ground and scatter** (#891, #962; LAYOUT "src/world/town_layout.gd"): re-bake `tools/textures/valley_ground_map.gd`
  when valley.json changes. Left: bonsai-pad clumps, pale far ground. **Trap (#1266):** a scan's `.import` keeps `mipmaps/generate=true`.
- **Saloon B, the corner saloon** (#772, #886; `saloon_b/` README, `test_building_saloon_b.gd`): 6,937 members (#1644); valley
  bodies near Jolt's 32,768. Open with Sean: the roof; the cellar in the valley
  (#695). Traps: RECIPE "A two-storey building under trusses"; `reduce.py` rewrites the vram signs' `.import` files short.
  **Built as A2** (#1917, #1912; `replan_a2.py`, traps in walk/README "A2 as built"). S5 (#1030) waits.
  **At night** (#1768, #1786; README "At night"): pools round the lamps, the hung lamps' shadows in two passes
  (`OilLamp.shadow_halves`); the corner doors' lamps no dimmer than 0.8 (the barkeep's hail). Over budget: #1799.
- **The two shared systems** (#953; `docs/briefs/bounce-light.md`, `material-layers.md`): RoomLight's bounce on for good
  (B4, #1638; `--room-light=off` the before; every spec with `light` fills from its own lamps); wear layers M1-M3 merged
  (`WearContext`, `wl_walls`, `wl_floor`, `--wear-m3=off`), floors r3 (#1834), footfall baked by `tools/footfall.sh`
  (re-run after rooms, furniture or routines change). Traps: kit props share one material (`PropKit.lib_material`: no wear
  context); a lab render without `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` falls back to OpenGL quietly; `wear_debug`
  recompiles every shader; rooms on the GPU (lavapipe ~20 min a view).

- **Mixed widths** (#1707): an entry's `board_mix` (`PropKit.mixed_boards`). Trap: wider members overload floors; narrower overrun the hotel's 16k.
- **Joints shut** (#1725): `joint_close`. Trap: a gap over 4 mm brings the moiré back (valley only).
- **The daylight look** (#1639, `undertaker/results/2026-12-07_daylight/`, its dials in `real_dials.json`). Trap: a lab variant must put back only its own look dials (LookPreset.reset undoes RealLook's AgX and SSIL).
- **Sun shafts and dust** (#1576, #1669; LAYOUT "src/render" "Sun shafts"). Traps: judge on the GPU runner; the tone curve bleaches a bright beam white; `--sun-dust-parts=debug3` for depth.
- **Instance uniforms** (#1260; LAYOUT "src/render"): only the shaders in `test_instance_uniforms.gd` may declare one. GL crash: #1634.

## Traps
- **The drawn smoke's memory** (#1788): the drawn valley peaks ~17.5 GB under lavapipe on CI (~7 GB llvmpipe's JIT'd shader
  variants; local runs ~14 GB, no private cast); `build.yml` adds 8 GB swap; a PR touching a shader runs it (test_map's
  `drawn_smoke`). Read its `memory peak` in the run's summary before a shader merge.
- The sky: LightFinish's quad (sorting -1000) wipes any transparent sorted before it; a sky shader reading POSITION
  re-lights on every move; the valley's sun stands in the north at noon (-Z). Poly Haven is blocked here.
- **The GPU runner** (#1411, docs/layout/ci.md): `tools/gpu_render.py shots|golden|film|bench|run` sends a job to a
  Runpod pod (real NVIDIA Vulkan). ~15-35 min a round trip, ~$0.03-0.11 a job; a failed xvfb present hangs it to 60 min, a pod without NVIDIA's graphics libraries fails in 30 s: rerun. Only films, a look's final judged round,
  and night, lamplight, sky, materials (#1565); working rounds on software. Cap $44/month: `config/gpu_budget.json`;
  who spent what: `python3 tools/gpu/ledger.py show`.
- One lavapipe render at a time, nothing heavy beside it (tests included): the valley ~14.7 GB; a lab's region (#1615,
  `--region=`) ~9.6-11.6 GB. A real-look view ~10 min; a full golden render ~2.5 h (batches with `--only=`).
- Start with `--game-args=--real`: switching the real look on at runtime crashes lavapipe. Needs
  `mesa-vulkan-drivers` (or `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json`), or Vulkan falls back to OpenGL.
- Moving the clock re-blends the look (a bridge `set` before `time` is lost); wait ~5 s after a clock jump
  before a screenshot. Try dials with `screenshots.gd --variants=` (one load).
- A data texture with alpha needs `process/fix_alpha_border=false`. After a local import the Studio men's
  `.import` stubs fill in: keep them out of commits but filled locally, or the men draw white.
- The valley's views: `tools/textures/valley_ground_shots.sh OUT`. A drawn perf_bench's first load compiles every shader.
