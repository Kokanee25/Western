## The smoke test

**The smoke test** (`src/debug/smoke_test.gd`, `SmokeTest`; `-- --smoke-test [--smoke-out=FILE]`
on any build, a release export included): 30 s of the street (the gang in, a stick on the range, a
member alight, a shot), every error counted by a Logger, then `[smoke] ok ...` and exit 0, or
`[smoke] FAILED` with the errors and exit 1. With `--world=valley` it runs in the valley (at least one
person there, the stick 30 m from you on the dirt; its line ends `world valley`), and with
`--mission=sheriff|sheriff_dies|coach` it fails if the mission never started (a `moment` or the
`CoachCut`). The nightly (`nightly.yml`, job `smoke`, from source, headless) runs four legs: the valley,
the sheriff on the road, No Law's sheriff's last day, the coach heist (~1 min each). Drawn, its clock starts at the first frame on
screen, and each event waits for a few frames after the last; on the desktop it fails if the native
plugin isn't loaded. In `build.yml` the export job no longer releases:
`smoke` runs each export on its own runner (Linux headless and drawn under lavapipe at 640x360,
Windows headless), each in the old town and then the valley (#1003), and only then `release` (the GitHub Release) and `pages`. **Memory (#1788):** on Linux it prints
`[smoke] memory at N s` every 10 s on stderr (resident and swapped; a thread, so a minutes-long drawn start shows too) and
its verdict says `memory peak N MB`; the job streams the log (a runner killed for memory keeps nothing) and puts each peak
in the run's summary. The drawn valley peaks ~17.5 GB under lavapipe (~7 GB llvmpipe's shader variants), so its runner
gets 8 GB more swap. A PR changing a `*.gdshader`/`*.gdshaderinc` (test_map.json's `drawn_smoke`, `test_select.py`'s
`drawn` output) exports and runs the smoke too. No macOS build since
2026-11-03 (Sean tests only on Windows; a macOS runner bills 10x): the `native-build` action and
the export preset still know it.
