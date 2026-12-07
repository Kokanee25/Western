| fights | n | length s, median (IQR) | in 20–90 s | gang hit first (nobody hit) | you down | the men's ends: dead / down / gave up / fled / standing | unfair a fight | cover changes a man | stuck s a fight (fights) | townsfolk hit a fight |
|---|---|---|---|---|---|---|---|---|---|---|
| on hold | 4 | 48.5 (27.0–62.5) | 75% | 25% (0%) | 50% | 0 / 3 / 6 / 0 / 3 | 0.00 | 1.92 | 0.2 (1) | 3.00 |
| on cover | 4 | 23.2 (9.3–45.2) | 50% | 25% (0%) | 75% | 1 / 0 / 3 / 0 / 7 | 1.25 | 1.92 | 0.2 (1) | 1.00 |
| on push | 4 | 18.1 (11.0–25.5) | 50% | 50% (0%) | 75% | 0 / 0 / 4 / 0 / 8 | 0.00 | 1.58 | 0.0 (1) | 1.50 |
| on, you at the door | 6 | 29.5 (15.2–57.2) | 67% | 50% (0%) | 67% | 1 / 3 / 4 / 0 / 10 | 0.83 | 2.44 | 0.3 (3) | 2.67 |
| on, you at the table | 6 | 18.8 (6.9–34.9) | 50% | 17% (0%) | 67% | 0 / 0 / 9 / 0 / 8 | 0.00 | 1.17 | 0.0 (0) | 1.00 |
| **on, all** | 12 | 27.2 (9.3–42.7) | 58% | 33% (0%) | 67% | 1 / 3 / 13 / 0 / 18 | 0.42 | 1.81 | 0.1 (3) | 1.83 |
| off hold | 4 | 33.2 (32.8–38.7) | 100% | 25% (0%) | 50% | 0 / 4 / 4 / 0 / 4 | 0.00 | 2.17 | 0.0 (0) | 1.75 |
| off cover | 4 | 49.1 (32.3–87.6) | 75% | 0% (0%) | 75% | 0 / 1 / 4 / 0 / 7 | 2.25 | 4.33 | 0.0 (1) | 1.50 |
| off push | 4 | 14.7 (11.6–26.1) | 25% | 50% (0%) | 100% | 0 / 0 / 3 / 0 / 9 | 0.00 | 1.75 | 0.0 (1) | 2.25 |
| off, you at the door | 6 | 30.4 (19.3–33.4) | 67% | 33% (0%) | 100% | 0 / 2 / 2 / 0 / 14 | 0.67 | 2.39 | 0.0 (1) | 2.50 |
| off, you at the table | 6 | 44.0 (32.7–55.0) | 67% | 17% (0%) | 50% | 0 / 3 / 9 / 0 / 6 | 0.83 | 3.11 | 0.0 (1) | 1.17 |
| **off, all** | 12 | 33.2 (25.0–54.4) | 67% | 25% (0%) | 75% | 0 / 5 / 11 / 0 / 20 | 0.75 | 2.75 | 0.0 (2) | 1.83 |

Endings: on {'you_down': 7, 'broke_off': 1, 'surrendered': 2, 'you_dead': 1, 'down': 1}; off {'you_down': 8, 'surrendered': 2, 'down': 1, 'you_dead': 1}

The room's cast as it starts (people in the bar room: fights): {10: 24}
Who: barkeep 24, drifter 24, earl 24, fiddler 24, loudmouth 24, miner 24, pianist 24, rancher 24, saloon_girl 24, town_drunk 24

### The frame (on: 12 fights, off: 12 fights)

| system (Prof timers summed) | budget at Sean's | on here / Sean's | off here / Sean's |
|---|---|---|---|
| People | 4.0 | 5.70 / **3.70** | 5.83 / **3.79** |
| Physics (the engine's step) | 2.0 | 0.91 / **0.59** | 0.94 / **0.61** |
| Structures | 1.0 | 0.73 / **0.48** | 0.74 / **0.48** |
| Fire and effects | 2.0 | 0.02 / **0.01** | 0.02 / **0.01** |
| The people in the calm second before |  | 3.73 / **2.42** | 4.03 / **2.62** |
| The whole frame (mean) | 14 (the frame) | 12.66 / **8.23** | 13.22 / **8.59** |
| The whole frame, worst 5% | 14 (the frame) | 17.89 / **11.63** | 18.13 / **11.78** |
| The worst frame of a fight (median) | 14 (the frame) | 35.48 / **23.06** | 36.61 / **23.79** |
| The first-shot hitch (worst frame in 0.3 s after the first shot, median) |  | 25.46 / **16.55** | 24.18 / **15.72** |
| The gang's brains' worst frame (median) |  | 9.28 / **6.03** | 15.60 / **10.14** |
| Frames over 16.7 ms here, a fight | | 131.8 | 257.7 |
| Frames over 28 ms here, a fight | | 3.9 | 6.0 |
| Frames over 43 ms here (28 at Sean's, twice the budget), a fight; the fights with none | | 0.2; 10 of 12 | 0.7; 8 of 12 |
| Gang brain frames over 2 ms, a fight | | 102.2 | 129.8 |

### The worst frames

| ms here | fight | at s | people ms | its heaviest timers (ms) |
|---|---|---|---|---|
| 76.9 | off hold table s2 | 4.25 | 62.4 | civilian_brain 0.8, floor_marks 1.3, outlaw_brain 56.9, people_bands 3.6, people_body 2.0, people_prep 0.9, people_prep_sum 0.9, room_light 1.3 |
| 56.0 | off push door s3 | 6.75 | 25.9 | civilian_brain 3.8, outlaw_brain 2.1, people_body 8.6, people_skeleton 2.1, player 2.1, room_light 3.1, senses 5.8, structures 2.4 |
| 55.9 | off hold table s4 | 27.93 | 48.4 | civilian_brain 1.4, outlaw_brain 41.7, people_body 2.7, people_prep 0.7, people_prep_sum 1.7, people_skeleton 0.7, senses 0.7, structures 0.7 |
| 53.0 | on push table s4 | 25.28 | 45.1 | civilian_brain 40.8, people_body 2.2, people_prep 0.6, people_prep_sum 0.9, people_skeleton 0.6, room_light 0.7, structures 0.6, train 0.5 |
| 51.1 | off hold table s4 | 14.20 | 42.8 | civilian_brain 0.8, outlaw_brain 37.2, people_body 1.7, people_prep 0.8, people_prep_sum 1.3, room_light 0.7, saloon_room 0.6, structures 0.8 |
| 51.0 | on hold table s4 | 20.58 | 44.4 | civilian_brain 0.8, outlaw_brain 0.6, people_body 40.5, people_prep 0.7, people_prep_sum 1.2, room_light 0.6, senses 0.7, structures 0.9 |
| 49.1 | off cover table s2 | 28.32 | 43.5 | civilian_brain 0.7, outlaw_brain 39.5, people_body 1.2, people_prep 0.8, people_prep_sum 1.1, room_light 0.4, senses 0.5, structures 0.7 |
| 47.9 | off push door s3 | 6.73 | 18.7 | civilian_brain 3.4, outlaw_brain 1.6, people_body 7.8, people_skeleton 2.4, player 1.7, room_light 2.4, structures 3.6, train 1.7 |
