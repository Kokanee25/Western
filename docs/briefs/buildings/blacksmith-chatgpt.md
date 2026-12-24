# The smithy (Blacksmith & Farrier, lot 15): the ChatGPT package (#2188)

Written by `tools/props/building_plan.py blacksmith` from the plan ([`blacksmith-plan.md`](blacksmith-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **21 new props in 7 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## Day 1: smith_bellows, anvil_on_block, horseshoe (8 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The smithy (Blacksmith & Farrier, lot 15). A blacksmith and farrier's shop on Main Street, Colorado, 1882: one big man, a coal forge, an earth floor, everything black with six years of smoke and handled bright where hands and iron touch it. He shoes the town's horses, sets wagon tyres, sharpens the mine's drill steel and mends what the town breaks. The tools are plain catalogue goods, bought once and kept; nothing is ornamental.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB SMITH_BELLOWS (id `smith_bellows`, 1 needed: shop)
What: the forge's lungs: a great double bellows hung on its own frame, pumped by a pole overhead; it moves when he or the boy pumps.
Sources say: Hinge line at the nozzle end; model it half open; the top and bottom planks separate nodes with their pivots on the hinge. Find a museum's great bellows with a printed length and cite it.
Size: 183 cm wide (x) by 91 cm deep (z) by 150 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: three pine planks a taper long, two hinged ribs between them, brown leather nailed round the edges with broad-headed nails, an iron nozzle; a hickory pole on a rocking bearing; a frame of rough 4 x 4s; bare wood, oiled leather.
Wear and age: six years by a fire: the leather cracked and scorched near the nozzle, one patch of newer leather sewn over a split on the side you see, the pole's end polished by hands.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - top_plank: pine plank, its own member: it lifts, grain X
  - middle_plank: pine plank, fixed to the frame, grain X
  - bottom_plank: pine plank, its own member: it lifts, grain X
  - leather: leather, folds in ribs
  - frame_posts: 4 x 4 pine, grain Y
  - frame_rails: 4 x 4 pine, grain X
  - pole: hickory pole, grain X
  - nozzle: iron
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 6-10 k triangles LOD0, LOD1 at ~40%; one 2048 (albedo + ORM).
Seen from: 0.5 to 15 m (through the big doors).
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog
  - US Army, The Ordnance Manual (1861): the field forge's bellows, piece by piece; smith's and farrier's tools p. 340 https://archive.org/details/cu31924031187887
  - Blacksmith's bellows, Lincoln County Historical Association (read from a search result only) (undated): 37.6 in wide, 80 long https://hub.catalogit.app/lincoln-county-historical-association/folder/entry/fd1f02c0-3893-11ee-a818-6179d0f46a18

JOB ANVIL_ON_BLOCK (id `anvil_on_block`, 1 needed: shop)
What: the anvil: where every blow in the building lands, a turn and a step from the fire.
Sources say: The block is squared timber no wider than the anvil's foot, NOT a wide tree stump. Hardy hole and pritchel hole in the heel.
Size: 63 cm wide (x) by 30 cm deep (z) by 76 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a wrought anvil of about 200 lb with a steel face, table and horn, on a squared timber block sunk in the earth, held by two iron straps; iron and steel; bare timber.
Wear and age: the face bright as a coin, the edges a little chipped, the sides brown-black; hammer scale all round the block's top, the block's corners bruised.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - anvil: wrought iron, steel face: solid, it stops a bullet
  - block: squared oak or pine timber, grain Y
  - straps: wrought iron
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.3 to 20 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Patent Eagle Anvils (Mark Fisher's patent), a dealer's catalogue pages (1885): anvil weights and faces p. 329 https://archive.org/details/PatentEagleAnvils1885
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog
  - J. G. Holmstrom, Modern Blacksmithing (c. 1900): the floor p. 31, the anvil's height and its place from the fire pp. 33-34 (late: a fallback) https://archive.org/details/modernblacksmith03holm
  - Anvil, Peter Wright, The Ringling (read from a search result only) (19th century): 99 lb: 9 1/2 in high, 21 1/4 long, 8 3/8 wide https://emuseum.ringling.org/objects/29844/anvil

JOB HORSESHOE (id `horseshoe`, 40 needed: shoeing_shed)
What: new shoes hung in rows on the wall, the old ones in a heap: the shop's sign without a word.
Sources say: Two meshes: a new fore shoe and a worn one with bent nails.
Size: 12 cm wide (x) by 15 cm deep (z) by 1 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: wrought iron, eight nail holes in two creased grooves; black (new), red with rust (old).
Wear and age: new: scaled black from the works; old: thinned at the toe, two nails still in.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - shoe: iron, loose; it rings
Breaks: solid (one rigid piece).
Budget: 0.5-1.5 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Huntington, Hopkins & Co., Catalogue of Hardware (San Francisco) (1884): bellows p. 26, horseshoes by number p. 47, bar iron, coal in sacks https://archive.org/details/HuntingtonHopkinsCatalogOfHardware1884
  - Dunham, Carrigan & Co., hardware catalogue (San Francisco) (1888): tongs p. 493, bellows p. 586, tyre upsetters p. 593, tyre benders p. 594, travelers, horseshoes and nails https://archive.org/details/duncarri1888unse

Hand it over, never install it: push only to a branch named chatgpt/blacksmith-day1 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 2: coal_heap, cone_mandrel, hand_hammer (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The smithy (Blacksmith & Farrier, lot 15). A blacksmith and farrier's shop on Main Street, Colorado, 1882: one big man, a coal forge, an earth floor, everything black with six years of smoke and handled bright where hands and iron touch it. He shoes the town's horses, sets wagon tyres, sharpens the mine's drill steel and mends what the town breaks. The tools are plain catalogue goods, bought once and kept; nothing is ornamental.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB COAL_HEAP (id `coal_heap`, 3 needed: shop)
What: smithing coal on the hearth's side and in the store: soft, black, fine.
Sources say: Low heap with a flat underside; a second small pan-sized heap (40 x 40 x 12) from the same atlas.
Size: 90 cm wide (x) by 80 cm deep (z) by 35 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: soft coal, fist to pea size; dull black with a few bright faces.
Wear and age: dust drifting out from its foot.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - heap: coal, a heap that scatters; it burns
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - R. E. Strahorn, Gunnison and San Juan (1881): Crested Butte's coal 'greatly prized for use in forges', about p. 21 https://archive.org/details/gunnisonsanjuanl00strarich
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog

JOB CONE_MANDREL (id `cone_mandrel`, 1 needed: shop)
What: the cone he trues rings and hoops on.
Size: 25 cm wide (x) by 25 cm deep (z) by 102 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron, hollow, a slot down one side; dull black iron.
Wear and age: rings of bright metal where hoops have been driven down.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - cone: cast iron, one piece; it topples and rolls
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Tredway hardware catalogue (1895): cones p. 66, swage blocks p. 68, vises p. 71 (thirteen years late: a fallback) https://archive.org/details/TredwayHardware1895Catalogue
  - Practical Blacksmithing, vol. II (1889-91): swage block and cone p. 219, grindstones p. 255 https://archive.org/details/practicalblacks00richgoog

JOB HAND_HAMMER (id `hand_hammer`, 3 needed: shop)
What: his hammer: his hand is in the handle's shape.
Size: 13 cm wide (x) by 36 cm deep (z) by 4 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a cross-peen head of about 2 1/4 lb, a hickory handle; steel, bare hickory.
Wear and age: the face mushroomed a little, the handle dark and waisted where he holds it.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - head: steel
  - handle: hickory, grain Z
Breaks: solid (one rigid piece).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog

Hand it over, never install it: push only to a branch named chatgpt/blacksmith-day2 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 3: drill_steel, forge_fire_tools, slack_tub (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The smithy (Blacksmith & Farrier, lot 15). A blacksmith and farrier's shop on Main Street, Colorado, 1882: one big man, a coal forge, an earth floor, everything black with six years of smoke and handled bright where hands and iron touch it. He shoes the town's horses, sets wagon tyres, sharpens the mine's drill steel and mends what the town breaks. The tools are plain catalogue goods, bought once and kept; nothing is ornamental.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB DRILL_STEEL (id `drill_steel`, 24 needed: shop)
What: the mine's hand steels: sixty a day to draw and temper, paid for fifty.
Sources say: Two versions, blunt and sharp, and two lengths (22 and 36 in) by scaling the shank only. The tempered bit's colours run straw to blue over about an inch.
Size: 3 cm wide (x) by 91 cm deep (z) by 3 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: 7/8 in octagon steel, a flared curved bit at one end, the other struck; dull steel, the bit straw and blue.
Wear and age: heads mushroomed by sledges, bits either blunt and rounded (in) or bright and tempered (out).
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - steel: tool steel; a dropped one rings and rolls
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. C. Ihlseng, A Manual of Mining (Golden, Colorado) (1892): the mine smithy p. 317, drill steel and its sharpening pp. 314-324 (ten years late) https://archive.org/details/amanualminingba00minegoog
  - George G. André, Rock Blasting (1878): hand drills: lengths pp. 22-23, sharpening and tempering pp. 7-12 https://archive.org/details/rockblastingapr00andrgoog

JOB FORGE_FIRE_TOOLS (id `forge_fire_tools`, 1 needed: shop)
What: the fire's own shovel, poker and rake, on the forge's front.
Sources say: Three loose pieces in one file, each its own node.
Size: 12 cm wide (x) by 61 cm deep (z) by 8 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: forged iron; black iron.
Wear and age: the ends burnt thin.
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - US Army, The Ordnance Manual (1861): the field forge's bellows, piece by piece; smith's and farrier's tools p. 340 https://archive.org/details/cu31924031187887

JOB SLACK_TUB (id `slack_tub`, 1 needed: shop)
What: the water he quenches in, between the fire and the anvil.
Sources say: Leave the inside empty to the bottom with a separate flat water surface node 8 cm under the rim.
Size: 60 cm wide (x) by 60 cm deep (z) by 50 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: half an oak barrel, three iron hoops, water; oak gone black, rusty hoops.
Wear and age: rim charred in bites where hot iron leaned, a rust-and-scale tide line, black water.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - staves: oak staves, grain Y
  - hoops: iron
  - bottom: oak, grain X
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog

Hand it over, never install it: push only to a branch named chatgpt/blacksmith-day3 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 4: leg_vise, post_drill, smith_tongs (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The smithy (Blacksmith & Farrier, lot 15). A blacksmith and farrier's shop on Main Street, Colorado, 1882: one big man, a coal forge, an earth floor, everything black with six years of smoke and handled bright where hands and iron touch it. He shoes the town's horses, sets wagon tyres, sharpens the mine's drill steel and mends what the town breaks. The tools are plain catalogue goods, bought once and kept; nothing is ornamental.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB LEG_VISE (id `leg_vise`, 1 needed: shop)
What: the post vise at the bench's middle, its leg down to a stone: files, bends and twists.
Size: 46 cm wide (x) by 52 cm deep (z) by 104 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: wrought iron, a leg to the floor, a screw and a sliding handle; black iron.
Wear and age: the jaws' faces bright, the screw greased and full of filings.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - vise: wrought iron, one solid piece
  - handle: iron bar
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Coombs & Co., iron, steel and blacksmiths' tools catalogue (Fort Wayne) (1882): vises p. 77, swage blocks pp. 78-79, tyre shrinkers p. 102, a drill press p. 124 https://archive.org/details/coombscoironstee00coom
  - Tredway hardware catalogue (1895): cones p. 66, swage blocks p. 68, vises p. 71 (thirteen years late: a fallback) https://archive.org/details/TredwayHardware1895Catalogue
  - Leg vise, The Henry Ford (read from a search result only) (1840-65): 41 in high, 20 1/2 wide https://www.thehenryford.org/collections/explore/artifact/115260

JOB POST_DRILL (id `post_drill`, 1 needed: shop)
What: the hand-cranked drill on its post: a wheel, a crank, a feed screw.
Sources say: The wheel and crank separate nodes with their pivots on their axles.
Size: 45 cm wide (x) by 60 cm deep (z) by 122 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron on a plank back, a flywheel, gears and a crank; black paint worn to iron.
Wear and age: the crank's handle polished, oil runs down the plank, bright curls under it.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - plank: 2 in pine plank bolted to the wall's stud, grain Y
  - frame: cast iron
  - wheel: cast iron, turns
  - crank: iron, turns
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Coombs & Co., iron, steel and blacksmiths' tools catalogue (Fort Wayne) (1882): vises p. 77, swage blocks pp. 78-79, tyre shrinkers p. 102, a drill press p. 124 https://archive.org/details/coombscoironstee00coom
  - Boynton upright drills (1885 (patents 1872-73)): hand-cranked drills 42 to 54 in long, 95 to 160 lb https://archive.org/details/BoyntonUprightDrills1885

JOB SMITH_TONGS (id `smith_tongs`, 8 needed: shop)
What: tongs for each size of iron: eight pairs, no two jaws alike.
Sources say: One mesh with three jaw variants (flat, hollow-bit, bolt) as separate files sharing the atlas; each pair's halves can be one mesh, closed.
Size: 8 cm wide (x) by 51 cm deep (z) by 4 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: forged iron, riveted; black iron, the reins worn brighter.
Wear and age: reins polished by hands, jaws scaled and grey.
Breaks: solid (one rigid piece).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Dunham, Carrigan & Co., hardware catalogue (San Francisco) (1888): tongs p. 493, bellows p. 586, tyre upsetters p. 593, tyre benders p. 594, travelers, horseshoes and nails https://archive.org/details/duncarri1888unse
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog

Hand it over, never install it: push only to a branch named chatgpt/blacksmith-day4 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 5: sledge_hammer, smith_tool_bench, swage_block (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The smithy (Blacksmith & Farrier, lot 15). A blacksmith and farrier's shop on Main Street, Colorado, 1882: one big man, a coal forge, an earth floor, everything black with six years of smoke and handled bright where hands and iron touch it. He shoes the town's horses, sets wagon tyres, sharpens the mine's drill steel and mends what the town breaks. The tools are plain catalogue goods, bought once and kept; nothing is ornamental.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB SLEDGE_HAMMER (id `sledge_hammer`, 2 needed: shop)
What: the striker's sledge, with nobody to swing it: he wants a striker.
Sources say: A struck S about 12 mm high in the head's cheek, as a separate decal or normal detail that can be turned off.
Size: 18 cm wide (x) by 91 cm deep (z) by 7 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a 12 lb double-faced head, a hickory handle; steel, bare hickory.
Wear and age: faces bruised; his touchmark, a struck S, on the cheek.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - head: steel
  - handle: hickory, grain Z
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog

JOB SMITH_TOOL_BENCH (id `smith_tool_bench`, 1 needed: shop)
What: his tongs and hammers to hand by the anvil: tongs hung on the iron rail round its top.
Sources say: Make the bench empty: the tongs and hammers are their own props.
Size: 81 cm wide (x) by 48 cm deep (z) by 81 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a low pine box bench on four legs, an iron rail round the top on short stands; bare pine, black iron.
Wear and age: black with coal smoke and handling, scale and ash in every corner; the rail worn bright where the tongs slide.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - legs: pine, grain Y
  - top: pine boards, grain X
  - box: pine boards, grain X
  - rail: iron rod
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889): letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 https://archive.org/details/practicalblacks03richgoog

JOB SWAGE_BLOCK (id `swage_block`, 1 needed: shop)
What: the block he shapes iron in: grooves round its edges, holes through it.
Size: 38 cm wide (x) by 38 cm deep (z) by 10 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron; dull black iron.
Wear and age: rust in the holes, the used grooves bright.
Breaks: solid (one rigid piece).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Coombs & Co., iron, steel and blacksmiths' tools catalogue (Fort Wayne) (1882): vises p. 77, swage blocks pp. 78-79, tyre shrinkers p. 102, a drill press p. 124 https://archive.org/details/coombscoironstee00coom
  - Tredway hardware catalogue (1895): cones p. 66, swage blocks p. 68, vises p. 71 (thirteen years late: a fallback) https://archive.org/details/TredwayHardware1895Catalogue

Hand it over, never install it: push only to a branch named chatgpt/blacksmith-day5 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 6: grindstone, tyre_bender, hoof_stand (7.5 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The smithy (Blacksmith & Farrier, lot 15). A blacksmith and farrier's shop on Main Street, Colorado, 1882: one big man, a coal forge, an earth floor, everything black with six years of smoke and handled bright where hands and iron touch it. He shoes the town's horses, sets wagon tyres, sharpens the mine's drill steel and mends what the town breaks. The tools are plain catalogue goods, bought once and kept; nothing is ornamental.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB GRINDSTONE (id `grindstone`, 1 needed: yard)
What: edges for the whole street: axes, chisels, the butcher's knives.
Sources say: Stone and crank turn together on one pivot.
Size: 107 cm wide (x) by 61 cm deep (z) by 100 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a sandstone wheel 24 in across, in a pine frame with a crank and a treadle, a drip can; grey-buff stone, bare pine.
Wear and age: the stone worn out of round, the frame rust-streaked under it.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - legs: pine, grain Y
  - rails: pine, grain X
  - stone: sandstone, turns; solid
  - crank: iron, turns
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 20 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Thomas Foster & Sons, wholesale hardware catalogue (Utica) (1883): tuyere irons p. 32, grindstone frames p. 67 https://archive.org/details/ThomasFosterSonsWholesaleHardwareIllusCatalog1883
  - Practical Blacksmithing, vol. II (1889-91): swage block and cone p. 219, grindstones p. 255 https://archive.org/details/practicalblacks00richgoog

JOB TYRE_BENDER (id `tyre_bender`, 1 needed: yard)
What: three rollers and a crank that curl a straight bar into a tyre.
Sources say: Find a period engraving of a three-roller tire bender with dimensions and cite it. Crank and rollers on their own pivots.
Size: 75 cm wide (x) by 45 cm deep (z) by 107 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: cast iron frame and rollers on a post, a long crank; black iron, a red maker's paint nearly gone.
Wear and age: rollers bright, the crank's grip polished.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - post: 6 x 6 pine post in the ground, grain Y
  - frame: cast iron
  - rollers: iron, turn
  - crank: iron, turns
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 20 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Dunham, Carrigan & Co., hardware catalogue (San Francisco) (1888): tongs p. 493, bellows p. 586, tyre upsetters p. 593, tyre benders p. 594, travelers, horseshoes and nails https://archive.org/details/duncarri1888unse

JOB HOOF_STAND (id `hoof_stand`, 1 needed: shoeing_shed)
What: the post a horse's foot rests on while he clinches.
Size: 41 cm wide (x) by 41 cm deep (z) by 43 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a 3 x 3 post on a round oak base, its top rounded; bare oak.
Wear and age: the top dished and polished.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - base: oak, round, grain X
  - post: oak, grain Y
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. T. Richardson (ed.), The Practical Horseshoer (1889): shoeing boxes pp. 48-51, foot stands pp. 55-56, slings and stocks pp. 78-86 https://archive.org/details/practicalhorsesh00rich

Hand it over, never install it: push only to a branch named chatgpt/blacksmith-day6 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## Day 7: wagon_tyre, shoeing_box, traveler (6 units)

Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's "Paste this into ChatGPT": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.

```text
Salt Creek, The smithy (Blacksmith & Farrier, lot 15). A blacksmith and farrier's shop on Main Street, Colorado, 1882: one big man, a coal forge, an earth floor, everything black with six years of smoke and handled bright where hands and iron touch it. He shoes the town's horses, sets wagon tyres, sharpens the mine's drill steel and mends what the town breaks. The tools are plain catalogue goods, bought once and kept; nothing is ornamental.

Wear and colour, for every job below (from our test of your chair and card table):
- No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.
- Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.
- Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.
- The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).

JOB WAGON_TYRE (id `wagon_tyre`, 5 needed: yard)
What: iron tyres waiting for their wheels, and old ones for scrap: the shop's trade seen from the lane.
Sources say: Read the kit's wagon_wheel size and make the tyre's inside a few millimetres under the rim: it goes on hot.
Size: 122 cm wide (x) by 5 cm deep (z) by 122 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: a hoop of flat iron, 2 in wide and 1/2 in thick, one weld; rust brown (old), scale black (new).
Wear and age: the tread face bright on the old ones.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - tyre: wrought iron hoop; it rolls and rings
Breaks: solid (one rigid piece).
Budget: 3-6 k triangles LOD0, LOD1 at ~40%; one 1024, 2048 only if its biggest face needs it.
Seen from: 0.5 to 30 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Practical Blacksmithing, vol. IV (1891): tyres: heating on the forge p. 53, a tyre hearth p. 54, setting on a platform pp. 71-73, tyre hooks pp. 93-94 https://archive.org/details/practicalblacks02richgoog
  - Dunham, Carrigan & Co., hardware catalogue (San Francisco) (1888): tongs p. 493, bellows p. 586, tyre upsetters p. 593, tyre benders p. 594, travelers, horseshoes and nails https://archive.org/details/duncarri1888unse

JOB SHOEING_BOX (id `shoeing_box`, 1 needed: shoeing_shed)
What: his box, dragged from horse to horse by its bail: knife, rasp, pincers, nails.
Sources say: Its tools (a 12 in rasp, a hoof knife, pincers, a shoeing hammer) as four loose nodes in the same file.
Size: 46 cm wide (x) by 25 cm deep (z) by 25 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: pine boards, a sloping front, an iron bail; bare pine.
Wear and age: the bottom worn by the ground, hoof parings in it, the bail's middle bright.
Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):
  - ends: pine, grain Y
  - sides: pine, grain X
  - bottom: pine, grain X
  - bail: iron
Breaks: members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts.
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - M. T. Richardson (ed.), The Practical Horseshoer (1889): shoeing boxes pp. 48-51, foot stands pp. 55-56, slings and stocks pp. 78-86 https://archive.org/details/practicalhorsesh00rich

JOB TRAVELER (id `traveler`, 1 needed: yard)
What: the measuring wheel run round a wheel's rim, then inside its tyre.
Sources say: The disc turns on its own pivot.
Size: 20 cm wide (x) by 33 cm deep (z) by 3 cm high (y), from the period sources below; keep to them within 2 cm.
Material and finish: an iron disc on a forked handle, a pointer; black iron.
Wear and age: the disc's edge bright, a chalk mark on it.
Breaks: solid (one rigid piece).
Budget: 1-3 k triangles LOD0; one 1024 (albedo + ORM).
Seen from: 0.5 to 10 m.
References (size and shape from these; make your own shape, no copied model, no brand):
  - Dunham, Carrigan & Co., hardware catalogue (San Francisco) (1888): tongs p. 493, bellows p. 586, tyre upsetters p. 593, tyre benders p. 594, travelers, horseshoes and nails https://archive.org/details/duncarri1888unse
  - Practical Blacksmithing, vol. IV (1891): tyres: heating on the forge p. 53, a tyre hearth p. 54, setting on a platform pp. 71-73, tyre hooks pp. 93-94 https://archive.org/details/practicalblacks02richgoog

Hand it over, never install it: push only to a branch named chatgpt/blacksmith-day7 (Salt Creek's game repo; anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README listing each piece, its real size, triangles, references, what is documented versus your licence, and a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in.
```

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-blacksmith-import-<day>`, as #1940 did (PR #2021):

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
| `smith_bellows` | shop | 1 | (4.8, 7.66), facing 0 | 183 x 91 x 150 | large |
| `anvil_on_block` | shop | 1 | (3.2, 5.73), facing 0 | 63 x 30 x 76 | furniture |
| `slack_tub` | shop | 1 | (2.15, 7.12) | 60 x 60 x 50 | counter-top |
| `smith_tool_bench` | shop | 1 | (2.15, 6.07) | 81 x 48 x 81 | furniture |
| `smith_tongs` | shop | 8 | hung on the tool bench's rail (6) and the forge's edge (2) | 8 x 51 x 4 | counter-top |
| `hand_hammer` | shop | 3 | one on the anvil's block, two on the tool bench | 13 x 36 x 4 | counter-top |
| `sledge_hammer` | shop | 2 | leaning on the anvil's block; one on the wall by the forge | 18 x 91 x 7 | furniture |
| `leg_vise` | shop | 1 | (6.45, 5.1), facing 270 | 46 x 52 x 104 | furniture |
| `swage_block` | shop | 1 | (4.6, 4.7) | 38 x 38 x 10 | counter-top |
| `cone_mandrel` | shop | 1 | (5.2, 3.6) | 25 x 25 x 102 | furniture |
| `post_drill` | shop | 1 | (6.88, 3.65), facing 270 | 45 x 60 x 122 | furniture |
| `drill_steel` | shop | 24 | in two bundles in the rack on the west wall by the shed door: blunt on the left, sharp on the right | 3 x 91 x 3 | furniture |
| `forge_fire_tools` | shop | 1 | leaning at the forge's right front corner | 12 x 61 x 8 | furniture |
| `coal_heap` | shop | 3 | on the forge's right side; two in the store's bin | 90 x 80 x 35 | furniture |
| `shoeing_box` | shoeing_shed | 1 | (-1.25, 2.6) | 46 x 25 x 25 | counter-top |
| `hoof_stand` | shoeing_shed | 1 | (-2.9, 3.3) | 41 x 41 x 43 | counter-top |
| `horseshoe` | shoeing_shed | 40 | in rows on nails on the shed's wall by size, a dozen loose in a keg, a heap of old ones in the corner | 12 x 15 x 1 | hand-held |
| `wagon_tyre` | yard | 5 | (8.2, 10.9) | 122 x 5 x 122 | furniture |
| `tyre_bender` | yard | 1 | (8.6, 8.9) | 75 x 45 x 107 | furniture |
| `traveler` | yard | 1 | hung on the bender's post | 20 x 33 x 3 | counter-top |
| `grindstone` | yard | 1 | (8.4, 3.6), facing 90 | 107 x 61 x 100 | furniture |
