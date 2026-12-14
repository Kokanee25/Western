# Saloon B: a player's walk (AI walker, 2026-12-13)

## How I walked it

The game was already running: the valley with only this building loaded, at 14:00. I drove it over the dev bridge
with `walk` (the player's own body; when a walk stopped short of where I asked, I took it as blocked), `look`,
`read look` (what is under the crosshair), `press interact`/`jump`, and screenshots. I used `goto` three times:
once to start, once to get from the dance hall to the front of the bar without walking back down, and once to put
myself in the upstairs corridor. The game was very slow (frequent 5-second stalls), so I walked each part once
rather than every corner twice. I did not read anything about the building.

## What is where

The corner door at the south-west corner (about 8.5, -10) opens straight into the **bar room**, which takes the
whole front of the ground floor. The **bar** runs north-south along the east side (counter face at about x 15.8,
from z -12 to -23), with a back bar of arched mirror bays against the east wall and a bartender in the aisle.
Card tables fill the west and middle of the room. Along the north wall, from west to east: a door into a
**back hall** (x 8-10), an upright piano, the door of a **card room** with a faro table and a wheel of fortune
(x 10.5-14.2, z -24.5 to -32), and in the far north-east corner, past the end of the back bar, the door into an
unlined **store room** (barrels, crates; z -24 to -32) with a back door and stoop onto the yard. The back hall
holds the only **stair**, which climbs south against the west wall from z -30 to z -23. A door from the side
street (about 7.6, -25) also opens into this hall, and a second back door with a stoop is at about (10.3, -32).
**Upstairs**: a gallery runs down the west side over a well that looks into the bar room. The space over the
bar is a big empty **dance hall** with benches along its walls. Its north end is a raised **stage**
(about x 14.6-18.6, z -20.6 to -25) with footlights, a red curtain, a painted backdrop and a piano in the
wing. Small **bedrooms** open off a back corridor behind the stair top. A front bedroom at the corner has doors
to the gallery and to a **balcony** that runs the whole Main Street front, wraps the corner and runs up the side
street to a dead end at about z -22.6. There is no outside stair and I found no cellar.

## Findings, most important first

1. **A pit beside the west back stoop traps you, and that back door can't be reached.** Walking to the second back
   door at (10.3, -32) drops you into a hollow between the stoop and the wall, at y 0.15 (the yard around is
   0.9-1.2). From there the stoop can't be climbed and every walk goes nowhere (0.0-0.7 m). Only a jump gets you
   out. I tried twice from the yard side and ended in the pit both times, so I never got in by this door. The
   ground also drops to about 0.15 along the east side (21.9, -20). *Walking.* `crops/01_trapped_pit_by_back_stoop.jpg`

2. **The stage has no steps.** It stands about 0.76 m above the dance hall floor (y 5.83 against 5.07), with a
   plain skirt across its front and no steps at the front or the sides. The way in from the corridor is a narrow
   slot at x 14.5, z -22.6 to -23.1, between the wall and the stage end. The walker sticks dead there (0.0 m on
   three tries), and only a jump gets you up. Performers, the piano player and a man thrown onto the stage in a
   fight all need steps. I walked off the front through the curtain without trouble. *Both.*
   `crops/03_stage_edge_no_step_west.jpg`

3. **The stage can't be seen from the bar room or the gallery.** It is upstairs over the north end of the bar,
   facing south down the dance hall. From the bar room floor all you see is the dance floor's joists (11, -17
   looking up). The west gallery sees only the side of the stage across the well. So the bar room has no show
   at all, and the dance hall has no seats facing the stage, only benches against its walls. In an 1880s
   variety saloon the stage sits at the end of the main room, or the gallery boxes face it. *Layout.*
   `crops/02_upstairs_hall_stage_no_steps.jpg`

4. **The door from the bar room to the stair hall is stuck half open and blocks the way.** At (9.0, -23.7) the
   door leaf stands ajar: you can see the bar room through the gap, but it can't be walked through or opened.
   To reach the only stair from the bar room you have to go through the card room, which has an opening into the
   hall at about z -25, or go outside to the side street door. So the rooms upstairs have no plain route from the
   bar. *Both.* `crops/10_hall_door_half_open.jpg`

5. **Doors never show a prompt and `interact` does nothing.** At the front bedroom's balcony door (8.5, -9.9),
   the back door (17.5, -32), the west back door (10.3, -32), the hall door (9, -23.7) and the side door
   (7.6, -25) I got no "E: open", and pressing interact changed nothing. Every door I passed was already open,
   and every one I found shut or half open stayed that way. *Walking.*

6. **The upstairs front bedroom's two doors fight each other.** The gallery door and the balcony door both swing
   into the same corner (8.2, -10.5). The open leaf stops you walking straight from the gallery to the balcony,
   so you go round the desk. At that jamb the wall lining stops short, and bare framing and the back of the
   siding show through as a purple slot. Pink slots also show at other wall joints in the room. *Both.*
   `crops/05_front_room_door_gap.jpg`, `crops/06_front_room_two_doors_gaps.jpg`

7. **No outside stair, and the side balcony goes nowhere.** The balcony along the side street stops with a rail
   at about (6.4, -22.6), with no stair down. There is no back stair to the yard either. The upper floor (a
   dance hall, a stage, bedrooms) has one narrow interior stair. That is a long carry for a body from upstairs
   and a fire trap, and a house with rooms to let would usually have a private outside stair to them. *Layout.*
   `crops/07_side_balcony_dead_end.jpg`

8. **The bar aisle is a single man wide, and the barkeep fills it.** From the open south end (18.6, -12) I got
   1.5 m behind the counter, then stopped against the bartender at (19.3, -13.5). There is no room to pass him,
   for a second barkeep, a fight, or anyone ducking behind the bar. *Both.* `crops/04_behind_bar_barkeep_blocks.jpg`

9. **Chairs and tables crowd the inside of the corner door.** Just inside the entrance, at (10.3-10.9, -12.9),
   walks north and north-east stop after 0.1-0.4 m against chair backs (chair_33 and chair_34). You have to go
   round to the west at x 9.5. That is the one doorway for coming in, for a fight spilling out, and for carrying
   a man out. Several other walks between the tables also stopped short (for example near 10, -17.7). *Both.*
   `crops/12_bar_room_entry_stuck.jpg`

10. **The store room's north-east corner catches the walker.** At (20.0, -31.6), between the barrel rack and the
    wall, the walker ended up three times when I was heading for the yard, and twice it then went nowhere
    (0.0 m). *Walking.* `crops/09_storeroom_corner_stuck.jpg`

11. **The store room's walls are pink inside.** The walls are bare studs (fine for a store room), but the back of
    the siding renders bright pink rather than raw boards, and daylight shows through gaps between the boards.
    Pink slivers also show where the walls meet the roof in the upstairs dance hall. *Layout (look).*
    `crops/08_storeroom_pink_siding_backdoor.jpg`

12. **The corner entrance is split by a post.** The corner door is two door leaves at right angles with the
    corner post between them, so each opening is narrow. A corner column is period, but carrying a man out
    on a door or a stretcher would have to turn through one narrow leaf. *Layout.*
    `crops/11_corner_door_post.jpg`

13. **No cellar.** I found no trap door behind the bar or in the store room, and no cellar doors outside. A saloon
    this size kept its beer and spirits cool below the floor. *Layout.*

14. **Low headroom under the stair.** The hall runs under the stair, and near the stair foot (8.15, -28.5) the
    walker had to crouch. It's tight for two men passing or for carrying anything. *Walking.*

## What works well

- The stair climbs cleanly from y 1.1 to 5.07 with no catches, and it lands right at the gallery and the corridor.
- The front balcony is walkable from end to end and round the corner. The rail and the doors to it read right.
- The back door from the store room, with its stoop and steps down to the yard, works (17.4, -32 to -34.7).
- The bar room reads as a saloon: a long bar on one side with the back bar and mirrors, card tables in the open,
  a piano on the back wall, a separate faro/card room, and stock kept behind the bar end.
- A side street door into the stair hall is a good, period way to reach the rooms upstairs without passing through the bar.
- The west gallery over the well gives a good view down onto the card tables (a good spot for a shooter or a watcher).
- The stage curtain lets you walk through it, and the dance hall floor is big and clear (room for a crowd, or a brawl).
