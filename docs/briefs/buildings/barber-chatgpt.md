# The barber's (Barber & Bathhouse, lot 13): the ChatGPT package (#2019)

Written by `tools/props/building_plan.py barber` from the plan ([`barber-plan.md`](barber-plan.md)); the conventions are `docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **0 new props in 0 ChatGPT days** (a day is 8 units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). Sean pastes the block for each day; nothing here is sent by a session.

**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the credits and docs.

## The import checklist (the Claude session that brings them in)

One session a day's delivery, props lane, branch `claude/props-barber-import-<day>`, as #1940 did (PR #2021):

1. The review comes first (Sean, 2026-12-17, #2030): every ChatGPT batch is reviewed by a Claude session before any of it goes in, against this plan and the props already in the game: size, look (#2022's wear), kit file, breakage, cost, renders in the valley and one blind critic round; a verdict a prop: in, fix (a note Sean pastes to ChatGPT) or drop. The batch on ChatGPT's `chatgpt/<what>` branch is never merged as it stands: the session branches from main and brings in only what passes (sources, LODs and previews stay on ChatGPT's branch).
2. Read the batch's branch and README; check it touched only its own folder (the hand-over rule above), no paid, licensed or bundle files (chatgpt-assets.md "Never"); open the GLB headless and list its objects against the job's pieces (names, Grain_ empties).
3. Check scale and pivot against the plan's size (2 cm), +Z front, origin on the floor at the base's middle (a wall prop: its back; a hinged part: its hinge); count triangles and texture sizes against the job's budget.
4. Copy the GLB (its embedded maps taken out, as `experiments/prop_lab/barber_bathhouse/integrate.py` does) and its maps to `assets/props/models/<id>.glb` and `<id>_albedo.png`, `<id>_orm.png` (their .import as the doctor's: mode 2, mipmaps; lane trap); credit "made by ChatGPT, 2026-12" in `CREDITS.md`.
5. Write the kit file `assets/props/kit/<id>.json`: one member a piece (`draw: {shape: mesh, model: <id>, part: <piece>}`), its box, wood (`oak`, `pine`...) and grain from its Grain_ empty, `seat` for a seat, `holds` for what holds water, `in_game: false` until judged; glass as GlassProp, metal solid.
6. Place it from the plan: a new dressing batch in the building's spec (or its factory script, never the JSON by hand where a script writes it), at the plan's (x, z) and facing; `use` points for what a man uses.
7. The in-game tests as #1940's (`tests/test_chatgpt_furniture.gd`): it loads and stands; a kick slides or tips it; a square shot holes a board and a grazing one splits it along its grain; a man dropped on it; a seat sits a man (thigh clearance); what holds water leaks when holed. One test file a building (`tests/test_<name>_props.gd`).
8. Its cost: draws, triangles and video memory with the building's props in view (`tools/perf_bench.gd`), against the 1 ms of "everything else" (`config/frame_budget.tres`); memory a member against the 15 KB rule.
9. Render it in the valley by day and lamplight beside the room's other props (software; GPU only for the judged round, #1565), one blind critic round (a second only if the first fails), then the `waiting on Sean` sheet: pass, fix (the note to paste to ChatGPT) or fail.

**Where each goes** (from the plan):

| Kit | Room | Qty | Place | Size cm | Class |
| --- | --- | --- | --- | --- | --- |
