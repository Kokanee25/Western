# Playtest: No Justice, does the screen tell the truth? Fourth round (2026-12-18)

## How it was run

- Headless, one game at a time, the valley only (the hideout, the shack, the town at the end):
  `python3 tools/bridge.py start --headless --game-args=--world=valley,--mission=no_justice_hideout,--arrive,--no-warmup`,
  then `python3 tools/bridge.py "..."`, and `python3 tools/bridge.py stop` after each game.
- I checked `read screen` every few seconds. I checked the truth with `read people`, `read player`, `read look` and `events N`.
  Logs are in `build/playtest4/`.
- I played seven fresh starts, each one stopped and started again:
  - A, 134 s: walked in standing and was shot down. This counts toward game 3.
  - B, C, D, 160 to 180 s each: arrest tries. In all three I was shot down, so these also count toward game 3.
  - E, 550 s: **game 1, the arrest**, done in full.
  - F, 118 s: a game 2 try. A heart shot put me down early.
  - G, 430 s: a game 2 try. Kett got into the shack and I couldn't get in after him.
  - H, 330 s: **game 2, Kett down in the open**. He went out cold in the open and died while I carried him.
  - I, 112 s: **game 3, you down**, done on purpose.
- I used only `walk`, `look`, `turn`, `key`, `hold aim`, `shoot`, `kick`, `shove`, `press`, `tend`, `nod`/`shake` and `wait`. I didn't use `goto`, `set`, `spawn`, `moment`, `fight` or `camera`.
- Caveats:
  - `walk X Z` sometimes sends you a long way through danger. In game C it walked me 58 s, wounded, into the middle of the camp.
  - Inside and around the shack `walk` often stalled, so there I moved with `look` + `key W`.
  - The revolver is close to useless past 30 m for me. Fights only went my way once I took the rifle.
  - Joe was never knocked down in any game. He was hit once ("Harlan. My leg."), so I couldn't test the "Joe down" lines.

## What I did

- **A, then B, C, D (all ended with me down).**
  - In A I walked down the slope standing. The gang spotted me at about 40 m (44 s).
  - I swapped revolver shots at 30 m, was hit in the chest, the pelvis, the arm and the thigh, and blacked out at 95 s.
  - I woke at the doctor's. Enter put me back on the slope at 11:54.
  - In B I approached crouched from the first second. I was spotted anyway at 53 s, at 40 m.
  - Still in B: I was hit in the forearm, tended it, and threw dynamite. The throw only went about 12 m. I was then shot through the lung and down at 155 s.
  - In C I circled north to a hill above the shack. The walk took me into the camp, and a ball to the head put me down at 175 s.
- **E: game 1, the arrest.**
  - Crouched, I went round to the north hill (-470, 2064), drew, and waited. The gang came up to about 30 m and hid in a bunch.
  - With aimed revolver shots, the line dropped Lew and Amos (140 to 147 s) and Pete gave up (172 s).
  - Dutch gave up at 235 s. "It's quiet out here" came at 239 s.
  - I went to the shack door, kicked it five times, and it burst in at 325 s. Kett gave up.
  - At 347 s I pressed G and Kett was bound. Joe came and had his say (370 s).
  - Getting out of the shack took about 60 s, because I kept sticking in the doorway.
  - At 506 s the hint said "to your right, 3 m" and the ride card followed at 510 s. In town I walked to the jail and pressed E. Kett was locked in a cell at 535 s.
  - Joe: "He's yours now. I'm going home to my people." (547 s).
- **H: game 2, Kett down in the open.**
  - From the north hill, with the rifle, I put two balls into Kett's pelvis and thigh at 48 m while he stood by the fire (91 to 93 s). He never reached the shack.
  - I rifled the gang. Boyd, Pete, Dutch and Amos gave up, and Lew ran away. That was over by 117 s.
  - I walked down to Kett. He gave up (199 s), then went out cold from blood loss (about 225 s).
  - Joe: "Are you going to stop me?" with a nod/shake prompt (233 s). I shook.
  - I pressed on Kett's thigh twice, 4 s and 6 s. It made no difference. I picked him up with E (268 s) and carried him to where the horses were in game E.
  - Nothing happened there. Kett died in my arms at 305 s. The ride card came at 313 s, and I arrived in town still holding his body.
- **I: game 3, you down, on purpose.**
  - I walked in standing with the revolver out and stood at about 30 m.
  - Lew hit my right forearm and then my right shin (51 to 52 s).
  - I stood there hurt for 28 s, and then "You black out." (80 s), with no new hit.
  - The doctor's card came at 84 s, then the "What put you down" card at 96 s. I stopped at 112 s.

## Does the screen tell the truth?

**False or misleading**

1. **"Creep in (C to crouch) or open fire..." is up while you're already crouched, and after the shooting has started.**
   - In B, C and E I was crouched from 1.6 s. The line still said press C.
   - H, 89.1 s: it came up together with Joe's "How do you want it? Creep in, or shoot from here?". It was still up at 94 s.
   - By then I had fired two rifle rounds (91.3 s and 93.0 s) and Dutch had shouted "There! On the hill!" (91.25 s).
   - Game 2, first try: the line was still up 2.5 s after Pete's "There! On the hill!".
   - B, 47.6 s: shown when I was crouched at 36 m. Joe's "Quiet, then. Down through the cedars. Stay by me." came at 51.9 s, and Boyd spotted me 0.8 s later.
   - In E the gang spotted me while I sat still, crouched, 38 m off, about 10 s after the prompt. So creeping in never worked.
2. **"Your leg's broken: you can only hobble." comes far too late.**
   - H, second try: "Hit in the pelvis. Your hip's broken." came at 134.4 s. The hobble line didn't come until 237.3 s, 103 s later, when I first tried to walk.
   - B: the shin was broken at 99.5 s and the hobble line came at 114.4 s.
   - It also says "leg" when the screen had said "hip".
3. **You black out with nothing on screen to say why.**
   - I: "You black out." at 80.4 s. No ball hit me after 52.0 s. Blood was 4964 ml of 5000, and the wounds were a forearm and a shin.
   - The card then says "What put you down: Lew's ball. Hit in the shin. Your right shin's broken." A shin doesn't knock a man out.
   - C: "You black out." at 145.9 s, 45 s after the gut shot, at 4925 ml. Again no new hit and no warning first.
4. **The doctor's card promises "right in a day" for any wound.**
   - Second game 2 try, 107.2 s: "A ball went into your heart. The doctor got it out; he says no man should have lived through it. He's seen to the lung and your broken back too." and then "The doctor says you'll be right in a day."
   - The screen never said the lung was holed or the back was broken. At the hit it only said "Hit in the chest. It's your heart. You're bleeding inside, bad."
5. **The head-shot card disagrees with the hit line.**
   - C, 174.8 s: "Hit in the head. It's in your head. Your skull's broken."
   - After coming round, `read player` said "An ear shot off". The doctor's card doesn't mention the head at all, only the gut and the leg.
6. **Joe: "Go outside, Harlan." (H, 243.2 s) when we were already outside**, by the fire in the open. That line belongs in the shack.
   - "Joe: Get the horses." came at 249 s, but nothing on screen said where the horses were or that I had to carry Kett there.
7. **The notebook says "Notebook: Get him out of there." (H, 179.4 s) when Kett is lying in the open**, not in the shack.
8. **"The bar holds. Again." when the kick hit the wall** (G, 376.6 s). The bridge said I had kicked `front/batten/04_0`, not the door.
   - Then "The door's open. Go in." (381.3 s and 430.6 s), but I could not go in. The fallen door blocked the doorway for 50 s. I tried W, a crouch, a jump and more kicks.
   - Kett didn't give up when the door gave (381 s). He gave up at 432 s.
9. **The ride card: "You ride back to Salt Creek with Joe. He doesn't say much." (H, 313.4 s).** After it I stood in town still holding Kett's dead body.
   - `carry=kett` stayed on, "E: put him down" was still up at 330 s, and Kett's body lay at the jail.
   - Before that, "It's over. The bodies are left where they lie." came at 305.3 s while I was carrying one.
10. **Kett's death is never named.** "kett died (blood_loss)" happened at 305.3 s, and the screen only said "It's over. The bodies are left where they lie."
    - Other deaths get named, for example "Pete's dead. He'd given up." and "Lew's dead. He bled out.".
    - Dutch (shot in the head, H 195.4 s) and Boyd ("suffocation", G 229.9 s) died with no line either.
11. **Nothing tells you Kett is bleeding to death or has gone out cold.**
    - H: he went out cold at about 225 s. No line said so, and his own line "His name, Deputy... Call him off, Deputy!" stayed up for 9 s after.
    - Pete got "Pete's bleeding bad. He gave up; he'll not last long." (E, 176.6 s). Kett got nothing like it.
12. **Pressing on Kett's wound did nothing, and nothing on screen said so.**
    - `tend kett` held 4 s and then 6 s on thigh_r. Bleeding went from 9.54 to 9.08 ml/s.
    - The only key hint up was "E: take him up". When the hint for E is "take him up", it isn't clear that holding E also tends the wound.
13. **When Kett was out cold, the only hint was "E: take him up" (up 65 s).**
    - "He's given up. G: bind him and take him in." had shown at 202.7 s, while he was still awake. Once he was out cold there was no G line and no line about where to take him.
    - At the picket line, where the ride had started in game E, nothing happened and nothing explained why. Joe stayed 17 m away by the fire.
14. **Men say they're hit in the leg when they aren't.**
    - "Pete: My leg... damn you..." (E, 195.2 s): Pete's only wound was the chest.
    - "Dutch: My leg... damn you..." (E, 261.6 s): chest.
15. **Kett's "Hell, they're dead, ain't they" is wrong both times.**
    - E, 362 s: two of his men were alive, out cold.
    - H, 205 s: four were alive and standing 15 m away with their hands up.
16. **The opening hint "The hideout's over the brow below you. Go up quiet."** It's below you and you go down. "Below" and "go up" in the same line read as a contradiction.
17. **"Kett's bound. Joe's 19 m off, to your right" (E, 347.5 s).** Joe was 11.6 m off by 350 s, and he was walking in.

**Late, stacked or flickering**

18. **Three or more bottom lines are often stacked in the same box at once.**
    - A, 44.9 s: four lines arrived together. "Boyd: There's only two of 'em!" was up for 0.02 s.
    - "There's only two of 'em!" is said by three or four men in the same second, many times a fight (B 110.07 s, H 123.3 s).
    - The coming-round card puts 5 to 8 lines in one 115 to 184 px box. In C, "One left in the gun." and "You black out." were still in that box under the card.
19. **Lines shown seconds late.**
    - C: "One left in the gun." and "You black out." were logged at 174.7 s and 174.8 s but shown at 178.92 s, after I was already out.
    - B: my own shout "Drop it! Hands where I can see 'em!" was logged at 60.6 s and shown at 62.58 s, behind gang chatter.
20. **Some lines are too short to read.**
    - "It's quiet out here. The red shirt's barred in the shack." was up 1.52 s (E, 239.18 s). The longer hint came on top of it.
    - "Packed and bound it with your bandana." was up 1.5 s.
    - "Hit in the thigh. It's pumping." was up 0.32 s before the combined line replaced it.
21. **Repeats.**
    - Joe's "Door's round the front. He's barred it." and "He's barred the door. Kick it in." came in the same second, on top of the long door hint.
    - "Kett's bound. He follows you; G again and he waits." and "Kett's bound. ... Kett follows you, bound." came together.
    - Joe's "Look at me. You were at my camp." and "Take him. Go on. See what your badge does." arrived in the same frame.
    - "Walk Kett down to their horses..." was shown again every 19 s. Each time the direction was true for where I stood.
22. **Hints that stay up too long.**
    - "F: kick the door" stayed 17.6 s.
    - "E: shut the door" stayed 32.9 s at the doctor's.
    - "You can't hold the gun: a broken forearm." showed again at the doctor's 43 s after I came round (I, 94.4 s). I hadn't touched the gun.

**Right and on time**

- "One left in the gun." was right every time: revolver (B 78.5 s, E 145.5 s, E 226.1 s) and rifle (H 211.2 s).
  - "It's empty: reload." for the revolver and "It's empty: load it." for the rifle were right too, and so was "Work the lever." when the chamber was spent.
- "It's quiet out here." (E, 239.2 s) came only after the last armed man had given up.
  - In H, "It's quiet. The red shirt's down in the dirt, alive." held off while Lew was still running away armed. It came at 179.3 s, when he was 297 m off.
  - That was right, but it meant 62 s with no line about Kett lying hit by the fire.
- Pale/grey: "You're pale and sweating: you're losing blood. Hold B on the wound." (C, 174.3 s).
  - `read player` had said "Going pale" at 167.8 s, so the line came 6 s late or more. The bleeding was internal, from the gut and pelvis.
- Hit lines named the right part and the right break each time I checked: forearm, shin, abdomen/gut, pelvis/hip, chest/lung, head.
  - One exception: "It's bleeding steady" when `read player` said "Blood pumping out bright" (B, 80.5 s).
- "Pete shot you down." and "Lew shot you down." named the man who fired the last ball every time.
- Joe's call-outs were true: "That one is down", "He is down", "His hands are up", "That one has quit", "That one is empty", "Harlan. Behind." (an enemy really was behind me) and "Harlan. My leg." (B, when he was hit).
  - Two exceptions: "Harlan! Get down." while I was crouched, and "That is all of them" (second game 2 try, 112.4 s). That one was said 2 km from me, not shown on screen, while five armed men stood 45 m from Joe.
- In the arrest, every hint from "He's given up. G: bind him and take him in." to "You lock Kett in a cell. / It's over. Kett's in a cell." was right.
  - The ride card said "Kett tied on his horse between you and Joe", and in town Joe and Kett were both beside me.
- "The red shirt's barred himself in the shack." was right and on time (E, 99.4 s, as Kett reached it).

## What broke

- I carried Kett's dead body into town through the ride card (H). The ride left no one behind, the corpse came along, and "E: put him down" was still on screen in town.
- Twice I blacked out with no new hit, at about 99% blood (C, I).
- The shack doorway:
  - G: the burst door blocked it for good, and "Go in." was on screen while I couldn't move a step.
  - E: walking out with Kett, I stuck for about 60 s with Joe standing just inside the doorway (-441.7, 2024.9).
- After the arrest, two of the gang (Boyd, Amos) were left out cold at the hideout and never mentioned again.
- Dynamite only went about 12 m however long I held the throw (1.5 s, 2.5 s, 3 s).
- Joe shot men who were down or already dead: Lew's body at E 226 s, and Amos while he was down at 179 s.

## What was flat or confusing

- Creeping in never works. Every approach got spotted at 38 to 40 m, crouched or not, and the creep choice comes too late to matter.
- Once Kett was out cold there was no clear way forward. There was no G line and no "carry him to the horses", and the horses didn't take him.
- Joe gives no sign that he's coming. He stays behind (at the fire, or on the hill 50 m back) while the hints tell you to go.
- "Are you going to stop me?" with a nod or shake: after I shook, the only thing that followed was "Go outside, Harlan.". The screen never said what my shake had done.
- The gang's chatter, "There's only two of 'em!" and "Where'd he go?", buries the lines that matter: your wounds, Joe, Kett.

## What was fun

- The hill fight in E and H: the gang comes up to flank you, bunches behind cover, and gives up one by one with "Don't shoot! I quit, I quit!". It felt like a real fight.
- Kicking the door in with Kett yelling "Quit that! You'll have the whole roof down!" and then "I'm done! I ain't heeled!".
- Kett's talk to the deputy, and Joe's "Look at me. You were at my camp.", are strong.
- The jail ending: "Couple of days, Deputy. That's all this is." and then Joe's "He's yours now. I'm going home to my people."

## The top three things to fix

1. Kett out cold in the open. Name it when he drops and when he goes out cold, say he's bleeding out, make pressing his wound work or say it won't, and say where to take him. The horses and the ride should work with a carried man. Never carry a body through the ride card or call it "the bodies are left".
2. Your own going-down should be explained and on time. Don't black out without a new hit or a warning first. Show the hobble line when the leg or hip breaks, not 100 s later. Make the doctor's card match what the screen said at the hit, with a time to heal that fits a heart or skull wound.
3. The creep prompt and the stacked lines. Hide "Creep in (C to crouch)" once you're crouched or the shooting has started. Thin out the gang chatter repeated by several men at once, so wound, Joe and Kett lines are never three to a box or shown 4 s late.

## Against #2041's list (added by the session that ran this playtest, not the player)

#2041's six fixes, as this run found them:
- **Fixed:** 3 ("It's quiet" waited for the last armed man: given up, or 297 m off; no "Red shirt's running!" with
  him down); 4 in part ("One left in the gun." / "It's empty" right every time, revolver and rifle; the pale line
  came); the arrest whole, bind to cell, and its ride card's Joe true when Joe was there.
- **Still wrong:** 5, "Creep in" now shows, but it says "C to crouch" to a man already crouched and stays up after
  the first shot and "There! On the hill!" (point 1), and creeping never works: spotted at 38-40 m every time;
  1, Kett out cold: no line says he's out or bleeding out (11), no G line once he's out, only "E: take him up" (13),
  "Go outside" said outside (6), the notebook's "Get him out of there" in the open (7), pressing his wound doesn't
  slow it and isn't said (12), his death unnamed (10); carried, he bled out before the horses, so "the horses take
  him carried" and the ride were not reached; 4, the pale line came 6 s after `read player`'s "Going pale", and
  "One left in the gun." showed 4 s late, under the coming-round card (19); 6, Joe still stood inside the shack's
  doorway and stuck the walk out ~60 s (What broke).
- **Not reached:** 2, Joe was never knocked down in any game ("Harlan. My leg." true when hit), so "Joe down
  said" and "never all right with a chest ball" are untested.
- **New:** the ride card with Kett dead in your arms ("You ride back... with Joe"), arriving still carrying him,
  "E: put him down" up in town (9); "It's over. The bodies are left where they lie." while carrying one; black-outs
  with no new hit at ~99% blood (3); the hobble line 15-103 s late and "leg" for a hip (2); the doctor's card naming
  a lung and broken back never said, "right in a day" after a heart ball (4), and leaving out a head hit (5); Dutch
  and Boyd die unnamed (10); "My leg..." from men hit in the chest (14); Kett's "they're dead, ain't they" with his
  men alive (15); "The bar holds" for a kick to the wall and "Go in." with the burst door blocking the way 50 s (8);
  Joe shooting men already down or dead; "over the brow below you. Go up quiet." (16).
- **Known, after slice, still so:** the gang's stacked shouts ("There's only two of 'em!" from three or four men at
  once, 18), lines shown seconds late or too short to read (19, 20), repeats (21), hints up too long (22).
