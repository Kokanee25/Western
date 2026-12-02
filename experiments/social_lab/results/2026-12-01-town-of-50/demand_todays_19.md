# The line demand list

What the town needs written so a player who's there for a whole play-week hears no repeat, against what docs/scripts/town.json has now, worst first. From 100 seeds x 28 days (400 play-weeks).

How each is counted (the assumptions, so they can be argued with):
- **exchange**: an hour a cast is together, awake and calm at spots of the exchange's place = one exchange a player standing with them could hear (Overheard holds one, then its men rest). Need = such hours a week; have = the script's exchanges for that cast and place.
- **pass / chat**: each time Harlan comes by a man (pass) or stays by two (chat) in the lab's walk (an hour at a place, the saloon most evenings) = one line. Have = the wordings in his pools.
- **verb**: a player doing each verb once a day, each use wanting its answers (the man, two who saw, the town's next-day mention) unheard that week. Have = the wordings of the lines that answer it. A verb the game hasn't got (arrest's answers, help, look away...) has none.
- **incident**: event x the man's tie to whom it happened (people.json `ties`: family, friend, enemy, owes, owed, works_for, employs; a like or dislike where there's no tie) x how he knows (saw, heard it, told first-hand by a witness, told third-hand) x when, each man's first knowing of it counted. Generic news lines ("him") count as had only for strangers.
- **pair** (#1434): two people with a tie on their cards (family, friend, enemy, a debt, work) who are together where Harlan could stand, an hour = one exchange, at most 3 a week a pair. Have = the exchanges written for the two of them. People with no tie use the chat pools.

Shortfall by kind: exchange 475, verb 343, pair 39, incident 11, chat 7, pass 6

**Total: 1360 lines a play-week wanted, 2206 there, shortfall 880.**

The dead (#1434): on average 3 of 19 people were dead by a run's last day (incidents kill and nobody comes to replace them), so a long run's week is an emptying town's and reads low. For the living town run many seeds for a few weeks (`--days=28 --seeds=1-100`).

Per person (pass, chat and their exchanges' share): saloon_girl 69, loudmouth 66, barkeep 59, townsman 42, miner 41, liveryman 37, rancher 35, storekeeper 34, store_wife 32, landlady 29, town_drunk 29, drifter 25, churchman 8, doctor 7, smith 6, fiddler 4, undertaker 3, pianist 0, earl 0

| short | need/week | have | kind | who | where | situation |
|---|---|---|---|---|---|---|
| 28 | 28 | 0 | verb | anyone there |  | answer to arrest |
| 25.9 | 27.9 | 2 | exchange | barkeep,saloon_girl | saloon.bar | together, calm, at their place |
| 23.5 | 27.5 | 4 | exchange | miner,rancher | saloon.bar | together, calm, at their place |
| 22.8 | 23.8 | 1 | exchange | miner,saloon_girl | saloon.bar | together, calm, at their place |
| 22.4 | 26.4 | 4 | exchange | loudmouth,miner | saloon.bar | together, calm, at their place |
| 21 | 21 | 0 | verb | anyone there |  | answer to helped |
| 21 | 21 | 0 | verb | anyone there |  | answer to cheated_at_cards |
| 21 | 21 | 0 | verb | anyone there |  | answer to ignored_crime |
| 21 | 21 | 0 | verb | anyone there |  | answer to look_away |
| 21 | 21 | 0 | verb | anyone there |  | answer to detain |
| 21 | 21 | 0 | verb | anyone there |  | answer to drunk_tank |
| 21 | 21 | 0 | verb | anyone there |  | answer to take_to_jail |
| 20.4 | 22.4 | 2 | exchange | landlady,townsman | hotel | together, calm, at their place |
| 19 | 28 | 9 | verb | anyone there |  | answer to kick |
| 18.8 | 19.8 | 1 | exchange | loudmouth,saloon_girl | saloon.bar | together, calm, at their place |
| 18.4 | 23.4 | 5 | exchange | barkeep,rancher | saloon.bar | together, calm, at their place |
| 17.5 | 18.5 | 1 | exchange | rancher,saloon_girl | saloon.bar | together, calm, at their place |
| 17.3 | 18.3 | 1 | exchange | liveryman,saloon_girl | saloon.table | together, calm, at their place |
| 17.0 | 19.0 | 2 | exchange | store_wife,townsman | store | together, calm, at their place |
| 16.8 | 17.8 | 1 | exchange | barkeep,town_drunk | saloon.bar | together, calm, at their place |
| 16.1 | 17.1 | 1 | exchange | storekeeper,townsman | store | together, calm, at their place |
| 15.5 | 16.5 | 1 | exchange | loudmouth,store_wife | store | together, calm, at their place |
| 14.7 | 19.7 | 5 | exchange | barkeep,loudmouth | saloon.bar | together, calm, at their place |
| 14.3 | 15.3 | 1 | exchange | saloon_girl,storekeeper | saloon.table | together, calm, at their place |
| 13.5 | 14.5 | 1 | exchange | liveryman,saloon_girl,storekeeper | saloon.table | together, calm, at their place |
| 13 | 28 | 15 | verb | anyone there |  | answer to shove |
| 12.7 | 14.7 | 2 | exchange | landlady,store_wife | hotel | together, calm, at their place |
| 12.3 | 14.3 | 2 | exchange | store_wife,storekeeper | store | together, calm, at their place |
| 12 | 14 | 2 | verb | anyone there |  | answer to draw |
| 12 | 14 | 2 | verb | anyone there |  | answer to aim_at |
| 11.7 | 13.7 | 2 | exchange | barkeep,loudmouth,rancher | saloon.bar | together, calm, at their place |
| 11.6 | 12.6 | 1 | exchange | drifter,landlady | hotel | together, calm, at their place |
| 11.4 | 12.4 | 1 | exchange | drifter,loudmouth | street | together, calm, at their place |
| 11 | 14 | 3 | verb | anyone there |  | answer to bluff_called |
| 11 | 14 | 3 | verb | anyone there |  | answer to called_cheat_false |
| 10.3 | 12.3 | 2 | exchange | loudmouth,storekeeper | store | together, calm, at their place |
| 10.0 | 11.0 | 1 | exchange | doctor,landlady | hotel | together, calm, at their place |
| 10 | 14 | 4 | verb | anyone there |  | answer to won_pot |
| 10 | 14 | 4 | verb | anyone there |  | answer to called_cheat_true |
| 10 | 14 | 4 | verb | anyone there |  | answer to warned_earl |
| 10 | 14 | 4 | verb | anyone there |  | answer to sat_still |
| 10 | 14 | 4 | verb | anyone there |  | answer to grabbed_cody |
| 9.6 | 10.6 | 1 | exchange | liveryman,smith | livery | together, calm, at their place |
| 9 | 21 | 12 | verb | anyone there |  | answer to jail_sarge |
| 8.9 | 10.9 | 2 | exchange | drifter,liveryman | livery | together, calm, at their place |
| 8.4 | 9.4 | 1 | exchange | barkeep,drifter | saloon.bar | together, calm, at their place |
| 8.2 | 20.2 | 12 | exchange | barkeep,miner | saloon.bar | together, calm, at their place |
| 8 | 21 | 13 | verb | anyone there |  | answer to bought_round |
| 7.6 | 8.6 | 1 | exchange | liveryman,town_drunk | livery | together, calm, at their place |
| 7.4 | 8.4 | 1 | exchange | liveryman,loudmouth | livery | together, calm, at their place |
| 7.0 | 9.0 | 2 | exchange | loudmouth,townsman | store | together, calm, at their place |
| 7 | 21 | 14 | verb | anyone there |  | answer to shoot_air |
| 7 | 14 | 7 | verb | anyone there |  | answer to drank |
| 6.1 | 7.1 | 1 | exchange | barkeep,townsman | saloon.bar | together, calm, at their place |
| 6.1 | 6.1 | 0 | pass | town_drunk | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 5.8 | 6.8 | 1 | exchange | liveryman,townsman | livery | together, calm, at their place |
| 5 | 7 | 2 | verb | anyone there |  | answer to let_go_sarge |
| 4.9 | 4.9 | 0 | chat | town_drunk | by another man, Harlan near | a word to the man by him |
| 4.7 | 5.7 | 1 | exchange | churchman,loudmouth | street | together, calm, at their place |
| 4.7 | 5.7 | 1 | exchange | churchman,townsman | street | together, calm, at their place |
| 3.8 | 4.8 | 1 | exchange | loudmouth,miner,undertaker | saloon.bar | together, calm, at their place |
| 3.2 | 4.2 | 1 | exchange | drifter,smith | livery | together, calm, at their place |
| 3.1 | 5.1 | 2 | exchange | barkeep,undertaker | saloon.bar | together, calm, at their place |
| 3 | 7 | 4 | verb | anyone there |  | answer to shake |
| 3.0 | 3.0 | 0 | pair | barkeep,fiddler | hall:saloon | tied (employs), together 41.1 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | liveryman,rancher | hall:saloon | tied (friend), together 19.1 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | loudmouth,town_drunk | hall:saloon | tied (enemy), together 39.7 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | store_wife,town_drunk | lot:general_store | tied (enemy), together 5.7 h a week where Harlan can hear |
| 2.8 | 3.8 | 1 | exchange | miner,townsman | saloon.bar | together, calm, at their place |
| 2.4 | 4.4 | 2 | exchange | doctor,townsman | street | together, calm, at their place |
| 2.3 | 3.3 | 1 | exchange | churchman,storekeeper | street | together, calm, at their place |
| 2.0 | 3.0 | 1 | pair | barkeep,drifter | hall:saloon | tied (owed), together 9.4 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | barkeep,town_drunk | hall:saloon | tied (employs), together 23.7 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | churchman,store_wife | lot:general_store | tied (friend), together 5.7 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | doctor,landlady | lot:hotel | tied (friend), together 11.0 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | fiddler,town_drunk | hall:saloon | tied (friend), together 26.0 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | liveryman,town_drunk | hall:saloon | tied (friend), together 27.7 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | liveryman,loudmouth | hall:saloon | tied (enemy), together 23.5 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | fiddler,saloon_girl | hall:saloon | tied (friend), together 43.2 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | churchman,storekeeper | lot:general_store | tied (owes), together 3.3 h a week where Harlan can hear |
| 1.9 | 2.9 | 1 | exchange | drifter,saloon_girl | street | together, calm, at their place |
| 1.9 | 2.9 | 1 | pair | drifter,saloon_girl | lot:saloon | tied (friend), together 2.9 h a week where Harlan can hear |
| 1.8 | 2.8 | 1 | exchange | loudmouth,saloon_girl | street | together, calm, at their place |
| 1.8 | 11.8 | 10 | chat | saloon_girl | by another man, Harlan near | a word to the man by him |
| 1.63 | 1.63 | 0 | incident | a man who's its stranger |  | shots.story, told thirdhand, next day |
| 1 | 7 | 6 | verb | anyone there |  | answer to nod |
| 1.0 | 3.0 | 2 | pair | barkeep,saloon_girl | hall:saloon | tied (employs), together 44.7 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | landlady,store_wife | lot:hotel | tied (enemy), together 14.7 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | drifter,liveryman | lot:livery | tied (works_for), together 15.5 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | loudmouth,townsman | lot:general_store | tied (friend), together 31.2 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | loudmouth,storekeeper | lot:general_store | tied (works_for), together 32.6 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | store_wife,storekeeper | lot:general_store | tied (family), together 28.5 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | landlady,townsman | lot:hotel | tied (owed), together 22.4 h a week where Harlan can hear |
| 0.85 | 0.85 | 0 | incident | a man who's its stranger |  | shots.story, told firsthand, next day |
| 0.75 | 0.75 | 0 | incident | a man who's its stranger |  | shots.story, saw, same day |
| 0.5 | 0.5 | 0 | incident | a man who's its friend |  | shots.story, saw, same day |
| 0.25 | 0.25 | 0 | incident | a man who's its enemy |  | shots.story, saw, same day |
| 0.25 | 0.25 | 0 | incident | a man who's its owes |  | shots.story, heard, same day |
| 0.25 | 0.25 | 0 | incident | a man who's its stranger |  | shots.story, heard, same day |
| 0.23 | 0.23 | 0 | incident | a man who's its enemy |  | rough, told thirdhand, same day |
| 0.21 | 0.21 | 0 | incident | a man who's its friend |  | rough, told thirdhand, same day |
| 0.21 | 0.21 | 0 | incident | a man who's its friend |  | shots, heard, same day |
| 0.2 | 0.2 | 0 | incident | a man who's its enemy |  | rough, told firsthand, same day |
| 0.2 | 0.2 | 0 | incident | a man who's its friend |  | rough, saw, same day |
| 0.2 | 0.2 | 0 | incident | a man who's its enemy |  | rough, saw, same day |
| 0.18 | 0.18 | 0 | incident | a man who's its friend |  | shots, saw, same day |
| 0.16 | 0.16 | 0 | incident | a man who's its friend |  | shooting, saw, same day |
| 0.15 | 0.15 | 0 | incident | a man who's its friend |  | rough, told firsthand, next day |
| 0.14 | 0.14 | 0 | incident | a man who's its friend |  | rough, told firsthand, same day |
| 0.14 | 0.14 | 0 | incident | a man who's its friend |  | shots, told thirdhand, same day |
| 0.14 | 0.14 | 0 | incident | a man who's its friend |  | rough, told thirdhand, next day |
| 0.13 | 0.13 | 0 | incident | a man who's its enemy |  | shooting, saw, same day |
| 0.13 | 0.13 | 0 | incident | a man who's its friend |  | shooting, told firsthand, next day |
| 0.12 | 0.12 | 0 | incident | a man who's its works_for |  | rough, told thirdhand, same day |
| 0.12 | 0.12 | 0 | incident | a man who's its enemy |  | shots, heard, same day |
| 0.11 | 0.11 | 0 | incident | a man who's its works_for |  | shots, heard, same day |
| 0.11 | 0.11 | 0 | incident | a man who's its enemy |  | shooting, told firsthand, next day |
| 0.1 | 0.1 | 0 | incident | a man who's its owes |  | shots, heard, same day |
| 0.1 | 0.1 | 0 | incident | a man who's its works_for |  | rough, saw, same day |
| 0.09 | 0.09 | 0 | incident | a man who's its employs |  | shots, saw, same day |
| 0.09 | 0.09 | 0 | incident | a man who's its employs |  | rough, saw, same day |
| 0.09 | 0.09 | 0 | incident | a man who's its works_for |  | shots, told thirdhand, same day |
| 0.09 | 0.09 | 0 | incident | a man who's its enemy |  | shots, saw, same day |
| 0.09 | 0.09 | 0 | incident | a man who's its friend |  | killing, told thirdhand, same day |
| 0.08 | 0.08 | 0 | incident | a man who's its enemy |  | rough, told firsthand, next day |
| 0.07 | 0.07 | 0 | incident | a man who's its works_for |  | rough, told firsthand, same day |
| 0.07 | 0.07 | 0 | incident | a man who's its works_for |  | shots, saw, same day |
| 0.07 | 0.07 | 0 | incident | a man who's its friend |  | shots, told thirdhand, next day |
| 0.07 | 0.07 | 0 | incident | a man who's its enemy |  | rough, told thirdhand, next day |
| 0.07 | 0.07 | 0 | incident | a man who's its friend |  | killing, told firsthand, next day |
| 0.06 | 0.06 | 0 | incident | a man who's its friend |  | shots, told firsthand, same day |
| 0.06 | 0.06 | 0 | incident | a man who's its owed |  | shots, heard, same day |
| 0.06 | 0.06 | 0 | incident | a man who's its owed |  | rough, saw, same day |
| 0.06 | 0.06 | 0 | incident | a man who's its owed |  | rough, told firsthand, same day |
| 0.06 | 0.06 | 0 | incident | a man who's its works_for |  | rough, told thirdhand, next day |
| 0.06 | 0.06 | 0 | incident | a man who's its employs |  | shooting, saw, same day |
| 0.06 | 0.06 | 0 | incident | a man who's its owed |  | rough, told thirdhand, same day |
| 0.05 | 0.05 | 0 | incident | a man who's its family |  | rough, saw, same day |
| 0.05 | 0.05 | 0 | incident | a man who's its friend |  | shooting, told thirdhand, same day |
| 0.05 | 0.05 | 0 | incident | a man who's its owes |  | rough, told firsthand, next day |
| 0.05 | 0.05 | 0 | incident | a man who's its friend |  | shooting, told firsthand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its owes |  | rough, told thirdhand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its enemy |  | shooting, told firsthand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its owes |  | shots, saw, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its enemy |  | shooting, told thirdhand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its enemy |  | shots, told thirdhand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its employs |  | rough, told firsthand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its owes |  | rough, told firsthand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its family |  | rough, told firsthand, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its friend |  | killing, told thirdhand, next day |
| ... | | | | 207 more in demand.json | | |

**Exchanges whose cast is never together at their place** (22 of 115: written, never heard): heard.behind_trough, heard.claret, heard.cut_em, heard.dixie, heard.farmer_star, heard.in_g, heard.in_red, heard.leave_the_dime, heard.light_tonight, heard.no_name, heard.north_side, heard.open_door, heard.rose_of_tralee, heard.sixty_a_month, heard.steinway, heard.sticking_c, heard.swedes_hand_doc, heard.the_plate, heard.twelve_souls, heard.under_the_half_hour, heard.wood_box, heard.your_saddle