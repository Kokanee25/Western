## src/player

- `src/player/` — controller, visible body, tuning resource (`config/player_tuning.tres`),
  `PlayerComposure` (flinch, rattled, winded; the guns read `sway_scale()`/`extra_spread()`).
- `PlayerMotion` (`player_motion.gd`): how the body carries the eyes and the gun, stepped by the
  Player each physics frame: steps (a footfall each: the footstep sound and noise, the head's low
  and thud, the legs), lean into strafes, turns and pushes off, a landing's dip, the crouch's
  spring, a winded heave; the gun's lag and step ride (`hand_turn` joins the sway, `hand_pos` the
  pose: `WeaponViewmodel._body_pos()`). Momentum is `Player._momentum` (along the way: accel,
  `run_build`, decel, `reverse_decel`; across it `turn_grip`). Presets `config/movement/light|middle|
  heavy.tres` set only `PlayerTuning.MOVEMENT_GROUPS` (`take_movement`); F switches
  (`Player.next_movement`, `movement_changed`); the game's tuning is middle. `tests/test_movement.gd`,
  `experiments/movement_feel/` (measure, films).
- The crawl (#737, Sean): hold crouch's toggle (C, B) `crawl_hold_s` to go down flat, a tap comes up
  to a crouch, jump or run to stand, each only with room over you (`Player.can_stand(height)`):
  `is_crawling` (is_crouching too), `force_crawl` (bridge `crawl [on|off]`), PlayerTuning `crawl_*`
  (0.5 m capsule, eyes 0.36, 0.6 m/s); the visible body put away flat; `height_share()` squashes
  the wounds' parts (a lying man's hits are still taken as a squashed upright one's). Crawling,
  light loose pieces (rubble up to `wade_max_kg`, a chair's) are let through you and shoved aside
  (`Player._wade`, `wade_push`; #834): they neither wedge you nor carry you about. On your feet, one met
  at knee height or lower (`step_over_m`) that holds you `step_over_s` with no headway (wedged: your push
  doesn't stir it) is stepped over (`_step_over`, #2212): it stays where it lies, solid again once you're clear.
- Stairs and low beams (#1733, `tests/test_stairs_walk.gd`): a stair's walking ramp (`Layers.WALK`, Stair.build)
  clears its nosings by `Stair.RAMP_CLEAR`, so the slide climbs it at a walk; `_step_up` is for steps only (a
  walkable slope is the slide's; it feels 3 cm on, and reaches up to 3/4 of the radius onto a floor beside a trap).
  `_stoop`: stopped by something at head height a crouch passes under, he crouches (`stooping`) until he could
  stand and walk on `STOOP_LOOK`. The ten buildings' every flight is walked by the test's helpers (`_walk` steers).
- A blast on you (`PlayerWounds._feel`, #596 step 2; dials BlastTuning's "On you" group): by the
  pressure at your ear (`blast_share`, a log scale), the world dulled (`muffle_hz`, the ears' low-pass
  on Master), the whine (`ring_level`; raised by what that filter takes off at its pitch,
  `lowpass_db`, as a stream can't skip its bus), the view shaken (`view_shake`, put on the camera with
  the gun's kick in `WeaponViewmodel._animate_camera`: your aim stays), grit (`blast_grit.gdshader`,
  a rect under the wounds' overlay, shown only while there's grit). Past the blast's reach,
  `Blast.detonate` calls `feel_blast` out to `felt_reach_x`. Measured by the sound lab's
  `dynamite_you_*` and `on_you.py`.
- `PlayerSeat` (`player_seat.gd`, #766, No Law step 2; dials PlayerTuning `seat_*`): E by a free kit
  chair (its seat within `seat_reach`, in `seat_view_deg` of your view; in the group `claims_use`, so
  it isn't a shove) sits you in it: `KitProp.sit(player)` (80 kg: the player has no `total_mass`), eyes
  to `seat_eye_height` (`PlayerMotion.seated`), the legs sat (`PlayerBody.seated`), the crouch's capsule.
  Sat: the walk skipped (`step`), the view held within `seat_turn_deg` of the chair (`clamp_turn`, on
  each look too), no gun (PlayerWounds sets `hands_busy`, `busy_why`: "you're sat at the table"). E
  stands you a step clear (`_clear_spot`) unless `hold(reason, why, breaker)` (an act; E says `why`; its
  `breaker(player)`, #1284, may say otherwise: a man, up and a step at him with a shove (`_go_at`); `true`,
  up and free). The chair's
  `went_loose` (kicked, broken, blown) drops you flat (the crawl) and still for `seat_fall_s`
  (`dumped`); `Player.fell` exists only so a kit chair can listen for it. Bridge `sit [n|e|s|w]`,
  `stand`; `read player`'s `seat`.
- `PlayerCarry` (`player_carry.gd`, #1057; carried, not dragged, Sean 2026-11-18; dials PlayerTuning `carry_*`):
  a tap of E (let go within `carry_tap_s`; held E is a scene's) by a man down (`is_down`: limp or prone, not
  rising; the nearest of his `GRIP_PARTS`, collar to thighs, within `carry_reach` and in `carry_view_deg` of your view or
  under you, `_grip_m`, #1987; its hint kept up while he's in reach, never under a card; at a knock door only with
  the crosshair within `AIM_DEG` of a part of him, else E's the door's and PlayerKnock bangs, #1525; never through a
  wall: `reach_clear`, a clear line on `Layers.WORLD` from your eye to one of `REACH_PARTS`, #1980) takes him up (`take`,
  `dragged_by`, `HumanBody.carried`, a `carry` deed; prone, he goes limp): his abdomen kinematic over your right
  shoulder (`shoulder_xform`: `carry_shoulder_up`/`_side`/`_fwd`, eased up over `carry_lift_s`), the rest of his
  ragdoll hanging off it (head down your back, legs down your front, clear of the ground), his parts touching
  only each other (mask RAGDOLL, collision exceptions with you). Carried he leaves no blood on the ground (no pool,
  no smear: `carried`); his collar's and belly's blood on you (`blood_on_you`). A walk at `carry_speed`, no run,
  jump or gun (PlayerWounds `busy_why`); a tap again lays him down 0.7 m in front of you (`ValleyFolk.move_body`;
  at a door PlayerKnock has E), as do a hit, going down, a seat, a ladder, him up, or him past `carry_tear_m` for
  `TEAR_S` (`let_go(man, why)`). Seats yield E to it (`PlayerSeat.chair_here`). `read player`'s `carry`. #2000
  (`test_no_justice_carry_room.gd`): your crosshair on him (`_aimed_at`, `AIM_DEG`) any part of him counts and he's
  `AIM_STEP_M` further; the man E's for is kept `HOLD_M`/`HOLD_DEG` past where he's found (no flicker at the edge);
  laid where your hands put him, never past a wall (`_put_way`: before you, your sides, behind; folded, `_fold_spot`:
  every part on your side, else the spot with the most of him); laid straight (`_lay_way`) his hips slide up to
  `LAY_SLIDE_M` along his length, and across turns 15/30 degrees, to fit a tight room (#2006: the storeroom); taking him up takes down a line saying to (`PlayerWounds.unsay`). The
  key's hint (`PlayerWounds.hint`) isn't shown while a line already says it; the chair's "E: sit down" is a hint too.
  #2007 (`test_no_justice_say_true.gd`): talk is heard from the speaker's body (`PlayerWounds._on_spoke`, his pelvis: a
  limp man's root stays where he fell); the bind's "He follows you" is watched `BOUND_WATCH_S` and put right if he's
  down; a G again over a man who can't walk says so. RideThere says nothing coming up to a horse while you carry.
  #2010: "E: take him up" (`hint_for`) not for a downed outlaw unless bound by you or the act's (meta `carry_hint`); E still takes him.
  #2011 (`test_no_justice_screen_says.gd`): a ball's line pinned `HIT_S`, a second within `HIT_JOIN_S` joined to it
  (`_say_hit`); going under said, held (`BLACKED_OUT`), no talk heard while out; no gun complaint `WOKE_QUIET_S` after
  coming round (`_woke_t`); the belt said under `LOW_BELT` and empty (`_tell_belt`, `belt_of`). OutlawBrain cusses a
  mate's ball only on a hit or within `WATCH_IT_NEAR_M`.
  #2041 (`test_no_justice_down_truth.gd`): G over a man given up and out cold says so (`OUT_COLD_LINE`,
  `_given_up_in_reach(false)`); your blood said as shock passes `SHOCK_PALE`/`SHOCK_GREY` (`_tell_shock`,
  `shock_words`); the gun's `LOW_LOADED` said (`_tell_loaded`, `loaded_of`); pressing over a bigger bleed inside says
  so; the doctor names the heart a ball hit (`hit_heart`, each wound `doctored` once told). CompanionBrain's
  `hit_kind`: `hit_bad` for the trunk, head or neck, or him down.
- `WoundAid` (`wound_aid.gd`, #1980): your hands on a downed man's wound, for an act that lets you tend him (No
  Justice's Kett, both acts): `step` each tick says `pressing` (held past a tap at his worst open outside bleed, reached),
  `bound` (`aid_s` pressed in all; the act calls `bind`), `inside` (nothing outside to press, bleeding inside); letting go
  takes your hands off (`hands_off`). Tests `test_no_justice_kett_faults.gd`.
- `PlayerKnock` (`player_knock.gd`, #1057; `knock_reach`): E at a door (a `knock_doors` node's `door_near`:
  ValleyFolk's `door_places`, homes and day `in`s) bangs on it: three `thump`s there, a `knock` deed, the owner's
  `knock(place, by, at)` (ValleyFolk: `knocked(place, inside, by, at)`, the book's rows inside, `knocks`).
  Nobody answers on his own yet: an act does (NoLawCarry). `read player`'s `knock`.
- `PlayerCards` (`player_cards.gd`, #1294; dials config/card_game.json `hand`): your hand at a card table you're
  dealt into: aim (RMB, LT) or looking down past `look_down_deg` (or your draw) lifts your five cards fanned in
  the right hand (a HeldHand under the camera's `CardHold`, the held layer; the table's copy hidden: `CardGame.lift`).
  Keys on your bet: jump call/check, crouch's toggle fold, fire raise by your amount, forward/back the amount; at
  your draw left/right a card, jump mark it (it rides up, shaded), fire draw. `claims_fire` keeps a drink's sip off
  fire then. `force_lift` (bridge `cards lift`).
- `PlayerPurse` (`player_purse.gd`, #1292; `config/drink.json` `purse`, `chip_cents`): `player.purse.cents`, `pay`,
  `take`, `money(c)` ("15 cents", "$3.40"), `say_paid`; saved (SaveGame player `purse`). CardGame buys your stake
  with it on sitting (`_buy_in`, `stack.you` chips) and cashes it back on getting up (`_cash_out`). Bridge `purse [CENTS]`.
- `PlayerDrink` (`player_drink.gd`, #1292; dials `config/drink.json`): E at a bar (group `bars`, BarService `at_bar`):
  a tap a whiskey, held `hold_beer_s` a beer, `hold_bottle_s` the bottle; G there a round (PlayerWounds' shout).
  A vessel served to you (meta `served_to`; one with a drink in it before an empty, none he's still pouring, #2230: he sets
  the next `glass_apart` along the bar from the last) in view within `reach`: E takes it into your left hand (`take`:
  `GlassProp.take_up` under the camera's `DrinkHold` with a HeldHand, the held layer, body off); fire with no gun
  out `sip` (raised over `raise_s`, a shot glass's shot in one, `swig_l` from a bottle; `drank`); E `set_down`
  on a top ahead above your knees (`_surface_ahead`), else `drop` (`GlassProp.let_fall`: breaks by its own
  rules); a gun drawn drops it; E held `throw_hold_s` (sat too: the chair's E then on a tap's release) `throw`s it
  along your look at `throw_mps` (deed `throw` at `throw_target`; in the air it meets men's BODY_PARTS, not you,
  and GlassProp makes the first man it strikes a `throw_at` deed, #1284). Seat and carry yield E to it (`claims_use`). The dial: `gut` -> `units` over
  `absorb_h`, `burn_per_h` by the clock (held clock: `held_hour_s`; `hours_passed` burns it); `sway_scale`
  (PlayerComposure), `settle_scale` (WeaponViewmodel's settle), `nerve_scale` (flinch and rattle, steadier round
  one), past `body_from` the view drifts (`_body_sway`, add_look) and the walk weaves (`weave`, Player);
  `drunk()`. No blur or tint. Saved (`drink`). Bridge `drink [bar|buy K|take|sip N|set|drop]`, `read player`'s `drink`.
- **One key a verb** (#1868): `interact` (E, pad X) is every use (press, carry, knock, sit, sleep,
  drink, ride, cut loose, plant a stick) and nothing else; the `claims_use` group is what E is for
  where you stand. `PlayerShove` reads `shove` (V, LB) and `kick` (F, right stick click).
- `PlayerNoiseLook` (`player_noise_look.gd`, `NoiseLookTuning` in `config/noise_look.tres`; #1868):
  takes every `Events.noise` loud enough (`loud_m`), heard (within its carry) and unseen (off the
  view, or `Sight.clear` blocked); keeps the newest `remember_s`. Held `look_noise` (Tab, mouse 4, d-pad
  right) eases the view there (`add_look`, `turn_rate`, `turn_most`), then `zoom` (WeaponViewmodel takes
  it into the FOV); never on its own. A chevron at the screen's edge (`_Mark`) while there's one.
- `PlayerArmSwing` (`player_arm_swing.gd`, #1885): running with nothing in your hands, two HeldHand fists posed where
  `PlayerTorso` has them (`pose()`), in sight by the run share, lingering `linger_s` after a run, gone at once when
  something else wants the hands; a gun in hand is carried by `GunCarry`.
- `PlayerTorso` (`player_torso.gd`, #1911, locomotion phase 1; `PlayerMotion.torso`, stepped in `PlayerMotion.step` on
  `steps`): the body under a steady head: shoulders' `twist` against the stride and lagging turns, the chest's weight
  shift, footfall sink and accel `lean` (springs), the part of the stride the head doesn't keep (`head_keeps_*`); the
  fists' curved paths (`arm_pos`/`arm_rot`, [right, left]: in/up at the front, elbow flex, rise and wrist trailing, the
  left lesser and later), on their own clock after a stop (follow-through, `settled()`). The gun rides the chest
  (`gun_rides_torso`) and turns with the twist on the shot's line (`hand_turn`). Dials `config/locomotion.tres`
  (`LocomotionTuning`); film `experiments/locomotion/`. Tests `test_locomotion.gd`.
- `PlayerShove` (`player_shove.gd`, `ShoveTuning` in `config/shove.tres`; issue #479): V a shove,
  F a kick, each on the press (`leg()` poses `PlayerBody.kick_leg`, `view_pitch()` dips the view, the hands are two HeldHands
  under the camera). On the hit tick a sphere is cast from the eyes (`_find`, reach from your
  middle); `knock()` is the inelastic knock (the lab uses it too); men take `HumanBody.take_push`.
  `pace()`/`slipped()` slow you after a kick or a slip on a stair. `landed` (and `last`) report each
  one; the lab and tests set `wants`. Lab: the ragdoll lab's group O via `experiments/kick_shove/`
  (`run.py` 20 seeds, `tally.py`, `fp_view.gd` first-person frames).
- `QuickWord` (`quick_word.gd`, #2038; PlayerWounds' `word`): T (the pad's d-pad left, G's, when trouble's in reach)
  says the line for the moment (TownTrouble.options); two fit: the first shows, a tap within `swap_s` swaps, said
  when the window shuts; a threat with a gun out or your hands on him (`hands_s`). No trouble by: a reply (`reply.<id>`,
  TownReplies, #2248), which holds while its words are up. Ctrl+T stays the test key (exact).
- `PlayerGiveWay` (`player_give_way.gd`, `config/give_way.json`; #1939): never stuck behind a man. A man stood in
  your path (`see_m`, `lane_m`) steps aside after his reaction (slower drunk, busy, hemmed in; a hostile one never), to
  his side, the other, a diagonal back, or straight back out of a doorway (`_spot`, `room()` casts his walk's sweep);
  `HumanBody.give_way_hold` holds his own walk till you're by (a man walking on his way is never held). Pressed
  into a man, `steer()` turns your walk round him at `squeeze_pace` (a brush: his look, `cloth_*`, a bump); no
  headway for `nudge_after_s`, `nudge()` (take_push, a stagger; not V's shove, no `shove` deed) and his grumble
  (TownBarks `give_way.nudge`/`give_way.rude`); the `rude_after`-th in `rude_window_s` is a `rude` deed and the
  regard's `manners_jostle`. Meta on a man: `hostile`, `drunk`, `busy`, `no_give_way`; a man held by a `SceneHold` claimed with `cast_give_way: false` stands (#1752). Tests `test_give_way.gd`
  (Doc in his doorway, a packed saloon B door to bar). #1987 (`test_no_justice_arrest_walk.gd`): the squeeze goes
  round a man away from where he's stepping (his spot, or how he's moved since asked: Joe's own brain steps him) and
  where the way goes on (`_goes_on`), the other side once if pinned on the world (`_on_the_world`); pressed to a wall
  with no headway (by where you've got to) for `gap_after_s`, `_to_gap` walks you to where the way through starts
  (`_gap_spot`: back off it in `GAP_BACK_STEP_M` steps up to `GAP_BACK_MOST_M`, along it within `gap_m`, then clear
  `GAP_ON_M` past where you stood: walked to back then along, `_gap_legs`; a loose piece, any RigidBody3D, or a man's
  blocker isn't a wall). #2000: square to it (`GAP_SQUARE_ON`), a slide mostly sideways isn't headway (the kicked
  front leaf's end slid you into the pocket on its hinge side); behind the storeroom's leaf you're taken round its end.
  2026-12-25: a man on the leg you're walking round to a gap is the one asked, and the way round kept (`on_leg`); what's
  loose and touching you is left out before a sweep starts (`_touching`: Jolt's sweep from a touch meets nothing after).
  Up on a loose piece with your head at a lintel and no room to stoop, `Player._step_over` lets the piece go (`_underfoot`).
  #2334: a look with no way round is up to ~460 sweeps, so it's spread over ticks (`GapLook`, `_look_on`: `gap_look_ms`
  a tick, `gap_look_sweeps` under --deterministic; the same sweeps in the same order). Dropped if you go `GAP_AGAIN_M`
  from there or turn past `GAP_SAME_WAY`, or your height changes (crouched, flat); a way found is taken only if you're still held; its time counts to `gap_again_s`. A blocked leg's second look runs as you walk
  back. `_gap_spot` is the whole look at once (tests). A new search here: never all in one tick.

Even steps (#643): `tests/test_walk_steps.gd` walks 30 steps down Main Street headless (each step's
length to `user://walk_steps.csv`; none over 1.15x the median, no tick's travel over 1.15x). A
hitch from the renderer isn't drawn headless: `tools/walk_frames.gd` walks it drawn, every frame
timed (`--real`, `--sdfgi=on|off`, `--limit-ms=` for a real GPU) with the spikes' spacing in metres.

`cues.gd` (`Cues`, #1630; `config/cues.json`, PROPOSED lines): the slice's cues, each once a game (the StoryState fact
`cue.<id>`; `Cues.tell` a prompt, `Cues.mark` when a man says it): `funeral` (FolkDayBook._funeral_cue, from
`from_h` on its day), `evening` (SheriffOnRoad, after day 1's end card: the doctor's word if seen, else a prompt),
`word` (#2230, `TownTrouble.could_part`: T, the first quarrel in reach the deputy looks at), `law` (PlayerWounds._law_cue: a given-up man in reach or a drunk G would lead; after it each new man given up in reach gets `BIND_LINE` once, and a bind is confirmed, `BOUND_LINE`, #1953), `kick` (NoJusticeCabin: E at the
barred door before a kick), `horse` (SheriffOnRoad: near his horse, or him taken up; E at the horse with him carried
takes him in; the horse has the meta `not_to_ride` till the scene ends, so RideThere leaves him be).
`Cues.read_s(text)`: how long any line must stay up to be read (3 s and 0.33 s a word; #1847); `Cues.tell` holds at least that.

`notebook.gd` (`Notebook`, #1847; `config/notebook.json`, lines PROPOSED in `docs/scripts/notebook.md`): Harlan's
notebook and watch. Each entry is written once (the StoryState fact `note.<id>`, saved, put back by a retry) when its
`needs` hold (`Missions.holds`), its `days_after` has come and the clock's in its `hours`; asked twice a second. The
newest written is cued at the top of the screen (`Notebook: <next>`, layer 96 over the acts' cards; queued, each up
`Cues.read_s`, its time waiting while `ShaderWarmup.covering`, the Continue card or a load is up; nothing written while
`SaveGame.load_waits()`, #1944). An entry's `next_by` ([{needs, hours, next}], the first that holds) picks its `next` now. J (pad d-pad up) brings up the
book, `notebook_page.gd` (`NotebookPage`, #1886): a pocket memorandum book drawn in code after an 1881 Colorado diary
(leather boards, ruled pages, pencil in Cedarville Cursive written a letter at a time by `hand`, rough; `notebook.gdshader` the leather, paper and pencil grain),
risen from below over a dimmed world (0.3 s; `page_open`/`page_close` through GameAudio). Today's page: the day and the
time pencilled (`pencil_time`, #1903), the newest entry, its `next` marked N.B. and underlined twice, its `list` (items struck when their `done` holds); the
page before: earlier entries, their nexts struck. `lay_out()` gives the rows (tests). Bridge: `notebook`. An entry's `where` (its own `needs` too): a townsman within
`speaker_m` says its `point` (Events.spoke, no voice) once, if you're beyond `far_m` of the place. On only in the valley
with its folk and the story running (`active`; tests `Notebook.forced`). Tests `test_notebook.gd`.
  #2212 (the shack's door): the look back slides along what's behind you (a bunk's slanted leg stopped it at the
  first step), and none found and still held it looks again every `gap_again_s`, `gap_wide_m` to each side.
- **Letting the time pass** (#1850; `PlayerSleep.pass_time`, `pass_time_from_seat`): sat in a chair by day, Z
  (`pass_time`, no pad button yet) fades to dark and puts the clock to 19:30 (`EVENING_H`), refused at
  evening (never over the card table or the murder's hour) and as a sleep is (danger, a scene); no save. The
  barber's bath is the same pass, an hour, with lines shown over the dark (`during`, `last_line`).
- The screen's lines (#1953, `PlayerWounds._show`): at most three; a pinned line (Act.prompt's story prompts, up their
  `FaceSpeech.read_seconds` at least; a given-up man's words) is pushed off only by another pinned one, never by talk.
