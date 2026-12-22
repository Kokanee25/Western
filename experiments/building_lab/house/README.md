# The first house in town (#2190): three layouts, and the south row's house types

Main Street's south side, x 72-128, is `houses_s` in `config/valley.json`: houses with gardens, none built. This is the
first. **Nothing here is in the valley yet.** Sean took all three (2026-12-22, #2199): the
Whitlows in A, the Pratts with Edwin Lathrop boarding in B, the Lusks in C, all six quirks, the package sent. Building them
is #2204.

**Files:** `make_spec.py` writes `specs/house_{a,b,c}.json` (edit that, never the JSON) · `draw.py` draws `sheet/plans.png`
(plans and sections) · `render_lab.gd` draws the street fronts on a plain stage (`sheet/fronts.jpg`,
`sheet/dusk.jpg` by `compose.py`; for comparing only, never the valley's light; ~3 min a view under lavapipe) · `tests/test_building_house.gd` checks
all three · the set list, light and quirks: `docs/briefs/buildings/first_house-plan.md`, the ChatGPT package
`first_house-chatgpt.md`.

## Whose it is

CANON named nobody's house in town, so Sean picked (above). What was put to him (names are proposals, #1438):

1. **The Whitlows** (recommended): Horace, the bank's cashier, and Cordelia. `docs/story/people.json` already puts them
   here: "a white frame house with a picket fence and a pump, the first of the south row". The Baron has bought the bank
   over Horace's head and wants a list of every note on ground that touches the creek; the list is in this house, and
   Cordelia reads his letters at night. A cashier's home is also a way into a bank: at Northampton, Massachusetts, in
   January 1876, masked men took the cashier in his own bedroom at midnight and had the vault's numbers from him by four
   (Moffett 1897, pp. 3-9).
2. **The Pratts**: Jonas, the wagonwright, and Addie, 19, who works at the hotel and heard the girl behind the locked
   door. The same house, poorer. Their cards now put them behind the wagon shop, and would change.

## The lot

- **The second 50 ft: x 87.24-102.48**, across from the barber's. The first 50 ft (x 72-87.24) holds the street's plank
  stack, trestles and tent (`config/valley_street.json`): the next house, going up. So nothing shared moves.
- The strip is 56 m: three lots of 50 ft and one of 34 ft (x 117.72-128), 125 ft deep to the rear lane (z 48.15).
- The house stands 15 ft back, 8 ft from the west line. No walk: a plank path from a gate.
- **The ground** (the bake): -0.84 at the lot's front west corner, falling 0.006 a metre east and 0.032 a metre back (a
  plane within 2 mm). The floor is 2 ft over it at the front, 3 ft 3 in at the kitchen's back wall.

## The three layouts

| | A. The upright | B. The long front | C. The cottage |
| --- | --- | --- | --- |
| Size | 20 x 30 ft, lean-to 10 ft | 28 ft along the street x 19 ft, lean-to 10 ft at the west end | 24 x 28 ft, lean-to 14 x 8 ft |
| Storeys | two, an attic | two, an attic | one, a loft |
| Front | gable to the street, the door at one side, a porch across it | the long wall to the street, the door in the middle, three windows and three over, a porch at the door | gable, the door in the middle, a porch across it |
| Rooms | hall, parlour, dining room, his desk's room, kitchen, pantry; landing, bedroom, spare room, sewing room | hall, parlour, dining room, kitchen; landing, two bedrooms | parlour, kitchen, two bedrooms, wash room |
| For the story | most rooms, a stair in sight of the door, a way in at the back that isn't seen from the street | the widest front, everything seen from Main Street; his desk is in the dining room | the poorest; no upstairs, nobody can sleep out of hearing |
| Members | 3,353 | 3,243 | 2,212 |
| Memory | 12.3 KB a member, 132 MB in all | 11.5 KB, 114 MB | 12.3 KB, 88 MB |

**Recommended: A.** It is within inches of a published house of its day (Reed's Design XI, 20 x 30 ft, two storeys: hall,
parlour, dining room, kitchen, chambers above) and of the best match in a Colorado mining town (the Phillips House,
Breckenridge, 1880: two storeys, gable to the street).

(Memory: `tools/member_memory.gd`'s parts that are the members' own, budget 15 KB; the total with the shared textures and
the kit is less than the doctor's 188 MB and the barber's 202 MB measured the same day.)

All three pass the lab's checks: every member has a load path, nothing is over its limit with a crowd on every floor,
every opening is framed and clear, a man fits every door, stair and use point.

## The row's house types (so the next houses are quick)

Each is a layout here with its front, colour and trim changed; the maker's functions take the numbers.

| Type | From | Size | Who | How its front varies |
| --- | --- | --- | --- | --- |
| 1. The upright | A | 20 x 30 ft, two storeys, a lean-to | a cashier, a merchant, the mine's superintendent | door left or right; porch across, or a hood over the door; one window or a pair by it; clapboard, or shingles in the gable |
| 2. The half upright | A, its upper floor 4 ft lower | 18 x 26 ft, a storey and a half | a foreman, a preacher | the upstairs window in the gable's peak; no hall: the stair boxed between two rooms. Its upstairs partitions need the builder to cut a wall to the roof's slope (below) |
| 3. The long front | B | 28 x 19 ft, two storeys | a big family, a boarding house | three windows over or two; the kitchen at either end; a porch at the door or right across |
| 4. The cottage | C | 24 x 28 ft, one storey | a miner with a family, a widow | the door in the middle or two front doors, everyday and best (Aspen); board and batten or clapboard |
| 5. The half cottage | C's west half | 12 x 28 ft, two or three rooms in a line | a single man, the 34 ft lot | one door, one window; built on to at the back a year later |

**Colours:** Reed says very light or pure white in nine cases out of ten (1878, p. 75); the paint makers of 1872-83 argue
for drab, fawn, stone and grey with darker trim and green or brown blinds. No source gives a Colorado house's first
colours. So: the first house white with green trim (the cards'), then drab with brown, stone grey with white, pale yellow
with green, and one never painted. No two alike side by side.

## The research

Read by a sub-agent on 2026-12-22 as archive.org's OCR text (no drawings seen); each source and page is in the plan's
"Sources". What it settled:

- **Size and rooms:** Reed 1878. $250 for one storey 16 ft square; $650 for two storeys and a kitchen wing; $1,000-1,700
  for a parlour, dining room, kitchen and chambers. "Even moderate refinement" needs a hall, parlour, dining room and
  kitchen below and chambers above. Colorado houses of 1880-82 are one, one and a half and two storeys, gabled, in
  clapboard or board and batten, with a front porch (National Register: Breckenridge, Lake City, Aspen, Boulder County).
- **Heights:** 9 ft to 9 ft 6 in below, 8 ft to 8 ft 6 in above, the kitchen wing lower at 7 ft 6 in. Here 9 ft, 7 ft
  10 in and 7 ft 6 in at the kitchen's low side.
- **Frame:** Reed's own are braced frames; he calls the balloon frame the West's makeshift, which is what this town
  would build. The timbers are the doctor's, sized by the Wood Handbook's figures.
- **Windows and doors:** 2 ft 7 in x 5 ft 6 in below, x 4 ft 6 in above; doors 2 ft 8 in x 6 ft 8 in. Here within an inch
  or two, two-over-two.
- **Stoves:** two fires do a house: the kitchen's and the parlour's, whose pipe warms the room above.
- **The yard:** pickets no more than 3 ft 6 in before the house, a tight 5 ft board fence behind; wells at most houses;
  privies and sheds at the back by the alley; potatoes, cabbages and hardy vegetables.

**Not found:** a Sanborn sheet that would open (loc.gov refused), so no measured town footprint; any original paint
colour in Colorado; where a woodpile, a clothes line or a rain barrel stood.

**One line changed in gameplay's `src/structures/spec_building.gd`** (`_lean_to`): with `frame.stacked` (windows over
windows) a lean-to's rafters go up a band with the plate they rest on. No building in the game has both.

**To look at when it stands in the valley:** specks of lamp light through the front's clapboard at dusk (`sheet/dusk.jpg`), and
in A and B the inside boards of the gable walls upstairs stop 4 in under the ceiling.

## What the builder can't do yet (gameplay's, for a later step)

- **A partition cut to the roof's slope** (upstairs in a storey and a half): `_partitions` stops them flat at the
  plates. So A and B are two full storeys, and type 2 waits.
- **A ridge across the street front:** the roof always runs front to back, so B is built turned a quarter (`facing` -90)
  and its picket fence and porch are placed by the lot, not by `yard_front`.
- **An upper floor over upstairs partitions:** the builder lays every upper floor before them, so none can carry the
  attic. The attic's joists are 3x12, wall to wall (`CLEAR_SPAN`).
- **A stair's `posts` come out too short** to touch its stringer (`stair.gd`: the way along is multiplied by the slope's
  cosine where it should be divided). Not touched here: saloon B has some. The stairs here stand on a boxed upper half.
- **A bay window**, which three of Reed's designs put on the parlour.
