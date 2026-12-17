# Salt Creek | Playtest 05

**The Funeral and No Justice · December 16, 2026 · Claude Code handoff**

Tested [Western main at 6335aa2](https://github.com/Kokanee25/Western/commit/6335aa23832734355da15da850b88d69f9334139), including PRs #2002, #2005, #2006, #2008 and #2009. Godot 4.7.2 on Linux, Jolt, locally compiled native plugin. All tests used disposable copies. No changes were pushed.

**Fix the load order first, then the funeral cast.** Three Day Two loads started the bedside scene too early. A separate Day Three reload let the Baron address an absent widow and marked the funeral attended. The staged attendance test passed, as did all four scripted No Justice outcomes and both Kett subtitle checks. Keep the saved route in the regression suite alongside the staged tests.

## 1. Day Two | Continue still breaks the bedside scene

**Reproduced on three of three unguarded loads across two clean profiles.** The dawn save is the one created during Playtest 03. In the first run, the screen showed Day Two at 06:00, then the notebook told Harlan to wait for Doc at 0.65 seconds. At 1.22 seconds the game asked him to hold the sheriff. At 06:04 the scene was still in the room waiting for a hold. The sheriff was missing from the scene's result, and the story had no corresponding sheriff fact. Repeating Continue in that profile produced the same prompt at 10.78 seconds on the continuous screen clock. The second profile reproduced it independently.

The main run logged 756 failed calls to `SheriffDies._say` over two loads. These are repeated calls on freed actors. Treat them as one blocking fault. I did not wait indefinitely to see whether it would recover.

**Controlled comparison.** In a separate, smaller world around Doc's, I used the conditional diagnostic from Playtest 04. With the guard off, the scene started at the temporary hour of 12:00 even after waiting two seconds before Continue. With the guard on, the same load deferred the noon start and started the scene at **07:30**. Holding E for three seconds worked, the nod registered and the scene finished with Harlan deputized. This is evidence for the cause. The guard is a test change only.

**Where to start.** Check `FolkDayBook._morning_step` in `src/people/folk_day_book.gd`, then `ValleyWorld._load_pending` and `FolkSave.load_dict`. The latter calls the day book while it is still restoring the cast. Reconcile a due story scene once, after the saved time and cast are ready. Verify that an afternoon save still starts a due scene. Include a second Continue, a successful hold, a timeout and a nod. A pass needs one scene and no freed actor calls.

### Two things the successful scene exposed

- **A valid hold gets a refusal.** The hold prompt appeared at 60.92 seconds. The bridge confirmed Harlan was 1.5 m from the cot and the scene was waiting for the hold. At 62.80 the game displayed “Not now: there's something going on.” The scene recorded `held_him=true`. Check `PlayerSleep._physics_process` and its bed interaction alongside `SheriffDies`. Let the scene own E during the hold. Verify that ordinary sleeping still works afterward.
- **The notebook still beats Doc by 23.86 seconds.** The funeral entry appeared at 88.62, even before Doc told the widow he was gone at 91.20. Doc gave the funeral time at 112.48. Record the death when it happens. Give the player the funeral details when someone tells him, with a fallback for a missed conversation.

Evidence is in the `dawn`, `first` and `control` folders. The first two use unchanged game code. The last has both the unguarded and guarded loads in sequence.

## 2. Day Three | The widow can be alive at Doc's and absent from her husband's funeral

**This was the most important new finding.** Playtest 04 reached the funeral by sleeping and continuing in the same session. This time I started a new process and loaded the Day Three dawn checkpoint. A player who turns the game off for the night can get a different scene the next time they play.

The save itself contains the widow and Doc. Both are marked `act` and present in the world. After loading, the widow was alive in the sickroom, in state `in`. At gathering time the funeral reported `no wife`. She was still at Doc's when I checked at 11:04. The undertaker remained `called` at his shop. The barkeep joined this time, and the townsman joined late. At the end of the first watch, the roster counted ten, but Doc was roughly 252 m from the grave. Being counted does not establish that a speaker reached the scene.

I stood 4.2 m from the grave with the watch at 09:53. At 11:04 the funeral was still gathering, with no service lines or attendance credit. I stopped that run before the fallback. The game's normal day lasts 45 minutes, so the configured 150-second gathering allowance after ten takes the watch to roughly 11:20. This matters when timing a reproduction.

**The longer replay confirmed a story break.** I loaded the same save, skipped the cot struggle, watched the shop, then stood by the grave from before ten through the end. The service waited until about 11:20. The watch read 11:22 at the first sample with the prayer underway. By 12:11, `nolaw.funeral=attended`, `nolaw.offer_heard=true` and `baron.met=true`. The widow was still in the sickroom. Doc was at his building, roughly 249 m away. The game completed the service anyway.

| Screen seconds | What Harlan got |
|---|---|
| 230.72 | The preacher began. |
| 253.87 and 259.42 | Both townspeople spoke. The barkeep remembered the sheriff always leaving his dime. Keep that line. |
| 272.82 | The Baron made his offer to the widow. |
| 289.15 | He apologized. Her refusal never played. |
| 296.55 | The notebook sent Harlan to Doc tomorrow. |
| 299.97 and 307.98 | The Baron addressed Harlan and mentioned the spring. |
| 318.22 | The foreman greeted the deputy. The scene ended without the widow's acknowledgment or Doc's invitation. |

In the previous playtest, Doc spoke after the notebook. On this reload, **he never spoke the line at all**. The recorded heard lines omit `refuse`, `you_came` and `doc_tomorrow`. The fact `nolaw.doc_word` remained unset. In `config/notebook.json`, separate the fact of burial from learning about Joe. If Doc misses the player, let the town relay do its job. Prevent the Baron from delivering one side of an exchange when his listener is absent.

The funeral's most revealing moment is the widow cutting the Baron off before her husband is covered over. Losing that reply makes the Baron appear to apologize to himself. This deserves the same priority as getting the service to start on time.

### Why the widow is a strong lead

1. Read the saved actors in `save-actors.txt`. In `src/people/folk_save.gd`, `load_dict` changes an `act` or `called` actor to `in` when already present.
2. In `src/missions/funeral.gd`, `_gather` asks for the widow by `take`. It reuses a previous scene's actor if that actor is still marked `act`. The loaded widow is now marked `in`.
3. In `src/people/folk_roster.gd`, `take` returns null for an act character who already has a live instance. This matches the funeral's missing-wife log. The new borrow fallback for townspeople covers a different path.
4. Test a narrow handoff of the existing living widow. Confirm that a single instance leaves Doc's, reaches the grave in time to refuse the Baron's offer, acknowledges Harlan in character and leaves normally. Keep the existing dead and unavailable character rules. Compare uninterrupted sleep against quit and Continue using the same save. Check who is actually within earshot, the coffin and both bearers, and what the notebook knows.

### Cot and hallway

On Day Three, facing the aisle and holding W moved Harlan about 40 cm. Three subsequent walk attempts ended at (75.67, 0.73, −20.13), near the position where Doc was later recorded. I used test placement at the undertaker's steps. This is a reproducible snag on this route. It does not prove the player is permanently trapped or that Doc alone causes it.

On the Day Four save both Doc and the widow were out of the room. I used A, W, D and W, then tried the hall doorway, hall and front steps. Harlan could sidestep along the room side of the partition, but the three walk commands still fell short. I saw “E: shut the door” repeatedly. The bridge's walk command can open doors automatically. At least one version of the snag survives without either actor in the way. Check the collision at the open door, around (75.28, −19.56) in world XZ, against the east hall doorway in `config/buildings/doctor.json`. The successful front-door entrance from the steps is a separate test.

In the smaller Day Four comparison I aimed at the hall door, pressed E and waited. The prompt changed from open to shut. Forward input and a walk to the measured centre of the opening still failed to cross. Verify the door's actual angle and collision in a rendered build before calling this a hard lock.

## 3. Day Four | No Justice

I started from the Day Four dawn save made during the previous uninterrupted story. That file already has the funeral marked attended and Doc's word recorded. This is independent of what happened on the new Day Three reload.

**Joe missed a plausible yes.** He asked “I'm going today. You coming?” at screen time 88.10. I nodded as the line was displayed. The bridge finished that gesture at 90.97 and the prompt appeared at 91.07. The office was still waiting. At 116.08 Joe replied “No. ... All right.” The good part was that I could still go along. Following him to the horses registered `nojustice.met=followed` and the ride began at 121.00.

**Prompted control.** On a second Day Four load I waited until the scene reported that it was listening. The prompt appeared at 98.30 seconds. Joe answered affirmatively at 100.37 and the game recorded `nojustice.met=nod`. Both routes reached camp and then the trail.

In `NoJusticeCamp._office_step`, gesture tracking starts with the wait beat. Try accepting a deliberate nod during the final question, as the bedside oath does. Keep unrelated earlier head movement from answering Joe. Retest an early yes, a prompted yes, a shake and walking out without answering.

**The notebook stayed behind.** At camp Joe asked me to wait by the horses. As late as noon the newest entry still pointed to Doc's office. At 12:06 the trail entry had taken over. Update the instruction when Harlan joins Joe, on both `nod` and `followed`. Leave the declined route alone.

**Joe's walk needs a visual check.** The mission log reported a skipped waypoint 50.3 m short on the way to the survivors. Two samples ten seconds apart put Joe only 6.1 m from Harlan. The screen said he went on alone among the burned lodges. The conversation carried on. The prompted comparison also logged the 50.3 m miss. Inspect `NoJusticeCamp._walk_joe` where it drops a stalled waypoint after four seconds, and the path assigned by `to_them`. Check what blocks him and whether the card matches where he actually went.

The Day Four route nevertheless reached the hideout approach at 12:49. The long walk command marked `arrived=false` because the mission moved Harlan to the next scene. I stopped before the encounter. The branch checks below start from separate fixtures.

### Scripted ending checks

All four whole-mission checks reached `nojustice.over=true`. The runner exited with code 0, four passes, zero failures and no file-level leaks. Each route logged **three movement stalls** at the office entrance and exit. The fixture moves Harlan past a stall, so completion does not clear the doorway issue.

| Route in the test | Joe's trust | Camp reaction | Result |
|---|---|---|---|
| Arrest | strained | waiting | Kett in jail |
| Revenge | kept | avenged | Completed |
| Murder | broken | avenged | Completed |
| Outside | taken | avenged | Completed |

The contrast I would keep is Kett's confidence at the jail door after pleading for protection in the cabin. It gives the player a reason to come back. I did not check his fate on later days.

**Targeted reruns.** Kett's lines registered on screen in both the walking and carried jail fixtures, two passes and zero failures. The staged funeral attendance case passed in isolation after the missing art was restored. This is the strongest reason to retain a separate Continue test. A fresh scene can pass while a reload loses the widow.

## How to reproduce and read the evidence

Start with the saves in `prev`. These match the Playtest 04 SHA-256 hashes. In an isolated profile copy the chosen checkpoint to `user://saves/slot1.save`. Load the mission-enabled valley and select Continue. The automation uses the bridge's `continue` command, which invokes the slot loader directly when there is no title card. The controls and timings are in each run's `route.csv`. Each run has its own time origin. Use `screen.csv` to compare displayed lines within one run. Use `state.csv`, `cast.csv` and raw `trace.jsonl` to check scene state, locations and story facts.

| Folder | Scope |
|---|---|
| `first`, `dawn` | One and two Day Two loads, respectively, in separate profiles |
| `control` | Day Two with delayed Continue, then a local conditional guard and a successful hold |
| `service`, `grave` | Day Three cot and first watch, then a separate longer watch through the end |
| `joe`, `door` | Day Four early nod and follow, then a smaller diagnostic world for explicit door interaction and a prompted nod |
| `branches`, `kett` | Scripted mission-state outcomes and targeted screen checks |
| `test_funeral`, `recheck` | Interrupted wider batch and the separate attendance check |

**Limits.** This was a headless story and interaction test. I used 30 fixed frames per second for the bridge, 60 for fixtures and one Godot worker. I accelerated waiting before scheduled scenes, restored normal speed for the conversations and service, and used position jumps to reach the shop, church, cemetery and office steps. Acceleration and camera placement can affect schedules. I did not rate final animation, graphics, sound, combat feel or performance. No rented GPU was used.

The asset checkout was partial. Greybox ground was enabled. Scatter, railway, farmhouse and street dressing were disabled. The main valley loads missed the engineer. Early runs had missing art, and immediate reloads also produced scene-tree errors. The delayed diagnostic reproduced the sheriff failure independently. The smaller controls used `--region=doctor,21` and logged missing out-of-region actors, structures and roster or seating errors. Use those controls for the local interaction comparisons only. The wider funeral batch hit memory pressure and exited 137. I stopped its follow-on batch. No full-suite result is claimed.

The ending fixtures use the repository's test setup, gesture and movement controls, scripted encounter resolution and direct arrest action. In the temporary fixture copy I used the previous observer and 0.35 pace, with region cleanup in teardown. The Kett screen checks use the repository's own pace. Both used `--region=44:0,35`. The test runner ignores the known null-scenario messages during resets. Shutdown warnings remain in the logs. The evidence includes the exact local diffs, scope flags and diagnostic output. No change to the game was published.
