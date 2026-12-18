# Playtest: No Justice, does the screen tell the truth? Second round (2026-12-18)

Blind playtest. I read only `tools/playtest.md` and the last report (`2026-12-16-no-justice-screen-truth.md`, for its format), not the code or the docs.

## How it was run

- Headless, dev bridge, in the valley: `--world=valley,--mission=no_justice_hideout,--arrive,--no-warmup`. No pictures.
  The screen is `read screen` (what is up, how long it stayed, `short`, `overlapped`). The truth is `read people`, `read player`, `read look`, `events`.
- Three games, one at a time, each stopped with `bridge.py stop`. Game times are the bridge clock (seconds since that game started).
  Game 1 (the arrest) ran 696 s. Game 2 (Kett bleeds in the shack) ran 342 s. Game 3 (I go down, Kett bleeds in the open) ran 1,017 s, with two knock-outs and two restarts by Enter.
  I ran the third because in game 2 the gang would not shoot me once my hand was broken and I couldn't hold the gun, so I never went down.
- Moved with `walk`, `look`, `turn`, `key W/G/E/Enter`, `hold aim`/`shoot`, `kick`, `press reload`, `press crouch_toggle`, `press tend_wounds`, `press shout`, `tend`, `shake`. No `goto`, `set`, `spawn`, `moment`, `fight`, `camera`.
- Revolver only (5 loaded, 24 on the belt). About 45 minutes of real time.
- Caveat: `read screen` keeps a short log; I checked lines while fresh. Where I say a line never came, I checked both the screen log and `events` (which lists every screen line).

## What I did

**Game 1: the arrest (0-696 s)**
- 0-24 s: Joe's arrival lines, each 4-7 s, one at a time. Good.
- 65-88 s: walked ahead to 40 m of the camp, crouched. No "Creep in, or open fire" line came. Boyd spotted me at 87 s. Kett ran and barred himself in (92 s).
- 94-110 s: head shot on Pete (dead at 96.5 s), hit Dutch. Joe was hit in the chest (101.4 s). I walked back toward Joe to help, and Lew shot me in the chest at 107.9 s ("It's your heart"). I blacked out at 110.4 s. Doctor card at 114.4 s. Enter at 136 s put me back at the start.
- 137-300 s: second try. Waited for Joe's lines, crouched at the brow 50 m out, fired volleys from there. I was never touched. Amos died (head, 253 s). Pete gave up (251 s) and bled out (298 s). Lew went down and Joe kept shooting him while he lay there; Lew bled out at 377 s. Boyd gave up (302 s), Dutch gave up (350 s).
- 306-451 s: "It's quiet out here" and the door directions. `walk kett` again took me to the west wall. Kicked the wall ("That's the wall. The door's round the front."), went round, found the door by turning. One kick hit the jamb, then about 12 kicks on the door. "The door gives." at 451.3 s.
- 469-481 s: Kett: "I'm done! I ain't heeled! ... take me in!" G at 481 s: bound.
- 481-518 s: Joe walked over, had his say, and the horse directions came: "to your left, 11 m".
- 520-631 s: I could not get out of the shack for about 90 s: Joe stood in the doorway. Once out, the directions updated every ~19 s with the right side and distance.
- 640 s: walked onto the horses: the ride card came at once. 648 s in town: "Walk him to the jail's door." Jail 6 m ahead. E on the door at 675.9 s: Kett locked up. End card at 691.9 s.

**Game 2: Kett bleeds in the shack (0-342 s)**
- 0-74 s: walked up with Joe, slowly, in three steps. No "Creep in, or open fire" line again.
- 76-82 s: from 46 m, two misses, then one shot through the shack's boards hit Kett in both thighs (81.7 s).
- 87-200 s: walked into the open, standing. 97.4 s: hit in the right hand (thumb gone, hand broken); 99.1 s: thigh and shin. "You can't hold the gun: a broken hand." From then on the gang stopped shooting at me. I stood among them at 4-12 m for two minutes, called Pete out, kicked him over. They kept shooting at Joe and calling "Come on out!" and "Where'd he go?".
- 209.7 s: "The red shirt's bleeding bad in there. He'll not last long." Kett died of blood loss at 269.5 s: "The red shirt's dead. He bled out."
- Joe went down at 252.9 s and again at 270.6 s (9 wounds, out cold). The screen didn't say so until I walked to him at 306 s.
- 312.8 s: "It's quiet. The red shirt's dead." / "It's over." The gang were all alive and armed. Ride card at 320.8 s: "Joe behind you". In town Joe was lying out cold in the street. End card: "The red shirt's dead by your hand."

**Game 3: I go down, Kett bleeds in the open (0-1,017 s)**
- 0-56 s: walked straight in standing to 22 m and fired once. Hit in the chest at 35.6 s ("It's your heart"). Pressed on it (47.3 s). Blacked out at 52.3 s. Doctor card 56.3 s. Enter.
- 108-260 s: second try at 46 m. Missed Kett. Fought; Pete gave up and bled out (176.7 s, no line). Walked toward him: shin hit, broken leg (206 s). Joe went down at 222.8 s (no line).
- 290-367 s: hobbled to the shack, shot Kett through the boards in both legs from 13 m, hobbled to the door. Kick refused: "Your leg won't take a kick." Hit in the pelvis, then the gut. Blacked out at 363.5 s. Doctor card 367.5 s. Enter.
- 412-560 s: third try. Crouched 50 m out before I was seen; shot Kett in the open (thigh, pelvis, arm). He went down outside. Volleys: Amos dead, Pete bled out (535.8 s, with a line), Lew gave up (560 s).
- 577-600 s: walked to Kett, pressed on his wound twice. The second time his bleeding went from 9.3 to 2.5 ml a second. Kett gave up (596 s), then went out cold.
- 640-923 s: G only shouted "Hands where I can see 'em!" at him. Joe: "Are you going to stop me?" (nod or shake). I shook too late; Joe said "Go outside, Harlan." and stood off. I dragged Kett to the horses (E: take him up). Nothing happened there. Kett died of blood loss at 923.6 s. The ride card came, then the end card.

## Does the screen tell the truth?

**Told the truth, and on time**
- "You black out." now comes, every time, the instant you go down (110.4 s game 1; 52.3 s and 363.5 s game 3), up 4 s. Fixed.
- No "Your gun's put away" while out cold. Fixed.
- Hit lines now stay up 3.4 to 4.5 s ("Hit in the hand. Your right hand's broken. Your thumb's gone." 3.4 s; "Hit in the pelvis. Your hip's broken." 4.5 s; "Hit in the abdomen and the upper arm. You're gut-shot." 4.5 s). Two hits close together are joined in one line ("Hit in the thigh. Again: in the shin."). Better.
- "You can't hold the gun: a broken hand." (101.8 s, game 2) and "Your leg's broken: you can only hobble." (206 s, game 3) were true.
- Kett behind the door: "Stay out! Stay out of here, damn you!", "Go away! You ain't coming in!", "Quit that! You'll have the whole roof down!", "Hold, damn you. Hold!". No more "I got a gun". Fixed.
- Kick lines: "That's the wall. The door's round the front." (true), "That's its frame. Look square on the door, then F." (true: that kick broke the jamb), "The bar holds. Again." and "The door gives." No contradictory pair this time. Fixed.
- "He's given up. G: bind him and take him in." stayed up 6.3 s (game 1). Fixed.
- "Kett's bound. Joe's 15 m off, to your right: he's to have his say." True, and Joe did walk over.
- The horse directions: "to your left, 11 m", then "ahead of you, 9 m", "behind you, 11 m", "to your right, 3 m", repeated about every 19 s and true each time. Fixed.
- Jail: "You lock Kett in a cell." and "It's over. Kett's in a cell." true (he was in the cell block).
- "The red shirt's bleeding bad in there. He'll not last long." (209.7 s, game 2), 60 s before he died. "The red shirt's dead. He bled out." (269.5 s) on the second.
- "Pete's bleeding bad. He gave up; he'll not last long." (252.1 s game 1, 157.4 s game 3) and "Pete's dead. He bled out." (535.8 s game 3). New and true.
- Pressing on Kett's wound: "Pressing on his wound..." then "Bound up, but he's bleeding inside. It won't hold him long." and "He's bleeding inside. Your hands can't stop it." True: his bleeding dropped but he kept losing blood.
- "The red shirt's dead by your hand" (game 2 end card) was true. Joe no longer takes the credit. Fixed.
- "It's empty: reload." true each time.

**False, late, missing or gone too soon**

1. **"Creep in, or open fire" never came.** Four approaches (game 1 twice, game 2, game 3), walking with Joe or ahead of him, crouched or not: the line was never on screen or in `events`. The fight starts with "There! On the hill!" and nothing before it.
2. **No ammo warning, still.** I went from 5 loaded to 0 three times, and the belt from 24 to 8. The only line was "It's empty: reload." at the dry gun. Nothing for a low belt.
3. **Chest wound: heart on the field, lung at the doctor's.** "Hit in the chest. You're bleeding inside, bad. It's your heart." (107.9 s game 1, 35.6 s game 3). The doctor card: "A ball holed your lung." Then "What put you down: ... It's your heart." One of them is wrong.
4. **Bleeding out, nothing said.** In game 3 I went from "Bleeding steady" to "Grey and cold, pulse thready, going pale" in 15 s (blood 4,977 to 3,183 ml). The screen showed only gang shouts. Pressing on it gave "Pressing on the wound..." (2.2 s) and no result line.
5. **Joe goes down without a line.** Game 2: down at 252.9 s and 270.6 s, out cold with 9 wounds; "Joe's down. Kneel by his wound and hold E." came only at 306.4 s, when I reached him (36-54 s late). Game 3: down at 222.8 s, no line at all. (Game 1 at 101.4 s did get it, 2.5 s later.)
6. **"Joe: Hit. I am all right."** said as he fell, hit in the chest (101.4 s game 1; 50.98 s game 3, "fell joe went down"). He was not all right.
7. **"It's quiet" with the gang still up.** Game 2, 312.8 s: "It's quiet. The red shirt's dead." and "It's over." All five gang men were alive and armed, Lew 6 m behind me. Game 1, 306.4 s: "It's quiet out here" while Dutch lay armed and conscious (he gave up 44 s later). Game 3, 596.1 s: "It's quiet" with Boyd armed and running.
8. **The ride card lies about Joe (game 2).** "You ride back to Salt Creek, Joe behind you." Joe was out cold with 9 wounds. In town he lay in the street at my feet, out cold, with "E: take him up" on screen and no word about a doctor. The end card didn't mention him.
9. **Kett's death with no line (game 3).** Kett died of blood loss at 923.6 s with me beside him. The screen said "It's over. The bodies are left where they lie." and the end card "The bodies are left at the hideout". No "Kett's dead", nobody named.
10. **Out-cold Kett: G does the wrong thing silently.** After Kett gave up and went out cold, "Kett's given up. G: bind him." was the last hint. G only shouted "Hands where I can see 'em!" (twice). Nothing said that you can't bind a man who's out, or what to do instead. Dragging him to the horses did nothing and nothing was said. From 640 s to 923 s the screen gave no direction at all, except Joe's question.
11. **Five lines at once when Kett gave up (596.1 s, game 3).** "It's quiet. The red shirt's down in the dirt, alive." (1.5 s, short), "The red shirt's down in the dirt, alive. Go to him." (1.5 s, short: I was already kneeling at him), "Kett's given up. G: bind him.", "He's bleeding inside. Your hands can't stop it.", and Kett's own line. Plus "Notebook: Get him out of there." He was outside in the dirt.
12. **"Joe: Red shirt's running! The shack!" (442.6 s, game 3)** Kett was down in the open with a ball in his thigh and pelvis. He never reached the shack. Dutch's "Kett's down!" (442.1 s) is in `events` but never reached the screen.
13. **"Joe: Go outside, Harlan." (679 s, game 3)** We were outside. Kett lay in the dirt in front of the shack.
14. **Deaths with no line.** Lew bled out at 377.4 s (game 1) after Joe shot him three more times while he lay down. Pete bled out at 176.7 s (game 3) after giving up. Neither had a line. (Pete's death in game 1 and game 3's second try did.)
15. **The gang ignores a disarmed deputy and the voices say the wrong thing.** Game 2, 105-235 s: with a broken hand I stood in the open at 4-25 m from them for two minutes. Pete "sees_you: true" at 4 m. No one shot me. Their lines: "Come on out!", "Where'd he go?", "Damn it. Lost him.", "I see him!". I kicked Pete over at 231 s: no reaction on screen.
16. **"There's only two of 'em!"** still said by four or five men over a fight, sometimes two at once (102.2 s game 1: Amos and Lew, both short). True but stacked. One was up 0.03 s (87.9 s game 1).
17. **"Hey! Mind where you're aiming!"** (Amos 103.2 s game 1; Pete 156.5 s game 2; Pete 31.9 s game 3) when no gang man had been hit by his own side. Still false.
18. **Stacked and short lines.** Gang call-outs come three at a time, each up 0.1 to 1.5 s: "Covering!", "Go! I got him!", "Go on, I got you!" over Joe's warnings. At 103.75-103.9 s (game 1) "Joe: Hit. I am all right.", "Amos: Hey! Mind where you're aiming!" and "Joe's down. Kneel by his wound and hold E." went up together. At 499.1 s Joe's "Look at me. You were at my camp." and "Take him. Go on. See what your badge does." went up at the same instant. "You lock Kett in a cell." (middle) and "It's over. Kett's in a cell." (bottom) went up together.
19. **Kick hints flicker.** At the door (449.5-451.3 s) the prompt flipped between "That's its frame..." and "F: kick the door" four times in 2 s (0.01 to 0.3 s each). Earlier "That's its frame" stayed up 16 s while `read look` said I was looking at the door. Of 12 door kicks, only 3 got a line ("The bar holds. Again." twice, "The door gives."); the other kicks said nothing though each moved the door.
20. **"He's given up. G: bind him and take him in." for Lew (562 s, game 3).** It came 2 s after Lew quit. Kett was the man to take in. The line didn't name who.
21. **"Your leg won't take a kick." (362.3 s, game 3)** true, but up 1.3 s (short) while I was being shot.
22. **Out cold, Joe still talks.** "Joe: One on your right." went up at 365.1 s, 1.6 s after "You black out.".
23. **"Walk him to the jail's door." (648.5 s)** No side, no distance. Kett's "Jail's across the street, Deputy" was false: the jail door was 6 m straight ahead on the same side.
24. **Horse line kept up during the ride.** "Walk Kett down to their horses ... to your right, 3 m" stayed up 9 s, under the ride card.
25. **Kett: "Hell, they're dead, ain't they." (490.8 s, game 1)** Dutch and Boyd were alive (had given up), 17 m away.
26. **"E: take him up" stuck for 100+ s** (576.6-680 s game 3) whichever way I faced, beside Kett. And `E: ride somewhere` showed for 1.9 s when I put Kett down by the horses, then went.

## What broke

- **Joe blocked the shack door after the bind (game 1, about 520-620 s).** I couldn't get out for about 90 s. The direction line kept saying "to your right, 12 m" and "behind you, 11 m" while I was pinned.
- **`walk kett` still ends at the shack's west wall,** not the door, both times.
- **The gang stopped shooting at me once I couldn't hold a gun.** I couldn't get myself put down in game 2 at all.
- **Out-cold Kett can't be bound and the horses won't take him.** I dragged him to the picket line and nothing happened. The only way the act ended was him dying, 5 minutes later.
- **`tend` worked on a dead man** (Pete, game 3, 260 s: "tended pete", bleeding 0). A bridge thing, likely not a player's.

## What was flat or confusing

- I never knew if there was a choice before the fight: no "Creep in, or open fire" line in four approaches.
- The ammo: I had to count my own rounds. A belt at 8 and nothing on screen.
- When Kett went out cold after giving up, the screen went silent for nearly 5 minutes. I didn't know whether to bind, carry, ride or wait.
- Joe's "Are you going to stop me?" came while Kett was out cold in the dirt and I'd been trying to bind him. The nod/shake prompt was up 10 s. Shaking late did "Go outside, Harlan." and nothing else; Joe stood 15 m off.
- With a revolver at 40-50 m I hit about one shot in three. Boards and trim stopped many.
- The gang's three-at-once call-outs bury Joe's useful lines ("One goes round to the left.", "He is loading.").

## What was fun

- The kick at the door: "That's its frame. Look square on the door", "The bar holds. Again.", Kett's "Quit that! You'll have the whole roof down!" and "Hold, damn you. Hold!".
- Lew: "That was a good hat, you son of a—".
- The new horse directions: they turned as I turned and got me there in seconds.
- "Kett's bound. Joe's 15 m off, to your right: he's to have his say." Then Joe walking up: "Look at me. You were at my camp." "Take him. Go on. See what your badge does."
- In town: "Jail's across the street, Deputy, in case you've lost it.", "Couple of days, Deputy. That's all this is.", Joe's "I can gag him."
- "Pete's bleeding bad. He gave up; he'll not last long." then "Pete's dead. He bled out." A man you could have saved.
- The town drunk at the end: "A brevet! ... Salute me, Brevet, I outrank you sober."

## The top three things to fix

1. **Say what happens to Joe and Kett when they go down, and don't say the opposite.** Joe went down twice with no line (and "Hit. I am all right." as he fell); the ride card says "Joe behind you" while he lies out cold in the street. Kett died beside me with no line; "It's quiet" and "It's over" came with five armed men up. "Red shirt's running! The shack!" when he lay shot in the open.
2. **Tell the player what to do when Kett gives up hurt and goes out cold.** G only shouts at him, the horses won't take him, and nothing is said for 5 minutes until he dies. Five lines at once when he gave up, two of them gone in 1.5 s.
3. **Warn before it's too late: your own bleeding, your ammo, and the choice at the start.** "Going pale, pulse thready" never reached the screen; no low-ammo or low-belt line; "Creep in, or open fire" never came. Also make the chest wound one wound: "your heart" on the field, "your lung" at the doctor's.

## Against #2011's list (added by the session that ran this playtest, not the player)

The last report's twenty points, as this run found them:
- **Fixed:** 1 (hit lines 3.4-4.5 s, two hits joined), 2 (black-out said), 3 (no gun line while out), 4 (Kett's
  gun bluff), 6 (contradictory kick lines), 8 (the bind's lines true), 9 (the way to the horses: side, distance,
  repeated), 12 in part (bled-out men said, Kett's killer named), 13 (Joe's credit), 19 (the bind line 6.3 s),
  20 (a quit man's bleeding said; pressing says what it did).
- **Still wrong:** 14 ("Creep in, or open fire" now never shows in four approaches, though its line is in the
  data), 15 and 18 of this report (gang shouts false and stacked), 18 (no warning before the gun's dry; the belt line
  is at 6 and the belt only got to 8), 12 (Lew, Pete: no death line), 11 ("It's quiet" with men up and armed),
  5 (kick hints flicker between the frame and the door).
- **Known, not fixed in #2011:** Joe stays at the shack after the bind, now standing in its doorway and pinning you in
  ~90 s; a bound Kett follows at a walk.
- **New:** Kett given up and out cold has no way on (G shouts, the horses won't take him, 5 minutes silent, he dies
  unnamed); Joe going down unsaid and "Hit. I am all right." as he falls; the ride card's "Joe behind you" with Joe
  out cold; your own bleeding out unsaid; heart on the field and lung at the doctor's; "Red shirt's running!" with
  him down in the open; five lines at once when Kett gave up; a gang that won't shoot an unarmed deputy.
