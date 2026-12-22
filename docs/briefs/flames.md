# Brief: the flames redone (#2166)

Real-looking fire, smoke and embers from our own Blender fire simulations, cheap enough for a street on fire.
Replaces `fire-look.md` (the painted look's fire). Art's; how fire spreads and what that costs is gameplay's (#1129).

## What makes fire read as real

From stills of wood-frame houses burning (Wikimedia Commons; looked at, not kept here: "House fire in Waikanae
16 May 2026" P 08 and P 37, CC BY-SA 4.0; "House Fire in Hickory Mississippi", CC BY 4.0; "38th Dupont House Fire",
CC BY 2.0; "Packer Mansion Fire", public domain) and what is known of how flame burns:

1. **It's light, not paint.** The soot in it glows by its heat, 1,000 to 2,000 K: deep orange through most of it,
   yellow only where it's thick and low, red-brown and see-through at the tips. By day it's still saturated orange
   and it hides what's behind it; it isn't a pale glow on the sky.
2. **Sheets and folds, not tongues.** Thin sheets of flame roll and fold, tear off, and go out in the air: hard, bright
   folded edges with dark gaps between, a ragged top, scraps let go.
3. **It moves fast and up,** quicker at the top, puffing two or three times a second for a small pool and slower the
   bigger it is; and it never repeats.
4. **The fuel shows in the smoke.** Kerosene and paint give thick near-black smoke straight off the flame; dry pine
   gives thinner grey. It heaps up in billows, dark beneath, lit from the side the sun's on, thins to blue-grey and
   leans with the wind. At night its foot takes the fire's orange.
5. **It pours out of openings** from the top half of a window and climbs the wall over it; a roof burns along
   its whole ridge and leans together into one fire.
6. **It lights everything near it,** in time with itself, and the wood it leaves is black, cracked in blocks, with
   the heat in the cracks.
7. **Embers** drift, wander and die red; the air over it shakes.

Not found: real footage or free stills of a lamp spill, a campfire or a burning coat (Commons asks automated visitors
not to fetch in bulk, and the video sites aren't open to these sessions). Those three were judged on points 1 to 7.

## What was wrong with the old flames

The flipbooks of 2026-10-21, made for the painted look:

- the simulation was cut into **flat bands of the painting's colours, on squares** 24 to a metre fixed in the world:
  posterised pixel art, in a game that is now lit and photographed as real;
- 32 to 64 squares a flame, one card a burning board, so a wall was a row of the same flame;
- drawn round the tone curve (its inverse applied), so it ignored the exposure and the grade everything else has;
- a lamp's spill was forty drawn teardrop sprites, blue to orange;
- its light flickered by three sine waves, out of step with the flames;
- the smoke was pixel puffs, and the char was square speckle.

Old beside new: `docs/briefs/flames/` (`spill`, `window`, `roof`: old left, new right).

## How it's made now

- **The library:** five fires and a billow, simulated in Mantaflow (Blender 5, headless) by `tools/blender/fire/`,
  up to a million cells each: a lamp spill (1.6 m), licks along a board, fire out of a window, a roof
  (4.6 m), a man alight, and a ball of smoke cut out of a rising column. Drawn through by emission and absorption, so a
  frame holds how bright, how hot, how sooty and how lit its smoke is, not a picture.
- **64 frames at 30 a second, blended along their motion** both ways, so it never steps; the loop is cross-faded, and
  every card starts and runs at its own time, some mirrored.
- **In the game** (`FireLook`, LAYOUT "src/fire"): three colours by each pixel's heat, dull red to yellow, through the
  game's own exposure, tone curve and grade. The grade pulled every mid orange toward grey and with it the flames
  (mauve bodies, mustard hearts); it now leaves alone oranges as strong as only flame is (`grade.orange_keep`). Three draw calls for everything alight. Burning boards near each other burn as one
  fire; far fires are one card a lump, without shimmer.
- **The light** is the sheet's own brightness frame by frame, a few real lights shared out to the biggest fires.

## Judged

In the valley (`tools/fire_views.gd`), against the points above and the look bible: warm lights, brown-black shadows,
the moon's cool outside, highlights rolling off and not clipped, no milky haze. Two blind rounds, old and new unlabelled:

| | Which | Round 1 (photographs / bible) | Round 2 |
| --- | --- | --- | --- |
| A lamp spill in saloon B, night | new, "by a mile" | 6 / 6 | 6 / 6 |
| Out of the barber's window, night | new, "clearly" | 4 / 5 | 5 / 7 |
| The store's roof, dusk | new, "overwhelmingly" | 7 / 7 | 7 / 8 |
| Verdict | | narrow FAIL: smoke in separate balls, the window's flame pasted on | **PASS, narrowly** |

Between them: one rope of smoke, black at its root; flames that puff, with hotter hearts; fire seated in its opening
with its own light outside; and char that fell behind the scanned boards in stripes put right. After round 2 (its cheap
advice, not judged again): stronger firelight, no crimson in the tips, more of the fire's glow under the smoke; and the
spill's missing smoke, which was a fault: the outdoor wind blew it into the camera indoors, and it had no light on it.

**Left, if it's worth another go:** the window is the weakest; a burnt pool under a spill; a burning building's columns
running together into one plume.
