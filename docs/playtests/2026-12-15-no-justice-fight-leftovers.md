# Playtest: No Justice, the fight's leftovers and Kett's thigh (2026-12-15, late)

Blind playtest. I read only `tools/playtest.md` and the morning's report (for its format), not the code or the docs.

## How it was run

- Headless, dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive`. No pictures: `read screen`, `read people`,
  `events`, `read look`, `read player`. Where something showed only in `events`, I say so.
- Three games, one at a time, each stopped with `bridge.py stop`. Game 3 included a retry (shot down, Enter, the mission restarted).
- Moved with `walk`, `look`, `hold aim`/`shoot`, `press shout`, `press crouch_toggle`, `tend`, `hold interact`, `key E`. No `goto`, `set`, `spawn`.

## What I did

**Game 1 (0-568 s)**
- 33 s: brow at (-503, 2001). 40-60 s: aimed rifle shots at Kett's thighs: hit his shin_r and pelvis (one ball at 45.8 s
  hit Amos's thigh, Kett's shin and pelvis and Boyd's shin), then shin_l (59.2 s). Kett went down, then out cold (62.8 s),
  in the open. Dutch dragged him.
- 73.7 s: I was shot in the chest. 85 s: walked 44 m back west to (-545, 1988), crouched. Joe did not come; he stayed in the fight.
  110 s: Joe down (chest, abdomen). Pete gave up, then bled out (189 s). Boyd and Lew fled armed.
- 85-340 s (over four minutes lying low): Dutch went "calm", armed, `toward_you: notice`. **252.5 s: Kett died (blood_loss), outside the shack.**
- 340 s: back at the brow. Dutch took me on again at once (344 s: "That's how it is? Fine!", mood fighting). 432.7 s: at 4 m,
  "Drop it!" made him give up. Tended Joe at (-458, 2021) for 18 s. Waited to 563 s.

**Game 2 (0-201 s)**
- 24-38 s: thigh shots at Kett at 56 m hit his hand, pelvis, then (through the shack wall) arm and chest. 103.5 s: Kett died
  (suffocation) in the shack. Fought; withdrew at 115 s; Pete fled armed, the rest down. Stopped at 201 s.

**Game 3 (0-599 s)**
- 48 s: crept to 36 m; one shot, missed; Kett barred himself in. 61-72 s: shot through the wall: arm, then **both thighs (71.7 s)**.
- 73.6 s: shot in the jaw. Fought on. **188.8 s: shot down (Pete, abdomen).** The doctor's screen (below). Enter: retry.
- 234-290 s: won most of the fight from the brow (Amos, Boyd, Lew gave up). 290 s: withdrew with Joe to (-545, 1988), crouched.
  Joe walked down to the shack instead. Dutch gave up at 336.8 s and died at 356.2 s (Joe: "That one quit. It didn't save him.").
  Pete fled armed. Lay low to 445 s, walked in to (-470, 2030).
- 459-464 s: through the wall, four balls in Kett's thighs. 477 s: **"E: take him up" outside the shack, facing a siding board,
  door never kicked.** E: I was carrying Kett, out through the wall. Set him down at (-460, 2030), tended 28 s: 21 → 17.8 ml/s.
  573.7 s: Kett died. Stopped at 599 s.

## The checks

**A. The fight's end.** No game ever showed "It's quiet out here" or any fight-over line on the screen, in 1,400 game seconds.
- It never came early: while I lay low (game 1, 85-340 s; game 3, 290-445 s) at least one outlaw stood armed: Dutch,
  "calm", armed, 96 m (game 1); Pete, "fleeing", armed, 280-545 m (game 3).
- It never came at the end either. Game 1, 432.7 s on: nobody was fighting. Dutch had given up at 4 m; Boyd gave up 1.37 km
  away (507 s: "I quit! Don't shoot!", to no one); **Lew was still "fleeing", armed, `toward_you: fight`, 1.6 km off**. Nothing
  came in 130 s. Game 3: Pete fled armed and was still "fighting" at 545 m; nothing came.
- Only in `events`: game 3, 203.4 s, while I lay in town at the doctor's, **Joe: "It is quiet now."**. At that moment Pete, Dutch
  and Amos were all armed, conscious and `toward_you: fight` at the hideout. It was not on my screen (I was 2 km off).
- Walking back in: yes, it restarted the fight. Game 1: Dutch had lost me ("...Gone.", calm) for four minutes; at 344 s, as I
  reached the brow, "That's how it is? Fine!" and he fought again. He gave up only to a shout at 4 m.

**B. Kett's thigh.** Done in game 3 (71.7 s, then 459-464 s), but the arrest walk never happened:
- Kett was never taken in. Four thigh balls gave him **21 ml/s**. He died at 573.7 s (blood_loss).
- **I took Kett up through the barred shack's wall** (477.4 s "E: take him up", 485.1 s "E: put him down"), without kicking the
  door, binding him, or him giving up. Joe, 8 m off, said nothing.
- Carrying him bleeding at 21 ml/s, the screen said **"E: put him down"**, never "Set him down".
- Set down, `tend kett` (3 × 6-8 s) and `hold interact` on `thigh_l` for 7 s crouched: **nothing on the screen at all**. No
  "Pressing on the wound...", no "Bound up. He'll last to town.", no word that it was no use. Bleeding: 21.15 → 17.83 ml/s.
- The horses, the ride card and "the ride waits for him" were not reached.
- **Kett died three times (games 1-3) and the screen never said so**: no line, no card, no "outside" ending, no word from Joe.
  Game 1: 300 s more after his death, nothing.

**C. Other things.**
- The doctor's words (game 3, 193.8 s, all up 12.7 s): "You come round at the doctor's, bandaged, 6 hours on. It's 17:54." /
  "Pete shot you down." / "You were gut-shot. The doctor's sewn the gut shut. He's seen to your broken back too." / "Everything
  aches." / "The doctor says you'll be right in a day." Then 196.7 s: **"You can't feel your legs: you can only drag yourself."**
  and 205.8 s: "What put you down: Pete's ball. Hit in the abdomen. You're bleeding inside, bad. You can't feel your legs." /
  "You went down at the hideout. Enter: ride back out with Joe and try it again." Then Enter: "Day 1, five to twelve in the morning by the watch".
- Joe looped: after tending him (game 1), "Bound up. He can't stand yet: he'll lie low till it's over." (462.5, 476.9, 483.0 s)
  and "Joe's down. Kneel by his wound and hold E." every 12 s (430-562 s), alternating.
- Repeats in `events`: "Come on out!" ×8 and "Where'd he go?" ×4 in 160-167 s (game 3); "Go! I got him!" / "Covering!" from
  3-4 men at the same instant (40.6, 49.1, 59.1 s); Lew "There's only two of 'em!" at 83, 88, 93 s. Fleeing men talk forever:
  Boyd/Lew/Pete "I'm gone!", "To hell with this!", "I ain't dying for this!" every ~45 s from 1.6 km away.
- Lines that disagree with what happened: Lew "My leg! Jesus!" when hit in chest and arm (286.6 s); Dutch "My leg... damn you..."
  hit in the chest (344.6 s); Amos "Close. Real damn close." in the same instant as "I'm hit!" (266.6 s).
- "Work the lever." on every rifle shot (the bridge's `shoot` doesn't work it?). Rifle balls go through 2-4 men in one shot (45.8 s).

## What broke

1. **No fight-over line, and no ending, while an armed man is fleeing**, however far. Boyd, Lew and Pete fled kilometres
   away and stayed armed and "in the fight"; the game waited for them.
2. **Kett's death shows nothing.** Three deaths (in the open, in the shack, set down beside me): no card, no line, no ending.
3. **E takes Kett up through the barred shack's wall**, skipping the door, his giving up and the binding.
4. **Tending Kett gives nothing on the screen**, unlike tending Joe or yourself.
5. **After the doctor:** "He's seen to your broken back too ... right in a day", then "You can't feel your legs: you can only drag yourself."
6. Joe's two prompts ("Bound up ... lie low till it's over" / "Joe's down. Kneel ...") alternate every 12 s for minutes.

## What was flat or confusing

- Joe never came back with me when I walked away. Each time he walked into the camp, 2 m from armed outlaws.
- Many men call the same line at once; the fleeing call out forever.
- "His hands were up, Harlan." (game 2, 77 s) came during a volley: I couldn't tell who I'd hit.
- I could not tell how badly Kett was bleeding or whether my hands did anything.

## Top three to fix

1. **End the fight when nobody near is fighting.** A man who flees far off, or stands calm and has lost you for minutes, should
   not hold the fight open forever. When it ends, the screen should say so (and let Kett's ending come).
2. **Kett's death must end the mission or say something** (the "outside" ending or Joe's word), and E must not take him through the wall.
3. **Tending a man should show on the screen** ("Pressing on the wound...", "Bound up", or "It's no use, it's too bad"),
   and the doctor's screen should not say both "right in a day" and "you can only drag yourself".
