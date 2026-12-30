# The day window's cone's edge (#2163): the blind critic, one round: PASS, with one shot the worse

**The change.** A day window's cone is never squeezed now: it keeps its 78 degrees and leans 16 at most
(`day_window_axis_max`), its floor bounce still lands where the window is aimed, and a steeply aimed window
gives the light it gave squeezed (`day_steep`), so every building keeps its level. Before, the cone leaned with
its aim and was squeezed so nothing pointed back at its own wall (63 degrees at the church's 31), and its rim
showed as a curved edge on the next wall (the church's critic, 2026-12-28).

**What the frames are.** GPU, 1280x720 (job `light-cone-3`, an RTX A4500, 29.4 min, $0.093): every planned
building's day shots (the barber's, the church, the doctor's, the hotel, the saloon, the store: 94 shots), each
drawn twice in one load, as it now stands and as it stood (`tools/lighting_bakeoff/variants/cone_before.json`).
Every building's mean level moved under 2% (the church's median down 8%: less on the floor at the windows'
feet). `church.jpg`: the church's seven shots, before on the left, after on the right.

**The round.** One fresh critic, blind: the look bible's README and its interiors, and 22 pairs (the church's
seven, and three a building of the others: its two biggest movers and its median one), each pair one view drawn
twice side by side, which side was the later take set by a seeded coin and kept from the critic. Asked, a pair
at a time, which take is better or "same", for every curved edge, arc, cone, disc or hard block of window
light, whether either treatment makes a room worse, and whether the church's end walls still show a spotlight's
edge. `pairs.jpg`: seven of the pairs as the critic saw them (01, 05, 06, 09, 12, 15, 19; the later take is the
right, right, right, left, left, left, right).

**By the key: the later take better in 14 pairs, the same in 6, worse in 2.**

- **Better (14):** 01 the barber's bath ("a hard dark wedge and a curved edge on the right wall" before, "an
  even wash" after), 03, 05 to 07, 09 and 10 (the church: below), 11 the doctor's front office ("a low dome
  round the small end window" gone), 13, 15 the hotel's parlour ("a hard dark wedge on the ceiling" gone), 18,
  19 and 20 (the saloon's room 6 and the store's room 2: "a dark crescent on the left wall before the corner"
  gone), 22.
- **The same (6):** 04 and 08 (the church looking at its door end), 14, 16, 17, 21.
- **Worse (2):** 02 the barber's second bath, marginal ("a rounder pool right of the door; no hard edge in
  either"); **12 the doctor's hall at noon: "a small hot disc on the corridor wall" where it was "a larger soft
  oval"**. The blob is there in both takes (a window's or door's light landing on a wall a metre off); level,
  the cone now meets that wall square on and nearer. Left as it is: not made right by either take.
- **The church's end walls** (the fault this piece was for): "the tight pool still shows a spotlight edge" in
  the before of 05 (strong), 06 (strong), 07, 09 (strong) and 10; the after "is clean in 05, 06 and 07, and
  leaves only a faint wide arc at the far left in 09 and 10".
- **Its own summary** grouped the takes by what they do ("the tight pool", "the wide wash") and called the wide
  wash better in 16 and never worse; by the key that is 14, with 02 and 12 the other way. "The wide wash makes
  no room clearly worse and adds no new fault. Its costs are small": slightly flatter end walls in 04 and 08,
  marginally dimmer floors in 01, 03 and 05.

**Not cured by either take** (the same in both, so not the squeeze; for whoever is next on the rooms' light):

- **The church's side walls just short of the end corners**: "hard curved-edged cream patches ... strong and
  identical in both takes of 04 and 08 (both sides in 08), and faint in both takes of 09. They are now the most
  visible lamp tell-tale in the church."
- **The barber's shop** (03): an arc on the back wall, left, and "a straight-edged dark wedge on the ceiling",
  smaller after but still crisp.
- **The doctor's hall** (12): the blob above.
- Faint soft wedges on the hotel bar's end wall (14).

**What was tried and dropped.** A wider cone (85 degrees leaning 9, job `light-cone-2`, $0.089) hid the rim
best in the church, but a shadowed spot's shadow map broke into blocks on the store's ceiling (the golden view
`inside_store_afternoon`), and without `day_steep` the rooms brightened (the doctor's dispensary by two
thirds).

**Not steady in the rig:** five shots' "before" takes differ between the two jobs though the dials were the same
(the barber's bath from the back by half; the doctor's dispensary from the hall door, front office from the
west and sitting room from the door; the barber's shop audit, a little); the other 89 match within a grey
level. Both takes of a pair are from one load, so a pair is still a fair comparison; what differs between
loads in those rooms is not known.
