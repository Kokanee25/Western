# The hotel's lighting pass (#2163): the blind critic

One critic, blind: pairs of the same view before and after the pass, as A and B in an order it wasn't
told, with the look bible (`docs/concept/look-bible/`) and nothing about what changed. It names the closer of
each pair, judges the chosen ones against the bible's lines, lists the five worst faults and anything that
looks like a rendering mistake, and gives a verdict. It was told the rooms are only part-furnished and to
judge the light, not the furnishing.

## Round 1 (2026-12-25): PASS by day (narrowly), FAIL in the evening and at night

Sixteen views: eight by day (the lobby at ten, the bar and room 6 at four, the stair hall at noon), eight in
the evening and at night (the lobby at half past eight, the dining room at half past six, the parlour at
eight, the bar, the suite's parlour and the stair hall at nine, the upper hall at ten).

Before: views 01 to 06 are software frames from the same runs as their afters (01 and 02 as the building
stood; 03 to 06 with the day's dials as they stood and the lamps already as in the pass); views 07 to 16 are
the GPU's frames as the building stood (`light-five-2`). After: software frames of the pass as it then stood
(no GPU could be had: `light-hotel-1` and `light-hotel-2` found no card, $0). The key, kept from the critic:
the new render was A in views 02, 05, 06, 07, 08, 09, 11 and 16, and B in the rest.

So it chose:

- **the new render in all six day views with a like-for-like pair** (the lobby twice, the bar twice, room 6
  twice; sure in the bar from its counter and room 6 from its window): with less of the windows' own light
  on the paper "the contrast is firm", the floor and far walls sit "a clear step darker" than the ceiling and
  the lamp's pool and the lit wall "stand out", where the old "lifts everything to one even yellow". It also
  says the new lobby is "on the dark side for ten in the morning".
- **the stair hall as it was** at noon (07 and 08, leaning; its befores are the GPU's, brighter): in the new
  one "the whole stair is one black mass", in the old "the tread nosings catch a line of light".
- **the new render** in the lobby toward its doors at night (10: the old has "the glowing spot on the door
  leaf" and two dark bands on the clock wall "with no object"), the parlour (12, near a tie) and the stair
  hall at night (15).
- **the building as it was** in the lobby from its corner at night (09, sure: the new one's left third is
  nearly black and "a tall glare runs up the door frame beside its lamp"), and in the dining room, the bar
  and the suite's parlour (11, 13, 14, leaning, all for one reason: the new lamp "hangs a lamp-shaped shadow
  under the lamp, as if it were lit from the room", the old "throws its shadow straight down the wall as
  under a real lamp"), and the upper hall (16, "a tie if the grid is only the renderer").

**By day: PASS, narrowly.** Cream to gold light, umber shade, materials keeping their colour, almost nothing
clipped; "the bar and the bedroom are the best of the set". Against it: the stair black at noon, a grey halo
round a street window, no sun in the air over the sun's patches, and the window light's hard curved edge on
a side wall.

**Evening and night: FAIL.** Every lamp is gold and has real dark round it, nothing clips. Against it: the
night rule ("no cool moonlight or night-sky light comes through any window or door in any view ... the darks
read as murk, not night"), the darks crushed (43 to 52% of the bar's, the stair's and the parlour's frames
within 12 of black), "light that ignores the time of day" in the dining room at half past six, and the
lobby's lamp sitting on the wall clock.

Its five worst faults, worst first:

1. **The bar at nine, the left half of the frame**: counter, back-bar and floor solid black. In both
   versions.
2. **The dining room at half past six, its two street windows**: a flat cream-white wall in full daylight
   shows through them half an hour before sunset and none of that light enters. In both versions. (The same
   as the barber's at six: the street's step.)
3. **The stair hall at nine**: nearly all black, stars in the landing windows but no cool light from them,
   round glow spots on the stair. In both versions (the right-hand spot brighter in the old).
4. **The lobby toward its doors at night, the clock wall**: "the lamp sits right on the wall clock, so the
   clock face is the brightest thing in the room and reads as the light itself", with a hard black shadow
   above and below it; the right 40% of the frame black. In both versions for the clock.
5. **The stair at noon**: the stair and both stringers black under three windows. In both, worse in the new.

What it took for rendering mistakes: the window light's hard curved edge on a side wall (the lobby, the
stair hall; both versions); the round glow on the bar door's leaf (the old only); sky through gaps between
the joist ends at the top of the stair hall's back wall and behind the gallery's balusters (both); a
grey-blue lit rectangle in the floor behind the bar's counter (both); a faint haze low by the stair hall's
back door (both); slits of lamplight through a board partition and a door (both); the glow spots on the
stair at night (both); thin black dashes on the upper hall's lit ceiling (worse in the software frame); and
the lamp-shaped shadows above.
