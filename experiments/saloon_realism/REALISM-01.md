# Realism 01 · The New Occidental

**Realism 01 open · Waiting for RunPod capacity**

24 December 2026 · [Measurements](checks-01.json) · [Route](route.txt) · [Run instructions](HANDOFF.md)

The original and mounted copy agree on the measured scene state and player route. Neither produced a fresh Vulkan image on this machine. Pixel parity, visible character contact and lighting stability remain open. Keep Realism 01 active.

## RunPod request

Sean approved the existing GPU workflow and the single [request file](../../requests/render/saloon-realism-01-t1.txt) outside the lab. Use [GPU render](https://github.com/Kokanee25/Western/actions/workflows/render.yml) on `experiment/saloon-realism-01` with input `requests/render/saloon-realism-01-t1.txt`. Check for a running or completed job at the same commit before dispatch. The ordinary experiment branch push does not launch a pod. Sean approved a dedicated trigger branch, claude/saloon-realism-01-runpod, pointing to the same request commit. Use one launch method per run. Keep the workflow and main's budget controls unchanged.

The request runs the seven lead views and three pans, the 59-view set, then the first-person route. Review `first` before accepting any of the other results. Each stage needs its own `verified.json`. Check the job status, logs and GPU name as well. Scene reports and raw motion frames remain on the disposable pod. The published evidence is paired stills, selected motion frames, comparison metrics and route positions alongside the workflow's normal logs. Sean approved both silent camera tours and both silent walkthroughs for publication on "gpu-renders". The tour camera and live player both run in the actual valley. The pod checks each H.264 clip for frame count, 30 fps and the preview size limit. A passed comparison verifies matching inputs and measures differences. It cannot clear visual defects.

### Run 548 · 24 December 2026

The [request commit](https://github.com/Kokanee25/Western/commit/64add85cdf612f10396ab8cf8cdb8f0ca526956e) is pinned on the dedicated launcher. All three attempts passed the build, Studio setup, import and budget steps. Each one failed before the pod could start. The six allowed Community GPU types all reported no available instances. No pod was created, no GPU time was billed for these attempts and no T1 stills or clips were published. The existing GPU and monthly limits were left in place.

| Attempt | UTC | Result |
|---|---|---|
| [1](https://github.com/Kokanee25/Western/actions/runs/51619980739/attempts/1) | 16:20 | 6 capacity refusals |
| [2](https://github.com/Kokanee25/Western/actions/runs/51619980739/attempts/2) | 16:51 | 6 capacity refusals |
| [3](https://github.com/Kokanee25/Western/actions/runs/51619980739/attempts/3) | 17:14 | 6 capacity refusals |

Check [run 548](https://github.com/Kokanee25/Western/actions/runs/51619980739) and the [published job status](https://github.com/Kokanee25/Western/blob/gpu-renders/saloon-realism-01-t1/job.json) before retrying. When capacity returns, re-run its failed job once. Keep the same request, launcher and budget. The retry builds the bundle again. Do not run another dispatch in parallel. Check the actual pod, GPU, cleanup and cost in the new result.

After a successful job, use a clean, separate checkout of the published `gpu-renders` commit. Run `python3 experiments/saloon_realism/gpu_review.py PATH/TO/saloon-realism-01-t1 548 64add85cdf612f10396ab8cf8cdb8f0ca526956e build/realism01/review548`. It checks the job identity and termination, preview counts, cast and building counts, route, clip streams, frame rates and frame counts. The new folder contains a local viewer, a viewer pinned to GitHub and a measurement summary. Keep the local viewer and raw downloads out of Git.

The local Windows lab checkout is sparse to conserve disk. Before any new local game import restore the public asset files by removing the `!/assets/` exclusions from this checkout's sparse patterns and reapplying them with Git. Allow space for the downloaded objects, working files, import cache, renders and system paging.

## What the cameras should show

**Archived GPU references only** · RTX A4000, [run 523](https://github.com/Kokanee25/Western/actions/runs/51518309201), before this fork and the required T1 recast.

![Archived under-stairs frame at 21:30](archive/bar_room_tables_21.5h.jpg)

The stair stringer frames the upper right. The fiddler separates from the left curtain and the bar reads across the room. Look for the curved rim of the nearest table below the centre post. Its right edge disappears into the floor.

| From the door, 17:36 | Behind the bar, 21:30 |
|---|---|
| ![Archived late afternoon](archive/bar_room_from_door_17.6h.jpg) | ![Archived behind the bar](archive/bar_room_bar_21.5h.jpg) |
| Curtain folds disappear near the footlights. | Check the faces and hands next to the brightest lamp. |

I reviewed the [59 archived previews](VIEWS.md) across 14 rooms. The cellar at night is too dark to judge floor contact. Check the exposed framing in the store room and the narrow stair-hall views at full size. The archive cannot clear the current building or its new cast.

## What passed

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

## What failed

- On Intel UHD Graphics, Vulkan 1.4.323 Forward+ failed pipeline allocation and reported `std::bad_alloc` on the original stock attempt. With T1 and a two-worker limit, texture loading and Vulkan image-view allocation failed before the first still. The machine had about 5 GB of available system commit and little free disk space for paging.
- A separate lot-only diagnostic reduced the regional population to 23. A memory guard stopped Vulkan, Direct3D 12 and OpenGL compatibility attempts before exhaustion. The lot-only route also lost the normal porch approach. Discard those configurations for parity work.
- Both full scene audits warned about the wood drawing rule for bed slats in rooms 4 and 6. Inspect those beds. Both audits also logged 203 ObjectDB instances and three resources at shutdown. Successful measurements do not clear those warnings.
- No fresh 7- or 59-frame pair, pixel measurements, tours or first-person movies are available. There is no basis yet to accept T1 faces, eyes, hats, hands, seats, instrument contact, missing surfaces or floating furniture.

## Resume Realism 01

The Windows checkout's generated `.godot` cache was cleared after the measurements to recover 1.54 GB. Its source, private import inputs, run logs and offline gallery remain local. Before relaunching in that checkout, provide more disk and memory headroom, then run `godot --headless --path . --import` with the pinned executable. The local ignored profile caps the worker pool at two for the memory investigation.

Use a prepared Vulkan machine with more memory and disk headroom and authorized access to the private Studio. Keep the existing branch and GPU budget controls. Use the [T1 instructions](HANDOFF.md), fresh output folders and the standard 30 m camera region. Review the quick pair, both tours and the live route, then the complete room set. Repeat the unchanged pair if it differs. Keep raw frames and private data local. Save selected comparisons only. Stay on High for this work.

## Realism 02 preparation · awaiting approval

Keep the Remington grade, global exposure, T1 assignment, seed, cameras and hours fixed. Compare each candidate independently with the verified original. Revert each test setting before the next.

1. **Footlight spill.** The eight fixtures in `dressing.batches.stage` currently use 0.55 energy, 4 m reach and no shadows. Test only their reach first. Inspect the curtain folds from the door at 17:36 and preserve the violin silhouette at 21:30.
2. **Window bounce.** Isolate daylight fill at noon and 16:00. Look at the tabletop rim, timber grain and window separation. Leave night fill unchanged.
3. **Practical lamp falloff.** Test the card-table pool at 21:30. Look for readable knuckles and the near table edge without flattening the bar or lighting the entire floor.
4. **Shadow contact.** Test one local source. Check chair legs, hats, instrument and hands from both sides. Repeat the pan for shimmer and abrupt shadow changes.

No lighting candidate has been applied or queued. After Sean approves a complete baseline, select GPT-6.3 Astra **XHigh** or the closest available level for the interacting light, shadow and motion comparisons.
