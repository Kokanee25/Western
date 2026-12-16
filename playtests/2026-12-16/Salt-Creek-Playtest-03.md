# Salt Creek | Playtest 03

**Walk-away route • The New Occidental • Day Two at Doc’s**

Western `e924eae39f75bb30499a671cededaf07c99a3826` · Godot 4.7.2 · Local headless playtest

**Priority for Claude Code — reproduce the dawn reload first.** The story remembered Harlan’s choices, but the sheriff’s bedside scene started before the town was ready. Both reloads of the same save left the scene waiting for an interaction with actors that no longer existed. The included save lets you investigate without replaying Day One.

## 1. Day Two reload can stall the sheriff’s scene

### Reproduction on the unmodified build

1. Use the included `slot1.save` in an isolated test profile. It is a real save from the spare cot in Doc’s sick room, Day Two at 06:00. Harlan left the sheriff on the road and later carried Earl to Doc. Keep any existing player save separate.
2. Start a mission-enabled valley, then use the test bridge’s `continue` command. In this headless setup the command loads the slot directly. The title-screen UI was outside the test.
3. At two and seven seconds, capture `read screen 30`, `story`, `read player`, `read people` and `saves`. Wait beyond the 12-second hold timeout, then read `moment_result` and the engine log. Repeat from the original save.

**Expected.** The journal says to stay about town. The sheriff’s scene should start at or after 07:30, once the saved clock and town are ready. At dawn, Harlan should be able to leave the room or wait. The cast should be present when Doc asks for help.

**Observed.** At 06:01, the game displayed both “Stay about town. Doc will send if he’s worse” and “Hold E: hold him down while Doc works.” The nearby actors did not include Doc, the wife or the dying sheriff. In each run the scene reported `sheriff_dies`, state `room`, beat 6, waiting `hold`, with an empty cast. The scene’s own timeline recorded setting the sheriff to dying, but the loaded story had no `nolaw.sheriff` fact. In the first run I also failed to walk out by several assisted routes. Treat those path failures separately from the confirmed script errors.

| Check | First Continue | Second Continue |
|---|---|---|
| Story values and timestamps vs. dawn | 52 of 52 matched | 52 of 52 matched |
| Cash and position | $2.75, spare cot | $2.75, spare cot |
| Save loader’s missed items | None reported | None reported |
| Scene at last check | Still waiting at 06:42 | Still waiting at 06:09 |
| Freed actor errors at line 623 | 5 | 5 |
| Repeated errors at line 645 | 3,574 | 960 |

The error counts reflect different observation lengths. They are repetitions of two failures. The game still answered bridge commands. The problem was progression through this scene.

**Evidence.** In `route.jsonl`, compare rows 499–501 before Continue, 505–519 and 542 on the first load, then 554–565 and 574 on the second. Row 542 records the scene’s own timeline. The first load was observed beyond the scheduled interaction timeout. I stopped at 06:42 on that run, so whether the unmodified game could recover later is unknown.

### What to inspect

- `GameReset.load_save` restores story facts before rebuilding the valley. In `src/world/valley_world.gd`, `_load_pending()` waits 15 physics frames before applying the saved state.
- `src/people/folk_day_book.gd` calls `_morning_step(h)` from `_step()`. The morning is already recorded, and an hour inside the daytime window can start the scene. Check the hour during that initial load window.
- `src/people/folk_save.gd` restores the town roster and removes actors absent from the save. Verify which actors the scene has already captured at that point.
- In `src/missions/sheriff_dies.gd`, line 623 tries to assign a freed actor to a typed variable. Line 645 passes a freed doctor to `_say()` before the code can resolve or time out the hold. The log also reported a freed object while iterating the cast at line 335. A null check alone would leave the early start unexplained.

### Diagnostic comparison

I ran a separate copy with a single guard at the point where `FolkDayBook._morning_step()` would start the scene. It returned if `SaveGame.load_waits()` was true. I logged the attempted start and the actual start. The exact test change is in `diagnostic-only.diff`. This was a local experiment, not a production fix.

**The guard caught an attempted start at 12:00.** At that point both `coming_in` and `loading` were false. Given the implementation of `load_waits()`, the pending save was what caught it. Testing `loading` alone would miss this case. The same unmodified save restored at 06:00. At 07:18 the scene had still not started. I accelerated the idle wait to 3×, then restored normal speed before 07:30.

At 07:30 the scene began once with Doc and the wife in the cast. The wife correctly mentioned the freighter. Harlan nodded, received the deputy’s badge and heard Doc explain the acting sheriff arrangement. The sheriff died, Doc took responsibility as acting sheriff, and the funeral was scheduled for the following morning at 10. By 08:22 the scene had finished. There were zero `SCRIPT ERROR` entries in this diagnostic run. Missing asset warnings and exit cleanup warnings remained. See `probe.jsonl` rows 7–32, 83, 121, 152–154 and 164–173.

**Two follow-ups from this diagnostic run only**

- The bedside prompt appeared at 2.9 m. I held E for three seconds, but `nolaw.held_him` remained false. The scene starts within 3.2 m, while `SheriffDies.claims_use()` requires less than 2.2 m. Test a “move closer” cue before showing Hold E outside that range. The scene continued by timeout.
- The journal attributed the funeral time to Doc at 226.72 seconds. Doc said “He’s gone, ma’am” at 229.23 and announced the funeral at 250.52. The notebook gave away the news 2.51 seconds before Doc confirmed the death and 23.80 seconds before he announced the arrangements. Keep the immediate death fact, but consider delaying the spoken-detail cue until Doc has delivered it. The notebook also sent Harlan to Doc’s while he was already beside the cot.

**Recommended fix to evaluate.** Defer the time-based scene start until the pending save, clock and roster have settled. Re-evaluate eligibility on the next normal tick, including saves from after 07:30. Check stale actor handling separately. The comparison is strong evidence for the load-order cause, but it covers one save and the headless path only.

### Regression tests to add

Reproduce the order of operations with a real scene reload, rather than testing only a dictionary round trip. Cover the spare cot and a home save, both before and after 07:30. Exercise good care and the “left him” route. Require one valid scene, a live cast, a working hold or timeout, and a single outcome. Check that the morning facts, Earl’s location, cash and journal remain correct. Relevant suites include `test_save_game.gd`, `test_sheriff_dies.gd`, `test_body_stages.gd` and `test_notebook.gd`.

## 2. The poker glass can take priority over standing and helping Earl

The stand prompt appeared at 821.50 seconds. The journal asked for help at 838.45 seconds. The input sequence points to a served glass taking priority. The first attempt to leave the table did not move him. By the time he got up, he was holding the glass.

| Capture | What happened |
|---|---|
| 370–377 | The chair was released and Harlan’s hands were empty. I tapped E. Walking toward Earl moved Harlan 0.0 m. |
| 384–386 | I tapped E again. Harlan stood and cashed out 19 chips. The drink state now showed a shot glass in hand and zero sips. |
| 394–402 | Near Earl, I tapped E. The drink changed from held to dropped. A glass shard cut Harlan’s shin. The wound count went from zero to one. Earl was still on the floor. |
| 408–411 | I looked at Earl and tapped E again. The carry began. |
| 478–501 | The injury later prevented sleep. I used the game’s B action, then slept successfully. |

The sequence is confirmed. There was no immediate drink snapshot between the two seated taps, so the exact input that acquired the glass is inferred. The cut coincided with the drop, but the capture does not identify which shard caused it.

**Why it matters.** A player following the rescue prompts can spend multiple presses managing a drink without understanding why. Keep the glass and its physical consequences. Clarify which action E will take when Cody releases the chair and when Harlan reaches Earl.

**Where to look.** `NoLawMurder._release_you()` presents the stand prompt. `PlayerSeat._physics_process()` defers to a served glass. `PlayerDrink._e_input()` prioritizes a held drink and `PlayerCarry` also checks who claimed E. Test the same chair with no drink, a served drink and one already held. Record seat, drink, carry, prompt and wounds immediately before and after each press. Check ordinary drinking still works outside the rescue. Suggested suites are `test_night_one_drink.gd`, `test_card_seat.gd`, `test_drink.gd` and `test_no_law_carry.gd`.

## 3. What worked on the walk-away route

The choice became most convincing at Doc’s door. After Harlan refused the sheriff that morning and brought Earl in that night, Doc said **“This one you carried.”** The earlier rescue route had earned “That’s two you’ve carried to this door today.” Keep both versions.

| Moment | Recorded outcome | Route rows |
|---|---|---|
| East Road | A shake drew a reaction. Walking away committed “left him.” The freighter card and journal agreed. | 13–34 |
| Invitation | The well-dressed man placed Harlan on the East Road without crediting him with the rescue. The invitation still arrived. | 31–34 |
| Hollis | Loudmouth said Harlan left the sheriff. Seven seconds later, Hollis credited the freighter. The previous contradiction was absent. | 48–54 |
| Livery | Hiram was inside for dinner on my first approach. I came back, paid 50 cents for feed and 10 cents for the hinge, and heard the sorrel clue. The ride menu stayed closed during the conversation. | 70–105 |
| Clarion | Bérubé referred to the freighter. I confirmed the location and denied hearing a name. The story recorded “told” and retained “left him.” I did not verify the printed newspaper. | 106–187 |
| New Occidental | The $1 buy-in appeared before sitting. At 19:30 the notebook said “He’ll find me at the New Occidental. Might as well sit in.” Earl and the drifter played. Harlan won the first hand with a pair of jacks. | 199–226 |
| Stranger | He addressed Harlan around 21:14 and spoke about the sheriff being shot on the East Road. He did not credit Harlan with carrying him. | 300–314 |
| Cash | $3.40 at the start, less $0.50 feed, $0.10 hinge and $1.00 buy-in, plus $0.95 cashed out. Day Two began with $2.75. | 481–501 |

The first trip to the livery stopped short on an assisted walk. Returning from the street worked. This run completed the invitation before visiting Hollis, so the previous issue engaging Hollis while the messenger departs remains untested.

### Earl’s handoff in the screen log

| Screen time | What the player was told |
|---|---|
| 821.50 s | E to stand up |
| 838.45 s | Earl was breathing and needed Doc |
| 942.48 s | Doc answered the knock from inside |
| 949.92 s | The notebook said to wait for Doc and do as he said |
| 954.97 s | Doc acknowledged the single carry |
| 957.78 s | Doc asked for Earl to be laid in the front room |
| 968.92 s | The carry-in prompt appeared |
| 975.52 s | The notebook suggested sleep after the handoff |

Earl was alive at the door at 22:51. After the knock, the story recorded death at the door and the carry remained active. The sleep instruction arrived **6.60 seconds after** the carry-in prompt. In the previous playtest it had arrived **19.42 seconds before** it. The morning record now says Earl died on the doctor’s step. The undertaker’s stage changed from “in” at dawn to “cellar” by 06:42. The window display and burial were not evaluated.

One small wording issue remains. After Doc had answered and given instructions, the journal still described him as coming to the door. The immediate prompt was usable. A second journal line once he asks for the front room would help anyone returning to the game mid-conversation.

## 4. Rescue script comparison

I separately ran `tools/playthroughs/opening/1_press_the_wound.txt`. The first comparison stopped responding during the nine-second treatment. The engine log did not establish why. A retry with reduced terrain decoration completed in 3:01 of simulated play on the same commit. The script used E, packed the wound, got good care with 9.8% loss at Doc’s and recorded both `handed_in = true` and `taken_in_by = "you"`. This confirms player placement rather than Doc’s fallback.

The runner logged nine timing notes. Six were successive one-second countdown labels. Review the sheriff’s opening question, the brief pickup prompt and the roughly 40-second wait for “take him up” before filming. The remaining two opening scripts were not run through the automated runner.

## 5. Scope and evidence

- The main playthrough used a fresh local save, native Linux plugin from the tested build and Godot’s headless test bridge at a fixed 30 fps. It used assisted walking, looking, dialogue gestures, chair waiting, cards and normal bed saving. I used 2× simulation speed for sections of travel, waiting and poker. The carry and original reload observations at the cot were at normal speed. No teleporting, direct clock setting or injected mission outcomes.
- An initial parallel launch ended with exit 137 during memory pressure. I restarted the route with isolated saves and ran the comparison separately. The local checkout had incomplete art and audio resources. The completed route and rescue retry used `--no-scatter --greybox-ground`. These results cover interactions, story state and runtime errors. They do not evaluate rendered appearance, sound, hardware performance or unaided navigation.
- The main route and both failing loads used the unmodified build. The diagnostic experiment is explicitly separated in section 1. No source fix was committed, no external issue was posted and no paid GPU was used.

### Using the evidence bundle

The ZIP includes this report, the original spare-cot save, filtered bridge captures, engine excerpts, a diagnostic diff and opening summaries. Run `python3 verify.py` in the extracted directory to verify the captured results offline. Row references are one-based. Each capture keeps one row per command and selected response fields. Screen seconds use `shown_at`, which excludes pauses. Repeated screen history is normal. Cash fields are in cents.

To run the save on Linux, put it in a fresh Godot profile. From a prepared repository with the matching native plugin, the following example uses a new temporary data root. Set the first variable to the extracted bundle’s directory.

```bash
bundle=/absolute/path/to/extracted-bundle
profile=$(mktemp -d)
export XDG_DATA_HOME="$profile/data"
export XDG_CONFIG_HOME="$profile/config"
export XDG_CACHE_HOME="$profile/cache"
saves="$XDG_DATA_HOME/godot/app_userdata/Salt Creek/saves"
mkdir -p "$saves"
cp "$bundle/slot1.save" "$saves/slot1.save"
python3 tools/bridge.py start --headless --fps=30 --size=1280x720 --wait=600 --game-args=--world=valley,--missions,--no-scatter,--greybox-ground
python3 tools/bridge.py "continue" "wait 2" "read screen 30" "story" "wait 5" "read people" "wait 10" "moment_result" "saves"
python3 tools/bridge.py stop
```

For a direct comparison with the captures, use the same slot for both reloads. Do not overwrite a personal save. After any fix, test a normal rendered launch and the actual Continue card too.
