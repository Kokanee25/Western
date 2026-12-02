# The line demand list

What the town needs written so a player who's there for a whole play-week hears no repeat, against what docs/scripts/town.json has now, worst first. From 100 seeds x 28 days (400 play-weeks).

How each is counted (the assumptions, so they can be argued with):
- **exchange**: an hour a cast is together, awake and calm at spots of the exchange's place = one exchange a player standing with them could hear (Overheard holds one, then its men rest). Need = such hours a week; have = the script's exchanges for that cast and place.
- **pass / chat**: each time Harlan comes by a man (pass) or stays by two (chat) in the lab's walk (an hour at a place, the saloon most evenings) = one line. Have = the wordings in his pools.
- **verb**: a player doing each verb once a day, each use wanting its answers (the man, two who saw, the town's next-day mention) unheard that week. Have = the wordings of the lines that answer it. A verb the game hasn't got (arrest's answers, help, look away...) has none.
- **incident**: event x the man's tie to whom it happened (people.json `ties`: family, friend, enemy, owes, owed, works_for, employs; a like or dislike where there's no tie) x how he knows (saw, heard it, told first-hand by a witness, told third-hand) x when, each man's first knowing of it counted. Generic news lines ("him") count as had only for strangers.
- **pair** (#1434): two people with a tie on their cards (family, friend, enemy, a debt, work) who are together where Harlan could stand, an hour = one exchange, at most 3 a week a pair. Have = the exchanges written for the two of them. People with no tie use the chat pools.

Shortfall by kind: exchange 509, verb 343, pair 132, incident 25, pass 6, chat 4

**Total: 1609 lines a play-week wanted, 4402 there, shortfall 1018.**

The dead (#1434): on average 3 of 50 people were dead by a run's last day (incidents kill and nobody comes to replace them), so a long run's week is an emptying town's and reads low. For the living town run many seeds for a few weeks (`--days=28 --seeds=1-100`).

Per person (pass, chat and their exchanges' share): saloon_girl 79, barkeep 72, loudmouth 70, miner 47, townsman 42, rancher 42, liveryman 40, storekeeper 39, store_wife 32, landlady 30, town_drunk 29, drifter 26, doctor 9, smith 8, churchman 8, saloon_anna 8, saloon_belle 6, fiddler 5, undertaker 5, section_hand 4, gallegos_son 4, hardware 4, section_boss 4, baker_girl 4, butcher_boy 3, section_boy 3, hotel_girl 3, butcher 3, depot_agent 3, wagonwright 3, midwife 2, section_wife 2, bank_clerk 2, joiner 2, land_agent 2, spike_keeper 2, baker_wife 1, banker_wife 1, banker 1, shift_boss 1, butcher_wife 0, assayer 0, baker 0, baron_housekeeper 0, swede 0, barber 0, pianist 0, night_miner 0, hotel_cook 0, earl 0

| short | need/week | have | kind | who | where | situation |
|---|---|---|---|---|---|---|
| 31.0 | 33.0 | 2 | exchange | barkeep,saloon_girl | saloon.bar | together, calm, at their place |
| 28 | 28 | 0 | verb | anyone there |  | answer to arrest |
| 26.4 | 30.4 | 4 | exchange | miner,rancher | saloon.bar | together, calm, at their place |
| 25.8 | 26.8 | 1 | exchange | miner,saloon_girl | saloon.bar | together, calm, at their place |
| 24.4 | 28.4 | 4 | exchange | loudmouth,miner | saloon.bar | together, calm, at their place |
| 22.1 | 27.1 | 5 | exchange | barkeep,rancher | saloon.bar | together, calm, at their place |
| 21 | 21 | 0 | verb | anyone there |  | answer to helped |
| 21 | 21 | 0 | verb | anyone there |  | answer to cheated_at_cards |
| 21 | 21 | 0 | verb | anyone there |  | answer to ignored_crime |
| 21 | 21 | 0 | verb | anyone there |  | answer to look_away |
| 21 | 21 | 0 | verb | anyone there |  | answer to detain |
| 21 | 21 | 0 | verb | anyone there |  | answer to drunk_tank |
| 21 | 21 | 0 | verb | anyone there |  | answer to take_to_jail |
| 20.6 | 22.6 | 2 | exchange | landlady,townsman | hotel | together, calm, at their place |
| 20.3 | 21.3 | 1 | exchange | loudmouth,saloon_girl | saloon.bar | together, calm, at their place |
| 19.5 | 20.5 | 1 | exchange | rancher,saloon_girl | saloon.bar | together, calm, at their place |
| 19.4 | 20.4 | 1 | exchange | liveryman,saloon_girl | saloon.table | together, calm, at their place |
| 19.1 | 20.1 | 1 | exchange | barkeep,town_drunk | saloon.bar | together, calm, at their place |
| 19 | 28 | 9 | verb | anyone there |  | answer to kick |
| 17.0 | 22.0 | 5 | exchange | barkeep,loudmouth | saloon.bar | together, calm, at their place |
| 16.1 | 17.1 | 1 | exchange | storekeeper,townsman | store | together, calm, at their place |
| 15.9 | 16.9 | 1 | exchange | saloon_girl,storekeeper | saloon.table | together, calm, at their place |
| 15.8 | 16.8 | 1 | exchange | liveryman,saloon_girl,storekeeper | saloon.table | together, calm, at their place |
| 15.0 | 17.0 | 2 | exchange | store_wife,townsman | store | together, calm, at their place |
| 14.2 | 15.2 | 1 | exchange | loudmouth,store_wife | store | together, calm, at their place |
| 13.8 | 15.8 | 2 | exchange | barkeep,loudmouth,rancher | saloon.bar | together, calm, at their place |
| 13.2 | 14.2 | 1 | exchange | drifter,loudmouth | street | together, calm, at their place |
| 13.1 | 15.1 | 2 | exchange | store_wife,storekeeper | store | together, calm, at their place |
| 13.0 | 15.0 | 2 | exchange | landlady,store_wife | hotel | together, calm, at their place |
| 13 | 28 | 15 | verb | anyone there |  | answer to shove |
| 12.0 | 24.0 | 12 | exchange | barkeep,miner | saloon.bar | together, calm, at their place |
| 12 | 14 | 2 | verb | anyone there |  | answer to draw |
| 12 | 14 | 2 | verb | anyone there |  | answer to aim_at |
| 11.0 | 12.0 | 1 | exchange | doctor,landlady | hotel | together, calm, at their place |
| 11 | 14 | 3 | verb | anyone there |  | answer to bluff_called |
| 11 | 14 | 3 | verb | anyone there |  | answer to called_cheat_false |
| 10.8 | 12.8 | 2 | exchange | loudmouth,storekeeper | store | together, calm, at their place |
| 10.0 | 12.0 | 2 | exchange | drifter,liveryman | livery | together, calm, at their place |
| 10 | 14 | 4 | verb | anyone there |  | answer to won_pot |
| 10 | 14 | 4 | verb | anyone there |  | answer to called_cheat_true |
| 10 | 14 | 4 | verb | anyone there |  | answer to warned_earl |
| 10 | 14 | 4 | verb | anyone there |  | answer to sat_still |
| 10 | 14 | 4 | verb | anyone there |  | answer to grabbed_cody |
| 9.6 | 10.6 | 1 | exchange | barkeep,drifter | saloon.bar | together, calm, at their place |
| 9 | 21 | 12 | verb | anyone there |  | answer to jail_sarge |
| 8.9 | 9.9 | 1 | exchange | liveryman,town_drunk | livery | together, calm, at their place |
| 8.8 | 9.8 | 1 | exchange | liveryman,smith | livery | together, calm, at their place |
| 8 | 21 | 13 | verb | anyone there |  | answer to bought_round |
| 7.4 | 8.4 | 1 | exchange | drifter,landlady | hotel | together, calm, at their place |
| 7.0 | 8.0 | 1 | exchange | barkeep,townsman | saloon.bar | together, calm, at their place |
| 7 | 21 | 14 | verb | anyone there |  | answer to shoot_air |
| 7 | 14 | 7 | verb | anyone there |  | answer to drank |
| 6.91 | 6.91 | 0 | incident | a man who's its stranger |  | shots.story, told thirdhand, next day |
| 6.7 | 8.7 | 2 | exchange | loudmouth,townsman | store | together, calm, at their place |
| 5.9 | 6.9 | 1 | exchange | liveryman,townsman | livery | together, calm, at their place |
| 5.6 | 6.6 | 1 | exchange | liveryman,loudmouth | livery | together, calm, at their place |
| 5.6 | 5.6 | 0 | pass | town_drunk | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 5 | 7 | 2 | verb | anyone there |  | answer to let_go_sarge |
| 4.7 | 5.7 | 1 | exchange | churchman,loudmouth | street | together, calm, at their place |
| 4.2 | 5.2 | 1 | exchange | loudmouth,miner,undertaker | saloon.bar | together, calm, at their place |
| 4.1 | 5.1 | 1 | exchange | churchman,townsman | street | together, calm, at their place |
| 3.8 | 5.8 | 2 | exchange | barkeep,undertaker | saloon.bar | together, calm, at their place |
| 3.6 | 3.6 | 0 | chat | town_drunk | by another man, Harlan near | a word to the man by him |
| 3.1 | 5.1 | 2 | exchange | doctor,townsman | street | together, calm, at their place |
| 3.0 | 4.0 | 1 | exchange | miner,townsman | saloon.bar | together, calm, at their place |
| 3 | 7 | 4 | verb | anyone there |  | answer to shake |
| 3.0 | 3.0 | 0 | pair | baker_girl,section_boy | at:depot | tied (friend), together 13.9 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | bank_clerk,hotel_girl | lot:hotel | tied (friend), together 13.8 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | barkeep,fiddler | hall:saloon | tied (employs), together 45.1 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | barkeep,saloon_anna | hall:saloon | tied (employs), together 15.5 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | barkeep,saloon_belle | hall:saloon | tied (employs), together 22.6 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | butcher_boy,drifter | lot:saloon | tied (friend), together 6.8 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | butcher_boy,saloon_anna | lot:saloon | tied (friend), together 4.1 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | butcher,loudmouth | hall:saloon | tied (enemy), together 5.4 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | depot_agent,gallegos_son | at:depot | tied (friend), together 32.3 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | fiddler,saloon_belle | hall:saloon | tied (friend), together 22.2 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | butcher,hardware | hall:saloon | tied (friend), together 6.9 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | hotel_girl,landlady | lot:hotel | tied (works_for), together 5.2 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | joiner,undertaker | hall:saloon | tied (enemy), together 5.8 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | land_agent,rancher | hall:saloon | tied (enemy), together 13.9 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | gallegos_son,liveryman | lot:livery | tied (friend), together 19.7 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | liveryman,rancher | hall:saloon | tied (friend), together 20.7 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | loudmouth,town_drunk | hall:saloon | tied (enemy), together 41.3 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | saloon_anna,saloon_belle | lot:saloon | tied (friend), together 19.2 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | saloon_anna,saloon_girl | hall:saloon | tied (friend), together 15.6 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | saloon_belle,saloon_girl | hall:saloon | tied (friend), together 22.8 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | depot_agent,section_boss | at:depot | tied (friend), together 5.6 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | section_boss,section_boy | at:depot | tied (family), together 4.8 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | saloon_anna,section_hand | hall:saloon | tied (friend), together 7.5 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | saloon_girl,section_hand | hall:saloon | tied (owed), together 20.3 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | section_hand,spike_keeper | at:silver_spike | tied (owes), together 13.6 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | store_wife,town_drunk | lot:general_store | tied (enemy), together 5.9 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | hardware,storekeeper | hall:saloon | tied (enemy), together 5.7 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | storekeeper,wagonwright | lot:general_store | tied (family), together 3.9 h a week where Harlan can hear |
| 3.0 | 3.0 | 0 | pair | smith,wagonwright | lot:blacksmith | tied (friend), together 6.6 h a week where Harlan can hear |
| 2.8 | 2.8 | 0 | pair | drifter,gallegos_son | lot:livery | tied (friend), together 2.8 h a week where Harlan can hear |
| 2.5 | 3.5 | 1 | exchange | churchman,storekeeper | street | together, calm, at their place |
| 2.4 | 2.4 | 0 | pair | doctor,midwife | lot:hotel | tied (friend), together 2.4 h a week where Harlan can hear |
| 2.1 | 2.1 | 0 | pair | baker_girl,baker_wife | lot:general_store | tied (family), together 2.1 h a week where Harlan can hear |
| 2.1 | 2.1 | 0 | pair | baker_girl,midwife | lot:general_store | tied (friend), together 2.1 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | barkeep,drifter | hall:saloon | tied (owed), together 10.6 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | barkeep,town_drunk | hall:saloon | tied (employs), together 26.8 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | churchman,store_wife | lot:general_store | tied (friend), together 4.7 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | doctor,landlady | lot:hotel | tied (friend), together 12.0 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | fiddler,town_drunk | hall:saloon | tied (friend), together 26.3 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | liveryman,town_drunk | hall:saloon | tied (friend), together 30.5 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | liveryman,loudmouth | hall:saloon | tied (enemy), together 22.9 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | fiddler,saloon_girl | hall:saloon | tied (friend), together 45.9 h a week where Harlan can hear |
| 2.0 | 2.0 | 0 | pair | section_boss,section_wife | at:church | tied (family), together 2.0 h a week where Harlan can hear |
| 2.0 | 3.0 | 1 | pair | churchman,storekeeper | lot:general_store | tied (owes), together 3.5 h a week where Harlan can hear |
| 2.0 | 2.0 | 0 | pair | hardware,smith | lot:blacksmith | tied (friend), together 2.0 h a week where Harlan can hear |
| 1.99 | 6.99 | 5 | incident | a man who's its stranger |  | rough, told thirdhand, same day |
| 1.91 | 1.91 | 0 | incident | a man who's its stranger |  | shots.story, told firsthand, next day |
| 1.9 | 1.9 | 0 | pair | banker,banker_wife | at:church | tied (family), together 1.9 h a week where Harlan can hear |
| 1.52 | 6.52 | 5 | incident | a man who's its stranger |  | rough, told thirdhand, next day |
| 1.5 | 2.5 | 1 | exchange | drifter,smith | livery | together, calm, at their place |
| 1.4 | 2.4 | 1 | exchange | loudmouth,saloon_girl | street | together, calm, at their place |
| 1.4 | 1.4 | 0 | incident | a man who's its stranger |  | shots.story, saw, same day |
| 1.2 | 1.2 | 0 | pair | section_wife,store_wife | lot:general_store | tied (friend), together 1.2 h a week where Harlan can hear |
| 1 | 7 | 6 | verb | anyone there |  | answer to nod |
| 1.0 | 3.0 | 2 | pair | barkeep,saloon_girl | hall:saloon | tied (employs), together 53.0 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | landlady,store_wife | lot:hotel | tied (enemy), together 15.0 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | drifter,liveryman | lot:livery | tied (works_for), together 17.0 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | loudmouth,townsman | lot:general_store | tied (friend), together 28.5 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | loudmouth,storekeeper | lot:general_store | tied (works_for), together 34.3 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | store_wife,storekeeper | lot:general_store | tied (family), together 30.2 h a week where Harlan can hear |
| 1.0 | 3.0 | 2 | pair | landlady,townsman | lot:hotel | tied (owed), together 22.7 h a week where Harlan can hear |
| 0.9 | 1.9 | 1 | exchange | drifter,saloon_girl | street | together, calm, at their place |
| 0.9 | 1.9 | 1 | pair | drifter,saloon_girl | lot:saloon | tied (friend), together 1.9 h a week where Harlan can hear |
| 0.6 | 0.6 | 0 | pair | shift_boss,smith | lot:blacksmith | tied (owes), together 0.6 h a week where Harlan can hear |
| 0.5 | 0.5 | 0 | incident | a man who's its friend |  | shots.story, saw, same day |
| 0.5 | 0.5 | 0 | pair | miner,shift_boss | hall:saloon | tied (works_for), together 0.5 h a week where Harlan can hear |
| 0.5 | 0.5 | 0 | pair | baker_wife,store_wife | lot:general_store | tied (friend), together 0.5 h a week where Harlan can hear |
| 0.5 | 0.5 | 0 | pair | butcher_wife,store_wife | lot:general_store | tied (friend), together 0.5 h a week where Harlan can hear |
| 0.4 | 10.4 | 10 | chat | saloon_girl | by another man, Harlan near | a word to the man by him |
| 0.4 | 0.4 | 0 | incident | a man who's its friend |  | rough, told thirdhand, same day |
| 0.4 | 0.4 | 0 | pair | banker_wife,store_wife | lot:general_store | tied (enemy), together 0.4 h a week where Harlan can hear |
| 0.38 | 0.38 | 0 | incident | a man who's its enemy |  | rough, told thirdhand, same day |
| 0.36 | 0.36 | 0 | incident | a man who's its friend |  | rough, told thirdhand, next day |
| 0.36 | 0.36 | 0 | incident | a man who's its enemy |  | shots, told thirdhand, same day |
| 0.36 | 0.36 | 0 | incident | a man who's its friend |  | shots, told thirdhand, same day |
| 0.33 | 0.33 | 0 | incident | a man who's its stranger |  | shots.story, told thirdhand, days after |
| 0.3 | 0.3 | 0 | incident | a man who's its enemy |  | rough, told thirdhand, next day |
| 0.3 | 0.3 | 0 | pair | butcher_boy,butcher_wife | lot:general_store | tied (family), together 0.3 h a week where Harlan can hear |
| 0.29 | 0.29 | 0 | incident | a man who's its friend |  | rough, saw, same day |
| 0.29 | 0.29 | 0 | incident | a man who's its friend |  | rough, told firsthand, same day |
| 0.25 | 0.25 | 0 | incident | a man who's its enemy |  | shots.story, saw, same day |
| 0.25 | 0.25 | 0 | incident | a man who's its owes |  | shots.story, heard, same day |
| 0.25 | 0.25 | 0 | incident | a man who's its stranger |  | shots.story, heard, same day |
| 0.21 | 0.21 | 0 | incident | a man who's its enemy |  | shooting, told firsthand, next day |
| ... | | | | 332 more in demand.json | | |

**Exchanges whose cast is never together at their place** (22 of 115: written, never heard): heard.behind_trough, heard.claret, heard.cut_em, heard.dixie, heard.farmer_star, heard.in_g, heard.in_red, heard.leave_the_dime, heard.light_tonight, heard.no_name, heard.north_side, heard.open_door, heard.rose_of_tralee, heard.sixty_a_month, heard.steinway, heard.sticking_c, heard.swedes_hand_doc, heard.the_plate, heard.twelve_souls, heard.under_the_half_hour, heard.wood_box, heard.your_saddle