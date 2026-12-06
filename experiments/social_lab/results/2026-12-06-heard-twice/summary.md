# The social lab: summary

20 seeds, 1000 days each (20000 town days); 2341 s of lab time. The game's minds on tokens, no scene (README.md).

## Rule failures (worst first)

| rule | failures | per 100 town days | first seen |
|---|---|---|---|
| sensed_unseen | 165 | 0.8 | seed 1 day 152 10.5: smith saw record 123 (rough of smith by harlan) but the world had him unable to: at in:jail |
| verb_unanswered | 124 | 0.6 | seed 1 day 281 23.25: carried_earl with 4 men by (miner, rancher, drifter, pianist): no line, no news, no regard moved |
| regard_wrong_way | 5 | 0.0 | seed 13 day 86 11.25: barkeep's fear went -0.002 after shoot_kill (its dial +0.300) |

**sensed_unseen**
- seed 1, day 152, 10.5: smith saw record 123 (rough of smith by harlan) but the world had him unable to: at in:jail
- seed 1, day 158, 14.75: undertaker saw record 132 (rough of undertaker by harlan) but the world had him unable to: at in:jail
- seed 1, day 187, 0.5: landlady saw record 151 (rough of landlady by harlan) but the world had him unable to: at in:jail
- seed 1, day 263, 7.75: pianist saw record 206 (rough of pianist by harlan) but the world had him unable to: at in:jail

**verb_unanswered**
- seed 1, day 281, 23.25: carried_earl with 4 men by (miner, rancher, drifter, pianist): no line, no news, no regard moved
- seed 1, day 335, 0.25: carried_earl with 4 men by (miner, rancher, drifter, pianist): no line, no news, no regard moved
- seed 1, day 347, 20.25: carried_earl with 2 men by (rancher, pianist): no line, no news, no regard moved
- seed 1, day 358, 0.75: carried_earl with 1 men by (rancher): no line, no news, no regard moved

**regard_wrong_way**
- seed 13, day 86, 11.25: barkeep's fear went -0.002 after shoot_kill (its dial +0.300)
- seed 18, day 41, 13.25: loudmouth's trust went +0.014 after shoot_kill (its dial -0.300)
- seed 4, day 59, 13.5: drifter's trust went +0.120 after shoot_kill (its dial -0.300)
- seed 7, day 27, 23.25: pianist's fear went -0.070 after shoot_kill (its dial +0.300)

## Oddities

- retold: 11071
- indoors_deaf: 2555
- natural_death_killing: 24

## Script errors in the game's code during the runs

None.

## The missions table

- acts played (all seeds): no_law_night 20, the_sheriff 20, no_law_day 18, funeral 15, no_justice_cabin 15, no_justice_camp 15, no_justice_hideout 15
- an act no act's facts can start: none
- day kinds: ordinary 15651, sunday 2840, payday 1420, uneasy 89

## Harlan's verbs: does each get an answer?

| verb | tried | done | answered (line, news or regard) | a line | news | regard | nobody there | the game has it |
|---|---|---|---|---|---|---|---|---|
| shot_the_wall | 786 | 628 | 628 | 11 | 628 | 136 | 158 | yes |
| shoot_air | 782 | 622 | 622 | 131 | 622 | 44 | 160 | yes |
| drank | 771 | 610 | 610 | 0 | 610 | 190 | 161 | yes |
| bought_round | 743 | 595 | 595 | 45 | 595 | 184 | 148 | yes |
| carried_earl | 739 | 595 | 59 | 0 | 0 | 59 | 144 | yes |
| shove | 804 | 206 | 206 | 204 | 206 | 206 | 598 | yes |
| shoot_wound | 732 | 179 | 179 | 81 | 179 | 179 | 553 | yes |
| shoot_kill | 750 | 174 | 174 | 65 | 174 | 174 | 576 | yes |
| take_to_jail | 747 | 170 | 170 | 73 | 170 | 170 | 577 | yes |
| draw | 760 | 166 | 166 | 29 | 0 | 166 | 594 | yes |
| kick | 787 | 166 | 166 | 164 | 166 | 166 | 621 | yes |
| bluff_called | 785 | 165 | 165 | 0 | 165 | 165 | 620 | yes |
| aim_at | 793 | 163 | 163 | 33 | 0 | 163 | 630 | yes |
| stared | 781 | 153 | 153 | 153 | 0 | 153 | 628 | yes |
| arrest | 734 | 149 | 149 | 76 | 149 | 149 | 585 | yes |
| called_cheat_true | 731 | 145 | 145 | 0 | 145 | 145 | 586 | yes |
| won_pot | 765 | 141 | 141 | 0 | 141 | 141 | 624 | yes |
| let_go | 788 | 136 | 136 | 5 | 136 | 9 | 652 | yes |
| called_cheat_false | 745 | 130 | 130 | 0 | 130 | 130 | 615 | yes |
| knocked_chair | 746 | 129 | 129 | 129 | 0 | 129 | 617 | yes |
| drunk_tank | 786 | 109 | 109 | 109 | 109 | 109 | 677 | yes |
| took_bar_spot | 757 | 103 | 103 | 103 | 0 | 103 | 654 | yes |
| nod | 749 | 100 | 100 | 90 | 56 | 100 | 649 | yes |
| stood_sarge | 785 | 89 | 89 | 81 | 87 | 89 | 696 | yes |
| broke_furniture | 764 | 73 | 73 | 73 | 73 | 73 | 691 | yes |
| sat_empty_chair | 797 | 73 | 73 | 73 | 73 | 73 | 724 | yes |
| let_go_sarge | 780 | 72 | 72 | 61 | 42 | 72 | 708 | yes |
| tracked_mud | 763 | 71 | 71 | 71 | 71 | 71 | 692 | yes |
| shake | 756 | 68 | 68 | 60 | 33 | 68 | 688 | yes |
| jail_sarge | 801 | 64 | 64 | 64 | 64 | 64 | 737 | yes |
| cheated_at_cards | 801 | 39 | 39 | 0 | 39 | 39 | 762 | yes |
| look_away | 773 | 33 | 33 | 29 | 33 | 33 | 740 | yes |
| ignored_crime | 728 | 17 | 17 | 15 | 17 | 17 | 711 | yes |
| sat_earls_chair | 800 | 2 | 2 | 2 | 2 | 2 | 798 | yes |
| detain | 765 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no detain short of the arrest of a man who's given up |
| helped | 768 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no general help verb (only No Law's carry of Earl, an act) |

## Incidents

| incident | times | the news took it | men who saw it |
|---|---|---|---|
| arrest | 83 | 0 | 74 |
| died | 92 | 0 | 97 |
| fight | 28 | 28 | 67 |
| fire | 103 | 0 | 106 |
| killed | 94 | 94 | 114 |
| shot | 93 | 93 | 87 |
| theft | 95 | 0 | 107 |
| train | 110 | 0 | 111 |

## Encounters: who meets whom (hours together a week, where)

| pair | hours a week | where (most) |
|---|---|---|
| drifter + miner | 8.8 | hall:saloon 5.3, in:hotel 3.0, in:jail 0.5 |
| storekeeper + store_wife | 8.3 | in:general_store 4.2, lot:general_store 2.9, in:jail 1.2 |
| landlady + miner | 7.2 | in:hotel 6.8, in:jail 0.4 |
| landlady + townsman | 6.4 | in:hotel 3.1, lot:hotel 2.7, in:jail 0.5 |
| barkeep + drifter | 6.4 | hall:saloon 4.8, in:jail 1.6 |
| pianist + drifter | 6.2 | hall:saloon 5.5, in:jail 0.7 |
| saloon_girl + rancher | 5.9 | hall:saloon 4.8, in:jail 1.0 |
| barkeep + miner | 5.8 | hall:saloon 5.5, in:jail 0.3 |
| pianist + miner | 5.7 | hall:saloon 5.7 |
| pianist + rancher | 5.6 | hall:saloon 5.6, in:jail 0.0 |
| loudmouth + drifter | 5.1 | hall:saloon 3.0, in:jail 0.9, lot:saloon 0.7 |
| pianist + fiddler | 5.0 | hall:saloon 4.6, in:jail 0.4 |
| store_wife + townsman | 5.0 | lot:general_store 1.9, lot:hotel 1.5, in:jail 0.9 |
| barkeep + loudmouth | 4.9 | hall:saloon 3.8, in:jail 1.1 |
| fiddler + rancher | 4.9 | hall:saloon 4.1, in:jail 0.8 |
| saloon_girl + pianist | 4.9 | hall:saloon 4.9 |
| drifter + rancher | 4.9 | hall:saloon 4.8, in:jail 0.0 |
| barkeep + pianist | 4.8 | hall:saloon 4.1, in:jail 0.7 |
| rancher + miner | 4.8 | hall:saloon 4.7, in:jail 0.0 |
| saloon_girl + drifter | 4.7 | hall:saloon 4.3, lot:saloon 0.3, in:jail 0.1 |
| saloon_girl + fiddler | 4.6 | hall:saloon 3.8, in:jail 0.8 |
| liveryman + drifter | 4.5 | hall:saloon 2.0, lot:livery 1.5, in:livery 0.8 |
| drifter + town_drunk | 4.5 | hall:saloon 2.7, lot:saloon 1.2, in:hotel 0.7 |
| barkeep + rancher | 4.4 | hall:saloon 3.8, in:jail 0.7 |
| saloon_girl + miner | 4.2 | hall:saloon 4.2 |
| landlady + drifter | 4.2 | in:hotel 2.5, lot:hotel 1.6, in:jail 0.1 |
| loudmouth + miner | 4.1 | hall:saloon 3.6, in:jail 0.5 |
| loudmouth + town_drunk | 4.1 | hall:saloon 2.2, lot:saloon 1.8, lot:general_store 0.2 |
| barkeep + saloon_girl | 3.9 | hall:saloon 3.9 |
| storekeeper + townsman | 3.9 | lot:general_store 2.1, in:jail 1.5, in:general_store 0.3 |
| fiddler + miner | 3.8 | hall:saloon 3.8 |
| loudmouth + pianist | 3.7 | hall:saloon 3.6, in:jail 0.1 |
| doctor + landlady | 3.7 | in:hotel 1.8, lot:hotel 1.4, in:jail 0.5 |
| storekeeper + loudmouth | 3.7 | lot:general_store 1.8, hall:saloon 1.4, in:jail 0.5 |
| fiddler + drifter | 3.7 | hall:saloon 3.6, in:jail 0.1 |
| loudmouth + townsman | 3.6 | lot:general_store 2.2, lot:livery 0.6, in:jail 0.5 |
| town_drunk + rancher | 3.5 | hall:saloon 3.5 |
| loudmouth + fiddler | 3.5 | hall:saloon 3.0, in:jail 0.5 |
| barkeep + fiddler | 3.5 | hall:saloon 3.5 |
| loudmouth + saloon_girl | 3.5 | hall:saloon 2.9, in:saloon 0.3, lot:saloon 0.2 |

**Pairs who never meet** (76 of 171): barkeep + churchman, churchman + doctor, churchman + drifter, churchman + earl, churchman + liveryman, churchman + loudmouth, churchman + miner, churchman + pianist, churchman + saloon_girl, churchman + smith, churchman + storekeeper, churchman + town_drunk, doctor + earl, doctor + pianist, doctor + smith, doctor + storekeeper, doctor + town_drunk, drifter + fiddler, drifter + landlady, drifter + liveryman, drifter + loudmouth, drifter + pianist, drifter + saloon_girl, drifter + smith, drifter + store_wife, drifter + storekeeper, earl + fiddler, earl + landlady, earl + liveryman, earl + loudmouth, earl + pianist, earl + saloon_girl, earl + smith, earl + store_wife, earl + storekeeper, earl + townsman, fiddler + landlady, fiddler + liveryman, fiddler + loudmouth, fiddler + pianist, fiddler + saloon_girl, fiddler + smith, fiddler + store_wife, fiddler + storekeeper, landlady + liveryman, landlady + loudmouth, landlady + pianist, landlady + saloon_girl, landlady + smith, landlady + storekeeper, liveryman + loudmouth, liveryman + saloon_girl, liveryman + smith, liveryman + store_wife, liveryman + storekeeper, loudmouth + storekeeper, miner + pianist, miner + rancher, miner + saloon_girl, miner + smith, miner + store_wife, miner + storekeeper, miner + town_drunk, pianist + saloon_girl, pianist + smith, pianist + store_wife, pianist + storekeeper, rancher + saloon_girl, rancher + smith, rancher + store_wife, rancher + storekeeper, rancher + town_drunk, saloon_girl + storekeeper, smith + store_wife, smith + storekeeper, store_wife + storekeeper

## Seating at the card table

Who sits together is decided by each man's day (his block's `at` a card `chair`), not by a seating system: the same men in the same chairs at the same hours (Seating only puts a man in the nearest free chair). Hours a week:

- drifter,miner: 2.8
- drifter,loudmouth,miner: 2.2
- drifter,loudmouth: 0.7
- loudmouth,miner: 0.5
- drifter,earl: 0.0

## Line coverage (docs/scripts/town.json)

948 lines in the script; 813 carry an `on` or an exchange (sayable by the town's systems); 467 of those were said at least once, 346 never.

Never said, by scene: heard 160, drunk 133, react 14, saloon 13, street 8, kett 6, uneasy 4, undertaker 4, day 3, harlan 1

**Most said (one wording only)**: heard.nothing_from_me.1 1435, heard.nothing_from_me.2 1435, heard.nothing_from_me.3 1435, heard.nothing_from_me.4 1435, heard.sticking_c.1 1223, heard.sticking_c.2 1223, heard.sticking_c.3 1223, heard.sticking_c.4 1223, heard.in_g.1 1196, heard.in_g.2 1196, heard.in_g.3 1196, heard.steinway.1 1170, heard.steinway.2 1170, heard.steinway.3 1170, heard.steinway.4 1170

**Said by the wrong person**: none

**Never said** (first 80): bar.alone, bar.deputy, bar.round.thanks, day.morning, day.store_last, day.store_open, drunk.adding_up, drunk.advice, drunk.afraid, drunk.aiming, drunk.bachelor, drunk.bled, drunk.bluff, drunk.brevet2, drunk.brigadier, drunk.britches, drunk.bucket, drunk.carry, drunk.chalk, drunk.chew, drunk.close_ones, drunk.cold, drunk.combed, drunk.company, drunk.cot, drunk.cross, drunk.dirt, drunk.dogs, drunk.door, drunk.door_unlocked, drunk.drawers, drunk.dress, drunk.drink.again3, drunk.drink.earl, drunk.drummer, drunk.elephant, drunk.evening, drunk.fall_in, drunk.fence, drunk.first_blood, drunk.forgive, drunk.forty_rounds, drunk.fresh_fish, drunk.glass, drunk.go_home, drunk.graybacks, drunk.guardhouse, drunk.guessed, drunk.heel_taps, drunk.hill, drunk.hit, drunk.hold_coat, drunk.holster, drunk.hope, drunk.hopeful, drunk.horse, drunk.hot, drunk.hotel, drunk.hundred_men, drunk.jail2, drunk.ladies, drunk.lane, drunk.lie_down, drunk.loaded, drunk.lucky, drunk.lying_down, drunk.meal_sack, drunk.morning, drunk.mother, drunk.mule, drunk.my_smell, drunk.necessary, drunk.necessary_brave, drunk.nod3, drunk.noon, drunk.odds, drunk.own_side, drunk.peach, drunk.pension, drunk.peoria
