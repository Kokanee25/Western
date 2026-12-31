## src/missions (the farmhouse)

- **The Missions table** (#1329; `config/missions.json`, `src/missions/missions.gd`, `Missions`): the slice's
  acts in order (the road, No Law's night and day, the funeral, the free evening, No Justice's camp, hideout,
  cabin; the coach and farmhouse by flag), each with the facts that start it (`needs`, `days_after`, `hours`),
  the facts it sets and who starts it (`table`, `folk`: ValleyFolk's clock, `chain`: the act before, `free`,
  `flag`). ValleyWorld asks it (`ask_missions`) at a plain start (a new game: the road), at each dawn (06:00)
  and after a load (`table` acts wait for their hours in `missions_due`; a `chain` act whose facts stand
  starts again at once, as its retry); `missions_started` logs what it started. On only in a plain windowed
  start (`Missions.on`: off headless, under the bridge, on `--mission=`/`--moment=`/the smoke test;
  `--missions` / `--no-missions`; tests set `Missions.forced`). `--mission=<flag>` starts an act set up
  (`flag_opts`, `flag_args`); a flag not in the table quits with an error. Retries: `Missions.again(id)`
  before GameReset.retry (the hideout, JoeLost, the coach). An act that keeps its world for the retry
  (`GameReset.keep_for_retry(tree, act)`: a save's capture under a black, its story the checkpoint, the act's
  own living men left out; the hideout, #1530) is retried as that world's load (`prepare_retry`: day, hour,
  town, you as you came in), its act started by `_load_pending` with `world_kept` (as a load's chain acts are:
  no set-up hour). **Back near** (#1621): a `chain` act with a `near` {place, m, opts, walked, rode} left
  unfinished starts again as you come within `m` of its place (`Missions.near_due`; ValleyWorld's `near_step`,
  twice a second by distance and on RideThere.arrived; the done act's `Moment.hand_on` then `reset` first). The
  hideout: 200 m (its `left_m` 260), walked in `stay` (you and Joe where you are), ridden in on the slope; Joe
  handed on if he's with you, else made. `tests/test_missions.gd`, `tests/test_no_justice_joins.gd`.
- `src/missions/farmhouse.gd` — **the farmhouse** (issue #520): `Farmhouse`, a node in the street
  (`scenes/test_street.tscn`) at `config/town.json`'s `Farmhouse` (out east on its knoll in the
  hills, facing the road; its y the ground under its low corner, held to `TownLayout.footing` by
  `test_town_layout`). It builds the house from its spec `config/buildings/farmhouse.json`
  with the spec builder (`src/structures/spec_building.gd`; FORMAT.md: the lean-to, the porch, a gable
  front, a loft, the bed/dresser/stove furniture) and its porch deck (a `Boardwalk`), and gives its
  places to `Waypoints.test_street()` (`road_east`, `road_farm`, `farm_*`). `Farmhouse.at(local)`,
  `on_ground(x, z)`, `use_point(id)` (the spec's use points: [where, what it looks at]). Built in
  ~0.2 s, ~1,340 members, 17 kit props. Turned to face the road, the spec's west is the world's east.
- **The hills** (`config/town.json` `ground.hills.bumps`, `TownLayout.hills_height`/`hills_area`):
  smooth bumps north of the road east of town; `Ground` draws and collides them as height fields in
  x and z (a tilted box a tile, `_hill_piece`), the west rise's chunks as before. Code asking the
  ground's height out there must give z (`ground_height(x, z)`).
- `src/missions/farmhouse_mission.gd` — **the hostage rescue** (`FarmhouseMission`, a node in the
  street; dials `config/farmhouse.tres`, `FarmhouseTuning`). Starts when you walk up to the
  blacksmith by the livery before the gang's ridden in (`TownLife.take_riders`: they're at the
  farm instead), after a lost try on Enter (`start_on_load`, `GameReset`), or `-- --mission=farmhouse`
  / the bridge's `farm_start`. Five men at their posts in the house and two on beats outside (`OutlawBrain.hold`: cover, hunting and
  pressing kept to the house, or the bedroom for the guard; `{do: post}` before and after), the
  rancher tied in the bedroom's chair (`HostageBrain`). The alarm (a man sees you; hears a shot,
  glass, timber, a scuffle, a fuse; a ball into one; a blast) provokes them all and tells them where;
  a blast by the house is a breach (`cover_against`). The guard: `menace` (his gun on the rancher)
  when it goes badly, `menace_fire` when you're in the house and he's had enough. E held by the
  tied man (`claims_use`, PlayerShove's group `claims_use`) cuts him loose; he follows you,
  crouched, behind you from the nearest man. Won/lost: a line on screen (`PlayerWounds.say`),
  Enter to try again. `result()` is what the bridge and the scripted runs read.
  **The surprise assault** (#537): a blast at the house before any alarm (`_surprised`) is the
  alarm, but the men are caught cold (`OutlawBrain.caught_cold`: in the fight, dazed `caught_cold`
  s), know only where the blast was, and don't call where you are (`HouseDefence.quiet`) till one
  sees you or you fire (`found_t`); a hit or a loud sound raises the alarm a tick late
  (`_alarm_soon`) so the blast's own effects don't. A fuse's hiss: 3 m, never through a wall
  (`Senses.THROUGH_WALLS`; DynamiteStick makes it off the face it's on).
  **Harder** (#565): the house's men have `house_nerve` more nerve and `hold.cornered`: past
  their nerve, armed and not covered within 6 m, they hold on where they are
  (`OutlawBrain._cornered_break`: 8 s, three times) instead of running or giving up, and a
  friend's "fall back" doesn't send them off. **The rovers** (`tuning.rovers`, `beats`): men
  outside on a beat of the yard's places (pauses, looks; `quiet` stops leave the back unwatched),
  held to the yard (`in_yard`), walked by moving their post (`_beat_step`); they see you and it's
  the warning or the alarm as from the house (`rover_found`); on the alarm each falls back into
  the house by the nearer door if he's nearer it than you are to him, else takes cover in the yard
  and falls back once you're in the house or he's hit (`_rover_in`: then he's the squad's,
  `HouseDefence.brains`; till then his eyes are `HouseDefence.eyes`). Lab switches
  `--farm-rovers=0`, `--farm-cornered=off` (the befores).
- `OutlawBrain`'s blast case (`_blasted`, #488's gap): a blast that hurts him dazes him
  (`stunned`), no "hit" callout, no turning on a shooter.
- In the valley (G6): see "src/world/town_layout.gd" (the farmhouse on the widow's pad).
- **The sheriff on the road** (#746, the first story mission, rough; card `docs/missions/the-sheriff.md`):
  `src/missions/sheriff_on_road.gd` (`SheriffOnRoad`, an `Act`), data `config/moments/the_sheriff.json`.
  Valley only: `-- --world=valley --mission=sheriff` (ValleyWorld starts it 5 ticks in) or the bridge's
  `moment the_sheriff`; Enter when it's over (held 1.5 s any time) starts it again (`restart`). You at
  his cabin's porch basin at 10:00 (#1869; the clock runs at `clock_scale` 0.25 of the day's rate till it's over, #1082;
  a straight run reaches the doctor's about noon, `straight_run_hours`). State `home` (#1869): E at the cabin's use
  points `wash`/`trunk`/`stove` (`home_spot`, `home.chores`); the sheriff stands by his horse at the site till the
  shot (`_fire_shot`: GameAudio.gunshot and Events.noise from 5 m east of him, as you come within 290 m of him,
  80 m from home or after 300 s; fact `sheriff.shot`; cue `shot`; `shot_now` in the options skips the morning).
  Then the sheriff (`sean_s3_talking`) shot through the
  belly (`take_bullet` for the hole, then `shape_wound`: his body as the data has it: 120 ml lost, a
  weeping wall bleed 2.4 ml/s to 1,650 ml that doesn't clot, 0.2 ml/s inside to 300 ml, fresh-shot;
  untended he passes out and doesn't bleed to death: the gut kills him
  ~30 game hours after the shot), limp and conscious 1.5 m off the East Road's middle at `opening_site`;
  his horse (`Horse`, reins to the ground) 8 m off. Lines by his band (Act): hail at 25 m, the ask at
  3.5 m, again every 14 s. Your answer: `HeadGesture` (`src/missions/head_gesture.gd`: three swings of
  6 degrees in 1.4 s on one axis of your view, the other moving less than 1/1.5 as much: a nod on pitch,
  a shake on yaw; bridge `nod`/`shake`). E (`shove`, the scene `claims_use`): by his belly (2 m) your
  hand on the wound (`bleeds[0].hand`: x0.25 while held), 6 s of it all told and it's packed and bound
  (`apply_pressure`, the bandage); by his horse (3 m) you take him in: the stand-in card (leading a horse
  isn't built), the road's length (`ValleyRoads.journey`, ~470 m) at 1.3 m/s plus 60 s run on his body
  (`run_body`) and the clock; then him laid before the doctor's lot, `doctor_s2_talking` beside him,
  his horse at the livery's front. Walk 45 m off once found (15 m) and you've left him: a card, 1,500 s on
  his body. `care_for`: left him / good (packed and lost <= 0.30 at the doctor's) / poor. Facts
  (`StoryState`, `src/missions/story_state.gd`: static, in memory, bridge `story [clear]`):
  `sheriff.shot`, `sheriff.care`, `sheriff.blood_loss`, `sheriff.packed`, `sheriff.answer`. `tests/test_sheriff.gd`, `test_sheriff_opening.gd`;
  valley_bench spots `harlan_home`, `sheriff_site`. Also (#1081): a slow nod (`slow_nod`: 4 degrees, 8 s;
  nods only) answers; a tap of E by him takes him up over your shoulder (`PlayerCarry`), held by the wound
  presses it (not while you carry him); carried to the doctor's and E at his door (`ValleyFolk.knocked`, him
  within 4.5 m of it): in by the book, `door_wait` through the door, then ValleyFolk's doctor `call_out` to
  him, `carried_in`, the same lines and `end_carried`; out by the book, `doctor_out` says where he is.
  #1526: the town's doctor either way (`_call_doctor`); after his words `take_in` (data `take_in`) till he's
  inside, then `_hand_in` to the town's `dying_sheriff` (LAYOUT "src/people", One cast between the acts).
- **The sheriff's last day** (#796, No Law beat 5; `src/missions/sheriff_dies.gd`, `SheriffDies`, an `Act`; data
  `config/moments/sheriff_dies.json`; `tests/test_sheriff_dies.gd`): ValleyFolk's act men (`act: sheriff_dies`:
  runner, dying_sheriff, doc, wife). The runner finds you in town, the doctor at his door (lines by
  `sheriff.care`) leads you by the data's `lead` (the doctor's building's own [x, z]) to the sick room at your pace (#1525: he waits in
  the way and calls you through, `this_way`; past a body by `stuck_s`; you by the cot however you came, he comes in after you); the
  sheriff `on_back` (HumanBody's pose: rig face up, his head to his +z; he doesn't go prone or limp in it, isn't nudged by `PlayerGiveWay`, and `HumanBody.lay_posed` gets a limp man back into it, #1879) on an
  iron cot at the building's `cot_1` (the room's own cot if the props lane has put one, else one made), his
  wife in a chair at `bedside`. Beats by care (clear / fading voice), `hold` (E, poor or left) and the
  `answer` (HeadGesture; none = shake), the badge, the revolver (`Player.give`), death by his gut's clock
  (Physiology). Facts nolaw.sheriff, accepted, deputy, revolver, acting, held_him, death.sheriff.
  `-- --world=valley --mission=sheriff_dies [--care=..]` or `moment sheriff_dies set_up=1 care=..`.
  #1526: Earl went to the undertaker's overnight, so the doctor's `body` line is said at the door
  (`door_lines`); after the death, `_after_step` (the body to the undertaker's, `nolaw.sheriff_body`).
- **A burial** (#1747; `src/missions/burial.gd`, `Burial extends Funeral`; data `config/moments/burial.json`; test
  `tests/test_dead_stay_dead.gd`): every dead townsman not buried with the sheriff's funeral, started by
  `BodyStages._burial_step` on his `burial_due.<dead>` day (one at a time, `ValleyFolk.burial`; past its hours
  unseen, buried without one). `_cast` builds the data from his card (docs/story/people.json): mourners (the speakers
  of `if_dies.lines`, family/friend ties, likes, who holds him fond; alive with a day; `most`, `spots`), the preacher
  (`churchman`), the undertaker and a bearer (`bearers_from`); beats prayer, lower, commit, his card's lines by who
  came, amen (`_service_beats`, Funeral's hook); a stranger, rider or outlaw (`if_dies.card` or no lines) gets
  `nobody_knew`'s. `_carry_for` his claimed coffin; `_tally` burial.<dead> and grave.<dead>.mourners; `_fill` ->
  `BodyStages.to_buried` (mound and marker).
- **The funeral** (#868, No Law beat 6; `src/missions/funeral.gd`, `Funeral`, an `Act`; data
  `config/moments/funeral.json`; `tests/test_funeral.gd`): started by `ValleyFolk._funeral_step` the day after
  nolaw.sheriff = dead (`days_after`, `hours`; before it nolaw.funeral_due = tomorrow / today, which the
  townsman's `talk` lines say; the clock past it unseen: started `over`, missed, the grave filled). Every mourner
  is a CivilianBrain at a post by the grave (`spot`s are [east, south] of `grave`), `rest_pose` `mourn`
  (HumanBody's pose: head bowed, hands together), his hat hidden: the day folk sent up (`day`: walking if you'd
  see them go, with "It's time."), the night's men borrowed out of `_waiting` (`ValleyFolk.borrow`), the act's
  own (`take`; the wife and the doctor carried on from SheriffDies by its `hand_over`). All go back with
  `ValleyFolk.give_back` (out of the tree into `_waiting`, the act's Brain and Senses freed: never built in
  play). Beats on game seconds whether you're there or not; a line is spoken only within `hear_m` of its
  speaker (`prayer_m` the prayer). Facts: nolaw.funeral (attended: `attend_s` within `attend_m`; distance:
  within `seen_m` with the ground not between, `_in_sight`; missed), nolaw.offer_heard, baron.met,
  nolaw.funeral_broken (a shot within `break_m`). The box, the hole, the earth and the headboards are plain
  blocks (`_block`: stand-ins). Church Lane's points go into the folk's places (`funeral_lane_N`).
  `-- --world=valley --mission=funeral` or `moment funeral set_up=1 [pace=0.3]`; the bench's `funeral` spot.
  #1526: it starts `gather_h` (2) before its hour; a man taken or borrowed comes out at his own door and
  walks up (at his spot only if you can't see it: `_spot_seen`); `_arrive_step` puts one still on his way
  at his spot while neither is in your view; the service waits for its hour and for the `stays` men.
  #1744: the box is the sheriff's own coffin from the undertaker's showroom (`CoffinStock`, LAYOUT "src/people"):
  `bearers` (the undertaker, the townsman) fetch it at his door and carry it (`CoffinCarry`) to `carry_to`, it's
  set on the boards and lowered; the service waits for it (`gather_s` at most). The PineBox block only off the valley.
  #1994: a day man indoors on his book (freed as he went in, so not `_waiting` to borrow) is `seize`d at his door:
  the undertaker in his shop at 14:00 bears his own burials' box.
  #1879: the hole and its earth are dug from midnight of its day, once you're not by it (`Funeral.dig`, `FolkDayBook._dig_step`,
  `ValleyFolk.grave_dug`; Burial digs its own as it begins); you stood at the grave, a mourner out of your sight is on up the
  lane at its next point (`_on_up`), and the coffin on its way is waited for as long as the widow. `test_waiting_at_the_grave_from_the_morning`.
- **No Justice's doctor's and camp** (#859, step 2 of #843's plan; `src/missions/no_justice_camp.gd`,
  `NoJusticeCamp`, an `Act`; data `config/moments/no_justice_camp.json`, lines from `docs/scripts/no_justice.json`;
  `tests/test_no_justice_camp.gd`): Joe (`CompanionBrain.make_joe`, `held`: the scene walks him while it's quiet),
  ValleyFolk's `doc` and `cowboy` in the doctor's front office; you walk in, the beats (S11), Joe's ask: nod,
  shake (he goes out; follow him and you've come: `followed`; stay `follow_s` and he rides alone: `declined`).
  The ride: a card (`ute_trail`'s length at `ride.mps`, the clock on). The camp's frame from the trail's last leg
  into `ute_community`; the raid's damage (kit props tipped, `Structure.show_fire` char, balls fired through some
  by Ballistics while the card's up); Joe to the survivors (no bodies, no Ute lines), back with S1/S10 (`you_knew`
  if `nolaw.followed`, set by NoLawMurder when you follow Cody's walk off), the costume (`CompanionBrain.costume`;
  the look is characters'), S37 by looking at him, the trail read toward `hideout`, then `held` off. Facts
  nojustice.met, camp, knew_the_way, costume, trail. `-- --world=valley --mission=no_justice [--followed]`,
  `moment no_justice_camp set_up=1 [at_camp=1 met=..]`; valley_bench spot `ute_camp`. Nothing waits silently (#1848): a
  line of Joe's waits for you in earshot, else he comes to you (`come_after_s`, the screen at `come_tell_s`); a walk no
  nearer for `stuck_s` takes its point as reached; a break's wait for quiet is said (`prompts.quiet`). Playtest brief
  `experiments/no_justice/PLAYTEST_CAMP.md`. Joe's lab dials: `--joe-tune=key:value+...` (CompanionBrain).
- **No Justice's hideout fight** (#934, step 3 of #843's plan; `src/missions/no_justice_hideout.gd`,
  `NoJusticeHideout`, an `Act`; data `config/moments/no_justice_hideout.json`, lines from the script's ride and
  fight; `tests/test_no_justice_hideout.gd`): started by the camp's end (`NoJusticeCamp.next_act`, Joe handed on;
  `no_next` stops it), `-- --world=valley --mission=no_justice_hideout [--arrive]` or `moment no_justice_hideout
  set_up=1 [arrive=1]`. Trail (walk on with Joe) -> the ride's card (to the top of `mesa_back_trail`, then down it),
  or "Ride there" to `hideout` (the trail's list is open; Joe rides with you: `RideThere.arrived`, #1530)
  -> on the slope west of `hideout`, Joe's close/warn, the count at `watch`, then with the badge (`nolaw.deputy`) the
  stand-off (#1887, `test_no_justice_standoff.gd`; `standoff` data, `sd_phase` walk/called/hold/broke): Joe walks in
  (held), the nearest crewman's `far`, Joe's `callout`, Kett's `kett_easy`; Joe's fuse (`sd_fuse`) burns while
  `holding_joe` is "" (your quick word in `word_s`: `QuickWord.said_n`, the act's `word_lines` "Easy." first; E within
  `hand_m`, `claims_use`; `between_them`); at `fuse_s` `_joe_lets_go` (`CompanionBrain.fury`: one shot at Kett, gun or
  none), at `break_s` `_crew_breaks` (the leader goes for his gun, `_alarm(.., call=false)`); seen raises no alarm
  while it talks (`talks_first`); `again_s.badge` "Beside me. Now." No badge: the old ask ("how", `choose`). The set in the place's frame
  ([east, south] off its `at`): the shack (`FalseFrontBuilding` as a gable shack; `shut_door(barred)`: the open
  leaf out, a shut leaf and a bar in), a fire (a light), kit props (a `call` names the crew's spotted line by it),
  six tied horses, five OutlawBrains `hold`ing about their camp (`own_lines`: the script's hit/leg lines, the
  spotted call by place, the last man's quit set as he gives up) and Kett (no gun, no brain: the act runs him to
  the shack at the alarm and bars him in). The alarm: a man sees you or Joe, hears a shot, or is hit
  (`started`: opened by your or Joe's shot, `Events.shot_fired`). Ends `after` the crew are out and Kett's
  settled. Facts nojustice.hideout, started, kett (holed_up / dead_outside / down_outside / dead_inside), crew,
  seen, joe. valley_bench spot `hideout` (`--no-hideout-act`). Its end starts the cabin (`next_act`). #2010
  (`test_no_justice_screen_truth.gd`): a ball counts as shot after he quit (`quit_dead`) only if fired `quit_seen_s`
  after (`quit_before_shot`, the ball's `age`); a Kett who'd bleed out within `kett_dying_s` is said once (`kett_dying_key`,
  `dies_within`; his meta `dying_told`, the cabin's before the walk too); Kett's meta `carry_hint`. #2011 (`test_no_justice_screen_says.gd`):
  a man who gave up and would bleed out within `quit_dying_s` said once near you (`crew_dying_step`, meta `dying_told`);
  one still in it who bled out said dead (`_bled_died`, `crew_bled`); Kett's killer is who wounded him last
  (`wounded_by`: Ballistics' and the knife's meta, not `last_hit_by`, which a push sets); `alarm_hill` is on foot.
  #2041 (`test_no_justice_down_truth.gd`): the watch a ring round the camp (`at_watch`: within `watch_m` of the watch
  spot's distance, any side); Joe down said each time wherever you are (`joe_down_far_line`, `joe_down_far`); an armed
  man awake, not given up, within `armed_near_m` of you holds the end (`armed_near`, `_holds_the_end`; alone, who and
  where said every `armed_told_s`: `armed_near`); Kett's run (the yell, `joe_runs`) said once he's on his feet going.
- **No Justice's cabin** (#966, step 4; `src/missions/no_justice_cabin.gd`, `NoJusticeCabin`, an `Act`; data
  `config/moments/no_justice_cabin.json`, lines from the script's cabin, back and fight.mine;
  `tests/test_no_justice_cabin.gd`): takes the hideout's act (`opts.hideout`: its shack, Kett, Joe, bodies), or
  `-- --world=valley --mission=no_justice_cabin [--down]` / `moment no_justice_cabin set_up=1 [kett=down_outside]`
  (the hideout set up and over). The door: `PlayerShove.landed` kicks on `front/door_shut` add up (`bar_j` barred,
  `door_j` not) and break bar and leaf; in by the doorway or any hole. Kett's run by the act (hands up to `corner`)
  till the nod, then gets an `OutlawBrain` that's SURRENDERED (lines silenced) so G arrests him. Joe `held`,
  walked through the doorway by waypoints (walk_to finds no doors); the knife a stand-in in his hand. The answer:
  `HeadGesture` plain (nod/shake) and loose (`loose`: "Is that a yes?"), or doing (between, gun on either: a nod;
  walked out, silence: a shake). Revenge: `take_knife` stabs and a neck slash till he's down. Murder: your
  `hit` deed on him after he gave up, whatever was answered first (state `shot`; the ending after Joe's line, dead, out cold
  or standing: #1531); a ball past him (`shoot_at`, his hat) is a warning (`warned`: no thanks, his cry). Arrest (#1876, `test_no_justice_arrest.gd`): bound in the storeroom he's led out
  (`store_way` then the spec's lane: `OutlawBrain.lead_through`); state `horses`, Joe's line and the prompt, the walk to
  the gang's picket line (`horses_near`), then a card to town, Kett bound behind you to the jail's door (the cells
  a card). E never frees him (meta `no_let_go`, TownLaw). Bound before Joe asks (#1953, `test_no_justice_after.gd`): `bound` and Kett's `bound_wait` at once, Joe at `joe_hurry`, a line whenever the screen's empty `quiet_s`; the door's hint under the crosshair (`aimed_at_door`, `door_hint_m`); `_closed` parts with Joe (his `leader` null: the ride's no longer his). #1957 (`test_no_justice_leftovers.gd`): the ride's seconds run on Kett, Joe and you (`_run_the_ride`, `Physiology.pass_time`); at the horses, a Kett who'd bleed out on it (`kett_wont_last`: a copy run on) holds the ride `kett_hold_s` with `kett_bleeding`, E held by his wound binds him (`bind_kett`); the card says if he died on it. #1966 (`test_no_justice_loose_ends.gd`): that bleeding's watched on the whole walk down (`_kett_watch`): E held by his worst wound binds him standing, down or set down, `kett_bleeding_carried` while he's on your shoulder, the hold counted only at the horses (`_kett_held_s`); down, he's with you only carried or within `kett_m` (`kett_left` if not); "at the horses" is `near_m` of a horse (`horses_near`: the nearest horse, the line without them). "Joe's down" only `joe_down_for_aid` (down `aid_told_after_s`, not an unhurt knockdown). The hideout's `is_out`: getting up, or a gun he fired within `fought_s`, is still in it. #1975 (`test_no_justice_fight_leftovers.gd`): `quiet` is held by any man `still_up_in_it` (up, not out and within `left_m`, whatever his mood: a man who lost you stands down CALM with his gun); at the horses with Kett on his feet past `kett_m`, `kett_behind`; `PlayerWounds.hint` goes to `shown` once a showing; the doctor's `_worst_for_doctor` the worst then the rest serious ("He's seen to ... too"). Joe dressed and still down: up `joe_up_s` on (`Physiology.brace`). #1980 (`test_no_justice_kett_faults.gd`): E never reaches him through a wall (`PlayerCarry.reach_clear`); your hands on him (`kett_hands`, `WoundAid`) whenever he's down before the ending too (`_kett_tend_step`), said (`kett_pressing`, `kett_inside`, `kett_bound_not_enough` if he'd still not last the ride); in the hideout's fight the same (`_kett_tend_step`, `kett_bound`), his death said at once with how (`kett_dead_line`, `kett_dead_how`), and once he's dead only a man FIGHTING or RELOADING holds the end (`_holds_the_end`); Joe bound and still down isn't told "Joe's down" again till a new wound (`joe_bound_down`). The doctor: a cut cord said, and when the legs come back (`PlayerWounds.doctor_says`). #1987 (`test_no_justice_arrest_walk.gd`): at the horses `kett_left` whenever he won't come (`_kett_cant_come`: can't stand, or down though splinted); the ride's card sets him off your shoulder (`drop(&"ride")`), and at the jail a man down is laid there (`lay_straight`, `ValleyFolk.move_body`) then up if he can; RideThere says nothing while your input's off (a card). #2000 (`test_no_justice_carry_room.gd`): at the jail he's locked up only at its door himself (`kett_door_m`): on his feet he's walked on to it once you're there (`kett_in_mps`, his `follow` off), down you carry him (`jail_carry`). #2007 (`test_no_justice_say_true.gd`): `horses_carry` when he's carried or can't
  come; at the lock-up he's off your shoulder first and, limp, held still and moved to his cell whole (his skull was
  crushed by the move); his `jail_kett` is said once the card's down (`after` waits for it). #2011 (`test_no_justice_screen_says.gd`): Kett's barred
  bluff only with a gun (`line_beat`: else `barred_unarmed`); one killer for every line and card (`killer()`, kept as
  the hideout's `kett_killer`); bound early, what's said of Joe is by you (`bound_line`: here, on his way only if closer
  since, else where, `dir_words`) and of Kett follows/waits; the walk down says which way and again on an empty screen
  or straying (`horses_way_step`, `horses.quiet_s`/`strayed_m`); the gang's horses not RideThere's on it
  (`gang_horses_ours`, meta `not_to_ride`); a kick at the doorway once in says `door_open`, not `gives` again; F only
  when the boot meets the leaf (`kick_lands_on_door`, PlayerShove.`kick_would_hit`; else `door_hint_square`). #2041 (`test_no_justice_down_truth.gd`): Kett given up and out cold is taken on your shoulder (`kett_taken`,
  `kett_out_cold`; `take_out_cold` said, again on an empty screen), tied on his horse for the ride (`arrested_by` set);
  his death in this act said by name and how (`kett_dead_words`, with `over`); the ride's card by Joe (`joe_rides`,
  `ride_card`, data `ride_joe`): down, across his saddle and laid on the doctor's cot (`_joe_to_doctor`), dead, left at
  the hideout, the end's line saying so; Joe in the doorway with you inside walks out and aside (`joe_clear_doorway`,
  `joe_door_s`, `joe_door_out`) on the walk down and after. Facts nojustice.ending (arrest / revenge / murder / outside), answer, joe_trust, camp_trust, joe_saw,
  bodies, jail, over. A gun on either answers only in `ask` (`drawn_after_ask_s`), Kett bound only once the knife's out
  (#1848). **The close** (`endings`, #1848): after `after_s`, Joe's `before` lines at the shack, the ride home's card
  (not the arrest's: it has the jail), you before the jail (`joe_home`: the murder, Joe gone), `in_town`, then `next`
  on the screen, `nojustice.over`, done (`closed`).
- **No Justice whole** (#979; `tests/test_no_justice_whole.gd`): `-- --world=valley --mission=no_justice` to each
  ending, the acts chained by `next_act` at pace 1 (~3 min each headless). The test walks by the keys (forward
  held, steered; `stalls` notes where it couldn't) and fights by your balls (the crew's deaths set, as the hideout's tests do: the fight's dice aren't its subject); it logs the
  clock at each join (`hours`). The clock is held (`hold_clock`): only the ride cards move it (10.5 at the
  doctor's, ~11.1 at the hideout, ~11.4 at the jail). Playtest brief `experiments/no_justice/PLAYTEST_WHOLE.md`.
- **What Harlan carries** (`Player.lacks`, `lack(kind)`, `give(kind)`, `carries(w)`): a gun you lack won't come
  out (PlayerWounds: "you haven't got one") or come up on weapon_next. The story's start (`--mission=sheriff`,
  `--mission=sheriff_dies`) takes the revolver; the dying sheriff gives it.
- The lab: `experiments/farmhouse/` (README): the probe, the breach check, the contact sheet, the
  scripted player (`farm_bot.gd`, the gunfight lab's eyes and hand) and its runs (`run.py`), the
  playtest brief; bridge commands `farm_wall`, `farm_hole`, `farm_hide`, `farm_blast`, `farm_view`, `farm_start`, `farm_state`,
  `farm_free`, `farm_fail`, `farm_run`.

- **The coach on the road** (`CoachDrive`, #770; lab `experiments/coach_heist/`): `start(kit_prop)` drives it
  along its -x at `speed`, `seat(man, at, floor_y)` carries guards in it; a striker (`strikers`) whose box
  swept 3 ticks on meets the coach's hands it off (`hand_off`: `go_loose` at the drive's velocity, its
  bodies watched by `DentWatch`, the guards limp a tick apart); `trace_hook_*` pulled toward the team
  (springs, `trace_stiffness`, broken past `trace_breaks`); `lean()`, `events`. Its labs commands: `ch_*`.
  `seat(man, at, floor_y, yaw)` (the box's two face forward); a rider's `Blocker` capsule is excepted
  with his parts (it threw the coach at the hand-off, #794); its carried kit props go loose with it;
  `ground` (x, z -> y) sets it on the road at its `AXLES`, pitched to the grade; driven, its feet aren't
  looked for (`KitProp.keep_footed`: a Jolt height field is a surface, a foot mm under it finds nothing);
  a striker's sweep is met in the coach's own space (a turned coach's world box hands off half a swing early).
- **The coach cut** (`CoachCut`, #794; valley.json `heights` coach_cut): `setup()` finds the South Road's
  way and level bed at the cut from the ground, the SwingingRam over it (held up the south-west bank);
  `start_coach()` the Baron's coach `start_back` m down the grade with four guards and the box's two;
  `release_lead` lets the pin go itself; `place_player` (the high spot), `result()`. `-- --world=valley
  --mission=coach` (ValleyWorld `start_coach_cut`), the lab's `cut` mode and bridge `ch_cut`.
- **After the hit** (`CoachFight`, #815; dials `config/coach_fight.tres`, `CoachFightTuning`): made by
  CoachCut with the coach, started by `handed_off`. The hit's seed (`CoachCut.fight_seed`, bridge `ch_cut
  seed=N`) sets each man's daze (plus each head knock's `head_stun_seconds`), nerve and a seeded limb blow;
  the Falls already hurt most of them (broken feet, ribs). Settled, the door on top is swung open on the
  wreck (`_open_door`: its shapes and meshes turned in the rubble body; `open_hinge` won't on a loose
  prop); one at a time each guard's limp body is slid under it inside and `get_up`s; the first who can
  hold a gun stands in it on a walk-only step (`hatch_step`, an OutlawBrain window order), the rest
  climb out (`_climb`, 2.2 s scripted) to the lee; the box's two get up on the road, the messenger
  ordered to the outcrop's flank. Each gets his OutlawBrain then (`hold`: `in_reach`, off the ram's bank,
  `cornered`), `caught_cold` 3 ticks on. The strongbox: E held at the door (`haul_out`: a fresh standing
  kit prop by you, padlock away from the wreck; not `keep_footed`: it'd have no feet to balance on once
  the padlock's off), padlock shot, E opens and takes the papers, or E shoulders it shut (`Player.burden`).
  Won up the rimrock trail (`on_trail`); lost down, got by or left it; Enter again (`Missions.again(&"coach")`,
  GameReset). StoryState `coach.*`. Sight's first question in the valley takes the whole world (~80 ms
  here): CoachFight asks one on its first tick. Lab: bridge `ch_fight`, `ch_fight_run`, `fight_runs.py`.
