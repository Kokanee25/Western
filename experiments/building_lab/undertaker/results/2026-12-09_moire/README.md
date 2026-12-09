# #1725: the ceilings' moiré found and fixed; floors in rows of mixed widths

Lavapipe renders in the valley, 960x540 (`render_valley.gd --views=workroom,bench`). No GPU ($0). The "before"
renders are main after #1724; the "after" renders have this fix, both before M2's wall grime (#1556) merged.

**The cause.** The dots are the boards' *edge faces*. Each finish board is drawn as a box; its long edges are vertical
faces 9-24 mm deep. Two kinds of gap show them: the 2-4 mm gaps a SpecBuilding leaves between its members (a ceiling's
3 mm, a wall's plain boards' 4 mm), and the hairline cracks between boards meant to abut, which open by float rounding
at the valley's coordinates (~115 m from the origin; the lab at the origin shows none). RoomLight's window spots are
"nearly level across the room" and cast no shadow on the boards, so they light an edge face square-on while the board's
face takes grazing light. Each sliver is under a pixel wide, so it aliases to single bright pixels along every joint,
in columns where the spots' cones fall: the moiré.

How it was proven (`build/moire1-8`, the lab's new variant dials):
- the edge faces drawn black (a debug uniform): the dots turn black (`renders/ceiling_crop_edges_black.jpg`);
- the window spots hidden: the dots go;
- boards overlapped 1 mm: the hairline cracks' dots go (bright dots 3058 -> 2086 in the crop), the member gaps' stay;
- not the cellar lamps through the floor (a first guess: CellarSeal on the walls' layer changed nothing; reverted),
  not the joists, the ceiling's height, the shadow atlas or biases.
#1707 had already ruled out the wood shader's layers, AO, SSIL, warp, dust, nails and a 0.6 mm overlap.

**The fix.** scan_wood's `joint_close` (m): a board is drawn this much wider at both long edges, its +Y edge set back a
quarter of it into the board, so where neighbours overlap one lies 0.5 mm behind the other (no z-fight). SpecBuilding
sets 2 mm on every library finish but the floors (`JOINT_CLOSE`), shutting the widest member gap (4 mm). Shadows use
the same vertex, so the light can't get through the joints either. The workroom's ceiling: bright dots 3058 -> 1545
in the crop; what's left are nail heads in a grid along the joists (`renders/ceiling_crop_before_after.jpg`, before
above). The bench view's two lines of bright pixels on the right wall are gone; the walls' joint lines still read.

**The floors** (Sean, 2026-12-08 on #1639: "floors too if their planks read uniform"): `SpecBuilding._floor` lays each
row's boards at mixed widths round the floor board's own width (FL1's `board_mix` [0.11, 0.19] spread round 0.14, the
mean held, so the joists carry what they did), PropKit.mixed_boards' choice (never a neighbour's width); a last sliver
under half the narrowest joins the row before. Test: `test_the_floors_rows_are_mixed_widths`.

Critic (one blind round): `critic.md`.
