# The New Occidental from the street (#2305, PR 1): the blind critic

One critic a round, blind: a fresh agent given only a folder (a brief, six of the look bible's photographs of
real places, the stills under letters) and the question "would a person glancing at it take it for a
photograph of a real building; what gives it away?", with Sean's six qualities from the Backyard target
(open shade, fine detail, a front with depth, rooms seen through the glass, things in use, neutral light). It
was told nothing of what changed and to judge the building's outside alone. **The Backyard shop front picture
itself was not put beside the photographs**: this session may read only this repository and the character
studio's, so the picture was never opened (the look bible links it; the critic worked from Sean's list).

The stills are the valley's saloon on the GPU at 1280x720 (job `occ-2305a` for round 1), on the `gpu-renders`
branch under the job's name, not in this repository. Nine views: the steps (14:00), a bay at 3 m, the wall
and a casing at 1 m, along the porch at a glancing angle, across the street at 10 m (14:00 and 17:30), from
27 m with the sunlit side, the steps at 17:30, and night.

## Round 1 (2026-12-30): FAIL

Scores 3 to 5 of 10 (best: the wall at 1 m and the steps in low sun). Its five giveaways, worst first:

1. **The glass was fog, not glass**: one blue-grey film with a dark edge on every pane, nothing of the street
   mirrored even along the pane, the gilt letters a dull olive.
2. **The wall was a painted sheet, not boards**: no joint casting a line, the same wear from eaves to deck, no
   dirt at the foot, the casing's legs running down through the sill.
3. **The daylight is flat and grey**: the sunlit side under a stop brighter than the shaded front, sunlit
   white a mid grey ("the open shade is achieved, but the sun was removed to get it").
4. **Parts are cards and sticks**: awnings taut flat sheets with a stiff white valance and no frame showing;
   the balcony rail, the steps, the bare door hole, the flush cornice, the posts with no base or cap.
5. **Lamps and notices**: the wall lamps glossy pale-blue toys with round glows by day and no light on the
   porch floor at night; the notices clean white cards.

What held up: the paint at 1 m, the windows' depth (casing proud, sash back, sill out), the rooms behind the
glass ("the strongest thing in the set"), the sign boards, the deck and hitch rail, the open shade.

What was done about it (the same session, before round 2):

- 1 was a fault, not a taste: the street mirror's probe was black. The look's full-frame finishing pass
  (`LightFinish`) is a quad every view draws, the probe's six faces included, and it painted them out. Those
  passes are now on a layer the mirror leaves out; the mirror is taken once the street is there and no
  longer fades at its box's edge, where the panes are. The film and the edge dust are a fraction of what
  they were, each pane has its own share, a pane gives back more of the street than glass's 8% (the rooms
  are lit to be seen into), and the leaf is brighter with no dark edge.
- 2: the boards' joints now cast their line (`contact`, `arris`), the coat wears most at the foot and least
  high under the porch, dust and damp lie at the foot, and each sill has an apron the casing's legs end behind.
- 4, the awnings only: the cloth sags and bellies, the valance is striped through its band, scalloped by the
  foot and hangs in deeper folds, the iron is heavier. The rest of 4 is the building's structure or the kit.
- Taken back for the frame limit (the pod read +451 draws at the steps; every shadow caster is drawn again in
  each lamp's and window light's pass): the posts' drawn chamfer (plain boards again), the casings' own
  shadows, and the mirror's own shadows (a take was 120 ms frames).
- 5, the notices only: paper in three browned bands, its foot lifting.
- Not touched, and why: 3 is the valley's daylight (#2301's exposure; `bounce_day` 0.52 is what opened the
  shade, Sean's first ask); the lamp is the kit's `reflector_lamp` on six buildings; doors, steps, the
  balcony rail and the cornice are the building's own members. All are listed in the status entry.

## Round 2 (2026-12-30): FAIL

A fresh critic, the same brief and photographs, new stills of the same nine views (job `occ-2305i1`, its
`*_look` stills). Scores 3 to 6 of 10: steps 4, bay 4, wall at 1 m 5, along the porch 3, across the street 3
(14:00) and 4 (17:30), from 27 m 3, steps in low sun 5, night 6. "No view would be taken for a photograph at a
glance. The close views survive longest; the views from the street, where a building has to stand on its form
and its shade, fail first." Its five giveaways, worst first:

1. **No depth of shade**: the wall under the porch is a tenth darker than the wall above the balcony (122
   against 137 in red); the cornice, the casings and the posts' feet throw no shade. In the South Park City
   house the porch wall is about a third as bright as the sunlit boards, and still not black: "no black in the
   shade does not mean no shade".
2. **The wall is still a painted sheet**: at 1 m no board edge, lap, batten or nail head; the same wear from
   eaves to deck; one chip speckle on all the cream trim; casings rounded like poles.
3. **The glass is still fog**: along the porch the pane shows the room and none of the street; a milky haze
   thickest at each pane's edge; the leaf a flat lemon yellow, small, and hidden by posts and horses from the street.
4. **The wall lamps**: untextured pale-blue shapes by day, round orange glow discs on the wall at half past five.
5. **The way in**: a bare hole with a dark slab standing in it (a see-through sheet with white dots at 17:30),
   steps of four solid blocks.

Smaller: two black openings upstairs, a paper-thin cornice, outer posts that lean, three identical spotless
awnings, flat grey notices, a pink wash at 27 m, a pure-black upper wall and a sparkle at the right corner at
night, and the map's on-screen label in two views.

What held up: the deck boards, the red paint close to, the rooms seen through the windows, the awning from
beneath, the balcony rail and sign boards, the neutral white balance, the night view as a whole.

Read against round 1: the night view and the awnings moved up; the glass and the wall did not move enough to
change its mind (the mirror works now, but at the strength set it does not read at a glance); its first point
is new and is the other side of Sean's first ask, the open shade (`light.bounce_day` 0.52). The lamps, the
door, the steps, the cornice and the upper openings were not this job's and are as they were.

Two rounds, two fails: by the rule no third round. PR #2306 is open **without auto-merge** and the call is Sean's.

## Sean's call (2026-12-30, #2311): B

"Bring the shade under the porch down to about a third of the sunlit wall, as the photographs have it, then
merge." No third critic round (the rule: two, then Sean).

Done as the porch's own shade, not the valley's dial: `light.bounce_day` stays 0.52, so shade in the open stays as
open as Sean first asked, and a box under the balcony (`PorchShade`, `front.street.porch`) holds a quarter of the open
fill. Measured on lavapipe stills at 960x540, mean of the three channels, square on at 14:00: the wall under the
porch drew 74 before and 47 now, against the side wall in the sun 112 to 131, the road in the sun 142 and the wall
over the balcony 93: 0.37 to 0.43 of a sunlit wall. A fifth of the open fill drew the same wall (48): what is left on
it is the sky's sheen on the paint, which the box leaves alone. The cost against the target's numbers (lavapipe), at
the steps: under L* 5 4.4%, median L* 23.6 (the GPU stills before: 2.6% and 31.7; main: 8.5% and 24.7); the bay at
3 m: 1.6% and 18.9 (0.3% and 37.4; main 0.9% and 18.1). Under the porch it is about as dark as main's again, with
fewer blacks at the steps; the open street is as it was.
