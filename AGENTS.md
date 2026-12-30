# AGENTS.md — for coding agents other than Claude Code (Jules, Copilot, Codex)

Salt Creek is a first-person Western immersive sim in **Godot 4.7.2**, GDScript, with a Rust native
plugin (`addons/saltcreek_native`). Claude Code sessions follow `CLAUDE.md`; this file is the short
version for other agents. When the two differ, `CLAUDE.md` wins.

## Your task
- Work **only on the issue you were given**. Read the issue and all its comments first. If its prompt
  says "start only if PR #N is merged" and it isn't, stop and say so in a comment.
- Small, self-contained changes. Don't refactor, rename or reformat code outside the task.
- Never touch files another open PR is changing (check the open PRs). Never edit
  `src/bodies/human_body.gd` or `src/people/outlaw_brain.gd`.
- Branch from `main`, never push to `main`. Open one PR that says `Fixes #N` and, in a line each:
  what changed, why, and what Sean should try.

## Rules of the game's code
- Systems over scripts; tunable numbers in data (`config/`, `.tres`), not code.
- **Performance never fakes the game:** no hiding, freezing or skipping what the player sees.
- Saves happen only when the player sleeps in a bed. Lines people say are text unless a script is
  approved.
- No copied code from other games or repos; no assets with licences that forbid redistribution.
- Keys and secrets never in the repo.

## Build and test
```sh
tools/setup.sh                                                  # Godot, the native plugin, the import
godot --headless --import                                       # after adding class_name scripts
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd     # all tests (exit 1 on failure)
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --files=test_name   # one file
python3 tools/test_select.py --base=origin/main                 # the tests your change needs
```
- Every change gets a test. Tests must pass in any order (each file runs in a fresh World3D).
- Never run two valley games at once (the drawn valley needs ~14 GB).
- CI ("Test and build") runs on the PR; it must be green before merging.

## Where things are
`docs/LAYOUT.md` indexes one file per system in `docs/layout/`; read only the one you need.
The story's facts are in `docs/story/CANON.md`. Don't change them.
