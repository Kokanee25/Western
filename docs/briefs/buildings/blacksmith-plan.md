# The smithy (Blacksmith & Farrier, lot 15): the building plan (#2188)

Written by `tools/props/building_plan.py blacksmith` from `tools/props/building_plans/blacksmith.json`: edit the JSON and re-run, never this file. Its ChatGPT package: [`blacksmith-chatgpt.md`](blacksmith-chatgpt.md).

## The building

- **Keeper:** the blacksmith (people.json `blacksmith`: Eben Stroud; the name and sheet are proposed, #1438)
- **Trade:** horses shod, tyres set, the mine's drills drawn and tempered (sixty a day), hinges, latches and the town's mending; at work 5 to 12 and 13 to 18, Sundays the fire banked and the doors open
- **Grade:** rough (raw board and batten, never painted; an earth floor in the shop, planks in the office and his room)
- **Built / now:** 1876, by the smith before him (people.json, proposed: he bought it in 1880) / 1882
- **Lot:** lot 15, `blacksmith` in config/valley.json: x -96.8 to -72.0 (24.8 m of frontage), 16 m deep, facing north; the walk at 0.3 m; the assay office's yard to the west, the wagon-wide lane and the wagonwright to the east
- **Size:** 7.32 m wide by 12.19 m deep, one storey, open to the rafters over the shop [valley] [pb1] [ph1889] [holmstrom] [ihlseng1892] [andre1878] [sanborn_silverton] [sanborn_leadville] [sanborn_georgetown] [habs_bennett] [habs_silverton] [traeger] [pb3] [pb4]
- **Three layouts, Sean picks one** (experiments/building_lab/blacksmith/, its README and sheet/): this plan's places are layout A's. The set list and the package don't depend on the pick.
- Why 24 ft by 40 ft: a country shop's plan sent in to The Blacksmith and Wheelwright is 24 x 44 ft with 9 ft walls [pb1]; the forge, the bellows beside it and an aisle need about 5 m across; six feet from the fire to the anvil [holmstrom] and room to turn a bar of iron need the depth; 40 ft leaves 3.8 m to the rear lane for the coal wagon.
- **The mine's drills:** a smith alone sharpens about forty bits an hour [ihlseng1892] and with a striker about thirty hand drills [andre1878], so sixty a day is some two hours' work, not a day's: it is what he starts on at five.
- **Not found in any source read:** a bellows' length in a catalogue, the slack tub's size, the anvil's height in inches, a rack for drill steel, the exact words of an 1880s smith's sign in Colorado. Each is marked where it's used. The books and catalogues were read from archive.org's scanned text, without the engravings: fractions there are uncertain.
- **Built in code with the building, not props:** the forge and its stack, the hood, the shoeing stocks, the tyre platform, the bar-iron and drill-steel racks, the coal bin: big timber, stone and straight bars, which the builder makes as members that carry load.
- **The size against real Colorado smithies:** the ones measured on the Sanborn maps are mostly 20 to 28 ft across and 30 to 45 ft deep, one storey, shingled, often with a room or ell behind [sanborn_silverton] [sanborn_leadville]. A (24 x 40 ft with his room behind) sits in the middle of them; B's 30 ft is at the wide end; C's log shop is near an army one of 1880, 22 x 16 ft [habs_bennett]. A side lean-to is drawn at Georgetown [sanborn_georgetown], narrower than ours: a shed wide enough for a horse in the stocks is our own.
- **The front:** a plain board-and-batten gable with one wide door off the middle and a window beside it is Traeger's, built 1880 [traeger]; its louvred vent high in the gable is worth taking for the smoke. A false front lettered 'Blacksmithing' stands in Silverton, its date unknown [habs_silverton].
- **Dark, with the light at the bench and the doors:** smiths complained of 'the lack of light' [pb1, p. 75], yet judged a heat in the shade [pb3] or 'some other handy dark corner' [pb4, p. 203]. So the windows light the bench, and the forge stands in shadow.
- **Not found about the building:** a fire map's note of an earth floor, a measured 1880s town smithy in Colorado, an army standard plan, any word of the lamps a smith worked by (the lanterns are our own guess), or a source for an earth floor at the forge with planks under the horse.

**Canon** (fixed): V3: the blacksmith's is on Main Street's south side between the assay office and the wagonwright (valley-plan §3). Lot 15's walk (config/valley.json): 'The forge floor is earth: his walk a plank step for the office, a short ramp at the big doors to lead a horse in; a lean-to roof over the shoeing floor.'

**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no fact): Everything about the man himself (people.json, Person OK pending #1438): his name, his room behind the forge wall, that he can't read, the horse nobody fetched. The plan uses them only as dressing and in quirks marked so; drop them if Sean changes him.

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| walk | walk | 4.05, -2.44, 7.5, 0 | 3.45 x 2.44 | the plank step before the office only (the lot's walk, 0.3 m); the rest of the front is open ground and a short earth ramp to the big doors, so a horse is led straight in |
| shop | ground | 0.1, 0.1, 7.2, 8.18 | 7.10 x 8.08 | the forge shop, an earth floor, open to the rafters: the forge against the back wall, the bellows beside it, the anvil a turn and a step from the fire, the vise bench under the east window; the pair of big doors to the street, a pair to the shoeing shed, a door to the tyre yard. **Built with the building in code, not props:** the forge itself (hearth 1.22 x 1.22 m and 0.71 high, its iron hood and rubble stack: PB I pp. 33-41), so it breaks stone by stone and holds a real fire; the drill-steel rack on the west wall; the wall pins and rows of nails. |
| shoeing_shed | ground | -4.1, 0.3, 0, 7.3 | 4.10 x 7.00 | the shoeing shed: a lean-to open to the west and the street, earth floor, where the horses stand; a kicker goes in the stocks. **Built in code:** the shed and the stocks (four posts four feet in the ground and eight above it, 2 1/2 ft apart, plates over them, a belly-band on a roller: The Practical Horseshoer pp. 85-86), because they hold a horse up; two wall rings |
| office | ground | 4.5, 0.1, 7.2, 3.05 | 2.70 x 2.95 | the plank office off the walk: where a customer sits, reads him his bills and writes in the day book |
| his_room | ground | 0.1, 8.28, 4.25, 12.09 | 4.15 x 3.81 | (proposed, people.json) his room behind the forge wall: a bed with its head by the warm stack, a chest, a table; no stove, the forge's stack heats it |
| store | ground | 4.35, 8.28, 7.2, 12.09 | 2.85 x 3.81 | the coal and the bar iron, in off the rear lane. **Built in code:** the coal bin's boards and the bar rack (pins in the wall's studs: PB I p. 74) with its bars, straight members |
| yard | ground | 7.4, 0, 14.7, 12.2 | 7.30 x 12.20 | the tyre yard on the lane, across it from the wagonwright: a plank platform with a rod up its middle to set a tyre on (PB IV pp. 71-73; **built in code**), the bender, the old iron, the grindstone by the gate |

**Use (the material layers' numbers, as saloon B's §3):**

| Room | traffic | smoking | damp | clean | Why |
| --- | --- | --- | --- | --- | --- |
| shop | 0.9 | 0.9 | 0.2 | 0.1 | coal smoke all day, scale and ash underfoot, water by the tub |
| shoeing_shed | 0.9 | 0.3 | 0.3 | 0.1 | horses |
| office | 0.3 | 0.4 | 0.1 | 0.4 | black hand marks at the latch and the desk's edge |
| his_room | 0.2 | 0.4 | 0.1 | 0.6 | one man, tidy as a soldier; soot comes through the boards |
| store | 0.4 | 0.2 | 0.3 | 0.0 | coal dust |
| yard | 0.6 | 0.1 | 0.4 | 0.1 | wagons in off the lane, mud where tyres are shrunk |

## The set list, room by room

Sizes in cm (width x depth x height). Place: building metres (x, z) from the front-left corner, z into the building; facing in degrees as the specs' (0 = its front to +z). Kit: what exists in `assets/props/kit/` (PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.

### walk

the plank step before the office only (the lot's walk, 0.3 m); the rest of the front is open ground and a short earth ramp to the big doors, so a horse is led straight in

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

### shop

the forge shop, an earth floor, open to the rafters: the forge against the back wall, the bellows beside it, the anvil a turn and a step from the fire, the vise bench under the east window; the pair of big doors to the street, a pair to the shoeing shed, a door to the tyre yard. **Built with the building in code, not props:** the forge itself (hearth 1.22 x 1.22 m and 0.71 high, its iron hood and rubble stack: PB I pp. 33-41), so it breaks stone by stone and holds a real fire; the drill-steel rack on the west wall; the wall pins and rows of nails.

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bellows | the forge's lungs: a great double bellows hung on its own frame, pumped by a pole overhead; it moves when he or the boy pumps | 183 x 91 x 150 | three pine planks a taper long, two hinged ribs between them, brown leather nailed round the edges with broad-headed nails, an iron nozzle; a hickory pole on a rocking bearing; a frame of rough 4 x 4s; bare wood, oiled leather | six years by a fire: the leather cracked and scorched near the nozzle, one patch of newer leather sewn over a split on the side you see, the pole's end polished by hands | 1 | (4.8, 7.66), facing 0 | **new** (`smith_bellows`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [pb1] [om1861] [ncha_bellows] |
| anvil | the anvil: where every blow in the building lands, a turn and a step from the fire | 63 x 30 x 76 | a wrought anvil of about 200 lb with a steel face, table and horn, on a squared timber block sunk in the earth, held by two iron straps; iron and steel; bare timber | the face bright as a coin, the edges a little chipped, the sides brown-black; hammer scale all round the block's top, the block's corners bruised | 1 | (3.2, 5.73), facing 0 | **new** (`anvil_on_block`) | solid (one rigid piece) | [eagle1885] [pb1] [holmstrom] [ringling_anvil] |
| tub | the water he quenches in, between the fire and the anvil | 60 x 60 x 50 | half an oak barrel, three iron hoops, water; oak gone black, rusty hoops | rim charred in bites where hot iron leaned, a rust-and-scale tide line, black water | 1 | (2.15, 7.12) | **new** (`slack_tub`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [pb1] |
| tool_bench | his tongs and hammers to hand by the anvil: tongs hung on the iron rail round its top | 81 x 48 x 81 | a low pine box bench on four legs, an iron rail round the top on short stands; bare pine, black iron | black with coal smoke and handling, scale and ash in every corner; the rail worn bright where the tongs slide | 1 | (2.15, 6.07) | **new** (`smith_tool_bench`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [pb1] |
| tongs | tongs for each size of iron: eight pairs, no two jaws alike | 8 x 51 x 4 | forged iron, riveted; black iron, the reins worn brighter | reins polished by hands, jaws scaled and grey | 8 | hung on the tool bench's rail (6) and the forge's edge (2) | **new** (`smith_tongs`) | solid (one rigid piece) | [dc1888] [pb1] |
| hammer | his hammer: his hand is in the handle's shape | 13 x 36 x 4 | a cross-peen head of about 2 1/4 lb, a hickory handle; steel, bare hickory | the face mushroomed a little, the handle dark and waisted where he holds it | 3 | one on the anvil's block, two on the tool bench | **new** (`hand_hammer`) | solid (one rigid piece) | [pb1] |
| sledge | the striker's sledge, with nobody to swing it: he wants a striker | 18 x 91 x 7 | a 12 lb double-faced head, a hickory handle; steel, bare hickory | faces bruised; his touchmark, a struck S, on the cheek | 2 | leaning on the anvil's block; one on the wall by the forge | **new** (`sledge_hammer`) | solid (one rigid piece) | [pb1] |
| bench | the vise bench under the east window | 240 x 85 x 96 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.85, 5.1), facing 270 | in the kit (`workbench`, in_game; undertaker) | 11 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| vise | the post vise at the bench's middle, its leg down to a stone: files, bends and twists | 46 x 52 x 104 | wrought iron, a leg to the floor, a screw and a sliding handle; black iron | the jaws' faces bright, the screw greased and full of filings | 1 | (6.45, 5.1), facing 270 | **new** (`leg_vise`) | solid (one rigid piece) | [coombs1882] [tredway1895] [ford_vise] |
| swage | the block he shapes iron in: grooves round its edges, holes through it | 38 x 38 x 10 | cast iron; dull black iron | rust in the holes, the used grooves bright | 1 | (4.6, 4.7) | **new** (`swage_block`) | solid (one rigid piece) | [coombs1882] [tredway1895] |
| cone | the cone he trues rings and hoops on | 25 x 25 x 102 | cast iron, hollow, a slot down one side; dull black iron | rings of bright metal where hoops have been driven down | 1 | (5.2, 3.6) | **new** (`cone_mandrel`) | solid (one rigid piece) | [tredway1895] [pb2] |
| drill_press | the hand-cranked drill on its post: a wheel, a crank, a feed screw | 45 x 60 x 122 | cast iron on a plank back, a flywheel, gears and a crank; black paint worn to iron | the crank's handle polished, oil runs down the plank, bright curls under it | 1 | (6.88, 3.65), facing 270 | **new** (`post_drill`) | solid (one rigid piece) | [coombs1882] [boynton1885] |
| drills | the mine's hand steels: sixty a day to draw and temper, paid for fifty | 3 x 91 x 3 | 7/8 in octagon steel, a flared curved bit at one end, the other struck; dull steel, the bit straw and blue | heads mushroomed by sledges, bits either blunt and rounded (in) or bright and tempered (out) | 24 | in two bundles in the rack on the west wall by the shed door: blunt on the left, sharp on the right | **new** (`drill_steel`) | solid (one rigid piece) | [ihlseng1892] [andre1878] |
| fire_tools | the fire's own shovel, poker and rake, on the forge's front | 12 x 61 x 8 | forged iron; black iron | the ends burnt thin | 1 | leaning at the forge's right front corner | **new** (`forge_fire_tools`) | solid (one rigid piece) | [om1861] |
| coal_heap | smithing coal on the hearth's side and in the store: soft, black, fine | 90 x 80 x 35 | soft coal, fist to pea size; dull black with a few bright faces | dust drifting out from its foot | 3 | on the forge's right side; two in the store's bin | **new** (`coal_heap`) | solid (one rigid piece) | [strahorn1881] [pb1] |
| nails | horseshoe nails and odd bolts | 34 x 34 x 40 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (5.6, 4.4) | in the kit (`nail_keg`, kit only; line_shack, store, undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [dc1888] |
| lantern | a lantern on a nail by the big doors, for the last job of a winter day | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the front wall between the big doors and the office, 1.8 m up | in the kit (`iron_lantern`, in_game; undertaker) | as its kit file says (shatters) |  |
| rags | oil rags by the vise | 40 x 30 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the vise bench | in the kit (`rags`, in_game; undertaker) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| oil | for the drill and the axles | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the vise bench | in the kit (`oil_can`, kit only; store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| pail | carries water to the tub | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.5, 7.6) | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| broom | never used enough | 32 x 40 x 144 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | against the back partition by his room's door | in the kit (`broom`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| mending | the crate of the town's things to mend (the Tuesday quirk): a hinge, a pump handle, a stove door | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.6, 1) | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *bellows:* Bellows were sold by width: 'best 36-inch bellows' (PB I p. 74), 95-100 lb (Huntington Hopkins 1884 p. 26). Length isn't in any catalogue read: a museum's is 37.6 in wide and 80 long, so 72 in is inferred. The frame's height is inferred from the nozzle entering the forge at its hearth (28 in high). The top and bottom planks must be separate members hinged at the nozzle end, so the game can pump it.

- *anvil:* Eagle Anvils 1885: 200 lb, face 15 in and a fraction x 4, horn 9 (the fractions are lost in the scan's text). The block no bigger than the anvil's foot (PB I pp. 114-115, 121), so not a wide stump. Height: the face at his knuckles (Holmstrom c. 1900, late), 76 cm inferred.

- *tub:* PB I p. 35: a round tub at the forge's corner; p. 65 'the old tub so common in country shops'. No size is printed: half of a standard barrel is inferred. It holds water (`holds`, as the kit's pails) and leaks where holed.

- *tool_bench:* PB I p. 78 describes a tool bench of 32 x 32 x 19 in on legs with an iron rail round it; which side is the 19 isn't clear in the scan's text: taken as 32 long, 19 deep, 32 high.

- *tongs:* 18 to 24 in long (Dunham Carrigan 1888 p. 493): 20 in the middle one.

- *hammer:* PB I pp. 137-139: a hand hammer of about 2 1/4 lb. Head and handle sizes inferred from the weight.

- *sledge:* PB I pp. 137-139: sledges of 8, 12 and 16 lb, the 12 for general use. The struck S is his mark (people.json, proposed).

- *vise:* A museum's is 41 in high and 20 1/2 wide (1840-65); a 100 lb vise has 6 in jaws (Tredway 1895, late; Coombs 1882 lists 35 to 200 lb). Depth inferred.

- *swage:* 4 x 15 x 15 in, 165 lb (Tredway 1895, late); Coombs 1882 sells them to 300 lb. It often lay on the floor (PB II p. 219): so does this one, no stand.

- *cone:* 40 in high, 10 in base, 90 lb, 1 in top (Tredway 1895 p. 66: late; PB II p. 219 has a squat one).

- *drill_press:* A drill press at $45 in Coombs 1882 p. 124; Boynton's upright (patents 1872-73) 42 to 54 in long. Width and depth inferred from a 2 x 2 ft space (PB I p. 33).

- *drills:* Hand sets 18, 22, 27, 36 and 40 in long (André 1878 pp. 22-23); bought in 14 ft bars and cut to 30 and 36 in (Ihlseng 1892 p. 322, Golden, Colorado). 1 in steel and under for single hand. A bit is flared and curved, wider than its shank.

- *fire_tools:* The army's field forge carries a fire shovel, a poker and a split broom (Ordnance Manual 1861 p. 340). No sizes printed: 24 in inferred from the hearth's 48.

- *coal_heap:* Crested Butte's coal was 'greatly prized for use in forges' (Strahorn 1881, about p. 21), and soft coal was the usual fuel (PB I p. 63). A heap's size is inferred from the bin.

### shoeing_shed

the shoeing shed: a lean-to open to the west and the street, earth floor, where the horses stand; a kicker goes in the stocks. **Built in code:** the shed and the stocks (four posts four feet in the ground and eight above it, 2 1/2 ft apart, plates over them, a belly-band on a roller: The Practical Horseshoer pp. 85-86), because they hold a horse up; two wall rings

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| shoeing_box | his box, dragged from horse to horse by its bail: knife, rasp, pincers, nails | 46 x 25 x 25 | pine boards, a sloping front, an iron bail; bare pine | the bottom worn by the ground, hoof parings in it, the bail's middle bright | 1 | (-1.25, 2.6) | **new** (`shoeing_box`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [ph1889] |
| hoof_stand | the post a horse's foot rests on while he clinches | 41 x 41 x 43 | a 3 x 3 post on a round oak base, its top rounded; bare oak | the top dished and polished | 1 | (-2.9, 3.3) | **new** (`hoof_stand`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [ph1889] |
| shoes | new shoes hung in rows on the wall, the old ones in a heap: the shop's sign without a word | 12 x 15 x 1 | wrought iron, eight nail holes in two creased grooves; black (new), red with rust (old) | new: scaled black from the works; old: thinned at the toe, two nails still in | 40 | in rows on nails on the shed's wall by size, a dozen loose in a keg, a heap of old ones in the corner | **new** (`horseshoe`) | solid (one rigid piece) | [hh1884] [dc1888] |
| shoe_keg | shoes by the hundredweight | 34 x 34 x 40 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | (-0.4, 1.2) | in the kit (`nail_keg`, kit only; line_shack, store, undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [dc1888] |
| bridle | halters and a bridle for the horses waiting | 30 x 3 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the shed's wall pegs | in the kit (`bridle`, in_game; line_shack) | 1 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| droppings | a horse was here an hour ago | 28 x 24 x 7 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (-3, 5.2) | in the kit (`horse_droppings`, in_game; placed nowhere yet) | 1 members, dung (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| stool | his low seat for nailing up | 38 x 38 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | under the shoe rows; cut down (PropKit.fit) | in the kit (`bar_stool`, in_game; store) | 3 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| horse | the horse in for shoes, tied at the wall ring (the street's hitching and horse code); and the one nobody fetched (a quirk) | ? | the kit's | the kit's (the building's wear layers age it) | 1 | (-2.1, 4.9), facing 0 | the game's part (`Horse`) | as the part does |  |

- *shoeing_box:* The Practical Horseshoer p. 48: 18 in long, 10 wide, 10 high at the back and 6 at the front, an iron bail over it. The rasp in it 12 in (Ordnance Manual 1861 p. 340).

- *hoof_stand:* The Practical Horseshoer p. 55: a 3 x 3 in post 17 in high on a 16 in round oak base.

- *shoes:* Bought by the keg, Nos. 1 to 8, about 5 to 8 1/2 in long and 4 1/8 to 6 3/4 wide (Huntington Hopkins 1884 p. 47; the fractions read from a scan's text): a No. 2, a fore shoe of 20 oz.

### office

the plank office off the walk: where a customer sits, reads him his bills and writes in the day book

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| desk | his desk: he keeps it for show and for the drawer that locks | 122 x 68 x 85 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.7, 1.7), facing 270 | in the kit (`owner_desk`, kit only; barber, saloon_b, store) | 13 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair | where the customer sits to read him his own bills | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.7, 1.9), facing 90 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| day_book | the day book in other people's hands (he can't write: proposed) | 46 x 30 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`day_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ink | for whoever does the writing | 10 x 20 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`ink_set`, kit only; store) | 1 members, glass (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| prices | what a set of shoes costs | 66 x 50 x 162 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.6, 2.6), facing 90 | in the kit (`price_board`, in_game; undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | his coat and his clean apron | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the office's west wall by the back door, 1.7 m up | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lamp | lit only when someone's reading to him | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`oil_lamp`, in_game; harlan_cabin, line_shack, saloon_b, store) | as its kit file says (shatters) |  |
| shelf | hinges, latches and coffin plates, made ahead | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.95, 2.75), facing 270 | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### his_room

(proposed, people.json) his room behind the forge wall: a bed with its head by the warm stack, a chest, a table; no stove, the forge's stack heats it

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | his bed, its head by the forge's warm stack (proposed, people.json) | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.75, 10.25), facing 0 | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| blankets | two, army | 48 x 37 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the bed | in the kit (`folded_blanket`, kit only; doctor, harlan_cabin, store) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chest | his chest (what's in it is people.json's, proposed) | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.6, 11.2), facing 90 | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| washstand | where he gets the black off, mostly | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.5, 11.8), facing 180 | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| table | he eats here | 140 x 80 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.9, 10.9), facing 0 | in the kit (`table`, kit only; doctor, harlan_cabin, line_shack, railroad_saloon, saloon_b, store, undertaker) | 5 members, dark_trim (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair_2 | one chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.9, 11.6), facing 180 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| cup | coffee boiled on the forge | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the table | in the kit (`tin_cup`, in_game; harlan_cabin, line_shack, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| pot | carried in from the forge's edge | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the table | in the kit (`coffeepot`, kit only; line_shack, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| pegs_2 | his Sunday hat | 98 x 16 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the door, 1.7 m up | in the kit (`hat_pegs`, kit only; barber, doctor) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### store

the coal and the bar iron, in off the rear lane. **Built in code:** the coal bin's boards and the bar rack (pins in the wall's studs: PB I p. 74) with its bars, straight members

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| barrels | charcoal, and old iron worth keeping | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (4.8, 8.8) | in the kit (`barrel`, in_game; placed nowhere yet) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| crates | borax and boxes of bolts | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (5.5, 8.65) | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| rope | for slinging a wheel | 36 x 36 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on a nail by the back door | in the kit (`rope_coil`, kit only; line_shack, store, undertaker) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### yard

the tyre yard on the lane, across it from the wagonwright: a plank platform with a rod up its middle to set a tyre on (PB IV pp. 71-73; **built in code**), the bender, the old iron, the grindstone by the gate

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tyres | iron tyres waiting for their wheels, and old ones for scrap: the shop's trade seen from the lane | 122 x 5 x 122 | a hoop of flat iron, 2 in wide and 1/2 in thick, one weld; rust brown (old), scale black (new) | the tread face bright on the old ones | 5 | (8.2, 10.9) | **new** (`wagon_tyre`) | solid (one rigid piece) | [pb4] [dc1888] |
| bender | three rollers and a crank that curl a straight bar into a tyre | 75 x 45 x 107 | cast iron frame and rollers on a post, a long crank; black iron, a red maker's paint nearly gone | rollers bright, the crank's grip polished | 1 | (8.6, 8.9) | **new** (`tyre_bender`) | solid (one rigid piece) | [dc1888] |
| traveler | the measuring wheel run round a wheel's rim, then inside its tyre | 20 x 33 x 3 | an iron disc on a forked handle, a pointer; black iron | the disc's edge bright, a chalk mark on it | 1 | hung on the bender's post | **new** (`traveler`) | solid (one rigid piece) | [dc1888] [pb4] |
| grindstone | edges for the whole street: axes, chisels, the butcher's knives | 107 x 61 x 100 | a sandstone wheel 24 in across, in a pine frame with a crank and a treadle, a drip can; grey-buff stone, bare pine | the stone worn out of round, the frame rust-streaked under it | 1 | (8.4, 3.6), facing 90 | **new** (`grindstone`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [foster1883] [pb2] |
| wheels | wheels in for tyres (the street's own already lean here: config/valley_street.json) | 151 x 120 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | against the east wall, by the street's own | in the kit (`wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| horses_saw | holds a wheel to be measured | 180 x 50 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (10, 3.2) | in the kit (`saw_horse`, in_game; placed nowhere yet) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| barrel_w | water to shrink a tyre: pour it round fast | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.3, 7) | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |

- *tyres:* A tyre is cut to its wheel with the traveler; the kit's wagon wheel sets this one's size: fit it to assets/props/kit/wagon_wheel.json, never the other way round. 48 in stands in for a hind wheel.

- *bender:* Dunham Carrigan 1888 p. 594: three-roller benders of 102 to 369 lb. No outside sizes printed: inferred from the weight and a man's crank height.

- *traveler:* Dunham Carrigan 1888 lists metal travelers with an index hand; the 8 in wheel is a museum's 'Green River' one, seen in a search result only. A slate pencil's mark is best (PB IV p. 71). The handle's length inferred.

- *grindstone:* Foster 1883 p. 67: frames 42 in outside, 30 inside for a stone of 100-110 lb. Width and height inferred. (PB II p. 255: 30 in stones are typical in shops.)

**In all:** 45 things from the kit, 99 new (21 new kit files: `anvil_on_block`, `coal_heap`, `cone_mandrel`, `drill_steel`, `forge_fire_tools`, `grindstone`, `hand_hammer`, `hoof_stand`, `horseshoe`, `leg_vise`, `post_drill`, `shoeing_box`, `slack_tub`, `sledge_hammer`, `smith_bellows`, `smith_tongs`, `smith_tool_bench`, `swage_block`, `traveler`, `tyre_bender`, `wagon_tyre`), 1 of the game's parts.

## The light, room by room (what the plan gives the shared rig)

| Room | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |
| --- | --- | --- |
| walk | none | none |
| shop | east 5.1, 1.2 x 0.9, sill 1.15; west 6.6, 1.2 x 0.9, sill 1.15 | iron_lantern front 3.95, h 1.8, 0.9/6 m, shadows, 17-18 h |
| shoeing_shed | none | iron_lantern west 1.2, h 1.9, 0.7/5 m, 17-18 h |
| office | front 6.45, 0.9 x 1.2, sill 0.95; east 1.6, 0.75 x 0.9, sill 1.2 | none |
| his_room | back 2.1, 0.75 x 0.9, sill 1.2; west 9.93, 0.75 x 0.9, sill 1.2 | reflector_lamp west 11, h 1.6, 0.7/4.5 m, 18-20 h |
| store | none | none |
| yard | none | none |

### The light here (the shared rig, #2132; every light has a source you can point at)

**The forge is the shop's lamp.** One warm light (about 1,600 K at a working heat, the colour of the coals, not of a lamp) at the fire, 0.8 m up, under the hood: the hood keeps it off the rafters, so it falls on his front, the anvil, the tub's water and the floor between, and throws his shadow at the big doors. It is the room's **one shadowed light by day and night**. Energy follows the bellows: low at rest, up over about a second on each stroke, down over three. Reach about 7 m. When fire is in the valley (#1129) this light belongs to that fire and goes out with it.

**Day:** the big doors are the key, a cool sheet of north sky (the front faces north, so no sun comes in by them) reaching to the anvil; the pair to the shed a second; the bench's east window gives the morning sun on the vise, the west one the late sun through the forge's smoke. The far corners stay dark: soot-black boards, no fill beyond the rig's own. A bright fire deep in a dark shop is what the street sees.

**Dusk (17 to 18):** the lantern on its nail by the doors and one in the shed. He stops at 18.

**Night:** the fire banked under ash: a dull red a hand across, energy about a tenth, no flicker, seen through the gaps of the shut doors. His window on the lane lit 18 to 20 (he's in bed by eight), the reflector lamp on the west wall; then nothing but the red.

**Sundays:** the fire banked all day; the big doors open; the light is the sky's.

**Sparks and scale** at the anvil light nothing: drawn, not lights. The hot iron glows by its own material (orange to dull red as it cools), not a light either.

**Smoke:** thin haze under the rafters while he works, and out of the stack; the soot on the boards over the forge is the building's wear (the lamps' soot path), blackest over the hood.

**Count:** four lamps and the fire; one shadowed (the fire; the lantern by the doors takes the shadow only when the fire is banked), under the rig's cap of two.

## Quirks: small faults and habits (#2048; PROPOSED, for Sean to pick)

Each is systemic (a thing in the world with a rule, never a one-off script), proposed from the building's age, grade and keeper. Any line in one is said through `Speech.say` with its `needs` and its tier (#2056); none is written into the town's lines until Sean picks it.

1. **Tuesday** (shop). Whatever you bring him will be ready Tuesday. A crate by the big doors holds the town's broken things, each with a chalk mark: a pump handle, a stove door, a hinge off the saloon.
   - *Who it bothers:* the smith, and everyone who's waiting (Main Street's rail-post line: 'He said Tuesday a month of Tuesdays', #2154)
   - *When someone meets it:* look in the crate and see whose things are still there; work for him an hour and one thing goes home, mended, to where it belongs (#2036)
   - *Lines:* "Tuesday." / "It is Tuesday."
   - *Fixed?* a piece at a time, when someone helps; the crate never quite empties
2. **Sixty strokes** (shop). He keeps the mine's drills by chalk strokes on the big door's inside: sixty a day. Under them, in another hand, the mine's own count: fifty.
   - *Who it bothers:* the smith; the mine's man who fetches the drills
   - *When someone meets it:* count the strokes, count the drills in the rack, and tell him which is right: it is his
   - *Lines:* "Count 'em yourself. I'll wait."
   - *Fixed?* when someone counts them in front of the mine's man
3. **The bellows' bad breath** (shop). The bellows have a split in the leather, patched with a boot tongue. Every second stroke they wheeze like an old man, and the fire dips with it. You can hear it from the street.
   - *Who it bothers:* the smith; the boy who pumps
   - *When someone meets it:* the wheeze says he's working before you see him; pump it yourself and the fire follows your hand; hold the patch and it stops
   - *Lines:* "Don't stop. She only quits when you do."
   - *Fixed?* when a new hide comes up on the freight; the patch is on his list for Tuesday
4. **The door of brands** (office). Every branding iron he makes is tried once, hot, on the inside of the office door. The door is a book of every outfit for forty miles.
   - *Who it bothers:* any rider with a horse; the sheriff
   - *When someone meets it:* match a horse's brand to the door and know whose it is; the newest one is still black and smells
   - *Lines:* "Newest one's by the latch. Don't lean on it."
   - *Fixed?* never; he starts on the wall when the door's full
5. **Black hands** (office). Hand him a paper and he shows you his palms and hands it back: 'Read it out, I'll dirty it.' He does it on Sundays too, washed. (Rests on people.json's proposed fact that he can't read.)
   - *Who it bothers:* anyone with a bill, a letter, an order
   - *When someone meets it:* read it to him straight, or don't: he acts on what you say it said
   - *Lines:* "Read it out. My hands are black."
   - *Fixed?* never spoken of; he'd rather lose the money
6. **The horse nobody fetched** (shoeing_shed). A bay, shod and paid for in the spring, never collected. It stands at the shed's end eating his hay. He won't name it, and calls it 'that'.
   - *Who it bothers:* the smith; a passing buyer; the player
   - *When someone meets it:* he adds its keep to a bill in chalk with nobody's name on it; take it out for him now and then and he'll say what he thinks happened to its rider
   - *Lines:* "Whose? If I knew whose, he'd owe me for hay."
   - *Fixed?* when its owner, or someone who says so, turns up

## Sources

- **[valley]** config/valley.json's lot 15 and docs/briefs/valley-plan.md (2026-11). the lot, its walk, its order on the south side <docs/briefs/valley-plan.md>
- **[pb1]** M. T. Richardson (ed.), Practical Blacksmithing, vol. I (1889). letters from working smiths: brick forges pp. 33-48, benches and tool racks pp. 33-35, 76-78, bellows pp. 61-62, 74, 89, a country shop's plan pp. 72-74, anvil blocks pp. 114-121, hammers pp. 137-139 <https://archive.org/details/practicalblacks03richgoog>
- **[pb2]** Practical Blacksmithing, vol. II (1889-91). swage block and cone p. 219, grindstones p. 255 <https://archive.org/details/practicalblacks00richgoog>
- **[pb4]** Practical Blacksmithing, vol. IV (1891). tyres: heating on the forge p. 53, a tyre hearth p. 54, setting on a platform pp. 71-73, tyre hooks pp. 93-94 <https://archive.org/details/practicalblacks02richgoog>
- **[ph1889]** M. T. Richardson (ed.), The Practical Horseshoer (1889). shoeing boxes pp. 48-51, foot stands pp. 55-56, slings and stocks pp. 78-86 <https://archive.org/details/practicalhorsesh00rich>
- **[hh1884]** Huntington, Hopkins & Co., Catalogue of Hardware (San Francisco) (1884). bellows p. 26, horseshoes by number p. 47, bar iron, coal in sacks <https://archive.org/details/HuntingtonHopkinsCatalogOfHardware1884>
- **[dc1888]** Dunham, Carrigan & Co., hardware catalogue (San Francisco) (1888). tongs p. 493, bellows p. 586, tyre upsetters p. 593, tyre benders p. 594, travelers, horseshoes and nails <https://archive.org/details/duncarri1888unse>
- **[coombs1882]** Coombs & Co., iron, steel and blacksmiths' tools catalogue (Fort Wayne) (1882). vises p. 77, swage blocks pp. 78-79, tyre shrinkers p. 102, a drill press p. 124 <https://archive.org/details/coombscoironstee00coom>
- **[foster1883]** Thomas Foster & Sons, wholesale hardware catalogue (Utica) (1883). tuyere irons p. 32, grindstone frames p. 67 <https://archive.org/details/ThomasFosterSonsWholesaleHardwareIllusCatalog1883>
- **[eagle1885]** Patent Eagle Anvils (Mark Fisher's patent), a dealer's catalogue pages (1885). anvil weights and faces p. 329 <https://archive.org/details/PatentEagleAnvils1885>
- **[boynton1885]** Boynton upright drills (1885 (patents 1872-73)). hand-cranked drills 42 to 54 in long, 95 to 160 lb <https://archive.org/details/BoyntonUprightDrills1885>
- **[om1861]** US Army, The Ordnance Manual (1861). the field forge's bellows, piece by piece; smith's and farrier's tools p. 340 <https://archive.org/details/cu31924031187887>
- **[andre1878]** George G. André, Rock Blasting (1878). hand drills: lengths pp. 22-23, sharpening and tempering pp. 7-12 <https://archive.org/details/rockblastingapr00andrgoog>
- **[ihlseng1892]** M. C. Ihlseng, A Manual of Mining (Golden, Colorado) (1892). the mine smithy p. 317, drill steel and its sharpening pp. 314-324 (ten years late) <https://archive.org/details/amanualminingba00minegoog>
- **[strahorn1881]** R. E. Strahorn, Gunnison and San Juan (1881). Crested Butte's coal 'greatly prized for use in forges', about p. 21 <https://archive.org/details/gunnisonsanjuanl00strarich>
- **[tredway1895]** Tredway hardware catalogue (1895). cones p. 66, swage blocks p. 68, vises p. 71 (thirteen years late: a fallback) <https://archive.org/details/TredwayHardware1895Catalogue>
- **[holmstrom]** J. G. Holmstrom, Modern Blacksmithing (c. 1900). the floor p. 31, the anvil's height and its place from the fire pp. 33-34 (late: a fallback) <https://archive.org/details/modernblacksmith03holm>
- **[ringling_anvil]** Anvil, Peter Wright, The Ringling (read from a search result only) (19th century). 99 lb: 9 1/2 in high, 21 1/4 long, 8 3/8 wide <https://emuseum.ringling.org/objects/29844/anvil>
- **[ford_vise]** Leg vise, The Henry Ford (read from a search result only) (1840-65). 41 in high, 20 1/2 wide <https://www.thehenryford.org/collections/explore/artifact/115260>
- **[ncha_bellows]** Blacksmith's bellows, Lincoln County Historical Association (read from a search result only) (undated). 37.6 in wide, 80 long <https://hub.catalogit.app/lincoln-county-historical-association/folder/entry/fd1f02c0-3893-11ee-a818-6179d0f46a18>
- **[sanborn_silverton]** Sanborn fire maps of Silverton, Colorado: October 1883 (sheet 1) and August 1886 (sheets 1-2) (1883, 1886). seven Green Street smithies, all one storey with shingle roofs, scaled off the maps' bar to about a foot: 20 x 34, 25 x 35 and 21 x 42 ft (this one with a 13 ft back room behind a partition) in 1883; 23 x 34 ft with a frame room attached behind in 1886 <https://www.loc.gov/item/sanborn01076_001/>
- **[sanborn_leadville]** Sanborn fire map of Leadville, Colorado, September 1883 (sheets 2-3) (1883). smithies of 22 x 38, 26 x 58 (with a wagon shop) and 29 x 37 ft, scaled off the map <https://www.loc.gov/item/sanborn01031_001/>
- **[sanborn_georgetown]** Sanborn fire map of Georgetown, Colorado, July 1886 (sheet 1) (1886). 615 Brownell: 21 x 66 ft with a wagon shop behind a partition, two brick squares by the side wall (read here as forges) and a side lean-to 6 1/2 x 23 ft <https://www.loc.gov/item/sanborn01003_001/>
- **[habs_bennett]** HABS SD-8, Fort Bennett, the blacksmith shop, built 1880: measured drawing and photographs (1880 (drawn later)). a log smithy 22 x 16 ft, dirt floor, double doors 6 ft wide by 6 ft 8 in with a window close beside them, a sheet-metal forge hood, horseshoes hung on the tie beam <https://www.loc.gov/item/sd0001/>
- **[habs_silverton]** HABS CO-53-T, blacksmith shop, Blair Street, Silverton, Colorado: photograph of 1971 (building's date not given). a false front lettered 'Blacksmithing' on a log shop, a braced plank door <https://www.loc.gov/item/co0063/>
- **[traeger]** Traeger's blacksmith shop, Porterville, California: photograph of 1890 (built 1880). a plain board-and-batten gable, a louvred vent high in it, one wide door off the middle, a plank apron before it, a tall sash window beside the door, no sign <https://archive.org/details/cvicl_002974>
- **[pb3]** Practical Blacksmithing, vol. III (M. T. Richardson, ed.) (1890). a shop 'well lighted by windows', the steel heated 'in the shade' (pp. 151-152) <https://archive.org/details/practicalblacksm03richuoft>
