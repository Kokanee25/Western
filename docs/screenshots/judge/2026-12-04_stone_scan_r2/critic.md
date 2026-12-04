# Blind critic: stone scan, round 2 (2026-12-04)

Renders: `build/critic_extra/*.png` (1280x720). Targets: the jail sheet (#780) and the undertaker sheet (#1141).
Crops are in `critic/`.

## Top five

1. **The jail's outside is small dark rubble, not big warm coursed ashlar.**
   Renders: jail_front, jail_corner. Crops: `jail_front 440 192 496 288` (`critic/1_jail_rubble_front.png`),
   `jail_corner 592 224 368 240` (`critic/1_jail_rubble_corner.png`).
   The painting's jail is buff sandstone laid in long, level courses of squared blocks (roughly 30-60 cm long),
   with dressed quoins at the corners, cut lintels and sills over the windows, a stepped parapet with a coping
   and a "JAIL / SHERIFF" sign. The render reads as a fine pebble/cobble mosaic in grey-brown, every stone
   about fist-sized and round, so from 20 m the wall turns to a noisy grey-brown grain and the building
   looks like a field-stone shed. Corners are the same rubble (only a faint lighter strip), windows have no
   stone dressings, no sign. Likely cause: a rubble/cobble stone texture mapped at too small a world scale,
   with a cool grey albedo. Cheapest fix: swap to (or bake) a coursed-ashlar sandstone variant at about
   3-4x the current texel scale, warm the albedo toward the painting's honey-buff, and give the corners,
   lintels and sills a plain lighter dressed-stone material.

2. **The cell wing is icy blue-white and glossy, where the painting is warm buff stone in lamplight.**
   Renders: jail_corridor, jail_cell. Crops: `jail_corridor 0 0 576 720` (`critic/2_corridor_blue_wall.png`),
   `jail_corridor 512 400 384 320` (`critic/2_corridor_blue_floor.png`), `jail_cell 384 32 208 448`
   (`critic/2_cell_wall.png`).
   The painted cell room is honey sandstone blocks with a worn dark flag floor, a hanging lantern and warm
   window light. The render's walls are near-white with blue shadows and smeared, oversized, marble-like
   shapes (the left corridor wall looks like veined marble or ice), and the floor is a pale blue tiled
   surface. The cages also read as wooden lattice rather than riveted iron strap. Likely cause: the walls
   and floor here get only cold sky/ambient light (no warm lamp), and the stone's albedo is too light and
   its texture stretched (wrong UV scale on the long corridor wall). Cheapest fix: use the same warm ashlar
   as fix 1 at the right scale, darken the floor to the worn flag, add the corridor lantern as a warm
   light, and drop the ambient's blue.

3. **The office whitewash is grey camouflage blotches, not worn cream lime plaster.**
   Render: jail_office. Crops: `jail_office 80 160 288 560` (`critic/3_office_blotchy_plaster.png`),
   `jail_office 368 224 352 192` (`critic/3_office_back_wall.png`).
   The painted office has warm, off-white plaster, slightly uneven, with a little stone showing where it
   has worn at the edges and low down, lit warm by the windows and a lamp. The render's plaster is a cool
   grey-white covered evenly, floor to ceiling, in hard-edged dark-grey patches the same size everywhere,
   which reads as a camouflage pattern or mould, not wear. The room is also empty (no desk, stove, rack,
   bench), so the walls carry the whole frame. Likely cause: the wear mask is applied as uniform noise
   with a hard threshold and no tie to edges, height or corners; the base colour is too grey. Cheapest fix:
   warm the base to cream, soften the mask's threshold, and drive the wear by height and corners (more at
   the skirting, door jambs and window reveals, almost none mid-wall).

4. **The undertaker's cellar walls are bare tan stone, with no lime-wash at all.**
   Renders: undertaker_ice, undertaker_ice_bin, undertaker_embalming_shelves, undertaker_rack. Crops:
   `undertaker_ice_bin 256 16 464 352` (`critic/4_cellar_bare_stone.png`),
   `undertaker_embalming_shelves 48 0 624 400` (`critic/4_embalming_wall.png`).
   The painted embalming room and coffin store are rubble walls lime-washed white over dark stone: patchy,
   chalky, worn through to grey stone in places, damp darker near the floor; the ice room is darker
   grey wet rubble. The render's walls are one evenly lit honey-tan stone with deep, cartoon-like crevices
   (looks like a stylised flagstone tile), the same in every room and close in colour to the floor, so the
   cellar reads as a warm sandstone grotto instead of a cold whitewashed one. Likely cause: the lime-wash
   layer isn't on (or is fully transparent), and the stone texture's normal/AO is too strong for its scale.
   Cheapest fix: turn on a whitewash coat over the rubble with a worn mask (bare stone showing at knee
   height and corners), weaken the crevice AO, and leave the ice room unwashed, darker and greyer.

5. **The cellar floor is the wall stone laid as tiles, with bright seams of light leaking through.**
   Renders: undertaker_ice, undertaker_ice_bin, undertaker_rack. Crops:
   `undertaker_ice_bin 640 480 256 208` (`critic/5_floor_seams.png`),
   `undertaker_ice 368 512 672 208` (`critic/5_flagstone_floor.png`).
   The painted cellars have packed-earth floors strewn with sawdust, straw and wood shavings (ice room) or
   plain worn boards. The render's floor is large square slabs of the same crazed stone as the walls,
   divided by straight dark grooves, and short white dashes of light shine up through the slab joints near
   the ice chest, which a viewer reads as a rendering fault. Likely cause: floor panels built as separate
   tiles with small gaps, letting the sun or a light from below leak through; the floor reuses the wall
   material. Cheapest fix: close the gaps (overlap the panels or put a backing slab under them) and give
   the cellar floor its own earth/sawdust material.

Also noticed (not in the five): the ice blocks are opaque grey cubes, not cloudy translucent ice; the
outside ground is a flat dark brown that turns nearly black in the foreground; the jail front view is half
blocked by a large orange object at left.
