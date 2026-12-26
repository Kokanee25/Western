# The general store's lighting pass (#2163): the blind critic

One critic a round, blind: twelve pairs of the same view before and after the pass, as A and B in an order
it wasn't told, with the look bible (`docs/concept/look-bible/`) and nothing about what changed. It names the
closer of each pair, judges the chosen ones against the bible's lines, lists the five worst faults and
anything that looks like a rendering mistake, and gives a verdict. It was told which rooms are not furnished
yet and to judge the light, not the furnishing. Every frame is software, 960x540, shot in the valley; no GPU
round (the community cloud gave no card on the 25th).

The twelve views: the shop's west half and east half from the street door and the shop from its back at ten
in the morning (01 to 03), the loft at noon (04), the sitting room from its window at three (05), the
storeroom and the cellar at noon (06, 07); the same three shop views at ten at night (08 to 10), the sitting
room at eight (11), the loft at nine (12).

## Round 1 (2026-12-26): PASS by day on the frames it chose, four of them the old light; FAIL at night

The key, kept from the critic: the new render was A in views 01, 02, 03, 04, 08 and 12, B in the rest.

- It chose **the store as it was in four day views, for one fault of the new light**: 01, 02 (leaning), 03
  and 06 (sure): "hard-edged pale planks" on the floor, "grey plank patches and white dashed seams". That
  was the pass's own doing (the cellar's fill, below).
- **The new render** in the loft (04, leaning: the old "lifts everything", "flatter and less motivated"), the
  sitting room by day (05, leaning: the old wall glow is "brighter than the sun patch") and at night (11,
  sure: the old has "a second, hard-edged blob at the wall's foot"), the cellar (07, leaning: the old
  "lights a windowless, lampless cellar evenly to the far wall with no cast shadows"), the east half at
  night (09, leaning: "the stock on the shelves reads"; in the old "the tins are black cut-outs against lit
  shelf backs") and the loft at night (12, leaning).
- 08 and 10 nearly identical.

**By day: PASS, narrowly, "only on the chosen letters".** Gold light, umber shade, sunbeams tied to their
windows and patches; the loft (flat, "the windows are the darkest thing on their wall") and the cellar pass
in neither. **At night: FAIL**: "no night light at any opening" in either render (the show windows "brown
murk", no cool patch on any floor), and the loft at nine "crushed" in both. Rendering mistakes it named in
both renders: the shut back door glowing ("L about 110 against 52 for the wall round it"), bright slots at
the wall head upstairs, a white hot spot on a shelf "with no fixture" (new render, 09).

**What was done about it:**

- **The floor.** With a cellar fill the house's fill met the cellar's 2 cm under the floor's top and was full
  only at the top's exact height: a board resting a few mm low took part of the sky's light (the pale
  planks); and where the floor has no cellar under it the joists and the boards' sides were in neither fill
  (the white dashes). The two now meet in the middle of the boards, each full 5 mm from its face and
  overlapping by as much, and the cellar's fill covers the whole underfloor (`SpecBuilding`,
  `tests/test_building_store.gd`). The undertaker's showroom had the same pale boards (its golden view shows
  them, `goldens.jpg`): gone there too.
- **The back door.** A plank door hung to open outward lies shut with its planks' inside face 2 mm inside
  the wall line, where the house's fill had not begun: it took the sky's light. The fill is full from the
  wall lines in now (with a cellar fill; the other buildings still fade it in over 5 cm).
- **The lamps behind the shelving.** Two of the shop's three wall lamps hung inside shelving units (the lit
  shelf backs, the hot spot): moved to free wall; the east half's hanging lamp given shadows, as its pool.

## Round 2 (2026-12-26): PASS by day, narrowly; FAIL at night

The same twelve views, the old light against the pass as it then stood, a new critic and a new order: the
new render was A in views 01, 03, 04, 06, 09 and 12, B in the rest.

- It chose **the new render in nine**: all three shop views by day (01 leaning: the old "lifts everything
  15-30%" and "flattens the fall-off from the windows"; 02 leaning; 03 nearly identical), the loft (04,
  leaning) and the sitting room (05, leaning) by day, the storeroom (06, sure: the old door "a glowing cyan
  slab"), the shop from its back at night (10, nearly identical), the sitting room at night (11, sure) and
  the loft at night (12, nearly identical).
- **The store as it was in three**: the cellar (07, sure: the new one is "92% under L 20, flat", its pool
  "cut off in an arc"; the old "holds posts, floor and joists in warm dark"), the west half at night (08,
  nearly identical: only the old has "the cool moon edge on the near post") and the east half at night
  (09, leaning: the old is "one pool on the shelves, real dark round it"; the new "lights the bare back
  wall most" and "its window glows amber").

**By day: PASS, narrowly.** Warm highlights, brown-black shade, shafts the sun's colour, nothing clipped;
against it the loft's flat light (the sky's slots between the rafters "twice the wall below") and a
near-grey veil over the shop's window third. **At night: FAIL**: "no night light through any window; the
panes are brown murk" in three of five frames, and the loft "cannot be read". Its first change: "bring real
night-sky light through the windows".

Two rounds are all a building gets. The two critics disagree about the cellar (the first chose the dark
one, leaning; the second the lit one, sure): the pass keeps the plan's cellar, dark with the hatch's light
only, and it goes to Sean (#2250).

## After round 2 (not judged blind: checked by measure)

Three changes answer the second round's notes on views 08 and 09; no critic has seen them.

- **The east half's pool** (09: "lights the bare back wall most"). The hanging lamp hung over the open
  floor, as near the bare back wall as the goods. It is over the customers' edge of the back counter now
  (2.4 m from the shelves' fronts, 3.6 from the wall), at energy 1.4 (2 in round 2). In the critic's own
  boxes: the back wall L 90 to 55, the shelves' top 33 to 50 (in the old light 17 and 90, the shelves lit
  from behind).
- **The amber window** (09). The east wall lamp stood on the pier between the two east windows, half a metre
  from each. It is in the front corner by the show window now, as the west wall's. The critic's box on the
  window: L 56 to 19 (the old light 23).
- **The cool edge on the posts by the entry** (08: "only A has the cool moon edge on the near post"). The
  west wall's front lamp, moved out of the shelving to the front corner, threw its last metre on those
  posts: its reach is 6 m (was 7). And the lamps' share of the fill is 3.1 (the default 4), so the night's
  fill is where it stood (0.151 for 0.144; it had risen to 0.209 with the lamps' light out from their walls
  and the cellar out of the house's box). Pixels cooler than neutral in view 08: 3,087 in the old light, 2
  in round 2's, 2,515 now; in view 09: 3,424, 134, 906.

The night frames in `before_after.jpg` are these last ones (08 to 12); the day frames are round 2's but for
02 and 03, shot again with the lamps where they now hang.

## The night rule and the moon (found after round 2; `night_full_moon.jpg`)

Both critics failed the night for one thing, as in the three buildings before: "no night light through any
window". Every night frame they have judged was shot on the game's first night. The sky is the real 1882 one
by the date (#1832): on day 1, Saturday 24 June, the moon is a day past first quarter, low in the west, gives
a sixth of a full moon's light by the game's own phase law, and has set by half past midnight; the store's
west wall has no window. The golden views are different: they keep a fixed full moon
(`tools/screenshots.gd`), which is why `inside_store_night` has a strong cool edge on the entry post that
the rig's frame of the same view has only faintly.

The rig takes `--day=N` now. The store's five night views on day 7 (30 June, the full moon, up at seven),
with nothing else changed, beside the first night's:

| view | first night | full moon | pixels cooler than neutral (of 518,400) |
|---|---|---|---|
| shop, west half, 22:00 | 10.5%, 32% near black | 12.7%, 28% | 2,515 to 38,098 |
| shop, east half, 22:00 | 6.9%, 59% | 7.5%, 53% | 906 to 50,058 |
| shop from its back, 22:00 | 10.2%, 39% | 11.4%, 35% | 2 to 3,680 |
| sitting room, 20:00 | 8.6%, 46% | 10.4%, 41% | 0 to 188 |
| loft, 21:00 | 3.3%, 95% | 3.8%, 75% | 0 to 75,664 |

Under the full moon the loft has a cool patch of moonlight across its floor from a window, the sitting room
a shaft through its window, the shop's entry posts a blue-white face, and the street through the show
windows is moonlit: the bible's "cool moonlight is the accent (window shafts, a cool patch on the floor)".
So the look's night is not missing its light; the first night has little moon to give. Not judged blind (the
store's two rounds are used). What follows is Sean's (#2250): whether a night with little moon should be
given more of the sky's own light at the windows, and whether the full moon's light on the entry posts, as
bright as the lamplit wall behind them, is too much.

## Left, and whose it is

- **The night's light through the windows** (both rounds, and the three buildings before): on a night with
  little moon, the look's own strength (#1801), Sean's to pick (#2250); under a full moon it is there (above).
- **The cellar**: dark as its plan says, or lit to read as it was: Sean's eye (#2250).
- **The loft**: flat by day and one lamp's halo at night. The house has one fill (RoomLight's zones are a
  probe each), so a bare room upstairs can't be set under the shop; a fill a storey is the next step in
  RoomLight. The sky's slots between the rafters are gameplay's.
- The shut back door is now "a flat black slab": a plank door in the fill alone, back-lit at its edges.
