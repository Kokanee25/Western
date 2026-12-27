## src/people: strangers in town

Part of `src-people.md` (the town's folk). #2279, `docs/briefs/strangers-in-town.md`; built so far: its step 1 (as far as a shove, no guns).

- **The visit** (`TownStrangers` `src/people/town_strangers.gd`, `hp.strangers`; data `config/strangers.json`; script scene `strangers`,
  all PROPOSED). **When**: `draw(run_seed, week, d)`, the same whenever it's asked: at most one evening a town week, never a Saturday or a
  payday, not before `day.first`, two or three of `men` with one leader. It waits for `_free_to_start` (no scene, no story night) and for nobody
  looking at the saloon's rail; not in by `day.until`, it's `missed`. `had[week]` says how each week's went (`ran`, `out`, `taken`, `missed`).
- **The men** are OutlawBrains in bodies already in the game (`men.*.model`), ids `stranger_*` (`TownStrangers.is_one`); `Relations.most` keeps
  them to a warning whatever they're crossed over (shot at, they fight, as any outlaw does). They walk by the brain's agenda step `to` (a
  point to stand at, facing something; stopped by someone in the way, `_side_way` takes him round). `FolkRoster.folk_man` finds them.
  Their horses are tied off the saloon's walk, asleep with the street's own (`ValleyStreetDressing.horses`).
- **The evening**: `drink`, then a leaning at a time in `leans.order` (`unpaid`, `place`, `pester`, `shove`; `by` whose doing, `to` who's leaned on),
  each `lean_s` long with a line about every `say_s`; from `ask_s` the one leaned on asks the deputy, and the screen gives the keys.
  Nobody stops the last: they go (`ran`). It's one of `hp.running` (kind `strangers`), so the word, the nod and the rest are TownTrouble's;
  the town's own planned trouble waits for them to be gone.
- **What the deputy can do**: T's word; between them (judged afresh when it's they who've moved, `_still_between`); a shake of the head; a gun
  out; G at them all; G at one before his eyes who's leaned on somebody (`take`: he comes, won't, or lays hands on you). Stopped, the leader
  answers from his mind (`mind`: each stop, gun or man taken tonight adds to his fear): they go, or he laughs and they start again; the
  third stop (`most_stops`) sends them whatever he thinks. One taken goes in the jail till noon (`free_at`; TownLaw's `strangers`) and is
  let out unseen; a load puts him back on his bunk (`_back_in_cell`). The others go home without him.
- **What's said after**: `strangers_out`, `_laughed`, `_watched` (asked, and he stood there), `_ran`, `_jailed`: all over town by morning
  (`TownNews.WHOLE_TOWN`), "one of them that rode in" for a name, and the doctor's word on it (`TownDeputy.STRANGERS`).
- **The hours jumped** (a sleep, a ride: `hours()`): a visit under way is over by morning and told as it had gone; one slept through has been, and is
  told by who was in the saloon then. **Saved**: the weeks had, and tonight's if it's still to come. A save made with them in the room (only the
  bridge can) has them not yet come.
- **Your gun out in the house** has cause (`TownManners._gun_has_cause`) once they've leaned on someone, not while they're only drinking.
- **In tests**: the valley's own run draws them for day 3 (19.3), the evening most saloon tests set: they ride in on it, unless the murder's still to come.
- **Not yet**: guns, the till, a beating (step 2); his friends coming for a jailed man (step 3). A fist doesn't land on them (`TryBrawlFoe` fights
  townsfolk only); V's shove does. Tests `test_strangers.gd` (the rules), `test_strangers_valley.gd` (an evening each way);
  `perf_bench --scene=night --strangers`.
