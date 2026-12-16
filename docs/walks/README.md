# Walks: can the player get everywhere a man would? (#1849)

Every slice building walked with the player's own body. Run 2026-12-15. Per building, in `docs/walks/<building>/`:

- `plan_<level>.png`: the floor plan, street at the top. Green is floor he walked to (pale green: only stooped).
  Red is floor he could stand on but never reached. Magenta is floor he walked into but couldn't walk back out of.
  Grey has no room for his body. Each problem has a number.
- `problems.md`: the walker's numbers by room, and the numbered problems.
- `sense.md`: whether the plan makes sense for what the building is in 1882, with a verdict.

Saloon B's and the undertaker's earlier walks (`ai_walk*.md`, `period.md`) are kept beside them.

## How it walks

`tools/room_walker.gd` and `tools/walk_rooms.gd` work on one building at a time, on the building lab's set
(the building, its ground and its walk; never the valley, #1615). Every door is unlocked and opened as a hand
opens it. A grid of 0.25 m covers the lot and every room. At each cell, every floor his capsule fits on is a
spot: radius 0.3 m, 1.78 m standing, the 0.3 m his step-up takes in its stride left out. Table tops, roofs and
girders are not counted as floor.

From the walk in front of the street door, the walk is breadth first. The player is set down on each spot he
has reached. Then he walks to each neighbouring cell with his own `_physics_step`, the forward key held and
steered at it. Where he comes to rest is the spot he reached. Steps, stairs, thresholds, ladders and every
collider (furniture, props, an open leaf) are his body's to meet. He climbs a ladder by walking into it, as
in play.

After the walk, the walker records:
- the spots he can't walk back out of;
- each use point the spec lists (reached if a walked spot is within 0.6 m, or 1.2 m for a seat or a bed);
- each door's clear width, and each leaf's swing (the lab's `door_swings`);
- each stair, walked whole, up and down;
- for each cut-off patch of floor, what his body meets on the way to it.

Commands:
```sh
godot --headless --fixed-fps 60 -s res://tools/walk_rooms.gd -- [--only=doctor,store]   # build/walks/<b>/walk.json
python3 tools/walk_sheet.py [--only=...]                                                 # the plans and problems.md here
```
The full run takes about 100 min, most of it the hotel (46 min) and saloon B (14 min). CI's check is
`tests/test_walk_rooms.gd`: the quick walk on a 0.4 m grid, every room in `config/walk_rooms.json` still reached.

**What the lab's set is not:** the valley's ground, its street dressing and the townsfolk. Outside, the set
stops a few metres from the walls. In play a shut door opens with E, not with a walk. Here every door stands
open, so a door that blocks the way is one that blocks it when open.

## The verdicts

| Building | Floor he can stand on / reached (rooms) | The walk | Sense (1882) | Pick |
|---|---|---|---|---|
| Doctor's | 153 / 131 m2 (the rest under the loft's eaves) | Every room. The sitting room's kitchen door swung into the table: **fixed**. | tweak: a consulting room; a loft scuttle | tweak |
| Store | 557 / 440 m2 | The family's three rooms were cut off by their own doors swinging across the 1.2 m hall: **fixed**. The cellar is cut off at its stair's foot: the rail, the newel and a post leave the turn into it barely his width (the 0.25 m walk missed it, CI's 0.4 m walk squeezed through) (#1752). **#1995:** the party wall and its arch walked: both halves, the lobby and the back passage to the storeroom reached. | the shop is 55 ft wide by 35 deep: **now a double store** (#1995, Sean's 4A) | the cellar stair in #1752 |
| Jail | 251 / 249 m2 | Every room since #1995: the grille gate and the cells' doors hung (iron, locked, the deputy's keys), the corridor and each cell walked (a hand's breadth by each cage's back, under its top straps, left). | sound | none |
| Hotel | 762 / 760 m2 | Every room. The back stair's foot lands 0.18 m from the stair hall's wall (#1752). | tweak: the landlady's blind sitting room; rooms 7 and 8 missing | tweak |
| Church | 56 / **0** m2 | **Nothing inside can be reached**: the tower's three front steps can't be climbed (#1752, Sean's report). | tweak: 8-9 pews a side; a vestry | #1752 |
| Silver Spike | 96 / 42 m2 | **The dance floor can't be reached**: the outside stair runs under the roof's eave, 1.13 m of headroom at its head, and he stops 0.15 m short of the landing. | tweak: a lean-to with a cot | **re-plan the stair** |
| Line shack | 11 / 9 m2 | Every room and use point. | sound | none |
| Harlan's cabin | 9 / 9 m2 | Every spot. | sound | none |
| Harlan's barn | 24 / 24 m2 | Every spot. | sound (a hay door) | none |
| Saloon B (confirm) | 385 / 383 m2 | Every room since A2 (the cellar's way is tight: CI's 0.4 m walk misses it). The stage's steps can't be climbed: he stops at their foot (#1752). | (#1880) | #1752 |
| Undertaker's (confirm) | 269 / 231 m2 | Every room and use point since #1995: a ladder up through the workroom's scuttle into the loft (reached its length under the ridge; the low eaves and the coffin boards' bearers are what's left). | (#1857) | none |

**Town-wide:** no privy is placed on any lot but the jail's (spec'd, built "with the props, later"). Every
Sanborn-mapped lot of the period had one out back. This is for Sean and the prop lab after the slice.

## Stair faults for #1752 (listed, not fixed here)

- The church's tower steps (rise 0.95 m): he stops at the first riser. They are the only way in.
- The Silver Spike's outside stair: the eave over its head; see above.
- Saloon B's stage steps (rise 0.76 m): he stops at their foot.
- The store's cellar stair: at its foot the rail, the newel and a cellar post close the turn into the cellar,
  so 116 m2 of cellar is cut off.
- The hotel's back stair: its foot lands 0.18 m from the stair hall's front wall. Coming down, he walks into
  the wall and has to turn off the bottom tread.

## Sources for the sense notes

Checked in this session: the Library of Congress HABS records for the Sweetwater County Jail at South Pass City,
WY (HABS WY-50), the Cochise County Courthouse in Tombstone (HABS AZ-83), the Virginia Hotel in Virginia City
(HABS NV-15-3) and the Jefferson County Jail and Sheriff's House in Madison, IN (HABS IN-84); the NPS Bodie
Historic District page; Wikipedia's Sanborn Maps article (outhouses and stables were mapped). The LoC Sanborn
index for Tombstone (sheets of 1886 and 1889) was found but its sheets were not read. Palliser's *Model Homes*
(1878) and Bicknell's *Village Builder* (1872) are on archive.org, but their files were out of reach here, so
nothing is cited from them. Where a note gives a period practice without a source, it is general knowledge and
says so.
