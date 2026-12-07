# Building sizes: every building's rooms against period rooms and the people in them (#1640), 2026-12-07

Sean, 2026-12-06: "investigate all of our building sizes so far, especially the saloon; we don't want anything
looking big and empty, especially a saloon that looks like no one is there." This is the audit: no spec is
changed here. Each building's rooms (from its spec in `config/buildings/*.json`) against the period's rooms, and
the rooms people gather in against how many people the town's own schedules (`config/valley_folk.json`) put in
them. The last section gives a verdict a building and the order to do them in; Sean picks on the
`waiting on Sean` issue this review opens.

**Read for this:** #1640, #1639, #1612's plan (`docs/briefs/occidental-dressing.md` §1-2), every building's spec
(`config/buildings/*.json`: `lot`, `levels`, `rooms`, `galleries`, `furniture`, `dressing`), `config/valley.json`
(`town.north`/`south` lots), `config/valley_folk.json` (`people`' days, `spots`, `calendar`, `room`),
`docs/layout/src-people.md` (ValleyFolk), `docs/story/CANON.md` §7 (S1-S13), the Silver Spike's README (its crowd
bench), `docs/reviews/2026-11-valley-bench.md` (what people cost). The people's numbers are computed from the data,
not guessed (the script's method is in §2); the social lab wasn't needed.

---

## 1. The rooms

Sizes are each room's `rect` (clear, inside the walls). Heights are floor to floor (the next floor's top less this
floor's top) unless the spec states the clear height. Period ranges and their sources are numbered in §5.

### Main Street's commercial buildings

| Building | Shell (m / ft) | Lot (valley.json) | Room | Size m | ft | Area m² (ft²) | Height | Period range |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **New Occidental** (saloon B) | 16.46 x 21.95 / 54 x 72 | 16.4 m (54 ft), corner | **bar room** | 16.26 x 13.26 | 53 x 44 | **215.6 (2,321)** | 13 ft f-f; the well 14 x 22 ft open to the roof | a saloon bar room 20-30 ft wide, 40-80 ft deep, 12-16 ft high, on one or two 25 ft lots [1, 2, 3, 4] |
| | | | gaming room | 6.60 x 6.00 | 22 x 20 | 39.6 (426) | 13 ft | a back card room 15-25 ft [3] |
| | | | store room | 5.95 x 8.39 | 20 x 28 | 49.9 (537) | 13 ft | |
| | | | stair hall | 3.51 x 8.39 | 12 x 28 | 29.4 (317) | 13 ft | |
| | | | kitchen | 6.60 x 2.29 | 22 x 8 | 15.1 (163) | 13 ft | |
| | | | **dance hall** (up) | 10.87 x 13.26 | 36 x 44 | **144.1 (1,551)** | 11 ft to the plate | a hurdy-gurdy hall 20-30 x 40-60 ft [4] |
| | | | office (up) | 5.34 x 5.34 | 18 x 18 | 28.5 (307) | 11 ft | |
| | | | rooms 3-6 (up) | 2.75-4.1 x 6.56 | 9-13 x 22 | 18-26 | 11 ft | a let room 10 x 12 ft [8] |
| **Undertaker's** | 9.75 x 15.24 / 32 x 50 | 22 m (72 ft), the yard east | showroom | 6.30 x 5.30 | 21 x 17 | 33.4 (360) | 11 ft clear | a 25 ft shop front room [1, 5] |
| | | | parlour | 3.05 x 5.30 | 10 x 17 | 16.2 (174) | 11 ft | |
| | | | **workroom** | 9.55 x 6.40 | 31 x 21 | **61.1 (658)** | 11 ft | a one-man cabinet and coffin shop 15-20 x 20-25 ft (300-500 ft²) [5] |
| | | | back room | 9.55 x 3.14 | 31 x 10 | 30.0 (323) | 11 ft | |
| | | | cellar (3 rooms) | to 8.81 x 3.62 | | 60 in all | 2.41 m clear | |
| **Doctor's** | 8.53 x 14.63 / 28 x 48 | 16.4 m | front office | 8.33 x 3.66 | 27 x 12 | 30.5 (328) | 11 ft clear | a doctor's office 12-16 x 16-20 ft [6] |
| | | | surgery, dispensary, 4 small rooms | 3.0-3.9 x 3.1-4.3 | 10-13 x 10-14 | 9-17 each | 11 ft | rooms 10 x 12 ft [6, 8] |
| **Jail** (stone) | 10.97 x 14.02 / 36 x 46 (+ the cell wing) | 30.8 m | **office** | 9.85 x 6.76 | 32 x 22 | **66.6 (717)** | 11 ft clear | a sheriff's office 14-20 x 16-24 ft [7] |
| | | | sheriff's room, guard room | 4.4-5.4 x 5.69 | 14-18 x 19 | 25-31 | 11 ft | |
| | | | cells 1-3 | 2.13 x 2.44 | 7 x 8 | 5.2 (56) | 10 ft | a cell 6 x 8 to 8 x 10 ft [7] |
| **General store** | 16.76 x 17.07 / 55 x 56 | 16.9 m | **shop** | 16.56 x 10.65 | 54 x 35 | **176.4 (1,898)** | 12 ft f-f | a store 25 ft wide, 60-100 ft deep (1,500-2,500 ft²) [1, 2] |
| | | | storeroom | 16.56 x 6.12 | 54 x 20 | 101.3 (1,091) | 12 ft | |
| | | | loft, cellar | 16.56 x 10.65; 15.76 x 8.50 | | 176; 134 | 9 ft 6 in; | |
| **Hotel** | 24.38 x 15.24 / 80 x 50 (+ the kitchen wing) | 25.2 m | lobby | 8.44 x 8.44 | 28 x 28 | 71.2 (767) | 13 ft 6 in f-f | the best house in a town of 1,000-2,000: 50-100 ft fronts [8] |
| | | | ladies' parlour | 8.99 x 8.43 | 29 x 28 | 75.7 (815) | 13 ft 6 in | a parlour 16-20 x 20-25 ft [8] |
| | | | dining room | 9.60 x 6.52 | 32 x 21 | 62.6 (673) | 13 ft 6 in | 36 seats at ~1.4 m² a seat: 50 m² [10] |
| | | | bar | 6.55 x 8.43 | 22 x 28 | 55.2 (594) | 13 ft 6 in | |
| | | | rooms (up) | 2.9-4.2 x 3.1-6.5 | 10-14 x 10-21 | 9-27 | 11 ft 6 in | 10 x 12 ft, the best 12 x 16 [8] |
| **Church** | 8.53 x 13.41 / 28 x 44 | its own | nave | 8.33 x 9.30 | 27 x 31 | 77.5 (834) | 15 ft walls, open to the roof | a frame church 24-30 x 40-50 ft, 100-150 seats [9] |
| | | | chancel | 5.20 x 3.79 | 17 x 12 | 19.7 | | |

### The edges of town and the country

| Building | Shell (m / ft) | Room | Size m | ft | Area m² | Height | Period range |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Silver Spike** (Railroad Saloon) | 7.32 x 9.14 / 24 x 30 | bar room; dance floor (up) | 7.12 x 8.94 each | 23 x 29 | 63.6 (685) each | 7 ft 6 in clear under the girder; 4 ft walls up | a rough one-lot saloon 20-25 x 30-50 ft [3, 4] |
| **Line shack** | 4.20 x 5.00 / 14 x 16 | the shack; the store lean-to | 4.00 x 4.80; 4.00 x 1.37 | 13 x 16 | 19.2; 5.5 | 2.6 m to the plate | a section or line shack 12 x 14 to 14 x 16 ft for 4-6 men [11] |
| **Harlan's cabin** | 4.61 x 5.22 / 15 x 17 | the cabin | 4.27 x 4.88 | 14 x 16 | 20.8 | 2.4 m clear | a homestead cabin 12 x 14 to 16 x 16 ft [12] |
| **Harlan's barn** | 4.88 x 6.10 / 16 x 20 | the barn | 4.68 x 5.90 | 15 x 19 | 27.6 | 2.75 m plate | a one-horse barn 14 x 20 ft [12] |
| **Farmhouse** (the rancher's) | 9.00 x 5.20 / 30 x 17 | front room, bedroom, kitchen, loft | 5.45 x 5.00 ... | 18 x 16 ... | 27, 16, 12, 44 | 8 ft 6 in | a two-room frame farmhouse 16 x 24 to 18 x 30 ft [12] |

**What the table says.** Three rooms are far past their kind: **the New Occidental's bar room** (53 ft wide: two
lots' width in one room, about twice a period bar room's floor), **the general store's shop** (54 ft wide and only
35 deep: the period's stores were narrow and deep, a long aisle between two counters), and **the jail's office**
(32 x 22 ft for a desk, a bench, a stove and a gun rack). Three are large but in range for what they are: the
undertaker's **workroom** (one man's shop at 650 ft²: the top of the range, its 31 ft span and 11 ft ceiling make it
read bigger than its floor), the hotel's **lobby and parlour** (the best hotel's), and the New Occidental's
**dance hall** (big, and empty on every night the schedules have, below). The rest are period sizes: the
doctor's, the church, the Silver Spike (small and cramped, as CANON S3 wants), the line shack, the cabin, the
barn, the farmhouse. Heights are all in range (12-14 ft below in town, 11 ft in a one-storey shop, 9-11 ft up).

---

## 2. The people in the rooms

**How it was counted.** Every person in `valley_folk.json` is walked through his day (the day kind's blocks, the
`if` blocks on StoryState facts, the town's day from 05:00), hour by hour. A man counts in a room when his block
is at one of its spots (`hall: saloon`, a card table's chair, the piano's); an errand block (`round`) counts by the
share of its legs' stay spent at the room's spots. A man `in` a place is **on the book**: no body, nobody sees him.
The acts' men (No Law's Cody and the stranger) are added by hand for the murder night.

### The New Occidental's bar room (216 m²)

| Time | Who (from the schedules) | In the room | m² a person | Furniture's share | Floor empty |
| --- | --- | --- | --- | --- | --- |
| By day (10:00-17:00) | the barkeep; the drifter, the miner, the townsman, the loudmouth on errands (a quarter to two-thirds of the hour each) | **1.3-2.1** | 100-165 | 33% | **66%** |
| 18:00 | the barkeep (the rest at supper) | **1** | 216 | 33% | 67% |
| An ordinary evening, 19:00 | + the miner, the fiddler, the pianist, the liveryman, the saloon girl, the loudmouth, the drunk | **8** | 27 | 33% | 63% |
| Its peak, 20:00-21:00 | + the rancher, the drifter, the storekeeper, the undertaker (20:00 only); the miner and the loudmouth at the cards (Earl's dead: every free-roam night is after No Law's, #1427) | **11-12** | 18-20 | 33% | **61%** |
| Late, 23:00-01:00 | the storekeeper, the liveryman, the drunk gone home | **7-8** | 27-31 | 33% | 64% |
| **Payday Night** | the same men at the same hours; only the band goes upstairs to the stage (`stage_fiddle`, `stage_piano_chair`) | **9-10** below, 2 above | 22-24 | 33% | 62% |
| Sunday | the loudmouth home | 7-9 | 24-31 | 33% | 63% |
| **The murder night** (No Law, night 1) | the 20:00 room with Earl alive in his chair and the miner at the bar (13) + Cody, the stranger and Harlan | **15-16** | 13.5-14 | 33% | **59%** |
| The night the sheriff dies (S9: "louder than ever") | the ordinary room; SaloonRoom adds +0.3 to the mood, but nobody more is scheduled | 11-12 | 18-20 | 33% | 61% |

Furniture's footprint (each piece with the floor its use needs): the bar and back bar with the barkeep's lane
behind and the drinkers' strip in front, ~38 m²; four card tables with chairs pulled out, 2.4 m square each,
~23 m²; the faro table and lookout, ~5; the piano and stool, ~2.5; the box stove and its clearance, ~2.3: **~71 m²,
33% of the floor.** A person standing or sitting takes ~1.1 m² with elbow room. "Empty" is the floor left over.
(#1640's first comment said 29% and 65%: the same count before the stove's and the bar's working strips.)

**The upstairs.** The dance hall (144 m²) has **nobody** in it on any night in the schedules but Payday's two
musicians; the gaming room (40 m²) has nobody (its faro table is in the bar room by the arch). CANON S4 moved
Payday Night's dancing and the floor's fall to the Silver Spike (#1097, 2026-11-26), but `valley_folk.json`'s
`payday` still sends the band to saloon B's stage and #972's 40-man bench is still written for saloon B's dance
hall: the schedules are older than S4. That's a gameplay fix, noted on the Sean issue (§4); CANON wins.

### The other rooms people gather in

| Room | Area | When | Who | m² a person | Note |
| --- | --- | --- | --- | --- | --- |
| **Silver Spike** dance floor (up) | 63.6 | Payday Night (its crowd bench, README) | 40 (28 dancing, 8 on benches, 4 in the band) | **1.6** | packed, as CANON S3 and S4 want |
| Silver Spike bar room | 63.6 | Payday Night | ~15 | 4.2 | busy |
| | | any other night | **nobody**: no one's day goes there yet | - | its ordinary nights are unscheduled |
| Line shack | 19.2 | No Justice (the camp, #966) | 5 men | 3.8 | cramped, right |
| Church nave | 77.5 | Sunday, a funeral | the preacher; the funeral's act is at the grave (#868) | - | 12 pews (two blocks of six) seat ~48; no service is scheduled |
| Doctor's front office | 30.5 | day 2 (SheriffDies), No Justice | the act's 2-4 (the doctor, the runner, the wife, the bold cowboy) | 8-15 | the acts fill it; otherwise on the book |
| Jail office | 66.6 | the jail night, an arrest | Harlan, a prisoner, the acts' men | 15-30 | otherwise empty |
| Store, hotel, undertaker's, doctor's | - | by day | the keepers and customers are **on the book** (no bodies) except where a keeper answers a knock at his door (`shops`) | - | a shop's floor is empty when you walk in |

### How full a room should be to read busy

[REF-DENSITY]

---

## 3. The verdicts

[VERDICTS]

---

## 4. The order

[ORDER]

---

## 5. Period references (links only; no images in the repo)

[REFS]
