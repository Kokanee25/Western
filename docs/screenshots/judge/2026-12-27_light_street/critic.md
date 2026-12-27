# The street's twilight (#2163): the blind critic

One critic, blind: pairs of the same view of Main Street from the crossroads, as it stood and with the twilight,
as A and B in an order it wasn't told, with the look bible (`docs/concept/look-bible/`), five of its pictures
(Remington's nocturnes and "Fired On", Bierstadt's sunset, "Fight for the Water Hole") and nothing about what
changed. For each pair it names the closer to the bible, says whether it reads as its moment and whether the
street can be read, and lists the faults; then it takes the better of each pair as one morning and one evening
and passes or fails them. Every frame is the valley on the GPU at 1280x720 (job `light-street-3d`). It was told
to leave out the white boxes west of the crossroads (unbuilt lots), the people and the horses.

The twelve views of round 1, by the hour of 24 June: 20 minutes before sunrise looking east and west (01, 02);
dawn, the sun 4 degrees up, east into it and west (03, 04); the sun a degree up in the evening, east and west
into it (05, 06); 13 minutes after sunset, east and west (07, 08); half an hour after, east and west (09, 10);
50 minutes after, west (11); the middle of the night, a low half moon, east (12).

## Round 1 (2026-12-27): the twilight in ten of the eleven pairs it changes, and a FAIL against the bible

The key, kept from the critic: the twilight was A in 01, 05, 06 and 07, B in the rest.

- **It chose the twilight in ten of the eleven pairs it changes** (12, the night, is the same picture twice, and
  it said so): "gold low in the east, lavender above, coral clouds" before dawn; "mauve sky, pink band over the
  earth's shadow, lamps taking over. Best frame" 13 minutes after sunset (as it stood: "maroon sky does not
  happen"); "slate dusk, lamps the only warm thing" at half an hour; "last plum glow" at fifty minutes. As it
  stood it could not read the street in seven of the eleven; with the twilight it could, if barely, in all.
  It held that the twilight skies are "well observed and faded" (rule 3), that nothing clips (rule 10) and that
  the lamps are warm.
- **The one pair it gave to how it stood was dawn looking east (03)**, for a fault in the picture and not the
  light: black, hatched blocks on the jail's stone wall in the twilight's frame. They are not in the same frame
  of the round before, nor in the other picture of the pair. Looked into below.
- **FAIL, three ways**:
  1. *Rule 11 (the darks hold their shapes), views 01, 07, 09, 10, 11*: under a lit dusk sky the road is at the
     black floor. "Lower half near black"; "road at the black floor though it sees the whole sky and the walls
     read".
  2. *Rule 5 and "a light ignoring the time of day", view 05*: with the sun a degree up in the west there is a
     gold band on the east horizon, more saturated than the west's own glow, so the frame reads as dawn; and no
     gold faces, long shadows or disc.
  3. *Rule 8 and the night rule, view 12*: the night street has no moonlit ground or cast shadow; the lamps and
     not the moon lead. (Not the twilight's: the same picture both sides. The night street is as Sean chose it on
     #2162, answer 2A.)
- **Also named**: stars in a bright twilight sky (20 before dawn, 90 "fat" ones half an hour after sunset); no
  dust or haze into the low sun (03, 06); the far plain under the dawn sun a teal band that "reads as sea" and a
  turquoise peak in the west at dawn (rule 9 asks grey-blue); sky corners nearly a stop darker (08); a glowing
  slit on the left wall with no source (04, one of the unbuilt boxes).

## What was done about it, before round 2

- **The road under the dusk sky (rule 11)**: the sky's fill on the ground was the day's, which the look keeps
  deep beside the sun (a sky-lit road measured 50 to 70 times under the sky in the picture; the sunlit road at
  noon 5). With the sun down there is no sun to set the shade against: `sky.twilight_fill` times the sky's fill
  from the sun on the horizon to 12 degrees under it (`RealSky.twilight_fill`), back to the night's own by 18.
- **The gold band away from the sun (view 05)**: the model's single scattering leaves the sky low and opposite a
  sun near the horizon gold. The blue hour's tint now starts there from the sun 4 degrees up (the earth's shadow
  rising), its full share by the time the sun is on the horizon; the sun's own side is untouched. The evening's
  sun is now also judged at 4 degrees up (19.0), as dawn's is: at a degree up it is behind the western hills,
  which is why view 05 had no disc, lit faces or shadows.
- **The stars**: none till the sun is 6 degrees under, all by 13 (`sky.stars_first`, `sky.stars_all`); they came
  out from 2 degrees under, which suited a sky that went black at sunset.
- **The teal band and the turquoise peak (rule 9)**: the far land's haze was the horizon's mean round the
  compass, so the sun's glow lit the haze over hills away from it. It is now by bearing: the sun's side through
  the sun's glow (the dust's, every colour alike, so it is the sun's colour), the rest through the horizon away
  from the sun.
- **The night street (rule 8)**: left as it is, by Sean's answer; on his sheet again with this verdict.
