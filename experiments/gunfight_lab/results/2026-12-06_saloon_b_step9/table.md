| fights | n | length s, median (IQR) | in 20–90 s | gang hit first (nobody hit) | you down | the men's ends: dead / down / gave up / fled / standing | unfair a fight | cover changes a man | stuck s a fight (fights) | townsfolk hit a fight |
|---|---|---|---|---|---|---|---|---|---|---|
| shared hold | 4 | 32.5 (24.8–35.0) | 75% | 50% (0%) | 100% | 0 / 0 / 2 / 0 / 10 | 0.00 | 1.92 | 0.0 (0) | 2.25 |
| shared cover | 4 | 19.0 (15.8–41.7) | 25% | 50% (0%) | 100% | 0 / 0 / 3 / 0 / 9 | 0.25 | 1.83 | 0.0 (0) | 1.75 |
| shared push | 4 | 16.1 (14.9–20.3) | 25% | 25% (0%) | 75% | 0 / 1 / 4 / 0 / 7 | 0.00 | 1.75 | 0.3 (2) | 1.50 |
| shared, you at the door | 6 | 24.0 (15.8–32.1) | 50% | 83% (0%) | 83% | 0 / 0 / 3 / 0 / 15 | 0.00 | 2.06 | 0.2 (2) | 2.00 |
| shared, you at the table | 6 | 19.0 (13.8–30.0) | 33% | 0% (0%) | 100% | 0 / 1 / 6 / 0 / 11 | 0.17 | 1.61 | 0.0 (0) | 1.67 |
| **shared, all** | 12 | 19.0 (15.2–32.4) | 42% | 42% (0%) | 92% | 0 / 1 / 9 / 0 / 26 | 0.08 | 1.83 | 0.1 (2) | 1.83 |
| own hold | 4 | 27.2 (12.2–45.5) | 50% | 25% (0%) | 75% | 0 / 3 / 3 / 0 / 6 | 0.00 | 2.50 | 8.4 (1) | 2.75 |
| own cover | 4 | 36.4 (24.5–55.3) | 75% | 50% (0%) | 50% | 2 / 0 / 5 / 0 / 4 | 0.25 | 1.92 | 0.2 (1) | 1.50 |
| own push | 4 | 18.3 (15.6–22.3) | 25% | 25% (0%) | 75% | 0 / 2 / 2 / 0 / 8 | 0.00 | 1.83 | 0.1 (1) | 0.50 |
| own, you at the door | 6 | 29.1 (18.1–57.4) | 50% | 67% (0%) | 83% | 0 / 1 / 4 / 0 / 12 | 0.00 | 2.72 | 5.8 (3) | 2.17 |
| own, you at the table | 6 | 21.4 (10.3–31.8) | 50% | 0% (0%) | 50% | 2 / 4 / 6 / 0 / 6 | 0.17 | 1.44 | 0.0 (0) | 1.00 |
| **own, all** | 12 | 23.3 (14.6–40.9) | 50% | 33% (0%) | 67% | 2 / 5 / 10 / 0 / 18 | 0.08 | 2.08 | 2.9 (3) | 1.58 |

Endings: shared {'you_down': 9, 'you_dead': 2, 'surrendered': 1}; own {'broke_off': 1, 'you_dead': 2, 'surrendered': 1, 'you_down': 6, 'down': 2}

The room's cast as it starts (people in the bar room: fights): {10: 24}
Who: barkeep 24, drifter 24, earl 24, fiddler 24, loudmouth 24, miner 24, pianist 24, rancher 24, saloon_girl 24, town_drunk 24

### The frame (shared: 12 fights, own: 12 fights)

| system (Prof timers summed) | budget at Sean's | shared here / Sean's | own here / Sean's |
|---|---|---|---|
| People | 4.0 | 6.34 / **4.12** | 6.84 / **4.45** |
| Physics (the engine's step) | 2.0 | 0.98 / **0.64** | 1.08 / **0.70** |
| Structures | 1.0 | 0.78 / **0.50** | 0.82 / **0.53** |
| Fire and effects | 2.0 | 0.03 / **0.02** | 0.03 / **0.02** |
| The people in the calm second before |  | 4.48 / **2.91** | 4.59 / **2.99** |
| The whole frame (mean) | 14 (the frame) | 14.45 / **9.39** | 15.75 / **10.24** |
| The whole frame, worst 5% | 14 (the frame) | 20.88 / **13.57** | 23.52 / **15.29** |
| The worst frame of a fight (median) | 14 (the frame) | 37.58 / **24.43** | 46.45 / **30.19** |
| The first-shot hitch (worst frame in 0.3 s after the first shot, median) |  | 29.48 / **19.16** | 28.66 / **18.63** |
| The gang's brains' worst frame (median) |  | 9.73 / **6.32** | 12.47 / **8.11** |
| Frames over 16.7 ms here, a fight | | 355.9 | 570.3 |
| Frames over 28 ms here, a fight | | 8.0 | 30.2 |
| Frames over 43 ms here (28 at Sean's, twice the budget), a fight; the fights with none | | 0.3; 8 of 12 | 1.4; 4 of 12 |
| Gang brain frames over 2 ms, a fight | | 98.1 | 127.8 |

### The worst frames

| ms here | fight | at s | people ms | its heaviest timers (ms) |
|---|---|---|---|---|
| 63.1 | shared hold door s1 | 26.52 | 10.5 | civilian_brain 0.9, outlaw_brain 4.7, people_body 2.2, people_prep 0.8, people_prep_sum 1.4, people_skeleton 0.6, room_light 0.6, senses 0.6 |
| 57.7 | own hold door s1 | 2.12 | 41.7 | civilian_brain 31.2, fire_route 29.4, people_body 4.7, people_prep 1.3, people_prep_sum 2.2, people_skeleton 1.2, room_light 1.2, senses 1.2 |
| 57.4 | own hold table s2 | 1.70 | 38.9 | civilian_brain 25.3, fire_route 21.9, outlaw_brain 1.7, people_body 4.7, people_prep_sum 1.7, room_light 1.7, senses 3.1, structures 1.6 |
| 57.2 | shared push door s1 | 18.67 | 31.5 | civilian_brain 10.1, people_body 8.3, people_prep_sum 2.5, room_light 1.9, senses 1.8, structures 2.7, train 2.8, valley_folk 4.5 |
| 56.1 | own push door s3 | 7.03 | 30.6 | civilian_brain 3.5, outlaw_brain 1.6, people_body 7.0, people_skeleton 1.8, room_light 2.2, senses 7.6, structures 2.2, valley_folk 6.3 |
| 52.4 | own cover table s4 | 14.08 | 45.7 | civilian_brain 0.8, outlaw_brain 40.5, people_body 1.7, people_prep 0.7, people_prep_sum 1.1, saloon_room 0.5, senses 0.5, structures 0.6 |
| 47.2 | own hold door s3 | 12.93 | 24.6 | civilian_brain 3.5, outlaw_brain 2.6, people_body 7.7, people_skeleton 2.0, room_light 1.9, senses 3.0, structures 2.0, valley_folk 2.6 |
| 46.7 | own hold door s1 | 12.35 | 37.6 | civilian_brain 3.8, people_body 17.8, people_prep 12.7, people_prep_sum 1.7, people_skeleton 0.7, room_light 0.7, senses 1.1, structures 0.7 |
