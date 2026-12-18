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

## #2047's pieces (ChatGPT's barber set, merged 2026-12-18 after its review)

Placed from `main`: both tubs, the bath heater and the cold tank (batch B1), the barber's card
(`barber_prices`, in the kit's `price_board`'s place), The Lark (`barber_clock`, the plan's `wall_clock`'s
place), three prints on the waiting wall (the river bather is Sean's call: not hung), and the pole on the
walk's street edge between the show window and the door (`config/valley_street.json`). Still waiting in
`dressing.waiting` (sent back to be fixed): the two barber chairs, the two dressing cases, the mug case and
the barber's washstand; the razors, hone, strop and mugs go with the cases.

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
