# The undertaker's: a player's walk (AI, 2026-12-11)

**How I walked it.** I drove the running valley game with the dev bridge only. I started at 14:00 on the
street in front, went up the front steps and walked through each room with `walk`. Then I went down to the
cellar, up the bulkhead into the yard, onto the ramp and up to the side door. Where a walk stopped short I
read where the player had got to. I didn't read any plans. I used `goto` to get to the street, to get
unstuck, and (after the fall in finding 4) to reach the rooms I hadn't walked yet. With a broken leg the
player can only hobble, so I note where a later "stopped short" might come from that. The screenshots are
in `shots/` (65, not kept in the repo: 40 MB) and the evidence crops in `crops/`.

What I found, from front to back: an open front shop (the pine box, a metal casket and a sample board) with
the door in the middle; a parlour or counter to the west with a satin casket and an office behind a counter
window; a narrow viewing room down the east side with an open casket, candles and a bench; the workroom in
the middle with the cellar hatch in its floor; a small room on the east side with a cooling board, then the
double side door to the ramp; and a full-width kitchen/bedroom at the back. In the cellar there's a stair
room, a preparation room with a drained table, a coffin store along the east wall, a store of bottles and
demijohns on the west, and the bulkhead stair out to the east.

## Findings (most important first)

1. **The open hatch is in the middle of the workroom's walking line, and nothing guards it on the front side.**
   I walked from the hall door toward the back door (110.6, -16.6 → 110.6, -23) and fell straight through:
   "You land hard", in the cellar at (109.6, -1.9, -23.8). There's a rail on the east side only, a loose
   plank lies in front of it, and the floor is covered in shavings. Every trip from front to back goes past it.
   *Walk and layout.* `crops/01_hatch_no_guard.jpg`, `crops/16_workroom_layout.jpg`

2. **The viewing room can't be reached from the front shop.** The hall's east wall (x ≈ 112.45, z −11.2 to
   −13.9) has no door: walking east, I slid along it the whole way. The family would have to go in through
   the back half of the house, past the workroom and its hatch, to see the body. While I was against that
   wall, "E: sit down" kept coming up, as if a chair in the viewing room could be reached through the wall.
   *Walk and layout.* `crops/02_hall_east_wall_no_door.jpg`

3. **The viewing room is too narrow for a viewing.** It's about 3.2 m wide (x 112.5–115.7, z −10.1 to
   −15.5). The draped bier, the open casket and two candle stands fill the middle; a bench and chairs line the
   walls. The door from the back swings inward and blocks the west aisle (stopped at 113.0, −14.5). On the east
   side the bench and a candle stand leave no way past (stopped at 115.4, −15.1). There's room for two
   mourners, not a family. `goto` into the room put me standing on the casket. *Walk and layout.*
   `crops/03_viewing_room_crowded.jpg`, `crops/04_viewing_door_blocks_aisle.jpg`

4. **The side door and its ramp don't work as the wagon door.** From the yard, walking up the ramp to the door
   at (115.8, −21.3) slides the player off the ramp's north edge onto the ground at (116.1, −22.05). It happened
   three times, even starting from the top of the ramp, and I never got in. Going the other way, from inside
   the door at (113.4, −21.3), the player "landed hard: foot broken, pelvis broken" and blacked out. I had just
   teleported there, so try that one again. Coffin boards lean in the doorway inside, the window next to the
   door is drawn crooked, and the bulkhead pit is right beside the ramp's foot. *Walk and layout.*
   `crops/06_side_door_boards_crooked_window.jpg`, `crops/05_bulkhead_pit_by_ramp_no_doors.jpg`

5. **The bulkhead has no doors.** From the yard it's an open stone-lined pit beside the ramp, with only its
   side walls and no slanted doors, open or shut. Nothing is around it, so anyone in the yard (or a horse)
   could fall in. *Layout.* `crops/05_bulkhead_pit_by_ramp_no_doors.jpg`

6. **No coffin can get from the cellar to the wagon easily.** The coffin store is along the cellar's east
   wall. Its racks jut into the passage, and walking north I stopped at (114.8, −19.15). Out by the hatch stair
   means a steep stair with a post at its foot and a door to turn through into the stair room. Out by the
   bulkhead means a passage about 0.9 m wide and long, which I couldn't enter on a slant from the store side
   (stopped at 114.66, −18.2; it worked walking square on). *Walk and layout.*
   `crops/10_cellar_coffin_racks_block.jpg`, `crops/11_bulkhead_stair_narrow.jpg`

7. **Getting from the workroom to the front shop goes through one narrow door into a cluttered hall.** The
   back door of the hall (about 110.6, −15) is a single leaf that swings into the hall. A bench of folded
   linens stands beside it, and the pine box and the metal casket on trestles take up both sides of the front
   room. A finished coffin can't come through to the showroom without a man moving things. *Walk and layout.*
   `crops/07_hall_back_door_linen_bench.jpg`, `crops/12_pine_coffin_in_front_room.jpg`

8. **The pine coffin on trestles blocks the way between the front room and the west parlour.** Walking west
   from (110.0, −12.8) I stopped at (109.4, −12.8). I was already hobbling, but it sits in the opening.
   *Walk.* `crops/12_pine_coffin_in_front_room.jpg`

9. **In the cellar's prep room a post stands hard against the end of the embalming table** (about 110.5, −21).
   You can't work round the head of the table, and a stretcher can't swing in from the stair room door. Another
   post stands at the foot of the hatch stair. *Walk and layout.* `crops/08_cellar_post_at_table.jpg`

10. **Daylight shows between the floor joists above the cellar's west wall** (stair room, about 105.5, −19).
    The rim is open, so the cellar isn't closed against weather, rats or smell. *Look and build.*
    `crops/09_daylight_gap_cellar_wall.jpg`

11. **The street front doesn't say "undertaker".** The sign on the false front can't be read from the street.
    The right-hand window (the viewing room) is shuttered and dark, and the left one shows a casket only
    faintly. A real shop put a coffin or two in the window and painted UNDERTAKER / FURNITURE big on the front.
    The neighbour to the west is a flat grey box. *Look.* `crops/13_street_front.jpg`,
    `crops/17_viewing_room_shuttered.jpg`

12. **The back strip's east half is a long empty room with a door to the yard** (about 113, −24). The west half
    is a kitchen and bedroom with a stove beside the bed. Bed, stove and work all share one back room behind
    the workroom, with the prep room under the kitchen. *Layout.* `crops/14_empty_back_room.jpg`

13. **The office looks into the parlour through a counter window** (about 107, −13.5). It's a plausible pay
    window. But the parlour, the shop and the office are three cramped rooms in what should be one good
    showroom. *Layout.* `crops/15_office_counter_window.jpg`

## How I'd lay it out instead

An 1882 undertaker was usually a cabinetmaker and furniture dealer first. I'd make the whole front one wide
salesroom with nothing in the walkways: furniture, two or three caskets on low trestles against the walls, a
coffin in the street window, a counter or desk at the back corner, and the door in the middle. On the
east side, behind the salesroom, would be the parlour (viewing room), at least 4 by 4.5 m. A family should be
able to enter it straight from the salesroom through a wide door, with the bier in the middle, room to walk
all round it, and chairs against the walls. The workroom would take the full width behind them, with the
bench under the windows and the board rack on the back wall. The cellar hatch would be in a corner against
a wall, with a rail on its open sides, or replaced by an outside cellar entrance only. A cooling room would
sit next to wide double doors on the yard side, level with a broad ramp, so the wagon backs up to the door
and nothing goes through the house. Coffins would be kept dry on the ground floor or in a loft over the
workroom, not in a cellar. The bulkhead (with its doors) would go to the back of the yard wall, away from
the ramp. Living quarters would go upstairs or in the back, closed off from the trade.
