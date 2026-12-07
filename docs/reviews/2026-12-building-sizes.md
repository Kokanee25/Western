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
floor's top) unless the spec states the clear height. Period figures are numbered in §5; "(no source found)" means the search found none, and the room is judged against its neighbours and its use instead. Figures marked *unverified* came from a search summary whose page couldn't be opened.

### Main Street's commercial buildings

| Building | Shell (m / ft) | Lot (valley.json) | Room | Size m | ft | Area m² (ft²) | Height | Period range |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **New Occidental** (saloon B) | 16.46 x 21.95 / 54 x 72 | 16.4 m (54 ft), corner | **bar room** | 16.26 x 13.26 | 53 x 44 | **215.6 (2,321)** | 13 ft f-f; the well 14 x 22 ft open to the roof | the Mint, Empire CO (1880s): 17 x 48 ft [3]; the Carissa, South Pass City: 21 x 31 ft [4]; the Dexter, Nome (1899): 30 x 70 ft, 12 ft high, "so large" [5]; lots 25 ft [1, 2] |
| | | | gaming room | 6.60 x 6.00 | 22 x 20 | 39.6 (426) | 13 ft | (no source found) |
| | | | store room | 5.95 x 8.39 | 20 x 28 | 49.9 (537) | 13 ft | |
| | | | stair hall | 3.51 x 8.39 | 12 x 28 | 29.4 (317) | 13 ft | |
| | | | kitchen | 6.60 x 2.29 | 22 x 8 | 15.1 (163) | 13 ft | |
| | | | **dance hall** (up) | 10.87 x 13.26 | 36 x 44 | **144.1 (1,551)** | 11 ft to the plate | the Carissa's whole floor: 21 x 31 ft [4] |
| | | | office (up) | 5.34 x 5.34 | 18 x 18 | 28.5 (307) | 11 ft | |
| | | | rooms 3-6 (up) | 2.75-4.1 x 6.56 | 9-13 x 22 | 18-26 | 11 ft | a cheap hotel room 10 x 10 ft [12, unverified] |
| **Undertaker's** | 9.75 x 15.24 / 32 x 50 | 22 m (72 ft), the yard east | showroom | 6.30 x 5.30 | 21 x 17 | 33.4 (360) | 11 ft clear | a 25 ft lot's width [1, 2] |
| | | | parlour | 3.05 x 5.30 | 10 x 17 | 16.2 (174) | 11 ft | |
| | | | **workroom** | 9.55 x 6.40 | 31 x 21 | **61.1 (658)** | 11 ft | no period figure found; the Carissa's whole bar room is 651 ft² [4] |
| | | | back room | 9.55 x 3.14 | 31 x 10 | 30.0 (323) | 11 ft | |
| | | | cellar (3 rooms) | to 8.81 x 3.62 | | 60 in all | 2.41 m clear | |
| **Doctor's** | 8.53 x 14.63 / 28 x 48 | 16.4 m | front office | 8.33 x 3.66 | 27 x 12 | 30.5 (328) | 11 ft clear | (no source found) |
| | | | surgery, dispensary, 4 small rooms | 3.0-3.9 x 3.1-4.3 | 10-13 x 10-14 | 9-17 each | 11 ft | a room 10 x 10 ft [12, unverified] |
| **Jail** (stone) | 10.97 x 14.02 / 36 x 46 (+ the cell wing) | 30.8 m | **office** | 9.85 x 6.76 | 32 x 22 | **66.6 (717)** | 11 ft clear | a whole stone jail, Westcliffe CO (1888): 17 x 18 ft, two cells [9] |
| | | | sheriff's room, guard room | 4.4-5.4 x 5.69 | 14-18 x 19 | 25-31 | 11 ft | |
| | | | cells 1-3 | 2.13 x 2.44 | 7 x 8 | 5.2 (56) | 10 ft | (no source found for a cell) |
| **General store** | 16.76 x 17.07 / 55 x 56 | 16.9 m | **shop** | 16.56 x 10.65 | 54 x 35 | **176.4 (1,898)** | 12 ft f-f | the Howard Store, Hooper CO (1891): 2,165 ft² on a 25 ft lot, 11 ft ceilings [8]: narrow and deep |
| | | | storeroom | 16.56 x 6.12 | 54 x 20 | 101.3 (1,091) | 12 ft | |
| | | | loft, cellar | 16.56 x 10.65; 15.76 x 8.50 | | 176; 134 | 9 ft 6 in; | |
| **Hotel** | 24.38 x 15.24 / 80 x 50 (+ the kitchen wing) | 25.2 m | lobby | 8.44 x 8.44 | 28 x 28 | 71.2 (767) | 13 ft 6 in f-f | the Teller House, Central City (1872): ~150 rooms [12]; Kopper's, Denver (1889): 50 x 75 ft hotel and saloon [6] |
| | | | ladies' parlour | 8.99 x 8.43 | 29 x 28 | 75.7 (815) | 13 ft 6 in | (no source found) |
| | | | dining room | 9.60 x 6.52 | 32 x 21 | 62.6 (673) | 13 ft 6 in | 36 seats at the code's 1.39 m² a seat at tables: 50 m² [14] |
| | | | bar | 6.55 x 8.43 | 22 x 28 | 55.2 (594) | 13 ft 6 in | |
| | | | rooms (up) | 2.9-4.2 x 3.1-6.5 | 10-14 x 10-21 | 9-27 | 11 ft 6 in | 10 x 10 ft [12, unverified] |
| **Church** | 8.53 x 13.41 / 28 x 44 | its own | nave | 8.33 x 9.30 | 27 x 31 | 77.5 (834) | 15 ft walls, open to the roof | Lake City Baptist (1891): 22 x 36 ft seating 102 [13, unverified]; Temple Israel, Leadville (1884): 250 seats [17] |
| | | | chancel | 5.20 x 3.79 | 17 x 12 | 19.7 | | |

### The edges of town and the country

| Building | Shell (m / ft) | Room | Size m | ft | Area m² | Height | Period range |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Silver Spike** (Railroad Saloon) | 7.32 x 9.14 / 24 x 30 | bar room; dance floor (up) | 7.12 x 8.94 each | 23 x 29 | 63.6 (685) each | 7 ft 6 in clear under the girder; 4 ft walls up | the Carissa 21 x 31 ft [4]; the Mint 17 x 48 ft [3] |
| **Line shack** | 4.20 x 5.00 / 14 x 16 | the shack; the store lean-to | 4.00 x 4.80; 4.00 x 1.37 | 13 x 16 | 19.2; 5.5 | 2.6 m to the plate | the Boreas Pass section house (1882-84): a 20 x 30 ft main wing in two rooms, a 14.5 x 17 ft store house [10] |
| **Harlan's cabin** | 4.61 x 5.22 / 15 x 17 | the cabin | 4.27 x 4.88 | 14 x 16 | 20.8 | 2.4 m clear | the Palmer-Epard cabin (1867): 14 x 16 ft, "luxurious in size" [11] |
| **Harlan's barn** | 4.88 x 6.10 / 16 x 20 | the barn | 4.68 x 5.90 | 15 x 19 | 27.6 | 2.75 m plate | (no source found) |
| **Farmhouse** (the rancher's) | 9.00 x 5.20 / 30 x 17 | front room, bedroom, kitchen, loft | 5.45 x 5.00 ... | 18 x 16 ... | 27, 16, 12, 44 | 8 ft 6 in | (no source found) |

**What the table says.** Three rooms are far past their kind: **the New Occidental's bar room** (53 ft wide: two
lots' width in one room, bigger than the Dexter at Nome, which was called "so large" in 1899, and three times the Mint or the Carissa), **the general store's shop** (54 ft wide and only
35 deep: the period's stores were narrow and deep, a long aisle between two counters), and **the jail's office**
(32 x 22 ft for a desk, a bench, a stove and a gun rack). Three are large but in range for what they are: the
undertaker's **workroom** (one man's shop at 650 ft²: the top of the range, its 31 ft span and 11 ft ceiling make it
read bigger than its floor), the hotel's **lobby and parlour** (the best hotel's), and the New Occidental's
**dance hall** (big, and empty on every night the schedules have, below). The rest are period sizes: the
doctor's, the church, the Silver Spike (small and cramped, as CANON S3 wants), the line shack, the cabin, the
barn, the farmhouse. Heights are in range where there's a figure (the Howard Store's 11 ft, the Dexter's 12 ft [5, 8]); the New Occidental's 13 ft and the hotel's 13 ft 6 in are a fine house's, and the saloon's well, open to the roof, is the tallest space in town.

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

**No period figure exists in what the search reached**: no headcount for a saloon of known size, and no study of
when a bar reads busy. What there is are the codes' maximums, which are "packed": the IBC's 0.46 m² a person
standing and 1.39 m² at tables and chairs [14], the UK's 0.3-0.5 m² standing at a bar and 1.0 m² seated [15]. The
Silver Spike's payday crowd (1.6 m² upstairs, 4.2 below) sits between packed and busy, and reads that way in its bench.

**The target this review uses (derived, not sourced):** a room reads **busy at about 3-4 times the code's
tables-and-chairs load, 4-6 m² of floor a person**, and **lively but sparse at 8-10**; past ~12 m² a person, with
more than half the floor bare, a room reads as nobody's there. Gross area over people, the furniture included. For
scale (arithmetic, not a source): a one-lot bar room of 25 x 50 ft with the bar lined two deep and every table
taken holds 25-30 men, 4-5 m² a person. Sean's eye is the judge: the first render of the chosen option, with
its people in, goes on the Sean issue.

**Against that target** the New Occidental's bar room is at 18-20 m² a person on an ordinary night's peak, 13.5 on
the murder night, and 100+ by day: four times too sparse at its best. It would need ~40 people to read busy as it
stands, and the people budget holds ~15-25 townsfolk in the whole valley at night (`2026-11-valley-bench.md`: 25
townsfolk at night is 4.89 ms against people's 4.0). **So people alone can't fill it: the room has to shrink as well.**

---

## 3. The verdicts

Each verdict gives Sean's choices (A, B, C), the one recommended, what it does to the numbers, and what it ripples
into, counted in sessions. "Fill (people)" is gameplay's work in `valley_folk.json`; "fill (furniture)" is the
prop lab's; a spec change is art's (with the prop lab's dressing moved in the same merge).

### 1. The New Occidental (saloon B): **shrink the width 12 ft and fill** (recommended: B)

| Option | Bar room | People at the peak | m² a person | Floor empty |
| --- | --- | --- | --- | --- |
| now | 53 x 44 ft, 216 m², 4 card tables | 11-12 (murder night 15-16) | 18-20 (13.5) | 61% |
| A: fill only: O2's six card tables and the free lunch, +6 regulars at night | 216 m² | 17-18 (21-22) | 12 (10) | 51% |
| **B: narrow it 12 ft (54 to 42 ft) and A's fill** | **41 x 44 ft, 167 m²** | **17-18 (21-22)** | **9.3 (7.7)** | **37%** |
| C: B, and the bar room's back wall forward to the well's end (z 13.36 to 12.25) with the gaming room and store room 1.1 m deeper | 41 x 40 ft, 153 m² | 17-18 | 8.5 | 31% |
| keep | as now | as now | 18-20 | 61% |

- **Where the 12 ft comes out:** the open floor between the bar's drinkers' strip and the well (x 2.6-11.0, 8.4 m
  of floor under the dance hall with nothing on it but two card tables). The bar, the back bar, the well (14 x 22
  ft, Sean's answer 1), the gallery, the corner door, the balcony round both streets (CANON S2) all stay; what's
  east of the cut moves 3.66 m west. The dance hall narrows with it, 36 to 24 ft (96 m²): still a hall, and it's
  empty on every night but the band's.
- **Still sparse after B** (9 m² a person, not 4-6): the rest is people, as many as the budget allows at night
  (measure: `perf_bench --world=valley --scene=night`), seated where they can be (SitChore at the six tables is
  cheaper than standing brains), and the dressing (O1-O5) breaking up the floor. B gets the room to "lively"; the
  murder night (21-22 in B) reaches busy.
- **Not a period problem only:** a 54 x 72 ft corner saloon was a city house (Kopper's, Denver, 50 x 75 [6]); the
  town is 1882's railroad town of a few hundred, and its other saloon is 24 x 30 ft.
- **Ripples (B):** `saloon_b.json` (walls, floors and joists, girders, the well's and the gallery's x, the
  balcony, lamps, `sabotage`, every `dressing` batch's points east of the cut: one transform, written as a script
  so it's checked), `config/valley.json` (the lot 7.6-24.0 becomes 7.6-20.34; the annex yard 3.66 m wider: no
  neighbour moves), `valley_folk.json` (`room.hall_rect`, the `local` spots `room_talk_*`, `room_bar_end`,
  `band_fiddle`, the `saloonb_corner_*` places), No Law's act paths (Cody and the stranger from `saloon_annex`),
  the brief's coordinates (`occidental-dressing.md`), the walk tests (`test_valley_folk`, `test_card_regulars`,
  `test_town_streets`, No Law's mission tests, the building checks), goldens (saloon B's views and the valley's
  street views). **Two art sessions** (the spec, the shift and the tests; then the goldens and No Law played
  through), **one gameplay session** (the regulars, measured). Before O1 (#1614).
- **A schedule fix either way (gameplay):** CANON S4 puts Payday Night's dancing and the floor's fall in the Silver
  Spike; `valley_folk.json`'s `payday` still sends the band to saloon B's stage, and #972's bench is still
  written for saloon B's dance hall. Payday's crowd goes to the Spike (and the Spike gets ordinary nights: below).

### 2. The undertaker's: **split the workroom** (recommended: B)

The workroom is 31 x 21 ft (61 m²) under an 11 ft ceiling, for one man; it already holds ~50 props (U1-U12) and
it's the benchmark. Its "cavernous" read (#1639) is the volume: a 31 ft span, 11 ft up, lit evenly. No period figure
for a coffin shop was found; the Carissa's whole bar room is 651 ft² [4], the same as this one man's shop.

- **A, keep:** let #1639's light (a sun patch, tighter SSAO, darker corners) and the dressing carry it. 0 sessions.
- **B, a board partition across the workroom about 3 m from its east wall: a lumber room** (coffin boards on
  bearers, the coffin rack, the finished stock) beside a **21 x 21 ft workroom (41 m²)**. Floor empty 65% to ~55%
  and the span 31 to 21 ft. Ripples: one partition in `undertaker.json` with a door; the props on that side
  re-placed (the rack and stacks move into the lumber room); the side door's place checked; its goldens (the
  workroom's views). **One art session**, before #1639 changes the workroom's look.
- **C, narrow the building 32 to 26 ft:** the lot has the yard (no neighbour moves) but every prop and the cellar
  move. Two sessions; not worth it for one man's shop.

### 3. The jail: **partition the office** (recommended: B)

The office is 32 x 22 ft (717 ft²) with nothing in the spec's furniture; Westcliffe's whole stone jail was 17 x 18
ft [9]. It's empty but for a desk-sized use (the sheriff, a bench, a stove, the rack, the safe).
- **A, fill:** a second desk (the deputy's), a table, the county's cabinets, a cot. A prop session.
- **B, a partition:** the office 20 x 22 ft at the front door, a **records and property room** behind a board wall
  (the confiscated guns, the county's papers, the prisoners' things: something to find). The stone shell, its
  parapet and the jailbreak wall don't change. **One art session** (the spec, its golden) and the fill after.
- C, keep.

### 4. The general store: **fill** (recommended: A)

The shop is 54 x 35 ft (1,898 ft²): the right area (the Howard Store's 2,165 ft² [8]), the wrong shape (twice a
store's width, half its depth), and 108 props placed (G1-G4). Its counters along both sides leave a ~40 ft middle.
- **A, fill:** a centre run of tables and barrels (dry goods on a table, a cracker barrel, the stove's chairs, a
  showcase down the middle: how period stores used a wide floor) and **people**: the storekeeper and his wife
  behind the counters by day, two or three customers, as bodies instead of on the book (gameplay). One prop
  session, one gameplay session.
- B, narrow it to 40 ft: waits on #1045's form calls (the sign band, the rear wing); every dressed prop moves.
- C, keep.

### 5. The hotel: **keep, fill at its turn**

80 x 50 ft is the best hotel's (CANON H3, U6's twenty beds); the lobby (28 x 28) and the ladies' parlour (29 x 28)
are large but they're what the Baron's money built. Nobody's in them (the landlady and the guests are on the
book). When the hotel is dressed: furniture in groups, and the landlady and a guest or two as bodies. 0 sessions now.

### 6. The Silver Spike: **keep; schedule its ordinary nights**

24 x 30 ft, small and cramped as CANON S3 wants; payday packs it (1.6 m² a person upstairs). But no one's day
goes there on any other night: a gameplay session gives it its teamsters and railroad men (4-6 a night), with the
payday move above.

### 7. Keep as they are

- **The doctor's** (28 x 48 ft; rooms 10-13 x 10-14 ft): rooms a doctor's house needs; the acts fill it.
- **The church** (28 x 44 ft, nave 27 x 31): a frame church's size [13]. Twelve pews seat ~48; Lake City's
  102 in 22 x 36 ft says more pews would fit if Sunday is ever played.
- **The line shack** (14 x 16 ft for five men, 3.8 m² a man), **Harlan's cabin** (14 x 16, the Palmer-Epard's
  size [11]), **his barn**, **the rancher's farmhouse**: small, as the country's were.

---

## 4. The order

| # | Building | Verdict (recommended) | Sessions | Before |
| --- | --- | --- | --- | --- |
| 1 | **The New Occidental** | B: 12 ft narrower, then the regulars and O2's tables; the payday schedule to the Spike | 2 art, 1 gameplay | O1 (#1614) |
| 2 | **The undertaker's** | B: the workroom split, a lumber room | 1 art | #1639 changing the workroom |
| 3 | The jail | B: the office partitioned, a records room | 1 art (+ fill) | its dressing |
| 4 | The general store | A: fill, the centre run and its people | 1 prop, 1 gameplay | - |
| 5 | The Silver Spike | its ordinary nights' men | 1 gameplay (with 1's) | - |
| 6 | The hotel | fill at its turn | 0 now | its dressing |
| - | The doctor's, the church, the line shack, the cabin, the barn, the farmhouse | keep | 0 | - |

Nothing here changes a spec until Sean picks on the `waiting on Sean` issue.

---

## 5. Period references (links only; no images in the repo)

1. Denver's plat, 25 x 125 ft lots (Denver Public Library; date unclear, *unverified*): https://digital.denverlibrary.org/nodes/view/822075
2. Arlington TX's 1876 railroad-town plat, business lots 25 ft x 115-140 ft (*unverified*): https://arlingtontxhistory.org/article-932.php
3. The Mint Saloon, Empire CO (1880s), NRHP nomination: ~17 x 48 ft, one storey, a false front: https://npgallery.nps.gov/GetAsset/225b2b77-3838-498d-ac65-0f0b54f60228/
4. The Carissa Saloon, South Pass City WY (c. 1890), HABS data pages: ~21 x 31 ft and a 21 x 10 ft storeroom: https://tile.loc.gov/storage-services/master/pnp/habshaer/wy/wy0000/wy0073/data/wy0073data.pdf (record https://www.loc.gov/item/wy0073/)
5. The Dexter Saloon, Nome (1899): 30 x 70 ft, 12 ft ceilings, "so large": https://en.wikipedia.org/wiki/Western_saloon
6. Kopper's Hotel and Saloon, Denver (1889), NRHP: 50 x 75 ft on a 50 x 100 ft lot: https://npgallery.nps.gov/NRHP/GetAsset/NRHP/98001378_text
7. The Gem Theater, Deadwood (after 1879): 80 x 90 ft, 30 ft ceilings (a variety theatre; *unverified*): https://truewestmagazine.com/?p=36801
8. The Howard Store, Hooper CO (1891), NRHP: 2,165 ft² on a 25 x 140 ft lot, 11 ft ceilings: https://npgallery.nps.gov/GetAsset/08149b3f-caff-4b75-9dbd-442ec2277a2e
9. The Westcliffe CO stone jail (1888), NRHP: 17 x 18 ft, two cells: https://npgallery.nps.gov/GetAsset/ddf35487-4cc2-4e10-b9de-0c2fada65228
10. The Boreas Pass section house (DSP&P, 1882-84), NRHP: a 20 x 30 ft main wing in two rooms, a 14.5 x 17 ft store house: https://npgallery.nps.gov/NRHP/GetAsset/NRHP/93001108_text
11. The Palmer-Epard cabin (1867), NPS: 14 x 16 ft: https://www.nps.gov/places/1867-palmer-epard-cabin.htm
12. The Teller House, Central City (1872), NRHP: ~150 rooms (a 10 x 10 ft single room is *unverified*): https://npgallery.nps.gov/NRHP/GetAsset/NRHP/73000475_text
13. Lake City Baptist (1891): 22 x 36 ft seating 102 (*unverified*): https://www.hmdb.org/m.asp?m=292173
14. IBC Table 1004.5, occupant load factors (standing 5 ft² net, tables and chairs 15 ft² net), as adopted in Washington: https://lawfilesext.leg.wa.gov/Law/WAC/WAC%20%2051%20%20TITLE/WAC%20%2051%20-%2054A%20CHAPTER/WAC%20%2051%20-%2054A-1004.htm ; Minnesota's summary: https://dps.mn.gov/divisions/sfm/fire-code/fire-code-information-topic/occupant-loads-assembly-buildings
15. UK guide, small and medium places of assembly (0.3-0.5 m² standing at a bar, 1.0 m² seated): https://www.gov.uk/government/publications/fire-safety-risk-assessment-small-and-medium-places-of-assembly ; Nottinghamshire Fire's occupancy calculations: https://www.notts-fire.gov.uk/business-fire-safety/fire-risk-assessment/occupancy-calculations
16. Sanborn fire-insurance maps (LOC; 1 in = 50 ft, each building's footprint and storeys): https://www.loc.gov/collections/sanborn-maps/about-this-collection/
17. Temple Israel, Leadville (1884, frame), NPS: 250 seats: https://www.nps.gov/articles/000/temple-israel-leadville.htm

**Not found** (the search's gaps, for whoever looks next): a bar's length, a period headcount for a room of known
size, a doctor's office, an undertaker's workroom, a cell's size; HABS's Crystal Palace and Bird Cage sheets
(https://www.loc.gov/item/az0020/, https://www.loc.gov/item/az0021/) carry their dimensions only on the drawings.
