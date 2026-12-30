# True daylight at the valley's four places (#2301): the blind critic

Five stills off the GPU at two in the afternoon (the crossroads, the saloon's steps, its bar, the East Road, the street), under
neutral names, judged as "a real place in real light" against the look bible's day rules and its four daylight photographs only.
The stills stay off main: `gpu-renders`, `occ-2301e/s/*_mine.jpg` (round 1), `occ-2301f/s/*_mine3.jpg` (round 2).

## Round 1: FAIL

"The skies, exposure and sun/shade split are broadly right. The ground, the horizon and the figures break the illusion at a glance."
Crossroads 4.5, steps 3.5, bar 4, road 5, street 5, of 10. (It had been told of the grey boxes: lots with no building yet.)

| Its fault, worst first | What was done |
|---|---|
| Ruts broken into "regular black pixel dashes and moiré arcs" | **Fixed**: a graphics card blends a texture in 1/256 of a texel, 8 mm stairs on the road map; `map_fine` blends that read exactly. On main too, and in no software render |
| Men and horses flat and faceted, one bay repeated | Left: characters, and the horses' coats (the sheet for Sean names it) |
| The far hills' feet "a lake or sea" | **Fixed**: thinner, evener air by day (`light.far_haze`, `light.far_even`) |
| The porch's shade too black and brown | **Opened**: `light.bounce_day` 0.27 to 0.42 and less warm. The doorway's own recess is still black (the rooms' light, #2163) |
| The bar: no window light, specks along the ceiling's edge | Left: the rooms' light (#2163) |
| Trees dark clumps with a pale second crown; orange grass | **Fixed**: the leaves lit through, their flat sheen gone; the dry grasses straw |

## Round 2 (a fresh critic, the same brief): FAIL, "but closer" outdoors

Crossroads 5, steps 4, bar 4, road 5, street 5. "Sky, sun, deck timber and rutted dirt largely hold." The ruts, the leaves' second
crown and the orange grass weren't raised again. Asked for a second verdict on the outdoors alone (light, ground, timber, plants,
distance): FAIL, but closer. No third round (the rule: never more than two, then Sean).

What it still marks, worst first:

1. **The shade is warm brown, not sky-lit**: shaded dirt L* 37, b* +12 against the sun's L* 59, b* +20. This work's own dial
   (`light.bounce_day`, `bounce_tint`): the shade was opened, not cooled.
2. **The saloon door's recess** at L* 2: older; the rooms' light (#2163).
3. **The bar** evenly amber, no window's falloff, gaps along the ceiling's edge: older (#2163).
4. **The far hills' foot** still reads as water, with its broken white lines: older land, thinned air.
5. **The horses** all one bay, hard-edged planes; the men the same: older.
6. **The ground and trees**: a second, darker wedge in the crossroads' shade; the plants' weak contact shadows; dense crowns.
