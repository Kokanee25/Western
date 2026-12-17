## The building planner (tools/props/building_plan.py, #2019)

A building's set list and ChatGPT package, written from its plan file:

- **Input:** `tools/props/building_plans/<name>.json` (fields in the tool's docstring): the building (lot, size,
  grade, keeper; CANON's facts apart from what's only proposed), its rooms (rect, use, windows, lamps) and per
  room the props (job, size in cm, material and finish, wear, quantity, place, kit id, members and grain, how it
  breaks, period sources). Edit it, never the outputs.
- **Output:** `docs/briefs/buildings/<name>-plan.md` (the plan, the light room by room, the lighting notes, the
  sources) and `<name>-chatgpt.md` (the new props in ChatGPT days, paste-ready in `docs/briefs/chatgpt-assets.md`'s
  conventions with #2022's wear rules; the import checklist and where each goes).
- **The kit decides what's new:** a prop whose `kit` is a file in `assets/props/kit/` is the kit's (its size read
  from its members' box); anything else is new and needs a period source, members with grain if it's wooden
  furniture, and one shape a kit id. `--check` fails on a fault or a stale output; `--all` does every plan.
- **Days:** `DAY_UNITS` (8, proposed: hand-held 1, counter-top 1.5, furniture 3, large 4); first-fit, biggest first.
- **Tests:** `python3 tools/props/test_building_plan.py` (plans clean and up to date, a missing source and a
  misplaced prop caught, no second of a kit prop, days fit).
- **Next:** the building lane turns a plan's building and rooms into `config/buildings/<name>.json`; its lamps
  table is the shared lighting rig's input (the barber's plan, "Lighting audit").
