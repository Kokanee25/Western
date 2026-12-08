# Art lane: current state

Branch `claude/art-…`; files in CLAUDE.md "How we work". Replace your lines at the end of a session; no
history (`docs/status/`, the PR). Keep under 10 KB (a test fails the build over 12).

## Where the look stands
- **Realistic, graded like the period** (Sean 2026-12-08, #1746: not toward RDR2; the look bible
  `docs/concept/look-bible/`). Period grades A Remington, B albumen, C Bierstadt (`config/looks/grade_*.json`,
  `Settings.period_grade`, `--grade=`), off until Sean picks on the waiting issue; next, the judges re-pointed at the bible.
  Render grades in the valley, never the old test street: saloon B's `render_frame.gd` variants `grade=0..3` (`street_golden`, `bar_room_night`, `man_close`), the church's `render_valley.gd -- --grade=NAME`. Retired: `docs/briefs/red-dead.md`. The real
  look (`RealLook`) is the default (#641); N turns it off; goldens exist in both looks (`<view>_real`).
  Day exposure blended by the sun (`config/looks/real_light.json`). SDFGI off (#643).
- **Material library** (`config/material_library.json`, `SamplePanel`, `scan_wood.gdshader`; LAYOUT
  "src/render"). Passing woods: R1 (all ages), C1, F2. Approved paints: `painted_white_lap`,
  `painted_green_trim`, `painted_buff_drop`, `painted_pale_tg`, `painted_pale_tg_green` (all ages),
  `painted_oxblood_batten` (few, old). Buildings take finishes by name. Floors and furniture (#825):
  `floor_fir_worn` FL1 (all ages; feet's wear from the building's traffic map), `furniture_oak` FN1 (all),
  `furniture_painted_pine` FN2 (new, few); `furniture_walnut` FN3 parked (top clouds, no walnut figure).
- **Our own sky** (#918, under the real look; LAYOUT "src/render" "The real sky"): `RealSky`, physically based (sun,
  moon by date with day 1 full, stars), lights the world from it, one sheet of cloud (`RealSky.set_coverage`), the far land.
  Dials `config/looks/real_sky.json`. Weather (#947) is after the slice.
- **Over budget:** saloon B's gallery 7.5 ms render CPU at Sean's (lavapipe; 5.6 before #1644); the undertaker's embalming_shelves 9.6-11.8 (GPU).
- **Goldens stale on main** (69 of 84 fail; the gun's pose): re-approve view by view, never in a blanket.
- **Judges decide** (Sean, #721): materials judge (`tools/material_judge.py`,
  `docs/concept/judge/MATERIAL.md`): a swatch passes at "game" or better with no tile tell. Cheap judge
  (`critic.py cheap`, `--refs=<Studio>/references`) for whole views. Judges vary about a grade run to run.

## Open
- **Main Street dressed** (#1304): `ValleyStreetDressing` (`config/valley_street.json`); width on #1307.
- **Buildings in mission order** (#765): doctor's office done, in his paints (`experiments/building_lab/doctor/`,
  `RECIPE.md`); **the jail done** (#811, steps 1-6; `experiments/building_lab/jail/` README, on its valley lot).
  **The general store (#858): steps 1-3 done**
  (`store/` README; its cellar 5.4 ms over; the rear wing and the brackets are Sean's calls).
- **The church** (#1203, `church/` README r7): open truss nave. Open: #1217 (ceiling), #1202 q2 (pews).
- **The hotel** (#1220, #1226, #1247; `hotel/` README, `make_spec.py`): layout A and the kitchen wing built in the lab (15.7k members, cap 16k); P7-P9 approved; Not on its lot till #1227. Next: P7's far hue, the dressing (prop lab), plaster #1225.
- **The Railroad Saloon, THE SILVER SPIKE** (#1285, #1286; `railroad_saloon/` README): built, on its lot, tested; its crowd is over the people budget (~2.5x) and the fall's worst frame over 100 ms (gameplay's). Not dressed: #1222.
- **Harlan's homestead** (#1126, #1160, `homestead/` README): look pass 1 merged (R3, R4 unapproved). Left: golden light, thinner pines, chimney courses, yard props.
- **The line shack** (#1250, PR #1267; `line_shack/` README): in No Justice from its spec. Not built: patches, shutter, guys.
- **The undertaker's** (#1174, `undertaker/` README): built, cellar dug (`CellarDig`), props in. Grim (#1187): `PastStains`, CellarHaze. Damp: Sean (#1197); trim wants `painted_black_trim`. **Cellar lit** (#1502): `CellarAmbient` (`light.cellar_fill`), `CellarSeal`, flags in `courses`, RealLook `ssao_light_indoor`. Bounced by room (B1). Left: the floor's own stone (#928).
- **Stone and lime from scans** (#928, #1522; LAYOUT "Stone and lime"): S1, PL1 new/few/old, PL2 new/few approved; PL2 old after
  slice. Traps: judge on the GPU runner; a sine hash on a lattice differs across triangles on the GPU (use `hi()`); never give
  `gpu_render.py run` the requests/render/<name>.txt itself (it empties it).
- **The valley's ground and scatter** (#891, #962; LAYOUT "src/world/town_layout.gd"): re-bake `tools/textures/valley_ground_map.gd`
  when valley.json changes. Left: bonsai-pad clumps, pale far ground. **Trap (#1266):** a scan's `.import` keeps `mipmaps/generate=true`.
- **Saloon B, the corner saloon** (#772, #886; `saloon_b/` README, `test_building_saloon_b.gd`): 6,937 members (#1644); valley
  bodies near Jolt's 32,768. Good indie (bar room) / cheap indie (corner, stage). Open with Sean: the roof; the cellar in the valley
  (#695). Traps: RECIPE "A two-storey building under trusses"; `reduce.py` rewrites the vram signs' `.import` files short.
- **Stone and lime from scans** (#928, #1522; LAYOUT "Stone and lime"): S1 approved new/few/old, PL1 new/few/old, PL2 new/few
  (judge `2026-12-04_stone_scan_r5`); drawn in the jail, the doctor's chimneys, the undertaker (its cellar a PL2 region). PL2 old
  fails check 3 (after slice). Traps:
  judge on the GPU runner (`tools/shots_to_jpg.gd` after the lab); a sine hash on a lattice differs across triangles on the GPU
  (use `hi()`); `gpu_render.py run FILE` must not be given requests/render/<name>.txt itself (it empties it).
- **The valley's ground and scatter** (#891, #962; LAYOUT "src/world/town_layout.gd"): scanned ground from a map baked from
  valley.json (re-bake `tools/textures/valley_ground_map.gd` when it changes), ruts, bunch grass, sage, pines, cottonwoods. Cheap
  judge `2026-11-15_valley_land2_r2_cheap`: roads good indie, streets cheap. Left: bonsai-pad clumps, pale far ground. **Trap
  (#1266):** a scan's `.import` must keep `mipmaps/generate=true` or the ground swims (the other scans, plaster, rock, wood, have none).
- **Saloon B, the corner saloon** (#772, #848, #884, the stage #902, step 3 #886): `experiments/building_lab/saloon_b/` README,
  `tests/test_building_saloon_b.gd`. 6,937 members (#1644); valley bodies near Jolt's 32,768 (the jail and store need the guard raised or
  members put to rest). Open: the roof (Sean), the cellar in the valley (#695). Doors swing clear (`Checks.door_swings`, `test_building_doors.gd`, #1266). Traps: RECIPE "A
  two-storey building under trusses"; `reduce.py` rewrites the vram signs' `.import` files short (restore from git).
- **The two shared systems** (#953, Sean 2026-12-05; briefs merged by #1579): `docs/briefs/bounce-light.md` (RoomLight grown into
  each room's bounce; B1-B4 done. **On for good** (B4, #1638): `Settings.room_light` true, on = it and the real look
  (`--room-light=off` the before), every spec with `light` fills from its own light (`RoomLight.SPEC_BOUNCE`). Traps: only the old SaloonBuilding has a `RoomHaze`; a lab render without
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` falls back to OpenGL quietly) and `material-layers.md` (one
  wear context a building, eight layers in one include; #1556 walls and #964 FL1's haze, FN1's pores are its first users).
  M1 (#1631): `WearContext` on each building's library copies; `wear_layers.gdshaderinc` (use pass, traffic, paint's peel and
  dust, moved); `wear_debug N` shows the masks. **M2 (#1556): layers 4-6 on the inside walls and ceilings** (`wl_walls`; the
  inside finishes' copies keyed `/in`; dials `config/wear_layers.json`; `--wear-walls=off` the before; bridge `wear_gain`).
  Sean's look on its waiting-on-Sean issue; next M3 (#964, with the wear atlas). Traps: scan_wood only (plaster's
  rubble_stone not yet); 8 sources (stoves first); a `wear_debug` switch recompiles every shader (minutes on lavapipe);
  tuning live under lavapipe is ~1 fps: `wear_gain` and a 6 s wait between shots (the eye adapts).

- **Mixed widths** (#1707, `undertaker/results/2026-12-08_wide_boards/`): an entry's `board_mix`, an inside member's boards
  each its own width, the member as wide as before (`PropKit.mixed_boards`; R1, P4, P10). P10 `painted_white_wide` (few; game, no yardstick): the
  workroom and lumber partition. Trap: wider members overload floors; narrower overrun the hotel's 16k. Open: the ceilings' moire (not the
  wood shader at bisect 0, AO, SSIL, warp, dust, nails, overlap; dots in columns, likely the joists); floors' widths.
- **Building sizes** (#1640): Saloon B 12.80 m (#1644). Trap: a place by a lot's numbers moves when the lot's edge does.
- **The daylight look** (#1639, `undertaker/results/2026-12-07_daylight/`): real_dials SSAO 0.5/1.8, SSIL 5/1.2, glow 1.15/0.2;
  indoor eye 2.8; `sun_patch_gain` 3.5; library `rough_min` (FL1 0.9, P5/P6 0.86); beaded boards' lines filtered. Left (next step):
  the ceilings' fine moiré (#1725).
  Trap: a lab variant must put back only its own look dials (LookPreset.reset undoes RealLook's AgX and SSIL).
- **Building sizes** (#1640, `docs/reviews/2026-12-building-sizes.md`; #1644-#1650). Trap: a place by a lot's
  numbers (`main@x`) moves when the lot's edge does.
- **The daylight look** (#1639, `undertaker/results/2026-12-07_daylight/`): real_dials SSAO 0.5/1.8, SSIL 5/1.2, glow 1.15/0.2;
  indoor eye 2.8; `sun_patch_gain` 3.5; library `rough_min` (FL1 0.9, P5/P6 0.86); beaded boards' lines filtered. Left (next step):
  the ceilings' fine moiré, the dark partition, wide workroom boards (needs `_finish` horizontal: gameplay's file).
  Trap: a lab variant puts back only its own dials (LookPreset.reset undoes RealLook's AgX and SSIL).
- **Sun shafts and dust** (#1576, #1669; LAYOUT "src/render" "Sun shafts"): `SunShafts` beams through every building's
  doors, windows, holes and board gaps, motes in them; dust from the wear context. B pass (#1669): boxes split where
  their cells' runs differ, clumps with clear air, the floor's hue (`shaft_warm` 0.8), motes held in their own box.
  Traps: judge on the GPU runner (lavapipe ~40 min a saloon view); the tone curve bleaches a bright beam toward white;
  RoomLight's patches come after the cast (the tint is re-read every 0.5 s); `--sun-dust-parts=debug3` for depth.
- **Instance uniforms** (#1260; LAYOUT "src/render"): only the shaders in `test_instance_uniforms.gd` may declare one. GL crash: #1634.

## Traps
- The sky: LightFinish's quad (sorting -1000) wipes any transparent sorted before it; a sky shader reading POSITION
  re-lights on every move; the valley's sun stands in the north at noon (-Z). Poly Haven is blocked here.
- **The GPU runner** (#1411, docs/layout/ci.md): `tools/gpu_render.py shots|golden|film|bench|run` sends a job to a
  Runpod pod (real NVIDIA Vulkan). ~15-25 min a round trip, ~$0.03 a job. Only films, a look's final judged round,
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
