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
- **ChatGPT's hand-over and the review** (Sean, 2026-12-17/18, #2030, #2047; in full at the top of
  `docs/briefs/chatgpt-assets.md`): a building's furnishings start from its plan, never a hand-made list; every
  package opens with the hand-over rule (`HANDOVER_RULE`: ChatGPT pushes only to `chatgpt/<what>`, its own folder and
  README, never our docs, kit, tests or a PR), and its import checklist with the review (size, look, kit file,
  breakage, cost, valley renders, a blind critic; in, fix or drop), the batch brought in from main, never merged as
  it stands. The barber's first batch: `experiments/prop_lab/barber_bathhouse/` (README, `integrate.py`).
- **Quirks** (#2048): a plan's optional `quirks` (three to six small faults and habits: name, room, what, who, meets,
  lines, fixed) render as a PROPOSED section for Sean to pick; any line in one goes through `Speech.say` (#2056).
- **The lighting plan** (Sean, 2026-12-21, #2132; #2163; `docs/briefs/cinematography.md` §4): a building is done
  only with its lighting plan and its cinematography pass. `lighting.plan` in the plan's JSON: the valley `lot`, a
  `rule`, and per room its `motive` (what the light says), `sources` (every light and the 1882 thing that gives it),
  `sun`, `haze`, two or three `shots` (name, from, at, fov, hours, in building metres) and `aim` (the audit's
  measures), then `pass` (what the pass changed, the critic's verdict). The lamps, doors and windows are never
  listed by hand: `godot --headless -s res://tools/props/light_census.gd -- --spec=res://config/buildings/<id>.json`
  asks the building (`building_plans/light/<id>.json`: each room's lamps with energy, reach and lit hours, its
  openings with the compass they face and the hours the sun stands at them) and the page prints it. The planner
  checks every lit room is a room and each shot's camera stands in it. A plan of `kind` "light" is a lighting plan
  alone (saloon B: built before the planner; rooms from the census, no set list or package). The rig shoots a
  plan: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/<name>.json [--rooms=a,b]
  [--hours=12,21.5]` (each shot at each hour in the valley, with the audit's measures and the fills in `report.json`).
- **Days:** `DAY_UNITS` (8, proposed: hand-held 1, counter-top 1.5, furniture 3, large 4); first-fit, biggest first.
- **Tests:** `python3 tools/props/test_building_plan.py` (on the hotel's plan since #2081: plans clean and up to
  date, a missing source and a misplaced prop caught, no second of a kit prop, days fit, quirks checked).
- **Next:** the building lane turns a plan's building and rooms into `config/buildings/<name>.json`; its lamps
  table is the shared lighting rig's input (the barber's plan, "Lighting audit").
