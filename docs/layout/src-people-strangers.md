## src/people: strangers in town

Part of `src-people.md` (the town's folk). #2279, #2286, #2292, `docs/briefs/strangers-in-town.md`: all three steps built (past the shove, then the jailed man's friends: the end of this page).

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
  let out unseen; a load puts him back on his bunk (`_back_in_cell`). The others ride off, and may come back for him that night (below).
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
- **The jailed man's friends** (`StrangersNight` `src/people/strangers_night.gd`, `strangers.night`; `friends` in the data, its `_doc`; lines `strangers.night.*`, and
  `strangers.night.alone.*` for a man come by himself).
  - **Owed**: a visit settled with one of them jailed and others clear away leaves `owed` {day, hour, whom, men, luck, what they'd seen of you}. Let him go
    before it (`TownLaw.let_go`) and it's off, and told as `strangers_let_go`. `will(id)` is his nerve, his luck that night, less `fear` of what he's seen;
    `comers()` over `comes_at` (the green one behind another), `dares()` over `door_at`, `guns_at`, `fires_at`.
  - **There** (you within `live_m`; they walk in from one of `spots.from` you can't see): it's a visit with `night` set and `h.night`, so the word, the shake and the
    gun are TownTrouble's. `call` (they call, he answers; you by, you're asked for him, whichever way you face), `door` (`Doors.kicked`, the real door; stood in it, they
    tell you to shift), `in` (the ring, the gate, his cell, by `_legs`), `out`. The first plain "no" is argued and frightens nobody; after that it's their minds, and one who'd use a
    gun has it out (`h.lean` = `guns`): you get clear, or he fires, or goes. A fist fight he won stops nothing (`OutlawBrain.fists_won`). "Wait there. I'll get him." and
    they wait `wait_s`. Sent off with him half out, he's left to you.
  - **The town**: the door in, or a shot, and those near enough wake; the readiest two come out to look (`_wakes`), and count against them.
  - **Nobody there** (`resolve`, from `hours()`): the same minds; his cell open, the door burst, him off TownLaw's book, or not. Asleep in the jail itself, you're
    woken (`PlayerSleep._woken_in`), and nothing's saved. **Saved**: `owed` and `last`; the doors keep themselves.
  - **Told**: `strangers_broke`, `_took` (you'd told them no), `_let_take`, `_handed`, `_held`, `_tried`, `_jail_fight`, `_let_go`; the doctor's `TownDeputy.NIGHT`. He says from his cell
    that they'll be back, and next morning how it went.
  - **TownLaw** gives each kept man a cell of his own (`cell_spot`, `kept[k].slot`), and `taken_out(key)` takes one off the book with nobody's leave.
- **A bound man** caught on something your steps went round looks for the places' way to you (`OutlawBrain._go_along`, `LED_STUCK_S`).
- **Not yet**: nobody mends the jail's door once it's in. Tests `test_strangers.gd` (the rules), `test_strangers_valley.gd` (an evening each way),
  `test_strangers_rough.gd` (past the shove), `test_strangers_night.gd` and `test_strangers_night_valley.gd` (his friends); `perf_bench --scene=night --strangers` (with their guns out).
