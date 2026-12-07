# #1638 B4: RoomLight on for good (lavapipe, 1280x720; the shack 960x540)

Pairs, before | after: `jail_pair.jpg` (office at night), `church_pair.jpg` (nave lit at night, top; by day), `hs_pair.jpg`
(hotel lobby by day from its lab, top; the line shack inside at 11:00). Before: `room.bounce_fill` 0 (the constant fills) on
main's RoomLight, which also never took on a building built after it came on (the hotel's lab, No Justice's line shack).

| view | mean luminance | share under 0.02 |
|---|---|---|
| jail office_night | 0.0114 -> 0.0143 | 0.92 -> 0.89 |
| church nave_lit (night) | 0.0272 -> 0.0372 | 0.67 -> 0.60 |
| church nave (day) | 0.2231 -> 0.2376 | 0.14 -> 0.12 |
| hotel lobby (day) | 0.1282 -> 0.1279 | 0.21 -> 0.21 |
| line shack inside (day) | 0.0078 -> 0.0405 | 0.90 -> 0.49 |

The fills (`run_measure.gd`: each spec in the lab, every lamp lit; night / day, constant -> RoomLight's): doctor 0.04 -> 0.27 /
0.10 -> 0.40, store 0.15 / 0.50, saloon B 0.45 / 0.68, undertaker 0.18 / 0.32 (cellar 0.17), jail 0.12 / 0.23, church 0.26 / 0.62,
hotel 0.15 / 0.53, line shack 0.30 / 0.38, Harlan's cabin 0.07 / 0.18, barn (no lamps) 0.006 / 0.16. In the hotel's lab at 15:00
the probe 0.32 -> 0.36, at 21:30 0.04 -> 0.14.

Cheap judge: `docs/screenshots/judge/2026-12-07_b4_on_for_good_cheap/cheap.md` (concept targets only).
