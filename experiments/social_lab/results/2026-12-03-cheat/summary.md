# The social lab: summary

20 seeds, 1000 days each (20000 town days); 1910 s of lab time. The game's minds on tokens, no scene (README.md).

## Rule failures (worst first)

| rule | failures | per 100 town days | first seen |
|---|---|---|---|
| heard_twice | 3558 | 17.8 | seed 1 day 2 23.25: harlan heard chat.preacher twice today (now from rancher at hall:saloon, first from townsman at 16.25) |
| sensed_unseen | 152 | 0.8 | seed 1 day 56 0.25: barkeep saw record 50 (rough of barkeep by harlan) but the world had him unable to: at in:jail |
| slot_blank | 40 | 0.2 | seed 1 day 9 17.0: smith said news.night with a slot filled with nothing: "The  was sat right there when Cody shot Earl. Never lifted a hand. That's what the sarge says, anyhow." |

**heard_twice**
- seed 1, day 2, 23.25: harlan heard chat.preacher twice today (now from rancher at hall:saloon, first from townsman at 16.25)
- seed 1, day 2, 0.0: loudmouth heard chat.woman twice today (now from saloon_girl at hall:saloon, first from store_wife at 17.00)
- seed 1, day 2, 0.0: harlan heard chat.woman twice today (now from saloon_girl at hall:saloon, first from store_wife at 17.00)
- seed 1, day 2, 1.25: barkeep heard chat.reply.later twice today (now from drifter at hall:saloon, first from pianist at 19.25)

**slot_blank**
- seed 1, day 9, 17.0: smith said news.night with a slot filled with nothing: "The  was sat right there when Cody shot Earl. Never lifted a hand. That's what the sarge says, anyhow."
- seed 11, day 9, 20.0: liveryman said news.night with a slot filled with nothing: "The  went for Cody bare-handed, right here. Cody near shot him for it. I had it from the townsman."
- seed 11, day 37, 0.0: saloon_girl said news.fight with a slot filled with nothing: "The  and the livery man had it out, by the street. The loudmouth told me."
- seed 11, day 70, 22.0: saloon_girl said news.bar with a slot filled with nothing: "Sarge had a go at the  again, by the street. I had it from the sarge."

**sensed_unseen**
- seed 1, day 56, 0.25: barkeep saw record 50 (rough of barkeep by harlan) but the world had him unable to: at in:jail
- seed 1, day 126, 11.25: barkeep saw record 109 (rough of barkeep by harlan) but the world had him unable to: at in:jail
- seed 1, day 165, 19.0: pianist saw record 31 (shooting of barkeep by harlan) but the world had him unable to: at hall:saloon
- seed 10, day 47, 18.0: townsman saw record 34 (rough of townsman by harlan) but the world had him unable to: at in:jail

## Oddities

- retold: 11214
- indoors_deaf: 1978
- natural_death_killing: 24

## Script errors in the game's code during the runs

None.

## The missions table

- acts played (all seeds): no_law_night 20, the_sheriff 20, no_law_day 19, funeral 17, no_justice_cabin 17, no_justice_camp 17, no_justice_hideout 17
- an act no act's facts can start: none
- day kinds: ordinary 15655, sunday 2840, payday 1420, uneasy 85

## Harlan's verbs: does each get an answer?

| verb | tried | done | answered (line, news or regard) | a line | news | regard | nobody there | the game has it |
|---|---|---|---|---|---|---|---|---|
| bought_round | 1033 | 828 | 828 | 75 | 828 | 197 | 205 | yes |
| shoot_air | 1039 | 815 | 815 | 125 | 815 | 58 | 224 | yes |
| drank | 1001 | 810 | 810 | 0 | 810 | 182 | 191 | yes |
| shoot_kill | 1062 | 189 | 189 | 66 | 189 | 189 | 873 | yes |
| shove | 1008 | 177 | 177 | 176 | 177 | 177 | 831 | yes |
| kick | 970 | 176 | 176 | 173 | 176 | 176 | 794 | yes |
| arrest | 1053 | 174 | 174 | 81 | 174 | 174 | 879 | yes |
| aim_at | 980 | 171 | 171 | 32 | 0 | 171 | 809 | yes |
| shoot_wound | 1012 | 162 | 162 | 68 | 162 | 162 | 850 | yes |
| take_to_jail | 949 | 161 | 161 | 69 | 161 | 161 | 788 | yes |
| draw | 1030 | 158 | 158 | 25 | 0 | 158 | 872 | yes |
| called_cheat_false | 1046 | 140 | 140 | 0 | 140 | 140 | 906 | yes |
| shake | 939 | 138 | 138 | 126 | 79 | 138 | 801 | yes |
| bluff_called | 1080 | 132 | 132 | 0 | 132 | 132 | 948 | yes |
| won_pot | 999 | 131 | 131 | 0 | 131 | 131 | 868 | yes |
| called_cheat_true | 945 | 128 | 128 | 0 | 128 | 128 | 817 | yes |
| stood_sarge | 1022 | 128 | 128 | 121 | 127 | 128 | 894 | yes |
| let_go | 971 | 117 | 117 | 1 | 117 | 6 | 854 | yes |
| jail_sarge | 1055 | 111 | 111 | 111 | 111 | 111 | 944 | yes |
| nod | 992 | 106 | 106 | 95 | 71 | 106 | 886 | yes |
| let_go_sarge | 1025 | 105 | 105 | 99 | 69 | 105 | 920 | yes |
| drunk_tank | 1001 | 83 | 83 | 83 | 83 | 83 | 918 | yes |
| cheated_at_cards | 1030 | 47 | 47 | 0 | 47 | 47 | 983 | yes |
| look_away | 1016 | 26 | 26 | 24 | 26 | 26 | 990 | yes |
| ignored_crime | 970 | 24 | 24 | 24 | 24 | 24 | 946 | yes |
| detain | 995 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no detain short of the arrest of a man who's given up |
| helped | 1015 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no general help verb (only No Law's carry of Earl, an act) |

## Incidents

| incident | times | the news took it | men who saw it |
|---|---|---|---|
| arrest | 67 | 0 | 87 |
| died | 75 | 0 | 93 |
| fight | 24 | 24 | 51 |
| fire | 73 | 0 | 94 |
| killed | 96 | 96 | 84 |
| shot | 79 | 79 | 67 |
| theft | 57 | 0 | 81 |
| train | 83 | 0 | 101 |

## Encounters: who meets whom (hours together a week, where)

| pair | hours a week | where (most) |
|---|---|---|
| storekeeper + store_wife | 7.2 | in:general_store 3.7, lot:general_store 2.6, in:jail 0.9 |
| rancher + miner | 6.0 | hall:saloon 4.1, in:jail 1.9 |
| landlady + miner | 5.9 | in:hotel 5.8, in:jail 0.1 |
| saloon_girl + miner | 5.5 | hall:saloon 4.4, in:jail 1.1 |
| landlady + townsman | 5.1 | in:hotel 2.4, lot:hotel 2.1, in:jail 0.4 |
| drifter + miner | 5.0 | hall:saloon 3.2, in:hotel 1.8 |
| barkeep + miner | 4.7 | hall:saloon 4.1, in:jail 0.5 |
| barkeep + saloon_girl | 4.4 | hall:saloon 3.1, in:jail 1.2 |
| pianist + rancher | 4.3 | hall:saloon 3.2, in:jail 1.1 |
| barkeep + loudmouth | 4.3 | hall:saloon 2.5, in:jail 1.8 |
| pianist + miner | 4.1 | hall:saloon 4.1 |
| miner + town_drunk | 4.0 | hall:saloon 3.2, in:hotel 0.8 |
| pianist + fiddler | 4.0 | hall:saloon 3.2, in:jail 0.8 |
| loudmouth + saloon_girl | 4.0 | hall:saloon 2.6, in:jail 0.8, lot:saloon 0.3 |
| fiddler + miner | 3.9 | hall:saloon 3.7, in:jail 0.3 |
| barkeep + drifter | 3.9 | hall:saloon 2.8, in:jail 1.1 |
| saloon_girl + rancher | 3.9 | hall:saloon 3.3, in:jail 0.6 |
| loudmouth + miner | 3.9 | hall:saloon 3.2, in:jail 0.7 |
| saloon_girl + pianist | 3.8 | hall:saloon 3.8 |
| loudmouth + drifter | 3.8 | hall:saloon 1.9, in:jail 1.0, lot:saloon 0.5 |
| fiddler + rancher | 3.8 | hall:saloon 2.9, in:jail 0.9 |
| saloon_girl + drifter | 3.7 | hall:saloon 2.7, in:jail 0.8, lot:saloon 0.2 |
| pianist + drifter | 3.7 | hall:saloon 2.7, in:jail 1.0 |
| saloon_girl + town_drunk | 3.7 | hall:saloon 3.1, lot:saloon 0.5 |
| loudmouth + pianist | 3.6 | hall:saloon 2.5, in:jail 1.1 |
| loudmouth + town_drunk | 3.6 | hall:saloon 1.9, lot:saloon 1.5, lot:general_store 0.2 |
| loudmouth + townsman | 3.5 | lot:general_store 1.6, in:jail 1.3, lot:livery 0.4 |
| drifter + town_drunk | 3.4 | hall:saloon 2.0, lot:saloon 0.9, in:hotel 0.5 |
| liveryman + town_drunk | 3.3 | hall:saloon 2.2, lot:livery 1.1, in:livery 0.0 |
| rancher + town_drunk | 3.2 | hall:saloon 3.2 |
| storekeeper + loudmouth | 3.1 | lot:general_store 1.4, hall:saloon 1.1, in:jail 0.5 |
| barkeep + pianist | 3.1 | hall:saloon 2.6, in:jail 0.5 |
| storekeeper + townsman | 3.0 | lot:general_store 1.5, in:jail 1.3, in:general_store 0.2 |
| pianist + town_drunk | 3.0 | hall:saloon 3.0 |
| liveryman + miner | 3.0 | hall:saloon 1.9, in:jail 1.2 |
| liveryman + drifter | 3.0 | hall:saloon 1.3, lot:livery 1.1, in:livery 0.6 |
| saloon_girl + fiddler | 2.9 | hall:saloon 2.9 |
| doctor + landlady | 2.8 | in:hotel 1.7, lot:hotel 1.1, in:jail 0.1 |
| store_wife + townsman | 2.8 | lot:general_store 1.2, lot:hotel 0.9, in:general_store 0.4 |
| loudmouth + rancher | 2.8 | hall:saloon 2.3, in:jail 0.5 |

**Pairs who never meet** (75 of 171): barkeep + doctor, barkeep + store_wife, churchman + doctor, churchman + earl, churchman + fiddler, churchman + loudmouth, churchman + pianist, churchman + saloon_girl, churchman + storekeeper, churchman + town_drunk, churchman + undertaker, doctor + earl, doctor + fiddler, doctor + pianist, doctor + town_drunk, drifter + fiddler, drifter + landlady, drifter + liveryman, drifter + loudmouth, drifter + pianist, drifter + saloon_girl, drifter + smith, drifter + store_wife, drifter + storekeeper, earl + fiddler, earl + landlady, earl + liveryman, earl + loudmouth, earl + miner, earl + pianist, earl + rancher, earl + saloon_girl, earl + smith, earl + store_wife, earl + storekeeper, earl + townsman, earl + undertaker, fiddler + landlady, fiddler + liveryman, fiddler + loudmouth, fiddler + pianist, fiddler + saloon_girl, fiddler + smith, fiddler + store_wife, fiddler + storekeeper, fiddler + townsman, landlady + liveryman, landlady + loudmouth, landlady + saloon_girl, landlady + smith, landlady + storekeeper, liveryman + loudmouth, liveryman + saloon_girl, liveryman + smith, liveryman + storekeeper, loudmouth + storekeeper, miner + pianist, miner + rancher, miner + saloon_girl, miner + smith, miner + store_wife, miner + storekeeper, pianist + saloon_girl, pianist + smith, pianist + storekeeper, rancher + saloon_girl, rancher + smith, rancher + store_wife, rancher + storekeeper, saloon_girl + storekeeper, smith + storekeeper, smith + undertaker, store_wife + storekeeper, town_drunk + townsman, town_drunk + undertaker

## Seating at the card table

Who sits together is decided by each man's day (his block's `at` a card `chair`), not by a seating system: the same men in the same chairs at the same hours (Seating only puts a man in the nearest free chair). Hours a week:

- drifter,loudmouth,miner: 1.6
- drifter,miner: 1.4
- loudmouth,miner: 0.7
- drifter,loudmouth: 0.3
- drifter,earl: 0.0

## Line coverage (docs/scripts/town.json)

907 lines in the script; 813 carry an `on` or an exchange (sayable by the town's systems); 451 of those were said at least once, 362 never.

Never said, by scene: heard 160, drunk 135, street 17, react 14, saloon 13, kett 8, uneasy 4, undertaker 4, day 4, harlan 2, sheriff 1

**Most said (one wording only)**: heard.nothing_from_me.1 928, heard.nothing_from_me.2 928, heard.nothing_from_me.3 928, heard.nothing_from_me.4 928, heard.sticking_c.1 837, heard.sticking_c.2 837, heard.sticking_c.3 837, heard.sticking_c.4 837, heard.in_g.1 835, heard.in_g.2 835, heard.in_g.3 835, heard.steinway.1 812, heard.steinway.2 812, heard.steinway.3 812, heard.steinway.4 812

**Said by the wrong person**: none

**Never said** (first 80): bar.alone, bar.deputy, bar.round.thanks, day.heat, day.morning, day.shut, day.store_open, deputy.against, doctor.morning, drunk.adding_up, drunk.advice, drunk.afraid, drunk.aiming, drunk.bachelor, drunk.bled, drunk.bluff, drunk.brevet2, drunk.brigadier, drunk.britches, drunk.bucket, drunk.carry, drunk.chalk, drunk.chew, drunk.close_ones, drunk.cold, drunk.combed, drunk.company, drunk.cot, drunk.cross, drunk.dirt, drunk.dogs, drunk.door, drunk.door_unlocked, drunk.drawers, drunk.dress, drunk.drink.again2, drunk.drink.again3, drunk.drink.earl, drunk.drummer, drunk.elephant, drunk.evening, drunk.fall_in, drunk.fence, drunk.first_blood, drunk.forty_rounds, drunk.fresh_fish, drunk.glass, drunk.go_home, drunk.graybacks, drunk.guardhouse, drunk.guessed, drunk.heard.laugh.woman, drunk.heel_taps, drunk.hill, drunk.hit, drunk.hold_coat, drunk.holster, drunk.hope, drunk.hopeful, drunk.horse, drunk.hot, drunk.hotel, drunk.hundred_men, drunk.jail2, drunk.ladies, drunk.lane, drunk.lie_down, drunk.loaded, drunk.lucky, drunk.lying_down, drunk.meal_sack, drunk.morning, drunk.mother, drunk.mule, drunk.my_smell, drunk.necessary, drunk.necessary_brave, drunk.nod2, drunk.nod3, drunk.noon
