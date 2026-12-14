# Saloon B walked (#1880): the walker's report, the rehearsals, three re-plans

Nothing here changes the building. Coordinates are the spec's: x runs from the yard wall (0) toward the side street (12.8), and z from Main Street (0) to the back (21.95). Valley world = (20.4 - x, -10.05 - z).

| File | What it is |
|---|---|
| `plan_draw.py` → `plan_now.png`, `reach_now.txt` | The plan as built, a floor per panel. Green is where a 0.6 m capsule can stand; the red numbers are the problems below. |
| `walker.py` → `walk_result.txt` | The in-game walker through every room, in the valley (`--region=saloon`, headless). Each room starts at the last room's end, so one stop fails one room. |
| `rehearse_now.py` → `rehearse_now.txt` | The moments, rehearsed in plan. These are gameplay's scenes, and they're rehearsed here, not built. |
| `plans.py` → `plan_A.png`, `plan_B.png`, `plan_C.png`, `plans.txt` | The re-plans, each checked for reach, sightlines and routes. |
| `docs/walks/saloon_b/ai_walk.md`, `crops/` | The blind walk: a fresh agent playing it, unbriefed. |
| `docs/walks/saloon_b/period.md` | The 1880s sources. |

## The walker's report (as built, main 3d916eca)

The walker's reach was 22 of 33 rooms and legs on the first try. Every room can be reached somehow; the numbered failures are below.

**Ground floor**
1. **Corner doors:** half a metre inside, the chairs of the table at (9.05, 3.6) stop you. The walk into the room's middle fails. *Walker and blind walk #9.*
2. **Behind the bar:** the aisle is 0.73 m and the barkeep fills it, so you can't get past him. *Walker and blind walk #8.*
3. **The store room's back corner:** by the barrel rack it catches the walk to the back door. *Walker and blind walk #10.*
4. **A hollow beside the back stoops:** the ground there is 0.15 m. Coming in from the yard you drop into it and can't climb the stoop. It is at both back doors. *Walker at x 3.0; blind walk #1 at x 10.7.*
5. **The stair hall:** the walk to the side-street door ends in the 0.54 m slot beside the stair. Headroom under the stair is low; the blind walker crouched there. *Walker and blind walk #14.*
6. **The bar room's door to the stair hall:** the blind walker found it stuck half open. No door showed a prompt to open or shut. The walker's `walk` opens doors on its own, so this needs gameplay's door check (PR #1901). *Blind walk #4 and #5.*
7. **The cellar trap:** it stands open in the store room's walking line; one run fell in. Two steps down its stair, your head meets the floor's edge, because the trap is 2.24 m long and too short for the stair. **The cellar can't be walked into.** *Walker. The blind walk never found the cellar (#13).*
8. **The only inside stair** lands 1.5 m from the back wall, behind the bar room's back wall. A man thrown down it is seen by no one in the bar room. *Rehearsal 5.*
9. **The corner post** splits the corner door into two narrow leaves. That's tight for carrying a man out, though carrying Earl clears at 0.9 m. *Blind walk #12; rehearsal 7.*

**Upper floor**

10. **The stage:**
    - It's upstairs, facing Main Street across the dance hall, side-on to the well.
    - From the bar room it's seen from 17% of standing places (11% seated), and not at all from the gallery.
    - It's 10 x 8 ft with 2.59 m over its boards, and no seats face it.

    *Rehearsal 2 and blind walk #3.* This is "the stage area is fucked".
11. **The wing:** you can't walk off the stage into the wing; the wing's steps don't take you. The wing is a 2.3 m closet. *Walker and blind walk #2.*
12. **The stage's steps:** they come down 0.88 m from the well's rail, beside the dance hall's door. They work (the walker got up them), but the blind walker never found them. *Rehearsal 2.*
13. **Out of rooms 6 and 4:** the walker sticks in the doorway. The leaves open outward into a 1.73 m hall. Room 5 passes. *Walker.*
14. **The office (the front room):** its balcony door and gallery door swing into one corner. The walk out to the street balcony sticks. *Walker and blind walk #6.*
15. **The gallery:** 1.16 m between the wall and the rail. It's the fight's firing line, seeing 68% of the bar-room floor, but there's no room to pass a man on it. *Rehearsal 4.*
16. **The side balcony:** it runs up the side street and dead-ends at a rail. *Blind walk #7.* (The outside stair from the upper hall's yard door down to the yard works; the blind walker missed it.)

**The look (for art, not the layout):** pink shows at wall joints and at the store room's siding backs, with daylight through the store room's boards. *Blind walk #6 and #11.*

## The moments, rehearsed in plan (gameplay's scenes)

| Moment | Now |
|---|---|
| Night 1: Cody in at the corner doors to No Law's table, the kick | The route is clear (1.0 m). The chair kicked out has 1.15 m behind it. |
| The Loudmouth on the stage, the room watching | **Fails.** 17% of the bar room sees the stage; the bit was moved to the piano for that reason (#1830). |
| The barkeep's round | Clear at 0.6 m, but he blocks the aisle behind the bar (problem 2). |
| A fight: cover, the gallery's firing line | Cover is fine (the bar, six tables, posts, stove). The gallery sees 68% of the floor; it's 1.16 m wide. |
| A man thrown down the stairs | **Fails as a scene.** The only stair is hidden in the stair hall. |
| The musicians' corner | The piano sits between the arch and the hall door. The band is upstairs on a 3.1 x 2.4 m stage. |
| Carrying Earl out | Clear at 0.9 m, out through one leaf of the corner door. |
| The upstairs rooms in use | They're reached, but doorways stick (problem 13). The hall is 1.73 m, and the stair hides at the back. |

## The re-plans (`plans.py`)

Every 1880s source found puts the variety stage on the **ground floor at the back of the main room**, seen from the floor, with boxes or a gallery along the sides and a stair near the stage. The sources are the Bird Cage (HABS ARIZ-10), the Sanborn maps of Tombstone 1886 and Dodge City 1884, and box houses; details in `period.md`. None put the stage in an upstairs dance hall.

| | **A: same shell, the stage comes down** (pick) | B: same shell, the stage over the well | C: 20 ft deeper, a variety hall |
|---|---|---|---|
| Size | 42 x 72 ft as now | 42 x 72 ft | 42 x 92 ft (the back yard 16 → 10 m) |
| Stage | 16 x 8 ft on the bar room's back wall, between the hall door and the arch. Front steps at the bar's end; back steps from the green room (the old gaming room, its arch the stage door). | 13 x 8 ft upstairs, framed over the well's back end, facing down the well. The well shortens to 14 x 14 ft. | 32 x 10 ft at the back of a 32 x 28 ft hall behind the bar room, with a dressing room behind |
| Seen from the bar room | **100%**, looking up 3-37° | 29% (34% seated), looking up 28-71° | 55% through the arches; the hall itself sees all of it |
| Stair | A new open stair, 1.2 m, up the well's yard edge to the link, in the room's sight. It's the throw-down stair. The hall stair stays. | The hall stair only, still hidden | An open stair along the side street up to a side gallery |
| Upstairs | The dance hall keeps a bandstand where the stage was. Room 6 is let again. The gallery and office stay. | The dance hall gets a bandstand. The dressing room stays (room 6). | The dance hall stays. Boxes on the yard side, a back gallery, four rooms of 3 x 2.9 m (small). |
| Bar | 20 ft, one section fewer | as now | as now |
| Tables | six, re-placed (No Law's by the side windows); the faro to the front windows, the wheel on the front wall | as now | as now, plus three in the hall |
| Kept | the shell, the frame, **the sawn girder (Payday Night)**, the bar and back bar, the tables, the well, gallery, office, back rooms, cellar, the stage's parts (floor, proscenium, curtain, footlights, the Baron's drop), all placement redone | everything downstairs; the stage's parts | the bar room whole, the dance hall and girder, the stage's parts |
| Against it | the bar is shorter, and the room is busier at its back | the stage is still mostly unseen, and the throw-down is still hidden | it changes valley.json's lot and cellar, it's the most work, and the rooms are small |

**Pick: A.**
- It is the period layout: the stage at the back of the main room, as at the Bird Cage and Schieffelin Hall.
- The whole bar room sees the Loudmouth, so his bit can go back on a stage.
- The throw-down gets a stair in plain sight.
- The shell, the frame and Payday Night's girder are untouched.
- The plan itself fixes 8, 10, 11 and 12.
- The rest are fixed in the build, whichever plan is picked: the tables clear of the doors (1), the aisle widened to 0.9 m (2), the store corner (3), the stoops' ground (4), the hall's slot boarded (5), the doors (6, 13, 14, with gameplay), the gallery and side balcony (15, 16).

## Sean's pick: A2 (2026-12-14, #1912)

A2 is plan A with three changes Sean asked for (`plans.py` `plan_a2`, `plan_A2.png`). The plan check passes: every room is reached, every route works, and the stage is seen from 100% of the bar room.

- **A change room behind the stage.** It's the old gaming room, with a costume rail, a mirror and a trunk. A stage door in `bar_back` (x 6.25-7.2, sill at the stage's 0.76 m) opens onto the stage's back, with four steps up inside the room. A door from the stair hall (`hall_wall`, z 14.55-15.45) means acts come in by the side street and never cross the bar room. The arch is walled up.
- **The card room upstairs.** The old office over the corner becomes the card room (5.3 x 5.3 m: the faro bank, the wheel and a table), off the gallery. The owner's office moves to room 3. Rooms 4, 5 and 6 are let, and the dance hall keeps a bandstand at its back.
- **The open stair off the stage.** It runs along the side street's side under the gallery's rail, in the well: x 10.35-11.35, 21 risers climbing +z from z 7.1 to the link at 12.19 (head [10.35, 12.19], dir +z: a stair's head is its corner). The link's rail has a gap at its head. No Law's table and its neighbour come in to (8.75, 7.6) and (8.75, 10.5).

## A2 as built (#1917)

`replan_a2.py` rewrites the spec once from main's; `tools/props/saloon_b_dress.py` re-places the props. To redo:
`git checkout origin/main -- config/buildings/saloon_b.json && python3 experiments/building_lab/saloon_b/replan_a2.py && python3 tools/props/saloon_b_dress.py`.
What the game's own checks changed from the plan:

- **The open stair stands on a beam.** Its top landed on nothing, so its stringers were 11 times over their limit. It now has a head beam (`open_head`) on a post at (10.25, 12.19), like the hall stair's, and a pair of posts under its middle.
- **Payday Night's panel is kept.** The sawn girder's panel (z 6.71-10.06) must fall on the bar and miss the stage. The bar's two sections move back 1.75 m (z 4.15-10.15), with its props and its people. The stage's front steps are three steep risers at x 3.0-4.0, stopping short of the panel.
- **No Law's table is at (8.65, 6.4).** Cody kicks Earl's chair from behind, from 0.8 m toward the side street. With the table at (8.75, 7.6) he stood on the open stair's first tread: the kick broke a spindle and Earl stayed in his chair. The table that stood by the corner door goes up to the card room, because it crowded No Law's south chair. That leaves five tables in the bar room. The way round No Law's table now runs north of it.
- **A furniture `level` is honoured.** The kit used to build every table on the ground floor, which put the card room's table in the corner doorway, so the stranger stuck there.
- Gameplay's checks were re-placed with it: the ways, the stranger's approach, the gunfight lab's places, the band on the stage.

- **The trap (7) stays as it was.** Lengthening it past the girder at z 15.775 let the game's player stand up under the girder and stick there (`test_stairs_walk`). At 2.24 m he stoops under the floor's edge and the girder together (#1733). It is the bridge's walker that doesn't stoop, not the player.
- **The ways round No Law's table stay 2 m clear of the drifter's chair.** SitChore walks a man straight to his seat from 2 m out. The way past the north chair came within that, so he walked into the north chair; `saloonb_cards_n` is now at (9.3, 9.0), `_n_1` at (10.0, 7.6) and a new `saloonb_cards_w` at (7.2, 8.9). Ways must link only to places defined before them: the loader drops a link to a later one.

### A2 walked in the valley (#1917)

`walker.py`'s A2 route, headless (`build/walk/sb_check.txt`, 129 walks over 34 rooms and legs):

- **The last full run reached 29 of 34.**
- **Expected stops (2):**
  - Behind the bar, the barkeep stands in the 0.9 m aisle at his post, and a man can't pass him without a shove.
  - The cellar: in the valley it isn't dug (#695, open with Sean). In the lab, `test_stairs_walk` walks it down and up.
- **Doors that open toward you (3).** The bridge's `walk` opens a shut door on contact, and its leaf then swings into the walker. The walker opens them with E from a step back, as a player does. These are the side street's door, the stair hall's back door and the dance hall's back door. All three walk alone.
- **Flaky in the full run (2).** The store's back door and the dance hall's back door each stopped once in the full run. Walked alone, 3 times each, both pass every time. The cause is not pinned down.
- **The rooms' doors now swing into the rooms.** On this wall "outward" means into the rooms. With the default, the leaves swung into the 1.83 m hall and caught a man going in.
- **Rehearsals:** `rehearse_a2.py` writes `rehearse_a2.txt`:
  - The stage's middle is seen from at least 66% of the bar room's standing places. A plan has no heights, so the bar and the chairs count as blocking. On #1880's plan, the stage upstairs was seen from 17%.
  - The stage is seen from every place along the gallery's rail.
  - The open stair's foot is seen from 50% of the bar room.
  - The acts' way in, from the yard to the stage, is clear.
  - Carrying Earl out clears at 1.0 m.
  - Every upstairs route is clear.
- **Still open (README 4):** the back yard rises from 0.15 m at the wall to 1.5 m 5.5 m out. Both back steps come down into that cut. Walked straight, they work.

### The blind walk of A2 (`docs/walks/saloon_b/ai_walk_a2.md`, 12 problems)

A fresh agent played it headless, unbriefed, with one goto. What became of each problem:

- **Fixed in this build:**
  - **2. The landing door.** It boxed in a man coming up the outside stair. It now opens into the hall.
  - **7. "E: sit down" at the change room's door.** The dressing table and chair are now 3 m from the door, at z 17.9.
- **Not found, though they are there:**
  - **3. "No front steps".** The stage's three steps come down at the bar's end (x 3-4). The walker went down them.
- **As before A2, and the walker had found them too:**
  - **4. The barkeep in the aisle.**
  - **1 and 12. The yard's cut along the back wall.** README 4: the valley's ground, open.
  - **11. The store's back door across its stoop.**
- **Gameplay's door and hit systems** (to raise with that lane, after the slice):
  - **5 and 6. Leaves that stand across a doorway after E.**
  - **8. The corner doors that won't shut.**
  - **10. "Hitbox" and "Body" hits in empty air.**
- **9. The stair hall's posts:** passable at the second try.

Pictures in the valley (software render, 14:00): `a2_sheet.jpg`.
