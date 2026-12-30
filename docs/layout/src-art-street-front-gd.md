## src/art/street_front.gd (a building's front from the street)

Art's, #2305 (the New Occidental; `tests/test_street_front.gd`). Four parts, each asked for in a building's spec
and each rebuilt as our own code (nothing from a `chatgpt/` branch or from the Backyard repository is in them).
Saloon B (`config/buildings/saloon_b.json`) is the one building that asks.

- **The coat on the scan** (`materials.finishes.<role>.want.set`: a finish's own dials, so the store, jail,
  barber and hotel that share the library's entries are as they were). `scan_wood.gdshader`'s `paint_scan`
  turns the one paint block to follow the weathered scan's relief: chips run in slivers along the grain and
  off the ridges, cracks open at board joints and ends, the film thins at hand height and low at the walk
  (`paint_walk`, set by `SpecBuilding._lib_material` from the ground floor), each board its own value and hue.
  Off indoors (`wl_indoors`) unless `paint_scan_rooms`; broken and cut faces stay raw as before.
- **`FrontEdges.marks(building, dials)`** (`materials.edges`): which members are drawn to a profile past
  their boxes, read by `SpecBuilding._library_finishes` and drawn by `PropKit.lib_profile_mesh` (`grow`: out
  of the box one way; `longer`; `stops`: a chamfer that runs between a foot and a head stop). Window and door
  heads get `Profiles.head_cap`, sills `Profiles.sill`, jambs a bead, `posts.prefix` posts a stopped chamfer.
  It returns the marks; nothing is kept on a member (a Dictionary meta stops a member resting as a row).
  The boxes, their collision, support and breaking are untouched.
- **`StreetGlass.dress`** (`materials.glass.look: "street"`): each pane's mesh on `Layers.VIS_GLASS` with
  `street_glass.gdshader` (thin dusty glass, rippled, more mirror at a glancing angle); the rooms' probes leave
  that layer out; `mirrors` (a box and an eye point in the building's space) each make a **`StreetMirror`**
  (`src/render/street_mirror.gd`): a reflection probe only panes take, taken once from the road and again on
  the hour while the camera is within 70 m. **`InteriorFillPart`** (`src/render/interior_fill_part.gd`): a
  spec's corner cut is left out of the room's indoor fill (`RealLook.inside_building` reads both).
- **`StreetFront.dress`** (`front.street`): `sign` (a member `street/sign` hung under a named beam, in the
  top band so it rests on what it touches: the beam gone, it has no load path; the board is drawn by its
  child `HangingSign`, letters from `SignArt.letters`); `awnings` (a **`StreetAwning`** a named beam: canvas
  sheet and valance in `awning_canvas.gdshader`, an iron frame, painted words; touching its beam alone, so
  `Fittings` drops it when that beam breaks, at its own weight (`fitting_mass`)); `glass` (gilt words on the
  panes inside a box: children of the pane, gone with it); `slate` (a member on the wall's boards, drawn by
  its child `FareSlate`). All of it is freed and made again on a rebuild (meta `street_front`).

Not yet (PR 2 of #2305): canvas that tears, takes a ball, burns and is saved.
