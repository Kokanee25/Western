# Playtest: No Justice, Kett's faults (2026-12-15, night)

Blind playtest. I read only `tools/playtest.md` and the earlier report (for its format), not the code or the docs.

## How it was run

- Headless, dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive`. No pictures: `read screen`, `read people`,
  `events`, `read look`, `read player`. Where something showed only in `events`, I say so.
- Three games, one at a time, each stopped with `bridge.py stop`. Game 3 included a retry (shot down, Enter).
- Moved with `walk`, `look`, `hold aim`/`shoot`, `kick`, `key E`, `key G`, `key W`, `hold interact`, `tend`. No `goto`, `set`, `spawn`.

## What I did

**Game 1 (0-338 s): arrest, Kett barely hurt**
- 33 s: from the brow (55 m) one aimed rifle ball at Kett's thigh: it hit his **hand and pelvis**. He ran to the shack.
- 48-62 s: fought from the brow. 69.5 s: **"It's quiet out here. The red shirt's barred in the shack."** on screen, then where the door is.
- 110-125 s: at the shack's back wall, 1.7 m from Kett, facing a board: `key E`, `hold interact` 3 s: nothing happened, no prompt.
- 162-171 s: kicked twice at the wall by mistake ("That's the wall. The door's to your right/left."); 175-186 s: the door, five kicks, "The door gives."
- 192 s: Kett gave up. 218 s: G: "Kett's bound. He follows you". 246 s: "Walk Kett down to their horses ... (11 m)".
- 256-283 s: **stuck in the doorway** for ~30 s (walked 0 m, Joe standing in it; out only by lining up on the door's middle).
- 315 s: at the picket line, "Kett's still back there. Wait here till he comes up." 322 s: **the ride's card**.

**Game 2 (0-318 s): the thigh shot, tending, carrying**
- 39 s: at 32 m, thigh shot at Kett: hit Amos's thigh (Kett ran behind him). Fought; Pete, Dutch, Lew dead or down.
- 67 s: **one ball through the shack wall: Kett's thigh_l and thigh_r**; he went down. 75 s: "It's quiet out here..." on screen.
- 112-124 s: at the back wall, crouched, 1.8 m from him: `key E`, `hold interact` 3 s: nothing, no prompt. Screen only said the door's round the front.
- 140-145 s: door kicked in (four kicks). 147 s: Kett gave up. 158 s: bound him with G.
- 163-172 s: knelt, held E on his thigh: **"Pressing on his wound..." (164 s), then "Bound up. He'll last to town." (169 s)**.
- 186-198 s: walked to the picket line; Kett stayed in the shack (both thighs shot). Screen: "Kett's still back there. Wait here till he comes up."
- 214-270 s: went back. "E: take him up" showed only from two spots (once from the doorway 4 m off); standing over him it said "E: sit down" or nothing.
- 272 s: E: took him up. 297 s: at the horses, **the ride's card**. In town I was still carrying him ("Walk him to the jail's door").

**Game 3 (0-313 s): Kett killed, shot down, retry, the outside ending**
- 45-59 s: shot Kett through the wall (thigh, pelvis, chest). 50 s: I was hit (ribs, upper arm).
- 73.5 s: **"The red shirt's dead. He bled out."** on screen (6 s). The fight went on.
- 113 s: broken upper arm, couldn't hold a gun. Walked in. 174.7 s: shot down. The doctor's screen (below). Enter: retry.
- Retry: 229 s Kett hit (arm, chest), ran into the shack. Fought. 255.8 s: **"The red shirt's dead. He bled out."**
- 277.9 s: **"It's quiet. The red shirt's dead." / "It's over. The red shirt's dead."**, Joe: "That was mine to take."
- 288.5 s: "You ride back to Salt Creek, Joe behind you." 298.7 s: **"No Justice is over. The red shirt's dead by your hand; the town will hear of it."**

## The checks

1. **Thigh, one ball:** reached in game 2 (one ball, through the wall, both thighs). From the brow at 55 m and 32 m, aimed balls hit the
   hand/pelvis or another man.
2. **The fight's end:** said on screen every time: "It's quiet out here. The red shirt's barred in the shack." (69.5 s, 75 s), and
   "It's quiet. The red shirt's dead." with Pete still fleeing armed at 135 m.
3. **E through the wall:** **no.** Twice, 1.7-1.8 m from Kett behind the back wall: no prompt, E and held E did nothing. (The bridge's
   `tend kett` still answered "tended kett" through the wall, 1.52 → 1.49 ml/s; nothing on screen.)
4. **Door, bind, horses:** yes in games 1 and 2.
5. **Tending Kett:** game 2, kneeling inside: "Pressing on his wound...", then "Bound up. He'll last to town." Game 1 (a slow 0.43 ml/s
   hand/pelvis bleed): `tend kett` 5 s showed nothing on screen.
6. **The ride's card:** "You ride back to Salt Creek, Kett tied on his horse between you and Joe. 19 minutes." (games 1 and 2, 8 s up).
- **Kett's death:** said both times ("The red shirt's dead. He bled out."); the outside ending came once the fight was quiet.
- **Joe down and bound:** not reached; Joe only took a shin ball (game 3, "Hit. I am all right.").
- **The doctor (game 3, 178.7 s, all up ~4 s):** "You come round at the doctor's, bandaged, 6 hours on. It's 17:54." / "Dutch shot you down." /
  "A ball holed your lung. The doctor's sealed it; every breath tells you where." / "Your arm's in a sling, everything aches." /
  **"The doctor says you'll be right in a day."** Then at once **"You can't hold the gun: a broken upper arm."**, then "What put you down:
  Dutch's ball. Hit in the chest. A lung's holed." The sling agrees with the arm; "right in a day" for a holed lung and broken arm doesn't.

## What broke

1. **"E: take him up" is hard to find on a man shot through both legs.** Standing over him it said "E: sit down" or nothing; it showed
   once from the doorway, 4 m off. The screen told me to "Wait here till he comes up" though he couldn't walk.
2. **Stuck in the shack's doorway** ~30 s with Kett bound and Joe in the door (game 1): `walk` moved 0 m until I lined up dead centre.
3. **The doctor says "right in a day"** with a holed lung and a broken arm, then "You can't hold the gun" straight after.
4. After the ride (game 2) I was still carrying Kett in town over 2 km.
5. Two `walk`s at the horses said "Not with a man over your shoulder." over the ride card.

## What was flat or confusing

- Kicking the wall beside the door twice: "F: kick the door" shows only dead centre; at 0.5 m off it's "That's the wall".
- "Work the lever." on every rifle shot; `press cock` threw a live round out each time (tube 13 → 12 → 11).
- Twice my next ball hit a man the same instant he gave up (Lew 63 s game 2, Amos 272 s game 3); Joe: "His hands were up, Harlan."
  in town after the ride (only `events` showed it was about Amos).
- Only in `events`: Pete "Hhhk— hhk—" while fleeing 100+ m off; deaths at the hideout (Boyd, Amos) logged while I was in town.
- Joe: "Harlan. Not at me." when I turned with a rifle in the shack.

## Top three to fix

1. **Make "E: take him up" show standing over a downed, bound Kett**, and don't say "wait till he comes up" when he can't walk.
2. **The doorway:** a bound man and Joe shouldn't trap you in the shack's door.
3. **The doctor's word should match what's left** (a holed lung and a broken arm aren't "right in a day").

## After the playtest (the session, not the player)

- Fixed in the same PR (#1980): the doctor now says what waits on the bones knitting ("you'll hold a gun in that hand
  again in 12 hours, and be right in a day"; the legs the same for a cut cord). The rest (1, 2, 4, 5 and the door's hint)
  go to the next issue.
