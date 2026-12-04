# The Colt in your hands, to top tier (#1455)

Sean, 2026-11-07: the first-person hands and guns "look pretty bad", models and motion both.
2026-12-02: the Colt only for now, with his three videos of real reloads as the reference. The
coach gun and the Winchester wait until the Colt is approved; then each takes the same steps.

**The review** (what's wrong, ranked, with the reasons): `docs/reviews/2026-12-fp-view.md`.

## Goal

A player who has played Red Dead Redemption 2 in first person or Hunt: Showdown picks up the Colt
and nothing about the hands, the gun or how they move reads as cheap: at rest, cocking, aimed,
firing, reloading, walking and running, by day and by lamplight.

## References

- Sean's three reload videos: never in the repo (other people's footage). What they show is written
  down in the review. A session that needs the frames asks Sean to attach the files.
- The genre's best, by link and in words: the review's list.
- Sean's own hands on the printed Colt (#1054, #1027): after the slice. Until then poses are set by
  eye against the videos.

## How every step is judged

1. Rendered on the GPU runner (`tools/gpu_render.py run`; about 5 cents a run, hands included):
   `experiments/viewmodel_rig/game_views.gd` on the plain stage (`--only=` the poses and the
   reload's moments, `--film=` its handling) and the bridge's `gun_arms` in the game by day and by
   lamplight.
2. A blind critic (a fresh sub-agent with the renders and the review's reference notes, not the
   code or this brief's reasoning) lists the five things that read as cheap. Two rounds at most.
3. A `waiting on Sean` issue with the before and after sheet and film, and what to try in the build.
4. Tests: `test_gun_reload_hands`, `test_gun_feel`, `test_aimed_sights`, `test_colt_trigger` stay
   green. The mechanism, its times and where the ball goes don't change in these steps.

## Steps (a session each)

| Step | What | Fixes (review #) | Model | Sean's part | Cost |
|---|---|---|---|---|---|
| **1** (done with this brief) | The reload by the videos (hand-off to the left hand, rod, pinch, thumb on the cylinder); the gun at rest in view. | 1, 2 | Fable | Play it; say if the pace should slow towards the real 3.5 s a round. | GPU $0.20 spent |
| **2** (done 2026-12-04: the thumb on the hammer, the give, the hand clear of the gate, two paces; the fingers solved onto the gun by contact, the left hand on the grip, the index on the rod, the draw on an arc, a walking film; the rest and aimed views wait on Sean, #1037) | **Weight.** Every pose change on a spring (overshoot and settle, per-pose stiffness as dials), a wrist roll and dip when cocking, the draw on an arc, the gun dipping as each round goes in and tipping as the rod's pushed, the left thumb's roll timed to the click, a walking and running film on the stage. The loading pose rolled so the gate shows past the right hand, the round held in a true pinch, the spent case dropping clear. Then the rest and aimed views from the videos' one-handed frames (the gun a quarter of the view, its side showing; aimed, the arm in from the lower right). | 7, 10, 3 | Opus, medium | Pick the aimed view (closes #1037's item 1). | GPU ~$0.25 |
| **3** (built 2026-12-04, #1557; with Sean) | **The sleeve and cuff** re-made in `tools/blender/fp_arms.py`: a shirt cuff that fits the wrist, a sleeve with folds at the bend and a real edge, half the bulk; a cloth sway dial. Characters lane. | 3, 4 | Opus, medium | None. | GPU ~$0.15 |
| **4** (built 2026-12-04, #1557, with a worn Colt; with Sean) | **The skin and the light on it.** The hands at 12k triangles each, the MetaHuman's normal and roughness kept, a working man's hands painted in (tan line, veins, nails, dirt, a scar: #693); subsurface that doesn't glow under a lamp; the held layer shaded by what's behind you. The steel lifted so its shape reads by day (`held_grade.py`), the case colours and walnut showing. Characters and art. | 5, 8, 9 | Opus, medium | OK the hand's look (a sheet). A fal texture pass would be a few dollars: asked first. | GPU ~$0.25 |
| **5** (after the slice) | **Sean's own grip**: hand capture on the printed Colt (#1054) replaces the guessed finger poses; fingers get a second axis (spread). | 6 | Opus, medium | Film his hands (#1054's shot list). | GPU ~$0.15 |
| **6** | The coach gun and the Winchester through steps 1 to 4 (the Winchester's receiver is #1049). | | Sonnet for the recipe parts | Play them. | GPU ~$0.50 |

GPU spend so far and the month's cap (`MONTH_CAP`, $9) are in each run's `job.json`. A step stops
and asks before it would pass $3.

## Rules

- Presentation only: `RevolverState`, the tuning's times and the shot's line aren't touched without
  Sean. A slower reload is his call (step 1's question).
- Motion is procedural, by dials (CLAUDE.md); mocap only where Sean records it.
- Harlan's hands are private (`assets/people/private/`): built from the Studio by
  `tools/characters/fetch_fp_hands.sh` locally and by `render.yml` on the runner, never committed.
- `human_body.gd` and `outlaw_brain.gd` aren't rewritten during the slice.
