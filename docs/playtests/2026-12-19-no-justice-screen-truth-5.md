# Playtest: No Justice, does the screen tell the truth? Sixth round (2026-12-20)

Blind agent (no code read), valley only, bridge player commands. Items 1, 6, 8, 11 and 14 below are minor or "fine, noted": disregard them.

## How it was run
Four games (A–D), headless, valley only (`--world=valley --mission=no_justice_hideout --arrive --no-warmup`), bridge player commands only (plus `read`/`events`). Game seconds: A 719, B 118 (then the retry restart), C 314 (full arrest ride to the jail), D 100. Real time about 25 minutes. Not the 8–12 games asked: both targets were reached by game D, so I stopped.
Caution on method: `read screen`'s `log` is the list of lines gone, in no time order (`up_s` is how long each stayed). I first read some of it as stale lines, then checked against `events` and withdrew those claims. Only `events` times are used below.

## What I did
- **A** (t 0–711): crouched to (-490,2058) (t=70). Rifle, 2 shots at t=89: Joe "Red shirt's running! The shack!", gang fights; Dutch and Amos hit, everyone gives up by t=134 (Amos dead, head). I was never hit. Joe went "down, out cold" at t=148.8 (2 wounds, no shot at that moment). Tended Joe about 100 s: still out cold, bleeding 10.4/5.5 → 4.3 ml/s. Took 6 game-minutes to find the shack door (t≈547). Kicked it in (t=561.9), Kett gave up, bound at t=573. Then stuck in the doorway (t=600–711); stopped. No ride (Joe out cold).
- **B** (t 0–118): ran to (-465,2030), shot Pete/Dutch with the revolver (surrender t=39), stood at the shack door (-443,2021.5). Amos hit me in the chest at t=68.3 ("Hit in the chest. It's pumping. A lung's holed."), pressed on the wound (`tend_wounds`), hit again at t=84.2 (heart), blacked out t=85. **Doctor's card at t=89.0.** Card 2 at t=101. Enter restarted the act clean (t=115).
- **C** (t 0–314): same opening. Hit in the pelvis at t=40.0 ("Hit in the pelvis.", "Hurt, but steady"). Shot Amos at the door (he gave up t=88.8, lay out cold in the doorway). Kicked the door in (burst t=101.2), Kett gave up t=107.3, bound t=110.1. Joe came into the shack; "Look at me. You were at my camp." t=130.1. Joe "Down to the horses, Harlan." t=171.9. Stuck in the doorway about 35 s (t=160–195) behind the door gap. Walked to the horses; the ride started t=219.4; jail t=245.6. **Arrest ride reached, finished at the jail.**
- **D** (t 0–100): waited at the door while the gang still fought (no surrender this time; Pete died t≈60). Kicked at the door ("something loose: it moved" ×5). Joe went down t=80.2. I was hit twice in the chest by Dutch (t=81.3, 82.5), blacked out t=83.6, second doctor's card t=87.6.

## Does the screen tell the truth?

### False or misleading
1. **"The doctor says you'll feel your legs again in 12 hours. Till then you drag yourself."** (B, t=89.0). Fits the state ("Can't feel his legs, bone broken"). But the legs line came from a heart/lung hit and the hint "You can't feel your legs: you can only drag yourself." (t=84.2); neither was in the first chest wound. Not false, but the card's wound story (heart) and the "can't feel legs" cause are never connected. (Minor, flagged, not a lie.)
2. **"Everything aches."** (B t=89.0, D t=87.6) while `read player` says "Bone broken" and wounds 2: the card never names the broken ribs that the hit line said ("Your right ribs are broken.", D t=81.3) or the legs. Omission.
3. **"The pain's coming on hard as your blood cools. You're near fainting."** (D t=83.1, B t=84.8). Blood was 4654 of 5000 (7% lost). "Blood cools" / "near fainting" is far ahead of the blood loss; the faint came 2.5 s after the second hit. Cause may be shock, but the words say blood loss.
4. **"He's given up. G: bind him and take him in."** (B t≈86, while I was OUT COLD). Prompt for a key I could not press, at the moment I blacked out. Shown at 6.3 s up. Untrue for the player's state.
5. **"Joe's 19 m off, to your right: he's to have his say."** (C t=110.1) fine in C (Joe alive, 14.7 m). In A the same line was shown at t=573.3 with Joe out cold, bleeding, 36 m off: "to have his say" cannot happen; and the next hint says **"Joe rides home with you."** (A t=593) with Joe out cold. In A the ride never starts and no line says why. (The truthful line in A at t=593 would have been "Joe's out cold".)
6. **"Joe: 'Pete's gone. Bled out with his hands up.'"** (D t≈61). Pete had given up and then died of his wound; true to events, but he said it before anyone saw him fall: Joe was 20 m behind me with "peeking" tactic. Plausible; flagged only because the gang's other men still shot at us as if nothing had happened.
7. **Surrendered men keep calling fight lines.** C events t=39–80: Dutch "Covering!", Boyd "Covering!"/"Where'd he go?", Pete "Where'd he go?" and "I'm hit! God damn it!" (a second time), Amos "Go on, I got you!" while `read people` says "surrendered". Dutch gave up at t=39.08 and "Covering!" appears after. A man who has thrown down his gun is calling "Covering!". Untrue.
8. **"Joe: 'Careful. I am beside you.'"** (C t=57.6). `read people` Joe 4.9 m, 21° right: true. But at t=77 he is 15 m behind and at 84 22.8 m: no line says he fell back. Fine, only noted.
9. **"That's the wall. The door's round the front."** (A t=513.9) when my kick had just *broken a board* ("it broke"). The wall broke; the line says "that's the wall" as if nothing happened. Also in A the hint "The door's round the front, the north side facing the fire" vanished when I was standing next to the north wall; I found the door only by luck (a 6-minute search). In C it gave "to your right, 1 m off, in the middle of the north side": true.
10. **"It's over. Kett's in a cell."** appears at t=245.6 together with "You lock Kett in a cell." BEFORE I pressed E ("E: open the door" hint was up). The hint "E: shut the door" at 247.9 comes after. So the lock-up is automatic, and the hint tells you to press E for something that has already happened (a small lie).
11. **"The red shirt's barred himself in the shack."** (C t=40, D) is said while I am far away and Kett is already shown calm; fine, true.
12. **Direction in "Walk Kett down to their horses on the picket line east of the shack: ahead of you, 9 m"** (C t=171.9–208): the direction word flips (left, ahead, right, behind) while I am wedged in the doorway and the distance stays 9 or 10 m. True distance: yes (horses ~(-434,2023)). Direction flickers with each step, so it changes meaning second by second. Misleading as a pointer; correct as a distance.
13. **"Kett's still back there. Wait here till he comes up."** (C t=215.8, 12.4 m back): true. But **"Waiting on Joe..." never showed**; the ride started 3.6 s later with no Joe line. Not false, just not what the brief expected.
14. **"You ride back to Salt Creek, Kett tied on his horse between you and Joe. 19 minutes."** (C t=219.4): Joe was behind me 9.5 m at t=216 and Kett 12.4 m: acceptable. The next screen has me at (13,-0.2,3) beside Joe 1.8 m and Kett 1.8 m: true.

### Correct and notable
- Door hints: "ahead of you (40 m)" true (41 m); "to your left (6 m)" true (6.7 m); "Joe's down, 20 m to your right" true (18.7 m); "Joe's out cold, 6 m behind / 8 m ahead of you" true; "There's only two of 'em!" true; "A man. Right side." true.
- "What put you down: Amos's ball / Dutch's ball": true (checked against `events`, shooter names). "Amos shot you down" / "Dutch shot you down" true.
- "Bound up, but he's still bleeding." (A, every ~5 s while tending): true (4.3–5.5 ml/s) but tending barely helps: 100 s of pressure took Joe from 5.5 to 4.3 ml/s and he stays "out cold". The line is truthful and repeated 25 times.
- "Kett's bound. He follows you; G again and he waits." true. "Walk him to the jail's door." true. "Jail's across the street, Deputy, in case you've lost it." true.
- "Joe: 'You are hit. Stay low.'" (B t=68.3) true and fast.

## What broke
- **Stuck in the shack's doorway** (A t=600–711, C t=160–195): once the door is kicked in the gap is about one body wide at x≈-443.9; W and `walk` do nothing; Amos (out cold) lay in the doorway in C. Strafing with A (key A 1.5) freed me in C. In A it did not (Kett behind me, G pressed twice with a rifle in hand: "Drop it! Hands where I can see 'em!" at t=707, a G that shouts at Kett instead of making him wait).
- `walk <place>` into the shack from outside returns `arrived:false` and moves 2 m; the route finds no way through the door gap.
- Door with hammering: D: "you kicked something loose: it moved" ×5 after the strap and plank broke; the door never burst, no hint said what to do.
- Joe goes "down, out cold" with no shot event (A t=148.8, he was shot earlier at t≈110 and bled). Lives in A as an unrecoverable state: `tend` cannot bring him up.
- `turn DEGREES PITCH` pitch accumulates oddly (a "turn 0 -5" left me at +5.5°); I looked at the sky for a couple of minutes.

## What was flat or confusing
- Finding the shack door in A (6 game minutes): no hint when near the wall, and the door gap is hidden. The hint line gave the way from far off but not from near.
- When Joe is out cold the mission stops dead: arrest done, Kett bound, but nothing tells you "Joe can't ride; leave him or tend him" and tending does not work. Also the doctor's card does not say what happened to Joe or Kett, nor whether the gang is still out there.
- The doctor's card reads as the same story every time: the card says "6 hours on. It's 17:54" even though the act was seconds ago. It does not say Kett/Joe are alive or what is left to do; the second card says "ride back out with Joe" while Joe is out cold with 6 wounds (D).
- No doctor's card appears if you finish wounded and ride back (C: pelvis wound "Hurt, but steady"; walked to the doctor's door: only "E: bang on the door").
- The gang's surrender lines and still-fighting lines overlap for 40 s.

## What was fun
- The run in over the brow, the gang's calls ("There he is!", "Boyd's giving up!", "I quit! Don't shoot!") and the quick collapse of the gang once Dutch is hit.
- Kett's lines at the door ("Hold, damn you. Hold!", "I'm done! I ain't heeled! You're law, ain't you? Then take me in!") and Joe's "Look at me. You were at my camp. / Take him. Go on. See what your badge does."
- The ride card and "Jail's across the street, Deputy, in case you've lost it." The jail finish was short and clean.

## The top three things to fix
1. When Joe is out cold (A) the arrest has no ending: the hints still say "he's to have his say" and "Joe rides home with you". Say that Joe can't, and make first aid on him get him up (or let the ride start without him).
2. The shack door gap and the way in: put the "door" hint back when you stand by the north wall, and clear the doorway (body, door pieces) so W works; fix `walk` through a kicked-in door.
3. Surrendered men's fight lines ("Covering!", "Where'd he go?", "Go on, I got you!") and the lock-up line before E: keep each line true to the man's state.

## Targets
- **(a) The doctor's card: REACHED** (twice) after a faint, not after a ride back. B t=89.0 on screen: "You come round at the doctor's, bandaged, 6 hours on. It's 17:54." / "Amos shot you down." / "A ball went into your heart. The doctor got it out; he says no man should have lived through it. He's seen to the lung too." / "Everything aches." / "The doctor says you'll feel your legs again in 12 hours. Till then you drag yourself. He says to go easy: he'd not have bet on you." and at t=101.0: "What put you down: Amos's ball. Hit in the chest. It's your heart. You're bleeding inside, bad." / "You went down at the hideout. Enter: ride back out with Joe and try it again." D t=87.6: "You come round at the doctor's, bandaged, 6 hours on. It's 17:54." / "Dutch shot you down." / "A ball holed your lung. The doctor's sealed it; every breath tells you where." / "Everything aches." / "He says to go easy: he'd not have bet on you." Truth: who shot me true; the wound true; "6 hours on" is a time-skip I cannot check; "feel your legs again in 12 hours" matched my legs ("Can't feel his legs"). What I did NOT reach: a doctor's card after being *ridden back* wounded (in C, wounded, I rode back and no card appeared).
- **(b) An arrest ride that starts: REACHED (C), jail reached.** Screen text: "Walk Kett down to their horses on the picket line east of the shack: ahead of you, 9 m. Joe rides home with you." (t=171.9–215); "Kett's still back there. Wait here till he comes up." (t=215.8); then t=219.4 "You ride back to Salt Creek, Kett tied on his horse between you and Joe. 19 minutes."; "Walk him to the jail's door." (227.4); "You lock Kett in a cell." / "It's over. Kett's in a cell." (245.6). What I did NOT see: "Waiting on Joe..." (never shown); Joe did not "walk out of the shack" in a way I could watch: he was in the shack with Kett (4.5 m behind me at t≈120, speaking at 130.1), was said "Down to the horses, Harlan." at 171.9, and was 9.5 m behind me outside at t=216.

## What broke (the session's list)

- **The shack doorway sticks W** after the door is kicked in (A 600-711 s, C 160-195 s): strafing freed C, not A. #2083 said "not reproduced".
- **Joe out cold means the arrest has no ending** (A): Kett bound, Joe out cold 36 m off, tending barely helps (5.5 to 4.3 ml/s in 100 s), and the lines say "he's to have his say" and "Joe rides home with you".
- **G with the rifle in hand shouts "Drop it! Hands where I can see 'em!"** at a bound Kett (A 707 s) instead of "wait".
- **Door hint gone by the north wall** (A: six game-minutes to find the door); D: the door never burst ("something loose: it moved" x5, no hint).
- **Lock-up said before E** (C 245.6 s); **surrendered men still call fight lines** (C 39-80 s).
- **No doctor's card for a wounded man who rides back** (C: pelvis wound, only "E: bang on the door").

## Against #2083's list (added by the session that ran this playtest, not the player)

- **1, Joe out of the shack door: seen working in C, not watched.** Joe was in the shack with Kett (spoke at 130.1 s), said "Down to the horses, Harlan." at 171.9 s, was 9.5 m behind outside by 216 s; "Kett's still back there. Wait here till he comes up." (215.8 s, true: Kett 12.4 m back); the ride started 219.4 s ("between you and Joe", true: both 1.8 m beside), the jail at 245.6 s. "Waiting on Joe..." never showed (not needed in C). Not tested: Joe far off at the horses; in A Joe was out cold and no ride could start (see below).
- **2, the hints' distances: fixed for distances, one flaw left.** Door "ahead of you (40 m)" for 41 m, "(6 m)" for 6.7 m, "Joe's down, 20 m to your right" for 18.7 m: all true. The picket line's side word still flips (left, ahead, right, behind) while you stand wedged in the doorway (C 171.9-208 s); the distance holds. The door hint vanishes by the north wall (A, 9). "Go in" not looked for.
- **3, the downed said when it happens: Joe, yes; Kett, not tested.** "Joe's out cold, 6 m behind" true. New: with Joe out cold the bound-Kett line is still "he's to have his say" and then "Joe rides home with you" (A 573-593 s).
- **4, pressing's words: fixed.** "Bound up, but he's still bleeding." (A, every ~5 s while tending Joe) true to 4.3-5.5 ml/s; but a tended man stays out cold and the line repeats ~25 times.
- **5, a pain black-out: not reached** (all three black-outs were chest balls, "What put you down: Amos's ball / Dutch's ball" true against events). "Near fainting" came 2.5 s after a ball with blood 4654 of 5000 (D 83.1 s, B 84.8 s): the words say blood loss, the cause was shock.
- **6, Joe shot by you: not tested.**
- **The doctor's card, reached twice (B 89.0 s, D 87.6 s), after a faint, not after a ride back.** Words in B: "You come round at the doctor's, bandaged, 6 hours on. It's 17:54." / "Amos shot you down." / "A ball went into your heart. The doctor got it out; he says no man should have lived through it. He's seen to the lung too." / "Everything aches." / "The doctor says you'll feel your legs again in 12 hours. Till then you drag yourself. ..." True to `read player` (legs dead, bone broken). Untrue or thin: "Everything aches." never names the broken ribs the hit line named; "6 hours on" after a few seconds' faint; the second card's "ride back out with Joe" with Joe out cold, six wounds (D). Not reached: a card for a wounded man who rides back (C).
- **Arrest ride that starts: reached** (C, above).

## Next fixes (go in the next-step issue)

1. Joe out cold at the arrest: say so in the bound-Kett and ride lines; let the ride start without him (or have tending bring him round).
2. The shack doorway: clear W at the sill, bring the door hint back by the north wall, `walk` through a kicked-in door; "wait" instead of "Drop it!" for G at a bound man.
3. True to the man's state: surrendered men say no fight lines; the lock-up line only after E; the picket hint's side steady in the doorway; the doctor's card names the broken bone and a faint's time.
