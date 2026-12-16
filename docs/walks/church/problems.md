# church: the walker's numbers (#1849)

Walked with the player's own body (radius 0.3 m, 1.78 m standing, step 0.3 m, floors to 46 degrees) on a 0.25 m grid from the street door: 270.3 m2 of floor to stand on, 155.4 m2 reached (18734.0 steps walked, 62 s). Plans: `plan_ground.png`, `plan_upper.png`.

| Room | Level | Floor m2 | Stand m2 | Reached m2 | Cut off m2 |
|---|---|---|---|---|---|
| porch | ground | 12.3 | 8.94 | 0.0 | 8.94 |
| nave | ground | 77.5 | 31.88 | 0.0 | 31.88 |
| chancel | ground | 19.7 | 14.75 | 0.0 | 14.75 |

## Problems (the numbers on the plans)

1. *room* porch (ground): can't be reached (8.94 m2 to stand on)
2. *room* nave (ground): can't be reached (31.88 m2 to stand on)
3. *room* chancel (ground): can't be reached (14.75 m2 to stand on)
4. *use* use point porch_stand (stand, anyone, porch) not reached: nearest floor walked to -1.0 m away
5. *use* use point door_greet (stand, anyone, nave) not reached: nearest floor walked to -1.0 m away
6. *use* use point preach (preach, preacher, chancel) not reached: nearest floor walked to -1.0 m away
7. *use* use point aisle_mid (stand, anyone, nave) not reached: nearest floor walked to -1.0 m away
8. *use* use point sit_front_e (sit, anyone, nave) not reached: nearest floor walked to -1.0 m away
9. *use* use point sit_front_w (sit, anyone, nave) not reached: nearest floor walked to -1.0 m away
10. *use* use point sit_mid_e (sit, anyone, nave) not reached: nowhere to stand near it
11. *use* use point sit_mid_w (sit, anyone, nave) not reached: nowhere to stand near it
12. *use* use point sit_back_e (sit, anyone, nave) not reached: nearest floor walked to -1.0 m away
13. *use* use point sit_back_w (sit, anyone, nave) not reached: nearest floor walked to -1.0 m away
14. *use* use point tend_stove (work, anyone, ?) not reached: nearest floor walked to -1.0 m away
15. *use* use point kneel (kneel, anyone, chancel) not reached: nearest floor walked to -1.0 m away
16. *stair* stair stair/front (rise 0.95 m): up stops 0.93 m short, down stops 0.16 m short
17. *stair* stair stair/chancel (rise 0.3 m): its foot isn't reached
18. *cut* 65.25 m2 of nave (ground) cut off: no floor he walked to on its level
