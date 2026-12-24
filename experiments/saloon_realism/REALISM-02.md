# Realism 02 · Saloon lighting

**Waiting for Sean · GPU launch approval** · 24 December 2026

Sean approved starting lighting work after [Realism 01](REALISM-01.md). The lighting rig and exporter are tested locally. No Realism 02 GPU job has started. The existing [run 548 review](REALISM-01.md#matched-t1-views) is the baseline. No lighting candidate is accepted.

## What to judge

Keep the muted Remington grade, exposure, valley, T1 outfits, geometry and seven bar-room views fixed. Use the same 30 m region, 60 Hz, seed 1882 and 1280 × 720 viewport as Realism 01. The copy runs first this time. At noon, save the initial capture and draw 150 more frames at the same pose before the baseline. Compare both processes for black patches on the stove, curtain and back bar. Record an unchanged last frame after rolling back each test.

For each view, freeze the simulation after the camera and room have settled. Measure each single change relative to the mounted copy's unchanged frame. Use the original process to check parity, and the copy's reset to estimate drift. The directly edited light field is a visual test. It holds the already computed indirect lighting fixed except where explicitly edited. No logical lamp, collision, AI, material or shared environment settings are changed. A production solution would also have to survive the live light updates and visibility tests.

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

## Evidence required before approval

- [Capture](lighting/take.gd) and [measurement](lighting/measure.py) cover 93 stills including initial, unchanged and reset controls. Verify both T1 rosters, camera transforms, hours, engine, GPU, spec, member count and active sources before judging changed pixels.
- Repeat the three night pans at unchanged, single overhead shadow and balanced settings. Compare all 1,080 source frames before compression. Keep raw sequences on the pod. Only three sampled stills per pan and the motion statistics go to the review. No new videos are requested.
- Inspect the original against the copy and the best isolated and combined alternatives at the same hours. Check the fixed image regions visually before interpreting luma, contrast or bright-area statistics. Flag zero-effect edits, noise and unstable shadows. A measured difference alone cannot select a winner.
- Keep private cast assets and raw reports off GitHub. Save selected paired previews, review, job identity, cost and termination confirmation under this lab. Stop for Sean before Realism 03.

## Current checkpoint

Godot 4.7.2 parsed the capture and export scripts in a minimal checkout. [The fixture test](tests/test_lighting.gd) checked 42 reversible states with disposable Godot lights. Eight Python tests passed, including a 93-still synthetic export, roster mismatch, privacy and frozen-pan checks. The real valley and renderer have yet to exercise this new code.

Automatic approval review rejected the update to the existing request slot because it would lead to paid GPU work and public T1-derived stills and measurements. The original request and launcher remain unchanged. A local draft is in the ignored `build/realism02-request.draft.txt`. Before submitting, confirm the approved request name, public results and dedicated launcher. Keep the existing six Community GPU types, $0.30 hourly ceiling and $44 monthly budget. Do not rerun 548 for this test. The published run 548 evidence remains pinned to `1c5d13d808bd67f4d71ab58ca4714885b42f65ce`.

Stay on XHigh for the lighting review. Only after Sean accepts the comparison, switch to High for the material and furnishing work in 03–06.
