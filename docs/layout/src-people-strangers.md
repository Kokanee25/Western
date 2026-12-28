## src/people: strangers in town

Part of `src-people.md` (the town's folk). #2279, #2286, `docs/briefs/strangers-in-town.md`; built so far: its steps 1 and 2 (past the shove: the end of this page).

- **The visit** (`TownStrangers` `src/people/town_strangers.gd`, `hp.strangers`; data `config/strangers.json`; script scene `strangers`,
  all PROPOSED). **When**: `draw(run_seed, week, d)`, the same whenever it's asked: at most one evening a town week, never a Saturday or a
  payday, not before `day.first`, two or three of `men` with one leader. It waits for `_free_to_start` (no scene, no story night) and for nobody
  looking at the saloon's rail; not in by `day.until`, it's `missed`. `had[week]` says how each week's went (`ran`, `out`, `taken`, `missed`).
- **The men** are OutlawBrains in bodies already in the game (`men.*.model`), ids `stranger_*` (`TownStrangers.is_one`); `Relations.most` keeps
  them to a warning whatever they're crossed over (shot at, they fight, as any outlaw does). They walk by the brain's agenda step `to` (a
  point to stand at, facing something; stopped by someone in the way, `_side_way` takes him round). `FolkRoster.folk_man` finds them.
  Their horses are tied off the saloon's walk, asleep with the street's own (`ValleyStreetDressing.horses`).
- **The evening**: `drink`, then a leaning at a time in `leans.order` (`unpaid`, `place`, `pester`, `shove`, `beat`, `till` or `holdup`, `guns`; `by` whose doing, `to` who's leaned on),
  each `lean_s` long with a line about every `say_s`; from `ask_s` the one leaned on asks the deputy, and the screen gives the keys.
  Nobody stops the last: they go (`ran`). It's one of `hp.running` (kind `strangers`), so the word, the nod and the rest are TownTrouble's;
  the town's own planned trouble waits for them to be gone.
- **What the deputy can do**: T's word; between them (a step of his own just now, `_answered`; judged afresh when it's they who've moved, `_still_between`); a shake of the head; a gun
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
- **Past the shove** (`StrangersGuns` `src/people/strangers_guns.gd`, `strangers.rough`; `leans`, `rough` in the data): `begin`, `step` and `put_up` are
  TownStrangers' calls into it.
  - **The beating** (`beat`): talk for its `share` of `lean_s`, then `TownTrouble.punch` till he's down or off out of it; what stops a leaning stops it
    between blows. He's seen to the doctor's after.
  - **The till, or a man's pocket** (`till`, `holdup`: one place in the order, the leader's `takes` first, the other if it can't be cast), then **guns**.
    A gun out is the brain's agenda step `to` with `gun` and `aim` (`OutlawBrain._stand_over`); a warning's still the most they come to of themselves. Told off,
    a leader who `escalates` turns it on the deputy (`answers`). `guns`: one ball over the room's heads (`_over_their_heads`, only where it's
    clear to the side of everybody or over his hat), and the man with the nerve and temper for it goes for the nearest with his fists (`_who_goes`, `goes`).
  - **Fists**: `TryBrawlFoe.may_fight` takes one of them who's calm with his gun put up; `OutlawBrain.fists` leaves his body to the brawl. You on your
    feet at the end of it, that stopped them; you on the floor, they carry on.
  - **Money**: `pocket_c` on each (`TownMoney.comes_with`), the bottle's `visit.tab` paid if they're sent home, what's taken on `visit.took`. Ridden off
    it's `leaves`; jailed or killed it's `give_back`. A visit slept through empties the till (`slept`), and claims no blow or shot.
  - **The room** goes quiet while a gun's out, a fight's on or a man's being beaten (`hot`, `hush`): no story, no order, nobody calls his cards.
  - **Told**: `strangers_beat`, `_gun_on` (a gun on a man, and it came to nothing), `_till`, `_purse`, `_guns`, `_fight`, `_back`; the doctor's
    `TownDeputy.ROUGH`. Sent off and then shot at, the evening's told over as the fight
    (`_told_over`); a fight he was asked to stop and only watched is told as `_watched` too (`_tell_evening`). Shooting one who'd a gun on somebody isn't a charge (`TownNews.GUN_ON`, `had_cause`).
  - **Their dead** go to the undertaker as the town's do (`to_bury`, `FolkDayBook._dead_step`; `BodyStages.body_of` makes one again from his card), and
    don't ride again (`living`: another of his role, or nobody).
  - **A gun fired in town** is `TownFines`' `fine.gun` (`gun_c`), for a townsman or one of them on his way out.
- **Not yet**: his friends coming for a jailed man (step 3). Tests `test_strangers.gd` (the rules), `test_strangers_valley.gd` (an evening each way),
  `test_strangers_rough.gd` (past the shove); `perf_bench --scene=night --strangers` (with their guns out).
