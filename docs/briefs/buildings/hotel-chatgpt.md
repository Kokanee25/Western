# The Salt Creek Hotel: the ChatGPT package (#2081)

Written by `tools/props/building_plan.py hotel` from the plan ([`hotel-plan.md`](hotel-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **21 new props in 10 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## Day 1: hall_stand, pier_mirror (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB HALL_STAND (id `hall_stand`, 1 needed: lobby)
What: the lobby's hat and coat rack: drummers' hats, a stranger's gunbelt.
Sources say: Matthews & Willard Co. 1886: 'STANDING HAT AND COAT RACK, Height, 7 feet. Width, 3 1/2 feet. Solid Brass Corrugated Tubing. French Plate Mirror. $125.'
Size: 107 cm wide (x) by 46 cm deep (z) by 213 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: solid brass corrugated tubing, hooks, a French plate mirror in the middle, an umbrella pan; lacquered brass.
Wear and age: the lacquer worn off the hooks.
Breaks: solid metal bends; its mirror a GlassProp.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Matthews & Willard Co., Price List of Art Brass Goods (Waterbury, Conn.) (1886): pp. 6-7: 'Standing Hat and Coat Rack, Height, 7 feet. Width, 3 1/2 feet. Solid Brass Corrugated Tubing. French Plate Mirror. $125' https://archive.org/details/pricelistofartbr00matt

JOB PIER_MIRROR (id `pier_mirror`, 2 needed: grand_hall, parlour)
What: the pier glass: the gilt mirror on its marble slab between the windows (and at the stair's half landing).
Sources say: C. F. Rice, Chicago, 1879: '26x80 Pier and Base, in Gold Gilt, and Marble Slab, with French Mirror Plate, $135'.
Size: 66 cm wide (x) by 30 cm deep (z) by 203 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: French plate glass in a gilt moulded frame, on a base with a marble slab; gold gilt, white marble.
Wear and age: the gilt rubbed on the frame's corners, the silvering foxed at the bottom edge.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - frame: gilt pine, grain Y
  - base: gilt pine, grain X
  - slab: marble
Breaks: GlassProp: the plate cracks and shatters; the gilt frame's wood splits.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - C. F. Rice, Wholesale Catalogue of Mirrors, Mouldings (Chicago) (1879): pp. 15-16: '26x80 Pier and Base, in Gold Gilt, and Marble Slab, with French Mirror Plate $135'; to 28 x 96 https://archive.org/details/wholesalecatalog00cfri

Hand it over, never install it: push only to a branch named chatgpt/hotel-day1 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 2: hotel_range, chandelier_4, call_bell (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB HOTEL_RANGE (id `hotel_range`, 1 needed: kitchen)
What: the kitchen's range: ten holes, the oven, the reservoir, three meals a day for forty.
Sources say: Abendroth Bros. c. 1880, the 'Pride of America': 'six eight-inch holes, two seven-inch holes, two six-inch holes ... Size of Oven 20 x 20 inches ... Reservoir 20 gallons ... Gross Weight 855 lbs', shipped in six sections by mule. Overall size not printed: 7 ft by 32 in, the top at 34 in.
Size: 213 cm wide (x) by 81 cm deep (z) by 86 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast and sheet iron: ten holes (six 8 in, two 7, two 6), an oven 20 x 20 in, a 20-gallon water reservoir, a warming closet, on legs; blacked iron, nickel trim.
Wear and age: the top grey and burnt round the holes, rust at the reservoir's lid, grease on the front.
Breaks: solid (iron): dents; its stovepipe comes down; spilled coals light the floor.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Abendroth Bros., Catalogue No. 38, Stoves and Ranges for Wood or Coal (New York) (c. 1880): pp. 20-21, the 'Pride of America' range: six 8 in, two 7 in and two 6 in holes, oven 20 x 20 in, a 20-gallon reservoir, 855 lb, in six sections 'transported on back of mules'; overall size not given https://archive.org/details/CatalogueNo.38CatalogueOfStovesAndRangesForEitherWoodOrCoal

JOB CHANDELIER_4 (id `chandelier_4`, 4 needed: dining, gallery, lobby)
What: the room's chandelier: four kerosene lamps on brass arms, glass globes, prisms; lit and filled by the maids each evening.
Sources say: Kerosene, never gas (no gas works in a town this size in 1882). Proportions from Cornelius & Sons' 1876 four-light fitting (length 57 in, spread 34 in); the founts and chimneys as American Belgian Lamp Co.'s (founts 9-10 in). Cite a kerosene chandelier of 1875-1885.
Size: 86 cm wide (x) by 86 cm deep (z) by 145 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast and spun brass: a centre stem from a ceiling hook, four arms, four brass founts with burners and chimneys, etched glass globes, cut-glass prisms on the rim; lacquered brass; clear and etched glass.
Wear and age: the lacquer gone in patches, soot on the chimneys' tops, a prism or two missing.
Breaks: its glass a GlassProp (globes, chimneys and prisms shatter), the brass bends; a shot or blast drops it on its chain and spills burning oil (#1146: oil on carpet burns).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Cornelius & Sons, Gas Fixtures for Churches, Hotels, Dwellings (Philadelphia) (1876): chandeliers of 4, 6 and 12 lights 'Length 57 inches, Spread 34 / 36 inches' (gas: the proportions only; the OCR's pairing of numbers to plates is loose) https://archive.org/details/cornelius-sons-1876
  - American Belgian Lamp Co., Catalogue (New York) (1890): pp. 5-8: bracket lamps, brass founts 9-10 in high on 7-10 in arms; pp. 43-49 hanging lamps 36-50 in long, shades 16-26 in (eight years late: founts and sizes only) https://archive.org/details/catalogue00amer

JOB CALL_BELL (id `call_bell`, 1 needed: lobby)
What: the desk's bell: a drummer rings it, the clerk comes.
Sources say: Sargent & Co. 1877, 'Call Bells': Gong Bell Mfg. Co. bells, silver-white, 3 1/2 to 7 in; make the 4 in.
Size: 10 cm wide (x) by 10 cm deep (z) by 8 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a nickel-plated bell dome on a cast-iron base, a plunger on top; nickel plate, the base japanned black.
Wear and age: the plunger worn bright, the plate dulled by fingers.
Breaks: solid: a loose prop; it rings when struck or knocked off.
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Sargent & Co., Price List and Illustrated Catalogue of Hardware (New York) (1877): 'Call Bells': Gong Bell Mfg. Co.'s Small, Medium, Large; silver-white bells 3 1/2 to 7 in (read as the bell's diameter) https://archive.org/details/sargent-catalog-1877

Hand it over, never install it: push only to a branch named chatgpt/hotel-day2 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 3: hotel_desk, hotel_register, place_setting (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB HOTEL_DESK (id `hotel_desk`, 1 needed: lobby)
What: the desk: the register on it, the clerk behind it, the brass rail guests lean on.
Sources say: No catalogue gives a hotel office counter's size: 8 ft long (American Desk Manufactory 1883's longest office table), 42 in high (inferred: a man stands to sign). Raised walnut panels, a brass rail on its front. Find and cite a photograph of an 1875-1890 hotel office counter.
Size: 244 cm wide (x) by 76 cm deep (z) by 107 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut carcass of raised panels on a plinth, a walnut top with a moulded edge, a brass rail on turned brass standards along its front; oiled and varnished walnut gone dark; the brass polished.
Wear and age: a year of elbows: the varnish worn dull along the top's front edge and round the register, the rail bright where hands go, boot scuffs on the plinth.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - plinth: walnut, grain X
  - front_panel: walnut, grain Y
  - side_panel: walnut, grain Y
  - top: walnut, grain X
  - rail: brass, grain X
Breaks: members: walnut panels crack along their grain (WoodFracture), the top splits along its boards, the brass rail bends and comes off its standards.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - American Desk Manufactory, Illustrated Catalogue of Office and Library Furniture (New York) (1883): Nos. 00 and 000: a counter desk 2 ft to 3 ft with a lid, covered in enamelled cloth; flat office tables 3 to 8 ft https://archive.org/details/illustratedcatal1883amer
  - Teller House, Central City, Colorado: National Register of Historic Places nomination (1872 building; nomination n.d.): the sequence of a big Colorado mining-town hotel: doors to the desk and the bar, the dining room behind, the kitchen wing; $3 a night (docs/briefs/hotel.md §2) https://npgallery.nps.gov/GetAsset/a22bf0f5-3ce7-4017-b438-c13404bd7926

JOB HOTEL_REGISTER (id `hotel_register`, 1 needed: lobby)
What: the register on its sloped stand: guests sign it, the Baron's man reads it.
Sources say: American Desk Manufactory 1883, Nos. 00-000: a counter desk with a lid, 2 ft 6 in, covered in enamelled cloth. A hotel register of about 234 leaves lies open on it (the Brimfield Hotel Register, 1883).
Size: 76 cm wide (x) by 46 cm deep (z) by 20 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a walnut counter desk with a sloped lid covered in enamelled cloth; the register book open on it, a pen and inkwell; oiled walnut, black enamelled cloth; the book's leather spine.
Wear and age: the cloth rubbed through at the front edge; ink spots; the book a third full.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - box: walnut, grain X
  - lid: walnut, grain X
  - book: paper and leather
Breaks: members: the walnut box cracks along its grain; the book is cloth (falls, scatters no pages).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - American Desk Manufactory, Illustrated Catalogue of Office and Library Furniture (New York) (1883): Nos. 00 and 000: a counter desk 2 ft to 3 ft with a lid, covered in enamelled cloth; flat office tables 3 to 8 ft https://archive.org/details/illustratedcatal1883amer
  - Brimfield Hotel Register (1883): a real hotel register of 234 leaves (no size) https://archive.org/details/brimfieldhotelre1883brim

JOB PLACE_SETTING (id `place_setting`, 36 needed: dining)
What: one cover laid for supper: a white china plate, a silver-plated knife, fork and spoon, a tumbler, a napkin.
Sources say: White linen and silver plate, the dining room of a Colorado mining-town hotel of 1882 (the Teller House and Hotel de Paris nominations). Cite ironstone china and plated flatware of 1875-1885.
Size: 60 cm wide (x) by 40 cm deep (z) by 15 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: white ironstone china, silver plate, pressed glass, a linen napkin; glazed white china; plated silver.
Wear and age: the plate's glaze crazed, the plating worn at the handles.
Breaks: GlassProp: the plate and glass chip and shatter; the plate's metal solid.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Teller House, Central City, Colorado: National Register of Historic Places nomination (1872 building; nomination n.d.): the sequence of a big Colorado mining-town hotel: doors to the desk and the bar, the dining room behind, the kitchen wing; $3 a night (docs/briefs/hotel.md §2) https://npgallery.nps.gov/GetAsset/a22bf0f5-3ce7-4017-b438-c13404bd7926
  - Hotel de Paris, Georgetown, Colorado: National Register of Historic Places nomination (1875 building): the small-hotel model: a modest house dressed like a city one; its cellar's wine, chilled food and stores (hotel.md §2) https://npgallery.nps.gov/GetAsset/4d1b8c4c-bdc5-4d72-a6d6-ad70fe42f44c

Hand it over, never install it: push only to a branch named chatgpt/hotel-day3 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 4: key_board, centre_table_marble (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB KEY_BOARD (id `key_board`, 1 needed: lobby)
What: the key board behind the desk: a hook and a brass number for each of the fifteen rooms, a pigeonhole over each for letters.
Sources say: Its size is inferred (fifteen 8 in pigeonholes in three rows); Vajen & New 1884 sold porcelain and plated 'hotel numbers'. Cite a photograph of a hotel key rack, 1875-1890, if one is found.
Size: 122 cm wide (x) by 13 cm deep (z) by 91 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: walnut board with a moulded frame, fifteen pigeonholes in three rows, a brass hook and a plated number plate under each; varnished walnut; plated numbers.
Wear and age: the varnish dark round the hooks where hands reach; two hooks empty (rooms out).
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - back: walnut, grain Y
  - frame: walnut, grain X
  - shelves: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Vajen & New, Illustrated Catalogue of Hardware (Indianapolis) (1884): p. 181 brass cuspidores; p. ~182 porcelain and plated hotel room numbers; no sizes https://archive.org/details/VajenAndNewCatalogueOfHardware1884

JOB CENTRE_TABLE_MARBLE (id `centre_table_marble`, 2 needed: parlour, suite_parlour)
What: the centre table: the album, a lamp, ladies' sewing.
Sources say: Cooper & Hall 1873: walnut, 'oval top; size 24 x 31 inches; 28 inches high; frame 2 inches thick'; marble tops as John F. Mason's 1881.
Size: 79 cm wide (x) by 61 cm deep (z) by 71 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a walnut table on a carved pedestal and four splayed feet, an oval white marble top; oiled walnut, honed marble.
Wear and age: glass rings on the marble, the feet scuffed.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - pedestal: walnut, grain Y
  - feet: walnut, grain X
  - top: marble
Breaks: the walnut cracks along its grain; the marble top breaks across.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Cooper & Hall, Catalogue and Price List of Furniture (Philadelphia) (1873): pp. 17-41: walnut oval centre table 24 x 31 in, 28 in high; p. 15: a full mattress 4 ft 8 in by 6 ft 4 in; piano stools 15-16 in https://archive.org/details/cataloguepriceli00coop
  - John F. Mason, Illustrated Catalogue and Price List of Furniture (New York) (1881): marble tops 33 x 24 in; extension tables 6 to 12 ft at $1.75-2.25 a foot; oak cane-seat dining chairs $1.25 https://archive.org/details/illustrated00john

Hand it over, never install it: push only to a branch named chatgpt/hotel-day4 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 5: parlour_armchair, parlour_sofa (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB PARLOUR_ARMCHAIR (id `parlour_armchair`, 4 needed: parlour, suite_parlour)
What: the gentleman's chair of the suite.
Sources say: The gentleman's chair of the same suit (D. B. H. Power & Co.); no size printed: scale it to the sofa.
Size: 70 cm wide (x) by 70 cm deep (z) by 105 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a walnut frame, carved crest, the seat and back upholstered in plush; oiled walnut, plush to match its sofa.
Wear and age: the arms' fronts rubbed bald.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - frame: walnut, grain Y
  - arms: walnut, grain Z
  - crest: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - D. B. H. Power & Co., Illustrated Catalogue of Furniture, Crockery and House Furnishings (Marblehead, Mass.) (1886?): walnut marble-top chamber set: bed and bureau 5 ft 8 in high, glass 24 x 20; sideboards 42 x 70 and 48 x 70 in; a lounge 5 ft 10 by 23 in; a seven-piece parlour suit (sofa, gentleman's chair, rocker, four chairs); a desk 48 x 27 in https://archive.org/details/dbhpower00dbhp

JOB PARLOUR_SOFA (id `parlour_sofa`, 2 needed: parlour, suite_parlour)
What: the parlour's sofa: ladies sit, a drummer is turned out of it.
Sources say: D. B. H. Power & Co. (c. 1886): a seven-piece parlour suit of a square-arm two-back sofa, a gentleman's chair, a platform rocker and four chairs, in hair-cloth or plush; a lounge 5 ft 10 in by 23 in. Cite a walnut parlour sofa of 1875-1885.
Size: 178 cm wide (x) by 70 cm deep (z) by 100 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a walnut frame, carved crest, a two-back sofa, upholstered in plush (velvet), buttoned, a fringe; oiled walnut; red plush in the lobby and the suite, green in the ladies' parlour.
Wear and age: the green plush flattened on the seat's front.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - frame: walnut, grain X
  - legs: walnut, grain Y
  - crest: walnut, grain X
  - seat: plush on springs
Breaks: members: the walnut frame cracks along its grain; the upholstery is cloth.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - D. B. H. Power & Co., Illustrated Catalogue of Furniture, Crockery and House Furnishings (Marblehead, Mass.) (1886?): walnut marble-top chamber set: bed and bureau 5 ft 8 in high, glass 24 x 20; sideboards 42 x 70 and 48 x 70 in; a lounge 5 ft 10 by 23 in; a seven-piece parlour suit (sofa, gentleman's chair, rocker, four chairs); a desk 48 x 27 in https://archive.org/details/dbhpower00dbhp

Hand it over, never install it: push only to a branch named chatgpt/hotel-day5 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 6: dining_table_6, sideboard (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB DINING_TABLE_6 (id `dining_table_6`, 6 needed: dining)
What: a table of six, laid for supper on white linen.
Sources say: Collin, Arnold & Sisson 1883 No. 31: an oval-top extension table, the bed 44 in, opened to 6 ft for six (height not printed: 29 in). John F. Mason 1881: 6-12 ft extension tables.
Size: 183 cm wide (x) by 112 cm deep (z) by 74 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: an oval extension table in ash, on turned legs, a white linen cloth to the floor's edge; oiled ash; starched linen.
Wear and age: the linen fresh each day, a gravy stain by supper's end.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - top: ash, grain X
  - legs: ash, grain Y
  - rails: ash, grain X
  - cloth: linen
Breaks: members: ash along its grain; the cloth drags its setting off when pulled.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Collin, Arnold & Sisson, Revised Catalogue of Bedsteads and Tables (Fayetteville, N.Y.) (1883): pp. 8-24: bedsteads full size 4 ft 2 in slat measure, 3 ft 0 to 6 ft 2 high; p. 27: oval extension table, bed 44 in, to 6-14 ft https://archive.org/details/revisedcatalogue00coll
  - John F. Mason, Illustrated Catalogue and Price List of Furniture (New York) (1881): marble tops 33 x 24 in; extension tables 6 to 12 ft at $1.75-2.25 a foot; oak cane-seat dining chairs $1.25 https://archive.org/details/illustrated00john

JOB SIDEBOARD (id `sideboard`, 2 needed: dining)
What: the dining room's sideboard: the silver, the decanters, the lamps on it.
Sources say: D. B. H. Power & Co. No. 24: '48x70 inches, $43.00 ... Walnut, Ash or Cherry, with Italian or dark Le Panto Marble'. Depth not printed: 22 in.
Size: 122 cm wide (x) by 56 cm deep (z) by 178 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut, a marble slab top, a mirrored back with shelves and a carved crest, drawers and two doors below; varnished walnut, dark Le Panto marble.
Wear and age: the marble ringed, the drawers' pulls worn bright.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - carcass: walnut, grain Y
  - doors: walnut, grain Y
  - back: walnut, grain Y
  - slab: marble
  - mirror: glass
Breaks: members: walnut along its grain; the marble breaks across; its mirror a GlassProp.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - D. B. H. Power & Co., Illustrated Catalogue of Furniture, Crockery and House Furnishings (Marblehead, Mass.) (1886?): walnut marble-top chamber set: bed and bureau 5 ft 8 in high, glass 24 x 20; sideboards 42 x 70 and 48 x 70 in; a lounge 5 ft 10 by 23 in; a seven-piece parlour suit (sofa, gentleman's chair, rocker, four chairs); a desk 48 x 27 in https://archive.org/details/dbhpower00dbhp

Hand it over, never install it: push only to a branch named chatgpt/hotel-day6 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 7: newel_lamp, cottage_bedstead (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB NEWEL_LAMP (id `newel_lamp`, 2 needed: grand_hall)
What: the stair's newel lamp: a figure in bronze holding a lamp on each of the imperial stair's two newels.
Sources say: No source gives a newel lamp's size: a bronzed figure about 30 in high holding a brass fount (9-10 in, American Belgian Lamp Co.'s) under a shade. Find and cite a statue newel lamp of 1875-1890.
Size: 40 cm wide (x) by 40 cm deep (z) by 110 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a cast spelter figure bronzed, holding up a brass fount and burner under a glass shade; on a round base fixed to the newel cap; bronzed spelter, lacquered brass, frosted glass.
Wear and age: the bronzing rubbed bright on the base where hands pass going up.
Breaks: the shade a GlassProp; the figure solid metal; its oil spills when knocked down.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - American Belgian Lamp Co., Catalogue (New York) (1890): pp. 5-8: bracket lamps, brass founts 9-10 in high on 7-10 in arms; pp. 43-49 hanging lamps 36-50 in long, shades 16-26 in (eight years late: founts and sizes only) https://archive.org/details/catalogue00amer

JOB COTTAGE_BEDSTEAD (id `cottage_bedstead`, 6 needed: landlady_bed, room_1, room_2, room_3, room_4, room_5)
What: a guest room's bed: a plain bedstead for the front rooms.
Sources say: Collin, Arnold & Sisson 1883: bedsteads 'Width, Full Size, 4 feet 2 inches, slat measure', 3 ft 0 to 6 ft 2 high; make it 4 ft 11 high.
Size: 132 cm wide (x) by 198 cm deep (z) by 150 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: hardwood bedstead with turned posts and a panelled headboard, slats; painted (a brown grained finish) or varnished ash.
Wear and age: the paint chipped on the posts' feet where the broom hits.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - headboard: ash, grain Y
  - footboard: ash, grain Y
  - rails: ash, grain Z
  - slats: pine, grain X
  - mattress: ticking
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Collin, Arnold & Sisson, Revised Catalogue of Bedsteads and Tables (Fayetteville, N.Y.) (1883): pp. 8-24: bedsteads full size 4 ft 2 in slat measure, 3 ft 0 to 6 ft 2 high; p. 27: oval extension table, bed 44 in, to 6-14 ft https://archive.org/details/revisedcatalogue00coll

Hand it over, never install it: push only to a branch named chatgpt/hotel-day7 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 8: wardrobe, writing_table (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB WARDROBE (id `wardrobe`, 2 needed: room_4, suite_bed)
What: the wardrobe: a guest's coats and his trunk's contents.
Sources say: Wanamaker's 1887, p. 66: 'WARDROBE. Black Walnut, Burl Panels. 4 feet 7 inches wide.' Height and depth not printed: 7 ft 6 in and 22 in.
Size: 140 cm wide (x) by 56 cm deep (z) by 229 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut, two doors with burl panels, a cornice, a drawer below; varnished walnut.
Wear and age: the doors' edges worn by hands, a key in the lock.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - carcass: walnut, grain Y
  - doors: walnut, grain Y
  - cornice: walnut, grain X
  - drawer: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - John Wanamaker, Wanamaker's Furniture (Philadelphia) (1887): p. 66: 'Wardrobe. Black Walnut, Burl Panels. 4 feet 7 inches wide'; heights not given https://archive.org/details/wanamakersfurnit00john

JOB WRITING_TABLE (id `writing_table`, 1 needed: suite_parlour)
What: the suite's writing table: Rourke's letter on the hotel's paper (S7).
Sources say: D. B. H. Power & Co.: 'DESK $25.00. 48 inches long, 27 inches wide ... Walnut, Cherry or Ash. Enamel or billiard cloth top ... one center and seven side drawers.'
Size: 122 cm wide (x) by 69 cm deep (z) by 76 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: walnut, a top inlaid with billiard cloth, a centre drawer and seven side drawers; oiled walnut, green cloth.
Wear and age: ink spots on the cloth, a cigar burn on the edge.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - top: walnut, grain X
  - pedestals: walnut, grain Y
  - drawers: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - D. B. H. Power & Co., Illustrated Catalogue of Furniture, Crockery and House Furnishings (Marblehead, Mass.) (1886?): walnut marble-top chamber set: bed and bureau 5 ft 8 in high, glass 24 x 20; sideboards 42 x 70 and 48 x 70 in; a lounge 5 ft 10 by 23 in; a seven-piece parlour suit (sofa, gentleman's chair, rocker, four chairs); a desk 48 x 27 in https://archive.org/details/dbhpower00dbhp

Hand it over, never install it: push only to a branch named chatgpt/hotel-day8 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 9: carved_bedstead, marble_dresser (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB CARVED_BEDSTEAD (id `carved_bedstead`, 1 needed: suite_bed)
What: the suite's bed: the carved walnut bedstead with its high headboard.
Sources say: J. A. Fritter & Co. 1885: walnut chamber suits, 'Bed, 6 ft. high ... 7 ft. high'; Lewisburg: 'Size of Bed, 4 ft 6 in'; Cooper & Hall 1873: a full mattress 4 ft 8 by 6 ft 4.
Size: 145 cm wide (x) by 203 cm deep (z) by 213 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut, a high carved headboard with burl panels and a crest, a low footboard, side rails, slats; varnished walnut.
Wear and age: the varnish clouded at the footboard's top where hands rest.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - headboard: walnut, grain Y
  - crest: walnut, grain X
  - footboard: walnut, grain Y
  - rails: walnut, grain Z
  - slats: pine, grain X
  - mattress: ticking
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - J. A. Fritter & Co., Illustrated Catalogue of Chamber Furniture (Baltimore) (1885): walnut suits: beds 6 ft and 7 ft high, slats 4 ft 4 in; glasses 22 x 13 to 28 x 20 https://archive.org/details/illustratedcatal00jafr
  - Lewisburg Furniture Co., Catalogue of Oak Chamber Suits (sold by Josiah Partridge & Sons, New York) (1880 (archive.org's date; perhaps mid-1880s)): pp. 3-16: bedsteads 6 ft 0 to 6 ft 9 high, the bed 4 ft 6; dresser tops 40 x 18 to 46 x 22 in; washstand tops 32 x 18 to 36 x 19 in https://archive.org/details/catalogueofoakch00lewi
  - Cooper & Hall, Catalogue and Price List of Furniture (Philadelphia) (1873): pp. 17-41: walnut oval centre table 24 x 31 in, 28 in high; p. 15: a full mattress 4 ft 8 in by 6 ft 4 in; piano stools 15-16 in https://archive.org/details/cataloguepriceli00coop

JOB MARBLE_DRESSER (id `marble_dresser`, 1 needed: suite_bed)
What: the bureau: a marble top, drawers, a swing glass.
Sources say: D. B. H. Power & Co.: a black-walnut marble-top chamber set, 'Height of Bureau, 5 feet 8 inches ... Size of glass 24x20 ... Italian Marble Tops ... Brass Bar Handles'; Lewisburg dresser tops to 46 x 22 in.
Size: 117 cm wide (x) by 56 cm deep (z) by 173 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut, three long drawers, a white marble top, a mirror 24 x 20 in on carved standards, brass bar handles; varnished walnut, Italian marble.
Wear and age: the marble ringed by a lamp's foot, the handles bright.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - carcass: walnut, grain Y
  - drawers: walnut, grain X
  - standards: walnut, grain Y
  - top: marble
  - glass: mirror
Breaks: members: walnut along its grain; the marble breaks across; the glass a GlassProp.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - D. B. H. Power & Co., Illustrated Catalogue of Furniture, Crockery and House Furnishings (Marblehead, Mass.) (1886?): walnut marble-top chamber set: bed and bureau 5 ft 8 in high, glass 24 x 20; sideboards 42 x 70 and 48 x 70 in; a lounge 5 ft 10 by 23 in; a seven-piece parlour suit (sofa, gentleman's chair, rocker, four chairs); a desk 48 x 27 in https://archive.org/details/dbhpower00dbhp
  - Lewisburg Furniture Co., Catalogue of Oak Chamber Suits (sold by Josiah Partridge & Sons, New York) (1880 (archive.org's date; perhaps mid-1880s)): pp. 3-16: bedsteads 6 ft 0 to 6 ft 9 high, the bed 4 ft 6; dresser tops 40 x 18 to 46 x 22 in; washstand tops 32 x 18 to 36 x 19 in https://archive.org/details/catalogueofoakch00lewi

Hand it over, never install it: push only to a branch named chatgpt/hotel-day9 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 10: marble_washstand (3 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Salt Creek Hotel. The Salt Creek Hotel, Main Street, a Colorado silver town, 1882: the town's best house, a plain 1877 mine hotel rebuilt in 1881 by the Baron as his showpiece. Local walls, freighted dress: the walnut, plate glass, brass, carpets, papers and the iron range all came out on the railroad from Denver and Chicago. Kerosene, never gas. A year old and kept by a careful landlady: polished and swept every morning, but used hard by drummers, miners' bosses and officers.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB MARBLE_WASHSTAND (id `marble_washstand`, 1 needed: suite_bed)
What: the suite's washstand: bowl and pitcher on marble, the towel bars.
Sources say: Lewisburg Furniture Co.: washstand tops 32 x 18 to 36 x 19 in (height not printed: 30 in to the top); D. B. H. Power's marble-top commode.
Size: 91 cm wide (x) by 48 cm deep (z) by 76 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: black walnut, a marble top and splash back, a drawer and two doors, towel bars at the ends; varnished walnut, white marble.
Wear and age: water stains on the marble, the doors' feet swollen.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - carcass: walnut, grain Y
  - doors: walnut, grain Y
  - top: marble
  - bars: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Lewisburg Furniture Co., Catalogue of Oak Chamber Suits (sold by Josiah Partridge & Sons, New York) (1880 (archive.org's date; perhaps mid-1880s)): pp. 3-16: bedsteads 6 ft 0 to 6 ft 9 high, the bed 4 ft 6; dresser tops 40 x 18 to 46 x 22 in; washstand tops 32 x 18 to 36 x 19 in https://archive.org/details/catalogueofoakch00lewi
  - D. B. H. Power & Co., Illustrated Catalogue of Furniture, Crockery and House Furnishings (Marblehead, Mass.) (1886?): walnut marble-top chamber set: bed and bureau 5 ft 8 in high, glass 24 x 20; sideboards 42 x 70 and 48 x 70 in; a lounge 5 ft 10 by 23 in; a seven-piece parlour suit (sofa, gentleman's chair, rocker, four chairs); a desk 48 x 27 in https://archive.org/details/dbhpower00dbhp

Hand it over, never install it: push only to a branch named chatgpt/hotel-day10 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-hotel-import-<day>`, as #1940 did (PR #2021):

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
| `hotel_desk` | lobby | 1 | (15, 4.2), facing 90 | 244 x 76 x 107 | furniture |
| `hotel_register` | lobby | 1 | on the desk's top, facing the doors | 76 x 46 x 20 | furniture |
| `call_bell` | lobby | 1 | on the desk by the register | 10 x 10 x 8 | hand-held |
| `key_board` | lobby | 1 | on the office's partition behind the desk | 122 x 13 x 91 | furniture |
| `chandelier_4` | lobby | 1 | (13.41, 4.32): hung from the plaster rose in the lobby's middle | 86 x 86 x 145 | furniture |
| `hall_stand` | lobby | 1 | (9.6, 0.6) | 107 x 46 x 213 | large |
| `baron_portrait` | lobby | 1 | over the key board, when it's remade | 124 x 10 x 149 | furniture |
| `room_key` | lobby | 10 | on the key board behind the desk | 5 x 1 x 18 | hand-held |
| `parlour_sofa` | parlour | 1 | against the back wall, facing the windows | 178 x 70 x 100 | furniture |
| `parlour_armchair` | parlour | 2 | either side of the centre table | 70 x 70 x 105 | furniture |
| `centre_table_marble` | parlour | 1 | (4.59, 4.31) | 79 x 61 x 71 | furniture |
| `pier_mirror` | parlour | 1 | between the two front windows | 66 x 30 x 203 | large |
| `floral_centrepiece` | parlour | 1 | on the piano | 25 x 25 x 49 | counter-top |
| `dining_table_6` | dining | 6 | two rows of three across the room | 183 x 112 x 74 | furniture |
| `place_setting` | dining | 36 | six to a table | 60 x 40 x 15 | counter-top |
| `sideboard` | dining | 2 | against the lane wall and the stair hall wall | 122 x 56 x 178 | furniture |
| `chandelier_4` | dining | 2 | over the two rows' middles | 86 x 86 x 145 | furniture |
| `candelabrum` | dining | 2 | on the first sideboard's ends | 37 x 16 x 56 | counter-top |
| `newel_lamp` | grand_hall | 2 | on the two newels at the stair's curtail steps | 40 x 40 x 110 | furniture |
| `pier_mirror` | grand_hall | 1 | on the back wall over the half landing (the gilt mirror of the spec's use) | 66 x 30 x 203 | large |
| `door_number` | hall | 10 | on each guest door at eye height | 8 x 1 x 6 | hand-held |
| `chandelier_4` | gallery | 1 | hung from the skylight's curb over the well | 86 x 86 x 145 | furniture |
| `cottage_bedstead` | room_1 | 1 | headboard to the hall wall | 132 x 198 x 150 | furniture |
| `cottage_bedstead` | room_2 | 1 | headboard to the hall wall | 132 x 198 x 150 | furniture |
| `cottage_bedstead` | room_3 | 1 | headboard to the hall wall | 132 x 198 x 150 | furniture |
| `cottage_bedstead` | room_5 | 1 | headboard to the hall wall | 132 x 198 x 150 | furniture |
| `cottage_bedstead` | room_4 | 1 | headboard to the hall wall | 132 x 198 x 150 | furniture |
| `wardrobe` | room_4 | 1 | against the suite's wall | 140 x 56 x 229 | furniture |
| `writing_table` | suite_parlour | 1 | by the French doors to the gallery | 122 x 69 x 76 | furniture |
| `parlour_sofa` | suite_parlour | 1 | against the hall wall | 178 x 70 x 100 | furniture |
| `parlour_armchair` | suite_parlour | 2 | by the sofa | 70 x 70 x 105 | furniture |
| `centre_table_marble` | suite_parlour | 1 | (13.41, 3.08) | 79 x 61 x 71 | furniture |
| `carved_bedstead` | suite_bed | 1 | headboard to the hall wall | 145 x 203 x 213 | furniture |
| `marble_dresser` | suite_bed | 1 | against room 4's wall | 117 x 56 x 173 | furniture |
| `marble_washstand` | suite_bed | 1 | by the window | 91 x 48 x 76 | furniture |
| `wardrobe` | suite_bed | 1 | against the parlour's wall | 140 x 56 x 229 | furniture |
| `cottage_bedstead` | landlady_bed | 1 | headboard to the back wall | 132 x 198 x 150 | furniture |
| `hotel_range` | kitchen | 1 | on the back wall under its pipe | 213 x 81 x 86 | large |
