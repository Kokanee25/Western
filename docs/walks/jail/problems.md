# jail: the walker's numbers (#1849)

Walked with the player's own body (radius 0.3 m, 1.78 m standing, step 0.3 m, floors to 46 degrees) on a 0.25 m grid from the street door: 516.6 m2 of floor to stand on, 282.8 m2 reached (34576.0 steps walked, 166 s). Plans: `plan_ground.png`, `plan_upper.png`.

| Room | Level | Floor m2 | Stand m2 | Reached m2 | Cut off m2 |
|---|---|---|---|---|---|
| office | ground | 66.6 | 59.44 | 59.44 | 0.0 |
| sheriff_room | ground | 25.0 | 20.94 | 20.94 | 0.0 |
| guard_room | ground | 30.5 | 25.13 | 25.13 | 0.0 |
| corridor | ground | 11.8 | 9.81 | 0.13 | 9.69 |
| cell_1 | ground | 5.2 | 3.0 | 0.0 | 3.0 |
| cell_2 | ground | 5.2 | 2.94 | 0.0 | 2.94 |
| cell_3 | ground | 5.2 | 2.94 | 0.0 | 2.94 |
| roof | upper | 127.1 | 126.44 | 126.25 | 0.19 |

## Problems (the numbers on the plans)

1. *room* cell_1 (ground): can't be reached (3.0 m2 to stand on)
2. *room* cell_2 (ground): can't be reached (2.94 m2 to stand on)
3. *room* cell_3 (ground): can't be reached (2.94 m2 to stand on)
4. *use* use point corridor (stand, jailer, corridor) not reached: nearest floor walked to 4.48 m away
5. *use* use point cell_1_bunk (sit, prisoner, cell_1) not reached: nearest floor walked to 2.64 m away
6. *use* use point cell_2_bunk (sit, prisoner, cell_2) not reached: nearest floor walked to 4.76 m away
7. *use* use point cell_3_bunk (sit, prisoner, cell_3) not reached: nearest floor walked to 7.16 m away
8. *cut* 22.5 m2 of roof (upper) cut off: no floor he walked to on its level
9. *cut* 9.69 m2 of corridor (ground) cut off, 0.75 m from floor he reached; in the way: cells/gate/v05, cells/gate/v06, cells/gate/h1, cells/gate/v04
10. *cut* 2.5 m2 of cell_3 (ground) cut off, 6.18 m from floor he reached; in the way: cells/gate/v05, cells/gate/v06, cells/gate/h1, cells/gate/v04
11. *cut* 2.5 m2 of cell_2 (ground) cut off, 3.9 m from floor he reached; in the way: cells/gate/v05, cells/gate/v06, cells/gate/h1, cells/gate/v04
12. *cut* 2.5 m2 of cell_1 (ground) cut off, 1.66 m from floor he reached; in the way: cells/gate/v05, cells/gate/v06, cells/gate/h1, cells/gate/v04
13. *cut* 0.5 m2 of cell_1 (ground) cut off, 2.25 m from floor he reached; in the way: back/r07/07, back/r07/06, back/r08/06, back/r06/07
