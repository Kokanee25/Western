# The livery and feed stable: the ChatGPT package (#2189)

Written by `tools/props/building_plan.py livery` from the plan ([`livery-plan.md`](livery-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **21 new props in 7 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## Day 1: hay_fork, hay_mow (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The livery and feed stable. The livery and feed stable, Main Street, a Colorado silver town, 1882: a board-and-batten barn raised in 1879 and never painted but for its sign, run by an old Army teamster with failing eyes and very little money. Everything is plain, bought cheap from a hardware catalogue or made on the place, and used every day by one man and nine horses. Closed kerosene lanterns only, never an open flame near the hay. Dust, straw, horsehair and leather oil on everything; nothing new, nothing broken past use.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB HAY_FORK (id `hay_fork`, 3 needed: passage)
What: pitches hay down the chutes and into the racks; Hiram stands inside the shut doors with one when there's shooting.
Sources say: Carolan 1883 pp. 293-294: hay forks, 3 tine, oval, strap ferrule, 13 to 16 in tines, 6 ft handles.
Size: 23 cm wide (x) by 14 cm deep (z) by 218 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: three oval steel tines 14 in long, a strap ferrule, a 6 ft ash handle; bare ash, oiled; steel.
Wear and age: handle grey and polished at the two grips, tines bright, one a little bent.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - handle: ash, grain Y
  - head: steel
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.3 to 5 m (carried and used).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Carolan, Cory & Co., San Francisco, Illustrated Catalogue of Hardware (1883): hay forks of 3 oval tines 13-16 in on a 6 ft handle; manure forks of 4 and 5 tines, D or long handle; the Lightning hay knife; japanned harness hooks 5.5 and 6 in; curry combs of 8 bars; steel hay hooks https://archive.org/details/CarolanCoryIllusCatalogueOfHardware

JOB HAY_MOW (id `hay_mow`, 8 needed: loft)
What: loose hay in the mow: what the horses eat and what a fire wants.
Sources say: Fisher 1880: a ton of settled hay is about 500 cubic feet. A heap that tiles beside another, one flat back, a cut face at the front; alpha cards only for the loose fringe. Two shapes if the budget allows.
Size: 300 cm wide (x) by 260 cm deep (z) by 170 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: loose cured meadow hay, a rounded heap cut to a face on one side; green-grey outside, greener in the cut face.
Wear and age: dusty and bleached on top, a man's hollow in one.
Breaks: solid and soft: a man sinks in and it hides him; burns at once and hot.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 20 m (and from the street through the hay door).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Fisher's Grain Tables (1880): a ton of settled hay 500 cubic feet https://archive.org/details/fishersgraintab00fishgoog
  - F.E. Kidder, Architect's and Builder's Pocket-Book (1895 printing): 80 lb a square foot for hay lofts (p. 426) https://archive.org/details/architectsandbu01kiddgoog

Hand it over, never install it: push only to a branch named chatgpt/livery-day1 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 2: piano_box_buggy, whip_rack, feed_measure (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The livery and feed stable. The livery and feed stable, Main Street, a Colorado silver town, 1882: a board-and-batten barn raised in 1879 and never painted but for its sign, run by an old Army teamster with failing eyes and very little money. Everything is plain, bought cheap from a hardware catalogue or made on the place, and used every day by one man and nine horses. Closed kerosene lanterns only, never an open flame near the hay. Dust, straw, horsehair and leather oil on everything; nothing new, nothing broken past use.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB PIANO_BOX_BUGGY (id `piano_box_buggy`, 1 needed: wagon_shed)
What: the one buggy for hire: a man courting, the doctor when his own is broken.
Sources say: Muncie 1890: piano box body 24 x 52 in, 8 in deep; wheels 38 and 42 in; track 4 ft 8 in (142 cm); three-bow top; black body. Size here is without the shafts; shaft length wasn't in the page: about 6.5 ft, check it. Wheels turn on their axles: each wheel's origin at its hub.
Size: 165 cm wide (x) by 250 cm deep (z) by 205 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a piano-box body 24 x 52 in and 8 in deep on side bars, four hickory wheels 38 in in front and 42 behind with steel tyres, a leather three-bow top folded back, ash shafts; body black, gear dark green with a thin line, leather black.
Wear and age: varnish crazed and chalky, green gone at the hubs, a patched seat, mud to the axles; the top's leather cracked at the folds.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - body: poplar, grain Z
  - seat: poplar and leather, grain X
  - top: leather on ash bows
  - dash: leather on iron
  - side_bar_l: ash, grain Z
  - side_bar_r: ash, grain Z
  - axle_front: ash and steel, grain X
  - axle_rear: ash and steel, grain X
  - wheel_fl: hickory with a steel tyre
  - wheel_fr: hickory with a steel tyre
  - wheel_rl: hickory with a steel tyre
  - wheel_rr: hickory with a steel tyre
  - shaft_l: ash, grain Z
  - shaft_r: ash, grain Z
  - springs: steel
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 40 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Special no. 12: Muncie buggies (1890): piano-box buggy: body 24 x 52 in, 8 in deep; wheels 38 and 42 in; track 4 ft 8 in; three-bow top https://archive.org/details/specialno12munci00munc

JOB WHIP_RACK (id `whip_rack`, 1 needed: office)
What: buggy whips hung by their butts, one goes out with each rig.
Sources say: Harney 1870: whips hang heavy end down in the harness room. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 60 cm wide (x) by 8 cm deep (z) by 190 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: pine board with turned pegs; four whips, rattan stocks covered in black braided thread, a silk snapper; board oiled dark, whips black.
Wear and age: board greasy round the pegs; one whip mended with waxed thread, one snapper gone.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - board: pine, grain X
  - whip_1: rattan, grain Y
  - whip_2: rattan, grain Y
  - whip_3: rattan, grain Y
  - whip_4: rattan, grain Y
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 1 to 3 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - G.E. Harney, Stables, Outbuildings and Fences (1870): stalls 5 x 9 ft, passage 7 ft, carriage doors 9 x 9 ft swinging out on strap hinges, feed room 8 x 9 ft with zinc-lined bins, harness room with stove and flue, a man's room, hay hoisted at a loft door by a crane; joists 3 x 10 in (plates 1-25, read as OCR) https://archive.org/details/stablesoutbuildi00harnrich
  - R.S. Luqueer & Co., New York, harness and stable goods catalogue (1890): feed measures of 1 and 4 quarts, stable pails, a movable harness horse with hooks, wagon jacks, rope and leather halters (pp. 127-153) https://archive.org/details/illustratedcatal00rslu

JOB FEED_MEASURE (id `feed_measure`, 2 needed: feed_room)
What: four quarts: about 3 to 4 lb of oats, one feed.
Sources say: Luqueer 1890 p. 127: feed measures of 1 and 4 quarts. Four dry quarts is 269 cubic inches: keep the inside volume to that.
Size: 22 cm wide (x) by 22 cm deep (z) by 18 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: bent ash hoop, pine bottom, iron rim band; bare, burnished.
Wear and age: dark at the rim from hands, a split hoop laced with wire.
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.3 to 2 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - R.S. Luqueer & Co., New York, harness and stable goods catalogue (1890): feed measures of 1 and 4 quarts, stable pails, a movable harness horse with hooks, wagon jacks, rope and leather halters (pp. 127-153) https://archive.org/details/illustratedcatal00rslu
  - J. Stewart, The Stable Book, American edition (1864 printing): manger top 3 ft 6 in to 4 ft; stall sides 7 ft at the head, 5 or 4 at the heel; livery horses about 10 lb of grain and 12 lb of hay in three feeds; watering https://archive.org/details/stablebookbeing00allegoog

Hand it over, never install it: push only to a branch named chatgpt/livery-day2 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 3: harness_horse, corn_sheller, grooming_box (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The livery and feed stable. The livery and feed stable, Main Street, a Colorado silver town, 1882: a board-and-batten barn raised in 1879 and never painted but for its sign, run by an old Army teamster with failing eyes and very little money. Everything is plain, bought cheap from a hardware catalogue or made on the place, and used every day by one man and nine horses. Closed kerosene lanterns only, never an open flame near the hay. Dust, straw, horsehair and leather oil on everything; nothing new, nothing broken past use.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB HARNESS_HORSE (id `harness_horse`, 1 needed: harness_room)
What: a wooden horse to hang and oil a set of harness on.
Sources say: Luqueer 1890 sells a 'movable wooden harness horse, with hooks'. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 120 cm wide (x) by 55 cm deep (z) by 115 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: pine A-frame trestle with a padded top rail and iron hooks; bare, oiled black where harness hangs.
Wear and age: years of oil and dressing: black and shiny on the rail, dusty at the feet, one foot shimmed.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - top_rail: pine, grain X
  - leg_fl: pine, grain Y
  - leg_fr: pine, grain Y
  - leg_bl: pine, grain Y
  - leg_br: pine, grain Y
  - tie_l: pine, grain Z
  - tie_r: pine, grain Z
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 4 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - R.S. Luqueer & Co., New York, harness and stable goods catalogue (1890): feed measures of 1 and 4 quarts, stable pails, a movable harness horse with hooks, wagon jacks, rope and leather halters (pp. 127-153) https://archive.org/details/illustratedcatal00rslu

JOB CORN_SHELLER (id `corn_sheller`, 1 needed: feed_room)
What: ear corn in at the top, a crank, a spiked wheel.
Sources say: Ames 1893 figs. 404-407: hand corn shellers with one hopper and an outside balance wheel. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 60 cm wide (x) by 45 cm deep (z) by 95 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a pine box on four legs with a cast-iron wheel, crank and hopper; green paint, black iron.
Wear and age: paint rubbed off round the hopper, red cob dust below.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - box: pine, grain Y
  - leg_fl: pine, grain Y
  - leg_fr: pine, grain Y
  - leg_bl: pine, grain Y
  - leg_br: pine, grain Y
  - wheel: cast iron
  - crank: iron
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 3 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Ames Plow Company, Illustrated Catalogue (1893): Rich's lever feed-cutter in four sizes (fig. 442); hand corn shellers; a grapple 'for hoisting baled hay into stable lofts'; no overall sizes in the text https://archive.org/details/AmesPlowCoIllusCatalogue1893

JOB GROOMING_BOX (id `grooming_box`, 2 needed: passage)
What: a curry comb, a wood-backed brush, a hoof pick and a rag: every horse in is rubbed down.
Sources say: Ward 1878: horse brushes, wood back, large, 35 cents; Carolan 1883: curry combs, 8 bar, iron, japanned. The box is proposed.
Size: 42 cm wide (x) by 22 cm deep (z) by 24 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a pine carrying box; an 8-bar japanned iron curry comb; a wood-backed bristle brush; an iron hoof pick; bare pine, black japan.
Wear and age: greasy, full of horse hair, the comb's japan worn to rust.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - box: pine, grain X
  - comb: iron
  - brush: beech and bristle, grain X
  - pick: iron
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.3 to 2 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Montgomery Ward & Co. catalogue no. 21 (1878): No. 0 tubular lantern, wire guard, $1.00; wood-backed horse brushes 35 c, curry combs, plaid horse blankets 96 c; Morgan, McClellan and Mexican tree saddles; buffalo robes https://archive.org/details/ward1878
  - Carolan, Cory & Co., San Francisco, Illustrated Catalogue of Hardware (1883): hay forks of 3 oval tines 13-16 in on a 6 ft handle; manure forks of 4 and 5 tines, D or long handle; the Lightning hay knife; japanned harness hooks 5.5 and 6 in; curry combs of 8 bars; steel hay hooks https://archive.org/details/CarolanCoryIllusCatalogueOfHardware

Hand it over, never install it: push only to a branch named chatgpt/livery-day3 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 4: feed_cutter, oat_bin, lantern_hood (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The livery and feed stable. The livery and feed stable, Main Street, a Colorado silver town, 1882: a board-and-batten barn raised in 1879 and never painted but for its sign, run by an old Army teamster with failing eyes and very little money. Everything is plain, bought cheap from a hardware catalogue or made on the place, and used every day by one man and nine horses. Closed kerosene lanterns only, never an open flame near the hay. Dust, straw, horsehair and leather oil on everything; nothing new, nothing broken past use.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB FEED_CUTTER (id `feed_cutter`, 1 needed: feed_room)
What: cuts hay and straw to chaff for the mixed feed: a trough, a long knife on a lever.
Sources say: Ames 1893 fig. 442, Rich's Improved Lever Feed-Cutter with the curved knife, held at both ends, four sizes. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 125 cm wide (x) by 45 cm deep (z) by 100 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: hardwood trough on four legs, a cast-iron mouth and a curved steel knife on a long lever; red paint worn to grey wood; knife bright at the edge.
Wear and age: paint left only in the corners, chaff in the trough, the lever's grip polished.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - trough: ash, grain X
  - leg_fl: ash, grain Y
  - leg_fr: ash, grain Y
  - leg_bl: ash, grain Y
  - leg_br: ash, grain Y
  - mouth: cast iron
  - knife: steel
  - lever: ash, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 3 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Ames Plow Company, Illustrated Catalogue (1893): Rich's lever feed-cutter in four sizes (fig. 442); hand corn shellers; a grapple 'for hoisting baled hay into stable lofts'; no overall sizes in the text https://archive.org/details/AmesPlowCoIllusCatalogue1893

JOB OAT_BIN (id `oat_bin`, 1 needed: feed_room)
What: holds the oats; three lids for oats, cracked corn and bran.
Sources say: Farm Conveniences 1884 p. 9: a plain grain box 'about four feet in height' with a hinged lid, and a small door about 1 ft from the bottom so the last grain is reached; Harney 1870: plank bins, joints protected by zinc. Length and depth are proposed.
Size: 180 cm wide (x) by 75 cm deep (z) by 120 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: 1 in pine boards on 2x4 corner posts, sloped hinged lids, the seams lined with zinc; unpainted; zinc strips at the joints; iron strap hinges.
Wear and age: lids dished and polished by forearms, rat-gnawed at one low corner and tinned over, oat dust in every seam.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - front: pine, grain X
  - back: pine, grain X
  - end_l: pine, grain Z
  - end_r: pine, grain Z
  - divider_1: pine, grain Z
  - divider_2: pine, grain Z
  - bottom: pine, grain X
  - lid_1: pine, grain X
  - lid_2: pine, grain X
  - lid_3: pine, grain X
  - hinges: iron
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 3 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Farm Conveniences, Orange Judd (1884): an oat bin about 4 ft high with an opening low in its front; a manger's front plank 1 ft wide, 2.5 ft up; a bolted farm wheelbarrow (fig. 133), no size given https://archive.org/details/farmconvenience00hals
  - G.E. Harney, Stables, Outbuildings and Fences (1870): stalls 5 x 9 ft, passage 7 ft, carriage doors 9 x 9 ft swinging out on strap hinges, feed room 8 x 9 ft with zinc-lined bins, harness room with stove and flue, a man's room, hay hoisted at a loft door by a crane; joists 3 x 10 in (plates 1-25, read as OCR) https://archive.org/details/stablesoutbuildi00harnrich

JOB LANTERN_HOOD (id `lantern_hood`, 2 needed: passage)
What: a wide tin disc between the lantern and the loft's boards.
Sources say: HABS CA-2735 photograph 12: an 'original oil lamp with fireproof hood', a wide sheet-metal disc with a toothed rim over a hanging lamp. Its diameter is scaled by eye: check against the photograph.
Size: 60 cm wide (x) by 60 cm deep (z) by 10 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: tinned sheet iron, a rolled rim; tin gone grey.
Wear and age: sooted black underneath, a kink in the rim.
Breaks: solid (one rigid piece).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 1 to 6 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Plaza Stable, San Juan Bautista, HABS CA-2735 (photographs) (2002 record): a surviving western stable: outward plank double doors, a loft door over each, a stall row, harness hung on the stall posts, hay drops, a hanging lamp under a wide metal hood https://www.loc.gov/pictures/item/ca3140/

Hand it over, never install it: push only to a branch named chatgpt/livery-day4 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 5: manure_fork, stable_barrow, rope_halter (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The livery and feed stable. The livery and feed stable, Main Street, a Colorado silver town, 1882: a board-and-batten barn raised in 1879 and never painted but for its sign, run by an old Army teamster with failing eyes and very little money. Everything is plain, bought cheap from a hardware catalogue or made on the place, and used every day by one man and nine horses. Closed kerosene lanterns only, never an open flame near the hay. Dust, straw, horsehair and leather oil on everything; nothing new, nothing broken past use.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB MANURE_FORK (id `manure_fork`, 2 needed: passage)
What: the forty forkfuls a morning that pay for Wiley's bed.
Sources say: Carolan 1883 p. 293: manure forks of 4 or 5 tines, long or D handle. Overall length proposed.
Size: 22 cm wide (x) by 18 cm deep (z) by 125 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: five round steel tines, a strap ferrule, a D-handled ash shaft; bare ash; steel.
Wear and age: caked dry at the shoulders, the D split and bound with rawhide.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - handle: ash, grain Y
  - grip: ash, grain X
  - head: steel
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.3 to 5 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Carolan, Cory & Co., San Francisco, Illustrated Catalogue of Hardware (1883): hay forks of 3 oval tines 13-16 in on a 6 ft handle; manure forks of 4 and 5 tines, D or long handle; the Lightning hay knife; japanned harness hooks 5.5 and 6 in; curry combs of 8 bars; steel hay hooks https://archive.org/details/CarolanCoryIllusCatalogueOfHardware

JOB STABLE_BARROW (id `stable_barrow`, 1 needed: passage)
What: takes the manure to the heap by the lane.
Sources say: Farm Conveniences 1884 p. 168, fig. 133: a fixed-sided box barrow bolted at every part. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 65 cm wide (x) by 150 cm deep (z) by 60 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a plank box bolted on two ash shafts, a wooden wheel with an iron tyre; unpainted.
Wear and age: stained dark inside, straw stuck to it, the wheel's rim loose.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - shaft_l: ash, grain Z
  - shaft_r: ash, grain Z
  - box_side_l: pine, grain Z
  - box_side_r: pine, grain Z
  - box_front: pine, grain X
  - bottom: pine, grain Z
  - leg_l: ash, grain Y
  - leg_r: ash, grain Y
  - wheel: oak with an iron tyre
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Farm Conveniences, Orange Judd (1884): an oat bin about 4 ft high with an opening low in its front; a manger's front plank 1 ft wide, 2.5 ft up; a bolted farm wheelbarrow (fig. 133), no size given https://archive.org/details/farmconvenience00hals

JOB ROPE_HALTER (id `rope_halter`, 8 needed: stalls_west)
What: what a stalled horse wears, its rope through the manger with a wood block on the end.
Sources say: Luqueer 1890: rope halters; Farm Appliances 1887 p. 8: the halter runs through a hole in the manger to a wooden block that takes up the slack. Sized to a 15-hand horse's head.
Size: 24 cm wide (x) by 30 cm deep (z) by 42 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: 0.5 in manila rope, spliced, a turned maple block; bare.
Wear and age: stiff, chewed at the end.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - rope: manila
  - block: maple, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 5 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - R.S. Luqueer & Co., New York, harness and stable goods catalogue (1890): feed measures of 1 and 4 quarts, stable pails, a movable harness horse with hooks, wagon jacks, rope and leather halters (pp. 127-153) https://archive.org/details/illustratedcatal00rslu
  - Farm Appliances, G.A. Martin (1887): 'Lanterns in the Barn': a wire the length of the stable behind the stalls with a sliding hook; hay chutes wider at the foot; a home-made wagon jack 2.5 ft long; the halter's tie block; a salt box https://archive.org/details/farmappliancespr00martrich

Hand it over, never install it: push only to a branch named chatgpt/livery-day5 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 6: horse_blanket, hay_knife, lantern_slide_hook, harness_hook (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The livery and feed stable. The livery and feed stable, Main Street, a Colorado silver town, 1882: a board-and-batten barn raised in 1879 and never painted but for its sign, run by an old Army teamster with failing eyes and very little money. Everything is plain, bought cheap from a hardware catalogue or made on the place, and used every day by one man and nine horses. Closed kerosene lanterns only, never an open flame near the hay. Dust, straw, horsehair and leather oil on everything; nothing new, nothing broken past use.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB HORSE_BLANKET (id `horse_blanket`, 3 needed: stalls_east)
What: thrown over a sweated horse; also what goes over its eyes in a fire.
Sources say: Ward 1878 no. 1615: 'Horse Blankets, plaid, 1 buckle' 96 cents. Folded size proposed; a second mesh hung over a rail is welcome.
Size: 75 cm wide (x) by 45 cm deep (z) by 12 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: wool plaid, folded in four, one buckle strap; brown and grey plaid.
Wear and age: hair all over it, one corner chewed.
Breaks: cloth: a loose soft prop; burns fast.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 5 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Montgomery Ward & Co. catalogue no. 21 (1878): No. 0 tubular lantern, wire guard, $1.00; wood-backed horse brushes 35 c, curry combs, plaid horse blankets 96 c; Morgan, McClellan and Mexican tree saddles; buffalo robes https://archive.org/details/ward1878
  - Anna Sewell, Black Beauty, ch. 16 (the stable fire) (1877): the horses refuse a frightened hostler; a calm groom ties his scarf over their eyes and leads them out; the first one's whinny gives the next courage https://archive.org/details/blackbeautyhisgr00sewe_1

JOB HAY_KNIFE (id `hay_knife`, 1 needed: loft)
What: saws a face down through packed hay.
Sources say: Carolan 1883 p. 294: the 'Lightning' hay knife. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 18 cm wide (x) by 6 cm deep (z) by 95 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a serrated steel blade with two wooden grips; bright steel, bare grips.
Wear and age: rust at the root, grips dark.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - blade: steel
  - grip_top: ash, grain X
  - grip_side: ash, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 4 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Carolan, Cory & Co., San Francisco, Illustrated Catalogue of Hardware (1883): hay forks of 3 oval tines 13-16 in on a 6 ft handle; manure forks of 4 and 5 tines, D or long handle; the Lightning hay knife; japanned harness hooks 5.5 and 6 in; curry combs of 8 bars; steel hay hooks https://archive.org/details/CarolanCoryIllusCatalogueOfHardware

JOB LANTERN_SLIDE_HOOK (id `lantern_slide_hook`, 2 needed: passage)
What: the hook that runs on the wire behind the stalls, so a lantern is never set down in straw.
Sources say: Farm Appliances 1887 p. 84: 'A wire running the whole length of the horse stable, at the rear of the stalls, and furnished with a sliding hook'. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 6 cm wide (x) by 4 cm deep (z) by 16 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: wrought iron: an S hook with a grooved porcelain or iron runner at its top; black iron.
Wear and age: runner worn bright, soot above.
Breaks: GlassProp: chips, cracks, shatters.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 1 to 6 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Farm Appliances, G.A. Martin (1887): 'Lanterns in the Barn': a wire the length of the stable behind the stalls with a sliding hook; hay chutes wider at the foot; a home-made wagon jack 2.5 ft long; the halter's tie block; a salt box https://archive.org/details/farmappliancespr00martrich

JOB HARNESS_HOOK (id `harness_hook`, 14 needed: stalls_west)
What: on every heel post: this horse's bridle, collar or halter.
Sources say: Carolan 1883: japanned iron harness hooks, 5.5 and 6 in long; the Plaza Stable hangs harness on its stall posts.
Size: 4 cm wide (x) by 12 cm deep (z) by 15 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron, a double hook on a plate with two screws; black japan.
Wear and age: japan gone where straps ride.
Breaks: solid (one rigid piece).
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.3 to 4 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Carolan, Cory & Co., San Francisco, Illustrated Catalogue of Hardware (1883): hay forks of 3 oval tines 13-16 in on a 6 ft handle; manure forks of 4 and 5 tines, D or long handle; the Lightning hay knife; japanned harness hooks 5.5 and 6 in; curry combs of 8 bars; steel hay hooks https://archive.org/details/CarolanCoryIllusCatalogueOfHardware
  - Plaza Stable, San Juan Bautista, HABS CA-2735 (photographs) (2002 record): a surviving western stable: outward plank double doors, a loft door over each, a stall row, harness hung on the stall posts, hay drops, a hanging lamp under a wide metal hood https://www.loc.gov/pictures/item/ca3140/

Hand it over, never install it: push only to a branch named chatgpt/livery-day6 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 7: hay_tackle, wagon_jack, salt_box (7 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The livery and feed stable. The livery and feed stable, Main Street, a Colorado silver town, 1882: a board-and-batten barn raised in 1879 and never painted but for its sign, run by an old Army teamster with failing eyes and very little money. Everything is plain, bought cheap from a hardware catalogue or made on the place, and used every day by one man and nine horses. Closed kerosene lanterns only, never an open flame near the hay. Dust, straw, horsehair and leather oil on everything; nothing new, nothing broken past use.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB HAY_TACKLE (id `hay_tackle`, 2 needed: loft)
What: the hay beam's block, fall and hook: a bale or a slung load up from a wagon in the street.
Sources say: Harney 1870: a loft door 'with a heavy crane over it, to be used for hoisting feed from wagons outside', a 'tackle and fall'; Ames 1893 sells a grapple for baled hay. Give the closed-up set (blocks 60 cm apart); the game draws the long rope itself. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 28 cm wide (x) by 20 cm deep (z) by 140 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: two double wood-shell blocks with iron straps, 0.75 in manila fall, an iron hook; bare ash shells, black iron.
Wear and age: shells grey and split at one cheek, rope furred, hook polished.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - upper_block: ash, grain Y
  - lower_block: ash, grain Y
  - hook: iron
  - fall: manila
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 1 to 25 m (the street).
References (size and shape from these; make your own shape, no copied model, no brand):
  - G.E. Harney, Stables, Outbuildings and Fences (1870): stalls 5 x 9 ft, passage 7 ft, carriage doors 9 x 9 ft swinging out on strap hinges, feed room 8 x 9 ft with zinc-lined bins, harness room with stove and flue, a man's room, hay hoisted at a loft door by a crane; joists 3 x 10 in (plates 1-25, read as OCR) https://archive.org/details/stablesoutbuildi00harnrich
  - Ames Plow Company, Illustrated Catalogue (1893): Rich's lever feed-cutter in four sizes (fig. 442); hand corn shellers; a grapple 'for hoisting baled hay into stable lofts'; no overall sizes in the text https://archive.org/details/AmesPlowCoIllusCatalogue1893

JOB WAGON_JACK (id `wagon_jack`, 1 needed: wagon_shed)
What: lifts an axle to grease the hub.
Sources say: Farm Appliances 1887 pp. 40-41, figs. 39-40: a home-made jack 2.5 ft long, the lever 1 in stuff, the post and bearing piece 2.5 x 2.5 in, slotted, one pin.
Size: 14 cm wide (x) by 75 cm deep (z) by 75 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: an oak post, a lever and a bearing piece, one iron pin; bare, axle grease.
Wear and age: black with grease at the head, the lever's end battered.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - post: oak, grain Y
  - lever: oak, grain Z
  - bearing: oak, grain Y
  - pin: iron
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 5 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Farm Appliances, G.A. Martin (1887): 'Lanterns in the Barn': a wire the length of the stable behind the stalls with a sliding hook; hay chutes wider at the foot; a home-made wagon jack 2.5 ft long; the halter's tie block; a salt box https://archive.org/details/farmappliancespr00martrich
  - R.S. Luqueer & Co., New York, harness and stable goods catalogue (1890): feed measures of 1 and 4 quarts, stable pails, a movable harness horse with hooks, wagon jacks, rope and leather halters (pp. 127-153) https://archive.org/details/illustratedcatal00rslu

JOB SALT_BOX (id `salt_box`, 1 needed: stalls_east)
What: a lump of salt where the mules can reach it.
Sources say: Farm Appliances 1887 fig. 83: a salt box for the stable. No period page read gives its overall size: the size here is proportioned to a man's hand and use; find a dated catalogue cut and correct it, and say so in the README.
Size: 28 cm wide (x) by 18 cm deep (z) by 30 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: pine boards, a sloped lid on leather hinges; bare.
Wear and age: licked smooth and pale along its lip.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - back: pine, grain Y
  - front: pine, grain X
  - side_l: pine, grain Y
  - side_r: pine, grain Y
  - lid: pine, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 3 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Farm Appliances, G.A. Martin (1887): 'Lanterns in the Barn': a wire the length of the stable behind the stalls with a sliding hook; hay chutes wider at the foot; a home-made wagon jack 2.5 ft long; the halter's tie block; a salt box https://archive.org/details/farmappliancespr00martrich

Hand it over, never install it: push only to a branch named chatgpt/livery-day7 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-livery-import-<day>`, as #1940 did (PR #2021):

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
| `whip_rack` | office | 1 | (1.4, 3.4), facing 0: on the back wall over the bench | 60 x 8 x 190 | furniture |
| `harness_horse` | harness_room | 1 | (8.3, 4.3), facing 90: middle of the floor by the stove | 120 x 55 x 115 | furniture |
| `oat_bin` | feed_room | 1 | (8.75, 9.15), facing 0: along the back wall | 180 x 75 x 120 | furniture |
| `feed_measure` | feed_room | 2 | (8.3, 9.1): on the bin's lid | 22 x 22 x 18 | hand-held |
| `feed_cutter` | feed_room | 1 | (7.5, 8.6), facing 90: against the passage wall | 125 x 45 x 100 | furniture |
| `corn_sheller` | feed_room | 1 | (7.35, 7.3), facing 90: in the front corner | 60 x 45 x 95 | furniture |
| `lantern_slide_hook` | passage | 2 | (4.877, 4.1): on the wire down the passage's middle | 6 x 4 x 16 | hand-held |
| `lantern_hood` | passage | 2 | (4.877, 4): hung over each lantern | 60 x 60 x 10 | counter-top |
| `hay_fork` | passage | 3 | (6.75, 10.2), facing 270: in the tool rack on the passage post | 23 x 14 x 218 | large |
| `manure_fork` | passage | 2 | (6.75, 10.6), facing 270: in the tool rack | 22 x 18 x 125 | furniture |
| `stable_barrow` | passage | 1 | (6.2, 20.6), facing 0: by the back doors | 65 x 150 x 60 | furniture |
| `grooming_box` | passage | 2 | (3.1, 5.2), facing 90: on the box stall's ledge | 42 x 22 x 24 | counter-top |
| `rope_halter` | stalls_west | 8 | (0.7, 9.9): on each horse, or on the stall's hook | 24 x 30 x 42 | counter-top |
| `harness_hook` | stalls_west | 14 | (2.85, 8.2), facing 90: on each heel post, 1.5 m up | 4 x 12 x 15 | hand-held |
| `salt_box` | stalls_east | 1 | (9.5, 18.2), facing 270: on the wall by the end box | 28 x 18 x 30 | hand-held |
| `horse_blanket` | stalls_east | 3 | (6.95, 9.9), facing 0: over the stall sides by the feed room | 75 x 45 x 12 | furniture |
| `hay_mow` | loft | 8 | (1.5, 8): down both sides, clear of the chutes and of the flue by 1 m | 300 x 260 x 170 | large |
| `hay_knife` | loft | 1 | (2.6, 11): stuck in the cut face | 18 x 6 x 95 | furniture |
| `hay_tackle` | loft | 2 | (4.877, 0.15): on the beam's eye outside each hay door, drawn up | 28 x 20 x 140 | furniture |
| `piano_box_buggy` | wagon_shed | 1 | (-2, 12.4), facing 270: backed in, its shafts to the yard | 165 x 250 x 205 | large |
| `wagon_jack` | wagon_shed | 1 | (-0.6, 14.4), facing 0: by the wall | 14 x 75 x 75 | furniture |
