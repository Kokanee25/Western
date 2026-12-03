# Saloon B after the walk and ball fixes (#1459)

`run.py --scenarios=saloon_b --hours=night --weapons=revolver --styles=hold,cover,push --seeds=1-2 --variant=D`
with `--fixes=all` (D) and `--fixes=all+pain_fight+floor_fight+odds+flinch` (D+): 12 fights each side,
this workspace, 2026-12-03. **Before** is main at 76c860ce with only the lab's two new measures (`fight.gd`:
`walk_members_broken`, `most_people_one_ball`, `balls_through`), `--jobs=3`; **after** is the fix, `--jobs=1`
(the test suite ran beside part of it). Before's D cover seed 2 left no record (the game died loading:
the machine ran out of memory then).

| | D before | D after | D+ before | D+ after |
|---|---|---|---|---|
| fights | 5 | 6 | 6 | 6 |
| endings | you_down 4, lull | you_down 4, down (a gang man), timeout | you_down 4, broke_off, dead | you_down 3, you_dead, fled, timeout |
| fights where a walk came down | 1 (135 members) | **0** | 2 (72, 65) | **0** |
| walk members broken, all fights | 135 | **0** | 137 | **0** |
| most people one ball hit | 2 | 3 (once) | 2 | 2 |

Endings: no worse (you win or they quit in 1 of 5 / 2 of 6 before, 1 of 6 / 2 of 6 after; twelve fights say
nothing finer). The three-person ball: Brody's at 6.1 s in D hold seed 2, the fiddler, the rancher (two
places) and you, at the bar; no four-person ball in any fight. The ball the playtest counted on four people
wasn't seen again here; the bridge's `hit` log names no ball, so some of those four may have been other shots.
