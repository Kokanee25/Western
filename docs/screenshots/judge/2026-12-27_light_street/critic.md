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
  noon 5). With the sun down there is no sun to set the shade against: the fill is times `sky.twilight_fill`
  (12) with the sun between the horizon and 3 degrees under it (`RealSky.twilight_fill`), and comes down with
  the sky to the night's own at 12 under. Two forms were tried and dropped on the GPU first: held to 12 under,
  the walls at the twilight's end drew four times as bright as the sky over them (job `light-street-4b`); on the
  sky's own share of the fill alone (not the night's set colour) the dial did little, the sky's share being a
  fifth of the fill by dusk (job `light-street-5b`).
- **The gold band away from the sun (view 05)**: the model's single scattering leaves the sky low and opposite a
  sun near the horizon gold. The blue hour's tint now starts there as the sun comes down to the horizon (the
  earth's shadow rising), its full share by the time the sun is on it; the sun's own side is untouched. The
  evening's sun is now also judged at 4 degrees up (19.0), as dawn's is: at a degree up it is behind the western
  hills, which is why view 05 had no disc, lit faces or shadows.
- **The stars**: none till the sun is 6 degrees under, all by 13 (`sky.stars_first`, `sky.stars_all`); they came
  out from 2 degrees under, which suited a sky that went black at sunset.
- **The teal band and the turquoise peak (rule 9)**: the far land's haze was the horizon's mean round the
  compass, so the sun's glow lit the haze over hills away from it. It is now by bearing: the sun's side through
  the sun's glow (the dust's, every colour alike, so it is the sun's colour), the rest through the horizon away
  from the sun; with a low sun all of it is even in colour (`RealSky.haze_even`), which took the turquoise out
  of the far peak.
- **The jail wall's hatched blocks (03)**: not in round 2's frame of the same view, nor in any software frame:
  one GPU frame's fault.
- **The night street (rule 8)**: left as it is, by Sean's answer; on his sheet again with this verdict.

## Round 2 (2026-12-27, the last): the twilight in all thirteen pairs it changes, its twilights pass, and a FAIL on the night street and the low sun behind the camera

The same critic's brief, a new critic, new frames (job `light-street-5d`), fourteen views: round 1's, with the
last of the sun in the evening (19.0, the sun 4 degrees up) looking east and west (05, 06), so that sunset is
07 and 08, 13 minutes after it 09 and 10, half an hour 11 and 12, fifty minutes 13 (west) and the night 14.
The key, kept from the critic: the twilight was A in 03, 09 and 12, B in the rest.

- **It chose the twilight in all thirteen pairs it changes** (14, the night, is the same picture twice: "same"),
  four of them "slightly" (the four with the sun 4 degrees up, where little differs). "The brighter way wins
  every twilight pair, and its twilights (01, 02, 07 to 12) pass; the darker shows stars and near-black with the
  sun 2 to 6 degrees down." As it stood it could read the street in six of the thirteen; with the twilight in
  twelve, and "barely" at fifty minutes (13). Best frames: 13 minutes after sunset looking west ("the best dusk
  frame") and the last sun looking into it ("the best sun frame").
- **FAIL, two ways, neither of them the twilight's pairs**:
  1. *Rules 8 and 11, view 14*: the night street under a low half moon "reads as moonless murk": no moonlit
     ground, no moon shadows, the ground one flat black. (The same picture both sides: the night street is as
     Sean chose it on #2162, answer 2A. On his sheet again.)
  2. *Rule 5, views 04 and 05*: with the sun 4 degrees up behind the camera there are no gold faces and no long
     shadows: dawn looking west "reads as sunset" for a yellow glow on the horizon opposite the sun, and the last
     sun looking east "reads as after sunset", the road near black with the sun up (rule 11).
- **Named as physically wrong**: the yellow glow opposite the sun (04, 05, 07); **the street brightens when the
  sun goes behind the hills (05 to 07)**; the sun rises and sets on the street's axis at both ends, "an equinox
  path", where June's is about 30 degrees north of east and west; the western peak stays pale after sunset
  beside a ridge that is black at every hour.
- **Also named**: no dust or haze in the air into a low sun, and the evening the same as the dawn where it should
  be dustier (03, 06; rules 6 and 9); too many stars half an hour after sunset (11); the road "almost gone" at
  half an hour and flat black at fifty minutes (11 to 13); the last glow at fifty minutes "theatrical" magenta;
  the road's dark streaks and pale squares read as shadows with no sun before dawn (01); the night's stars
  "dense, uniform, white". Nothing wrong for 1882.

## After round 2 (two rounds is the limit: these are checked by measure and by eye, not by a critic)

The two faults the second critic named that are the twilight's own were fixed; the frames are job
`light-street-6` (`after_round2.jpg`: the low sun as the critic saw it, and now).

- **The street brightened when the sun went behind the hills**: the ground's fill came in between the sun 4
  degrees up and the horizon, the road being near black in the last sun. It now comes in from 8 degrees up
  (`RealSky.TWILIGHT_FROM`), half-way at 4: by then the sun's light on the road is a fifth of the sky's. The
  road in the picture, looking east, an hour before sunset to 13 minutes after it (display-linear): 0.0104,
  0.0136, 0.0132, 0.0090, where it was 0.0105, 0.0069, 0.0116, 0.0090; the lit stone wall falls all the way
  (101, 93, 85, 63 of 255). The golden hour (9.5 degrees up) and everything from 13 minutes after sunset are
  the frames the critic saw, to the level.
- **The yellow glow opposite a sun 4 degrees up (04, 05)**: the tint away from the sun starts at 8 degrees up
  too. It is a third of the way at 4 degrees: paler, not gone.
- The road with the sun 4 degrees up behind the camera (rule 11 in 04 and 05) is the same change: it now reads.

**Left, and whose**: the night street (Sean, #2250); the sun's arc, which sets on the street's axis and crosses
the north sky (Sean, #2250: `sun_arc.jpg`); gold faces and long shadows from a sun 4 degrees up and dust in the
air into it (rules 5, 6 and 9: the next piece of the light, art); the stars by brightness, the brightest first
(art); the western peak pale beside a black ridge, and the ground from fifty minutes after sunset (art, with
the night).
