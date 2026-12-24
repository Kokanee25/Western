## src/people

- **`PeopleTick`** (`people_tick.gd`; more-cores step 4): the people's tick from one place. Every
  `HumanBody` gets a `tick_index` as he first enters the world (kept, saved in `to_dict`); his
  engine `_physics_process` is gone and the node (an internal child of the last man in, so the
  fight's men still tick after the player) ticks everyone in index order: his body, then his own
  nodes in tree order (`HumanBody.add_ticker`: brain, `FaceLife`, `FaceSpeech`, `Senses`, each a
  `tick(delta)`; physics processing on and `can_process` stay their switch). In phases: each man's
  pure first half (`begin_prepare` on the main thread, then `prepare`: physiology, favouring, the
  pose's maths into `_rots`) for all, on the worker pool (`WorkerThreadPool.add_group_task`, high
  priority) while `Settings.people_threads` is on (`-- --people-threads=on|off`; `[performance]` in
  the settings file), the same game either way; then each man's tick applies it (`_pose_writes`:
  the joints, the rig, the skeleton) with his signs, brain, face and senses. Prof: `people_prep`
  (phase 2's wall), `people_prep_sum` (its men's own times). Not ahead (his whole tick on the main
  thread as before): limp, getting up, stumbling, on a clip or the mocap walk.
  **Bands** (step 4b, `config/people_tick.tres`, `PeopleTickTuning`): a man past 25 m from the
  player and from everyone `in_trouble` ticks every 2nd tick, past 60 m every 4th (a 3 m margin
  each way: `tick_band`), staggered by his index; skipped, he's skipped in every phase and owed the
  time (`tick_owed`), so his tick (`tick_dt`) carries it. In the camera's view one band nearer;
  within 8 deg of its middle, every tick. Never slowed: `HumanBody.can_slow` false (down, prone,
  getting up, stumbling, dragged, on a clip but his walk, or a node's `can_slow` false: a brain not
  calm, a chore in hand; a townsman cowering or shaken where he stands can slow, #495, and isn't
  `in_trouble`) or `woken` (`wake()`: a noise heard, a deed done to him). A slowed
  `walk_to` stops where the one-tick steps would have and carries the ticks left (`_walk_spare`).
  No player in the world, or `Settings.people_bands` off (`-- --people-bands=on|off`): every tick.
  Prof counts `n_people_ticked`, `n_people_owed`, `n_people_trouble`, `n_slow` and why each
  unslowed man isn't (`n_full_<reason>`: `HumanBody.slow_reason`/the brains', `near_player`,
  `near_trouble`, `woken`, `seen`, `aimed`); `perf_bench --folk=N` (`tools/folk_copies.gd`);
  `tools/people_after_blast.gd` (before and after a stick, `--spec`; `PeopleTick.time_by_why`).
  **Out of your sight, two more** (#2145): a man with nothing on (`HumanBody.can_idle`: still, wounds none, hands at
  nothing, brain calm) every 8th (`idle_every`; his senses look as often as at every 4th, `Senses.OFTEN`); one kept
  full only by a chore that merely shows (`can_slow_unseen`: `lets_slow_unseen` in `SpotChore`, `PlayChore`; never the
  mop or the bar cloth, which the physics holds) every 2nd. Past the cap no man out of view takes a full place.
  Counts `n_idle`, `n_unseen_hands`. Held by `perf_bench --gate` (`FrameBudget.saloon_night_gate`; nightly `saloon_b_people`: scaled by a rays probe, `gate_scale`, and the least of two runners, `tools/gate_verdict.py`, #2228).
  A slowed man's `can_slow` is asked after his own tick and every 4th, or at once if woken, down or stumbling.
  **At rest** (sixty-people step 4, #1486; `rest_every` 30, `rest_after` 30): a man limp and lying still
  (`HumanBody.can_rest`/`rest_reason`: not held, dragged or carried; no tone, brace, throw, landing or dying
  hand going; nothing apart or let through; not about to get up; every ragdoll piece asleep in Jolt; each
  node's `can_rest`) for 30 ticks rests (`resting`): every 30th tick with the time owed (he bleeds, dies and
  pools at the right rate: `_update_pool(dt)` takes the tick's time), his `_process` off (the bones stay
  where the sleeping ragdoll is). `wake()` ends it at once (`take_bullet`, `take_push`, `take_blast`,
  `burn_marks`, `sever_limb`, `open_wound` call it); a piece woken in the physics or a hand on him ends it
  the next tick; `RubbleSleep.disturbed` calls `PeopleTick.disturbed`, which wakes every limp man lying
  near what gave way (Jolt leaves a sleeping ragdoll in the air when its floor goes). `PeopleTick.rest_on`
  is the A/B switch (`perf_bench --dead=N [--dead-wait=S] --rest-ab [--ab-blocks=N]`); Prof `n_rest`.
  A reach (`HumanBody.reach_to`) lapses by his own ticks (`own_ticks`), so a `SpotChore` whose reaches are
  the same as last tick (`lets_slow`: arms folded, a hand on a rail) slows in his band.
- `src/people/` — `Senses` (per person: sight cone + light + line of sight + movement/crouch;
  hearing via `Events.noise`; `known[who]` last seen/heard; a look shared since #1439: `PeopleGrid`
  gathers the people once a frame with a 32 m grid and what each shows (points, light, reach, pace),
  a look takes in those within 64 m plus those he's aware of, skips a man out of view and mind, and
  asks its lines in one `Sight.lines` batch on WORLD|SIGHT_GLASS, its answers `_visibility`'s,
  `tests/test_senses.gd`), `SightLight` (the light a man is seen
  by, in lux: the sky's where it reaches him, open overhead or through a roofed spot's open sides,
  at least a shut room's 3 %; plus every lit `OilLamp` (group `oil_lamps`) with a clear line to his
  chest, falling off as the lamp is drawn; his reach goes with log(lux), 14 m at a night sky's
  0.02 lux, 60 m at a day's 10,000; the lines re-cast once he's moved 0.5 m or a second has
  passed; `config/sight.tres`, `SightTuning`; every line asked of `Sight`, the sight service, in
  "addons/saltcreek_native"; **glass** (#565): an unbroken pane is on WORLD for the physics but
  sight holds it on `Layers.SIGHT_GLASS` (`Sight.KIND_GLASS`, the plugin's `sight_layer`; without
  it `Sight._jolt_hit` looks past panes), so sight, shot lines, Cover and the light pass windows;
  `Sight.see` says a line went through glass and Senses dims it, `glass_seen`, and for glare by
  the light on him against the looker's, `glass_glare_*`), `Relations` (per person towards each
  other: pressure, grudge, fear, stance on the ladder IGNORE…FIGHT; `Relations.WEIGHTS` per deed),
  `DeedWatch` (turns shots/deaths/surrenders/speech into `Events.deed` and `Events.noise`),
  `PlayerDeeds` (your draw/holster/aim_at/crowd/stare/shout/call_out deeds), `Waypoints` (named
  places + links, `route()` / `route_to_point()`; `test_street()` defines the street, store and
  saloon; `route` asks only the first place of the shortest way and a ray down the middle before
  each sweep, the same ways as asking every place, #510; since G5 one search back from the goal
  (`_ways_to`, a heap) and the places asked in order of straight line plus way on: ~1 s -> 10 ms in
  the valley's town; `_no_step_up` asks a foot's width round a ray that fell between planks; both are `WayAsk` run to the end, a straight walk a `step()`, and `step_shared()` spreads one over ticks under a 2 ms budget a tick shared by every ask, #1604: the townsfolk's `Reaction._go` and `_route_home`, the gang's hunt), `CivilianBrain` (unarmed townsfolk at a post: hands up, cower, thanks), `TownLife` (the
  test street's people: storekeeper, barkeep, and the gang with a day's `agenda`; U brings them in;
  the riders' bodies are built while the street loads and wait out of the tree in `_waiting`, so
  `bring_gang` only adds them with their brains, #488; `tools/gang_frame.gd` holds its frame).
  `OutlawBrain.agenda` steps: go, wait, drink, harass, call_out, duel, leave. `BucketLine`
  (a bucket brigade, one a water source, `bucket_lines`): the townsfolk fighting a fire stand along
  the way from the water to a spot a couple of paces off the nearest burning (`_stand_by`: of eight
  round it, one a man can stand on, nearest the water), re-laid every 3 s; buckets are drawn things
  (a pile by the water, one for every two men), filled by the man at the water, handed up full and
  back empty (`PASS_REACH` 1.4 m arm to arm, walked across wider gaps; a full and an empty meeting
  swap), thrown by the man at the end (`FireSystem.douse`, 10 l); a man only takes one at his
  place, and one who can't reach it in `GIVE_UP` 30 s drops out. Townsfolk who see a fire within
  `CivilianBrain.FIRE_SEEN` 30 m come to fight it. `Crew` (per man:
  his friends in a fight as he knows them, from what he saw and `Events.callout`s he heard:
  reloading, hit, spotted, flank, covering, help, drag, down, dead, quit, fall_back, give_up).
  After a fight: a man who's lost you gives up looking `OutlawBrain.HUNT_GIVE_UP` (30 s) after he
  last saw or heard you, goes for a friend down only while you're about (`RESCUE_WHILE_KNOWN`),
  and rides out (a `leave` step isn't held up by being wary, only by a warning or worse). A man
  down with his legs gone gives himself up to a man he's against within `GIVE_UP_HEARD` 4 m (or 8
  seen). The shout key in arm's reach (3 m) of a man who's given up arrests him
  (`PlayerWounds._arrest`, `OutlawBrain.arrest`, `Events.person_arrested`): `hands_bound`, he
  follows a few steps behind, in your steps (`_trail`, #1528: straight at you he walked into a wall from inside); shouted again, he waits (again, follows).
  **Chores** (`CivilianBrain.chores`, one at a time: the busy one, `chore`, asked every tick with
  whether he's free: calm, fear < 0.05, no one to thank; not free, or a hand on a wound of his, it
  stops; idle, each asked in turn; far from his post he walks home by the places): the barkeep's `WipeBar`
  (`src/people/wipe_bar.gd`, dials `WipeTuning` in `config/wipe.tres`; docs/briefs/barkeep-rag.md).
  Steps IDLE → TAKE (hand to `ClothProp.shoulder_top`) → LAY (over the stretch, down, let go, palm on
  it) → WIPE (circles drifting across, then strokes along; the hand's height from a ray down onto
  WORLD, skipping props) → MOVE (along his side, `span` each way, the next clear stretch: no bottle
  or lamp on it) → GLASS (a cup on his free hand's side in reach: taken into his palm, held up, the
  cloth turned in it, put back where it was) → PUT_BACK (`hang_on`); FETCH a lost cloth (along the
  bar and across it, leaning; or round by the places and crouched for the floor). A customer
  (someone within `customer_near`, past his front) stops it; trouble tosses the cloth down.
  `watching`: his FaceLife watches it (`FaceLife.attend_to(point)`, renewed each tick: his eyes on
  his work, a start or a fight still take them; a man with no talking face turns his head and neck
  instead, `pose_offsets`). TownLife gives the barkeep his cloth and chore.
  The barkeep's `MopFloor` (`src/people/mop_floor.gd`, dials `MopTuning` in `config/mop.tres`;
  docs/briefs/mopping.md): every `look_every` s, free at his post and nobody within `quiet`, he scores
  the floor round him (`FloorMarks.mess`, blood first); past `mess_to_start`: FETCH (mop and bucket
  from their corner, `MOP_CORNER` in TownLife) → CARRY (to the dirtiest stretch, bucket set down by
  it) → DIP/PRESS (in the bucket, wrung) → MOP (side to side, `stroke_width` x `stretch_depth`, worked
  back toward him, both hands on the handle by `reach_to`, the mop's foot moved at most 2 m/s) →
  dry or dirty, DIP again; out of reach, MOVE_BUCKET; murky past `change_water`, CHANGE_WATER (out the
  door, emptied in the street, filled at the trough) → PUT_BACK. Trouble: the mop let go, the
  bucket down where he is; calm, he picks them up wherever they are and finishes. TownLife gives
  him both chores (`[mopping, wipe]`).
- **ValleyFolk's split** (#1365, moves only): `valley_folk.gd` keeps the state, signals, consts, `_ready` and the
  frame, and one-line calls for what others use; the code is in four helpers it holds (each `vf`, back to it):
  - `FolkRoster` (`folk_roster.gd`, `roster`): the set and its points, spots, doors, homes, building and bringing men, acts' men, `report`.
  - `FolkDayBook` (`folk_day_book.gd`, `daybook`): the clock, blocks and legs, `_step`, seeing; the murder's check and the story's beats; the lines.
  - `FolkIndoors` (`folk_indoors.gd`, `indoors`): doors, knocks and shops, damage, taken in, laid out, the kept.
  - `FolkSave` (`folk_save.gd`, `saver`): `save_dict`/`load_dict`/`load_laid`, the shape as before (`tests/saves/folk_main_1365.txt`).
- **`ValleyFolk`** (`src/people/valley_folk.gd`, #756; data `config/valley_folk.json`;
  `tests/test_valley_folk.gd`): the valley's townsfolk (no TownLife there). **The day and the book**
  (townsfolk step 2, #870; `docs/briefs/townsfolk.md` §3): each man has a model, a `home` (a place: a
  building's lot id, its door, or a way out of town such as `back@0`) and a `day`: blocks by the hour
  (`from`, the last running round to the first), each `at` a named spot (`spots`: `behind`/`at_bar`
  the set's bar, a card table `chair`, or `lot` + `at` facing `faces`; the place's, not the man's) or
  `in` a place (**on the book**, `TownBook`: a row, no body, no cost), and `do` (`stand`, `drink`...;
  on the book `sleep`, `home`, `work`, `breakfast`, `supper`, `away`). One list, or one a **day kind**
  (`ordinary` the default; `calendar.kinds`: `sunday` by `week_day`, `payday` `every` 14 from day 13,
  an `if` on StoryState facts for the story's days; the town's day starts at `starts_h` 5, so a night
  past midnight is the day before's; day 0 is ordinary). **A new person is one entry in `people`**
  (model, seed, colours, `home`, `day`; `says` for lines), and a new spot one in `spots`.
  **Errands** (#1167): a block with `round` `[{at|in, do, stay: [s, s]}...]` walks him leg to leg (`_leg_block`,
  `_leg_step`; a leg is the block as an `at` or `in`, stays in real seconds, never to a spot another holds);
  `run_seed` (random a run; Engine meta `town_seed` fixes it: the tests' runner 0, replay the report's) spreads
  the legs, the barks' gaps (`talk.gap_jitter`, `first_s`), the news' slips and the room's bits.
  **Shops** (`shops`, #1167): a knock at an open shop with its keeper in (or out on his walk within `by_door_m`,
  #1184) brings him to its `spot` with a line (`_shop_answers`; `on` knock, then pass; `knock.wait` if you stand
  there `again_s`); in on the book, he's out after the walk from his `inside` use point (`coming_to_door`,
  #1230). A man at a door makes E the door's (`PlayerKnock.door_here(any)`), never a shove.
  `tests/test_town_streets.gd` (also: no man out of doors still ten minutes, by the data and played), `test_town_open.gd`.
  **The roster** (townsfolk step 3, #936): the brief's sixteen are in `people` (`ROSTER` in
  `tests/test_valley_folk.gd`), each with `dials` `{nerve, nosy, duty}` 0-1 (`ValleyFolk.dials_of`; data
  only, nothing reads them till step 5), a `home` and an ordinary day (`sunday` for the store, the smithy).
  Act men (`doc`, `preacher`, `wife`, `cowboy`...) have no hours, so the doctor and the preacher have a
  second id for their day (`doctor` on the book except 14-15; `churchman` on the street 8-9, off by the
  funeral's ten). `places` entries take a `lot` (the livery's door, its lot having no walk). Spots on the
  street are `<lot>_walk` entries, `lot` + `at` [a, -1] (b under 0: on the walk). The saloon at night (step 10): the
  night's people are at saloon B's bar room's spots (use points: `bar_*`, `room_*`, `band_fiddle`; the room,
  `SaloonRoom` below; ways in `saloonb_cards`, `saloonb_room`, `saloonb_piano`), its window lit (`room.lights`).
  `floor_under` (a building's floor, not the town's ground) for points inside.
  **Spots** (townsfolk step 4, #957; `SpotChore`, `src/people/spot_chore.gd`, `tests/test_spot_chore.gd`):
  a block `at` a spot gets its `do` as the man's chore (`_chores_for`: a card chair stays SitChore, a
  band player PlayChore): `stand`, `lean` (back to the wall a ray finds behind him, a boot up; none, a
  hip-shot stand), `sit` (a SitChore on the spot's `seat`, a kit chair `_build_seats` stands there),
  `counter`, `sweep` (`tool: rug` shakes a rug), `carry` (three sacks from the spot to its `to`),
  `talk` (faces the others talking within 3.5 m, his FaceSpeech's mouth, no line heard), `drink`,
  `work` (`tool` `anvil` or `bench`). Each a main doing and three breaks picked by seed (`KINDS`; never
  15 s at one: `SpotChore.plan`); its hands by `reach_to`, leans by `pose_offsets`; the broom, rug,
  sacks, glass, anvil and bench are drawn stand-ins (no bodies) for the prop lab's. It lets him go on
  trouble (the broom and sack set down), when sent off (`leave`) or when his brain's post moves (an
  act's: the funeral); the same spot with a new `do` swaps the chore (`_new_doing`). Hands busy, he
  doesn't slow (`lets_slow`).
  **Reactions in stages** (townsfolk step 5, #982; `Reaction`, `src/people/reaction.gd`,
  `tests/test_reactions.gd`): CivilianBrain hands it what Senses heard (`heard`: the guess, the maker
  only if seen; never Events.noise's own place), a shot at him, a gun drawn in sight (9 m), a man
  fallen in sight (20 m). Start (`start_after`: 0.15 + 0.15 x nerve + 0.2 by distance, after the
  sound's travel; each start claims a frame of its own, `_claim`), look (0.5-2 s, `wary`, faces the
  guess), decide by `dials` (ValleyFolk.dials_of) against the stimulus's fear (`STIMULI`): flee to a
  `refuges` door not by way of it (ValleyFolk.refuges_of: his home, the store, the saloon, the hotel),
  hide (cower), gawk (toward it but at most 14 m nearer; the ring 5-8 m round a man down), watch,
  help (`tend` beside the man down), back away (a gun), carry on (a breath). Back after a calm time
  (20-90 s, by nerve), a look round, then his spot and chore; shaken an hour of the clock (starts
  sooner, more afraid). Moods ALARMED, WATCHING, RUNNING. `go_to` drops it (an act's errand) and for
  60 s after, unarrived, it won't walk him off to look. The hat shot and a gun on him stay immediate.
  **The runner** (townsfolk step 6, #1040; `FetchHelp`, `src/people/fetch_help.gd`, `tests/test_runner.gd`):
  a man down in sight, a calm (fear under nerve) dutiful (0.6+) man who isn't the doctor decides `run`
  if `FetchHelp.claim` gives him the event (one runner a man down; not if one of more duty is still
  looking, or the doctor saw it); shots still going, he waits till they stop (`_run_later`); a second
  who'd have gone helps. `errand_for`: alive, the doctor (`ValleyFolk.doctor_where`: himself if out,
  his book door if in); dead, the law (`nolaw.deputy`: Harlan if any folk saw him within the clock
  hour, `harlan_at`, else the doctor; no deputy, nobody). He runs (RUN), follows a moving man, tells it
  at 2.2 m (`say_line`: shot only if he heard one, breathing if he was); the doctor's call: `BAG_BEAT`
  2 s, `ValleyFolk.call_out` (state `called`: his day waits), out of his door at `DOC_WALK` 1.9 m/s
  (`CivilianBrain.walk_speed`) with the bag model in hand, `tend` beside the man `TEND_FOR` 240 s
  (one sat up again, `LOOK_OVER` 14 s), a word on how he is (`doctor.tend.*`), then he's got home and `call_over` (back
  to his block). **Knocked cold and home** (#2230, `tests/test_hurt_man.gd`): a man hurt while out knows it as he comes to
  (`CivilianBrain._hurt_unfelt`), gets up, and `came_round` has him sit where he is till the doctor's seen him (`WAIT_DOC`
  if he's sent for, else `SIT_FOR`); `send_home` puts him home for the rest of the town's day (`home`, `_keep_home`: his
  blocks `kept_out`). One who can't stand is moved there only once nobody sees it (`CARRY_UNSEEN`, `seen_man_at`). The bridge's `read fetch`: the events (shot, ran, told, left frames,
  the route's m) and the log.
  **The town's news** (townsfolk step 7, #1051; `TownNews`, `src/people/town_news.gd`, `tests/test_town_news.gd`,
  `tests/test_town_news_valley.gd`): `records` the truth (Events.noise gunshots and their maker within 15 s / 30 m are one;
  `deed` hit/kill and a fall or death near it set whom and what); `versions` per person id, filled only by his
  CivilianBrain (`heard`: shots, who only if he saw him fire, first = who fired the first shot he saw; `saw_down`:
  whom, dead), a body still lying found by anyone who sees it within 25 m (`_found_step`), the dead's own erased.
  Telling: two calm men within 3 m, 6-10 s, the biggest piece the hearer lacks, one in three a slot wrong
  (`_go_wrong`: first swapped, shots ±1, who or where dropped); two on the book in one house each clock hour;
  the runner to the doctor (`hand_over`). `overnight` at the town's day turn (`ValleyFolk._news_turn`): size 0.5+
  to everyone as told, small told news fades; StoryState `news.yesterday` (calendar kind `uneasy`), `news.harlan`
  (`view_of_harlan`: stopped_a_killer / shot_a_man / split), `news.dead.<id>`. Story records (an act man's shot)
  travel but don't set the day and aren't spoken (`to_say`). The folk's talk says a calm man's own version once
  (`line_of`). **The words are the town's script's** (#1144, `TownScript`, `src/people/town_script.gd`): `docs/scripts/town.json`
  copied to `config/town_script.json` (docs/ is hidden from Godot; `tests/test_town_script.gd` holds them equal: edit the
  script, then `cp` it); `pick(ids, seed, slots)` the first id with words, a wording by the speaker's seed, slots
  {who} {whom} {where} {shots} {teller} ({Whom} the subject, "I" from the man himself); a wording's `need` (#1529) the
  version's facts it says (`pick`'s `facts`, `TownNews.facts_of`: `cleaned`, `off_<id>`, `off_me`); `line_of` a head line (`news.<kind>[.you|.nobody]`) and tails, FetchHelp's
  `run_doc`/`run_law`/`runner[_dead|_you][.shot]`; the built strings only a fallback. **The dead taken away** (`ValleyFolk._dead_step`, data `dead`): a day man dead,
  seen (`known_down`) within 0.75 clock h, else from 06:00 next morning, the undertaker called out to him, the
  body to the undertaker's once you're off it (`to_undertaker`, `death.<id>`); Earl keeps No Law's way. Bridge `read news`.
  **A shove is news** (#1272, `_rough`): Harlan's shove or kick is a record `what` rough (`rough` true; never merged
  with shots: `_record_near`/`_record_heard`/`_record_of` skip it), held by the man it was done to and each townsman who
  saw it (within `ROUGH_SEEN_M`); kind `rough`, size 0.2 (told on; only told, it fades overnight); not told nor said to
  your face for `ROUGH_TELL_S` (30 s, `_too_soon`); `news.rough[.you|.nobody]`, `{whom}` "me" from the man shoved.
  **The law's verbs** (#1433, `docs/briefs/law-verbs.md`; `TownLaw` `src/people/town_law.gd`, `ValleyFolk.law`, data
  `law`; `tests/test_town_law.gd`, on the social lab's tokens): **an arrest answered** (`Events.person_arrested` by
  Harlan): `TownNews.law` (a `rough` record with `law` the verb, kind `law`, 0.35 told on; `grave`, the town holds him
  a shooter (`held_shooter`), `LAW_GRAVE` 0.6: the town's overnight; rough records never make `news.yesterday`),
  `news.arrest[.shooter|.you|.nobody]`; regard `arrest_shooter`/`arrest_man` for who saw it, `arrested_him` for him;
  the `speak` nearest calm witnesses `react.arrest` (TownBarks `law`: shooter/man) via `_later`. A scene's man
  (`SceneHold.answers_for`, an act's: Kett, Cody) is the scene's. **The jail** (merge 2): a bound man told to come
  (`_bound`, from the arrest) within `jail_in_m` of `jail_door()` (TownDrunk's too) goes in (`jailed`): a townsman
  out of the world on the book (`_gone`, `kept_out` each block in `step`, the lab's `place_all` puts him `in:jail`),
  any other man on spot `jail_cell` (the jail spec's `cell_1_bunk`), meta `kept` (PlayerWounds' G skips him), `follow`
  off. `kept` (key -> since, why, whom, name, folk) saved in the folk's save (`law`); bodies in cells aren't; a man who
  dies is off the book (`_on_died`). **Let go**:
  G within `let_go_m` of `jail_cell_door` (ValleyFolk is a `shout_takers`) or E at a bound man (`claims_use`, acted on
  in `step`): `OutlawBrain.let_go` (walks `walk_off_m` off; out of a cell he's put at the jail's door). News
  `jailed`/`let_go` (a man out of the world holds it himself), regard `jailed`/`jailed_him`, `let_go_shooter`/`let_go_man`
  /`let_go_him` (`TownRegard.done_to` when he's out of the world), `react.jailed`/`react.let_go`. **The drunk tank**
  (merge 3): `drunk(man)` (a townsman `drunk_after_h` into a `drink` block, not Sarge or an act's; meta `drunk` overrides);
  G at him (`drunk_in_front`: the badge, no gun out, `faced` within `lead_m`, and the man you're looking at: `looked_at`,
  nobody on his feet nearer the middle of your view, #2230; a thief and a fighter the same) `lead`s him (`_led`, state `called`,
  `walk_behind`; G again or `lead_lost_m` off: `stop_lead`); at the door `tank`: news `TownNews.bar(&"jailed_drunk", .., whom)`,
  regard `jailed_drunk`/`jailed_drunk_him`, `tank.jail` and `react.jailed_drunk`; on `kept` (why `drunk`, `until`
  `sober_until()`), `sleep_off`; `sober_step` (step's, the lab's place_all) frees him at the hour; let go frees him early.
  Sarge stays TownDrunk's but uses `faced`, `walk_behind`, `sober_until`, `sleep_off`, `hearers`; his answers keep
  regard and the day's first news with no line left (`ANSWER_DEEDS`, #1429). **Look away** (merge 4): a townsman's
  shove/kick at another (`TownNews.is_fight`: not Harlan's, a scene's or an act's) is `TownNews.fight` (a `rough` record,
  `fight` true, kind `fight` 0.2, `fight_of(a, b)` the same within `SAME_S`; `news.fight`); with the badge on and Harlan
  within `look_m`, `crime(r, harlan)` opens a window (`_windows`); a shout (`Events.shouted`), a deed of his at either man,
  or `between_m` of either answers it; `look_s` left, `looked_away`: `TownNews.law(&"looked_away")` (the wronged man holds
  it), regard `looked_away` (him `to_him`), `react.looked_away`. The lab passes Harlan in (`crime`, `look_step`).
  **Small happenings** (#993, `TownHappenings` `src/people/town_happenings.gd`, `ValleyFolk.happen`, data `happen`;
  `tests/test_town_happenings.gd` on the social lab's tokens; lab `experiments/happenings/`, `each_way.txt`): each town
  day `plan` (seeded by run and day) puts at most `max_a_day` at hours the day's book casts (`_cast_from_book`), cast
  from who's there (`is_free`), never under a scene (`_free_to_start`); idle, `step` is one check. **A dispute**: two
  men whose people.json `ties` clash (`owes`/`enemy`) or both at a drink (`over`) are `called`, face off, a
  `happen.<over>.<stage>` line each `say_s`, heat over `rise_s`; G within `word_m`, a head shake (HeadGesture),
  `between_m` of the middle: `settled`; a draw within `gun_m` or hands on either: `cowed`; a nod eggs it on; at its
  height `end_odds`: walk (`quarrel`), a shove or a fight (`_shove`: Events.deed and `take_push`, the town's fight and
  TownLaw's window). News `TownNews.happen` (kind `happen` 0.25; `news.happen.<verb>[.you|.nobody]`, slot `{over}`).
  **Trouble you step into** (#2038, `TownTrouble` `src/people/town_trouble.gd`, `happen.trouble`; data `happen.pester`,
  `happen.fight`, `happen.word`; `tests/test_town_trouble.gd`; bridge `experiments/happenings/quick_word.txt`): two more
  kinds on the same plan (`odds`, `hours`, the book's cast, `max_a_day`, never under a scene). **Pestering**: a man of
  `temper_min` at a drink by one of `women` closes in and talks at her (lines turn about); at stage 1 she moves off
  under `stays_nerve` (he follows) or stays and says so; the barkeep calls across; left alone, `off_nerve` and she sees
  him off, else he shoves her. **A fist fight**: square off `square_s`, then a `punch` each `swing_s` (the hotter man
  oftener), a ring of the nosy (`crowd_max`); a man past his `blows` goes down, up again and off to the doctor's
  (`_to_doctor`); the winner in `fighters` today, G takes him (`fighter_in_front`). Both settled by a shake or standing
  between, cowed by a draw or hands on; news verbs `pester`, `pester_stopped`, `fist_fight`, `fight_stopped`; the man
  stopped or beaten keeps a grudge (`hp.grudges`, saved; `friction` reads it as `grudge`). **The quick word**:
  `options` the lines for the happening nearest (none: "That's enough."), `word` a deed (order, calm, threat) to its
  nearest man and his answer (`answer_of`: temper, nerve, drink, fear/respect/liking, heat, words said, a roll against
  `mind.at`): backs off, mouths off and goes, mouths off and stays (cools), escalates (`escalate`: a hand to his gun,
  a swing, a shove at you; a dispute comes to fists). The player's side is `QuickWord` (src/player).
  **Asked** (#2206, the long run: people start things with you). **A man who won't go** (`stay`, data `happen.stay`):
  the man at the counter and a man drunk in the room (`_stay_cast`: TownLaw's `drunk`); planned after the four and
  outside `max_a_day`, late (`hours.stay`). The barkeep tells him he's had his last; with the badge on and Harlan in
  the room he asks him across the bar to see the man out (`happen.stay.ask`, once; a nod or a shake given facing the
  barkeep is the answer). Seen out by the word ("Get out.", a drunk man's answer), a shake at him, hands on him or a
  gun, or G (the drunk tank): the barkeep's thanks, and asked, TownManners' `kindness` (a glass a later day). Left
  to its height the barkeep sees to it (MannersAct `put_out` at the man; a `hot_temper` man goes only once shoved).
  The man stays `in` at his drink the whole time (G can take him). News verbs `seen_out`, `put_out`. A woman
  pestered asks the deputy herself from stage 1 (`pester.ask_m`). Whatever's asked, the keys that answer it go on the
  screen with it (`tell_keys`, data `word.keys`, #2230). A shake counts only at one of them (`TownLaw.faced`); a man's
  climb-down waits for his own last line (`CLIMB_DOWNS`, `_mouth`); `<line>.by.<id>` is a man's own wording of a line. Asked and it came to its end with Harlan standing
  by: regard `stood_by_him`, the asker's alone. `hp._say`'s last argument is who a line is said to when that isn't
  the man it's about.
   **Payday and the town's money** (#2206; `TownMoney` `src/people/town_money.gd`, `hp.money`, data `happen.money`,
   `happen.payday`; `tests/test_town_money.gd`, `tests/test_payday_valley.gd`). **The payday men**: nine more of
   docs/story/people.json's people in `people`, each a row out of town or at home on an `ordinary` day and at a chair
   of one of the bar room's tables on a `payday` (`set.tables` {id: [x, z]}: FolkRoster binds `table_<id>` and its
   chairs `chair_<id>_n|e|s|w`; spots `tab_*`); their faces are stand-ins from the twelve models. Their talk
   is fourteen overheard exchanges (`heard.*`, `if day: payday`). **Money**: cents a man (`pocket`, `start`), `wages`
   at `pay_h` on a payday (`step`), `debts` [{who, to, cents}]; it moves only by `move`: a debt paid, a pocket picked
   (`took`; back from a jailed thief), a drink paid the `house` every `drink_h`. **A payday's plan**: `max_a_day` and
   `odds_x` of its own, and `debts` of the debts a man paid today owes are asked for (a due dispute `with` its two,
   when `book_together`). **A debt quarrel**: the one owed opens (`happen.debt.N`), the one who owes answers
   (`happen.debt.owes.N`); with the deputy within `ask_m` after `ask_s` the one owed asks him (`happen.debt.ask`,
   `{sum}`); T's first offer is `pay_up` ("Pay the man.", to the debtor): backing off or mouthing and going, he pays
   what his pocket holds (`TownTrouble._pays`: `happen.debt.pays[.sour|.part]`, `.broke`, the thanks, regard deeds
   `got_his_money` and `made_to_pay`, news `paid_up` with `{over}` the sum); paid off, the two are `quits` and the
   card's `owes` tie is no quarrel again. Asked and left to its height: `_stood_by`.
  **The saloon's last hour** (#2238; `TownLastHour` `src/people/town_last_hour.gd`, `hp.last`, data `happen.last`;
  `tests/test_last_hour.gd`). Planned with the day, on its own seed, so the evening's draws stay as they were. **Something late,
  every night**: one of `late` (stay, dispute, cut) in `late_h`, the first the book can cast, marked `late` in `due` (outside
  the day's count); its men not there at the hour, `_due_step` tries the others (`then`) till `until`. `due` runs on
  `night_hour()` (25.5 is half past one). **A cut for it** (`cut`): a man who owes at most `most` and the man he owes, at the card
  table between hands or at the bar, cut a deck, high card: the debt gone or doubled (`TownMoney.cut`), the pack and the two
  cards drawn on the wood; broken off, it stands. By `cut.odds` one more as the table breaks up. **Closing**: the last call,
  an answer, time, and the bar shut (`last.shut()`, BarService's `bar.shut`), then you told if you're the last; not on the
  murder's night (TownDirection's 3.7 shuts it). Speech's `happening` takes "cut" and "closing". **Dusk**: who's on Main Street
  from half past six to half past eight is the day blocks' own (the liveryman's pipe, the smith at his door, the store's
  wife on her bench, the bank clerk on the hotel's steps); a changed block is checked by the same test.
  **An appointment**
  (#1941, #2206): within `happen.foretell.before_h` of a planned debt's asking the one owed says so, with the
  sum and the hour (`_foretell_step`, `hour_words`; the line `happen.debt.means` needs `planned`, Speech's
  source `speech_planned`: one of today's `due` still before the speaker). **Stepping between** two men counts
  only once you've been off their ground since it began (`stepped_in`; a quarrel begun where you stood goes on).
  **A theft** (`pocket`: a man at a drink; `goods`: the storekeeper's walk): `took` (who saw the thief holds it; the
  owner by `notice`, never drunk; a cry; Harlan by: `law.crime`), unseen `missed` later (`happen_to`, who blank), a
  holder `tell`s Harlan within `tell_m`; known, G at the thief (`thief_in_front`) is `TownLaw.take` (arrest answered,
  walked in like a drunk, `jailed(.., "theft", until)`); G again `stop_lead` lets him go; `on_law` back: the owner's
  `jailed_thief`/`let_go_thief`, the thieves' tally; let go or got away: `bold_thieves`, planned again (`again_odds`).
  Saved: `thieves`, `history` (FolkSave `happen`).
  **Regard and the barks** (townsfolk step 9, #1152; `TownRegard` `src/people/town_regard.gd`, `TownBarks`
  `src/people/town_barks.gd`, `tests/test_town_barks.gd`, `_valley`, `tests/test_answers.gd`; bridge `read regard`): each man's trust, fear,
  liking, respect of Harlan worked out when asked from his own `view_of_harlan` and StoryState facts (data `regard`:
  `view`, `facts` with `all`/`who`/`split`), and what he saw Harlan do himself (#1167: `deeds`, from Events.deed
  and a won pot, `saw_harlan`; `fired`, his versions with Harlan firing and nobody down; kept in the save); band afraid / warm / wary / cold, the town's the average. Within
  `show_m` a calm man at his post who sees you shows it (`CivilianBrain.show_regard`: nod, look_away, turn, clear;
  the head through `FaceGaze.nod`). The barks: town.json lines with an `if` (`on` pass / react.* / undertaker;
  keys in TownBarks' head), `fitting` most specific first (`specificity`), `pick` with the limits (once a day a
  person, `once: ever`, no line another said within `same_line_s`), one at you a group (`blocked`/`block`/
  `clear_far`; again after `group_again_s` if you stay, #1184). Ctx `grim` (#1529, `TownNews.grim_near`: a man shot
  within 40 m in 600 s) drops the idle `pass`/`chat` lines (`TownBarks.idle`: no news key in the `if`). A man awake on
  the floor isn't a man down (`TownNews.not_down`); the news names a road out of town (`FetchHelp.road_name`). `_talk_step`: his news, else No Law's set (wins;
  the same limits; from `near_m`), else a `pass` bark (from `bark_m`). `_chat_step` (#1184, data `chat`): two calm
  day men by each other in your hearing: a `chat` line, a `chat.reply` a beat on (`_later`; none if the first's gone). A `talk` with nobody near
  waits looking about (`SpotChore.alone_s`); a round moves on after `chat.alone_s` (#1230).
  **Heard twice** (#1426): the hearer remembers. `TownBarks.heard` (saved with the folk) holds, per hearer, the keys he
  heard this town day (`key_of(id, text)`; news `news:<rid>` and its words); hearers are `hearers_of` (the folk's
  `FolkDayBook.hearers_of`: Harlan and calm men in within `hear_m`, 12 m). `pick`/`words_for` take the next wording
  nobody near has heard, else nothing; script-said lines go through `words_said` (`must` for a word said every time:
  the bar's round); CardGame._say the same. News: `news_fresh`/`hear_news`; a teller tells one item then waits
  `TownNews.TELL_GAP_S` (45 s real, `paced`/`began_telling`). The lab's `heard_twice` checks it (0 over 20x1000 days).
  **Things to listen to** (#1293; `Overheard`, `src/people/overheard.gd`, data `overheard`; `tests/test_overheard.gd`):
  two or three men by each other hold an exchange of the town's script (scenes `heard.*`: lines sharing an `ex`, each
  `who` to `to` with a `delivery`, cast by person, tagged with a people.json `place`; `TownScript.exchanges()`). It
  starts with its cast in play, calm, at spots carrying its place (`tags_of`, data `tags`) and within `talk_m`, you
  within `start_m`; its first line's `if` (`on: heard`; hour, day, fact, regard, once) asked of the opener
  (`TownBarks.holds`). Lines go out as `Events.overheard(speaker, text, info)` on the physics frame (`flush`):
  `info.clarity` by distance and walls (`clarity_at`, Sight), `to`, `delivery`, `exchange`, `line`; FaceSpeech moves
  his mouth; `PlayerWounds._on_overheard` shows it on its own line, words dropping out below `full_at` (`garbled`).
  One begun (a line said) isn't held again that town day (`heard_day`, in the save; #1325), never-heard first;
  `max_at_once` counts only those within your hearing (`_near_running`). Stopped by a shot, your
  shout, a man of it not calm or saying something else (`ended`: why); stood at their elbow one may turn to you
  (`heard.you`). The card table's are started between hands (`CardGame.between_talk` -> `table_break`), the band's
  between tunes. The one-line `chat` goes out the same way (`murmur`). Bench: `experiments/overheard/` (run.py: what
  you hear in four game hours at the bar, the back table, the porch, the store's walk, walking the street, the livery,
  the hotel's porch; `why_not` says what stopped each). **The social lab** (#1423, `experiments/social_lab/`, its README): these minds (the day
  book, the news, regard, barks, exchanges, Sarge, StoryState and Missions) run with no scene on tokens for thousands of
  seeded days, every rule checked; the chronicle, encounters, line coverage and the line demand list; `tests/test_social_lab.gd`. **By day** (#1325) the street's company gather where their
  exchanges are: the store's walk and benches by morning (the preacher stops there 8-10), the livery's doors 13-15 (the
  smith at `livery_post`, tagged smithy too), the hotel's porch from three, the saloon's walk at five; a man mid-exchange
  stays on his leg up to `EXCHANGE_HOLD_S` (ValleyFolk) to finish it, and the one-line chat leaves alone the men
  of the exchange about to start. Walking, a man rises at most `STEP_UP_MAX` in a step (HumanBody, else it's in his way). **A shove answered** (#1272):
  the man shoved always knows it (even from behind), turns (`show_look`) and speaks up; everyone who saw it looks, the
  first `ROUGH_SPEAK` (2) by distance say `react.shove` (`CivilianBrain._saw_shove`); one shove seen turns a man cold
  (data `regard.deeds.shove`). Bark ctx `indoors` (a hall spot, at home, or in the saloon room): `react.inside` is out of
  doors only. Measured by `experiments/answers/` (its README: the table, verb by verb). Reaction's
  stages call `brain.bark` (ValleyFolk.bark_for); the undertaker's at the body (`_undertaker_says`). Pools in data
  `barks.pools`.
  **The bar** (#1292; `BarService` `src/people/bar_service.gd`, `ValleyFolk.service`, group `bars`; dials
  `config/drink.json` `_bar`; `tests/test_drink.gd`): `order(player, kind)` (whiskey, beer, bottle, round) answers
  at once (TownScript `bar.*`, said every time, scene `saloon`): a gun out, past `cut_off`, short of money: refused
  in words; else paid from the purse and poured (CivilianBrain bit `pour`: his hand to the nearest kit bottle of
  the drink, `GlassProp.set_litres` down by `pour_l`, into a kit glass `spot_before` you; beer from the tap; the
  bottle moved before you). Empties on the bar `collect_s` he takes away; a glass of his broken: `bar.broke`.
  Answers: `bought` (his regard), a round (`toast` bits, `bar.round.thanks`, regard `round`, TownNews `bar`
  round), the deputy (`bar.deputy`, news), you drunk (`bar.drunk`, regard, news), alone at the bar (`bar.alone`).
  SaloonRoom's glass on the house is a real one (`give_glass`). Bridge `drink bar` stands you before him.
  **The saloon as a room** (townsfolk step 10, #1157; `SaloonRoom` `src/people/saloon_room.gd`, data `room`,
  `tests/test_saloon_room.gd`; bridge `read room`): saloon B's bar room (`room.hall_rect`, #1230; the night's
  people at its spots: `bar_far`, `bar_near`, `room_talk_a/b/c`, `room_bar_end`). `mood` 0-1 once a second from who's
  in, their drink (hours at a drinking spot), the band sounding, the night (`nights`: bold / after_murder /
  sheriff_dead, else the day kind), the town's band of Harlan while he's in, times the calm share of the room and
  the climb back after trouble; `mood_name()` hushed / tense / calm / lively. The director (`_hand_out`, a `gap` by
  the mood, `again_s` a bit a man): `start(bit, id)` gives a man who `can_do` (calm, at his chore, may speak, no
  band player) a bit his brain does (`CivilianBrain.start_bit` / `_bit_step`: laugh, grin, toast, lift, cough,
  stretch, hail, wave, nod, glass; cut the tick he isn't calm at his chore, `cut_bit`); lines by
  `ValleyFolk.room_line` (the barks' rules; town.json scene `saloon`, `on` room.toast / hail / leave / answer /
  glass); sounds (`_sound`: SynthSounds stand-ins `laugh_0-2`, `cough`, `glass_down`) at the man, logged
  (`log`, `sounds`); a laugh only with company (`company_m`), the drunker likelier (`by_drink`, `_pick`); under them
  the murmur (`murmur`, RoomMurmur in src/audio, #810). An act may hold the floor (`held_by`: no bits handed out) and ask `answer_joke` (#810 step 2; `sees_man`: one ray head to head); a laugh's second man's own table grins at him. Events: a man come in hailed, a man going "Night, all", you in: warm a hail, cold `drop`
  (`CivilianBrain.quiet`, glances), the barkeep's glass (`_glass_step`). The hush (`trouble`: Events.deed of
  `trouble.deeds` or a shot in the room): men who sensed it are Reaction's; the rest `CivilianBrain.show_look` after
  base + per_m x d + nerve; a man with dial `ducks` (the pianist) gets Reaction `hush` and hides `DUCK_CALM`;
  `hush_log` each man's seconds to his turn. The band (`config/band.json` `shaky`): two wrong notes
  (`Band._wrong_notes`), the start again the piano alone and the hurried render `fast_s`. SpotChore `directed`
  (its own laugh break off), `glass_up`; `FaceLife.mirth`; `FaceGaze.tip` (a head tip kept over speech's nods).
  The clock read every 0.5 s (`block_now`, `block_key`): his block begun while you watched (or a jump
  to within `walk_in_h` of its start while he was settled) and he walks: out of his book place's door
  (`door`: the place's way), to his spot or in at the next door, by the folk's own `places`
  (ValleyTown.add_ways onto a new Waypoints, ~560, plus the data's `nolaw_*`); a jump past and he's
  there at once (`_place`). **Nothing in view**: he comes out of a door only when you can't see it
  and goes in only once you can't see him (`seen`: the camera's frustum, nearer than the book's
  `seen_m` 120 m, no WORLD between; waiting `_due` behind it, or at the door; `GONE_ANYWAY` 240 s only
  out of sight); `view_log` logs every body in or out with whether it was seen (the test's probe).
  **BookLights** (`src/people/book_lights.gd`, a greybox stand-in for art's fronts): each building in
  anyone's day gets a window beside its door lit after dark (`book.dark`) while someone's in at a
  `lamp` doing, and chimney smoke while someone's at a `smoke` doing (`book.doings`). A CivilianBrain
  at his spot (`go_to` a new one), the card players held in their chairs by **`SitChore`**
  (`src/people/sit_chore.gd`: within 2 m of a free chair, free, wanted: Seating.sit_step; trouble or
  sent off: up out of it). Built while the valley loads and kept out of the tree (TownLife's riders,
  #488): ~4.3 s the first time a process builds these models, ~12 ms a man after. Tonight: the barkeep
  17-3 (the saloon), the miner 19-1.5 and the drifter 19.6-2 (the hotel), the rancher 19.3-1 (Back
  Street), Earl 19.5-2 (round by the corner door), the band's fiddler and piano player 19-1.5 (#799, `plays`: PlayChore at
  their spot); by day the townsman, the loudmouth and the undertaker on their
  walks. **The regulars at the cards** (#1427; `tests/test_card_regulars.gd`): a block with an `if` (StoryState facts,
  as the calendar's) counts only while it holds (`block_now`; else the block before runs on). Once Earl's at the
  undertaker's (`nolaw.earl`), the miner walks from the bar to `card_s` at 20 (19 on payday) and the loudmouth to
  Earl's `card_w` at 20.25 (not on his uneasy nights or Sundays: home); the drifter `card_e`, the north chair
  Harlan's; the rancher stays at the bar (his sheet: no cards). CardGame `men`: the miner careful, the loudmouth
  a bluffer. No Law's night keeps the south and north chairs for you and the stranger. `report()` (state, block, book, where, seated; `_day`: number, kind, the windows and smoke);
  Prof `valley_folk`; valley_bench spot `saloon_room`.
  A man with `act` (No Law's Cody and the stranger, #773) has no hours: prebuilt with the rest, the
  act `take`s him (no brain) and `release`s him. A dead man stays (state `dead`); `send_off(id)` walks
  a man home for the rest of his block (`kept_out`). It starts No Law's murder (`_maybe_murder`,
  `start_murder`; src/moments). **CivilianBrain**'s lines: a man's no closer than `SAY_GAP` 2.5 s
  (but fire, thanks, his chair), a shot's cry `CRY_SPREAD` after it, kept back if another just cried,
  never another man's line of the last 4 s; `hush(s)` (an act's quiet); a gun drawn within `GUN_SEEN`
  9 m that he sees: uneasy, a line (`gun_out`), his eye on the man; SitChore's man whose chair went
  from under him says so once he's up (`chair`).
- **`CardGame`** (`src/people/card_game.gd`, #766, No Law step 2; data `config/card_game.json`, rules
  **`Poker`** `src/people/poker.gd`: cards 0..51, `score`/`compare`/`name`/`discards`;
  `tests/test_card_game.gd`): ValleyFolk makes one at the set's table with its four chairs. Five-card
  draw among whoever's sat and fit in them (`sat()`: a conscious HumanBody, or the player), two or more
  with a man among them: shuffle, ante, deal (the men deal in turn; Earl the cheat deals himself one
  off the bottom `cheat.odds` of his deals, `cheated`), a betting round, the draw, a second round, the
  showdown (`hand_done`), between; the men bet by `Poker.strength` and the data's `play`, say lines
  (`lines`, `by` a man; `say_chance`, `say_gap_s`; Events.spoke), reach for the deck and the pot
  (`reach_to`) and watch whoever's turn it is (`FaceLife.attend_to`). You're dealt in from the next
  hand after you sit at it: your cards face up before you, on your turn a nod calls/checks and a shake
  folds (HeadGesture), waited on `you_wait_s` (10 s, told at 3 s left) you check or fold to a bet; prompts by PlayerWounds.say (what a call costs, the pot, your chips). Stops
  (`interrupted(reason)`, the cards left lying, the pot riding): a shot within `stop_on.shot_m`, a blast
  within `blast_m`, any man of the hand out of his chair (`up`: kicked, his brain's trouble), an act's
  `interrupt(reason, hold)`; deals again after `resume_after_s` calm with two sat, unless `hold`; you
  standing only folds you. Cards and chips are stand-ins (two MultiMeshes, faces Label3D text), not
  drawn past 40 m. `speed` runs it faster (tests). Bridge `cards [wait N]`; Prof `card_game`;
  valley_bench spot `card_seat` (you sat in the north chair, the game going).
  **The real game** (#1294; `tests/test_card_play.gd`): the cards, chips and coin are `PlayingCards` (an 1880s
  deck, a card face down is the card turned over; the MultiMesh's custom data the face); your cards lie face
  down till you lift them (`lift`, PlayerCards) and are turned up only at a showdown. Your play: `you_call`,
  `you_fold`, `you_raise(n)` (1..`limit()`, the round's; `you_more`), at your draw (`you_drawing`) `you_mark(slot)`
  and `you_draw()` by `draw` (`most` 3, four keeping an ace: `Poker.can_throw`; out of time, what's marked). The
  men: `Poker.equity` (their own cards against hands dealt from the 47 they can't see, everyone drawing as
  `discards`) queued after the deal and the draw and worked `odds.per_frame` deals a frame (`_work_odds`, `odds`,
  `share_now` against fewer); `decide(nature, share, ...)` (static, `natures`: careful, reckless, bluffer; `men`
  gives each his and his tell); `tells`: the chips man's hand to his chips while strong (`strong`, `tells_shown`),
  the bluffer's eyes on you while he's bluffing (`_bluffing`). Silver beside each stack (`coins`; yours your purse's
  dollars). Bridge `cards lift|call|fold|raise N|mark S..|draw [S..]|turn [S]`.
  **The table answers you** (#1279, pillar 6; `tests/test_card_answers.gd`): fire on your turn raises
  (`you_raise`; on a hand under `call_at` it's a bluff, `_you_bluffing`), G sat there calls a cheat on the
  man you face (PlayerWounds `_at_cards` -> Events.shouted `cheat` -> `accuse`: true if he's `cheat.who`
  and dealt from the bottom this hand or the last). Each verb gets a line at once (`lines` `you_raise`,
  `you_call`, `you_fold`, `you_win[_quiet]`, `you_lose`, `bluff_called`, `caught`/`cheat_seen`,
  `accused`/`accused_seen`, `you_up[_ahead]`) and `you_did(verb, info)`: ValleyFolk `_on_table_deed` ->
  TownRegard (`saw_harlan(..., known)`: the table's men keep it whatever their Senses saw; the accused
  his own `caught_him`/`accused_him`) and TownNews `table` (`TABLE_NEWS`: a pot, a bluff shown up, a
  cheat called; a `rough` record with `cards` the verb, kinds `cards`/`cheat`, lines `news.cards.<verb>`).
  No Law's night the same way (#1284): `TownNews.night` (`NIGHT_NEWS`, kind `night`, `news.night.<verb>[.you]`).
  It starts things: `invite` (you stood within `invite.m` `after_s`, a chair free), `needle` (the hand
  after a pot of `needle_pot`+). Bench: `experiments/answers/` (the table's verbs).
  **Your cheat** (#1483; `TableCheat` `src/people/table_cheat.gd`, data `you_cheat`; `tests/test_table_cheat.gd`,
  `tests/test_card_you_cheat.gd`): the deal goes round to you too (`you_deal`); reload (R, X) held (PlayerCards
  `_table()`, `force_cheat`; bridge `cards cheat [off]`) through your deal deals your last card off the bottom, at
  your draw palms one (`you_cheating`, `_pairing`: a card pairing your best). `_you_cheated(form)`: each man at the
  table and anyone within `far_m` (`_onlookers`) sees it only if his Senses `sees` you, then `TableCheat.chance` (his
  eyes' angle to your hands, `light_on` you, distance, his `eye`/`drink` row, the form's `hide`, your drink);
  `last_cheat` (chances, noticed, rungs, answer). Seen, `_answer_cheat`: the hardest of `TableCheat.rung` (temper,
  his brain's nerve, the pot, his TownRegard warmth, times caught) answers: look (`_glare`), `cheat_word`, his hand
  thrown in, the pot back (`_pot_back`, each seat's `paid`), called out loud (Events.shouted `cheat`), a hothead's
  hand to his hip (`gun`: `gun.temper` and `gun.pot`; Relations `cheated` when he has a ladder); a second man backs
  him. `you_did` `cheat` (unseen: nothing) / `cheated` -> ValleyFolk: TownRegard `cheated` (each who saw, to him),
  `cheated_told` (loud: the table and who sees you), TownNews `table` `cheated` (held by who saw it; loud, the room
  too; lines `news.cards.cheated[.you]`). `refuses` (ValleyFolk.refuses_you, TownNews.caught_cheating within
  `refuse_days`): sat with such a man you're not dealt in (`refuse`, `you_did` `refused`).
- **`ShotHoles`** (`src/people/shot_holes.gd`, #1495, #1274's row 10; data `room.hole`; `tests/test_shot_hole.gd`,
  `tests/test_shot_hole_news.gd`): a ball of yours in a wall of saloon B's room (Events.bullet_hit, its `shooter`
  now on member hits) is a TownNews `hole` record (`hole`, `rough`; `holes` a count, `n` the normal, `whom` the man
  nearest its line, `keeper`): `saw` versions for the men who see you fire. `room_step` (SaloonRoom.step, once a
  second): a man in the room who sees the hole (`sees_hole`: `see_m`, `front`, one ray) holds it `found`
  (TownNews.found_hole: nothing but the hole); the keeper holding you did it keeps TownRegard `holed_wall`; from the
  next evening, you within `hear_m`, the nearest free holder tells it (`point` bit, CivilianBrain: eyes and a free
  hand to the hole for `point_s`, then you), what he lacks made up (TownNews.guess: `guess_who`, `guess_whom`,
  `nights` back), once a hole a night (`told`, saved). TownNews' wrong slots for a hole: who, whom, `day`
  (`_hole_wrong`); lines `news.hole[.mine].you|who|whom|nobody` ({when}: `night_of`). The wall's hole is the
  structure's own save. Lab verb `shot_the_wall`; bench `hole` (`ans_wall`, `ans_hole`).
- **`CompanionBrain`** (`src/people/companion_brain.gd`, #843, No Justice step 1; data
  `config/companion_joe.json`; `tests/test_companion.gd`): Joe, the one full companion. An
  `OutlawBrain` (variant D and the trial's fixes, "D+") on your side: `follow_man(player)`;
  `Relations.friend_nodes` holds you, so your deeds (a gun on him, "Drop it!", a stray ball) are never
  against him. Your fight is his (you shoot at an armed man, or one shoots at you: `side_with`), and
  theirs is his: `OutlawBrain._start_fight` takes on the man's `CompanionBrain.allies_of` within
  `ALLY_REACH` 60 m, and Joe's shots add to that man's pressure on him (`DRAW_EYE`). Never gives up
  or runs (`_go_to_ground`). Leaves you your man (`yours`: one you hit in the last 3 s, or hurt and in
  your sights); in your sights he'd rather another. Out of your line of fire (`line_offset`: within
  0.9 m of it for 0.35 s, he steps 1.8 m aside; in a fight `line_width_fight` 1.8 m, `line_reach_fight` 70 m).
  **Your balls at him** (#1116, #1524): he turns (`turned`, "Then I stop you.") on `you_turn_after` 3 inside 20 s,
  a ball in him counting `you_hit_weight` 1.5, one by him (`you_near_m`) 1; but only balls fired AT him: a shot
  whose line went by a man in the fight (`_line_by_a_foe`, on `Events.shot_fired`) is a stray, and so is any near
  miss in a shared fight (`in_a_shared_fight`): a word (`watch`, `your_shot`) and out of your line, never counted.
  Turned or not, he never fires into a man who's down (`_can_shoot_at` checks `_done_with`). **A man's turn** (#1848,
  `turn_toward(point, delta)`, called each tick it's wanted: his eyes and head at once by FaceLife's `attend_to`, his feet
  after `turn_delay_s` past `turn_deadband_deg`, at `turn_dps`): standing by you he faces you; the No Justice acts turn him
  with it. **Giving way** (`_give_way_step`, held or not, off by `give_way = false` or in a fight): you walking at him
  (`give_m`, `give_speed`, `give_lane_m`) he steps to the clear side of your way, else on ahead and aside (a doorway).
  Calm, he walks behind you and to one side
  (`follow_spot`; the town's ways when stuck) or waits (`told`: G with him in your view,
  `PlayerWounds`). He calls what he sees (a man to your side or behind, one loading, going round,
  down, quit; his own hits and yours; `lines` in the data, subtitled), and the gang brain's own words
  only as `brain_lines` has them. **`Physiology.spared`**: a wound that would kill him (`_die`) puts
  him down instead (`_spare`: the brain, neck, cord, lungs and gut a near thing, the bleeds clotting,
  his blood short of the loss that kills, out `SPARED_OUT` 8 s); the brain holds him out while a fight
  is on within 80 m and he comes to and gets up after (`_get_back_up`; a broken leg: he says so). The
  rope turns `spared` off. `-- --joe` brings him in beside you; bridge `joe [here|wait|come|state]`;
  the gunfight lab's `joe=1` (Shift+Y to play it; `joe_stats.py`). Stand-in body `miner_s4_talking`.
- **Scenes that hold their cast** (`scene_hold.gd`, `SceneHold`, #1050; DESIGN.md "Little acts"): an act's
  `SceneHold.claim(self, {cast, marks, chairs, centre|follow, radius, breaks, keep_armed, invited})`. The cast's
  brains `held` (CivilianBrain: no tick but senses; OutlawBrain/CompanionBrain: calm business off, squaring up
  and fights still theirs); `walk_to` asks `SceneHold.steer` (off marks, held chairs, actors; an armed man not
  invited stops at the zone's edge), `Seating` skips a held chair (its sitter at claim keeps it), OutlawBrain
  `spares` a held actor unless he turned on that man; a townsman stood in a walking actor's way steps aside.
  `answers` (#1284): your deeds on its cast it answers itself (`answers_for`: the town's own answers leave them).
  `breaks` (default shot, draw, hit, mark; within radius + 15 m, or at the cast): let go on that frame,
  `broken(why)`, a brainless actor gets one (armed: OutlawBrain, provoked by your shot; else CivilianBrain).
  Users: NoLawMurder (`scene_hold`, the stranger then Cody, Earl's and his chairs, Cody's next mark;
  broken: `end` broken, `nolaw.hold_broken`), NoJusticeCabin (Joe, no breaks: its answers are yours),
  CardGame (`seat_hold`: a hand's chairs), and since #1069: NoJusticeCamp (`hold` the office; `camp_hold`
  Joe at the camp, breaks shot/draw, re-held once quiet `quiet_s`), SheriffOnRoad (`hold` at the doctor's:
  the sheriff where he lies its mark, breaks shot/hit: no more words, got in once quiet), SheriffDies
  (`hold` the doctor, the wife, the runner, centred in the house; breaks shot/hit: he dies on
  `broken_die_s`, `nolaw.sheriff_broken`). Not: NoJusticeHideout (Joe walks with you, the crew's fight is
  OutlawBrain.hold's), the Funeral (its mourners walk by their own CivilianBrains: held, they'd stop; its
  shot rule, `break_m`, is wider than a hold's). `tests/test_scene_hold.gd`, `tests/test_cast_holds.gd`.
- **One cast between the acts** (#1526; `tests/test_cast_holds.gd`): the road's sheriff is got inside
  before "The doctor takes him in" (SheriffOnRoad `take_in`: carried past the door by you, or the doctor
  out of your view, else under the end card), then handed in (`_hand_in`): the town's act man
  `dying_sheriff` (same model and seed) takes his body's state onto the sick room's cot
  (`SheriffDies.room_cot`, `lay_on`), his bleeding stopped and gut held; the town's doctor (not a stand-in)
  `call_over`ed back to his day. SheriffDies uses him (`from_road`). FolkIndoors `hurt_by_door` skips a man
  taken in or an act's (day 2's knock never takes him in again). After he dies SheriffDies' `_after_step`:
  the doctor home, then (`after_min_s`) his body `to_undertaker` and the wife home, each out of your view.

- **The town drunk** (#1312; `TownDrunk` `src/people/town_drunk.gd`, `ValleyFolk.drunk`; dials `config/valley_folk.json`
  `drunk`; his card `docs/story/people.json` `town_drunk`, Sarge; the roster's `town_drunk`, `jibes: true` keeps him off the
  street's barks). A meeting (Harlan within `call_m`, seen): one jibe, TownBarks `on: jibe` (`jibe.first` the brevet's, once
  for good), the most specific of his pool by the picker's `you` (Harlan's tags: what he sees now, the town's day-deeds,
  `you_tags`) and `sober` (before ten; the morning after the jail); none before `nolaw.deputy`. Answers within `answer_s`:
  nod/shake (HeadGesture), a shove (any time), a drink (E with a glass by him, `PlayerDrink.give_away`, or a round with
  him in the room, `BarService` -> `round_bought`): `jibe.drink` once each, then `.again`; G at him walks him to the jail
  (`state` called, `_lead_step`; in at its door, `kept_out` till `jail_until_h`). The nearest calm hearer answers by his
  band (`jibe.heard`, via `_later`); regard deeds `mocked`, `took_it`, `stood_sarge`, `jailed_sarge`; TownNews.bar `jibe`
  (once a day), `stood_sarge`, `jailed_sarge`. Saved in the folk's save (`drunk`: deeds, the jail, his said-for-good).
  **His notes** (`DrunkNotes` `src/people/drunk_notes.gd`, `ValleyFolk.notes`; `config/drunk_notes.json`): paper, a bill,
  chalk, a knife's scratch (Label3D lettering; `SignArt.letters(id)` where the factory paints it; a picture's strokes as
  data), put up by a ray into a lot's front, when due (`day` from the badge's day, `fact`, `after` a TownDrunk deed
  `after_h` on) and not in view; read within `read_m` looking at it (PlayerWounds.say, held). The scene `drunk` in
  `docs/scripts/town.json`; tests `tests/test_town_drunk.gd`.
  **Nerves of steel** (Sean): his dials `nerve` 1.0 and `steady` (`ValleyFolk.dials_of`): `CivilianBrain.steady()` gates
  every flight: Reaction `_decide` carries on (hurt, a walk to a door), no flinch, no cower at his cap shot off, no fire
  flight or bucket run; a dry word `react.steady.<shot|fire|blast|hat|down|brawl>` (`_steady_says`, one a `STEADY_GAP`).
- **The manners list** (#1274; `TownManners` `src/people/town_manners.gd`, `MannersAct` `manners_act.gd`, `ValleyFolk.manners`;
  data `config/manners.json`, its `_doc` the row's fields; lines scene `manners` of `docs/scripts/town.json`, PROPOSED):
  small deeds answered (DESIGN §2 pillar 6). A row: the condition and its actor (anyone), who minds it (`owner`,
  `regular`, `table`, a person), the answers by his temper (`temper`, else nerve; `hot_at`) and regard band, the n-th
  time; each answer a line now, an act soon (`MannersAct`: stand_over, guard, carry_back, carry_out, wipe, crowd and
  shove, set_drink), and later: TownRegard `minded` (deeds `manners_*` in valley_folk.json), Events.deed `rude`
  (Relations caps it at `RUDE_CAP`, wary at most), TownNews.bar (BAR_NEWS: earls_chair, empty_chair, tracked, wreck),
  BarService's `surcharge`/`paid` (dearer drinks, damage owed). `held` (saved, FolkSave `manners`): pid -> actor
  ("harlan" or a pid) -> row -> {n, day, said}; `look_later` says the row's `later` line a later day, once a day,
  within `later_m`. Looked at every `look_s` from the folk's physics step (Prof `manners`). The decisions take
  no body: `broke(row, actor, at, info)` runs on the social lab's tokens (lab verbs `sat_earls_chair` …). Rows live:
  earls_chair (Earl alive), empty_chair (`nolaw.earl` undertaker: the drifter), chair_knocked, bar_spot (rancher,
  miner), stare (Harlan's, `stare_s`, both in the saloon's room), wreck, won_pot (the table's men, sore), kindness (a round, Earl carried).
  `tracked` waits for a wet street (FloorMarks.mud_of; `street_wet` 0). Bench: `experiments/answers/` "Step 6".
  An act's walk (`MannersAct._walk`) takes FireFlight's route, and if no nearer in `stall_s` (a "clear" line over the
  counter's top) the town's ways by the named place nearest the goal, then sidesteps; `TownManners.ended` says how
  each act ended (done, gave up, trouble). Earl's line is said on arrival (`SAYS_ON_ARRIVAL`). The shove is
  `Player.pushed` (a push for the move, not fed into your walk), aside along the bar (`faces`).
  Tests `test_manners.gd` (lab), `test_manners_valley.gd` (the acts).
  **Blows in the house** (#2206, the long run): Harlan's fist or boot on a man in the saloon's room (`BLOWS`: `hit_fist`,
  `kick`, `kick_down`; never a shove) is the barkeep's row unless that man struck him first (`_fights`: who began,
  one fight till `fight_s` quiet). `fists`: warned (the answer's own `say_s`, a beat after the brawl's shout), the
  second time told out; `fists_more` (`out_blows` landed in a fight you started) and `fists_down` (the man down within
  `down_s`): told out at once. Told out is the answer's `bar`: `TownManners.barred()`, that town day or its `barred_days`
  (saved in `held`), BarService's refusal `barred`, the lines' need `barred` (a Speech source), and the act
  `put_out`: the barkeep comes round to clear floor a pace from you (`_stand_by`: behind you as the door lies, else
  the room's side), a word, then shoves you along the town's ways to the place `saloon` (`_door_dir`, your own body
  out of the sweep) till you're out of the room, `out_tries` times a stay, the men in the way stepping aside for it
  (`PlayerGiveWay.make_way`); the room's trouble doesn't stop it, fear past `out_fear` does. A fist is the room's trouble too (`room.trouble.deeds`), and `SaloonRoom.hushed(at)` keeps
  overheard talk, the day's news to you and a new happening (`happen.quiet_s`) out of a room with a fight in it.
  No news of it yet (`BAR_NEWS` is TownNews's, waiting on #2182).
  **Barred for days** (#2231): a man laid out (`fists_down`) is `barred_days` town days, that day the first; `until` in
  `held`, saved; `barred_till()` the longest of them. The lines `manners.barred.days.*` name the weekday he'll serve you
  (`barred_slots`; the need `barred: "days"`, more than today of it; `barred_line` picks between them and tonight's). From
  the next day (`may_shorten`): told so as he sees you in, `barred_stay_s` to be at the bar, then put out as before (a
  story's scene in the room is let be); at the bar a round for the men there (G, none of it yours) or what you owe for damage
  (E, `BarService.tap_kind`) takes `barred_off` days off, he lets you stand there that day, and the last of it lets you back
  in. The screen's words at the bar are `BarService.offer()`. The barkeep's lines that offer you a drink need `barred: false`.
  Tests `test_manners.gd`, `test_manners_valley.gd`. The ban is this house's alone; no other saloon has a barkeep yet
  (the Railroad Saloon is off its lot: `spec_waits` in valley.json).
  **The badge** (#2231, `TownBadge`, `config/badge.json`; script scene `badge`): the doctor, acting sheriff, keeps every charge
  he has heard against you (`heard`, from his own `TownNews` versions of what you did since `nolaw.deputy` was set; saved), then
  walks up to you (`call_out`, `near_m`, `hours`): `badge.word` first, and for a deed newer than that word `badge.take`. Each is
  so only once `Speech.say` has said it. Gone: `nolaw.deputy` is **cleared**, not set false (most askers use `has_fact`),
  `badge.taken` set, a `badge_taken` law record for the town. `Speech.unsworn` then turns "Deputy," to "mister," and "the
  deputy" to "the new man" in every line; a line about the badge itself still needs its own fact. `TownNews.beaten`: a blow on a
  man `after_quit_s` after he backed off or went down (`TryBrawl.had_quit`), or a boot at a man who's down. Tests
  `test_badge.gd`, `test_badge_valley.gd`.
  **What the house owes you** (#2230): `fists_down` (a man out cold too) goes through `_owe`: answered at once if the
  barkeep sees it, else kept (`_owes`, this day only, not saved) and answered as soon as he's back and sees you there
  (`_look_owed`; past `late_s` by the row's `late` answer). He doesn't run for the doctor first (`answers_first`, asked by
  FetchHelp.claim: `owe_first_s`, or while he's putting you out). A man sat hurt (`FetchHelp.sitting`)
  answers nothing you do. **A gun out in the house** (`_look_gun`): seen for
  `gun_warn_s` he's told again (row `gun`), `gun_s` told out (`gun_out`); not while it has cause (`_gun_has_cause`: the
  law's work, a quarrel within `gun_cause_m`) or while it's on the barkeep (`_covered`: he says nothing till it's off him).
  **Held up**: a man with his hands up to your gun within `rob_m` (`held_up`; `CivilianBrain.gives_up_to`) has what
  TownMoney says he has (`pocket_of`), and E takes it (`rob`): regard `robbed`, his word, and the house's `robbed` owed.
  "Take whatever you want!" needs `pocket` (a Speech source).

**The town's word** (#1874, `TownDirection`, `src/people/town_direction.gd`; data `config/town_direction.json`): run by
ValleyFolk on the physics frame (quiet while an act's card is up or the sheriff's scene runs). The foreman's man
(DayOne's `invite_man`, once he's asked you, `day1.invited`) on the saloon's walk from the lamps' hour; the
doctor at sundown on day 1 (`sheriff.sundown`); the barkeep closing up when Earl wasn't carried; the doctor's "go to bed";
the barkeep's morning word; the doctor's word after a missed funeral (`nolaw.doc_word`). `said` lists what it said.
- **Day 1's supply run** (#1850; `DayOne` `src/people/day_one.gd`, `config/day_one.json`; lines `docs/scripts/day_one.md`):
  ValleyFolk's child. Three kinds of beat list said to Harlan: `approach` (an act man of valley_folk.json, `invite_man`
  or `editor`, `take`n out of your view at a town way point 12-26 m behind you, walked to you by `route_to_point`,
  back the same way and `release`d unseen), `talk` (E at the storekeeper or liveryman: `call_out` stops him,
  `call_over` after; in the store with Hollis on the book he comes to his counter, `_counter_step`), `door` (the
  barber, no body: DayOne is in `knock_doors`, its knock a voice through the door; the bath is
  `PlayerSleep.pass_time`). A beat says, may ask (HeadGesture), may pay (PlayerPurse), sets StoryState facts
  (`run.*` strike the notebook's list, `day1.*`). In `talks_first`: E at the man beats the door behind him
  (PlayerKnock). `FolkDayBook._story_on` skips act men `taken_in` (the sheriff on the cot held the town's
  talk all afternoon). Test `test_day_one.gd`.

**The undertaker's stock** (#1744, the first piece of #1743; `CoffinStock` `src/people/coffin_stock.gd`, `CoffinCarry`
`src/people/coffin_carry.gd`, data `config/coffin_stock.json`): his showroom's coffins on trestles (undertaker.json's
U1 `display_*_coffin`) are stock. `claim(dead)`: the dead before him in `dead` (by their facts) claim first; his `prefer`,
else `stock`'s first free, else `trestles` (the carcass, finished); fact `coffin.<dead>`. `take_out(shop, dead)` marks
`coffin_out.<prop>` and hands over the prop. `on_dressed` (BuildingFurnishing._dressing, every build) and `sync`
(SaveGame's story section) put away what's out (hidden, PROCESS_MODE_DISABLED: no collision). `in_showroom` counts.
CoffinCarry: `fetch` (both to the shop's door; waits up to 60 s if you can see the coffin inside), `carry` (out of
physics, on their shoulders `shoulder_m` up, feet first; the help held and walked `apart_m` behind, the leader held
while he falls back), `down` (on the boards). Unseen (men, coffin and grave), it's at the grave. `borne`: taken up by both
bearers (not set down by nobody, a bearer never come). Test `test_funeral_coffin.gd`.

**The body's stages** (#1984, step 1 of #1747; `BodyStages` `src/people/body_stages.gd`, data `config/body_stages.json`,
`ValleyFolk.stages`): a dead man in `dead` (Earl) the undertaker takes (`FolkDayBook.to_undertaker` calls `take`) is
kept, not freed: limp, his parts frozen where he's laid (`_lay`: `lay_straight` under a rig, FREEZE_MODE_STATIC); a
body made of his card if none came (`_restoring` so nobody sees him fall). Stages (fact `body.<dead>`, `when` its start):
in (the trap's leaves, a sheet), cellar (the cooling board, its stand-in sheet put by, ice), dressed (a shroud to his
chin), coffined (CoffinStock's claim, lid member hidden), window (coffin and display_1's trestles at the glass, rolled
`tilt_deg` on two wedges, window_2 and window_body aside, a crate and an OilLamp lit `lamp_hours`), carried (CoffinCarry
with the funeral's bearers to `grave_xz` off the sheriff's grave), buried (coffin_out, a mound). `_advance`: due by
`after_h`, `from_h`, `out_h` (the funeral's day); past the funeral's gather, straight to buried. Watched (`room_at`: the
spec's `rooms` by level; "street" in front of the window) the undertaker's called to the stage's `work` use point
(`tend` for `work_s`); between rooms only once you're in neither (`undertaker.step_out`). `_down_step`: you in the cellar
with him and a body there: `undertaker.down`, then stay or upstairs by `TownRegard` respect (`barred`: he won't work).
`_passers`: folk within `pass.m` outside the window stop once a day (held, faced, `stop_s`), remark by `regard` or dials.
`sync` after SaveGame's people (`apply_laid`): the save's own Earl found by id and laid again. Test `test_body_stages.gd`.
**Every body** (#1747): `dead_ids()` is every `body.<dead>` fact (everyone `to_undertaker` takes, `never` excepted);
`with_funeral` (Earl) keeps the sheriff's funeral's clock, the rest `burial_due.<dead>` (`burial.days_after` from
the day taken) and their own Burial (`_burial_step`; `to_carried`, `to_buried`). The window one at a time
(`window_holder`; the next waits `coffined` where his coffin stands), the cooling board one (`_on_board`; the next on
the embalming table, `places.table`), the trap side by side (`_trap_slot`). Coffins past the stock: `made_<dead>`
(CoffinStock `_made`, coffin_stock.json `made`). Buried: `_into_grave` keeps `grave.<dead>` {at (a Cemetery
free plot, `_claim_plot`), name, born, died, with (`buried_with`: his card's pockets), mourners, dug} and Ground.bury
`grave_<dead>` `box_down_m` down; `_mound` a mound and a `marker` (headboard, Label3D `marker_text`); a dig to it
(`_on_uncovered`) puts the box in the hole, `dug`, and news.grave_robbed / TownNews `grave_robbed` if a townsman saw.
`mention(pid)` (FolkDayBook's talk, before the barks): `talk.days` after a death, each man once, by `regard_of`
(the `regard` table, else the cards); only by a man who `knows` (#1991: TownNews `knows_dead`, his version holds him
dead, or a town day turned since he was taken); Burial's mourners likewise. FolkDayBook `dead.seen_h` 5 (about half a day before he's taken).

### Where nobody spoke (#2233; `src/people/town_moments.gd`, `town_silences.gd`, `config/valley_folk.json` `silences`)

`TownMoments` (`ValleyFolk.moments`) writes down what people see happen and whether a line met it within a few seconds:
a man struck, laid out, still down, come round, dead; a gun drawn, kept out (20 s), put up, fired; a knock; the law's
verbs; the doctor's trail; quarrels, asks, thefts and wages (off `TownHappenings.log`, `TownMoney.log`); drinks; the card
table; you in at the saloon's door, or by a man in the street (`passed`; `met` if he's on his way somewhere). Each: `kind`, `sub`, who did it, to whom, where, the hour, who saw it, the line
that answered it (by its key's family, `ABOUT`: talk of other things is counted `other`). Bridge `lr_silences`
(`table`, `all`, a kind; `off`: the town without the next part). `TownSilences` answers one still unanswered `after` s on
(only the kinds in the data): the nearest who saw it with a line that fits (`TownBarks.pick`, `on` `silence.<kind>`, `if`.`saw`
the moment's `tags`), one a moment, `gap_s` between any two, never over a man mid-line or in a scene
(`scene_on`), through `Speech.say` with the need `moment` (still so: the man still out, the gun still in your hand).
A knock at a shut door is answered through it by someone the book has in there (`DoorVoice`: a voice, no body; the
door stays barred; the subtitle's "Someone"). `tests/test_town_silences_valley.gd`. A new kind: its rule in the data, its lines in the
script, `still` if it can stop being so. The before and after: `docs/playtests/long-run/silences.md`.

### Speech: the one gate and the one director (#2056; `src/people/speech.gd`, `speech_watch.gd`, `config/speech.json`)

**Every line anyone says goes through `Speech.say(speaker, text, opts)`**; nothing else emits `Events.spoke` or
`Events.overheard` (`tests/test_speech.gd` reads `src/` for it). `opts`: `tier`, `key` (the line's id), `needs`
(the line's own, from its data), `to`, `heard` (Overheard's info: it goes out as `overheard`), `born` and `keep_s`,
`pin` (a story's line, kept on screen over barks). The wrappers pass them on: `Act.speak` (scene, pinned, key
`moment.<act>.<beat>`, the moment's `needs.<beat>`, an optional `to`: the man the beat is at), `OutlawBrain.say` (`outlaw.<kind>`, its wordings `config/outlaw_lines.json`, an optional `to`), `CivilianBrain.say`
(`civ.<kind>`) and `say_line(text, opts)`, `CompanionBrain` (`joe.<kind>`), `HostageBrain`, `CardGame._say`
(`card.<kind>`), `ValleyFolk.say_soon(man, text, opts)` (said on the physics frame, `born` stamped), the folk's
`_later` rows (`[when, man, text, to or null, chat_m, opts]`), `Overheard.flush`, `TownDirection`, `DayOne`, `Notebook`.
- **The gate.** Under every line: the speaker in the world, alive, awake, able to speak. Over that, the line's
  `needs`, checked when it's said: in `config/speech.json` by key (the exact key, else the longest entry ending in
  `.` or `_` the key begins with), in a town script line's own `needs` (`TownScript.says_needs`), in a moment's
  `needs.<beat>`. The needs: `armed`, `gun_out`, `loaded`, `wounded`, `hit_by_own`; `to` and `player` (`alive`, `awake`, `within`
  m, `gun_out`, `empty`); `scene`, `in_scene`; `fact` (the story's: a value, or a list of values, `""` for not set); `happening` (TownHappenings answers) and `quiet` (seconds since the
  town heard a shot, ValleyFolk answers), through `Speech.source(name, callable)`; `awake: false` (a groan),
  `voice: false` (a grunt); `knows` (#2078: a fact or a list he must know, `{n}` the key's n-th part: `dead.<id>`,
  `down.<id>`, `killer.<id>`, `news.<rid>`, `theft`, `theft.who`, `harlan[.<what>|.shot]`, `scene.<moment>`; told outright by
  `Speech.tell` (an Act tells its cast `scene_knows()`: `scene.<moment>`, its data's `knows`, a death within 40 m of its
  claimed men), else ValleyFolk's source, `TownNews.knows` (his own version; a death by #2082's `BodyStages.knows`); no
  news, he knows; on so far: `dead.` (the mentions), `news.<rid>` (the gossip and the telling), the theft's cries and
  tells, `harlan.killer.`, the burial's every line; SpeechWatch's `unknowing`). An unknown need is false. A line not said is in `Speech.refused` (who, key, text, why:
  `dead`, `out`, `absent`, `no_voice`, `late`, `cast`, `busy`, `needs:<which>`) and counted in `Speech.counts`.
- **The director.** `Speech.Tier`: SCENE > VIOLENCE > PLAYER (your word's answers, the bar, the law's verbs,
  manners) > HAPPENING > AMBIENT. One thing at a time (`speaking(man)`, a line's length by `pace`): a line no
  higher than the one he's saying isn't said (a scene's, a reaction's and an answer to you cut their own kind; a cry of pain or fright, the keys in `cuts`, cuts anything; a system's next line (the same
  key family, `card.`, at the same tier) cuts its own last: its gaps are its own). A scene's man
  (`in_scene`: a SceneHold's cast, `Speech.claim(men)` till `release`, or `scene_keeps_s` after a scene's line of
  his) says no happening's or ambient line, but the keys in `cast_keeps` (his table's talk). A line waiting past
  `keep_s` (by tier, from `born`) is dropped. `tiers` in the data gives a key another tier than its system's (the
  townsfolk's reactions to your deeds are answers to you); `Speech.settle()` ends every line (a clock jump).
- **The watch** (`SpeechWatch.new()` ... `stop()`): listens to both signals and judges each line itself: `round`
  (not from Speech), `dead`, `out`, `absent` (these four are `faults()`: a test's or the soak's failure), `stacked`,
  `repeat_man`, `repeat_any`, keys said `too_often()`, the catalogue's keys `never_said()`, and what Speech stopped
  (`stopped()`). `Speech.on = false` (the soak's `--speech=off`) says everything as before #2056 and counts what
  would have been stopped: main's lines.
- Needs in so far (#2070, #2075): the town's happenings and reactions, the overheard exchanges, the chat replies, the
  manners answers, the room's answers and the round's thanks (said a beat later, at a man nothing checks again); the
  moments' beats at a man (#2080: Joe's "Look at me" to Kett, "He's gone, ma'am", Cody's word over Earl) and Kett's
  "they're dead, ain't they" (`crew_dead`, the cabin's source: the hideout's crew now, else `nojustice.crew`; with any
  left `line_beat` gives `not_only_alive`, so the knife never waits on a refused line). The brains' lists are data (#2089:
  `config/outlaw_lines.json`, `civilian_lines.json` with FetchHelp's runner, `farm_lines.json`: the hostage, HouseDefence's
  calls, the farmhouse's own and its men's idle talk); a wording there may be `{text, needs}` (read lazily from
  `speech.json`'s `wordings`: the lists load inside Speech's own loading), and `Speech.true_wordings` leaves out the ones whose
  needs don't hold ("He's empty!": `to: {empty}`); "Watch where you're shooting!" needs `hit_by_own` (a friend's round
  in him, the brain's `hit_by_own_at`), a near miss says `watch_it_near`; "Put that thing away" your gun out, "Nobody's hurt" `knows_down: false`, Brody's "Quit your
  fidgeting, old man" the old man awake. The data files' lines (#2089, 5b): Joe's `your_shot`, `down_leg`, `leg_again` and `cant_stand` need a wound, "Not at me" your gun out
  (`player: {gun_out}`), "You are hit" a wound on you (`player: {wounded}`); the card table's
  drifter's "You're a lucky old man, Earl." (`by.drifter.lose`, read through `wordings` too) `to: {person: earl}`, the
  winner (`CardGame._say(..., to)`); `body.undertaker.*` you there (within 10 m: the "stay" word is said 2.6 s after the
  first). Day one's and TownDirection's lines are said where their callers have just checked you (`within`), so none. The loose ends (#2089, batch 6): an `Act` takes its cast's voices with `claim_cast(men)` and lets them go at
  `_finish`, `release_cast()` or when it leaves the tree (the funeral's mourners from the gather to the walk back; the
  hideout's crew); Harlan's own words (G's shouts, the quick word) are asked of the director with
  `PlayerWounds.own_say(text, s, "player.shout.<what>")` (tier PLAYER, `silent`: counted and his voice kept, nothing
  emitted, shown only if said; the quick word counts as `player.word.<line>`); a talk line waiting for room on the
  subtitles' list (`_waiting`) is dropped unshown once the director's `keep_s` for its tier (`Speech.passing_keep_s`)
  has run out, as well as its own reading time. **What's printed** (#2230, `PlayerWounds._reads`; `Speech.passing_tier`,
  `passing_key`, `passing_to` while a line's in the air): a scene's always; else talk within `TALK_M`, a shout (VIOLENCE)
  `SHOUT_M`, each `WALL_SHARE` of it through a wall; talk that isn't yours (not said to you, nor at your elbow) only with
  fewer than `TALK_ROWS` rows up, and it never waits; an overheard talk stays its `floor_s` before another takes its place. Tests: `tests/test_speech_ends.gd`.
