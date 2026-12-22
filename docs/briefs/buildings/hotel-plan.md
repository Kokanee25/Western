# The Salt Creek Hotel: the building plan (#2081)

Written by `tools/props/building_plan.py hotel` from `tools/props/building_plans/hotel.json` and `config/buildings/hotel.json`: edit the JSON and re-run, never this file. Its ChatGPT package: [`hotel-chatgpt.md`](hotel-chatgpt.md).

## The building

- **Keeper:** Hester Rudd, the landlady (H4: the Baron kept her on because the town trusts her; she is his employee); a clerk at the desk who is the Baron's own man (U4, proposed)
- **Trade:** the town's best hotel: fifteen rooms and the suite over the lobby, a small fine bar (the fine grade, S12), the ladies' parlour and a dining room for thirty-six; the railroad's men, the mine's, drummers and the Army's officers; the Baron's suppers (H7)
- **Grade:** the Baron's: the best in town by a long way (W4: the biggest building), dressed as well as money freighted on the railroad could dress it (H3): black walnut, marble tops, gilt and plate glass, brass, Brussels carpet and three-band paper downstairs and in the suite; the front rooms plain painted bedsteads and ingrain; the wing's back rooms still Cornelius's boarding house (U7)
- **Built / now:** 1877 (H2: Cornelius Rudd's plain mine hotel); rebuilt 1881 by the Baron (the 1881 in the pediment, H13) / 1882
- **Lot:** lot 10, `hotel` in config/valley.json: x 42.0 to 67.2 (25.2 m), the main block on its west 80 ft, the walk at 0.75 m (four easy steps), the open gallery over it as its roof
- **Size:** 24.384 m wide by 22.455 m deep, two storeys and a cellar; the kitchen wing (42 x 24 ft, two storeys) behind the east half [teller_nrhp] [paris_nrhp]
- The rooms are the spec's (layout A, #1226; `make_spec.py`), not re-planned here: this plan furnishes and lights them.
- Carpet and paper are the material library's, not props: Brussels carpet in 27 in strips (lobby, parlour, suite), ingrain in 36 in strips (the front rooms) [scissors1872]; three-band paper downstairs [nps_wallpaper].
- Not found in any catalogue read (so not placed as new props; kit stand-ins marked): a hotel safe, a sewing machine, a wine rack, a glazed china cupboard, a kitchen dresser, a whatnot, an iron or brass bedstead, copper pans, a pump and stone sink. Each waits for a period source.
- Point for the building lane: the wing reaches 22.46 m back, past valley.json's lot depth (20 m); the pad is dug to world z -33 (#2081).

**Canon** (fixed): H1-H2: the Baron owns it, by a hostile takeover: Cornelius built a plain mine hotel in 1877, died in 1879 owing on it; the Baron bought the note and took it. H3: his opulent showpiece: fine wood, a small fine bar, a kitchen, carpet and wallpaper, nice rooms, a cellar. H6: his ownership shows: his portrait (the lobby, here) and his best suite. H13: two storeys, painted clapboard in three colours, SALT CREEK HOTEL and 1881; the deep hall and the imperial stair in dark oak on a red runner; the parlour, the bar, the sample room, the dining room, the office; fifteen rooms, the suite among them; the kitchen wing. H14: the open gallery over the walk, built to be blown up. H10: crates of rifles in the cellar (the dressing marks them as freight; nothing says what's in them).

**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no fact): U4: the Baron's man at the desk (the chair outside the suite is his). U6: the staff and about twenty beds (the plan gives fifteen rooms' beds, the cook's cot). U7: the wing's back rooms as Cornelius's boarding house (their iron cots and pine). H9's locked room isn't placed: which room is U5's, Sean's.

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| walk | walk | 0, -2.44, 24.384, 0 | 24.38 x 2.44 | the porch: the walk at 0.75 m under the open gallery, four easy steps at the main doors; guests' chairs along the front |
| lobby | ground | 9.19, 0.1, 17.63, 8.54 | 8.44 x 8.44 | the walnut desk facing the main doors, the register, the key board behind it in the office's wall; settee and armchairs, spittoons; the arch on its two columns into the stair hall |
| office | ground | 14.68, 0.1, 17.63, 3 | 2.95 x 2.90 | the landlady's desk, the ledger, the safe (guests' valuables) |
| bar | ground | 17.73, 0.1, 24.284, 8.525 | 6.55 x 8.43 | small and fine: the walnut bar down the lane wall, the back bar's mirror, a few tables; its own street door; the trap to the beer cellar behind the bar |
| parlour | ground | 0.1, 0.1, 9.09, 8.525 | 8.99 x 8.43 | the ladies' parlour: the piano, settees and chairs in velvet, the centre table, the best carpet; the ladies' own door |
| dining | ground | 0.1, 8.625, 9.704, 15.14 | 9.60 x 6.52 | six tables of six on white linen, two sideboards, laid for supper ('Supper's at six. Late is cold.'); the serving pantry's swing doors in the back wall |
| grand_hall | ground | 9.804, 8.625, 17.02, 15.14 | 7.22 x 6.52 | the stair hall (#1226): the imperial stair up the middle to the half landing and its gilt mirror, the returns to the gallery, the skylight two floors up; under the landing the staff way from the back stair hall to the kitchen wing |
| stair_hall | ground | 17.12, 8.625, 20.07, 15.14 | 2.95 x 6.52 | the back stair, the back door from the yard, the way to the bar and through the staff way to the kitchen |
| sample | ground | 20.17, 8.625, 24.284, 15.14 | 4.11 x 6.52 | drummers' trunks open on long tables for the town's storekeepers; the lane door |
| hall | upper | 0.1, 6.15, 24.284, 8.525 | 24.18 x 2.38 | the upper hall, 80 ft: a runner, a lamp every few doors, open on the gallery over the arch |
| gallery | upper | 9.81, 8.625, 17.02, 9.65 | 7.21 x 1.03 | the gallery over the arch (#1226): the returns arrive at its ends, its rail over the well; the chandelier hung from the skylight's curb |
| passage_up | upper | 8.584, 8.625, 9.704, 15.14 | 1.12 x 6.52 | the passage back into the wing (the old bath's strip) |
| room_1 | upper | 21.39, 0.1, 24.284, 6.05 | 2.89 x 5.95 | a front room onto the gallery |
| room_2 | upper | 18.34, 0.1, 21.29, 6.05 | 2.95 x 5.95 | a front room onto the gallery |
| room_3 | upper | 15.29, 0.1, 18.24, 6.05 | 2.95 x 5.95 | a front room onto the gallery |
| room_5 | upper | 0.1, 0.1, 3.91, 6.05 | 3.81 x 5.95 | a front room onto the gallery |
| room_4 | upper | 4.01, 0.1, 7.87, 6.05 | 3.86 x 5.95 | room 4, dressed: a brass bed, washstand, wardrobe |
| suite_parlour | upper | 11.63, 0.1, 15.19, 6.05 | 3.56 x 5.95 | the best suite's parlour: the French doors to the gallery, the writing table (Rourke's letter) |
| suite_bed | upper | 7.97, 0.1, 11.53, 6.05 | 3.56 x 5.95 | the suite's bedroom: the carved walnut bedstead |
| room_6 | upper | 20.17, 8.625, 24.284, 15.14 | 4.11 x 6.52 | a back room: an iron bed, washstand, chair |
| back_stair_up | upper | 17.12, 8.625, 20.07, 15.14 | 2.95 x 6.52 | the back stair's head |
| landlady_sit | upper | 4.32, 8.625, 8.484, 15.14 | 4.16 x 6.52 | her sitting room: her husband's photograph, the sewing machine, the account books (#1226: its back window now looks into the wing; lit from the hall's transom) |
| landlady_bed | upper | 0.1, 8.625, 4.22, 15.14 | 4.12 x 6.52 | her bedroom |
| beer_cellar | cellar | 17.73, 3.298, 23.914, 10.92 | 6.18 x 7.62 | kegs on stillage, the bulkhead to the lane, the trap's stair down from behind the bar; the drift's door in the west wall |
| stores | cellar | 10.004, 3.298, 17.63, 8.525 | 7.63 x 5.23 | potatoes and onions in bins, flour in barrels, hams hung, crocks, canned goods by the case |
| passage_cellar | cellar | 10.004, 8.625, 17.63, 10.92 | 7.63 x 2.29 | the passage across to the back rooms |
| coal | cellar | 20.17, 11.02, 23.914, 14.77 | 3.74 x 3.75 | coal off the railroad for the range and the stoves |
| ice_room | cellar | 17.12, 11.02, 20.07, 14.77 | 2.95 x 3.75 | ice cut on the creek in winter in sawdust, meat hung, the milk and butter |
| wine_room | cellar | 10.004, 11.02, 17.02, 14.77 | 7.02 x 3.75 | locked, racked: claret, champagne, port, brandy, whisky in the wood; the Baron's own bin; (#1226) the kitchen wing's cellar stair comes in through its back wall |
| back_hall | ground | 9.939, 15.29, 12.702, 22.455 | 2.76 x 7.16 | the back hall: the yard door, the cellar stair down to the wine room, the staff way's door into the main block; boots, the woodbox, the ice tongs |
| store | ground | 7.097, 15.29, 9.839, 18.85 | 2.74 x 3.56 | the store pantry: flour and sugar barrels, the coffee mill, crocks, the day's meat on hooks |
| cook | ground | 7.097, 18.95, 9.839, 22.455 | 2.74 x 3.50 | the cook's room: a cot, his chest, his Sunday coat on a nail |
| serving | ground | 3.037, 15.29, 6.997, 18.268 | 3.96 x 2.98 | the serving pantry: the china and glass in glazed cupboards, the hot closet, the swing doors either side |
| scullery | ground | 0.1, 15.29, 2.937, 18.268 | 2.84 x 2.98 | the scullery: the pump and the stone sink, the dish tubs, the slop pail |
| kitchen | ground | 0.1, 18.368, 6.997, 22.455 | 6.90 x 4.09 | the kitchen: the hotel range on the back wall, the deal table, the dresser, copper on the wall; its lane door |
| room_9 | upper | 9.804, 15.29, 12.702, 18.85 | 2.90 x 3.56 | room 9, a cheap room |
| bath | upper | 9.804, 18.95, 12.702, 22.455 | 2.90 x 3.50 | the bath room: a tin tub, water carried up the back stair; the linen press |
| corridor | upper | 8.584, 15.29, 9.704, 22.455 | 1.12 x 7.16 | the wing's corridor, on from the passage; the cross passage to rooms 10 to 12 |
| room_10 | upper | 4.32, 15.29, 8.484, 18.35 | 4.16 x 3.06 | room 10, a cheap room |
| room_11 | upper | 0.1, 15.29, 4.22, 18.35 | 4.12 x 3.06 | room 11, a cheap room |
| room_12 | upper | 0.1, 19.45, 8.484, 22.455 | 8.38 x 3.00 | room 12, over the range: warm and cheap |

**Use (the material layers' numbers, as saloon B's §3):**

| Room | traffic | smoking | damp | clean | Why |
| --- | --- | --- | --- | --- | --- |
| walk | 0.8 | 0.6 | 0.2 | 0.6 | guests and loafers on the chairs; swept each morning |
| lobby | 0.9 | 0.6 | 0.1 | 0.9 | everyone in and out; the rug swept at six |
| bar | 0.6 | 0.9 | 0.2 | 0.8 | cigars every evening; no sawdust (it's the hotel's) |
| parlour | 0.2 | 0.0 | 0.0 | 0.9 | the ladies' room: no smoking |
| dining | 0.7 | 0.2 | 0.2 | 0.85 | three meals a day for forty |
| kitchen | 0.6 | 0.8 | 0.6 | 0.5 | the range's smoke and grease from five in the morning |
| room_12 | 0.2 | 0.5 | 0.1 | 0.4 | the cheapest room, over the range |

## The set list, room by room

Sizes in cm (width x depth x height). Place: building metres (x, z) from the front-left corner, z into the building; facing in degrees as the specs' (0 = its front to +z). Kit: what exists in `assets/props/kit/` (PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.

### walk

the porch: the walk at 0.75 m under the open gallery, four easy steps at the main doors; guests' chairs along the front

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| porch_chairs | the porch's chairs: a guest sits and watches Main Street | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 8 | along the front wall either side of the main doors, backs to the wall | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| porch_spittoons | a spittoon between the chairs | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | between the chairs | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |

### lobby

the walnut desk facing the main doors, the register, the key board behind it in the office's wall; settee and armchairs, spittoons; the arch on its two columns into the stair hall

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| desk | the desk: the register on it, the clerk behind it, the brass rail guests lean on | 244 x 76 x 107 | black walnut carcass of raised panels on a plinth, a walnut top with a moulded edge, a brass rail on turned brass standards along its front; oiled and varnished walnut gone dark; the brass polished | a year of elbows: the varnish worn dull along the top's front edge and round the register, the rail bright where hands go, boot scuffs on the plinth | 1 | (15, 4.2), facing 90 | **new** (`hotel_desk`) | members: walnut panels crack along their grain (WoodFracture), the top splits along its boards, the brass rail bends and comes off its standards | [amdesk1883] [teller_nrhp] |
| register | the register on its sloped stand: guests sign it, the Baron's man reads it | 76 x 46 x 20 | a walnut counter desk with a sloped lid covered in enamelled cloth; the register book open on it, a pen and inkwell; oiled walnut, black enamelled cloth; the book's leather spine | the cloth rubbed through at the front edge; ink spots; the book a third full | 1 | on the desk's top, facing the doors | **new** (`hotel_register`) | members: the walnut box cracks along its grain; the book is cloth (falls, scatters no pages) | [amdesk1883] [brimfield1883] |
| bell | the desk's bell: a drummer rings it, the clerk comes | 10 x 10 x 8 | a nickel-plated bell dome on a cast-iron base, a plunger on top; nickel plate, the base japanned black | the plunger worn bright, the plate dulled by fingers | 1 | on the desk by the register | **new** (`call_bell`) | solid: a loose prop; it rings when struck or knocked off | [sargent1877] |
| keys | the key board behind the desk: a hook and a brass number for each of the fifteen rooms, a pigeonhole over each for letters | 122 x 13 x 91 | walnut board with a moulded frame, fifteen pigeonholes in three rows, a brass hook and a plated number plate under each; varnished walnut; plated numbers | the varnish dark round the hooks where hands reach; two hooks empty (rooms out) | 1 | on the office's partition behind the desk | **new** (`key_board`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [vajen1884] |
| chandelier | the room's chandelier: four kerosene lamps on brass arms, glass globes, prisms; lit and filled by the maids each evening | 86 x 86 x 145 | cast and spun brass: a centre stem from a ceiling hook, four arms, four brass founts with burners and chimneys, etched glass globes, cut-glass prisms on the rim; lacquered brass; clear and etched glass | the lacquer gone in patches, soot on the chimneys' tops, a prism or two missing | 1 | (13.41, 4.32): hung from the plaster rose in the lobby's middle | **new** (`chandelier_4`) | its glass a GlassProp (globes, chimneys and prisms shatter), the brass bends; a shot or blast drops it on its chain and spills burning oil (#1146: oil on carpet burns) | [cornelius1876] [amerbelgian1890] |
| hats | the lobby's hat and coat rack: drummers' hats, a stranger's gunbelt | 107 x 46 x 213 | solid brass corrugated tubing, hooks, a French plate mirror in the middle, an umbrella pan; lacquered brass | the lacquer worn off the hooks | 1 | (9.6, 0.6) | **new** (`hall_stand`) | solid metal bends; its mirror a GlassProp | [matthews1886] |
| settees | a settee for waiting guests (the kit's walnut settee until the parlour suite comes) | 132 x 58 x 98 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | against the parlour wall | in the kit (`settee`, in_game; hotel, undertaker) | 5 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| spittoons | for the chewers | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | by the desk and the settees | in the kit (`brass_spittoon`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [si_spittoon] |
| clock | the clock the stage and the train are timed by | 50 x 18 x 103 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the office's partition over the key board | in the kit (`wall_clock`, kit only; hotel, saloon_b) | 16 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| portrait | the Baron's portrait over the desk (H6: his ownership shows in the building) | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | over the key board | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| fern | a fern on its stand by the arch | 36 x 36 x 112 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | either side of the arch | in the kit (`flower_stand`, in_game; hotel, undertaker) | 2 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| tariff | the rates and rules every guest reads | 79 x 5 x 102 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.61, 5.3), facing 270: on the bar's wall by the desk | in the kit (`hotel_tariff`, in_game; placed nowhere yet) | 6 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [palmer1873] [rice1879] |
| annunciator | the rooms' bell pulls: which room wants the maid | 73 x 13 x 69 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.2, 3.08), facing 0: on the office's partition behind the desk | in the kit (`service_annunciator`, in_game; placed nowhere yet) | 8 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [ostrander1882] |
| ore_case | the Baron's advertisement: ore from the district's mines | 110 x 110 x 183 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.5, 6.4), facing 0: in the open floor off the doors' way to the stair | in the kit (`ore_cabinet`, in_game; placed nowhere yet) | 39 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [case1880] |
| bag | a guest's luggage waiting for the boy | 49 x 25 x 25 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.5, 5.4), facing 90: by the settee | in the kit (`gladstone_bag`, in_game; placed nowhere yet) | 1 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gladstone1880] |
| hat_case | with the bag | 36 x 31 x 24 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.5, 7.42), facing 90: by the settee | in the kit (`hat_case`, in_game; placed nowhere yet) | 2 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [hatcase] |
| room_keys | the rooms' keys on their hooks | 5 x 1 x 18 | iron key, brass tag; stamped number | bright where thumbs rub | 10 | on the key board behind the desk | **new** (`room_key`) | solid (one rigid piece) | [hotelkey] |

- *desk:* No hotel counter's size was found in a catalogue: 8 ft (amdesk1883's longest flat office table) long, the counter's 42 in height inferred from a man standing to write; the counter desk on it is amdesk1883's (hotel_register).

- *register:* amdesk1883 No. 000: the counter desk in 2 ft 6 in; the register's leaves as Brimfield's 1883 (234 leaves).

- *keys:* Its size isn't in any catalogue read (inferred: fifteen 8 in pigeonholes); the plated hotel numbers are Vajen & New's.

- *chandelier:* No kerosene chandelier with sizes was found: Cornelius 1876's gas four-light (57 in long, 34 in spread) gives the proportions; the founts and chimneys are American Belgian Lamp 1890's (9-10 in). Becomes a lamps.kit entry (hang) once in the kit.

- *room_keys:* Reviewed 2026-12-22: made as 7; the hotel has rooms 1-6 and 9-12, no 7 or 8.

### office

the landlady's desk, the ledger, the safe (guests' valuables)

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| desk | the landlady's desk: the ledger, the mail | 140 x 81 x 120 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | against the lane wall | in the kit (`roll_top_desk`, kit only; doctor, undertaker) | 42 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| safe | the guests' valuables (a safe waits for a source) | 61 x 39 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | under the desk | in the kit (`strongbox`, in_game; saloon_b) | 10 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| ledger | the hotel's ledger | 26 x 36 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`ledger_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ink | pen and ink | 10 x 20 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`ink_set`, kit only; store) | 1 members, glass (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair | her chair | 41 x 41 x 89 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | at the desk | in the kit (`bentwood_chair`, kit only; doctor) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| iron_safe | the house's money and the guests' valuables | 67 x 62 x 96 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15.15, 0.52), facing 0: in the front corner behind the desk | in the kit (`hotel_safe`, in_game; placed nowhere yet) | 4 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [butler1886] |

### bar

small and fine: the walnut bar down the lane wall, the back bar's mirror, a few tables; its own street door; the trap to the beer cellar behind the bar

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bar | the small fine bar: two kit sections down the lane wall (the spec's fixtures) | 314 x 86 x 110 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | the spec's `fixtures` (2.0 and 5.0 m along the lane wall) | in the kit (`bar`, kit only; hotel, railroad_saloon, saloon, saloon_b) | 15 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| back_bar | the back bar's two sections with their mirrors | 272 x 53 x 308 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | the spec's `fixtures` | in the kit (`back_bar`, kit only; hotel, saloon, saloon_b) | 37 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| decanters | the fine grade (S12) in cut-glass decanters on the back bar | the kit's | the kit's | the kit's (the building's wear layers age it) | 6 | on the back bar | in the kit (`decanter`, kit only; saloon_b) | as its kit file says (shatters) |  |
| wine | claret and champagne | the kit's | the kit's | the kit's (the building's wear layers age it) | 8 | on the back bar | in the kit (`wine_bottle`, kit only; placed nowhere yet) | as its kit file says (shatters) |  |
| glasses | glasses | the kit's | the kit's | the kit's (the building's wear layers age it) | 12 | on the back bar and the bar | in the kit (`shot_glass`, kit only; saloon_b) | as its kit file says (shatters) |  |
| tables | a few small tables | 90 x 90 x 75 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | along the front windows | in the kit (`saloon_table_v4`, kit only; placed nowhere yet) | 12 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chairs | bentwood chairs at the tables | 41 x 41 x 89 (kit) | the kit's | the kit's (the building's wear layers age it) | 9 | round the tables | in the kit (`bentwood_chair`, kit only; doctor) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| spittoons | for the bar's men | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | along the bar's foot | in the kit (`brass_spittoon`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [si_spittoon] |
| lamps | two hanging lamps with shades (the brief's) | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | (21.01, 3.05) | in the kit (`hanging_lamp_shaded`, kit only; saloon_b) | as its kit file says (shatters) |  |

### parlour

the ladies' parlour: the piano, settees and chairs in velvet, the centre table, the best carpet; the ladies' own door

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sofa | the parlour's sofa: ladies sit, a drummer is turned out of it | 178 x 70 x 100 | a walnut frame, carved crest, a two-back sofa, upholstered in plush (velvet), buttoned, a fringe; oiled walnut; red plush in the lobby and the suite, green in the ladies' parlour | the green plush flattened on the seat's front | 1 | against the back wall, facing the windows | **new** (`parlour_sofa`) | members: the walnut frame cracks along its grain; the upholstery is cloth | [dbhpower] |
| armchairs | the gentleman's chair of the suite | 70 x 70 x 105 | a walnut frame, carved crest, the seat and back upholstered in plush; oiled walnut, plush to match its sofa | the arms' fronts rubbed bald | 2 | either side of the centre table | **new** (`parlour_armchair`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [dbhpower] |
| table | the centre table: the album, a lamp, ladies' sewing | 79 x 61 x 71 | a walnut table on a carved pedestal and four splayed feet, an oval white marble top; oiled walnut, honed marble | glass rings on the marble, the feet scuffed | 1 | (4.59, 4.31) | **new** (`centre_table_marble`) | the walnut cracks along its grain; the marble top breaks across | [cooperhall1873] [mason1881] |
| pier | the pier glass: the gilt mirror on its marble slab between the windows (and at the stair's half landing) | 66 x 30 x 203 | French plate glass in a gilt moulded frame, on a base with a marble slab; gold gilt, white marble | the gilt rubbed on the frame's corners, the silvering foxed at the bottom edge | 1 | between the two front windows | **new** (`pier_mirror`) | GlassProp: the plate cracks and shatters; the gilt frame's wood splits | [rice1879] |
| piano | the parlour's piano: a big old square one, freighted in second-hand | 223 x 118 x 96 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2, 7.91), facing 180: against the back wall | in the kit (`square_piano`, in_game; placed nowhere yet) | 13 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [met_piano1853] |
| stool | its stool | 37 x 37 x 54 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2, 6.99), facing 0: at the piano | in the kit (`hotel_piano_stool`, in_game; placed nowhere yet) | 6 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [stool1880] |
| chandelier_p | the parlour's light until the chandelier is placed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.59, 4.31) | in the kit (`hanging_lamp`, kit only; barber, church, railroad_saloon, saloon_b, store) | as its kit file says (shatters) |  |
| drapes | velvet drapes on brass poles over lace | 188 x 5 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | at the two front windows | in the kit (`drapes_tied_wide`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| fern | the parlour's palm | 64 x 64 x 143 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.35, 0.85), facing 0: in the corner by the window | in the kit (`parlour_palm`, in_game; placed nowhere yet) | 3 members, stone (KitProp: knocked, tipped and thrown; metal doesn't crack) | [met_stand1880] |
| pictures | prints in gilt frames | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the lane wall | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| album | the album on the centre table | 30 x 24 x 12 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the centre table | in the kit (`book_stack`, kit only; doctor) | 3 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| mantel | the room's centre: shut for the summer behind its iron front | 168 x 68 x 119 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.1, 5.6), facing 90: on the alley wall between its windows | in the kit (`parlour_mantel`, in_game; placed nowhere yet) | 15 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [chaswilliams1880] |
| mantel_clock | the time, for the ladies | 30 x 13 x 25 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.27, 5.6), facing 90: on the mantel's middle | in the kit (`mantel_clock`, in_game; placed nowhere yet) | 5 members, stone (KitProp: knocked, tipped and thrown; metal doesn't crack) | [ingraham1881] |
| bronzes | the pair on the mantel | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | either end of the mantel | in the kit (`bronze_ornaments`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [ingraham1881] |
| fire_screen | hides the summer front | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.62, 5.6), facing 90: before the mantel | in the kit (`fire_screen`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [folding_guard] |
| fire_irons | for the winter's fire | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.42, 6.6), facing 90: at the mantel's side | in the kit (`fire_irons`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [lassetter1879] |
| scuttle | the coal, half full since April | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.5, 4.5), facing 90: at the mantel's other side | in the kit (`coal_scuttle`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [scuttle1880] |
| hearth_rug | before the mantel | 107 x 151 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.4, 5.6), facing 0: before the mantel | in the kit (`parlour_rug`, in_game; placed nowhere yet) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [met_rug] |
| tea | tea for the ladies and for whoever the Baron wants charmed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.59, 4.31), facing 0: on the centre table | in the kit (`silver_tea_service`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [meriden1883] |
| flowers | the house's one vase of flowers | 25 x 25 x 49 | a silver-plated vase, late-June garden flowers; chased plate; petals and leaves matt, thin | plate rubbed at the foot; a petal or two dropped | 1 | on the piano | **new** (`floral_centrepiece`) | solid (one rigid piece) | [mappin1881] |

- *sofa:* dbhpower's seven-piece suit (a square-arm two-back sofa, a gentleman's chair, a rocker, four chairs); its lounge 5 ft 10 by 23 in sets the length; the height inferred.

- *armchairs:* No size printed; scaled to its sofa.

- *flowers:* Reviewed 2026-12-22: the tulips are faceted and papery, and tulips are over by late June.

### dining

six tables of six on white linen, two sideboards, laid for supper ('Supper's at six. Late is cold.'); the serving pantry's swing doors in the back wall

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tables | a table of six, laid for supper on white linen | 183 x 112 x 74 | an oval extension table in ash, on turned legs, a white linen cloth to the floor's edge; oiled ash; starched linen | the linen fresh each day, a gravy stain by supper's end | 6 | two rows of three across the room | **new** (`dining_table_6`) | members: ash along its grain; the cloth drags its setting off when pulled | [collin1883] [mason1881] |
| covers | one cover laid for supper: a white china plate, a silver-plated knife, fork and spoon, a tumbler, a napkin | 60 x 40 x 15 | white ironstone china, silver plate, pressed glass, a linen napkin; glazed white china; plated silver | the plate's glaze crazed, the plating worn at the handles | 36 | six to a table | **new** (`place_setting`) | GlassProp: the plate and glass chip and shatter; the plate's metal solid | [teller_nrhp] [paris_nrhp] |
| chairs | a chair to each place | 43 x 48 x 87 (kit) | the kit's | the kit's (the building's wear layers age it) | 32 | six round the end tables, five round the rest | in the kit (`dining_chair`, in_game; placed nowhere yet) | 14 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [wanamaker1887] [si_chair] |
| sideboards | the dining room's sideboard: the silver, the decanters, the lamps on it | 122 x 56 x 178 | black walnut, a marble slab top, a mirrored back with shelves and a carved crest, drawers and two doors below; varnished walnut, dark Le Panto marble | the marble ringed, the drawers' pulls worn bright | 2 | against the lane wall and the stair hall wall | **new** (`sideboard`) | members: walnut along its grain; the marble breaks across; its mirror a GlassProp | [dbhpower] |
| chandeliers | the room's chandelier: four kerosene lamps on brass arms, glass globes, prisms; lit and filled by the maids each evening | 86 x 86 x 145 | cast and spun brass: a centre stem from a ceiling hook, four arms, four brass founts with burners and chimneys, etched glass globes, cut-glass prisms on the rim | the lacquer gone in patches, soot on the chimneys' tops, a prism or two missing | 2 | over the two rows' middles | **new** (`chandelier_4`) | its glass a GlassProp (globes, chimneys and prisms shatter), the brass bends; a shot or blast drops it on its chain and spills burning oil (#1146: oil on carpet burns) | [cornelius1876] [amerbelgian1890] |
| stag | a stag's head over the sideboard (the brief's 'prints, a stag's head') | 36 x 38 x 51 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | over the lane wall's sideboard | in the kit (`deer_head`, in_game; saloon_b) | 4 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| prints | prints | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the walls | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| clock | the clock that rings supper at six | 50 x 18 x 103 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | over the serving pantry's swing doors | in the kit (`wall_clock`, kit only; hotel, saloon_b) | 16 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| castors | vinegar, oil, mustard, pepper, cayenne | the kit's | the kit's | the kit's (the building's wear layers age it) | 6 | in the middle of each table | in the kit (`silver_castor`, in_game; placed nowhere yet) | as its kit file says (shatters) | [meriden1883] |
| compotes | apples and pears | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | on every other table | in the kit (`fruit_compote`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_compote] |
| napkins | the regulars' napkins in their rings | the kit's | the kit's | the kit's (the building's wear layers age it) | 32 | by each cover | in the kit (`napkin_ring`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [rings1880] |
| goblets | for the wine and the ice water | the kit's | the kit's | the kit's (the building's wear layers age it) | 32 | by each cover | in the kit (`wine_goblet`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_goblet] |
| tureen | the soup | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.42, 11.65), facing 90: on the first sideboard | in the kit (`silver_soup_tureen`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [met_tureen] |
| dish | the roast, covered | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.42, 12.2), facing 90: on the first sideboard | in the kit (`covered_dish`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [mappin1881] |
| ice_water | ice water: the hotel's boast in July | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 12), facing 270: on the second sideboard | in the kit (`ice_pitcher`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [si_icepitcher] |
| cake | the day's cake | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 11.55), facing 270: on the second sideboard | in the kit (`cake_stand`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [mappin1881] |
| cooler | the Baron's champagne on the cellar's ice | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 12.4), facing 270: on the second sideboard | in the kit (`wine_cooler`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [met_cooler] |
| china | the good china, locked | 107 x 41 x 221 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.48, 13.9), facing 270: against the stair hall's wall | in the kit (`china_cabinet`, in_game; placed nowhere yet) | 21 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [dbhpower] [wanamaker1887] |
| china_stock | the good china itself | the kit's | the kit's | the kit's (the building's wear layers age it) | 6 | on the china cabinet's shelves | in the kit (`porcelain_group`, in_game; placed nowhere yet) | as its kit file says (shatters) | [wanamaker1887] |
| candelabra | candlelight for the Baron's table | 37 x 16 x 56 | silver plate; three wax tapers; bright plate gone soft; ivory wax | wax runs on the drip pans, tarnish in the scrolls | 2 | on the first sideboard's ends | **new** (`candelabrum`) | solid (one rigid piece) | [met_candelabrum] |

- *tables:* Collin 1883 No. 31: the oval extension table, its bed 44 in, opened to 6 ft for six; its height isn't printed (29 in inferred).

- *covers:* The hotel brief's 'white linen, silver plate' (hotel.md §7, from the two nominations); no catalogue was read for china.

- *sideboards:* dbhpower No. 24: 48 x 70 in (length and height), walnut with Italian or Le Panto marble; its depth inferred.

- *candelabra:* Reviewed 2026-12-22: three empty sockets, so it can't be lit or read as in use.

### grand_hall

the stair hall (#1226): the imperial stair up the middle to the half landing and its gilt mirror, the returns to the gallery, the skylight two floors up; under the landing the staff way from the back stair hall to the kitchen wing

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| newels | the stair's newel lamp: a figure in bronze holding a lamp on each of the imperial stair's two newels | 40 x 40 x 110 | a cast spelter figure bronzed, holding up a brass fount and burner under a glass shade; on a round base fixed to the newel cap; bronzed spelter, lacquered brass, frosted glass | the bronzing rubbed bright on the base where hands pass going up | 2 | on the two newels at the stair's curtail steps | **new** (`newel_lamp`) | the shade a GlassProp; the figure solid metal; its oil spills when knocked down | [amerbelgian1890] |
| landing_mirror | the pier glass: the gilt mirror on its marble slab between the windows (and at the stair's half landing) | 66 x 30 x 203 | French plate glass in a gilt moulded frame, on a base with a marble slab | the gilt rubbed on the frame's corners, the silvering foxed at the bottom edge | 1 | on the back wall over the half landing (the gilt mirror of the spec's use) | **new** (`pier_mirror`) | GlassProp: the plate cracks and shatters; the gilt frame's wood splits | [rice1879] |
| spittoon | a spittoon at the stair's foot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | beside the east newel | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| tall_clock | strikes the hours for the whole house | 52 x 29 x 217 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.96, 11.1), facing 90: against the dining room's wall under the stair's return | in the kit (`tall_clock`, in_game; placed nowhere yet) | 13 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [met_clock] |
| runner | the grand stair's red runner (CANON H13), a step at a time so each goes with its tread | 118 x 25 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 12 | up the centre flight | in the kit (`stair_runner_step`, in_game; placed nowhere yet) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [rods] |
| brackets | the public rooms' wall lamps, in place of the plain reflector lamps: here, the lobby, the parlour, the dining room, the hall upstairs, the gallery and the suite | the kit's | the kit's | the kit's (the building's wear layers age it) | 9 | at the spec's own lamp places (make_spec.py `lamps.kit`) | in the kit (`bracket_lamp`, in_game; hotel) | as its kit file says (shatters) | [bracketlamp] |

- *newels:* No newel lamp's size was found (inferred from the founts' 9-10 in); Sean's picture of the lobby (2026-11-24) asked for the statue newel.

### stair_hall

the back stair, the back door from the yard, the way to the bar and through the staff way to the kitchen

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pegs | the staff's coats | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the back door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| mop | the maids' mop and bucket | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the back stair | in the kit (`mop_bucket`, kit only; placed nowhere yet) | as its kit file says (bucket) |  |
| broom | a broom | 32 x 40 x 144 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | under the back stair | in the kit (`broom`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### sample

drummers' trunks open on long tables for the town's storekeepers; the lane door

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tables | the drummers' long tables (the kit's plain table) | 140 x 80 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | down the middle | in the kit (`table`, kit only; doctor, harlan_cabin, line_shack, railroad_saloon, saloon_b, store, undertaker) | 5 members, dark_trim (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| trunks | drummers' trunks open on the floor | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | by the lane door | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| crates | sample cases | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | under the tables | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chairs | chairs for the storekeepers | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 4 | round the tables | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### hall

the upper hall, 80 ft: a runner, a lamp every few doors, open on the gallery over the arch

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| prints | prints along the hall | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | on the back wall between doors | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair | a chair outside the suite (the Baron's man sits there, U4) | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the suite's door | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| door_plates | the guest doors' plates and knobs | the kit's | the kit's | the kit's (the building's wear layers age it) | 10 | on each guest door (the doors' own hardware: placed when a door takes it) | in the kit (`door_furniture`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [russell1870] |
| door_numbers | each guest room's number | 8 x 1 x 6 | white enamel oval in a brass bezel; black numeral, gloss enamel | a chip at a screw, brass dulled | 10 | on each guest door at eye height | **new** (`door_number`) | solid (one rigid piece) | [doornumber] |

- *door_numbers:* Reviewed 2026-12-22: made as 7; the hotel has rooms 1-6 and 9-12, no 7 or 8.

### gallery

the gallery over the arch (#1226): the returns arrive at its ends, its rail over the well; the chandelier hung from the skylight's curb

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| well_chandelier | the room's chandelier: four kerosene lamps on brass arms, glass globes, prisms; lit and filled by the maids each evening | 86 x 86 x 145 | cast and spun brass: a centre stem from a ceiling hook, four arms, four brass founts with burners and chimneys, etched glass globes, cut-glass prisms on the rim | the lacquer gone in patches, soot on the chimneys' tops, a prism or two missing | 1 | hung from the skylight's curb over the well | **new** (`chandelier_4`) | its glass a GlassProp (globes, chimneys and prisms shatter), the brass bends; a shot or blast drops it on its chain and spills burning oil (#1146: oil on carpet burns) | [cornelius1876] [amerbelgian1890] |

### passage_up

the passage back into the wing (the old bath's strip)

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

### room_1

a front room onto the gallery

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | a guest room's bed: a plain bedstead for the front rooms | 132 x 198 x 150 | hardwood bedstead with turned posts and a panelled headboard, slats; painted (a brown grained finish) or varnished ash | the paint chipped on the posts' feet where the broom hits | 1 | headboard to the hall wall | **new** (`cottage_bedstead`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [collin1883] |
| washstand | washstand (the kit's painted pine) | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | coat pegs (no wardrobe in the front rooms) | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *bed:* Collin 1883: full size 4 ft 2 in slat measure, 3 ft 0 to 6 ft 2 high (the front rooms' 4 ft 11). No iron or brass bedstead with sizes was found, so the brief's brass bed waits for a source.

### room_2

a front room onto the gallery

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | a guest room's bed: a plain bedstead for the front rooms | 132 x 198 x 150 | hardwood bedstead with turned posts and a panelled headboard, slats | the paint chipped on the posts' feet where the broom hits | 1 | headboard to the hall wall | **new** (`cottage_bedstead`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [collin1883] |
| washstand | washstand (the kit's painted pine) | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | coat pegs (no wardrobe in the front rooms) | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### room_3

a front room onto the gallery

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | a guest room's bed: a plain bedstead for the front rooms | 132 x 198 x 150 | hardwood bedstead with turned posts and a panelled headboard, slats | the paint chipped on the posts' feet where the broom hits | 1 | headboard to the hall wall | **new** (`cottage_bedstead`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [collin1883] |
| washstand | washstand (the kit's painted pine) | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | coat pegs (no wardrobe in the front rooms) | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### room_5

a front room onto the gallery

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | a guest room's bed: a plain bedstead for the front rooms | 132 x 198 x 150 | hardwood bedstead with turned posts and a panelled headboard, slats | the paint chipped on the posts' feet where the broom hits | 1 | headboard to the hall wall | **new** (`cottage_bedstead`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [collin1883] |
| washstand | washstand (the kit's painted pine) | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | coat pegs (no wardrobe in the front rooms) | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### room_4

room 4, dressed: a brass bed, washstand, wardrobe

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | a guest room's bed: a plain bedstead for the front rooms | 132 x 198 x 150 | hardwood bedstead with turned posts and a panelled headboard, slats | the paint chipped on the posts' feet where the broom hits | 1 | headboard to the hall wall | **new** (`cottage_bedstead`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [collin1883] |
| wardrobe | the wardrobe: a guest's coats and his trunk's contents | 140 x 56 x 229 | black walnut, two doors with burl panels, a cornice, a drawer below; varnished walnut | the doors' edges worn by hands, a key in the lock | 1 | against the suite's wall | **new** (`wardrobe`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [wanamaker1887] |
| washstand | washstand | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | under the bed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`hotel_chamber_pot`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_pot] |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| trunk | a rich guest's trunk | 78 x 41 x 55 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.2, 3), facing 180: at the bed's foot | in the kit (`hotel_trunk`, in_game; placed nowhere yet) | 6 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [trunk1875] |
| lamp | a lamp on the washstand | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`oil_lamp`, in_game; harlan_cabin, line_shack, saloon_b, store) | as its kit file says (shatters) |  |

- *wardrobe:* Wanamaker 1887: 4 ft 7 in wide; its height and depth inferred (7 ft 6, 22 in).

### suite_parlour

the best suite's parlour: the French doors to the gallery, the writing table (Rourke's letter)

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| writing | the suite's writing table: Rourke's letter on the hotel's paper (S7) | 122 x 69 x 76 | walnut, a top inlaid with billiard cloth, a centre drawer and seven side drawers; oiled walnut, green cloth | ink spots on the cloth, a cigar burn on the edge | 1 | by the French doors to the gallery | **new** (`writing_table`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [dbhpower] |
| sofa | the parlour's sofa: ladies sit, a drummer is turned out of it | 178 x 70 x 100 | a walnut frame, carved crest, a two-back sofa, upholstered in plush (velvet), buttoned, a fringe | the crimson plush hardly sat on | 1 | against the hall wall | **new** (`parlour_sofa`) | members: the walnut frame cracks along its grain; the upholstery is cloth | [dbhpower] |
| armchairs | the gentleman's chair of the suite | 70 x 70 x 105 | a walnut frame, carved crest, the seat and back upholstered in plush | the arms' fronts rubbed bald | 2 | by the sofa | **new** (`parlour_armchair`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [dbhpower] |
| table | the centre table: the album, a lamp, ladies' sewing | 79 x 61 x 71 | a walnut table on a carved pedestal and four splayed feet, an oval white marble top | glass rings on the marble, the feet scuffed | 1 | (13.41, 3.08) | **new** (`centre_table_marble`) | the walnut cracks along its grain; the marble top breaks across | [cooperhall1873] [mason1881] |
| drapes | the Baron's window onto the gallery | 200 x 4 x 4 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.41, 0.1), facing 0: at the French doors | in the kit (`velvet_curtains`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [portieres] |
| decanter | the Baron's claret | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (13.3, 3), facing 0: on the centre table | in the kit (`cut_decanter`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_decanter] |
| ink | for the letters he writes (Rourke's, S7) | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (14.85, 3), facing 270: on the writing table | in the kit (`inkstand`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_ink] |
| pictures | pictures in gilt frames | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the walls | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### suite_bed

the suite's bedroom: the carved walnut bedstead

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | the suite's bed: the carved walnut bedstead with its high headboard | 145 x 203 x 213 | black walnut, a high carved headboard with burl panels and a crest, a low footboard, side rails, slats; varnished walnut | the varnish clouded at the footboard's top where hands rest | 1 | headboard to the hall wall | **new** (`carved_bedstead`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [fritter1885] [lewisburg] [cooperhall1873] |
| dresser | the bureau: a marble top, drawers, a swing glass | 117 x 56 x 173 | black walnut, three long drawers, a white marble top, a mirror 24 x 20 in on carved standards, brass bar handles; varnished walnut, Italian marble | the marble ringed by a lamp's foot, the handles bright | 1 | against room 4's wall | **new** (`marble_dresser`) | members: walnut along its grain; the marble breaks across; the glass a GlassProp | [dbhpower] [lewisburg] |
| washstand | the suite's washstand: bowl and pitcher on marble, the towel bars | 91 x 48 x 76 | black walnut, a marble top and splash back, a drawer and two doors, towel bars at the ends; varnished walnut, white marble | water stains on the marble, the doors' feet swollen | 1 | by the window | **new** (`marble_washstand`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [lewisburg] [dbhpower] |
| wardrobe | the wardrobe: a guest's coats and his trunk's contents | 140 x 56 x 229 | black walnut, two doors with burl panels, a cornice, a drawer below | the doors' edges worn by hands, a key in the lock | 1 | against the parlour's wall | **new** (`wardrobe`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [wanamaker1887] |
| basin | the suite's painted basin and ewer | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (10, 0.36), facing 0: on the marble washstand | in the kit (`wash_set`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_wash] |
| pot | under the bed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.2, 4.6), facing 180: under the bed | in the kit (`hotel_chamber_pot`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_pot] |
| lamp | the bedside light (its flame the room's own source, #2132) | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | on the bedside cabinets | in the kit (`hotel_bedside_lamp`, in_game; placed nowhere yet) | as its kit file says (shatters) | [standlamp] |
| linen | the only linen like it in town | 133 x 180 x 16 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.7, 4.93), facing 180: on the carved bed's mattress | in the kit (`bed_linen`, in_game; placed nowhere yet) | 4 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [cooperhall1873] |
| bedside | one each side of the bed | 41 x 41 x 86 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | either side of the bed | in the kit (`bedside_cabinet`, in_game; placed nowhere yet) | 15 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [belvoir1870] [dbhpower] |
| screen | to dress behind | 187 x 38 x 187 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.95, 1.25), facing 0: before the wash corner | in the kit (`hotel_screen`, in_game; placed nowhere yet) | 18 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [screen_vict] |
| brushes | his mirror and brush | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.25, 2.8), facing 90: on the dresser | in the kit (`dressing_pair`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [met_brush] |
| scent | bay rum in a better bottle | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.2, 3.35), facing 90: on the dresser | in the kit (`scent_bottle`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_scent] |
| toilette | soap and brushes | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (10.36, 0.36), facing 0: on the marble washstand | in the kit (`toilette_boxes`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_wash] |

- *bed:* Fritter 1885: walnut beds 6 and 7 ft high (the suite's 7); Lewisburg: the bed 4 ft 6; Cooper & Hall: the mattress 6 ft 4, so the rails about 6 ft 8.

- *washstand:* Lewisburg: washstand tops 32 x 18 to 36 x 19 in; its height inferred (30 in).

### room_6

a back room: an iron bed, washstand, chair

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | an iron bed (the kit's japanned cot) | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the long wall | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| washstand | a pine washstand | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the bed | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | pegs | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### back_stair_up

the back stair's head

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

### landlady_sit

her sitting room: her husband's photograph, the sewing machine, the account books (#1226: its back window now looks into the wing; lit from the hall's transom)

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| settee | her settee (Cornelius's, from the old house) | 132 x 58 x 98 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | against the hall wall | in the kit (`settee`, in_game; hotel, undertaker) | 5 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| photo | her husband's photograph | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | over the settee | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| books | the account books | 26 x 36 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on her table | in the kit (`ledger_book`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| table | her work table (a sewing machine waits for a source) | 140 x 80 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | under the transom | in the kit (`table`, kit only; doctor, harlan_cabin, line_shack, railroad_saloon, saloon_b, store, undertaker) | 5 members, dark_trim (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair | her chair | 41 x 41 x 89 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | at the table | in the kit (`bentwood_chair`, kit only; doctor) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lamp | her lamp | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the table | in the kit (`oil_lamp`, in_game; harlan_cabin, line_shack, saloon_b, store) | as its kit file says (shatters) |  |

### landlady_bed

her bedroom

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | a guest room's bed: a plain bedstead for the front rooms | 132 x 198 x 150 | hardwood bedstead with turned posts and a panelled headboard, slats | Cornelius's bed, twenty years of her: the paint gone on the posts' tops | 1 | headboard to the back wall | **new** (`cottage_bedstead`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [collin1883] |
| washstand | her washstand | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the door | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| trunk | her trunk | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | at the bed's foot | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### beer_cellar

kegs on stillage, the bulkhead to the lane, the trap's stair down from behind the bar; the drift's door in the west wall

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| rack | the stillage | 247 x 57 x 74 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | along the east wall | in the kit (`keg_rack`, kit only; railroad_saloon, saloon_b) | 10 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| kegs | kegs on the stillage | 30 x 30 x 56 (kit) | the kit's | the kit's (the building's wear layers age it) | 8 | on the racks | in the kit (`beer_keg`, kit only; placed nowhere yet) | 3 members, metal (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| kegs_side | kegs on their sides waiting | 57 x 81 x 83 (kit) | the kit's | the kit's (the building's wear layers age it) | 4 | by the bulkhead | in the kit (`beer_keg_side`, kit only; saloon_b) | 12 members, metal (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| crates | crates that aren't beer (H10: the rifles; marked as freight, never opened in dressing) | 60 x 60 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 4 | against the drift's wall, under a tarpaulin | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| lantern | a lantern on a nail by the drift's door | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | by the drift's door in the west wall | in the kit (`hung_lantern`, kit only; store) | as its kit file says (shatters) |  |

### stores

potatoes and onions in bins, flour in barrels, hams hung, crocks, canned goods by the case

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| flour | flour in barrels | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | along the front wall | in the kit (`flour_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sugar | sugar | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the flour | in the kit (`sugar_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hams | hams hung from the joists | the kit's | the kit's | the kit's (the building's wear layers age it) | 4 | from the joists | in the kit (`hung_ham`, kit only; store) | as its kit file says (shatters) |  |
| crocks | crocks and pickles | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | by the shelves | in the kit (`pickle_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| cans | canned goods by the case | 40 x 30 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 6 | on the shelves | in the kit (`tin_cans`, in_game; line_shack) | 1 members, tin (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| shelves | shelves | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | along the lane-side wall | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### passage_cellar

the passage across to the back rooms

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

### coal

coal off the railroad for the range and the stoves

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pails | coal scuttles carried up to the range | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | by the door | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |

### ice_room

ice cut on the creek in winter in sawdust, meat hung, the milk and butter

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| ice | the ice in its sawdust | 130 x 90 x 91 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the back wall | in the kit (`ice_bin`, in_game; undertaker) | 11 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| tools | the ice man's tongs and pick | 110 x 3 x 24 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the door | in the kit (`ice_tools`, in_game; undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| meat | meat hung | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | from the joists | in the kit (`hung_ham`, kit only; store) | as its kit file says (shatters) |  |
| sawdust | the sawdust | 55 x 40 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | round the bin | in the kit (`sawdust_pale`, in_game; placed nowhere yet) | 1 members, hay (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### wine_room

locked, racked: claret, champagne, port, brandy, whisky in the wood; the Baron's own bin; (#1226) the kitchen wing's cellar stair comes in through its back wall

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| racks | racks (a wine rack waits for a source) | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | along the walls | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bottles | claret, champagne, port | the kit's | the kit's | the kit's (the building's wear layers age it) | 24 | on the racks | in the kit (`wine_bottle`, kit only; placed nowhere yet) | as its kit file says (shatters) |  |
| casks | whisky and brandy in the wood | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | on the floor by the back wall | in the kit (`whiskey_barrel`, kit only; saloon_b) | as its kit file says (members) |  |
| baron | the Baron's own bin, locked | 61 x 39 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | in the far corner | in the kit (`strongbox`, in_game; saloon_b) | 10 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |

### back_hall

the back hall: the yard door, the cellar stair down to the wine room, the staff way's door into the main block; boots, the woodbox, the ice tongs

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| boots | boots for blacking | 48 x 27 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the yard door | in the kit (`boot_row`, kit only; store) | 2 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | pegs | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the yard door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ice | the ice tongs | 110 x 3 x 24 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the cellar stair | in the kit (`ice_tools`, in_game; undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pails | pails on hooks | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | by the yard door | in the kit (`hung_pails`, kit only; store) | as its kit file says (shatters) |  |
| polish | the boots are blacked here before breakfast | 41 x 31 x 32 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.45, 21.5), facing 270: by the boots at the yard door | in the kit (`polish_box`, in_game; placed nowhere yet) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [bootbox] |

### store

the store pantry: flour and sugar barrels, the coffee mill, crocks, the day's meat on hooks

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| flour | the day's flour | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | against the wall | in the kit (`flour_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sugar | sugar | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the flour | in the kit (`sugar_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| mill | the coffee mill | 32 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the shelf | in the kit (`coffee_mill`, kit only; line_shack, store) | 3 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| meat | the day's meat on hooks | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | from the joists | in the kit (`hung_ham`, kit only; store) | as its kit file says (shatters) |  |
| shelves | shelves of crocks | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the wall | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### cook

the cook's room: a cot, his chest, his Sunday coat on a nail

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | his cot | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the wall | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| chest | his chest | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | at the cot's foot | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | his Sunday coat on a nail | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### serving

the serving pantry: the china and glass in glazed cupboards, the hot closet, the swing doors either side

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| cupboards | the china and glass (a glazed cupboard waits for a source) | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | along both walls | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| linen | the table linen | 62 x 40 x 16 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on a shelf | in the kit (`linen_pile`, in_game; barber) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### scullery

the scullery: the pump and the stone sink, the dish tubs, the slop pail

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tubs | the dish tubs | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | by the sink | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| slop | the slop pail | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | by the door | in the kit (`tin_pail`, kit only; store, undertaker) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| mop | the mop | 34 x 34 x 30 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | in the corner | in the kit (`mop_pail`, in_game; undertaker) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### kitchen

the kitchen: the hotel range on the back wall, the deal table, the dresser, copper on the wall; its lane door

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| range | the kitchen's range: ten holes, the oven, the reservoir, three meals a day for forty | 213 x 81 x 86 | cast and sheet iron: ten holes (six 8 in, two 7, two 6), an oven 20 x 20 in, a 20-gallon water reservoir, a warming closet, on legs; blacked iron, nickel trim | the top grey and burnt round the holes, rust at the reservoir's lid, grease on the front | 1 | on the back wall under its pipe | **new** (`hotel_range`) | solid (iron): dents; its stovepipe comes down; spilled coals light the floor | [abendroth1880] |
| table | the deal table (Collin 1883's 30 x 54 in kitchen table is the period's) | 140 x 80 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.55, 20.41) | in the kit (`table`, kit only; doctor, harlan_cabin, line_shack, railroad_saloon, saloon_b, store, undertaker) | 5 members, dark_trim (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| dresser | the dresser (a kitchen dresser waits for a source) | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | against the lane wall | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| skillets | pans | 46 x 26 x 6 (kit) | the kit's | the kit's (the building's wear layers age it) | 3 | on the range | in the kit (`skillet`, in_game; line_shack) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| kettle | the kettle | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the range | in the kit (`tea_kettle`, kit only; barber, store, undertaker) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| coffee | coffee | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the range | in the kit (`coffeepot`, kit only; line_shack, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| flour | flour | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the table | in the kit (`flour_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *range:* Abendroth's 'Pride of America' (c. 1880): its holes, oven and reservoir; the overall size isn't printed (7 ft by 32 in by 34 in inferred from ten holes and the oven).

### room_9

room 9, a cheap room

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | an iron bed (the kit's japanned cot) | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the long wall | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| washstand | a pine washstand | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the bed | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | pegs | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### bath

the bath room: a tin tub, water carried up the back stair; the linen press

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tub | the hot baths | 168 x 61 x 48 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.75, 19.28), facing 0: along the wall, clear of the door | in the kit (`copper_bath`, in_game; placed nowhere yet) | 26 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1888] |
| press | the linen press | 120 x 30 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the wall | in the kit (`linen_shelf`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| linen | linen | 62 x 40 x 16 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the shelf | in the kit (`linen_pile`, in_game; barber) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| towel | towels | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | by the tub | in the kit (`hand_towel`, kit only; barber, doctor) | as its kit file says (members) |  |
| pails | the water carried up | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | by the tub | in the kit (`tin_pail`, kit only; store, undertaker) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| warming_pan | with the linen till winter | the kit's | the kit's | the kit's (the building's wear layers age it) | 0 | hung by its handle beside the linen press, when the press is up | in the kit (`warming_pan`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [met_warmer] |

### corridor

the wing's corridor, on from the passage; the cross passage to rooms 10 to 12

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sewing | the held woman's sewing (CANON H9): the mending she does against her 'debt' | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in her locked room (which room is Sean's: the plan has none marked) | in the kit (`sewing_case`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [vic_sewing] |

### room_10

room 10, a cheap room

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | an iron bed (the kit's japanned cot) | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the long wall | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| washstand | a pine washstand | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the bed | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | pegs | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### room_11

room 11, a cheap room

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | an iron bed (the kit's japanned cot) | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the long wall | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| washstand | a pine washstand | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the bed | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | pegs | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### room_12

room 12, over the range: warm and cheap

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | an iron bed (the kit's japanned cot) | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the long wall | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| washstand | a pine washstand | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the window | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | the bowl | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | the pitcher | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the bowl | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| pot | the chamber pot | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| chair | a chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the bed | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | pegs | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

**In all:** 475 things from the kit, 101 new (25 new kit files: `call_bell`, `candelabrum`, `carved_bedstead`, `centre_table_marble`, `chandelier_4`, `cottage_bedstead`, `dining_table_6`, `door_number`, `floral_centrepiece`, `hall_stand`, `hotel_desk`, `hotel_range`, `hotel_register`, `key_board`, `marble_dresser`, `marble_washstand`, `newel_lamp`, `parlour_armchair`, `parlour_sofa`, `pier_mirror`, `place_setting`, `room_key`, `sideboard`, `wardrobe`, `writing_table`).

## The light, room by room (what the plan gives the shared rig)

| Room | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |
| --- | --- | --- |
| walk | none | none |
| lobby | front 16.76, 1.22 x 2.74, sill 0.6; front 10.06, 1.22 x 2.74, sill 0.6 | reflector_lamp g_parlour 6.4, h 1.7, 1.4/8 m, shadows, 16-24 h |
| office | front 16.76, 1.22 x 2.74, sill 0.6 | reflector_lamp g_office_e 1.5, h 1.6, 0.8/4 m, 17-23 h |
| bar | front 22.86, 1.22 x 2.74, sill 0.6; front 19.81, 1.22 x 2.74, sill 0.6 | reflector_lamp g_bar 2, h 1.7, 1.3/7 m, shadows, 16-1 h |
| parlour | front 5.94, 1.22 x 2.74, sill 0.6; front 3.6, 1.22 x 2.74, sill 0.6 | reflector_lamp g_parlour 6.4, h 1.6, 1.2/7 m, 17-23 h |
| dining | none | reflector_lamp g_back_e 6, h 1.7, 1.4/8 m, shadows, 17-21 h |
| grand_hall | none | reflector_lamp g_hall_e 0.6, h 2.2, 1.3/8 m, 16-24 h; reflector_lamp g_stair 4.6, h 1.8, 0.6/4 m, 0-24 h |
| stair_hall | none | reflector_lamp g_stair 2, h 1.7, 0.8/5 m, 17-23 h |
| sample | none | reflector_lamp g_sample 4, h 1.7, 0.9/6 m, 17-23 h |
| hall | none | reflector_lamp u_front 8, h 1.7, 0.9/7 m, 17-24 h; reflector_lamp u_front 18, h 1.7, 0.9/7 m, 17-24 h |
| gallery | none | reflector_lamp u_b1707 0.4, h 1.8, 0.9/7 m, 17-24 h |
| passage_up | none | reflector_lamp u_b975 3.5, h 1.7, 0.5/4 m, 18-23 h |
| room_1 | front 22.86, 0.91 x 1.83, sill 0.3 | none |
| room_2 | front 19.81, 0.91 x 1.83, sill 0.3 | none |
| room_3 | front 16.76, 0.91 x 1.83, sill 0.3 | none |
| room_5 | front 1.98, 0.91 x 1.83, sill 0.3 | none |
| room_4 | front 5.94, 0.91 x 1.83, sill 0.3 | reflector_lamp u_front 4.6, h 1.6, 0.8/4 m, 20-23 h |
| suite_parlour | none | reflector_lamp u_front 14.6, h 1.6, 1/5 m, shadows, 18-24 h |
| suite_bed | front 10.06, 0.91 x 1.83, sill 0.3 | none |
| room_6 | none | none |
| back_stair_up | none | none |
| landlady_sit | none | reflector_lamp u_back_e 7.6, h 1.6, 0.8/4 m, 19-23 h |
| landlady_bed | none | none |
| beer_cellar | none | reflector_lamp c_beer 3, h 1.5, 1/6 m, shadows, 0-24 h |
| stores | none | reflector_lamp c_beer 3, h 1.5, 0.8/6 m, 0-24 h |
| passage_cellar | none | reflector_lamp c_back 6, h 1.5, 0.6/5 m, 0-24 h |
| coal | none | none |
| ice_room | none | none |
| wine_room | none | none |
| back_hall | none | reflector_lamp w_hall 3.4, h 1.8, 0.8/5 m, 5-22 h |
| store | none | reflector_lamp w_hall 2.6, h 1.7, 0.5/3 m, 5-20 h |
| cook | none | reflector_lamp w_hall 6.4, h 1.7, 0.5/3 m, 20-22 h |
| serving | none | reflector_lamp w_serv 0.6, h 1.8, 0.8/4 m, 5-21 h |
| scullery | none | reflector_lamp w_scul 0.6, h 1.8, 0.5/3 m, 5-21 h |
| kitchen | none | reflector_lamp w_kit 3, h 1.9, 1.2/6 m, 5-21 h |
| room_9 | none | reflector_lamp wu_hall 0.8, h 1.6, 0.6/3 m, 20-23 h |
| bath | none | reflector_lamp wu_hall 6.6, h 1.6, 0.6/3 m, 19-23 h |
| corridor | none | reflector_lamp wu_hall 3.6, h 1.7, 0.5/4 m, 18-23 h |
| room_10 | none | reflector_lamp wu_row 7.2, h 1.6, 0.6/3 m, 20-23 h |
| room_11 | none | reflector_lamp wu_row 3.2, h 1.6, 0.6/3 m, 20-23 h |
| room_12 | none | reflector_lamp wu_12 2, h 1.6, 0.6/3 m, 20-23 h |

### The light here (#2081: the shared rig's rules applied where they can be without its code)

**The shadow rule** (the barber plan's audit, rule 5): the spec's nine shadowed lamps are five: the bar's, the lobby's, the dining room's, the suite parlour's and the beer cellar's; the stair hall's, the upper hall's, the inner gallery's and the kitchen's are unshadowed. No two of the five are lit in one view from the rooms' working places but the lobby and the bar (through their door).

**The lamps stay the spec's `lamps.kit`** (one path, rule 1): kit reflector lamps on the walls, lit by the clock (16-24 the public rooms, 17-23 the private, the cellar day and night). The chandeliers and newel lamps (new here) become `lamps.kit` entries hung (`hang`) from the roses when they come in, taking over the lobby's, the dining room's and the stair hall's wall lamps; the dusk rule (rule 2) and a fill probe a room (rule 3) come with the rig's steps R1-R3.

**The fill:** the spec's `light` (saloon B's dials for a big two-storey frame); the rig's own-lamp fill per room waits for R3.

## Quirks: small faults and habits (#2048; PROPOSED, for Sean to pick)

Each is systemic (a thing in the world with a rule, never a one-off script), proposed from the building's age, grade and keeper. Any line in one is said through `Speech.say` with its `needs` and its tier (#2056); none is written into the town's lines until Sean picks it.

1. **The creaking ninth step** (grand_hall). The centre flight's ninth tread creaks loud under any weight: the board's nailing worked loose in the year since the rebuild.
   - *Who it bothers:* whoever sneaks upstairs at night; the Baron's man at the desk listens for it
   - *When someone meets it:* a step on it makes a creak heard on both floors (a sound the senses hear: sneaking up is harder); Hester steps over it without looking; the player learns to
   - *Lines:* "(the clerk, at night, not looking up) That you, Mr. Peck?"
   - *Fixed?* never: the Baron's man likes it where it is
2. **The chandelier that weeps** (lobby). One of the lobby chandelier's four founts weeps oil at its collar: a dark spot grows on the carpet under it.
   - *Who it bothers:* the maid who fills it; Hester
   - *When someone meets it:* a spittoon is set under it as a drip pan by the maid each morning; anyone who kicks it over leaves an oil mark on the carpet (FloorMarks) that burns if a lamp falls
   - *Lines:* "Who moved the pan?"
   - *Fixed?* once the chandelier is in the kit: its fount swapped when the freight brings one (weeks)
3. **The proud board in the old wing** (corridor). A floorboard in the wing's upstairs corridor (Cornelius's old floor) stands a few centimetres proud.
   - *Who it bothers:* the boarders in the back rooms, a drunk going to bed, the player if not looking
   - *When someone meets it:* a walker trips on it (a stumble), a drunk falls; the line names whoever keeps the house
   - *Lines:* "God dammit, Hester, fix your floor already!" / "Mrs. Rudd, that board again."
   - *Fixed?* Hester asks the Baron's man for a carpenter; it waits: nailed down only after someone's hurt

## Sources

- **[teller_nrhp]** Teller House, Central City, Colorado: National Register of Historic Places nomination (1872 building; nomination n.d.). the sequence of a big Colorado mining-town hotel: doors to the desk and the bar, the dining room behind, the kitchen wing; $3 a night (docs/briefs/hotel.md §2) <https://npgallery.nps.gov/GetAsset/a22bf0f5-3ce7-4017-b438-c13404bd7926>
- **[paris_nrhp]** Hotel de Paris, Georgetown, Colorado: National Register of Historic Places nomination (1875 building). the small-hotel model: a modest house dressed like a city one; its cellar's wine, chilled food and stores (hotel.md §2) <https://npgallery.nps.gov/GetAsset/4d1b8c4c-bdc5-4d72-a6d6-ad70fe42f44c>
- **[nps_wallpaper]** NPS, Wallpapers in Historic Preservation (n.d.). three-band papers (dado, filling, frieze) right for 1880 (hotel.md §2) <https://www.nps.gov/parkhistory/online_books/tpsd/wallpaper/sec2a.htm>
- **[scissors1872]** C. M. Brown and C. L. Gates, Scissors and Yardstick, or, All About Dry Goods (Hartford) (1872). pp. 168-170: ingrain carpet 4-4 (36 in) wide; 'Brussels carpet is always 3-4 wide' (27 in) <https://archive.org/details/scissorsyardstic1872brow>
- **[cooperhall1873]** Cooper & Hall, Catalogue and Price List of Furniture (Philadelphia) (1873). pp. 17-41: walnut oval centre table 24 x 31 in, 28 in high; p. 15: a full mattress 4 ft 8 in by 6 ft 4 in; piano stools 15-16 in <https://archive.org/details/cataloguepriceli00coop>
- **[sargent1877]** Sargent & Co., Price List and Illustrated Catalogue of Hardware (New York) (1877). 'Call Bells': Gong Bell Mfg. Co.'s Small, Medium, Large; silver-white bells 3 1/2 to 7 in (read as the bell's diameter) <https://archive.org/details/sargent-catalog-1877>
- **[rice1879]** C. F. Rice, Wholesale Catalogue of Mirrors, Mouldings (Chicago) (1879). pp. 15-16: '26x80 Pier and Base, in Gold Gilt, and Marble Slab, with French Mirror Plate $135'; to 28 x 96 <https://archive.org/details/wholesalecatalog00cfri>
- **[abendroth1880]** Abendroth Bros., Catalogue No. 38, Stoves and Ranges for Wood or Coal (New York) (c. 1880). pp. 20-21, the 'Pride of America' range: six 8 in, two 7 in and two 6 in holes, oven 20 x 20 in, a 20-gallon reservoir, 855 lb, in six sections 'transported on back of mules'; overall size not given <https://archive.org/details/CatalogueNo.38CatalogueOfStovesAndRangesForEitherWoodOrCoal>
- **[lewisburg]** Lewisburg Furniture Co., Catalogue of Oak Chamber Suits (sold by Josiah Partridge & Sons, New York) (1880 (archive.org's date; perhaps mid-1880s)). pp. 3-16: bedsteads 6 ft 0 to 6 ft 9 high, the bed 4 ft 6; dresser tops 40 x 18 to 46 x 22 in; washstand tops 32 x 18 to 36 x 19 in <https://archive.org/details/catalogueofoakch00lewi>
- **[mason1881]** John F. Mason, Illustrated Catalogue and Price List of Furniture (New York) (1881). marble tops 33 x 24 in; extension tables 6 to 12 ft at $1.75-2.25 a foot; oak cane-seat dining chairs $1.25 <https://archive.org/details/illustrated00john>
- **[collin1883]** Collin, Arnold & Sisson, Revised Catalogue of Bedsteads and Tables (Fayetteville, N.Y.) (1883). pp. 8-24: bedsteads full size 4 ft 2 in slat measure, 3 ft 0 to 6 ft 2 high; p. 27: oval extension table, bed 44 in, to 6-14 ft <https://archive.org/details/revisedcatalogue00coll>
- **[amdesk1883]** American Desk Manufactory, Illustrated Catalogue of Office and Library Furniture (New York) (1883). Nos. 00 and 000: a counter desk 2 ft to 3 ft with a lid, covered in enamelled cloth; flat office tables 3 to 8 ft <https://archive.org/details/illustratedcatal1883amer>
- **[brimfield1883]** Brimfield Hotel Register (1883). a real hotel register of 234 leaves (no size) <https://archive.org/details/brimfieldhotelre1883brim>
- **[vajen1884]** Vajen & New, Illustrated Catalogue of Hardware (Indianapolis) (1884). p. 181 brass cuspidores; p. ~182 porcelain and plated hotel room numbers; no sizes <https://archive.org/details/VajenAndNewCatalogueOfHardware1884>
- **[fritter1885]** J. A. Fritter & Co., Illustrated Catalogue of Chamber Furniture (Baltimore) (1885). walnut suits: beds 6 ft and 7 ft high, slats 4 ft 4 in; glasses 22 x 13 to 28 x 20 <https://archive.org/details/illustratedcatal00jafr>
- **[dbhpower]** D. B. H. Power & Co., Illustrated Catalogue of Furniture, Crockery and House Furnishings (Marblehead, Mass.) (1886?). walnut marble-top chamber set: bed and bureau 5 ft 8 in high, glass 24 x 20; sideboards 42 x 70 and 48 x 70 in; a lounge 5 ft 10 by 23 in; a seven-piece parlour suit (sofa, gentleman's chair, rocker, four chairs); a desk 48 x 27 in <https://archive.org/details/dbhpower00dbhp>
- **[matthews1886]** Matthews & Willard Co., Price List of Art Brass Goods (Waterbury, Conn.) (1886). pp. 6-7: 'Standing Hat and Coat Rack, Height, 7 feet. Width, 3 1/2 feet. Solid Brass Corrugated Tubing. French Plate Mirror. $125' <https://archive.org/details/pricelistofartbr00matt>
- **[wanamaker1887]** John Wanamaker, Wanamaker's Furniture (Philadelphia) (1887). p. 66: 'Wardrobe. Black Walnut, Burl Panels. 4 feet 7 inches wide'; heights not given <https://archive.org/details/wanamakersfurnit00john>
- **[cornelius1876]** Cornelius & Sons, Gas Fixtures for Churches, Hotels, Dwellings (Philadelphia) (1876). chandeliers of 4, 6 and 12 lights 'Length 57 inches, Spread 34 / 36 inches' (gas: the proportions only; the OCR's pairing of numbers to plates is loose) <https://archive.org/details/cornelius-sons-1876>
- **[amerbelgian1890]** American Belgian Lamp Co., Catalogue (New York) (1890). pp. 5-8: bracket lamps, brass founts 9-10 in high on 7-10 in arms; pp. 43-49 hanging lamps 36-50 in long, shades 16-26 in (eight years late: founts and sizes only) <https://archive.org/details/catalogue00amer>
- **[butler1886]** W. H. Butler, Absolute Protection (safes) (1886). a small iron safe's proportions, casters and door <https://archive.org/details/absoluteprotecti00whbu>
- **[palmer1873]** Palmer House, Chicago, printed notice (auction lot 392) (c. 1873). a hotel's framed notice, 36 x 27 in <https://jamesdjulia.com/item/lot-392-rare-palmer-house-chicago-hotel-sign-27880/>
- **[ostrander1882]** W. R. Ostrander & Co., catalogue (speaking tubes, annunciators) (1882). pp. 19, 21: a mechanical annunciator and its gongs <https://archive.org/details/w.-r.-ostrander-co-1882>
- **[mappin1881]** Mappin & Webb, catalogue (1881). dish covers, side dishes, cake baskets in silver plate <https://archive.org/details/MappinAndWebbCatalogue1881>
- **[meriden1883]** Meriden Britannia Co., illustrated catalogue (1883). p. 6 a tea service on a 24 in tray; p. 21 a five-bottle castor <https://archive.org/details/illustradedcata00meriuoft>
- **[chaswilliams1880]** Charles Williams Sons, mantels (c. 1880). no. 4: a 5-6 ft shelf, 47 in high, a 30 x 32 in opening <https://archive.org/details/illustratedcatal00chas_0>
- **[ingraham1881]** E. Ingraham & Co., illustrated catalogue of clocks (1881). p. 28 a 10 in mantel clock; p. 30 a pair of 9 1/2 in coupes <https://archive.org/details/illustratedcatalogueingrahamclocks00bris>
- **[lassetter1879]** F. Lassetter & Co., catalogue (1879). fire irons on a stand <https://archive.org/details/Lassetter57478>
- **[folding_guard]** Victorian folding brass fire guard (dealer's SW294) (19th c.). 24 x 33 in open; no exact year given <https://www.1stdibs.com/furniture/more-furniture-collectibles/home-accents/screens-room-dividers/victorian-folding-brass-fire-screen-peacocks-tail-fire-guard/id-f_36208172/>
- **[si_chair]** Smithsonian, walnut side chair SI.1965.098 (1880-1900). 86.7 x 42.9 x 48.3 cm <https://www.si.edu/es/object/chair-side%3Aahhpcc_SI.1965.098>
- **[met_piano1853]** Metropolitan Museum, square piano 06.1312 (1853). 2233 x 1180 x 959 mm, rosewood, 85 keys <https://www.metmuseum.org/art/collection/search/503678>
- **[stool1880]** Richmond Hill Antiques, piano stool CP2116 (c. 1880). 32 cm seat, 47-56 cm high <https://www.richmondhillantiques.co.uk/product/cp2116/>
- **[met_stand1880]** Metropolitan Museum, pedestal 5558 (c. 1880). a jardiniere's pedestal 1029 mm high <https://www.metmuseum.org/art/collection/search/5558>
- **[case1880]** Regent Antiques, octagonal display cabinet 04107 (c. 1880). 1830 x 1100 x 1100 mm <https://www.regentantiques.com/itemDetails/04107-Antique-Victorian-Chippendale-Display-Cabinet-c.1880>
- **[met_clock]** Metropolitan Museum, tall clock 8145 (early 19th c.). 2210 x 524 x 289 mm: an heirloom by 1882 <https://www.metmuseum.org/art/collection/search/8145>
- **[bracketlamp]** Kerosene bracket lamp with reflector (collector's site) (19th c.). 16 1/2 in high, 7 in reflector <https://www.oldlampsandthings.com/product/glass-kerosene-lamp-and-rare-bracket/>
- **[met_rug]** Metropolitan Museum, carpet 452277 (19th c.). 160 x 106.7 cm <https://www.metmuseum.org/art/collection/search/452277>
- **[rods]** Christie's, brass stair rods (late 19th c.). 25 in rods <https://www.christies.com/en/lot/lot-4252193>
- **[portieres]** Victorian velvet portieres (auction) (19th c.). 117 x 23 in each <https://www.onesourceauctions.com/auction-lot/rare-antique-19th-century-victorian-pair-of-porti_A224FB3B4F>
- **[trunk1875]** Victorian travelling trunk (dealer's 1070871) (c. 1875). 83 x 57 x 44 cm <https://www.sellingantiques.co.uk/1070871/victorian-travelling-trunk-circa-1875/>
- **[belvoir1870]** Pair of walnut bedside cupboards, marble tops (c. 1870). 86 x 41 x 41 cm <https://belvoir.co/antique/antique-pair-walnut-marble-bedside-nightstand-cupboards-c-1870/>
- **[screen_vict]** Victorian mahogany three-panel screen (dealer's 965114) (19th c.). 187 x 206 cm open <https://www.sellingantiques.co.uk/965114/victorian-mahogany-three-panel-decoupage-screen/>
- **[kochs1888]** T. Kochs, Illustrated catalogue of barbers' supplies (1888). the cased copper bath, 5 1/2 ft x 24 in x 19 in <https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=109>
- **[met_wash]** Metropolitan Museum, washstand service 208132 (1880-90). basin, ewer, soap and brush boxes <https://www.metmuseum.org/art/collection/search/208132>
- **[met_pot]** Metropolitan Museum, chamber pot 4480 (c. 1865). its size and lid <https://www.metmuseum.org/art/collection/search/4480>
- **[met_warmer]** Metropolitan Museum, bed warmer 9727 (19th c.). a brass pan on a turned handle <https://www.metmuseum.org/art/collection/search/9727>
- **[met_decanter]** Metropolitan Museum, American decanter 684353 (1855). cut glass, a quart <https://www.metmuseum.org/art/collection/search/684353>
- **[si_icepitcher]** Smithsonian, ice pitcher and stand NMAH 300808 (c. 1876). a tilting silver-plated pitcher <https://collections.si.edu/search/detail/edanmdm%3Anmah_300808?print=yes>
- **[met_cooler]** Metropolitan Museum, wine cooler 9872 (c. 1830). its size; an old piece by 1882 <https://www.metmuseum.org/art/collection/search/9872>
- **[met_goblet]** Metropolitan Museum, American goblet 4107 (1830-70). pressed glass <https://www.metmuseum.org/art/collection/search/4107>
- **[met_compote]** Metropolitan Museum, American compote 2224 (1870-90). pressed glass <https://www.metmuseum.org/art/collection/search/2224>
- **[rings1880]** Silver napkin rings (dealer's L7950) (1880). a ring's size <https://www.ifranks.com/silverware/l7950-silver-napkin-rings>
- **[met_tureen]** Metropolitan Museum, tureen 7703 (c. 1865). made for the American market <https://www.metmuseum.org/art/collection/search/7703>
- **[standlamp]** Jeffrey S. Evans, kerosene stand lamp (auction) (1870-80). 9 in to the collar, a 3 1/2 in foot <https://live.jeffreysevans.com/online-auctions/jeffrey-evans/latticinio-stripe-font-kerosene-stand-lamp-6383782>
- **[met_brush]** Metropolitan Museum, hand glass 210682 and hairbrush 210047 (late 19th c.). a silver-backed pair <https://www.metmuseum.org/art/collection/search/210682>
- **[met_ink]** Metropolitan Museum, American inkstand 4432 (1830-40). 108 x 175 mm; an old piece by 1882 <https://www.metmuseum.org/art/collection/search/4432>
- **[met_scent]** Metropolitan Museum, scent bottle 487945 (c. 1880-90). its size and mount <https://www.metmuseum.org/art/collection/search/487945>
- **[si_spittoon]** Smithsonian, brass spittoon NMAH 868612 (19th c.). a two-piece spittoon <https://americanhistory.si.edu/collections/object/nmah_868612>
- **[russell1870]** Russell & Erwin door plate; Hopkins & Dickinson knob (1870; 1879). cast bronze door furniture <https://www.antiquedoorhardware.com/product/victorian-back-plate-by-russell-erwin/>
- **[scuttle1880]** Victorian brass helmet coal scuttle (dealer's AS526) (c. 1880). its size <https://www.antiques-atlas.com/antique/victorian_brass_helmet_coal_scuttle_-_coal_bucket_a1948/as526a1948>
- **[gladstone1880]** Victorian leather Gladstone bag (dealer) (c. 1880). its size and frame <https://www.antiques.co.uk/antique/victorian-leather-gladstone-bag>
- **[hatcase]** Leather top-hat case (auction) (late 19th c.). its size <https://www.ebth.com/items/10467984-victorian-felted-beaver-top-hat-in-leather-case-late-19th-century>
- **[bootbox]** Oak bootblack's box (dealer) (later 19th c.). 41 x 30 x 32 cm <https://www.inanutshellantiquesandinteriors.co.uk/stock/Antique-Shoe-Shine-Box-p583575281>
- **[vic_sewing]** Museums Victoria, sewing case ST 25474 (c. 1850-1910). a leather sewing case <https://collections.museumsvictoria.com.au/items/414849>
- **[met_candelabrum]** Metropolitan Museum, French candelabrum 238631 (19th c.). 559 mm high <https://www.metmuseum.org/art/collection/search/238631>
- **[doornumber]** Porcelain door number (dealer) (date uncertain). 3 x 2 1/4 in <https://www.ebay.com/itm/226077331087>
- **[hotelkey]** Victorian hotel key and tag (dealer) (1800s). a 3 1/4 x 2 in tag, a 3 1/2 in key <https://www.etsy.com/listing/4465000920/rare-vintage-1800s-victorian-era-hotel>
