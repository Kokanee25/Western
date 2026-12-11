# The undertaker's re-planned (#1857)

Sean, 2026-12-10, after playing it: the showroom too small, with nowhere to stand coffins upright in the window;
the viewing room too small to walk round the coffin; the cellar hatch by a door; the cellar no place to move a
body round. Step 0: a blind AI walk (`docs/walks/undertaker/ai_walk.md`, scored on #1857). Step 1, this folder:
three plans for Sean to pick from. Nothing is built until he picks.

`plans.py` draws them (`plan_now.png`, `plan_A.png`, `plan_B.png`, `plan_C.png`) and checks them in code
(`checks.txt`): the player's capsule (0.6 m) walked through every room and clear of every piece of furniture, the
viewing room's coffin with its walk all round, the trap's clear room and its nearest door, the cellar table's walk.

## The three

| | A: 6 ft deeper (32 x 56 ft) | B: 8 ft wider (40 x 50 ft) | C: the same 32 x 50, re-cut |
|---|---|---|---|
| Showroom | 5.4 x 6.5 m (35 m2) | 7.4 x 6.1 m (45 m2) | 5.4 x 6.9 m (37 m2) |
| ... coffins | 5 on trestles + walnut across + 3 upright in the window | 6 + a metal case + 3 upright | 5 + walnut + 3 upright |
| Viewing room | 4.05 x 6.5 m: 1.15 m round the coffin, chairs on both walls, 2 rows | 4.45 x 6.1 m: 1.25 m round, 2 rows | 4.05 x 6.9 m: 1.15 m round, 3 rows |
| Trap (2.2 x 0.9, hoist over it) | in a back room with the stair, 1.0 m clear, nearest door 1.15 m | a body room off the workroom, 0.9 m clear, door 1.67 m | a body room, 0.9 m clear (just), door 1.15 m |
| Cellar | one room 8.8 x 8.5 m (75 m2), table 1.7 m clear | 11.25 x 6.7 m (75 m2), 1.9 m | 8.8 x 6.7 m (59 m2), 1.8 m |
| What moves | the back wall 1.83 m back (its step ends 17.97 of the lot's 18 m); valley.json's cellar rect | the east wall 2.44 m into the yard (12.2 to 9.8 m); bulkhead, ramp, gate east; the hearse shed narrowed | nothing outside; the lumber to the loft and shed; his room 3.5 x 4 m |
| Cost to build | the frame lengthened, the cellar re-dug, the rooms re-cut | the front re-cut (the false front, its door off-centre unless moved), the yard re-laid | the least: walls and rooms only |

**Recommended: A.** It is the period's own shape (deep and narrow, Salida's 24 x 66 ft), keeps the yard and the
front as they are, and gives the biggest cellar with the stair and the trap at one end, the bulkhead at the other.
B gives the best showroom but eats the yard the wagon turns in and changes the front. C changes nothing outside,
but the body room only just clears and his room is a closet.

## In all three

- **The window:** the showroom's street window widened to ~2.85 m, three coffins stood upright on a low platform
  behind the glass (Fly's photo of the Tombstone dead, 1881). The floor is 1.15 m over the street, the sill 0.46 m
  over the floor: from the street a 1.85 m coffin shows ~1.5 m of itself through the glass, from the boardwalk all.
- **The viewing room** off the showroom by its own door (families come in by the front), drapes drawn on its street
  window, the coffin at the centre on trestles, chairs along both walls and in rows behind.
- **The trap** in the floor away from every door and the walk, 2.2 x 0.9 m (a coffin's length), a block and tackle on
  the loft joist over it; the stair beside it, not through it.
- **The cellar: one room**, the stair and the trap at one end, the bulkhead at the other; the embalming table in the
  middle under its lantern with the room's posts kept clear of it, the coffin racks, the ice bin and cooler, the
  fluids and shrouds along the walls. U22's showroom and viewing props are kept; the cellar's are re-placed (the cross
  wall and the ice room's wall go, so the ice bin and cooler stand against the yard wall).
- **A coffin's way:** made at the workroom bench, through a coffin-wide door (1.07 m) to the showroom, out the front
  door (1.37 m) to the hearse; a body in from the wagon by the side door and ramp (or down the bulkhead), lowered on
  the hoist to the cellar, laid out, brought up in its coffin to the viewing room, and out by the side door to the
  wagon in the yard.

## The period (sources fetched 2026-12-11; `docs/walks/undertaker/period.md`)

- **Sanborn, Salida, Colorado, 1886 corrected 1888, sheet 1** (loc.gov sanborn01072_003): "Furn'e. Undertaker", a brick
  shop ~24 ft wide by ~66 ft deep, a one-storey back room ~25 ft and a shed toward the alley: deep and narrow, all on the
  ground floor, the back to the alley.
- **Renouard, The Undertakers' Manual (1878)**: a "show room" with "a sample of each size, style and grade of coffin and
  casket", on stools and pedestals, desks; a separate room "of moderate dimensions, exclusively for preparing bodies",
  "in the rear part of their store", away from the warerooms and office: in its centre the embalming board on trestles,
  a sink in a corner, a locked cupboard for the chemicals.
- **Tombstone, October 1881** (C. S. Fly's photo): the McLaurys and Billy Clanton in caskets stood near upright in the
  window of Ritter and Reams, undertakers: the window Sean asked for.
- **The viewing room is ahead of its time:** funerals were held from the home until ~1900 (the Waggener & Campbell NRHP
  nomination, Kalispell, whose 1905 shop was one 24 x 20 ft room that served as chapel, showroom and office). A room
  where a body can lie in the shop and the family sit is the plausible 1882 version; we keep it, small and plain.
- **No source found for a trap or hoist before 1890**; a trap with a block and tackle is a cabinetmaker's way and needs
  no patent. The bulkhead is the period's own way into a cellar.
