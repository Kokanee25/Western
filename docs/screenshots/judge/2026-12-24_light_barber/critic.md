# The barber's lighting pass (#2163): the blind critic

One critic, blind: eight pairs of the same view before and after the pass, as A and B in an order it wasn't
told, with the look bible (`docs/concept/look-bible/`) and nothing about what changed. It names the closer of
each pair, judges the chosen ones against the bible's lines, lists the five worst faults and gives a verdict.

## Round 1 (2026-12-24): FAIL by day (narrowly), in the evening and at night

Before: the GPU's frames of the plan's shots as the building stood (`light-five-2`, `light-barber-2`). After:
views 1 to 3 the GPU's frames with the window fill at 18 (`light-barber-2`'s `_w18`); views 4 to 8 software
frames of the pass as it then stood (no GPU could be had). The key, kept from the critic: the new render was
A in views 1, 3, 4 and 7, and B in views 2, 5, 6 and 8.

So it chose:

- **the shop as it was** in all four of its views, leaning each time (1, 2 and 3 by day: the lift to Sean's
  1B "reads evenly lit", though it says the darker one "pays for it" with the near half of the room
  shapeless; 4 at six: with the fill up the back wall is "as bright at six in the evening as at three");
- **the new render** in the heater room (5 and 6, leaning: the lamp's glare on its wall is gone and the grain
  runs through its pool) and in his room (7 and 8, sure: the other is "a black frame").

Its verdict on the chosen eight is a fail in all three parts of the day. Each of its five faults is in both
versions of its pair: the pass as judged neither made them nor cured them.

1. **The night is murk** (his room): flat black with nothing in it and no cool light. The moonlight is Sean's
   open question (#1842, as in saloon B's round). The flat black was also this: **his lamp was lying on the
   floor.** Its wall has no inside boards, the nail found nothing and the lamp dropped when the building was
   made, so the room was lit from the skirting (the critic's fault 2 below, "the attic's light has no lamp":
   it was looking for it on the wall).
2. **The attic's light has no lamp, and it clips.** As above.
3. **The shop's lamp pools clip to flat patches** on the pale wall (the chosen frame is the old one, but the
   new one clipped as much: 3.2% of the frame against 2.4%).
4. **A blue-white halo round the street door and window by day.** In both versions. Not cured: see below.
5. **A window's light shows as a lamp's cone** on the inside of the shut street door and on the frosted
   lower sashes, **and as a flame in the mirror.** In both versions, and in every daylight building: RoomLight's
   window spot stands a hand in front of its own sash and its light, falling off as the inverse square, lands
   on the sash and the door's leaf from centimetres off in the shape of its cone.

### What was done about it (in this piece, after the round; not judged again)

- **His lamp hangs**: on the stud beside the window (`at` 2.06, `inset` -0.02), 1.3 reaching 8 m, its light
  0.4 m out so the boards behind it aren't burnt flat. `tests/test_wall_lamps_hang.gd` builds a building and
  fails if a lamp has let go. It found six more: saloon B's by the bar's end, in its kitchen and in its store
  room, and the hotel's three in its cellar. They are hung in the next piece, with the goldens they move.
- **The pale walls' lamps** (the shop's two and the baths'): half strength, their light 0.3 m out. The frames
  after are in `before_after.jpg`.
- **Left as Sean asked**: the window fill at 18 (#2162's 1B: the look audit's view at about median 15). The
  critic leaned to the darker shop in each day view; both are on the sheet for his eye.

### What is left

- **The window's cone on its own sash and door** is RoomLight's, in every building: the next piece (the spot
  put behind its own sashes' faces by day), with the goldens it moves, and the barber's second round after it.
- **The flame in the mirror** by day: not a light of RoomLight's (its window spots have no highlight); the
  mirror's own picture or the hanging lamp's chimney in it. Not traced.
- **The blue-white halo** round a bright opening seen from a dark room: the glow of the sky itself. The look's.
- **No cool light at night**: #1842.
- **Nothing shows the low sun at six**, and the window's sky at six is still the afternoon's colour (the
  critic: "the same pale sky as at 14:00"): not looked into in this piece.

## Round 2 (2026-12-25): PASS by day (narrowly), FAIL in the evening (narrowly) and at night

The second and last round, after the next piece (`docs/screenshots/judge/2026-12-24_light_windows/`): a window's
cone kept off its own wall, a shut door's light at its transom, his lamp hung, the pale walls' lamps cut. The
same eight views and the same brief. Before: as in round 1. After: software frames of that branch (no GPU: one
card came and never answered, another request found none). The key, kept from the critic: the new render was A
in views 1, 2, 4 and 7, and B in views 3, 5, 6 and 8.

So it chose:

- **the new render in five**: 1 (the audit's view, leaning: the old one "has a lit patch on the open door with
  nothing to cast it"), 4 (the shop at six, leaning: the lamps are "objects" again and the dark wood dark), 6
  (the heater room, sure: the old one "has a lamp-shaped lit bar in the window where no lamp is") and 7 and 8
  (his room, sure);
- **the old one in three**: 2 and 3 (the shop from the door at nine and at three, leaning: the new is "the
  flatter" and "evenly bright, almost no shade left": Sean's lift, as in round 1) and 5 (the heater room from
  the passage, leaning: the old lamp's "tighter pool with darker surround", though the old has "a small false
  lit shape in the window" that the new has not).

Its verdict on the chosen eight:

- **Day: PASS, narrowly.** Cream highlights unclipped, umber shadows that hold their shapes, wood and paint
  their own colours. Against: nine in the morning and three in the afternoon are "the same picture" from the
  door; a blue-grey ring round the transom; a flame in the mirror with every lamp out (in the GPU's frames
  only, old and new: not a light of RoomLight's, still not traced).
- **Evening: FAIL, narrowly.** "Nothing says an hour before sunset": the sky and the hills through the windows
  at six are as at two, no gold, no long shadow; the shop's lamp wall at six is "a flat plateau", brighter than
  the same wall at three; a quarter to a third of the heater room is flat black.
- **Night: FAIL on the night rule**; "the lamplight itself passes". No cool light at all (#1842); half of his
  room still flat black; his window's panes glow warm from the lamp beside them; the lantern is lost in a cream
  patch on the gable behind it.

Its five worst faults are each in both versions of their pair (the first less so): no cool night light; dusk
does not read; the shop's lamp wall at six; half of his room flat black; the same picture at nine and three.

**What it found that the new frames showed, fixed after the round:** a hairline of shadow across the shop (its
"thin dark straight line" in views 1 to 4). A probe traced it to the side window's light: the railway photo
hung across that window (and the clock over its casing), the frame a centimetre in front of the window's light,
and a sliver of the frame's shadow lay in the light's own plane, from the waiting wall to the stair's. It was
there before too, under the wider cone, too thin for the shadow's map to hold. The photo and the clock are
moved clear of the window in the building's spec (`config/buildings/barber.json`, gameplay's: two `at` lines).

**No third round** (two is the most): what is left is on Sean's sheet (#2250) and in the handover: moonlight
indoors (#1842), the evening that does not read as dusk (the sky's colour and the low sun at six: the street's
step), the shop's lamp wall at six, the lamp against his pale gable, and the lift itself.

## The critic's report, as written (round 1)

Chosen versions: **1B, 2A, 3B, 4B, 5B, 6B, 7A, 8B.**

## 1. Per view: which is closer to the bible

| View | Closer | How sure | In one line |
|---|---|---|---|
| 1 | B | leaning | deeper room against the same bright openings; costs shape in the near floor |
| 2 | A | leaning | firmer contrast, less even walls and ceiling |
| 3 | B | leaning | the same as view 2 |
| 4 | B | leaning | the lamps lead; A adds a grey even light over the back wall |
| 5 | B | leaning | the lamp's pool keeps the wall's grain; A's is a blank glare |
| 6 | B | leaning | the same; and the window lights the wall opposite |
| 7 | A | sure | B is a black frame with a small pool |
| 8 | B | sure | A is a black frame |

**View 1 (shop from the back corner, 14:00): B, leaning.** The openings are the same in both (transom
215-285 x 125-155: L 209 against 208; window 378-448 x 125-245: 173 against 167), so the difference is
inside the room: A is lit about a third brighter everywhere. Right wall 600-900 x 60-150: 124 (A), 96
(B). Ceiling 150-450 x 10-90: 87, 70. Lit floor by the door 250-440 x 300-350: 126, 97. Near floor
600-900 x 400-520: 21, 15. B keeps the shadows deep (line 2) and the windows the brightest thing by a
wide margin, as the Trinidad saloon photograph teaches. Not sure, because B pays for it in line 11:
31% of B is under L 16 (A: 21%), and the near right of the room goes shapeless (see section 4).

**View 2 (shop from the street door, 09:00): A, leaning.** B is the brighter one here. Back wall
450-680 x 140-290: 131 (A), 161 (B). Ceiling 350-650 x 10-90: 161, 184. Left wall 60-400 x 90-180: 119,
148. Floor 380-600 x 400-520: 66, 92. The colour of the light is the same in both; it is a change of
level only. In B the three big planes (ceiling, back wall, left wall) sit within L 148 to 184 of one
another and the room reads evenly lit; A has the firmer contrast the bible asks for (line 11) and still
holds its darks (0.7% of the frame is featureless dark, against 0.1%).

**View 3 (the same, 15:00): B, leaning.** The same pair as view 2 with the letters swapped: back wall
157 (A), 125 (B); ceiling 176, 148; floor 89, 65. Same reasons.

**View 4 (the same, 18:00, lamps lit): B, leaning.** The lamp pools are equal (pool at 110-220 x
150-260: 218 A, 216 B). A carries more light everywhere else: back wall 131 (A), 105 (B); ceiling right
of the lamp 144, 116. That extra light is neutral, not warm: on the back wall A is (145,130,96) and B is
(120,103,72), so blue rises by a third and red by a fifth. In A the back wall is as bright at six in the
evening as the chosen picture's at three in the afternoon (125), and evenly so; in B it falls from the
lamps on the left to dark on the right, which is "the rest in warm dark" (line 5) and lamps leading
(line 7). A also clips a larger area (3.2% of the frame at L 215 or more, against 2.4%).

**View 5 (heater room from the passage, 18:00): B, leaning.** A's lamp (760,170) throws a blank glare up
the wall: 5,762 px at L 215 or more in 690-900 x 40-220, with the wood's grain gone inside it (mean
step between neighbouring pixels 1.3 levels, against 11.8 in the lit wall round it). B has 1,144 such
pixels and the grain runs through the pool. B is brighter round the pool (wall under the lamp 700-880 x
250-450: 26 A, 37 B; floor 350-600 x 400-520: 25, 33; barrel 410-495 x 255-360: 31, 41) and still has
35% of the frame under L 16, so the darkness round the pool is kept. Line 10 and line 11 decide it.

**View 6 (heater room toward the back door, 18:00): B, leaning.** The same difference. A's glare above
the lamp (435,195): 685 px at L 215 or more, 139 in B. Right wall 820-950 x 60-500: 28 (A), 44 (B), so
in B the window at 125-290 x 95-330 does light the wall opposite it, as a window that bright should.
Featureless dark: 12.0% of the frame in A, 8.3% in B.

**View 7 (the barber's room toward its window, 20:00): A, sure.** In B the lamp's light stops within
about 150 px of the lamp: gable wall 230-380 x 160-260 is L 34 (A: 74), and the rafters 480-700 x
60-250, the right knee wall 560-790 x 265-330 and the bed 700-790 x 285-350 are all exactly L 8.1 with
no variation at all. 85% of B is one flat value. In A the rafters (L 11.7), the knee wall (27.8), the
crate (515-575 x 295-340) and the bed (13.0) can be read. "The dark is part of the picture" (line 7)
needs something in the dark; B has nothing.

**View 8 (the same room from its window end, 20:00): B, sure.** A is 71% one flat value; only the desk
and a strip of knee wall show (knee wall 560-800 x 265-350: L 13.5). In B the knee wall is 53, the
rafters 560-900 x 20-240 are 23, the floor 560-820 x 380-520 is 29, and the hat on the wall (640-710 x
262-292, L 30) and the bed (110-260 x 365-435, L 11) exist.

## 2. The chosen versions against the bible's lines

Lines not named for a view do not apply to it (9 applies only through the windows; 12 was not judged in
views 4 to 8).

**View 1B.** Keeps: 2 (darks average (25,17,11), umber, floor of the blacks L 8); 3 (nothing
screen-saturated); 10 (the sky in the openings tops out at about (231,228,206), cream, nothing at 255);
12. Breaks: 1, at the openings (a blue-white halo, fault 4); 11 in part (dresser 835-935 x 285-350 is L
9.1 with 95% of its pixels at 11.6 or less: a block with no drawers; near floor 650-900 x 440-530 is 79% under
L 16); the motivated-lighting rule (a lamp-shaped cone of light on the shut door, fault 5). 4 is kept
weakly: the green door and frames read olive-grey ((55,53,45) on the door leaf, green not above red).
6 is not shown: no sun crosses the air in this view.

**View 2A.** Keeps: 1 (ceiling (182,158,123)); 2; 3; 6 (the beam over the bench at 800-950 x 330-470
adds (27,18,13) to what is there at 15:00: the sun's brown-gold, not grey, and it ends in lit patches on
the floor at 740-800 x 420-470; its window is out of frame); 10; 11; 12. Breaks: the motivated rule in a
small way (a flame-shaped hot-spot in the mirror at (262,232), L 234, with every lamp unlit, fault 5).

**View 3B.** Keeps: 1, 2, 3, 10, 11, 12. Breaks: the same mirror hot-spot. Not shown: any sign of the
afternoon sun; left of x 600 and below y 100 this picture and view 2A are the same (correlation 0.997, mean
difference 3.6 levels, light the same colour), so between nine and three only the beam on the right has gone.

**View 4B.** Keeps: 1 (lamp glass (208,188,131), ceiling over the hanging lamp (201,173,116); the pools
are pale cream-yellow (229,224,178), never blue); 2 (darks (27,17,10)); 4; 7 on the left wall. Breaks:
10 (the pools clip flat, fault 3); 3 in one spot (the stove's glow at 575-600 x 395-415 reaches
(175,58,38), and 450 px of it are more than 75% saturated, from a stove that shows no open door); 11 on
the right (bench and floor 720-950 x 400-520: L 10.9, 89% under 16). Not shown: 5. An hour before sunset
there is no low sun, no long shadow and no gold anywhere in the room; the strip of daylight in the far
door (752-760 x 235-318) is a neutral white (174,165,154).

**View 5B.** Keeps: 1 (pool (192,161,109)); 2; 3; 4 (towels cream, tank rust, boards brown); 7; 9 (hills
in the window grey-blue (123,140,149) under a cream sky); 10 (grain held in the pool). Breaks: 11 on the
left (0-150 x 0-540 is one slab at L 9.1; 15% of the frame is featureless). Not shown: 5.

**View 6B.** Keeps: 1 (pool (155,124,83), window light cream (216,212,186)); 2; 3; 4 (the green trim
stays green-olive (43,45,27)); 7; 9; 10. Breaks: 11 in part (wall left of the window, 0-110 x 100-350,
is flat at L 8.8); the motivated rule (a cone of light on the inside of the lower sash, fault 5). Not
shown: 5. The sky in the window (216,212,186) is the sky of view 1 at two in the afternoon
((210,210,192) in view 1B's transom); nothing in the window says the sun is an hour from setting.

**View 7A.** Keeps: 1 (the lit wall is gold, (221,209,153) at the core, (99,71,39) on the gable); the
form of 7 (a pool and darkness). Breaks: 8 and the night rule (no cool light at all: not one pixel in
the frame has blue above red; the window panes 395-445 x 222-285 are a warm brown (97,70,37), and no
cool patch lies on the floor); 2 for the same reason (the black is a warm-neutral (9,8,6), not the
olive-black the bible gives the moon); 11 (58% of the frame is that one value: fault 1); 10 (fault 2);
the motivated rule (no lamp can be seen where the light is: fault 2).

**View 8B.** Keeps: 1 in hue (knee wall (74,50,26), desk (109,70,41)); the form of 7. Breaks: 8 and the
night rule (no cool pixel; the window is behind the camera and throws nothing on the floor in front of
it, floor (44,26,17)); 11 (33% of the frame is the flat black; the far gable end is gone); 3 is
strained (mean saturation 0.63, the highest of the eight; a fifth of the coloured pixels are red rather
than orange, the rafters (35,21,13)).

## 3. The five biggest faults in the chosen versions

**1. The night is murk, not night (views 7A and 8B; also the evening's dark walls).** View 7A: everything
right of x 800, the floor right of x 620, the top 120 rows and the left edge are exactly L 8.1, (9,8,6),
with no variation (58% of the frame). Along the floor at y 360 the light runs 17.7 at x 520, 10.5 at x
560, 8.1 from x 640 on, and never moves again. View 8B: the same for 33% of the frame (0-520 x 180-540
but for the bed and a little of the left wall).
Multiplying the picture by five shows nothing there. Neither view has any cool light: no pixel with blue
above red, no night sky in the window, no patch on the floor. The bible's night rule asks for warm
lamplight leading, cool moonlight as the accent, and, with no moon, a faint cool light "so the darks
read as night, not murk"; line 11 asks that the darks hold their shapes. The same flat black makes the
slabs at view 5B 0-150 x 0-540 (L 9.1) and view 6B 0-110 x 100-350 (L 8.8). Likely cause, from the
pictures: the lamp's light ends at a fixed distance, nothing else lights the room (no sky or moon
through the window, no bounce), and the black is then lifted to one flat value.
Crops: `crops/fault1_view7A_night_murk.jpg`, `crops/fault1b_view8B_night_murk.jpg`.

**2. The attic's light has no lamp, and it clips (view 7A, 300-400 x 260-335).** 4,698 px sit on a flat
plateau at L 215 to 229, (229,225,176). Inside it there is no lamp: no chimney, no flame, no bracket.
The chair's seat (about 320-355 x 326-334) is bare, and from the other end (view 8B, 815-960 x 325-490) the
desk carries only a book and the chair nothing. The wall simply glows. The motivated rule's third point
(every light has a believable period source) is the one it calls non-negotiable; line 10 asks highlights
to roll off, not to sit flat. Likely cause: a light placed in the air above the chair with no lamp to
carry it, or a lamp so small that the glow round it swallows it; the picture cannot say which.
Crop: `crops/fault2_view7A_lamp_no_source_clipped.jpg`.

**3. The shop's lamp pools clip to flat patches (view 4B, 102-261 x 131-237 and 262-359 x 167-261).**
8,639 px and 2,959 px at L 215 to 229, all near (229,224,178). Inside the patches the wall's boards are
gone (mean step between neighbouring pixels 0.5 and 0.9 level, against 2.0 and 5.5 in the lit wall just
outside them) and the two wall lamps at (168,224) and (332,234) are pale ghosts in their own glare. 2.4%
of the frame is at L 215 or more. Line 10 is broken and "clipped white highlights" is committed in form, though the clip is to
cream and not to screen white. Likely cause: the lamps are too strong for a pale wall a hand's breadth
behind them, with a glow added on top.
Crop: `crops/fault3_view4B_clipped_lamp_pools.jpg`.

**4. A blue-white halo round the street door and window by day (view 1B, 190-310 x 95-310 and 360-470 x
105-260).** 3,398 px round the door frame and transom and 913 round the window frame have blue above
red, mean (97,112,118), up to 43 levels bluer than red; at (250,120) the pixel is (96,116,127). It is the
only cold colour in the three day pictures and it sits on the brightest edge in the frame. Line 1 says
highlights are gold, never white-blue, and the motivated rule lists cold light indoors under "never".
Likely cause: a glow round the bright openings that takes the colour of a blue sky or a cool haze, not
of the cream daylight inside the opening ((229,225,199)).
Crop: `crops/fault4_view1B_blue_white_halo.jpg`.

**5. The openings' light shows as a lamp's cone, and as a flame in the mirror (views 1B, 6B, 5B, 2A,
3B, 4B).** View 1B: on the inside of the street door, which is shut but for a 15 px gap, an arch-topped
cone of light at 232-300 x 218-300, L 90 at its top (255,230) against 53 on the door above it, at two in
the afternoon. View 6B: the same shape on the inside of the frosted lower sash, apex at (222,230), L 213
at (230,245) against 103 at (155,245); view 5B has it at (565,225); view 1B again at the window,
(410,190). Views 2A and 3B: an oval flame-like hot-spot in the mirror at (262,232), L 234,
(251,233,187), the same at nine and at three with no lamp lit. A window does not light its own glass in
a cone and a shut door does not carry a pool of light on its inside; these read as spot lamps, which
1882 did not have. Likely cause: the daylight of each opening is a cone-shaped light set in the middle
of the opening and aimed down into the room, close enough that its edge lands on the door leaf and the
sash, and bright enough to show as a point in the mirror. If it is instead a lamp outside each opening,
it is burning at two in the afternoon and shining through a solid door.
Crop: `crops/fault5_cone_lights_and_mirror_hotspot.jpg`.

Smaller faults, not in the five: nothing in views 4B, 5B or 6B shows the low gold sun of line 5; the
stove's red glow in view 4B (above); the green paint reads olive in every view; in views 7A and 8B every
coloured pixel lies between red-orange and yellow-orange, so with the cool light missing the night
pictures are one colour.

## 4. Where the version not chosen was better

- **View 1A** holds the near half of the room: near floor 650-900 x 440-530 is 35% under L 16 (B: 79%),
  the right-hand dado 920-960 x 300-520 is L 20 (B: 15), and 4.0% of the frame is featureless dark
  (B: 6.9%). The blue halo is less plain (3,506 cool pixels against 4,326). It also reads more like two
  in the afternoon.
- **View 2B and view 3A** hold the near chair (0-160 x 370-520: L 15, against 11) and, in 3A, the right
  floor (720-950 x 400-520: 29% under L 16, against 54%). Their spread of tones is nearer the saloon
  photograph's (mean L 91 and 87 against the photograph's 92; 5.5% and 8.5% under L 16 against its 6.1%;
  the chosen 2A and 3B have 11.7% and 16.6%).
- **View 4A** holds the bench and the floor on the right (720-950 x 400-520: L 13.6 against 10.9; 73%
  under L 16 against 89%) and the far doorway (5.7% under L 8 against 16%). Its mirror has no hot-spot
  (brightest point L 172 against 229).
- **View 5A and view 6A** have the darker surround, so the pool is more decided (view 5 wall under the
  lamp L 26 against 37; view 6 right wall 28 against 44) and the lamp's own body stays dark with a flame
  on it, where in 5B the lamp's body is as pale as its flame.
- **View 7B** clips less (2,151 px at L 215 or more against 4,698). Nothing else.
- **View 8A**: nothing.

## 5. Verdict on the chosen versions

**Day (views 1B, 2A, 3B): FAIL, narrowly.** Views 2A and 3B keep the lines that apply (warm light, umber
shadows, a faded palette, highlights that roll off, firm contrast with the darks held) and would pass on
their own, with the mirror hot-spot as their one fault. View 1B breaks line 1 at the door and window with
a blue-white halo of some 4,300 px and puts a lamp's cone on a shut door at two in the afternoon.

**Evening (views 4B, 5B, 6B): FAIL.** The lamps are gold and lead, and views 5B and 6B have pools with
real dark round them and the wall's grain inside them; but view 4B's pools clip to flat patches (line
10), nothing in the three views shows the hard low sun an hour before sunset (line 5), and a flat black
slab takes 15% of view 5B.

**Night (views 7A, 8B): FAIL.** A third to more than half of each frame is one flat black with nothing
in it, there is no cool light of any kind against the night rule, and the one light has no lamp that
can be seen and clips where it falls.

**The bible's "never" list.** Committed: crushed blacks, at night and in the evening's dark walls (the
black is lifted to L 8 but is shapeless, which is the fault the line names); clipped highlights (views
4B and 7A; clipped to cream, not to screen white); cold light indoors (the blue-white halo, view 1B); a
light with no believable source (the attic, view 7A; the cones on the door and sashes). Not committed:
milky haze, grey or white shafts, flat even light, posterising, teal-and-orange. A single-colour filter
is not shown, but views 7A and 8B are one colour in effect. "Light that ignores the time of day" is
committed in a small way by the cone on the street door at 14:00, and the windows at 18:00 show the same
pale sky as at 14:00. No view has a face in it, so "a lit face with no source" could not be tested.

## The critic's report, as written (round 2)


**Verdict: day PASS (narrow) / evening FAIL (narrow) / night FAIL (on the night rule; the lamplight itself passes).**

| View | Closer to the bible | How sure | The deciding point |
|---|---|---|---|
| 1 shop, back corner, 2 pm | **A** | leaning | B has a lit patch on the open door with nothing to cast it |
| 2 shop, 9 am | **B** | leaning | A is the flatter, and its beam has no lit patch under it |
| 3 shop, 3 pm | **A** | leaning | B is evenly bright, almost no shade left |
| 4 shop, 6 pm | **A** | leaning | B's glow swallows the lamps and veils the dark wood |
| 5 heater room from the passage, 6 pm | **A** | leaning | A's lamp makes the tighter pool with darker surround |
| 6 heater room to its back door, 6 pm | **B** | sure | A has a lamp-shaped lit bar in the window where no lamp is |
| 7 barber's room to the window, 8 pm | **A** | sure | B is 90% flat black and its light has no lamp |
| 8 barber's room from the window, 8 pm | **B** | sure | A is 86% flat black, nothing to read |

All coordinates are pixels in the 960x540 frame; boxes are (x0–x1, y0–y1); colours are median RGB; "lum" is luminance 0–255.
Measured with PIL and numpy only. The black floor of every frame is (9,8,6), lum 8.

### 1. The eight views

**View 1: A, leaning.** B puts a grey-green, arch-topped patch of light on the dark open door leaf at
(222–286, 194–284), hard top edge near y=215 (door lum 68 against 37 in A), with nothing that could cast it, on
the focal point of the frame; A's door stays a dark shape against the transom, as it should. Not a clean win: B
has the deeper shade (floor (700–900, 420–520) lum 13 against 17) and a side window that lights its own sill
((30–70, 235–330) lum 50 against 20, where A's window gives the room nothing at 2 pm).

**View 2: B, leaning.** A is the flatter: back wall (450–680, 140–290) lum 152 and floor (420–700, 430–530) lum
93, against 132 and 66 in B, and its beam over the bench (800–940, 330–470) is a veil with no lit patch under
it. B's beam lands on a patch on the bench seat (862–945, 393–432). B carries a false flame in the mirror at
(262, 232).

**View 3: A, leaning.** The same as view 2: B is evenly bright (back wall 152, floor 93; A 126 and 65) with
almost no shade in the room; A keeps the right side in brown dark and the bench still reads ((820–940, 340–460):
half under lum 12, a quarter in B). A has the same false flame in the mirror at (262, 232).

**View 4: A, leaning.** B's glow swallows both wall lamps at (165, 215) and (328, 225) (the fixture reads lum
182–212, the same as the wall) and lays a cream veil over the dark mirror frame (240–298, 202–214): its darkest
tenth is lum 81 against 32 in A; B's wall is also paler, (228,217,157) against A's more golden (226,206,144).
A keeps the lamps as objects and the dark wood dark. B does keep the rest of the room darker (floor 42 against
54), which is right, so only leaning.

**View 5: A, leaning.** A's lamp at (760, 170) makes a pool with a hotter core and a quicker fall-off (column
x 770–810: lum 223 at y≈100 down to 38 at y≈280; B 212 down to 55) and a darker surround (wall (700–880,
300–480) lum 22 against 28). A has a small false lit shape in the window at (543–563, 215–236) that B has not.

**View 6: B, sure.** A puts a pale green-white lit bar with a bright cap on the mullion of the lower sash at
(205–245, 226–335) (mullion lum 151 against 23 in B), with a pool on the frosted glass round it: it reads as a
lamp standing in the window, on the brightest part of the frame. Otherwise close; A's lamp pool at (430, 170)
is slightly the better.

**View 7: A, sure.** B is 89.7% under lum 12: rafters, right wall and floor are flat (9,8,6), and its one pool
comes from chair-seat height behind the chair (peak at (345, 314)) with no lamp drawn there. A has a hung
lantern at (362, 268), a pool on the gable wall, and rafters (450–700, 60–240), side wall (560–760, 265–340)
and floor that hold their shapes.

**View 8: B, sure.** A is 85.5% under lum 12; everything left of about x=630–710 is flat (9,8,6). B shows roof
boards, rafters, wainscot, floor and, just, the bed at (120–260, 365–430), with real dark still on the left.

### 2. The chosen eight as a set (1A, 2B, 3A, 4A, 5A, 6B, 7A, 8B)

### Day (1A, 2B, 3A): PASS, narrowly

For it:
- Highlights are cream and unclipped: the transom in 1A (215–285, 125–150) is (229,225,199); nothing is over
  lum 243 in any frame but one dust speck.
- Shadows are umber, not grey, and hold their shapes: floor in 1A (700–900, 420–520) is (26,15,9); about 0.2%
  or less of any frame is below lum 5.
- Wood, paint and marble keep their own colours; contrast is firm in view 1.

Against it:
- **9 am and 3 pm are the same picture.** 2B and 3A differ by 5.8 levels on average; the floor light and the
  chair's shadow at (150–520, 380–520) differ by 3.0; the lit patch on the bench (862–945, 393–432) has the same
  shape at both hours. That is the "light that ignores the time of day" never.
- A false flame in the mirror at (262, 232) in 2B and 3A, with every lamp out.
- A blue-grey glare ring round the transom and door edge in 1A: (196–212, 115–200) is (90,101,105). It is the one
  cool highlight of the set, against line 1.
- Views 2 and 3 are soft: the whole pale wall sits at lum 126–152 and there is no sun patch anywhere; short of
  the reference saloon's contrast.

It passes because each frame alone keeps the dozen lines and breaks a "never" only locally. If the morning has
to look different from the afternoon, it fails.

### Evening (4A, 5A, 6B): FAIL, narrowly

- **Nothing says "an hour before sunset."** The sky in 6B's window (130–205, 100–150) is (220,216,192); the
  2 pm sky in 1A (380–440, 130–180) is (227,224,197). The hills in 5A (548–576, 184–200) are (122,140,151) and
  the neighbouring wall in 6B (128–172, 158–212) is (138,147,150): cool grey-blue. No gold, no long shadow, no
  sun shaft, no lit dust in any of the three (lines 5 and 6).
- **View 4A's lamp wall is a flat plateau:** lum 189–215 unbroken from x≈80 to x≈340 at y≈130–260, no dark
  between the three lamps, and brighter than the same wall in daylight at 3 pm (146 in 3A), while the right third
  (820–940, 340–460) is 93% under lum 12. It reads as night with one floodlit wall, not dusk.
- A quarter to a third of 5A and 6B is flat (9,8,6) with no texture: (0–130, 100–500) in 5A is 95% under lum
  12; (0–110, 60–360) in 6B is 100%.

What passes: the lamps are gold ((224,198,134) in 5A's pool), nothing clips (max lum 233–239), the pools on the
plank walls in 5A and 6B fall away properly, the shadows are umber, the hills pale to grey-blue (line 9).

### Night (7A, 8B): FAIL on the night rule

- **No cool light at all.** Pixels with blue above red: 0.01% of 7A, 0.00% of 8B. Every lit pixel of 8B lies
  between hue 16° and 34°: one colour.
- **7A's window glows warm fog** in the middle of the frame: panes (395–442, 222–285) are (163,130,74), lum 133,
  brighter and warmer than any night outside. It should be the cool accent, or dark.
- **The darks read as murk, not night:** 8B's left 40% (0–400, 100–500) is 98% under lum 12; 7A's right end
  (780–960, 100–500) and upper left (0–300, 0–120) are 100% flat (9,8,6).
- 7A's lantern at (362, 268) is no brighter than the wall behind it ((229,222,167) against (229,224,170)): the
  source disappears into a cream plateau at (295–404, 193–316).

What passes: a warm pool with real darkness round it, nothing clipped (max lum 230), a believable source (a
hung lantern), and the lit side holds its shapes. One cool window and a faint cool patch would turn this.

### 3. The five worst faults left in the chosen frames

| # | Where | What | Also in the other version? |
|---|---|---|---|
| 1 | View 7A, window (395–442, 222–285); all of 7A and 8B | No cool night light anywhere; the window glows warm fog, (163,130,74) | No cool there either (7B panes (39,26,15)); the glowing panes are only in A |
| 2 | Views 4A, 5A, 6B; windows at 6B (125–270, 95–215) and 5A (546–578, 165–215) | Dusk does not read: sky and hills the same as at 2 pm, no gold | Yes, the same (6A sky (219,215,192); 5B hills (126,148,157)) |
| 3 | View 4A, lamp wall (80–340, 130–260) | Flat plateau at lum 189–215, no dark between the lamps | Yes, and worse (196–225, and the glow hides the lamps) |
| 4 | View 8B (0–400, 100–500); view 7A (780–960, 100–500) | Half the room is flat black; the bed barely separates (max lum 34) | Yes, far worse (8A 85.5% and 7B 89.7% under lum 12) |
| 5 | Views 2B and 3A, floor (150–520, 380–520) and bench (862–945, 393–432) | The same picture at 9 am and 3 pm | Yes (2A against 3B: 3.4 levels) |

Next in line, all in the chosen frames:
- 2B and 3A: false flame in the mirror at (262, 232), peak lum 234. Not in the other version (peak 160).
- 1A: blue-grey glare ring at (196–212, 115–200). Also in 1B.
- 1A: thin dark straight line from (260, 230) to (372, 283) across the door and wainscot; 4A: the same kind of
  line from (570, 353) to (680, 310) behind the stove. Not in the other version.
- 5A: false lit shape in the window at (543–563, 215–236). Not in 5B.
- 2B: one dust speck at (951, 455) is (255,243,232), the only pixel over lum 243 in the set. 2A has one at (869, 426).

### 4. What looks like a rendering bug rather than a lighting choice

In every frame, whichever I chose:

- **1B, door:** an arch-topped grey-green patch of light on the open door leaf at (222–286, 194–284). A lit shape
  with no source.
- **6A, window:** the lower sash's mullion and a cap under the meeting rail lit pale green-white, (155,152,118),
  at (205–245, 226–335), with a pool on the frosted glass: as if a light sat just inside the glass. **5A** seems to
  show the same window from the passage, with the same shape at (543–563, 215–236).
- **2B, 3A, 4B, mirror:** a flame-shaped glow at (262, 232), peak lum 229–234, at 9 am, 3 pm and 6 pm alike. At
  6 pm a lamp could explain it; at 9 am and 3 pm no lamp is lit.
- **1A, 2A, 3B, 4A, thin lines:** a hairline dark straight diagonal with no cause, (260, 230) to (372, 283) in
  1A and (570, 353) to (680, 310) in the other three.
- **7B and 8A, the night light:** the glow comes from chair-seat height behind the chair (peak (345, 314) in 7B)
  and the lantern that 7A shows at (362, 268) is not there. The pool also stops dead: beyond it the frame is
  flat (9,8,6) with no fall-off (in 8A everything left of x≈630–710).
- **7A, window panes:** lit like a frosted sheet at night, (163,130,74). Glass seen from a lit room at night
  should be dark.
- **2B and 3A, bench:** the lit patch at (862–945, 393–432) is the same shape at 9 am and 3 pm, so that light is
  fixed and not the sun. In 2A the 9 am beam over the bench has no patch at all.
- **2A and 2B, dust:** a single oversized speck at near-white, (869, 426) in A and (951, 455) in B, in shade.
- **View 4, both:** the kettle on the closed stove is lit orange from low on its left at about (636–648,
  345–356), and the hearth at (572–610, 405–440) is (150,72,42), the most saturated colour in the set.
  Believable only if the stove's door is on its left end.

### 5. One thing I was not told but can see

The sixteen frames look like two families, told apart by their marks:
{1A, 2A, 3B, 4A, 5B, 6B, 7A, 8B} has more fill, crisp lamps and the hairline dark lines;
{1B, 2B, 3A, 4B, 5A, 6A, 7B, 8A} has darker rooms, glow round the lamps, the mirror flame and the lit shapes at
the door and window. This is my inference from the pictures. I chose the first family in views 1, 4, 6, 7 and 8
and the second in views 2, 3 and 5. The second has the better daytime contrast and lamp pools; it loses on its
sourceless lit shapes and on a night that is all black.

Crops and difference maps are in `crops/` beside this file (`diff_vN.jpg`: red where A is brighter, blue where
B is).
