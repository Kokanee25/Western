# The barber's (Barber & Bathhouse, lot 13): the ChatGPT package (#2019)

Written by `tools/props/building_plan.py barber` from the plan ([`barber-plan.md`](barber-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **12 new props in 4 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## Day 1: barber_pole, dressing_case (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The barber's (Barber & Bathhouse, lot 13). A barber shop and bathhouse on Main Street, Colorado, 1882: a plain, careful, well-kept two-chair shop with two bath rooms behind it, three years old. The barber keeps his tools and his white jacket spotless; the building is common sawn pine, painted; the fittings are the cheapest of an 1880s barbers' supply catalogue, kept as well as the best. A shave ten cents, a bath twenty-five.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB BARBER_POLE (id `barber_pole`, 1 needed: walk)
What: the barber's pole: the trade's sign at the street edge, seen from up the street.
Sources say: Kochs 1884 p. 52: the 6 in pole 7 ft tall; Kochs 1888: free-standing poles on an 18 in square box base. Find a period photograph for the stripes' colours and the ball and cite it.
Size: 46 cm wide (x) by 46 cm deep (z) by 213 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: turned pine pole 6 in (15 cm) across, on a box base 18 in square; a ball top; painted in spiral stripes (red and white), the base and ball painted; oil paint.
Wear and age: three years of sun and dust: stripes chalky and faded on the south side, chipped at the base where wheels and boots hit it, the ball's paint crazed.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - base: pine boards, a box, grain Y
  - pole: turned pine, grain Y
  - ball: turned pine, grain Y
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 40 m (the street).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch
  - Theo. A. Kochs, Illustrated Catalogue of Barbers' Supplies, Spring 1888 (Chicago) (1888): mug cases pp. 57-60, cabinets and work-stands pp. 62-63, bath outfits, tubs, heaters and mats pp. 104-108 ('a one-tub bath outfit can be set up in a room eight feet square'). https://archive.org/details/illustratedcatal03koch

JOB DRESSING_CASE (id `dressing_case`, 2 needed: shop)
What: the back-bar behind each chair: his tools, bottles and the till on the marble, his mirror for the customer.
Sources say: Kochs 1884 p. 26, dressing case No. 4 (the cheapest, $40): 7 ft 1 1/2 in tall by 4 ft 1 in wide, mirror 18 x 40 in, three Italian marble slabs. Depth not printed: 38 cm is the 1888 work-stand's top (15 in).
Size: 124 cm wide (x) by 38 cm deep (z) by 217 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: walnut carcass with drawers and doors below, three Italian marble slabs, a mirror 18 x 40 in (46 x 102 cm) in a walnut frame, a moulded cornice; varnished walnut; white marble, honed.
Wear and age: the marble ringed and stained by bottles and lather, chipped at the front corners; the varnish worn by hands at the drawer pulls; the mirror's silver a little foxed at its edges.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - base: walnut carcass, grain Y
  - drawer_l: walnut, grain X
  - drawer_r: walnut, grain X
  - door_l: walnut, grain Y
  - door_r: walnut, grain Y
  - slab_top: marble
  - frame: walnut, grain Y
  - mirror: mirror glass
  - cornice: walnut, grain X
Breaks: members: walnut along its grain; the marble slabs break across (as stone, solid until they do); the mirror a GlassProp (prop:mirror) that shatters.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 6 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch

Hand it over, never install it: push only to a branch named chatgpt/barber-day1 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 2: bath_heater, barber_chair, hone (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The barber's (Barber & Bathhouse, lot 13). A barber shop and bathhouse on Main Street, Colorado, 1882: a plain, careful, well-kept two-chair shop with two bath rooms behind it, three years old. The barber keeps his tools and his white jacket spotless; the building is common sawn pine, painted; the fittings are the cheapest of an 1880s barbers' supply catalogue, kept as well as the best. A shave ten cents, a bath twenty-five.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB BATH_HEATER (id `bath_heater`, 1 needed: heater_room)
What: the bath-room heater: a wood-or-coal firebox heating the hot-water tank on its ring stands above, piped to both tubs.
Sources say: Kochs 1884 p. 54 and 1888 p. 107: a bath-room heater burning wood or coal, firebox 12 x 24 in for two tubs; a galvanised hot-water tank 5 ft long and 18 in across, laid on its side on iron ring stands under an 8 ft ceiling. The heater's case and the stands' height aren't printed: say what you used.
Size: 152 cm wide (x) by 61 cm deep (z) by 150 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a cast-iron heater (firebox 12 x 24 in, for two tubs) with its galvanised hot-water tank 5 ft long and 18 in across laid on its side on iron ring stands over it; iron pipes and brass cocks; a stovepipe; black iron, galvanised iron, brass.
Wear and age: soot and rust round the fire door and the pipe joints, the tank's zinc spangle dulled grey with drips and lime streaks, the floor round it scorched and coal-dusted.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - heater: cast iron
  - fire_door: cast iron
  - tank: galvanised iron
  - stand_l: iron
  - stand_r: iron
  - pipes: iron, brass cocks
Breaks: solid iron (the fire door swings); the tank holds water (`holds`, about 360 l) and leaks hot where holed; the firebox is a fire source like the stoves.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 5 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch
  - Theo. A. Kochs, Illustrated Catalogue of Barbers' Supplies, Spring 1888 (Chicago) (1888): mug cases pp. 57-60, cabinets and work-stands pp. 62-63, bath outfits, tubs, heaters and mats pp. 104-108 ('a one-tub bath outfit can be set up in a room eight feet square'). https://archive.org/details/illustratedcatal03koch

JOB BARBER_CHAIR (id `barber_chair`, 2 needed: shop)
What: the customer's chair: shaved, cut, leeched and (A8) Harlan laid in it to wake.
Sources say: No catalogue we read prints a barber chair's size (Kochs 1884, 1888, 1893; Westphal). Kochs 1884 gives the materials (black walnut, plush, sliding head-rest, a footstool covered in sheet brass with brass nails) and prices ($25-55). Our size is a guess from an armchair with its footstool: find a measured surviving 1880s walnut barber chair (a museum record), build to its numbers, and say which in your README. Seat about 47 cm high.
Size: 66 cm wide (x) by 90 cm deep (z) by 120 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut frame; seat, back and arms in crimson mohair plush; a sliding head-rest; the footstool platform covered in sheet brass with brass nails; oiled walnut gone dark, plush.
Wear and age: three years of daily use: the plush rubbed bald on the arms' fronts and the seat's edge, the brass footstool worn bright on top and dull below, a dark ring of hair oil on the head-rest.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - base: walnut, grain Y
  - seat: walnut frame, plush, grain X
  - back: walnut frame, plush, grain Y
  - arm_l: walnut, grain Z
  - arm_r: walnut, grain Z
  - headrest: iron rod, plush pad
  - footstool: walnut box, sheet brass, grain X
Breaks: members: the walnut frame cracks along its grain (WoodFracture), the plush parts are cloth on their boards, the brass footstool dents; a man thrown into it tips it only if it isn't bolted (period chairs stood free).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 6 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch

JOB HONE (id `hone`, 1 needed: shop)
What: the hone for setting an edge.
Sources say: Kochs 1884 p. 78: green water hones 7 1/4 to 10 1/4 in long; make the 8 1/4 in, in its wooden box.
Size: 21 cm wide (x) by 5 cm deep (z) by 3 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a green water hone 8 1/4 in long in a wooden box; stone, the box oiled.
Wear and age: dished a little in the middle, the box stained dark with water and oil.
Breaks: solid (stone in a wooden box).
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch

Hand it over, never install it: push only to a branch named chatgpt/barber-day2 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 3: barber_washstand, mug_case, strop (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The barber's (Barber & Bathhouse, lot 13). A barber shop and bathhouse on Main Street, Colorado, 1882: a plain, careful, well-kept two-chair shop with two bath rooms behind it, three years old. The barber keeps his tools and his white jacket spotless; the building is common sawn pine, painted; the fittings are the cheapest of an 1880s barbers' supply catalogue, kept as well as the best. A shave ten cents, a bath twenty-five.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB BARBER_WASHSTAND (id `barber_washstand`, 1 needed: shop)
What: hot and cold water for the shave and the head-wash, with its own tank.
Sources say: Kochs 1884 pp. 36-43, 56: the portable one-bowl washstand with its own water tank ($35): marble slab 20 x 30 in, 1 1/4 in thick, a countersunk 14 in basin, an 8-9 in splashback. Height not printed: 102 cm is Kochs 1888's work-stand.
Size: 76 cm wide (x) by 51 cm deep (z) by 102 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: one bowl: an Italian marble slab 1 1/4 in thick, countersunk 14 in (36 cm) basin, an 8 in splashback, a nickel cock; a walnut cabinet under it holding the water tank; varnished walnut; white marble; nickel.
Wear and age: the marble stained grey round the basin and soap-ringed, the cabinet's lower panels water-marked, the cock's nickel worn to brass.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - cabinet: walnut, grain Y
  - door: walnut, grain Y
  - slab: marble
  - splash: marble
  - basin: white ironstone
  - tank: tinned copper
Breaks: members: walnut cracks along its grain; the marble breaks across; the basin a GlassProp; the tank holds water (`holds`) and leaks where holed.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 6 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch
  - W. A. Rogers, 'A barber's shop at Standing Rock, Dakota Territory', Harper's Weekly p. 205 (1879-03-15): a rough frontier shop: one upholstered armchair with a leg-rest, a mirror, a clock, antlers and hides, a bottle shelf, a wooden washstand with a keg on it. https://www.loc.gov/item/90712202/
  - Kochs 1888 p. 63, work-stand No. 1 (1888): 3 ft 4 in (102 cm) tall, top 15 x 28 in: the working height of a barber's stand. https://archive.org/details/illustratedcatal03koch

JOB MUG_CASE (id `mug_case`, 1 needed: shop)
What: the regulars' shaving mugs, one a man, each with his name in gold: a man's place in the town on the wall.
Sources say: Kochs 1888 p. 60: the 20-hole strip mug case, 3 ft 6 in by 1 ft 11 in; pigeon-holes 6 x 5 1/2 in (Kochs 1884 p. 31). Depth not printed: about 18 cm (a mug and the case's back); say what you used.
Size: 58 cm wide (x) by 18 cm deep (z) by 107 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a walnut strip case of 20 pigeon-holes 6 x 5 1/2 in (15 x 14 cm), hung on the wall; varnished walnut.
Wear and age: dusty on top, the holes' edges worn pale where mugs slide in and out.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - carcass: walnut, grain Y
  - shelves: walnut, the strips, grain X
  - crest: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 6 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch
  - Theo. A. Kochs, Illustrated Catalogue of Barbers' Supplies, Spring 1888 (Chicago) (1888): mug cases pp. 57-60, cabinets and work-stands pp. 62-63, bath outfits, tubs, heaters and mats pp. 104-108 ('a one-tub bath outfit can be set up in a room eight feet square'). https://archive.org/details/illustratedcatal03koch

JOB STROP (id `strop`, 2 needed: shop)
What: the strop hung from each chair, leather one side and canvas the other: his habit (people.json: strops while he listens).
Sources say: Kochs 1884 p. 78 and Montgomery Ward 1878: swing strops (one strip Russia leather, one canvas) on a swivel with a handle; no length printed: take it from a period example and cite it.
Size: 6 cm wide (x) by 1 cm deep (z) by 60 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a swing strop: Russia leather and canvas strips on a nickel or brass swivel and a leather handle; leather darkened and polished by use.
Wear and age: the leather glassy and dark in the middle where the razor runs, curled at its edges.
Breaks: cloth (leather and canvas strips hang and swing).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch
  - Montgomery Ward & Co., Catalogue No. 21, Spring and Summer (1878): razors and strops listed with prices. https://archive.org/details/ward1878

Hand it over, never install it: push only to a branch named chatgpt/barber-day3 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 4: bath_tub, cold_water_tank, razor, shaving_mug (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The barber's (Barber & Bathhouse, lot 13). A barber shop and bathhouse on Main Street, Colorado, 1882: a plain, careful, well-kept two-chair shop with two bath rooms behind it, three years old. The barber keeps his tools and his white jacket spotless; the building is common sawn pine, painted; the fittings are the cheapest of an 1880s barbers' supply catalogue, kept as well as the best. A shave ten cents, a bath twenty-five.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB BATH_TUB (id `bath_tub`, 2 needed: bath_1, bath_2)
What: the bath: a copper-lined tub in a pine case, hot from the heater room's pipe.
Sources say: Kochs 1884 p. 55 and 1888 p. 105: copper or zinc tubs in plain pine casings, 5 1/2 ft long, 24 in wide and 19 in deep outside; copper of 10-20 oz.
Size: 168 cm wide (x) by 61 cm deep (z) by 48 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a sheet-copper liner (10-20 oz) in a plain pine casing, a waste plug and a nickel cock at the foot; pine oiled and paint-free, copper.
Wear and age: the pine darkened and water-stained at the floor and the rim, the copper dull brown with green at the seams and bright where scrubbed.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - side_front: pine boards, grain X
  - side_back: pine boards, grain X
  - end_head: pine, grain Z
  - end_foot: pine, grain Z
  - rim: pine cap boards, grain X
  - liner: copper
  - cock: nickel
Breaks: members: the pine case cracks along its grain; the copper liner dents and holes (solid metal); it holds water (`holds`, PropContents: about 300 l to the rim, a bath's 150 l) and leaks where holed.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 4 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch
  - Theo. A. Kochs, Illustrated Catalogue of Barbers' Supplies, Spring 1888 (Chicago) (1888): mug cases pp. 57-60, cabinets and work-stands pp. 62-63, bath outfits, tubs, heaters and mats pp. 104-108 ('a one-tub bath outfit can be set up in a room eight feet square'). https://archive.org/details/illustratedcatal03koch

JOB COLD_WATER_TANK (id `cold_water_tank`, 1 needed: heater_room)
What: the cold-water tank: the town has no water pressure, so the water wagon fills it (DESIGN §11's sprinkling wagon is a water source).
Sources say: Kochs 1884 p. 55: pine tanks with iron hoops for towns with no water pressure; 200 gallons is 3 ft 7 in across by 4 ft tall.
Size: 109 cm wide (x) by 109 cm deep (z) by 122 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: pine staves with iron hoops, an open top with a board lid, a brass cock near its foot; pine unpainted, iron.
Wear and age: the staves dark and swollen, white lime crust at the waterline, rust runs under each hoop.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - staves: pine (one member a stave, as the kit barrel's), grain Y
  - bottom: pine, grain X
  - lid: pine boards, grain X
  - hoops: iron
  - cock: brass
Breaks: members: one a stave (as the kit barrel's), cracking along the grain; holds water (`holds`, 757 l) and leaks by Torricelli where holed (PropContents).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 5 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch

JOB RAZOR (id `razor`, 4 needed: shop)
What: his razors, open and closed, on the cases' marble.
Sources say: Kochs 1884 p. 79: razors 4/8 to 7/8 in wide; Montgomery Ward 1878 lists them. Make a 6/8 in blade; take its length from a measured period razor and cite it. One prop, opening at its pivot (two pieces: blade, scales).
Size: 3 cm wide (x) by 2 cm deep (z) by 17 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a hollow-ground steel blade 6/8 in wide in a horn or bone scale; steel bright and oiled; horn.
Wear and age: the scales scratched, the blade bright.
Breaks: solid (steel blade and horn scales; the blade folds at its pivot).
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch
  - Montgomery Ward & Co., Catalogue No. 21, Spring and Summer (1878): razors and strops listed with prices. https://archive.org/details/ward1878

JOB SHAVING_MUG (id `shaving_mug`, 16 needed: shop)
What: a regular's own mug, his name in gold opposite the handle.
Sources say: Kochs 1884 p. 77: 'medium size', the owner's name in gold letters opposite the handle; no size printed: it must fit a 6 x 5 1/2 in pigeon-hole. Leave the name a blank gilt cartouche (we letter the names).
Size: 10 cm wide (x) by 10 cm deep (z) by 9 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: white china (ironstone), gilt lettering; a cake of soap inside; glazed china.
Wear and age: crazed glaze, the gilt rubbed on the most used, a soap ring inside.
Breaks: GlassProp: china chips, cracks, shatters.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15): chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. https://archive.org/details/pricelistbarbers00koch

Hand it over, never install it: push only to a branch named chatgpt/barber-day4 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-barber-import-<day>`, as #1940 did (PR #2021):

1. The review comes first (Sean, 2026-12-17, #2030): every ChatGPT batch is reviewed by a Claude session before any of it goes in, against this plan and the props already in the game: size, look (#2022's wear), kit file, breakage, cost, renders in the valley and one blind critic round; a verdict a prop: in, fix (a note Sean pastes to ChatGPT) or drop. The batch on ChatGPT's `chatgpt/<what>` branch is never merged as it stands: the session branches from main and brings in only what passes (sources, LODs and previews stay on ChatGPT's branch).
2. Read the batch's branch and README; check it touched only its own folder (the hand-over rule above), no paid, licensed or bundle files (chatgpt-assets.md "Never"); open the GLB headless and list its objects against the job's pieces (names, Grain_ empties).
3. Check scale and pivot against the plan's size (2 cm), +Z front, origin on the floor at the base's middle (a wall prop: its back; a hinged part: its hinge); count triangles and texture sizes against the job's budget.
4. Copy the GLB (its embedded maps taken out, as `experiments/prop_lab/barber_bathhouse/integrate.py` does) and its maps to `assets/props/models/<id>.glb` and `<id>_albedo.png`, `<id>_orm.png` (their .import as the doctor's: mode 2, mipmaps; lane trap); credit "made by ChatGPT, 2026-12" in `CREDITS.md`.
5. Write the kit file `assets/props/kit/<id>.json`: one member a piece (`draw: {shape: mesh, model: <id>, part: <piece>}`), its box, wood (`oak`, `pine`...) and grain from its Grain_ empty, `seat` for a seat, `holds` for what holds water, `in_game: false` until judged; glass as GlassProp, metal solid.
6. Place it from the plan: a new dressing batch in the building's spec (or its factory script, never the JSON by hand where a script writes it), at the plan's (x, z) and facing; `use` points for what a man uses.
7. The in-game tests as #1940's (`tests/test_chatgpt_furniture.gd`): it loads and stands; a kick slides or tips it; a square shot holes a board and a grazing one splits it along its grain; a man dropped on it; a seat sits a man (thigh clearance); what holds water leaks when holed. One test file a building (`tests/test_<name>_props.gd`).
8. Its cost: draws, triangles and video memory with the building's props in view (`tools/perf_bench.gd`), against the 1 ms of "everything else" (`config/frame_budget.tres`); memory a member against the 15 KB rule.
9. Render it in the valley by day and lamplight beside the room's other props (software; GPU only for the judged round, #1565), one blind critic round (a second only if the first fails), then the `waiting on Sean` sheet: pass, fix (the note to paste to ChatGPT) or fail.

**Where each goes** (from the plan):

| Kit | Room | Qty | Place | Size cm | Class |
| --- | --- | --- | --- | --- | --- |
| `barber_pole` | walk | 1 | (0.4, -2.1), facing 0 | 46 x 46 x 213 | large |
| `barber_chair` | shop | 1 | (1.35, 1.8), facing 270 | 66 x 90 x 120 | furniture |
| `barber_chair` | shop | 1 | (1.35, 3.95), facing 270 | 66 x 90 x 120 | furniture |
| `dressing_case` | shop | 1 | (0.29, 1.8), facing 90 | 124 x 38 x 217 | large |
| `dressing_case` | shop | 1 | (0.29, 3.95), facing 90 | 124 x 38 x 217 | large |
| `mug_case` | shop | 1 | (0.19, 5.4), facing 90 | 58 x 18 x 107 | furniture |
| `shaving_mug` | shop | 16 | in 16 of the mug case's 20 holes, and 2 on the first case's marble | 10 x 10 x 9 | hand-held |
| `razor` | shop | 4 | two on each case's marble, one open | 3 x 2 x 17 | hand-held |
| `strop` | shop | 2 | hung on each chair's back, on its hook | 6 x 1 x 60 | counter-top |
| `hone` | shop | 1 | on the first case's marble | 21 x 5 x 3 | hand-held |
| `barber_washstand` | shop | 1 | (0.36, 6.6), facing 90 | 76 x 51 x 102 | furniture |
| `bath_tub` | bath_1 | 1 | (1.32, 9.5), facing 0 | 168 x 61 x 48 | furniture |
| `bath_tub` | bath_2 | 1 | (3.86, 9.5), facing 0 | 168 x 61 x 48 | furniture |
| `bath_heater` | heater_room | 1 | (2.6, 10.4), facing 0 | 152 x 61 x 150 | large |
| `cold_water_tank` | heater_room | 1 | (0.75, 11.4), facing 0 | 109 x 109 x 122 | furniture |
