# #1611 B2: each room's fill from its own light (GPU, RTX A4000, 1280x720; two jobs on `gpu-renders`: b2-room-fill $0.11, b2-room-fill-2 $0.11)

renders/ the eight views at fill_gain 4 (what merged); sheet_gain.jpg before | gain 2 | gain 4 for the saloon at night, the store at
night, the coffin store and the embalming room; dark_corners.md the brief's measure, before against gain 4; critic.md the one blind round.

What changed: RoomLight's `Zone` a probe (the house's InteriorAmbient, a cellar's CellarAmbient), for a spec whose `light.bounce.fill`
asks (the undertaker's, the doctor's, the store's, saloon B's). A lamp's rays give its flux on the room's surfaces (4 pi x the mean of
the engine's falloff x d^2) and the albedo they hit; the zone's fill is flux x rho / (1 - rho) / its surface x its enclosure x
`fill_gain`, by day its windows' sky too (`fill_window_gain` 2). The buildings' constants are floors (`fill_floor` 0.15 of the night's,
`fill_day_floor` 0.5 of the day's). `room.bounce_fill=0` is the before, in the same load.

The night fills (lab, every lamp lit, gain 1): the cellar 0.043 (the constant 0.035), the undertaker's house 0.036, the doctor's
0.067, the store's 0.039, saloon B's 0.113 (each house's old night fill 0.02). Gain 1 (round 1) and 2 barely showed: the real look's
grade takes the low end; at 4 the cellar's plank wall and pillar show their stone (texture in the darkest fifth 0.18 -> 1.36), the
saloon's 2.19 -> 3.56, the store's 1.55 -> 3.10, and the pools stay brighter than the corners. By day little moves (the store's
shop 8.03 -> 7.91).

The critic: larger indie 55% (B1's cellar: larger indie, low end). Dark but textured: the coffin store's left wall and its pillar
(B1: crushed). Still crushed: doorways into unlit rooms, the coffin store's bottom-left corner. Flat: the store by day, the saloon's
cream walls at night (the fill is one level a probe: B2's zones are a building's house and its cellar, not each room).

Render CPU (GPU runner, x0.65): B2 adds no lights; before/after draws match and differ by the view order's shadow modes (coffins 2.88
/ 2.26, rack 2.71 / 1.99, embalming_shelves 11.77 / 9.59 over budget as on main, shop 4.20 / 4.49, counter 4.44 / 5.50, shop_night
4.66 / 3.88). Lavapipe couldn't run the valley here: the container's 16 GB, killed at 13+ GB twice.
