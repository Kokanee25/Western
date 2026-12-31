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
| boot_scraper | A cast iron boot scraper in its tray, 35 cm | 29 x 35 x 18 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.1, -0.45), facing 0: by the main doors | in the kit (`boot_scraper`, in_game; hotel) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [gpt_boot_scraper] |
| west_scraper | The west door's boot scraper, mud still on it | 24 x 6 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (23.1, -0.45), facing 0: at the porch's west end | in the kit (`west_scraper`, in_game; hotel) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [gpt_west_scraper] |
| coach_lantern | A brougham's carriage lamp on its bracket, eight panes, 56 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (12.2, -0.04), facing 180: beside the main doors, unlit: off the hotel's own brougham | in the kit (`coach_lantern`, in_game; hotel) | as its kit file says (shatters) | [gpt_coach_lantern] |
| hotel_sign | SALT CREEK HOTEL in gilt on green, 2 m | 203 x 5 x 18 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.41, -0.04), facing 180: over the main doors, under the gallery | in the kit (`hotel_sign`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_hotel_sign] |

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
| spittoons | for the chewers | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | by the desk and the settees | in the kit (`brass_spittoon`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [si_spittoon] |
| clock | the clock the stage and the train are timed by | 50 x 18 x 103 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the office's partition over the key board | in the kit (`wall_clock`, kit only; hotel, saloon_b) | 16 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| portrait | the Baron's portrait over the desk (H6: his ownership shows in the building) | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | over the key board | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| fern | a fern on its stand by the arch | 36 x 36 x 112 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | either side of the arch | in the kit (`flower_stand`, in_game; hotel, undertaker) | 2 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| tariff | the rates and rules every guest reads | 79 x 7 x 104 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.61, 5.3), facing 270: on the bar's wall by the desk | in the kit (`hotel_tariff`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [palmer1873] [rice1879] |
| annunciator | the rooms' bell pulls: which room wants the maid | 73 x 14 x 69 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.2, 3.08), facing 0: on the office's partition behind the desk | in the kit (`service_annunciator`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [ostrander1882] |
| ore_case | the Baron's advertisement: ore from the district's mines | 110 x 110 x 183 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.5, 6.4), facing 0: in the open floor off the doors' way to the stair | in the kit (`ore_cabinet`, in_game; hotel) | 19 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [case1880] |
| bag | a guest's luggage waiting for the boy | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.5, 5.4), facing 90: by the settee | in the kit (`gladstone_bag`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gladstone1880] |
| hat_case | with the bag | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.5, 7.42), facing 90: by the settee | in the kit (`hat_case`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [hatcase] |
| entrance_mat | A coir mat bound in canvas, 76 cm | 76 x 46 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.41, 0.55), facing 0: inside the main doors | in the kit (`entrance_mat`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_entrance_mat] |
| mail_pigeonholes | The desk's thirty pigeonholes, a number under each and the uncollected letters in them, 107 cm high. The numbers are the desk's own, not the rooms' | 147 x 44 x 107 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.38, 6.95), facing 270: against the bar's wall by the desk | in the kit (`mail_pigeonholes`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_mail_pigeonholes] |
| telegram_rack | The desk's rack of telegrams nobody has called for | 36 x 18 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.42, 6.5), facing 270: on the pigeonholes | in the kit (`telegram_rack`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_telegram_rack] |
| discretion_jar | The discretion fund | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (17.4, 6.95), facing 270: on the pigeonholes | in the kit (`discretion_jar`, in_game; hotel) | as its kit file says (shatters) | [gpt_discretion_jar] |
| postal_scale | A brass letter balance on a walnut base, its weights beside it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (17.4, 7.35), facing 270: on the pigeonholes | in the kit (`postal_scale`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_postal_scale] |
| house_rules | Rules of the house, in a frame | 18 x 3 x 50 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.56, 1.3), facing 270: on the office's wall, inside the doors | in the kit (`house_rules`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_house_rules] |
| notice_gentlemen | A notice to gentlemen, framed | 23 x 2 x 38 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.56, 2.2), facing 270: on the office's wall by the desk | in the kit (`notice_gentlemen`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_notice_gentlemen] |
| tuttle_case | Orrin Tuttle's travelling case, O.T. on the lid | 51 x 44 x 18 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.2, 8.05), facing 270: by the pigeonholes: held for him | in the kit (`tuttle_case`, in_game; hotel) | 1 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_tuttle_case] |
| tuttle_checks | Two brass luggage checks on a strap, both number 417 | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (17.2, 8), facing 250: on his case | in the kit (`tuttle_checks`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_tuttle_checks] |
| closed_umbrella | A silk umbrella, rolled, 102 cm | 4 x 4 x 102 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.75, 0.6), facing 90: in the hall stand | in the kit (`closed_umbrella`, in_game; placed nowhere yet) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_closed_umbrella] |
| newspaper_stand | The lobby's papers on their hoops | 36 x 16 x 36 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15, 5.1), facing 90: on the desk's end | in the kit (`newspaper_stand`, in_game; placed nowhere yet) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_newspaper_stand] |
| telegrams | Two wires from Denver | 27 x 25 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15.05, 3.4), facing 90: on the desk | in the kit (`telegrams`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_telegrams] |
| rail_timetable | A folded timetable of connections | 10 x 19 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15.05, 3.7), facing 90: on the desk, once it names stage lines: no railway reaches the town yet | in the kit (`rail_timetable`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_rail_timetable] |
| calling_case | A pearl shell card case, a visitor's card out of it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (14.9, 4.9), facing 70: on the desk | in the kit (`calling_case`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_calling_case] |
| sleeve_holdout | A card sharp's sleeve holdout | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (15.05, 4.5), facing 90: confiscated, behind the desk | in the kit (`sleeve_holdout`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_sleeve_holdout] |
| baron_portrait | the Baron himself over the desk (H6), in place of the kit's painting | 124 x 10 x 149 | oil on canvas, a gilt frame; varnished oil, water gilding | varnish a little yellowed, the gilt rubbed at the corners | 1 | over the key board, when it's remade | **new** (`baron_portrait`) | solid (one rigid piece) | [met_portrait] |
| room_keys | the rooms' keys on their hooks | 5 x 1 x 18 | iron key, brass tag; stamped number | bright where thumbs rub | 10 | on the key board behind the desk | **new** (`room_key`) | solid (one rigid piece) | [hotelkey] |

- *desk:* No hotel counter's size was found in a catalogue: 8 ft (amdesk1883's longest flat office table) long, the counter's 42 in height inferred from a man standing to write; the counter desk on it is amdesk1883's (hotel_register).

- *register:* amdesk1883 No. 000: the counter desk in 2 ft 6 in; the register's leaves as Brimfield's 1883 (234 leaves).

- *keys:* Its size isn't in any catalogue read (inferred: fifteen 8 in pigeonholes); the plated hotel numbers are Vajen & New's.

- *chandelier:* No kerosene chandelier with sizes was found: Cornelius 1876's gas four-light (57 in long, 34 in spread) gives the proportions; the founts and chimneys are American Belgian Lamp 1890's (9-10 in). Becomes a lamps.kit entry (hang) once in the kit.

- *baron_portrait:* Sean, 2026-12-30 (#2191): remake it to match his face on the casting sheet (docs/casting/sheet.md). The sheet's face is still a suggestion: his own isn't picked yet.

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
| iron_safe | the house's money and the guests' valuables | 67 x 67 x 96 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15.15, 0.52), facing 0: in the front corner behind the desk | in the kit (`hotel_safe`, in_game; hotel) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [butler1886] |
| true_register | The guests' names as they gave them, and as they are | 18 x 17 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15.02, 0.55), facing 0: on the safe | in the kit (`true_register`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_true_register] |
| master_keys | The housekeeper's ring | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (15.32, 0.6), facing 20: on the safe | in the kit (`master_keys`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_master_keys] |
| key_cupboard | The staff's key cupboard, open | 36 x 11 x 48 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.61, 2.45), facing 270: on the bar's wall, over the desk's end | in the kit (`key_cupboard`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_key_cupboard] |
| hidden_tin | A japanned cash tin, locked, kept where nobody looks | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (17.35, 0.35), facing 270: on the floor behind the desk | in the kit (`hidden_tin`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_hidden_tin] |
| correspondence | Private correspondence tied with cord | 15 x 9 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.3, 1), facing 270: on the desk | in the kit (`correspondence`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_correspondence] |
| sealing_wax | A seal, a stick of red wax and a wafer | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (17.2, 1.2), facing 270: on the desk | in the kit (`sealing_wax`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_sealing_wax] |
| letter_opener | A rosewood paper knife with a silver ferrule | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (17.05, 1.4), facing 270: on the desk | in the kit (`letter_opener`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_letter_opener] |
| found_drawer | The lost and found | 36 x 27 x 8 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.1, 2.7), facing 180: on the floor by the partition | in the kit (`found_drawer`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_found_drawer] |
| fiddler_drawer | A desk drawer turned over | 36 x 27 x 8 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15, 2.7), facing 180: on the floor by the partition, turned over | in the kit (`fiddler_drawer`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_fiddler_drawer] |
| double_charge | A fare charged twice | 24 x 16 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.3, 1.65), facing 270: on the desk | in the kit (`double_charge`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_double_charge] |
| debt_ledger | The charges set against her wages | 18 x 17 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.3, 1.85), facing 270: on the desk | in the kit (`debt_ledger`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_debt_ledger] |
| intercepted_mail | Her letters, opened and never given her | 22 x 17 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.1, 1.75), facing 250: on the desk | in the kit (`intercepted_mail`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_intercepted_mail] |
| hidden_letters | Letters tied up together | 26 x 17 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.4, 0.8), facing 270: on the desk | in the kit (`hidden_letters`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_hidden_letters] |
| cipher_register | The guests who are written down in cipher | 18 x 17 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.1, 0.8), facing 270: on the desk | in the kit (`cipher_register`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_cipher_register] |
| balcony_prints | Three photographs taken from a balcony, tied and sealed | 18 x 18 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.05, 1.05), facing 260: on the desk | in the kit (`balcony_prints`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_balcony_prints] |
| ransom_demand | A demand for two hundred dollars | 11 x 15 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17, 1.6), facing 270: on the desk, once it names the stage office: there's no depot yet | in the kit (`ransom_demand`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_ransom_demand] |
| sealed_packets | The judge's private mail, still sealed | 16 x 11 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.4, 2), facing 270: on the desk | in the kit (`sealed_packets`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_sealed_packets] |
| confiscated_rings | The landlady's collection | 21 x 15 x 17 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.3), facing 270: on the desk | in the kit (`confiscated_rings`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_confiscated_rings] |
| laudanum_script | A bottle of laudanum on its prescription | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (17.5, 1.1), facing 270: on the desk: held for a guest | in the kit (`laudanum_script`, in_game; placed nowhere yet) | as its kit file says (shatters) | [gpt_laudanum_script] |
| plain_wrap_receipt | A receipt | 20 x 8 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17, 1.9), facing 270: on the desk | in the kit (`plain_wrap_receipt`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_plain_wrap_receipt] |
| private_catalogue | Private Articles for Married Persons | 17 x 11 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.2, 2.05), facing 270: on the desk | in the kit (`private_catalogue`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_private_catalogue] |
| madame_florence | The Private Memoirs of Madame Florence | 13 x 22 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 262: in a pile under the desk: she lends them | in the kit (`madame_florence`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_madame_florence] |
| every_husband | What Every Husband Ought to Know | 13 x 22 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 269: in a pile under the desk: she lends them | in the kit (`every_husband`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_every_husband] |
| salesman_confessions | Confessions of a Travelling Salesman | 13 x 22 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 276: in a pile under the desk: she lends them | in the kit (`salesman_confessions`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_salesman_confessions] |
| matrimonial_exercises | The Illustrated Handbook of Matrimonial Exercises | 13 x 22 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 266: in a pile under the desk: she lends them | in the kit (`matrimonial_exercises`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_matrimonial_exercises] |
| secret_paris | The Secret Amusements of Paris | 13 x 22 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 273: in a pile under the desk: she lends them | in the kit (`secret_paris`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_secret_paris] |
| art_of_seduction | The Complete Art of Seduction | 13 x 22 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 263: in a pile under the desk: she lends them | in the kit (`art_of_seduction`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_art_of_seduction] |
| denver_directory | The Sporting Gentleman's Directory of Denver | 10 x 18 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 270: in a pile under the desk: she lends them | in the kit (`denver_directory`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_denver_directory] |
| bachelors_companion | The Bachelor's Companion After Midnight | 10 x 18 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.45, 1.6), facing 277: in a pile under the desk: she lends them | in the kit (`bachelors_companion`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_bachelors_companion] |
| agricultural_front | Eight false spines, The Farm I to VIII | 39 x 5 x 25 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.2, 0.3), facing 0: on the bookcase, in front of the private books, when it's in | in the kit (`agricultural_front`, in_game; placed nowhere yet) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_agricultural_front] |
| withheld_ticket | A one-way stage ticket to Denver, kept from the woman who paid for it | 6 x 3 x 0 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (17.35, 1.5), facing 270: in the desk's cash drawer | in the kit (`withheld_ticket`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_withheld_ticket] |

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
| spittoons | for the bar's men | the kit's | the kit's | the kit's (the building's wear layers age it) | 3 | along the bar's foot | in the kit (`brass_spittoon`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [si_spittoon] |
| lamps | two hanging lamps with shades (the brief's) | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | (21.01, 3.05) | in the kit (`hanging_lamp_shaded`, kit only; saloon_b) | as its kit file says (shatters) |  |
| corkscrew | A straight-pull corkscrew, a turned crossbar on a steel worm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (22.35, 1.2), facing 250: on the bar | in the kit (`corkscrew`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_corkscrew] |
| match_safe | A porcelain match holder, ten matches in it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (22, 2.75), facing 270: on the bar | in the kit (`match_safe`, in_game; hotel) | as its kit file says (shatters) | [gpt_match_safe] |
| saloon_tab | His account at the bar, open | 21 x 26 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (22.3, 3), facing 270: on the bar | in the kit (`saloon_tab`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_saloon_tab] |
| loaded_dice | A pair of bone dice, each with a plug of lead you'd see if you looked | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (21.95, 4.2), facing 270: on the bar till the tables are in | in the kit (`loaded_dice`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_loaded_dice] |
| marked_deck | A deck of cards fanned on the table, their backs marked | 17 x 12 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (22, 4.45), facing 270: on the bar till the tables are in | in the kit (`marked_deck`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_marked_deck] |
| sheriffs_iou | The sheriff's note of hand, unpaid | 11 x 15 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (22.35, 5.2), facing 270: on the bar, under the barman's hand | in the kit (`sheriffs_iou`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_sheriffs_iou] |
| card_shim | A folded card that stops a table rocking | 6 x 5 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (19.8, 1.2), facing 0: under a table's leg | in the kit (`card_shim`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_card_shim] |
| rouged_coupes | Two champagne coupes, a lip print on one | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (22.2, 1.65), facing 250: on the bar, not cleared yet | in the kit (`rouged_coupes`, in_game; hotel) | as its kit file says (shatters) | [gpt_rouged_coupes] |
| cigar_box | A cedar box of Habana cigars, one out beside it | 23 x 16 x 6 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (22.25, 2.05), facing 270: on the bar | in the kit (`cigar_box`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_cigar_box] |
| cigar_cutter | A brass pocket cigar cutter | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (22.05, 2.3), facing 290: by the cigars | in the kit (`cigar_cutter`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_cigar_cutter] |
| playing_cards | A deck and three cards dealt face up | 27 x 17 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (22.1, 3.6), facing 270: on the bar till the tables are in | in the kit (`playing_cards`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_playing_cards] |
| crooked_faro | A nickel-silver faro box with a raised lip | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (22.3, 4.75), facing 260: on the bar till the tables are in | in the kit (`crooked_faro`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_crooked_faro] |
| under_table_revolver | A revolver clipped under a card table by its barrel. Dressing only | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (19.8, 1.2), facing 0: clipped under the card table | in the kit (`under_table_revolver`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_under_table_revolver] |

### parlour

the ladies' parlour: the piano, settees and chairs in velvet, the centre table, the best carpet; the ladies' own door

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sofa | the parlour's sofa: ladies sit, a drummer is turned out of it | 178 x 70 x 100 | a walnut frame, carved crest, a two-back sofa, upholstered in plush (velvet), buttoned, a fringe; oiled walnut; red plush in the lobby and the suite, green in the ladies' parlour | the green plush flattened on the seat's front | 1 | against the back wall, facing the windows | **new** (`parlour_sofa`) | members: the walnut frame cracks along its grain; the upholstery is cloth | [dbhpower] |
| armchairs | the gentleman's chair of the suite | 70 x 70 x 105 | a walnut frame, carved crest, the seat and back upholstered in plush; oiled walnut, plush to match its sofa | the arms' fronts rubbed bald | 2 | either side of the centre table | **new** (`parlour_armchair`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [dbhpower] |
| table | the centre table: the album, a lamp, ladies' sewing | 79 x 61 x 71 | a walnut table on a carved pedestal and four splayed feet, an oval white marble top; oiled walnut, honed marble | glass rings on the marble, the feet scuffed | 1 | (4.59, 4.31) | **new** (`centre_table_marble`) | the walnut cracks along its grain; the marble top breaks across | [cooperhall1873] [mason1881] |
| pier | the pier glass: the gilt mirror on its marble slab between the windows (and at the stair's half landing) | 66 x 30 x 203 | French plate glass in a gilt moulded frame, on a base with a marble slab; gold gilt, white marble | the gilt rubbed on the frame's corners, the silvering foxed at the bottom edge | 1 | between the two front windows | **new** (`pier_mirror`) | GlassProp: the plate cracks and shatters; the gilt frame's wood splits | [rice1879] |
| piano | the parlour's piano: a big old square one, freighted in second-hand | 223 x 118 x 96 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2, 7.91), facing 180: against the back wall | in the kit (`square_piano`, in_game; hotel) | 13 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [met_piano1853] |
| stool | its stool | 37 x 37 x 54 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2, 6.99), facing 0: at the piano | in the kit (`hotel_piano_stool`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [stool1880] |
| chandelier_p | the parlour's light until the chandelier is placed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.59, 4.31) | in the kit (`hanging_lamp`, kit only; barber, church, railroad_saloon, saloon_b, store) | as its kit file says (shatters) |  |
| drapes | velvet drapes on brass poles over lace | 188 x 5 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | at the two front windows | in the kit (`drapes_tied_wide`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| fern | the parlour's palm | 36 x 36 x 106 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.35, 0.85), facing 0: in the corner by the window | in the kit (`parlour_palm`, in_game; hotel) | 1 members, stone (KitProp: knocked, tipped and thrown; metal doesn't crack) | [met_stand1880] |
| pictures | prints in gilt frames | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the lane wall | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| album | the album on the centre table | 30 x 24 x 12 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the centre table | in the kit (`book_stack`, kit only; doctor) | 3 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| mantel | the room's centre: shut for the summer behind its iron front | 168 x 68 x 119 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.1, 5.6), facing 90: on the alley wall between its windows | in the kit (`parlour_mantel`, in_game; hotel) | 6 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [chaswilliams1880] |
| mantel_clock | the time, for the ladies | 30 x 14 x 25 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.27, 5.6), facing 90: on the mantel's middle | in the kit (`mantel_clock`, in_game; hotel) | 1 members, stone (KitProp: knocked, tipped and thrown; metal doesn't crack) | [ingraham1881] |
| bronzes | the pair on the mantel | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | either end of the mantel | in the kit (`bronze_ornaments`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [ingraham1881] |
| fire_screen | hides the summer front | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.62, 5.6), facing 90: before the mantel | in the kit (`fire_screen`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [folding_guard] |
| fire_irons | for the winter's fire | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.42, 6.6), facing 90: at the mantel's side | in the kit (`fire_irons`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [lassetter1879] |
| scuttle | the coal, half full since April | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.5, 4.5), facing 90: at the mantel's other side | in the kit (`coal_scuttle`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [scuttle1880] |
| hearth_rug | before the mantel | 107 x 160 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.4, 5.6), facing 0: before the mantel | in the kit (`parlour_rug`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [met_rug] |
| tea | tea for the ladies and for whoever the Baron wants charmed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.59, 4.31), facing 0: on the centre table | in the kit (`silver_tea_service`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [meriden1883] |
| bell_pull | A tapestry bell pull, 180 cm, its brass clasp and grip. It rings nothing yet | 11 x 7 x 180 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.55, 8.505), facing 180: on the back wall by the piano | in the kit (`bell_pull`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_bell_pull] |
| crooked_landscape | Evening on the Creek | 72 x 6 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.07, 7.6), facing 270: on the lobby's wall by the lamp | in the kit (`crooked_landscape`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_crooked_landscape] |
| parlour_rules | The parlour's rules, framed | 21 x 2 x 29 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.07, 2.6), facing 270: on the lobby's wall by the door | in the kit (`parlour_rules`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_parlour_rules] |
| field_camera | A travelling photographer's plate camera on its tripod, 151 cm | 80 x 69 x 151 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7, 1.7), facing 315: set up between the windows for a sitting | in the kit (`field_camera`, in_game; hotel) | 4 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_field_camera] |
| plate_case | The photographer's case of glass plates, its lid up | 51 x 50 x 49 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.95, 2.2), facing 300: by the camera | in the kit (`plate_case`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_plate_case] |
| chess_endgame | A chess board, seven pieces left on it | 40 x 40 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.45, 4.4), facing 10: on the centre table when the tea isn't | in the kit (`chess_endgame`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_chess_endgame] |
| backgammon | A folding backgammon board, a game left on it | 43 x 39 x 4 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.7, 4.2), facing 30: on the centre table when the tea isn't | in the kit (`backgammon`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_backgammon] |
| folding_fan | A gilt and silk fan, open, laid down | 47 x 25 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.3, 4.1), facing 40: on the centre table | in the kit (`folding_fan`, in_game; placed nowhere yet) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_folding_fan] |
| paris_stereographs | Five stereograph cards of Paris after hours, banded | 18 x 14 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.27, 5.33), facing 90: on the mantel, behind the clock | in the kit (`paris_stereographs`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_paris_stereographs] |
| torn_portiere | A wine-red velvet portiere on its rod, 3.3 m, torn from the hem up. The cloth doesn't move | 108 x 27 x 327 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.07, 5.2), facing 270: drawn back beside the lobby door | in the kit (`torn_portiere`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_torn_portiere] |
| brass_stereoscope | A hand stereoscope, a leather hood on a walnut bar, for the Paris views | 15 x 34 x 13 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.95, 4.2), facing 300: on the centre table | in the kit (`brass_stereoscope`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_brass_stereoscope] |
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
| china | the good china, locked | 107 x 41 x 221 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.48, 13.9), facing 270: against the stair hall's wall | in the kit (`china_cabinet`, in_game; hotel) | 16 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [dbhpower] [wanamaker1887] |
| china_stock | the good china itself | the kit's | the kit's | the kit's (the building's wear layers age it) | 6 | on the china cabinet's shelves | in the kit (`porcelain_group`, in_game; hotel) | as its kit file says (shatters) | [wanamaker1887] |
| dinner_wagon | The dining room's dinner wagon | 114 x 58 x 97 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.9, 8.95), facing 0: against the parlour's wall | in the kit (`dinner_wagon`, in_game; hotel) | 7 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_dinner_wagon] |
| silver_tray | A silver salver with two loop handles, 78 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (7.72, 8.95), facing 0: on the dinner wagon | in the kit (`silver_tray`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_silver_tray] |
| champagne | The Baron's champagne, a Reims vintage of 1876, foil and wire on the cork | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (7.6, 8.95), facing 0: on the dinner wagon's middle shelf | in the kit (`champagne`, in_game; hotel) | as its kit file says (shatters) | [gpt_champagne] |
| butter_dome | A pressed glass butter dish under its dome, 20 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.32, 8.97), facing 0: on the dinner wagon | in the kit (`butter_dome`, in_game; hotel) | as its kit file says (shatters) | [gpt_butter_dome] |
| breakfast_egg_cup | A blue fluted egg cup | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.24, 8.95), facing 0: on the dinner wagon's middle shelf | in the kit (`breakfast_egg_cup`, in_game; hotel) | as its kit file says (shatters) | [gpt_breakfast_egg_cup] |
| bread_basket | A silver-plated bread basket of rolls, 37 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.95, 10.2), facing 0: on a table | in the kit (`bread_basket`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_bread_basket] |
| cruet_pair | Oil and vinegar in two flint-glass cruets, 18 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.42, 11.2), facing 90: on the first sideboard | in the kit (`cruet_pair`, in_game; placed nowhere yet) | as its kit file says (shatters) | [gpt_cruet_pair] |
| dinner_menus | A stack of the hotel's dinner cards | 14 x 31 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 11.15), facing 270: on the second sideboard by the door | in the kit (`dinner_menus`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_dinner_menus] |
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
| tall_clock | strikes the hours for the whole house | 52 x 29 x 221 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.96, 11.1), facing 90: against the dining room's wall under the stair's return | in the kit (`tall_clock`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [met_clock] |
| runner | the grand stair's red runner (CANON H13), a step at a time so each goes with its tread | 118 x 25 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 12 | up the centre flight | in the kit (`stair_runner_step`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [rods] |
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
| landscape_eye | The Pass Above Town, in a frame | 47 x 4 x 37 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.55, 6.17), facing 0: beside the suite's door: it looks into the bedroom | in the kit (`landscape_eye`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_landscape_eye] |
| observation_panel | A wall panel on hinges that gives way when it's pressed | 38 x 5 x 41 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.35, 6.17), facing 0: beside the suite's door | in the kit (`observation_panel`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_observation_panel] |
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
| trunk | a rich guest's trunk | 83 x 44 x 57 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.2, 3), facing 180: at the bed's foot | in the kit (`hotel_trunk`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [trunk1875] |
| lamp | a lamp on the washstand | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`oil_lamp`, in_game; harlan_cabin, line_shack, saloon_b, store) | as its kit file says (shatters) |  |
| shaving_roll | His razor, brush and strop in a canvas roll, the mug beside it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.6, 0.5), facing 0: on the washstand: his things, not called for | in the kit (`shaving_roll`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_shaving_roll] |
| tuttle_watch | His silver watch, engraved, stopped | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.9, 0.5), facing 10: on the washstand | in the kit (`tuttle_watch`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_tuttle_watch] |
| physicians_case | A doctor's medicine case, open | 18 x 15 x 11 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.6, 0.5), facing 0: on the washstand | in the kit (`physicians_case`, in_game; placed nowhere yet) | 1 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_physicians_case] |
| dressing_robe | A green dressing robe, folded, its sash tied | 44 x 40 x 17 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.99, 3), facing 180: on the trunk | in the kit (`dressing_robe`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_dressing_robe] |
| unpacked_shirt | A guest's linen shirt, folded, its band open | 31 x 45 x 8 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.43, 3), facing 184: on the trunk | in the kit (`unpacked_shirt`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_unpacked_shirt] |
| tucked_savings | A maid's purse and three silver dollars | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.75, 4.6), facing 0: under a fold of the bedclothes | in the kit (`tucked_savings`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_tucked_savings] |

- *wardrobe:* Wanamaker 1887: 4 ft 7 in wide; its height and depth inferred (7 ft 6, 22 in).

### suite_parlour

the best suite's parlour: the French doors to the gallery, the writing table (Rourke's letter)

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| writing | the suite's writing table: Rourke's letter on the hotel's paper (S7) | 122 x 69 x 76 | walnut, a top inlaid with billiard cloth, a centre drawer and seven side drawers; oiled walnut, green cloth | ink spots on the cloth, a cigar burn on the edge | 1 | by the French doors to the gallery | **new** (`writing_table`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [dbhpower] |
| sofa | the parlour's sofa: ladies sit, a drummer is turned out of it | 178 x 70 x 100 | a walnut frame, carved crest, a two-back sofa, upholstered in plush (velvet), buttoned, a fringe | the crimson plush hardly sat on | 1 | against the hall wall | **new** (`parlour_sofa`) | members: the walnut frame cracks along its grain; the upholstery is cloth | [dbhpower] |
| armchairs | the gentleman's chair of the suite | 70 x 70 x 105 | a walnut frame, carved crest, the seat and back upholstered in plush | the arms' fronts rubbed bald | 2 | by the sofa | **new** (`parlour_armchair`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [dbhpower] |
| table | the centre table: the album, a lamp, ladies' sewing | 79 x 61 x 71 | a walnut table on a carved pedestal and four splayed feet, an oval white marble top | glass rings on the marble, the feet scuffed | 1 | (13.41, 3.08) | **new** (`centre_table_marble`) | the walnut cracks along its grain; the marble top breaks across | [cooperhall1873] [mason1881] |
| drapes | the Baron's window onto the gallery | 200 x 4 x 4 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.41, 0.1), facing 0: at the French doors | in the kit (`velvet_curtains`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [portieres] |
| decanter | the Baron's claret | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (13.3, 3), facing 0: on the centre table | in the kit (`cut_decanter`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_decanter] |
| ink | for the letters he writes (Rourke's, S7) | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (14.85, 3), facing 270: on the writing table | in the kit (`inkstand`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_ink] |
| pictures | pictures in gilt frames | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | on the walls | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| claim_map | The surveyor's plan of the claims round Salt Creek, on rollers | 93 x 3 x 67 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.65, 4.7), facing 90: on the bedroom's wall | in the kit (`claim_map`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_claim_map] |
| secret_writing_box | A walnut writing box, open | 35 x 25 x 16 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.85, 2.5), facing 270: on the writing table | in the kit (`secret_writing_box`, in_game; placed nowhere yet) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_secret_writing_box] |
| private_accounts | The second wage book, the one that isn't shown | 18 x 18 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.8, 3.3), facing 270: on the writing table | in the kit (`private_accounts`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_private_accounts] |
| private_memo | The office copy of a memorandum that should have gone back | 12 x 16 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.75, 2.8), facing 260: on the writing table | in the kit (`private_memo`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_private_memo] |
| share_certificate | Fifty shares in the mine, signed and sealed | 26 x 17 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.9, 3.5), facing 270: on the writing table | in the kit (`share_certificate`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_share_certificate] |
| silver_sample | The North Cut specimen, wire silver on a walnut mount, its ticket under it | 17 x 13 x 8 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15, 3.15), facing 270: on the writing table | in the kit (`silver_sample`, in_game; placed nowhere yet) | 1 members, stone (KitProp: knocked, tipped and thrown; metal doesn't crack) | [gpt_silver_sample] |
| bribery_envelope | An envelope for the inspector, three gold pieces showing | 15 x 13 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.7, 3.1), facing 280: on the writing table | in the kit (`bribery_envelope`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_bribery_envelope] |
| mayors_portrait | A card photograph of the mayor and his wife | 10 x 16 x 0 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.75), facing 270: on the writing table | in the kit (`mayors_portrait`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_mayors_portrait] |
| salt_creek_gazette | The Salt Creek Gazette, folded to its front page | 36 x 29 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.55, 3.2), facing 0: on the centre table | in the kit (`salt_creek_gazette`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_salt_creek_gazette] |
| book_safe | Sermons on Honesty, volume II | 13 x 19 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.2, 3.2), facing 0: on the centre table | in the kit (`book_safe`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_book_safe] |
| lacquer_tray | A black lacquer tray, brass at the corners | 59 x 28 x 6 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.4, 2.95), facing 0: on the centre table when he's alone | in the kit (`lacquer_tray`, in_game; placed nowhere yet) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_lacquer_tray] |
| lacquer_pipe | A lacquer pipe, 56 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (13.4, 2.9), facing 0: on the tray | in the kit (`lacquer_pipe`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_lacquer_pipe] |
| opium_lamp | A small lamp with a jade font under a glass shade. It isn't lit | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (13.55, 3), facing 0: on the tray | in the kit (`opium_lamp`, in_game; placed nowhere yet) | as its kit file says (shatters) | [gpt_opium_lamp] |
| marriage_chamber | The Mysteries of the Marriage Chamber | 13 x 22 x 4 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 262: in a pile on the writing table's end | in the kit (`marriage_chamber`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_marriage_chamber] |
| perfumed_garden | Le Jardin parfumé | 13 x 22 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 269: in a pile on the writing table's end | in the kit (`perfumed_garden`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_perfumed_garden] |
| aristotles_masterpiece | Aristotle's Masterpiece | 10 x 18 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 276: in a pile on the writing table's end | in the kit (`aristotles_masterpiece`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_aristotles_masterpiece] |
| hymnal_manual | A marriage guide cut into a hymnal | 26 x 20 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 266: in a pile on the writing table's end | in the kit (`hymnal_manual`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_hymnal_manual] |
| kama_sutra | The Kama Sutra of Vatsyayana, in its seven paper parts. Its cover's date made 1882 (Sean, #2223) | 16 x 25 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 273: in a pile on the writing table's end | in the kit (`kama_sutra`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_kama_sutra] |
| fruits_of_philosophy | Fruits of Philosophy | 12 x 19 x 0 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 263: in a pile on the writing table's end | in the kit (`fruits_of_philosophy`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_fruits_of_philosophy] |
| social_freedom | A Speech on the Principles of Social Freedom | 16 x 25 x 0 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 270: in a pile on the writing table's end | in the kit (`social_freedom`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_social_freedom] |
| conjugal_happiness | The Gentleman's Guide to Conjugal Happiness | 13 x 22 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (14.95, 2.2), facing 277: in a pile on the writing table's end | in the kit (`conjugal_happiness`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_conjugal_happiness] |
| draped_corset | A green coutil corset laid over a chair's back | 32 x 11 x 27 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.6, 3.4), facing 0: over a chair's back | in the kit (`draped_corset`, in_game; placed nowhere yet) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_draped_corset] |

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
| lamp | the bedside light (its flame the room's own source, #2132) | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | on the bedside cabinets | in the kit (`hotel_bedside_lamp`, in_game; hotel) | as its kit file says (shatters) | [standlamp] |
| linen | the only linen like it in town | 133 x 175 x 12 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.7, 4.93), facing 180: on the carved bed's mattress | in the kit (`bed_linen`, in_game; placed nowhere yet) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [cooperhall1873] |
| bedside | one each side of the bed | 41 x 42 x 86 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | either side of the bed | in the kit (`bedside_cabinet`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [belvoir1870] [dbhpower] |
| screen | to dress behind | 188 x 39 x 187 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.95, 1.25), facing 0: before the wash corner | in the kit (`hotel_screen`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [screen_vict] |
| brushes | his mirror and brush | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.25, 2.8), facing 90: on the dresser | in the kit (`dressing_pair`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [met_brush] |
| scent | bay rum in a better bottle | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.2, 3.35), facing 90: on the dresser | in the kit (`scent_bottle`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_scent] |
| toilette | soap and brushes | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (10.36, 0.36), facing 0: on the marble washstand | in the kit (`toilette_boxes`, in_game; placed nowhere yet) | as its kit file says (shatters) | [met_wash] |
| breakfast_tray | A folding tray on short legs, for breakfast in bed | 61 x 40 x 15 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.7, 3.9), facing 180: on the bed | in the kit (`breakfast_tray`, in_game; placed nowhere yet) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_breakfast_tray] |
| smoking_cap | A velvet smoking cap with a tassel | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.3, 3.6), facing 90: on the dresser | in the kit (`smoking_cap`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_smoking_cap] |
| portrait_miniature | A miniature of a lady in a blue dress | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (10.84, 5.72), facing 170: on the bedside cabinet | in the kit (`portrait_miniature`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_portrait_miniature] |
| hatpins | Three hatpins stuck in a velvet pad | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.25, 2.5), facing 90: on the dresser | in the kit (`hatpins`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_hatpins] |
| silk_parasol | A ruffled silk parasol, tied, 55 cm | 8 x 8 x 55 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.3, 0.4), facing 0: in the corner by the window | in the kit (`silk_parasol`, in_game; placed nowhere yet) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_silk_parasol] |
| mayors_linen | A folded handkerchief with the mayor's monogram, where it shouldn't be | 23 x 23 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (8.25, 3.1), facing 90: on the dresser, where it shouldn't be | in the kit (`mayors_linen`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_mayors_linen] |
| mahogany_travel_case | A brass-bound mahogany case, locked | 34 x 22 x 14 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (10.8, 4), facing 270: under the bed's edge | in the kit (`mahogany_travel_case`, in_game; hotel) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_mahogany_travel_case] |
| scarlet_case | A scarlet leather case lined in satin, open and empty | 26 x 30 x 27 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.25, 1.7), facing 270: on the floor by the wall, open and empty | in the kit (`scarlet_case`, in_game; hotel) | 1 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_scarlet_case] |
| french_leaflet | A folded notice in French | 12 x 10 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (10.8, 4), facing 260: on the locked case | in the kit (`french_leaflet`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_french_leaflet] |
| crank_massager | A hand-cranked percussion massager, 28 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.25, 2.3), facing 90: on the dresser when its case is open | in the kit (`crank_massager`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_crank_massager] |
| opera_glasses | Opera glasses in ivory and brass, 11 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (8.87, 5.72), facing 190: on the bedside cabinet | in the kit (`opera_glasses`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_opera_glasses] |
| door_chain | A brass door chain and its slotted plate, 24 cm. For the doors' own hardware | 24 x 3 x 8 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.4, 2.7), facing 270: on the suite's door, when doors take their own hardware | in the kit (`door_chain`, in_game; placed nowhere yet) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [gpt_door_chain] |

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
| sample_case | A draper's case, open, its swatches in bundles | 51 x 58 x 48 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (20.7, 9.6), facing 90: open against the wall: a draper's | in the kit (`sample_case`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_sample_case] |
| bedside_teeth | Somebody's teeth in a tumbler of water | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (23.98, 9.42), facing 270: on the washstand | in the kit (`bedside_teeth`, in_game; hotel) | as its kit file says (shatters) | [gpt_bedside_teeth] |
| vigour_tonic | Manly Vigour, a patent tonic | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (24, 9.99), facing 270: on the washstand | in the kit (`vigour_tonic`, in_game; hotel) | as its kit file says (shatters) | [gpt_vigour_tonic] |
| flask_book | A hollow book open on the flask inside it | 22 x 22 x 17 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (21.2, 11.2), facing 90: on the trunk | in the kit (`flask_book`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_flask_book] |
| patched_quilt | A patched quilt, for a staff cot | 100 x 160 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (23.72, 12.49), facing 0: on the iron cot | in the kit (`patched_quilt`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_patched_quilt] |
| drummers_catalogue | A drummer's dry goods price list, spring 1882, his card in it | 21 x 22 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (21.2, 11.46), facing 80: on the trunk | in the kit (`drummers_catalogue`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_drummers_catalogue] |
| railway_tickets | A leather wallet and three stage-line tickets to Denver | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (21.2, 10.95), facing 110: on the trunk | in the kit (`railway_tickets`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_railway_tickets] |

### back_stair_up

the back stair's head

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| linen_trolley | The maids' flat trolley | 80 x 48 x 51 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (19.72, 11.6), facing 270: against the lane side, clear of the stair | in the kit (`linen_trolley`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_linen_trolley] |
| feather_duster | A turkey-feather duster, 40 cm | 23 x 40 x 16 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (19.7, 11.6), facing 260: on the linen trolley | in the kit (`feather_duster`, in_game; hotel) | 1 members, straw (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_feather_duster] |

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
| cellar_rack | A wrought iron wine rack for seven rows, 113 cm high | 104 x 54 x 113 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (15, 14.45), facing 180: against the back wall | in the kit (`cellar_rack`, in_game; hotel) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [gpt_cellar_rack] |
| champagne_crate | A dozen of champagne in its crate, 60 cm, the maker's name stencilled on | 60 x 37 x 23 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.85, 14.45), facing 180: by the rack | in the kit (`champagne_crate`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_champagne_crate] |
| shipping_labels | Five tied tags | 19 x 12 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (13.9, 14.42), facing 170: on the crate | in the kit (`shipping_labels`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_shipping_labels] |

### back_hall

the back hall: the yard door, the cellar stair down to the wine room, the staff way's door into the main block; boots, the woodbox, the ice tongs

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| boots | boots for blacking | 48 x 27 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the yard door | in the kit (`boot_row`, kit only; store) | 2 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | pegs | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the yard door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ice | the ice tongs | 110 x 3 x 24 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the cellar stair | in the kit (`ice_tools`, in_game; undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pails | pails on hooks | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | by the yard door | in the kit (`hung_pails`, kit only; store) | as its kit file says (shatters) |  |
| polish | the boots are blacked here before breakfast | 41 x 31 x 32 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.45, 21.5), facing 270: by the boots at the yard door | in the kit (`polish_box`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [bootbox] |
| mud_boots | Muddy boots and the jack that pulls them off | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (11.8, 22), facing 180: by the yard door | in the kit (`mud_boots`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_mud_boots] |
| snow_shovel | A plank snow shovel shod with iron, 126 cm | 31 x 12 x 126 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.6, 20.5), facing 270: against the lane wall | in the kit (`snow_shovel`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_snow_shovel] |
| growth_jamb | A door casing with M's height scored on it, year by year | 12 x 2 x 135 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.96, 21.42), facing 90: on the cook's door casing | in the kit (`growth_jamb`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_growth_jamb] |
| carpet_beater | A plaited willow carpet beater, 75 cm | 26 x 75 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.4, 20.2), facing 0: on a peg by the yard door | in the kit (`carpet_beater`, in_game; placed nowhere yet) | 1 members, straw (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_carpet_beater] |
| boot_jack | A cast iron boot jack, 30 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (12.45, 21), facing 270: by the boot box | in the kit (`boot_jack`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_boot_jack] |
| watch_lantern | The night watch's bull's-eye lantern, 20 cm. It doesn't light yet | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (12.5, 22.25), facing 200: on the floor by the yard door, for the night watch | in the kit (`watch_lantern`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_watch_lantern] |

### store

the store pantry: flour and sugar barrels, the coffee mill, crocks, the day's meat on hooks

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| flour | the day's flour | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | against the wall | in the kit (`flour_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sugar | sugar | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | by the flour | in the kit (`sugar_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| mill | the coffee mill | 32 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the shelf | in the kit (`coffee_mill`, kit only; line_shack, store) | 3 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| meat | the day's meat on hooks | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | from the joists | in the kit (`hung_ham`, kit only; store) | as its kit file says (shatters) |  |
| shelves | shelves of crocks | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the wall | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| repair_basket | The handyman's basket | 46 x 31 x 12 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.45, 18.5), facing 20: on the floor by the kitchen's wall | in the kit (`repair_basket`, in_game; hotel) | 1 members, straw (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_repair_basket] |

### cook

the cook's room: a cot, his chest, his Sunday coat on a nail

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | his cot | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | along the wall | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| chest | his chest | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | at the cot's foot | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | his Sunday coat on a nail | 98 x 20 x 115 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | behind the door | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| staff_chest | A strapped pine trunk, 73 cm | 73 x 45 x 39 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.35, 19.4), facing 270: against the back hall's wall | in the kit (`staff_chest`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_staff_chest] |
| maids_journal | What the maid found, written down | 18 x 17 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.35, 19.25), facing 270: on the chest | in the kit (`maids_journal`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_maids_journal] |
| laundry_contract | The promise of fair wages she came for | 11 x 15 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.4, 19.5), facing 260: on the chest | in the kit (`laundry_contract`, in_game; hotel) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_laundry_contract] |
| fur_boots | A pair of brown winter boots, fur at the tops, put by till November | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (9.62, 19.97), facing 270: by the chest till winter | in the kit (`fur_boots`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_fur_boots] |
| work_apron | A ticking work apron on its peg | 77 x 10 x 93 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (9.819, 21.9), facing 270: on a peg by the door | in the kit (`work_apron`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_work_apron] |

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
| laundry_hamper | A willow laundry hamper, 95 cm, for the week's sheets | 95 x 71 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.6, 17.6), facing 90: against the alley wall | in the kit (`laundry_hamper`, in_game; hotel) | 1 members, straw (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_laundry_hamper] |
| washboard | A zinc washboard in a pine frame, 61 cm | 33 x 5 x 61 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.88, 17.6), facing 270: against the serving pantry's wall | in the kit (`washboard`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_washboard] |
| cleaning_pail | A coopered scrub pail, 30 cm, two iron hoops and a bail | 36 x 30 x 19 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.55, 17.95), facing 0: by the washboard | in the kit (`cleaning_pail`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_cleaning_pail] |
| clothes_wringer | A hand-cranked wringer that clamps to a tub's edge, 68 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (1.4, 15.8), facing 0: clamped to the wash tub | in the kit (`clothes_wringer`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_clothes_wringer] |
| laundry_soap | Three cakes of yellow laundry soap, one still wrapped | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (2.28, 18.05), facing 20: by the scrub pail | in the kit (`laundry_soap`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_laundry_soap] |
| escape_savings | Five silver dollars sewn into a hem | 11 x 11 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.6, 17.6), facing 70: in the bottom of the hamper, where nobody looks | in the kit (`escape_savings`, in_game; hotel) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_escape_savings] |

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
| icebox | The kitchen's icebox, 102 cm high | 69 x 50 x 102 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.5, 18.63), facing 0: against the scullery's wall | in the kit (`icebox`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_icebox] |
| preserving_jars | Two jars of the hotel's own | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (2.4, 18.6), facing 0: on the icebox | in the kit (`preserving_jars`, in_game; hotel) | as its kit file says (shatters) | [gpt_preserving_jars] |
| meat_safe | A pine meat safe with a pitched top, 133 cm | 73 x 51 x 133 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.75, 18.64), facing 0: beside the icebox | in the kit (`meat_safe`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_meat_safe] |
| mouse_trap | A drop-door mouse trap | 9 x 22 x 15 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.75, 22.2), facing 270: in the corner | in the kit (`mouse_trap`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_mouse_trap] |
| box_mill | The kitchen's box coffee mill | 22 x 19 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.1, 20.4), facing 0: on the deal table | in the kit (`box_mill`, in_game; placed nowhere yet) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_box_mill] |
| kitchen_scales | Cast iron provision scales, two pans on a beam, 60 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (3.8, 20.4), facing 0: on the deal table | in the kit (`kitchen_scales`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_kitchen_scales] |
| copper_pots | Two tinned copper saucepans, nested handles, 77 cm across the pair | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (3.3, 22.1), facing 180: on the range | in the kit (`copper_pots`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_copper_pots] |
| flat_iron | A one-piece flatiron, 18 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (3.9, 22), facing 180: on the range | in the kit (`flat_iron`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_flat_iron] |
| roasting_pan | A copper roasting tray with two bail handles, 62 cm | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (3.5, 20.6), facing 0: on the deal table | in the kit (`roasting_pan`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_roasting_pan] |
| staff_meal | Yesterday's paper, cold coffee and crusts | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.2, 20.5), facing 0: on the deal table's end | in the kit (`staff_meal`, in_game; placed nowhere yet) | as its kit file says (shatters) | [gpt_staff_meal] |
| butcher_block | The kitchen's chopping block, 76 cm high | 58 x 58 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.3, 21.4), facing 0: in the open floor by the range | in the kit (`butcher_block`, in_game; hotel) | 1 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_butcher_block] |
| meat_cleaver | The cook's cleaver, 49 cm, its tang riveted through the handle | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (6.28, 21.42), facing 215: on the block | in the kit (`meat_cleaver`, in_game; hotel) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [gpt_meat_cleaver] |
| hanging_mallard | A mallard drake hung by the feet for Sunday | 22 x 22 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.12, 18.388), facing 0: on the wall between the icebox and the meat safe | in the kit (`hanging_mallard`, in_game; hotel) | 1 members, leather (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_hanging_mallard] |
| mouse_hole | A gnawed mouse hole in the skirting and the tin patch over the last one | 35 x 5 x 13 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.977, 21.85), facing 270: in the wall's foot by the trap | in the kit (`mouse_hole`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_mouse_hole] |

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
| tub | the hot baths | 168 x 61 x 48 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.75, 19.28), facing 0: along the wall, clear of the door | in the kit (`copper_bath`, in_game; hotel) | 4 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1888] |
| press | the linen press | 120 x 30 x 3 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the wall | in the kit (`linen_shelf`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| linen | linen | 62 x 40 x 16 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the shelf | in the kit (`linen_pile`, in_game; barber) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| towel | towels | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | by the tub | in the kit (`hand_towel`, kit only; barber, doctor) | as its kit file says (members) |  |
| pails | the water carried up | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | by the tub | in the kit (`tin_pail`, kit only; store, undertaker) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| warming_pan | with the linen till winter | the kit's | the kit's | the kit's (the building's wear layers age it) | 0 | hung by its handle beside the linen press, when the press is up | in the kit (`warming_pan`, in_game; placed nowhere yet) | a loose rigid prop (LooseProp): knocked about, dented, not broken | [met_warmer] |
| linen_cart | The hotel's linen cart | 152 x 87 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (11.2, 21.9), facing 0: under the window | in the kit (`linen_cart`, in_game; hotel) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_linen_cart] |
| folded_sheets | Six linen sheets, folded | 46 x 40 x 10 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (12.4, 19.3), facing 270: in the linen press | in the kit (`folded_sheets`, in_game; placed nowhere yet) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_folded_sheets] |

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
| damaged_fastener | A sash catch prised off its screws, one hole empty | 7 x 2 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (6.4, 15.3), facing 0: on the held woman's window: which room is hers is Sean's to say | in the kit (`damaged_fastener`, in_game; placed nowhere yet) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) | [gpt_damaged_fastener] |
| unfinished_letter | A letter home, not finished, a pencil on it | 15 x 16 x 1 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5, 16.8), facing 0: in her room | in the kit (`unfinished_letter`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_unfinished_letter] |
| prayer_book_map | A prayer book, the route she drew folded in it | 18 x 17 x 2 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.3, 16.9), facing 0: in her room | in the kit (`prayer_book_map`, in_game; placed nowhere yet) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_prayer_book_map] |
| room_slate | Her folding slate | 33 x 9 x 23 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.6, 17), facing 0: in her room | in the kit (`room_slate`, in_game; placed nowhere yet) | 1 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [gpt_room_slate] |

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

**In all:** 649 things from the kit, 102 new (26 new kit files: `baron_portrait`, `call_bell`, `candelabrum`, `carved_bedstead`, `centre_table_marble`, `chandelier_4`, `cottage_bedstead`, `dining_table_6`, `door_number`, `floral_centrepiece`, `hall_stand`, `hotel_desk`, `hotel_range`, `hotel_register`, `key_board`, `marble_dresser`, `marble_washstand`, `newel_lamp`, `parlour_armchair`, `parlour_sofa`, `pier_mirror`, `place_setting`, `room_key`, `sideboard`, `wardrobe`, `writing_table`).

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

### The lights the building has (`tools/props/light_census.gd`, asked of the building itself)

The building's own dials (its spec's `light`): `window_day` 8.0, `day_fill` 0.32. Faces are the valley's compass; sun is when it stands in front of the opening (the game's sun: it crosses the north sky).

| Room | Lamps (how many, energy, reach m, lit) | Doors and windows (faces, size m, sun) |
| --- | --- | --- |
| bar | 1 x 3.38, 5.25 m, 16-1 h, shadows | window S 1.22 x 2.74, no sun; window S 1.22 x 2.74, no sun; window W 1.22 x 2.3, sun 13:00-19:30 |
| lobby | 1 x 3.64, 6 m, 16-24 h, shadows | door S 1.83 x 2.74, no sun; window S 1.22 x 2.74, no sun |
| office | 1 x 2.08, 3 m, 17-23 h | window S 1.22 x 2.74, no sun |
| parlour | 1 x 3.12, 5.25 m, 17-23 h | window S 1.22 x 2.74, no sun; window S 1.22 x 2.74, no sun; door S 1.07 x 2.44, no sun; window E 1.22 x 2.74, sun 5:00-11:30; window E 1.22 x 2.44, sun 5:00-11:30 |
| dining | 1 x 3.64, 6 m, 17-21 h, shadows | door N 1.22 x 2.29, sun 6:30-18:30; window E 1.22 x 2.44, sun 5:00-11:30; window E 1.22 x 2.44, sun 5:00-11:30 |
| grand_hall | 1 x 3.38, 6 m, 16-24 h; 1 x 1.56, 3 m, 0-24 h | window N 1.22 x 1.6, sun 6:30-18:30; door N 0.86 x 1.98, sun 6:30-18:30; window N 0.91 x 1.83, sun 6:30-18:30; window N 1.22 x 2.13, sun 6:30-18:30 |
| stair_hall | 1 x 2.08, 3.75 m, 17-23 h | door N 0.91 x 2.13, sun 6:30-18:30 |
| sample | 1 x 2.34, 4.5 m, 17-23 h | window W 1.22 x 2.44, sun 13:00-19:30; door W 1.07 x 2.44, sun 13:00-19:30 |
| hall | 2 x 2.34, 5.25 m, 17-24 h | window W 0.91 x 1.83, sun 13:00-19:30; window E 0.91 x 1.83, sun 5:00-11:30 |
| gallery | 1 x 2.34, 5.25 m, 17-24 h | **none** |
| passage | 1 x 1.3, 3 m, 18-23 h | door N 0.86 x 2.13, sun 6:30-18:30 |
| room_1 | **none** | window S 0.91 x 1.83, no sun; window W 0.91 x 1.83, sun 13:00-19:30 |
| room_2 | **none** | window S 0.91 x 1.83, no sun |
| room_3 | **none** | window S 0.91 x 1.83, no sun |
| suite_parlour | 1 x 2.6, 6 m, 18-24 h, shadows | door S 1.22 x 2.3, no sun |
| suite_bed | **none** | window S 0.91 x 1.83, no sun |
| room_4 | 1 x 2.08, 3 m, 20-23 h | window S 0.91 x 1.83, no sun |
| room_5 | **none** | window S 0.91 x 1.83, no sun; window E 0.91 x 1.83, sun 5:00-11:30 |
| room_6 | **none** | window N 0.91 x 1.83, sun 6:30-18:30; window W 0.91 x 1.83, sun 13:00-19:30 |
| back_stair_up | **none** | window N 0.91 x 1.83, sun 6:30-18:30 |
| landlady_sit | 1 x 2.08, 3 m, 19-23 h | **none** |
| landlady_bed | **none** | window E 0.91 x 1.83, sun 5:00-11:30 |
| beer_cellar | 1 x 2.6, 4.5 m, 0-24 h, shadows | **none** |
| stores | 1 x 2.08, 4.5 m, 0-24 h, shadows | **none** |
| passage | 1 x 1.56, 3.75 m, 0-24 h, shadows | **none** |
| coal | **none** | **none** |
| ice_room | **none** | **none** |
| wine_room | **none** | **none** |
| back_hall | 1 x 2.08, 3.75 m, 5-22 h | window W 0.91 x 1.83, sun 13:00-19:30; door N 0.91 x 2.13, sun 6:30-18:30 |
| store | 1 x 1.3, 2.25 m, 5-20 h | **none** |
| cook | 1 x 1.3, 2.25 m, 20-22 h | window N 0.91 x 1.83, sun 6:30-18:30 |
| serving | 1 x 2.08, 3 m, 5-21 h | **none** |
| scullery | 1 x 1.3, 2.25 m, 5-21 h | window E 0.91 x 1.83, sun 5:00-11:30 |
| kitchen | 1 x 3.12, 4.5 m, 5-21 h | window N 0.91 x 1.83, sun 6:30-18:30; window N 0.91 x 1.83, sun 6:30-18:30; door E 0.91 x 2.13, sun 5:00-11:30; window E 0.91 x 1.83, sun 5:00-11:30 |
| room_9 | 1 x 1.56, 2.25 m, 20-23 h | window W 0.91 x 1.83, sun 13:00-19:30 |
| bath | 1 x 1.56, 2.25 m, 19-23 h | window W 0.76 x 1.22, sun 13:00-19:30; window N 0.76 x 1.22, sun 6:30-18:30 |
| corridor | 1 x 1.3, 3 m, 18-23 h | window N 0.76 x 1.52, sun 6:30-18:30 |
| room_10 | 1 x 1.56, 2.25 m, 20-23 h | **none** |
| room_11 | 1 x 1.56, 2.25 m, 20-23 h | window E 0.91 x 1.83, sun 5:00-11:30 |
| room_12 | 1 x 1.56, 2.25 m, 20-23 h | window N 0.91 x 1.83, sun 6:30-18:30; window N 0.91 x 1.83, sun 6:30-18:30; window E 0.91 x 1.83, sun 5:00-11:30 |

### The lighting plan (#2163; `docs/briefs/cinematography.md` section 4)

**The building's light in a sentence:** a well-kept house, lit evenly and plainly rather than for show: tall windows and white linen by day, and at dusk a trimmed lamp in every public room, each a pool with the wall behind it left quiet; the desk is the brightest place in the lobby, the stair hall rises into its back windows, and the upper hall is a line of small pools with doors in the dark between. Every light is a lamp someone lit or a window (the look bible's motivated-lighting rule). Eleven of its forty rooms are planned here: the public rooms, the kitchen, the best and a plain bedroom, the upper hall and the beer cellar; the rest share their lamps' and windows' rules.

Shots are building metres (x along the front, y up, z back); the rig renders each at each of its hours in the valley: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/hotel.json`.

#### lobby

**What its light says:** The first room a stranger sees: by day the street's sky through the front windows and the door's glass on the desk and the register; by night the desk is the pool, the landlady's face lit over the ledger, the corners and the ceiling left dark, the stair hall glowing through the arch behind.

**Every light and its source:**

- Two front windows and the main doors (south: sky only, the game's sun crosses the north sky).
- A bracket lamp with a reflector on the parlour wall, 1.3 m from the wall clock toward the arch (KitLamp01, the strongest lamp in the house), four till midnight.
- Borrowed: the office's lamp through its door (KitLamp02), the stair hall's lamps through the arch.

**Sun and sky:** None direct: sky only.

**Haze and smoke:** Cigar smoke by the stove in the evening; a little dust from the doors by day.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_corner | 9.6, 2.35, 0.75 | 15.2, 2.3, 7.9 | 66 | 10, 20.5 | from the corner by the door: the desk, the arch to the stair hall (the golden image hotel_lobby) |
| to_door | 16.9, 2.35, 7.9 | 11.5, 2, 1 | 66 | 10, 20.5 | from behind the desk's end to the main doors and the front windows |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### bar

**What its light says:** Small and fine: walnut and glass that catch one lamp; the afternoon sun low through the lane window along the bar top; by night a single warm pool at the bar's street end and the bottles' glints, the back of the room dark.

**Every light and its source:**

- Two front windows (south: sky only) and the lane window (west: direct sun 13:00 to sundown).
- One bracket lamp on the lobby wall (KitLamp00), four till one.

**Sun and sky:** West: from 13:00, the lane window's patch on the floor and the bar's end.

**Haze and smoke:** Cigar smoke in the evening.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_back | 18.2, 2.35, 8 | 23.5, 2.1, 1 | 66 | 16, 21 | down the room to the front windows |
| from_front | 23.8, 2.35, 0.7 | 18.5, 2, 7.5 | 66 | 16, 21 | from the street corner back along the bar |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### parlour

**What its light says:** The ladies' parlour: the morning room, east sun across the settees and the piano; in the evening one lamp and the rest in a soft dark, the room for quiet talk.

**Every light and its source:**

- Two east windows (direct sun 5:00 to 11:30), two front windows and a door (south: sky only).
- One bracket lamp on the lobby wall (KitLamp03), five till eleven.

**Sun and sky:** East: direct sun until 11:30, patches across the carpet toward the lobby wall.

**Haze and smoke:** None to speak of.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_lobby_wall | 8.5, 2.35, 8 | 1, 2, 1.5 | 66 | 9, 20 | across the room to the east and front windows |
| from_front | 0.7, 2.35, 0.8 | 8, 2, 7.5 | 66 | 9, 20 | from the front corner to the lamp and the lobby's door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### dining

**What its light says:** White linen is the light in this room: by day the east windows on six laid tables; at supper one lamp over the cloths, glass and plate picking it up, the sideboards at the pool's edge.

**Every light and its source:**

- Two east windows (direct sun 5:00 to 11:30) and the yard door (north).
- One bracket lamp (KitLamp04), five till nine.

**Sun and sky:** East: the breakfast sun across the tables until 11:30.

**Haze and smoke:** Steam and a little smoke from the kitchen's door at meals.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_hall_door | 9.1, 2.4, 14.75 | 1, 1.4, 9.3 | 66 | 8, 18.5 | across the tables to the east windows (the golden image hotel_dining) |
| from_window | 0.7, 2.35, 9.1 | 9, 1.8, 14.5 | 66 | 8, 18.5 | back from the window corner to the hall's door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### grand_hall

**What its light says:** The stair hall: two storeys of back windows, and on this side of the street the sun comes in at them most of the day, so the stair climbs into light; by night a strong lamp at its foot and a small one burning all night, the upper flight rising into dark.

**Every light and its source:**

- Four back windows on two storeys and the yard door (north: direct sun 6:30 to 18:30 in this valley).
- A bracket lamp at the stair's foot (KitLamp05), four till midnight; the night lamp (KitLamp06), always lit.

**Sun and sky:** North: direct sun through the day, patches down the flights and on the hall floor.

**Haze and smoke:** Dust in the sun's shafts; none at night.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| to_stair | 13.4, 2.35, 9 | 13.4, 4.5, 15 | 66 | 12, 21 | the stair against its windows |
| from_back | 16.5, 2.35, 14.6 | 10.5, 3, 9.2 | 66 | 12, 21 | from the back corner to the arch and the lamp at the stair's foot |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### kitchen

**What its light says:** The working room: lit before dawn by its one big lamp and the range's door, then by the back windows; steam in the light, the range a black mass against it.

**Every light and its source:**

- Two back windows (north: direct sun 6:30 to 18:30), the yard door and an east window (morning sun).
- One bracket lamp (KitLamp21), five in the morning till nine at night.
- The range's fire door (not a light in the game today).

**Sun and sky:** North and east: sun on the table and floor through the day.

**Haze and smoke:** Steam from the range and the scullery's door; smoke when the range is fed.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_pantry_door | 6.6, 2.35, 18.8 | 0.8, 1.9, 22 | 66 | 6, 12 | the range and the table against the back windows |
| from_yard_corner | 0.6, 2.35, 22 | 6.5, 2, 18.8 | 66 | 6, 12 | back to the lamp and the serving pantry's door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### hall

**What its light says:** Eighty feet of corridor: a window at each end by day, the middle dim; by night two small lamps, pools on the runner with doors in the dark between and light under some of them.

**Every light and its source:**

- An end window each way (east: morning sun; west: afternoon sun from 13:00).
- Two bracket lamps (KitLamp09, KitLamp10), five till midnight.

**Sun and sky:** The end windows' patches on the runner: east till 11:30, west from 13:00.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| west | 0.8, 6.45, 7.3 | 24, 6.3, 7.3 | 66 | 17.5, 22 | the whole hall toward the west window's evening sun |
| east | 23.6, 6.45, 7.3 | 0.5, 6.3, 7.3 | 66 | 9, 22 | the whole hall toward the east window's morning sun |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 4-22, dark 0.1-0.8, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### suite_parlour

**What its light says:** The best room in the house: French doors onto the gallery over Main Street; by night one good lamp, the walnut and the carpet rich in it.

**Every light and its source:**

- The French doors (south: sky only).
- One bracket lamp (KitLamp11), six till midnight.

**Sun and sky:** None direct.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| to_doors | 12, 6.45, 5.6 | 14.5, 6, 0.5 | 66 | 15, 21 | to the French doors |
| from_doors | 14.8, 6.45, 0.6 | 12, 6, 5.6 | 66 | 15, 21 | back into the room from the doors |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### room_4

**What its light says:** A dressed front room: a brass bed that takes the window's light by day; at night the lodger's one lamp from eight, the bed's brass in it.

**Every light and its source:**

- One front window (south: sky only).
- One bracket lamp (KitLamp12), eight till eleven.

**Sun and sky:** None direct.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| to_window | 7.4, 6.45, 5.6 | 4.6, 6, 0.6 | 66 | 15, 21 | the bed toward the window |
| from_window | 4.5, 6.45, 0.6 | 7.3, 5.9, 5.5 | 66 | 15, 21 | back to the door and the lamp |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### room_6

**What its light says:** A plain back room with no lamp of its own: two windows by day, and at night whatever the lodger carries up.

**Every light and its source:**

- A back window (north: direct sun 6:30 to 18:30) and a lane window (west: from 13:00).
- No lamp.

**Sun and sky:** North through the day, west from 13:00: the room's one riches.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 20.55, 6.45, 9 | 23.6, 5.4, 13.5 | 66 | 16 | the bed by its two windows (the golden image hotel_room) |
| from_window | 23.8, 6.45, 14.7 | 20.6, 5.9, 9 | 66 | 16 | back to the door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-26, dark 0.05-0.5, clipped 0-0.02

#### beer_cellar

**What its light says:** Under the bar: kegs on stillage by one lamp that never goes out, the bulkhead's edges the only daylight.

**Every light and its source:**

- One lamp (KitLamp28), always lit.

**Sun and sky:** None.

**Haze and smoke:** Damp air; no smoke.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_bulkhead | 23.4, -0.32, 10.4 | 18.2, -1, 4 | 66 | 12 | the kegs toward the lamp |
| from_lamp | 18.2, -0.32, 3.8 | 23.4, -1, 10.4 | 66 | 12 | from the lamp's end to the bulkhead |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### The pass

As it stood (the GPU, `light-five-2`; medians of the frame): by day a room seen from its window was a pale flat wall (the bar from its counter 33.4% at four, the dining room from its window 30.6 at eight, the parlour 39.4 at nine, the kitchen 44.1 at noon, room 4 31.2, room 6 34.6 and 41.1, the upper hall east 39.5; the aim 12 to 26), and what looks back at the windows or stands deep in the house was under it (the lobby toward its doors 9.0, the stair hall 8.9 and 6.9, the suite's parlour 10.2). By night every view was inside its median (3.4 to 8.4), with the stair hall, the parlour from its front, room 4 and the suite toward its doors over 80% within five levels of black. On the bar door's open leaf in the lobby, day and night, a round glow with no lamp.

The lobby's glow (#2132's leftover): the highlight, in the varnish of the bar door's leaf, of the cellar's stores lamp (KitLamp29) two and a half metres below, shining up through the lobby's floor. A lamp that casts no shadows shines through floors and walls. Found by hiding each light that reaches the spot in turn (the cell 0.79 with it, 0.03 without). The stores' and the cellar passage's lamps cast shadows now, as the beer cellar's did, and the lamps' rule in the spec says so. Seen from the lobby at night the frame costs no more (render CPU 5.56 to 5.30 ms and 4.76 to 4.34 in software, the same draw calls).

The day (`light.window_day` 8, was 14; the windows' share of the fill, `light.bounce.fill.window_gain`, 7, the default 3.33): less of the windows' own light on the paper and more of what the room throws back, so the paper keeps its colour and the light falls off across a room. In the valley, software, like for like: the bar from its counter at four 33.6 to 25.6 and back toward its windows 15.3 to 11.7; room 6 34.8 to 27.3 and 41.2 to 31.4; the lobby at ten 20.1 to 15.6 and toward its doors 8.9 to 8.0. The stair hall at noon 5.6 up the stair and 7.8 from its back (the GPU's 6.9 and 8.9): its stair is dark wood seen against its own windows. The blind critic chose the new render in all six of these views (sure in two).

The lamps' light (`flame`, measured from the prop's middle, 13 cm off the wall). The 24 that cast no shadow stand 20 cm out, as in saloon B and the barber's (at the kit's 4 cm each burnt a cream disc on its own wall). The seven that cast shadows (the bar's, the lobby's, the dining room's, the suite's and the cellar's three) keep the kit's flame: at 20 cm their light stood in front of their own chimney and hung the lamp's silhouette on the wall behind (tried, and the blind critic chose the old in each: "as if it were lit from the room"); at the flame the shadow falls down the wall "as under a real lamp".

The lobby's lamp hung on the parlour wall at the wall clock's own place, 5 cm apart (the critic: "the lamp sits right on the wall clock, so the clock face is the brightest thing in the room and reads as the light itself"). Tried on the bar wall by the desk, past the bar door's swing (the plan's rule: the desk is the brightest place in the lobby): its light showed in the bar behind that wall, as bright slits between the partition's boards and an evenly lit door leaf "with no lamp on that side" (the critic's second round, sure against it). It hangs on the parlour wall now, 1.3 m from the clock toward the arch (`g_parlour`, 7.7 m along), with the parlour's own lamp behind it: the clock and the settee are lit from the side, and the desk's end is the dark one until the desk has its own lamp. Software, half past eight: from the corner 6.5% with 63% dark (the GPU as it stood 8.4 and 46%), toward the doors 5.1 and 71% (6.1 and 63%): darker than it stood, inside the aim, for the lit clock face and the glow on the bar door's leaf were much of what was bright.

The suite's parlour: its one lamp's light goes 6 m, was 3.75 (its `reach` 8, was 5; the building's lamps reach 0.75 of theirs, `light.lamps.reach`), for it stopped short of the gallery doors 4 m away: toward the gallery doors at nine 5.5 with 65% dark (4.0 and 90%), from the doors 7.8 and 52% (5.3 and 75%).

As merged otherwise, at night (software; the GPU's as it stood in brackets): the bar at nine 4.1 from its back and 5.5 from its counter with 71% and 66% dark (4.4 and 5.2; 71% and 69%: its own lamp is as it was); the parlour at eight 6.4 and 4.9 with 69% and 82% dark (5.9 and 4.6; 76% and 86%); the stair hall at nine 4.2 and 3.4 with 86% and 81% (4.1 and 3.4; 88% and 83%); room 4 at nine 5.1 and 5.9 with 78% and 74% (4.7 and 5.4; 81% and 78%); the upper hall at ten 6.6 and 6.5 with 69% and 60% (6.5 and 6.5; 74% and 62%). **Over their aim still** (80% dark at most): the stair hall and the parlour from its front; both are one lamp in a big room, and the cool light the night rule asks of the windows doesn't show (below).

The blind critic (`docs/screenshots/judge/2026-12-25_light_hotel/critic.md`), two rounds, pairs before and after in an order it wasn't told. **Round 1** (sixteen views): PASS by day, narrowly (it chose the new render in all six like-for-like day views; the stair black at noon, the window light's curved edge on a side wall and a grey halo round a street window against it); FAIL in the evening and at night (no cool light through any window, the darks crushed, the lobby's lamp on the clock, the lamp-shaped shadows of the lamps then 20 cm out). **Round 2** (ten night views, after the lamps were put right): FAIL: "the night rule is not met in any of the twenty frames". It chose the new lamps in the lobby from its corner and the suite toward its doors (sure), the old in the lobby toward its doors and **the bar from its back (sure)**, where the lobby's lamp, then on the bar wall by the desk, lit a door leaf in the bar through the wall. So the lobby's lamp is back on the parlour wall, 1.3 m from the clock toward the arch (not judged again). In four of the ten views it was shown the pass against the same with the night's window light at four times, and chose the stronger in all four (sure in two), while saying it only "carries the start" of the night rule: that trial is on Sean's sheet, not merged.

Left: **no GPU round** (three requests, `light-hotel-1`, `-2` and `-3`, found no card: $0): the frames here are software's, the render cost of the building's views is the first round's (5 to 19 ms and 2,000 to 9,700 draw calls a view on the pod: #2220's ground). **The night's window light** doesn't show beside the lamps in any room (the critic's first fault in three buildings now): its strength is the look's (`room.opening_night_gain`), on Sean's sheet with frames at four times. **The window light's curved edge on a side wall** (the lobby, the stair hall): RoomLight's spot's rim, in every daylight building. **The stair at noon** reads black against its windows. **At half past six the street through the dining room's windows is still in full day** (the street's step). **Round glows on the stair at night**, most likely a lamp's highlight through the stair as the lobby's was (the stair hall's lamps cast no shadows): not traced. **Sky shows through gaps** between the joist ends at the top of the stair hall's back wall and behind the gallery's balusters (the building's, gameplay's). The rooms are part-furnished; the desk isn't in yet, and a lamp on it would be the lobby's truest light.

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
- **[gpt_carpet_beater]** Victorian carpet beater (Victorian). measures 750 × 260 mm. Original three-loop plait and turned handle. <https://shop.aghendy.com/products/antique-carpet-beater>
- **[gpt_cleaning_pail]** 19th-century coopered bucket (19th-century). gives 355 × 305 mm with 190 mm height and twin grips. Adapted to cleaning use with dark iron hoops. <https://www.sellingantiques.co.uk/1206199/19th-century-coopered-oyster-bucket/>
- **[gpt_laundry_hamper]** 19th-century oval basket (19th-century). gives 950 × 700 mm plan and 700 mm height. Wale spacing, lashing and ear profile are original. <https://www.lorfordsantiques.com/oval-basket-da0215528>
- **[gpt_copper_pots]** 1880s saucepan (1880s). gives 8⅞ in diameter, 4⅞ in height and 19¼ in including handle. Adapted handle eye and heat wear. <https://www.ebay.com/itm/352635789940>
- **[gpt_roasting_pan]** Victorian roasting pan (Victorian). records 620 × 390 × 170 mm, 3 mm rim and tin lining. Forged grips and discolouration are original. <https://www.hemswell-antiques.com/antiques/decorative-antiques/antique-brass/large-antique-french-copper-roasting-tray-roasting-pan-91223.html>
- **[gpt_dinner_wagon]** Victorian dinner wagon (Victorian). supplies 1140 × 580 × 970 mm, three tiers and brass casters. Turnings, fillet rails and joinery are original. <https://www.anthonyshort.co.uk/antiques-sold-gallery/sold-19th-century-mahogany-dinner-wagon-14-1734.html>
- **[gpt_silver_tray]** American silver tray (no date given). gives 787 × 505 × 60 mm. Original scroll handles and chasing. <https://www.metmuseum.org/art/collection/search/8793>
- **[gpt_cellar_rack]** 19th-century wine cage (19th-century). gives the 1040 × 540 mm footprint, 1130 mm height and double depth. Open framing with new shelf spacing for hotel bottles. <https://www.antiques-atlas.com/antique/antique_wrought_iron_wine_cagerack/as111a1927>
- **[gpt_corkscrew]** Direct-pull corkscrew (no date given). records 110 × 85 mm. Form adapted with five turns and a brass collar. <https://moorabool.com/product/corkscrew-with-wooden-handle-19th-20th-c/>
- **[gpt_correspondence]** US envelope size chart (no date given). lists 149 × 85 mm letter stock. Address, cords and contents are fictional. <https://www.upss.org/assets/images/pdf/usenvelopesizechart.pdf#page=1>
- **[gpt_postal_scale]** 1880 postal scale (1880). records 265 × 130 × 120 mm. Adapted balance, four weights and plate for the hotel. <https://www.sellingantiques.co.uk/1202429/fantastic-set-of-large-antique-victorian-postal-scales-and-weights-by-smordan-london/>
- **[gpt_sealing_wax]** 19th-century seal (19th-century). gives 65 mm length and 35 mm grip. Original profiles, stick length and seal design. <https://www.opusantiques.co.uk/product-page/antique-treen-desk-seal>
- **[gpt_staff_chest]** Victorian pine trunk (Victorian). gives 656 × 412 × 381 mm for the carcass. Bail, hasp and straps project beyond that. Original repairs and fittings. <https://belvoir.co/antique/antique-victorian-pine-tack-trunk-chest-box-c1860-2262/>
- **[gpt_claim_map]** Colorado map, 1879 (1879). supplies the 850 × 550 mm sheet. [Leadville mining ... <https://www.loc.gov/resource/g4314l.pm000710/>
- **[gpt_private_memo]** Small note paper (no date given). gives 6 × 4¼ in. Invented wording alludes to the hotel takeover. <https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/>
- **[gpt_share_certificate]** Colorado mining stock, 1880–81 (1880–81). gives 10 × 6 in. Fictional issue, share count and issuer. <https://holabirdamericana.liveauctiongroup.com/Colorado-Mining-Stock-Certificate-Pair-Unadilla-and-Zephyr_i26082179>
- **[gpt_silver_sample]** Tenmile mineral catalogue (no date given). gives 127 × 103 × 48 mm. Approximate matrix envelope with additional quartz points, wires and invented mount. <https://www.mindat.org/FW9-LTH>
- **[gpt_damaged_fastener]** Victorian-pattern sash fastener catalogue (Victorian). provides 65 mm width and 21 and 25 mm plate depths. A modern measurement comparison only. Mounting, bend and finish are original. <https://interioreffects.co.nz/product/victorian-lever-on-plate-with-privacy-function/?attachment_id=70929&download_file=5c8b202e8aab7#page=96>
- **[gpt_double_charge]** US postal stationery (1873-1923). gives 149 × 85 mm and [note paper](https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/) gives ... <https://www.upss.org/assets/images/pdf/usenvelopesizechart.pdf#page=1>
- **[gpt_unfinished_letter]** Note paper sizes (no date given). describe a 6 × 4¼ in note. Her words and keepsake are fictional. <https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/>
- **[gpt_sample_case]** Circa 1880 leather case (1880). records 510 × 370 × 180 mm shut. Converted to salesman use with dividers implied by folded sample bundles. <https://www.sellingantiques.co.uk/1176620/antique-ostrich-leather-weekend-case-50-cm-wide-c-1880/>
- **[gpt_bell_pull]** Victorian tapestry bell pull (Victorian). records 71 inches with gilt handle and just over 2½ inches for the strip. Brown backing, mount, travel and hardware layout ... <https://www.batesandhindmarch.com/product/victorian-bell-pull-of-tapestry-with-gilt-brass-handle/>
- **[gpt_champagne]** Nineteenth-century mould-blown French bottle (Nineteenth-century). gives 295 mm glass height, 92 mm diameter and a 28.5 mm neck. Closure, region, fictional vintage and gilt collar are ... <https://docmalikfern.com/wp-content/uploads/2020/05/bottles-19thc-wines-french-german-gallery.pdf#page=7>
- **[gpt_secret_writing_box]** Walnut writing slope, circa 1870 (circa 1870). documents a 350 × 240 × 155 mm case with concealed drawers. [Trade dollar, ... <https://www.sellingantiques.co.uk/645528/victorian-walnut-writing-slope-with-secret-drawers/>
- **[gpt_boot_scraper]** Victorian scraper (Victorian). gives 290 × 350 × 180 mm. Twin openwork braces, rim and wear are interpretations. <https://www.sellingantiques.co.uk/1210760/victorian-cast-iron-boot-scraper/>
- **[gpt_closed_umbrella]** Royal Collection, mid 19th century (19th century). measures 1020 × 45 × 40 mm. Turned hardwood grip replaces ivory. Fold pattern and fastenings invented. <https://www.rct.uk/collection/34539/umbrella>
- **[gpt_coach_lantern]** National Trust carriage lamp, 1860–80 (1860–80). gives 560 mm height and 550 mm circumference with a three-tier chimney. The burner, octagonal glazing and iron mount are ... <https://www.nationaltrustcollections.org.uk/object/272873.5.2>
- **[gpt_entrance_mat]** Dry goods price list, 1895–96 (1895–96). gives an 18 × 30 inch outdoor cocoa mat. Later size comparison only. Binding, thickness and tread pattern inferred. <https://siamcostumes.com/cutters_guides/pdf/fallwinter18956p00jord.pdf#page=199>
- **[gpt_house_rules]** 1881 printed broadside (1881). gives a 5⅝ × 17⅜ inch paper format. Invented hotel rules, lettering and gilt frame. <https://historical.ha.com/itm/political/posters-and-broadsides-pre-1896-/the-honolulu-saturday-press-supplement-early-hawaii-broadside/a/6327-43528.s>
- **[gpt_letter_opener]** Smithsonian paper knife, circa 1880 (circa 1880). gives 203.2 × 25.4 × 19.05 mm. Diamond blade, capped handle and inlay devised for the desk. <https://americanhistory.si.edu/collections/object/nmah_322017?form=FUNPYRYGFFP>
- **[gpt_mail_pigeonholes]** Stationery cabinet, 1875 (1875). supplies a 1470 × 1070 × 440 mm envelope. The open front, walnut, grid, numbering and letter contents are original adaptations. <https://www.merchantofwelby.com.au/australian-furniture/19th-century-australian-cedar-pigeonhole-stationery-cabinet>
- **[gpt_rail_timetable]** Condensed timetable, June 1878, lot 247 (1878). gives a 7 × 3½ inch fold. [1882 train schedules](https://cprr.org/Museum/Ephemera/CP-UP_Timetable_1882.html) inform the types of ... <https://www.proxibid.com/asp/CatalogPrint.asp?aid=28483>
- **[gpt_telegrams]** London Museum delivery sheet, 1854 (1854). measures 245 × 179 mm. The landscape treatment and wording are invented. [American wire, ... <https://www.londonmuseum.org.uk/collections/v/object-491436/telegram/>
- **[gpt_box_mill]** Aberdeen mill, circa 1870 (circa 1870). records 255 mm overall, 143 mm box, 178 mm top and 162 mm base. Iron profile, crank throw and carved front invented. <https://emuseum.aberdeencity.gov.uk/objects/12415/coffee-grinder>
- **[gpt_breakfast_egg_cup]** American egg cup, 1870–80 (1870–80). measures 108 × 70 mm. We chose blue glass and a gilt rim. <https://www.metmuseum.org/art/collection/search/3517>
- **[gpt_breakfast_tray]** Mahogany breakfast tray, circa 1850 (circa 1850). documents 610 mm width, low rails, handles and four short legs. Depth, height, joint layout and walnut treatment are adapted. <https://www.sellingantiques.co.uk/1127647/mid-19th-century-mahogany-lap-tray-breakfast-bed-tray-c1850-61cm-wide-stamped/>
- **[gpt_butter_dome]** American butter dish, 1870–90 (1870–90). gives 165 mm height and 197 mm diameter. The flutes, butter pat and blue edged china are original choices. <https://www.metmuseum.org/art/collection/search/2341>
- **[gpt_salt_creek_gazette]** Colorado newspaper, 1882 (1882). gives 550 mm page height. A half fold, 358 mm page width, the masthead, news, price and advertisements are invented. <https://www.loc.gov/item/sn85067359/>
- **[gpt_clothes_wringer]** Victorian clothes wringer (Victorian). records a 385 mm height and 16 inch rollers. Rubber, cast clamps, crank throw and gear pattern are our interpretation. <https://www.objectlessons.org/houses-and-homes-victorians/clothes-wringer-victorian-original/s59/a936/>
- **[gpt_flat_iron]** Laundry iron, circa 1880 (circa 1880). records 100 mm width and 160 mm height. Sole length, curved bow and polish inferred. <https://victoriancollections.net.au/items/678073140d49d20335c5e7f8>
- **[gpt_linen_cart]** Large nineteenth-century wicker basket (no date given). measures 1420 × 850 × 650 mm. We used its volume for hotel linen. Hinged cover, bands, wheelbase, fittings and payload are ... <https://norfolkreclamation.co.uk/all-stock/antiques/furniture/bathroom/wicker-laundry-basket-large-19th-c-gpo-woven-storage-basket/>
- **[gpt_washboard]** US washboard patent model, 1876 (1876). gives 317.5 × 171.45 mm. Enlarged to a working format using the 24 × 12⅞ inch [full ... <https://americanhistory.si.edu/collections/object/nmah_323722>
- **[gpt_backgammon]** Painted folding board, circa 1885 (circa 1885). measures 17 × 15½ × 1¼ inches open. Colour order, ironwork and counter profiles invented. <https://jeffbridgman.com/inventory/paint-decorated-book-box-folding-1885-o1513.html>
- **[gpt_chess_endgame]** Folding chess board (Victorian). supplies the 400 mm playing furniture envelope and [late Victorian ... <https://www.sellingantiques.co.uk/1140422/folding-chess-board-and-staunton-style-chess-set/>
- **[gpt_match_safe]** American porcelain matchsafe, 1830–70 (1830–70). measures 48 × 48 × 57 mm. Interpreted here as an open fluted table safe with individual matches. <https://www.metmuseum.org/art/collection/search/4992>
- **[gpt_calling_case]** Mother-of-pearl card case, circa 1870 (circa 1870). measures 100 × 70 × 10 mm. New brass and pale shell design, individual visiting cards and fictional name. <https://www.sellingantiques.co.uk/450833/an-exquisite-victorian-mother-of-pearl-card-case-with-silver-inlay/>
- **[gpt_folding_fan]** French painted fan, 1880 (1880). gives 470 × 248 mm. Original brocade and nineteen sticks replace the decorated parchment. <https://www.metmuseum.org/art/collection/search/209797>
- **[gpt_hatpins]** American hatpin, 1880–1900 (1880–1900). gives 235 × 16 mm. Pad, alternating beads and settings invented. <https://americanhistory.si.edu/collections/object/nmah_357608>
- **[gpt_silk_parasol]** American parasol, 1870 (1870). gives a 21½ inch extended shaft. The shaft stays extended in this pose. Tie, scalloped border and handle are original. <https://www.metmuseum.org/art/collection/search/157301>
- **[gpt_snow_shovel]** Wooden snow shovel, 1867–99 (1867–99). gives 310 × 1265 × 370 mm as a scale comparison. Local five-board construction and iron shoe are original. <https://museumcollection.tokyo/en/works/6992689/>
- **[gpt_icebox]** Michigan refrigerator, 1882 (1882). gives 27 × 40⅛ × 18½ inches with wood, galvanised metal, cast iron and brass. Compartment arrangement, moulding, racks and ... <https://www.thehenryford.org/collections/explore/artifact/207678>
- **[gpt_kitchen_scales]** Cast iron balance, circa 1860 (circa 1860). records 597 × 229 × 191 mm. Casting, pan depth and pointer designed here. <https://www.1stdibs.com/furniture/more-furniture-collectibles/collectibles-curiosities/scientific-instruments/19th-century-cast-iron-balance-scale/id-f_10958581/>
- **[gpt_meat_safe]** Nineteenth-century meat safe (Nineteenth-century). documents 1330 × 730 × 500 mm, pitched top, wire mesh and square legs. Fixed roof, unpainted pine and wire pattern are choices. <https://www.easyliveauction.com/catalogue/lot/738972949ce7229ecf59c991d3b1f67e/0af8d24542e81eb9357e7ef448a6646f/irish-vernacular-lot-50/>
- **[gpt_preserving_jars]** Preserving jar, 1882–1900 (1882–1900). gives 228 mm overall, 220 mm glass and 116 mm diameter. Original cap ribs, labels and contents. <https://glasscollection.cmog.org/objects/1642/jar>
- **[gpt_hidden_tin]** Nineteenth-century money box (Nineteenth-century). supplies 250 × 130 × 120 mm. Smaller lock, dark lacquer, brass lines and carry bail interpreted. <https://www.easyliveauction.com/catalogue/lot/2af234cf53e40f2a80fdf8c60fc4f5cb/4fda2bede42159e1520a8d57a60491e6/182nd-auction-lot-4026/>
- **[gpt_key_cupboard]** 19th-century oak key cupboard (19th-century). gives 360 × 480 × 100 mm case dimensions. Projecting fittings, installed keys, panel and hook layout are our choices. <https://www.sellingantiques.co.uk/1065496/carved-oak-key-cupboard/>
- **[gpt_master_keys]** Victorian hotel key listing (Victorian). reports a 3½ inch key, consistent with batch 28. Bow, bits and ring are interpretations. <https://www.etsy.com/listing/4465000920/rare-vintage-1800s-victorian-era-hotel>
- **[gpt_book_safe]** Mid-Victorian book safe, circa 1870 (Victorian). supplies a 5 inch width and vacant compartment with clasp. Height and thickness adapted. [1877 ... <https://www.doeandhope.com/products/a-mid-victorian-leather-brass-book-safe-c-1870>
- **[gpt_bribery_envelope]** US postal chart (no date given). lists 149 × 85 mm letter stock. [Trade dollar](https://americanhistory.si.edu/collections/object/nmah_10834) supplies a 37.8 mm ... <https://www.upss.org/assets/images/pdf/usenvelopesizechart.pdf#page=1>
- **[gpt_hidden_letters]** US letter envelopes (1873-1923). give 149 × 85 mm. [Note paper](https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/) gives 6 × ... <https://www.upss.org/assets/images/pdf/usenvelopesizechart.pdf#page=1>
- **[gpt_portrait_miniature]** American portrait format, 1850 (1850). gives a sight size of 83 × 67 mm. Gilt case, profile painting, brooch and dress are original. <https://www.metmuseum.org/art/collection/search/10599>
- **[gpt_private_accounts]** Pocket accounts, 1877–82 (1877–82). gives a closed size of 6 × 3½ inches. Open spread, markers and the conflicting entries are fiction. <https://www.ebay.com/itm/307193673035>
- **[gpt_bedside_teeth]** Science Museum Group lower denture (1880–1930). records 63 × 42 × 15 mm, dated 1880–1930. The tumbler is sized to take the arch. <https://collection.sciencemuseumgroup.org.uk/objects/co101319/full-lower-denture-dentures>
- **[gpt_card_shim]** American cards, catalogue PDF p. 14 (no date given). records a 91 × 63 mm format. The shim folds that stock in half. <https://ilab.org/assets/catalogues/Hholiday2022-web.pdf#page=14>
- **[gpt_crooked_landscape]** Rocky Mountains oil sketch (no date given). gives a 14 × 19 inch painted area and framed dimensions of 22½ × 27¼ inches. Original fictional river valley, no reproduction of ... <https://www.metmuseum.org/art/collection/search/828563>
- **[gpt_fiddler_drawer]** Clerk’s desk tidy, 1870 (1870). gives the 360 mm width. This is a portable drawer insert proportioned to that width, not a replacement for the hotel desk mesh. <https://www.sellingantiques.co.uk/1111504/antique-clerks-desk-tidy-english-oak-organiser-letter-rack-victorian-1870>
- **[gpt_field_camera]** Folding field camera, circa 1880 (circa 1880). lists 230 × 225 × 90 mm and 4¾ × 6½ in plates. The 225 × 230 standards, extended bed, focusing draw and tripod in working pose ... <https://collection.sciencemuseumgroup.org.uk/objects/co16534>
- **[gpt_flask_book]** American handbook, 1880 (1880). gives 22 cm height and 724 pages. [American pocket flask](https://www.metmuseum.org/art/collection/search/6634) gives 5¼ inches ... <https://www.loc.gov/item/04023149/>
- **[gpt_found_drawer]** Clerk’s desk tidy, 1870 (1870). gives the 360 mm width. This is a portable drawer insert proportioned to that width, not a replacement for the hotel desk mesh. ... <https://www.sellingantiques.co.uk/1111504/antique-clerks-desk-tidy-english-oak-organiser-letter-rack-victorian-1870>
- **[gpt_growth_jamb]** London Museum folding rule (no date given). provides a surviving rule reference. Graduation pitch is exactly one inch across a four-foot measuring interval. The casing ... <https://www.londonmuseum.org.uk/collections/v/object-130886/rule/>
- **[gpt_linen_trolley]** Victorian industrial wicker basket on wheels (Victorian). records 800 × 460 × 510 mm. Interpreted with rope ears, two axles, an open top and removable linen. <https://www.vinterior.co/home-decor/accessories/baskets/victorian-industrial-basket-on-wheels-sku55071683>
- **[gpt_mayors_linen]** Man’s handkerchief (no date given). measures 876 × 864 mm. Folded twice each way, layers grouped. Initials chosen for the fiction. <https://www.metmuseum.org/art/collection/search/219152>
- **[gpt_mayors_portrait]** Library of Congress cabinet mounts (no date given). measure about 105 × 165 mm. Imagined adults in original sepia vignettes, no real sitters. <https://www.loc.gov/pictures/collection/tgm/item/tgm001517/>
- **[gpt_mouse_trap]** National Trust 1332170 (no date given). records a 220 × 90 × 150 mm wooden trap. [Early American wooden ... <https://www.nationaltrustcollections.org.uk/object/1332170>
- **[gpt_mud_boots]** Smithsonian bootjack (no date given). gives 10 × 4½ × 3 in. [Leather boot measurements](https://www.metmuseum.org/art/collection/search/88782) give 483 × 108 × 264 mm. ... <https://americanhistory.si.edu/collections/object/nmah_878287>
- **[gpt_newspaper_stand]** Oak and brass stand, c. 1880 (c. 1880). measures 365 × 365 × 160 mm. [Colorado weekly, 1882](https://www.loc.gov/item/sn85067359/) gives a 55 cm leaf. The half fold, ... <https://antiques-atlas.com/antique/antique_newspaper_stand_english_oak_brass/as272a6393>
- **[gpt_parlour_rules]** Library of Congress broadside (no date given). records 25 × 17 cm. This reference sets the paper format only. Type, rules and mouldings are original. <https://www.loc.gov/pictures/item/2012647641/>
- **[gpt_plate_case]** Leather case, c. 1880 (c. 1880). supplies a 510 × 370 × 180 mm body. Strap lengths and fittings are project designs. [Folding field camera, circa ... <https://www.sellingantiques.co.uk/1176620/antique-ostrich-leather-weekend-case-50-cm-wide-c-1880/>
- **[gpt_saloon_tab]** Account book, c. 1880 (c. 1880). records a 475 × 345 mm folio. This is a loose bill cut to a quarter leaf, 237.5 × 172.5 mm. <https://www.interencheres.com/en-US/art-decoration/livres-anciens-et-modernes-694167/lot-89901008.html>
- **[gpt_shaving_roll]** Kochs 1884, pp. 77–79 (1884). lists medium mugs, horn scales and leather strops. A 6/8 in blade and the project’s 100 mm diameter mug anchor this travelling ... <https://archive.org/details/pricelistbarbers00koch>
- **[gpt_staff_meal]** Earthenware cup and saucer (1882). supply the 60 mm high, 62 mm diameter bowl and 122 mm saucer. [Colorado weekly, 1882](https://www.loc.gov/item/sn85067359/) gives ... <https://collection.qagoma.qld.gov.au/objects/5650>
- **[gpt_telegram_rack]** Victorian letter rack (Victorian). records 355 × 255 × 180 mm. Slot spacing and folded covers are fitted to this example. <https://www.sellingantiques.co.uk/1099152/victorian-mahogany-letter-rack/>
- **[gpt_tuttle_case]** Leather case, c. 1880 (c. 1880). supplies a 510 × 370 × 180 mm body. Strap lengths and fittings are project designs. <https://www.sellingantiques.co.uk/1176620/antique-ostrich-leather-weekend-case-50-cm-wide-c-1880/>
- **[gpt_tuttle_checks]** Surviving brass baggage check (no date given). records 1⅜ × 2 inches. The pair uses a local hotel stamp and fictional number 417. <https://cprr.org/Museum/Ephemera/Baggage_Tag.html>
- **[gpt_tuttle_watch]** Science Museum Group 1938-321 (1938-321). records 16 × 53 × 77 mm overall. This original open hunter adapts the silver case and enamel material. Link count and inscription ... <https://collection.sciencemuseumgroup.org.uk/objects/co590/pocket-watch-with-calender-in-silver-case-1840-1880>
- **[gpt_west_scraper]** Henry Ford boot scraper (no date given). records cast iron at 8¾ × 9¼ × 2½ inches. Finials, ribs and accumulation are original. <https://www.thehenryford.org/collections/explore/artifact/487158>
- **[gpt_hymnal_manual]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_paris_stereographs]** 1870 stereo mounts (1870). give 180 × 90 mm cards. The two drawings differ slightly in viewpoint. A prop for inspection, no optical simulation. <https://www.loc.gov/item/2016649254/>
- **[gpt_smoking_cap]** Embroidered cap (no date given). measures 190 × 150 mm. Cord and crown interpreted. <https://emuseum.aberdeencity.gov.uk/objects/12439/embroidered-velvet-smoking-cap>
- **[gpt_vigour_tonic]** Early nineteenth century bottle (no date given). measures 73 × 37 × 34 mm. Label, shoulder, cap and contents imagined. <https://collection.sciencemuseumgroup.org.uk/objects/co8345168/bottle-of-laudanum>
- **[gpt_loaded_dice]** Bone dice (no date given). measure 12.7 mm on each side. A dull plug in each ace hints at added weight. <https://americanhistory.si.edu/collections/object/nmah_860555>
- **[gpt_marked_deck]** 1865–70 cards (1865–70). give 64 × 92 mm. Invented suit marks and ornamental backs. Representative stack only. <https://www.gardnermuseum.org/experience/collection/15244>
- **[gpt_sheriffs_iou]** Period note stock (no date given). gives the 6 × 4¼ inch format. Words and people are invented. <https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/>
- **[gpt_lacquer_pipe]** Nineteenth-century Chinese set (Nineteenth-century). includes a 562 mm pipe and a 594 mm tray. New fittings, proportions and ornamental scheme. <https://www.christies.com/en/lot/lot-4733199>
- **[gpt_lacquer_tray]** Nineteenth-century Chinese set (Nineteenth-century). includes a 562 mm pipe and a 594 mm tray. New fittings, proportions and ornamental scheme. <https://www.christies.com/en/lot/lot-4733199>
- **[gpt_laudanum_script]** Early nineteenth century bottle (no date given). measures 73 × 37 × 34 mm. Label, shoulder, cap and contents imagined. [Period note ... <https://collection.sciencemuseumgroup.org.uk/objects/co8345168/bottle-of-laudanum>
- **[gpt_opium_lamp]** Nineteenth century glass lamp (Nineteenth-century). measures 130 mm high. [Nineteenth-century Chinese set](https://www.christies.com/en/lot/lot-4733199) includes a 562 mm pipe and a ... <https://www.galeriedelalande.com/opium-chinese-objects/opium-tools/opium-lamp-glass-db3>
- **[gpt_physicians_case]** English medicine chest (no date given). gives 185 × 140 × 110 mm. Leather-covered boards, internal partitions and missing vial are fictional. <https://collection.sciencemuseumgroup.org.uk/objects/co200076/english-nineteenth-century-medicine-chest-with-contents>
- **[gpt_balcony_prints]** Library of Congress cabinet mounts (no date given). measure about 105 × 165 mm. Imagined adults in original sepia vignettes, no real sitters. <https://www.loc.gov/pictures/collection/tgm/item/tgm001517/>
- **[gpt_cipher_register]** 1877–82 pocket accounts (1877–82). gives a 6 × 3½ inch closed format. Binding and opening adapted. All entries fictional. <https://www.ebay.com/itm/307193673035>
- **[gpt_landscape_eye]** Canvas size comparison (no date given). gives a 12 × 16 inch painting format. New mountain view, aperture, frame and shutter. <https://www.heffel.com/links/archives/2011_August.pdf#page=5>
- **[gpt_observation_panel]** Oak panel (no date given). gives 350 × 320 × 30 mm. Sized the inner panel with clearance. Walnut finish, frame and swing invented. <https://www.sellingantiques.co.uk/1163995/19th-c-carved-oak-panel/>
- **[gpt_ransom_demand]** Period note stock (no date given). gives the 6 × 4¼ inch format. Words and people are invented. <https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/>
- **[gpt_sealed_packets]** Postal envelope chart (no date given). gives 149 × 85 mm letter stock. Seals and contents fictional. <https://www.upss.org/assets/images/pdf/usenvelopesizechart.pdf#page=1>
- **[gpt_confiscated_rings]** Cigar box (no date given). gives 210 × 120 × 60 mm closed. Open display, pad and varied bands are original. [Gold ... <https://americanhistory.si.edu/collections/object/nmah_1977090>
- **[gpt_discretion_jar]** Preserving jar (1877). gives glass height 220 mm and diameter 116 mm. Cap removed. [1877 trade ... <https://glasscollection.cmog.org/objects/1642/jar>
- **[gpt_maids_journal]** 1877–82 pocket accounts (1877–82). gives a 6 × 3½ inch closed format. Binding and opening adapted. All entries fictional. <https://www.ebay.com/itm/307193673035>
- **[gpt_notice_gentlemen]** Note paper size history (no date given). gives 6 × 4¼ inches. A double-size sheet, trimmed for this frame. The joke and the frame are new. <https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/>
- **[gpt_true_register]** 1877–82 pocket accounts (1877–82). gives a 6 × 3½ inch closed format. Binding and opening adapted. All entries fictional. <https://www.ebay.com/itm/307193673035>
- **[gpt_debt_ledger]** 1877–82 pocket accounts (1877–82). gives a 6 × 3½ inch closed format. Binding and opening adapted. All entries fictional. <https://www.ebay.com/itm/307193673035>
- **[gpt_intercepted_mail]** Postal envelope chart (no date given). gives 149 × 85 mm letter stock. Seals and contents fictional. [Period note ... <https://www.upss.org/assets/images/pdf/usenvelopesizechart.pdf#page=1>
- **[gpt_laundry_contract]** Period note stock (no date given). gives the 6 × 4¼ inch format. Words and people are invented. <https://mrsdaffodildigresses.wordpress.com/2019/01/23/fashions-in-stationery-1873-1923/>
- **[gpt_prayer_book_map]** 1877–82 pocket accounts (1877–82). gives a 6 × 3½ inch closed format. Binding and opening adapted. All entries fictional. A prayer book in the same pocket format. ... <https://www.ebay.com/itm/307193673035>
- **[gpt_aristotles_masterpiece]** Huntington copy (no date given). gives 16 cm. [American trade](https://wellcomecollection.org/works/kbndqqvz) documents under-counter sales. Pocket proportions ... <https://www.huntington.org/collections/lib-470495>
- **[gpt_fruits_of_philosophy]** Wellcome edition (1877). records 19 cm and a tentative date of 1877. Thickness, lettering and all artwork are original interpretations. No facsimile pages ... <https://wellcomecollection.org/works/btk9sbsx>
- **[gpt_kama_sutra]** First issue in seven parts (1883). measures 245–250 × 154–157 mm. Pale green first wrapper and buff sequence. The 1883 English printing is one year late for 1882. ... <https://www.christies.com/en/lot/lot-4256223>
- **[gpt_perfumed_garden]** Translator’s historical note (1876). describes the very rare 1876 French issue. Fictional collector binding, no claim of a Colorado copy. [Printing tables, Post ... <https://burtoniana.org/books/1886-Perfumed%20Garden/index.htm>
- **[gpt_social_freedom]** Library of Congress (no date given). lists the New York speech at 43 pages and 25 cm. Title shortened on wrapper. Thickness, lettering and all artwork are original ... <https://www.loc.gov/item/09008216/>
- **[gpt_art_of_seduction]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_bachelors_companion]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_conjugal_happiness]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_marriage_chamber]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_secret_paris]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_denver_directory]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_every_husband]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_madame_florence]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_matrimonial_exercises]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_salesman_confessions]** Printing tables, Post octavo (no date given). give 8 × 5 inches. A comparative trade format from a later printing guide. These are invented titles. Trim, thickness, tooling, ... <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_crank_massager]** Science Museum Group, hand crank (1871–1900). records wood, steel, brass, 282 × 125 × 74 mm and 1871–1900. Metadata CC0. The date range includes 1882 but does not establish ... <https://collection.sciencemuseumgroup.org.uk/objects/co142441/vibrator-operated-by-cranking-a-handle>
- **[gpt_french_leaflet]** French illustrated instruction sheet, 1878 (1878). provides a 23 cm sheet format only. Folded in half to 115 mm with 98 mm width for the presentation box. Newly written care and ... <https://wellcomecollection.org/works/uecdq67u>
- **[gpt_mahogany_travel_case]** Nineteenth-century mahogany travelling box (Nineteenth-century). lists 320 × 215 × 140 mm in its description. Fittings project beyond the case. Recessed pulls interpreted as folding campaign ... <https://www.sellingantiques.co.uk/659783/mahogany-brass-bound-box/>
- **[gpt_plain_wrap_receipt]** Receipt examples, Kaplan Collection (no date given). supply an earlier US 3 × 8 inch format. [Trade billhead ... <https://www.kaplancollection.org/subject/receipts/>
- **[gpt_private_catalogue]** Chicago trade catalogue, 1879 (1879). provides the 11 × 17 cm format only. The business, cover, illustrations, ordering terms, dates and prices are invented. The ... <https://www.loc.gov/item/unk82082031/>
- **[gpt_scarlet_case]** Lined case, circa 1860 (circa 1860). gives 255 × 215 × 80 mm closed with a narrow rear bay. [Victorian fitted case ... <https://www.sellingantiques.co.uk/1043332/small-antique-lined-jewellery-box-english-keepsake-case-victorian-circa-1860/>
- **[gpt_room_slate]** Two writing slate tablets used in Dayton, Nevada (auction lot 4451) (no date given). gives 7 x 9 inches a leaf <https://holabirdamericana.liveauctiongroup.com/Two-Writing-Slate-Tablets-used-in-Dayton-Nevada_i26108448>
- **[met_portrait]** Metropolitan Museum, Faces of a New Nation (Bulletin, summer 2003), plate 15 (18th to early 19th c.). a 1251 x 1003 mm canvas <https://resources.metmuseum.org/resources/metpublications/pdf/Faces_of_a_New_Nation_American_Portraits_of_the_18th_and_Early_19th_Centuries_The_Metropolitan_Museum_of_Art_Bulletin_v_61_no1_Summer_2003.pdf#page=26>
- **[gpt_boot_jack]** American cast bootjack (no date given). gives 12 × 4¾ × 3¼ inches <https://urbanremainschicago.com/products/uniquely-shaped-19th-century-american-antique-refinished-ornamental-cast-iron-victorian-era-portable-boot-jack-or-pull-with-fanciful-foliated-scrollwork>
- **[gpt_fur_boots]** Men’s boots, mid 19th century (19th century). gives 305 × 115 × 190 mm per boot <https://artsandculture.google.com/asset/german-boots/4gF5s06vWsti6A>
- **[gpt_repair_basket]** Late Victorian work basket (Victorian). gives 18 × 12 × 4½ in <https://www.monahanpapers.co/products/exceptional-late-19th-century-antique-victorian-hand-woven-wicker-basket>
- **[gpt_watch_lantern]** Rosenberg Library police lantern (no date given). records 8 inches tall, 4 inch base, 3 inch bullseye <https://rosenberg-library-museum.org/treasures/assortment-of-late-nineteenth-century-police-relics>
- **[gpt_butcher_block]** Late nineteenth-century butcher block (no date given). measures 755 mm high by 560 mm across with three chamfered legs <https://antiques-atlas.com/antique/19th_century_primitive_oak_butchers_block_table_a973/as129a973>
- **[gpt_meat_cleaver]** Cobb antique tool collection (no date given). records 490 × 180 × 30 mm. Date uncertain <https://scholarsjunction.msstate.edu/msugm-cobb-cobbtoolcoll/13/>
- **[gpt_hanging_mallard]** Cornell Lab mallard measurements (no date given). give 500–650 mm body length. A natural-history reference replaces furniture catalogues for this bird <https://www.allaboutbirds.org/guide/Mallard/id>
- **[gpt_work_apron]** Museum apron (no date given). supplies 921 mm length and 1232 mm breadth before gathering <https://www.metmuseum.org/art/collection/search/221336>
- **[gpt_mouse_hole]** National Trust 1332170 (no date given). records a 220 × 90 × 150 mm wooden trap <https://www.nationaltrustcollections.org.uk/object/1332170>
- **[gpt_folded_sheets]** Homespun linen (no date given). gives 69¼ × 89½ in. Folded footprint divides that by four and six <https://www.augusta-auction.com/list-of-past-auctions-by-date/auction?auction_file_id=145&id=121115792&view=lot>
- **[gpt_feather_duster]** 1875 trade price list, p. 103 (1875). includes eight-inch ostrich feathers <https://upload.wikimedia.org/wikipedia/commons/d/de/Van_Schaack%2C_Stevenson_%26_Reid._Prices_Current_%26_Illustrated_Catalogue_1875.pdf#page=107>
- **[gpt_laundry_soap]** Museum laundry soap (1870). gives 70 × 50 × 32 mm per cake. Broadly dated from 1870 to 1930 <https://collection.powerhouse.com.au/object/263871>
- **[gpt_patched_quilt]** 19th-century quilt (19th-century). records 228 × 266 cm stock. Model shows an adapted fold with the excess turned in for the narrower staff bed <https://www.metmuseum.org/art/collection/search/229936>
- **[gpt_tucked_savings]** Late Victorian purse (Victorian). gives 70 × 50 × 20 mm. [1877 trade dollar](https://americanhistory.si.edu/collections/object/nmah_1083406) gives 37.8 × 2.3 mm <https://www.iapello.com/en-us/products/antique-victorian-coin-purse-made-in-the-late-19th-century>
- **[gpt_escape_savings]** 1877 trade dollar (1877). gives 37.8 × 2.3 mm. New designs on the blanks <https://americanhistory.si.edu/collections/object/nmah_1083406>
- **[gpt_bread_basket]** American basket (no date given). gives 367 × 289 × 284 mm. Older silver in service <https://www.metmuseum.org/de/art/collection/search/364>
- **[gpt_cruet_pair]** American cruet (no date given). supplies 175 mm height <https://www.metmuseum.org/art/collection/search/2750>
- **[gpt_dinner_menus]** Boston hotel menu of 1865 (1865). gives a 300 × 105 mm format. Card in place of silk <https://rabelaisbooks.cdn.bibliopolis.com/images/upload/boston25-catalog-to-print.pdf#page=11>
- **[gpt_champagne_crate]** 19th-century champagne bottles (19th-century). give 295 × 92 mm. Custom packing calculation for two tiers of six at 95 mm pitch, 312 mm clear length and 14–16 mm boards <https://docmalikfern.com/wp-content/uploads/2020/05/bottles-19thc-wines-french-german-gallery.pdf#page=7>
- **[gpt_shipping_labels]** Late Victorian paper label (Victorian). provides the 149 × 102 mm size only <https://www.abebooks.com/art-prints/Original-Vintage-Luggage-Label-Raffles-Hotel/32220162109/bd>
- **[gpt_hotel_sign]** Victorian shop fascia (Victorian). measures 2030 × 180 mm <https://www.antiques-atlas.com/antique/victorian_brass_bakers_shop_sign_a1701/as623a1701>
- **[gpt_door_chain]** Detroit hardware catalogue, 1880, no. 66 (1880). lists a polished cast brass chain door fastening <https://www.scribd.com/document/389749558/1880-Chas-A-Sterlinger-Co-Detroit-US-pdf>
- **[gpt_torn_portiere]** Curtain panel, circa 1880 (circa 1880). measures 122 × 45 in before gathering <https://commons.wikimedia.org/wiki/File%3ACurtain_panel_MET_DP331484.jpg>
- **[gpt_cigar_box]** Museum cigar box (no date given). supplies a 233 × 124 × 60 mm case <https://collections.si.edu/search/results.htm?fq=object_type%3A%22Cigar+Boxes%22&q=%22Cigars%22>
- **[gpt_cigar_cutter]** Nineteenth-century brass cutter (no date given). gives a 49 × 17 mm pierced body format <https://collection.sciencemuseumgroup.org.uk/objects/co159156/cigar-cutter>
- **[gpt_rouged_coupes]** Victorian champagne glasses (Victorian). stand 135 mm <https://www.sellingantiques.co.uk/1047796/a-delightful-pair-of-victorian-cut-glass-champagne-coupes/>
- **[gpt_playing_cards]** Deck, 1865–70 (1865–70). supplies a 92 × 64 mm format <https://www.gardnermuseum.org/experience/collection/15244>
- **[gpt_crooked_faro]** Gaffed faro box (1865–70). measures 4 × 3 × 1⅝ inches. Fictional trim and telltale lip <https://www.icollector.com/Early-Will-Finck-San-Francisco-Gaffed-Faro-Dealing-Box_i8637631>
- **[gpt_sleeve_holdout]** Gambling collection, p. 52 (1865–70). includes an extended ten-inch holdout. Simplified theatrical sleeve interpretation. Mechanism and straps are illustrative <https://potterauctions.com/pdf/catalog_070web.pdf#page=52>
- **[gpt_under_table_revolver]** Museum pocket revolver (no date given). gives 193 mm length and 90 mm barrel <https://americanhistory.si.edu/collections/object/nmah_1065708>
- **[gpt_opera_glasses]** Smithsonian opera glasses, mid 19th century (19th century). give 114 × 35 × 46 mm and 24 mm objectives <https://collections.si.edu/search/detail/edanmdm%3Anmah_1456676?print=yes>
- **[gpt_brass_stereoscope]** US stereoscope (no date given). gives length 338 and width 150 mm <https://collection.sciencemuseumgroup.org.uk/objects/co152679/holmes-stereoscope-made-in-u-s-a>
- **[gpt_draped_corset]** 1876 corset (1876). gives centre front length of 318 mm <https://www.metmuseum.org/it/perspectives/questionable-standards>
- **[gpt_dressing_robe]** Man’s dressing robe (no date given). gives 46⅞ inches at centre back. Three 397 mm folds <https://collections.lacma.org/object/118571>
- **[gpt_drummers_catalogue]** 1880 trade catalogue (1880). gives 220 mm height. Width and dry goods text are invented <https://www.si.edu/object/illustrated-catalogue-and-price-list-clocks-manufactured-e-ingraham-co-bristol-conn-1880%3Asiris_sil_436799>
- **[gpt_railway_tickets]** Edmondson format (no date given). documents 2¼ × 1 7/32 × 1/32 in <https://tringhistory.tringlocalhistorymuseum.org.uk/Railway/c13_operational.htm>
- **[gpt_unpacked_shirt]** Man’s shirt, 1870–90 (1870–90). gives 920 × 810 mm. Folded twice across the width and once across the length <https://sammlung.wienmuseum.at/en/object/693520-herrenhemd/>
- **[gpt_agricultural_front]** Printing tables (no date given). give medium octavo at 9½ × 6 inches. Applied the 241 mm height to false volumes <https://upload.wikimedia.org/wikipedia/commons/0/04/Some_notes_on_books_and_printing_-_a_guide_for_authors%2C_publishers_%26_others_%28IA_somenotesonbooks00jacoiala%29.pdf#page=72>
- **[gpt_withheld_ticket]** Edmondson format (no date given). gives 57.5 × 30 mm. International size comparison <https://collection.powerhouse.com.au/object/346093>
