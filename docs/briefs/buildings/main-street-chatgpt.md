# Main Street, Salt Creek: the ChatGPT package (#2150)

Written by `tools/props/building_plan.py main-street` from the plan ([`main-street-plan.md`](main-street-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **7 new props in 4 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## Day 1: notice_post, wall_tent (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, Main Street, Salt Creek. Main Street of a Colorado silver camp on the railroad, 1882: frame false fronts and raised plank walks, a dirt street with ruts and droppings, freight wagons, saddle horses at the rails. Everything stands outdoors in sun, dust and mud.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB NOTICE_POST (id `notice_post`, 2 needed: the_crossing)
What: a post at the corner with broadsides and notices pasted on its board: the stage times, a sheriff's notice, a sale, a dance on payday.
Sources say: A notice post at a street corner of an 1880s Colorado camp: broadsides pasted in layers on a board. Period wood-type posters, all invented text.
Size: 62 cm wide (x) by 16 cm deep (z) by 230 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a 4 x 4 in pine post set in the ground, a pine board 2 by 3 ft nailed on it, paper broadsides and notices pasted and tacked over each other; the paper in layers: fresh on old, torn and curling, printed in black wood type (made-up notices: the stage, a sheriff's notice, a sale, a dance; nothing real).
Wear and age: weathered grey-brown, never new: sun-checked, dust in every crack, mud splashed to 40 cm, iron rusted where it's handled.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - post: pine, grain Y
  - board: pine, grain X
  - papers: paper
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: the crossing, 1-15 m (read at 1 m).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Main Street, Creede, Colo., June 1st 1892 (photograph) (1892-06): Raised plank walks with steps, signs projecting over the walk on brackets and nailed to the fronts, a crowd on the walks. https://www.loc.gov/pictures/item/2006690024/

JOB WALL_TENT (id `wall_tent`, 1 needed: far_end)
What: a wall tent with a board false front: a newcomer's eating house on the next lot, its flaps tied open by day.
Sources say: An 1870s-80s mining-camp tent business: a wall tent on a pole frame with a plank floor and a board false front, as Ingersoll describes Red Cliff's canvas hotel and tent-roofed shanties.
Size: 305 cm wide (x) by 370 cm deep (z) by 300 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a 10 x 12 ft canvas wall tent over a pole frame (ridge pole, uprights), a board false front with a door, a board floor, guy ropes to pegs; cotton duck gone grey-brown with smoke and dust, patched; the false front unpainted boards with a painted name area (the game letters it).
Wear and age: a season up: canvas stained at the eaves and sagging between poles, mud splashed up the walls, the front's boards checked.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - front_boards: pine, grain Y
  - frame_poles: pine poles, grain Y
  - ridge: pine pole, grain Z
  - floor: pine, grain Z
  - canvas: cotton duck
Breaks: the boards and poles crack along their grain; the canvas as one cloth piece (it burns fast).
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: the street's east end, 3-60 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - E. Ingersoll, The Crest of the Continent (1885): Silverton's mud and burro trains (1881), Red Cliff's fresh lumber, canvas hotel and Saturday-night crowds, plank walks. https://archive.org/details/ofcontinentcrest00ingerich
  - E. Ingersoll, Knocking Round the Rockies (1883): How a camp is built: tents on pole frames with board floors, shanties of loose boards, laundry on a pole. https://archive.org/details/knockingroundroc00inge

Hand it over, never install it: push only to a branch named chatgpt/main-street-day1 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 2: telegraph_pole, hanging_sign (7 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, Main Street, Salt Creek. Main Street of a Colorado silver camp on the railroad, 1882: frame false fronts and raised plank walks, a dirt street with ruts and droppings, freight wagons, saddle horses at the rails. Everything stands outdoors in sun, dust and mud.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB TELEGRAPH_POLE (id `telegraph_pole`, 6 needed: depot_end)
What: telegraph poles carrying the wire along the railroad and in to the depot.
Sources say: An 1880s railroad telegraph pole: one crossarm, four to six wooden pins with glass insulators, about 25 ft above ground.
Size: 180 cm wide (x) by 30 cm deep (z) by 750 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a peeled pine or cedar pole set 5 ft in the ground, a sawn crossarm with wooden pins and glass insulators; silver-grey weathered wood, green-glass insulators.
Wear and age: checked along its length, the foot dark with damp, a lean of a degree or two.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - pole: pine, grain Y
  - crossarm: pine, grain X
  - pins: oak, grain Y
  - insulators: glass
Breaks: the pole and arm crack along their grain; the insulators GlassProp (they shatter).
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: the depot and the town's north edge, 5-100 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - J. C. H. Grabill, Ox teams at Sturgis, D.T. (photograph) (1887-1892): A main street: false fronts with painted names, shed awnings on posts, a telegraph pole, ox trains resting in the road. https://www.loc.gov/pictures/item/99613785/
  - Sanborn Map Co., Silver Cliff, Custer County, Colorado (2 sheets) (1886-10): 25 ft Main Street lots, vacant stores and empty lots between them, a tin shop and hardware on Main, a telegraph office, hydrants at a few corners. http://www.loc.gov/item/sanborn01075_001/

JOB HANGING_SIGN (id `hanging_sign`, 6 needed: north_east_block, north_west_block)
What: a projecting sign over the walk.
Sources say: Signs projecting over a plank sidewalk on iron brackets, as in photographs of Colorado main streets of the 1880s-90s; a board about 3 ft by 2 ft.
Size: 100 cm wide (x) by 8 cm deep (z) by 60 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a painted pine board (two boards battened), hung by two iron rings from a wrought-iron bracket bolted to the front; sign-writer's paint, faded and checked; the lettering area left plain (the game letters it).
Wear and age: weathered grey-brown, never new: sun-checked, dust in every crack, mud splashed to 40 cm, iron rusted where it's handled.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - board: painted pine, grain X
  - bracket: wrought iron
  - rings: iron
Breaks: the board cracks along its grain and swings on one ring when shot; the bracket solid.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: the walk under it and the street, 2-30 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Main Street, Creede, Colo., June 1st 1892 (photograph) (1892-06): Raised plank walks with steps, signs projecting over the walk on brackets and nailed to the fronts, a crowd on the walks. https://www.loc.gov/pictures/item/2006690024/
  - J. C. H. Grabill, Ox teams at Sturgis, D.T. (photograph) (1887-1892): A main street: false fronts with painted names, shed awnings on posts, a telegraph pole, ox trains resting in the road. https://www.loc.gov/pictures/item/99613785/

Hand it over, never install it: push only to a branch named chatgpt/main-street-day2 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 3: washtub, wheelbarrow (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, Main Street, Salt Creek. Main Street of a Colorado silver camp on the railroad, 1882: frame false fronts and raised plank walks, a dirt street with ruts and droppings, freight wagons, saddle horses at the rails. Everything stands outdoors in sun, dust and mud.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB WASHTUB (id `washtub`, 2 needed: north_west_block)
What: galvanised washtubs set out for sale, a washboard in one.
Sources say: 1880s galvanised round washtubs were sold by tin shops and hardware stores; two drop handles, a rolled rim, about 24 in across and 12 in deep.
Size: 62 cm wide (x) by 62 cm deep (z) by 30 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: galvanised sheet iron, rolled rim, two drop handles; a pine-and-zinc washboard leant in one; dull spangled zinc, a little white bloom.
Wear and age: shop-new tin but a season on the walk: dust in the rim, a dent or two from the wagon's tail.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - tub: galvanised iron
  - board: pine frame, zinc rubbing face, grain Y
Breaks: the tub solid (metal dents, doesn't crack); the washboard's pine frame cracks along its grain (WoodFracture).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: the hardware's walk, 1-10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Sanborn Map Co., Silver Cliff, Custer County, Colorado (2 sheets) (1886-10): 25 ft Main Street lots, vacant stores and empty lots between them, a tin shop and hardware on Main, a telegraph office, hydrants at a few corners. http://www.loc.gov/item/sanborn01075_001/

JOB WHEELBARROW (id `wheelbarrow`, 1 needed: south_west_block)
What: a builder's barrow, tipped up against the stack.
Sources say: A builder's wooden wheelbarrow of the 1880s: two long handles that are the frame, a tray of boards with flared sides, a spoked wooden wheel with an iron tyre, two legs. About 5 ft long.
Size: 62 cm wide (x) by 150 cm deep (z) by 62 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: an oak frame and handles, pine tray boards, an iron-tyred wooden wheel; unpainted, grey with mortar and mud.
Wear and age: weathered grey-brown, never new: sun-checked, dust in every crack, mud splashed to 40 cm, iron rusted where it's handled.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - handles: oak, grain Z
  - tray: pine, grain X
  - legs: oak, grain Y
  - wheel: oak, iron tyre
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: the street, 2-20 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - E. Ingersoll, Knocking Round the Rockies (1883): How a camp is built: tents on pole frames with board floors, shanties of loose boards, laundry on a pole. https://archive.org/details/knockingroundroc00inge

Hand it over, never install it: push only to a branch named chatgpt/main-street-day3 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 4: rocking_chair (3 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, Main Street, Salt Creek. Main Street of a Colorado silver camp on the railroad, 1882: frame false fronts and raised plank walks, a dirt street with ruts and droppings, freight wagons, saddle horses at the rails. Everything stands outdoors in sun, dust and mud.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB ROCKING_CHAIR (id `rocking_chair`, 2 needed: north_east_block)
What: a porch rocker.
Sources say: A plain American porch rocking chair of the 1870s-80s (slat back, arms, bent rockers), as on hotel porches; seat about 17 in high.
Size: 56 cm wide (x) by 86 cm deep (z) by 104 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a slat-back porch rocker: hickory or oak frame, a split-oak or cane seat, bent rockers; oiled, darkened, the arms worn pale.
Wear and age: years on a porch: the rockers worn flat underneath, the arms polished by hands, a crack in one slat.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - rockers: oak, grain Z
  - legs: oak, grain Y
  - seat: split oak, grain X
  - back_slats: oak, grain X
  - arms: oak, grain Z
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - J. C. H. Grabill, Ox teams at Sturgis, D.T. (photograph) (1887-1892): A main street: false fronts with painted names, shed awnings on posts, a telegraph pole, ox trains resting in the road. https://www.loc.gov/pictures/item/99613785/

Hand it over, never install it: push only to a branch named chatgpt/main-street-day4 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-main-street-import-<day>`, as #1940 did (PR #2021):

1. The review comes first (Sean, 2026-12-17, #2030): every ChatGPT batch is reviewed by a Claude session before any of it goes in, against this plan and the props already in the game: size, look (#2022's wear), kit file, breakage, cost, renders in the valley and one blind critic round; a verdict a prop: in, fix (a note Sean pastes to ChatGPT) or drop. The batch on ChatGPT's `chatgpt/<what>` branch is never merged as it stands: the session branches from main and brings in only what passes (sources, LODs and previews stay on ChatGPT's branch).
2. Read the batch's branch and README; check it touched only its own folder (the hand-over rule above), no paid, licensed or bundle files (chatgpt-assets.md "Never"); open the GLB headless and list its objects against the job's pieces (names, Grain_ empties).
3. Check scale and pivot against the plan's size (2 cm), +Z front, origin on the floor at the base's middle (a wall prop: its back; a hinged part: its hinge); count triangles and texture sizes against the job's budget.
4. Copy the GLB (its embedded maps taken out, as `experiments/prop_lab/barber_bathhouse/integrate.py` does) and its maps to `assets/props/models/<id>.glb` and `<id>_albedo.png`, `<id>_orm.png` (their .import as the doctor's: mode 2, mipmaps; lane trap); credit "made by ChatGPT, 2026-12" in `CREDITS.md`.
5. Write the kit file `assets/props/kit/<id>.json`: one member a piece (`draw: {shape: mesh, model: <id>, part: <piece>}`), its box, wood (`oak`, `pine`...) and grain from its Grain_ empty, `seat` for a seat, `holds` for what holds water, `in_game: false` until judged; glass as GlassProp, metal solid.
6. Place it from the plan in `config/valley_street.json` (a lot's `along`/`out` or the street's `x`/`z`), and run `tests/test_valley_street_dressing.gd`: nothing left out, every link still walkable.
7. The in-game tests as #1940's (`tests/test_chatgpt_furniture.gd`): it loads and stands; a kick slides or tips it; a square shot holes a board and a grazing one splits it along its grain; a man dropped on it; a seat sits a man (thigh clearance); what holds water leaks when holed. One test file a building (`tests/test_<name>_props.gd`).
8. Its cost: draws, triangles and video memory with the building's props in view (`tools/perf_bench.gd`), against the 1 ms of "everything else" (`config/frame_budget.tres`); memory a member against the 15 KB rule.
9. Render it in the valley by day and lamplight beside the room's other props (software; GPU only for the judged round, #1565), one blind critic round (a second only if the first fails), then the `waiting on Sean` sheet: pass, fix (the note to paste to ChatGPT) or fail.

**Where each goes** (from the plan):

| Kit | Room | Qty | Place | Size cm | Class |
| --- | --- | --- | --- | --- | --- |
| `washtub` | north_west_block | 2 | hardware along 7.0-7.6, out -1.95 | 62 x 62 x 30 | furniture |
| `hanging_sign` | north_west_block | 4 | one each over the hardware's, bakery's and butcher's walks and the assay office's door, 2.6 m up off the front (the building lane fixes it; FacadeArt letters it) | 100 x 8 x 60 | furniture |
| `wheelbarrow` | south_west_block | 1 | vacant_s2 along 3.6, out +1.6 | 62 x 150 x 62 | furniture |
| `notice_post` | the_crossing | 2 | the livery yard's north-east corner (world x -8.4, z 8.2) and the jail's walk's west end (x 8.4, z 8.0) | 62 x 16 x 230 | large |
| `rocking_chair` | north_east_block | 2 | hotel along 21-23 (the porch's east end, by the landlady's company), out -1.9 | 56 x 86 x 104 | furniture |
| `hanging_sign` | north_east_block | 2 | the doctor's and the barber's fronts, 2.6 m up | 100 x 8 x 60 | furniture |
| `wall_tent` | far_end | 1 | houses_s along 9.0, out +3.0 (its front 1 m back from the lot's front), front to the street | 305 x 370 x 300 | large |
| `telegraph_pole` | depot_end | 6 | along the track by the depot (world about x 40-80, z -66) and one at its end wall, ~45 m apart | 180 x 30 x 750 | large |
