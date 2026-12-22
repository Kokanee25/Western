# The blacksmith & farrier's layouts (#2188, lot 15)

Three layouts to choose from, before the building is made for the game. **Nothing here is in the valley yet.**
The plan and the props' package are `docs/briefs/buildings/blacksmith-plan.md` and `blacksmith-chatgpt.md`; both
hold whichever layout Sean picks (the plan's places are A's).

![side by side](sheet/side_by_side.png)

| | A. The gable smithy | B. Under one roof | C. The Swede's log shop |
| --- | --- | --- | --- |
| Size | 24 x 40 ft, 9 ft walls, a 13 1/2 x 24 ft open shed | 30 x 38 ft, 10 ft walls, a 6 m false front | a 20 x 24 ft log shop 5.4 m back, a 13 ft shed, and a 12 x 24 ft office at the walk |
| Horses | shod in the open shed on the west, by the street's hitching rail | shod inside, by their own big doors | shod in the shed, off an open yard |
| His room | behind the forge wall, warm | behind the forge wall, warm | behind the office, a stove of its own: **not** on the forge wall (people.json's proposed fact breaks) |
| From the street | the fire framed in one pair of doors, the horses and the shed beside it | the biggest front, two dark doors | a yard with a fire deep in the dark behind it |
| Members (cap 16,000) | 1,523 | 1,575 | 1,377 (705 and 672) |
| Memory at 17 KB a member | ~25 MB | ~26 MB | ~23 MB |

**Recommended: A.** It is the shape the sources describe most often, keeps his room on the forge's warmth, and puts the horses
where the street's rail and `smith_yard` already are.

**The memory:** the valley's measured peak is 4,085 of its 4,096 MB (the entry for #2121, `docs/status/2026-12-18_onward.md`), so none of
the three fits today, props aside (~0.5 MB each). The next step must find about 40 MB first or ask for the cap to move.

On a plain stage with a low sun, under the game's tone curve and grade (`render_lab.gd`, software, for comparing them only; plain boxes stand for the fittings):

| A | B | C |
| --- | --- | --- |
| ![A](results/a_front.jpg) | ![B](results/b_front.jpg) | ![C](results/c_front.jpg) |

A from its big doors: ![A inside](results/a_in.jpg)

Known in these pictures: C's office sign loses part of two letters (the paint sits too close to its board to draw cleanly at this size); the
stage has no bounce light, so inside it is darker than the game would be, and the picture is exposed for it.

## What each keeps from the lot (`config/valley.json`, lot 15)

24.8 m of frontage, 16 m deep, facing north. The walk is 0.3 m: planks at the office only; an earth ramp up to the big doors
(0.18 m, 1 in 13 over the walk's depth). The earth floor is made up flush with the sills, 12 cm under the planks. In A and C the big
doors stand at about 12.4 m along, where `smith_door` and `smith_yard` (`config/valley_folk.json`) already put him and his visitor;
B's second pair is at 12.6. The tyre yard is on the east, by the wagon-wide lane and the wagonwright.

## Files

- `make_layouts.py` writes `layout_a.json`, `layout_b.json`, `layout_c.json`, `layout_c_office.json` (the building lab's spec, `../FORMAT.md`,
  with three keys the builder ignores: `lot.place`, `walk`, `fittings` the stand-ins). Never edit the JSON.
- `sheet.py` draws `sheet/`: each layout's front, plan and section to one scale, from the members the builder made.
- `render_lab.gd` draws them on a plain stage under the game's tone curve (comparison only; no old street, #1753).
- `tests/test_building_blacksmith.gd` builds each, writes `build/<layout>_members.json` for the sheet, and checks it: destructible, every
  member carried, none overloaded (nor with a crowd), openings clear, people fit.

## What isn't built yet (for the game's spec, once he picks)

- The forge, its hood, the shoeing stocks, the tyre platform and the iron racks: stand-in boxes here; built in code as members then.
- A ceiling over his room (the back partition stops at the plates), and a smoke gap along the ridge.
- C's log walls: a leaf in a log wall stands on the floor inside it, and an earth floor isn't a member, so its three doors have no load
  path in the checks (excused by name in the test). They'd want hanging on the buck.
- B's roof is on five queen-post trusses; the front one stands a foot behind the false front, which has no studs to take a purlin.

- The gable vent, louvred, that Traeger's has (below): worth a hole in A's gable for the smoke.

## The research

The tools and fittings are cited item by item in the plan. For the building, all read directly (the maps scaled off their own bar, to about a foot):

| Source | What it shows |
| --- | --- |
| Sanborn maps, Silverton, [Oct 1883](https://www.loc.gov/item/sanborn01076_001/) and Aug 1886 (the next edition) | seven smithies on Green Street, all one storey, shingled: 20 x 34, 25 x 35 (an ell behind), 21 x 42 (a 13 ft back room), 20 x 20; then 26 x 31, 23 x 34 (a frame room behind), 26 x 42 ft |
| Sanborn, [Leadville, Sept 1883](https://www.loc.gov/item/sanborn01031_001/) | 22 x 38; 26 x 58 with a wagon shop; 29 x 37 ft of two storeys |
| Sanborn, [Georgetown, July 1886](https://www.loc.gov/item/sanborn01003_001/) | 21 x 66 ft with a wagon shop; two brick squares by the side wall (read as forges); a side lean-to 6 1/2 x 23 ft |
| *Practical Blacksmithing* I, 1889, [pp. 72-74](https://archive.org/stream/practicalblacksm01richuoft/practicalblacksm01richuoft_djvu.txt) | a country shop 24 x 44 ft, sides 9 ft, roof one-third pitch, its shoeing floor inside; a plank platform before the door. pp. 33-35: a brick and stone forge 4 ft square, 2 ft 4 high. p. 75: "the lack of light" |
| [HABS SD-8](https://www.loc.gov/item/sd0001/), Fort Bennett, built 1880, measured | log, 22 x 16 ft, a dirt floor, double doors 6 ft by 6 ft 8, a window hard by them, a sheet-metal hood |
| [HABS CO-231-B](https://www.loc.gov/item/co1032/), Black Hawk, c. 1895-1912 | a mine's smithy 16 1/2 x 12 ft, earth floor, the bench under the south window |
| [Traeger's](https://archive.org/details/cvicl_002974), Porterville, California, built 1880 (photo 1890) | board-and-batten gable, a louvred vent, one wide door, a plank apron, a tall window, no sign |
| [HABS CO-53-T](https://www.loc.gov/item/co0063/), Silverton (photo 1971, build date not given) | a false front lettered "Blacksmithing" on a log shop |

**What it did to the layouts.** A is the common Colorado size with a room behind; B is at the wide end, its false front from Silverton's; C is the log shop, a little deeper
than Fort Bennett's. **Ours, not the sources':** a shoeing shed 13 ft wide (Georgetown's lean-to is half that; the country shop shoes inside, as B does), the
separate office, and the lanterns (no source for a smithy's lamps was found). No fire map notes an earth floor; the lot's own words ask for it. A's roof (40 degrees) is steeper than
the book's one-third pitch (34).

**To look at on a PC** (the host is refused here; known from a search result only): "Blacksmith shop of 'Tip' Balliff", Dillon, Colorado, 1882, Denver Public Library
[X-7702](https://digital.denverlibrary.org/nodes/view/1023904).
