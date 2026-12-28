# RoomLight: a room's own fill, and the windows through the twilight (#2163, 2026-12-28)

Rendered here in software (lavapipe, 640x360): the GPU's community cloud had no card in four tries on the
day (one pod came up with no Vulkan surface: $0.013). Rig: `tools/lighting_bakeoff/bakeoff.gd
--plan=tools/props/building_plans/doctor.json`, the variants `room_fills.json` and `dusk_before.json`.

## A room's own fill: `rooms_before_now.jpg`

Left, the house's one fill in every room (`room_fills` off); right, now. The doctor's front office, surgery
and sick room have a fill each (`light.fills` in `config/buildings/doctor.json`); his hall and dispensary do not.

| view | the house's fill: mean, median | a fill of its own: mean, median |
|---|---|---|
| front office, 10 h | 84.3, 83.3 | 77.7, 74.0 |
| surgery, 9 h | 77.8, 60.7 | 71.3, 49.3 |
| sick room, 9 h | 71.0, 62.3 | 63.0, 51.0 |
| hall, 12 h | 29.6, 21.0 | 27.9, 17.3 |
| dispensary, 16 h | 25.6, 23.3 | 25.6, 23.3 |

The fills as the rig reports them at 9 h: the house 0.467 (0.173 before his dim rooms were lifted, at
`window_gain` 3.33 for 9); the front office 0.206, the surgery 0.158, the sick room 0.203. The three rooms'
shadow sides are darker and their windows carry them again; no seam shows at a doorway or under a ceiling.
The hall's own walls, floor and ceiling did not move (each within 0.4% in the frame); what changed in its
view is the surgery seen through its door. The dispensary's frame is the same to the last digit.

The first lighting critic of the doctor's chose the old light in all five views of these three rooms
("paler and flatter") and the new in all five of the dim rooms: this gives each its own. No critic round was
run on it: the doctor's two rounds are used (never a third), and the change is the cure that critic named.

## Through the twilight: `dusk_before_now.jpg`

The doctor's front office at 19.3 h and 19.7 h (the rig's 24 June, about sunset and after it), left with `day_window_dusk` 0 (the
windows out 13 minutes after sunset), right at 0.25. Mean 60.2 to 63.9 at 19.3 h, 56.8 to 59.1 at 19.7 h: by
his lit lamps it is a cool wash on the wall and floor by the windows, as it should be. A room with no lamp
lit shows it more: the golden view `hotel_dining` (below in the PR).

`hotel_dining_golden_before_now.jpg`: the golden view of the hotel's dining room a few minutes after sunset
(the gate's fixed arc, 18.5 h), the old golden left, now right: mean 33.6 to 36.6 (2.93 apart, the gate's
floor 1.5), the cool light on the left wall, the ceiling and the floor by the windows. Approved again. The
other four views rendered are within the gate with nothing approved: `saloon_front_dusk` 0.08,
`inside_store_afternoon` 0.03, `undertaker_showroom` 0.04, `hotel_room` 0.28.
