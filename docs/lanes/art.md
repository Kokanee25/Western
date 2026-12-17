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
  "src/render"). Passing woods: R1 (all ages), C1, F2. Approved paints: `painted_white_lap`,
  `painted_green_trim`, `painted_buff_drop`, `painted_pale_tg`, `painted_pale_tg_green` (all ages),
  `painted_oxblood_batten` (few, old). Buildings take finishes by name. Floors and furniture (#825):
  `floor_fir_worn` FL1 (all ages; feet's wear from the building's traffic map), `furniture_oak` FN1 (all),
  `furniture_painted_pine` FN2 (new, few); `furniture_walnut` FN3 parked (top clouds, no walnut figure).
- **Our own sky** (#918; LAYOUT "src/render" "The real sky"): `RealSky`, dials `config/looks/real_sky.json`. Weather (#947) after the slice.
- **Over budget:** saloon B at night (#1799, GPU: bar room 4.36, gallery 4.60 at Sean's); the undertaker's embalming_shelves 9.6-11.8 (GPU).
- **Goldens stale on main** (69 of 84 fail; the gun's pose): re-approve view by view, never in a blanket.
- **Judges decide** (Sean, #721): materials judge (`tools/material_judge.py`,
  `docs/concept/judge/MATERIAL.md`): a swatch passes at "game" or better with no tile tell. Cheap judge
  (`critic.py cheap`, `--refs=<Studio>/references`) for whole views. Judges vary about a grade run to run.

## Open
- **Main Street dressed** (#1304): `ValleyStreetDressing` (`config/valley_street.json`); width on #1307.
- **Buildings in mission order** (#765): the doctor's, the jail (#811) and the store's steps 1-3 (#858; its cellar 5.4 ms
  over; the rear wing and brackets are Sean's) done; each building's README in `experiments/building_lab/<name>/`.
- **The church** (#1203, `church/` README r7): open truss nave. Open: #1217 (ceiling), #1202 q2 (pews).
- **The hotel** (#1220, #1226, #1247; `hotel/` README): layout A and kitchen wing in the lab (15.7k members, cap 16k); P7-P9 approved; not on its lot till #1227. Next: P7's far hue, dressing, plaster #1225.
- **The Railroad Saloon, THE SILVER SPIKE** (#1285, #1286; `railroad_saloon/` README): built, on its lot, tested; its crowd is over the people budget (~2.5x) and the fall's worst frame over 100 ms (gameplay's). Not dressed: #1222.
- **Harlan's homestead** (#1126, #1160, `homestead/` README): look pass 1 merged (R3, R4 unapproved). Left: golden light, thinner pines, chimney courses, yard props.
- **The line shack** (#1250, PR #1267; `line_shack/` README): in No Justice from its spec. Not built: patches, shutter, guys.
- **The undertaker's** (#1174, `undertaker/` README): **plan B dressed and blind-reviewed** (#1857, #1864, #1897; leftovers #1904, after slice); `replan/`: walkthrough.py, walker.py (valley walk, film), dress_check.py, blind_review.md. Signs with no painted letters: `tools/textures/painted_letters.py` (free). Traps: a dressing `tilt` leaves a kit prop's footing on its old bottom (`stood_up`); racks one coffin a column; door-kind members don't carry each other (load path).
- **Stone and lime from scans** (#928, #1522; LAYOUT "Stone and lime"): S1, PL1 new/few/old, PL2 new/few approved; PL2 old after
  slice. Traps: judge on the GPU runner; a sine hash on a lattice differs across triangles on the GPU (use `hi()`); never give
  `gpu_render.py run` the requests/render/<name>.txt itself (it empties it).
- **The valley's ground and scatter** (#891, #962; LAYOUT "src/world/town_layout.gd"): re-bake `tools/textures/valley_ground_map.gd`
  when valley.json changes. Left: bonsai-pad clumps, pale far ground. **Trap (#1266):** a scan's `.import` keeps `mipmaps/generate=true`.
- **Saloon B, the corner saloon** (#772, #886; `saloon_b/` README, `test_building_saloon_b.gd`): 6,937 members (#1644); valley
  bodies near Jolt's 32,768. Open with Sean: the roof; the cellar in the valley
  (#695). Traps: RECIPE "A two-storey building under trusses"; `reduce.py` rewrites the vram signs' `.import` files short.
  **Built as A2** (#1917, #1912; `replan_a2.py`, traps in walk/README "A2 as built"). S5 (#1030) waits.
  **At night** (#1768, #1786; README "At night"): pools round the lamps (`light.lamps`), the three hung lamps over the card
  tables shaded in two passes (`OilLamp.shadow_halves`), the walls' at a third reaching 3 m, the gallery one pool. Traps: the
  corner doors' two lamps light the barkeep's hail (`SightLight`, test_saloon_room): no dimmer than 0.8. Over budget: #1799.
  Measure headless first: `night_lights.gd` + `night_pools.py`. `render_frame.gd`: `bar_night`, variants `day=`, `look.<address>`.
- **The two shared systems** (#953, Sean 2026-12-05; briefs merged by #1579): `docs/briefs/bounce-light.md` (RoomLight grown into
  each room's bounce; B1-B4 done. **On for good** (B4, #1638): `Settings.room_light` true, on = it and the real look
  (`--room-light=off` the before), every spec with `light` fills from its own light (`RoomLight.SPEC_BOUNCE`). Traps: only the old SaloonBuilding has a `RoomHaze`; a lab render without
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` falls back to OpenGL quietly) and `material-layers.md` (one
  wear context a building, eight layers in one include; #1556 walls and #964 FL1's haze, FN1's pores are its first users).
  M1 (#1631) `WearContext`; **M2 (#1556)** inside walls (`wl_walls`, `--wear-walls=off`), Sean's look on #1767. **M3 (#964) merged** (PR #1772): `wl_floor`, `wl_furniture_dust`, `wl_oak`, the wear atlas; plan map alone;
  `--wear-m3=off` the before. **Floors (#1790, #1818):** `config/wear_layers.json` `floors` m3 (on) | r1 | r2 | r3 (`--wear-floors=`); Sean's pick on #1834
  (r3: boards each their own tone, LAYOUT "src/render"; the drawers' dashes were the oak's ray flakes).
  Trap: kit props share one town-wide material (`PropKit.lib_material`): no wear context reaches them (tops' dust, hands). **Footfall (#1760):** the floors' feet are baked
  from the town lived (`tools/footfall.sh`, ~2 min; re-run after rooms, furniture or routines change); the jail keeps the guess. Traps: scan_wood only (plaster's
  rubble_stone not yet); 8 sources (stoves first); a `wear_debug` switch recompiles every shader; a room on lavapipe ~20 min a view: panels on
  software, rooms on the GPU (a pod may be 2x slower: ~45 min).
- **A lighting rig shared by every building** (#2019, from the props lane; audit in `docs/briefs/buildings/barber-plan.md` "Lighting audit"): five lamp paths with three defaults, fill and shadows tuned per building; proposed steps R1 rules file and check, R2 one lamp path (gameplay), R3 a fill probe a room, R4 the shadow rule (saloon B, hotel, undertaker first), R5 new buildings from their plans. Waits on Sean (#2019's issue).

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
  Runpod pod (real NVIDIA Vulkan). ~15-35 min a round trip, ~$0.03-0.08 a job; a failed xvfb present hangs it to 60 min: rerun. Only films, a look's final judged round,
  and night, lamplight, sky, materials (#1565); working rounds on software. Cap $30/month: `config/gpu_budget.json`;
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
