# The barber's & bathhouse (#2049): lot 13, built from its plan

Art lane, branch `claude/art-barber-build`. Built straight from the written plan
(`docs/briefs/buildings/barber-plan.md`) through the building pipeline (`docs/briefs/building-pipeline.md`).

| File | What |
| --- | --- |
| `make_spec.py` | writes `config/buildings/barber.json` (run it, never hand-edit the JSON): plan x → local x, the frame, rooms, lamps, dressing |
| `render_valley.gd` | the judge's views, in the valley (`xvfb-run -a godot --rendering-driver vulkan -s res://experiments/building_lab/barber/render_valley.gd -- --out=DIR [--views=a,b] [--hour=H]`) |
| `tests/test_building_barber.gd` | destructible, stands, built right, people fit and every room used, the lamps and the dressing |

The lot faces south: local x runs from the **east** front corner westward, so local x = 6.1 − plan x and a
plan facing f is (360 − f) % 360.

## The spec against the plan (where it differs, and why)

- **A storey and a half, not the doctor's loft.** 20 ft wide with a 9/12 roof on the plates gives 2.0 m at
  the ridge only: no room for a man to live in. His room has 4 ft 6 in knee walls (the Railroad Saloon's
  pattern): 2.0 m+ over the middle 3.4 m, collars 0.3 m under the ridge. The front gable keeps the plan's look.
- **The stair to his room** runs up the shop's west (alley) wall behind a boarded box (`stair_box`); 18 risers
  of 8 in, 8½ in going, 1.0 m wide; the well is cut in the upper floor to keep 2 m headroom over every nosing.
  No newel posts or rail: `Stair.build`'s posts come out short on a sloped stringer (a gameplay bug, not
  fixed here), so the box carries the open stringer instead.
- **Bath 1's door is off the heater room.** The plan's passage (east) only reaches bath 2; bath 1 (on the
  alley) gets its door in the heater room's front wall. Tub 1 lies along the alley wall, its window high over it.
- **The heater** is on the back wall of the heater room (the plan's own point: not under the walk);
  `config/valley.json`'s `walk.why` now says so.
- **The walk** stops at the building (the doctor's precedent): `span` 88.4–94.525 (the siding 25 mm past the frame keeps the alley 1.2 m), the side yard (10.3 m) open.
- **His lamp** is on the front gable wall upstairs; the shop's two wall lamps are on the alley (west)
  wall, off the dressing cases' spots; the hung lamp over the chairs and the heater room's lamp are
  the plan's two shadowed lamps; the heater room's is unshadowed here: lit all day (5-19), its six shadow passes
  put the street front at 4.41 ms render CPU at Sean's (budget 4.0). Only the hung lamp casts shadows (17-19).
- **The sign** sits 4.45-5.05 m up (lower, the awning hid it from the street), the gable sign with real letters (`SignArt.letters("BARBER")`, painted by
  `FacadeArt._paint_letters`): `SpecBuilding._gable_sign` now paints a gable sign's letters when the game
  has them (only the barber's does today).

## #2047's pieces (ChatGPT's barber set)

All placed from `main` (batch B1; `dressing.waiting` is empty since #2060): both tubs, the bath heater and the cold
tank; the barber's card (`barber_prices`), The Lark (`barber_clock`), three prints on the waiting wall (the river
bather is Sean's call: not hung) and the pole on the walk (`config/valley_street.json`); and since #2060 (their
fixes PR #2061, look PR #2067) the two chairs, the two dressing cases, the mug case and the barber's washstand. On
the cases' marble: four razors, the hone, a strop laid flat (`roll`: a loose prop can't hang from the chair yet),
two regulars' mugs, bay rum on each raised side slab; sixteen mugs in the case's twenty holes. **The washstand and
mug case stand 0.65 and 0.2 m nearer the front than the plan's** (z 5.95, 5.2): at 6.6 the stair box's end left the
barber 0.4 m to stand in (the walker couldn't reach `wash`). The chair's footstool brass top is #2077's.

## Finishes by room (#2060, the critic's round 1 (2))

From the library's passed entries, by each wall's ground stretch (`outer(ground=...)`) and partition side, mapped
in `materials.surfaces` ahead of the general `/in_ground/`:

| Room | Walls | Entry |
| --- | --- | --- |
| shop, the stair box's shop side | wainscot to 0.9 m (`dado`: pine grained walnut), grey-green beaded boards over (`shop`) | `fine_walnut_tg`, `painted_pale_tg_green` |
| baths, the passage, the heater wall's bath side | limewash on wide plain boards (`wash`) | `painted_white_wide` |
| heater room | bare sawn boards (`bare`) | `rough_pine_batten` |
| his room | as before (pale cream) | `painted_pale_tg` |

The plan's use table is per room; the game keeps one `use` a building (WearContext), so smoking 0.35, damp 0.5,
clean 0.7 are the rooms' numbers weighted by floor area (the traffic the shop's 0.7, `materials.wear`). Per-room use
is a follow-up (WearContext). The yard window's sill went up to 1.0 m (head unchanged) over the wainscot's cap.

**The baths**: a towel on each room's pegs (`over`: a towel on a named member, here a peg), the chair, the pail and
the mat; the heater room's towel shelf at 1.25 m and its lamp lit at dusk (it burned in full sun). **Not in the kit
(follow-ups for the props lane):** each tub's nickel cock, waste plug and chain; the pipes from the heater's tank
through the bath rooms' wall to each tub; a soap dish; a bath mirror; the strop as cloth hung from the chair; the
heater upright (#2047's).

**The ridge** (#2060, his room's "sky at the gable peak"): a tight roof's boards (`levels.roof_tight`) were laid up
each slope to the rafters' bottom-line apex, but they sit on the rafters' tops, so the last board stopped
`rafter depth x sin(pitch)` (8 cm) short of the middle each side: a 17 cm slit along the ridge, split by the ridge
board. `SpecBuilding._rafters` now runs them on to the ridge (the church's and the Railroad Saloon's too, their
tests passing).

## Folk

`config/valley_folk.json`: `barber_walk` stands on the walk before the door; `barber_chair` is the
shop's `shave_1` use point for Cassius by day. He has no body or model yet (Day 1: no stand-in), so
nobody is placed on it: that is the characters lane's.

## Judged (2026-12-18)

- **Walked** (`tools/walk_rooms.gd --only=barber --quick`): every room and use point reached from the street door, no
  stuck spots, no narrow doors, no blocked swings; the stair to his room up and down. The back steps fail in the lab
  only (its ground is flat; their foot stands on the valley's, 0.44 m up). Fixed on the way: bath 2's door opened
  into the 1 m passage and shut it (it opens into the bath room now); the broom stood in the passage door's swing.
- **Render CPU** (`render_valley.gd --cpu`, lavapipe x0.65 for Sean's core, by day with the town's folk): shop 3.59,
  bath 1 3.17, bath 2 1.58, heater 1.92, his room 2.81, street 3.83, yard 4.04, front 4.41-4.80 (folk walk in and out
  of it: 6,600-8,100 draws). The two GPU pods disagreed twentyfold (A4000 0.27-0.50 ms a view, A5000 2.4-8.2), so
  they settle nothing. Without folk (`--no-folk`), the front 4.44 with him and 3.18 with him hidden (`--hide-building`):
  his own share 1.26 ms, ~2,100 draws (the lab counts 258 draws for him, the doctor 570); the street 4.04.
- **The blind critic** (one round, GPU renders: `docs/screenshots/judge/2026-12-18_barber_r1/critic.md`): (1) sun
  through the roof boards' gaps upstairs: fixed, `levels.roof_tight` (#867); (2) every room the same cream boards,
  evenly lit; (3) the baths don't read as working (no cocks, pipes, towels, soap); (4) the heater a horizontal
  cylinder, the towels' shelf high; (5) the region's grey boxes behind the street views, the front dark at 20:30.
  (2)-(4) are the next step's (finishes by room, the bath fittings, #2047's fixes); (5)'s boxes are the render's
  region, not the game's.
- **GPU:** two jobs, $0.05 (lamplight) and $0.06 (the final round, day and lamplight).

## Render CPU, #2060 (lavapipe, `render_valley.gd --cpu --draws --no-folk`, this container)

The GPU bench of the valley's day street posted on #2049 failed (the pod passed its hour, its xvfb didn't start): no
real figure. Here, with #2047's pieces placed: the front **5.35 ms at Sean's** (8.23 x 0.65), 6,932 draws; the street
**4.95**, 6,452. Not comparable with #2049's 4.44 (another container); the draws are:

| View | All | Him hidden | His shadows off | His furnishings hidden | The sun's shadows off |
| --- | ---: | ---: | ---: | ---: | ---: |
| front | 6,932 | 4,469 | 4,685 | 5,415 | 6,363 |
| street | 6,452 | 4,224 | 4,750 | 5,103 | 6,052 |
| shop (inside) | 4,600 | 2,936 | 3,259 | 3,270 | 4,157 |
| shop_stair | 3,082 | 1,408 | 1,596 | 1,657 | 2,910 |

**Where his draws go:** ~2,460 on the front, ~90% of them shadow passes: the sun's two splits and six RoomLight sky
spots (each window and glazed door, shadowed by day, `day_window_shadows`), each drawing every caster in its cone.
His furnishings are ~1,500 of them: the building's own boards already cast as one merged shadow mesh (Structure),
but ChatGPT's pieces (`pbr:` atlases) and the loose props don't join PropBatch's cells ("only materials that look
the same in any mesh's space"), so each member batch and each mug, razor and bottle casts in every pass. **The
fix that fakes nothing:** a cell's shadow mesh takes every resting prop's geometry whatever its material (a shadow
has none), the prop's own meshes then drawn without casting until it leaves; the shadows stay exactly what they
were. That's PropBatch's (art's `src/props/`), the next step (#2060's handover).


## Props' shadows joined, #2105 (lavapipe, `render_valley.gd --cpu --draws --no-folk`; `--shadow-ab`)

**What #2060 read wrong:** ChatGPT's `pbr:` pieces already joined PropBatch's cells (an opaque StandardMaterial3D
joins). The census (`--draws`' "his casters by owner") of what of his cast on its own: the building's own boards
(79 batches, `scan_wood`), kit props in library woods (22, `scan_wood`), glass and loose props' models (21: the mugs,
razors, bottles, never in PropBatch), the dressing's StaticBatch (12), lamps' chimneys, mirrors. `scan_wood` warps
each board in its vertex stage, in its batch's own space (its axes and origin): moved into a cell its shadow would
change, so those stay as they are.

**Done:** (1) PropBatch takes any resting prop's meshes: GlassProp and LooseProp join (once, on the frame they first
find their footing, with the kit props: one build of the cell), an opaque part by its material, any other's shadow
in the cell's shadow-only mesh, culled as its material culls, the prop's own mesh drawn without casting
(`PropBatch.shadow_cull`: never where the material changes the shadow). In the barber's no part takes that last path
(0: what doesn't join by its material is warped wood, glass or a mirror); his glass and loose props join by their
materials. (2) RoomLight's window spots cast from `ALL_BUT_WALLS`, as the sun does: the far lamps' shadow meshes
(each structure's and cell's) are copies of the batches, drawn again in every spot's pass.

| View | Draws before (#2060 / this container) | After | Render CPU at Sean's, after (one run) |
| --- | ---: | ---: | ---: |
| front | 6,932 / 6,935 | 6,517 | 4.52, 4.15 (two runs), 3.98-4.24 (one process) |
| street | 6,452 / - | 6,055 | 3.95 |
| shop | 4,600 / - | 4,318 | 3.19-3.44 |

**Run to run the render CPU moves ~0.4 ms here** (the same build: 4.52 and 4.15 on the front), and ~0.25 ms
between two measures in one process, so a 400-draw cut (~0.2 ms by the barber's own share, 1.26 ms for ~2,460
draws) doesn't show in one run. In one process (`--shadow-ab`, grain, shimmer and TAA off, 6 frames each): the
front joined 3.98-4.24, the spots back on every layer 4.46 (+160 draws), the glass and loose props out of their
cells too 4.78 (+480 draws; a little over the old code: leaving also releases them from StaticBatch).

**The same pictures:** averaged frames in one process, inside (the shop, no clouds): two measures of one state
differ at 5 pixels; the spots' mask at 28 and the glass and loose props' join at 13, all at the one flickering spot
(44-46, 233) every pair shares. The front: only the clouds differ. (Every kit prop out of its cell, the join that
was there before #2105, differs along the cases' counter edge on the right wall, 3,416 pixels: not looked into.)

**What's left over 4.0 at Sean's:** the front, by ~0.2-0.5 (noise as wide). The next cut that fakes nothing is
the building's own: its 79 `scan_wood` batches each cast in the sun's two splits and six window spots (~600 draws).
Batches in one frame with the same warp dials (`warp_gain`, `joint_close`) could cast as one shadow-only mesh drawn
with `scan_wood`'s own vertex stage (the warp the same), zeroed per member as PropBatch zeroes a prop. That's
`Structure`'s batching (gameplay's file): with Sean's word (#2105's handover).

Traps: a cell's build is ~250 ms for the barber's 50 props (headless): a prop joining late hitches (GlassProp joins
once for that). Frames differ by grain and TAA: diff only averaged, grain-free frames in one process.

## The wood's shadows joined, #2118 (lavapipe, `render_valley.gd --cpu --draws --no-folk --shadow-ab-wood`)

**What the census found:** the barber's 76 `scan_wood` batches are all **instanced** (`_batch_inst`: shared boards
drawn as a unit board's instances, #1262), none merged by frame (`_batch_axes`, which #2105's note supposed); saloon B
has 80 instanced and 11 merged (in 7 frames: not worth joining). An instanced board's vertices come from its
instance's data, its unit board (segments, role) and three dials (`warp_gain`, `joint_close`; `raw_cut` its normals).

**Done (`Structure`, gameplay's file, Sean's A on #2117):** instanced batches of one shape and those dials cast as one
shadow-only MultiMesh of their instances (`WoodShadow`), drawn by one of their own materials; the batches draw
without casting. The barber's 76 cast through 15 shadows and 10 of their own; the valley region's 271 structures
45 shadows for 181 batches. A board out of its batch has its rows zeroed in the copy the frame its own mesh shows
(shot, broken: at once; heated, `soon`: when its batch is rebuilt without it); a batch taking a board the copy never
had (a cut's end) casts its own again. The copy is 80 B a board (the hotel 1.3 MB, 19.9 KB a member held to 20).

| View | Each its own (A, B) | Joined (A, B) | Render CPU at Sean's, own / joined (one process) |
| --- | ---: | ---: | ---: |
| front | 6,521, 6,681 | 5,155, 5,194 | 4.59, 4.22 / 4.30, 4.08 |
| shop | 4,318, 4,316 | 3,334, 3,334 | 3.50, 3.25 / 3.17, 3.08 |
| saloon B's bar (`saloon_b/render_frame.gd --cpu`, variants `wood_shadows=1/0`) | 3,057, 3,057 | 2,662, 2,659 | 2.50, 2.88 / 2.89, 2.48 (noise: not shown) |

The street wasn't run again (~50 min a view): the front's and shop's are the measure.

**The same pictures** (4 averaged frames a state, grain, shimmer and TAA off, A B A B): the shop, joined against own,
10-13 pixels differ over 2/255 outside what two frames of one state differ by (2 over 4/255, scattered), against
~56,000 inside it (something in the room moves frame to frame). The front's noise is the clouds (to the top of the
frame): no pixel test there.

**What's left on the front (4.08-4.30 at Sean's, around the 4.0):** the kit props' own `scan_wood` batches (22 casters:
merged in each prop's frames, not instanced), and the merged-by-frame batches of the buildings: each frame's batches
could cast as one mesh drawn by their material (the same vertex stage), at the cost of a merge with an index a frame.

Traps: one view a process, ~50 min under lavapipe (~6.6 s a frame); `--shadow-ab-wood` after `--cpu` measures 4 states
of ~5 min. `join_wood_shadows(false)` is the A/B's switch, not a setting: `-- --no-wood-shadows` for a run without.
