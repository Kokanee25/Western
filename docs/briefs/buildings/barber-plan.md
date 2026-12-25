# The barber's (Barber & Bathhouse, lot 13): the building plan (#2019)

Written by `tools/props/building_plan.py barber` from `tools/props/building_plans/barber.json` and `config/buildings/barber.json`: edit the JSON and re-run, never this file. Its ChatGPT package: [`barber-chatgpt.md`](barber-chatgpt.md).

## The building

- **Keeper:** the barber (people.json `barber`: Cassius Bell, 'Cash'; the name and sheet are proposed, #1438)
- **Trade:** barber shop and bathhouse: a shave ten cents, a bath twenty-five, hot water Saturdays from five; open 7 to 19 (config/day_one.json, people.json)
- **Grade:** common (as the store and the undertaker: sawn lumber, painted, kept clean; the cheapest catalogue fittings, No. 4 dressing cases, zinc-or-copper tubs in pine cases)
- **Built / now:** 1879 (people.json: 'came up in seventy-nine'; proposed) / 1882
- **Lot:** lot 13, `barber` in config/valley.json: x 88.4 to 104.8 (16.4 m of frontage), 16 m deep; the walk at 1.0 m on posts with a rail, awning 2.8 m
- **Size:** 6.1 m wide by 12.19 m deep, one storey and a loft room over the shop (the doctor's pattern: `levels.upper` on the plates) [valley] [kochs1888] [kochs1893] [kochs1884]
- Why 20 ft by 40 ft: two chairs at about 5 ft of back-bar a chair [kochs1893] plus the mug case and washstand need about 7 m of side wall, so the shop is 7.32 m (24 ft) deep; a reclined chair, the barber behind it, an aisle and the waiting chairs need 5.9 m across, so 6.1 m (20 ft) wide; behind it two bath rooms 'eight feet square' each, the size a one-tub outfit is sold for [kochs1888], and a 2.1 m heater room behind them. 12.19 m leaves the lot's back 3.8 m for the yard (wood, privy).
- The lot is 16.4 m wide and the building 6.1 m: it stands against the doctor's alley (west), its side yard (10.3 m) east toward the undertaker's alley, as the doctor's side yard does. **Point for the building lane:** config/valley.json's `walk.why` puts 'the bathhouse's boiler under' the walk; this plan keeps the heater in the back room, where period outfits put it (a flue, coal and the tanks by the tubs) [kochs1884].
- No measured plan of a period shop was found (HABS, LOC); the sizes are from the fittings outward, said so above. The research notes: Kochs 1884/1888 read from archive.org's OCR text; fractions marked (OCR) there were not checked against the scans.

**Canon** (fixed): V3: the barber's is on Main Street's north side between the doctor's and the undertaker's (valley-plan §3, Sean's yes 2026-11-08). A8: with no doctor in town, Harlan wakes in the barber's chair (#1093). P13: if the doctor dies the barber patches people up until the new one comes (#1093). Day 1 (#1850, config/day_one.json, Sean): the monthly bath and shave, the town overheard from the other tub; the barber answers through the door; a bath and shave thirty-five cents.

**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no fact): His name, his freedman's story, his room over the shop, the locked desk of the eleven he lends to (people.json, Person OK pending #1438): the plan places his room and desk upstairs only as dressing that changes no fact; drop them if Sean changes him.

## The rooms

| Room | Level | Rect (x0, z0, x1, z1) m | Size m | Use |
| --- | --- | --- | --- | --- |
| walk | walk | 0, -2.44, 6.1, 0 | 6.10 x 2.44 | the walk in front: his pole at the street edge; folk stand here (`barber_walk`, config/valley_folk.json) |
| shop | ground | 0.1, 0.1, 6, 7.32 | 5.90 x 7.22 | the shop: two chairs facing their dressing cases on the west wall, the mug case and washstand beyond, the waiting chairs and bench on the east wall, the stove between; the street door east of the show window |
| bath_1 | ground | 0.1, 7.42, 2.54, 9.86 | 2.44 x 2.44 | the first bath room (on the alley): the tub along its back wall, a chair and pegs for clothes, a high window |
| bath_2 | ground | 2.64, 7.42, 5.08, 9.86 | 2.44 x 2.44 | the second bath room, inside: no window (a lamp by day; a transom over its door); the other tub the town talks from (Day 1) |
| passage | ground | 5.18, 7.42, 6, 9.86 | 0.82 x 2.44 | the passage from the shop to the heater room and the back door, the bath rooms' doors off it |
| heater_room | ground | 0.1, 9.96, 6, 12.09 | 5.90 x 2.13 | the heater and its hot tank against the bath rooms' wall (pipes through it to each tub's cock), the cold tank, coal, the towels drying; the back door |
| his_room | upper | 0.1, 0.1, 6, 7.32 | 5.90 x 7.22 | (proposed, people.json) his room over the shop: a cot, his washstand, his trunk, and the locked desk |

**Use (the material layers' numbers, as saloon B's §3):**

| Room | traffic | smoking | damp | clean | Why |
| --- | --- | --- | --- | --- | --- |
| shop | 0.7 | 0.5 | 0.3 | 0.8 | every chin on Main Street, men waiting and smoking; swept after every customer, the floor wet round the washstand |
| bath_1 | 0.3 | 0.1 | 0.9 | 0.6 | steam and splashing twice a week; scrubbed |
| bath_2 | 0.3 | 0.1 | 0.9 | 0.6 | as bath 1 |
| heater_room | 0.3 | 0.0 | 0.6 | 0.3 | coal, ash and wet towels |
| his_room | 0.1 | 0.2 | 0.1 | 0.9 | one careful man (proposed) |

## The set list, room by room

Sizes in cm (width x depth x height). Place: building metres (x, z) from the front-left corner, z into the building; facing in degrees as the specs' (0 = its front to +z). Kit: what exists in `assets/props/kit/` (PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.

### walk

the walk in front: his pole at the street edge; folk stand here (`barber_walk`, config/valley_folk.json)

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pole | the barber's pole: the trade's sign at the street edge, seen from up the street | 46 x 46 x 213 (kit) | turned pine pole 6 in (15 cm) across, on a box base 18 in square; a ball top; painted in spiral stripes (red and white), the base and ball painted; oil paint | three years of sun and dust: stripes chalky and faded on the south side, chipped at the base where wheels and boots hit it, the ball's paint crazed | 1 | (0.4, -2.1), facing 0 | in the kit (`barber_pole`, in_game; placed nowhere yet) | 3 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1884] [kochs1888] |

- *pole:* Kochs 1884 p. 52: the 6 in pole is 7 ft tall (8, 10, 12 in poles 8 ft); Kochs 1888: free-standing poles on an 18 in square box base. Colours: the stripes' colours aren't in the text read; red and white are the common pairing, ChatGPT to cite a period picture.

### shop

the shop: two chairs facing their dressing cases on the west wall, the mug case and washstand beyond, the waiting chairs and bench on the east wall, the stove between; the street door east of the show window

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| chairs | the customer's chair: shaved, cut, leeched and (A8) Harlan laid in it to wake | 65 x 91 x 101 (kit) | black walnut frame; seat, back and arms in crimson mohair plush; a sliding head-rest; the footstool platform covered in sheet brass with brass nails; oiled walnut gone dark, plush | three years of daily use: the plush rubbed bald on the arms' fronts and the seat's edge, the brass footstool worn bright on top and dull below, a dark ring of hair oil on the head-rest | 1 | (1.35, 1.8), facing 270 | in the kit (`barber_chair`, in_game; barber) | members: the walnut frame cracks along its grain (WoodFracture), the plush parts are cloth on their boards, the brass footstool dents; a man thrown into it tips it only if it isn't bolted (period chairs stood free) | [kochs1884] [kit_chair] |
| chair_2 | the second chair | 65 x 91 x 101 (kit) | black walnut frame; seat, back and arms in crimson mohair plush; a sliding head-rest; the footstool platform covered in sheet brass with brass nails; oiled walnut gone dark, plush | less used than the first: plush worn on the arms only | 1 | (1.35, 3.95), facing 270 | in the kit (`barber_chair`, in_game; barber) | 19 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1884] [kit_chair] |
| cases | the back-bar behind each chair: his tools, bottles and the till on the marble, his mirror for the customer | 123 x 38 x 217 (kit) | walnut carcass with drawers and doors below, three Italian marble slabs, a mirror 18 x 40 in (46 x 102 cm) in a walnut frame, a moulded cornice; varnished walnut; white marble, honed | the marble ringed and stained by bottles and lather, chipped at the front corners; the varnish worn by hands at the drawer pulls; the mirror's silver a little foxed at its edges | 1 | (0.29, 1.8), facing 90 | in the kit (`dressing_case`, in_game; barber) | members: walnut along its grain; the marble slabs break across (as stone, solid until they do); the mirror a GlassProp (prop:mirror) that shatters | [kochs1884] |
| case_2 | the second chair's case | 123 x 38 x 217 (kit) | walnut carcass with drawers and doors below, three Italian marble slabs, a mirror 18 x 40 in (46 x 102 cm) in a walnut frame, a moulded cornice; varnished walnut; white marble, honed | as the first | 1 | (0.29, 3.95), facing 90 | in the kit (`dressing_case`, in_game; barber) | 46 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1884] |
| mug_case | the regulars' shaving mugs, one a man, each with his name in gold: a man's place in the town on the wall | 58 x 18 x 107 (kit) | a walnut strip case of 20 pigeon-holes 6 x 5 1/2 in (15 x 14 cm), hung on the wall; varnished walnut | dusty on top, the holes' edges worn pale where mugs slide in and out | 1 | (0.19, 5.4), facing 90 | in the kit (`mug_case`, in_game; barber) | 41 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1884] [kochs1888] |
| mugs | a regular's own mug, his name in gold opposite the handle | 10 x 10 x 9 | white china (ironstone), gilt lettering; a cake of soap inside; glazed china | crazed glaze, the gilt rubbed on the most used, a soap ring inside | 16 | in 16 of the mug case's 20 holes, and 2 on the first case's marble | in the kit (`shaving_mug`, in_game; barber) | GlassProp: china chips, cracks, shatters | [kochs1884] |
| razors | his razors, open and closed, on the cases' marble | 3 x 2 x 17 | a hollow-ground steel blade 6/8 in wide in a horn or bone scale; steel bright and oiled; horn | the scales scratched, the blade bright | 4 | two on each case's marble, one open | in the kit (`razor`, in_game; barber) | solid (steel blade and horn scales; the blade folds at its pivot) | [kochs1884] [ward1878] |
| strops | the strop hung from each chair, leather one side and canvas the other: his habit (people.json: strops while he listens) | 6 x 1 x 60 | a swing strop: Russia leather and canvas strips on a nickel or brass swivel and a leather handle; leather darkened and polished by use | the leather glassy and dark in the middle where the razor runs, curled at its edges | 2 | hung on each chair's back, on its hook | in the kit (`strop`, in_game; barber) | cloth (leather and canvas strips hang and swing) | [kochs1884] [ward1878] |
| hone | the hone for setting an edge | 21 x 5 x 3 | a green water hone 8 1/4 in long in a wooden box; stone, the box oiled | dished a little in the middle, the box stained dark with water and oil | 1 | on the first case's marble | in the kit (`hone`, in_game; barber) | solid (stone in a wooden box) | [kochs1884] |
| washstand | hot and cold water for the shave and the head-wash, with its own tank | 76 x 52 x 102 (kit) | one bowl: an Italian marble slab 1 1/4 in thick, countersunk 14 in (36 cm) basin, an 8 in splashback, a nickel cock; a walnut cabinet under it holding the water tank; varnished walnut; white marble; nickel | the marble stained grey round the basin and soap-ringed, the cabinet's lower panels water-marked, the cock's nickel worn to brass | 1 | (0.36, 6.6), facing 90 | in the kit (`barber_washstand`, in_game; barber) | members: walnut cracks along its grain; the marble breaks across; the basin a GlassProp; the tank holds water (`holds`) and leaks where holed | [kochs1884] [rogers1879] [work_stand] |
| waiting | the waiting chairs on the east wall (people.json: Peck sits in one all morning) | 44 x 44 x 92 (kit) | oak, spindle back | the kit's (the building's wear layers age it) | 3 | (5.6, 1.6), facing 90: three along the east wall at z 1.6, 2.3, 3.0, facing west into the shop | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| bench | more waiting on a Saturday | 183 x 36 x 86 (kit) | pine plank | the kit's (the building's wear layers age it) | 1 | (5.75, 5.3), facing 270 | in the kit (`wall_bench`, kit only; barber, railroad_saloon, saloon_b) | 10 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| stove | heats the shop, and a kettle on it for the first shave of a cold morning | 120 x 90 x 322 (kit) | cast iron | the kit's (the building's wear layers age it) | 1 | (4.2, 4.6), facing 0 | in the kit (`box_stove`, kit only; barber, church, line_shack, railroad_saloon, saloon_b, undertaker) | 16 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| kettle | hot water on the stove | the kit's | tinned iron | the kit's (the building's wear layers age it) | 1 | on the stove | in the kit (`tea_kettle`, kit only; barber, store, undertaker) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| spittoons | by each chair and the waiting chairs | the kit's | brass | the kit's (the building's wear layers age it) | 3 | (2.1, 1.3), (2.1, 3.45), (5.1, 3.4) | in the kit (`spittoon`, in_game; barber, railroad_saloon, saloon_b, store) | a loose rigid prop (LooseProp): knocked about, dented, not broken |  |
| towels | face towels on the cases and a hook by the washstand | the kit's | linen | the kit's (the building's wear layers age it) | 6 | folded on each case's marble (2), hung by the washstand (2) | in the kit (`hand_towel`, kit only; barber, doctor) | as its kit file says (members) |  |
| bottles | bay rum, hair oil and tonic on the cases: 'Bay Rum 5 cents extra' (Judge, 1884) | the kit's | aqua glass, paper label | the kit's (the building's wear layers age it) | 8 | four on each case's marble | in the kit (`medicine_bottle`, kit only; barber, doctor) | as its kit file says (shatters) |  |
| till | the day's dimes | 22 x 14 x 5 (kit) | wood box | the kit's (the building's wear layers age it) | 1 | in the first case's left drawer | in the kit (`till_cash`, kit only; store) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| prices | his prices: shave 10 cents, hair cut, bath 25 cents, hot water Saturdays | 66 x 50 x 162 (kit) | framed card | the kit's (the building's wear layers age it) | 1 | (5.95, 0.7), facing 270 | in the kit (`price_board`, in_game; undertaker) | 2 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| clock | the time, for the waiting men | 50 x 18 x 103 (kit) | walnut, brass works | the kit's (the building's wear layers age it) | 1 | on the back wall at x 3.0, 2.1 m up | in the kit (`wall_clock`, kit only; hotel, saloon_b) | 16 members, walnut (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | hats and coats while they're shaved | 98 x 20 x 115 (kit) | painted pine rail, iron pegs | the kit's (the building's wear layers age it) | 1 | east wall at z 6.4, 1.7 m up | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| broom | swept after every customer: hair on the floor | 32 x 40 x 144 (kit) | broom corn, ash handle | the kit's (the building's wear layers age it) | 1 | against the back wall by the passage door | in the kit (`broom`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |

- *chairs:* **Its size isn't printed** in any catalogue read (Kochs 1884, 1888, 1893, 1903; Westphal; later ones): materials, kinds and prices are Kochs 1884's ($25-55). The 66 x 90 x 120 cm and a 47 cm seat are the kit chair's seat height (assets/props/kit/chair.json) and an armchair's width with the footstool in front: ChatGPT must find a measured surviving 1880s walnut barber chair (a museum record) and give its numbers in its README; the importer checks a seated man fits. The second chair stands at (1.35, 3.95).

- *cases:* Kochs 1884 p. 26, dressing case No. 4, the cheapest ($40): 7 ft 1 1/2 in (OCR) by 4 ft 1 in, mirror 18 x 40 in, three Italian marble slabs. Its depth isn't in the text read: 38 cm is the 1888 work-stand's top (15 in, p. 63). The second case stands at (0.29, 3.95).

- *mug_case:* Kochs 1888 p. 60: the 20-hole strip mug case 3 ft 6 in by 1 ft 11 in; holes 6 x 5 1/2 in (1884 p. 31). Depth not given: 18 cm is a mug's 4 in and its back and front, inferred; ChatGPT to confirm.

- *mugs:* Kochs 1884 p. 77: 'medium size', the name in gold letters opposite the handle; no dimensions printed: the size is bounded by the 6 x 5 1/2 in hole, inferred. 16 regulars' names from people.json's men (the importer writes the names; ChatGPT a blank gilt cartouche).

- *razors:* Kochs 1884 p. 79: razors stocked 4/8 to 7/8 in wide (OCR reading); Ward 1878 lists them. 17 cm open length is inferred from a 3 in blade and its tang; ChatGPT to cite a period razor's measured length.

- *strops:* Kochs 1884 p. 78 and Ward 1878: kinds and prices only (Russia leather, horse-hide, canvas, swing strops); no length printed: 60 cm inferred from a hanging strop's hand-span; ChatGPT to cite.

- *hone:* Kochs 1884 p. 78: water hones 7 1/4 to 10 1/4 in long (OCR); width and height inferred.

- *washstand:* Kochs 1884 pp. 36-43, 56: the portable washstand with its water tank, one bowl $35; slab 20 x 30 in; 14 in basins; splashbacks 8-9 in. Height not printed: 102 cm is the 1888 work-stand's height (p. 63). Standing Rock 1879 shows the rough version: a wooden stand with a keg on it.

- *towels:* Kochs 1884 'Sundries': face towels 16 x 30 to 14 1/2 x 24 in; the kit's 75 x 45 cm is the largest.

- *bottles:* Variants of the kit's bottle with the barber's labels (the booze's label sheet's way): bay rum, Florida water, hair oil, tonic; brands made up (chatgpt-assets 'Never').

- *prices:* Text from config/day_one.json's prices; the Judge 1884 cartoon's sign is the period form.

- *pegs:* Kochs 1884 p. 51 sells 6 and 9 hook walnut racks; the kit's rail stands in.

### bath_1

the first bath room (on the alley): the tub along its back wall, a chair and pegs for clothes, a high window

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tub | the bath: a copper-lined tub in a pine case, hot from the heater room's pipe | 168 x 61 x 47 (kit) | a sheet-copper liner (10-20 oz) in a plain pine casing, a waste plug and a nickel cock at the foot; pine oiled and paint-free, copper | the pine darkened and water-stained at the floor and the rim, the copper dull brown with green at the seams and bright where scrubbed | 1 | (1.32, 9.5), facing 0 | in the kit (`bath_tub`, in_game; barber) | members: the pine case cracks along its grain; the copper liner dents and holes (solid metal); it holds water (`holds`, PropContents: about 300 l to the rim, a bath's 150 l) and leaks where holed | [kochs1884] [kochs1888] |
| mat | the bath mat beside the tub | 180 x 61 x 5 (kit) | black walnut slats, oiled; the kit's slat mat fitted to the bath mat's size | wet-darkened | 1 | (1.3, 8.85), facing 0: beside the tub | in the kit (`slat_mat`, kit only; barber, saloon_b) | 3 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1888] |
| chair | clothes on it | 44 x 44 x 92 (kit) | oak | the kit's (the building's wear layers age it) | 1 | (0.5, 7.9), facing 90 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | his clothes and towel | 98 x 20 x 115 (kit) | pine rail | the kit's (the building's wear layers age it) | 1 | east partition, 1.7 m up | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| towel | the bath towel | the kit's | linen | the kit's (the building's wear layers age it) | 1 | on the pegs | in the kit (`hand_towel`, kit only; barber, doctor) | as its kit file says (members) |  |
| pail | cold water to temper the bath | 28 x 28 x 26 (kit) | zinc | the kit's (the building's wear layers age it) | 1 | by the tub's foot | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |

- *tub:* Kochs 1884 p. 55, 1888 p. 105: copper or zinc tubs in plain pine casings, 5, 5 1/2 or 6 ft long, 24 in wide and 19 in deep outside; copper $13.75-23.75, zinc $8. The 5 1/2 ft size.

- *mat:* Kochs 1888 p. 108: black walnut bath mat 20 x 36 in. The kit's slat mat (6 x 2 ft) fitted down (PropKit.fit), never a second mat.

### bath_2

the second bath room, inside: no window (a lamp by day; a transom over its door); the other tub the town talks from (Day 1)

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| tub | the other tub | 168 x 61 x 47 (kit) | a sheet-copper liner (10-20 oz) in a plain pine casing, a waste plug and a nickel cock at the foot; pine oiled and paint-free, copper | as bath 1's | 1 | (3.86, 9.5), facing 0 | in the kit (`bath_tub`, in_game; barber) | 5 members, framing (KitProp: kicks, shots, falls; WoodFracture along each member's grain) | [kochs1884] [kochs1888] |
| mat | the bath mat | 180 x 61 x 5 (kit) | black walnut slats, oiled; the kit's slat mat fitted | wet-darkened | 1 | (3.86, 8.85), facing 0 | in the kit (`slat_mat`, kit only; barber, saloon_b) | 3 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| chair | clothes | 44 x 44 x 92 (kit) | oak | the kit's (the building's wear layers age it) | 1 | (4.7, 7.9), facing 270 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | clothes | 98 x 20 x 115 (kit) | pine rail | the kit's (the building's wear layers age it) | 1 | west partition, 1.7 m up | in the kit (`coat_pegs`, kit only; barber, hotel, line_shack, saloon_b, undertaker) | 8 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| towel | bath towel | the kit's | linen | the kit's (the building's wear layers age it) | 1 | on the pegs | in the kit (`hand_towel`, kit only; barber, doctor) | as its kit file says (members) |  |
| pail | cold water | 28 x 28 x 26 (kit) | zinc | the kit's (the building's wear layers age it) | 1 | by the tub's foot | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |

### passage

the passage from the shop to the heater room and the back door, the bath rooms' doors off it

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

### heater_room

the heater and its hot tank against the bath rooms' wall (pipes through it to each tub's cock), the cold tank, coal, the towels drying; the back door

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| boiler | the bath-room heater: a wood-or-coal firebox heating the hot-water tank on its ring stands above, piped to both tubs | 116 x 57 x 150 (kit) | a cast-iron heater (firebox 12 x 24 in, for two tubs) with its galvanised hot-water tank 5 ft long and 18 in across laid on its side on iron ring stands over it; iron pipes and brass cocks; a stovepipe; black iron, galvanised iron, brass | soot and rust round the fire door and the pipe joints, the tank's zinc spangle dulled grey with drips and lime streaks, the floor round it scorched and coal-dusted | 1 | (2.6, 10.4), facing 0 | in the kit (`bath_heater`, in_game; barber) | solid iron (the fire door swings); the tank holds water (`holds`, about 360 l) and leaks hot where holed; the firebox is a fire source like the stoves | [kochs1884] [kochs1888] |
| cold_tank | the cold-water tank: the town has no water pressure, so the water wagon fills it (DESIGN §11's sprinkling wagon is a water source) | 111 x 107 x 122 (kit) | pine staves with iron hoops, an open top with a board lid, a brass cock near its foot; pine unpainted, iron | the staves dark and swollen, white lime crust at the waterline, rust runs under each hoop | 1 | (0.75, 11.4), facing 0 | in the kit (`cold_water_tank`, in_game; barber) | members: one a stave (as the kit barrel's), cracking along the grain; holds water (`holds`, 757 l) and leaks by Torricelli where holed (PropContents) | [kochs1884] |
| shelf | towels drying and folded | 120 x 30 x 3 (kit) | pine board on brackets | the kit's (the building's wear layers age it) | 1 | east wall over the back door's side, 1.6 m up | in the kit (`linen_shelf`, in_game; barber, undertaker) | 1 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| linen | the towels | 62 x 40 x 16 (kit) | linen | the kit's (the building's wear layers age it) | 2 | on the shelf | in the kit (`linen_pile`, in_game; barber) | 1 members, canvas (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| fuel | coal and kindling | 60 x 60 x 60 (kit) | pine | the kit's (the building's wear layers age it) | 1 | (4.1, 11.6), facing 0 | in the kit (`crate`, in_game; barber, farmhouse, line_shack, saloon_b, store) | 30 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pails | carrying water | 28 x 28 x 26 (kit) | zinc | the kit's (the building's wear layers age it) | 2 | by the cold tank | in the kit (`zinc_pail`, in_game; barber, undertaker) | 1 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| mop | the bath rooms mopped | the kit's | wood, iron | the kit's (the building's wear layers age it) | 1 | by the back door | in the kit (`mop_bucket`, kit only; placed nowhere yet) | as its kit file says (bucket) |  |

- *boiler:* Kochs 1884 p. 54, 1888 p. 107: the Wilks bath-room heater, furnace 12 x 24 in for two tubs, wood or coal; galvanised hot tanks 5 ft by 12-24 in across, laid on their sides under an 8 ft ceiling, on ring stands. The heater's outer case and the stand's height aren't printed: 150 cm overall is inferred from the tank laid over the firebox under 8 ft. One prop (heater and tank) so it is one ChatGPT job.

- *cold_tank:* Kochs 1884 p. 55: pine tanks with iron hoops for towns with no water pressure; 200 gal is 3 ft 7 in across by 4 ft tall (OCR).

### his_room

(proposed, people.json) his room over the shop: a cot, his washstand, his trunk, and the locked desk

| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| cot | his bed | 84 x 191 x 105 (kit) | japanned iron | the kit's (the building's wear layers age it) | 1 | (0.6, 6.2), facing 90 | in the kit (`iron_cot`, kit only; barber, doctor, hotel, saloon_b) | 13 members, iron (KitProp: knocked, tipped and thrown; metal doesn't crack) |  |
| washstand | his own wash | 82 x 42 x 90 (kit) | painted pine | the kit's (the building's wear layers age it) | 1 | (5.65, 6.7), facing 270 | in the kit (`washstand`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b) | 18 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| basin | his basin | the kit's | ironstone | the kit's (the building's wear layers age it) | 1 | on the washstand | in the kit (`wash_basin`, kit only; barber, doctor, harlan_cabin, hotel, saloon_b, store) | as its kit file says (shatters) |  |
| pitcher | his pitcher | the kit's | ironstone | the kit's (the building's wear layers age it) | 1 | in the basin | in the kit (`wash_pitcher`, kit only; barber, doctor, harlan_cabin, saloon_b, store) | as its kit file says (shatters) |  |
| desk | the locked desk: the eleven men's notes (proposed, people.json) | 122 x 68 x 85 (kit) | pine, varnished | the kit's (the building's wear layers age it) | 1 | (5.4, 1.1), facing 270 | in the kit (`owner_desk`, kit only; barber, saloon_b, store) | 13 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| desk_chair | at the desk | 44 x 44 x 92 (kit) | oak | the kit's (the building's wear layers age it) | 1 | (4.9, 1.1), facing 90 | in the kit (`chair`, in_game; barber, farmhouse, harlan_cabin, hotel, saloon, saloon_b, store, undertaker) | 9 members, oak (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| trunk | what he brought from Denver | 86 x 50 x 60 (kit) | canvas over wood, iron bands | the kit's (the building's wear layers age it) | 1 | (1, 1), facing 0 | in the kit (`travelling_trunk`, kit only; barber, harlan_cabin, hotel, saloon_b) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pegs | his white jackets and coat | 98 x 16 x 33 (kit) | pine rail | the kit's (the building's wear layers age it) | 1 | east wall, 1.7 m up | in the kit (`hat_pegs`, kit only; barber, doctor) | 7 members, weathered_pine (KitProp: kicks, shots, falls; WoodFracture along each member's grain) |  |
| pot | under the cot | the kit's | ironstone | the kit's (the building's wear layers age it) | 1 | under the cot | in the kit (`chamber_pot`, kit only; barber, doctor, hotel, saloon_b) | as its kit file says (shatters) |  |

**In all:** 88 things from the kit, 0 new (0 new kit files: ).

## The light, room by room (what the plan gives the shared rig)

| Room | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |
| --- | --- | --- |
| walk | none | none |
| shop | front 2, 1.52 x 2.13, sill 0.6; yard 3.5, 0.91 x 1.52, sill 0.9 | hanging_lamp ceiling 2.9, h 2.4, 1.4/7 m, shadows, 17-19 h; reflector_lamp alley 1.7, h 1.75, 1/5 m, 17-19 h; reflector_lamp alley 3.5, h 1.75, 1/5 m, 17-19 h |
| bath_1 | alley 8.6, 0.6 x 0.6, sill 1.6 | reflector_lamp bath_e 8.4, h 1.8, 0.8/4 m, 17-19 h |
| bath_2 | none | reflector_lamp bath_w 8.4, h 1.8, 0.8/4 m, 7-19 h |
| passage | none | none |
| heater_room | back 2, 0.91 x 1.22, sill 1 | reflector_lamp back 4.2, h 1.7, 0.9/5 m, shadows, 5-19 h |
| his_room | front 3.05, 0.91 x 1.22, sill 0.8 | reflector_lamp yard 5, h 1.6, 0.8/5 m, 19-22 h |

### The lights the building has (`tools/props/light_census.gd`, asked of the building itself)

The building's own dials (its spec's `light`): `window_day` 12.0, `day_fill` 0.25. Faces are the valley's compass; sun is when it stands in front of the opening (the game's sun: it crosses the north sky).

| Room | Lamps (how many, energy, reach m, lit) | Doors and windows (faces, size m, sun) |
| --- | --- | --- |
| shop | 2 x 2.6, 3.75 m, 17-19 h | door S 0.91 x 2.51, no sun; window S 1.52 x 2.13, no sun; window E 0.91 x 1.42, sun 5:00-11:30 |
| bath_1 | 1 x 2.08, 3 m, 17-19 h | window W 0.6 x 0.6, sun 13:00-19:30 |
| bath_2 | 1 x 2.08, 3 m, 7-19 h | **none** |
| passage | **none** | **none** |
| heater_room | 1 x 2.34, 3.75 m, 17-19 h | door N 0.86 x 2.03, sun 6:30-18:30; window N 0.91 x 1.22, sun 6:30-18:30 |
| his_room | 1 x 2.08, 3.75 m, 19-22 h | window S 0.91 x 1.22, no sun |
| loft | **none** | window N 0.76 x 0.91, sun 6:30-18:30 |

### The lighting plan (#2163; `docs/briefs/cinematography.md` section 4)

**The building's light in a sentence:** a clean, plain shop that lives by daylight: the street's sky through the big front window and the morning sun through the east one, the white things (towels, jackets, the mug case, the mirrors) the brightest in the room and the back of the shop a stop darker; lamps only for the last two hours before he shuts at seven. Sean's 1B on #2162: by day about the saloon's level (median 15), through its own windows.

Shots are building metres (x along the front, y up, z back); the rig renders each at each of its hours in the valley: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/barber.json`.

#### shop

**What its light says:** By day the front window's sky lights the chairs from the street side and falls off toward the bath rooms' doors; before noon the east window's sun lies across the floor and the first chair. From five the two bracket lamps over the dressing cases light the mirrors and the man in the chair, the door end left dim.

**Every light and its source:**

- The front window and the door's glass on Main Street (south: sky only, the game's sun crosses the north sky).
- The east window (direct sun 5:00 to 11:30).
- Two bracket lamps with tin reflectors on the alley wall over the dressing cases (KitLamp00, KitLamp01), lit five till seven.

**Sun and sky:** Front (south): sky only. East window: direct sun from sunrise to 11:30, its patch crossing the floor toward the chairs.

**Haze and smoke:** Clean air: a little steam from the bath rooms' doors and the hot towels, no smoke to speak of.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 1.6, 2.6, 0.8 | 4.6, 2.3, 6.6 | 66 | 9, 15, 18 | the shop as you walk in: the chairs, the cases and their mirrors, the back falling off |
| chairs | 0.6, 2.45, 3.3 | 5.6, 2.1, 2.9 | 70 | 15, 18 | from the waiting bench: the two chairs and their mirrors side-on, the front window's light from the left (#2163: from the back corner half the frame was the stair's boards) |
| audit | 0.5, 2.55, 6 | 4.8, 1.3, 1 | 72 | 14 | the look audit's own view (#2132): from the back corner toward the street door at two in the afternoon, the one Sean's 1B ("about median 15", #2162) was measured on |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-36, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### bath_1

**What its light says:** A small wet room with one high window: the afternoon sun comes in as a shaft through the steam onto the tub; at evening one lamp by the door.

**Every light and its source:**

- The high alley window (west: direct sun 13:00 to sundown).
- One bracket lamp by the door (KitLamp02), five till seven.

**Sun and sky:** West: direct sun from 13:00, a small square high on the east partition, dropping to the tub by evening.

**Haze and smoke:** Steam from the tub: the one room in the house with air you can see.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 3.85, 2.6, 7.65 | 5.8, 1.8, 9.5 | 66 | 15, 18 | the tub under the high window |
| back | 5.75, 2.6, 9.6 | 3.9, 2, 7.7 | 66 | 15, 18 | back to the door: the lamp and the partition |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 6-22, dark 0.05-0.7, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### bath_2

**What its light says:** The inside bath room: no window, a transom over its door; its lamp burns all day (seven till seven), so it is lamplit at noon, a warm box off a daylit passage.

**Every light and its source:**

- One bracket lamp (KitLamp03), lit seven in the morning till seven at night.
- The transom over its door: the passage's borrowed light.

**Sun and sky:** None.

**Haze and smoke:** Steam.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_door | 1.45, 2.6, 7.65 | 3.3, 1.8, 9.6 | 66 | 12 | the tub by lamplight at noon |
| back | 3.3, 2.6, 9.6 | 1.5, 2, 7.7 | 66 | 12 | back to the door and its transom |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### heater_room

**What its light says:** The working room at the back: the back door and window give it the day (and, on this side of the street, the sun), coal dust and the heater's iron dark against them; a lamp for the last hours.

**Every light and its source:**

- The back door and the back window (north: direct sun 6:30 to 18:30 in this valley).
- One bracket lamp on the back wall (KitLamp04), five till seven.
- The heater's fire door when it is stoked (not a light in the game today).

**Sun and sky:** North: direct sun most of the day, patches on the floor toward the passage.

**Haze and smoke:** Coal dust and a little steam from the hot tank.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_passage | 0.5, 2.6, 10.2 | 5.5, 2, 11.8 | 66 | 12, 18 | the heater and tanks against the back window |
| back | 5.6, 2.6, 10.3 | 0.8, 2.1, 11.9 | 66 | 12, 18 | to the back door |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 12-22, dark 0.05-0.5, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### his_room

**What its light says:** His own room over the shop: one front window by day, grey and plain; at night one lamp by the bed from seven till ten, the locked desk at the pool's edge.

**Every light and its source:**

- The front window (south: sky only).
- One bracket lamp on the front wall (KitLamp05), seven till ten.

**Sun and sky:** None direct.

**Haze and smoke:** None.

| Key shot | From | Looks at | fov | Hours | What it must show |
| --- | --- | --- | --- | --- | --- |
| from_back | 0.6, 6.26, 6.8 | 4, 5.8, 0.5 | 66 | 15, 20 | the room toward its window |
| from_window | 5.5, 6.26, 0.7 | 1, 5.7, 6.5 | 66 | 15, 20 | back into the room from the window end |

**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and clipped shares, the brightest pool over the median): day: p50 6-22, dark 0.05-0.7, clipped 0-0.02; night: p50 2-14, dark 0.3-0.8, clipped 0-0.01, pool_over_median 8-400

#### The pass

As it stood (the GPU, `light-five-2` and `light-barber-2`; medians of the frame): the shop from the door 21.6% at nine, 19.5 at three and 16.4 at six; the look audit's own view, from the back corner at two, 10.7 (9.6 at the audit); the baths 18 to 29; the heater room from the passage 3.4 at noon; his room 4.2 by day from the back, and at eight 3.3 with 93% of the frame within five levels of black. The chairs' shot was half the stair's boards.

The shop by day toward saloon B's (Sean's 1B on #2162: about median 15, through its own window fill): `light.window_day` 18, was 12. Measured on the GPU with the rig's building dials: the audit's view 10.7 at 12, 12.9 at 15, **15.1 at 18**, 17.9 at 22; from the door at three 19.5 to 27.2, at nine 21.6 to 29.4, at six 16.2 to 20.4. `day_fill` moves nothing here (0.25, 0.4 and 0.55 measure the same): the room's day is its windows. From the door the frame is mostly the cream walls the windows light, so its median runs over the audit view's.

The six wall lamps' light stands out from the reflector (`flame`, measured from the prop's middle, 13 cm off the wall): at the kit's 0.04 each burnt a cream disc on its own wall (the critic: "flat patches, the boards gone, the lamps pale ghosts in their own glare"). 0.2 on the heater room's dark boards; 0.3 at half strength (0.5) on the pale boarded walls of the shop and the baths, where a lamp's light on the wall behind it goes as one over the distance squared and the shop has its hanging lamp for the room; 0.4 in his room.

His room's one lamp (beside his window, over the desk) was lying on the floor: that wall has no inside boards, a wall lamp's nail looks 15 cm back for a board, found nothing between the studs, and the lamp dropped when the building was made and burned at the skirting. At eight the room was a spot of lit wall in black, 93% of the frame from either end within five levels of black, and it was first tuned as a weak lamp (the blind critic: "the attic's light has no lamp"). It hangs on the stud by the window's casing now (`at` 2.06, `inset` -0.02), 1.3 reaching 8 m (0.8 and 5), its light 0.4 m out so the boards behind it aren't burnt flat. `tests/test_wall_lamps_hang.gd` builds the building and fails if a lamp has let go (it found saloon B's three and the hotel's three cellar lamps the same way: the next piece).

The `chairs` shot from the waiting bench: the two chairs and their mirrors side-on, the front window's light from the left.

As merged (software frames: the GPU cloud had no card after 15:40 UTC on the 24th): the shop from the door 28.1% at three and 19.0 at six (16.4 before); the chairs from the bench 35.7 at three and 25.0 at six; the heater room at noon 19.6 toward its window and 4.0 from the dark passage, at six 9.6 and 11.8 (7.6 and 8.5); his room at eight 3.3 and 4.1 with 83% and 65% of the frame dark (93 and 93). At six the lamps' pools on the shop's wall are 0.9% of the frame at the top of the range (3.2% before the lamps were cut). **Over their aims:** the baths go up with the building's window fill and their pale boards: bath 1 at three 26.4 and 38.2 (19.3 and 28.7 before the lift; aim to 22), bath 2 at noon under its lamp 25.4 and 22.6 (18.2 and 18.0; aim to 14); and the chairs' view, which faces the cream wall the front window lights and reads brighter than any view of the saloon (the shop's day aim is 12 to 36 for it). Whether the barber's wants that much is Sean's eye (the sheet).

The blind critic (pairs before and after, in an order it wasn't told; `docs/screenshots/judge/2026-12-24_light_barber/critic.md`), one round, on frames from before his lamp was found on the floor and before the pale walls' lamps were cut: FAIL by day (narrowly), in the evening and at night. It chose the shop as it was in all four of its views, leaning each time (the lift "reads evenly lit"; it is Sean's and stays, both on his sheet), and the new render in the heater room and his room. Its five faults, each in both versions of its pair: the night "murk, not night" with no cool light (#1842; and the lamp on the floor); "the attic's light has no lamp" (the same); the shop's lamp pools clipped to flat patches (cut since, not judged again); a blue-white halo round a bright opening seen from a dark room; and a window's light showing as a lamp's cone on its own lower sash and on the shut street door (RoomLight's, in every daylight building: the next piece, with the barber's second round).

The windows piece (#2163, after the round): a window's cone no longer points back at its own wall and a shut door is lit from its transom (RoomLight, every daylight building), so the shapes of light on the lower sashes and the shut street door are gone; the railway photo and the clock, which hung across the shop's side window (the photo a centimetre in front of that window's light: a hairline of its frame's shadow lay across the shop), are moved clear of it. Software medians after both: the audit's view at two 16.9% (the photo had been blocking the side window: 14.0 with it there), the shop from the door 30.4 at nine, 27.8 at three, 20.7 at six, the chairs 31.6 at three and 23.4 at six; bath 1 at three 20 and 20 (26 and 38: inside its aim now), bath 2 at noon 25 and 23, the heater room at noon 3 and 16 and at six 9 and 10. **The second and last blind critic round** (the old GPU frames against these, before the photo was found): the day PASSES narrowly, the evening FAILS narrowly (nothing says an hour before sunset: the sky and hills at six are as at two; the shop's lamp wall a flat plateau) and the night FAILS on the night rule (no cool light: #1842; the lamplight itself passes). It chose the new render in five views of eight and the old shop from the door at nine and three (the lift again: Sean's, #2250). No third round.

### Lighting audit: how each building's light is set up today (#2019 step 4; report only)

**One path, five lamp sources.** Every valley building (and the farmhouse, the line shack, Harlan's) is a `SpecBuilding` (`src/structures/spec_building.gd`), built in one order: `furnisher._chandelier()`, `furnisher._lamps()`, `_kit()`, `_dressing()`, then `_lamp_light()` and `_add_interior_ambient()` (spec_building.gd:260-272). Every light is an `OilLamp` (one OmniLight3D). They come from five places, each with its own defaults:

| Source | Read from | Defaults (lit hours, energy, reach, shadows) | Used by |
| --- | --- | --- | --- |
| `lamps.kit` (`BuildingFurnishing._kit_lamps`, building_furnishing.gd:305-371) | room, wall, at, height, energy, reach, shadows, lit, `smoky`, `hang`, `inset` | 17-23 h, 1.2, 6 m, off | doctor 9, store 9, undertaker 11, hotel 31, jail 5, church 5, railroad saloon 3, saloon B 24 |
| `lamps.sconces`, `on_furniture`, the chandelier (`_lamps`, `_lamp`, :245-297) | count and place only | 17-4 h, 1.1, 6 m, off (hard-coded); sconces SaloonDressing's 0.8 / 4 m | old saloon, farmhouse, line shack |
| `lamps.on_bar`, `on_tables` (`_kit`, :374-404) | on/off | shadows only with `bar_shadows` | saloon B, old saloon |
| a dressing entry's `light` (`PropDressing`, prop_dressing.gd:100-125) | per prop | 17-4 h, 1.6, 7 m, **on** | the doctor's, the undertaker's table lamps |
| `light.lamps` (`_lamp_light`, :288-305) | one gain over every lamp | - | saloon B only (#1768) |

**Per building, by hand.** `light.fill`, `day_fill`, `window_day`, `bounce`, `cellar_fill`, `cellar_haze` (`_add_interior_ambient`, :345-425) are set building by building: the doctor's, the store's and saloon B's fill from their own lamps (`bounce.fill`), the undertaker's with ten rays a lamp in its cellar only (`rooms: true, levels: [cellar]`), saloon B's at a gain of 0.35 because forty lamps filled one probe (#1768); the hotel, the jail and the church with the old constant fill; the old saloon, the railroad saloon and the farmhouse with no `light` at all. Shadowed lamps by hand too: the hotel 9, the undertaker 8, the railroad saloon 3, the doctor, the jail and the store 2, saloon B 1 (and its 3 hung card-table lamps, #1786); there's no cap.

**Day and night.** Each lamp switches itself by its own `lit` hours (`OilLamp`, oil_lamp.gd:84-99, on `Events.hour_changed`); nothing ties them to the keeper's day or the season's dusk. The rooms' fill moves between night and day with `DayCycle.get_daylight()` (day_cycle.gd:322-333). Windows: RoomLight (`src/render/room_light.gd`, one node) lights every opening the spec's walls list (`light_openings()`, spec_building.gd:477), moonlight by night, daylight by day (`opening_day_energy` x daylight x `window_day`), with sun patches only in buildings that set `window_day`, and finds holes blown in walls itself (ray grids). SunShafts draws the dust shafts from the same openings. **So windows already come from the building; lamps are hand-placed and hand-tuned per building.** The old street's `SaloonBuilding` (test street only) has its own multipliers and MoonWindows: legacy, outside the valley.

**Numbers** live in the specs (per lamp, per building), `RoomLightTuning` (`config/room_light.tres`, all defaults: 24 bounces a room, `fill_gain` 4.0, `opening_day_energy` 0.35...), `config/sun_shafts.tres`, `config/day_cycle.tres` and `config/looks/real_dials.json` (`hung_energy`).

### What a rig shared by every building needs

1. **One lamp entry, one set of defaults.** Every lamp a `lamps.kit` entry (room, kit, wall, at, height, energy, reach, shadows, lit), placed from the plan's lamps as this plan lists them; `on_furniture`, `sconces`, the chandelier rim and dressing `light` entries moved onto it (the table lamps as kit lamps standing `on` a prop). Today's three defaults (17-23 h, off; 17-4 h, off; 17-4 h, on) become one, in one data file (*proposed* `config/lamp_rules.json`), read by `BuildingFurnishing` and `PropDressing` both.

2. **The same day-and-night rule everywhere.** A lamp's `lit` worked out, not typed: lit at dusk (DayCycle's sunset for the day, so winter lamps light earlier) until the room's closing hour from the plan (the shop till 19 by `day_one`'s hours; a saloon till 4; his room till bedtime), and before dawn where the trade starts early (the heater room from 5 on Saturdays). A room nobody is in is dark. Hand `lit` stays as an override with a `_why`.

3. **The same fill everywhere.** B2's fill from a room's own lamps (`bounce.fill: true`) as every building's default (it is RoomLight's `SPEC_BOUNCE` already), with no per-building gain: saloon B's 0.35 comes from forty lamps filling one probe, so the rig gives each room its own probe (fill from that room's lamps only) and the gain goes. Per-room bounce rays (`rooms: true`) only for a level the plan marks (a cellar), with RoomLight's cap.

4. **Windows as now** (RoomLight reads the walls), with `window_day` and `day_fill` one default; a building that differs says why in its plan (the undertaker's dark cellar).

5. **A shadow rule.** Off by default; one shadowed lamp a room a player works in (the lamp nearest where he stands: over the chairs here), at most two in view at once; the rest unshadowed. The plan marks which; a check fails a spec over the rule.

6. **Every building's plan gives its lamps and windows** (this plan's "light, room by room" table), so the building lane writes `lamps.kit` from the plan and art judges the room's light, not its numbers.

### Its cost against render CPU's 4.0 ms

The rig adds no lights: it orders the ones each building has. Its cost is what the rules allow. Measured today (`config/frame_budget.tres`: render CPU 4.0 ms of the 14): saloon B's bar room at night 4.36 ms at Sean's after #1786, 4.52-4.73 ms later (over, #1799); its gallery 4.60; the undertaker's showroom over already before ten bounce rays a lamp put it from 6.52 to 7.44 ms in software (room_light.gd:497); the doctor's by day at most 2.03 ms; the street with lamp shadows cut 19.2 to 10.2 ms (draws 15,412 to 3,290); a shadowed lamp is a cube of six passes, about 50 microseconds a pass on the render thread, and redraws its room (about 800 draws in saloon B's dance hall, #902); moon shafts 0.04 ms.

So the cost is shadows and draws, not lamp count. The shadow rule (one a working room, two in view) would take the hotel from 9 shadowed lamps and the undertaker from 8 to two or three each, which is where their render CPU goes; a room's own fill probe is one probe a room (cheap; RoomLight already keeps one a building). The barber's under the rule: 6 lamps, 2 shadowed (the hanging lamp over the chairs, the heater room's), never both in view; at the doctor's numbers (9 lamps, 2 shadowed, at most 2.03 ms) it fits the 4.0 ms with room.

**Not measured here** (planning only, no renders): the rig's numbers are to be measured on its first building with `tools/perf_bench.gd` before and after, as every migration step below.

### The steps (art's lane; gameplay's for BuildingFurnishing and PropDressing code)

- **R1 the rules file and the check** (art, small): `config/lamp_rules.json` (defaults, the dusk rule, the shadow rule) and a test that every spec's lamps keep it (listing today's exceptions, each with its `_why`).

- **R2 one lamp path** (gameplay, a session): `BuildingFurnishing` and `PropDressing` read the rules; `on_furniture`, sconces and the chandelier rim become `lamps.kit` entries; `lit` worked out from dusk and the room's hours. Golden images of every fixed indoor view must not move by day; night views move only where `lit` changed (Sean sees them).

- **R3 a fill probe a room** (art, a session): B2's fill per room, saloon B's 0.35 gain retired; saloon B's bar room and the undertaker's showroom measured before and after (both are over 4.0 ms now).

- **R4 the shadow rule applied** (art, a session a building, the two over budget first: saloon B, then the hotel and the undertaker): judged by the critic against their golden images, render CPU in the status entry.

- **R5 new buildings from their plans:** the barber's first: the building lane writes its `lamps.kit` from this plan; art judges its shop at dusk and by day.

## Sources

- **[kochs1884]** Theo. A. Kochs, Price List and Barbers' Purchasing Guide of Barbers' Chairs, Furniture, and Barbers' Supplies (Chicago) (1884-09-15). chairs pp. 9-21 (materials, prices; no sizes), dressing cases pp. 23-26, mug cases pp. 28-33, washstands pp. 36-43, racks p. 51, poles p. 52, bath fixtures pp. 54-57, razors, hones and strops pp. 77-79; read from archive.org's OCR text. <https://archive.org/details/pricelistbarbers00koch>
- **[kochs1888]** Theo. A. Kochs, Illustrated Catalogue of Barbers' Supplies, Spring 1888 (Chicago) (1888). mug cases pp. 57-60, cabinets and work-stands pp. 62-63, bath outfits, tubs, heaters and mats pp. 104-108 ('a one-tub bath outfit can be set up in a room eight feet square'). <https://archive.org/details/illustratedcatal03koch>
- **[kochs1893]** Theo. A. Kochs, Illustrated Catalogue (Chicago) (1893). multi-chair mirror cases: three chairs 14 ft 7 in to 15 ft 2 in, four chairs 19 ft 1 in to 20 ft 10 in: about 5 ft of back-bar a chair (11 years late; used only for that ratio). <https://archive.org/details/illustratedcatal00theo>
- **[ward1878]** Montgomery Ward & Co., Catalogue No. 21, Spring and Summer (1878). razors and strops listed with prices. <https://archive.org/details/ward1878>
- **[rogers1879]** W. A. Rogers, 'A barber's shop at Standing Rock, Dakota Territory', Harper's Weekly p. 205 (1879-03-15). a rough frontier shop: one upholstered armchair with a leg-rest, a mirror, a clock, antlers and hides, a bottle shelf, a wooden washstand with a keg on it. <https://www.loc.gov/item/90712202/>
- **[judge1884]** W. H. McDougal, 'A drummer's experience in a country village', Judge p. 4 (1884-06-14). a village shop's signs: 'Shave 10 cents, Bay Rum 5 cents extra', a bottle shelf. <https://www.loc.gov/item/2004679745/>
- **[toledo1895]** Barber shop, Toledo, Ohio (approximately 1895), DPLA via Wikimedia Commons; in the repo's refs (experiments/prop_lab/refs/saloon/) (c. 1895). a kerosene lamp hung from the ceiling on a drop over the chairs (13 years late: the hanging lamp's place). <https://commons.wikimedia.org/wiki/File:Barber_shop,_Toledo,_Ohio_(approximately_1895)_-_DPLA_-_07abaa85c81d1f0bdeea0b5e8e991ab2.jpg>
- **[sears1897]** Sears, Roebuck & Co., Catalogue No. 104, Spring (1897). lamps (bracket lamps with 7-8 in reflectors, store lamps with 14-15 in shades) and cuspidors: 15 years late, a fallback only; the kit's lamps already stand for them. <https://archive.org/details/sears-roebuck-catalog-104-spring-1897>
- **[valley]** The valley plan §3 and config/valley.json's lot 13 (Sean's yes, 2026-11-08) (2026-11-08). the lot: x 88.4 to 104.8, 16 m deep, the walk at 1.0 m. <docs/briefs/valley-plan.md>
- **[kit_chair]** The kit's chair (assets/props/kit/chair.json) (2026-10). its seat at 0.47 m: the only seat height in the game's furniture, used for the barber chair until a measured one is found. <assets/props/kit/chair.json>
- **[work_stand]** Kochs 1888 p. 63, work-stand No. 1 (1888). 3 ft 4 in (102 cm) tall, top 15 x 28 in: the working height of a barber's stand. <https://archive.org/details/illustratedcatal03koch>
