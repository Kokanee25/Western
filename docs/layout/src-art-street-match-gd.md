## src/art/street_match.gd (the street painting's shot)

- `src/art/street_match.gd` — the street painting's shot (`StreetMatch`, view `shot_match_street`:
  feet, look point, lens and hour fitted to `docs/concept/street-golden-hour.png`, gun out).
  **The reference judge:** `python3 tools/judge.py --note="what changed"` renders
  `shot_match_saloon` and `shot_match_street` into a new round, `docs/screenshots/judge/<date>_r<n>/`
  (each render + `<view>_judge.png`: render | painting with a 3×3 grid of numbers, both 16-colour
  palettes, the biggest differences in words; `report.md`, `report.json`) and adds a line per view
  to `docs/screenshots/judge/history.md`. Measures (Lab, at 1280×720): brightness, warmth, chroma
  and contrast, the mosaic (detail: dE to a 3 px blur), tile size across/down (autocorrelation of
  the high-passed luminance), palette gaps; one score per view (mean severity, lower is closer).
  `--from=DIR` judges renders already made. Every art change is judged with it; keep every round.
  **Judge v2** (2026-10-02, after `docs/ART_REVIEW.md` §5): the score is whole-frame *style*, not
  composition: L* percentiles and the deep-shadow / blown-highlight shares, chroma, warmth and
  the chroma–L* correlation (symmetric); coherence (fine detail on the mid-scale structure),
  grain in flat areas, near tiles finer or far tiles chunkier than the painting's (one-sided, so
  noise and chunkiness can never buy a better score); edge hardness; palette gaps relative to
  the painting's own quantisation. The old mosaic/tile/region numbers are still printed, not
  scored. `python3 tools/judge.py --probes` is its test: the review's probes (the painting, shifted
  60 px, block and pixel noise, blur, greyscale, a grade toward the painting's light, and round 27
  against round 25) must rank as a viewer would; run it after touching the measures. `--pick="…"`
  records Sean's verdict on a round. Scores before round 28 are v1's and don't compare.
  **The blind critic** (`tools/critic.py`, since 2026-10-04, the rule in How we work): after
  every art merge, `critic.py prepare <round>` lays the two paintings and the round's renders
  (and `--extra=DIR` renders, the tour's frames once they exist) in `<round>/critic/` and prints
  the prompt; a fresh Agent (general-purpose, nothing else in its context) gets that prompt as
  its whole task, looks only at those images, makes a crop per difference with `critic.py crop`
  (the same box from the render and the painting, side by side at 3×) and writes
  `<round>/critic/critic.md`: the five biggest differences a viewer would notice, biggest
  first, with crops; `critic.py top <round>` prints the top three for the status entry. The
  judge measures style; the critic says what a person sees; both choose what's next.
  **The cheap judge** (`critic.py cheap`, #609, rubric `docs/concept/judge/CHEAP.md`): "does this
  look like a cheap indie or AI-made game, and why?" `cheap OUT VIEW... --from=DIR [--film=DIR]`
  lays the renders (and a film strip of a folder's frames) out as a, b, c... with the concept
  targets and prints a fresh Agent's prompt; it writes `OUT/cheap.md` (ten tells PASS/FAIL/N/A with
  crops via `critic.py cut`, a verdict AI slop / cheap indie / good indie / AA / AAA-feeling, the
  five biggest reasons with cause and cheapest fix). `OUT/numbers.md` (deep shadow, L* spread, black
  floor, contrast and chroma far/near, texture repeat) is not shown to the agent. `cheap-log OUT`
  adds a verdict line per view to `history.md`. Self-test: `cheap-probes OUT` (four renders of the
  street shot in `cheap_probes/`, ranked in `ranking.json`) then `cheap-probes OUT --check`;
  `cheap-probes --numbers` checks the measures alone (`cheap_probes/README.md`: the numbers and the
  probes, kept out of the rubric the agent reads). Every art status entry carries its verdicts.
  `--refs=DIR` (on `cheap` and `cheap-probes`, #613): official AAA screenshots (RDR2, KCD2, Hunt
  1896, Dishonored 2) from the private Studio's `references/` (its `manifest.yaml`: scene, game, what
  to look at) listed beside the targets as what "AA" / "AAA-feeling" look like; read in place, never
  copied into OUT (`refs.txt` names them), refused if DIR is inside this checkout. `--film` also takes
  a strip already made (a round's `f.png`). Without `--refs` the prompt is unchanged.
  **Golden images** (`tools/golden_check.py`, the rule in How we work): every view in
  `tools/screenshots.gd` has an approved render in `docs/screenshots/golden/<view>.png`;
  `--render` (or `--from=DIR`) compares each render to its golden on two measures (the mean
  absolute difference per channel and the share of pixels moved by more than 24/255) against
  `tolerances.json` (two looks since the real look became the default, #641: every view in the
  painted look, `--painted`, guarding layout, people and effects, and `REAL_VIEWS` again in the real
  look as `<view>_real`, its light and exposure; all of them real would be ~13 h under lavapipe;
  per view: a still's floor is mean 1.5 / share 1%; scenario views with
  physics, particles or brains have theirs set from two renders of the same build, `--approve
  --noise=A,B`, three times the measured noise) and writes golden | render | difference ×6 for
  each failure; exit 1 on any. Approving a new look re-approves its goldens in the same merge
  (`--approve --from=DIR`). Lavapipe renders only: a real GPU differs everywhere. The gameplay
  session wires the check into CI (needs `mesa-vulkan-drivers` + `xvfb` on the runner).
  **The visual checks** (`tools/visual_checks.py`, since 2026-10-05, Sean via gameplay's
  automated-checks brief): from the renders, `blank` (a frame of one colour, black, or mostly
  exact black: a NaN in the lighting or a player blacked out in a scenario), `missing` (magenta
  pixels), `flicker` (`--twin`: two renders of one build differ by more than the view's measured
  noise, the goldens' `tolerances.json`); from `tools/scene_probe.gd`'s data (headless, ~20 s:
  the street with its people and the gang, then the saloon shot staged; `scene_probe.json` +
  each man's posed vertices in `people/<phase>_<name>.bin`), `missing` (grid materials with no
  texture), `feet` (a standing or seated man's soles in the ground, or a standing man's both
  off it), `floating` (floor-standing props and the street's dressing over or into what's under
  them: five rays across the footprint, the highest surface wins) and `clothes` (the share of
  an inner layer's vertices near a garment that lie outside its surface, worst pair per man,
  by HumanBody's garments and what they cover). Limits in `tools/visual_checks.json`; its
  `known` entries are measured faults tolerated at today's value, each with why.
