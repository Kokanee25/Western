# Realism 01 · The New Occidental

**Waiting for Sean · Realism 01** · 24 December 2026

The full control and mounted copy are close enough to compare lighting in these views. Use the full pair as the reference. Keep the quick noon pair as evidence of a rendering fault. Character contact and exact repeatability remain open. No lighting changes were made.

[Run 548, attempt 7](https://github.com/Kokanee25/Western/actions/runs/51619980739/attempts/7) · [GPU measurements](review548/verified-gpu.json) · [All previews](https://github.com/Kokanee25/Western/tree/1c5d13d808bd67f4d71ab58ca4714885b42f65ce/saloon-realism-01-t1) · [Scene checks](checks-01.json)

## Matched T1 views

These JPEGs come from the real valley on the same RTX A4500. The pod measured the 1280 × 720 PNGs before preview compression.

| View | Original | Mounted copy |
|---|---|---|
| Under the stairs · 21:30 | ![Control, Under the stairs · 21:30](review548/control-bar_room_tables_21.5h.jpg) | ![Copy, Under the stairs · 21:30](review548/copy-bar_room_tables_21.5h.jpg) |
| Behind the bar · 21:30 | ![Control, Behind the bar · 21:30](review548/control-bar_room_bar_21.5h.jpg) | ![Copy, Behind the bar · 21:30](review548/copy-bar_room_bar_21.5h.jpg) |
| From the door · 17:36 | ![Control, From the door · 17:36](review548/control-bar_room_from_door_17.6h.jpg) | ![Copy, From the door · 17:36](review548/copy-bar_room_from_door_17.6h.jpg) |
| From the door · noon | ![Control, From the door · noon](review548/control-bar_room_from_door_12h.jpg) | ![Copy, From the door · noon](review548/copy-bar_room_from_door_12h.jpg) |
| Quick pass · noon | ![Control, Quick pass · noon](review548/control-quick-noon.jpg) | ![Copy, Quick pass · noon](review548/copy-quick-noon.jpg) |

The fiddler reads against the curtain and the lit shelf arches give the bar depth. At 21:30 the nearest table loses its rim in the floor shadow. Both lead views measure 75.4% dark with median brightness 3.8. Behind the bar, the lamp washes out the nearest face, fingers and shirt. From the door at 17:36, the bright lower curtain loses its folds. Preserve the silhouette and compare local light reach first. The night cellar is too dark for a reliable surface check.

**Noon exception.** In the quick control the stove base and shelf backs show broken black patches and the curtain is speckled. The copy looks cleaner. The doorway difference was 2.4949 and the reverse bar view 0.5675 on the 0–255 scale. When these same cameras recurred in the full pass, those values fell to 0.0013 and 0.0001. The spec, plan, cast and hour agree. The full pass has a different capture sequence. The cause is unresolved. Before judging small noon changes, repeat the unchanged quick pair in reverse launch order and check startup, shadow and material readiness.

## Motion review

| Silent H.264 at 30 fps | Control | Copy |
|---|---|---|
| Camera tour · 360 frames · 1280 × 720 | [12 s](https://raw.githubusercontent.com/Kokanee25/Western/1c5d13d808bd67f4d71ab58ca4714885b42f65ce/saloon-realism-01-t1/first/control/tour.mp4) | [12 s](https://raw.githubusercontent.com/Kokanee25/Western/1c5d13d808bd67f4d71ab58ca4714885b42f65ce/saloon-realism-01-t1/first/copy/tour.mp4) |
| First person · 679 frames · 960 × 540 | [22.63 s](https://raw.githubusercontent.com/Kokanee25/Western/1c5d13d808bd67f4d71ab58ca4714885b42f65ce/saloon-realism-01-t1/walk/control/walk.mp4) | [22.63 s](https://raw.githubusercontent.com/Kokanee25/Western/1c5d13d808bd67f4d71ab58ca4714885b42f65ce/saloon-realism-01-t1/walk/copy/walk.mp4) |

All four clips decoded with the expected frame counts. I compared samples across each clip and inspected the following moments more closely.

- **Tour** · The door, tables and bar pans begin at 0, 4 and 8 seconds. No repeated steps were detected within pans. The largest frame mean absolute RGB difference was 0.0005 at frame 327. The lamp glare and stair shadow persist on both sides. No obvious flicker in the samples. The tour freezes poses.
- **Walk** · The first second includes loading and entry. Both pass the chairs. At 5.4 s a patron beside the bar faces a different way in the two clips. This is the largest decoded difference by FFmpeg PSNR, 34.90 dB against a 44.03 dB aggregate. The player route still matches at all six checks. At 6.65 s seated players have open hands above the felt with no clear grip on cards. Repeated faces and varied hats are visible. Check the irregular light patches at vest edges and crowded bodies by the bar. No clear fallback in sampled views. Eyes, hat penetration, seat contact and violin grip need closer views.
- **Stairs** · The flight is visible at 13–15 s. The view angles up and becomes very dark around 17–19 s. The chandelier and tables are visible below at 22 s. Both climbed 3.96 m and stopped at X 8.52 m before the rail at 8.86 m, without falling. The samples do not establish the door swing, foot contact or exact collision surface. Only the checkpoint summary was retained. Raw foot traces stayed on the pod.

## Verification and limits

Godot 4.7.2 stable loaded 7,025 members on each side. Both the seven-view and 59-view pairs passed the T1 model, mesh hash, looks and per-shot roster comparisons. Of 59 full pairs, 51 reported zero difference to four decimal places. Mean absolute RGB difference averaged 0.00006 across views. The camera tour and full stills are visually consistent, without a claim of pixel identity.

The room 4 and 6 beds are visible in both daylight pairs, but the slats are hidden. All six game launches warned that the slat draw was omitted. Each also reported 203 leaked ObjectDB instances, three resources still in use and seven texture RIDs at shutdown. Leave these open. No destructive gameplay tests were run.

**Next decision.** Stay on High for any Realism 01 follow-up, especially a cold-start repeat and closer contact shots. If Sean accepts the full baseline with those limits, use XHigh for the interacting lighting and shadow tests below. Wait for explicit approval.

## RunPod request

Sean approved the [single request](../../requests/render/saloon-realism-01-t1.txt), the dedicated launcher and both pairs of public videos. Keep the private cast and raw reports out of Git.

### Run 548 · 24 December 2026

The [request commit](https://github.com/Kokanee25/Western/commit/64add85cdf612f10396ab8cf8cdb8f0ca526956e) succeeded on attempt 7 after six capacity failures. The [job record](https://raw.githubusercontent.com/Kokanee25/Western/1c5d13d808bd67f4d71ab58ca4714885b42f65ce/saloon-realism-01-t1/job.json) confirms termination after 24.66 pod minutes at $0.19/hour, estimated $0.0781. Final billing was unavailable. The [shared rate ceiling was restored](https://github.com/Kokanee25/Western/commit/44a589479cbad731606c767bf65c0d70653363ff) to $0.30 after the trial. The monthly cap stayed at $44. Automatic retries have ended. Do not dispatch again without approval.

To reproduce the review, check out the published folder from revision `1c5d13d808bd67f4d71ab58ca4714885b42f65ce` in a separate clean checkout. Run `python3 experiments/saloon_realism/gpu_review.py PATH/TO/saloon-realism-01-t1 548 64add85cdf612f10396ab8cf8cdb8f0ca526956e build/realism01/review548` with a new destination. Open index.html to compare views or step through the paired clips.

The local Windows lab checkout is sparse to conserve disk. Before any new local game import restore the public asset files by removing the `!/assets/` exclusions from this checkout's sparse patterns and reapplying them with Git. Allow space for the downloaded objects, working files, import cache, renders and system paging.

## Earlier archive · run 523

**Archived GPU references only** · RTX A4000, [run 523](https://github.com/Kokanee25/Western/actions/runs/51518309201), before this fork and the required T1 recast.

![Archived under-stairs frame at 21:30](archive/bar_room_tables_21.5h.jpg)

The stair stringer frames the upper right. The fiddler separates from the left curtain and the bar reads across the room. Look for the curved rim of the nearest table below the centre post. Its right edge disappears into the floor.

| From the door, 17:36 | Behind the bar, 21:30 |
|---|---|
| ![Archived late afternoon](archive/bar_room_from_door_17.6h.jpg) | ![Archived behind the bar](archive/bar_room_bar_21.5h.jpg) |
| Curtain folds disappear near the footlights. | Check the faces and hands next to the brightest lamp. |

I reviewed the [59 archived previews](VIEWS.md) across 14 rooms. The cellar at night is too dark to judge floor contact. Check the exposed framing in the store room and the narrow stair-hall views at full size. See the run 548 comparison above for the current cast.

## Earlier headless checks

The isolated checkout used Godot 4.7.2 stable official ed1daf0bf with the Windows native extension, Jolt and a dedicated user profile. The extension source tree matched the local build checkout. The original, copy and pinned inputs passed verification. The two building files have identical bytes. The full and quick plans resolved in both processes. Four Python tests passed. A synthetic 360-frame OpenH264 encode decoded at 1280 × 720 and 30 fps.

The private T1 import used the frozen GLB and JSON with the Studio importer. The role test covered 39 mappings and eight outfits. Player replacement was excluded. The active region admitted 30 people and the actual loaded rosters varied by hour. The private mesh, textures and raw reports stay out of Git.

| Headless measurement | Control | Copy |
|---|---:|---:|
| Building members | 7,025 | 7,025 |
| Camera transforms, FOV and time matched | 59/59 | 59/59 |
| T1 rosters matched | 59/59 | 59/59 |
| Actors loaded at the lead view | 20 | 20 |
| Active lights sampled at the lead view | 97 | 97 |
| Gallery rise | 3.96 m | 3.96 m |
| Advance toward the rail during the final push | 0.24 m | 0.24 m |

The cast model, GLB hash and outfit definitions agreed. Counts refer to loaded actors, including off-camera people. For every shot the sampled light lists matched. The audit enumerated non-directional valley lights at each hour and compared visible, positive-energy nodes within the lot footprint by local position, energy and shadow flag. This does not test the light reaching a pixel. Repeat with `python3 experiments/saloon_realism/lab.py audit --out build/realism01/audit-next`.

The live route ran twice at fixed 30 fps with the 30 m saloon region, T1, the clock stopped at 21:30 and separate processes. The valley's `saloon` point placed the player outside the corner entrance. The bridge walked past chairs to the bar, returned along the front aisle, passed the card table, climbed the open stair, turned onto the gallery and pushed toward the well. Only the initial placement used teleportation. Every walk arrived. All six positions matched to the bridge's centimetre precision. The final push stopped at world X 8.52 m before the rail at 8.86 m, with feet still at Y 5.07 m. No through-fall occurred. The door leaf motion, individual foot placement and exact contact surface still need video.

## Earlier local failures

- On Intel UHD Graphics, Vulkan 1.4.323 Forward+ failed pipeline allocation and reported `std::bad_alloc` on the original stock attempt. With T1 and a two-worker limit, texture loading and Vulkan image-view allocation failed before the first still. The machine had about 5 GB of available system commit and little free disk space for paging.
- A separate lot-only diagnostic reduced the regional population to 23. A memory guard stopped Vulkan, Direct3D 12 and OpenGL compatibility attempts before exhaustion. The lot-only route also lost the normal porch approach. Discard those configurations for parity work.
- Both full scene audits warned about the wood drawing rule for bed slats in rooms 4 and 6. Inspect those beds. Both audits also logged 203 ObjectDB instances and three resources at shutdown. Successful measurements do not clear those warnings.

## Realism 02 preparation · awaiting approval

Keep the Remington grade, global exposure, T1 assignment, seed, cameras and hours fixed. Compare each candidate independently with the verified original. Revert each test setting before the next.

1. **Footlight spill.** The eight fixtures in `dressing.batches.stage` currently use 0.55 energy, 4 m reach and no shadows. Test only their reach first. Inspect the curtain folds from the door at 17:36 and preserve the violin silhouette at 21:30.
2. **Window bounce.** Isolate daylight fill at noon and 16:00. Look at the tabletop rim, timber grain and window separation. Leave night fill unchanged.
3. **Practical lamp falloff.** Test the card-table pool at 21:30. Look for readable knuckles and the near table edge without flattening the bar or lighting the entire floor.
4. **Shadow contact.** Test one local source. Check chair legs, hats, instrument and hands from both sides. Repeat the pan for shimmer and abrupt shadow changes.

No lighting candidate has been applied or queued. After Sean approves a complete baseline, select GPT-6.3 Astra **XHigh** or the closest available level for the interacting light, shadow and motion comparisons.
