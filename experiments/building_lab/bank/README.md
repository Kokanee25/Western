# The bank's three layouts (#2187)

A lab: nothing here is in the game. Sean picks a layout; the next step builds it for the valley (the lot is `bank` in
`config/valley.json`: x 42.0-52.0, 14 m deep, the granite walk 1.2 m up). The plan and set list are
[`docs/briefs/buildings/bank-plan.md`](../../../docs/briefs/buildings/bank-plan.md), written on layout A.

| | A. The glass front | B. The vault below | C. The cashier over it |
| --- | --- | --- | --- |
| Storeys | one, 14 ft clear | one, over a vault cellar | two |
| The vault | walk-in, brick, at the room's end; its door faces the street door | in the cellar, down a stair behind the clerks' side | as A's |
| From the street | the vault's door, day and night | the long counter and the front desk's safe; never the vault | the vault's door; a lit window upstairs |
| The back way | a passage beside the vault | the clerks' room, then the stair | through the cashier's office |
| Someone asleep in it | no | no | the cashier, over the vault |
| Members | 1,878 | 1,866 | 2,796 |
| Memory at 17 KB a member (the hotel's measured) | about 31 MB | about 31 MB, and the pit's dig | about 46 MB |

Members are the building with plain-box stand-ins for the new props, no furniture. All three are far inside the 16,000 cap.
**None fits the valley's memory today:** the last measured peak was 4,085 MB of 4,096 (#2121), about 11 MB spare. The
placing step needs that settled first.

**Recommended: A.** It is the easiest to read from the street and to rob in more than one way, it costs the least, and a
one-storey brick bank is documented for its date (Idaho Springs). C is what most Colorado banks were. B is the only one with
`valley.json`'s vault cellar (PROPOSED, #737); picking A or C means that entry goes.

Drawings and renders side by side: `renders/compare.jpg` (`compare.py`). Drawings: `sheet/layout_<k>.jpg`, drawn from the built members. Renders: `renders/`, software (lavapipe) on a bare
lab ground, for comparing only: not the game's light or grade, the brick a trial shader of this lab's, the counter and desks
boxes, the doors' leaves left out inside and at night.

## What the period says

The full list with links is in the plan's Sources. What decided the layouts:

- **Size.** Measured by scaling the Library of Congress's Sanborn maps (about 1 ft either way): Silverton 1883, 25 x 48 ft,
  two storeys of brick, 12 in walls, offices over, the stair opening on the street beside the bank; Lake City 1886, 25.5 x 51.5,
  two storeys of stone; Durango 1883, 24.5 x 74 and 24.5 x 48; Georgetown 1886, 16 x 57 and 23.5 x 41.5, a stone room about
  20 x 15 ft behind the second (a vault or fireproof store: inferred, the sheet doesn't label it). All six are two storeys. The lot's
  33 x 46 ft is wide for one and right in depth.
- **One storey.** The First National Bank of Idaho Springs, about 1880: one storey, brick, tall display windows, dressed
  sandstone sills, a metal cornice (National Register nomination).
- **The vault.** Lake City's Miners and Merchants Bank (1877) still has "a large walk-in vault with three foot thick wall of
  local brick". Chubb (1875, English) gives the door, the day gate, iron shelves, no lamp left inside, and calls a basement the
  best place for one, if it can't be tunnelled into.
- **Rooms.** Croff (1875): counting room, counter, cashier's office, directors' room, vaults. Bolles (1884): paying and receiving
  tellers, bookkeeper, cashier; the porter carries the books out each morning and back at night.
- **Not found:** a lamp left burning to show the vault from the street (INFERRED); photographs of a Colorado bank's inside from
  these years; coin bag and tray sizes; the drawings in Croff's and Bicknell's plates (the text was read, the scans' host is blocked).

## Two things in the record that don't fit

- `valley.json` says the bank's **rear wall is on the rear lane**. The lot is 14 m deep and the lane starts 24 m behind it. Each
  layout's rear door opens on a yard that runs to the lane, as the jail's does.
- The missions want a **"weaker rubble back wall"** and `valley.json` says brick. All three are brick at the front and sides and
  rubble at the back (PROPOSED): it settles both, and a cheaper back is what a builder would do.

## What the builder needs (the next step; gameplay's `src/structures/`)

`bank_building.gd` adds these over `SpecBuilding` for the lab; the picked layout needs them in `stone.gd`:

- each floor's own girders (one list serves every floor today), and a beam pocketed in a stone wall (all);
- a half-glass street door in a stone wall (A, C): the night view of the vault counts on it, the door being shut; the renders
  leave the leaf out. PROPOSED, no source found for a bank's glazed door;
- a brick vault's roof, and an iron vault door that is a working door with a lock (all; the lab's is fixed open, its gate shut);
- a second storey: stairs, partitions and leaves upstairs in a stone building (C); a vault cellar and its dig (B);
- **a brick finish.** The library has rubble and plaster, no brick. It is the first thing the look needs (all).

Also: B's day safe stands on a joisted floor. A stand-in of solid iron (about ten tons, some five times a real one) broke it; a
real two-ton safe wasn't tried, so give it a brick pier of its own. In A and C the safe is on the vault's flags.

## Run it

```sh
python3 experiments/building_lab/bank/make_spec.py          # the three specs
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --only=test_building_bank.gd   # checks; exports the members
python3 experiments/building_lab/bank/draw_layouts.py       # the drawings
VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-driver vulkan \
    -s res://experiments/building_lab/bank/render_lab.gd -- --out=build/bank_renders --size=800x450
```

Traps: a stone wall breaks its courses at every opening's head, so windows and doors on one wall share a head height or a
lintel is cut to a sliver; upstairs leaves must be built in band 4 or they hang on nothing.
