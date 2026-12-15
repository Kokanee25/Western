# Salt Creek | Day One playtest and engineering handoff

15 December 2026 · Kokanee25/Western · Godot 4.7.2 · Two fresh starts and one reload

**For Claude Code.** Start with the notebook at Doc’s door and the town’s reaction to Harlan leaving the sheriff. Both problems occurred in live play. Reproduce them on your checkout before changing anything. Keep Harlan’s choices, the invitation to the New Occidental, the chance to play cards and the existing story consequences intact. Treat the dialogue examples below as suggestions for Sean’s review.

**What changed since the December 14 playtest.** The journal now keeps the rescue active while Earl is alive on Harlan’s shoulder. The remaining failure occurs when Earl dies before Doc finishes taking him in. The livery interaction, poker price and first hand all worked on this run. Continue restored all 47 captured story facts.

## Triage

| Order | Finding | Evidence | What to do |
|---|---|---|---|
| 1 | The notebook says to sleep while Doc still needs Earl carried inside | Reproduced at the door | Separate recording the death from finishing the carry |
| 2 | Three speakers credit Harlan on the walk-away route | Reproduced in town | Branch the dialogue on the recorded care outcome |
| 3 | The opening bot uses the wrong interaction | Reproduced at the horse, additional sites found in source | Correct the scripts before recording another run |
| 4 | The notebook promises a meeting too early | Reproduced at 19:30 | Change the active evening entry |
| 5 | Hollis can be hard to engage during the messenger’s visit | Observed, cause needs isolation | Trace who owns E through approach, speech and departure |
| 6 | Doc checks a different value for leaving the sheriff | Source inspection only | Exercise this route through the second carry |
| 7 | Earl’s death at the door is grouped with dying en route | Observed and explicitly tested by the repo | Ask Sean whether the distinction matters before changing the text |

No progression blocker prevented the rescue route from reaching dawn. The main risk is that someone following the notebook will leave before the handoff.

## Build, scope and evidence

- **Played commit** `2bf1766c1d0e19cc965b4e3eebec349eb734be50`. The later main snapshot I checked, `b4ea860eec99f193c4b0fdbec79908c119af2288`, changed six files, including character movement code. The dialogue, notebook, carry and opening script files cited below were unchanged. I did not replay that later build.
- **Run A** declined the rescue, walked away, met the messenger, shopped and heard the editor’s introduction. It ended at 13:54 on Day One. The later saloon scene was not played on this route.
- **Run B** treated the sheriff, took him in by horse, carried him inside, bought supplies, declined the feed bill, played cards, witnessed Cody’s interruption, carried Earl to Doc’s and slept in the spare cot. A new process loaded the dawn save.
- **Method** used the mission-enabled valley, native plugin and local test bridge. I used assisted walking, looking, keys, gestures, aid and card commands. I walked the routes without teleporting, setting the clock or injecting a mission result. The chair wait and bed were in-game actions. The launch flags were `--headless --resolution 1280x720 --fixed-fps 30 -- --dev-bridge --world=valley --missions`, plus a separate local bridge port per run. I paused between batches and used 2× simulation speed for some waiting and poker. The door sequence ran at normal speed.
- **Limits** include a partial asset checkout. Run A logged missing prop definitions and repeated model errors. More prop and model data was restored before B. Missing resources remained. Recheck navigation, proximity and input issues with complete assets. Neither run evaluated rendering, audio, animation, frame rate or unaided wayfinding. No rented GPU, repository change or issue submission.

The report stands alone. Optional evidence references such as **B401–412** mean one-based rows in the companion capture. Watch times are in-game times. Decimal seconds come from the screen log’s `shown_at` values. Use those for prompt order and intervals, not the bridge’s `t` field, which advances between paused batches.

## 1. Earl dies at Doc’s door and the notebook ends the night early

**Reproduction.** Finish the morning rescue. Sit at the New Occidental’s main poker table, wait through the evening, play a hand and remain seated through Cody’s scene. When free to stand, pick Earl up. Leave by the corner entrance and follow Main Street east past the hotel. Reach Doc’s with Earl breathing, knock, and keep him on Harlan’s shoulder while Doc answers. The important condition is death during the handoff. Earl may die elsewhere on another run.

| Time | Observed result | Evidence |
|---|---|---|
| 705.32 s | “E: stand up” appeared. The chair released Harlan. | B343–354 |
| 721.68 s | “He’s breathing. Get him up to Doc’s, on Main Street.” The cue followed the stand prompt by 16.36 seconds. | B367–374 |
| 22:46 | Harlan had carried Earl 84.1 m. The rescue entry was still current at Doc’s. I knocked. | B401–405 |
| 828.35 s | The notebook said “Nothing more to do tonight. Sleep in a bed…” while Earl was still on Harlan’s shoulder. | B407–412 |
| 836.63 s | Doc asked for Earl to be laid in the front room. | B416 |
| 847.77 s | “Carry him in to the front room and let him down there (E).” The sleep cue had appeared 19.42 seconds earlier. The journal still instructed sleep. | B416–418 |
| By 23:06 | I followed Doc, put Earl down and got the handoff. Only then did Doc tell Harlan to sleep. | B419–428 |

**Diagnostic snapshot.** After the knock, B409 recorded all of the following together.

```json
{
  "nolaw.murder": "done",
  "nolaw.knocked": true,
  "nolaw.earl_died": "door",
  "nolaw.earl": "alive",
  "nolaw.carry": "on",
  "note.earl_dead": true
}
```

The live actor was dead in B407. B411 still showed `player.carry.carrying = "earl"`. The older `nolaw.earl` value persisted until the handoff. At B424, `nolaw.carry = "laid"` and `nolaw.earl = "doctor's"`. Check the meaning of each field before using it as a life-state test.

**Likely cause.** In `config/notebook.json`, the `night_over` entry excludes active and pending carries. That entry did not fire. The separate `earl_dead` entry accepts any recorded death and immediately supplies the sleep instruction. In `src/missions/no_law_carry.gd`, `_physics_process()` records death independently of the knock, door dialogue, lay and end phases. That distinction is useful.

**Suggested change.** Preserve the time and location of death. Give the active handoff its own appropriate next action. Once Doc is answering, let the player wait for him, then follow his instruction to bring Earl in. Avoid “He’s breathing” after death. Allow a single sleep cue after the handoff or a genuine terminal outcome, including a confirmed abandonment. Do not require every route to reach Doc’s.

**Implementation trap.** In `src/player/notebook.gd`, `write()` skips previously written entries and cues only the newest fresh one. A dynamic `next_by` may update journal text without emitting a later cue. Check both the on-screen instruction and the reopened notebook. A distinct terminal entry or an explicit transition can avoid a stale cue.

**Regression tests.** Extend `tests/test_notebook.gd` and `tests/test_no_law_carry.gd`. The current rescue test covers a living carry followed by placement. Add death after knock while still held, death on the street during a carry, death in the room, early abandonment and the no-Earl outcome. Verify that the story can advance after each terminal outcome and that no sleep cue survives in the queue during an unfinished handoff.

**Pacing check.** The release order improved. The 16.36-second gap is a measurement, not a timing target. The barkeep’s line came just before the rescue cue. Review `FolkDayBook._carry_step()` and `NoLawMurder._release_you()` together before changing that pause.

## 2. Harlan walked away, but three people credit him

**Reproduction.** Start fresh. Approach the sheriff and shake Harlan’s head. Keep walking west past the leave distance. In A, `walk 475 120 run` took Harlan far enough. Wait for the freighter card and continue with a non-Enter key. Walk into town, meet the well-dressed man near Doc’s, speak to Hollis and wait outside on Main Street for Bérubé.

**The choice stuck.** The shake alone had not committed the outcome at A25. After walking away, A35 showed `sheriff.answer = "shake"`, `sheriff.shook = true`, `sheriff.packed = false` and `sheriff.care = "left him"`. A46 credited the freighter. A61, A74 and A116 retained that care value.

| Screen time | Speaker | Captured words |
|---|---|---|
| 244.10 s | Messenger | “You’re the one brought the sheriff in.” |
| 304.52 s | Loudmouth | “That’s the one walked on past him, they say. Left him lying in the road.” |
| 310.08 s | Hollis | “Heard you brought the sheriff in. Is it as bad as they’re saying?” |
| 512.77 s | Bérubé | “Mister! A moment. Bérubé, the Clarion. You’re the man who brought the sheriff in.” |

A63, A77 and A118 contain those lines. Loudmouth and Hollis contradicted each other just **5.56 seconds apart**. Keep Loudmouth’s reaction. It shows that the town can acknowledge this choice.

**Where to look.** In `config/day_one.json`, inspect `approach.invite`, `talk.store` and `approach.editor`. The invitation and store use a wildcard care condition. The editor follows the invitation. The spoken lines assume a rescue. Check `DayOne.offered()`, `_run()` and the beat facts in `src/people/day_one.gd`. Preserve the effects of each beat, including the editor’s answer state, the shopping list and the meeting.

**Suggested dialogue direction, subject to approval.** The messenger can say “You were on the East Road this morning.” Hollis can ask “A freighter brought the sheriff in. You see what happened?” Bérubé can ask whether Harlan saw anything. If misinformation is intentional, give the player a way to recognize or correct it. Check the Clarion’s follow-up wording too, especially the silence response in `config/town_script.json`. No newspaper was verified in Run A.

**Acceptance.** Test good care, poor care and leaving him in `tests/test_day_one.gd`. Each path still receives one invitation, can buy all supplies and can answer the editor. The first two may credit Harlan. The third should match the freighter account unless the script explicitly establishes a rumour. Branch on the completed outcome so an early gesture does not permanently decide the story.

## 3. Repair the opening scripts before filming

**Observed.** At the horse, the bridge accepted `press shove 0.1`. After 15 seconds Harlan was still beside the horse and the trip had not started. From the same spot `key E` started the trip. Doc received the sheriff. See B21–41 and B47–61.

- `src/autoload/controls.gd` binds E to `interact` and V to `shove`. The opening reads `interact` in `src/missions/sheriff_on_road.gd`.
- `tools/playthroughs/opening/1_press_the_wound.txt` uses shove at lines 18, 24 and 27. `2_nod.txt` uses it at lines 15, 21 and 24. Check all six intended uses at the horse, pickup and handoff. Use the demonstrated `key E` or verify `press interact 0.1`. Keep genuine shove actions elsewhere unchanged.
- `3_shake.txt` ends with a turn and a wait. In Run A, moving beyond the leave distance committed the outcome. If the third script is meant to cover abandonment, add actual movement and assert the freighter outcome. Check its success condition too. It currently has no `@finish`.

**Pass criteria.** Drive both rescue scripts headlessly. Confirm saddle text, arrival, player pickup, placement inside, and the expected care for that route. Check `handed_in` and `taken_in_by` so Doc’s fallback cannot silently pass a failed player handoff. On the third route, check `sheriff.care = "left him"`. Inspect missed expectations and the final story state. An accepted input alone proves very little here.

The Python self-test passed during report preparation. It did not exercise the live interaction. The chunk inventory reported three opening scripts and zero for Day One errands, No Law night, No Justice and free roam. These playtests were driven interactively through the bridge. I did not modify the scripts or run the full test suite.

## 4. The meeting cue arrives before the stranger

At 19:30, Earl was ready and the game dealt Harlan in. The newest entry said “The man’s waiting at the New Occidental. The table by the cards.” The stranger first spoke around 21:14, after Loudmouth’s exchange. Harlan had already sat down in the correct place. The meeting remained the latest notebook instruction even during Cody’s interruption. See B231–238, B306–313 and B319–344.

**Likely cause.** The night branch of `invited.next_by` already says “He’ll find me at the New Occidental. Might as well sit in.” The newer `tonight` entry in `config/notebook.json` still uses the old wording. The existing invitation test calls `Notebook.next_of()` on the invitation directly. That does not establish which entry the player sees at 19:30.

**Acceptance.** Advance through 19:30 via Z with an invitation and completed errands. Inspect the latest written entry and the visible cue in `tests/test_notebook.gd`. Give players who missed the messenger a neutral reason to visit without implying they received an invitation. Keep the seated conversation, card game and Cody sequence working. No change to the stranger’s entrance timing is required to resolve this wording problem.

## 5. Hollis and the messenger may compete for interaction

**Observed, cause unconfirmed.** On B, I went directly from Doc’s to Hollis. Some assisted look and walk commands could not find the shopkeeper. Later, the bridge showed Hollis 1.1 m away with the messenger active. E did not start the goods conversation on several attempts. After I turned away, waited and faced Hollis again, the purchase began at about 13:05. See B68–100, B104–148 and B152–175. On A, the invitation finished before shopping and the purchase started promptly.

**Investigation.** In `src/people/day_one.gd`, `_physics_process()` returns through `_run()` while `cur` is occupied. During `go`, `_go_step()` can wait for the departing messenger to leave view. Inspect `claims_use()`, `_counter_step()`, `_offer_step()`, the keeper’s roster state and any door claim. The incomplete asset set and intermittent absence of the keeper are alternative explanations for some attempts.

**Test.** Reproduce with the messenger approaching, speaking, departing in view and finally out of view. Log the prompt, owner of E, distance, facing, keeper state and dialogue phase on each press. Compare with a clean visit. If departure alone blocks Hollis, separate departure cleanup from the active conversation. Keep speech and transactions single-fire. One E must never both knock and buy.

**Related input observation.** At Earl, B365 showed no nearby carry target. The first tap left him down. B370 then showed `by_man = "earl"`. After facing him again, the next tap succeeded at B382. Both taps used the same nominal 0.1-second duration. Check range, facing and the first frame the target becomes eligible in `src/player/player_carry.gd`. This is a single observation, insufficient to conclude that input was dropped.

## 6. Check Doc’s response after a walk-away morning

**Source-only finding.** `SheriffOnRoad.LEFT` stores `"left him"`. In `src/missions/no_law_carry.gd`, `_open_door()` checks `care == "left"` before adding `carry.this_one`. That condition misses the recorded value from A. Compare `NoLawMurder.table_talk()` in `src/moments/no_law_murder.gd`, which recognizes the longer value.

Add a test beside the existing good-care case in `tests/test_no_law_carry.gd`. Good and poor care should retain Doc’s “That’s two you’ve carried to this door today.” For the walk-away path, verify the existing “This one you carried.” Keep compatibility with any older accepted value. Run A stopped before this exchange, so the missing line has not been confirmed live.

## 7. Decide how precisely the town records Earl’s death

On Day Two, `nolaw.earl_died` still said `door`. The `death.earl` story record said “Dead on the way to the doctor’s” even though Earl reached the door alive and died after the knock. This is a story record, not a verified published obituary.

`FolkDayBook.earl_death_text()` in `src/people/folk_day_book.gd` gives a matching `earl_death_<where>` entry priority, then groups `street` and `door` together. `tests/test_day_one.gd` explicitly expects “on the way” for the door. The game preserved the underlying location.

If Sean wants the distinction, the smallest change to investigate is a dedicated `morning.earl_death_door` line in `config/valley_folk.json` and a corresponding test change. Preserve the street, yard, front-room and legacy cases. The December 14 front-room failure has a dedicated mapping and test in this build. Run B exercised the door case only.

## Regression baseline to protect

| Check | Captured result | Evidence |
|---|---|---|
| Opening | Nine-second hold completed the six-second requirement. Good care, 9.8% loss at Doc’s, player credited with handoff. Travel card no longer gave the misleading minute estimate. | B11–17, B37–61 |
| Supplies | Invitation first, then Hollis. The next instruction pointed to Hiram. All five original items eventually checked. The reverse order from December 14 still needs a live retest. | B112–116, B172–175, B200–211 |
| Livery | One E started Hiram’s talk with no ride menu. Harlan declined feed. Hiram covered it, gave the sorrel clue and sold the hinge for 10 cents. | B185–201 |
| Cards | Price disclosed before sitting. $1 bought 20 chips. Earl was ready at 19:30. Four chips returned 20 cents when Harlan stood. | B220–238, B374, B468 |
| Carry | The rescue instruction remained current on the street and at the door while Earl lived. Doc acknowledged the second delivery. The carry reached `laid`. | B386–404, B416–428 |
| Dawn | Spare cot at Doc’s. Bed saved at Day Two, 06:00. Sheriff alive, Earl at undertaker, journal said to stay in town. $3.40 − $0.10 − $1.00 + $0.20 = $2.50. | B457–471 |
| Reload | Headless Continue loaded slot 1. All 47 story key/value pairs, position and money matched. No Day One text was visible at the two- or seven-second samples. The title card was bypassed in headless mode. | B465, B470, B476–490 |

## Verification and return brief

Use the current checkout’s normal setup and an isolated save directory. The captured playthrough used 30 fixed frames per second. The repo’s test runner uses 60. Suggested commands from the project root follow.

```bash
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --only=test_notebook,test_day_one,test_no_law_carry,test_no_law_murder,test_sheriff_opening,test_save_game
python3 tools/playthrough.py --self-test
python3 tools/playthrough.py chunks
for script in tools/playthroughs/opening/[123]_*.txt; do
  python3 tools/playthrough.py play "$script" --headless --no-movie --fps=30 --out="build/qa/$(basename "$script" .txt)"
done
```

For manual reproduction, use the valley with `--missions` enabled and the dev bridge. Read `docs/layout/the-dev-bridge.md`. Useful observations are `read screen 30`, `read player`, `read people`, `story`, `notebook`, `read frame` and `moment_result`. Capture state immediately before and after the knock, death, placement, sleep and reload. Keep whole-route tests alongside focused tests so correct state with contradictory dialogue cannot pass unnoticed.

**Please return to Sean** the tested commit, findings reproduced or already resolved on current main, files changed if any, test results, remaining uncertainties and any proposed dialogue for approval. Include the exact prompt sequence at Doc’s door and the three town reactions on the walk-away route.

### Optional evidence bundle

`A-walk-away.jsonl` and `B-rescue.jsonl` preserve the command order and selected response fields, with one row per bridge reply. B includes the restart at row 474. Nearby actor lists are limited to 25 m. The dump omits bulk map data, machine metrics and unrelated state. The screen log repeats recent messages, so compare individual `shown_at` values before counting repeats. These are observations, not scripts for blind replay.

Run `python3 check_evidence.py` beside the two files to verify the recorded contradictions, prompt timing and save comparison offline. The checker reads only the bundled traces. Passing it confirms the evidence from this build, not a fix on a newer build.
