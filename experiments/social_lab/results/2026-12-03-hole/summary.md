# The social lab: summary

4 seeds, 1000 days each (4000 town days); 543 s of lab time. The game's minds on tokens, no scene (README.md).

## Rule failures (worst first)

| rule | failures | per 100 town days | first seen |
|---|---|---|---|
| heard_twice | 698 | 17.4 | seed 1 day 5 22.75: harlan heard chat.reply.woman twice today (now from saloon_girl at hall:saloon, first from store_wife at 13.00) |
| sensed_unseen | 42 | 1.1 | seed 1 day 28 15.75: barkeep saw record 22 (rough of barkeep by harlan) but the world had him unable to: at in:jail |
| slot_blank | 5 | 0.1 | seed 1 day 52 1.0: saloon_girl said news.bar with a slot filled with nothing: "Sarge had a go at the  again, right here. The loudmouth told me." |

**heard_twice**
- seed 1, day 5, 22.75: harlan heard chat.reply.woman twice today (now from saloon_girl at hall:saloon, first from store_wife at 13.00)
- seed 1, day 5, 1.25: harlan heard chat.preacher twice today (now from miner at hall:saloon, first from storekeeper at 17.50)
- seed 1, day 5, 1.25: harlan heard chat.reply.could twice today (now from pianist at hall:saloon, first from drifter at 8.00)
- seed 1, day 6, 1.0: harlan heard chat.preacher twice today (now from miner at hall:saloon, first from townsman at 16.25)

**sensed_unseen**
- seed 1, day 28, 15.75: barkeep saw record 22 (rough of barkeep by harlan) but the world had him unable to: at in:jail
- seed 1, day 77, 15.0: drifter saw record 65 (rough of landlady by drifter) but the world had him unable to: at lot:hotel
- seed 1, day 77, 15.0: landlady saw record 65 (rough of landlady by drifter) but the world had him unable to: at lot:hotel
- seed 1, day 77, 15.0: doctor saw record 65 (rough of landlady by drifter) but the world had him unable to: at lot:hotel

**slot_blank**
- seed 1, day 52, 1.0: saloon_girl said news.bar with a slot filled with nothing: "Sarge had a go at the  again, right here. The loudmouth told me."
- seed 3, day 6, 19.5: liveryman said news.bar with a slot filled with nothing: "The old soldier was on at the  again, by the street. The whole walk heard it. The loudmouth told me."
- seed 3, day 47, 21.0: liveryman said news.bar with a slot filled with nothing: "The  bought the old soldier a whiskey, right here. Never preached at him, neither. The rancher told me."
- seed 4, day 1, 20.5: earl said news.bar with a slot filled with nothing: "Sarge had a go at the  again, by the street. That's what the piano player says, anyhow."

## Oddities

- retold: 2579
- indoors_deaf: 557
- natural_death_killing: 3

## Script errors in the game's code during the runs

None.

## The missions table

- acts played (all seeds): no_law_day 4, no_law_night 4, the_sheriff 4, funeral 3, no_justice_cabin 3, no_justice_camp 3, no_justice_hideout 3
- an act no act's facts can start: none
- day kinds: ordinary 3130, sunday 568, payday 284, uneasy 18

## Harlan's verbs: does each get an answer?

| verb | tried | done | answered (line, news or regard) | a line | news | regard | nobody there | the game has it |
|---|---|---|---|---|---|---|---|---|
| drank | 225 | 182 | 182 | 0 | 182 | 62 | 43 | yes |
| bought_round | 205 | 162 | 162 | 12 | 162 | 37 | 43 | yes |
| shoot_air | 180 | 146 | 146 | 27 | 146 | 7 | 34 | yes |
| shot_the_wall | 178 | 134 | 134 | 2 | 134 | 26 | 44 | yes |
| take_to_jail | 186 | 45 | 45 | 18 | 45 | 45 | 141 | yes |
| aim_at | 174 | 42 | 42 | 4 | 0 | 42 | 132 | yes |
| kick | 209 | 40 | 40 | 39 | 40 | 40 | 169 | yes |
| shoot_wound | 204 | 40 | 40 | 12 | 40 | 40 | 164 | yes |
| shoot_kill | 171 | 35 | 35 | 11 | 35 | 35 | 136 | yes |
| shove | 207 | 34 | 34 | 34 | 34 | 34 | 173 | yes |
| let_go | 206 | 33 | 33 | 2 | 33 | 6 | 173 | yes |
| draw | 189 | 32 | 32 | 6 | 0 | 32 | 157 | yes |
| won_pot | 213 | 32 | 32 | 0 | 32 | 32 | 181 | yes |
| nod | 207 | 31 | 31 | 30 | 22 | 31 | 176 | yes |
| bluff_called | 188 | 28 | 28 | 0 | 28 | 28 | 160 | yes |
| let_go_sarge | 182 | 28 | 28 | 28 | 16 | 28 | 154 | yes |
| stood_sarge | 207 | 27 | 27 | 27 | 27 | 27 | 180 | yes |
| shake | 196 | 24 | 24 | 24 | 15 | 24 | 172 | yes |
| arrest | 172 | 23 | 23 | 11 | 23 | 23 | 149 | yes |
| called_cheat_false | 199 | 22 | 22 | 0 | 22 | 22 | 177 | yes |
| called_cheat_true | 196 | 17 | 17 | 0 | 17 | 17 | 179 | yes |
| drunk_tank | 188 | 15 | 15 | 15 | 15 | 15 | 173 | yes |
| jail_sarge | 200 | 13 | 13 | 13 | 13 | 13 | 187 | yes |
| cheated_at_cards | 191 | 10 | 10 | 0 | 10 | 10 | 181 | yes |
| look_away | 203 | 9 | 9 | 8 | 9 | 8 | 194 | yes |
| ignored_crime | 195 | 6 | 6 | 5 | 6 | 6 | 189 | yes |
| detain | 174 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no detain short of the arrest of a man who's given up |
| helped | 197 | 0 | 0 | 0 | 0 | 0 | 0 | MISSING: no general help verb (only No Law's carry of Earl, an act) |

## Incidents

| incident | times | the news took it | men who saw it |
|---|---|---|---|
| arrest | 17 | 0 | 12 |
| died | 16 | 0 | 17 |
| fight | 14 | 14 | 27 |
| fire | 19 | 0 | 26 |
| killed | 21 | 21 | 13 |
| shot | 24 | 24 | 32 |
| theft | 19 | 0 | 9 |
| train | 16 | 0 | 21 |

## Encounters: who meets whom (hours together a week, where)

| pair | hours a week | where (most) |
|---|---|---|
| storekeeper + store_wife | 14.3 | in:general_store 6.6, lot:general_store 5.1, in:jail 2.6 |
| landlady + miner | 7.0 | in:hotel 7.0 |
| drifter + miner | 6.7 | hall:saloon 4.0, in:hotel 2.4, in:jail 0.3 |
| loudmouth + rancher | 6.6 | in:jail 4.4, hall:saloon 2.2 |
| fiddler + miner | 6.2 | hall:saloon 5.3, in:jail 0.9 |
| landlady + townsman | 6.1 | in:hotel 3.1, lot:hotel 2.7, in:general_store 0.3 |
| rancher + miner | 5.9 | hall:saloon 3.6, in:jail 2.3 |
| storekeeper + fiddler | 5.9 | in:jail 3.9, hall:saloon 2.0 |
| barkeep + fiddler | 5.7 | in:jail 2.9, hall:saloon 2.8 |
| loudmouth + miner | 5.6 | hall:saloon 3.4, in:jail 2.3 |
| storekeeper + undertaker | 4.9 | in:jail 3.4, in:general_store 1.1, hall:saloon 0.4 |
| miner + town_drunk | 4.7 | hall:saloon 3.8, in:hotel 0.9 |
| loudmouth + drifter | 4.4 | hall:saloon 2.3, in:jail 1.2, lot:saloon 0.4 |
| barkeep + miner | 4.3 | hall:saloon 3.8, in:jail 0.5 |
| drifter + town_drunk | 4.2 | hall:saloon 2.6, lot:saloon 1.0, in:hotel 0.6 |
| landlady + drifter | 4.1 | in:hotel 2.1, lot:hotel 1.6, in:jail 0.4 |
| storekeeper + churchman | 4.1 | in:jail 3.3, lot:general_store 0.8 |
| doctor + landlady | 4.1 | lot:hotel 2.0, in:hotel 2.0 |
| storekeeper + liveryman | 4.0 | in:jail 2.5, hall:saloon 1.5 |
| pianist + fiddler | 4.0 | hall:saloon 4.0 |
| storekeeper + loudmouth | 4.0 | lot:general_store 1.8, hall:saloon 1.5, in:jail 0.6 |
| churchman + undertaker | 3.9 | in:jail 3.9 |
| barkeep + storekeeper | 3.9 | in:jail 2.9, hall:saloon 1.0 |
| fiddler + drifter | 3.8 | hall:saloon 3.8 |
| liveryman + fiddler | 3.8 | hall:saloon 1.9, in:jail 1.9 |
| storekeeper + town_drunk | 3.7 | hall:saloon 2.8, lot:general_store 0.9 |
| pianist + miner | 3.6 | hall:saloon 3.6 |
| store_wife + townsman | 3.5 | lot:general_store 1.8, lot:hotel 1.2, in:general_store 0.5 |
| loudmouth + town_drunk | 3.5 | hall:saloon 2.0, lot:saloon 1.3, lot:general_store 0.1 |
| pianist + drifter | 3.3 | hall:saloon 3.3 |
| fiddler + town_drunk | 3.3 | hall:saloon 3.3 |
| store_wife + rancher | 3.3 | in:jail 3.3 |
| miner + townsman | 3.2 | in:hotel 1.8, in:jail 1.1, hall:saloon 0.4 |
| loudmouth + store_wife | 3.2 | lot:general_store 1.9, in:jail 1.0, lot:hotel 0.4 |
| fiddler + rancher | 3.2 | hall:saloon 2.9, in:jail 0.2 |
| drifter + rancher | 3.2 | hall:saloon 2.0, in:jail 1.2 |
| storekeeper + smith | 2.9 | in:jail 2.9 |
| barkeep + drifter | 2.8 | hall:saloon 2.8 |
| smith + store_wife | 2.8 | in:jail 2.8 |
| loudmouth + fiddler | 2.7 | hall:saloon 2.7 |

**Pairs who never meet** (89 of 171): barkeep + churchman, barkeep + doctor, barkeep + landlady, churchman + doctor, churchman + earl, churchman + fiddler, churchman + liveryman, churchman + loudmouth, churchman + pianist, churchman + saloon_girl, churchman + smith, churchman + storekeeper, churchman + town_drunk, doctor + earl, doctor + fiddler, doctor + liveryman, doctor + pianist, doctor + rancher, doctor + saloon_girl, doctor + smith, doctor + town_drunk, drifter + fiddler, drifter + landlady, drifter + liveryman, drifter + loudmouth, drifter + pianist, drifter + saloon_girl, drifter + smith, drifter + store_wife, drifter + storekeeper, earl + fiddler, earl + landlady, earl + liveryman, earl + loudmouth, earl + miner, earl + pianist, earl + rancher, earl + saloon_girl, earl + smith, earl + store_wife, earl + storekeeper, earl + townsman, earl + undertaker, fiddler + landlady, fiddler + liveryman, fiddler + loudmouth, fiddler + pianist, fiddler + saloon_girl, fiddler + smith, fiddler + store_wife, fiddler + storekeeper, landlady + liveryman, landlady + loudmouth, landlady + pianist, landlady + rancher, landlady + saloon_girl, landlady + smith, landlady + storekeeper, liveryman + loudmouth, liveryman + saloon_girl, liveryman + smith, liveryman + storekeeper, loudmouth + saloon_girl, loudmouth + storekeeper, miner + pianist, miner + rancher, miner + saloon_girl, miner + smith, miner + store_wife, miner + storekeeper, pianist + saloon_girl, pianist + smith, pianist + store_wife, pianist + storekeeper, pianist + townsman, rancher + saloon_girl, rancher + smith, rancher + store_wife, rancher + storekeeper, rancher + townsman, saloon_girl + smith, saloon_girl + store_wife, saloon_girl + storekeeper, saloon_girl + townsman, smith + storekeeper, smith + undertaker, store_wife + storekeeper, town_drunk + townsman, town_drunk + undertaker

## Seating at the card table

Who sits together is decided by each man's day (his block's `at` a card `chair`), not by a seating system: the same men in the same chairs at the same hours (Seating only puts a man in the nearest free chair). Hours a week:

- drifter,loudmouth,miner: 1.9
- drifter,miner: 1.9
- loudmouth,miner: 0.6
- drifter,loudmouth: 0.4
- drifter,earl: 0.0

## Line coverage (docs/scripts/town.json)

914 lines in the script; 813 carry an `on` or an exchange (sayable by the town's systems); 410 of those were said at least once, 403 never.

Never said, by scene: heard 173, drunk 141, street 30, react 14, saloon 13, kett 11, day 5, harlan 4, uneasy 4, undertaker 4, sheriff 4

**Most said (one wording only)**: heard.sticking_c.1 230, heard.sticking_c.2 230, heard.sticking_c.3 230, heard.sticking_c.4 230, heard.in_g.1 219, heard.in_g.2 219, heard.in_g.3 219, heard.steinway.1 219, heard.steinway.2 219, heard.steinway.3 219, heard.steinway.4 219, heard.one_only.1 138, heard.one_only.2 138, heard.one_only.3 138, heard.acequia.1 136

**Said by the wrong person**: none

**Never said** (first 80): bar.alone, bar.day, bar.deputy, bar.round.thanks, day.heat, day.morning, day.shut, day.store_last, day.store_open, deputy.against, deputy.for, doctor.day, doctor.morning, drifter.lean, drunk.adding_up, drunk.advice, drunk.afraid, drunk.aiming, drunk.bachelor, drunk.bled, drunk.bluff, drunk.brevet2, drunk.brigadier, drunk.britches, drunk.bucket, drunk.carry, drunk.cell, drunk.chalk, drunk.chew, drunk.close_ones, drunk.cold, drunk.combed, drunk.company, drunk.cot, drunk.cross, drunk.dirt, drunk.dogs, drunk.door, drunk.door_unlocked, drunk.drawers, drunk.dress, drunk.drink.again2, drunk.drink.again3, drunk.drink.earl, drunk.drummer, drunk.elephant, drunk.evening, drunk.fall_in, drunk.fence, drunk.first_blood, drunk.forgive, drunk.forty_rounds, drunk.fresh_fish, drunk.glass, drunk.go_home, drunk.graybacks, drunk.guardhouse, drunk.guessed, drunk.heard.laugh, drunk.heard.laugh.woman, drunk.heard.wince, drunk.heard.wince.woman, drunk.heel_taps, drunk.hill, drunk.hit, drunk.hold_coat, drunk.holster, drunk.hope, drunk.hopeful, drunk.horse, drunk.hot, drunk.hotel, drunk.hundred_men, drunk.jail2, drunk.ladies, drunk.lane, drunk.lead2, drunk.lie_down, drunk.loaded, drunk.lucky
