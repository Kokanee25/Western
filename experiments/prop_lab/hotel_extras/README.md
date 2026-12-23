# ChatGPT's hotel extras, days 11 to 29, reviewed and brought in (#2178, part B)

Sean's extras for the hotel (master chat, 2026-12-22), made by ChatGPT and handed over on `chatgpt/hotel-day11` to
`chatgpt/hotel-day29` (the commits reviewed: `refs.json`): 59 props. Reviewed by the standing rule (#2030;
`docs/briefs/chatgpt-assets.md`; the import checklist at the end of `docs/briefs/buildings/hotel-chatgpt.md`).
Days 30 on were pushed after the import had begun (2026-12-22, 15:24 UTC): they wait for a follow-up.

Nothing on those branches is merged: they hold the .blend files, LOD1s, normal maps and previews, so keep them. This brings in
what passed: each model's shapes, its two maps at the size the game draws, and a kit file written from its named pieces.

    python3 experiments/prop_lab/hotel_extras/integrate.py [--check]   # models, maps and kit files (props.py is the table)
    python3 experiments/prop_lab/hotel_extras/places.py                # their places: into the hotel's plan and its dressing
    python3 tools/props/building_plan.py hotel                         # then the plan's documents
    python3 experiments/building_lab/hotel/make_spec.py                # and the hotel's spec
    godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --only=hotel_props
    godot --headless --fixed-fps 60 -s res://experiments/prop_lab/hotel_extras/memory.gd
    xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/prop_lab/hotel_extras/render.gd -- --out=DIR [--extra=DIR]

## The verdicts: 51 in, 4 to fix, 4 held for Sean, none dropped

Every one is within 5 mm of its README's size, stands on its origin, has its named pieces and Grain_ empties, and touches only
its own folder; no README cites a paid or licensed file. Sizes are width x depth x height in cm; triangles are LOD0's.

| Day | ChatGPT's id | Verdict | Kit id | Size | Triangles | Kind |
| --- | --- | --- | --- | --- | --- | --- |
| 11 | hotel_safe | **in** | `hotel_safe` | 67 x 67 x 96 | 4,512 | **simple body**, one member |
| 11 | hotel_tariff | **in** | `hotel_tariff` | 79 x 7 x 104 | 3,152 | **dressing**, one member |
| 12 | dining_chair | **in** | `dining_chair` | 43 x 48 x 87 | 4,108 | **structure**, 14 members |
| 12 | covered_dish | **in** | `covered_dish` | 37 x 27 x 15 | 2,384 | **simple body**, metal or leather, dents and holes |
| 12 | silver_castor | **in** | `silver_castor` | 18 x 18 x 42 | 2,680 | **simple body**, glass or china, shatters |
| 13 | parlour_mantel | **in** | `parlour_mantel` | 168 x 32 x 119 | 6,492 | **dressing**, 6 members |
| 13 | fire_irons | **in** | `fire_irons` | 20 x 20 x 58 | 3,428 | **simple body**, metal or leather, dents and holes |
| 14 | mantel_clock | **in** | `mantel_clock` | 30 x 14 x 25 | 1,860 | **simple body**, one member |
| 14 | fire_screen | **in** | `fire_screen` | 84 x 9 x 61 | 3,472 | **simple body**, metal or leather, dents and holes |
| 14 | bronze_ornaments | **in** | `bronze_ornaments` | 19 x 14 x 24 | 1,460 | **dressing**, metal or leather, dents and holes |
| 15 | china_cabinet | **in** | `china_cabinet` | 107 x 41 x 221 | 6,760 | **structure**, 16 members |
| 15 | porcelain_group | **in** | `porcelain_group` | 33 x 20 x 25 | 2,212 | **simple body**, glass or china, shatters |
| 16 | silver_tea_service | **in** | `silver_tea_service` | 61 x 37 x 22 | 2,776 | **simple body**, metal or leather, dents and holes |
| 16 | cake_stand | **in** | `cake_stand` | 36 x 20 x 22 | 2,652 | **simple body**, metal or leather, dents and holes |
| 17 | dressing_screen | **in** | `hotel_screen` | 188 x 39 x 187 | 4,308 | **simple body**, one member |
| 17 | travelling_trunk | **in** | `hotel_trunk` | 83 x 44 x 57 | 4,028 | **simple body**, one member |
| 18 | bed_linen | **in** | `bed_linen` | 142 x 180 x 34 | 5,884 | **dressing**, one member |
| 18 | bedside_cabinet | **in** | `bedside_cabinet` | 41 x 42 x 86 | 4,436 | **simple body**, one member |
| 19 | service_annunciator | **in** | `service_annunciator` | 73 x 14 x 69 | 5,452 | **dressing**, one member |
| 20 | sewing_case | **in** | `sewing_case` | 16 x 17 x 16 | 2,868 | **simple body**, metal or leather, dents and holes |
| 21 | square_piano | **in** | `square_piano` | 223 x 118 x 96 | 8,552 | **structure**, 13 members |
| 21 | piano_stool | **in** | `hotel_piano_stool` | 37 x 37 x 54 | 3,452 | **simple body**, one member |
| 22 | ore_cabinet | **in** | `ore_cabinet` | 110 x 110 x 183 | 6,822 | **structure**, 19 members |
| 22 | parlour_palm | **in** | `parlour_palm` | 130 x 132 x 205 | 9,936 | **simple body**, one member |
| 22 | tall_clock | **in** | `tall_clock` | 52 x 29 x 221 | 6,356 | **simple body**, one member |
| 23 | parlour_rug | **in** | `parlour_rug` | 107 x 160 x 1 | 4,804 | **dressing**, one member |
| 23 | stair_runner | **in** | `stair_runner_step` | 127 x 302 x 243 | 9,340 | **dressing**, one member |
| 23 | bracket_lamp | **in** | `bracket_lamp` | 18 x 32 x 42 | 3,248 | **dressing**, glass or china, shatters |
| 23 | velvet_curtains | **in** | `velvet_curtains` | 218 x 24 x 297 | 9,866 | **dressing**, one member |
| 24 | toilette_boxes | **in** | `toilette_boxes` | 21 x 19 x 7 | 1,696 | **simple body**, glass or china, shatters |
| 24 | wash_set | **in** | `wash_set` | 40 x 40 x 28 | 2,888 | **simple body**, glass or china, shatters |
| 24 | chamber_pot | **in** | `hotel_chamber_pot` | 29 x 24 x 22 | 2,824 | **simple body**, glass or china, shatters |
| 24 | warming_pan | **in** | `warming_pan` | 110 x 27 x 9 | 1,172 | **simple body**, metal or leather, dents and holes |
| 24 | copper_bath | **in** | `copper_bath` | 168 x 61 x 48 | 3,404 | **structure**, 4 members |
| 25 | wine_cooler | **in** | `wine_cooler` | 24 x 20 x 36 | 2,656 | **simple body**, metal or leather, dents and holes |
| 25 | wine_goblet | **in** | `wine_goblet` | 8 x 8 x 16 | 1,436 | **simple body**, glass or china, shatters |
| 25 | cut_decanter | **in** | `cut_decanter` | 13 x 13 x 31 | 2,964 | **simple body**, glass or china, shatters |
| 25 | ice_pitcher | **in** | `ice_pitcher` | 28 x 22 x 46 | 2,360 | **simple body**, metal or leather, dents and holes |
| 26 | soup_tureen | **in** | `silver_soup_tureen` | 42 x 26 x 25 | 2,212 | **simple body**, metal or leather, dents and holes |
| 26 | napkin_ring | **in** | `napkin_ring` | 20 x 6 x 4 | 1,428 | **simple body**, metal or leather, dents and holes |
| 26 | fruit_compote | **in** | `fruit_compote` | 22 x 22 x 27 | 2,504 | **simple body**, glass or china, shatters |
| 27 | bedside_lamp | **in** | `hotel_bedside_lamp` | 14 x 14 x 48 | 2,604 | **simple body**, glass or china, shatters |
| 27 | inkstand | **in** | `inkstand` | 18 x 11 x 11 | 1,876 | **simple body**, glass or china, shatters |
| 27 | scent_bottle | **in** | `scent_bottle` | 11 x 5 x 11 | 1,464 | **simple body**, glass or china, shatters |
| 27 | dressing_pair | **in** | `dressing_pair` | 18 x 29 x 4 | 2,980 | **simple body**, metal or leather, dents and holes |
| 28 | brass_spittoon | **in** | `brass_spittoon` | 21 x 21 x 15 | 2,500 | **simple body**, metal or leather, dents and holes |
| 28 | door_furniture | **in** | `door_furniture` | 7 x 8 x 22 | 1,988 | **simple body**, metal or leather, dents and holes |
| 29 | gladstone_bag | **in** | `gladstone_bag` | 49 x 25 x 33 | 2,464 | **simple body**, metal or leather, dents and holes |
| 29 | hat_case | **in** | `hat_case` | 36 x 31 x 25 | 2,588 | **simple body**, metal or leather, dents and holes |
| 29 | coal_scuttle | **in** | `coal_scuttle` | 32 x 50 x 47 | 2,496 | **simple body**, metal or leather, dents and holes |
| 29 | polish_box | **in** | `polish_box` | 41 x 31 x 32 | 2,764 | **simple body**, one member |

| Day | Prop | Verdict | Why |
| --- | --- | --- | --- |
| 16 | floral_centrepiece | **fix** | The vase is right. The tulips are faceted and papery, and over by late June. |
| 26 | candelabrum | **fix** | Three empty sockets: it needs its tapers. |
| 28 | door_number | **fix** | Made as 7; the hotel's rooms are 1-6 and 9-12. |
| 28 | room_key | **fix** | The same 7. |
| 21 | baron_portrait | **held** | A story character's face (#2130): Sean's call, against the casting sheet. |
| 20 | keepsake_case | **held** | Silhouettes of two people nobody has named: whose is it? |
| 20 | room_slate | **held** | Its writing makes up a name ("Nell"). |
| 20 | wage_book | **held** | Its writing makes up the held woman's debt ($6 a week, $18 to $19). |

The four fixes are on the plan with their notes (`fix`: listed, but in no day of ChatGPT's list).

What we changed: `parlour_mantel` is moved to stand on the floor and has our own iron summer front in its opening (the hotel has no
chimney there); heavy hollow things weigh what they should (`solid`); a few boxes reach the floor or each other so nothing hangs
on air (`props.py`). `sewing_case`, `door_furniture` and `warming_pan` have a kit file and no place yet: which room is the held
woman's is Sean's, our doors don't take plates yet, and the pan hangs by a linen press that isn't up. The annunciator's pointers don't turn yet.

Against 1882: every prop has a period source in the plan (`hotel-plan.md`, "Sources"). The piano (1853), wine cooler and inkstand
(1830s) are old pieces, accepted as second-hand. Texts to check: the tariff's $3.00 a day and baths 50 cents.

## The three kinds

Each is the cheapest kind that still breaks for real (Sean, 2026-12-23; `docs/briefs/chatgpt-assets.md`), said in its kit file
(`breaks_as`) and the table above. **Structure** (5): the dining chair, the piano, the two glass cases and the bath, where a part gone changes
what happens. **Simple body** (37): one member of one mesh and one box if it's wood, stone or cloth (it's holed, burns, tips and falls whole), or a
LooseProp or GlassProp if it's metal, leather, glass or china. **Dressing** (9): the same, fixed or laid flat; the mantel is three boxes round its opening
with its iron plates.

## The cost

**38 entries are built in the game now** (49 pieces with the runner's twelve steps, beside the nine wall lamps); **119 wait** for the tables, beds,
sideboards and washstand they stand on or round (part A's). `live.json` names what's built: add an id, run `places.py` and `make_spec.py`.

The valley's peak, by `tools/valley_memory.gd -- --world=valley` (PR #2208's tool; headless, this container, 2026-12-23; the limit is 4,096 MB):

| What's built | Structures | Static, warmed | Peak |
| --- | --- | --- | --- |
| main's hotel (99f8f565) | 1,280 MB | 3,560 MB | 4,149 MB |
| the nine lamps, copies sharing their meshes | 1,163 MB | 3,462 MB | 4,030 MB |
| and these 38 | not split out | 3,485 MB | 4,037 MB |

**The room came from sharing.** Every copy of a prop drawn from a model kept its own merged mesh, batch and shadow, and another copy in its
neighbourhood's PropBatch. Now they're one set for all copies (`PropKit.draw_mesh`, `KitProp._share_as_made`; such props stay out of PropBatch, the renderer
instances them), so every modelled prop in town is lighter. A copy that's hit, burnt or broken gets meshes of its own. Per copy, by `memory.gd`:

| Prop | Before | Now |
| --- | --- | --- |
| dining chair | 763 KB | 156 KB |
| square piano | 1,392 KB | 144 KB |
| ore case | 1,481 KB | 235 KB |
| china cabinet | 1,202 KB | 178 KB |
| bedside cabinet | 913 KB | 35 KB |
| parlour palm | 1,124 KB | 35 KB |

Its milliseconds with the 38 up (`perf_bench --world=valley --scene=calm`, each alone, 2026-12-23): 4.47 ms a frame of 14.0, as main without them (4.47, 4.48). "Everything else" swings round its 1.0 on both (0.96 to 1.43 here, 1.16 to 1.71 on main): not the props'.

Metal in the maps is capped at 0.62 (silver 0.75, its paint taken down by a fifth): the whole house shares one reflection probe, at
0.4 strength and taken from its middle, so a purer metal mirrors a dim blur and reads near black indoors (the probe is art's).

## Judged

Rendered in the valley's hotel by day (11:00) and lamplight (20:00), in software, beside ChatGPT's days 1 to 10 as they were delivered
(part A's: the tables, sideboards, desk, bed and chandeliers; `render.gd --extra=`). The rooms' own lamps don't light the parlour
or the dining room yet: those views have part A's chandeliers lit where the plan hangs them.

**Round 1 (blind): FAIL.** Parlour 6, lobby 4, dining room 6, stair hall 6, suite 6.5, bath 3. Best: the suite's bed with its cabinets
and lamps, the mantel's group, the annunciator and the tariff. What it found, and what was done:

| Fault | Whose | Done |
| --- | --- | --- |
| The bath stood across its door | ours | along the wall by the corner, the door clear |
| Wood showed under the mantel's summer front; no hearth | ours | the front stands clear of the wainscot; an iron hearth plate |
| Bare nosings between the runner's steps | ours | the carpet comes forward over each nosing (3 cm) |
| The lobby's lamp stood on its wall clock | ours (the spec's, from before) | the lamp 1.2 m along the wall |
| Dining chairs back to back between tables | ours | one chair and its cover left off the end next to another table: 32 chairs, not 36 |
| Silver like plaster by day | ours | more metal, less white in its maps (`integrate.py` `silver`) |
| The piano's lid like shingles, blue under the sky; its stool's legs like cloth | ChatGPT's map | combed along the grain, less red, less gloss (`rosewood`) |
| The tall clock crowded the post | ours | 30 cm along |
| The key rack bare and off its wall, the tablecloths' creases and drop | part A's | for part A |
| The lobby's settee flat and unfinished | already in the game | the prop lab's, after this |
| Mirrors black | art's (the probe) | said in the lane's file |
| No chandeliers by day; the clocks an hour apart | the pictures' own | drawn in both; one night hour for all |

**Round 2 (blind, a fresh critic; the last): FAIL.** Parlour 6.5, lobby 4.5, dining room 5, stair hall 6.5, suite 6, bath 4. Round 1's faults
that were ours didn't come back, but for the silver. Best: the suite's bed with its stands and green lamps, the fireplace group, the
tariff and the call board, then the stair's runner. No third round (the rule is two): it went to Sean with these left.

| Fault | Whose | What next |
| --- | --- | --- |
| Silver and bronze matt grey by day (they read as metal by lamplight) | the room's light, most likely: one dim reflection probe for the whole house | art's, with the black mirrors; its maps already carry what they can |
| Tablecloths smeared, creases like tiles | part A's (`dining_table_6`) | part A's review |
| The lobby's settee unfinished | already in the game | the prop lab's |
| The key rack with no back or keys, over a picture frame and the post | part A's | part A's review; the keys are one of our four fixes |
| The bath: its lining as brown as its case, no taps or waste | ChatGPT's | a note to ChatGPT; no taps is right for a tub filled by pail |
| The warming pan flat on the bath's floor | ours | taken off the floor till the linen press is up to hang it by |
| Goblet stems lost on the cloth; the cruets look empty | ChatGPT's (the cruets), the glass look (the stems) | a note to ChatGPT; the glass is art's |
| Wood grain coarse on the tall clock, piano, chairs and desk, ragged at the mouldings | ChatGPT's maps | a note to ChatGPT, for all its carved pieces |
| Suite curtains flat against the light | ChatGPT's, suspected | look again when they're live |
| The armchair's square back leg | part A's | part A's review |
