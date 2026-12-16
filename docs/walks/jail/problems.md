# jail: the walker's numbers (#1849)

Walked with the player's own body (radius 0.3 m, 1.78 m standing, step 0.3 m, floors to 46 degrees) on a 0.25 m grid from the street door: 516.6 m2 of floor to stand on, 301.0 m2 reached (36689 steps walked, 154 s). Plans: `plan_ground.png`, `plan_upper.png`.

| Room | Level | Floor m2 | Stand m2 | Reached m2 | Cut off m2 |
|---|---|---|---|---|---|
| office | ground | 66.6 | 59.44 | 59.44 | 0.0 |
| sheriff_room | ground | 25.0 | 20.94 | 20.94 | 0.0 |
| guard_room | ground | 30.5 | 25.13 | 25.13 | 0.0 |
| corridor | ground | 11.8 | 9.44 | 9.44 | 0.0 |
| cell_1 | ground | 5.2 | 3.13 | 2.63 | 0.5 |
| cell_2 | ground | 5.2 | 3.0 | 2.56 | 0.44 |
| cell_3 | ground | 5.2 | 3.0 | 2.56 | 0.44 |
| roof | upper | 127.1 | 126.44 | 126.25 | 0.19 |

## Problems (the numbers on the plans)

1. *cut* 22.5 m2 of roof (upper) cut off: no floor he walked to on its level
2. *cut* 0.5 m2 of cell_1 (ground) cut off, 0.5 m from floor he reached; in the way: cells/top/x02, cells/top/x01
