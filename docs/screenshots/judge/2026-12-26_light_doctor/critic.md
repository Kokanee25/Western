# The doctor's lighting pass (#2163): the blind critic

One critic, two rounds, blind: pairs of the same view, the doctor's as it stood and after the pass, as A and B
in an order it wasn't told, with the look bible (`docs/concept/look-bible/`) and nothing about what changed. It
names the closer of each pair, judges the chosen ones against the bible's lines, says where a room can't be
read, lists the five worst faults and anything that looks like a rendering mistake. Every frame is software,
960x540, shot in the valley; no GPU round. The pairs are on `before_after.jpg` (as it stood on the left of
each), which shows the house as it merges.

The nineteen views of round 1: by day the front office from each end at ten (01, 02), the surgery from its door
at nine (03), the hall each way at noon (04, 05), the dispensary from beside its hatch and from its back at four
(06, 07), the sick room at nine (08), the sitting room from its door and from its window at four (09, 10); by
lamplight the front office from each end at eight (11, 12), the surgery at eight (13), the hall to the back door
at ten (14), the dispensary each way at eight (15, 16), the sick room at eleven (17), the sitting room at nine
(18) and the hall from the back door at ten (19). The nights are the story's first, a faint half moon low in
the west.

What was judged in round 1: the windows' share of the house's fill 9 for RoomLight's 3.33 (the fill at noon
0.45 for 0.17); every lamp but the hall's at four fifths of its strength and reaching 4.5 m (the kit's 6, the
surgery's 7), the seven that cast no shadow with their light 20 cm off the wall; three cameras moved out of
doorways where they looked into a door's open leaf (06 and 15, 08 and 17, 09 and 18: both pictures of those
pairs are from the new place).

## Round 1 (2026-12-26): the pass in thirteen of nineteen; two faults named

The key, kept from the critic: the pass was A in views 02, 05, 06, 09, 12, 13, 15, 16 and 19, B in the rest.

- **By lamplight it chose the pass in eight of nine**: sure in 11, 13, 15 and 16 (as it stood "evenly bright
  end to end", "the same brightness on every wall", "evenly bright cream with no dark anywhere"; after, "a lit
  side and a dark side", "falls off between the lamps"), leaning in 12, 17 and 18, by a hair in 14.
- **And as it stood in 19, sure**: the hall from the back door at ten was "87% near-black and the two near
  doors cannot be seen". That end of the hall had been lit through the partitions by the bedroom's and sitting
  room's lamps, which the shorter reach stopped. Fixed, and judged again in round 2.
- **By day it chose the pass in the five views of the dim rooms**: sure in 04 (the hall to the back at noon: as
  it stood "the floor and whole left third are flat black") and 06 (the dispensary: as it stood it "loses the
  shelves, the back wall and the floor"), leaning in 07, 09 and 10.
- **And as it stood in the five views of the lit rooms, all leaning**: the front office (01, 02), the surgery
  (03), the sick room (08) and the hall toward the front office (05). With more fill "the ceiling and far wall"
  no longer "sit a step deeper", the room is "paler and flatter", "an even khaki wash". This is not fixed: one
  fill serves the whole house, so the light that lets the dispensary and the hall be read is the light that
  pales the front office (30.5 to 35.4% of the frame) and the surgery (21.2 to 25.7). The rule is readable
  first, so the fill stays; a fill for each room is RoomLight's to build, and until it is, these three rooms by
  day are a step paler than the critic would have them.

What it found in the frames it chose:

- **By day: PASS, narrowly.** The four sunlit rooms meet the lines ("warm cream-gold light, umber shade, never
  grey, colour kept in trim and furniture, nothing clipped, no milky haze"). Narrowly because "the hall and the
  dispensary are lit like dusk at noon and at four" even after the lift, their panes "cold blue-white panels
  that do not light their rooms", and there is no dust in the sun in the surgery or the sick room. First change:
  warm light from the dispensary's own window into the room. A window's light is the same for every window of
  a house (`light.window_day`), so that is the same piece: a room's own light.
- **By night: FAIL**, for the reason every building before it failed: "not one pixel in any night frame, A or
  B, is cooler than neutral"; the panes and the sky through them are brown, "the darks read as murk, not night".
  Sean's to settle (#2250, choice 2). What the pass was for is met: "13A, 15A, 16A, 17B and 18B are lamp pools
  with real darkness round them, and nothing clips" (all five are the pass).
- **Rendering mistakes it lists**, none new with the pass (each is in both pictures of its pair): the oval pool
  on the hall's wall at noon (04) is a window's light through an open door, with the cone's edge that the church's
  critic named (10 and 01 are the same edge: RoomLight's, a piece of its own); the surgery's window wall brighter
  from the room side than any sun patch on the table at nine (03: the day bounce of RoomLight outshining the sun
  it stands for; RoomLight's); the back door at the hall's end a black slab with daylight along its top and latch
  side, though the spec has it glazed (04; gameplay's door: to check); the dispensary's lower pane brighter than
  the lamp beside it at night (16: the lamp 1.5 m along the same wall on the pane's dust; the glass is art's: to
  check); stars through a brown sky (11: the brown is the pane, #2250 choice 2); a dark half-round near the
  surgery's ceiling (13: a stain of the lived-in walls).

## Round 2 (2026-12-26): the hall with two night lamps, in both views

Changed after round 1: the hall has a second night lamp, between the sitting room's and the kitchen's doors,
3.6 m from the back door (`KitLamp09`), and both hall lamps are as the rooms' (0.8, reaching 4.5 m). Two pairs,
the hall each way at ten at night, as it stood against that; the pass was A in view 01 (to the back door) and B
in view 02 (from it).

- **From the back door: the pass, sure.** "Two pools mid-hall, the door casings catch light, and the near walls
  fall to umber with their boards still showing"; as it stood "one small pool at the far end and four-fifths of
  the frame in dim brown". A player can walk it and find the doors: yes (as it stood: marginal). PASS.
- **To the back door: the pass, leaning.** "Two gold pools" and "the side rooms stay in real darkness"; as it
  stood one lamp "lifts both side rooms with an even warm light", which it lists as a possible light with no
  source: it is the hall's lamp through the partitions (a lamp that casts no shadow lights through walls), and
  it is fainter after the pass because the lamps reach less far. PASS, narrowly: the open door's leaf and the
  dispensary through it are flat black.

After round 2, not judged blind: round 1's night frames had the hall's one lamp at its old strength and 6 m.
Set like the rooms' (as round 2 saw it), it no longer lights the surgery and the dispensary through the
partition, and they are a step darker at eight than the frames round 1 judged (the surgery 9.5 and 11.8% of
the frame for 12.6 and 13.5, the dispensary 10.9 and 15.1 for 13.6 and 16.1), the way the critic chose.

So the doctor's has the pass as shot on `before_after.jpg`, and the plan's aims are the judged house's.

## The critic's reports, as it wrote them

### Round 1: nineteen pairs

## 1. Pair by pair

- 01: A, leaning. Ceiling and far wall sit a step deeper, so the windows carry the room; B is paler and flatter.
- 02: B, leaning. The left wall and ceiling fall off more; A's left wall is one even cream.
- 03: A, leaning. The side away from the windows drops into warm dark against the gold window wall.
- 04: B, sure. A's floor and whole left third are flat black at noon; B's walls and door frames hold.
- 05: B, leaning. Deeper umber walls let the lit door leaf and far room lead; A is an even khaki wash.
- 06: A, sure. B loses the shelves, the back wall and the floor.
- 07: B, leaning. A's upper walls and corner sink near black at four in the afternoon.
- 08: A, leaning. The sun patches on the cot and floor read stronger against deeper shade.
- 09: A, leaning. B is dusk-dark beside a daylight window and its lower right is lost.
- 10: B, leaning. A shows a round-edged pool on the right wall, like a spotlight; B softens it.
- 11: B, sure. A is evenly bright end to end with an orange desk; B falls off between the lamps.
- 12: A, leaning. A pool at the far lamp with dark round it; B lights the left wall flat. A's near floor is almost gone.
- 13: A, sure. B's right wall is a broad flat bright wash.
- 14: nearly identical. B by a hair: the side room on the right is darker.
- 15: A, sure. B is the same brightness on every wall; A has a lit side and a dark side.
- 16: A, sure. B is evenly bright cream with no dark anywhere.
- 17: B, leaning. A smaller pool with real darkness; A's lamp has a hot halo. B's right third is close to too dark.
- 18: B, leaning. The right wall falls into dark; A is brighter everywhere with a glowing blob behind the lamp.
- 19: B, sure. A is 87% near-black and the two near doors cannot be seen.

### 2. The chosen set

**Day (01A 02B 03A 04B 05B 06A 07B 08A 09A 10B): PASS, narrowly.** The four sunlit rooms (01, 02, 03, 08) meet the lines: warm cream-gold light, umber shade (never grey), colour kept in trim and furniture, nothing clipped, no milky haze. It is narrow because the hall and the dispensary are lit like dusk at noon and at four, the panes in 06, 07 and 09 are cold blue-white panels that do not light their rooms, and there is no dust in the sun in 03 or 08. First change: in the dispensary by day, bring warm light from its window into the room so the shelves read, and take the cold out of the pane.

**Night (11B 12A 13A 14B 15A 16A 17B 18B 19B): FAIL.** Line 7 is met: 13A, 15A, 16A, 17B and 18B are lamp pools with real darkness round them, and nothing clips. The night rule is not. Not one pixel in any night frame, A or B, is cooler than neutral. Every pane is brown (about 57, 43, 24), the sky through them is brown, and each frame is one amber hue from light to dark. The darks read as murk, not night. First change: put the night sky in the openings, a faint grey-green light through the windows (first the west window in 18 and the back door in 19), with dark cool panes.

### 3. Readability

Cannot be read: 19A (near half black, both near doors vanish), 04A (floor and left third), 06B (shelves, back wall, floor).
Marginal: 19B (doors found only by their frames), 13A and 13B (the door on the left is a black slab), 17B (door on the right), 12A (near floor), 04B (floor still black).
No shape: 16B, 15B, 11A, the right wall of 13B.

### 4. Five worst faults in the chosen pictures

1. All night views, clearest in 18B (window, left), 11B (both left windows) and 13A (the two windows): no cool light anywhere; brown panes, one amber hue.
2. 06A and 07B: the pane is the brightest and coldest thing in frame while the room is dusk-dark at four; the shelves on the right of 06A barely read.
3. 19B: both sides and the bottom of the frame are brown murk; only the far end is lit.
4. 04B: black floor at bottom centre at noon, and an oval pale-yellow pool on the right wall, right of centre, that no window or lit lamp explains.
5. 03A: the inside face of the window wall (right half) is the brightest surface in the room though the sun is behind it; no matching sun patch on the table or floor.

### 5. Looks like a rendering mistake

- 04 A and B, right of centre: soft oval pool on the wall, spotlight-shaped, no source.
- 04 A and B, centre: the back door is a black slab with a bright line along its top and right edge; no lit glass. 03 A and B, centre: the same seam round the closed door.
- 03 A and B, right: the window wall lit from the room side, with a hard diagonal shadow edge at its far right.
- 10 A (fainter in B), right wall: circular edge to the light pool.
- 01 A and B, far end: arc-shaped pool beside the left window, and blue-white glare on that window.
- 16 A and B, top right: the lower window pane glows brighter than the lamp.
- 13 A and B, top right: dark half-round smudge near the ceiling with nothing to cast it.
- 11 A and B, near window: stars showing through a brown sky.

### Round 2: the hall at ten at night, two pairs

**View 01: A is closer. Leaning.** A has two gold pools (a second lamp burns far down the left wall; B has none there) and the side rooms stay in real darkness. B spreads one brighter lamp into a broad, paler wash and lifts both side rooms with an even warm light, which reads flatter. B does hold its darks better: A's open door leaf and dispensary are flat black (35% of the frame at the black floor, against 23% in B).

**View 02: B is closer. Sure.** B has two pools mid-hall, the door casings catch light, and the near walls fall to umber with their boards still showing. A has one small pool at the far end and four-fifths of the frame in dim brown; the two near doors are black slabs on near-black walls.

**Can a player walk it and find the doors?** View 01 A: yes. View 01 B: yes. View 02 A: marginal. View 02 B: yes.

**Night lines, chosen pictures.**
- View 01 A: PASS, narrowly. Warm pools with real darkness round them, gold highlights unclipped, umber shadows; no cool light is right for a windowless hall. Its weakness: the darks on the left do not hold their shapes. First change: a faint cool night-sky light through the windows of the two open rooms (or a touch more lift), so the door leaf, shelves and room floors read as night, without warming them as B does.
- View 02 B: PASS. Pools, dark near the camera, the far door left dark, nothing clipped. First change: a little more reach from the nearer lamp, so the two nearest door leaves and the floor at the player's feet show.

**Possible rendering mistakes.**
- View 01 B (fainter in A), room through the right doorway: the wall is washed evenly warm, brightest at lamp height, with no lamp in sight. If none burns there, it is light with no source.
- View 01 B (fainter in A), dispensary shelves through the left doorway: lit evenly from the camera side, though the only lamp seen is beyond them. Same question.
- No hard edge without a cause, no stray glow, no clipping in any picture.
- All four pictures are one amber hue, with no cool pixel anywhere.
