# Art lane: current state

Branch `claude/art-…`; files in CLAUDE.md "How we work". Replace your lines at the end of a session; no
history (`docs/status/`, the PR). Keep under 10 KB (a test fails the build over 12).

## Where the look stands
- **Realism first** (Sean, 2026-12-29, #2301; the look bible's day rules, with targets): by day a good photograph of the place, true daylight
  (`grade_daylight`, the default); its night is A dialled back (`remington_soft`, #1804), to the number. The other period grades
  (`config/looks/grade_*.json`, `--grade=`) are for hero shots. **A porch's shade by day** is `light.bounce_day` (`RealSky.day_fill`: the
  sunlit street's light; the engine never scales the sky's own ambient by `ambient_energy`). The moon: its arc raised (moon_tilt -30), the
  windows' share 1.4; its dust shafts at `moon_gain` 4 (#1831), their strength Sean's on #1842.
  Traps: a lab run's first variant renders darker. Grades in the valley: saloon B's `render_frame.gd` `grade=0..4`, the church's
  `render_valley.gd -- --grade=NAME`. Day exposure by the sun (`config/looks/real_light.json`). SDFGI off (#643).
- **The New Occidental's front** (#2305; PR #2306, Sean's B on #2311: `PorchShade`).
  Next: the door, steps, cornice and outside lamps, then the awnings (#2312). Stills: `look_cost.gd -- --stills
  --region=saloon,16 --places= --place=NAME:HOUR:eye:target`; cost like for like: `--no-people`. Traps: a new shadow caster costs
  ~40 draws (each lamp draws it); a full-frame quad goes on `VIS_AIR` or it blacks the street mirrors out.
- **Material library** (`config/material_library.json`, `SamplePanel`, `scan_wood.gdshader`; LAYOUT
  "src/render"): passing woods R1, C1, F2; the approved paints, `floor_fir_worn` FL1 (#825), `furniture_oak` FN1 and
  `furniture_painted_pine` FN2 are the library's (each with its ages); `furniture_walnut` FN3 parked. Buildings take finishes by name.
- **Our own sky** (#918; LAYOUT "src/render" "The real sky"): `RealSky`, dials `config/looks/real_sky.json`. Weather (#947) after the slice.
- **The look audit** (#2132; `critic.py bible`): merged. Trap: under the real look `RealSky` sets the ambient (DayCycle's dials don't reach it).
- **The light, the Fable pass** (#2163): RoomLight by day (#2176; `shadow_set`: the shadow atlas holds 64); hole shafts film's way in dusty air (the `hole_*` dials); the rig `tools/lighting_bakeoff/`. Each building's **lighting plan** is in its plan (`lighting.plan`; cinematography.md §4): all six pass by day, fail by night (#2250). **The street**: the twilight and the low sun (`sky.twilight_*`, `stars_few`, `light.dust_*`: the street's dust, gone indoors by `RealLook.indoors`). **Rooms**: a room has its own fill where its spec names it (`light.fills`: a probe each of the atlas's 64; the doctor's three lit rooms); windows hold through the twilight (`day_window_dusk`). **The funeral at dawn** (film 3): `tools/films/funeral.gd` (`--place --stills`: a region's stills), `GraveDressing`; failed both critic rounds (judge `2026-12-29_light_funeral`: the sun's shadows have no penumbra, the dawn one amber hue; #2250, 17). A day window's cone is never squeezed (`day_window_axis_max`, `day_steep`). **Next**: #2132's other films (Sean's calls, #2250); what the cone's critic left (judge `2026-12-29_light_cone`). Traps: a shut door gives no daylight; a lamp that casts no shadow lights through floors and walls; a dressing lamp's `light` is a height; the grain is `finish.mid_dip` till Sean picks; the pencils' dust is Sean's (#2250, 15); a man costs 0.5 GB in a region: name a moment's men (`--region-men`).
- **Over budget:** saloon B at night (#1799, GPU: bar room 4.36, gallery 4.60 at Sean's); the undertaker's embalming_shelves 9.6-11.8 (GPU).
- **The golden gate** (#2163; `docs/briefs/golden-gate.md`): nineteen views, each at its own frame of a fixed step. Approve view by view. A lot's Godot may sit idle at exit once its views are saved: stop it by id.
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
- **The hotel** (#1220, #1226, #2081; `hotel/` README): on lot 10 (15.7k members, cap 16k), walked to the gallery; plan and ChatGPT package (#2081; Sean sends it in ~5 days, 2026-12-20); quirks kept: ninth step, weeping chandelier, proud board; kit-dressed: porch, lobby, room 6 (the rest out for memory); `valley_peak_mb` back at 4,096, `kb_per_member_held` 15.0 (#2178). Next: the critic's night porch lamp, room light, cornice; ChatGPT's batch. Trap: fronts render in 40 m (lavapipe, 15 GB); prop sheets import lossless headless unless set (BC7).
- **The bank** (#2187; `bank/` README): three lab layouts built and checked (A 1.9k, B 1.9k, C 2.8k members), plan and ChatGPT package on A; waits on Sean's pick. Then: a library brick, `stone.gd`'s gaps (README), and memory (~31-46 MB; 11 spare).
- **The hotel** (#1220, #1226, #2081; `hotel/` README): on lot 10 (15.7k members, cap 16k), walked to the gallery; plan and ChatGPT package (#2081; Sean sends it in ~5 days, 2026-12-20); quirks kept: ninth step, weeping chandelier, proud board; kit-dressed: porch, lobby, room 6 (the rest out for memory); `valley_peak_mb` back at 4,096, `kb_per_member_held` 17.5 (#2121). Next: the critic's night porch lamp, room light, cornice; ChatGPT's batch. Trap: fronts render in 40 m (lavapipe, 15 GB); prop sheets import lossless headless unless set (BC7).
- **The bank, the blacksmith & farrier, the livery** (#2187, #2188 lot 15, #2189; each `<name>/` README): research, three lab layouts,
  the plan and ChatGPT package done for each (the bank's on A); all wait on Sean's pick (the livery's #2197), then a spec and a lot. Each needs
  25-46 MB and its props; the valley has ~11 MB left (#2121). The bank then: a library brick, `stone.gd`'s gaps. Traps: an earth floor has no
  member under it (a partition or a log wall's leaf there needs a girder or the buck); a partition stops 0.27 m under `levels.upper.top`;
  `livery_barn.gd` is lab only.
- **The Railroad Saloon, THE SILVER SPIKE** (#1285, #1286; `railroad_saloon/` README): built, on its lot, tested; its crowd is over the people budget (~2.5x) and the fall's worst frame over 100 ms (gameplay's). Not dressed: #1222.
- **Harlan's homestead** (#1126, #1160, `homestead/` README): look pass 1 merged (R3, R4 unapproved). Left: golden light, chimney courses, yard props.
- **The line shack** (#1250, PR #1267; `line_shack/` README): in No Justice from its spec. Not built: patches, shutter, guys.
- **The undertaker's** (#1174, `undertaker/` README): **plan B dressed and blind-reviewed** (#1857, #1864, #1897; leftovers #1904, after slice); `replan/` (walker, film, dress check). Painted letters: `tools/textures/painted_letters.py` (free). Traps: a dressing `tilt` leaves a kit prop's footing on its old bottom (`stood_up`); racks one coffin a column; door-kind members don't carry each other (load path).
- **The barber's** (#2049, #2105, #2118, `barber/` README): on lot 13, dressed. Front 5,155 draws, 4.08-4.30 ms at Sean's,
  shop 3,334 (README "The wood's shadows joined"; `Structure.wood_shadows`, `--shadow-ab-wood`). Traps: a PropBatch cell
  builds whole (~250 ms): a late join hitches; `Stair.build`'s posts short on a sloped stringer; no shadows on a lamp lit
  all day; a view ~50 min a process.
- **Stone and lime from scans** (#928, #1522; LAYOUT "Stone and lime"): S1, PL1 new/few/old, PL2 new/few approved; PL2 old after
  slice. Traps: judge on the GPU runner; a sine hash on a lattice differs across triangles on the GPU (use `hi()`); never give
  `gpu_render.py run` the requests/render/<name>.txt itself (it empties it).
- **The valley's ground and scatter** (#891, #962; LAYOUT "src/world/town_layout.gd"): re-bake `tools/textures/valley_ground_map.gd`
  when valley.json changes. **Trap (#1266):** a scan's `.import` keeps `mipmaps/generate=true`.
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
  context); `wear_debug`
  recompiles every shader; rooms on the GPU (lavapipe ~20 min a view).

- **Mixed widths** (#1707): an entry's `board_mix` (`PropKit.mixed_boards`). Trap: wider members overload floors; narrower overrun the hotel's 16k.
- **Joints shut** (#1725): `joint_close`. Trap: a gap over 4 mm brings the moiré back (valley only).
- **The daylight look** (#1639, its dials in `real_dials.json`). Trap: a lab variant must put back only its own look dials (LookPreset.reset undoes RealLook's AgX and SSIL).
- **Sun shafts and dust** (#1576, #1669; LAYOUT "src/render" "Sun shafts"). Traps: judge on the GPU runner; the tone curve bleaches a bright beam white; `--sun-dust-parts=debug3` for depth.
- **Instance uniforms** (#1260; LAYOUT "src/render"): only the shaders in `test_instance_uniforms.gd` may declare one. GL crash: #1634.

## Traps
- **The drawn smoke's memory** (#1788): the drawn valley peaks ~17.5 GB under lavapipe on CI (~7 GB llvmpipe's JIT'd shader
  variants; local runs ~14 GB, no private cast); `build.yml` adds 8 GB swap; a PR touching a shader runs it (test_map's
  `drawn_smoke`). Read its `memory peak` in the run's summary before a shader merge.
- The sky: LightFinish's quad (sorting -1000) wipes any transparent sorted before it; a sky shader reading POSITION
  re-lights on every move; the valley's sun stands in the north at noon (-Z).
- **The GPU runner** (#1411, docs/layout/ci.md): `tools/gpu_render.py shots|golden|film|bench|run` sends a job to a
  Runpod pod (real NVIDIA Vulkan). ~15-35 min a round trip, ~$0.03-0.11 a job; a failed xvfb present hangs it to 60 min, a pod without NVIDIA's graphics libraries fails in 30 s: rerun. Only films, a look's final judged round,
  and night, lamplight, sky, materials (#1565); working rounds on software. Cap $44/month: `config/gpu_budget.json`;
  who spent what: `python3 tools/gpu/ledger.py show`.
- One lavapipe render at a time, nothing heavy beside it (tests included): the valley ~14.7 GB; a lab's region (#1615,
  `--region=`) ~9.6-11.6 GB. A golden view ~4-7 min after its lot's load; all nineteen ~2 h (`--lots=`, `--only=`).
- Start with `--game-args=--real`: switching the real look on at runtime crashes lavapipe. Needs
  `mesa-vulkan-drivers` (or `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json`), or Vulkan falls back to OpenGL.
- Moving the clock re-blends the look (a bridge `set` before `time` is lost); wait ~5 s after a clock jump
  before a screenshot. Try dials with `screenshots.gd --variants=` (one load).
- A data texture with alpha needs `process/fix_alpha_border=false`. After a local import the Studio men's
  `.import` stubs fill in: keep them out of commits but filled locally, or the men draw white.
- The valley's views: `tools/textures/valley_ground_shots.sh OUT`. A drawn perf_bench's first load compiles every shader.
