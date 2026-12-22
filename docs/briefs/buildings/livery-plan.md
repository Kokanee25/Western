# The livery and feed stable: the building plan (#2189)

Written by `tools/props/building_plan.py livery` from `tools/props/building_plans/livery.json`: edit the JSON and re-run, never this file. Its ChatGPT package: [`livery-chatgpt.md`](livery-chatgpt.md).

## The building

- **Keeper:** Hiram Yount, 56, ex-Army teamster (docs/story/people.json `liveryman`): his eyes are failing and he knows a horse by touch at dusk; he sleeps in the harness room
- **Trade:** livery, feed and boarding stable: horses and a buggy for hire, a stall for a traveller's horse at a quarter, feed extra; hay and oats sold
- **Grade:** poor and sound: the plainest building on Main Street, everything mended by him
- **Built / now:** about 1879 (proposed); he bought it in the summer of 1880 from a man leaving for Leadville / 1882
- **Lot:** lot 17, `livery` in config/valley.json: world x -34.0 to -7.6 (26.4 m of front), 22 m deep of 38.1 to the rear lane; no walk; its east side on the North-South Street. Building x 0 is the lot's x 8.0 (world -26.0)
- **Size:** 9.754 m wide by 21.946 m deep, one and a hayloft, under a false front [sanborn_georgetown] [sanborn_silverton] [sanborn_lake] [grabill1888] [benton1881] [habs_plaza] [habs_wy29] [harney1870] [waring1877] [barnplans1881]
- Written for **layout A, the drive-through** (recommended); B and C are in `experiments/building_lab/livery/README.md`, and the prop list is the same for all three.
- Why 32 by 72 ft: Colorado's own liveries on the fire-insurance maps run 25 to 39 ft wide and 70 to 99 deep [sanborn_silverton] [sanborn_georgetown]; two rows of 9 ft 6 in stalls (their mangers in them) [waring1877] and a 13 ft passage a wagon and team drive through make 32. The books' 7 or 8 ft passage [harney1870] is for leading horses, not driving rigs.
- The front is the 1888 photograph's: board and batten, one centre doorway, a sash each side, the trade painted across the boards [grabill1888]; and Sean's own picture's (docs/concept/livery-fire-painted.png): two doors swung out, a hay door over them, a shed at the side, a rail corral.
- **Where a man's horse is boarded, fed and saddled.** He rides in at the front doors (or leaves it at the rail) and Hiram takes the reins in the passage under the front lantern (building 4.9, 4.0). The horse is written in the board book by its stall's number. Saddle to the end of the rack in the harness room, bridle to the peg with the number, halter on. Water at the front trough first, then feed [fitz1881]: a four-quart measure of oats from the bin (about 3 to 4 lb, a third of a livery horse's day [stewart]) into the manger, and hay down the chute. He stands in west stall 1, the nearest the office; a hurt, dear or wild horse goes in the box stall beside it. In the morning he's led out, rubbed down, saddled at the same spot and brought to the rail. In the game each of those is a place a man or a horse goes (`use_points` `clerk`, `saddle`, `measure`, `mend`, `fork_w`, `fork_e`), so it happens when nobody watches.
- **How they spook.** The game has the start of it: `Horse.shy(hard, from)`, used by the thunder in `try weather` (#1825). What the stable adds, for gameplay: each horse a nerve of its own (seeded; the mules' high, the hire string's middling, a boarder's unknown); a shot or a close clap inside about 60 m and every stalled horse throws up its head, pulls back on its halter (the block gives, then holds), swings its quarters and kicks: real blows on the stall's planks, which are members. A frightened neighbour raises the next horse's fear, a calm one or a man's hand and voice lowers it. A hard enough scare breaks a halter: a loose horse makes for the light, the nearest open door, so the shut doors Hiram runs for matter. Corral horses go to the rail farthest from the noise and mill. Heard from the street before it's seen. No period page read says what horses did at thunder or a shot; 'apt to be startled ... and throw up their heads' [fitz1881] and the fire chapter in Black Beauty [beauty1877] are what this rests on, the 60 m is a dial.
- **Fire, and how it was guarded against in 1882** (#1129, #2037). The building is the worst risk on the street: seven tons of hay over a board floor. What the time did about it, all of it in this plan: closed lanterns only, lit outside the stable, hung on a hook that slides on a wire behind the stalls and never set down [farmapp1887] [hine1870] [slc1888]; no smoking inside; one stove, in the harness room behind a plank wall, on zinc and sand, its pipe into a brick flue and never bare through the loft or out of a wall [hine1870] [harney1870]; a cask of water and two pails at each pair of doors and two at the loft ladder's head; greasy harness rags in a lidded pail, carried out at night [hine1870]; ashes to a barrel in the yard [joliet1884]; the passage swept; horses in the boxes loose, those in stalls on a halter that slips. Doors at both ends, so there are two ways out. What a player can do about it: every one of these is a thing he can break, empty, knock down or ignore. A lantern shot off its hook over straw is a fire; the same lantern over the swept passage is a puddle that burns out.
- **When it does burn:** the horses first, a blanket or a sack over each one's eyes [beauty1877]: a horse led blind and calmly goes, one dragged by a frightened man doesn't. The buggy and the wagon are run out of the shed. Every horse loose in the street is a fact the town carries on with.
- **Its make-do version** (#2037, the day after it burns): a picket rope between two posts in the corral with the horses that lived, harness on the rail, oats from sacks under a wagon sheet, Hiram's cot under the buckboard, the rates chalked on a board. The same people, the same jobs, the same quarter. It needs only the Corral, `rope_coil`, `feed_sack`, `bedroll`, `buckboard` and the shared tent canvas.
- **Water:** the front trough is there now. No pump or well is on the lot and no size for one was found; Harney's stables have a pump by the feed room. Proposed for the next step: Hiram fills the casks from the trough by pail, so an empty trough is an empty fire cask.
- Lot dressing already in config/valley_street.json (hay bales, feed sacks, the trough) stays the street plan's: the next step moves what the building would stand on.

**Canon** (fixed): Hiram came in the summer of 1880 and bought the livery (people.json). Nine horses, two mules, harness and one buggy for hire; $60 in a coffee tin in the harness room; he owes the bank, and Stroud four shoes. He sleeps on a cot in the harness room with the stove, the lantern and the ledger; his lamp is the last out but the saloon's. Wiley Burdett sleeps in the loft for forty forkfuls a morning, and there is a back ladder; Sarge sleeps there too. A stall's a quarter, feed's extra. At a shot he shuts the barn's doors and stands inside them with a fork; at a fire he has the horses out first, a sack over each one's eyes. Lot 17 has no walk: a dirt yard and barn doors at grade (config/valley.json).

**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no fact): The year it was built, and the numbers of stalls: 14 standing and 3 boxes in layout A (18 with B, 11 with C).

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| street_front | yard | -3, -3.6, 12.75, 0 | 15.75 x 3.60 | the dirt before the doors: no walk, you step down into the mud. The rail, the trough and the bench are the street plan's or the game's already; only what the building adds is here |
| office | ground | 0.1, 0.1, 2.736, 3.498 | 2.64 x 3.40 | where a horse or a rig is hired and a boarder's horse is written down; a window on the street, a door to the passage. No stove: he does his books by the harness room's |
| harness_room | ground | 7.018, 0.1, 9.654, 6.546 | 2.64 x 6.45 | harness and saddles, the only fire in the building, and Hiram's cot: he sleeps with the lantern and the ledger where he hears every horse through one plank wall |
| feed_room | ground | 7.018, 6.866, 9.654, 9.594 | 2.64 x 2.73 | oats, corn and bran behind a shut door: a loose horse in here founders itself. The measure hangs on the bin |
| passage | ground | 2.896, 0.1, 6.858, 21.846 | 3.96 x 21.75 | 13 ft wide and 72 long, doors at both ends: a rig drives in from Main Street and out to the yard. A man's horse is taken here, tied, unsaddled, rubbed down; and saddled again in the morning |
| stalls_west | ground | 0.1, 3.658, 2.896, 21.846 | 2.80 x 18.19 | a box stall by the office for the horse that's hurt, dear or wild; eight standing stalls 5 ft wide; the end box. A boarder's horse goes in standing stall 1, the nearest the office. Mangers, stall sides and plank floors are the building's |
| stalls_east | ground | 6.858, 9.754, 9.654, 21.846 | 2.80 x 12.09 | six standing stalls and the east end box: his hire horses and the two mules |
| loft | upper | 0.1, 0.1, 9.654, 21.846 | 9.55 x 21.75 | the hay: about 7 tons a side aisle if it were stuffed full, 7 in all as drawn, the middle kept clear from the hay door to the back. Chutes over the mangers. Wiley's bed at the back by the ladder down; Sarge's wherever he fell |
| wagon_shed | yard | -4, 9.4, 0, 21.6 | 4.00 x 12.20 | an open lean-to down the west side: the buggy for hire, the buckboard, and wheels waiting for the wagonwright next door but one |
| corral | yard | 10.6, 7, 18.2, 31 | 7.60 x 24.00 | 25 x 79 ft along the North-South Street: the horses not hired by noon, and any the sheriff's or a rider leaves out |

**Use (the material layers' numbers, as saloon B's §3):**

| Room | traffic | smoking | damp | clean | Why |
| --- | --- | --- | --- | --- | --- |
| office | 0.4 | 0.0 | 0.2 | 0.4 | a customer an hour, mud off the yard; he can't see the dust |
| harness_room | 0.5 | 0.2 | 0.3 | 0.5 | a man lives in it; oil and stove soot |
| feed_room | 0.5 | 0.0 | 0.1 | 0.3 | oat dust; swept against rats |
| passage | 1.0 | 0.0 | 0.5 | 0.3 | hooves and wheels all day, dirt floor, gouged posts |
| stalls_west | 0.9 | 0.0 | 0.9 | 0.2 | kicked, chewed and wet |
| stalls_east | 0.9 | 0.0 | 0.9 | 0.2 | as the west row |
| loft | 0.3 | 0.0 | 0.1 | 0.1 | hay dust on every timber |
| wagon_shed | 0.4 | 0.0 | 0.5 | 0.2 | open to the yard, axle grease |

## The set list, room by room

Sizes in cm (width x depth x height). Place: building metres (x, z) from the front-left corner, z into the building; facing in degrees as the specs' (0 = its front to +z). Kit: what exists in `assets/props/kit/` (PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.

### street_front

the dirt before the doors: no walk, you step down into the mud. The rail, the trough and the bench are the street plan's or the game's already; only what the building adds is here

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| rail | where a rider ties before he goes in (RideThere's rail, there now at the lot's x 13.2) | ? | the kit's | the kit's (the building's wear layers age it) | 1 | (5.2, -3.4) | the game's part (`HitchingRail`) | as the part does |  |
| trough | water before feed: every horse in off the road stops here first (there now at the lot's x 17.5) | ? | the kit's | the kit's (the building's wear layers age it) | 1 | (9.5, -2.6) | the game's part (`WaterTrough`) | as the part does | [fitz1881] |
| bench | Sarge and Hiram argue about mules on it; the barber's pipe at dusk | 130 x 26 x 44 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.9, -0.45), facing 180: under the east window, clear of the door's leaf | in the kit (`plank_bench`, in_game; line_shack) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| rope | a coil of picket rope hung by the window, as in the 1888 photograph | 36 x 36 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, -0.1), facing 180: on a nail by the east window | in the kit (`rope_coil`, kit only; line_shack, store, undertaker) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [grabill1888] |
| ash_barrel | the stove's ashes go out here, wet down, never on the manure heap | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.6, -0.6): against the fence, 2 m clear of the boards | in the kit (`barrel`, in_game; placed nowhere yet) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [joliet1884] |

### office

where a horse or a rig is hired and a boarder's horse is written down; a window on the street, a door to the passage. No stove: he does his books by the harness room's

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| desk | the hire book, the board book and his spectacles that don't help | 122 x 68 x 85 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.65, 1.9), facing 90: against the west wall under the window | in the kit (`owner_desk`, kit only; barber, saloon_b, store) | 13 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| desk_chair | his | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.35, 1.9), facing 270 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hire_book | who has which horse, since when, and what's owed; his discharge folded in the back (people.json) | 26 x 36 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.6, 1.75): on the desk | in the kit (`ledger_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| board_book | a man's horse boarded: his name, the stall's number, the feed asked for | 46 x 30 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.6, 2.15): on the desk | in the kit (`day_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ink | for the books | 10 x 20 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.5, 1.55): on the desk | in the kit (`ink_set`, kit only; store) | 1 members, glass (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| rates | the rates: saddle horse, horse and buggy, team and wagon, a stall a quarter, feed extra | 66 x 50 x 162 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.68, 0.8), facing 270: on the partition by the door, read from the passage and the desk | in the kit (`price_board`, in_game; undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [buffalo1887] |
| print | his one picture | 50 x 2 x 39 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.12, 0.7), facing 90: on the west wall | in the kit (`mule_print`, in_game; barber) | 6 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| till | the day's quarters | 22 x 14 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.6, 1.4): in the desk's drawer | in the kit (`till_cash`, kit only; store) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| waiting_bench | a customer waits while his horse is caught | 183 x 36 x 86 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.4, 3.2), facing 0: against the back wall | in the kit (`wall_bench`, kit only; barber, railroad_saloon, saloon_b) | 10 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| office_spittoon | for him, and for the men who wait | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (2.3, 3.1) | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| whips | buggy whips hung by their butts, one goes out with each rig | 60 x 8 x 190 | pine board with turned pegs; four whips, rattan stocks covered in black braided thread, a silk snapper; board oiled dark, whips black | board greasy round the pegs; one whip mended with waxed thread, one snapper gone | 1 | (1.4, 3.4), facing 0: on the back wall over the bench | **new** (`whip_rack`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [harney1870] [luqueer1890] |

- *rates:* The stall at a quarter with feed extra is canon (the livery man's own line). The hire rates are Buffalo, Wyoming's of 1887 (saddle horse $2-3 a day, horse and buggy $3, double rigs $4-7): no Colorado price was found. It needs its own lettering, not the undertaker's list: the import session's text, no new model.

- *whips:* Harney hangs whips 'heavy end down'. A buggy whip's length isn't in a page read: 6 ft is proposed.

### harness_room

harness and saddles, the only fire in the building, and Hiram's cot: he sleeps with the lantern and the ledger where he hears every horse through one plank wall

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| stove | the building's one stove: coffee, harness oil warmed, winter | 120 x 90 x 322 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9, 3.5), facing 270: on a sheet of zinc in a sand box, 60 cm off the walls; its pipe into the brick flue | in the kit (`box_stove`, kit only; barber, church, line_shack, railroad_saloon, saloon_b, undertaker) | 16 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [harney1870] [hine1870] |
| coffeepot | always on | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9, 3.4): on the stove | in the kit (`coffeepot`, kit only; line_shack, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| cot | where the hostler sleeps | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.1, 5.5), facing 0: along the east wall, its head to the back | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| cot_blanket | Army grey | 48 x 37 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.1, 5.2): on the cot | in the kit (`folded_blanket`, kit only; doctor, harlan_cabin, store) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| trunk | what he owns; the coffee tin with $60 behind it (people.json) | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.6, 6.2), facing 0: at the cot's foot against the back wall | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| coffee_tin | the $60 is in one of these | 40 x 30 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.35, 6.3): on the trunk's shelf, behind the others | in the kit (`tin_cans`, in_game; line_shack) | 1 members, tin (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| coats | his coat, a boarder's slicker left behind | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.4, 6.5), facing 180: on the back wall | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| saddles | the hire saddles, and a boarder's on the end nearest the door | 55 x 230 x 88 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.7, 1.5), facing 0: along the passage wall, by the door | in the kit (`saddle_rack`, in_game; line_shack) | 7 members, juniper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [ward1878] |
| harness | a team's harness and a single one, hung to dry after a wet day | 90 x 14 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (9.5, 1), facing 270: on the east wall either side of the window | in the kit (`harness_rack`, in_game; line_shack, undertaker) | 3 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bridles | one a horse, each on its own peg with the stall's number | 30 x 3 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 4 | (7.1, 3.6), facing 90: on the passage wall over the saddles | in the kit (`bridle`, in_game; line_shack) | 1 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bench | he mends here, by the east window, by touch | 130 x 26 x 44 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.3, 2), facing 270: under the east window | in the kit (`plank_bench`, in_game; line_shack) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| oil | neat's-foot oil for the harness | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 2.5): on the bench | in the kit (`oil_can`, kit only; store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| rag_tin | the greasy rags, lidded and carried out at night: they take fire by themselves | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 2.9): by the bench | in the kit (`tin_pail`, kit only; store, undertaker) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [hine1870] |
| his_lantern | filled here by day, lit here, carried out shut | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (7.2, 3.1): on a hook by the door | in the kit (`iron_lantern`, in_game; undertaker) | as its kit file says (shatters) |  |
| harness_horse | a wooden horse to hang and oil a set of harness on | 120 x 55 x 115 | pine A-frame trestle with a padded top rail and iron hooks; bare, oiled black where harness hangs | years of oil and dressing: black and shiny on the rail, dusty at the feet, one foot shimmed | 1 | (8.3, 4.3), facing 90: middle of the floor by the stove | **new** (`harness_horse`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [luqueer1890] |

- *stove:* The pipe goes into an 8 in brick flue up through the loft (Harney's man's room has one 'for protection against fire'), never bare through the hay, a wall or a window: Hine's 1870 agents' book condemns that 'unconditionally'. The flue is the spec's `chimneys`, in the next step. The kit's stove carries its own pipe to 3.2 m: cut to the flue.

### feed_room

oats, corn and bran behind a shut door: a loose horse in here founders itself. The measure hangs on the bin

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| oat_bin | holds the oats; three lids for oats, cracked corn and bran | 180 x 75 x 120 | 1 in pine boards on 2x4 corner posts, sloped hinged lids, the seams lined with zinc; unpainted; zinc strips at the joints; iron strap hinges | lids dished and polished by forearms, rat-gnawed at one low corner and tinned over, oat dust in every seam | 1 | (8.75, 9.15), facing 0: along the back wall | **new** (`oat_bin`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [farmconv1884] [harney1870] |
| measure | four quarts: about 3 to 4 lb of oats, one feed | 22 x 22 x 18 | bent ash hoop, pine bottom, iron rim band; bare, burnished | dark at the rim from hands, a split hoop laced with wire | 2 | (8.3, 9.1): on the bin's lid | **new** (`feed_measure`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [luqueer1890] [stewart] |
| feed_cutter | cuts hay and straw to chaff for the mixed feed: a trough, a long knife on a lever | 125 x 45 x 100 | hardwood trough on four legs, a cast-iron mouth and a curved steel knife on a long lever; red paint worn to grey wood; knife bright at the edge | paint left only in the corners, chaff in the trough, the lever's grip polished | 1 | (7.5, 8.6), facing 90: against the passage wall | **new** (`feed_cutter`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [ames1893] |
| sheller | ear corn in at the top, a crank, a spiked wheel | 60 x 45 x 95 | a pine box on four legs with a cast-iron wheel, crank and hopper; green paint, black iron | paint rubbed off round the hopper, red cob dust below | 1 | (7.35, 7.3), facing 90: in the front corner | **new** (`corn_sheller`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [ames1893] |
| sacks | the week's oats off the freight, two cents a pound | 42 x 30 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 5 | (9.2, 7.5): stacked against the east wall | in the kit (`feed_sack`, in_game; farmhouse, harlan_barn) | 1 members, grain_sack (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| grain | ear corn and bran | 78 x 92 x 48 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.4, 7.2) | in the kit (`grain_sacks`, in_game; farmhouse, line_shack, store) | 3 members, grain_sack (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pails | a feed pail a man | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (7.4, 9.3) | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| feed_broom | spilt oats bring rats | 32 x 40 x 144 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.15, 7.9): by the door | in the kit (`broom`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### passage

13 ft wide and 72 long, doors at both ends: a rig drives in from Main Street and out to the yard. A man's horse is taken here, tied, unsaddled, rubbed down; and saddled again in the morning

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lantern_front | over the place where horses are saddled | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.877, 4): on the wire's hook, 2.45 m up, 60 cm under the joists | in the kit (`iron_lantern`, in_game; undertaker) | as its kit file says (shatters) | [farmapp1887] [hine1870] |
| lantern_back | on the same wire, slid to the horse that needs him | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.877, 14): on the wire's hook | in the kit (`iron_lantern`, in_game; undertaker) | as its kit file says (shatters) | [farmapp1887] |
| lantern_hook | the hook that runs on the wire behind the stalls, so a lantern is never set down in straw | 6 x 4 x 16 | wrought iron: an S hook with a grooved porcelain or iron runner at its top; black iron | runner worn bright, soot above | 2 | (4.877, 4.1): on the wire down the passage's middle | **new** (`lantern_slide_hook`) | GlassProp: chips, cracks, shatters | [farmapp1887] |
| hood | a wide tin disc between the lantern and the loft's boards | 60 x 60 x 10 | tinned sheet iron, a rolled rim; tin gone grey | sooted black underneath, a kink in the rim | 2 | (4.877, 4): hung over each lantern | **new** (`lantern_hood`) | solid (one rigid piece) | [habs_plaza] |
| cask_front | fire water, kept full; nobody drinks from it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (3.2, 0.6): inside the front doors, west side | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) | [hine1870] |
| cask_back | the same at the yard doors | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (6.55, 21.3): inside the back doors | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) | [hine1870] |
| fire_pails | two a cask, hung over it, for fire only | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 4 | (3.05, 0.9): on pegs over each cask | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [hine1870] |
| hay_fork | pitches hay down the chutes and into the racks; Hiram stands inside the shut doors with one when there's shooting | 23 x 14 x 218 | three oval steel tines 14 in long, a strap ferrule, a 6 ft ash handle; bare ash, oiled; steel | handle grey and polished at the two grips, tines bright, one a little bent | 3 | (6.75, 10.2), facing 270: in the tool rack on the passage post | **new** (`hay_fork`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [carolan1883] |
| manure_fork | the forty forkfuls a morning that pay for Wiley's bed | 22 x 18 x 125 | five round steel tines, a strap ferrule, a D-handled ash shaft; bare ash; steel | caked dry at the shoulders, the D split and bound with rawhide | 2 | (6.75, 10.6), facing 270: in the tool rack | **new** (`manure_fork`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [carolan1883] |
| barrow | takes the manure to the heap by the lane | 65 x 150 x 60 | a plank box bolted on two ash shafts, a wooden wheel with an iron tyre; unpainted | stained dark inside, straw stuck to it, the wheel's rim loose | 1 | (6.2, 20.6), facing 0: by the back doors | **new** (`stable_barrow`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [farmconv1884] |
| grooming_box | a curry comb, a wood-backed brush, a hoof pick and a rag: every horse in is rubbed down | 42 x 22 x 24 | a pine carrying box; an 8-bar japanned iron curry comb; a wood-backed bristle brush; an iron hoof pick; bare pine, black japan | greasy, full of horse hair, the comb's japan worn to rust | 2 | (3.1, 5.2), facing 90: on the box stall's ledge | **new** (`grooming_box`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [ward1878] [carolan1883] |
| passage_broom | the passage swept to dirt: loose hay by a lantern is how barns go | 32 x 40 x 144 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3, 10) | in the kit (`broom`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| droppings | horses | 28 x 24 x 7 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | (4.4, 11): swept before noon, never by evening | in the kit (`horse_droppings`, in_game; placed nowhere yet) | 1 members, dung (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| saw_horse | the stall plank he's always about to mend | 180 x 50 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.3, 18.6) | in the kit (`saw_horse`, in_game; placed nowhere yet) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *lantern_hook:* The wire itself is a 3 mm iron wire from front to back at 2.75 m: the builder's (a rope part), not a prop. A wide tin hood hangs over the front lantern, as the Plaza Stable's lamp has.

- *fire_pails:* Water casks and pails are what the 1870 agents' book asks for; round-bottomed or red FIRE pails aren't in a page read, so the kit's zinc pail with FIRE lettered on it.

- *hay_fork:* Overall 218 cm = the 6 ft handle and a 14 in tine. A weapon as well: gameplay's to say.

### stalls_west

a box stall by the office for the horse that's hurt, dear or wild; eight standing stalls 5 ft wide; the end box. A boarder's horse goes in standing stall 1, the nearest the office. Mangers, stall sides and plank floors are the building's

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| horses | four of his nine, tied by the halter; the sheriff's bay in the end stall besides, while canon has it there | ? | the kit's | the kit's (the building's wear layers age it) | 4 | (1.95, 9.9) | the game's part (`Horse`) | as the part does |  |
| halter | what a stalled horse wears, its rope through the manger with a wood block on the end | 24 x 30 x 42 | 0.5 in manila rope, spliced, a turned maple block; bare | stiff, chewed at the end | 8 | (0.7, 9.9): on each horse, or on the stall's hook | **new** (`rope_halter`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [luqueer1890] [farmapp1887] |
| harness_hooks | on every heel post: this horse's bridle, collar or halter | 4 x 12 x 15 | cast iron, a double hook on a plate with two screws; black japan | japan gone where straps ride | 14 | (2.85, 8.2), facing 90: on each heel post, 1.5 m up | **new** (`harness_hook`) | solid (one rigid piece) | [carolan1883] [habs_plaza] |
| bedding | straw under each horse | 105 x 85 x 18 (kit) | the kit's | the kit's (the building's wear layers age it) | 9 | (1.7, 9.9): one a stall | in the kit (`straw_pile`, in_game; placed nowhere yet) | 1 members, straw (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| stall_dung | until the morning's forkfuls | 28 x 24 x 7 (kit) | the kit's | the kit's (the building's wear layers age it) | 4 | (2.5, 12.2) | in the kit (`horse_droppings`, in_game; placed nowhere yet) | 1 members, dung (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *horses:* The Horse part is one bay: a second coat and a mule are wanted before eleven stand in a row (his two mules have no model yet). Not ChatGPT's: the horse's own pipeline.

- *halter:* The block is what a horse pulls against when it spooks: it gives, then holds.

### stalls_east

six standing stalls and the east end box: his hire horses and the two mules

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| hire_horses | the hire string: three of the nine | ? | the kit's | the kit's (the building's wear layers age it) | 3 | (7.8, 12) | the game's part (`Horse`) | as the part does |  |
| bedding_e | straw under each | 105 x 85 x 18 (kit) | the kit's | the kit's (the building's wear layers age it) | 7 | (8, 12): one a stall | in the kit (`straw_pile`, in_game; placed nowhere yet) | 1 members, straw (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| salt_box | a lump of salt where the mules can reach it | 28 x 18 x 30 | pine boards, a sloped lid on leather hinges; bare | licked smooth and pale along its lip | 1 | (9.5, 18.2), facing 270: on the wall by the end box | **new** (`salt_box`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [farmapp1887] |
| blankets | thrown over a sweated horse; also what goes over its eyes in a fire | 75 x 45 x 12 | wool plaid, folded in four, one buckle strap; brown and grey plaid | hair all over it, one corner chewed | 3 | (6.95, 9.9), facing 0: over the stall sides by the feed room | **new** (`horse_blanket`) | cloth: a loose soft prop; burns fast | [ward1878] [beauty1877] |

### loft

the hay: about 7 tons a side aisle if it were stuffed full, 7 in all as drawn, the middle kept clear from the hay door to the back. Chutes over the mangers. Wiley's bed at the back by the ladder down; Sarge's wherever he fell

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| mow | loose hay in the mow: what the horses eat and what a fire wants | 300 x 260 x 170 | loose cured meadow hay, a rounded heap cut to a face on one side; green-grey outside, greener in the cut face | dusty and bleached on top, a man's hollow in one | 8 | (1.5, 8): down both sides, clear of the chutes and of the flue by 1 m | **new** (`hay_mow`) | solid and soft: a man sinks in and it hides him; burns at once and hot | [fisher1880] [kidder] |
| bales | the baled hay the freight brought, for the hire wagons | 90 x 50 x 45 (kit) | the kit's | the kit's (the building's wear layers age it) | 6 | (4.9, 3.2): by the hay door | in the kit (`hay_bale`, in_game; harlan_barn) | 1 members, hay (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hay_knife | saws a face down through packed hay | 18 x 6 x 95 | a serrated steel blade with two wooden grips; bright steel, bare grips | rust at the root, grips dark | 1 | (2.6, 11): stuck in the cut face | **new** (`hay_knife`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [carolan1883] |
| tackle | the hay beam's block, fall and hook: a bale or a slung load up from a wagon in the street | 28 x 20 x 140 | two double wood-shell blocks with iron straps, 0.75 in manila fall, an iron hook; bare ash shells, black iron | shells grey and split at one cheek, rope furred, hook polished | 2 | (4.877, 0.15): on the beam's eye outside each hay door, drawn up | **new** (`hay_tackle`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [harney1870] [ames1893] |
| wileys_bed | Wiley Burdett's: by the back hay door, where he can see who rides in at night | 80 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.8, 20.3): flat by the back wall | in the kit (`bedroll`, in_game; line_shack) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sarges_bed | Sarge's | 80 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.6, 16) | in the kit (`bedroll`, in_game; line_shack) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| wileys_box | his bench and his table | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.6, 20.6) | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| loft_pails | full; Hiram counts them | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (4.1, 4.6): at the ladder's head | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [hine1870] |

- *mow:* Eight at 13 m3 is about 104 m3 = 7 tons: 132 lb a day for eleven animals, about three and a half months at the 12 lb each the books give.

- *tackle:* The kit's `trap_hoist` is a wall jib on an oak post (the saloon's); its iron block isn't sold separately, so this is the beam's own.

### wagon_shed

an open lean-to down the west side: the buggy for hire, the buckboard, and wheels waiting for the wagonwright next door but one

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| buggy | the one buggy for hire: a man courting, the doctor when his own is broken | 165 x 250 x 205 | a piano-box body 24 x 52 in and 8 in deep on side bars, four hickory wheels 38 in in front and 42 behind with steel tyres, a leather three-bow top folded back, ash shafts; body black, gear dark green with a thin line, leather black | varnish crazed and chalky, green gone at the hubs, a patched seat, mud to the axles; the top's leather cracked at the folds | 1 | (-2, 12.4), facing 270: backed in, its shafts to the yard | **new** (`piano_box_buggy`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [muncie1890] |
| buckboard | the other rig; Hiram's own errands | 488 x 175 x 149 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (-2, 16.2), facing 270 | in the kit (`buckboard`, in_game; placed nowhere yet) | 96 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| spare_wheel | a customer's | 151 x 120 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (-0.3, 19.6): leant on the barn wall | in the kit (`wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| broken_wheel | waiting for the wagonwright | 194 x 149 x 28 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (-0.3, 20.6): leant on the barn wall | in the kit (`broken_wagon_wheel`, in_game; placed nowhere yet) | 19 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| jack | lifts an axle to grease the hub | 14 x 75 x 75 | an oak post, a lever and a bearing piece, one iron pin; bare, axle grease | black with grease at the head, the lever's end battered | 1 | (-0.6, 14.4), facing 0: by the wall | **new** (`wagon_jack`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [farmapp1887] [luqueer1890] |
| shed_tools | wrenches and a drawknife: small mending only | 200 x 2 x 9 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (-0.1, 17.8), facing 270: on the barn wall | in the kit (`tool_rack`, in_game; undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| grease | axle grease in a keg | 34 x 34 x 40 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (-0.5, 15) | in the kit (`nail_keg`, kit only; line_shack, store, undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### corral

25 x 79 ft along the North-South Street: the horses not hired by noon, and any the sheriff's or a rider leaves out

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| rails | three rails on posts, a gate to the front yard | ? | the kit's | the kit's (the building's wear layers age it) | 1 | (10.6, 7) | the game's part (`Corral`) | as the part does | [sanborn_lake] |
| corral_trough | filled from the front trough's water, by pail | ? | the kit's | the kit's (the building's wear layers age it) | 1 | (11.4, 9) | the game's part (`WaterTrough`) | as the part does |  |
| loose | two of the nine standing nose to tail; they bolt to the far rail at a shot | ? | the kit's | the kit's (the building's wear layers age it) | 2 | (14.4, 18) | the game's part (`Horse`) | as the part does |  |
| corral_hay | broken open along the rail at evening | 90 x 50 x 45 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (17.6, 14) | in the kit (`hay_bale`, in_game; harlan_barn) | 1 members, hay (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

**In all:** 91 things from the kit, 58 new (21 new kit files: `corn_sheller`, `feed_cutter`, `feed_measure`, `grooming_box`, `harness_hook`, `harness_horse`, `hay_fork`, `hay_knife`, `hay_mow`, `hay_tackle`, `horse_blanket`, `lantern_hood`, `lantern_slide_hook`, `manure_fork`, `oat_bin`, `piano_box_buggy`, `rope_halter`, `salt_box`, `stable_barrow`, `wagon_jack`, `whip_rack`), 13 of the game's parts.

## The light, room by room (what the plan gives the shared rig)

| Room | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |
| --- | --- | --- |
| street_front | none | none |
| office | front 1.35, 0.76 x 1.2, sill 0.85; west 1.8, 0.76 x 0.9, sill 1 | reflector_lamp west 2.7, h 1.7, 1.1/5 m, 18-22 h |
| harness_room | front 8.4, 0.76 x 1.2, sill 0.85; east 1.8, 0.76 x 0.9, sill 1; east 5.16, 0.76 x 0.9, sill 1 | reflector_lamp east 3.4, h 1.7, 1.2/5.5 m, shadows, 17-24 h |
| feed_room | none | none |
| passage | none | iron_lantern hang 4, h 2.45, 1.3/7 m, shadows, 17-24 h; iron_lantern hang 14, h 2.45, 1/7 m, 17-24 h |
| stalls_west | west 5.18, 0.6 x 0.45, sill 2; west 8.23, 0.6 x 0.45, sill 2; west 11.28, 0.6 x 0.45, sill 2; west 14.33, 0.6 x 0.45, sill 2; west 17.37, 0.6 x 0.45, sill 2; west 20.4, 0.6 x 0.45, sill 2 | none |
| stalls_east | east 11.28, 0.6 x 0.45, sill 2; east 14.33, 0.6 x 0.45, sill 2; east 17.37, 0.6 x 0.45, sill 2; east 20.4, 0.6 x 0.45, sill 2 | none |
| loft | front 1.6, 0.6 x 0.6, sill 1; front 8.15, 0.6 x 0.6, sill 1 | none |
| wagon_shed | none | none |
| corral | none | none |

### By day: every source

**The two pairs of barn doors** are the building's light: 3.35 x 2.75 m at each end of a 22 m passage. The front faces north, so it gives an even, cool light all day and no sun but early and late in high summer; the yard doors face south and put a long patch of sun on the passage floor from mid-morning to mid-afternoon, dust standing in it. Looking in from Main Street you see straight through to the bright yard, the horses' rumps dark against it: the picture this layout is for.

**The hay doors** (1.37 x 1.83 m) light the loft the same way: north light on the front bay, sun from the south one across the hay. Shut, the loft is dark but for two 60 cm sashes and the cracks between the boards.

**The stall windows**, one small pane high over every second manger, 60 x 45 cm, sill at 2.0 m: a row of small bright squares and light on the horses' heads. The east row has the morning, the west row the evening through the open shed.

**The office and harness room** have a sash to the street and sashes to the side: the brightest small rooms; the feed room has no window and is lit through its door only (nobody puts a light in there).

**The chutes** drop thin light from the loft into the mangers when a hay door is open.

### By night: every source

**Two closed lanterns on the passage wire**, hung 2.45 m up on hooks that slide: one over the saddling place (z 4.0, shadowed), one far down the row (z 14.0, no shadow). Lit 17 to 24. Pools with dark between: the far stalls are eyes and shifting weight. The wire is the light's rule: the lantern goes to the horse, along the middle, never into a stall.

**The harness room's reflector lamp** (shadowed), 17 to 24 and by canon the last on the street but the saloon's: its window on Main Street is the sign that Hiram is up. The stove's door gives a low red to the floor when it's lit.

**The office's reflector lamp**, 18 to 22, no shadow: a second lit window at the front, out when he goes to his cot.

**Nothing in the loft, ever**, nor in the feed room: a light seen in the loft at night is Wiley being a fool or a fire, and either should bring Hiram.

**Outside:** the carried lantern at the trough or the corral; the moon through the hay door. Nothing hangs in the wagon shed.

**The shadow rule** (the barber plan's audit, rule 5): two shadowed lamps, the saddling lantern's and the harness room's, never both in one view but through the harness room's open door.

**After midnight:** all out but the harness room's stove. One lantern stays trimmed low on its hook by his cot.

### What it costs

Four lamps lit at once, two with shadows, against the hotel's five shadowed: under the shared rig's count. The lanterns are `iron_lantern` (GlassProp: swings, falls whole if the hook goes, breaks and spills burning oil), so the fire risk is the light itself, not a script.

## Quirks: small faults and habits (#2048; PROPOSED, for Sean to pick)

Each is systemic (a thing in the world with a rule, never a one-off script), proposed from the building's age, grade and keeper. Any line in one is said through `Speech.say` with its `needs` and its tier (#2056); none is written into the town's lines until Sean picks it.

1. **The hook that sticks** (passage). The lantern wire has a kink by the fourth stall and the sliding hook jams there. The lantern stops with a jerk and swings, slopping its oil.
   - *Who it bothers:* Hiram, who can't see the kink; anyone who shoves the lantern along in a hurry
   - *When someone meets it:* Pushed gently it passes; pushed hard it jumps off the wire (a real fall, a real lantern: over the swept passage it burns itself out, over loose straw it doesn't).
   - *Lines:* "Easy past the fourth. It bites."
   - *Fixed?* A new length of wire from the store and ten minutes with pliers: anyone can do it, and he notices the first night it runs clean.
2. **The door on a leather hinge** (stalls_west). The end box's door hangs from one iron strap and one piece of old trace leather, since Hiram sold the other hinge (canon, day 1).
   - *Who it bothers:* the horse in the end box, who has worked out that it gives
   - *When someone meets it:* A horse that leans, or is frightened, has it open and is out in the passage. A man can lift it off with one hand.
   - *Lines:* "Lift it. Don't pull it. Lift it."
   - *Fixed?* When the smith makes a hinge, which waits on the four shoes Hiram owes for.
3. **The mule that opens the feed room** (feed_room). One of his two mules can lift the feed room's latch with her lip. The peg on a string beside it is there to stop her, when someone remembers it.
   - *Who it bothers:* Hiram's purse: oats are two cents a pound
   - *When someone meets it:* Leave the peg out and within the hour she's at the bin, spilling as much as she eats; she won't be led off it, only bribed.
   - *Lines:* "Who left the peg out?" / "She did."
   - *Fixed?* Never. He's proud of her.
4. **The pulley that tells on you** (loft). The front hay tackle's block squeals: a dry pin, heard over half the block.
   - *Who it bothers:* anyone trying to use the hay door quietly at night
   - *When someone meets it:* A sound with a real reach (the senses hear it): Hiram sits up, a dog starts, the man you're watching looks round. Greased, it's silent for a week or until it rains.
   - *Lines:* "That's my hay door."
   - *Fixed?* Axle grease from the wagon shed, by anyone, for a week.
5. **The line in the dirt** (street_front). Hiram has set old horseshoes in the ground a yard outside the doors: no pipe or cigar crosses it. There's a scatter of burnt matches and dottle on the street side.
   - *Who it bothers:* Sarge and the barber, who smoke exactly on it
   - *When someone meets it:* Step over it with a lit smoke and Hiram stops whatever he's doing. Refuse, and your horse is fed last. On a windy evening a spark can still cross it.
   - *Lines:* "Horseshoes, mister. You smoke that side of 'em." / "I'm on the shoe. The shoe's neutral."
   - *Fixed?* No; after a fire anywhere in town he moves it out another yard.

## Sources

- **[sanborn_georgetown]** Sanborn fire-insurance map, Georgetown, Colorado, sheet 2 (1886-07). a Livery 39 x 77 ft, two storeys, frame, its sides and rear iron-clad; a 'Feed Stable, Hay & Grain' 38 x 70 ft (25 ft of two storeys, a 13 ft lean-to its length); scaled off the sheet, about 1-2 ft either way <http://www.loc.gov/item/sanborn01003_001/>
- **[sanborn_silverton]** Sanborn fire-insurance map, Silverton, Colorado, sheet 1 (1883-10). two frame liveries, 25 x 99 and 27 x 79 ft, a storey and a half; a corral with open sheds 12-13 ft deep across the alley (scaled) <http://www.loc.gov/item/sanborn01076_001/>
- **[sanborn_lake]** Sanborn fire-insurance map, Lake City, Colorado, sheet 1 (1886-08). a livery on three sides of a corral about 100 ft square on a corner (scaled) <http://www.loc.gov/item/sanborn01028_001/>
- **[grabill1888]** J.C.H. Grabill, 'Colorado' (the El Paso Livery, Feed & Sale Stable), photograph (1888). a board-and-batten false front, LIVERY AND FEED STABLE painted across it, one centre doorway with the owner's board over it, a sash each side, rope hung by the window <https://www.loc.gov/item/99613857/>
- **[benton1881]** Livery stable and Lake Tahoe Stage Office of J.M. Benton, Carson City, lithograph (1881). a corner livery: signs on both streets, a long board stable behind with a row of small stall windows and a hay dormer <https://www.loc.gov/item/2007675436/>
- **[habs_plaza]** Plaza Stable, San Juan Bautista, HABS CA-2735 (photographs) (2002 record). a surviving western stable: outward plank double doors, a loft door over each, a stall row, harness hung on the stall posts, hay drops, a hanging lamp under a wide metal hood <https://www.loc.gov/pictures/item/ca3140/>
- **[habs_wy29]** Black Horse Livery Stable, South Pass City, Wyoming, HABS WYO-29 (c. 1868; drawn 1973). 26 ft 8 in x 40 ft 4 in, a centre aisle about 8 ft, stall bays each side about 8 x 9 ft, troughs 24 in high, plank floors on the ground <https://www.loc.gov/pictures/item/wy0070/>
- **[harney1870]** G.E. Harney, Stables, Outbuildings and Fences (1870). stalls 5 x 9 ft, passage 7 ft, carriage doors 9 x 9 ft swinging out on strap hinges, feed room 8 x 9 ft with zinc-lined bins, harness room with stove and flue, a man's room, hay hoisted at a loft door by a crane; joists 3 x 10 in (plates 1-25, read as OCR) <https://archive.org/details/stablesoutbuildi00harnrich>
- **[barnplans1881]** Barn Plans and Outbuildings, Orange Judd (1881). hay fork, travellers and carrier in use; a loft 6.5 ft to the plates <https://archive.org/details/barnplansoutbuil00halsrich>
- **[waring1877]** Waring's Book of the Farm (1877). stalls '5 feet wide and 9 feet long, exclusive of mangers, which are 2 feet wide'; 75 sq ft a horse <https://archive.org/details/waringsbookoffar00wari>
- **[stewart]** J. Stewart, The Stable Book, American edition (1864 printing). manger top 3 ft 6 in to 4 ft; stall sides 7 ft at the head, 5 or 4 at the heel; livery horses about 10 lb of grain and 12 lb of hay in three feeds; watering <https://archive.org/details/stablebookbeing00allegoog>
- **[fitz1881]** F. Fitzwygram, Horses and Stables (1881). water before feed; doors 4 ft wide and 8 high because a startled horse throws up its head; loose boxes <https://archive.org/details/b28122628>
- **[farmconv1884]** Farm Conveniences, Orange Judd (1884). an oat bin about 4 ft high with an opening low in its front; a manger's front plank 1 ft wide, 2.5 ft up; a bolted farm wheelbarrow (fig. 133), no size given <https://archive.org/details/farmconvenience00hals>
- **[farmapp1887]** Farm Appliances, G.A. Martin (1887). 'Lanterns in the Barn': a wire the length of the stable behind the stalls with a sliding hook; hay chutes wider at the foot; a home-made wagon jack 2.5 ft long; the halter's tie block; a salt box <https://archive.org/details/farmappliancespr00martrich>
- **[kidder]** F.E. Kidder, Architect's and Builder's Pocket-Book (1895 printing). 80 lb a square foot for hay lofts (p. 426) <https://archive.org/details/architectsandbu01kiddgoog>
- **[fisher1880]** Fisher's Grain Tables (1880). a ton of settled hay 500 cubic feet <https://archive.org/details/fishersgraintab00fishgoog>
- **[hine1870]** C.C. Hine, Fire Insurance: a Book of Instructions for the Use of Agents (1870). livery stables: open lights prohibited, lights stationary, no smoking, water handy, greasy rags looked after; hay barns: close lanterns only; stovepipes a double thimble through floors, never within 6 in of wood, never out of a window or a wall <https://archive.org/details/fireinsuranceab00hinegoog>
- **[slc1888]** Revised Ordinances of Salt Lake City (1888). no light in a livery stable but 'safely enclosed in a lantern'; metal ventilated thimbles; fines to $100 <https://archive.org/details/revisedordinance1888salt>
- **[joliet1884]** City Charter and Revised Ordinances of Joliet, Illinois (1884). no stove where hay is kept without the fire marshal's leave; ash barrels inspected <https://archive.org/details/citycharterrevis00joli>
- **[ward1878]** Montgomery Ward & Co. catalogue no. 21 (1878). No. 0 tubular lantern, wire guard, $1.00; wood-backed horse brushes 35 c, curry combs, plaid horse blankets 96 c; Morgan, McClellan and Mexican tree saddles; buffalo robes <https://archive.org/details/ward1878>
- **[carolan1883]** Carolan, Cory & Co., San Francisco, Illustrated Catalogue of Hardware (1883). hay forks of 3 oval tines 13-16 in on a 6 ft handle; manure forks of 4 and 5 tines, D or long handle; the Lightning hay knife; japanned harness hooks 5.5 and 6 in; curry combs of 8 bars; steel hay hooks <https://archive.org/details/CarolanCoryIllusCatalogueOfHardware>
- **[luqueer1890]** R.S. Luqueer & Co., New York, harness and stable goods catalogue (1890). feed measures of 1 and 4 quarts, stable pails, a movable harness horse with hooks, wagon jacks, rope and leather halters (pp. 127-153) <https://archive.org/details/illustratedcatal00rslu>
- **[ames1893]** Ames Plow Company, Illustrated Catalogue (1893). Rich's lever feed-cutter in four sizes (fig. 442); hand corn shellers; a grapple 'for hoisting baled hay into stable lofts'; no overall sizes in the text <https://archive.org/details/AmesPlowCoIllusCatalogue1893>
- **[muncie1890]** Special no. 12: Muncie buggies (1890). piano-box buggy: body 24 x 52 in, 8 in deep; wheels 38 and 42 in; track 4 ft 8 in; three-bow top <https://archive.org/details/specialno12munci00munc>
- **[buffalo1887]** The Buffalo Echo, Buffalo, Wyoming, price list (1887-04-22). saddle horse $2-3 a day, horse and buggy $3, double rigs $4-7; loose hay $15 a ton <https://archive.org/details/per_buffalo-echo_1887-04>
- **[beauty1877]** Anna Sewell, Black Beauty, ch. 16 (the stable fire) (1877). the horses refuse a frightened hostler; a calm groom ties his scarf over their eyes and leads them out; the first one's whinny gives the next courage <https://archive.org/details/blackbeautyhisgr00sewe_1>
