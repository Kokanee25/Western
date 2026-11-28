# Combat audit: the tactical combat brief checked against the repo (#1346)

A review, 2026-11-28. Report only: no game code, test, tool or workflow was changed. The brief is
`docs/briefs/combat.md` (Sean's upload, **proposed, not approved**). This answers its own "Requested
format" (its section 15). The picks are in the `waiting on Sean` issue that goes with this report.

## In short (for the phone)

**Most of the brief is already built.** The Colt is cocked by hand and loaded a round at a time, the
ball leaves the muzzle and flies with drop and drag, wood is holed by its thickness, men have anatomy
and no hit points, an arm shot drops the gun, the gang takes cover, flanks, drags a wounded friend,
loses its nerve, runs or throws the gun down, the band stops at a shot, and the town remembers. There
is a gunfight lab that has fought the three gunmen thousands of times with numbers.

**What the brief gets wrong about us:** it asks for a combat lab, a weapon framework, an AI and an
injury system. We have all four. Building any of them again would be the mistake it warns against.

**What is really missing, worst first:**

1. **Nobody has said the fight is good.** The trial fight (D+) has waited for Sean's word since
   2026-10-24 (#349); his one answer was "kinda fun, but it really slows down". The Colt's kick, the
   Winchester and the gang's numbers are all still marked "proposed". We have numbers and no verdict.
2. **The fight has never been set in the slice's room.** The lab fights in the old town's saloon.
   Saloon B in the valley has had no three-man fight measured, played or filmed.
3. **A fight costs too much.** In the valley a gunfight is over the people budget once three
   townsfolk are in the room; the first shots hitch; the gang's cover search stalls a frame now and then.
4. **Smoke hides nobody and nothing burns.** Gun smoke and haze are drawn but no man's sight reads
   them; the valley has no fire, so a shot lamp only goes dark.
5. **You can't hear them.** Their steps, their hammers, a body falling, a case on the floor: silent.
   Every gun sound is synthesised, there is one reverb for every room, and no line is voiced yet.
6. **Three small cheats.** A man pressing or raging runs at where you truly are, not where he last saw
   you; the gang never runs out of cartridges; your own shot has a small random cone on top of the sway.
7. **A dropped gun is scenery.** Nobody, you included, can pick one up.

**The plan:** eight small steps (ten since Sean's additions), each a session. The first four make one fight in saloon B that Sean
can play and score: the lab's fight moved into saloon B (no new scene, no new lab), its frame fixed,
the Colt's trigger made honest, then **Sean plays and fills in the brief's scorecard**. What he scores
lowest decides the order of the other four (what they know, what you hear, guns and cartridges, the
hideout tuned). Fire in the valley, a navigation mesh, voiced barks and next-morning repairs wait
until after the slice.

**Sean answered the picks on 2026-11-28: yes to all** (section 7 has the list; C1 is #1349, the gun
sounds #1350), and added comfort settings (C3b) and the moment of the hit (C9) to the plan.

**Decided while this was written** (Sean, 2026-11-28): there is **no rule against shooting unarmed
people**: "there are no rules in the game - if you shoot someone unarmed that's on the player". The
code already works that way.

**First task:** the saloon B arena in the gunfight lab, with a baseline and a build Sean can play.

## How this was checked

- **Read:** #1346 and the brief, CLAUDE.md, DESIGN.md's index and §5 "Reasons to fight", §7, §9
  "Nobody is an enemy", §11; the roadmap's Now; #953 and its 2026-11-26 comment; #733; #349 and its
  comments; `docs/briefs/gun-remake.md`, `three-gunmen.md`, `labs.md` "Gunfight lab"; the week-3 review
  (`2026-11-slice-week3.md`, findings 1-3); the gunfight lab's README; the gameplay lane file.
- **Four read-only sweeps by sub-agents** (weapons and the player; people's minds and the missions;
  bodies, wounds and blast; audio, the world in a fight, saves, tests and labs). What they reported is
  marked *sweep*. What was then followed in the code by hand is marked *traced*: the player's shot cone,
  the silent trigger, the Winchester's trigger buffer, the gang's variants and trial fixes, the gang's
  old cone shot, smoke and sight, dropped guns, fire in the valley, the valley bench's gunfight lines.
- **Nothing was run.** No fight, bench or test was started for this report; every number is from an
  earlier bench or lab result and says which. Line numbers are as of main at `e52f7ac0`.

## 1. What exists (the audit)

### The player's guns

| Thing | Where | Tests | Limits |
|---|---|---|---|
| Colt, coach gun, Winchester 1873, dynamite, plunger, bucket | `src/weapons/`: `RevolverViewmodel`/`RevolverState`, `ShotgunViewmodel`/`ShotgunState`, `Winchester73Viewmodel`/`Winchester73State`; built in `src/player/player.gd:130-166`; dials `config/revolver.tres`, `shotgun.tres`, `winchester73.tres` | `test_revolver`, `test_shotgun`, `test_winchester`, `test_gun_range`, `test_gun_feel` | No Sharps, derringer or player's knife yet (#733's order). No Schofield anywhere. Every Winchester number is "PROPOSED" (#801 waits on Sean). |
| The mechanism | One rules class a gun (chambers, hammer, gate; barrels; lever, carrier), each with a `busy` timer and `ready()`. `WeaponViewmodel` shares drawn, aiming, hands busy, arm disabled, the wall tuck | `test_trigger_does_nothing_until_cocked`, `test_half_cock_is_the_safety`, `test_state_round_trips` | This is the right shape: each gun's rules are its own machine, the handling is shared. There is no second state machine to remove. |
| Cocking and the trigger | `RevolverState.cock()` :61 (0.22 s), `pull_trigger()` :72; `Settings.auto_cock` | as above | *Traced:* a pull on an uncocked or busy gun returns `Shot.NONE` in silence. Only the Winchester buffers a press (`TRIGGER_BUFFER` 0.2 s); the Colt and coach gun drop one made during `fire_recovery`. No fanning. Input-to-shot time is measured nowhere. |
| Reloading | A round at a time on all three (`reload_step`, `load_gate`); each step is whole, so a broken-off reload keeps the count | `test_part_load_fires_every_round_it_put_in`, `test_held_reload_does_not_reopen_the_gate`, `test_empty_belt_stops_loading` | Saved with the player (`SaveGame._player`), but no save test is about a gun. |
| Kick, sway, weight | `GunKick` (a sprung impulse, gun and view), `Sway` (drift, breath, tremor, jerks; by aim, crouch, moving, winded, rattled, drink, wounds), `PlayerMotion.hand_turn` (lag) | `test_gun_feel`, `test_composure`, `test_movement`; `config/feel_ranges.json` | The feel ranges are "proposed, wait for Sean's OK". Wound factors and tuck constants sit in code, not data. No settings to calm view kick, bob or sway. |
| Where the ball goes | From the gun's real muzzle; along the camera's line turned by sway and kick (the drawn gun turns the same); zeroed to the sights | `test_the_shot_goes_where_the_barrel_points` | *Traced:* a **random cone** is added (`_cone`, `spread_aim_degrees` 0.35, `spread_hip_degrees` 1.6 on the Colt; `weapon_viewmodel.gd:446`). Both briefs say no random spread. |
| Near a wall | `_probe_wall()` tucks the gun; the shot hits that wall | `test_gun_pulls_back_from_a_wall`, `test_shot_against_a_wall_hits_that_wall` | Done. |
| Crosshair, hit markers, slow motion | None, by design (DESIGN.md §11) | | Nothing to do. |
| The ball | `Ballistics` (`src/ballistics/ballistics.gd`): stepped flight, drag, drop, wood by thickness and species, glass, ricochets, near misses; `GunSmoke`, `MuzzleFlash`, spent cases as bodies | `test_ballistics`, `test_ricochet`, `test_voxel_damage` | Done. The brief's 5% for ballistics should be 0. |
| The lab | `experiments/gun_lab/` (draw to shot, cock, shot to shot, reload, R50 by state, grip) | its bench | Its baseline's faults (the coach gun's hip view, rushed against steady barely differing) were not re-checked here. |

### People in a fight

| Thing | Where | Tests | Limits |
|---|---|---|---|
| The fighter's mind | `OutlawBrain` (`src/bodies/outlaw_brain.gd`, 4,026 lines): `Mood` {CALM, FIGHTING, RELOADING, SURRENDERED, DOWN, DEAD, FLEEING, TENDING}, `Tactic` {OPEN, MOVING, HIDDEN, PEEKING, SEARCHING, RESCUING}; `_decide(what, why)` logs each choice. `CompanionBrain` (Joe) extends it; `CivilianBrain` + `Reaction` for townsfolk | `test_outlaw_tactics` (43), `test_gang` (21), `test_gunfight`, `test_standoff`, `test_outlaw_climb` | A hand-written machine with fear thresholds. It does what the brief's loop asks. No lawman's mind (the sheriff thinks as a civilian). |
| The gang's versions | `Variant` A-D; **D is the game** (`D_FIXES` :183). *Traced:* `wince`, `pain_fight`, `floor_fight`, `flinch`, `odds`, `way_cost` are "on trial, not yet in D_FIXES": that is D+, #349 | lab results `2026-10-23_expAB` | D+ runs only in the lab and for Joe. |
| Senses | `Senses` (`src/people/senses.gd`): cones, light (`config/sight.tres`: 60 m by day, 14 at night), hearing through walls with error, last-known place, a 30 s hunt | `test_senses` (13), `test_leaks_he_acts_only_on_what_reached_him` | *Traced:* **no smoke or dust in sight.** *Sweep:* `_press_fight` :3472, `_rage_fight` :3495, and the flee and tend distances use your true position. The lab already counts "unfair" shots (fired with no line of sight for 0.5 s). |
| Who each man is | `nerve`, `temper`, `proud`, `leads`, `friends`, `flee_chance`, `careful`, `fear_per_hit` a man (`TownLife.GANG`: Brody cool, Lyle a hothead, the Kid green; mission JSON); townsfolk `nerve`, `nosy`, `duty`, `ducks`, `steady` | `test_the_green_one_breaks_when_his_friend_goes_down`, `test_the_leader_throws_his_gun_down_and_the_rest_follow` | Five of the brief's eight traits under other names. Pain comes from the body, as it should. No separate "experience". |
| Nerve | `fear`, `fright`, `dread()` against `nerve_now()`; `_break`, `_surrender` :3918 (gun dropped, hands up), fleeing, `_tend`, dragging a friend to cover (`_rescue`), a friend's fall or flight shaking the rest | `test_broken_he_runs_for_it`, `test_covered_up_close_he_gives_up_instead`, `test_a_friend_down_in_the_open_gets_dragged_to_cover`, `test_hands_up` | No playing dead (DESIGN §7 asks). They drag but don't bandage each other. |
| Shooting | A moment to react, aim by the hand (`GunHand`), the ball along the barrel, cover with peeks (`Cover`), flanks, pressing your reload, holding fire for a friend in the line | as above | *Sweep:* 5 rounds a load, 12 s to reload, **loads without end**. No man picks up a gun. A man in a fight ignores fire (`_mind_fire` runs only when calm). |
| What they shout | `OutlawBrain.LINES` (about 60 kinds: hit, reloading, lost him, shaken, rally, give up, fire), tied to the reason, one at a time (`SAY_GAP`, `Crew.may_say`); heard by other men as noise | `test_what_they_shout_fits_why`, `test_one_line_at_a_time_but_shouts_get_through` | Text and a moving mouth only. Voice waits on the scripts' OK (#807, #1150). |
| Bystanders | `Reaction`: flee, hide, gawk, fetch help; the band stops dead at a shot (`Band._on_shot`); `TownNews`, `TownRegard`, the undertaker | `test_reactions` (11), `test_band` (13), `test_town_news` | No law comes. `react.fight*` barks are untriggered (lane file). |
| Finding the way | `Waypoints` (named points and links, its own header: "a stand-in"); `Cover` reads live geometry | `test_he_does_not_walk_through_walls` | Links never change when a wall or door breaks or a table moves. |

### Bodies

| Thing | Where | Tests | Limits |
|---|---|---|---|
| Wounds, not hit points | `Anatomy.trace()`, `Physiology` (blood, pain with adrenaline, breath, shock), `HumanBody.take_bullet` :3928; the player the same (`PlayerWounds`) | `test_anatomy` (21: femoral out in minutes, gut shot lasts hours), `test_injuries` (21), `test_bodies` | Done, and deeper than the brief asks. |
| What a wound stops | `can_hold` (the gun falls), `arm_steadiness`, limp and crawl (`go_prone`), pain in bouts, self-treatment | `arm_shot_drops_the_gun`, `a_leg_hit_he_favours_it`, `broken_leg_drops_him_but_he_lives` | Fighting from the floor is D+'s `floor_fight` (trial). |
| The moment of the hit | Hand to the wound (`_reach_for`), a stumble before the fall (`_knocked`, `_stumble_on`), falling into furniture, arms out (`brace`), muscle tone on the ragdoll, getting up from an unhurt fall | `test_wound_grab`, `test_get_up`, `test_body_impacts`, `test_falls` | **A flinch at a ball was taken out on purpose** (Sean, 2026-10-18). No balance controller ("this isn't an active controller", `fix-the-falls.md`). The dying tone and recorded hit clips are off. Any `human_body.gd` change needs Sean's before and after. |
| The ragdoll | 17 bodies a man on Jolt, own joints | `test_falls` (12) | The falls' open faults (`fix-the-falls.md`). A limp or dead man ticks for good (week-3 review). |
| A dropped gun | `drop_gun()` :5061, a body in group `dropped_guns`, saved | `arm_shot_drops_the_gun` | *Traced:* nothing reads the group but a debug cleanup. Nobody picks one up. |
| Blood, blast, burns | `Blood`, `WoundSigns`, `Blast` (overpressure, shielding), burns from fire | `test_wound_signs` (26), `test_dynamite` (44) | Smoke harms nobody. Men don't catch fire. |

### Sound

| Thing | Where | Tests | Limits |
|---|---|---|---|
| A shot placed in the world | `GameAudio.gunshot` (`src/audio/game_audio.gd:44`): near report, far roll, up to two slaps off fronts; late by distance, highs lost to air, muffled through a wall, a room reverb indoors; a report a gun | `test_game_audio`, `test_sounds`, `test_sound_lab` | Every gun sound is synthesised (`SynthSounds`). **One** reverb for every room. A wall is one ray. The gang's shots all sound like the Colt. |
| The action | `cock`, `ratchet`, `gate`, `insert`, `eject`, `dry_fire`, `break_open`, `close`, on the gun in your hand | | Yours only: no man's hammer is heard. |
| Impacts and passes | wood, dirt, stone, metal, flesh, glancing; crack or whirr past your ear; glass; timber cracking | | No step from any man but you. No body falling, floor creak, glass underfoot, case on the floor, breathing. |
| Hearing for men | `Events.noise` beside each sound, `Senses._on_noise` | `test_senses` | One event bus, two listeners: this is right. No second sound system is needed. |
| Options | Speech subtitles; a master limiter | | No volume settings, no captions for sounds. |

### The room and what stays

| Thing | Where | Limits |
|---|---|---|
| Wood, glass, bottles, lamps | Members carved as voxels, panes shatter, `GlassProp`, `LooseProp`, `oil_lamp.smash` | |
| Furniture | `KitProp` (a `Structure` of members): shot apart, knocked loose, kicked and shoved (`PlayerShove`, `test_kick_shove`), seats drop the sitter | Whether the gang takes an overturned table as cover was not checked. Doors are open leaves; none swings. |
| Fire | `FireSystem`, smoke on a grid, people flee it, bucket lines | *Traced:* **off unless `--fire`** (`fire_system.gd:36`) and **the valley has none** (`valley_world.gd:116`). In saloon B a shot lamp starts nothing. |
| Smoke | `GunSmoke` hangs indoors; `RoomLight` haze a shot | Drawn only. `docs/briefs/smoke.md` lists blocking sight as "later". |
| What a save keeps | Broken and cut members, holes, rubble, blood, bodies with wounds, dropped guns, opinions, the news, the dead | Not bottles, loose props or smashed lamps. No repair over time. A save breaks when content is added (week-3 review, finding 4). |

### Tests, labs and the slice's fights

- **Tests:** about 1,770 test functions in 240 files; seeds, shuffle and a leak check in the runner.
- **The gunfight lab** (`experiments/gunfight_lab/`): `gf_fight` runs one fight to its end on a seed
  with a scripted player in three styles, writes a full record (length, who hit first, hits a side,
  near misses, cover changes, flanks, quits, "unfair" shots, the frame's cost), and `play.gd` lets
  Sean play it (Y, X, Z). Arenas: the street, the old saloon, an ambush, and five `spec_*` rooms of
  the building lab's saloon. **None is saloon B.** Baseline 2026-10-21: median 2-10 s, the gang hit
  first in 56%. D: 15 s of shooting. D+: a median 36 s, a third of fights 45-90 s, the careful
  player down in half.
- **The bridge:** `spawn outlaw`, `fight NAME`, `weapon`, `shoot`, `events`, `read people`; F12
  recordings replay (`tools/replay.gd`); `tools/perf_bench.gd --world=valley --scene=gunfight` (two
  crews of three).
- **The slice's fights:**
  - **No Law's night** (`src/moments/no_law_murder.gd`): a scripted murder you watch seated and
    unarmed. Your shot or your drawn gun breaks the script and Cody fights you or walks out
    (`test_your_shot_breaks_it_and_cody_fights_you`). One man at most.
  - **The hideout** (`src/missions/no_justice_hideout.gd`): five `OutlawBrain`s at posts, Joe beside
    you, four endings. It is the slice's one real gunfight, and the lane file says it is "hard (#349,
    Sean's)".
  - **The cabin** (`no_justice_cabin.gd`): no fight. Kett gives up; arrest, revenge or murder.
  - **Free roam** (#953's comment): "draw on the street", "a drunk who wants a fight" (#1312).
    This is where the brief's three men in a saloon belongs: a fight that comes out of the room.

## 2. Gap analysis (the brief, feature by feature)

**Built** = in the game and tested. **Part** = works with a named hole. **Missing** = not there.
**Sean** = built, never judged by him.

| The brief asks for | State | The hole |
|---|---|---|
| Immediate trigger; blocked states readable | Part | A blocked pull is silent; the Colt drops a press made a moment early; latency unmeasured |
| Manual cocking | Built, Sean | |
| Weapon inertia | Built, Sean | |
| Recoil a gun, learnable | Built, Sean | Feel ranges "proposed" |
| Sway by the man's state | Built | No tiredness beyond "winded" |
| A cartridge at a time, interruptible | Built | |
| Rounds counted and kept | Built | No save test about a gun |
| The gun pulls back from a wall | Built | |
| Hip fire by the gun's own line | Part | The hip pose doesn't steer the shot; the camera's line and sway do |
| Little arbitrary spread | Part | The random cone on your shot |
| No hit markers, crosshair, slow motion | Built | (by having none) |
| A shared handling framework | Built | `WeaponViewmodel`, `GunKick`, `Sway`, `HeldHand` |
| The Colt first | Built, Sean | |
| A Schofield | Missing | Not in the arsenal (#733): Sean's call |
| Winchester, coach gun with their own feel | Built, Sean | #801 waits |
| Layers: hands, kick, camera, breath, lag, parts, wall, wounds | Built | Camera layers have no comfort settings |
| Report, body, action, reflection, impact, aftermath layers | Part | Synthesised; one room reverb; the aftermath is thin |
| Different in a saloon, a yard, a mine | Part | Indoors or out, and the fronts' slaps; no room sizes; no mine |
| The quiet: boards, breath, speech, a case falling, glass underfoot | Missing | None of these sounds exists for other men, most not for you |
| Occlusion and distance | Built | One ray; the balcony leaks |
| Loudness and options | Part | A limiter; no settings |
| Traits a man | Built | Under our names |
| Perceive, assess, choose, commit, reassess | Built | |
| Back out, lose nerve, surrender, help a friend | Built | |
| The same limits as you: cartridges, knowledge, hazards | Part | Endless loads; true position in the press and rage; fighters ignore fire; smoke hides nobody |
| Barks tied to the reason, no spam, from the man's place | Part | Text only; voice waits on #1150 |
| Injury that changes what a man can do | Built | |
| Wounded, down, surrendered and dead told apart | Built | `Mood` |
| "Harlan can't shoot unarmed people" | Not a rule | Sean, 2026-11-28: no rules; it's on the player. `shot_while_surrendered` and `nojustice.joe_saw` already carry the consequence |
| Stumble, drop, reach, fall against things before the ragdoll | Part | Reach, stumble and falling into furniture are in; no flinch (Sean's decision); no balance controller |
| Furniture that breaks, moves, overturns | Built | As cover for the gang: needs checking |
| Windows | Built | |
| Lantern fires | Missing in the valley | Fire is off there |
| Smoke changes what's seen, for you and for them | Part | For you only |
| Debris underfoot | Part | Timber blocks; small pieces don't |
| Damage that stays | Built | Bottles and lamps aren't saved; no repairs |
| Dropped guns change what men can do | Missing | Dropped, saved, never used |
| Doors that break | Part | A barred door breaks; none swings |
| Navigation follows the room | Missing | Static links |
| A weapon range lab | Built | `experiments/gun_lab/` |
| A saloon lab: three men, seeds, resets, a log, a bot | Built, wrong room | `experiments/gunfight_lab/`; not saloon B |
| Street, farmhouse labs | Built | The lab's street; `farmhouse_mission.gd` (#573 waits) |
| A mine lab | Missing | Not in the slice; leave it |
| 60 fps in a fight | Not met | See risks |
| 2-5 men, 20-90 s | Part | D: 15 s; D+: 36 s median |
| Three different ways through | Part | The lab's endings spread (dead, fled, gave up, you down); the hideout has four endings |
| No unjustified knowledge | Part | The lab's "unfair" count is the measure; the press and rage leak |
| The scorecard | Missing | No fight has been scored by a person |

**The brief's effort split, for this repo.** It gives enemy behaviour 25%, handling 25%, sound 20%,
impact 15%, environment 10%, ballistics 5%. Read against what exists, the work left is roughly:
**Sean's judgement and tuning from it first**, then sound, the fight's frame cost, what men know
(smoke, last-known place), and small completions (cartridges, picking up a gun). New behaviour,
new handling layers and ballistics need almost nothing.

## 3. How to extend what exists (no second anything)

- **One weapon rule set a gun, one shared handler.** Keep `RevolverState`, `ShotgunState`,
  `Winchester73State` as they are; put the trigger buffer and the "blocked pull" answer in
  `WeaponViewmodel`, where all three get it. A new gun (the Sharps, the derringer) is a new rules
  class under the same viewmodel base, as the Winchester was.
- **One fighter's mind.** Every fix goes in as a named entry in `OutlawBrain`'s fix list, switched on
  in the lab first, as D and D+ were. Do not write a planner. Do not split `outlaw_brain.gd` during
  the slice (the last two reviews say after it).
- **One knowledge path.** Anything a man knows about you comes from `Senses` (`last_known`, `sees`).
  Smoke becomes one more term in `Senses._visibility`, read from the smoke that is already drawn
  (`GunSmoke`'s clouds, `RoomLight`'s haze, the fire's grid where there is one). The press, rage, flee
  and tend code reads `last_known`, never `global_position`.
- **One sound path.** New sounds are ids in `SynthSounds` or recordings, played through
  `GameAudio.play` at the man's place, with an `Events.noise` beside them where a man should hear it.
  Rooms: `GameAudio.inside()` already casts the rays; let them size the room and pick among a few
  reverb presets. No acoustic simulation.
- **One log.** The lab's fight record is the combat event log. The scorecard file names the build,
  the arena and the seed, so a scored fight can be run again.
- **One harness.** The lab's `gf_fight`, its bot and its play keys, pointed at saloon B. No new
  scene, no "combat lab 02".

## 4. The plan (each step one session)

Steps C1-C4 are the brief's "combat vertical slice", set in saloon B. C5-C8 are ordered by what
Sean scores lowest in C4; the order below is the guess. Nothing here touches `human_body.gd`'s falls.

| Step | What | Needs | Done when | Model |
|---|---|---|---|---|
| **C1** | **The fight in saloon B.** A lab arena in the valley's saloon B at night: the three gang men, the room's own evening (a handful of townsfolk, the band), you at the door or the card table, by seed. The lab's matrix run headless (about 100 fights, D and D+), a play key, a film, `SCORECARD.md` (the brief's card, as a file to copy). **No behaviour changes.** | nothing | `baseline.md` for saloon B: length, who hits first, endings, unfair shots, cover changes, and the frame's cost by system; Sean has a build number and a key to press | Opus, medium |
| **C2** | **The fight's frame.** From C1's numbers: the first-shot hitch (materials made on first use), the cover search's long frames, the men's cost with the room's townsfolk. Cut waste only; nothing faked. | C1 | The saloon B fight holds the people budget with the room's cast, and no frame over twice the budget in 20 seeded fights (the exact line set from C1's baseline) | Opus, medium |
| **C3** | **The Colt's trigger.** A blocked pull answers (the dead trigger's click, the hand's small move); a press made just before the gun is ready is kept, as the Winchester's is; the lab measures press-to-shot in ticks; the wound and tuck numbers move to data; the random cone on your shot goes, if Sean says so (decision 3), with the gun lab's R50 before and after. | nothing (beside C2) | Tests for each; `test_gun_feel` green; press-to-shot is one tick when ready | Sonnet, medium |
| **C3b** | **Comfort settings** (added by Sean, 2026-11-28). In `Settings` and the options screen: volume (master, and guns and voices apart if the buses allow), and a strength each for view kick, view bob and gun sway on the view, down to off. They change what the camera does, never where the ball goes: the gun's own kick and sway stay. | nothing (beside C3) | Each setting saved and tested; at "off" the camera holds still through a shot and the shot lands where it did before; `test_gun_feel` green at the defaults | Sonnet, medium |
| **C4** | **Sean plays it.** Twenty fights or as many as he likes, D against D+, the scorecard filled once. A blind playtest agent plays it first (`tools/playtest.md`). This answers #349 and #257. | C1-C3 | A filled scorecard in `docs/playtests/`; D+ in or out; the two lowest scores named | Sean; a Sonnet session to write it up and set D+ |
| **C5** | **What they know.** Smoke and haze in `Senses._visibility`; the press, rage, flee and tend on `last_known`; fighters mind fire as calm men do. | C4 | The lab's unfair shots at zero over 100 fights; a test that a man behind his own smoke loses you; fight length and endings no worse | Opus, medium |
| **C6** | **What you hear.** Other men's steps (boards, dirt), their hammers, a body down, a case on the floor, glass underfoot; the gang's guns sound like their guns; two or three room sizes of reverb. All through `GameAudio`. (Sound lane.) | C4 | Each sound has a test that it plays at the man's place and is muffled through a wall; Sean listens in the C1 arena | Sonnet, medium |
| **C7** | **Cartridges and guns on the floor.** A man carries a counted belt; dry, he says so and then runs, gives up or goes for a gun on the floor; you can pick one up (its loads as they were). | C4; decision 4 | Tests: a dry man stops firing; a gun picked up fires what it held; the save keeps it | Opus, medium |
| **C8** | **The hideout, tuned.** What C4-C7 taught, applied to No Justice's fight: its posts, its men's nerve, the chance you get. | C4 | Sean's word on #349's "is it too hard"; `test_no_justice_whole` green; the four endings each reached by the bot | Opus, medium |
| **C9** | **The moment of the hit** (added by Sean, 2026-11-28; it reopens his 2026-10-18 decision to take the flinch out, so it starts with a choice, not a change). In the falls lab and the saloon B arena, the same seeded hits filmed with what already exists and is switched off: the recorded hit clips (`LibraryMotion.hits`, `Settings.library_motion`), the `dying`/`fade` muscle tone (`TONE_GAME`), D+'s `wince`, and a small flinch at a ball scaled by where it hit. Sean picks from the films; only his pick goes into the game. A balance controller stays after the slice. | C4 (his scores for impact say how far to go) | Before-and-after films for each option (the `human_body.gd` rule); his pick on by default with its dials in data; `test_falls`, `test_bodies`, `test_get_up` green; the fight's frame no worse | Opus, medium |

**After the slice** (an `after slice` issue each when someone reaches it, not now): fire in the
valley's fights (lamps that spill and burn); a navigation mesh that follows broken walls; voiced
barks (after #1150 and the takes); an active balance controller and the falls' open faults; repairs
the morning after; captions for sounds; the Sharps, derringer and
knife by #733's order; a mine.

## 5. Test plan

- **Headless, every PR** (already there; add as steps land): the guns' rules and reload counts; a
  blocked pull answers and a buffered press fires (C3); a man behind smoke is lost, the press goes to
  `last_known` (C5); each new sound is placed and muffled (C6); a dry man stops, a picked-up gun
  holds its loads through a save (C7). `config/test_map.json` gets a line so `outlaw_brain.gd`,
  `senses.gd` and `cover.gd` also run the hideout's tests (the week-3 review's canary).
- **The lab, per step:** the same 100 seeded saloon B fights before and after, D and D+, three bot
  styles. Compared: fight length, who hits first, endings' spread, unfair shots, cover changes, the
  longest quiet stretch. A step that makes these worse isn't done. Physics isn't bit-exact between
  machines, so compare medians over the seeds, never one fight.
- **Drawn:** one filmed fight a step (`film_posts.sh`), judged by a blind sub-agent against the
  step's claim, twice at most. Lavapipe crashed twice in saloon B on 2026-11-25: if it does again,
  say so and film in the lab's old saloon.
- **Profiling:** `tools/perf_bench.gd --world=valley --scene=gunfight` and the lab's `perf.py`, on
  the saloon B arena, with the room's cast in. The budget table is the gate. Render CPU in a fight
  has never been measured properly (the valley bench marks its 15.1 ms untrusted): C2 measures it.
- **Sean's play:** the brief's scorecard, copied to `docs/playtests/<date>-combat.md` with the build,
  arena, seed and his machine. One card a build that changes the fight, not one a step. No target
  number is proposed: the gate is the card's last question, "would you replay this without a reward".
  The brief's 4.5 of 5 from "independent playtests" needs more players than we have; the
  friends-and-family build is where that could first be asked.

## 6. Risks

- **People.** The valley bench: a gunfight's men cost 3.48 ms with nobody else in the room, 4.35
  with five townsfolk, 8.29 with 25, against 4.0. Men in or near a fight think at full rate by
  design. The week-3 review's finding 2 (unseen men think less often, resting bodies stop ticking,
  senses on a grid) waits on Sean in #1321; C2 does only what needs no such word. If the room's cast
  can't fit, the honest answer is a smaller room's cast in a fight (people do run out), not slower men.
- **Physics.** 54,129 of 65,536 bodies before the hotel; a limp man adds 17. A fight alone is safe;
  a fight with dynamite in saloon B breaks about 1,800 members (700 ms on the first frame, chaos
  bench). Keep dynamite out of the combat steps.
- **Hitches.** 700-800 ms on the first shots (mended to 78 ms in one bench, to be re-measured);
  `outlaw_brain` frames of 100-200 ms in the valley fight. A stall in a gunfight is the worst place
  for one: this is why C2 comes before Sean plays.
- **Navigation.** Static links in a room whose tables move. The gang's cover reads live geometry, so
  the fight mostly works; a man can still try a way that a fallen table blocks and give up on it. A
  mesh is after the slice. C1 counts "stuck" so we know how often.
- **Sound.** Synthesised reports are the weakest thing a new player will meet, and no step here
  fixes that: recorded gunshots are a licence and money question for Sean, not asked now. C6 adds
  what's missing, not what's thin.
- **Saves.** A fight's damage is kept; bottles and lamps are not, and a save breaks when content
  changes (week-3 review, 4). C7 adds one saved thing (a gun's owner). No step depends on the
  save being fixed.
- **`human_body.gd`.** 7,160 lines, Sean's before-and-after rule on every change, the falls still
  open. The plan keeps out of it except C7's pick-up, which touches `drop_gun` only.
- **Scope.** The brief reads as a quarter's work. Against the repo it is eight sessions and one
  evening of Sean's play. The risk is treating it as a new track: every step above is `slice` work
  on the slice's own room and the slice's own fight, or it waits.
- **Judging by numbers.** The lab made fights longer (15 to 36 s) and Sean's answer was about the
  frame rate. Numbers catch dead fights; they have not yet told us a good one.

## 7. Owner decisions (only Sean's)

1. **The Schofield.** Not in the arsenal (#733). Recommended: **no**; if wanted later, as a gun some
   other man carries, not an eighth for you.
2. **Shooting the unarmed.** Answered 2026-11-28: no rule; it's on the player. Nothing to build.
3. **The random cone on your own shot** (0.35° aimed, 1.6° from the hip, on top of the sway).
   Recommended: **take it out**, so a miss is always the sway, the kick or you. It changes the feel
   of an approved gun, so it is Sean's.
4. **Picking up a dropped gun.** Recommended: **yes for the Colt and coach gun** (they are in the
   arsenal already), loads as they lie. It is a new verb for the player.
5. **How much of this is in the slice.** Recommended: **C1-C4 as `slice`** (four sessions and his
   play), **C5-C8 as `slice` only after his scorecard**, the rest `after slice`.
6. **Where he plays the trial fight.** #349 and #257 ask him to play D+ in the old saloon.
   Recommended: **play it in saloon B after C1-C3 instead**, and close those two into the new issue.
7. **Fire in the valley's fights.** The brief's falling lantern needs the fire system in the
   valley, which costs frame time nobody has measured there. Recommended: **after the slice**; until
   then a shot lamp goes dark.

**Answered, 2026-11-28** (Sean, #1347: "yes to all your recommendations"): 1 no Schofield; 3 the
cone comes out; 4 guns can be picked up; 5 C1-C4 are slice work; 6 D+ is played in saloon B (#349
and #257 closed into #1349); 7 fire after the slice. He added: sound really needs improving, so
**C6 runs straight after C1**; the gun reports are remade from recordings in the sound lab as the
dynamite's were, with a board for the sound effects (#1350); and two steps joined the plan, **C3b**
(comfort settings) and **C9** (the moment of the hit).

Not asked again: "may unseen men think less often" is #1321's finding 2. Recorded gunshots, a
navigation mesh and voiced barks are not decisions yet.

## 8. The first task

**C1: the saloon B arena in the gunfight lab, with its baseline and a build Sean can play.**

Why this one: it changes no behaviour, so it can't break the slice; it is the brief's own first
checklist line ("establish the baseline and record the existing encounter"); the harness, the bot,
the measures and the play keys exist and only the room is new; and every later step needs its
numbers (C2's frame, C5's unfair shots) or its build (C4, Sean's card). The brief asks whether a new
scene or a lab is cheaper: the lab is, because it is already built, and saloon B is already in the
valley, so the answer is the old lab in the slice's room.
