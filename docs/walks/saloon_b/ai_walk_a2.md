# Saloon B: a blind walk (a2)

## How I walked it

Over the dev bridge only: `walk`, `look` + `read look` (I fired look-rays in a circle to learn walls, doors and props by name), `key E`, `press`/`hold move_forward`, `press jump`, `read player/people/screen`. One `goto` (the start, 8.5 1.15 -9.0); everything else was walked, including the outside stair and the balcony. Clock 14:00. No picture, so "what is where" is from ray hits and member names. When `walk` refused but holding forward in a straight line worked, I say so: that is the walk tool's routing, not the building.

## What is where

Ground floor at y 1.11, upper at y 5.07. Building x 7.7..20.4, z -10.2..-32.

- **Corner door** (x 8..9.5, z -10..-12.5, chamfered corner, iron column): two glazed leaves that stand open inwards. No other street door on Main Street (front is windows).
- **Main room** x 7.7..20.4, z -10.2..-23.4: card tables, chairs, box stove (12.9,-14.3), posts.
- **Bar**: counter x ~18, z -14..-20.4; back bar on the east wall (x 19.8); duckboard behind it (y 1.17). The way in from the room is the open south end (z -12.5..-14).
- **Stage**: x ~13.3..18, z -20.9..-23.4, top y 1.87 (0.76 m up). Piano and fiddler's stool on it; proscenium posts at 13.3 and 18. No front steps.
- **Main stair**: along the west wall, x 8.2..10, from the floor at z -16.5 up northwards to the landing at z -22.5. Open underneath.
- **Back wall of main room** (z -23.4) has three doorways: hall door (x ~9.5), the stage door (x 13.3..14.2, a short ramp down from the stage to the dressing room), and a door behind the bar (x 18.5..19.6) to the storeroom.
- **Hall** x 7.7..10.5, z -23.5..-32: side door to the west street (7.7,-24.4); back stair (x 7.7..8.9, ground at z -31 up southwards to the upper corridor at z -25.3); back door (9.7,-32) onto a stoop with steps down south.
- **Dressing room** x 10.5..14.2, z -23.6..-29: costume pegs, screen, mirror, a chair; door west to the hall (10.5,-24.7), door north to the kitchen.
- **Kitchen** x 10.5..14.2, z -29..-32: cookstove (13.2,-31.1); opening west to the hall (z -30.6), opening east to the storeroom.
- **Storeroom** x 14.3..20.4, z -23.5..-32: kegs, crates, water barrel; unlined (bare studs, siding seen from inside); back door (x 16.7..17.7, z -32) onto a stoop, steps down south.
- **Outside stair** on the east wall: foot near (21.4,-32), up southwards to a landing (21.2,-24) and a door into the upper corridor (20.4,-24.3).
- **Upper corridor** z -23.5..-25.2, x 7.7..20.4. North side: owner's room (x 8.9..11.6: desk, washstand), room 4 (11.8..14.6, bed), room 5 (14.7..17.4, bed), room 6 (17.6..20.3, bed); the "sleep till morning" prompt shows there. South side: two doors into the dance hall (x ~13.3..14.2 and ~18.4..19).
- **Dance hall** x 13.2..20.4, z -10.2..-23.4, empty floor; its west side is a railing over the open well of the main room. Front door (14.0,-10.2) to the balcony.
- **Gallery**: a narrow railed walk along the west wall (x 7.7..8.8, z -15.6..-22.3) over the main stair, joining the landing.
- **Card room / office** x 7.7..13, z -10.2..-15.6: card table; doors to the gallery (8.7,-15.6) and to the balcony (8.8,-10.1).
- **Balcony**: front (z -8..-10, x 5..20) wrapping the corner and down the west side (x 5..7.7) to a rail at z -23.4. No stair down from it.
- **Back yard** (z -32..-44): bare ground; a dip about 1 m deep along the back and east walls (ground y 0.15 by the wall, rising to 1.2 by z -36). Nothing in it: no privy, woodpile, fence or pump.

## Problems

1. **Outside stair foot hangs in the air.** (21.4, 0.15, -32.1) Walking south onto the east outside stair from the yard, I stopped dead at the first step. The ground there is in the dip (y 0.15) and the stair's ramp starts about 0.8 m up. I got on only with a jump. Walking down it is fine.
2. **Upper east door pins you on its landing.** (landing 21.2, 5.07, -24) The door at (20.4,-24.3) opens outwards onto a landing barely wider than the door. Opened from the landing, the leaf swung into me and boxed me into the landing's south corner: I couldn't go in or back down the stair until I shut it. On four tries from the landing I never got through. Once it had been opened from inside, I could walk in and out.
3. **Stage has no front steps.** (stage front z -20.9, x 13.3..18) It is 0.76 m up. From the room you need a jump; walking into it from anywhere along the front stops you. Performers come up from the dressing room by the ramp through the back-wall doorway (13.75,-23.4), which works.
4. **Barkeep fills the only way behind the bar.** (19.15, 1.16, -15.25) The gap between the counter and the back bar is about 1.1 m and he stands in it, so from the room you can't get past him. I got behind the bar only round the back: storeroom, then the door at (19,-23.5).
5. **Balcony door to the card room blocks itself.** (8.8, 5.07, -10.1) It opens outwards onto the balcony. After E, the leaf stood across half the opening and I was stuck in it for about 2 s of pushing. Coming at it from the side (8.6,-9.2), I got in.
6. **Dance-hall front door shoves you aside.** (14.0, 5.07, -10.2) It opens inwards and pushed me from (14.2,-11.2) to (15.0,-10.75), on the wrong side of the leaf. I had to walk round it.
7. **Door prompts flicker or fight.** At the dressing-room door (10.5,-24.7) the prompt at the jamb was "E: sit down" (the mirror chair) and not the door. At the outside east door, "open" and "shut" changed with no visible change, and E sometimes did nothing at 0.3..1 m.
8. **The corner door can't be shut.** (8.1,-12.5 and 9.3,-10.9) Its two leaves stand open inwards. Looking at either from 1.2 m gave no prompt, and E did nothing. That may be intended, but the town's other doors all shut.
9. **Tight spots in the hall.** (9.0, 1.11, -25.2 and 9.0,-30.4) Posts stand in the middle of the 1.5 m hall beside the back stair. Walking from the hall door (9.3,-23.9) toward the back door, I got caught (the walk took 27 tries and gave up). It was passable on the next try.
10. **Invisible "Hitbox" over the stairwell.** (10.4, 5.86, -19.4) My crosshair read "Hitbox" in mid-air above the main stair, with nobody near (everyone was downstairs or outside). It would likely stop a bullet. Unnamed "Body" hits also turned up behind the bar (19.8,-20.6), in room 6 (19.9,-27.5) and in the owner's room (11.3,-27.5).
11. **Storeroom back door can lie across its stoop.** (17.2..19.5, 1.11, -32.6) Opened outwards, the leaf ended up across the stoop and the top of its steps. Once I was stuck beside it (17.7,-33.3) until it moved.
12. **Back yard is empty, with a trench.** Behind and east of the building the ground drops about 1 m right along the walls, then rises again. The stoops and stairs reach down into it, but it looks like a hole, and the yard has nothing a saloon yard would have.
