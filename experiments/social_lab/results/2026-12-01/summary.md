# The social lab: summary

20 seeds, 1000 days each (20000 town days); 1591 s of lab time. The game's minds on tokens, no scene (README.md).

## Rule failures (worst first)

| rule | failures | per 100 town days | first seen |
|---|---|---|---|
| heard_twice | 3170 | 15.8 | seed 1 day 3 19.75: harlan heard chat.preacher twice today (now from townsman at lot:hotel, first from loudmouth at 14.25) |
| verb_unanswered | 791 | 4.0 | seed 1 day 34 7.25: arrest with 1 men by (smith): no line, no news, no regard moved |
| slot_blank | 82 | 0.4 | seed 1 day 6 14.0: doctor said news.night with a slot filled with nothing: "The  went for Cody bare-handed, by the street. Cody near shot him for it. That's what the hotel's landl |
| sensed_unseen | 21 | 0.1 | seed 12 day 27 14.0: townsman saw record 10 (rough of  by harlan) but the world had him unable to: at hall:saloon |
| regard_wrong_way | 2 | 0.0 | seed 15 day 52 21.5: loudmouth's trust went +0.176 after shoot_kill (its dial -0.300) |

**heard_twice**
- seed 1, day 3, 19.75: harlan heard chat.preacher twice today (now from townsman at lot:hotel, first from loudmouth at 14.25)
- seed 1, day 3, 21.25: liveryman heard chat.reply.could twice today (now from rancher at hall:saloon, first from townsman at 14.25)
- seed 1, day 3, 21.25: loudmouth heard chat.reply.could twice today (now from rancher at hall:saloon, first from townsman at 14.25)
- seed 1, day 3, 21.25: harlan heard chat.reply.could twice today (now from rancher at hall:saloon, first from townsman at 14.25)

**slot_blank**
- seed 1, day 6, 14.0: doctor said news.night with a slot filled with nothing: "The  went for Cody bare-handed, by the street. Cody near shot him for it. That's what the hotel's landlady says, anyhow."
- seed 10, day 5, 21.0: liveryman said news.bar with a slot filled with nothing: "The  was falling about drunk, right here. That's what the loudmouth says, anyhow."
- seed 10, day 6, 17.0: smith said news.night with a slot filled with nothing: "The  let fly at Cody with a glass, by the street. Cody near put one in him. The livery man told me."
- seed 10, day 8, 1.0: miner said news.bar with a slot filled with nothing: "The old soldier was on at the  again, by the street. The whole walk heard it. I had it from the drifter."

**verb_unanswered**
- seed 1, day 34, 7.25: arrest with 1 men by (smith): no line, no news, no regard moved
- seed 1, day 39, 14.0: arrest with 2 men by (store_wife, town_drunk): no line, no news, no regard moved
- seed 1, day 40, 20.5: arrest with 7 men by (barkeep, miner, rancher, fiddler, liveryman, saloon_girl, town_drunk): no line, no news, no regard moved
- seed 1, day 41, 11.75: arrest with 2 men by (store_wife, townsman): no line, no news, no regard moved

**sensed_unseen**
- seed 12, day 27, 14.0: townsman saw record 10 (rough of  by harlan) but the world had him unable to: at hall:saloon
- seed 12, day 27, 14.0: townsman saw record 11 (rough of  by harlan) but the world had him unable to: at hall:saloon
- seed 12, day 36, 17.5: barkeep saw record 21 (rough of  by harlan) but the world had him unable to: at hall:saloon
- seed 12, day 36, 17.5: miner saw record 21 (rough of  by harlan) but the world had him unable to: at hall:saloon

**regard_wrong_way**
- seed 15, day 52, 21.5: loudmouth's trust went +0.176 after shoot_kill (its dial -0.300)
- seed 15, day 52, 21.5: loudmouth's fear went -0.194 after shoot_kill (its dial +0.300)

## Oddities

- retold: 5861
- indoors_deaf: 1632
- natural_death_killing: 31

## Script errors in the game's code during the runs

None.

## The missions table

- acts played (all seeds): no_law_day 20, no_law_night 20, the_sheriff 20, funeral 15, no_justice_cabin 15, no_justice_camp 15, no_justice_hideout 15
- an act no act's facts can start: none
- day kinds: ordinary 15652, sunday 2840, payday 1420, uneasy 88

## Harlan's verbs: does each get an answer?

| verb | tried | done | answered (line, news or regard) | a line | news | regard | nobody there | the game has it |
|---|---|---|---|---|---|---|---|---|
| bought_round | 1053 | 852 | 852 | 4 | 852 | 165 | 201 | yes |
| drank | 1061 | 851 | 851 | 0 | 851 | 189 | 210 | yes |
| shoot_air | 1020 | 817 | 817 | 7 | 817 | 74 | 203 | yes |
| draw | 1067 | 205 | 84 | 2 | 0 | 74 | 862 | yes |
| kick | 1060 | 205 | 205 | 5 | 205 | 114 | 855 | yes |
| shoot_kill | 1041 | 200 | 200 | 2 | 200 | 200 | 841 | yes |
| arrest | 1036 | 199 | 0 | 0 | 0 | 0 | 837 | yes |
| shoot_wound | 1006 | 198 | 198 | 6 | 198 | 119 | 808 | yes |
| aim_at | 1057 | 192 | 109 | 8 | 0 | 104 | 865 | yes |
| shove | 1020 | 172 | 172 | 4 | 172 | 172 | 848 | yes |
| nod | 1010 | 130 | 20 | 3 | 0 | 0 | 880 | yes |
| jail_sarge | 1031 | 121 | 121 | 5 | 121 | 63 | 910 | yes |
| stood_sarge | 977 | 121 | 19 | 2 | 0 | 0 | 856 | yes |
| let_go_sarge | 1102 | 118 | 15 | 1 | 0 | 0 | 984 | yes |
| shake | 1007 | 80 | 7 | 0 | 0 | 0 | 927 | yes |
| bluff_called | 1033 | 0 | 0 | 0 | 0 | 0 | 1033 | yes |
| called_cheat_false | 1064 | 0 | 0 | 0 | 0 | 0 | 1064 | yes |
| called_cheat_true | 995 | 0 | 0 | 0 | 0 | 0 | 995 | yes |
| won_pot | 1005 | 0 | 0 | 0 | 0 | 0 | 1005 | yes |
| cheated_at_cards | 996 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: Harlan can't cheat at the cards (he can only call a cheat) |
| detain | 1009 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no detain short of the arrest of a man who's given up |
| drunk_tank | 1019 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no drunk tank: only Sarge walked to the jail door to sleep it off |
| helped | 1080 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no general help verb (only No Law's carry of Earl, an act) |
| ignored_crime | 1002 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no crime the town expects the deputy to answer, nothing reads his not acting |
| look_away | 1058 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no 'look the other way' verb |
| take_to_jail | 1057 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: an arrested man follows (hands bound) but there's no jail to put him in ('No jail yet') |

## Incidents

| incident | times | the news took it | men who saw it |
|---|---|---|---|
| arrest | 79 | 0 | 55 |
| died | 79 | 0 | 77 |
| fight | 14 | 0 | 36 |
| fire | 80 | 0 | 67 |
| killed | 81 | 81 | 67 |
| shot | 71 | 71 | 45 |
| theft | 87 | 0 | 72 |
| train | 72 | 0 | 48 |

## Encounters: who meets whom (hours together a week, where)

| pair | hours a week | where (most) |
|---|---|---|
| storekeeper + store_wife | 7.1 | in:general_store 4.3, lot:general_store 2.8 |
| fiddler + rancher | 5.4 | hall:saloon 5.4 |
| townsman + landlady | 5.4 | in:hotel 2.8, lot:hotel 2.4, in:general_store 0.2 |
| landlady + miner | 5.3 | in:hotel 5.3 |
| loudmouth + town_drunk | 4.5 | hall:saloon 2.3, lot:saloon 1.9, lot:general_store 0.3 |
| drifter + pianist | 4.0 | hall:saloon_annex 4.0 |
| liveryman + town_drunk | 3.9 | hall:saloon 2.6, lot:livery 1.3, in:livery 0.0 |
| fiddler + miner | 3.8 | hall:saloon 3.8 |
| townsman + store_wife | 3.8 | lot:general_store 1.9, lot:hotel 1.3, in:general_store 0.6 |
| saloon_girl + rancher | 3.7 | hall:saloon 3.7 |
| miner + town_drunk | 3.7 | hall:saloon 3.0, in:hotel 0.7 |
| saloon_girl + fiddler | 3.7 | hall:saloon 3.7 |
| rancher + town_drunk | 3.6 | hall:saloon 3.6 |
| fiddler + town_drunk | 3.6 | hall:saloon 3.6 |
| rancher + miner | 3.5 | hall:saloon 3.5 |
| loudmouth + fiddler | 3.4 | hall:saloon 3.4 |
| loudmouth + miner | 3.4 | hall:saloon 3.4 |
| saloon_girl + miner | 3.3 | hall:saloon 3.3 |
| landlady + drifter | 3.2 | in:hotel 1.9, lot:hotel 1.3 |
| saloon_girl + town_drunk | 3.2 | hall:saloon 2.7, lot:saloon 0.5 |
| loudmouth + rancher | 3.1 | hall:saloon 3.1 |
| loudmouth + saloon_girl | 3.1 | hall:saloon 2.7, lot:saloon 0.2, in:saloon 0.2 |
| barkeep + miner | 2.9 | hall:saloon 2.9 |
| storekeeper + loudmouth | 2.9 | lot:general_store 1.6, hall:saloon 1.3 |
| doctor + landlady | 2.8 | in:hotel 1.7, lot:hotel 1.1 |
| barkeep + saloon_girl | 2.7 | hall:saloon 2.7 |
| barkeep + fiddler | 2.6 | hall:saloon 2.6 |
| loudmouth + townsman | 2.6 | lot:general_store 1.9, lot:livery 0.5, lot:hotel 0.2 |
| barkeep + rancher | 2.5 | hall:saloon 2.5 |
| landlady + store_wife | 2.5 | lot:hotel 2.0, in:general_store 0.5 |
| barkeep + loudmouth | 2.4 | hall:saloon 2.4 |
| loudmouth + liveryman | 2.4 | hall:saloon 1.5, lot:livery 0.9 |
| townsman + drifter | 2.3 | lot:hotel 0.9, in:hotel 0.8, lot:livery 0.6 |
| liveryman + rancher | 2.2 | hall:saloon 2.2 |
| drifter + town_drunk | 2.2 | lot:saloon 1.5, in:hotel 0.7, lot:general_store 0.0 |
| liveryman + fiddler | 2.0 | hall:saloon 2.0 |
| storekeeper + town_drunk | 1.9 | hall:saloon 1.6, lot:general_store 0.3 |
| loudmouth + store_wife | 1.9 | lot:general_store 1.7, lot:hotel 0.2 |
| storekeeper + undertaker | 1.7 | in:general_store 1.2, hall:saloon 0.5 |
| storekeeper + rancher | 1.7 | hall:saloon 1.7 |

**Pairs who never meet** (113 of 171): barkeep + churchman, barkeep + doctor, barkeep + earl, barkeep + landlady, barkeep + pianist, barkeep + smith, barkeep + store_wife, churchman + doctor, churchman + drifter, churchman + earl, churchman + fiddler, churchman + liveryman, churchman + loudmouth, churchman + miner, churchman + pianist, churchman + rancher, churchman + saloon_girl, churchman + smith, churchman + storekeeper, churchman + town_drunk, churchman + townsman, churchman + undertaker, doctor + earl, doctor + fiddler, doctor + liveryman, doctor + pianist, doctor + rancher, doctor + saloon_girl, doctor + smith, doctor + town_drunk, drifter + fiddler, drifter + landlady, drifter + liveryman, drifter + loudmouth, drifter + rancher, drifter + saloon_girl, drifter + smith, drifter + store_wife, drifter + storekeeper, drifter + townsman, drifter + undertaker, earl + fiddler, earl + landlady, earl + liveryman, earl + loudmouth, earl + miner, earl + pianist, earl + rancher, earl + saloon_girl, earl + smith, earl + store_wife, earl + storekeeper, earl + town_drunk, earl + townsman, earl + undertaker, fiddler + landlady, fiddler + liveryman, fiddler + loudmouth, fiddler + pianist, fiddler + saloon_girl, fiddler + smith, fiddler + store_wife, fiddler + storekeeper, fiddler + townsman, landlady + liveryman, landlady + loudmouth, landlady + pianist, landlady + rancher, landlady + saloon_girl, landlady + smith, landlady + storekeeper, landlady + townsman, liveryman + loudmouth, liveryman + pianist, liveryman + saloon_girl, liveryman + smith, liveryman + store_wife, liveryman + storekeeper, liveryman + townsman, loudmouth + pianist, loudmouth + storekeeper, miner + pianist, miner + rancher, miner + saloon_girl, miner + smith, miner + store_wife, miner + storekeeper, miner + townsman, pianist + rancher, pianist + saloon_girl, pianist + smith, pianist + store_wife, pianist + storekeeper, pianist + town_drunk, pianist + townsman, pianist + undertaker, rancher + saloon_girl, rancher + smith, rancher + store_wife, rancher + storekeeper, rancher + townsman, saloon_girl + smith, saloon_girl + store_wife, saloon_girl + storekeeper, saloon_girl + townsman, smith + store_wife, smith + storekeeper, smith + townsman, smith + undertaker, store_wife + storekeeper, store_wife + townsman, town_drunk + townsman, town_drunk + undertaker

## Seating at the card table

Who sits together is decided by each man's day (his block's `at` a card `chair`), not by a seating system: the same men in the same chairs at the same hours (Seating only puts a man in the nearest free chair). Hours a week:

- drifter,earl: 0.0

## Line coverage (docs/scripts/town.json)

876 lines in the script; 802 carry an `on` or an exchange (sayable by the town's systems); 448 of those were said at least once, 354 never.

Never said, by scene: heard 158, drunk 136, street 15, saloon 13, react 9, kett 8, uneasy 4, undertaker 4, day 4, sheriff 2, harlan 1

**Most said (one wording only)**: heard.nothing_from_me.1 911, heard.nothing_from_me.2 911, heard.nothing_from_me.3 911, heard.nothing_from_me.4 911, heard.letter.1 887, heard.letter.2 887, heard.letter.3 887, heard.letter.4 887, heard.letter.5 887, heard.mules_water.1 872, heard.mules_water.2 872, heard.mules_water.3 872, heard.mules_water.4 872, heard.mules_water.5 872, heard.brakeman.1 844

**Said by the wrong person**: none

**Never said** (first 80): bar.alone, bar.deputy, bar.round.thanks, day.heat, day.morning, day.store_last, day.store_open, deputy.against, deputy.for, doctor.morning, drunk.adding_up, drunk.advice, drunk.afraid, drunk.aiming, drunk.bachelor, drunk.bled, drunk.bluff, drunk.brevet2, drunk.brigadier, drunk.britches, drunk.bucket, drunk.carry, drunk.chalk, drunk.chew, drunk.close_ones, drunk.cold, drunk.combed, drunk.company, drunk.cot, drunk.cross, drunk.dirt, drunk.dogs, drunk.door, drunk.door_unlocked, drunk.drawers, drunk.dress, drunk.drink.again2, drunk.drink.again3, drunk.drink.earl, drunk.drummer, drunk.elephant, drunk.evening, drunk.fall_in, drunk.fence, drunk.first_blood, drunk.forty_rounds, drunk.fresh_fish, drunk.glass, drunk.go_home, drunk.graybacks, drunk.guardhouse, drunk.guessed, drunk.heard.wince.woman, drunk.heel_taps, drunk.hill, drunk.hit, drunk.hold_coat, drunk.holster, drunk.hope, drunk.hopeful, drunk.horse, drunk.hot, drunk.hotel, drunk.hundred_men, drunk.jail2, drunk.ladies, drunk.lane, drunk.lead2, drunk.lie_down, drunk.loaded, drunk.lucky, drunk.lying_down, drunk.meal_sack, drunk.morning, drunk.mother, drunk.mule, drunk.my_smell, drunk.necessary, drunk.necessary_brave, drunk.nod3
