# The first house in town: the building plan (#2190)

Written by `tools/props/building_plan.py first_house` from `tools/props/building_plans/first_house.json` and `experiments/building_lab/house/specs/house_a.json`: edit the JSON and re-run, never this file. Its ChatGPT package: [`first_house-chatgpt.md`](first_house-chatgpt.md).

## The building

- **Keeper:** Horace Whitlow, cashier of the bank, and Cordelia, his wife (Sean, #2199; people.json: their home is `houses_s`)
- **Trade:** a home, lived in day and night. **He:** up at 6:30, breakfast 7, to the bank 8:30, home to dinner 12-1, home for good at 5, supper 6, bed at 10. **She:** the range lit at 6, her house till 10, the store till 11:30, dinner at noon, calls and the Ladies' Aid 2-4 (at home the first Tuesday: Hadley to tea), supper, bed at 10. **Monday** washing, **Tuesday** ironing, **Saturday** the spare room aired and baths by the range, **Sunday** church 10-12
- **Grade:** comfortable, not rich: sound carpentry, white lead paint, store fittings; the walnut is what they brought
- **Built / now:** 1880, the first house finished on the south row (the lot west of it is still going up) / 1882
- **Lot:** the second 50 ft of `houses_s` in config/valley.json: x 87.24-102.48, the south side of Main Street, across from the barber's; the house 15 ft back, 2.4 m from the lot's west line. The first 50 ft (x 72-87.24) keeps the street's plank stack, trestles and tent (valley_street.json): the next house, going up
- **Size:** 6.1 m wide by 12.19 m deep, two storeys and an attic; a one-storey kitchen lean-to behind; no cellar [reed1878] [breck_nrhp] [lake_nrhp]
- Layout A of three (experiments/building_lab/house/README.md): the gable to the street, a side hall. It is within inches of Reed's Design XI, 20 x 30 ft [reed1878].
- The strip's house types (sizes, plans, how the fronts vary, colours) are in the lab's README, so the next houses start from a type.
- Everything marked "on its way in" was made by ChatGPT for the hotel and is waiting for its import: it is not in this package.
- The kitchen has no sink or indoor pump: Reed puts one in his Design X; here the water comes by the pail, so people are seen at the pump.
- Not found in any source read, so not ordered: a kitchen dresser (the safe does its work), a bureau's height, a wood box and ash pail (the hod and a pail stand in), the size of a photograph's easel, a wash bench's size (the kit's plank bench).
- Carpet, paper and oilcloth are the material library's, not props: ingrain in the parlour and bedroom, oilcloth in the hall and kitchen, paper in the parlour and dining room only.

**Canon** (fixed): P27: everyone has a home. V2: homes stand south of Main Street toward the creek. Whose it is: the Whitlows' (Sean, 2026-12-22, #2199; CANON.md gets its line in the building step).

**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no fact): The Whitlows (people.json, #1434, names #1438): "a white frame house with a picket fence and a pump, the first of the south row"; "the sideboard stands on a block". Why them: it is the home the story can use. The Baron has bought the bank over Horace's head and wants a list of every note on ground that touches the creek; the list is in this house. Cordelia reads his letters at night. A cashier's house is a way into a bank: at Northampton in 1876 the robbers took the cashier in his own bedroom [moffett1897]. Next door (Sean, #2199): the long front is the Pratts', Jonas the wagonwright (49) and his daughter Addie (19), who works at the hotel and heard the girl behind the locked door. She wants "a house that doesn't smell of either boiled beef or hub grease". Edwin Lathrop, the bank's clerk, boards with them. The cottage is the Lusks'. Their cards change in the building step. The bank's second keys in his strongbox: a proposal for the bank missions, Sean's to keep or strike.

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| front_yard | yard | -2.4, -4.57, 12.84, 0 | 15.24 x 4.57 | fifteen feet of front garden behind the pickets: a plank path to the porch, a bed each side of it; the porch chair he never sits in |
| hall | ground | 0.1, 0.1, 2.25, 6.185 | 2.15 x 6.08 | the street door and the stair: hats, umbrellas and callers' cards; the entry lamp |
| parlour | ground | 2.35, 0.1, 6, 4.56 | 3.65 x 4.46 | the best room, kept for callers and the first Tuesday: Hadley's tea, the Ladies' Aid, the lamp in the window |
| dining | ground | 2.35, 4.66, 6, 9.04 | 3.65 x 4.38 | where they live: meals at seven, noon and six, his paper, her letters after |
| office | ground | 0.1, 6.285, 2.25, 9.04 | 2.15 x 2.75 | the little back room he calls the bank's: his desk, the letters from Denver, the list he hasn't sent |
| kitchen | ground | 1.82, 9.24, 6, 12.09 | 4.18 x 2.85 | the lean-to: the range, the table, the back door to the pump; washing on Mondays |
| pantry | ground | 0.1, 9.24, 1.72, 12.09 | 1.62 x 2.85 | flour, sugar, a ham; cold on its north side in winter, so the milk stands here |
| upper_hall | upper | 0.1, 0.1, 2.25, 7.4 | 2.15 x 7.30 | the landing round the stair's well; a chair at the window over the street door: she sees who comes to the hotel |
| front_chamber | upper | 2.35, 0.1, 6, 6.185 | 3.65 x 6.08 | their bedroom over the parlour, warmed by the parlour stove's pipe |
| back_chamber | upper | 2.35, 6.285, 6, 9.04 | 3.65 x 2.75 | the spare room, kept for the son who hasn't come: aired on Saturdays |
| sewing | upper | 0.1, 7.5, 2.25, 9.04 | 2.15 x 1.54 | the little room over his desk: her machine at the west window |
| back_yard | yard | -2.4, 12.19, 12.84, 33.53 | 15.24 x 21.34 | the pump, the woodpile, the wash bench and line, the garden, and the privy by the rear lane behind a 5 ft board fence |

**Use (the material layers' numbers, as saloon B's §3):**

| Room | traffic | smoking | damp | clean | Why |
| --- | --- | --- | --- | --- | --- |
| hall | 0.6 | 0.1 | 0.2 | 0.8 | every way in and up goes through it; mud stops at the mat |
| parlour | 0.2 | 0.05 | 0.0 | 0.95 | callers only; coal dust round the stove |
| dining | 0.6 | 0.15 | 0.1 | 0.8 | three meals a day and every evening |
| office | 0.2 | 0.2 | 0.0 | 0.7 | he dusts it himself; one cigar |
| kitchen | 0.8 | 0.7 | 0.5 | 0.6 | the range smokes in a west wind; Monday's steam |
| pantry | 0.4 | 0.1 | 0.2 | 0.7 | flour |
| upper_hall | 0.4 | 0.0 | 0.0 | 0.85 | up at ten, down at half past six |
| front_chamber | 0.3 | 0.0 | 0.1 | 0.9 | made by eight |
| back_chamber | 0.05 | 0.0 | 0.0 | 0.95 | nobody has slept in it |
| sewing | 0.3 | 0.0 | 0.0 | 0.6 | threads and chalk |

## The set list, room by room

Sizes in cm (width x depth x height). Place: building metres (x, z) from the front-left corner, z into the building; facing in degrees as the specs' (0 = its front to +z). Kit: what exists in `assets/props/kit/` (PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.

### front_yard

fifteen feet of front garden behind the pickets: a plank path to the porch, a bed each side of it; the porch chair he never sits in

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pickets | the front fence, 3 1/2 ft, painted as the house, its gate on the path | ? | the kit's | the kit's (the building's wear layers age it) | 1 | along the lot's front, 15 ft before the house | the game's part (`SpecBuilding yard_front (the picket fence)`) | as the part does | [varn1883] [aspen_nrhp] |
| path | a plank path from the gate to the porch: the town's mud stops here | ? | the kit's | the kit's (the building's wear layers age it) | 1 | gate to porch steps | the game's part (`Boardwalk (planks)`) | as the part does | [lake_nrhp] |
| porch_chair | a chair on the porch, where she shells peas and sees who calls next door | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the porch, west of the parlour window, facing the street | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| scraper | boots cleaned before the door: she looks at them | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | beside the porch steps | made, on its way in with #2178 (or its follow-up) (`boot_scraper`) | solid (one rigid piece) |  |
| mat | the mat at the street door | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | before the street door | made, on its way in with #2178 (or its follow-up) (`entrance_mat`) | solid (one rigid piece) |  |

### hall

the street door and the stair: hats, umbrellas and callers' cards; the entry lamp

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| stand | his hat, her gloves, the umbrella; the glass she looks in before she opens the door | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.35, 3.2), facing 90 | made, on its way in with #2178 (`hall_stand`) | solid (one rigid piece) |  |
| cards | callers' cards on the stand | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the hall stand's shelf | made, on its way in with #2178 (or its follow-up) (`calling_case`) | solid (one rigid piece) |  |
| hall_clock | he sets his watch by it at half past eight and again at noon | 50 x 18 x 103 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.13, 4.6), facing 90: on the west wall at 1.7 m | in the kit (`wall_clock`, kit only; hotel, saloon_b) | 16 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chamberstick | the candle by the stair: lit from the hall lamp at ten and carried up | 14 x 14 x 14 | tin, a ring handle, a stub of tallow candle in its socket; bright once, now dull | wax run down the pan and scraped off, the tin dented at the rim, soot at the socket | 1 | (0.4, 3.2): on the hall stand | **new** (`chamberstick`) | a loose rigid prop (LooseProp); the candle its own piece | [hf_chamberstick] [awh1869] |

- *chamberstick:* The issue asks for a candle upstairs. American Woman's Home gives a small hand lamp for carrying about; a lit candle is attested in Colorado (I. L. Bird, 1873). The candle stays: it is the light seen climbing past the hall window.

### parlour

the best room, kept for callers and the first Tuesday: Hadley's tea, the Ladies' Aid, the lamp in the window

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| stove | the parlour's one fire: a coal base burner that stays in all night, red through its mica doors | 56 x 56 x 110 | cast iron, nickel-plated rails and foot ring, mica in the doors; stove black, the nickel polished | two winters: the black burnt grey round the fire pot, the nickel worn yellow where a foot rests, one mica pane cracked and smoked brown | 1 | (3.75, 3.55), facing 180 | **new** (`parlour_base_burner`) | solid iron (tipped and thrown, dented, not cracked); the mica panes break | [elterich1890] |
| sofa | callers sit here, straight-backed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (5.6, 3.3), facing 270 | made, on its way in with #2178 (`parlour_sofa`) | solid (one rigid piece) |  |
| armchair | his chair on the evenings he is asked in | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.9, 1), facing 300 | made, on its way in with #2178 (`parlour_armchair`) | solid (one rigid piece) |  |
| table | the table in the window: the lamp stands on it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.2, 0.75), facing 0 | made, on its way in with #2178 (`centre_table_marble`) | solid (one rigid piece) |  |
| window_lamp | the lamp in the window, lit at dusk and seen from Main Street; he reads the Denver letters by it, turned low | 28 x 19 x 53 | brass, an opal glass shade, a clear chimney; polished brass | handled daily: the brass bright at the key and the ring, dull behind; a chip in the shade's lower rim | 1 | (4.2, 0.75): on the marble table in the front window | **new** (`student_lamp`) | brass solid; the shade and chimney GlassProps (chip, crack, shatter) | [kleemann] [awh1869] |
| lace | Nottingham lace at the parlour windows: she sees out, the street sees a shape | 102 x 8 x 213 | white cotton lace on a turned wooden pole with rings; washed and starched | clean, yellowing at the hems, a darn low on one leaf | 2 | a pair at each parlour window | **new** (`lace_curtains`) | cloth: hangs, tears and burns; the pole falls when its brackets go | [ward1878] [oneill1890] |
| whatnot | her Utica things in a corner: shells, a bronze, the son's photograph | 66 x 37 x 155 | black walnut, turned posts, five shelves; oiled and varnished | polished weekly: bright fronts, dust in the turnings; one finial glued | 1 | (5.75, 0.35), facing 270 | **new** (`whatnot`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [hf_whatnot] |
| photo | their son at Albany, on the what-not where a caller must see it | 11 x 8 x 17 | a card mount on a small brass wire easel; a buff card with a gilt edge | one corner bent; faded brown | 1 | on the what-not's third shelf | **new** (`cabinet_photograph`) | a loose rigid prop (LooseProp) | [cabinet] |
| rug | the hearth rug, hooked at Utica | 142 x 94 x 2 | wool rags hooked through burlap; dyed dull red, indigo and buff | trodden flat before the stove, two spark burns, the burlap showing at one edge | 1 | (3.75, 2.75), facing 0 | **new** (`hooked_rug`) | cloth: lies flat, burns | [hf_rug] |
| mantel_things | a figure on the what-not she tells callers about | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the what-not's top shelf | made, on its way in with #2178 (`porcelain_group`) | solid (one rigid piece) |  |
| scuttle | coal for the parlour stove | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (3.15, 4.2), facing 150 | made, on its way in with #2178 (`coal_scuttle`) | solid (one rigid piece) |  |
| picture | a lithograph of the Mohawk valley | 100 x 5 x 70 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.95, 2.9), facing 270: over the sofa at 1.6 m | in the kit (`framed_painting`, in_game; hotel) | 5 members, sign (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### dining

where they live: meals at seven, noon and six, his paper, her letters after

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sideboard | the walnut sideboard that came by wagon from Pueblo and lost a foot: it stands on a block, and nobody may mend it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (2.68, 7.9), facing 90: against the hall wall; its front near foot missing, a pine block under it | made, on its way in with #2178 (`sideboard`) | solid (one rigid piece) |  |
| table | the dining table; the good one (dining_table_6) would fill the room | 140 x 80 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.2, 6.6), facing 0 | in the kit (`table`, kit only; doctor, harlan_cabin, line_shack, railroad_saloon, saloon_b, store, undertaker) | 5 members, dark_trim (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chairs | two in use, two against the wall | the kit's | the kit's | the kit's (the building's wear layers age it) | 4 | (4.2, 7.4), facing 180: two at the table, two along the east wall | made, on its way in with #2178 (`dining_chair`) | solid (one rigid piece) |  |
| plates | dinner on the table at noon for him | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the table | made, on its way in with #2178 (`covered_dish`) | solid (one rigid piece) |  |
| mantel_clock | strikes the hour: the house runs by it | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the sideboard | made, on its way in with #2178 (`mantel_clock`) | solid (one rigid piece) |  |
| rocker | her chair at the east window, by the light: mending, and his letters | 56 x 80 x 102 | maple, a carpet seat and back; stained dark as walnut | arms worn pale at the ends, the runners flattened, the carpet thin at the front edge | 1 | (5.4, 5.6), facing 290 | **new** (`rocking_chair`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [dexter1889] |
| work_basket | her mending by the rocker | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the floor by the rocker | made, on its way in with #2178 (`sewing_case`) | solid (one rigid piece) |  |
| gazette | the paper, folded to the notices | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the table | made, on its way in with #2178 (or its follow-up) (`salt_creek_gazette`) | solid (one rigid piece) |  |
| drapes_d | plain curtains at the east window | 113 x 5 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | at the east window | in the kit (`drapes_tied_narrow`, in_game; undertaker) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### office

the little back room he calls the bank's: his desk, the letters from Denver, the list he hasn't sent

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| desk | his desk under the window: everything on it square to its edge | 122 x 68 x 85 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.5, 7.7), facing 90 | in the kit (`owner_desk`, kit only; barber, saloon_b, store) | 13 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| desk_chair | his chair | 41 x 41 x 89 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.2, 7.7), facing 270 | in the kit (`bentwood_chair`, kit only; doctor) | 7 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ink | the ink | 10 x 20 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`ink_set`, kit only; store) | 1 members, glass (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ledger | his own book of the notes falling due | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk, square to its edge | made, on its way in with #2178 (or its follow-up) (`account_book`) | solid (one rigid piece) |  |
| letters | the letters from the Denver partners: she reads them when he is asleep | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the desk's left drawer, tied | made, on its way in with #2178 (or its follow-up) (`correspondence`) | solid (one rigid piece) |  |
| strongbox | his papers and the bank's second set of keys (PROPOSED: Sean's, #1438) | 61 x 39 x 33 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.45, 6.6): on the floor behind the door | in the kit (`strongbox`, in_game; saloon_b) | 10 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| books | banking law and Emerson | 54 x 18 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the shelf over the desk | in the kit (`book_row_a`, kit only; doctor) | 9 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| shelf | a shelf of books and boxes | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.1, 8.4), facing 270 | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| desk_lamp | lit when he can't sleep: a light at the west window after midnight | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the desk | in the kit (`oil_lamp`, in_game; harlan_cabin, line_shack, saloon_b, store) | as its kit file says (shatters) |  |

### kitchen

the lean-to: the range, the table, the back door to the pump; washing on Mondays

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| range | coal and wood: breakfast lit at six; it smokes when the wind is in the west | 116 x 96 x 254 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.7, 9.75), facing 0 | in the kit (`cookstove`, kit only; harlan_cabin, saloon_b, undertaker) | 12 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| safe | the safe: bread, butter and the joint behind pierced tin | 104 x 41 x 156 | poplar, eight pierced tin panels in two doors, a drawer over them; painted dull green | the paint worn to the wood round the knobs and the drawer's edge, the tin dull and rusted at two corners, the feet dark from mopping | 1 | (2.05, 11.5), facing 90 | **new** (`kitchen_safe`) | solid (one rigid piece) | [fritter1885] [piesafe] |
| table_k | the work table under the back window | 140 x 80 x 76 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (3.4, 11.55), facing 0 | in the kit (`table`, kit only; doctor, harlan_cabin, line_shack, railroad_saloon, saloon_b, store, undertaker) | 5 members, dark_trim (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair_k | she sits to peel; the iceman's chair | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.3, 11.1), facing 200 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| kettle | always on | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the range | in the kit (`tea_kettle`, kit only; barber, store, undertaker) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| coffee | his coffee at seven | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the range | in the kit (`coffeepot`, kit only; line_shack, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| skillet | eggs | 46 x 26 x 6 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the range | in the kit (`skillet`, in_game; line_shack) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| mill | ground each morning: heard next door | 32 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the work table | in the kit (`coffee_mill`, kit only; line_shack, store) | 3 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| pails | water in from the pump, two a morning | 28 x 28 x 26 (kit) | the kit's | the kit's (the building's wear layers age it) | 2 | (5.75, 10.4): on the floor by the back door | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| basin_k | the wash-up; no sink: the water comes in by the pail | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the work table | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| broom_k | behind the back door | 32 x 40 x 144 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.85, 11.9) | in the kit (`broom`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| towel | on its nail by the basin | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the back wall at 1.3 m | in the kit (`hand_towel`, kit only; barber, doctor) | as its kit file says (members) |  |
| horse | Monday's washing round the range when it's wet out | 122 x 60 x 122 | ash bars pegged through uprights, three leaves on tape hinges; bare wood | grey and raised-grained with wet, one bar replaced in pine | 1 | (2.6, 10.4), facing 20 | **new** (`clothes_horse`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [ans1883] |
| irons | two, one heating while one works | the kit's | the kit's | the kit's (the building's wear layers age it) | 2 | on the range's back | made, on its way in with #2178 (or its follow-up) (`flat_iron`) | solid (one rigid piece) |  |
| hod | coal in from the shed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.6, 9.6) | made, on its way in with #2178 (or its follow-up) (`coal_hod`) | solid (one rigid piece) |  |
| jars | what the garden gave last year | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the safe's top | made, on its way in with #2178 (or its follow-up) (`preserving_jars`) | solid (one rigid piece) |  |

### pantry

flour, sugar, a ham; cold on its north side in winter, so the milk stands here

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| p_shelves | the stores | 38 x 200 x 190 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.35, 10.2), facing 90 | in the kit (`shelves`, kit only; harlan_cabin, line_shack) | 6 members, floor (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| flour | a barrel lasts them the winter | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.45, 11.6) | in the kit (`flour_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| sugar | kept shut against ants | 43 x 47 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.05, 11.7) | in the kit (`sugar_barrel`, kit only; store) | 5 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ham | from the butcher's wife, who sits on her committee | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on a hook in the roof | in the kit (`hung_ham`, kit only; store) | as its kit file says (shatters) |  |
| tins | tinned peaches and oysters from the store | 30 x 16 x 22 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the shelves | in the kit (`tin_row_half`, kit only; store) | 1 members, paper (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| scales_k | she weighs what the store weighed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the shelves | made, on its way in with #2178 (or its follow-up) (`kitchen_scales`) | solid (one rigid piece) |  |

### upper_hall

the landing round the stair's well; a chair at the window over the street door: she sees who comes to the hotel

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| landing_chair | at the window over the door | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (0.7, 0.6), facing 180 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| linen | the washing till Monday | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (0.4, 6.4) | made, on its way in with #2178 (or its follow-up) (`laundry_hamper`) | solid (one rigid piece) |  |

### front_chamber

their bedroom over the parlour, warmed by the parlour stove's pipe

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bed | their bed, its head to the east wall between the windows | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (4.95, 3.6), facing 270 | made, on its way in with #2178 (`cottage_bedstead`) | solid (one rigid piece) |  |
| bed_clothes | made by eight | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the bed | made, on its way in with #2178 (`bed_linen`) | solid (one rigid piece) |  |
| quilt | her mother's | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | over the bed's foot | made, on its way in with #2178 (or its follow-up) (`patched_quilt`) | solid (one rigid piece) |  |
| bedside | his side: the watch, the spectacles | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (5.75, 4.65), facing 270 | made, on its way in with #2178 (`bedside_cabinet`) | solid (one rigid piece) |  |
| bed_lamp | turned down at ten; she carries it down when she goes to read his letters | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the bedside cabinet | made, on its way in with #2178 (`hotel_bedside_lamp`) | solid (one rigid piece) |  |
| wardrobe | the brown silk, his black frock coat | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (3.4, 0.45), facing 0 | made, on its way in with #2178 (`wardrobe`) | solid (one rigid piece) |  |
| washstand | cold water at seven | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.65, 2.3), facing 90 | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| ewer | basin and jug | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the washstand | made, on its way in with #2178 (`wash_set`) | solid (one rigid piece) |  |
| pot | under the bed | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | under the bed | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |
| bedroom_curtains | at the front window: drawn at ten, and the street knows they have gone to bed | 113 x 5 x 5 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | at the front window | in the kit (`drapes_tied_narrow`, in_game; undertaker) | 1 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### back_chamber

the spare room, kept for the son who hasn't come: aired on Saturdays

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| spare_bed | his bed, made up | 84 x 191 x 105 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (5.3, 7.3), facing 180 | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| spare_wash | clean and dry | 82 x 42 x 90 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (2.7, 7.7), facing 90: against the hall wall past the door | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| spare_trunk | the trunk that came from Utica: his boy's things in it | 86 x 50 x 60 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (4.9, 8.7), facing 180 | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| spare_blankets | at the bed's foot | 48 x 37 x 32 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the bed | in the kit (`folded_blankets`, kit only; doctor, store) | 3 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

### sewing

the little room over his desk: her machine at the west window

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| machine | she makes her own dresses and says the brown silk came from Utica | 79 x 48 x 91 | an iron treadle stand, a walnut table with two drawers at the left, the black iron head on it; japanned black with worn gilt lines; the table varnished | the treadle bright from feet, the gilt gone where the cloth runs, varnish ringed by an oil can | 1 | (0.5, 8.15), facing 90 | **new** (`treadle_sewing_machine`) | the table and drawers crack along their grain (WoodFracture); the iron tips and is thrown, doesn't crack | [singer1873] |
| sew_chair | before the machine | 44 x 44 x 92 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (1.25, 8.15), facing 270 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| cloth | a bolt from the store | 11 x 8 x 30 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | on the machine's table end | in the kit (`bolt_calico`, kit only; store) | 2 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| hats | her Utica hats | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (1.9, 8.75) | made, on its way in with #2178 (`hat_case`) | solid (one rigid piece) |  |

### back_yard

the pump, the woodpile, the wash bench and line, the garden, and the privy by the rear lane behind a 5 ft board fence

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pump | every drop the house uses; its handle is heard along the row at six | 25 x 60 x 114 | cast iron on a plank platform bolt ring, a wrought handle, an iron spout; painted green | the paint gone from the handle's grip and the spout's lip, rust streaks down the barrel, a wire twisted round the pin | 1 | (8.6, 15), facing 0 | **new** (`yard_pump`) | solid iron (knocked over when its platform goes; doesn't crack) | [goulds1885] |
| pump_deck | the pump's plank platform over the well, 4 x 4 ft | ? | the kit's | the kit's (the building's wear layers age it) | 1 | under the pump | the game's part (`Boardwalk (planks)`) | as the part does | [varn1883] [aspen_nrhp] |
| barrel | rain off the lean-to's roof, for the garden and a fire | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | (6.5, 12.6): at the lean-to's east corner | in the kit (`water_barrel`, kit only; farmhouse, harlan_barn, saloon_b, undertaker) | as its kit file says (members) |  |
| tub | Monday | 57 x 57 x 29 | cedar staves, two iron hoops, two hand-holds in taller staves; bare inside, painted blue outside | grey and soft inside with soap, the paint flaking, a hoop rusted | 2 | (7.6, 13.2): on the wash bench by the back steps | **new** (`wash_tub`) | solid (one rigid piece) | [sears1897] [armiger1884] |
| bench | the wash bench | 130 x 26 x 44 (kit) | the kit's | the kit's (the building's wear layers age it) | 1 | (7.6, 13.2), facing 0 | in the kit (`plank_bench`, in_game; line_shack) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| board | in the tub | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | in the first tub | made, on its way in with #2178 (or its follow-up) (`washboard`) | solid (one rigid piece) |  |
| wringer | clamped on the second tub | the kit's | the kit's | the kit's (the building's wear layers age it) | 1 | on the second tub's rim | made, on its way in with #2178 (or its follow-up) (`clothes_wringer`) | solid (one rigid piece) |  |
| line | the line, 50 ft of it: sheets on a Monday hide half the yard | ? | the kit's | the kit's (the building's wear layers age it) | 1 | from the lean-to's corner post to a post by the garden | the game's part (`Rope (a clothes line between two posts)`) | as the part does | [varn1883] [aspen_nrhp] |
| woodpile | stove wood, split | ? | the kit's | the kit's (the building's wear layers age it) | 1 | along the west board fence behind the lean-to | the game's part (`Homestead woodpile`) | as the part does | [varn1883] [aspen_nrhp] |
| block | the block and the axe; he is bad at it | ? | the kit's | the kit's (the building's wear layers age it) | 1 | by the woodpile | the game's part (`Homestead chopping block`) | as the part does | [varn1883] [aspen_nrhp] |
| hoe | her garden's hoe | 15 x 14 x 150 | a 6 in forged blade on an ash handle; bare | the blade bright at its edge and brown above, the handle grey and polished where hands go | 1 | leaning on the privy side of the board fence | **new** (`garden_hoe`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [frothingham1872] |
| rake | and the rake, teeth up where someone will step on it | 36 x 10 x 155 | a steel head of 12 teeth on an ash handle; bare | two teeth bent, the handle weathered | 1 | by the hoe | **new** (`garden_rake`) | members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts | [foster1883] |
| can | carried from the barrel to the beds each evening | 45 x 22 x 30 | tin, a brass rose on the spout; once painted green | dented, rust at the seams, the paint mostly gone | 1 | (7.2, 16.6) | **new** (`watering_pot`) | a loose rigid prop (LooseProp): holds water, leaks when holed | [armiger1884] [sears1897] |
| garden | potatoes, cabbages and turnips in rows, pole beans in hills 4 ft apart; what grows at this height | ? | the kit's | the kit's (the building's wear layers age it) | 1 | a bed 20 x 25 ft down the lot's east half | the game's part (`the ground's planting (art: Greenery)`) | as the part does | [clearcreek1880] [breck1878] |
| privy | the privy | ? | the kit's | the kit's (the building's wear layers age it) | 1 | by the rear fence, its door to the house | the game's part (`SpecBuilding outhouse`) | as the part does | [lake_nrhp] [leland1881] |
| coalshed | coal and tools: small, board and batten | ? | the kit's | the kit's (the building's wear layers age it) | 1 | against the rear fence by the lane gate | the game's part (`SpecBuilding shed`) | as the part does | [lake_nrhp] |
| back_fence | a tight board fence 5 ft high round the back yard, a gate on the rear lane: the way in that isn't seen from Main Street | ? | the kit's | the kit's (the building's wear layers age it) | 1 | the lot's sides and back | the game's part (`SpecBuilding side_fence`) | as the part does | [varn1883] [aspen_nrhp] |

**In all:** 41 things from the kit, 36 made already and on their way in, 18 new (16 new kit files: `cabinet_photograph`, `chamberstick`, `clothes_horse`, `garden_hoe`, `garden_rake`, `hooked_rug`, `kitchen_safe`, `lace_curtains`, `parlour_base_burner`, `rocking_chair`, `student_lamp`, `treadle_sewing_machine`, `wash_tub`, `watering_pot`, `whatnot`, `yard_pump`), 10 of the game's parts.

## The light, room by room (what the plan gives the shared rig)

| Room | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |
| --- | --- | --- |
| front_yard | none | none |
| hall | none | reflector_lamp hall 1.3, h 1.7, 0.9/5 m, 17-22 h |
| parlour | front 4.2, 0.91 x 1.68, sill 0.6; east 2.3, 0.81 x 1.52, sill 0.75 | none |
| dining | east 6.9, 0.81 x 1.52, sill 0.75 | hanging_lamp_shaded ceiling 0, h 1.75, 1.3/5.5 m, shadows, 17-22 h |
| office | west 7.7, 0.76 x 1.42, sill 0.85 | oil_lamp on the desk 7.7, h 0.85, 0.8/3.5 m, 20-22 h |
| kitchen | lean_back 3.4, 0.81 x 1.12, sill 0.85; lean_east 1.6, 0.76 x 1.12, sill 0.85 | reflector_lamp pantry 0.7, h 1.7, 0.9/5 m, 5-8 h; reflector_lamp lean_back 4.4, h 1.7, 0.9/5 m, 17-20 h |
| pantry | lean_west 1.7, 0.5 x 0.71, sill 1.25 | none |
| upper_hall | front 0.75, 0.71 x 1.35, sill 0.7; west 3.2, 0.71 x 1.22, sill 0.8 | none |
| front_chamber | front 4.2, 0.81 x 1.35, sill 0.7; east 2.3, 0.81 x 1.35, sill 0.7 | none |
| back_chamber | back 4.9, 0.76 x 1.22, sill 0.85; east 7.5, 0.81 x 1.35, sill 0.7 | none |
| sewing | west 8.1, 0.71 x 1.22, sill 0.8 | none |
| back_yard | none | none |

### Every light and who keeps it

**By day** the sun is over Main Street at noon (it stands to the north in the valley), so the street front, the parlour and the bedroom over it take the noon sun; the east windows (parlour, dining room, bedroom, kitchen) have the morning; the west ones (his desk, the sewing room, the landing) have the evening, down Main Street's length. The kitchen's back window is in shade all day: the range's open door and the yard's bounce are its warm and its cold.

**At night**, by the clock (she lights them, he winds the clock): 5-8 the kitchen lamp, the first light on the row; dusk: the entry lamp in the hall, the student lamp in the parlour window, the shaded lamp over the dining table; 8: the kitchen goes dark; 8-10 the lamp on his desk; 10: the parlour lamp down, the candle up the stair past the landing's window, the bedroom window lit for ten minutes behind its curtain, then dark. The parlour stove stays in all night: red through its mica, the only light in the house from ten to five.

**Lamps that are props, not on a wall:** the student lamp (new), the stove's mica (new), the desk lamp, the bedside lamp and the chamberstick carry their own light; until each is in the kit its place is lit by the lab's wall lamp or an `oil_lamp`.

**Not lit:** the pantry, the sewing room, the spare room, the attic and the yard. She takes a lamp when she goes. No lamp burns in an empty room but the entry lamp and the one in the window, and those have a reason.

### The rig's rules here

**Shadows:** one shadowed lamp, the dining table's. The parlour's window lamp casts none until the street front's render cost is measured with it: it is seen from Main Street. Never two shadowed in one view (the barber plan's audit, rule 5).

**Smoke and dust:** haze in the kitchen when the range smokes; the parlour's air is clean; steam on Mondays.

**Nothing electric, nothing cold inside** but moonlight and the blue of dusk at the panes (#2132).

### Key shots (two or three a room that matters)

**The street, dusk:** across Main Street from the barber's walk: the pickets black against the white front, one warm window, the lace's pattern in it, her shape behind.

**The parlour, night:** from the hall door, the stove's red mica low on the right, the window lamp turned down behind the marble table, the callers' sofa between them in the dark. **By day:** noon sun through lace on the rug.

**The dining room, supper:** two at the table under one shaded lamp, the walls gone; the sideboard's block just inside the light. **After midnight:** the same table, one hand lamp, her with the letters.

**His desk, late:** from the yard through the west window: a man squaring a sheet of paper to the edge of a desk.

**The stair, ten o'clock:** from the front door looking up: the candle going round the well, the balusters' shadows swinging along the wall.

## Quirks: small faults and habits (#2048; Sean picked all six, 2026-12-22, #2199)

Each is systemic (a thing in the world with a rule, never a one-off script), proposed from the building's age, grade and keeper. Any line in one is said through `Speech.say` with its `needs` and its tier (#2056); none is written into the town's lines until Sean picks it.

1. **The kitchen door that sticks** (kitchen). The back door swells after rain: it takes a shoulder, then comes open with a bark.
   - *Who it bothers:* Cordelia with a pail in each hand; anyone who tries to leave quietly
   - *When someone meets it:* wet weather sets it stuck: it opens slower and is heard two rooms off (a sound the senses hear); dry for two days, it is quiet again; a kick frees it
   - *Lines:* "Shoulder, Mr. Whitlow. It knows you."
   - *Fixed?* if someone planes its edge (a repair job); she has asked him twice
2. **The range that smokes** (kitchen). The kitchen flue is under the gable's lee: when the wind is in the west the range smokes the room.
   - *Who it bothers:* whoever cooks; she props the back door open
   - *When someone meets it:* west wind and a lit range: haze in the kitchen, the back door stood open, its lamp dim through it: a way in, and a sign from the lane that someone is up
   - *Lines:* "It draws beautifully in an east wind. We have had two."
   - *Fixed?* two more feet of chimney: a mason's day (a repair job)
3. **The sideboard on its block** (dining). The walnut sideboard lost a front foot on the wagon from Pueblo and stands on a block of pine. She will not have it mended by anyone out here.
   - *Who it bothers:* Cordelia; every caller who looks at it
   - *When someone meets it:* look at it while she is there and she says her line; kick the block out and it goes over, china and all; the block is hollow-sounding (a hiding place, if Sean wants one)
   - *Lines:* "At home there is a man who could match it."
   - *Fixed?* never by her leave; if Jonas Pratt turns a foot for it, she thanks him and is silent for a day
4. **The pump that wants priming** (back_yard). The pump loses its water overnight: the first to use it pours a dipper down it, and its handle squeals till it catches.
   - *Who it bothers:* the first up, at six; the row's sleepers
   - *When someone meets it:* work it dry and nothing comes: pour water in from the barrel and it catches; the squeal wakes light sleepers near and tells the street the Whitlows are up
   - *Lines:* "There goes Whitlow's rooster."
   - *Fixed?* a new leather for its plunger, from the store: quiet for a season
5. **The lamp in the window** (parlour). She keeps the parlour lamp lit in the front window till ten, company or none, because a house at Utica shows a lamp; at the stroke she turns it down herself.
   - *Who it bothers:* Cordelia; the street, which sets its watch by it
   - *When someone meets it:* dark before ten, or still lit at midnight: something is wrong, and a neighbour comes to the gate to see. Whoever holds the house has to think of the lamp
   - *Lines:* "Whitlow's lamp's still up."
   - *Fixed?* never: it is a habit; it stops if one of them dies
6. **The gate that won't latch** (front_yard). The picket gate's latch misses its catch by a finger: it swings and claps in any wind.
   - *Who it bothers:* Horace, who shuts it twice a day and squares it; whoever is awake across the street
   - *When someone meets it:* a windy night covers a footstep on the path; on a still night a clap means someone came through
   - *Lines:* "(shutting it a second time) There."
   - *Fixed?* one screw (a repair job): the quickest favour in town

## Sources

- **[reed1878]** S. B. Reed, House-Plans for Everybody (1878). Design XI (pp. 62-68): 20 x 30 ft, two storeys: hall, parlour, dining room, kitchen, four chambers; ceilings 9 ft 6 in and 8 ft 6 in; $1,600 at New York prices. Design X's kitchen: pantry, pump, sink, two windows, a yard door. Design V's kitchen wing lower than the house. Paint, p. 75. <https://archive.org/details/houseplansforev00reedgoog>
- **[breck_nrhp]** Breckenridge Historic District, National Register form (1980). Colorado mining-town houses of 1880-82, one and two storeys, clapboard, porches on turned posts; the Phillips House, 1880, two storeys, gable to the street. <https://npgallery.nps.gov/pdfhost/docs/NRHP/Text/80000927.pdf>
- **[lake_nrhp]** Lake City Historic District, National Register form (n.d.). houses of 1 and 1 1/2 storeys, gabled, 4/4 sash, brick chimney, front porches; outhouses, wood and coal sheds at the rear by the alley; most households had wells <https://npgallery.nps.gov/GetAsset/2f92436e-891b-46eb-b345-2ce3205bf93e>
- **[aspen_nrhp]** Historic Resources of Aspen, National Register form (n.d.). the miner's cottage, 2-5 rooms; front pickets 3-4 ft, alley fences 5-6 ft <https://npgallery.nps.gov/NRHP/GetAsset/NRHP/64000071_text>
- **[varn1883]** Our Homes and Their Adornments (1883). an ornamental front fence no more than 3 1/2 ft high, the back yard a tight board fence of 5 ft (pp. 208-210) <https://archive.org/details/ourhomestheirado00varn>
- **[awh1869]** C. E. Beecher and H. B. Stowe, The American Woman's Home (1869). lamps (pp. 363-365): small hand lamps with handles for carrying about, a student lamp to read by, broad-bottomed metal lamps for the kitchen, the entry lamp filled every day, paper spills on the mantel <https://archive.org/details/cu31924032631412>
- **[leland1881]** E. H. Leland, Farm Homes, In-doors and Out-doors (1881). a shaded hanging lamp over the sitting-room table (pp. 58-59), one over the tea table (p. 71); the privy "made to stand afar off" (p. 30) <https://archive.org/details/farmhomesindoor00lelagoog>
- **[moffett1897]** C. Moffett, True Detective Stories from the Archives of the Pinkertons (1897). the Northampton bank, 25 January 1876: masked men with false keys took the cashier, John Whittelsey, in his own house at midnight, bound seven people and had the vault's numbers from him towards four (pp. 3-9) <https://archive.org/details/truedetectivesto00moffrich>
- **[elterich1890]** Elterich Art Tile Stoves (1890). self-feeding parlour stoves: No. 2 a square base burner 22 x 22 in, about 38 1/4 in high without its urn. Late: proportions <https://archive.org/details/eltericharttiles00elte>
- **[dexter1889]** H. C. Dexter, Catalogue of Fancy Chairs and Rockers (1889). the large rocker: back posts 40 in, seat 19 in wide, back 29 in above it; seats in carpet or double cane. Late: proportions <https://archive.org/details/catalogueoffancy00hcde>
- **[singer1873]** Singer New Family sewing machine, Smithsonian National Museum of American History (1873). wooden table, two drawers at the left, iron treadle stand: 36 x 31 x 19 in (read from a search extract; the record's own page was not opened) <https://www.si.edu/object/nmah_645504>
- **[kleemann]** Kleemann student lamp, Historic New England (c. 1870). a brass student lamp 21 in high (read from a search extract) <https://www.historicnewengland.org/explore/collections-access/gusn/40179>
- **[hf_chamberstick]** Tin chamber candlestick, The Henry Ford (1860-1900). 5 1/2 in high, 5 1/2 in across (read from a search extract) <https://www.thehenryford.org/collections/explore/artifact/181327>
- **[ward1878]** Montgomery Ward & Co., Catalogue No. 21 (1878). Nottingham lace curtains by the pair, a pair to a window; window holland 36 in wide in green, blue, buff or white <https://archive.org/details/ward1878>
- **[oneill1890]** H. O'Neill & Co., Fall and Winter 1889-90 (1890). Nottingham lace curtains 3, 3 1/2 and 4 yards long, white or ecru. Late: proportions <https://archive.org/details/fallwinter18909100hone>
- **[fritter1885]** J. A. Fritter, Illustrated Catalogue of furniture, Baltimore (1885). poplar high safes with 8 or 10 tin or wire panels, with a drawer; plain poplar bedsteads <https://archive.org/details/illustratedcatal00jafr>
- **[piesafe]** Pie safe, Iowa State University Museums (1890s). pine, 61 1/4 x 40 3/4 x 16 in (read from a search extract) <https://emuseum.its.iastate.edu/objects/3619/pie-safe>
- **[hf_whatnot]** Walnut what-not, The Henry Ford (1860-80). 61 in high, 26 wide, 14 1/2 deep (read from a search extract) <https://www.thehenryford.org/collections/explore/artifact/108571>
- **[goulds1885]** Goulds Manufacturing Co., Catalogue (1885). iron anti-freezing well pumps, 43, 45 or 48 in from base to the top of the lever (pp. 23-28) <https://archive.org/details/GouldsMfgCoCatalogue1885>
- **[sears1897]** Sears, Roebuck & Co., Catalogue No. 104 (1897). cedar wash tub No. 1, about 22 1/2 in across the top, 19 the bottom, 11 1/2 deep. Late: proportions <https://archive.org/details/sears-roebuck-catalog-104-spring-1897>
- **[ans1883]** Army and Navy Stores, General Catalogue (British) (1883). clothes horses of two or three leaves, 3 to 5 ft high <https://archive.org/details/ArmyandNavyStoresGeneralCatalogue1883>
- **[foster1883]** Thomas Foster & Sons, Wholesale Hardware (1883). steel garden rakes of 8 to 16 teeth <https://archive.org/details/ThomasFosterSonsWholesaleHardwareIllusCatalog1883>
- **[frothingham1872]** Frothingham & Workman, Hardware Catalogue (1872). garden hoes with 4, 5, 6 and 8 in blades <https://archive.org/details/cihm_38120>
- **[armiger1884]** Armiger, Kitchenware and House Furnishings (1884). tin watering pots, 1 to 6 quarts and up (p. 53); a folding wash bench <https://archive.org/details/armiger-kitchenware-1884>
- **[cabinet]** Cabinet card (n.d.). the cabinet photograph on its mount, 4 1/4 x 6 1/2 in (not a period source) <https://en.wikipedia.org/wiki/Cabinet_card>
- **[hf_rug]** Hooked rug, The Henry Ford (1870-90). 56 x 37 in (read from a search extract) <https://www.thehenryford.org/collections/explore/artifact/3643>
- **[clearcreek1880]** History of Clear Creek and Boulder Valleys, Colorado (1880). what was grown in the mountain valleys: potatoes, cabbages and other hardy vegetables (p. 268) <https://archive.org/details/historyofclearcr00olba>
- **[breck1878]** Joseph Breck & Sons, Catalogue of seeds (1878). pole beans in hills 4 ft apart, a pole in the middle of each <https://archive.org/details/josephbrecksonsc1878jose>
- **[people]** docs/story/people.json, the banker and his wife (2026-12). their house, days, habits and lines: PROPOSED (#1434, #1438) <docs/story/people.json>
