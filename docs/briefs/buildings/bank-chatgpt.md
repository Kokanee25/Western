# The Bank: the ChatGPT package (#2187)

Written by `tools/props/building_plan.py bank` from the plan ([`bank-plan.md`](bank-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **11 new props in 5 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## Day 1: vault_door, bankers_safe (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Bank. The bank, Main Street, a Colorado silver town, 1882: three years old, the best brick in town on a cut-stone base, built to look as if it will never close. The Baron owns most of it and the mines' payroll passes through it. Dark varnished wood, polished brass, black iron with a gilt line; everything heavy came out on the railroad. Kerosene, never gas. Clean: swept every morning before ten.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB VAULT_DOOR (id `vault_door`, 1 needed: counting)
What: the vault's door and the barred day gate inside it.
Size: 95 cm wide (x) by 30 cm deep (z) by 205 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: wrought-iron plates about 13 mm (1/2 in) thick on an angle-iron frame, six bolts thrown by one wheel, a combination dial; behind it a gate of iron bars; painted black, a gilt line round the panel; the wheel and dial bright.
Wear and age: paint worn at the wheel and the closing edge; a scrape on the sill.
Breaks: solid iron in five parts: the leaf, its wheel, the frame, the gate, the lock (so a charge can take the lock and leave the door hanging).
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 25 m (from across the street).
References (size and shape from these; make your own shape, no copied model, no brand):
  - G. H. Chubb, Protection from Fire and Thieves (1875): pp. 57-67: strong-room walls, door, day gate, shelves, no lamp left inside, robbers tunnelling in; English practice https://archive.org/details/protectionfromfi00chub
  - James Sargent, bank locks (1870): combination dial locks for bank doors https://archive.org/details/jamessargentsdes00sarg

JOB BANKERS_SAFE (id `bankers_safe`, 1 needed: vault)
What: the last door: a fire safe with a burglar-proof chest in its foot. The payroll and the Baron's papers.
Size: 112 cm wide (x) by 76 cm deep (z) by 183 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: wrought-iron plate, a cement-filled wall, double doors, inside it an iron chest with its own dial; black, a gilt line and a painted scene on the doors.
Wear and age: clean; the casters have crushed the flag under them.
Breaks: solid iron in parts: two doors, the body, the chest and its door.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 6 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Herring, Fighting Fire for Twenty-Six Years (1867): fire safes with a banker's chest inside, their sizes https://archive.org/details/fightingfirefort00herr
  - Cary Safe Company catalogue (1899 (late: a size check only)): outside sizes and weights: 72 x 44 x 30 in, 4,200 lb https://archive.org/details/1899carysafecatalogbuffalony

Hand it over, never install it: push only to a branch named chatgpt/bank-day1 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 2: vault_shelves, bank_counter (7 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Bank. The bank, Main Street, a Colorado silver town, 1882: three years old, the best brick in town on a cut-stone base, built to look as if it will never close. The Baron owns most of it and the mines' payroll passes through it. Dark varnished wood, polished brass, black iron with a gilt line; everything heavy came out on the railroad. Kerosene, never gas. Clean: swept every morning before ten.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB VAULT_SHELVES (id `vault_shelves`, 1 needed: vault)
What: ledgers by night, note cases, boxes left for safekeeping.
Size: 240 cm wide (x) by 38 cm deep (z) by 180 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: flat iron bar uprights and four sheet-iron shelves; painted black.
Wear and age: scraped by tin boxes.
Breaks: solid iron.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - G. H. Chubb, Protection from Fire and Thieves (1875): pp. 57-67: strong-room walls, door, day gate, shelves, no lamp left inside, robbers tunnelling in; English practice https://archive.org/details/protectionfromfi00chub

JOB BANK_COUNTER (id `bank_counter`, 4 needed: lobby)
What: the counter the money crosses: four sections side by side make its 4.9 m (16 ft).
Sources say: Look at Bicknell/Comstock 1881 plates 78 and 79 on archive.org for the panel pattern and take height and depth from the plate's scale if it has one; say which you used.
Size: 122 cm wide (x) by 66 cm deep (z) by 107 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: walnut or stained ash panels and rail on a pine carcass, a hardwood top 4 cm thick overhanging both sides; varnished dark.
Wear and age: three years: the top worn pale in two patches at the wickets, boot scuffs along the base on the public's side.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - top: walnut, grain X
  - front_panel_l: walnut veneer on pine, grain Y
  - front_panel_r: walnut veneer on pine, grain Y
  - rail: walnut, grain X
  - base: pine, grain X
  - shelf: pine, on the teller's side, grain X
  - end_l: pine, grain Y
  - end_r: pine, grain Y
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 15 m, and from the street.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Modern Architectural Designs and Details (Bicknell & Comstock) (1881): plates 78 and 79: banking and office counters, desks, glass screens, bank rail (the plates' drawings not seen here: the scans' host is blocked) https://archive.org/details/gri_33125007838127
  - G. B. Croff, Progressive American Architecture (1875): plates 73 and 80: a banking house in brick on a sandstone foundation; its rooms: Counting Room, Counter, Cashier's Office, Directors' Room, two vaults https://archive.org/details/progressiveameri00crof

Hand it over, never install it: push only to a branch named chatgpt/bank-day2 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 3: counter_gate, teller_screen, copying_press (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Bank. The bank, Main Street, a Colorado silver town, 1882: three years old, the best brick in town on a cut-stone base, built to look as if it will never close. The Baron owns most of it and the mines' payroll passes through it. Dark varnished wood, polished brass, black iron with a gilt line; everything heavy came out on the railroad. Kerosene, never gas. Clean: swept every morning before ten.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB COUNTER_GATE (id `counter_gate`, 1 needed: lobby)
What: the way behind the counter: a low gate with a bolt on the far side.
Size: 92 cm wide (x) by 5 cm deep (z) by 100 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: walnut or ash, framed and panelled; iron butts, a brass bolt; varnished dark.
Wear and age: the top rail worn by hands.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - stile_l: walnut, grain Y
  - stile_r: walnut, grain Y
  - rail_top: walnut, grain X
  - rail_bottom: walnut, grain X
  - panel: walnut, grain Y
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Modern Architectural Designs and Details (Bicknell & Comstock) (1881): plates 78 and 79: banking and office counters, desks, glass screens, bank rail (the plates' drawings not seen here: the scans' host is blocked) https://archive.org/details/gri_33125007838127

JOB TELLER_SCREEN (id `teller_screen`, 2 needed: lobby)
What: the cage over the counter, between the wickets: it keeps hands out and lets the street see in.
Size: 122 cm wide (x) by 6 cm deep (z) by 107 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: brass rails top and bottom, 8 mm (5/16 in) brass bars 11 cm apart, two turned posts; polished brass, lacquer going.
Wear and age: bright where hands reach, brown at the joints.
Breaks: solid (metal: bent and knocked over in one piece; shots pass between the bars).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Capital City Ornamental Iron, Wire and Brass Works catalogue (1895 (late: a size check only)): wickets 18 x 27 in, bank railing, 5/16 in flat and round bars https://archive.org/details/capital-city-ornamental-iron-wire-brass-works-1895
  - Modern Architectural Designs and Details (Bicknell & Comstock) (1881): plates 78 and 79: banking and office counters, desks, glass screens, bank rail (the plates' drawings not seen here: the scans' host is blocked) https://archive.org/details/gri_33125007838127

JOB COPYING_PRESS (id `copying_press`, 1 needed: counting)
What: copies every letter that leaves the bank: a damp page, a turn of the wheel.
Size: 43 cm wide (x) by 30 cm deep (z) by 33 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron, an iron screw and wheel; black japan with a gilt line.
Wear and age: gilt gone from the wheel, rust at the screw.
Breaks: solid (one rigid piece).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
References (size and shape from these; make your own shape, no copied model, no brand):
  - Fairbanks & Co. catalogue (January 1889 (late: a size check only)): copying presses: No. 11 takes a 10 x 13 in book on a 17 in base; stands with a 20 x 24 in top https://archive.org/details/FairbanksAndCoCatalogueOfSteamSpecialtiesStdScales1889

Hand it over, never install it: push only to a branch named chatgpt/bank-day3 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 4: teller_wicket_screen, bookkeepers_desk (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Bank. The bank, Main Street, a Colorado silver town, 1882: three years old, the best brick in town on a cut-stone base, built to look as if it will never close. The Baron owns most of it and the mines' payroll passes through it. Dark varnished wood, polished brass, black iron with a gilt line; everything heavy came out on the railroad. Kerosene, never gas. Clean: swept every morning before ten.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB TELLER_WICKET_SCREEN (id `teller_wicket_screen`, 2 needed: lobby)
What: the same screen with the teller's wicket in it.
Size: 122 cm wide (x) by 6 cm deep (z) by 107 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: as the screen; in it a wicket 46 cm wide by 61 cm high (18 x 24 in), hinged, a cash opening at its foot; a small lettered board over it (PAYING, RECEIVING); polished brass; the board black with gilt letters.
Wear and age: the opening's sill worn round and pale by coin.
Breaks: solid (metal; its lettered board splits).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Builders' wire, iron and brass work (catalogue) (1890s (late: a size check only)): 'Tellers' wickets, for banks': 18 x 24, 21 x 27 and 24 x 30 in https://archive.org/details/BuildersWireIronAndBrassWorkIronStairsFireEscapesSashBars
  - Capital City Ornamental Iron, Wire and Brass Works catalogue (1895 (late: a size check only)): wickets 18 x 27 in, bank railing, 5/16 in flat and round bars https://archive.org/details/capital-city-ornamental-iron-wire-brass-works-1895
  - A. S. Bolles, Practical Banking (1884): paying and receiving tellers, the bookkeeper, the cashier; the porter puts the books out of the vault each morning and back at night https://archive.org/details/practicalbanki00boll

JOB BOOKKEEPERS_DESK (id `bookkeepers_desk`, 1 needed: counting)
What: where the ledgers are kept: a standing desk, sloped both ways of use.
Size: 183 cm wide (x) by 86 cm deep (z) by 112 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: pine or ash, sloping lids, two drawers, turned legs, a brass rail along the top; walnut stain, varnished.
Wear and age: ink rings and a burn; the front edge pale from forearms.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - lid_l: ash, grain X
  - lid_r: ash, grain X
  - top_flat: ash, grain X
  - front: ash, grain X
  - back: pine, grain X
  - side_l: ash, grain Y
  - side_r: ash, grain Y
  - drawer_l: ash, grain X
  - drawer_r: ash, grain X
  - leg_fl: ash, grain Y
  - leg_fr: ash, grain Y
  - leg_bl: ash, grain Y
  - leg_br: ash, grain Y
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Apet, illustrated catalogue of office desks (1887): No. 38 standing desk: 4 to 8 ft long, 2 ft 10 in wide https://archive.org/details/illustratedcatal00apet
  - American Desk Manufactory catalogue (1883): No. 18, a sloping-top high standing bookkeeper's desk, 3 to 8 ft; flat-top tables 4 to 5 ft https://archive.org/details/illustratedcatal1883amer
  - Dornette, illustrated catalogue of office desks (1885): No. 21 standing desks, 4 to 8 ft; it furnishes banks https://archive.org/details/illustratedcatal00jdor

Hand it over, never install it: push only to a branch named chatgpt/bank-day4 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 5: copying_press_stand, directors_table (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The Bank. The bank, Main Street, a Colorado silver town, 1882: three years old, the best brick in town on a cut-stone base, built to look as if it will never close. The Baron owns most of it and the mines' payroll passes through it. Dark varnished wood, polished brass, black iron with a gilt line; everything heavy came out on the railroad. Kerosene, never gas. Clean: swept every morning before ten.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB COPYING_PRESS_STAND (id `copying_press_stand`, 1 needed: counting)
What: the copying press's stand.
Size: 61 cm wide (x) by 51 cm deep (z) by 76 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: walnut or cherry case, four drawers and a slide; varnished.
Wear and age: water-stained top.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - top: walnut, grain X
  - side_l: walnut, grain Y
  - side_r: walnut, grain Y
  - back: pine, grain Y
  - drawer_1: walnut, grain X
  - drawer_2: walnut, grain X
  - drawer_3: walnut, grain X
  - drawer_4: walnut, grain X
  - base: walnut, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Fairbanks & Co. catalogue (January 1889 (late: a size check only)): copying presses: No. 11 takes a 10 x 13 in book on a 17 in base; stands with a 20 x 24 in top https://archive.org/details/FairbanksAndCoCatalogueOfSteamSpecialtiesStdScales1889

JOB DIRECTORS_TABLE (id `directors_table`, 1 needed: directors)
What: where the notes are called.
Size: 152 cm wide (x) by 91 cm deep (z) by 76 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: walnut, a cloth-covered top, turned legs; varnished; green baize.
Wear and age: one ink stain; cigar burns at the head.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - top: walnut, grain X
  - apron_f: walnut, grain X
  - apron_b: walnut, grain X
  - apron_l: walnut, grain Z
  - apron_r: walnut, grain Z
  - leg_1: walnut, grain Y
  - leg_2: walnut, grain Y
  - leg_3: walnut, grain Y
  - leg_4: walnut, grain Y
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
References (size and shape from these; make your own shape, no copied model, no brand):
  - American Desk Manufactory catalogue (1883): No. 18, a sloping-top high standing bookkeeper's desk, 3 to 8 ft; flat-top tables 4 to 5 ft https://archive.org/details/illustratedcatal1883amer

Hand it over, never install it: push only to a branch named chatgpt/bank-day5 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-bank-import-<day>`, as #1940 did (PR #2021):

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
| `bank_counter` | lobby | 4 | (0.94, 4.35), facing 180: four in a row along z 4.35, from the west wall to the gate at x 5.2 | 122 x 66 x 107 | furniture |
| `teller_screen` | lobby | 2 | (0.94, 4.35), facing 180: on the counter's top, sections 1 and 3 from the west: section 3 is the clear one the street sees the vault door through | 122 x 6 x 107 | furniture |
| `teller_wicket_screen` | lobby | 2 | (2.16, 4.35), facing 180: on the counter's top, sections 2 and 4: the paying teller's (west) and the receiving teller's | 122 x 6 x 107 | furniture |
| `counter_gate` | lobby | 1 | (5.7, 4.35), facing 180 | 92 x 5 x 100 | furniture |
| `vault_door` | counting | 1 | (3.25, 9.3), facing 180 | 95 x 30 x 205 | large |
| `bookkeepers_desk` | counting | 1 | (0.79, 6.7), facing 90 | 183 x 86 x 112 | furniture |
| `copying_press_stand` | counting | 1 | (5.8, 7.85), facing 270 | 61 x 51 x 76 | furniture |
| `copying_press` | counting | 1 | on its stand | 43 x 30 x 33 | counter-top |
| `bankers_safe` | vault | 1 | (1.77, 12.65), facing 180 | 112 x 76 x 183 | large |
| `vault_shelves` | vault | 1 | (3.6, 11.7), facing 270 | 240 x 38 x 180 | large |
| `directors_table` | directors | 1 | (8.1, 11.6), facing 0 | 152 x 91 x 76 | furniture |
