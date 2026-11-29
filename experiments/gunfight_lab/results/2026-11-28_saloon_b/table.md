| fights | n | length s, median (IQR) | in 20–90 s | gang hit first (nobody hit) | you down | the men's ends: dead / down / gave up / fled / standing | unfair a fight | cover changes a man | stuck s a fight (fights) | townsfolk hit a fight |
|---|---|---|---|---|---|---|---|---|---|---|
| D hold | 16 | 17.6 (13.1–38.8) | 38% | 12% (0%) | 62% | 1 / 12 / 12 / 2 / 20 | 0.00 | 1.48 | 0.1 (1) | 1.81 |
| D cover | 16 | 47.6 (36.2–86.2) | 62% | 19% (0%) | 69% | 1 / 5 / 13 / 0 / 27 | 2.06 | 3.73 | 0.5 (6) | 1.69 |
| D push | 16 | 12.6 (6.9–33.6) | 31% | 12% (0%) | 69% | 0 / 11 / 11 / 0 / 26 | 0.06 | 1.98 | 0.2 (4) | 1.06 |
| D, you at the door | 24 | 26.3 (13.2–44.6) | 42% | 25% (0%) | 71% | 2 / 15 / 9 / 1 / 42 | 0.42 | 2.65 | 0.4 (6) | 1.92 |
| D, you at the table | 24 | 26.3 (11.1–47.8) | 46% | 4% (0%) | 62% | 0 / 13 / 27 / 1 / 31 | 1.00 | 2.14 | 0.2 (5) | 1.12 |
| **D, all** | 48 | 26.3 (12.9–46.0) | 44% | 15% (0%) | 67% | 2 / 28 / 36 / 2 / 73 | 0.71 | 2.40 | 0.3 (11) | 1.52 |
| D+ hold | 16 | 37.9 (13.1–53.3) | 50% | 12% (0%) | 62% | 7 / 2 / 13 / 1 / 25 | 0.12 | 1.58 | 0.4 (5) | 1.75 |
| D+ cover | 16 | 75.9 (53.1–106.9) | 62% | 19% (0%) | 75% | 1 / 1 / 9 / 1 / 33 | 2.75 | 4.35 | 1.2 (10) | 1.75 |
| D+ push | 16 | 15.8 (7.0–33.3) | 44% | 12% (0%) | 69% | 2 / 6 / 13 / 0 / 27 | 0.00 | 1.92 | 0.4 (7) | 0.88 |
| D+, you at the door | 24 | 32.1 (13.8–70.9) | 50% | 25% (0%) | 83% | 6 / 5 / 9 / 1 / 50 | 0.38 | 2.82 | 0.9 (15) | 1.96 |
| D+, you at the table | 24 | 42.3 (9.6–58.8) | 54% | 4% (0%) | 54% | 4 / 4 / 26 / 1 / 35 | 1.54 | 2.42 | 0.4 (7) | 0.96 |
| **D+, all** | 48 | 34.5 (12.9–62.2) | 52% | 15% (0%) | 69% | 10 / 9 / 35 / 2 / 85 | 0.96 | 2.62 | 0.6 (22) | 1.46 |

Endings: D {'you_down': 28, 'timeout': 1, 'surrendered': 6, 'lull': 1, 'fled': 1, 'you_dead': 4, 'down': 6, 'broke_off': 1}; D+ {'you_down': 29, 'surrendered': 9, 'timeout': 1, 'lull': 2, 'you_dead': 4, 'dead': 2, 'down': 1}

The room's cast as it starts (people in the bar room: fights): {10: 96}
Who: barkeep 96, drifter 96, earl 96, fiddler 96, loudmouth 96, miner 96, pianist 96, rancher 96, saloon_girl 96, town_drunk 96

### The frame (D: 6 fights, D+: 6 fights)

| system (Prof timers summed) | budget at Sean's | D here / Sean's | D+ here / Sean's |
|---|---|---|---|
| People | 4.0 | 6.18 / **4.02** | 6.08 / **3.95** |
| Physics (the engine's step) | 2.0 | 1.12 / **0.73** | 1.12 / **0.73** |
| Structures | 1.0 | 0.99 / **0.64** | 0.97 / **0.63** |
| Fire and effects | 2.0 | 0.02 / **0.01** | 0.02 / **0.01** |
| The people in the calm second before |  | 4.02 / **2.62** | 4.32 / **2.81** |
| The whole frame (mean) | 14 (the frame) | 14.11 / **9.17** | 13.79 / **8.97** |
| The whole frame, worst 5% | 14 (the frame) | 21.37 / **13.89** | 20.41 / **13.26** |
| The worst frame of a fight (median) | 14 (the frame) | 59.13 / **38.44** | 63.62 / **41.36** |
| The first-shot hitch (worst frame in 0.3 s after the first shot, median) |  | 30.26 / **19.67** | 30.68 / **19.94** |
| The gang's brains' worst frame (median) |  | 18.09 / **11.76** | 18.75 / **12.18** |
| Frames over 16.7 ms here, a fight | | 270.8 | 381.0 |
| Frames over 28 ms here (twice the budget), a fight | | 23.5 | 21.7 |
| Gang brain frames over 2 ms, a fight | | 208.5 | 348.7 |

### The worst frames

| ms here | fight | at s | people ms | its heaviest timers (ms) |
|---|---|---|---|---|
| 184.0 | D cover table s2 | 2.62 | 6.9 | people_body 2.4, people_prep 0.9, people_prep_sum 1.9, people_skeleton 1.0, structures 0.9 |
| 99.6 | D+ cover table s2 | 1.82 | 5.2 | people_body 1.8, people_prep 1.0, people_prep_sum 1.6, people_skeleton 0.7, room_light 0.7 |
| 86.0 | D+ cover table s2 | 26.93 | 8.0 | civilian_brain 1.7, people_body 2.2, people_prep_sum 1.2, train 1.0, valley_folk 1.0 |
| 82.7 | D+ hold table s2 | 3.53 | 76.1 | civilian_brain 0.8, outlaw_brain 71.9, people_body 1.7, people_prep 0.7, people_prep_sum 1.0 |
| 77.0 | D cover door s1 | 5.72 | 6.4 | civilian_brain 0.8, people_body 2.1, people_prep_sum 1.4, people_skeleton 0.8, structures 0.7 |
| 73.9 | D cover door s1 | 3.03 | 6.9 | fire_apply 1.3, people_body 2.2, people_prep 0.8, senses 1.4, settle_queue 1.3 |
| 71.9 | D+ cover door s1 | 3.03 | 6.2 | fire_apply 1.3, people_body 1.9, people_prep_sum 0.9, senses 1.4, settle_queue 1.3 |
| 70.9 | D+ cover door s1 | 22.22 | 7.2 | civilian_brain 0.9, people_body 2.1, people_prep 0.9, people_prep_sum 1.6, senses 0.8 |
