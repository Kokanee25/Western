# Main Street, Salt Creek: the street dressing plan (#2150)

Written by `tools/props/building_plan.py main-street` from `tools/props/building_plans/main-street.json`: edit the JSON and re-run, never this file. Its ChatGPT package: [`main-street-chatgpt.md`](main-street-chatgpt.md).

## The street

- **Keeper:** the town: each owner dresses his own frontage; the street is nobody's
- **Trade:** Main Street: the stores, saloon, hotel, the law, the smiths, the livery
- **Grade:** a five-year-old silver camp on the railroad: raw frame, some brick and stone (the jail, the bank)
- **Built / now:** 1877 on / 1882
- **Lot:** Main Street (config/valley.json town.main_street, its lots and walks)
- **Size:** 255 m long, 20.1 m between the fronts, boardwalks 2.4 m deep on each side [silver_cliff_1886] [socorro_1886] [research]
- Placed by `config/valley_street.json` (ValleyStreetDressing): what's in the kit is placed now; anything new waits for ChatGPT's package and its review.
- Kept clear by the dressing's own rule: nothing within 0.55 m of a town way (the walks' wall side, the doors' flights, the passages' mouths, the street's spine) or a folk's spot, and different things 0.9 m apart or touching. So goods stand at the walks' street edge.
- The research: `docs/briefs/main-street-1882.md`.

**Canon** (fixed): V2: Main Street runs east to west and the sun sets straight down it. V3: the lots, north side from the west: lumber yard, carpenter, hardware, store, bakery, butcher, saloon, hotel, doctor, barber, undertaker; south: assay office, blacksmith, wagonwright, livery, jail, bank, land office. T3: the depot on the north edge, with a freight room, water tank and the telegraph. W15: payday every Saturday night.

**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no fact): The fence on the vacant lot (the Corral part), placed only on Sean's yes. The quirks below.

## The stretches

| Stretch | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| west_end | ground | -125, -12.45, -90.4, 12.45 | 34.60 x 24.90 | The town's west end, where the ore road comes in: the lumber yard (north) with its stock out to the street; the assay office's shack (south) on the dirt, ore sacks dragged in; the yards and sheds beside it. |
| north_west_block | ground | -90.4, -12.45, -7.6, -7.65 | 82.80 x 4.80 | The working block: carpenter, hardware, the store's loading dock, bakery, butcher. Goods set out on the walks' street edge; the walk's wall side is the town's way (kept clear, ValleyStreetDressing's rule). |
| south_west_block | ground | -96.8, 7.65, -7.6, 12.45 | 89.20 x 4.80 | The horse block: the smith and farrier, the wagonwright, the vacant lot, the livery's dirt yard. Wheels, rails and troughs; the vacant lot stocked for a building going up. |
| the_crossing | ground | -7.6, -12.45, 7.6, 12.45 | 15.20 x 24.90 | Main Street over the North-South Street: the town's one principal crossing, kept open (every way through it is a town link). Its corners carry the street's notices. |
| north_east_block | ground | 7.6, -12.45, 128, -7.65 | 120.40 x 4.80 | The town's best block: the New Occidental on the corner, its yard, the hotel's long porch, the doctor, the barber, the undertaker at the street's low end. Rails and troughs at the saloon and hotel; chairs on the porch. |
| south_east_block | ground | 7.6, 7.65, 72, 12.45 | 64.40 x 4.80 | The law and the money: the stone jail, the brick bank up its granite steps, the land office a notch below. Gaps between them are passages to the rear lane. |
| far_end | ground | 72, 7.65, 130, 12.45 | 58.00 x 4.80 | The street's east end, south side: house lots with gardens (houses_s), no walk. A house going up on the first lot and a tent business beside it, so the street runs on instead of stopping dead. |
| the_roadway | ground | -125, -7.65, 130, 7.65 | 255.00 x 15.30 | The street itself: dirt, ruts, droppings; wagons out in it at angles with their teams, a loose horse. Its spine and the crossing are town ways: nothing on them. |
| depot_end | ground | -7.6, -74.5, 70, -12.45 | 77.60 x 62.05 | PROPOSED, nothing placed now: the North-South Street north to the depot (CANON T3: freight room, water tank, telegraph inside). For when the depot is built: telegraph poles along the track and up to it, freight on its platform from the kit (crates, barrels, sacks, trunks). |

## The set list, stretch by stretch

Sizes in cm (width x depth x height). Place: a lot's `along` (m east of its x0) and `out` (m off its front; minus is into the street: the walk is 0 to -2.4, its street edge -2.4), or the street's world (x, z), as `config/valley_street.json` has them; rects are world (x, z), north minus. Kit: what exists in `assets/props/kit/` (PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.

### west_end

The town's west end, where the ore road comes in: the lumber yard (north) with its stock out to the street; the assay office's shack (south) on the dirt, ore sacks dragged in; the yards and sheds beside it.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| yard_planks | stock seasoning at the yard's front, stacked for sale | 200 x 34 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 18 | lumber_yard along 6-19.5, out -1.4 to +0.4: four stacks, 2 to 5 layers high | in the kit (`plank_stack`, in_game; line_shack, undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| yard_saw_horse | a board being ripped to order at the gate | 180 x 50 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | lumber_yard along 2.8, out -2.0 | in the kit (`saw_horse`, in_game; placed nowhere yet) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| yard_wagon | a freight wagon loading boards, its team standing | 636 x 200 x 163 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | lumber_yard along 22.2, out -4.2 | in the kit (`freight_wagon`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ore_sacks | ore in sacks waiting for the assayer (the grain sacks' burlap) | 78 x 92 x 48 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | assay_office along 1.5-2.4, out -2.8 | in the kit (`grain_sacks`, in_game; farmhouse, line_shack, store) | 3 members, grain_sack (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sample_boxes | sample boxes from the claims, stacked by his door | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | assay_office along 6.4-7.1, out -1.9 | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| assay_fire_barrel | his fire barrel (an assayer's furnace burns all day) | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | assay_office along 7.95, out -1.9 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |

- *yard_planks:* Three stacks before #2150, a fourth (6 layers, two piles) added: the Socorro sheet's lumber pile by the stores, Red Cliff's fresh-sawn town.

### north_west_block

The working block: carpenter, hardware, the store's loading dock, bakery, butcher. Goods set out on the walks' street edge; the walk's wall side is the town's way (kept clear, ValleyStreetDressing's rule).

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| carp_trestles | trestles at his doors for a job too long for the shop | 150 x 56 x 58 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | carpenter along 4.6, out -1.9 | in the kit (`trestles`, in_game; undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| carp_planks | boards for the job | 200 x 34 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | carpenter along 12.5, out -1.9 | in the kit (`plank_stack`, in_game; line_shack, undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| carp_shavings | shavings swept out of his doors into the street | 50 x 23 x 6 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | carpenter along 2.2, out -2.0 | in the kit (`shavings_drift`, in_game; undertaker) | 1 members, hay (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hw_nails | cut nails for sale by the pound | 34 x 34 x 40 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | hardware along 3.0-3.9, out -1.9 | in the kit (`nail_keg`, kit only; line_shack, store, undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hw_tools | a keg of shovels, picks and axes, handles up: a silver camp's best seller | 34 x 34 x 102 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | hardware along 4.7 and 13.4, out -1.9 | in the kit (`tool_keg`, kit only; store) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hw_pails | galvanised pails set out, one stacked | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | hardware along 5.6-5.9, out -1.9 | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| hw_wheel | a spare wheel for sale | 151 x 120 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | hardware along 10.5, out -1.85 | in the kit (`wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hw_oil | coal oil by the gallon | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | hardware along 12.6, out -1.9 | in the kit (`oil_barrel`, kit only; placed nowhere yet) | as its kit file says (members) |  |
| hw_rope | manila rope on the oil barrel's head | 36 x 36 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | hardware along 12.6, out -1.9, on the barrel | in the kit (`rope_coil`, kit only; line_shack, store, undertaker) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hw_washtub | galvanised washtubs set out for sale, a washboard in one | 62 x 62 x 30 | galvanised sheet iron, rolled rim, two drop handles; a pine-and-zinc washboard leant in one; dull spangled zinc, a little white bloom | shop-new tin but a season on the walk: dust in the rim, a dent or two from the wagon's tail | 2 | hardware along 7.0-7.6, out -1.95 | **new** (`washtub`) | the tub solid (metal dents, doesn't crack); the washboard's pine frame cracks along its grain (WoodFracture) | [silver_cliff_1886] [research] |
| store_dock | freight on the store's dock and below it | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 13 | general_store along 11.6-14.4, out -1.9 and -3.0 | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| store_barrels | barrels on the dock | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | general_store along 14.1-14.7, out -1.9 | in the kit (`barrel`, in_game; placed nowhere yet) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| store_sacks | oats | 42 x 30 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | general_store along 15.4-16.3, out -1.9 | in the kit (`feed_sack`, in_game; farmhouse, harlan_barn) | 1 members, grain_sack (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| store_grain | grain below the dock | 78 x 92 x 48 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | general_store along 14.6, out -3.1 | in the kit (`grain_sacks`, in_game; farmhouse, line_shack, store) | 3 members, grain_sack (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| store_sugar | sugar below the dock | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | general_store along 15.6, out -2.95 | in the kit (`sugar_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| store_flour | flour below the dock | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | general_store along 16.25, out -3.1 | in the kit (`flour_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| store_wagon | the freight in, unloading at the dock | 636 x 200 x 163 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | general_store along 3.4, out -4.0 | in the kit (`freight_wagon`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bake_flour | flour sacks carried in on a shoulder | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | bakery along 3.2-4.1, out -1.9 | in the kit (`flour_sack`, kit only; line_shack, store) | as its kit file says (members) |  |
| bake_barrel | flour | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | bakery along 10.2, out -1.9 | in the kit (`flour_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bake_fire_barrel | a fire barrel by the oven's wall | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | bakery along 11.3, out -1.9 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| butch_water | water to sluice his block | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | butcher along 1.6, out -1.9 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| butch_brine | a brine barrel | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | butcher along 2.3, out -1.9 | in the kit (`barrel`, in_game; placed nowhere yet) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| butch_pail | his pail | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | butcher along 2.9, out -1.95 | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| butch_buckboard | his delivery buckboard | 488 x 175 x 149 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | butcher along 12.0, out -4.0 | in the kit (`buckboard`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sign_bakery | a projecting sign over the walk | 100 x 8 x 60 | a painted pine board (two boards battened), hung by two iron rings from a wrought-iron bracket bolted to the front; sign-writer's paint, faded and checked; the lettering area left plain (the game letters it) | weathered grey-brown, never new: sun-checked, dust in every crack, mud splashed to 40 cm, iron rusted where it's handled | 4 | one each over the hardware's, bakery's and butcher's walks and the assay office's door, 2.6 m up off the front (the building lane fixes it; FacadeArt letters it) | **new** (`hanging_sign`) | the board cracks along its grain and swings on one ring when shot; the bracket solid | [creede_1892] [sturgis_1887] |

- *hw_washtub:* Waits for ChatGPT's (the package); the tin shop and hardware on Silver Cliff's Main sold them.

- *sign_bakery:* Waits for ChatGPT's (the package).

### south_west_block

The horse block: the smith and farrier, the wagonwright, the vacant lot, the livery's dirt yard. Wheels, rails and troughs; the vacant lot stocked for a building going up.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| smith_rail | his hitching rail (HitchingRail, 6 m) with three horses waiting to be shod | ? | the kit's | the kit's (the building's wear layers age it) | 1 | blacksmith along 3.5, out -3.3 | the game's part (`HitchingRail`) | as the part does |  |
| smith_trough | his trough (WaterTrough, 2.4 m) | ? | the kit's | the kit's (the building's wear layers age it) | 1 | blacksmith along 9.4, out -2.9 | the game's part (`WaterTrough`) | as the part does |  |
| smith_wheels | a wheel in for a new tyre | 151 x 120 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | blacksmith along 16.8, out -3.0 | in the kit (`wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| smith_broken | a wheel past mending | 194 x 149 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | blacksmith along 18.6, out -3.3 | in the kit (`broken_wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| smith_barrel | his quench water | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | blacksmith along 21.0, out -2.1 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| smith_tools | tools | 34 x 34 x 102 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | blacksmith along 21.6, out -2.1 | in the kit (`tool_keg`, kit only; store) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| wright_buckboard | a buckboard in for mending, turned across | 488 x 175 x 149 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | wagonwright along 5.1, out -4.4 | in the kit (`buckboard`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| wright_wheels | wheels waiting, two stacked | 151 x 120 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | wagonwright along 16.0, out -2.8 | in the kit (`wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| wright_broken | a broken one for its iron | 194 x 149 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | wagonwright along 18.4, out -3.2 | in the kit (`broken_wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| wright_stock | oak stock for felloes and spokes (the kit's stack) | 200 x 34 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | wagonwright along 2.2, out -1.9 | in the kit (`plank_stack`, in_game; line_shack, undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lot_lumber | lumber stacked for a building going up on the vacant lot | 200 x 34 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 7 | vacant_s2 along 2.1, out -1.1 and +0.6 | in the kit (`plank_stack`, in_game; line_shack, undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lot_saw_horse | the builder's saw horse | 180 x 50 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | vacant_s2 along 7.4, out -1.3 | in the kit (`saw_horse`, in_game; placed nowhere yet) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lot_nails | his nails | 34 x 34 x 40 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | vacant_s2 along 8.4, out +0.6 | in the kit (`nail_keg`, kit only; line_shack, store, undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lot_barrow | a builder's barrow, tipped up against the stack | 62 x 150 x 62 | an oak frame and handles, pine tray boards, an iron-tyred wooden wheel; unpainted, grey with mortar and mud | weathered grey-brown, never new: sun-checked, dust in every crack, mud splashed to 40 cm, iron rusted where it's handled | 1 | vacant_s2 along 3.6, out +1.6 | **new** (`wheelbarrow`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [ingersoll_1883] [research] |
| lot_fence | PROPOSED: a post-and-rail fence along the lot's front with its gate on the passage (the game's Corral part) | ? | the kit's | the kit's (the building's wear layers age it) | 1 | vacant_s2's front, its gate gap on the passage's line (along 4.8) | the game's part (`Corral`) | as the part does |  |
| livery_hay | hay stacked at the barn's doors | 90 x 50 x 45 (kit) | the kit's | the kit's (the building's wear layers age it) | 10 | livery along 2.0-7.3, out -1.2 | in the kit (`hay_bale`, in_game; harlan_barn) | 1 members, hay (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| livery_straw | straw forked out of the stalls | 105 x 85 x 18 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | livery along 9.0, out -2.6 | in the kit (`straw_pile`, in_game; placed nowhere yet) | 1 members, straw (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| livery_trough | the yard's trough | ? | the kit's | the kit's (the building's wear layers age it) | 1 | livery along 17.5, out -2.6 | the game's part (`WaterTrough`) | as the part does |  |
| livery_feed | feed | 42 x 30 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | livery along 21.5-22.4, out -1.0 | in the kit (`feed_sack`, in_game; farmhouse, harlan_barn) | 1 members, grain_sack (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| livery_saddle | a saddle set down on its blanket | 60 x 82 x 36 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | livery along 23.0, out -1.0 | in the kit (`saddle`, in_game; line_shack) | 3 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *smith_rail:* A part (HitchingRail), not a kit file: `rail` in valley_street.json.

- *lot_lumber:* Replaces the lot's broken wheel and straw: a Silver Cliff gap in the street, used, not dead.

- *lot_barrow:* Waits for ChatGPT's (the package).

- *lot_fence:* Not a kit prop and not new: the Corral (src/structures/corral.gd) is the fence. ValleyStreetDressing places no structure yet: a short change to art's file, for Sean to say yes to (the waiting comment).

### the_crossing

Main Street over the North-South Street: the town's one principal crossing, kept open (every way through it is a town link). Its corners carry the street's notices.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| crossing_notices | a post at the corner with broadsides and notices pasted on its board: the stage times, a sheriff's notice, a sale, a dance on payday | 62 x 16 x 230 | a 4 x 4 in pine post set in the ground, a pine board 2 by 3 ft nailed on it, paper broadsides and notices pasted and tacked over each other; the paper in layers: fresh on old, torn and curling, printed in black wood type (made-up notices: the stage, a sheriff's notice, a sale, a dance; nothing real) | weathered grey-brown, never new: sun-checked, dust in every crack, mud splashed to 40 cm, iron rusted where it's handled | 2 | the livery yard's north-east corner (world x -8.4, z 8.2) and the jail's walk's west end (x 8.4, z 8.0) | **new** (`notice_post`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [creede_1892] [research] |

- *crossing_notices:* Waits for ChatGPT's (the package).

### north_east_block

The town's best block: the New Occidental on the corner, its yard, the hotel's long porch, the doctor, the barber, the undertaker at the street's low end. Rails and troughs at the saloon and hotel; chairs on the porch.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| saloon_rail | the saloon's rail (5.4 m), three horses | ? | the kit's | the kit's (the building's wear layers age it) | 1 | saloon along 6.4, out -3.3 | the game's part (`HitchingRail`) | as the part does |  |
| saloon_trough | its trough | ? | the kit's | the kit's (the building's wear layers age it) | 1 | saloon along 11.4, out -2.9 | the game's part (`WaterTrough`) | as the part does |  |
| saloon_spittoon | by the door | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | saloon along 8.3, out -2.0 | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| saloon_empties | empty kegs out for the brewer's dray, one on two | 30 x 30 x 56 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | saloon along 14.2-14.5, out -1.95 | in the kit (`beer_keg`, kit only; placed nowhere yet) | 3 members, metal (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| yard_casks | casks in the saloon's yard | the kit's | the kit's | the kit's (the building's wear layers age it) | 4 | saloon_annex along 3.96-5.8, out +1.6 | in the kit (`whiskey_barrel`, kit only; saloon_b) | as its kit file says (members) |  |
| yard_kegs | kegs on the casks | 30 x 30 x 56 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | saloon_annex along 4.26-5.5, out +1.6, up 0.9 | in the kit (`beer_keg`, kit only; placed nowhere yet) | 3 members, metal (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| yard_buckboard | the brewer's dray | 488 x 175 x 149 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | saloon_annex along 13.36, out -3.0 | in the kit (`buckboard`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hotel_rail | the hotel's rail (7 m), four horses | ? | the kit's | the kit's (the building's wear layers age it) | 1 | hotel along 4.5, out -3.3 | the game's part (`HitchingRail`) | as the part does |  |
| hotel_trough | its trough | ? | the kit's | the kit's (the building's wear layers age it) | 1 | hotel along 19.0, out -2.9 | the game's part (`WaterTrough`) | as the part does |  |
| hotel_trunks | a guest's trunks waiting for the stage | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | hotel along 15.5, out -2.1 | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hotel_chairs | chairs on the porch's edge, turned to the street | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | hotel along 1.6-2.5, out -1.95 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hotel_spittoon | the porch's spittoon | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | hotel along 3.0, out -2.05 | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| hotel_rocker | a porch rocker | 56 x 86 x 104 | a slat-back porch rocker: hickory or oak frame, a split-oak or cane seat, bent rockers; oiled, darkened, the arms worn pale | years on a porch: the rockers worn flat underneath, the arms polished by hands, a crack in one slat | 2 | hotel along 21-23 (the porch's east end, by the landlady's company), out -1.9 | **new** (`rocking_chair`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [sturgis_1887] [research] |
| doc_barrel | a rain barrel at his walk's end | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | doctor along 6.9, out -1.9 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| doc_buckboard | the doctor's buckboard, ready to go | 488 x 175 x 149 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | doctor along 13.0, out -4.0 | in the kit (`buckboard`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| barber_pole | his pole | 46 x 46 x 213 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | barber along 3.2, out -2.05 | in the kit (`barber_pole`, in_game; placed nowhere yet) | 3 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| barber_wash | wash water | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | barber along 1.3, out -2.05 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| barber_pail | his pail | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | barber along 0.75, out -2.05 | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| und_hearse | the hearse in his yard's gate | 584 x 175 x 328 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | undertaker along 19.6, out -4.0 | in the kit (`hearse`, in_game; undertaker) | 110 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| und_planks | coffin boards seasoning | 200 x 34 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | undertaker along 16.3, out -1.9 | in the kit (`plank_stack`, in_game; line_shack, undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| und_trestles | a coffin on trestles at his walk's edge, being finished in the light (his advertisement) | 150 x 56 x 58 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | undertaker along 9.4, out -1.85 | in the kit (`trestles`, in_game; undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| und_coffin | the coffin on them, pale pine, lid on | 224 x 62 x 45 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | undertaker along 9.4, out -1.85, up 0.58 | in the kit (`coffin_pine`, in_game; undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sign_doctor | a projecting sign over the walk | 100 x 8 x 60 | a painted pine board (two boards battened), hung by two iron rings from a wrought-iron bracket bolted to the front; sign-writer's paint, faded and checked; the lettering area left plain (the game letters it) | weathered grey-brown, never new: sun-checked, dust in every crack, mud splashed to 40 cm, iron rusted where it's handled | 2 | the doctor's and the barber's fronts, 2.6 m up | **new** (`hanging_sign`) | the board cracks along its grain and swings on one ring when shot; the bracket solid | [creede_1892] [sturgis_1887] |

- *hotel_rocker:* Waits for ChatGPT's (the package); clear of the folk's porch spots.

### south_east_block

The law and the money: the stone jail, the brick bank up its granite steps, the land office a notch below. Gaps between them are passages to the rear lane.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| jail_rail | the jail's rail (4 m), two horses | ? | the kit's | the kit's (the building's wear layers age it) | 1 | jail along 22.0, out -3.3 | the game's part (`HitchingRail`) | as the part does |  |
| jail_barrel | a water barrel | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | jail along 14.0, out -1.9 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| jail_bench | the sheriff's bench at his walk's edge, facing the street | 183 x 36 x 86 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | jail along 8.3, out -1.95, turned to the street | in the kit (`wall_bench`, kit only; barber, railroad_saloon, saloon_b) | 10 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bank_rail | the bank's rail (3.4 m), one horse | ? | the kit's | the kit's (the building's wear layers age it) | 1 | bank along 7.5, out -3.3 | the game's part (`HitchingRail`) | as the part does |  |
| land_barrel | a water barrel | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | land_office along 2.7, out -2.1 | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| land_bench | a plank bench for the men waiting on a claim | 130 x 26 x 44 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | land_office along 6.4, out -1.95, turned to the street | in the kit (`plank_bench`, in_game; line_shack) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### far_end

The street's east end, south side: house lots with gardens (houses_s), no walk. A house going up on the first lot and a tent business beside it, so the street runs on instead of stopping dead.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| house_lumber | lumber for a house going up | 200 x 34 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | houses_s along 3.0, out -1.0 | in the kit (`plank_stack`, in_game; line_shack, undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| house_trestles | the builder's trestles | 150 x 56 x 58 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | houses_s along 3.0, out +0.8 | in the kit (`trestles`, in_game; undertaker) | 6 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| house_nails | nails | 34 x 34 x 40 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | houses_s along 5.0, out -1.0 | in the kit (`nail_keg`, kit only; line_shack, store, undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| tent_business | a wall tent with a board false front: a newcomer's eating house on the next lot, its flaps tied open by day | 305 x 370 x 300 | a 10 x 12 ft canvas wall tent over a pole frame (ridge pole, uprights), a board false front with a door, a board floor, guy ropes to pegs; cotton duck gone grey-brown with smoke and dust, patched; the false front unpainted boards with a painted name area (the game letters it) | a season up: canvas stained at the eaves and sagging between poles, mud splashed up the walls, the front's boards checked | 1 | houses_s along 9.0, out +3.0 (its front 1 m back from the lot's front), front to the street | **new** (`wall_tent`) | the boards and poles crack along their grain; the canvas as one cloth piece (it burns fast) | [ingersoll_1885] [ingersoll_1883] |

- *tent_business:* Waits for ChatGPT's (the package): Red Cliff's canvas hotel, the tents on pole frames of a new camp.

### the_roadway

The street itself: dirt, ruts, droppings; wagons out in it at angles with their teams, a loose horse. Its spine and the crossing are town ways: nothing on them.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| road_freight | freight wagons out in the street, one with its team | 636 x 200 x 163 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | the street (-24, -3.6) and (-33, 2.8) | in the kit (`freight_wagon`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| road_covered | covered wagons passing through (#2149's wagon: not touched here) | 559 x 185 x 249 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | the street (32, 1.7) and (84, 3.8) | in the kit (`covered_wagon`, in_game; placed nowhere yet) | 104 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| road_buckboard | buckboards in from the ranches | 488 x 175 x 149 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | the street (58, -3.2) and (-78, 3.4) | in the kit (`buckboard`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| road_horse | a loose horse | ? | the kit's | the kit's (the building's wear layers age it) | 1 | the street (16, 3.8) | the game's part (`Horse`) | as the part does |  |
| road_droppings | droppings where horses stand, turn and are tied | 28 x 24 x 7 (kit) | the kit's | the kit's (the building's wear layers age it) | 21 | the street, more by the rails and troughs | in the kit (`horse_droppings`, in_game; placed nowhere yet) | 1 members, dung (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| road_wheel | a wheel lying where it came off | 151 x 120 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | the street (-11.5, 6.4) | in the kit (`wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### depot_end

PROPOSED, nothing placed now: the North-South Street north to the depot (CANON T3: freight room, water tank, telegraph inside). For when the depot is built: telegraph poles along the track and up to it, freight on its platform from the kit (crates, barrels, sacks, trunks).

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| telegraph | telegraph poles carrying the wire along the railroad and in to the depot | 180 x 30 x 750 | a peeled pine or cedar pole set 5 ft in the ground, a sawn crossarm with wooden pins and glass insulators; silver-grey weathered wood, green-glass insulators | checked along its length, the foot dark with damp, a lean of a degree or two | 6 | along the track by the depot (world about x 40-80, z -66) and one at its end wall, ~45 m apart | **new** (`telegraph_pole`) | the pole and arm crack along their grain; the insulators GlassProp (they shatter) | [sturgis_1887] [silver_cliff_1886] |
| depot_freight | freight on the depot's platform | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 8 | the depot's platform, when it's built | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *telegraph:* Waits for ChatGPT's (the package) and the depot. The old street's box model (StreetDressing) is the old town's; this replaces it, never a second.

**In all:** 177 things from the kit, 20 new (7 new kit files: `hanging_sign`, `notice_post`, `rocking_chair`, `telegraph_pole`, `wall_tent`, `washtub`, `wheelbarrow`), 11 of the game's parts.

## The light, stretch by stretch (what the plan gives the shared rig)

| Stretch | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |
| --- | --- | --- |
| west_end | none | none |
| north_west_block | none | none |
| south_west_block | none | none |
| the_crossing | none | none |
| north_east_block | none | none |
| south_east_block | none | none |
| far_end | none | none |
| the_roadway | none | none |
| depot_end | none | none |
## Quirks: small faults and habits (#2048; PROPOSED, for Sean to pick)

Each is systemic (a thing in the world with a rule, never a one-off script), proposed from the building's age, grade and keeper. Any line in one is said through `Speech.say` with its `needs` and its tier (#2056); none is written into the town's lines until Sean picks it.

1. **The fire barrel nobody fills** (north_west_block). The bakery's fire barrel is half empty under a skin of dust and dead flies; the baker swears it's full. Its water is real (PropContents): a bucket line at a fire on the block gets half a barrel from it.
   - *Who it bothers:* the baker, and anyone fighting a fire on the block
   - *When someone meets it:* A man who looks in it, or the first bucket at a fire.
   - *Lines:* "Full to the brim. I filled it Monday." / "Which Monday?"
   - *Fixed?* No; after a fire, for a week.
2. **The saloon's rail post** (north_east_block). The New Occidental's hitching rail has a rotten west post: a tied horse that spooks (a shot near it) pulls it out and trots off dragging the rail.
   - *Who it bothers:* whoever tied up at the saloon
   - *When someone meets it:* A gunshot in the street with horses at the saloon's rail.
   - *Lines:* "The smith said Tuesday. He said Tuesday a month of Tuesdays."
   - *Fixed?* The blacksmith keeps promising a new post.
3. **The sheriff's bench** (south_east_block). The bench before the jail is short a brace: two men at one end tip it. It's where the old drunk (Sarge) sleeps by day; he gets up for nobody but the sheriff.
   - *Who it bothers:* Sarge; anyone who sits beside him
   - *When someone meets it:* Two men sat at its west end; or a man who wakes Sarge.
   - *Lines:* "Bench is taken, Brevet." / "Sit at the other end or sit in the street."
   - *Fixed?* Never: the county won't pay for a bench.
4. **The coffin on the trestles** (north_east_block). The undertaker keeps a coffin on trestles at his walk's edge, always 'being finished': his advertisement. Boys dare each other to lie in it.
   - *Who it bothers:* the undertaker, the town's boys
   - *When someone meets it:* A man who stops by it, or leans on it.
   - *Lines:* "Try it for size. No charge for trying." / "Pine's cheaper this week."
   - *Fixed?* No: it's the best advertisement on the street.
5. **Payday's rails are never long enough** (the_roadway). On Saturday (W15) the rails fill by evening and the late men tie up where they can: the awning posts, the store's dock, a wagon's wheel. Droppings follow them onto the walks.
   - *Who it bothers:* the storekeeper (droppings on his dock), the rider who comes back to find his horse wandered
   - *When someone meets it:* Saturday evening on Main Street.
   - *Lines:* "Not on my dock post. Not again."
   - *Fixed?* No; Monday the storekeeper sweeps and swears.

## Sources

- **[silver_cliff_1886]** Sanborn Map Co., Silver Cliff, Custer County, Colorado (2 sheets) (1886-10). 25 ft Main Street lots, vacant stores and empty lots between them, a tin shop and hardware on Main, a telegraph office, hydrants at a few corners. <http://www.loc.gov/item/sanborn01075_001/>
- **[socorro_1886]** Sanborn Map Co., Socorro, New Mexico (3 sheets) (1886-06). 60 and 80 ft streets, livery stables on the business street, a lumber pile by the stores, an acequia through town, water facilities 'not good'. <http://www.loc.gov/item/sanborn05714_001/>
- **[leadville_1883]** Sanborn Map Co., Leadville, Colorado, sheet 1 (report and key) (1883-09). What the maps recorded (frame, brick, stone; stables; outbuildings) and a big camp's fire works. <http://www.loc.gov/item/sanborn01031_001/>
- **[ingersoll_1885]** E. Ingersoll, The Crest of the Continent (1885). Silverton's mud and burro trains (1881), Red Cliff's fresh lumber, canvas hotel and Saturday-night crowds, plank walks. <https://archive.org/details/ofcontinentcrest00ingerich>
- **[ingersoll_1883]** E. Ingersoll, Knocking Round the Rockies (1883). How a camp is built: tents on pole frames with board floors, shanties of loose boards, laundry on a pole. <https://archive.org/details/knockingroundroc00inge>
- **[sturgis_1887]** J. C. H. Grabill, Ox teams at Sturgis, D.T. (photograph) (1887-1892). A main street: false fronts with painted names, shed awnings on posts, a telegraph pole, ox trains resting in the road. <https://www.loc.gov/pictures/item/99613785/>
- **[creede_1892]** Main Street, Creede, Colo., June 1st 1892 (photograph) (1892-06). Raised plank walks with steps, signs projecting over the walk on brackets and nailed to the fronts, a crowd on the walks. <https://www.loc.gov/pictures/item/2006690024/>
- **[black_hills_1891]** J. C. H. Grabill, Freighting in the Black Hills (photograph) (1891). Long ox trains, lead and trail wagons coupled. <https://www.loc.gov/pictures/item/99613789/>
- **[spittoon]** Spittoon (Wikipedia) (n.d.). Common in saloons, hotels, stores and banks: mainly indoors. <https://en.wikipedia.org/wiki/Spittoon>
- **[trough]** Watering trough (Wikipedia) (n.d.). Troughs common in towns for tied horses. <https://en.wikipedia.org/wiki/Watering_trough>
- **[wagon]** Wagon, freight wagon (Wikipedia) (n.d.). Freight wagons to the mining camps and ore back to the railroad. <https://en.wikipedia.org/wiki/Wagon>
- **[water_stop]** Water stop (Wikipedia) (n.d.). The railroad's wooden water tank, filled by windmill or pump. <https://en.wikipedia.org/wiki/Water_stop>
- **[research]** Main Street, 1882 (#2150's research brief) (2026-12). Common, sometimes and rare, by heading, with its sources; GK where no fetched source names a thing. <docs/briefs/main-street-1882.md>
