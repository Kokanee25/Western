# The Bank: the building plan (#2187)

Written by `tools/props/building_plan.py bank` from `tools/props/building_plans/bank.json` and `experiments/building_lab/bank/layout_a.json`: edit the JSON and re-run, never this file. Its ChatGPT package: [`bank-chatgpt.md`](bank-chatgpt.md).

## The building

- **Keeper:** the cashier, who runs it for the owners (name open); two tellers or one and a clerk, a bookkeeper, a porter
- **Trade:** the mines' payroll, deposits, and notes on the creek's ground
- **Grade:** the best in town after the hotel: money spent where it shows (the front, the counter, the vault door), saved at the back
- **Built / now:** about 1879 (proposed) / 1882
- **Lot:** lot `bank` in config/valley.json: x 42.0 to 52.0, 14 m deep; the walk 1.2 m up in granite, six steps
- **Size:** 10.0 m wide by 14.0 m deep, one storey, 14 ft clear, a flat tin roof behind a stepped parapet (layout A) [sanborn_silverton] [sanborn_lakecity] [idaho_nrhp] [lakecity_nrhp]
- **The size is a real one:** 33 x 46 ft. The town banks measured on the 1883 to 1886 Sanborn maps are 24 to 26 ft wide and 42 to 57 ft deep in the main, two storeys; Idaho Springs' (about 1880) is one storey of brick.
- **The rear lane isn't at its back wall.** The lot's 14 m ends 24 m short of the lane, so the rear door opens on a yard that runs down to it, as the jail's does. A gate on the lane and a path are the next step's.
- **Construction:** front and sides 13 in brick, the back 18 in rubble, the vault 3 ft of brick on its two room sides; dressed granite sills, lintels, base and steps.
- **Planned so it can be robbed** (#1769, not built here): *the look:* from across the street the open vault door shows through the street door and between the bars of the cage, by day and by the night lamp (at night the street door is shut, so its upper half must be glass: PROPOSED, no source found). *The front way:* the gate, then the day gate, then the door, all in one line of sight of the walk. *The back way:* the barred door on the yard, a passage along the vault's side. *Through the wall:* the back wall is rubble; a hole at the foot of the directors' room brings down only what was over it (tested), but behind the vault it is rubble and brick together, about 3 ft. *The roof:* boards and tin. *The noise and the smoke* are the game's own.
- **Memory:** layout A is about 1,880 members before its props, so about 31 MB at the hotel's measured 17 KB a member. The valley has about 11 MB to spare (4,085 of 4,096 MB, #2121). It can't be placed until something is cut or the budget is raised.

**Canon** (fixed): V3: 'the brick bank' on Main Street's south side; brick on a stone base up granite steps (#700, Sean). T8: the mine's payroll comes on Thursday's train.

**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no fact): The Baron's two-thirds share of the bank (people.json, #1438): nothing here depends on it. The vault cellar under the back half (config/valley.json, #737): layout B has it, A and C don't. A rubble back wall behind a brick front: it settles the missions' 'weaker rubble back wall' against valley.json's brick.

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| walk | walk | 0, -2.4, 10, 0 | 10.00 x 2.40 | the granite walk, 1.2 m over the street, six steps up to the door: where the town stands to look in, and where a crew's lookout stands |
| lobby | ground | 0.33, 0.33, 9.67, 4.4 | 9.34 x 4.07 | the public's side: two wickets, the stove, the bench, a table to write at. Open ten to three |
| counting | ground | 0.33, 4.4, 6.2, 9.3 | 5.87 x 4.90 | the counting room: two tellers at the cage, the bookkeeper under the west window, the vault's door at its end, square on to the street door |
| vault | ground | 0.9, 10.2, 3.8, 13.09 | 2.90 x 2.89 | the walk-in vault: 3 ft of brick on the room's two sides, the back wall's rubble and brick behind; the safe inside it. No window, no stove, no lamp of its own |
| cashier | ground | 6.53, 4.3, 9.67, 8.85 | 3.14 x 4.55 | the cashier's office behind a glazed front: from his chair he sees the street door, the bench and the gate |
| directors | ground | 6.53, 8.95, 9.67, 13.54 | 3.14 x 4.59 | the directors' room: a table for four; the Baron signs here and leaves by the back |
| passage | ground | 4.7, 9.3, 6.2, 13.54 | 1.50 x 4.24 | the back way: between the vault's side and the directors' room to the barred door on the yard; the porter's corner |

**Use (the material layers' numbers, as saloon B's §3):**

| Room | traffic | smoking | damp | clean | Why |
| --- | --- | --- | --- | --- | --- |
| lobby | 0.7 | 0.4 | 0.1 | 0.8 | miners' boots on payday; swept before ten |
| counting | 0.5 | 0.2 | 0.1 | 0.8 | three men on their feet all day: worn at the wickets and the high desk |
| vault | 0.2 | 0 | 0.4 | 0.6 | shut air; the cashier and the porter only |
| cashier | 0.4 | 0.6 | 0.1 | 0.9 | cigars |
| directors | 0.1 | 0.7 | 0.1 | 0.9 | used twice a month |
| passage | 0.4 | 0.1 | 0.3 | 0.5 | coal, mud, the wash-stand |

## The set list, room by room

Sizes in cm (width x depth x height). Place: building metres (x, z) from the front-left corner, z into the building; facing in degrees as the specs' (0 = its front to +z). Kit: what exists in `assets/props/kit/` (PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.

### walk

the granite walk, 1.2 m over the street, six steps up to the door: where the town stands to look in, and where a crew's lookout stands

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

### lobby

the public's side: two wickets, the stove, the bench, a table to write at. Open ten to three

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| counter | the counter the money crosses: four sections side by side make its 4.9 m (16 ft) | 122 x 66 x 107 | walnut or stained ash panels and rail on a pine carcass, a hardwood top 4 cm thick overhanging both sides; varnished dark | three years: the top worn pale in two patches at the wickets, boot scuffs along the base on the public's side | 4 | (0.94, 4.35), facing 180: four in a row along z 4.35, from the west wall to the gate at x 5.2 | **new** (`bank_counter`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [bicknell1881] [croff1875] |
| screen | the cage over the counter, between the wickets: it keeps hands out and lets the street see in | 122 x 6 x 107 | brass rails top and bottom, 8 mm (5/16 in) brass bars 11 cm apart, two turned posts; polished brass, lacquer going | bright where hands reach, brown at the joints | 2 | (0.94, 4.35), facing 180: on the counter's top, sections 1 and 3 from the west: section 3 is the clear one the street sees the vault door through | **new** (`teller_screen`) | solid (metal: bent and knocked over in one piece; shots pass between the bars) | [capital1895] [bicknell1881] |
| wicket | the same screen with the teller's wicket in it | 122 x 6 x 107 | as the screen; in it a wicket 46 cm wide by 61 cm high (18 x 24 in), hinged, a cash opening at its foot; a small lettered board over it (PAYING, RECEIVING); polished brass; the board black with gilt letters | the opening's sill worn round and pale by coin | 2 | (2.16, 4.35), facing 180: on the counter's top, sections 2 and 4: the paying teller's (west) and the receiving teller's | **new** (`teller_wicket_screen`) | solid (metal; its lettered board splits) | [barnum_wickets] [capital1895] [bolles1884] |
| gate | the way behind the counter: a low gate with a bolt on the far side | 92 x 5 x 100 | walnut or ash, framed and panelled; iron butts, a brass bolt; varnished dark | the top rail worn by hands | 1 | (5.7, 4.35), facing 180 | **new** (`counter_gate`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [bicknell1881] |
| stove | heat; loafers | 120 x 90 x 322 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9, 3.5), facing 0 | in the kit (`box_stove`, kit only; barber, church, line_shack, railroad_saloon, saloon_b, undertaker) | 16 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| bench | where a man waits to see the cashier | 183 x 36 x 86 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 1.5), facing 270 | in the kit (`wall_bench`, kit only; barber, railroad_saloon, saloon_b) | 10 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| table | the customers' writing table | 140 x 80 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.75, 1.7), facing 90 | in the kit (`table`, kit only; doctor, harlan_cabin, line_shack, railroad_saloon, saloon_b, store, undertaker) | 5 members, dark_trim (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ink | for signing | 10 x 20 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the writing table and one at each wicket | in the kit (`ink_set`, kit only; store) | 1 members, glass (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| clock | says when the bank shuts | 50 x 18 x 103 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the spine wall's end over the gate, facing the street door, 2.6 m up | in the kit (`wall_clock`, kit only; hotel, saloon_b) | 16 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| spittoon | tobacco | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | (6.7, 3): one by the bench, one by the office front | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| photo | the railroad's own line, given by the Baron | 74 x 2 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the east wall over the bench | in the kit (`railway_photo`, in_game; barber) | 6 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *counter:* Croff's ground plan (1875) names the Counter between the public and the Counting Room; Bicknell's plates 78-79 (1881) draw banking counters and bank rail. Their dimensions can't be read in the scanned text: the 107 cm height and 66 cm depth are PROPOSED.

- *screen:* The 5/16 in bar is Capital City's (1895, late: a size check). Height PROPOSED: 107 cm brings its top to 2.1 m over the floor.

- *wicket:* Barnum's wickets: 18 x 24, 21 x 27, 24 x 30 in, hinged with a lock to order. Paying and receiving tellers are Bolles's (1884).

- *gate:* Bank rail and gates: Bicknell's plates 78-79; the size is the opening's in the plan (PROPOSED).

- *stove:* Its pipe up through the roof: the next step's (a thimble and jack; `church_stove_pipe` has the elbow).

### counting

the counting room: two tellers at the cage, the bookkeeper under the west window, the vault's door at its end, square on to the street door

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| vault_door | the vault's door and the barred day gate inside it | 95 x 30 x 205 | wrought-iron plates about 13 mm (1/2 in) thick on an angle-iron frame, six bolts thrown by one wheel, a combination dial; behind it a gate of iron bars; painted black, a gilt line round the panel; the wheel and dial bright | paint worn at the wheel and the closing edge; a scrape on the sill | 1 | (3.25, 9.3), facing 180 | **new** (`vault_door`) | solid iron in five parts: the leaf, its wheel, the frame, the gate, the lock (so a charge can take the lock and leave the door hanging) | [chubb1875] [sargent1870] |
| books_desk | where the ledgers are kept: a standing desk, sloped both ways of use | 183 x 86 x 112 | pine or ash, sloping lids, two drawers, turned legs, a brass rail along the top; walnut stain, varnished | ink rings and a burn; the front edge pale from forearms | 1 | (0.79, 6.7), facing 90 | **new** (`bookkeepers_desk`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [apet1887] [american1883] [dornette1885] |
| stool | the bookkeeper's high stool | 46 x 44 x 155 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.6, 6.7), facing 270 | in the kit (`lookout_stool`, kit only; saloon_b) | 11 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ledgers | the general ledger and the notes register | 26 x 36 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | on the bookkeeper's desk | in the kit (`ledger_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| day_book | today's page | 46 x 30 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk, open | in the kit (`day_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| press_stand | the copying press's stand | 61 x 51 x 76 | walnut or cherry case, four drawers and a slide; varnished | water-stained top | 1 | (5.8, 7.85), facing 270 | **new** (`copying_press_stand`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [fairbanks1889] |
| press | copies every letter that leaves the bank: a damp page, a turn of the wheel | 43 x 30 x 33 | cast iron, an iron screw and wheel; black japan with a gilt line | gilt gone from the wheel, rust at the screw | 1 | on its stand | **new** (`copying_press`) | solid (one rigid piece) | [fairbanks1889] |
| scales | dust and coin weighed | 30 x 18 x 39 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the counter at the receiving wicket | in the kit (`gold_scales`, kit only; saloon_b) | 6 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| tills | each teller's cash | 42 x 38 x 13 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the counter's shelf, one a wicket | in the kit (`till_drawer`, kit only; saloon_b, store) | 2 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| till_money | the day's silver and greenbacks | 22 x 14 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | in the tills by day; in the safe by night | in the kit (`till_cash`, kit only; store) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |

- *vault_door:* Chubb: a door of at least half-inch plate with at least six bolts, opening out and flush when shut; a gate inside it opening in, the door standing open by day behind the gate; a stone sill and lintel. The dial is Sargent's pattern (1870).

- *books_desk:* Apet No. 38: 4 to 8 ft long, 2 ft 10 in wide; this is the 6 ft one. Height isn't printed: 112 cm at the front is PROPOSED (a standing man's elbow).

- *press_stand:* Top 20 x 24 in (Fairbanks 1889, late: a size check); height PROPOSED.

- *press:* Takes a 10 x 13 in book on a base 17 in long (Fairbanks 1889, No. 11); height PROPOSED.

### vault

the walk-in vault: 3 ft of brick on the room's two sides, the back wall's rubble and brick behind; the safe inside it. No window, no stove, no lamp of its own

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| safe | the last door: a fire safe with a burglar-proof chest in its foot. The payroll and the Baron's papers | 112 x 76 x 183 | wrought-iron plate, a cement-filled wall, double doors, inside it an iron chest with its own dial; black, a gilt line and a painted scene on the doors | clean; the casters have crushed the flag under them | 1 | (1.77, 12.65), facing 180 | **new** (`bankers_safe`) | solid iron in parts: two doors, the body, the chest and its door | [herring1867] [cary1899] |
| shelves | ledgers by night, note cases, boxes left for safekeeping | 240 x 38 x 180 | flat iron bar uprights and four sheet-iron shelves; painted black | scraped by tin boxes | 1 | (3.6, 11.7), facing 270 | **new** (`vault_shelves`) | solid iron | [chubb1875] |
| payroll | the mines' payroll from Thursday's train to payday | 61 x 39 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.9, 12.7), facing 0 | in the kit (`strongbox`, in_game; saloon_b) | 10 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| night_books | the books, carried in at closing | 26 x 36 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | on the shelves by night | in the kit (`ledger_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *safe:* Herring's bankers' chests run 38 to 51 in wide, 20 in high, 19 in deep, under folding doors 64 in high. The outside is a Cary size (72 x 44 x 30 in, 4,200 lb; 1899, a size check). Two tons: it stands on the vault's flags, not on the joists.

- *shelves:* Chubb asks for iron shelves; the size is this room's wall (PROPOSED).

- *payroll:* T8's payroll. The kit's iron box; which box is which is the mission's.

### cashier

the cashier's office behind a glazed front: from his chair he sees the street door, the bench and the gate

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| desk | who owes what: the notes he'll show the land agent | 140 x 81 x 120 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.2, 5), facing 270 | in the kit (`roll_top_desk`, kit only; doctor, undertaker) | 42 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair | his | 41 x 41 x 89 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.45, 5), facing 90 | in the kit (`bentwood_chair`, kit only; doctor) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| caller | the borrower's: lower, facing the light | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.6, 6.6), facing 0 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bookcase | mortgages, plats, the statutes | 73 x 32 x 147 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.7, 8.6), facing 180 | in the kit (`bookcase`, kit only; doctor) | 12 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| books | on it | 54 x 18 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | in the bookcase | in the kit (`book_row_a`, kit only; doctor) | 9 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | his hat | 98 x 16 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the partition by the door, 1.7 m up | in the kit (`hat_pegs`, kit only; barber, doctor) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lamp | for late work | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`oil_lamp`, in_game; harlan_cabin, line_shack, saloon_b, store) | as its kit file says (shatters) |  |
| box | unpaid notes, his own key | 61 x 39 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | under the desk | in the kit (`strongbox`, in_game; saloon_b) | 10 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |

### directors

the directors' room: a table for four; the Baron signs here and leaves by the back

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| table | where the notes are called | 152 x 91 x 76 | walnut, a cloth-covered top, turned legs; varnished; green baize | one ink stain; cigar burns at the head | 1 | (8.1, 11.6), facing 0 | **new** (`directors_table`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [american1883] |
| chairs | four | 41 x 41 x 89 (kit) | the kit's | the kit's (the building's wear layers age it) | 4 | (8.1, 12.6), facing 180: round the table | in the kit (`bentwood_chair`, kit only; doctor) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| print | the country they're buying | 95 x 3 x 62 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the spine wall | in the kit (`mountain_print`, in_game; barber) | 6 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| spittoon | cigars | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.3, 12.9) | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| lamp | for the table | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the table | in the kit (`oil_lamp`, in_game; harlan_cabin, line_shack, saloon_b, store) | as its kit file says (shatters) |  |

- *table:* Flat-top tables 4 to 5 ft long (American Desk Manufactory 1883); depth and height PROPOSED.

### passage

the back way: between the vault's side and the directors' room to the barred door on the yard; the porter's corner

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| washstand | ink off the hands | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.98, 10.4), facing 90 | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | on it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| broom | the porter's | 32 x 40 x 144 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.85, 11.4), facing 90 | in the kit (`broom`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | the clerks' coats | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the vault's side wall, 1.7 m up | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lantern | the porter's, for going into the vault: the light is carried in and out | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on a nail by the vault | in the kit (`iron_lantern`, in_game; undertaker) | as its kit file says (shatters) |  |

**In all:** 43 things from the kit, 16 new (11 new kit files: `bank_counter`, `bankers_safe`, `bookkeepers_desk`, `copying_press`, `copying_press_stand`, `counter_gate`, `directors_table`, `teller_screen`, `teller_wicket_screen`, `vault_door`, `vault_shelves`).

## The light, room by room (what the plan gives the shared rig)

| Room | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |
| --- | --- | --- |
| walk | none | none |
| lobby | front 1.75, 1.5 x 2.5, sill 0.6; front 8.1, 1.5 x 2.5, sill 0.6 | reflector_lamp west 2, h 1.6, 1.2/6 m, 16-20 h; reflector_lamp east 2.6, h 1.6, 1.2/6 m, 16-20 h |
| counting | west 6.7, 0.9 x 1.5, sill 1.9 | reflector_lamp west 7.9, h 1.6, 1.2/6 m, shadows, 16-7 h |
| vault | none | none |
| cashier | east 6.5, 1 x 2.1, sill 0.8 | reflector_lamp east 7.4, h 1.6, 1.2/6 m, 16-22 h |
| directors | east 11.2, 1 x 2.1, sill 0.8; back 8.1, 0.9 x 1.5, sill 1.4 | reflector_lamp east 9.4, h 1.6, 1.2/6 m, 16-20 h |
| passage | none | reflector_lamp spine 6.7, h 1.6, 1.2/6 m, 16-20 h |

### By day

**The banking room** is lit by the two tall front windows and the street door's transom. The front faces north: soft light all day, never sun, so the iron and brass at the room's end read dark against pale plaster. One barred west window lights the bookkeeper's desk in the afternoon.

**The offices** have the east windows: morning sun on the cashier's desk and across the caller's chair.

**The vault** has no window (Chubb); by day it's lit only by what comes through its gate. **The passage** has none either: light from the counting room and the back door when it's open.

Whether dark rooms get help by day is Sean's open question (#2162); this plan adds no unseen light.

### By night

Every light is a kerosene lamp that's there: reflector lamps on the walls (the kit's), a table lamp each for the cashier and the directors. They're lit at 16 and put out at 20 (the cashier's at 22).

**The vault lamp** burns from 16 to 7, alone, beside the vault's door. INFERRED: no period source for the custom was found; it is here because it makes the door readable from the street at night. It's the only lamp here that casts shadows, so the cage's bars fall across the floor toward the street.

Nobody leaves a lamp in the vault (Chubb: a light is carried in and out): the porter's lantern does it.

## Quirks: small faults and habits (#2048; PROPOSED, for Sean to pick)

Each is systemic (a thing in the world with a rule, never a one-off script), proposed from the building's age, grade and keeper. Any line in one is said through `Speech.say` with its `needs` and its tier (#2056); none is written into the town's lines until Sean picks it.

1. **The lamp that mustn't go out** (counting). The vault lamp burns all night. Everyone on the night street knows its light on the iron door.
   - *Who it bothers:* the marshal and the night watch; whoever is up late
   - *When someone meets it:* if it's dark when it should be lit (out of oil, shot, blown out), the first person who passes and would know stops, looks in, and goes for the marshal; relight it and nobody comes
   - *Lines:* "Bank's dark. Bank's never dark."
   - *Fixed?* never: it's the bank's cheapest guard
2. **The ten-minute gate** (counting). At opening and closing the porter carries the ledgers between the vault and the desk, and props the day gate with the biggest of them so he needn't unlock it each trip.
   - *Who it bothers:* the porter; the cashier hates it
   - *When someone meets it:* for those ten minutes both the door and the gate stand open: a man watching from across the street can learn it (#1769's casing)
   - *Lines:* "Shut the gate, please. Shut it each time."
   - *Fixed?* after any robbery: he unlocks it each trip from then on
3. **The bank's own time** (lobby). The bank's clock runs four minutes ahead of the depot's, so the door is locked at four minutes to three.
   - *Who it bothers:* the cashier sets it and won't be told; men from the mine who ran
   - *When someone meets it:* people who come by the depot's time find it shut and stand about on the walk; the player can wait, knock or curse
   - *Lines:* "It's three by this clock."
   - *Fixed?* never while he is cashier
4. **The porter's dinner** (passage). The porter eats his dinner on the back stoop at noon and leaves the bar off the door behind him.
   - *Who it bothers:* the porter; the yard's dog, who knows it too
   - *When someone meets it:* half an hour on fair days when the back way is only latched; in rain or snow he eats inside and it stays barred
   - *Lines:* "Just getting the sun."
   - *Fixed?* when the cashier catches him, or after a robbery
5. **The low chair** (cashier). The borrower's chair has had an inch sawn off each leg, and faces the window.
   - *Who it bothers:* the cashier; everyone who has ever asked him for money
   - *When someone meets it:* anyone who sits in it squints up at him; people warn each other about it; it can be thrown, broken or swapped for the good one
   - *Lines:* "Don't sit in the chair."
   - *Fixed?* if it's broken he saws another down within the week

## Sources

- **[sanborn_silverton]** Silverton, Colorado: Sanborn fire insurance map (October 1883). a bank on the corner of Greene and 13th: 25 x 48 ft, two storeys, brick, offices over it, 12 in walls, the stair opening on the street beside it <http://www.loc.gov/item/sanborn01076_001/>
- **[sanborn_lakecity]** Lake City, Colorado: Sanborn fire insurance map (August 1886). the bank at Silver and 3rd: 25.5 x 51.5 ft, two storeys, stone, a corner door <http://www.loc.gov/item/sanborn01028_001/>
- **[lakecity_nrhp]** Lake City Historic District: National Register nomination (n.d.). the Miners and Merchants Bank, 1877: 'a large walk-in vault with three foot thick wall of local brick is still in place' <https://npgallery.nps.gov/GetAsset/2f92436e-891b-46eb-b345-2ce3205bf93e>
- **[idaho_nrhp]** Idaho Springs Downtown: National Register nomination (n.d.). the First National Bank, about 1880: ONE storey, brick, tall display windows, dressed sandstone sills, a metal cornice <https://npgallery.nps.gov/GetAsset/7d8bec14-b8e6-4825-8cbb-eb827430c63e>
- **[croff1875]** G. B. Croff, Progressive American Architecture (1875). plates 73 and 80: a banking house in brick on a sandstone foundation; its rooms: Counting Room, Counter, Cashier's Office, Directors' Room, two vaults <https://archive.org/details/progressiveameri00crof>
- **[bicknell1881]** Modern Architectural Designs and Details (Bicknell & Comstock) (1881). plates 78 and 79: banking and office counters, desks, glass screens, bank rail (the plates' drawings not seen here: the scans' host is blocked) <https://archive.org/details/gri_33125007838127>
- **[chubb1875]** G. H. Chubb, Protection from Fire and Thieves (1875). pp. 57-67: strong-room walls, door, day gate, shelves, no lamp left inside, robbers tunnelling in; English practice <https://archive.org/details/protectionfromfi00chub>
- **[bolles1884]** A. S. Bolles, Practical Banking (1884). paying and receiving tellers, the bookkeeper, the cashier; the porter puts the books out of the vault each morning and back at night <https://archive.org/details/practicalbanki00boll>
- **[herring1867]** Herring, Fighting Fire for Twenty-Six Years (1867). fire safes with a banker's chest inside, their sizes <https://archive.org/details/fightingfirefort00herr>
- **[sargent1870]** James Sargent, bank locks (1870). combination dial locks for bank doors <https://archive.org/details/jamessargentsdes00sarg>
- **[cary1899]** Cary Safe Company catalogue (1899 (late: a size check only)). outside sizes and weights: 72 x 44 x 30 in, 4,200 lb <https://archive.org/details/1899carysafecatalogbuffalony>
- **[american1883]** American Desk Manufactory catalogue (1883). No. 18, a sloping-top high standing bookkeeper's desk, 3 to 8 ft; flat-top tables 4 to 5 ft <https://archive.org/details/illustratedcatal1883amer>
- **[apet1887]** Apet, illustrated catalogue of office desks (1887). No. 38 standing desk: 4 to 8 ft long, 2 ft 10 in wide <https://archive.org/details/illustratedcatal00apet>
- **[dornette1885]** Dornette, illustrated catalogue of office desks (1885). No. 21 standing desks, 4 to 8 ft; it furnishes banks <https://archive.org/details/illustratedcatal00jdor>
- **[fairbanks1889]** Fairbanks & Co. catalogue (January 1889 (late: a size check only)). copying presses: No. 11 takes a 10 x 13 in book on a 17 in base; stands with a 20 x 24 in top <https://archive.org/details/FairbanksAndCoCatalogueOfSteamSpecialtiesStdScales1889>
- **[barnum_wickets]** Builders' wire, iron and brass work (catalogue) (1890s (late: a size check only)). 'Tellers' wickets, for banks': 18 x 24, 21 x 27 and 24 x 30 in <https://archive.org/details/BuildersWireIronAndBrassWorkIronStairsFireEscapesSashBars>
- **[capital1895]** Capital City Ornamental Iron, Wire and Brass Works catalogue (1895 (late: a size check only)). wickets 18 x 27 in, bank railing, 5/16 in flat and round bars <https://archive.org/details/capital-city-ornamental-iron-wire-brass-works-1895>
