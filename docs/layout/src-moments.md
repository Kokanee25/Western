## src/moments

**Showcase moments** (`src/moments/moment.gd`, `Moment`; docs/briefs/showcase-moments.md): a
situation from data, `config/moments/<name>.json` (who, where, the hour, the clips, the lines, the
timings; `script` names the moment's own class), played out by the systems. Started by the dev
bridge (`moment NAME [key=value]`, `moment_result [wait [S]]`) or at launch with `-- --moment=NAME`
(`Moment.maybe_start`, from `main.gd`); `result()` says what happened, `reset()` takes its people
and props back out and puts a whole chair back. **The card cheat** (`card_cheat.gd`, `CardCheat`):
Earl sat back at the saloon's front card table in the chair whose back faces the door (posed first,
his weight on the seat half a second on), Cody in from `saloon_door` on `walk_angry` (steered;
`walk_to` if a wall stops the clip's travel), onto a mark and a line worked out from the kick clip's
strike marks so the boot's mid-swing is the right back post (`reach_k` 0.65 of its reach; pose to
pose, #204's spot and blow), the kick, a step clear, the draw (`draw_gun` at the clip's mark or
45% in), to a spot off Earl's head, `stand_over` looping with the lines, `hold_s` then a timeout:
nothing dies; Earl stays down under the gun (`rise_ok` off). `experiments/card_cheat/`: `run.py`
(N runs through the bridge, `tally.md`), `film.sh` (bar, door, old against new), results by date.

**Acts** (`src/moments/act.gd`, `Act`, a `Moment`; roadmap 3.5, docs/missions/BUILD_ORDER.md 0.1, the
first cut by the sheriff on the road, #746): a story scene's extras over a moment: `line(beat, band)`
from the data's `lines.<beat>.<band>` (a list said in turn), the band by a man's blood loss
(`band_of`: `bands`, default clear < 0.22, weak < 0.32, fading; `out` not conscious), `speak` (Events.spoke:
his mouth and the subtitle), `prompt` (PlayerWounds.say), `card(text, s)` (a black screen and a typed line:
a stand-in for what isn't built), `fact(key, value)` (StoryState, stamped with the clock), `timeline`.
Every moment is in the group `moment` (the bridge's `moment_result` finds one it didn't start).

**No Law's murder** (`no_law_murder.gd`, `NoLawMurder`, a `CardCheat`, which is an `Act`; #773; data
`config/moments/no_law_murder.json`; `tests/test_no_law_murder.gd`): started by ValleyFolk (its
`hour` 22 on the first night, or from `earliest` once you've played `after_hands` hands at the table;
`murder_auto`, `-- --no-murder`) or the bridge's `moment no_law_murder`. The stranger (ValleyFolk's
act man) walks in and sits in the free chair you're not in; `after_s` on, Cody (a stand-in model) in by his `in` places; within `stop_m` of the table the game
`interrupt(&"cody", true)`, you `PlayerSeat.hold`ed if sat there, the stranger's warning, every folk brain `hush`ed;
the accusation, Earl's reply, then CardCheat's beats (turn, kick, after_kick, draw, approach) on
Earl's chair; over him Cody aims and fires (a real ball at the data's `aim`, since #1057 `subclavian_r`'s
middle where Earl lies, `_aim_point`: Ballistics, smoke, flash, sound, `shot_fired`; again only if it missed
him, or while he lives if `aim` is "head"; measured: lung, subclavian artery and vein, ~25 ml/s, dead ~146 s on),
"no law", holsters and walks out by `out`; 1.6 s on the barman's
line (the hush down to `hush_s`). After (`after` state, also on `cody_down` and stalls): the stranger's
word, you let go, he and Cody walk off and are taken out of the world once clear of the table and out
of your sight; the drifter and the miner `send_off`. StoryState `nolaw.murder` (begun once Cody's in, earl,
done; over before he came in, `played` false: nothing written, and ValleyFolk tries again a minute on),
`nolaw.seen_from` (table, yard, heard, away), `nolaw.witnessed`, `nolaw.earl`. Cody (#796: not the red shirt;
the role `cody`, the blacksmith's model) shouts his accusation as he's taken in off the street; the stranger's
warning `warn_after_s` after it. **The night's over** (#1527, `night_over`; ValleyFolk on an hour in `night_over`, 05-18,
or any `hours_passed`): the table's `cody` hold, the scene hold and Cody or the stranger still on the act (an `act`
anywhere is `_story_on`: the barkeep's "held") let go, as only a load did.
**Your answers that night** (#1284; Harlan unarmed; data `answers`; `did`): the hold breaks only on your shot or a
drawn gun (`breaks`); your hands on Cody and a glass at him are the scene's own (`answers`: `SceneHold.answers_for`
keeps TownRegard, TownNews' rough handling and a townsman's shove word off them). G (group `shout_takers`:
`shout_words`/`shouted`, PlayerWounds) once Cody's in: "Earl! Behind you!", Earl up out of his chair before the kick
(then cast; Cody draws on him standing), Cody's word at you. E sat (`PlayerSeat.hold`'s breaker, `seat_breaker`): up
out of the chair (the stranger's word), at Cody with a shove if he's within `grab_m` (`grab_target`; from the south
chair he's 3.5 m off: walk up and E). A shove, a kick or a glass (`throw`, `throw_at`) at Cody: `_cody_answers`, he
turns on you (gun up if out, his line, `answer_s` once on his feet; down past `rise_wait_s`: cody_down), then
`stand_down` and back to his beat. Each: `_answered` (TownRegard `warned_earl` / `grabbed_cody` / `threw_at_cody`
for the men within `room_m`, TownNews.night), facts `nolaw.warned_earl`, `nolaw.went_for_cody`; sat still through
it all, `sat_still`.

**The Loudmouth's bit** (#810 step 2; `src/moments/loudmouth_bit.gd`, `LoudmouthBit`, an Act; `config/moments/loudmouth_bit.json`;
`tests/test_loudmouth_bit.gd`; walk `experiments/first_night/loudmouth_bit.txt`): No Law's night 1, started by ValleyFolk
(`FolkDayBook._maybe_bit`) from `hour` 20:30 to `until` once you're in saloon B's bar room (`SaloonRoom.you_in`) and he's in at
the bar; its hours past without you, `missed`; never with `murder_auto` off; bridge `moment loudmouth_bit`. Not on #902's stage
(upstairs, out of the bar room's sight): fact `nolaw.bit` = on gives his day the `bit_corner` block (the piano corner) and he
walks there himself. The room's floor is his (`SaloonRoom.held_by`), the band hushed; each beat a town-script line (scene `bit`,
PROPOSED, text only) said with a `tell` bit, then `SaloonRoom.answer_joke`: men who `sees_man` him laugh / grin / groan (a
heckle, `room.heckle`), `friends` sour at the sheriff joke (`room.not_funny`). Trouble, the murder or his hurt cuts it (`bit.cut`).
Facts `nolaw.bit` done / cut / missed (a stale `on` after a rebuild: missed). **The murder waits** (`_maybe_murder`): never while the
bit's on; from `earliest`, sat at the table with a hand dealt you (`you_at_hand`) after `after_hands` played with you, and the bit over; never sat, its fallback `hour` 22.

**No Law's carry** (#1057; `src/missions/no_law_carry.gd`, `NoLawCarry`, an Act; `config/moments/no_law_carry.json`;
`tests/test_no_law_carry.gd`): started by ValleyFolk (`_carry_step`) once the murder's shot is fired, Earl breathing
and the barkeep's said there's nobody to fetch (`NoLawMurder.fetch_said`); bridge `moment no_law_carry`. ask (the
barkeep's after.help twice; nobody else steps up; Earl dead uncarried: `left`) -> carry (PlayerCarry has him:
`nolaw.carried_earl` yes, after.lifted, carry.earl while he can talk) -> knocked (ValleyFolk.knocked at `doctor`
with Earl's body within `door_body_m`, or `hear_s` there and no bang, #1879: carry.door_wait as a voice through the door) -> door (`answer_s` on,
`call_out` the doctor, to Earl; carry.door, carry.two/this_one by `sheriff.care`, carry.lay x2) -> lay (Earl dead
and let go in the `front_room` rect, or you `leave_m` off / `lay_timeout_s` and he's out of your sight: moved to
`laid`, `ValleyFolk.lay_out`) -> `laid`: `nolaw.earl` doctor's. Also `nolaw.earl_died` (yard, street, door,
front_room), `nolaw.knocked`, `nolaw.blood_on_you`; let go of on the way and left: `left_on_way`. Lines by the
script's ids (docs/scripts/no_law.json). The body laid out: `ValleyFolk.laid`, the sheet a drawn stand-in.

**No Law's morning after** (#796; ValleyFolk, `config/valley_folk.json` `morning` and `talk`): the murder done
and the clock round to the day: `nolaw.morning`; Earl's body to the undertaker's once you're off it
(`to_undertaker`: `gone_for_good`, `nolaw.earl` undertaker, `death.earl`; laid out at the doctor's, #1057, only
once `nolaw.sheriff` is dead: SheriffDies' doctor says morning.body as you pass him, `_by_earl`); day folk at `post.lot` posts on the
walks say lines by the story's facts (`says`, `ValleyFolk.story_holds`: a value, a list, "*", "!key");
from `sheriff_from` the sheriff's last day starts (`start_sheriff_dies`).

**Said again on a stall** (#1874, the direction pass; `src/moments/stalls.gd`): `Stalls.due(beat, waiting, now, after_s)`, one
timer a beat, true once when `waiting` has held `after_s`, never once it stopped holding. `Act.again(beat, waiting, band)`
reads `again_s.<beat>` (times `again_pace`) and says `lines.<beat>_again`; `Act.agains` is its Stalls. Every beat and its
owner: `docs/scripts/direction.md` ("Where each line lives"); tests `tests/test_direction.gd`.
