## The visual checks in CI

**The visual checks in CI** (`.github/workflows/visual.yml`, every night at 06:43 UTC if main
changed since the last check, and by hand): every fixed view (the valley's, #1753) rendered twice under xvfb and lavapipe on two runners at once (~3-4 h
each, a fresh Godot and region a building), then `tools/scene_probe.gd`, `tools/golden_check.py --from=A` and `tools/visual_checks.py
--from=A --twin=B --probe=P` (the art session's tools, layout notes above). Red on any failure;
the run's summary lists what failed and the artifact `visual-report` holds golden | render |
difference for each. A building's views in their own Godot (`golden_check.py --render`): `--only=` of a few views renders
them as the full run does. `scene_probe.gd` loads the valley (headless):
the folk at 15:00, then a man stood in saloon B's bar room.
On a real GPU (#1411): `python3 tools/golden_check.py --render --gpu [--only=]` runs the same on a Runpod
pod (docs/layout/ci.md, "The GPU runner"); the goldens are lavapipe's, so its check is a guide only.
