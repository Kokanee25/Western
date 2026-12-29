## src/people: the deputy

Part of `src-people.md` (the town's folk); the badge, the doctor's word on it, and the county's work and money.

- **The badge** (#2231, `TownBadge`, `config/badge.json`; script scene `badge`): the doctor, acting sheriff, keeps every charge
  he has heard against you (`heard`, from his own `TownNews` versions of what you did since `nolaw.deputy` was set; saved), then
  walks up to you (`call_out`, `near_m`, `hours`): `badge.word` first, and for a deed newer than that word `badge.take`. `robbed` (`TownManners.rob`, a grave `law` record: all over town by morning): with the
  name dropped in the telling he asks the man robbed (`_ask_the_man`), and of a man shot, one who saw. `killed` (`at_once`, #2292): `badge.take.now`, no word first,
  a man who died of it after (`_died`) counted. Each is
  so only once `Speech.say` has said it. Gone: `nolaw.deputy` is **cleared**, not set false (most askers use `has_fact`),
  `badge.taken` set, a `badge_taken` law record for the town. `Speech.unsworn` then turns "Deputy," to "mister," and "the
  deputy" to "the new man" in every line; a line about the badge itself still needs its own fact. `TownNews.beaten`: a blow on a
  man `after_quit_s` after he backed off or went down (`TryBrawl.had_quit`), or a boot at a man who's down. Tests
  `test_badge.gd`, `test_badge_valley.gd`.
- **The deputy's job** (#2259, `TownDeputy` `src/people/town_deputy.gd`, `vf.badge.job`; `config/deputy.json`, its `_doc` the
  wage's sources; script scene `deputy`; `test_town_deputy.gd`, `test_town_deputy_valley.gd`): what the badge brings while it's worn.
  The doctor says all of it on TownBadge's errand (`cur.kind` `job`, or after a word about the badge): `lines()` is what he has to
  say now, each `[id, text, what it settles]`; `said(l)` makes it so as it's said, so what's cut short is said next time. **The
  wage**: `month_c`/`days` a day served since `paid_to`, `arrest_c` a man in `arrests` (`booked` by TownLaw and TownDrunk; `freed`
  soon after, no fee), on a payday or the first he can get to you after; squared up as the badge goes (`pay_off`). **The round**:
  asked for between `ask_hours` (`asked_from`), then every night in `hours`; `nights[day]` {tried, find, answered, round, left}; E at one of its
  `doors` is `try_door` (PlayerDoors and PlayerKnock ask it before they bang). The night's `find`, drawn with the evening: a `door`
  put open out of your sight (pull it to) or a `lamp` (BookLights by `lamps()`); a door left open is news its owner tells the
  doctor (`door_left`; `_told`, so it may reach him wrong). **The morning** (once a day, `word_day`): `_round_word` (heard of it:
  says so; else he asks, TownBadge's phase `ask`, a nod or a shake: `answer`; a yes a door he's heard of gives the lie to is
  badge.json's charge `lied`; the door counts whoever's name he had with it), `_remarks` (one against, one for: his news, `remarks`, and the jail's book), `_cells` (kept[k].word:
  hold, or go: home at noon). Speech's need `deputy`. Saved under the badge's. Traps: a town day turns at five, so two in the
  morning is still that night; `news.law` with no man and no Harlan gives the record to `whom` alone.
- **Papers to serve** (#2272, `TownPapers`, `job.papers`; `config/deputy.json` `papers`, its `_doc` the sources and the rules;
  lines `deputy.paper.*`, `reply.paper.*`; `test_town_papers*.gd`): one out at a time from `list` (a `debt` one only while
  TownMoney has it owing). `day_lines` when the doctor has nothing else to say, `morning` once a day (one matter). T at the man,
  faced (`TownReplies._keeper`: a reply that isn't an overheard one is kept by whoever has `replies`, `reply_now`, `reply_text`,
  `replied`; `at_man` allows a man in the street, ABOUT). `held[id]` {state given/served/off, known, lied, told, paid, came}: a
  nod is a yes till the man who wanted it served tells the doctor (`not_served`: badge.json's `lied`; `caught`, and a nod's no good for that one again: the man brings his own word). `fee_c` on the next wage
  (`recount` after an answer). Traps: the need of a wage line must still hold once the day's pay is paid (`owed`); small told
  news fades at five, so what he's told of the county's goes down in `marked`, saved; a line said to Harlan over a full screen
  is lost unless pinned (`_say` pins `reply.*`).
- **The county's money** (#2272, `TownFines`, `job.fines`; `config/deputy.json` `fines`, `table`, their `_doc` the sources; lines
  `deputy.fines.*`, `deputy.table.*`, `reply.fine.*`, `reply.table.*`; `test_town_fines*.gd`): a man at fists in town
  (`TownHappenings.offence`) can be fined that day, T; he pays, or won't or can't and there's G. The card table's fee: asked for
  in the month's first week, T at the barkeep. `takes` [{kind, whom, cents, rid, state}]: `held` in your purse; the doctor asks
  (`_talk`: once he's heard of the fight or the fine, or of a payday; the table's each morning), a nod puts it `in` TownMoney's
  `county`; else `denied`, and once he's heard of it (at once: asked `again`; the barkeep tells him the day after) it's `kept`:
  the news `kept`, badge.json's charge, `deputy.wage.stopped` (`owe`, `stop`). Never heard of, it's yours. The badge going,
  `square_up`. `_county` keeps a morning to one question beside the round's. Pocket + purse + book never changes but by the
  wage. Trap: `offences` aren't saved (a save is at dawn).
