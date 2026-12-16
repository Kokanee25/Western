# Playtest: No Justice, does the screen tell the truth? (2026-12-16)

Blind playtest. I read only `tools/playtest.md` and the earlier report (for its format), not the code or the docs.

## How it was run

- Headless, dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive,--no-warmup`. No pictures.
  The screen is `read screen` (what is up, with how long it was up, and the last ones gone). The truth is `read people`, `read player`, `read look`, `events`.
- Two games, one at a time, each stopped with `bridge.py stop`. Game times are the bridge clock (seconds since that game started). Game 1 ran 1,012 s (it includes three deaths and a restart). Game 2 ran 237 s.
- Moved with `walk`, `look`, `turn`, `key W`, `key G`, `key E`, `hold aim`/`shoot`, `kick`, `press reload`, `press tend_wounds`, `tend`. No `goto`, `set`, `spawn`, `moment`.
- I only had the revolver (it starts put away, 5 loaded, 24 on the belt). Joe does most of the other shooting.
- Caveat: `read screen` keeps a short log. Lines older than a minute or two roll off, so for old deaths I could only check what I saw when it was fresh.

## What I did

**Game 1: three deaths, then the arrest**
- 0-44 s: walked up with Joe. Joe said the lines on arrival, then "How do you want it? Creep in, or shoot from here?" at about 41 s.
- 44-65 s (first try): drew on the camp from 23 m, standing. Hit in the pelvis and abdomen (49.8 s), then in the chest, lung holed (59.0 s). Out at about 62 s. Woke at the doctor's, 6 hours on (64.9 s). Enter on the card put me back at the start (86.9 s).
- 87-150 s (second try): crouched forward to 18 m. Hit in the pelvis, thigh, shin and pelvis again. Blacked out at 149.7 s. Doctor card at 153.7 s. Enter again at 176 s.
- 176-318 s (third try): shot Kett's thigh from the brow at 41 m (241 s): he went down. Then fought from behind the brow. Killed Lew (about 280 s). Amos gave up (284 s). Then I walked forward and took a head shot (318.7 s). Out. Doctor card. Enter at about 342 s.
- 345-515 s (fourth try): crouched at the brow, 40 m, never moved forward. Fired about 25 rounds. I was never touched. Boyd, Lew, Dutch and Amos gave up. Boyd and Lew died after giving up. Pete gave up and later died. 512 s: out of cartridges.
- 523-650 s: walked to the shack. Kicked the wall by mistake, then the door frame, then the door. About 20 kicks. 648.6 s: Kett: "I'm done! I ain't heeled! ... take me in!" Unhurt.
- 660 s: G, Kett bound. I walked him the wrong way (to the place called `horse_hideout`, 140 m off). He followed slowly. I found the real horses by accident at 950 s: "E: ride somewhere", then the ride card. At the jail, E opened the door and Kett was locked up (about 979 s). The end card came at 995 s.

**Game 2: Kett bleeds out (0-237 s)**
- 23 s: one revolver shot from the brow at 41 m hit Kett twice in the thigh area. He went into the shack.
- 45-56 s: Joe called "One of them is going round behind us". I hit Lew. I took a ball in the upper arm: "It's pumping." Tended it with `tend_wounds` at 64.8 s: "Belt cinched tight above the wound."
- 75-140 s: fought from the brow. Pete gave up (about 105 s) and died (110.5 s). Dutch died (149.5 s). Boyd and Amos gave up.
- 127.6 s: "It's quiet out here. The red shirt's barred in the shack." 148.8 s: "Kett's bleeding bad in there. He'll not last long."
- I walked 57 m to the shack (about 40 s). Kett died of blood loss at 208.0 s, a few metres short of the door. "It's over. The red shirt's dead." The ride card came at 221 s and the end card at 231 s.

## Does the screen tell the truth?

**Told the truth, and on time**
- Each of my wounds was named when I was hit (pelvis, abdomen, lung, head, upper arm: "It's pumping"). Each was true.
- "The door's ahead of you ... 25 m off ... Kett (F)" gave the right distance each time. "The door's round the front ... to your left (6 m)" after I kicked the wall was right.
- "Kett's bleeding bad in there. He'll not last long." (148.8 s, game 2) was true and was the only warning that Kett was dying.
- "Lew's dead. He'd given up." (511.2 s, game 1), "Pete's dead. He'd given up." (110.5 s, game 2) and "Boyd's gone. Bled out with his hands up." (Joe) were true.
- "Belt cinched tight above the wound." (64.8 s, game 2) matched `read player` going from "pumping" to "Hurt, but steady".
- "You're out of cartridges." (512 s) and "It's empty: reload." were true.
- "Kett's still back there. Wait here till he comes up." (919.7 s, game 1) was true: he was 19 m behind.
- The jail: "You lock Kett in a cell" and "It's over. Kett's in a cell" came with Kett really in the cell (17 m away in the cell block by 982 s).

**False, late, missing or gone too soon**

1. **Being hit, cards too short (game 1, 1st and 2nd try).** "Hit in the pelvis. You're gut-shot. Your hip's broken." was up 1.5 s (short). "Hit in the chest. A lung's holed." was up 3.0 s but marked short. At 148.3 s two hits landed together (pelvis, and pelvis again): the two lines were up 1.5 s each, one over the other, with Joe's "Harlan! Get down." The next thing I knew I was out.
2. **Blacking out, no word.** At 149.7 s and 318.7 s (game 1) `events` say "you blacked out". The screen said nothing. Joe's "You are hit. Stay low." (318.7 s) came the same instant I went down.
3. **While out cold, the screen is wrong.** After the first knock-out the screen showed "Your gun's put away." three times (65.8, 71.3 and 76.0 s), as if I'd done something. Four seconds later the doctor card.
4. **Kett: "Stay out! I got a gun! I'll use it!" (549 s) and "I'll shoot through the door! I will!" (about 614 s).** Kett was unarmed the whole time (`armed` false). Seconds later he said "I ain't heeled!". The first two lines are false on the screen.
5. **"F: kick the door" was on screen while the kick hit something else.** At 611-614 s the prompt was up. I was standing close to the door but looking at the door-jamb. The kick broke the jamb and nothing happened to the door. About 8 kicks did nothing visible.
6. **Contradictory kick text (about 630-645 s).** Five kicks in a row gave two lines at once: "The door gives." and "It doesn't give. Your foot does: bruised." For one kick the first line was up 11.5 s. I couldn't tell whether the door was open. It was: I could see through to the back wall. The bridge's own answer to those kicks said "it held, your foot hurts".
7. **"The bar holds. Again." and Kett's "Hold, damn you. Hold!" came at the right times and were the best line of the walk.**
8. **"He follows you" and "Joe's coming" (660 s).** Kett did follow, but at a slow walk, 74 m behind me after I ran. Joe did not come. He stayed at the shack and was calm the whole time. About 25 s after the bind, the line "Joe's here. Kett waits, bound." came when Joe was still 15 m off.
9. **No directions for 4 minutes (about 700-950 s).** "Walk Kett down to their horses on the picket line, east of the shack (69 m)" was up 8 s. Then "(139 m)" at 725 s: the distance had doubled and I was going the wrong way. Nothing else was said. For about 3.5 minutes the screen was empty while I wandered. Only reaching about 10 m east of the shack brought the "E: ride somewhere" line. The distance in the line was true, but nothing said which way. It is a hint that was up for 8 s while I was running past.
10. **"E: ride somewhere" is a prompt that does nothing.** I pressed E in town after the ride (962.9 s) and nothing came. The prompt had already done its work: the card was up and the ride was done.
11. **"It's quiet out here." (127.6 s, game 2)** while Amos and Lew were still down with guns (`armed` true) and Boyd was dying ("Hhhk— hhk—" 7 times, 2 to 7 s each). Nobody was shooting, so the line is mostly true, but a man was still dying in the camp.
12. **Deaths with no line.** Dutch died of blood loss at 149.5 s (game 2): nothing on screen. Pete (game 1, 592.6 s) I couldn't confirm because the log rolled over. Kett's death (208 s, game 2) did get "It's over. The red shirt's dead."
13. **Joe takes the credit (game 2, 208-216 s).** "Joe: That was mine to take." and "Her mother'll ask who killed him. I'll tell her I did." Kett died of blood loss from my two thigh hits. Joe didn't fire at him. The card is wrong about who did it.
14. **"Creep in, or open fire." (41 s, game 1; 120 s and 241 s, others)** The line is a question with no keys. In my second and third tries it was up 0.9 s before I had read it (and 1.9 s, marked short, in the first). It never said what to press, or that there is nothing to press.
15. **Voice lines are false for what I'd done.** "Hey! Mind where you're aiming!" and "Watch where you're shooting!" (gang men, many times) when nobody on their side had been hit by anyone. "There's only two of 'em!" was said by all five at once, 5 to 7 times over a fight.
16. **"Riders! On the hill!" (Dutch, 240.9 s)** There were no riders. It was Joe and me.
17. **"Joe: Harlan. Behind." (about 49 s, game 2, and 248 s, game 1).** Joe was behind me in game 2 and the men were 40 m ahead. `read people` couldn't confirm a man behind us. I checked three times and saw none.
18. **The ammo.** Neither "0 on the belt" nor "low on rounds" came up before I was empty. "You're out of cartridges." came only at the dry click, in the middle of a fight.
19. **"He's given up. G: bind him and take him in." (168.6 s, game 2)** is in `events` but not in the screen log. At 660 s, game 1, it did show, for 1.1 s (short).
20. **Surrendered men dying.** Lew, Pete and Boyd gave up and then died with their hands up. The screen had no "he's bleeding" line, and there was no hint I could press on their wounds. `tend boyd 5` worked (bleeding dropped, "part: chest") and printed nothing on screen.

## What broke

- **Walking at the wall.** `walk kett` took me to the shack's west wall, not the door. The "That's the wall. The door's round the front." line was good, but I lost about 90 s kicking a wall and a door frame.
- **Kicking the door frame, not the door.** See item 5 and 6 above.
- **Turning.** After `tend boyd` the view was left looking at his chest (facing 299). A later `turn 120` landed me facing 59, so I walked the wrong way. This is a bridge thing and not likely a player's problem.
- **Kett followed too slowly.** I ran, he walked: 74 m apart at 720 s. There was no "wait for him" line until 919 s.
- **Joe never moved after the fight.** He stood at the shack from 660 s on and was still there when I rode off. "Joe's coming" and "Joe's here" appeared once each and weren't true after that.

## What was flat or confusing

- The first hint after the bind is "Walk Kett down to their horses ... east of the shack (69 m)". I read that as the place called `horse_hideout`. That name is 140 m from the shack, and wrong. The real horses were about 10 m from the shack. "East of the shack (69 m)" and "(139 m)" didn't match where I found them.
- With a revolver at 40 m, I hit almost nothing. 3 to 5 shots in a row went through trim and boards. Nothing on screen said why ("a board stopped it"). I took about 25 shots to put down two men.
- The fight stayed at 40 m with both sides stuck. Three of them gave up in the end; only a lucky shot or two decided it.
- The "Hit in the thigh" line (game 1) came up when Dutch shot me, not Pete, but the "Dutch shot you down" cards named the right man.
- A heavy pile of lines: 5 doctor lines at once for 13 s (game 1).
- After "You lock Kett in a cell", the middle-screen card and the bottom card ("It's over") came together and covered each other.

## What was fun

- Kett barring the door and shouting "Hold, damn you. Hold!" while I kicked. "The bar holds. Again." Great.
- "I'm done! I ain't heeled! You're law, ain't you? Then take me in!" Then "Bless you, Deputy. I'll come quiet as a lamb."
- Kett's lines in town: "Jail's across the street, Deputy, in case you've lost it." Those were on screen this time (5.5 s).
- Joe's "Take him. Go on. See what your badge does." and "He's yours now. I'm going home to my people."
- The gang's calls: "Cover me, I'll get round him!", "Go on, I got you!", "Hold on, I got you!" as they dragged a hurt man.
- Joe's "That one is empty." and "He is loading." as a warning of when to move.
- "Belt cinched tight above the wound." when I tended an arterial arm hit.

## The top three things to fix

1. **Say when you're hit and when you go down, and keep it up long enough to read.** The hit cards (pelvis, chest) were up 1.5 to 3 s and stacked. Nothing says "you've blacked out". The screen printed "Your gun's put away" three times while I was out cold. A death from blood loss (Dutch) or a man's bleeding out after giving up needs a line too.
2. **Don't let the screen lie about Kett and Joe.** Kett says "I got a gun" and "I'll shoot through the door" when he is unarmed. "Joe's coming" and "He follows you" are said when neither is happening. After Kett bled out from my shots, Joe says he did it. "F: kick the door" is up when the kick won't reach the door, and "The door gives" and "It doesn't give" come together.
3. **Keep telling the player where to go.** After the bind there was no line for about 4 minutes. The one hint had a distance that doubled as I went the wrong way. Say the direction, repeat it when the player strays, and drop "E: ride somewhere" when it can't be used. Also warn when a man you want alive is bleeding out (it came only once, at 148.8 s, game 2) and when the revolver is nearly dry.
