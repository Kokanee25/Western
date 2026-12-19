# Playtest: No Justice, does the screen tell the truth? Fifth round (2026-12-19)

## How it was run

- Headless, one game at a time, the valley only (the hideout, the shack, the town at the end):
  `python3 tools/bridge.py start --headless --game-args=--world=valley,--mission=no_justice_hideout,--arrive,--no-warmup`,
  then `python3 tools/bridge.py "..."`, and `python3 tools/bridge.py stop` after each game.
- I read `read screen` every few seconds. I checked the truth with `read people`, `read player`, `read look` and `events N`.
  Logs and my notes are in `build/playtest5/` (one log per game, A to N, and `notes.txt`).
- I played 14 starts (the brief said about 12; the last two were short and filled gaps). Game lengths in game seconds:
  A 62, B 343, C 77, D 71, E 35, F 11, G 378, H 145, I 170, J 532, K 554, L 349, M 185, N 395.
  About 1 hour 25 minutes of real time.
- I used `walk`, `look`, `turn`, `key`, `hold`/`release`, `press`, `shoot`, `kick`, `shove`, `tend`, `nod`, `weapon`, `wait`.
  I did not use `goto`, `set`, `spawn`, `moment`, `fight`, `fall`, `dynamite X Y Z`, `joe`, `camera` or `story`.
- Caveats:
  - The rifle needs "press cock" twice between shots on the bridge. I shot with a small macro (cock, cock, look, aim, shoot).
  - From the start spot, `terrain` blocks the line to Kett's legs (game F wasted). From the north slope at (-490, 2058) the legs are clear.
  - `walk X Z` sometimes slides you through a fight. `walk kett` got me through the shack door when the W key would not.
  - Shots at Joe: the first seven (revolver, rifle, shotgun, at 2.4 to 7 m) never hit him. Two later rifle shots did (5.7 m and 50 m).
  - In game D I tried to throw dynamite at Joe. `press fire 0.5` did not throw it. It went off in my hand and put me down.
  - The bridge shows no picture, so "what a player sees" is only what `read screen` lists.

## What I did

- **A (62 s). Shoot Joe, near.** Shot at Joe from 2.7 m three times (thigh, chest). No hit on him.
  He said "Harlan. Not at me.", then "Then I stop you." (38 s), and shot me. The gang hit my chest and abdomen from 100 m (41 s).
  I blacked out at 47.3 s. The card said "Joe shot you down, and he's long gone." No Justice ended.
- **B (343 s). The shack door.** Rifle fight from 25 to 50 m, standing. The gang was beaten by 85 s and I took one forearm hit.
  Walked to the shack. Kicked three boards of the wall by mistake, then the door. It burst at 206.5 s.
  Kett gave up (211.9 s). I could not walk in with W for 50 s. I bound Kett (259.3 s). Joe stood in the doorway and never followed.
- **C (77 s). Joe near, you down from pain.** Walked in standing, revolver out. Hit in the upper arm (31.9 s) and the abdomen (37.6 s).
  Blacked out at 61.6 s with no new hit.
- **D (71 s). Shotgun at Joe, then dynamite.** No hit on Joe. Blew myself up with dynamite at 58.5 s.
- **E (35 s) and F (11 s).** First rifle tries at Kett from the start spot. Kett went down at 6.5 s, got up and ran. Nothing useful.
- **G (378 s). Crouch from the first second, Kett out cold at the shack door.** Crouched for 60 m, then 35 m more, to (-490, 2058).
  Never spotted. Rifle at Kett (57 m) from 84 s. He went out cold at the door at 109.4 s. I tended him (270 s).
- **H (145 s). Joe knocked down, near.** Hit Joe in the thigh myself (21.6 s). Amos put him down with a pelvis ball (49.4 s).
  I shot Joe in the chest while he was down (56.4 s). Tended him for about 45 s. Then I was shot down while tending (123.4 s).
- **I (170 s). Joe knocked down, far.** Ran in, then north to 50 m from Joe. A chest ball from the gang hit Joe at 31.2 s.
  I put a rifle ball in Joe's pelvis at 50 m (93.3 s). He went down at 43 m. Then I was blacked out by pain (137.3 s).
- **J (532 s). Kett dead in the open, carried.** Crouched creep as in G. One ball in Kett's abdomen at 57 m (74.4 s).
  He crawled to the door step, went out cold (about 106 s) and died at 117.0 s. I beat the gang, carried his body 116 m, put it down at 487 s.
- **K (554 s). Arrest, door kicked in.** Standing rifle fight, no hits on me. Kicked the door in (180.6 s), walked in, bound Kett (195.9 s).
  Joe never came out of the shack. I looked for the horses for 5 minutes. No ride.
- **L (349 s). Kett down alive in the open, then the whole arrest.** Crouched creep, two thigh balls into Kett (71 to 75 s).
  He lay in the open, then went out cold. I tended him, carried him to the picket line, rode, carried him to the jail door (338 s). "Kett's in a cell."
- **M (185 s). Crouch right up to the camp.** Spotted at about 26 m (54 s). Hit in the pelvis (62.3 s) and the hand (65.4 s).
  Joe was hit in the head and neck by Dutch (137 to 143 s) and carried on fighting.
- **N (395 s). Joe far off, out cold.** Ran 100 m away. The gang put Joe down at 31.8 s. I walked back at 335 s and tended him.

## Does the screen tell the truth?

**False or misleading**

1. **The "where to go" distances are wrong or stale.**
   - Door hint, B 114.1 s: "The door's ahead of you, 20 m off". The line was still up at 126 s after I had walked 16 m.
   - Door hint, K 146.7 s: "59 m off". At 157.6 s I was 19 m away and it still said 59.
   - Door hint, K 170.4 s: "10 m off" when the door was 3.3 m from me.
   - At the door's frame in B (187 to 195 s): "The door's to your right, 4 m off" while I stood in the jamb.
   - Picket hint (K, 231 to 540 s): 11, 11, 7, 10, 5, 18, 10, 110, 59, 18, 8, 11, 9 m, and the side flipped between right, left, ahead and behind, while I moved only a few metres. At (-423, 2008) it went blank and nothing started.
   - The same hint in L (220 to 288 s) read 11, 17, 14, 4 m and led me right. The ride started at 289.1 s.
   - "Wrong way. Their horses are behind you, 25 to 115 m off" (K 372 to 405 s) was right.
2. **"Joe rides home with you" while Joe will not come.** In B (279 s on) and K (231 s on) Joe stood just inside the shack door for 300 s and never moved.
   He said "Down to the horses, Harlan." (B 309 s, K 261 s) and the hint stayed up. Nothing on screen said he was not coming. With Joe not coming there was no ride.
3. **"Joe's down, 10 m ahead of you" stayed up with a stale distance (H 52.0 to 59.2 s).** I walked 16 m to him while it was up. It was still "10 m" when I stood 0.6 m from him.
4. **"Bound up. The bleeding's stopped." with Kett still bleeding.** G 270.0 s: after pressing, 2.34 became 0.56 ml/s. Blood fell 4266, 4261, 4259, 4256 over 15 s.
   Joe, H 77.0 s: "Bound up. He can't stand yet: he'll lie low till it's over." while he still bled 23 ml/s. The line came after every press, four times (93.6, 107.6, 117.7 s).
   For an out cold Joe (N 345 s) the same "can't stand yet" line is shown for a man who is not conscious.
5. **Pressing on Kett's wound, L 187.9 s: "Pressing on his wound..." and then nothing.** The bleeding went from 0.72 to 0.71 ml/s. The screen never says it didn't help.
6. **Kett: "Hell, they're dead, ain't they."** B 258.9 s (one of five dead, the rest alive and standing 16 m away). K 210.8 s (two dead, three alive). Still wrong, as in the last round.
7. **"Harlan. Not at me." with the gun not pointed at Joe.** B 23.5 s: I had only drawn the rifle and was walking to him; he was 89° off my line. (At 1.6 s in B and D it came when I looked straight at him with the gun up, which is fair.)
8. **Joe: "Careful. I am on your side." after I shot him** (H 21.6 s thigh, 56.4 s chest). It reads as if he did not mind. He had just been shot by me. No line said he was hurt by me.
9. **The "Joe's down" prompt says "kneel by his wound and hold E" for a man who is out cold and far away** (I 96.2, N 40.5 s). It is true that he is down. It does not say he is out cold, and it does not say what is bleeding.
10. **The first card after blacking out from pain names the last shooter.**
    - C 65.6 s: "Lew shot you down." The ball that did it came 24 s earlier. The black out was the pain.
    - H 127.4 s: "Lew shot you down." Same.
    - I 141.3 s: "Pete shot you down." Then at 153.3 s a second card (12 s later): "What put you down: The pain's too much. The last hit: Pete's ball. Hit in the chest. A lung's holed. Your breastbone's broken." That one is true. It would be better as the first card.
11. **"The pain's coming on hard as your blood cools. You're near fainting." is up for 1 to 3 s only** (C 40.0 s, 1.5 s; H 121.6 s, 1.05 s; I 110.6 s, 3 s). In C it came 21 s before the black out and in I 27 s before; by then it was long gone. In H it came 1.8 s before.
12. **Joe's "I am hit. Bad." for a head hit** (M 137.1 s: Dutch hit Joe in the head, then the neck at 139.8 s). Joe stayed on his feet, "fighting" and "open", and never went down. The words are fair. No line tells you he took a ball in the head.

**Late, stacked or flickering**

13. **Kett down in the open: nothing said for a long time.**
    - L: Kett was hit in both thighs at 71.1 s and 74.6 s and fell. He lay in the open, conscious, bleeding about 1 ml/s. He went out cold at about 130 s.
    - Screen lines about Kett in all that time: none. The first was at 176.0 s: "It's quiet. The red shirt's down in the dirt, alive.", "Go to him.", "Kett's out cold." That is 105 s after he fell and 45 s after he went out cold. It came when the last armed man gave up.
    - G: Kett out cold at the shack door at 109.4 s. Nothing about him until I stood next to him at 260 s ("E: take him up").
14. **A bleeding Joe out cold: nothing said for 290 s** (N). "Joe's down, 72 m behind you." (34.3 s) and "96 m" (40.5 s) were up 7 s each. Then 43 to 332 s: an empty screen. Joe was out cold and bleeding. Nothing told me, and nothing said where.
15. **Stacked lines.** Joe's "Look at me. You were at my camp." and "Take him. Go on. See what your badge does." both appear in the same frame (B 267.2, K 219.1, L 208.5). Both stayed 5 s.
    - "There's only two of 'em!" is said by three or four men in one frame, again and again.
    - Kicks on the wall (B 182.85 s): three lines at once, "That's the wall. The door's to your left.", "That's its frame...", "That's the wall. The door's to your right." Left and right in one box.
16. **Flickers.** "Creep in (C to crouch...) or open fire" was up for 0.26 s (C 28.67 s, standing, as the shooting began). It arrived with "How do you want it? Creep in, or shoot from here?" (same 0.26 s).
    - "That's its frame. Look square on the door, then F." came and went in 0.05 to 0.3 s four times (B 193 to 197 s) as I moved a hand's width.
17. **"The bar holds. Again."** came on kicks 2 and 4 only, never on the first or third (B 202.6 s and 205.2 s, K 176.7 s and 179.3 s). The first time it was shown it already said "Again." It came only for kicks on the door.

**Right and on time**

- **Joe's "Joe's down" lines were true and fast, at every distance I tried.**
  - H: down at 49.4 s, said at 52.0 s, 16 m away.
  - I: down at 93.7 s, said at 96.2 s, "43 m ahead of you".
  - N: down at 31.8 s, said at 34.3 s, "72 m behind you", then "96 m". I was 97 m away and out of sight of the camp.
  - It says where he is (distance and side). It says what to do.
- **Joe's chest balls: nothing ever said he was "all right" or fine.** H 56.4 s ("I am hit. Bad."), I 31.2 s (the gang's ball, I was 50 m off: no line at all), N 30.0 s ("I am hit. Bad.").
- **"Harlan. That was me."** (I 93.3 s) after I hit Joe at 50 m: true and funny.
- **Hit lines and the hobble line now come together.**
  - M 62.3 s: "Hit in the pelvis. Your hip's broken." and "Your hip's broken: you can only hobble." in the same instant.
  - H 110.2 s: "Hit in the shin. Your right shin's broken. It's bleeding steady." and "Your leg's broken: you can only hobble." in the same instant.
  - This was 15 to 100 s late last round.
- **The black out names the cause: "The pain's too much. You black out."** (C 61.6 s, I 137.3 s) with no new hit.
  Hit lines named the right part each time: forearm, upper arm, abdomen, pelvis, chest and lung, shin, hand ("Your little finger's gone.").
- **Kett dying: named, on time, and the ride waits.** (J)
  - 75.2 s: "The red shirt's bleeding bad. He'll not last long like that." That is 0.8 s after the abdomen ball.
  - 117.0 s: "The red shirt's dead. He bled out." and Joe: "That was mine to take."
  - Carrying the body: "He's dead on your shoulder. Put him down (tap E): the dead stay here." every 8 s (374 to 486 s). Nothing started the ride while I held him.
  - I put him down at 487 s. 488.0 s: "It's over. The red shirt's dead." 498.5 s: "You ride back to Salt Creek, Joe behind you. 19 minutes." 508.7 s: "No Justice is over. The red shirt's dead by your hand; the town will hear of it." (I did fire the ball that did it.)
- **Kett alive in the open, once I was at him (L).** 180.4 s: "E: tap to take him up, hold to press on his wound." Pressing was offered on screen and said ("Pressing on his wound...").
  "Carry Kett down to their horses on the picket line east of the shack" (not "Walk Kett") was right for a carried man.
- **The ride card and the jail, L.** 289.1 s: "You ride back to Salt Creek, Kett tied on his horse between you and Joe. 19 minutes." In town 297.1 s: "Carry him to the jail's door: tap E by him to take him up."
  At the door, 338.0 s: "You lock Kett in a cell." and "It's over. Kett's in a cell." Both true. (I did not press E at the door. It happened as I stood at the steps with him on my shoulder.)
- **Other men's deaths are named:** "Pete's dead. He bled out." (G 157.9 s), "Dutch's dead. He'd given up." (K 68.5 s), "Pete's dead. He choked on his own blood." (K 202.9 s), "Amos's dead. He bled out." (G 143.4 s), "Boyd's dead. He bled out." (L 123.0 s).
  Joe: "Amos's gone. Bled out with his hands up." (G 267.4 s).
- **"Dutch's bleeding bad. He gave up; he'll not last long."** (K 47.3 s) is a good line. Kett got the same kind of line only when he was hit in the belly (J).
- **"Kett's bound. Joe's 29 m off, to your right"** (K 195.9 s) when Joe was 23.7 m off and in the right place.

### The six things you asked for

1. **Joe knocked down (reached: leg, chest, near and far).**
   - Near and in the leg: H. My ball hit Joe's thigh at 5.7 m (21.6 s). He stayed up ("Careful. I am on your side."). Amos put a pelvis ball in him at 49.4 s. "Joe's down" came at 52.0 s.
   - Far (97 m): N. The gang's chest ball and forearm ball put him down at 31.8 s. "Joe's down, 72 m behind you" came at 34.3 s.
   - Far (43 m, my ball in his pelvis): I.
   - Chest ball: H 56.4 s, I 31.2 s, N 30.0 s. Never "all right" or fine.
   - Getting him up: `tend joe` works. Pressing slowed the bleed only a little at first (28.6 to 26.7 ml/s) and stopped it after about 45 s (14.1 to 0.03). He said "My leg will not hold me." and "I cannot stand on it." and the screen said "He can't stand yet: he'll lie low till it's over." He never got up in any game.
   - After he is down and I am away: nothing said for 290 s (N).
2. **Kett out cold in the open and bleeding (reached in L, partly in G and J).**
   - It is not said that he is down, until the very end of the fight (L 176.0 s). "Out cold" is never said at the moment it happens. A belly hit gets a line at once (J 75.2 s); leg hits get nothing.
   - Pressing is offered on screen once you are at him: "E: tap to take him up, hold to press on his wound." (L 180.4 s.) It did not slow a 0.7 ml/s thigh bleed. In G (belly, 2.3 ml/s) it cut it to 0.56 ml/s.
   - What to do with him: "Go to him." and "Carry Kett down to their horses..." That is said.
3. **A dead Kett to the close (reached, J).** The ride waits. The screen says why: "the dead stay here". It starts after I put him down, 370 s after he died. Nothing told me where the picket line was in that game: I walked 116 m to a different spot and put him down there. It still counted.
4. **Creep in crouched (reached, G, J, L, M).**
   - Crouched from the first second, the "Creep in..." prompt never came (G, J, L, M). That is true to a crouching man.
   - Standing (C): the prompt came at 28.7 s, up 0.26 s, and was gone as the shooting began. That is correct (it is gone once the shooting starts) but too brief to read.
   - How close: G, J and L, 57 m (crouched, Joe 6 m behind): never spotted in 70+ s. M: spotted at about 26 m (54 s). I was standing in C: spotted at about 30 m.
   - What the screen said when I was spotted (M 54.7 s): "Boyd: Somebody's out there!" That is the only explanation.
5. **The shack door kicked in (reached, B, K).**
   - The burst door **did block me** in B: W stuck at the sill for 50 s (211 to 243 s). Crouch, jump and kick did nothing. No hint at all. `walk kett` got me in at 252 s. In K the same door let me in with W. In G (door never barred, never kicked) W stuck at the same spot, and `walk kett` got me in.
   - In B the "Go in" line did not appear. In K it did not either. Nothing on screen said the way was open.
   - "The bar holds. Again." came only for kicks on the door, never for wall kicks. For wall kicks the screen said "That's the wall. The door's to your right/left." Kicking the wall broke boards ("it broke") with no line.
   - Walking out: I did not stick. **Joe did**: he stood just inside the doorway for 300 s (B, K). I could not move him (`shove`, `nod`, E: "Not now: there's something going on.").
6. **You down from pain long after a hit (reached, C, I; partly H, M).** C: hits at 31.9 and 37.6 s, black out 61.6 s. I: chest ball at 108.3 s, black out 137.3 s.
   The warning ("near fainting") was up 1.5 s (C) and 3 s (I) and came 21 to 27 s before. The black out line says the pain. The first card then names the last shooter (see point 10). In I the second card is right.

## What broke

- **Joe will not leave the shack door.** B 279 to 343 s, K 231 to 554 s (300 s of waiting). No ride starts. Joe says "Down to the horses, Harlan." and does not move.
- **W stuck at the shack sill** after the door burst (B 211 to 243 s, G 241 to 247 s). Never in K.
- **Kicking the wall breaks boards** (B 161, 178, 182 s; G jamb 241.9 s) and puts a hole in the shack front, so a wall kick is a free hole.
- **My shots at Joe did nothing for a long time.** Nine shots (revolver, rifle, shotgun) from 2.4 to 7 m, no hit and no near-miss. Two later rifle shots hit (5.7 m, 50 m). In A and D he answered "Not at me", "Then I stop you", "Harlan! Stop!" and shot me.
- **Dynamite:** `press cock` lit it, `press fire 0.5` did not throw it (D 53.4 s); it went off in my hand at 58.5 s. The blast line read "...your upper arm is gone, your thigh is gone, your upper arm is gone." (the same limb twice).
- **Joe took a head ball and a neck ball and went on fighting** (M 137 to 143 s).
- **Start spot:** terrain blocks the line to Kett's legs (F wasted).
- **Gang men "tend" and "rescue" each other at 28 to 47 m while shot at.** Fine as play, but it makes the fights long.

## What was flat or confusing

- After Kett is down in the open, nothing on screen tells you what is going on (13). You do not know whether he is dead, hiding or out cold until it is quiet.
- With Joe out cold, an empty screen for 290 s. What do I do now? I did not know.
- When the ride will not start, no line says why (Joe not close? Kett not close? Wrong spot?). In K I could not tell for 5 minutes.
- The picket hint numbers jump (11, 7, 18, 5...) as you walk; it feels broken (1).
- "Kett gave up" came when he was already out cold (L 176.7 s).
- Joe's "Careful. I am on your side." after being shot by me is odd.
- The first card after a pain black out says "X shot you down" and not what put you down.
- The ride card in L said "Kett tied on his horse between you and Joe" with Joe still 24 m away, in the shack.
- `read player` said "Hurt, but steady." with no wounds (B 270 s). Not on screen.

## What was fun

- Crouching down the slope with Joe 6 m behind and picking Kett off from 57 m. Nobody saw me for 70 seconds. Then the camp woke up.
- "The red shirt's bleeding bad. He'll not last long like that." and then, 40 s later, Joe: "That was mine to take."
- Kett kicked in: "Hold, damn you. Hold!", "I'm done! I ain't heeled! ... Then take me in!"
- "Harlan. That was me." from Joe after I shot him by accident.
- "Pete's dead. He choked on his own blood." and "Amos's gone. Bled out with his hands up."
- Carrying a dead man on my shoulder across a hill with the screen telling me, every 8 s, that the dead stay here.
- The jail at the end of L: "You lock Kett in a cell."

## The top three things to fix

1. **Joe stands in the shack door and the arrest never starts** (B, K). Nothing on screen says why. At least say "Joe's waiting for you" or make him come. And make the picket hint use one stable distance and side (1, 2).
2. **Kett (and Joe) down and bleeding or out cold: say it when it happens, and keep saying where.** A belly ball gets "bleeding bad" at once. A leg ball gets nothing for 105 s (13), and Joe out cold got nothing for 290 s (14). Say "out cold" when it happens.
3. **The words after pressing and after a pain black out are not exactly true.** "The bleeding's stopped" and "Bound up" when it is still running (4, 5); "X shot you down" when the pain did it (10); a "near fainting" warning that is up for a second and a half (11).

## Against #2057's list (added by the session that ran this playtest, not the player)

#2057's six fixes, as this run found them:
- **Fixed:** 2, a dead man carried: the ride waits ("He's dead on your shoulder. Put him down (tap E): the dead stay
  here."), "It's over. The red shirt's dead." only once he's down, his death named at the time ("He bled out"; J);
  3, "Creep in": never shown to a man crouched from the start, gone as the shooting starts (C), and creeping works:
  unseen at 57 m for 70 s+ (G, J, L), spotted at ~26 m (M); 4 in part: the hobble line comes with the hit line ("hip"
  for a hip, M 62.3 s; shin, H 110.2 s), the black-out line names the pain, and the "What put you down: The pain's
  too much..." card is true (I); 5 in part: "The bar holds" only for kicks on the door ("That's the wall. The door's
  to your right" for the wall), and you no longer stick walking out; 1 in part: a belly ball is said at once ("The red
  shirt's bleeding bad. He'll not last long like that.", J), "Kett's out cold." is said, and "E: tap to take him up,
  hold to press on his wound." is offered. Joe knocked down (untested before): "Joe's down, <m and side>. Get to him"
  ~2.5 s after he falls at 16, 43 and 72-96 m; never "all right" with a chest ball (H, I, N).
- **Still wrong:** 1, a leg-shot Kett lies in the open 105 s before any line (L 71-176 s; 13), and "Kett gave up"
  came when he was already out cold; pressing that doesn't slow him isn't said (5), and "Bound up. The bleeding's
  stopped." with it still running (4); 4, a pain black-out's first card names the last shooter, the true card 12 s
  later (10), and "near fainting" is up 1-3 s and 21-27 s before the black-out (11); 5, the burst door still stops W
  at the sill (B 50 s, G), with no hint at all (no "Go in" either), and **Joe** now stands just inside the shack's
  doorway 300 s and never follows, so the arrest's ride never starts and nothing says why (B, K; What broke).
- **Not seen:** 6, "My leg..." from a man hit in the chest (not heard either way); the doctor's card ("right in a
  day", a head hit): no game reached the doctor's.
- **New:** the hints' distances stale or jumping (the door's "59 m" at 19 m; the picket line's 11, 7, 18, 5, 10 m
  while standing; "Joe's down, 10 m" kept at 0.6 m; 1, 3); a Joe out cold said 7 s then 290 s of an empty screen (14),
  and his "kneel by his wound and hold E" not saying he's out cold (9); "Bound up. He can't stand yet" for a Joe still
  bleeding 23 ml/s; the ride card's "between you and Joe" with Joe 24 m off in the shack (L); Joe's "Careful. I am on
  your side." after you shoot him (8), and a head and a neck ball leaving him fighting (12); wall kicks breaking the
  shack's boards; "Not at me" with the gun 89° off him (7); the blast line naming a limb twice; a 0.5 s throw
  leaving the lit stick in your hand.
- **Known, after slice, still so:** Kett's "they're dead, ain't they" (6; a `needs` in #2075); stacked lines (15);
  the kick's "Again." on the first one shown (17).
