# Realism 02 · Saloon lighting

**Waiting for Sean · Realism 02** · 24 December 2026 in Toronto

**Use Balanced as the night reference, dim the footlights at dusk and keep the original daylight.** At night the nearer table finally reads as green felt with cards. The fiddler still stands out against the stage. Behind the bar you can see the brass lamp base, the cup and the man's beard. The same mix takes useful light off the stairs in the afternoon. These are proposed visual references. The game and the mounted building spec remain unchanged.

[Run 557, attempt 3](https://github.com/Kokanee25/Western/actions/runs/51684136241/attempts/3) · [Submitted request](https://github.com/Kokanee25/Western/commit/c6e05851a21a636478aeb214577eb3c75edea95b) · [All stills and pan samples](https://github.com/Kokanee25/Western/tree/bac3c0ae787a08d622630e97411c18ff43338e1e/saloon-realism-01-t1/realism02) · [Verified job and motion data](review557/verified-gpu.json) · [Measurements](review557/results.json) · [Source inventory](review557/sources.json) · [Realism 01](REALISM-01.md)

## Matched views

Each row keeps the same camera, hour and T1 cast. The second column is the unmodified copy. The third shows a specific test, including the noon example that lost detail. Each preview is an unedited 960 × 540 JPEG. The pod measured the 1280 × 720 PNGs before compression.

| Camera | Unchanged | Lighting test |
|---|---|---|
| Under the stairs · 21:30 | ![Under the stairs · 21:30, settled copy](review557/base-bar_room_tables_21.5h.jpg) | ![Under the stairs · 21:30, balanced](review557/balanced-bar_room_tables_21.5h.jpg) **Balanced** |
| Behind the bar · 21:30 | ![Behind the bar · 21:30, settled copy](review557/base-bar_room_bar_21.5h.jpg) | ![Behind the bar · 21:30, balanced](review557/balanced-bar_room_bar_21.5h.jpg) **Balanced** |
| Doorway · 21:30 | ![Doorway · 21:30, settled copy](review557/base-bar_room_from_door_21.5h.jpg) | ![Doorway · 21:30, balanced](review557/balanced-bar_room_from_door_21.5h.jpg) **Balanced** |
| Doorway · 17:36 | ![Doorway · 17:36, settled copy](review557/base-bar_room_from_door_17.6h.jpg) | ![Doorway · 17:36, wick](review557/wick-bar_room_from_door_17.6h.jpg) **Wick** |
| Under the stairs · 16:00 | ![Under the stairs · 16:00, settled copy](review557/base-bar_room_tables_16h.jpg) | ![Under the stairs · 16:00, bounce](review557/bounce-bar_room_tables_16h.jpg) **Bounce** |
| Doorway · 12:00 | ![Doorway · 12:00, settled copy](review557/base-bar_room_from_door_12h.jpg) | ![Doorway · 12:00, balanced](review557/balanced-bar_room_from_door_12h.jpg) **Balanced** |
| Behind the bar · 12:00 | ![Behind the bar · 12:00, settled copy](review557/base-bar_room_bar_12h.jpg) | ![Behind the bar · 12:00, bounce](review557/bounce-bar_room_bar_12h.jpg) **Bounce** |

## What changed

- **Night tables.** The portion of the rim region at luma 20 or below fell from 82.55% to 50.12% with Balanced. [Longer chandelier reach alone](review557/wheel-bar_room_tables_21.5h.jpg) brought it to 64.74%. Relaxing attenuation alone left 82.44%, and ambient fill alone left 82.52%. [Restrained](review557/restrained-bar_room_tables_21.5h.jpg) lost the near edge at 93.18%. Balanced also reduced the dark share around the players from 79.22% to 61.56%. The light spots on the beam and the narrower strip of light by the fiddler are the trade-offs. Watch the stage edge when changing timber.
- **Night bar.** Mean counter luma fell from 181.03 to 108.96. [Dimming the lamps alone](review557/bar-bar_room_bar_21.5h.jpg) brought it to 140.57, changing attenuation alone to 162.80 and adding the near lamp shadow alone to 180.48. [Restrained](review557/restrained-bar_room_bar_21.5h.jpg) left a broad yellow pool. Balanced restores surface detail but the bartender at the far left gets lost. The very bright rafters and the lamp behind the nearest heads still compete with the faces. The counter region had no pixels at luma 245 or above in either view. The glare is visible below that threshold.
- **Dusk.** Reducing only footlight energy to 22% gave more separation between the curtain folds. Curtain mean luma fell from 183.61 to 164.35 and its standard deviation rose from 33.25 to 39.04. Shortening reach alone gave 176.08 and 35.71. The stair mean stayed within 0.1 of the unchanged value with either isolated change. [Balanced at dusk](review557/balanced-bar_room_from_door_17.6h.jpg) also brought out bright spots on the balcony. Start with Wick. The room still looks washed out in the sun and haze.
- **Daylight.** At 16:00 the dark share in the rim region rose from 32.20% to 43.70% with [Balanced](review557/balanced-bar_room_tables_16h.jpg). Bounce alone reduced it to 27.98%, a small gain. At noon Balanced took the stair mean from 62.61 to 51.04. The reverse view still has a nearly black counter even with Bounce. Keep the existing daylight for judging materials. No daytime treatment convincingly improves both angles.

Region names refer to fixed rectangles. They include surrounding surfaces. The daytime view has no fiddler in the corresponding rectangle. Luma uses a 0–255 scale. The viewer can outline each region.

## Controls and limits

- **Matched inputs.** Godot 4.7.2 stable, Forward+ Vulkan 1.4.312 on one RTX 3090, 7,025 members. The private checks matched T1 mesh, looks and per-shot rosters, seven transforms and hours, camera plan and building hashes. All 93 stills passed. Both processes reported zero capture faults, including light restoration. The inventory shows eight 3 m footlights, six 4.5 m chandelier lights, two bar lights, one overhead test light, one interior probe, 21 window spots and 12 daytime bounce spots. Footlights, chandelier and bar lights were lit at 17:36 and 21:30.
- **Noon.** With the copy first, the broken black patches seen in run 548 did not recur in either doorway capture. Initial versus settled mean absolute RGB difference was 2.97421 on the copy and 2.97419 on the original. The two settled views differed by 0.00097. Changing both GPU and order prevents attributing the earlier fault to either one. It remains open.
- **Variation without a lighting change.** On the 0–255 RGB scale, copy reset versus base ranged from 0.07761 to 2.58617. Original versus copy peaked at 4.02830 at dusk, where the original's own reset differed by 4.18414. The curtain region changed far more under Wick than under reset (mean luma 182.66 on reset). Every requested edit reached a source and produced a nonzero difference. Dusk fill and the near lamp shadow viewed from the doorway at night were within the copy's reset variation. Small differences cannot establish better shadow contact.
- **Motion.** Nine 120-frame pans covered three night angles at baseline, overhead shadow and Balanced. No duplicate steps across the nine sequences. The largest adjacent-frame RGB difference was 7.80 at the bar in the baseline. Balanced peaked at 7.78 there. [The 27 samples](https://github.com/Kokanee25/Western/tree/bac3c0ae787a08d622630e97411c18ff43338e1e/saloon-realism-01-t1/realism02/pan) show the clearer table and lamp persisting across the views. The overhead shadow by itself makes little difference to the table rim. No obvious abrupt shadow change in the samples. These are paused camera moves. They cannot rule out brief flicker or establish how moving people, relit lamps and indirect light will behave in play.
- **Open warnings.** Both captures repeated the earlier omitted bed-slat warnings in rooms 4 and 6, seven leaked texture RIDs, 203 ObjectDB instances and three resources still in use at shutdown. The processes exited successfully. T1 hand and prop contact, performance and destruction remain unverified here. No new movies were requested or published.

## Test method

[Capture](lighting/take.gd) retained the muted Remington grade, exposure, valley, T1 outfits, geometry, 30 m region, 60 Hz, seed 1882 and viewport from Realism 01. Each view paused after settling. At noon each process saved an initial frame and drew 150 extra frames before the normal 36-frame wait. Each test temporarily changed the rendered lights, then restored them. A final unchanged frame checked drift. Previously computed indirect light stayed fixed except where explicitly edited. No logical lamp, collision, AI, material or shared environment settings changed. [Measurement](lighting/measure.py) compared each trial against the mounted copy's own baseline.

| Test | Change from the settled state | Inspection |
|---|---|---|
| reach | Eight footlight ranges ×0.43 | Curtain at 17:36 and fiddle silhouette at 21:30. The authored 4 m is scaled to 3 m by the spec. Check actual runtime ranges. |
| wick | Eight footlight energies ×0.22 | Compare lower folds and stage separation with the range-only trial. |
| bounce | Day bounce spots ×1.75 | Look for shape in shaded timber at noon and 16:00. |
| fill | Retain 60% of the interior probe contribution above its night floor | Preserve deep edges and compare near-window grain. |
| windows | Daytime window spots ×0.72 | Check the window side and the back wall independently. |
| bar / bar_falloff | Bar lamp energy ×0.30 or attenuation 1.35, separately | Check the face nearest the lamp and glass highlights. |
| wheel / wheel_falloff | Chandelier range ×1.48 or attenuation 1.55, separately | Look for a readable table rim and hands under the chandelier. |
| shade / bar_shade | Enable one shadow on hanging_lamp_5 or the near bar lamp, separately | Check chair legs, patrons, hats and the counter. |
| night_fill | Interior probe ×1.70 at 21:30 only | Check the dark stair and whether the ceiling loses depth. |

Two additional combinations test interactions. **Balanced** uses the isolated settings together at the applicable hours. **Restrained** uses 63% footlight reach, 45% footlight energy, 50% bar energy, 130% wheel range and the overhead shadow for lit hours. It uses 135% bounce and 82% daylight fill by day, or 130% probe energy at night. See [the exact changes](lighting/rig.gd). These names identify trials, not recommendations.

## Run 557 · allocation record

| Attempt | Result | Cleanup and GPU estimate |
|---|---|---|
| [1](https://github.com/Kokanee25/Western/actions/runs/51684136241/attempts/1) | All six Community types returned no available instances. | No pod or GPU charge. |
| [2](https://github.com/Kokanee25/Western/actions/runs/51684136241/attempts/2) | Two RTX A4000 allocations at $0.17/hour. Both reported driver 595.91.07 and missing NVIDIA graphics libraries. The [Vulkan probe](https://github.com/Kokanee25/Western/blob/675d8244dea78683ff6a3d5f9d1e7573dad610fe/saloon-realism-01-t1/vkcube.txt) failed before Godot. | Both checked gone. About $0.0149 for the first from the allocation and termination times, plus [$0.0153 for the second](https://github.com/Kokanee25/Western/blob/675d8244dea78683ff6a3d5f9d1e7573dad610fe/saloon-realism-01-t1/job.json). |

The workflow retried automatically within attempt 2. Its public job record covers only the last pod. The [successful third attempt](https://github.com/Kokanee25/Western/actions/runs/51684136241/attempts/3) used a Community RTX 3090 for 40.93 minutes at $0.22/hour. The [published job](https://github.com/Kokanee25/Western/blob/bac3c0ae787a08d622630e97411c18ff43338e1e/saloon-realism-01-t1/job.json) confirms exit 0, termination and $0.1501 estimated cost. The run log independently confirms the pod was gone. The ledger step warned about missing entries on attempts 2 and 3. **About $0.18 total** is a runtime estimate. Final billing is unconfirmed.

## Current checkpoint

Godot 4.7.2 parsed the capture and export scripts in a minimal checkout. [The fixture test](tests/test_lighting.gd) checked 42 reversible states with disposable Godot lights. Nine Python tests passed, including a 93-still synthetic export, roster mismatch, privacy, job identity, cost and frozen-pan checks. The reviewer decoded all 120 previews. A local Chrome test exercised every available combination and the comparison controls.

Sean approved the dedicated launcher, existing request slot and public comparison stills and measurements. The six Community types, $0.30 hourly ceiling and $44 monthly budget are unchanged. Run 557 is complete. No more renders are queued for this review. The published run 548 evidence remains pinned to `1c5d13d808bd67f4d71ab58ca4714885b42f65ce`.

## Offline comparison

Run the following from the experiment checkout with Python and Pillow. Point the first argument at the published request directory in a clean checkout of the run 557 results. [The reviewer](lighting/review.py) checks the request, termination, cost estimate, controls, pan counts and previews, then writes a compact summary and a self-contained HTML file.

```sh
python experiments/saloon_realism/lighting/review.py build/gpu557/saloon-realism-01-t1 557 c6e05851a21a636478aeb214577eb3c75edea95b build/realism02-review
```

Open the HTML file locally. A shows the settled copy. Choose a test for B, then drag the divider or use A, S and B to swap between full views and the split. Show regions to check which pixels contribute to the measurements. Night cameras also offer three matching samples from each pan. A change of camera retains the selected test if available and otherwise returns to Balanced.

**Waiting for Sean.** Stay on XHigh for lighting revisions. After approval, select GPT-6.3 Astra High for 03–06. The next block compares timber grain and worn edges, furniture, glass, metals and dressing in these same views. Keep the light choices fixed for each before-and-after pair.
