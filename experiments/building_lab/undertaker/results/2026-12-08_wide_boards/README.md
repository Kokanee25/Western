# #1707: wide boards of mixed widths, the lumber partition lightened, the ceilings' moiré hunted

`sheet.jpg`: Sean's reference and the bench after; the workroom, saloon B's bar room by day and its bar by lamp, before
(main) and after. Lavapipe renders, 960x540 (render_valley.gd / saloon_b/render_frame.gd). No GPU ($0).

What changed:
- **Mixed widths in the part** (Sean, 2026-12-08): a library entry's `board_mix` (min, max m) draws each inside member
  as one board of its own width, one of six steps across the range, never its neighbour's (`PropKit.mixed_board_w`,
  SpecBuilding's walls, gables and ceilings; SamplePanel). R1 rough pine [0.15, 0.30], P4 buff drop (saloon B's walls)
  [0.11, 0.19], P10 [0.15, 0.30]. P5/P6 (beaded, milled) stay 9 cm. A member is as wide as a judged one was
  (#826's 24 cm), as many mixed boards as the mean comes nearest (R1, P10: one; P4: two), so the floors carry what
  they did and the members are as many: three mixed boards a member (0.675 m) broke the floor under the lumber
  partition; one board a member made the hotel 18,011 members (cap 16,000).
  Saloon B's "after" renders were drawn one board a member; its boards are now two a member, drawn the same.
- **P10 `painted_white_wide`** (whitewash-white on wide plain pine, no bead, no nails): materials judge r1 (nails read
  stamped: tile tell) and r2 (`docs/screenshots/judge/2026-12-08_white_wide_r{1,2}`): game, no tile tell, judged
  without the yardstick (the Studio's references aren't in its checkout). Approved `few` only.
- **The workroom** (`inside_work`): its side walls' middle stretch, its front and back partitions' workroom faces and
  the lumber room's partition (both faces; it was rough dark boards, #1646) in P10. Mean brightness 58 -> 69 of 255
  (the reference 98).
- Saloon B: its buff boards in mixed widths; at these distances the change barely shows.

The moiré (not fixed): the ceiling's dots are single bright pixels in rows along every board joint, in columns across
the boards. They stay with scan_wood at `bisect=0` (`renders/moire_ceiling_bisect0.jpg`), with warp, AO, SSIL, sun
dust, the bead, the paint's relief and the arris off, with nails filtered to their footprint, and with boards
overlapped 0.6 mm. Two targeted fixes (nail filter, overlap) changed nothing: reverted. Next test: the ceiling
dropped a few mm off the loft's joists, or the joists hidden (the columns look like they fall on them, 16 in).
The lab's `wood.<uniform>=v` variants reach the building's `_lib_mats` now. Before, a tree walk found 3 of them.

Critic (one blind round, `critic.md`): A (after) nearer than before; still (1) dim and low-key, (2) the reference's
boards read to it as horizontal shiplap (Sean decided vertical), (3) the coffins and bench pale and smooth, (4) bare
walls, (5) glossy orange floors with confetti shavings. Moiré: still dotted rows on the workroom's ceiling, and nail-like
bright pixels in two lines on the bench view's right wall.
