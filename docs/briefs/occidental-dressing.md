# Brief: dressing the New Occidental, room by room (#1612; Sean, 2026-12-06)

**Goal.** Saloon B, THE NEW OCCIDENTAL (CANON S1), dressed to the undertaker's benchmark (#953, 2026-12-05): the
building after the undertaker's, because free roam lives in it (the cards, the bar, the drunk), the murder night and
the big fight happen in it, and it is lit by lamps and full of people. This brief is the plan only: what is there,
what each room still needs and why, who makes it, and the batches in order. Nothing here is built yet.

**The grade (CANON S12).** The saloon's grade: a man who built two storeys on a corner lot in 1881 and meant to stay
(`saloon_b.json` `identity`). Better than the Silver Spike's rotgut (S3: small, rough, teamsters), plainer than the
hotel's fine (H3, H15: carpet, wallpaper, the Baron's money). So: varnished woodwork and a mirrored back bar, glass
and brass that are cleaned every morning, sawdust on a worn fir floor, board walls, exposed joists, no carpet, no
pressed tin (later than 1882), no cut-glass chandelier. Its bottles are the S brands (`docs/briefs/booze.md` §2:
Burnt Hollow, Colonel Pettibone's, Belle of Larue, Riedl's lager, Van Oorst gin...), never the hotel's F or the
Spike's R.

**Read for this brief:** this issue; #953's comments of 2026-12-05; `docs/story/CANON.md` §1, §4, §7, §12;
DESIGN.md's index and §11's period notes; `docs/lanes/props.md`, `docs/lanes/art.md`; `docs/PARTS.md` and
`docs/parts/props.md`, `materials-and-look.md`, `structures.md`, `sound.md`; `experiments/prop_lab/README.md`
(the saloon sections: S1-S3, placed, S5, the stage); `config/buildings/saloon_b.json` (rooms, lamps, dressing,
materials); `tools/props/saloon_b_dress.py`'s batches; `docs/briefs/saloon-design.md` §"The props B needs" and §6;
`docs/briefs/bounce-light.md`, `docs/briefs/material-layers.md`, `docs/briefs/lived-in.md`; the undertaker's
README and its last critics (`experiments/prop_lab/results/2026-12-04_undertaker_u12/critic.md`,
`experiments/building_lab/undertaker/results/2026-12-06_cellar_bounce/`); the eleven issues in §7.

---

## 1. What's there now

**The renders.** The latest saloon B interiors are the prop lab's of 2026-11-15 (`experiments/prop_lab/results/
2026-11-15_saloon_b_placed/`: `bar_day`, `bar_night`, `aisle_night`, `well_night`, `gaming_night`) and 2026-11-17
(`.../2026-11-17_saloon_b_walls/`: `back_wall_day`, `back_wall_night`, `back_bar_night`, `clock_night`,
`dressing_night`). **There is a bar room by day and at night, but both are from before S5's walls, the booze
(#1222), B1's bounce and the stone scans; nothing since shows the bar room as it stands on main.** Batch O1 renders
it first. Seen downscaled: the room reads as a big, clean, empty hall: a pale bare upper wall, a fir floor with no
marks, the back bar's niches flat, the lamps lighting themselves more than the room, and no people (the views are
the lab's). The undertaker's U12 is the bar: "all the right props", but placed with intent and worn.

**Placed, by batch** (`config/buildings/saloon_b.json` `dressing.batches`, written by `tools/props/saloon_b_dress.py`):

| Batch | Room | What | The critics' open notes |
| --- | --- | --- | --- |
| fixtures (spec) | bar room | `bar` 3 x 3 m with its brass foot rail; `back_bar` 4 x 2.5 m, mirrored | mirrors read as pale panels or dark slots (#987, #1030 r1: "no mirror and no depth", the room's main sparkle missing) |
| furniture (spec) | bar room | 4 `card_table` with 4 `chair` each, No Law's (`no_law_table`) under the well | "the room is bare" (#1030 r1) |
| S1 (#866, #950) | bar room, gaming room | work boards (3) and slat mats (5) behind the bar, the till, gold scales, decanters, shots and schooners, bottles, 6 `hanging_lamp` and 2 in the dance hall, the `box_stove`, 2 faro tables with lookout chairs, the wheel, 2 shaded lamps, the piano and stool, decks and chips on 4 tables, No Law's glasses and bottle | the work board's grate oversized with orange panels like floating tiles; the slat mat reads as a ladder; the stove's hearth plate too bright; the lookout chair reads wrong from the player's side; the gaming room flat, its lamps not pooling (#987) |
| S2 (#879) | walk, yard, balcony, stage, kitchen, store | 7 `wall_bench` (front 4, yard 2, balcony 1), fiddle and bow on the stage, the handsaw, the cookstove, 3 kegs | the wheel's dice don't read; fiddle f-holes; saw teeth; kegs near-black with hoops the wood's colour (S2 r1/r2) |
| S3 (#892) | store room, cellar, rooms 3-5, office | 2 `keg_rack` with lying kegs, 2 on the cellar floor, 2 `plank_bed` and a cot, chamber pots, room 3's and the office's washstand sets, the owner's desk, chair and `strongbox`, 2 whiskey barrels, a water barrel, 2 crates | `bentwood_chair` reads as a black tubular bistro chair, `strongbox` as a steamer trunk (DIFFERENT); the rack's posts cross the kegs; the bed clean and new; the desk grainless; ledgers blank slabs (S3 r2) |
| stage (#902) | the stage, room 6 | 5 footlights, the dressing table, chair and lamp | the footlights read as tin buckets (#941) |
| S5 (#1030, steps 1-6) | bar room, room 6, wing | the back bar's every bay stocked (S brands), the `wall_clock` (WallClock, a part), 2 deer heads, the steer skull over the arch, the Winchester on pegs over the back bar, 4 spittoons, coat pegs with a coat and hat, room 6's mirror, costume pegs, trunks and screen | walls "pale and clean, not dark worked wood"; walls nearly empty; bottles "identical clones in dead-even rows" (the booze's 50 labels came after: recheck); light "one flat orange wash with no pools"; **spittoons DIFFERENT** ("rocks or burlap sacks"); the clock squat with no crest; the rifle a thin black line; the deer head small; the dressing mirror too narrow; the screen a wardrobe (#1030 r1) |

**Not dressed at all:** the stair hall, the kitchen's lunch counter and shelves, the store room beyond its rack,
the gallery, the upper hall, rooms 4-5's washstands, the yard (no privy, woodpile or empties), the balcony beyond
one bench, the walks beyond their benches, the windows (no curtains, no lettering on the glass).

**Two facts every batch works inside:**
- **Bodies.** Saloon B's ~7,800 members and ~600 prop bodies put the valley near Jolt's 32,768 (#972's count:
  ~31,400 with saloon B in). Every batch counts what it adds; small things go on as a prop's `dress` (drawn, no
  body) or as one GlassProp each; a batch that would pass the guard stops and says so. Members added to `bar` or
  the chairs tip the card-game chair tests (#834): add props as their own kits.
  Sean, 2026-12-06: the body cap has been raised, and #1617 (after the slice) makes a prop one body until
  something touches it (the back bar's bottles, shelves of goods first). Count all the same.
- **Instances and draws.** At night the drawn valley overflowed the shader instance-variable buffer and crashed
  lavapipe facing the barkeep. #1260 fixes it before O1 (Sean, 2026-12-06), with a test that fails a batch past
  80% of the buffer; the gallery view's render CPU is already 5.9 ms (art lane). Every batch reports the bar
  room's draws and the instance count in its PR, and prefers `StaticBatch`ed fixed parts.

## 2. Room by room

Columns: **Why** (a period reference, numbered in §8, or the story); **Part** (what exists in `docs/PARTS.md`: use
or extend, never a second one; *new* where nothing does); **Who** (prop = the prop lab, art, sound, gameplay,
chars = characters); **P** the priority: **A** the friends-and-family build needs it, **B** the slice's polish,
**C** after the slice. **O1-O9** are the batches in §5.

### The porch, walks and balcony (the arrival, CANON S10)

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| The windows lit from inside with half-curtains on brass rods (lower sash), so the street sees heads and lamplight, not the whole room | #810: the first sight of the saloon full, at night; café curtains were the period's window dressing [not yet sourced: O4 checks a period photograph first, or drops them] | *new* `window_curtain` (a ClothProp hung on a rod, `hang_over`) | prop | A | O4 |
| THE NEW OCCIDENTAL in gilt on the corner door's glass and the windows, WINES LIQUORS CIGARS / BILLIARDS-style lines | lettered glass was how a saloon spoke to the street [saloon-design §6: Telluride c. 1900; r12] | `Storefront.gilt` (extend to the corner door's leaves) | art | A | O4 |
| Spittoons on the walk, two | period [r6]; the walk's men spit | `spittoon` (redone in O1) | prop | B | O4 |
| The walk's benches | done (S2) | `wall_bench` | - | - | - |
| A boot scraper by each door, the walk's boards worn and muddy at the doors | the street's mud comes in (FloorMarks) | *new* `boot_scraper` (iron, 2 members) | prop | B | O4 |
| Hitching rails and a trough on both streets | the horses of the men inside | `HitchingRail`, `WaterTrough` (the street dressing #1304 places them) | art | A | O4 (check only) |
| Two chairs and the bench on the balcony; a bottle and glasses left out | men drink up there on a warm night; the balcony is the saloon's, the Balcony Ambush is the hotel's gallery (CANON H14, M19) | `chair`, `wall_bench`, booze kits | prop | C | O8 |
| A chalked board by the door (tonight's game, a dance, "Payday") | the town's notices; free roam's news | `price_board` (U1's, extend: chalk text from data) | prop | B | O5 |

### The bar room

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| **Spittoons redone**: a brass bowl with a flared mouth and a bright rim, one every 4-6 ft along the foot rail and by each table (~10) | DIFFERENT twice ("rocks or burlap sacks"); period: 9 in across, 6 in high [saloon-design §6; r6] | `spittoon` (redo the kit's, the old drawn one) | prop | A | O1 |
| **Towels on hooks along the bar's front**, one every few feet | every period bar photograph [r1, r3]; the barkeep's rag (`barkeep-rag.md`) | `hand_towel` (D1) on a *new* `towel_hook` | prop | A | O1 |
| The work board's grate and orange panels, the slat mat fixed | #987's critic: floating tiles, a ladder | `work_board`, `slat_mat` (fix) | prop | A | O1 |
| The back bar's bottles checked for scale and mixed (heights, glass colours, labels) | #1030 r1 "clones in rows"; #987 "~40 cm, out of scale"; the booze's labels came after: recheck before changing | booze kits (`variant`) | prop | A | O1 |
| **The back bar's mirror reads as glass**: lamps and bottles doubled in it | the brightest place in the room, the period's sparkle [saloon-design §6; r2]; #432's goal | `prop:mirror` (`mirror.gdshader`, `RoomReflections`) | art | A | O3 |
| Two more card tables with chairs (six in the room; #1644 placed them, bare, as the room narrowed: O2 sets them lived-in), set off-square, chairs pushed out at angles, one turned to the bar | "from four to a dozen gambling tables" [saloon-design §6]; the critic: "bare"; free roam's cards need a game to join and one to watch | `card_table`, `chair` | prop | A | O2 |
| **No Law's table** as the night has it: a deck, chips, the stranger's bottle and two glasses, an ashtray or saucer of butts, a lamp between the two men | CANON M2; DESIGN §4's painting (the lamp between you) | exists (S1); `oil_lamp` on the table (art: `lamps.on_tables`) | prop, art | A | O2 |
| **Earl's chair**: the kit chair at No Law's table with an id (`earl_chair`), kicked out and broken by Cody, it stays broken where it fell (W12) | CANON M2; the town points at it the next day | `chair` (`kick`, breaks and stays) | gameplay (the id), prop (placing) | A | O2 |
| The free lunch at the bar's far end: a platter of crackers, a cheese under a glass bell, a pickle jar, cold meat, a mustard pot, a fork in a glass | salted to keep men drinking (DESIGN §11) [r8] | `tin_plate`, `cracker_barrel` (G1); *new* `cheese_bell` (GlassProp), `pickle_jar` (GlassProp) | prop | A | O2 |
| Cigar box and match safe on the bar; a lit cigar's ash on a saucer | CANON identity: "cigars"; smoke is the room's | *new* `cigar_box` (drawn dress), `match_safe` | prop | B | O2 |
| A tab slate behind the bar (chalk) | how a barkeep kept a regular's credit; the drunk's insults can be chalked there (CANON P17) | *new* `slate` (chalk text from data, as `price_board`) | prop, gameplay | B | O5 |
| The liquor licence framed by the till | Colorado towns licensed saloons and the licence hung where it could be seen [r9] | `framed_painting` (paper inside, as #1032's ads) | prop | B | O5 |
| Sawdust on the floor: a thin scatter, heavier along the bar and round the spittoons, swept into the corners | "the sawdust floors of these reeking bar-rooms" (Leadville 1879) [saloon-design §6] | `FloorMarks` (a sawdust kind) or `sawdust_pale` (U's) as a floor layer; not props | gameplay (FloorMarks), art | A | O2 |
| A woodbox and coal scuttle by the box stove, a poker, a dented water kettle on its top | a stove in every room; it's fed all night | *new* `wood_box`, `coal_scuttle`; `tea_kettle` | prop | B | O2 |
| The piano's top: a glass, sheet music, a lamp; the trio's three chairs round it on the first night | CANON S5; #938 | `upright_piano`, `chair`, `oil_lamp`; *new* `sheet_music` (drawn dress) | prop | A | O2 |
| A banjo for the first night's trio | CANON S5, S10: "every sound from someone you can see" | *new* `banjo` (with the fiddle's recipe) | prop | B | O7 |
| Hats and coats on the pegs, more pegs by the side door | men hung them while they drank [r3] | `coat_pegs`, `hat_pegs`, `hat_single` | prop | B | O2 |
| The rifle on pegs read as a rifle; the deer head bigger; the clock's crest | #1030 r1 CLOSE notes | `rifle_pegs`, `deer_head`, `wall_clock` | prop | B | O5 |
| **Pictures and paper on the walls**: "Custer's Last Fight" (CANON S11), the bar-room nude done as the period did, sporting prints, a brewery calendar of 1882, bottle ads | CANON S11; Sean on #1030; walls "nearly empty" (critic) [r10, r11] | `framed_painting`; #1032's `assets/props/paintings/` | prop, Sean picks | B | O5 |
| No arm rail on the bar's top | Sean (#1041): the brass is the foot rail | - | - | - | - |
| No cash register | patented 1879, NCR from 1884: wrong for 1882 Colorado [saloon-design §6] | the `till_drawer` stays | - | - | - |
| No batwing doors, no pressed tin, no bar stools | batwings appear in the 1890s, pressed tin from the late 1880s; men stood at the bar [saloon-design §6; r1] | - | - | - | - |

### The back bar (behind the counter)

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| Lamps on the back bar either side, doubled in the mirror | [saloon-design §6] | `oil_lamp` (the spec's `on_bar` lamps are on the bar: check they read in the mirror) | art | A | O3 |
| Glasses stacked in pyramids and rows on the back bar's counter, upside down on a towel | the period's display [r1, r2] | `shot_glass`, `schooner` as `dress` rows | prop | A | O1 |
| A cigar case (glass-fronted) at the bar's end | [r1, r2] | `showcase` (the store's, extend smaller) | prop | B | O5 |
| A bung starter and a beer pump handle at the work board; the ice box's lid | the beer came up from the cellar [saloon-design §6] | `work_board` (extend: the handles); *new* `bung_starter` | prop | B | O6 |
| Bitters and a bitters bottle with a dasher by the till | cocktails of the period took bitters | `bitters_bottle` (booze) | prop | B | O1 |

### The gaming room and No Law's corner

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| Faro in play: the spade layout with coppers and chips on cards, the dealing box, the case-keeper's abacus, the lookout's chair turned so it reads from the door | the period's main game (DESIGN §11) [r4, r5]; #987's note | `faro_table`, `lookout_stool`, `chip_stacks`; *new* `faro_box`, `case_keeper` (drawn dress) | prop | B | O6 |
| The wheel's dice readable (brighter, fewer, bigger marks) | S2's CLOSE | `wheel_of_fortune` (fix) | prop | B | O6 |
| The gaming room's shaded lamps pooling on the tables, the walls darker | #987's worst view | `hanging_lamp_shaded`; B2's fill | art | B | O3 |
| A poker table with its own lamp | the room's other game | `card_table` | prop | B | O6 |
| A chuck-a-luck cage | a common saloon game [r4] | *new* | prop | C | O9 |
| A billiard table | many mid-grade saloons had one, but it needs a room 14½ x 18½ ft [saloon-design §6]: the gaming room's is for faro | *new* | prop | C | O9 |

### The stair hall, the stage and the dance hall (upstairs)

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| **The second piano on the stage** | CANON S5: "nobody hauls one upstairs"; the sound lane's `set.stage_piano` already expects it | `upright_piano` | prop | B | O7 |
| Bunting and a flag over the hall for Payday | the hurdy-gurdy engraving [saloon-design §6] | *new* cloth (ClothProp, `hang_over`) | prop | C | O9 |
| A water bucket and dipper by the door, a slop pail | dancers drink water | `zinc_pail`, `tin_cup` | prop | B | O7 |
| Benches round the walls | done (S2) | `wall_bench` | - | - | - |
| A sign: DANCES 25¢ or the like, a ticket box at the hall's door | the dance hall's trade [r7] | `price_board`; *new* `ticket_box` | prop | B | O7 |
| The footlights' look | #941 (the critic: tin buckets) | `footlight` | prop | C | O9 |
| The stage's painted drop's picture | #902: plain canvas until Sean OKs one | `PaintedDrop` | Sean picks | C | O9 |
| The stair hall: a lamp, a spittoon, a notice or two on the wall | its own door from the side street | `spittoon`, `framed_painting` | prop | B | O7 |

### The office (over the corner door)

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| **The strongbox redone** (an iron box with straps, a hasp, a padlock) | DIFFERENT ("a steamer trunk") | `strongbox` (fix) | prop | B | O7 |
| The desk's ledgers and inkstand read; papers, a letter press | S3's CLOSE; the barkeep sells what he hears (CANON P14): his book is a thing to find | `owner_desk`, `ledger_book`, `ink_set` | prop | B | O7 |
| The grate in the floor over the card tables, with a chair by it | the identity's clue; he listens | a clue in `identity.clues` only, no member built: a grate in the office floor (spec) | art | B | O7 |
| A small safe | a saloon's takings overnight [r9] | *new* `safe` (iron, heavy: one body) | prop | C | O9 |

### The rooms let upstairs (3-5) and the dressing room (6)

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| Washstand sets for rooms 4 and 5; a chair, a peg rail and a small mirror a room | S3 placed room 3's only | `washstand`, `wash_basin`, `wash_pitcher`, `chair`, `hat_pegs` | prop | B | O7 |
| The beds made, used: a sag, a turned-back blanket, a carpet bag | S3's CLOSE ("clean and new") | `plank_bed`, `iron_cot` (bedding) | prop | B | O7 |
| The dressing room's mirror wider, the screen lower | #1030 r1 CLOSE | `dressing_mirror`, `dressing_screen` | prop | C | O9 |

### The kitchen and lunch counter, the store room, the cellar

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| The lunch counter's crockery, coffee pot, skillet, a bread board | the free lunch is cooked here | `shelves`, `coffeepot`, `skillet`, `tin_plate`, `tin_cup` | prop | B | O6 |
| Cases of bottles (S brands stencilled), empties going back in their cases | the store room is the bar's stock [r9] | `crate`, `case_row` (G's), booze cases | prop | B | O6 |
| The racks' kegs lit and banded (hoops dark iron, staves wood), the upper tiers part-full | S2/S3's CLOSE notes | `beer_keg_side`, `keg_rack` (fix) | prop | B | O6 |
| Ice: a block or two in sawdust in the cellar, ice tongs | beer kept cool; natural ice by rail [r8] | `ice_bin`, `ice_tools` (U's) | prop | B | O6 |
| A mop, bucket and broom by the store room's door | the barkeep mops (`barkeep-rag.md`, #293 parked) | `mop`, `mop_bucket`, `broom` | prop | B | O6 |
| A hand lantern on a nail at the cellar's stair head | the cellar has no window | `iron_lantern` (U's) | prop | B | O6 |

### The back yard and privy

| Item | Why | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- |
| **The privy**, a two-holer at the yard's back corner, a path worn to it | every lot had one [r9]; DESIGN §8: it can be blown up | the farmhouse's `outhouse` / the jail's `privy` spec kind (use) | art (spec) | B | O6 |
| A woodpile against the back fence, a chopping block and axe | two stoves and a range burn all winter | the homestead's `woodpile` (use) | art (spec), prop | B | O6 |
| The empties: barrels, crates, kegs on their sides, broken bottles, an ash pile | a saloon's yard [r9] | `whiskey_barrel`, `crate`, `beer_keg_side`, `floor_litter` | prop | B | O6 |
| A slop barrel by the kitchen's door | | `water_barrel` (extend: dark contents) | prop | C | O9 |

## 3. Lived-in, not new

The building is a year old (`identity.age_and_repair`: "the paint new, the floor already worn pale from the corner
door to the bar"), so it is **worn by use, not by age**: one year of the busiest room in town. The marks come from
the material-layers system (`docs/briefs/material-layers.md`), set by numbers in saloon B's spec, never as one-off
decals painted for a view. The plan's part is the numbers and the list; art's M-steps draw them.

**Saloon B's `use` (for M5; per room where it differs):**

| Room | traffic | smoking | damp | clean | Why |
| --- | --- | --- | --- | --- | --- |
| bar room | 1.0 | 0.9 | 0.15 | 0.5 | open from morning to the small hours; swept daily, never scrubbed |
| gaming room | 0.6 | 1.0 | 0.1 | 0.4 | the smokiest room: men sit for hours |
| kitchen | 0.6 | 0.3 | 0.4 | 0.6 | grease round the range |
| store room | 0.4 | 0.1 | 0.3 | 0.3 | kegs rolled; beer spilled |
| cellar | 0.3 | 0 | 0.8 | 0.2 | stone and ice melt |
| dance hall | 0.7 | 0.6 | 0.1 | 0.5 | Saturdays hard, the rest quiet |
| office, rooms | 0.2 | 0.4 | 0.1 | 0.7 | |

**Sources** (layer 6): the box stove, every hanging lamp (their `smoky`), the cookstove, and the bar's drinkers'
and the card tables' seats as smokers' spots. **Openings**: the corner door, the side door, the back door, each
window's sill.

**What the layers should show here** (the judges' checklist):
- **Floor** (M3, #964): the path pale and abraded from the corner door to the bar and along the foot rail, a
  darker band under the rail where boots stand, spill rings and tobacco stains round the spittoons, sawdust in the
  corners (FloorMarks), the dance floor scuffed in a ring.
- **The bar** (M3, layers 3-4): the top's varnish polished where elbows lean and worn through at the corners,
  glass rings, a cigar burn or two; the foot rail bright on top where boots rest (`identity.clues`), dull below;
  the front's lower panels kicked.
- **Walls** (M2, #1556): tobacco yellowing over the upper wall and the ceiling's joists, strongest over the card
  tables and the stove; grease at shoulder height along the wall where men lean; a dark halo over each lamp; the
  wainscot's cap rubbed.
- **Furniture** (M3): the card tables' baize worn pale at the dealer's place and the edge; chairs' rungs worn by
  boots; the piano's keys yellowed.
- **Repairs of one year** (layer 8, `PastStains` as the undertaker's, data not decals): a cracked pane puttied or
  patched with tin, a split board in the floor nailed over with a strip, an old bullet hole in a joist from a
  night nobody talks about, initials cut in a table's edge.
- **The story's marks are made in play, not painted:** the murder's hole is `ShotHoles` (#1495) where Cody's ball
  goes, Earl's blood is `FloorMarks` (the barkeep mops it, the stain stays in the boards), Earl's chair stays
  broken where it fell (W12, the kit chair). What the dressing must give: the ids (`earl_chair`, `no_law_table`)
  and nothing in the way of those marks being seen the next evening (a regular tells it, #1495).

## 4. Light and sound, so dressing and those systems agree

**Light** (bounce-light B2, #1611, art): each room's fill comes from its own lamps, so a room is only as lit as
its fixtures. The lamps the spec has (`lamps`): the bar room's 6 hanging lamps from the dance floor's joists, 2 on
the bar, 4 reflector lamps (the card tables' windows, over the piano, the bar's back door, the front); the gaming
room's 2 shaded lamps and 2 reflectors; one reflector in the kitchen, the store room, the stair hall, the office,
each let room, the wing, the gallery and two in the upper hall; the dance hall's 2 hanging lamps and 3 reflectors;
the stage's 5 footlights; the dressing room's table lamp; 4 on the walks outside. **No batch adds a light without
art's word** (S5's rule: more sconces are more lights for nothing). What dressing owes the light:
- the back-bar lamps and the mirror placed so the doubling shows from the door and from No Law's seat (O3);
- the table lamp on No Law's table if art takes it (O2; `lamps.on_tables` is off today);
- nothing hung in front of a lamp or a window; the curtains (O4) cover the lower sash only, so the street still
  sees the lamps and the day still comes in;
- the cellar's lantern (O6) is a prop; the cellar's light is art's (B1's `light.bounce` for saloon B's cellar).
Daylight: the bar room by day was "murky, the sun's shafts not reaching in" (#987): B2's `window_day` and #1576
(dust in the sunlight indoors) are art's; dressing keeps the windows' sills clear.

**Sound** (the sound lane, `docs/parts/sound.md`, #810): no crowd bed: every voice and laugh from someone you can
see. So every sound in the room has a prop at its place:
- **the upright piano** in the bar room (9.8, 12.3; #1644, 12.4 before the narrowing) and **the stage's piano** (O7) for `set.stage_piano`; the
  fiddle on the stage, the banjo (O7) and the trio's chairs by the bar room's piano (O2);
- **glass**: shots, schooners and bottles are GlassProps (they clink, set down, break); the stacked rows are drawn
  dress (no sound) except those in reach;
- **spittoons**: the ring of a hit (and a miss on the floor): the spittoon's sound is the sound lane's, its places
  are O1's;
- **the clock's tick** (WallClock), **the stove's tick and the door of its firebox**, **the wheel's flapper** on
  its pegs (O6: the wheel spins only if gameplay gives it a use), **chips and the faro box**, **chairs scraping**
  (the kit chair), **boots on boards** (exists), **the curtain's pulley** (CANON S8);
- the arrival (#810): the sound building down the street comes through the windows and the corner door: the
  curtains are cloth (they muffle nothing in the sound model; say so if the sound lane wants them to).

## 5. The batches, in order (about a session each)

Each batch: software renders (`experiments/prop_lab/saloon/place_views.gd`, one view per command, ~6-9 min) beside
the undertaker's benchmark (`experiments/building_lab/undertaker/results/2026-12-06_cellar_bounce/sheet.jpg` and U12's
renders) and the period references (§8, links only); the blind critic (a fresh sub-agent, `tools/critic.py`), **two
rounds at most, then merge what passed or ask Sean**; bodies, draws and the instance count in the PR; the tests
(`test_building_saloon_b`, `--only=card_game`, `test_valley_folk`); a status entry. One GPU sheet of the bar room at
night and by day closes the building's week (#953), its cost in the status entry. The model line: Sonnet 5.5
medium for prop batches by the recipe; Opus 5.5 medium where it says.

| # | What | P | Lane, model | Waits on |
| --- | --- | --- | --- | --- |
| **O1** | **The opening critic and the bar's own props** (after #1260). Render the bar room on main (bar_night, bar_day, back_bar_night, aisle_night, well_night) and run the blind **placement critic** against the undertaker's benchmark (#953's opening list of fixes). Then: the spittoon redone and placed along the rail (~10); towel hooks and towels on the bar front; the work board's grate and the slat mat fixed; the back bar's glasses in rows and pyramids (dress); the bottles checked for scale and mix. Round 2 on the bar. | A | prop, Sonnet medium | #1260 |
| **O2** | **The bar room full.** Two more card tables and chairs set lived-in; No Law's table set for the night (`earl_chair` id with gameplay); the free lunch; the piano's top and the trio's chairs; the stove's woodbox, scuttle, kettle; hats on pegs; the sawdust (FloorMarks with gameplay); the Free Press (§6). | A | prop (+ gameplay's ids), Sonnet medium | O1 |
| **O3** | **The bar room's light and wear (art).** The back bar's mirror reading as glass (#432's goal) under B2; the lamps doubled in it; saloon B's `use` numbers (§3) into the spec; M2's walls and M3's floor judged in the bar room and gaming room. | A | art, Opus medium | B2 (#1611), M2 (#1556), M3 (#964) |
| **O4** | **The arrival: the porch and windows at night.** Half-curtains on the windows; the gilt lettering on the corner door and windows; boot scrapers; spittoons on the walk; the street dressing checked at the corner (rails, trough). Judged from Main Street at 21:45 walking in (#810's view). | A | prop and art, Sonnet medium | O1's spittoon |
| **O5** | **The walls' pictures and paper** (#1030 steps 7-8): the paintings and ads Sean picks (#1032), "Custer's Last Fight", the licence, the calendar, the chalk board and the tab slate, the Winnipeg deeds (§6); the rifle, deer head and clock's CLOSE notes. | B | prop, Sonnet medium | #1032 (Sean picks) |
| **O6** | **The gaming room and the back of house.** Faro in play, the wheel's dice, a poker table; the kitchen, the store room's cases, the kegs' CLOSE notes, ice, mop and broom, the cellar's lantern; the yard (privy, woodpile, empties); the Drewry crate (§6). | B | prop (+ art's privy spec), Sonnet medium | O2 |
| **O7** | **Upstairs.** The stage's piano, the water bucket, the dance sign and ticket box, the banjo; the office's strongbox redone, ledgers, the grate built (art's spec); rooms 4-5's sets, beds used; the stair hall; the trade blanket (§6). | B | prop, Sonnet medium | O2 |
| **O8** | **The week's close.** The GPU sheet (bar room night and day, gaming room, the arrival) beside the undertaker's; the critic's tier; Sean's approval. | A | art, Sonnet medium | O1-O4 (B batches may follow it) |
| **O9** | **After the slice.** The footlights (#941), bunting, the painted drop, a chuck-a-luck cage, a billiard table if a room allows, a safe, the balcony's chairs, the dressing room's notes, the stage acts' props (#874), Payday's crowd (#972), the Red River cart wheel (§6). | C | prop | the slice |

**What Sean must pick, and when:**
- **The paintings and ads** (#1032, a session with him, one picture at a time): before O5. Not before O1.
- **The wording on the glass and the boards** (the gilt lines on the windows, the dance hall's sign, the chalk
  board): proposed in O4's and O5's PRs as a short list, his tap on the PR; nothing in O1-O3 needs it.
- **The stage's painted drop** and **the pronghorn** (a paid Rodin call: on hold, nothing bought, #1557): after
  the slice.
- No pick is needed before O1, so no `waiting on Sean` issue is opened with this brief.

## 6. Winnipeg nods (Sean, 2026-12-06)

A handful of period-correct nods to Winnipeg, where Sean serves. Each is checked against a source (linked) and
placed where an 1882 Colorado saloon could believably have it: Winnipeg was joined to St. Paul by rail from
December 1878 (the Pembina Branch, [w1]) and by Red River steamboats since 1859 [w2], and from St. Paul a man or
a crate reached Colorado by rail. The canon already has one Winnipeg man in town: **Claude Bérubé** came "to Winnipeg
with the Manitoba boom" before freighting his press here in 1880 (CANON P16), so the nods have a reason to be
here. **Nothing names a real private person; Louis Riel is left out.** Lines go to the town's script list for
Sean's Script OK (#1150; #1385 is No Justice's), never as new recorded text.

| Nod | Checked | Where, and why it's believable | Part | Who | P | Batch |
| --- | --- | --- | --- | --- | --- | --- |
| A crate stencilled **E. L. DREWRY, REDWOOD BREWERY, WINNIPEG** | Drewry came to Winnipeg in 1877 to run the Redwood Brewery and owned it within four years [w3, w4] | the store room or the yard's empties, **reused**: a traveller's goods came in it (his beer reaching Colorado isn't shown by any source, so no Drewry bottles behind the bar) | `crate` (a stencil on its face: the booze's cask stencil way) | prop | B | O6 |
| A torn, folded **Manitoba Free Press** | founded by W. F. Luxton and J. A. Kenny, first regular issue 30 Nov 1872, daily from 1874 [w5, w6] | on a chair by the stove or the reading shelf, among Denver papers: a regular's or Bérubé's, months old | *new* `newspaper` (drawn dress; masthead text from data, the same kit as the Clarion's if one is made) | prop | B | O2 |
| **Winnipeg town-lot deeds** pinned up as a joke over the bar's end | the boom ran from mid-1881 and stopped suddenly in the spring of 1882; about one speculator in twenty made money [w7, w8] | a framed or nailed paper, beside the licence: the barkeep's joke on a customer who paid him in them | `framed_painting` (paper inside, as #1032's ads) | prop | B | O5 |
| A **striped wool trade blanket**, no maker's mark | wool blankets were the fur trade's main good; striped "point" blankets from about 1780 [w9] | on a let room's bed or the drifter's bedroll | `folded_blanket` / the bed's Blanket (a stripe in its paint) | prop | C | O7 |
| A **Red River cart wheel** out back | the cart's wheels were all wood (elm hub, ash or oak rim, dished spokes), no iron; they squealed [w10, w11] | leant on the yard's fence among the empties: brought down from the north on a cart and left. **Not as a chandelier:** the wagon-wheel chandelier is a later rustic look and the bar room's lamps are hung (§4) | *new* `cart_wheel` (`wagon_wheel` extended: no iron tyre, dished) | prop | C | O9 |
| **The drifter** who lost his shirt in the boom: "Bought a corner lot at Portage and Main. Corner of nothing and mud." | Portage and Main was the crossing of two cart trails, its streets famous for mud in the 1870s [w12, w7] | a bark in the bar room; the drifter (CANON P18) or a nameless man. His card is a proposal (people.json): Sean's Person OK | - | gameplay (script) | B | script list |
| **A retired Winnipeg constable**, drinking quietly | Winnipeg's police from February 1874 (a chief constable and two constables at first) [w13] | a nameless regular at the bar's end, a nod not a cameo: a line or two only if spoken to ("Kept the peace in Winnipeg, once. Mostly kept it from drowning in the mud.") | - | gameplay (script) | C | script list |
| **Talk of the CPR pushing west** | 1882's season laid over 418 miles of the CPR's main line across the prairie, 5,000 men out of Brandon [w14, w15] | overheard at the tables (things overheard): "They say the Canadian road laid four hundred mile this year." | - | gameplay (script) | B | script list |

## 7. The open issues, and what each becomes

| Issue | Becomes |
| --- | --- |
| #1030 (S5's walls, steps 7-8) | **O5**; it stays the O5 issue, its handover updated when #1032 lands |
| #1032 (paintings with Sean) | kept: the picking session, before O5 |
| #948 (S4: bentwood chair, strongbox, CLOSE notes) | folded: the spittoon and the bar's notes into **O1**, the kegs' into **O6**, the strongbox and the bed's into **O7**; the `bentwood_chair` only if a batch places one (none does); closed as covered |
| #941 (the footlight; the stage's props) | kept, after the slice: **O9** (the placing is done, #976) |
| #432 (the back bar's woodwork, a mirror that reads as glass; parked) | folded into **O3** (art, under B2); closed as covered |
| #364 (light pass round 3; parked) | closed as covered: the real look, B2 and M2 replace it; the seated man's hat isn't dressing |
| #874 (variety acts on the stage; idea) | kept, after the slice: its props are in **O9** |
| #1459 (the saloon's combat faults) | kept, gameplay's: structures and shots, not dressing; dressing adds nothing to the walks that breaks with them |
| #1260 (instance buffer overflow at night) | kept, in the slice (Sean, 2026-12-06): it runs **before O1**, cutting the per-object shader settings so saloon B at night renders and turns, with a test that fails past 80% of the buffer; every batch then stays under it |
| #972 (Payday's crowd bench) | kept, gameplay's, after the slice: **O9**. Note: CANON S4 moved the floor's fall to the Silver Spike, but `saloon_b.json` still carries `sabotage` and #972 benches saloon B's dance hall; U10 (where the band plays) is open: Sean's |
| #810 (the first time in the saloon) | kept, the slice: the arrival's dressing is **O4**, the trio's place **O2**, the sound gameplay's and the sound lane's |

## 8. Period references (links only; no images in the repo)

The research of 2026-11-09/10 (`docs/briefs/saloon-references.md`, `saloon-design.md` §5-§6, its credited period
pictures) stands; these add to it for the dressing.

Checked 2026-12-06 (each URL opened through its record; the Denver Public Library, History Colorado, HathiTrust
and Project MUSE weren't reachable from the session, so none of theirs is listed). Dates are the item's own: a later
one is for layout or practice, not fixtures.

- [r1] Bars and back bars: [a saloon interior, four men behind the bar (LOC, undated, Connecticut)](https://www.loc.gov/pictures/item/2002718308/); [the Crystal Palace, Tombstone, "original bar" (FSA 1938; building c. 1878)](https://www.loc.gov/pictures/item/2017770579/); [Delmonico wine and beer saloon and billiard hall, Terre Haute (1874)](https://www.loc.gov/pictures/item/2022654668/): the mid grade.
- [r2] [The Grecian Bend, South Pass City (HABS WY)](https://www.loc.gov/pictures/item/wy0080/): bar, back bar, stove (an 1889 building); [the Crystal Saloon, Virginia City (HABS NV, 1940)](https://www.loc.gov/pictures/item/nv0080/).
- [r3] [Harry Johnson, *New and Improved Bartender's Manual* (New York, 1882)](https://archive.org/details/harryjohnsonsnew00john): the bar's tools and towels in the very year; [Jerry Thomas, *Bar-Tenders' Guide* (1862)](https://archive.org/details/bartendersguide01thom); [A. V. Newton, *The Saloon Keeper's Companion* (1875)](https://archive.org/details/saloonkeeperscom00newt_0).
- [r4] [Faro (Wikipedia)](https://en.wikipedia.org/wiki/Faro_(card_game)): the layout, the case-keeper, gaffed boxes, the tiger in the window; [Peck & Snyder's games price list (1873)](https://archive.org/details/pecksnydersencyc00peck): chips, dice, cards as sold.
- [r5] [A surviving faro table, the Bird Cage, Tombstone (FSA 1940)](https://www.loc.gov/pictures/item/2017786403/); [dealing faro, Las Vegas (1940)](https://www.loc.gov/pictures/item/2017779951/): layout, box and case-keeper in use (late; practice only).
- [r6] [Spittoon (Wikipedia)](https://en.wikipedia.org/wiki/Spittoon): standard saloon furniture in the late 1800s (no count per saloon found; saloon-design §6's spacing is read off photographs).
- [r7] [The Bird Cage Theatre (HABS AZ)](https://www.loc.gov/pictures/item/az0021/), its [proscenium and painted curtain](https://www.loc.gov/pictures/item/az0021.sheet.00003a/) (opened Dec 1881); [Leadville, a dance-house on State Street (Leslie's, May 1879)](https://www.loc.gov/pictures/item/2021650796/); [Virginia City's hurdy-gurdy girls (Harper's, 1865)](https://www.loc.gov/pictures/item/2007675444/).
- [r8] [Free lunch (Wikipedia)](https://en.wikipedia.org/wiki/Free_lunch): with a drink bought, common from about 1870; [T. L. Hiles, *The Ice Crop* (1893)](https://archive.org/details/icecrophowtohar00hilegoog) and [Ice trade (Wikipedia)](https://en.wikipedia.org/wiki/Ice_trade): natural ice in sawdust, by rail.
- [r9] Back of house and inventories: [Elliott West, *The Saloon on the Rocky Mountain Mining Frontier* (1979)](https://archive.org/details/saloononrockymou0000west) (borrow-only; not read this session: the licence, the safe and the privy want a line from it before O5-O7 build them); [an itemised bar-fixtures auction, Bath (1883)](https://archive.org/details/frick-31072001946583): counter, show case, eight-day clock (an English pub); [B. A. Stevens, *Billiard and Bar Supplies, Saloon Fittings* (1894)](https://archive.org/details/CatalogueOfBilliardAndBarSuppliesSaloonFittingsFurnitureAndGeneral); [a hardware dealer's bar fixtures, lamps, mirrors and coal oil (Carson City, 1879)](https://www.loc.gov/resource/sn86076999/1879-07-23/ed-1/?sp=2); [saloon fixtures hauled by wagon to a new town (Custer, 1885)](https://www.loc.gov/resource/sn97065762/1885-05-30/ed-1/?sp=4).
- [r10] Brewery prints: [Schlitz lager (c. 1878)](https://www.loc.gov/pictures/item/2018694613/), [F. Heim & Bro. lager (c. 1880)](https://www.loc.gov/pictures/item/2005694433/), [Gambrinus by a keg (1884)](https://www.loc.gov/pictures/item/2018694429/); breweries backing saloons from the early 1880s ([Western saloon, Wikipedia](https://en.wikipedia.org/wiki/Western_saloon)).
- [r11] Whiskey labels: [Old Crow (c. 1870)](https://www.loc.gov/pictures/item/99403793/), [Bininger's Old Kentucky Bourbon (c. 1860)](https://www.loc.gov/pictures/item/99403779/): the tone of saloon art.
- [r12] [Leadville, a billiard saloon's sawdust floor slept on at two bits a night (Leslie's, June 1879)](https://www.loc.gov/pictures/item/2021650804/); billiards: [H. W. Collender, *Standard American Billiard Tables* (1876)](https://archive.org/details/standardamerican00hwco).

**Facts the batches use:** sawdust floors (r12); no cash register (Ritty 1879, rare by 1882: [Cash register](https://en.wikipedia.org/wiki/Cash_register)); **no "Brunswick-Balke-Collender" nameplate** on anything (the name begins in 1884: [Brunswick Corporation](https://en.wikipedia.org/wiki/Brunswick_Corporation)); fixtures bought from Western hardware stores and moved town to town, so a used, repaired back bar is right (r9); beer often at room temperature off the racks, ice where the town had it (r8); a tiger picture in a window for faro (r4: a B item for O4 if Sean likes it); "Custer's Last Fight" as Anheuser-Busch printed it is 1896: on the wall by Sean's word (CANON S11, W7: a few years past 1882 is fine).

**Winnipeg (§6):**
- [w1] [Manitoba History: Commemorating the First Railway in Western Canada](https://mhs.mb.ca/docs/mb_history/58/firstrailway.shtml): the Pembina Branch's last spike, 3 Dec 1878; St. Paul to Winnipeg (St. Boniface) by rail.
- [w2] [MNopedia: Red River Steamboats](https://www.mnhs.org/mnopedia/search/index/thing/red-river-steamboats): steamboats linked St. Paul and Winnipeg from 1859.
- [w3] [Memorable Manitobans: Edward Lancaster Drewry](https://mhs.mb.ca/docs/people/drewry_el.shtml): in Winnipeg from May 1877, the Redwood Brewery.
- [w4] [Manitoba Heritage Council plaque](https://www.gov.mb.ca/chc/hrb/plaques/plaq0301.html): came in 1877 to run the Redwood Brewery, owned it within four years.
- [w5] [MHS: Manitoba Free Press](https://mhs.mb.ca/docs/business/freepress.shtml) and [w6] [The Canadian Encyclopedia: Winnipeg Free Press](https://www.thecanadianencyclopedia.ca/en/article/winnipeg-free-press): Luxton and Kenny, 1872, a weekly, daily from 1874.
- [w7] [Manitoba History: The Great Winnipeg Boom](https://mhs.mb.ca/docs/mb_history/53/greatwinnipegboom.shtml): the boom and its sudden stop in the spring of 1882.
- [w8] [After the real estate bubble burst (Winnipeg Real Estate News)](https://www.winnipegregionalrealestatenews.com/publications/real-estate-news/444): June 1881 to mid-April 1882; few made money.
- [w9] [The Canadian Encyclopedia: Hudson's Bay point blanket](https://thecanadianencyclopedia.ca/en/article/hudson-s-bay-point-blanket): blankets as the trade's main good, points from about 1780 (the nod is a generic striped blanket, no brand).
- [w10] [MHS: The Red River Carts](https://www.mhs.mb.ca/docs/pageant/14/redrivercarts.shtml) and [w11] [The Canadian Encyclopedia: Red River cart](https://thecanadianencyclopedia.ca/en/article/red-river-cart): wood and hide, no iron, the squeal.
- [w12] [Heritage Winnipeg: Portage and Main](https://heritagewinnipeg.com/blogs/portage-and-main/): the crossing of two cart paths; the streets' mud.
- [w13] [Winnipeg Police Service: History of the WPS](https://www.winnipeg.ca/police/about-us/museum/history-wps): the force from February 1874.
- [w14] [MHS: A Short History of Brandon Railways](https://www.mhs.mb.ca/docs/features/brandonrailways/index.shtml): Brandon the CPR's construction headquarters in 1882.
- [w15] [Building Through The Prairies](https://canadaehx.com/2021/09/23/building-through-the-prairies): 5,000 men and 1,700 teams west from Brandon in 1882.
- Checked and **kept out**: Drewry beer sold in Colorado (no source), a wagon-wheel chandelier (a later look), Riel (Sean: leave out).

## How it's judged overall

Done when the critic places the bar room a tier above where it stands at O1's opening (the undertaker's
"larger indie" is the bar; #953: a tier up), the A items are in, and Sean approves O8's sheet. The B items are
the slice's polish, in the batches' order as sessions allow; C waits for the slice to ship.
