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
