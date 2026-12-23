# The first house in town: the ChatGPT package (#2190)

Written by `tools/props/building_plan.py first_house` from the plan ([`first_house-plan.md`](first_house-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **16 new props in 5 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## Day 1: treadle_sewing_machine, parlour_base_burner, chamberstick (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The first house in town. A family's frame house on Main Street, a Colorado silver town, 1882: two storeys, white clapboard, a picket fence. A bank cashier and his wife, in their second year here from Utica, New York: some good walnut that came by rail and wagon, the rest plain store furniture. Kept very clean, used every day. Kerosene lamps, a coal stove, water from a pump in the yard. Nothing here is grand and nothing is ruined.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB TREADLE_SEWING_MACHINE (id `treadle_sewing_machine`, 1 needed: sewing)
What: she makes her own dresses and says the brown silk came from Utica.
Sources say: A treadle sewing machine of the early 1870s "fiddle base" kind: open cast-iron side frames, a wide treadle, a spoked wheel, a small walnut table with two drawers under its left end. Wheel, treadle and belt separate objects so the game can turn them. No maker's name or badge anywhere: plain gilt lines only.
Size: 79 cm wide (x) by 48 cm deep (z) by 91 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: an iron treadle stand, a walnut table with two drawers at the left, the black iron head on it; japanned black with worn gilt lines; the table varnished.
Wear and age: the treadle bright from feet, the gilt gone where the cloth runs, varnish ringed by an oil can.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - table_top: walnut, grain X
  - drawer_1: walnut, grain X
  - drawer_2: walnut, grain X
  - stand_l: cast iron
  - stand_r: cast iron
  - treadle: cast iron
  - wheel: cast iron
  - belt: leather
  - head: japanned iron
Breaks: the table and drawers crack along their grain (WoodFracture); the iron tips and is thrown, doesn't crack.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: a metre; it runs when she sews.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Singer New Family sewing machine, Smithsonian National Museum of American History (1873): wooden table, two drawers at the left, iron treadle stand: 36 x 31 x 19 in (read from a search extract; the record's own page was not opened) https://www.si.edu/object/nmah_645504

JOB PARLOUR_BASE_BURNER (id `parlour_base_burner`, 1 needed: parlour)
What: the parlour's one fire: a coal base burner that stays in all night, red through its mica doors.
Sources say: A square self-feeding base burner stove for coal: a square foot, an ash door, a fire pot behind three rows of small mica panes on the front and both sides, a plain top with a small urn. Mica panes separate objects so the game can light them from inside. The source gives 22 x 22 x 38 1/4 in without its urn; the urn brings it to about 43 in. No maker's name.
Size: 56 cm wide (x) by 56 cm deep (z) by 110 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron, nickel-plated rails and foot ring, mica in the doors; stove black, the nickel polished.
Wear and age: two winters: the black burnt grey round the fire pot, the nickel worn yellow where a foot rests, one mica pane cracked and smoked brown.
Breaks: solid iron (tipped and thrown, dented, not cracked); the mica panes break.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: a metre; its glow lights the room at night.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Elterich Art Tile Stoves (1890): self-feeding parlour stoves: No. 2 a square base burner 22 x 22 in, about 38 1/4 in high without its urn. Late: proportions https://archive.org/details/eltericharttiles00elte

JOB CHAMBERSTICK (id `chamberstick`, 1 needed: hall)
What: the candle by the stair: lit from the hall lamp at ten and carried up.
Sources say: A plain household chamberstick: a round pan with a turned-up rim, a ring handle at its side, a short socket. The candle is a separate object with its wick, half burned; no flame (the game lights it).
Size: 14 cm wide (x) by 14 cm deep (z) by 14 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: tin, a ring handle, a stub of tallow candle in its socket; bright once, now dull.
Wear and age: wax run down the pan and scraped off, the tin dented at the rim, soot at the socket.
Breaks: a loose rigid prop (LooseProp); the candle its own piece.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: half a metre: it is carried in a hand.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Tin chamber candlestick, The Henry Ford (1860-1900): 5 1/2 in high, 5 1/2 in across (read from a search extract) https://www.thehenryford.org/collections/explore/artifact/181327
  - C. E. Beecher and H. B. Stowe, The American Woman's Home (1869): lamps (pp. 363-365): small hand lamps with handles for carrying about, a student lamp to read by, broad-bottomed metal lamps for the kitchen, the entry lamp filled every day, paper spills on the mantel https://archive.org/details/cu31924032631412

Hand it over, never install it: push only to a branch named chatgpt/first_house-day1 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 2: whatnot, rocking_chair, hooked_rug (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The first house in town. A family's frame house on Main Street, a Colorado silver town, 1882: two storeys, white clapboard, a picket fence. A bank cashier and his wife, in their second year here from Utica, New York: some good walnut that came by rail and wagon, the rest plain store furniture. Kept very clean, used every day. Kerosene lamps, a coal stove, water from a pump in the yard. Nothing here is grand and nothing is ruined.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB WHATNOT (id `whatnot`, 1 needed: parlour)
What: her Utica things in a corner: shells, a bronze, the son's photograph.
Size: 66 cm wide (x) by 37 cm deep (z) by 155 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut, turned posts, five shelves; oiled and varnished.
Wear and age: polished weekly: bright fronts, dust in the turnings; one finial glued.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - shelf_1: walnut, grain X
  - shelf_2: walnut, grain X
  - shelf_3: walnut, grain X
  - shelf_4: walnut, grain X
  - shelf_5: walnut, grain X
  - post_fl: walnut, grain Y
  - post_fr: walnut, grain Y
  - post_bl: walnut, grain Y
  - post_br: walnut, grain Y
  - fretwork: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: a metre.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Walnut what-not, The Henry Ford (1860-80): 61 in high, 26 wide, 14 1/2 deep (read from a search extract) https://www.thehenryford.org/collections/explore/artifact/108571

JOB ROCKING_CHAIR (id `rocking_chair`, 1 needed: dining)
What: her chair at the east window, by the light: mending, and his letters.
Sources say: The large size in the 1889 catalogue: back posts 40 in, seat 19 in wide, back 29 in above the seat, a carpet seat and back on a turned frame. The depth over the runners isn't given: about 80 cm, inferred. Origin on the floor between the runners' lowest points so the game can rock it.
Size: 56 cm wide (x) by 80 cm deep (z) by 102 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: maple, a carpet seat and back; stained dark as walnut.
Wear and age: arms worn pale at the ends, the runners flattened, the carpet thin at the front edge.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - seat_frame: maple, grain X
  - post_l: maple, grain Y
  - post_r: maple, grain Y
  - arm_l: maple, grain Z
  - arm_r: maple, grain Z
  - front_leg_l: maple, grain Y
  - front_leg_r: maple, grain Y
  - rocker_l: maple, grain Z
  - rocker_r: maple, grain Z
  - crest: maple, grain X
  - rungs: maple, grain X
  - carpet: ingrain carpet
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: a metre; someone sits in it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - H. C. Dexter, Catalogue of Fancy Chairs and Rockers (1889): the large rocker: back posts 40 in, seat 19 in wide, back 29 in above it; seats in carpet or double cane. Late: proportions https://archive.org/details/catalogueoffancy00hcde

JOB HOOKED_RUG (id `hooked_rug`, 1 needed: parlour)
What: the hearth rug, hooked at Utica.
Sources say: A hooked rag rug, a simple flower wreath on a buff ground with a dark border, uneven by hand.
Size: 142 cm wide (x) by 94 cm deep (z) by 2 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: wool rags hooked through burlap; dyed dull red, indigo and buff.
Wear and age: trodden flat before the stove, two spark burns, the burlap showing at one edge.
Breaks: cloth: lies flat, burns.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: standing on it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Hooked rug, The Henry Ford (1870-90): 56 x 37 in (read from a search extract) https://www.thehenryford.org/collections/explore/artifact/3643

Hand it over, never install it: push only to a branch named chatgpt/first_house-day2 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 3: clothes_horse, kitchen_safe, lace_curtains (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The first house in town. A family's frame house on Main Street, a Colorado silver town, 1882: two storeys, white clapboard, a picket fence. A bank cashier and his wife, in their second year here from Utica, New York: some good walnut that came by rail and wagon, the rest plain store furniture. Kept very clean, used every day. Kerosene lamps, a coal stove, water from a pump in the yard. Nothing here is grand and nothing is ruined.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB CLOTHES_HORSE (id `clothes_horse`, 1 needed: kitchen)
What: Monday's washing round the range when it's wet out.
Sources say: A three-leaf folding clothes horse, 4 ft high, standing part open; each leaf its own object hinged on its tape so it folds flat. Four round bars a leaf. The leaf's width isn't given: about 60 cm, inferred.
Size: 122 cm wide (x) by 60 cm deep (z) by 122 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: ash bars pegged through uprights, three leaves on tape hinges; bare wood.
Wear and age: grey and raised-grained with wet, one bar replaced in pine.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - upright_1: ash, grain Y
  - upright_2: ash, grain Y
  - upright_3: ash, grain Y
  - upright_4: ash, grain Y
  - bars_a: ash, grain X
  - bars_b: ash, grain X
  - bars_c: ash, grain X
  - tape_hinges: cotton tape
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: a metre.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Army and Navy Stores, General Catalogue (British) (1883): clothes horses of two or three leaves, 3 to 5 ft high https://archive.org/details/ArmyandNavyStoresGeneralCatalogue1883

JOB KITCHEN_SAFE (id `kitchen_safe`, 1 needed: kitchen)
What: the safe: bread, butter and the joint behind pierced tin.
Sources say: A plain country safe with two doors, four pierced tin panels in each (a star or a wheel punched by hand), one long drawer above. Doors and drawer open: each its own object with its hinge or slide at its origin. Shelves inside, seen when open.
Size: 104 cm wide (x) by 41 cm deep (z) by 156 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: poplar, eight pierced tin panels in two doors, a drawer over them; painted dull green.
Wear and age: the paint worn to the wood round the knobs and the drawer's edge, the tin dull and rusted at two corners, the feet dark from mopping.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - case_side_l: poplar, grain Y
  - case_side_r: poplar, grain Y
  - top: poplar, grain X
  - bottom: poplar, grain X
  - back: poplar, grain X
  - shelf_1: poplar, grain X
  - shelf_2: poplar, grain X
  - door_l: poplar, grain Y
  - door_r: poplar, grain Y
  - drawer: poplar, grain X
  - tin_l: pierced tin
  - tin_r: pierced tin
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: a metre, open and shut.
References (size and shape from these; make your own shape, no copied model, no brand):
  - J. A. Fritter, Illustrated Catalogue of furniture, Baltimore (1885): poplar high safes with 8 or 10 tin or wire panels, with a drawer; plain poplar bedsteads https://archive.org/details/illustratedcatal00jafr
  - Pie safe, Iowa State University Museums (1890s): pine, 61 1/4 x 40 3/4 x 16 in (read from a search extract) https://emuseum.its.iastate.edu/objects/3619/pie-safe

JOB LACE_CURTAINS (id `lace_curtains`, 2 needed: parlour)
What: Nottingham lace at the parlour windows: she sees out, the street sees a shape.
Sources say: One pair of machine-made Nottingham lace curtains, floral border, plain net middle, tied back at sill height with a white tape, on a plain turned pole with wooden rings and two brackets. One alpha-tested cloth sheet a leaf with modelled folds, both sides drawn. Light from a lamp behind must show the pattern.
Size: 102 cm wide (x) by 8 cm deep (z) by 213 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: white cotton lace on a turned wooden pole with rings; washed and starched.
Wear and age: clean, yellowing at the hems, a darn low on one leaf.
Breaks: cloth: hangs, tears and burns; the pole falls when its brackets go.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: inside at a metre; from the street at night, lit.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Montgomery Ward & Co., Catalogue No. 21 (1878): Nottingham lace curtains by the pair, a pair to a window; window holland 36 in wide in green, blue, buff or white https://archive.org/details/ward1878
  - H. O'Neill & Co., Fall and Winter 1889-90 (1890): Nottingham lace curtains 3, 3 1/2 and 4 yards long, white or ecru. Late: proportions https://archive.org/details/fallwinter18909100hone

Hand it over, never install it: push only to a branch named chatgpt/first_house-day3 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 4: yard_pump, student_lamp, wash_tub, cabinet_photograph, garden_hoe (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The first house in town. A family's frame house on Main Street, a Colorado silver town, 1882: two storeys, white clapboard, a picket fence. A bank cashier and his wife, in their second year here from Utica, New York: some good walnut that came by rail and wagon, the rest plain store furniture. Kept very clean, used every day. Kerosene lamps, a coal stove, water from a pump in the yard. Nothing here is grand and nothing is ruined.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB YARD_PUMP (id `yard_pump`, 1 needed: back_yard)
What: every drop the house uses; its handle is heard along the row at six.
Sources say: A plain cast-iron yard pump: a round standard, a spout at bucket height, a cap with the handle's pivot. Handle and plunger rod separate objects with their pivots at their origins (the game works them). 45 in from the base to the top of the lever; the reach front to back isn't given (about 60 cm, inferred). No maker's name.
Size: 25 cm wide (x) by 60 cm deep (z) by 114 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron on a plank platform bolt ring, a wrought handle, an iron spout; painted green.
Wear and age: the paint gone from the handle's grip and the spout's lip, rust streaks down the barrel, a wire twisted round the pin.
Breaks: solid iron (knocked over when its platform goes; doesn't crack).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: a metre: the player works it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Goulds Manufacturing Co., Catalogue (1885): iron anti-freezing well pumps, 43, 45 or 48 in from base to the top of the lever (pp. 23-28) https://archive.org/details/GouldsMfgCoCatalogue1885

JOB STUDENT_LAMP (id `student_lamp`, 1 needed: parlour)
What: the lamp in the window, lit at dusk and seen from Main Street; he reads the Denver letters by it, turned low.
Sources say: A brass student lamp (the Kleemann pattern): an upright rod with a ring at the top on a round weighted foot, the oil fount on one side, the burner arm on the other with an opal dome shade and a tall narrow chimney. Shade, chimney and wick separate objects.
Size: 28 cm wide (x) by 19 cm deep (z) by 53 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: brass, an opal glass shade, a clear chimney; polished brass.
Wear and age: handled daily: the brass bright at the key and the ring, dull behind; a chip in the shade's lower rim.
Breaks: brass solid; the shade and chimney GlassProps (chip, crack, shatter).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: arm's length and, lit, from across Main Street.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Kleemann student lamp, Historic New England (c. 1870): a brass student lamp 21 in high (read from a search extract) https://www.historicnewengland.org/explore/collections-access/gusn/40179
  - C. E. Beecher and H. B. Stowe, The American Woman's Home (1869): lamps (pp. 363-365): small hand lamps with handles for carrying about, a student lamp to read by, broad-bottomed metal lamps for the kitchen, the entry lamp filled every day, paper spills on the mantel https://archive.org/details/cu31924032631412

JOB WASH_TUB (id `wash_tub`, 2 needed: back_yard)
What: Monday.
Sources say: A wooden wash tub, wider at the top. It holds water in the game: the inside is a real hollow.
Size: 57 cm wide (x) by 57 cm deep (z) by 29 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cedar staves, two iron hoops, two hand-holds in taller staves; bare inside, painted blue outside.
Wear and age: grey and soft inside with soap, the paint flaking, a hoop rusted.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - staves: cedar, grain Y
  - bottom: cedar, grain X
  - hoop_top: iron
  - hoop_low: iron
Breaks: solid (one rigid piece).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: a metre.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Sears, Roebuck & Co., Catalogue No. 104 (1897): cedar wash tub No. 1, about 22 1/2 in across the top, 19 the bottom, 11 1/2 deep. Late: proportions https://archive.org/details/sears-roebuck-catalog-104-spring-1897
  - Armiger, Kitchenware and House Furnishings (1884): tin watering pots, 1 to 6 quarts and up (p. 53); a folding wash bench https://archive.org/details/armiger-kitchenware-1884

JOB CABINET_PHOTOGRAPH (id `cabinet_photograph`, 1 needed: parlour)
What: their son at Albany, on the what-not where a caller must see it.
Sources say: A cabinet card on a wire easel. Leave the photograph itself a separate flat plane with a plain brown oval on it: the picture is a person of ours and is made by us, never by you. No photographer's name.
Size: 11 cm wide (x) by 8 cm deep (z) by 17 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a card mount on a small brass wire easel; a buff card with a gilt edge.
Wear and age: one corner bent; faded brown.
Breaks: a loose rigid prop (LooseProp).
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: picked up and read at half a metre.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Cabinet card (n.d.): the cabinet photograph on its mount, 4 1/4 x 6 1/2 in (not a period source) https://en.wikipedia.org/wiki/Cabinet_card

JOB GARDEN_HOE (id `garden_hoe`, 1 needed: back_yard)
What: her garden's hoe.
Sources say: A garden hoe with a 6 in blade on a swan neck. The handle's length isn't given: about 5 ft, inferred.
Size: 15 cm wide (x) by 14 cm deep (z) by 150 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a 6 in forged blade on an ash handle; bare.
Wear and age: the blade bright at its edge and brown above, the handle grey and polished where hands go.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - handle: ash, grain Y
  - blade: steel
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: a metre; it can be picked up.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Frothingham & Workman, Hardware Catalogue (1872): garden hoes with 4, 5, 6 and 8 in blades https://archive.org/details/cihm_38120

Hand it over, never install it: push only to a branch named chatgpt/first_house-day4 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 5: garden_rake, watering_pot (2 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The first house in town. A family's frame house on Main Street, a Colorado silver town, 1882: two storeys, white clapboard, a picket fence. A bank cashier and his wife, in their second year here from Utica, New York: some good walnut that came by rail and wagon, the rest plain store furniture. Kept very clean, used every day. Kerosene lamps, a coal stove, water from a pump in the yard. Nothing here is grand and nothing is ruined.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB GARDEN_RAKE (id `garden_rake`, 1 needed: back_yard)
What: and the rake, teeth up where someone will step on it.
Sources say: A steel garden rake of 12 teeth, about 14 in across. The handle's length isn't given: about 5 ft, inferred.
Size: 36 cm wide (x) by 10 cm deep (z) by 155 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a steel head of 12 teeth on an ash handle; bare.
Wear and age: two teeth bent, the handle weathered.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - handle: ash, grain Y
  - head: steel
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: a metre; it can be picked up.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Thomas Foster & Sons, Wholesale Hardware (1883): steel garden rakes of 8 to 16 teeth https://archive.org/details/ThomasFosterSonsWholesaleHardwareIllusCatalog1883

JOB WATERING_POT (id `watering_pot`, 1 needed: back_yard)
What: carried from the barrel to the beds each evening.
Sources say: A 10 quart tin watering pot: a straight-sided can, a long spout with a rose, a hoop handle over the top and one behind. The can is 22 cm across and 27 high; the spout brings its length to about 45.
Size: 45 cm wide (x) by 22 cm deep (z) by 30 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: tin, a brass rose on the spout; once painted green.
Wear and age: dented, rust at the seams, the paint mostly gone.
Breaks: a loose rigid prop (LooseProp): holds water, leaks when holed.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: a metre; it can be picked up.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Armiger, Kitchenware and House Furnishings (1884): tin watering pots, 1 to 6 quarts and up (p. 53); a folding wash bench https://archive.org/details/armiger-kitchenware-1884
  - Sears, Roebuck & Co., Catalogue No. 104 (1897): cedar wash tub No. 1, about 22 1/2 in across the top, 19 the bottom, 11 1/2 deep. Late: proportions https://archive.org/details/sears-roebuck-catalog-104-spring-1897

Hand it over, never install it: push only to a branch named chatgpt/first_house-day5 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-first_house-import-<day>`, as #1940 did (PR #2021):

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
| `chamberstick` | hall | 1 | (0.4, 3.2): on the hall stand | 14 x 14 x 14 | hand-held |
| `parlour_base_burner` | parlour | 1 | (3.75, 3.55), facing 180 | 56 x 56 x 110 | furniture |
| `student_lamp` | parlour | 1 | (4.2, 0.75): on the marble table in the front window | 28 x 19 x 53 | counter-top |
| `lace_curtains` | parlour | 2 | a pair at each parlour window | 102 x 8 x 213 | counter-top |
| `whatnot` | parlour | 1 | (5.75, 0.35), facing 270 | 66 x 37 x 155 | furniture |
| `cabinet_photograph` | parlour | 1 | on the what-not's third shelf | 11 x 8 x 17 | hand-held |
| `hooked_rug` | parlour | 1 | (3.75, 2.75), facing 0 | 142 x 94 x 2 | counter-top |
| `rocking_chair` | dining | 1 | (5.4, 5.6), facing 290 | 56 x 80 x 102 | furniture |
| `kitchen_safe` | kitchen | 1 | (2.05, 11.5), facing 90 | 104 x 41 x 156 | furniture |
| `clothes_horse` | kitchen | 1 | (2.6, 10.4), facing 20 | 122 x 60 x 122 | furniture |
| `treadle_sewing_machine` | sewing | 1 | (0.5, 8.15), facing 90 | 79 x 48 x 91 | large |
| `yard_pump` | back_yard | 1 | (8.6, 15), facing 0 | 25 x 60 x 114 | furniture |
| `wash_tub` | back_yard | 2 | (7.6, 13.2): on the wash bench by the back steps | 57 x 57 x 29 | counter-top |
| `garden_hoe` | back_yard | 1 | leaning on the privy side of the board fence | 15 x 14 x 150 | hand-held |
| `garden_rake` | back_yard | 1 | by the hoe | 36 x 10 x 155 | hand-held |
| `watering_pot` | back_yard | 1 | (7.2, 16.6) | 45 x 22 x 30 | hand-held |
