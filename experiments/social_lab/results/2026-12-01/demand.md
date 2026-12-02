# The line demand list

What the town needs written so a player who's there for a whole play-week hears no repeat, against what docs/scripts/town.json has now, worst first. From 20 seeds x 1000 days (2857 play-weeks).

How each is counted (the assumptions, so they can be argued with):
- **exchange**: an hour a cast is together, awake and calm at spots of the exchange's place = one exchange a player standing with them could hear (Overheard holds one, then its men rest). Need = such hours a week; have = the script's exchanges for that cast and place.
- **pass / chat**: each time Harlan comes by a man (pass) or stays by two (chat) in the lab's walk (an hour at a place, the saloon most evenings) = one line. Have = the wordings in his pools.
- **verb**: a player doing each verb once a day, each use wanting its answers (the man, two who saw, the town's next-day mention) unheard that week. Have = the wordings of the lines that answer it. A verb the game hasn't got (arrest's answers, help, look away...) has none.
- **incident**: event x the man's tie to whom it happened (people.json likes = friend, dislikes = enemy; family and debts aren't in the data) x how he knows (saw, heard it, told first-hand by a witness, told third-hand) x when, each man's first knowing of it counted. Generic news lines ("him") count as had only for strangers.

**Total: 658 lines a play-week wanted, 2075 there, shortfall 375.**

Per person (pass, chat and their exchanges' share): miner 6, rancher 5, loudmouth 3, barkeep 3, town_drunk 3, landlady 3, townsman 2, store_wife 2, saloon_girl 2, storekeeper 1, liveryman 0, drifter 0, smith 0, doctor 0, undertaker 0, churchman 0, fiddler 0, pianist 0

| short | need/week | have | kind | who | where | situation |
|---|---|---|---|---|---|---|
| 28 | 28 | 0 | verb | anyone there |  | answer to arrest |
| 21 | 21 | 0 | verb | anyone there |  | answer to helped |
| 21 | 21 | 0 | verb | anyone there |  | answer to cheated_at_cards |
| 21 | 21 | 0 | verb | anyone there |  | answer to ignored_crime |
| 21 | 21 | 0 | verb | anyone there |  | answer to look_away |
| 21 | 21 | 0 | verb | anyone there |  | answer to detain |
| 21 | 21 | 0 | verb | anyone there |  | answer to drunk_tank |
| 21 | 21 | 0 | verb | anyone there |  | answer to take_to_jail |
| 19 | 28 | 9 | verb | anyone there |  | answer to kick |
| 13 | 28 | 15 | verb | anyone there |  | answer to shove |
| 12 | 14 | 2 | verb | anyone there |  | answer to draw |
| 12 | 14 | 2 | verb | anyone there |  | answer to aim_at |
| 11 | 14 | 3 | verb | anyone there |  | answer to bluff_called |
| 11 | 14 | 3 | verb | anyone there |  | answer to called_cheat_false |
| 10 | 14 | 4 | verb | anyone there |  | answer to won_pot |
| 10 | 14 | 4 | verb | anyone there |  | answer to called_cheat_true |
| 10 | 14 | 4 | verb | anyone there |  | answer to warned_earl |
| 10 | 14 | 4 | verb | anyone there |  | answer to sat_still |
| 10 | 14 | 4 | verb | anyone there |  | answer to grabbed_cody |
| 9 | 21 | 12 | verb | anyone there |  | answer to jail_sarge |
| 8 | 21 | 13 | verb | anyone there |  | answer to bought_round |
| 7 | 21 | 14 | verb | anyone there |  | answer to shoot_air |
| 7 | 14 | 7 | verb | anyone there |  | answer to drank |
| 6.4 | 10.4 | 4 | exchange | miner,rancher | saloon.bar | together, calm, at their place |
| 5.1 | 9.1 | 4 | exchange | loudmouth,miner | saloon.bar | together, calm, at their place |
| 5 | 7 | 2 | verb | anyone there |  | answer to let_go_sarge |
| 3.3 | 8.3 | 5 | exchange | barkeep,rancher | saloon.bar | together, calm, at their place |
| 3 | 7 | 4 | verb | anyone there |  | answer to shake |
| 2.7 | 4.7 | 2 | exchange | landlady,townsman | hotel | together, calm, at their place |
| 2.0 | 4.0 | 2 | exchange | landlady,store_wife | hotel | together, calm, at their place |
| 1.7 | 3.7 | 2 | exchange | store_wife,townsman | store | together, calm, at their place |
| 1.3 | 3.3 | 2 | exchange | barkeep,saloon_girl | saloon.bar | together, calm, at their place |
| 1.3 | 1.3 | 0 | pass | town_drunk | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 1.2 | 1.2 | 0 | chat | town_drunk | by another man, Harlan near | a word to the man by him |
| 1 | 7 | 6 | verb | anyone there |  | answer to nod |
| 0.9 | 1.9 | 1 | exchange | miner,saloon_girl | saloon.bar | together, calm, at their place |
| 0.9 | 1.9 | 1 | exchange | rancher,saloon_girl | saloon.bar | together, calm, at their place |
| 0.8 | 2.8 | 2 | exchange | store_wife,storekeeper | store | together, calm, at their place |
| 0.6 | 5.6 | 5 | exchange | barkeep,loudmouth | saloon.bar | together, calm, at their place |
| 0.5 | 12.5 | 12 | exchange | barkeep,miner | saloon.bar | together, calm, at their place |
| 0.5 | 1.5 | 1 | exchange | loudmouth,saloon_girl | saloon.bar | together, calm, at their place |
| 0.4 | 1.4 | 1 | exchange | liveryman,saloon_girl | saloon.table | together, calm, at their place |
| 0.4 | 1.4 | 1 | exchange | storekeeper,townsman | store | together, calm, at their place |
| 0.3 | 1.3 | 1 | exchange | drifter,landlady | hotel | together, calm, at their place |
| 0.3 | 1.3 | 1 | exchange | liveryman,town_drunk | livery | together, calm, at their place |
| 0.3 | 1.3 | 1 | exchange | loudmouth,store_wife | store | together, calm, at their place |
| 0.3 | 2.3 | 2 | exchange | loudmouth,storekeeper | store | together, calm, at their place |
| 0.2 | 1.2 | 1 | exchange | liveryman,smith | livery | together, calm, at their place |
| 0.2 | 1.2 | 1 | exchange | saloon_girl,storekeeper | saloon.table | together, calm, at their place |
| 0.1 | 1.1 | 1 | exchange | doctor,landlady | hotel | together, calm, at their place |
| 0.05 | 0.05 | 0 | incident | a man who's its enemy |  | rough, saw, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its friend |  | rough, saw, same day |
| 0.04 | 0.04 | 0 | incident | a man who's its stranger |  | shots.story, told thirdhand, next day |
| 0.03 | 0.03 | 0 | incident | a man who's its enemy |  | rough, told firsthand, same day |
| 0.03 | 0.03 | 0 | incident | a man who's its stranger |  | shots.story, told firsthand, next day |
| 0.03 | 0.03 | 0 | incident | a man who's its friend |  | shots, heard, same day |
| 0.03 | 0.03 | 0 | incident | a man who's its friend |  | shots, saw, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its friend |  | rough, told firsthand, next day |
| 0.02 | 0.02 | 0 | incident | a man who's its friend |  | rough, told firsthand, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its friend |  | rough, told thirdhand, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its friend |  | shooting, saw, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its stranger |  | shots.story, saw, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its enemy |  | shots, heard, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its enemy |  | shots, saw, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its enemy |  | shots, told thirdhand, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its friend |  | shots, told thirdhand, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its enemy |  | rough, told firsthand, next day |
| 0.02 | 0.02 | 0 | incident | a man who's its enemy |  | rough, told thirdhand, same day |
| 0.02 | 0.02 | 0 | incident | a man who's its enemy |  | shooting, saw, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its enemy |  | killing, told firsthand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | killing, told firsthand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | killing, told thirdhand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | killing, told thirdhand, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its enemy |  | shooting, told firsthand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | shooting, told firsthand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | shooting, told thirdhand, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its enemy |  | shots.story, saw, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | shots.story, saw, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its stranger |  | shots.story, heard, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | shots, told firsthand, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | rough, told firsthand, days after |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | rough, told thirdhand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its enemy |  | shooting, told firsthand, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | shooting, told firsthand, same day |
| 0.01 | 0.01 | 0 | incident | a man who's its enemy |  | rough, told thirdhand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its enemy |  | shots, told thirdhand, next day |
| 0.01 | 0.01 | 0 | incident | a man who's its friend |  | shots, told thirdhand, next day |
| 0.0 | 0.6 | 1 | exchange | barkeep,drifter | saloon.bar | together, calm, at their place |
| 0.0 | 1.6 | 2 | exchange | barkeep,loudmouth,rancher | saloon.bar | together, calm, at their place |
| 0.0 | 1.0 | 1 | exchange | barkeep,town_drunk | saloon.bar | together, calm, at their place |
| 0.0 | 0.4 | 1 | exchange | barkeep,townsman | saloon.bar | together, calm, at their place |
| 0.0 | 0.7 | 2 | exchange | barkeep,undertaker | saloon.bar | together, calm, at their place |
| 0.0 | 0.6 | 1 | exchange | churchman,loudmouth | street | together, calm, at their place |
| 0.0 | 0.4 | 1 | exchange | churchman,storekeeper | street | together, calm, at their place |
| 0.0 | 0.6 | 1 | exchange | churchman,townsman | street | together, calm, at their place |
| 0.0 | 0.8 | 2 | exchange | doctor,townsman | street | together, calm, at their place |
| 0.0 | 1.5 | 2 | exchange | drifter,liveryman | livery | together, calm, at their place |
| 0.0 | 0.9 | 1 | exchange | drifter,loudmouth | street | together, calm, at their place |
| 0.0 | 0.2 | 1 | exchange | drifter,saloon_girl | street | together, calm, at their place |
| 0.0 | 0.8 | 1 | exchange | liveryman,loudmouth | livery | together, calm, at their place |
| 0.0 | 0.9 | 1 | exchange | liveryman,saloon_girl,storekeeper | saloon.table | together, calm, at their place |
| 0.0 | 11.1 | 13 | exchange | liveryman,storekeeper | saloon.table | together, calm, at their place |
| 0.0 | 0.7 | 1 | exchange | liveryman,townsman | livery | together, calm, at their place |
| 0.0 | 0.4 | 1 | exchange | loudmouth,miner,undertaker | saloon.bar | together, calm, at their place |
| 0.0 | 0.2 | 1 | exchange | loudmouth,saloon_girl | street | together, calm, at their place |
| 0.0 | 1.4 | 2 | exchange | loudmouth,townsman | store | together, calm, at their place |
| 0.0 | 0.3 | 1 | exchange | miner,townsman | saloon.bar | together, calm, at their place |
| 0.0 | 0.2 | 1 | exchange | drifter,smith | livery | together, calm, at their place |
| 0.0 | 0.3 | 2 | exchange | liveryman,smith | smithy | together, calm, at their place |
| 0.0 | 0.7 | 40 | pass | barkeep | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.1 | 36 | pass | churchman | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.1 | 40 | pass | doctor | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.2 | 40 | pass | drifter | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 1.0 | 36 | pass | fiddler | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.2 | 20 | pass | landlady | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.7 | 42 | pass | liveryman | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.8 | 48 | pass | loudmouth | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.8 | 36 | pass | miner | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.1 | 36 | pass | pianist | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.8 | 36 | pass | rancher | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.8 | 20 | pass | saloon_girl | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.3 | 42 | pass | smith | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.2 | 16 | pass | store_wife | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.3 | 53 | pass | storekeeper | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.2 | 36 | pass | townsman | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.3 | 39 | pass | undertaker | wherever Harlan comes by him | Harlan passes (a greeting, a look, a word) |
| 0.0 | 0.9 | 40 | chat | barkeep | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.0 | 38 | chat | churchman | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.0 | 40 | chat | doctor | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.2 | 40 | chat | drifter | by another man, Harlan near | a word to the man by him |
| 0.0 | 1.6 | 38 | chat | fiddler | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.1 | 10 | chat | landlady | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.7 | 40 | chat | liveryman | by another man, Harlan near | a word to the man by him |
| 0.0 | 1.2 | 40 | chat | loudmouth | by another man, Harlan near | a word to the man by him |
| 0.0 | 1.3 | 38 | chat | miner | by another man, Harlan near | a word to the man by him |
| 0.0 | 1.6 | 38 | chat | rancher | by another man, Harlan near | a word to the man by him |
| 0.0 | 1.4 | 10 | chat | saloon_girl | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.2 | 8 | chat | store_wife | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.3 | 40 | chat | storekeeper | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.2 | 38 | chat | townsman | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.1 | 38 | chat | undertaker | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.1 | 38 | chat | pianist | by another man, Harlan near | a word to the man by him |
| 0.0 | 0.0 | 40 | chat | smith | by another man, Harlan near | a word to the man by him |
| 0 | 28 | 35 | verb | anyone there |  | answer to shoot_wound |
| 0 | 28 | 43 | verb | anyone there |  | answer to shoot_kill |
| 0 | 14 | 14 | verb | anyone there |  | answer to stood_sarge |
| 0.0 | 0.86 | 24 | incident | a man who's its none |  | bar, saw, same day |
| 0.0 | 0.07 | 24 | incident | a man who's its none |  | bar, told firsthand, days after |
| 0.0 | 0.25 | 24 | incident | a man who's its none |  | bar, told firsthand, next day |
| 0.0 | 0.15 | 24 | incident | a man who's its none |  | bar, told firsthand, same day |
| ... | | | | 79 more in demand.json | | |

**Exchanges whose cast is never together at their place** (22 of 115: written, never heard): heard.behind_trough, heard.claret, heard.cut_em, heard.dixie, heard.farmer_star, heard.in_g, heard.in_red, heard.leave_the_dime, heard.light_tonight, heard.no_name, heard.north_side, heard.open_door, heard.rose_of_tralee, heard.sixty_a_month, heard.steinway, heard.sticking_c, heard.swedes_hand_doc, heard.the_plate, heard.twelve_souls, heard.under_the_half_hour, heard.wood_box, heard.your_saddle