## The visual checks in CI

**The visual checks in CI** (`.github/workflows/visual.yml`, every night at 06:43 UTC if main
changed since the last check, and by hand): every fixed view rendered twice under xvfb and lavapipe on two runners at once (~1–2 h
each), then `tools/scene_probe.gd`, `tools/golden_check.py --from=A` and `tools/visual_checks.py
--from=A --twin=B --probe=P` (the art session's tools, layout notes above). Red on any failure;
the run's summary lists what failed and the artifact `visual-report` holds golden | render |
difference for each. Rendered with `--fresh` (`screenshots.gd` loads the scene again before every
view, as `golden_check.py --render` does), so no view carries the one before it and `--only=` of
a few views renders them as the full run does.
