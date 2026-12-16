# undertaker: the walker's numbers (#1849)

Walked with the player's own body (radius 0.3 m, 1.78 m standing, step 0.3 m, floors to 46 degrees) on a 0.25 m grid from the street door: 525.0 m2 of floor to stand on, 371.7 m2 reached (44134.0 steps walked, 241 s). Plans: `plan_cellar.png`, `plan_ground.png`, `plan_upper.png`.

| Room | Level | Floor m2 | Stand m2 | Reached m2 | Cut off m2 |
|---|---|---|---|---|---|
| showroom | ground | 46.4 | 24.5 | 23.94 | 0.56 |
| viewing | ground | 25.5 | 10.88 | 10.88 | 0.0 |
| workroom | ground | 43.2 | 26.81 | 26.75 | 0.06 |
| body_room | ground | 16.2 | 10.94 | 10.94 | 0.0 |
| stock_room | ground | 13.3 | 5.38 | 5.38 | 0.0 |
| his_room | ground | 24.6 | 13.44 | 13.44 | 0.0 |
| loft | upper | 180.4 | 122.5 | 0.0 | 122.5 |
| cellar | cellar | 77.9 | 54.5 | 54.06 | 0.44 |

## Problems (the numbers on the plans)

1. *room* loft (upper): can't be reached (122.5 m2 to stand on)
2. *use* use point loft_store (stand, anyone, loft) not reached: nearest floor walked to -1.0 m away
3. *use* use point loft_window (shoot, anyone, loft) not reached: nearest floor walked to -1.0 m away
4. *cut* 93.94 m2 of loft (upper) cut off: no floor he walked to on its level
5. *cut* 15.0 m2 of loft (upper) cut off: no floor he walked to on its level
6. *cut* 15.0 m2 of loft (upper) cut off: no floor he walked to on its level
