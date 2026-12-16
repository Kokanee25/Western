# Playtest: No Justice, the arrest walk (2026-12-16)

Blind playtest. I read only `tools/playtest.md` and the earlier report (for its format), not the code or the docs.

## How it was run

- Headless, dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive`. No pictures: `read screen`, `read people`,
  `read player`, `read look`, `events`. Where something showed only in `events`, I say so.
- Two games, one at a time, each stopped with `bridge.py stop`.
- Moved with `walk`, `look`, `turn`, `key W`/`key S`, `hold aim`/`shoot`, `press cock`, `kick`, `key E`, `key G`. No `goto`, `set`, `spawn`.

## What I did

**Game 1 (0-186 s): both thighs, then I killed him**
- 33 s: from the brow (43 m), aimed rifle at Kett's thigh: hit **Amos's** thigh (Kett behind him). Kett ran for the shack.
- 45-68 s: fought from the brow. Two of my balls hit men the instant they gave up (Boyd 67 s, Dutch 68 s). 70 s: "It's quiet out here. The red shirt's barred in the shack."
- 116-126 s: at the shack's west wall, 7 m from Kett: two rifle balls through the boards; the second went through **both thighs** and he went down.
- 134 s: one more (revolver) ball I didn't need: pelvis and shin. 157-165 s: four kicks at the door.
- 161.7 s: **"It's over. The red shirt's dead."** (bled out 35 s after the pelvis ball, mid-kick). 174.7 s: "You ride back to Salt Creek with Joe. 19 minutes." 184.9 s: the end card.

**Game 2 (0-406 s): the arrest**
- 23-95 s: fought from the brow (rifle ran dry at 70 s; reloaded). Kett ran into the shack at 24 s, unhurt.
- 140 s: one rifle ball through the west wall: Kett's **pelvis and right thigh**; he went down. (Not both thighs.)
- 161-166 s: five kicks; "The door gives." 173.4 s: Kett: "I'm done! I ain't heeled! You're law, ain't you? Then take me in!"
- 203 s: G: "Kett's bound. He follows you; G again and he waits." and "Kett's bound. Joe's coming."
- 206 s: **"E: take him up"** (1.5 m off). Still up from both his sides (218 s, 222 s). 228 s: E: on my shoulder, "E: put him down".
- 230-288 s: **stuck in the store room** at the back of the shack with him on my shoulder (below). Put him down, got out, took him up again at 334 s.
- 335-346 s: carried him through the front door and out: 11 s, no snag. 357 s: at the horses, the ride's card. 365 s: in town, not carrying him.
- 388 s: at the jail's door: "You lock Kett in a cell." / "It's over. Kett's in a cell." 400 s: the end card.

## The checks

1. **Both thighs:** game 1 yes (one ball, through the west wall, `thigh_l` + `thigh_r`); game 2 one ball gave pelvis + right thigh. Both times he went down.
   In game 1 my extra ball (pelvis, shin) killed him in 35 s, so the arrest was game 2.
2. **Door, gives up, bind:** yes. "F: kick the door" only facing the door dead on. G: **"Kett's bound. He follows you; G again and he waits."**,
   said of a man lying with a ball through his pelvis and thigh.
3. **"E: take him up" standing over him:** **yes.** It showed 3 s after binding, 1.5 m off at his feet, and again at his east and west sides.
   A tap of E took him up ("E: put him down" shown). Later, coming back to him from 1.9 m: "E: take him up" and **"E: sit down" at once**
   (312 s, 315 s), and both went when I looked down at him; at 1 m it came back and E worked. Once "E: take him up" and "E: put him down" were up together (333.8 s).
4. **Carry out the door:** **failed first, then yes.** I took him up at his west side, in what `read look` calls the shack's *store*
   (a back room behind a board wall with its own door). With him on my shoulder `walk` went 0.1-0.2 m and `key W` 0 m in every direction
   for ~50 s (230-280 s): a door to my east, wall north, siding west. No prompt or message. Joe stood 5 m off by the front door, not in my way.
   E put him down (no message); he landed on the far side of the board wall. Even unladen I moved only by backing (`key S`).
   From the main room I took him up again; out of the front door in **11 s**, no snag (Joe had moved aside).
5. **At the horses:** carrying him. Walking east, before the card: **"Not with a man over your shoulder."** (356.6 s, 3 s up), unasked; I didn't
   try to mount anything. 0.6 s later the card. I didn't test leaving him behind.
6. **The ride's card:** "You ride back to Salt Creek, Kett tied on his horse between you and Joe. 19 minutes." (357.2 s, 8 s up). Nothing else on screen
   while it was up. After it: "Walk him to the jail's door." (365 s). **Not carrying him** in town (`read player`: let go, "ride"); Kett stood
   1.8 m behind me. Kett's "Jail's across the street, Deputy, in case you've lost it." (366.7 s) and "They'll not keep me, Deputy..." (369.2 s)
   were **only in `events`**, never on the screen; Joe's "I can gag him." (376 s) was on screen.
7. **The jail:** walked 5 m to the door: "You lock Kett in a cell." / "It's over. Kett's in a cell." (387.7 s), then Joe: "He's yours now. I'm going
   home to my people.", then **"No Justice is over. Kett's in a cell; the town will hear who brought him in."** (399.9 s). He was locked
   up as I reached the door, though he stood 1.8 m behind me and never walked in. Kett's "Couple of days, Deputy. That's all this is." only in `events`.

## What broke

1. **Trapped in the shack's store room with Kett on my shoulder** (~50 s): no step in any direction, no message why. Put down, he went through the wall.
2. **"E: take him up" came and went:** two prompts at once ("E: take him up" + "E: sit down"; "E: take him up" + "E: put him down"); looking down at him from 1.9 m cleared it and E did nothing.
3. **"Not with a man over your shoulder."** at the horses when I hadn't asked to do anything, just before the card.
4. In town, Kett's spoken lines were in `events` only, not on screen (Joe's were).

## What was flat or confusing

- "He follows you" for a man shot through the pelvis and thigh. "Walk Kett down to their horses ... (12 m)" while he's on my shoulder.
- Before Kett was found, "E: take him up" showed while I walked past the downed gang (100.5 s game 1, 123 s game 2), 4 s each.
- The lock-up happened at the door with no walk in: Kett behind me, the cell already shut.
- Again my ball hit men the instant they gave up (Boyd, Dutch, game 1). `press cock` on a loaded rifle throws a live round out; it ran dry mid-fight.
- 35 s from a pelvis ball to dead (game 1) with no warning on screen; the end came between two door kicks.

## Top three to fix

1. **Carrying Kett out of the store room:** with him on your shoulder you can't move at all and nothing says why.
2. **One prompt at a time over a bound man:** "E: take him up" shouldn't share the screen with "E: sit down"/"E: put him down", or vanish when you look down at him.
3. **Say what's true:** no "He follows you" for a man who can't walk, no "Not with a man over your shoulder." unasked, and Kett's lines on screen in town.
