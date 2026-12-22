# The livery and feed stable: three layouts for lot 17 (#2189)

Step 1 of the livery: research, three layouts, the plan and the ChatGPT package. **Nothing here is in the
valley**; Sean picks a layout and the next step places it. The plan: `docs/briefs/buildings/livery-plan.md` (from
`tools/props/building_plans/livery.json`); the package: `docs/briefs/buildings/livery-chatgpt.md`.

![The three side by side](results/side_by_side.jpg)

## The lot

`config/valley.json` town/south `livery`: world x -34.0 to -7.6 (26.4 m, 87 ft), 22 m deep of the 38.1 m to the
rear lane; its east side is the North-South Street; **no walk**: a dirt yard and barn doors at grade. Here site x is
world x + 34 (0 west, 26.4 the corner), z 0 the street line, z into the lot. The corrals and the wagon yards run
past the 22 m to the lane (the reservation is for buildings; the lot is Hiram's to the lane).

## The three

| | A. The drive-through | B. Broadside on the corner | C. The wagon yard |
| --- | --- | --- | --- |
| What it is | a false-front barn end-on to Main Street, big doors at both ends, a wagon shed one side and the corral on the corner side | the barn lies along Main Street, its gable and doors on the North-South Street, a wagon way through its middle, the corral behind | a small office and harness house on the corner, a gate with the sign over it, and the barn across the back of an open yard |
| Barn | 32 x 72 ft | 32 x 82 ft | 24 x 50 ft, and the house 20 x 24 |
| Stalls | 14 and 3 boxes | 16 and 2 boxes | 8 under a shed roof and 3 boxes (just his nine horses and two mules) |
| Corral | 25 x 79 ft, on the corner | 52 x 66 ft, behind | 66 x 39 ft, behind |
| Reads from the street as | the 1888 Colorado photograph's livery; you see through it to the yard | a long plain wall with small windows; it closes the corner | the most open: horses and wagons seen from the street, the least building |
| Good for | a chase straight through; the loft's two hay doors; one man seeing everything from the passage | the corner; most stalls | the yard at dusk; cheapest; fire has to cross open ground to reach the horses |
| Against | the corral is narrow | no false front; the office is tucked in the corner | Hiram sleeps across 7 m of yard from the barn: he hears less at night |
| Members (cap 16,000) | 3,085 | 3,285 | 2,754 (barn 1,869, house 885) |
| Memory (undressed) | 40.4 MB, 13.4 KB a member | 36.3 MB, 11.3 KB | 32.4 MB, 11.5 and 13.1 KB |

**Recommended: A.** It is what the maps and the photograph show, it matches Sean's own picture
(`docs/concept/livery-fire-painted.png`), and everything in the canon (the doors Hiram shuts at a shot, the loft
over the street, the harness room with the last lamp) has its place in it.

**All three pass the checks** (`check.gd`, headless, about 20 s for the lot): built right, everything destructible,
stands empty, and stands with every floor loaded to 80 lb a square foot, the hay loft's load in Kidder's pocket-book
(3,830 N/m²; the worst member at 0.83 in A, a loft joist). The loft needs 3 x 10 in joists for that: 2 x 10s broke.
People fit at every door and work place.

**The one number to settle before it is placed:** the valley is at about 4,085 of its 4,096 MB (#2121) and this lot
is a grey box now, so any of the three needs 32 to 40 MB, and its furnishings, found first.

Not in the lab's models, left for the next step: the brick flue for the harness room's stove (the spec's
`chimneys`), the lantern wire, the kit's furnishings, the wear, and the sign: the game's own LIVERY board (`SignArt`) is a
small square notice, and a livery front wants its trade painted right across (Grabill's photograph). The pictures' boards
are stand-ins.

## Research: what a livery was

Full titles and links are the plan's Sources section; read there.

- **Size.** Sanborn's fire-insurance maps, scaled off the sheets (1-2 ft either way): Silverton 1883, two frame
  liveries of a storey and a half, 25 x 99 and 27 x 79 ft, with a corral and open sheds 12 to 13 ft deep across the
  alley; Georgetown 1886, a two-storey livery 39 x 77 ft with iron-clad sides and a "Feed Stable, Hay & Grain"
  38 x 70; Lake City 1886, a livery round a corner corral about 100 ft square.
- **Front.** J.C.H. Grabill's 1888 photograph of a Colorado livery, feed and sale stable: a board-and-batten false
  front with the trade painted across it, one centre doorway with the owner's board over it, a sash each side. The
  Plaza Stable in San Juan Bautista (HABS CA-2735) has plank doors opening out and a loft door over each. J.M.
  Benton's at Carson City (1881 lithograph) is a corner stable with signs on both streets and a row of small stall
  windows: B's precedent.
- **Stalls.** 5 ft wide, 9 long and a 2 ft manger besides (Waring 1877; Harney 1870 the same); a box about 9 x 12;
  stall sides 7 ft at the head and 4 to 5 at the heel, 2 in plank; the manger's top 3 ft 6 to 4 ft (Stewart). The
  books' passage is 7 to 8 ft and the Wyoming stable at South Pass City's 8; ours are 13 because rigs drive through
  (our choice; the maps don't give one).
- **Rooms.** Harney 1870: a harness room with stove and flue, a feed room of about 8 x 9 ft with zinc-lined bins, a
  man's room, carriage doors 9 x 9 swinging out on strap hinges, hay hoisted at a loft door by a crane or beam.
- **Frame.** Joists 3 x 10 in, rafters 3 x 6 at 24 in, board and batten (Harney); a loft for hay 80 lb a square foot
  (Kidder p. 426); a ton of settled hay 500 cubic feet (Fisher 1880).
- **Fire.** C.C. Hine's 1870 book for insurance agents: open lights prohibited in livery stables, lights stationary,
  no smoking, water handy, greasy rags watched; stovepipes never within 6 in of wood and never out of a wall or
  window. Farm Appliances (1887): the lantern on a hook that slides on a wire behind the stalls. Town ordinances
  (Salt Lake City 1888 and others): no light in a stable but in a lantern.
- **Working.** About 10 lb of oats in three feeds and up to 12 lb of hay a day, water before feed (Stewart,
  Fitzwygram 1881). Hire at Buffalo, Wyoming, 1887: saddle horse $2-3 a day, horse and buggy $3, double rigs $4-7.
- **Not found**, so not claimed: a Colorado livery's prices, a Colorado town's lantern ordinance, a date for the
  hay hood over a loft door (ours is a bare beam), what the books say of horses at thunder or a shot, and overall
  sizes for the feed cutter, corn sheller and small tools (marked in the package).

## Files

| File | What |
| --- | --- |
| `make_spec.py` | writes `options/*.json` (each building's spec) and `options/sites.json` (what stands where on the lot) |
| `livery_barn.gd` | the builder's barn half: a `SpecBuilding` with full-height posts, nailing girts, stalls and mangers, box stalls, chutes and the hay beam. Lab only; it goes to `src/structures/` with the layout Sean picks |
| `check.gd`, `check_run.gd` | the checks, to `build/livery/` |
| `draw.py` | the sheets: street front, plan and section from the built members (`results/layout_*.png`) |
| `render.gd` | all six comparison pictures in under two minutes on software (`results/*_corner.jpg`, `*_inside.jpg`): a plain stage with a flat fill under the game's tone curve and grade, not the old street (#1753) and not the valley, so judge the shapes by them, not the light |
| `sheet.py` | `results/side_by_side.jpg`, for Sean's phone |

```sh
python3 experiments/building_lab/livery/make_spec.py
godot --headless --fixed-fps 60 -s res://experiments/building_lab/livery/check.gd
python3 experiments/building_lab/livery/draw.py
xvfb-run -a godot --rendering-driver vulkan -s res://experiments/building_lab/livery/render.gd -- --size=800x450 --settle=8
python3 experiments/building_lab/livery/sheet.py --renders=build/livery_renders
```
