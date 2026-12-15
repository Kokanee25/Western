# Playtest: No Justice, the loose ends (2026-12-15, evening)

Blind playtest. I had not read the code or the docs, only `tools/playtest.md` and this afternoon's report (for its format).

## How it was run

- Headless, through the dev bridge: `--world=valley,--mission=no_justice_hideout,--arrive`. No pictures. I played by
  `read screen`, with `read people`, `events`, `read look` and `read player` to find my way. Where something showed only in
  `events`, I say so.
- 16:07 to 16:40 real time. Three games, one after the other, never two at once; each stopped cleanly with `bridge.py stop`.
  - **Game A** (game 0-655 s): Joe really went down (shot in the head, out cold). I tended him, carried him, set him down;
    he got up. Then I won the fight and kicked the door until Kett gave up. I stopped the game there by mistake (before binding him).
  - **Game B** (game 0-155 s): I stood in the open until I was shot down. Read the doctor's screen and the retry card.
  - **Game C** (game 0-370 s): a quick run to the ride: won the fight, kicked the door, bound Kett, walked him out.
    The ride card came.
- I moved with `walk`, `look`, `key W/S/E/G`, `kick`, `shoot`, `hold aim`, `press shout`, `press crouch_toggle`, `tend`,
  `hold interact`. No `goto`, `set`, `spawn`, `moment` or `fight`.
- Kett was never wounded in any game (0 wounds), so **Kett's bleeding wound was not met** and not tested.

## What I did

**Game A (Joe down)**
- 0-28 s: Joe's lines; walked 48 m to the brow with him. 32.6 s: my rifle shot hit Pete in the chest. Kett ran and barred himself in.
- 45-200 s: stayed by Joe, crouched, not shooting. The outlaws flanked and fired at both of us. **61.7 s: "joe hit in the
  upper_arm_l"** (`events`); he kept fighting. Joe shot Amos (211.5 s, died 242.4 s).
- **269.6 s: "joe hit in the head" / "joe went down, out cold"** (`events`).
- 269.6-320 s: nothing on the screen about it. **No "Joe's down" line came, then or later.** The next line was Joe's own
  "I am still here." at 321.0 s (he had come round, still down).
- 342-360 s: `tend joe` (0.3 s, 6 s, then 6 s right beside him): always on his **head**, 0.21 → 0.18 ml/s. Nothing on the
  screen; he stayed down. Holding E by his head for 5 s (`look joe head`, `hold interact`): nothing at all.
- 354.2 s: walking up to him the screen said **"E: take him up"**. 374.7 s: tapped E: **"E: put him down"**. Carried him 17 m back
  west. 398 s: set him down: Joe: **"It's all right. I can walk."** (398.9 s). He stood up, calm, unarmed.
- **400.9 s: "It's quiet out here. The red shirt's barred in the shack."** plus the door line and Joe's "He's barred the door.
  Kick it in." But Pete, Lew and Boyd were still standing, **armed**, at 63-72 m (calm), and Dutch was armed too.
- 430 s: shouted at Pete; he took it as a duel ("Go on. Make your play."). My rifle had been put away while I carried Joe
  ("Your gun's put away." twice). Drew it and shot Pete, Boyd, Lew, Dutch (468-507 s).
- 529-575 s: `walk` toward the door got stuck on a covered wagon twice (walked 0.1-0.2 m); went round. Kicked the back wall
  first: "That's the wall. The door's round the front." Good. Found the door on the north side (-442.6, 2021).
- 611.6 s: "Closer, right up to it: then F to kick the door." 614 s: first kick broke a jamb; next kicks "something solid: it
  held" and "The bar holds. Again."; 624.7 s **"The door gives."** and `events` "kett gave up". The next kicks said "It doesn't
  give. Your foot does: bruised." I stopped the game here.

**Game B (me down)**
- 0-26 s: walked 66 m into the open; fired one revolver shot at 26.8 s.
- 28.5 s Lew fired; 28.6 s: "Hit in the pelvis. Your hip's broken." 53.0 s (after shots by Amos, Pete, Lew): "Hit in the hand.
  Your middle, ring and little fingers are gone." 86.1 s: "Your leg's broken: you can only hobble."
- 88.8 s Lew fired; **89.0 s: "Hit in the chest. A lung's holed. Your back's broken."** 106.8 s: blacked out.
- 110.8 s: the doctor's screen. 122.8 s: the retry card (texts below).

**Game C (to the ride)**
- 23-90 s: shot from the brow; everyone gave up by 50.4 s; 54.4 s "It's quiet out here." (correct this time: all had
  given up or were down). My own careless shooting loop kept hitting men who had given up (my fault).
- 116-133 s: at the door. Misses at 1.8 m, then a jamb broke, then "The bar holds. Again." twice, then at 133.4 s "The door
  gives." and Kett gave up. `read look` still said the door was "door_shut".
- 142.9 s: walked in to Kett, G: "Hands behind your back." / "Kett's bound. He follows you; G again and he waits." / "Kett's
  bound. Joe's coming." all three on screen together (good: the "Hands behind" line shows now).
- 154 s "Joe's on his way (15 m)." 184.7 s Joe: "The horses are below." **"Walk Kett down to their horses on the picket line,
  east of the shack (11 m). Joe rides home with you."** Again at 214.7 s with "(9 m)".
- 200-310 s: my `walk` east from inside the shack went nowhere (stuck at the back wall; walked 0.0 m). Had to go out the north
  door first. "E: sit down" came up every 7-8 s the whole time I was in there.
- 321-334 s: walked east from the door with Kett following (2.6-4.5 m behind): (-436, 2018), (-433, 2019), (-430, 2020),
  (-427, 2021), (-424, 2022): **no card**, and the horse line was gone from the screen. Joe stayed by the shack (18 m behind).
- Walked back west toward Joe: **347.4 s: "You ride back to Salt Creek, Kett tied on his horse between you and Joe. 19 minutes."**,
  with "E: ride somewhere" at 346.9 s. The walk ended at about (-431.0, 2020.7). In town: "Walk him to the jail's door." (355.4 s).

## The checks

**1. Joe really down**
- Joe went down **out cold at 269.6 s** (head). **"Joe's down" (or any "kneel by his wound, hold E") was never said**: not
  while he was out cold (269.6-321 s), not once he came round still down (321-398 s). I watched the screen through all of it.
- **E by his wound did not get him up.** `tend joe` 6 s twice and E held 5 s looking at his head: bleeding 0.21 → 0.18 ml/s, no line,
  he stayed down. What got him up was **carrying him and setting him down**: "It's all right. I can walk." He had 2 wounds,
  blood 4,937 ml.
- While I carried him the screen said only "E: put him down" (no warning; it was Joe, not Kett).
- "It's quiet out here" came **right after** I set Joe down (400.9 s, 2 s after), while three outlaws stood armed 63-72 m off
  (they had stopped shooting and were calm). In game C it came correctly.

**2. The ride card's place**
- The line: "picket line, east of the shack (11 m)", later "(9 m)" (said when I stood inside the shack at about (-442, 2026)).
- Walking east from the door to 18 m east of it (x -424): **no card**. The card came on the way back, at about
  **(-431, 2020.7): 11.6 m east of the door** (19 m from the shack's middle at (-450, 2020)). That is where the line said the horses
  were, so it no longer fires 6 m from the door. But I never saw the horses or anything telling me I was at them; I may have walked
  past them, and the card seemed to wait for Joe (he was 18 m behind). Nothing said "wait for Joe".

**3. Kett's wound**: not met (Kett unwounded in all three games).

**4. Me shot down: the doctor and the retry card**
- Doctor's screen, exactly: **"You come round at the doctor's, bandaged, 6 hours on. It's 17:54. / Lew shot you down. / A ball
  holed your lung. The doctor's sealed it; every breath tells you where. / Your leg's splinted, 3 fingers gone, everything aches. /
  The doctor says you'll be right in a day."** (up ~13.9 s).
- Retry card, exactly: **"What put you down: Lew's ball. Hit in the chest. A lung's holed. Your back's broken. / You went down at the
  hideout. Enter: ride back out with Joe and try it again."** (up 12 s and staying).
- **They match what hit me:** Lew fired at 88.8 s, I was hit in the chest at 89.0 s, blacked out 106.8 s. The doctor names the lung
  first (the worst). But the **broken back** is on the retry card and not in the doctor's words, and the doctor says "right in a day".
  "Your leg's splinted" stands for a hip hit ("Your hip's broken" at 28.6 s, then "Your leg's broken").

## What broke

- **"Joe's down" never came** although Joe was shot in the head and lay out cold, then down, for over two minutes (269.6-398 s).
- **Pressing on Joe's wound (tend or E held) did nothing** for him: no line, no getting up. Only carrying him and setting him down
  stood him up.
- **"It's quiet out here" came with three outlaws still armed** (game A, 400.9 s), right after I set Joe down.
- **The door: "The door gives." but it doesn't open** (both A and C): `read look` still "door_shut", and kicks after say "It doesn't
  give." Kett gives up at that moment, and in C I could walk in, so it may be fine, just odd words.
- `walk` from inside the shack toward the east walked 0 m (stuck on the back wall); and twice on a covered wagon near the fire.
- My rifle was put away when I picked Joe up, and nothing said so until I tried to fire ("Your gun's put away.").

## What was flat or confusing

- Where the horses are: no place, no sight of them, and the line vanished when I walked past where it said. The card came only
  when I turned back toward Joe.
- "E: sit down" every 7-8 s while standing in the shack with Kett bound.
- The `events` log printed "Closer, right up to it: then F to kick the door." about 100 times in 2 s (611.6-613.3 s) and then
  "F: kick the door" about 100 times; the screen itself looked normal.
- The doctor saying "right in a day" after "Your back's broken".
- Shouting at an armed outlaw who had stopped fighting turned it into a duel. Fair, but a surprise mid-mission.

## Top three to fix

1. **When Joe goes down, say so ("Joe's down...") and make E by his wound do something** (stop the bleeding, get him up, or say
   what will); now only carrying him works and nothing tells you.
2. **"It's quiet" only when the outlaws have really given up** (it came with three still armed, just after I set Joe down).
3. **Show where the picket line is and say why the ride waits** (for Joe); the card came 11.6 m east of the door, but only on my
   way back. And let the doctor mention a broken back.
