## src/people: the quirks

Part of `src-people.md` (the town's folk). Main Street's five quirks (#2154; the plan's "Quirks", `docs/briefs/buildings/main-street-plan.md`):
each a thing standing in the street with a rule in `config/quirks.json`, watched by `TownQuirks` (`src/people/town_quirks.gd`, `vf.quirks`,
four looks a second); its words in `config/town_script.json`'s scene `quirk`. Tests `test_quirks.gd` (the parts), `test_quirks_valley.gd`.

- **The gate**: every line `needs: {quirk: "<what>"}`, a `Speech.source` asked as he opens his mouth (`TownQuirks.holds`: `barrel_low`,
  `rail_rotten`, `horse_gone`, `sarge_on_bench`, `bench_end_free`, `bench_down`, `coffin_out`, `horse_on_dock`, `dock_fouled`). A line a
  day a man: the baker, the undertaker and the storekeeper keep theirs till you're within `heard_m`. Quiet while a story scene's on (`_story_on`), and no horse bolts then.
- **The fire barrel** (kit `fire_barrel`): `PropContents` `open`, `share`, `skin`: its top drawn, one of the `water_source`s while there's
  8 cm to dip; `PropContents.fill_from(source, litres)` is what a bucket gets (yours, the line's, the mop's), so the bucket line empties it
  in seven or eight. Looked into (`looking_in`, or a man at `peer`): the baker, then which Monday. `fill_barrel()` after a fire, kept `kept_days`: nothing calls it till fire's in the valley (#1129).
- **The rail** (`HitchingRail.rot`, `pull`, `stand_again`; the saloon's in `config/valley_street.json`): a bang starts the tied horses in `shy_m`; in `spook_m`
  the one nearest the rotten post hauls back (`HorseBolt`, `src/creatures/horse_bolt.gd`; `src-creatures.md`). A rail caught on something (`caught_s`) and he tries the other way; caught again (`ways_caught`) and his reins part. The rest stand loose; the first of `owners` in town
  comes out (`call_out`) to look; the smith line after.
- **The bench** (kit `jail_bench`: `places`, `joints`; `KitPlace`): Sarge at SpotChore `doze` on its east end (spot `jail_bench_e`, `seat_on`): meta `asleep`,
  silent to Speech and his brain; stood over, shouted at or sat against he wakes (`rouse`); the sheriff within `sheriff_m` (the doctor once you're deputy) has him up (`up_for`).
  The west joint holds 80 kg: two men that end and it folds.
- **The coffin**: you stopped by it, or a man at `lean_on` (spot `coffin_lean`): the undertaker offers. No boys: there are none in the valley.
- **Payday's rails** (`PaydayRails`, `src/people/payday_rails.gd`): `payday.late`, each by its hour, put in unseen (`ValleyStreetDressing.horse_fits`, `add_horse`) and gone the same way;
  a horse at a post leaves `horse_droppings` on the walk's edge (saved); the storekeeper's line; Monday he's called out to sweep each off his dock.
- **Put back** (`_put_back`): what's knocked over stands again `put_back_h` on, unseen, as it was: a brace short, the same post.
