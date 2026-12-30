## The visual checks in CI

**The visual checks in CI** (`.github/workflows/visual.yml`, every night at 06:43 UTC if main
changed since the last check, and by hand): every fixed view (the valley's, #1753) rendered twice under xvfb and lavapipe, a runner a building and copy (a fresh
Godot and region a building), then `tools/scene_probe.gd`, `tools/golden_check.py --from=A --whole` and `tools/visual_checks.py
--from=A --twin=B --probe=P` (the art session's tools, layout notes above). Red on any failure;
the run's summary lists what failed and the artifact `visual-report` holds golden | render |
difference for each. A building's views in their own Godot (`golden_check.py --render`): `--only=` of a few views renders
them as the full run does. `scene_probe.gd` loads the valley (headless):
the folk at 15:00, then a man stood in saloon B's bar room.
On a real GPU (#1411): `python3 tools/golden_check.py --render --gpu [--only=]` runs the same on a Runpod
pod (docs/layout/ci.md, "The GPU runner"); the goldens are lavapipe's, so its check is a guide only.

**The gate's pace** (#2163, `docs/briefs/golden-gate.md`): `golden_check.py --render` starts Godot on a fixed step
(`--fixed-fps 60`) and `screenshots.gd` draws the world only for a view's last 48 frames (the game's viewport off
through the load, the waits and between views), stages each view at its own frame of the run (`view_frame`: `PAD`
after the load, `SLOT` a view) and saves the mean of the last eight. `frames.json` beside the renders says what
frame each view was staged and saved at; the check fails a view staged late or off the fixed step, and with
`--whole` one that was never rendered. A lot has `GOLDEN_LOT_MINUTES` (180) before its Godot is killed and the
next lot goes on. The check's lines are an annotation on the run ("Golden images"), which a session can read
(`gh api repos/Kokanee25/Western/check-runs/<id>/annotations`).
